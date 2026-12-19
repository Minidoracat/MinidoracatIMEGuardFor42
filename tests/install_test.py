"""install.ps1 的安裝流程：uv run tests/install_test.py（只用標準庫；Windows PowerShell 必跑，裝了 pwsh 再跑一輪）。

照 irm | iex 的方式載入，對本機的假 GitHub（/gh）與假鏡像（/mirror）真的跑安裝、更新、解除安裝與選單。隔離做法：
- 驅動腳本定義 Start-Process 蓋掉 cmdlet，不會啟動任何 exe；LOCALAPPDATA、USERPROFILE、TEMP 指到暫存目錄。
- 換掉腳本裡四個各佔一行的字面值：$Mirror、$GitHub、$StartupDir 與具名物件前綴。具名物件整個登入工作階段共用，
  不換的話測試會把玩家真的在跑的工具請走。
"""
from __future__ import annotations

import hashlib
import http.server
import re
import shutil
import subprocess
import tempfile
import threading
import time
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RAW_SCRIPT = (ROOT / "install.ps1").read_bytes()
SCRIPT = RAW_SCRIPT.decode("utf-8")
TAG, VER = "v42.23.0-0.3.2", "0.3.2"
EXE = f"pz-ime-guard-{VER}.exe"
GOOD = b"MZ fake pz-ime-guard 0.3.2"
OLD = b"MZ fake pz-ime-guard 0.3.1"
SHA = hashlib.sha256(GOOD).hexdigest().upper()


class Site:
    """fail 裡的來源（gh／mirror）全部回 500；bad 裡的來源給被換掉的 exe。"""

    def __init__(self) -> None:
        self.fail: set[str] = set()
        self.bad: set[str] = set()
        self.hits: list[str] = []
        self.scripts: dict[str, bytes] = {}
        site = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_HEAD(self) -> None:
                self.reply(False)

            def do_GET(self) -> None:
                self.reply(True)

            def reply(self, send_body: bool) -> None:
                src, _, rest = self.path.lstrip("/").partition("/")
                site.hits.append(src)
                status, headers, body = 404, {}, b""
                if src == "script":
                    status, body = 200, site.scripts[rest]
                    headers["Content-Type"] = "text/plain; charset=utf-8"
                elif src in site.fail:
                    status = 500
                elif rest == "releases/latest":
                    # GitHub 回完整網址，鏡像回相對網址（mirror/_worker.js）
                    status = 302
                    headers["Location"] = (f"{site.base}/gh" if src == "gh" else "") + f"/releases/tag/{TAG}"
                elif rest == f"releases/download/{TAG}/{EXE}":
                    status, body = 200, b"tampered" if src in site.bad else GOOD
                elif rest == f"releases/download/{TAG}/{EXE}.sha256":
                    status, body = 200, f"{SHA}  {EXE}\r\n".encode()
                self.send_response(status)
                for k, v in headers.items():
                    self.send_header(k, v)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                if send_body:
                    self.wfile.write(body)

            def log_message(self, *args) -> None:
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.base = f"http://127.0.0.1:{self.server.server_port}"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()


SITE = Site()


