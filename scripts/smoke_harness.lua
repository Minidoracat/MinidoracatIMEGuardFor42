--[[
煙霧測試：用假的 PZ 全域載入**真正的** MOD Lua，跑行為情境並斷言結果。

    lua scripts/smoke_harness.lua        （repo 根目錄執行；標準 Lua 5.x 即可）

限制（必須誠實面對）：這是標準 Lua，不是遊戲的 Kahlua。
- 標準 Lua 有 next/xpcall，Kahlua 沒有——本 harness **測不出**誤用，
  那由 scripts/verify_mod.py 的靜態掃描負責（發版前兩者都要跑）
- 輸入法切換本身在外部工具（tools/pz-ime-guard），這裡只驗訊號端：「打字狀態變了才寫檔、寫的內容對、
  工具不在線時出提醒卡（看滿 5 秒或按鈕才算提醒過、不再提醒、非 Windows 不跑）、關程序的四條路徑會寫退出旗標
  而取消不會、打字中把游標位置與文字變動寫進 caret.txt（密碼框只寫序號、算位置出錯不拖累 state.txt）」。
  卡片的元件是假的，只驗流程與存檔；畫面、字型與位置的實際樣子要看實機。
  實機證據見 .omc/artifacts/e2e-*。
]]

local MEDIA = "MOD/MinidoracatIMEGuardFor42/Contents/mods/MinidoracatIMEGuardFor42/42/media/lua"

-- ===== 假的 PZ 全域 =====
local now = 1789590000            -- getTimestamp 是 epoch 秒
local typing = false
local files, old = {}, {}
local cache = "D:/遊戲 測試/client1"
function getMyDocumentFolder() return cache end
local writerAvailable = true
local prints = {}
local windows = true
function isSystemWindows() return windows end

