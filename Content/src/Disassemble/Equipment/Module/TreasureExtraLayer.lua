    --[[
-- 文件名：TreasureExtraLayer.lua
-- 描述：装备模块-宝物精炼
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.TreasureModel")
local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")



local TreasureExtraLayer = class("TreasureExtraLayer", function()
    return Ctrl.newNode()
end)



--[[
-- @param params= {
-- parent,
-- data,
-- stephandler,
-- }
--]]
function TreasureExtraLayer:ctor(params)
    self.parent = params.parent
    self.data = params.data
    self.stephandler = params.stephandler
    self.slotId = params.slotId

    self.model = {
        nextlist = nil,
        tag = 2,
    }

    -- 玩家基本信息
    --self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.margin = 10

    self:initUI(params.data)
end

function TreasureExtraLayer:initUI(treasureObj)
    if not next(treasureObj) then
        return
    end

    self:createTitleNode(treasureObj)

    -- 精炼预览
    self:createRefineView(treasureObj)

    if treasureObj.Step ~= treasureObj.maxStep then
       self:createActionNode(treasureObj)
    end

   --创建宝物大图

   local goodsCard = require("Common.CardNode").new({
       isBigCard = true,
       isTouchEnabled = true,
       onClickCallback = function()
           local layer = require("Equipment.EquipmentInfoLayer").new({
               type= Resourcetype.eTreasure, modelId = treasureObj.ID
           })
           cc.Director:getInstance():getRunningScene():addChild(layer)
       end})
   goodsCard:setTreasure({Id = treasureObj.ID, TreasureModelId = treasureObj.ID},{})
   goodsCard:setPosition(cc.p(400, 280))
   goodsCard:setAnchorPoint(cc.p(0.5, 0.5))
   self:addChild(goodsCard)
end


function TreasureExtraLayer:createTitleNode(treasureObj)

    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setTreasure(treasureObj, {CardShowAttr.eBorder})
    equipNode:setPosition(720, 470)
    self:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(treasureObj.quality)
--    starLvNode:setPosition(200, 30)
--    container:addChild(starLvNode)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(treasureObj)
    nameLabel:setPosition(800, 490)
    nameLabel:setAnchorPoint(cc.p(0,0.5))
    self:addChild(nameLabel)

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[treasureObj.typeID],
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

-- 精炼预览
function TreasureExtraLayer:createRefineView(treasureObj)
    local step, max = treasureObj.Step, treasureObj.maxStep
    local currStepInfo = ConfigFunc:getTreasureStepViewItem(treasureObj.TreasureModelId, math.min(step, max))
    local nextStepInfo = ConfigFunc:getTreasureStepViewItem(treasureObj.TreasureModelId, math.min(step + 1, max))

    if not next(currStepInfo) and not next(nextStepInfo) then
        local remindLabel = ui.newLabel({
            text        = TR("紫色和紫色以上品质的宝物才能进阶!"),
            size        = 24,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        self:addChild(remindLabel)
        remindLabel:setPosition(cc.p(870,300))
        return
    end

    -- 标题
    local titleLabel = ui.newLabel({
        text        = TR("进阶属性"),
        font        = _FONT_PANGWA,
        color       = cc.c3b(255, 255, 75),
        needOutLine = true,
        size        = 24,
    })
    titleLabel:setPosition(cc.p(860,400))
    self:addChild(titleLabel)

    -- 进阶图标
    local refineIcons = Equipment.newRefineNode({
        step = step, max = max, column = max,
    })
    refineIcons:setPosition(cc.p(875, 360))
    refineIcons:setScale(max > 10 and 0.8 or 1)
    self:addChild(refineIcons)

    -- 属性
    for index = 1, #nextStepInfo do
        local nextItem = nextStepInfo[index]
        local currItem = {name = nextItem.name, value = 0}
        for _, item in pairs(currStepInfo) do
            if item.attrName == nextItem.attrName then
                currItem = item
                break
            end
        end

        local tempPosY = #nextStepInfo > 2 and (320 - (index - 1) * 30) or (330 - (index - 1) * 40)

        -- 当前属性
        local currNode = Equipment.newAttr(currItem.name, currItem.value)
        currNode:align(display.LEFT_TOP, 670, tempPosY)
        self:addChild(currNode)

        -- 两阶属性之间的箭头图标
        local arrowsSprite = ui.newSprite("c_32.png")
        arrowsSprite:setScale(0.7)
        arrowsSprite:setPosition(875, tempPosY)
        arrowsSprite:setAnchorPoint(cc.p(0.5, 1))
        self:addChild(arrowsSprite)

        -- 下一阶属性
        local nextNode = Equipment.newAttr(nextItem.name, nextItem.value, true)
        nextNode:align(display.LEFT_TOP, 890, tempPosY)
        self:addChild(nextNode)
    end
end

function TreasureExtraLayer:createActionNode(treasureObj)
    local margin = self.margin
--    local container = Ctrl.newNode()
--    local nodeSize = cc.size(self.size.width, 0)
--    container:setContentSize(nodeSize)

--
--    -- 边框
--    local frameSize = cc.size(nodeSize.width, 7)
--    local frameSprite = ui.newScale9Sprite("c_19.png")
--    frameSprite:setContentSize(frameSize)
--
--    nodeSize.height = nodeSize.height + frameSize.height + margin
--    nodeSize.height = nodeSize.height + 200
--    container:setContentSize(nodeSize)
--
--
--    local offset = nodeSize.height - frameSize.height
--    frameSprite:align(display.TOP_CENTER, nodeSize.width/2-14, offset)
--    container:addChild(frameSprite)


    -- 精炼材料
    local materials = self:getStepUse(treasureObj)

    local consumeLabel = ui.newLabel({
        text = TR("消耗"), size = 22, color= ColorList.ccWhite, needOutLine= true,
    })
    consumeLabel:setPosition(cc.p(730,230))
    self:addChild(consumeLabel)

    -- 花费金币
    local costNode = Ctrl.newCountNode({
        type= materials[1].resourcetypeSub,
        id= materials[1].modelId,
        count= materials[1].count,
        outline= true,
    })
    costNode:setAnchorPoint(cc.p(0,0.5))
    costNode:setPosition(cc.p(700,170))
    self:addChild(costNode)

    local selectedSprite = ui.newSprite("c_34.png")
    self:addChild(selectedSprite, 1)

    local function clickHandler(tag, object)
        if tag == selectedSprite:getTag() then
            Equipment.showItemInfo(object)
        elseif tag == 1 then
            selectedSprite:setPosition(1000, 190)
            selectedSprite:setTag(tag)
        elseif tag == 2 then
            selectedSprite:setPosition(850, 190)
            selectedSprite:setTag(tag)
        end
    end
    clickHandler(self.model.tag)

    local consumeNode = self:newCard(materials[2], clickHandler)
    consumeNode:setPosition(1000, 190)
    consumeNode:setTag(0)
    self:addChild(consumeNode)

    if materials[4] then
        consumeNode:setPosition(1000, 190)
        consumeNode:setTag(1)

        local optionalLabel = ui.newLabel({
            text        = TR("或者"),
            size        = 22,
            color       = ColorList.ccGreen,
            needOutLine = true,
        })
        optionalLabel:setPosition(925, 190)
        self:addChild(optionalLabel)

        local treasureNode = self:newCard(materials[4], clickHandler)
        treasureNode:setPosition(850, 190)
        treasureNode:setTag(2)
        self:addChild(treasureNode)

        selectedSprite:runAction(cc.RepeatForever:create(cc.Sequence:create({
            cc.ScaleTo:create(0.3, 1.05), cc.ScaleTo:create(0.3, 0.95)
        })))

        -- 提示信息
        local reminderLabel = ui.newLabel({
            text = TR("*选择消耗精华石或者宝物进阶"), size = 22, color= ColorList.ccWhite, needOutLine= true,
        })
        reminderLabel:setPosition(860,110)
        self:addChild(reminderLabel)
    else
        selectedSprite:setVisible(false)

        -- 提示信息
        local reminderLabel = ui.newLabel({
            text = TR("*重生装备将返还所有进阶花费"), size = 22, color= ColorList.ccWhite, needOutLine= true,
        })
        reminderLabel:setPosition(cc.p(860,110))
        self:addChild(reminderLabel)
    end

    -- 精炼按钮
    local refineBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("进阶"),
        clickAction = function()
            -- 判断玩家是否开启装备进阶
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTreasureStepUp)
            if not isOpen then
                ui.showFlashView({text = retInfo.openMessage,})
                return
            end

            local tag = selectedSprite:getTag()
            local index, limit
            if tag == 1 then
                index, limit = 1, 2
            else
                index, limit = 3, 4
            end

            for i=index, limit do
                local v = materials[i]
                if v.have < v.count then
                    local name = Ctrl.getItemName({type= v.resourcetypeSub, id= v.modelId})
                    ui.showFlashView(string.format("%s%s", name, TR("不足")))
                    return
                end
            end

            local stepinfo = ConfigFunc:getTreasureStepItem(treasureObj.TreasureModelId, treasureObj.Step + 1)
            if treasureObj.Lv < stepinfo.needLV then
                ui.showFlashView(string.format(TR("%d级才可进阶"), stepinfo.needLV))
            else
                local item = materials[limit]
                local list = NULL
                if item.list then
                    list = {}
                    local remaining = tonumber(item.count) or 0
                    for _, row in ipairs(item.list) do
                        local take = math.min(remaining, math.max(1, tonumber(row.Num) or 1))
                        for _ = 1, take do
                            table.insert(list, row)
                        end
                        remaining = remaining - take
                        if remaining <= 0 then
                            break
                        end
                    end
                    if remaining > 0 then
                        ui.showFlashView(TR("材料不足"))
                        return
                    end
                end
                self.model.tag = tag
                self:requestStepUpTreasure(treasureObj["Id"], list, tag-1, self.slotId)
            end
        end
    })
    refineBtn:setPosition(785, 60)
    self:addChild(refineBtn)

    -- Thăng cấp (nâng bậc) tối đa
    local refineMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Thăng Cấp Tối Đa",
        fontSize = 18,
        clickAction = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTreasureStepUp)
            if not isOpen then
                ui.showFlashView({text = retInfo.openMessage,})
                return
            end

            local tag = selectedSprite:getTag()
            local index, limit
            local useDupCard = 0
            if materials[4] and tag == 2 then
                index, limit = 3, 4
                useDupCard = 1
            else
                index, limit = 1, 2
                useDupCard = 0
            end

            for i = index, limit do
                local v = materials[i]
                if v and v.have < v.count then
                    local name = Ctrl.getItemName({type = v.resourcetypeSub, id = v.modelId})
                    ui.showFlashView(string.format("%s%s", name, TR("不足")))
                    return
                end
            end

            local stepinfo = ConfigFunc:getTreasureStepItem(treasureObj.TreasureModelId, treasureObj.Step + 1)
            if stepinfo and treasureObj.Lv < stepinfo.needLV then
                ui.showFlashView(string.format(TR("%d级才可进阶"), stepinfo.needLV))
            else
                self.model.tag = tag
                self:requestStepUpTreasureMax(treasureObj["Id"], useDupCard, self.slotId)
            end
        end
    })
    refineMaxBtn:setPosition(975, 60)
    self:addChild(refineMaxBtn)
