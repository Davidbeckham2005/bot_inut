--[[
    文件名：RebirthLayer
	描述：炼体
	创建人：yuechunlin
	创建时间：2016.12.11
--]]

--[[
	heroInfo:		 学员信息
]]

local OpreateType = {
	eNone       	= 0,
	eStep 	 		= 1,
	eRebirth 		= 2,
	eOneKeyActive 	= 3,
}

local OpreateStr = {
	[OpreateType.eStep] 		= TR("进阶"),
	[OpreateType.eRebirth] 		= TR("转生"),
	[OpreateType.eOneKeyActive] = TR("一键激活"),
}

local RebirthLayer = class("RebirthLayer",function ( ... )
	return cc.Node:create()
end)

function RebirthLayer:ctor( heroInfo,updateFunc )
	-- 刷新父界面上的资源数量
	self.mUpdateFunc = updateFunc

	self.mHero = heroInfo or {}
	self.mHeroModel = HeroModel.items[self.mHero.HeroModelId]
	self.mPlayerInfo = NetworkResData:getPlayerInfo()

	-- 操作类型
	self.mOperateType = OpreateType.eNone
	self.mIsMaxReborn = false

    self:loadRebirthData()
    self:setOperateType()

    self:createUI()
end

-- 组装下转生信息
function RebirthLayer:loadRebirthData( ... )
	local function resolveExpectedRebornClass(hm)
		if not hm then return 13 end
		local rc = tonumber(hm.rebornClassID) or 0
		if rc > 0 then return rc end
		local mid = tonumber(hm.ID) or 0
		if tonumber(hm.specialType) == 255 or tonumber(hm.stepUpClassID) == 255 or mid == 12010018 or mid == 12010019 then
			return 255
		end
		if (tonumber(hm.quality) or 0) >= 18 or (tonumber(hm.valueLv) or 0) >= 16 then
			return 16
		end
		if (tonumber(hm.quality) or 0) >= 15 or (tonumber(hm.valueLv) or 0) >= 15 then
			return 15
		end
		return 13
	end
	local expectedCls = resolveExpectedRebornClass(self.mHeroModel)
	local curRebornId = tonumber(self.mHero and self.mHero.RebornId) or 0
	if curRebornId >= 13000 and curRebornId < 14000 and expectedCls > 13 then
		local migratedId = expectedCls * 1000 + (curRebornId % 1000)
		if RebornLvModel.items[migratedId] then
			curRebornId = migratedId
			if self.mHero then self.mHero.RebornId = curRebornId end
		end
	end
	if not RebornLvModel.items[curRebornId] then
		if RebornLvModel.items[expectedCls * 1000] then
			curRebornId = expectedCls * 1000
		else
			curRebornId = 13000
		end
		if self.mHero then
			self.mHero.RebornId = curRebornId
		end
	end

	self.mIsMaxReborn = not RebornLvModel.items[curRebornId + 1]

	self.mRebirthModel = RebornLvModel.items[curRebornId]
	self.mSlotModel = RebornSlotRelation and RebornSlotRelation.items and RebornSlotRelation.items[curRebornId] or nil

	--操作消耗, 进阶,转生
	self.mRebirthCost = AnalysisStrResList((self.mRebirthModel and self.mRebirthModel.useStr) or "")
	if self.mHeroModel and self.mHeroModel.specialType ~= 255 then
		if self.mRebirthModel and (self.mRebirthModel.useSameHeroNum or 0) > 0 then
			table.insert(self.mRebirthCost,{
				resourcetypeSub = ResourcetypeSub.eHero,
				modelId 		= self.mHero.HeroModelId,
				count			= self.mRebirthModel.useSameHeroNum,
			})
		end
	end

	--转生所加羁绊属性
	self.mRebirthAddAttrList = {}

	local IdList = {}
	local rebornId = curRebornId
	while(RebornLvModel.items[rebornId]) do
		table.insert(IdList,rebornId)
		rebornId = rebornId - 1
	end

	rebornId = curRebornId + 1
	while(RebornLvModel.items[rebornId]) do
		table.insert(IdList,rebornId)
		rebornId = rebornId + 1
	end

   	for _,id in ipairs(IdList) do
   		local v = RebornLvModel.items[id]
   		local i = v.rebornNum
   		if v.curTalIntro ~= "" then
   			self.mRebirthAddAttrList[i] = v
   		end
   	end
end

