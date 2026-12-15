--[[
文件名：Adapter.lua
描述：界面自适应辅助对象。
创建人：liaoyuangang
创建时间：2014.03.10
-- ]]

-- 定义全局访问地址
Adapter = {}

function Adapter.init()
    require("Common.Display")
    -- 计算缩放比例
    local scaleX = display.width / CONFIG_SCREEN_WIDTH
    local scaleY = display.height / CONFIG_SCREEN_HEIGHT
    local minScale = ((scaleX>scaleY) and scaleY) or scaleX

    CCLog("# new display.width            = %0.2f", display.width)
    CCLog("# new display.height           = %0.2f", display.height)
    CCLog("# new display.cx               = %0.2f", display.cx)
    CCLog("# new display.cy               = %0.2f", display.cy)
    CCLog("# new display.left             = %0.2f", display.left)
    CCLog("# new display.right            = %0.2f", display.right)
    CCLog("# new display.top              = %0.2f", display.top)
    CCLog("# new display.bottom           = %0.2f", display.bottom)
    CCLog("# new display.c_left           = %0.2f", display.c_left)
    CCLog("# new display.c_right          = %0.2f", display.c_right)
    CCLog("# new display.c_top            = %0.2f", display.c_top)
    CCLog("# new display.c_bottom         = %0.2f", display.c_bottom)
    CCLog("# Adapter scaleX = %0.2f, scaleY = %0.2f, minScale = %0.2f", scaleX, scaleY, minScale)
    CCLog("# ")

    -- set scale (Layer 1: full viewport)
    Adapter.AutoScaleX = scaleX
    Adapter.WidthScale = scaleX
    Adapter.AutoScaleY = scaleY
    Adapter.HeightScale = scaleY
    Adapter.MinScale = minScale
    Adapter.FullWidth = display.width
    Adapter.FullHeight = display.height
    Adapter.FullScaleX = scaleX
    Adapter.FullScaleY = scaleY
    Adapter.CoverScale = (scaleX > scaleY) and scaleX or scaleY

    Adapter.refreshSafeArea()
end

-- Query OS-reported Safe Area (iOS UIKit safeAreaInsets via Director:getSafeAreaRect(),
-- or Web/PWA/Capacitor CSS env(safe-area-inset-*)) with zero hardcoded device constants.
function Adapter.refreshSafeArea()
    local dw = (display and tonumber(display.width)) or CONFIG_SCREEN_WIDTH or 1136
    local dh = (display and tonumber(display.height)) or CONFIG_SCREEN_HEIGHT or 640
    local sx, sy, sw, sh = 0, 0, dw, dh

    local okRect, r = pcall(function()
        local dir = cc and cc.Director and cc.Director:getInstance()
        if dir and type(dir.getSafeAreaRect) == "function" then
            return dir:getSafeAreaRect()
        end
        if type(_G.__native_dir_get_safe_area_rect) == "function" then
            return _G.__native_dir_get_safe_area_rect()
        end
        if type(_G.__INU_WEB_SAFE_AREA__) == "table" then
            return _G.__INU_WEB_SAFE_AREA__
        end
        return nil
    end)

    if okRect and type(r) == "table" then
        local rx = tonumber(r.x or (r.origin and r.origin.x))
        local ry = tonumber(r.y or (r.origin and r.origin.y))
        local rw = tonumber(r.width or (r.size and r.size.width))
        local rh = tonumber(r.height or (r.size and r.size.height))
        if rx and ry and rw and rh and rw > 0 and rh > 0 then
            local left, bottom = math.max(0, rx), math.max(0, ry)
            local right, top = math.min(dw, rx + rw), math.min(dh, ry + rh)
            -- iOS UIKit pads extra air beyond the physical Dynamic Island / notch pill (~78 units vs 96);
            -- trim excess padding (>60 game units) so HUD & scenes stay 100% clear of the island
            -- without leaving oversized empty side margins compared to Web & Android APK.
            if display and display.isIOSNative then
                local insetL = left
                local insetR = math.max(0, dw - right)
                if insetL > 60 then
                    left = math.max(52, insetL - 20)
                end
                if insetR > 60 then
                    right = dw - math.max(52, insetR - 20)
                end
            end
            if right - left > 100 and top - bottom > 100 then
                sx, sy, sw, sh = left, bottom, right - left, top - bottom
            end
        end
    end

    Adapter.SafeLeft = sx
    Adapter.SafeBottom = sy
    Adapter.SafeRight = sx + sw
    Adapter.SafeTop = sy + sh
    Adapter.SafeAreaWidth = sw
    Adapter.SafeAreaHeight = sh
    Adapter.SafeCx = sx + sw * 0.5
    Adapter.SafeCy = sy + sh * 0.5
    Adapter.SafeInsetLeft = sx
    Adapter.SafeInsetRight = math.max(0, dw - (sx + sw))
    Adapter.SafeInsetBottom = sy
    Adapter.SafeInsetTop = math.max(0, dh - (sy + sh))
    Adapter.SafeScaleX = sw / (CONFIG_SCREEN_WIDTH or 1136)
    Adapter.SafeScaleY = sh / (CONFIG_SCREEN_HEIGHT or 640)
    Adapter.SafeMinScale = math.min(Adapter.SafeScaleX, Adapter.SafeScaleY)
    Adapter.SafeRect = cc.rect(sx, sy, sw, sh)
