--[[
-- 文件名：EquipmentScene.lua
-- 描述：装备模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Data.Equipment")
local Ctrl = require("Common.Ctrl")
local Equip = require("Equipment.EquipmentCommon")


-- 保存装备选择状态
local savedSlotIndex = 1
local savedEntityId = EMPTY_ENTITY_ID
local savedPageFlag = 1


local EquipmentScene = class("EquipmentScene", function()
    return Ctrl.newFrame({
        name       = "EquipmentScene",
        background = "zhh_46.jpg",
        attrs      = {ResourcetypeSub.eGold},
    })
end)

EquipmentScene.eEquipmentEnhance = 1
EquipmentScene.eEquipmentExtra = 2
EquipmentScene.eTreasureEnhance = 3
EquipmentScene.eTreasureExtra = 4

--[[
-- params
-- currLayerFlag :  当前将显示的装备Layer. (值参考：Equipment.lua) 默认为 EquipPageFlag.eEquipmentProperty
-- slotId        :  当前的插槽Id. (optional)
-- entityId       :  当前装备实体id
-- equipOrder    :  装备列表的排列
-- restore : 是否返回上次选择
-- returnCallback:  关闭页面时的回调
--]]
function EquipmentScene:ctor(params)
    dump(params, "params")
    if not params then params = NULL end
    self._params = params
    self._enter_count = 0
    self._returnCallback = params.returnCallback
    self._entityId = params.entityId
    self._type = params.type

    self._shenqiId = 0
    self._iSrefreshData = true

    self:initUI()
end

function EquipmentScene:onEnter()
    -- request
    self._equip_enhance_enabled = true
    self._treasure_enhance_enabled = true
    self._equip_extra_enabled = true
    self._treasure_extra_enabled = true
    self._equip_compose = true
end

function EquipmentScene:onEnterTransitionFinish()
    -- 处理参数
    local params = self._params
    local module = params.currLayerFlag
    local slotId, entityId = params.slotId, params.entityId

    self._slotlist = nil
    self._params = NULL

    if params.restore then
        slotId = savedSlotIndex
        entityId = savedEntityId
        module = savedPageFlag
    elseif not entityId and self._enter_count > 0 then
        module = savedPageFlag
    end

    -- 初始化 为合成界面
    module = module or EquipPageFlag.eComposePage

    -- 载入模块
    self:loadEquipView(module, slotId, entityId, true)
    self._enter_count = self._enter_count + 1

    Ctrl.nextTick(function()
        -- 初始化背景动画
        self:initBackground()
    end)

    self:loadPlayerAttrs()

    -- 执行该页面的新手引导
    self:executeGuide()
end

-- 退出装备页面时的回调
function EquipmentScene:onClose()
    --- 新手引导逻辑
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId == 1236 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        self:nextStep(eventId, GuideMng.mainGuideId)
    end
    --- 新手引导逻辑结束
    self:getChildLayerSelectedSlotId()
    if self._returnCallback then
        self._returnCallback(self._slotindex)
    else
        self:removeSelf()
    end
end

function EquipmentScene:initEquipData()
    self._slotlist = Equip.getSlotList()
    self._iSrefreshData = false
    self._slotindex = nil
    self._itemindex = nil
    self._itemid = nil
    self._module = nil
    self._bagindex = #self._slotlist

    self._active_slots = NULL
    self._slot_bubbles = {}
end

function EquipmentScene:initBackground()
    local effectName = "effect_ui_zhuangbeihecheng"
    local background = self._tabview.container

    if not background.initialized then
        local stoveNode = Ctrl.newNode()
        stoveNode:setPosition(-4, 40)
        background:addChild(stoveNode)

        local maskSprite1 = ui.newSprite("dz_35.png")
        maskSprite1:align(display.LEFT_BOTTOM, 35, 200)
        stoveNode:addChild(maskSprite1)

        local maskSprite2 = ui.newSprite("dz_36.png")
        maskSprite2:align(display.LEFT_BOTTOM, 30, 124)
        stoveNode:addChild(maskSprite2)

        ui.newEffect({
            parent = stoveNode,
            effectName = effectName,
            loop = true,
            animation= "huo",
            position = cc.p(108, 140),
        })

        local stoveSprite = ui.newSprite("dz_38.png")
        stoveSprite:align(display.LEFT_BOTTOM, 0, 0)
        stoveNode:addChild(stoveSprite, 1)

        local stoveNode = Ctrl.newNode()
        stoveNode:setPosition(880, 40)
        background:addChild(stoveNode)

        local maskSprite1 = ui.newSprite("dz_35.png")
        maskSprite1:align(display.LEFT_BOTTOM, 35, 200)
        stoveNode:addChild(maskSprite1)

        local maskSprite2 = ui.newSprite("dz_36.png")
        maskSprite2:align(display.LEFT_BOTTOM, 30, 124)
        stoveNode:addChild(maskSprite2)

        ui.newEffect({
            parent = stoveNode,
            effectName = effectName,
            loop = true,
            animation= "huo",
            position = cc.p(108, 140),
        })

        local stoveSprite = ui.newSprite("dz_38.png")
        stoveSprite:align(display.LEFT_BOTTOM, 0, 0)
        stoveNode:addChild(stoveSprite)

        local stoveNode = Ctrl.newNode()
        stoveNode:setPosition(555, -5)
        background:addChild(stoveNode)

        local stoveSprite = ui.newSprite("dz_37.png")
        stoveSprite:align(display.LEFT_BOTTOM, 0, 0)
        stoveNode:addChild(stoveSprite)

        local hammerSprite = ui.newSprite("dz_41.png")
        hammerSprite:align(display.LEFT_BOTTOM, -37, 1)
        stoveNode:addChild(hammerSprite)

        -- 初始化完成
        background.initialized = true
    end
end

function EquipmentScene:initUI(params)
    local parent = self:getInnerContainer()

    local tabview = self:newTabview()
    tabview:setPosition(18, 8)
    parent:addChild(tabview)
    self._tabview = tabview

    local container = tabview.container
    local nodeSize = container:getContentSize()

    self._layerNode = Ctrl.newNode()
    self._layerNode:setContentSize(nodeSize)
    self._layerNode:align(display.LEFT_BOTTOM, 0, -8)
    container:addChild(self._layerNode, 1)
end

function EquipmentScene:showComposeView(module, slotIndex)
    if module == EquipPageFlag.eComposePage then
        local nodeSize = self._layerNode:getContentSize()
        local layer = require("Equipment.EquipmentComposeLayer").new({
            parent   = self,
            nodeSize = nodeSize,
        })
        self._layerNode:addChild(layer)
    elseif module == EquipPageFlag.eExtraPage then
        local nodeSize = self._layerNode:getContentSize()
        local layer = require("Equipment.NewArtifactLayer").new({
            parent      = self,
            nodeSize    = nodeSize,
            slot        = slotIndex,
            type        = self._type,
            entityId    = self._entityId
        })
        self._layerNode:addChild(layer)
        self._jinjieLayer = layer
    elseif module == EquipPageFlag.eGodWeaponPage then
        local nodeSize = self._layerNode:getContentSize()
        local layer = require("Equipment.GodWeaponLayer").new({
            parent = self,
            nodeSize = nodeSize,
            slotId = slotIndex,
        })
        self._layerNode:addChild(layer)
        self._godWeaponLayer = layer
    elseif module == EquipPageFlag.eGodIndiaPage then
        local nodeSize = self._layerNode:getContentSize()
        local layer = require("Equipment.GodIndiaLayer").new({
            parent = self,
            slotId = slotIndex,
            nodeSize = nodeSize,
        })
        self._layerNode:addChild(layer)
        self._godIndiaLayer = layer
    end
end

function EquipmentScene:loadEquipView(module, slotindex, itemindex, jumpToItem)
    self.mOldModule = module

    if module == EquipPageFlag.eEnhancePage then
        local odlIndex = slotindex
        if self._module ~= module then
            self._godIndiaLayer = nil
            self._godWeaponLayer = nil
            self._jinjieLayer = nil
            self._layerNode:removeAllChildren()

            local heroNode = self:newHeroList()
            heroNode:align(display.LEFT_BOTTOM, 15, 15)
            self._layerNode:addChild(heroNode)
    
            local equipNode = self:newEquipList()
            equipNode:align(display.LEFT_BOTTOM, 165, 15)
            self._layerNode:addChild(equipNode)
    
            local equipinfo = ui.newSprite("dz_28.png")
            equipinfo:align(display.LEFT_BOTTOM, 530, 15)
            self._layerNode:addChild(equipinfo)
            self._equipinfo = equipinfo
        end

        local heroview = self._heroview
        local equipview = self._equipview
        local equpinfo = self._equipinfo

        if not self._slotlist or self._iSrefreshData then
            -- 刷新数据
            self:initEquipData()
        end

        -- 使用实例ID确定选择项
        local entityId = nil
        if type(itemindex) == "string" then
            entityId = itemindex
            itemindex = 0
        elseif self._module ~= module and self._itemid then
            entityId = self._itemid
        end

        -- 显示主将列表
        if not self._slotindex then
            heroview:reloadData(self._slotlist)
        end

        local slotlist = heroview.params.dataset
        if not slotindex and entityId then
            -- 查找上阵位置
            for index, info in ipairs(slotlist) do
                for _, object in ipairs(info.dataset) do
                    if object.Id == entityId then
                        slotindex = index
                        break
                    end
                end
            end
        else
            for index, info in ipairs(slotlist) do
                if info.slotId == slotindex then 
                    slotindex = index
                end
            end
        end

        if not slotindex or slotindex < 1 or slotindex > #slotlist then
            slotindex = 1
        end
        local slotinfo = slotlist[slotindex]
        if not slotinfo then return end
        local enabled, message = self:isShowModule(module, slotinfo)
        if not enabled then
            ui.showFlashView(message)
            return
        end

        -- 显示装备列表
        if self._slotindex ~= slotindex or self._module ~= module then
            local emptyText = TR("该角色未穿戴装备")
            local dataset = slotinfo.dataset
            -- Cap bag list view to top 120 sorted items so huge bags never freeze UI,
            -- while always keeping the explicitly requested entityId (opened from Bag) visible.
            if slotindex == self._bagindex and dataset and #dataset > 120 then
                local capped = {}
                local foundTarget = false
                for i = 1, 120 do
                    capped[i] = dataset[i]
                    if entityId and dataset[i] and dataset[i].Id == entityId then
                        foundTarget = true
                    end
                end
                if entityId and not foundTarget then
                    for i = 121, #dataset do
                        if dataset[i] and dataset[i].Id == entityId then
                            table.insert(capped, 1, dataset[i])
                            break
                        end
                    end
                end
                dataset = capped
            end
            equipview:reloadData(dataset)

            self._emptyview:setVisible(#dataset == 0)
            self._emptyview:setString(emptyText)
        end

        local itemlist = equipview.params.dataset
        if entityId then
            -- 查找装备位置
            for i, v in ipairs(itemlist) do
                if v.Id == entityId then
                    itemindex = i
                    break
                end
            end
        end

        if not itemindex or itemindex < 1 or itemindex > #itemlist then
            itemindex = 1
        end

        local submodule = nil
        local iteminfo = equipview.params.dataset[itemindex]
        if iteminfo then
            if not self._slotindex or jumpToItem then
                heroview:jumpToIndex(slotindex)
                equipview:jumpToIndex(itemindex)
            end
            self:setHighlightedIndex(equipview, itemindex)
            self._itemindex = itemindex

            -- 显示装备信息
            if iteminfo.EquipModelId then
                if module == EquipPageFlag.eEnhancePage then
                    submodule = self.eEquipmentEnhance
                elseif module == EquipPageFlag.eExtraPage then
                    submodule = self.eEquipmentExtra
                end
            elseif iteminfo.TreasureModelId then
                if module == EquipPageFlag.eEnhancePage then
                    submodule = self.eTreasureEnhance
                elseif module == EquipPageFlag.eExtraPage then
                    submodule = self.eTreasureExtra
                end
            end
        end

        Ctrl.nextTick(function()
            self:loadModuleView(slotinfo, iteminfo, submodule)
        end)

        -- 最后高亮选择主将
        self:setHighlightedIndex(heroview, slotindex)
        self._slotindex = odlIndex
    else
        if module == EquipPageFlag.eExtraPage then
            self:nextStep(333)
            if not self._slotlist then
                -- 刷新数据
                self:initEquipData()
            end
        end
        self._godIndiaLayer = nil
        self._godWeaponLayer = nil
        self._jinjieLayer = nil
        self._layerNode:removeAllChildren()
    end
    
    self:showComposeView(module, slotindex)
    self._tabview:switchTab(module)
    self._module = module

    savedSlotIndex = self._slotindex
    savedEntityId = self._itemid
    savedPageFlag = self._module
end

function EquipmentScene:isShowModule(module, source)
    local enabled = true
    local message = nil

    if source.dataset then
        if module == EquipPageFlag.eExtraPage then
            local open, info = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipStepUp)
            if not open then
                enabled = false
                message = info.openMessage
            end
        elseif module == EquipPageFlag.eEnhancePage then
            local open, info = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipLvUp)
            if not open then
                enabled = false
                message = info.openMessage
            end
        else
        end
    elseif source.EquipModelId then
        if module == EquipPageFlag.eExtraPage then
            local can, level = Equip.canEquipExtra(source)
            if not can then
                enabled = false
                message = TR("紫色及以上品质装备才能进阶")
            end
        else
            if source.maxLV < 1 then
                enabled = false
                message = TR("装备不能强化")
            end
        end
    elseif source.TreasureModelId then
        if module == EquipPageFlag.eExtraPage then
            if source.maxStep < 1 then
                enabled = false
                message = TR("橙色及以上品质宝物才能进阶")
            end
        else
            if source.maxLV < 1 then
                enabled = false
                message = TR("宝物不能强化")
            end
        end
    end
    return enabled, message
end

function EquipmentScene:newTabview()
    local tabview = Ctrl.newNode()

    local container = ui.newSprite("dz_30.png")
    local cellSize = container:getContentSize()
    container:align(display.LEFT_BOTTOM, 4, 15)
    tabview:addChild(container, 1)

    local tablist = {
        {text = TR("合成"),   x = 40,  y = cellSize.height + 12, tag = EquipPageFlag.eComposePage},
        {text = TR("强化"),   x = 200, y = cellSize.height + 12, tag = EquipPageFlag.eEnhancePage},
        {text = TR("进阶大师"),x = 360, y = cellSize.height + 12, tag = EquipPageFlag.eExtraPage},
    }

    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGodWeapon)
    if isOpen then
        isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eGodWeapon)
        if isOpen then
            table.insert(tablist, {text = TR("神器"),x = 520, y = cellSize.height + 12, tag = EquipPageFlag.eGodWeaponPage})
        end
    end

    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGodIndia)
    if isOpen then
        isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndia)
        if isOpen then
            table.insert(tablist, {text = TR("神纹"),x = 680, y = cellSize.height + 12, tag = EquipPageFlag.eGodIndiaPage})
        end
    end

    tabview.tabs = {}
    tabview.container = container
    tabview.normalImage = "c_10.png"
    tabview.lightedImage = "c_9.png"

    local function clickHandler(sender, event)
        local tag = sender:getTag()
        local slotindex, itemindex = self._slotindex, self._itemid
        self:loadEquipView(tag, slotindex, itemindex, true)
    end

    for i, v in ipairs(tablist) do
        local button = ui.newButton({
            normalImage   = tabview.normalImage,
            lightedImage  = tabview.lightedImage,
            titlePosRateX = 0.5,
            titlePosRateY = 0.42,
            text          = v.text,
            fontSize      = 28,
            clickAction   = function (sender, event)
                self:getChildLayerSelectedSlotId()
                clickHandler(sender, event)
            end
        })

        button:setTag(v.tag)
        button:align(display.LEFT_BOTTOM, v.x, v.y)
        tabview:addChild(button)

        -- 小红点逻辑
        -- 合成按钮和进阶按钮需要检测小红点
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            if v.tag == EquipPageFlag.eComposePage then
                NetworkResData:getRedDotInfoById(ModuleSub.eEquipCompare)
                if redDotData ~= 1 then
                    redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eTreasureCompare)
                end
            elseif v.tag == EquipPageFlag.eExtraPage then
                if CalcPrefData:getSlotEquipCanStep() then
                    redDotData = 1
                end
            elseif v.tag == EquipPageFlag.eGodWeaponPage then 
                if CalcPrefData:getGodWeaponCanActive() then 
                    redDotData = 1
                end
            end
            redDotSprite:setVisible(redDotData == 1)
        end

        local tempSprite = ui.createBubble({position = cc.p(140, 50)})
        button:addChild(tempSprite)

        local eventNames = {}
        if v.tag == EquipPageFlag.eComposePage then
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eEquipCompare))
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eTreasureCompare))
        elseif v.tag == EquipPageFlag.eExtraPage then
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
        elseif v.tag == EquipPageFlag.eGodWeaponPage then 
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
        end
        Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(tempSprite)

        table.insert(tabview.tabs, button)
    end

    function tabview:switchTab(tag)
        local tabs = self.tabs

        for i, v in ipairs(tabs) do
            if v:getTag() == tag then
                v:loadTextureNormal(self.lightedImage)
                v:loadTexturePressed(self.lightedImage)
            else
                v:loadTextureNormal(self.normalImage)
            end
        end
    end
    return tabview