function RebirthLayer:setOperateType( ... )
	if self.mHero and (not self.mHero.RebornStepInfo or #self.mHero.RebornStepInfo == 0) then
		self.mHero.RebornStepInfo = {
			{ Num = 1, Status = 0 },
			{ Num = 2, Status = 0 },
			{ Num = 3, Status = 0 },
			{ Num = 4, Status = 0 },
		}
	end
	local isOneKeyActive = false
	for i,v in ipairs((self.mHero and self.mHero.RebornStepInfo) or {}) do
		if v.Status ~= 1 then
			isOneKeyActive = true
			break
		end
	end

	if isOneKeyActive then
		self.mOperateType = OpreateType.eOneKeyActive
	else
		local nextModel = RebornLvModel.items[self.mHero.RebornId + 1]
		if not nextModel or nextModel.rebornNum ~= self.mRebirthModel.rebornNum then
			self.mOperateType = OpreateType.eRebirth
		else
			self.mOperateType = OpreateType.eStep
		end
	end
end

function RebirthLayer:createUI( ... )
    --卡牌形象卡牌
    local cardNode = require("Common.CardNode").new({
        isBigCard = true,
        isTouchEnabled = false,
    })

    cardNode:setCardData({
        isBigCard 		= true,    						-- 是否是大卡显示
        resourceTypeSub = ResourcetypeSub.eHero ,   	-- 资源类型
        modelId 		= self.mHero.HeroModelId,   	-- 模型Id
        cardShowAttrs 	= {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, 
			CardShowAttr.eHeroRace, CardShowAttr.eStar, CardShowAttr.eRebirth, CardShowAttr.eDemon}, 
            											-- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
        instanceData 	= self.mHero, 					-- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
        fashionModelId 	= self.mPlayerInfo.FashionModelId
    })
    self:addChild(cardNode)
    cardNode:setPosition(cc.p(200, 260))

    self.mRebirthStepLabel = ui.newLabel({
    	text 		= "",
    	size 	 	= 20,
    	font 		= _FONT_PANGWA,
    	needOutLine = true,
    	dimensions  = cc.size(700,0)
    })
    self.mRebirthStepLabel:setAnchorPoint(cc.p(0,0.5))
    self.mRebirthStepLabel:setPosition(cc.p(390,490))
    self:addChild(self.mRebirthStepLabel)

    if self.mIsMaxReborn then
		local remindLabel = ui.newLabel({
			text 		= TR("已达最大转生等级!"),
			color 		= ColorList.ccGreen,
			font 		= _FONT_PANGWA,
			size 		= 24,
			needOutLine = true,
		})
		remindLabel:setPosition(cc.p(725,90))
		self:addChild(remindLabel)
	end

    --设置当前的属性加成
    self:refreshAttrAddition()

    self:createOpreateBtn()
    self:createStepOrReborn()
    self:createRealmSprite()
end

function RebirthLayer:refreshAttrAddition( ... )
	local rebirthAttr,stepAttr = self:getAttrAddition(self.mHero.RebornId,self.mHero.RebornStepInfo)

    -- 当前几转几阶,属性提升
    local textStr = string.format(TR("当前#00FF00%d#FFFFFF转#00FF00%d#FFFFFF阶,  "),
    	self.mRebirthModel.rebornNum,self.mRebirthModel.step)

    if not next(stepAttr) then
    	textStr = textStr .. TR("当前暂无属性加成!")
    else
    	textStr = textStr..TR("人物属性加成:")
    	for _,v in pairs(stepAttr) do
    		textStr = textStr..string.format(TR("#00FF00%s#FFFFFF+#00FF00%s#FFFFFF,"),
    			FightattrName[v.fightattr],tostring(v.value))
    	end
    end

    self.mRebirthStepLabel:setString(textStr)
end

-- 当前几转几阶的属性加成
function RebirthLayer:getAttrAddition( rebirthId,stepInfo )
	local rebirthModel = RebornLvModel.items[rebirthId]
	local slotModel = RebornSlotRelation.items[rebirthId]

	local rebirthAttr = self.mRebirthAddAttrList[rebirthModel.rebornNum] or {}

	local stepAttr = {}
    for i,v in ipairs(AnalysisStrAttrList(rebirthModel.allAttrStr)) do
     	stepAttr[v.fightattr] = v
    end

    local stepAttrStr = ""
    for i,v in ipairs(stepInfo or {}) do
    	if v.Status == 1 and slotModel and slotModel[v.Num] then
    		stepAttrStr = string.format("%s%s,",stepAttrStr,slotModel[v.Num].attrStr)
    	end
    end

    for i,v in ipairs(AnalysisStrAttrList(stepAttrStr)) do
    	local tempAttr = stepAttr[v.fightattr]
    	if not tempAttr then
    		tempAttr = {fightattr = v.fightattr,value = 0}
    		stepAttr[v.fightattr] = tempAttr
    	end
    	tempAttr.value = tempAttr.value + v.value
    end
    return rebirthAttr,stepAttr
end

function RebirthLayer:createStepOrReborn( ... )
	local listSize = cc.size(340,120)
	local cellSize = cc.size(110,120)

	local tempListView = ccui.ListView:create()
    tempListView:setContentSize(listSize)
    tempListView:setPosition(cc.p(415, 30))
    tempListView:setDirection(ccui.ScrollViewDir.horizontal)
    tempListView:setTouchEnabled(true)
    tempListView:setVisible(not self.mIsMaxReborn)
    self:addChild(tempListView)

	for i,v in ipairs(self.mRebirthCost) do
		local layout = ccui.Layout:create()
		layout:setContentSize(cellSize)

		local costCard = createCardNode({
			resourceTypeSub = v.resourcetypeSub,
			modelId 		= v.modelId,
			num 			= v.count,
			cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eName},
			isTouch 		= v.resourcetypeSub ~= ResourcetypeSub.eHero and true or false,
		})
		costCard:setPosition(cc.p(cellSize.width / 2,cellSize.height * 0.6))
		layout:addChild(costCard)

		local hadCount = self:getResourceCount(v.resourcetypeSub,v.modelId)
		local numBg,numLabel = ui.createLabelWithBg({
            bgFilename  = "c_49.png",    
            labelStr    = string.format("%s/%s",NumberToBigUnit(hadCount),NumberToBigUnit(v.count)),
            fontSize    = 20,
            color 		= v.count > hadCount and ColorList.ccRed or ColorList.ccGreen,
            fontName    = _FONT_PANGWA,      
            alignType   = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,
        })
        numBg:setPosition(cc.p(costCard:getContentSize().width / 2,10))
        costCard:addChild(numBg)
		
		if not tolua.isnull(layout) then
			tempListView:pushBackCustomItem(layout)
		end
	end

	local stepOrRebornBtn = ui.newButton({
		normalImage = "c_76.png",
		text		= OpreateStr[self.mOperateType],
		clickAction = function ( ... )
			if self.mOperateType == OpreateType.eOneKeyActive then
				if not self:checkOneKeyActive(true) then
					return
				end
				self:requestOneKeyActive()
			else
				if not self:checkCanRebirth(true) then
					return
				end
	
				local check,IdList = self:checkRebirthCost(true)
				if check then
					self:requestRebirth(IdList)
				end
			end
		end
	})
	stepOrRebornBtn:setVisible(not self.mIsMaxReborn)
	stepOrRebornBtn:setPosition(cc.p(855,90))
	self:addChild(stepOrRebornBtn)

	-- Cường hóa Chuyển Sinh tối đa trong 1 lần bấm
	local rebornMaxBtn = ui.newButton({
		normalImage = "c_76.png",
		text		= "C.Hóa Tối Đa",
		fontSize	= 18,
		clickAction = function ( ... )
			self:requestRebornMax()
		end
	})
	rebornMaxBtn:setVisible(not self.mIsMaxReborn)
	rebornMaxBtn:setPosition(cc.p(1015,90))
	self:addChild(rebornMaxBtn)

	local function _refresh_step_rebirth( ... )
		-- 重新设置下按钮的文本
		stepOrRebornBtn:setTitleText(OpreateStr[self.mOperateType])

		local needFlash = false
		if self:checkCanRebirth(false) and self:checkRebirthCost(false) or self:checkOneKeyActive(false) then
			needFlash = true
		end

		if needFlash then
			if tolua.isnull(stepOrRebornBtn._effect) then
				local tempSize = stepOrRebornBtn:getContentSize()
				local effect = ui.newEffect{
    	       	    parent      = stepOrRebornBtn,
    	       	    effectName  = "effect_ui_shouchong",
    	       	    position    = cc.p(tempSize.width * 0.5, tempSize.height * 0.5 + 1),
    	       	    loop        = true,
    	       	    endRelease  = false,
    	       	}
    	       	effect:setScale(0.7,0.9)
    	       	stepOrRebornBtn._effect = effect
			end
		else
			if not tolua.isnull(stepOrRebornBtn._effect) then
				stepOrRebornBtn._effect:removeFromParent()
			end
		end
	end
	self._refresh_step_rebirth = _refresh_step_rebirth
	self._refresh_step_rebirth()
