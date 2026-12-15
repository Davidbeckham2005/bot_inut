--[[
    文件名：CommonBgLayer.lua
	描述：公共的背景layer
	创建人：liaoyuangang
	创建时间：2014.03.11
--]]

local CommonBgLayer = class("CommonBgLayer", function(params)
    return cc.LayerColor:create(params and params.color4B or cc.c4b(0, 0, 0, 0))
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()

_G.__INU_ACTIVE_BG_LAYERS__ = _G.__INU_ACTIVE_BG_LAYERS__ or setmetatable({}, { __mode = "k" })

_G.__INU_APPLY_GLOBAL_UI_SCALE__ = function()
    if _G.currViewHomeObj and type(_G.currViewHomeObj.applyUiIconScale) == "function" then
        pcall(_G.currViewHomeObj.applyUiIconScale, _G.currViewHomeObj)
    end
    for layer, _ in pairs(_G.__INU_ACTIVE_BG_LAYERS__) do
        if layer and not tolua.isnull(layer) and type(layer.applyGlobalUiScale) == "function" then
            pcall(layer.applyGlobalUiScale, layer)
        end
    end
end


--[[
-- params参数说明
    {
        color4B = nil,          -- 带透明度的颜色值
        bgSprite = "",          -- 背景图片名，可默认值
        bgSize = cc.size()      -- 背景图片大小,可以默认为图片大小
        needDealMargin = nil,   -- 是否需要处理黑边，默认为true
        useBgAsParent = false,  -- 是否需要把背景图片当parent(默认为false)
        bgScaleX = nil,         -- X方向的缩放，当为nil时，如果 useBgAsParent 为false，将使用AutoScaleX，如果 useBgAsParent 为ture，将使用 minscale
        bgScaleY = nil,         -- Y方向的缩放，当为nil时，如果 useBgAsParent 为false，将使用AutoScaleY，如果 useBgAsParent 为ture，将使用 minscale
        title = "",             -- 标题(可以是程序字，也可以是图片字的文件名)
        titlePos = ccp(0, 0),   -- 标题显示的位置（可选）
        titleColor = nil,       -- 标题的颜色
        closeBtnImage = "",     -- 关闭按钮的图片
        closeBtnPos = nil,      -- 关闭按钮的位置
        showPlayerAttrs = nil,  -- 需要显示的玩家属性列表，格式为：{ResourcetypeSub1, ResourcetypeSub2, ...}
        -- ====== 回到函数 =====
        returnAction = nil,     -- 返回按钮事件, 默认返回到首页界面
        isEnterAction = nil,    -- 是否需要弹框表现
        enterActionFunc = nil,      -- 弹框表现的回调函数(isEnterAction为空，该字段无效)
    }

-- 子类可以访问的对象
     self.mBgSize： 背景图片的大小
     self.mBgSprite： 背景对象
     self.mTitleSprite：图片形式的Title
     self.mTitleLabel： 程序字形式的Title
     self.mCloseButton：关闭按钮
     self.mPlayerAttrNodes： 显示玩家属性的控件列表，格式为：
     {
        [ResourcetypeSub] = {
            sprite = nil,
            label = nil,
        }
        ....
     }
--]]
local function ensureNodePeer(node)
    if type(node) ~= "userdata" then
        return node
    end
    if tolua and type(tolua.getpeer) == "function" and type(tolua.setpeer) == "function" then
        local ok, peer = pcall(tolua.getpeer, node)
        if not ok or type(peer) ~= "table" then
            peer = {}
            pcall(tolua.setpeer, node, peer)
        end
        return peer
    end
    return nil
end

local function fitBackdrop(sprite, container, isFramedShortBg)
    if not sprite or tolua.isnull(sprite) then return end
    local size = sprite:getContentSize()
    if not size or size.width <= 0 or size.height <= 0 then return end
    local dw, dh = display.width, display.height
    local sx = dw / size.width
    local sy = dh / size.height
    if size.height >= 700 then
        sx = math.max(sx, sy)
        sy = sx
        sprite:setPosition(cc.p(dw * 0.5, dh * 0.5))
        sprite:setScaleX(sx)
        sprite:setScaleY(sy)
    elseif isFramedShortBg and (dw * size.height < dh * size.width) and container and not tolua.isnull(container) then
        -- Narrow screens (iPad 4:3) with framed parchment (e.g. c_25.jpg): match UI container frame
        -- so the top title wood bar aligns cleanly with title & close button; sy_59.jpg fills edges behind.
        local px, py = container:getPosition()
        sprite:setPosition(cc.p(px, py))
        sprite:setScaleX(container:getScaleX())
        sprite:setScaleY(container:getScaleY())
    else
        sprite:setPosition(cc.p(dw * 0.5, dh * 0.5))
        sprite:setScaleX(sx)
        sprite:setScaleY(sy)
    end
end

local function bindBackdrop(container, sprite, isFramedShortBg)
    local target = ensureNodePeer(container)
    if type(target) ~= "table" then return end
    target.setTexture = function(_, ...)
        if not sprite or tolua.isnull(sprite) then return end
        pcall(sprite.setTexture, sprite, ...)
        fitBackdrop(sprite, container, isFramedShortBg)
    end
    target.setTextureRect = function(_, ...)
        if not sprite or tolua.isnull(sprite) then return end
        pcall(sprite.setTextureRect, sprite, ...)
        fitBackdrop(sprite, container, isFramedShortBg)
    end
    for _, name in ipairs({
        "setColor", "setOpacity", "setFlippedX", "setFlippedY", "getTexture", "setGray",
    }) do
        local okFn, method = pcall(function() return sprite[name] end)
        if okFn and type(method) == "function" then
            target[name] = function(_, ...)
                if not sprite or tolua.isnull(sprite) then return nil end
                local okCall, r1, r2 = pcall(method, sprite, ...)
                if okCall then return r1, r2 end
                return nil
            end
        end
    end
end

local function getSceneLayout(bw, bh)
    local dw, dh = display.width, display.height
    local sw = Adapter.SafeAreaWidth or dw
    local cx = Adapter.SafeCx or (dw * 0.5)
    local isOverscan = (bh >= 700)
    local effH = isOverscan and (CONFIG_SCREEN_HEIGHT or 640) or bh

    local top = Adapter.SafeTop or dh
    local bottom = math.min(Adapter.SafeInsetBottom or 0, 8)
    local availH = math.max(1, top - bottom)
    local baseScale = Adapter.MinScale or 1
    local sy = math.min(baseScale, availH / math.max(1, effH))
    local sx = math.min(baseScale, sw / math.max(1, bw), sy)
    if (not isOverscan) and (dw * effH > dh * bw) then
        -- Wide phones (iPhone 19.5:9, Android 20:9): fill Safe Area width cleanly (anti-notch preserved,
        -- no squeezed narrow box in the middle) while capping aspect ratio gently at 1.15x.
        sx = math.min(sw / math.max(1, bw), sy * 1.15)
        return sx, sy, cc.p(cx, (top + bottom) * 0.5)
    end
    return sx, sx, cc.p(cx, (top + bottom) * 0.5)
end

function CommonBgLayer:ctor(params)
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    -- 处理默认值
    if not params then params = {} end
    if params.bgSprite and params.bgSprite == "" then
        params.useBgAsParent = false
    end
    if params.useBgAsParent == nil then
        params.useBgAsParent = params.bgScaleX == params.bgScaleY
    end
    local bgScaleX = params.bgScaleX or params.useBgAsParent and (Adapter.SafeMinScale or Adapter.MinScale) or (Adapter.FullScaleX or Adapter.AutoScaleX)
    local bgScaleY = params.bgScaleY or params.useBgAsParent and (Adapter.SafeMinScale or Adapter.MinScale) or (Adapter.FullScaleY or Adapter.AutoScaleY)
    if params.bgSprite == nil then
        params.bgSprite = "c_25.jpg"
    end
    if params.closeBtnImage == nil then
        params.closeBtnImage = "c_15.png"
    end
    self.mShowPlayerAttrs = params.showPlayerAttrs and clone(params.showPlayerAttrs) or nil

    -- 创建背景图
    local useSafeSceneHeader = false
    local useSeparateBackdrop = false
    local tempBgPos = params.useBgAsParent
        and cc.p(Adapter.SafeCx or display.cx, Adapter.SafeCy or display.cy)
        or cc.p(display.cx, display.cy)
    if params.bgSprite ~= "" then
        self.mBgSize = ui.getImageSize(params.bgSprite)

        local tempSprite = cc.Sprite:create(params.bgSprite)
        if params.bgSize and needScale9List[params.bgSprite] then
            tempSprite:setContentSize(params.bgSize)
            self.mBgSize = params.bgSize
        end

        -- Full-screen scenes (Đội c_25.jpg, Túi, Quyết đấu jd_8.jpg, Công Hội gh_47.jpg, Bùa, Sự kiện, ...)
        -- Layer 1: full-bleed backdrop fills 100% edge-to-edge on EVERY device (zero HomeScene leak, zero double borders);
        -- Layer 2: self.mBgSprite dynamically expands to fill the device's OS Safe Area (anti-notch / Dynamic Island / Home bar).
        local bw = (self.mBgSize and self.mBgSize.width) or 0
        local bh = (self.mBgSize and self.mBgSize.height) or 0
        local isBattleOverlay = (params.bgSprite == "zdjs_5.png" or params.bgSprite == "zdjs_6.png")
        local scale9Info = needScale9List[params.bgSprite]
        local isPopupFrame = (scale9Info and scale9Info.originalSize ~= nil)
            or params.bgSprite == "c_36.png"
            or params.bgSprite == "c_37.png"
            or params.bgSprite == "c_42.png"
            or params.bgSprite == "c_43.png"
            or params.bgSprite == "c_64.png"
            or params.bgSprite == "c_139.png"
        local isFullSceneBg = (bw >= 1000) and (bh > 0) and (not isBattleOverlay) and (not isPopupFrame) and (not params.bgScaleX) and (not params.bgScaleY)
        local isFramedShortBg = (params.bgSprite == "c_25.jpg")
        useSeparateBackdrop = isFullSceneBg and (display ~= nil) and (display.width ~= nil) and (display.height ~= nil)
        if not useSeparateBackdrop and not isBattleOverlay and params.useBgAsParent and (not params.bgScaleX) and (not params.bgScaleY) and bw > 0 and bh > 0 then
            -- Popup/dialog frames keep full Adapter.MinScale (100% Web/APK size) whenever they fit inside Safe Area
            local popW = (scale9Info and scale9Info.originalSize and scale9Info.originalSize.width) or bw
            local popH = (scale9Info and scale9Info.originalSize and scale9Info.originalSize.height) or bh
            local fitScale = (Adapter.fitSafeScale and Adapter.fitSafeScale(popW, popH)) or Adapter.MinScale
            bgScaleX = fitScale
            bgScaleY = fitScale
        end
        if useSeparateBackdrop then
            useSafeSceneHeader = true
            bgScaleX, bgScaleY, tempBgPos = getSceneLayout(bw, bh)
            if isFramedShortBg and (display.width * bh < display.height * bw) then
                local edgeBg = cc.Sprite:create("sy_59.jpg")
                if edgeBg then
                    local edgeSz = ui.getImageSize("sy_59.jpg")
                    local edgeScale = (edgeSz and edgeSz.width > 0 and edgeSz.height > 0)
                        and math.max(display.width / edgeSz.width, display.height / edgeSz.height)
                        or ((Adapter.CoverScale or Adapter.AutoScaleY) * 4)
                    edgeBg:setScale(edgeScale)
                    edgeBg:setPosition(cc.p(display.cx, display.cy))
                    self:addChild(edgeBg, 0)
                end
            end
            -- Draw above LayerColor mask (0) and below the UI container (0, added after) so ModalColorLayer/Ctrl.newFrame never leak HomeScene
            self:addChild(tempSprite, 0)
            self._inuBackdropSprite = tempSprite
            self._inuFramedShortBg = isFramedShortBg

            self.mBgSprite = cc.Node:create()
            self.mBgSprite:setContentSize(self.mBgSize)
            self.mBgSprite:setAnchorPoint(cc.p(0.5, 0.5))
            self.mBgSprite:ignoreAnchorPointForPosition(false)
            self.mBgSprite:setPosition(tempBgPos)
            self.mBgSprite:setScaleX(bgScaleX)
            self.mBgSprite:setScaleY(bgScaleY)
            fitBackdrop(tempSprite, self.mBgSprite, isFramedShortBg)
            bindBackdrop(self.mBgSprite, tempSprite, isFramedShortBg)
            self:addChild(self.mBgSprite, 0)
        elseif needScale9List[params.bgSprite] and needScale9List[params.bgSprite].originalSize then
            local tempSize = needScale9List[params.bgSprite].originalSize

            self.mBgSprite = cc.Node:create()
            self.mBgSprite:setContentSize(tempSize)
            self.mBgSprite:setAnchorPoint(cc.p(0.5, 0.5))
            self.mBgSprite:ignoreAnchorPointForPosition(false)
            self.mBgSprite:setPosition(tempBgPos)
            self.mBgSprite:setScaleX(bgScaleX)
            self.mBgSprite:setScaleY(bgScaleY)
            self:addChild(self.mBgSprite)

            self.mBgSprite:addChild(tempSprite)
            local tempOffset = needScale9List[params.bgSprite].offsetCenter
            if tempOffset then
                tempSprite:setPosition(tempSize.width / 2 + tempOffset.x, tempSize.height / 2 + tempOffset.y)
            else
                tempSprite:setPosition(tempSize.width / 2, tempSize.height / 2)
            end
        else
            tempSprite:setPosition(tempBgPos)
            tempSprite:setScaleX(bgScaleX)
            tempSprite:setScaleY(bgScaleY)
            self:addChild(tempSprite)
            self.mBgSprite  = tempSprite
        end
    else
        self.mBgSize =  cc.size(CONFIG_SCREEN_WIDTH, CONFIG_SCREEN_HEIGHT)
    end

    if not useSeparateBackdrop and (params.needDealMargin == nil or params.needDealMargin) then
        local tempBgSprite = cc.Sprite:create("sy_59.jpg")
        local marginBgSize = ui.getImageSize("sy_59.jpg")
        local coverScale = (marginBgSize and marginBgSize.width > 0 and marginBgSize.height > 0)
            and math.max(display.width / marginBgSize.width, display.height / marginBgSize.height)
            or ((Adapter.CoverScale or Adapter.AutoScaleY) * 4)
        tempBgSprite:setScale(coverScale)
        tempBgSprite:setPosition(cc.p(display.cx, display.cy))
        self:addChild(tempBgSprite, -2)
    end

    self._inuSeparateBackdrop = useSeparateBackdrop
    if useSeparateBackdrop and self.mBgSprite and self.mBgSize and display and display.isIOSNative then
        -- Live 180-degree landscape flip protection (Dynamic Island Left <-> Right while scene is open)
        -- Uses an isolated child watcher node so self:stopAllActions() or missing global schedule() can never crash.
        local lastSL = Adapter.SafeLeft or 0
        local lastSR = Adapter.SafeRight or display.width
        local lastSB = Adapter.SafeBottom or 0
        local lastST = Adapter.SafeTop or display.height
        local bwWatch, bhWatch = self.mBgSize.width, self.mBgSize.height
        local framedWatch = self._inuFramedShortBg
        pcall(function()
            local watcher = cc.Node:create()
            self:addChild(watcher, -10)
            local tick = cc.Sequence:create(
                cc.DelayTime:create(0.5),
                cc.CallFunc:create(function()
                    if tolua.isnull(self) or tolua.isnull(self.mBgSprite) then return end
                    if Adapter and type(Adapter.refreshSafeArea) == "function" then
                        Adapter.refreshSafeArea()
                    end
                    local sl = Adapter.SafeLeft or 0
                    local sr = Adapter.SafeRight or display.width
                    local sb = Adapter.SafeBottom or 0
                    local st = Adapter.SafeTop or display.height
                    if math.abs(sl - lastSL) > 1 or math.abs(sr - lastSR) > 1
                        or math.abs(sb - lastSB) > 1 or math.abs(st - lastST) > 1 then
                        lastSL, lastSR, lastSB, lastST = sl, sr, sb, st
                        local sx, sy, pos = getSceneLayout(bwWatch, bhWatch)
                        self.mBgSprite:setScaleX(sx)
                        self.mBgSprite:setScaleY(sy)
                        self.mBgSprite:setPosition(pos)
                        if self._inuBackdropSprite and not tolua.isnull(self._inuBackdropSprite) then
                            fitBackdrop(self._inuBackdropSprite, self.mBgSprite, framedWatch)
                        end
                    end
                end)
            )
            watcher:runAction(cc.RepeatForever:create(tick))
        end)
    end

    if self.mBgSprite and params.useBgAsParent then
        self._inuBaseBgScaleX = bgScaleX
        self._inuBaseBgScaleY = bgScaleY
        self._inuUseBgAsParent = true
        _G.__INU_ACTIVE_BG_LAYERS__[self] = true
        self:applyGlobalUiScale()
    end

    --动作(弹窗效果)
    if params.isEnterAction then
        if params.enterActionFunc then
            self:animation(params.enterActionFunc)
        else
            self:animation()
        end
    end

    local bgTitleInfos = {
        ["c_25.jpg"] = {
            closeOffsetY = 30,   -- -- 关闭与背景顶部的偏移
            closeOffsetX = 40,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 27, -- Title与背景顶部的偏移
            titleAtLeft = true, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFB, 0xC8, 0x23),-- 标题的颜色  cc.c3b(0xFF, 0xFF, 0x00)
        },
        ["c_36.png"] = {
            closeOffsetY = 65,   -- 关闭与背景顶部的偏移
            closeOffsetX = 80,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 90, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        },
        ["c_37.png"] = {
            closeOffsetY = 65,   -- 关闭与背景顶部的偏移
            closeOffsetX = 80,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 90, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        },
        ["c_43.png"] = {
            closeOffsetY = 65,   -- -- 关闭与背景顶部的偏移
            closeOffsetX = 50,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 90, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        },
        ["c_64.png"] = {
            closeOffsetY = 50,   -- 关闭与背景顶部的偏移
            closeOffsetX = 70,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 50, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        },
        ["c_181.png"] = {
            closeOffsetY = 0,   -- 关闭与背景顶部的偏移
            closeOffsetX = 0,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 30, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        },
        ["xzyy_26.png"]= {
            closeOffsetY = 0,   -- 关闭与背景顶部的偏移
            closeOffsetX = 0,   -- 关闭按钮与背景右边的偏移
            closeRate = 1,  -- 关闭按钮与原图的比例
            titleOffsetY = 25, -- Title与背景顶部的偏移
            titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
            titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
        }
    }
    local function getBgTitleInfo()
        if params.bgSprite and params.bgSprite ~= "" and bgTitleInfos[params.bgSprite] then
            return bgTitleInfos[params.bgSprite]
        else
            if self.mBgSize.width < 900 then
                return {
                    closeOffsetY = 30,   -- 关闭与背景顶部的偏移
                    closeOffsetX = 40,   -- 关闭按钮与背景右边的偏移
                    closeRate = 1,  -- 关闭按钮与原图的比例
                    titleOffsetY = 40, -- Title与背景顶部的偏移
                    titleAtLeft = false, -- 标题是否显示在title栏的左边，否则显示在中间
                    titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
                }
            else
                return {
                    closeOffsetY = 30,   -- -- 关闭与背景顶部的偏移
                    closeOffsetX = 40,   -- 关闭按钮与背景右边的偏移
                    closeRate = 1,  -- 关闭按钮与原图的比例
                    titleOffsetY = 27, -- Title与背景顶部的偏移
                    titleAtLeft = true, -- 标题是否显示在title栏的左边，否则显示在中间
                    titleColor = cc.c3b(0xFF, 0xFF, 0xFF) -- 标题的颜色
                }
            end
        end
    end

    -- 获取title栏中所有内容默认的Y坐标 (Layer 2: neo trong vùng Safe Area)
    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeTop = Adapter.SafeTop or display.height
    local headerScale = params.useBgAsParent and 1 or Adapter.MinScale
    local headerScaleY = headerScale
    local headerLeft, headerRight, headerTop, headerCx
    if useSafeSceneHeader then
        local halfW = self.mBgSize.width * bgScaleX / 2
        local halfH = self.mBgSize.height * bgScaleY / 2
        local left = tempBgPos.x - halfW
        local bottom = tempBgPos.y - halfH
        headerLeft = math.max(left, safeLeft)
        headerRight = math.min(tempBgPos.x + halfW, safeRight)
        headerTop = math.min(tempBgPos.y + halfH, safeTop)
        if params.useBgAsParent then
            headerLeft = (headerLeft - left) / bgScaleX
            headerRight = (headerRight - left) / bgScaleX
            headerTop = (headerTop - bottom) / bgScaleY
        end
        headerCx = (headerLeft + headerRight) / 2
    end
    local function getDefTitlePosY()
        local tempInfo = getBgTitleInfo()
        local tempOffset = tempInfo.closeRate < 1 and (tempInfo.titleOffsetY + 2) or tempInfo.titleOffsetY
        if useSafeSceneHeader then
            return headerTop - tempOffset * headerScaleY
        end
        if params.useBgAsParent then
            local tempPosY1 = self.mBgSize.height - tempOffset
            local tempPosY2 = (Adapter.SafeAreaHeight or display.height) / 2 / bgScaleY + self.mBgSize.height / 2 - tempOffset
            return math.min(tempPosY1, tempPosY2)
        else
            local tempPosY1 = tempBgPos.y + (self.mBgSize.height / 2 - tempOffset) * bgScaleY
            local tempPosY2 = safeTop - tempOffset * Adapter.MinScale
            return math.min(tempPosY1, tempPosY2)
        end
    end
    local defTitlePosY = getDefTitlePosY()

    -- 获取标题的位置
    local function getTitlePosAndAnchorPoint()
        if params.titlePos then
            return params.titlePos, cc.p(0.5, 0.5)
        end

        local tempInfo = getBgTitleInfo()
        if useSafeSceneHeader then
            if tempInfo and tempInfo.titleAtLeft then
                return cc.p(headerLeft + 40 * headerScale, defTitlePosY), cc.p(0, 0.5)
            end
            return cc.p(headerCx, defTitlePosY), cc.p(0.5, 0.5)
        end
        if tempInfo and tempInfo.titleAtLeft then
            local tempPosX = params.useBgAsParent and 40 or math.max(safeLeft + 40 * Adapter.MinScale, tempBgPos.x - (self.mBgSize.width / 2 - 40) * bgScaleX)
            return cc.p(tempPosX, defTitlePosY), cc.p(0, 0.5)
        else
            local tempPosX = params.useBgAsParent and (self.mBgSize.width / 2) or (Adapter.SafeCx or tempBgPos.x)
            return cc.p(tempPosX, defTitlePosY), cc.p(0.5, 0.5)
        end
    end

    -- 获取关闭按钮Y坐标
    local function getDefCloseBtnPosY()
        local tempOffset = getBgTitleInfo().closeOffsetY
        if useSafeSceneHeader then
            return headerTop - tempOffset * headerScaleY
        end
        if params.useBgAsParent then
            local tempPosY1 = self.mBgSize.height - tempOffset
            local tempPosY2 = (Adapter.SafeAreaHeight or display.height) / 2 / bgScaleY + self.mBgSize.height / 2 - tempOffset
            return math.min(tempPosY1, tempPosY2)
        else
            local tempPosY1 = tempBgPos.y + (self.mBgSize.height / 2 - tempOffset) * bgScaleY
            local tempPosY2 = safeTop - tempOffset * Adapter.MinScale
            return math.min(tempPosY1, tempPosY2)
        end
    end

    -- 获取关闭按钮的位置
    local function getColseBtnPos()
        if params.closeBtnPos then
            return params.closeBtnPos
        end
        local tempInfo = getBgTitleInfo()
        local offX = (tempInfo and tempInfo.closeOffsetX) or 40
        if useSafeSceneHeader then
            local offY = (tempInfo and tempInfo.closeOffsetY) or 30
            if params.closeBtnImage and params.closeBtnImage ~= "" then
                local csz = ui.getImageSize(params.closeBtnImage)
                if csz and csz.width > 0 and csz.height > 0 then
                    offX = math.max(offX, csz.width * (tempInfo.closeRate or 1) / 2)
                    offY = math.max(offY, csz.height * (tempInfo.closeRate or 1) / 2)
                end
            end
            return cc.p(headerRight - offX * headerScale, headerTop - offY * headerScaleY)
        end
        if params.useBgAsParent then
            return cc.p(self.mBgSize.width - offX, getDefCloseBtnPosY())
        else
            local rawX = tempBgPos.x + (self.mBgSize.width / 2 - offX) * bgScaleX
            local clampedX = math.min(safeRight - offX * Adapter.MinScale, rawX)
            return cc.p(clampedX, getDefCloseBtnPosY())
        end
    end

    --标题
    if params.title then
        local tempPos, anchorPoint = getTitlePosAndAnchorPoint()
        if strIsImageFilename(params.title) then
            self.mTitleSprite = cc.Sprite:create(params.title)
            self.mTitleSprite:setPosition(tempPos)
            self.mTitleSprite:setAnchorPoint(anchorPoint)
            if params.useBgAsParent then
                self.mBgSprite:addChild(self.mTitleSprite, 1)
            else
                self.mTitleSprite:setScale(headerScale)
                self:addChild(self.mTitleSprite, 1)
            end
        else
            local tempInfo = getBgTitleInfo()
            local fontSize = tempInfo.closeRate < 1 and 28 or 30
            self.mTitleLabel = ui.newLabel({
                text = params.title,
                font = _FONT_TITLE,
                size = params.useBgAsParent and fontSize or math.floor(fontSize * headerScale),
                color = params.titleColor or tempInfo.titleColor,
                needOutLine = true,
                x = tempPos.x,
                y = tempPos.y,
                align = ui.TEXT_ALIGN_LEFT,

            })
            self.mTitleLabel:setAnchorPoint(anchorPoint)
            if params.useBgAsParent then
                self.mBgSprite:addChild(self.mTitleLabel, 1)
            else
                self:addChild(self.mTitleLabel, 1)
            end
        end
    end

    --关闭按钮
    if params.closeBtnImage and params.closeBtnImage ~= "" then
        --关闭按钮事件处理
        local function closeButtonTouchDownAction()
            if params.returnAction then
                params.returnAction(self)
            else
                cc.Director:getInstance():popScene()
            end
        end
        local tempInfo = getBgTitleInfo()
        self.mCloseButton = ui.newButton({
            normalImage = params.closeBtnImage,
            scale = params.useBgAsParent and tempInfo.closeRate or headerScale * tempInfo.closeRate,
            position = getColseBtnPos(),
            clickAudio = "sound_dianji2.mp3",
            clickAction = closeButtonTouchDownAction,
        })
        if params.useBgAsParent then
            self.mBgSprite:addChild(self.mCloseButton, 3)
        else
            self:addChild(self.mCloseButton, 2)
        end
    end

    -- Title位置显示玩家属性
    self.mPlayerAttrNodes = {}  -- 显示玩家属性的控件列表，其中每项包含 label 和 sprite
    if params.showPlayerAttrs then
        local closeBtnPos = getColseBtnPos()
        local posScaleX = params.useBgAsParent and 1 or (useSafeSceneHeader and headerScale or bgScaleX)
        local startPosX = closeBtnPos.x - 50 * posScaleX
        for index = 1, #params.showPlayerAttrs do
            local tempPosX = startPosX - index * 160 * posScaleX
            local imgStr = GetPlayerAttrImage(params.showPlayerAttrs[index])
            local nameStr = ResourcetypeSubName[params.showPlayerAttrs[index]]
            local tempValue = NetworkResData:getPlayerAttr(params.showPlayerAttrs[index])

            self.mPlayerAttrNodes[params.showPlayerAttrs[index]] = {}
            if (strIsImageFilename(imgStr)) then
                local tempSprite, tempLabel = ui.createLabelWithBg({
                    bgFilename  = imgStr,
                    labelStr    = NumberToBigUnit(tempValue),
                    fontSize    = 24,
                    fontName    = _FONT_PANGWA,
                    alignType   = ui.TEXT_ALIGN_LEFT,
                    offsetRate  = 1,
                    needOutLine = true,
                })
                tempSprite:setPosition(cc.p(tempPosX, defTitlePosY))

                -- 如果是钻石，添加闪光效果
                if params.showPlayerAttrs[index] == ResourcetypeSub.eDiamond then
                    local starEffect
                    starEffect =  ui.newEffect({
                        parent = tempSprite,
                        effectName = "effect_ui_zuanshisanguang",
                        position = cc.p(20, 20),
                        loop = false,
                        endRelease = false,
                        completeListener = function()
                            SkeletonAnimation.action({skeleton = starEffect, action = "animation", })
                        end
                    })
                end

                if params.useBgAsParent then
                    self.mBgSprite:addChild(tempSprite, 1)
                else
                    tempSprite:setScale(headerScale)
                    self:addChild(tempSprite, 1)
                end
                self.mPlayerAttrNodes[params.showPlayerAttrs[index]].sprite = tempSprite
                self.mPlayerAttrNodes[params.showPlayerAttrs[index]].label = tempLabel
            elseif (nameStr ~= "") then
                local tempLabel = ui.newLabel({
                    text = string.format("%s: %s", nameStr, tempValue or ""),
                    font = _FONT_DEFAULT,
                    size = math.floor(28 * headerScale),
                    color = ColorList.ccWhite,
                    needShadow = true,                  -- 是否需要阴影
                    x = tempPosX,
                    y = defTitlePosY,
                    align = ui.TEXT_ALIGN_LEFT,
                })
                if params.useBgAsParent then
                    self.mBgSprite:addChild(tempLabel, 1)
                else
                    self:addChild(tempLabel, 1)
                end
                self.mPlayerAttrNodes[params.showPlayerAttrs[index]].label = tempLabel
            end
        end
    end
