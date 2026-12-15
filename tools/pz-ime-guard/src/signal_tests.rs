use super::*;
use std::fs::File;

const PRIVATE: &str = r"mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard";

struct Cache(PathBuf);
impl Cache {
    fn new(label: &str) -> Self {
        let dir = std::env::temp_dir().join(format!("IME Guard 測試 {label} {}", std::process::id()));
        fs::create_dir(&dir).unwrap();
        Self(dir)
    }
}
impl Drop for Cache {
    fn drop(&mut self) { fs::remove_dir_all(&self.0).unwrap(); }
}

fn game(pid: u32) -> game::Game {
    game::Game { hwnd: HWND::default(), pid, start: SystemTime::now() - Duration::from_secs(30) }
}

fn write(dir: &Path, file: &str, data: &str, when: SystemTime) {
    let path = dir.join(file);
    fs::write(&path, data).unwrap();
    File::options().write(true).open(path).unwrap().set_modified(when).unwrap();
}

#[test]
fn one_guard_survives_restarts_without_reading_the_old_lua_root() {
    let temp = Cache::new("versions");
    let cache = &temp.0;
    let config = cache.join(signals::CONFIG);
    let private = cache.join(PRIVATE);
    let mut g = Guard::new();
    g.pair(None, cache, &config, false);
    g.heartbeat();
    assert!(fs::read_dir(cache).unwrap().next().is_none());
    fs::create_dir_all(&config).unwrap();
    fs::create_dir_all(&private).unwrap();
    fs::write(config.join("settings.txt"), "check_updates=0").unwrap();
    let _config = signals::lock(&config).unwrap();
    let mut id = 0;
    for version in ["42.23.0-RC4", "42.23.0", "42.23.0"] {
        id += 1;
        let game = game(id);
        let t = game.start + Duration::from_secs(2);
        let (dir, other) = (&private, &config);
        write(cache, "version.txt", &format!("{version} revision\nrevision=abc"), t + Duration::from_secs(4));
        for (name, value) in [("state.txt", "0"), ("exiting.txt", "0"), ("caret.txt", "9 99 99")] {
            write(other, name, value, t + Duration::from_secs(10));
        }
        fs::write(other.join("heartbeat.txt"), "old").unwrap();
        write(dir, "state.txt", "1", t);
        write(dir, "exiting.txt", "0", t);
        write(dir, "caret.txt", "4 10 20", game.start - Duration::from_secs(1));
        g.pair(Some(game), cache, &config, false);
        assert_eq!(g.session.as_ref().unwrap().dir, *dir);
        assert!(signals::lock(dir).is_err());
        assert!(!g.typing && g.preedit.pos.is_none());
        g.read_typing(); g.read_caret();
        assert!(g.typing && g.preedit.pos.is_none());
        assert_eq!(g.exit_signal(), ExitSignal::Reset);
        let watch = g.session.as_ref().unwrap().watch.unwrap();
        write(dir, "caret.txt", "5 11 21", t + Duration::from_secs(1));
        assert_eq!(unsafe { WaitForSingleObject(watch, 1000) }, WAIT_OBJECT_0);
        g.read_caret(); assert_eq!(g.preedit.pos, Some((11, 21)));
        write(dir, "state.txt", "1", t + Duration::from_millis(1500));
        g.read_typing(); g.read_caret();
        assert_eq!(g.preedit.pos, None, "密碼框更新位置失敗時不能沿用前一欄");
        write(dir, "caret.txt", "5 11 21", t + Duration::from_millis(1600));
        g.read_caret(); assert_eq!(g.preedit.pos, Some((11, 21)));
        write(dir, "caret.txt", "bad", t + Duration::from_millis(1700));
        g.read_caret(); assert_eq!(g.preedit.pos, None);
        write(dir, "caret.txt", "6", t + Duration::from_secs(2));
        g.read_caret(); assert_eq!(g.preedit.pos, None);
        write(dir, "state.txt", "", t + Duration::from_secs(3));
        g.read_typing(); assert!(g.typing);
        write(dir, "state.txt", "0", t + Duration::from_secs(3));
        g.read_typing(); assert!(!g.typing);
        write(dir, "exiting.txt", "1", t + Duration::from_secs(4));
        assert_eq!(g.exit_signal(), ExitSignal::Quitting);
        assert_eq!(g.exit_signal(), ExitSignal::None);
        g.heartbeat();
        assert!(fs::read_to_string(dir.join("heartbeat.txt")).unwrap().parse::<u64>().is_ok());
        assert_eq!(fs::read_to_string(other.join("heartbeat.txt")).unwrap(), "old");
        assert_eq!(fs::read_to_string(config.join("settings.txt")).unwrap(), "check_updates=0");
    }
    let game = game(id + 1);
    let t = game.start + Duration::from_secs(2);
    write(cache, "version.txt", "42.22.2 revision", t);
    for dir in [&config, &private] {
        write(dir, "state.txt", "1", t);
        write(dir, "exiting.txt", "0", t);
    }
    g.pair(Some(game), cache, &config, false);
    assert!(g.session.is_none(), "42.22 已不支援：兩根旗標都有效也不配對");
    assert!(signals::lock(&private).is_ok());
}