end

-- 同名卡列表
function RebirthLayer:getEqualHeroModelList(  )
	local heroData = NetworkResData:getHeroList(false)
	-- 未上阵的学员或者小伙伴
    local unbattleHeroList = {}
    for _, j in ipairs(heroData) do
        local inFormation, inPartner = NetworkResData:heroInFormation(j.Id)
        if not inFormation and not inPartner then
            table.insert(unbattleHeroList, j)
        end
    end

    local equalModelList = {}
    for _,o in ipairs(unbattleHeroList) do
    	if o.HeroModelId == self.mHero.HeroModelId and checkHeroIsClean(o) then
			table.insert(equalModelList, o)
    	end
    end

    return equalModelList
end

function RebirthLayer:getResourceCount( resourcetypeSub, modelId )
	if self.mHero.HeroModelId == modelId then
		local total = 0
		for _, h in ipairs(self:getEqualHeroModelList() or {}) do
			total = total + math.max(1, tonumber(h.Num) or 1)
		end
		return total
	end

	if modelId == 0 then
		return NetworkResData:getPlayerAttr(resourcetypeSub)
	else
		return NetworkResData:getGoodsCountByModelId(modelId)
	end
end

-- 是否可以进阶或者转生
function RebirthLayer:checkCanRebirth( needFlash )
	local ret = true
	local tips = ""

	if self.mHero.Lv < self.mRebirthModel.needLv then
		tips = string.format(TR("%d级才能%s哦~"),self.mRebirthModel.needLv,OpreateStr[self.mOperateType])
		ret = false
	else
		for i,v in ipairs(self.mHero.RebornStepInfo) do
			if v.Status <= 0 then
				tips = string.format(TR("你要激活全部娃娃才能%s哦~"),OpreateStr[self.mOperateType])
				ret = false
				break
			end
		end
	end

	if not ret and needFlash then
		ui.showFlashView({text = tips})
	end

	return ret
