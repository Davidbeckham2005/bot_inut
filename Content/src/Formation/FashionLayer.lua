--[[
	文件名：FashionLayer.lua
	描述：时装页面
	创建人：shuaixitao
	创建时间：2016.01.22
--]]

local FashionLayer = class("FashionLayer", function(params)
	local layer 
	layer = require("Common.ModalColorLayer").new({
        bgImage = "sz_14.jpg",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        returnAction = function()
            if params.callback then
                params.callback()
            end
  			layer:removeFromParent()
        end
    })
   return layer
end)

--[[ 参数说明
	params:{
		Id: 待操作的角色实体ID[目前只支持主角时装]
		callback: 回调操作,可能用于关闭或者更换时装后的通知
	}
--]]
function FashionLayer:ctor(params)
	self.mSelectCard = 0
	self.mCallback = params.callback
	--加载已有的道具数据
	self:loadGoodsData()
	-- 当前时装数据
	self.mFashionData = nil
	-- 主角属性数据
	self.mHeroData = NetworkResData:getMainSlotInfo()
	--创建标题区
	self:createTitle()
	-- 创建时装展示区
	self:createFashionView()
	-- 创建人物形象
	self:createHeroFashion()
	-- 创建技能介绍弹窗对象
	self:createSkillInfo()
	--创建按钮事件
	self:createButtonEvent()
	--属性显示区
	self:createAttributView()

	--根据数据初始化页面
	self:initUi()
end

function FashionLayer:createTitle()
	local bgTitle = cc.Sprite:create("sz_15.png")
	bgTitle:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2  + 260))
	self.mBgSprite:addChild(bgTitle)

	local bgTitleSize = bgTitle:getContentSize()
	local label = ui.newLabel({
		text = TR("直灵"),
		size = 22,
		--font = _FONT_PANGWA,
		color = ColorList.ccGold,
		--needOutLine = true
	})
	label:setPosition(cc.p(bgTitleSize.width / 2, 30))
	bgTitle:addChild(label)

	local label2 = ui.newLabel({
		text = TR("预览中"),
		size = 18,
		--font = _FONT_PANGWA,
		color = ColorList.ccGreen,
		--needOutLine = true
	})
	label2:setAnchorPoint(cc.p(0, 0.5))
	label2:setPosition(cc.p(bgTitleSize.width / 2 + label:getContentSize().width / 2 + 12, 29))
	bgTitle:addChild(label2)

	function bgTitle.update(bgTitle, params)
		local tempStr = ""
		if params.name then 
			label:setString(params.name)
		end
		if not params.status then 
			tempStr = ""
		else
			if params.status == 0 then
				tempStr = TR("预览中")
			elseif params.status == 1 then 
				tempStr = TR("已穿戴")
			end
		end
		label2:setString(tempStr)
		local nameW = label:getContentSize().width or 0
		local statusW = (tempStr ~= "" and (label2:getContentSize().width or 0)) or 0
		local gap = (statusW > 0) and 12 or 0
		local totalW = nameW + gap + statusW
		local maxW = bgTitleSize.width - 32
		local scale = (totalW > maxW and totalW > 0) and (maxW / totalW) or 1
		label:setScale(scale)
		label2:setScale(scale)
		local scaledNameW = nameW * scale
		local scaledTotalW = totalW * scale
		local startX = (bgTitleSize.width - scaledTotalW) * 0.5
		label:setPosition(cc.p(startX + scaledNameW * 0.5, 30))
		label2:setPosition(cc.p(startX + scaledNameW + gap * scale, 29))
	end
	-- 标题栏状态对象
	self.title = bgTitle
end

