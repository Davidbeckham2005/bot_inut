--[[
-- 文件名：ChoiceEquipmentLayer.lua
-- 描述：选择装备模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")


local ChoiceEquipmentLayer = class("ChoiceEquipmentLayer", function(params)
    return Ctrl.newFrame({
        name= "ChoiceEquipmentLayer",
        attrs= {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        title= TR("选择装备")
    })
end)


--[[
-- params参数说明
-- slotId: 学员位置
-- choice: "enhance"/"extra"/"formation"
-- includeTypes: 可供选择的类型列表（ResourcetypeSub定义）
-- excludeList: 需要排除的装备列表
-- selectedList: 已选择的列表
-- object: 装备界面
-- returnCallback: 返回事件回调, 返回选中的装备
--
-- 返回值：
-- 选择装备时的返回值中单个item
--]]
function ChoiceEquipmentLayer:ctor(params)
    if not params then params = NULL end

    self.mParams = params
    -- 可以选择的个数
    self.mChoiceMax = 1
    -- 当前选择的个数
    self.mCurrSelCount = 0
    -- 玩家基本信息
    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    -- 可以在列表中显示的数据
    self.mItemList = nil
    -- 选择回调
    self.mChoiceCallBack = params.returnCallback

    if params.choice == "enhance" then
        -- 宝物强化
        self.mChoiceMax = 5
        self.mTotalExp = 0
        self.mObject = params.object
        self.mTarget = params.object.data
        self.mSelectedList = self.mObject.mEnhanceData.data
        self:initEnhance()

        self:setTitle(TR("选择宝物"))
        --self:loadPlayerAttrs({ResourcetypeSub.eGold, ResourcetypeSub.eDiamond})
    elseif params.choice == "extra" then
        -- 装备进阶
        self.mChoiceMax = 1
        self.mObject = params.object
        self.mTarget = params.object.data
        self.mNeedEquipColor = params.object.needEquipColor
        self:initExtra()

        self:setTitle(TR("选择装备"))
        --self:loadPlayerAttrs({ResourcetypeSub.eGold, ResourcetypeSub.eDiamond})
    elseif params.choice == "formation" then
        self.mChoiceMax = 1
        self:initFormation()

        self:setTitle(TR("选择装备"))
        --self:loadPlayerAttrs({ResourcetypeSub.eGold, ResourcetypeSub.eDiamond})
    end

    -- 初始化UI
    self:initUI()

    -- 执行该页面当前的新手引导
    self:executeGuide()
end


function ChoiceEquipmentLayer:onEnter()
    --self:refreshSlotData()
end


function ChoiceEquipmentLayer:initEnhance()
    local slotlist = Equipment.getSlotList()
    local model = self.mTarget
    local includeTypes= {model.typeID}
    local excludeList = {model.Id}
    local selectedList = self.mSelectedList
    local dataset = {}

    local filterhandler = Equipment.filter({
        typelist= includeTypes,
        excludelist= excludeList,
    })

    -- 强化宝物，只显示包裹里面的

    -- exp
    for _, v in ipairs(slotlist.explist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    -- treasure
    for _, v in ipairs(slotlist.baglist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    for _, selected in ipairs(selectedList) do
        for _, item in ipairs(dataset) do
            if item.Id == selected.Id then
                item.Selected = true
                self.mCurrSelCount = self.mCurrSelCount + 1
                self.mTotalExp = self.mTotalExp + (selected.baseExp + selected.EXP)
                break
            end
        end
    end

    table.sort(dataset, function(_a, _b)
        -- 优先勾选 (strict weak ordering: always check selected first)
        local selA = _a.Selected and true or false
        local selB = _b.Selected and true or false
        if selA ~= selB then
            return selA
        end

        if _a.EquipModelId and _b.EquipModelId then
            -- 装备排序
            if _a.EquipModelId == _b.EquipModelId then
                if (_a.Step or 0) ~= (_b.Step or 0) then
                    return (_a.Step or 0) < (_b.Step or 0)
                elseif (_a.Lv or 0) ~= (_b.Lv or 0) then
                    return (_a.Lv or 0) < (_b.Lv or 0)
                else
                    return tostring(_a.Id or "") < tostring(_b.Id or "")
                end
            elseif (_a.quality or 0) ~= (_b.quality or 0) then
                return (_a.quality or 0) < (_b.quality or 0)
            else
                return _a.EquipModelId < _b.EquipModelId
            end
        elseif _a.TreasureModelId and _b.TreasureModelId then
            -- 宝物排序
            local exp1 = Equipment.isTreasureExp(_a)
            local exp2 = Equipment.isTreasureExp(_b)

            -- 优先经验
            if exp1 ~= exp2 then
                return exp1
            elseif exp1 and exp2 then
                if (_a.quality or 0) ~= (_b.quality or 0) then
                    return (_a.quality or 0) > (_b.quality or 0)
                end
                return tostring(_a.Id or "") < tostring(_b.Id or "")
            else
                if _a.TreasureModelId == _b.TreasureModelId then
                    if (_a.Lv or 0) ~= (_b.Lv or 0) then
                        return (_a.Lv or 0) > (_b.Lv or 0)
                    elseif (_a.Step or 0) ~= (_b.Step or 0) then
                        return (_a.Step or 0) < (_b.Step or 0)
                    else
                        return tostring(_a.Id or "") < tostring(_b.Id or "")
                    end
                elseif (_a.quality or 0) ~= (_b.quality or 0) then
                    return (_a.quality or 0) < (_b.quality or 0)
                else
                    return _a.TreasureModelId < _b.TreasureModelId
                end
            end
        end

        return tostring(_a.Id or "") < tostring(_b.Id or "")
    end)

    self.mItemList = Ctrl.slice(dataset, 6)
end


function ChoiceEquipmentLayer:initExtra()
    local slotlist = Equipment.getSlotList()
    local extraObject = self.mTarget
    local needEquipColor = self.mNeedEquipColor
    local dataset = {}

    local function filterhandler(x)
        return x.typeID == extraObject.typeID and x.colorLV == needEquipColor and x.Id ~= extraObject.Id
    end

    -- 包裹
    for i, v in ipairs(slotlist.baglist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    table.sort(dataset, function(a, b)
        if (a.Step or 0) ~= (b.Step or 0) then
            return (a.Step or 0) < (b.Step or 0)
        elseif (a.Lv or 0) ~= (b.Lv or 0) then
            return (a.Lv or 0) < (b.Lv or 0)
        else
            return tostring(a.Id or "") < tostring(b.Id or "")
        end
    end)

    self.mItemList = Ctrl.slice(dataset, 8)
end


function ChoiceEquipmentLayer:initFormation()
    local slotlist = Equipment.getSlotList()
    local dataset = {}

    local slotId = self.mParams.slotId or -1

    local filterhandler = Equipment.filter({
        typelist= self.mParams.includeTypes,
        excludelist= self.mParams.excludeList,
    })

    -- 装备，包括上阵装备
    -- 已装备
    for i=1, #slotlist-1 do
        local slot = slotlist[i]
        for _, v in ipairs(slot.dataset) do
            if filterhandler(v) then
                v.HeroModelId = slot.modelId
                if i == slotId then
                    table.insert(dataset, 1, v)
                else
                    table.insert(dataset, v)
                end
            end
        end
    end

    -- 包裹
    for i, v in ipairs(slotlist.baglist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    self.mItemList = Ctrl.slice(dataset, 8)
end

function ChoiceEquipmentLayer:initUI()
    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()

    local container, nodeSize
    if self.mParams.choice == "enhance" then
        container = ui.newSprite("c_85.jpg")
        self:loadStateView(parent, parentSize)
    else
        container = ui.newSprite("c_50.jpg")
    end

    nodeSize = container:getContentSize()
    container:align(display.CENTER_TOP, parentSize.width/2, parentSize.height-60)
    parent:addChild(container)

    if #self.mItemList > 0 then
        self:loadPageView(container, nodeSize)
    else
        self:loadEmptyView(container, nodeSize)
    end
end


function ChoiceEquipmentLayer:loadPageView(container, nodeSize)
    -- 单条记录显示区域的大小
    local pageSize = cc.size(nodeSize.width-10, nodeSize.height-26)
    local cellSize = cc.size(pageSize.width/2, pageSize.height)

    -- 创建Layer
    local function cellHandler(parent, index, list)
        --- 列表中选择按钮列表, 新手引导用
        self.mChoiceBtnList = {}

        local nodes = {}
        for i, v in ipairs(list) do
            local item = self:newEquipCell(v)
            table.insert(nodes, item)
        end

        local parentSize = parent:getContentSize()
        local listNode = Ctrl.tableLayout({
            nodes= nodes, col= 2, row= 0, spacing= 5, padding= {top= 0, right= 0, bottom= 0, left= 0},
        })
        listNode:align(display.CENTER_TOP, parentSize.width/2, parentSize.height-5)
        parent:addChild(listNode)
    end

    local pageview = require("Common.PageView").new({
        dataset= self.mItemList,
        pageSize = pageSize,
        cellHandler = cellHandler,
    })
    pageview:align(display.LEFT_TOP, 6, nodeSize.height)
    container:addChild(pageview)
    self.mPageView = pageview
end


function ChoiceEquipmentLayer:loadEmptyView(container, nodeSize)
    local emptySprite = ui.newSprite("c_136.png")
    local emptyLabel = ui.newLabel({
        text= TR("暂无任何信息"),
        font= _FONT_PANGWA,
        size= 28,
        needOutLine= true,
    })
    emptyLabel:setPosition(425, 120)

    emptySprite:addChild(emptyLabel)
    emptySprite:setPosition(nodeSize.width/2, nodeSize.height/2)
    container:addChild(emptySprite)

    if self.mParams.includeTypes then
        local jmpConfig = nil
        local enabled = false
        local itemType = self.mParams.includeTypes[1]
        if itemType == ResourcetypeSub.eBook then
            jmpConfig = { selectType = 1, onCloseCallback = nil }
            enabled = true
        elseif itemType == ResourcetypeSub.eHorse then
            jmpConfig = { selectType = 2, onCloseCallback = nil }
            enabled = true
        end
        if enabled then
            local grapButton = ui.newButton({
                normalImage= "c_7.png",
                text= TR("去寻宝"),
                clickAction= function()
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab)
                    if not isOpen then
                        ui.showFlashView(retInfo.openMessage)
                    else
                        game.replaceScene(require("Grab.GrabTreasureScene").new(jmpConfig), "CCtransitionCrossFade", 0.0)
                    end
                end,
            })
            grapButton:setPosition(nodeSize.width/2, 100)
            container:addChild(grapButton)
        end
    end
end


function ChoiceEquipmentLayer:newEquipCell(infoObj)
    local isTreasure = infoObj.typeID == ResourcetypeSub.eBook or infoObj.typeID == ResourcetypeSub.eHorse

    local nodeSize = cc.size(510, 130)
    local container = Ctrl.newNode()
    container:setContentSize(nodeSize)

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(nodeSize.width, 4)
    lineSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, 0)
    container:addChild(lineSprite)

    -- 装备头像
    local itemCard = require("Common.CardNode").new({
        isBigCard= false,
        isTouchEnabled= true,
        onClickCallback= function()
            if infoObj.TreasureModelId then
                local layer = require("Equipment.EquipmentInfoLayer").new({
                    entityId = infoObj.Id,
                    modelId = infoObj.TreasureModelId,
                })
                cc.Director:getInstance():getRunningScene():addChild(layer)
            elseif infoObj.EquipModelId then
                local layer = require("Equipment.EquipmentInfoLayer").new({
                    entityId = infoObj.Id,
                    modelId = infoObj.EquipModelId,
                })
                cc.Director:getInstance():getRunningScene():addChild(layer)
            end
        end,
    })

    local nodeText1, nodeValue1
    local nodeText2, nodeValue2

    if infoObj.TreasureModelId then
        itemCard:setTreasure(infoObj, {CardShowAttr.eBorder})

        if self.mParams.choice == "enhance" then
            local totalExp = (tonumber(infoObj.baseExp) or 0) + (tonumber(infoObj.EXP) or 0)
            local expVal = totalExp
            if totalExp >= 1e12 then expVal = string.format("%.2fT", totalExp / 1e12)
            elseif totalExp >= 1e9 then expVal = string.format("%.2fB", totalExp / 1e9)
            elseif totalExp >= 1e6 then expVal = string.format("%.2fM", totalExp / 1e6) end
            nodeText1, nodeValue1 = TR("经验:"), expVal
        end

        nodeText2, nodeValue2 = TR("等级:"), string.format("%d/%d", infoObj.Lv, infoObj.maxLV)
    elseif infoObj.EquipModelId then
        itemCard:setEquipment(infoObj, {CardShowAttr.eBorder, CardShowAttr.eLevel})

        if self.mParams.choice == "extra" then
            if infoObj.Step > 0 then
                local markLabel = Equipment.newMarkLabel(TR("需重生"))
                markLabel:setPosition(70, 70)
                itemCard:addChild(markLabel)
            end
        end
        nodeText2, nodeValue2 = TR("品级:"), ConfigFunc:getEquipItemLv(infoObj.EquipModelId, infoObj.Step)
    end

    itemCard:setPosition(60, nodeSize.height / 2 + 5)
    container:addChild(itemCard)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(infoObj)
    nameLabel:align(display.LEFT_TOP, 130, nodeSize.height - 25)
    container:addChild(nameLabel)

    local backSize = Ctrl.getImageSize("dz_4.png")
    -- 等级
    local node2Label = ui.newLabel({
        text        = nodeText2,
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
    })
    node2Label:align(display.LEFT_CENTER, 130, 45)
    container:addChild(node2Label)

    local node2Sprite = ui.newSprite("dz_4.png")
    node2Sprite:align(display.LEFT_CENTER, 190, 45)
    container:addChild(node2Sprite)

    local node2Value = ui.newLabel({
        text        = nodeValue2,
        size        = 20,
        color       = cc.c3b(0xE6, 0xB4, 0x1E),
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    node2Value:align(display.LEFT_CENTER, 20, backSize.height/2)
    node2Sprite:addChild(node2Value)

    if nodeValue1 then
        local node1Label = ui.newLabel({
            text        = nodeText1,
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
        })
        node1Label:align(display.LEFT_CENTER, 130, 65)
        container:addChild(node1Label)

        local node1Sprite = ui.newSprite("dz_4.png")
        node1Sprite:align(display.LEFT_CENTER, 190, 65)
        container:addChild(node1Sprite)

        local node1Value = ui.newLabel({
            text        = nodeValue1,
            size        = 20,
            color       = cc.c3b(0xE6, 0xB4, 0x1E),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        node1Value:align(display.LEFT_CENTER, 20, backSize.height/2)
        node1Sprite:addChild(node1Value)

        -- position
        nameLabel:align(display.LEFT_TOP, 130, nodeSize.height - 15)
        node2Label:align(display.LEFT_CENTER, 130, 30)
        node2Sprite:align(display.LEFT_CENTER, 190, 30)
    end

    if infoObj.HeroModelId then
        local selectedSprite = ui.newSprite("dz_24.png")
        selectedSprite:setPosition(480, 90)
        container:addChild(selectedSprite, 1)

        local tempHeroModel = HeroModel.items[infoObj.HeroModelId]
        local heroLabel = ui.newLabel({
            text        = string.format(TR("装备于%s%s"), GetColorByQuality(tempHeroModel.quality, 2, true) , tempHeroModel.name),
            size        = 20,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        heroLabel:setPosition(420, 20)
        container:addChild(heroLabel)
    end

    local actionButton = self:createActionButton(infoObj, nodeSize)
    container:addChild(actionButton)

    return container
end


function ChoiceEquipmentLayer:createActionButton(infoObj, nodeSize)
    local actionButton

    if self.mParams.choice == "enhance" then
        -- 多选
        local function clickhandler(sender, event)
            local tmpChoiceNum = self._chooseValue
            local tmpTotalExp = self._expValue

            if infoObj.Selected then
                infoObj.Selected = false

                self.mCurrSelCount = self.mCurrSelCount - 1
                self.mTotalExp = self.mTotalExp - (infoObj.baseExp + infoObj.EXP)

                tmpChoiceNum:setString(self.mCurrSelCount)
                tmpTotalExp:setString(self.mTotalExp)
            else
                if self.mChoiceMax == self.mCurrSelCount then
                    sender:setSelectedState(false)
                    ui.showFlashView(string.format(TR("不能超过%d个"), self.mChoiceMax))
                    return
                else
                    infoObj.Selected = true

                    self.mCurrSelCount = self.mCurrSelCount + 1
                    self.mTotalExp = self.mTotalExp + (infoObj.baseExp + infoObj.EXP)

                    tmpChoiceNum:setString(self.mCurrSelCount)
                    tmpTotalExp:setString(self.mTotalExp)
                end
            end
        end

        actionButton = Ctrl.newToggleButton({
            selectedImage = "c_47.png",
            normalImage   = "c_48.png",
            tapHandler    = clickhandler,
        })
        actionButton:setSelectedState(infoObj.Selected)
        actionButton:setPosition(nodeSize.width-60, nodeSize.height/2)
    elseif self.mParams.choice == "extra" then
        local function clickHandler(sender, event)
            if infoObj.Step > 0 then
                Equipment.jumpToDisassemble()
            else
                self.mChoiceCallBack(infoObj)
                self:removeFromParent()
            end
        end

        -- 单选
        actionButton = ui.newButton({
            normalImage = "c_7.png",
            text        = TR("选择"),
            clickAction = clickHandler,
        })

        actionButton:setPosition(nodeSize.width-85, nodeSize.height/2)
    elseif self.mParams.choice == "formation" then
        local function clickHandler(sender, event)
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 1233  -- 箭头指向获得武器后方的穿戴按钮
                    or eventId == 1239 then -- 箭头指向获得头部装备后方的穿戴按钮
                self:nextStep(eventId)
            else
--                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
--                if otherGuideId then
--                    local eventId = GuideMng:getGuideEventID(otherGuideId)
--                    if eventId == 186 then -- 箭头指向刚获得的御驾后方的装备按钮
--                        self:nextStep(eventId, otherGuideId)
--                    end
--                end
            end
            --- 新手引导逻辑结束

            self.mChoiceCallBack(infoObj)
            self:removeFromParent()
        end

        -- 判断是否当前卡槽上的装备
        local isCurrSlotEquip = false
        if self.mParams.slotId then
            local tempSlotInfo = NetworkResData:getFormationInfo().SlotInfos[self.mParams.slotId]
            if tempSlotInfo and tempSlotInfo.HeroModelId == infoObj.HeroModelId then
                isCurrSlotEquip = true
            end
        end

        -- 单选
        actionButton = ui.newButton({
            normalImage = isCurrSlotEquip and "c_77.png" or "c_7.png",
            text = isCurrSlotEquip and TR("卸下") or TR("选择"),
            clickAction = clickHandler,
        })

        actionButton:setPosition(nodeSize.width-85, nodeSize.height/2)
    end

    -- 缓存起来，用于新手引导
    table.insert(self.mChoiceBtnList, actionButton)

    return actionButton
end


--[[
-- @function 多选时显示
--]]
function ChoiceEquipmentLayer:loadStateView(parent, parentSize)
    local nodeSize = cc.size(1076, 80)
    local container = Ctrl.newNode()
    container:setContentSize(nodeSize)
    container:align(display.CENTER_BOTTOM, parentSize.width/2, 2)
    parent:addChild(container)

    -- 已选择装备：
    local chooseLable = ui.newLabel({
        text        = TR("已选择装备:"),
        size        = 22, 
        color       = ColorList.ccBlack, 
        font        = _FONT_PANGWA,
    })
    chooseLable:setPosition(230, nodeSize.height / 2)
    container:addChild(chooseLable)

    local chooseValue = ui.newLabel({
        text        = self.mCurrSelCount,
        size        = 22, 
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    chooseValue:align(display.LEFT_CENTER, 284, nodeSize.height / 2)
    container:addChild(chooseValue)
    self._chooseValue = chooseValue


    -- 获取经验
    local expLabel = ui.newLabel({
        text        = TR("获取经验："),
        size        = 22, 
        color       = ColorList.ccBlack, 
        font        = _FONT_PANGWA,
    })
    expLabel:setPosition(nodeSize.width / 2 + 14, nodeSize.height/2)
    container:addChild(expLabel)

    local expValue = ui.newLabel({
        text        = self.mTotalExp,
        size        = 22, 
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    expValue:align(display.LEFT_CENTER, nodeSize.width / 2 + 72, nodeSize.height/2)
    container:addChild(expValue)
    self._expValue = expValue


    -- 确认按钮
    local confirmButton = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("确 认"),
        clickAction = function()
            if self.mCurrSelCount == 0 then
                print("当前选择为空...")
            end

            if self.mChoiceCallBack then
                local retList = {}

                for _, sublist in ipairs(self.mItemList) do
                    for _, v in ipairs(sublist) do
                        if v.Selected then table.insert(retList, v) end
                    end
                end

                self.mChoiceCallBack(retList, self.mTotalExp)
                self:removeFromParent()
            end
        end,
    })
    confirmButton:setPosition(nodeSize.width - 185, nodeSize.height/2)
    container:addChild(confirmButton)
end


function ChoiceEquipmentLayer:refreshSlotData()
    local params = self.mParams

    if params.choice == "enhance" then
        -- 宝物强化
        self.mChoiceMax = 5
        self.mTotalExp = 0
        self.mObject = params.object
        self:initEnhance()
    elseif params.choice == "extra" then
        -- 装备进阶
        self.mChoiceMax = 1
        self.mObject = params.object
        self:initExtra()
    elseif params.choice == "formation" then
        self.mChoiceMax = 1
        self:initFormation()
    end

    self.mPageView:reloadData(self.mItemList)
end


-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function ChoiceEquipmentLayer:executeGuide()
    local function createGuideLayer(aEventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = aEventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = aEventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end
    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId == 1233  -- 箭头指向获得武器后方的穿戴按钮
            or eventId == 1239 then -- 箭头指向获得头部装备后方的穿戴按钮
        createGuideLayer(eventId)
        return
    else
--        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
--        if otherGuideId then
--            local eventId = GuideMng:getGuideEventID(otherGuideId)
--            if eventId == 186 then -- 箭头指向刚获得的御驾后方的装备按钮
--                createGuideLayer(eventId)
--                return
--            end
--        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function ChoiceEquipmentLayer:getGuideCrystalRect(eventId)
    if eventId == 1233 then -- 箭头指向获得武器后方的穿戴按钮
        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
        end
    elseif eventId == 1239 then -- 箭头指向获得头部装备后方的穿戴按钮
        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
        end
--    elseif eventId == 186 then -- 箭头指向刚获得的御驾后方的装备按钮
--        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
--            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
--        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function ChoiceEquipmentLayer:getClickRect(eventId)
    if eventId == 1233 then -- 箭头指向获得武器后方的穿戴按钮
        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
        end
    elseif eventId == 1239 then -- 箭头指向获得头部装备后方的穿戴按钮
        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
        end
--    elseif eventId == 186 then -- 箭头指向刚获得的御驾后方的装备按钮
--        if self.mChoiceBtnList and #self.mChoiceBtnList > 0 then
--            return getControlWorldSpaceRect(self.mChoiceBtnList[1])
--        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function ChoiceEquipmentLayer:nextStep(eventId, guideId)
--    if eventId == 186 then -- 箭头指向刚获得的御驾后方的装备按钮
--        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
--        GuideMng:addGuideOrdinal(otherGuideId)
--    else
--        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
--    end
    GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    self:executeGuide()
end


return ChoiceEquipmentLayer
