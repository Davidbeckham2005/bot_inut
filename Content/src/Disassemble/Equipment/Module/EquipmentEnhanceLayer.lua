--[[
-- 文件名：EquipmentEnhanceLayer.lua
-- 描述：装备模块-装备强化
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.EquipModel")
local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")
local FightattrKey = Equipment.FightattrKey


local EquipmentEnhanceLayer = class("EquipmentEnhanceLayer", function()
    return Ctrl.newNode()
end)

-- 新手引导回调的类型
GuideCbType = {
    eNextStep = 1, -- 执行下一步引导
    eEffectStart = 2, -- 特效开始
    eEffectEnd = 3, -- 特效结束
}

--[[
-- @param params = {
-- parent,
-- data,
-- }
--]]
function EquipmentEnhanceLayer:ctor(params)
    self.parent = params.parent
    self.data = params.data

    local nodeSize = cc.size(550, 500)
    self:setContentSize(nodeSize)
    self.size = nodeSize


    self.model = {
        level = 0,
        currlist = nil,
        nextlist = nil,
    }

    self:initUI(params.data)

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            -- 执行该页面的新手引导
            self:executeGuide()
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)
end

function EquipmentEnhanceLayer:initUI(equipObj)
    local parent = self
    local parentSize = parent:getContentSize()

    local titleNode = self:createTitleNode(equipObj)
    titleNode:align(display.LEFT_TOP, 26, parentSize.height-4)
    parent:addChild(titleNode)

    local infoNode = self:createInfoNode(equipObj)
    infoNode:align(display.LEFT_TOP, 16, parentSize.height-130)
    parent:addChild(infoNode)

    local actionNode = self:createActionNode(equipObj)
    actionNode:align(display.LEFT_BOTTOM, 20, 10)
    parent:addChild(actionNode)
end

function EquipmentEnhanceLayer:createTitleNode(equipObj)
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.size.width, 120)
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
        text= ResourcetypeSubName[equipObj.typeID],
        size= 22,
        color= cc.c3b(255, 255, 75),
        font= _FONT_PANGWA,
        needOutLine= true,
    })
    typeLabel:align(display.LEFT_CENTER, 400, 70)
    container:addChild(typeLabel)

    return container
end


function EquipmentEnhanceLayer:createInfoNode(equipObj)
    local isMaxLevel = equipObj.Lv >= (equipObj.maxLV or 200)
    local currNode, nextNode

    -- 装备目前信息 和 强化后的信息
    local enhanceAttrs = Equipment.formatEnhanceAttrs(equipObj)
    local currlist, nextlist = {}, {}
    for i, v in ipairs(enhanceAttrs) do
        table.insert(currlist, Equipment.newAttr(v[1], v[2], false))
        if not isMaxLevel then
            table.insert(nextlist, Equipment.newAttr(v[1], v[3], true))
        end
    end

    currNode = Ctrl.linearLayout({nodes= currlist, direction= "vertical", align= display.LEFT_CENTER})
    if isMaxLevel then
        nextNode = ui.newLabel({text= TR("已达最大等级"), color= ColorList.ccBlack, size= 22})
    else
        nextNode = Ctrl.linearLayout({nodes= nextlist, direction= "vertical", align= display.LEFT_CENTER})
    end

    -- 箭头
    local arrowSprite = ui.newSprite("c_32.png")

    local currSize = currNode:getContentSize()
    local arrowSize = arrowSprite:getContentSize()
    local nextSize = nextNode:getContentSize()

    local nodeSize = cc.size(self.size.width, math.max(currSize.height, arrowSize.height, nextSize.height))
    local container = Ctrl.newNode()

    -- 边框
    local frameSize = cc.size(nodeSize.width, 7)
    local frameSprite = ui.newScale9Sprite("c_19.png")
    frameSprite:setContentSize(frameSize)

    -- 标题
    local titleLabel = ui.newLabel({
        text= TR("强化属性"),
        font= fontName,
        color= cc.c3b(255, 255, 75),
        font= _FONT_PANGWA,
        needOutLine= true,
        size= fontSize,
    })
    local titleSize = titleLabel:getContentSize()

    nodeSize.height = nodeSize.height + 10 + frameSize.height + titleSize.height
    container:setContentSize(nodeSize)

    local offsetY = nodeSize.height
    frameSprite:align(display.CENTER_TOP, nodeSize.width/2-14, offsetY)
    container:addChild(frameSprite)

    offsetY = offsetY - 4 - frameSize.height
    titleLabel:align(display.TOP_CENTER, 260, offsetY)
    container:addChild(titleLabel)


    offsetY = offsetY - titleSize.height
    currNode:align(display.LEFT_CENTER, 40, offsetY/2)
    container:addChild(currNode)

    arrowSprite:setPosition(nodeSize.width/2-20, offsetY/2)
    container:addChild(arrowSprite)

    nextNode:align(display.LEFT_CENTER, 300, offsetY/2)
    container:addChild(nextNode)

    return container