end

--- Áp dụng Cỡ Giao Diện toàn app (85% / 100% / 112%) cho mọi màn hình & popup dùng CommonBgLayer
function CommonBgLayer:applyGlobalUiScale()
    if self._inuSeparateBackdrop then
        return
    end
    if not self._inuUseBgAsParent or not self.mBgSprite or tolua.isnull(self.mBgSprite) then
        return
    end
    local uiScale = 1.0
    if LocalData and type(LocalData.getUiIconScale) == "function" then
        uiScale = tonumber(LocalData:getUiIconScale()) or 1.0
    end
    local baseX = self._inuBaseBgScaleX or Adapter.MinScale or 1.0
    local baseY = self._inuBaseBgScaleY or Adapter.MinScale or 1.0
    local bw = (self.mBgSize and self.mBgSize.width) or CONFIG_SCREEN_WIDTH or 1136
    local bh = (self.mBgSize and self.mBgSize.height) or CONFIG_SCREEN_HEIGHT or 640
    local isFullScreen = (bw >= 1000 or bh >= 600)
    local eff = uiScale
    if isFullScreen then
        -- Màn hình full-size (1136x640 như Rèn, Tầm Bảo, Túi, Tướng) luôn giữ 100% tràn app, không thu thành khung viền đen
        eff = 1.0
    elseif uiScale > 1.0 and display and display.width and display.height then
        local maxFitX = (display.width * 0.96) / math.max(1, bw * baseX)
        local maxFitY = (display.height * 0.96) / math.max(1, bh * baseY)
        eff = math.min(uiScale, maxFitX, maxFitY)
    end
    self.mBgSprite:setScaleX(baseX * eff)
    self.mBgSprite:setScaleY(baseY * eff)
