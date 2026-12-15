--[[
-- 文件名：WarfareInfoLayer.lua
-- 描述：战阵描述界面
-- 创建人：yejiyun
-- 创建时间：2016.08.12
--]]

local WarfareInfoLayer = class("WarfareInfoLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
title = TR("结界技能"),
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

function WarfareInfoLayer:ctor(params)
    self.mParams = params
    self.mHeroModelId = self.mParams.heroModelId
    self:loadData()
    self:createUI()
end

--加载数据
function WarfareInfoLayer:loadData()
    local heroCfg = HeroModel.items[self.mHeroModelId]
    local wfModel = heroCfg and heroCfg.warfareID and WarfareModel.items[heroCfg.warfareID]
    self.mWarfareName = (wfModel and wfModel.name) or TR("结界技能")
    self.mWarfareDes = (heroCfg and heroCfg.warfareDes) or ""
end

--创建界面
function WarfareInfoLayer:createUI()
    --底图
    local baseSpriteSize = cc.size(440, 240)
    local baseSprite = ui.newScale9Sprite("c_42.png")
    baseSprite:setContentSize(baseSpriteSize)
    baseSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 + 20))
    self.mBgSprite:addChild(baseSprite)
    --技能名称
    local namelabel = ui.newLabel{
    text = self.mWarfareName,
    size = 30,
    color = ColorList.ccLabelText,
    font = _FONT_DEFAULT,
    align = ui.TEXT_ALIGN_CENTER,
    needOutLine = true,
    }
    namelabel:setPosition(cc.p(baseSpriteSize.width / 2, baseSpriteSize.height - 40))
    baseSprite:addChild(namelabel)
    --技能描述
    local deslabel = ui.newLabel{
    text = self.mWarfareDes,
    size = 27,
    color = ColorList.ccBlack,
    font = _FONT_DEFAULT,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_ALIGN_TOP,
    dimensions = cc.size(baseSpriteSize.width - 40, 0),
    }
    deslabel:setAnchorPoint(cc.p(0.5, 1))
    deslabel:setPosition(cc.p(baseSpriteSize.width / 2, baseSpriteSize.height - 75))
    baseSprite:addChild(deslabel)
    --确定
    local okBtn = ui.newButton({
    normalImage = "c_7.png",
    text        = TR("确定"),
    clickAction = function(sender, event)
    self:removeFromParent()
end,
})
okBtn:setPosition(cc.p(self.mBgSize.width / 2, 125))
self.mBgSprite:addChild(okBtn)
end

return WarfareInfoLayer
