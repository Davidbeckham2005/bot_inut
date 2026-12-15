--[[
    Content/src_override/main.lua
    Pure C++ Axmol 2.x Entry Shim for InuYasha Native Client
    (Windows .exe, Android .apk, iOS .ipa — NO WebView).

    Search path priority (set by C++ AppDelegate / OtaUpdater):
      1. <ota_overlay>/src_override/
      2. <ota_overlay>/src/
      3. <ota_overlay>/res/
      4. <Content>/src_override/   <-- THIS FILE runs before original Content/src/main.lua
      5. <Content>/src/            <-- Original unmodified InuYasha Lua game codebase
      6. <Content>/res/            <-- Original textures, Spine 2.1 .skel/.atlas, UTMCAFETA.ttf, audio
--]]

_G.__INU_NATIVE_CPP__ = true

-- Helper: append diagnostic boot log to writablePath/inuyasha_boot.log
local function writeBootLog(line)
    local msg = "[InuBoot] " .. tostring(line)
    if type(_G.release_print) == "function" then
        pcall(_G.release_print, msg)
    end
    pcall(function()
        if cc and cc.FileUtils and cc.FileUtils.getInstance then
            local wp = cc.FileUtils:getInstance():getWritablePath()
            if type(wp) == "string" and #wp > 0 then
                local f = io.open(wp .. "inuyasha_boot.log", "a")
                if f then
                    f:write(msg .. "\n")
                    f:close()
                end
            end
        end
    end)
end

writeBootLog("main.lua starting...")

-- 1. Install Axmol 2.x -> Cocos2d-x 3.x pre-init bridge BEFORE loading `cocos.init`
local nativeCompat = require("native_boot_compat")
nativeCompat.installPreInit()
writeBootLog("native_boot_compat.installPreInit OK")

-- 2. Disable native OS popup alerts on optional missing files
if cc and cc.FileUtils and cc.FileUtils.getInstance then
    pcall(function()
        cc.FileUtils:getInstance():setPopupNotify(false)
    end)
end

-- 3. Load Axmol-safe Cocos2d-x Lua framework & game server info
CC_USE_DEPRECATED_API = true
local okCocos, errCocos = pcall(require, "cocos.init")
if not okCocos then
    writeBootLog("WARNING: cocos.init error: " .. tostring(errCocos))
else
    writeBootLog("cocos.init OK")
end

-- 4. Install post-init overrides (XMLHttpRequest -> Workers, SocketManager WS,
--    UTMCAFETA.ttf Vietnamese fonts, ccui.RichText Moqikaka methods, GLProgram greyscale,
--    cjson UTF-8 codec, and CN SDK blocker bypass)
nativeCompat.installPostInit()
writeBootLog("native_boot_compat.installPostInit OK")

local okServerInfo, errServerInfo = pcall(require, "Data.ServerInfo")
if not okServerInfo then
    writeBootLog("WARNING: Data.ServerInfo load error: " .. tostring(errServerInfo))
end

-- 5. Preserve original InuYasha `requireList` tracking & global helpers
local requireList = { "main" }

if oneTime == nil then
    orgRequire = require
end
oneTime = oneTime or 0

function newRequire(str)
    if not package.loaded[str] then
        table.insert(requireList, str)
    end
    return orgRequire(str)
end
require = newRequire

-- cclog
CCLog = function(...)
    local ok, formatted = pcall(string.format, ...)
    local msg = ok and formatted or tostring(...)
    if IPlatform and IPlatform.getInstance then
        local okInst, inst = pcall(IPlatform.getInstance, IPlatform)
        if okInst and inst and type(inst.dump) == "function" then
            pcall(inst.dump, inst, msg)
            return
        end
    end
    if release_print then
        release_print(msg)
    elseif print then
        print(msg)
    end
end

-- Global Lua error handler for Axmol / CCLuaEngine
function __G__TRACKBACK__(msg)
    local tb = debug.traceback(tostring(msg), 2)
    pcall(function()
        require("Common.LocalData")
        if LocalData and LocalData.addErrorInfo then
            LocalData:addErrorInfo(tostring(msg))
        end
        if LocalData and LocalData.addDebugData and DebugInfoLv then
            LocalData:addDebugData(tb, DebugInfoLv.lv2)
        end
    end)

    CCLog("MQE:\n----------------------------------------\n" ..
        tb .. "\n" ..
        "----------------------------------------\n")
    return msg
