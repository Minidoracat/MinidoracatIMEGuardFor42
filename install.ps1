# Minidoracat IME Guard（MinidoracatIMEGuardFor42）配套工具 pz-ime-guard 的安裝選單。在一般 PowerShell（不需要系統管理員）貼上：
#   irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex
#   中國大陸：irm https://imeguard.minidoracat.com/install.ps1 | iex
# 不開選單直接安裝或更新：& ([scriptblock]::Create((irm <同一個網址>))) -NoMenu；解除安裝改帶 -Uninstall。
# 兩個指令都讀 main 上的這份，推上 main 就上線：先跑 tests/install_test.py 與 tests/mirror_test.mjs。
param([switch]$NoMenu, [switch]$Uninstall)

# 包在子作用域：irm | iex 跑在玩家自己的視窗裡，函式與 $ErrorActionPreference 不能留在那裡
& {
param([bool]$NoMenu, [bool]$Uninstall)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"  # Windows PowerShell 5.1 顯示下載進度條會慢上數十倍
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

# mirror/_worker.js 送出這份腳本時把下一行換成它自己的網域：用鏡像指令的人先走鏡像，失敗再退回 GitHub
$Mirror = ""
$GitHub = "https://github.com/Minidoracat/MinidoracatIMEGuardFor42"
# 以下四項和工具一字不差：mutex 與退出事件名在 tools/pz-ime-guard/src/main.rs，捷徑檔名、參數、描述在 startup.rs；改一邊要改另一邊
$Named = "Local\pz-ime-guard-"
$StartupDir = [Environment]::GetFolderPath("Startup")
$LinkArgs = "--startup"
$Brand = "MinidoracatIMEGuardFor42 pz-ime-guard (start at logon)"
$UA = "pz-ime-guard-installer"

# 解除安裝會遞迴刪除安裝資料夾：LOCALAPPDATA 不是磁碟機開頭的絕對路徑就不做
if ($env:LOCALAPPDATA -notmatch '^[A-Za-z]:\\') { throw "LOCALAPPDATA is not an absolute path: '$env:LOCALAPPDATA'" }
$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\pz-ime-guard"
$Exe = Join-Path $InstallDir "pz-ime-guard.exe"
$Link = Join-Path $StartupDir "pz-ime-guard.lnk"
$Settings = if ($env:USERPROFILE) { Join-Path $env:USERPROFILE "Zomboid\Lua\MinidoracatIMEGuard" }

$Texts = @{
    title         = @{ tw = "Minidoracat IME Guard：配套工具 pz-ime-guard 安裝程式"; cn = "Minidoracat IME Guard：配套工具 pz-ime-guard 安装程序"; en = "Minidoracat IME Guard: pz-ime-guard companion tool installer"; ja = "Minidoracat IME Guard：連携ツール pz-ime-guard インストーラー"; ko = "Minidoracat IME Guard: 보조 도구 pz-ime-guard 설치 프로그램" }
    checking      = @{ tw = "正在查詢最新版…"; cn = "正在查询最新版…"; en = "Checking for the latest version…"; ja = "最新版を確認しています…"; ko = "최신 버전을 확인하는 중…" }
    latest        = @{ tw = "最新版：{0}（{1}）"; cn = "最新版：{0}（{1}）"; en = "Latest version: {0} ({1})"; ja = "最新版：{0}（{1}）"; ko = "최신 버전: {0} ({1})" }
    mirror        = @{ tw = "鏡像"; cn = "镜像"; en = "mirror"; ja = "ミラー"; ko = "미러" }
    latest_fail   = @{ tw = "查不到最新版。"; cn = "查询不到最新版。"; en = "Could not check for the latest version."; ja = "最新版を確認できませんでした。"; ko = "최신 버전을 확인하지 못했습니다." }
    not_installed = @{ tw = "尚未安裝"; cn = "尚未安装"; en = "Not installed"; ja = "未インストール"; ko = "설치되지 않음" }
    installed     = @{ tw = "已安裝 {0}"; cn = "已安装 {0}"; en = "Installed {0}"; ja = "インストール済み {0}"; ko = "설치됨 {0}" }
    unknown_ver   = @{ tw = "版本不明"; cn = "版本未知"; en = "unknown version"; ja = "バージョン不明"; ko = "버전 알 수 없음" }
    update        = @{ tw = "有新版"; cn = "有新版"; en = "update available"; ja = "新しいバージョンがあります"; ko = "새 버전 있음" }
    current       = @{ tw = "已是最新版"; cn = "已是最新版"; en = "up to date"; ja = "最新です"; ko = "최신 버전" }
    newer         = @{ tw = "比最新版還新"; cn = "比最新版还新"; en = "newer than the latest release"; ja = "最新版より新しい"; ko = "최신 릴리스보다 새 버전" }
    running       = @{ tw = "執行中"; cn = "运行中"; en = "running"; ja = "実行中"; ko = "실행 중" }
    auto          = @{ tw = "登入 Windows 時自動啟動：{0}"; cn = "登录 Windows 时自动启动：{0}"; en = "Start when you sign in to Windows: {0}"; ja = "Windows サインイン時に自動実行：{0}"; ko = "Windows 로그인 시 자동 실행: {0}" }
    auto_on       = @{ tw = "開"; cn = "开"; en = "on"; ja = "オン"; ko = "켜짐" }
    auto_off      = @{ tw = "關"; cn = "关"; en = "off"; ja = "オフ"; ko = "꺼짐" }
    auto_stale    = @{ tw = "開，但捷徑指向 {0}（啟動這裡的新版後會自動改過來）"; cn = "开，但快捷方式指向 {0}（启动这里的新版后会自动改过来）"; en = "on, but the shortcut points to {0} (starting the version installed here fixes it)"; ja = "オン（ショートカットの参照先は {0}。ここにインストールした版を起動すると自動で直ります）"; ko = "켜짐 (바로 가기가 {0}을(를) 가리킴, 여기 설치한 버전을 실행하면 자동으로 바뀝니다)" }
    auto_foreign  = @{ tw = "無法設定：「啟動」資料夾裡的 pz-ime-guard.lnk 不是本工具建立的"; cn = "无法设置：「启动」文件夹里的 pz-ime-guard.lnk 不是本工具创建的"; en = "unavailable: pz-ime-guard.lnk in your Startup folder was not created by this tool"; ja = "設定できません：スタートアップフォルダーの pz-ime-guard.lnk はこのツールが作成したものではありません"; ko = "설정할 수 없음: 시작 프로그램 폴더의 pz-ime-guard.lnk는 이 도구가 만든 것이 아닙니다" }
    m_install     = @{ tw = "安裝 {0} 並啟動"; cn = "安装 {0} 并启动"; en = "Install {0} and start it"; ja = "{0} をインストールして起動"; ko = "{0} 설치 후 실행" }
    m_update      = @{ tw = "更新到 {0} 並啟動"; cn = "更新到 {0} 并启动"; en = "Update to {0} and start it"; ja = "{0} に更新して起動"; ko = "{0}(으)로 업데이트 후 실행" }
    m_reinstall   = @{ tw = "重新安裝 {0} 並啟動"; cn = "重新安装 {0} 并启动"; en = "Reinstall {0} and start it"; ja = "{0} を再インストールして起動"; ko = "{0} 다시 설치 후 실행" }
    m_replace     = @{ tw = "改裝 {0} 並啟動"; cn = "改装为 {0} 并启动"; en = "Replace with {0} and start it"; ja = "{0} に置き換えて起動"; ko = "{0}(으)로 교체 후 실행" }
    m_retry       = @{ tw = "重新查詢"; cn = "重新查询"; en = "Check again"; ja = "もう一度確認"; ko = "다시 확인" }
    m_auto_on     = @{ tw = "登入 Windows 時自動啟動：改成開"; cn = "登录 Windows 时自动启动：改为开"; en = "Start when you sign in to Windows: turn on"; ja = "Windows サインイン時に自動実行：オンにする"; ko = "Windows 로그인 시 자동 실행: 켜기" }
    m_auto_off    = @{ tw = "登入 Windows 時自動啟動：改成關"; cn = "登录 Windows 时自动启动：改为关"; en = "Start when you sign in to Windows: turn off"; ja = "Windows サインイン時に自動実行：オフにする"; ko = "Windows 로그인 시 자동 실행: 끄기" }
    m_uninstall   = @{ tw = "解除安裝"; cn = "卸载"; en = "Uninstall"; ja = "アンインストール"; ko = "제거" }
    m_ui          = @{ tw = "選單語言 / Menu language"; cn = "菜单语言 / Menu language"; en = "Menu language"; ja = "メニューの言語 / Menu language"; ko = "메뉴 언어 / Menu language" }
    m_quit        = @{ tw = "離開"; cn = "退出"; en = "Quit"; ja = "終了"; ko = "종료" }
    prompt        = @{ tw = "輸入選項後按 Enter"; cn = "输入选项后按 Enter"; en = "Enter an option and press Enter"; ja = "番号を入力して Enter を押してください"; ko = "번호를 입력하고 Enter를 누르세요" }
    valid_keys    = @{ tw = "可用按鍵：{0}"; cn = "可用按键：{0}"; en = "Available keys: {0}"; ja = "使えるキー：{0}"; ko = "사용 가능한 키: {0}" }
    press_enter   = @{ tw = "按 Enter 回到選單"; cn = "按 Enter 返回菜单"; en = "Press Enter to return to the menu"; ja = "Enter でメニューに戻ります"; ko = "Enter를 누르면 메뉴로 돌아갑니다" }
    downloading   = @{ tw = "下載 {0}…"; cn = "下载 {0}…"; en = "Downloading {0}…"; ja = "{0} をダウンロードしています…"; ko = "{0} 다운로드 중…" }
    sha_ok        = @{ tw = "下載完成，SHA-256 驗證通過"; cn = "下载完成，SHA-256 校验通过"; en = "Downloaded; SHA-256 verified"; ja = "ダウンロード完了、SHA-256 を確認しました"; ko = "다운로드 완료, SHA-256 확인됨" }
    sha_missing   = @{ tw = ".sha256 裡找不到 {0} 的雜湊值。"; cn = ".sha256 里找不到 {0} 的哈希值。"; en = "No hash for {0} in the .sha256 file."; ja = ".sha256 に {0} のハッシュがありません。"; ko = ".sha256 파일에 {0}의 해시가 없습니다." }
    sha_bad       = @{ tw = "SHA-256 不符！預期 {0}，實際 {1}。"; cn = "SHA-256 不符！预期 {0}，实际 {1}。"; en = "SHA-256 mismatch! Expected {0}, got {1}."; ja = "SHA-256 が一致しません。期待値 {0}、実際 {1}。"; ko = "SHA-256 불일치! 예상 {0}, 실제 {1}." }
    mirror_fail   = @{ tw = "鏡像下載失敗（{0}），改從 GitHub 下載同一版。"; cn = "镜像下载失败（{0}），改从 GitHub 下载同一版。"; en = "Mirror download failed ({0}); getting the same version from GitHub."; ja = "ミラーからのダウンロードに失敗しました（{0}）。同じバージョンを GitHub から取得します。"; ko = "미러 다운로드 실패({0}), 같은 버전을 GitHub에서 받습니다." }
    stopping      = @{ tw = "正在請執行中的 pz-ime-guard 結束…"; cn = "正在让运行中的 pz-ime-guard 退出…"; en = "Asking the running pz-ime-guard to quit…"; ja = "実行中の pz-ime-guard を終了しています…"; ko = "실행 중인 pz-ime-guard를 종료하는 중…" }
    cannot_stop   = @{ tw = "pz-ime-guard 還在執行：請關掉它開著的對話框，或在系統匣（^ 裡）右鍵圖示 →「結束」，再選一次。"; cn = "pz-ime-guard 仍在运行：请关闭它打开的对话框，或在系统托盘（^ 里）右键图标 →「退出」，然后再选一次。"; en = "pz-ime-guard is still running. Close any pz-ime-guard dialog, or right-click its tray icon (under ^) → Quit, then try again."; ja = "pz-ime-guard がまだ実行中です。開いているダイアログを閉じるか、システムトレイ（^ の中）のアイコンを右クリック →「終了」してから、もう一度選んでください。"; ko = "pz-ime-guard가 아직 실행 중입니다. 열려 있는 대화 상자를 닫거나 시스템 트레이(^ 안)의 아이콘을 우클릭 →「종료」한 뒤 다시 선택하세요." }
    installed_to  = @{ tw = "已安裝到 {0}"; cn = "已安装到 {0}"; en = "Installed to {0}"; ja = "{0} にインストールしました"; ko = "{0}에 설치했습니다" }
    started       = @{ tw = "已啟動，系統匣（^ 裡）會出現鍵帽圖示。之後要更新或解除安裝，再執行同一個指令。"; cn = "已启动，系统托盘（^ 里）会出现键帽图标。之后要更新或卸载，再运行同一个命令。"; en = "Started. Look for the keycap icon in the system tray (under ^). Run the same command again to update or uninstall."; ja = "起動しました。システムトレイ（^ の中）にキーキャップのアイコンが表示されます。更新やアンインストールは同じコマンドをもう一度実行してください。"; ko = "실행했습니다. 시스템 트레이(^ 안)에 키캡 아이콘이 표시됩니다. 업데이트나 제거는 같은 명령을 다시 실행하세요." }
    ask_auto      = @{ tw = "要在登入 Windows 時自動啟動 pz-ime-guard 嗎？輸入 y 開啟，按 Enter 略過"; cn = "要在登录 Windows 时自动启动 pz-ime-guard 吗？输入 y 开启，按 Enter 跳过"; en = "Start pz-ime-guard automatically when you sign in to Windows? Type y to turn on, or press Enter to skip"; ja = "Windows サインイン時に pz-ime-guard を自動実行しますか？ y でオン、Enter でスキップ"; ko = "Windows 로그인 시 pz-ime-guard를 자동 실행할까요? 켜려면 y, 건너뛰려면 Enter" }
    auto_on_done  = @{ tw = "已開啟登入 Windows 時自動啟動。"; cn = "已开启登录 Windows 时自动启动。"; en = "Start at Windows sign-in is now on."; ja = "Windows サインイン時の自動実行をオンにしました。"; ko = "Windows 로그인 시 자동 실행을 켰습니다." }
    auto_off_done = @{ tw = "已關閉登入 Windows 時自動啟動。"; cn = "已关闭登录 Windows 时自动启动。"; en = "Start at Windows sign-in is now off."; ja = "Windows サインイン時の自動実行をオフにしました。"; ko = "Windows 로그인 시 자동 실행을 껐습니다." }
    auto_bad      = @{ tw = "寫入捷徑後回讀不符：{0}"; cn = "写入快捷方式后回读不符：{0}"; en = "The shortcut did not read back as written: {0}"; ja = "書き込んだショートカットを読み直すと一致しません：{0}"; ko = "바로 가기를 쓴 뒤 다시 읽은 내용이 다릅니다: {0}" }
    tray_stale    = @{ tw = "工具系統匣選單裡的勾，要等它下次啟動才會更新。"; cn = "工具系统托盘菜单里的勾选，要等它下次启动才会更新。"; en = "The checkmark in the tool's tray menu updates the next time the tool starts."; ja = "ツールのトレイメニューのチェックは、次にツールを起動したときに更新されます。"; ko = "도구 트레이 메뉴의 체크 표시는 다음에 도구를 실행할 때 바뀝니다." }
    need_install  = @{ tw = "請先安裝。"; cn = "请先安装。"; en = "Install it first."; ja = "先にインストールしてください。"; ko = "먼저 설치하세요." }
    confirm_rm    = @{ tw = "解除安裝會結束 pz-ime-guard，刪除 {0} 與自動啟動捷徑。輸入 y 確認，按 Enter 取消"; cn = "卸载会退出 pz-ime-guard，删除 {0} 和自动启动快捷方式。输入 y 确认，按 Enter 取消"; en = "Uninstalling quits pz-ime-guard and deletes {0} and the sign-in shortcut. Type y to confirm, or press Enter to cancel"; ja = "アンインストールすると pz-ime-guard を終了し、{0} と自動実行のショートカットを削除します。y で確認、Enter でキャンセル"; ko = "제거하면 pz-ime-guard를 종료하고 {0} 및 자동 실행 바로 가기를 삭제합니다. 확인하려면 y, 취소하려면 Enter" }
    removed       = @{ tw = "已解除安裝。"; cn = "已卸载。"; en = "Uninstalled."; ja = "アンインストールしました。"; ko = "제거했습니다." }
    nothing       = @{ tw = "沒有安裝，不需要解除安裝。"; cn = "没有安装，不需要卸载。"; en = "Not installed; nothing to uninstall."; ja = "インストールされていないため、アンインストールは不要です。"; ko = "설치되어 있지 않아 제거할 것이 없습니다." }
    settings_kept = @{ tw = "設定保留在 {0}；不再使用可以自行刪除。"; cn = "设置保留在 {0}；不再使用可以自行删除。"; en = "Settings are kept in {0}; delete it yourself if you no longer need them."; ja = "設定は {0} に残しています。不要なら手動で削除してください。"; ko = "설정은 {0}에 남아 있습니다. 더 이상 필요 없으면 직접 삭제하세요." }
    error         = @{ tw = "發生錯誤：{0}"; cn = "发生错误：{0}"; en = "Error: {0}"; ja = "エラー：{0}"; ko = "오류: {0}" }
}

# 和工具的介面語言同一套對應（main.rs 的 strings()）。先讀使用者設定的顯示語言：
# Windows PowerShell 5.1 在 UTF-8 等主控台字碼頁下，Get-UICulture 可能把中文報成 en-US
function Get-UiKind([string]$culture) {
    if ($culture -match '^zh-(TW|HK|MO)' -or $culture -match 'Hant') { return "tw" }
    if ($culture -like "zh*") { return "cn" }
    if ($culture -like "ja*") { return "ja" }
    if ($culture -like "ko*") { return "ko" }
    return "en"
}
$DisplayLang = @((Get-ItemProperty "HKCU:\Control Panel\Desktop" -Name PreferredUILanguages -ErrorAction SilentlyContinue).PreferredUILanguages)[0]
if (-not $DisplayLang) { $DisplayLang = (Get-UICulture).Name }
# 放在雜湊表裡讓函式能改（[L] 切換）：用 & ([scriptblock]::Create(...)) 執行時 $script: 指的是呼叫端
$Menu = @{ Ui = Get-UiKind $DisplayLang }
$Interactive = -not [Console]::IsOutputRedirected -and $env:TERM -ne "dumb"

function T([string]$key) {
    $s = $Texts[$key][$Menu.Ui]
    if ($args.Count -gt 0) { return [string]::Format($s, $args) }
    return $s
}

function Write-Tint([string]$text, [string]$color, [switch]$NoNewline) {
    if ($Interactive -and -not $env:NO_COLOR) { Write-Host $text -ForegroundColor $color -NoNewline:$NoNewline }
    else { Write-Host $text -NoNewline:$NoNewline }
}

function Write-MenuKey([string]$key) { Write-Tint "[$key] " Cyan -NoNewline }

function Read-Choice([string]$text) {
    $answer = Read-Host $text
    # 輸入被關閉（例如用管線餵答案）時停下，不要在選單裡無限循環
    if ($null -eq $answer) { throw "input closed" }
    return $answer.Trim()
}

## 執行中的工具：單一實例 mutex 在就是在跑（--state-dir 的測試實例不建它，不受影響）
function Test-Running {
    $m = $null
    try {
        if ([Threading.Mutex]::TryOpenExisting($Named + "single-instance", [ref]$m)) { $m.Dispose(); return $true }
        return $false
    } catch { return $true }  # 存在但開不了（例如以系統管理員身分執行的那份）：當成還在跑，不動檔案
}

## 請工具自己結束（和系統匣「結束」同一條路）。0.1.4 以前沒有退出事件；開著對話框時工具要等對話框關掉才會走
function Stop-Guard {
    if (-not (Test-Running)) { return }
    Write-Host (T "stopping")
    $sent = $false
    $ev = $null
    try {
        if ([Threading.EventWaitHandle]::TryOpenExisting($Named + "quit", [ref]$ev)) {
            # 用完立刻關：握著 handle 時，新啟動的工具會拿到同一顆已觸發的事件，一啟動就退出
            try { $sent = $ev.Set() } finally { $ev.Dispose() }
        }
    } catch { }
    if ($sent) {
        for ($i = 0; $i -lt 50; $i++) {
            Start-Sleep -Milliseconds 100
            if (-not (Test-Running)) { return }
        }
        # 請不動就把事件收回：不然玩家關掉對話框後工具會自己結束，卻沒有新版接手
        $ev = $null
        try {
            if ([Threading.EventWaitHandle]::TryOpenExisting($Named + "quit", [ref]$ev)) { try { [void]$ev.Reset() } finally { $ev.Dispose() } }
        } catch { }
    }
    throw (T "cannot_stop")
}

## 兩個來源同一種問法：不跟 /releases/latest 的轉址，從 Location 讀 tag（GitHub 是完整網址，鏡像是相對網址）
function Get-Tag([string]$base) {
    $req = [Net.HttpWebRequest]::Create("$base/releases/latest")
    $req.Method = "HEAD"; $req.AllowAutoRedirect = $false; $req.UserAgent = $UA; $req.Timeout = 10000
    $resp = $req.GetResponse()
    try { $location = $resp.Headers["Location"] } finally { $resp.Close() }
    # tag 是 v<PZ 版本>-<工具版本>，附件 pz-ime-guard-<工具版本>.exe：release.yml、mirror/_worker.js 用同一個格式
    if ($location -match '/releases/tag/(v\d{1,4}\.\d{1,4}\.\d{1,4}-(\d{1,4}\.\d{1,4}\.\d{1,4}))$') {
        return @{ Tag = $Matches[1]; Version = $Matches[2]; Base = $base }
    }
    throw "$base/releases/latest -> '$location'"
}

function Get-Latest {
    $sources = @($GitHub)
    if ($Mirror) { $sources = @($Mirror, $GitHub) }
    foreach ($source in $sources) {
        try { return Get-Tag $source } catch { $last = $_ }
    }
    throw $last
}

function Save-Exe($release, [string]$dir) {
    $name = "pz-ime-guard-$($release.Version).exe"
    $url = "$($release.Base)/releases/download/$($release.Tag)/$name"
    $file = Join-Path $dir $name
    Write-Tint ("[…] " + (T "downloading" $name)) Cyan
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $file -UserAgent $UA -TimeoutSec 120
    Invoke-WebRequest -UseBasicParsing -Uri "$url.sha256" -OutFile "$file.sha256" -UserAgent $UA -TimeoutSec 30
    $expected = $null
    foreach ($line in [IO.File]::ReadAllLines("$file.sha256")) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$' -and $Matches[2] -eq $name) { $expected = $Matches[1].ToLowerInvariant(); break }
    }
    if (-not $expected) { throw (T "sha_missing" $name) }
    # 不用 Get-FileHash：從 PowerShell 7 開的 Windows PowerShell 5.1 可能載不到它所在的模組
    $fs = [IO.File]::OpenRead($file)
    try { $actual = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($fs)) -replace '-', '').ToLowerInvariant() }
    finally { $fs.Dispose() }
    if ($actual -ne $expected) { throw (T "sha_bad" $expected $actual) }
    return $file
}

