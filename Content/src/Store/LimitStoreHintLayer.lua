--[[
文件名：LimitStoreHintLayer.lua
描述：限时商店开启提示页面
创建人：shuaixitao
创建时间：2015.02.11
-- ]]

local LimitStoreHintLayer = class("LimitStoreHintLayer", function(callback)
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "xssd_1.png",
closeBtnImage = "c_15.png",
title = "xssd_2.png",
titlePos = cc.p(480, 300),
onCloseCallback = function(self)
if callback then
    callback(self)
else
if not tolua.isnull(self) then
    self:removeFromParent()
end
end
end,
closeBtnPos = cc.p(880, 300)
}))
end)

function LimitStoreHintLayer:ctor(callback)
    local btnGoLimitStore = ui.newButton({
    normalImage = "c_7.png",
    text = TR("立即前往"),
    position = cc.p(560 , 100),
    clickAction = function()
    game.replaceScene(require("Store.LimitStoreScene").new(), "CCtransitionCrossFade", 0.1)
end
})
self.mBgSprite:addChild(btnGoLimitStore)

self.mListView = ccui.ListView:create()
-- set list view ex direction
self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
self.mListView:setBounceEnabled(true)
self.mListView:setContentSize(cc.size(520, 150))
self.mListView:setPosition(cc.p(345, 135))
self.mBgSprite:addChild(self.mListView)

self:requestBaseInfo()
end

function LimitStoreHintLayer:refreshListView()
    print("refreshListView beg")
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()

    if not self.mShopGoodsList then
        self.mShopGoodsList = {}
    end

    for i = 1, table.maxn(self.mShopGoodsList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(130, 150))

        local item = self.mShopGoodsList[i]
        --创建卡牌
        local tempCard = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback = function(cardNode, data)
        local modelId = item.SellGoodsModelId
        --- 学员或者和学员碎片
        if item.SellResourceTypeSub == ResourcetypeSub.eHeroDebris or
            item.SellResourceTypeSub == ResourcetypeSub.eHero then
            if item.SellResourceTypeSub == ResourcetypeSub.eHeroDebris then
                local goods = GoodsModel.items[item.SellGoodsModelId]
                if goods then
                    modelId = goods.outputModelID
                end
            end
            self:addChild(require("Hero.HeroInforLayer").new({modelId = modelId}))
            return
        end
        --- 装备或者装备碎片
        if item.SellResourceTypeSub == ResourcetypeSub.eEquipmentDebris or
            ResourceSubIsEquip(item.SellResourceTypeSub) then
            if  item.SellResourceTypeSub == ResourcetypeSub.eEquipmentDebris then
                local goods = GoodsModel.items[item.SellGoodsModelId]
                if goods then
                    modelId = goods.outputModelID
                end
            end
            self:addChild(require("Equipment.EquipmentInfoLayer").new({
            type= Resourcetype.eEquipment, modelId = modelId,
            }))
            return
        end
        -- "宝物碎片" 或者 宝物
        if ResourceSubIsTresureDebris(item.SellResourceTypeSub) or
            ResourceSubIsTreasure(item.SellResourceTypeSub) then
            if ResourceSubIsTresureDebris(item.SellResourceTypeSub) then
                local treasure = TreasureDebrisModel.items[item.SellGoodsModelId]
                if treasure then
                    modelId = treasure.treasureModelID
                end
            end
            self:addChild(require("Equipment.EquipmentInfoLayer").new({type = Resourcetype.eTreasure, modelId = modelId}))
            return
        end
        ShowGoodsInfo(item.SellGoodsModelId)
    end
    })
    local cardInfo = tempCard:setCardData({
    modelId = item.SellGoodsModelId,
    resourceTypeSub = item.SellResourceTypeSub,
    num = item.SellNum,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName}
    })
    tempCard:setPosition(cc.p(65, 75))
    lvItem:addChild(tempCard)
    self.mListView:pushBackCustomItem(lvItem)
end
end

function LimitStoreHintLayer:requestBaseInfo()
    LoadingWait:begin(self)
    HttpRequest("TraderInfo","GetInfo",{},handler(self, self.responseBaseInfo))
end
function LimitStoreHintLayer:responseBaseInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mShopGoodsList = clone(response.Value.TraderGoodsList)
        self:refreshListView()
    end
end

return LimitStoreHintLayer