end

--获得子界面选择的卡槽ID
function EquipmentScene:getChildLayerSelectedSlotId()
    if self.mOldModule then
        if self.mOldModule == EquipPageFlag.eGodIndiaPage then
            if self._godIndiaLayer and not tolua.isnull(self._godIndiaLayer) then
                self._slotindex = self._godIndiaLayer:getSelectedSlotId()
            end
        elseif self.mOldModule == EquipPageFlag.eGodWeaponPage then
            if self._godWeaponLayer and not tolua.isnull(self._godWeaponLayer) then
                self._slotindex = self._godWeaponLayer:getSelectedSlodId()
            end
        end
    end
end

function EquipmentScene:refreshSlotData()
    local slotindex = self._slotindex
    local itemindex = self._itemindex
    local itemid = self._itemid
    local module = self._module

    self._slotlist = Equip.getSlotList()
    self._slotindex = nil
    self._itemindex = nil
    self._itemid = nil
    self._module = nil

    self:loadEquipView(module, slotindex, itemindex)
end

function EquipmentScene:newHeroList()
    local nodeSize = cc.size(120, 522)
    local viewSize = cc.size(135, 500)
    local cellSize = cc.size(135, 105)

    local function tapHandler(listview, event, index)
        self:loadEquipView(self._module, self._slotlist[index].slotId, nil)
    end

    local function cellHandler(parent, index, model)
        local container
        if model.modelId then
            container = require("Common.CardNode").new()
            container:setHero({HeroModelId = model.modelId}, {CardShowAttr.eBorder})
        else
            container = ui.newSprite("dz_17.png")
        end

        -- 选择框
        local nodeSize = container:getContentSize()
        local selectedSprite = ui.newSprite("c_34.png")
        selectedSprite:setPosition(nodeSize.width / 2, nodeSize.height / 2)
        selectedSprite:setVisible(false)
        container:addChild(selectedSprite, 0, 10086)

        container:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2 ))
        parent:addChild(container)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = viewSize,
        itemSize    = cellSize,
        cellHandler = cellHandler,
        tapHandler  = tapHandler,
    })
    listview:setPosition(cc.p(0, 10))
    self._heroview = listview

    local container = ui.newSprite("dz_26.png")
    container:addChild(listview)

    return container
