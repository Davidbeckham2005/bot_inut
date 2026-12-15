--[[
    文件名：StartPageBgLayer
	描述：开始页面背景和特效页面
	创建人：liaoyuangang
	创建时间：2014.12.03
-- ]]

local StartPageBgLayer = class("WaitingLayer", function()
    return cc.Layer:create()
end)

require("ComBattle.SkeletonAnimation")

-- 萤火虫运动路线
local function getBezierAction(pos, width, height, timeScale)
    local diffHeight = 500
    local diffx1 = math.random(-width*0.2, diffHeight * 0.2)
    local diffy1 = math.random(-width*0.2, diffHeight * 0.2)

    local diffx2 = math.random(-width*0.2, diffHeight * 0.2)
    local diffy2 = math.random(-width*0.2, diffHeight * 0.2)

    local diffx3 = math.random(-width*0.2, diffHeight * 0.2)
    local diffy3 = math.random(-width*0.2, diffHeight * 0.2)

    local bezierConfig1 = {
        cc.p(width * 0.9 + diffx1 + pos.x, height * 0.4 + diffy1 + pos.y),
        cc.p(width * 0.9 + diffx2 + pos.x, height * 0.8 + diffy2 + pos.y),
        cc.p(width * 0.5 + diffx3 + pos.x, height * 0.8 + diffy3 + pos.y)
    }
    local bezierConfig2 = {
        cc.p(width * 0.1 + diffx1 + pos.x, height * 0.8 + diffy1 + pos.y),
        cc.p(width * 0.1 + diffx2 + pos.x, height * 0.4 + diffy2 + pos.y),
        cc.p(width * 0.5 + diffx3 + pos.x, height * 0.4 + diffy3 + pos.y)
    }
    local bezier1 = cc.BezierTo:create(9 * timeScale, bezierConfig1)
    local bezier2 = cc.BezierTo:create(5 * timeScale, bezierConfig2)
    local bezier = cc.Sequence:create(bezier1, bezier2)

    return bezier
end

-- 是否是登陆界面

function StartPageBgLayer:ctor(isLogin)
    -- 后面需要根据平台显示一张背景
    local tempBackImage = IPlatform:getInstance():getConfigItem("LoginBackImage")
    if tempBackImage ~= "" then
        local tempSprite = ui.newSprite(tempBackImage)
        
        local maxScale = ((Adapter.AutoScaleX > Adapter.AutoScaleY) and Adapter.AutoScaleX) or Adapter.AutoScaleY
        tempSprite:setScale(maxScale)
        tempSprite:setPosition(cc.p(display.cx, display.cy))
        self:addChild(tempSprite)
    else
        self:createDefaultBg()
    end

    -- 健康游戏公告,登陆和进入游戏的时候,坐标有差异
    self:createGameAdvice(isLogin)

    -- 版署要求添加的东西
    --self:createGameInfo()
end

