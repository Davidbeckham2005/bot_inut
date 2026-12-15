--[[
文件名：GoodsPurchaseLayer.lua
描述：物品购买的数量选择页面
创建人：shuaixitao
创建时间：2014.05.15
-- ]]

--type: 按钮类型，数量+1, +10, -1, -10
local ButtonTypeList = {
[1] = {
type = 1,
text = "+1",
posx = 0.672
},
[2] = {
type = 2,
text = "+10",
posx = 0.812
},
[3] = {
type = 3,
text = "-1",
posx = 0.332
},
[4] = {
type = 4,
text = "-10",
posx = 0.19
}
}

local GoodsPurchaseLayer = class("GoodsPurchaseLayer", function()
return require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
title  =  TR("购买道具")
})
end)

function GoodsPurchaseLayer:ctor(goods, buyGoodsCallback)

    --- 默认购买数量
    self.mPurchaseCount = 1
    self.mBuyGoodsCallback = buyGoodsCallback
    self.mCurGoods = goods
    self.mParentLayer = self.mBgSprite
    self.width = self.mBgSprite:getContentSize().width
    self.height = self.mBgSprite:getContentSize().height

    local goodsCard = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = true,
    onClickCallback = function() end,
    })
    goodsCard:setProps({GoodsModelId = goods.GoodsModelId}, goods.GoodsModel.typeID)
    goodsCard:setPosition(cc.p(self.width * 0.251 , self.height * 0.652))
    self.mParentLayer:addChild(goodsCard)

    local lblGoodsName = ui.newLabel({
    text = self.mCurGoods.GoodsModel.name,
    x = self.width * 0.578,
    y = self.height * 0.715,
    font = _FONT_TITLE,
    size = 24,
    color = GetColorByQuality(self.mCurGoods.GoodsModel.quality,1),
    needOutLine = true,
    outlineColor = ColorList.ccOutline,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_ALIGN_TOP,
    dimensions = cc.size(240, 35)
    })
    self.mParentLayer:addChild(lblGoodsName)

    local lblDesc = ui.newLabel({
    text = self.mCurGoods.GoodsModel.intro,
    x = self.width * 0.571,
    y = self.height * 0.591,
    font = _FONT_DEFAULT,
    size = 17,
    color = ColorList.ccBlack, -- GetColorByQuality(self.mCurGoods.GoodsModel.quality,1),
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_TOP,
    dimensions = cc.size(240, 100)
    })
    self.mParentLayer:addChild(lblDesc)


    local buyHintStr = ""
    if self.mCurGoods.MaxNum < 0 then
        buyHintStr = TR("无限购")
    else
    buyHintStr = string.format(TR("今日可购:%d"), self.mCurGoods.MaxNum - self.mCurGoods.Num)
end
local maxBuyCountLabel = ui.newLabel({
text = buyHintStr,
size = 19,
color = ColorList.ccBlack,
})
maxBuyCountLabel:setPosition(cc.p(self.width * 0.5, self.height * 0.5))
self.mParentLayer:addChild(maxBuyCountLabel)

local icnDima = cc.Sprite:create(GetPlayerAttrImage(goods.SellTypeId))
icnDima:setPosition(cc.p(self.width * 0.447 , self.height * 0.33))
self.mParentLayer:addChild(icnDima)

self.mLableTotalValue = ui.newLabel({
text = string.format("%d", self.mPurchaseCount * self.mCurGoods.CurrPrice),
x = 0,
y = 0,
size = 23,
color = ColorList.ccBlack,
align = ui.TEXT_ALIGN_LEFT,
valign = ui.TEXT_ALIGN_CENTER,
dimensions = cc.size(120, 30)
})
self.mLableTotalValue:setPosition(cc.p(self.width * 0.593, self.height * 0.33))
self.mParentLayer:addChild(self.mLableTotalValue)

local maxPurchase = self.mCurGoods.MaxNum < 0 and 99999 or math.max(1, self.mCurGoods.MaxNum - self.mCurGoods.Num)
self.mLableViewGoodsNum = ui.newCountEditBox({
    image = "sc_3.png",
    x = self.width * 0.5,
    y = self.height * 0.432,
    fontName = _FONT_DEFAULT,
    fontSize = 28,
    fontColor = ColorList.ccWhite,
    value = self.mPurchaseCount,
    minValue = 1,
    maxValue = maxPurchase,
    onChange = function(val)
        self.mPurchaseCount = val
        self:updatePurchasePrice()
    end,
})
self.mParentLayer:addChild(self.mLableViewGoodsNum)

