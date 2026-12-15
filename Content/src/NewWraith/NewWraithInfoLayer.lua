--[[
文件名：NewWraithInfoLayer
描述：新妖灵信息展示页面
创建人：liaoyuangang
创建时间：2015.05.27
-- ]]

local NewWraithInfoLayer = class("NewWraithInfoLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
closeBtnImage = "c_15.png",
title = TR("妖灵信息")
}))
end)

--[[
-- 参数
newWraith：数据格式为
{
Id:实体Id
NewWraithModelId:新妖灵模型Id
Lv:等级
TotalExp:总经验
}
-- ]]
function NewWraithInfoLayer:ctor(newWraith)
    if newWraith then
        if IdIsValid(newWraith.Id) then
            self.mNewWraith = NetworkResData:getNewWraith(newWraith.Id)
        else
        self.mNewWraith = clone(newWraith)
    end
    local leftBorderPos = 100

    -- 创建新妖灵卡牌
    local tempCard = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = false,
    })
    tempCard:setAnchorPoint(cc.p(0, 0.5))
    tempCard:setPosition(cc.p(leftBorderPos, self.mBgSize.height * 0.65))
    self.mBgSprite:addChild(tempCard)
    local cardShowAttr = tempCard:setNewWraith(self.mNewWraith, {CardShowAttr.eBorder})
    -- 重新设置卡牌星星的位置
    -- local starNode = cardShowAttr[CardShowAttr.eStar].node
    -- if starNode then
    --     local cardSize = tempCard:getContentSize()
    --     starNode:setAnchorPoint(cc.p(0, 0.5))
    --     starNode:setPosition(cc.p(cardSize.width * 1.35, cardSize.height * 0.17))
    -- end

    local newWraithModel = self.mNewWraith and NewWraithModel.items[self.mNewWraith.NewWraithModelId]
    -- 创建新妖灵的名称
    local nameLabel = ui.newLabel({
    text = newWraithModel.name,
    size = 24,
    color = GetColorByQuality(newWraithModel.quality, 1),
    font = _FONT_TITLE,
    needOutLine = true,
    outlineSize = 2,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_CENTER,
    })
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    nameLabel:setPosition(cc.p(leftBorderPos + 120, self.mBgSize.height * 0.66))
    self.mBgSprite:addChild(nameLabel)

    -- 基本属性和卡牌的分隔线
    local tempSprite = ui.newScale9Sprite("c_40.png")
    tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.68, 4))
    tempSprite:setPosition(self.mBgSize.width * 0.5, self.mBgSize.height * 0.56)
    self.mBgSprite:addChild(tempSprite)

    -- 基本属性Title
    local tempLabel = ui.newLabel({
    text = TR("基本属性"),
    size = 24,
    color = ColorList.ccBlack,
    font = _FONT_DEFAULT,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(leftBorderPos, self.mBgSize.height * 0.52))
    self.mBgSprite:addChild(tempLabel)

    -- 新妖灵等级、属性和和经验
    local attrInfoList = ConfigFunc:getNewWraithAttrInfo(self.mNewWraith.NewWraithModelId, self.mNewWraith.Lv or 1)
    table.insert(attrInfoList, 1, {name = TR("等级"), value = tostring(self.mNewWraith.Lv or 1)})
    table.insert(attrInfoList, {name = TR("经验"), value = tostring(self.mNewWraith.TotalExp or newWraithModel.baseExp)})
    local tempWidth = 160
    for index, item in pairs(attrInfoList) do
        local tempStr = string.format("%s: {6C0101}%s", item.name, item.value)
        local tempLabel =  ui.newLabel({
        text = tempStr,
        size = 22,
        color = ColorList.ccBlack,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        x = leftBorderPos + 30 + math.mod(index - 1, 2) * tempWidth,
        y = self.mBgSize.height * 0.47 - math.floor((index - 1) / 2) * 35,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(tempLabel)
    end

    -- 妖灵简介 和 基本属性的分隔线
    tempSprite = ui.newScale9Sprite("c_40.png")
    tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.68, 4))
    tempSprite:setPosition(self.mBgSize.width * 0.5, self.mBgSize.height * 0.37)
    self.mBgSprite:addChild(tempSprite)

    -- 妖灵简介的Title
    tempLabel = ui.newLabel({
    text = TR("妖灵简介"),
    size = 24,
    color = ColorList.ccBlack,
    font = _FONT_DEFAULT,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(leftBorderPos, self.mBgSize.height * 0.33))
    self.mBgSprite:addChild(tempLabel)

    -- 新妖灵的描述
    local introLabel = ui.newLabel({
    text = newWraithModel.intro,
    size = 22,
    color = ColorList.ccBlack,
    font = _FONT_DEFAULT,
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIGN_TOP,
    x = leftBorderPos + 30,
    y = self.mBgSize.height * 0.29,
    })
    introLabel:setMaxLineWidth(self.mBgSize.height * 0.65)
    introLabel:setAnchorPoint(cc.p(0, 1))
    self.mBgSprite:addChild(introLabel)
end
end

return NewWraithInfoLayer