function FashionLayer:createSkillInfo()
	local bgSkill = cc.Sprite:create("sz_11.png")
	self.mBgSprite:addChild(bgSkill)
	bgSkill:setVisible(false)
	self.skill = bgSkill

	local function reset(position)
		bgSkill:removeAllChildren()
		bgSkill:setVisible(true)
		bgSkill:setPosition(position)
	end

	local function setIcon(name)
		local icon = cc.Sprite:create(name)
		icon:setPosition(cc.p(60, 190))
		bgSkill:addChild(icon)
	end

	local function setTitle(title)
		local label = ui.newLabel({
			text = title,
			size = 23,
			color = ColorList.ccBlack,
		})
		label:setAnchorPoint(cc.p(0,0.5))
		label:setPosition(cc.p(100,190))
		bgSkill:addChild(label)
	end

	local function setContent(content)
		local label = ui.newLabel({
			text = content,
			size = 21,
			color = ColorList.ccBlack,
			dimensions = cc.size(230,0)
		})
		label:setAnchorPoint(cc.p(0,1))
		label:setPosition(cc.p(30,160))
		bgSkill:addChild(label)
	end

	function bgSkill.showNormalAttack(bgSkill)
		 reset(cc.p(self.mBgSize.width  * 0.2 + 30, self.mBgSize.height/2 + 142))
		 setIcon("c_97.png")

		 local attack
		 if self.mFashionData then
		 	attack = AttackModel.items[self.mFashionData.NAID]
		 else
		 	local heroModel = HeroModel.items[self.mHeroData.HeroModelId]
		 	attack = AttackModel.items[heroModel.NAID]
		end
		if attack then 
	 		setTitle(attack.name)
	 		setContent(attack.intro)
	 	end
	end

	function bgSkill.showSkillAttack(bgSkill)
		reset(cc.p(self.mBgSize.width  * 0.2 + 30, self.mBgSize.height/2 + 30))
		setIcon("c_98.png")
		local attack
		if self.mFashionData then 
			attack = AttackModel.items[self.mFashionData.RAID]
		else
			local heroModel = HeroModel.items[self.mHeroData.HeroModelId]
		 	attack = AttackModel.items[heroModel.RAID]
		end
		if attack then
			setTitle(attack.name)
			setContent(attack.intro)
		end
	end

    -- 添加一层监听层
    local layer = cc.Layer:create()
    self.mBgSprite:addChild(layer, 1)
	local listener = cc.EventListenerTouchOneByOne:create()
    listener:setSwallowTouches(false)
    listener:registerScriptHandler(function()
    	return true
    end, cc.Handler.EVENT_TOUCH_BEGAN)
    listener:registerScriptHandler(function()
    	self.skill:setVisible(false)
    end, cc.Handler.EVENT_TOUCH_ENDED)
    local dispatcher = layer:getEventDispatcher()
    dispatcher:addEventListenerWithSceneGraphPriority(listener, layer)
end

