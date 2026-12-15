--[[
-- 文件名：EquipmentPropertyLayer.lua
-- 描述：装备模块-装备属性
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.EquipModel")
local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")
local FightattrKey = Equipment.FightattrKey


local EquipmentPropertyLayer = class("EquipmentPropertyLayer", function()
    return Ctrl.newNode()
end)


--[[
-- @param params= {
-- parent,
-- data,
-- popup,
-- }
--]]
function EquipmentPropertyLayer:ctor(params)
    self.parent = params.parent
    self.popup = params.popup
    self.dataset = params.dataset

    local nodeSize, viewSize
    if self.popup then
        nodeSize = cc.size(460, 520)
        viewSize = cc.size(nodeSize.width, nodeSize.height)
    else
        nodeSize = cc.size(615, 500)
        viewSize = cc.size(nodeSize.width - 20, nodeSize.height - 40)
    end

    self.nodeSize = nodeSize
    self.viewSize = viewSize
    self.margin = 10

    self:setContentSize(nodeSize)
    self:setAnchorPoint(display.ANCHOR_POINTS[display.CENTER])

    self:initUI(params.data)
end


function EquipmentPropertyLayer:initUI(equipObj)
    local parent = self
    local parentSize = parent:getContentSize()

    local nodes = {}

    local titleNode = self:createTitleNode(equipObj)
    table.insert(nodes, titleNode)

    local baseNode = self:createBaseProperty(equipObj)
    table.insert(nodes, baseNode)

    if equipObj.ifLead == 1 then
        local heroNode = self:createHeroBuff(equipObj)
        table.insert(nodes, heroNode)
    end

    local groupNode = self:createGroupProperty(equipObj)
    if groupNode then table.insert(nodes, groupNode) end

    local descNode = self:createDescView(equipObj)
    table.insert(nodes, descNode)


    local container = Ctrl.linearLayout({
        nodes= nodes, direction= "vertical", margin= 5, align= display.LEFT_CENTER,
        --debug= true,
    })
    local nodeSize = container:getContentSize()

    -- 采用滑动形式
    local viewSize = self.viewSize
    local scrollView = cc.ScrollView:create(viewSize, container)
    scrollView:setDirection(1)
    scrollView:setPosition(0, 0)
    parent:addChild(scrollView)

    -- container
    local x, y = viewSize.width/2+10, viewSize.height-nodeSize.height
    container:setAnchorPoint(display.ANCHOR_POINTS[display.BOTTOM_CENTER])
    container:setPosition(x, y)
end


function EquipmentPropertyLayer:createTitleNode(equipObj)
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.viewSize.width, 120)
    container:setContentSize(nodeSize)

    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setEquipment(equipObj, {CardShowAttr.eBorder})
    equipNode:setPosition(50, 50)
    container:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(equipObj.quality)
--    starLvNode:setPosition(120, 30)
--    starLvNode:setAnchorPoint(cc.p(0, 0.5))
--    container:addChild(starLvNode)

    -- 名字
    local oldName = equipObj.name
    if equipObj.equipGroupID > 0 then
        equipObj.name = TR("[套装]") ..equipObj.name
    end
    local nameLabel = Ctrl.newNameLabel(equipObj)
    nameLabel:setPosition(120, 70)
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    container:addChild(nameLabel)
    equipObj.name = oldName

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[equipObj.typeID], size= 22, color= ColorList.ccBlack,
    })
    typeLabel:align(display.LEFT_CENTER, 400, 70)
    container:addChild(typeLabel)

    return container
end


