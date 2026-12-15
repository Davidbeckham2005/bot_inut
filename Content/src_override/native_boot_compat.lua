--[[
    native_boot_compat.lua
    Pure C++ Axmol 2.x -> Cocos2d-x 3.x Lua Compatibility & Backend Bridge
    for InuYasha Native Client (Windows .exe, Android .apk, iOS .ipa — NO WebView).

    Loaded by `Content/src_override/main.lua` BEFORE and AFTER `require("cocos.init")`
    so the original unmodified `public/src/*.lua` game codebase runs directly on
    Axmol 2.x C++ and connects cleanly to:
      https://inuyasha-server.onrender.com
      - SDK Login/Register: /api/sdk/*
      - Server List:        /api/serverlist (and /API/ServerList_Client.ashx)
      - Game RPC:           /api/rpc (and /client.aspx)
      - Realtime Chat WS:   wss://inuyasha-server.onrender.com/api/chat
      - GodDomain WS:       wss://inuyasha-server.onrender.com/api/goddomain
      - Static Assets CDN:  https://inuyasha-web.huud09052009.workers.dev/public/res/*
      - Differential OTA:   /public/app_manifest.json (handled in C++ OtaUpdater)
--]]

local M = {}

local DEFAULT_BACKEND_ORIGIN = "https://inuyasha-server.onrender.com"
local DEFAULT_FONT_FILE = "UTMCAFETA.ttf"
local DEFAULT_LOGIN_KEY = "1d7f0abf-7822-4c68-a18a-48522680cfdf"

M.BACKEND_ORIGIN = DEFAULT_BACKEND_ORIGIN
M.DEFAULT_FONT = DEFAULT_FONT_FILE

-- ============================================================================
-- 1. Logging & Lua 5.1 / LuaJIT / 5.3+ Runtime Safety Helpers
-- ============================================================================

local installOtaAndSoftRebootBridges
local installOtaToastWatcher
local rebuildLuaManifestIndexFn

local function safeLog(...)
    local parts = {}
    local n = select("#", ...)
    for i = 1, n do
        parts[i] = tostring(select(i, ...))
    end
    local line = "[InuNativeCompat] " .. table.concat(parts, " ")
    if type(_G.release_print) == "function" then
        pcall(_G.release_print, line)
    elseif type(_G.print) == "function" then
        pcall(_G.print, line)
    end
end

local function installNullNodeGuards()
    if not _G.__INU_NATIVE_CPP__ or _G.__INU_NULL_NODE_GUARDS__ then return end
    local cc = _G.cc
    if type(cc) ~= "table" or type(cc.Node) ~= "table" then return end

    local function isNullObj(obj)
        if type(obj) ~= "userdata" then return false end
        local tolua = _G.tolua
        local isnull = tolua and tolua.isnull
        if type(isnull) ~= "function" then return false end
        local ok, released = pcall(isnull, obj)
        return ok and released
    end

    local reported = {}
    local reportCount = 0
    local function reportNullCall(method, which)
        if reportCount >= 20 then return end
        pcall(function()
            local trace = debug.traceback("[NullNodeGuard] " .. method .. " on released " .. which, 2)
            if reported[trace] then return end
            reported[trace] = true
            reportCount = reportCount + 1
            pcall(safeLog, trace)

            local wp = cc.FileUtils:getInstance():getWritablePath()
            if type(wp) == "string" and #wp > 0 then
                local file = io.open(wp .. "inuyasha_boot.log", "a")
                if file then
                    pcall(file.write, file, trace .. "\n")
                    file:close()
                end
            end
        end)
    end

    local wrapped = {}
    local function wrapOwnMethod(cls, name)
        if type(cls) ~= "table" then return end
        local orig = rawget(cls, name)
        if type(orig) ~= "function" or wrapped[orig] == true then return end

        local byName = wrapped[orig]
        if not byName then
            byName = {}
            wrapped[orig] = byName
        end
        local guard = byName[name]
        if not guard then
            local checkChild = name == "addChild" or name == "removeChild"
            local zeroSize = name == "getContentSize"
            guard = function(self, ...)
                if self == nil or isNullObj(self) then
                    reportNullCall(name, "self")
                    if zeroSize then return cc.size(0, 0) end
                    return nil
                end
                if checkChild then
                    local child = ...
                    if child == nil or isNullObj(child) then
                        reportNullCall(name, "child")
                        return nil
                    end
                end
                return orig(self, ...)
            end
            byName[name] = guard
            wrapped[guard] = true
        end
        rawset(cls, name, guard)
    end

    local node = cc.Node
    local nodeMt = getmetatable(node)
    for _, name in ipairs({
        "addChild", "removeChild", "removeFromParent", "removeFromParentAndCleanup",
        "removeAllChildren", "runAction", "stopAllActions", "setPosition", "setVisible",
        "getContentSize", "getChildByTag", "getChildByName",
    }) do
        wrapOwnMethod(node, name)
        wrapOwnMethod(rawget(node, "__index"), name)
        if type(nodeMt) == "table" then
            wrapOwnMethod(nodeMt, name)
            wrapOwnMethod(rawget(nodeMt, "__index"), name)
        end
    end

    local function wrapSubclass(cls)
        if type(cls) ~= "table" then return end
        local index = rawget(cls, "__index")
        wrapOwnMethod(cls, "addChild")
        wrapOwnMethod(cls, "removeFromParent")
        wrapOwnMethod(index, "addChild")
        wrapOwnMethod(index, "removeFromParent")
    end

    for _, name in ipairs({
        "Scene", "Layer", "Sprite", "Label", "ClippingNode", "ProtectedNode",
        "ParticleSystem", "Menu",
    }) do
        wrapSubclass(cc[name])
    end
    local ccui = _G.ccui
    if type(ccui) == "table" then
        for _, name in ipairs({
            "Widget", "Layout", "ScrollView", "ListView", "PageView", "Button", "ImageView", "Text",
        }) do
            wrapSubclass(ccui[name])
        end
    end

    _G.__INU_NULL_NODE_GUARDS__ = true
end

local function installLuaRuntimeShims(onlyOtaBridges)
    if not onlyOtaBridges then
    if not _G.unpack and table.unpack then
        _G.unpack = table.unpack
    end
    if not _G.loadstring and _G.load then
        _G.loadstring = function(source, name)
            return load(source, name or source, "bt")
        end
    end

    -- Lua 5.1 package/module/setfenv/getfenv compatibility for PlainLua 5.4 (Axmol 2.x)
    if package then
        if not package.loaders and package.searchers then
            package.loaders = package.searchers
        end
        if not package.seeall then
            package.seeall = function(mod)
                if type(mod) ~= "table" then return end
                local mt = getmetatable(mod) or {}
                mt.__index = _G
                setmetatable(mod, mt)
            end
        end
    end

    local dbg = _G.debug
    if not _G.setfenv then
        _G.setfenv = function(target, env)
            local fn = target
            if type(target) == "number" then
                if not dbg or type(dbg.getinfo) ~= "function" then return nil end
                local info = dbg.getinfo(target + 1, "f")
                fn = info and info.func or nil
            end
            if type(fn) ~= "function" or not dbg or type(dbg.getupvalue) ~= "function" then
                return fn
            end
            local i = 1
            while true do
                local name = dbg.getupvalue(fn, i)
                if not name then break end
                if name == "_ENV" then
                    if type(dbg.upvaluejoin) == "function" then
                        local function cell() return env end
                        dbg.upvaluejoin(fn, i, cell, 1)
                    elseif type(dbg.setupvalue) == "function" then
                        dbg.setupvalue(fn, i, env)
                    end
                    return fn
                end
                i = i + 1
            end
            return fn
        end
    end

    if not _G.getfenv then
        _G.getfenv = function(target)
            if target == 0 then return _G end
            local fn = target == nil and 1 or target
            if type(fn) == "number" then
                if not dbg or type(dbg.getinfo) ~= "function" then return _G end
                local info = dbg.getinfo(fn + 1, "f")
                fn = info and info.func or nil
            end
            if type(fn) ~= "function" or not dbg or type(dbg.getupvalue) ~= "function" then
                return _G
            end
            local i = 1
            while true do
                local name, val = dbg.getupvalue(fn, i)
                if not name then break end
                if name == "_ENV" then return val end
                i = i + 1
            end
            return _G
        end
    end

    -- Lua 5.1 `module()` polyfill (removed in Lua 5.2+/5.4, used by cocos/cocos2d/json.lua, Common/MD5.lua, CSCommon/jsonlua.lua)
    if type(_G.module) ~= "function" then
        _G.module = function(modname, ...)
            local mod = (package and package.loaded and package.loaded[modname]) or nil
            if type(mod) ~= "table" then
                local cur = _G
                local parts = {}
                for part in tostring(modname):gmatch("[^%.]+") do
                    parts[#parts + 1] = part
                end
                for idx = 1, #parts - 1 do
                    local k = parts[idx]
                    if type(cur[k]) ~= "table" then cur[k] = {} end
                    cur = cur[k]
                end
                if #parts > 0 then
                    local lastKey = parts[#parts]
                    if type(cur[lastKey]) ~= "table" then cur[lastKey] = {} end
                    mod = cur[lastKey]
                else
                    mod = {}
                end
                if package and package.loaded then
                    package.loaded[modname] = mod
                end
            end
            mod._NAME = modname
            mod._M = mod
            mod._PACKAGE = tostring(modname):match("^(.*%.)[^%.]+$") or ""
            for i = 1, select("#", ...) do
                local opt = select(i, ...)
                if type(opt) == "function" then
                    pcall(opt, mod)
                end
            end
            local mt = getmetatable(mod)
            if not mt then
                setmetatable(mod, { __index = _G })
            elseif mt.__index == nil then
                mt.__index = _G
            end
            if type(_G.setfenv) == "function" then
                pcall(_G.setfenv, 2, mod)
            end
            return mod
        end
    end

    if not _G.__inuSafeTablePolyfills then
        _G.__inuSafeTablePolyfills = true
        if not table.maxn then
            table.maxn = function(t)
                if type(t) ~= "table" then return 0 end
                local m = #t
                for k in pairs(t) do
                    if type(k) == "number" and k > m then
                        m = k
                    end
                end
                return m
            end
        end
        if not table.max then
            table.max = table.maxn
        end
        if not table.getn then
            table.getn = function(t)
                return type(t) == "table" and #t or 0
            end
        end
    end
    if not table.foreach then
        table.foreach = function(t, f)
            if type(t) ~= "table" or type(f) ~= "function" then return nil end
            for k, v in pairs(t) do
                local res = f(k, v)
                if res ~= nil then return res end
            end
            return nil
        end
    end
    if not table.foreachi then
        table.foreachi = function(t, f)
            if type(t) ~= "table" or type(f) ~= "function" then return nil end
            for i = 1, #t do
                local res = f(i, t[i])
                if res ~= nil then return res end
            end
            return nil
        end
    end
    -- Lua 5.1-compatible table.remove (Lua 5.4 throws on pos=0, pos>#t, or NaN)
    if not _G.__inuSafeTableRemove then
        _G.__inuSafeTableRemove = true
        local origRemove = table.remove
        table.remove = function(list, pos)
            if type(list) ~= "table" then return nil end
            local n = #list
            if pos == nil then
                if n == 0 then return nil end
                return origRemove(list)
            end
            pos = math.floor(tonumber(pos) or 0)
            if not (pos >= 1 and pos <= n) then
                return nil
            end
            return origRemove(list, pos)
        end
    end

    -- Lua 5.1 math.* functions removed in Lua 5.3/5.4
    local function truncNum(n)
        return n < 0 and math.ceil(n) or math.floor(n)
    end
    if not math.pow then math.pow = function(x, y) return x ^ y end end
    if not math.atan2 then math.atan2 = math.atan end
    if not math.log10 then math.log10 = function(x) return math.log(x, 10) end end
    if not math.mod then math.mod = math.fmod or function(a, b) return a % b end end
    if not math.ldexp then
        math.ldexp = function(x, e) return x * (2.0 ^ truncNum(tonumber(e) or 0)) end
    end
    if not math.frexp then
        math.frexp = function(x)
            x = x + 0.0
            local ax = math.abs(x)
            if ax == 0 or ax ~= ax or ax == math.huge then return x, 0 end
            local e = math.floor(math.log(ax, 2)) + 1
            local m = ax / (2.0 ^ e)
            if m >= 1 then m = m * 0.5; e = e + 1 end
            if m < 0.5 then m = m * 2.0; e = e - 1 end
            return (x < 0 and -m or m), e
        end
    end
    if not math.sinh then math.sinh = function(x) return (math.exp(x) - math.exp(-x)) * 0.5 end end
    if not math.cosh then math.cosh = function(x) return (math.exp(x) + math.exp(-x)) * 0.5 end end
    if not math.tanh then
        math.tanh = function(x)
            local e2 = math.exp(-2 * math.abs(x))
            local v = (1 - e2) / (1 + e2)
            return x < 0 and -v or v
        end
    end

    -- Lua 5.4 throws `number has no integer representation` on math.random(floatA, floatB)
    -- (e.g. StartPageBgLayer.lua:17: math.random(-width*0.2, diffHeight*0.2))
    if not _G.__inuSafeMathRandom then
        _G.__inuSafeMathRandom = true
        local origRandom = math.random
        math.random = function(a, b)
            if a == nil then
                return origRandom()
            end
            local ia = math.floor(tonumber(a) or 0)
            if b == nil then
                if ia < 1 then return 1 end
                return origRandom(ia)
            end
            local ib = math.floor(tonumber(b) or ia)
            if ia > ib then ia, ib = ib, ia end
            if ia == ib then return ia end
            return origRandom(ia, ib)
        end
    end

    -- Lua 5.4 throws `number has no integer representation` on string.format("%d", 12.5).
    -- Fast path runs origFormat directly (zero allocation); only coerces on error.
    if not _G.__inuSafeStringFormat then
        _G.__inuSafeStringFormat = true
        local origFormat = string.format
        string.format = function(fmt, ...)
            local ok, res = pcall(origFormat, fmt, ...)
            if ok then
                return res
            end
            if type(fmt) ~= "string" and type(fmt) ~= "number" then
                error(res, 2)
            end
            local fmtStr = tostring(fmt)
            local args = table.pack(...)
            local pos, argIdx = 1, 0
            local flen = #fmtStr
            while pos <= flen do
                local pct = string.find(fmtStr, "%", pos, true)
                if not pct then break end
                if string.sub(fmtStr, pct + 1, pct + 1) == "%" then
                    pos = pct + 2
                else
                    local s, e, conv = string.find(fmtStr, "^%%[%-%+%s#0]*%d*%.?%d*([aAcdeEfgGiouqsxX])", pct)
                    if s == pct and conv then
                        argIdx = argIdx + 1
                        if conv == "d" or conv == "i" or conv == "u" or conv == "x" or conv == "X" or conv == "o" or conv == "c" then
                            local v = args[argIdx]
                            local n = (type(v) == "number" or type(v) == "string") and tonumber(v) or nil
                            if n and n == n and math.abs(n) < math.huge then
                                args[argIdx] = (math.tointeger and math.tointeger(n)) or truncNum(n)
                            end
                        elseif conv == "s" and args[argIdx] == nil then
                            args[argIdx] = ""
                        end
                        pos = e + 1
                    else
                        pos = pct + 1
                    end
                end
            end
            local ok2, res2 = pcall(origFormat, fmtStr, table.unpack(args, 1, args.n))
            if ok2 then
                return res2
            end
            error(res, 2)
        end
    end

    -- Lua 5.4 throws `number has no integer representation` when float timestamps/indices
    -- (e.g. NetworkResData:getCurrentTime() = mTimeTick + dt) are passed to os.date / string.sub / string.rep / table.insert
    if not _G.__inuSafeIntStdlib then
        _G.__inuSafeIntStdlib = true
        local mtype = math.type
        local function toIntTrunc(v)
            if v ~= nil and mtype and mtype(v) == "float" then
                local i = v < 0 and math.ceil(v) or math.floor(v)
                return (math.tointeger and math.tointeger(i)) or i
            end
            return v
        end
        if os and type(os.date) == "function" then
            local origDate = os.date
            os.date = function(fmt, t)
                if t ~= nil and type(t) == "number" then
                    t = math.floor(t)
                end
                if fmt == nil then return origDate() end
                if t == nil then return origDate(fmt) end
                return origDate(fmt, t)
            end
        end
        if string and type(string.sub) == "function" then
            local origSub = string.sub
            string.sub = function(s, i, j)
                i = toIntTrunc(i)
                if j == nil then return origSub(s, i) end
                return origSub(s, i, toIntTrunc(j))
            end
        end
        if string and type(string.rep) == "function" then
            local origRep = string.rep
            string.rep = function(s, n, sep)
                n = toIntTrunc(n)
                if sep == nil then return origRep(s, n) end
                return origRep(s, n, sep)
            end
        end
        if string and type(string.byte) == "function" then
            local origByte = string.byte
            string.byte = function(s, i, j)
                if i == nil then return origByte(s) end
                i = toIntTrunc(i)
                if j == nil then return origByte(s, i) end
                return origByte(s, i, toIntTrunc(j))
            end
        end
        if table and type(table.insert) == "function" then
            local origInsert = table.insert
            table.insert = function(list, a, b)
                if b == nil then return origInsert(list, a) end
                return origInsert(list, toIntTrunc(a), b)
            end
        end
    end

    _G.NULL = _G.NULL or {}
    _G.__INU_NATIVE_CPP__ = true
    _G.__INU_API_BASE__ = DEFAULT_BACKEND_ORIGIN

    if type(_G.__host_log) ~= "function" then
        _G.__host_log = function(...)
            safeLog(...)
        end
    end
    if type(_G.__host_now_ms) ~= "function" then
        _G.__host_now_ms = function()
            return os.clock() * 1000.0
        end
    end
    -- Native client does not need Web chunk streaming (all raw .lua files are local)
    if type(_G.__host_start_lua_chunks) ~= "function" then
        _G.__host_start_lua_chunks = function() end
    end
    if type(_G.__host_get_lua_chunk_progress) ~= "function" then
        _G.__host_get_lua_chunk_progress = function()
            return 1, 1, true, nil
        end
    end
    end -- if not onlyOtaBridges
    -- Helper: refresh overlay search paths, purge FileUtils cache, and clear non-core modules in-place
    installOtaAndSoftRebootBridges = function(forceReinstall)
        local function resolveOverlayDir()
            local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
                and _G.cc.FileUtils:getInstance()
            local overlayPrefix = ""
            if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
                local okIp, ip = pcall(_G.IPlatform.getInstance, _G.IPlatform)
                if okIp and ip and type(ip.getOtaOverlayPath) == "function" then
                    local okOv, ov = pcall(ip.getOtaOverlayPath, ip)
                    if okOv and type(ov) == "string" and #ov > 0 then
                        overlayPrefix = ov:gsub("\\", "/")
                        if overlayPrefix:sub(-1) ~= "/" then overlayPrefix = overlayPrefix .. "/" end
                    end
                end
            end
            if overlayPrefix == "" and fu and type(fu.getSearchPaths) == "function" then
                local okSp, spList = pcall(fu.getSearchPaths, fu)
                if okSp and type(spList) == "table" then
                    for _, sp in ipairs(spList) do
                        if type(sp) == "string" then
                            local rootMatch = sp:gsub("\\", "/"):match("^(.-/ota_overlay/)")
                            if rootMatch and #rootMatch > 0 then
                                overlayPrefix = rootMatch
                                break
                            end
                        end
                    end
                end
            end
            return overlayPrefix, fu
        end

        local function purgeNativeFileCaches()
            if type(_G.InuOta) == "table" then
                if type(_G.InuOta.purgeFileCache) == "function" then
                    pcall(_G.InuOta.purgeFileCache)
                elseif type(_G.InuOta.applySearchPaths) == "function" then
                    pcall(_G.InuOta.applySearchPaths)
                end
            end
            local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
                and _G.cc.FileUtils:getInstance()
            if fu and type(fu.purgeCachedEntries) == "function" then
                pcall(fu.purgeCachedEntries, fu)
            end
            if type(_G.__INU_REFRESH_LUA_MANIFEST_INDEX__) == "function" then
                pcall(_G.__INU_REFRESH_LUA_MANIFEST_INDEX__)
            end
            if type(_G.__inuClearFontResolveCache) == "function" then
                pcall(_G.__inuClearFontResolveCache)
            end
        end

        _G.__INU_SAFE_APPLY_OTA_MODULES__ = function(isBootPhase)
            purgeNativeFileCaches()
            if type(_G.InuOta) ~= "table" or type(_G.InuOta.resolveLuaModule) ~= "function" then
                return
            end
            local overlayPrefix, fu = resolveOverlayDir()
            if not fu or type(fu.isFileExist) ~= "function" or overlayPrefix == "" then
                return
            end

            local function isProtectedCoreModule(modName)
                local low = string.lower(tostring(modName or ""))
                if low == "" then return true end
                if low:find("^cocos%.") then
                    return true
                end
                if not isBootPhase and (low:find("^config%.") or low:find("^data%.") or low:find("^network%.")) then
                    return true
                end
                if low == "data.enumtype" or low == "data.notification" or low == "data.serverinfo" then
                    return true
                end
                if low == "main" or low == "game" or low == "config" or low == "language"
                    or low == "native_boot_compat"
                    or low == "common.display" or low == "common.adapter"
                    or low == "common.cclayerextend" or low == "common.ccnodeextend"
                    or low == "common.localdata" or low == "common.notification"
                    or low == "common.utf8" or low == "common.md5"
                    or low == "login.bootloadingscene"
                    or (not isBootPhase and low == "login.startgamescene")
                    or low == "chat.socketmng"
                    or (not isBootPhase and low == "guide.guidemng")
                    or low == "adventure.battledatacache" then
                    return true
                end
                if not isBootPhase and low == "common.ui" then
                    return true
                end
                return false
            end

            local toClear = {}
            for modName, _ in pairs(package.loaded) do
                if type(modName) == "string" and not isProtectedCoreModule(modName) then
                    local okRes, relPath = pcall(_G.InuOta.resolveLuaModule, modName)
                    if okRes and type(relPath) == "string" and relPath ~= "" then
                        if fu:isFileExist(overlayPrefix .. relPath) then
                            toClear[#toClear + 1] = modName
                        end
                    end
                end
            end
            for _, modName in ipairs(toClear) do
                package.loaded[modName] = nil
            end
            _G.__INU_FAST_SEARCHER_OVERLAY__ = overlayPrefix

            local immediateReloads = isBootPhase
                and { "Common.CommonFunc", "Common.Ui", "Common.ImageLabel" }
                or { "Common.CommonFunc", "Common.ImageLabel" }
            for _, helperMod in ipairs(immediateReloads) do
                local okRes, relPath = pcall(_G.InuOta.resolveLuaModule, helperMod)
                if okRes and type(relPath) == "string" and relPath ~= "" and fu:isFileExist(overlayPrefix .. relPath) then
                    package.loaded[helperMod] = nil
                    pcall(require, helperMod)
                end
            end
            if type(_G.__inuSyncVietnameseFontGlobals) == "function" then
                pcall(_G.__inuSyncVietnameseFontGlobals)
            end
        end

        -- Frame-boundary clean in-app soft-reboot executor (invoked ONLY after ALL old scenes have
        -- been unmounted onto a pure transition scene and Metal/GL command buffers have drained).
        _G.__INU_EXECUTE_CLEAN_SOFT_REBOOT__ = function(targetVer)
            local ver = tostring(targetVer or "")
            if ver == "" and type(_G.InuOta) == "table" and type(_G.InuOta.getCurrentVersion) == "function" then
                local okV, cv = pcall(_G.InuOta.getCurrentVersion)
                if okV and type(cv) == "string" then ver = cv end
            end
            safeLog("Executing clean in-app soft-reboot for version: " .. (ver ~= "" and ver or "latest"))

            -- 1. Refresh OTA search paths, FileUtils path cache & manifest index
            _G.__INU_FAST_SEARCHER_OVERLAY__ = nil
            purgeNativeFileCaches()
            local overlayPrefix = resolveOverlayDir()
            if overlayPrefix ~= "" then
                _G.__INU_FAST_SEARCHER_OVERLAY__ = overlayPrefix
            end

            -- 2. Force two full Lua GC passes BEFORE evicting GPU caches so lingering Lua userdata
            --    references release cleanly, then evict Spine skeletons, sprite frames & unused textures.
            --    (NEVER call Director:purgeCachedData() — it destroys outlined TTF FontAtlasCache!)
            if type(collectgarbage) == "function" then
                pcall(collectgarbage, "collect")
                pcall(collectgarbage, "collect")
            end
            if type(_G.skeletonCache_clear) == "function" then
                pcall(_G.skeletonCache_clear)
            end
            pcall(function()
                if _G.cc and _G.cc.SpriteFrameCache and type(_G.cc.SpriteFrameCache.getInstance) == "function" then
                    local sfc = _G.cc.SpriteFrameCache:getInstance()
                    if sfc and type(sfc.removeUnusedSpriteFrames) == "function" then
                        pcall(sfc.removeUnusedSpriteFrames, sfc)
                    end
                end
                local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
                if dir and type(dir.getTextureCache) == "function" then
                    local tc = dir:getTextureCache()
                    if tc and type(tc.removeUnusedTextures) == "function" then
                        pcall(tc.removeUnusedTextures, tc)
                    end
                end
            end)
            if type(collectgarbage) == "function" then
                pcall(collectgarbage, "collect")
            end

            -- 3. Purge ALL game Lua modules from package.loaded (preserve ONLY Lua stdlibs & C/Axmol bindings)
            local keepBuiltins = {
                _G = true, package = true, coroutine = true, table = true,
                io = true, os = true, string = true, utf8 = true,
                math = true, debug = true, bit = true, bit32 = true,
                cjson = true, md5Core = true, crypto = true, ffi = true,
                jit = true, socket = true, mime = true, ltn12 = true,
            }
            local toEvict = {}
            for modName, _ in pairs(package.loaded) do
                if type(modName) == "string" and not keepBuiltins[modName] then
                    local low = string.lower(modName)
                    if not low:find("^cocos%.") and not low:find("^socket%.") and not low:find("^ax%.") and low ~= "cocos" then
                        toEvict[#toEvict + 1] = modName
                    end
                end
            end
            for _, modName in ipairs(toEvict) do
                package.loaded[modName] = nil
            end
            if type(_G.clearRequireList) == "function" then
                pcall(_G.clearRequireList)
            end

            -- Reset stale Lua-side game singletons so every table & config loads fresh from ota_overlay/
            local staleGlobals = {
                "game", "ui", "Notification", "EventsName", "NetworkResData",
                "LocalData", "ServerInfo", "ChatMng", "GuideMng", "SocketMng",
                "BattleDataCache", "PetHelper", "GodIndiaHelper", "CommonFunc",
                "ImageLabel", "Adapter", "display", "ColorList", "Enums",
                "ModuleSub", "ResName", "Player", "Utility",
            }
            for _, gName in ipairs(staleGlobals) do
                _G[gName] = nil
            end

            -- Record rebooted version BEFORE restarting BootLoadingScene to prevent any reload loop
            if ver ~= "" and ver ~= "r0" then
                _G.__INU_NATIVE_OTA_APPLIED_VER__ = ver
                _G.__INU_NATIVE_OTA_REBOOTED_VER__ = ver
            end
            _G.__INU_MANUAL_OTA_REQUESTED__ = false
            _G.__INU_MANUAL_OTA_REQ_TIME__ = 0

            -- 4. Reload updated `native_boot_compat.lua` from ota_overlay/ and re-apply hot-patchable hooks
            --    WITHOUT re-wrapping C++ metatables or Lua stdlib functions.
            package.loaded["native_boot_compat"] = nil
            local okCompat, freshCompat = pcall(require, "native_boot_compat")
            if okCompat and type(freshCompat) == "table" and type(freshCompat.reapplyOnSoftReboot) == "function" then
                local okReapply, errReapply = pcall(freshCompat.reapplyOnSoftReboot)
                if not okReapply then
                    safeLog("reapplyOnSoftReboot warning: " .. tostring(errReapply))
                end
            end

            -- 5. Re-load Data.ServerInfo & launch fresh `game.lua` -> `BootLoadingScene`
            pcall(require, "Data.ServerInfo")
            if type(collectgarbage) == "function" then
                pcall(collectgarbage, "collect")
            end
            _G.__INU_SOFT_REBOOT_IN_PROGRESS__ = false

            local okBoot, errBoot = xpcall(function()
                local gameMod = require("game")
                local g = (type(gameMod) == "table" and gameMod) or _G.game
                g.new():run()
            end, _G.__G__TRACKBACK__ or function(e) return tostring(e) end)
            if not okBoot then
                safeLog("Soft-reboot boot error: " .. tostring(errBoot))
                -- Last-resort safety net: ensure player is never stuck on blank transition screen
                pcall(function()
                    local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
                    if dir and type(dir.replaceScene) == "function" then
                        dir:replaceScene(require("Login.BootLoadingScene").new())
                    end
                end)
            end
        end

        _G.__INU_TRIGGER_SOFT_REBOOT__ = function(targetVer, reasonText)
            if _G.__INU_SOFT_REBOOT_IN_PROGRESS__ then
                return true
            end
            local ver = tostring(targetVer or "")
            if ver == "" and type(_G.InuOta) == "table" and type(_G.InuOta.getCurrentVersion) == "function" then
                local okV, cv = pcall(_G.InuOta.getCurrentVersion)
                if okV and type(cv) == "string" then ver = cv end
            end

            local ok, added = pcall(function()
                local cc = _G.cc
                local dir = cc and cc.Director and cc.Director:getInstance()
                local scene = dir and dir:getRunningScene()
                if not scene or (_G.tolua and type(_G.tolua.isnull) == "function" and _G.tolua.isnull(scene)) then
                    return false
                end

                local ws = dir:getWinSize()
                local bg = cc.LayerColor:create(cc.c4b(10, 12, 20, 220), ws.width, ws.height)
                if not bg then return false end

                local fontFile = (type(_G.__inuResolveVietnameseFont) == "function" and _G.__inuResolveVietnameseFont(DEFAULT_FONT_FILE))
                    or DEFAULT_FONT_FILE
                local verLabel = ver ~= "" and (" " .. ver) or ""
                local title = cc.Label:createWithTTF("Đã tải xong bản cập nhật" .. verLabel .. ".", fontFile, 26)
                local instruction = cc.Label:createWithTTF("Chạm vào màn hình để đóng game, sau đó mở lại.", fontFile, 26)
                if not (title and instruction) then return false end
                title:setPosition(cc.p(ws.width * 0.5, ws.height * 0.5 + 20))
                instruction:setPosition(cc.p(ws.width * 0.5, ws.height * 0.5 - 20))
                bg:addChild(title)
                bg:addChild(instruction)

                local listener = cc.EventListenerTouchOneByOne:create()
                if not listener then return false end
                listener:setSwallowTouches(true)
                listener:registerScriptHandler(function()
                    return true
                end, cc.Handler.EVENT_TOUCH_BEGAN)
                listener:registerScriptHandler(function()
                    if type(dir.endToLua) == "function" then
                        dir:endToLua()
                    else
                        os.exit(0)
                    end
                end, cc.Handler.EVENT_TOUCH_ENDED)
                dir:getEventDispatcher():addEventListenerWithSceneGraphPriority(listener, bg)
                scene:addChild(bg, 2147483647)
                return true
            end)
            if not (ok and added) then
                _G.__INU_SOFT_REBOOT_IN_PROGRESS__ = false
                return false
            end

            _G.__INU_SOFT_REBOOT_IN_PROGRESS__ = true
            if ver ~= "" and ver ~= "r0" then
                _G.__INU_NATIVE_OTA_APPLIED_VER__ = ver
                _G.__INU_NATIVE_OTA_REBOOTED_VER__ = ver
            end
            return true
        end

        -- Two-phase update check bridge using native C++ InuOta/OtaUpdater when available
        if forceReinstall or type(_G.__host_start_update_check) ~= "function" then
            local _nativeUpdStartedAt = 0
            local _nativeUpdDone = false
            local _nativeUpdPathsApplied = false
            local _nativeUpdReloadTriggered = false
            _G.__host_start_update_check = function()
                _nativeUpdStartedAt = os.clock()
                _nativeUpdDone = false
                _nativeUpdPathsApplied = false
                _nativeUpdReloadTriggered = false
                if type(_G.InuOta) == "table" and type(_G.InuOta.getProgress) == "function" then
                    local okProg, prog = pcall(_G.InuOta.getProgress)
                    local st = (okProg and type(prog) == "table") and tonumber(prog.state) or 0
                    local okRun, running = pcall(_G.InuOta.isRunning)
                    local otaFn = _G.InuOta.checkAndUpdate or _G.InuOta.checkAndUpdateAsync
                    if not (okRun and running) and (st == 0 or st == 6) and type(otaFn) == "function" then
                        pcall(otaFn)
                    end
                end
                return true
            end
            _G.__host_get_update_check_progress = function()
                if _nativeUpdReloadTriggered then
                    return 100, false, true, "reloading", "Cập nhật hoàn tất, vui lòng mở lại game."
                end
                if _nativeUpdDone then
                    return 100, true, false, "up_to_date", ""
                end
                if type(_G.InuOta) ~= "table" or type(_G.InuOta.getProgress) ~= "function" then
                    _nativeUpdDone = true
                    return 100, true, false, "up_to_date", "Đã là phiên bản mới nhất"
                end
                local okProg, p = pcall(_G.InuOta.getProgress)
                if not okProg or type(p) ~= "table" then
                    _nativeUpdDone = true
                    return 100, true, false, "offline", "Không thể kiểm tra cập nhật, đang tải tài nguyên..."
                end
                local st = tonumber(p.state) or 0
                local localVer = tostring(p.localVersion or "")
                local remoteVer = tostring(p.remoteVersion or localVer)
                local totalFiles = tonumber(p.totalFiles) or 0
                local doneFiles = tonumber(p.completedFiles) or 0

                if st == 0 then
                    local okRun, running = pcall(_G.InuOta.isRunning)
                    local otaFn = _G.InuOta.checkAndUpdate or _G.InuOta.checkAndUpdateAsync
                    if not (okRun and running) and type(otaFn) == "function" then
                        pcall(otaFn)
                    end
                    if _nativeUpdStartedAt > 0 and (os.clock() - _nativeUpdStartedAt) > 15 then
                        _nativeUpdDone = true
                        return 100, true, false, "offline", "Đang tải tài nguyên..."
                    end
                    return 15, false, false, "checking", "Đang kiểm tra phiên bản mới nhất..."
                elseif st == 1 then
                    if _nativeUpdStartedAt > 0 and (os.clock() - _nativeUpdStartedAt) > 15 then
                        _nativeUpdDone = true
                        return 100, true, false, "offline", "Không kiểm tra được mạng, đang tải tài nguyên..."
                    end
                    return 25, false, false, "checking", "Đang kiểm tra phiên bản mới nhất..."
                elseif st == 2 or st == 3 then
                    local pct = 5
                    if totalFiles > 0 then
                        pct = math.max(5, math.min(99, math.floor((doneFiles / totalFiles) * 100)))
                    end
                    local msg = string.format("Đang cập nhật phiên bản %s (%d/%d)...", remoteVer ~= "" and remoteVer or "mới", doneFiles, totalFiles)
                    return pct, false, false, "updating", msg
                elseif st == 5 then
                    local verLabel = remoteVer ~= "" and (" (" .. remoteVer .. ")") or ""
                    local alreadyRebootedThisVer = (remoteVer ~= "" and tostring(_G.__INU_NATIVE_OTA_REBOOTED_VER__ or "") == remoteVer)
                    local manualReqAt = tonumber(_G.__INU_MANUAL_OTA_REQ_TIME__ or 0) or 0
                    if manualReqAt > 0 and (os.clock() - manualReqAt) < 0.6 and alreadyRebootedThisVer then
                        return 15, false, false, "checking", "Đang kiểm tra bản cập nhật mới..."
                    end
                    local shouldReboot = doneFiles > 0
                        and (not alreadyRebootedThisVer or _G.__INU_MANUAL_OTA_REQUESTED__)
                    if shouldReboot then
                        local msg = "Cập nhật hoàn tất" .. verLabel .. ", vui lòng mở lại game."
                        local ok, shown = pcall(_G.__INU_TRIGGER_SOFT_REBOOT__, remoteVer, msg)
                        if ok and shown then
                            _nativeUpdReloadTriggered = true
                            _nativeUpdPathsApplied = true
                            return 100, false, true, "reloading", msg
                        end
                    end
                    if not _nativeUpdPathsApplied then
                        _nativeUpdPathsApplied = true
                        if remoteVer ~= "" and remoteVer ~= "r0" then
                            _G.__INU_NATIVE_OTA_APPLIED_VER__ = remoteVer
                        end
                        purgeNativeFileCaches()
                    end
                    _nativeUpdDone = true
                    return 100, true, false, "up_to_date", "Đã áp dụng phiên bản mới nhất" .. verLabel
                elseif st == 4 then
                    _nativeUpdDone = true
                    local verLabel = remoteVer ~= "" and (" (" .. remoteVer .. ")") or ""
                    return 100, true, false, "up_to_date", "Đã là phiên bản mới nhất" .. verLabel
                else
                    _nativeUpdDone = true
                    return 100, true, false, "offline", "Không kiểm tra được cập nhật, đang tải tài nguyên..."
                end
            end
        end

        if forceReinstall or type(_G.__host_check_update_now) ~= "function" then
            _G.__host_check_update_now = function()
                _G.__INU_MANUAL_OTA_REQUESTED__ = true
                _G.__INU_MANUAL_OTA_REQ_TIME__ = os.clock()
                if type(_G.InuOta) == "table" then
                    local otaFn = _G.InuOta.checkAndUpdate or _G.InuOta.checkAndUpdateAsync
                    if type(otaFn) == "function" then
                        pcall(otaFn)
                    end
                end
                return _G.__host_get_app_version and _G.__host_get_app_version() or ""
            end
        end
    end

    _G.__INU_INSTALL_OTA_SOFT_REBOOT_BRIDGES__ = installOtaAndSoftRebootBridges
    installOtaAndSoftRebootBridges(onlyOtaBridges == true)
    if onlyOtaBridges then
        return
    end
    -- No-op PWA install trigger on native builds (prevents errors if ever called)
    if type(_G.__host_trigger_pwa_install) ~= "function" then
        _G.__host_trigger_pwa_install = function() end
    end

    -- Rich Settings host bridges for Native C++ (Windows / Android / iOS)
    if type(_G.__host_get_app_version) ~= "function" then
        _G.__host_get_app_version = function()
            if type(_G.InuOta) == "table" then
                if type(_G.InuOta.getProgress) == "function" then
                    local ok, p = pcall(_G.InuOta.getProgress)
                    if ok and type(p) == "table" then
                        local rv = tostring(p.remoteVersion or "")
                        if rv ~= "" and rv ~= "r0" then return rv end
                        local lv = tostring(p.localVersion or "")
                        if lv ~= "" and lv ~= "r0" then return lv end
                    end
                end
                if type(_G.InuOta.getCurrentVersion) == "function" then
                    local okC, cv = pcall(_G.InuOta.getCurrentVersion)
                    cv = okC and tostring(cv or "") or ""
                    if cv ~= "" and cv ~= "r0" then return cv end
                end
            end
            local applied = tostring(_G.__INU_NATIVE_OTA_APPLIED_VER__ or "")
            if applied ~= "" and applied ~= "r0" then return applied end
            return ""
        end
    end

    if type(_G.__host_get_platform_name) ~= "function" then
        _G.__host_get_platform_name = function()
            local osName = ""
            pcall(function()
                if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
                    local inst = _G.IPlatform:getInstance()
                    if inst and type(inst.getOSType) == "function" then
                        osName = string.lower(tostring(inst:getOSType() or ""))
                    end
                end
            end)
            if osName == "windows" then return "Windows" end
            if osName == "android" then return "Android" end
            if osName == "ios" then return "iOS" end
            return "Native"
        end
    end

    if type(_G.__host_get_vfx_level) ~= "function" then
        _G.__host_get_vfx_level = function()
            if _G.LocalData and type(_G.LocalData.getVfxMode) == "function" then
                return tostring(_G.LocalData:getVfxMode() or "full")
            end
            return tostring(_G.__INU_LUA_VFX_MODE__ or "full")
        end
    end
    if type(_G.__host_set_vfx_level) ~= "function" then
        _G.__host_set_vfx_level = function(mode)
            local m = string.lower(tostring(mode or "full"))
            if m ~= "full" and m ~= "lite" and m ~= "off" then m = "full" end
            _G.__INU_LUA_VFX_MODE__ = m
            if _G.LocalData and type(_G.LocalData.setVfxMode) == "function" then
                pcall(_G.LocalData.setVfxMode, _G.LocalData, m)
            end
            return m
        end
    end

    if type(_G.__host_get_display_resolution) ~= "function" then
        _G.__host_get_display_resolution = function()
            if _G.LocalData and type(_G.LocalData.getDisplayRes) == "function" then
                return tostring(_G.LocalData:getDisplayRes() or "auto")
            end
            return "auto"
        end
    end
    if type(_G.__host_set_display_resolution) ~= "function" then
        _G.__host_set_display_resolution = function(mode)
            local m = string.lower(tostring(mode or "auto"))
            if m ~= "auto" and m ~= "0.75" and m ~= "1.0" and m ~= "1.25" and m ~= "1.5" then m = "auto" end
            if _G.LocalData and type(_G.LocalData.setDisplayRes) == "function" then
                pcall(_G.LocalData.setDisplayRes, _G.LocalData, m)
            end
            -- On native Axmol, adjust content scale safely only if supported without shifting logical coordinates
            pcall(function()
                if type(_G.__native_set_render_scale) == "function" then
                    _G.__native_set_render_scale(m == "auto" and 1.0 or (tonumber(m) or 1.0))
                end
            end)
            return m
        end
    end

    local function _applyNativeSceneScale(mode)
        local s = (mode == "90") and 0.90 or ((mode == "95") and 0.95 or 1.0)
        pcall(function()
            local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
            local scene = dir and dir.getRunningScene and dir:getRunningScene()
            if scene and scene.setScale then
                local ws = dir:getWinSize()
                scene:setAnchorPoint(_G.cc.p(0.5, 0.5))
                if scene.ignoreAnchorPointForPosition then
                    scene:ignoreAnchorPointForPosition(false)
                end
                scene:setPosition(ws.width * 0.5, ws.height * 0.5)
                scene:setScale(s)
            end
        end)
    end
    if type(_G.__host_get_screen_scale) ~= "function" then
        _G.__host_get_screen_scale = function()
            if _G.LocalData and type(_G.LocalData.getScreenScale) == "function" then
                return tostring(_G.LocalData:getScreenScale() or "100")
            end
            return "100"
        end
    end
    if type(_G.__host_set_screen_scale) ~= "function" then
        _G.__host_set_screen_scale = function(mode)
            local m = tostring(mode or "100")
            if m ~= "90" and m ~= "95" and m ~= "100" then m = "100" end
            if _G.LocalData and type(_G.LocalData.setScreenScale) == "function" then
                pcall(_G.LocalData.setScreenScale, _G.LocalData, m)
            end
            _applyNativeSceneScale(m)
            return m
        end
    end

    if type(_G.__host_is_fullscreen) ~= "function" then
        _G.__host_is_fullscreen = function()
            return false
        end
    end
    if type(_G.__host_toggle_fullscreen) ~= "function" then
        _G.__host_toggle_fullscreen = function()
            if type(_G.__native_toggle_fullscreen) == "function" then
                local ok, res = pcall(_G.__native_toggle_fullscreen)
                return ok and res or false
            end
            return false
        end
    end

    if type(_G.__host_check_update_now) ~= "function" then
        _G.__host_check_update_now = function()
            _G.__INU_MANUAL_OTA_REQUESTED__ = true
            if type(_G.InuOta) == "table" then
                local otaFn = _G.InuOta.checkAndUpdate or _G.InuOta.checkAndUpdateAsync
                if type(otaFn) == "function" then
                    pcall(otaFn)
                end
            end
            return _G.__host_get_app_version()
        end
    end
    if type(_G.__host_clear_cache_now) ~= "function" then
        _G.__host_clear_cache_now = function()
            -- IMPORTANT: Never call ax::Director::purgeCachedData() mid-session on Axmol 2.x!
            -- It invokes FontAtlasCache::purgeCachedData(), destroying active outlined TTF
            -- FontAtlas GPU textures (making all enableOutline labels invisible!).
            pcall(function()
                if _G.cc and _G.cc.SpriteFrameCache and type(_G.cc.SpriteFrameCache.getInstance) == "function" then
                    local sfc = _G.cc.SpriteFrameCache:getInstance()
                    if sfc and type(sfc.removeUnusedSpriteFrames) == "function" then
                        pcall(sfc.removeUnusedSpriteFrames, sfc)
                    end
                end
                local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
                if dir and type(dir.getTextureCache) == "function" then
                    local tc = dir:getTextureCache()
                    if tc and type(tc.removeUnusedTextures) == "function" then
                        pcall(tc.removeUnusedTextures, tc)
                    end
                end
            end)
            if type(collectgarbage) == "function" then
                pcall(collectgarbage, "collect")
            end
            return true
        end
    end

    _G.launchStepInfo = _G.launchStepInfo or function(step, subStep, ext)
        if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
            local ok, inst = pcall(_G.IPlatform.getInstance, _G.IPlatform)
            if ok and inst and type(inst.stepInfo) == "function" then
                pcall(inst.stepInfo, inst, tostring(step or ""), tostring(subStep or ""), tostring(ext or ""))
            end
        end
    end

    _G.Random = _G.Random or function(minVal, maxVal)
        if minVal and maxVal then
            return math.random(minVal, maxVal)
        end
        return math.random(100000, 999999)
    end

    _G.ByteToViewStr = _G.ByteToViewStr or function(bytes)
        local n = tonumber(bytes) or 0
        if n >= 1048576 then
            return string.format("%.2f MB", n / 1048576)
        elseif n >= 1024 then
            return string.format("%.1f KB", n / 1024)
        end
        return string.format("%d B", math.floor(n))
    end
end

-- ============================================================================
-- 2. Pure-Lua Base64 + RFC 1321 MD5 + RFC 8259 JSON Fallback
--    (Guarantees AccountManage, MD5.lua, HttpClient, LocalData work even if
--     C++ md5Core / cjson / CommunicationDataEncodeClass are not pre-bound.)
-- ============================================================================

local B64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_INV = {}
for i = 1, #B64_CHARS do
    B64_INV[string.byte(B64_CHARS, i)] = i - 1
end

local function base64Encode(data)
    data = tostring(data or "")
    local out = {}
    local len = #data
    local idx = 1
    while idx <= len do
        local a = string.byte(data, idx) or 0
        local b = string.byte(data, idx + 1)
        local c = string.byte(data, idx + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1 = math.floor(n / 262144) % 64
        local c2 = math.floor(n / 4096) % 64
        local c3 = math.floor(n / 64) % 64
        local c4 = n % 64
        out[#out + 1] = string.sub(B64_CHARS, c1 + 1, c1 + 1)
        out[#out + 1] = string.sub(B64_CHARS, c2 + 1, c2 + 1)
        out[#out + 1] = b and string.sub(B64_CHARS, c3 + 1, c3 + 1) or "="
        out[#out + 1] = c and string.sub(B64_CHARS, c4 + 1, c4 + 1) or "="
        idx = idx + 3
    end
    return table.concat(out)
end

local function base64Decode(str)
    str = tostring(str or ""):gsub("%s+", "")
    local out = {}
    local len = #str
    local i = 1
    while i <= len do
        local b1 = B64_INV[string.byte(str, i)]
        local b2 = B64_INV[string.byte(str, i + 1)]
        local b3 = B64_INV[string.byte(str, i + 2)]
        local b4 = B64_INV[string.byte(str, i + 3)]
        if b1 and b2 then
            local n = b1 * 262144 + b2 * 4096 + (b3 or 0) * 64 + (b4 or 0)
            out[#out + 1] = string.char(math.floor(n / 65536) % 256)
            if b3 then
                out[#out + 1] = string.char(math.floor(n / 256) % 256)
            end
            if b4 then
                out[#out + 1] = string.char(n % 256)
            end
        end
        i = i + 4
    end
    return table.concat(out)
end

local function looksLikePlainJson(str)
    if type(str) ~= "string" then
        return false
    end
    local trimmed = str:match("^%s*(.-)%s*$") or ""
    if #trimmed < 2 then
        return false
    end
    local first = string.sub(trimmed, 1, 1)
    local last = string.sub(trimmed, -1)
    return (first == "{" and last == "}") or (first == "[" and last == "]")
end

-- Pure-Lua 32-bit bitwise helpers (works identically on LuaJIT 2.1, Lua 5.1, 5.3, 5.4)
local bitlib = _G.bit or _G.bit32
local band, bor, bxor, bnot, lrotate
if bitlib and bitlib.band and bitlib.bor and bitlib.bxor and bitlib.bnot and (bitlib.rol or bitlib.lrotate) then
    local _band, _bor, _bxor, _bnot = bitlib.band, bitlib.bor, bitlib.bxor, bitlib.bnot
    local _rol = bitlib.rol or bitlib.lrotate
    band = function(a, b) return _band(a, b) % 4294967296 end
    bor = function(a, b) return _bor(a, b) % 4294967296 end
    bxor = function(a, b) return _bxor(a, b) % 4294967296 end
    bnot = function(a) return _bnot(a) % 4294967296 end
    lrotate = function(x, n) return _rol(x, n) % 4294967296 end
else
    local function bitop(a, b, fn)
        local res, p = 0, 1
        a = a % 4294967296
        b = b % 4294967296
        for _ = 1, 32 do
            local aa, bb = a % 2, b % 2
            if fn(aa, bb) then res = res + p end
            a = (a - aa) / 2
            b = (b - bb) / 2
            p = p * 2
        end
        return res
    end
    band = function(a, b) return bitop(a, b, function(x, y) return x == 1 and y == 1 end) end
    bor = function(a, b) return bitop(a, b, function(x, y) return x == 1 or y == 1 end) end
    bxor = function(a, b) return bitop(a, b, function(x, y) return x ~= y end) end
    bnot = function(a) return 4294967295 - (a % 4294967296) end
    lrotate = function(x, n)
        x = x % 4294967296
        local p = 2 ^ n
        local hi = math.floor(x / (2 ^ (32 - n)))
        return (x * p) % 4294967296 + hi
    end
end

local MD5_K = {
    0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
    0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
    0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
    0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
    0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
    0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
    0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
    0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
}
local MD5_S = {
    7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
    5,  9, 14, 20, 5,  9, 14, 20, 5,  9, 14, 20, 5,  9, 14, 20,
    4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
    6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
}

local function le32(n)
    local b1 = n % 256
    local b2 = math.floor(n / 256) % 256
    local b3 = math.floor(n / 65536) % 256
    local b4 = math.floor(n / 16777216) % 256
    return string.char(b1, b2, b3, b4)
end

local function pureMd5Raw(msg)
    msg = tostring(msg or "")
    local msgLen = #msg
    local bitLenLo = (msgLen * 8) % 4294967296
    local bitLenHi = math.floor((msgLen * 8) / 4294967296)
    local padLen = (56 - ((msgLen + 1) % 64)) % 64
    msg = msg .. "\128" .. string.rep("\0", padLen) .. le32(bitLenLo) .. le32(bitLenHi)

    local a0, b0, c0, d0 = 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476
    local M32 = {}
    for offset = 1, #msg, 64 do
        for j = 0, 15 do
            local p = offset + j * 4
            local c1, c2, c3, c4 = string.byte(msg, p, p + 3)
            M32[j] = c1 + c2 * 256 + c3 * 65536 + c4 * 16777216
        end
        local A, B, C, D = a0, b0, c0, d0
        for i = 0, 63 do
            local F, g
            if i < 16 then
                F = bor(band(B, C), band(bnot(B), D))
                g = i
            elseif i < 32 then
                F = bor(band(D, B), band(bnot(D), C))
                g = (5 * i + 1) % 16
            elseif i < 48 then
                F = bxor(bxor(B, C), D)
                g = (3 * i + 5) % 16
            else
                F = bxor(C, bor(B, bnot(D)))
                g = (7 * i) % 16
            end
            local tmp = (A + F + MD5_K[i + 1] + M32[g]) % 4294967296
            A = D
            D = C
            C = B
            B = (B + lrotate(tmp, MD5_S[i + 1])) % 4294967296
        end
        a0 = (a0 + A) % 4294967296
        b0 = (b0 + B) % 4294967296
        c0 = (c0 + C) % 4294967296
        d0 = (d0 + D) % 4294967296
    end
    return le32(a0) .. le32(b0) .. le32(c0) .. le32(d0)
end

local function pureMd5Hex(msg)
    local raw = pureMd5Raw(msg)
    return (string.gsub(raw, ".", function(ch)
        return string.format("%02x", string.byte(ch))
    end))
end

local function installCryptoAndJsonShims()
    -- Ensure BOTH `bit` and `bit32` exist (Lua 5.4 removed bit32; CSCommon/LMMath/Bit.lua uses bit32)
    if type(_G.bit) ~= "table" then
        _G.bit = {}
    end
    local function _to32(x)
        return math.floor(tonumber(x) or 0) % 4294967296
    end
    _G.bit.band    = _G.bit.band    or band
    _G.bit.bor     = _G.bit.bor     or bor
    _G.bit.bxor    = _G.bit.bxor    or bxor
    _G.bit.bnot    = _G.bit.bnot    or bnot
    _G.bit.rol     = _G.bit.rol     or lrotate
    _G.bit.lrotate = _G.bit.lrotate or _G.bit.rol
    _G.bit.ror     = _G.bit.ror     or function(x, n) return _G.bit.rol(x, (32 - (n % 32)) % 32) end
    _G.bit.rrotate = _G.bit.rrotate or _G.bit.ror
    _G.bit.lshift  = _G.bit.lshift  or function(x, n) return (_to32(x) * (2 ^ (n % 32))) % 4294967296 end
    _G.bit.rshift  = _G.bit.rshift  or function(x, n) return math.floor(_to32(x) / (2 ^ (n % 32))) % 4294967296 end
    _G.bit.arshift = _G.bit.arshift or function(x, n)
        local v = _to32(x)
        n = n % 32
        if v >= 2147483648 then
            local shifted = math.floor(v / (2 ^ n))
            local mask = (4294967296 - (2 ^ (32 - n))) % 4294967296
            return bor(shifted, mask)
        end
        return math.floor(v / (2 ^ n))
    end
    _G.bit.tobit   = _G.bit.tobit   or _to32
    _G.bit.tohex   = _G.bit.tohex   or function(x, n) return string.format("%0" .. tostring(n or 8) .. "x", _to32(x)) end
    _G.bit.bswap   = _G.bit.bswap   or function(x)
        local v = _to32(x)
        return bor(
            bor(
                _G.bit.lshift(band(v, 0xFF), 24),
                _G.bit.lshift(band(v, 0xFF00), 8)
            ),
            bor(
                _G.bit.rshift(band(v, 0xFF0000), 8),
                _G.bit.rshift(band(v, 0xFF000000), 24)
            )
        )
    end
    if type(_G.bit32) ~= "table" then
        _G.bit32 = {
            band    = _G.bit.band,
            bor     = _G.bit.bor,
            bxor    = _G.bit.bxor,
            bnot    = _G.bit.bnot,
            lshift  = _G.bit.lshift,
            rshift  = _G.bit.rshift,
            arshift = _G.bit.arshift,
            lrotate = _G.bit.rol,
            rrotate = _G.bit.ror,
            btest   = function(a, b) return _G.bit.band(a, b) ~= 0 end,
            extract = function(n, field, width)
                width = width or 1
                return math.floor(_to32(n) / (2 ^ field)) % (2 ^ width)
            end,
            replace = function(n, v, field, width)
                width = width or 1
                local mask = ((2 ^ width) - 1) * (2 ^ field)
                return bor(band(_to32(n), bnot(mask)), band(_to32(v) * (2 ^ field), mask))
            end,
        }
    end
    if package and package.loaded then
        package.loaded["bit"] = package.loaded["bit"] or _G.bit
        package.loaded["bit32"] = package.loaded["bit32"] or _G.bit32
    end

    -- md5Core & Common.MD5 preload so `require("Common.MD5")` works cleanly on Lua 5.4
    if not package.loaded["md5Core"] and not package.preload["md5Core"] then
        package.preload["md5Core"] = function()
            if type(_G.md5Core) == "table" and type(_G.md5Core.sum) == "function" then
                return _G.md5Core
            end
            return {
                sum = pureMd5Raw,
                sumhexa = pureMd5Hex,
            }
        end
    end
    if type(_G.md5Core) ~= "table" then
        _G.md5Core = {
            sum = pureMd5Raw,
            sumhexa = pureMd5Hex,
        }
    end
    if type(_G.MD5) ~= "table" then
        _G.MD5 = {
            sum = _G.md5Core.sum or pureMd5Raw,
            sumhexa = _G.md5Core.sumhexa or pureMd5Hex,
        }
    else
        _G.MD5.sum = _G.MD5.sum or _G.md5Core.sum or pureMd5Raw
        _G.MD5.sumhexa = _G.MD5.sumhexa or _G.md5Core.sumhexa or pureMd5Hex
    end
    if package and package.loaded then
        package.loaded["Common.MD5"] = _G.MD5
        package.loaded["MD5"] = _G.MD5
    end

    -- CommunicationDataEncodeClass:
    -- CRITICAL: Cloudflare Workers `/api/sdk/*` returns PLAIN JSON (not Base64).
    -- Wrap DecryptDataWithBase64 so plain JSON passes through untouched while
    -- Base64 payloads (e.g., legacy encrypted LocalData) still decode cleanly.
    if type(_G.CommunicationDataEncodeClass) ~= "table" then
        local Enc = {}
        Enc.__index = Enc
        function Enc:new()
            return setmetatable({ _key = "" }, self)
        end
        function Enc:new_local()
            return self:new()
        end
        function Enc:SetKey(key)
            self._key = tostring(key or "")
        end
        function Enc:EncryptDataAndBase64(str, len)
            local s = tostring(str or "")
            if len and len > 0 and len < #s then
                s = string.sub(s, 1, len)
            end
            return base64Encode(s)
        end
        local function isStrictBase64(s)
            if type(s) ~= "string" then return false end
            local n = #s
            if n < 4 or (n % 4) ~= 0 then return false end
            if s:match("^[A-Za-z0-9+/]+=?=?$") == nil then return false end
            -- Short bare alphanumeric tokens (e.g. 4-char names "Penn", "HuuD") are plain text, not Base64
            if n < 8 and not s:find("[+/=]") then return false end
            return true
        end
        local function isPrintableUtf8(s)
            if type(s) ~= "string" or #s == 0 then return false end
            local i, n = 1, #s
            while i <= n do
                local b1 = string.byte(s, i)
                if b1 <= 0x7F then
                    if (b1 < 32 and b1 ~= 9 and b1 ~= 10 and b1 ~= 13) or b1 == 0x7F then
                        return false
                    end
                    i = i + 1
                elseif b1 >= 0xC2 and b1 <= 0xDF then
                    if i + 1 > n then return false end
                    local b2 = string.byte(s, i + 1)
                    if b2 < 0x80 or b2 > 0xBF then return false end
                    i = i + 2
                elseif b1 >= 0xE0 and b1 <= 0xEF then
                    if i + 2 > n then return false end
                    local b2, b3 = string.byte(s, i + 1, i + 2)
                    if b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF then return false end
                    if b1 == 0xE0 and b2 < 0xA0 then return false end
                    if b1 == 0xED and b2 >= 0xA0 then return false end
                    i = i + 3
                elseif b1 >= 0xF0 and b1 <= 0xF4 then
                    if i + 3 > n then return false end
                    local b2, b3, b4 = string.byte(s, i + 1, i + 3)
                    if b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF or b4 < 0x80 or b4 > 0xBF then return false end
                    if b1 == 0xF0 and b2 < 0x90 then return false end
                    if b1 == 0xF4 and b2 > 0x8F then return false end
                    i = i + 4
                else
                    return false
                end
            end
            return true
        end
        function Enc:DecryptDataWithBase64(str)
            local s = tostring(str or "")
            if looksLikePlainJson(s) or not isStrictBase64(s) then
                return s
            end
            local decoded = base64Decode(s)
            if decoded and #decoded > 0 and isPrintableUtf8(decoded) then
                return decoded
            end
            return s
        end
        _G.CommunicationDataEncodeClass = Enc
    else
        local Enc = _G.CommunicationDataEncodeClass
        if not Enc.new_local and Enc.new then
            Enc.new_local = Enc.new
        end
        if type(Enc.DecryptDataWithBase64) == "function" and not Enc.__inuPlainJsonWrapped then
            local origDecrypt = Enc.DecryptDataWithBase64
            local function isStrictBase64Wrap(s)
                if type(s) ~= "string" then return false end
                local n = #s
                if n < 4 or (n % 4) ~= 0 then return false end
                if s:match("^[A-Za-z0-9+/]+=?=?$") == nil then return false end
                if n < 8 and not s:find("[+/=]") then return false end
                return true
            end
            local function isPrintableUtf8Wrap(s)
                if type(s) ~= "string" or #s == 0 then return false end
                local i, n = 1, #s
                while i <= n do
                    local b1 = string.byte(s, i)
                    if b1 <= 0x7F then
                        if (b1 < 32 and b1 ~= 9 and b1 ~= 10 and b1 ~= 13) or b1 == 0x7F then
                            return false
                        end
                        i = i + 1
                    elseif b1 >= 0xC2 and b1 <= 0xDF then
                        if i + 1 > n then return false end
                        local b2 = string.byte(s, i + 1)
                        if b2 < 0x80 or b2 > 0xBF then return false end
                        i = i + 2
                    elseif b1 >= 0xE0 and b1 <= 0xEF then
                        if i + 2 > n then return false end
                        local b2, b3 = string.byte(s, i + 1, i + 2)
                        if b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF then return false end
                        if b1 == 0xE0 and b2 < 0xA0 then return false end
                        if b1 == 0xED and b2 >= 0xA0 then return false end
                        i = i + 3
                    elseif b1 >= 0xF0 and b1 <= 0xF4 then
                        if i + 3 > n then return false end
                        local b2, b3, b4 = string.byte(s, i + 1, i + 3)
                        if b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF or b4 < 0x80 or b4 > 0xBF then return false end
                        if b1 == 0xF0 and b2 < 0x90 then return false end
                        if b1 == 0xF4 and b2 > 0x8F then return false end
                        i = i + 4
                    else
                        return false
                    end
                end
                return true
            end
            Enc.DecryptDataWithBase64 = function(self, str, ...)
                local s = tostring(str or "")
                if looksLikePlainJson(s) or not isStrictBase64Wrap(s) then
                    return s
                end
                local ok, out = pcall(origDecrypt, self, s, ...)
                if ok and type(out) == "string" and #out > 0 and isPrintableUtf8Wrap(out) then
                    return out
                end
                local dec = base64Decode(s)
                if dec and #dec > 0 and isPrintableUtf8Wrap(dec) then
                    return dec
                end
                return s
            end
            Enc.__inuPlainJsonWrapped = true
        end
    end

    -- Pure-Lua RFC 8259 UTF-8 JSON codec fallback (handles \uXXXX Vietnamese + \/ escapes)
    local function encodeUtf8(cp)
        if cp <= 0x7F then
            return string.char(cp)
        elseif cp <= 0x7FF then
            return string.char(0xC0 + math.floor(cp / 64), 0x80 + (cp % 64))
        elseif cp <= 0xFFFF then
            return string.char(
                0xE0 + math.floor(cp / 4096),
                0x80 + (math.floor(cp / 64) % 64),
                0x80 + (cp % 64)
            )
        else
            return string.char(
                0xF0 + math.floor(cp / 262144),
                0x80 + (math.floor(cp / 4096) % 64),
                0x80 + (math.floor(cp / 64) % 64),
                0x80 + (cp % 64)
            )
        end
    end

    local function jsonEscapeStr(s)
        return '"' .. s:gsub('[%z\1-\31\\"]', function(ch)
            local map = {
                ['\\'] = '\\\\',
                ['"']  = '\\"',
                ['\b'] = '\\b',
                ['\f'] = '\\f',
                ['\n'] = '\\n',
                ['\r'] = '\\r',
                ['\t'] = '\\t',
            }
            return map[ch] or string.format("\\u%04x", string.byte(ch))
        end) .. '"'
    end

    local function jsonEncode(val, seen)
        local t = type(val)
        if val == nil then
            return "null"
        elseif t == "boolean" then
            return val and "true" or "false"
        elseif t == "number" then
            if val ~= val or val == math.huge or val == -math.huge then
                return "0"
            end
            return tostring(val)
        elseif t == "string" then
            return jsonEscapeStr(val)
        elseif t == "table" then
            seen = seen or {}
            if seen[val] then
                return "null"
            end
            seen[val] = true
            local maxIdx, count = 0, 0
            local isArr = true
            for k in pairs(val) do
                count = count + 1
                if type(k) == "number" and k >= 1 and math.floor(k) == k then
                    if k > maxIdx then maxIdx = k end
                else
                    isArr = false
                end
            end
            local res
            if isArr and count > 0 and maxIdx == count then
                local parts = {}
                for i = 1, maxIdx do
                    parts[i] = jsonEncode(val[i], seen)
                end
                res = "[" .. table.concat(parts, ",") .. "]"
            elseif count == 0 then
                res = "[]"
            else
                local parts = {}
                for k, v in pairs(val) do
                    local vt = type(v)
                    if vt ~= "function" and vt ~= "userdata" and vt ~= "thread" then
                        parts[#parts + 1] = jsonEscapeStr(tostring(k)) .. ":" .. jsonEncode(v, seen)
                    end
                end
                res = "{" .. table.concat(parts, ",") .. "}"
            end
            seen[val] = nil
            return res
        end
        return "null"
    end

    local function jsonDecode(str)
        if type(str) ~= "string" then
            return nil
        end
        local len = #str
        local pos = 1
        local function skipWs()
            while pos <= len do
                local b = string.byte(str, pos)
                if b == 32 or b == 9 or b == 10 or b == 13 then
                    pos = pos + 1
                else
                    break
                end
            end
        end
        local parseValue
        local function parseString()
            pos = pos + 1 -- skip opening "
            local out = {}
            while pos <= len do
                local b = string.byte(str, pos)
                if b == 34 then -- "
                    pos = pos + 1
                    return table.concat(out)
                elseif b == 92 then -- \
                    pos = pos + 1
                    local esc = string.sub(str, pos, pos)
                    if esc == '"' or esc == "\\" or esc == "/" then
                        out[#out + 1] = esc
                        pos = pos + 1
                    elseif esc == "b" then out[#out + 1] = "\b"; pos = pos + 1
                    elseif esc == "f" then out[#out + 1] = "\f"; pos = pos + 1
                    elseif esc == "n" then out[#out + 1] = "\n"; pos = pos + 1
                    elseif esc == "r" then out[#out + 1] = "\r"; pos = pos + 1
                    elseif esc == "t" then out[#out + 1] = "\t"; pos = pos + 1
                    elseif esc == "u" then
                        local hex = string.sub(str, pos + 1, pos + 4)
                        local cp = tonumber(hex, 16) or 0
                        pos = pos + 5
                        if cp >= 0xD800 and cp <= 0xDBFF and string.sub(str, pos, pos + 1) == "\\u" then
                            local hex2 = string.sub(str, pos + 2, pos + 5)
                            local cp2 = tonumber(hex2, 16)
                            if cp2 and cp2 >= 0xDC00 and cp2 <= 0xDFFF then
                                cp = 0x10000 + (cp - 0xD800) * 1024 + (cp2 - 0xDC00)
                                pos = pos + 6
                            end
                        end
                        out[#out + 1] = encodeUtf8(cp)
                    else
                        out[#out + 1] = esc
                        pos = pos + 1
                    end
                else
                    local nextSpecial = str:find('["\\]', pos)
                    if not nextSpecial then
                        out[#out + 1] = string.sub(str, pos)
                        pos = len + 1
                        break
                    else
                        out[#out + 1] = string.sub(str, pos, nextSpecial - 1)
                        pos = nextSpecial
                    end
                end
            end
            return table.concat(out)
        end
        local function parseArray()
            pos = pos + 1
            local arr = {}
            skipWs()
            if string.byte(str, pos) == 93 then -- ]
                pos = pos + 1
                return arr
            end
            while pos <= len do
                skipWs()
                arr[#arr + 1] = parseValue()
                skipWs()
                local b = string.byte(str, pos)
                if b == 44 then -- ,
                    pos = pos + 1
                elseif b == 93 then -- ]
                    pos = pos + 1
                    return arr
                else
                    break
                end
            end
            return arr
        end
        local function parseObject()
            pos = pos + 1
            local obj = {}
            skipWs()
            if string.byte(str, pos) == 125 then -- }
                pos = pos + 1
                return obj
            end
            while pos <= len do
                skipWs()
                if string.byte(str, pos) ~= 34 then
                    break
                end
                local key = parseString()
                skipWs()
                if string.byte(str, pos) == 58 then -- :
                    pos = pos + 1
                end
                skipWs()
                obj[key] = parseValue()
                skipWs()
                local b = string.byte(str, pos)
                if b == 44 then -- ,
                    pos = pos + 1
                elseif b == 125 then -- }
                    pos = pos + 1
                    return obj
                else
                    break
                end
            end
            return obj
        end
        parseValue = function()
            skipWs()
            local b = string.byte(str, pos)
            if not b then return nil end
            if b == 34 then return parseString()
            elseif b == 123 then return parseObject()
            elseif b == 91 then return parseArray()
            elseif string.sub(str, pos, pos + 3) == "true" then pos = pos + 4; return true
            elseif string.sub(str, pos, pos + 4) == "false" then pos = pos + 5; return false
            elseif string.sub(str, pos, pos + 3) == "null" then pos = pos + 4; return nil
            else
                local numStr = str:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
                if numStr and #numStr > 0 then
                    pos = pos + #numStr
                    return tonumber(numStr)
                end
                pos = pos + 1
                return nil
            end
        end
        skipWs()
        if pos > len then return nil end
        return parseValue()
    end

    -- Prefer native lua-cjson if compiled into Axmol; otherwise install UTF-8 fallback
    local okCjson, nativeCjson = pcall(require, "cjson")
    if okCjson and type(nativeCjson) == "table" and type(nativeCjson.decode) == "function" then
        _G.cjson = nativeCjson
    else
        local fallbackCjson = {
            encode = jsonEncode,
            decode = jsonDecode,
            null = nil,
        }
        _G.cjson = _G.cjson or fallbackCjson
        package.loaded["cjson"] = _G.cjson
    end

    -- Runtime probe for Lua 5.4 float-vs-integer subtype on older binaries before C++ rebuild:
    -- Ensures tostring(id) is "1" (never "1.0") and 64-bit Gold (8999999996754060) stays exact integer.
    if math.type and math.tointeger and type(_G.cjson) == "table" and type(_G.cjson.decode) == "function"
       and not _G.cjson.__inuIntChecked then
        _G.cjson.__inuIntChecked = true
        local okProbe, probeTbl = pcall(_G.cjson.decode, '{"k":1}')
        if okProbe and type(probeTbl) == "table" and math.type(probeTbl.k) == "float" then
            local rawDecode = _G.cjson.decode
            local toint = math.tointeger
            local function fixIntegers(v)
                local vt = type(v)
                if vt == "number" then
                    return toint(v) or v
                elseif vt == "table" then
                    for k, val in pairs(v) do
                        local t = type(val)
                        if t == "number" then
                            local iv = toint(val)
                            if iv ~= nil then rawset(v, k, iv) end
                        elseif t == "table" then
                            fixIntegers(val)
                        end
                    end
                end
                return v
            end
            _G.cjson.decode = function(str, ...)
                return fixIntegers(rawDecode(str, ...))
            end
        end
        if type(_G.cjson.encode) == "function" then
            local okEnc, encProbe = pcall(_G.cjson.encode, { g = 8999999996754060 })
            if okEnc and type(encProbe) == "string" and (encProbe:find("[eE]") or encProbe:find("%.")) then
                _G.cjson.encode = jsonEncode
            end
        end
    end

    M._jsonEncode = _G.cjson.encode or jsonEncode
    M._jsonDecode = _G.cjson.decode or jsonDecode

    -- Pre-register fast UTF-8 `json` and preload `cocos.cocos2d.json` / `CSCommon.jsonlua`
    -- so Lua 5.1 `module("json")` never aborts `cocos.init` on PlainLua 5.4.
    local function jsonNull() return jsonNull end
    _G.json = _G.json or {}
    _G.json.encode = M._jsonEncode
    _G.json.decode = M._jsonDecode
    _G.json.null = _G.json.null or jsonNull
    _G._json = _G._json or {}
    _G._json.encode = M._jsonEncode
    _G._json.decode = M._jsonDecode
    _G._json._encode = M._jsonEncode
    _G._json._decode = M._jsonDecode
    _G._json.null = _G._json.null or jsonNull
    if package and package.loaded then
        package.loaded["cocos.cocos2d.json"] = _G.json
        package.loaded["json"] = _G.json
        package.loaded["CSCommon.jsonlua"] = _G._json
    end
end

-- ============================================================================
-- 3. Axmol 2.x -> Cocos2d-x 3.x Namespace Aliases (`ax.*` -> `cc.*`/`ccui.*`)
-- ============================================================================

local function isEmptyPlaceholder(v)
    return type(v) == "table" and next(v) == nil and getmetatable(v) == nil
end

local function mirrorNamespace(srcTbl, dstTbl)
    if type(srcTbl) ~= "table" then
        return dstTbl
    end
    dstTbl = dstTbl or {}
    for k, v in pairs(srcTbl) do
        if dstTbl[k] == nil or isEmptyPlaceholder(dstTbl[k]) then
            dstTbl[k] = v
        end
    end
    -- Also attach __index fallback so dynamically added ax.* keys resolve through cc.*
    local mt = getmetatable(dstTbl)
    if not mt then
        setmetatable(dstTbl, { __index = srcTbl })
    end
    return dstTbl
end

local function installAxmolAliases()
    _G.cc = _G.cc or {}
    _G.ccui = _G.ccui or {}
    _G.ccext = _G.ccext or {}
    _G.ccexp = _G.ccexp or {}
    _G.ccb = _G.ccb or {}
    _G.sp = _G.sp or {}
    do
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        if type(reg) == "table" and type(reg["sp.SkeletonAnimation"]) == "table" then
            if _G.sp.SkeletonAnimation == nil or isEmptyPlaceholder(_G.sp.SkeletonAnimation) then
                _G.sp.SkeletonAnimation = reg["sp.SkeletonAnimation"]
            end
            if _G.sp.SkeletonRenderer == nil or isEmptyPlaceholder(_G.sp.SkeletonRenderer) then
                _G.sp.SkeletonRenderer = reg["sp.SkeletonAnimation"]
            end
        end
    end

    if type(_G.ax) == "table" then
        mirrorNamespace(_G.ax, _G.cc)
        if type(_G.ax.ui) == "table" then
            mirrorNamespace(_G.ax.ui, _G.ccui)
        end
        if type(_G.ax.ext) == "table" then
            mirrorNamespace(_G.ax.ext, _G.ccext)
            mirrorNamespace(_G.ax.ext, _G.cc)
        end
    end
    if type(_G.axui) == "table" then
        mirrorNamespace(_G.axui, _G.ccui)
    end
    if type(_G.axext) == "table" then
        mirrorNamespace(_G.axext, _G.ccext)
        mirrorNamespace(_G.axext, _G.cc)
    end
    if type(_G.axexp) == "table" then
        mirrorNamespace(_G.axexp, _G.ccexp)
    end
    if type(_G.axb) == "table" then
        mirrorNamespace(_G.axb, _G.ccb)
    end

    -- Common class aliases between Cocos2d-x 3.x and Axmol 2.x (overwrite empty {} placeholders too)
    if _G.ccui.Scale9Sprite and (_G.cc.Scale9Sprite == nil or isEmptyPlaceholder(_G.cc.Scale9Sprite)) then
        _G.cc.Scale9Sprite = _G.ccui.Scale9Sprite
    end
    if _G.ccui.EditBox and (_G.cc.EditBox == nil or isEmptyPlaceholder(_G.cc.EditBox)) then
        _G.cc.EditBox = _G.ccui.EditBox
    end
    if _G.cc.Control == nil or isEmptyPlaceholder(_G.cc.Control) then
        _G.cc.Control = {
            create = function()
                if _G.cc.Node and type(_G.cc.Node.create) == "function" then
                    return _G.cc.Node:create()
                end
                return nil
            end,
        }
    end
    if _G.cc.Application and (_G.CCApplication == nil or isEmptyPlaceholder(_G.CCApplication)) then
        _G.CCApplication = _G.cc.Application
    end
    if _G.cc.Director and (_G.CCDirector == nil or isEmptyPlaceholder(_G.CCDirector)) then
        _G.CCDirector = _G.cc.Director
    end

    -- Axmol 2.x renamed Director:getOpenGLView -> getRenderView (and marks getRenderView @lua NA in Director.h!),
    -- setDisplayStats -> setStatsDisplay, GLView -> RenderView.
    -- Build a real C++-backed RenderView proxy (via __native_rv_* bindings in LuaCompatBindings.cpp) as fallback
    -- whenever Axmol's Lua bindings omit getOpenGLView / getRenderView, and patch cc.Director, ax.Director, AND
    -- the live userdata metatable so `sharedDirector:getOpenGLView()` ALWAYS succeeds (fixes Display.lua:41 crash!).
    local function createNativeRenderViewProxy()
        local proxy = {}
        function proxy:getFrameSize()
            if type(_G.__native_rv_get_frame_size) == "function" then
                return _G.__native_rv_get_frame_size()
            end
            if _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
                local okD, d = pcall(_G.cc.Director.getInstance, _G.cc.Director)
                if okD and d and type(d.getWinSizeInPixels) == "function" then
                    return d:getWinSizeInPixels()
                elseif okD and d and type(d.getWinSize) == "function" then
                    return d:getWinSize()
                end
            end
            return { width = 1136, height = 640 }
        end
        function proxy:getDesignResolutionSize()
            if type(_G.__native_rv_get_design_size) == "function" then
                return _G.__native_rv_get_design_size()
            end
            return self:getFrameSize()
        end
        function proxy:setDesignResolutionSize(w, h, policy)
            if type(_G.__native_rv_set_design_size) == "function" then
                local dw = tonumber(w) or 1136
                local dh = tonumber(h) or 640
                local pol = tonumber(policy) or 1
                -- On Windows desktop, Display.lua passes NO_BORDER (1), which crops top/bottom HUD
                -- when the window is maximized (e.g. 1920x1000 with titlebar + taskbar).
                -- Map NO_BORDER -> EXACT_FIT (within 14:9..24:9) or SHOW_ALL (outside), leaving Android/iOS untouched.
                if pol == 1 then
                    local isWin = false
                    pcall(function()
                        if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
                            local inst = _G.IPlatform:getInstance()
                            if inst and type(inst.getOSType) == "function" then
                                isWin = (string.lower(tostring(inst:getOSType() or "")) == "windows")
                            end
                        end
                    end)
                    if not isWin then
                        pcall(function()
                            if _G.cc and _G.cc.Application and type(_G.cc.Application.getInstance) == "function" then
                                local app = _G.cc.Application:getInstance()
                                if app and type(app.getTargetPlatform) == "function" then
                                    isWin = (app:getTargetPlatform() == (_G.cc.PLATFORM_OS_WINDOWS or 0))
                                end
                            end
                        end)
                    end
                    if isWin then
                        local fs = self:getFrameSize()
                        local fw = (fs and tonumber(fs.width)) or dw
                        local fh = (fs and tonumber(fs.height)) or dh
                        local aspect = (fh > 0) and (fw / fh) or (dw / dh)
                        pol = (aspect >= (14 / 9) and aspect <= (24 / 9)) and 0 or 2
                    end
                end
                return _G.__native_rv_set_design_size(dw, dh, pol)
            end
            return true
        end
        function proxy:getVisibleSize()
            if type(_G.__native_rv_get_visible_size) == "function" then
                return _G.__native_rv_get_visible_size()
            end
            return self:getFrameSize()
        end
        function proxy:getVisibleOrigin()
            if type(_G.__native_rv_get_visible_origin) == "function" then
                return _G.__native_rv_get_visible_origin()
            end
            return { x = 0, y = 0 }
        end
        function proxy:getScaleX()
            if type(_G.__native_rv_get_scale) == "function" then
                local sx = _G.__native_rv_get_scale()
                return sx or 1.0
            end
            return 1.0
        end
        function proxy:getScaleY()
            if type(_G.__native_rv_get_scale) == "function" then
                local _, sy = _G.__native_rv_get_scale()
                return sy or 1.0
            end
            return 1.0
        end
        function proxy:isOpenGLReady() return true end
        function proxy:setViewName() end
        return proxy
    end
    local compatRenderViewProxy = createNativeRenderViewProxy()

    local function patchDirectorTable(dirTbl, dirInst)
        if type(dirTbl) ~= "table" then return end
        local idxTbl = rawget(dirTbl, "__index")
        local function setMethod(name, fn)
            if type(fn) ~= "function" then return end
            if type(idxTbl) == "table" and rawget(idxTbl, name) == nil then
                rawset(idxTbl, name, fn)
            end
            if rawget(dirTbl, name) == nil then
                rawset(dirTbl, name, fn)
            end
        end

        local nativeGetRv = (dirInst and (dirInst.getOpenGLView or dirInst.getRenderView or dirInst.getGLView))
            or dirTbl.getOpenGLView or dirTbl.getRenderView or dirTbl.getGLView
        if type(nativeGetRv) ~= "function" then
            nativeGetRv = function() return compatRenderViewProxy end
        end
        setMethod("getOpenGLView", nativeGetRv)
        setMethod("getRenderView", nativeGetRv)

        local nativeSetRv = (dirInst and (dirInst.setOpenGLView or dirInst.setRenderView or dirInst.setGLView))
            or dirTbl.setOpenGLView or dirTbl.setRenderView or dirTbl.setGLView
        if type(nativeSetRv) ~= "function" then
            nativeSetRv = function() end
        end
        setMethod("setOpenGLView", nativeSetRv)

        local nativeSetStats = (dirInst and (dirInst.setDisplayStats or dirInst.setStatsDisplay))
            or dirTbl.setDisplayStats or dirTbl.setStatsDisplay
        if type(nativeSetStats) ~= "function" then
            nativeSetStats = function(_, flag)
                if type(_G.__native_dir_set_stats) == "function" then
                    _G.__native_dir_set_stats(flag == true)
                end
            end
        end
        setMethod("setDisplayStats", nativeSetStats)

        local nativeIsStats = (dirInst and (dirInst.isDisplayStats or dirInst.isStatsDisplay))
            or dirTbl.isDisplayStats or dirTbl.isStatsDisplay
        if type(nativeIsStats) ~= "function" then
            nativeIsStats = function() return false end
        end
        setMethod("isDisplayStats", nativeIsStats)

        local nativeGetSafeArea = (dirInst and dirInst.getSafeAreaRect) or dirTbl.getSafeAreaRect
        if type(nativeGetSafeArea) ~= "function" then
            nativeGetSafeArea = function(self)
                if type(_G.__native_dir_get_safe_area_rect) == "function" then
                    return _G.__native_dir_get_safe_area_rect()
                end
                local ws = (self and type(self.getVisibleSize) == "function" and self:getVisibleSize())
                    or (self and type(self.getWinSize) == "function" and self:getWinSize())
                    or { width = 1136, height = 640 }
                return { x = 0, y = 0, width = tonumber(ws.width) or 1136, height = tonumber(ws.height) or 640 }
            end
        end
        setMethod("getSafeAreaRect", nativeGetSafeArea)

        local function forceSetMethod(name, fn)
            if type(fn) ~= "function" then return end
            if type(idxTbl) == "table" then
                rawset(idxTbl, name, fn)
            end
            rawset(dirTbl, name, fn)
        end

        -- CRITICAL Axmol 2.x fix: C++ Director::purgeCachedData() invokes FontAtlasCache::purgeCachedData(),
        -- which destroys GPU textures of in-use outlined TTF FontAtlases (turning all enableOutline labels
        -- invisible and blanking map textures mid-session!). Replace with safe unused-only cleanup.
        forceSetMethod("purgeCachedData", function(self)
            pcall(function()
                if _G.cc and _G.cc.SpriteFrameCache and type(_G.cc.SpriteFrameCache.getInstance) == "function" then
                    local sfc = _G.cc.SpriteFrameCache:getInstance()
                    if sfc and type(sfc.removeUnusedSpriteFrames) == "function" then
                        pcall(sfc.removeUnusedSpriteFrames, sfc)
                    end
                end
                if self and type(self.getTextureCache) == "function" then
                    local tc = self:getTextureCache()
                    if tc and type(tc.removeUnusedTextures) == "function" then
                        pcall(tc.removeUnusedTextures, tc)
                    end
                end
            end)
        end)

        if type(dirTbl.getSceneStackCount) ~= "function" then
            setMethod("getSceneStackCount", function(self)
                if type(self.getRunningScene) == "function" and self:getRunningScene() ~= nil then
                    return 1
                end
                return 0
            end)
        end
        if type(dirTbl.destroyTextureCache) ~= "function" then
            setMethod("destroyTextureCache", function(self)
                if type(self.getTextureCache) == "function" then
                    local tc = self:getTextureCache()
                    if tc and type(tc.removeAllTextures) == "function" then
                        pcall(tc.removeAllTextures, tc)
                    end
                end
            end)
        end
    end

    local dirInst = nil
    local nativeDirClass = (type(_G.ax) == "table" and _G.ax.Director) or _G.cc.Director
    if type(nativeDirClass) == "table" and type(nativeDirClass.getInstance) == "function" then
        local okDir, inst = pcall(nativeDirClass.getInstance, nativeDirClass)
        if okDir and inst ~= nil then
            dirInst = inst
        end
    end
    patchDirectorTable(_G.cc.Director, dirInst)
    if type(_G.ax) == "table" then
        patchDirectorTable(_G.ax.Director, dirInst)
    end
    local dbgLib = _G.debug
    local reg = (dbgLib and type(dbgLib.getregistry) == "function") and dbgLib.getregistry() or nil
    if type(reg) == "table" then
        for _, keyName in ipairs({ "ax.Director", "cc.Director", "ax::Director", "cc::Director" }) do
            if type(reg[keyName]) == "table" then
                patchDirectorTable(reg[keyName], dirInst)
            end
        end
    end
    if dirInst ~= nil then
        local mt = (dbgLib and type(dbgLib.getmetatable) == "function" and dbgLib.getmetatable(dirInst)) or getmetatable(dirInst)
        patchDirectorTable(mt, dirInst)
        -- Also install purgeCachedData directly on the tolua++ peer table (checked first by tolua_index_event)
        if _G.tolua and type(_G.tolua.getpeer) == "function" and type(_G.tolua.setpeer) == "function" then
            pcall(function()
                local peer = _G.tolua.getpeer(dirInst)
                if type(peer) ~= "table" then
                    peer = {}
                    _G.tolua.setpeer(dirInst, peer)
                end
                local safePurge = (type(mt) == "table" and rawget(mt, "purgeCachedData"))
                    or (_G.cc.Director and rawget(_G.cc.Director, "purgeCachedData"))
                if type(safePurge) == "function" then
                    peer.purgeCachedData = safePurge
                end
            end)
        end
    end

    if _G.cc.RenderView and not _G.cc.GLView then
        _G.cc.GLView = _G.cc.RenderView
    elseif type(_G.ax) == "table" and _G.ax.RenderView and not _G.cc.GLView then
        _G.cc.GLView = _G.ax.RenderView
    end
    if not _G.CCEGLView then
        _G.CCEGLView = {
            sharedOpenGLView = function()
                if _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
                    local okD, d = pcall(_G.cc.Director.getInstance, _G.cc.Director)
                    if okD and d then
                        if type(d.getOpenGLView) == "function" then return d:getOpenGLView() end
                        if type(d.getRenderView) == "function" then return d:getRenderView() end
                    end
                end
                return nil
            end,
        }
    end
    _G.cc.EGLView = _G.cc.EGLView or _G.CCEGLView

    -- ResolutionPolicy & alignment / EditBox / AssetsManager constants
    _G.cc.ResolutionPolicy = _G.cc.ResolutionPolicy or {
        EXACT_FIT    = 0,
        NO_BORDER    = 1,
        SHOW_ALL     = 2,
        FIXED_HEIGHT = 3,
        FIXED_WIDTH  = 4,
        UNKNOWN      = 5,
    }
    _G.cc.TEXT_ALIGNMENT_LEFT            = _G.cc.TEXT_ALIGNMENT_LEFT            or 0
    _G.cc.TEXT_ALIGNMENT_CENTER          = _G.cc.TEXT_ALIGNMENT_CENTER          or 1
    _G.cc.TEXT_ALIGNMENT_RIGHT           = _G.cc.TEXT_ALIGNMENT_RIGHT           or 2
    _G.cc.VERTICAL_TEXT_ALIGNMENT_TOP    = _G.cc.VERTICAL_TEXT_ALIGNMENT_TOP    or 0
    _G.cc.VERTICAL_TEXT_ALIGNMENT_CENTER = _G.cc.VERTICAL_TEXT_ALIGNMENT_CENTER or 1
    _G.cc.VERTICAL_TEXT_ALIGNMENT_BOTTOM = _G.cc.VERTICAL_TEXT_ALIGNMENT_BOTTOM or 2
    _G.cc.EDITBOX_INPUT_MODE_ANY          = _G.cc.EDITBOX_INPUT_MODE_ANY          or 0
    _G.cc.EDITBOX_INPUT_MODE_EMAILADDR    = _G.cc.EDITBOX_INPUT_MODE_EMAILADDR    or 1
    _G.cc.EDITBOX_INPUT_MODE_NUMERIC      = _G.cc.EDITBOX_INPUT_MODE_NUMERIC      or 2
    _G.cc.EDITBOX_INPUT_MODE_PHONENUMBER  = _G.cc.EDITBOX_INPUT_MODE_PHONENUMBER  or 3
    _G.cc.EDITBOX_INPUT_MODE_URL          = _G.cc.EDITBOX_INPUT_MODE_URL          or 4
    _G.cc.EDITBOX_INPUT_MODE_DECIMAL      = _G.cc.EDITBOX_INPUT_MODE_DECIMAL      or 5
    _G.cc.EDITBOX_INPUT_MODE_SINGLELINE   = _G.cc.EDITBOX_INPUT_MODE_SINGLELINE   or 6
    _G.cc.EDITBOX_INPUT_FLAG_PASSWORD                = _G.cc.EDITBOX_INPUT_FLAG_PASSWORD                or 0
    _G.cc.EDITBOX_INPUT_FLAG_SENSITIVE               = _G.cc.EDITBOX_INPUT_FLAG_SENSITIVE               or 1
    _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_WORD       = _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_WORD       or 2
    _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_SENTENCE   = _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_SENTENCE   or 3
    _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_ALL_CHARACTERS = _G.cc.EDITBOX_INPUT_FLAG_INITIAL_CAPS_ALL_CHARACTERS or 4
    _G.cc.KEYBOARD_RETURNTYPE_DEFAULT = _G.cc.KEYBOARD_RETURNTYPE_DEFAULT or 0
    _G.cc.KEYBOARD_RETURNTYPE_DONE    = _G.cc.KEYBOARD_RETURNTYPE_DONE    or 1
    _G.cc.KEYBOARD_RETURNTYPE_SEND    = _G.cc.KEYBOARD_RETURNTYPE_SEND    or 2
    _G.cc.KEYBOARD_RETURNTYPE_SEARCH  = _G.cc.KEYBOARD_RETURNTYPE_SEARCH  or 3
    _G.cc.KEYBOARD_RETURNTYPE_GO      = _G.cc.KEYBOARD_RETURNTYPE_GO      or 4
    _G.cc.EventAssetsManagerEx = _G.cc.EventAssetsManagerEx or {
        EventCode = setmetatable({
            ERROR_NO_LOCAL_MANIFEST = 0,
            ERROR_DOWNLOAD_MANIFEST = 1,
            ERROR_PARSE_MANIFEST = 2,
            NEW_VERSION_FOUND = 3,
            ALREADY_UP_TO_DATE = 4,
            UPDATE_PROGRESSION = 5,
            ASSET_UPDATED = 6,
            ERROR_UPDATING = 7,
            UPDATE_FINISHED = 8,
            UPDATE_FAILED = 9,
            ERROR_DECOMPRESS = 10,
        }, { __index = function(_, k) return k end }),
    }
    _G.cc.AssetsManagerExStatic = _G.cc.AssetsManagerExStatic or { MANIFEST_ID = 0 }

    -- Custom Moqikaka C++ class `ScrollSprite` (used by StartPageBgLayer.lua:79 & HomeScene.lua:779)
    if type(_G.ScrollSprite) ~= "table" then
        local SS = {}
        SS.__index = SS
        function SS:create(speedX, speedY, filename)
            local img = filename
            if type(speedX) == "string" and filename == nil then
                img = speedX
            end
            local node = nil
            if type(img) == "string" and #img > 0 and _G.cc.Sprite and type(_G.cc.Sprite.create) == "function" then
                local okS, sp = pcall(_G.cc.Sprite.create, _G.cc.Sprite, img)
                if okS and sp then
                    node = sp
                end
            end
            if not node and _G.cc.Node and type(_G.cc.Node.create) == "function" then
                local okN, n = pcall(_G.cc.Node.create, _G.cc.Node)
                if okN and n then node = n end
            end
            return node or {}
        end
        SS.new = SS.create
        _G.ScrollSprite = SS
    end

    -- Custom Moqikaka `TextUtils` fallback
    if type(_G.TextUtils) ~= "table" then
        _G.TextUtils = {
            split = function(first, second, third)
                local value, delim = first, second
                if first == _G.TextUtils then value, delim = second, third end
                value, delim = tostring(value or ""), tostring(delim or "")
                local res = {}
                if delim == "" then
                    if utf8 and utf8.codes then
                        for _, cp in utf8.codes(value) do
                            res[#res + 1] = utf8.char(cp)
                        end
                    end
                    return res
                end
                local start = 1
                while true do
                    local a, b = value:find(delim, start, true)
                    if not a then
                        res[#res + 1] = value:sub(start)
                        break
                    end
                    res[#res + 1] = value:sub(start, a - 1)
                    start = b + 1
                end
                return res
            end,
            utf8_len = function(first, second)
                local value = (first == _G.TextUtils) and second or first
                value = tostring(value or "")
                return (utf8 and utf8.len and utf8.len(value)) or #value
            end,
        }
    end

    -- Platform enum fallbacks (used by game.lua, HttpClient.lua, CommonFunc.lua)
    _G.cc.PLATFORM_OS_WINDOWS    = _G.cc.PLATFORM_OS_WINDOWS    or 0
    _G.cc.PLATFORM_OS_LINUX      = _G.cc.PLATFORM_OS_LINUX      or 1
    _G.cc.PLATFORM_OS_MAC        = _G.cc.PLATFORM_OS_MAC        or 2
    _G.cc.PLATFORM_OS_ANDROID    = _G.cc.PLATFORM_OS_ANDROID    or 3
    _G.cc.PLATFORM_OS_IPHONE     = _G.cc.PLATFORM_OS_IPHONE     or 4
    _G.cc.PLATFORM_OS_IPAD       = _G.cc.PLATFORM_OS_IPAD       or 5
    _G.cc.PLATFORM_OS_BLACKBERRY = _G.cc.PLATFORM_OS_BLACKBERRY or 6

    _G.kTargetWindows = _G.kTargetWindows or _G.cc.PLATFORM_OS_WINDOWS
    _G.kTargetLinux   = _G.kTargetLinux   or _G.cc.PLATFORM_OS_LINUX
    _G.kTargetMacOS   = _G.kTargetMacOS   or _G.cc.PLATFORM_OS_MAC
    _G.kTargetAndroid = _G.kTargetAndroid or _G.cc.PLATFORM_OS_ANDROID
    _G.kTargetIphone  = _G.kTargetIphone  or _G.cc.PLATFORM_OS_IPHONE
    _G.kTargetIpad    = _G.kTargetIpad    or _G.cc.PLATFORM_OS_IPAD

    -- Pixel format enum constants (StartGameScene.lua & Display.lua)
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888 = _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888 or 2
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888   = _G.cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888   or 3
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_RG_B565   = _G.cc.TEXTURE2_D_PIXEL_FORMAT_RG_B565   or 4
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_A8        = _G.cc.TEXTURE2_D_PIXEL_FORMAT_A8        or 5
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_I8        = _G.cc.TEXTURE2_D_PIXEL_FORMAT_I8        or 6
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_A_I88     = _G.cc.TEXTURE2_D_PIXEL_FORMAT_A_I88     or 7
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444 = _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444 or 8
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB5_A1   = _G.cc.TEXTURE2_D_PIXEL_FORMAT_RGB5_A1   or 9
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_PVRTC4    = _G.cc.TEXTURE2_D_PIXEL_FORMAT_PVRTC4    or 10
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_PVRTC2    = _G.cc.TEXTURE2_D_PIXEL_FORMAT_PVRTC2    or 11
    _G.cc.TEXTURE2_D_PIXEL_FORMAT_DEFAULT   = _G.cc.TEXTURE2_D_PIXEL_FORMAT_DEFAULT   or 2

    -- cc.Texture2D:setDefaultAlphaPixelFormat & TextureCache:reloadTexture safety:
    -- CRITICAL (iOS Metal): Cocos2d-x 3.x used RGBA8888=2 / RGB888=3, whereas in Axmol 2.x
    -- PixelFormat(2)=PVRTC2 and PixelFormat(3)=PVRTC2A! Passing legacy ints 2/3 into Axmol's
    -- Texture2D::setDefaultAlphaPixelFormat poisons Metal texture creation so .jpg maps & UI
    -- backgrounds fail to render (black/transparent). Always keep Axmol's native RGBA8 default!
    do
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local noopSetFmt = function() end
        local texTargets = {
            [1] = _G.cc and _G.cc.Texture2D,
            [2] = _G.ax and _G.ax.Texture2D,
            [3] = reg and reg["ax.Texture2D"],
            [4] = reg and reg["cc.Texture2D"],
        }
        for i = 1, 4 do
            local texTbl = texTargets[i]
            if type(texTbl) == "table" then
                rawset(texTbl, "setDefaultAlphaPixelFormat", noopSetFmt)
            end
        end
    end
    if _G.cc.TextureCache and type(_G.cc.TextureCache.reloadTexture) ~= "function" then
        _G.cc.TextureCache.reloadTexture = function(self, filename)
            if type(self.addImage) == "function" then
                local ok, tex = pcall(self.addImage, self, filename)
                return ok and tex ~= nil
            end
            return false
        end
    end

    -- Safe cc.p wrapper: legacy scripts occasionally write cc.p(cc.p(60, 15))
    if type(_G.cc.p) == "function" and not _G.cc.__inuSafePWrapped then
        local origCcP = _G.cc.p
        _G.cc.p = function(x, y)
            if y == nil and type(x) == "table" then
                return { x = tonumber(x.x) or 0, y = tonumber(x.y) or 0 }
            end
            return origCcP(x, y)
        end
        _G.cc.__inuSafePWrapped = true
    end

    -- Safe FileUtils:getValueMapFromFile shim (Axmol 2.x may omit or return nil for plist map lookups)
    do
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local function parsePlistFramesQuick(xmlStr)
            if type(xmlStr) ~= "string" or xmlStr == "" then return {} end
            local framesBlock = xmlStr:match("<key>%s*frames%s*</key>%s*<dict>(.-)</dict>%s*<key>%s*metadata%s*</key>")
                or xmlStr:match("<key>%s*frames%s*</key>%s*<dict>(.*)")
            if not framesBlock then return {} end
            local frames = {}
            for keyName in framesBlock:gmatch("<key>%s*([^<%s]+%.png)%s*</key>") do
                frames[keyName] = true
            end
            return { frames = frames }
        end
        local fuTargets = {
            [1] = _G.cc and _G.cc.FileUtils,
            [2] = _G.ax and _G.ax.FileUtils,
            [3] = reg and reg["ax.FileUtils"],
            [4] = reg and reg["cc.FileUtils"],
        }
        for i = 1, 4 do
            local fuTbl = fuTargets[i]
            if type(fuTbl) == "table" and not rawget(fuTbl, "__inuValueMapSafe") then
                local origGetMap = rawget(fuTbl, "getValueMapFromFile")
                rawset(fuTbl, "getValueMapFromFile", function(self, path)
                    if type(origGetMap) == "function" then
                        local ok, res = pcall(origGetMap, self, path)
                        if ok and type(res) == "table" then return res end
                    end
                    if self and type(self.getStringFromFile) == "function" and type(path) == "string" then
                        local okS, content = pcall(self.getStringFromFile, self, path)
                        if okS and type(content) == "string" and content ~= "" then
                            return parsePlistFramesQuick(content)
                        end
                    end
                    return {}
                end)
                rawset(fuTbl, "__inuValueMapSafe", true)
            end
        end
    end

    -- tolua.type normalization + getpeer/setpeer fallback (CCNodeExtend.lua:6, CCLayerExtend.lua:6)
    local fallbackPeers = setmetatable({}, { __mode = "k" })
    if type(_G.tolua) == "table" then
        if type(_G.tolua.type) == "function" and not _G.tolua.__inuTypeWrapped then
            local origToluaType = _G.tolua.type
            _G.tolua.type = function(obj)
                local t = origToluaType(obj)
                if type(t) == "string" then
                    if string.sub(t, 1, 5) == "axui." then
                        return "ccui." .. string.sub(t, 6)
                    elseif string.sub(t, 1, 3) == "ax." then
                        return "cc." .. string.sub(t, 4)
                    elseif string.sub(t, 1, 6) == "axext." then
                        return "cc." .. string.sub(t, 7)
                    end
                end
                return t
            end
            _G.tolua.__inuTypeWrapped = true
        end
        if type(_G.tolua.getpeer) ~= "function" then
            _G.tolua.getpeer = function(obj)
                if obj == nil then return nil end
                return fallbackPeers[obj]
            end
        end
        if type(_G.tolua.setpeer) ~= "function" then
            _G.tolua.setpeer = function(obj, peer)
                if obj ~= nil then
                    fallbackPeers[obj] = peer
                end
            end
        end
        if type(_G.tolua.isnull) ~= "function" then
            _G.tolua.isnull = function(obj) return obj == nil end
        end
        if type(_G.tolua.cast) ~= "function" then
            _G.tolua.cast = function(obj) return obj end
        end
    else
        _G.tolua = {
            isnull = function(obj) return obj == nil end,
            type = function(obj) return type(obj) end,
            getpeer = function(obj) return obj ~= nil and fallbackPeers[obj] or nil end,
            setpeer = function(obj, peer)
                if obj ~= nil then fallbackPeers[obj] = peer end
            end,
            cast = function(obj) return obj end,
        }
    end

    -- Spine 2.1.27 constants & cache stubs (preserve C++ registerSpine21Lua if already bound)
    _G.sp.EventType = _G.sp.EventType or {
        ANIMATION_START    = 0,
        ANIMATION_END      = 1,
        ANIMATION_COMPLETE = 2,
        ANIMATION_EVENT    = 3,
    }
    _G.SkeletonFileType = _G.SkeletonFileType or {
        SP_FILETYPE_JSON             = 1,
        SP_FILETYPE_BINARY           = 2,
        SP_FILETYPE_JSON_ASYN        = 3,
        SP_FILETYPE_BINARY_ASYN      = 4,
        SP_FILETYPE_BINARY_SINGlETON = 5,
    }
    _G.skeletonCache_insert = _G.skeletonCache_insert or function() return true end
    _G.skeletonCache_delete = _G.skeletonCache_delete or function() end
    _G.skeletonCache_clear  = _G.skeletonCache_clear  or function() end
end

-- ============================================================================
-- 4. OpenGL ES 2.0 `gl` Stub + `cc.GLProgram` / `cc.GLProgramCache` Greyscale Compat
--    (Axmol 2.x uses RHI Metal/GL/D3D11 and removed cc.GLProgram & global `gl`.)
-- ============================================================================

local function installGlAndShaderCompat()
    -- Seed `gl` BEFORE `cocos.init` so `DeprecatedCocos2dEnum.lua` and `Ctrl.lua` never crash
    _G.gl = _G.gl or {}
    local glDefaults = {
        ZERO = 0,
        ONE = 1,
        SRC_COLOR = 0x0300,
        ONE_MINUS_SRC_COLOR = 0x0301,
        SRC_ALPHA = 0x0302,
        ONE_MINUS_SRC_ALPHA = 0x0303,
        DST_ALPHA = 0x0304,
        ONE_MINUS_DST_ALPHA = 0x0305,
        DST_COLOR = 0x0306,
        ONE_MINUS_DST_COLOR = 0x0307,
        CONSTANT_ALPHA = 0x8003,
        BLEND_SRC_ALPHA = 0x80CB,
        RENDERBUFFER_INTERNAL_FORMAT = 0x8D44,
        LINE_WIDTH = 0x0B21,
        GREEN_BITS = 0x0D53,
        STENCIL_REF = 0x0B97,
        FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE = 0x8CD0,
        CCW = 0x0901,
        MAX_TEXTURE_IMAGE_UNITS = 0x8872,
        BACK = 0x0405,
        ACTIVE_ATTRIBUTES = 0x8B89,
        TEXTURE_CUBE_MAP_POSITIVE_X = 0x8515,
        STENCIL_BACK_VALUE_MASK = 0x8CA4,
        TEXTURE_CUBE_MAP_POSITIVE_Z = 0x8519,
    }
    for k, v in pairs(glDefaults) do
        if _G.gl[k] == nil then
            _G.gl[k] = v
        end
    end
    if type(_G.gl.getError) ~= "function" then
        _G.gl.getError = function() return 0 end
    end

    -- Build cc.GLProgram & cc.GLProgramCache compat layer backed by Axmol ProgramManager
    if not _G.cc.GLProgram then
        local GLProgram = {}
        GLProgram.__index = GLProgram

        local function inferShaderMode(nameOrFrag)
            local s = string.lower(tostring(nameOrFrag or ""))
            if s:find("gray", 1, true) or s:find("grey", 1, true) or s:find("0.299", 1, true) then
                return "gray"
            elseif s:find("black", 1, true) or s:find("vec4(0.0, 0.0, 0.0", 1, true) then
                return "black"
            end
            return "normal"
        end

        function GLProgram:createWithByteArrays(vertSrc, fragSrc)
            return setmetatable({
                _vert = vertSrc,
                _frag = fragSrc,
                _mode = inferShaderMode(fragSrc),
                _name = "",
            }, GLProgram)
        end

        function GLProgram:createWithFilenames(vertFile, fragFile)
            return setmetatable({
                _vertFile = vertFile,
                _fragFile = fragFile,
                _mode = inferShaderMode(fragFile or vertFile),
                _name = tostring(fragFile or ""),
            }, GLProgram)
        end

        function GLProgram:bindAttribLocation() end
        function GLProgram:link() return true end
        function GLProgram:updateUniforms() end
        function GLProgram:use() end
        function GLProgram:retain() end
        function GLProgram:release() end

        _G.cc.GLProgram = GLProgram
    end

    if not _G.cc.GLProgramCache then
        local cacheStore = {
            ShaderPositionTextureColor_noMVP = setmetatable({ _mode = "normal", _name = "ShaderPositionTextureColor_noMVP" }, _G.cc.GLProgram),
            ShaderPositionTextureColor       = setmetatable({ _mode = "normal", _name = "ShaderPositionTextureColor" }, _G.cc.GLProgram),
        }
        local cacheInst = {}
        function cacheInst:getGLProgram(name)
            return cacheStore[name]
        end
        function cacheInst:addGLProgram(program, name)
            if type(program) == "table" and name then
                program._name = name
                local lower = string.lower(tostring(name))
                if lower:find("gray", 1, true) or lower:find("grey", 1, true) then
                    program._mode = "gray"
                elseif lower:find("black", 1, true) then
                    program._mode = "black"
                elseif lower:find("positiontexturecolor", 1, true) then
                    program._mode = "normal"
                end
                cacheStore[name] = program
            end
        end
        function cacheInst:reloadDefaultGLPrograms() end

        _G.cc.GLProgramCache = {
            getInstance = function() return cacheInst end,
        }
    end

    -- Apply Axmol ProgramState / Spine21 setGray / Color tint fallback on Node:setGLProgram()
    local nodeShaderState = setmetatable({}, { __mode = "k" })

    local function applyCompatGLProgram(node, shader)
        if not node then return end
        local st = nodeShaderState[node]
        if not st then
            st = {}
            nodeShaderState[node] = st
        end
        st.program = shader

        local mode = (type(shader) == "table" and shader._mode) or "normal"

        -- 1. Spine 2.1.27 custom node supports native setGray(bool) directly
        if type(node.setGray) == "function" then
            pcall(node.setGray, node, mode == "gray")
            if mode == "black" and type(node.setColor) == "function" then
                if not st.origColor and type(node.getColor) == "function" then
                    local ok, c = pcall(node.getColor, node)
                    if ok and c then st.origColor = c end
                end
                pcall(node.setColor, node, _G.cc.c3b(20, 20, 20))
            elseif st.origColor and type(node.setColor) == "function" then
                pcall(node.setColor, node, st.origColor)
                st.origColor = nil
            end
            return
        end

        -- 1.5. C++ LuaCompatBindings GPU greyscale helper (Axmol ProgramState GRAY_SCALE)
        if type(_G.__native_set_node_gray) == "function" and (mode == "gray" or mode == "normal") then
            local okNativeGray, handled = pcall(_G.__native_set_node_gray, node, mode == "gray")
            if okNativeGray and handled ~= false then
                return
            end
        end

        -- 2. Axmol 2.x RHI ProgramManager (Metal/GL/D3D11 native GPU greyscale)
        local pm = _G.ax and _G.ax.ProgramManager and _G.ax.ProgramManager.getInstance
            and _G.ax.ProgramManager:getInstance()
        local pt = _G.ax and _G.ax.ProgramType
        if pm and pt and type(node.setProgramState) == "function" then
            if mode == "gray" and pt.GRAY_SCALE ~= nil then
                if not st.origProgramState and type(node.getProgramState) == "function" then
                    local okPs, curPs = pcall(node.getProgramState, node)
                    if okPs and curPs then
                        st.origProgramState = curPs
                    end
                end
                local okNew, grayPs = pcall(function()
                    if type(pm.newProgramState) == "function" then
                        return pm:newProgramState(pt.GRAY_SCALE)
                    elseif type(pm.getBuiltinProgram) == "function" and _G.ax.ProgramState then
                        return _G.ax.ProgramState:create(pm:getBuiltinProgram(pt.GRAY_SCALE))
                    end
                end)
                if okNew and grayPs then
                    pcall(node.setProgramState, node, grayPs)
                    return
                end
            elseif mode == "normal" then
                if st.origProgramState then
                    pcall(node.setProgramState, node, st.origProgramState)
                    st.origProgramState = nil
                elseif pt.POSITION_TEXTURE_COLOR ~= nil and type(pm.newProgramState) == "function" then
                    local okDef, defPs = pcall(pm.newProgramState, pm, pt.POSITION_TEXTURE_COLOR)
                    if okDef and defPs then
                        pcall(node.setProgramState, node, defPs)
                    end
                end
            end
        end

        -- 3. Graceful color-tint fallback (also handles Mqkk_Black_* silhouette mode)
        if type(node.setColor) == "function" then
            if mode == "gray" or mode == "black" then
                if not st.origColor and type(node.getColor) == "function" then
                    local okC, c = pcall(node.getColor, node)
                    if okC and c then st.origColor = c end
                end
                local tint = (mode == "black") and _G.cc.c3b(20, 20, 20) or _G.cc.c3b(128, 128, 128)
                pcall(node.setColor, node, tint)
            elseif st.origColor then
                pcall(node.setColor, node, st.origColor)
                st.origColor = nil
            end
        end
    end

    local function patchNodeClass(cls)
        if type(cls) ~= "table" then return end
        if type(cls.setGLProgram) ~= "function" then
            cls.setGLProgram = function(self, shader)
                applyCompatGLProgram(self, shader)
            end
        end
        if type(cls.getGLProgram) ~= "function" then
            cls.getGLProgram = function(self)
                local st = nodeShaderState[self]
                if st and st.program then
                    return st.program
                end
                return _G.cc.GLProgramCache:getInstance():getGLProgram("ShaderPositionTextureColor_noMVP")
            end
        end
    end

    patchNodeClass(_G.cc.Node)
    patchNodeClass(_G.cc.Sprite)
    patchNodeClass(_G.ccui.Scale9Sprite)
    patchNodeClass(_G.ccui.Widget)
    patchNodeClass(_G.sp.SkeletonAnimation)
    patchNodeClass(_G.sp.SkeletonRenderer)
    if type(_G.ax) == "table" then
        patchNodeClass(_G.ax.Node)
        patchNodeClass(_G.ax.Sprite)
    end
    if type(_G.axui) == "table" then
        patchNodeClass(_G.axui.Scale9Sprite)
        patchNodeClass(_G.axui.Widget)
    end

    -- Ctrl.lua:1014-1020 uses button:getProtectedChildByTag(1/2/3):getSprite() for greyscale buttons
    if type(_G.ccui.Button) == "table" and type(_G.ccui.Button.getProtectedChildByTag) ~= "function" then
        _G.ccui.Button.getProtectedChildByTag = function(self, tag)
            if tag == 1 and type(self.getRendererNormal) == "function" then
                return self:getRendererNormal()
            elseif tag == 2 and type(self.getRendererClicked) == "function" then
                return self:getRendererClicked()
            elseif tag == 3 and type(self.getRendererDisabled) == "function" then
                return self:getRendererDisabled()
            end
            return nil
        end
    end
    if type(_G.ccui.Scale9Sprite) == "table" and type(_G.ccui.Scale9Sprite.getSprite) ~= "function" then
        _G.ccui.Scale9Sprite.getSprite = function(self)
            return self
        end
    end
end

-- ============================================================================
-- 5. Audio Shim: `cc.SimpleAudioEngine` -> Axmol `ax.AudioEngine`
-- ============================================================================

local function installAudioCompat()
    if type(_G.cc.SimpleAudioEngine) == "table" and type(_G.cc.SimpleAudioEngine.getInstance) == "function" then
        return
    end

    local engine = (_G.ax and _G.ax.AudioEngine) or (_G.ccexp and _G.ccexp.AudioEngine) or _G.cc.AudioEngine
    local state = {
        musicId = -1,
        musicFile = nil,
        musicVol = 1.0,
        effectVol = 1.0,
        musicPaused = false,
        effects = {},
        lastSfxMs = {},
        sfxRing = {},
        sfxRingCursor = 0,
        pathCache = {},
    }
    local MAX_ACTIVE_SFX = 8
    local SFX_COOLDOWN_MS = 55

    local function resolveAudioPath(file)
        if type(file) ~= "string" or file == "" then return file end
        local cached = state.pathCache[file]
        if cached ~= nil then return cached end
        local out = file
        if type(_G.__native_resolve_asset) == "function" then
            local okR, rel = pcall(_G.__native_resolve_asset, file)
            if okR and type(rel) == "string" and #rel > 0 then
                out = rel
            end
        end
        state.pathCache[file] = out
        return out
    end

    local sae = {}
    function sae:preloadMusic(file)
        if engine and type(engine.preload) == "function" and file then
            pcall(engine.preload, engine, resolveAudioPath(file))
        end
    end
    function sae:playMusic(file, isLoop)
        if not engine or not file or file == "" then return end
        if state.musicId and state.musicId >= 0 and type(engine.stop) == "function" then
            pcall(engine.stop, engine, state.musicId)
        end
        local resolved = resolveAudioPath(file)
        state.musicFile = file
        state.musicPaused = false
        local ok, id = pcall(engine.play2d, engine, resolved, isLoop ~= false, state.musicVol)
        if (not ok or type(id) ~= "number" or id < 0) and resolved ~= file then
            ok, id = pcall(engine.play2d, engine, file, isLoop ~= false, state.musicVol)
        end
        state.musicId = (ok and type(id) == "number") and id or -1
    end
    function sae:stopMusic()
        if engine and state.musicId and state.musicId >= 0 and type(engine.stop) == "function" then
            pcall(engine.stop, engine, state.musicId)
        end
        state.musicId = -1
        state.musicPaused = false
    end
    function sae:pauseMusic()
        if engine and state.musicId and state.musicId >= 0 and type(engine.pause) == "function" then
            pcall(engine.pause, engine, state.musicId)
            state.musicPaused = true
        end
    end
    function sae:resumeMusic()
        if engine and state.musicId and state.musicId >= 0 and type(engine.resume) == "function" then
            pcall(engine.resume, engine, state.musicId)
            state.musicPaused = false
        end
    end
    function sae:rewindMusic()
        if state.musicFile then
            self:playMusic(state.musicFile, true)
        end
    end
    function sae:willPlayMusic()
        return engine ~= nil
    end
    function sae:isMusicPlaying()
        return state.musicId ~= nil and state.musicId >= 0 and not state.musicPaused
    end
    function sae:getMusicVolume()
        return state.musicVol
    end
    function sae:setMusicVolume(vol)
        state.musicVol = math.max(0.0, math.min(1.0, tonumber(vol) or 1.0))
        if engine and state.musicId and state.musicId >= 0 and type(engine.setVolume) == "function" then
            pcall(engine.setVolume, engine, state.musicId, state.musicVol)
        end
    end
    function sae:preloadEffect(file)
        if engine and type(engine.preload) == "function" and file then
            pcall(engine.preload, engine, resolveAudioPath(file))
        end
    end
    function sae:unloadEffect(file)
        if engine and type(engine.uncache) == "function" and file then
            pcall(engine.uncache, engine, resolveAudioPath(file))
        end
    end
    function sae:playEffect(file, isLoop)
        if not engine or not file or file == "" then return -1 end
        if state.effectVol <= 0.001 then return -1 end
        local looping = (isLoop == true)
        if not looping and type(_G.__host_now_ms) == "function" then
            local nowMs = _G.__host_now_ms()
            local prevMs = state.lastSfxMs[file]
            if prevMs and (nowMs - prevMs) < SFX_COOLDOWN_MS then
                return -1
            end
            state.lastSfxMs[file] = nowMs
        end
        if not looping then
            state.sfxRingCursor = (state.sfxRingCursor % MAX_ACTIVE_SFX) + 1
            local oldId = state.sfxRing[state.sfxRingCursor]
            if oldId and oldId >= 0 and state.effects[oldId] then
                if type(engine.stop) == "function" then
                    pcall(engine.stop, engine, oldId)
                end
                state.effects[oldId] = nil
            end
        end
        local resolved = resolveAudioPath(file)
        local ok, id = pcall(engine.play2d, engine, resolved, looping, state.effectVol)
        if (not ok or type(id) ~= "number" or id < 0) and resolved ~= file then
            ok, id = pcall(engine.play2d, engine, file, looping, state.effectVol)
        end
        if ok and type(id) == "number" and id >= 0 then
            state.effects[id] = true
            if not looping then
                state.sfxRing[state.sfxRingCursor] = id
            end
            return id
        end
        return -1
    end
    function sae:stopEffect(handle)
        if engine and handle and handle >= 0 and type(engine.stop) == "function" then
            pcall(engine.stop, engine, handle)
            state.effects[handle] = nil
        end
    end
    function sae:pauseEffect(handle)
        if engine and handle and handle >= 0 and type(engine.pause) == "function" then
            pcall(engine.pause, engine, handle)
        end
    end
    function sae:resumeEffect(handle)
        if engine and handle and handle >= 0 and type(engine.resume) == "function" then
            pcall(engine.resume, engine, handle)
        end
    end
    function sae:pauseAllEffects()
        if not engine or type(engine.pause) ~= "function" then return end
        for id in pairs(state.effects) do
            pcall(engine.pause, engine, id)
        end
    end
    function sae:resumeAllEffects()
        if not engine or type(engine.resume) ~= "function" then return end
        for id in pairs(state.effects) do
            pcall(engine.resume, engine, id)
        end
    end
    function sae:stopAllEffects()
        if not engine or type(engine.stop) ~= "function" then return end
        for id in pairs(state.effects) do
            pcall(engine.stop, engine, id)
        end
        state.effects = {}
    end
    function sae:getEffectsVolume()
        return state.effectVol
    end
    function sae:setEffectsVolume(vol)
        state.effectVol = math.max(0.0, math.min(1.0, tonumber(vol) or 1.0))
        if engine and type(engine.setVolume) == "function" then
            for id in pairs(state.effects) do
                pcall(engine.setVolume, engine, id, state.effectVol)
            end
        end
    end

    _G.cc.SimpleAudioEngine = {
        getInstance = function() return sae end,
        destroyInstance = function()
            sae:stopMusic()
            sae:stopAllEffects()
        end,
    }
    _G.SimpleAudioEngine = _G.cc.SimpleAudioEngine
end

-- ============================================================================
-- 6. Vietnamese Font (`UTMCAFETA.ttf`) & Moqikaka `ccui.RichText` / `EditBox` Compat
-- ============================================================================

local fontResolveCache = {}

local function clearFontResolveCache()
    fontResolveCache = {}
end
_G.__inuClearFontResolveCache = clearFontResolveCache

local function resolveVietnameseFont(fontName)
    local key = tostring(fontName or "")
    local cached = fontResolveCache[key]
    if cached ~= nil then
        return cached
    end
    local f = key
    if f == "" or f == "Helvetica" or f == "Arial" or f == "sans-serif" or f:lower():find("fz") then
        f = DEFAULT_FONT_FILE
    end
    if not f:lower():match("%.ttf$") and not f:lower():match("%.otf$") then
        f = DEFAULT_FONT_FILE
    end
    local resolved = DEFAULT_FONT_FILE
    if _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function" then
        local ok, fu = pcall(_G.cc.FileUtils.getInstance, _G.cc.FileUtils)
        if ok and fu and type(fu.isFileExist) == "function" then
            if fu:isFileExist(DEFAULT_FONT_FILE) and (f == DEFAULT_FONT_FILE or not fu:isFileExist(f)) then
                resolved = DEFAULT_FONT_FILE
            elseif fu:isFileExist(f) then
                resolved = f
            elseif fu:isFileExist("res/" .. f) then
                resolved = "res/" .. f
            elseif fu:isFileExist("res/" .. DEFAULT_FONT_FILE) then
                resolved = "res/" .. DEFAULT_FONT_FILE
            end
            fontResolveCache[key] = resolved
        end
    end
    return resolved
end

local function syncVietnameseFontGlobals()
    local resolvedFont = resolveVietnameseFont(DEFAULT_FONT_FILE)
    _G._FONT_DEFAULT   = resolvedFont
    _G._FONT_PANGWA    = resolvedFont
    _G._FONT_LiSHU     = resolvedFont
    _G._FONT_NUMBER    = resolvedFont
    _G._FONT_MINILISHU = resolvedFont
    _G._FONT_FZWBJW    = resolvedFont
    _G._FONT_FZY3JW    = resolvedFont
    _G._FONT_FZZY_GBK  = resolvedFont
    _G._FONT_HELVETICA = resolvedFont
    _G._FONT_BUTTON    = resolvedFont
    _G._FONT_TITLE     = resolvedFont
    return resolvedFont
end
_G.__inuSyncVietnameseFontGlobals = syncVietnameseFontGlobals

-- Exact 151 non-ASCII UTF-8 glyphs present in UTMCAFETA.ttf's cmap (all 134 Vietnamese letters + 17 symbols).
-- Any non-ASCII character outside this set maps to glyph 0 (.notdef) in FreeType on Windows/Android/iOS,
-- which renders the multi-line "Font chu UTM su dung bang ma UNICODE..." warning stamp.
local UTM_SAFE_UTF8 = {}
do
    local safeList = {
        "\194\168","\194\169","\194\174","\194\180","\194\182","\194\188","\194\189","\194\190",
        "\195\128","\195\129","\195\130","\195\131","\195\136","\195\137","\195\138","\195\140",
        "\195\141","\195\146","\195\147","\195\148","\195\149","\195\153","\195\154","\195\157",
        "\195\160","\195\161","\195\162","\195\163","\195\168","\195\169","\195\170","\195\172",
        "\195\173","\195\178","\195\179","\195\180","\195\181","\195\183","\195\185","\195\186",
        "\195\189","\196\130","\196\131","\196\140","\196\141","\196\144","\196\145","\196\168",
        "\196\169","\197\168","\197\169","\198\160","\198\161","\198\175","\198\176",
        "\225\186\160","\225\186\161","\225\186\162","\225\186\163","\225\186\164","\225\186\165","\225\186\166","\225\186\167",
        "\225\186\168","\225\186\169","\225\186\170","\225\186\171","\225\186\172","\225\186\173","\225\186\174","\225\186\175",
        "\225\186\176","\225\186\177","\225\186\178","\225\186\179","\225\186\180","\225\186\181","\225\186\182","\225\186\183",
        "\225\186\184","\225\186\185","\225\186\186","\225\186\187","\225\186\188","\225\186\189","\225\186\190","\225\186\191",
        "\225\187\128","\225\187\129","\225\187\130","\225\187\131","\225\187\132","\225\187\133","\225\187\134","\225\187\135",
        "\225\187\136","\225\187\137","\225\187\138","\225\187\139","\225\187\140","\225\187\141","\225\187\142","\225\187\143",
        "\225\187\144","\225\187\145","\225\187\146","\225\187\147","\225\187\148","\225\187\149","\225\187\150","\225\187\151",
        "\225\187\152","\225\187\153","\225\187\154","\225\187\155","\225\187\156","\225\187\157","\225\187\158","\225\187\159",
        "\225\187\160","\225\187\161","\225\187\162","\225\187\163","\225\187\164","\225\187\165","\225\187\166","\225\187\167",
        "\225\187\168","\225\187\169","\225\187\170","\225\187\171","\225\187\172","\225\187\173","\225\187\174","\225\187\175",
        "\225\187\176","\225\187\177","\225\187\178","\225\187\179","\225\187\180","\225\187\181","\225\187\182","\225\187\183",
        "\225\187\184","\225\187\185",
        "\226\128\144","\226\128\152","\226\128\153","\226\128\156","\226\128\157","\226\128\166",
    }
    for i = 1, #safeList do
        UTM_SAFE_UTF8[safeList[i]] = true
    end
end

local UTM_REPLACE_UTF8 = {
    -- CJK / Fullwidth punctuation (e.g. "Khi đánh thường，tăng 10%...；khi hồi máu，...")
    ["\239\188\140"] = ", ",   -- ， U+FF0C
    ["\239\188\155"] = "; ",   -- ； U+FF1B
    ["\239\188\154"] = ": ",   -- ： U+FF1A
    ["\227\128\130"] = ".",    -- 。 U+3002
    ["\227\128\129"] = ", ",   -- 、 U+3001
    ["\239\188\129"] = "!",    -- ！ U+FF01
    ["\239\188\159"] = "?",    -- ？ U+FF1F
    ["\239\188\136"] = "(",    -- （ U+FF08
    ["\239\188\137"] = ")",    -- ） U+FF09
    ["\239\189\158"] = "~",    -- ～ U+FF5E
    ["\239\188\139"] = "+",    -- ＋ U+FF0B
    ["\239\188\141"] = "-",    -- － U+FF0D
    ["\239\188\157"] = "=",    -- ＝ U+FF1D
    ["\239\188\133"] = "%",    -- ％ U+FF05
    ["\239\188\143"] = "/",    -- ／ U+FF0F
    ["\239\188\134"] = "&",    -- ＆ U+FF06
    ["\239\188\131"] = "#",    -- ＃ U+FF03
    ["\239\188\132"] = "$",    -- ＄ U+FF04
    ["\239\188\142"] = ".",    -- ． U+FF0E
    ["\239\188\187"] = "[",    -- ［ U+FF3B
    ["\239\188\189"] = "]",    -- ］ U+FF3D
    -- Brackets & quotes
    ["\227\128\138"] = "\"",   -- 《 U+300A
    ["\227\128\139"] = "\"",   -- 》 U+300B
    ["\194\171"]     = "\"",   -- « U+00AB
    ["\194\187"]     = "\"",   -- » U+00BB
    ["\227\128\144"] = "[",    -- 【 U+3010
    ["\227\128\145"] = "]",    -- 】 U+3011
    ["\227\128\140"] = "\"",   -- 「 U+300C
    ["\227\128\141"] = "\"",   -- 」 U+300D
    ["\227\128\142"] = "\"",   -- 『 U+300E
    ["\227\128\143"] = "\"",   -- 』 U+300F
    ["\227\128\148"] = "[",    -- 〔 U+3014
    ["\227\128\149"] = "]",    -- 〕 U+3015
    -- Dashes, dots, bullets, spaces, math, stars, arrows
    ["\226\128\147"] = "-",    -- – U+2013
    ["\226\128\148"] = "-",    -- — U+2014
    ["\226\136\146"] = "-",    -- − U+2212
    ["\194\183"]     = ".",    -- · U+00B7
    ["\226\128\162"] = "*",    -- • U+2022
    ["\226\151\143"] = "*",    -- ● U+25CF
    ["\226\151\139"] = "o",    -- ○ U+25CB
    ["\195\151"]     = "x",    -- × U+00D7
    ["\226\152\133"] = "*",    -- ★ U+2605
    ["\226\152\134"] = "*",    -- ☆ U+2606
    ["\226\134\146"] = "->",   -- → U+2192
    ["\226\134\144"] = "<-",   -- ← U+2190
    ["\226\136\158"] = "Vo han", -- ∞ U+221E
    ["\194\160"]     = " ",    -- NBSP U+00A0
    ["\227\128\128"] = " ",    -- Ideographic space U+3000
    ["\226\128\139"] = "",     -- ZWSP U+200B
    ["\239\187\191"] = "",     -- BOM U+FEFF
    -- Roman numerals I..X (used extensively in skill/item tiers)
    ["\226\133\160"] = "I",    -- Ⅰ U+2160
    ["\226\133\161"] = "II",   -- Ⅱ U+2161
    ["\226\133\162"] = "III",  -- Ⅲ U+2162
    ["\226\133\163"] = "IV",   -- Ⅳ U+2163
    ["\226\133\164"] = "V",    -- Ⅴ U+2164
    ["\226\133\165"] = "VI",   -- Ⅵ U+2165
    ["\226\133\166"] = "VII",  -- Ⅶ U+2166
    ["\226\133\167"] = "VIII", -- Ⅷ U+2167
    ["\226\133\168"] = "IX",   -- Ⅸ U+2168
    ["\226\133\169"] = "X",    -- Ⅹ U+2169
    ["\226\133\176"] = "i",    -- ⅰ U+2170
    ["\226\133\177"] = "ii",   -- ⅱ U+2171
    ["\226\133\178"] = "iii",  -- ⅲ U+2172
    ["\226\133\179"] = "iv",   -- ⅳ U+2173
    ["\226\133\180"] = "v",    -- ⅴ U+2174
    -- Latin macrons / umlauts (e.g. Japanese names like Shōga / Yūki)
    ["\197\141"]     = "o",    -- ō U+014D
    ["\197\140"]     = "O",    -- Ō U+014C
    ["\197\171"]     = "u",    -- ū U+016B
    ["\197\170"]     = "U",    -- Ū U+016A
    ["\196\129"]     = "a",    -- ā U+0101
    ["\196\128"]     = "A",    -- Ā U+0100
    ["\196\147"]     = "e",    -- ē U+0113
    ["\196\146"]     = "E",    -- Ē U+0112
    ["\196\171"]     = "i",    -- ī U+012B
    ["\196\170"]     = "I",    -- Ī U+012A
    -- Fullwidth digits 0..9
    ["\239\188\144"] = "0", ["\239\188\145"] = "1", ["\239\188\146"] = "2",
    ["\239\188\147"] = "3", ["\239\188\148"] = "4", ["\239\188\149"] = "5",
    ["\239\188\150"] = "6", ["\239\188\151"] = "7", ["\239\188\152"] = "8",
    ["\239\188\153"] = "9",
}

local utmSanitizeCache = {}
local utmSanitizeCacheCount = 0

local function sanitizeUtmText(text)
    local s = tostring(text or "")
    if not s:find("[\128-\255]") then
        return s
    end
    local cached = utmSanitizeCache[s]
    if cached ~= nil then
        return cached
    end
    local out = s:gsub("[\194-\244][\128-\191]+", function(ch)
        if UTM_SAFE_UTF8[ch] then
            return ch
        end
        local rep = UTM_REPLACE_UTF8[ch]
        if rep ~= nil then
            return rep
        end
        -- Fallback for any other unsupported Unicode codepoint (prevents UTMCAFETA.ttf .notdef stamp)
        return ""
    end)
    if utmSanitizeCacheCount >= 2048 then
        utmSanitizeCache = {}
        utmSanitizeCacheCount = 0
    end
    utmSanitizeCache[s] = out
    utmSanitizeCacheCount = utmSanitizeCacheCount + 1
    return out
end
_G.__inuSanitizeUtmText = sanitizeUtmText

local function applyOutlineToRichChildren(node, outlineColor, outlineSize)
    if not node or not outlineColor or type(node.getChildren) ~= "function" then
        return
    end
    local c4 = _G.cc.c4b(
        tonumber(outlineColor.r) or 0,
        tonumber(outlineColor.g) or 0,
        tonumber(outlineColor.b) or 0,
        tonumber(outlineColor.a) or 255
    )
    local sz = math.max(1, tonumber(outlineSize) or 2)
    local children = node:getChildren()
    if type(children) ~= "table" then return end
    for _, ch in ipairs(children) do
        -- Stay on Axmol's rock-solid R8/LABEL_NORMAL pipeline via enableShadow instead of
        -- RG8/LABLE_OUTLINE (enableOutline), which can disappear across OSes on re-entry/resume.
        if ch and type(ch.enableShadow) == "function" then
            pcall(ch.enableShadow, ch, c4, _G.cc.size(1.5, -1.5), 0)
        end
        if ch and type(ch.getChildren) == "function" then
            applyOutlineToRichChildren(ch, outlineColor, sz)
        end
    end
end

local function installFontAndUiCompat()
    -- Ensure cc.Label:createWithSystemFont uses FreeType TTF UTMCAFETA.ttf for crisp Vietnamese
    if type(_G.cc.Label) == "table" and not _G.cc.Label.__inuFontWrapped then
        local origCreateSys = _G.cc.Label.createWithSystemFont
        local origCreateTTF = _G.cc.Label.createWithTTF
        if type(origCreateTTF) == "function" then
            _G.cc.Label.createWithSystemFont = function(self, text, font, fontSize, dimensions, hAlign, vAlign)
                local safeText = sanitizeUtmText(text)
                local ttfPath = resolveVietnameseFont(font)
                local sz = tonumber(fontSize) or 24
                local dims = dimensions or _G.cc.size(0, 0)
                local ha = hAlign or _G.cc.TEXT_ALIGNMENT_LEFT or 0
                local va = vAlign or _G.cc.VERTICAL_TEXT_ALIGNMENT_CENTER or 1
                local ok, lbl = pcall(origCreateTTF, self, safeText, ttfPath, sz, dims, ha, va)
                if ok and lbl then
                    return lbl
                end
                if type(origCreateSys) == "function" then
                    return origCreateSys(self, safeText, font or "", sz, dims, ha, va)
                end
                return nil
            end
            _G.cc.Label.createWithTTF = function(self, a1, a2, a3, ...)
                if type(a1) == "table" then
                    if type(a1.fontFilePath) == "string" then
                        a1.fontFilePath = resolveVietnameseFont(a1.fontFilePath)
                    end
                    return origCreateTTF(self, a1, sanitizeUtmText(a2), a3, ...)
                else
                    return origCreateTTF(self, sanitizeUtmText(a1), resolveVietnameseFont(a2), a3, ...)
                end
            end
        end
        if type(_G.cc.Label.setString) == "function" then
            local origSetStr = _G.cc.Label.setString
            _G.cc.Label.setString = function(self, text)
                return origSetStr(self, sanitizeUtmText(text))
            end
        end
        -- Route any direct cc.Label:enableOutline(...) call on Axmol 2.x to R8/LABEL_NORMAL shadow
        -- so no label anywhere in the game can enter the fragile RG8/LABLE_OUTLINE shader path.
        -- (ImageLabel.lua already renders full 360-degree 4-corner R8 outlines for UI labels/buttons.)
        do
            local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
            local safeEnableOutline = function(self, outlineColor, outlineSize)
                if not self then return end
                local oc = type(outlineColor) == "table" and outlineColor or { r = 0, g = 0, b = 0, a = 255 }
                local c4 = _G.cc.c4b(
                    tonumber(oc.r) or 0,
                    tonumber(oc.g) or 0,
                    tonumber(oc.b) or 0,
                    tonumber(oc.a) or 255
                )
                local d = math.max(1, math.min(2, tonumber(outlineSize) or 1.5))
                if type(self.enableShadow) == "function" then
                    pcall(self.enableShadow, self, c4, _G.cc.size(d, -d), 0)
                end
            end
            local lblTargets = {
                [1] = _G.cc and _G.cc.Label,
                [2] = _G.ax and _G.ax.Label,
                [3] = reg and reg["ax.Label"],
                [4] = reg and reg["cc.Label"],
                [5] = reg and reg["ax::Label"],
                [6] = reg and reg["cc::Label"],
            }
            for i = 1, 6 do
                local tbl = lblTargets[i]
                if type(tbl) == "table" then
                    rawset(tbl, "enableOutline", safeEnableOutline)
                    local idx = rawget(tbl, "__index")
                    if type(idx) == "table" then
                        rawset(idx, "enableOutline", safeEnableOutline)
                    end
                end
            end
        end
        _G.cc.Label.__inuFontWrapped = true
    end

    -- Also sanitize ccui.Text and ccui.Button title strings so no widget ever hits UTM .notdef
    if type(_G.ccui.Text) == "table" and not _G.ccui.Text.__inuFontWrapped then
        if type(_G.ccui.Text.create) == "function" then
            local origTextCreate = _G.ccui.Text.create
            _G.ccui.Text.create = function(self, text, fontName, fontSize, ...)
                if text ~= nil then
                    return origTextCreate(self, sanitizeUtmText(text), resolveVietnameseFont(fontName), tonumber(fontSize) or 24, ...)
                end
                return origTextCreate(self)
            end
        end
        if type(_G.ccui.Text.setString) == "function" then
            local origTextSetStr = _G.ccui.Text.setString
            _G.ccui.Text.setString = function(self, text)
                return origTextSetStr(self, sanitizeUtmText(text))
            end
        end
        _G.ccui.Text.__inuFontWrapped = true
    end
    if type(_G.ccui.Button) == "table" and type(_G.ccui.Button.setTitleText) == "function" and not _G.ccui.Button.__inuTitleWrapped then
        local origBtnSetTitle = _G.ccui.Button.setTitleText
        _G.ccui.Button.setTitleText = function(self, text)
            return origBtnSetTitle(self, sanitizeUtmText(text))
        end
        _G.ccui.Button.__inuTitleWrapped = true
    end

    -- Normalize font names passed to ccui.RichElementText:create
    if type(_G.ccui.RichElementText) == "table" and type(_G.ccui.RichElementText.create) == "function"
       and not _G.ccui.RichElementText.__inuFontWrapped then
        local origRETCreate = _G.ccui.RichElementText.create
        _G.ccui.RichElementText.create = function(self, tag, color, opacity, text, fontName, fontSize, ...)
            return origRETCreate(
                self,
                tag or 0,
                color or _G.cc.c3b(255, 255, 255),
                opacity or 255,
                sanitizeUtmText(text),
                resolveVietnameseFont(fontName),
                tonumber(fontSize) or 24,
                ...
            )
        end
        _G.ccui.RichElementText.__inuFontWrapped = true
    end

    -- Moqikaka custom ccui.RichText extensions (patch BOTH class tables AND tolua++ registry metatables!)
    do
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local rtState = setmetatable({}, { __mode = "k" })
        local function getRtState(self)
            local st = rtState[self]
            if not st then
                st = {}
                rtState[self] = st
            end
            return st
        end
        local rtMethods = {
            setAlignment = function(self, hAlign, vAlign)
                local st = getRtState(self)
                st.hAlign = hAlign
                st.vAlign = vAlign
                if type(self.setHorizontalAlignment) == "function" and hAlign ~= nil then
                    pcall(self.setHorizontalAlignment, self, hAlign)
                end
            end,
            setTextArrange = function(self, arrange)
                getRtState(self).arrange = arrange
            end,
            setLabelOutline = function(self, outlineColor, outlineSize)
                local st = getRtState(self)
                st.outlineColor = outlineColor
                st.outlineSize = math.max(1, tonumber(outlineSize) or 2)
                if type(self.formatText) == "function" then
                    pcall(self.formatText, self)
                end
                applyOutlineToRichChildren(self, st.outlineColor, st.outlineSize)
            end,
            enableShadow = function(self, shadowColor, shadowOffset)
                local st = getRtState(self)
                st.shadowColor = shadowColor
                st.shadowOffset = shadowOffset
            end,
            setImageElementScale = function(self, scale)
                getRtState(self).imageScale = tonumber(scale) or 1.0
            end,
        }
        local rtTargets = {
            [1] = _G.ccui and _G.ccui.RichText,
            [2] = _G.axui and _G.axui.RichText,
            [3] = reg and reg["axui.RichText"],
            [4] = reg and reg["ccui.RichText"],
        }
        for i = 1, 4 do
            local tbl = rtTargets[i]
            if type(tbl) == "table" then
                for k, fn in pairs(rtMethods) do
                    if rawget(tbl, k) == nil then rawset(tbl, k, fn) end
                end
                if not rawget(tbl, "__inuFormatWrapped") then
                    local origFmt = rawget(tbl, "formatText")
                    if type(origFmt) == "function" then
                        rawset(tbl, "__inuFormatWrapped", true)
                        rawset(tbl, "formatText", function(self, ...)
                            local res = origFmt(self, ...)
                            local st = rtState[self]
                            if st and st.outlineColor then
                                applyOutlineToRichChildren(self, st.outlineColor, st.outlineSize)
                            end
                            return res
                        end)
                    end
                end
            end
        end
    end

    -- Guard ccui.EditBox:setText(nil), font resolution, password font safety (avoid UTMCAFETA.ttf .notdef on bullet U+2022),
    -- and Moqikaka getInactiveLabel() on BOTH class & metatable
    do
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local ebState = setmetatable({}, { __mode = "k" })
        local function getEbState(self)
            local st = ebState[self]
            if not st then
                st = { isPassword = false, fontSize = 24 }
                ebState[self] = st
            end
            return st
        end
        local ebTargets = {
            [1] = _G.ccui and _G.ccui.EditBox,
            [2] = _G.axui and _G.axui.EditBox,
            [3] = reg and reg["axui.EditBox"],
            [4] = reg and reg["ccui.EditBox"],
        }
        for i = 1, 4 do
            local ebTbl = ebTargets[i]
            if type(ebTbl) == "table" and not rawget(ebTbl, "__inuSafeWrapped") then
                rawset(ebTbl, "__inuSafeWrapped", true)
                local origSetText = rawget(ebTbl, "setText")
                local origSetFont = rawget(ebTbl, "setFont")
                local origSetFontName = rawget(ebTbl, "setFontName")
                local origSetPhFont = rawget(ebTbl, "setPlaceholderFont")
                local origSetInputFlag = rawget(ebTbl, "setInputFlag")

                if type(origSetText) == "function" then
                    rawset(ebTbl, "setText", function(self, text)
                        return origSetText(self, tostring(text or ""))
                    end)
                end
                if type(origSetFont) == "function" then
                    rawset(ebTbl, "setFont", function(self, fontName, fontSize)
                        local st = getEbState(self)
                        local sz = tonumber(fontSize) or st.fontSize or 24
                        st.fontSize = sz
                        -- Password fields use system font ("") so bullet U+2022 renders cleanly instead of UTMCAFETA .notdef warning!
                        local targetFont = st.isPassword and "" or resolveVietnameseFont(fontName)
                        return origSetFont(self, targetFont, sz)
                    end)
                end
                if type(origSetFontName) == "function" then
                    rawset(ebTbl, "setFontName", function(self, fontName)
                        local st = getEbState(self)
                        local targetFont = st.isPassword and "" or resolveVietnameseFont(fontName)
                        return origSetFontName(self, targetFont)
                    end)
                end
                if type(origSetInputFlag) == "function" then
                    rawset(ebTbl, "setInputFlag", function(self, flag)
                        local st = getEbState(self)
                        local f = tonumber(flag)
                        st.isPassword = (f == 0)
                        local ret = origSetInputFlag(self, flag)
                        if st.isPassword then
                            if type(self.setInputMode) == "function" then
                                pcall(self.setInputMode, self, _G.cc and _G.cc.EDITBOX_INPUT_MODE_SINGLELINE or 6)
                            end
                            if type(origSetFont) == "function" then
                                pcall(origSetFont, self, "", st.fontSize or 24)
                            elseif type(origSetFontName) == "function" then
                                pcall(origSetFontName, self, "")
                            end
                        end
                        return ret
                    end)
                end
                if type(origSetPhFont) == "function" then
                    rawset(ebTbl, "setPlaceholderFont", function(self, fontName, fontSize)
                        return origSetPhFont(self, resolveVietnameseFont(fontName), tonumber(fontSize) or 24)
                    end)
                end
                if rawget(ebTbl, "getInactiveLabel") == nil then
                    rawset(ebTbl, "getInactiveLabel", function() return nil end)
                end
            end
        end
    end
end

-- ============================================================================
-- 7. Network Bridge: URL Rewriter + `cc.XMLHttpRequest` + `SocketManager` (WS)
--    Connects all original Lua calls directly to Cloudflare Workers:
--      https://inuyasha-web.huud09052009.workers.dev
-- ============================================================================

local function getBackendOrigin()
    if type(_G.NativeNet) == "table" and type(_G.NativeNet.getBaseUrl) == "function" then
        local ok, url = pcall(_G.NativeNet.getBaseUrl)
        if ok and type(url) == "string" and #url > 0 then
            return url:gsub("/+$", "")
        end
    end
    if type(_G.IPlatform) == "table" and type(_G.IPlatform.getInstance) == "function" then
        local ok, inst = pcall(_G.IPlatform.getInstance, _G.IPlatform)
        if ok and inst and type(inst.getBackendBaseUrl) == "function" then
            local okU, url = pcall(inst.getBackendBaseUrl, inst)
            if okU and type(url) == "string" and #url > 0 then
                return url:gsub("/+$", "")
            end
        end
    end
    return DEFAULT_BACKEND_ORIGIN
end

function M.rewriteBackendUrl(rawUrl)
    local url = tostring(rawUrl or "")
    if url == "" then
        return getBackendOrigin()
    end

    -- Prefer C++ NativeNetBridge::rewriteUrl when available
    if type(_G.NativeNet) == "table" and type(_G.NativeNet.rewriteUrl) == "function" then
        local ok, rewritten = pcall(_G.NativeNet.rewriteUrl, url)
        if ok and type(rewritten) == "string" and #rewritten > 0 then
            url = rewritten
        end
    end

    local origin = getBackendOrigin()

    -- Rewrite legacy moqikaka / localhost / private LAN / workers.dev non-CDN origins to Render backend
    local lower = string.lower(url)
    local isLegacyHost = lower:find("moqikaka%.com")
        or (lower:find("workers%.dev") and not lower:find("/public/res/", 1, true))
        or lower:find("^https?://192%.168%.")
        or lower:find("^https?://10%.")
        or lower:find("^https?://127%.0%.0%.1")
        or lower:find("^https?://localhost")
        or lower:find("^/")

    if isLegacyHost then
        local pathAndQuery = url
        if lower:find("^https?://") then
            pathAndQuery = url:match("^https?://[^/]+(.*)$") or ""
        end
        if pathAndQuery == "" then
            pathAndQuery = "/"
        elseif string.sub(pathAndQuery, 1, 1) ~= "/" then
            pathAndQuery = "/" .. pathAndQuery
        end
        url = origin .. pathAndQuery
    end

    -- Normalize canonical Cloudflare Workers routes while preserving query string
    local pathOnly, query = url:match("^([^?]+)(%??.*)$")
    pathOnly = pathOnly or url
    query = query or ""
    local pathLower = string.lower(pathOnly)

    if pathLower:match("/client%.aspx$") or pathLower:match("/api/rpc$") then
        local reqOrigin = pathOnly:match("^(https?://[^/]+)") or origin
        _G.__INU_ACTIVE_BACKEND_ORIGIN__ = reqOrigin
        url = reqOrigin .. "/api/rpc" .. query
    elseif pathLower:match("serverlist_client%.ashx$") then
        url = origin .. "/api/serverlist" .. query
    else
        local sdkSub = pathOnly:match("/[sS][dD][kK]/(.+)$")
        if sdkSub and not pathLower:find("/api/sdk/", 1, true) then
            url = origin .. "/api/sdk/" .. sdkSub .. query
        end
    end

    return url
end

local function installNetworkCompat()
    -- Constants required by HttpClient.lua, StartGameScene.lua, AccountManage.lua, ChatMng.lua
    _G.cc.XMLHTTPREQUEST_RESPONSE_STRING       = _G.cc.XMLHTTPREQUEST_RESPONSE_STRING       or 0
    _G.cc.XMLHTTPREQUEST_RESPONSE_ARRAY_BUFFER = _G.cc.XMLHTTPREQUEST_RESPONSE_ARRAY_BUFFER or 1
    _G.cc.XMLHTTPREQUEST_RESPONSE_BLOB         = _G.cc.XMLHTTPREQUEST_RESPONSE_BLOB         or 2
    _G.cc.XMLHTTPREQUEST_RESPONSE_DOCUMENT     = _G.cc.XMLHTTPREQUEST_RESPONSE_DOCUMENT     or 3
    _G.cc.XMLHTTPREQUEST_RESPONSE_JSON         = _G.cc.XMLHTTPREQUEST_RESPONSE_JSON         or 4

    _G.cc.WEBSOCKET_OPEN     = _G.cc.WEBSOCKET_OPEN     or 0
    _G.cc.WEBSOCKET_MESSAGE  = _G.cc.WEBSOCKET_MESSAGE  or 1
    _G.cc.WEBSOCKET_CLOSE    = _G.cc.WEBSOCKET_CLOSE    or 2
    _G.cc.WEBSOCKET_ERROR    = _G.cc.WEBSOCKET_ERROR    or 3
    _G.cc.WEBSOCKET_STATE_CONNECTING = _G.cc.WEBSOCKET_STATE_CONNECTING or 0
    _G.cc.WEBSOCKET_STATE_OPEN       = _G.cc.WEBSOCKET_STATE_OPEN       or 1
    _G.cc.WEBSOCKET_STATE_CLOSING    = _G.cc.WEBSOCKET_STATE_CLOSING    or 2
    _G.cc.WEBSOCKET_STATE_CLOSED     = _G.cc.WEBSOCKET_STATE_CLOSED     or 3

    -- Wrap cc.XMLHttpRequest so:
    --   1. Legacy moqikaka URLs are rewritten to Cloudflare Workers.
    --   2. `xhr:setUnzip(bool)` (Moqikaka custom method in AccountManage.lua:145) works.
    --   3. Callback ALWAYS receives `"SUCCESS"` or `"FAIL"` as first arg (required by
    --      HttpClient.lua:213, StartGameScene.lua:562, AccountManage.lua:150!).
    --   4. Routes through C++ `NativeNet.httpRequest` when present, falling back to
    --      Axmol's built-in `cc.XMLHttpRequest` if NativeNet is absent.
    local rawNativeXhr = _G.cc.XMLHttpRequest
    local CompatXHR = {}
    CompatXHR.__index = CompatXHR

    function CompatXHR:new()
        return setmetatable({
            responseType = _G.cc.XMLHTTPREQUEST_RESPONSE_STRING,
            status = 0,
            readyState = 0,
            response = "",
            responseText = "",
            _method = "GET",
            _url = "",
            _headers = {},
            _handler = nil,
            _unzip = false,
            _aborted = false,
        }, CompatXHR)
    end

    function CompatXHR:setUnzip(flag)
        self._unzip = flag == true
    end

    function CompatXHR:setRequestHeader(key, val)
        if key then
            self._headers[tostring(key)] = tostring(val or "")
        end
    end

    function CompatXHR:open(method, url)
        self._method = string.upper(tostring(method or "GET"))
        self._url = M.rewriteBackendUrl(url)
        self.readyState = 1
    end

    function CompatXHR:registerScriptHandler(fn)
        self._handler = fn
    end

    function CompatXHR:unregisterScriptHandler()
        self._handler = nil
    end

    function CompatXHR:abort()
        self._aborted = true
        if self._retryEntry then
            local okDir, dir = pcall(function() return _G.cc.Director:getInstance() end)
            if okDir and dir and dir.getScheduler then
                pcall(function() dir:getScheduler():unscheduleScriptEntry(self._retryEntry) end)
            end
            self._retryEntry = nil
        end
        if self._inner and type(self._inner.abort) == "function" then
            pcall(self._inner.abort, self._inner)
        end
    end

    function CompatXHR:send(body)
        local payload = (body ~= nil) and tostring(body) or ""
        local method = self._method
        local url = self._url

        -- Preferred path: C++ NativeNetBridge (guaranteed TLS/HTTPS on Win32/Android/iOS)
        if type(_G.NativeNet) == "table" and type(_G.NativeNet.httpRequest) == "function" then
            local hdrs = {}
            local hasUa, hasCt = false, false
            for hk, hv in pairs(self._headers) do
                hdrs[hk] = hv
                local kl = string.lower(tostring(hk))
                if kl == "user-agent" then hasUa = true end
                if kl == "content-type" then hasCt = true end
            end
            if not hasUa then
                hdrs["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) InuYasha/1.3"
            end
            if not hasCt and (method == "POST" or method == "PUT") and #payload > 0 then
                local firstCh = payload:match("^%s*(.)")
                if firstCh == "{" or firstCh == "[" then
                    hdrs["Content-Type"] = "application/json"
                else
                    hdrs["Content-Type"] = "application/x-www-form-urlencoded;charset=UTF-8"
                end
            end
            local reqOpts = {
                method = method,
                url = url,
                body = payload,
                headers = hdrs,
                timeout = 20,
            }
            local lowerUrl = string.lower(tostring(url or ""))
            local canRetryTransient = (lowerUrl:find("/api/serverlist", 1, true) ~= nil)
                or (lowerUrl:find("/api/sdk/", 1, true) ~= nil)
            local retryDelays = { 0.5, 1.0 }
            local attempt = 0

            local function deliverResponse(status, text, succeeded)
                if self._aborted then return end
                self.status = status
                self.readyState = 4
                self.response = text
                self.responseText = text
                if type(self._handler) == "function" then
                    local evtName = succeeded and "SUCCESS" or "FAIL"
                    local tb = type(_G.__G__TRACKBACK__) == "function" and _G.__G__TRACKBACK__ or (debug and debug.traceback)
                    if type(tb) == "function" then
                        local okH, errH = xpcall(function() self._handler(evtName) end, tb)
                        if not okH then
                            safeLog("[CompatXHR] handler error: " .. tostring(errH))
                        end
                    else
                        self._handler(evtName)
                    end
                end
            end

            local function dispatchNative()
                attempt = attempt + 1
                return pcall(_G.NativeNet.httpRequest, reqOpts, function(resp)
                    if self._aborted then return end
                    local status = (type(resp) == "table" and tonumber(resp.statusCode or resp.status)) or -1
                    local text = (type(resp) == "table" and tostring(resp.body or resp.response or "")) or ""
                    local succeeded
                    if type(resp) == "table" and resp.succeeded ~= nil then
                        succeeded = (resp.succeeded == true)
                    else
                        succeeded = (status >= 200 and status < 300)
                    end
                    local isTransient = (not succeeded) and (status <= 0 or status == 502 or status == 503 or status == 504)
                    if canRetryTransient and isTransient and attempt <= #retryDelays then
                        local delaySec = retryDelays[attempt]
                        local okDir, dir = pcall(function() return _G.cc.Director:getInstance() end)
                        local sched = (okDir and dir and dir.getScheduler) and dir:getScheduler() or nil
                        if sched and type(sched.scheduleScriptFunc) == "function" then
                            safeLog("[CompatXHR] transient status=" .. tostring(status) .. " on " .. tostring(url) .. ", retrying in " .. tostring(delaySec) .. "s (attempt " .. tostring(attempt + 1) .. ")")
                            local entryId = nil
                            entryId = sched:scheduleScriptFunc(function()
                                if entryId then
                                    pcall(function() sched:unscheduleScriptEntry(entryId) end)
                                    if self._retryEntry == entryId then self._retryEntry = nil end
                                    entryId = nil
                                end
                                if self._aborted then return end
                                local okRetry = dispatchNative()
                                if not okRetry then
                                    deliverResponse(status, text, false)
                                end
                            end, delaySec, false)
                            self._retryEntry = entryId
                            return
                        end
                    end
                    deliverResponse(status, text, succeeded)
                end)
            end

            local okCall = dispatchNative()
            if okCall then
                return
            end
        end

        -- Fallback path: Axmol's built-in cc.XMLHttpRequest (with "SUCCESS"/"FAIL" arg adapter)
        if rawNativeXhr and rawNativeXhr ~= CompatXHR and type(rawNativeXhr.new) == "function" then
            local inner = rawNativeXhr:new()
            self._inner = inner
            inner.responseType = _G.cc.XMLHTTPREQUEST_RESPONSE_STRING
            inner:open(method, url)
            for k, v in pairs(self._headers) do
                if type(inner.setRequestHeader) == "function" then
                    pcall(inner.setRequestHeader, inner, k, v)
                end
            end
            inner:registerScriptHandler(function()
                if self._aborted then return end
                local status = tonumber(inner.status) or -1
                local text = tostring(inner.response or "")
                self.status = status
                self.readyState = tonumber(inner.readyState) or 4
                self.response = text
                self.responseText = text
                local ok = (status >= 200 and status < 300)
                if type(self._handler) == "function" then
                    self._handler(ok and "SUCCESS" or "FAIL")
                end
            end)
            if payload ~= "" then
                inner:send(payload)
            else
                inner:send()
            end
            return
        end

        -- Offline / no transport fallback
        self.status = -1
        self.readyState = 4
        self.response = ""
        self.responseText = ""
        if type(self._handler) == "function" then
            self._handler("FAIL")
        end
    end

    _G.cc.XMLHttpRequest = CompatXHR

    -- SocketListener / SocketManager WebSocket bridge for ChatMng.lua (/api/chat)
    -- and GodDomain/SocketMng.lua (/api/goddomain), backed by C++ NativeNetBridge.
    if type(_G.SocketListener) ~= "table" then
        local SL = {}
        SL.__index = SL
        function SL:new()
            return setmetatable({ _func = nil, _extFunc = nil }, self)
        end
        function SL:setFuncID(fn)
            self._func = fn
        end
        function SL:setExtFuncID(fn)
            self._extFunc = fn
        end
        _G.SocketListener = SL
    end

    if type(_G.SocketManager) ~= "table" then
        _G.__native_active_sockets = _G.__native_active_sockets or {}
        local SM = {}
        SM.__index = SM

        function SM:create()
            return setmetatable({ _wsId = 0, _listener = nil, _isExt = false }, self)
        end

        function SM:init(ip, port, extra, listener)
            self._listener = listener
            local isExt = type(listener) == "table" and type(listener._extFunc) == "function"
            self._isExt = isExt
            local channel = isExt and "goddomain" or "chat"
            local wsConnect = _G.__host_ws_connect or (_G.NativeNet and _G.NativeNet.wsConnect)
            if type(wsConnect) ~= "function" then
                return false
            end
            local ok, id = pcall(wsConnect, tostring(ip or ""), tonumber(port) or 0, channel)
            if ok and type(id) == "number" and id > 0 then
                self._wsId = id
                _G.__native_active_sockets[id] = self
                return true
            end
            return false
        end

        function SM:addMessageToSendQueue(msg)
            local wsSend = _G.__host_ws_send or (_G.NativeNet and _G.NativeNet.wsSend)
            if self._wsId and self._wsId > 0 and type(wsSend) == "function" then
                pcall(wsSend, self._wsId, tostring(msg or ""))
            end
        end

        function SM:addIdMessageToSendQueue(reqId, msg)
            local wsSend = _G.__host_ws_send or (_G.NativeNet and _G.NativeNet.wsSend)
            if not (self._wsId and self._wsId > 0 and type(wsSend) == "function") then
                return
            end
            local raw = tostring(msg or "")
            local payload = raw
            local dec = M._jsonDecode or (_G.cjson and _G.cjson.decode)
            local enc = M._jsonEncode or (_G.cjson and _G.cjson.encode)
            if type(dec) == "function" and type(enc) == "function" then
                local okD, tbl = pcall(dec, raw)
                if okD and type(tbl) == "table" then
                    tbl.Id = tonumber(reqId) or reqId
                    if type(_G.NetworkResData) == "table"
                       and type(_G.NetworkResData.getPlayerInfo) == "function" then
                        local okP, pInfo = pcall(function() return _G.NetworkResData:getPlayerInfo() end)
                        if okP and type(pInfo) == "table" then
                            if not tbl.PlayerId and pInfo.PlayerId and pInfo.PlayerId ~= "" then
                                tbl.PlayerId = pInfo.PlayerId
                            end
                            if not tbl.Session and pInfo.Session and pInfo.Session ~= "" then
                                tbl.Session = pInfo.Session
                            end
                        end
                    end
                    local okE, out = pcall(enc, tbl)
                    if okE and type(out) == "string" then
                        payload = out
                    end
                end
            end
            pcall(wsSend, self._wsId, payload)
        end

        function SM:reconnect()
            local wsReconnect = _G.__host_ws_reconnect or (_G.NativeNet and _G.NativeNet.wsReconnect)
            if self._wsId and self._wsId > 0 and type(wsReconnect) == "function" then
                pcall(wsReconnect, self._wsId)
            end
        end

        function SM:destroy()
            if self._wsId and self._wsId > 0 then
                _G.__native_active_sockets[self._wsId] = nil
                local wsClose = _G.__host_ws_close or (_G.NativeNet and _G.NativeNet.wsClose)
                if type(wsClose) == "function" then
                    pcall(wsClose, self._wsId)
                end
                self._wsId = 0
            end
            self._listener = nil
            self._isExt = false
        end

        _G.SocketManager = SM

        -- Schedule a lightweight per-frame poller when Lua owns SocketManager
        if not _G.__inuWsPumpScheduled and _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
            local okDir, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
            if okDir and dir and type(dir.getScheduler) == "function" then
                local scheduler = dir:getScheduler()
                if scheduler and type(scheduler.scheduleScriptFunc) == "function" then
                    _G.__inuWsPumpScheduled = true
                    scheduler:scheduleScriptFunc(function()
                        local wsPoll = _G.__host_ws_poll or (_G.NativeNet and _G.NativeNet.wsPoll)
                        if type(wsPoll) ~= "function" or not next(_G.__native_active_sockets) then
                            return
                        end
                        local snapshot = {}
                        for id, mgr in pairs(_G.__native_active_sockets) do
                            snapshot[#snapshot + 1] = { id, mgr }
                        end
                        for i = 1, #snapshot do
                            local id = snapshot[i][1]
                            local mgr = snapshot[i][2]
                            if _G.__native_active_sockets[id] == mgr then
                                local listener = mgr and mgr._listener
                                local extFn = listener and listener._extFunc
                                local fn = listener and listener._func
                                if type(extFn) == "function" or type(fn) == "function" then
                                    for _ = 1, 16 do
                                        if _G.__native_active_sockets[id] ~= mgr then break end
                                        local ev, payload, msgId = wsPoll(id)
                                        if not ev then break end
                                        if type(extFn) == "function" then
                                            local okE, errE = pcall(extFn, ev, msgId or 0, payload)
                                            if not okE then safeLog("[ExtSocket Error]", errE) end
                                        elseif type(fn) == "function" then
                                            local okC, errC = pcall(fn, ev, payload)
                                            if not okC then safeLog("[ChatSocket Error]", errC) end
                                        end
                                    end
                                end
                            end
                        end
                    end, 0, false)
                end
            end
        end
    end
end

-- ============================================================================
-- 8. Platform SDK, CN Blocker Bypass & Native Login Polish
-- ============================================================================

local function installPlatformAndSdkCompat()
    -- MQHandlerHelper fallback if C++ did not bind it
    if type(_G.MQHandlerHelper) ~= "table" then
        local handlers = {}
        local inst = {}
        function inst:addEventHandler(name, fn)
            if name and type(fn) == "function" then
                handlers[tostring(name)] = fn
            end
        end
        function inst:removeEventHandler(name)
            if name then
                handlers[tostring(name)] = nil
            end
        end
        function inst:dispatchEvent(name, payload)
            local fn = handlers[tostring(name or "")]
            if type(fn) == "function" then
                local ok, err = pcall(fn, payload)
                if not ok then safeLog("[MQHandlerHelper]", name, err) end
            end
        end
        _G.MQHandlerHelper = {
            getInstance = function() return inst end,
        }
    end

    -- Default config overrides: skip CN third-party SDK blockers, force-upgrade dialog,
    -- Android OBB unzip gate, CN publisher splash logos, and anti-addiction gate.
    local defaultCfg = {
        Channel       = "mqkk",
        Debug         = "0",
        LogInfo       = "0",
        GodModel      = "0",
        PartnerID     = "1",
        Version       = "1",
        ClientVersion = "1.0.0",
        ProjectName   = "Inuyasha",
        LoginKey      = DEFAULT_LOGIN_KEY,
        ManageCenter  = DEFAULT_BACKEND_ORIGIN .. "/api/serverlist",
        ReleaseDomain = DEFAULT_BACKEND_ORIGIN .. "/",
        DebugDomain   = DEFAULT_BACKEND_ORIGIN .. "/",
        CanLogout     = "true",
        UserCenter    = "false",
        GameForum     = "false",
        FangChenMi    = "0",
        OldDevice     = "0",
        ObbMain       = "",
        ThirdLogo1    = "",
        ThirdLogo2    = "",
    }

    if type(_G.IPlatform) ~= "table" then
        local cfg = {}
        for k, v in pairs(defaultCfg) do cfg[k] = v end
        local inst = {}
        function inst:getConfigItem(key)
            return cfg[tostring(key or "")] or ""
        end
        function inst:setConfigItems(pipeStr)
            for pair in string.gmatch(tostring(pipeStr or ""), "[^|]+") do
                local k, v = pair:match("^([^=]+)=(.*)$")
                if k then cfg[k] = v end
            end
        end
        function inst:getBackendBaseUrl() return DEFAULT_BACKEND_ORIGIN end
        local cachedFallbackUuid = nil
        function inst:getDeviceUUID()
            if cachedFallbackUuid and #cachedFallbackUuid >= 16 then
                return cachedFallbackUuid
            end
            local fu = _G.cc and _G.cc.FileUtils and _G.cc.FileUtils.getInstance and _G.cc.FileUtils:getInstance()
            local wp = fu and type(fu.getWritablePath) == "function" and fu:getWritablePath() or ""
            local path = (wp ~= "") and (wp .. "device_uuid.txt") or ""
            if path ~= "" then
                local f = io.open(path, "r")
                if f then
                    local saved = tostring(f:read("*a") or ""):gsub("%s+", "")
                    f:close()
                    if #saved >= 16 and saved ~= "native-cpp-device" then
                        cachedFallbackUuid = saved
                        return cachedFallbackUuid
                    end
                end
            end
            math.randomseed(os.time() + math.floor((os.clock() or 0) * 1000000))
            local tmpl = "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx"
            cachedFallbackUuid = string.gsub(tmpl, "[xy]", function(c)
                local v = (c == "x") and math.random(0, 15) or math.random(8, 11)
                return string.format("%x", v)
            end)
            if path ~= "" then
                local wf = io.open(path, "w")
                if wf then
                    wf:write(cachedFallbackUuid)
                    wf:close()
                end
            end
            return cachedFallbackUuid
        end
        function inst:getDeviceMAC() return "00:00:00:00:00:00" end
        function inst:getDeviceIMEI() return "" end
        function inst:getOSType() return "native" end
        function inst:getOSVersion() return "1.0" end
        function inst:isLowMemory() return false end
        function inst:onEnter() end
        function inst:onExit() end
        function inst:destroy() end
        function inst:dump(msg) safeLog(msg) end
        function inst:stepInfo() end
        function inst:cpInfo() end
        function inst:advertise() end
        function inst:login() end
        function inst:logout() end
        function inst:isRechargeSupported() return true end
        function inst:rechargeBegin() end
        function inst:recharge(infoJson, cb)
            if type(cb) == "function" then pcall(cb, "0") end
        end
        function inst:rechargeEnd() end
        function inst:openUrl() return false end
        function inst:copyWords() return false end
        function inst:openWebView() return 0 end
        function inst:closeWebView() end
        function inst:share(_, cb)
            if type(cb) == "function" then pcall(cb, '{"result":"success","message":0}') end
        end
        function inst:sdkModuleOpt() end

        _G.IPlatform = {
            getInstance = function() return inst end,
        }
    else
        -- Ensure C++ IPlatform instance has our clean Cloudflare Workers config & skips CN SDK blockers
        local okInst, inst = pcall(_G.IPlatform.getInstance, _G.IPlatform)
        if okInst and inst and type(inst.setConfigItems) == "function" then
            local parts = {
                "Channel=mqkk",
                "PartnerID=1",
                "ClientVersion=1.0.0",
                "FangChenMi=0",
                "ObbMain=",
                "ThirdLogo1=",
                "ThirdLogo2=",
                "LoginKey=" .. DEFAULT_LOGIN_KEY,
                "ManageCenter=" .. DEFAULT_BACKEND_ORIGIN .. "/api/serverlist",
                "ReleaseDomain=" .. DEFAULT_BACKEND_ORIGIN .. "/",
                "DebugDomain=" .. DEFAULT_BACKEND_ORIGIN .. "/",
            }
            pcall(inst.setConfigItems, inst, table.concat(parts, "|"))
        end
    end

    -- Safe stubs for legacy Cocos2d-x helpers referenced in CrashInfo / GameLoginScene / AssetsMgr
    if type(_G.CZlibCompress) ~= "table" then
        _G.CZlibCompress = {
            compressFileAndBase64 = function() return "" end,
        }
    end
    if type(_G.UnzipFile) ~= "table" then
        local UZ = {}
        UZ.__index = UZ
        function UZ:new(cb)
            local node = (_G.cc.Node and _G.cc.Node.create) and _G.cc.Node:create() or {}
            node.unzip = function()
                if type(cb) == "function" then
                    pcall(cb, "unzipSuccess", 100, 1)
                end
            end
            return node
        end
        _G.UnzipFile = UZ
    end

    -- Clean up Web-only PWA "Cài Đặt iOS / Android" install cards on native C++ builds
    -- by wrapping `require("Login.GameLoginScene")` cleanly without modifying public/src!
    if type(_G.require) == "function" and not _G.__inuLoginHookInstalled then
        _G.__inuLoginHookInstalled = true
        local prevReq = _G.require
        _G.require = function(modName, ...)
            local res = prevReq(modName, ...)
            if modName == "Login.GameLoginScene" and type(res) == "table" and not res.__inuNativeLoginWrapped then
                res.__inuNativeLoginWrapped = true
                local origCreateMqkk = res.createMqkkUI
                if type(origCreateMqkk) == "function" then
                    res.createMqkkUI = function(self, ...)
                        origCreateMqkk(self, ...)
                        -- Hide Web PWA install cards & center the native login popup
                        if self.mIosInstallCard and type(self.mIosInstallCard.setVisible) == "function" then
                            self.mIosInstallCard:setVisible(false)
                        end
                        if self.mAndroidInstallCard and type(self.mAndroidInstallCard.setVisible) == "function" then
                            self.mAndroidInstallCard:setVisible(false)
                        end
                        if self.mLoginPanel and self.mLoginPanel.mBgSprite and _G.display then
                            pcall(self.mLoginPanel.mBgSprite.setPosition,
                                self.mLoginPanel.mBgSprite,
                                _G.cc.p(_G.display.cx, _G.display.cy))
                        end
                    end
                end
            end
            return res
        end
    end
end

-- ============================================================================
-- 9. Public Entry Points
-- ============================================================================

local RES_SUBDIRS = { "ui", "animation", "map", "music", "resManual" }

local function expandResSearchPaths(paths)
    local out = {}
    local seen = {}
    local function push(p)
        if type(p) ~= "string" or #p == 0 then return end
        local norm = p:gsub("\\", "/")
        if norm:sub(-1) ~= "/" then norm = norm .. "/" end
        if not seen[norm] then
            seen[norm] = true
            out[#out + 1] = norm
        end
    end

    local hasConcreteResRoot = false
    for _, raw in ipairs(paths or {}) do
        local p = tostring(raw or ""):gsub("\\", "/")
        if #p > 0 then
            if p:sub(-1) ~= "/" then p = p .. "/" end
            push(p)
            if p:match("/res/$") or p == "res/" then
                hasConcreteResRoot = true
                for _, sub in ipairs(RES_SUBDIRS) do
                    push(p .. sub .. "/")
                end
            end
        end
    end
    if not hasConcreteResRoot then
        push("res/")
        for _, sub in ipairs(RES_SUBDIRS) do
            push("res/" .. sub .. "/")
        end
    end
    return out
end

local function installResSubdirSearchPaths()
    if not (_G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function") then
        return
    end
    local okFu, fu = pcall(_G.cc.FileUtils.getInstance, _G.cc.FileUtils)
    if not okFu or not fu then return end

    if type(fu.getSearchPaths) == "function" and type(fu.setSearchPaths) == "function" then
        local mt = getmetatable(fu)
        local idx = mt and mt.__index
        if type(idx) == "table" and not rawget(idx, "__inuSearchPathsWrapped") then
            rawset(idx, "__inuSearchPathsWrapped", true)
            local origSet = rawget(idx, "setSearchPaths")
            if type(origSet) == "function" then
                rawset(idx, "setSearchPaths", function(self, arr)
                    clearFontResolveCache()
                    return origSet(self, expandResSearchPaths(arr))
                end)
            end
        end
        local okCur, curPaths = pcall(fu.getSearchPaths, fu)
        if okCur and type(curPaths) == "table" then
            pcall(fu.setSearchPaths, fu, expandResSearchPaths(curPaths))
        end
    elseif type(fu.addSearchPath) == "function" then
        for _, sub in ipairs(RES_SUBDIRS) do
            pcall(fu.addSearchPath, fu, "Content/res/" .. sub)
            pcall(fu.addSearchPath, fu, "res/" .. sub)
            pcall(fu.addSearchPath, fu, "assets/res/" .. sub)
        end
    end

    if type(_G.InuOta) == "table" and type(_G.InuOta.applySearchPaths) == "function" and not _G.InuOta.__inuWrappedApply then
        _G.InuOta.__inuWrappedApply = true
        local origApply = _G.InuOta.applySearchPaths
        _G.InuOta.applySearchPaths = function(...)
            clearFontResolveCache()
            local r = origApply(...)
            if type(fu.getSearchPaths) == "function" and type(fu.setSearchPaths) == "function" then
                local okC, cp = pcall(fu.getSearchPaths, fu)
                if okC and type(cp) == "table" then
                    pcall(fu.setSearchPaths, fu, expandResSearchPaths(cp))
                end
            end
            return r
        end
    end
end

local function installMoqikakaAndAxmol2MethodShims()
    local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
    local function patchClassAndMt(ccCls, axCls, mtNames, methods)
        local targets = {}
        if type(ccCls) == "table" then targets[#targets + 1] = ccCls end
        if type(axCls) == "table" and axCls ~= ccCls then targets[#targets + 1] = axCls end
        if type(reg) == "table" and type(mtNames) == "table" then
            for _, mtn in ipairs(mtNames) do
                if type(reg[mtn]) == "table" then
                    targets[#targets + 1] = reg[mtn]
                end
            end
        end
        for _, tbl in ipairs(targets) do
            local idx = rawget(tbl, "__index")
            for k, fn in pairs(methods) do
                if rawget(tbl, k) == nil then
                    rawset(tbl, k, fn)
                end
                if type(idx) == "table" and rawget(idx, k) == nil then
                    rawset(idx, k, fn)
                end
            end
        end
    end

    -- 1. Node & Widget: Axmol 2.x renames + Moqikaka getExtendNode/getExtendNode2 (Ui.lua:557-558)
    patchClassAndMt(_G.cc and _G.cc.Node, _G.ax and _G.ax.Node,
        {
            "ax.Node", "cc.Node", "ax.Layer", "ax.LayerColor", "ax.Scene",
            "ax.Sprite", "ax.Label", "axui.Widget", "axui.Layout", "axui.Button",
            "axui.ImageView", "axui.Scale9Sprite", "sp.SkeletonAnimation",
        },
        {
            ignoreAnchorPointForPosition = function(self, ignore)
                if type(self.setIgnoreAnchorPointForPosition) == "function" then
                    return self:setIgnoreAnchorPointForPosition(ignore and true or false)
                end
            end,
            setZOrder = function(self, z)
                if type(self.setLocalZOrder) == "function" then return self:setLocalZOrder(z) end
            end,
            getZOrder = function(self)
                if type(self.getLocalZOrder) == "function" then return self:getLocalZOrder() end
                return 0
            end,
            setVertexZ = function(self, z)
                if type(self.setPositionZ) == "function" then return self:setPositionZ(z) end
            end,
            getVertexZ = function(self)
                if type(self.getPositionZ) == "function" then return self:getPositionZ() end
                return 0
            end,
            getOrderOfArrival = function(self)
                if type(self.getLocalZOrder) == "function" then return self:getLocalZOrder() end
                return 0
            end,
            setOrderOfArrival = function() end,
            scheduleUpdate = function(self)
                if type(self.scheduleUpdateWithPriorityLua) == "function" and type(self.update) == "function" then
                    return self:scheduleUpdateWithPriorityLua(function(dt) self:update(dt) end, 0)
                end
            end,
            getExtendNode = function(self)
                local peer = tolua.getpeer(self)
                if not peer then peer = {}; tolua.setpeer(self, peer) end
                if not peer.__inuExtNode1 or tolua.isnull(peer.__inuExtNode1) then
                    local n = _G.cc.Node:create()
                    local sz = self:getContentSize()
                    n:setPosition((sz and sz.width or 0) * 0.5, (sz and sz.height or 0) * 0.5)
                    self:addChild(n, 10)
                    peer.__inuExtNode1 = n
                end
                return peer.__inuExtNode1
            end,
            getExtendNode2 = function(self)
                local peer = tolua.getpeer(self)
                if not peer then peer = {}; tolua.setpeer(self, peer) end
                if not peer.__inuExtNode2 or tolua.isnull(peer.__inuExtNode2) then
                    local n = _G.cc.Node:create()
                    local sz = self:getContentSize()
                    n:setPosition((sz and sz.width or 0) * 0.5, (sz and sz.height or 0) * 0.5)
                    self:addChild(n, 11)
                    peer.__inuExtNode2 = n
                end
                return peer.__inuExtNode2
            end,
        }
    )

    -- 1b. Label: Cocos2d-x / Web-shim setFontSize / getFontSize compatibility for Axmol 2.x ax.Label
    --     (Prevents nil-method crashes when Lua calls label:setFontSize() on TTF/system cc.Label, e.g. CardNode:setCardCount)
    patchClassAndMt(_G.cc and _G.cc.Label, _G.ax and _G.ax.Label, { "ax.Label", "cc.Label" }, {
        setFontSize = function(self, size)
            local sz = tonumber(size)
            if not sz or sz <= 0 then return end
            if type(self.getTTFConfig) == "function" and type(self.setTTFConfig) == "function" then
                local okCfg, cfg = pcall(self.getTTFConfig, self)
                if okCfg and type(cfg) == "table" and type(cfg.fontFilePath) == "string" and #cfg.fontFilePath > 0 then
                    cfg.fontSize = sz
                    if pcall(self.setTTFConfig, self, cfg) then
                        return
                    end
                end
            end
            if type(self.setSystemFontSize) == "function" then
                pcall(self.setSystemFontSize, self, sz)
            end
        end,
        getFontSize = function(self)
            if type(self.getTTFConfig) == "function" then
                local okCfg, cfg = pcall(self.getTTFConfig, self)
                if okCfg and type(cfg) == "table" and tonumber(cfg.fontSize) and cfg.fontSize > 0 then
                    return cfg.fontSize
                end
            end
            if type(self.getSystemFontSize) == "function" then
                local okSys, sz = pcall(self.getSystemFontSize, self)
                if okSys and tonumber(sz) then return sz end
            end
            return 24
        end,
    })

    -- 2. Sprite: setFlipX / setFlipY / isFlipX / isFlipY
    patchClassAndMt(_G.cc and _G.cc.Sprite, _G.ax and _G.ax.Sprite, { "ax.Sprite", "cc.Sprite" }, {
        setFlipX = function(self, flag)
            if type(self.setFlippedX) == "function" then return self:setFlippedX(flag and true or false) end
        end,
        setFlipY = function(self, flag)
            if type(self.setFlippedY) == "function" then return self:setFlippedY(flag and true or false) end
        end,
        isFlipX = function(self)
            if type(self.isFlippedX) == "function" then return self:isFlippedX() end
            return false
        end,
        isFlipY = function(self)
            if type(self.isFlippedY) == "function" then return self:isFlippedY() end
            return false
        end,
    })

    -- 2b. Cocos2d-x 3.x 2-arg setBlendFunc(glSrc, glDst) -> Axmol 2.x RHI 1-arg setBlendFunc({ src = ..., dst = ... })
    --     (Fixes HomeScene.lua:3342 createTopLayer player HUD bar & HomeScene.lua:1196 additive glow sprites!)
    do
        local GL_TO_AX_BLEND = {
            [0]      = 0,  -- ZERO
            [1]      = 1,  -- ONE
            [0x0300] = 2,  -- SRC_COLOR
            [0x0301] = 3,  -- ONE_MINUS_SRC_COLOR
            [0x0302] = 4,  -- SRC_ALPHA
            [0x0303] = 5,  -- ONE_MINUS_SRC_ALPHA
            [0x0304] = 6,  -- DST_ALPHA
            [0x0305] = 7,  -- ONE_MINUS_DST_ALPHA
            [0x0306] = 8,  -- DST_COLOR
            [0x0307] = 9,  -- ONE_MINUS_DST_COLOR
            [0x0308] = 10, -- SRC_ALPHA_SATURATE
        }
        local function mapBlendFactor(v, fallback)
            local n = tonumber(v)
            if not n then return fallback end
            n = math.floor(n)
            if GL_TO_AX_BLEND[n] ~= nil then
                return GL_TO_AX_BLEND[n]
            end
            return n
        end
        local function wrapBlendTable(tbl)
            if type(tbl) ~= "table" or rawget(tbl, "__inuBlendWrapped") then return end
            local orig = rawget(tbl, "setBlendFunc")
            local idx = rawget(tbl, "__index")
            if type(orig) ~= "function" and type(idx) == "table" then
                orig = rawget(idx, "setBlendFunc")
            end
            if type(orig) ~= "function" then return end
            rawset(tbl, "__inuBlendWrapped", true)
            local wrapped = function(self, a, b)
                if type(a) == "table" then
                    local bf = {
                        src = mapBlendFactor(a.src, 1),
                        dst = mapBlendFactor(a.dst, 5),
                    }
                    pcall(orig, self, bf)
                    return
                end
                local bf = {
                    src = mapBlendFactor(a, 4),
                    dst = mapBlendFactor(b, 1),
                }
                pcall(orig, self, bf)
            end
            rawset(tbl, "setBlendFunc", wrapped)
            if type(idx) == "table" and not rawget(idx, "__inuBlendWrapped") then
                rawset(idx, "__inuBlendWrapped", true)
                rawset(idx, "setBlendFunc", wrapped)
            end
        end
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local blendTargets = {
            [1] = _G.cc and _G.cc.Sprite,
            [2] = _G.ax and _G.ax.Sprite,
            [3] = _G.cc and _G.cc.LayerColor,
            [4] = _G.ax and _G.ax.LayerColor,
            [5] = _G.cc and _G.cc.ParticleSystemQuad,
            [6] = _G.ax and _G.ax.ParticleSystemQuad,
            [7] = reg and reg["ax.Sprite"],
            [8] = reg and reg["cc.Sprite"],
            [9] = reg and reg["ax.LayerColor"],
            [10] = reg and reg["cc.LayerColor"],
            [11] = reg and reg["ax.ParticleSystemQuad"],
            [12] = reg and reg["cc.ParticleSystemQuad"],
        }
        for i = 1, 12 do
            wrapBlendTable(blendTargets[i])
        end
    end

    -- 2c. Node/Widget: legacy Lua calls node:setContentSize(w, h) with 2 numbers
    --     instead of cc.size(w, h) (e.g. HeroUpdateScene:createWarfare Kết Giới,
    --     WrestleRaceScene, NewArtifactLayer, PetMainScene, GodDomain, etc.).
    --     Axmol 2.x tolua++ expects a cc.size table and throws on 2 numeric args.
    do
        local function wrapContentSizeTable(tbl)
            if type(tbl) ~= "table" or rawget(tbl, "__inuContentSizeWrapped") then return end
            local orig = rawget(tbl, "setContentSize")
            local idx = rawget(tbl, "__index")
            if type(orig) ~= "function" and type(idx) == "table" then
                orig = rawget(idx, "setContentSize")
            end
            if type(orig) ~= "function" then return end
            rawset(tbl, "__inuContentSizeWrapped", true)
            local wrapped = function(self, a, b)
                if type(a) == "number" and type(b) == "number" then
                    return orig(self, { width = a, height = b })
                end
                if a == nil then return end
                return orig(self, a)
            end
            rawset(tbl, "setContentSize", wrapped)
            if type(idx) == "table" and not rawget(idx, "__inuContentSizeWrapped") then
                rawset(idx, "__inuContentSizeWrapped", true)
                rawset(idx, "setContentSize", wrapped)
            end
        end
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local csTargets = {
            [1] = _G.cc and _G.cc.Node,
            [2] = _G.ax and _G.ax.Node,
            [3] = _G.cc and _G.cc.Layer,
            [4] = _G.ax and _G.ax.Layer,
            [5] = _G.cc and _G.cc.LayerColor,
            [6] = _G.ax and _G.ax.LayerColor,
            [7] = _G.cc and _G.cc.Sprite,
            [8] = _G.ax and _G.ax.Sprite,
            [9] = _G.ccui and _G.ccui.Widget,
            [10] = _G.axui and _G.axui.Widget,
            [11] = _G.ccui and _G.ccui.Layout,
            [12] = _G.axui and _G.axui.Layout,
            [13] = _G.ccui and _G.ccui.ListView,
            [14] = _G.axui and _G.axui.ListView,
            [15] = _G.ccui and _G.ccui.ScrollView,
            [16] = _G.axui and _G.axui.ScrollView,
            [17] = _G.ccui and _G.ccui.Scale9Sprite,
            [18] = _G.axui and _G.axui.Scale9Sprite,
            [19] = _G.ccui and _G.ccui.ImageView,
            [20] = _G.axui and _G.axui.ImageView,
            [21] = _G.ccui and _G.ccui.Button,
            [22] = _G.axui and _G.axui.Button,
            [23] = reg and reg["ax.Node"],
            [24] = reg and reg["cc.Node"],
            [25] = reg and reg["ax.Layer"],
            [26] = reg and reg["cc.Layer"],
            [27] = reg and reg["ax.LayerColor"],
            [28] = reg and reg["cc.LayerColor"],
            [29] = reg and reg["ax.Sprite"],
            [30] = reg and reg["cc.Sprite"],
            [31] = reg and reg["axui.Widget"],
            [32] = reg and reg["ccui.Widget"],
            [33] = reg and reg["axui.Layout"],
            [34] = reg and reg["ccui.Layout"],
            [35] = reg and reg["axui.ListView"],
            [36] = reg and reg["ccui.ListView"],
            [37] = reg and reg["axui.ScrollView"],
            [38] = reg and reg["ccui.ScrollView"],
            [39] = reg and reg["axui.Scale9Sprite"],
            [40] = reg and reg["ccui.Scale9Sprite"],
            [41] = reg and reg["axui.ImageView"],
            [42] = reg and reg["ccui.ImageView"],
            [43] = reg and reg["axui.Button"],
            [44] = reg and reg["ccui.Button"],
        }
        for i = 1, 44 do
            wrapContentSizeTable(csTargets[i])
        end
    end

    -- 3. Layer: legacy Cocos2d-x touch & keypad handlers removed in Axmol 2.x
    patchClassAndMt(_G.cc and _G.cc.Layer, _G.ax and _G.ax.Layer, { "ax.Layer", "cc.Layer", "ax.LayerColor" }, {
        setKeypadEnabled = function(self, enabled)
            if type(self.setKeyboardEnabled) == "function" then return self:setKeyboardEnabled(enabled and true or false) end
        end,
        isKeypadEnabled = function(self)
            if type(self.isKeyboardEnabled) == "function" then return self:isKeyboardEnabled() end
            return false
        end,
        setTouchEnabled = function(self, enabled)
            local peer = tolua.getpeer(self)
            if not peer then peer = {}; tolua.setpeer(self, peer) end
            peer.__inuTouchEnabled = (enabled ~= false and enabled ~= nil)
            if peer.__inuTouchListener and type(peer.__inuTouchListener.setEnabled) == "function" then
                pcall(peer.__inuTouchListener.setEnabled, peer.__inuTouchListener, peer.__inuTouchEnabled)
            end
        end,
        isTouchEnabled = function(self)
            local peer = tolua.getpeer(self)
            return peer and peer.__inuTouchEnabled == true or false
        end,
        setTouchMode = function() end,
        getTouchMode = function() return 0 end,
        setSwallowsTouches = function(self, sw)
            local peer = tolua.getpeer(self)
            if not peer then peer = {}; tolua.setpeer(self, peer) end
            peer.__inuSwallow = (sw == true)
            if peer.__inuTouchListener and type(peer.__inuTouchListener.setSwallowTouches) == "function" then
                pcall(peer.__inuTouchListener.setSwallowTouches, peer.__inuTouchListener, peer.__inuSwallow)
            end
        end,
        registerScriptTouchHandler = function(self, handlerFn, isMultiTouches, priority, swallowsTouches)
            if type(handlerFn) ~= "function" then return end
            local peer = tolua.getpeer(self)
            if not peer then peer = {}; tolua.setpeer(self, peer) end
            if peer.__inuTouchListener and type(self.getEventDispatcher) == "function" then
                pcall(function() self:getEventDispatcher():removeEventListener(peer.__inuTouchListener) end)
                peer.__inuTouchListener = nil
            end
            if _G.cc.EventListenerTouchOneByOne and type(_G.cc.EventListenerTouchOneByOne.create) == "function" then
                local listener = _G.cc.EventListenerTouchOneByOne:create()
                listener:setSwallowTouches(swallowsTouches == true)
                local H = _G.cc.Handler or { EVENT_TOUCH_BEGAN = 40, EVENT_TOUCH_MOVED = 41, EVENT_TOUCH_ENDED = 42, EVENT_TOUCH_CANCELLED = 43 }
                listener:registerScriptHandler(function(touch)
                    if peer.__inuTouchEnabled == false then return false end
                    local pt = touch:getLocation()
                    local res = handlerFn("began", pt.x, pt.y)
                    return res ~= false and res ~= nil
                end, H.EVENT_TOUCH_BEGAN or 40)
                listener:registerScriptHandler(function(touch)
                    local pt = touch:getLocation()
                    handlerFn("moved", pt.x, pt.y)
                end, H.EVENT_TOUCH_MOVED or 41)
                listener:registerScriptHandler(function(touch)
                    local pt = touch:getLocation()
                    handlerFn("ended", pt.x, pt.y)
                end, H.EVENT_TOUCH_ENDED or 42)
                listener:registerScriptHandler(function(touch)
                    local pt = touch:getLocation()
                    handlerFn("cancelled", pt.x, pt.y)
                end, H.EVENT_TOUCH_CANCELLED or 43)
                self:getEventDispatcher():addEventListenerWithSceneGraphPriority(listener, self)
                peer.__inuTouchListener = listener
                peer.__inuTouchEnabled = true
            end
        end,
        unregisterScriptTouchHandler = function(self)
            local peer = tolua.getpeer(self)
            if peer and peer.__inuTouchListener and type(self.getEventDispatcher) == "function" then
                pcall(function() self:getEventDispatcher():removeEventListener(peer.__inuTouchListener) end)
                peer.__inuTouchListener = nil
            end
        end,
    })

    -- 4. Button / Scale9Sprite / CheckBox / PageView Cocos2d-x 3.x -> Axmol 2.x bridges on metatables
    patchClassAndMt(_G.ccui and _G.ccui.Button, _G.axui and _G.axui.Button, { "axui.Button", "ccui.Button" }, {
        getProtectedChildByTag = function(self, tag)
            if tag == 1 and type(self.getRendererNormal) == "function" then return self:getRendererNormal() end
            if tag == 2 and type(self.getRendererClicked) == "function" then return self:getRendererClicked() end
            if tag == 3 and type(self.getRendererDisabled) == "function" then return self:getRendererDisabled() end
            return nil
        end,
    })
    patchClassAndMt(_G.ccui and _G.ccui.Scale9Sprite, _G.axui and _G.axui.Scale9Sprite, { "axui.Scale9Sprite", "ccui.Scale9Sprite" }, {
        getSprite = function(self) return self end,
    })
    patchClassAndMt(_G.ccui and _G.ccui.CheckBox, _G.axui and _G.axui.CheckBox, { "axui.CheckBox", "ccui.CheckBox" }, {
        setSelectedState = function(self, state)
            if type(self.setSelected) == "function" then return self:setSelected(state and true or false) end
        end,
        getSelectedState = function(self)
            if type(self.isSelected) == "function" then return self:isSelected() end
            return false
        end,
        addEventListenerCheckBox = function(self, target, selector)
            if type(self.addEventListener) == "function" and type(selector) == "function" then
                return self:addEventListener(function(sender, eventType)
                    if target ~= nil then return selector(target, sender, eventType) end
                    return selector(sender, eventType)
                end)
            end
        end,
    })
    patchClassAndMt(_G.ccui and _G.ccui.ScrollView, _G.axui and _G.axui.ScrollView, { "axui.ScrollView", "ccui.ScrollView" }, {
        setChildrenActionType = function(self, actionType) return self end,
        setCustomScrollThreshold = function(self, threshold) return self end,
        getCustomScrollThreshold = function(self) return 0 end,
        setUsingCustomScrollThreshold = function(self, flag) return self end,
        isUsingCustomScrollThreshold = function(self) return false end,
    })
    patchClassAndMt(_G.ccui and _G.ccui.ListView, _G.axui and _G.axui.ListView, { "axui.ListView", "ccui.ListView" }, {
        setChildrenActionType = function(self, actionType) return self end,
        setCustomScrollThreshold = function(self, threshold) return self end,
        getCustomScrollThreshold = function(self) return 0 end,
        setUsingCustomScrollThreshold = function(self, flag) return self end,
        isUsingCustomScrollThreshold = function(self) return false end,
    })
    -- Globally disable Axmol 2.x default ScrollBar indicator across all ScrollView / ListView / PageView
    do
        local sbTargets = {
            [1] = _G.ccui and _G.ccui.ScrollView,
            [2] = _G.axui and _G.axui.ScrollView,
            [3] = _G.ccui and _G.ccui.ListView,
            [4] = _G.axui and _G.axui.ListView,
            [5] = _G.ccui and _G.ccui.PageView,
            [6] = _G.axui and _G.axui.PageView,
            [7] = reg and reg["axui.ScrollView"],
            [8] = reg and reg["ccui.ScrollView"],
            [9] = reg and reg["axui.ListView"],
            [10] = reg and reg["ccui.ListView"],
            [11] = reg and reg["axui.PageView"],
            [12] = reg and reg["ccui.PageView"],
        }
        local rawSetBar = nil
        for i = 1, 12 do
            local tbl = sbTargets[i]
            if type(tbl) == "table" and not rawget(tbl, "__inuScrollBarHidden") then
                local origSet = rawget(tbl, "setScrollBarEnabled")
                if type(origSet) == "function" then
                    if not rawSetBar then rawSetBar = origSet end
                    rawset(tbl, "setScrollBarEnabled", function(self, _enabled)
                        return origSet(self, false)
                    end)
                end
                local origCreate = rawget(tbl, "create")
                if type(origCreate) == "function" then
                    rawset(tbl, "create", function(self, ...)
                        local inst = origCreate(self, ...)
                        if inst then
                            local fn = rawSetBar or inst.setScrollBarEnabled
                            if type(fn) == "function" then
                                pcall(fn, inst, false)
                            end
                            if type(inst.setScrollBarOpacity) == "function" then
                                pcall(inst.setScrollBarOpacity, inst, 0)
                            end
                        end
                        return inst
                    end)
                end
                rawset(tbl, "__inuScrollBarHidden", true)
            end
        end
    end
    patchClassAndMt(_G.ccui and _G.ccui.PageView, _G.axui and _G.axui.PageView, { "axui.PageView", "ccui.PageView" }, {
        setChildrenActionType = function(self, actionType) return self end,
        setCustomScrollThreshold = function(self, threshold) return self end,
        getCustomScrollThreshold = function(self) return 0 end,
        setUsingCustomScrollThreshold = function(self, flag) return self end,
        isUsingCustomScrollThreshold = function(self) return false end,
        getCurPageIndex = function(self)
            if type(self.getCurrentPageIndex) == "function" then return self:getCurrentPageIndex() end
            return 0
        end,
        getPage = function(self, index)
            if type(self.getItem) == "function" then return self:getItem(math.floor(tonumber(index) or 0)) end
            return nil
        end,
        getPages = function(self)
            if type(self.getItems) == "function" then return self:getItems() end
            return {}
        end,
        addPage = function(self, page)
            if type(self.pushBackCustomItem) == "function" then return self:pushBackCustomItem(page) end
        end,
        removePage = function(self, page)
            if type(self.getIndex) == "function" and type(self.removeItem) == "function" then
                local idx = self:getIndex(page)
                if idx and idx >= 0 then return self:removeItem(idx) end
            end
        end,
        removePageAtIndex = function(self, index)
            if type(self.removeItem) == "function" then return self:removeItem(math.floor(tonumber(index) or 0)) end
        end,
        removeAllPages = function(self)
            if type(self.removeAllItems) == "function" then return self:removeAllItems() end
        end,
    })

    -- 4b. Wrap PageView:scrollToPage(index, animate) so Cocos2d-x 3.x 2-arg calls work on Axmol 2.x (1-arg)
    do
        local pvTargets = {}
        local pvSeen = {}
        local function addPvTarget(t)
            if type(t) == "table" and not pvSeen[t] then
                pvSeen[t] = true
                pvTargets[#pvTargets + 1] = t
            end
        end
        addPvTarget(_G.ccui and _G.ccui.PageView)
        addPvTarget(_G.axui and _G.axui.PageView)
        if type(reg) == "table" then
            addPvTarget(reg["axui.PageView"])
            addPvTarget(reg["ccui.PageView"])
        end
        for _, tbl in ipairs(pvTargets) do
            local orig = rawget(tbl, "scrollToPage")
            local idxTbl = rawget(tbl, "__index")
            if type(orig) ~= "function" and type(idxTbl) == "table" then
                orig = rawget(idxTbl, "scrollToPage")
            end
            if type(orig) == "function" then
                local wrapped = function(self, pageIdx, animate)
                    local idx = math.floor(tonumber(pageIdx) or 0)
                    if idx < 0 then idx = 0 end
                    if animate == false and type(self.setCurrentPageIndex) == "function" then
                        if type(self.forceDoLayout) == "function" then
                            pcall(self.forceDoLayout, self)
                        end
                        return self:setCurrentPageIndex(idx)
                    end
                    return orig(self, idx)
                end
                rawset(tbl, "scrollToPage", wrapped)
                if type(idxTbl) == "table" then
                    rawset(idxTbl, "scrollToPage", wrapped)
                end
            end
        end
    end

    -- 4c. Guard cc.RepeatForever:create(action) against 0-duration actions (Axmol 2.x fmodf(diff, 0.0f) == NaN freeze)
    do
        local rfTargets = {}
        local rfSeen = {}
        local function addRfTarget(t)
            if type(t) == "table" and not rfSeen[t] then
                rfSeen[t] = true
                rfTargets[#rfTargets + 1] = t
            end
        end
        addRfTarget(_G.cc and _G.cc.RepeatForever)
        addRfTarget(_G.ax and _G.ax.RepeatForever)
        addRfTarget(_G.CCRepeatForever)
        if type(reg) == "table" then
            addRfTarget(reg["ax.RepeatForever"])
            addRfTarget(reg["cc.RepeatForever"])
        end
        for _, tbl in ipairs(rfTargets) do
            local idxTbl = rawget(tbl, "__index")
            local origCreate = rawget(tbl, "create")
            if type(origCreate) ~= "function" and type(idxTbl) == "table" then
                origCreate = rawget(idxTbl, "create")
            end
            if type(origCreate) == "function" and not rawget(tbl, "__inuZeroDurGuarded") then
                rawset(tbl, "__inuZeroDurGuarded", true)
                local wrappedCreate = function(cls, inner)
                    if inner ~= nil and type(inner.getDuration) == "function" then
                        local okDur, dur = pcall(inner.getDuration, inner)
                        if okDur and type(dur) == "number" and dur <= 0 then
                            local DT = (_G.cc and _G.cc.DelayTime) or (_G.ax and _G.ax.DelayTime)
                            local SEQ = (_G.cc and _G.cc.Sequence) or (_G.ax and _G.ax.Sequence)
                            if DT and SEQ and type(DT.create) == "function" and type(SEQ.create) == "function" then
                                local okSeq, safeInner = pcall(SEQ.create, SEQ, DT:create(1 / 60), inner)
                                if okSeq and safeInner ~= nil then
                                    inner = safeInner
                                end
                            end
                        end
                    end
                    return origCreate(cls, inner)
                end
                rawset(tbl, "create", wrappedCreate)
                if type(idxTbl) == "table" then
                    rawset(idxTbl, "create", wrappedCreate)
                end
            end
        end
    end

    -- 5 & 5b. Spine 2.1 external binary `.event` parser + timed event dispatcher +
    --         non-looping End lifecycle + event/complete payload adapters.
    --         ComBattle (`BattleFigureNode.lua:45-52`, `BattleDefine.lua:959-964`) calls
    --         `clearEvent()` + `loadEvent(path)` on every hero and skill VFX to drive
    --         `daji*`, `effect`, `audio`, `shake`, `herosound`, `attack*`, and `end` cues,
    --         and relies on `endListener` to remove completed non-looping VFX (`endRelease`).
    do
        local spTargets = {}
        local spSeen = {}
        local function addSpTarget(t)
            if type(t) == "table" and not spSeen[t] then
                spSeen[t] = true
                spTargets[#spTargets + 1] = t
            end
        end
        addSpTarget(_G.sp and _G.sp.SkeletonAnimation)
        if type(reg) == "table" then
            addSpTarget(reg["sp.SkeletonAnimation"])
        end

        local function runSafeSpineCb(fn, ...)
            if type(fn) ~= "function" then return end
            local tb = type(_G.__G__TRACKBACK__) == "function" and _G.__G__TRACKBACK__ or (debug and debug.traceback)
            if type(tb) == "function" then
                local args = { ... }
                local n = select("#", ...)
                local okS, errS = xpcall(function() return fn(table.unpack(args, 1, n)) end, tb)
                if not okS then
                    safeLog("[Spine21Cb] error: " .. tostring(errS))
                end
            else
                fn(...)
            end
        end

        local function normalizeSpineEvent(p)
            if type(p) == "table" then
                local ev = p.event or p.eventData
                if type(ev) ~= "table" then
                    ev = {
                        name = tostring(p.name or ""),
                        intValue = tonumber(p.intValue) or 0,
                        floatValue = tonumber(p.floatValue) or 0,
                        stringValue = tostring(p.stringValue or ""),
                    }
                else
                    if ev.name == nil then ev.name = "" end
                    if ev.stringValue == nil then ev.stringValue = "" end
                    if ev.intValue == nil then ev.intValue = 0 end
                    if ev.floatValue == nil then ev.floatValue = 0 end
                end
                p.event = ev
                p.eventData = ev
                if p.animationName == nil then p.animationName = p.animation end
                if p.name == nil then p.name = ev.name end
                if p.stringValue == nil then p.stringValue = ev.stringValue end
                if p.intValue == nil then p.intValue = ev.intValue end
                if p.floatValue == nil then p.floatValue = ev.floatValue end
            end
            return p
        end

        -- Pure-Lua big-endian binary `.event` parser (100% parity with Web LuaHostExtensions.js:1256-1408)
        local eventFileCache = {}

        local function readU16BE(s, pos)
            local b1, b2 = string.byte(s, pos, pos + 1)
            if not b2 then return 0 end
            return b1 * 256 + b2
        end

        local function readU32BE(s, pos)
            local b1, b2, b3, b4 = string.byte(s, pos, pos + 3)
            if not b4 then return 0 end
            return ((b1 * 256 + b2) * 256 + b3) * 256 + b4
        end

        local function readI32BE(s, pos)
            local u = readU32BE(s, pos)
            if u >= 2147483648 then u = u - 4294967296 end
            return u
        end

        local function readF32BE(s, pos)
            local b1, b2, b3, b4 = string.byte(s, pos, pos + 3)
            if not b4 then return 0 end
            local sign = (b1 >= 128) and -1 or 1
            local exp = (b1 % 128) * 2 + math.floor(b2 / 128)
            local mant = ((b2 % 128) * 65536) + (b3 * 256) + b4
            if exp == 0 then
                if mant == 0 then return 0 end
                return sign * mant * (2 ^ -149)
            elseif exp == 255 then
                return 0
            end
            return sign * (mant + 8388608) * (2 ^ (exp - 150))
        end

        local function parseSpineEventBinary(data)
            if type(data) ~= "string" or #data < 12 then return nil end
            local lenData = #data
            local strTableOffset = readU32BE(data, 1)
            if strTableOffset < 8 or strTableOffset + 4 > lenData then return nil end

            local sp = strTableOffset + 1
            local strCount = readU32BE(data, sp)
            sp = sp + 4
            local strings = {}
            for i = 0, strCount - 1 do
                if sp + 1 > lenData then return nil end
                local slen = readU16BE(data, sp)
                sp = sp + 2
                if sp + slen - 1 > lenData then return nil end
                strings[i] = slen > 0 and string.sub(data, sp, sp + slen - 1) or ""
                sp = sp + slen + 1
            end

            local pos = 5
            local eventDefCount = readU32BE(data, pos)
            pos = pos + 4
            local eventDefs = {}
            for i = 0, eventDefCount - 1 do
                if pos + 1 > strTableOffset then return nil end
                local idx = readU16BE(data, pos)
                pos = pos + 2
                eventDefs[i] = strings[idx] or ""
            end

            if pos + 3 > strTableOffset then return nil end
            local animCount = readU32BE(data, pos)
            pos = pos + 4
            local animMap = {}
            for _ = 1, animCount do
                if pos + 5 > strTableOffset then return nil end
                local animIdx = readU16BE(data, pos)
                pos = pos + 2
                local evCount = readU32BE(data, pos)
                pos = pos + 4
                local animName = strings[animIdx] or ""
                local list = {}
                for _ = 1, evCount do
                    if pos + 17 > strTableOffset then return nil end
                    local evDefIdx = readU32BE(data, pos); pos = pos + 4
                    local normTime = readF32BE(data, pos); pos = pos + 4
                    local intVal   = readI32BE(data, pos); pos = pos + 4
                    local floatVal = readF32BE(data, pos); pos = pos + 4
                    local strIdx   = readU16BE(data, pos); pos = pos + 2
                    if normTime ~= normTime then normTime = 0 end
                    if normTime < 0 then normTime = 0 elseif normTime > 1 then normTime = 1 end
                    if floatVal ~= floatVal then floatVal = 0 end
                    list[#list + 1] = {
                        normalizedTime = normTime,
                        name = eventDefs[evDefIdx] or "",
                        intValue = intVal,
                        floatValue = floatVal,
                        stringValue = strings[strIdx] or "",
                    }
                end
                if #list > 1 then
                    table.sort(list, function(a, b) return a.normalizedTime < b.normalizedTime end)
                end
                -- Normalize fractional `daji<weight>` sums to 1.0 (matches Web LuaHostExtensions.js:1389-1406)
                if animName ~= "a" and animName ~= "b" then
                    local dajiEvs = {}
                    local isIndexedDaji = false
                    for k = 1, #list do
                        local sv = list[k].stringValue
                        if type(sv) == "string" and string.sub(sv, 1, 4) == "daji" then
                            dajiEvs[#dajiEvs + 1] = list[k]
                            if string.match(sv, "^daji[1-9]%d*$") then
                                isIndexedDaji = true
                            end
                        end
                    end
                    if #dajiEvs > 0 and not isIndexedDaji then
                        local sum = 0
                        for k = 1, #dajiEvs do
                            local sv = dajiEvs[k].stringValue
                            local v = (sv == "daji") and 1 or tonumber(string.sub(sv, 5))
                            if v and v == v then sum = sum + v end
                        end
                        if sum > 0 and math.abs(sum - 1) > 1e-4 then
                            for k = 1, #dajiEvs do
                                local sv = dajiEvs[k].stringValue
                                local v = (sv == "daji") and 1 or tonumber(string.sub(sv, 5))
                                local norm = (v and v == v) and (v / sum) or (1 / #dajiEvs)
                                if math.abs(norm - 1) < 1e-6 then
                                    dajiEvs[k].stringValue = "daji"
                                else
                                    dajiEvs[k].stringValue = "daji" .. string.format("%.6f", norm):gsub("0+$", ""):gsub("%.$", "")
                                end
                            end
                        end
                    end
                end
                if animName ~= "" then
                    animMap[animName] = list
                end
            end
            return animMap
        end

        local preparsedEventMap = nil
        local preparsedEventMapLoaded = false

        local function getPreparsedEventMap()
            if preparsedEventMapLoaded then return preparsedEventMap end
            preparsedEventMapLoaded = true
            local fu = _G.cc and _G.cc.FileUtils and _G.cc.FileUtils:getInstance()
            local okCj, cj = pcall(require, "cjson")
            local dec = (okCj and type(cj) == "table" and type(cj.decode) == "function") and cj.decode
                or (type(_G.cjson) == "table" and type(_G.cjson.decode) == "function" and _G.cjson.decode)
            if not fu or type(fu.getStringFromFile) ~= "function" or type(dec) ~= "function" then
                return nil
            end
            local cands = {}
            if type(fu.getWritablePath) == "function" then
                local okW, wp = pcall(fu.getWritablePath, fu)
                if okW and type(wp) == "string" and #wp > 0 then
                    local base = wp:gsub("\\", "/"):gsub("/+$", "")
                    cands[#cands + 1] = base .. "/ota_overlay/src_override/spine_events_map.json"
                end
            end
            cands[#cands + 1] = "src_override/spine_events_map.json"
            cands[#cands + 1] = "assets/src_override/spine_events_map.json"
            for _, p in ipairs(cands) do
                local okR, raw = pcall(fu.getStringFromFile, fu, p)
                if okR and type(raw) == "string" and #raw > 10 then
                    local okD, decoded = pcall(dec, raw)
                    if okD and type(decoded) == "table" then
                        preparsedEventMap = decoded
                        safeLog("[Spine21Events] Loaded pre-parsed spine_events_map.json from " .. p)
                        return preparsedEventMap
                    end
                end
            end
            return nil
        end

        local function readSpineEventFile(rawPath)
            if type(rawPath) ~= "string" or #rawPath == 0 then return nil end
            local cached = eventFileCache[rawPath]
            if cached ~= nil then
                return cached ~= false and cached or nil
            end
            -- Primary O(1) lookup via pre-parsed spine_events_map.json (immune to Android APK NUL-byte truncation)
            local baseName = rawPath:gsub("\\", "/"):match("([^/]+)$") or rawPath
            baseName = baseName:lower():gsub("%.event$", "")
            local preMap = getPreparsedEventMap()
            local preEntry = preMap and preMap[baseName]
            if type(preEntry) == "table" then
                local animMap = {}
                for animName, arr in pairs(preEntry) do
                    if type(arr) == "table" then
                        local list = {}
                        for i = 1, #arr do
                            local item = arr[i]
                            if type(item) == "table" then
                                list[#list + 1] = {
                                    normalizedTime = tonumber(item[1]) or 0,
                                    name = tostring(item[2] or ""),
                                    stringValue = tostring(item[3] or ""),
                                    intValue = tonumber(item[4]) or 0,
                                    floatValue = tonumber(item[5]) or 0,
                                }
                            end
                        end
                        animMap[animName] = list
                    end
                end
                eventFileCache[rawPath] = animMap
                return animMap
            end

            local fu = _G.cc and _G.cc.FileUtils and _G.cc.FileUtils:getInstance()
            local data = nil
            local candidates = { rawPath }
            if not rawPath:lower():match("%.event$") then
                candidates[#candidates + 1] = rawPath .. ".event"
            end
            for _, cand in ipairs(candidates) do
                if fu and type(fu.getStringFromFile) == "function" then
                    local okR, s = pcall(fu.getStringFromFile, fu, cand)
                    if okR and type(s) == "string" and #s >= 12 then
                        data = s
                        break
                    end
                    if type(fu.fullPathForFilename) == "function" then
                        local okF, fp = pcall(fu.fullPathForFilename, fu, cand)
                        if okF and type(fp) == "string" and #fp > 0 and fp ~= cand then
                            local okR2, s2 = pcall(fu.getStringFromFile, fu, fp)
                            if okR2 and type(s2) == "string" and #s2 >= 12 then
                                data = s2
                                break
                            end
                        end
                    end
                end
                local fh = io and io.open and io.open(cand, "rb")
                if fh then
                    local s3 = fh:read("*a")
                    fh:close()
                    if type(s3) == "string" and #s3 >= 12 then
                        data = s3
                        break
                    end
                end
            end
            local parsed = data and parseSpineEventBinary(data) or nil
            eventFileCache[rawPath] = parsed or false
            return parsed
        end

        local function getSpinePeer(self)
            local peer = tolua.getpeer(self)
            if not peer then
                peer = {}
                tolua.setpeer(self, peer)
            end
            return peer
        end

        local activeExtSpines = {}
        local extSchedulerId = nil

        local function buildTimedEvents(peer, animName, duration)
            local evMap = peer.__inuEventMap
            if type(evMap) ~= "table" then return nil end
            local rawList = evMap[animName]
            if type(rawList) ~= "table" or #rawList == 0 then return nil end
            local out = {}
            local dur = math.max(0.01, tonumber(duration) or 0.45)
            for i = 1, #rawList do
                local ev = rawList[i]
                out[i] = {
                    time = math.min(dur, math.max(0, (ev.normalizedTime or 0) * dur)),
                    name = ev.name or "",
                    intValue = ev.intValue or 0,
                    floatValue = ev.floatValue or 0,
                    stringValue = ev.stringValue or "",
                }
            end
            return out
        end

        local function dispatchExtEvent(self, peer, trk, ev)
            local evData = {
                name = ev.name,
                intValue = ev.intValue,
                floatValue = ev.floatValue,
                stringValue = ev.stringValue,
            }
            local payload = {
                type = "event",
                trackIndex = trk.trackIndex,
                animation = trk.animationName,
                animationName = trk.animationName,
                name = ev.name,
                intValue = ev.intValue,
                floatValue = ev.floatValue,
                stringValue = ev.stringValue,
                event = evData,
                eventData = evData,
            }
            local tFns = peer.__inuTrackEventFns
            local tFn = tFns and trk.entryId and tFns[trk.entryId]
            if type(tFn) == "function" then
                runSafeSpineCb(tFn, payload)
            end
            local nFn = peer.__inuNodeEventFn
            if type(nFn) == "function" then
                runSafeSpineCb(nFn, payload)
            end
        end

        local function flushTrackEventsUpTo(self, peer, trk, upToTime)
            local evs = trk and trk.events
            if not evs then return end
            while trk.nextIdx <= #evs and evs[trk.nextIdx].time <= upToTime do
                local ev = evs[trk.nextIdx]
                trk.nextIdx = trk.nextIdx + 1
                dispatchExtEvent(self, peer, trk, ev)
                local tracks = peer.__inuExtTracks
                local slot = tracks and tracks[trk.trackIndex]
                if not slot or slot.current ~= trk then
                    return
                end
            end
        end

        local function dispatchTrackEnd(self, peer, trk)
            if trk.endFired then return end
            trk.endFired = true
            local tEndFns = peer.__inuTrackEndFns
            local tFn = tEndFns and trk.entryId and tEndFns[trk.entryId]
            if type(tFn) == "function" then
                runSafeSpineCb(tFn, trk.trackIndex, 0)
            end
            local nFn = peer.__inuNodeEndFn
            if type(nFn) == "function" then
                runSafeSpineCb(nFn, trk.trackIndex, 0)
            end
        end

        local function dispatchTrackComplete(self, peer, trk)
            if trk.completeFired then return end
            trk.completeFired = true
            flushTrackEventsUpTo(self, peer, trk, trk.duration)
            local tCompFns = peer.__inuTrackCompleteFns
            local tFn = tCompFns and trk.entryId and tCompFns[trk.entryId]
            if type(tFn) == "function" then
                runSafeSpineCb(tFn, trk.trackIndex, 1)
            end
            local nFn = peer.__inuNodeCompleteFn
            if type(nFn) == "function" then
                runSafeSpineCb(nFn, trk.trackIndex, 1)
            end
        end

        local function tickExternalSpineEvents(dt)
            if not next(activeExtSpines) then return end
            local safeDt = math.min(math.max(0, tonumber(dt) or 0), 0.1)
            local snapshot = {}
            for node in pairs(activeExtSpines) do
                snapshot[#snapshot + 1] = node
            end
            for i = 1, #snapshot do
                local node = snapshot[i]
                if tolua.isnull(node) then
                    activeExtSpines[node] = nil
                else
                    local peer = tolua.getpeer(node)
                    local tracks = peer and peer.__inuExtTracks
                    if not tracks or not next(tracks) then
                        activeExtSpines[node] = nil
                    elseif not peer.__inuPaused then
                        local ts = tonumber(peer.__inuTimeScale)
                        if ts == nil and type(node.getTimeScale) == "function" then
                            local okTs, v = pcall(node.getTimeScale, node)
                            ts = okTs and tonumber(v) or 1.0
                        end
                        local scaledDt = safeDt * (ts or 1.0)
                        local tKeys = {}
                        for k in pairs(tracks) do tKeys[#tKeys + 1] = k end
                        for ki = 1, #tKeys do
                            local tIdx = tKeys[ki]
                            local slot = tracks[tIdx]
                            local trk = slot and slot.current
                            if trk then
                                if trk.pendingEnd then
                                    tracks[tIdx] = nil
                                    dispatchTrackEnd(node, peer, trk)
                                else
                                    local remDt = scaledDt
                                    if trk.delay > 0 then
                                        if remDt < trk.delay then
                                            trk.delay = trk.delay - remDt
                                            remDt = 0
                                        else
                                            remDt = remDt - trk.delay
                                            trk.delay = 0
                                        end
                                    end
                                    if remDt > 0 then
                                        trk.elapsed = trk.elapsed + remDt
                                        flushTrackEventsUpTo(node, peer, trk, math.min(trk.elapsed, trk.duration))
                                        if tracks[tIdx] == slot and slot.current == trk and trk.elapsed >= trk.duration then
                                            if trk.loop and #slot.queue == 0 then
                                                if trk.duration > 0 then
                                                    trk.elapsed = trk.elapsed % trk.duration
                                                else
                                                    trk.elapsed = 0
                                                end
                                                trk.nextIdx = 1
                                            else
                                                flushTrackEventsUpTo(node, peer, trk, trk.duration)
                                                if tracks[tIdx] == slot and slot.current == trk then
                                                    local nextTrk = table.remove(slot.queue, 1)
                                                    if nextTrk then
                                                        slot.current = nextTrk
                                                        dispatchTrackEnd(node, peer, trk)
                                                    elseif not trk.loop then
                                                        -- Always ensure Complete fires before End so endRelease (removeFromParent)
                                                        -- on a lag spike or zero-duration clip can never swallow completeListener.
                                                        if trk.completeFired then
                                                            tracks[tIdx] = nil
                                                            dispatchTrackEnd(node, peer, trk)
                                                        elseif trk.elapsed >= trk.duration + 0.15 then
                                                            dispatchTrackComplete(node, peer, trk)
                                                            local slotAfter = tracks[tIdx]
                                                            if slotAfter == slot and slotAfter.current == trk and #slotAfter.queue == 0 then
                                                                trk.pendingEnd = true
                                                            end
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                        if not next(tracks) then
                            activeExtSpines[node] = nil
                        end
                    end
                end
            end
        end

        local function ensureExtScheduler()
            if extSchedulerId ~= nil then return end
            local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
            local sched = dir and dir:getScheduler()
            if sched and type(sched.scheduleScriptFunc) == "function" then
                extSchedulerId = sched:scheduleScriptFunc(tickExternalSpineEvents, 0, false)
            end
        end

        local function wrapSpineMethod(tbl, methodName, wrapperBuilder)
            local idxTbl = rawget(tbl, "__index")
            local orig = rawget(tbl, methodName)
            if type(orig) ~= "function" and type(idxTbl) == "table" then
                orig = rawget(idxTbl, methodName)
            end
            local guardKey = "__inuWrappedV2_" .. methodName
            if not rawget(tbl, guardKey) then
                rawset(tbl, guardKey, true)
                local wrapped = wrapperBuilder(orig)
                rawset(tbl, methodName, wrapped)
                if type(idxTbl) == "table" then
                    rawset(idxTbl, methodName, wrapped)
                end
            end
        end

        local function registerTrackForNode(self, peer, entry, trackIndex, animName, loop, delay, isAdd)
            if type(entry) ~= "table" then return end
            local tIdx = tonumber(trackIndex) or 0
            local dur = tonumber(entry.endTime)
            if not dur or dur <= 0 then dur = 0.45 end
            local evs = buildTimedEvents(peer, tostring(animName or ""), dur)
            local trk = {
                entryId = entry.entryId,
                trackIndex = tIdx,
                animationName = tostring(animName or ""),
                loop = not not loop,
                duration = dur,
                elapsed = 0,
                delay = math.max(0, tonumber(delay) or 0),
                events = evs,
                nextIdx = 1,
                endFired = false,
                completeFired = false,
                pendingEnd = false,
            }
            peer.__inuExtTracks = peer.__inuExtTracks or {}
            if isAdd and peer.__inuExtTracks[tIdx] then
                local q = peer.__inuExtTracks[tIdx].queue
                q[#q + 1] = trk
            else
                peer.__inuExtTracks[tIdx] = { current = trk, queue = {} }
            end
            -- Only schedule when this track actually has `.event` cues or is non-looping (needs End lifecycle)
            if (evs and #evs > 0) or (not trk.loop) or (isAdd and peer.__inuExtTracks[tIdx] and #peer.__inuExtTracks[tIdx].queue > 0) then
                ensureExtScheduler()
                activeExtSpines[self] = true
            end
        end

        for _, tbl in ipairs(spTargets) do
            wrapSpineMethod(tbl, "loadEvent", function(orig)
                return function(self, path)
                    if type(orig) == "function" then pcall(orig, self, path) end
                    local peer = getSpinePeer(self)
                    local cleanPath = (type(path) == "string" and #path > 0) and path or nil
                    peer.__inuEventPath = cleanPath
                    peer.__inuEventMap = cleanPath and readSpineEventFile(cleanPath) or nil
                    return peer.__inuEventMap ~= nil
                end
            end)
            wrapSpineMethod(tbl, "clearEvent", function(orig)
                return function(self)
                    if type(orig) == "function" then pcall(orig, self) end
                    local peer = getSpinePeer(self)
                    peer.__inuEventCleared = true
                    peer.__inuEventPath = nil
                    peer.__inuEventMap = nil
                end
            end)
            wrapSpineMethod(tbl, "eventLoaded", function()
                return function(self)
                    local peer = tolua.getpeer(self)
                    return (peer and peer.__inuEventPath ~= nil) or false
                end
            end)
            wrapSpineMethod(tbl, "setTimeScale", function(orig)
                return function(self, s)
                    local peer = getSpinePeer(self)
                    peer.__inuTimeScale = tonumber(s) or 1.0
                    if type(orig) == "function" then return orig(self, s) end
                end
            end)
            wrapSpineMethod(tbl, "setPause", function(orig)
                return function(self, paused)
                    local peer = getSpinePeer(self)
                    peer.__inuPaused = not not paused
                    if type(orig) == "function" then return orig(self, paused) end
                end
            end)
            wrapSpineMethod(tbl, "setAnimation", function(orig)
                return function(self, trackIndex, animName, loop)
                    local entry = type(orig) == "function" and orig(self, trackIndex, animName, loop) or nil
                    if entry ~= nil then
                        local peer = getSpinePeer(self)
                        registerTrackForNode(self, peer, entry, trackIndex, animName, loop, 0, false)
                    end
                    return entry
                end
            end)
            wrapSpineMethod(tbl, "addAnimation", function(orig)
                return function(self, trackIndex, animName, loop, delay)
                    local entry = type(orig) == "function" and orig(self, trackIndex, animName, loop, delay) or nil
                    if entry ~= nil then
                        local peer = getSpinePeer(self)
                        registerTrackForNode(self, peer, entry, trackIndex, animName, loop, delay, true)
                    end
                    return entry
                end
            end)
            wrapSpineMethod(tbl, "clearTrack", function(orig)
                return function(self, trackIndex)
                    local peer = tolua.getpeer(self)
                    if peer and peer.__inuExtTracks then
                        peer.__inuExtTracks[tonumber(trackIndex) or 0] = nil
                        if not next(peer.__inuExtTracks) then
                            activeExtSpines[self] = nil
                        end
                    end
                    if type(orig) == "function" then return orig(self, trackIndex) end
                end
            end)
            wrapSpineMethod(tbl, "clearTracks", function(orig)
                return function(self)
                    local peer = tolua.getpeer(self)
                    if peer then
                        peer.__inuExtTracks = nil
                        peer.__inuTrackEventFns = nil
                        peer.__inuTrackEndFns = nil
                        peer.__inuTrackCompleteFns = nil
                    end
                    activeExtSpines[self] = nil
                    if type(orig) == "function" then return orig(self) end
                end
            end)
            wrapSpineMethod(tbl, "setEventListener", function(orig)
                return function(self, fn)
                    local peer = getSpinePeer(self)
                    peer.__inuNodeEventFn = (type(fn) == "function") and fn or nil
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, fn) end
                    return orig(self, function(p)
                        if peer.__inuEventCleared then return end
                        runSafeSpineCb(fn, normalizeSpineEvent(p))
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setTrackEventListener", function(orig)
                return function(self, entry, fn)
                    local peer = getSpinePeer(self)
                    local entryId = (type(entry) == "table" and entry.entryId) or tonumber(entry)
                    if entryId then
                        peer.__inuTrackEventFns = peer.__inuTrackEventFns or {}
                        peer.__inuTrackEventFns[entryId] = (type(fn) == "function") and fn or nil
                    end
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, entry, fn) end
                    return orig(self, entry, function(p)
                        if peer.__inuEventCleared then return end
                        runSafeSpineCb(fn, normalizeSpineEvent(p))
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setStartListener", function(orig)
                return function(self, fn)
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, fn) end
                    return orig(self, function(p, maybeLoop)
                        if type(p) == "table" then
                            runSafeSpineCb(fn, tonumber(p.trackIndex) or 0, tonumber(p.loopCount) or 0)
                        else
                            runSafeSpineCb(fn, p, maybeLoop)
                        end
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setTrackStartListener", function(orig)
                return function(self, entry, fn)
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, entry, fn) end
                    return orig(self, entry, function(p, maybeLoop)
                        if type(p) == "table" then
                            runSafeSpineCb(fn, tonumber(p.trackIndex) or 0, tonumber(p.loopCount) or 0)
                        else
                            runSafeSpineCb(fn, p, maybeLoop)
                        end
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setEndListener", function(orig)
                return function(self, fn)
                    local peer = getSpinePeer(self)
                    peer.__inuNodeEndFn = (type(fn) == "function") and fn or nil
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, fn) end
                    return orig(self, function(p, maybeLoop)
                        local tIdx = type(p) == "table" and (tonumber(p.trackIndex) or 0) or (tonumber(p) or 0)
                        local slot = peer.__inuExtTracks and peer.__inuExtTracks[tIdx]
                        if slot and slot.current then
                            if slot.current.endFired then return end
                            slot.current.endFired = true
                        end
                        if type(p) == "table" then
                            runSafeSpineCb(fn, tIdx, tonumber(p.loopCount) or 0)
                        else
                            runSafeSpineCb(fn, p, maybeLoop)
                        end
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setTrackEndListener", function(orig)
                return function(self, entry, fn)
                    local peer = getSpinePeer(self)
                    local entryId = (type(entry) == "table" and entry.entryId) or tonumber(entry)
                    if entryId then
                        peer.__inuTrackEndFns = peer.__inuTrackEndFns or {}
                        peer.__inuTrackEndFns[entryId] = (type(fn) == "function") and fn or nil
                    end
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, entry, fn) end
                    return orig(self, entry, function(p, maybeLoop)
                        local tIdx = type(p) == "table" and (tonumber(p.trackIndex) or 0) or (tonumber(p) or 0)
                        local slot = peer.__inuExtTracks and peer.__inuExtTracks[tIdx]
                        if slot and slot.current and slot.current.entryId == entryId then
                            if slot.current.endFired then return end
                            slot.current.endFired = true
                        end
                        if type(p) == "table" then
                            runSafeSpineCb(fn, tIdx, tonumber(p.loopCount) or 0)
                        else
                            runSafeSpineCb(fn, p, maybeLoop)
                        end
                    end)
                end
            end)
            local function handleComplete(self, peer, fn, p, maybeLoop, matchEntryId)
                local tIdx = type(p) == "table" and (tonumber(p.trackIndex) or 0) or (tonumber(p) or 0)
                local loopCount = type(p) == "table" and (tonumber(p.loopCount) or 0) or (tonumber(maybeLoop) or 0)
                local slot = peer.__inuExtTracks and peer.__inuExtTracks[tIdx]
                local trk = slot and slot.current
                if trk and (matchEntryId == nil or trk.entryId == matchEntryId) then
                    if not trk.loop and trk.completeFired then
                        return
                    end
                    flushTrackEventsUpTo(self, peer, trk, trk.duration)
                    trk.completeFired = true
                end
                runSafeSpineCb(fn, tIdx, loopCount)
                -- If non-looping track wasn't replaced during completeListener, mark pendingEnd for safe tick cleanup
                local slotAfter = peer.__inuExtTracks and peer.__inuExtTracks[tIdx]
                if trk and not trk.loop and not trk.endFired and slotAfter == slot and slotAfter.current == trk and #slotAfter.queue == 0 then
                    trk.pendingEnd = true
                    ensureExtScheduler()
                    activeExtSpines[self] = true
                end
            end
            wrapSpineMethod(tbl, "setCompleteListener", function(orig)
                return function(self, fn)
                    local peer = getSpinePeer(self)
                    peer.__inuNodeCompleteFn = (type(fn) == "function") and fn or nil
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, fn) end
                    return orig(self, function(p, maybeLoop)
                        handleComplete(self, peer, fn, p, maybeLoop, nil)
                    end)
                end
            end)
            wrapSpineMethod(tbl, "setTrackCompleteListener", function(orig)
                return function(self, entry, fn)
                    local peer = getSpinePeer(self)
                    local entryId = (type(entry) == "table" and entry.entryId) or tonumber(entry)
                    if entryId then
                        peer.__inuTrackCompleteFns = peer.__inuTrackCompleteFns or {}
                        peer.__inuTrackCompleteFns[entryId] = (type(fn) == "function") and fn or nil
                    end
                    if type(orig) ~= "function" then return end
                    if type(fn) ~= "function" then return orig(self, entry, fn) end
                    return orig(self, entry, function(p, maybeLoop)
                        handleComplete(self, peer, fn, p, maybeLoop, entryId)
                    end)
                end
            end)
            wrapSpineMethod(tbl, "findEventTime", function(orig)
                return function(self, animName, eventName, strVal)
                    local peer = tolua.getpeer(self)
                    local evList = peer and peer.__inuEventMap and peer.__inuEventMap[animName]
                    if type(evList) == "table" then
                        for i = 1, #evList do
                            local ev = evList[i]
                            if ev.name == eventName and (strVal == nil or strVal == "" or ev.stringValue == strVal) then
                                return ev.normalizedTime
                            end
                        end
                    end
                    if type(orig) == "function" then return orig(self, animName, eventName, strVal) end
                    return -1
                end
            end)
            wrapSpineMethod(tbl, "getEventString", function(orig)
                return function(self, animName, eventName)
                    local peer = tolua.getpeer(self)
                    local evList = peer and peer.__inuEventMap and peer.__inuEventMap[animName]
                    if type(evList) == "table" then
                        for i = 1, #evList do
                            if evList[i].name == eventName then
                                return evList[i].stringValue or ""
                            end
                        end
                    end
                    if type(orig) == "function" then return orig(self, animName, eventName) end
                    return ""
                end
            end)
        end
    end
    patchClassAndMt(_G.cc and _G.cc.DrawNode, _G.ax and _G.ax.DrawNode, { "ax.DrawNode", "cc.DrawNode" }, {
        setLineWidth = function() end,
    })
    patchClassAndMt(_G.cc and _G.cc.FileUtils, _G.ax and _G.ax.FileUtils, { "ax.FileUtils", "cc.FileUtils" }, {
        createDirectory = function(self, dirPath)
            if type(self.createDirectories) == "function" then return self:createDirectories(dirPath) end
            return false
        end,
    })
    patchClassAndMt(_G.cc and _G.cc.TextureCache, _G.ax and _G.ax.TextureCache, { "ax.TextureCache", "cc.TextureCache" }, {
        sharedTextureCache = function(self)
            if type(self.getInstance) == "function" then return self:getInstance() end
            return _G.cc.Director:getInstance():getTextureCache()
        end,
    })
    patchClassAndMt(_G.cc and _G.cc.SpriteFrameCache, _G.ax and _G.ax.SpriteFrameCache, { "ax.SpriteFrameCache", "cc.SpriteFrameCache" }, {
        addSpriteFramesWithFile = function(self, plist, tex)
            if type(self.addSpriteFrames) == "function" then
                if tex ~= nil then return self:addSpriteFrames(plist, tex) end
                return self:addSpriteFrames(plist)
            end
        end,
    })

    -- 6. Safe AssetsManagerEx / EventAssetsManagerEx / EventListenerAssetsManagerEx bridge,
    --    BattleLogicCalc fallback (ComBattle/BattleLayer.lua:78), and Moqikaka `mq.*` combat actions
    if rawget(_G, "BattleLogicCalc") == nil then
        _G.BattleLogicCalc = { getInstance = function() return nil end }
    end
    do
        _G.mq = _G.mq or {}
        local function makeSafeMoveTo(duration, pt)
            local dur = math.max(0.01, tonumber(duration) or 0.1)
            local x, y = 0, 0
            if type(pt) == "table" then
                x = tonumber(pt.x) or 0
                y = tonumber(pt.y) or 0
            elseif pt ~= nil and type(pt.getPositionX) == "function" and type(pt.getPositionY) == "function" then
                local okX, px = pcall(pt.getPositionX, pt)
                local okY, py = pcall(pt.getPositionY, pt)
                if okX and okY then
                    x = tonumber(px) or 0
                    y = tonumber(py) or 0
                end
            end
            if _G.cc and _G.cc.MoveTo and type(_G.cc.MoveTo.create) == "function" then
                return _G.cc.MoveTo:create(dur, { x = x, y = y })
            end
            return _G.cc.DelayTime:create(dur)
        end
        if type(_G.mq.TrackAction) ~= "table" then
            _G.mq.TrackAction = {
                create = function(_, duration, point)
                    return makeSafeMoveTo(duration, point)
                end,
            }
        end
        if type(_G.mq.TrackAction2) ~= "table" then
            _G.mq.TrackAction2 = {
                create = function(_, duration, targetNode)
                    local dur = math.max(0.01, tonumber(duration) or 0.1)
                    if targetNode ~= nil and type(targetNode.getPositionX) == "function" then
                        return makeSafeMoveTo(dur, targetNode)
                    end
                    return _G.cc.DelayTime:create(dur)
                end,
            }
        end
        if type(_G.mq.BezierAction) ~= "table" then
            _G.mq.BezierAction = {
                create = function(_, duration, bezier)
                    local dur = math.max(0.01, tonumber(duration) or 0.1)
                    if type(bezier) == "table" and bezier[1] and bezier[2] and bezier[3]
                       and _G.cc and _G.cc.BezierTo and type(_G.cc.BezierTo.create) == "function" then
                        local cfg = {
                            { x = tonumber(bezier[1].x) or 0, y = tonumber(bezier[1].y) or 0 },
                            { x = tonumber(bezier[2].x) or 0, y = tonumber(bezier[2].y) or 0 },
                            { x = tonumber(bezier[3].x) or 0, y = tonumber(bezier[3].y) or 0 },
                        }
                        local okB, actB = pcall(_G.cc.BezierTo.create, _G.cc.BezierTo, dur, cfg)
                        if okB and actB ~= nil then
                            return actB
                        end
                    end
                    if type(bezier) == "table" and bezier[3] then
                        return makeSafeMoveTo(dur, bezier[3])
                    end
                    return _G.cc.DelayTime:create(dur)
                end,
            }
        end
    end
    _G.cc.EventAssetsManagerEx = _G.cc.EventAssetsManagerEx or {}
    _G.cc.EventAssetsManagerEx.EventCode = _G.cc.EventAssetsManagerEx.EventCode or {
        ERROR_NO_LOCAL_MANIFEST = 0,
        ERROR_DOWNLOAD_MANIFEST = 1,
        ERROR_PARSE_MANIFEST    = 2,
        NEW_VERSION_FOUND       = 3,
        ALREADY_UP_TO_DATE      = 4,
        UPDATE_PROGRESSION      = 5,
        ASSET_UPDATED           = 6,
        ERROR_UPDATING          = 7,
        UPDATE_FINISHED         = 8,
        UPDATE_FAILED           = 9,
        ERROR_DECOMPRESS        = 10,
    }
    _G.cc.AssetsManagerExStatic = _G.cc.AssetsManagerExStatic or {
        VERSION_ID  = "@version",
        MANIFEST_ID = "@manifest",
    }
    if not (_G.cc.AssetsManagerEx and type(_G.cc.AssetsManagerEx.create) == "function") then
        local manifestStub = {
            isLoaded = function() return true end,
            getVersion = function() return "1.0.0" end,
            getPackageUrl = function() return "" end,
            getManifestFileUrl = function() return "" end,
            getVersionFileUrl = function() return "" end,
        }
        _G.cc.AssetsManagerEx = {
            create = function(_, manifestUrl, storagePath)
                local node = _G.cc.Node:create()
                local peer = tolua.getpeer(node) or {}
                tolua.setpeer(node, peer)
                peer.getLocalManifest = function() return manifestStub end
                peer.getRemoteManifest = function() return manifestStub end
                peer.getStoragePath = function() return tostring(storagePath or "") end
                peer.setPackageUrl = function() end
                peer.update = function() end
                peer.preDownloadManifest = function()
                    if peer.__amCallback then
                        local evt = {
                            getEventCode = function() return _G.cc.EventAssetsManagerEx.EventCode.ALREADY_UP_TO_DATE end,
                            getAssetId = function() return "" end,
                            getPercent = function() return 100 end,
                            getPercentByFile = function() return 100 end,
                            getMessage = function() return "" end,
                        }
                        pcall(peer.__amCallback, evt)
                    end
                end
                peer.downloadFailedAssets = function() end
                peer.getDownloadSize = function() return 0 end
                peer.getState = function() return 0 end
                return node
            end,
        }
    else
        patchClassAndMt(_G.cc.AssetsManagerEx, _G.ax and _G.ax.AssetsManagerEx, { "ax.AssetsManagerEx", "cc.AssetsManagerEx" }, {
            preDownloadManifest = function(self)
                if type(self.update) == "function" then pcall(self.update, self) end
            end,
            getDownloadSize = function() return 0 end,
        })
    end
    if not (_G.cc.EventListenerAssetsManagerEx and type(_G.cc.EventListenerAssetsManagerEx.create) == "function") then
        _G.cc.EventListenerAssetsManagerEx = {
            create = function(_, amNode, callback)
                local peer = amNode and tolua.getpeer(amNode)
                if peer then peer.__amCallback = callback end
                if _G.cc.EventListenerCustom and type(_G.cc.EventListenerCustom.create) == "function" then
                    return _G.cc.EventListenerCustom:create("__inu_assets_mgr_dummy", function() end)
                end
                return nil
            end,
        }
    end
end

local function installNativeCocosLoader()
    if package and package.loaded and package.loaded["cocos.init"] == nil and package.preload then
        package.preload["cocos.init"] = function(name)
            local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
                and _G.cc.FileUtils:getInstance()
            if fu and type(fu.isFileExist) == "function" then
                for _, cand in ipairs({
                    "src_override/cocos/init.lua",
                    "Content/src_override/cocos/init.lua",
                    "assets/src_override/cocos/init.lua",
                }) do
                    if fu:isFileExist(cand) then
                        local src = fu:getStringFromFile(cand)
                        if type(src) == "string" and #src > 0 then
                            local chunk, err = load(src, "@" .. cand, "t", _G)
                            if chunk then
                                return chunk(name, cand)
                            end
                            safeLog(cand .. " compile error:", err)
                        end
                    end
                end
            end
            -- Fallback to standard searchers if src_override/cocos/init.lua is absent
            for i = 2, #(package.searchers or {}) do
                local loader, data = package.searchers[i](name)
                if type(loader) == "function" then
                    return loader(name, data)
                end
            end
            return true
        end
    end
end

local function installFastModuleSearcher(onlyManifestRefresh)
    -- Cancel broken "r0" full-download OTA flood on older binaries whose bundledManifestPath missed Content/
    if not onlyManifestRefresh and type(_G.InuOta) == "table" and type(_G.InuOta.getCurrentVersion) == "function"
       and type(_G.InuOta.cancel) == "function" then
        local okVer, ver = pcall(_G.InuOta.getCurrentVersion)
        if okVer and tostring(ver or "") == "r0" then
            pcall(_G.InuOta.cancel)
        end
    end

    -- Pure-Lua O(1) app_manifest.json + ota_manifest.json index fallback when C++ __native_resolve_lua_module is absent
    rebuildLuaManifestIndexFn = function()
        if _G.__INU_HAS_CPP_MODULE_RESOLVER__ then return end
        local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
            and _G.cc.FileUtils:getInstance()
        local dec = (_G.cjson and _G.cjson.decode) or (_G.json and _G.json.decode)
        if not (fu and type(fu.getStringFromFile) == "function" and type(dec) == "function") then
            return
        end
        local modIdx = {}
        local assetIdx = {}
        local function indexManifestFiles(filesTbl, overridePriority)
            if type(filesTbl) ~= "table" then return end
            for k in pairs(filesTbl) do
                if type(k) == "string" then
                    if k:sub(1, 11) == "public/src/" and k:sub(-4):lower() == ".lua" then
                        local sub = k:sub(12)
                        if not sub:lower():find("^chunks/") then
                            local mod = sub:sub(1, -5):lower():gsub("/", ".")
                            if overridePriority or modIdx[mod] == nil then
                                modIdx[mod] = "src/" .. sub
                            end
                            if mod:sub(-5) == ".init" then
                                local pkg = mod:sub(1, -6)
                                if overridePriority or modIdx[pkg] == nil then modIdx[pkg] = "src/" .. sub end
                            end
                        end
                    elseif k:sub(1, 32) == "native_cpp/Content/src_override/" and k:sub(-4):lower() == ".lua" then
                        local sub = k:sub(33)
                        local mod = sub:sub(1, -5):lower():gsub("/", ".")
                        modIdx[mod] = "src_override/" .. sub
                        if mod:sub(-5) == ".init" then
                            modIdx[mod:sub(1, -6)] = "src_override/" .. sub
                        end
                    elseif k:sub(1, 11) == "public/res/" then
                        local sub = k:sub(12)
                        local fullRel = "res/" .. sub
                        local lowerSub = sub:lower()
                        assetIdx["res/" .. lowerSub] = fullRel
                        assetIdx[lowerSub] = fullRel
                        local base = lowerSub:match("([^/]+)$")
                        if base and (overridePriority or assetIdx[base] == nil) then
                            assetIdx[base] = fullRel
                        end
                    end
                end
            end
        end

        local indexedAny = false
        for _, mp in ipairs({
            "assets/app_manifest.json",
            "Content/app_manifest.json",
            "app_manifest.json",
            "public/app_manifest.json",
        }) do
            local s = fu:getStringFromFile(mp)
            if type(s) == "string" and #s > 10 then
                local okM, parsed = pcall(dec, s)
                if okM and type(parsed) == "table" and type(parsed.files) == "table" then
                    indexManifestFiles(parsed.files, false)
                    indexedAny = true
                end
                break
            end
        end

        -- Also index ota_overlay/ota_manifest.json on top so newly added OTA files resolve immediately
        local ovPath = ""
        if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
            local okIp, ip = pcall(_G.IPlatform.getInstance, _G.IPlatform)
            if okIp and ip and type(ip.getOtaOverlayPath) == "function" then
                local okOv, ov = pcall(ip.getOtaOverlayPath, ip)
                if okOv and type(ov) == "string" and #ov > 0 then
                    ovPath = ov:gsub("\\", "/")
                    if ovPath:sub(-1) ~= "/" then ovPath = ovPath .. "/" end
                end
            end
        end
        if ovPath ~= "" and type(fu.isFileExist) == "function" and fu:isFileExist(ovPath .. "ota_manifest.json") then
            local ovRaw = fu:getStringFromFile(ovPath .. "ota_manifest.json")
            if type(ovRaw) == "string" and #ovRaw > 10 then
                local okO, parsedO = pcall(dec, ovRaw)
                if okO and type(parsedO) == "table" and type(parsedO.files) == "table" then
                    indexManifestFiles(parsedO.files, true)
                    indexedAny = true
                end
            end
        end

        if indexedAny then
            _G.__INU_LUA_MANIFEST_INDEXED__ = true
            _G.__native_resolve_lua_module = function(modName)
                if type(modName) ~= "string" or modName == "" then return nil end
                local norm = modName:lower():gsub("[/\\]", "."):gsub("%.lua$", "")
                return modIdx[norm]
            end
            _G.__native_resolve_asset = function(assetName)
                if type(assetName) ~= "string" or assetName == "" then return nil end
                local norm = assetName:lower():gsub("\\", "/"):gsub("^/+", "")
                if norm:sub(1, 11) == "public/res/" then norm = "res/" .. norm:sub(12) end
                return assetIdx[norm]
            end
        end
    end

    if type(_G.__native_resolve_lua_module) == "function" and not _G.__INU_LUA_MANIFEST_INDEXED__ then
        _G.__INU_HAS_CPP_MODULE_RESOLVER__ = true
    end
    _G.__INU_REFRESH_LUA_MANIFEST_INDEX__ = rebuildLuaManifestIndexFn
    if not _G.__INU_HAS_CPP_MODULE_RESOLVER__ and (onlyManifestRefresh or not _G.__INU_LUA_MANIFEST_INDEXED__) then
        rebuildLuaManifestIndexFn()
    end
    if onlyManifestRefresh then
        return
    end

    if _G.__INU_FAST_SEARCHER_INSTALLED__ then return end
    local searchers = package and (package.searchers or package.loaders)
    if type(searchers) ~= "table" then return end
    _G.__INU_FAST_SEARCHER_INSTALLED__ = true

    local function resolveOverlayPrefixDynamic()
        if type(_G.__INU_FAST_SEARCHER_OVERLAY__) == "string" and #_G.__INU_FAST_SEARCHER_OVERLAY__ > 0 then
            return _G.__INU_FAST_SEARCHER_OVERLAY__
        end
        local prefix = ""
        local fuScan = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
            and _G.cc.FileUtils:getInstance()
        if fuScan and type(fuScan.getSearchPaths) == "function" then
            local okSp, spList = pcall(fuScan.getSearchPaths, fuScan)
            if okSp and type(spList) == "table" then
                for _, sp in ipairs(spList) do
                    if type(sp) == "string" then
                        local normSp = sp:gsub("\\", "/")
                        local rootMatch = normSp:match("^(.-/ota_overlay/)")
                        if rootMatch and #rootMatch > 0 then
                            prefix = rootMatch
                            break
                        end
                    end
                end
            end
        end
        if prefix == "" and _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
            local okIp, ip = pcall(_G.IPlatform.getInstance, _G.IPlatform)
            if okIp and ip and type(ip.getOtaOverlayPath) == "function" then
                local okOv, ov = pcall(ip.getOtaOverlayPath, ip)
                if okOv and type(ov) == "string" and #ov > 0 then
                    prefix = ov:gsub("\\", "/")
                    if prefix:sub(-1) ~= "/" then prefix = prefix .. "/" end
                end
            end
        end
        if prefix == "" and fuScan and type(fuScan.getWritablePath) == "function" then
            local okWp, wp = pcall(fuScan.getWritablePath, fuScan)
            if okWp and type(wp) == "string" and #wp > 0 then
                wp = wp:gsub("\\", "/")
                if wp:sub(-1) ~= "/" then wp = wp .. "/" end
                for _, cand in ipairs({ wp .. "InuYasha/ota_overlay/", wp .. "ota_overlay/" }) do
                    if type(fuScan.isDirectoryExist) == "function" and fuScan:isDirectoryExist(cand) then
                        prefix = cand
                        break
                    end
                end
            end
        end
        if prefix ~= "" then
            _G.__INU_FAST_SEARCHER_OVERLAY__ = prefix
        end
        return prefix
    end
    resolveOverlayPrefixDynamic()

    local isAndroid = false
    if _G.cc and _G.cc.Application and type(_G.cc.Application.getInstance) == "function" then
        local okApp, app = pcall(_G.cc.Application.getInstance, _G.cc.Application)
        if okApp and app and type(app.getTargetPlatform) == "function" then
            local okPlat, plat = pcall(app.getTargetPlatform, app)
            isAndroid = (okPlat and plat == (_G.cc.PLATFORM_OS_ANDROID or 3))
        end
    end

    local function fastManifestSearcher(modName)
        if type(modName) ~= "string" or modName == "" then
            return nil
        end
        if type(_G.__native_resolve_lua_module) ~= "function" then
            return nil
        end
        local okRes, relPath = pcall(_G.__native_resolve_lua_module, modName)
        if not okRes or type(relPath) ~= "string" or relPath == "" then
            return nil
        end
        local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
            and _G.cc.FileUtils:getInstance()
        if not fu or type(fu.getStringFromFile) ~= "function" then
            return nil
        end
        local src = nil
        local overlayPrefix = resolveOverlayPrefixDynamic()
        if overlayPrefix ~= "" and type(fu.isFileExist) == "function" then
            local ovCandidate = overlayPrefix .. relPath
            if fu:isFileExist(ovCandidate) then
                src = fu:getStringFromFile(ovCandidate)
            end
        end
        if (type(src) ~= "string" or #src == 0) then
            -- Respect FileUtils search path priority (ota_overlay/src BEFORE bundled assets/src)
            local subPath = relPath:gsub("^src_override/", ""):gsub("^src/", "")
            src = fu:getStringFromFile(subPath)
        end
        if (type(src) ~= "string" or #src == 0) and isAndroid then
            src = fu:getStringFromFile("assets/" .. relPath)
        end
        if type(src) ~= "string" or #src == 0 then
            src = fu:getStringFromFile(relPath)
        end
        if type(src) ~= "string" or #src == 0 then
            return nil
        end
        local chunk, err = load(src, "@" .. relPath, "bt", _G)
        if not chunk then
            return "\n\t[fastSearcher compile error in " .. relPath .. "]: " .. tostring(err)
        end
        return chunk, relPath
    end

    table.insert(searchers, 2, fastManifestSearcher)
end

local function installAsyncWritableIoCompat()
    if _G.__INU_ASYNC_IO_INSTALLED__ then return end
    _G.__INU_ASYNC_IO_INSTALLED__ = true

    local fu = _G.cc and _G.cc.FileUtils and type(_G.cc.FileUtils.getInstance) == "function"
        and _G.cc.FileUtils:getInstance()
    local writableRoot = (fu and type(fu.getWritablePath) == "function" and fu:getWritablePath()) or ""
    writableRoot = tostring(writableRoot or ""):gsub("\\", "/")
    if #writableRoot > 0 and writableRoot:sub(-1) ~= "/" then
        writableRoot = writableRoot .. "/"
    end
    local writableLower = string.lower(writableRoot)

    local memFileCache = {}
    local deferredDirty = {}
    local deferredTimerId = nil
    local origWritefileRef = (_G.io and _G.io.writefile) or nil

    local function flushDeferredDiskWrites(flushAll)
        if type(origWritefileRef) ~= "function" then
            deferredDirty = {}
            return
        end
        for fullPath, dataStr in pairs(deferredDirty) do
            deferredDirty[fullPath] = nil
            pcall(origWritefileRef, fullPath, dataStr)
            if not flushAll then
                break
            end
        end
        if next(deferredDirty) == nil and deferredTimerId ~= nil then
            local okDir, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
            local sched = okDir and dir and dir:getScheduler()
            if sched then pcall(sched.unscheduleScriptEntry, sched, deferredTimerId) end
            deferredTimerId = nil
        end
    end

    if _G.MQHandlerHelper and type(_G.MQHandlerHelper.getInstance) == "function" then
        pcall(function()
            _G.MQHandlerHelper:getInstance():addEventHandler("__inu_flush_io", function(evt)
                if evt == "APP_ENTER_BACKGROUND_EVENT" then
                    flushDeferredDiskWrites(true)
                end
            end)
        end)
    end

    local function normWritableKey(path)
        if type(path) ~= "string" or path == "" or writableRoot == "" then
            return nil
        end
        local norm = path:gsub("\\", "/")
        if string.sub(string.lower(norm), 1, #writableLower) == writableLower then
            return norm
        end
        return nil
    end

    if type(_G.io) == "table" then
        local origExists = _G.io.exists
        local origReadfile = _G.io.readfile
        local origWritefile = _G.io.writefile

        if type(origExists) == "function" then
            _G.io.exists = function(path)
                local k = normWritableKey(path)
                if k and memFileCache[k] ~= nil then
                    return true
                end
                return origExists(path)
            end
        end

        if type(origReadfile) == "function" then
            _G.io.readfile = function(path)
                local k = normWritableKey(path)
                if k and memFileCache[k] ~= nil then
                    return memFileCache[k]
                end
                local content = origReadfile(path)
                if k and type(content) == "string" then
                    memFileCache[k] = content
                end
                return content
            end
        end

        if type(origWritefile) == "function" then
            _G.io.writefile = function(path, content, mode)
                local k = normWritableKey(path)
                local isAppend = (type(mode) == "string" and string.find(mode, "a", 1, true) ~= nil)
                if k and not isAppend then
                    local dataStr = tostring(content or "")
                    if memFileCache[k] == dataStr then
                        return true
                    end
                    memFileCache[k] = dataStr
                    local lowerKey = string.lower(k)
                    if lowerKey:match("/logindata%.txt$") or lowerKey:match("/playerid%.txt$") then
                        -- Flush auth & server files synchronously so force-closing Android APK never loses saved credentials
                        return origWritefile(path, dataStr, mode)
                    end
                    if type(_G.__native_write_file_async) == "function" then
                        local okAsync, queued = pcall(_G.__native_write_file_async, path, dataStr)
                        if okAsync and queued then
                            return true
                        end
                    end
                    deferredDirty[path] = dataStr
                    if deferredTimerId == nil and _G.cc and _G.cc.Director then
                        local okDir, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
                        local sched = okDir and dir and type(dir.getScheduler) == "function" and dir:getScheduler()
                        if sched and type(sched.scheduleScriptFunc) == "function" then
                            deferredTimerId = sched:scheduleScriptFunc(function()
                                flushDeferredDiskWrites(false)
                            end, 1.2, false)
                            return true
                        end
                    elseif deferredTimerId ~= nil then
                        return true
                    end
                end
                return origWritefile(path, content, mode)
            end
        end
    end

    -- Pure-Lua 30 / 45 / 60 FPS fallback when C++ __host_set_graphics_quality is not yet compiled in binary
    if type(_G.__host_set_graphics_quality) ~= "function" then
        local currentTierKey = "high"
        _G.__host_get_graphics_quality = function()
            return currentTierKey
        end
        _G.__host_set_graphics_quality = function(rawMode)
            local m = string.lower(tostring(rawMode or "high"))
            local fps = 60.0
            if m == "low" or m == "30" or m == "0" then
                currentTierKey = "low"
                fps = 30.0
            elseif m == "medium" or m == "mid" or m == "45" or m == "1" then
                currentTierKey = "medium"
                fps = 45.0
            elseif m == "ultra" or m == "120" or m == "3" then
                currentTierKey = "ultra"
                fps = 120.0
            else
                currentTierKey = "high"
                fps = 60.0
            end
            if _G.cc and _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
                local okD, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
                if okD and dir and type(dir.setAnimationInterval) == "function" then
                    pcall(dir.setAnimationInterval, dir, 1.0 / fps)
                end
            end
            return currentTierKey
        end
    end

    -- Persist & restore Graphics Quality (30 / 45 / 60 / 120 FPS) in GfxQuality.txt
    -- Also polyfills "ultra" (120 FPS) when an older native C++ binary clamps it back to "high" (60 FPS).
    if type(_G.__host_set_graphics_quality) == "function" and not _G.__INU_GFX_PERSIST_WRAPPED__ then
        _G.__INU_GFX_PERSIST_WRAPPED__ = true
        local rawSetGfx = _G.__host_set_graphics_quality
        local rawGetGfx = _G.__host_get_graphics_quality
        local gfxSettingPath = (writableRoot ~= "" and (writableRoot .. "GfxQuality.txt")) or nil
        local luaOverrideTier = nil

        local function normalizeRequestedTier(rawMode)
            local m = string.lower(tostring(rawMode or "high"))
            if m == "low" or m == "30" or m == "0" then return "low" end
            if m == "medium" or m == "mid" or m == "45" or m == "1" then return "medium" end
            if m == "ultra" or m == "120" or m == "3" then return "ultra" end
            return "high"
        end

        _G.__host_get_graphics_quality = function()
            if luaOverrideTier ~= nil then
                return luaOverrideTier
            end
            if type(rawGetGfx) == "function" then
                local okGet, cur = pcall(rawGetGfx)
                if okGet and type(cur) == "string" and cur ~= "" then
                    return cur
                end
            end
            return "high"
        end

        _G.__host_set_graphics_quality = function(mode)
            local reqTier = normalizeRequestedTier(mode)
            local okSet, applied = pcall(rawSetGfx, reqTier)
            local norm = (okSet and type(applied) == "string" and applied ~= "") and applied or reqTier
            if reqTier == "ultra" and norm ~= "ultra" then
                luaOverrideTier = "ultra"
                norm = "ultra"
                if _G.cc and _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
                    local okD, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
                    if okD and dir and type(dir.setAnimationInterval) == "function" then
                        pcall(dir.setAnimationInterval, dir, 1.0 / 120.0)
                    end
                end
            else
                luaOverrideTier = nil
            end
            if gfxSettingPath and type(_G.io) == "table" and type(_G.io.writefile) == "function" then
                pcall(_G.io.writefile, gfxSettingPath, norm)
            end
            return norm
        end

        if gfxSettingPath and type(_G.io) == "table" and type(_G.io.exists) == "function" and _G.io.exists(gfxSettingPath) then
            local saved = tostring(_G.io.readfile(gfxSettingPath) or ""):match("^%s*(%S+)%s*$")
            if saved == "low" or saved == "medium" or saved == "high" or saved == "ultra" then
                pcall(_G.__host_set_graphics_quality, saved)
            end
        end
    end
end

local function installLiveAdminSync()
    if _G.__INU_LIVE_SYNC_INSTALLED__ then return end
    _G.__INU_LIVE_SYNC_INSTALLED__ = true

    _G.__host_on_live_sync = function(jsonStr)
        if type(jsonStr) ~= "string" or jsonStr == "" then return end
        local dec = (_G.cjson and _G.cjson.decode) or (_G.json and _G.json.decode)
        if type(dec) ~= "function" then return end
        local okDec, data = pcall(dec, jsonStr)
        if not okDec or type(data) ~= "table" then return end

        local nrd = _G.NetworkResData
        if type(nrd) == "table" then
            if type(data.TimedActivityOpenInfo) == "table" and type(nrd.updateTimedActivityOpenInfo) == "function" then
                pcall(nrd.updateTimedActivityOpenInfo, nrd, data.TimedActivityOpenInfo)
            end
            if type(data.ModulesInfo) == "table" and type(nrd.updateModuleInfo) == "function" then
                pcall(nrd.updateModuleInfo, nrd, data.ModulesInfo)
            end
            if (data.Reason == "reward" or data.Reason == "email") and type(nrd.setRedDotInfo) == "function" then
                pcall(function()
                    local ms = _G.ModuleSub
                    if data.Reason == "reward" and ms and ms.eRewardCenter then
                        nrd:setRedDotInfo({ [tostring(ms.eRewardCenter)] = 1 })
                    elseif data.Reason == "email" and ms and ms.eEmail then
                        nrd:setRedDotInfo({ [tostring(ms.eEmail)] = 1 })
                    end
                end)
            end
        end
        if _G.Notification and type(_G.Notification.postNotification) == "function" then
            pcall(_G.Notification.postNotification, _G.Notification, "EVENT_LIVE_ADMIN_SYNC", data)
        end
        if data.Reason and data.Reason ~= "poll" and _G.ui and type(_G.ui.showFlashView) == "function" then
            pcall(function()
                if data.Reason == "events" then
                    _G.ui.showFlashView("Sự kiện mới vừa được cập nhật!")
                elseif data.Reason == "modules" then
                    _G.ui.showFlashView("Tính năng hệ thống vừa được cập nhật!")
                elseif data.Reason == "reward" then
                    _G.ui.showFlashView("Bạn vừa nhận được thư phần thưởng mới!")
                elseif data.Reason == "email" then
                    _G.ui.showFlashView("Bạn có thư hệ thống mới!")
                end
            end)
        end
    end

    if _G.cc and _G.cc.Director and type(_G.cc.Director.getInstance) == "function"
       and type(_G.NativeNet) == "table" and type(_G.NativeNet.httpRequest) == "function" then
        local okDir, dir = pcall(_G.cc.Director.getInstance, _G.cc.Director)
        local sched = okDir and dir and type(dir.getScheduler) == "function" and dir:getScheduler()
        if sched and type(sched.scheduleScriptFunc) == "function" then
            local lastSig = ""
            local inFlight = false
            sched:scheduleScriptFunc(function()
                if inFlight then return end
                local nrd = _G.NetworkResData
                if type(nrd) ~= "table" or type(nrd.getPlayerInfo) ~= "function" then return end
                local okP, pInfo = pcall(nrd.getPlayerInfo, nrd, false)
                if not okP or type(pInfo) ~= "table" or not pInfo.PlayerId or pInfo.PlayerId == "" then
                    return
                end
                inFlight = true
                local okCall = pcall(_G.NativeNet.httpRequest, {
                    method = "GET",
                    url = getBackendOrigin() .. "/api/live-sync",
                    timeout = 10,
                }, function(resp)
                    inFlight = false
                    if type(resp) ~= "table" or tonumber(resp.statusCode or resp.status) ~= 200 then return end
                    local body = tostring(resp.body or resp.response or "")
                    if body == "" then return end
                    local dec = (_G.cjson and _G.cjson.decode) or (_G.json and _G.json.decode)
                    if type(dec) ~= "function" then return end
                    local okJ, parsed = pcall(dec, body)
                    if not okJ or type(parsed) ~= "table" or not parsed.ok then return end
                    local enc = (_G.cjson and _G.cjson.encode) or (_G.json and _G.json.encode)
                    local sig = body
                    if type(enc) == "function" then
                        local okS, s = pcall(enc, {
                            t = parsed.TimedActivityOpenInfo,
                            m = parsed.ModulesInfo,
                            s = parsed.SystemConfig,
                        })
                        if okS and type(s) == "string" then sig = s end
                    end
                    if lastSig == "" then
                        lastSig = sig
                        return
                    end
                    if sig ~= lastSig then
                        lastSig = sig
                        pcall(_G.__host_on_live_sync, body)
                    end
                end)
                if not okCall then inFlight = false end
            end, 45.0, false)
        end
    end
end

function M.installPreInit()
    if _G.__INU_NATIVE_BOOT_COMPAT_PRE__ then
        return
    end
    _G.__INU_NATIVE_BOOT_COMPAT_PRE__ = true
    _G.__INU_NATIVE_CPP__ = true

    installLuaRuntimeShims()
    installCryptoAndJsonShims()
    installAxmolAliases()
    installResSubdirSearchPaths()
    installFastModuleSearcher()
    installGlAndShaderCompat()
    installMoqikakaAndAxmol2MethodShims()
    installAudioCompat()
    installPlatformAndSdkCompat()
    installNativeCocosLoader()
    safeLog("Pre-init compatibility layer ready (backend=" .. getBackendOrigin() .. ")")
end

function M.installPostInit(onlyOtaWatcher)
    if not onlyOtaWatcher then
        if _G.__INU_NATIVE_BOOT_COMPAT_POST__ then
            return
        end
        _G.__INU_NATIVE_BOOT_COMPAT_POST__ = true
    end
    local isNative = _G.__INU_NATIVE_CPP__
    _G.__INU_NATIVE_CPP__ = true

    if not onlyOtaWatcher then
    -- Re-sync aliases & json/cjson after `cocos.init` runs (cocos.init loads JSON4Lua into `json`)
    installAxmolAliases()
    if isNative then installNullNodeGuards() end
    installResSubdirSearchPaths()
    installFastModuleSearcher()
    -- Axmol 2.x renamed Director:getOpenGLView() -> getRenderView(); Display.lua:41 calls getOpenGLView()
    if type(_G.cc) == "table" and _G.cc.Director and type(_G.cc.Director.getInstance) == "function" then
        local okDir, dir = pcall(function() return _G.cc.Director:getInstance() end)
        if okDir and dir and dir.getOpenGLView == nil and type(dir.getRenderView) == "function" then
            local mt = getmetatable(dir)
            if type(mt) == "table" then
                local idx = mt.__index
                if type(idx) == "table" and idx.getOpenGLView == nil then
                    idx.getOpenGLView = function(self)
                        return self:getRenderView()
                    end
                elseif type(mt) == "table" and mt.getOpenGLView == nil then
                    mt.getOpenGLView = function(self)
                        return self:getRenderView()
                    end
                end
            end
        end
    end
    installGlAndShaderCompat()
    installMoqikakaAndAxmol2MethodShims()
    installAudioCompat()
    installFontAndUiCompat()
    installNetworkCompat()
    installPlatformAndSdkCompat()

    -- Replace slow/buggy JSON4Lua decode with cjson/RFC8259 UTF-8 codec while keeping `json` global
    if type(_G.cjson) == "table" and type(_G.cjson.decode) == "function" then
        _G.json = _G.json or {}
        _G.json.decode = _G.cjson.decode
        _G.json.encode = _G.cjson.encode or _G.json.encode
    end

    installAsyncWritableIoCompat()
    installLiveAdminSync()

    -- Windows Desktop: hook native RenderView:setDesignResolutionSize AND watch live window resizes
    -- (Maximize / Restore / Drag / F11) so Display.lua's NO_BORDER NEVER crops top/bottom HUD,
    -- even on already-installed Windows .exe binaries via OTA! (Leaves Android & iOS 100% untouched.)
    local function isWindowsDesktopPlatform()
        local isWin = false
        pcall(function()
            if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
                local inst = _G.IPlatform:getInstance()
                if inst and type(inst.getOSType) == "function" then
                    isWin = (string.lower(tostring(inst:getOSType() or "")) == "windows")
                end
            end
        end)
        if not isWin then
            pcall(function()
                if _G.cc and _G.cc.Application and type(_G.cc.Application.getInstance) == "function" then
                    local app = _G.cc.Application:getInstance()
                    if app and type(app.getTargetPlatform) == "function" then
                        isWin = (app:getTargetPlatform() == (_G.cc.PLATFORM_OS_WINDOWS or 0))
                    end
                end
            end)
        end
        return isWin
    end

    if isWindowsDesktopPlatform() then
        local function chooseWinFitPolicy(fw, fh, dw, dh)
            local aspect = (fh and fh > 0) and (fw / fh) or ((dh and dh > 0) and (dw / dh) or (16 / 9))
            return (aspect >= (14 / 9) and aspect <= (24 / 9)) and 0 or 2
        end

        -- 1. Patch native ax.RenderView / cc.GLView metatable directly (in case getOpenGLView returns userdata)
        pcall(function()
            local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
            local rv = dir and ((type(dir.getOpenGLView) == "function" and dir:getOpenGLView())
                or (type(dir.getRenderView) == "function" and dir:getRenderView()))
            if rv then
                local mt = getmetatable(rv)
                local targetTbl = (type(mt) == "table" and type(mt.__index) == "table") and mt.__index
                    or ((type(mt) == "table") and mt or nil)
                if type(targetTbl) == "table" and type(targetTbl.setDesignResolutionSize) == "function"
                   and not targetTbl.__inuWinFitWrapped then
                    local origSet = targetTbl.setDesignResolutionSize
                    targetTbl.__inuWinFitWrapped = true
                    targetTbl.setDesignResolutionSize = function(selfRv, w, h, pol)
                        local dw = tonumber(w) or 1136
                        local dh = tonumber(h) or 640
                        local p = tonumber(pol) or 1
                        if p == 1 then
                            local fs = (type(selfRv.getFrameSize) == "function" and selfRv:getFrameSize())
                                or (type(_G.__native_rv_get_frame_size) == "function" and _G.__native_rv_get_frame_size())
                                or nil
                            local fw = (fs and tonumber(fs.width)) or dw
                            local fh = (fs and tonumber(fs.height)) or dh
                            p = chooseWinFitPolicy(fw, fh, dw, dh)
                        end
                        return origSet(selfRv, dw, dh, p)
                    end
                end
            end
        end)

        -- 2. Watch window frame size changes (Maximize / Restore / Resize / F11) every 0.35s
        pcall(function()
            local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
            local sched = dir and type(dir.getScheduler) == "function" and dir:getScheduler()
            if sched and type(sched.scheduleScriptFunc) == "function" and not _G.__inuWinResizeWatchId then
                local lastFw, lastFh, lastPol = -1, -1, -1
                _G.__inuWinResizeWatchId = sched:scheduleScriptFunc(function()
                    pcall(function()
                        local fs = (type(_G.__native_rv_get_frame_size) == "function" and _G.__native_rv_get_frame_size()) or nil
                        if not fs then
                            local rv = (type(dir.getOpenGLView) == "function" and dir:getOpenGLView())
                                or (type(dir.getRenderView) == "function" and dir:getRenderView())
                            if rv and type(rv.getFrameSize) == "function" then
                                fs = rv:getFrameSize()
                            end
                        end
                        if not fs then return end
                        local fw = math.floor((tonumber(fs.width) or 0) + 0.5)
                        local fh = math.floor((tonumber(fs.height) or 0) + 0.5)
                        if fw <= 0 or fh <= 0 then return end

                        local ds = (type(_G.__native_rv_get_design_size) == "function" and _G.__native_rv_get_design_size()) or nil
                        local dw = (ds and tonumber(ds.width)) or 1136
                        local dh = (ds and tonumber(ds.height)) or 640
                        if dw <= 0 or dh <= 0 then dw, dh = 1136, 640 end

                        local pol = chooseWinFitPolicy(fw, fh, dw, dh)
                        if fw ~= lastFw or fh ~= lastFh or pol ~= lastPol then
                            lastFw, lastFh, lastPol = fw, fh, pol
                            if type(_G.__native_rv_set_design_size) == "function" then
                                _G.__native_rv_set_design_size(dw, dh, pol)
                            else
                                local rv = (type(dir.getOpenGLView) == "function" and dir:getOpenGLView())
                                    or (type(dir.getRenderView) == "function" and dir:getRenderView())
                                if rv and type(rv.setDesignResolutionSize) == "function" then
                                    rv:setDesignResolutionSize(dw, dh, pol)
                                end
                            end
                        end
                    end)
                end, 0.35, false)
            end
        end)
    end
    end -- if not onlyOtaWatcher

    -- Non-blocking OTA progress & completion toast banner (Windows / Android / iOS)
    installOtaToastWatcher = function()
        pcall(function()
            local dir = _G.cc and _G.cc.Director and _G.cc.Director:getInstance()
            local sched = dir and type(dir.getScheduler) == "function" and dir:getScheduler()
            if not (sched and type(sched.scheduleScriptFunc) == "function") then return end
            if type(_G.InuOta) ~= "table" or type(_G.InuOta.getProgress) ~= "function" then return end
            if _G.__inuOtaToastWatchId then return end

            local toastTag = 987654
            local lastAppliedVer = tostring(_G.__INU_NATIVE_OTA_REBOOTED_VER__ or _G.__INU_NATIVE_OTA_APPLIED_VER__ or "")
            local lastText = ""
            local pollElapsed = 0

            local function hotReloadOtaModules()
                if type(_G.__INU_SAFE_APPLY_OTA_MODULES__) == "function" then
                    pcall(_G.__INU_SAFE_APPLY_OTA_MODULES__, false)
                elseif type(_G.InuOta.applySearchPaths) == "function" then
                    pcall(_G.InuOta.applySearchPaths)
                end
            end

            local lastBannerText = ""
            local function showOtaBanner(text, isSuccess, autoHideSec)
                if not text or text == "" then return end
                local scene = dir:getRunningScene()
                if not scene or (_G.tolua and type(_G.tolua.isnull) == "function" and _G.tolua.isnull(scene)) then return end
                local old = scene:getChildByTag(toastTag)
                if old and not (_G.tolua and type(_G.tolua.isnull) == "function" and _G.tolua.isnull(old)) then
                    if lastBannerText == text then return end
                    old:removeFromParent()
                end

                local ws = dir:getWinSize()
                local fontName = resolveVietnameseFont(DEFAULT_FONT_FILE)
                local lbl = _G.cc.Label:createWithTTF(text, fontName, 20)
                if not lbl then return end
                lbl:setTextColor(isSuccess and _G.cc.c4b(140, 255, 160, 255) or _G.cc.c4b(255, 232, 160, 255))
                local sz = lbl:getContentSize()
                local padX, padY = 22, 10
                local bgW = math.max(260, sz.width + padX * 2)
                local bgH = math.max(36, sz.height + padY * 2)

                local bg = _G.cc.LayerColor:create(_G.cc.c4b(14, 18, 28, 215), bgW, bgH)
                bg:setIgnoreAnchorPointForPosition(false)
                if type(bg.setCascadeOpacityEnabled) == "function" then
                    bg:setCascadeOpacityEnabled(true)
                end
                bg:setAnchorPoint(_G.cc.p(0.5, 1.0))
                bg:setPosition(_G.cc.p(ws.width * 0.5, ws.height - 10))
                bg:setTag(toastTag)
                lastBannerText = text
                lbl:setPosition(_G.cc.p(bgW * 0.5, bgH * 0.5))
                bg:addChild(lbl)
                scene:addChild(bg, 999999)

                if autoHideSec and autoHideSec > 0 then
                    bg:runAction(_G.cc.Sequence:create(
                        _G.cc.DelayTime:create(autoHideSec),
                        _G.cc.FadeOut:create(0.45),
                        _G.cc.RemoveSelf:create()
                    ))
                end
            end

            _G.__inuOtaToastWatchId = sched:scheduleScriptFunc(function(dt)
                pcall(function()
                    if _G.__INU_SOFT_REBOOT_IN_PROGRESS__ then return end
                    pollElapsed = pollElapsed + (tonumber(dt) or 1.0)
                    local p = _G.InuOta.getProgress()
                    if type(p) ~= "table" then return end
                    local st = tonumber(p.state) or 0
                    local total = tonumber(p.totalFiles) or 0
                    local comp = tonumber(p.completedFiles) or 0
                    local ver = tostring(p.remoteVersion or p.localVersion or "")

                    if (st == 2 or st == 3) and total > 0 then
                        local msg = string.format("Đang cập nhật OTA %s (%d/%d tệp)...", ver, comp, total)
                        if msg ~= lastText then
                            lastText = msg
                            showOtaBanner(msg, false, 0)
                        end
                    elseif st == 5 and comp > 0 and ver ~= "" and ver ~= lastAppliedVer
                        and ver ~= tostring(_G.__INU_NATIVE_OTA_REBOOTED_VER__ or "") then
                        lastAppliedVer = ver
                        _G.__INU_NATIVE_OTA_APPLIED_VER__ = ver
                        local isBootOrLogin = false
                        pcall(function()
                            local sc = dir:getRunningScene()
                            local sn = sc and type(sc.getName) == "function" and tostring(sc:getName() or "") or ""
                            if sn == "BootLoadingScene" or sn == "GameLoginScene" or sn == "StartGameScene" then
                                isBootOrLogin = true
                            end
                        end)
                        if isBootOrLogin or _G.__INU_MANUAL_OTA_REQUESTED__ then
                            local msg = string.format("Đã tải xong %s (%d tệp), vui lòng mở lại game.", ver, comp)
                            lastText = msg
                            showOtaBanner(msg, true, 3.0)
                            if type(_G.__INU_TRIGGER_SOFT_REBOOT__) == "function" then
                                pcall(_G.__INU_TRIGGER_SOFT_REBOOT__, ver, msg)
                            end
                        else
                            _G.__INU_PENDING_SOFT_REBOOT_VER__ = ver
                            hotReloadOtaModules()
                            local msg = string.format("Đã tải xong bản mới %s! Vào Cài Đặt -> Cập Nhật để áp dụng toàn bộ.", ver)
                            lastText = msg
                            showOtaBanner(msg, true, 7.0)
                        end
                    elseif st == 5 and comp > 0 and ver ~= "" and ver ~= lastAppliedVer then
                        -- Already soft-rebooted cleanly into this version; just sync marker & show toast
                        lastAppliedVer = ver
                        local msg = string.format("Đã áp dụng bản cập nhật %s!", ver)
                        lastText = msg
                        showOtaBanner(msg, true, 3.5)
                    elseif st == 4 or st == 6 then
                        local scene = dir:getRunningScene()
                        if scene then
                            local old = scene:getChildByTag(toastTag)
                            if old and lastText:find("Đang cập nhật", 1, true) then
                                old:removeFromParent()
                                lastText = ""
                            end
                        end
                    end

                    -- Periodically re-check OTA every 600s while running so open Win/APK/iOS apps stay in sync with Web
                    if pollElapsed >= 600 then
                        pollElapsed = 0
                        local running = (type(_G.InuOta.isRunning) == "function") and _G.InuOta.isRunning() or false
                        local otaFn = _G.InuOta.checkAndUpdate or _G.InuOta.checkAndUpdateAsync
                        if not running and type(otaFn) == "function" then
                            pcall(otaFn)
                        end
                    end
                end)
            end, 1.0, false)
        end)
    end
    _G.__INU_INSTALL_OTA_TOAST_WATCHER__ = installOtaToastWatcher
    installOtaToastWatcher()

    if not onlyOtaWatcher then
        -- Ensure `_FONT_DEFAULT` and all Vietnamese font constants resolve to UTMCAFETA.ttf
        local resolvedFont = syncVietnameseFontGlobals()
        safeLog("Post-init compatibility layer ready (font=" .. resolvedFont .. ")")
    end
end

-- Safe hot-reapply entry point invoked during in-app OTA soft-reboot:
-- refreshes all pure-Lua OTA/update bridges, manifest index, font globals, and toast watcher
-- from THIS freshly loaded `ota_overlay/src_override/native_boot_compat.lua` WITHOUT double-wrapping
-- any C++ tolua++ metatables or Lua stdlib functions.
function M.reapplyOnSoftReboot()
    _G.__INU_NATIVE_CPP__ = true
    _G.__INU_API_BASE__ = DEFAULT_BACKEND_ORIGIN
    _G.__inuResolveVietnameseFont = resolveVietnameseFont
    pcall(installLuaRuntimeShims, true)
    pcall(installResSubdirSearchPaths)
    pcall(installFastModuleSearcher, true)
    pcall(M.installPostInit, true)
    if type(syncVietnameseFontGlobals) == "function" then
        pcall(syncVietnameseFontGlobals)
    end
    safeLog("Re-applied hot-patchable compatibility hooks after in-app soft-reboot")
end

return M
