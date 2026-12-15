--[[
    文件名：GodIndiaLayer.lua
    描述： 神纹界面
    创建人：yejiyun
    创建时间：2017.9.14
-- ]]

local GodIndiaLayer = class("GodIndiaLayer", function()
	return cc.Node:create()
end)

local function hasValidEquip(eq)
    return type(eq) == "table" and IdIsValid(eq.Id) and (tonumber(eq.EquipModelId) or 0) > 0
end

local function hasValidGodIndia(gi)
    return type(gi) == "table" and IdIsValid(gi.Id) and (tonumber(gi.ModelId) or 0) > 0
end

function GodIndiaLayer:ctor(params)
    self:loadParams(params)
	self:initData()
	self:createUI()
    --主动点击
    if self.mSelectedSlotIndex and self.mSlotInfo and #self.mSlotInfo > 0 then 
        self:slotListViewOnTap(self.mSlotListListView, nil, self.mSelectedSlotIndex)
        self.mSlotListListView:jumpToIndex(self.mSelectedSlotIndex)
    end
end

--加载参数
function GodIndiaLayer:loadParams(params)
    self.mParent = params.parent
    self.mSize = params.nodeSize
    self.mSelectedSlotId = params and params.slotId
end

--初始数据
function GodIndiaLayer:initData()
    self.mSlotInfo = GodIndiaHelper.getSlotInfoOfHaveHero()
    for i, slotItemInfo in ipairs(self.mSlotInfo) do
        if slotItemInfo.SlotId == self.mSelectedSlotId then 
            self.mSelectedSlotIndex = i
        end
    end
    self.mSelectedSlotIndex = self.mSelectedSlotIndex or 1
end

--创建UI
function GodIndiaLayer:createUI()
	--卡槽列表背景图
	self.mSlotListViewBgSize = ui.getImageSize("dz_26.png")
	self.mSlotListViewBgSprite = ui.newSprite("dz_26.png")
   	self.mSlotListViewBgSprite:setAnchorPoint(cc.p(0, 0))
	self.mSlotListViewBgSprite:setPosition(cc.p(15, 15))
	self:addChild(self.mSlotListViewBgSprite)

	--装备信息背景图
    local anchorPoint = cc.p(0, 0)
    local position = cc.p(160, 15)
    local equipmetInfoBgSize = cc.size(350, self.mSlotListViewBgSize.height)
	local equipmetInfoBgSprite = ui.newScale9Sprite("dz_28.png")
	equipmetInfoBgSprite:setContentSize(equipmetInfoBgSize)
   	equipmetInfoBgSprite:setAnchorPoint(anchorPoint)
	equipmetInfoBgSprite:setPosition(position)
	self:addChild(equipmetInfoBgSprite)
    --装备信息界面父节点
    self.mEquipmetInfoParentNode = ccui.Widget:create()
    self.mEquipmetInfoParentSize = equipmetInfoBgSize
    self.mEquipmetInfoParentNode:setAnchorPoint(anchorPoint)
    self.mEquipmetInfoParentNode:setContentSize(self.mEquipmetInfoParentSize)
    self.mEquipmetInfoParentNode:setPosition(position)
    self:addChild(self.mEquipmetInfoParentNode)

	--神纹信息背景图  
    position = cc.p(520, 15)
    local godIndiaInfoBgSize = cc.size(560, self.mSlotListViewBgSize.height)
    local godIndiaBgSprite = ui.newScale9Sprite("dz_28.png")
    godIndiaBgSprite:setContentSize(godIndiaInfoBgSize)
    godIndiaBgSprite:setAnchorPoint(anchorPoint)
    godIndiaBgSprite:setPosition(position)
    self:addChild(godIndiaBgSprite)
    --神纹信息界面父节点
    self.mGodIndiaInfoParentNode = ccui.Widget:create()
    self.mGodIndiaInfoParentSize = godIndiaInfoBgSize
    self.mGodIndiaInfoParentNode:setAnchorPoint(anchorPoint)
    self.mGodIndiaInfoParentNode:setContentSize(self.mGodIndiaInfoParentSize)
    self.mGodIndiaInfoParentNode:setPosition(position)
    self:addChild(self.mGodIndiaInfoParentNode)

	--创建卡槽列表
	self:createSlotListView()

    --规则按钮
    local ruleBtn = ui.newButton({
        normalImage = "zh_4.png",
        scale = 0.8,
        position = cc.p(470, 490),
        clickAction = function ()
            require("Data.Rule")
            ui.showRole(RuleDescription.eGodIndia)
        end
    })
    self:addChild(ruleBtn)

    --创建背包按钮
    local bagBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("神纹背包"),
        clickAction = function()
            self.mParent:addChild(require("Bag.GodIndiaBagLayer").new({}))
        end
    })
    bagBtn:setPosition(450, 80)
    self:addChild(bagBtn)
