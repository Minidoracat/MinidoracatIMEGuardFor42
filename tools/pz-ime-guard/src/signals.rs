use super::game::Game;
use std::{
    fs::{self, File, OpenOptions},
    io::{self, Read, Write},
    os::windows::fs::OpenOptionsExt,
    path::{Path, PathBuf},
    time::{Duration, SystemTime, UNIX_EPOCH},
};
use windows::{core::HSTRING, Win32::{Foundation::HANDLE, Storage::FileSystem::{
    FILE_FLAG_OPEN_REPARSE_POINT, FILE_NOTIFY_CHANGE_LAST_WRITE, FILE_NOTIFY_CHANGE_SIZE,
    FindCloseChangeNotification, FindFirstChangeNotificationW,
}}};

pub(super) const CONFIG: &str = r"Lua\MinidoracatIMEGuard";
const PRIVATE: &str = r"mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard";

/// 指定完整目錄時，只反推快取身分以比對視窗，絕不改讀同層另一個版本。
pub(super) fn cache_for(dir: &Path) -> Option<PathBuf> {
    if !dir.is_absolute() { return None; }
    // compat-4222: 穩定後只接收 PRIVATE，CONFIG 仍用於一般啟動的設定與接手。
    for suffix in [PRIVATE, CONFIG] {
        let mut parts = dir.components();
        if Path::new(suffix).iter().rev().all(|name| {
            parts.next_back().is_some_and(|part| part.as_os_str().eq_ignore_ascii_case(name))
        }) {
            return Some(parts.as_path().to_owned());
        }
    }
    None
}

/// 用檔案本身互斥，大小寫與同一目錄的別名也共用同一把鎖。程序退出即釋放。
pub(super) fn lock(dir: &Path) -> io::Result<File> {
    OpenOptions::new().write(true).create(true).truncate(false).share_mode(0)
        .custom_flags(FILE_FLAG_OPEN_REPARSE_POINT.0).open(dir.join("guard.lock"))
}

/// 旗標都很短；只有本局寫的完整檔案才有意義。不追隨葉節點符號連結。
pub(super) fn read(path: &Path, since: SystemTime) -> Option<(String, SystemTime)> {
    let file = OpenOptions::new().read(true).custom_flags(FILE_FLAG_OPEN_REPARSE_POINT.0).open(path).ok()?;
    let info = file.metadata().ok()?;
    let modified = info.modified().ok()?;
    // 容許檔案系統向上取整，不放寬本次程序與打字開始的下限。
    if !info.is_file() || modified < since || modified > SystemTime::now() + Duration::from_secs(2) || info.len() > 512 { return None; }
    let mut body = String::with_capacity(info.len() as usize);
    file.take(513).read_to_string(&mut body).ok()?;
    (body.len() <= 512).then_some((body, modified))
}

pub(super) fn flag(path: &Path, since: SystemTime) -> Option<(bool, SystemTime)> {
    let (body, time) = read(path, since)?;
    match body.trim() {
        "0" => Some((false, time)),
        "1" => Some((true, time)),
        _ => None,
    }
}

fn signal_root(version: &str) -> Option<&'static str> {
    let mut fields = version.split_ascii_whitespace().next()?.splitn(3, '.');
    let major = fields.next()?.parse::<u32>().ok()?;
    let minor = fields.next()?.parse::<u32>().ok()?;
    if !fields.next()?.as_bytes().first()?.is_ascii_digit() { return None; }
    match (major, minor) {
        // compat-4222: 穩定後刪舊版訊號根，保留設定目錄與精確指定的隔離檢查。
        (42, 20..=22) => Some(CONFIG),
        (42, 23..) => Some(PRIVATE),
        _ => None,
    }
}

pub(super) struct Session {
    pub game: Game,
    pub dir: PathBuf,
    pub watch: Option<HANDLE>,
    _lock: Option<File>,
}

impl Session {
    pub fn open(game: Game, cache: &Path, config: &Path, exact: bool) -> Option<Self> {
        // MainScreenState 在建窗前覆寫 version.txt，之後可能再寫一次。不能用其 mtime 排序兩根。
        let (version, _) = read(&cache.join("version.txt"), game.start)?;
        let dir = cache.join(signal_root(&version)?);
        if exact && !(dir.iter().count() == config.iter().count()
            && dir.iter().zip(config).all(|(a, b)| a.eq_ignore_ascii_case(b))) { return None; }
        flag(&dir.join("state.txt"), game.start)?;
        flag(&dir.join("exiting.txt"), game.start)?;
        let lock = if exact || dir == config { None } else { Some(lock(&dir).ok()?) };
        let watch = unsafe {
            FindFirstChangeNotificationW(&HSTRING::from(dir.as_os_str()), false,
                FILE_NOTIFY_CHANGE_LAST_WRITE | FILE_NOTIFY_CHANGE_SIZE)
        }.ok();
        Some(Self { game, dir, watch, _lock: lock })
    }
}

impl Drop for Session {
    fn drop(&mut self) {
        if let Some(watch) = self.watch.take() {
            unsafe { let _ = FindCloseChangeNotification(watch); }
        }
    }
}

pub(super) fn heartbeat(dir: &Path) -> io::Result<()> {
    let secs = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_secs();
    let tmp = dir.join(format!("heartbeat.{}.{secs}.tmp", std::process::id()));
    let mut file = File::create_new(&tmp)?;
    let result = write!(file, "{secs}");
    drop(file);
    let result = result.and_then(|_| fs::rename(&tmp, dir.join("heartbeat.txt")));
    if result.is_err() { let _ = fs::remove_file(tmp); }
    result
}
