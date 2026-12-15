--[[
-- 文件名：StartworkRewardTipLayer.lua
-- 描述：开工活动提示
-- 创建人：yejiyun
-- 创建时间：2016.05.11
--]]

local StartworkRewardTipLayer = class("StartworkRewardTipLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
color4B = cc.c4b(0, 0, 0, 200),
bgImage = "jchd_64.png",
closeBtnImage = "c_15.png",
returnAction = function()
layer:removeFromParent()()
end
})
return layer
end)

--初始数据
function StartworkRewardTipLayer:ctor(params)
    self:createUI()
end

--创建界面
function StartworkRewardTipLayer:createUI()
    --创建一个点击层
    self.mTouchLayer = cc.Layer:create()
    --注册点击事件
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function()
    return true
end,
cc.Handler.EVENT_TOUCH_BEGAN )
tempListener:registerScriptHandler(function ()
end,
cc.Handler.EVENT_TOUCH_MOVED )
tempListener:registerScriptHandler(function ()
game.replaceScene(require("ExtraActivity.ExtraActivityScene").new({moduleId = ModuleSub.eStartworkReward}),"CCTransitionShrinkGrow", 0.3)
self:removeFromParent()
end,
cc.Handler.EVENT_TOUCH_ENDED)
local eventDispatcher = self.mTouchLayer:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self.mTouchLayer)
self.mBgSprite:addChild(self.mTouchLayer)
end

return StartworkRewardTipLayer