end

function EquipmentScene:newEquipList()
    local nodeSize = cc.size(354, 522)
    local viewSize = cc.size(355, 512)
    local cellSize = cc.size(332, 110)

    local function tapHandler(listview, event, index)
        self:loadEquipView(self._module, self._slotindex, index, false)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = viewSize,
        margin      = 3,
        itemSize    = cellSize,
        cellHandler = function(parent, index, model)
            self:newEquipCell(parent, index, model)
        end,
        tapHandler  = tapHandler,
    })
    listview:setPosition(8, 4)

    local container = ui.newSprite("dz_27.png")
    container:addChild(listview)
    container.listview = listview

    local emptyLabel = ui.newLabel({
        text        = TR("无装备"),
        font        = _FONT_PANGWA,
        size        = 28,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    emptyLabel:setPosition(nodeSize.width/2, nodeSize.height/2)
    container:addChild(emptyLabel)

    self._emptyview = emptyLabel
    self._equipview = listview

    return container
end

function EquipmentScene:newEquipCell(cell, index, model)
    local container = Ctrl.newWidget()
    local nodeSize = cell:getContentSize()
    local backSize = Ctrl.getImageSize("dz_4.png")
    container:setContentSize(nodeSize)

    container.model = model
    model.node = container

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(nodeSize.width, 7)
    lineSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, 0)
    container:addChild(lineSprite)


    -- 选中状态框
    local highlightSprite = ui.newScale9Sprite("dz_3.png")
    highlightSprite:setPreferredSize(cc.size(nodeSize.width, nodeSize.height-3))
    highlightSprite:setPosition(nodeSize.width/2+4, nodeSize.height/2+5)
    highlightSprite:setVisible(index == self.mItemIndex)
    container:addChild(highlightSprite, 0, 10086)

    -- 装备
    local equipNode = require("Common.CardNode").new({
        isBigCard = false, isTouchEnabled = false,
    })
    equipNode:setCardData({
        resourceTypeSub= model.typeID,
        modelId= model.TreasureModelId or model.EquipModelId,
        cardShowAttrs= {CardShowAttr.eBorder},
    })
    equipNode:setPosition(60, 60)
    container:addChild(equipNode)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(model)
    nameLabel:align(display.LEFT_CENTER, 115, 80)
    container:addChild(nameLabel)
    container.name = nameLabel

    -- 等级
    local levelLabel = ui.newLabel({
        text = TR("等级:"),
        font= _FONT_PANGWA,
        size = 20,
        needShadow= true,
        --outlineColor= ColorList.ccOutline,
    })
    levelLabel:align(display.LEFT_CENTER, 115, 40)
    container:addChild(levelLabel)

    local levelSprite = ui.newSprite("dz_4.png")
    levelSprite:align(display.LEFT_CENTER, 170, 40)
    container:addChild(levelSprite)

    local levelValue = ui.newLabel({
        text= string.format("%d/%d", model.Lv, model.maxLV),
        size= 20, color= cc.c3b(0xED, 0xA8, 0x3C),
    })
    levelValue:align(display.LEFT_CENTER, 20, backSize.height/2)
    levelSprite:addChild(levelValue)
    container.level = levelValue


    container:align(display.CENTER, nodeSize.width / 2, nodeSize.height / 2)
    cell:addChild(container)

    function container:reloadData()
        local model = self.model
        self.name:setValue(model.Step)
        --self.quality:setString(self.model.quality)
        self.level:setString(string.format("%d/%d", self.model.Lv, self.model.maxLV))
    end
end

function EquipmentScene:setHighlightedIndex(listview, index)
    local function changeState(listview, index, selected)
        local cell = listview:getItem(index-1)
        if cell then
            local node = cell:getChildren()[1]
            local selectedSprite = node:getChildByTag(10086)
            selectedSprite:setVisible(selected)
        end
    end

    local cursor = listview._cursor
    if cursor then changeState(listview, cursor, false) end
    changeState(listview, index, true)
    listview._cursor = index
end

function EquipmentScene:loadModuleView(slotinfo, object, module)
    local parent = self._equipinfo
    local parentSize = parent:getContentSize()
    parent:removeAllChildren()

    if object then
        local params = {
            parent = self,
            data = object,
            dataset = slotinfo.dataset,
            property = slotinfo.property,
        }

        local modulelist = {
            "Equipment.Module.EquipmentEnhanceLayer",
            "Equipment.Module.EquipmentExtraLayer",
            "Equipment.Module.TreasureEnhanceLayer",
            "Equipment.Module.TreasureExtraLayer",
        }

        local module = require(modulelist[module]).new(params)
        module:align(display.LEFT_BOTTOM, 0, 0)
        parent:addChild(module)

        self._subview = module
        self._target_object = object
        self._itemid = object.Id
    else
        self._itemid = nil
        self._subview = nil
        self._target_object = nil
    end
end

-- =============================== 网络数据请求相关 ============================
--- 装备强化数据请求
--[[
-- 参数
    entityId: 需要强化装备的实例id
    count: 需要强化的次数

-- 服务器返回数据格式为
    Value = {
        LvUpList = {2, 1},

        EquipInfo = {
            Id = "5cb474d4-1830-43bf-a724-515e44bf8ef1",
            EquipModelId = 13010521,
            Step = 0,
            Lv = 85,
        },
    },
    Avatar = {}
 ]]
function EquipmentScene:requestEquipEnhance(entityId, count)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Equip", "EquipLvUpForCount", {entityId, count}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        -- 把装备最新的信息更新到公共缓存中去
        NetworkResData:modifyEquipItem(retVal.Value.EquipInfo)

        -- 把装备最新的等级更新到当前显示到对象上
        self._target_object.Lv = retVal.Value.EquipInfo.Lv -- Todo

        -- 更新装备列表
        if not self._target_object.node then
            local module = self._module
            self._module = nil
            self:loadEquipView(module, self._slotindex, self._itemid, true)
        else
            self._target_object.node:reloadData()
        end
        self.mRefreshData = true
        -- 刷新Title栏中的玩家熟悉显示
        self:loadPlayerAttrs()

        self._subview:handleRequest(retVal.Value.LvUpList)
    end)