class Box:
    """一次測試的暫存環境：安裝位置、Startup 資料夾、設定資料夾與自己的具名物件前綴。"""

    def __init__(self, shell: str, mirror: bool = False, lang: str = "en-US") -> None:
        self.shell = shell
        self.tmp = Path(tempfile.mkdtemp(prefix="imeg-install-test-"))
        self.local, self.home, self.temp, self.startup = (self.tmp / n for n in ("local", "home", "temp", "startup"))
        for d in (self.local, self.home, self.temp, self.startup):
            d.mkdir()
        self.exe = self.local / "Programs" / "pz-ime-guard" / "pz-ime-guard.exe"
        self.link = self.startup / "pz-ime-guard.lnk"
        self.named = f"Local\\pz-ime-guard-test-{uuid.uuid4().hex}-"
        code = SCRIPT
        for old, new in (
            ('$Mirror = ""', f'$Mirror = "{SITE.base}/mirror"' if mirror else '$Mirror = ""'),
            ('$GitHub = "https://github.com/Minidoracat/MinidoracatIMEGuardFor42"', f'$GitHub = "{SITE.base}/gh"'),
            ('$StartupDir = [Environment]::GetFolderPath("Startup")', f'$StartupDir = "{self.startup}"'),
            ('$Named = "Local\\pz-ime-guard-"', f'$Named = "{self.named}"'),
        ):
            assert code.count(old) == 1, old
            code = code.replace(old, new)
        key = uuid.uuid4().hex
        SITE.scripts[key] = code.encode("utf-8")
        self.driver = self.tmp / "driver.ps1"
        # 跑完在同一個程序裡新建同名退出事件：安裝腳本若還握著 handle，會拿到同一顆已觸發的事件
        self.driver.write_text(f"""param([string]$Mode)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:LOCALAPPDATA = '{self.local}'
$env:USERPROFILE = '{self.home}'
$env:TEMP = '{self.temp}'
$env:TMP = '{self.temp}'
function Start-Process {{ param([string]$FilePath) Add-Content -LiteralPath '{self.tmp}\\started.txt' -Value $FilePath }}
function Get-ItemProperty {{ return @{{ PreferredUILanguages = @('{lang}') }} }}
$code = Invoke-RestMethod '{SITE.base}/script/{key}'
if ($Mode -eq 'menu') {{ $code | Invoke-Expression }}
else {{ $flags = @{{ $Mode = $true }}; & ([scriptblock]::Create($code)) @flags }}
$created = $false
$ev = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::ManualReset, '{self.named}quit', [ref]$created)
Add-Content -LiteralPath '{self.tmp}\\after.txt' -Value "created=$created signaled=$($ev.WaitOne(0))"
""", encoding="utf-8-sig")

    def run(self, mode: str, keys: str = "") -> subprocess.CompletedProcess:
        SITE.hits.clear()
        cmd = [self.shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(self.driver), mode]
        return subprocess.run(cmd, input=keys, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=60)

    def ok(self, mode: str, keys: str = "") -> str:
        out = self.run(mode, keys)
        assert out.returncode == 0, out.stdout + out.stderr
        return out.stdout

    def started(self) -> list[str]:
        f = self.tmp / "started.txt"
        return f.read_text(encoding="utf-8-sig").split() if f.exists() else []

    def after(self) -> str:
        return (self.tmp / "after.txt").read_text(encoding="utf-8-sig").strip()

    def holder(self, mode: str) -> subprocess.Popen:
        """模擬執行中的工具：respond＝收到退出事件就結束；ignore＝有事件但不理；old＝0.1.4 以前，只有 mutex。"""
        event = "" if mode == "old" else f"$e = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::ManualReset, '{self.named}quit')"
        wait = "[void]$e.WaitOne(30000)" if mode == "respond" else "Start-Sleep -Seconds 30"
        ps = f"$m = New-Object Threading.Mutex($false, '{self.named}single-instance')\n{event}\n[Console]::Out.WriteLine('ready')\n{wait}"
        p = subprocess.Popen([self.shell, "-NoProfile", "-Command", ps], stdout=subprocess.PIPE, text=True)
        assert p.stdout.readline().strip() == "ready"
        return p

    def shortcut(self, description: str | None = None) -> list[str]:
        """description 有值時照這個描述建一個同名捷徑（模擬別的程式）；回傳捷徑的目標、參數、描述。"""
        write = "" if description is None else f"$l.TargetPath = 'C:\\Windows\\notepad.exe'; $l.Arguments = '--startup'; $l.Description = '{description}'; $l.Save()"
        ps = (f"[Console]::OutputEncoding = [Text.Encoding]::UTF8; $l = (New-Object -ComObject WScript.Shell).CreateShortcut('{self.link}'); {write}\n"
              "$l = (New-Object -ComObject WScript.Shell).CreateShortcut($l.FullName); $l.TargetPath; $l.Arguments; $l.Description")
        out = subprocess.run([self.shell, "-NoProfile", "-Command", ps], capture_output=True, text=True, encoding="utf-8", check=True)
        return out.stdout.splitlines()

    def close(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)


