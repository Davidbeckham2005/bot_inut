--[[
    filename: BagExZhenJue.lua
    description: 背包->阵决相关
    date: 2017.2.10

    author: yuechunlin
-- ]]

-- 属性显示的红色
local colorRedWine = "{8A0604}"

-- 创建[宝石]需要展示的信息
local function createZhenJueNodes(self, data)
    local itemTable = {}

    local zhenJueModel = ZhenjueModel.items[data.ModelId]
    if not zhenJueModel then
        return itemTable
    end

    -- 基本信息:CardNode、名字、属性
    local baseInfoItem = self:createInfoItem(120)
    table.insert(itemTable, baseInfoItem)

    -- 图标
    local cardNode = self:createGoodsItem(BagSceneTab.eZhenJue, data, nil, {CardShowAttr.eBorder})

    cardNode:setPosition(60, 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(zhenJueModel.name, zhenJueModel.quality))

    -- 洗练属性
    local totalAttrs = calcZhenJueTotalAttr(data, zhenJueModel)
    local textList = {}
    local stackCount = tonumber(data._stackCount or data.Num) or 1
    if stackCount > 1 then
        table.insert(textList, string.format("Số lượng:%s%d", colorRedWine, stackCount))
    end
    for i,v in ipairs(totalAttrs) do
        table.insert(textList, string.format("%s:%s%d", FightattrName[tonumber(v.fightattr)], colorRedWine, v.value))
    end

    local xPos, xOffset = 120, 230
    local yPos, yOffset = 70, -25
    for i = 1, #textList do
        local label = ui.newLabel{
            text      = textList[i],
            size      = 24,
            color     = ColorList.ccBlack,
        }
        label:setAnchorPoint(cc.p(0, 1))
        label:setPosition(xPos + ((i - 1)%2) * xOffset, yPos + math.floor((i - 1)/2) * yOffset)
        baseInfoItem:addChild(label)
    end

    -- 简介
    local introduceItem = self:createIntroduceItem(zhenJueModel.intro, true)
    table.insert(itemTable, introduceItem)

    return itemTable
end


-- 创建cardnode
local function createItem(self, data)
    local showAttr = {CardShowAttr.eBorder, CardShowAttr.eScore, CardShowAttr.eZhenJueType, CardShowAttr.eZhenJueStep}
    local stackCount = tonumber(data._stackCount or data.Num) or 1
    if stackCount > 1 or ConfigFunc:gemIsStack(data.ModelId) then
        table.insert(showAttr, CardShowAttr.eNum)
    end
    return "setZhenJue", showAttr, false
end

-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
    local enableBtns = {OptionBtnTag.eDisassemble}

    -- 检查妖灵功能是否开放
    local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjue)
    if not isOpen then
        return enableBtns
    end

    return enableBtns
end


return {
    name           = BagModel.items[BagType.eZhenJue].name,
    bagType        = BagType.eZhenJue,
    createInfoFunc = createZhenJueNodes,
    createItemFunc = createItem,
    getOptBtnFunc  = getOptButtons,
}