[h1]Minidoracat IME Guard for B42 42.23.0-0.4.0[/h1]
[i]2026-12-20[/i]
[b]English summary[/b]
[list]
[*] You can now install, update or uninstall the companion tool by pasting one line into PowerShell. The line is on the Workshop page; downloading the exe by hand still works.
[*] Players in mainland China who cannot reach GitHub can install from a mirror. With a Simplified Chinese interface, the tool's update notice opens the mirror (needs tool 0.4.0).
[*] The "companion tool not detected" reminder is now a small card in the top-left corner instead of yellow text over your character, and you can turn it off.
[*] The reminder no longer appears on Mac or Linux, and no longer shows up by mistake when loading into the world stutters for a long time.
[/list]
配套工具有新版 0.4.0。想裝或更新工具，最簡單是在 PowerShell 貼上工作坊頁面的那一行指令；之前手動下載 exe 的玩家也可以照舊下載新版執行。

[h3]✨ 新增[/h3]
[list]
[*] [b]配套工具可以用一行指令安裝[/b]：在 PowerShell 貼上工作坊頁面的那一行，選單就能安裝、更新、開關「登入 Windows 時自動啟動」或解除安裝。下載的檔案會自動驗證，更新時也會先請開著的舊版結束；選單有繁中、簡中、英文、日文、韓文。
[list]
[*] 手動下載 exe 的方式照舊可用。
[/list]
[*] [b]打不開 GitHub 的中國大陸玩家多了鏡像可以安裝和更新[/b]：簡體中文的工作坊頁面改附鏡像的指令；簡體中文介面的工具提示有新版時，也改開鏡像的下載頁（要先更新到這一版的工具）。
[/list]

[h3]🔄 變更[/h3]
[list]
[*] [b]「沒有偵測到配套工具」的提醒改成左上角的小卡片，可以選擇不再提醒[/b]：只有用中文、日文或韓文輸入法打字才需要工具，用不到的玩家可以關掉。
[list]
[*] 看滿 5 秒或按「知道了」就算提醒過，之後不再出現；沒人碰 15 秒自動收起，滑鼠停在卡片上會暫停。
[*] 勾「不再提醒」就永遠不提醒，之後可到「選項 > 模組」重新打開。
[*] 新版 MOD 需要新版工具時，會再提醒一次。
[/list]
[*] [b]Mac 和 Linux 不再出現這個提醒[/b]：輸入法吃掉按鍵的問題只發生在 Windows，那兩個系統本來就不需要工具。
[/list]

[h3]🔧 修正[/h3]
[list]
[*] [b]進場卡頓超過 5 秒時，明明開著工具卻可能提醒「沒有偵測到配套工具」[/b]：現在只算真的在檢查的時間，卡多久都不影響。
[/list]
