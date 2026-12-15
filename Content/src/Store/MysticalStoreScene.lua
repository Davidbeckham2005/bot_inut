--[[
   文件名：MysticalStoreScene.lua
   描述：神秘商店
   创建人：shuaixitao
   创建时间：2014.05.15
-- ]]
require("Config.MysteryshopConfig")
require("Config.TreasureDebrisModel")
local TabView = require("Common.TabView")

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

-- 神秘商店的类型
local StoreType = {
    eNormal = 1, -- 普通商店
    eSenior = 2, -- 高级商店
    eSVip = 3,
}

local scheduler = cc.Director:getInstance():getScheduler()

local  MysticalStoreScene = class("MysticalStoreScene", function()
    return ui.newScene("MysticalStoreScene")
end)

function MysticalStoreScene:ctor(onCloseClick)
    self.mIsShowHint = false
    -- 获取与上阵人物有羁绊的人物列表, 资质为橙将以上
    self.mInFormationPrHeroList = NetworkResData:getInFormationPrHeroModel(13)

    --获取已经上阵的人物
    self.mFormationHeroModel = NetworkResData:getFormationHeroModel()

    -- 页面显示的数据
    local tempItem = MysteryshopConfig.items[1]
    self.mStoreInfo = {
        normalStore = nil, -- 普通商店的数据(从服务器获取)
        seniorStore = nil, -- 高级商店的数据(从服务器获取)
        sVipStore   = nil,  -- SVIP神兵商店数据 (从服务器获取)

        normalRefreshUse = {  -- 普通商店刷新的消耗（使用其中的一种）
            useResource = AnalysisStrResList(tempItem.refreshUseResource),
            useDiamondCount = tempItem.refreshUseDiamond,
        },
        seniorRefreshUse = { -- 高级商店刷新的消耗（使用其中的一种）
            useResource = AnalysisStrResList(tempItem.seniorRefreshUseResource),
            useDiamondCount = tempItem.seniorRefreshUseDiamond,
        },
    }
    -- 但前显示的神秘商店类型
    self.mCurrStoreType = StoreType.eNormal

    -- 背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "c_25.jpg",
        title = "smsd_4.png",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        showPlayerAttrs = {ResourcetypeSub.eHeroCoin, ResourcetypeSub.eDiamond},
        returnAction = function()
        -- 关闭按钮执行不作同的操
        if onCloseClick then
            onCloseClick()
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBkgLayer)

    -- 创建页面控件
    self:createUI()

    -- 新手引导遮罩对象(防止在新手引导过程中玩家操作过快中断引导)
    self.mGuideLayer = require("Guide.GuideLayer").new()
    self.mGuideLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mGuideLayer)
end

function MysticalStoreScene:onEnterTransitionFinish()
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

            if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
                if dealStoreInfo(self.mStoreInfo.normalStore) then
                    self:requestNormalInfo()
                end
            elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
                if dealStoreInfo(self.mStoreInfo.seniorStore) then
                    self:requestSeniorGetInfo()
                end
            elseif self.mCurrStoreType == StoreType.eSVip then -- 高级商店
                -- 固定每日0点刷新，所以这里不需要再请求服务端时间
            end
        end, 1.0, false)
    end

    if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
        self:requestNormalInfo()
    elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
        self:requestSeniorGetInfo()
    elseif self.mCurrStoreType == StoreType.eSVip then -- 神兵商店
        self:requestSVipGetInfo()
    end
end

function MysticalStoreScene:onExit()
    if self.mScheduleHandle then
        local tempScheduleHandle = self.mScheduleHandle
        self.mScheduleHandle = nil
        scheduler:unscheduleScriptEntry(tempScheduleHandle)
    end
end

