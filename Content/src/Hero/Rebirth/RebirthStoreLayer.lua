--[[
    文件名：RebirthStoreLayer
	描述：炼体商店
	创建人：yangdonglin
	创建时间：2016.12.11
--]]

-- 刷新的类型
local RefershType = {
    Free = 1,  -- 免费刷新
    Props = 2, -- 刷新令刷新
    Diamond = 3 -- 钻石刷新
}

-- 商店物品是否可以购买的状态
local Exchange = {
    Enabled = 0, -- 可以购买
    Unabled = 1  -- 已购买
}

local scheduler = cc.Director:getInstance():getScheduler()

local  RebirthStoreLayer = class("RebirthStoreLayer", function(param)
    return display.newLayer()
end)

function RebirthStoreLayer:ctor(param)

    self.mIsShowHint = false
    -- 获取与上阵人物有羁绊的人物列表, 资质为橙将以上
    self.mInFormationPrHeroList = NetworkResData:getInFormationPrHeroModel(13)
    self.mCallBack = param and param.callback
    --获取已经上阵的人物
    self.mFormationHeroModel = NetworkResData:getFormationHeroModel()

    -- 页面显示的数据
    local tempItem = RebornConfig.items[1]
    self.mStoreInfo = {
        normalStore = nil, -- 普通商店的数据(从服务器获取)

        normalRefreshUse = {  -- 普通商店刷新的消耗（使用其中的一种）
            useResource = AnalysisStrResList(tempItem.refreshUseResource),
            useDiamondCount = tempItem.refreshUseDiamond,
        },
      
    }

    -- 背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "c_25.jpg",
        title = TR("转生商店"),
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond,ResourcetypeSub.eGold,ResourcetypeSub.eRebornCoin},
        returnAction = function()
            if self.mCallBack then
                self.mCallBack()
            end
            self:removeFromParent()
        end
    })
    self:addChild(self.mBkgLayer)
    ui.registerSwallowTouch({node = self.mBkgLayer,swallowTouch = true})
    -- 创建页面控件
    self:createUI()
end

function RebirthStoreLayer:onEnterTransitionFinish()
    if not self.mScheduleHandle then
        self.mScheduleHandle = scheduler:scheduleScriptFunc(function()
            local currTime = NetworkResData:getCurrentTime()

            -- 返回是否需要重新请求服务器获取商店数据
            local function dealStoreInfo(storeInfo)
                if not storeInfo then
                    return
                end
                local tempTime = storeInfo.LastFreshDate or 0
                if tempTime < currTime then  -- 需要重新请求服务器获取商店数据
                    return true
                end
                -- 刷新倒计时时间
                if self.mRefershTimeLabel then
                    self.mRefershTimeLabel:setString(formatTimeEx(tempTime - currTime))
                end
            end

            if dealStoreInfo(self.mStoreInfo.normalStore) then
                self:requestStoreInfo()
            end
          
        end, 1.0, false)
    end

    self:requestStoreInfo()
end

function RebirthStoreLayer:onExit()
    if self.mScheduleHandle then
        local tempScheduleHandle = self.mScheduleHandle
        self.mScheduleHandle = nil
        scheduler:unscheduleScriptEntry(tempScheduleHandle)
    end
end