end


function TreasureExtraLayer:getStepUse(treasureObj)
    local ifSub = treasureObj.ifSub
    local stepinfo = ConfigFunc:getTreasureStepItem(treasureObj.TreasureModelId, treasureObj.Step + 1)
    local stepUpUse = stepinfo.stepUpUse
    local baglist = self.parent._slotlist.baglist

    if ifSub then
        for _, v in ipairs(stepinfo.stepUpUseSub) do
            table.insert(stepUpUse, v)
        end
    end

    for _, v in ipairs(stepUpUse) do
        if ResourceSubIsTreasure(v.resourcetypeSub) then
            local list = {}
            for _, w in ipairs(baglist) do
                if w.ID == v.modelId and w.Id ~= treasureObj.Id and checkTreasureIsClean(w) then
                    table.insert(list, w)
                end
            end

            table.sort(list, function(a, b)
                local order = false
                if a.Step ~= b.Step then
                    order = a.Step < b.Step
                elseif a.LV ~= b.LV then
                    order = a.LV < b.LV
                elseif a.EXP ~= b.EXP then
                    order = a.EXP < b.EXP
                end
                return order
            end)
            v.list = list
            local have = 0
            for _, row in ipairs(list) do
                have = have + math.max(1, tonumber(row.Num) or 1)
            end
            v.have = have
        else
            v.have = Ctrl.getItemCount(v)
        end
    end
    return stepUpUse