function MysticalStoreScene:createUI()
    local tempSprite = self.mBkgLayer:getBackgroundSprite()

    -- 该页面特有的背景图
    self.mParentLayer = cc.Sprite:create("smsd_5.png")
    self.mParentLayer:setPosition(cc.p(576, 308))
    tempSprite:addChild(self.mParentLayer)

    -- 创建页面切换按钮
    self:createTabView()

    -- 转化按钮
    local btnSmsd = ui.newButton({
        normalImage = "smsd_2.png",
        position = cc.p(115, 43),
        clickAction = function()
            game.replaceScene(require("Disassemble.DisassembleNewScene").new(), "CCtransitionCrossFade", 0.15)
        end
    })
    self.mParentLayer:addChild(btnSmsd)

    -- 刷新按钮
    local buttonRefersh = ui.newButton({
        normalImage = "c_79.png",
        position = cc.p(940,45),
        text = TR("刷 新"),
        fontSize = 25,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            if self.mCurrStoreType == StoreType.eNormal then  -- 普通商店
                local tempStoreInfo = self.mStoreInfo.normalStore
                local tempUseInfo = self.mStoreInfo.normalRefreshUse
                local tokenCount = NetworkResData:getGoodsCountByModelId(tempUseInfo.useResource[1].modelId)
                if tempStoreInfo.RefreshMysteryShopMaxNum <= tempStoreInfo.GoldCount and tempStoreInfo.FreeCount <= 0 and tokenCount <= 0 then
                    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                        ui.showFlashView({parent = self, text = TR("今天的刷新次数已达上限，提高会员等级可提高刷新次数上限～～"),})
                    else
                        ui.showFlashView({parent = self, text = TR("今天的刷新次数已达上限"),})
                    end
                    return
                end
                self:requestRefreshtGoodsList()
            elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
                self:requestSeniorRefreshtGoodsList()
            end
        end
    })
    self.mParentLayer:addChild(buttonRefersh)
    self.mBtnRefresh = buttonRefersh

    -- 剩余刷新时间的背景
    local timerBkg = cc.Sprite:create("smsd_3.png")
    timerBkg:setPosition(cc.p(540, 60))
    self.mParentLayer:addChild(timerBkg)
    -- 剩余刷新时间:
    local lblRefershTimeTitle = ui.newLabel({
        text = TR("剩余时间:"),
        x = (110),
        y = (16),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    timerBkg:addChild(lblRefershTimeTitle)
    -- 剩余刷新时间的倒计时
    self.mRefershTimeLabel = ui.newLabel({
        text = "00:00:00",
        x = (160),
        y = (17),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0x06, 0xff, 0x00),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    self.mRefershTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    timerBkg:addChild(self.mRefershTimeLabel)
    -- 免费刷新次数提示
    self.mFreeRefershLabel = ui.newLabel({
        text = TR("免费刷新次数:{06ff00}0"),
        x = (425),
        y = (16),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        needShadow = true,
    })
    timerBkg:addChild(self.mFreeRefershLabel)
    self.mTimerBkg = timerBkg

    -- 刷新消耗提示的背景
    local hintBkg = cc.Sprite:create("smsd_3.png")
    hintBkg:setPosition(cc.p(540, 30))
    self.mParentLayer:addChild(hintBkg)
    -- 刷新消耗提示
    self.mUseTokenLabel = ui.newLabel({
        text = string.format(TR("使用神秘刷新令{db_50010.png}或者花费%d{%s}可刷新一次"), self.mStoreInfo.normalRefreshUse.useDiamondCount, GetPlayerAttrImage(ResourcetypeSub.eDiamond)),
        x = (300),
        y = (22),
        size = (22),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        needShadow = true,
    })
    hintBkg:addChild(self.mUseTokenLabel)
    self.mHintBkg = hintBkg

   --[[ self.mArrow = cc.Sprite:create("c_35.png")
    self.mArrow:setPosition(cc.p(1136/2 - 18, 120))
    self.mParentLayer:addChild(self.mArrow)
    local act = cc.MoveBy:create(0.5,cc.p(0, -20))
    self.mArrow:runAction(cc.RepeatForever:create(cc.Sequence:create(act, act:reverse())))
    ]]
    self.mSVIPStroHint = ui.newLabel({
        text = TR("超级大妖的神兵之冢"),
        x = 580,
        y = 560,
        font = _FONT_TITLE,
        size = 30,
        color = ColorList.ccOranger,
        outlineColor = ColorList.ccBlack,
        needOutLine = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        needShadow = true,
    })
    self.mParentLayer:addChild(self.mSVIPStroHint)
    self.mSVIPStroHint:setVisible(false)
    --可以兑换的物品列表
    self:createListView()
end

-- 创建面板
function MysticalStoreScene:createTabView()
    local tabInfo = 
    {  
        [StoreType.eNormal] = {tag = StoreType.eNormal, text = "Shop\nThường"},
        [StoreType.eSenior] = {tag = StoreType.eSenior, text = "Shop\nCao Cấp"},
    }
--    if  NetworkResData:getPlayerInfo().Vip >= MysteryshopConfig.items[1].SVipShopSeeNeedVip then
--        tabInfo[StoreType.eSVip] = {tag = StoreType.eSVip, text = "神\n兵\n商\n店"}
--    end

    local function tabCellHandler(parent, idx)
        local oldPageType = self.mCurrStoreType
        self.mCurrStoreType = idx
        if idx == StoreType.eNormal and not self.mStoreInfo.normalStore then
           self:requestNormalInfo()
        elseif idx == StoreType.eSenior and not self.mStoreInfo.seniorStore then
            self:requestSeniorGetInfo()
        elseif idx == StoreType.eSVip and not self.mStoreInfo.sVipStore then
            self:requestSVipGetInfo()
        else
            if oldPageType ~= self.mCurrStoreType then
                self:refreshListView(true)
                self:updateLayer()
            end
        end
    end
    self.mTabCtrl = TabView.new({
        selectedImage  = "c_52.png",
        normalImage    = "c_51.png",
        cellSize       = cc.size(980, 430),
        tabMargin      = 10,
        tabPosition = TabView.eLeft, 
        tabAlign = TabView.eCenter,
        default  = self.mCurrStoreType,-- 默认选中页
        fontSize = 18, 
        itemScaleX = 1.2,
        itemScaleY = 1.2,
        titlePosRateY = 0.5,
        titlePosRateX = 0.6,
        cellHandler    = tabCellHandler,
        changedHandler = function(toIndex, fromIndex)

        end,
        tabList = tabInfo,
        checkChangePageHandler = function(tag)
            if tag == StoreType.eSenior then 
                 -- 判断高级商店是否已经开启
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eSeniorMysteryShop)
                if not isOpen then
                    ui.showFlashView{parent = self, text = retInfo.openMessage}
                    return false
                end
                return true
            else
                return true
            end
        end,
    })
    self.mTabCtrl:setAnchorPoint(cc.p(0, 0))
    self.mTabCtrl:setPosition(cc.p(30, 108))
    self.mParentLayer:addChild(self.mTabCtrl)
end

--可以兑换的物品列表
function MysticalStoreScene:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(false)
    self.mListView:setContentSize(cc.size(980, 430))
    self.mListView:setPosition(cc.p(65, 0))
    self:refreshListView(self.mListView)
    self.mTabCtrl:addChild(self.mListView)
end

-- 刷新可兑换物品列表
function MysticalStoreScene:refreshListView(isJumpToTop)
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()

    self.mShopGoodsList = {}
    -- 需要显示的数据
    local shopGoodsList = nil
    if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
        shopGoodsList = self.mStoreInfo.normalStore and self.mStoreInfo.normalStore.MysteryShopGoodsList
    elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
        shopGoodsList = self.mStoreInfo.seniorStore and self.mStoreInfo.seniorStore.MysteryShopGoodsList
    elseif self.mCurrStoreType == StoreType.eSVip then -- 神兵商店
        shopGoodsList = self.mStoreInfo.sVipStore and self.mStoreInfo.sVipStore.MysteryShopGoodsList
    end

    if not shopGoodsList or #shopGoodsList == 0 then
        return
    end

    local itemSize = cc.size(980, 430)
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
            local tempRow, tempCol = (index - 1) % 2, math.floor((index - 1) / 2)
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
            local buyIcon = GetPlayerAttrImage(ResourcetypeSub.eHeroCoin)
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

            local textStr = ""
            local canBuyCount = 0 
            if self.mCurrStoreType == StoreType.eSVip then
                canBuyCount = MysteryshopConfig.items[1].SVipShopPurchaseS - item.BuyCount
                textStr = string.format(TR("剩余可购:%d"), canBuyCount)
            else
                -- 显示玩家当前拥有该物品的数量
                local count = NetworkResData:getGoodsCountByModelId(item.SellGoodsModelId)
                local needCount = self:getComposeCount(item)
                if needCount > 0 then
                    textStr = string.format(TR("(拥有:%d/%d)"), count, needCount)
                else
                    textStr = string.format(TR("(拥有:%d)"), count)
                end
            end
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
                -- 新手引导逻辑开始
                    if index == 1 then -- 如果是第一个条目需要判断当前是否有指向购买的新手引导
                        local otherGuideId = GuideMng:getOtherGuideId()
                        if otherGuideId then
                            local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                            if eventId == 211 then -- 箭头指向神秘商店页面第一件商品后方的“兑换”按钮
                                self:nextStep(eventId, otherGuideId)
                            end
                        end
                    end
                    -- 新手引导逻辑结束

                    if self.mCurrStoreType == StoreType.eSVip then
                        if canBuyCount <= 0 then
                            ui.showFlashView({text = TR("今天的购买次数已经用完了")})
                            return
                        end
                        self:requestSVipMysteryShopBuyGoods(item)
                    end

                    if item.IsSell == Exchange.Unabled then
                        return
                    end
                    
                    if checkBagSpace() == false then
                        return
                    end

                    if self:isCanExchangeGoods(item) then
                        if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
                            self:requestMysteryShopBuyGoods(item)
                        elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
                            self:requestSeniorMysteryShopBuyGoods(item)
                        end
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
function MysticalStoreScene:isCanExchangeGoods(item)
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
    elseif item.BuyResourceTypeSub == ResourcetypeSub.eHeroCoin then
        if player.HeroCoin < item.BuyNum then
            print(player.HeroCoin)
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
function MysticalStoreScene:updateLayer()
    self.mBkgLayer:refreshPlayerAttrs()

    -- 根据当前商店信息刷新
    local function updateByStoreInfo(storeInfo, refreshUseInfo)
        if not storeInfo then
            return
        end

        if storeInfo.FreeCount and storeInfo.FreeCount > 0 then
            self.mFreeRefershLabel:setPosition(cc.p(425,16))
            self.mFreeRefershLabel:setString(string.format(TR("免费刷新次数:{06ff00}%d"), storeInfo.FreeCount))
        else
            local tokenCount = NetworkResData:getGoodsCountByModelId(refreshUseInfo.useResource[1].modelId)
            if tokenCount and tokenCount >= refreshUseInfo.useResource[1].count then
                self.mFreeRefershLabel:setPosition(cc.p(425,16))
                self.mFreeRefershLabel:setString(string.format(TR("拥有刷新令:{06ff00}%d"),tokenCount))
            else
                self.mFreeRefershLabel:setPosition(cc.p(425,22))
                self.mFreeRefershLabel:setString(string.format(TR("消耗{06ff00}%d{ffffff}{%s}刷新一次"),
                    refreshUseInfo.useDiamondCount, GetPlayerAttrImage(ResourcetypeSub.eDiamond)))
            end
        end

        if self.mUseTokenLabel then
            local tempStr = string.format(TR("使用神秘刷新令{db_50010.png}x%d 或者 %d{%s}可刷新一次"),
                refreshUseInfo.useResource[1].count, refreshUseInfo.useDiamondCount, GetPlayerAttrImage(ResourcetypeSub.eDiamond))
            self.mUseTokenLabel:setString(tempStr)
            self.mUseTokenLabel:setPositionY(22)
        end
    end

    self.mTimerBkg:setVisible(true)
    self.mHintBkg:setPositionY(25)
    self.mBtnRefresh:setVisible(true)
    self.mSVIPStroHint:setVisible(false)
    if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
        updateByStoreInfo(self.mStoreInfo.normalStore, self.mStoreInfo.normalRefreshUse)
    elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
        updateByStoreInfo(self.mStoreInfo.seniorStore, self.mStoreInfo.seniorRefreshUse)
    elseif self.mCurrStoreType == StoreType.eSVip then
        self.mSVIPStroHint:setVisible(true)
        self.mBtnRefresh:setVisible(false)
        self.mTimerBkg:setVisible(false)
        self.mHintBkg:setPositionY(45)
        if self.mUseTokenLabel then
            self.mUseTokenLabel:setPositionY(15)
            self.mUseTokenLabel:setString(TR("每日{06FF00}0点{FFFFFF}刷新，欢迎选购"))
        end
    end
end

-- 普通商店中下一次刷新需要使用钻石的提示
function MysticalStoreScene:useDiamondHint()
    local tokenCount = NetworkResData:getGoodsCountByModelId(self.mStoreInfo.normalRefreshUse.useResource[1].modelId)
    if not self.mIsShowHint and self.mStoreInfo.normalStore.FreeCount == 0 and tokenCount == 0 then
        self.mIsShowHint = true
        ui.showFlashView({parent = self, image = nil, text = TR("下次刷新将花费钻石!")})
    end
end

-- 合成一个物品需要的碎片数量
function MysticalStoreScene:getComposeCount(item)
    if item.SellResourceTypeSub == ResourcetypeSub.eHeroDebris or
            item.SellResourceTypeSub == ResourcetypeSub.eEquipmentDebris then
        return GoodsModel.items[item.SellGoodsModelId].maxNum
    end
    return 0
end

-- 获取刷新商店的类型
function MysticalStoreScene:getRefreshType()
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

    if self.mCurrStoreType == StoreType.eNormal then -- 普通商店
        ret = getTypeStoreInfo(self.mStoreInfo.normalStore, self.mStoreInfo.normalRefreshUse)
    elseif self.mCurrStoreType == StoreType.eSenior then -- 高级商店
        ret = getTypeStoreInfo(self.mStoreInfo.seniorStore, self.mStoreInfo.seniorRefreshUse)
    end
    return ret
end

--  ========================= 网络请求和响应 =========================
--- 获取普通商店的信息
function MysticalStoreScene:requestNormalInfo()
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "GetInfo", {}, function(response)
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
        -- 执行该页面当前的新手引导
        self:executeGuide()
    end)
end

--- 刷新普通神秘商店商品列表
function MysticalStoreScene:requestRefreshtGoodsList()
    local tempType = self:getRefreshType()
    if not tempType then
        return
    end
    --[[参数说明:
    --  Byte:刷新类型(1:免费刷新2:道具刷新3:钻石刷新)
     ]]
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "RefreshtGoodsList", {tempType}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            if self.mStoreInfo.normalStore then
                self.mStoreInfo.normalStore.FreeCount = response.Value.FreeCount
                self.mStoreInfo.normalStore.GoldCount = response.Value.GoldCount
                self.mStoreInfo.normalStore.RefreshMysteryShopMaxNum = response.Value.RefreshMysteryShopMaxNum
                self.mStoreInfo.normalStore.MysteryShopGoodsList = response.Value.MysteryShopGoodsList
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
function MysticalStoreScene:requestMysteryShopBuyGoods(goodsItem)
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "MysteryShopBuyGoods", {goodsItem.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            goodsItem.IsSell = Exchange.Unabled
            ShowRewardGoods(response.Value.BaseGetGameResourceList)
            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eHeroCoin, ResourcetypeSub.eDiamond})
            self:refreshListView()
        end
    end)
