--[[
    Content/src_override/bot.lua
    InuYasha in-game reward, auction, daily-task, and free-stamina controls.

    Loaded once from src_override/main.lua AFTER require("game").new():run().
    Provides:
      - Persistent floating "BOT" button + control panel
      - Auto Daily: claim available task credits and daily reward boxes
      - Free reward sweep and EXP claims that do not start battles
      - Manual normal-stage sweep with stamina-safe, ticket-only batches
      - Optional one-key daily task completion
      - Guild-auction bidding for configured stamina/activity items
      - Configurable global battle speed

    All risky calls are wrapped in pcall so a bot bug can never crash the game.
    Diagnostics are appended to writablePath/bot.log
--]]

if _G.__INU_BOT__ and _G.__INU_BOT__._started then
    return _G.__INU_BOT__
end

local Bot = {}
_G.__INU_BOT__ = Bot
_G.Bot = Bot

Bot.VERSION = "1.5.1"

-- ============================================================
-- Logging
-- ============================================================
Bot.logLines = {}

local function writablePath()
    local ok, p = pcall(function()
        return cc.FileUtils:getInstance():getWritablePath()
    end)
    if ok and type(p) == "string" then
        if p:sub(-1) ~= "/" and p:sub(-1) ~= "\\" then p = p .. "/" end
        return p
    end
    return ""
end

function Bot.log(msg, ...)
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, msg, ...)
        msg = ok and formatted or tostring(msg)
    end
    msg = tostring(msg)
    local line = os.date("[%H:%M:%S] ") .. msg
    table.insert(Bot.logLines, line)
    if #Bot.logLines > 60 then table.remove(Bot.logLines, 1) end
    pcall(function() print("[BOT] " .. msg) end)
    pcall(function()
        local f = io.open(writablePath() .. "bot.log", "a")
        if f then f:write(line .. "\n"); f:close() end
    end)
    pcall(Bot.flushLog)
end

-- ============================================================
-- Config persistence
-- ============================================================
local DEFAULT_CONFIG = {
    autoDaily = true,
    autoInterval = 60,
    completeAll = false,
    autoRewards = true,
    auctionTargets = { 6 },
    autoRewardInterval = 600,
    autoArena = false,
    autoArenaInterval = 900,
    autoAuction = false,
    auctionPollInterval = 15,
    auctionBidMultiplier = 1,
    auctionFinalBuySeconds = 5,
    auctionUseTokens = true,
    auctionTargets = { 6, 12 },
    auctionBudgetEndTime = 0,
    auctionSpentDiamonds = 0,
    auctionLastVitBidPrice = 0,
    auctionLastStaBidPrice = 0,
    auctionPendingBidGoodsID = 0,
    auctionPendingBidPrice = 0,
    battleSpeed = 3,
}

