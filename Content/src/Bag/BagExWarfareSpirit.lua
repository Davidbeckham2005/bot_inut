

-- 属性显示的红色
local colorRedWine = "{8A0604}"

-- 创建[战灵]需要展示的信息
local function createWarfareSpiritNodes(self, data)

local itemTable = {}

local warfarcSpriteModel = WarfarespiritModel.items[data.ModelId]
if not warfarcSpriteModel then
    return itemTable
end


-- 基本信息:CardNode、名字、属性
local itemHeight = 130
local baseInfoItem = self:createInfoItem(itemHeight)
table.insert(itemTable, baseInfoItem)

-- 图标
local cardNode = self:createGoodsItem(BagSceneTab.eWarfareSpirit, data, nil, {CardShowAttr.eBorder})

cardNode:setPosition(60, itemHeight - 60)
baseInfoItem:addChild(cardNode)

warfarcSpriteModel.quality = table.foreach(QualityModel.items,function ( k,v )
if v.colorLV == warfarcSpriteModel.colorLV then
    return k
end
end)

-- 名字
baseInfoItem:addChild(self:createNameLabel(warfarcSpriteModel.name, warfarcSpriteModel.quality, itemHeight - 30))

-- 星级
local cntStar = warfarcSpriteModel.colorLV
if cntStar then
    local star, starWidth = self:createStars(cntStar)
    local xPos = 120 + 260 -- 使用固定宽度 nameLabel:getContentSize().width
    star:setPosition(xPos, itemHeight - 28)
    baseInfoItem:addChild(star)
end

local textList = {}
table.insert(textList, string.format(TR("等级:%s%s"), colorRedWine, data.Lv))
for _, item in pairs(AnalysisStrAttrList(warfarcSpriteModel.addAttr)) do
    table.insert(textList, string.format("%s:%s%s", FightattrName[tonumber(item.fightattr)], colorRedWine, item.value))
end

local xPos, xOffset = 120, 230
local yPos, yOffset = itemHeight - 50, -25
for i = 1, #textList do
    local label = ui.newLabel{
    text = textList[i],
    size = 24,
    color = ColorList.ccBlack,
    }
    label:setAnchorPoint(cc.p(0, 1))
    label:setPosition(xPos + ((i - 1)%2) * xOffset, yPos + math.floor((i - 1)/2) * yOffset)
    baseInfoItem:addChild(label)
end

-- 数量和出售价格
local price = splitStrBySep(warfarcSpriteModel.price, ",")
local priceItem = self:createPriceItem(tonumber(price[1]), tonumber(price[3]), math.max(1, tonumber(data.Num) or 1))
table.insert(itemTable, priceItem)


return itemTable
end


-- 创建cardnode
local function createItem(self, data)
local showAttr = {CardShowAttr.eBorder,}
if (tonumber(data.Num) or 1) > 1 then
    table.insert(showAttr, CardShowAttr.eNum)
end
table.insert(showAttr, CardShowAttr.eLevel)
return "setWarfare", showAttr, false
end


-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
local enableBtns = {OptionBtnTag.eSell}

return enableBtns
end

return {
name           = BagModel.items[BagType.eWarfareSpirit].name,
bagType        = BagType.eWarfareSpirit,
createInfoFunc = createWarfareSpiritNodes,
createItemFunc = createItem,
getOptBtnFunc  = getOptButtons,
}
