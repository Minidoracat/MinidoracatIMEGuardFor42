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
工具每 2 秒把 epoch 秒寫進同目錄 heartbeat.txt；進遊戲後讀 8 秒確認它有繼續更新，
沒有就在左上角提醒（見下方「沒偵測到工具的提醒」）。Mac／Linux 沒有這個問題也沒有工具，整段不跑。
【邊界】訊號名稱相對於本次快取的 MOD 儲存空間。只寫變動與失敗補送，不搬移上局的旗標。
]]

local TAG = "[MinidoracatIMEGuardFor42]"
local DIR = "MinidoracatIMEGuard/"
local STATE_FILE = DIR .. "state.txt"
local EXIT_FILE = DIR .. "exiting.txt"
local HEARTBEAT_FILE = DIR .. "heartbeat.txt"
local HEARTBEAT_MAX_AGE = 10 -- 秒；工具每 2 秒寫一次
-- 進場後要讀滿幾個不同的秒才判定沒有工具。要看到兩筆晚於進場那一秒的心跳，最慢得等 1 + 2 個間隔（間隔是 2 秒
-- 加上工具的喚醒延遲）：5 次只剛好夠理想時序，2026-12-20 實機開著工具也閃了一下卡片。
local PROBE_READS = 8
local WINDOWS = isSystemWindows()

local root = getMyDocumentFolder() .. "/mod_storage/minidoracatimeguardfor42/"

local function put(name, content)
    local writer = getModStorage():writer(name)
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
    -- reader 和 exists 都會回落到舊 Lua 根。先查實體私檔，不能把舊工具當成已配對。
    if not fileExists(root .. HEARTBEAT_FILE) then return end
    local reader = getModStorage():reader(HEARTBEAT_FILE)
    if not reader then return end
    local line = reader:readLine()
    local complete = isEOF(reader:readLine())
    reader:close()
    if not fileExists(root .. HEARTBEAT_FILE) then return end
    if complete and line and string.match(line, "^%d+$") then return tonumber(line) end
end

--[[ 沒偵測到工具的提醒（notice.txt，一行："never"＝不再提醒、版本號＝這一版提醒過、其他＝還沒提醒）

伺服器 Mods= 必須列本 MOD，所以用不到輸入法的玩家也會載入它：提醒只在左上角放一張卡，
看滿 5 秒或按任一鈕才算提醒過；TOOL_REQUIRED 變了（新版 MOD 需要新版工具）才再提醒一次。
心跳只有時間，讀不出工具版號，所以「需要哪一版」只能由 MOD 自己記。
notice.txt 不屬於和工具之間的檔案協定：放在 MOD 儲存根目錄，工具只監看 MinidoracatIMEGuard/，寫它不會叫醒工具。
「選項 > 模組」的勾選框只是同一個值的另一個開關，不進 ModOptions.ini：原版 save() 會把沒載入的 MOD 的行黏在一起，
主選單沒有 MOD 建選項時按套用還會把整個檔清空；本 MOD 多半只在進伺服器時才載入，存那裡「不再提醒」會丟。
]]
local NOTICE_FILE = "notice.txt"
local TOOL_REQUIRED = "0.3.2" -- 只在新版 MOD 需要新版工具時改（references/release.md）
local SHOWN_MS, IDLE_MS = 5000, 15000

local function readNotice()
    -- reader 會回落到舊 Lua 根的同名檔：先確認私檔真的在
    if not fileExists(root .. NOTICE_FILE) then return "" end
    local reader = getModStorage():reader(NOTICE_FILE)
    if not reader then return "" end
    local line = reader:readLine()
    reader:close()
    return line or ""
end

local acked = ""
if WINDOWS then
    local ok, value = pcall(readNotice)
    if ok then acked = value end
end