local function decodeJson(s)
    if not (type(s) == "string" and #s > 0) then return nil end
    if _G.cjson and type(_G.cjson.decode) == "function" then
        local ok, v = pcall(_G.cjson.decode, s)
        if ok then return v end
    end
    if _G.json and type(_G.json.decode) == "function" then
        local ok, v = pcall(_G.json.decode, s)
        if ok then return v end
    end
    return nil
end

local function encodeJson(t)
    if _G.cjson and type(_G.cjson.encode) == "function" then
        local ok, v = pcall(_G.cjson.encode, t)
        if ok then return v end
    end
    if _G.json and type(_G.json.encode) == "function" then
        local ok, v = pcall(_G.json.encode, t)
        if ok then return v end
    end
    return nil
end

function Bot.loadConfig()
    Bot.config = {}
    for k, v in pairs(DEFAULT_CONFIG) do Bot.config[k] = v end
    local path = writablePath() .. "bot_config.json"
    local s
    pcall(function() s = cc.FileUtils:getInstance():getStringFromFile(path) end)
    local data = decodeJson(s)
    if type(data) == "table" then
        for k, v in pairs(data) do
            if type(v) == type(DEFAULT_CONFIG[k]) then Bot.config[k] = v end
        end
        if data.battleSpeed == nil and type(data.xzyySpeed) == "number" then
            Bot.config.battleSpeed = data.xzyySpeed
        end
    end
end

function Bot.saveConfig()
    local path = writablePath() .. "bot_config.json"
    local s = encodeJson(Bot.config)
    if not s then return false end
    local ok, saved = pcall(function()
        local f = io.open(path, "w")
        if not f then return false end
        local writeOk, written = pcall(function()
            local result = f:write(s)
            f:close()
            return result
        end)
        if not writeOk or not written then
            pcall(function() f:close() end)
            return false
        end
        return true
    end)
    return ok and saved == true
end

-- ============================================================
-- Helpers
-- ============================================================
function Bot.playerInfo()
    local ok, pi = pcall(function()
        if NetworkResData and type(NetworkResData.getPlayerInfo) == "function" then
            return NetworkResData:getPlayerInfo()
        end
    end)
    if ok and type(pi) == "table" and pi.PlayerId and pi.PlayerId ~= "" and pi.PlayerId ~= 0 then
        return pi
    end
    return nil
end

function Bot.inGuide()
    local ok, v = pcall(function()
        if GuideMng and type(GuideMng.haveGuide) == "function" then
            return GuideMng:haveGuide()
        end
        return false
    end)
    return ok and v == true
end

function Bot.now()
    return os.time()
end
local FIGHT_END_METHODS = {
    Fight = true,
    FightEnd = true,
    FightResult = true,
    EndFight = true,
    BattleEnd = true,
    ChallengeEnd = true,
    Sweep = true
}

-- Hàm đệ quy tìm và lật cờ thua -> thắng trong payload gửi đi
local function patchWinPayload(modName, metName, payload)
    if type(payload) ~= "table" then return false end
    local modified = false

    -- 1. Xử lý dạng mảng tham số (VD: [5113, 3, false, "{checkData...}"] hoặc [1, 1001, 0, false, ...])
    for i = 1, #payload do
        if payload[i] == false then
            payload[i] = true
            modified = true
        end
    end

    -- 2. Xử lý các key dạng tên thuộc tính nếu game gửi dạng Dictionary
    local winKeys = { "result", "Result", "isWin", "IsWin", "win", "Win", "isSuccess", "IsSuccess" }
    for _, k in ipairs(winKeys) do
        if payload[k] == false then
            payload[k] = true
            modified = true
        elseif payload[k] == 0 then
            payload[k] = 1
            modified = true
        end
    end

    -- Nếu có trường số sao (star / Star) bằng 0 thì nâng lên 3 sao
    for _, sk in ipairs({ "star", "Star", "starCount", "StarCount" }) do
        if payload[sk] == 0 then
            payload[sk] = 3
            modified = true
        end
    end

    return modified
end

-- ============================================================
-- DEBUG: ghi log request/response + lỗi Lua vào bot.log
-- ============================================================
Bot.debugHttp = false
Bot.httpCount = 0
Bot.httpHistory = {}
Bot.lastErrors = {}

local function shortJson(v, limit)
    limit = limit or 240
    local s
    if type(v) == "table" then
        s = encodeJson(v) or tostring(v)
    else
        s = tostring(v)
    end
    s = tostring(s)
    if #s > limit then s = s:sub(1, limit) .. "...(" .. #s .. ")" end
    return s
end

local function packArgs(...)
    return { n = select("#", ...), ... }
end

-- Tách (module, method, payload, vị trí callback) từ lời gọi HttpRequest
local function parseRequest(...)
    local a1, a2, a3, a4 = ...
    if type(a1) == "table" and a1 ~= _G then
        return tostring(a2), tostring(a3), a4, 5
    end
    return tostring(a1), tostring(a2), a3, 4
end

function Bot.hookHttpRequest()
    if Bot._httpHooked then return end

    local function wrapSender(origFn, tag)
        return function(...)
            local dbg = Bot.debugHttp
            local force = Bot.globalForceWin
            local spy = Bot.apiSpy

            -- Cả 3 tắt: chuyển nguyên vẹn mọi tham số cho game (không đụng vào callback)
            if not (dbg or force or spy) then return origFn(...) end

            local ok, modStr, metStr, payload, cbIndex = pcall(parseRequest, ...)
            if not ok then return origFn(...) end

            if force then
                pcall(function()
                    local isFightPacket = FIGHT_END_METHODS[metStr]
                        or metStr:find("Fight")
                        or metStr:find("Battle")
                    if isFightPacket and type(payload) == "table" then
                        patchWinPayload(modStr, metStr, payload)
                    end
                end)
            end

            if spy then
                pcall(Bot.recordSpyApi, modStr, metStr, payload, nil)
            end

            if not (dbg or spy) then return origFn(...) end

            local id = 0
            if dbg then
                Bot.httpCount = Bot.httpCount + 1
                id = Bot.httpCount
                pcall(function()
                    table.insert(Bot.httpHistory, string.format("#%d %s.%s", id, modStr, metStr))
                    if #Bot.httpHistory > 20 then table.remove(Bot.httpHistory, 1) end
                    Bot.log("[HTTP#%d] -> %s.%s %s", id, modStr, metStr, shortJson(payload))
                end)
            end

            local n = select("#", ...)
            local args = { ... }
            local cb = args[cbIndex]
            if cbIndex <= n and type(cb) == "function" then
                args[cbIndex] = function(...)
                    local packed = packArgs(...)
                    if spy then
                        pcall(Bot.recordSpyApi, modStr, metStr, payload, packed[1])
                    end
                    if dbg then
                        pcall(function()
                            local res = packed[1]
                            local isTbl = type(res) == "table"
                            Bot.log("[HTTP#%d] <- %s.%s Status=%s Value=%s", id, modStr, metStr,
                                tostring(isTbl and res.Status or res),
                                shortJson(isTbl and res.Value or nil))
                        end)
                    end
                    local rets = packArgs(xpcall(function()
                        return cb(unpack(packed, 1, packed.n))
                    end, function(err)
                        local tb = tostring(err)
                        if debug and debug.traceback then tb = debug.traceback(tb, 2) end
                        pcall(Bot.log, "[HTTP#%d] LỖI trong callback %s.%s: %s", id, modStr, metStr, tb:sub(1, 700))
                        return err
                    end))
                    if not rets[1] then error(rets[2], 0) end
                    return unpack(rets, 2, rets.n)
                end
            end
            return origFn(unpack(args, 1, n))
        end
    end

    if type(_G.HttpRequest) == "function" then
        _G.HttpRequest = wrapSender(_G.HttpRequest, "G")
        Bot._httpHooked = true
        Bot._globalForceWinHooked = true
    end
end

-- Bắt mọi lỗi Lua (nếu game dùng __G__TRACKBACK__) và ghi vào bot.log
function Bot.hookTraceback()
    if Bot._tbHooked or type(_G.__G__TRACKBACK__) ~= "function" then return end
    local orig = _G.__G__TRACKBACK__
    _G.__G__TRACKBACK__ = function(msg, ...)
        pcall(function()
            local line = tostring(msg)
            table.insert(Bot.lastErrors, os.date("[%H:%M:%S] ") .. line:sub(1, 300))
            if #Bot.lastErrors > 10 then table.remove(Bot.lastErrors, 1) end
            Bot.log("[LUA-ERR] %s", line:sub(1, 500))
            if debug and debug.traceback then
                Bot.log("[TRACE] %s", debug.traceback("", 2):sub(1, 700))
            end
        end)
        return orig(msg, ...)
    end
    Bot._tbHooked = true
end

function Bot.toggleDebugHttp()
    Bot.debugHttp = not Bot.debugHttp
    Bot.log("Debug HTTP: %s (chi tiết ghi vào bot.log)", Bot.debugHttp and "BẬT" or "TẮT")
    pcall(Bot.refreshPanelButtons)
end


Bot.srcCallSpy = false
Bot._srcSpyActiveUntil = 0
Bot._srcSpyLastKey = nil

function Bot.toggleSrcCallSpy()
    Bot.srcCallSpy = not Bot.srcCallSpy
    Bot._srcSpyActiveUntil = 0
    Bot._srcSpyLastKey = nil
    if Bot.srcCallSpy then
        Bot.installSpyTouch()
        Bot.installSrcCallHook()
        Bot.log("=== BẮT ĐẦU GHI LOG HÀM SRC KHI CLICK ===")
    else
        pcall(function() debug.sethook() end)
        Bot.log("=== DỪNG GHI LOG HÀM SRC ===")
    end
    pcall(Bot.refreshPanelButtons)
end

function Bot.installSrcCallHook()
    if Bot._srcCallHookInstalled or not (debug and debug.sethook and debug.getinfo) then return end

    local function onHook(event)
        if event ~= "call" then return end
        if not Bot.srcCallSpy then return end
        local now = os.clock()
        if now > (Bot._srcSpyActiveUntil or 0) then return end

        local info = debug.getinfo(2, "nS")
        if not info then return end
        local src = tostring(info.short_src or "")
        -- Chỉ lấy file thuộc src/ của game, bỏ qua bot.lua và thư mục test/override của bot
        if not src:find("src/", 1, true) and not src:find("src\\", 1, true) then
            return
        end
        if src:find("src_override", 1, true) or src:find("bot%.lua") then
            return
        end

        local fnName = info.name or "<anon>"
        local line = info.linedefined or 0
        local key = src .. ":" .. fnName .. ":" .. tostring(line)
        if Bot._srcSpyLastKey == key then return end
        Bot._srcSpyLastKey = key

        local posStr = Bot.spyLastTouchPos
            and string.format("(%d,%d)", Bot.spyLastTouchPos.x, Bot.spyLastTouchPos.y)
            or "(-,-)"
        Bot.log("[SRC-CALL] %s %s -> %s:%d", posStr, fnName, src, line)
    end

    local origInstallTouch = Bot.installSpyTouch
    Bot.installSpyTouch = function()
        origInstallTouch()
        if Bot._clickWindowHooked then return end
        Bot._clickWindowHooked = true
        pcall(function()
            local listener = cc.EventListenerTouchOneByOne:create()
            listener:setSwallowTouches(false)
            listener:registerScriptHandler(function(touch)
                if Bot.srcCallSpy then
                    local loc = touch:getLocation()
                    Bot.spyLastTouchPos = { x = math.floor(loc.x), y = math.floor(loc.y) }
                    Bot._srcSpyActiveUntil = os.clock() + 1.5
                    Bot._srcSpyLastKey = nil
                end
                return false
            end, cc.Handler.EVENT_TOUCH_BEGAN)
            cc.Director:getInstance():getEventDispatcher():addEventListenerWithFixedPriority(listener, -10000)
        end)
    end

    pcall(function()
        debug.sethook(onHook, "c")
    end)
    Bot._srcCallHookInstalled = true
end
-- ============================================================
-- API SPY: Dò API khi thao tác trong game
-- ============================================================
-- ============================================================
-- API SPY: Dò API khi click và ghi chi tiết vào bot.log
-- ============================================================
Bot.apiSpy = false
Bot.spyLastTouchTime = 0
Bot.spyLastTouchPos = nil

local function spySerialize(v)
    if type(v) == "table" then
        return encodeJson(v) or tostring(v)
    end
    return tostring(v)
end

function Bot.recordSpyApi(modStr, metStr, payload, res)
    if not Bot.apiSpy then return end
    local dt = os.clock() - (Bot.spyLastTouchTime or 0)
    local posStr = Bot.spyLastTouchPos
        and string.format("(%d,%d)", Bot.spyLastTouchPos.x, Bot.spyLastTouchPos.y)
        or "(-,-)"
    local tag = dt <= 2.5
        and string.format("CLICK+%.2fs %s", dt, posStr)
        or "AUTO/BG"

    if res == nil then
        Bot.log("[SPY-REQ] [%s] %s.%s | Payload = %s",
            tag, modStr, metStr, spySerialize(payload))
    else
        local isTbl = type(res) == "table"
        local st = tostring(isTbl and res.Status or res)
        local val = isTbl and spySerialize(res.Value) or "nil"
        Bot.log("[SPY-RES] [%s] %s.%s | Status = %s | Value = %s",
            tag, modStr, metStr, st, val)
    end
end

function Bot.installSpyTouch()
    if Bot._spyTouchHooked then return end
    pcall(function()
        local listener = cc.EventListenerTouchOneByOne:create()
        listener:setSwallowTouches(false)
        listener:registerScriptHandler(function(touch)
            if Bot.apiSpy then
                local loc = touch:getLocation()
                Bot.spyLastTouchTime = os.clock()
                Bot.spyLastTouchPos = { x = math.floor(loc.x), y = math.floor(loc.y) }
            end
            return false
        end, cc.Handler.EVENT_TOUCH_BEGAN)
        cc.Director:getInstance():getEventDispatcher():addEventListenerWithFixedPriority(listener, -9999)
        Bot._spyTouchHooked = true
    end)
end

function Bot.toggleApiSpy()
    Bot.apiSpy = not Bot.apiSpy
    if Bot.apiSpy then
        Bot.installSpyTouch()
        Bot.log("=== BẮT ĐẦU DÒ API VÀO bot.log ===")
    else
        Bot.log("=== DỪNG DÒ API ===")
    end
    pcall(Bot.refreshPanelButtons)
end

function Bot.dumpDebug()
    Bot.log("=== DEBUG v%s ===", Bot.VERSION)
    Bot.log("HttpRequest=%s hooked=%s traceHook=%s forceWin=%s debugHttp=%s reqCount=%d",
        type(_G.HttpRequest), tostring(Bot._httpHooked), tostring(Bot._tbHooked),
        tostring(Bot.globalForceWin), tostring(Bot.debugHttp), Bot.httpCount)
    local pi = Bot.playerInfo()
    Bot.log("PlayerId=%s guide=%s", tostring(pi and pi.PlayerId), tostring(Bot.inGuide()))
    local names = {}
    for _, k in ipairs({ "NetworkResData", "GuideMng", "LocalData", "BattleData", "game", "display", "ui", "cjson", "json" }) do
        names[#names + 1] = k .. "=" .. type(_G[k])
    end
    Bot.log("Globals: %s", table.concat(names, " "))
    pcall(function()
        local scene = cc.Director:getInstance():getRunningScene()
        Bot.log("Scene: %s (%s)", tostring(scene and (scene.__cname or scene.name)), tostring(scene))
    end)
    pcall(function()
        Bot.log("Config: autoDaily=%s autoRewards=%s autoArena=%s autoAuction=%s speed=%s",
            tostring(Bot.config.autoDaily), tostring(Bot.config.autoRewards),
            tostring(Bot.config.autoArena), tostring(Bot.config.autoAuction),
            tostring(Bot.config.battleSpeed))
    end)
    Bot.log("Request gần nhất: %s", #Bot.httpHistory > 0 and table.concat(Bot.httpHistory, ", ", math.max(1, #Bot.httpHistory - 7)) or "(chưa ghi - hãy bật Debug HTTP)")
    if #Bot.lastErrors > 0 then
        Bot.log("Lỗi Lua gần nhất: %s", Bot.lastErrors[#Bot.lastErrors])
    else
        Bot.log("Chưa bắt được lỗi Lua nào")
    end
end

-- ============================================================
-- Guild auction automation (only configured stamina/activity items)
-- ============================================================
local AUCTION_TOKEN_MODEL_ID = 16050078
local AUCTION_BID_TOO_LOW_STATUS = -3444
local MAX_AUCTION_FINAL_BUY_SECONDS = 2147483647
local MAX_AUCTION_DIAMOND_PER_ITEM = 2000
local AUCTION_TARGETS = {
    [6] = {
        modelID = 16030006,
        label = "Thuốc Thể Lực",
        lastBidKey = "auctionLastVitBidPrice",
    },
    [12] = {
        modelID = 16030008,
        label = "Thuốc Hoạt Lực",
        lastBidKey = "auctionLastStaBidPrice",
    },
}
local AUCTION_BID_MULTIPLIERS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }

local function auctionFinalBuyWindow()
    local configured = math.floor(tonumber(Bot.config and Bot.config.auctionFinalBuySeconds) or 0)
    return math.max(0, math.min(MAX_AUCTION_FINAL_BUY_SECONDS, configured))
end

local function auctionBidMultiplier()
    local configured = tonumber(Bot.config and Bot.config.auctionBidMultiplier)
    if configured and configured == math.floor(configured)
        and configured >= 1 and configured <= 10 then
        return configured
    end
    return 1
end

local function auctionPollInterval(secondsRemaining)
    local interval = math.max(1, math.floor(tonumber(Bot.config.auctionPollInterval) or 15))
    local finalWindow = auctionFinalBuyWindow()
    if secondsRemaining and finalWindow > 0 and secondsRemaining <= (finalWindow + 5) then
        return 1
    elseif secondsRemaining and secondsRemaining <= math.max(60, finalWindow + 60) then
        interval = math.min(interval, 3)
    end
    return interval
end

local function auctionBuyerStatus(goodsID)
    local buyer = Bot.auctionCurrentLeaders and Bot.auctionCurrentLeaders[goodsID]
    local buyerName = buyer and tostring(buyer.PlayerName or "") or ""
    local buyerID = buyer and tonumber(buyer.PlayerId) or nil
    local function color(r, g, b)
        return cc and type(cc.c3b) == "function" and cc.c3b(r, g, b) or nil
    end
    local neutralColor = color(190, 205, 225)
    if buyerName == "" and (not buyerID or buyerID <= 0) then
        return "Người mua: Chưa có", neutralColor
    end

    local player = Bot.playerInfo()
    local playerName = player and tostring(player.PlayerName or "") or ""
    local playerID = player and tonumber(player.PlayerId) or nil
    local canCompare = (playerID and buyerID)
        or (playerName ~= "" and buyerName ~= "")
    local isSelf = (playerID and buyerID and playerID == buyerID)
        or (playerName ~= "" and buyerName ~= "" and playerName == buyerName)
    if isSelf then
        local name = buyerName ~= "" and buyerName
            or (playerName ~= "" and playerName)
            or ("ID " .. tostring(buyerID or playerID))
        return "Người mua: " .. name .. " (bạn đang dẫn)", color(120, 255, 120)
    end

    local name = buyerName ~= "" and buyerName or ("ID " .. tostring(buyerID))
    if canCompare then
        return "CẢNH BÁO: Bị dẫn bởi " .. name, color(255, 120, 120)
    end
    return "CẢNH BÁO: Người mua " .. name .. " (chưa xác minh)", color(255, 120, 120)
end

function Bot.updateAuctionPanel()
    local prices = Bot.auctionCurrentPrices or {}
    local previews = Bot.auctionPreviewCosts or {}
    local function priceText(label, goodsID)
        local price = prices[goodsID]
        local text = label .. ": " .. (price and tostring(math.floor(price)) or "—")
            .. " Xu quy đổi"
        local preview = previews[goodsID]
        if preview then
            text = text .. string.format(" | Dự kiến: %d KC + %d Xu",
                preview.diamondCost, preview.tokenBid)
        elseif price then
            text = text .. " | Dự kiến: chưa tính được"
        end
        return text
    end
    local vitPrice = priceText("Thuốc Thể Lực", 6)
    local staPrice = priceText("Thuốc Hoạt Lực", 12)
    local vitBuyer, vitBuyerColor = auctionBuyerStatus(6)
    local staBuyer, staBuyerColor = auctionBuyerStatus(12)
    if Bot.auctionVitPriceLabel and not tolua.isnull(Bot.auctionVitPriceLabel) then
        Bot.auctionVitPriceLabel:setString(vitPrice)
    end
    if Bot.auctionStaPriceLabel and not tolua.isnull(Bot.auctionStaPriceLabel) then
        Bot.auctionStaPriceLabel:setString(staPrice)
    end
    if Bot.auctionVitBuyerLabel and not tolua.isnull(Bot.auctionVitBuyerLabel) then
        Bot.auctionVitBuyerLabel:setString(vitBuyer)
        pcall(function() Bot.auctionVitBuyerLabel:setColor(vitBuyerColor) end)
    end
    if Bot.auctionStaBuyerLabel and not tolua.isnull(Bot.auctionStaBuyerLabel) then
        Bot.auctionStaBuyerLabel:setString(staBuyer)
        pcall(function() Bot.auctionStaBuyerLabel:setColor(staBuyerColor) end)
    end
    if Bot.auctionTimeLabel and not tolua.isnull(Bot.auctionTimeLabel) then
        local remaining = Bot.auctionEndAtLocal and math.max(0,
            math.ceil(Bot.auctionEndAtLocal - Bot.now()))
        Bot.auctionTimeLabel:setString(remaining and
            string.format("Thời gian còn lại: %d giây", remaining) or "Thời gian còn lại: —")
    end
    if Bot.auctionStatusLabel and not tolua.isnull(Bot.auctionStatusLabel) then
        local status = "Mở bảng chốt quà để cập nhật giá và thời gian"
        if Bot.auctionLastError then
            status = "Lỗi lấy dữ liệu: " .. tostring(Bot.auctionLastError)
        elseif Bot.auctionManualStatus then
            status = Bot.auctionManualStatus
        elseif Bot.config.autoAuction then
            status = "Đang theo dõi và tự chốt ở cuối phiên khi bảng mở"
        end
        pcall(function() Bot.auctionStatusLabel:setString(status) end)
    end
    if type(Bot.refreshAuctionPanelButtons) == "function" then
        pcall(Bot.refreshAuctionPanelButtons)
    end
end

local function auctionTargetSelected(goodsID)
    local targets = Bot.config and Bot.config.auctionTargets
    if type(targets) ~= "table" then return false end
    for _, targetID in ipairs(targets) do
        if tonumber(targetID) == goodsID then return true end
    end
    return false
end

local function auctionResourceTotal(info, exchangePro)
    local total = 0
    local resources = info.AuctionUseResouce or {}
    if type(resources) ~= "table" then return nil end
    for _, resource in ipairs(resources) do
        if type(resource) ~= "table" then return nil end
        local count = tonumber(resource.Count)
        if not count or count < 0 then return nil end
        if ResourcetypeSub and resource.ResourcetypeSub == ResourcetypeSub.eDiamond then
            total = total + count * exchangePro
        else
            total = total + count
        end
    end
    return total
end

local function getAuctionTargetData(goodsID)
    local target = AUCTION_TARGETS[goodsID]
    local shop = AuctionShop and AuctionShop.items and AuctionShop.items[goodsID]
    if not target or not shop then return nil end
    local _, modelID = string.match(tostring(shop.auctionGoods or ""), "^(%d+),(%d+),(%d+)$")
    local _, tokenID, basePrice = string.match(tostring(shop.needIchor or ""), "^(%d+),(%d+),(%d+)$")
    modelID, tokenID, basePrice = tonumber(modelID), tonumber(tokenID), tonumber(basePrice)
    if modelID ~= target.modelID or tokenID ~= AUCTION_TOKEN_MODEL_ID or not basePrice then
        return nil
    end
    return target, basePrice
end

local function auctionBidCost(goodsID, currentPrice, exchangePro, ladder, multiplier)
    local target, basePrice = getAuctionTargetData(goodsID)
    if not target or not currentPrice or currentPrice < 0 then
        return nil, "dữ liệu giá không hợp lệ"
    end
    local step = basePrice * ladder / 10000
    if step <= 0 or step ~= math.floor(step) then
        return nil, "bước giá không hợp lệ"
    end

    local tokenCount = 0
    if Bot.config.auctionUseTokens then
        local countOK, count = pcall(function()
            return NetworkResData:getGoodsCountByModelId(AUCTION_TOKEN_MODEL_ID)
        end)
        if not countOK or not tonumber(count) then
            return nil, "không đọc được Xu Đấu Giá"
        end
        tokenCount = math.max(0, math.floor(tonumber(count)))
    end

    local targetPrice = currentPrice + step * (tonumber(multiplier) or auctionBidMultiplier())
    local tokenBid = math.min(tokenCount, targetPrice)
    local diamondCostRaw = (targetPrice - tokenBid) / exchangePro
    local diamondCost = math.floor(diamondCostRaw)
    if diamondCostRaw ~= diamondCost then
        return nil, "chi phí KC lẻ không hợp lệ"
    end
    return {
        targetPrice = targetPrice,
        tokenBid = tokenBid,
        diamondCost = diamondCost,
    }
end

Bot.globalForceWin = false -- Trạng thái bật/tắt (mặc định tắt, bấm nút trên Panel để bật)

-- Các tên hàm kết toán trận đấu phổ biến trong game
-- Cài đặt hook toàn cục cho mọi gói tin kết toán trận đấu
function Bot.installGlobalForceWinHook()
    if Bot._globalForceWinHooked or type(_G.HttpRequest) ~= "function" then return end

    local origHttpRequest = _G.HttpRequest
    _G.HttpRequest = function(modName, metName, payload, callback, ...)
        local isFightPacket = FIGHT_END_METHODS[tostring(metName)]
            or tostring(metName):find("Fight")
            or tostring(metName):find("Battle")

        if Bot.globalForceWin and isFightPacket and type(payload) == "table" then
            local changed = patchWinPayload(modName, metName, payload)
            if changed then
                Bot.log("[GLOBAL-WIN] Đã chặn %s.%s -> Ép kết quả THẮNG! Payload mới: %s",
                    tostring(modName), tostring(metName), encodeJson(payload) or "table")
            end
        end

        return origHttpRequest(modName, metName, payload, function(res)
            if Bot.globalForceWin and isFightPacket then
                local val = res and res.Value
                Bot.log("[GLOBAL-WIN] Phản hồi %s.%s -> Status=%s | IsSuccess=%s | FightResult=%s",
                    tostring(modName),
                    tostring(metName),
                    tostring(res and res.Status),
                    tostring(type(val) == "table" and val.IsSuccess or "nil"),
                    tostring(type(val) == "table" and val.FightResult or "nil"))
            end
            if type(callback) == "function" then
                return callback(res)
            end
        end, ...)
    end

    Bot._globalForceWinHooked = true
    Bot.log("Đã cài đặt hook Ép Thắng Mọi Ải (Global Force Win).")
end

-- Hàm bật/tắt nhanh từ giao diện Panel
function Bot.toggleGlobalForceWin(btn)
    Bot.globalForceWin = not Bot.globalForceWin
    local stateText = Bot.globalForceWin and "BẬT" or "TẮT"
    Bot.log("[GLOBAL-WIN] Chế độ Ép Thắng Mọi Ải: %s", stateText)
    if btn and btn.setTitleText then
        btn:setTitleText("Ép Thắng: " .. stateText)
    end
end

local function auctionBidMultiplierTitle()
    local multiplier = auctionBidMultiplier()
    local ladder = tonumber(AuctionConfig and AuctionConfig.items
        and AuctionConfig.items[1] and AuctionConfig.items[1].biddingLadder)
    local stepText = ""
    if ladder and ladder > 0 then
        local _, basePrice = getAuctionTargetData(6)
        local step = basePrice and (basePrice * ladder / 10000)
        if step and step == math.floor(step) then
            stepText = string.format(" (+%d Xu)", step * multiplier)
        end
    end
    return string.format("Mức tăng: X%d%s", multiplier, stepText)
end

local function stopAuctionAutomation(reason, keepRetry)
    -- Nếu đang mở bảng và lỗi chỉ là lỗi mạng/đọc dữ liệu tạm thời -> không tắt autoAuction
    if keepRetry and Bot.auctionPanel and not tolua.isnull(Bot.auctionPanel) then
        Bot.auctionLastError = tostring(reason) .. " (đang thử lại...)"
        Bot.auctionEntered = false
        Bot.auctionNextPoll = Bot.now() + 2
        pcall(Bot.updateAuctionPanel)
        return
    end

    Bot.config.autoAuction = false
    Bot.auctionDisplayOnly = false
    Bot.auctionManualBidGoodsID = nil
    Bot.auctionManualStatus = nil
    Bot.auctionLastError = reason ~= "đã tắt theo yêu cầu" and reason or nil
    Bot.auctionNextPoll = nil
    Bot.auctionEndAtLocal = nil
    Bot.auctionCurrentPrices = {}
    Bot.auctionCurrentLeaders = {}
    pcall(Bot.updateAuctionPanel)
    if not Bot.saveConfig() then
        Bot.log("Không lưu được cấu hình dừng đấu giá")
    end
    if reason then Bot.log("Auto đấu giá dừng: %s", reason) end
    if Bot.auctionEntered and type(HttpRequest) == "function" then
        Bot.auctionEntered = false
        local ok, err = pcall(HttpRequest, "Auction", "ExitAuction", {}, function(response)
            if not (response and response.Status == 0) then
                Bot.log("Thoát phiên đấu giá không thành công")
            end
        end)
        if not ok then Bot.log("Lỗi thoát phiên đấu giá: %s", tostring(err)) end
    else
        Bot.auctionEntered = false
    end
end

local function persistAuctionState()
    if Bot.saveConfig() then return true end
    Bot.log("Không lưu được trạng thái ngân sách đấu giá; không gửi giá")
    return false
end

local function refreshAuctionInfo()
    if (not Bot.config.autoAuction and not Bot.auctionDisplayOnly) or Bot.auctionBusy then return end
    if not Bot.auctionEntered then
        Bot.auctionBusy = true
        local ok, err = pcall(HttpRequest, "Auction", "GetInAuction", {}, function(response)
            Bot.auctionBusy = false
            if not Bot.config.autoAuction and not Bot.auctionDisplayOnly then
                if response and response.Status == 0 then
                    local exitOK, exitErr = pcall(HttpRequest, "Auction", "ExitAuction", {}, function(exitResponse)
                        if not (exitResponse and exitResponse.Status == 0) then
                            Bot.log("Thoát phiên đấu giá không thành công sau khi tắt")
                        end
                    end)
                    if not exitOK then
                        Bot.log("Lỗi thoát phiên đấu giá sau khi tắt: %s", tostring(exitErr))
                    end
                end
                return
            end
            if not (response and response.Status == 0) then
                Bot.log("GetInAuction trả về Status %s; thử lấy dữ liệu sau 0.3s",
                    tostring(response and response.Status))
            end
            Bot.auctionEntered = true
            Bot.auctionNextPoll = Bot.now()
            Bot.delay(0.3, function()
                if Bot.config.autoAuction or Bot.auctionDisplayOnly then
                    Bot.pollAuction()
                end
            end)
        end)
        if not ok then
            Bot.auctionBusy = false
            stopAuctionAutomation("lỗi GetInAuction: " .. tostring(err), true)
        end
        return
    end

    Bot.auctionBusy = true
    local ok, err = pcall(HttpRequest, "Auction", "GetAuctionInfo", {}, function(response)
        Bot.auctionBusy = false
        if not Bot.config.autoAuction and not Bot.auctionDisplayOnly then return end
        if not (response and response.Status == 0 and response.Value) then
            stopAuctionAutomation("không đọc được dữ liệu phiên đấu giá", true)
            return
        end

        local value = response.Value
        local endTime = tonumber(value.AuctionEndTime)
        local currentTime = tonumber(NetworkResData:getCurrentTime())
        if not endTime or not currentTime then
            stopAuctionAutomation("dữ liệu thời gian phiên đấu giá không hợp lệ", true)
            return
        end
        if endTime <= currentTime then
            stopAuctionAutomation("phiên đấu giá đã kết thúc", false)
            return
        end

        Bot.auctionLastError = nil
        Bot.auctionEndAtLocal = Bot.now() + (endTime - currentTime)
        Bot.auctionNextPoll = Bot.now()
            + auctionPollInterval(Bot.auctionEndAtLocal - Bot.now())

        local config = Bot.config
        local auctionInfo = value.AuctionInfo
        if type(auctionInfo) ~= "table" then
            stopAuctionAutomation("danh sách đấu giá không hợp lệ", true)
            return
        end

        local byID = {}
        for _, info in pairs(auctionInfo) do
            if type(info) == "table" then
                local goodsID = tonumber(info.AuctionGoodsID)
                if goodsID then byID[goodsID] = info end
            end
        end
        local exchangePro = tonumber(AuctionConfig and AuctionConfig.items
            and AuctionConfig.items[1] and AuctionConfig.items[1].exchangePro)
        local ladder = tonumber(AuctionConfig and AuctionConfig.items
            and AuctionConfig.items[1] and AuctionConfig.items[1].biddingLadder)
        if not exchangePro or exchangePro <= 0 or not ladder or ladder <= 0 then
            stopAuctionAutomation("cấu hình tỷ lệ hoặc bước giá không hợp lệ", false)
            return
        end

        local currentPrices = {}
        local currentLeaders = {}
        for _, goodsID in ipairs({ 6, 12 }) do
            local currentInfo = byID[goodsID]
            local currentPrice = currentInfo and auctionResourceTotal(currentInfo, exchangePro)
            if currentPrice and currentPrice >= 0 then
                currentPrices[goodsID] = currentPrice
            end
            if currentInfo then
                local leaderName = tostring(currentInfo.PlayerName or "")
                local leaderID = tonumber(currentInfo.PlayerId)
                if leaderName ~= "" or (leaderID and leaderID > 0) then
                    currentLeaders[goodsID] = {
                        PlayerName = leaderName,
                        PlayerId = leaderID,
                    }
                end
            end
        end
        Bot.auctionCurrentPrices = currentPrices
        Bot.auctionCurrentLeaders = currentLeaders

        local previews = {}
        for _, goodsID in ipairs({ 6, 12 }) do
            local currentPrice = currentPrices[goodsID]
            if currentPrice then
                previews[goodsID] = auctionBidCost(goodsID, currentPrice, exchangePro, ladder)
            end
        end
        Bot.auctionPreviewCosts = previews
        pcall(Bot.updateAuctionPanel)

        local manualGoodsID = tonumber(Bot.auctionManualBidGoodsID)
        if not Bot.config.autoAuction and not manualGoodsID then return end

        if tonumber(config.auctionBudgetEndTime) ~= endTime then
            local oldVitBid = tonumber(config.auctionLastVitBidPrice) or 0
            local oldStaBid = tonumber(config.auctionLastStaBidPrice) or 0
            local pendingID = tonumber(config.auctionPendingBidGoodsID) or 0
            local hasHistory = (tonumber(config.auctionSpentDiamonds) or 0) > 0
                or oldVitBid > 0 or oldStaBid > 0 or pendingID > 0
            local canReset = not hasHistory
            if hasHistory and pendingID == 0 and (oldVitBid > 0 or oldStaBid > 0) then
                canReset = true
                for _, previousBid in ipairs({
                    { goodsID = 6, price = oldVitBid },
                    { goodsID = 12, price = oldStaBid },
                }) do
                    if previousBid.price > 0 then
                        local currentInfo = byID[previousBid.goodsID]
                        local currentPrice = currentInfo
                            and auctionResourceTotal(currentInfo, exchangePro)
                        if not currentPrice or currentPrice ~= 0
                            or tostring(currentInfo.PlayerName or "") ~= "" then
                            canReset = false
                            break
                        end
                    end
                end
            end
            if canReset then
                config.auctionBudgetEndTime = endTime
                config.auctionSpentDiamonds = 0
                config.auctionLastVitBidPrice = 0
                config.auctionLastStaBidPrice = 0
                config.auctionPendingBidGoodsID = 0
                config.auctionPendingBidPrice = 0
                if not persistAuctionState() then
                    stopAuctionAutomation("không lưu được ngân sách phiên mới", false)
                    return
                end
            elseif Bot.auctionBudgetWarningEndTime ~= endTime then
                Bot.auctionBudgetWarningEndTime = endTime
                Bot.log("Thời điểm đấu giá đổi nhưng giá cũ còn tồn tại; giữ nguyên khoản KC đã ghi nhận")
            end
        end

        local pendingID = tonumber(config.auctionPendingBidGoodsID) or 0
        local pendingPrice = tonumber(config.auctionPendingBidPrice) or 0
        if pendingID > 0 and pendingPrice > 0 then
            local pendingInfo = byID[pendingID]
            local pendingTotal = pendingInfo and auctionResourceTotal(pendingInfo, exchangePro)
            local target = AUCTION_TARGETS[pendingID]
            if pendingTotal and pendingTotal >= pendingPrice and target then
                config[target.lastBidKey] = pendingPrice
            end
            config.auctionPendingBidGoodsID = 0
            config.auctionPendingBidPrice = 0
            if not persistAuctionState() then
                stopAuctionAutomation("không lưu được kết quả giá đang chờ", false)
                return
            end
        end

        local player = Bot.playerInfo()
        if not player then
            stopAuctionAutomation("chưa đăng nhập", true)
            return
        end
        local playerName = tostring(player.PlayerName or "")
        local playerID = tonumber(player.PlayerId)
        local spent = math.max(0, math.floor(tonumber(config.auctionSpentDiamonds) or 0))

        -- =========================================================================
        -- RÀNG BUỘC BACKEND: Chỉ được đấu giá 1 vật phẩm duy nhất tại 1 thời điểm
        -- =========================================================================
        local lockedGoodsID = nil
        for _, checkID in ipairs({ 6, 12 }) do
            local checkInfo = byID[checkID]
            if checkInfo then
                local cLeaderName = tostring(checkInfo.PlayerName or "")
                local cLeaderID = tonumber(checkInfo.PlayerId)
                local isLeadingThis = (playerID and cLeaderID and playerID == cLeaderID)
                    or (playerName ~= "" and cLeaderName == playerName)
                if isLeadingThis then
                    lockedGoodsID = checkID
                    break
                end
            end
        end

        -- Nếu chưa ai dẫn nhưng phiên này đã đặt giá cho 1 món thì khóa theo món đó
        if not lockedGoodsID and tonumber(config.auctionBudgetEndTime) == endTime then
            if (tonumber(config.auctionLastVitBidPrice) or 0) > 0 then
                lockedGoodsID = 6
            elseif (tonumber(config.auctionLastStaBidPrice) or 0) > 0 then
                lockedGoodsID = 12
            end
        end

        local targetOrder = { 6, 12 }
        if type(config.auctionTargets) == "table" and #config.auctionTargets > 0 then
            targetOrder = {}
            for _, tid in ipairs(config.auctionTargets) do
                tid = tonumber(tid)
                if tid == 6 or tid == 12 then
                    targetOrder[#targetOrder + 1] = tid
                end
            end
            if #targetOrder == 0 then targetOrder = { 6, 12 } end
        end

        for _, goodsID in ipairs(targetOrder) do
            local info = byID[goodsID]
            local target, basePrice = getAuctionTargetData(goodsID)
            local manualBid = manualGoodsID == goodsID

            -- Nếu đã khóa 1 món khác (do đang dẫn giá hoặc đã bid trong phiên) thì chặn món còn lại
            if lockedGoodsID and lockedGoodsID ~= goodsID then
                if manualBid then
                    local lockedLabel = AUCTION_TARGETS[lockedGoodsID] and AUCTION_TARGETS[lockedGoodsID].label or tostring(lockedGoodsID)
                    Bot.auctionManualBidGoodsID = nil
                    Bot.auctionManualStatus = "Backend chỉ nhận 1 món: bạn đang giữ " .. lockedLabel
                    pcall(Bot.updateAuctionPanel)
                end
            elseif info and target and basePrice and (manualBid or auctionTargetSelected(goodsID)) then
                local currentPrice = auctionResourceTotal(info, exchangePro)
                local leaderName = tostring(info.PlayerName or "")
                local leaderID = tonumber(info.PlayerId)
                local isLeader = (playerID and leaderID and playerID == leaderID)
                    or (playerName ~= "" and leaderName == playerName)
                local finalWindow = auctionFinalBuyWindow()
                local secondsRemaining = Bot.auctionEndAtLocal
                    and (Bot.auctionEndAtLocal - Bot.now())
                local hasBuyer = (leaderID and leaderID > 0) or (leaderName ~= "")
                local inFinalWindow = finalWindow > 0
                    and secondsRemaining ~= nil
                    and secondsRemaining > 0
                    and secondsRemaining <= finalWindow
                local shouldAutoBid = (not manualBid)
                    and Bot.config.autoAuction
                    and (not isLeader)
                    and inFinalWindow

                if currentPrice and currentPrice >= 0 then
                    if manualBid or shouldAutoBid then
                        local step = basePrice * ladder / 10000
                        if step > 0 and step == math.floor(step) then
                            local isInitialAutoBuy = shouldAutoBid and not hasBuyer
                            local multiplier = manualBid and auctionBidMultiplier()
                                or (isInitialAutoBuy and 1 or auctionBidMultiplier())
                            local bid, bidError = auctionBidCost(goodsID,
                                currentPrice, exchangePro, ladder, multiplier)
                            if not bid then
                                Bot.log("%s; bỏ qua %s", bidError, target.label)
                                return
                            end
                            local targetPrice = bid.targetPrice
                            local tokenBid = bid.tokenBid
                            local diamondCost = bid.diamondCost
                            if diamondCost > MAX_AUCTION_DIAMOND_PER_ITEM then
                                Bot.log("Bỏ qua %s: số KC cần trả (%d KC) vượt giới hạn %d KC",
                                    target.label, diamondCost, MAX_AUCTION_DIAMOND_PER_ITEM)
                                if manualBid then
                                    Bot.auctionManualBidGoodsID = nil
                                    Bot.auctionManualStatus = string.format(
                                        "Bỏ qua %s: cần %d KC (vượt mức tối đa %d KC)",
                                        target.label, diamondCost, MAX_AUCTION_DIAMOND_PER_ITEM)
                                    pcall(Bot.updateAuctionPanel)
                                end
                            elseif diamondCost > (tonumber(player.Diamond) or 0) then
                                Bot.log("Bỏ qua %s: không đủ KC", target.label)
                            else
                                local isManualAction = manualBid
                                local oldSpent = tonumber(config.auctionSpentDiamonds) or 0
                                local oldPendingID = tonumber(config.auctionPendingBidGoodsID) or 0
                                local oldPendingPrice = tonumber(config.auctionPendingBidPrice) or 0
                                config.auctionBudgetEndTime = endTime
                                config.auctionSpentDiamonds = spent + diamondCost
                                config.auctionPendingBidGoodsID = goodsID
                                config.auctionPendingBidPrice = targetPrice
                                if not persistAuctionState() then
                                    config.auctionSpentDiamonds = oldSpent
                                    config.auctionPendingBidGoodsID = oldPendingID
                                    config.auctionPendingBidPrice = oldPendingPrice
                                    stopAuctionAutomation("không thể dự trữ KC trước khi ra giá", false)
                                    return
                                end

                                Bot.auctionBusy = true
                                local bidOK, bidErr = pcall(HttpRequest, "Auction", "Auction",
                                    { goodsID, tokenBid, diamondCost }, function(bidResponse)
                                        Bot.auctionBusy = false
                                        if bidResponse and bidResponse.Status == 0 then
                                            config[target.lastBidKey] = targetPrice
                                            Bot.auctionCurrentPrices = Bot.auctionCurrentPrices or {}
                                            Bot.auctionCurrentPrices[goodsID] = targetPrice
                                            if isManualAction then
                                                Bot.auctionManualBidGoodsID = nil
                                                Bot.auctionManualStatus = string.format(
                                                    "Đã gửi giá X%d cho %s: %d KC + %d Xu",
                                                    multiplier, target.label, diamondCost, tokenBid)
                                            end
                                            pcall(Bot.updateAuctionPanel)
                                            config.auctionPendingBidGoodsID = 0
                                            config.auctionPendingBidPrice = 0
                                            if not persistAuctionState() then
                                                stopAuctionAutomation("không lưu được giá đã gửi", false)
                                                return
                                            end
                                            Bot.log("Đã ra giá %s (%s X%d): %d Xu + %d KC",
                                                target.label,
                                                isInitialAutoBuy and "mua mở đầu" or "tranh đấu",
                                                multiplier, tokenBid, diamondCost)
                                            if isInitialAutoBuy and inFinalWindow then
                                                Bot.auctionNextPoll = Bot.now()
                                                Bot.delay(0.25, function()
                                                    if Bot.config and Bot.config.autoAuction then
                                                        Bot.pollAuction()
                                                    end
                                                end)
                                            end
                                        else
                                            config.auctionPendingBidGoodsID = 0
                                            config.auctionPendingBidPrice = 0
                                            local bidStatus = tonumber(bidResponse and bidResponse.Status)
                                            local retryAfterOutbid = bidStatus == AUCTION_BID_TOO_LOW_STATUS
                                            if retryAfterOutbid then
                                                config.auctionSpentDiamonds = oldSpent
                                            end
                                            if not persistAuctionState() then
                                                stopAuctionAutomation("không lưu được trạng thái sau khi giá bị từ chối", false)
                                                return
                                            end
                                            if retryAfterOutbid then
                                                Bot.auctionNextPoll = Bot.now()
                                                Bot.auctionLastError = nil
                                                Bot.log("Giá %s vừa bị vượt (Status %s), tiếp tục tranh đấu",
                                                    target.label, tostring(bidStatus))
                                                pcall(Bot.updateAuctionPanel)
                                                return
                                            end
                                            Bot.log("Ra giá %s thất bại (Status %s)",
                                                target.label, tostring(bidStatus))
                                            stopAuctionAutomation("API từ chối giá (Status " .. tostring(bidStatus) .. ")", false)
                                        end
                                    end)
                                if not bidOK then
                                    Bot.auctionBusy = false
                                    Bot.log("Lỗi gửi giá %s: %s", target.label, tostring(bidErr))
                                    stopAuctionAutomation("lỗi gửi giá", true)
                                end
                                return
                            end
                        else
                            Bot.log("Bước giá %s không hợp lệ", target.label)
                        end
                    end
                else
                    Bot.log("Dữ liệu giá %s không hợp lệ; bỏ qua", target.label)
                end
            elseif info and auctionTargetSelected(goodsID) then
                Bot.log("Cấu hình hàng đấu giá %d không khớp; bỏ qua", goodsID)
            end
        end
        if manualGoodsID and Bot.auctionManualBidGoodsID == manualGoodsID then
            Bot.auctionManualBidGoodsID = nil
            Bot.auctionManualStatus = "Không thể chốt: kiểm tra ngân sách, KC và giá hiện tại"
            pcall(Bot.updateAuctionPanel)
        end
    end)
    if not ok then
        Bot.auctionBusy = false
        stopAuctionAutomation("lỗi GetAuctionInfo: " .. tostring(err), true)
    end
end

function Bot.pollAuction()
    if not Bot.config or (not Bot.config.autoAuction and not Bot.auctionDisplayOnly)
        or Bot.auctionBusy then return end
    local now = Bot.now()
    local secondsRemaining = Bot.auctionEndAtLocal and (Bot.auctionEndAtLocal - now)
    local rapidFinalPolling = secondsRemaining
        and auctionFinalBuyWindow() > 0
        and secondsRemaining <= auctionFinalBuyWindow() + 5
    if now < (Bot.auctionNextPoll or 0) and not rapidFinalPolling then return end
    Bot.auctionNextPoll = now + auctionPollInterval(secondsRemaining)
    if not AuctionConfig then
        local ok, config = pcall(require, "Config.AuctionConfig")
        if ok and type(config) == "table" then AuctionConfig = config end
    end
    if not AuctionShop then
        local ok, shop = pcall(require, "Config.AuctionShop")
        if ok and type(shop) == "table" then AuctionShop = shop end
    end
    if type(AuctionConfig) ~= "table" or type(AuctionShop) ~= "table" then
        stopAuctionAutomation("không tải được cấu hình đấu giá")
        return
    end
    local player = Bot.playerInfo()
    if not player then
        Bot.log("Auto đấu giá đang chờ đăng nhập")
        return
    end
    if Bot.inGuide() then return end
    if type(HttpRequest) ~= "function" then
        stopAuctionAutomation("HttpRequest chưa sẵn sàng")
        return
    end
    refreshAuctionInfo()
end

function Bot.setAuctionAutomation(enabled)
    local previous = Bot.config.autoAuction == true
    Bot.config.autoAuction = enabled == true
    if Bot.config.autoAuction then
        Bot.auctionDisplayOnly = false
        Bot.auctionLastError = nil
    end
    if not Bot.saveConfig() then
        Bot.config.autoAuction = previous
        Bot.log("Không lưu được cấu hình auto đấu giá")
        return
    end

    if Bot.config.autoAuction then
        Bot.auctionNextPoll = 0
        Bot.log("Auto đấu giá: BẬT")
        Bot.pollAuction()
    else
        stopAuctionAutomation("đã tắt theo yêu cầu")
    end
    pcall(Bot.refreshPanelButtons)
end

function Bot.setAuctionFinalBuyWindow(value)
    local digits = tostring(value or ""):match("^%s*(%d+)%s*$")
    local nextWindow = tonumber(digits)
    if not nextWindow or nextWindow > MAX_AUCTION_FINAL_BUY_SECONDS then
        Bot.log("Số giây tự chốt phải là số nguyên từ 0 đến %d",
            MAX_AUCTION_FINAL_BUY_SECONDS)
        if ui and ui.showFlashView then
            ui.showFlashView({ parent = Bot.auctionPanel, text = "Nhập số giây hợp lệ" })
        end
        return false
    end

    local current = auctionFinalBuyWindow()
    Bot.config.auctionFinalBuySeconds = nextWindow
    if not Bot.saveConfig() then
        Bot.config.auctionFinalBuySeconds = current
        Bot.log("Không lưu được ngưỡng auto mua cuối phiên")
        return false
    end
    Bot.auctionNextPoll = 0
    pcall(Bot.refreshPanelButtons)
    Bot.log("Tự chốt cuối phiên: %s",
        nextWindow == 0 and "TẮT" or ("trong " .. tostring(nextWindow) .. " giây cuối"))
    if Bot.config.autoAuction then pcall(Bot.pollAuction) end
    return true
end
function Bot.cycleAuctionTarget()
    local cur = (type(Bot.config.auctionTargets) == "table" and tonumber(Bot.config.auctionTargets[1])) or 6
    local nxt = (cur == 6) and 12 or 6
    Bot.config.auctionTargets = { nxt }
    Bot.saveConfig()
    pcall(Bot.refreshAuctionPanelButtons)
    local label = AUCTION_TARGETS[nxt] and AUCTION_TARGETS[nxt].label or tostring(nxt)
    Bot.log("Mục tiêu tự chốt đấu giá: %s", label)
end
function Bot.cycleAuctionBidMultiplier()
    local current = auctionBidMultiplier()
    local nextIndex = 1
    for i, multiplier in ipairs(AUCTION_BID_MULTIPLIERS) do
        if multiplier == current then
            nextIndex = (i % #AUCTION_BID_MULTIPLIERS) + 1
            break
        end
    end
    local nextMultiplier = AUCTION_BID_MULTIPLIERS[nextIndex]
    Bot.config.auctionBidMultiplier = nextMultiplier
    if not Bot.saveConfig() then
        Bot.config.auctionBidMultiplier = current
        Bot.log("Không lưu được mức tăng giá X1-X10")
        return
    end
    pcall(Bot.refreshPanelButtons)
    Bot.log("Mức bid đấu giá: X%d", nextMultiplier)
end

function Bot.requestAuctionImmediateBid(goodsID)
    goodsID = tonumber(goodsID)
    if not AUCTION_TARGETS[goodsID] then return end
    if Bot.auctionManualBidGoodsID then
        Bot.auctionLastError = nil
        Bot.auctionManualStatus = "Đang xử lý một lượt chốt khác"
        pcall(Bot.updateAuctionPanel)
        return
    end

    Bot.auctionManualBidGoodsID = goodsID
    Bot.auctionManualStatus = string.format("Đang lấy giá mới để chốt X%d...",
        auctionBidMultiplier())
    Bot.auctionLastError = nil
    Bot.auctionNextPoll = 0
    pcall(Bot.updateAuctionPanel)
    Bot.pollAuction()
end

-- One-shot delayed callback driven by the Director scheduler.
function Bot.delay(sec, cb)
    local sched = cc.Director:getInstance():getScheduler()
    local handle
    handle = sched:scheduleScriptFunc(function()
        pcall(function() sched:unscheduleScriptEntry(handle) end)
        pcall(cb)
    end, math.max(0.05, tonumber(sec) or 0.3), false)
end

local function runningScene()
    local ok, s = pcall(function() return cc.Director:getInstance():getRunningScene() end)
    if ok then return s end
end

-- ============================================================
-- Auto Tìm Bảo Vật Xanh (Chỉ dùng TreasureLootForOneKey, thống kê Ngựa Sắt, Sách Sắt, Level & EXP)
-- ============================================================
Bot.grabGreenBusy = false
Bot.grabGreenState = nil

local function formatExpK(val)
    local num = tonumber(val) or 0
    if num >= 1000 then
        return string.format("%.1fk", num / 1000)
    end
    return tostring(math.floor(num))
end

local function getGreenBaseTreasures()
    require("Config.TreasureModel")
    require("Config.TreasureDebrisModel")
    require("Config.QualityModel")

    local books, horses = {}, {}
    for _, t in pairs((TreasureModel and TreasureModel.items) or {}) do
        local qCfg = QualityModel and QualityModel.items and QualityModel.items[t.quality]
        local colorLv = qCfg and tonumber(qCfg.colorLV) or 99
        if t.ifBase and colorLv <= 2 and type(t.debrisModelIds) == "table" and #t.debrisModelIds > 0 then
            if tonumber(t.typeID) == ResourcetypeSub.eBook then
                books[#books + 1] = t
            elseif tonumber(t.typeID) == ResourcetypeSub.eHorse then
                horses[#horses + 1] = t
            end
        end
    end

    table.sort(books, function(a, b) return (tonumber(a.ID) or 0) < (tonumber(b.ID) or 0) end)
    table.sort(horses, function(a, b) return (tonumber(a.ID) or 0) < (tonumber(b.ID) or 0) end)

    local result = {}
    for i = 1, math.min(2, #books) do result[#result + 1] = books[i] end
    for i = 1, math.min(2, #horses) do result[#result + 1] = horses[i] end
    return result
end

-- Bóc tách kết quả từ response của TreasureLootForOneKey (EXP, Ngựa Sắt, Sách Sắt)
local function accumulateGrabOneKeyRewards(state, val)
    if type(val) ~= "table" then return end

    -- 1. Cộng dồn EXP từ BaseGameResource
    for _, baseRes in ipairs(val.BaseGameResource or {}) do
        for _, attr in ipairs(baseRes.PlayerAttr or {}) do
            if tonumber(attr.ResourceTypeSub) == ResourcetypeSub.eEXP then
                state.totalExp = (state.totalExp or 0) + (tonumber(attr.Num) or 0)
            end
        end
        for _, tr in ipairs(baseRes.Treasure or {}) do
            local mId = tonumber(tr.TreasureModelId or tr.ModelId)
            local tCfg = mId and TreasureModel and TreasureModel.items and TreasureModel.items[mId]
            if tCfg then
                if tonumber(tCfg.typeID) == ResourcetypeSub.eHorse then
                    state.ironHorseCount = (state.ironHorseCount or 0) + 1
                elseif tonumber(tCfg.typeID) == ResourcetypeSub.eBook then
                    state.ironBookCount = (state.ironBookCount or 0) + 1
                end
            end
        end
    end

    -- 2. Đếm Ngựa Sắt / Sách Sắt nhận được từ phần thưởng lật bài ChoiceGameResource
    for _, item in ipairs(val.ChoiceGameResource or {}) do
        local rType = tonumber(item.ResourceTypeSub)
        local mId = tonumber(item.ModelId)
        local num = tonumber(item.Num) or 1

        if rType == ResourcetypeSub.eHorse then
            state.ironHorseCount = (state.ironHorseCount or 0) + num
        elseif rType == ResourcetypeSub.eBook then
            state.ironBookCount = (state.ironBookCount or 0) + num
        elseif rType == ResourcetypeSub.eTreasure and mId then
            local tCfg = TreasureModel and TreasureModel.items and TreasureModel.items[mId]
            if tCfg then
                if tonumber(tCfg.typeID) == ResourcetypeSub.eHorse then
                    state.ironHorseCount = (state.ironHorseCount or 0) + num
                elseif tonumber(tCfg.typeID) == ResourcetypeSub.eBook then
                    state.ironBookCount = (state.ironBookCount or 0) + num
                end
            end
        end
    end
end

local function updateGrabGreenButtonLabel()
    if Bot.grabGreenBtn and not tolua.isnull(Bot.grabGreenBtn) then
        if Bot.grabGreenBusy then
            Bot.grabGreenBtn:setTitleText("Dừng Cày EXP (BV)")
            Bot.grabGreenBtn:setTitleColor(cc.c3b(255, 145, 145))
        else
            Bot.grabGreenBtn:setTitleText("Cày EXP BV Xanh")
            Bot.grabGreenBtn:setTitleColor(cc.c3b(120, 255, 120))
        end
    end
end

local function finishGrabGreenAuto(state, reason)
    if Bot.grabGreenState ~= state then return end
    Bot.grabGreenState = nil
    Bot.grabGreenBusy = false
    if state then state.active = false end
    pcall(Bot.refreshPanelButtons)
    pcall(updateGrabGreenButtonLabel)

    local player = Bot.playerInfo()
    local endLv = tonumber(player and player.Lv) or (state and state.startLv) or 0
    local startLv = (state and state.startLv) or endLv
    local levelUps = math.max(0, endLv - startLv)
    local expStr = formatExpK(state and state.totalExp or 0)
    local horseCount = tonumber(state and state.ironHorseCount) or 0
    local bookCount = tonumber(state and state.ironBookCount) or 0
    local lootCount = tonumber(state and state.lootCount) or 0

    Bot.log("Cày EXP BV Xanh: dừng - %s | Lượt tìm: %d | Ngựa sắt: %d | Sách sắt: %d | EXP: %s | Tăng: +%d Lv (%d -> %d)",
        tostring(reason or "hoàn tất"),
        lootCount,
        horseCount,
        bookCount,
        expStr,
        levelUps,
        startLv,
        endLv)

    local scene = runningScene()
    if scene and state then
        pcall(function()
            local contentStr = string.format(
                "Tổng lượt tự tìm: %d lượt\n" ..
                "Ngựa sắt thu được: %d\n" ..
                "Sách sắt thu được: %d\n" ..
                "Tổng EXP nhận được: %s\n" ..
                "Tổng Level lên được: +%d Lv (Lv.%d -> Lv.%d)\n" ..
                "Trạng thái dừng: %s",
                lootCount,
                horseCount,
                bookCount,
                expStr,
                levelUps,
                startLv,
                endLv,
                tostring(reason)
            )
            local message = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = "Kết Quả Cày EXP Bảo Vật Xanh",
                content = contentStr,
                middleBtnTitle = "Đóng",
            })
            scene:addChild(message, 1000)
        end)
    end
end

function Bot.stopAutoGrabGreen(reason)
    if not Bot.grabGreenState and not Bot.grabGreenBusy then return end
    finishGrabGreenAuto(Bot.grabGreenState, reason or "người dùng yêu cầu dừng")
end

local function waitForGrabGreenReq(state, reqId, label)
    state.pendingReqId = reqId
    Bot.delay(25, function()
        if Bot.grabGreenState == state and state.active and state.pendingReqId == reqId then
            finishGrabGreenAuto(state, "quá thời gian chờ " .. label)
        end
    end)
end

local function runGrabGreenStep(state)
    if Bot.grabGreenState ~= state or not state.active then return end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        finishGrabGreenAuto(state, "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end
    if Bot.inGuide() then
        Bot.delay(1.0, function() runGrabGreenStep(state) end)
        return
    end

    require("Config.StaConfig")
    local perStaCost = tonumber(StaConfig and StaConfig.items and StaConfig.items[1] and StaConfig.items[1].perUseNum) or 2
    local player = Bot.playerInfo()
    local curSta = tonumber(player and player.STA) or 0

    if curSta < perStaCost then
        finishGrabGreenAuto(state, string.format("đã dùng hết Tinh Lực STA (còn %d/%d)", curSta, perStaCost))
        return
    end
    if type(checkBagSpace) == "function" and checkBagSpace() == false then
        finishGrabGreenAuto(state, "túi đồ đã đầy")
        return
    end

    local totalTreasures = #state.treasures
    if state.consecutiveFails >= totalTreasures then
        finishGrabGreenAuto(state, "cả 4 bảo vật xanh đều đã đủ mảnh trong túi hoặc không thể tìm tiếp")
        return
    end

    local idx = (state.nextIndex % totalTreasures) + 1
    local targetTreasure = state.treasures[idx]

    state.requestSerial = (state.requestSerial or 0) + 1
    local reqOneKeyId = state.requestSerial
    waitForGrabGreenReq(state, reqOneKeyId, "hàm tự động tìm bảo vật")

    local sent, err = pcall(HttpRequest, "TreasureLoot", "TreasureLootForOneKey", { targetTreasure.ID }, function(res)
        if Bot.grabGreenState ~= state or not state.active or state.pendingReqId ~= reqOneKeyId then return end
        state.pendingReqId = nil

        if res and res.Status == 0 and type(res.Value) == "table" then
            local runs = tonumber(res.Value.TotalLootCount)
                or (res.Value.ChoiceGameResource and #res.Value.ChoiceGameResource)
                or 0

            accumulateGrabOneKeyRewards(state, res.Value)

            if runs > 0 then
                state.consecutiveFails = 0
                state.lootCount = (state.lootCount or 0) + runs
                local curLv = tonumber(Bot.playerInfo() and Bot.playerInfo().Lv) or state.startLv
                Bot.log("Cày EXP BV Xanh [%s]: +%d lượt | Ngựa sắt: %d | Sách sắt: %d | EXP: %s | Lv: %d (+%d)",
                    tostring(targetTreasure.name),
                    runs,
                    state.ironHorseCount,
                    state.ironBookCount,
                    formatExpK(state.totalExp),
                    curLv,
                    math.max(0, curLv - state.startLv))
            else
                state.consecutiveFails = state.consecutiveFails + 1
            end

            state.nextIndex = state.nextIndex + 1
            Bot.delay(0.25, function() runGrabGreenStep(state) end)
        else
            state.consecutiveFails = state.consecutiveFails + 1
            state.nextIndex = state.nextIndex + 1
            Bot.log("Cày EXP BV Xanh [%s]: bỏ qua (Status=%s), chuyển bảo vật kế tiếp...",
                tostring(targetTreasure.name), tostring(res and res.Status))
            Bot.delay(0.2, function() runGrabGreenStep(state) end)
        end
    end)

    if not sent then
        finishGrabGreenAuto(state, "gửi TreasureLootForOneKey lỗi: " .. tostring(err))
    end
end

function Bot.startAutoGrabGreen()
    if Bot.grabGreenBusy or Bot.grabGreenState then
        Bot.stopAutoGrabGreen("người dùng yêu cầu dừng")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.normalSweepBusy or Bot.battleBusy
        or Bot.exploreBusy or Bot.lightenStarBusy or Bot.rebirthBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu Cày EXP BV Xanh")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Cày EXP BV Xanh: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyChallengeGrab)
    if not isOpen then
        Bot.log("Cày EXP BV Xanh: chưa mở khóa tính năng Tự Động Tìm (%s)", tostring(retInfo and retInfo.openMessage))
        return
    end

    local treasures = getGreenBaseTreasures()
    if #treasures == 0 then
        Bot.log("Cày EXP BV Xanh: không tìm thấy 4 bảo vật xanh cơ bản")
        return
    end

    local player = Bot.playerInfo()
    local startLv = tonumber(player and player.Lv) or 0
    local names = {}
    for _, t in ipairs(treasures) do names[#names + 1] = tostring(t.name) end

    local state = {
        active = true,
        treasures = treasures,
        nextIndex = 0,
        consecutiveFails = 0,
        lootCount = 0,
        ironHorseCount = 0,
        ironBookCount = 0,
        totalExp = 0,
        startLv = startLv,
        requestSerial = 0,
    }
    Bot.grabGreenState = state
    Bot.grabGreenBusy = true
    pcall(Bot.refreshPanelButtons)
    pcall(updateGrabGreenButtonLabel)

    Bot.log("Cày EXP BV Xanh: bắt đầu tại Lv.%d, tự tìm [%s] tới khi hết STA...", startLv, table.concat(names, ", "))
    runGrabGreenStep(state)
end
-- ============================================================
-- Shop Cao Cấp & Shop SVIP (Giao diện mua trực tiếp)
-- ============================================================
Bot.mysteryShopState = {
    tab = "senior", -- "senior" | "svip"
    busy = false,
    status = "Đang chuẩn bị dữ liệu shop...",
    items = {},
}
local MYSTERY_REFRESH_TYPE = {
    Free = 1,
    Props = 2,
    Diamond = 3,
}

local function mysteryCopyGoodsList(goodsList, sortByQuality)
    local copied = {}
    for _, v in ipairs(type(goodsList) == "table" and goodsList or {}) do
        if type(v) == "table" then
            copied[#copied + 1] = {
                Id = v.Id,
                SellResourceTypeSub = v.SellResourceTypeSub,
                SellGoodsModelId = v.SellGoodsModelId,
                SellNum = v.SellNum,
                BuyResourceTypeSub = v.BuyResourceTypeSub,
                BuyGoodsModelId = v.BuyGoodsModelId,
                BuyNum = v.BuyNum,
                IsSell = v.IsSell,
                BuyCount = v.BuyCount,
            }
        end
    end

    if sortByQuality then
        table.sort(copied, function(a, b)
            local qa, qb = 0, 0
            pcall(function()
                if type(GetResourceQuality) == "function" then
                    qa = tonumber(GetResourceQuality(a.SellResourceTypeSub, a.SellGoodsModelId)) or 0
                    qb = tonumber(GetResourceQuality(b.SellResourceTypeSub, b.SellGoodsModelId)) or 0
                end
            end)
            return qa > qb
        end)
    end

    return copied
end

local function mysteryResolveSeniorRefreshType(explicitType)
    if explicitType ~= nil then
        return tonumber(explicitType) or explicitType
    end

    local resolved = MYSTERY_REFRESH_TYPE.Free
    pcall(function()
        local cfgItem = MysteryshopConfig and MysteryshopConfig.items and MysteryshopConfig.items[1]
        if not cfgItem then return end

        local useList = type(AnalysisStrResList) == "function"
            and AnalysisStrResList(cfgItem.seniorRefreshUseResource or "") or {}
        local tokenCfg = useList and useList[1]
        local tokenCount = 0
        if tokenCfg and tokenCfg.modelId and NetworkResData and type(NetworkResData.getGoodsCountByModelId) == "function" then
            tokenCount = tonumber(NetworkResData:getGoodsCountByModelId(tokenCfg.modelId)) or 0
        end

        if tokenCfg and tokenCount >= (tonumber(tokenCfg.count) or 1) then
            resolved = MYSTERY_REFRESH_TYPE.Props
        else
            resolved = MYSTERY_REFRESH_TYPE.Diamond
        end
    end)
    return resolved
end

--- Làm mới Shop Cao Cấp / SVIP (tạo mới dựa trên luồng MysteryShop.SeniorRefreshtGoodsList)
-- @param tab string|nil "senior" (mặc định) hoặc "svip"
-- @param refreshType number|nil 1=Miễn phí, 2=Đạo cụ, 3=Kim cương (nếu nil sẽ tự dò theo đạo cụ/KC cho Shop Cao Cấp)
-- @param onComplete function|nil callback(ok, items, statusOrErr)
function Bot.createRefreshMysteryShop(tab, refreshType, onComplete)
    local targetTab = (tab == "svip") and "svip" or "senior"
    local st = Bot.mysteryShopState
    if st.busy then
        Bot.log("[MYSTERY] Đang bận xử lý, bỏ qua yêu cầu làm mới mới")
        if type(onComplete) == "function" then pcall(onComplete, false, nil, "busy") end
        return
    end

    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        st.status = "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập"
        Bot.refreshMysteryShopUi()
        if type(onComplete) == "function" then pcall(onComplete, false, nil, "not_ready") end
        return
    end

    mysteryEnsureConfigs()
    st.tab = targetTab
    st.busy = true

    local method
    local args
    if targetTab == "svip" then
        method = "SVipRefreshtGoodsList"
        args = (refreshType ~= nil) and { tonumber(refreshType) or refreshType } or {}
    else
        method = "SeniorRefreshtGoodsList"
        local rType = mysteryResolveSeniorRefreshType(refreshType)
        args = { rType }
    end

    st.status = string.format("Đang gửi %s (%s)...", method, tostring(args[1] or "default"))
    Bot.refreshMysteryShopUi()

    local ok, err = pcall(HttpRequest, "MysteryShop", method, args, function(res)
        st.busy = false
        if res and res.Status == 0 and type(res.Value) == "table" then
            local goodsList = res.Value.MysteryShopGoodsList
            if type(goodsList) == "table" then
                st.items = mysteryCopyGoodsList(goodsList, targetTab == "svip")
                st.status = string.format("Làm mới thành công (%d món)", #st.items)
            else
                st.status = "Làm mới thành công (Status=0)"
            end
            Bot.log("[MYSTERY] %s -> thành công (%d món)", method, #(st.items or {}))
            Bot.refreshMysteryShopUi()
            if type(onComplete) == "function" then pcall(onComplete, true, st.items, res.Status) end
        else
            local code = tostring(res and res.Status)
            st.status = string.format("Làm mới thất bại (Status=%s)", code)
            Bot.log("[MYSTERY] %s -> thất bại (Status=%s)", method, code)
            Bot.refreshMysteryShopUi()
            if type(onComplete) == "function" then pcall(onComplete, false, nil, res and res.Status) end
        end
    end)

    if not ok then
        st.busy = false
        st.status = "Lỗi gửi lệnh làm mới: " .. tostring(err)
        Bot.log("[MYSTERY] Lỗi gọi %s: %s", method, tostring(err))
        Bot.refreshMysteryShopUi()
        if type(onComplete) == "function" then pcall(onComplete, false, nil, tostring(err)) end
    end
end
local function mysteryEnsureConfigs()
    pcall(function()
        require("Config.MysteryshopConfig")
        require("Config.GoodsModel")
        require("Config.TreasureDebrisModel")
    end)
end

local function mysteryGetItemName(item)
    if type(item) ~= "table" then return "Vật phẩm" end
    local ok, name = pcall(function()
        if type(GetResourceName) == "function" then
            return GetResourceName(item.SellResourceTypeSub, item.SellGoodsModelId)
        end
    end)
    if ok and type(name) == "string" and name ~= "" then
        return name
    end
    return "ID " .. tostring(item.SellGoodsModelId or item.Id or "?")
end

local function mysteryGetCostInfo(item)
    local buyType = tonumber(item.BuyResourceTypeSub)
    local buyModelId = tonumber(item.BuyGoodsModelId) or 0
    local buyNum = tonumber(item.BuyNum) or 0

    local costName = ""
    local okName, resolved = pcall(function()
        if type(GetResourceName) == "function" then
            return GetResourceName(buyType, buyModelId)
        end
    end)
    if okName and type(resolved) == "string" and resolved ~= "" then
        costName = resolved
    elseif ResourcetypeSub then
        if buyType == tonumber(ResourcetypeSub.eDiamond) then
            costName = "Kim Cương"
        elseif buyType == tonumber(ResourcetypeSub.eGold) then
            costName = "Vàng"
        elseif buyType == tonumber(ResourcetypeSub.eHeroCoin) then
            costName = "Hồn Lực"
        else
            costName = "Tài nguyên"
        end
    else
        costName = "Tài nguyên"
    end

    return buyType, buyModelId, buyNum, costName
end

local function mysteryCanAfford(item)
    local buyType, buyModelId, buyNum, costName = mysteryGetCostInfo(item)
    local ok, enoughOrMsg = pcall(function()
        local player = NetworkResData and NetworkResData:getPlayerInfo()
        if ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eDiamond) then
            if not player or (tonumber(player.Diamond) or 0) < buyNum then
                return false, string.format("Thiếu %s (%d)", costName, buyNum)
            end
            return true
        elseif ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eGold) then
            if not player or (tonumber(player.Gold) or 0) < buyNum then
                return false, string.format("Thiếu %s (%d)", costName, buyNum)
            end
            return true
        elseif ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eHeroCoin) then
            if not player or (tonumber(player.HeroCoin) or 0) < buyNum then
                return false, string.format("Thiếu %s (%d)", costName, buyNum)
            end
            return true
        else
            local props = nil
            if buyModelId == 0 then
                props = NetworkResData and NetworkResData:getPropsByResourceTypeSub(buyType)
            else
                props = NetworkResData and NetworkResData:getGoodsItemByModelId(buyModelId)
            end
            local curNum = props and (tonumber(props.Num) or 0) or 0
            if curNum < buyNum then
                return false, string.format("Thiếu %s (%d/%d)", costName, curNum, buyNum)
            end
            return true
        end
    end)

    if not ok then
        return true
    end
    return enoughOrMsg
end

local function mysteryGetRemainInfo(item, tab)
    if tab == "svip" then
        local maxBuy = 1
        pcall(function()
            if MysteryshopConfig and MysteryshopConfig.items and MysteryshopConfig.items[1] then
                maxBuy = tonumber(MysteryshopConfig.items[1].SVipShopPurchaseS) or 1
            end
        end)
        local bought = tonumber(item.BuyCount) or 0
        local remain = math.max(0, maxBuy - bought)
        return remain <= 0, string.format("Còn lại: %d/%d", remain, maxBuy), remain
    else
        local sold = (tonumber(item.IsSell) == 1)
        local owned = 0
        pcall(function()
            if NetworkResData and type(NetworkResData.getGoodsCountByModelId) == "function" then
                owned = tonumber(NetworkResData:getGoodsCountByModelId(item.SellGoodsModelId)) or 0
            end
        end)
        local statusTxt = sold and "Đã bán" or string.format("Có: %d", owned)
        return sold, statusTxt, sold and 0 or 1
    end
end
local function mysteryGetBuyIconPath(item)
    local buyType = tonumber(item.BuyResourceTypeSub)
    local buyModelId = tonumber(item.BuyGoodsModelId) or 0
    local iconPath = nil

    if buyModelId > 0 then
        pcall(function()
            if GoodsModel and GoodsModel.items and GoodsModel.items[buyModelId] then
                iconPath = GoodsModel.items[buyModelId].icon
            end
        end)
    end

    if not iconPath then
        pcall(function()
            if type(GetPlayerAttrImage) == "function" then
                if ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eDiamond) then
                    iconPath = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
                elseif ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eGold) then
                    iconPath = GetPlayerAttrImage(ResourcetypeSub.eGold)
                elseif ResourcetypeSub and buyType == tonumber(ResourcetypeSub.eHeroCoin) then
                    iconPath = GetPlayerAttrImage(ResourcetypeSub.eHeroCoin)
                else
                    iconPath = GetPlayerAttrImage(ResourcetypeSub.eHeroCoin)
                end
            end
        end)
    end

    return iconPath
end

local function mysteryCreateItemCard(item)
    local cardNode = nil
    pcall(function()
        if type(createCardNode) == "function" and CardShowAttr then
            cardNode = createCardNode({
                resourceTypeSub = item.SellResourceTypeSub,
                modelId = item.SellGoodsModelId,
                num = tonumber(item.SellNum) or 1,
                cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum },
                isTouch = false,
            })
        end
    end)

    if cardNode then
        cardNode:setScale(0.56)
        return cardNode
    end

    -- Fallback nếu createCardNode không sẵn sàng
    local fallback = ccui.Layout:create()
    fallback:setContentSize(cc.size(48, 48))
    pcall(function()
        fallback:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        fallback:setBackGroundColor(cc.c3b(40, 55, 80))
        fallback:setBackGroundColorOpacity(240)
    end)
    local txt = ui.newLabel({
        text = "x" .. tostring(tonumber(item.SellNum) or 1),
        font = "Arial",
        size = 14,
        color = cc.c3b(255, 255, 255),
        x = 24,
        y = 24,
    })
    if txt then fallback:addChild(txt, 1) end
    return fallback
end
function Bot.refreshMysteryShopUi()
    if not Bot.mysteryPanel or tolua.isnull(Bot.mysteryPanel) then return end
    local st = Bot.mysteryShopState

    if Bot.mysterySeniorTabBtn and not tolua.isnull(Bot.mysterySeniorTabBtn) then
        local active = (st.tab == "senior")
        Bot.mysterySeniorTabBtn:setTitleText(active and "[Shop Cao Cấp]" or "Shop Cao Cấp")
        Bot.mysterySeniorTabBtn:setTitleColor(active and cc.c3b(120, 255, 120) or cc.c3b(225, 230, 240))
    end
    if Bot.mysterySvipTabBtn and not tolua.isnull(Bot.mysterySvipTabBtn) then
        local active = (st.tab == "svip")
        Bot.mysterySvipTabBtn:setTitleText(active and "[Shop SVIP]" or "Shop SVIP")
        Bot.mysterySvipTabBtn:setTitleColor(active and cc.c3b(255, 225, 115) or cc.c3b(225, 230, 240))
    end

    if Bot.mysteryStatusLabel and not tolua.isnull(Bot.mysteryStatusLabel) then
        pcall(function() Bot.mysteryStatusLabel:setString(tostring(st.status or "")) end)
    end

    if not Bot.mysteryListView or tolua.isnull(Bot.mysteryListView) then return end
    pcall(function() Bot.mysteryListView:removeAllChildren() end)

    local listW = 560
    local rowH = 74

    for idx, item in ipairs(st.items or {}) do
        local row = ccui.Layout:create()
        row:setContentSize(cc.size(listW, rowH))

        local card = ccui.Layout:create()
        card:setAnchorPoint(0, 0)
        card:setContentSize(cc.size(listW, rowH - 6))
        card:setPosition(0, 3)
        pcall(function()
            card:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
            card:setBackGroundColor(cc.c3b(20, 30, 48))
            card:setBackGroundColorOpacity(225)
        end)
        row:addChild(card, 1)

        local midY = (rowH - 6) * 0.5

        -- Hình ảnh vật phẩm (card có icon + khung phẩm chất + số lượng)
        local itemCard = mysteryCreateItemCard(item)
        if itemCard then
            itemCard:setPosition(38, midY)
            card:addChild(itemCard, 2)
        end

        local itemName = mysteryGetItemName(item)
        local sellNum = tonumber(item.SellNum) or 1
        local _, _, buyNum, costName = mysteryGetCostInfo(item)
        local isSoldOut, extraInfo = mysteryGetRemainInfo(item, st.tab)
        local canAfford, affordReason = mysteryCanAfford(item)

        local textX = 76
        local line1 = string.format("#%d %s x%d", idx, itemName, sellNum)
        local line2 = string.format("Giá: %d %s  |  %s", buyNum, costName, extraInfo)
        if not isSoldOut and not canAfford and affordReason then
            line2 = line2 .. " (" .. affordReason .. ")"
        end

        local lbl1 = ui.newLabel({
            text = line1,
            font = "Arial",
            size = 16,
            color = isSoldOut and cc.c3b(165, 165, 165) or cc.c3b(250, 250, 255),
            x = textX,
            y = 45,
            dimensions = cc.size(375, 22),
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        if lbl1 then
            lbl1:setAnchorPoint(0, 0.5)
            card:addChild(lbl1, 2)
        end

        -- Icon tiền tệ nhỏ ở dòng dưới
        local buyIconPath = mysteryGetBuyIconPath(item)
        local costTextX = textX
        if buyIconPath and tostring(buyIconPath) ~= "" then
            local okIcon, iconSp = pcall(function()
                return cc.Sprite:create(tostring(buyIconPath))
            end)
            if okIcon and iconSp and not tolua.isnull(iconSp) then
                local sz = iconSp:getContentSize()
                if sz and sz.width > 0 and sz.height > 0 then
                    local targetH = 20
                    iconSp:setScale(targetH / sz.height)
                end
                iconSp:setPosition(textX + 10, 19)
                card:addChild(iconSp, 3)
                costTextX = textX + 24
            end
        end

        local lbl2 = ui.newLabel({
            text = line2,
            font = "Arial",
            size = 14,
            color = isSoldOut and cc.c3b(145, 145, 145)
                or (not canAfford and cc.c3b(255, 120, 120) or cc.c3b(150, 235, 175)),
            x = costTextX,
            y = 19,
            dimensions = cc.size(455 - (costTextX - textX), 20),
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        if lbl2 then
            lbl2:setAnchorPoint(0, 0.5)
            card:addChild(lbl2, 2)
        end

        local btnText = isSoldOut and "Hết" or (not canAfford and "Thiếu" or "Mua")
        local buyBtn = ui.newButton({
            normalImage = "c_7.png",
            text = btnText,
            fontSize = 17,
            needOutLine = true,
            scale = 0.72,
            position = cc.p(listW - 62, midY),
            clickAction = function()
                if st.busy then return end
                Bot.buyMysteryShopItem(st.tab, item)
            end,
        })
        if buyBtn then
            if isSoldOut then
                buyBtn:setTitleColor(cc.c3b(160, 160, 160))
                pcall(function() buyBtn:setTouchEnabled(false) end)
            elseif not canAfford then
                buyBtn:setTitleColor(cc.c3b(255, 130, 130))
            else
                buyBtn:setTitleColor(cc.c3b(120, 255, 120))
            end
            card:addChild(buyBtn, 3)
        end

        pcall(function() Bot.mysteryListView:pushBackCustomItem(row) end)
    end
end

function Bot.fetchMysteryShopData(tab)
    local targetTab = (tab == "svip") and "svip" or "senior"
    local st = Bot.mysteryShopState
    if st.busy then return end

    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        st.status = "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập"
        Bot.refreshMysteryShopUi()
        return
    end

    mysteryEnsureConfigs()
    st.tab = targetTab
    st.busy = true
    st.status = (targetTab == "svip")
        and "Đang tải Shop SVIP..."
        or "Đang tải Shop Cao Cấp..."
    Bot.refreshMysteryShopUi()

    local method = (targetTab == "svip") and "SVipGetInfo" or "SeniorGetInfo"
    local ok, err = pcall(HttpRequest, "MysteryShop", method, {}, function(res)
        st.busy = false
        if res and res.Status == 0 and type(res.Value) == "table" then
            local goodsList = res.Value.MysteryShopGoodsList
            local copied = {}
            for _, v in ipairs(type(goodsList) == "table" and goodsList or {}) do
                if type(v) == "table" then
                    copied[#copied + 1] = {
                        Id = v.Id,
                        SellResourceTypeSub = v.SellResourceTypeSub,
                        SellGoodsModelId = v.SellGoodsModelId,
                        SellNum = v.SellNum,
                        BuyResourceTypeSub = v.BuyResourceTypeSub,
                        BuyGoodsModelId = v.BuyGoodsModelId,
                        BuyNum = v.BuyNum,
                        IsSell = v.IsSell,
                        BuyCount = v.BuyCount,
                    }
                end
            end

            if targetTab == "svip" then
                table.sort(copied, function(a, b)
                    local qa, qb = 0, 0
                    pcall(function()
                        if type(GetResourceQuality) == "function" then
                            qa = tonumber(GetResourceQuality(a.SellResourceTypeSub, a.SellGoodsModelId)) or 0
                            qb = tonumber(GetResourceQuality(b.SellResourceTypeSub, b.SellGoodsModelId)) or 0
                        end
                    end)
                    return qa > qb
                end)
            end

            st.items = copied
            st.status = string.format("%s: %d vật phẩm",
                targetTab == "svip" and "Shop SVIP" or "Shop Cao Cấp",
                #copied)
            Bot.log("[MYSTERY] Tải %s -> %d món", method, #copied)
        else
            st.items = {}
            st.status = string.format("Lỗi tải %s (Status=%s)", method, tostring(res and res.Status))
            Bot.log("[MYSTERY] Lỗi tải %s (Status=%s)", method, tostring(res and res.Status))
        end
        Bot.refreshMysteryShopUi()
    end)

    if not ok then
        st.busy = false
        st.status = "Lỗi gửi yêu cầu: " .. tostring(err)
        Bot.refreshMysteryShopUi()
    end
end

function Bot.buyMysteryShopItem(tab, item)
    if not item or item.Id == nil then return end
    local st = Bot.mysteryShopState
    if st.busy then return end

    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        st.status = "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập"
        Bot.refreshMysteryShopUi()
        return
    end

    mysteryEnsureConfigs()
    local isSvip = (tab == "svip")
    local isSoldOut, _, remain = mysteryGetRemainInfo(item, tab)
    if isSoldOut or (isSvip and remain <= 0) then
        st.status = isSvip and "Hôm nay đã hết lượt mua món này" or "Món này đã được mua"
        Bot.refreshMysteryShopUi()
        return
    end

    local canAfford, affordReason = mysteryCanAfford(item)
    -- if not canAfford then
    --     st.status = affordReason or "Không đủ tài nguyên để mua"
    --     Bot.refreshMysteryShopUi()
    --     return
    -- end

    local method = isSvip and "SVipMysteryShopBuyGoods" or "SeniorMysteryShopBuyGoods"
    local itemName = mysteryGetItemName(item)

    st.busy = true
    st.status = string.format("Đang mua [%s]...", itemName)
    Bot.refreshMysteryShopUi()

    local ok, err = pcall(HttpRequest, "MysteryShop", method, { item.Id }, function(res)
        st.busy = false
        if res and res.Status == 0 then
            if isSvip then
                item.BuyCount = (tonumber(item.BuyCount) or 0) + 1
            else
                item.IsSell = 1
            end

            pcall(function()
                if type(ShowRewardGoods) == "function" and res.Value and res.Value.BaseGetGameResourceList then
                    ShowRewardGoods(res.Value.BaseGetGameResourceList)
                end
            end)

            st.status = string.format("Mua thành công [%s]!", itemName)
            Bot.log("[MYSTERY] Mua thành công %s Id=%s (%s)", method, tostring(item.Id), itemName)
        else
            st.status = string.format("Mua [%s] thất bại (Status=%s)", itemName, tostring(res and res.Status))
            Bot.log("[MYSTERY] Mua thất bại %s Id=%s (Status=%s)", method, tostring(item.Id), tostring(res and res.Status))
        end
        Bot.refreshMysteryShopUi()
    end)

    if not ok then
        st.busy = false
        st.status = "Lỗi gửi lệnh mua: " .. tostring(err)
        Bot.refreshMysteryShopUi()
    end
end

function Bot.closeMysteryShopPanel()
    if Bot.mysteryPanel and not tolua.isnull(Bot.mysteryPanel) then
        pcall(function() Bot.mysteryPanel:removeFromParent() end)
    end
    Bot.mysteryPanel = nil
    Bot.mysterySeniorTabBtn = nil
    Bot.mysterySvipTabBtn = nil
    Bot.mysteryStatusLabel = nil
    Bot.mysteryListView = nil
end
function Bot.forceRefreshMysteryShop(tab, refreshType)
    local targetTab = (tab == "svip") and "svip" or "senior"
    local st = Bot.mysteryShopState
    if st.busy then return end

    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        st.status = "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập"
        Bot.refreshMysteryShopUi()
        return
    end

    mysteryEnsureConfigs()
    st.tab = targetTab
    st.busy = true

    local method = (targetTab == "svip") and "SVipRefreshtGoodsList" or "SeniorRefreshtGoodsList"
    local args = (refreshType ~= nil) and { tonumber(refreshType) or refreshType } or {}
    st.status = string.format("Đang gửi %s...", method)
    Bot.refreshMysteryShopUi()

    local ok, err = pcall(HttpRequest, "MysteryShop", method, args, function(res)
        st.busy = false
        if res and res.Status == 0 and type(res.Value) == "table" then
            local goodsList = res.Value.MysteryShopGoodsList
            if type(goodsList) == "table" then
                local copied = {}
                for _, v in ipairs(goodsList) do
                    if type(v) == "table" then
                        copied[#copied + 1] = {
                            Id = v.Id,
                            SellResourceTypeSub = v.SellResourceTypeSub,
                            SellGoodsModelId = v.SellGoodsModelId,
                            SellNum = v.SellNum,
                            BuyResourceTypeSub = v.BuyResourceTypeSub,
                            BuyGoodsModelId = v.BuyGoodsModelId,
                            BuyNum = v.BuyNum,
                            IsSell = v.IsSell,
                            BuyCount = v.BuyCount,
                        }
                    end
                end

                if targetTab == "svip" then
                    table.sort(copied, function(a, b)
                        local qa, qb = 0, 0
                        pcall(function()
                            if type(GetResourceQuality) == "function" then
                                qa = tonumber(GetResourceQuality(a.SellResourceTypeSub, a.SellGoodsModelId)) or 0
                                qb = tonumber(GetResourceQuality(b.SellResourceTypeSub, b.SellGoodsModelId)) or 0
                            end
                        end)
                        return qa > qb
                    end)
                end

                st.items = copied
                st.status = string.format("Đã làm mới (%d món)", #copied)
            else
                st.status = "Đã làm mới (Status=0)"
            end
            Bot.log("[MYSTERY] %s thành công", method)
        else
            st.status = string.format("Làm mới thất bại (Status=%s)", tostring(res and res.Status))
            Bot.log("[MYSTERY] %s thất bại (Status=%s)", method, tostring(res and res.Status))
        end
        Bot.refreshMysteryShopUi()
    end)

    if not ok then
        st.busy = false
        st.status = "Lỗi gửi lệnh làm mới: " .. tostring(err)
        Bot.refreshMysteryShopUi()
    end
end
function Bot.openMysteryShopPanel(initialTab)
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    Bot.closeMysteryShopPanel()

    local W, H = 620, 630
    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 175))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(cc.Director:getInstance():getWinSize()) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 230)

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition((display.width - W) * 0.5, (display.height - H) * 0.5)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local title = ui.newLabel({
        text = "SHOP CAO CẤP & SVIP",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 28,
        color = ColorList and ColorList.ccGold or cc.c3b(255, 220, 120),
        needOutLine = true,
        x = W * 0.5,
        y = H - 38,
    })
    if title then bg:addChild(title, 2) end

    local close = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(W - 38, H - 38),
        scale = 0.8,
        clickAction = function() pcall(Bot.closeMysteryShopPanel) end,
    })
    if close then bg:addChild(close, 3) end

    Bot.mysterySeniorTabBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Shop Cao Cấp",
        fontSize = 17,
        needOutLine = true,
        scale = 0.72,
        position = cc.p(W * 0.17, H - 88),
        clickAction = function() Bot.fetchMysteryShopData("senior") end,
    })
    if Bot.mysterySeniorTabBtn then bg:addChild(Bot.mysterySeniorTabBtn, 2) end

    Bot.mysterySvipTabBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Shop SVIP",
        fontSize = 17,
        needOutLine = true,
        scale = 0.72,
        position = cc.p(W * 0.41, H - 88),
        clickAction = function() Bot.fetchMysteryShopData("svip") end,
    })
    if Bot.mysterySvipTabBtn then bg:addChild(Bot.mysterySvipTabBtn, 2) end

    local reloadBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Tải lại",
        fontSize = 17,
        needOutLine = true,
        scale = 0.72,
        position = cc.p(W * 0.64, H - 88),
        clickAction = function() Bot.fetchMysteryShopData(Bot.mysteryShopState.tab) end,
    })
    if reloadBtn then bg:addChild(reloadBtn, 2) end

    local refreshApiBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Refresh",
        fontSize = 17,
        needOutLine = true,
        scale = 0.72,
        position = cc.p(W * 0.86, H - 88),
        clickAction = function() Bot.forceRefreshMysteryShop(Bot.mysteryShopState.tab) end,
    })
    if refreshApiBtn then
        refreshApiBtn:setTitleColor(cc.c3b(255, 225, 115))
        bg:addChild(refreshApiBtn, 2)
    end

    local newRefreshBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Làm mới+",
        fontSize = 16,
        needOutLine = true,
        scale = 0.70,
        position = cc.p(W * 0.86, H - 122),
        clickAction = function()
            if type(Bot.createRefreshMysteryShop) == "function" then
                Bot.createRefreshMysteryShop(Bot.mysteryShopState.tab, nil)
            else
                Bot.forceRefreshMysteryShop(Bot.mysteryShopState.tab)
            end
        end,
    })
    if newRefreshBtn then
        newRefreshBtn:setTitleColor(cc.c3b(120, 255, 120))
        bg:addChild(newRefreshBtn, 2)
    end

    Bot.mysteryStatusLabel = ui.newLabel({
        text = Bot.mysteryShopState.status,
        font = "Arial",
        size = 16,
        color = cc.c3b(25, 25, 25),
        x = W * 0.5,
        y = H - 142,
        dimensions = cc.size(W - 50, 28),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if Bot.mysteryStatusLabel then bg:addChild(Bot.mysteryStatusLabel, 2) end

    local lv = ccui.ListView:create()
    lv:setDirection(ccui.ScrollViewDir.vertical)
    lv:setBounceEnabled(true)
    lv:setContentSize(cc.size(560, 435))
    lv:setPosition(30, 26)
    bg:addChild(lv, 2)
    Bot.mysteryListView = lv

    Bot.mysteryPanel = dim
    Bot.fetchMysteryShopData(initialTab or Bot.mysteryShopState.tab or "senior")
end

-- ============================================================
-- Chuyển Hóa Nhanh Tướng (Chừa lại tướng đã click chọn, loại trừ đội hình)
-- ============================================================
-- ============================================================
-- Chuyển Hóa Nhanh Tướng (Chừa lại tướng đã click chọn, loại trừ đội hình)
-- ============================================================
-- ============================================================
-- Chuyển Hóa Nhanh Tướng (Chừa lại tướng đã click chọn, loại trừ đội hình)
-- ============================================================
Bot.quickRefineBusy = false
Bot.quickRefineKeepIds = Bot.quickRefineKeepIds or {} -- [tostring(hero.Id)] = true
Bot.quickRefineQualityFilter = Bot.quickRefineQualityFilter or { mode = "all", value = nil }
Bot.quickRefineMaxStep = nil -- nil = mọi bậc; 0/1/2/3 = chỉ chuyển hóa tướng có Step <= giá trị này

local QUICK_REFINE_STEP_FILTERS = { nil, 0, 1, 2, 3 }

local function buildQuickRefineQualityPresets()
    pcall(function()
        require("Config.HeroModel")
        require("Config.QualityModel")
    end)

    local presets = {
        { mode = "all", value = nil, label = "Phẩm: Tất cả" },
        { mode = "color", value = 1, label = "Phẩm: Lục" },
        { mode = "color", value = 2, label = "Phẩm: Lam" },
        { mode = "color", value = 3, label = "Phẩm: Tím" },
        { mode = "color", value = 4, label = "Phẩm: Cam" },
        { mode = "color", value = 5, label = "Phẩm: Đỏ" },
        { mode = "quality_le", value = 15, label = "Phẩm: <= 15" },
        { mode = "quality_le", value = 18, label = "Phẩm: <= 18" },
    }

    -- Bổ sung thêm các giá trị quality thực tế từ HeroModel/QualityModel nếu có giá trị riêng biệt
    local seen = {}
    for _, p in ipairs(presets) do
        seen[p.mode .. ":" .. tostring(p.value)] = true
    end

    local extraQualities = {}
    if HeroModel and type(HeroModel.items) == "table" then
        for _, hm in pairs(HeroModel.items) do
            local q = tonumber(hm and hm.quality)
            if q and q > 0 and not extraQualities[q] then
                extraQualities[q] = true
            end
        end
    end

    local sortedQ = {}
    for q in pairs(extraQualities) do
        sortedQ[#sortedQ + 1] = q
    end
    table.sort(sortedQ)

    for _, q in ipairs(sortedQ) do
        local key = "quality_eq:" .. tostring(q)
        if not seen[key] then
            local qName = nil
            if QualityModel and type(QualityModel.items) == "table" and QualityModel.items[q] then
                qName = QualityModel.items[q].name
            end
            presets[#presets + 1] = {
                mode = "quality_eq",
                value = q,
                label = qName and ("Phẩm: " .. tostring(qName)) or string.format("Phẩm: %d", q),
            }
            seen[key] = true
        end
    end

    return presets
end

local function cycleQuickRefineQualityFilter()
    local presets = buildQuickRefineQualityPresets()
    local cur = Bot.quickRefineQualityFilter or { mode = "all", value = nil }
    local nextIdx = 1
    for i, p in ipairs(presets) do
        if p.mode == cur.mode and tostring(p.value) == tostring(cur.value) then
            nextIdx = (i % #presets) + 1
            break
        end
    end
    Bot.quickRefineQualityFilter = presets[nextIdx]
end

local function quickRefineQualityLabel()
    local f = Bot.quickRefineQualityFilter
    if not f or f.mode == "all" then
        return "Phẩm: Tất cả"
    end
    return tostring(f.label or "Phẩm: Tùy chọn")
end

local function matchQuickRefineQuality(hm, qFilter)
    if not qFilter or qFilter.mode == "all" then
        return true
    end
    local qVal = tonumber(hm and hm.quality) or 0
    local qm = (QualityModel and type(QualityModel.items) == "table") and QualityModel.items[qVal] or nil
    local cLv = tonumber(qm and (qm.colorLV or qm.colorLv or qm.ColorLV))

    if qFilter.mode == "color" then
        local targetColor = tonumber(qFilter.value) or 0
        if cLv ~= nil then
            return cLv == targetColor
        end
        return qVal == targetColor
    elseif qFilter.mode == "quality_le" then
        return qVal <= (tonumber(qFilter.value) or 0)
    elseif qFilter.mode == "quality_eq" then
        return qVal == (tonumber(qFilter.value) or 0)
    end
    return true
end

local function refineFormationHeroIdSet()
    local inTeam = {}
    pcall(function()
        if NetworkResData and type(NetworkResData.getFormationInfo) == "function" then
            local formation = NetworkResData:getFormationInfo(true)
            if type(formation) == "table" and type(formation.SlotInfos) == "table" then
                for _, slot in ipairs(formation.SlotInfos) do
                    if slot and slot.HeroId and slot.HeroId ~= 0 and slot.HeroId ~= "" then
                        inTeam[tostring(slot.HeroId)] = true
                    end
                end
            end
        end
    end)
    return inTeam
end

local function isHeroInFormationDirect(hero, formationSet)
    if not hero or hero.Id == nil then return true end
    local key = tostring(hero.Id)
    if formationSet and formationSet[key] then
        return true
    end
    local ok, res = pcall(function()
        if NetworkResData and type(NetworkResData.heroInFormation) == "function" then
            return NetworkResData:heroInFormation(hero.Id)
        end
        return false
    end)
    return ok and res == true
end

local function cycleQuickRefineStepFilter()
    local cur = Bot.quickRefineMaxStep
    local nextIdx = 1
    for i, v in ipairs(QUICK_REFINE_STEP_FILTERS) do
        if v == cur then
            nextIdx = (i % #QUICK_REFINE_STEP_FILTERS) + 1
            break
        end
    end
    Bot.quickRefineMaxStep = QUICK_REFINE_STEP_FILTERS[nextIdx]
end

local function quickRefineStepFilterLabel()
    if Bot.quickRefineMaxStep == nil then
        return "Bậc: Tất cả"
    end
    return string.format("Bậc: <= %d", tonumber(Bot.quickRefineMaxStep) or 0)
end

local function isHeroEligibleForQuickRefine(hero, qFilter, maxStep)
    if not hero or not hero.Id or not hero.HeroModelId then return false end
    local hm = HeroModel and HeroModel.items and HeroModel.items[hero.HeroModelId]
    if not hm then return false end
    if hm.outputResource == "" then return false end

    if maxStep ~= nil then
        local step = tonumber(hero.Step) or 0
        if step > (tonumber(maxStep) or 0) then
            return false
        end
    end

    if not matchQuickRefineQuality(hm, qFilter) then
        return false
    end
    return true
end

local function getQuickRefineCandidateHeroes(qFilter, maxStep)
    pcall(function()
        require("Config.HeroModel")
        require("Config.QualityModel")
        require("Config.GoodsModel")
    end)

    local allHeroes = {}
    pcall(function()
        if NetworkResData and type(NetworkResData.getHeroList) == "function" then
            allHeroes = NetworkResData:getHeroList(false) or {}
        end
    end)

    local formationSet = refineFormationHeroIdSet()
    local candidates = {}

    for _, h in ipairs(allHeroes) do
        if type(h) == "table" and h.Id ~= nil then
            if not isHeroInFormationDirect(h, formationSet)
                and isHeroEligibleForQuickRefine(h, qFilter, maxStep) then
                candidates[#candidates + 1] = h
            end
        end
    end

    table.sort(candidates, function(a, b)
        local hmA = HeroModel and HeroModel.items and HeroModel.items[a.HeroModelId]
        local hmB = HeroModel and HeroModel.items and HeroModel.items[b.HeroModelId]
        local qA = (hmA and tonumber(hmA.quality)) or 0
        local qB = (hmB and tonumber(hmB.quality)) or 0
        if qA ~= qB then return qA < qB end
        local sA = tonumber(a.Step) or 0
        local sB = tonumber(b.Step) or 0
        if sA ~= sB then return sA < sB end
        local mA = tonumber(a.HeroModelId) or 0
        local mB = tonumber(b.HeroModelId) or 0
        if mA ~= mB then return mA < mB end
        return tostring(a.Id) < tostring(b.Id)
    end)

    return candidates
end

local function formatRefineResourceName(resType, modelId)
    local rType = tonumber(resType) or 0
    local mId = tonumber(modelId) or 0
    local ok, name = pcall(function()
        if type(GetResourceName) == "function" then
            return GetResourceName(rType, mId)
        end
    end)
    if ok and type(name) == "string" and name ~= "" then
        return name
    end
    if ResourcetypeSub then
        if rType == tonumber(ResourcetypeSub.eHeroCoin) then return "Hồn Lực" end
        if rType == tonumber(ResourcetypeSub.eGold) then return "Vàng" end
        if rType == tonumber(ResourcetypeSub.eDiamond) then return "Kim Cương" end
    end
    if GoodsModel and GoodsModel.items and GoodsModel.items[mId] and GoodsModel.items[mId].name then
        return tostring(GoodsModel.items[mId].name)
    end
    return string.format("ID %d", mId > 0 and mId or rType)
end

local function parseHeroOutputResources(outputStr)
    local parsed = {}
    if type(outputStr) ~= "string" or outputStr == "" then
        return parsed
    end

    if type(AnalysisStrResList) == "function" then
        local ok, list = pcall(AnalysisStrResList, outputStr)
        if ok and type(list) == "table" and #list > 0 then
            for _, entry in ipairs(list) do
                if type(entry) == "table" then
                    local rType = tonumber(entry.resType or entry.ResourceTypeSub or entry.typeID)
                    local mId = tonumber(entry.modelId or entry.ModelId or entry.ID) or 0
                    local cnt = tonumber(entry.num or entry.count or entry.Num) or 0
                    if rType and cnt > 0 then
                        parsed[#parsed + 1] = { resType = rType, modelId = mId, count = cnt }
                    end
                end
            end
            if #parsed > 0 then return parsed end
        end
    end

    for token in string.gmatch(outputStr, "[^|;]+") do
        local a, b, c = token:match("^%s*(%-?%d+)%s*,%s*(%-?%d+)%s*,%s*(%-?%d+)%s*$")
        if a and b and c then
            local rType, mId, cnt = tonumber(a), tonumber(b), tonumber(c)
            if rType and cnt and cnt > 0 then
                parsed[#parsed + 1] = { resType = rType, modelId = mId or 0, count = cnt }
            end
        end
    end

    return parsed
end

local function calculateExpectedRefineRewards(heroesToRefine)
    local totals = {}
    local order = {}

    for _, hero in ipairs(heroesToRefine or {}) do
        local hm = HeroModel and HeroModel.items and HeroModel.items[hero.HeroModelId]
        local items = parseHeroOutputResources(hm and hm.outputResource)
        for _, it in ipairs(items) do
            local key = tostring(it.resType) .. ":" .. tostring(it.modelId)
            if not totals[key] then
                totals[key] = {
                    resType = it.resType,
                    modelId = it.modelId,
                    name = formatRefineResourceName(it.resType, it.modelId),
                    count = 0,
                }
                order[#order + 1] = key
            end
            totals[key].count = totals[key].count + it.count
        end
    end

    local result = {}
    for _, key in ipairs(order) do
        result[#result + 1] = totals[key]
    end
    return result
end

local function formatExpectedRewardsText(rewards)
    if not rewards or #rewards == 0 then
        return "Nhận dự kiến: —"
    end
    local parts = {}
    for _, r in ipairs(rewards) do
        parts[#parts + 1] = string.format("%s +%d", tostring(r.name), math.floor(tonumber(r.count) or 0))
    end
    return "Nhận dự kiến: " .. table.concat(parts, ", ")
end

local function createResourceRewardIconNode(reward)
    local rType = tonumber(reward and reward.resType) or 0
    local mId = tonumber(reward and reward.modelId) or 0
    local cnt = math.floor(tonumber(reward and reward.count) or 0)

    local box = ccui.Layout:create()
    box:setContentSize(cc.size(86, 42))

    local iconNode = nil
    pcall(function()
        if type(createCardNode) == "function" and CardShowAttr then
            iconNode = createCardNode({
                resourceTypeSub = rType,
                modelId = mId,
                cardShowAttrs = { CardShowAttr.eBorder },
                isTouch = false,
            })
        end
    end)

    if not iconNode then
        pcall(function()
            local iconPath = nil
            if type(GetResourceIcon) == "function" then
                iconPath = GetResourceIcon(rType, mId)
            elseif GoodsModel and GoodsModel.items and GoodsModel.items[mId] and GoodsModel.items[mId].icon then
                iconPath = GoodsModel.items[mId].icon
            end
            if iconPath and iconPath ~= "" then
                iconNode = cc.Sprite:create(iconPath)
            end
        end)
    end

    if iconNode then
        pcall(function()
            local sz = iconNode:getContentSize()
            if sz and sz.width > 0 and sz.height > 0 then
                local sc = math.min(34 / sz.width, 34 / sz.height)
                iconNode:setScale(sc)
            else
                iconNode:setScale(0.38)
            end
            iconNode:setPosition(20, 21)
        end)
        box:addChild(iconNode, 2)
    else
        local badge = ccui.Layout:create()
        badge:setContentSize(cc.size(32, 32))
        badge:setPosition(4, 5)
        pcall(function()
            badge:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
            badge:setBackGroundColor(cc.c3b(45, 70, 105))
            badge:setBackGroundColorOpacity(235)
        end)
        local shortLbl = ui.newLabel({
            text = string.sub(tostring(reward and reward.name or "RES"), 1, 3),
            font = "Arial",
            size = 11,
            color = cc.c3b(255, 255, 255),
            x = 16,
            y = 16,
        })
        if shortLbl then badge:addChild(shortLbl, 1) end
        box:addChild(badge, 2)
    end

    local numLbl = ui.newLabel({
        text = "+" .. tostring(cnt),
        font = "Arial",
        size = 13,
        color = cc.c3b(145, 255, 165),
        x = 41,
        y = 21,
        dimensions = cc.size(44, 34),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    if numLbl then
        numLbl:setAnchorPoint(0, 0.5)
        box:addChild(numLbl, 3)
    end

    return box
end

local function rebuildRewardIconStrip(rewards)
    if not Bot.quickRefineRewardStrip or tolua.isnull(Bot.quickRefineRewardStrip) then return end
    pcall(function() Bot.quickRefineRewardStrip:removeAllChildren() end)

    if not rewards or #rewards == 0 then
        local emptyLbl = ui.newLabel({
            text = "Chưa có tài nguyên dự kiến",
            font = "Arial",
            size = 13,
            color = cc.c3b(185, 195, 210),
            x = 8,
            y = 22,
        })
        if emptyLbl then
            emptyLbl:setAnchorPoint(0, 0.5)
            Bot.quickRefineRewardStrip:addChild(emptyLbl, 1)
        end
        return
    end

    local curX = 6
    local gap = 6
    for _, r in ipairs(rewards) do
        local item = createResourceRewardIconNode(r)
        if item then
            item:setPosition(curX, 2)
            Bot.quickRefineRewardStrip:addChild(item, 1)
            curX = curX + 86 + gap
        end
    end

    pcall(function()
        local innerW = math.max(540, curX + 10)
        Bot.quickRefineRewardStrip:setInnerContainerSize(cc.size(innerW, 46))
    end)
end

local function createHeroIconForRefine(hero)
    local modelId = tonumber(hero and hero.HeroModelId) or 0
    local card = nil
    pcall(function()
        if type(createCardNode) == "function" and CardShowAttr and ResourcetypeSub then
            card = createCardNode({
                resourceTypeSub = ResourcetypeSub.eHero,
                modelId = modelId,
                cardShowAttrs = {
                    CardShowAttr.eBorder,
                    CardShowAttr.eHeroRace,
                    CardShowAttr.eLevel,
                },
                isTouch = false,
                instanceData = hero,
            })
        end
    end)
    if card then
        card:setScale(0.58)
        return card
    end

    local holder = ccui.Layout:create()
    holder:setContentSize(cc.size(54, 54))
    pcall(function()
        holder:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        holder:setBackGroundColor(cc.c3b(35, 48, 72))
        holder:setBackGroundColorOpacity(235)
    end)
    local hm = HeroModel and HeroModel.items and HeroModel.items[modelId]
    local lbl = ui.newLabel({
        text = tostring((hm and hm.name) or modelId),
        font = "Arial",
        size = 12,
        color = cc.c3b(255, 255, 255),
        x = 27,
        y = 27,
        dimensions = cc.size(50, 48),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if lbl then holder:addChild(lbl, 1) end
    return holder
end

function Bot.closeQuickRefinePanel()
    if Bot.quickRefinePanel and not tolua.isnull(Bot.quickRefinePanel) then
        pcall(function() Bot.quickRefinePanel:removeFromParent() end)
    end
    Bot.quickRefinePanel = nil
    Bot.quickRefineListView = nil
    Bot.quickRefineSummaryLabel = nil
    Bot.quickRefineRewardStrip = nil
    Bot.quickRefineFilterBtn = nil
    Bot.quickRefineStepBtn = nil
    Bot.quickRefineRunBtn = nil
end

function Bot.refreshQuickRefineUi()
    if not Bot.quickRefinePanel or tolua.isnull(Bot.quickRefinePanel) then return end

    local candidates = getQuickRefineCandidateHeroes(Bot.quickRefineQualityFilter, Bot.quickRefineMaxStep)
    local keptCount = 0
    local heroesToRefine = {}

    for _, h in ipairs(candidates) do
        if Bot.quickRefineKeepIds[tostring(h.Id)] then
            keptCount = keptCount + 1
        else
            heroesToRefine[#heroesToRefine + 1] = h
        end
    end

    local toRefineCount = #heroesToRefine
    local expectedRewards = calculateExpectedRefineRewards(heroesToRefine)

    if Bot.quickRefineSummaryLabel and not tolua.isnull(Bot.quickRefineSummaryLabel) then
        pcall(function()
            Bot.quickRefineSummaryLabel:setString(string.format(
                "Phù hợp: %d  |  Chừa lại: %d  |  Chuyển hóa: %d",
                #candidates, keptCount, toRefineCount))
        end)
    end

    rebuildRewardIconStrip(expectedRewards)

    if Bot.quickRefineFilterBtn and not tolua.isnull(Bot.quickRefineFilterBtn) then
        Bot.quickRefineFilterBtn:setTitleText(quickRefineQualityLabel())
        Bot.quickRefineFilterBtn:setTitleColor(
            (Bot.quickRefineQualityFilter and Bot.quickRefineQualityFilter.mode ~= "all")
                and cc.c3b(255, 225, 115) or cc.c3b(240, 245, 255))
    end

    if Bot.quickRefineStepBtn and not tolua.isnull(Bot.quickRefineStepBtn) then
        Bot.quickRefineStepBtn:setTitleText(quickRefineStepFilterLabel())
        Bot.quickRefineStepBtn:setTitleColor(
            Bot.quickRefineMaxStep ~= nil and cc.c3b(255, 225, 115) or cc.c3b(240, 245, 255))
    end

    if Bot.quickRefineRunBtn and not tolua.isnull(Bot.quickRefineRunBtn) then
        if Bot.quickRefineBusy then
            Bot.quickRefineRunBtn:setTitleText("Đang xử lý...")
            Bot.quickRefineRunBtn:setTitleColor(cc.c3b(255, 225, 115))
        else
            Bot.quickRefineRunBtn:setTitleText(string.format("Chuyển hóa (%d)", toRefineCount))
            Bot.quickRefineRunBtn:setTitleColor(
                toRefineCount > 0 and cc.c3b(120, 255, 120) or cc.c3b(180, 180, 180))
        end
    end

    if not Bot.quickRefineListView or tolua.isnull(Bot.quickRefineListView) then return end
    pcall(function() Bot.quickRefineListView:removeAllChildren() end)

    local listW = 540
    local rowH = 72

    for _, hero in ipairs(candidates) do
        local hKey = tostring(hero.Id)
        local isKept = Bot.quickRefineKeepIds[hKey] == true
        local hm = HeroModel and HeroModel.items and HeroModel.items[hero.HeroModelId]
        local hName = (hm and hm.name) or ("Tướng #" .. tostring(hero.HeroModelId))
        local lv = tonumber(hero.Lv) or 1
        local step = tonumber(hero.Step) or 0
        local qVal = tonumber(hm and hm.quality) or 0

        local row = ccui.Layout:create()
        row:setContentSize(cc.size(listW, rowH))

        local cardBg = ccui.Layout:create()
        cardBg:setAnchorPoint(0, 0)
        cardBg:setContentSize(cc.size(listW, rowH - 6))
        cardBg:setPosition(0, 3)
        cardBg:setTouchEnabled(true)
        pcall(function()
            cardBg:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
            if isKept then
                cardBg:setBackGroundColor(cc.c3b(72, 48, 16))
            else
                cardBg:setBackGroundColor(cc.c3b(20, 32, 52))
            end
            cardBg:setBackGroundColorOpacity(235)
        end)

        local function toggleKeep()
            if Bot.quickRefineBusy then return end
            if Bot.quickRefineKeepIds[hKey] then
                Bot.quickRefineKeepIds[hKey] = nil
            else
                Bot.quickRefineKeepIds[hKey] = true
            end
            Bot.refreshQuickRefineUi()
        end

        pcall(function()
            cardBg:addClickEventListener(function() toggleKeep() end)
        end)
        row:addChild(cardBg, 1)

        local iconNode = createHeroIconForRefine(hero)
        if iconNode then
            iconNode:setPosition(40, (rowH - 6) * 0.5)
            cardBg:addChild(iconNode, 2)
        end

        local nameLbl = ui.newLabel({
            text = string.format("%s  (Lv.%d | Bậc %d | Phẩm %d)", hName, lv, step, qVal),
            font = "Arial",
            size = 15,
            color = isKept and cc.c3b(255, 220, 120) or cc.c3b(245, 250, 255),
            x = 82,
            y = 43,
            dimensions = cc.size(315, 22),
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        if nameLbl then
            nameLbl:setAnchorPoint(0, 0.5)
            cardBg:addChild(nameLbl, 2)
        end

        local stateLbl = ui.newLabel({
            text = isKept and "ĐÃ CHỪA LẠI (Bấm để bỏ chừa)" or "SẼ CHUYỂN HÓA (Bấm để chừa lại)",
            font = "Arial",
            size = 14,
            color = isKept and cc.c3b(255, 195, 95) or cc.c3b(135, 235, 165),
            x = 82,
            y = 19,
            dimensions = cc.size(320, 20),
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        if stateLbl then
            stateLbl:setAnchorPoint(0, 0.5)
            cardBg:addChild(stateLbl, 2)
        end

        local tagBtn = ui.newButton({
            normalImage = "c_7.png",
            text = isKept and "Giữ lại" or "Chừa",
            fontSize = 16,
            needOutLine = true,
            scale = 0.72,
            position = cc.p(listW - 58, (rowH - 6) * 0.5),
            clickAction = function() toggleKeep() end,
        })
        if tagBtn then
            tagBtn:setTitleColor(isKept and cc.c3b(255, 215, 100) or cc.c3b(255, 145, 145))
            cardBg:addChild(tagBtn, 3)
        end

        pcall(function() Bot.quickRefineListView:pushBackCustomItem(row) end)
    end
end

function Bot.runQuickHeroRefine()
    if Bot.quickRefineBusy then return end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        Bot.log("Chuyển hóa nhanh: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local candidates = getQuickRefineCandidateHeroes(Bot.quickRefineQualityFilter, Bot.quickRefineMaxStep)
    local formationSet = refineFormationHeroIdSet()
    local idList = {}
    local refinedHeroes = {}

    for _, h in ipairs(candidates) do
        local hKey = tostring(h.Id)
        if not isHeroInFormationDirect(h, formationSet) and not Bot.quickRefineKeepIds[hKey] then
            idList[#idList + 1] = h.Id
            refinedHeroes[#refinedHeroes + 1] = h
        end
    end

    if #idList == 0 then
        Bot.log("Chuyển hóa nhanh: không có tướng nào đủ điều kiện để chuyển hóa")
        if ui and ui.showFlashView then
            ui.showFlashView({ text = "Không có tướng nào cần chuyển hóa" })
        end
        return
    end

    local expectedRewards = calculateExpectedRefineRewards(refinedHeroes)
    Bot.quickRefineBusy = true
    Bot.refreshQuickRefineUi()
    Bot.log("Chuyển hóa nhanh: bắt đầu chuyển hóa %d tướng (%s)",
        #idList, formatExpectedRewardsText(expectedRewards))

    local batchSize = 20
    local totalSuccess = 0
    local cursor = 1

    local function sendNextBatch()
        if cursor > #idList then
            Bot.quickRefineBusy = false
            Bot.log("Chuyển hóa nhanh hoàn tất: đã chuyển hóa %d tướng", totalSuccess)
            Bot.refreshQuickRefineUi()
            local scene = runningScene()
            if scene and totalSuccess > 0 then
                pcall(function()
                    local msg = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        title = "Chuyển Hóa Nhanh Hoàn Tất",
                        content = string.format("Đã chuyển hóa %d tướng.\nCác tướng trong đội hình và tướng bạn chọn đã được giữ nguyên.", totalSuccess),
                        middleBtnTitle = "Đóng",
                    })
                    scene:addChild(msg, 1000)
                end)
            end
            return
        end

        local batch = {}
        local countInBatch = 0
        while cursor <= #idList and countInBatch < batchSize do
            batch[#batch + 1] = idList[cursor]
            cursor = cursor + 1
            countInBatch = countInBatch + 1
        end

        local ok, err = pcall(HttpRequest, "Hero", "HeroRefine", { batch }, function(res)
            if res and res.Status == 0 then
                totalSuccess = totalSuccess + #batch
                pcall(function()
                    if type(ShowRewardGoods) == "function" and res.Value and res.Value.BaseGetGameResourceList then
                        ShowRewardGoods(res.Value.BaseGetGameResourceList)
                    end
                end)
                Bot.delay(0.2, sendNextBatch)
            else
                Bot.quickRefineBusy = false
                Bot.log("Chuyển hóa nhanh lỗi lô (Status=%s), đã chuyển hóa %d tướng",
                    tostring(res and res.Status), totalSuccess)
                Bot.refreshQuickRefineUi()
            end
        end)

        if not ok then
            Bot.quickRefineBusy = false
            Bot.log("Chuyển hóa nhanh lỗi gửi yêu cầu: %s", tostring(err))
            Bot.refreshQuickRefineUi()
        end
    end

    sendNextBatch()
end

function Bot.openQuickHeroRefinePanel()
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    Bot.closeQuickRefinePanel()

    local W, H = 600, 665
    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 175))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(cc.Director:getInstance():getWinSize()) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 235)

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition((display.width - W) * 0.5, (display.height - H) * 0.5)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local title = ui.newLabel({
        text = "CHUYỂN HÓA NHANH TƯỚNG",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 26,
        color = ColorList and ColorList.ccGold or cc.c3b(255, 220, 120),
        needOutLine = true,
        x = W * 0.5,
        y = H - 34,
    })
    if title then bg:addChild(title, 2) end

    local close = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(W - 36, H - 34),
        scale = 0.8,
        clickAction = function() pcall(Bot.closeQuickRefinePanel) end,
    })
    if close then bg:addChild(close, 3) end

    Bot.quickRefineSummaryLabel = ui.newLabel({
        text = "",
        font = "Arial",
        size = 15,
        color = cc.c3b(255, 235, 150),
        x = W * 0.5,
        y = H - 66,
        dimensions = cc.size(W - 50, 22),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if Bot.quickRefineSummaryLabel then bg:addChild(Bot.quickRefineSummaryLabel, 2) end

    local rewardStrip = ccui.ScrollView:create()
    rewardStrip:setDirection(ccui.ScrollViewDir.horizontal)
    rewardStrip:setBounceEnabled(true)
    rewardStrip:setScrollBarEnabled(false)
    rewardStrip:setContentSize(cc.size(540, 46))
    rewardStrip:setInnerContainerSize(cc.size(540, 46))
    rewardStrip:setPosition(30, H - 116)
    pcall(function()
        rewardStrip:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        rewardStrip:setBackGroundColor(cc.c3b(16, 26, 44))
        rewardStrip:setBackGroundColorOpacity(210)
    end)
    bg:addChild(rewardStrip, 2)
    Bot.quickRefineRewardStrip = rewardStrip

    local rowBtnY = H - 146
    Bot.quickRefineFilterBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Phẩm",
        fontSize = 14,
        needOutLine = true,
        scale = 0.65,
        position = cc.p(W * 0.16, rowBtnY),
        clickAction = function()
            if Bot.quickRefineBusy then return end
            cycleQuickRefineQualityFilter()
            Bot.refreshQuickRefineUi()
        end,
    })
    if Bot.quickRefineFilterBtn then bg:addChild(Bot.quickRefineFilterBtn, 2) end

    Bot.quickRefineStepBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Bậc",
        fontSize = 14,
        needOutLine = true,
        scale = 0.65,
        position = cc.p(W * 0.39, rowBtnY),
        clickAction = function()
            if Bot.quickRefineBusy then return end
            cycleQuickRefineStepFilter()
            Bot.refreshQuickRefineUi()
        end,
    })
    if Bot.quickRefineStepBtn then bg:addChild(Bot.quickRefineStepBtn, 2) end

    local clearKeepBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Bỏ chừa",
        fontSize = 14,
        needOutLine = true,
        scale = 0.65,
        position = cc.p(W * 0.62, rowBtnY),
        clickAction = function()
            if Bot.quickRefineBusy then return end
            Bot.quickRefineKeepIds = {}
            Bot.refreshQuickRefineUi()
        end,
    })
    if clearKeepBtn then bg:addChild(clearKeepBtn, 2) end

    Bot.quickRefineRunBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Chuyển hóa",
        fontSize = 14,
        needOutLine = true,
        scale = 0.65,
        position = cc.p(W * 0.85, rowBtnY),
        clickAction = function() Bot.runQuickHeroRefine() end,
    })
    if Bot.quickRefineRunBtn then bg:addChild(Bot.quickRefineRunBtn, 2) end

    local lv = ccui.ListView:create()
    lv:setDirection(ccui.ScrollViewDir.vertical)
    lv:setBounceEnabled(true)
    lv:setContentSize(cc.size(540, 440))
    lv:setPosition(30, 24)
    bg:addChild(lv, 2)
    Bot.quickRefineListView = lv

    Bot.quickRefinePanel = dim
    Bot.refreshQuickRefineUi()
end


-- ============================================================
-- Auto Daily (claim credits + boxes, optional complete-all)
-- ============================================================
function Bot.finishDaily(okMsg)
    Bot.dailyBusy = false
    Bot.lastDaily = Bot.now()
    Bot.log(okMsg or "Nhiệm vụ ngày: xong")
    if Bot._freeExpRewardSweepPending then
        Bot._freeExpRewardSweepPending = false
        Bot.delay(0.15, function()
            Bot.runRewardSweep("EXP miễn thể lực")
        end)
    end
end

function Bot.runDaily(reason, claimOnly)
    if Bot.dailyBusy then return end
    if Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot.log("Đang quét ải, nhiệm vụ ngày sẽ chạy sau")
        return
    end
    if Bot.rewardBusy then
        Bot._forceComplete = false
        Bot.log("Đang quét quà, nhiệm vụ ngày sẽ chạy sau")
        return
    end
    if type(HttpRequest) ~= "function" then
        Bot.log("HttpRequest chưa sẵn sàng")
        return
    end
    if not Bot.playerInfo() then
        Bot.log("Chưa đăng nhập, bỏ qua nhiệm vụ ngày")
        return
    end
    if Bot.inGuide() then
        Bot.log("Đang trong hướng dẫn, bỏ qua")
        return
    end

    local doComplete = false
    if claimOnly then
        Bot._forceComplete = false
    else
        doComplete = Bot._forceComplete == true
        Bot._forceComplete = false
        doComplete = doComplete or Bot.config.completeAll == true
    end

    Bot.dailyBusy = true
    Bot.log("Nhiệm vụ ngày: bắt đầu (%s)", tostring(reason or "auto"))

    HttpRequest("DailyTaskInfo", "GetDaliyTaskInfo", nil, function(res)
        if not (res and res.Status == 0 and res.Value) then
            Bot.finishDaily("Nhiệm vụ ngày: tải thất bại (Status=" .. tostring(res and res.Status) .. ")")
            return
        end
        local value = res.Value
        local tasks = value.TasksInfo or {}
        local rewards = value.RewardInfo or {}

        local credits, boxes = {}, {}
        local canComplete = false
        for _, t in ipairs(tasks) do
            if t.CanDrawCredit == true then
                table.insert(credits, t.Id)
            elseif t.Status == 0 then
                canComplete = true
            end
        end
        for _, r in ipairs(rewards) do
            if r.Status == 1 and r.NeedCredit then
                table.insert(boxes, r.NeedCredit)
            end
        end
        Bot.log("NV: %d credit, %d box, complete=%s", #credits, #boxes, tostring(canComplete))

        local function claimBoxes(done)
            local i = 1
            local function step()
                local id = boxes[i]; i = i + 1
                if not id then if done then done() end; return end
                HttpRequest("DailyTaskInfo", "DrawReward", { id }, function(r)
                    Bot.log("Box %s -> %s", tostring(id), tostring(r and r.Status))
                    step()
                end)
            end
            step()
        end

        local function claimCredits()
            local i = 1
            local function step()
                local id = credits[i]; i = i + 1
                if not id then
                    claimBoxes(function() Bot.finishDaily() end)
                    return
                end
                HttpRequest("DailyTaskInfo", "GetCredit", { id }, function(r)
                    Bot.log("Credit %s -> %s", tostring(id), tostring(r and r.Status))
                    step()
                end)
            end
            step()
        end

        if doComplete and canComplete then
            if type(HttpRequest) ~= "function" then Bot.finishDaily(); return end
            HttpRequest("DailyTaskInfo", "OneKeyAllDone", nil, function(r)
                Bot.log("OneKeyAllDone -> %s", tostring(r and r.Status))
                Bot.dailyBusy = false
                if r and r.Status == 0 then
                    Bot.delay(0.7, function() Bot.runDaily("claim-after-complete") end)
                else
                    Bot.finishDaily("Nhiệm vụ ngày: complete-all thất bại")
                end
            end)
        else
            claimCredits()
        end
    end)
end

function Bot.startCompleteAll()
    if Bot.dailyBusy or Bot.rewardBusy or Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot._forceComplete = false
        Bot.log("Đang chạy, thử lại sau")
        return
    end
    Bot._forceComplete = true
    Bot.runDaily("complete-all")
end

function Bot.runFreeExpClaims(reason)
    if Bot.dailyBusy or Bot.rewardBusy or Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot.log("Đang có tác vụ khác, thử quét EXP miễn thể lực sau")
        return
    end
    Bot._freeExpRewardSweepPending = true
    local ok, err = pcall(Bot.runDaily, reason or "EXP miễn thể lực", true)
    if not ok then
        Bot._freeExpRewardSweepPending = false
        Bot.dailyBusy = false
        Bot.log("Quét EXP miễn thể lực lỗi: %s", tostring(err))
        return
    end
    if not Bot.dailyBusy and Bot._freeExpRewardSweepPending then
        Bot._freeExpRewardSweepPending = false
        Bot.runRewardSweep("EXP miễn thể lực")
    end
end

-- ============================================================
-- Auto-claim free rewards
-- ============================================================
local function requestTask(module, method, args, label, handler, onDone)
    local settled = false
    local function finish()
        if settled then return end
        settled = true
        onDone()
    end
    local ok, err = pcall(HttpRequest, module, method, args, function(res)
        if settled then return end
        local callbackOk, callbackErr = pcall(handler, res, finish)
        if not callbackOk then
            Bot.log("%s: callback lỗi: %s", label, tostring(callbackErr))
            finish()
        end
    end)
    if not ok then
        Bot.log("%s: gửi yêu cầu lỗi: %s", label, tostring(err))
        finish()
    end
    Bot.delay(30, function()
        if not settled then
            Bot.log("%s: hết thời gian chờ", label)
            finish()
        end
    end)
end

local function claimItems(module, method, items, makeArgs, label, done)
    local index = 1
    local function step()
        local item = items[index]
        index = index + 1
        if item == nil then
            done()
            return
        end
        local settled = false
        local function nextStep()
            if settled then return end
            settled = true
            Bot.delay(0.15, step)
        end
        Bot.delay(30, function()
            if not settled then
                Bot.log("%s %s: hết thời gian chờ", label, tostring(item))
                nextStep()
            end
        end)
        local ok, err = pcall(HttpRequest, module, method, makeArgs(item), function(res)
            if settled then return end
            if res and res.Status == 0 then
                Bot.log("%s %s: nhận thành công", label, tostring(item))
            else
                Bot.log("%s %s: thất bại (Status=%s)", label, tostring(item), tostring(res and res.Status))
            end
            nextStep()
        end)
        if not ok then
            Bot.log("%s %s: gửi yêu cầu lỗi: %s", label, tostring(item), tostring(err))
            nextStep()
        end
    end
    step()
end

local function listClaimTask(label, infoModule, infoMethod, infoArgs, getItems,
    claimModule, claimMethod, makeArgs)
    return function(next)
        requestTask(infoModule, infoMethod, infoArgs, label, function(res, finish)
            if not (res and res.Status == 0 and type(res.Value) == "table") then
                Bot.log("%s: tải thất bại (Status=%s)", label, tostring(res and res.Status))
                finish()
                return
            end
            local items = getItems(res.Value) or {}
            claimItems(claimModule, claimMethod, items, makeArgs, label, finish)
        end, next)
    end
end

local function claimSuccessTargetRewards(done)
    requestTask("SuccessTargetInfo", "GetInfo", {}, "Mốc thành tựu", function(res, finish)
        local info = res and res.Status == 0 and res.Value
        if type(info) ~= "table" or type(info.TargetList) ~= "table" then
            Bot.log("Mốc thành tựu: tải thất bại (Status=%s)", tostring(res and res.Status))
            finish()
            return
        end
        if info.IfDraw ~= 0 and info.IfDraw ~= 1 then
            Bot.log("Mốc thành tựu: trạng thái không hợp lệ")
            finish()
            return
        end

        local okConfig, configErr = pcall(function()
            require("Config.SuccessTargetModel")
            require("Config.SuccessTargetRewardRelation")
        end)
        if not okConfig or not SuccessTargetModel or not SuccessTargetRewardRelation then
            Bot.log("Mốc thành tựu: không tải được cấu hình (%s)", tostring(configErr))
            finish()
            return
        end

        local targetStates = {}
        for _, state in pairs(info.TargetList) do
            if type(state) == "table" and state.TargetId ~= nil then
                targetStates[state.TargetId] = state
            end
        end

        local claimList, seen = {}, {}
        for _, groups in pairs(SuccessTargetRewardRelation.items or {}) do
            for _, rows in pairs(groups) do
                for _, reward in pairs(rows) do
                    local targetId = reward.targetID
                    local sequence = tonumber(reward.sequence)
                    local state = targetStates[targetId]
                    local model = SuccessTargetModel.items[targetId]
                    local sequenceInfo = state and state.SequenceInfo
                    local reached = state and tonumber(state.ReachedNum) or 0
                    local hasSequenceInfo = type(sequenceInfo) == "table"
                        and sequenceInfo[tostring(sequence)] ~= nil
                    if hasSequenceInfo then
                        reached = tonumber(sequenceInfo[tostring(sequence)]) or 0
                    end

                    local drawn = state and state.DrawNums
                    if type(drawn) == "string" then
                        local parsed = {}
                        for value in string.gmatch(drawn, "[^,]+") do
                            parsed[tonumber(value)] = true
                        end
                        drawn = parsed
                    end
                    local alreadyDrawn = type(drawn) == "table" and drawn[sequence] ~= nil
                    local available = state and sequence and not alreadyDrawn
                    if available and info.IfDraw == 0 then
                        available = tonumber(reward.appearDay) ~= nil
                            and tonumber(reward.appearDay) <= (tonumber(info.Day) or 0)
                    end
                    if available then
                        if hasSequenceInfo then
                            local need = model and model.modelID == 4918 and 4
                                or tonumber(reward.completeCondition1)
                            available = need ~= nil and reached >= need
                        else
                            available = (tonumber(state.Sequence) or 0) >= sequence
                        end
                    end
                    local key = tostring(targetId) .. ":" .. tostring(sequence)
                    if available and not seen[key] then
                        seen[key] = true
                        claimList[#claimList + 1] = { targetId, sequence }
                    end
                end
            end
        end

        local function claimDayRewards()
            local days = {}
            if info.IfDraw == 0 then
                for _, entry in pairs(info.DrawDay or {}) do
                    if type(entry) == "table" and tonumber(entry.Day) then
                        days[#days + 1] = tonumber(entry.Day)
                    end
                end
            end
            claimItems("SuccessTargetInfo", "DrawTotalReward", days,
                function(day) return { day } end, "Thưởng mốc ngày", finish)
        end

        claimItems("SuccessTargetInfo", "DrawReward", claimList,
            function(item) return { item[1], item[2] } end,
            "Thưởng thành tựu", claimDayRewards)
    end, done)
end

local function claimDinnerReward(done)
    requestTask("PlayerVIT", "GetInfo", nil, "Thể lực miễn phí", function(res, finish)
        if not (res and res.Status == 0 and type(res.Value) == "table") then
            Bot.log("Thể lực miễn phí: tải trạng thái thất bại (Status=%s)", tostring(res and res.Status))
            finish()
            return
        end
        if res.Value.CanDraw ~= true then
            finish()
            return
        end
        requestTask("PlayerVIT", "ReceiveVIT", nil, "Thể lực miễn phí", function(drawRes, drawDone)
            if not (drawRes and drawRes.Status == 0) then
                Bot.log("Thể lực miễn phí: nhận thất bại (Status=%s)", tostring(drawRes and drawRes.Status))
            else
                Bot.log("Thể lực miễn phí: nhận thành công")
            end
            drawDone()
        end, finish)
    end, done)
end

local function claimVipWelfare(done)
    requestTask("VipWelfare", "GetVipWelfare", nil, "Phúc lợi VIP", function(res, finish)
        local info = res and res.Status == 0 and res.Value
        if type(info) ~= "table" then
            Bot.log("Phúc lợi VIP: tải trạng thái thất bại (Status=%s)", tostring(res and res.Status))
            finish()
            return
        end
        if info.CanDraw ~= true then
            finish()
            return
        end
        requestTask("VipWelfare", "DrawVipWelfare", nil, "Phúc lợi VIP", function(drawRes, drawDone)
            if drawRes and drawRes.Status == 0 then
                Bot.log("Phúc lợi VIP: nhận thành công")
            else
                Bot.log("Phúc lợi VIP: nhận thất bại (Status=%s)", tostring(drawRes and drawRes.Status))
            end
            drawDone()
        end, finish)
    end, done)
end

local function claimGuildRewardMail(done)
    requestTask("GuildReward", "Rewars", {}, "Quà công hội", function(res, finish)
        if not (res and res.Status == 0 and type(res.Value) == "table") then
            Bot.log("Quà công hội: tải thất bại (Status=%s)", tostring(res and res.Status))
            finish()
            return
        end
        local ids = {}
        for _, item in pairs(res.Value) do
            if type(item) == "table" and item.Id ~= nil then
                ids[#ids + 1] = item.Id
            end
        end
        if #ids == 0 then
            finish()
            return
        end
        requestTask("GuildReward", "DrawGiftBags", { ids }, "Quà công hội", function(drawRes, drawDone)
            if drawRes and drawRes.Status == 0 then
                Bot.log("Quà công hội: nhận %d thư quà", #ids)
            else
                Bot.log("Quà công hội: nhận thất bại (Status=%s)", tostring(drawRes and drawRes.Status))
            end
            drawDone()
        end, finish)
    end, done)
end

local function claimGuildBuildRewards(done)
    local hasGuildCache = NetworkResData and type(NetworkResData.getGuildInfo) == "function"
    if not hasGuildCache then
        Bot.log("Mốc xây dựng công hội: dữ liệu công hội chưa sẵn sàng")
        done()
        return
    end
    local cacheOk, cachedGuild = pcall(function()
        return NetworkResData:getGuildInfo(true)
    end)
    if not cacheOk then
        Bot.log("Mốc xây dựng công hội: đọc dữ liệu lỗi: %s", tostring(cachedGuild))
        done()
        return
    end
    local cachedInfo = cachedGuild and cachedGuild.GuildInfo
    if not (type(cachedInfo) == "table" and tonumber(cachedInfo.Id)
        and tonumber(cachedInfo.Id) ~= 0) then
        done()
        return
    end

    local configOk, configErr = pcall(function()
        require("Config.GuildBuildRewardRelation")
    end)
    if not configOk or type(GuildBuildRewardRelation) ~= "table"
        or type(GuildBuildRewardRelation.items) ~= "table" then
        Bot.log("Mốc xây dựng công hội: tải cấu hình thất bại (%s)", tostring(configErr))
        done()
        return
    end

    requestTask("Guild", "GetGuildInfo", {}, "Mốc xây dựng công hội", function(res, finish)
        local value = res and res.Status == 0 and res.Value
        if type(value) ~= "table" or type(value.GuildInfo) ~= "table" then
            Bot.log("Mốc xây dựng công hội: tải thất bại (Status=%s)", tostring(res and res.Status))
            finish()
            return
        end

        local buildNum = tonumber(value.GuildInfo.BuildNum)
        local claimed = {}
        local playerGuildInfo = value.PlayerGuildInfo
        for _, score in pairs(type(playerGuildInfo) == "table"
            and type(playerGuildInfo.BuildReward) == "table" and playerGuildInfo.BuildReward or {}) do
            local claimedScore = tonumber(score)
            if claimedScore then claimed[claimedScore] = true end
        end
        local available = {}
        for key, reward in pairs(GuildBuildRewardRelation.items) do
            local score = tonumber(reward.buildNum or key)
            if buildNum and score and buildNum >= score and not claimed[score] then
                available[#available + 1] = score
            end
        end
        table.sort(available)
        claimItems("Guild", "BuildReward", available, function(score)
            return { score }
        end, "Mốc xây dựng công hội", finish)
    end, done)
end

function Bot.confirmSweep(title, content, onConfirm)
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then
        if onConfirm then pcall(onConfirm) end
        return
    end
    if Bot.confirmDim and not tolua.isnull(Bot.confirmDim) then
        pcall(function() Bot.confirmDim:removeFromParent() end)
    end

    local W, H = 500, 300
    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 170))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(cc.Director:getInstance():getWinSize()) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 250)
    Bot.confirmDim = dim

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition((display.width - W) / 2, (display.height - H) / 2)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local titleLabel = ui.newLabel({
        text = title,
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 28,
        color = ColorList and ColorList.ccGold or cc.c3b(0, 0, 0),
        needOutLine = true,
        x = W / 2,
        y = H - 42,
    })
    if titleLabel then bg:addChild(titleLabel, 2) end

    local contentLabel = ui.newLabel({
        text = content,
        font = "Arial",
        size = 19,
        color = cc.c3b(0, 0, 0),
        x = W / 2,
        y = H * 0.54,
        dimensions = cc.size(W - 60, 0),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if contentLabel then bg:addChild(contentLabel, 2) end

    local function closeConfirm()
        if Bot.confirmDim and not tolua.isnull(Bot.confirmDim) then
            pcall(function() Bot.confirmDim:removeFromParent() end)
        end
        Bot.confirmDim = nil
    end

    local okBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Xác nhận",
        fontSize = 22,
        needOutLine = true,
        position = cc.p(W * 0.3, 55),
        scale = 0.78,
        clickAction = function()
            closeConfirm()
            if onConfirm then pcall(onConfirm) end
        end,
    })
    if okBtn then
        okBtn:setTitleColor(cc.c3b(120, 255, 120))
        bg:addChild(okBtn, 2)
    end

    local cancelBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Hủy",
        fontSize = 22,
        needOutLine = true,
        position = cc.p(W * 0.7, 55),
        scale = 0.78,
        clickAction = function()
            closeConfirm()
        end,
    })
    if cancelBtn then
        cancelBtn:setTitleColor(cc.c3b(255, 150, 150))
        bg:addChild(cancelBtn, 2)
    end
end

function Bot.runRewardSweep(reason)
    if Bot.rewardBusy then return end
    if Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot.log("Đang quét ải, quét quà sẽ chạy sau")
        return
    end
    if Bot.dailyBusy then
        Bot.log("Đang chạy nhiệm vụ ngày, quét quà sẽ chạy sau")
        return
    end
    if type(HttpRequest) ~= "function" then
        Bot.log("Auto nhận quà: HttpRequest chưa sẵn sàng")
        return
    end
    if not Bot.playerInfo() or Bot.inGuide() then return end

    Bot.rewardBusy = true
    Bot.lastRewardSweep = Bot.now()
    Bot.log("Quét quà miễn phí: bắt đầu (%s)", tostring(reason or "auto"))

    local tasks = {
        function(next)
            requestTask("Reward", "Rewars", {}, "Trung tâm quà", function(res, finish)
                if not (res and res.Status == 0 and type(res.Value) == "table") then
                    Bot.log("Trung tâm quà: tải thất bại (Status=%s)", tostring(res and res.Status))
                    finish()
                    return
                end
                local ids = {}
                for _, item in pairs(res.Value) do
                    if type(item) == "table" and item.Id ~= nil then ids[#ids + 1] = item.Id end
                end
                if #ids == 0 then
                    finish()
                    return
                end
                requestTask("Reward", "DrawGiftBags", { ids }, "Trung tâm quà", function(drawRes, drawDone)
                    if drawRes and drawRes.Status == 0 then
                        Bot.log("Trung tâm quà: nhận %d thư quà", #ids)
                    else
                        Bot.log("Trung tâm quà: nhận thất bại (Status=%s)", tostring(drawRes and drawRes.Status))
                    end
                    drawDone()
                end, finish)
            end, next)
        end,
        function(next)
            requestTask("OnlineReward", "OnlineRewardInfo", {}, "Quà online", function(res, finish)
                local info = res and res.Status == 0 and res.Value
                    and res.Value.OnlineRewardInfo
                local now = NetworkResData:getCurrentTime()
                if type(info) == "table" and tonumber(info.CooledTime)
                    and tonumber(info.CooledTime) <= now then
                    requestTask("OnlineReward", "DrawOnlineReward", {}, "Quà online", function(drawRes, drawDone)
                        if not (drawRes and drawRes.Status == 0) then
                            Bot.log("Quà online: nhận thất bại (Status=%s)", tostring(drawRes and drawRes.Status))
                        else
                            Bot.log("Quà online: nhận thành công")
                        end
                        drawDone()
                    end, finish)
                else
                    finish()
                end
            end, next)
        end,
        listClaimTask("Điểm danh liên tục", "GiftLogin", "SignInfo", {},
            function(value)
                local ids = {}
                for _, item in pairs(value.GiftList or {}) do
                    if item.Status == 1 and item.Id ~= nil then ids[#ids + 1] = item.Id end
                end
                return ids
            end,
            "GiftLogin", "DrawGiftBox", function(id) return { id } end),
        listClaimTask("Mốc đăng nhập KC", "Swdiamonds", "GetSwdiamondInfo", {},
            function(value)
                local days = {}
                for _, item in pairs(value.SwDiamondInfo or {}) do
                    if item.Status == 1 and item.Days ~= nil then days[#days + 1] = item.Days end
                end
                return days
            end,
            "Swdiamonds", "GetSwdiamondReward", function(days) return { days } end),
        listClaimTask("Quà cấp độ", "GiftLv", "LvGiftBags", {},
            function(value) return value.Bags or {} end,
            "GiftLv", "DrawGiftBags", function(level) return { level } end),
        listClaimTask("Nhiệm vụ giới hạn", "TimedCriticalInfo", "Info", {},
            function(value)
                local ids = {}
                for _, task in pairs(value) do
                    if type(task) == "table" and task.IfDraw == false
                        and tonumber(task.DoneNum) and tonumber(task.CompleteComplete)
                        and task.DoneNum >= task.CompleteComplete and task.TaskType ~= nil then
                        ids[#ids + 1] = task.TaskType
                    end
                end
                return ids
            end,
            "TimedCriticalInfo", "Reward", function(id) return { id } end),
        listClaimTask("Điểm danh tháng", "MonthSignInfo", "GetInfo", {},
            function(value)
                local ids = {}
                for _, item in pairs(value) do
                    if type(item) == "table" and item.CanDraw == 1 and item.Id ~= nil then
                        ids[#ids + 1] = item.Id
                    end
                end
                return ids
            end,
            "MonthSignInfo", "DrawReward", function(id) return { id } end),
        claimDinnerReward,
        claimVipWelfare,
        claimGuildRewardMail,
        claimGuildBuildRewards,
        claimSuccessTargetRewards,
    }

    local index = 1
    local function step()
        local task = tasks[index]
        index = index + 1
        if not task then
            Bot.rewardBusy = false
            Bot.log("Quét quà miễn phí: hoàn tất")
            return
        end
        local ok, err = pcall(task, step)
        if not ok then
            Bot.log("Quét quà miễn phí: bước lỗi: %s", tostring(err))
            Bot.delay(0.15, step)
        end
    end
    step()
end

-- One-key arena batch consumes stamina for five attempts; keep it opt-in.
function Bot.runArenaBatch(reason)
    if Bot.arenaBusy or Bot.dailyBusy or Bot.rewardBusy or Bot.fragmentSweepBusy
        or Bot.normalSweepBusy or not Bot.config.autoArena then return end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then return end
    Bot.arenaBusy = true
    Bot.lastArena = Bot.now()

    local requiredSta = 0
    pcall(function()
        require("Config.StaConfig")
        requiredSta = (StaConfig.items[1].perUseNum or 0) * 5
    end)
    local player = Bot.playerInfo()
    if requiredSta <= 0 or not player or (tonumber(player.STA) or 0) < requiredSta then
        Bot.log("Auto Đấu Trường: thiếu thể lực hoặc chưa tải được cấu hình 5 lượt")
        Bot.arenaBusy = false
        return
    end

    Bot.log("Auto Đấu Trường: bắt đầu 5 lượt (%s)", tostring(reason or "auto"))
    Bot.arenaToken = (Bot.arenaToken or 0) + 1
    local token = Bot.arenaToken
    local function finishArena()
        if Bot.arenaToken == token then Bot.arenaBusy = false end
    end
    Bot.delay(45, function()
        if Bot.arenaBusy and Bot.arenaToken == token then
            Bot.log("Auto Đấu Trường: hết thời gian chờ phản hồi")
            finishArena()
        end
    end)
    local ok, err = pcall(HttpRequest, "PVP", "PVPFightForOneKey", {}, function(res)
        if Bot.arenaToken ~= token then return end
        if res and res.Status == 0 then
            Bot.log("Auto Đấu Trường: hoàn tất 5 lượt")
        else
            Bot.log("Auto Đấu Trường: thất bại (Status=%s)", tostring(res and res.Status))
        end
        finishArena()
    end)
    if not ok then
        Bot.log("Auto Đấu Trường: gửi yêu cầu lỗi: %s", tostring(err))
        finishArena()
    end
end

-- ============================================================
-- Auto Battle (adventure) -- kick the game's built-in auto-fight
-- ============================================================
function Bot.startAutoBattle()
    if Bot.battleBusy then
        Bot.log("Auto chiến đấu đang khởi động...")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot.log("Đang có tác vụ khác, tạm dừng vào ải")
        return
    end
    if type(HttpRequest) ~= "function" then
        Bot.log("HttpRequest chưa sẵn sàng")
        return
    end
    if not Bot.playerInfo() then
        Bot.log("Chưa đăng nhập")
        return
    end
    if Bot.inGuide() then
        Bot.log("Đang trong hướng dẫn, không auto chiến đấu")
        return
    end

    local okOpen, isOpen = pcall(function()
        if ModuleSub and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function" then
            return NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleAutomatic)
        end
        return true
    end)
    if okOpen and isOpen == false then
        Bot.log("Tính năng auto chiến đấu chưa mở khóa")
        return
    end

    if not VitConfig then
        local configOk, configErr = pcall(require, "Config.VitConfig")
        if not configOk then
            Bot.log("Không tải được cấu hình thể lực: %s", tostring(configErr))
            return
        end
    end
    local vitCost = tonumber(VitConfig and VitConfig.items
        and VitConfig.items[1] and VitConfig.items[1].perUseNum)
    local currentVit = tonumber(Bot.playerInfo().VIT)
    if not vitCost or vitCost <= 0 or not currentVit then
        Bot.log("Chưa đọc được mức thể lực cần cho ải thường")
        return
    end
    if currentVit < vitCost then
        Bot.log("Không đủ thể lực miễn phí để vào ải (cần %d, đang có %d)", vitCost, currentVit)
        return
    end

    Bot.battleBusy = true
    Bot.log("Đi ải thường nhận EXP (dùng thể lực hiện có, không mua lượt/KC)")
    local okNav = pcall(function()
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade", 0.2)
    end)
    if not okNav then
        Bot.log("Không mở được màn phiêu lưu")
        Bot.battleBusy = false
        return
    end
    Bot.delay(2.0, function() Bot._kickAutoBattle() end)
end

function Bot._kickAutoBattle()
    local ok, err = pcall(function()
        local AA = require("Adventure.AutoAdventure")
        local cache = require("Adventure.BattleDataCache")
        AA:setNightmare(false)

        local scene = runningScene()
        pcall(function()
            local probe = AA:init(false, nil, nil, scene, function() end)
            if probe and not tolua.isnull(probe) then
                pcall(function() probe:removeFromParent() end)
            end
        end)

        local tries = 0
        local function attempt()
            tries = tries + 1
            local chapters = cache:readChapterList()
            if not chapters or #chapters == 0 then
                if tries < 8 then
                    Bot.delay(1.0, attempt)
                else
                    Bot.log("Auto chiến đấu: không tải được chương")
                    Bot.battleBusy = false
                end
                return
            end

            AA.parent = scene
            cache:setFightInfo(nil)
            AA:requestAllNodeList(function()
                local info = AA:getNeedChallengeInfo()
                if not info then
                    Bot.log("Auto chiến đấu: không có màn phù hợp")
                    Bot.battleBusy = false
                    return
                end
                local nodeId = info.nodeInfo and info.nodeInfo.NodeModelId
                Bot.log("Auto chiến đấu: bắt đầu màn %s (%s sao)", tostring(nodeId), tostring(info.startCount))
                AA:startFight(info, runningScene() or scene)
                Bot.battleBusy = false
            end)
        end
        attempt()
    end)
    if not ok then
        Bot.log("Auto chiến đấu lỗi: %s", tostring(err))
        Bot.battleBusy = false
    end
end

-- ============================================================
-- Fragment sweep (tickets only; never resets attempts or buys resources)
-- ============================================================
local function finishFragmentSweep(state, reason)
    if Bot.fragmentSweepState ~= state then return end
    Bot.fragmentSweepState = nil
    Bot.fragmentSweepBusy = false
    state.active = false
    Bot.log("Quét mảnh: dừng - %s (đã quét %d lượt)",
        tostring(reason), tonumber(state.completedSweeps) or 0)
    pcall(Bot.refreshPanelButtons)
    if state.completedSweeps > 0
        and (reason == "hết thể lực" or reason == "hết vé liên chiến, không tiêu KC"
            or reason == "đã quét hết ải đủ điều kiện") then
        local scene = runningScene()
        if not scene then
            Bot.log("Quét mảnh: không thể hiện thông báo vì chưa có màn hình đang chạy")
            return
        end
        local ok, err = pcall(function()
            local message = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = "Quét mảnh hoàn tất",
                content = string.format("Đã quét %d lượt mảnh.\nLý do dừng: %s",
                    state.completedSweeps, reason),
                middleBtnTitle = "Đóng",
            })
            scene:addChild(message, 1000)
        end)
        if not ok then
            Bot.log("Quét mảnh: không thể hiện thông báo hoàn tất: %s", tostring(err))
        end
    end
end

local function waitForFragmentSweepRequest(state, requestId, label)
    state.pendingRequestId = requestId
    Bot.delay(45, function()
        if Bot.fragmentSweepState == state and state.active
            and state.pendingRequestId == requestId then
            finishFragmentSweep(state, "quá thời gian chờ " .. label)
        end
    end)
end

function Bot.stopFragmentSweep(reason)
    local state = Bot.fragmentSweepState
    if not state then return end
    finishFragmentSweep(state, reason or "người dùng yêu cầu")
end

local function buildFragmentSweepRoute(cache)
    local fragmentGoods = {}
    for _, goods in pairs(GoodsModel.items or {}) do
        if tonumber(goods.typeID) == tonumber(ResourcetypeSub.eHeroDebris)
            and (tonumber(goods.quality) or 0) >= 13 then
            fragmentGoods[tonumber(goods.ID)] = true
        end
    end

    local fragmentNodes = {}
    for _, relation in pairs(BattleNodeDropRelation.items or {}) do
        if tonumber(relation.typeID) == tonumber(ResourcetypeSub.eHeroDebris)
            and fragmentGoods[tonumber(relation.modelID)] then
            fragmentNodes[tonumber(relation.nodeModelID)] = true
        end
    end

    local route = {}
    local chapters = cache:readChapterList()
    for _, chapter in pairs(chapters or {}) do
        local chapterId = tonumber(chapter.ChapterModelId)
        local ok, _, nodes = pcall(function()
            return cache:readBattleNodes(chapterId)
        end)
        if ok and type(nodes) == "table" then
            for _, nodeData in pairs(nodes) do
                local nodeId = tonumber(nodeData.NodeModelId)
                local nodeModel = BattleNodeModel.items[nodeId]
                local clearedStars = tonumber(nodeData.StarCount) or 0
                local requiredStars = nodeModel and tonumber(nodeModel.starCount) or nil
                local maxAttempts = nodeModel and tonumber(nodeModel.fightNumMax) or nil
                local usedAttempts = tonumber(nodeData.FightCount) or 0
                if fragmentNodes[nodeId] and nodeModel
                    and clearedStars >= (requiredStars or math.huge)
                    and maxAttempts and usedAttempts < maxAttempts then
                    route[#route + 1] = {
                        chapterId = chapterId,
                        nodeId = nodeId,
                        level = clearedStars,
                        remainingAttempts = maxAttempts - usedAttempts,
                        nodeData = nodeData,
                    }
                end
            end
        end
    end
    table.sort(route, function(a, b)
        if a.chapterId == b.chapterId then return a.nodeId < b.nodeId end
        return a.chapterId < b.chapterId
    end)
    return route
end

local function readFragmentSweepResources()
    local vitItems = type(VitConfig) == "table" and VitConfig.items
    local battleItems = type(BattleConfig) == "table" and BattleConfig.items
    local vitCost = vitItems and vitItems[1] and tonumber(vitItems[1].perUseNum)
    local useResource = battleItems and battleItems[1] and battleItems[1].conFightUseResource
    local _, ticketId = string.match(tostring(useResource), "^(%d+),(%d+),(%d+)$")
    ticketId = tonumber(ticketId)
    if not vitCost or vitCost <= 0 or not ticketId then
        return nil, nil, nil, "không đọc được cấu hình thể lực hoặc vé liên chiến"
    end
    local player = Bot.playerInfo()
    local vit = player and tonumber(player.VIT)
    local ok, tickets = pcall(function()
        return NetworkResData:getGoodsCountByModelId(ticketId)
    end)
    if not vit or not ok or not tonumber(tickets) then
        return nil, nil, nil, "không đọc được thể lực hoặc số vé liên chiến"
    end
    return vitCost, ticketId, tonumber(tickets), nil, vit
end

local function runFragmentSweepStep(state)
    if Bot.fragmentSweepState ~= state or not state.active then return end
    local player = Bot.playerInfo()
    local currentVit = player and tonumber(player.VIT)
    if currentVit then state.vitRemaining = math.min(state.vitRemaining, currentVit) end
    if state.vitRemaining < state.vitCost then
        finishFragmentSweep(state, "hết thể lực")
        return
    end
    if state.nodeIndex > #state.route then
        finishFragmentSweep(state, "đã quét hết ải đủ điều kiện")
        return
    end

    local node = state.route[state.nodeIndex]
    local okTickets, currentTickets = pcall(function()
        return NetworkResData:getGoodsCountByModelId(state.ticketId)
    end)
    if not okTickets or not tonumber(currentTickets) then
        finishFragmentSweep(state, "không đọc được số vé liên chiến")
        return
    end
    state.ticketsRemaining = math.min(state.ticketsRemaining, tonumber(currentTickets))

    if state.ticketsRemaining <= 0 then
        finishFragmentSweep(state, "hết vé liên chiến, không tiêu KC")
        return
    end
    local count = math.min(10, node.remainingAttempts, state.ticketsRemaining,
        math.floor(state.vitRemaining / state.vitCost))
    if count <= 0 then
        state.nodeIndex = state.nodeIndex + 1
        Bot.delay(0.1, function() runFragmentSweepStep(state) end)
        return
    end

    local args = {
        node.chapterId,
        node.nodeId,
        node.level,
        count,
        2,
    }
    state.requestSerial = (state.requestSerial or 0) + 1
    local requestId = state.requestSerial
    waitForFragmentSweepRequest(state, requestId, "quét ải")
    local ok, err = pcall(HttpRequest, "Battle", "ConFight", args, function(res)
        if Bot.fragmentSweepState ~= state or not state.active then return end
        if state.pendingRequestId ~= requestId then return end
        state.pendingRequestId = nil
        if not (res and res.Status == 0 and type(res.Value) == "table") then
            finishFragmentSweep(state, "quét thất bại (Status=" .. tostring(res and res.Status) .. ")")
            return
        end

        node.remainingAttempts = node.remainingAttempts - count
        node.nodeData.FightCount = (tonumber(node.nodeData.FightCount) or 0) + count
        state.vitRemaining = math.max(0, state.vitRemaining - count * state.vitCost)
        state.ticketsRemaining = math.max(0, state.ticketsRemaining - count)
        state.completedSweeps = state.completedSweeps + count
        if type(state.cache.udpateNodeFightCount) == "function" then
            pcall(function()
                state.cache:udpateNodeFightCount(node.nodeId, node.nodeData.FightCount)
            end)
        end
        Bot.log("Quét mảnh: ải %d, %d lượt; thể lực dự kiến còn %d",
            node.nodeId, count, state.vitRemaining)

        if node.remainingAttempts <= 0 then state.nodeIndex = state.nodeIndex + 1 end
        Bot.delay(0.15, function() runFragmentSweepStep(state) end)
    end)
    if not ok then
        finishFragmentSweep(state, "gửi yêu cầu lỗi: " .. tostring(err))
    end
end

local function loadFragmentSweepRoute(state, attempt)
    if Bot.fragmentSweepState ~= state or not state.active then return end
    local ok, chapters = pcall(function() return state.cache:readChapterList() end)
    if not ok or type(chapters) ~= "table" or #chapters == 0 then
        if attempt < 10 then
            Bot.delay(1, function() loadFragmentSweepRoute(state, attempt + 1) end)
        else
            finishFragmentSweep(state, "không tải được danh sách ải")
        end
        return
    end

    local missing = {}
    for _, chapter in pairs(chapters) do
        local chapterId = tonumber(chapter.ChapterModelId)
        local readOk, _, nodes = pcall(function()
            return state.cache:readBattleNodes(chapterId)
        end)
        if not readOk or type(nodes) ~= "table" or next(nodes) == nil then
            missing[#missing + 1] = chapterId
        end
    end
    if #missing > 0 then
        state.requestSerial = (state.requestSerial or 0) + 1
        local requestId = state.requestSerial
        waitForFragmentSweepRequest(state, requestId, "tải dữ liệu ải")
        local sent, err = pcall(HttpRequest, "Battle", "AllChapterInfo", { missing }, function(res)
            if Bot.fragmentSweepState ~= state or not state.active then return end
            if state.pendingRequestId ~= requestId then return end
            state.pendingRequestId = nil
            if not (res and res.Status == 0 and type(res.Value) == "table") then
                finishFragmentSweep(state, "không tải được dữ liệu ải (Status=" .. tostring(res and res.Status) .. ")")
                return
            end
            for _, chapterInfo in pairs(res.Value) do
                if type(chapterInfo.NodeList) == "table" then
                    pcall(function()
                        state.cache:writeBattleNodes(chapterInfo.ChapterModelId, chapterInfo.NodeList)
                    end)
                end
            end
            local routeOk, route = pcall(buildFragmentSweepRoute, state.cache)
            if not routeOk then
                finishFragmentSweep(state, "đọc dữ liệu ải lỗi: " .. tostring(route))
                return
            end
            state.route = route
            state.nodeIndex = 1
            if #route == 0 then
                finishFragmentSweep(state, "không có ải rơi mảnh đủ điều kiện")
                return
            end
            runFragmentSweepStep(state)
        end)
        if not sent then
            finishFragmentSweep(state, "gửi yêu cầu tải ải lỗi: " .. tostring(err))
        end
        return
    end

    local routeOk, route = pcall(buildFragmentSweepRoute, state.cache)
    if not routeOk then
        finishFragmentSweep(state, "đọc dữ liệu ải lỗi: " .. tostring(route))
        return
    end
    state.route = route
    state.nodeIndex = 1
    if #route == 0 then
        finishFragmentSweep(state, "không có ải rơi mảnh đủ điều kiện")
        return
    end
    runFragmentSweepStep(state)
end

function Bot.startFragmentSweep()
    if Bot.fragmentSweepState then
        Bot.stopFragmentSweep("người dùng yêu cầu")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.battleBusy or Bot.normalSweepBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu quét mảnh")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Quét mảnh: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local configOk, configErr = pcall(function()
        require("Config.VitConfig")
        require("Config.BattleConfig")
        require("Config.GoodsModel")
        require("Config.BattleNodeDropRelation")
        require("Config.BattleNodeModel")
    end)
    if not configOk then
        Bot.log("Quét mảnh: tải cấu hình thất bại: %s", tostring(configErr))
        return
    end

    local openOk, isOpen = pcall(function()
        if ModuleSub and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function" then
            return NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleForTen)
        end
        return true
    end)
    if not openOk or isOpen == false then
        Bot.log("Quét mảnh: tính năng quét ải chưa mở khóa")
        return
    end

    local vitCost, ticketId, tickets, resourceErr, vit = readFragmentSweepResources()
    if resourceErr then
        Bot.log("Quét mảnh: %s", resourceErr)
        return
    end
    if tickets <= 0 then
        Bot.log("Quét mảnh: không có vé liên chiến; không tiêu KC")
        return
    end
    if vit < vitCost then
        Bot.log("Quét mảnh: không đủ thể lực cho một lượt (cần %d, đang có %d)", vitCost, vit)
        return
    end

    local state = {
        active = true,
        completedSweeps = 0,
        vitCost = vitCost,
        vitRemaining = vit,
        ticketId = ticketId,
        ticketsRemaining = tickets,
        nodeIndex = 1,
    }
    Bot.fragmentSweepState = state
    Bot.fragmentSweepBusy = true
    pcall(Bot.refreshPanelButtons)
    Bot.log("Quét mảnh: bắt đầu (chỉ vé liên chiến, thể lực dự kiến %d)", vit)

    local navOk, navErr = pcall(function()
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal),
            "CCtransitionCrossFade", 0.2)
    end)
    if not navOk then
        finishFragmentSweep(state, "không mở được màn phiêu lưu: " .. tostring(navErr))
        return
    end
    local cacheOk, cache = pcall(require, "Adventure.BattleDataCache")
    if not cacheOk or type(cache) ~= "table" then
        finishFragmentSweep(state, "không tải được dữ liệu ải")
        return
    end
    state.cache = cache
    Bot.delay(2, function() loadFragmentSweepRoute(state, 1) end)
end

local function buildNormalSweepRoute(cache)
    local route = {}
    local chapters = cache:readChapterList()
    for _, chapter in pairs(chapters or {}) do
        local chapterId = tonumber(chapter.ChapterModelId)
        local ok, _, nodes = pcall(function()
            return cache:readBattleNodes(chapterId)
        end)
        if ok and type(nodes) == "table" then
            for _, nodeData in pairs(nodes) do
                local nodeId = tonumber(nodeData.NodeModelId)
                local nodeModel = BattleNodeModel.items[nodeId]
                local stars = tonumber(nodeData.StarCount) or 0
                local requiredStars = nodeModel and tonumber(nodeModel.starCount)
                local maxAttempts = nodeModel and tonumber(nodeModel.fightNumMax)
                local usedAttempts = tonumber(nodeData.FightCount) or 0
                if nodeModel and requiredStars and maxAttempts
                    and stars >= requiredStars and usedAttempts < maxAttempts then
                    route[#route + 1] = {
                        chapterId = chapterId,
                        nodeId = nodeId,
                        level = stars,
                        remainingAttempts = maxAttempts - usedAttempts,
                        nodeData = nodeData,
                        nodeModel = nodeModel,
                    }
                end
            end
        end
    end
    table.sort(route, function(a, b)
        if a.chapterId == b.chapterId then return a.nodeId < b.nodeId end
        return a.chapterId < b.chapterId
    end)
    return route
end

local function normalSweepLevelProgress(totalExp, startingLevel)
    local levels = PlayerLvRelation and PlayerLvRelation.items
    local level = math.max(1, math.floor(tonumber(startingLevel) or 1))
    local total = tonumber(totalExp)
    if not levels or not total then return nil end

    local levelData = levels[level]
    local threshold = levelData and tonumber(levelData.EXPTotal)
    if not threshold then return nil end
    for _ = 1, 1000 do
        local nextData = levels[level + 1]
        local nextThreshold = nextData and tonumber(nextData.EXPTotal)
        if not nextThreshold or total < nextThreshold then break end
        level = level + 1
        threshold = nextThreshold
    end

    local nextData = levels[level + 1]
    local nextThreshold = nextData and tonumber(nextData.EXPTotal)
    return {
        level = level,
        current = math.max(0, total - threshold),
        required = nextThreshold and math.max(1, nextThreshold - threshold) or nil,
    }
end

local function normalSweepExpReward(value)
    local rewards = value and value.BaseGetGameResourceList
    local expType = ResourcetypeSub and tonumber(ResourcetypeSub.eEXP)
    if type(rewards) ~= "table" or not expType then return 0, false end
    local total, found = 0, false
    for _, rewardGroup in pairs(rewards) do
        local attributes = type(rewardGroup) == "table" and rewardGroup.PlayerAttr
        for _, attribute in pairs(type(attributes) == "table" and attributes or {}) do
            if tonumber(attribute.ResourceTypeSub) == expType then
                local amount = tonumber(attribute.Num)
                if amount then
                    total = total + amount
                    found = true
                end
            end
        end
    end
    return total, found
end

local function finishNormalSweep(state, reason)
    if Bot.normalSweepState ~= state then return end
    Bot.normalSweepState = nil
    Bot.normalSweepBusy = false
    state.active = false
    pcall(Bot.refreshPanelButtons)
    Bot.log("Quét ải thường: dừng - %s (đã quét %d lượt)",
        tostring(reason), tonumber(state.completedSweeps) or 0)

    local currentPlayer = Bot.playerInfo()
    local currentVit = tonumber(currentPlayer and currentPlayer.VIT) or state.vitRemaining
    local totalExp = state.startExp + (tonumber(state.expGained) or 0)
    local progressBefore = normalSweepLevelProgress(state.startExp, state.startLevel)
    local progressAfter = normalSweepLevelProgress(totalExp, state.startLevel)
    local expLabel = state.expEstimated and "EXP ước tính" or "EXP nhận"
    local levelText = "Không đọc được dữ liệu EXP theo cấp."
    if progressBefore and progressAfter then
        local function formatProgress(progress)
            if not progress.required then return "tối đa" end
            return string.format("%d/%d EXP", progress.current, progress.required)
        end
        levelText = string.format("Cấp: Lv%d (%s) → Lv%d (%s)",
            progressBefore.level, formatProgress(progressBefore),
            progressAfter.level, formatProgress(progressAfter))
    end
    local content = string.format(
        "Đã quét %d lượt.\nThể lực: %d → %d (đã dùng %d).\n%s: +%d.\n%s\nDừng: %s",
        tonumber(state.completedSweeps) or 0,
        tonumber(state.vitStart) or 0,
        currentVit,
        tonumber(state.vitUsed) or 0,
        expLabel,
        math.floor(tonumber(state.expGained) or 0),
        levelText,
        tostring(reason))
    local scene = runningScene()
    if not scene then
        Bot.log("Quét ải thường: không thể hiện thông báo vì chưa có màn hình đang chạy")
        return
    end
    local ok, err = pcall(function()
        local message = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = "Quét ải thường hoàn tất",
            content = content,
            middleBtnTitle = "Đóng",
        })
        scene:addChild(message, 1000)
    end)
    if not ok then
        Bot.log("Quét ải thường: không thể hiện thông báo hoàn tất: %s", tostring(err))
    end
end

local function waitForNormalSweepRequest(state, requestId, label)
    state.pendingRequestId = requestId
    Bot.delay(45, function()
        if Bot.normalSweepState == state and state.active
            and state.pendingRequestId == requestId then
            finishNormalSweep(state, "quá thời gian chờ " .. label)
        end
    end)
end

local function runNormalSweepStep(state)
    if Bot.normalSweepState ~= state or not state.active then return end
    local player = Bot.playerInfo()
    local currentVit = player and tonumber(player.VIT)
    if currentVit then state.vitRemaining = math.min(state.vitRemaining, currentVit) end
    if state.vitRemaining < state.vitCost then
        finishNormalSweep(state, "hết thể lực")
        return
    end
    if state.nodeIndex > #state.route then
        finishNormalSweep(state, "đã quét hết ải đủ điều kiện")
        return
    end

    local okTickets, currentTickets = pcall(function()
        return NetworkResData:getGoodsCountByModelId(state.ticketId)
    end)
    if not okTickets or not tonumber(currentTickets) then
        finishNormalSweep(state, "không đọc được số vé liên chiến")
        return
    end
    state.ticketsRemaining = math.min(state.ticketsRemaining, tonumber(currentTickets))
    if state.ticketsRemaining <= 0 then
        finishNormalSweep(state, "hết vé liên chiến, không tiêu KC")
        return
    end

    local node = state.route[state.nodeIndex]
    local count = math.min(10, node.remainingAttempts, state.ticketsRemaining,
        math.floor(state.vitRemaining / state.vitCost))
    if count <= 0 then
        finishNormalSweep(state, "hết thể lực")
        return
    end

    local args = { node.chapterId, node.nodeId, node.level, count, 2 }
    state.requestSerial = (state.requestSerial or 0) + 1
    local requestId = state.requestSerial
    waitForNormalSweepRequest(state, requestId, "quét ải")
    local ok, err = pcall(HttpRequest, "Battle", "ConFight", args, function(response)
        if Bot.normalSweepState ~= state or not state.active then return end
        if state.pendingRequestId ~= requestId then return end
        state.pendingRequestId = nil
        if not (response and response.Status == 0 and type(response.Value) == "table") then
            finishNormalSweep(state, "quét thất bại (Status=" .. tostring(response and response.Status) .. ")")
            return
        end

        local exp, hasExp = normalSweepExpReward(response.Value)
        if hasExp then
            state.expGained = state.expGained + exp
        else
            local projected = normalSweepLevelProgress(
                state.startExp + state.expGained, state.startLevel)
            local playerLevel = projected and projected.level or state.startLevel
            local expPerFight = tonumber(node.nodeModel.dropExp)
                or 10 * math.max(1, tonumber(playerLevel) or 1)
            state.expGained = state.expGained + expPerFight * count
            state.expEstimated = true
        end

        node.remainingAttempts = node.remainingAttempts - count
        node.nodeData.FightCount = (tonumber(node.nodeData.FightCount) or 0) + count
        state.vitRemaining = math.max(0, state.vitRemaining - count * state.vitCost)
        state.ticketsRemaining = math.max(0, state.ticketsRemaining - count)
        state.vitUsed = state.vitUsed + count * state.vitCost
        state.completedSweeps = state.completedSweeps + count
        if type(state.cache.udpateNodeFightCount) == "function" then
            pcall(function()
                state.cache:udpateNodeFightCount(node.nodeId, node.nodeData.FightCount)
            end)
        end
        Bot.log("Quét ải thường: ải %d, %d lượt; còn %d thể lực, +%d EXP",
            node.nodeId, count, state.vitRemaining, math.floor(exp))
        if node.remainingAttempts <= 0 then state.nodeIndex = state.nodeIndex + 1 end
        Bot.delay(0.15, function() runNormalSweepStep(state) end)
    end)
    if not ok then
        finishNormalSweep(state, "gửi yêu cầu lỗi: " .. tostring(err))
    end
end

local function loadNormalSweepRoute(state, attempt)
    if Bot.normalSweepState ~= state or not state.active then return end
    local ok, chapters = pcall(function() return state.cache:readChapterList() end)
    if not ok or type(chapters) ~= "table" or #chapters == 0 then
        if attempt < 10 then
            Bot.delay(1, function() loadNormalSweepRoute(state, attempt + 1) end)
        else
            finishNormalSweep(state, "không tải được danh sách ải")
        end
        return
    end

    local missing = {}
    for _, chapter in pairs(chapters) do
        local chapterId = tonumber(chapter.ChapterModelId)
        local readOk, _, nodes = pcall(function()
            return state.cache:readBattleNodes(chapterId)
        end)
        if not readOk or type(nodes) ~= "table" or next(nodes) == nil then
            missing[#missing + 1] = chapterId
        end
    end

    local function prepareRoute()
        local routeOk, route = pcall(buildNormalSweepRoute, state.cache)
        if not routeOk then
            finishNormalSweep(state, "đọc dữ liệu ải lỗi: " .. tostring(route))
            return
        end
        state.route = route
        state.nodeIndex = 1
        if #route == 0 then
            finishNormalSweep(state, "không có ải thường đủ điều kiện")
            return
        end
        runNormalSweepStep(state)
    end

    if #missing == 0 then
        prepareRoute()
        return
    end

    state.requestSerial = (state.requestSerial or 0) + 1
    local requestId = state.requestSerial
    waitForNormalSweepRequest(state, requestId, "tải dữ liệu ải")
    local sent, err = pcall(HttpRequest, "Battle", "AllChapterInfo", { missing }, function(response)
        if Bot.normalSweepState ~= state or not state.active then return end
        if state.pendingRequestId ~= requestId then return end
        state.pendingRequestId = nil
        if not (response and response.Status == 0 and type(response.Value) == "table") then
            finishNormalSweep(state, "không tải được dữ liệu ải (Status="
                .. tostring(response and response.Status) .. ")")
            return
        end
        for _, chapterInfo in pairs(response.Value) do
            if type(chapterInfo.NodeList) == "table" then
                pcall(function()
                    state.cache:writeBattleNodes(chapterInfo.ChapterModelId, chapterInfo.NodeList)
                end)
            end
        end
        prepareRoute()
    end)
    if not sent then
        finishNormalSweep(state, "gửi yêu cầu tải ải lỗi: " .. tostring(err))
    end
end

function Bot.startNormalSweep()
    if Bot.normalSweepState then
        finishNormalSweep(Bot.normalSweepState, "người dùng yêu cầu dừng")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.battleBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu quét ải thường")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Quét ải thường: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local configOk, configErr = pcall(function()
        require("Config.VitConfig")
        require("Config.BattleConfig")
        require("Config.BattleNodeModel")
        require("Config.PlayerLvRelation")
    end)
    if not configOk then
        Bot.log("Quét ải thường: tải cấu hình thất bại: %s", tostring(configErr))
        return
    end

    local openOk, isOpen = pcall(function()
        if ModuleSub and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function" then
            return NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleForTen)
        end
        return true
    end)
    if not openOk or isOpen == false then
        Bot.log("Quét ải thường: tính năng quét ải chưa mở khóa")
        return
    end

    local player = Bot.playerInfo()
    local level, totalExp = tonumber(player and player.Lv), tonumber(player and player.EXP)
    if not level or not totalExp then
        Bot.log("Quét ải thường: không đọc được cấp hoặc EXP hiện tại")
        return
    end
    local vitCost, ticketId, tickets, resourceErr, vit = readFragmentSweepResources()
    if resourceErr then
        Bot.log("Quét ải thường: %s", resourceErr)
        return
    end

    local state = {
        active = true,
        completedSweeps = 0,
        expGained = 0,
        expEstimated = false,
        startLevel = level,
        startExp = totalExp,
        vitCost = vitCost,
        vitStart = vit,
        vitRemaining = vit,
        vitUsed = 0,
        ticketId = ticketId,
        ticketsRemaining = tickets,
        nodeIndex = 1,
    }
    Bot.normalSweepState = state
    Bot.normalSweepBusy = true
    pcall(Bot.refreshPanelButtons)

    if tickets <= 0 then
        finishNormalSweep(state, "hết vé liên chiến, không tiêu KC")
        return
    end
    if vit < vitCost then
        finishNormalSweep(state, "hết thể lực")
        return
    end

    Bot.log("Quét ải thường: bắt đầu (Lv%d, %d thể lực, chỉ dùng vé liên chiến)",
        level, vit)
    local navOk, navErr = pcall(function()
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal),
            "CCtransitionCrossFade", 0.2)
    end)
    if not navOk then
        finishNormalSweep(state, "không mở được màn phiêu lưu: " .. tostring(navErr))
        return
    end
    local cacheOk, cache = pcall(require, "Adventure.BattleDataCache")
    if not cacheOk or type(cache) ~= "table" then
        finishNormalSweep(state, "không tải được dữ liệu ải")
        return
    end
    state.cache = cache
    Bot.delay(2, function() loadNormalSweepRoute(state, 1) end)
end
-- ============================================================
-- Tầm Ngọc Nhanh (Explore)
-- ============================================================
local function finishQuickExplore(state, reason)
    if Bot.exploreState ~= state then return end
    Bot.exploreState = nil
    Bot.exploreBusy = false
    state.active = false
    pcall(Bot.refreshPanelButtons)
    Bot.log("Tầm ngọc nhanh: dừng - %s (đã tầm ngọc %d lượt)",
        tostring(reason), tonumber(state.completedCount) or 0)

    local scene = runningScene()
    if scene and (tonumber(state.completedCount) or 0) > 0 then
        pcall(function()
            local message = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = "Tầm ngọc nhanh hoàn tất",
                content = string.format("Đã tầm ngọc %d lượt.\nLý do dừng: %s",
                    state.completedCount, tostring(reason)),
                middleBtnTitle = "Đóng",
            })
            scene:addChild(message, 1000)
        end)
    end
end

local function runQuickExploreStep(state)
    if Bot.exploreState ~= state or not state.active then return end
    local player = Bot.playerInfo()
    if not player then
        finishQuickExplore(state, "chưa đăng nhập")
        return
    end

    state.requestSerial = (state.requestSerial or 0) + 1
    local requestId = state.requestSerial
    Bot.delay(30, function()
        if Bot.exploreState == state and state.active and state.pendingRequestId == requestId then
            finishQuickExplore(state, "quá thời gian chờ phản hồi")
        end
    end)

    state.pendingRequestId = requestId
    local ok, err = pcall(HttpRequest, "Explore", "Explore", nil, function(res)
        if Bot.exploreState ~= state or not state.active then return end
        if state.pendingRequestId ~= requestId then return end
        state.pendingRequestId = nil

        if res and res.Status == 0 then
            state.completedCount = state.completedCount + 1
            if state.completedCount % 5 == 0 then
                Bot.log("Tầm ngọc nhanh: đã chạy %d lượt...", state.completedCount)
            end
            Bot.delay(0.25, function() runQuickExploreStep(state) end)
        else
            local status = res and res.Status
            local reason = (status == -1 or status ~= 0)
                and ("hết lượt hoặc hết Hoạt Lực (Status=" .. tostring(status) .. ")")
                or "hoàn tất"
            finishQuickExplore(state, reason)
        end
    end)
    if not ok then
        finishQuickExplore(state, "gửi yêu cầu lỗi: " .. tostring(err))
    end
end

function Bot.startQuickExplore()
    if Bot.exploreState then
        finishQuickExplore(Bot.exploreState, "người dùng yêu cầu dừng")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.normalSweepBusy or Bot.battleBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu Tầm ngọc nhanh")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Tầm ngọc nhanh: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local state = {
        active = true,
        completedCount = 0,
    }
    Bot.exploreState = state
    Bot.exploreBusy = true
    pcall(Bot.refreshPanelButtons)
    Bot.log("Tầm ngọc nhanh: bắt đầu kiểm tra thông tin...")

    local ok, err = pcall(HttpRequest, "Explore", "GetInfo", nil, function(infoRes)
        if Bot.exploreState ~= state or not state.active then return end
        if not (infoRes and infoRes.Status == 0) then
            finishQuickExplore(state, "không tải được thông tin Tầm Ngọc (Status="
                .. tostring(infoRes and infoRes.Status) .. ")")
            return
        end
        runQuickExploreStep(state)
    end)
    if not ok then
        finishQuickExplore(state, "gửi GetInfo lỗi: " .. tostring(err))
    end
end
-- ============================================================
-- Auto Ngộ Đạo (LightenStar - chạy đến khi hết sao chiến dịch)
-- ============================================================
Bot.lightenStarBusy = false
Bot.lightenStarState = nil

local function finishLightenStar(state, reason)
    if Bot.lightenStarState ~= state then return end
    Bot.lightenStarState = nil
    Bot.lightenStarBusy = false
    if state then state.active = false end
    pcall(Bot.refreshPanelButtons)
    Bot.log("Auto Ngộ đạo: dừng - %s (đã chạy %d lượt)",
        tostring(reason or "xong"), tonumber(state and state.rounds) or 0)
end

function Bot.stopLightenStar(reason)
    if not Bot.lightenStarState and not Bot.lightenStarBusy then return end
    finishLightenStar(Bot.lightenStarState, reason or "người dùng yêu cầu dừng")
end

local function lightenStarNextInfo(starId)
    local items = AttrtreeModel and AttrtreeModel.items
    if type(items) ~= "table" then return nil, nil end
    local curIdx = (tonumber(starId) or 0) + 1
    local curItem = items[curIdx]
    local nextItem = items[curIdx + 1] or curItem
    return curItem, nextItem
end

local function runLightenStarStep(state)
    if Bot.lightenStarState ~= state or not state.active then return end
    if type(HttpRequest) ~= "function" then
        finishLightenStar(state, "HttpRequest chưa sẵn sàng")
        return
    end
    if not Bot.playerInfo() then
        finishLightenStar(state, "chưa đăng nhập")
        return
    end
    if Bot.inGuide() then
        Bot.delay(1.0, function() runLightenStarStep(state) end)
        return
    end

    state.requestSerial = (state.requestSerial or 0) + 1
    local reqId = state.requestSerial
    Bot.delay(25, function()
        if Bot.lightenStarState == state and state.active and state.pendingReqId == reqId then
            finishLightenStar(state, "quá thời gian chờ GetLightenStarInfo")
        end
    end)

    state.pendingReqId = reqId
    local ok, err = pcall(HttpRequest, "LightenStar", "GetLightenStarInfo", {}, function(res)
        if Bot.lightenStarState ~= state or not state.active then return end
        if state.pendingReqId ~= reqId then return end
        state.pendingReqId = nil

        if not (res and res.Status == 0 and type(res.Value) == "table") then
            finishLightenStar(state, "tải thông tin ngộ đạo thất bại (Status="
                .. tostring(res and res.Status) .. ")")
            return
        end

        local val = res.Value
        local starCount = tonumber(val.StarCount) or 0
        local curItem, nextItem = lightenStarNextInfo(val.StarId)
        local maxItem = AttrtreeModel and AttrtreeModel.items
            and AttrtreeModel.items[#AttrtreeModel.items]

        if curItem and maxItem and tonumber(curItem.ID) == tonumber(maxItem.ID) then
            finishLightenStar(state, "đã đạt mốc ngộ đạo tối đa")
            return
        end

        if starCount <= 0 then
            finishLightenStar(state, "hết sao chiến dịch")
            return
        end

        local needStar = tonumber(nextItem and nextItem.needStar) or 0
        local needGold = tonumber(nextItem and nextItem.needGold) or 0
        local needLv = tonumber(nextItem and nextItem.needLV) or 0
        local player = Bot.playerInfo()
        local playerGold = tonumber(player and player.Gold) or 0
        local playerLv = tonumber(player and player.Lv) or 0

        if needStar > 0 and starCount < needStar then
            finishLightenStar(state, string.format("không đủ sao cho lượt kế (còn %d, cần %d)",
                starCount, needStar))
            return
        end
        if needLv > 0 and playerLv < needLv then
            finishLightenStar(state, string.format("chưa đủ cấp Lv%d", needLv))
            return
        end
        if needGold > 0 and playerGold < needGold then
            finishLightenStar(state, string.format("không đủ vàng (cần %d, có %d)",
                needGold, playerGold))
            return
        end

        local method = "LightenStar"
        local openOneKey = false
        pcall(function()
            if ModuleSub and ModuleSub.eOneKeyPracticeLightenStar
                and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function" then
                openOneKey = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyPracticeLightenStar) == true
            end
        end)
        if openOneKey and starCount >= math.max(1, needStar) then
            method = "LightenStarForOneKey"
        end

        state.requestSerial = state.requestSerial + 1
        local bidReqId = state.requestSerial
        Bot.delay(25, function()
            if Bot.lightenStarState == state and state.active and state.pendingReqId == bidReqId then
                finishLightenStar(state, "quá thời gian chờ " .. method)
            end
        end)

        state.pendingReqId = bidReqId
        local sendOk, sendErr = pcall(HttpRequest, "LightenStar", method, {}, function(bidRes)
            if Bot.lightenStarState ~= state or not state.active then return end
            if state.pendingReqId ~= bidReqId then return end
            state.pendingReqId = nil

            if not (bidRes and bidRes.Status == 0 and type(bidRes.Value) == "table") then
                finishLightenStar(state, method .. " thất bại (Status="
                    .. tostring(bidRes and bidRes.Status) .. ")")
                return
            end

            state.rounds = (state.rounds or 0) + 1
            local remainStar = tonumber(bidRes.Value.StarCount)
            if remainStar ~= nil then
                Bot.log("Ngộ đạo lượt %d (%s): còn %d sao",
                    state.rounds, method, remainStar)
                if remainStar <= 0 then
                    finishLightenStar(state, "hết sao chiến dịch")
                    return
                end
            else
                Bot.log("Ngộ đạo lượt %d (%s) thành công", state.rounds, method)
            end

            Bot.delay(0.2, function() runLightenStarStep(state) end)
        end)

        if not sendOk then
            finishLightenStar(state, "gửi yêu cầu lỗi: " .. tostring(sendErr))
        end
    end)

    if not ok then
        finishLightenStar(state, "gửi GetLightenStarInfo lỗi: " .. tostring(err))
    end
end

function Bot.toggleAutoLightenStar()
    if Bot.lightenStarBusy or Bot.lightenStarState then
        Bot.stopLightenStar("người dùng yêu cầu dừng")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.normalSweepBusy or Bot.battleBusy or Bot.exploreBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu Auto Ngộ đạo")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Auto Ngộ đạo: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local cfgOk, cfgErr = pcall(function()
        require("Config.AttrtreeModel")
    end)
    if not cfgOk or type(AttrtreeModel) ~= "table" or type(AttrtreeModel.items) ~= "table" then
        Bot.log("Auto Ngộ đạo: không tải được Config.AttrtreeModel (%s)", tostring(cfgErr))
        return
    end

    local state = {
        active = true,
        rounds = 0,
        requestSerial = 0,
    }
    Bot.lightenStarState = state
    Bot.lightenStarBusy = true
    pcall(Bot.refreshPanelButtons)
    Bot.log("Auto Ngộ đạo: bắt đầu chạy đến khi hết sao...")
    runLightenStarStep(state)
end

-- ============================================================
-- Auto Chuyển Sinh (Chọn tướng trong đội -> Quét nguyên liệu -> Ghép -> Kích hoạt -> Dừng ở bước tăng bậc)
-- ============================================================
Bot.rebirthBusy = false
Bot.rebirthState = nil

local function getHeroDisplayName(hero)
    if not hero then return "Tướng" end
    local hm = HeroModel and HeroModel.items and HeroModel.items[hero.HeroModelId]
    local rawName = hm and (hm.name or hm.Name or hm.heroName)
    if rawName and tostring(rawName) ~= "" then
        return tostring(rawName)
    end
    return "ID " .. tostring(hero.HeroModelId or hero.Id)
end

local function formatRebornTierLabel(rbId)
    local tier = math.floor((tonumber(rbId) or 13000) % 1000)
    return "Bậc " .. tostring(tier)
end

local function resolveExpectedRebornClass(hm)
    if not hm then return 13 end
    local rc = tonumber(hm.rebornClassID) or 0
    if rc > 0 then return rc end
    local mid = tonumber(hm.ID) or 0
    if tonumber(hm.specialType) == 255 or tonumber(hm.stepUpClassID) == 255 or mid == 12010018 or mid == 12010019 then
        return 255
    end
    if (tonumber(hm.quality) or 0) >= 18 or (tonumber(hm.valueLv) or 0) >= 16 then
        return 16
    end
    if (tonumber(hm.quality) or 0) >= 15 or (tonumber(hm.valueLv) or 0) >= 15 then
        return 15
    end
    return 13
end

local function normalizeHeroRebornId(hero)
    local heroModel = HeroModel and HeroModel.items and HeroModel.items[hero.HeroModelId]
    local expectedCls = resolveExpectedRebornClass(heroModel)
    local curRebornId = tonumber(hero.RebornId) or 0
    if curRebornId >= 13000 and curRebornId < 14000 and expectedCls > 13 then
        local migratedId = expectedCls * 1000 + (curRebornId % 1000)
        if RebornLvModel and RebornLvModel.items and RebornLvModel.items[migratedId] then
            curRebornId = migratedId
        end
    end
    if not (RebornLvModel and RebornLvModel.items and RebornLvModel.items[curRebornId]) then
        if RebornLvModel and RebornLvModel.items and RebornLvModel.items[expectedCls * 1000] then
            curRebornId = expectedCls * 1000
        else
            curRebornId = 13000
        end
    end
    return curRebornId, heroModel
end

local function getRebornDropNodes(modelId)
    local dropNodeIdList = {}
    local dropNodeList = {}
    for _, node in ipairs((NightmareNodeDropModel and NightmareNodeDropModel.items) or {}) do
        if tonumber(node.modelID) == tonumber(modelId) then
            dropNodeIdList[node.nodeModelID] = true
        end
    end
    for nodeId, _ in pairs(dropNodeIdList) do
        local cfg = NightmareNodeModel and NightmareNodeModel.items and NightmareNodeModel.items[nodeId]
        if cfg then
            dropNodeList[#dropNodeList + 1] = cfg
        end
    end
    table.sort(dropNodeList, function(a, b)
        return (tonumber(a.ID) or 0) < (tonumber(b.ID) or 0)
    end)
    return dropNodeList
end

local function findMissingRebornMaterial(modelId, needCount)
    local haveCount = 0
    pcall(function()
        haveCount = tonumber(NetworkResData:getRebornCountByModelId(modelId)) or 0
    end)
    if haveCount >= needCount then
        return nil
    end

    local stillNeed = needCount - haveCount
    local goodsModel = RebornGoodsModel and RebornGoodsModel.items and RebornGoodsModel.items[modelId]
    if not goodsModel then
        return nil
    end

    local compoundList = {}
    if type(AnalysisStrResList) == "function" then
        local ok, list = pcall(AnalysisStrResList, goodsModel.compoundUse or "")
        if ok and type(list) == "table" then compoundList = list end
    end

    if #compoundList > 0 then
        for _, sub in ipairs(compoundList) do
            local missingSub = findMissingRebornMaterial(sub.modelId, (tonumber(sub.count) or 1) * stillNeed)
            if missingSub then
                return missingSub
            end
        end
        return { modelId = modelId, count = stillNeed, canCompose = true }
    end

    return { modelId = modelId, count = stillNeed, canCompose = false }
end

local function updateRebirthButtonLabel()
    if Bot.rebirthBtn and not tolua.isnull(Bot.rebirthBtn) then
        if Bot.rebirthBusy and Bot.rebirthState then
            local name = Bot.rebirthState.currentHeroName
            if name and name ~= "" then
                Bot.rebirthBtn:setTitleText("Dừng CS (" .. name .. ")")
            else
                Bot.rebirthBtn:setTitleText("Dừng Chuyển Sinh")
            end
            Bot.rebirthBtn:setTitleColor(cc.c3b(255, 145, 145))
        else
            Bot.rebirthBtn:setTitleText("Auto Chuyển Sinh")
            Bot.rebirthBtn:setTitleColor(cc.c3b(120, 255, 120))
        end
    end
end

local function finishRebirthAuto(state, reason)
    if Bot.rebirthState ~= state then return end
    Bot.rebirthState = nil
    Bot.rebirthBusy = false
    if state then state.active = false end
    pcall(Bot.refreshPanelButtons)
    pcall(updateRebirthButtonLabel)

    local heroTag = (state and state.currentHeroName and state.currentHeroName ~= "")
        and ("[" .. state.currentHeroName .. "] ") or ""
    Bot.log("Auto Chuyển Sinh: dừng - %s%s (đã quét %d lượt)",
        heroTag,
        tostring(reason or "hoàn tất"),
        tonumber(state and state.sweepsDone) or 0)

    local scene = runningScene()
    if scene and state then
        pcall(function()
            local message = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = "Auto Chuyển Sinh",
                content = string.format("%sĐã quét nguyên liệu: %d lượt.\nTrạng thái dừng: %s",
                    heroTag, state.sweepsDone or 0, tostring(reason)),
                middleBtnTitle = "Đóng",
            })
            scene:addChild(message, 1000)
        end)
    end
end

function Bot.stopAutoRebirth(reason)
    if not Bot.rebirthState and not Bot.rebirthBusy then return end
    finishRebirthAuto(Bot.rebirthState, reason or "người dùng yêu cầu dừng")
end

local function waitForRebirthRequest(state, reqId, label)
    state.pendingReqId = reqId
    Bot.delay(30, function()
        if Bot.rebirthState == state and state.active and state.pendingReqId == reqId then
            finishRebirthAuto(state, "quá thời gian chờ " .. label)
        end
    end)
end

-- Lấy danh sách tướng đang ra trận (lọc theo targetHeroId nếu chỉ chọn 1 tướng)
local function getFormationHeroesForRebirth(targetHeroId)
    local list = {}
    local ok, formation = pcall(function()
        return NetworkResData:getFormationInfo(true)
    end)
    if ok and type(formation) == "table" and type(formation.SlotInfos) == "table" then
        for _, slot in ipairs(formation.SlotInfos) do
            if slot.HeroId and slot.HeroId ~= 0 and slot.HeroId ~= "" then
                if not targetHeroId or tostring(slot.HeroId) == tostring(targetHeroId) then
                    local hero = NetworkResData:getHero(slot.HeroId)
                    if hero then
                        list[#list + 1] = hero
                    end
                end
            end
        end
    end
    return list
end

local function runRebirthStep(state)
    if Bot.rebirthState ~= state or not state.active then return end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        finishRebirthAuto(state, "HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end
    if Bot.inGuide() then
        Bot.delay(1.0, function() runRebirthStep(state) end)
        return
    end

    local heroes = getFormationHeroesForRebirth(state.targetHeroId)
    if #heroes == 0 then
        finishRebirthAuto(state, "không tìm thấy nhân vật mục tiêu trong đội hình")
        return
    end

    local cacheOk, cache = pcall(require, "Adventure.NightmareDataCache")
    if not cacheOk or type(cache) ~= "table" then
        finishRebirthAuto(state, "không tải được NightmareDataCache")
        return
    end

    local targetHero, missingMat, canOneKey, readyToBreakthrough
    local lastSkipReason = "các nhân vật đã đạt giới hạn hoặc đã sẵn sàng tăng bậc"

    for _, h in ipairs(heroes) do
        local hName = getHeroDisplayName(h)
        local rbId = normalizeHeroRebornId(h)
        local rbModel = RebornLvModel.items[rbId]
        local nextRbModel = RebornLvModel.items[rbId + 1]
        local slotModel = RebornSlotRelation and RebornSlotRelation.items and RebornSlotRelation.items[rbId]

        if rbModel and nextRbModel and slotModel then
            local stepInfos = h.RebornStepInfo
            if type(stepInfos) ~= "table" or #stepInfos == 0 then
                stepInfos = {
                    { Num = 1, Status = 0 },
                    { Num = 2, Status = 0 },
                    { Num = 3, Status = 0 },
                    { Num = 4, Status = 0 },
                }
            end

            local foundMissing = nil
            local unactivated = false
            for _, s in ipairs(stepInfos) do
                if s.Status ~= 1 and slotModel[s.Num] then
                    unactivated = true
                    local reqId = slotModel[s.Num].useModelID
                    local miss = findMissingRebornMaterial(reqId, 1)
                    if miss then
                        foundMissing = miss
                        break
                    end
                end
            end

            if foundMissing then
                targetHero = h
                missingMat = foundMissing
                break
            elseif unactivated then
                targetHero = h
                canOneKey = true
                break
            else
                -- Đã kích hoạt đủ 4 ô -> Tới lúc tăng bậc thì dừng lại!
                targetHero = h
                readyToBreakthrough = true
                break
            end
        else
            lastSkipReason = string.format("[%s] đã đạt bậc chuyển sinh tối đa", hName)
        end
    end

    if not targetHero then
        finishRebirthAuto(state, lastSkipReason)
        return
    end

    local heroName = getHeroDisplayName(targetHero)
    if state.currentHeroName ~= heroName then
        state.currentHeroName = heroName
        pcall(updateRebirthButtonLabel)
        Bot.log("Auto Chuyển Sinh: đang xử lý cho nhân vật [%s] (%s)",
            heroName, formatRebornTierLabel(targetHero.RebornId))
    end

    -- Dừng lại ngay khi tới lúc tăng bậc (đột phá)
    if readyToBreakthrough then
        finishRebirthAuto(state, string.format("đã kích hoạt đủ 4 ô cho [%s] — tới lúc tăng bậc, dừng lại để bạn tự đột phá!", heroName))
        return
    end

    -- 1. Ghép vật phẩm nếu đã đủ nguyên liệu con
    if missingMat and missingMat.canCompose then
        state.requestSerial = (state.requestSerial or 0) + 1
        local reqId = state.requestSerial
        waitForRebirthRequest(state, reqId, "ghép nguyên liệu")
        local ok, err = pcall(HttpRequest, "RebornInfo", "RebornGoodsCompose", { missingMat.modelId }, function(res)
            if Bot.rebirthState ~= state or not state.active or state.pendingReqId ~= reqId then return end
            state.pendingReqId = nil
            if res and res.Status == 0 then
                Bot.log("Chuyển Sinh [%s]: đã ghép nguyên liệu ID %d", heroName, missingMat.modelId)
                Bot.delay(0.2, function() runRebirthStep(state) end)
            else
                finishRebirthAuto(state, string.format("[%s] ghép nguyên liệu thất bại (Status=%s)", heroName, tostring(res and res.Status)))
            end
        end)
        if not ok then finishRebirthAuto(state, "gửi yêu cầu ghép lỗi: " .. tostring(err)) end
        return
    end

    -- 2. Quét ải Ác Mộng kiếm nguyên liệu gốc (tốn thể lực)
    if missingMat and not missingMat.canCompose then
        local player = Bot.playerInfo()
        local perVitCost = tonumber(NightmareConfig and NightmareConfig.items and NightmareConfig.items[1] and NightmareConfig.items[1].perUseNum) or 12
        local currentVit = tonumber(player and player.VIT) or 0
        local maxVitFights = math.floor(currentVit / perVitCost)

        if maxVitFights <= 0 then
            finishRebirthAuto(state, string.format("[%s] hết thể lực để quét (cần %d, có %d)", heroName, perVitCost, currentVit))
            return
        end
        if type(checkBagSpace) == "function" and checkBagSpace() == false then
            finishRebirthAuto(state, "túi đồ đã đầy")
            return
        end

        local battleInfo = cache:readBattleInfo()
        local dropNodes = getRebornDropNodes(missingMat.modelId)
        local validNodes = {}
        for _, node in ipairs(dropNodes) do
            if battleInfo and (tonumber(battleInfo.MaxNodeId) or 0) >= (tonumber(node.ID) or 0) then
                validNodes[#validNodes + 1] = node
            end
        end

        if #validNodes == 0 then
            finishRebirthAuto(state, string.format("[%s] chưa mở khóa ải Ác Mộng rơi vật phẩm ID %s", heroName, tostring(missingMat.modelId)))
            return
        end

        local function tryNode(idx)
            if Bot.rebirthState ~= state or not state.active then return end
            local nodeCfg = validNodes[idx]
            if not nodeCfg then
                finishRebirthAuto(state, string.format("[%s] đã hết lượt quét tất cả ải rơi vật phẩm ID %s", heroName, tostring(missingMat.modelId)))
                return
            end

            local function onNodeListReady(nodeList)
                local nodeInfo = nil
                for _, v in pairs(nodeList or {}) do
                    if tonumber(v.NodeModelId) == tonumber(nodeCfg.ID) then
                        nodeInfo = v
                        break
                    end
                end

                local battleCfg = BattleNodeModel and BattleNodeModel.items and BattleNodeModel.items[nodeCfg.ID]
                local maxFight = (battleCfg and tonumber(battleCfg.fightNumMax)) or 0
                local usedFight = (nodeInfo and tonumber(nodeInfo.FightCount)) or 0
                local remainTimes = maxFight - usedFight

                if nodeInfo and (tonumber(nodeInfo.StarCount) or 0) >= 6 and remainTimes > 0 then
                    local fightCount = math.min(missingMat.count, remainTimes, maxVitFights, tonumber(nodeCfg.conFightNumMax) or 10)
                    fightCount = math.max(1, fightCount)

                    state.requestSerial = (state.requestSerial or 0) + 1
                    local reqId = state.requestSerial
                    waitForRebirthRequest(state, reqId, "quét ải Ác Mộng")
                    local sent, sendErr = pcall(HttpRequest, "Nightmare", "ConFight",
                        { nodeCfg.chapterModelID, nodeCfg.ID, fightCount }, function(res)
                            if Bot.rebirthState ~= state or not state.active or state.pendingReqId ~= reqId then return end
                            state.pendingReqId = nil
                            if res and res.Status == 0 then
                                nodeInfo.FightCount = usedFight + fightCount
                                if type(cache.udpateNodeFightCount) == "function" then
                                    pcall(function() cache:udpateNodeFightCount(nodeInfo.NodeModelId, nodeInfo.FightCount) end)
                                end
                                state.sweepsDone = (state.sweepsDone or 0) + fightCount
                                Bot.log("Chuyển Sinh [%s]: quét ải %d (%d lượt, tốn %d VIT) tìm đồ ID %d",
                                    heroName, nodeCfg.ID, fightCount, fightCount * perVitCost, missingMat.modelId)
                                Bot.delay(0.25, function() runRebirthStep(state) end)
                            else
                                finishRebirthAuto(state, string.format("[%s] quét ải Ác Mộng thất bại (Status=%s)", heroName, tostring(res and res.Status)))
                            end
                        end)
                    if not sent then
                        finishRebirthAuto(state, "gửi yêu cầu quét ải lỗi: " .. tostring(sendErr))
                    end
                else
                    tryNode(idx + 1)
                end
            end

            local ret, cachedNodes = cache:readBattleNodes(nodeCfg.chapterModelID)
            if ret and cachedNodes then
                onNodeListReady(cachedNodes)
            else
                state.requestSerial = (state.requestSerial or 0) + 1
                local reqId = state.requestSerial
                waitForRebirthRequest(state, reqId, "tải danh sách ải Ác Mộng")
                local sent, sendErr = pcall(HttpRequest, "Nightmare", "GetNodeList", { nodeCfg.chapterModelID }, function(res)
                    if Bot.rebirthState ~= state or not state.active or state.pendingReqId ~= reqId then return end
                    state.pendingReqId = nil
                    if res and res.Status == 0 and type(res.Value) == "table" then
                        cache:writeBattleNodes(nodeCfg.chapterModelID, res.Value)
                        onNodeListReady(res.Value)
                    else
                        tryNode(idx + 1)
                    end
                end)
                if not sent then
                    tryNode(idx + 1)
                end
            end
        end

        tryNode(1)
        return
    end

    -- 3. Kích hoạt nhanh 4 ô khi đã đủ nguyên liệu (sau đó sẽ tự dừng ở vòng kế tiếp vì đã tới lúc tăng bậc)
    if canOneKey then
        state.requestSerial = (state.requestSerial or 0) + 1
        local reqId = state.requestSerial
        waitForRebirthRequest(state, reqId, "kích hoạt nguyên liệu")
        local ok, err = pcall(HttpRequest, "RebornInfo", "ComposeAndActivateForOneKey", { targetHero.Id }, function(event)
            if Bot.rebirthState ~= state or not state.active or state.pendingReqId ~= reqId then return end
            state.pendingReqId = nil
            if event and event.Status == 0 and type(event.Value) == "table" then
                targetHero.RebornId = event.Value.RebornId or targetHero.RebornId
                targetHero.RebornStepInfo = event.Value.RebornStepInfo or targetHero.RebornStepInfo
                pcall(function() NetworkResData:modifyHeroItem(targetHero) end)
                Bot.log("Chuyển Sinh [%s]: đã kích hoạt đủ 4 ô nguyên liệu!", heroName)
                Bot.delay(0.2, function() runRebirthStep(state) end)
            else
                finishRebirthAuto(state, string.format("[%s] kích hoạt nguyên liệu thất bại (Status=%s)", heroName, tostring(event and event.Status)))
            end
        end)
        if not ok then finishRebirthAuto(state, "gửi yêu cầu kích hoạt lỗi: " .. tostring(err)) end
        return
    end
end

function Bot.startAutoRebirthForHero(targetHeroId)
    if Bot.rebirthBusy or Bot.rebirthState then
        Bot.stopAutoRebirth("người dùng yêu cầu dừng")
        return
    end
    if Bot.dailyBusy or Bot.rewardBusy or Bot.arenaBusy or Bot.xzyyAuto
        or Bot.fragmentSweepBusy or Bot.normalSweepBusy or Bot.battleBusy
        or Bot.exploreBusy or Bot.lightenStarBusy then
        Bot.log("Đang có tác vụ khác, không thể bắt đầu Auto Chuyển Sinh")
        return
    end
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() or Bot.inGuide() then
        Bot.log("Auto Chuyển Sinh: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end

    local cfgOk, cfgErr = pcall(function()
        require("Config.RebornLvModel")
        require("Config.RebornSlotRelation")
        require("Config.RebornGoodsModel")
        require("Config.NightmareConfig")
        require("Config.NightmareNodeModel")
        require("Config.NightmareNodeDropModel")
        require("Config.BattleNodeModel")
        require("Config.HeroModel")
    end)
    if not cfgOk then
        Bot.log("Auto Chuyển Sinh: tải cấu hình thất bại (%s)", tostring(cfgErr))
        return
    end

    local cacheOk, cache = pcall(require, "Adventure.NightmareDataCache")
    if not cacheOk or type(cache) ~= "table" then
        Bot.log("Auto Chuyển Sinh: không tải được NightmareDataCache")
        return
    end

    local initialName = ""
    if targetHeroId then
        local h = NetworkResData:getHero(targetHeroId)
        if h then initialName = getHeroDisplayName(h) end
    end

    local state = {
        active = true,
        targetHeroId = targetHeroId, -- nil = chạy lần lượt cả đội, có ID = chỉ chạy nhân vật đó
        currentHeroName = initialName,
        sweepsDone = 0,
        requestSerial = 0,
    }
    Bot.rebirthState = state
    Bot.rebirthBusy = true
    pcall(Bot.refreshPanelButtons)
    pcall(updateRebirthButtonLabel)

    if initialName ~= "" then
        Bot.log("Auto Chuyển Sinh: bắt đầu quét nguyên liệu cho [%s] (sẽ dừng khi tới lúc tăng bậc)...", initialName)
    else
        Bot.log("Auto Chuyển Sinh: bắt đầu quét nguyên liệu cho đội hình (sẽ dừng khi tới lúc tăng bậc)...")
    end

    local inited = cache:init()
    if inited and cache:readChapterList() then
        runRebirthStep(state)
        return
    end

    state.requestSerial = 1
    waitForRebirthRequest(state, 1, "tải dữ liệu Phó bản Ác Mộng")
    local ok, err = pcall(HttpRequest, "Nightmare", "GetNightmareInfo", { 1, 1 }, function(result)
        if Bot.rebirthState ~= state or not state.active or state.pendingReqId ~= 1 then return end
        state.pendingReqId = nil
        if result and result.Status == 0 and type(result.Value) == "table" then
            cache:writeBattleInfo(result.Value.NightmareInfo)
            cache:writeChapterList(result.Value.ChapterList)
            runRebirthStep(state)
        else
            finishRebirthAuto(state, "lỗi tải dữ liệu Phó bản Ác Mộng (Status=" .. tostring(result and result.Status) .. ")")
        end
    end)
    if not ok then
        finishRebirthAuto(state, "gửi GetNightmareInfo lỗi: " .. tostring(err))
    end
end

-- Bảng chọn nhân vật trong đội hình để Auto Chuyển Sinh
function Bot.openRebirthHeroSelector()
    if Bot.rebirthBusy or Bot.rebirthState then
        Bot.stopAutoRebirth("người dùng yêu cầu dừng")
        return
    end

    pcall(function() require("Config.HeroModel") end)
    local heroes = getFormationHeroesForRebirth(nil)
    if #heroes == 0 then
        Bot.log("Auto Chuyển Sinh: không tìm thấy nhân vật nào trong đội hình")
        return
    end

    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then
        Bot.startAutoRebirthForHero(nil)
        return
    end
    if Bot.confirmDim and not tolua.isnull(Bot.confirmDim) then
        pcall(function() Bot.confirmDim:removeFromParent() end)
    end

    local W = 540
    local rowH = 54
    local H = math.max(320, 175 + (#heroes + 1) * rowH)

    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 175))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(cc.Director:getInstance():getWinSize()) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 250)
    Bot.confirmDim = dim

    local function closeSelector()
        if Bot.confirmDim and not tolua.isnull(Bot.confirmDim) then
            pcall(function() Bot.confirmDim:removeFromParent() end)
        end
        Bot.confirmDim = nil
    end

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition((display.width - W) / 2, (display.height - H) / 2)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local titleLabel = ui.newLabel({
        text = "Chọn Nhân Vật Auto Chuyển Sinh",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 26,
        color = ColorList and ColorList.ccGold or cc.c3b(0, 0, 0),
        needOutLine = true,
        x = W / 2,
        y = H - 38,
    })
    if titleLabel then bg:addChild(titleLabel, 2) end

    local subLabel = ui.newLabel({
        text = "Quét nguyên liệu tốn VIT & tự dừng khi đủ 4 ô tăng bậc",
        font = "Arial",
        size = 17,
        color = cc.c3b(40, 40, 40),
        x = W / 2,
        y = H - 68,
    })
    if subLabel then bg:addChild(subLabel, 2) end

    local startY = H - 112
    -- Nút chạy cho từng nhân vật trong đội
    for idx, hero in ipairs(heroes) do
        local hName = getHeroDisplayName(hero)
        local tierStr = formatRebornTierLabel(hero.RebornId)
        local btnText = string.format("%d. %s (%s)", idx, hName, tierStr)
        local heroIdCopy = hero.Id

        local hBtn = ui.newButton({
            normalImage = "c_7.png",
            text = btnText,
            fontSize = 20,
            needOutLine = true,
            position = cc.p(W / 2, startY - (idx - 1) * rowH),
            scale = 0.78,
            clickAction = function()
                closeSelector()
                Bot.startAutoRebirthForHero(heroIdCopy)
            end,
        })
        if hBtn then
            hBtn:setTitleColor(cc.c3b(255, 240, 170))
            bg:addChild(hBtn, 2)
        end
    end

    -- Nút chạy tất cả tướng trong đội
    local allBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Chạy lần lượt cả đội hình",
        fontSize = 20,
        needOutLine = true,
        position = cc.p(W / 2, startY - #heroes * rowH),
        scale = 0.78,
        clickAction = function()
            closeSelector()
            Bot.startAutoRebirthForHero(nil)
        end,
    })
    if allBtn then
        allBtn:setTitleColor(cc.c3b(120, 255, 120))
        bg:addChild(allBtn, 2)
    end

    -- Nút đóng
    local closeBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Đóng",
        fontSize = 20,
        needOutLine = true,
        position = cc.p(W / 2, 42),
        scale = 0.72,
        clickAction = function()
            closeSelector()
        end,
    })
    if closeBtn then
        closeBtn:setTitleColor(cc.c3b(255, 150, 150))
        bg:addChild(closeBtn, 2)
    end
end

-- ============================================================
-- Danh sách 21 gói từ ShopVipGiftModel (VIP 0 -> VIP 20)
Bot.VIP_GIFT_LIST = {
    { vip = 0,  id = 16010001, price = 54 },
    { vip = 1,  id = 16010002, price = 174 },
    { vip = 2,  id = 16010003, price = 294 },
    { vip = 3,  id = 16010004, price = 594 },
    { vip = 4,  id = 16010005, price = 894 },
    { vip = 5,  id = 16010006, price = 1494 },
    { vip = 6,  id = 16010007, price = 2064 },
    { vip = 7,  id = 16010008, price = 2664 },
    { vip = 8,  id = 16010009, price = 5664 },
    { vip = 9,  id = 16010010, price = 7464 },
    { vip = 10, id = 16010011, price = 9864 },
    { vip = 11, id = 16010012, price = 11964 },
    { vip = 12, id = 16010013, price = 16764 },
    { vip = 13, id = 16010014, price = 17364 },
    { vip = 14, id = 16010015, price = 17964 },
    { vip = 15, id = 16010016, price = 19464 },
    { vip = 16, id = 16010017, price = 20964 },
    { vip = 17, id = 16010018, price = 22464 },
    { vip = 18, id = 16010019, price = 23964 },
    { vip = 19, id = 16010020, price = 26664 },
    { vip = 20, id = 16010021, price = 29664 },
}
Bot.selectedVipGiftIdx = 1 -- Mặc định chọn VIP 0 (16010001)

function Bot.cycleSelectedVipGift()
    Bot.selectedVipGiftIdx = (Bot.selectedVipGiftIdx % #Bot.VIP_GIFT_LIST) + 1
    pcall(Bot.refreshPanelButtons)
    local item = Bot.VIP_GIFT_LIST[Bot.selectedVipGiftIdx]
    Bot.log("Đã chọn gói test: VIP %d (ID=%d, Giá=%d KC)", item.vip, item.id, item.price)
end

function Bot.testBuySelectedVipGift()
    if type(HttpRequest) ~= "function" or not Bot.playerInfo() then
        Bot.log("Test VIP Gift: HttpRequest chưa sẵn sàng hoặc chưa đăng nhập")
        return
    end
    local item = Bot.VIP_GIFT_LIST[Bot.selectedVipGiftIdx] or Bot.VIP_GIFT_LIST[1]
    Bot.log("[TEST-VIP] Gửi lệnh mua lại gói VIP %d: GoodsModelId=%d (Giá=%d KC)",
        item.vip, item.id, item.price)

    pcall(HttpRequest, "ShopGift", "BuyGift", { item.id, 1 }, function(res)
        Bot.log("[TEST-VIP] Kết quả VIP %d (%d) -> Status=%s | Value=%s",
            item.vip, item.id,
            tostring(res and res.Status),
            encodeJson(res and res.Value) or tostring(res and res.Value))
    end)
end
local XZYY_INFO_PARAM = { 1, 1, 1, 1 }
-- ============================================================
-- Auto Mộ Thần Binh (XZYY / 神兵地穴, module ePracticeBloodyDemonDomain)
local function xzyyTargetStars()
    local t = tonumber(Bot.config and Bot.config.xzyyStars) or 3
    if t ~= 6 and t ~= 9 then t = 3 end
    return t
end

local function xzyyDifficulty()
    return math.max(1, math.min(3, math.ceil(xzyyTargetStars() / 3)))
end
Bot.getXzyyTargetStars = xzyyTargetStars
Bot.getXzyyDifficulty = xzyyDifficulty

local BATTLE_SPEED_MAX = 10
local function battleSpeedValue()
    local cfg = Bot.config or {}
    local s = tonumber(cfg.battleSpeed) or tonumber(cfg.xzyySpeed) or 3
    s = math.floor(s + 0.5)
    if s < 1 then s = 1 elseif s > BATTLE_SPEED_MAX then s = BATTLE_SPEED_MAX end
    return s
end
Bot.getBattleSpeed = battleSpeedValue

function Bot.applyBattleSpeed()
    local s = battleSpeedValue()
    _G.__INU_BATTLE_SPEED = s
    pcall(function()
        if LocalData then
            if type(LocalData.setBattleSpeed) == "function" then LocalData:setBattleSpeed(math.min(3, s)) end
            if type(LocalData.setBattleAuto) == "function" then LocalData:setBattleAuto(true) end
        end
    end)
    pcall(function()
        if BattleData and BattleData.game and BattleData.stage then
            BattleData.game.speed = s
            if type(BattleData.updateSpeed) == "function" then BattleData:updateSpeed() end
        end
    end)
end

function Bot.cycleBattleSpeed()
    local cur = battleSpeedValue()
    local nxt = cur + 1
    if nxt > BATTLE_SPEED_MAX then nxt = 1 end
    Bot.config.battleSpeed = nxt
    Bot.saveConfig()
    pcall(Bot.applyBattleSpeed)
    Bot.log("Tốc độ trận (mọi màn): x%d", nxt)
end
Bot.cycleXzyySpeed = Bot.cycleBattleSpeed

function Bot.toggleAutoXzyy()
    if Bot.xzyyAuto then
        Bot.stopAutoXzyy("người dùng dừng")
    else
        Bot.startAutoXzyy()
    end
    pcall(Bot.refreshPanelButtons)
    pcall(Bot.refreshXzyyPanel)
    pcall(Bot.updateXzyyUi)
end

function Bot.startAutoXzyy()
    if Bot.fragmentSweepBusy or Bot.normalSweepBusy then
        Bot.log("Đang quét ải, không thể bắt đầu Mộ Thần Binh")
        return
    end
    if type(HttpRequest) ~= "function" then Bot.log("HttpRequest chưa sẵn sàng"); return end
    if not Bot.playerInfo() then Bot.log("Chưa đăng nhập"); return end
    if Bot.inGuide() then Bot.log("Đang trong hướng dẫn, không chạy Mộ Thần Binh"); return end
    local okOpen, isOpen = pcall(function()
        if ModuleSub and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function" then
            return NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeBloodyDemonDomain)
        end
        return true
    end)
    if okOpen and isOpen == false then Bot.log("Mộ Thần Binh chưa mở khóa"); return end
    if Bot.xzyyAuto then return end
    Bot.xzyyAuto = true
    pcall(Bot.applyBattleSpeed)
    Bot.xzyyBusy = false
    Bot.xzyyInBattle = false
    Bot.xzyyFail = 0
    Bot.xzyyLastKey = nil
    Bot.xzyyWins = 0
    Bot.xzyyLosses = 0
    Bot.xzyyResets = 0
    Bot.xzyyTimeouts = 0
    Bot.xzyyState = { floor = 0, idx = 0, total = 0, stars = {}, target = xzyyTargetStars(), wins = 0, losses = 0, resets = 0 }
    Bot.log("Bắt đầu Auto Mộ Thần Binh (mục tiêu %d★ ~ %d KC, độ khó %d)",
        xzyyTargetStars(),
        xzyyTargetStars() == 3 and 50 or (xzyyTargetStars() == 6 and 75 or 125),
        xzyyDifficulty())
    pcall(Bot.refreshPanelButtons)
    pcall(Bot.refreshXzyyPanel)
    pcall(Bot.updateXzyyUi)
    Bot.delay(0.3, Bot.xzyyStep)
end

function Bot.stopAutoXzyy(reason, suppressNavigation)
    local was = Bot.xzyyAuto
    Bot.xzyyAuto = false
    Bot.xzyyBusy = false
    pcall(Bot.applyBattleSpeed)
    if was then Bot.log("Dừng Auto Mộ Thần Binh: %s", tostring(reason or "")) end
    pcall(Bot.refreshPanelButtons)
    pcall(Bot.refreshXzyyPanel)
    pcall(Bot.updateXzyyUi)
    if not suppressNavigation and not Bot.xzyyInBattle and Bot.playerInfo() and not Bot.inGuide() then
        pcall(function()
            game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2)
        end)
    end
end

function Bot.xzyyPickTarget(nodes)
    local best
    for _, n in ipairs(nodes or {}) do
        if (n.StarCount or 0) == 0 then
            if not best or (n.Id or 0) < (best.Id or 0) then best = n end
        end
    end
    if best then return best.Id end
    return nil
end

function Bot.xzyyCanUseOneKeyMax(info, nodes)
    if not (ModuleSub and ModuleSub.ePracticeOneKeyBDD
        and NetworkResData and type(NetworkResData.modulePlayerIsOpen) == "function") then
        return false
    end
    local ok, isOpen = pcall(function()
        return NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeOneKeyBDD)
    end)
    if not ok then
        Bot.log("Mộ Thần Binh: kiểm tra mở khóa một-key lỗi: %s", tostring(isOpen))
        return false
    end
    if not isOpen then return false end

    local floor
    for _, node in ipairs(nodes or {}) do
        if (node.StarCount or 0) == 0 then
            floor = math.floor((node.Id or 0) / 100 - 10)
            break
        end
    end
    if not floor and nodes and nodes[1] then
        floor = math.floor((nodes[1].Id or 0) / 100 - 10)
    end
    local maxThreeFloor = tonumber(info and info.MaxThreeFloor)
    return floor ~= nil and maxThreeFloor ~= nil and maxThreeFloor >= floor + 10
end

function Bot.setXzyyStatus(nodes)
    local floor, idx, total = 0, 0, 0
    local stars = {}
    for _, n in ipairs(nodes or {}) do
        local s = n.StarCount or 0
        stars[#stars + 1] = s
        total = total + s
        if s == 0 and floor == 0 then
            floor = math.floor((n.Id or 0) / 100 - 10)
            idx = (n.Id or 0) % 10
        end
    end
    if floor == 0 and nodes and #nodes > 0 then
        floor = math.floor((nodes[1].Id or 0) / 100 - 10)
        idx = (nodes[1].Id or 0) % 10
    end
    Bot.xzyyState = {
        floor = floor, idx = idx, total = total, stars = stars,
        target = xzyyTargetStars(),
        wins = Bot.xzyyWins or 0, losses = Bot.xzyyLosses or 0, resets = Bot.xzyyResets or 0,
    }
    pcall(Bot.updateXzyyUi)
end

function Bot.updateXzyyUi()
    local st = Bot.xzyyState
    if not st then return end
    local starStr = table.concat(st.stars or {}, ",")
    if Bot.xzyyStatusLabel and not tolua.isnull(Bot.xzyyStatusLabel) then
        local s = string.format(
            "Tầng %d  •  Màn %d/3\nSao mỗi màn: [%s]   Tổng %d/%d\nMục tiêu: %d★  •  Thắng %d / Thua %d / Reset %d",
            st.floor or 0, st.idx or 0, starStr,
            st.total or 0, st.target or 3,
            st.target or 3, st.wins or 0, st.losses or 0, st.resets or 0)
        pcall(function() Bot.xzyyStatusLabel:setString(s) end)
    end
    if Bot.miniStatus and not tolua.isnull(Bot.miniStatus) then
        if Bot.xzyyAuto then
            pcall(function()
                Bot.miniStatus:setVisible(true)
                Bot.miniStatus:setString(string.format("Tầng %d • Màn %d/3", st.floor or 0, st.idx or 0))
            end)
        else
            pcall(function() Bot.miniStatus:setVisible(false) end)
        end
    end
end

function Bot.xzyyStep()
    if not Bot.xzyyAuto then return end
    if Bot.xzyyBusy then return end
    if type(HttpRequest) ~= "function" then return end
    if not Bot.playerInfo() then Bot.stopAutoXzyy("chưa đăng nhập"); return end
    if Bot.inGuide() then Bot.delay(2.0, Bot.xzyyStep); return end
    Bot.xzyyBusy = true
    HttpRequest("BddInfo", "Info", XZYY_INFO_PARAM, function(res)
        if not Bot.xzyyAuto then Bot.xzyyBusy = false; return end
        if not (res and res.Status == 0 and res.Value and res.Value.Info) then
            Bot.xzyyBusy = false
            Bot.stopAutoXzyy("không tải được dữ liệu")
            return
        end
        local V = res.Value
        local info = V.Info
        local nodes = V.NodeInfo or {}
        pcall(Bot.setXzyyStatus, nodes)
        local function cont(d) Bot.xzyyBusy = false; Bot.delay(d or 0.4, Bot.xzyyStep) end

        if info.NeedDrawReward then
            Bot.xzyyClaimReward(info, nodes, function(ok)
                if ok then
                    cont(0.4)
                else
                    Bot.xzyyBusy = false
                    Bot.stopAutoXzyy("nhận thưởng thất bại")
                end
            end)
            return
        end
        if info.NeedSelectBuff then
            Bot.xzyySelectBuff(info, function(ok)
                if ok then cont(0.4) else Bot.xzyyBusy = false; Bot.stopAutoXzyy("không chọn được buff") end
            end)
            return
        end
        if info.NeedReset then
            if Bot.config and Bot.config.xzyyReset then
                Bot.xzyyBusy = false
                Bot.log("Mộ Thần Binh: hoàn thành lượt, tự reset...")
                Bot.xzyyDoReset(function(ok)
                    if ok then Bot.delay(0.6, Bot.xzyyStep) else Bot.stopAutoXzyy("reset lỗi") end
                end)
            else
                Bot.xzyyBusy = false
                Bot.stopAutoXzyy("đã hoàn thành lượt, cần reset")
            end
            return
        end
        if Bot.xzyyCanUseOneKeyMax(info, nodes) then
            Bot.log("Mộ Thần Binh: bỏ giao tranh, dùng một-key thông quan tối đa...")
            local requestOk, requestErr = pcall(HttpRequest, "BddInfo", "OneKeyMax", {}, function(response)
                if not Bot.xzyyAuto then Bot.xzyyBusy = false; return end
                local value = response and response.Value
                if not (response and response.Status == 0 and type(value) == "table"
                    and type(value.Info) == "table" and type(value.NodeInfo) == "table") then
                    Bot.xzyyBusy = false
                    Bot.log("Mộ Thần Binh: một-key thông quan lỗi (Status=%s)",
                        tostring(response and response.Status))
                    Bot.stopAutoXzyy("một-key thông quan thất bại")
                    return
                end
                pcall(Bot.setXzyyStatus, value.NodeInfo)
                cont(0.6)
            end)
            if not requestOk then
                Bot.xzyyBusy = false
                Bot.log("Mộ Thần Binh: gửi một-key thông quan lỗi: %s", tostring(requestErr))
                Bot.stopAutoXzyy("không gửi được một-key thông quan")
            end
            return
        end
        local nodeId = Bot.xzyyPickTarget(nodes)
        if not nodeId then
            Bot.xzyyBusy = false
            Bot.stopAutoXzyy("không còn màn để đánh")
            return
        end
        local diff = xzyyDifficulty()
        local key = tostring(nodeId) .. ":" .. tostring(diff)
        if Bot.xzyyLastKey == key then
            Bot.xzyyFail = (Bot.xzyyFail or 0) + 1
        else
            Bot.xzyyLastKey = key
            Bot.xzyyFail = 0
        end
        if (Bot.xzyyFail or 0) >= 4 then
            Bot.xzyyBusy = false
            Bot.stopAutoXzyy("thua liên tiếp")
            return
        end
        Bot.xzyyBusy = false
        Bot.xzyyChallenge(nodeId, diff, function()
            Bot.delay(0.5, Bot.xzyyStep)
        end)
    end)
end

function Bot.xzyyDoReset(done)
    Bot.log("Mộ Thần Binh: gửi Reset...")
    HttpRequest("BddInfo", "Reset", {}, function(r)
        if r and r.Status == 0 then
            Bot.xzyyResets = (Bot.xzyyResets or 0) + 1
            Bot.log("Mộ Thần Binh: reset xong (lần %d)", Bot.xzyyResets)
            pcall(Bot.setXzyyStatus, {})
            done(true)
        else
            Bot.log("Mộ Thần Binh: reset lỗi (Status=%s)", tostring(r and r.Status))
            done(false)
        end
    end)
end

local function xzyyResultFailure(err)
    Bot.log("Mộ Thần Binh: lỗi xử lý kết quả trận: %s", tostring(err))
    Bot.xzyyInBattle = false
    Bot.xzyyBattleToken = nil
    local ok, navErr = pcall(function()
        if Bot.xzyyAuto then
            Bot.stopAutoXzyy("lỗi xử lý kết quả trận")
        else
            game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2)
        end
    end)
    if not ok then
        Bot.log("Mộ Thần Binh: không thể khôi phục sau lỗi kết quả: %s", tostring(navErr))
    end
end

function Bot.xzyyChallenge(nodeId, difficulty, onDone)
    local okReq = pcall(function()
        local cache = require("Adventure.BattleDataCache")
        HttpRequest("BddInfo", "GetFightInfo", { nodeId, difficulty }, function(res)
            if not Bot.xzyyAuto then Bot.xzyyInBattle = false; return end
            if not (res and res.Status == 0 and res.Value and res.Value.FightInfo) then
                Bot.log("Mộ Thần Binh: GetFightInfo lỗi (Status=%s)", tostring(res and res.Status))
                if onDone then onDone(false) end
                return
            end
            cache:setXZYYData({ NodeId = nodeId, Nandu = difficulty })
            local display
            pcall(function() display = getBattleDisplayInfo(BattleType.eXZYY, false) end)
            display = display or {}
            display.skip = display.skip or { display = false }
            display.skip.display = true
            display.tuoguan = display.tuoguan or { display = true }
            display.tuoguan.state = 2
            display.skill = display.skill or { state = true }
            local okBattle = pcall(function()
                require("ComBattle.BattleEntry"):startBattle({
                    data = res.Value.FightInfo,
                    skip = display.skip,
                    tuoguan = display.tuoguan,
                    skill = display.skill,
                    mapId = "rongyan",
                    callback = function(resultTable)
                        local okCallback, callbackErr = pcall(
                            Bot.xzyyOnBattleEnd, nodeId, difficulty, resultTable, onDone)
                        if not okCallback then xzyyResultFailure(callbackErr) end
                    end,
                })
            end)
            if not okBattle then
                Bot.log("Mộ Thần Binh: startBattle lỗi")
                Bot.xzyyInBattle = false
                if onDone then onDone(false) end
            else
                Bot.xzyyInBattle = true
                Bot.xzyyBattleSeq = (Bot.xzyyBattleSeq or 0) + 1
                Bot.xzyyBattleToken = Bot.xzyyBattleSeq
                local tk = Bot.xzyyBattleToken
                Bot.xzyySkipAttempted = false
                Bot.xzyyScheduleAutoSkip(tk, display.skip)
                Bot.delay(90, function()
                    if Bot.xzyyAuto and Bot.xzyyInBattle and Bot.xzyyBattleToken == tk then
                        Bot.xzyyTimeouts = (Bot.xzyyTimeouts or 0) + 1
                        Bot.log("Mộ Thần Binh: trận treo tải quá lâu, tự khôi phục (%d)", Bot.xzyyTimeouts)
                        Bot.xzyyInBattle = false
                        Bot.xzyyBattleToken = nil
                        if Bot.xzyyTimeouts >= 3 then
                            Bot.xzyyTimeouts = 0
                            Bot.stopAutoXzyy("trận treo nhiều lần")
                            return
                        end
                        pcall(function()
                            game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2)
                        end)
                        Bot.delay(1.0, Bot.xzyyStep)
                    end
                end)
            end
        end)
    end)
    if not okReq and onDone then onDone(false) end
end

function Bot.xzyyScheduleAutoSkip(token, skipInfo)
    local function checkSkip()
        if not Bot.xzyyAuto or not Bot.xzyyInBattle
            or Bot.xzyyBattleToken ~= token or Bot.xzyySkipAttempted then
            return
        end

        local battle = BattleData and BattleData.battle
        local stage = BattleData and BattleData.stage
        local battleLayer = battle and battle.layer
        local uiLayer = battleLayer and battleLayer.uiLayer
        local skipButton = uiLayer and uiLayer.btnSkip
        if not (battle and battle.params and stage and skipButton and not tolua.isnull(skipButton)) then
            Bot.delay(0.25, checkSkip)
            return
        end
        if battle.params.data and battle.params.data.guider then
            Bot.xzyySkipAttempted = true
            Bot.log("Mộ Thần Binh: không tự skip trận hướng dẫn")
            return
        end

        local round = tonumber(stage.round) or 1
        local allowed = false
        if skipInfo and type(skipInfo.func) == "function" then
            local ok, value = pcall(skipInfo.func, round)
            allowed = ok and value == true
        end
        local enabled = false
        pcall(function() enabled = skipButton:isTouchEnabled() end)
        if not allowed or not enabled then
            Bot.delay(0.25, checkSkip)
            return
        end

        Bot.xzyySkipAttempted = true
        Bot.delay(0.05, function()
            if not Bot.xzyyAuto or not Bot.xzyyInBattle
                or Bot.xzyyBattleToken ~= token then
                return
            end

            local currentStage = BattleData and BattleData.stage
            if not currentStage or currentStage.skipFlag then return end
            local currentBattle = BattleData and BattleData.battle
            if currentBattle and currentBattle.params and currentBattle.params.data
                and currentBattle.params.data.guider then
                return
            end
            local currentRound = tonumber(currentStage.round) or round
            local stillAllowed = false
            if skipInfo and type(skipInfo.func) == "function" then
                local ok, value = pcall(skipInfo.func, currentRound)
                stillAllowed = ok and value == true
            end
            local currentButton = currentBattle and currentBattle.layer
                and currentBattle.layer.uiLayer and currentBattle.layer.uiLayer.btnSkip
            local enabledNow = false
            if currentButton and not tolua.isnull(currentButton) then
                pcall(function() enabledNow = currentButton:isTouchEnabled() end)
            end
            if not stillAllowed or not enabledNow then
                Bot.xzyySkipAttempted = false
                Bot.delay(0.25, checkSkip)
                return
            end

            local ok, err = pcall(function()
                require("ComBattle.BattleProcess"):onSkipBattle()
            end)
            if ok then
                Bot.log("Mộ Thần Binh: tự gọi luồng skip ở hiệp %d", currentRound)
            else
                Bot.log("Mộ Thần Binh: gọi luồng skip lỗi: %s", tostring(err))
            end
        end)
    end
    Bot.delay(0.25, checkSkip)
end

function Bot.xzyyOnBattleEnd(nodeId, difficulty, R, onDone)
    R = R or {}
    Bot.xzyyInBattle = false
    Bot.xzyyBattleToken = nil
    Bot.xzyyTimeouts = 0
    if R.result == true then
        Bot.xzyyWins = (Bot.xzyyWins or 0) + 1
    elseif R.result == false then
        Bot.xzyyLosses = (Bot.xzyyLosses or 0) + 1
    end
    local function handleResponse(res)
        if res and res.Status == 0 then
            Bot.log("Mộ Thần Binh: màn %s (độ khó %s) %s", tostring(nodeId), tostring(difficulty),
                R.result == true and "THẮNG" or (R.result == false and "THUA" or "xong"))
        else
            Bot.log("Mộ Thần Binh: gửi kết quả lỗi (Status=%s)", tostring(res and res.Status))
            if Bot.xzyyAuto then
                Bot.stopAutoXzyy("không gửi được kết quả trận")
            else
                pcall(function()
                    game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2)
                end)
            end
            return
        end
        if Bot.xzyyAuto then
            if onDone then onDone() end
        else
            pcall(function()
                game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2)
            end)
        end
    end
    local function safeHandleResponse(res)
        local okResponse, responseErr = pcall(handleResponse, res)
        if not okResponse then xzyyResultFailure(responseErr) end
    end
    local okRequest, requestErr = pcall(
        HttpRequest, "BddInfo", "Fight",
        { nodeId, difficulty, R.result, R.data, R.optional }, safeHandleResponse)
    if not okRequest then xzyyResultFailure(requestErr) end