end

--- 装备进阶数据请求
--[[
-- 参数
    ifLead: 是否主角装备升品
    entityId: 需要进阶装备到实例Id
    materials: 进阶需要的消耗

-- 服务器返回数据格式为
    Value = {
        EquipInfo = {
            Id = "5cb474d4-1830-43bf-a724-515e44bf8ef1",
            EquipModelId = 13010521,
            Step = 1,
            Lv = 85,
        },
    },
    Avatar = { }
 ]]
function EquipmentScene:requestEquipExtra(ifLead, entityId, materials,soltId)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Equip", ifLead and "EquipColorLeadUp" or "EquipStepUp", {entityId, materials[1].Id}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        -- Universal Stack: HttpClient already merged Avatar.EquipInfo (including stack decrement / Num<=0 delete)
        if retVal.Value and retVal.Value.EquipInfo then
            NetworkResData:modifyEquipItem(retVal.Value.EquipInfo)
        end

        -- 刷新Title栏中的玩家熟悉显示
        self:loadPlayerAttrs()

        local callfunc = function()
            self._jinjieLayer:refreshData()
            self._jinjieLayer.mEntityId = retVal.Value.EquipInfo.Id
            self._jinjieLayer:createEquipment(self._shenqiId,true)
        end

        self._slotlist = Equip.getSlotList()

        local tempObj = {}
        local tempData = self._slotlist[soltId].dataset
        for i ,v in pairs(tempData) do
            if v.Id == retVal.Value.EquipInfo.Id then
                tempObj = v
                break
            end
        end

        self._subview:handleRequest(tempObj,callfunc)

        if retVal.Value.BaseGetGameResourceList and #retVal.Value.BaseGetGameResourceList > 0 then
            local layer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = ifLead and TR("升品成功") or TR("进阶成功"),
                middleBtnTitle = TR("确定"),
            })
            layer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList, ifLead and TR("返还材料装备的所有强化消耗") or TR("返还材料装备的所有强化消耗"))
            self:addChild(layer)
        end
    end)
