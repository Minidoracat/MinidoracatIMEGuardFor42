//! 只用候選遊戲的啟動參數確認快取身分。命令列可能含連線密碼，不記錄、不拿它決定寫入位置。
use super::{is_game_window, startup};
use std::{os::windows::fs::MetadataExt, path::{Component, Path, PathBuf, Prefix}, time::{Duration, Instant, SystemTime, UNIX_EPOCH}};
use windows::{
    core::{BOOL, BSTR, HSTRING, PCWSTR, w},
    Win32::{
        Foundation::{CloseHandle, FILETIME, HLOCAL, HWND, LPARAM, LocalFree},
        Storage::FileSystem::{FILE_ATTRIBUTE_REPARSE_POINT, GetDriveTypeW},
        System::{
            Com::{CLSCTX_INPROC_SERVER, CoCreateInstance, CoSetProxyBlanket, EOAC_NONE,
                RPC_C_AUTHN_LEVEL_CALL, RPC_C_IMP_LEVEL_IMPERSONATE},
            Rpc::{RPC_C_AUTHN_WINNT, RPC_C_AUTHZ_NONE},
            Threading::{GetProcessTimes, OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION},
            Variant::VARIANT,
            Wmi::{IWbemLocator, WbemLocator, WBEM_FLAG_CONNECT_USE_MAX_WAIT, WBEM_FLAG_RETURN_WBEM_COMPLETE},
        },
        UI::{Shell::CommandLineToArgvW, WindowsAndMessaging::{EnumWindows, GetWindowThreadProcessId}},
    },
};

pub(super) fn default_cache() -> Option<PathBuf> {
    let home = PathBuf::from(std::env::var_os("USERPROFILE")?);
    home.is_absolute().then(|| home.join("Zomboid"))
}

fn cache_arg(cmd: &BSTR) -> Option<PathBuf> {
    if cmd.is_empty() { return None; }
    let mut count = 0;
    unsafe {
        let args = CommandLineToArgvW(PCWSTR(cmd.as_ptr()), &mut count);
        if args.is_null() { return None; }
        // MainScreenState 會覆寫前一次的值；相對路徑的基準是遊戲的工作目錄，不是工具的。
        let cache = std::slice::from_raw_parts(args, count as usize).iter().rev().find_map(|arg| {
            let value = arg.as_wide();
            value.starts_with(w!("-cachedir=").as_wide()).then(|| {
                let path = String::from_utf16(&value[10..]).ok()?;
                let path = PathBuf::from(path.trim().replace('/', "\\"));
                path.is_absolute().then_some(path)
            })
        });
        LocalFree(Some(HLOCAL(args.cast())));
        cache.unwrap_or_else(default_cache)
    }
}

// WMI 只提供比對線索。先拒絕 UNC、網路磁碟及會轉向其他位置的目錄，再解析本機短檔名。
fn local_identity(path: &Path) -> Option<PathBuf> {
    let path = std::path::absolute(path).ok()?;
    let Component::Prefix(prefix) = path.components().next()? else { return None };
    let Prefix::Disk(drive) = prefix.kind() else { return None };
    let mut parent = PathBuf::from(format!("{}:\\", drive as char));
    if !matches!(unsafe { GetDriveTypeW(&HSTRING::from(parent.as_os_str())) }, 2 | 3 | 6) { return None; }
    for part in path.components().skip(2) {
        parent.push(part);
        if parent.symlink_metadata().ok()?.file_attributes() & FILE_ATTRIBUTE_REPARSE_POINT.0 != 0 { return None; }
    }
    path.canonicalize().ok()
}