end

function Bot.xzyySelectBuff(info, done)
    HttpRequest("BddInfo", "GetBuffs", {}, function(res)
        if not (res and res.Status == 0) then done(false); return end
        local list = type(res.Value) == "table" and res.Value or {}
        local can = tonumber(info and info.CanUseStarCount) or 0
        local pick, pickNeed
        for _, b in ipairs(list) do
            local id = type(b) == "table" and tonumber(b.Id)
            local need = type(b) == "table" and tonumber(b.NeedStars)
            if id and need and need <= can then
                if not pick or need > pickNeed then pick = b; pickNeed = need end
            end
        end
        if not pick then
            Bot.log("Mộ Thần Binh: không có buff hợp lệ trong %d sao khả dụng", can)
            done(false)
            return
        end
        HttpRequest("BddInfo", "SelectBuff", { pick.Id }, function(r)
            Bot.log("Mộ Thần Binh: chọn buff %s (tốn %d sao) -> %s",
                tostring(pick.Id), pickNeed, tostring(r and r.Status))
            done(r and r.Status == 0)
        end)
    end)
end

function Bot.xzyyClaimReward(info, nodes, done)
    local nodeId, floor = 0, 0
    for _, v in ipairs(nodes or {}) do
        if (v.StarCount or 0) == 0 then
            nodeId = v.Id
            floor = math.floor((v.Id or 0) / 100 - 10)
            break
        end
    end
    if nodeId == 0 and nodes and #nodes > 0 then
        nodeId = nodes[1].Id
        floor = math.floor((nodeId or 0) / 100 - 10)
    end
    local floorModelID = floor + 9
    local lastStar = tonumber(info and info.BeforeFloorStarCount) or 0
    require("Config.BddRewardStarsRelation")
    local chosen
    for _, v in ipairs(BddRewardStarsRelation.items or {}) do
        if v.floorModelID == floorModelID and (lastStar - v.stars) < 3 and (lastStar - v.stars) >= 0 then
            chosen = v
        end
    end
    if not chosen then
        Bot.log("Mộ Thần Binh: không xác định được rương (floor %s)", tostring(floor))
        done(false)
        return
    end
    HttpRequest("BddInfo", "RewardBox", { floorModelID, chosen.stars }, function(r)
        Bot.log("Mộ Thần Binh: rương %s sao -> %s", tostring(chosen.stars), tostring(r and r.Status))
        done(r and r.Status == 0)
    end)