end

--- Cường hóa (nâng bậc) trang bị tối đa trong 1 lần gửi
function EquipmentScene:requestEquipExtraMax(entityId, soltId)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Equip", "EquipStepUpMax", {entityId}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 or type(retVal.Value) ~= "table" then
            return
        end

        local stepsDone = tonumber(retVal.Value.StepsDone) or 0
        if stepsDone <= 0 then
            local reason = retVal.Value.Reason
            if reason == "no_gold" then
                showGoldNotEnough()
            elseif reason == "need_lv" and retVal.Value.NeedLv then
                ui.showFlashView(string.format(TR("装备强化到%s才能进阶"), retVal.Value.NeedLv))
            elseif reason == "max" then
                ui.showFlashView(TR("已达最高等级"))
            else
                ui.showFlashView(TR("材料不足"))
            end
            return
        end

        if retVal.Value.EquipInfo then
            NetworkResData:modifyEquipItem(retVal.Value.EquipInfo)
        end
        -- Universal Stack: Avatar.EquipInfo already applied partial decrements & depleted deletes.

        self:loadPlayerAttrs()
        ui.showFlashView(string.format("Cường hóa tối đa +%d bậc!", stepsDone))

        local callfunc = function()
            if tolua.isnull(self) or not self._jinjieLayer then return end
            self._jinjieLayer:refreshData()
            self._jinjieLayer.mEntityId = retVal.Value.EquipInfo.Id
            self._jinjieLayer:createEquipment(self._shenqiId, true)
        end

        self._slotlist = Equip.getSlotList()

        local tempObj = {}
        local tempData = self._slotlist[soltId] and self._slotlist[soltId].dataset or {}
        for _, v in pairs(tempData) do
            if v.Id == retVal.Value.EquipInfo.Id then
                tempObj = v
                break
            end
        end

        if self._subview and self._subview.handleRequest then
            self._subview:handleRequest(tempObj, callfunc)
        end

        if retVal.Value.BaseGetGameResourceList and #retVal.Value.BaseGetGameResourceList > 0 then
            local layer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("进阶成功"),
                middleBtnTitle = TR("确定"),
            })
            layer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList, TR("返还材料装备的所有强化消耗"))
            self:addChild(layer)
        end
    end)