end

--创建卡槽列表
function GodIndiaLayer:createSlotListView()
	local listViewSize = cc.size(self.mSlotListViewBgSize.width, self.mSlotListViewBgSize.height - 10)
    self.mSlotListListView = ui.newListView({
        direction = "vertical",
        viewSize = listViewSize,
        itemSize = cc.size(listViewSize.width, 120),
        itemCount = #self.mSlotInfo,
        cellHandler = handler(self, self.createSlotListViewItem),
        tapHandler = function (listview, event, index)
            if self.mSelectedSlotIndex == index then  
                return 
            end
            self:slotListViewOnTap(listview, event, index)
        end,
        reverse = false,
    })
    self.mSlotListListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mSlotListListView:setPosition(self.mSlotListViewBgSize.width / 2, self.mSlotListViewBgSize.height / 2)
    self.mSlotListListView:reloadData()
    self.mSlotListViewBgSprite:addChild(self.mSlotListListView)
end

--创建卡槽列表条目
function GodIndiaLayer:createSlotListViewItem(parent, index)
	local slotItemInfo = self.mSlotInfo[index]
    local slotId = slotItemInfo.SlotId

    local heroCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId = slotItemInfo.HeroModelId, 
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false,
    })
    parent:addChild(heroCard)
    heroCard:setPosition(parent:getContentSize().width / 2, parent:getContentSize().height / 2)


    local cardSize = heroCard:getContentSize()

    -- 小红点
    local function dealRedDotVisible(redDotSprite)
        local redDotData = 0
        if CalcPrefData:havePreferableGodIndiaSmall(slotId) then
            redDotData = 1
        end

        if CalcPrefData:havePreferableGodIndiaBig(slotId) then
            redDotData = 1
        end 

        redDotSprite:setVisible(redDotData == 1)
    end
    local reddotSprite = ui.createBubble({position = cc.p(cardSize.width * 0.9, cardSize.height * 0.95)})
    heroCard:addChild(reddotSprite)
    local eventNames = {EventsName.eSlotRedDotPrefix .. tostring(slotId)}
    Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
    dealRedDotVisible(reddotSprite)
end

--卡槽列表点击事件
function GodIndiaLayer:slotListViewOnTap(listview, event, index)
    if not self.mSlotInfo or not self.mSlotInfo[index] then
        return
    end
    self.mSelectedSlotIndex = index
    --选中图
    if self.mSlotSelectedSprite then 
        self.mSlotSelectedSprite:removeFromParent()
        self.mSlotSelectedSprite = nil  
    end
    local item = listview and listview:getItem(index - 1)
    if item then
        self.mSlotSelectedSprite = ui.newSprite("c_34.png")
        self.mSlotSelectedSprite:setPosition(cc.p(item:getContentSize().width / 2, item:getContentSize().height / 2))
        item:addChild(self.mSlotSelectedSprite)
    end

    self:refreshSelectedSlotItemInfoView()
end

--刷新已选择卡槽条目信息界面
function GodIndiaLayer:refreshSelectedSlotItemInfoView()
    self.mEquipmetInfoParentNode:removeAllChildren()
    self.mGodIndiaInfoParentNode:removeAllChildren()
    self:createSlotItemInfoView()
end

--创建已选择卡槽条目信息界面
function GodIndiaLayer:createSlotItemInfoView()
    self:createSelectedSlotItemEquipmenInfoView()
    self:createSelectedSlotItemGodIndiaInfoView()
end