end

-- Uniform 1:1 scale for panels/popups/containers of design size (w x h):
-- Keeps full Adapter.MinScale (100% Web/APK parity) whenever it fits inside Safe Area,
-- and only shrinks uniformly if the panel exceeds Safe Area bounds.
function Adapter.fitSafeScale(w, h)
    local base = Adapter.MinScale or 1
    local sw = Adapter.SafeAreaWidth or (display and display.width) or CONFIG_SCREEN_WIDTH or 1136
    local sh = Adapter.SafeAreaHeight or (display and display.height) or CONFIG_SCREEN_HEIGHT or 640
    local sx = (w and w > 0) and (sw / w) or base
    local sy = (h and h > 0) and (sh / h) or base
    return math.min(base, sx, sy)
end

-- Layer 2: Safe Area positioning & sizing helpers (for interactive HUD & edge content)
function Adapter.SafePosX(xpos)
    return (Adapter.SafeLeft or 0) + xpos * (Adapter.SafeScaleX or Adapter.AutoScaleX)
end

function Adapter.SafePosY(ypos)
    return (Adapter.SafeBottom or 0) + ypos * (Adapter.SafeScaleY or Adapter.AutoScaleY)
end

function Adapter.SafePos(x, y)
    return cc.p(Adapter.SafePosX(x), Adapter.SafePosY(y))
end

function Adapter.SafeWidth(w)
    return w * (Adapter.SafeScaleX or Adapter.AutoScaleX)
end

function Adapter.SafeHeight(h)
    return h * (Adapter.SafeScaleY or Adapter.AutoScaleY)
end

function Adapter.SafeSize(width, height)
    return cc.size(Adapter.SafeWidth(width), Adapter.SafeHeight(height))
end

-- auto pos
function Adapter.AutoPosX(xpos)
    return xpos * Adapter.AutoScaleX
end
Adapter.AutoWidth = Adapter.AutoPosX

function Adapter.AutoPosY(ypos)
    return ypos * Adapter.AutoScaleY
end
Adapter.AutoHeight = Adapter.AutoPosY

function Adapter.AutoPos(x, y)
    return cc.p(x * Adapter.AutoScaleX, y * Adapter.AutoScaleY)
end
function Adapter.AutoSize(width, height)
    return cc.size(width * Adapter.AutoScaleX, height * Adapter.AutoScaleY)
end