end

--- 宝物强化数据请求
--[[
-- 参数
   entityId: 需要强化的宝物的实例Id
   materials: 宝物强化的消耗

-- 服务器返回数据格式为
   Value = {
        TreasureModelId = 14021615,
        Id = "ed0ebd27-e362-4da6-aae6-f71dc1be8c55",
        Lv = 11,
        Step = 5,
        EXP = 171000,
    },

    Avatar = { }
 ]]
function EquipmentScene:requestTreasureEnhance(entityId, materials)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    local tempList = {}
    for _, item in ipairs(materials) do
        table.insert(tempList, item.Id)
    end
    HttpRequest("Treasure", "TreasureLvUp", {entityId, tempList}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        -- Universal Stack: HttpClient already merged Avatar.TreasureInfo (partial decrement / Num<=0 delete)
        if retVal.Value and retVal.Value.Id then
            NetworkResData:modifyTreasureItem(retVal.Value)
        end
        if type(retVal.Value.UpdatedTreasures) == "table" then
            for _, ut in ipairs(retVal.Value.UpdatedTreasures) do
                if type(ut) == "table" and ut.Id then
                    NetworkResData:modifyTreasureItem(ut)
                end
            end
        end

        local module, slotIndex, itemId = self._module, self._slotindex, self._itemid
        self._iSrefreshData = true
        self._module = nil
        self:loadEquipView(module, slotIndex, itemId, true)

        -- 刷新Title栏中的玩家熟悉显示
        self:loadPlayerAttrs()

        self.mRefreshData = true

        if self._subview and self._subview.handleRequest then
            self._subview:handleRequest(retVal.Value)
        end
    end)
