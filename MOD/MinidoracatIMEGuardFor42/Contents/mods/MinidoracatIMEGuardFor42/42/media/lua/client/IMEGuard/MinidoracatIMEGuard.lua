--[[
MinidoracatIMEGuardFor42 — 訊號端（純 Lua，零 native）。

【問題】Windows 上任何 IME（注音／拼音／日文／韓文…）在組字模式時，按鍵先被輸入法攔成
VK_PROCESSKEY，GLFW 的 win32 後端直接丟掉（win32_window.c），所以移動與所有操作鍵在進
Java 之前就消失了。Kahlua 碰不到 user32，MOD 本身無法切換輸入法。
【分工】本檔只回答三個問題，其餘都由配套的 pz-ime-guard 常駐工具處理：
  1.「玩家現在是不是在打字？」——Core.isDoingTextEntry（GameKeyboard.isKeyDown 用的同一個閘門）的變化寫進
       MinidoracatIMEGuard/state.txt   "1"＝打字中、"0"＝沒有
     工具讀它：0 → 把 PZ 視窗切到 en-US；1 → 切回玩家原本的輸入法。
  2.「玩家是不是按了關程序？」——見下方「正常退出」。
  3.「游標在視窗的哪裡、框裡的字變了沒？」——打字中才寫 caret.txt，見下方「組字顯示」。
工具每 2 秒把 epoch 秒寫進同目錄 heartbeat.txt；進遊戲後限時確認它有繼續更新。
【邊界】訊號名稱相對於本次快取的 MOD 儲存空間。只寫變動與失敗補送，不搬移上局的旗標。
]]

local TAG = "[MinidoracatIMEGuardFor42]"
local DIR = "MinidoracatIMEGuard/"
local STATE_FILE = DIR .. "state.txt"
local EXIT_FILE = DIR .. "exiting.txt"
local HEARTBEAT_FILE = DIR .. "heartbeat.txt"
local HEARTBEAT_MAX_AGE = 10 -- 秒；工具每 2 秒寫一次

local private = getModStorage ~= nil
local root = getMyDocumentFolder() .. "/"
if private then
    root = root .. "mod_storage/minidoracatimeguardfor42/"
-- compat-4222: 穩定後刪舊引擎的 Lua 根，保留上面的私有路徑和心跳來源檢查。
else
    root = root .. "Lua/"
end

local function openWriter(name)
    if private then return getModStorage():writer(name) end
    -- compat-4222: 穩定後刪舊 writer，保留 ModStorage.writer。
    return getFileWriter(name, true, false)
end

local function put(name, content)
    local writer = openWriter(name)
    if not writer then return false end
    writer:write(content)
    writer:close()
    return true
end

local pending
local lastTyping = nil
local warnedWriteFailed = false
local wrapped = {} -- 方法名 -> 我們裝上去的那一份；Lua 重載換新表時比對得出來要不要重裝

local function writeSignal(name, content)
    local ok, written = pcall(put, name, content)
    if ok and written then
        if pending then pending[name] = nil end
        return
    end
    -- 分享鎖解除後即使狀態沒再變也要補送；新值永遠取代舊值。
    pending = pending or {}
    pending[name] = content
    if not warnedWriteFailed then
        warnedWriteFailed = true
        print(TAG .. " cannot write " .. root .. name .. "; companion tool will not see this signal")
    end
end

-- Kahlua 的 Java 讀取失敗回零個值，正常檔尾回一個 nil。
local function isEOF(...)
    return select("#", ...) == 1 and (...) == nil
end

local function readHeartbeat()
    local reader
    if private then
        -- reader 和 exists 都會回落到舊 Lua 根。先查實體私檔，不能把舊工具當成已配對。
        if not fileExists(root .. HEARTBEAT_FILE) then return end
        reader = getModStorage():reader(HEARTBEAT_FILE)
    -- compat-4222: 穩定後刪舊 reader，保留實體私檔檢查和 ModStorage.reader。
    else
        reader = getFileReader(HEARTBEAT_FILE, false)
    end
    if not reader then return end
    local line = reader:readLine()
    local complete = isEOF(reader:readLine())
    reader:close()
    if private and not fileExists(root .. HEARTBEAT_FILE) then return end
    if complete and line and string.match(line, "^%d+$") then return tonumber(line) end
end

local probe
local function checkHeartbeat()
    local now = getTimestamp()
    if probe.last == now then return end
    local ok, stamp = pcall(readHeartbeat)
    -- 進場時的舊值加一次未配對的開機就緒訊號，不能冒充兩次回應。
    if probe.last and ok and stamp and stamp > probe.start and math.abs(now - stamp) <= HEARTBEAT_MAX_AGE then
        if probe.stamp and stamp > probe.stamp then
            probe = nil
            print(TAG .. " companion tool alive")
            return
        end
        probe.stamp = stamp
    end
    if now >= probe.start and now < probe.start + 5 then
        probe.last = now
        return
    end
    probe = nil
    print(TAG .. " companion tool not detected: " .. root .. HEARTBEAT_FILE .. " missing, invalid or not advancing")
    local player = getPlayer()
    if player then
        player:setHaloNote(getText("UI_MinidoracatIMEGuard_ToolMissing"), 255, 200, 80, 400)
    end