end

-- ============================================================
-- Floating UI
-- ============================================================
local PANEL_W, PANEL_H = 600, 800

function Bot.makeTab()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    local tab = ui.newButton({
        normalImage = "c_7.png",
        text = "BOT",
        fontSize = 26,
        needOutLine = true,
        scale = 0.6,
        clickAction = function()
            pcall(Bot.togglePanel)
        end,
    })
    if not tab then return end
    Bot.tab = tab
    Bot.root:addChild(tab, 100)

    -- local expTab = ui.newButton({
    --     normalImage = "c_7.png",
    --     text = "EXP 0 VIT",
    --     fontSize = 20,
    --     needOutLine = true,
    --     scale = 0.6,
    --     clickAction = function()
    --         pcall(Bot.runFreeExpClaims, "EXP miễn thể lực")
    --     end,
    -- })
    -- if expTab then
    --     Bot.expTab = expTab
    --     Bot.root:addChild(expTab, 100)
    -- end
end

function Bot.positionTab()
    if not Bot.tab or tolua.isnull(Bot.tab) then return end
    local top = (Adapter and Adapter.SafeTop) or display.height
    local left = (Adapter and Adapter.SafeLeft) or 0
    local w = Bot.tab:getContentSize().width * (Bot.tab:getScaleX() or 1)
    local h = Bot.tab:getContentSize().height * (Bot.tab:getScaleY() or 1)
    local x = left + w * 0.5 + 8
    local y = top - h * 0.5 - 8
    Bot.tab:setPosition(x, y)
    if Bot.expTab and not tolua.isnull(Bot.expTab) then
        local expH = Bot.expTab:getContentSize().height * (Bot.expTab:getScaleY() or 1)
        Bot.expTab:setPosition(x, y - (h + expH) * 0.5 - 4)
    end
