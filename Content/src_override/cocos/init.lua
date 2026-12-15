--[[
    src_override/cocos/init.lua
    Axmol 2.x-safe replacement for legacy Cocos2d-x 3.x `src/cocos/init.lua`.
    Prevents fatal startup crashes on Windows, Android, and iOS when legacy
    `Deprecated*.lua` files try to index removed Cocos2d-x 3.x classes
    (cc.ShaderCache, CCControl, CCTableView, CCScrollView, WebSocket, gl.*).
--]]

local function safeLog(msg)
    if type(_G.release_print) == "function" then
        pcall(_G.release_print, "[InuCocosInit] " .. tostring(msg))
    elseif type(_G.print) == "function" then
        pcall(_G.print, "[InuCocosInit] " .. tostring(msg))
    end
end

local function safeRequire(modName)
    local ok, res = pcall(require, modName)
    if not ok then
        safeLog("Skipped/non-fatal module '" .. tostring(modName) .. "': " .. tostring(res))
        return nil
    end
    return res
end

-- Ensure namespaces exist before any legacy Cocos2d-x 3.x script touches them
_G.cc   = _G.cc   or {}
_G.ccui = _G.ccui or {}
_G.ccs  = _G.ccs  or {}
_G.ccexp = _G.ccexp or {}
_G.sp   = _G.sp   or {}
_G.gl   = _G.gl   or {}

-- Seed safe fallback tables for Cocos2d-x 3.x classes removed or renamed in Axmol 2.x
-- so Deprecated*Func.lua / Deprecated*Class.lua never crash on nil indexing.
local ccFallbacks = {
    "ShaderCache", "GLProgram", "GLProgramCache", "GLProgramState",
    "Control", "ControlButton", "ScrollView", "TableView", "TableViewCell",
    "Scale9Sprite", "EditBox", "AssetsManager", "AssetsManagerEx",
    "WebSocket", "SimpleAudioEngine", "TextureCache", "SpriteFrameCache",
    "AnimationCache", "FileUtils", "UserDefault", "Director", "Application",
    "Node", "Layer", "LayerColor", "LayerGradient", "LayerMultiplex",
    "Scene", "Sprite", "Label", "MenuItemFont", "DrawNode",
    "ParticleSystemQuad", "RenderTexture", "ClippingNode", "ProgressTimer",
    "ActionManager", "EventDispatcher", "Configuration",
}
for _, name in ipairs(ccFallbacks) do
    if _G.cc[name] == nil then
        _G.cc[name] = {}
    end
end

local ccuiFallbacks = {
    "Widget", "Layout", "Text", "TextAtlas", "TextBMFont", "Button",
    "ImageView", "LoadingBar", "Slider", "CheckBox", "TextField",
    "ScrollView", "ListView", "PageView", "RichText", "Scale9Sprite", "EditBox",
}
for _, name in ipairs(ccuiFallbacks) do
    if _G.ccui[name] == nil then
        _G.ccui[name] = {}
    end
end

local globalClassFallbacks = {
    CCDirector = _G.cc.Director,
    CCApplication = _G.cc.Application,
    CCTextureCache = _G.cc.TextureCache,
    CCFileUtils = _G.cc.FileUtils,
    CCUserDefault = _G.cc.UserDefault,
    CCShaderCache = _G.cc.ShaderCache,
    CCGLProgram = _G.cc.GLProgram,
    CCControl = _G.cc.Control,
    CCTableView = _G.cc.TableView,
    CCScrollView = _G.cc.ScrollView,
    WebSocket = _G.cc.WebSocket,
    SimpleAudioEngine = _G.cc.SimpleAudioEngine,
}
for gName, fallbackTbl in pairs(globalClassFallbacks) do
    if _G[gName] == nil then
        _G[gName] = fallbackTbl or {}
    end
end

for _, gName in ipairs({
    "CCTileMapAtlas", "CCTMXLayer", "CCTMXTiledMap", "CCTMXMapInfo", "CCTMXObjectGroup",
    "CCRenderTexture", "CCMenuItemToggle", "CCMenuItemLabel", "CCMenuItemSprite", "CCMenuItemFont",
    "CCMenu", "CCProgressTimer", "CCParticleSystemQuad", "CCClippingNode", "CCDrawNode",
}) do
    if _G[gName] == nil then
        local short = gName:gsub("^CC", "")
        _G[gName] = (_G.cc and _G.cc[short]) or {}
    end
end

-- Core Cocos2d-x Lua runtime modules
safeRequire("cocos.cocos2d.Cocos2d")
safeRequire("cocos.cocos2d.Cocos2dConstants")
safeRequire("cocos.cocos2d.extern")
-- Clamp schedule(node, cb, 0) to 1/60s so Axmol 2.x RepeatForever never stalls with fmodf(diff, 0.0f) == NaN
if type(_G.schedule) == "function" and not _G.__INU_SCHEDULE_CLAMPED__ then
    _G.__INU_SCHEDULE_CLAMPED__ = true
    local _origSchedule = _G.schedule
    _G.schedule = function(node, callback, delay)
        local d = tonumber(delay) or 0
        if d <= 0 then d = 1 / 60 end
        return _origSchedule(node, callback, d)
    end
end
safeRequire("cocos.cocos2d.bitExtend")
safeRequire("cocos.cocos2d.DrawPrimitives")
safeRequire("cocos.cocos2d.json")

-- OpenGL constants & compat
safeRequire("cocos.cocos2d.Opengl")
safeRequire("cocos.cocos2d.OpenglConstants")

-- AudioEngine wrapper
safeRequire("cocos.cocosdenshion.AudioEngine")

-- UI / Extension / Network / Spine constants
safeRequire("cocos.ui.GuiConstants")
safeRequire("cocos.ui.experimentalUIConstants")
safeRequire("cocos.extension.ExtensionConstants")
safeRequire("cocos.network.NetworkConstants")
safeRequire("cocos.spine.SpineConstants")

if CC_USE_DEPRECATED_API then
    safeRequire("cocos.cocos2d.DeprecatedCocos2dClass")
    safeRequire("cocos.cocos2d.DeprecatedCocos2dEnum")
    safeRequire("cocos.cocos2d.DeprecatedCocos2dFunc")
    safeRequire("cocos.cocos2d.DeprecatedOpenglEnum")

    safeRequire("cocos.cocosdenshion.DeprecatedCocosDenshionClass")
    safeRequire("cocos.cocosdenshion.DeprecatedCocosDenshionFunc")

    safeRequire("cocos.extension.DeprecatedExtensionClass")
    safeRequire("cocos.extension.DeprecatedExtensionEnum")
    safeRequire("cocos.extension.DeprecatedExtensionFunc")

    safeRequire("cocos.network.DeprecatedNetworkClass")
    safeRequire("cocos.network.DeprecatedNetworkEnum")
    safeRequire("cocos.network.DeprecatedNetworkFunc")

    safeRequire("cocos.ui.DeprecatedUIEnum")
    safeRequire("cocos.ui.DeprecatedUIFunc")
end