--创建卡槽条目装备信息界面
function GodIndiaLayer:createSelectedSlotItemEquipmenInfoView()
    local selectedSlotItemInfo = self.mSlotInfo and self.mSlotInfo[self.mSelectedSlotIndex]
    if not selectedSlotItemInfo then
        return
    end
    local parentSize = self.mEquipmetInfoParentSize
    local parentNode = self.mEquipmetInfoParentNode

    --可镶嵌的部位装备
    local beginPosY = 460
    local spaceY = 100
    local equipmentParts = GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall()
    for i, equipmentPart in ipairs(equipmentParts) do
        local equipmentItemInfo = selectedSlotItemInfo[equipmentPart]
        if hasValidEquip(equipmentItemInfo) then 
            local equipmentItem = self:createEquipmentItem(equipmentItemInfo, cc.size(parentSize.width, spaceY))
            equipmentItem:setPosition(parentSize.width / 2, beginPosY)
            parentNode:addChild(equipmentItem)
            beginPosY = beginPosY - spaceY
        end
    end

    --装备总积分标签
    local relativePosX = 5 --参考坐标X
    local equipmentTotalScore = GodIndiaHelper.getEquipmentScoreOfSlotItem(selectedSlotItemInfo.SlotId)
    local equipmentTotalScoreLabel = ui.newLabel({
        text = string.format(TR("装备总积分: %s%d"), ColorList.gold, equipmentTotalScore) ,
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5)
    })
    equipmentTotalScoreLabel:setPosition(relativePosX, 60)
    parentNode:addChild(equipmentTotalScoreLabel)

    --分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(parentSize.width, 5)
    lineSprite:align(display.CENTER_BOTTOM, parentSize.width / 2, 90)
    parentNode:addChild(lineSprite)

    --提示标签
    local tipLabel = ui.newLabel({
        text = TR("装备积分加神纹积分决定铭刻最大等级"),
        needOutLine = true,
        size = 20, 
        anchorPoint = cc.p(0, 0.5)
    })
    tipLabel:setPosition(relativePosX, 25)
    parentNode:addChild(tipLabel)
end

--创建装备条目
function GodIndiaLayer:createEquipmentItem(equipmentItemInfo, itemSize)
    local itemNode  = ccui.Widget:create()
    itemNode:setContentSize(itemSize)

    --装备卡牌
    local equipmentCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eEquipment,
        modelId = equipmentItemInfo.EquipModelId, 
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false,
    })
    equipmentCard:setPosition(70, itemSize.height / 2)
    itemNode:addChild(equipmentCard)

    --相对X坐标
    local relativePosX = 130

    --装备名称标签
    local equipmentName = ConfigFunc:getEquipName(equipmentItemInfo.EquipModelId)
    local equipmentQuality = ConfigFunc:getEquipQuality(equipmentItemInfo.EquipModelId)
    local equipmentColor = GetColorByQuality(equipmentQuality, 1)
    local equipmentNameLabel = ui.newLabel({
        text = equipmentName,
        color = equipmentColor,
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5)
    })
    equipmentNameLabel:setPosition(relativePosX, 70)
    itemNode:addChild(equipmentNameLabel)

    --装备积分标签
    local eqRel = GodindiaEquipRelation and GodindiaEquipRelation.items and GodindiaEquipRelation.items[equipmentItemInfo.EquipModelId]
    local equipmentScore = (eqRel and eqRel.score) or 0
    local equipmentScoreLabel = ui.newLabel({
        text = string.format(TR("装备积分: %s%d"), ColorList.gold, equipmentScore) ,
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5)
    })
    equipmentScoreLabel:setPosition(relativePosX, 30)
    itemNode:addChild(equipmentScoreLabel)

    return itemNode
end

