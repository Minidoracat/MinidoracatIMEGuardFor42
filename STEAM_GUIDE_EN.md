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
[*] [b]Install the tool[/b]: open [b]PowerShell[/b] from Start (a normal window, not as administrator), paste the line below, press Enter and choose [b][1][/b]. It downloads the latest version, verifies its SHA-256, installs it to %LOCALAPPDATA%\Programs\pz-ime-guard and starts it; the first install asks whether to start it when you sign in to Windows. Paste the same line again later to update, turn that on or off, or uninstall.
[code]irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex[/code]
[*] [b]Prefer not to run a command[/b]: download [b]pz-ime-guard-<version>.exe[/b] from [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest]GitHub Releases[/url] and run it from any folder. First launch shows "Windows protected your PC" (normal for an unsigned exe): click "More info → Run anyway", or first tick "Unblock" in the exe's Properties.
[*] [b]Play[/b]: start the game when the keycap appears in the tray. Requires game 42.23.0 or later. For 42.23, update both the mod and the tool. Workshop updates do not update the tool.
[/olist]
[b]Intro video[/b]: [url=https://youtu.be/bgYNjQxmhco]https://youtu.be/bgYNjQxmhco[/url] (the IME eats WASD → turn on the guard and run → type in search and chat → your desktop IME comes back when you leave)
=== 🧰 Why you need it
[list]
[*] [b]The IME eats your keys[/b]: a Chinese, Japanese or Korean IME in composition mode takes every keystroke first and PZ drops it. WASD, Shift, Space, E all dead.
[*] [b]Switched back mid-game[/b]: PZ's controls overlap Windows' IME hotkeys:
[list]
[*] Shift run + Alt sprint = Alt+Shift
[*] Ctrl aim + Space = Ctrl+Space
[/list]
[*] [b]Not fixed in-game[/b]: the developers will not handle this in-game; once the underlying fix reaches the game, this mod is no longer needed.
[/list]
=== 🧰 How it works
[b]You need both parts[/b]:
[list]
[*] [b]The mod[/b]: only reports whether you are typing and whether you confirmed quitting; it cannot switch input methods.
[*] [b]The tool[/b]: switches the PZ window's keyboard from those reports.
[/list]
[h3]English while you play[/h3]
[list]
[*] When you are not typing, the PZ window gets a non-IME layout such as English (US), so WASD, Shift, Space and E work.
[/list]
[h3]Your IME when you type[/h3]
[list]
[*] [b]How it knows[/b]: it follows the game's own "typing in a text box" state. Click into chat, search, naming… and your IME comes back; leave and you are on English again.
[*] [b]Which IME[/b]: the last IME used in the PZ window, not the system default.
[*] [b]Use another one[/b]: in chat, hold Win and press Space until the IME you want is selected, then let go (one press does not switch). It is remembered after that.
[/list]
[h3]See what you are composing (experimental)[/h3]
[list]
[*] [b]What it fixes[/b]: PZ never shows the text an IME is still composing, so you type blind until you commit. The tool now brings up the IME's own small composition window at the text caret; it updates with every key, the candidate list follows it, and it goes away when you commit, delete everything or cancel.
[*] [b]Needs[/b]: up-to-date versions of both the mod and the tool.
[*] [b]On for[/b]: Traditional Chinese, Simplified Chinese and Japanese IMEs. Tested with Microsoft Bopomofo, Microsoft Pinyin and Microsoft Japanese IME; other IMEs for these languages (Cangjie, Quick, Sogou Pinyin, Google Japanese Input…) are enabled too but not verified.
[*] [b]Off for[/b]: Korean IMEs showed no effect in testing and stay off.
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
[tr][td]Steam page[/td][td]EN/繁/简/日/한[/td][/tr]
[/table]
=== 🧰 Tray icon and lamp
{{img:01-tray-icon-en.jpg}}
[list]
[*] [b]No window[/b]: just a keycap icon in the system tray.
[*] [b]Can't find it[/b]: Windows 11 usually hides it under the ^ overflow; the first launch explains this once.
[*] [b]State[/b]: hover the icon to see it.
[/list]
[h3]The lamp[/h3]
[table]
[tr][th]Color[/th][th]Meaning[/th][/tr]
[tr][td]Green[/td][td]English layout active, movement keys work[/td][/tr]
[tr][td]Orange[/td][td]Typing, your IME restored[/td][/tr]
[tr][td]Grey[/td][td]PZ not found, PZ not in the foreground, paused, or the game is closing (guard stopped)[/td][/tr]
[tr][td]Red[/td][td]No English (US) or other non-IME keyboard to switch to (see FAQ)[/td][/tr]
[/table]
[h3]Right-click menu[/h3]
[list]
[*] [b]Items[/b]: version, Workshop page, GitHub, the four settings (see "Settings"), Pause, Quit.
[*] [b]One copy by default[/b]: a second one says so and exits.
[/list]
=== 🧰 Safety and privacy
[list]
[*] [b]One standalone Rust exe[/b]: no runtime needed.
[*] [b]Hands off the game and your keys[/b]: no injection into the game, no reading keystrokes, no sending keystrokes, no keyboard hooks, no registry writes; through public Windows APIs it switches layouts and, while you type, asks the IME to draw the text being composed.
[*] [b]The mod is pure Lua[/b]: it only writes typing and normal-exit signals and where the text caret is inside the game window to your Zomboid folder, never what you type.
[*] [b]Window matching[/b]: the tool uses Windows WMI locally to check the game's cache folder. It never logs or sends launch arguments.
[*] [b]Network[/b]: the tool only goes online to check GitHub for updates (optional) and sends no user data.
[*] [b]Open source[/b]: on [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42]GitHub[/url] for anyone to audit or build.
[*] [b]Builds and scans[/b]: every exe is built by GitHub Actions in a clean environment and auto-submitted to VirusTotal; SHA-256 and scan link are on the Release page.
[*] [b]Unsigned[/b]: hence SmartScreen's unknown-publisher warning; if in doubt, cargo build it yourself.
[/list]
=== ⚙️ Settings (right-click menu)
[table]
[tr][th]Option[/th][th]Default[/th][/tr]
[tr][td]Restore my IME when leaving the game[/td][td]On[/td][/tr]
[tr][td]Show what I'm composing while typing (experimental)[/td][td]On: works with Traditional Chinese, Simplified Chinese and Japanese IMEs[/td][/tr]
[tr][td]Check for updates (on start, daily)[/td][td]On: offers the download page when a new version is out[/td][/tr]
[tr][td]Start when I sign in to Windows[/td][td]Off[/td][/tr]
[/table]
[h3]Start when I sign in to Windows[/h3]
[list]
[*] [b]How[/b]: only a shortcut in your user Startup folder (no registry, no service); untick to remove it.
[*] [b]When[/b]: runs after sign-in, not at boot, maybe a bit late.
[*] [b]Disabled in Windows settings[/b]: disabling it in "Settings → Apps → Startup" keeps the shortcut, so the menu may still show it ticked.
[*] [b]Moved the exe[/b]: run it once from the new place (option ticked) to fix the shortcut.
[/list]
=== ⚠️ Known limitations
[list]
[*] [b]Windows only[/b]: macOS/Linux do not have this problem.
[*] [b]Two copies of PZ[/b]: use a separate local cache folder and matching tool for each game ([url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42#開發]command examples[/url]). If two games share a cache, guarding stops. Close both and restart just one.
[*] [b]Restoring the desktop IME is best-effort[/b]: closing with X or a crash cannot notify the tool (see the Alt+Tab and quitting questions).
[*] [b]Composition display: redraws while you pause[/b]: if you stop mid-composition, the window is redrawn about once a second and may blink (0.05 s or less each time in testing); it does not while you keep typing.
[*] [b]Composition display: multi-line boxes[/b]: the window appears on the line below the caret's line, at the left edge, not right at the caret.
[*] [b]Composition display: very long single lines[/b]: once the text is wider than the box, the window stays at the box's right edge.
[*] [b]Composition display: looks[/b]: it is the IME's own window; its font and colors come from the IME, not the game.
[*] [b]Composition display: not in password boxes[/b]: fields the game masks with asterisks (server and account passwords) never get a composition window, so your keystrokes are not shown next to them; you type blind there as before.
[*] [b]Composition display: tool killed[/b]: if you end the tool in Task Manager or it crashes while you type, a frozen composition window may stay on screen. Restart the tool and switch back to the game to clear it, even if composition display is off.
[*] [b]Composition display: non-vanilla text boxes[/b]: input fields not built on the game's own text box give no caret position, so the window appears at a fixed spot below the middle of the screen.
[/list]
=== ❓ FAQ
[h3]Do search boxes switch back to my IME? Can it search items in containers?[/h3]
[list]
[*] Yes, the lamp turns orange.
[*] But IME Guard only switches input methods: [b]it adds or extends no search feature[/b]; what search finds is up to the game (or other mods).
[*] If a text box does not turn the lamp orange, report the screen and field.
[/list]
[h3]After Alt+Tab, my desktop sometimes stays in English?[/h3]
Slow Alt+Tab picking and quick back-and-forth are improved: the tool waits for the real target window (up to ~2 s) before restoring, and never mistakes English for your original IME. Remaining limits:
[list]
[*] It restores only if it switched PZ to English itself and knows your desktop IME; it never guesses.
[*] Restoring has a retry and time limit; not every program accepts the switch.
[*] If you pause the tool or untick the restore option, pending restores are dropped.
[/list]
Most reliable: the per-app-window setting under "Tip" in "How it works". On the latest tool and it still happens? Report how you switched (held Alt+Tab, quick back-and-forth, which program).
[h3]Quitting the game switches my desktop to English?[/h3]
When you confirm quitting to desktop from the game's menus (main menu, in-game quit, death or disconnect screen), the mod tells the tool, which stops guarding while the game shuts down (grey lamp) and restores your IME once you switch to another window. Needs [b]both the latest mod and tool[/b].
[list]
[*] [b]X button, crash, or Task Manager[/b]: no signal, so the tool stops guarding only when the game window disappears.
[*] [b]Returning to the main menu is not quitting[/b]: the tool keeps guarding.
[/list]
[h3]How do I update the tool?[/h3]
[list]
[*] [b]Installed with the command[/b]: paste the same line again and choose [1]. It downloads and verifies the new version first, then asks the running copy to quit and swaps it in.
[*] [b]Downloaded by hand[/b]: run the new exe. It asks a running old copy to exit and takes over, and autostart follows the new version. Very old versions cannot be taken over; quit them from the tray first. Delete old exe files freely.
[/list]
[h3]SmartScreen blocks it / is it safe?[/h3]
[list]
[*] Normal for an unsigned exe; see Quick start step 3.
[*] Builds and scans: see "Safety and privacy".
[/list]
[h3]"Companion tool not detected" card in the top-left corner?[/h3]
[list]
[*] You only need the tool to type with a Chinese, Japanese or Korean IME. If you don't, tick "Don't remind me again" or press "Got it" and it won't come back (turn it on again under Options > Mods).
[*] The mod did not receive regular replies for this game. For 42.23, update the tool (see Quick start) even if an older copy is running.
[*] If it keeps waiting, make sure the game is 42.23.0 or later (the new tool does not guard 42.22), the mod is enabled and both programs run as a regular user. If another game window cannot be identified, close all copies of the game and restart just one.
[*] No keycap icon in the tray (check the ^ overflow)? Paste the install command again and choose [1], or run the exe you downloaded.
[/list]
[h3]The icon lamp is red?[/h3]
[list]
[*] There is no plain keyboard to switch to.
[*] Add English (US) in Windows settings (or the US keyboard under your language's options).
[*] The tool picks it up without a restart.
[/list]
[h3]Does it work in multiplayer?[/h3]
[list]
[*] Yes, if the server lists this mod (PZ only loads mods on the server's list).
[*] Nothing runs server-side, saves are untouched; the tool runs only on your PC.
[/list]
[h3]How do I uninstall?[/h3]
[b]Installed with the command[/b]: paste the same line again and choose [3]. It quits the tool and deletes the install folder and the sign-in shortcut; your settings stay, and it prints where they are in case you want to delete them. Unsubscribe from the mod on the Workshop.
[b]Downloaded by hand[/b]:
[olist]
[*] [b]Autostart[/b]: if it is ticked, untick it before quitting the tool; if the exe is already gone, type [b]shell:startup[/b] in the File Explorer address bar and delete the pz-ime-guard shortcut.
[*] [b]Files[/b]: delete the exe. If uninstalling permanently, you can also remove Lua\MinidoracatIMEGuard (including settings) and mod_storage\minidoracatimeguardfor42\MinidoracatIMEGuard under Zomboid. Do not move or delete files when changing versions.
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
