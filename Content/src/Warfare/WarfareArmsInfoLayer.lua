--[[
文件名：WarfareSpiritSelectLayer .lua
描述：选择战灵
创建人：yuechunlin
创建时间：2016.08.29
-- ]]

local WarfareArmsInfoLayer = class("WarfareArmsInfoLayer",function ( args )
local modelId = args.modelId
local messageBox
messageBox = require("Common.MessageBoxLayer").new({
bgImage = "c_43.png",
closeBtnImage = "c_15.png",
title = TR("详情"),
leftBtnTitle = TR("去获取"),
rightBtnTitle = TR("确定"),
leftBtnCallback = function ( ... )
local parent = messageBox:getParent()
messageBox:removeFromParent()
parent:addChild(require("Warfare.WarfareSpiritGetTipLayer").new())
end,
rightBtnCallback = function ( ... )
messageBox:removeFromParent()
end,
DIYUiCallback = function(target, BgSprite, mBgSize)
require("Config.TreasureModel")
require("Config.GoodsModel")

--描述
local good = GoodsModel.items[modelId]
if not good then
    good = TreasureModel.items[modelId]
    if not good then
        return
    end
end

local card, cardInfor = createCardNode({
resourceTypeSub = good.typeID,
modelId         = modelId,
cardShowAttrs   = {CardShowAttr.eBorder},
})
BgSprite:addChild(card)
card:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.65))

--名字
local name = ui.newLabel({
text = good.name,
font = _FONT_TITLE,
size = 26,
needOutLine= true,
})
name:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.51))
name:setColor(GetColorByQuality(good.quality, 1))
BgSprite:addChild(name)

local intro = good.intro
local outGoodsModel
-- 道具碎片
if good.typeID == ResourcetypeSub.ePropsDebris then
    if good.outputTypeID == ResourcetypeSub.eFashionClothes then  --时装碎片特殊处理
        outGoodsModel = good
    else
    outGoodsModel = GoodsModel.items[good.outputModelID]
    intro = intro .. outGoodsModel.intro
end
elseif good.typeID == ResourcetypeSub.eBoxChoice then
outGoodsModel = good
end

--描述
local intro = ui.newLabel({
text = intro,
size = 26,
align = ui.TEXT_ALIGN_LEFT,
valign = ui.TEXT_VALIGN_CENTER,
dimensions = cc.size(outGoodsModel and 430 or 400, 90),
})
intro:setAnchorPoint(cc.p(0, 1))
intro:setPosition(cc.p(mBgSize.width * 0.16, mBgSize.height * 0.48))
intro:setColor(ColorList.ccBlack)
BgSprite:addChild(intro)
end
})
return messageBox
end)

function WarfareArmsInfoLayer:ctor()

end

return WarfareArmsInfoLayer