end

function Bot.ensureRoot()
    local scene = runningScene()
    if not scene then return end
    if not Bot.root or tolua.isnull(Bot.root) then
        Bot.root = cc.Node:create()
        Bot.root:setPosition(0, 0)
        Bot.panel = nil
        Bot.panelBg = nil
        Bot.tab = nil
        Bot.expTab = nil
        Bot.logLabel = nil
        Bot.autoBtn = nil
        Bot.selectVipBtn = nil
        Bot.exploreBtn = nil -- Thêm dòng này
        Bot.speedBtn = nil
        Bot.rewardBtn = nil
        Bot.arenaBtn = nil
        Bot.fragmentSweepBtn = nil
        Bot.normalSweepBtn = nil
        Bot.auctionPanel = nil
        Bot.auctionPanelBg = nil
        Bot.auctionSettingsBtn = nil
        Bot.auctionVitPriceLabel = nil
        Bot.auctionStaPriceLabel = nil
        Bot.auctionVitBuyerLabel = nil
        Bot.auctionStaBuyerLabel = nil
        Bot.auctionTimeLabel = nil
        Bot.auctionStatusLabel = nil
        Bot.auctionFinalBuyInput = nil
        Bot.auctionFinalBuyApplyBtn = nil
        Bot.auctionBidMultiplierBtn = nil
        Bot.auctionVitBidBtn = nil
        Bot.auctionStaBidBtn = nil
        Bot.makeTab()
    end
    if Bot.root:getParent() ~= scene then
        pcall(function()
            if Bot.root:getParent() then Bot.root:removeFromParent() end
        end)
        pcall(function() scene:addChild(Bot.root, 99999) end)
    end
    Bot.positionTab()
