--[[
	-- 文件名：GodWeaponLayer.lua
	-- 描述：神器系统
	-- 创建人：yejiyun
	-- 创建时间：2017.07.04
--]]

local GodWeaponLayer = class("GodWeaponLayer", function()
	return cc.Node:create()
end)

function GodWeaponLayer:ctor(pramas)
	self.mParent = pramas.parent
	self.mSize = pramas.nodeSize
	self.mSlotSelectId = pramas and pramas.slotId
	self:initData()
	self:createUI()
end

--初始数据
function GodWeaponLayer:initData()
	--进阶大师部位id
    self.mArtifactIds = 
    {
        1,      --武器
        2,      --头盔
        3,      --衣服     
        4,      --项链
    }
    --装备数据模型
    self.mEquipDataModel = EquipModel
	--升级数据模型
	self.mLvInfoDataModel = GodweaponLvRelation
	--装备经验数据模型
	self.mEquipGetExpDataModel = GodweaponEquipGetexp
	--配置信息数据模型
	self.mConfigDataModel = GodweaponConfig
	--经验翻倍数据模型
	self.mMultipleDataModel = GodweaponExpMultipleRelation
	--激活所需进阶大师等级
	self.mActiveNeedArtifactLv = self.mConfigDataModel.items[1].openNeedMasterLv
	--进阶大师信息
    self.mArtifactInfor = NetworkResData:getEquipArtifactInfo()
    --最大可消耗装备的数量
    self.mMaxConsumeNum = 4
    --所选择的消号数据
    self.mConsumeDatas = {}
    --卡槽信息
    self.mSlotInfos = NetworkResData:getFormationInfo(false).SlotInfos
    --卡槽ID列表
    self.mSlotIds = {}
    for i, slotInfo in ipairs(self.mSlotInfos) do
        if slotInfo.HeroModelId ~= 0 then 
            table.insert(self.mSlotIds, i)
        end
    end
    --卡槽选择索引
	for i, slotId in ipairs(self.mSlotIds) do
        if self.mSlotSelectId == slotId then 
            self.mSlotSelectIndex = i
        end
    end
    self.mSlotSelectIndex = self.mSlotSelectIndex or 1
end

--获得选择的卡槽信息
function GodWeaponLayer:getSelectedSlotInfo(index)
	local slotId
	if index then
		slotId = self.mSlotIds[index]
	else
		slotId = self:getSelectedSlodId()
	end
	return self.mSlotInfos[slotId]
end

--获得选择的卡槽ID
function GodWeaponLayer:getSelectedSlodId()
	return self.mSlotIds[self.mSlotSelectIndex]
end

--获得选择的卡槽是否已激活
function GodWeaponLayer:isSelectedSlotActived()
	local slotInfo = self:getSelectedSlotInfo()
	return slotInfo.Godweapon and true or false
end

--是否可激活
function GodWeaponLayer:isCanActive()
	for i, id in ipairs(self.mArtifactIds) do
	    --进阶大师等级ID
	    local currentArtifactId = self.mArtifactInfor[id] and self.mArtifactInfor[id].Id or 0
	    --进阶大师等级
	    local artifactLv = (EquipArtifactRelation.items[currentArtifactId] and EquipArtifactRelation.items[currentArtifactId].Lv) or 0
	    if artifactLv >= self.mActiveNeedArtifactLv then 
	    	return true
	    end
	end
	return false
end

