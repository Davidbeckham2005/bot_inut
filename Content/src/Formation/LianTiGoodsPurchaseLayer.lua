--[[
文件名:lianTiGoodsPurchaseLayer
描述:炼体物品购买界面
创建人:ydl
时间:2016.4.29
]]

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

local LianTiGoodsPurchaseLayer = class("LianTiGoodsPurchaseLayer",function()
return require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
title  =  TR("购买道具"),
onCloseCallback = function(self)
self:removeFromParent()
end,
})
end)

function LianTiGoodsPurchaseLayer:ctor(card,paramBg,goodID)
    --- 默认购买数量
    self.card = card
    self.paramBg = paramBg
    self.mPurchaseCount = 1
    self.Goods = GoodsModel.items[goodID]
    self.mCurGoodsID = GoodsModel.items[goodID].ID
    self.mBuyPropsInfo = {}
    self.mParentLayer = self.mBgSprite
    self.width = self.mBgSprite:getContentSize().width
    self.height = self.mBgSprite:getContentSize().height
    --请求网络
    self:getPropsList(self.mCurGoodsID)


end

function LianTiGoodsPurchaseLayer:setUI()

    local goodsCard = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = true,
    onClickCallback = function() end,
    })
    goodsCard:setProps({GoodsModelId = self.Goods.ID}, self.Goods.typeID)
    goodsCard:setPosition(cc.p(self.width * 0.251 , self.height * 0.652))
    self.mParentLayer:addChild(goodsCard)

    local lblGoodsName = ui.newLabel({
    text = self.Goods.name,
    x = self.width * 0.578,
    y = self.height * 0.715,
    font = _FONT_TITLE,
    size = 24,
    color = GetColorByQuality(self.Goods.quality,1),
    needOutLine = true,
    outlineColor = ColorList.ccOutline,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_ALIGN_TOP,
    dimensions = cc.size(240, 35)
    })
    self.mParentLayer:addChild(lblGoodsName)

    local lblDesc = ui.newLabel({
    text = self.Goods.intro,
    x = self.width * 0.571,
    y = self.height * 0.591,
    font = _FONT_DEFAULT,
    size = 17,
    color = ColorList.ccBlack,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_TOP,
    dimensions = cc.size(240, 100)
    })
    self.mParentLayer:addChild(lblDesc)

    local function getMaxPurchase()
        local first = self.mBuyPropsInfo and self.mBuyPropsInfo[1]
        if first and first.MaxNum and first.MaxNum >= 0 then
            return math.max(1, first.MaxNum - (first.Num or 0))
        end
        return 99999
    end

    self.mLableViewGoodsNum = ui.newCountEditBox({
        image = "sc_3.png",
        x = self.width * 0.5,
        y = self.height * 0.432,
        fontName = _FONT_DEFAULT,
        fontSize = 28,
        fontColor = ColorList.ccWhite,
        value = self.mPurchaseCount,
        minValue = 1,
        maxValue = getMaxPurchase,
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
    self:BuyPropsList(self.mPurchaseCount)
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
-- dump(self.mBuyPropsInfo)
for i,v in ipairs(self.mBuyPropsInfo) do
    local buyHintStr = ""
    if v.MaxNum < 0 then
        buyHintStr = TR("无限购")
    else
    buyHintStr = string.format(TR("今日可购:%d"), v.MaxNum - v.Num)
end
local maxBuyCountLabel = ui.newLabel({
text = buyHintStr,
size = 19,
color = ColorList.ccBlack,
})
maxBuyCountLabel:setPosition(cc.p(self.width * 0.5, self.height * 0.5))
self.mParentLayer:addChild(maxBuyCountLabel)

local icnDima = cc.Sprite:create(GetPlayerAttrImage(v.SellTypeId))
icnDima:setPosition(cc.p(self.width * 0.447 , self.height * 0.33))
self.mParentLayer:addChild(icnDima)

self.mLableTotalValue = ui.newLabel({
text = string.format("%d", self.mPurchaseCount * v.CurrPrice),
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
end
end

function LianTiGoodsPurchaseLayer:onNumberButtonClicked(pSender, event)
    if pSender.type == 1 then  -- +1
        for i,v in ipairs(self.mBuyPropsInfo) do
            if v.MaxNum < 0 then
                if (self.mPurchaseCount + 1) < 99 then
                    self.mPurchaseCount = self.mPurchaseCount + 1
                else
                self.mPurchaseCount = 99
            end
        else
        if (self.mPurchaseCount + 1) + v.Num < v.MaxNum then
            self.mPurchaseCount = self.mPurchaseCount + 1
        else
        --讨论购买次数用完的情况
        if v.MaxNum == v.Num then
            self.mPurchaseCount = 1
            ui.showFlashView({
            parent = self.paramBg,
            image = nil,
            text = TR("今天购买数量已经达到上限，请明日再来！")
            })
        else
        self.mPurchaseCount = v.MaxNum - v.Num
    end

end
end
dump(v.MaxNum)
dump(v.Num)
dump(self.mPurchaseCount)
end

elseif pSender.type == 2 then -- +10
for i,v in ipairs(self.mBuyPropsInfo) do
    if v.MaxNum < 0 then
        if (self.mPurchaseCount + 10) < 99 then
            self.mPurchaseCount = self.mPurchaseCount + 10
        else
        self.mPurchaseCount = 99
    end
else
if (self.mPurchaseCount + 10) + v.Num < v.MaxNum then
    self.mPurchaseCount = self.mPurchaseCount + 10
else
if v.MaxNum == v.Num then
    self.mPurchaseCount = 1
    ui.showFlashView({
    parent = self.paramBg,
    image = nil,
    text = TR("今天购买数量已经达到上限，请明日再来！")
    })
else
self.mPurchaseCount = v.MaxNum - v.Num
end
end
end
end
elseif pSender.type == 3 then -- -1
if (self.mPurchaseCount - 1) > 0 then
    self.mPurchaseCount = self.mPurchaseCount - 1
else
self.mPurchaseCount = 1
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

function LianTiGoodsPurchaseLayer:updatePurchasePrice()
local value = 0
for i,v in ipairs(self.mBuyPropsInfo or {}) do
    if v.DynamicPrice then
        local function getPriceIndex()
        for j = 1, table.maxn(v.DynamicPrice) do
            if v.DynamicPrice[j].NewPrice == v.CurrPrice then
                return j
            end
        end
        return 1
    end
    local max = table.maxn(v.DynamicPrice)
    local index = getPriceIndex()
    local dynRemain = math.max(0, max - index + 1)
    local dynSteps = math.min(self.mPurchaseCount, dynRemain)
    for k = 1, dynSteps do
        local item = v.DynamicPrice[(k - 1) + index]
        if item then
            value = value + item.NewPrice
        end
    end
    if self.mPurchaseCount > dynSteps and v.DynamicPrice[max] then
        value = value + (self.mPurchaseCount - dynSteps) * v.DynamicPrice[max].NewPrice
    end
else
value = self.mPurchaseCount * v.CurrPrice
end
if self.mLableTotalValue then
    self.mLableTotalValue:setString(string.format("%.0f", math.floor(value)))
end
end
end

function LianTiGoodsPurchaseLayer:isResourceEnough(sellTypeId, currPrice, count)
    local number = count or 1

    local player = NetworkResData:getPlayerInfo()
    if sellTypeId == ResourcetypeSub.eDiamond then
        if  (currPrice * number) > player.Diamond then
            self.paramBg:addChild(require("Store.RechargeHintLayer").new())
            return false
        end
    elseif sellTypeId == ResourcetypeSub.eGold then
    if  (currPrice * number) > player.Gold then
        showGoldNotEnough()
        return false
    end
end
return true
end

function LianTiGoodsPurchaseLayer:isNotReachMaxBuyNum(maxNum, curNum, count)
    if  maxNum < 0 then
        return true
    end
    if curNum + count > maxNum then
        ui.showFlashView({
        parent = self.paramBg,
        image = nil,
        text = TR("今天购买数量已经达到上限，请明日再来！")
        })
        return false
    end
    return true
end

--网络相关
--获取商品信息
function LianTiGoodsPurchaseLayer:getPropsList(id)
    LoadingWait:begin(self)
    HttpRequest("ShopGoods", "GetShopGoodsInfo",{id}, function (response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mBuyPropsInfo = clone(response.Value)
        self:setUI()
        -- elseif response and response.Status == -1811 then
        --     self:removeFromParent()
    end
end)
end



function LianTiGoodsPurchaseLayer:BuyPropsList(count)

    for i,v in ipairs(self.mBuyPropsInfo) do
        local res = self:isResourceEnough(v.SellTypeId, v.CurrPrice, count)
        if res == true then
            if self:isNotReachMaxBuyNum(v.MaxNum, v.Num, count) == true then
                LoadingWait:begin(self)
                HttpRequest("ShopGoods", "BuyGoods",{self.mCurGoodsID, count}, function (reval)
                LoadingWait:ends()
                if reval and reval.Status == 0 then
                    local goodsModel = GoodsModel.items[reval.Value.GoodsModelId]
                    local hintStr = string.format(TR("成功购买%d 个 %s"), count, goodsModel.name)
                    ui.showFlashView({parent = self.paramBg, image = nil, text = hintStr})
                    self.paramBg:refreshPlayerAttrs()
                    self.card[CardShowAttr.eNum].label:setString(NetworkResData:getGoodsCountByModelId(reval.Value.GoodsModelId))
                    self:removeFromParent()
                end
            end)
        end
    end
end
end

return LianTiGoodsPurchaseLayer