end

function Bot.flushLog()
    if not (Bot.logLabel and not tolua.isnull(Bot.logLabel)) then return end
    local lines = {}
    local n = #Bot.logLines
    local from = math.max(1, n - 3)
    for i = from, n do lines[#lines + 1] = Bot.logLines[i] end
    pcall(function() Bot.logLabel:setString(table.concat(lines, "\n")) end)
end

function Bot.refreshAuctionPanelButtons()
    if Bot.auctionBidMultiplierBtn and not tolua.isnull(Bot.auctionBidMultiplierBtn) then
        Bot.auctionBidMultiplierBtn:setTitleText(auctionBidMultiplierTitle())
        Bot.auctionBidMultiplierBtn:setTitleColor(cc.c3b(0, 220, 0))
    end
    if Bot.auctionTargetBtn and not tolua.isnull(Bot.auctionTargetBtn) then
        local cur = (type(Bot.config.auctionTargets) == "table" and tonumber(Bot.config.auctionTargets[1])) or 6
        local label = AUCTION_TARGETS[cur] and AUCTION_TARGETS[cur].label or "Thuốc Thể Lực"
        Bot.auctionTargetBtn:setTitleText("Auto chốt: " .. label)
        Bot.auctionTargetBtn:setTitleColor(cc.c3b(255, 225, 115))
    end
end



function Bot.closeAuctionPanel()
    if Bot.auctionPanel and not tolua.isnull(Bot.auctionPanel) then
        pcall(function() Bot.auctionPanel:removeFromParent() end)
    end
    Bot.auctionPanel = nil
    Bot.auctionPanelBg = nil
    Bot.auctionVitPriceLabel = nil
    Bot.auctionStaPriceLabel = nil
    Bot.auctionVitBuyerLabel = nil
    Bot.auctionStaBuyerLabel = nil
    Bot.auctionTimeLabel = nil
    Bot.auctionStatusLabel = nil
    Bot.auctionFinalBuyInput = nil
    Bot.auctionFinalBuyApplyBtn = nil
    Bot.auctionBidMultiplierBtn = nil
    Bot.auctionVitBidBtn = nil
    Bot.auctionStaBidBtn = nil
    if (Bot.config and Bot.config.autoAuction) or Bot.auctionEntered then
        stopAuctionAutomation("đã tắt theo yêu cầu", false)
    end
end


function Bot.togglePanel()
    if Bot.panel and not tolua.isnull(Bot.panel) then
        Bot.closePanel()
    else
        Bot.openPanel()
    end
end

function Bot.closeXzyyPanel()
    if Bot.xzyyPanel and not tolua.isnull(Bot.xzyyPanel) then
        pcall(function() Bot.xzyyPanel:removeFromParent() end)
    end
    Bot.xzyyPanel = nil
    Bot.xzyyPanelBg = nil
    Bot.xzyyStatusLabel = nil
    Bot.xzyyStartBtn = nil
    Bot.xzyyModeBtn = nil
    Bot.xzyyResetBtn = nil
end

function Bot.cycleXzyyMode()
    local stars = tonumber(Bot.config.xzyyStars) or 3
    local order = { 3, 6, 9 }
    local idx = 1
    for i, v in ipairs(order) do if v == stars then idx = i end end
    stars = order[(idx % #order) + 1]
    Bot.config.xzyyStars = stars
    Bot.saveConfig()
    Bot.log("Mục tiêu Mộ Thần Binh: %d★ (độ khó %d)", stars, math.max(1, math.min(3, math.ceil(stars / 3))))
end

function Bot.refreshXzyyPanel()
    if Bot.xzyyStartBtn and not tolua.isnull(Bot.xzyyStartBtn) then
        if Bot.xzyyAuto then
            Bot.xzyyStartBtn:setTitleText("Dừng")
            Bot.xzyyStartBtn:setTitleColor(cc.c3b(255, 150, 150))
        else
            Bot.xzyyStartBtn:setTitleText("Bắt đầu auto")
            Bot.xzyyStartBtn:setTitleColor(cc.c3b(120, 255, 120))
        end
    end
    if Bot.xzyyModeBtn and not tolua.isnull(Bot.xzyyModeBtn) then
        local stars = tonumber(Bot.config.xzyyStars) or 3
        local kc = (stars == 3 and 50) or (stars == 6 and 75) or 125
        Bot.xzyyModeBtn:setTitleText(string.format("Mục tiêu: %d★ (%d KC)", stars, kc))
        Bot.xzyyModeBtn:setTitleColor(cc.c3b(255, 255, 255))
    end
    if Bot.xzyyResetBtn and not tolua.isnull(Bot.xzyyResetBtn) then
        if Bot.config.xzyyReset then
            Bot.xzyyResetBtn:setTitleText("Tự reset: BẬT")
            Bot.xzyyResetBtn:setTitleColor(cc.c3b(120, 255, 120))
        else
            Bot.xzyyResetBtn:setTitleText("Tự reset: TẮT")
            Bot.xzyyResetBtn:setTitleColor(cc.c3b(255, 150, 150))
        end
    end
   
end

function Bot.openXzyyPanel()
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    if Bot.xzyyPanel and not tolua.isnull(Bot.xzyyPanel) then return end

    local W, H = 520, 430
    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 150))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(cc.Director:getInstance():getWinSize()) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 210)

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition((display.width - W) / 2, (display.height - H) / 2)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local title = ui.newLabel({
        text = "MỘ THẦN BINH",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 30,
        color = ColorList and ColorList.ccGold or cc.c3b(255, 220, 120),
        needOutLine = true,
        x = W / 2,
        y = H - 40,
    })
    if title then bg:addChild(title, 2) end

    local close = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(W - 38, H - 38),
        scale = 0.8,
        clickAction = function() pcall(Bot.closeXzyyPanel) end,
    })
    if close then bg:addChild(close, 3) end

    Bot.xzyyStatusLabel = ui.newLabel({
        text = "—",
        font = "Arial",
        size = 19,
        color = cc.c3b(225, 235, 255),
        x = W / 2,
        y = H - 95,
        dimensions = cc.size(W - 40, 0),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if Bot.xzyyStatusLabel then
        Bot.xzyyStatusLabel:setAnchorPoint(0.5, 1)
        bg:addChild(Bot.xzyyStatusLabel, 2)
    end

    local function addBtn(text, cb, y)
        local b = ui.newButton({
            normalImage = "c_7.png",
            text = text,
            fontSize = 22,
            needOutLine = true,
            position = cc.p(W / 2, y),
            clickAction = function() pcall(cb) end,
        })
        if b then bg:addChild(b, 2) end
        return b
    end

    Bot.xzyyStartBtn = addBtn("", function() Bot.toggleAutoXzyy() end, 200)
    Bot.xzyyModeBtn = addBtn("", function() Bot.cycleXzyyMode(); Bot.refreshXzyyPanel() end, 130)
    Bot.xzyyResetBtn = addBtn("", function()
        Bot.config.xzyyReset = not Bot.config.xzyyReset
        Bot.saveConfig()
        Bot.refreshXzyyPanel()
        Bot.log("Tự reset Mộ Thần Binh: %s", Bot.config.xzyyReset and "BẬT" or "TẮT")
    end, 60)

    Bot.xzyyPanel = dim
    Bot.xzyyPanelBg = bg
    Bot.refreshXzyyPanel()
    pcall(Bot.updateXzyyUi)
end

function Bot.openAuctionPanel()
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    if Bot.auctionPanel and not tolua.isnull(Bot.auctionPanel) then return end

    local winSize = cc.Director:getInstance():getWinSize()
    local screenW = (winSize and winSize.width) or display.width
    local screenH = (winSize and winSize.height) or display.height
    local safeTop = (Adapter and Adapter.SafeTop) or screenH
    local safeBottom = (Adapter and Adapter.SafeBottom) or 0
    local safeLeft = (Adapter and Adapter.SafeLeft) or 0
    local safeRight = (Adapter and Adapter.SafeRight) or screenW

    local vMargin = 32
    local hMargin = 24
    local availW = math.max(320, (safeRight - safeLeft) - hMargin * 2)
    local availH = math.max(460, (safeTop - safeBottom) - vMargin * 2)

    local W = math.min(600, availW)
    local H = math.min(610, availH)
    local sx = W / 600
    local sy = H / 610

    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 170))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function() dim:setContentSize(winSize) end)
    dim:setTouchEnabled(true)
    pcall(function() dim:registerScriptTouchHandler(function() return true end) end)
    Bot.root:addChild(dim, 220)

    local centerX = (safeLeft + safeRight) * 0.5
    local centerY = (safeBottom + safeTop) * 0.5

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(W, H))
    bg:setPosition(centerX - W * 0.5, centerY - H * 0.5)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local title = ui.newLabel({
        text = "CHỐT QUÀ ĐẤU GIÁ",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = math.max(22, math.floor(30 * math.min(sx, sy))),
        color = ColorList and ColorList.ccGold or cc.c3b(255, 220, 120),
        needOutLine = true,
        x = W / 2,
        y = H - 42 * sy,
    })
    if title then bg:addChild(title, 2) end

    local close = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(W - 40 * sx, H - 40 * sy),
        scale = 0.8 * math.min(sx, sy),
        clickAction = function() pcall(Bot.closeAuctionPanel) end,
    })
    if close then bg:addChild(close, 3) end

    local cardH = math.max(48, math.floor(58 * sy))
    local function addPriceCard(y)
        local card = ccui.Layout:create()
        card:setAnchorPoint(0.5, 0.5)
        card:setContentSize(cc.size(W - 80 * sx, cardH))
        card:setPosition(W / 2, y)
        pcall(function()
            card:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
            card:setBackGroundColor(cc.c3b(20, 32, 52))
            card:setBackGroundColorOpacity(210)
        end)
        bg:addChild(card, 1)
        local priceLabel = ui.newLabel({
            text = "—",
            font = "Arial",
            size = 16,
            color = cc.c3b(225, 235, 255),
            x = W / 2,
            y = y + 13 * sy,
            dimensions = cc.size(W - 100 * sx, 24),
            align = ui.TEXT_ALIGN_CENTER,
        })
        local buyerLabel = ui.newLabel({
            text = "Người mua: —",
            font = "Arial",
            size = 16,
            color = cc.c3b(190, 205, 225),
            x = W / 2,
            y = y - 13 * sy,
            dimensions = cc.size(W - 100 * sx, 20),
            align = ui.TEXT_ALIGN_CENTER,
        })
        return priceLabel, buyerLabel
    end

    Bot.auctionVitPriceLabel, Bot.auctionVitBuyerLabel = addPriceCard(495 * sy)
    if Bot.auctionVitPriceLabel then bg:addChild(Bot.auctionVitPriceLabel, 2) end
    if Bot.auctionVitBuyerLabel then bg:addChild(Bot.auctionVitBuyerLabel, 2) end

    Bot.auctionStaPriceLabel, Bot.auctionStaBuyerLabel = addPriceCard(350 * sy)
    if Bot.auctionStaPriceLabel then bg:addChild(Bot.auctionStaPriceLabel, 2) end
    if Bot.auctionStaBuyerLabel then bg:addChild(Bot.auctionStaBuyerLabel, 2) end

    Bot.auctionTimeLabel = ui.newLabel({
        text = "Thời gian còn lại: —",
        font = "Arial",
        size = math.max(20, math.floor(28 * math.min(sx, sy))),
        color = cc.c3b(0, 220, 0),
        x = W / 2,
        y = 220 * sy,
        dimensions = cc.size(W - 50 * sx, 40),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if Bot.auctionTimeLabel then bg:addChild(Bot.auctionTimeLabel, 2) end

    Bot.auctionStatusLabel = ui.newLabel({
        text = "Mở bảng để cập nhật giá và thời gian",
        font = "Arial",
        size = 14,
        color = cc.c3b(0, 0, 0),
        x = W / 2,
        y = 182 * sy,
        dimensions = cc.size(W - 50 * sx, 24),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if Bot.auctionStatusLabel then bg:addChild(Bot.auctionStatusLabel, 2) end

    local function addAuctionButton(text, callback, y)
        local button = ui.newButton({
            normalImage = "c_7.png",
            text = text,
            fontSize = 21,
            needOutLine = true,
            position = cc.p(W / 2, y),
            scale = math.min(1, math.min(sx, sy)),
            clickAction = function() pcall(callback) end,
        })
        if button then bg:addChild(button, 2) end
        return button
    end

    Bot.auctionVitBidBtn = addAuctionButton("Chốt ngay: Thuốc Thể Lực",
        function() Bot.requestAuctionImmediateBid(6) end, 425 * sy)
    Bot.auctionStaBidBtn = addAuctionButton("Chốt ngay: Thuốc Hoạt Lực",
        function() Bot.requestAuctionImmediateBid(12) end, 280 * sy)

    Bot.auctionTargetBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "",
        fontSize = 16,
        needOutLine = true,
        size = cc.size(255 * sx, math.max(38, 48 * sy)),
        position = cc.p(W * 0.28, 125 * sy),
        clickAction = function() pcall(Bot.cycleAuctionTarget) end,
    })
    if Bot.auctionTargetBtn then
        bg:addChild(Bot.auctionTargetBtn, 2)
    end

    Bot.auctionBidMultiplierBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "",
        fontSize = 16,
        needOutLine = true,
        size = cc.size(255 * sx, math.max(38, 48 * sy)),
        position = cc.p(W * 0.72, 125 * sy),
        clickAction = function() pcall(Bot.cycleAuctionBidMultiplier) end,
    })
    if Bot.auctionBidMultiplierBtn then
        bg:addChild(Bot.auctionBidMultiplierBtn, 2)
    end

    local rowY = 55 * sy
    local finalBuyLabel = ui.newLabel({
        text = "Tự chốt (giây, 0=tắt):",
        font = "Arial",
        size = 15,
        color = cc.c3b(225, 235, 255),
        x = 170 * sx,
        y = rowY,
        dimensions = cc.size(190 * sx, 32),
        align = ui.TEXT_ALIGN_CENTER,
    })
    if finalBuyLabel then bg:addChild(finalBuyLabel, 2) end

    Bot.auctionFinalBuyInput = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(100 * sx, math.max(36, 44 * sy)),
        x = 310 * sx,
        y = rowY,
        fontSize = 22,
        fontColor = cc.c3b(0, 0, 0),
        placeHolder = "giây",
    })
    if Bot.auctionFinalBuyInput then
        Bot.auctionFinalBuyInput:setText(tostring(auctionFinalBuyWindow()))
        Bot.auctionFinalBuyInput:setPlaceHolder("giây")
        if Bot.auctionFinalBuyInput.setInputMode then
            Bot.auctionFinalBuyInput:setInputMode(cc.EDITBOX_INPUT_MODE_NUMERIC or 2)
        end
        if Bot.auctionFinalBuyInput.setMaxLength then
            Bot.auctionFinalBuyInput:setMaxLength(10)
        end
        bg:addChild(Bot.auctionFinalBuyInput, 2)
    end

    Bot.auctionFinalBuyApplyBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Áp dụng",
        fontSize = 18,
        needOutLine = true,
        size = cc.size(130 * sx, math.max(38, 48 * sy)),
        position = cc.p(455 * sx, rowY),
        clickAction = function()
            if Bot.auctionFinalBuyInput then
                Bot.setAuctionFinalBuyWindow(Bot.auctionFinalBuyInput:getText())
            end
        end,
    })
    if Bot.auctionFinalBuyApplyBtn then bg:addChild(Bot.auctionFinalBuyApplyBtn, 2) end

    Bot.auctionPanel = dim
    Bot.auctionPanelBg = bg
    Bot.auctionLastError = nil
    Bot.auctionManualStatus = nil
    Bot.auctionManualBidGoodsID = nil
    Bot.refreshAuctionPanelButtons()
    Bot.updateAuctionPanel()
    Bot.setAuctionAutomation(true)