end

--- Cường hóa bảo vật tối đa trong 1 lần gửi (dùng Bảo Vật EXP + Bảo Vật Lục/Lam sạch)
function EquipmentScene:requestTreasureEnhanceMax(entityId)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Treasure", "TreasureLvUpMax", {entityId}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 or type(retVal.Value) ~= "table" then
            return
        end

        local consumed = retVal.Value.ConsumedTreasureIds
        local consumedCount = type(consumed) == "table" and #consumed or 0
        local displayConsumedCount = tonumber(retVal.Value.ConsumedCount) or consumedCount
        local gainedLv = tonumber(retVal.Value.LevelsGained) or 0
        local expGained = tonumber(retVal.Value.ExpGained) or 0
        if displayConsumedCount <= 0 and expGained <= 0 and gainedLv <= 0 then
            local reason = retVal.Value.Reason
            if reason == "no_gold" then
                showGoldNotEnough()
            elseif reason == "max" then
                ui.showFlashView(TR("已达到最高等级"))
            elseif reason == "cannot_lvup" then
                ui.showFlashView(TR("宝物不能强化"))
            else
                ui.showFlashView("Không có Bảo Vật EXP/Lục/Lam sạch (hãy nhấn dấu + để chọn đồ Tím/Cam thủ công)")
            end
            return
        end

        -- Universal Stack: HttpClient already merged Avatar.TreasureInfo (partial decrement / Num<=0 delete)
        if retVal.Value and retVal.Value.Id then
            NetworkResData:modifyTreasureItem(retVal.Value)
        end
        if type(retVal.Value.UpdatedTreasures) == "table" then
            for _, ut in ipairs(retVal.Value.UpdatedTreasures) do
                if type(ut) == "table" and ut.Id then
                    NetworkResData:modifyTreasureItem(ut)
                end
            end
        end

        local module, slotIndex, itemId = self._module, self._slotindex, self._itemid
        self._iSrefreshData = true
        self._module = nil
        self:loadEquipView(module, slotIndex, itemId, true)

        self:loadPlayerAttrs()
        self.mRefreshData = true

        if gainedLv > 0 then
            if displayConsumedCount > 0 then
                ui.showFlashView(string.format("C.Hóa tối đa +%d cấp (dùng %d bảo vật)!", gainedLv, displayConsumedCount))
            else
                ui.showFlashView(string.format("C.Hóa tối đa +%d cấp!", gainedLv))
            end
        else
            ui.showFlashView(string.format("Đã cường hóa thêm EXP (dùng %d bảo vật)!", math.max(1, displayConsumedCount)))
        end

        if self._subview and self._subview.handleRequest then
            self._subview:handleRequest(retVal.Value)
        end
    end)
end

--- 宝物进阶数据请求
--[[
-- 参数
   entityId: 需要进阶宝物的实例Id
   materials: 进阶宝物的物品消耗
   ifSub: 是否用道具升阶

-- 服务器返回数据格式为
   Value = {
        TreasureModelId = 14021615,
        Id = "ed0ebd27-e362-4da6-aae6-f71dc1be8c55",
        Lv = 11,
        Step = 6,
        EXP = 171000,
    },
    Avatar = {}
 ]]
function EquipmentScene:requestTreasureExtra(entityId, materials, ifSub, soltId)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    local tempList = {}
    for _, item in ipairs(materials) do
        table.insert(tempList, item.Id)
    end
    HttpRequest("Treasure", "TreasureStepUp", {entityId, tempList, ifSub}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        -- Universal Stack: HttpClient already merged Avatar.TreasureInfo (partial decrement / Num<=0 delete)
        if retVal.Value and retVal.Value.Id then
            NetworkResData:modifyTreasureItem(retVal.Value)
        end
        if type(retVal.Value.UpdatedTreasures) == "table" then
            for _, ut in ipairs(retVal.Value.UpdatedTreasures) do
                if type(ut) == "table" and ut.Id then
                    NetworkResData:modifyTreasureItem(ut)
                end
            end
        end

        local callfunc = function()
            self._jinjieLayer:refreshData()
            self._jinjieLayer.mEntityId = retVal.Value.Id
            self._jinjieLayer:createEquipment(self._shenqiId,true)
        end

        self._slotlist = Equip.getSlotList()

        local tempObj = {}
        local tempData = self._slotlist[soltId].dataset
        for i ,v in pairs(tempData) do
            if v.Id == retVal.Value.Id then
                tempObj = v
                break
            end
        end

        self._subview:handleRequest(tempObj,callfunc)

        -- 刷新Title栏中的玩家熟悉显示
        self:loadPlayerAttrs()
        --
    end)
end

