--[[
    文件名：PetStoreLayer.lua
    描述：宠物商店
    创建人：yuechunlin
    创建时间：2017.03.23
--]]

-- 刷新的类型
local RefershType = {
    Free        = 1,    -- 免费刷新
    Props       = 2,    -- 刷新令刷新
    Diamond     = 3     -- 钻石刷新
}

local  PetStoreLayer = class("PetStoreLayer", function( callback )
    return display.newLayer()
end)

function PetStoreLayer:ctor( callback )
    self.mCallBack = callback

    -- 页面显示的数据
    self.mStoreInfo = {}

    -- 背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite        = "c_25.jpg",
        title           = TR("宠物商店"),
        closeBtnImage   = "c_15.png",
        useBgAsParent   = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetCoin},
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

function PetStoreLayer:createUI()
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
            self:requestRefreshtGoodsList()
        end
    })
    self.mParentLayer:addChild(buttonRefersh)
    self.mBtnRefresh = buttonRefersh

    self.mFreeRefreshTimeLabel = ui.newLabel({
        text        = string.format(TR("下次免费刷新%s%s"),ColorList.green, "00:00:00"),
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    self.mFreeRefreshTimeLabel:setPosition(cc.p(325, 45))
    self.mParentLayer:addChild(self.mFreeRefreshTimeLabel)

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
function PetStoreLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(false)
    self.mListView:setContentSize(cc.size(1000, 440))
    self.mListView:setPosition(cc.p(65,110))
    self.mParentLayer:addChild(self.mListView)
end

-- 刷新可兑换物品列表
function PetStoreLayer:refreshListView()
    if not self.mListView then
        return
    end
    self.mListView:removeAllItems()

    -- 需要显示的数据
    local shopGoodsList = self.mStoreInfo.PetShopGoodsList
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

            local sellGoods = AnalysisStrResList(item.OutResourceStr)[1]
            local useGoods = AnalysisStrResList(item.UseResourceStr)[1]

            local name = GetResourceName(sellGoods.resourcetypeSub, sellGoods.modelId)
            local quality = GetResourceQuality(sellGoods.resourcetypeSub, sellGoods.modelId)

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
                resourceTypeSub = sellGoods.resourcetypeSub,    -- 资源类型
                modelId         = sellGoods.modelId,            -- 模型Id
                num             = sellGoods.count,              -- 资源数量
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum},
                isTouch         = true,                         --是否可点击
                target          = self,                         --该界面弹出的父节点
            })
            tempCard:setPosition(cc.p(65, 60))
            itemNode:addChild(tempCard)

            -- 兑换该商品的需要消耗的物品图标
            local iconSprite = ui.newSprite(getDaibiImage(useGoods.resourcetypeSub, useGoods.modelId))
            iconSprite:setPosition(cc.p(140, 40))
            itemNode:addChild(iconSprite)

            -- 兑换该商品的需要消耗的物品的数量
            local lblUseCost = ui.newLabel({
                text            = tostring(useGoods.count),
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
                text        = (item.IsSell ~= 1) and TR("购买") or TR("已售"),
                fontSize    = 26,
                textColor   = ColorList.ccWhite,
                clickAction = function()
                    if item.IsSell == 1 then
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

            if item.IsSell == 1 then
                purchaseBtn:setEnabled(false)
            end
            itemNode:addChild(purchaseBtn)
        end
    end
end

-- 判断商店中的该条目是否可以兑换
function PetStoreLayer:isCanExchangeGoods( item )
    local ret = true
    local tips = ""

    for i,v in ipairs(AnalysisStrResList(item.UseResourceStr)) do
        local Count = GetResourceCount(v.resourcetypeSub, v.modelId)
        if v.count > Count then
            ret = false
            tips = string.format(TR("%s不足，无法兑换"),GetResourceName(v.resourcetypeSub, v.modelId))
            break
        end
    end

    if ret == false then
        ui.showFlashView({text = tips})
    end

    return ret
end

-- 刷新页面
function PetStoreLayer:updateLayer()
    if self.mStoreInfo.LastFreshDate - NetworkResData:getCurrentTime() > 0 then
        schedule(self.mFreeRefreshTimeLabel, function ( ... )
            local timeVal = self.mStoreInfo.LastFreshDate - NetworkResData:getCurrentTime()
            if timeVal > 0 then
                self.mFreeRefreshTimeLabel:setString(string.format(TR("下次免费刷新%s%s"),ColorList.green, formatTime(timeVal)))
            else
                self.mFreeRefreshTimeLabel:stopAllActions()
            end
        end, 1)
    end

    local refreshType, canRefresh, _ = self:getRefreshType()
    if refreshType == RefershType.Free then
        self.mFreeRefershLabel:setString(string.format(TR("剩余免费次数:%s%d"), ColorList.green, self.mStoreInfo.FreeCount))
    elseif refreshType == RefershType.Props then
        local propCost = AnalysisStrResList(PetConfig.items[1].refreshUseResource)[1]
        self.mFreeRefershLabel:setString(string.format(TR("拥有刷新令:{%s}%s%d"), getDaibiImage(propCost.resourcetypeSub, propCost.modelId), 
            ColorList.green, GetResourceCount(propCost.resourcetypeSub, propCost.modelId)))
    elseif refreshType == RefershType.Diamond then
        local diamondCost = PetConfig.items[1].refreshUseDiamond
        self.mFreeRefershLabel:setString(string.format(TR("消耗:{%s}%s%d"), getDaibiImage(ResourcetypeSub.eDiamond, 0), 
            ColorList.green, diamondCost))
    end

    self.mBkgLayer:refreshPlayerAttrs()
    self.mBtnRefresh:setVisible(true)
end

-- 获取刷新商店的类型
function PetStoreLayer:getRefreshType( )
    local propCost = AnalysisStrResList(PetConfig.items[1].refreshUseResource)[1]
    local diamondCost = PetConfig.items[1].refreshUseDiamond

    -- 优先顺序免费,道具,钻石
    if self.mStoreInfo.FreeCount > 0 then
        -- 免费刷新的时间到了
        --if self.mStoreInfo.LastFreshDate - NetworkResData:getCurrentTime() <= 0 then
            return RefershType.Free, true
        --end
    end

    -- 道具刷新
    if GetResourceCount(propCost.resourcetypeSub, propCost.modelId) >= propCost.count then
        return RefershType.Props, true
    end

    -- 钻石刷新
    if (self.mStoreInfo.SurplusRefreshNum or 0) > 0 then
        if NetworkResData:getPlayerInfo().Diamond < diamondCost then
            return RefershType.Diamond, false, function ( ... )
                ShowBuyDiamondHint()
            end
        end
        return RefershType.Diamond, true
    end

    -- 刷新类型
    local tempType = RefershType.Diamond
    if self.mStoreInfo.FreeCount > 0 then
        tempType = RefershType.Free
    else
        tempType = RefershType.Props
    end

    return tempType, false, function ( ... )
        local tempStr = TR("钻石刷新次数已经用完")
        if self.mStoreInfo.FreeCount > 0 then
            tempStr = tempStr .. TR(",等待下一次的免费刷新吧!")
        else
            tempStr = tempStr .. TR(",快去购买刷新令吧!")
        end
    end
end

--  ========================= 网络请求和响应 =========================
--- 获取普通商店的信息
function PetStoreLayer:requestStoreInfo()
    LoadingWait:begin(self)
    HttpRequest("PetShop", "GetInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo = response.Value

            self:updateLayer()
            self:refreshListView()
        end
    end)
end

--- 刷新普通神秘商店商品列表
function PetStoreLayer:requestRefreshtGoodsList( )
    local tempType, canRefresh, func = self:getRefreshType()
    if not canRefresh then
        local _ = func and func()
        return
    end
    
    LoadingWait:begin(self)
    HttpRequest("PetShop", "RefreshtGoodsList", {tempType}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mStoreInfo = response.Value

            self:updateLayer()
            self:refreshListView()
        end
    end)
end

--- 兑换购买普通商店商品
--[[
-- 参数
    goodsItem：兑换商品信息
]]
function PetStoreLayer:requestMysteryShopBuyGoods(goodsItem)
    LoadingWait:begin(self)
    HttpRequest("PetShop", "PetShopBuyGoods", {goodsItem.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            for i,v in ipairs(self.mStoreInfo.PetShopGoodsList) do
                if v.Id == goodsItem.Id then
                    v.IsSell = 1
                    break
                end 
            end

            ShowRewardGoods(response.Value.BaseGetGameResourceList)

            self.mBkgLayer:refreshPlayerAttrs()
            self:refreshListView()
        end
    end)
end

return PetStoreLayer