--获得自动消耗数据 (Universal Stack aware: expand up to remaining stack units per slot)
function GodWeaponLayer:getAutoComsumeDatas()
    local usedById = {}
    for _, comsumeData in pairs(self.mConsumeDatas or {}) do
        if comsumeData and comsumeData.Id then
            usedById[comsumeData.Id] = (usedById[comsumeData.Id] or 0) + 1
        end
    end

    local candidates = {}
    local unEquipList = NetworkResData:getUnequipList(true) or {}
    for _, equipItem in ipairs(unEquipList) do
        if self.mEquipGetExpDataModel.items[equipItem.EquipModelId] and equipItem.Step == 0 and equipItem.Lv == 0 then
            local avail = math.max(1, tonumber(equipItem.Num) or 1) - (usedById[equipItem.Id] or 0)
            if avail > 0 then
                table.insert(candidates, { item = equipItem, avail = avail })
            end
        end
    end
    table.sort(candidates, function(ea, eb)
        local a, b = ea.item, eb.item
        local equipGroupIDA = self.mEquipDataModel.items[a.EquipModelId].equipGroupID
        local equipGroupIDB = self.mEquipDataModel.items[b.EquipModelId].equipGroupID
        if equipGroupIDA ~= 0 and equipGroupIDB ~= 0 then 
            return equipGroupIDA > equipGroupIDB
        else
            return equipGroupIDA ~= 0 and true or false
        end
    end)

    local leftNum = math.max(0, (self.mMaxConsumeNum or 4) - table.nums(self.mConsumeDatas or {}))
    local consumeEquips = {}
    for _, entry in ipairs(candidates) do
        local take = math.min(entry.avail, leftNum - #consumeEquips)
        for _ = 1, take do
            table.insert(consumeEquips, entry.item)
        end
        if #consumeEquips >= leftNum then
            break
        end
    end
    return consumeEquips
end

--获得升级暴击倍数
function GodWeaponLayer:getLvUpTimes(lvUpNum)
    return self.mMultipleDataModel.items[lvUpNum + 1] and self.mMultipleDataModel.items[lvUpNum + 1].multiple or 1
end


--获得经验可以升到几级
function GodWeaponLayer:getExpToLevel(totalExp)
    for i = 0, #self.mLvInfoDataModel.items do
        if totalExp < self.mLvInfoDataModel.items[i].lvUpNeedExp then 
            return i - 1
        end
    end
    return #self.mLvInfoDataModel.items
end

--获得神器数据
function GodWeaponLayer:getAttrDatas(curLv, nextLv)
	local curLvModel = self.mLvInfoDataModel.items[curLv]
	local nextLvModel = self.mLvInfoDataModel.items[nextLv]
	local attrDatas = {
		{
			Lv  = string.format(TR("等级:%s%d"), "#F5C535", curLvModel.Lv),
			AP  = string.format(TR("攻:+%s%0.1f%%"), "#F5C535", curLvModel.attrStr / 100),
			HP  = string.format(TR("血:+%s%0.1f%%"), "#F5C535", curLvModel.attrStr / 100),
			DEF = string.format(TR("防:+%s%0.1f%%"), "#F5C535", curLvModel.attrStr / 100),
		},
		{
			Lv  = nextLvModel and string.format("%s%d", ColorList.green, nextLvModel.Lv) or "?",
			AP  = nextLvModel and string.format("+%s%0.1f%%", ColorList.green, nextLvModel.attrStr / 100) or "?",
			HP  = nextLvModel and string.format("+%s%0.1f%%", ColorList.green, nextLvModel.attrStr / 100) or "?",
			DEF = nextLvModel and string.format("+%s%0.1f%%", ColorList.green, nextLvModel.attrStr / 100) or "?",
		}
	}
	return attrDatas
end

--获得装备数据
function GodWeaponLayer:getEquipAttrDatas(curLv, nextLv)
	local slotInfo = self:getSelectedSlotInfo()
	local curLvModel = self.mLvInfoDataModel.items[curLv]
	local nextLvModel = self.mLvInfoDataModel.items[nextLv]
	--计算属性数据	
	local AP, HP, DEF = 0, 0, 0
	for _, key in ipairs({"Helmet", "Necklace", "Clothes", "Weapon"}) do
		local equipInfo = slotInfo[key]
		if equipInfo and next(equipInfo) and IdIsValid(equipInfo.Id) then
			if ModelIdIsValid(equipInfo.EquipModelId) then
				local tempModel = EquipModel.items[equipInfo.EquipModelId]
				if tempModel then
					AP = AP + tempModel.AP + tempModel.APUP * equipInfo.Lv
					DEF = DEF + tempModel.DEF + tempModel.DEFUP * equipInfo.Lv
					HP = HP + tempModel.HP + tempModel.HPUP * equipInfo.Lv
				end
			end
		end
	end
	local attrDatas = {
		{
			AP  = string.format(TR("攻:%s%0.1f"), "#F5C535", AP + AP * curLvModel.attrStr / 10000),
			HP  = string.format(TR("血:%s%0.1f"), "#F5C535", HP + HP * curLvModel.attrStr / 10000),
			DEF = string.format(TR("防:%s%0.1f"), "#F5C535", DEF + DEF * curLvModel.attrStr / 10000),
		},
		{
			AP  = nextLvModel and string.format("%s%0.1f", ColorList.green, AP + AP * nextLvModel.attrStr / 10000) or "?",
			HP  = nextLvModel and string.format("%s%0.1f", ColorList.green, HP + HP * nextLvModel.attrStr / 10000) or "?",
			DEF = nextLvModel and string.format("%s%0.1f", ColorList.green, DEF + DEF * nextLvModel.attrStr / 10000) or "?",
		}
	}
	return attrDatas
end

-- 创建界面UI
function GodWeaponLayer:createUI()
	--角色列表背景图
	self.mHerosBgSize = ui.getImageSize("dz_26.png")
	self.mHerosBgSprite = ui.newSprite("dz_26.png")
   	self.mHerosBgSprite:setAnchorPoint(cc.p(0, 0))
	self.mHerosBgSprite:setPosition(cc.p(15, 15))
	self:addChild(self.mHerosBgSprite)

	--信息背景图
	local scaleX = 0.7
	self.mInfosBgSize = ui.getImageSize("shenqi_9.png")
	self.mInfosBgSize = cc.size(self.mInfosBgSize.width * scaleX, self.mInfosBgSize.height) 
	self.mInfosBgSprite = ui.newSprite("shenqi_9.png")
	self.mInfosBgSprite:setScaleX(scaleX)
   	self.mInfosBgSprite:setAnchorPoint(cc.p(0, 0))
	self.mInfosBgSprite:setPosition(cc.p(155, 15))
	self:addChild(self.mInfosBgSprite)

	--升级背景图
	self.mLvUpBgSize = cc.size(425, 530)
	self.mLvUpBgSprite = ui.newScale9Sprite("dz_28.png")
	self.mLvUpBgSprite:setContentSize(self.mLvUpBgSize)
   	self.mLvUpBgSprite:setAnchorPoint(cc.p(0, 0))
	self.mLvUpBgSprite:setPosition(cc.p(660, 15))
	self:addChild(self.mLvUpBgSprite)

	self:createHerosListView()
	if self.mSlotSelectIndex then 
    	self.mHerosListView.tapHandler(self.mHerosListView, nil, self.mSlotSelectIndex)
    	self.mHerosListView:jumpToIndex(self.mSlotSelectIndex)
    end
end

--创建角色列表界面
function GodWeaponLayer:createHerosListView()
	local viewSize = self.mHerosBgSize
	local posX, posY = self.mHerosBgSprite:getPosition()
	local view = ccui.Widget:create()
	view:setContentSize(viewSize)
	view:setAnchorPoint(cc.p(0, 0))
	view:setPosition(cc.p(posX, posY))
	self:addChild(view)
    local cellHandler = function(parent, index)
        local slotInfo = self:getSelectedSlotInfo(index)
        local heroCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId = slotInfo.HeroModelId, 
            cardShowAttrs = {CardShowAttr.eBorder},
            isTouch = false,
        })
        parent:addChild(heroCard)
        heroCard:setPosition(parent:getContentSize().width / 2, parent:getContentSize().height / 2)
    end

    local tapHandler = function(listview, event, index)
    	self.mConsumeDatas = {}
        self.mSlotSelectIndex = index
        --添加选中框
        if self.mHeroSelectSprite then 
            self.mHeroSelectSprite:removeFromParent()
            self.mHeroSelectSprite = nil  
        end
        self.mHeroSelectSprite = ui.newSprite("c_34.png")
        local item = listview:getItem(index - 1)
        self.mHeroSelectSprite:setPosition(cc.p(item:getContentSize().width / 2, item:getContentSize().height / 2))
        item:addChild(self.mHeroSelectSprite)

        self:removeChildViews()
        if self:isSelectedSlotActived() then
        	self:requestGetInfo(self:getSelectedSlodId())
        else
        	self:createChildViews()
        end
    end

    --角色列表
    self.mHerosListView = ui.newListView({
        direction = "vertical",
        viewSize = cc.size(viewSize.width, viewSize.height - 10),
        itemSize = cc.size(viewSize.width, 120),
        itemCount = #self.mSlotIds,
        cellHandler = cellHandler,
        tapHandler = tapHandler,
        reverse = false,
    })
    self.mHerosListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mHerosListView:setPosition(viewSize.width / 2, viewSize.height / 2)
    self.mHerosListView:reloadData()
    self.mHerosListView.tapHandler = tapHandler
    view:addChild(self.mHerosListView)