--- Thăng cấp (nâng bậc) bảo vật tối đa trong 1 lần gửi
function EquipmentScene:requestTreasureExtraMax(entityId, useDupCard, soltId)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Treasure", "TreasureStepUpMax", {entityId, useDupCard}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 or type(retVal.Value) ~= "table" then
            return
        end

        local stepsDone = tonumber(retVal.Value.StepsDone) or 0
        if stepsDone <= 0 then
            local reason = retVal.Value.Reason
            if reason == "no_gold" then
                showGoldNotEnough()
            elseif reason == "need_lv" and retVal.Value.NeedLv then
                ui.showFlashView(string.format(TR("%d级才可进阶"), retVal.Value.NeedLv))
            elseif reason == "max" then
                ui.showFlashView(TR("已达最高等级"))
            else
                ui.showFlashView(TR("材料不足"))
            end
            return
        end

        if retVal.Value and retVal.Value.Id then
            NetworkResData:modifyTreasureItem(retVal.Value)
        end
        -- Universal Stack: Avatar.TreasureInfo already handled decrements & depleted deletes.

        ui.showFlashView(string.format("Thăng cấp tối đa +%d bậc!", stepsDone))

        local callfunc = function()
            if tolua.isnull(self) or not self._jinjieLayer then return end
            self._jinjieLayer:refreshData()
            self._jinjieLayer.mEntityId = retVal.Value.Id
            self._jinjieLayer:createEquipment(self._shenqiId, true)
        end

        self._slotlist = Equip.getSlotList()

        local tempObj = {}
        local tempData = self._slotlist[soltId] and self._slotlist[soltId].dataset or {}
        for _, v in pairs(tempData) do
            if v.Id == retVal.Value.Id then
                tempObj = v
                break
            end
        end

        if self._subview and self._subview.handleRequest then
            self._subview:handleRequest(tempObj, callfunc)
        end

        self:loadPlayerAttrs()
    end)
end

--- 装备或宝物合成数据请求
--[[
-- 参数
   type: 需要合成的类型（1:装备，2:宝物）
   materials: 合成需要的消耗
   callback: 合成成功后的回调函数

-- 服务器返回数据格式为：
    Value = {
        BaseGetGameResourceList = {}
    }
    Avatar = {}
 ]]
function EquipmentScene:requestEquipCompose(type, materials, callback)
    if self.mWaitRequest then
        return
    end
    self.mWaitRequest = true
    LoadingWait:begin(self)

    local tempList = {}
    for _, item in ipairs(materials) do
        table.insert(tempList, item.Id)
    end
    local moduleName, methodName
    if type == 1 then
        moduleName = "Equip"
        methodName = "EquipCompose"
    elseif type == 2 then
        moduleName = "Treasure"
        methodName = "TreasureCompose"
    elseif type == 3 then
        moduleName = "Gem"
        methodName = "GemCompose"
    else
        moduleName = "Pet"
        methodName = "PetColorup"
    end
    HttpRequest(moduleName, methodName, {tempList}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        -- Universal Stack: HttpClient already merged Avatar deltas (fodder decrement/delete + output stack)
        if self._slotlist then
            self._slotlist = Equip.getSlotList()
        end

        -- 刷新Title栏中的玩家熟悉显示
        self:loadPlayerAttrs()
        -- 调用回调函数
        callback(retVal.Value)
    end)
end

-- 一键合成数据请求
function EquipmentScene:requestOneKeyCompose(type11, callback)
    local moduleName, methodName
    if type11 == 1 then
        moduleName = "Equip"
        methodName = "EquipOneKeyCompose"
    elseif type11 == 2 then
        -- Todo
    elseif type11 == 3 then
        moduleName = "Gem"
        methodName = "GemOneKeyCompose"
    end
    if not moduleName or not methodName then
        ui.showFlashView({text = TR("暂不支持，敬请期待！")})
        return
    end
    LoadingWait:begin(self)
    HttpRequest(moduleName, methodName, {}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end

        self.mEnhanceRefresh = true
        -- Universal Stack: HttpClient already merged Avatar deltas (fodder decrement/delete + output stacks)
        if self._slotlist then
            self._slotlist = Equip.getSlotList()
        end

        if retVal.Value.BaseGetGameResourceList and #retVal.Value.BaseGetGameResourceList > 0 then
            local layer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("合成成功"),
                middleBtnTitle = TR("确定"),
            })
            layer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList)
            self:addChild(layer)
        end
        -- 调用回调函数
        callback(retVal.Value)
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function EquipmentScene:executeGuide()
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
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

    if eventId == 1236 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        return createGuideLayer(eventId)
    else
        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        if otherGuideId then
            local eventId = GuideMng:getGuideEventID(otherGuideId)
            print(eventId, "EquipmentScene:executeGuide")
            if eventId == 333 then -- 进阶大师
                return createGuideLayer(eventId)
            end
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
function EquipmentScene:getGuideCrystalRect(eventId)
    if eventId == 1236 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 333 then -- 进阶大师
        return getControlWorldSpaceRect(self._tabview.tabs[EquipPageFlag.eExtraPage])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentScene:getClickRect(eventId)
    if eventId == 1236 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 333 then
        return getControlWorldSpaceRect(self._tabview.tabs[EquipPageFlag.eExtraPage])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentScene:nextStep(eventId, guideId)
    if GuideMng:getOtherGuideId() and eventId == 333 then
        GuideMng:addGuideOrdinal(GuideMng:getOtherGuideId())
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end
    self:executeGuide()
end


function EquipmentScene:guideCallback(guideCbType)
    if guideCbType == GuideCbType.eEffectStart then
        if self.mGuideLayer then
            self.mGuideLayer:setVisible(false)
        end
    elseif guideCbType == GuideCbType.eEffectEnd then
        if self.mGuideLayer then
            self.mGuideLayer:setVisible(true)
        end
    else
        self:executeGuide()
    end
end


return EquipmentScene
