--[[
    文件名：GodDomainExchangeLayer
    描述：天空之城兑换
    创建人：yuechunlin
    创建时间：2017.01.09
--]]

-- 刷新的类型
local RefershType = {
    Free        = 1,    -- 免费刷新
    Props       = 2,    -- 刷新令刷新
    Diamond     = 3     -- 钻石刷新
}

local  GodDomainExchangeLayer = class("GodDomainExchangeLayer", function( callback )
    return display.newLayer()
end)

function GodDomainExchangeLayer:ctor( callback )
    self.mCallBack = callback

    -- 页面显示的数据
    self.mStoreInfo = {}

    self.mIsShowHint = false

    -- 背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite        = "c_25.jpg",
        title           = TR("兑换奖励"),
        closeBtnImage   = "c_15.png",
        useBgAsParent   = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond,ResourcetypeSub.eGold, ResourcetypeSub.eGodDomainGlory},
        returnAction    = function()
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

    self:requestStoreInfo()
end

function GodDomainExchangeLayer:createUI()
    local tempSprite = self.mBkgLayer:getBackgroundSprite()

    -- 该页面特有的背景图
    local bgSprite = cc.Scale9Sprite:create("smsd_1.png")
    bgSprite:setContentSize(cc.size(1119,595))
    bgSprite:setPosition(cc.p(566, 295))
    tempSprite:addChild(bgSprite)
    self.mParentLayer = bgSprite

    -- 刷新按钮
    local buttonRefersh = ui.newButton({
        normalImage = "c_7.png",
        position    = cc.p(830, 45),
        text        = TR("刷 新 x 1"),
        clickAction = function()
            local useDiamond = self.mStoreInfo.RefreshUseDiamond and self.mStoreInfo.RefreshUseDiamond[1]
            local useResource = self.mStoreInfo.RefreshUseResource and self.mStoreInfo.RefreshUseResource[1]
            local needDia = (useDiamond and (useDiamond.Count or useDiamond.num)) or 20
            local tokenModelId = (useResource and (useResource.ModelId or useResource.modelId)) or 16050010
            local tokenCount = NetworkResData:getGoodsCountByModelId(tokenModelId) or 0
            if (NetworkResData:getPlayerInfo().Diamond or 0) < needDia and tokenCount <= 0 then
                ui.showFlashView({parent = self, text = TR("钻石不足！"),})
                return
            end
            self:requestRefreshtGoodsList()
        end
    })
    self.mParentLayer:addChild(buttonRefersh)
    self.mBtnRefresh = buttonRefersh

    -- 免费刷新次数提示
    self.mFreeRefershLabel = ui.newLabel({
        text        = TR("拥有刷新令:{06ff00}0"),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    self.mFreeRefershLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mFreeRefershLabel:setPosition(cc.p(725, 45))
    self.mParentLayer:addChild(self.mFreeRefershLabel)
  
    --可以兑换的物品列表
    self:createListView()
end

--可以兑换的物品列表
function GodDomainExchangeLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(false)
    self.mListView:setContentSize(cc.size(1000, 440))
    self.mListView:setPosition(cc.p(65,110))
    self:refreshListView(self.mListView)
    self.mParentLayer:addChild(self.mListView)
end

-- 刷新可兑换物品列表
function GodDomainExchangeLayer:refreshListView(isJumpToTop)
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()

    -- 需要显示的数据
    local shopGoodsList = self.mStoreInfo.GoodsInfo
    if not shopGoodsList or not next(shopGoodsList) then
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

            local sellGoods = item.Goods[1]
            local useGoods = item.Consume[1]

            local name = GetResourceName(sellGoods.ResourceTypeSub, sellGoods.ModelId)
            local quality = GetResourceQuality(sellGoods.ResourceTypeSub, sellGoods.ModelId)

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
                text        = name,
                font        = _FONT_PANGWA,
                size        = 24,
                color       = GetColorByQuality(quality, 1),
                needOutLine = true,
            })
            goodsNameLabel:setAnchorPoint(cc.p(0, 0.5))
            goodsNameLabel:setPosition(cc.p(130, 80))
            itemNode:addChild(goodsNameLabel)

            --创建卡牌
            local tempCard = createCardNode({
                resourceTypeSub = sellGoods.ResourceTypeSub,    -- 资源类型
                modelId         = sellGoods.ModelId,            -- 模型Id
                num             = sellGoods.Count,              -- 资源数量
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum},
                isTouch         = true,                         --是否可点击
                target          = self,                         --该界面弹出的父节点
            })
            tempCard:setPosition(cc.p(65, 60))
            itemNode:addChild(tempCard)

            -- 兑换该商品的需要消耗的物品图标
            local iconSprite = ui.newSprite(getDaibiImage(useGoods.ResourceTypeSub, useGoods.ModelId))
            iconSprite:setPosition(cc.p(140, 40))
            itemNode:addChild(iconSprite)

            -- 兑换该商品的需要消耗的物品的数量
            local lblUseCost = ui.newLabel({
                text            = tostring(useGoods.Count),
                x               = 160,
                y               = 60,
                font            = _FONT_PANGWA,
                size            = 22,
                color           = cc.c3b(0x6c, 0x01, 0x01),
            })
            lblUseCost:setAnchorPoint(cc.p(0, 0.5))
            lblUseCost:setPosition(cc.p(160, 40))
            itemNode:addChild(lblUseCost)

            -- 购买按钮
            local purchaseBtn = ui.newButton({
                normalImage ="c_76.png",
                position    = cc.p(400, 65),
                text        = (item.IfCanBuy == 1) and TR("购买") or TR("已售"),
                fontSize    = 26,
                textColor   = (item.IfCanBuy == 1) and ColorList.ccWhite or cc.c3b(0xA8, 0xA8, 0xA8),
                clickAction = function()
                    if item.IfCanBuy == 0 then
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

            if item.IfCanBuy == 0 then
                purchaseBtn:setTouchEnabled(false)
            end
            itemNode:addChild(purchaseBtn)
        end
    end

    if isJumpToTop then
        self.mListView:jumpToTop()
    end
end

-- 判断商店中的该条目是否可以兑换
function GodDomainExchangeLayer:isCanExchangeGoods(item)
    local ret = true
    local tips = ""

    for i,v in ipairs(item.Consume) do
        local Count = GetResourceCount(v.ResourceTypeSub, v.ModelId)
        if v.Count > Count then
            ret = false
            tips = string.format(TR("%s不足，无法兑换"),GetResourceName(v.ResourceTypeSub, v.ModelId))
            break
        end
    end

    if ret == false then
        ui.showFlashView({text = tips})
    end

    return ret
end

-- 刷新页面
function GodDomainExchangeLayer:updateLayer()
    self.mBkgLayer:refreshPlayerAttrs()

    -- 根据当前商店信息刷新
    local function updateByStoreInfo(storeInfo)
        if not storeInfo then
            return
        end

        local resItem = storeInfo.RefreshUseResource and storeInfo.RefreshUseResource[1]
        local diaItem = storeInfo.RefreshUseDiamond and storeInfo.RefreshUseDiamond[1]
        local needToken = (resItem and (resItem.Count or resItem.num)) or 1
        local needDia = (diaItem and (diaItem.Count or diaItem.num)) or 20
        local tokenCount = resItem and NetworkResData:getGoodsCountByModelId(resItem.ModelId or resItem.modelId or 16050010) or 0
        if tokenCount and tokenCount >= needToken then
            self.mFreeRefershLabel:setString(string.format(TR("拥有刷新令: {06ff00}%d"), tokenCount))
        else
            self.mFreeRefershLabel:setString(string.format(TR("消耗{06ff00}%d{ffffff}{%s}刷新一次"),
                needDia, GetPlayerAttrImage(ResourcetypeSub.eDiamond)))
        end
    end
    self.mBtnRefresh:setVisible(true)
    updateByStoreInfo(self.mStoreInfo)
end

-- 普通商店中下一次刷新需要使用钻石的提示
function GodDomainExchangeLayer:useDiamondHint()
    local resItem = self.mStoreInfo and self.mStoreInfo.RefreshUseResource and self.mStoreInfo.RefreshUseResource[1]
    local tokenCount = resItem and NetworkResData:getGoodsCountByModelId(resItem.ModelId or resItem.modelId or 16050010) or 0
    if not self.mIsShowHint and tokenCount == 0 then
        self.mIsShowHint = true
        ui.showFlashView({parent = self, text = TR("下次刷新将花费钻石!")})
    end
end

-- 获取刷新商店的类型
function GodDomainExchangeLayer:getRefreshType()
    -- 根据当前商店信息刷新
    local function getTypeStoreInfo(storeInfo)
        if not storeInfo then
            return
        end

        local useDiamond = storeInfo.RefreshUseDiamond[1]
        local useResource = storeInfo.RefreshUseResource[1]
        
        local tokenCount = NetworkResData:getGoodsCountByModelId(useResource.ModelId)
        if tokenCount >= useResource.Count then
            return RefershType.Props
        else
            if NetworkResData:getPlayerInfo().Diamond >= useDiamond.Count then
                return RefershType.Diamond
            else
                local chargeLayer = require("Store.RechargeHintLayer").new()
                self:addChild(chargeLayer)
                return
            end
        end
        return
    end

    return getTypeStoreInfo(self.mStoreInfo)
end

--  ========================= 网络请求和响应 =========================
--- 获取普通商店的信息
function GodDomainExchangeLayer:requestStoreInfo()
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GodDomainShopInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo = response.Value

            -- 判断是否需要显示使用钻石刷新的提示
            local tokenCount = NetworkResData:getGoodsCountByModelId(self.mStoreInfo.RefreshUseResource[1].modelId)
            if tokenCount == 0 then
                self.mIsShowHint = true
            end

            self:updateLayer()
            self:refreshListView(true)
        end
    end)
end

--- 刷新普通神秘商店商品列表
function GodDomainExchangeLayer:requestRefreshtGoodsList()
    local tempType = self:getRefreshType()
    if not tempType then
        return
    end
    
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "RefreshGodDomainShop", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo.GoodsInfo = response.Value.GoodsInfo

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
function GodDomainExchangeLayer:requestMysteryShopBuyGoods(goodsItem)
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GodDomainBuyShopGoods", {goodsItem.Index}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            for i,v in ipairs(self.mStoreInfo.GoodsInfo) do
                if v.Index == response.Value.Index then
                    v.IfCanBuy = response.Value.IfCanBuy
                    break
                end 
            end

            ShowRewardGoods(response.Value.BaseGetGameResourceList)

            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.eGodDomainGlory})

            self:refreshListView()
        end
    end)
end

return GodDomainExchangeLayer