-- AutoRect
function Adapter.AutoRect(x, y, width, height)
    return cc.rect(x * Adapter.AutoScaleX, y * Adapter.AutoScaleY, width * Adapter.AutoScaleX, height * Adapter.AutoScaleY)
end

-- min pos
function Adapter.MinPosX(xpos)
    return xpos * Adapter.MinScale
end
Adapter.MinWidth = Adapter.MinPosX

function Adapter.MinPosY(ypos)
    return ypos * Adapter.MinScale
end
Adapter.MinHeight = Adapter.MinPosY

function Adapter.MinPos(x, y)
    return cc.p(x * Adapter.MinScale, y * Adapter.MinScale)
end
function Adapter.MinSize(width, height)
    return cc.size(width * Adapter.MinScale, height * Adapter.MinScale)
end

function Adapter.MinRect(x, y, width, height)
    return cc.rect(x * Adapter.MinScale, y * Adapter.MinScale, width * Adapter.MinScale, height * Adapter.MinScale)
end

-- width pos
function Adapter.WidthPos(x, y)
    return cc.p(x * Adapter.AutoScaleX, y * Adapter.AutoScaleX)
end
function Adapter.WidthSize(width, height)
    return cc.size(width * Adapter.AutoScaleX, height * Adapter.AutoScaleX)
end

-- height pos
function Adapter.HCellPos(x, y)
    return cc.p(x * Adapter.AutoScaleY, y * Adapter.AutoScaleY)
end
function Adapter.HCellSize(width, height)
    return cc.size(width * Adapter.AutoScaleY, height * Adapter.AutoScaleY)
end

--- 字体
_FONT_PANGWA    = "UTMCAFETA.ttf"   -- 方正胖娃简体
_FONT_LiSHU     = "UTMCAFETA.ttf"           -- 隶书
_FONT_NUMBER    = "UTMCAFETA.ttf"          -- 数字字体
_FONT_MINILISHU = "UTMCAFETA.ttf"
_FONT_FZWBJW = "UTMCAFETA.ttf"
_FONT_FZY3JW = "UTMCAFETA.ttf"
_FONT_FZZY_GBK = "UTMCAFETA.ttf"
_FONT_HELVETICA = _FONT_FZZY_GBK -- "Helvetica"           -- 黑体


_FONT_DEFAULT   = _FONT_FZZY_GBK       -- 描述默认的字体
_FONT_BUTTON    = _FONT_PANGWA          -- 按钮的默认字体
_FONT_TITLE     = _FONT_PANGWA          -- 标题的默认字体

_FONT_LiSHU     = _FONT_DEFAULT

function Adapter.FontSize(size)
    return size * Adapter.MinScale
end

--- 消除node的父控件在X和Y方向不同缩放比例，导致node的显示变形问题，该函数需要在node有父控件后调用
--[[
-- 参数
node: 需要处理的控件
scaleX: node控件X方向本来需要缩放的比例, 默认为1
scaleY: node控件Y方向本来需要缩放的比例, 默认为1
-- 返回值
第一个返回值：node没有处理前X方向缩放比例
第二个返回值：node没有处理前Y方向缩放比例
]]
function Adapter.AbsScale(node, scaleX, scaleY)
    if (not node) then
        return
    end
    local tempScaleX, tempScaleY = 1, 1
    local tempNode = node
    while tempNode do
        tempScaleX = tempScaleX * tempNode:getScaleX()
        tempScaleY = tempScaleY * tempNode:getScaleY()
        tempNode = tempNode:getParent()
    end
    node:setScaleX((scaleX or 1) / tempScaleX)
    node:setScaleY((scaleY or 1) / tempScaleY)
    return tempScaleX, tempScaleY
end