end

-- 是否有足够的材料进阶或者转生
function RebirthLayer:checkRebirthCost( needFlash )
	local equalHeroModel = self:getEqualHeroModelList()
	local IdList = {}

	local ret = true
	local tips = ""
	for i,v in ipairs(self.mRebirthCost) do
		if self.mHero.HeroModelId == v.modelId then
			local totalDups = 0
			for _, h in ipairs(equalHeroModel or {}) do
				totalDups = totalDups + math.max(1, tonumber(h.Num) or 1)
			end
			if v.count > totalDups then
				tips = string.format(TR("你还没有可以消耗的同名卡:%s"),HeroModel.items[v.modelId].name)
				ret = false
				break
			else
				local remaining = tonumber(v.count) or 0
				for _, h in ipairs(equalHeroModel or {}) do
					local take = math.min(remaining, math.max(1, tonumber(h.Num) or 1))
					for _ = 1, take do
						table.insert(IdList, h.Id)
					end
					remaining = remaining - take
					if remaining <= 0 then
						break
					end
				end
			end
		else
			if v.modelId == 0 then
				if v.count > NetworkResData:getPlayerAttr(v.resourcetypeSub) then
					tips = string.format(TR("%s不足"),GetResourceName(v.resourcetypeSub,v.modelId))
					ret = false
					break
				end
			else
				if v.count > NetworkResData:getGoodsCountByModelId(v.modelId) then
					tips = string.format(TR("%s不足"),GetResourceName(v.resourcetypeSub,v.modelId))
					ret = false
					break
				end
			end
		end
	end

	if not ret and needFlash then
		ui.showFlashView({text = tips})
	end
	return ret,IdList
end

-- 是否可以一键激活
function RebirthLayer:checkOneKeyActive( needFlash )
	local ret = true
	local tips = ""

	for i,v in ipairs(self.mHero.RebornStepInfo or {}) do
		-- 处理下未激活的,可合成的也作为可激活的。
		if v.Status ~= 1 and self.mSlotModel and self.mSlotModel[v.Num] then
			local tempModel = self.mSlotModel[v.Num].useModelID
			if 1 > NetworkResData:getRebornCountByModelId(tempModel) then
				if not NetworkResData:getComposeStatus(tempModel) then
					--数量不足,再处理是否可合成
					tips = string.format(TR("%s不足哦"),GetResourceName(ResourcetypeSub.eRebornGoods,tempModel))
					ret = false
					break
				end
			end
		end
	end

	if not ret and needFlash then
		ui.showFlashView({text = tips})
	end
	return ret
end

