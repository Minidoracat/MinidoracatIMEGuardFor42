# Minidoracat IME Guard

Project Zomboid Build 42 的輸入法守衛：玩遊戲時自動把 PZ 切到英文鍵盤，打字時切回你原本的輸入法。注音、拼音、日文、韓文……任何 Windows 輸入法都適用。單人、多人皆可；多人時伺服器要把本 MOD 列進 `Mods=`（PZ 只載入伺服器清單上的 MOD），伺服器端本身不執行任何東西。

[![介紹影片：Minidoracat IME Guard](https://img.youtube.com/vi/RGuE1GUEs9I/maxresdefault.jpg)](https://youtu.be/RGuE1GUEs9I)

介紹影片：[繁體中文](https://youtu.be/RGuE1GUEs9I) ／ [English](https://youtu.be/bgYNjQxmhco) ／ [日本語](https://youtu.be/p3kqWRNGraE) ／ [简体中文（bilibili）](https://www.bilibili.com/video/BV15Hpb6wEYf)

## 為什麼需要

Windows 上只要中文／日文／韓文輸入法處於組字模式，按下的每一個鍵都會先交給輸入法，PZ 使用的視窗程式庫（GLFW）會直接忽略這種按鍵——所以 WASD、Shift 跑步、空白鍵、E 互動全部沒反應，角色站在原地被殭屍咬。更糟的是 PZ 的操作鍵剛好是 Windows 切輸入法的熱鍵（Shift 跑步＋Alt 衝刺＝Alt+Shift；Ctrl 瞄準＋空白＝Ctrl+Space），玩到一半就會被切回中文。官方已明講不會在遊戲端處理。

## 怎麼用（玩家）

這是**兩件式**：MOD 負責告訴工具「玩家現在是不是在打字」，工具負責切輸入法。只訂閱 MOD 不會有任何效果。

1. 訂閱 [Workshop 上的 MOD](https://steamcommunity.com/sharedfiles/filedetails/?id=3802890539) 並啟用。
2. 安裝配套工具 `pz-ime-guard`：從「開始」開啟 **PowerShell**（一般視窗，不要用「以系統管理員身分執行」），貼上這一行後按 Enter：

   ```powershell
   irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex
   ```

   中國大陸打不開 GitHub 時改用鏡像（鏡像網域也打不開就把網址換成 `https://minidoracat-imeguard.pages.dev/install.ps1`）：

   ```powershell
   irm https://imeguard.minidoracat.com/install.ps1 | iex
   ```

   - 選單選 `[1]` 會下載最新版、驗證 SHA-256、裝到 `%LOCALAPPDATA%\Programs\pz-ime-guard\` 並啟動；第一次安裝會問要不要登入 Windows 時自動啟動。之後要更新、開關自動啟動或解除安裝，再貼同一行。舊版工具還開著也沒關係，選單會請它結束再換新。
   - 沒開自動啟動時，下次要開工具：再貼同一行選 `[1]`（重新安裝並啟動），或執行上面資料夾裡的 `pz-ime-guard.exe`。
   - 以系統管理員身分執行時，工具也會跟著以系統管理員身分啟動，之後一般視窗的選單就請不動它。
   - 不想用指令：到 [Releases](https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest) 下載 `pz-ime-guard-<版本>.exe`，放在任何地方執行。第一次會跳 SmartScreen「Windows 已保護您的電腦」（未簽章 exe 的正常提示）：點「其他資訊 → 仍要執行」，或先對 exe 右鍵 → 內容 → 勾「解除封鎖」。更新時直接開新版，它會請舊版退出後接手（0.1.4 以前的舊版會提示你先從系統匣結束）。
3. 確認系統匣出現鍵帽圖示後開遊戲。**42.23 請一併更新 MOD 和配套工具**，只更新 Workshop 不會更新 exe。進入世界後若沒收到工具回應，左上角會出現提醒卡（可勾「不再提醒」；Mac、Linux 不會出現）。

![示範：開聊天打中文、送出後直接走動](docs/demo.gif)

### 系統匣圖示與小燈

工具沒有視窗，只在系統匣放一個鍵帽圖示（Windows 11 通常收在「^」隱藏區，第一次啟動會彈一次說明），右下角的小燈代表狀態：

- 灰：還沒找到 PZ 視窗、PZ 不在前景、已暫停，或遊戲正在關閉（已停止守護）
- 綠：PZ 已在英文鍵盤，移動鍵安全
- 橘：你正在打字，已切回你的輸入法
- 紅：系統沒有安裝「英文（美國）」鍵盤，工具無事可做

一般啟動只會開一份，重複執行會提示後自動關閉。指定其他快取的方式見「開發」。提示文字、選單與首次說明依 Windows 顯示語言自動切換（繁中／簡中／英文／日文／韓文）。

### 右鍵選單與設定

右鍵圖示依序是：關於（版本）、Workshop 頁面、GitHub、下面四個設定、暫停、結束。

- **切出遊戲時還原桌面的輸入法**（預設開）：離開或關掉遊戲時，嘗試還原進遊戲前觀察到的桌面輸入法。工具必須曾確認自己將 PZ 切到安全鍵盤，且知道桌面原本使用的非安全配置，才會還原；不知道原配置時不猜測。還原有重試次數與時間上限，無法保證所有程式都接受切換。
- **打字時顯示組字中的字（實驗性）**（預設開）：PZ 不會顯示輸入法組字中的內容，選字確認前只能盲打。勾選時，工具會在文字游標的位置叫出輸入法自己的組字小視窗，內容跟著你按的鍵更新，候選字清單跟在旁邊，送出、刪光或取消後自動消失。需要新版 MOD 和新版 exe 一起使用。目前對繁體中文、簡體中文、日文輸入法開啟：微軟注音、微軟拼音、微軟日文輸入法已實測，同語言的其他輸入法（倉頡、速成、搜狗拼音、Google 日本語入力等）會開啟但還沒驗證；韓文輸入法實測沒有效果，不開。限制：密碼框（遊戲把字遮成星號的輸入欄）不顯示，照舊盲打；組字到一半停手時約每秒重畫一次，可能閃一下（實測每次 0.05 秒以內）；多行文字框裡視窗出現在游標那一行的下一行、靠左；文字超過框寬後視窗停在框的右緣；外觀由輸入法決定；不是用原版文字框做的輸入欄抓不到游標，視窗出現在畫面中間偏下；打字途中工具被強制結束或當掉時可能留下一塊不更新的組字視窗，重新開啟工具就會清掉（選項關著也會）。
- **登入 Windows 時自動啟動**（預設關）：勾選後只在目前使用者的「啟動」資料夾放捷徑 `pz-ime-guard.lnk`，不寫登錄檔、不建服務。在「設定 → 應用程式 → 啟動」停用，不等於捷徑被刪，選單仍可能顯示已勾。把 exe 搬到別的地方後，捷徑還指著舊路徑；手動開一次新位置的工具（選項保持勾選）才會改寫。這是登入後啟動，不是一開機就跑，Windows 也可能晚一點才叫起來。安裝指令選單的 `[2]` 開關的是同一個捷徑；在選單改了之後，系統匣的勾要等工具下次啟動才會跟著變。
- **自動檢查更新**（預設開）：啟動時與每日查一次 GitHub Releases，有新版問你要不要開下載頁（簡中介面開中國鏡像的下載頁，其他語言開 GitHub）。

若你有開 Windows「設定 → 時間與語言 → 輸入 → 進階鍵盤設定 → 讓我為每個應用程式視窗設定不同的輸入法」，其他程式通常會保留各自的配置。未開啟時，離開遊戲會嘗試還原桌面輸入法（見上方）；不知道原配置或還原未成功時，桌面仍可能停在英文。

限制：只支援 Windows。多開 PZ 請分別使用不同的快取資料夾和對應的工具；共用同一份快取會停止守護，請全部關閉後只開一個。PZ 用 `-cachedir=` 改了資料夾時，要指定工具的訊號目錄（見「開發」）。

## 運作方式

- MOD（純 Lua）：打字狀態變化時寫 `state.txt`（1 或 0）。打字時另寫 `caret.txt`（序號及游標的 x、y 像素；文字變動只增加序號，不寫內容；密碼框只寫序號，表示不要畫）。確認關掉遊戲而非回主選單時寫 `exiting.txt` 的 1，讓工具在遊戲收尾時就停止守護並開始還原。按視窗 X、當掉或強制結束不會發這個訊號，只能等視窗消失。
- 工具（Rust，單一 exe）：透過 Windows WMI 在本機辨識遊戲視窗所用的快取資料夾，不記錄或傳送啟動參數。確認版本和本次遊戲的訊號後，監看同一個目錄，MOD 一寫檔就醒來。需要切換時對前景遊戲送 `WM_INPUTLANGCHANGEREQUEST`，下一輪回讀確認。還原桌面只對穩定的非遊戲前景視窗有限次重試並回讀。不裝鍵盤 hook、不代送按鍵、不改登錄檔。配對後每 2 秒更新 `heartbeat.txt`；MOD 進場時確認它有持續更新。
- 組字顯示：PZ 的視窗程式庫不把「組字開始／更新／結束」通知交給輸入法的介面，所以組字視窗從不出現。打字期間（PZ 在前景、配置是繁體中文、簡體中文或日文輸入法、選項開著、MOD 給了位置），工具每 33 ms 對 PZ 視窗的輸入法介面視窗送一次這些通知（`WM_IME_STARTCOMPOSITION`、`WM_IME_COMPOSITION`），請它照現況重畫，並用 `IMC_SETCOMPOSITIONWINDOW` 把位置設成 `caret.txt` 的座標；文字一變或組字視窗靜止 0.4 秒時先送一次「組字結束」（`WM_IME_ENDCOMPOSITION`）清掉舊內容。工具不讀也不改組字內容。PZ 離開前景、文字框關閉、選項關掉、暫停或工具結束時，對 PZ 的輸入法介面視窗送一次「組字結束」把視窗收掉：這是工具唯一會在 PZ 不在前景時送給 PZ 的訊息。工具啟動後第一次看到 PZ 在前景時也送一次（選項關著也送），清掉上一份工具被強制結束時留下的組字視窗。

退場條件：PZ 本身開始使用 GLFW 的輸入法支援（不打字時關掉輸入法）時，這個 MOD 就不再需要。PZ 用的 LWJGL 已經內含這項支援（[LWJGL #946](https://github.com/LWJGL/lwjgl3/issues/946)，2023 年 12 月併入），但到 42.23.0 為止遊戲沒有使用它。

**支援哪些輸入法**：工具只看 Windows 鍵盤配置的語言，不認輸入法品牌。凡是 Windows 歸類為「輸入法（IME）」而非「鍵盤配置」的語系都視為會攔按鍵：中文（注音、無蝦米、倉頡、微軟／搜狗拼音、RIME…）、日文（Microsoft IME、Google 日本語入力…）、韓文——中、日有 PZ 玩家實證，韓文依微軟文件與 imgui 記錄確認同樣發 `VK_PROCESSKEY`；越南文 Telex／VNI、印度語系 Phonetic、切羅基、阿姆哈拉、提格利尼亞依微軟文件同為 IME，機制相同但沒有實機驗證。其他配置（英文各國變體、俄、德、法、泰…）視為安全、完全不介入。打字時切回的是「你在 PZ 視窗上最後用過的那個輸入法」，不是系統預設——裝了兩種想換另一種，在聊天框按住 Win、連按空白鍵選到它再放開（只按一下換不過去），之後就記住。系統裡完全沒有非 IME 配置（只裝了注音、沒裝英文）時工具無事可做：啟動時會彈警告，按「是」直接開 Windows 語言設定頁；圖示變紅，你在設定裡新增「英文（美國）」後不用重啟，工具會自己偵測到並開始運作。

**介面語言**：MOD 內提示有繁中／簡中／英文／日文／韓文／俄文／西班牙文／葡萄牙文／土耳其文／法文／波蘭文／德文（翻譯有問題請回報）；工具提示、選單與首次說明有繁中／簡中／日文／韓文，其餘顯示英文。

## 開發

- Lua：`MOD/MinidoracatIMEGuardFor42/Contents/mods/MinidoracatIMEGuardFor42/42/media/lua/client/IMEGuard/`
- 工具：`tools/pz-ime-guard/`，`cargo build --release` 產出 `target/release/pz-ime-guard.exe`（`.cargo/config.toml` 已設靜態 CRT）
- 一般啟動不用參數。預設快取為 `%USERPROFILE%\Zomboid`，訊號目錄是其下的 `mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard`，設定仍留在 `Lua\MinidoracatIMEGuard`，不用搬檔。只支援 42.23.0 以後的遊戲；42.22 以前的遊戲不會配對。
- 自訂快取／隔離測試：請用本機磁碟的絕對路徑，不用網路磁碟、目錄連結或相對路徑。若遊戲帶 `-cachedir="D:\PZ Test"`，工具指定 `pz-ime-guard.exe --state-dir "D:\PZ Test\mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard"`（完整目錄，不會改讀另一個目錄）。每份工具使用自己的設定，不接管預設實例、不改開機捷徑，由啟動者結束。鍵盤仍是共用資源，送鍵測試須事先取得使用者授權並暫停既有工具。
- 閘門（提交前都要綠）：`uv run scripts/verify_mod.py`、`lua scripts/smoke_harness.lua`，以及工具的 `cargo build --release`、`cargo test --release`（`--manifest-path tools/pz-ime-guard/Cargo.toml`；exe 執行中時 link 會失敗，先關掉）
- 安裝指令：`install.ps1` 推上 main 就上線（兩個指令都讀 main 上的這份），推之前跑 `uv run tests/install_test.py`（本機假 GitHub，用 Windows PowerShell 與 pwsh 真跑）。中國鏡像 `mirror/_worker.js` 是 Cloudflare Pages 專案 `minidoracat-imeguard`，改完跑 `node tests/mirror_test.mjs`，再由維護者手動部署（部署金鑰不放 GitHub）；`.github/workflows/mirror-watch.yml` 每 30 分鐘檢查兩個鏡像網址，壞了開 `mirror-down` issue
- `link_workshop.bat`／`PZ_Test.bat`／`Publish_Workshop.bat` 用法同家族其他 MOD

## 版本

版本號格式：`{PZ 版本}-{mod 版本}`（例 `42.20.4-0.1.0`），詳見 [CHANGELOG.md](CHANGELOG.md)。工具版本在 `tools/pz-ime-guard/Cargo.toml`：只改 MOD 的版本不升工具版本，也不出新的 exe；要出新 exe 時把工具版本升到和這一版的 mod 版本相同（例 MOD `42.20.4-0.2.3` → 工具 `0.2.3`）。

## 移除

用安裝指令裝的：再貼一次同一行，選 `[3]` 解除安裝。它會結束工具，刪掉安裝資料夾和自動啟動捷徑；設定保留，畫面會印出設定的位置。

手動下載的：若曾勾「登入 Windows 時自動啟動」，先取消勾選再結束；已經刪掉 exe、選單開不了的話，到「啟動」資料夾刪掉 `pz-ime-guard.lnk`（檔案總管網址列輸入 `shell:startup`）。然後刪掉 `pz-ime-guard-*.exe`。

工具不寫登錄檔。若不再使用，可刪除快取下的 `Lua\MinidoracatIMEGuard`（含設定）和 `mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard`；只是升降版本則兩處都保留。MOD 在 Workshop 取消訂閱即可。

## 簽章與隱私

- **未簽章**：exe 目前沒有程式碼簽章（SignPath Foundation 申請未通過，之後再申請），所以手動下載的 exe 第一次執行會出現 SmartScreen 提示。每個 exe 都由 GitHub Actions 從本 repo 的 tag 建置（`.github/workflows/release.yml`），SHA-256 與 VirusTotal 報告附在 Release 頁。
- **Privacy policy**: This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it. The only network access is the optional update check (GitHub Releases API, on by default, can be disabled from the tray menu), which sends no user data.

## 作者

Minidoracat — [Discord](https://discord.gg/Gur2V67) | [Twitch](https://www.twitch.tv/minidoracat)

## 授權

MIT，見 [LICENSE](LICENSE)。MOD 與 `pz-ime-guard` 工具皆適用。