end

local function main()
    collectgarbage("collect")
    -- Lua 5.4 generational GC prevents full-heap mark-and-sweep frame stalls on 80MB+ Config/Avatar heaps
    if not pcall(collectgarbage, "generational", 20, 100) then
        collectgarbage("setpause", 200)
        collectgarbage("setstepmul", 150)
    end

    math.randomseed(os.time())

    local platform = IPlatform:getInstance()
    local log = platform:getConfigItem("Debug")
    if not log or tonumber(log) == 0 then
        dump = function(...) end
        print = function(...) end
        -- Keep release_print intact for native crash/OTA diagnostics
    end

    -- Ensure backend always points to Cloudflare Workers unless explicitly overridden
    local fu = cc.FileUtils:getInstance()
    local writablePath = fu:getWritablePath()
    if fu:isFileExist(string.format("%s%s", writablePath, "debug")) then
        local debugDomain = platform:getConfigItem("DebugDomain")
        if not debugDomain or debugDomain == "" then
            debugDomain = nativeCompat.BACKEND_ORIGIN .. "/"
        end
        local debugManageCenter = string.format("%sapi/serverlist", debugDomain)
        platform:setConfigItems(string.format("DebugModel=1|ManageCenter=%s", debugManageCenter))
        platform:setConfigItems("ReleaseOnDebugServer=true")
    end

    if fu:isFileExist(string.format("%s%s", writablePath, "release")) then
        local releaseDomain = platform:getConfigItem("ReleaseDomain")
        if not releaseDomain or releaseDomain == "" then
            releaseDomain = nativeCompat.BACKEND_ORIGIN .. "/"
        end
        local releaseManageCenter = string.format("%sapi/serverlist", releaseDomain)
        platform:setConfigItems(string.format("DebugModel=0|ManageCenter=%s", releaseManageCenter))
    end

    -- Boot the original unmodified InuYasha game scene tree
    require("game").new():run()
end

getRequireList = function()
    return requireList
end

clearRequireList = function()
    for _, v in ipairs(getRequireList()) do
        if package.loaded[v] then
            package.loaded[v] = nil
        end
    end
    requireList = { "main" }
end

local status, msg = xpcall(main, __G__TRACKBACK__)
if not status then
    writeBootLog("FATAL main() error: " .. tostring(msg))
    error(msg)
end

-- Load the in-game automation bot (src_override/bot.lua) after the game boots.
local function loadBot()
    local fu = cc.FileUtils:getInstance()
    local wp = fu:getWritablePath() or ""
    if wp ~= "" and wp:sub(-1) ~= "/" and wp:sub(-1) ~= "\\" then wp = wp .. "/" end
    local candidates = {
        wp .. "Content/src_override/bot.lua",
        "src_override/bot.lua",
        "Content/src_override/bot.lua",
    }
    for _, path in ipairs(candidates) do
        local src
        pcall(function() src = fu:getStringFromFile(path) end)
        if type(src) == "string" and #src > 0 then
            local chunk, err
            if type(load) == "function" then
                chunk, err = load(src, "@" .. path)
            end
            if not chunk and type(loadstring) == "function" then
                chunk, err = loadstring(src, "@" .. path)
            end
            if not chunk then
                writeBootLog("BOT compile error: " .. tostring(err))
                return false
            end
            local okRun, bot = xpcall(chunk, __G__TRACKBACK__)
            if not okRun then
                writeBootLog("BOT runtime error: " .. tostring(bot))
                return false
            end
            if type(bot) ~= "table" then bot = _G.__INU_BOT__ end
            if type(bot) == "table" and type(bot.start) == "function" then
                local okStart, startErr = pcall(bot.start)
                writeBootLog("BOT loaded from " .. path .. " start=" .. tostring(okStart)
                    .. (okStart and "" or (" err=" .. tostring(startErr))))
                return okStart
            end
            writeBootLog("BOT loaded but no start() found")
            return false
        end
    end
    writeBootLog("BOT file not found")
    return false
end
pcall(loadBot)
