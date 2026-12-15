--[[
filename: BagExWraith.lua
description: 背包->宝石相关
date: 2016.1.22

author: 杨科
email:  h3rvgo@gmail.com
-- ]]


require("Config.QualityModel")
require("Config.GemModel")

-- 属性显示的红色
local colorRedWine = "{8A0604}"

-- 创建[宝石]需要展示的信息
local function createGemNodes(self, data)
local itemTable = {}

local gemModel = GemModel.items[data.ModelId]
if not gemModel then
    return itemTable
end

-----------------------------------------------------------
-- 基本信息:CardNode、名字、属性
local baseInfoItem = self:createInfoItem(120)
table.insert(itemTable, baseInfoItem)

-- 图标
local cardNode = self:createGoodsItem(BagSceneTab.eGem, data, nil, {CardShowAttr.eBorder})

cardNode:setPosition(60, 60)
baseInfoItem:addChild(cardNode)

-- 名字
baseInfoItem:addChild(self:createNameLabel(gemModel.name, gemModel.quality))

-- 星级
local cntStar = QualityModel.items[gemModel.quality].starLV
if cntStar then
    local star, starWidth = self:createStars(cntStar)
    local xPos = 120 + 260 -- 使用固定宽度 nameLabel:getContentSize().width
    star:setPosition(xPos, 120 - 28)
    baseInfoItem:addChild(star)
end

local textList = {}
table.insert(textList, string.format(TR("等级:%s%s"), colorRedWine, gemModel.LV))
local stackCount = tonumber(data._stackCount or data.Num) or 1
if stackCount > 1 then
    table.insert(textList, string.format("Số lượng:%s%d", colorRedWine, stackCount))
end
for _, item in pairs(AnalysisStrAttrList(gemModel.attrStr)) do
    table.insert(textList, string.format("%s:%s%s", FightattrName[tonumber(item.fightattr)], colorRedWine, item.value))
end

local xPos, xOffset = 120, 230
local yPos, yOffset = 70, -25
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

-----------------------------------------------------------
-- 简介
local introduceItem = self:createIntroduceItem(gemModel.intro, true)
table.insert(itemTable, introduceItem)

return itemTable
end


-- 创建cardnode
local function createItem(self, data)
local showAttr = {CardShowAttr.eBorder,}
local stackCount = tonumber(data._stackCount or data.Num) or 1
if stackCount > 1 or ConfigFunc:gemIsStack(data.ModelId) then
    table.insert(showAttr, CardShowAttr.eNum)
else
table.insert(showAttr, CardShowAttr.eLevel)
end
return "setGem", showAttr, false
end


-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
local enableBtns = {OptionBtnTag.eFuse}

-- 检查妖灵功能是否开放
local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eGem)
if not isOpen then
    return enableBtns
end

return enableBtns
end


return {
name           = BagModel.items[BagType.eGem].name,
bagType        = BagType.eGem,
createInfoFunc = createGemNodes,
createItemFunc = createItem,
getOptBtnFunc  = getOptButtons,
}