function FashionLayer:createButtonEvent()
	--加成总览
	local btnAttriView = ui.newButton({
		normalImage = "sz_46.png",
        position = cc.p(50, self.mBgSize.height * 0.3),
        clickAction = function()
        	local layer = require("Formation.FashionAttributeLayer").new()
        	self:addChild(layer)
    	end
	})
	btnAttriView:setAnchorPoint(cc.p(0, 0.5))
	self.mBgSprite:addChild(btnAttriView)
	--分解
	local btnResolve = ui.newButton({
		normalImage = "c_7.png",
        text = TR("分解"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mBgSize.width / 2 - 40, self.mBgSize.height * 0.3),
        clickAction = function()
        	if self.mSelectCard == 0 then 
        		ui.showFlashView({text = TR("直灵不能分解哦")}) 
        		return 
        	end
        	if NetworkResData:getHeroFashionCountByModelId(self.mSelectCard) < 2 then 
        		ui.showFlashView({text = TR("拥有多余时装才能分解哦")}) 
        		return 
        	end
        	local layer = require("Formation.FashionResolveLayer").new({
        			callback = function()
        				self:requsetResolveFashion()
        			end,
        			fashionModelId = self.mSelectCard,
        			})
        	self:addChild(layer)
   		end
	})
	self.mBgSprite:addChild(btnResolve)

	local btnView = ui.newButton({
		normalImage = "c_7.png",
        text = TR("时装进阶"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mBgSize.width / 2 - 220, self.mBgSize.height * 0.3),
        clickAction = function()
        	if self.mSelectCard == 0 then 
        		ui.showFlashView({text = TR("直灵不能进阶哦")}) 
        		return 
        	end --选择是玩家默认形象则直接返回
			if not NetworkResData:getHeroFashionStepModel(self.mSelectCard) then
				ui.showFlashView({text = TR("你需要先获取该时装才能进阶哦")})
				return
			end
        	local layer = require("Formation.FashionStepUpLayer").new({
        			callback = function()
        				self:loadGoodsData()
        				self:refreshView()
        			end,
        			fashionModel = NetworkResData:getHeroFashionStepModel(self.mSelectCard)})
        	self:addChild(layer)
    	end
	})
	self.mBgSprite:addChild(btnView)

	local btnChange = ui.newButton({
		normalImage = "c_7.png",
        text = TR("装备"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mBgSize.width / 2 + 140, self.mBgSize.height * 0.3),
        clickAction = function() 
        	local modelId = NetworkResData:getMainSlotInfo().HeroModelId
        	local quality = HeroModel.items[modelId].quality
        	if quality < 10 then
        		ui.showFlashView({parent = self, text = TR("主角需要升紫以后才能换装")})
        		return 
        	end
        	self:requestSaveFashion()
    	end
	})
	self.mBgSprite:addChild(btnChange)


	local iconNode = cc.Node:create()
	self.mBgSprite:addChild(iconNode)

	local icon1, icon2 = self:getIcons()
	-- 时装普攻介绍
	local btnNormal = ui.newButton({
		normalImage = "c_4.png",
        position = cc.p(self.mBgSize.width * 0.1 - 30, self.mBgSize.height / 2 + 150),
        clickAction = function()
        	self.skill:showNormalAttack()
    	end
	})
	iconNode:addChild(btnNormal)
	local normalIcon = cc.Sprite:create(icon1)
	normalIcon:setPosition(cc.p(0,0)) 
	btnNormal:getExtendNode2():addChild(normalIcon)

	-- 时装技攻介绍
	local btnSkill = ui.newButton({
		normalImage = "c_5.png",
        position = cc.p(self.mBgSize.width  * 0.1 - 30, self.mBgSize.height /2 + 30),
        clickAction = function()
        	self.skill:showSkillAttack()
    	end
	})
	iconNode:addChild(btnSkill)
	local skillIcon = cc.Sprite:create(icon2)
	skillIcon:setPosition(cc.p(0,0)) 
	btnSkill:getExtendNode2():addChild(skillIcon)
	
	function iconNode.update(iconNode)
		local icon1, icon2 = self:getIcons()
		normalIcon:setTexture(icon1)
		skillIcon:setTexture(icon2)
	end
 	-- 图标对象
	self.icons = iconNode
end

function FashionLayer:createHeroFashion()

	local person = cc.Node:create()
	person:setPosition(cc.p(1136 / 2 - 40, 360))
	self.mBgSprite:addChild(person)

	function person.update(person, data)
		person:removeAllChildren()
		local card = require("Common.CardNode").new({isBigCard = true, isTouchEnabled = false})
		if data then 
			card:setHero({HeroModelId = data.modelId, Num = 1},{})
		else
			card:setHeroFashion({HeroFashionModelId = self.mFashionData.modelId, Num = 1},{})
		end
	    card:setPosition(cc.p(0, 0))
	    person:addChild(card)
	end
	
    self.fashion = person
end

