--[[
-- 文件名：EquipmentInfoLayer.lua
-- 描述：装备信息模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]
require("Data.Equipment")
local Ctrl = require("Common.Ctrl")
local EquipmentCommon = require("Equipment.EquipmentCommon")


local EquipmentInfoLayer = class("EquipmentInfoLayer", function()
    return Ctrl.newFrame({
        name= "EquipmentInfoLayer",
        background= "c_64.png",
        title = TR("装备信息"),
    })
end)


--[[
-- params参数说明
-- resourceTypeSub: 类型
-- resourceType: 类型
-- type: 类型
-- modelId: 模型ID
-- entityId: 实例ID
-- guideCallback: 执行新手引导后的回调函数
-- callback = function
--]]
function EquipmentInfoLayer:ctor(params)
    if not params then params = NULL end
    self.guideCallback = params.guideCallback

    local modelData
    local resourceType = params.type or params.resourceType or params.resourcetypeSub or params.resourceTypeSub
    local modelId = params.modelId
    local entityId = params.entityId
    local isDebris = false

    -- 确定类型
    if resourceType then
        if resourceType == ResourcetypeSub.eEquipmentDebris then
            -- 装备碎片
            isDebris = true
            resourceType = Resourcetype.eEquipment
        elseif resourceType == ResourcetypeSub.eBookDebris or resourceType == ResourcetypeSub.eHorseDebris then
            -- 宝物碎片
            isDebris = true
            resourceType = Resourcetype.eTreasure
        elseif resourceType == ResourcetypeSub.eBook or resourceType == ResourcetypeSub.eHorse then
            -- 宝物
            isDebris = false
            resourceType = Resourcetype.eTreasure
        elseif resourceType == ResourcetypeSub.eWeapon or
            resourceType == ResourcetypeSub.eHelmet or
            resourceType == ResourcetypeSub.eClothes or
            resourceType == ResourcetypeSub.eNecklace then
            -- 装备
            isDebris = false
            resourceType = Resourcetype.eEquipment
        elseif resourceType == Resourcetype.eEquipment then
            -- 装备
            isDebris = false
        elseif resourceType == Resourcetype.eTreasure then
            -- 宝物
            isDebris = false
        elseif resourceType == Resourcetype.eDebris then
            -- 碎片
            isDebris = true
            resourceType = nil
        end
    end

    if not resourceType and modelId then
        --local hero = 12 000 000
        --local equipment = 130 000
        --local equipmentD = 15 000 000
        --local treasure = 140 000
        --local treasureD = 1 400 000
        --local goods = 15 000 000
        if modelId > 15000000 then
            isDebris = true
            resourceType = Resourcetype.eEquipment
        elseif modelId > 1400000 then
            isDebris = true
            resourceType = Resourcetype.eTreasure
        elseif modelId > 140000 then
            isDebris = false
            resourceType = Resourcetype.eTreasure
        elseif modelId > 130000 then
            isDebris = false
            resourceType = Resourcetype.eEquipment
        end
    end


    if entityId then
        -- 实体信息
        modelData = NetworkResData:getEquipment(entityId)
        if modelData then
            modelData = EquipmentCommon.newEquipment(modelData)
        else
            modelData = NetworkResData:getTreasure(entityId)
            if modelData then
                modelData = EquipmentCommon.newTreasure(modelData)
            end
        end
    else
        -- 基础信息
        if resourceType == Resourcetype.eTreasure then
            if isDebris then
                require("Config.TreasureDebrisModel")
                local debris = TreasureDebrisModel.items[modelId]
                modelId = debris.treasureModelID
            end
            modelData = EquipmentCommon.newTreasure({TreasureModelId= modelId, Lv= 0, Step= 0})
        elseif resourceType == Resourcetype.eEquipment then
            if isDebris then
                require("Config.GoodsModel")
                local debris = GoodsModel.items[modelId]
                modelId = debris.outputModelID
            end
            modelData = EquipmentCommon.newEquipment({EquipModelId= modelId, Lv= 0, Step= 0})
        end
    end

    -- 没有数据直接返回
    if not modelData then return end

    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()

    --local test = Ctrl.newNode(true)
    --test:setContentSize(parentSize)
    --parent:addChild(test)

    -- 载入模块
    local moduleName, titleText
    if modelData.EquipModelId then
        titleText = TR("装备信息")
        moduleName = "EquipmentPropertyLayer"
    elseif modelData.TreasureModelId then
        titleText = TR("宝物信息")
        moduleName = "TreasurePropertyLayer"
    end


    self:setTitle(titleText)
    --[[local titleLabel = ui.newLabel({
        text= titleText,
        font= _FONT_PANGWA,
        size= 28,
        needOutLine= true,
    })
    titleLabel:setPosition(parentSize.width/2, parentSize.height-20)
    parent:addChild(titleLabel)--]]


    local moduleView = require("Equipment.Module."..moduleName).new({
        data= modelData, popup= true,
    })
    moduleView:align(display.LEFT_BOTTOM, 85, 36)
    parent:addChild(moduleView)

    local eventId
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    end
    -- 创建确定按钮
    local tempBtn = ui.newButton({
        normalImage= "c_7.png",
        text= (eventId == 1801) and TR("去装备") or (params.callback and TR("寻宝") or TR("确定")),
        clickAction= params.callback or function()
            --- 新手引导逻辑
            if eventId == 1801 then -- 碎片合成后宝物信息展示关闭按钮。
                self:nextStep(eventId, otherGuideId)
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
                return
            end

            self:onClose()
        end
    })
    tempBtn:setPosition(parentSize.width/2, 55)
    parent:addChild(tempBtn)

    self.okBtn_ = tempBtn

    -- 执行该文件中当前的新手引导步骤
    self:executeGuide()
end

--
function EquipmentInfoLayer:onClose()
    --- 新手引导逻辑结束
    self:removeSelf()
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function EquipmentInfoLayer:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 1801 then -- 碎片合成后宝物信息展示关闭按钮。
            createGuideLayer(eventId)
            return
        end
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
function EquipmentInfoLayer:getGuideCrystalRect(eventId)
    if eventId == 1801 then -- 碎片合成后宝物信息展示关闭按钮。
        return getControlWorldSpaceRect(self.okBtn_)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentInfoLayer:getClickRect(eventId)
    if eventId == 1801 then -- 碎片合成后宝物信息展示关闭按钮。
        return getControlWorldSpaceRect(self.okBtn_)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentInfoLayer:nextStep(eventId, guideId)
    if eventId == 1801 then -- 碎片合成后宝物信息展示关闭按钮。
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return EquipmentInfoLayer