end


function EquipmentEnhanceLayer:createActionNode(equipObj)
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.size.width, 210)
    local level = equipObj.Lv
    container:setContentSize(nodeSize)

    -- 边框
    local frameSize = cc.size(nodeSize.width, 7)
    local frameSprite = ui.newScale9Sprite("c_19.png")
    frameSprite:setContentSize(frameSize)
    frameSprite:align(display.CENTER_TOP, nodeSize.width/2-14, nodeSize.height)
    container:addChild(frameSprite)

    -- 提示信息
    local reminderLabel = ui.newLabel({
        text = TR("*重生装备将返还所有强化花费"),
        size = 22,
        color= ColorList.ccWhite,
        needOutLine= true,
    })
    reminderLabel:align(display.CENTER_TOP, nodeSize.width/2, nodeSize.height-30)
    container:addChild(reminderLabel)

    -- 消耗
    local consumeLabel = ui.newLabel({
        text = TR("消耗"),
        size = 22,
        color= ColorList.ccWhite,
        needOutLine= true,
    })
    consumeLabel:align(display.LEFT_CENTER, nodeSize.width/2 - 92, 120)
    container:addChild(consumeLabel)

    local consumeNode = Ctrl.newCountNode({
        type= ResourcetypeSub.eGold,
        value= Equipment.getEnhanceCost(equipObj),
        size= 24,
        color= ColorList.ccWhite,
        outline= true,
    })
    consumeNode:align(display.LEFT_CENTER, nodeSize.width/2 - 12, 120)
    container:addChild(consumeNode)

    local function doEnhanceEquip(count)
        local totalCost = Equipment.getEnhanceCost(equipObj, 1)

        -- 检查强化是否已达到最大
        if equipObj.Lv >= equipObj.maxLV then
            ui.showFlashView(TR("提升主角等级才能继续强化装备"))
        elseif Ctrl.isItemEnough({type= ResourcetypeSub.eGold, value= totalCost}) then
            self:requestEnhance(equipObj["Id"], count)
        end
    end

    -- 强化一次按钮
    self.mEnhanceOnceBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("强化x1"),
        clickAction = function()
        --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 1235 then -- 箭头指向下方的装备“强10次”按钮
                self:nextStep(eventId, GuideMng.mainGuideId)
                -- 通知该模块所在的scene执行下一步新手引导
                if self.parent.guideCallback then
                    self.parent:guideCallback(GuideCbType.eNextStep)
                end
            end
            --- 新手引导逻辑结束

            doEnhanceEquip(1)
        end
    })
    self.mEnhanceOnceBtn:setPosition(436, 50)
    container:addChild(self.mEnhanceOnceBtn)

    -- 强化十次按钮, 保存为成员变量是为了在新手引导中要使用
    self.mEnhanceTenBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("强化x10"),
        clickAction = function()
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 1235 then -- 箭头指向下方的装备“强10次”按钮
                self:nextStep(eventId, GuideMng.mainGuideId)
                -- 通知该模块所在的scene执行下一步新手引导
                if self.parent.guideCallback then
                    self.parent:guideCallback(GuideCbType.eNextStep)
                end
            end
            --- 新手引导逻辑结束

            doEnhanceEquip(10)
        end
    })
    self.mEnhanceTenBtn:setPosition(264, 50)
    container:addChild(self.mEnhanceTenBtn)

    -- Cường hóa tối đa (tối đa có thể theo cấp nhân vật & vàng hiện có)
    self.mEnhanceMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("C.Hóa Tối Đa"),
        fontSize = 21,
        clickAction = function()
            local remainLv = (equipObj.maxLV or 0) - (equipObj.Lv or 0)
            doEnhanceEquip(math.max(1, remainLv))
        end
    })
    self.mEnhanceMaxBtn:setPosition(92, 50)
    container:addChild(self.mEnhanceMaxBtn)

    return container