end

--创建信息界面
function GodWeaponLayer:createInfosView()
	local slotInfo = self:getSelectedSlotInfo()
	local godWeaponInfo = slotInfo.Godweapon
	local curLv = godWeaponInfo and godWeaponInfo.Lv or 0
	local curLvModel = self.mLvInfoDataModel.items[curLv]

	--容器
	local viewSize = self.mInfosBgSize
	local posX, posY = self.mInfosBgSprite:getPosition()
	self.mInfosView = ccui.Widget:create()
	self.mInfosView:setContentSize(viewSize)
	self.mInfosView:setAnchorPoint(cc.p(0, 0))
	self.mInfosView:setPosition(posX, posY)
	self:addChild(self.mInfosView)

	--名称标签
	local nameLabel = ui.newLabel({
		text 		= string.format(TR("%s等级.%d %s"), GetColorByColorLv(curLvModel.colorLv, 2), curLv, TR("八尺镜")),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 26,
	})
	nameLabel:setPosition(cc.p(viewSize.width / 2, 500))
	self.mInfosView:addChild(nameLabel)

	--品级星数
    local offestX = 33
    local beginX = (viewSize.width - offestX * curLvModel.colorLv) / 2
    for i = 1, curLvModel.colorLv do
        local starSprite = ui.newSprite("c_30.png")
        starSprite:setScale(0.8)
        starSprite:setAnchorPoint(cc.p(0, 0.5))
        starSprite:setPosition(cc.p(beginX + (i - 1) * offestX, 460))
        self.mInfosView:addChild(starSprite)
    end
	--展示图片

	local showSprite = ui.newSprite(curLvModel.pic .. ".png")
	showSprite:setPosition(cc.p(viewSize.width / 2, 310))
	self.mInfosView:addChild(showSprite)

	--规则按钮
	local ruleBtn = ui.newButton({
        normalImage = "zh_4.png",
        anchorPoint = cc.p(1, 1),
        position    = cc.p(viewSize.width, viewSize.height),
        clickAction = function ()
            require("Data.Rule")
            ui.showRole(RuleDescription.eGodWeapon)
        end
    })
    self.mInfosView:addChild(ruleBtn)

	--属性标签
	local attrDatas = self:getAttrDatas(curLv, curLv + 1)
	local attrLabels = {}
	local attrOffesetX = 40
	local attrNames = {"Lv", "AP", "HP", "DEF"}
	local arrowNum = 2
	local arrowScale = 0.6
	local arrowSize = ui.getImageSize("c_29.png")
	arrowSize = cc.size(arrowSize.width * arrowScale - 10, arrowSize.height)
	local arrowBeginX = (viewSize.width - arrowSize.width * arrowNum) / 2 
	for i, point in ipairs({cc.p(viewSize.width / 2 - attrOffesetX, 190), cc.p(viewSize.width / 2 + attrOffesetX, 190)}) do
		local tempList = {}
		for idx, name in ipairs(attrNames) do
			local attrLabel = ui.newLabel({
				text 		= attrDatas[i][name] or "",
				font 		= _FONT_PANGWA,
				needOutLine = true,
				size 		= 24,
				anchorPoint = i == 1 and cc.p(1, 0.5) or cc.p(0, 0.5)
 			})
			attrLabel:setPosition(cc.p(point.x, point.y - idx * 40))
			self.mInfosView:addChild(attrLabel)
			tempList[name] = attrLabel
			for j = 1, arrowNum do
    	        local arrowSprite = cc.Sprite:create("c_29.png")
    	        arrowSprite:setAnchorPoint(cc.p(0, 0.5))
    	        arrowSprite:setPosition(arrowBeginX + (j - 1) * arrowSize.width, point.y - idx * 40)
    	        arrowSprite:setScale(arrowScale)
    	        self.mInfosView:addChild(arrowSprite)
    	    end
		end
		table.insert(attrLabels, tempList)
	end

	--刷新
	self.mInfosView.refreshView = function (curLv, toLv)
		local attrDatas = self:getAttrDatas(curLv, toLv == curLv and curLv + 1 or toLv)
		for i, labels in ipairs(attrLabels) do
			for key, label in pairs(labels) do
				label:setString(attrDatas[i][key] or "")
			end
		end
	end 
