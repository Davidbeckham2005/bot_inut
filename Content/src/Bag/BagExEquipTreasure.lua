--[[
    filename: BagExEquipTreasure.lua
    description: 背包->装备宝物相关
    date: 2015.07.23

    author: 杨科
    email:  h3rvgo@gmail.com
-- ]]

local Ctrl = require("Common.Ctrl")
local EquipmentCommon = require("Equipment.EquipmentCommon")

require("Config.EquipModel")
require("Config.EquipStepRelation")
require("Config.QualityModel")
require("Config.TreasureModel")
require("Config.EquipStepRelation")


-- 属性显示的红色
local colorRedWine = "{8A0604}"


-- 创建套装信息
local function createGroupEquipment(self, equipGroupID, modelIDs, equipModel)
    local itemHeight = 160

    local groupItem = self:createInfoItem(itemHeight)

    local itemSize = groupItem:getContentSize()

    local haveGroupCount = 0
    -- 创建套装图标
    local xPos = 80
    local cardNodes = {}
    for i, id in ipairs(modelIDs) do
        local cardNode = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = true,
        })
        cardNode:setEquipment({EquipModelId = id}, {CardShowAttr.eBorder, CardShowAttr.eName})
        cardNode:setPosition(xPos, itemHeight - 50)

        if NetworkResData:findEquipByModelId(id) then
            haveGroupCount = haveGroupCount + 1
        else
            cardNode:setOpacity(120)  -- 假设没有该装备
        end

        groupItem:addChild(cardNode)
        xPos = xPos + 136

        table.insert(cardNodes, cardNode)
    end

    local tempLabel = ui.newLabel({
        text  = TR("套装属性:"),
        size  = 25,
        color = ColorList.ccBlack,
        x     = 15,
        y     = itemHeight - 130,
    })
    tempLabel:setAnchorPoint(cc.p(0, 1))
    groupItem:addChild(tempLabel)

    local parentPosY = itemHeight - 160
    -- 拥有套装个数，属性加成描述
    local groupHitLables = {}
    local tempGroupViewList = ConfigFunc:getEquipGroupIntro(equipModel and equipModel.equipGroupID or 0)
    for _, item in ipairs(tempGroupViewList) do
        local countHint = string.format(TR("装备%s件"), item.needNum)

        -- 名称
        local hintLabel = ui.newLabel({
            text  = countHint,
            size  = 22,
            color = haveGroupCount < item.needNum and cc.c3b(0x58, 0x50, 0x45) or ColorList.ccBlack,
            font  = _FONT_DEFAULT,
            x     = 40,
            y     = parentPosY - 10,
        })
        hintLabel:setAnchorPoint(cc.p(0, 1))
        groupItem:addChild(hintLabel)

        -- 描述
        -- 拼接属性
        local infoStr = ""
        for i, v in ipairs(item.introList) do
            if i == 3 then
                infoStr = infoStr .. v .. ";\n"
            else
                infoStr = infoStr .. v .. ";"
                local length = string.asciilen(v)
                for i = 1, 12 - length do
                    infoStr = infoStr .. " "
                end
            end
        end
        local infoLabel = ui.newLabel({
            text   = infoStr,
            size   = 22,
            color  = haveGroupCount < item.needNum and cc.c3b(0x58, 0x50, 0x45) or ColorList.ccBlack,
            font   = _FONT_DEFAULT,
            align  = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x      = 155,
            y      = parentPosY,
        })
        infoLabel:setAnchorPoint(cc.p(0, 1))

        infoLabel:setMaxLineWidth(itemSize.width - 155)
        itemHeight = itemHeight + infoLabel:getContentSize().height + 2
        parentPosY = parentPosY - infoLabel:getContentSize().height - 2

        groupItem:addChild(infoLabel)

        table.insert(groupHitLables, {hint = hintLabel, info = infoLabel})
    end

    -- 主角装备属性
    if equipModel.ifLead and equipModel.ifLead > 0 then
        local nodes = {}
        if equipModel.HPRHero and equipModel.HPRHero > 0 then
            table.insert(nodes, {name = Fightattr.eHPR, value = equipModel.HPRHero})
        end
        if equipModel.APRHero and equipModel.APRHero > 0 then
            table.insert(nodes, {name = Fightattr.eAPR, value = equipModel.APRHero})
        end
        if equipModel.DEFRHero and equipModel.DEFRHero > 0 then
            table.insert(nodes, {name = Fightattr.eDEFR, value = equipModel.DEFRHero})
        end

        local tempTable = {}
        for _, v in ipairs(nodes) do
            local name , var = EquipmentCommon.formatFightAttr(v.name, v.value, true)
            local text = string.format("%s%s%s", colorRedWine, name, var)
            table.insert(tempTable, text)
        end

        local hintLabel = ui.newLabel({
            text  = colorRedWine .. TR("装备主角"),
            size  = 22,
            color = cc.c3b(0x58, 0x50, 0x45),
            font  = _FONT_DEFAULT,
            x     = 40,
            y     = parentPosY - 10,
        })
        hintLabel:setAnchorPoint(cc.p(0, 1))
        groupItem:addChild(hintLabel)

        -- 拼接属性
        local infoStr = ""
        for i, v in ipairs(tempTable) do
            if i == 3 then
                infoStr = infoStr .. v .. ";\n"
            else
                infoStr = infoStr .. v .. ";"
                local length = string.asciilen(v)
                for i = 1, 18 - length do
                    infoStr = infoStr .. " "
                end
            end
        end

        local infoLabel = ui.newLabel({
            text   = infoStr,
            size   = 22,
            color  = cc.c3b(0x58, 0x50, 0x45),
            font   = _FONT_DEFAULT,
            align  = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x      = 155,
            y      = parentPosY,
        })
        infoLabel:setAnchorPoint(cc.p(0, 1))

        infoLabel:setMaxLineWidth(itemSize.width - 155)
        itemHeight = itemHeight + infoLabel:getContentSize().height + 2
        parentPosY = parentPosY - infoLabel:getContentSize().height - 2

        groupItem:addChild(infoLabel)

        table.insert(groupHitLables, {hint = hintLabel, info = infoLabel})
    end

    groupItem:setContentSize(cc.size(itemSize.width, itemHeight))

    xPos = 80
    for _, card in ipairs(cardNodes) do
        card:setPosition(xPos, itemHeight - 50)
        xPos = xPos + 136
    end

    parentPosY = itemHeight - 160
    for _, v in ipairs(groupHitLables) do
        v.hint:setPosition(40, parentPosY)
        v.info:setPosition(140, parentPosY)

        parentPosY = parentPosY - v.info:getContentSize().height - 2
    end

    tempLabel:setPosition(15, itemHeight - 130)

    return groupItem