#[test]
fn invalid_or_stale_evidence_cannot_select_a_root_or_steal_a_locked_one() {
    let temp = Cache::new("invalid");
    let cache = &temp.0;
    let config = cache.join(signals::CONFIG);
    let dir = cache.join(PRIVATE);
    fs::create_dir_all(&dir).unwrap();
    let game = game(1);
    let t = game.start + Duration::from_secs(1);
    let open = || signals::Session::open(game, cache, &config, false);
    write(&dir, "state.txt", "1", t);
    write(&dir, "exiting.txt", "0", t);
    for bad in ["", "garbage", "42.2", "42.23."] {
        write(cache, "version.txt", bad, t);
        assert!(open().is_none());
    }
    write(cache, "version.txt", "42.23.0-RC4", UNIX_EPOCH);
    assert!(open().is_none());
    write(cache, "version.txt", "42.23.0-RC4", t);
    assert!(signals::Session::open(game, cache, &config, true).is_none());
    for name in ["exiting.txt", "state.txt"] {
        for bad in ["", "broken", "0\n1", &format!("1{}", " ".repeat(600))] {
            write(&dir, name, bad, t);
            assert!(open().is_none());
        }
        write(&dir, name, "0", UNIX_EPOCH);
        assert!(open().is_none());
        write(&dir, name, "0", t);
    }
    let flag = dir.join("state.txt");
    write(&dir, "state.txt", "1", game.start - Duration::from_millis(1));
    assert!(signals::flag(&flag, game.start).is_none());
    write(&dir, "state.txt", "1", SystemTime::now() + Duration::from_secs(60));
    assert!(signals::flag(&flag, game.start).is_none());
    write(&dir, "state.txt", "1", SystemTime::now() + Duration::from_secs(1));
    let alias = cache.join(r"MOD_STORAGE\minidoracatimeguardfor42\minidoracatimeguard\");
    assert!(signals::Session::open(game, cache, &alias, true).is_some());
    let lock = signals::lock(&dir).unwrap();
    assert!(open().is_none());
    assert!(signals::Session::open(game, cache, &dir, true).is_some());
    drop(lock);
    assert!(open().is_some());
}

fn order() -> Vec<&'static str> {
    ORDER.with(|order| std::mem::take(&mut *order.borrow_mut()))
}

/// E18（9950X3D 2026-12-15，42.23.0）：畫組字中的工具被強制結束，留下「組字開始」；換上 --state-dir 的新工具、
/// 等到它的心跳就打字，第一個鍵叫出一塊舊組字視窗，28 ms 出現、89 ms 才被新工具第一輪的「結束」收掉。
/// 舊寫法在啟動時、第一次配對與看 PZ 之前就寫了心跳；同一輪內也是先寫心跳才送「結束」。
#[test]
fn ready_heartbeat_comes_after_the_startup_end_was_posted_to_pz() {
    use windows::Win32::UI::WindowsAndMessaging::{CreateWindowExW, DestroyWindow, WINDOW_EX_STYLE, WS_POPUP};
    let temp = Cache::new("ready");
    let cache = &temp.0;
    let dir = cache.join(PRIVATE);
    fs::create_dir_all(&dir).unwrap();
    // 代替 PZ：本執行緒的隱藏視窗（不搶前景），它的預設輸入法視窗收「結束」
    let pz = unsafe { CreateWindowExW(WINDOW_EX_STYLE(0), w!("STATIC"), w!(""), WS_POPUP, 0, 0, 1, 1, None, None, None, None) }.unwrap();
    let ime = unsafe { ImmGetDefaultIMEWnd(pz) };
    assert!(!ime.0.is_null(), "測試前提：執行緒有預設輸入法視窗");
    let game = game::Game { hwnd: pz, ..game(1) };
    let t = game.start + Duration::from_secs(2);
    write(cache, "version.txt", "42.23.0 bda9fe80f6", t);
    write(&dir, "state.txt", "1", t);
    write(&dir, "exiting.txt", "0", t);
    order();
    let mut g = Guard::new();
    g.announce = Some(dir.clone());
    g.pair(Some(game), cache, &dir, true);
    assert!(g.session.is_some());
    assert!(!dir.join("heartbeat.txt").exists(), "配對了也還沒看過 PZ：不能宣告");
    g.preedit_on = Some((pz, unsafe { GetWindowThreadProcessId(pz, None) })); // 這一輪看到 PZ 在前景（switch_tick 設的）
    g.tick(false, true, false); // 開關關著：只送啟動那一次「結束」
    assert_eq!(order(), ["end", "heartbeat"], "「結束」要比心跳先送出");
    assert!(dir.join("heartbeat.txt").exists());
    let mut msg = MSG::default();
    let ended = unsafe { PeekMessageW(&mut msg, Some(ime), WM_IME_ENDCOMPOSITION, WM_IME_ENDCOMPOSITION, PM_REMOVE) };
    assert!(ended.as_bool(), "「結束」確實排進 PZ 輸入法視窗的佇列");
    drop(g);
    unsafe { DestroyWindow(pz).unwrap() };
}

#[test]
fn without_a_game_ready_is_announced_once_and_never_kept_alive() {
    // 先開工具、等就緒再開遊戲：第一輪就宣告，不等配對；之後未配對不續寫
    let temp = Cache::new("nogame");
    let dir = temp.0.join(PRIVATE);
    fs::create_dir_all(&dir).unwrap();
    let beat = dir.join("heartbeat.txt");
    order();
    let mut g = Guard::new();
    g.announce = Some(dir.clone());
    g.tick(false, true, true);
    assert!(beat.exists());
    assert_eq!(order(), ["heartbeat"]);
    fs::remove_file(&beat).unwrap();
    g.tick(false, true, true);
    assert!(!beat.exists(), "未配對絕不續寫");
}