end

--创建激活界面
function GodWeaponLayer:createActiveView()
	--容器
	local viewSize = self.mLvUpBgSize
	local posX, posY = self.mLvUpBgSprite:getPosition()
	self.mActiveView = ccui.Widget:create()
	self.mActiveView:setAnchorPoint(cc.p(0, 0))
	self.mActiveView:setPosition(posX, posY)
	self:addChild(self.mActiveView)

	--提示标签
	local tipLabel =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("神器尚未激活"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    tipLabel:setScale(0.7)
    tipLabel:setPosition(viewSize.width / 2, viewSize.height / 2 + 50)
   	self.mActiveView:addChild(tipLabel)

   	if self:isCanActive() then 
	    --激活按钮
		local activeBtn = ui.newButton({
	        normalImage = "c_7.png",
	        text = TR("激活"),
	        position    = cc.p(viewSize.width / 2, 150),
	        clickAction = function ()
	        	self:requestActive(self:getSelectedSlodId())
	        end
		})
		self.mActiveView:addChild(activeBtn)
	else
	 	--激活条件标签
	    local conditionLabel = ui.newLabel({
			text 		= string.format(TR("激活条件:装备进阶大师达到%d级,前去进阶吧"), self.mActiveNeedArtifactLv),
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 20,
		})
		conditionLabel:setPosition(cc.p(viewSize.width / 2, 200))
		self.mActiveView:addChild(conditionLabel)
	end
end

--创建升级界面
function GodWeaponLayer:createLvUpView()
	local slotInfo = self:getSelectedSlotInfo()
	local godWeaponInfo = slotInfo.Godweapon
	--升级次数
	local lvUpNum = godWeaponInfo.UpNum
	--当前等级
	local curLv = godWeaponInfo and godWeaponInfo.Lv or 0
	--当前等级基础经验
	local curLvBaseExp = self.mLvInfoDataModel.items[curLv].lvUpNeedExp
	--当前总经验
	local curTotalExp = godWeaponInfo.TotalExp
	--当前等级已有的经验
    local curLvExceedExp = godWeaponInfo.TotalExp - curLvBaseExp
    --是否满级
    local isFullLevel = curLv >= #self.mLvInfoDataModel.items and true or false
    --下一等级
    local nextLevel
    --升级所需经验
    local lvUpNeedExp
    --升级需要金币
    local lvNeedGold = 0
    if not isFullLevel then
		nextLevel = curLv + 1
		lvUpNeedExp = self.mLvInfoDataModel.items[nextLevel].lvUpNeedExp - curLvBaseExp
		lvNeedGold = self.mLvInfoDataModel.items[nextLevel].lvNeedGold or 0
	end

	--容器
	local viewSize = self.mLvUpBgSize
	local posX, posY = self.mLvUpBgSprite:getPosition()
	self.mLvUpView = ccui.Widget:create()
	self.mLvUpView:setAnchorPoint(cc.p(0, 0))
	self.mLvUpView:setPosition(posX, posY)
	self:addChild(self.mLvUpView)

	--属性标签
	local attrLabels = {}
	local attrDatas = self:getEquipAttrDatas(curLv, nextLevel)
	local attrOffestX = 120
	local attrNames = {"AP", "HP", "DEF"}
	local arrowNum = 2
	local arrowScale = 0.6
	local arrowSize = ui.getImageSize("c_29.png")
	arrowSize = cc.size(arrowSize.width * arrowScale - 10, arrowSize.height)
	local arrowBeginX = (viewSize.width - arrowSize.width * arrowNum) / 2 
	for i, point in ipairs({cc.p(viewSize.width / 2 - attrOffestX, 520), cc.p(viewSize.width / 2 + attrOffestX, 520)}) do
		local tempList = {}
		for idx, name in ipairs(attrNames) do
			local tempSprite = ui.newScale9Sprite("dz_4.png")
			tempSprite:setContentSize(cc.size(150, 30))
			tempSprite:setPosition(cc.p(point.x, point.y - idx * 40))
			self.mLvUpView:addChild(tempSprite)
			local attrLabel = ui.newLabel({
				text 		= attrDatas[i][name] or "",
				font 		= _FONT_PANGWA,
				needOutLine = true,
				size 		= 24,
			})
			attrLabel:setPosition(cc.p(point.x, point.y - idx * 40))
			self.mLvUpView:addChild(attrLabel)
			tempList[name] = attrLabel
			for j = 1, arrowNum do
    	        local arrowSprite = cc.Sprite:create("c_29.png")
    	        arrowSprite:setAnchorPoint(cc.p(0, 0.5))
    	        arrowSprite:setPosition(arrowBeginX + (j - 1) * arrowSize.width, point.y - idx * 40)
    	        arrowSprite:setScale(arrowScale)
    	        self.mLvUpView:addChild(arrowSprite)
    	    end
		end
		table.insert(attrLabels, tempList)
	end

	--分割线条
	local lineSprite = ui.newScale9Sprite("c_40.png")
	lineSprite:setContentSize(cc.size(400, 8))
	lineSprite:setPosition(cc.p(viewSize.width / 2, 350))
	self.mLvUpView:addChild(lineSprite)

	--当前等级标签
	local lvLabelOffestX = 100
	local curLvLabel = ui.newLabel({
		text 		= string.format(TR("等级%d"), curLv),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 20,
		color = cc.c3b(0xF5, 0xC5, 0x35),
	})
	curLvLabel:setPosition(viewSize.width / 2 - lvLabelOffestX, 325)
	self.mLvUpView:addChild(curLvLabel)

	--2个箭头
	for j = 1, arrowNum do
        local arrowSprite = cc.Sprite:create("c_29.png")
        arrowSprite:setAnchorPoint(cc.p(0, 0.5))
        arrowSprite:setPosition(arrowBeginX + (j - 1) * arrowSize.width, 325)
        arrowSprite:setScale(arrowScale)
        self.mLvUpView:addChild(arrowSprite)
   	end

	--下一等级标签
	local nextLvLabel = ui.newLabel({
		text 		= isFullLevel and "?" or string.format(TR("等级%d"), nextLevel),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		color = cc.c3b(0xF5, 0xC5, 0x35),
		size 		= 20,
	})
	nextLvLabel:setPosition(viewSize.width / 2 + lvLabelOffestX, 325)
	self.mLvUpView:addChild(nextLvLabel)

	--进度条背景图
	local progressBgSprite = ui.newSprite("xyzy_16.png")
	local progressBgSize = progressBgSprite:getContentSize()
	progressBgSprite:setScale(0.7)
	progressBgSprite:setPosition(viewSize.width / 2, 290)
	self.mLvUpView:addChild(progressBgSprite)

	--经验进度条
	local expProgress = ccui.LoadingBar:create("xyzy_17.png")
    expProgress:setPosition(cc.p(progressBgSize.width / 2, progressBgSize.height / 2))
    if not isFullLevel then 
    	expProgress:setPercent(curLvExceedExp / lvUpNeedExp * 100)
    else
    	expProgress:setPercent(100)
    end
    progressBgSprite:addChild(expProgress)

    --当前进度标签
    local text
    local lastLevelNeedExp = self.mLvInfoDataModel.items[#self.mLvInfoDataModel.items].lvUpNeedExp - self.mLvInfoDataModel.items[#self.mLvInfoDataModel.items - 1].lvUpNeedExp
    if isFullLevel then 
    	text = string.format("%d/%d", lastLevelNeedExp, lastLevelNeedExp)
    else
    	text = string.format("%d/%d", curLvExceedExp, lvUpNeedExp)
    end  
    local percentLabel = ui.newLabel({
        text        = text,
        font        = _FONT_PANGWA,
        size        = 22,
        needOutLine = true,
    })
    percentLabel:setPosition(cc.p(progressBgSize.width / 2, progressBgSize.height / 2))
    progressBgSprite:addChild(percentLabel)

    --经验暴击倍数提示
   	local lvUpTimes = self:getLvUpTimes(lvUpNum)
	local lvUpTimesLabel = ui.newLabel({
		text 		= lvUpTimes > 1 and string.format(TR("本次升级可获得%s%d倍%s暴击经验"), "{FBFE00}", lvUpTimes, "{FFFFFF}") or TR("本次升级为原始经验"),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 20,
	})
	lvUpTimesLabel:setPosition(cc.p(viewSize.width / 2, 260))
	self.mLvUpView:addChild(lvUpTimesLabel)

	--消耗标签
	local comsumeLabel = ui.newLabel({
		text 		= TR("消耗"),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 20,
	})
	comsumeLabel:setPosition(cc.p(35, 220))
	self.mLvUpView:addChild(comsumeLabel)

	--4个添加按钮
	local addBtnOffestX = 85
	local addBtnBeginX = 70
	local addBtns = {}
	for i = 1, self.mMaxConsumeNum do 
		local addBtn 
	    addBtn = require("Common.CardNode").new({
	    	isBigCard = false,
	        isTouchEnabled = true,
	        onClickCallback = function(cardNode)
	        	if isFullLevel then
                	ui.showFlashView{text = TR("已满级")} 
                	return  
            	end
	            self.mParent:addChild(require("Equipment.GodWeaponEquipSelectLayer").new({
	            	selectedDatas = self.mConsumeDatas,
		            callback = function(comsumeData)
		                addBtn:setEquipment({EquipModelId = comsumeData.EquipModelId}, {CardShowAttr.eBorder})
		                self.mConsumeDatas[i] = comsumeData
		                self:refreshChidViews()
		        	end
	        	}))
	        end
	    })
	    addBtn:setAnchorPoint(cc.p(0, 0.5))
	    addBtn:setScale(0.8)
	    addBtn:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
	    addBtn:setPosition(addBtnBeginX + (i - 1) * addBtnOffestX , 200)
	    self.mLvUpView:addChild(addBtn)
	    addBtns[i] = addBtn
	end

	--消耗金币
	local goldNeedLabel = ui.newLabel({
        text = string.format(TR("{%s}消耗%s"), getDaibiImage(ResourcetypeSub.eGold), NumberToBigUnit(lvNeedGold)),
        size = 28,
        color = ColorList.ccWhite,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER
    })
    goldNeedLabel:setScale(0.8)
    goldNeedLabel:setPosition(cc.p(viewSize.width / 2, 140))
    self.mLvUpView:addChild(goldNeedLabel)

	--自动放入按钮
    local autoPlaceBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("自动放入"),
        needOutLine = true,
        position = cc.p(78, 70),
        clickAction = function()
        	if isFullLevel then
                ui.showFlashView{text = TR("已满级")} 
                return  
            end
        	local leftNum = self.mMaxConsumeNum - table.nums(self.mConsumeDatas)
        	if leftNum < 1 then 
        		ui.showFlashView{text = TR("可放入的装备数量已满")}
        		return 
        	end
        	local autoComsumeDatas = self:getAutoComsumeDatas()
        	if #autoComsumeDatas < 1 then
        		ui.showFlashView{text = TR("没有多余的装备了")} 
        		return 
        	end
    		for i = 1, self.mMaxConsumeNum do
    			if not self.mConsumeDatas[i] and #autoComsumeDatas > 0 then 
      				self.mConsumeDatas[i] = autoComsumeDatas[1]
      				table.remove(autoComsumeDatas, 1)
      			end
      		end
      		for i, addBtn in ipairs(addBtns) do
      			if self.mConsumeDatas[i] then 
      				addBtn:setEquipment({EquipModelId = self.mConsumeDatas[i].EquipModelId}, {CardShowAttr.eBorder})
      			end
      		end
      		self:refreshChidViews()
        end
    })
    autoPlaceBtn:setScale(0.85)
    self.mLvUpView:addChild(autoPlaceBtn)

	--升级按钮
    local lvUpBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("升级"),
        needOutLine = true,
        position = cc.p(viewSize.width / 2, 70),
        clickAction = function()
        	if isFullLevel then
                ui.showFlashView{text = TR("已满级")} 
                return  
            end
            if table.nums(self.mConsumeDatas) < 1 then 
                ui.showFlashView{text = TR("请选择消耗装备")} 
                return 
            end
            if lvNeedGold > NetworkResData:getPlayerAttr(ResourcetypeSub.eGold) then 
                ui.showFlashView{text = TR("金币不足")} 
                return 
            end
            --检测是否有主角套装
            local isHavaLeadEquip = false
            for i, consumeData in pairs(self.mConsumeDatas) do
            	if self.mEquipDataModel.items[consumeData.EquipModelId].ifLead == 1 then 
            		isHavaLeadEquip = true
            		break
            	end
            end
            if isHavaLeadEquip then
	            local messageBox = require("Common.MessageBoxLayer").new({
	                bgImage          = "c_43.png",
	                closeBtnImage    = "c_15.png",
	                title            = TR("提示"),
	                rightBtnTitle    = TR("确定"),
	                leftBtnTitle     = TR("取消"),
	                leftBtnCallback  = function(target)
	                    target:removeFromParent()
	                end,
	                rightBtnCallback = function(target)
	                	target:removeFromParent()
	                   	self:requestLvUp(self:getSelectedSlodId(), self.mConsumeDatas)
	                end,
	                content = TR("消耗装备中含有主角套装,是否继续升级?"),
	            })
	            self.mParent:addChild(messageBox)
		    else
            	self:requestLvUp(self:getSelectedSlodId(), self.mConsumeDatas)
            end
        end
    })
    lvUpBtn:setScale(0.85)
    self.mLvUpView:addChild(lvUpBtn)

	-- Thần Khí Tối Đa
    local lvUpMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("Tối Đa"),
        needOutLine = true,
        position = cc.p(viewSize.width - 78, 70),
        clickAction = function()
            if isFullLevel then
                ui.showFlashView{text = TR("已满级")}
                return
            end
            self:requestLvUpMax(self:getSelectedSlodId())
        end
    })
    lvUpMaxBtn:setScale(0.85)
    self.mLvUpView:addChild(lvUpMaxBtn)

    --刷新
    self.mLvUpView.refreshView = function (exp, curLv, toLv)
    	if toLv >= #self.mLvInfoDataModel.items then 
            expProgress:setPercent(100)
            percentLabel:setString(string.format("%d/%d", lastLevelNeedExp, lastLevelNeedExp))
            nextLvLabel:setString(string.format(TR("等级%d"), toLv))
        else
          	local curLevelNeedExp = self.mLvInfoDataModel.items[toLv].lvUpNeedExp
          	local nextLevelNeedExp = self.mLvInfoDataModel.items[toLv + 1].lvUpNeedExp
          	local exceedExp = exp - curLevelNeedExp
          	local lvUpNeedExp = nextLevelNeedExp - curLevelNeedExp
            expProgress:setPercent(exceedExp / lvUpNeedExp * 100)
            percentLabel:setString(string.format("%d/%d", exceedExp, lvUpNeedExp))
            nextLvLabel:setString(string.format(TR("等级%d"), toLv + 1))
        end
        local attrDatas = self:getEquipAttrDatas(curLv, toLv == curLv and curLv + 1 or toLv)
		for i, labels in ipairs(attrLabels) do
			for key, label in pairs(labels) do
				label:setString(attrDatas[i][key] or "")
			end
		end
    end