end

--[[ 組字顯示（caret.txt，一行 "<seq> <x> <y>"；只有 "<seq>"＝這個框不要畫）

PZ 的 GLFW 不讓輸入法畫組字視窗，也把「組字更新／結束」通知吃掉，所以玩家看不到正在組的字。
工具會請輸入法自己畫出來，但它不知道該畫在哪、也不知道字什麼時候送出了——這兩件由這裡回答：
  x y  組字視窗左上角要放的位置＝游標處，PZ 視窗內的像素（UI 座標就是視窗像素），整數
  seq  框內文字每變一次加一：文字變了（送出、刪字）但座標沒變時內容仍然不同，工具據此收掉舊的組字
Core.currentTextEntryBox 沒有 Lua getter、反射讀欄位限 debug（LuaManager.validateReflectionAccess），
所以開始打字時掃一次 UIManager.getUI() 找聚焦的 UITextBox2 並記住；滑鼠點擊由 Java 直接聚焦，
包 ISTextEntryBox:focus 抓不全。找不到（不是 UITextBox2 的輸入框）就給畫面中下方的固定點。
密碼框（UITextBox2.isMasked：原版的密碼欄，主播模式下還有伺服器位址與埠）只寫序號：遊戲把字遮成星號，
組字視窗不該在旁邊把按的鍵明文畫出來；座標也不寫（它等於字數）。
]]
local CARET_FILE = DIR .. "caret.txt"
local MOVE_EVERY = 15   -- tick；只有位置變（拖面板、捲動）時最多多久寫一次
local RESCAN_EVERY = 30 -- tick；找不到框時多久重掃一次 UI 樹
local box, boxText, caretLine
local seq, sinceWrite, sinceScan = 0, 0, 0

local function findFocused(list) -- 清單由下到上，倒著找＝上層優先
    for i = list:size() - 1, 0, -1 do
        local e = list:get(i)
        if instanceof(e, "UIElement") and e:isVisible() then
            if instanceof(e, "UITextBox2") then
                if e:isFocused() then return e end
            else
                local found = findFocused(e:getControls())
                if found then return found end
            end
        end
    end
end

local function caretOf(j, text)
    local inset = j:getInset()
    local x, y = j:getAbsoluteX() + inset, j:getAbsoluteY() + inset
    local t = j:getTable()
    local font = t and t.font or UIFont.Small
    if j:isMultipleLine() then
        -- shortcut: 多行框只對到行（行內 x 要重做引擎的折行），放在游標行的下一行靠左；有人回報再做
        y = y + (j:getCursorLine() + 1) * getTextManager():getFontHeight(font) + j:getYScroll()
    else
        local w = getTextManager():MeasureStringX(font, string.sub(text, 1, j:getCursorPos()))
        -- shortcut: 文字比框寬時引擎的水平捲動量讀不到（UITextBox2 沒有 getter），游標最遠算到框右緣
        x = x + math.min(w, j:getWidth() - inset * 2)
    end
    return math.floor(x), math.floor(y)
end

local function publishCaret(line, hide)
    -- 直接從帳號切到密碼框仍是打字中。先使前一欄的座標過期，即使游標檔被鎖也不會沿用。
    if hide then writeSignal(STATE_FILE, "1") end
    caretLine = line
    writeSignal(CARET_FILE, line)
end

local function trackCaret(started)
    sinceWrite, sinceScan = sinceWrite + 1, sinceScan + 1
    if started or (box and not box:isFocused()) or (not box and sinceScan >= RESCAN_EVERY) then
        local found = findFocused(UIManager.getUI())
        started = started or found ~= box -- 換了框（含從有到無）：位置馬上寫，舊位置不該多留十幾個 tick
        box, boxText, sinceScan = found, nil, 0
    end
    local x, y, text
    if not box then
        local core = getCore()
        x, y = math.floor(core:getScreenWidth() / 2), math.floor(core:getScreenHeight() * 2 / 3)
    elseif not box:isMasked() then
        text = box:getText() or ""
        x, y = caretOf(box, text)
    end
    local changed = started or text ~= boxText
    if changed then seq, boxText = seq + 1, text end
    local line = x and (seq .. " " .. x .. " " .. y) or tostring(seq)
    if line ~= caretLine and (changed or sinceWrite >= MOVE_EVERY) then
        sinceWrite = 0
        publishCaret(line, not x)
    end
end

local caretBroken = false
local retryTicks = 0