end


function EquipmentEnhanceLayer:reloadData(dataset)
    if not dataset then dataset = self.data end
    self:removeAllChildren()
    self:initUI(dataset)
end


function EquipmentEnhanceLayer:requestEnhance(entityId, count)
    local copy = {}
    for k, v in pairs(self.data) do
        copy[k] = v
    end
    local mt = getmetatable(self.data)
    if mt then setmetatable(copy, mt) end
    self.animateObj = copy
    self.parent:requestEquipEnhance(entityId, count)
end


function EquipmentEnhanceLayer:handleRequest(content)
    -- 播放动画前先刷新数据
    self:reloadData()
    if type(content) ~= "table" or #content == 0 then
        ui.showFlashView(TR("金币不足"))
        return
    end
    -- 播放音效
    playEffect("sound_zb_qianghua.mp3")
    -- 播放锤子动画
    ui.newEffect({
        parent = self,
        effectName = "effect_ui_zhuangbeiqianghua",
        position = cc.p(80, 410),
        endRelease = true,
    })
    -- 通知该模块所在的scene执行下一步新手引导
    if self.parent.guideCallback then
        self.parent:guideCallback(GuideCbType.eEffectEnd)
    end

    if not self.mEnhanceViewInfos then
        self.mEnhanceViewInfos = content
    else
        for _, lvAdd in pairs(content) do
            table.insert(self.mEnhanceViewInfos, lvAdd)
        end
    end
    if not self.mShowEnhanceViewAction then
        self.mShowEnhanceViewAction = self:runAction(cc.RepeatForever:create(cc.Sequence:create({
            cc.CallFunc:create(function()
                local tempLength = #self.mEnhanceViewInfos
                if tempLength > 0 then
                    if tempLength > 10 then   -- 最多播放10次
                        for index = 1, tempLength - 10 do
                            local tempAddLv = self.mEnhanceViewInfos[1]
                            table.remove(self.mEnhanceViewInfos, 1)
                            self.animateObj.Lv = self.animateObj.Lv + tempAddLv
                        end
                    end

                    local tempAddLv = self.mEnhanceViewInfos[1]
                    table.remove(self.mEnhanceViewInfos, 1)
                    self.animateObj.Lv = self.animateObj.Lv + tempAddLv
                    Equipment.showEnhanceView(self.animateObj, tempAddLv)
                end
                print("showEnhanceView mEnhanceViewInfos length:", tempLength)
            end),
            cc.DelayTime:create(1),
            cc.CallFunc:create(function()
                if #self.mEnhanceViewInfos == 0 then
                    local tempAction = self.mShowEnhanceViewAction
                    self.mShowEnhanceViewAction = nil
                    self:stopAction(tempAction)
                end
            end),
        })))
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function EquipmentEnhanceLayer:executeGuide()
    print("EquipmentEnhanceLayer:executeGuide")
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId == 1235 then -- 箭头指向下方的装备“强10次”按钮
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            local tempParent = getNodeRootParent(self)

            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))

            tempParent:addChild(self.mGuideLayer)
        end
        return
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
function EquipmentEnhanceLayer:getGuideCrystalRect(eventId)
    if eventId == 1235 then -- 箭头指向下方的装备“强10次”按钮
        return getControlWorldSpaceRect(self.mEnhanceOnceBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentEnhanceLayer:getClickRect(eventId)
    if eventId == 1235 then -- 箭头指向下方的装备“强10次”按钮
        return getControlWorldSpaceRect(self.mEnhanceOnceBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentEnhanceLayer:nextStep(eventId, guideId)
    GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    self:executeGuide()
end


return EquipmentEnhanceLayer
