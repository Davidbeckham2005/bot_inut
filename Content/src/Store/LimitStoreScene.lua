--[[
   文件名：LimitStoreScene.lua
   描述：限时商店
   创建人：shuaixitao
   创建时间：2015.02.09
-- ]]
require("Config.TreasureDebrisModel")
require("Config.TraderRefreshModel")

local RefershType = {
    Free = 1,
    Props = 2,
    Diamond = 3
}

local Exchange = {
    Enabled = 0,
    Unabled = 1
}
local STONE_MODEL_ID = 16050021

local CardNode = require("Common.CardNode")
local scheduler = cc.Director:getInstance():getScheduler()

local  LimitStoreScene = class("LimitStoreScene", function()
    return ui.newScene("LimitStoreScene")
end)

function LimitStoreScene:ctor(onCloseClick)
    self.mCellCount = 0
    self.mRefershTimer = 0
    self.mOnCloseCallback = onCloseClick
    ---背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "c_25.jpg",
        title = "xssd_3.png",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction = function()
            -- 关闭按钮执行不作同的操
            if onCloseClick then
                onCloseClick()
            else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBkgLayer)
    local bkgSprite = self.mBkgLayer:getBackgroundSprite()

    self.mParentLayer = cc.Sprite:create("smsd_1.png")
    self.mParentLayer:setPosition(cc.p(1136 / 2, 290))
    bkgSprite:addChild(self.mParentLayer)

    self:createUI()
end