end
    
Bot.panelPage = 1

local function getPanelPages()
    return {
        {
            {
                text = "Nhận NV ngày",
                onClick = function() Bot.runDaily("manual") end,
            },
            {
                text = "Hoàn thành tất cả",
                onClick = function() Bot.startCompleteAll() end,
            },
            {
                bind = function(btn)
                    Bot.autoBtn = btn
                    local on = Bot.config.autoDaily == true
                    btn:setTitleText(on and "Tự động NV: BẬT" or "Tự động NV: TẮT")
                    btn:setTitleColor(on and cc.c3b(120, 255, 120) or cc.c3b(255, 145, 145))
                end,
                onClick = function()
                    Bot.config.autoDaily = not Bot.config.autoDaily
                    Bot.saveConfig()
                    Bot.refreshPanelButtons()
                    Bot.log("Tự động NV: %s", Bot.config.autoDaily and "BẬT" or "TẮT")
                end,
            },
            {
                bind = function(btn)
                    Bot.rewardBtn = btn
                    local on = Bot.config.autoRewards == true
                    btn:setTitleText(on and "Tự nhận quà: BẬT" or "Tự nhận quà: TẮT")
                    btn:setTitleColor(on and cc.c3b(120, 255, 120) or cc.c3b(255, 145, 145))
                end,
                onClick = function()
                    Bot.config.autoRewards = not Bot.config.autoRewards
                    Bot.saveConfig()
                    Bot.refreshPanelButtons()
                    Bot.log("Tự nhận quà miễn phí: %s", Bot.config.autoRewards and "BẬT" or "TẮT")
                    if Bot.config.autoRewards then Bot.runRewardSweep("bật tự động") end
                end,
            },
            {
                text = "Quét quà ngay",
                onClick = function() Bot.runRewardSweep("quét thủ công") end,
            },
            {
                bind = function(btn)
                    Bot.arenaBtn = btn
                    local on = Bot.config.autoArena == true
                    btn:setTitleText(on and "Auto Đấu Trường: BẬT" or "Auto Đấu Trường: TẮT")
                    btn:setTitleColor(on and cc.c3b(255, 220, 110) or cc.c3b(240, 245, 255))
                end,
                onClick = function()
                    Bot.config.autoArena = not Bot.config.autoArena
                    Bot.saveConfig()
                    Bot.refreshPanelButtons()
                    Bot.log("Auto Đấu Trường (5 lượt, dùng thể lực): %s", Bot.config.autoArena and "BẬT" or "TẮT")
                    if Bot.config.autoArena then Bot.runArenaBatch("bật tự động") end
                end,
            },
            
            {
                bind = function(btn)
                    Bot.grabGreenBtn = btn
                    btn:setTitleText(Bot.grabGreenBusy and "Dừng Cày EXP (BV)" or "Cày EXP BV Xanh")
                    btn:setTitleColor(Bot.grabGreenBusy and cc.c3b(255, 145, 145) or cc.c3b(120, 255, 120))
                end,
                onClick = function()
                    if Bot.grabGreenBusy then
                        Bot.stopAutoGrabGreen("người dùng yêu cầu dừng")
                    else
                        Bot.startAutoGrabGreen()
                    end
                end,
            
        },
        },
        {
            {
                bind = function(btn)
                    Bot.fragmentSweepBtn = btn
                    local running = Bot.fragmentSweepBusy == true
                    btn:setTitleText(running and "Dừng quét mảnh" or "Quét mảnh")
                    btn:setTitleColor(running and cc.c3b(255, 145, 145) or cc.c3b(120, 255, 120))
                end,
                onClick = function()
                    if Bot.fragmentSweepBusy then
                        Bot.startFragmentSweep()
                        return
                    end
                    Bot.confirmSweep(
                        "Xác nhận quét mảnh",
                        "Bạn có chắc muốn quét tất cả ải rơi mảnh tướng?\n(Chỉ dùng thể lực và vé liên chiến hiện có, không tiêu KC)",
                        function() Bot.startFragmentSweep() end
                    )
                end,
            },
            {
                bind = function(btn)
                    Bot.normalSweepBtn = btn
                    local running = Bot.normalSweepBusy == true
                    btn:setTitleText(running and "Dừng quét ải" or "Quét ải thường")
                    btn:setTitleColor(running and cc.c3b(255, 145, 145) or cc.c3b(120, 255, 120))
                end,
                onClick = function()
                    if Bot.normalSweepBusy then
                        Bot.startNormalSweep()
                        return
                    end
                    Bot.confirmSweep(
                        "Xác nhận quét ải thường",
                        "Bạn có chắc muốn quét càn ải thường nhận EXP?\n(Chỉ dùng thể lực và vé liên chiến hiện có, không tiêu KC)",
                        function() Bot.startNormalSweep() end
                    )
                end,
            },
            {
                bind = function(btn)
                    Bot.exploreBtn = btn
                    local running = Bot.exploreBusy == true
                    btn:setTitleText(running and "Dừng tầm ngọc" or "Tầm ngọc nhanh")
                    btn:setTitleColor(running and cc.c3b(255, 145, 145) or cc.c3b(120, 255, 120))
                end,
                onClick = function()
                    if Bot.exploreBusy then
                        Bot.startQuickExplore()
                        return
                    end
                    Bot.confirmSweep(
                        "Xác nhận tầm ngọc nhanh",
                        "Tự động tầm ngọc liên tục cho đến khi hết lượt hoặc hết Hoạt Lực (STA)?",
                        function() Bot.startQuickExplore() end
                    )
                end,
            },
            {
                bind = function(btn)
                    Bot.lightenStarBtn = btn
                    local running = Bot.lightenStarBusy == true
                    btn:setTitleText(running and "Dừng ngộ đạo" or "Auto Ngộ đạo")
                    btn:setTitleColor(running and cc.c3b(255, 145, 145) or cc.c3b(120, 255, 120))
                end,
                onClick = function()
                    if type(Bot.toggleAutoLightenStar) == "function" then
                        Bot.toggleAutoLightenStar()
                    end
                end,
            },
            {
                bind = function(btn)
                    Bot.speedBtn = btn
                    local spd = (Bot.getBattleSpeed and Bot.getBattleSpeed()) or 3
                    btn:setTitleText(string.format("Tốc độ: x%d", spd))
                    btn:setTitleColor(spd > 3 and cc.c3b(120, 255, 120) or cc.c3b(245, 250, 255))
                end,
                onClick = function()
                    Bot.cycleBattleSpeed()
                    Bot.refreshPanelButtons()
                end,
            },
            {
                bind = function(btn)
                    Bot.globalWinBtn = btn
                    local enabled = Bot.globalForceWin == true
                    btn:setTitleText(enabled and "Ép Thắng: BẬT" or "Ép Thắng: TẮT")
                    btn:setTitleColor(enabled and cc.c3b(120, 255, 120) or cc.c3b(255, 145, 145))
                end,
                onClick = function(btn)
                    Bot.toggleGlobalForceWin(btn or Bot.globalWinBtn)
                    Bot.refreshPanelButtons()
                end,
            },
           {
           
                bind = function(btn)
                    Bot.rebirthBtn = btn
                    if Bot.rebirthBusy and Bot.rebirthState then
                        local name = Bot.rebirthState.currentHeroName
                        btn:setTitleText((name and name ~= "") and ("Dừng CS (" .. name .. ")") or "Dừng Chuyển Sinh")
                        btn:setTitleColor(cc.c3b(255, 145, 145))
                    else
                        btn:setTitleText("Auto Chuyển Sinh")
                        btn:setTitleColor(cc.c3b(120, 255, 120))
                    end
                end,
                onClick = function()
                    if Bot.rebirthBusy then
                        Bot.stopAutoRebirth("người dùng yêu cầu dừng")
                        return
                    end
                    Bot.openRebirthHeroSelector()
                end,
            
            },
            {
    text = "Shop Cao Cấp / SVIP",
    onClick = function() Bot.openMysteryShopPanel("senior") end,
},
        },
        {
            {
                text = "Mở bảng chốt quà",
                onClick = function() Bot.openAuctionPanel() end,
            },
            {
                bind = function(btn)
                    Bot.selectVipBtn = btn
                    local list = Bot.VIP_GIFT_LIST or {}
                    local item = list[Bot.selectedVipGiftIdx] or list[1] or { vip = 0, price = 0 }
                    btn:setTitleText(string.format("Gói: VIP %d (%d)", item.vip, item.price))
                    btn:setTitleColor(cc.c3b(255, 225, 120))
                end,
                onClick = function()
                    if type(Bot.cycleSelectedVipGift) == "function" then
                        Bot.cycleSelectedVipGift()
                    end
                end,
            },
            {
                text = "Mua thử gói VIP",
                onClick = function()
                    if type(Bot.testBuySelectedVipGift) == "function" then
                        Bot.testBuySelectedVipGift()
                    end
                end,
            },
            {
                bind = function(btn)
                    Bot.debugBtn = btn
                    local on = Bot.debugHttp == true
                    btn:setTitleText(on and "Debug HTTP: BẬT" or "Debug HTTP: TẮT")
                    btn:setTitleColor(on and cc.c3b(120, 255, 120) or cc.c3b(255, 145, 145))
                end,
                onClick = function()
                    if type(Bot.toggleDebugHttp) == "function" then
                        Bot.toggleDebugHttp()
                    end
                end,
            },
            {
    text = "Chuyển hóa nhanh",
    onClick = function() Bot.openQuickHeroRefinePanel() end,
},
        },
    }