function EquipmentPropertyLayer:createBaseProperty(equipObj)
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.viewSize.width, 0)


    -- 边框
    local frameSize = cc.size(nodeSize.width, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + margin


    -- 基本属性
    local titleLabel = ui.newLabel({
        text = TR("基本属性："),
        color = ColorList.ccBlack, size= 22,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + margin


    -- 装备属性
    local textlist = {}
    table.insert(textlist, string.format(TR("等级：{61250A}%d/%d"), equipObj.Lv, equipObj.maxLV))
    --table.insert(textlist, string.format(TR("资质：{61250A}%d"), equipObj.quality))

    if equipObj.EquipModelId then
        table.insert(textlist, string.format(TR("品级：{61250A}%d"), ConfigFunc:getEquipItemLv(equipObj.EquipModelId, equipObj.Step)))
    end

    local attrlist, typelist = Equipment.formatEquipAttrs(equipObj)

    for i, v in ipairs(attrlist) do
        if typelist[i] == false then
            table.insert(textlist, string.format("%s：{61250A}%s", v[1], v[2]))
        end
    end
    if #textlist % 2 > 0 then table.insert(textlist, "") end

    for i, v in ipairs(attrlist) do
        if typelist[i] == true then
            table.insert(textlist, string.format("{61250A}%s：{61250A}%s", v[1], v[2]))
        end
    end


    local labellist = {}
    for i, v in ipairs(textlist) do
        local item = Ctrl.newLiteral({
            text= v, size= 22, color= ColorList.ccBlack
        })
        table.insert(labellist, item)
    end

    local baseNode = Ctrl.tableLayout({
        nodes= labellist, size= cc.size(400, 0),
        padding= {left= 0, top=0, right= 0, bottom= 10},
        row= 0, col= 2, align= display.LEFT_CENTER,
        --debug= true,
    })
    local baseSize = baseNode:getContentSize()
    nodeSize.height = nodeSize.height + baseSize.height + margin


    container:setContentSize(nodeSize)


    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - margin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - baseSize.height - margin
    baseNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(baseNode)

    return container
end


function EquipmentPropertyLayer:createHeroBuff(equipObj)
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.viewSize.width, 0)

    -- 边框
    local frameSize = cc.size(nodeSize.width, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + margin

    --套装属性
    local titleLabel = ui.newLabel({
        text = TR("与主角搭配："), color = ColorList.ccBlack, size= 22,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + margin


    local attrlist = {"HPRHero", "APRHero", "DEFRHero"}
    local labellist = {}
    for _, k in ipairs(attrlist) do
        local name, value = nil, equipObj[k]
        if value and value > 0 then
            name, value = Equipment.formatFightAttr(k, value, true)
            local item = Ctrl.newLiteral({
                text= string.format("%s{61250A}%s", name, value),
                size= 22,
                color= ColorList.ccBlack,
            })
            table.insert(labellist, item)
        end
    end

    local attrNode = Ctrl.linearLayout({nodes= labellist, direction= "horizontal", margin= 30})
    local attrSize = attrNode:getContentSize()
    nodeSize.height = nodeSize.height + attrSize.height + margin


    container:setContentSize(nodeSize)


    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - margin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - attrSize.height - margin
    attrNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(attrNode)

    return container
end


function EquipmentPropertyLayer:createGroupProperty(equipObj)
    local equipList = ConfigFunc:getGroupModelIds(equipObj and equipObj.ID or 0)
    if not equipList then
        return
    end
    --
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.viewSize.width, 0)
    -- 分割线
    local frameSize = cc.size(nodeSize.width, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + margin

    --套装属性标题
    local titleLabel = ui.newLabel({
        text = TR("套装属性："), color = ColorList.ccBlack, size= 22,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + margin

    -- 套装成员头像
    local itemlist = {}
    for _, v in ipairs(equipList) do
        local equipNode = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = not self.popup,
            onClickCallback= function()
                local layer = require("Equipment.EquipmentInfoLayer").new({
                    type= Resourcetype.eEquipment, modelId = v,
                })
                display.getRunningScene():addChild(layer)
            end,
        })

        equipNode:setEquipment(
        {EquipModelId = v},
        {CardShowAttr.eBorder, CardShowAttr.eName}
        )

        local opacity = 80
        if equipObj.EquipModelId == v then
            opacity = 255
        end
        equipNode:setOpacity(opacity)
        table.insert(itemlist, equipNode)
    end
    local equipNode = Ctrl.linearLayout({
        nodes= itemlist, direction= "horizontal", margin= self.popup and 20 or 35,
    })
    local equipSize = equipNode:getContentSize()
    nodeSize.height = nodeSize.height + equipSize.height + 35

    -- 套装属性
    local textList = ConfigFunc:getEquipGroupIntro(equipObj.equipGroupID or 0, "; ")
    local itemlist = {}
    for _, item in ipairs(textList) do
        if #item.introList > 3 then
            table.insert(item.introList, 4, "\n                ")
        end

        local tempStr = string.format(TR("装备%d件  %s"), item.needNum, table.concat(item.introList, ""))
        local tempLabel = ui.newLabel({
            text= tempStr,
            color= ColorList.ccBlack,
            size= 20,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tempLabel:setMaxLineWidth(nodeSize.width - 50)
        table.insert(itemlist, tempLabel)
    end

    local attrNode = Ctrl.linearLayout({
        nodes= itemlist, direction= "vertical", margin= 5,
    })
    local attrSize = attrNode:getContentSize()
    nodeSize.height = nodeSize.height + attrSize.height

    container:setContentSize(nodeSize)

    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - margin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - equipSize.height - margin
    equipNode:align(display.LEFT_BOTTOM, 20, offset)
    container:addChild(equipNode)

    offset = offset - attrSize.height - 35
    attrNode:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(attrNode)

    return container
end


function EquipmentPropertyLayer:createDescView(equipObj)
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.viewSize.width, 42)

    -- 边框
    local frameSize = cc.size(nodeSize.width, 4)
    local frameSprite = ui.newScale9Sprite("c_40.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + margin


    -- 标题
    local titleLabel = ui.newLabel({
        text = TR("装备简介："),
        color = ColorList.ccBlack,
        size= 22,
    })
    local titleSize = titleLabel:getContentSize()
    nodeSize.height = nodeSize.height + titleSize.height + margin


    -- 内容
    local descLabel = ui.newLabel({
        text= equipObj.intro,
        size= 20, color= ColorList.ccBlack,
        textValign= ui.TEXT_VALIGN_TOP,
        dimensions= cc.size(400, 0),
    })
    local descSize = descLabel:getContentSize()
    nodeSize.height = nodeSize.height + descSize.height + margin


    container:setContentSize(nodeSize)


    local offset = nodeSize.height - frameSize.height
    frameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, offset)
    container:addChild(frameSprite)

    offset = offset - titleSize.height - margin
    titleLabel:align(display.LEFT_BOTTOM, 10, offset)
    container:addChild(titleLabel)

    offset = offset - descSize.height - margin
    descLabel:align(display.LEFT_BOTTOM, 50, offset)
    container:addChild(descLabel)

    return container
end




return EquipmentPropertyLayer
