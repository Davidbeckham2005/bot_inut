--[[
-- 文件名：TreasurePropertyLayer.lua
-- 描述：装备模块-宝物属性
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.TreasureStepRelation")
require("Config.HeroModel")
require("Config.TreasureModel")
local Ctrl = require("Common.Ctrl")
local EquipmentCommon = require("Equipment.EquipmentCommon")
local FightattrKey = EquipmentCommon.FightattrKey



local TreasurePropertyLayer = class("TreasurePropertyLayer", function()
    return Ctrl.newNode()
end)



--[[
-- @param params = {
-- parent,
-- data,
-- popup,
-- }
--]]
function TreasurePropertyLayer:ctor(params)
    -- 该页面显示宝物的数据
    self.mTreasureObj = params.data

    -- 页面显示大小
    self.mViewSize = cc.size(460, 520)
    -- 页面中各个部分之间的间隙
    self.mMargin = 10

    self:setContentSize(self.mViewSize)
    self:setAnchorPoint(display.ANCHOR_POINTS[display.CENTER])

    self:initUI(params.data)
end


function TreasurePropertyLayer:initUI()
    local nodes = {}

    local titleNode = self:createTitleNode()
    table.insert(nodes, titleNode)

    local baseNode = self:createBaseProperty()
    table.insert(nodes, baseNode)

    local heroNode = self:createHeroProperty()
    if heroNode then
        table.insert(nodes, heroNode)
    end

    local refineNode = self:createRefineProperty()
    if refineNode then
        table.insert(nodes, refineNode)
    end

    local unlockNode = self:createUnlockProperty()
    if unlockNode then
        table.insert(nodes, unlockNode)
    end


    local descNode = self:createDescView()
    table.insert(nodes, descNode)

    local container = Ctrl.linearLayout({
        nodes= nodes,
        direction= "vertical",
        margin= 15,
        align= display.LEFT_CENTER,
    })
    local containerSize = container:getContentSize()

    -- 采用滑动形式
    local scrollView = cc.ScrollView:create(self.mViewSize, container)
    scrollView:setDirection(1)
    scrollView:setPosition(0, 0)
    self:addChild(scrollView)

    -- container
    local x, y = self.mViewSize.width / 2 + 10, self.mViewSize.height - containerSize.height
    container:setAnchorPoint(display.ANCHOR_POINTS[display.BOTTOM_CENTER])
    container:setPosition(x, y)
end


function TreasurePropertyLayer:createTitleNode()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 120)
    container:setContentSize(nodeSize)

    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setTreasure(self.mTreasureObj, {CardShowAttr.eBorder})
    equipNode:setPosition(50, 50)
    container:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(self.mTreasureObj.quality)
--    starLvNode:setPosition(200, 30)
--    container:addChild(starLvNode)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(self.mTreasureObj)
    nameLabel:setPosition(220, 70)
    container:addChild(nameLabel)

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[self.mTreasureObj.typeID],
        size= 22,
        color= ColorList.ccBlack,
    })
    typeLabel:align(display.LEFT_CENTER, 340, 70)
    container:addChild(typeLabel)

    return container
end