--- 消除node的父控件在X和Y方向不同缩放比例，导致node的显示变形问题，该函数需要在node有父控件后调用
--[[
-- 参数
node: 需要处理的控件
minScale: node控件本来需要缩放的比例, 默认为 Adapter.MinScale
-- 返回值
第一个返回值：node没有处理前X方向缩放比例
第二个返回值：node没有处理前Y方向缩放比例
]]
function Adapter.MinAbsScale(node, minScale)
    if (not node) then
        return
    end
    return Adapter.AbsScale(node, minScale or Adapter.MinScale, minScale or Adapter.MinScale)
end

-- 获取控件的绝对缩放比例
--[[
-- 返回值
第一个返回值：node X方向缩放比例
第二个返回值：node Y方向缩放比例
]]
function Adapter.getNodeAbsScale(node)
    local tempScaleX, tempScaleY = 1, 1
    local tempNode = node
    while tempNode do
        tempScaleX = tempScaleX * tempNode:getScaleX()
        tempScaleY = tempScaleY * tempNode:getScaleY()
        tempNode = tempNode:getParent()
    end
    return tempScaleX, tempScaleY
end

-- 游戏背景音乐
_IDLE_GAME_MUSIC = "media/idlebackground.mp3"

-- 最大数值
math.max_num = 2147483647

-- 常用颜色的定义
ColorList = {
    black   = "{000000}", -- 黑
    white   = "{FFFFFF}",    -- 白
    green   = "{00FF00}",     -- 绿
    blue    = "{00ECFF}",     -- 蓝
    purple  = "{F100FF}",     -- 紫
    oranger = "{FF8800}",     -- 橙
    pink = "{FF99FF}", -- 粉色
    red     = "{FF0000}",     -- 红
    gold    = "{FBFE00}",     -- 金
    gray    = "{808080}",     -- 灰色

    btnText         = "{EFC34D}",    -- 按钮颜色
    btnSelText      = "{FFD780}",    -- 按钮选中颜色
    btnNotSelText   = "{EEDAAE}",    -- 按钮未选中颜色
    labelText       = "{FAF4E0}",    -- 描述文字颜色
    outline         = "{000000}",    -- 描边的颜色

    --- ====================================

    ccBlack = cc.c3b(0x00, 0x00, 0x00),   -- 黑
    ccWhite = cc.c3b(0xFF, 0xFF, 0xFF),   -- 白
    ccGreen = cc.c3b(0x00, 0xFF, 0x55),   -- 绿
    ccBlue  = cc.c3b(0x00, 0xEC, 0xFF),   -- 蓝
    ccPurple= cc.c3b(0xF1, 0x00, 0xFF),   -- 紫
    ccOranger = cc.c3b(0xFF, 0x88, 0x00), -- 橙
    ccPink  = cc.c3b(0xFF, 0x99, 0xFF), -- 粉
    ccRed   = cc.c3b(0xFF, 0x00, 0x00),   -- 红
    ccGold  = cc.c3b(0xFB, 0xFE, 0x00),   -- 金
    ccGray  = cc.c3b(0x80, 0x80, 0x80),   -- 灰色

    ccBtnText       = cc.c3b(0xFF, 0xFF, 0xFF),--cc.c3b(0xEF, 0xC3, 0x4D),  -- 按钮颜色
    ccBtnSelText    = cc.c3b(0xFF, 0xD7, 0x80),  -- 按钮选中颜色
    ccBtnNotSelText = cc.c3b(0xEE, 0xDA, 0xAE),  -- 按钮未选中颜色
    ccLabelText     = cc.c3b(0xFA, 0xF4, 0xE0),  -- 描述文字颜色

    ccOutline       = cc.c4b(0, 0, 0, 255),  -- 描边的颜色
    ccShadow        = cc.c4b(0, 0, 0, 255),  -- 阴影的颜色
}


-- 游戏内ZOrder定义值
DefaultZOrder = {
    eMsgBox = 126,  -- 提示框显示层级
    eMax = 127,     -- 最大值，网络等待显示
}

Adapter.init() -- 在require该文件时就初始化