function LimitStoreScene:createUI()
    local btnSmsd = ui.newButton({
        normalImage = "dz_33.png",
        position = cc.p(115, 47),
        clickAction = function()
            local scene = display.wrapSceneWithTransition(require("Equipment.EquipmentScene").new({
                    currLayerFlag = EquipPageFlag.eEquipmentEnhance,
                    returnCallback = function()
                        cc.Director:getInstance():popScene()
                    end
            }), "CCTransitionShrinkGrow", 0.2)
            cc.Director:getInstance():pushScene(scene)
            --[[
            game.replaceScene(require("Disassemble.DisassembleNewScene").new({
                onCloseCallback = function()
                    game.replaceScene(require("Store.LimitStoreScene").new(LimitStoreSceneCallBack), "CCtransitionCrossFade", 0.3)
                end,
                selectType = 2}), "CCtransitionCrossFade", 0.15)
            --]]
        end
    })
    self.mParentLayer:addChild(btnSmsd)

    self.mNewDuanZaoSprite = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mNewDuanZaoSprite:setVisible(false)
    self.mNewDuanZaoSprite:setPosition(cc.p(80, 80))
    btnSmsd:addChild(self.mNewDuanZaoSprite)
    local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
    if tempCount ~= 0 or CalcPrefData:getSlotEquipCanStep() then
         self.mNewDuanZaoSprite:setVisible(true)
    end

    local timerBkg = cc.Sprite:create("smsd_3.png")
    timerBkg:setPosition(cc.p(540, 45))
    self.mParentLayer:addChild(timerBkg)

    -- 剩余刷新时间:
    local lblRefershTimeTitle = ui.newLabel({
        text = TR("关闭时间:"),
        x = (275),
        y = (16),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    timerBkg:addChild(lblRefershTimeTitle)

    self.mCloseTimeLabel = ui.newLabel({
        text = "00:00:00",
        x = (375),
        y = (17),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0x06, 0xff, 0x00),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    timerBkg:addChild(self.mCloseTimeLabel)

    self:createListView()

end

function LimitStoreScene:onEnter()
    dump("LimitStoreScene:onEnter")
    if self.mNewDuanZaoSprite then
        dump("refersh redDotInfo")
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        local visble = tempCount ~= 0 or CalcPrefData:getSlotEquipCanStep()
        if self.mNewDuanZaoSprite.setVisible then
            self.mNewDuanZaoSprite:setVisible(visble)
        end
    end
end

function LimitStoreScene:onExit()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

function LimitStoreScene:onEnterTransitionFinish()
    local function onTimer()
        if (not self.mRefershTimer or not self.mCloseTimeLabel)
            then return
        end
        if self.mGetBaseInfo and self.mRefershTimer <= 0 then
            if not self.mMessageBoxLayer then
                self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    closeBtnImage = "",
                    title = TR("时间已到"),
                    content = TR("时间已到，限时商店关闭"),
                    middleBtnTitle = TR("确定"),
                    middleBtnCallback = function(target)
                        if self.mMessageBoxLayer then
                            self.mMessageBoxLayer:removeFromParent()
                            self.mMessageBoxLayer = nil
                         end
                        if self.mOnCloseCallback then
                            self.mOnCloseCallback()
                            return
                        end
                        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
                    end,
                })
                self:addChild(self.mMessageBoxLayer)
            end
            return
        end
        self.mRefershTimer = self.mRefershTimer - 1
        --- 刷新倒计时时间
        self.mCloseTimeLabel:setString(formatTimeEx(self.mRefershTimer))
    end
    if not self.mScheduleHandle then
        self.mScheduleHandle = scheduler:scheduleScriptFunc(onTimer, 1.0, false)
    end
    self:requestBaseInfo()
end

function LimitStoreScene:refreshListView()
    print("refreshListView beg")
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()

    for i = 1, self.mCellCount do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(1040, 394 / 3))

        for k = 1, 2 do
            local index = 2 * (i-1) + k
            if index > table.maxn(self.mShopGoodsList)  then
                return
            end
            local item = self.mShopGoodsList[index]
            local name = GetResourceName(item.SellResourceTypeSub, item.SellGoodsModelId)
            local quality = GetResourceQuality(item.SellResourceTypeSub, item.SellGoodsModelId)

            local itemNode = cc.Node:create()
            itemNode:setContentSize(cc.size(1040 / 2, 394 / 3))
            itemNode:setAnchorPoint(cc.p(0, 0))
            itemNode:setPosition(cc.p((520 * (k - 1)), 0))
            lvItem:addChild(itemNode)

            local separator = cc.Scale9Sprite:create("c_40.png")
            separator:setPreferredSize(cc.size(1040 / 2, 4))
            separator:setPosition(cc.p(1040 / 4, 5))
            itemNode:addChild(separator)

            local _font = _FONT_TITLE
            local isDefaultFont = isNeedDefault(item.SellGoodsModelId)
            if isDefaultFont then
                _font = _FONT_DEFAULT
            end
            local lblGoodsName = ui.newLabel({
                text = name,
                x = (225),
                y = (105),
                font = _font,
                size = (23),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = GetColorByQuality(quality, 1),
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                dimensions = cc.size(200, 32)
            })
            itemNode:addChild(lblGoodsName)

            --创建卡牌
            local tempCard = CardNode.new({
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
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum}
            })
            tempCard:setPosition(cc.p(65, 75))
            itemNode:addChild(tempCard)

            local dicount = math.ceil(item.Discount / 1000)
            item.price = item.BuyNum * dicount * 0.1
            if dicount < 10 then
                local disIcon = cc.Sprite:create("c_236.png")
                disIcon:setPosition(cc.p(80, 78))
                tempCard:addChild(disIcon)
                local lblDicount = ui.newLabel({
                    text = string.format(TR("%d折"), dicount),
                    x = (42),
                    y = (28),
                    font = _FONT_PANGWA,
                    size = (20),
                    color = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    needOutLine = true,
                })
                lblDicount:setRotation(35)
                disIcon:addChild(lblDicount)
            end
            
            buyIcon = GetPlayerAttrImage(item.BuyResourceTypeSub)
            if not buyIcon then
                local buyGoodsModel = GoodsModel.items[item.BuyGoodsModelId]
                buyIcon = "db_"..buyGoodsModel.pic..".png"
            end
            local icon1 = cc.Sprite:create(buyIcon)
            icon1:setPosition(cc.p(140, 64))
            itemNode:addChild(icon1)

            local lblUseCost = ui.newLabel({
                text = tostring(item.price),
                x = (240),
                y = (60),
                font = _FONT_DEFAULT,
                size = (22),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = cc.c3b(0x6c,0x01,0x01),
                dimensions = cc.size(160, 32)
            })
            itemNode:addChild(lblUseCost)

            local count = NetworkResData:getGoodsCountByModelId(item.SellGoodsModelId)
            local needCount = self:getComposeCount(item)
            local textStr = "";
            if needCount > 0 then
                textStr = string.format(TR("(拥有:%d/%d)"), count, needCount)
            else
                if ResourceSubIsEquip(item.SellResourceTypeSub) then
                    count = NetworkResData:getEquipCountByModelId(item.SellGoodsModelId)
                end
                textStr = string.format(TR("(拥有:%d)"), count)
            end
            -- 目标 Goods 数量
            local lblGoodsNum = ui.newLabel({
                text = textStr,
                x = (220),
                y = (28),
                font = _FONT_DEFAULT,
                size = (22),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = ColorList.ccBlack,
                dimensions = cc.size(190, 32)
            })
            itemNode:addChild(lblGoodsNum)

            local btnImage = "c_7.png"
            local btnText = TR("购买")
            local txtColor = ColorList.ccWhite
            local outColor = ColorList.ccOutline
            if item.IsSell == Exchange.Unabled then
                btnImage = "c_7.png"
                btnText = TR("已售")
                txtColor = cc.c3b(0xA8, 0xA8, 0xA8)
                outColor = nil
            end
            local btnPurchase = ui.newButton({
                normalImage = btnImage,
                position = cc.p(400, 75),
                text = btnText,
                fontSize = (26),
                textColor = txtColor,
                outlineColor = outColor,
                clickAction = function()
                    if item.IsSell == Exchange.Unabled then
                        return
                    end
                    if checkBagSpace() == false then
                        return
                    end
                    if self:isCanExchangeGoods(item)  then
                        self.mExchangeId = item.Id
                        self:requestBuyGoods()
                    end
                end
            })
            if item.IsSell == Exchange.Unabled then
                btnPurchase:setTouchEnabled(false)
            end
            itemNode:addChild(btnPurchase)

            -- 把购买按钮保存在数据列表中，用于新手引导
            item.purchaseBtn = btnPurchase
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
end