end

--- 获取背景图片对象
function CommonBgLayer:getBackgroundSprite()
    return self.mBgSprite
end

--- 刷新玩家属性显示
--[[
--  params传入一个表, 如果在参数表中没有找到对应类型的显示字符串，则会从缓存的player信息中获取显示数据。
    {
        [ResourcetypeSub] = “自定义显示内容”，
        ...
    }
 ]]
function CommonBgLayer:refreshPlayerAttrs(params)
    if not self.mShowPlayerAttrs then
        --print("CommonBgLayer:refreshPlayerAttrs 创建该对象时没有传入 showPlayerAttrs 参数")
        return
    end
    for index = 1, #self.mShowPlayerAttrs do
        local tempType = self.mShowPlayerAttrs[index]
        if self.mPlayerAttrNodes[tempType] and self.mPlayerAttrNodes[tempType].label then
            local tempValue = params and params[tempType] or NumberToBigUnit(NetworkResData:getPlayerAttr(tempType))
            local imgStr = GetPlayerAttrImage(tempType)
            local viewStr = ""
            if strIsImageFilename(imgStr) then
                viewStr = tempValue
            else
                local nameStr = ResourcetypeSubName[tempType]
                viewStr = string.format("%s: %s", nameStr, tempValue)
            end
            self.mPlayerAttrNodes[tempType].label:setString(viewStr)
        end
    end
end

--- 动画效果
--[[
--onAnimationEnd:动作执行后的回调函数
-- ]]
function CommonBgLayer:animation(onAnimationEnd)
    if not self.mBgSprite or tolua.isnull(self.mBgSprite) then
        if onAnimationEnd then onAnimationEnd(self) end
        return
    end
    --获取物品需要添加动画效果
    local scaleX = self.mBgSprite:getScaleX()
    local scaleY = self.mBgSprite:getScaleY()
    self.mBgSprite:setScale(0)
    local a1 = cc.ScaleTo:create(0.2, scaleX, scaleY)
--    a1 = cc.EaseElasticOut:create(a1)
    local a2 = cc.CallFunc:create(function( ... )
    -- body
        if onAnimationEnd then
            onAnimationEnd(self)
        end
    end)
    self.mBgSprite:runAction(cc.Sequence:create(a1,a2))
end

return CommonBgLayer