local remindOption
local warnedNotice = false
local function setAcked(value)
    acked = value
    local ok, written = pcall(put, NOTICE_FILE, value) -- 寫不進去就下次再提醒，不重試
    if not (ok and written) and not warnedNotice then
        warnedNotice = true
        print(TAG .. " cannot write " .. root .. NOTICE_FILE .. "; the reminder choice will not be kept")
    end
    if remindOption then remindOption:setValue(value ~= "never") end
end

if WINDOWS and PZAPI and PZAPI.ModOptions then
    -- 原版選項 API 變了也不能拖垮下面的訊號寫檔
    local ok, err = pcall(function()
        local options = PZAPI.ModOptions:create("MinidoracatIMEGuardFor42", "UI_MinidoracatIMEGuard_Title")
        remindOption = options:addTickBox("Remind", "UI_MinidoracatIMEGuard_Remind", acked ~= "never", nil)
        remindOption.getValue = nil -- save() 只寫有 getValue 的選項（PZAPI/ModOptions.lua:263）：真相只在 notice.txt
        -- 重新打開時清掉「已提醒」，下次沒工具會再提醒一次
        remindOption.onChangeApply = function(_, on) setAcked(on and "" or "never") end
    end)
    if not ok then
        remindOption = nil
        print(TAG .. " options failed: " .. tostring(err))
    end
end

local probe
local Notice

local function closeNotice(card)
    card:removeFromUIManager()
    if probe and probe.card == card then probe = nil end
end

local function noticeClass()
    if Notice then return Notice end
    Notice = ISPanel:derive("MinidoracatIMEGuardNotice")
    -- UI 被 ESC 選單藏起來時不畫，計時自然停住
    function Notice:prerender()
        ISPanel.prerender(self)
        local ms = UIManager.getMillisSinceLastRender()
        self.shown = self.shown + ms
        if self.shown >= SHOWN_MS and acked ~= "never" and acked ~= TOOL_REQUIRED then setAcked(TOOL_REQUIRED) end
        if not self:isMouseOver() then self.idle = self.idle + ms end
        if self.idle >= IDLE_MS then
            closeNotice(self) -- 已勾的「不再提醒」在勾下時就寫了
            return
        end
        self.never:setSelected(1, acked == "never") -- 選項頁改了也跟著變
    end
    function Notice:render()
        for _, t in ipairs(self.texts) do
            self:drawText(t.text, t.x, t.y, t.c, t.c, t.c, 1, t.font)
        end
    end
    function Notice:onNever(_, selected)
        setAcked(selected and "never" or TOOL_REQUIRED)
    end
    function Notice:onOK()
        if acked ~= "never" then setAcked(TOOL_REQUIRED) end
        closeNotice(self)
    end
    return Notice
end

