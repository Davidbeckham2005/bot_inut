--[[
文件名：RebirthBagLayer.lua
描述：转生背包
创建人：yuechunlin
创建时间：2016.12.14
-- ]]

local RebirthBagLayer = class("RebirthBagLayer", function(callback)
local layer
layer = require("Common.ModalColorLayer").new({
title           = TR("材料背包"),
closeBtnImage   = "c_15.png",
showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.eRebornCoin},
onCloseCallback = function()
if callback then
    callback()
end
layer:removeFromParent()
end
})
return layer
end)

function RebirthBagLayer:ctor()
    self:loadData()
    self:createUI()
end

function RebirthBagLayer:loadData( ... )
    self.mRebirthGoods = NetworkResData:getRebornGoodsList()

    table.sort(self.mRebirthGoods,function ( l,r )
    local leftModel = RebornGoodsModel.items[l.ModelId]
    local rightModel = RebornGoodsModel.items[r.ModelId]
    if leftModel.quality ~= rightModel.quality then
        return leftModel.quality > rightModel.quality
    else
    return leftModel.ID < rightModel.ID
end
end)

self.mPageCount = math.ceil(table.maxn(self.mRebirthGoods) / 16)

if not self.mSelectModelId then
    self.mSelectModelId = self.mRebirthGoods[1] and self.mRebirthGoods[1].ModelId
end
end

function RebirthBagLayer:createUI( ... )
    local bgSprite = ui.newScale9Sprite("jd_14.png")
    bgSprite:setContentSize(cc.size(self.mBgSize.width * 0.98,self.mBgSize.height * 0.88))
    bgSprite:setPosition(cc.p(self.mBgSize.width / 2,self.mBgSize.height * 0.46))
    self.mBgSprite:addChild(bgSprite)

    self.mRightNode = ui.newScale9Sprite("bb_2.png")
    self.mRightNode:setContentSize(cc.size(640,530))
    self.mRightNode:setPosition(cc.p(790,295))
    self.mBgSprite:addChild(self.mRightNode)

    self:createPageView()
end

function RebirthBagLayer:createPageView( ... )
    local defaultRow = 4
    local defaultCol = 4
    local rowDis = 20
    local colDis = 15
    local itemSize = ui.getImageSize("c_1.png")
    local pageSize = cc.size(410,490)

    -- 把所有的材料节点都保存起来，方便处理
    self.mGoodsItmes = {}

    local function createGoodsItem( goodsInfo )
    local cardNode = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = true,
    })

    cardNode:setCardData({
    isBigCard       = false,
    resourceTypeSub = ResourcetypeSub.eRebornGoods,
    modelId         = goodsInfo.ModelId,
    cardShowAttrs   = {CardShowAttr.eBorder},
    })

    local numBg,numLabel = ui.createLabelWithBg({
    bgFilename  = "c_49.png",
    labelStr    = tostring(goodsInfo.Num),
    fontSize    = 20,
    fontName    = _FONT_PANGWA,
    alignType   = ui.TEXT_ALIGN_CENTER,
    needOutLine = true,
    })
    numBg:setPosition(cc.p(cardNode:getContentSize().width / 2,10))
    cardNode:addChild(numBg)

    function cardNode:refreshGoodsNum( ... )
        numLabel:setString(goodsInfo.Num)
    end

    cardNode:setClickCallback(function ( ... )
    self:setSelectedGoods(goodsInfo.ModelId)
    self:showGoodsInfo(goodsInfo)
end)

return cardNode
end

local function pageForView( pageNode,pageIndex )
for r = 1,defaultRow do
    for c = 1,defaultCol do
        local dataIndex = (pageIndex - 1) * defaultRow * defaultCol + (r - 1) * defaultRow + c
        local tempData = self.mRebirthGoods[dataIndex]

        local itemPos = cc.p(itemSize.width / 2 + itemSize.width * (c - 1) + colDis * (c - 1) + 5,
        pageSize.height - 5 - itemSize.height / 2 - itemSize.height * (r - 1) - rowDis * (r - 1))

        if tempData then
            local item = createGoodsItem(tempData)
            item:setPosition(itemPos)
            item:setTag(dataIndex)
            pageNode:addChild(item)

            -- 把所有的节点都保存起来
            self.mGoodsItmes[tempData.ModelId] = item
        else
        local cellBg = cc.Sprite:create("c_92.png")
        cellBg:setPosition(itemPos)
        pageNode:addChild(cellBg)
    end
end
end
end

-- 创建背包的pageView
self.mBagPageView = require("Common.PageView").new{
pageSize = pageSize,
numberHandler = function()
return self.mPageCount >= 3 and self.mPageCount or 3
end ,
cellHandler = pageForView,
changedHandler = function() end,
}
self.mBagPageView:setAnchorPoint(cc.p(0, 0))
self.mBagPageView:setPosition(30, 40)
self.mBgSprite:addChild(self.mBagPageView)

