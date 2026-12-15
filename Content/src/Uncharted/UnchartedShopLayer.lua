--[[
    文件名：UnchartedShopLayer.lua
    描述： 秘境商店
    创建人：yejiyun
    创建时间：2017.8.23
-- ]]
local Ctrl = require("Common.Ctrl")

local UnchartedShopLayer = class("UnchartedShopLayer", function(params)
    return Ctrl.newFrame({
        name = "UnchartedShopLayer",
        attrs = {},
        title = TR("秘境商店")
    })
end)

function UnchartedShopLayer:ctor(params)
    self:initData()
    self:createUI()
    self:refreshOwnCostLabel()
    self:requestInfo()
end

--初始数据
function UnchartedShopLayer:initData()
    --内部容器
    self.mInnerContainer = self:getInnerContainer()
    --内部容器大小
    self.mInnerContainerSize = self.mInnerContainer:getContentSize()
    --每页的条目数
    self.mPerPageItemNum = 6
    --消耗模型
    self.mCostModel = GoodsModel.items[16050115]
    self.mOwnCostNum = NetworkResData:getGoodsCountByModelId(self.mCostModel.ID)
end

--创建UI
function UnchartedShopLayer:createUI()
    --蓝色底图
    local bottomSprite = cc.Sprite:create("ldzd_23.png")
    bottomSprite:setPosition(self.mInnerContainerSize.width / 2, self.mInnerContainerSize.height / 2 - 20)
    self.mInnerContainer:addChild(bottomSprite)

    --框框图
    local frameSprite = cc.Sprite:create("ldzd_24.png")
    frameSprite:setPosition(self.mInnerContainerSize.width / 2, self.mInnerContainerSize.height / 2 + 20)
    self.mInnerContainer:addChild(frameSprite)

    --拥有消耗道具数量
    self.mOwnCostNumLabel = ui.newLabel({
        text = "",
        size = 26,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mOwnCostNumLabel:align(display.LEFT_CENTER, 830, 615)
    self.mInnerContainer:addChild(self.mOwnCostNumLabel)
end

--刷新拥有消耗标签
function UnchartedShopLayer:refreshOwnCostLabel()
    local costPicName = getDaibiImage(self.mCostModel.typeID, self.mCostModel.ID)
    self.mOwnCostNumLabel:setString(string.format("{%s}%s", costPicName, NumberToBigUnit(self.mOwnCostNum)))
end

--创建出售页面
function UnchartedShopLayer:createSellPageView()
    --页签大小
    local pageSize = cc.size(self.mInnerContainerSize.width - 10, self.mInnerContainerSize.height - 150)
    -- 创建Layer
    local function cellHandler(parent, index, list)
        local itemNodes = {}
        for i, v in ipairs(list) do
            local itemNode = self:createSellItem(v)
            table.insert(itemNodes, itemNode)
        end

        local parentSize = parent:getContentSize()
        local tableLayoutNode = Ctrl.tableLayout({
            nodes = itemNodes, col = 2, row = 0, spacing = 5, padding = {top = 0, right = 0, bottom = 0, left = 0},
        })
        tableLayoutNode:align(display.CENTER_TOP, parentSize.width / 2, parentSize.height - 40)
        parent:addChild(tableLayoutNode)
    end
    self.mSellPageView = require("Common.PageView").new({
        dataset = Ctrl.slice(self.mShopSellInfo, self.mPerPageItemNum),
        pageSize = pageSize,
        cellHandler = cellHandler,
    })
    self.mSellPageView:align(display.LEFT_TOP, 6, self.mInnerContainerSize.height - 55)
    self.mInnerContainer:addChild(self.mSellPageView)
end

--创建一个出售条目
function UnchartedShopLayer:createSellItem(itemInfo)
    --条目数据
    local itemResource = AnalysisStrResList(itemInfo.SellingProps)
    local itemResourcetypeSub = itemResource[1].resourcetypeSub
    local itemModelId = itemResource[1].modelId
    local itemNum = itemResource[1].count

    --消耗数据
    local costResource = AnalysisStrResList(itemInfo.Use)
    local costResourcetypeSub = costResource[1].resourcetypeSub
    local costModelId = costResource[1].modelId
    local costNum = costResource[1].count

    local itemSize = cc.size(510, 130)
    local itemNode = Ctrl.newNode()
    itemNode:setContentSize(itemSize)

    --分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(itemSize.width, 4)
    lineSprite:align(display.CENTER_BOTTOM, itemSize.width / 2, 0)
    itemNode:addChild(lineSprite)

    --条目卡牌
    local itemCard = createCardNode({
        resourceTypeSub = itemResourcetypeSub,
        modelId = itemModelId,
        num = itemNum,
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum},
        isTouch = true,
    })
    itemCard:setPosition(cc.p(65, itemSize.height / 2))
    itemNode:addChild(itemCard)

    local referencePosX = 120
    
    --条目名称标签
    local itemName = GetResourceName(itemResourcetypeSub, itemModelId)
    local itemQuality = GetResourceQuality(itemResourcetypeSub, itemModelId)
    local itemNameLabel = ui.newLabel({
        text = itemName,
        size = 23,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = GetColorByQuality(itemQuality, 1),
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    itemNameLabel:align(display.LEFT_CENTER, referencePosX, 100)
    itemNode:addChild(itemNameLabel)

    --消耗的物品标签
    local costPicName = getDaibiImage(costResourcetypeSub, costModelId)
    local costLabel = ui.newLabel({
        text = string.format("{%s}%d", costPicName, costNum),
        size = 22,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    costLabel:align(display.LEFT_CENTER, referencePosX, 65)
    itemNode:addChild(costLabel)

    --拥有消耗物品数量标签
    local ownCostNumLabel = ui.newLabel({
        text = string.format(TR("(拥有:%s/%d)"),  NumberToBigUnit(self.mOwnCostNum), costNum),
        font = _FONT_DEFAULT,
        size = 22,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccBlack,
    })
    ownCostNumLabel:align(display.LEFT_CENTER, referencePosX, 30)
    itemNode:addChild(ownCostNumLabel)
    
    --购买按钮
    local buyBtn = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(430, itemSize.height / 2),
        text = TR("购买"),
        fontSize = 26,
        clickAction = function()
            if checkBagSpace() == false then
                return
            end
            self:requestBuy(itemInfo.GoodID)
        end
    })
    itemNode:addChild(buyBtn)
    if self.mOwnCostNum >= costNum then 
        buyBtn:setEnabled(true)
    else
        buyBtn:setEnabled(false)
    end
    
    return itemNode
end

--加载服务器数据
function UnchartedShopLayer:loadServerData(data)
    --商店出售信息
    self.mShopSellInfo = data.UnchartedShop
end

--重设初始数据
function UnchartedShopLayer:resetInitData()
    self.mOwnCostNum = NetworkResData:getGoodsCountByModelId(self.mCostModel.ID)
end

--刷新图层
function UnchartedShopLayer:refreshLayer()
    local curPageIndex = 1
    if self.mSellPageView then
        curPageIndex = self.mSellPageView:getCurPageIndex()
        self.mSellPageView:removeFromParent()
        self.mSellPageView = nil
    end
    self:createSellPageView()
    self.mSellPageView:scrollToPage(curPageIndex)

    self:refreshOwnCostLabel()
end

--请求信息
function UnchartedShopLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("UnchartedShop", "UnchartedShopGoodsInfo", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:loadServerData(result.Value)
            self:resetInitData()
            self:refreshLayer()
        end
    end)
end

--请求购买
function UnchartedShopLayer:requestBuy(itemId)
    LoadingWait:begin(self)
    HttpRequest("UnchartedShop", "UnchartedShopBuyGoods", {itemId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
            self:resetInitData()
            self:refreshLayer()
        end
    end)
end

return UnchartedShopLayer