function RebirthStoreLayer:createUI()
    -- self:testRebirthGoods(1000)
    local tempSprite = self.mBkgLayer:getBackgroundSprite()

    -- 该页面特有的背景图
    local bgSprite = cc.Scale9Sprite:create("smsd_1.png")
    bgSprite:setContentSize(cc.size(1119,595))
    bgSprite:setPosition(cc.p(566, 295))
    tempSprite:addChild(bgSprite)
    self.mParentLayer = bgSprite

    -- 转化按钮
    local btnSmsd = ui.newButton({
        normalImage = "c_7.png",
        text = TR("去分解"),
        position = cc.p(360, 35),
        clickAction = function()
            self:removeFromParent()
            
            local rebirthLayer = require("Hero.Rebirth.RebirthBagLayer").new()
            display.getRunningScene():addChild(rebirthLayer)
        end
    })
    self.mParentLayer:addChild(btnSmsd)
    local player1 = NetworkResData:getPlayerInfo()
    -- 刷新按钮
    local buttonRefersh = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(830,35),
        text = TR("刷 新 x 1"),
        fontSize = 25,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
                local tempStoreInfo = self.mStoreInfo.normalStore
                local tempUseInfo = self.mStoreInfo.normalRefreshUse
                local tokenCount = NetworkResData:getGoodsCountByModelId(tempUseInfo.useResource[1].modelId)
                if player1.Diamond < tempUseInfo.useDiamondCount  and tempStoreInfo.FreeCount <= 0 and tokenCount <= 0 then
                    ui.showFlashView({parent = self, text = TR("钻石不足！"),})
                    return
                end
                self:requestRefreshtGoodsList()
        end
    })
    self.mParentLayer:addChild(buttonRefersh)
    self.mBtnRefresh = buttonRefersh

    -- 剩余刷新时间:
    local lblRefershTimeTitle = ui.newLabel({
        text = TR("剩余时间:"),
        x = (310),
        y = (76),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    self.mParentLayer:addChild(lblRefershTimeTitle)
    -- 剩余刷新时间的倒计时
    self.mRefershTimeLabel = ui.newLabel({
        text = "00:00:00",
        x = (360),
        y = (77),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0x06, 0xff, 0x00),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    self.mRefershTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mParentLayer:addChild(self.mRefershTimeLabel)
    -- 免费刷新次数提示
    self.mFreeRefershLabel = ui.newLabel({
        text = TR("免费刷新次数:{06ff00}0"),
        x = (825),
        y = (76),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        needShadow = true,
    })
    self.mParentLayer:addChild(self.mFreeRefershLabel)
  
    --可以兑换的物品列表
    self:createListView()
    self:refreshListView(true)
    self:updateLayer()
end

--可以兑换的物品列表
function RebirthStoreLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(false)
    self.mListView:setContentSize(cc.size(1000, 440))
    self.mListView:setPosition(cc.p(65,110))
    self:refreshListView(self.mListView)
    self.mParentLayer:addChild(self.mListView)
end

-- 刷新可兑换物品列表
function RebirthStoreLayer:refreshListView(isJumpToTop)
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()

    self.mShopGoodsList = {}
    -- 需要显示的数据
    local shopGoodsList = self.mStoreInfo.normalStore and self.mStoreInfo.normalStore.RebornShopGoodsData
    
    if not shopGoodsList or #shopGoodsList == 0 then
        return
    end

    local itemSize = cc.size(1000, 440)
    for pageIndex = 1, math.ceil(#shopGoodsList / 8 ) do  -- 每页显示8个
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(itemSize)
        self.mListView:pushBackCustomItem(lvItem)

        for index = 1, 8 do
            local item = shopGoodsList[(pageIndex - 1) * 8 + index]
            if not item then
                break
            end
            local name = GetResourceName(item.SellResourceTypeSub, item.SellGoodsModelId)
            local quality = GetResourceQuality(item.SellResourceTypeSub, item.SellGoodsModelId)

            -- 条目所在的列、行
            local tempRow, tempCol = math.mod(index - 1, 2), math.floor((index - 1) / 2)
            -- 创建该条目显示控件的parent
            local itemNodeSize = cc.size(itemSize.width / 2, itemSize.height / 4)
            
            local itemNode  = ccui.Layout:create()
            itemNode:setContentSize(itemNodeSize)
            itemNode:setAnchorPoint(cc.p(0, 1))
            itemNode:setPosition(cc.p(tempRow * itemNodeSize.width, itemSize.height - tempCol * itemNodeSize.height))
            lvItem:addChild(itemNode)

            -- 分割线
            local separator = cc.Scale9Sprite:create("c_40.png")
            separator:setPreferredSize(cc.size(itemNodeSize.width, 4))
            separator:setPosition(cc.p(itemNodeSize.width / 2, 5))
            itemNode:addChild(separator)

            -- 商品的名称
            local goodsNameLabel = ui.newLabel({
                text = name,
                font = isNeedDefault(item.SellGoodsModelId) and _FONT_DEFAULT or _FONT_TITLE,
                size = 23,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = GetColorByQuality(quality, 1),
                x = 225,
                y = 92,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                dimensions = cc.size(200, 32)
            })
            itemNode:addChild(goodsNameLabel)

            --创建卡牌
            local tempCard = createCardNode({
                resourceTypeSub = item.SellResourceTypeSub, -- 资源类型
                modelId = item.SellGoodsModelId,  -- 模型Id
                num = item.SellNum, -- 资源数量
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum},
                isTouch = true, --是否可点击
                target = self, --该界面弹出的父节点
            })
            tempCard:setPosition(cc.p(65, 60))
            itemNode:addChild(tempCard)

            -- 兑换该商品的需要消耗的物品图标
            local buyIcon = GetPlayerAttrImage(ResourcetypeSub.eRebornCoin)
            if item.BuyGoodsModelId > 0 then
                local buyGoodsModel = GoodsModel.items[item.BuyGoodsModelId]
                -- Todo
            else
                if item.BuyResourceTypeSub == ResourcetypeSub.eDiamond then
                    buyIcon = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
                elseif item.BuyResourceTypeSub == ResourcetypeSub.eGold then
                    buyIcon = GetPlayerAttrImage(ResourcetypeSub.eGold)
                end
            end
            local iconSprite = cc.Sprite:create(buyIcon)
            iconSprite:setPosition(cc.p(140, 58))
            itemNode:addChild(iconSprite)

            -- 兑换该商品的需要消耗的物品的数量
            local lblUseCost = ui.newLabel({
                text = tostring(item.BuyNum),
                x = 240,
                y = 60,
                font = _FONT_DEFAULT,
                size = 22,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = cc.c3b(0x6c, 0x01, 0x01),
                dimensions = cc.size(160, 32)
            })
            itemNode:addChild(lblUseCost)
            local count = 0
            if not self:isRebornTing(item) then
                count = NetworkResData:getGoodsCountByModelId(item.SellGoodsModelId)
            else
                count = NetworkResData:getRebornCountByModelId(item.SellGoodsModelId)
            end
            local textStr  = string.format(TR("(拥有:%d)"), count)
            -- 目标 Goods 数量
            local goodsNumLabel = ui.newLabel({
                text = textStr,
                x = (220),
                y = (26),
                font = _FONT_DEFAULT,
                size = (22),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                color = ColorList.ccBlack,
                dimensions = cc.size(190, 32)
            })
            itemNode:addChild(goodsNumLabel)

            -- 购买按钮
            local purchaseBtn = ui.newButton({
                normalImage ="c_7.png",
                position = cc.p(400, 65),
                text = (item.IsSell == Exchange.Unabled) and TR("已售") or TR("购买"),
                fontSize = 26,
                textColor = (item.IsSell == Exchange.Unabled) and cc.c3b(0xA8, 0xA8, 0xA8) or ColorList.ccWhite,
                outlineColor = (item.IsSell ~= Exchange.Unabled) and ColorList.ccOutline or nil,
                clickAction = function()
                    if item.IsSell == Exchange.Unabled then
                        return
                    end
                    
                    if checkBagSpace() == false then
                        return
                    end

                    if self:isCanExchangeGoods(item) then
                        self:requestMysteryShopBuyGoods(item)
                    end
                end
            })
            if item.IsSell == Exchange.Unabled then
                purchaseBtn:setTouchEnabled(false)
            end
            itemNode:addChild(purchaseBtn)

            -- 显示推荐标签
            local equipModelId = item.SellGoodsModelId
            if item.SellResourceTypeSub == ResourcetypeSub.eHeroDebris then
                local goods = GoodsModel.items[equipModelId]
                if goods then
                    equipModelId = goods.outputModelID
                end
            end

            if self.mFormationHeroModel[equipModelId] then
                local tempSprite = cc.Sprite:create("c_255.png")
                tempSprite:setPosition(cc.p(80, 70))
                tempCard:addChild(tempSprite)
            else
                if self.mInFormationPrHeroList[equipModelId] then
                    local tempSprite = cc.Sprite:create("c_256.png")
                    tempSprite:setPosition(cc.p(80, 70))
                    tempCard:addChild(tempSprite)
                end

            end

            -- 把购买按钮保存在数据列表中，用于新手引导
            item.purchaseBtn = purchaseBtn

            -- 保存按钮用于新手引导
            self.mShopGoodsList[(pageIndex - 1) * 8 + index] = item
        end
    end
    if isJumpToTop then 
        self.mListView:jumpToTop()
    end
end

-- 判断商店中的该条目是否可以兑换
function RebirthStoreLayer:isCanExchangeGoods(item)
    local props
    local rets = true
    local propsName = GetResourceName(item.BuyResourceTypeSub, item.BuyGoodsModelId)
    local player = NetworkResData:getPlayerInfo()
    if item.BuyResourceTypeSub == ResourcetypeSub.eDiamond then
        if player.Diamond < item.BuyNum then
            rets = false
        end
    elseif item.BuyResourceTypeSub == ResourcetypeSub.eGold then
        if player.Gold < item.BuyNum then
            rets = false
        end
    elseif item.BuyResourceTypeSub == ResourcetypeSub.eRebornCoin then
        if player.RebornCoin < item.BuyNum then
            -- print(player.HeroCoin)
            rets = false
        end
    else
        if item.BuyGoodsModelId == 0 then
            props = NetworkResData:getPropsByResourceTypeSub(item.BuyResourceTypeSub)
        else
            props = NetworkResData:getGoodsItemByModelId(item.BuyGoodsModelId)
        end
        if not props or (props and props.Num < item.BuyNum) then
            rets = false
        end
    end
    if rets == false then
        ui.showFlashView({parent = self, image = nil, text = string.format(TR("%s不足，无法兑换!"), propsName)})
    end
    return rets
end

-- 刷新页面
function RebirthStoreLayer:updateLayer()
    self.mBkgLayer:refreshPlayerAttrs()

    -- 根据当前商店信息刷新
    local function updateByStoreInfo(storeInfo, refreshUseInfo)
        if not storeInfo then
            return
        end

        if storeInfo.FreeCount and storeInfo.FreeCount > 0 then
            self.mFreeRefershLabel:setPosition(cc.p(825,76))
            self.mFreeRefershLabel:setString(string.format(TR("免费刷新次数:{06ff00}%d"), storeInfo.FreeCount))
        else
            local tokenCount = NetworkResData:getGoodsCountByModelId(refreshUseInfo.useResource[1].modelId)
            if tokenCount and tokenCount >= refreshUseInfo.useResource[1].count then
                self.mFreeRefershLabel:setPosition(cc.p(825,76))
                self.mFreeRefershLabel:setString(string.format(TR("拥有刷新令:{06ff00}%d"),tokenCount))
            else
                self.mFreeRefershLabel:setPosition(cc.p(825,76))
                self.mFreeRefershLabel:setString(string.format(TR("消耗{06ff00}%d{ffffff}{%s}刷新一次"),
                    refreshUseInfo.useDiamondCount, GetPlayerAttrImage(ResourcetypeSub.eDiamond)))
            end
        end
    end
    self.mBtnRefresh:setVisible(true)
    updateByStoreInfo(self.mStoreInfo.normalStore, self.mStoreInfo.normalRefreshUse)
end

-- 普通商店中下一次刷新需要使用钻石的提示
function RebirthStoreLayer:useDiamondHint()
    local tokenCount = NetworkResData:getGoodsCountByModelId(self.mStoreInfo.normalRefreshUse.useResource[1].modelId)
    if not self.mIsShowHint and self.mStoreInfo.normalStore.FreeCount == 0 and tokenCount == 0 then
        self.mIsShowHint = true
        ui.showFlashView({parent = self, image = nil, text = TR("下次刷新将花费钻石!")})
    end
end

-- 判断是否是炼体材料
function RebirthStoreLayer:isRebornTing(item)
    if item.SellResourceTypeSub == ResourcetypeSub.eRebornGoods then
        return true
    elseif item.SellResourceTypeSub == ResourcetypeSub.eFunctionProps then
        return false
    end
    return false
end

-- 获取刷新商店的类型
function RebirthStoreLayer:getRefreshType()
    local ret = RefershType.Free
    -- 根据当前商店信息刷新
    local function getTypeStoreInfo(storeInfo, refreshUseInfo)
        if not storeInfo then
            return
        end

        local type = RefershType.Free
        if not storeInfo.FreeCount or storeInfo.FreeCount <= 0 then  -- 没有免费刷新次数了
            local tokenCount = NetworkResData:getGoodsCountByModelId(refreshUseInfo.useResource[1].modelId)
            if tokenCount >= refreshUseInfo.useResource[1].count then
                type = RefershType.Props
            else
                type = RefershType.Diamond
            end
        end

        if type == RefershType.Diamond then
            local player = NetworkResData:getPlayerInfo()
            if  refreshUseInfo.useDiamondCount > player.Diamond  then
                self:addChild(require("Store.RechargeHintLayer").new())
                return
            end
        end
        return type
    end
    ret = getTypeStoreInfo(self.mStoreInfo.normalStore, self.mStoreInfo.normalRefreshUse)
    return ret
end

--  ========================= 网络请求和响应 =========================
--- 获取普通商店的信息
function RebirthStoreLayer:requestStoreInfo()
    LoadingWait:begin(self)
    HttpRequest("RebornShop", "GetInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo.normalStore = response.Value
            -- 判断是否需要显示使用钻石刷新的提示
            local tokenCount = NetworkResData:getGoodsCountByModelId(self.mStoreInfo.normalRefreshUse.useResource[1].modelId)
            if response.Value.FreeCount == 0 and tokenCount == 0 then
                self.mIsShowHint = true
            end
        end
        self:updateLayer()
        self:refreshListView(true)
    end)
end

--- 刷新普通神秘商店商品列表
function RebirthStoreLayer:requestRefreshtGoodsList()
    local tempType = self:getRefreshType()
    if not tempType then
        return
    end
    --[[参数说明:
    --  Byte:刷新类型(1:免费刷新2:道具刷新3:钻石刷新)
     ]]
    LoadingWait:begin(self)
    HttpRequest("RebornShop", "RefreshtGoodsList", {tempType}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            if self.mStoreInfo.normalStore then
                self.mStoreInfo.normalStore.FreeCount = response.Value.FreeCount
                self.mStoreInfo.normalStore.DiamondCount = response.Value.DiamondCount
                self.mStoreInfo.normalStore.FreeRefreshMax = response.Value.FreeRefreshMax
                self.mStoreInfo.normalStore.RebornShopGoodsData = response.Value.RebornShopGoodsData
            else
                self.mStoreInfo.normalStore = response.Value
            end
            self:updateLayer()
            self:refreshListView(true)
            self:useDiamondHint()
        end
    end)
end

--- 兑换购买普通商店商品
--[[
-- 参数
    goodsItem：兑换商品信息
 ]]
function RebirthStoreLayer:requestMysteryShopBuyGoods(goodsItem)
    LoadingWait:begin(self)
    HttpRequest("RebornShop", "RebornShopBuyGoods", {goodsItem.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            goodsItem.IsSell = Exchange.Unabled

            dump(response.Value.BaseGetGameResourceList)

            ShowRewardGoods(response.Value.BaseGetGameResourceList)
            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond,ResourcetypeSub.eGold,ResourcetypeSub.eRebornCoin})
            self:refreshListView()
        end
    end)
end

-- --测试转生货币
-- function RebirthStoreLayer:testRebirthGoods(num)
--     LoadingWait:begin(self)
--     HttpRequest("RebornShop", "GiveRebornCoin", {num}, function(response)
--         LoadingWait:ends()
--         if response and response.Status == 0 then
--             ui.showFlashView(TR("增加货币成功"))
--             self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond,ResourcetypeSub.eGold,ResourcetypeSub.eRebornCoin})
--         end
--     end)
-- end

return RebirthStoreLayer

