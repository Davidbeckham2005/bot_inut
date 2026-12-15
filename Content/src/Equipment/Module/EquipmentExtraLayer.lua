--[[
-- 文件名：EquipmentExtraLayer.lua
-- 描述：装备模块-装备进阶
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.EquipModel")
local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")


local EquipmentExtraLayer = class("EquipmentExtraLayer", function()
    return Ctrl.newNode()
end)


--[[
-- @param params= {
-- parent,
-- data,
-- extrahandler,
-- }
--]]
function EquipmentExtraLayer:ctor(params)
    self.params = params
    self.parent = params.parent
    self.data = params.data
    self.bonus = params.property
    self.extrahandler = params.extrahandler
    self.slotId = params.slotId
    self.callFunc = params.callFunc

    self.model = {
        nextlist = nil,
    }
    self:initUI(self.data)
end


function EquipmentExtraLayer:initUI(equipObj)
    self:removeAllChildren()
    self:createTitleNode(equipObj)
    if EquipModel.items[equipObj.EquipModelId].colorLV <=3 then
        local tempLable = ui.newLabel({
            text = TR("紫色和紫色品质以上装备才能进阶!"),
            size = 24,
            needShadow = true,
            font = _FONT_PANGWA,
        })
        self:addChild(tempLable)
        tempLable:setPosition(cc.p(870,300))
        return
    end
    self:createInfoNode(equipObj)
    self:createActionNode(equipObj)
end


function EquipmentExtraLayer:createTitleNode(equipObj)

    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setEquipment(equipObj, {CardShowAttr.eBorder})
    equipNode:setPosition(720, 470)
    self:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(equipObj.quality)
--    starLvNode:setPosition(120, 30)
--    starLvNode:setAnchorPoint(cc.p(0, 0.5))
--    container:addChild(starLvNode)

    -- 名字
    local oldName = equipObj.name
--    if equipObj.equipGroupID > 0 then
--        equipObj.name = TR("[套装]") ..equipObj.name
--    end
    local nameLabel = Ctrl.newNameLabel(equipObj)
    nameLabel:setPosition(800, 490)
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    self:addChild(nameLabel)
    equipObj.name = oldName

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[equipObj.typeID],
        size= 30,
        font= _FONT_PANGWA,
        needOutLine= true,
    })
    typeLabel:setPosition(cc.p(860,530))
    typeLabel:setColor(ColorList.ccGold)
    self:addChild(typeLabel)

    --横线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(380, 7)
    lineSprite:setPosition(860, 420)
    self:addChild(lineSprite)
end

function EquipmentExtraLayer:convertData(tempObj)

    local currentList = {}
    local nextList = {}
    local tempString
    local tempInfor = {
        AP = 0,
        HP = 0,
        DEF = 0
    }
    -- 是否达到最大阶级
    local isMaxStep = tempObj.Step >= table.maxn(tempObj:getStepRelation())
    if not isMaxStep then
        local currentStep = EquipStepRelation.items[tempObj.EquipModelId][tempObj.Step]
        local nextStep = EquipStepRelation.items[tempObj.EquipModelId][tempObj.Step + 1]
        tempInfor.AP = nextStep.AP - currentStep.AP
        tempInfor.HP = nextStep.HP - currentStep.HP
        tempInfor.DEF = nextStep.DEF - currentStep.DEF
    end
    --AP
    tempString = TR("攻击: ")..tostring(tempObj.AP + tempObj.APUP * tempObj.Lv)
    table.insert(currentList,tempString)
    if not isMaxStep then
        tempString = tostring(tempObj.AP + tempObj.APUP * tempObj.Lv + tempInfor.AP)
    else
        tempString = "?"
    end
    table.insert(nextList,tempString)

    --HP
    tempString = TR("生命: ")..tostring(tempObj.HP+ tempObj.HPUP * tempObj.Lv)
    table.insert(currentList,tempString)

    if not isMaxStep then
        tempString = tostring(tempObj.HP + tempObj.HPUP * tempObj.Lv + tempInfor.HP)
    else
        tempString = "?"
    end
    table.insert(nextList,tempString)
    --DEF
    tempString = TR("防御: ")..tostring(tempObj.DEF+ tempObj.DEFUP * tempObj.Lv)
    table.insert(currentList,tempString)

    if not isMaxStep then
        tempString = tostring(tempObj.DEF + tempObj.DEFUP * tempObj.Lv + tempInfor.DEF)
    else
        tempString = "?"
    end
    table.insert(nextList,tempString)

    return currentList,nextList
end


