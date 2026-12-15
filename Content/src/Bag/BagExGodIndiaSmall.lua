--[[
    filename: BagExGodIndiaSmall.lua
    description: 背包->神纹相关
    date: 2017.9.18

    author: wangzhi
-- ]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = TR("神纹")
-- myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
--     return 
-- end

-- 创建cardnode
myConfig.createItemFunc = function (self, data)
    local showAttr    = {CardShowAttr.eBorder, CardShowAttr.eLevel}
    local inFormation = GodIndiaHelper.isGodIndiaSmallEquipped(data.Id)
    local isNew       = NetworkResData:idInNewGodindiaSmallList(data.Id)
    if inFormation then table.insert(showAttr, CardShowAttr.eBattle) end
    if (tonumber(data.Num) or 1) > 1 then table.insert(showAttr, CardShowAttr.eNum) end
    
    return "setGodIndiaSmall", showAttr, isNew, inFormation
end

myConfig.createInfoFunc = function (self, data)
    local itemTable = {}

    local model = GodindiaSmallModel.items[data.ModelId]
    if not model then
        return itemTable
    end

    -----------------------------------------------------------
    -- 基本信息:CardNode、名字、属性
    local baseInfoItem = self:createInfoItem(120)
    table.insert(itemTable, baseInfoItem)

    -- 图标
    local cardNode = self:createGoodsItem(GodIndiaHomeTab.eGodIndiaSmall, data, nil, {CardShowAttr.eBorder})

    cardNode:setPosition(60, 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(model.name, model.quality))

    local textList = {}
    local attr     = GodIndiaHelper.getGodIndiaSmallAttr(data)
    for _, item in pairs(attr) do
        table.insert(textList, string.format("%s:{8A0604}%s", FightattrName[tonumber(item.fightattr)], item.value))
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
    local introduceItem = self:createIntroduceItem(model.des, true)
    table.insert(itemTable, introduceItem)

    return itemTable
end

return myConfig