function StartPageBgLayer:createDefaultBg( ... )
    local tempBgSprite = ui.newScale9Sprite("sy_59.jpg")
    tempBgSprite:setContentSize(display.size)
    tempBgSprite:setPosition(cc.p(display.cx, display.cy))
    self:addChild(tempBgSprite)

    -- 底色
    local bgSprite1 = cc.Sprite:create("map/changjing_youxidenglujiemian_dise.jpg")
    bgSprite1:setPosition(cc.p(display.cx, display.cy))
    bgSprite1:setScaleX(math.max(Adapter.WidthScale, Adapter.HeightScale))
    bgSprite1:setScaleY(Adapter.HeightScale)
    self:addChild(bgSprite1)

    -- cloud
    local bgSpriteCloud = ScrollSprite:create(16, 0, "map/changjing_youxidenglujiemian_yun.png")
    bgSpriteCloud:setAnchorPoint(cc.p(0.5, 1))
    bgSpriteCloud:setScale(Adapter.WidthScale)
    bgSpriteCloud:setPosition(cc.p(display.cx, display.top))
    self:addChild(bgSpriteCloud)

    -- 背景图
    local bgEffect =  SkeletonAnimation.create({file = "map/changjing_youxidenglujiemian_bg" , parent = self ,
        position = cc.p(display.cx, display.cy), scale = Adapter.WidthScale})

    SkeletonAnimation.action({skeleton = bgEffect , action = "animation", loop = true})

    -- 萤火虫1
    local bgEffectYingHuoChong1 =  SkeletonAnimation.create({file = "map/changjing_youxidenglujiemian" , parent = self ,
        position = cc.p(0, display.cy), scale = Adapter.WidthScale})

    SkeletonAnimation.update({skeleton = bgEffectYingHuoChong1 , speed = 0.1})
    SkeletonAnimation.action({skeleton = bgEffectYingHuoChong1 , action = "xinxin", loop = true})

    bgEffectYingHuoChong1:runAction(cc.RepeatForever:create(getBezierAction(cc.p(0, 100), display.width, 200 * Adapter.WidthScale, 1.2)))
    bgEffectYingHuoChong1:setLocalZOrder(10)

    -- 萤火虫2
    local bgEffectYingHuoChong2 =  SkeletonAnimation.create({file = "map/changjing_youxidenglujiemian" , parent = self ,
        position = cc.p(display.cx, display.cy), scale = Adapter.WidthScale})

    SkeletonAnimation.update({skeleton = bgEffectYingHuoChong2 , speed = 0.1})
    SkeletonAnimation.action({skeleton = bgEffectYingHuoChong2 , action = "xinxin", loop = true})

    bgEffectYingHuoChong2:runAction(cc.RepeatForever:create(getBezierAction(cc.p(display.cx, 200), display.width, 200 * Adapter.WidthScale, 0.9)))
    bgEffectYingHuoChong2:setLocalZOrder(10)

    -- 萤火虫3
    local bgEffectYingHuoChong3 =  SkeletonAnimation.create({file = "map/changjing_youxidenglujiemian" , parent = self ,
        position = cc.p(display.right, display.cy), scale = Adapter.WidthScale})

    SkeletonAnimation.update({skeleton = bgEffectYingHuoChong3 , speed = 0.1})
    SkeletonAnimation.action({skeleton = bgEffectYingHuoChong3 , action = "xinxin", loop = true})

    bgEffectYingHuoChong3:runAction(cc.RepeatForever:create(getBezierAction(cc.p(display.cx, 200), display.width, 300 * Adapter.WidthScale, 1.9)))
    bgEffectYingHuoChong3:setLocalZOrder(10)

    self.mParentLayer = cc.Node:create()
    self.mParentLayer:setPosition(cc.p(- display.cx, - display.cy - 100 * Adapter.WidthScale))
    bgEffect:addChild(self.mParentLayer)

    --LOGO
    local logoPath = IPlatform:getInstance():getConfigItem("LoginLogo")
    if logoPath ~= "" then
        local logoSprite = ui.newSprite(logoPath)
        logoSprite:setAnchorPoint(cc.p(0.5, 1))
        logoSprite:setScale(Adapter.MinScale)
        logoSprite:setPosition(cc.p(display.cx, display.height - 15 * Adapter.MinScale))
        self:addChild(logoSprite)
    end
end

-- 健康游戏公告 (đã ẩn theo yêu cầu)
function StartPageBgLayer:createGameAdvice( isLogin )
    return
end

function StartPageBgLayer:createGameInfo( ... )
    local tempSprite = ui.newScale9Sprite("xshd_35.png")
    tempSprite:setContentSize(cc.size(display.width, 30 * Adapter.AutoScaleY))
    tempSprite:setAnchorPoint(cc.p(0.5, 0))
    tempSprite:setPosition(cc.p(display.cx, (display.cy - 320 * Adapter.AutoScaleY)))
    self:addChild(tempSprite)

    local tempLabel = ui.newLabel({
        text        = TR("著作权人:上海黑桃互动网络科技有限公司  出版单位:三辰影库音像出版社有限公司  批准文号:新广出审[2017]3991号  版号:ISBN 978-7-7979-7434-9"),
        font        = _FONT_PANGWA,
        size        = 17 * Adapter.MinScale,
        needOutLine = true,
    })
    tempLabel:setPosition(cc.p(display.cx, 15 * Adapter.AutoScaleY))
    tempSprite:addChild(tempLabel)

    local gameVersion = LocalData:getDebugVersion()
    if gameVersion then
        tempLabel = ui.newLabel({
            text        = string.format(TR("版本号:%d"), gameVersion),
            font        = _FONT_PANGWA,
            size        = 18 * Adapter.MinScale,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0))
        tempLabel:setPosition(cc.p(7, display.cy - (320 - 30 - 5) * Adapter.AutoScaleY))
        self:addChild(tempLabel)
    end
end

return StartPageBgLayer