end

--刷新子界面
function GodWeaponLayer:refreshChidViews()
	local slotInfo = self:getSelectedSlotInfo()
	local godWeaponInfo = slotInfo.Godweapon
	local curLv = slotInfo.Godweapon.Lv
	local lvUpNum = slotInfo.Godweapon.UpNum
	local curTotalExp = slotInfo.Godweapon.TotalExp
	local exp = 0
	for i, consumData in pairs(self.mConsumeDatas) do
		exp = exp + self.mEquipGetExpDataModel.items[consumData.EquipModelId].expMin
	end
	local times = self:getLvUpTimes(lvUpNum)
	exp = exp * times
	exp = exp + curTotalExp 
	local toLv = self:getExpToLevel(exp)
	self.mInfosView.refreshView(curLv, toLv)
	self.mLvUpView.refreshView(exp, curLv, toLv)
end

--删除子界面
function GodWeaponLayer:removeChildViews()
	if self.mActiveView then 
		self.mActiveView:removeFromParent()
		self.mActiveView = nil
	end
	if self.mInfosView then 
		self.mInfosView:removeFromParent()
		self.mInfosView = nil
	end
	if self.mLvUpView then 
		self.mLvUpView:removeFromParent()
		self.mLvUpView = nil
	end
end

--创建子界面
function GodWeaponLayer:createChildViews()
	self:createInfosView()
	if self:isSelectedSlotActived() then 
		self:createLvUpView()
	else
		self:createActiveView()
	end