function EquipmentExtraLayer:createInfoNode(equipObj)

    --“进阶属性”
    local tempLable = ui.newLabel({
        text = TR("进阶属性"),
        size = 25,
        needShadow = true,
        font = _FONT_PANGWA,
    })
    self:addChild(tempLable)
    tempLable:setPosition(cc.p(860,400))

    --"本次可激活进阶大师"
    local tempLable = ui.newLabel({
        text = TR("本次可激活进阶大师"),
        size = 23,
        needShadow = true,
    })
    self:addChild(tempLable)
    tempLable:setColor(ColorList.ccGreen)
    tempLable:setPosition(cc.p(860,370))


    --创建3横条，箭头
    for i = 1, 3 do
        local line = cc.Sprite:create("rw_12.png")
        line:setScaleX(0.45)
        self:addChild(line)
        line:setPosition(cc.p(780, 340 - (i - 1)* 45))

        local line2 = cc.Sprite:create("rw_12.png")
        line2:setScaleX(0.32)
        self:addChild(line2)
        line2:setPosition(cc.p(990, 340 - (i - 1)* 45))

        for j = 1,2 do
            local jiantou = cc.Sprite:create("c_29.png")
            jiantou:setPosition(cc.p(890 + (j-1) * 18, 340 - (i - 1)* 45))
            jiantou:setScale(0.6)
            self:addChild(jiantou)
        end
    end

    --创建属性
    local currentList,nextList = self:convertData(equipObj)
    --当前属性
    for i,v in pairs(currentList) do
        local tempLable = ui.newLabel({
            text = v,
            size = 24,
            needShadow = true,
            font = _FONT_PANGWA,
        })
        self:addChild(tempLable)
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setColor(ColorList.ccGold)
        tempLable:setPosition(cc.p(700,340 - (i - 1)* 45))
    end

    --进阶后的属性
    for i,v in pairs(nextList) do
        local tempLable = ui.newLabel({
            text = v,
            size = 24,
            needShadow = true,
            font = _FONT_PANGWA,
        })
        self:addChild(tempLable)
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setColor(ColorList.ccGreen)
        tempLable:setPosition(cc.p(950,340 - (i - 1)* 45))
    end

--    dump(equipObj,"dsfsfsf")
    local enhanceAttrs, nextlist = Equipment.formatExtraAttrs(equipObj)
    self.model.nextlist = nextlist -- 保存用于进阶后提示
--
--    -- 是否达到最大阶级
--    local isMaxStep = equipObj.Step >= table.maxn(equipObj:getStepRelation())
--
--    local currlist, nextlist = {}, {}
--    for i, v in ipairs(enhanceAttrs) do
--        table.insert(currlist, Equipment.newAttr(v[1], v[2], false))
--        if not isMaxStep then
--            table.insert(nextlist, Equipment.newAttr(v[1], v[2] + v[3], true))
--        end
--    end
--
--    local currNode = Ctrl.linearLayout({nodes= currlist, direction= "vertical", align= display.LEFT_CENTER})
--    local nextNode
--    if isMaxStep then
--        nextNode = ui.newLabel({text= TR("已达最大阶级"), color= ColorList.ccBlack, size= 22})
--    else
--        nextNode = Ctrl.linearLayout({nodes= nextlist, direction= "vertical", align= display.LEFT_CENTER})
--    end
--
--    dump(enhanceAttrs)
--    dump(nextlist)
--    self:addChild(currNode)
--    currNode:setPosition(cc.p(800,500))
--    self:addChild(nextNode)

    -- 箭头
--    local arrowSprite = ui.newSprite("c_32.png")
--
--    local currSize = currNode:getContentSize()
--    local arrowSize = arrowSprite:getContentSize()
--    local nextSize = nextNode:getContentSize()
--
--    local nodeSize = cc.size(self.size.width, math.max(currSize.height, arrowSize.height, nextSize.height))
--    local container = Ctrl.newNode()
--
--    -- 边框
--    local frameSize = cc.size(nodeSize.width, 7)
--    local frameSprite = ui.newScale9Sprite("c_19.png")
--    frameSprite:setContentSize(frameSize)
--
--    -- 标题
--    local titleLabel = ui.newLabel({
--        text= TR("进阶属性"),
--        font= fontName,
--        color= cc.c3b(255, 255, 75),
--        font= _FONT_PANGWA,
--        needOutLine= true,
--        size= fontSize,
--    })
--    local titleSize = titleLabel:getContentSize()
--
--    nodeSize.height = nodeSize.height + 10 + frameSize.height + titleSize.height
--    container:setContentSize(nodeSize)
--
--    local offsetY = nodeSize.height
--    frameSprite:align(display.CENTER_TOP, nodeSize.width/2-14, offsetY)
--    container:addChild(frameSprite)
--
--    offsetY = offsetY - 4 - frameSize.height
--    titleLabel:align(display.TOP_CENTER, 260, offsetY)
--    container:addChild(titleLabel)
--
--
--    offsetY = offsetY - titleSize.height
--    currNode:align(display.LEFT_CENTER, 40, offsetY/2)
--    container:addChild(currNode)
--
--    arrowSprite:setPosition(nodeSize.width/2-20, offsetY/2)
--    container:addChild(arrowSprite)
--
--    nextNode:align(display.LEFT_CENTER, 300, offsetY/2)
--    container:addChild(nextNode)

