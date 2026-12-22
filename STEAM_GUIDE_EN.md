<!-- 指南網址：https://steamcommunity.com/sharedfiles/filedetails/?id=3817844283 -->
<!-- Steam guide source (English): the full reference for this mod; the Workshop description only summarizes. Format and sync: pz-family-docs/release.md「完整說明：Steam 指南」 -->
<!-- 標題：📖 IME Guard Mod Guide: How It Works, FAQ & Known Limitations -->
<!-- 摘要：Guide to the Minidoracat IME Guard mod: downloading and running the companion tool, how it works, supported IMEs, the tray icon and lamp, settings, safety and privacy, known limitations and FAQ. -->
=== 🚀 Quick start
[b]繁體中文版：[/b][url=https://steamcommunity.com/sharedfiles/filedetails/?id=3817844233]輸入法守衛 MOD 完整說明[/url]

The mod on Steam Workshop:
https://steamcommunity.com/sharedfiles/filedetails/?id=3802890539
[olist]
[*] [b]Enable the mod[/b]: subscribe to and enable this mod (in multiplayer the server must list it).
[*] [b]Install the tool[/b]: open [b]PowerShell[/b] from Start (a normal window, not as administrator), paste the line below, press Enter and choose [b]1[/b]; the first install asks whether to start it when you sign in to Windows.
[code]irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex[/code]
[*] [b]Play[/b]: start the game when the keycap appears in the tray.
[/olist]
[list]
[*] [b]Update, autostart, uninstall[/b]: if you installed with the command, paste the same line again; if you downloaded the exe, see the FAQ. The Workshop only updates the mod, not the tool.
[*] [b]Prefer not to run a command[/b]: download [b]pz-ime-guard-<version>.exe[/b] from [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest]GitHub Releases[/url] and run it from any folder. First launch shows "Windows protected your PC": check that you got the file from the link above, then click "More info → Run anyway", or first tick "Unblock" in the exe's Properties.
[*] [b]Intro video[/b]: https://youtu.be/bgYNjQxmhco
[/list]
=== 🧰 Why you need it
[list]
[*] [b]The IME eats your keys[/b]: while a Chinese, Japanese or Korean IME is in composition mode, WASD, Shift, Space and E all stop working.
[*] [b]Switched back mid-game[/b]: PZ's controls overlap Windows' IME hotkeys:
[list]
[*] Shift run + Alt sprint = Alt+Shift
[*] Ctrl aim + Space = Ctrl+Space
[/list]
[/list]
=== 🧰 How it works
[b]You need both parts[/b]:
[list]
[*] [b]The mod[/b]: tells the tool whether you are typing, where the text caret is and whether you confirmed quitting. It never writes what you type, does not change the chat window and cannot switch input methods itself.
[*] [b]The tool[/b]: switches the PZ window's keyboard from those reports.
[/list]
[h3]A plain keyboard while you play[/h3]
{{img:type-then-run-en.gif}}
[i]A Japanese greeting goes out in multiplayer chat; once you leave the box, the character walks right away.[/i]
[list]
[*] [b]Which keyboard[/b]: English (US) first, then any other English layout, then any other layout that is not an IME. If you are already on a plain layout, it is left alone.
[/list]
[h3]Your IME when you type[/h3]
{{img:search-box-en.gif}}
[i]Clicking the search box brings the IME back, so you can type 包帯 (bandage) to find the recipe.[/i]
[list]
[*] [b]Where[/b]: search, naming, multiplayer chat and other game text boxes; leaving the box returns to the plain layout. Singleplayer has no chat window.
[*] [b]Which IME[/b]: the last IME used in the PZ window, not the system default.
[*] [b]Use another one[/b]: click a search field or the multiplayer chat box, hold Win and press Space until the IME you want is selected, then let go (one press does not switch). It is remembered after that.
[/list]
[h3]See what you are composing (experimental)[/h3]
[list]
[*] [b]What it does[/b]: the IME's own small composition window and candidate list appear at the text caret, so you no longer type blind; it goes away when you commit, delete everything or cancel.
[*] [b]Works with[/b]: Traditional Chinese, Simplified Chinese and Japanese IMEs. Tested with Microsoft Bopomofo, Microsoft Pinyin and Microsoft Japanese IME; other IMEs for these languages (Cangjie, Quick, Sogou Pinyin, Google Japanese Input…) are enabled too but not verified.
[*] [b]Off for[/b]: Korean IMEs showed no effect in testing and stay off; automatic switching still works with them.
[*] [b]Can't see the composition or candidates[/b]: update both the mod and the tool, then check that this option is ticked in the right-click menu. If it still doesn't show in fullscreen, try windowed or borderless mode.
[*] [b]Turn it off[/b]: right-click the tray icon and untick "Show what I'm composing while typing (experimental)".
[/list]
[h3]Restore on leave[/h3]
[list]
[*] On leaving the game it tries to restore the desktop IME it saw before you entered (see the Alt+Tab and quitting questions).
[/list]
[h3]Tip[/h3]
[list]
[*] Turn on Windows "Settings → Time & language → Typing → Advanced keyboard settings → Let me use a different input method for each app window" so the switch only affects PZ.
[/list]
=== 🧰 Supported IMEs and languages
The tool looks at the language of the Windows keyboard layout, not the IME brand.
[list]
[*] [b]Guarded[/b]:
[list]
[*] Chinese: Bopomofo, Cangjie, Boshiamy, Microsoft/Sogou Pinyin, RIME…
[*] Japanese: Microsoft IME, Google Japanese Input…
[*] Korean
[/list]
[*] [b]Confirmed[/b]: Chinese and Japanese by players, Korean by Microsoft's IME docs.
[*] [b]Same mechanism, not verified in-game[/b]: built-in Vietnamese Telex/VNI, Indic Phonetic.
[*] [b]Left alone[/b]: plain layouts (any English variant, Russian, German, French, Thai…); they never had this problem.
[/list]
[h3]UI languages[/h3]
[table]
[tr][th]Where[/th][th]Languages[/th][/tr]
[tr][td]In-game text[/td][td]Traditional/Simplified Chinese, English, Japanese, Korean, Russian, Spanish, Portuguese, Turkish, French, Polish and German (please report any translation issues)[/td][/tr]
[tr][td]The tool's (pz-ime-guard.exe) tips and menus[/td][td]Traditional/Simplified Chinese, Japanese, Korean, else English[/td][/tr]
[/table]
=== 🧰 Tray icon and lamp
{{img:01-tray-icon-en.jpg}}
[list]
[*] [b]No window[/b]: just a keycap icon in the system tray.
[*] [b]Can't find it[/b]: Windows 11 usually hides it under the ^ overflow.
[*] [b]State[/b]: hover the icon to see it.
[*] [b]Right-click menu[/b]: the four settings (see "Settings"), Pause, Quit, and links to the Workshop and GitHub.
[/list]
[h3]The lamp[/h3]
[table]
[tr][th]Color[/th][th]Meaning[/th][/tr]
[tr][td]Green[/td][td]Guarding: plain keyboard layout active, movement keys work[/td][/tr]
[tr][td]Orange[/td][td]Typing, your IME restored[/td][/tr]
[tr][td]Grey[/td][td]PZ not found, PZ not in the foreground, paused, or the game is closing (guard stopped)[/td][/tr]
[tr][td]Red[/td][td]No English (US) or other non-IME keyboard to switch to (see FAQ)[/td][/tr]
[/table]
=== 🧰 Safety and privacy
[list]
[*] [b]Hands off the game and your keys[/b]: no injection into the game, no reading keystrokes, no sending keystrokes, no keyboard hooks, no registry writes; through public Windows APIs it switches layouts and, while you type, asks the IME to draw the text being composed.
[*] [b]The mod is pure Lua[/b]: it only writes typing and normal-exit signals, the text caret's position and a change counter to your Zomboid folder, never what you type.
[*] [b]Window matching[/b]: the tool uses Windows WMI locally to check the game's cache folder. It never logs or sends launch arguments.
[*] [b]Network[/b]: the tool only goes online to check GitHub for updates (optional) and sends no user data.
[*] [b]Open source[/b]: on [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42]GitHub[/url] for anyone to audit or build.
[*] [b]Builds and scans[/b]: every exe is built by GitHub Actions in a clean environment and auto-submitted to VirusTotal; SHA-256 and scan link are on the Release page. If your antivirus reports a threat, don't run the file until you have checked both, and don't turn your antivirus off to install it.
[*] [b]What the install command does[/b]: downloads the latest version, verifies its SHA-256, installs to %LOCALAPPDATA%\Programs\pz-ime-guard and starts it.
[*] [b]Unsigned[/b]: hence SmartScreen's unknown-publisher warning; if in doubt, cargo build it yourself.
[/list]
=== ⚙️ Settings (right-click menu)
[table]
[tr][th]Option[/th][th]Default[/th][/tr]
[tr][td]Restore my IME when leaving the game[/td][td]On[/td][/tr]
[tr][td]Show what I'm composing while typing (experimental)[/td][td]On[/td][/tr]
[tr][td]Check for updates (on start, daily)[/td][td]On: offers the download page when a new version is out[/td][/tr]
[tr][td]Start when I sign in to Windows[/td][td]Off[/td][/tr]
[/table]
[h3]Start when I sign in to Windows[/h3]
[list]
[*] [b]How[/b]: only a shortcut in your user Startup folder; untick to remove it.
[*] [b]When[/b]: runs after sign-in, maybe a bit late.
[*] [b]Disabled in Windows settings[/b]: disabling it in "Settings → Apps → Startup" keeps the shortcut, so the menu may still show it ticked.
[*] [b]Moved the exe[/b]: run it once from the new place (option ticked) to fix the shortcut.
[/list]
=== ⚠️ Known limitations
[list]
[*] [b]Windows only[/b]: macOS/Linux do not have this problem.
[*] [b]Two copies of PZ[/b]: use a separate local cache folder and matching tool for each game ([url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42#開發]command examples[/url]). If two games share a cache, guarding stops. Close both and restart just one.
[*] [b]Restoring the desktop IME is not guaranteed[/b]: see the Alt+Tab and quitting questions.
[/list]
[h3]Composition display[/h3]
[list]
[*] [b]Blinks when you pause[/b]: if you stop mid-composition, the window is redrawn about once a second; it does not blink while you keep typing.
[*] [b]Multi-line boxes[/b]: the window appears on the line below the caret's line, at the left edge.
[*] [b]Very long single lines[/b]: once the text is wider than the box, the window stays at the box's right edge.
[*] [b]Not in password boxes[/b]: fields masked with asterisks (server and account passwords) never get one, so your keystrokes are not shown next to them.
[*] [b]Input fields made by other mods[/b]: if there is no caret position, the window appears below the middle of the screen.
[*] [b]A frozen composition window stays on screen[/b]: only happens if the tool is killed while you type. Restart the tool and switch back to the game to clear it.
[/list]
=== ❓ FAQ
[h3]Can it search items in containers in my language?[/h3]
[list]
[*] IME Guard only switches input methods: [b]it adds or extends no search feature[/b]; what search finds is up to the game (or other mods).
[*] If a text box does not turn the lamp orange, report the screen and field.
[/list]
[h3]After Alt+Tab, my desktop sometimes stays in English?[/h3]
[list]
[*] Most reliable: the per-app-window setting under "Tip" in "How it works".
[*] The tool restores only if it knows your desktop IME, with a retry and time limit; if you pause it or untick the restore option, pending restores are dropped.
[*] On the latest tool and it still happens? Report how you switched (held Alt+Tab, quick back-and-forth, which program).
[/list]
[h3]Quitting the game switches my desktop to English?[/h3]
[list]
[*] Quit to desktop from the game's menus: the mod tells the tool to stop guarding (grey lamp), and it tries to restore your IME once you switch to another window. Needs [b]both the latest mod and tool[/b].
[*] X button, crash, or Task Manager: no signal, so the tool stops guarding only when the game window disappears.
[*] Returning to the main menu is not quitting; the tool keeps guarding.
[/list]
[h3]How do I update the tool?[/h3]
[list]
[*] [b]Installed with the command[/b]: paste the same line again and choose 1. It replaces the running copy.
[*] [b]Downloaded by hand[/b]: run the new exe. It asks the running old copy to exit and takes over, and autostart follows the new version. If it asks you to close the old one first, quit that from the tray. Delete old exe files freely.
[/list]
[h3]SmartScreen blocks it / is it safe?[/h3]
[list]
[*] SmartScreen's unknown-publisher warning is normal for an unsigned exe and only appears for the exe you download by hand; see "Prefer not to run a command" under Quick start.
[*] An antivirus detection is a different matter: don't run the file yet; see "Builds and scans" under "Safety and privacy".
[/list]
[h3]"Companion tool not detected" card in the top-left corner?[/h3]
[list]
[*] [b]You don't use an IME[/b]: the tool is only needed to type with a Chinese, Japanese or Korean IME. Tick "Don't remind me again" or press "Got it" (turn it on again under Options > Mods).
[*] [b]No keycap icon in the tray, or the tool is old[/b]: paste the install command again and choose 1, or run the exe you downloaded (check the ^ overflow for the icon).
[*] [b]The tool keeps waiting[/b]: make sure the game is updated to the current stable Build 42, the mod is enabled and both programs run as a regular user. If another game window cannot be identified, close all copies of the game and restart just one.
[/list]
[h3]The icon lamp is red?[/h3]
[list]
[*] There is no plain keyboard to switch to.
[*] Add English (US) in Windows settings (or the US keyboard under your language's options). The tool picks it up without a restart.
[/list]
[h3]Does it work in multiplayer?[/h3]
[list]
[*] Yes, if the server lists this mod.
[*] Nothing runs server-side, saves are untouched; the tool runs only on your PC.
[/list]
[h3]How do I uninstall?[/h3]
[b]Installed with the command[/b]: paste the same line again, choose 3 and type y to confirm. It quits the tool and deletes the install folder and the sign-in shortcut; your settings stay, and it prints where they are in case you want to delete them. Unsubscribe from the mod on the Workshop.
[b]Downloaded by hand[/b]:
[olist]
[*] [b]Autostart[/b]: if it is ticked, untick it before quitting the tool; if the exe is already gone, type [b]shell:startup[/b] in the File Explorer address bar and delete the pz-ime-guard shortcut.
[*] [b]Files[/b]: delete the exe. If uninstalling permanently, you can also remove Lua\MinidoracatIMEGuard (including settings) and mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard under Zomboid.
[*] [b]The mod[/b]: unsubscribe from it on the Workshop.
[/olist]
=== 💬 Feedback
[list]
[*] [b][url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/issues]GitHub Issues[/url][/b]: for bugs, please include
[list]
[*] Windows version
[*] IME
[*] lamp color
[*] steps to reproduce
[/list]
[*] [b]Usage questions[/b]: comment on this guide
[*] [b][url=https://discord.gg/Gur2V67]Discord[/url][/b]: chat
[/list]