--- 创建增减购买数量的Button
for i = 1, table.maxn(ButtonTypeList) do
    local item = ButtonTypeList[i]
    local buttonNum = ui.newButton({
    normalImage = "c_8.png",
    text = item.text,
    fontSize = 20,
    fontName = _FONT_DEFAULT,
    position = cc.p(self.width * item.posx, self.height * 0.432),
    textColor = ColorList.ccWhite,
    size = cc.size(82, 48),
    clickAction = handler(self, self.onNumberButtonClicked)
    })
    buttonNum.type = item.type
    self.mParentLayer:addChild(buttonNum)
end

local btnOk = ui.newButton({
normalImage = "c_7.png",
text = TR("确定"),
fontSize = 25,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
position = cc.p(self.width * 0.663 , self.height * 0.235),
clickAction = function()
self.mBuyGoodsCallback(self.mPurchaseCount)
self:removeFromParent()
end
})
self.mParentLayer:addChild(btnOk)

local btnCancel = ui.newButton({
normalImage = "c_7.png",
text = TR("取消"),
fontSize = 25,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
position = cc.p(self.width * 0.34 , self.height * 0.235),
clickAction = function()
self:removeFromParent()
end
})
self.mParentLayer:addChild(btnCancel)
end

function GoodsPurchaseLayer:onNumberButtonClicked(pSender, event)
    if pSender.type == 1 then  -- +1
        if self.mCurGoods.MaxNum < 0 then
            if (self.mPurchaseCount + 1) < 99 then
                self.mPurchaseCount = self.mPurchaseCount + 1
            else
            self.mPurchaseCount = 99
        end
    else
    if (self.mPurchaseCount + 1) + self.mCurGoods.Num < self.mCurGoods.MaxNum then
        self.mPurchaseCount = self.mPurchaseCount + 1
    else
    self.mPurchaseCount = self.mCurGoods.MaxNum - self.mCurGoods.Num
end
end

elseif pSender.type == 2 then -- +10
if self.mCurGoods.MaxNum < 0 then
    if (self.mPurchaseCount + 10) < 99 then
        self.mPurchaseCount = self.mPurchaseCount + 10
    else
    self.mPurchaseCount = 99
end
else
if (self.mPurchaseCount + 10) + self.mCurGoods.Num < self.mCurGoods.MaxNum then
    self.mPurchaseCount = self.mPurchaseCount + 10
else
self.mPurchaseCount = self.mCurGoods.MaxNum - self.mCurGoods.Num
end
end
elseif pSender.type == 3 then -- -1
if (self.mPurchaseCount - 1) > 0 then
    self.mPurchaseCount = self.mPurchaseCount - 1
end
elseif pSender.type == 4 then -- -10
if self.mPurchaseCount - 10 > 0 then
    self.mPurchaseCount = self.mPurchaseCount - 10
else
self.mPurchaseCount = 1
end
end

self.mLableViewGoodsNum:setString(string.format("%d", self.mPurchaseCount))
self:updatePurchasePrice()
end

function GoodsPurchaseLayer:updatePurchasePrice()
local value = 0
if self.mCurGoods.DynamicPrice then
    local function getPriceIndex()
    for i = 1, table.maxn(self.mCurGoods.DynamicPrice) do
        if self.mCurGoods.DynamicPrice[i].NewPrice == self.mCurGoods.CurrPrice then
            return i
        end
    end
    return 1
end
local max = table.maxn(self.mCurGoods.DynamicPrice)
local index = getPriceIndex()
local dynRemain = math.max(0, max - index + 1)
local dynSteps = math.min(self.mPurchaseCount, dynRemain)
for k = 1, dynSteps do
    local item = self.mCurGoods.DynamicPrice[(k - 1) + index]
    if item then
        value = value + item.NewPrice
    end
end
if self.mPurchaseCount > dynSteps and self.mCurGoods.DynamicPrice[max] then
    value = value + (self.mPurchaseCount - dynSteps) * self.mCurGoods.DynamicPrice[max].NewPrice
end
else
value = self.mPurchaseCount * self.mCurGoods.CurrPrice
end
if self.mLableTotalValue then
    self.mLableTotalValue:setString(string.format("%.0f", math.floor(value)))
end
end

return GoodsPurchaseLayer
