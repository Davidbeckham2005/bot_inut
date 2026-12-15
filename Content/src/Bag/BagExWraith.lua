--[[
filename: BagExWraith.lua
description: 背包->妖灵相关
date: 2015.07.23

author: 杨科
email:  h3rvgo@gmail.com
-- ]]

require("Config.QualityModel")
pcall(require, "Config.NewWraithModel")

-- 属性显示的红色
local colorRedWine = "{8A0604}"

-- 创建[妖灵]需要展示的信息
local function createNewWraithNodes(self, data)
local itemTable = {}

local wraithModel = (NewWraithModel and NewWraithModel.items and data and data.NewWraithModelId)
    and NewWraithModel.items[data.NewWraithModelId] or nil
if not wraithModel then
    return itemTable
end

-----------------------------------------------------------
-- 基本信息:CardNode、名字、属性
local baseInfoItem = self:createInfoItem(120)
table.insert(itemTable, baseInfoItem)

-- 图标
local cardNode = self:createGoodsItem(BagSceneTab.eNewWraith, data, nil, {CardShowAttr.eBorder})

cardNode:setPosition(60, 60)
baseInfoItem:addChild(cardNode)

-- 名字
baseInfoItem:addChild(self:createNameLabel(wraithModel.name, wraithModel.quality))

-- 星级
local cntStar = QualityModel.items[wraithModel.quality].starLV
if cntStar then
    local star, starWidth = self:createStars(cntStar)
    local xPos = 120 + 260 -- 使用固定宽度 nameLabel:getContentSize().width
    star:setPosition(xPos, 120 - 28)
    baseInfoItem:addChild(star)
end

local textList = {}
local attrInfoList = ConfigFunc:getNewWraithAttrInfo(data.NewWraithModelId, data.Lv)
for _, item in pairs(attrInfoList) do
    table.insert(textList, string.format("%s:%s%s", item.name, colorRedWine, item.value))
end

local xPos, xOffset = 120, 230
local yPos, yOffset = 70, -25
for i = 1, #attrInfoList do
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
local introduceItem = self:createIntroduceItem(wraithModel.intro, true)
table.insert(itemTable, introduceItem)

return itemTable
end


-- 创建cardnode
local function createItem(self, data)
local showAttr = {CardShowAttr.eBorder,}
if ConfigFunc:newWraithHaveNum(data.NewWraithModelId) then
    table.insert(showAttr, CardShowAttr.eNum)
else
table.insert(showAttr, CardShowAttr.eLevel)
end
return "setNewWraith", showAttr, false
end


-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
local enableBtns = {}

-- 检查妖灵功能是否开放
local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eNewWraith)
if not isOpen then
    return enableBtns
end

if not ConfigFunc:newWraithIsEXPWraith(data.NewWraithModelId) then
    table.insert(enableBtns, OptionBtnTag.eNewWraithLvUp)
end

return enableBtns
end


return {
name           = BagModel.items[BagType.eNewWraith].name,
bagType        = BagType.eNewWraith,
createInfoFunc = createNewWraithNodes,
createItemFunc = createItem,
getOptBtnFunc  = getOptButtons,
}