end


function EquipmentExtraLayer:createActionNode(equipObj)
    local leadinfo, message, btn_text, btn_color, gold_cost

    self.needEquipColor = equipObj.colorLV
    gold_cost = Equipment.getExtraCost(equipObj)
    btn_text = TR("进阶")
    btn_color = cc.c3b(255, 255, 255)
    message = TR("*进阶需要1个同品质同部位的装备")

    local stepReleation = equipObj:getStepRelation()
    if self.data.Step >= table.maxn(stepReleation) then
        local descLabel = ui.newLabel({
            text        = TR("已达最高等级"),
            size        = 22,
            font        = _FONT_PANGWA,
            color       = ColorList.ccGreen,
            needOutLine = true,
        })
        descLabel:setPosition(cc.p(410,180))
        self:addChild(descLabel)

        -- 主角装备+10 可以到神兵地穴兑换
        if self.data.ifLead == 1 then
            local tempLab = ui.newLabel({
                text        = TR("主角羁绊装备进阶到10之后,可以到神兵地穴里面去进行兑换~"),
                size        = 20,
                font        = _FONT_PANGWA,
                needOutLine = true,
                dimensions  = cc.size(365,0),
            })
            tempLab:setPosition(cc.p(870,160))
            self:addChild(tempLab)

            local goBtn = ui.newButton({
                normalImage = "c_76.png",
                text        = TR("前往查看"),
                clickAction = function ( ... )
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeBloodyDemonDomain)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage})
                        return
                    end
                    game.replaceScene(require("NewXZYY.XzyyMainScene").new());
                end
            })
            goBtn:setPosition(cc.p(870,80))
            self:addChild(goBtn)
        end
    else
        local reminderLabel = Ctrl.newLiteral({
            text = message, size = 22, color= ColorList.ccWhite, needOutLine= true,
        })
        reminderLabel:setPosition(cc.p(860,110))
        self:addChild(reminderLabel)

        -- 消耗
        local consumeLabel = ui.newLabel({
            text = TR("消耗"), size = 22, color= ColorList.ccWhite, needOutLine= true,
        })
        consumeLabel:setPosition(cc.p(730,210))
        self:addChild(consumeLabel)

        local consumeNode = Ctrl.newCountNode({
            type= ResourcetypeSub.eGold,
            value= gold_cost,
            size= 22,
            color= ColorList.ccWhite,
            outline = true,
        })
        consumeNode:setPosition(cc.p(820,150))
        self:addChild(consumeNode)

        -- 道具
        local propNode = Equipment.newPickCard({
            choice = "extra",
            object= self,
            returnCallback = function(object)
                if self.propNode then
                    self.propNode:setModel(object)
                end
            end,
        })
        propNode:setPosition(cc.p(950,180))
        self:addChild(propNode)
        self.propNode = propNode


        local pickBtn = ui.newButton({
            normalImage = "c_7.png",
            text = TR("自动放入"),
            clickAction= function()
                self:oneKeyPick()
            end,
        })
        pickBtn:setScale(0.82)
        pickBtn:setPosition(735, 60)
        self:addChild(pickBtn)

        local materials = self:getMaterialList()
        if self.parent._recommendStepId and #materials > 0 then
            -- 小红点
            local bubble = Ctrl.newBubble()
            bubble:setValue(0)
            bubble:setPosition(150, 50)
            pickBtn:addChild(bubble)
        end

        local function clickHandler(sender, event)
            local totalCost = gold_cost
            if Ctrl.isItemEnough({type= ResourcetypeSub.eGold, value= totalCost}) then
                local model = self.propNode.model
                if model then
                    if model.Step > 0 then
                        Ctrl.showMessageBox({
                            title = TR("提示"),
                            text = TR("    该材料装备已进阶，需要重生才能使用。是否去重生？"),
                            callback = function()
                                Equipment.jumpToDisassemble()
                            end,
                        })
                    else
                        local dataset = equipObj:getStepRelation()
                        local step = equipObj.Step
                        local nextinfo = dataset[step]
                        if not dataset then
                            ui.showFlashView(TR("装备不能进阶"))
                        elseif equipObj.Lv < nextinfo.needLV then
                            ui.showFlashView(string.format(TR("装备强化到%s才能进阶"), nextinfo.needLV))
                        else
                            self:requestExtra(equipObj.Id, model)
                        end
                    end
                elseif self.ifLead and model then
                    self:requestExtra(equipObj.Id, model)
                else
                    ui.showFlashView(TR("材料不足"))
                end
            end
        end

        local stepBtn = ui.newButton({
            normalImage = "c_7.png",
            text = btn_text,
            clickAction = clickHandler,
        })
        stepBtn:getProtectedChildByTag(1):getSprite():setColor(btn_color)
        stepBtn:setScale(0.82)
        stepBtn:setPosition(875, 60)
        self:addChild(stepBtn)

        -- Cường hóa (nâng bậc) tối đa
        local stepMaxBtn = ui.newButton({
            normalImage = "c_7.png",
            text = "C.Hóa Tối Đa",
            fontSize = 22,
            clickAction = function()
                local dataset = equipObj:getStepRelation()
                local step = equipObj.Step
                local nextinfo = dataset and dataset[step]
                if not dataset or not nextinfo then
                    ui.showFlashView(TR("装备不能进阶"))
                    return
                end
                if equipObj.Lv < nextinfo.needLV then
                    ui.showFlashView(string.format(TR("装备强化到%s才能进阶"), nextinfo.needLV))
                    return
                end
                if not Ctrl.isItemEnough({type = ResourcetypeSub.eGold, value = gold_cost}) then
                    return
                end
                self:requestExtraMax(equipObj.Id)
            end,
        })
        stepMaxBtn:setScale(0.82)
        stepMaxBtn:setPosition(1015, 60)
        self:addChild(stepMaxBtn)
    end