function RebirthLayer:createOpreateBtn( ... )
	local btnInfo = {
		{
			normalImage = "zsx_18.png",
			position    = cc.p(450,400),
			clickAction = function ( ... )
				local rebirthLayer = require("Hero.Rebirth.RebirthDashiLayer").new()
				display.getRunningScene():addChild(rebirthLayer)
			end
		},
		{
			normalImage = "zsx_19.png",
			position    = cc.p(570,400),
			clickAction = function ( ... )
				local rebirthLayer = require("Hero.Rebirth.RebirthStoreLayer").new({
					callback = function (  )
						if self.mUpdateFunc then
							self.mUpdateFunc()
						end
						self:reCreateThisLayer()
					end,
				})
				display.getRunningScene():addChild(rebirthLayer)
			end
		},
		{
			normalImage = "zsx_28.png",
			position    = cc.p(690,400),
			clickAction = function ( ... )
				local rebirthLayer = require("Hero.Rebirth.RebirthBagLayer").new(function ( ... )
					self._refresh_slot_mark()
					self._refresh_step_rebirth()
				end)
				display.getRunningScene():addChild(rebirthLayer)
			end
		},
		{
			normalImage = "zsx_17.png",
			position    = cc.p(810,400),
			clickAction = function ( ... )
				local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        			bgImage	= "c_43.png",
        			title 	= TR("转生总览"),
    			}))

				local bgSprite = layer.mBgSprite
    			local bgSize = layer.mBgSize

    			local bgImage = ui.newSprite("zsx_13.png")
    			bgImage:setPosition(cc.p(bgSize.width / 2,bgSize.height * 0.46))
    			bgImage:setRotation(180)
    			bgSprite:addChild(bgImage)

    			local listSize = cc.size(bgSize.width * 0.76,bgSize.height * 0.6)
    			local cellSize = cc.size(listSize.width,listSize.height / 3)

    			local tempListView = ccui.ListView:create()
    			tempListView:setContentSize(listSize)
    			tempListView:setPosition(cc.p(bgSize.width * 0.12, bgSize.height * 0.15))
    			tempListView:setDirection(ccui.ScrollViewDir.vertical)
    			tempListView:setItemsMargin(10)
    			tempListView:setBounceEnabled(true)
    			tempListView:setTouchEnabled(true)
    			bgSprite:addChild(tempListView)

    			for i = 1,table.maxn(self.mRebirthAddAttrList) do
    				local v = self.mRebirthAddAttrList[i]
    				if v then
    					local layout = ccui.Layout:create()
    					layout:setContentSize(cellSize)
	
    					local cellSprite = ui.newScale9Sprite("c_42.png")
    					cellSprite:setContentSize(cellSize)
    					cellSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
    					layout:addChild(cellSprite)
	
    					local textStr = string.format(TR("#00FF00%d#000000转开启:"),i)
    					local tempStr = string.gsub(v.curTalIntro, "#ffffff", "#000000")
    					textStr = textStr..tempStr

    					if v.ifUAID == 1 then
    						local uaidModel = AttackModel.items[self.mHeroModel.UAID]
    						if uaidModel then
    							textStr = textStr.."#00FF00"..uaidModel.name.."#000000" ..uaidModel.intro
    						end
    					end
	
    					local tempLabel = ui.newLabel({
    						text 		= textStr,
							size 		= 20,
							font 		= _FONT_PANGWA,
							color 		= ColorList.ccBlack,
							--needOutLine = true,
							dimensions  = cc.size(cellSize.width * 0.9,0)
    					})
    					tempLabel:setPosition(cc.p(cellSize.width * 0.5,cellSize.height / 2))
    					cellSprite:addChild(tempLabel)
	
    					tempListView:pushBackCustomItem(layout)
    				end
    			end
    			display.getRunningScene():addChild(layer)
			end
		},	
	}

	for i,v in ipairs(btnInfo) do
		local tempBtn = ui.newButton(v)
		if not tolua.isnull(tempBtn) then
			self:addChild(tempBtn)
		end
	end
end

