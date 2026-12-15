--[[
-- 文件名：WarfareSpiritGetTipLayer.lua
-- 描述：战灵不足获取提示页面
-- 创建人：yejiyun
-- 创建时间：2016.08.12
--]]

require("Config.WarfarespiritModel")

local WarfareSpiritGetTipLayer = class("WarfareSpiritGetTipLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
title = TR("获取结界"),
closeBtnImage = "c_15.png",
returnAction = function()
if params and params.returnCallback then
    params.returnCallback(layer)
else
layer:removeFromParent()
end
end
})
local function onNodeEvent(event)
if "enter" == event then
    if layer.onEnter then
        layer:onEnter()
    end
elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
layer:onEnterTransitionFinish()
elseif "exit" == event then
if layer.onExit then
    layer:onExit()
end
end
end
layer:registerScriptHandler(onNodeEvent)
return layer
end)

function WarfareSpiritGetTipLayer:ctor(params)
    self:createUI()
end

--创建界面
function WarfareSpiritGetTipLayer:createUI()
    local posX  = 0
    local posY = 0
    local offestX = 0
    --创建3个提示
    local widgetSize = cc.size(300, 100)
    local infos = {
    {labelText = TR("兑换指定结界材料"), btnText = TR("帮会商店"), clickAction = function()
    self:removeFromParent()
    local layer = require("Guild.GuildShopLayer").new({})
    display.getRunningScene():addChild(layer)
end,
},
{labelText = TR("随机获得结界材料"), btnText = TR("勇闯金库"), clickAction = function()
self:removeFromParent()
ShowSubModule({subModuleId = ModuleSub.eChallengeGGZJ})
end,
},
{labelText = TR("获得指定结界材料"), btnText = TR("噩梦副本"), clickAction = function()
self:removeFromParent()
game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNightmare), "CCtransitionCrossFade", 0.1)
end,
},
}
for i, v in ipairs(infos) do
    local widget = ccui.Widget:create()
    widget:setContentSize(widgetSize)
    --标签
    local label = ui.newLabel{
    text = v.labelText,
    color = ColorList.ccLabelText,
    needOutLine = true,
    size = 25,
    }
    label:setPosition(cc.p(40, 50))
    widget:addChild(label)
    --按钮
    local btn = ui.newButton({
    normalImage = "c_7.png",
    text = v.btnText,
    textColor = ColorList.ccBtnText,
    position = cc.p(230, widgetSize.height / 2),
    clickAction = function ()
    v.clickAction()
end
})
widget:addChild(btn)
widget:setPosition(cc.p(self.mBgSize.width / 2 + 20 ,350 - (i - 1) * widgetSize.height))
self.mBgSprite:addChild(widget)
end
end

return WarfareSpiritGetTipLayer