--创建已选择卡槽条目神纹信息界面
function GodIndiaLayer:createSelectedSlotItemGodIndiaInfoView()
    local parentSize = self.mGodIndiaInfoParentSize
    local parentNode = self.mGodIndiaInfoParentNode

    local selectedSlotItemInfo = self.mSlotInfo and self.mSlotInfo[self.mSelectedSlotIndex]
    if not selectedSlotItemInfo then
        return
    end
    local selectedSlotId = selectedSlotItemInfo.SlotId

    --分割线
    local lineSize = cc.size(parentSize.width, 5)
    local linePostions = {
        cc.p(parentSize.width / 2, 350),
        cc.p(parentSize.width / 2, 170),
    }
    for i, linePos in ipairs(linePostions) do
        local lineSprite = ui.newScale9Sprite("c_40.png")
        lineSprite:setContentSize(lineSize)
        lineSprite:align(display.CENTER_BOTTOM, linePos.x, linePos.y)
        parentNode:addChild(lineSprite)
    end

    --神纹
    local godIndiaItemsPosInfo = {
        cc.p(0, 370),
        cc.p(290, 370),
        cc.p(0, 20),
        cc.p(290, 20),
    }
    local equipmentParts = GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall()
    for i, godIndiaItemPos in ipairs(godIndiaItemsPosInfo) do
        local part = equipmentParts[i]
        local partEquip = selectedSlotItemInfo[part]
        local godIndiaSmallInfo = hasValidEquip(partEquip) and partEquip.GodindiaSmall or nil
        local hasSmall = hasValidGodIndia(godIndiaSmallInfo)
        local godIndiaSamllItem
        if hasSmall then 
            godIndiaSamllItem = self:createGodIndiaSmallItem(godIndiaSmallInfo, selectedSlotItemInfo, part)
        else
            godIndiaSamllItem = self:createAddGodIndiaSmallItem(selectedSlotItemInfo, part)
        end
        godIndiaSamllItem:setPosition(godIndiaItemPos)
        parentNode:addChild(godIndiaSamllItem)

        -- 小红点
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            if CalcPrefData:partHavePreferableGodIndiaSmall(selectedSlotId, part) then
                redDotData = 1
            end

            redDotSprite:setVisible(redDotData == 1)
        end
        local redDotPos = hasSmall and cc.p(115, 100) or cc.p(115, 90)
        local reddotSprite = ui.createBubble({position = redDotPos})
        godIndiaSamllItem:addChild(reddotSprite)
        local eventNames = {EventsName.eSlotRedDotPrefix .. tostring(selectedSlotId)}
        Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(reddotSprite)
    end

    --铭刻
    local godIndiaBigItem
    local godIndiaBigItemPos = cc.p(0, 180)
    local godIndiaBigInfo = selectedSlotItemInfo.GodindiaBig
    local hasBig = hasValidGodIndia(godIndiaBigInfo)
    if hasBig then 
        godIndiaBigItem = self:createGodIndiaBigItem(selectedSlotItemInfo)
        godIndiaBigItem:setPosition(godIndiaBigItemPos)
        parentNode:addChild(godIndiaBigItem)
    else
        godIndiaBigItem = self:createAddGodIndiaBigItem(selectedSlotItemInfo)
        godIndiaBigItem:setPosition(godIndiaBigItemPos)
        parentNode:addChild(godIndiaBigItem)
    end

    -- 小红点
    local function dealRedDotVisible(redDotSprite)
        local redDotData = 0
        if CalcPrefData:havePreferableGodIndiaBig(selectedSlotId) then
            redDotData = 1
        end

        redDotSprite:setVisible(redDotData == 1)
    end
    local redDotPos = hasBig and cc.p(215, 110) or cc.p(315, 105)
    local reddotSprite = ui.createBubble({position = redDotPos})
    godIndiaBigItem:addChild(reddotSprite)
    local eventNames = {EventsName.eSlotRedDotPrefix .. tostring(selectedSlotId)}
    Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
    dealRedDotVisible(reddotSprite)
end