end

function EquipmentExtraLayer:showPreviewBox()
    local equipObj = self.data
    local dataset = equipObj:getStepRelation()

    local activeColor = cc.c3b(85, 0, 5)
    local disableColor = cc.c3b(80, 80, 80)

    local frame = Ctrl.newFrame({
        name= "EquipmentPreviewLayer",
        background= "c_64.png",
    })

    local container = frame:getInnerContainer()
    local nodeSize = container:getContentSize()

    local titleLabel = ui.newLabel({
        text= TR("进阶预览"),
        font= _FONT_PANGWA,
        needOutLine= true,
        --outlineColor= ColorList.ccOutline,
        size= 24,
    })
    titleLabel:setPosition(nodeSize.width/2, nodeSize.height-24)
    container:addChild(titleLabel)


    local equipSprite = ui.newScale9Sprite("yl_22.png")
    equipSprite:setContentSize(cc.size(467, 100))
    equipSprite:setPosition(nodeSize.width/2, nodeSize.height-120)
    container:addChild(equipSprite)


    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setEquipment(equipObj)
    equipNode:setPosition(70, 50)
    equipSprite:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(equipObj.quality)
--    starLvNode:setPosition(230, 30)
--    equipSprite:addChild(starLvNode)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(equipObj)
    nameLabel:setPosition(250, 70)
    equipSprite:addChild(nameLabel)

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[equipObj.typeID], size= 22, color= ColorList.ccBlack,
    })
    typeLabel:align(display.LEFT_CENTER, 370, 70)
    equipSprite:addChild(typeLabel)


    local nodes = {}
    for step, info in ipairs(dataset) do
        local isActive = equipObj.Step >= step
        local fontColor = isActive and activeColor or disableColor

        local stepSize = cc.size(465, 80)
        local stepNode = Ctrl.newNode()
        stepNode:setContentSize(stepSize)

        local panSprite = ui.newSprite("dz_22.png")
        panSprite:align(display.LEFT_CENTER, 20, stepSize.height/2)
        stepNode:addChild(panSprite)

        local titleLabel = ui.newLabel({
            text= TR("进阶"),
            color= isActive and cc.c3b(250, 230, 70) or cc.c3b(180, 180, 180),
            font= _FONT_PANGWA,
            needOutLine= true,
            size= 28,
        })
        titleLabel:setPosition(40, 60)
        panSprite:addChild(titleLabel)

        local stepLabel = ui.newLabel({
            text= string.format("+%d", step),
            color= isActive and cc.c3b(250, 230, 70) or cc.c3b(180, 180, 180),
            font= _FONT_PANGWA,
            needOutLine= true,
            size= 28,
        })
        stepLabel:setPosition(40, 20)
        panSprite:addChild(stepLabel)

        --
        local lineSize = cc.size(stepSize.width, 4)
        local lineSprite = ui.newScale9Sprite("c_40.png")
        lineSprite:setContentSize(lineSize)
        lineSprite:setPosition(stepSize.width/2, -4)
        stepNode:addChild(lineSprite)


        local labellist = {}
        local attrlist = Equipment.formatExtraAttrs(equipObj, step)

        for _, v in ipairs(attrlist) do
            local item = Ctrl.newLiteral({
                text= string.format("%s：%s%s", v[1], isActive and "{FF0000}" or "", v[2]),
                font= _FONT_DEFAULT,
                size= 22,
                color= ColorList.ccBlack,
            })
            table.insert(labellist, item)
        end

        local labelNode = Ctrl.tableLayout({
            nodes= labellist, col= 2, row= 0, align= display.LEFT_CENTER,
            padding= {top= 10, right= 30, bottom= 0, left= 0},
        })
        labelNode:align(display.LEFT_CENTER, 150, stepSize.height/2)
        stepNode:addChild(labelNode)

        table.insert(nodes, stepNode)
    end


    local viewSize = cc.size(465, 390)
    local scrollview = ui.newScrollView({
        direction= "vertical",
        viewSize= viewSize,
    })
    scrollview:align(display.LEFT_BOTTOM, 7, 7)
    container:addChild(scrollview)


    local innerNode = Ctrl.linearLayout({
        parent= Ctrl.newWidget(), nodes= nodes,
        direction= "vertical", margin= 20, align= display.LEFT_CENTER,
    })
    local innerSize = innerNode:getContentSize()
    scrollview:addChild(innerNode)
    scrollview:setInnerContainerSize(cc.size(viewSize.width, innerSize.height))


    frame:addSelf()
