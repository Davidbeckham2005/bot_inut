

-- 创建[战纹]需要展示的信息
local function createWarfareArmsNodes(self, data)

local goodModel = GoodsModel.items[data.GoodsModelId]
local itemTable = {}

if not goodModel then
    return itemTable
end

-----------------------------------------------------------
-- 基本信息  CardNode、名字、基本属性
local introLabel = ui.newLabel{
text    = goodModel.intro,
size    = 25,
color   = ColorList.ccBlack,
x       = 120,
y       = 70,
dimensions = cc.size(self.mGoodsInfoViewSize.width - 130, 0)
}
introLabel:setAnchorPoint(cc.p(0, 1))

local itemHeight = introLabel:getContentSize().height + 55
if itemHeight < 130 then
    itemHeight = 130
end
local baseInfoItem = self:createInfoItem(itemHeight)
introLabel:setPosition(120, itemHeight - 50)
baseInfoItem:addChild(introLabel)
table.insert(itemTable, baseInfoItem)

-- 图片
local cardNode = self:createGoodsItem(BagSceneTab.eProps, data, nil, {CardShowAttr.eBorder})
cardNode:setPosition(60, itemHeight - 60)
baseInfoItem:addChild(cardNode)

-- 名字
baseInfoItem:addChild(self:createNameLabel(goodModel.name, goodModel.quality, itemHeight - 30))


-----------------------------------------------------------
-- 数量和出售价格
if goodModel.sellTypeID > 0 and goodModel.sellNum > 0 then
    local priceItem = self:createPriceItem(goodModel.sellTypeID, goodModel.sellNum, data.Num)
    table.insert(itemTable, priceItem)
end

return itemTable
end


-- 创建cardnode
local function createItem(self, data)
local isNew = NetworkResData:goodsInNewGoodsIdList(data.Id)
return "setGoods", {CardShowAttr.eNum, CardShowAttr.eBorder}, isNew
end


-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
local model = GoodsModel.items[data.GoodsModelId]

if not model then
    return {}
end

local enableBtns = {}

if model and model.sellTypeID > 0 and model.sellNum > 0 then
    -- 出售
    table.insert(enableBtns, OptionBtnTag.eSell)
end

return enableBtns
end


return {
name           = BagModel.items[BagType.eWarfareArms].name,
bagType        = BagType.eWarfareArms,
createInfoFunc = createWarfareArmsNodes,
createItemFunc = createItem,
getOptBtnFunc  = getOptButtons,
}