--创建神纹条目
function GodIndiaLayer:createGodIndiaSmallItem(godIndiaSmallInfo, slotItemInfo, part)
    local itemNode = cc.Node:create()

    local partName = GodIndiaHelper.getEquipmentPartName(part)
    local relativePosX = 80

    --部位名称标签
    local partNameLabel = ui.newLabel({
        text = string.format("%s%s", partName, TR("神纹")),
        color = ColorList.ccGold,
        size = 26,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    partNameLabel:setPosition(relativePosX, 125)
    itemNode:addChild(partNameLabel)

    --卡牌
    local cardNode = createCardNode({
        resourceTypeSub = ResourcetypeSub.eGodIndiaSmall,
        modelId = godIndiaSmallInfo.ModelId, 
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = true,
        callFunc = function ()
            self:addGodIndiaSmallSelectLayer(slotItemInfo, part, godIndiaSmallInfo)
        end
    })
    cardNode:setPosition(relativePosX, 60)
    itemNode:addChild(cardNode)

    --属性标签
    local attr = GodIndiaHelper.getGodIndiaSmallAttr(godIndiaSmallInfo)
    local attrItemBeginPosY = 90
    local attrItemLabelSpaceY = 30
    local attrItemLabelPosX = 130
    for i , attrItem in ipairs(attr) do
        local atrrItemLabel = ui.newLabel({
            text = string.format("%s:%s%d", FightattrName[attrItem.fightattr], ColorList.green, attrItem.value),
            needOutLine = true,
            anchorPoint = cc.p(0, 0.5)
        })
        atrrItemLabel:setPosition(attrItemLabelPosX, attrItemBeginPosY - (i - 1) * attrItemLabelSpaceY)
        itemNode:addChild(atrrItemLabel)
    end

    --积分标签
    local smCfg = GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[godIndiaSmallInfo.ModelId]
    local score = (smCfg and smCfg.score) or 0
    local scoreLabel = ui.newLabel({
        text = string.format(TR("神纹积分:%s%d"), ColorList.gold, score),
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    scoreLabel:setPosition(relativePosX, 0)
    itemNode:addChild(scoreLabel)

    return itemNode
end

--添加神纹选择界面
function GodIndiaLayer:addGodIndiaSmallSelectLayer(slotItemInfo, part, godIndiaSmallInfo)
    if not hasValidEquip(slotItemInfo and slotItemInfo[part]) then
        return
    end
    local equipmentId = slotItemInfo[part].Id
    local slotId = slotItemInfo.SlotId
    local eqCfg = EquipModel and EquipModel.items and EquipModel.items[slotItemInfo[part].EquipModelId]
    local equipmentQuality = (eqCfg and eqCfg.quality) or 0
    local unEquippedData = GodIndiaHelper.getGodIndiaSmallUnEquippedListOfPartCanEquip(part, equipmentQuality)
    local equippedData = {}
    if godIndiaSmallInfo then 
        table.insert(equippedData, clone(godIndiaSmallInfo))
    end
    local selectLayer = require("Equipment.GodIndiaSelectLayer").new({
        godIndiaType = GodIndiaHelper.GodIndiaType.eSmall,
        unEquippedData = unEquippedData,
        unEquippedCallback = function(godindiaSmallInfo, layer)
            self:requestEquipGodIndiaSmall(slotId, equipmentId, godindiaSmallInfo.Id)
            layer:removeFromParent()
        end,
        equippedData = equippedData,
        equippedCallback = function (layer)
            self:requestEquipGodIndiaSmall(slotId, equipmentId, EMPTY_ENTITY_ID)
            layer:removeFromParent()
        end,
    })
    self.mParent:addChild(selectLayer)
end

--创建添加神纹条目
function GodIndiaLayer:createAddGodIndiaSmallItem(slotItemInfo, part)
    local itemNode = cc.Node:create()

    local partName = GodIndiaHelper.getEquipmentPartName(part)
    local relativePosX = 80

    --部位名称标签
    local partNameLabel = ui.newLabel({
        text = string.format("%s%s", partName, TR("神纹")),
        color = ColorList.ccGold,
        size = 26,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    partNameLabel:setPosition(relativePosX, 125)
    itemNode:addChild(partNameLabel)

    --添加卡牌
    local addCardNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback = function(cardNode)
                if not hasValidEquip(slotItemInfo and slotItemInfo[part]) then 
                    ui.showFlashView{text = string.format(TR("请先装备%s"), partName)}
                    return
                end
                self:addGodIndiaSmallSelectLayer(slotItemInfo, part)
            end
        })
    addCardNode:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
    addCardNode:setPosition(relativePosX, 50)
    itemNode:addChild(addCardNode)
   
    return itemNode
end

--请求装备神纹
function GodIndiaLayer:requestEquipGodIndiaSmall(slotId, equipmentId, godIndiaSmallId)
    local oldAtrrs = getAttrOfSlotItem(slotId)

    LoadingWait:begin(self)
    HttpRequest("Equip", "GodindiaCombat", {equipmentId, godIndiaSmallId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:resetInitData()
            self:refreshSelectedSlotItemInfoView()
            
            local attrChangeHintList = getAttrChangeHintList(oldAtrrs, getAttrOfSlotItem(slotId))
            showAttrChangeEffect(attrChangeHintList)
        end
    end) 
end

--重设初始数据
function GodIndiaLayer:resetInitData()
    self.mSlotInfo = GodIndiaHelper.getSlotInfoOfHaveHero()
end

--创建铭刻条目
function GodIndiaLayer:createGodIndiaBigItem(slotItemInfo)
    local itemNode = cc.Node:create()

    local relativePosX = 180
    local godIndiaBigInfo = slotItemInfo.GodindiaBig

    --名称标签
    local bigCfg = GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[godIndiaBigInfo.ModelId]
    local nameLabel = ui.newLabel({
        text = (bigCfg and bigCfg.name) or TR("古代铭刻"),
        needOutLine = true,
        color = GetColorByQuality((bigCfg and bigCfg.quality) or 15, 1),
        align = ui.TEXT_ALIGN_CENTER,
    })
    nameLabel:setPosition(relativePosX, 140)
    itemNode:addChild(nameLabel)

    --等级
    local lvLabel = ui.newLabel({
        text = string.format(TR("等级: %s%d/%d"), ColorList.gold, godIndiaBigInfo.Lv, GodIndiaHelper.getGodIndiaBigCurMaxLv(slotItemInfo.SlotId)),
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5),
    })
    lvLabel:setPosition(relativePosX + nameLabel:getContentSize().width / 2 + 30, 140)
    itemNode:addChild(lvLabel)

    --卡牌
    local cardNode = createCardNode({
        resourceTypeSub = ResourcetypeSub.eGodIndiaBig,
        instanceData = godIndiaBigInfo, 
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel},
        isTouch = true,
        callFunc = function(cardNode)
            local godIndiaBigInfoLayer = require("Equipment.GodIndiaBigInfoLayer").new({
                godIndiaBigInfo = godIndiaBigInfo,
                parent = self,
                slotId = slotItemInfo.SlotId,
                closeCallback = function(layer)
                    self:resetInitData()
                    self:refreshSelectedSlotItemInfoView()
                    layer:removeFromParent()
                end,
            })
            self.mParent:addChild(godIndiaBigInfoLayer)
        end
    })
    cardNode:setPosition(relativePosX, 70)
    itemNode:addChild(cardNode)

    --属性
    local attr = GodIndiaHelper.getGodIndiaBigAttr(godIndiaBigInfo)
    local attrItemBeginPosY = 100
    local attrItemLabelSpaceY = 30
    local attrItemLabelPosX = 240
    for i , attrItem in ipairs(attr) do
        local atrrItemLabel = ui.newLabel({
            text = string.format("%s:%s%d", FightattrName[attrItem.fightattr], ColorList.green, attrItem.value),
            needOutLine = true,
            anchorPoint = cc.p(0, 0.5)
        })
        atrrItemLabel:setPosition(attrItemLabelPosX, attrItemBeginPosY - (i - 1) * attrItemLabelSpaceY)
        itemNode:addChild(atrrItemLabel)
    end

    --神纹属性
    return itemNode
end

--创建添加铭刻条目
function GodIndiaLayer:createAddGodIndiaBigItem(slotItemInfo)
    local itemNode = cc.Node:create()

    local relativePosX = self.mGodIndiaInfoParentSize.width / 2

    --名称标签
    local nameLabel = ui.newLabel({
        text = TR("古代铭刻"),
        needOutLine = true,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
    })
    nameLabel:setPosition(relativePosX, 140)
    itemNode:addChild(nameLabel)

    --添加卡牌
   local addCardNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback = function(cardNode)
            self:addGodIndiaBigSelectLayer(slotItemInfo.SlotId)
        end
    })
    addCardNode:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
    addCardNode:setPosition(relativePosX, 65)
    itemNode:addChild(addCardNode)

    return itemNode
end

--添加铭刻选择界面
function GodIndiaLayer:addGodIndiaBigSelectLayer(slotId)
    local unEquippedData = GodIndiaHelper.getGodIndiaBigUnEquippedList()
    local selectLayer = require("Equipment.GodIndiaSelectLayer").new({
        godIndiaType = GodIndiaHelper.GodIndiaType.eBig,
        unEquippedData = unEquippedData,
        unEquippedCallback = function (godIndiaBigInfo, layer)
            self:requestEquipGodIndiaBig(slotId, godIndiaBigInfo.Id)
            layer:removeFromParent()
        end
    })
    self.mParent:addChild(selectLayer)
end

--请求装备铭刻
function GodIndiaLayer:requestEquipGodIndiaBig(slotId, godIndiaBigId, callback)
    local oldAtrrs = getAttrOfSlotItem(slotId)

    LoadingWait:begin(self)
    HttpRequest("Slot", "GodindiaCombat", {slotId, godIndiaBigId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:resetInitData()
            self:refreshSelectedSlotItemInfoView()
            local attrChangeHintList = getAttrChangeHintList(oldAtrrs, getAttrOfSlotItem(slotId))
            showAttrChangeEffect(attrChangeHintList)
            
            if callback then 
                callback()
            end
        end
    end) 
end

--获得已选择的卡槽ID
function GodIndiaLayer:getSelectedSlotId()
    local slot = self.mSlotInfo and self.mSlotInfo[self.mSelectedSlotIndex]
    return (slot and slot.SlotId) or self.mSelectedSlotId or 1
end

return GodIndiaLayer