end

--- 获取高级商店的信息
function MysticalStoreScene:requestSeniorGetInfo()
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "SeniorGetInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo.seniorStore = response.Value
        end
        self:updateLayer()
        self:refreshListView(true)
    end)
end

--- 刷新高级商店商品列表
function MysticalStoreScene:requestSeniorRefreshtGoodsList()
    local tempType = self:getRefreshType()
    if not tempType then
        return
    end
    --[[参数说明:
    --  Byte:刷新类型(1:免费刷新2:道具刷新3:钻石刷新)
     ]]
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "SeniorRefreshtGoodsList", {tempType}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 and response.Value and response.Value.MysteryShopGoodsList then
            if self.mStoreInfo.seniorStore then
                self.mStoreInfo.seniorStore.MysteryShopGoodsList = response.Value.MysteryShopGoodsList
            else
                self.mStoreInfo.seniorStore = response.Value
            end
            self:updateLayer()
            self:refreshListView(true)
            self:useDiamondHint()
        end
    end)
end

--- 兑换购买高级商店商品
function MysticalStoreScene:requestSeniorMysteryShopBuyGoods(goodsItem)
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "SeniorMysteryShopBuyGoods", {goodsItem.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            goodsItem.IsSell = Exchange.Unabled
            ShowRewardGoods(response.Value.BaseGetGameResourceList)
            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eHeroCoin, ResourcetypeSub.eDiamond})
            self:refreshListView()
        end
    end)