def static_checks() -> None:
    assert not RAW_SCRIPT.startswith(b"\xef\xbb\xbf"), "install.ps1 不能有 BOM"
    assert b"\r\n" not in RAW_SCRIPT, "install.ps1 用 LF"
    assert SCRIPT.rstrip().endswith("\n# MinidoracatIMEGuardFor42 install.ps1 EOF"), "檔尾標記（mirror/_worker.js 用它擋截斷）"
    assert SCRIPT.splitlines().count('$Mirror = ""') == 1
    table = SCRIPT.split("$Texts = @{", 1)[1].split("\n}\n", 1)[0].strip().splitlines()
    for line in table:
        assert re.fullmatch(r'\w+ += @\{ tw = "[^"]+"; cn = "[^"]+"; en = "[^"]+"; ja = "[^"]+"; ko = "[^"]+" \}', line.strip()), line


def check_install(shell: str) -> None:
    # 1. 只有 GitHub：全新安裝，啟動安裝位置的 exe 一次，暫存清乾淨，退出事件沒有殘留 handle
    box = Box(shell)
    try:
        out = box.ok("NoMenu")
        assert box.exe.read_bytes() == GOOD
        assert box.started() == [str(box.exe)], box.started()
        assert "mirror" not in SITE.hits and "SHA-256 verified" in out
        assert not any(box.temp.iterdir())
        assert box.after() == "created=True signaled=False"
    finally:
        box.close()

    # 2. 鏡像正常：完全不碰 GitHub
    box = Box(shell, mirror=True)
    try:
        box.ok("NoMenu")
        assert box.exe.read_bytes() == GOOD and "gh" not in SITE.hits, SITE.hits
    finally:
        box.close()

    # 3. 鏡像連不上，或給了被換掉的檔：退回 GitHub，裝的是同一個 tag
    for broken in ("fail", "bad"):
        getattr(SITE, broken).add("mirror")
        box = Box(shell, mirror=True)
        try:
            out = box.ok("NoMenu")
            assert box.exe.read_bytes() == GOOD and "gh" in SITE.hits
            assert ("Mirror download failed" in out) == (broken == "bad"), out
        finally:
            getattr(SITE, broken).clear()
            box.close()

    # 4. 兩邊雜湊都不符：失敗；原本的 exe 沒變、沒有暫存檔、沒有請執行中的工具結束
    SITE.bad.update({"mirror", "gh"})
    box = Box(shell, mirror=True)
    tool = box.holder("respond")
    try:
        box.exe.parent.mkdir(parents=True)
        box.exe.write_bytes(OLD)
        out = box.run("NoMenu")
        assert out.returncode != 0 and "SHA-256 mismatch" in out.stdout + out.stderr
        assert box.exe.read_bytes() == OLD and not any(box.temp.iterdir()) and not box.started()
        time.sleep(0.5)
        assert tool.poll() is None, "下載失敗不能把玩家的工具關掉"
    finally:
        SITE.bad.clear()
        tool.kill()
        box.close()

    # 5. 工具在跑：請它結束、等它放掉 mutex 後才換檔；新工具要拿到全新的退出事件
    box = Box(shell)
    tool = box.holder("respond")
    try:
        box.exe.parent.mkdir(parents=True)
        box.exe.write_bytes(OLD)
        out = box.ok("NoMenu")
        assert tool.wait(5) == 0 and "Asking the running pz-ime-guard to quit" in out
        assert box.exe.read_bytes() == GOOD and box.started() == [str(box.exe)]
        assert box.after() == "created=True signaled=False", box.after()
    finally:
        tool.kill()
        box.close()

    # 6、7. 只有 mutex（舊版），或有事件但不理：不動檔案、不啟動，請玩家自己結束
    for mode, at_least in (("old", 0), ("ignore", 4.5)):
        box = Box(shell)
        tool = box.holder(mode)
        try:
            box.exe.parent.mkdir(parents=True)
            box.exe.write_bytes(OLD)
            t0 = time.monotonic()
            out = box.run("NoMenu")
            assert out.returncode != 0 and "still running" in out.stdout + out.stderr, mode
            assert time.monotonic() - t0 >= at_least, mode
            assert box.exe.read_bytes() == OLD and not box.started() and tool.poll() is None, mode
            if mode == "ignore":
                # 退出事件要收回：玩家關掉對話框後工具不能自己結束
                probe = f"[Threading.EventWaitHandle]::OpenExisting('{box.named}quit').WaitOne(0)"
                left = subprocess.run([shell, "-NoProfile", "-Command", probe], capture_output=True, text=True, check=True).stdout.strip()
                assert left == "False", left
        finally:
            tool.kill()
            box.close()


