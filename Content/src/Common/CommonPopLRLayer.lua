--[[
文件名：CommonPopLRLayer.lua
描述：提示性的弹窗,从左向右展开
创建人：yuechunlin
创建时间：2016.11.12
--]]

--[[
{
title
DIYCallback
closeCallBack
}
]]

local CommonPopLRLayer = class("CommonPopLRLayer",function ( ... )
return ccui.Layout:create()
end)

function CommonPopLRLayer:ctor( args )
    self:setContentSize(cc.size(display.width,display.height))
    self:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
    self:setBackGroundColor(cc.c3b(0,0,0))
    self:setBackGroundColorOpacity(200)
    self:setTouchEnabled(true)
    self:setOpacity(0)

    local autoWidget = ccui.Widget:create()
    autoWidget:setAnchorPoint(cc.p(0.5,0.5))
    autoWidget:setContentSize(cc.size(display.width,display.height))
    autoWidget:setPosition(cc.p(display.width / 2,display.height / 2))
    autoWidget:setScale(Adapter.MinScale * 0)
    self:addChild(autoWidget)

    local clipSize = require("Common.Ctrl").getImageSize("xshd_105.png")

    self.mClippingNode = ccui.Layout:create()
    self.mClippingNode:setContentSize(cc.size(0,clipSize.height))
    self.mClippingNode:setAnchorPoint(cc.p(0,0.5))
    self.mClippingNode:setClippingEnabled(true)
    self.mClippingNode:setPosition(cc.p(display.width / 2 - clipSize.width / 2,display.height / 2))
    autoWidget:addChild(self.mClippingNode)

    self.mBgSprite = ui.newSprite("xshd_105.png")
    self.mBgSprite:setAnchorPoint(cc.p(0,0.5))
    self.mBgSprite:setPosition(cc.p(0,clipSize.height / 2))
    self.mClippingNode:addChild(self.mBgSprite)

    self.mBgSize = clipSize

    local leftSprite = ui.newSprite("xshd_104.png")
    leftSprite:setPosition(cc.p(display.width / 2 - clipSize.width / 2,display.height / 2 + 20))
    autoWidget:addChild(leftSprite)

    self:setTitle(leftSprite,args.title)

    local skeletonNode = SkeletonAnimation.create({
    file = "hero_mingjiayeye",
    })
    skeletonNode:setScale(0.4)
    skeletonNode:setPosition(cc.p(display.width / 2 - clipSize.width / 2 + 10,display.height / 2 - clipSize.height / 2))
    autoWidget:addChild(skeletonNode,5)

    SkeletonAnimation.action({
    skeleton = skeletonNode,
    action   = "pugong",
    loop     = true,
    })

    self.mCloseBtn = ui.newButton({
    normalImage = "c_15.png",
    clickAction = function ( ... )
    self.mCloseBtn:setVisible(false)
    self.do_action (-1,function ( ... )
    if args.closeCallBack then
        args.closeCallBack(self)
    else
    self:removeFromParent()
end
end)
end
})
self.mCloseBtn:setPosition(cc.p(display.width / 2 + clipSize.width / 2 - 5,display.height / 2 + clipSize.height / 2))
self.mCloseBtn:setVisible(false)
autoWidget:addChild(self.mCloseBtn,10)

local startSpeed = 40
local aSpeed = 10
self.do_action = function ( dir,endCallback )
local speed = startSpeed
local curClipSize = self.mClippingNode:getContentSize()
schedule(autoWidget,function ( ... )
local diffX = dir * speed
speed = speed + aSpeed

if curClipSize.width + diffX >= clipSize.width then
    diffX = clipSize.width - curClipSize.width
elseif curClipSize.width + diffX <= 0 then
diffX = 0 - curClipSize.width
end

curClipSize = cc.size(curClipSize.width + diffX,curClipSize.height)
self.mClippingNode:setContentSize(curClipSize)
skeletonNode:setPositionX(display.width / 2 - clipSize.width / 2 + curClipSize.width + 10)

if curClipSize.width == clipSize.width or curClipSize.width == 0 then
    autoWidget:stopAllActions()
    SkeletonAnimation.action({
    skeleton = skeletonNode,
    action   = "daiji",
    loop     = true,
    })
    if endCallback then
        endCallback()
    end
end
end,0)
end

self:runAction(cc.FadeIn:create(0.15))
autoWidget:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15,Adapter.MinScale),cc.CallFunc:create(function ( ... )
self.do_action (1,function ( ... )
self.mCloseBtn:setVisible(true)
if args.DIYCallback then
    args.DIYCallback(self.mBgSprite,self.mBgSize)
end

if self.DIYCallback then
    self:DIYCallback()
end
end)
end)))
end

function CommonPopLRLayer:setTitle( parent,title )
    if title then
        if strIsImageFilename(title) then
            local titleSprite = ui.newSprite(title)
            titleSprite:setPosition(cc.p(parent:getContentSize().width / 2,parent:getContentSize().height / 2))
            parent:addChild(titleSprite)
        else
        local titleLabel = ui.newLabel({
        text        = title,
        color       = ColorList.ccGold,
        size        = 32,
        font        = _FONT_PANGWA,
        needOutLine = true,
        })
        titleLabel:setPosition(cc.p(parent:getContentSize().width / 2,parent:getContentSize().height / 2))
        parent:addChild(titleLabel,10)
    end
end
end

return CommonPopLRLayer