if self.mSelectModelId then
    local tempItem = self.mGoodsItmes[self.mSelectModelId]
    if tempItem then
        self:setSelectedGoods(self.mSelectModelId)
        self:showGoodsInfo(self.mRebirthGoods[tempItem:getTag()])
    end
end
end

function RebirthBagLayer:setSelectedGoods( modelId )
    if modelId then
        if self.mSelectModelId then
            if not tolua.isnull(self.mGoodsItmes[self.mSelectModelId]) then
                self.mGoodsItmes[self.mSelectModelId]:removeSelectedImg()
            end
        end
        self.mSelectModelId = modelId
        self.mGoodsItmes[self.mSelectModelId]:setSelectedImg()
    end
end

function RebirthBagLayer:showGoodsInfo( goodsInfo )
    -- 移除现有的显示
    self.mRightNode:removeAllChildren()

    local viewSize = self.mRightNode:getContentSize()

    local cardNode = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = false,
    })

    cardNode:setCardData({
    isBigCard       = false,
    resourceTypeSub = ResourcetypeSub.eRebornGoods,
    modelId         = goodsInfo.ModelId,
    cardShowAttrs   = {CardShowAttr.eBorder},
    })
    cardNode:setScale(1.1)
    cardNode:setPosition(cc.p(80,viewSize.height - 80))
    self.mRightNode:addChild(cardNode)

    -- 材料模型信息
    local goodsModel = RebornGoodsModel.items[goodsInfo.ModelId]
    -- 名字
    local tempLabel = ui.newLabel({
    text        = goodsModel.name,
    color       = GetColorByQuality(goodsModel.quality, 1),
    font        = _FONT_PANGWA,
    needOutLine = true,
    size        = 26,
    })
    tempLabel:setAnchorPoint(cc.p(0,0.5))
    tempLabel:setPosition(cc.p(150,viewSize.height - 50))
    self.mRightNode:addChild(tempLabel)

    --描述
    tempLabel = ui.newLabel({
    text        = goodsModel.intro,
    color       = ColorList.ccGold,
    font        = _FONT_PANGWA,
    needOutLine = true,
    valign      = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
    size        = 22,
    dimensions  = cc.size(465,0),
    })
    tempLabel:setAnchorPoint(cc.p(0,1))
    tempLabel:setPosition(cc.p(150,viewSize.height - 70))
    self.mRightNode:addChild(tempLabel)

    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(cc.size(viewSize.width * 0.9,4))
    lineSprite:setPosition(cc.p(viewSize.width * 0.5,viewSize.height - 150))
    self.mRightNode:addChild(lineSprite)

    -- 道具数量
    tempLabel = ui.newLabel({
    text        = string.format(TR("材料数量:#00FF00%d"),goodsInfo.Num),
    --color       = ColorList.ccBlack,
    font        = _FONT_PANGWA,
    needOutLine = true,
    size        = 24,
    })
    tempLabel:setAnchorPoint(cc.p(0,0.5))
    tempLabel:setPosition(cc.p(40,viewSize.height - 190))
    self.mRightNode:addChild(tempLabel)

    local resolveResource = AnalysisStrResList(goodsModel.output)
    local textStr = ""
    for i,v in ipairs(resolveResource) do
        textStr = textStr..string.format("{%s}#00FF00%d",getDaibiImage(v.resourcetypeSub,v.modelId),goodsInfo.Num * v.count)
    end

    --分解产出
    tempLabel = ui.newLabel({
    text        = string.format(TR("转化可得:%s"),textStr),
    font        = _FONT_PANGWA,
    needOutLine = true,
    size        = 24,
    })
    tempLabel:setAnchorPoint(cc.p(0,0.5))
    tempLabel:setPosition(cc.p(40,viewSize.height - 240))
    self.mRightNode:addChild(tempLabel)

    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(cc.size(viewSize.width * 0.9,4))
    lineSprite:setPosition(cc.p(viewSize.width * 0.5,viewSize.height - 280))
    self.mRightNode:addChild(lineSprite)

    local resolveBtn = ui.newButton({
    normalImage = "c_76.png",
    text        = TR("转化"),
    clickAction = function ( ... )
    local layer = require("Hero.Rebirth.RebirthGoodsConvertLayer").new({
    goodsInfo = goodsInfo,
    callback  = function ( ... )
    self:refreshPlayerAttrs()
    self:loadData()

    self.mGoodsItmes = {}
    self.mBagPageView:reloadData(self.mPageCount)

    if self.mSelectModelId then
        local tempItem = self.mGoodsItmes[self.mSelectModelId]
        if not tempItem then
            self.mSelectModelId = self.mRebirthGoods[1] and self.mRebirthGoods[1].ModelId
            tempItem = self.mGoodsItmes[self.mSelectModelId]
        end

        if tempItem then
            self:setSelectedGoods(self.mSelectModelId)
            self:showGoodsInfo(self.mRebirthGoods[tempItem:getTag()])
        end
    end
end
})
self:addChild(layer)
end
})
resolveBtn:setPosition(cc.p(viewSize.width / 2,60))
self.mRightNode:addChild(resolveBtn)
end

return RebirthBagLayer

