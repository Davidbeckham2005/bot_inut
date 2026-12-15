--[[
    filename: BagExProps.lua
    description: 背包->道具相关
    date: 2015.07.23

    author: 杨科
    email:  h3rvgo@gmail.com
-- ]]

require("Config.QualityModel")
require("Config.GoodsModel")
require("Config.GoodsOutputRelation")

-- 属性显示的红色
local colorRedWine = "{8A0604}"

-- 创建[道具]需要显示的信息
local function createPropsInfoNodes(self, data)
    local goodModel
    if ResourceSubIsCharge(math.floor(data.GoodsModelId / 10000)) then
        goodModel = GoodsDjqModel.items[data.GoodsModelId]
    else
        goodModel = GoodsModel.items[data.GoodsModelId]
    end
    local itemTable = {}

    if not goodModel then
        return itemTable
    end

    local tabTag = 1
    if goodModel.typeID and goodModel.typeID == ResourcetypeSub.ePetDebris then -- 宠物碎片
        tabTag = PetHomeTab.ePetDebris
    else
        tabTag = BagSceneTab.eProps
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

    local itemHeight = introLabel:getContentSize().height + 50
    if itemHeight < 120 then
        itemHeight = 120
    end
    local baseInfoItem = self:createInfoItem(itemHeight)
    introLabel:setPosition(120, itemHeight - 50)
    baseInfoItem:addChild(introLabel)
    table.insert(itemTable, baseInfoItem)

    -- 图片
    local cardNode = self:createGoodsItem(tabTag, data, nil, {CardShowAttr.eBorder})
    cardNode:setPosition(60, itemHeight - 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(goodModel.name, goodModel.quality, itemHeight - 30))

    -- 是否道具碎片
    local outGoodsModel
    local outputModelIds
    if goodModel.typeID == ResourcetypeSub.ePropsDebris then
        outGoodsModel = GoodsModel.items[goodModel.outputModelID]
        if outGoodsModel then
            outputModelIds = GoodsOutputRelation.items[outGoodsModel.goodsOutputOddsCode]
        end
    elseif goodModel.typeID == ResourcetypeSub.eBoxChoice then
        outputModelIds = GoodsOutputRelation.items[goodModel.goodsOutputOddsCode]
    elseif goodModel.typeID == ResourcetypeSub.eBoxOdds then
        outputModelIds = GoodsOutputRelation.items[goodModel.goodsOutputOddsCode]
    end

    local showGoodsList = {}
    for i,v in ipairs(outputModelIds or {}) do
        if v.ISView == 1 then
            table.insert(showGoodsList,v)
        end
    end

    if next(showGoodsList) then
        -- 可选数量
        local outCount = #showGoodsList
        -- 显示行数
        local line = math.ceil(outCount / 4)
        -- 宽度
        local width = self.mGoodsInfoViewSize.width

        local totalHeight = line * 125 + 15

        if outGoodsModel then
            local outIntroLabel = ui.newLabel{
                text       = string.format("%s%s%s%s", colorRedWine, outGoodsModel.name, ColorList.black, outGoodsModel.intro),
                size       = 24,
                color      = ColorList.ccBlack,
                align      = ui.TEXT_ALIGN_LEFT,
                vAlign     = ui.TEXT_VALIGN_TOP,
                dimensions = cc.size(width - 50, 0),
            }
            outIntroLabel:setAnchorPoint(cc.p(0, 1))

            -- 高度
            totalHeight = totalHeight + outIntroLabel:getContentSize().height + 35

            outIntroLabel:setPosition(15, totalHeight - 5)
            outIntroLabel:setAnchorPoint(cc.p(0, 1))
        end

        -- 创建cell
        local item = self:createInfoItem(totalHeight)
        table.insert(itemTable, item)

        if outIntroLabel then
            item:addChild(outIntroLabel)
        end

        -- 创建头像
        for row = 1, line do
            for col = 1, 4 do
                local tempData = showGoodsList[(row - 1) * 4 + col]
                if not tempData then
                    break
                end

                local cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eHeroRace}
                if tempData.outputTypeID == ResourcetypeSub.eNewZhenJue then
                    table.insert(cardShowAttrs, CardShowAttr.eZhenJueType)
                    table.insert(cardShowAttrs, CardShowAttr.eZhenJueStep)
                elseif tempData.outputTypeID == ResourcetypeSub.eNewZhenJueDebris then
                    table.insert(cardShowAttrs, CardShowAttr.eDebris)
                end

                local cardNode, cardInfo = createCardNode({
                    resourceTypeSub = tempData.outputTypeID,
                    modelId         = tempData.outputModelID,
                    num             = tempData.outputNum,
                    isTouch         = true,
                    cardShowAttrs   = cardShowAttrs,
                })
                cardNode:setPosition(120 * col, (line - row) * 125 + 90)
                item:addChild(cardNode)
            end
        end
    end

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
    local enableBtns = {}

    local model
    if ResourceSubIsCharge(math.floor(data.GoodsModelId / 10000)) then
        model = GoodsDjqModel.items[data.GoodsModelId]
    else
        model = GoodsModel.items[data.GoodsModelId]
    end

    if model.typeID == ResourcetypeSub.ePropsDebris 
       or model.typeID == ResourcetypeSub.eDemonFashionDebris then
        -- 合成
        table.insert(enableBtns, OptionBtnTag.eFuse)
    elseif model and model.ifUse == true then
        -- 使用
        table.insert(enableBtns, OptionBtnTag.eUse)
    end

    if model and model.sellTypeID > 0 and model.sellNum > 0 then
        -- 出售
        table.insert(enableBtns, OptionBtnTag.eSell)
    end

    return enableBtns
end


return {
    name           = BagModel.items[BagType.eProps].name,
    bagType        = BagType.eProps,
    createInfoFunc = createPropsInfoNodes,
    createItemFunc = createItem,
    getOptBtnFunc  = getOptButtons,
}
