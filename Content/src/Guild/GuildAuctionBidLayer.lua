--[[
文件名：GuildAuctionBidLayer.lua
描述：帮会拍卖行竞标界面
创建人：yejiyun
创建时间：2016.6.6
-- ]]

local GuildAuctionBidLayer = class("GuildAuctionBidLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
title = TR("竞标"),
useBgAsParent = true,
closeBtnImage = "c_15.png",
returnAction = function()
layer:removeFromParent()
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

function GuildAuctionBidLayer:ctor(params)
    --信息
    self.mAuctionInfo = params.auctionInfo
    --回调函数
    self.mReturnCallback = params.returnCallback
    --Id
    self.mId = self.mAuctionInfo.AuctionGoodsID
    --兑换比例
    self.mExchangePro = AuctionConfig.items[1].exchangePro
    --消耗物品模型ID
    local resInfo = AnalysisStrResList(AuctionShop.items[self.mId].needIchor)
    self.mGoodsModelId = resInfo[1].modelId
    --消耗物品类型
    self.mGoodsModelType = resInfo[1].resourcetypeSub
    --每次加价
    self.mPriceStep = resInfo[1].count * AuctionConfig.items[1].biddingLadder / 10000
    --当前价格
    self.mCurPrice = self.mAuctionInfo.AuctionUseResouceCount
    --我的出价
    self.mMyPrice = self.mCurPrice
    self:createUI()
end

function GuildAuctionBidLayer:onExit()

end

--创建界面
function GuildAuctionBidLayer:createUI()
    --背景
    local bgSprite = ui.newScale9Sprite("c_42.png")
    bgSprite:setContentSize(cc.size(400, 260))
    bgSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 ))
    self.mBgSprite:addChild(bgSprite)
    --竞拍消耗品
    local goodsCard = createCardNode({
    resourceTypeSub = self.mGoodsModelType,
    modelId = self.mGoodsModelId,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName,CardShowAttr.eNum},
    isTouch = true})
    goodsCard:setPosition(cc.p(80, 180))
    bgSprite:addChild(goodsCard)
    --当前价格
    local curPriceLable = ui.newLabel({
    text =  string.format(TR("当前价格:%d"), self.mCurPrice),
    size = 20,
    needOutLine = true,
    })
    curPriceLable:setAnchorPoint(cc.p(0, 0.5))
    curPriceLable:setPosition(cc.p(160, 200))
    bgSprite:addChild(curPriceLable)
    --我的价格
    local myPriceLable = ui.newLabel({
    text = string.format(TR("您的出价:{FF0000}%d"), self.mCurPrice),
    size = 20,
    needOutLine = true,
    })
    myPriceLable:setAnchorPoint(cc.p(0, 0.5))
    myPriceLable:setPosition(cc.p(160, 160))
    bgSprite:addChild(myPriceLable)
    self.mMyPriceLable = myPriceLable
    --单次加价
    local priceStepLable = ui.newLabel({
    text = string.format(TR("单次加价:%d"), self.mPriceStep),
    size = 20,
    needOutLine = true,
    })
    priceStepLable:setAnchorPoint(cc.p(0, 0.5))
    priceStepLable:setPosition(cc.p(20, 70))
    bgSprite:addChild(priceStepLable)
    --我的拍卖币
    local ownCoinLable = ui.newLabel({
    text = string.format(TR("我的%s:%s"), ConfigFunc:getGoodsName(self.mGoodsModelId),  NumberToBigUnit(NetworkResData:getGoodsCountByModelId(self.mGoodsModelId))),
    size = 20,
    needOutLine = true,
    })
    ownCoinLable:setAnchorPoint(cc.p(0, 0.5))
    ownCoinLable:setPosition(cc.p(20, 40))
    bgSprite:addChild(ownCoinLable)
    --X1
    local oneTimesBtn = ui.newButton({
    normalImage = "pmh_1.png",
    text = TR("X1"),
    fontSize = 22,
    textColor = ColorList.ccBtnText,
    outlineColor = ColorList.ccOutline,
    outlineSize = 2,
    position = cc.p(240, 60),
    clickAction = function()
    self.mMyPrice = self.mMyPrice + self.mPriceStep
    self.mMyPriceLable:setString(string.format(TR("您的出价:{06FF00}%d"), self.mMyPrice))
end
})
bgSprite:addChild(oneTimesBtn)
--X10
local tenTimesBtn = ui.newButton({
normalImage = "pmh_1.png",
text = TR("X10"),
fontSize = 22,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
outlineSize = 2,
position = cc.p(320, 60),
clickAction = function()
self.mMyPrice = self.mMyPrice + self.mPriceStep * 10
self.mMyPriceLable:setString(string.format(TR("您的出价:{06FF00}%d"), self.mMyPrice))
end
})
bgSprite:addChild(tenTimesBtn)
--确定
local OkBtn = ui.newButton({
normalImage = "c_7.png",
text = TR("确定"),
fontSize = 22,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
outlineSize = 2,
position = cc.p(self.mBgSize.width / 2, 115),
clickAction = function()
if self.mMyPrice > self.mCurPrice then
    local num = NetworkResData:getGoodsCountByModelId(self.mGoodsModelId)
    if self.mMyPrice > num then
        local messageBox
        messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("提示"),
        leftBtnTitle = TR("确定"),
        rightBtnTitle = TR("取消"),
        leftBtnCallback = function(target)
        if NetworkResData:getPlayerInfo(false).Diamond >= (self.mMyPrice - num) / self.mExchangePro then
            self.mReturnCallback(self.mId, num, (self.mMyPrice - num) / self.mExchangePro)
            target:removeFromParent()
            self:removeFromParent()
        else
        target:removeFromParent()
        ui.showFlashView{text = TR("钻石不足")}
    end
end,
rightBtnCallback = function(target)
target:removeFromParent()
end,
DIYUiCallback = function(target, BgSprite, mBgSize)
local tipLable =  ui.newLabel({
text = string.format(TR("%s不足\n\n不足的部分是否都使用钻石代替\n\n钻石兑换%s比例为1:%d\n\n需要消耗%d钻石"), ConfigFunc:getGoodsName(self.mGoodsModelId), ConfigFunc:getGoodsName(self.mGoodsModelId), self.mExchangePro, (self.mMyPrice - num) / self.mExchangePro),
size = 20,
needOutLine = true,
align = ui.TEXT_ALIGN_CENTER,
})
tipLable:setPosition(280, 300)
BgSprite:addChild(tipLable)
end})
self.mBgSprite:getParent():addChild(messageBox)
else
self.mReturnCallback(self.mId, self.mMyPrice, 0)
self:removeFromParent()
end
else
ui.showFlashView{text = TR("出价必须大于当前价格")}
end
end
})
self.mBgSprite:addChild(OkBtn)
end

return GuildAuctionBidLayer