end


function EquipmentExtraLayer:oneKeyPick()
    local dataset = self:getMaterialList()
    if #dataset > 0 then
        table.sort(dataset, function(a, b)
            local order = true
            if a.Step == b.Step then
                order = a.Lv < b.Lv
            else
                order = a.Step < b.Step
            end
            return order
        end)
        self.propNode:setModel(dataset[1])
    end
end


function EquipmentExtraLayer:getMaterialList()
    local needEquipColor = self.needEquipColor
    local extraObject = self.data
    local slotlist = self.parent._slotlist
    local dataset = {}

    local function filterhandler(x)
        return
        x.typeID == extraObject.typeID and
        x.colorLV == needEquipColor and
        x.Id ~= extraObject.Id
    end

    -- 包裹
    for i, v in ipairs(slotlist.baglist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    return dataset
end


function EquipmentExtraLayer:reloadData(data)
    self.ifLead = nil
    self.needEquipColor = nil
    self.equipIdFinally = nil

    self:removeAllChildren()
    self.data = data
    self:initUI(self.data)
end


function EquipmentExtraLayer:requestExtra(entityId, material)
    self.parent:requestEquipExtra(self.ifLead, entityId, {material},self.slotId)
end

function EquipmentExtraLayer:requestExtraMax(entityId)
    self.parent:requestEquipExtraMax(entityId, self.slotId)
end


function EquipmentExtraLayer:handleRequest(data,callfunc)
  self.mLockLayer = require("Common.ModalColorLayer").new({
    bgImage = "",
    color4B = cc.c4b(0, 0, 0, 0),
    closeBtnImage = ""
    })
  display.getRunningScene():addChild(self.mLockLayer)

  if self.callFunc then
      self.callFunc()
  end

    playEffect("sound_zb_jinjie.mp3")
    ui.newEffect({
        parent = self,
        effectName = "effect_ui_jinglianjinjie",
        animation= "texiao",
        position = cc.p(950, 180),
        endRelease = true,
        endListener = function()
            ui.newEffect({
                parent = self,
                effectName = "effect_ui_jinglianjinjie",
                animation= "jinjie",
                position = cc.p(850, 280),
                endRelease = true,
                endListener = function()
                    if self.mLockLayer then
                        self.mLockLayer:removeFromParent()
                        self.mLockLayer = nil
                    end
                    self:reloadData(data)
                    if callfunc then
                        callfunc()
                    end
                end,
            })

            Equipment.showEnhanceView(self.data, self.model.nextlist, function()
                --self.model.nextlist = nil
            end)
        end,
    })
end


return EquipmentExtraLayer