end

function TreasureExtraLayer:newCard(object, callback)
    local itemNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback= function(sender)
            callback(sender:getTag(), object)
        end,
    })
    itemNode:setCardData(object)

    local countSprite = ui.newSprite("c_49.png")
    local countSize = countSprite:getContentSize()
    countSprite:align(display.CENTER_BOTTOM, 50, 2)
    itemNode:addChild(countSprite)

    local countLabel = ui.newLabel({
        text= string.format("%d/%d", object.have, object.count),
        size= 18,
    })
    countLabel:setPosition(countSize.width/2, countSize.height/2)
    countSprite:addChild(countLabel)

    return itemNode
end


function TreasureExtraLayer:reloadData(data)
    self:removeAllChildren()
    self.data = data
    self:initUI(self.data)
end


function TreasureExtraLayer:requestStepUpTreasure(entityId, materials, ifSub, slotId)
    self.parent:requestTreasureExtra(entityId, materials, ifSub, slotId)
end

function TreasureExtraLayer:requestStepUpTreasureMax(entityId, useDupCard, slotId)
    self.parent:requestTreasureExtraMax(entityId, useDupCard, slotId)
end



function TreasureExtraLayer:handleRequest(data,func)
    self.mLockLayer = require("Common.ModalColorLayer").new({
        bgImage = "",
        color4B = cc.c4b(0, 0, 0, 0),
        closeBtnImage = ""
    })
    display.getRunningScene():addChild(self.mLockLayer)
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
                    if func then
                        func()
                    end
                end,
            })

--            Equipment.showEnhanceView(self.data, self.model.nextlist, function()
--                self.model.nextlist = nil
--            end)
        end,
    })
end


return TreasureExtraLayer