end

--- 获取神兵商店的信息
function MysticalStoreScene:requestSVipGetInfo()
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "SVipGetInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 and response.Value and response.Value.MysteryShopGoodsList then
            self.mStoreInfo.sVipStore = response.Value
            table.sort(self.mStoreInfo.sVipStore.MysteryShopGoodsList, function(a,b)
                local aQuality = GetResourceQuality(a.SellResourceTypeSub, a.SellGoodsModelId)
                local bQuality = GetResourceQuality(b.SellResourceTypeSub, b.SellGoodsModelId)
                return aQuality > bQuality
             end)
            self:updateLayer()
            self:refreshListView(true)
        end
    end)
end


function MysticalStoreScene:requestSVipMysteryShopBuyGoods(item)

    if NetworkResData:getPlayerInfo().Diamond < item.BuyNum then
        self:addChild(require("Store.RechargeHintLayer").new())
        return
    end
    LoadingWait:begin(self)
    HttpRequest("MysteryShop", "SVipMysteryShopBuyGoods", {item.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            ShowRewardGoods(response.Value.BaseGetGameResourceList)
            -- 刷新剩余可购买的数量
            for i = 1, table.maxn(self.mStoreInfo.sVipStore.MysteryShopGoodsList) do
                local data = self.mStoreInfo.sVipStore.MysteryShopGoodsList[i]
                if data.Id == item.Id then
                    data.BuyCount = data.BuyCount + 1
                end
            end
            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eHeroCoin, ResourcetypeSub.eDiamond})
            self:refreshListView()
        end
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function MysticalStoreScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 211 then -- 箭头指向神秘商店页面第一件商品后方的“兑换”按钮
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function MysticalStoreScene:getGuideCrystalRect(eventId)
    if eventId == 211 then -- 箭头指向神秘商店页面第一件商品后方的“兑换”按钮
        if self.mShopGoodsList and #self.mShopGoodsList > 0 then
            return getControlWorldSpaceRect(self.mShopGoodsList[1].purchaseBtn)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function MysticalStoreScene:getClickRect(eventId)
    if eventId == 211 then -- 箭头指向神秘商店页面第一件商品后方的“兑换”按钮
        if self.mShopGoodsList and #self.mShopGoodsList > 0 then
            return getControlWorldSpaceRect(self.mShopGoodsList[1].purchaseBtn)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function MysticalStoreScene:nextStep(eventId, guideId)
    if eventId == 211 then -- 箭头指向神秘商店页面第一件商品后方的“兑换”按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return MysticalStoreScene