end

--播放升级成功特效
function GodWeaponLayer:playLvUpEffect(operateType)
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
        position = cc.p(400, 320),
        endRelease = true,
        endListener = function()
            if self.mLockLayer then
                self.mLockLayer:removeFromParent()
                self.mLockLayer = nil
            end
        end
    })
end

--请求信息
function GodWeaponLayer:requestGetInfo(slotId)
	LoadingWait:begin()
    HttpRequest("Godweapon", "GetInfo", {slotId}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	--更新数据
        	local slotInfo = self:getSelectedSlotInfo()
        	slotInfo.Godweapon = retVal.Value
        	--刷新界面
        	self:createChildViews()
        end
    end)	
end

--请求激活
function GodWeaponLayer:requestActive(slotId)
	LoadingWait:begin()
    HttpRequest("Godweapon", "Active", {slotId}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	ui.showFlashView{text = TR("激活成功")}
        	--更新数据
        	local slotInfo = self:getSelectedSlotInfo()
        	slotInfo.Godweapon = retVal.Value
        	--刷新界面
        	self:removeChildViews()
        	self:createChildViews()
        	Notification:postNotification(EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
        end
    end)
end

function GodWeaponLayer:onLvUpSuccess(oldLv, retVal)
    if oldLv ~= retVal.Value.Lv then
        self:playLvUpEffect()
    end
    local slotInfo = self:getSelectedSlotInfo()
    slotInfo.Godweapon = retVal.Value
    -- Universal Stack: HttpClient already applied Avatar.EquipInfo (Num decrement / Num<=0 delete)
    self.mConsumeDatas = {}
    self:removeChildViews()
    self:createChildViews()
    self.mParent:loadPlayerAttrs()
end

--请求升级
function GodWeaponLayer:requestLvUp(slotId)
	local consumeIds = {}	
	for i, consumeData in pairs(self.mConsumeDatas) do
		table.insert(consumeIds, consumeData.Id)
	end
	local oldLv = self:getSelectedSlotInfo().Godweapon.Lv
	LoadingWait:begin()
    HttpRequest("Godweapon", "LvUp", {slotId, consumeIds}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onLvUpSuccess(oldLv, retVal)
        end
    end)
end

-- Thần Khí Tối Đa
function GodWeaponLayer:requestLvUpMax(slotId)
	local oldLv = self:getSelectedSlotInfo().Godweapon.Lv
	LoadingWait:begin()
    HttpRequest("Godweapon", "LvUpMax", {slotId}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onLvUpSuccess(oldLv, retVal)
        end
    end)
end

return GodWeaponLayer