function LimitStoreScene:createListView()
    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(1040, 394))
    self.mListView:setPosition(cc.p(31.5, 108))
    self.mListView:setTouchEnabled(false)
    self.mParentLayer:addChild(self.mListView)
end

function LimitStoreScene:updateLayer()
    local index = math.min(self.mGoldCount, TraderRefreshModel.items_count)
    local count = TraderRefreshModel.items[index].price
    self.mBkgLayer:refreshPlayerAttrs()
end

function LimitStoreScene:isCanExchangeGoods(item)
    local rets = true
    local propsName = GetResourceName(item.BuyResourceTypeSub, item.BuyGoodsModelId)
    local player = NetworkResData:getPlayerInfo()
    if item.BuyResourceTypeSub == ResourcetypeSub.eDiamond then
        if player.Diamond < item.price then
             ShowBuyDiamondHint()
             return false
        end
    end

    return rets
end

function LimitStoreScene:updateShopGoodsList(goods)
    for _, v in pairs(self.mShopGoodsList) do
        if v.Id == self.mExchangeId then
            v.IsSell = Exchange.Unabled
            break
        end
    end
end

function LimitStoreScene:getComposeCount(item)
    if item.SellResourceTypeSub == ResourcetypeSub.eHeroDebris or
            item.SellResourceTypeSub == ResourcetypeSub.eEquipmentDebris then
        return GoodsModel.items[item.SellGoodsModelId].maxNum
    end
    return 0
end

-----------------------------------------------------
---网络请求和响应
-----------------------------------------------------
function LimitStoreScene:requestBaseInfo()
    LoadingWait:begin(self)
    HttpRequest("TraderInfo","GetInfo",{},handler(self, self.responseBaseInfo))
end
function LimitStoreScene:responseBaseInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mGetBaseInfo = true
        self.mGoldCount = response.Value.GoldCount
        self.mShopGoodsList = clone(response.Value.TraderGoodsList)
        self.mCellCount = math.ceil(table.maxn(self.mShopGoodsList) / 2)
        self.mRefershTimer = response.Value.OpenDate - response.TimeTick
        self:updateLayer()
        self:refreshListView()
    end
end

function LimitStoreScene:requestRefreshtGoodsList(type)
    --[[参数说明:
    --  Byte:刷新类型(1:免费刷新2:道具刷新3:钻石刷新)
     ]]
    LoadingWait:begin(self)
    HttpRequest("TraderInfo","RefreshtGoodsList",{type},handler(self, self.responseRefreshtGoodsList))
end

function LimitStoreScene:responseRefreshtGoodsList(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mShopGoodsList = clone(response.Value.TraderGoodsList)
        self.mCellCount = math.ceil(table.maxn(self.mShopGoodsList) / 2)
        self.mGoldCount = response.Value.GoldCount
        self:updateLayer()
        self:refreshListView()
    end
end

--- 兑换购买商品
function LimitStoreScene:requestBuyGoods()
    LoadingWait:begin(self)
    --[[参数说明:
    --  Int32:商品编号
    ]]
    HttpRequest("TraderInfo","BuyGoods",{self.mExchangeId},handler(self, self.responseBuyGoods))
end

function LimitStoreScene:responseBuyGoods(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self:updateShopGoodsList()
        self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
        ShowRewardGoods(response.Value.BaseGetGameResourceList)
        self:refreshListView()
    end
end

return LimitStoreScene