-- 換行由各語言的翻譯自己放 \n；寬度量最寬的一行，字型大小 1-5 都照字寬排
local function showNotice()
    local class = noticeClass()
    local tm = getTextManager()
    local small = tm:getFontHeight(UIFont.Small)
    local pad, gap = math.floor(small * 0.65), math.floor(small / 2)
    local texts, y, w = {}, pad, 0
    local function text(s, font, c)
        texts[#texts + 1] = { text = s, x = pad, y = y, c = c, font = font }
        w = math.max(w, tm:MeasureStringX(font, s))
        y = y + tm:MeasureStringY(font, s) + gap
    end
    text(getText("UI_MinidoracatIMEGuard_Title"), UIFont.Medium, 1)
    text(getText("UI_MinidoracatIMEGuard_NoticeHead"), UIFont.Small, 1)
    text(getText("UI_MinidoracatIMEGuard_NoticeBody"), UIFont.Small, 0.85)

    local card = class:new(0, 0, 10, 10)
    card:initialise()
    card.backgroundColor = { r = 0, g = 0, b = 0, a = 0.9 }
    card.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    card.texts, card.shown, card.idle = texts, 0, 0

    local okText = getText("UI_MinidoracatIMEGuard_NoticeOK")
    local btnW, btnH = tm:MeasureStringX(UIFont.Small, okText) + pad * 2, small + gap
    local never = ISTickBox:new(pad, y, 10, btnH, "", card, Notice.onNever, nil, nil)
    never.choicesColor = { r = 1, g = 1, b = 1, a = 1 }
    never.borderColor = { r = 1, g = 1, b = 1, a = 0.4 } -- 原版 0.2 在 0.9 黑底上幾乎看不到框（E2E 截圖）
    never:initialise()
    card:addChild(never) -- 要在 addOption 之前
    never:addOption(getText("UI_MinidoracatIMEGuard_NoticeNever"))
    never:setWidthToFit()
    local rowH = math.max(btnH, never:getHeight())
    never:setY(y + math.floor((rowH - never:getHeight()) / 2))
    local ok = ISButton:new(0, y + math.floor((rowH - btnH) / 2), btnW, btnH, okText, card, Notice.onOK, nil, nil)
    ok:initialise()
    ok:setBackgroundRGBA(1, 0.85, 0.4, 1)
    ok:setBackgroundColorMouseOverRGBA(1, 0.92, 0.6, 1)
    ok:setBorderRGBA(1, 0.85, 0.4, 1)
    ok.textColor = { r = 0.1, g = 0.08, b = 0.02, a = 1 }
    card:addChild(ok)
    card.never = never
    w = math.max(w, never:getWidth() + gap * 2 + btnW)
    y = y + rowH + gap
    text(getText("UI_MinidoracatIMEGuard_NoticeHint", getText("UI_mainscreen_option"), getText("UI_mainscreen_mods")), UIFont.Small, 0.62)

    local width = w + pad * 2
    ok:setX(width - pad - btnW)
    card:setWidth(width)
    card:setHeight(y - gap + pad)
    -- 側欄右邊、頂端收合的容器欄下方；分割畫面只給第一位玩家。物品欄可能被拖走，只拿它的標題列高度
    local data = getPlayerData(0)
    local inv = getPlayerInventory(0)
    card:setX(data and data.equipped and data.equipped:getRight() + 10 or getPlayerScreenLeft(0) + 84)
    card:setY(getPlayerScreenTop(0) + (inv and inv:titleBarHeight() or 16) + 12)
    card:addToUIManager()
    return card
end

local function checkHeartbeat()
    local now = getTimestamp()
    if probe.last == now then return end
    local ok, stamp = pcall(readHeartbeat)
    -- 進場時的舊值加一次未配對的開機就緒訊號，不能冒充兩次回應。
    if probe.last and ok and stamp and stamp > probe.start and math.abs(now - stamp) <= HEARTBEAT_MAX_AGE then
        if probe.stamp and stamp > probe.stamp then
            if probe.card then probe.card:removeFromUIManager() end -- 工具在卡片開著時連上：立刻收
            probe = nil
            print(TAG .. " companion tool alive")
            return
        end
        probe.stamp = stamp
    end
    probe.last = now
    if probe.card then return end -- 卡片開著：只等工具上線
    -- 只算真的讀過的秒數：MP 進場後會卡著等伺服器，用牆鐘期限的話有工具也會被判沒有
    probe.checks = probe.checks + 1
    if probe.checks <= PROBE_READS then return end
    print(TAG .. " companion tool not detected: " .. root .. HEARTBEAT_FILE .. " missing, invalid or not advancing")
    if acked == "never" or acked == TOOL_REQUIRED then
        probe = nil
        return
    end
    -- 建卡丟錯不能擋住 onTick 後面的 state.txt
    local shown, card = pcall(showNotice)
    if shown then
        probe.card = card
    else
        probe = nil
        print(TAG .. " reminder failed: " .. tostring(card))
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
    if not WINDOWS then return end
    probe = { start = getTimestamp(), checks = 0 }
    checkHeartbeat()
end)