## 鏡像下載或驗證失敗時，向 GitHub 拿同一個 tag：不改裝玩家沒看過的另一版
function Get-Exe($release, [string]$dir) {
    try { return Save-Exe $release $dir }
    catch {
        if ($release.Base -eq $GitHub) { throw }
        Write-Tint ("[!] " + (T "mirror_fail" $_.Exception.Message)) Yellow
        return Save-Exe @{ Tag = $release.Tag; Version = $release.Version; Base = $GitHub } $dir
    }
}

function Install-Tool($release) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("pz-ime-guard-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        $new = Get-Exe $release $tmp
        Write-Tint ("[✓] " + (T "sha_ok")) Green
        Stop-Guard  # 驗完才請舊版結束：下載失敗不能讓玩家的工具白白被關掉
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        for ($i = 0; ; $i++) {
            # 程序剛結束時 exe 可能還被鎖住一下
            try { [IO.File]::Copy($new, $Exe, $true); break }
            catch { if ($i -ge 30) { throw }; Start-Sleep -Milliseconds 100 }
        }
        Write-Tint ("[✓] " + (T "installed_to" $Exe)) Green
        Start-Process -FilePath $Exe
        Write-Tint (T "started") Yellow
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Get-InstalledVersion {
    if (-not (Test-Path -LiteralPath $Exe)) { return "" }
    $v = [string](Get-Item -LiteralPath $Exe).VersionInfo.ProductVersion
    if ($v.Trim()) { return $v.Trim() }
    return "?"
}

## 和 startup.rs 的 is_ours 一樣一字不差（-ceq）：同名但參數或描述不同的捷徑是別人的，不覆寫也不刪
function Get-AutoStart {
    if (-not (Test-Path -LiteralPath $Link)) { return @{ State = "off" } }
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($Link)
    if (-not ($lnk.Arguments -ceq $LinkArgs -and $lnk.Description -ceq $Brand)) { return @{ State = "foreign" } }
    if ($lnk.TargetPath -and $lnk.TargetPath -eq $Exe) { return @{ State = "on" } }
    return @{ State = "stale"; Target = $lnk.TargetPath }
}

function Set-AutoStart([bool]$on) {
    $state = (Get-AutoStart).State
    if ($state -eq "foreign") { throw (T "auto_foreign") }
    if ($on) {
        if (-not (Test-Path -LiteralPath $Exe)) { throw (T "need_install") }
        $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($Link)
        $lnk.TargetPath = $Exe
        $lnk.Arguments = $LinkArgs
        $lnk.Description = $Brand
        $lnk.Save()
        if ((Get-AutoStart).State -ne "on") { throw (T "auto_bad" $Link) }
        Write-Tint ("[✓] " + (T "auto_on_done")) Green
    } else {
        if ($state -ne "off") { Remove-Item -LiteralPath $Link -Force }
        Write-Tint ("[✓] " + (T "auto_off_done")) Green
    }
    if (Test-Running) { Write-Host (T "tray_stale") }
}

## 只刪程式與我們的捷徑；設定在 PZ 使用者資料夾，移除再重裝時要留著
function Uninstall-Tool {
    $auto = (Get-AutoStart).State
    $ours = $auto -eq "on" -or $auto -eq "stale"
    if (-not (Test-Path -LiteralPath $InstallDir) -and -not $ours) { Write-Host (T "nothing"); return }
    Stop-Guard
    if (Test-Path -LiteralPath $InstallDir) {
        for ($i = 0; ; $i++) {
            # 和安裝一樣：程序剛結束時 exe 可能還被鎖住一下；刪不掉就連捷徑也留著，重選一次即可
            try { Remove-Item -LiteralPath $InstallDir -Recurse -Force; break }
            catch { if ($i -ge 30) { throw }; Start-Sleep -Milliseconds 100 }
        }
    }
    if ($ours) { Remove-Item -LiteralPath $Link -Force }
    Write-Tint ("[✓] " + (T "removed")) Green
    if ($Settings -and (Test-Path -LiteralPath $Settings)) { Write-Host (T "settings_kept" $Settings) }
}

function Get-Status([string]$installed, $release) {
    $local = $installed -as [version]
    if (-not $release -or -not $local) { return "" }
    $latest = [version]$release.Version
    if ($local -lt $latest) { return "update" }
    if ($local -gt $latest) { return "newer" }
    return "current"
}

function Show-Menu {
    $release = $null
    $lookup = $true
    while ($true) {
        if ($Interactive) { Clear-Host }
        Write-Tint (T "title") Cyan
        if ($lookup) { Write-Host (T "checking") }
        elseif ($release) {
            $source = if ($release.Base -eq $GitHub) { "GitHub" } else { T "mirror" }
            Write-Host (T "latest" $release.Version $source)
        } else { Write-Tint (T "latest_fail") Yellow }
        Write-Host ""

        $installed = Get-InstalledVersion
        $status = Get-Status $installed $release
        $running = Test-Running
        if ($installed) {
            $label = if ($installed -eq "?") { T "installed" (T "unknown_ver") } else { T "installed" $installed }
            if ($status) {
                $color = if ($status -eq "current") { "Green" } else { "Yellow" }
                Write-Host ($label + "  ") -NoNewline
                Write-Tint (T $status) $color -NoNewline
            } else { Write-Host $label -NoNewline }
        } else { Write-Host (T "not_installed") -NoNewline }
        if ($running) { Write-Host ("  (" + (T "running") + ")") } else { Write-Host "" }
        Write-Tint ("    " + $Exe) DarkGray
        $auto = Get-AutoStart
        $autoText = switch ($auto.State) {
            "on" { T "auto_on" }
            "off" { T "auto_off" }
            "stale" { T "auto_stale" $auto.Target }
            default { T "auto_foreign" }
        }
        Write-Host (T "auto" $autoText)
        Write-Host ""
        if ($lookup) {
            $lookup = $false
            try { $release = Get-Latest } catch { $release = $null }
            continue
        }

        $keys = @()
        if ($release) {
            $action = if (-not $installed) { "m_install" } elseif ($status -eq "update") { "m_update" } elseif ($status -eq "current") { "m_reinstall" } else { "m_replace" }
            Write-MenuKey 1; Write-Host (T $action $release.Version)
            $keys += "1"
        } else {
            Write-MenuKey R; Write-Host (T "m_retry")
            $keys += "R"
        }
        if ($auto.State -ne "foreign" -and ($installed -or $auto.State -ne "off")) {
            $toggle = if ($auto.State -eq "off") { "m_auto_on" } else { "m_auto_off" }
            Write-MenuKey 2; Write-Host (T $toggle)
            $keys += "2"
        }
        if ($installed -or $auto.State -eq "on" -or $auto.State -eq "stale") {
            Write-MenuKey 3; Write-Tint (T "m_uninstall") Red
            $keys += "3"
        }
        Write-Tint "----------------------------------------" DarkGray
        Write-MenuKey L; Write-Host ((T "m_ui") + "   ") -NoNewline
        Write-MenuKey Q; Write-Host (T "m_quit")
        $keys += "L", "Q"
        do {
            $choice = (Read-Choice (T "prompt")).ToUpperInvariant()
            if ($keys -contains $choice) { break }
            Write-Tint (T "valid_keys" ($keys -join ", ")) Yellow
        } while ($true)
        if ($choice -eq "Q") { return }
        if ($choice -eq "R") { $lookup = $true; continue }
        if ($choice -eq "L") {
            Write-MenuKey 1; Write-Host "繁體中文   " -NoNewline
            Write-MenuKey 2; Write-Host "简体中文   " -NoNewline
            Write-MenuKey 3; Write-Host "English   " -NoNewline
            Write-MenuKey 4; Write-Host "日本語   " -NoNewline
            Write-MenuKey 5; Write-Host "한국어"
            switch (Read-Choice ">") { "1" { $Menu.Ui = "tw" } "2" { $Menu.Ui = "cn" } "3" { $Menu.Ui = "en" } "4" { $Menu.Ui = "ja" } "5" { $Menu.Ui = "ko" } }
            continue
        }
        try {
            switch ($choice) {
                "1" {
                    Install-Tool $release
                    # 裝進 AppData 後玩家不容易找到 exe：第一次裝問一次要不要登入時自動啟動（工具預設關，要明示同意）
                    if (-not $installed -and (Get-AutoStart).State -eq "off" -and (Read-Choice (T "ask_auto")) -eq "y") { Set-AutoStart $true }
                }
                "2" { Set-AutoStart ($auto.State -eq "off") }
                "3" {
                    Write-Tint (T "confirm_rm" $InstallDir) Red
                    if ((Read-Choice ">") -eq "y") { Uninstall-Tool }
                }
            }
        } catch {
            Write-Tint ("[!] " + (T "error" $_.Exception.Message)) Red
        }
        Write-Host ""
        Read-Choice (T "press_enter") | Out-Null
    }
}

if ($Uninstall) { Uninstall-Tool }
elseif ($NoMenu) { Install-Tool (Get-Latest) }
else { Show-Menu }
} $NoMenu.IsPresent $Uninstall.IsPresent
# MinidoracatIMEGuardFor42 install.ps1 EOF
