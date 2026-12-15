--[[
    filename: BagExGodIndiaBig.lua
    description: 背包->铭刻相关
    date: 2017.9.18

    author: wangzhi
-- ]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = TR("铭刻")
-- myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
--     return 
-- end

-- 创建cardnode
myConfig.createItemFunc = function (self, data)
    local showAttr    = {CardShowAttr.eBorder, CardShowAttr.eLevel}
    local inFormation = GodIndiaHelper.isGodIndiaBigEquipped(data.Id)
    local isNew       = NetworkResData:idInNewGodindiaBigList(data.Id)
    if inFormation then table.insert(showAttr, CardShowAttr.eBattle) end
    if (tonumber(data.Num) or 1) > 1 then table.insert(showAttr, CardShowAttr.eNum) end
    
    return "setGodIndiaBig", showAttr, isNew, inFormation
end

myConfig.createInfoFunc = function (self, data)
    local itemTable = {}

    local model = GodindiaBigModel.items[data.ModelId]
    if not model then
        return itemTable
    end

    -----------------------------------------------------------
    -- 基本信息:CardNode、名字、等级
    local baseInfoItem = self:createInfoItem(120)
    table.insert(itemTable, baseInfoItem)

    -- 图标
    local cardNode = self:createGoodsItem(GodIndiaHomeTab.eGodIndiaBig, data, nil, {CardShowAttr.eBorder})

    cardNode:setPosition(60, 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(model.name, model.quality))

    local textList = {}
    table.insert(textList, string.format(TR("等级:{8A0604}%s"), data.Lv))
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
    if data.TalIDStr and string.len(data.TalIDStr) == 0 then
        local attrInfoItem = self:createGodIndiaBigAttrItem(data, true)
        table.insert(itemTable, attrInfoItem)
    else
        local attrInfoItem = self:createGodIndiaBigAttrItem(data, true)
        table.insert(itemTable, attrInfoItem)
        
        local talItem = self:createGodIndiaBigTalItem(data, true)
        table.insert(itemTable, talItem)
    end

    return itemTable
end

return myConfig