fn process_cache(pid: u32) -> Option<PathBuf> {
    let _com = startup::Com::init().ok()?;
    unsafe {
        let locator: IWbemLocator = CoCreateInstance(&WbemLocator, None, CLSCTX_INPROC_SERVER).ok()?;
        let empty = BSTR::new();
        let wmi = locator.ConnectServer(&BSTR::from(r"ROOT\CIMV2"), &empty, &empty, &empty,
            WBEM_FLAG_CONNECT_USE_MAX_WAIT.0, &empty, None).ok()?;
        CoSetProxyBlanket(&wmi, RPC_C_AUTHN_WINNT, RPC_C_AUTHZ_NONE, PCWSTR::null(),
            RPC_C_AUTHN_LEVEL_CALL, RPC_C_IMP_LEVEL_IMPERSONATE, None, EOAC_NONE).ok()?;
        let key = BSTR::from(format!(r#"Win32_Process.Handle="{pid}""#));
        let mut process = None;
        wmi.GetObject(&key, WBEM_FLAG_RETURN_WBEM_COMPLETE, None, Some(&mut process), None).ok()?;
        let mut cmd = VARIANT::default();
        process?.Get(w!("CommandLine"), 0, &mut cmd, None, None).ok()?;
        cache_arg(&BSTR::try_from(&cmd).ok()?)
    }
}

fn matches_cache(pid: u32, cache: &Path) -> Option<bool> {
    Some(local_identity(&process_cache(pid)?)? == local_identity(cache)?)
}

fn created(pid: u32) -> Option<SystemTime> {
    let mut start = FILETIME::default();
    unsafe {
        let process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid).ok()?;
        let result = GetProcessTimes(process, &mut start, &mut FILETIME::default(), &mut FILETIME::default(), &mut FILETIME::default());
        let _ = CloseHandle(process);
        result.ok()?;
    }
    let ticks = (u64::from(start.dwHighDateTime) << 32) | u64::from(start.dwLowDateTime);
    Some(UNIX_EPOCH + Duration::from_nanos((ticks.checked_sub(116444736000000000)?) * 100))
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct Game {
    pub hwnd: HWND,
    pub pid: u32,
    pub start: SystemTime,
}

impl Game {
    pub fn owns_window(self) -> bool {
        let mut pid = 0;
        unsafe { GetWindowThreadProcessId(self.hwnd, Some(&mut pid)); }
        pid == self.pid && is_game_window(self.hwnd)
    }
}

#[derive(Default)]
pub(super) struct Games {
    windows: Vec<HWND>,
    known: Vec<(Game, Option<bool>)>,
    retry_at: Option<Instant>,
    last_scan: Option<Instant>,
    selected: Option<Game>,
    conflict: bool,
}

impl Games {
    pub fn find(&mut self, cache: &Path) -> Option<Game> {
        unsafe extern "system" fn visit(hwnd: HWND, found: LPARAM) -> BOOL {
            if is_game_window(hwnd) {
                unsafe { (*(found.0 as *mut Vec<HWND>)).push(hwnd); }
            }
            true.into()
        }
        if self.last_scan.is_some_and(|t| t.elapsed() < Duration::from_millis(500)) {
            return self.selected.filter(|g| g.owns_window());
        }
        self.last_scan = Some(Instant::now());
        self.windows.clear();
        self.selected = None;
        unsafe { EnumWindows(Some(visit), LPARAM(&mut self.windows as *mut _ as isize)).ok()?; }
        let retry = self.retry_at.is_some_and(|t| Instant::now() >= t);
        self.known.retain(|(g, matched)| self.windows.contains(&g.hwnd) && (!retry || matched.is_some()));
        let mut unknown = false;
        for &hwnd in &self.windows {
            let mut pid = 0;
            unsafe { GetWindowThreadProcessId(hwnd, Some(&mut pid)); }
            let Some(start) = created(pid) else {
                self.known.retain(|(g, _)| g.hwnd != hwnd);
                unknown |= is_game_window(hwnd);
                continue;
            };
            let game = Game { hwnd, pid, start };
            if self.known.iter().any(|(g, _)| *g == game) { continue; }
            self.known.retain(|(g, _)| g.hwnd != hwnd);
            let matched = matches_cache(pid, cache);
            if matched.is_none() {
                if !game.owns_window() { continue; }
                self.retry_at = Some(Instant::now() + Duration::from_secs(5));
            }
            self.known.push((game, matched));
        }
        unknown |= self.known.iter().any(|(_, m)| m.is_none());
        let mut ours = self.known.iter().filter(|(_, m)| *m == Some(true)).map(|(g, _)| *g);
        let Some(first) = ours.next() else {
            if !unknown { self.conflict = false; }
            return None;
        };
        // 同一程序暫時出現兩個視窗只等待，不當成兩份遊戲。身分不明時也不能猜。
        let mut multiple = false;
        for other in ours {
            multiple = true;
            self.conflict |= other.pid != first.pid;
        }
        self.conflict |= unknown;
        if !self.conflict && !multiple { self.selected = Some(first); }
        self.selected
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn last_absolute_cache_wins_and_unreadable_or_relative_is_not_default() {
        let read = |s: &str| cache_arg(&BSTR::from(s));
        assert_eq!(read("pz.exe -- -nosteam"), default_cache());
        assert_eq!(read(r#"pz.exe -cachedir=D:/first "-cachedir=D:/two words/第二""#), Some(PathBuf::from(r"D:\two words\第二")));
        assert_eq!(read(r#"pz.exe -cachedir="D:\two words""#), Some(PathBuf::from(r"D:\two words")));
        for bad in ["", "pz -cachedir=", "pz -cachedir=C:/a -cachedir=relative"] { assert_eq!(read(bad), None); }
    }

    #[test]
    fn local_process_identity_uses_the_real_windows_provider() {
        let pid = std::process::id();
        assert!(created(pid).unwrap() <= SystemTime::now());
        assert_eq!(process_cache(pid).unwrap(), default_cache().unwrap());
    }

    #[test]
    fn local_cache_aliases_do_not_hide_a_second_window() {
        let path = std::env::temp_dir();
        let id = local_identity(&path).unwrap();
        assert_eq!(local_identity(&path.join(r".\branch\..")).unwrap(), id);
        assert_eq!(local_identity(Path::new(r"\\example.invalid\share\game")), None);
    }
}