def check_menu(shell: str) -> None:
    # 選單語言：顯示語言對到五語之一；[L] 切換五語；查不到最新版時只有 [R]
    box = Box(shell, lang="zh-TW")
    try:
        out = box.ok("menu", "L\n2\nL\n3\nL\n4\nL\n5\nQ\n")
        for title in ("pz-ime-guard 安裝程式", "pz-ime-guard 安装程序", "companion tool installer", "pz-ime-guard インストーラー", "pz-ime-guard 설치 프로그램"):
            assert title in out, title
        assert "[1] 安裝 0.3.2 並啟動" in out and "尚未安裝" in out
        assert "[2]" not in out.split("最新版：0.3.2（GitHub）")[1].split("----")[0], "沒裝時沒有自動啟動與解除安裝"
        SITE.fail.add("gh")
        out = box.ok("menu", "Q\n")
        assert "查不到最新版" in out and "[R] 重新查詢" in out and "[1]" not in out
    finally:
        SITE.fail.clear()
        box.close()

    # 第一次從選單安裝會問自動啟動；答 y 後寫出的捷徑和 startup.rs 的 is_ours 一字不差；[2] 關掉；[3] 解除安裝保留設定
    box = Box(shell)
    try:
        # 輸入被導向時 Read-Host 的提示字不會出現在 stdout：用餵進去的答案順序驗證有沒有問
        out = box.ok("menu", "1\ny\n\nQ\n")
        assert box.exe.read_bytes() == GOOD and "Start at Windows sign-in is now on." in out
        assert box.shortcut() == [str(box.exe), "--startup", "MinidoracatIMEGuardFor42 pz-ime-guard (start at logon)"], box.shortcut()
        out = box.ok("menu", "2\n\nQ\n")
        assert "Start when you sign in to Windows: on" in out and not box.link.exists()
        # 已安裝時不再問：要是問了，空行會被當成回答、Q 被「按 Enter 回到選單」吃掉，選單讀到輸入結束就失敗
        out = box.ok("menu", "1\n\nQ\n")
        # 假 exe 沒有版本資源：顯示版本不明，[1] 是改裝
        assert "Installed unknown version" in out and "[1] Replace with 0.3.2 and start it" in out
        settings = box.home / "Zomboid" / "Lua" / "MinidoracatIMEGuard"
        settings.mkdir(parents=True)
        out = box.ok("menu", "3\ny\n\nQ\n")
        assert not box.exe.parent.exists() and settings.exists() and f"Settings are kept in {settings}" in out
    finally:
        box.close()

    # 同名但不是我們建的捷徑：不給開關、不覆寫，-Uninstall 也不刪；我們的捷徑指向別處時照樣認、解除安裝時刪掉
    box = Box(shell)
    try:
        box.ok("NoMenu")
        foreign = box.shortcut("someone else")
        out = box.ok("menu", "Q\n")
        assert "was not created by this tool" in out and "[2]" not in out
        box.ok("Uninstall")
        assert box.shortcut() == foreign and not box.exe.parent.exists()
        box.link.unlink()
        box.shortcut("MinidoracatIMEGuardFor42 pz-ime-guard (start at logon)")
        out = box.ok("menu", "Q\n")
        assert "the shortcut points to C:\\Windows\\notepad.exe" in out and "[3] Uninstall" in out
        box.ok("Uninstall")
        assert not box.link.exists()
    finally:
        box.close()


def main() -> None:
    static_checks()
    shells = ["powershell"] + (["pwsh"] if shutil.which("pwsh") else [])
    for shell in shells:
        check_install(shell)
        check_menu(shell)
        print(f"{shell}: ok")


if __name__ == "__main__":
    main()