-- 基础属性
function TreasurePropertyLayer:createBaseProperty()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 0)

    -- 分隔线
    local frameSize = cc.size(nodeSize.width - 20, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + self.mMargin

    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("基本属性："),
        size= 22,
        color = ColorList.ccBlack,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + self.mMargin

    -- 宝物属性
    local baseAtrrs =  ConfigFunc:getTreasureBaseViewItem(self.mTreasureObj.TreasureModelId, self.mTreasureObj.Lv)
    table.insert(baseAtrrs, 1, {name = TR("等级"), value = string.format("%d/%d", self.mTreasureObj.Lv, self.mTreasureObj.maxLV)})
    if EquipmentCommon.isTreasureExp(self.mTreasureObj) then  -- 判断是否是宝物经验
        local totalExp = (tonumber(self.mTreasureObj.baseExp) or 0) + (tonumber(self.mTreasureObj.EXP) or 0)
        local expStr
        if totalExp >= 1e12 then expStr = string.format("%.2fT", totalExp / 1e12)
        elseif totalExp >= 1e9 then expStr = string.format("%.2fB", totalExp / 1e9)
        elseif totalExp >= 1e6 then expStr = string.format("%.2fM", totalExp / 1e6)
        else expStr = tostring(math.floor(totalExp)) end
        table.insert(baseAtrrs, {name = TR("经验"), value = expStr})
    end

    local labellist = {}
    for i, item in ipairs(baseAtrrs) do
        local tempLabel = Ctrl.newLiteral({
            text= string.format("%s:{61250A}%s", item.name, item.value),
            size= 22,
            color= ColorList.ccBlack
        })
        table.insert(labellist, tempLabel)
    end

    local baseNode = Ctrl.tableLayout({
        nodes= labellist, size= cc.size(400, 0),
        padding= {left= 0, top=0, right= 0, bottom= 10},
        row= 0, col= 2, align= display.LEFT_CENTER,
        --debug= true,
    })
    local baseSize = baseNode:getContentSize()
    nodeSize.height = nodeSize.height + baseSize.height + self.mMargin

    container:setContentSize(nodeSize)

    local offset = nodeSize.height - frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - self.mMargin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - baseSize.height - self.mMargin
    baseNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(baseNode)

    return container
end

-- 精炼属性
function TreasurePropertyLayer:createRefineProperty()
    if self.mTreasureObj.maxStep < 1 then return end

    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 0)

    -- 分隔线
    local frameSize = cc.size(nodeSize.width-20, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + self.mMargin


    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("进阶属性："),
        size= 22,
        color = ColorList.ccBlack,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + self.mMargin


    -- 一排最多显示10个
    local refineNode = EquipmentCommon.newRefineNode({
        step= self.mTreasureObj.Step,
        max= self.mTreasureObj.maxStep,
    })
    refineNode:setScale(0.85)
    local refineSize = refineNode:getContentSize()
    nodeSize.height = nodeSize.height + refineSize.height


    -- 获取宝物精炼相应信息
    local tempList = ConfigFunc:getTreasureStepViewItem(self.mTreasureObj.TreasureModelId, self.mTreasureObj.Step)
    local labellist = {}
    for i, item in ipairs(tempList) do
        local tempLabel = Ctrl.newLiteral({
            text= string.format("%s:{61250A}%s", item.name, item.value),
            size= 22,
            color= ColorList.ccBlack
        })
        table.insert(labellist, tempLabel)
    end

    local stepNode = Ctrl.tableLayout({
        nodes= labellist, size= cc.size(400, 0),
        padding= {left= 0, top=0, right= 0, bottom= 10},
        row= 0, col= 2, align= display.LEFT_CENTER,
        --debug= true,
    })
    local stepSize = stepNode:getContentSize()
    nodeSize.height = nodeSize.height + stepSize.height + self.mMargin
    container:setContentSize(nodeSize)

    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - self.mMargin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    if refineNode then
        offset = offset - refineSize.height
        refineNode:setAnchorPoint(0, 0)
        refineNode:setPosition(50, 0)
        container:addChild(refineNode)
    end

    offset = offset - stepSize.height - self.mMargin
    stepNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(stepNode)

    return container
end

-- 解锁
function TreasurePropertyLayer:createUnlockProperty()
    -- 解锁属性
    local tempActiveAttr = ConfigFunc:getTreasureLvActiveItem(self.mTreasureObj.TreasureModelId, self.mTreasureObj.Lv)
    if #tempActiveAttr == 0 then
        return
    end
    local unlockLabelList = {}
    for index, itemV in pairs(tempActiveAttr) do
        local isUnlock = self.mTreasureObj.Lv >= itemV.needLV
        local tempFormatStr = isUnlock and "{000000}%s:{6C0101}%s" or "{585045}%s:%s"
        local tempList = ConfigFunc:getTreasureLvActiveViewItem(itemV)

        local tempAttr = ""
        for i, item in pairs(tempList) do
            local tempStr = string.format(tempFormatStr, item.name, item.value)
            tempAttr = tempAttr .. tempStr
        end
        local lockHint = isUnlock and string.format(TR("{000000}(%d级 已解锁)"), itemV.needLV) or string.format(TR("{585045}(%d级解锁)"), itemV.needLV)
        local tempLabel = ui.newLabel({
            text = string.format("%s  %s", tempAttr, lockHint),
            font = _FONT_DEFAULT,
            size = 22,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            dimensions = cc.size(self.mViewSize.width * 0.8, 30)
        })
        table.insert(unlockLabelList, tempLabel)
    end

    local unlockNode = Ctrl.linearLayout({nodes= unlockLabelList, direction= "vertical", margin= 10})


    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 0)

    -- 分隔线
    local frameSize = cc.size(nodeSize.width-20, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + self.mMargin

    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("解锁属性："), size= 22, color = ColorList.ccBlack,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + self.mMargin


    local unlockSize = unlockNode:getContentSize()
    nodeSize.height = nodeSize.height + unlockSize.height + self.mMargin


    container:setContentSize(nodeSize)


    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - self.mMargin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - unlockSize.height - self.mMargin
    unlockNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(unlockNode)

    return container
end

-- 羁绊
function TreasurePropertyLayer:createHeroProperty()
    local prHeroModelIds = self.mTreasureObj.prHeroModelIds
    if not prHeroModelIds or #prHeroModelIds < 1 then return end

    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 0)

    -- 边框
    local frameSize = cc.size(nodeSize.width-20, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + self.mMargin

    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("宝物羁绊："), size= 22, color = ColorList.ccBlack,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + self.mMargin

    local foundMainHero = false
    local tempListView = ccui.ListView:create()
    tempListView:setDirection(ccui.ScrollViewDir.horizontal)
    tempListView:setBounceEnabled(true)
    tempListView:setContentSize(cc.size(450, 120))
    tempListView:setPosition(cc.p(0, 0))
    container:addChild(tempListView)

    for index, heroModelId in ipairs(prHeroModelIds) do
        local isMainHero = Ctrl.isPlayerModel(heroModelId)
        if not isMainHero or not foundMainHero then
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(cc.size(90, 100))
            tempListView:pushBackCustomItem(lvItem)

            local tempCard = require("Common.CardNode").new({})
            lvItem:addChild(tempCard)
            tempCard:setScale(0.75)

            local tempModelId = heroModelId
            if isMainHero then
                foundMainHero = true
                tempModelId = NetworkResData:getMainSlotInfo().HeroModelId
            end
            tempCard:setHero({HeroModelId = tempModelId}, {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eHeroRace})
            tempCard:setPosition(cc.p(50, 50))

            -- 判断玩家是有拥有该类型学员
            if NetworkResData:findHeroByModelId(tempModelId) then
                local tempSize = tempCard:getContentSize()
                ui.newEffect({
                    parent = tempCard,
                    effectName = "effect_ui_dapeikuang_tishi",
                    position = cc.p(tempSize.width / 2, tempSize.height / 2),
                    loop = true,
                    endRelease = true,
                })
            end
        end
    end

    nodeSize.height = nodeSize.height + 100
    container:setContentSize(nodeSize)

    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - self.mMargin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    return container
end

function TreasurePropertyLayer:createDescView()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.mViewSize.width, 42)

    -- 边框
    local frameSize = cc.size(nodeSize.width, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + self.mMargin


    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("宝物简介："),
        color = ColorList.ccBlack,
        size= 22,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + self.mMargin


    -- 内容
    local descLabel = ui.newLabel({
        text= self.mTreasureObj.intro,
        size= 20, color= ColorList.ccBlack,
        textValign= ui.TEXT_VALIGN_TOP,
        dimensions= cc.size(400, 0),
    })
--    descLabel:setLineHeight(30)
    local descSize = descLabel:getContentSize()
    nodeSize.height = nodeSize.height + descSize.height + self.mMargin

    container:setContentSize(nodeSize)

    local offset = nodeSize.height - frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - self.mMargin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - descSize.height - self.mMargin
    descLabel:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(descLabel)

    return container
end

return TreasurePropertyLayer