-- 转生境界信息
function RebirthLayer:createRealmSprite( ... )
	local realmPoint = {
		cc.p(465,270),
		cc.p(655,270),
		cc.p(840,270),
		cc.p(1025,270)
	}

	-- 激活或者未激活的图片显示
	local statusImage = {[0] = "zsx_2.png",[1] = "zsx_30.png"}
	-- 保存下卡槽的按钮,做小红点刷新处理
	local slotBtnList = {}

	local function setRealmSprite( slotId,parent )
		local bgSize = parent:getContentSize()
		local slotInfo = self.mSlotModel[slotId]
		local addAttr = AnalysisStrAttrList(slotInfo.attrStr)

		local textStr = ""
		for i,v in ipairs(addAttr) do
			textStr = textStr..string.format("#FFFFFF%s:#00FF00+%d",FightattrName[v.fightattr],v.value)
		end

		local tempLabel = ui.newLabel({
			text 		= textStr,
			size 		= 26,
			font 		= _FONT_PANGWA,
			needOutLine = true,
		})
		tempLabel:setPosition(cc.p(bgSize.width / 2, -bgSize.height / 7))
		parent:addChild(tempLabel)
	end

	local function dealRedDot( tempBtn, slotInfo )
		local needRedDot = false
		if slotInfo.Status ~= 1 then
			if 1 <= NetworkResData:getRebornCountByModelId(self.mSlotModel[slotInfo.Num].useModelID) then
				needRedDot = true
			end
		end

		if needRedDot then
			if tolua.isnull(tempBtn._redDot) then
				local tempSize = tempBtn:getContentSize()
				local redDotSprite = ui.createBubble()
				redDotSprite:setPosition(cc.p(tempSize.width * 0.75,tempSize.height * 0.9))
				tempBtn:addChild(redDotSprite,5)
				-- 保存红点节点
				tempBtn._redDot = redDotSprite
			end
		else
			if not tolua.isnull(tempBtn._redDot) then
				tempBtn._redDot:removeFromParent()
			end
		end
	end

	local function dealCanCompose( tempBtn, slotInfo )
		local needCanCompose = false
		if slotInfo.Status ~= 1 then
			if NetworkResData:getComposeStatus(self.mSlotModel[slotInfo.Num].useModelID) then
				needCanCompose = true
			end
		end

		if needCanCompose then
			if tolua.isnull(tempBtn._canCompose) then
				local tempSize = tempBtn:getContentSize()
				local canComposeSprite = ui.newSprite("zsx_32.png")
				canComposeSprite:setPosition(cc.p(tempSize.width * 0.75,tempSize.height * 0.85))
				tempBtn:addChild(canComposeSprite,5)

				canComposeSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(
					cc.ScaleTo:create(1,1.1),
					cc.ScaleTo:create(1,1)
					)))
				-- 保存红点节点
				tempBtn._canCompose = canComposeSprite
			end
		else
			if not tolua.isnull(tempBtn._canCompose) then
				tempBtn._canCompose:removeFromParent()
			end
		end
	end

	local function createSlotBtn( ... )
		for i,v in ipairs(self.mHero.RebornStepInfo) do
			local tempBtn = ui.newButton({
				normalImage = statusImage[v.Status],
				clickAction = function ( pSender )
					if self.mHero.RebornStepInfo[i].Status == 1 then
						ui.showFlashView({text = TR("你已经激活了")})
					else
						self:createActiveLayer(v.Num,function ( ... )
							pSender:loadTextureNormal(statusImage[self.mHero.RebornStepInfo[i].Status])
							pSender:loadTexturePressed(statusImage[self.mHero.RebornStepInfo[i].Status])
	
							setRealmSprite(v.Num,pSender)
						end)
					end
				end
			})
			tempBtn:setPosition(realmPoint[v.Num])
			self:addChild(tempBtn)
	
			-- 保存节点
			slotBtnList[v.Num] = tempBtn
	
			if v.Status == 1 then
				setRealmSprite(v.Num,tempBtn)
			end
		end
	end

	-- 刷新函数
	local function _refresh_slot_mark( ... )
		for i,v in ipairs(self.mHero.RebornStepInfo) do
			local tempBtn = slotBtnList[v.Num]
			if not tolua.isnull(tempBtn) then
				dealRedDot(tempBtn,v)
			end
		end

		for i,v in ipairs(self.mHero.RebornStepInfo) do
			local tempBtn = slotBtnList[v.Num]
			if not tolua.isnull(tempBtn) then
				dealCanCompose(tempBtn,v)
			end
		end
	end

	self._refresh_slot_mark = _refresh_slot_mark

	-- 
	local function _refresh_slot( ... )
		for i,v in ipairs(slotBtnList) do
			if not tolua.isnull(v) then
				v:removeFromParent()
			end
		end
		slotBtnList = {}

		createSlotBtn()
		_refresh_slot_mark()
	end
	
	self._refresh_slot = _refresh_slot
	self._refresh_slot()
end