end


-- 创建[装备]需要展示的信息
local function createEquipmentInfoNodes(self, data)
    require("Config.EquipModel")
    local equipModel = EquipModel.items[data.EquipModelId]
    local itemTable = {}

    if not equipModel then
        return itemTable
    end

    -----------------------------------------------------------
    -- 基本信息:CardNode、名字、星星、基础属性
    -- 属性
    local nodes = {
        {name = Fightattr.eHP, value = equipModel.HP + equipModel.HPUP * data.Lv},
        {name = Fightattr.eAP, value = equipModel.AP + equipModel.APUP * data.Lv},
        {name = Fightattr.eDEF, value = equipModel.DEF + equipModel.DEFUP * data.Lv},
        {name = Fightattr.eHIT, value = equipModel.HIT},
        {name = Fightattr.eDOD, value = equipModel.DOD},
        {name = Fightattr.eCRI, value = equipModel.CRI},
        {name = Fightattr.eTEN, value = equipModel.TEN},
        {name = Fightattr.eBLO, value = equipModel.BLO},
        {name = Fightattr.eBOG, value = equipModel.BOG},
        {name = Fightattr.eCRID, value = equipModel.CRID},
        {name = Fightattr.eTEND, value = equipModel.TEND},
    }
    local labelNodes = self:createAttrNodes(nodes)

    -- 等级
    local lvLabel = ui.newLabel{
        text = string.format("%s:%s%d/%d", TR("等级"), colorRedWine, data.Lv, NetworkResData:getPlayerInfo().Lv * 2),
        size = 24,
        color = ColorList.ccBlack,
    }
    lvLabel:setAnchorPoint(cc.p(0, 1))
    table.insert(labelNodes, 1, lvLabel)

    -- 品级
    local qualityLabel = ui.newLabel{
        text = string.format("%s:%s%d", TR("品级"), colorRedWine, ConfigFunc:getEquipItemLv(data.EquipModelId, data.Step)),
        size = 24,
        color = ColorList.ccBlack,
    }
    qualityLabel:setAnchorPoint(cc.p(0, 1))
    table.insert(labelNodes, 2, qualityLabel)

    local equipStackCount = tonumber(data._stackCount or data.Num) or 1
    if equipStackCount > 1 then
        local countLabel = ui.newLabel{
            text = string.format("Số lượng:%s%d", colorRedWine, equipStackCount),
            size = 24,
            color = ColorList.ccBlack,
        }
        countLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, 3, countLabel)
    end

    -- 计算高度
    local itemHeight = 120
    if table.nums(labelNodes) > 4 then
        itemHeight = 120 + 26 * math.ceil((table.nums(labelNodes) - 4) / 2)
    end
    local baseInfoItem = self:createInfoItem(itemHeight)
    table.insert(itemTable, baseInfoItem)

    -- 图标
    local cardNode = self:createGoodsItem(BagSceneTab.eEquipment, data, nil, {CardShowAttr.eBorder})
    cardNode:setPosition(60, itemHeight - 60)
    baseInfoItem:addChild(cardNode)

    -- 名称
    local text = equipModel and (equipModel.equipGroupID > 0 and (TR("[套装]") .. equipModel.name) or equipModel.name) or ""
    if data.Step and data.Step > 0 then
        text = text .. "+" .. tostring(data.Step)
    end
    baseInfoItem:addChild(self:createNameLabel(text, equipModel.quality, itemHeight - 30))

    -- 装备部位
    local typeNameLabel = ui.newLabel{
        text    = ResourcetypeSubName[equipModel.typeID],
        color   = ColorList.ccBlack,
        x       = 520,
        y       = itemHeight - 60,
    }
    typeNameLabel:setAnchorPoint(cc.p(0, 0.5))
    baseInfoItem:addChild(typeNameLabel)

    -- 排布位置
    local xPos, xOffset = 120, 230
    local yPos, yOffset = itemHeight - 50, -26
    for i = 1, #labelNodes do
        labelNodes[i]:setPosition(xPos + ((i - 1)%2) * xOffset, yPos + math.floor((i - 1)/2) * yOffset)
        baseInfoItem:addChild(labelNodes[i])
    end

    -----------------------------------------------------------
    -- 套装展示
    if equipModel.equipGroupID > 0 then
        local modelIds = ConfigFunc:getGroupModelIds(data.EquipModelId, data.Id)
        local groupItem = createGroupEquipment(self, equipModel.equipGroupID, modelIds, equipModel)
        table.insert(itemTable, groupItem)
    end

    -----------------------------------------------------------
    -- 简介
    local introduceItem = self:createIntroduceItem(equipModel.intro, true)
    table.insert(itemTable, introduceItem)

    return itemTable
