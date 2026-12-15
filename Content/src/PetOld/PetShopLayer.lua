--[[
    文件名：PetShopLayer.lua
    描述： 宠物商店界面
    创建人：yejiyun
    创建时间：2016.6.17
-- ]]
local PetShopLayer = class("PetShopLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        closeBtnImage = "c_15.png",
        title = TR("宠物商店"),
        showPlayerAttrs = { ResourcetypeSub.eDiamond, ResourcetypeSub.ePetCoin,},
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

function PetShopLayer:ctor(params)
    local strRes = AnalysisStrResList(PetoutConfig.items[1].refreshUseResource)
    self.mNeedDiamondNum = PetoutConfig.items[1].refreshUseDiamond
    self.mNeedGoodsResType = strRes[1].resourcetypeSub
    self.mNeedGoodsModelId = strRes[1].modelId
    self.mNeedGoodsNum = strRes[1].count
	self:createUI()
end

function PetShopLayer:onEnterTransitionFinish()
	self:requestInfo() 
end

--加载数据
function PetShopLayer:loadData(data)
    self.mData = data
    local shopInfoKeyTable = {}
    --商店物品信息
    self.mPetShopInfo = {}
    for i, v in pairs(data.PetShopInfo) do
       shopInfoKeyTable[#shopInfoKeyTable + 1] = i
    end
    table.sort(shopInfoKeyTable, function(a, b)
       return a < b
    end)
    for i, v in ipairs(shopInfoKeyTable) do 
       self.mPetShopInfo[#self.mPetShopInfo + 1] = data.PetShopInfo[tostring(i)]
    end
    --商店物品信息
    self:resetShopInfoData(self.mPetShopInfo)
    --手动刷新最大次数
    self.mRefreshMaxNum = data.RefreshMysteryShopMaxNum
    --免费刷新次数
    self.mFreeCount = data.FreeCount
    --已刷新次数
    self.mAlreadyRefreshCount = data.PlayerRefreshCount
    --下次系统刷新时间
    self.mShopNextRefreshTime = tonumber(data.ShopNextRefreshTime)
end

--创建界面
function PetShopLayer:createUI()
    --剩余时间
    local leftTimeLabel = ui.newLabel({
        text        = "{FBFE00}",
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    leftTimeLabel:align(display.LEFT_CENTER, 400, 105)
    self.mBgSprite:addChild(leftTimeLabel)
    self.mLeftTimeLabel = leftTimeLabel
    --免费次数
    local freeTimesLabel = ui.newLabel({
        text        = "{FBFE00}",
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    freeTimesLabel:align(display.LEFT_CENTER, 700, 105)
    self.mBgSprite:addChild(freeTimesLabel)
    self.mFreeTimesLabel = freeTimesLabel
    --刷新
    local freshButton = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("刷新"),
        clickAction = function(sender, event)
            if not self.mData then return end
            if self.mAlreadyRefreshCount >= self.mRefreshMaxNum then 
                ui.showFlashView(TR("已达最大刷新次数"))
            else
                if NetworkResData:getGoodsCountByModelId(self.mNeedGoodsModelId) < self.mNeedGoodsNum and NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) < self.mNeedDiamondNum then 
                    ui.showFlashView(TR("资源不足"))
                else
                    self:requestFresh()
                end
            end
        end,
    })
    freshButton:setPosition(cc.p(900, 90))
    self.mBgSprite:addChild(freshButton)
    --刷新使用道具提示
    local freshTipLabel = ui.newLabel({
        text        = string.format(TR("使用%s{%s}x%d或{%s}%d可刷新一次"), GetResourceName(self.mNeedGoodsResType, self.mNeedGoodsModelId), 
        getDaibiImage(self.mNeedGoodsResType, self.mNeedGoodsModelId), self.mNeedGoodsNum, GetPlayerAttrImage(ResourcetypeSub.eDiamond), self.mNeedDiamondNum),
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER, 
    })
    freshTipLabel:align(display.CENTER, self.mBgSize.width / 2 - 40, 75)
    self.mBgSprite:addChild(freshTipLabel)
    self.mFreshTipLabel = freshTipLabel
    --创建商城列表
    self.mGoosListView = self:createGoodsListView(cc.size(880, 390))
    self.mGoosListView:setAnchorPoint(cc.p(0, 0))
    self.mGoosListView:setPosition(cc.p(150, 120))
    self.mBgSprite:addChild(self.mGoosListView)
end

--创建购买物品列表
function PetShopLayer:createGoodsListView(listSize)
    local listCellSize = cc.size(listSize.width, 125)

    --创建一个商城物品项目
    local function createShopGoodsItem(data, itemSize)
        --容器
        local widget = ccui.Widget:create()
        widget:setContentSize(itemSize)

        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_40.png")
        lineSprite:setContentSize(cc.size(itemSize.width, 4))
        lineSprite:align(display.CENTER_BOTTOM, itemSize.width / 2, 0)
        widget:addChild(lineSprite)

        --物品
        local goodsCard= createCardNode({
            resourceTypeSub = data.PetOutSourceType,
            modelId = data.PetModudle,
            num = data.PetOutCount,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum},
            isTouch = true,
        })
        goodsCard:setPosition(cc.p(50, itemSize.height / 2))
        widget:addChild(goodsCard)
        --物品名称
        local nameLabel = ui.newLabel({
            text        = GetResourceName(data.PetOutSourceType, data.PetModudle),
            size        = 23,
            color       = ColorList.ccGreen,
            needOutLine = true,
        })
        nameLabel:align(display.LEFT_CENTER, 100, 85)
        widget:addChild(nameLabel)
        --价格
        local priceLabel = ui.newLabel({
            text        = string.format("{%s}%d", GetPlayerAttrImage(data.PetUseResourceTypeSub), data.PetUseCount),
            size        = 23,
            color       = ColorList.ccBlack,
        })
        priceLabel:align(display.LEFT_CENTER, 100, 40)
        widget:addChild(priceLabel)
        -- 购买按钮
        local buyButton = ui.newButton({
            normalImage = data.IsSell == 0 and "c_8.png" or "c_84.png",
            text        = data.IsSell == 0 and TR("购买") or TR("已购买"),
            clickAction = function(sender, event)
                if data.IsSell == 0  then
                    local num = NetworkResData:getPlayerAttr(data.PetUseResourceTypeSub)
                    if num < data.PetUseCount then 
                        ui.showFlashView(string.format(TR("%s不足"), GetResourceName(data.PetUseResourceTypeSub, 0)))
                    else
                        self:requestBuy(data.id)
                    end
                else
                    ui.showFlashView(TR("已购买"))
                end
            end,
        })
        buyButton:setPosition(cc.p(320, 45))
        widget:addChild(buyButton)
        return widget
    end

    local function cellHandler(parent, index, model)
        --第一个
        if model[1] then 
            model[1].id = (index - 1) * 2 + 1
            local goodsItem = createShopGoodsItem(model[1], cc.size(listCellSize.width / 2, listCellSize.height))
            goodsItem:setPosition(cc.p(listCellSize.width / 4, listCellSize.height / 2))
            parent:addChild(goodsItem)
        end
        --第二个
        if model[2] then 
            model[2].id = (index - 1) * 2 + 2
            local goodsItem = createShopGoodsItem(model[2], cc.size(listCellSize.width / 2, listCellSize.height))
            goodsItem:setPosition(cc.p(listCellSize.width / 4 * 3 + 5, listCellSize.height / 2))
            parent:addChild(goodsItem)
        end
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })
    return listview
end

--重新设置商店物品列表
function PetShopLayer:resetShopInfoData(data)
    local tempListData = {}
    local dataItem 
    for i, v in ipairs(data) do
        if (i - 1) % 2 == 0 then 
            dataItem = {}
            table.insert(tempListData, dataItem)
            table.insert(dataItem, v)
        else
            table.insert(dataItem, v)
        end
    end 
    self.mPetShopInfo = tempListData
end

--刷新界面
function PetShopLayer:refreshView()
    self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.ePetCoin})
    self.mGoosListView:reloadData(self.mPetShopInfo)
    if self.mFreeCount > 0 then 
        self.mFreeTimesLabel:setString(string.format(TR("免费刷新次数:%s%d"), ColorList.green, self.mFreeCount))
    else
        self.mFreeTimesLabel:setString(string.format(TR("拥有%s:%s%d"), GetResourceName(self.mNeedGoodsResType, self.mNeedGoodsModelId), ColorList.green, NetworkResData:getGoodsCountByModelId(self.mNeedGoodsModelId)))
    end
    self.mLeftTimeLabel:stopAllActions()
    self.mLeftTimeLabel:setString(string.format("%s%s%s", TR("自动刷新剩余时间:"), ColorList.green, formatTime(math.max(self.mShopNextRefreshTime - NetworkResData:getCurrentTime(), 0))))
    if self.mShopNextRefreshTime - NetworkResData:getCurrentTime() > 0 then 
        schedule(self.mLeftTimeLabel, function()
            if self.mLeftTimeLabel then 
                if self.mShopNextRefreshTime - NetworkResData:getCurrentTime() <= 0 then 
                    self.mLeftTimeLabel:stopAllActions()
                    self.mLeftTimeLabel:setString(string.format("%s%s%s", TR("自动刷新剩余时间:"), ColorList.green, formatTime(math.max(self.mShopNextRefreshTime - NetworkResData:getCurrentTime(), 0))))
                    --重新获取数据
                    self.mLeftTimeLabel:runAction(cc.Sequence:create({cc.DelayTime:create(2), cc.CallFunc:create(function()
                        self:requestInfo()
                    end)}))
                else
                    self.mLeftTimeLabel:setString(string.format("%s%s%s", TR("自动刷新剩余时间:"), ColorList.green, formatTime(math.round(self.mShopNextRefreshTime - NetworkResData:getCurrentTime()))))
                end
            end
        end, 1)
    end
end

--请求消息
function PetShopLayer:requestInfo()
	LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "GetPetShopList", {}, function(result)
        LoadingWait:ends()
        self:responseInfo(result)
    end)
end

--请求关卡信息回复
function PetShopLayer:responseInfo(result)
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()
    end
end

--请求购买
function PetShopLayer:requestBuy(id)
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "PetOutBuyGoods", {id}, function(result)
        LoadingWait:ends()
        self:responseBuy(result, id)
    end)
end

--购买回复
function PetShopLayer:responseBuy(result, id)
    if result and result.Status == 0 then 
        self.mPetShopInfo[math.floor((id - 1) / 2 + 1)][(id - 1) % 2 + 1].IsSell = 1
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        self:refreshView()
    end
end

--请求刷新
function PetShopLayer:requestFresh()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "PetShopRefresh", {}, function(result)
        LoadingWait:ends()
        self:responseFresh(result)
    end)
end

--刷新回复
function PetShopLayer:responseFresh(result)
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()  
    end
end

return PetShopLayer