-- 激活界面
function RebirthLayer:createActiveLayer( slotId, callback )
	local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage	= "c_43.png",
        title 	= TR("激活"),
    }))

	local bgSprite = layer.mBgSprite
	local bgSize = layer.mBgSize

	local bgImage = ui.newSprite("zsx_13.png")
    bgImage:setPosition(cc.p(bgSize.width / 2,bgSize.height * 0.46))
    bgImage:setRotation(180)
    bgSprite:addChild(bgImage)

    local slotInfo = self.mSlotModel[slotId]
    local uesModelInfo = RebornGoodsModel.items[slotInfo.useModelID]
    
    local cardNode = require("Common.CardNode").new({
       	isBigCard = false,
       	isTouchEnabled = false,
    })

    cardNode:setCardData({
        isBigCard 		= false,    					-- 是否是大卡显示
        resourceTypeSub = ResourcetypeSub.eRebornGoods, -- 资源类型
        modelId 		= slotInfo.useModelID,   		-- 模型Id
        cardShowAttrs 	= {CardShowAttr.eName, CardShowAttr.eBorder}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合		
    })
    cardNode:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.68))
    bgSprite:addChild(cardNode)
    
    local tempLabel = ui.newLabel({
    	text 		= uesModelInfo.intro,
    	color 		= ColorList.ccBlack,
    	font 		= _FONT_PANGWA,
    	size 		= 22,
    	align		= cc.TEXT_ALIGNMENT_CENTER,
    	dimensions  = cc.size(400,0),
    })
    tempLabel:setPosition(cc.p(bgSize.width / 2,bgSize.height * 0.48))
    bgSprite:addChild(tempLabel)

    local addAttr = AnalysisStrAttrList(slotInfo.attrStr)
	local textStr = TR("激活属性:  ")
	for i,v in ipairs(addAttr) do
		textStr = textStr..string.format("#FFFFFF%s:#00FF00%d ",FightattrName[v.fightattr],v.value)
	end

    local attrBg,attrLabel = ui.createLabelWithBg({
        bgFilename 	= "zsx_11.png",    
        labelStr 	= textStr,   
        fontSize 	= 24,   
        fontName 	= _FONT_PANGWA,      
        alignType 	= ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    attrBg:setPosition(cc.p(bgSize.width / 2,bgSize.height * 0.35))
    bgSprite:addChild(attrBg)

    local opreateBtn = {
       	{
       		normalImage = "c_76.png",
       		text 		= TR("激活"),
       		position    = cc.p(bgSize.width / 2,bgSize.height * 0.2),
       		clickAction = function ( ... )
       			-- 移除激活界面
       			layer:removeFromParent()

       			self:requestActive(slotInfo.num,function ( ... )
       				if callback then
       					callback()
       				end
       			end)
       		end
       	},
       	{
       		normalImage = "c_76.png",
       		text 		= TR("去获取"),
       		position    = cc.p(bgSize.width * 0.3,bgSize.height * 0.2),
       		clickAction = function ( ... )
       			-- 移除激活界面
       			layer:removeFromParent()

       			local getLayer = require("Hero.Rebirth.RebirthGoodsGetLayer").new({
       				modelId = slotInfo.useModelID,
       				callback = function ( ... )
       					self._refresh_slot_mark()
       					self._refresh_step_rebirth()
       				end
       			})
       			display.getRunningScene():addChild(getLayer)
       		end
       	},
       	{
       		normalImage = "c_76.png",
       		text 		= TR("去合成"),
       		position    = cc.p(bgSize.width * 0.7,bgSize.height * 0.2),
       		clickAction = function ( ... )
       			-- 移除激活界面
       			layer:removeFromParent()

       			local composeLayer = require("Hero.Rebirth.RebirthComposeLayer").new({
       				modelId = slotInfo.useModelID,
       				callback = function ( ... )
       					self._refresh_slot_mark()
       					self._refresh_step_rebirth()
       				end
       			})
       			display.getRunningScene():addChild(composeLayer)
       		end
       	}
    }

    if 1 > NetworkResData:getRebornCountByModelId(slotInfo.useModelID) then
		for i,v in ipairs({2,3}) do
			local tempBtn = ui.newButton(opreateBtn[v])
			bgSprite:addChild(tempBtn) 
		end
	else
		local tempBtn = ui.newButton(opreateBtn[1])
		bgSprite:addChild(tempBtn)
	end

    display.getRunningScene():addChild(layer)
end

-- 如果上阵获取战力,未上阵只组装rebornId
function RebirthLayer:getHeroAttr(  )
	local heroAttr = {}
	heroAttr.RebornId = self.mHero.RebornId

	if NetworkResData:heroInFormation(self.mHero.Id) then
		for i,v in ipairs(NetworkResData:getFormationInfo().SlotInfos) do
			if v.HeroId == self.mHero.Id then
				heroAttr.FAP = v.Property.FAP
				break
			end
		end
	end
	return heroAttr
end

function RebirthLayer:reCreateThisLayer( ... )
	local parent = self:getParent()
    if not tolua.isnull(parent) then
    	local heroInfo = self.mHero
    	local updateFunc = self.mUpdateFunc

    	self:removeFromParent()

    	local reCreateLayer = require("Hero.Rebirth.RebirthLayer").new(heroInfo,updateFunc)
    	parent:addChild(reCreateLayer)
    end
end

-- 激活
function RebirthLayer:requestActive( slotId, callback )
	LoadingWait:begin(self)
    HttpRequest("RebornInfo","Activate", {self.mHero.Id,slotId}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
        	self.mHero.Id = event.Value.HeroId
        	self.mHero.RebornId = event.Value.RebornId
        	self.mHero.RebornStepInfo = event.Value.RebornStepInfo

        	NetworkResData:modifyHeroItem(self.mHero)

        	self:refreshAttrAddition()

        	self:setOperateType()

        	self._refresh_slot_mark()
			self._refresh_step_rebirth()

        	ui.showFlashView({text = TR("激活成功!")})

        	if callback then
        		callback()
        	end
        end
    end)
end

-- 一键激活
function RebirthLayer:requestOneKeyActive(  )
	LoadingWait:begin(self)
    HttpRequest("RebornInfo","ComposeAndActivateForOneKey", {self.mHero.Id}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
        	self.mHero.Id = event.Value.HeroId
        	self.mHero.RebornId = event.Value.RebornId
        	self.mHero.RebornStepInfo = event.Value.RebornStepInfo

        	NetworkResData:modifyHeroItem(self.mHero)

        	self:refreshAttrAddition()

        	self:setOperateType()

        	self._refresh_slot()
        	self._refresh_step_rebirth()

        	ui.showFlashView({text = TR("一键激活成功!")})
        end
    end)
end

-- 转生
function RebirthLayer:requestRebirth( IdList )
	local oldAttr = self:getHeroAttr()
	LoadingWait:begin(self)
    HttpRequest("RebornInfo","Reborn", {self.mHero.Id,IdList}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
			local curBornId = self.mHero.RebornId
        	self.mHero.Id = event.Value.HeroId
        	self.mHero.RebornId = event.Value.RebornId
        	self.mHero.RebornStepInfo = event.Value.RebornStepInfo
        	NetworkResData:modifyHeroItem(self.mHero)

			--计算转生大师
			if math.floor(curBornId / 10) ~= math.floor(event.Value.RebornId / 10) then
				NetworkResData:computeDashiInfo()
			end

			-- Universal Stack: HttpClient already applied Avatar.HeroInfo (Num decrement / Num<=0 delete)

        	if self.mUpdateFunc then
        		self.mUpdateFunc()
        	end

        	--播放音效
        	playEffect("sound_rw_tupo.mp3")

        	local rebirthModel = RebornLvModel.items[self.mHero.RebornId]
        	local contentText = ""
        	if rebirthModel.step == 0 then
        		local tempV = self.mRebirthAddAttrList[rebirthModel.rebornNum]
        		contentText = contentText..tempV.curTalIntro

        		if tempV.ifUAID == 1 then
    				local uaidModel = AttackModel.items[self.mHeroModel.UAID]
    				if uaidModel then
    					contentText = contentText.."#00FF00"..uaidModel.name.."#FFFFFF"
    				end
    			end
        	end

        	local breakLayer
            breakLayer = require("Hero.HeroBreakInforLayer").new({
                type 			= HeroEnhance.eRebirth,
                Id 				= self.mHero.Id,
                modelID 		= self.mHero.HeroModelId,
                hero 			= self.mHero,
                oldAttr			= oldAttr,
                contentText     = contentText,
				newAttr			= self:getHeroAttr(),
                onCloseCallback = function( infoLayer )
                    breakLayer:removeFromParent()
                end
            })
            display.getRunningScene():addChild(breakLayer)

            self:reCreateThisLayer()
        end
    end)
end

-- Cường hóa Chuyển Sinh tối đa trong 1 lần bấm
function RebirthLayer:requestRebornMax()
	if self.mWaitRebornMax then
		return
	end
	self.mWaitRebornMax = true
	LoadingWait:begin(self)
	HttpRequest("RebornInfo", "RebornMax", {self.mHero.Id}, function(event)
		LoadingWait:ends()
		self.mWaitRebornMax = false
		if not event or event.Status ~= 0 or type(event.Value) ~= "table" then
			return
		end

		local stepsDone = tonumber(event.Value.StepsDone) or 0
		local activatedSlots = tonumber(event.Value.ActivatedSlots) or 0
		if stepsDone <= 0 and activatedSlots <= 0 then
			local reason = event.Value.Reason
			if reason == "need_lv" and event.Value.NeedLv then
				ui.showFlashView({text = string.format(TR("%d级才能%s哦~"), tonumber(event.Value.NeedLv) or 0, TR("转生"))})
			elseif reason == "no_gold" then
				showGoldNotEnough()
			elseif reason == "no_same_hero" then
				local heroName = (self.mHeroModel and self.mHeroModel.name) or ""
				ui.showFlashView({text = string.format(TR("你还没有可以消耗的同名卡:%s"), heroName)})
			elseif reason == "max" then
				ui.showFlashView({text = TR("已达最大转生等级!")})
			else
				ui.showFlashView({text = TR("材料不足")})
			end
			return
		end

		local oldBornId = tonumber(self.mHero.RebornId) or 0
		self.mHero.Id = event.Value.HeroId or self.mHero.Id
		self.mHero.RebornId = event.Value.RebornId or self.mHero.RebornId
		self.mHero.RebornStepInfo = event.Value.RebornStepInfo or self.mHero.RebornStepInfo
		NetworkResData:modifyHeroItem(self.mHero)

		if math.floor(oldBornId / 10) ~= math.floor((tonumber(self.mHero.RebornId) or 0) / 10) then
			NetworkResData:computeDashiInfo()
		end

		-- Universal Stack: HttpClient already applied Avatar.HeroInfo (Num decrement / Num<=0 delete)

		if self.mUpdateFunc then
			self.mUpdateFunc()
		end

		playEffect("sound_rw_tupo.mp3")

		local rbModel = RebornLvModel and RebornLvModel.items and RebornLvModel.items[self.mHero.RebornId]
		if stepsDone > 0 and rbModel then
			ui.showFlashView({
				text = string.format("Chuyển sinh tối đa: %d chuyển %d bậc (+%d bậc)!", rbModel.rebornNum or 0, rbModel.step or 0, stepsDone)
			})
		elseif activatedSlots > 0 then
			ui.showFlashView({text = TR("一键激活成功!")})
		end

		self:reCreateThisLayer()
	end)
end

return RebirthLayer