end

local function clearDynamicPanelButtons()
    if Bot._pageButtons then
        for _, b in ipairs(Bot._pageButtons) do
            if b and not tolua.isnull(b) then
                pcall(function() b:removeFromParent() end)
            end
        end
    end
    Bot._pageButtons = {}
    Bot._pageBinders = {}
    Bot.autoBtn = nil
    Bot.speedBtn = nil
    Bot.debugBtn = nil
    Bot.selectVipBtn = nil
    Bot.exploreBtn = nil
    Bot.rewardBtn = nil
    Bot.arenaBtn = nil
    Bot.fragmentSweepBtn = nil
    Bot.normalSweepBtn = nil
    Bot.auctionSettingsBtn = nil
    Bot.globalWinBtn = nil
    Bot.lightenStarBtn = nil
end

function Bot.setPanelPage(pageIdx)
    local pages = getPanelPages()
    local total = #pages
    local idx = tonumber(pageIdx) or 1
    if idx < 1 then idx = total end
    if idx > total then idx = 1 end
    Bot.panelPage = idx

    clearDynamicPanelButtons()
    if not Bot.panelBg or tolua.isnull(Bot.panelBg) then return end

    local panelW = Bot._curPanelW or PANEL_W
    local panelH = Bot._curPanelH or PANEL_H
    local items = pages[idx] or {}
    local rows = math.max(1, math.ceil(#items / 2))
    local topBound = panelH - 138
    local bottomBound = 198
    local span = math.max(84, topBound - bottomBound)
    local stepY = rows > 1 and math.min(106, span / (rows - 1)) or 0
    local centerY = (topBound + bottomBound) * 0.5

    for i, spec in ipairs(items) do
        local r = math.floor((i - 1) / 2)
        local c = ((i - 1) % 2) + 1
        local x = c == 1 and panelW * 0.265 or panelW * 0.735
        local y = rows == 1 and centerY or (topBound - r * stepY)

        local btn
        btn = ui.newButton({
            normalImage = "c_7.png",
            text = spec.text or "",
            fontSize = 19,
            needOutLine = true,
            position = cc.p(x, y),
            scale = 0.92,
            clickAction = function() pcall(spec.onClick, btn) end,
        })
        if btn then
            Bot.panelBg:addChild(btn, 2)
            Bot._pageButtons[#Bot._pageButtons + 1] = btn
            if type(spec.bind) == "function" then
                Bot._pageBinders[#Bot._pageBinders + 1] = { btn = btn, fn = spec.bind }
            end
        end
    end

    if Bot.pageLabel and not tolua.isnull(Bot.pageLabel) then
        pcall(function()
            Bot.pageLabel:setString(string.format("Trang %d / %d", idx, total))
        end)
    end
    Bot.refreshPanelButtons()
end

function Bot.closePanel()
    Bot.closeAuctionPanel()
    clearDynamicPanelButtons()
    if Bot.panel and not tolua.isnull(Bot.panel) then
        pcall(function() Bot.panel:removeFromParent() end)
    end
    Bot.panel = nil
    Bot.panelBg = nil
    Bot.logLabel = nil
    Bot.pageLabel = nil
    Bot._curPanelW = nil
    Bot._curPanelH = nil
end

function Bot.openPanel()
    Bot.ensureRoot()
    if not Bot.root or tolua.isnull(Bot.root) then return end
    if Bot.panel and not tolua.isnull(Bot.panel) then return end

    local winSize = cc.Director:getInstance():getWinSize()
    local screenW = (winSize and winSize.width) or display.width
    local screenH = (winSize and winSize.height) or display.height
    local safeTop = (Adapter and Adapter.SafeTop) or screenH
    local safeBottom = (Adapter and Adapter.SafeBottom) or 0
    local safeLeft = (Adapter and Adapter.SafeLeft) or 0
    local safeRight = (Adapter and Adapter.SafeRight) or screenW

    local vMargin = 32
    local hMargin = 24
    local availW = math.max(320, (safeRight - safeLeft) - hMargin * 2)
    local availH = math.max(420, (safeTop - safeBottom) - vMargin * 2)

    local panelW = math.min(PANEL_W, availW)
    local panelH = math.min(PANEL_H, availH)
    Bot._curPanelW = panelW
    Bot._curPanelH = panelH

    local dim = cc.LayerColor:create(cc.c4b(0, 0, 0, 160))
    dim:setAnchorPoint(0, 0)
    dim:setPosition(0, 0)
    pcall(function()
        dim:setContentSize(winSize)
    end)
    dim:setTouchEnabled(true)
    pcall(function()
        dim:registerScriptTouchHandler(function() return true end)
    end)
    Bot.root:addChild(dim, 200)

    local centerX = (safeLeft + safeRight) * 0.5
    local centerY = (safeBottom + safeTop) * 0.5
    local bgX = centerX - panelW * 0.5
    local bgY = centerY - panelH * 0.5

    local bg = ccui.Layout:create()
    bg:setAnchorPoint(0, 0)
    bg:setContentSize(cc.size(panelW, panelH))
    bg:setPosition(bgX, bgY)
    pcall(function()
        bg:setBackGroundImage("c_43.png", ccui.TextureResType.localType)
        bg:setBackGroundImageScale9Enabled(true)
        if needScale9List and needScale9List["c_43.png"] then
            bg:setBackGroundImageCapInsets(needScale9List["c_43.png"].capRect)
        end
    end)
    dim:addChild(bg, 1)

    local title = ui.newLabel({
        text = "INUYASHA BOT",
        font = _FONT_TITLE or _FONT_DEFAULT,
        size = 34,
        color = ColorList and ColorList.ccGold or cc.c3b(255, 225, 115),
        needOutLine = true,
        x = panelW / 2,
        y = panelH - 56,
    })
    if title then bg:addChild(title, 2) end

    local close = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(panelW - 46, panelH - 48),
        scale = 0.9,
        clickAction = function() pcall(Bot.closePanel) end,
    })
    if close then bg:addChild(close, 3) end

    local navY = 132
    local prevBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "< Trước",
        fontSize = 19,
        needOutLine = true,
        position = cc.p(panelW * 0.21, navY),
        scale = 0.84,
        clickAction = function() pcall(Bot.setPanelPage, (Bot.panelPage or 1) - 1) end,
    })
    if prevBtn then bg:addChild(prevBtn, 2) end

    local pagePill = ccui.Layout:create()
    pagePill:setAnchorPoint(0.5, 0.5)
    pagePill:setContentSize(cc.size(136, 36))
    pagePill:setPosition(panelW * 0.5, navY)
    pcall(function()
        pagePill:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        pagePill:setBackGroundColor(cc.c3b(15, 23, 42))
        pagePill:setBackGroundColorOpacity(215)
    end)
    bg:addChild(pagePill, 1)

    Bot.pageLabel = ui.newLabel({
        text = "Trang 1 / 3",
        font = "Arial",
        size = 21,
        color = cc.c3b(255, 235, 120),
        needOutLine = true,
        x = panelW * 0.5,
        y = navY,
    })
    if Bot.pageLabel then bg:addChild(Bot.pageLabel, 2) end

    local nextBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Sau >",
        fontSize = 19,
        needOutLine = true,
        position = cc.p(panelW * 0.79, navY),
        scale = 0.84,
        clickAction = function() pcall(Bot.setPanelPage, (Bot.panelPage or 1) + 1) end,
    })
    if nextBtn then bg:addChild(nextBtn, 2) end

    local logBoxX, logBoxY = 16, 16
    local logBoxW, logBoxH = panelW - 32, 88
    local logBox = ccui.Layout:create()
    logBox:setAnchorPoint(0, 0)
    logBox:setContentSize(cc.size(logBoxW, logBoxH))
    logBox:setPosition(logBoxX, logBoxY)
    pcall(function()
        logBox:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        logBox:setBackGroundColor(cc.c3b(10, 15, 26))
        logBox:setBackGroundColorOpacity(220)
    end)
    bg:addChild(logBox, 1)

    local logLabel = ui.newLabel({
        text = "",
        font = "Arial",
        size = 18,
        color = cc.c3b(248, 250, 252),
        needOutLine = true,
        x = logBoxW / 2,
        y = logBoxH - 6,
        dimensions = cc.size(logBoxW - 18, 0),
        align = ui.TEXT_ALIGN_LEFT,
    })
    if logLabel then
        logLabel:setAnchorPoint(0.5, 1)
        logBox:addChild(logLabel, 2)
        Bot.logLabel = logLabel
    end

    Bot.panel = dim
    Bot.panelBg = bg
    Bot.setPanelPage(Bot.panelPage or 1)
    Bot.updateAuctionPanel()
    Bot.flushLog()
    Bot.log("Mở bảng điều khiển")
end

function Bot.refreshPanelButtons()
    if Bot._pageBinders then
        for _, entry in ipairs(Bot._pageBinders) do
            if entry.btn and not tolua.isnull(entry.btn) then
                pcall(entry.fn, entry.btn)
            end
        end
    end
    Bot.refreshAuctionPanelButtons()
end

-- ============================================================
-- Tick
-- ============================================================
function Bot.onTick()
    pcall(Bot.ensureRoot)
    pcall(Bot.hookHttpRequest)
    pcall(Bot.hookTraceback)
    pcall(Bot.installGlobalForceWinHook)
    local now = Bot.now()
    if Bot.config.autoRewards and not Bot.dailyBusy and not Bot.rewardBusy
        and not Bot.fragmentSweepBusy and not Bot.normalSweepBusy and not Bot.inGuide() then
        local interval = tonumber(Bot.config.autoRewardInterval) or 600
        if now - (Bot.lastRewardSweep or 0) >= interval then
            pcall(Bot.runRewardSweep, "auto")
        end
    end
    if Bot.config.autoDaily and not Bot.rewardBusy and not Bot.fragmentSweepBusy
        and not Bot.normalSweepBusy then
        local pi = Bot.playerInfo()
        if pi and not Bot.dailyBusy and not Bot.inGuide() then
            local interval = tonumber(Bot.config.autoInterval) or 60
            if (Bot.now() - (Bot.lastDaily or 0)) >= interval then
                pcall(Bot.runDaily, "auto")
            end
        end
    end
    if Bot.config.autoArena and not Bot.dailyBusy and not Bot.rewardBusy
        and not Bot.arenaBusy and not Bot.fragmentSweepBusy and not Bot.normalSweepBusy then
        local interval = tonumber(Bot.config.autoArenaInterval) or 900
        if now - (Bot.lastArena or 0) >= interval then
            pcall(Bot.runArenaBatch, "auto")
        end
    end
    if Bot.config.autoAuction or Bot.auctionDisplayOnly then
        pcall(Bot.pollAuction)
    end
    pcall(Bot.updateAuctionPanel)
end

function Bot.start()
    if Bot._started then return end
    Bot._started = true
    Bot.loadConfig()
    pcall(Bot.hookHttpRequest)
    pcall(Bot.hookTraceback)
    pcall(Bot.installGlobalForceWinHook)
    if Bot.config.autoAuction then
        Bot.config.autoAuction = false
        if not Bot.saveConfig() then
            Bot.log("Không lưu được trạng thái auto đấu giá đã tắt khi khởi động")
        end
    end
    pcall(Bot.applyBattleSpeed)
    Bot.log("Bot v%s đã nạp. Nhấn nút BOT ở góc trên-trái để mở.", Bot.VERSION)
    local sched = cc.Director:getInstance():getScheduler()
    if sched then
        Bot._handle = sched:scheduleScriptFunc(function() pcall(Bot.onTick) end, 0.5, false)
    end
    -- Draw the tab as soon as a scene exists
    pcall(Bot.ensureRoot)
end

return Bot