function FashionLayer:createFashionView()
	self.mFashionCardList = {}

	local bgView = ui.newScale9Sprite("sz_12.png")
	bgView:setPreferredSize(cc.size(267,530))
	bgView:setPosition(cc.p(self.mBgSize.width * 0.85, self.mBgSize.height/2))
	self.mBgSprite:addChild(bgView)

	local bgSize = bgView:getContentSize()
	local bgTitle = cc.Sprite:create("c_20.png")
	bgTitle:setPosition(cc.p(bgSize.width/2, bgSize.height * 0.92))
	bgView:addChild(bgTitle)

	local label = ui.newLabel({
		text 		=  TR("时装一览"),
		size 		= 22,
		font 		= _FONT_PANGWA,
		needOutLine = true,
	})
	label:setPosition(cc.p(80,15))
	bgTitle:addChild(label)

	--创建原人物形象
	local heroModel = HeroModel.items[self.mHeroData.HeroModelId]
	local card = createCardNode({
        modelId = heroModel.ID,
        isTouch = true,
    	callFunc = function()
    		self:setSelectFashion(0, self.mHeroData)
    	end,
        cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder},
	})
	card:setPosition(cc.p(bgSize.width/2, bgSize.height * 0.79))
	bgView:addChild(card)
	card.value = 0
	self.mFashionCardList[#self.mFashionCardList + 1] = card
	-----

	local listView = ccui.ListView:create()
	listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setBounceEnabled(true)
	listView:setClippingEnabled(true)
	listView:setContentSize(cc.size(bgSize.width * 0.95, 256))
	listView:setAnchorPoint(cc.p(0.5, 0))
	listView:setPosition(cc.p(bgSize.width / 2, 78))
	bgView:addChild(listView)

	local modelList = {}
	for k, v in pairs(FashionModel.items) do 
		modelList[#modelList + 1] = v
	end
	table.sort(modelList, function(a,b)
		return a.modelId < b.modelId 
	end)
	
	local index = 0
	local cellCount = math.ceil(FashionModel.items_count / 2)
	for k = 1, cellCount do
		local layout = ccui.Layout:create()
		layout:setContentSize(cc.size(bgSize.width * 0.95, 156))
		listView:pushBackCustomItem(layout)
		for i = 1, 2 do
			index = 2 * (k-1) + i
			if index > FashionModel.items_count then
				return	
			else
				local v = modelList[index]
				local card
				card = createCardNode({
					resourceTypeSub = v.typeID,
			        modelId = v.modelId,
			        isTouch = true,
		        	callFunc = function()
		        		self:setSelectFashion(v.modelId, v)
		        	end,
			        cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder},
				})
				card:setPosition(cc.p(70 + (i - 1) * 120, 102))
				layout:addChild(card)
				card.value = v.modelId
				--小红点
				local redDot = ui.createBubble({
					hintStr = "",
        			needFlash = true,
   				})
   				card.redDot = redDot
   				card.redDot:setLocalZOrder(1) --总是显示在最上面
   				card.redDot:setAnchorPoint(cc.p(0.5, 0.5))
   				card.redDot:setPosition(cc.p(card:getContentSize().width, card:getContentSize().height))
   				card.redDot:setVisible(false)
   				card:addChild(redDot)
   				--进阶等级
   				local fashionModel = NetworkResData:getHeroFashionStepModel(v.modelId)
   				local lvLabel = ui.newLabel({
            		text = fashionModel and fashionModel.Step and "LV"..tostring(fashionModel.Step) or "LV0",
		            size = 15 ,
		            color = ColorList.ccGreen,
		            align = TEXT_ALIGN_LEFT,
		            needOutLine = true,
		       		})
   				lvLabel:setAnchorPoint(cc.p(0, 1))
		    	lvLabel:setPosition(cc.p(0, card:getContentSize().height))
		    	lvLabel:setLocalZOrder(1)
		    	card.lvLabel = lvLabel
		    	card:addChild(lvLabel)
		    	--相同时装数量
		    	local num = NetworkResData:getHeroFashionCountByModelId(v.modelId)
   				local numLabel = ui.newLabel({
            		text = tostring(num),
		            size = 15 ,
		            color = ColorList.ccGold,
		            align = TEXT_ALIGN_RIGHT,
		            needOutLine = true,
		       		})
   				numLabel:setAnchorPoint(cc.p(1, 0))
		    	numLabel:setPosition(cc.p(card:getContentSize().width - 7, 3))
		    	numLabel:setLocalZOrder(1)
		    	card.numLabel = numLabel
		    	card:addChild(numLabel)
				local entity = self:getFashionEntityId(v.modelId)
				if not entity then 
					card:setGray(true)
				end
				self.mFashionCardList[#self.mFashionCardList + 1] = card
			end		
		end
	end
	--添加套装查看按钮
	local btnView = ui.newButton({
		normalImage = "c_7.png",
        text = TR("套装查看"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        clickAction = function()
        	local layer = require("Formation.FashionGroupLayer").new()
        	self:addChild(layer)
    	end
	})
	btnView:setPosition(bgView:getContentSize().width / 2, btnView:getContentSize().height / 2 + 10)
	bgView:addChild(btnView)
end

-- 刷新界面
function FashionLayer:refreshView()
	for i = 1, #self.mFashionCardList do 
		local card = self.mFashionCardList[i]
		--更新等级
		if card.lvLabel and not tolua.isnull(card.lvLabel) then 
			local fashionModel = NetworkResData:getHeroFashionStepModel(card.value)
			card.lvLabel:setString(fashionModel and fashionModel.Step and "LV"..tostring(fashionModel.Step) or "LV0")
		end
		--更新数量
		if card.numLabel and not tolua.isnull(card.numLabel) then
			if NetworkResData:getHeroFashionCountByModelId(card.value) > 1 then 
				card.numLabel:setString(tostring(NetworkResData:getHeroFashionCountByModelId(card.value)))
			else
				card.numLabel:setString(TR(""))
			end
		end	
		--更新小红点
		if card.redDot and not tolua.isnull(card.redDot) then 
			if self:checkCanStep(card.value) then 
				card.redDot:setVisible(true)
			else
				card.redDot:setVisible(false)
			end
		end			
	end
end

--检测是否可进阶 
function FashionLayer:checkCanStep(fashionModelId)
    local goodsConsumeData = {}
    local fashionModel = NetworkResData:getHeroFashionStepModel(fashionModelId)
    --没有时装
    if not fashionModel then return false end
    local stepTable = fashionModelId and FashionStepRelation and FashionStepRelation.items and FashionStepRelation.items[fashionModelId]
    if type(stepTable) ~= "table" then return false end
    local maxLevel = table.maxn(stepTable)
    --等级已经最大
    if not fashionModel.Step or fashionModel.Step >= maxLevel then return false end
    local relationModel = stepTable[fashionModel.Step]
    if not relationModel or type(relationModel.stepUpUse) ~= "string" or relationModel.stepUpUse == "" then
        return false
    end
    --加载消耗物品数据
    local pointStrList = string.split(relationModel.stepUpUse, "||")
    if type(pointStrList) == "table" then
        for i = 1, table.maxn(pointStrList) do
            local itemStr = string.split(pointStrList[i], ",")
            if type(itemStr) == "table" and table.maxn(itemStr) == 3 then
               table.insert(goodsConsumeData, {resourceTypeSub = tonumber(itemStr[1]), modelId = tonumber(itemStr[2]),num = tonumber(itemStr[3])})
            end
        end
    end
    --检测消耗道具是否充足
    return (self:checkGoodsEnough(goodsConsumeData))
end

--加载玩家道具数据
function FashionLayer:loadGoodsData()
    self.mGoodsData = {}
    local goodsData = NetworkResData:getGoodsList(false)
    for i, v in pairs(goodsData["Props"]) do
        if not self.mGoodsData[v.GoodsModelId] then 
            self.mGoodsData[v.GoodsModelId] = v.Num
        else
            self.mGoodsData[v.GoodsModelId] = self.mGoodsData[v.GoodsModelId] + v.Num
        end
    end
end

--检测进阶消耗品是否充足
function FashionLayer:checkGoodsEnough(goodsConsumeData)
    local isEnough = true
    for i,v in ipairs(goodsConsumeData) do
         --钻石
        if v.resourceTypeSub == ResourcetypeSub.eDiamond  then 
            if v.num > NetworkResData:getPlayerInfo().Diamond then 
                isEnough = false
                return isEnough, TR("钻石不足")
            end
        --金币
        elseif v.resourceTypeSub == ResourcetypeSub.eGold then 
            if v.num > NetworkResData:getPlayerInfo().Gold then 
                isEnough = false
                return isEnough, TR("金币不足")
            end
        --道具
        else
            if not self.mGoodsData[v.modelId] or v.num > self.mGoodsData[v.modelId] then 
                local goodsModel =  GoodsModel.items[v.modelId]
                isEnough = false
                return isEnough, goodsModel and goodsModel.name..TR("不足") or ""
            end
        end
    end
    return isEnough
end


--设置已装备了的时装
function FashionLayer:setEquipedFashion()
	local fashionModelId = NetworkResData:getPlayerInfo().FashionModelId
	for i = 1, #self.mFashionCardList do 
		local card = self.mFashionCardList[i]
		if card.equipEffect and not tolua.isnull(card.equipEffect) then 
				card.equipEffect:removeFromParent()
				card.equipEffect = nil
		end
		if card.value == fashionModelId then 
			card.equipEffect = ui.newEffect({
            	parent = card,
                effectName = "effect_ui_dapeikuang_tishi",
                position = cc.p(card:getContentSize().width / 2, card:getContentSize().height / 2),
                loop = true,
                endRelease = true,
            })		
		end
	end
end

function FashionLayer:setSelectFashion(selCardId, data)
	self.mSelectCard = selCardId
	if selCardId == 0 then --原主角形象
		self.mFashionData = nil
		self.title:update({name = TR("直灵")})
		self.fashion:update({modelId = self.mHeroData.HeroModelId})
	else
		self.mFashionData = data
		-- 标题更新
		local dressId = NetworkResData:getPlayerInfo().FashionModelId
		local st = data.modelId == dressId and 1 or 0
		self.title:update({name = data.name, status = st})
		-- 更新时装形象展示
		self.fashion:update()
	end
	-- 属性描述更新
	self.attribut:update()
    -- 更新对象的技能图标
	self.icons:update()
	-- 更新选中状态
	self:updateSelectStatus()
end

function FashionLayer:updateSelectStatus()
	for i = 1, #self.mFashionCardList do 
		local card = self.mFashionCardList[i]
		if card.effect and not tolua.isnull(card.effect) then 
			card.effect:removeFromParent()
			card.effect = nil
		end
		if card.value == self.mSelectCard then
			local effect = cc.Sprite:create("c_34.png")
			effect:setPosition(cc.p(45,45))			
			card:addChild(effect)
			card.effect = effect
		end
	end
end

function FashionLayer:createAttributView()
	local bgView = cc.Sprite:create("sz_13.png")
	bgView:setPosition(cc.p(self.mBgSize.width * 0.5 - 38, self.mBgSize.height / 2 - 230))
	self.mBgSprite:addChild(bgView)

	local bgSize = bgView:getContentSize()

	local bgTitle = cc.Sprite:create("c_20.png")
	bgTitle:setPosition(cc.p(bgSize.width/2, bgSize.height * 0.78))
	bgView:addChild(bgTitle)

	local label = ui.newLabel({
		text =  TR("基础属性"),
		size = 22,
		--font = _FONT_PANGWA,
        --needOutLine = true,
	})
	label:setPosition(cc.p(80,20))
	bgTitle:addChild(label)

	local attribut = {
	}
	--最多只有3个属性
	local titleInfo = {
		[1] = {text = "", size = 19, x = 24, y = 72, font = _FONT_PANGWA, needOutLine = true},
		[2] = {text = "", size = 19, x = 190, y = 72, font = _FONT_PANGWA, needOutLine = true},
		[3] = {text = "", size = 19, x = 356, y = 72, font = _FONT_PANGWA, needOutLine = true},
	}
	for i = 1, #titleInfo do
		local v =  titleInfo[i]
		local attrNameLabel = ui.newLabel(v)
		attrNameLabel:setAnchorPoint(cc.p(0, 0.5))
		bgView:addChild(attrNameLabel)

		local labelValue = ui.newLabel({
			text = "0",
			color = ColorList.ccGreen,
			size = 19,
			x = v.x + 40,
			y = v.y,
		})
		labelValue:setAnchorPoint(cc.p(0, 0.5))
		bgView:addChild(labelValue)
		table.insert(attribut, {name = attrNameLabel, value = labelValue})
	end

	local lblDescribe = ui.newLabel({
		text = "",
		size = 19,
		dimensions = cc.size(500, 0)
	})
	lblDescribe:setAnchorPoint(cc.p(0,1))
	lblDescribe:setPosition(cc.p(20,55))
	bgView:addChild(lblDescribe)

	local function setDescribe(content)
		lblDescribe:setString(content)
	end

	function attribut.update(attribut)
		if self.mFashionData then 
			local t = string.split(self.mFashionData.attrStr, ",")
			local index = 1
			for k,v in pairs(t) do 
				local ts = string.split(v,"|")
				if #ts == 2 and self.attribut[index] then
					self.attribut[index].name:setString(FightattrName[tonumber(ts[1])] or "")
					self.attribut[index].value:setString("+"..ts[2])
					index = index + 1
				end
			end

			local activeCount = index - 1
			for i = index, #self.attribut do
				if self.attribut[i] then
					self.attribut[i].name:setString("")
					self.attribut[i].value:setString("")
				end
			end

			if activeCount > 0 then
				local valGap = 5
				local pairGap = 16
				local totalW = 0
				local pairWidths = {}
				for i = 1, activeCount do
					local nw = self.attribut[i].name:getContentSize().width or 0
					local vw = self.attribut[i].value:getContentSize().width or 0
					pairWidths[i] = { nw = nw, vw = vw, w = nw + valGap + vw }
					totalW = totalW + pairWidths[i].w
				end
				totalW = totalW + pairGap * math.max(0, activeCount - 1)
				local maxW = bgSize.width - 36
				local scale = (totalW > maxW and totalW > 0) and (maxW / totalW) or 1
				local scaledTotalW = totalW * scale
				local curX = (bgSize.width - scaledTotalW) * 0.5
				for i = 1, activeCount do
					local item = self.attribut[i]
					item.name:setScale(scale)
					item.value:setScale(scale)
					item.name:setPosition(cc.p(curX, 72))
					item.value:setPosition(cc.p(curX + (pairWidths[i].nw + valGap) * scale, 72))
					curX = curX + (pairWidths[i].w + pairGap) * scale
				end
			end
			setDescribe(self.mFashionData.description)
		else
			for i, v in ipairs(attribut) do
				v.name:setString("")
				v.value:setString("")
			end
			setDescribe("")
		end
	end
	self.attribut = attribut
end

function FashionLayer:getFashionEntityId(modelId)
	local fashionList = NetworkResData:getHeroFashionList()
	local index 
	for k, v in pairs(fashionList) do
		if v.FashionModelId == modelId then 
			index = k
			if v.Step > 0 then 
				return v.Id
			end
		end
	end
	return index and fashionList[index].Id
end

function FashionLayer:getIcons()
	local icon1 = "sz_20.png"
	local icon2 = "sz_21.png"
	if self.mSelectCard > 0 then 
		icon1 = FashionModel.items[self.mSelectCard].attackIcon..".png"
		icon2 = FashionModel.items[self.mSelectCard].skillIcon..".png"
	end
	return icon1, icon2
end

-- 进入页面后根据数据初始化页面显示
function FashionLayer:initUi()
	local data = nil
	local selCardId = 0
	local modelId = NetworkResData:getPlayerInfo().FashionModelId
	if  modelId then
		selCardId = modelId
		data = FashionModel.items[modelId]
	end
	self:setSelectFashion(selCardId, data)
	self:setEquipedFashion()
	self:refreshView()
end

--请求分解时装
function FashionLayer:requsetResolveFashion()
	local fashionModel = NetworkResData:getHeroFashionResolveModel(self.mSelectCard)
	if not fashionModel or not fashionModel.Id then return end 
	LoadingWait:begin(self)
	HttpRequest("Fashion", "Resolve", {fashionModel.Id}, function(response)
		LoadingWait:ends()
		if response.Status == 0 then
			response.Value.BaseGetGameResourceList = response.Value.BaseGetGameResourceList or {{}}
    		if table.nums(response.Value.BaseGetGameResourceList[1] or {}) > 0 then
        		ShowRewardGoods(response.Value.BaseGetGameResourceList)
 			end
 			NetworkResData:deleteHeroFashion({{Id = fashionModel.Id}})
			self:loadGoodsData()
			self:refreshView()	
		end
	end)
end

function FashionLayer:requestSaveFashion()
	-- 当前的主角穿着的时装模型ID
	local entityId = EMPTY_ENTITY_ID
	local modelId = NetworkResData:getPlayerInfo().FashionModelId
	if not self.mFashionData and modelId == 0 then 
		ui.showFlashView({text = TR("你还没有选择新的时装")})
		return
	end
	if self.mFashionData then
		entityId = self:getFashionEntityId(self.mFashionData.modelId)
		if not entityId then
			ui.showFlashView({text = TR("你需要先获取该时装才能保存哦")})
			return
		end
		if self.mFashionData.modelId == modelId then 
			ui.showFlashView({text = TR("你正穿着该时装呢！")})
			return
		end
	end
	HttpRequest("Fashion", "DressUp", {entityId}, function(response)
		if response.Status == 0 then
			ui.showFlashView({text = TR("换装成功")})
			self.title:update({status = 1})
			self:setEquipedFashion()
			if self.mCallback then 
				self.mCallback()
			end
		end
	end)
end

return FashionLayer