local function onTick()
    if probe then checkHeartbeat() end
    local typing = getCore():isDoingTextEntry()
    local started = typing ~= lastTyping
    if started then
        lastTyping = typing
        if pending then pending[CARET_FILE] = nil end
        writeSignal(STATE_FILE, typing and "1" or "0") -- 先寫：下面的組字顯示出錯不能拖累切換輸入法
    end
    if pending then
        retryTicks = retryTicks + 1
        if retryTicks >= 15 then
            local retry = pending
            pending, retryTicks = nil, 0
            if retry[EXIT_FILE] then writeSignal(EXIT_FILE, retry[EXIT_FILE]) end
            if retry[STATE_FILE] then writeSignal(STATE_FILE, retry[STATE_FILE]) end
            -- 補送 state 會推進工具的時間水位，即使位置沒變也要在它之後重送。
            if typing and not started and caretLine and (retry[STATE_FILE] or retry[CARET_FILE]) then
                writeSignal(CARET_FILE, caretLine)
            end
        end
    end
    if not typing or caretBroken then return end
    -- 位置要用十幾個 UI 方法，遊戲更新或別的 MOD 的框少了哪一個都會丟錯：出錯一次就整個停用，並叫工具別畫
    local ok, err = pcall(trackCaret, started)
    if not ok then
        caretBroken = true
        print(TAG .. " composition display disabled: " .. tostring(err))
        seq = seq + 1
        publishCaret(tostring(seq), true)
    end
end

-- OnTickEvenPaused 只在遊戲內觸發（IngameState 每 tick、GameWindow 在暫停時），主選單靠 OnFETick（MainScreenState）
Events.OnTickEvenPaused.Add(onTick)
Events.OnFETick.Add(onTick)

--[[ 正常退出（exiting.txt，"1"＝玩家已確認關程序）

為什麼需要：getCore():quitToDesktop() 只把 GameWindow.closeRequested 設 true（Core.quitToDesktop），
之後 GameWindow.exit() 要跑完存檔、斷線、關 Steam、壓日誌、釋放 native 才結束，
這整段視窗還在、標題不變、多半還是前景。工具只看視窗，會一直以為還在遊戲裡繼續守 en-US，
玩家回到桌面時鍵盤就留在英文。所以由 Lua 在「已確認、且真的要關程序」的那一刻先講一聲。

只掛四條路徑，全部都在按下確認之後、exit() 阻塞之前，而且一定呼叫 getCore():quitToDesktop()：
  MainScreen:quitToDesktop            主選單 EXIT 與遊戲內 Quit 的共同終點（MainScreen.lua）
  ISPostDeathUI:onConfirmQuitToDesktop 死亡畫面（只有 YES 那一支）
  ISServerDisconnectUI:onToDesktop     斷線畫面
  ISTermsOfServiceUI:onButtonQuit      服務條款畫面
不掛 getCore():quit()／exitToMenu()：那是回主選單，視窗還在，工具應該繼續守。
沒有 OnQuit／OnExit 這種事件（LuaEventManager.AddEvents 清單裡沒有），不要假裝有。
蓋不到視窗 X／crash／taskkill——那些不跑 Lua，工具那邊靠「視窗消失」的既有 fallback。

殘留處理：關程序前寫的旗標若沒被工具消費掉（工具沒開、被殺掉），會留在磁碟上。OnGameBoot
（開機 GameWindow、回主選單 IngameState、Lua 重載 Core.ResetLua）一律先寫回 "0"，
工具只認本次遊戲程序的訊號，避免讓上一局的旗標把下一局停守。
]]
local function signalExit()
    writeSignal(EXIT_FILE, "1")
end

local function hookQuitToDesktop()
    -- 取代類別表上的方法；實例透過 metatable 找到的也是這一份
    local function wrap(owner, name, shouldSignal)
        if type(owner) ~= "table" then return end
        local original = owner[name]
        -- 已經是我們這一份就不要再包一層（OnGameBoot 開機／回主選單／Lua 重載都會觸發）
        if type(original) ~= "function" or original == wrapped[name] then return end
        local fn = function(self, button, ...)
            if shouldSignal == nil or shouldSignal(button) then
                signalExit()
            end
            return original(self, button, ...)
        end
        wrapped[name] = fn
        owner[name] = fn
    end
    -- ISModalDialog 的回呼對 YES／NO 都會叫同一個函式（ISModalDialog:onClick），只有 YES 才是真的要關
    local function confirmed(button)
        return button ~= nil and button.internal == "YES"
    end
    wrap(MainScreen, "quitToDesktop", nil)
    wrap(ISPostDeathUI, "onConfirmQuitToDesktop", confirmed)
    wrap(ISServerDisconnectUI, "onToDesktop", nil)
    wrap(ISTermsOfServiceUI, "onButtonQuit", nil)
end

Events.OnGameBoot.Add(function()
    probe, pending, lastTyping, caretLine = nil, nil, nil, nil
    writeSignal(EXIT_FILE, "0")
    hookQuitToDesktop()
end)

Events.OnGameStart.Add(function()
    probe = { start = getTimestamp() }
    checkHeartbeat()
end)