end

-- 创建[宝物]需要展示的信息
local function createTreasureInfoNodes(self, data)
    local itemTable = {}

    require("Config.TreasureModel")
    local model = TreasureModel.items[data.TreasureModelId]
    -----------------------------------------------------------
    -- 基本信息:CardNode、名字、星星、基础属性

    -- 属性
    local labelNodes = {}
    -- 等级
    if model.maxLV > 0 then
        require("Config.TreasureLvRelation")
        --local lvupModel = TreasureLvRelation.items[data.TreasureModelId][data.Lv]

        local baseAttrs = ConfigFunc:getTreasureBaseViewItem(data.TreasureModelId, data.Lv)

        for _, v in ipairs(baseAttrs) do
            local label = ui.newLabel{
                text = string.format("%s:%s%s", v.name, colorRedWine, v.value),
                size = 24,
                color = ColorList.ccBlack,
            }
            label:setAnchorPoint(cc.p(0, 1))
            table.insert(labelNodes, label)
        end

        -- 等级
        local lvLabel = ui.newLabel{
            text = string.format("%s:%s%d/%d", TR("等级"), colorRedWine, data.Lv, model.maxLV),
            size = 25,
            color = ColorList.ccBlack,
        }
        lvLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, 1, lvLabel)

        -- 资质
        local quilityLabel = ui.newLabel{
            text    = string.format("%s:%s%d", TR("资质"), colorRedWine, model.quality),
            size    = 24,
            color   = ColorList.ccBlack,
        }
        quilityLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, 2, quilityLabel)
    else
        -- 经验宝物（显示累计EXP和等效数量）
        local baseExp = math.max(1, tonumber(model.baseExp) or 1000)
        local totalExp = baseExp + (tonumber(data.EXP) or 0)
        local stackCount = math.max(1, math.floor(totalExp / baseExp))
        local function fmtBig(n)
            if n >= 1e12 then return string.format("%.2fT", n / 1e12)
            elseif n >= 1e9 then return string.format("%.2fB", n / 1e9)
            elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
            elseif n >= 1e4 then return string.format("%.1fK", n / 1e3)
            else return tostring(math.floor(n)) end
        end
        local expLabel = ui.newLabel{
            text = string.format("%s:%s%s", TR("经验"), colorRedWine, fmtBig(totalExp)),
            size = 24,
            color = ColorList.ccBlack,
        }
        expLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, expLabel)

        local cntLabel = ui.newLabel{
            text = string.format("Số lượng:%s%s", colorRedWine, fmtBig(stackCount)),
            size = 24,
            color = ColorList.ccBlack,
        }
        cntLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, cntLabel)
    end

    -- 计算高度
    local itemHeight = 120
    if table.nums(labelNodes) > 4 then
        itemHeight = 120 + 26 * math.ceil((table.nums(labelNodes) - 4) / 2)
    end
    local baseInfoItem = self:createInfoItem(itemHeight)
    table.insert(itemTable, baseInfoItem)

    -- 图标
    local cardNode = self:createGoodsItem(BagSceneTab.eEquipment, data, nil, {CardShowAttr.eBorder})
    cardNode:setPosition(60, itemHeight - 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(model.name, model.quality, itemHeight - 30))

    local xPos, xOffset = 120, 230
    local yPos, yOffset = itemHeight - 50, -26
    for i = 1, #labelNodes do
        labelNodes[i]:setPosition(xPos + ((i - 1)%2) * xOffset, yPos + math.floor((i - 1)/2) * yOffset)
        baseInfoItem:addChild(labelNodes[i])
    end

    -----------------------------------------------------------
    -- 进阶属性
    if model and model.maxStep > 0 then
        --
        local stepScale = 0.9 -- 显示宝物进阶的图缩放比例
        local stepSize = Ctrl.getImageSize("dz_8.png")
        stepSize.width  = stepSize.width * stepScale
        stepSize.height = stepSize.height * stepScale

        -- 属性
        local attrsList = ConfigFunc:getTreasureStepViewItem(data.TreasureModelId, data.Step)
        -- 属性行数
        local attrsRow = math.ceil(#attrsList / 2)
        -- 宝石行数
        local rowCnt   = math.ceil(model.maxStep / 10)
        -- 计算总高度
        local itemHeight = attrsRow * 30 + math.min(rowCnt, 2) * (stepSize.height + 3) + 50

        local item = self:createInfoItem(itemHeight)
        table.insert(itemTable, item)

        local tempLabel = ui.newLabel({
            text  = TR("进阶属性"),
            size  = 24,
            color = ColorList.ccBlack,
            x     = 15,
            y     = itemHeight - 5,
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        item:addChild(tempLabel)
        
        local xPos, xOffset = 65, stepSize.width + 3
        local yPos, yOffset = itemHeight - 40 - stepSize.height / 2, stepSize.height + 3
        
        local curStep = tonumber(data.Step) or 0
        local maxStep = math.max(1, tonumber(model.maxStep) or 1)
        local bgBatchNode = cc.SpriteBatchNode:create("dz_8.png", maxStep)
        if bgBatchNode then item:addChild(bgBatchNode) end
        local stepBatchNode_1 = cc.SpriteBatchNode:create("db_50020.png", math.max(1, math.min(curStep, 20)))
        if stepBatchNode_1 then item:addChild(stepBatchNode_1) end
        local stepBatchNode_2 = cc.SpriteBatchNode:create("db_50116.png", math.max(1, curStep - 20))
        if stepBatchNode_2 then item:addChild(stepBatchNode_2) end

        local step = 1
        for row = 1, rowCnt do
            if row <= 2 then
                for col = 1, math.min(maxStep - (row - 1) * 10, 10) do
                    local tempX = xPos + (col - 1) * xOffset
                    local tempY = yPos - (row - 1) * yOffset

                    -- step背景
                    if bgBatchNode then
                        local stepBgSprite = cc.Sprite:createWithTexture(bgBatchNode:getTexture())
                        stepBgSprite:setPosition(cc.p(tempX, tempY))
                        bgBatchNode:addChild(stepBgSprite)
                        stepBgSprite:setScale(stepScale)
                    end

                    -- step
                    if (curStep >= step) and stepBatchNode_1 then
                        local stepSprite = cc.Sprite:createWithTexture(stepBatchNode_1:getTexture())
                        stepSprite:setPosition(cc.p(tempX, tempY))
                        stepBatchNode_1:addChild(stepSprite)
                        stepSprite:setScale(stepScale)
                    end
                    step = step + 1
                end
            else
                -- 20级以后重叠在上面显示
                for col = 1, math.min(maxStep - (row - 1) * 10, 10) do
                    local tempX = xPos + (col - 1) * xOffset
                    local tempY = yPos - (row - 3) * yOffset
    
                    -- step
                    if (curStep >= step) and stepBatchNode_2 then
                        local stepSprite = cc.Sprite:createWithTexture(stepBatchNode_2:getTexture())
                        stepSprite:setPosition(cc.p(tempX, tempY))
                        stepBatchNode_2:addChild(stepSprite)
                        stepSprite:setScale(stepScale)
                    end
                    step = step + 1
                end
            end
        end

        -------- 属性
        local xPos, xOffset = 65, 230
        local yPos, yOffset = itemHeight - math.min(rowCnt, 2) * (stepSize.height + 3) - 45, -25
        for index = 1, #attrsList do
            local tempStr = string.format("%s:%s%s", attrsList[index].name, colorRedWine, attrsList[index].value)
            local tempLabel =  ui.newLabel({
                text   = tempStr,
                size   = 24,
                color  = ColorList.ccBlack,
                font   = _FONT_DEFAULT,
                align  = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_CENTER,
                x      = xPos + ((index - 1) % 2) * xOffset,
                y      = yPos + math.floor((index - 1)/2) * yOffset,
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            item:addChild(tempLabel)
        end
    end
    ------------------------------------------------------
    -- 解锁属性
    require("Config.TreasureLvActiveRelation")
    local lvActiveAttr = ConfigFunc:getTreasureLvActiveItem(data.TreasureModelId, data.Lv)
    if #lvActiveAttr > 0 then
        local itemHeight = 40 + #lvActiveAttr * 40
        local item = self:createInfoItem(itemHeight)
        table.insert(itemTable, item)

        local tempLabel = ui.newLabel{
            text = TR("解锁属性"),
            size = 24,
            color = ColorList.ccBlack,
            x = 15,
            y = itemHeight - 5,
        }
        tempLabel:setAnchorPoint(cc.p(0, 1))
        item:addChild(tempLabel)

        local attrStartPosX = 65
        local parentPosY = itemHeight - 40
        for index, itemV in pairs(lvActiveAttr) do
            local isUnlock = data.Lv >= itemV.needLV
            local tempFormatStr = isUnlock and "{000000}%s:{6C0101}%s" or "{585045}%s:%s"

            local tempAttr = ""
            local attrs = ConfigFunc:getTreasureLvActiveViewItem(itemV)
            for _, v in ipairs(attrs) do
                tempAttr = tempAttr .. string.format(tempFormatStr, v.name, v.value)
            end

            local lockHint = isUnlock and string.format(TR("{000000}(%d级 已解锁)"), itemV.needLV) or string.format(TR("{585045}(%d级解锁)"), itemV.needLV)
            local tempLabel = ui.newLabel{
                text = string.format("%s %s", tempAttr, lockHint),
                size = 24,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_CENTER,
                x = attrStartPosX,
                y = parentPosY,
            }
            tempLabel:setAnchorPoint(cc.p(0, 1))
            item:addChild(tempLabel)

            parentPosY = parentPosY - 40
        end
    end

    -------------------------------------------------------------
    -- 宝物羁绊
    if model and model.prHeroModelIds and #model.prHeroModelIds > 0 then
        local tempCount = 0
        local mainHeroModelId = NetworkResData:getMainSlotInfo().HeroModelId
        for index, v in pairs(model.prHeroModelIds) do
            local tempHeroModel = HeroModel.items[v]
            if tempHeroModel and (tempHeroModel.ID == mainHeroModelId  or tempHeroModel.specialType ~= 255) then
                tempCount = tempCount + 1
            end
        end

        local itemHeight = 35 + 40 * math.ceil(tempCount / 4)

        local tempLabel = ui.newLabel({
            text = TR("宝物羁绊"),
            size = 24,
            color = ColorList.ccBlack,
            x = 15,
            y = itemHeight - 5,
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))

        local parentPosY = itemHeight - 35
        local attrStartPosX = 65
        require("Config.HeroModel")
        local mainHeroModelId = NetworkResData:getMainSlotInfo().HeroModelId
        local tempCount = 0
        local labelNodes = {}
        for index, v in pairs(model.prHeroModelIds) do
            local tempHeroModel = HeroModel.items[v]
            if tempHeroModel and (tempHeroModel.ID == mainHeroModelId  or tempHeroModel.specialType ~= 255) then
                local haveHero = NetworkResData:findHeroByModelId(v)
                local tempLabel = ui.newLabel({
                    text = tempHeroModel.name,
                    size = 24,
                    color = haveHero and GetColorByQuality(tempHeroModel.quality, 1) or cc.c3b(0x58, 0x50, 0x45),
                    font = _FONT_DEFAULT,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_CENTER,
                    x = attrStartPosX + (tempCount % 4) * 130,
                    y = parentPosY - 20 - math.floor(tempCount / 4) * 40,
                    dimensions = cc.size(150, 40),
                })
                tempCount = tempCount + 1
                tempLabel:setAnchorPoint(cc.p(0, 0.5))
                table.insert(labelNodes, tempLabel)
            end
        end

        local item = self:createInfoItem(itemHeight)
        table.insert(itemTable, item)

        item:addChild(tempLabel)

        for _, l in ipairs(labelNodes) do
            item:addChild(l)
        end
    end

    -----------------------------------------------------------
    -- 简介
    local introduceItem = self:createIntroduceItem(model.intro, true)
    table.insert(itemTable, introduceItem)

    return itemTable
end


-- 创建cardnode
local function createItem(self, data)
    local stackCount = tonumber(data._stackCount or data.Num) or 1
    local showAttr = stackCount > 1
        and {CardShowAttr.eBorder, CardShowAttr.eNum}
        or {CardShowAttr.eBorder, CardShowAttr.eLevel}

    if data.EquipModelId then
        local isNew = data._hasNew or NetworkResData:equipInNewEquipIdList(data.Id)
        return "setEquipment", showAttr, isNew
    else
        local isNew = data._hasNew or NetworkResData:treasureInNewEquipIdList(data.Id)
        return "setTreasure", showAttr, isNew
    end
end


-- 获取操作按钮
local function getOptButtons(self, data, OptionBtnTag)
    local enableBtns = {}

    if data.EquipModelId then
        -- 装备
        local equipModel = EquipModel.items[data.EquipModelId]
        local maxQItem = QualityModel and QualityModel.items and QualityModel.items[#QualityModel.items]
        local maxColorLv = (maxQItem and maxQItem.colorLV) or 7
        if equipModel and (equipModel.colorLV or 0) < maxColorLv then    --排除最高颜色的装备
            table.insert(enableBtns, OptionBtnTag.eFuse)
        end

        if equipModel and ((equipModel.HPUP and equipModel.HPUP > 0)
                or (equipModel.APUP and equipModel.APUP > 0)
                or (equipModel.DEFUP and equipModel.DEFUP > 0)) then
            -- 可以强化
            table.insert(enableBtns, OptionBtnTag.eLvUp)
        end

        -- 是否可以进阶
        local isEnabled, openLevel = EquipmentCommon.canEquipExtra(data)

        if isEnabled == true or openLevel > 0 then
            -- 判断主角装备是否升品
            local stepMap = EquipStepRelation and EquipStepRelation.items and EquipStepRelation.items[data.EquipModelId]
            local stepRow = stepMap and stepMap[data.Step or 0]
            local gold_cost = (stepRow and stepRow.stepUpUseNum) or 0

            if gold_cost ~= 0 then
                -- 装备进阶
                table.insert(enableBtns, OptionBtnTag.eExtra)
            end
        end
    else
        -- 宝物
        local model = TreasureModel and TreasureModel.items and TreasureModel.items[data.TreasureModelId]

        if model and (model.maxLV or 0) > 0 then
            -- 可以强化
            table.insert(enableBtns, OptionBtnTag.eLvUp)
        end

        if model and (model.maxStep or 0) > 0 then
            -- 可以精炼
            table.insert(enableBtns, OptionBtnTag.eStepUp)
        end
    end

    return enableBtns
end


return {
    name           = BagModel.items[BagType.eEquip].name,
    bagType        = BagType.eEquip,
    createInfoFunc = function(self, data)
        if data.EquipModelId then
            return createEquipmentInfoNodes(self, data)
        else
            return createTreasureInfoNodes(self, data)
        end
    end,
    createItemFunc = createItem,
    getOptBtnFunc  = getOptButtons,
}