function getTimestamp() return now end
function getText(key) return key end
function print(...) prints[#prints + 1] = table.concat({ ... }, " ") end
function getCore()
    return {
        isDoingTextEntry = function() return typing end,
        getScreenWidth = function() return 1600 end,
        getScreenHeight = function() return 900 end,
    }
end
-- 假的原版 UI 元件：只記建立、加入／移出 UIManager、勾選與按鈕回呼；滑鼠是否停在卡上由 mouseOver 決定
local cards, mouseOver, frameMs = {}, false, 0
local Base = {}
Base.__index = Base
function Base:derive(name) local c = setmetatable({ Type = name }, { __index = self }); c.__index = c; return c end
function Base:new(x, y, w, h) return setmetatable({ x = x, y = y, width = w, height = h, children = {} }, self) end
function Base:initialise() end
function Base:addChild(c) self.children[#self.children + 1] = c end
function Base:getX() return self.x end
function Base:getY() return self.y end
function Base:getWidth() return self.width end
function Base:getHeight() return self.height end
function Base:setX(v) self.x = v end
function Base:setY(v) self.y = v end
function Base:setWidth(v) self.width = v end
function Base:setHeight(v) self.height = v end
function Base:addToUIManager() cards[#cards + 1] = self end
function Base:removeFromUIManager() self.removed = true end
function Base:isMouseOver() return mouseOver end
function Base:prerender() end
function Base:drawText() end
ISPanel = Base:derive("ISPanel")
ISTickBox = Base:derive("ISTickBox")
function ISTickBox:new(x, y, w, h, name, target, fn) local o = Base.new(self, x, y, w, h); o.target, o.fn, o.sel = target, fn, {}; return o end
function ISTickBox:addOption(label) self.label, self.height = label, 22 end
function ISTickBox:setWidthToFit() self.width = 26 + 7 * #self.label end
function ISTickBox:setSelected(i, v) self.sel[i] = v end
function ISTickBox:click() self.sel[1] = not self.sel[1]; self.fn(self.target, 1, self.sel[1], nil, nil, self) end
ISButton = Base:derive("ISButton")
function ISButton:new(x, y, w, h, title, target, fn) local o = Base.new(self, x, y, w, h); o.target, o.fn = target, fn; return o end
function ISButton:setBackgroundRGBA() end
function ISButton:setBackgroundColorMouseOverRGBA() end
function ISButton:setBorderRGBA() end
function ISButton:click() self.fn(self.target, self) end
function getPlayerData() return { equipped = { getRight = function() return 70 end } } end
function getPlayerInventory() return { titleBarHeight = function() return 20 end } end
function getPlayerScreenLeft() return 0 end
function getPlayerScreenTop() return 0 end
local option -- 本 MOD 在「選項 > 模組」註冊的勾選框
PZAPI = { ModOptions = { create = function()
    return { addTickBox = function(_, id, name, value)
        option = { id = id, name = name, value = value }
        option.getValue = function(o) return o.value end
        option.setValue = function(o, v) o.value = v end
        return option
    end }
end } }

-- 假的 UI 樹：Java 的 ArrayList（size／get 從 0 起算）、面板、UITextBox2。字寬 7（"Big" 字型 10）、行高 20、內距 2。
local ui = {}
local function jlist(t) return { size = function() return #t end, get = function(_, i) return t[i + 1] end } end
local function panel(children, visible)
    return {
        class = "UIElement",
        isVisible = function() return visible ~= false end,
        getControls = function() return jlist(children) end,
    }
end
local function textbox(o)
    return {
        class = "UITextBox2", o = o,
        isVisible = function() return true end,
        isFocused = function() return o.focused end,
        getInset = function() return 2 end,
        getAbsoluteX = function() return o.x end,
        getAbsoluteY = function() return o.y end,
        getWidth = function() return o.w end,
        getTable = function() return o.font and { font = o.font } or nil end,
        isMasked = function() return o.masked or false end,
        isMultipleLine = function() return o.multi or false end,
        getCursorLine = function() return o.line or 0 end,
        getCursorPos = function() return o.cursor end,
        getText = function() return o.text end,
        getYScroll = function() return o.scroll or 0 end,
    }
end
function instanceof(e, name) return e.class == name or (name == "UIElement" and e.class == "UITextBox2") end
UIManager = { getUI = function() return jlist(ui) end, getMillisSinceLastRender = function() return frameMs end }
UIFont = { Small = "Small", Medium = "Medium" }
function getTextManager()
    return {
        MeasureStringX = function(_, font, s) return (font == "Big" and 10 or 7) * #s end,
        MeasureStringY = function(_, _, s) return 20 * (select(2, s:gsub("\n", "")) + 1) end,
        getFontHeight = function() return 20 end,
    }
end
local function rawWriter(name)
    if not writerAvailable then return nil end
    files[name] = ""
    return { write = function(_, s) files[name] = files[name] .. s end, close = function() end }
end
local function rawReader(name)
    local content = files[name]
    if content == nil then return nil end
    local pos = 1
    return {
        readLine = function()
            if pos > #content then return nil end
            local line, after = content:match("([^\r\n]*)\r?\n?()", pos)
            pos = after
            return line
        end,
        close = function() end,
    }
end

local handlers = {}
Events = setmetatable({}, {
    __index = function(_, name)
        return { Add = function(fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end }
    end,
})
local function fire(name) for _, fn in ipairs(handlers[name] or {}) do fn() end end

-- 42.23 的 ModStorage：reader 找不到私檔時回落到舊 Lua 根（old），只有絕對路徑 fileExists 看得出實體私檔。
local HB = "MinidoracatIMEGuard/heartbeat.txt"
local NOTICE = "notice.txt"
local private = cache .. "/mod_storage/minidoracatimeguardfor42/"
local reads = 0 -- 只算讀心跳
function fileExists(path)
    local name = path:sub(#private + 1)
    assert(path:sub(1, #private) == private and (name == HB or name == NOTICE))
    return files[name] ~= nil
end
local storage = {
    writer = function(_, name) return rawWriter(name) end,
    reader = function(_, name)
        if name == HB then reads = reads + 1 end
        if files[name] ~= nil then return rawReader(name) end
        local current = files
        files = old
        local reader = rawReader(name)
        files = current
        return reader
    end,
}
function getModStorage() return storage end
function getFileWriter() error("legacy writer used") end
function getFileReader() error("legacy reader used") end

-- ===== 載入受測程式碼 =====
local chunk = assert(loadfile(MEDIA .. "/client/IMEGuard/MinidoracatIMEGuard.lua"))
chunk()

-- ===== 測試工具 =====
local failures = 0
local function check(ok, label)
    if ok then io.write("  PASS  ", label, "\n")
    else failures = failures + 1; io.write("  FAIL  ", label, "\n") end
end
local STATE = "MinidoracatIMEGuard/state.txt"
local CARET = "MinidoracatIMEGuard/caret.txt"

-- ===== 情境一：打字狀態變化才寫檔，內容 1/0 =====
io.write("情境一：訊號寫檔\n")
check(#handlers.OnTickEvenPaused == 1 and #handlers.OnFETick == 1, "遊戲內與主選單各掛一個 tick handler")
local writes, order = {}, {} -- 每個檔寫了幾次、寫的先後
storage.writer = function(_, name)
    writes[name] = (writes[name] or 0) + 1
    order[#order + 1] = name
    return rawWriter(name)
end
local function n(name) return writes[name] or 0 end
fire("OnTickEvenPaused")
check(files[STATE] == "0" and n(STATE) == 1, "第一個 tick 寫出 0")
fire("OnTickEvenPaused"); fire("OnFETick")
check(n(STATE) == 1, "狀態沒變就不再寫檔")
check(n(CARET) == 0, "沒在打字不寫 caret.txt")
typing = true; fire("OnFETick")
check(files[STATE] == "1" and n(STATE) == 2, "文字框取得焦點 -> 寫 1")
check(files[CARET] == "1 800 600", "找不到聚焦的 UITextBox2 -> 位置給畫面中下方的固定點")
fire("OnTickEvenPaused")
check(n(STATE) == 2 and n(CARET) == 1, "打字中連續 tick 不重寫")
typing = false; fire("OnTickEvenPaused")
check(files[STATE] == "0" and n(STATE) == 3 and n(CARET) == 1, "失焦 -> 寫 0，不動 caret.txt")

-- ===== 情境二：寫檔失敗只警告一次、不炸 =====
io.write("情境二：寫檔失敗\n")
writerAvailable = false
local before = #prints
typing = true; fire("OnTickEvenPaused")
typing = false; fire("OnTickEvenPaused")
check(#prints == before + 1 and prints[#prints]:find("cannot write", 1, true), "writer 回 nil：一次警告，後續靜默")
writerAvailable = true

-- ===== 情境三：進遊戲時的工具在線判定 =====
io.write("情境三：heartbeat\n")
local function gameStart(update)
    cards = {}
    fire("OnGameStart")
    for second = 1, 10 do
        now = now + 1
        if update then update(second) end
        fire("OnTickEvenPaused")
    end
    return #cards
end
files[HB] = nil
check(gameStart() == 1 and cards[1].texts[1].text == "UI_MinidoracatIMEGuard_Title", "沒有 heartbeat -> 出一張提醒卡")
files[HB] = tostring(now - 3)
check(gameStart() == 1, "同一目錄 3 秒前的殘留 heartbeat 不算在線")
local function pulse(second)
    if second % 2 == 0 then files[HB] = tostring(now) end
end
check(gameStart(pulse) == 0 and prints[#prints]:find("tool alive", 1, true), "進場後真的更新才算在線")
-- 實際間隔是 2 秒加上喚醒延遲：進場那一秒先寫一筆（不算），之後每 2.15 秒一筆，每筆都在讀過之後才落地（2026-12-20 實機卡片閃一下）
local function lagging(second)
    for t = 0.9, second, 2.15 do
        if t > second - 1 then files[HB] = tostring(now - second + math.floor(t)) end
    end
end
check(gameStart(lagging) == 0 and prints[#prints]:find("tool alive", 1, true), "心跳間隔略長於 2 秒、相位最差：不閃卡")
check(gameStart(function() files[HB] = tostring(now - 11) end) == 1, "過期心跳即使變動也無效")
for _, bad in ipairs({ "", "garbage", "1e9", "123\n456" }) do
    files[HB] = bad
    check(gameStart() == 1, "空檔或損毀心跳 -> 提醒一次")
end
files[HB] = tostring(now + 5)
check(gameStart(function() files[HB] = tostring(now + 5) end) == 0, "時鐘稍微超前且持續更新也算在線")

-- ===== 情境四：正常退出訊號（只有真的要關程序才寫） =====
io.write("情境四：退出訊號\n")
local EXIT = "MinidoracatIMEGuard/exiting.txt"
local called = {}
MainScreen = { quitToDesktop = function() called[#called + 1] = "main" end }
ISPostDeathUI = { onConfirmQuitToDesktop = function(_, button) called[#called + 1] = "death:" .. button.internal end }
ISServerDisconnectUI = { onToDesktop = function() called[#called + 1] = "disconnect" end }
ISTermsOfServiceUI = { onButtonQuit = function() called[#called + 1] = "terms" end }
files[EXIT] = "1" -- 上一局關程序前寫的，工具沒開所以沒被消費掉
fire("OnGameBoot")
check(files[EXIT] == "0", "OnGameBoot 清掉殘留旗標，不讓上一局停守下一局")
MainScreen:quitToDesktop()
check(files[EXIT] == "1" and called[1] == "main", "主選單／遊戲內 Quit 確認後寫 1，原函式照常執行")

fire("OnGameBoot")
ISPostDeathUI:onConfirmQuitToDesktop({ internal = "NO" })
check(files[EXIT] == "0" and called[2] == "death:NO", "死亡畫面按 NO：原函式照跑，但不寫旗標")
ISPostDeathUI:onConfirmQuitToDesktop({ internal = "YES" })
check(files[EXIT] == "1" and called[3] == "death:YES", "死亡畫面按 YES：寫 1")

fire("OnGameBoot")
ISServerDisconnectUI:onToDesktop({})
check(files[EXIT] == "1" and called[4] == "disconnect", "斷線畫面 Quit：寫 1")
fire("OnGameBoot")
ISTermsOfServiceUI:onButtonQuit({})
check(files[EXIT] == "1" and called[5] == "terms", "服務條款 Quit：寫 1")

fire("OnGameBoot") -- 回主選單也會再觸發一次 OnGameBoot（IngameState.java:1069）
local beforeWrites = n(EXIT)
MainScreen:quitToDesktop()
check(n(EXIT) == beforeWrites + 1, "重複 OnGameBoot 不重複包裝（一次退出只寫一次）")

-- ===== 情境五：組字顯示的位置訊號（caret.txt，一行 "<seq> <x> <y>"；只有 "<seq>"＝不要畫） =====
io.write("情境五：游標位置與文字變動\n")
local function caret()
    local s, x, y = files[CARET]:match("^(%d+) (%-?%d+) (%-?%d+)$")
    return tonumber(s), tonumber(x), tonumber(y)
end
local function tick(times) for _ = 1, times or 1 do fire("OnTickEvenPaused") end end
local a = textbox({ x = 300, y = 300, w = 400, text = "abc", cursor = 3, focused = true })
local hidden = textbox({ x = 1, y = 1, w = 50, text = "", cursor = 0, focused = true })
ui = { panel({ panel({ a }) }), panel({ hidden }, false) }
order = {}
typing = true; tick()
local seq, x, y = caret()
check(x == 300 + 2 + 7 * 3 and y == 300 + 2, "單行框：游標 = 框左上 + 內距 + 游標前的字寬（跳過看不見的面板）")
check(order[1] == STATE and order[2] == CARET and files[STATE] == "1", "先寫 state 再寫位置：算位置出錯也不擋切換")
local wrote = n(CARET)
tick(3)
check(n(CARET) == wrote, "文字與位置都沒變就不寫")
a.o.text, a.o.cursor = "abcd", 4; tick()
local seq2, x2 = caret()
check(seq2 == seq + 1 and x2 == 300 + 2 + 7 * 4, "文字變了（送出一個字）-> 立刻寫，seq 加一")
a.o.text = "abcx"; tick()
local seq3, x3 = caret()
check(seq3 == seq2 + 1 and x3 == x2, "文字變了但座標沒變 -> seq 仍加一，整行不同")
wrote = n(CARET)
a.o.x = 310; tick()
check(n(CARET) == wrote, "只有位置變（拖面板）-> 不立刻寫")
tick(14)
seq, x = caret()
check(n(CARET) == wrote + 1 and seq == seq3 and x == 310 + 2 + 7 * 4, "位置變動最多每 15 tick 寫一次，seq 不變")

local b = textbox({ x = 50, y = 700, w = 200, text = "", cursor = 0, focused = true })
a.o.focused = false; ui[#ui + 1] = panel({ b }); tick()
seq, x, y = caret()
check(seq == seq3 + 1 and x == 52 and y == 702, "焦點換到另一個框 -> 重掃找到新的")
local m = textbox({ x = 100, y = 100, w = 300, text = "l1\nl2", cursor = 5, focused = true, multi = true, line = 1, scroll = -4 })
b.o.focused = false; ui[#ui + 1] = panel({ m }); tick()
seq, x, y = caret()
check(x == 102 and y == 100 + 2 + 2 * 20 - 4, "多行框：放在游標行的下一行靠左（含捲動量）")
local wide = textbox({ x = 10, y = 10, w = 60, text = string.rep("w", 50), cursor = 50, focused = true })
m.o.focused = false; ui[#ui + 1] = panel({ wide }); tick()
seq, x = caret()
check(x == 10 + 2 + (60 - 2 * 2), "文字比框寬：游標最遠算到框右緣")

local scans, rawGetUI = 0, UIManager.getUI
UIManager.getUI = function() scans = scans + 1; return rawGetUI() end
wide.o.focused = false; tick()
seq, x, y = caret()
check(scans == 1 and x == 800 and y == 600, "聚焦的不是 UITextBox2 -> 固定點")
tick(29)
check(scans == 1, "找不到框時不每 tick 掃 UI 樹")
a.o.focused = true; tick()
seq, x = caret()
check(scans == 2 and x == 310 + 2 + 7 * 4, "每 30 tick 重掃一次，找到就改用它")
wrote = n(CARET)
typing = false; tick()
check(files[STATE] == "0" and n(CARET) == wrote, "結束打字 -> 寫 0，不動 caret.txt")
scans = 0; tick(40)
check(scans == 0 and n(CARET) == wrote, "不打字時不掃 UI 樹、不寫 caret.txt")

local big = textbox({ x = 500, y = 500, w = 400, text = "ab", cursor = 2, focused = true, font = "Big" })
ui = { { class = "AtomUIElement" }, panel({ a }), panel({ big }) }
typing = true; tick()
seq, x, y = caret()
check(x == 500 + 2 + 10 * 2 and y == 502, "兩個聚焦的框取上層那個；不是 UIElement 的元素跳過；字寬用框自己的字型")
local pw = textbox({ x = 40, y = 40, w = 200, text = "****", cursor = 4, focused = true, masked = true })
a.o.focused, big.o.focused = false, false; ui[#ui + 1] = panel({ pw }); tick()
local only = files[CARET]
check(only:match("^%d+$") ~= nil and tonumber(only) == seq + 1, "密碼框：只寫序號（不要畫），不寫座標")
pw.o.text, pw.o.cursor = "*****", 5; tick(20)
check(files[CARET] == only, "密碼框裡打字：不再寫任何東西（座標等於字數）")
pw.o.focused, big.o.focused = false, true; tick()
seq, x = caret()
check(seq == tonumber(only) + 1 and x == 500 + 2 + 10 * 2, "離開密碼框回到一般的框 -> 又有座標")
typing = false; tick()

local broken = textbox({ x = 1, y = 1, w = 50, text = "", cursor = 0, focused = true })
broken.getCursorPos = nil -- 遊戲更新拿掉一個方法、或別的 MOD 的框不完整
big.o.focused = false; ui = { panel({ broken }) }
local logged = #prints
scans = 0; typing = true; tick()
check(files[STATE] == "1", "算位置丟錯 -> state.txt 照樣寫 1（切換輸入法不受影響）")
check(files[CARET]:match("^%d+$") ~= nil, "算位置丟錯 -> caret.txt 只剩序號，叫工具別畫")
wrote = n(CARET); tick(60)
check(#prints == logged + 1 and prints[#prints]:find("composition display disabled", 1, true) ~= nil, "錯誤只印一次")
check(scans == 1 and n(CARET) == wrote, "之後不再掃 UI 樹、不再寫 caret.txt")
typing = false; tick()
check(files[STATE] == "0", "停用組字顯示後，結束打字仍寫 0")

io.write("情境六：舊 Lua 根回落、重開與短暫寫入失敗\n")
old, files = files, {}
old[STATE], old[CARET], old[EXIT] = "1", "90 9 9", "1"
storage.writer = function(_, name) return rawWriter(name) end
reads = 0
local function boot()
    handlers, MainScreen, ui, typing = {}, { quitToDesktop = function() end }, {}, false
    chunk()
    fire("OnGameBoot")
    fire("OnFETick")
end
boot()
check(files[EXIT] == "0" and files[STATE] == "0", "第一次啟動只發佈本局旗標")
old[HB] = tostring(now)
check(gameStart(function() old[HB] = tostring(now) end) == 1 and reads == 0, "只有舊工具持續寫心跳：不讀回落檔")
check(prints[#prints]:find(private .. HB, 1, true), "離線訊息指向自訂快取的實體私檔")
for _, bad in ipairs({ "", "invalid", tostring(now) }) do
    files[HB] = bad
    check(gameStart(function() old[HB] = tostring(now) end) == 1, "新心跳損毀或停滯、舊根仍活躍：只提醒一次")
end
files[HB] = tostring(now - 3)
check(gameStart(function(s) if s == 1 then files[HB] = tostring(now) end end) == 1, "殘留加一次就緒訊號，沒有續寫仍提醒")
files[HB] = tostring(now - 3)
check(gameStart(pulse) == 0, "有殘留但工具持續回應，不提醒")
files[HB] = nil
check(gameStart(pulse) == 0 and prints[#prints]:find("tool alive", 1, true), "工具晚啟動，私有心跳恢復")
local beforeReads = reads
tick(120)
check(reads == beforeReads, "判定結束後不再探測心跳")
local realRead = storage.reader
check(gameStart(function() files[HB] = tostring(now) .. "\n456" end) == 1, "首行持續更新但還有第二行，不能算在線")
storage.reader = function(_, name)
    local reader = realRead(storage, name)
    files[name] = nil
    return reader
end
check(gameStart(function() files[HB] = tostring(now) end) == 1, "開檔到讀完之間私檔消失，不採信結果")
storage.reader = function()
    local first = true
    return { readLine = function() if first then first = false; return tostring(now) end end, close = function() end }
end
check(gameStart() == 1, "首行正確但讀檔中斷回零值：不是正常檔尾")
storage.reader = realRead
for round = 1, 2 do
    boot()
    check(files[EXIT] == "0" and files[STATE] == "0" and gameStart() == 1, "重開 " .. round .. "：退出重設、剛停的工具不算在線")
    typing = true; tick()
    check(files[STATE] == "1" and files[CARET] == "1 800 600", "新根接收打字與游標")
    typing = false; tick()
    MainScreen:quitToDesktop()
    check(files[STATE] == "0" and files[EXIT] == "1", "新根接收停打與退出")
end
writerAvailable = false
boot()
typing = true; tick()
writerAvailable = true
tick(15)
check(files[EXIT] == "0" and files[STATE] == "1" and files[CARET] == "1 800 600", "寫入恢復補最新值，不送已失效的舊值")
check(old[STATE] == "1" and old[CARET] == "90 9 9" and old[EXIT] == "1", "不搬移、不雙寫、不刪除舊檔")
local blocked
storage.writer = function(_, name)
    if name == blocked then return nil end
    order[#order + 1] = name
    return rawWriter(name)
end
boot()
blocked, ui, typing = STATE, { big }, true
big.o.focused = true
tick()
check(files[STATE] == "0" and files[CARET] == "1 522 502", "只鎖住狀態檔，位置先到")
blocked, order = nil, {}
tick(15)
check(order[1] == STATE and order[2] == CARET and files[STATE] == "1", "狀態補送後立即重送未變的位置")
blocked, order, ui = CARET, {}, { pw }
big.o.focused, pw.o.focused = false, true
tick()
check(order[1] == STATE and files[STATE] == "1" and files[CARET] == "1 522 502", "密碼欄清除失敗仍推進狀態檔，讓舊座標失效")
blocked = nil
tick(15)
check(files[CARET] == "2", "密碼欄補送不帶位置")
fire("OnGameStart")
fire("OnGameBoot")
cards = {}
now = now + 8; fire("OnFETick")
check(#cards == 0, "回主選單後不顯示上一局的提醒")

io.write("情境七：沒偵測到工具的提醒卡\n")
local function render(card, seconds, over) -- 每幀 100 毫秒；收起後原版不再畫它
    mouseOver, frameMs = over or false, 100
    for _ = 1, math.floor(seconds * 10 + 0.5) do
        if not card.removed then card:prerender() end
    end
    mouseOver = false
end
local function logged(text, from)
    for i = from + 1, #prints do
        if prints[i]:find(text, 1, true) then return true end
    end
    return false
end
local function tickSeconds(seconds, update)
    for s = 1, seconds do
        now = now + 1
        if update then update(s) end
        tick()
    end
end
local function fresh(notice)
    files[HB], files[NOTICE] = nil, notice
    boot()
end

windows, option = false, nil
fresh(nil)
local from = #prints
check(gameStart() == 0 and not logged("not detected", from) and option == nil, "Mac／Linux：不讀心跳、不出卡、不註冊選項")
windows = true

fresh(nil)
check(option and option.value == true and option.getValue == nil, "選項頁勾選框預設打開，且不寫進 ModOptions.ini")
cards = {}
fire("OnGameStart")
now = now + 30 -- MP 進場後卡著等伺服器
from = #prints
tickSeconds(7, pulse)
check(#cards == 0 and logged("tool alive", from), "進場卡頓 30 秒：工具照常回應就不誤判")

fresh(nil)
check(gameStart() == 1, "沒工具、沒提醒過 -> 出卡")
local card = cards[1]
check(card.x == 80 and card.y == 32, "卡片在側欄右緣 +10、容器欄標題列下方")
render(card, 4.9)
check(files[NOTICE] == nil, "顯示不滿 5 秒：不算提醒過")
boot()
check(gameStart() == 1, "不滿 5 秒就離開 -> 下次再提醒")
render(cards[1], 5)
local required = files[NOTICE]
check(required and required ~= "" and required ~= "never", "顯示滿 5 秒：記下這版需要的工具版本")
boot()
from = #prints
check(gameStart() == 0 and logged("not detected", from), "同一版提醒過就不再出卡，console 照印")

fresh("0.0.1")
check(gameStart() == 1, "記的是舊版本（新 MOD 需要新工具）-> 再提醒一次")
card = cards[1]
card.never:click()
check(files[NOTICE] == "never" and option.value == false, "勾「不再提醒」：寫 never，選項頁跟著取消")
render(card, 15)
check(card.removed and files[NOTICE] == "never", "15 秒自動收起，已勾的照樣算數")
boot()
check(option.value == false and gameStart() == 0, "不再提醒：重開後不出卡")
option:onChangeApply(true)
check(files[NOTICE] == "", "選項頁重新打開：清掉提醒紀錄")
boot()
check(gameStart() == 1, "重新打開後沒工具 -> 再提醒")
option:onChangeApply(false)
check(files[NOTICE] == "never", "選項頁取消：寫 never")

fresh(nil)
gameStart()
card = cards[1]
render(card, 20, true)
check(not card.removed, "滑鼠停在卡上 20 秒不收")
render(card, 14.9)
check(not card.removed, "移開後還不到 15 秒不收")
render(card, 0.1)
check(card.removed, "移開滿 15 秒收起")
files[HB] = tostring(now)
local readsBefore = reads
tickSeconds(5)
check(reads == readsBefore, "卡片收起後不再讀心跳")

fresh(nil)
gameStart()
card = cards[1]
from = #prints
tickSeconds(6, pulse)
check(card.removed and logged("tool alive", from) and files[NOTICE] == nil, "卡片開著時工具上線：立刻收卡，不算提醒過")

fresh(nil)
gameStart()
card = cards[1]
card.children[2]:click()
check(card.removed and files[NOTICE] == required, "按「知道了」：記下版本並收卡")

fresh(nil)
gameStart()
card = cards[1]
card.never:click()
card.children[2]:click()
check(card.removed and files[NOTICE] == "never", "勾「不再提醒」再按「知道了」：仍是 never")

fresh(nil)
gameStart()
card = cards[1]
option:onChangeApply(false)
render(card, 0.1)
check(card.never.sel[1] == true, "卡片開著時在選項頁取消：卡上的勾選跟著打勾")
card.never:click()
check(files[NOTICE] == required and option.value == true, "卡上取消勾選：寫回版本，選項頁跟著打開")

fresh(nil)
local realNew = ISPanel.new
ISPanel.new = function() error("boom") end
from = #prints
check(gameStart() == 0 and logged("reminder failed", from), "建卡丟錯：只印一行，不出卡")
ISPanel.new = realNew
typing = true; tick()
check(files[STATE] == "1", "建卡丟錯後打字照樣寫 state.txt")
typing = false; tick()

local realCreate = PZAPI.ModOptions.create
PZAPI.ModOptions.create = function() error("api changed") end
from = #prints
fresh(nil)
typing = true; tick()
check(files[STATE] == "1" and logged("options failed", from), "選項 API 丟錯：只印一行，打字照樣寫 state.txt")
typing = false; tick()
PZAPI.ModOptions.create = realCreate

old[NOTICE] = "never"
fresh(nil)
check(gameStart() == 1, "只有舊 Lua 根有 notice.txt：不採信，照樣提醒")
old[NOTICE] = nil

io.write("\n")
if failures > 0 then
    io.write(failures, " 項失敗\n")
    os.exit(1)
end
io.write("全部通過\n")
