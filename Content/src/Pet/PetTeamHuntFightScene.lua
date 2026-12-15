--[[
	文件名: PetTeamHuntFightScene.lua
	描述: 组队狩猎组队界面
	创建人: yuechunlin
	创建时间:  2017.03.21
--]]

-- 回合数
local Fight_Rounds = 3
-- 每回合战斗次数
local Fight_Count = 2

-- 阵营类型
local GroupType = {
	eBlue 	= 1,
	eRed 	= 2,
}

-- 阵营对应的Idx
local GroupInfo = {
	[GroupType.eBlue] = {1, 3, 5},
	[GroupType.eRed]  = {2, 4, 6},
}

-- 人物停留的时候的坐标
local  stayPoint = {
	[GroupType.eBlue] = cc.p(568 - 150, 640 * 0.25),
	[GroupType.eRed]  = cc.p(568 + 150, 640 * 0.25),
}

-- 战斗过程
local Fight_Progress = {
	eJump 	 	   = 1,
	eFight  	   = 2,
	eWait   	   = 3,
	eThisRoundOver = 4,
	eNextRound 	   = 5,
	eFightOver     = 6,
}

local PetTeamHuntFightScene = class("PetTeamHuntFightScene", function ( ... )
	return ui.newScene()
end)

-- args
--[[
	isReplay : 是否是回放
]]

function PetTeamHuntFightScene:ctor( isReplay )
	self.mData = require("Pet.PetTeamHuntData")

	-- 保存双方阵营的节点数据
	local blueInfo, redInfo = self.mData:getGroupHeros()
	self.mHeroInfos = {
		[GroupType.eBlue] = blueInfo,
		[GroupType.eRed]  = redInfo,
	}

	-- 单位战斗损失的血量
	self.mUnitLostPercents = {}
	for k, v in pairs(self.mData:calcUnitLostPercent()) do
		self.mUnitLostPercents[k] = v / Fight_Count
	end

	self.mHeroList = {}
	self.mFightSkeletons = {}

	-- 当前回合数
	self.mRound = 1
	-- 当前状态
	self.mProgress = Fight_Progress.eWait
	-- 当前战斗数
	self.mFightCount = 0

	self:createUI()
	self:createHeros()

	-- 是回放的时候不需要播放动作
	local _ = not isReplay and self:doFight()
end

function PetTeamHuntFightScene:createUI( ... )
	-- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        needDealMargin  = true,
        title 			= TR("组队狩猎"),
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            game.replaceScene(require("Pet.PetTeamHuntScene").new())
        end
    })
    self:addChild(layer)

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    local tempSprite = ui.newScale9Sprite("xcw_09.png")
    tempSprite:setContentSize(cc.size(self.mSize.width * 0.98, 570))
    tempSprite:setPosition(cc.p(self.mSize.width / 2, self.mSize.height * 0.46))
    self.mNodeRoot:addChild(tempSprite)

    local function createCellBg( ... )
    	local tempLayout = ccui.Layout:create()
    	tempLayout:setContentSize(cc.size(145, 545))
    	tempLayout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        tempLayout:setBackGroundColor(cc.c3b(0, 0, 0))
        tempLayout:setBackGroundColorOpacity(80)

        local tempSprite = cc.DrawNode:create()
    	tempLayout:addChild(tempSprite)
    	tempSprite:drawRect(cc.p(0, 0), cc.p(145, 545), cc.c4f(0, 0, 0, 1))

    	-- 2条分割线
    	for i,v in ipairs({170, 340}) do
    		local tempLine = cc.DrawNode:create()
    		tempLine:setPosition(cc.p(0, v))
    		tempLayout:addChild(tempLine)
    		tempLine:drawLine(cc.p(0, 0), cc.p(145, 0), cc.c4f(0, 0, 0, 1))
    	end
        return tempLayout
    end

    for i,v in ipairs({cc.p(25, 23), cc.p(966, 23)}) do
    	tempSprite = createCellBg()
    	tempSprite:setPosition(v)
    	self.mNodeRoot:addChild(tempSprite, 5)
    end

    local tempLabel = ui.newLabel({
    	text 		= TR("我方阵营"),
    	color 		= ColorList.ccBlue,
    	font 		= _FONT_PANGWA,
    	needOutLine = true,
    	size 		= 28,
    	outlineColor = ColorList.ccPurple,
    })
    tempLabel:setPosition(cc.p(97, 545))
    self.mNodeRoot:addChild(tempLabel, 5)

    tempLabel = ui.newLabel({
    	text 		= TR("敌方阵营"),
    	color 		= cc.c3b(255, 50, 50),
    	font 		= _FONT_PANGWA,
    	needOutLine = true,
    	size 		= 28,
    	outlineColor = cc.c3b(50, 50, 50),
    })
    tempLabel:setPosition(cc.p(1039, 545))
    self.mNodeRoot:addChild(tempLabel, 5)
end

local function createPlayerCard( playerInfo )
	local tempCard = require("Common.CardNode").new()
	tempCard:setCardData({
		resourceTypeSub = ResourcetypeSub.eHero,
		instanceData 	= {HeroModelId = playerInfo.HeroModelId or playerInfo.HeadImageId},
		cardShowAttrs 	= {CardShowAttr.eBorder},
		isBigCard 		= false,
		fashionModelId 	= playerInfo.FashionModelId,
		PVPInterLv 		= playerInfo.PVPInterLv,
	})
	local tempSize = tempCard:getContentSize()

	-- 等级
	local tempSprite = ui.newSprite("c_209.png")
	tempSprite:setPosition(cc.p(15, 15))
	tempCard:addChild(tempSprite)

	local tempLabel = ui.newLabel({
		text 		= playerInfo.Lv,
		font 		= _FONT_PANGWA,
		color 		= ColorList.ccGold,
		needOutLine = true,
		size 		= 20,
	})
	tempLabel:setPosition(cc.p(15, 18))
	tempCard:addChild(tempLabel)

	local heroMid = playerInfo.HeroModelId or playerInfo.HeadImageId or 12010001
	local quality = GetResourceQuality(ResourcetypeSub.eHero, heroMid) or 10
	tempLabel = ui.newLabel({
		text 		= playerInfo.Name or "",
		font 		= _FONT_PANGWA,
		color 		= GetColorByQuality(quality, 1, true),
		size 		= 20,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(tempSize.width / 2, -12))
	tempCard:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text 		= string.format(TR("战力:%s%s"), ColorList.green, NumberToBigUnit(playerInfo.FAP, 1)),
		font 		= _FONT_PANGWA,
		size 		= 20,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(tempSize.width / 2, - 38))
	tempCard:addChild(tempLabel)
	
	return tempCard
end

local function createPlayerSkeleton( playerInfo )
    local tempData = {
    	scale       = 0.7,
    	shadow 		= true,
	}

    if ModelIdIsValid(playerInfo.FashionModelId) then
    	local tempModel = FashionModel.items[playerInfo.FashionModelId]
    	if tempModel then
    		tempData.figureName = tempModel.actionPic
    	end
    end

    if not tempData.figureName then
    	tempData.heroModelID = playerInfo.HeroModelId or playerInfo.HeadImageId
    end

	local tempSkeleton = figure.createFigure(tempData)

	local tempSprite = ui.newScale9Sprite("zd_1.png")
	tempSprite:setContentSize(cc.size(120, 14))
	tempSprite:setVisible(false)
	tempSkeleton:addChild(tempSprite)

	local hpProgress = ccui.LoadingBar:create("zd_3.png")
	hpProgress:setScale9Enabled(true)
	hpProgress:setContentSize(cc.size(120, 14))
	hpProgress:setPosition(cc.p(60, 7))
	hpProgress:setPercent(100)
	tempSprite:addChild(hpProgress)

	function tempSkeleton:setHpPercent( subPercent )
		local curPercent = hpProgress:getPercent()
		hpProgress:setPercent(curPercent - subPercent)
	end

    performWithDelay(hpProgress, function ( ... )
    	local tempRect = tempSkeleton:getBoundingBox()
    	tempSprite:setPosition(cc.p(0, tempRect.height))
    	tempSprite:setVisible(true)
    end, 0.1)

    return tempSkeleton
end

function PetTeamHuntFightScene:createHeros( ... )
	local startPoint = {
		[GroupType.eBlue] = cc.p(97, 475),
		[GroupType.eRed]  = cc.p(1039, 475),
	}

	for k, v in pairs(GroupInfo) do
		local tempInfo = self.mHeroInfos[k]
		local tempPoint = startPoint[k]
		for i, idx in ipairs(v) do
			local tempCard = createPlayerCard(tempInfo[i])
			tempCard:setPosition(cc.p(tempPoint.x, tempPoint.y - (i - 1) * 170))
			tempCard:setOpacity(0)
			self.mNodeRoot:addChild(tempCard, 10)
			self.mHeroList[idx] = tempCard
		end
	end

	local tempDelay = 0.25
	local fadeInTime = 0.15
	for i = 1, Fight_Rounds do
		for group, v in pairs(GroupInfo) do
			self.mHeroList[v[i]]:runAction(cc.Sequence:create(cc.DelayTime:create(i * tempDelay), cc.FadeIn:create(fadeInTime)))
		end
	end

	performWithDelay(self.mNodeRoot, function ( ... )
		self.mProgress = Fight_Progress.eJump	
	end, (Fight_Rounds * tempDelay + fadeInTime))
end

function PetTeamHuntFightScene:jumpToFight( ... )
	local function getEffectByColorLv( heroModeId )
		local colorLv = getColorLvByQuality(GetResourceQuality(ResourcetypeSub.eHero, heroModeId), true)
		local effect = ""
		if colorLv <= 3 then
			effect = "effect_ui_chongwu_lan"
		elseif colorLv <= 5 then
			effect = "effect_ui_chongwu_huang"
		else
			effect = "effect_ui_chongwu_hong"
		end
		return effect
	end

	-- 运动所消耗的时间
	local tempDelay = 0.5

	-- 根据阵营分别创建我方和敌方
	for k, v in pairs(GroupInfo) do
		local tempCard = self.mHeroList[v[self.mRound]]
		local tempInfo = self.mHeroInfos[k][self.mRound]

		if not tolua.isnull(tempCard) and tempInfo then
			local x, y = tempCard:getPosition()
			local endPoint = stayPoint[k]

			local midPoint = cc.pMidpoint(cc.p(x, y), endPoint)
			local controller1 = cc.pAdd(midPoint, cc.p(0, 100))

			local bezierConfig = {controller1,controller1,endPoint}

			local tempSkeleton = createPlayerSkeleton(tempInfo)
			tempSkeleton:setScale(0)
			tempSkeleton:setPosition(cc.p(x, y))
			self.mNodeRoot:addChild(tempSkeleton, 10)

			if k == GroupType.eRed then
				-- 红色方做个Y轴的翻转
				tempSkeleton:setRotation3D(cc.vec3(0, 180, 0))
			end

			local effectStr = getEffectByColorLv(tempInfo.HeroModelId or tempInfo.HeadImageId or 12010001)
			if effectStr ~= "" then
				local tempEffect = ui.newEffect({
					effectName  = effectStr,
					loop 		= true,
				})
				tempEffect:setPosition(cc.p(0, 200))
				tempSkeleton:addChild(tempEffect, -1)
			end

			tempSkeleton:runAction(cc.ScaleTo:create(tempDelay, 0.7))
			tempSkeleton:runAction(cc.BezierTo:create(tempDelay, bezierConfig))

			-- 保存下人物的骨骼
			self.mFightSkeletons[k] = tempSkeleton
		end
	end

	self.mVsSprite = ui.newSprite("xcw_05.png")
	self.mVsSprite:setOpacity(0)
	self.mVsSprite:setScale(2.5)
	self.mVsSprite:setPosition(cc.p(self.mSize.width / 2, self.mSize.height * 0.5))
	self.mNodeRoot:addChild(self.mVsSprite, 15)

	-- 事件处理
	performWithDelay(self.mNodeRoot, function ( ... )
		self.mVsSprite:runAction(cc.FadeIn:create(0.15))
		self.mVsSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15, 1), cc.CallFunc:create(function ( ... )
			self.mProgress = Fight_Progress.eFight
		end), cc.DelayTime:create(0.3), cc.FadeOut:create(0.15), cc.RemoveSelf:create()))
	end, tempDelay)
end

-- 给我方和敌方阵营的卡牌上添加胜负的标记
function PetTeamHuntFightScene:setCardSuccessOrFailMark( ... )
	local isSuccess = self.mData:isSuccessThisRound(self.mRound)
	
	local function setMark( tempCard, isWin )
		local badgeNode = ui.newScale9Sprite("c_12.png")
		badgeNode:setContentSize(cc.size(66, 26))
		badgeNode:setScale(1.8)
		badgeNode:setPosition(cc.p(34, tempCard:getContentSize().height - 14))
		tempCard:addChild(badgeNode, 5)
		local badgeLbl = ui.newLabel({
			text = isWin and "Thắng" or "Thua",
			font = _FONT_PANGWA,
			size = 18,
			color = isWin and cc.c3b(0x70, 0xFF, 0x50) or cc.c3b(0xFF, 0x55, 0x55),
			needOutLine = true,
			align = ui.TEXT_ALIGN_CENTER,
			valign = ui.TEXT_VALIGN_CENTER,
			x = 33,
			y = 13,
		})
		badgeNode:addChild(badgeLbl)
		badgeNode:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15, 1), cc.CallFunc:create(function ( ... )
			tempCard:setLocalZOrder(1)
		end)))
	end

	for k, v in pairs(GroupInfo) do 
		local tempSuccess = false
		if (k == GroupType.eBlue and isSuccess) or (k == GroupType.eRed and not isSuccess) then
			tempSuccess = true
		end

		local tempCard = self.mHeroList[v[self.mRound]]
		setMark(tempCard, tempSuccess)

		-- 失败的时候要加个效果
		if not tempSuccess then
			local tempSprite = ui.newSprite("zd_20.png")
			tempSprite:setPosition(cc.p(tempCard:getContentSize().width * 0.5, tempCard:getContentSize().height / 2))
			tempSprite:setScale(1.5)
			tempCard:addChild(tempSprite)
			tempSprite:runAction(cc.ScaleTo:create(0.15, 1))
		end
	end
end

function PetTeamHuntFightScene:setSkeletonSuccessOrFail( ... )
	local isSuccess = self.mData:isSuccessThisRound(self.mRound)

	local actionDoCount = 0
	for k, v in pairs(self.mFightSkeletons) do
		local tempSuccess = false
		if (k == GroupType.eBlue and isSuccess) or (k == GroupType.eRed and not isSuccess) then
			tempSuccess = true
		end

		v:setTimeScale(1.5)
		SkeletonAnimation.action({
			skeleton 		 = v, 
			action 			 = tempSuccess and "win" or "die",
			loop 			 = false,
			completeListener = function ( ... )
				actionDoCount = actionDoCount + 1
			end
		})
	end

	schedule(self.mNodeRoot, function ( ... )
		if actionDoCount == 2 then
			self.mNodeRoot:stopAllActions()
			self.mProgress = Fight_Progress.eNextRound
		end
	end, 0)
end

function PetTeamHuntFightScene:playFightEffect( ... )
	local fightPoint = {
		[GroupType.eBlue] = cc.pAdd(stayPoint[GroupType.eBlue], cc.p(60, 50)),
		[GroupType.eRed] = cc.pAdd(stayPoint[GroupType.eRed], cc.p(-60, 50))
	}

	-- 每回合战斗动画名
	local fightSkill = {
		[1] = "nuji",
		[2] = "pugong",
	}

	local moveDelay = 0.15
	local actionDoCount = 0
	for k, v in pairs(self.mFightSkeletons) do
		local aciontSequence = cc.Sequence:create(
			cc.MoveTo:create(moveDelay, fightPoint[k]),
			cc.CallFunc:create(function ( ... )
				local tempEffect = ui.newEffect({
					effectName  = "effect_fengyaozhandou",
					loop 		= false,
					endRelease  = true,
					position 	= cc.p(self.mSize.width / 2, self.mSize.height * 0.46),
				})
				self.mNodeRoot:addChild(tempEffect, 20)

				-- 播放战斗特效
				v:setTimeScale(1.5)
				SkeletonAnimation.action({
					skeleton 		 = v, 
					action 			 = fightSkill[self.mFightCount],
					loop 			 = false,
					completeListener = function ( ... )
						-- 减去血量
						local idx = GroupInfo[k][self.mRound]
						local subPercent = self.mUnitLostPercents[idx]
						v:setHpPercent(subPercent)

						local moveBackAction = cc.Sequence:create(
							cc.MoveTo:create(moveDelay * 0.5, stayPoint[k]),
							cc.CallFunc:create(function ( ... )
								actionDoCount = actionDoCount + 1
							end))
						v:runAction(moveBackAction)
					end
				})
			end))
		v:runAction(aciontSequence)
	end

	schedule(self.mNodeRoot, function ( ... )
		if actionDoCount == 2 then
			self.mNodeRoot:stopAllActions()
			self.mProgress = Fight_Progress.eFight
		end
	end, 0)
end

function PetTeamHuntFightScene:doFight( ... )
	-- 回合数的显示
	self.mRoundLabel = ui.newLabel({
		text 		= string.format(TR("%d/%d回合"), self.mRound, Fight_Rounds),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 32,
		outlineColor = ColorList.ccGray,
	})
	self.mRoundLabel:setPosition(cc.p(self.mSize.width / 2, 540))
	self.mNodeRoot:addChild(self.mRoundLabel)

	local function fightProgress( loopNode )
		if self.mProgress == Fight_Progress.eWait then

		elseif self.mProgress == Fight_Progress.eJump then
			self.mProgress = Fight_Progress.eWait
			self:jumpToFight()
		elseif self.mProgress == Fight_Progress.eFight then
			-- 每回合碰撞三次,每次碰到掉总共丢失血量的1 / 3
			self.mProgress = Fight_Progress.eWait
			self.mFightCount = self.mFightCount + 1
			if self.mFightCount > Fight_Count then
				self.mProgress = Fight_Progress.eThisRoundOver
				self.mFightCount = 0
				return
			end

			self:playFightEffect()
		elseif self.mProgress == Fight_Progress.eThisRoundOver then
			self.mProgress = Fight_Progress.eWait

			-- 添加胜负标记
			self:setCardSuccessOrFailMark()

			-- 角色死亡动作
			self:setSkeletonSuccessOrFail()
		elseif self.mProgress == Fight_Progress.eNextRound then
			self.mProgress = Fight_Progress.eJump
			self.mRound = self.mRound + 1
			if self.mRound > Fight_Rounds then
				self.mProgress = Fight_Progress.eFightOver
				return
			end

			for k, v in pairs(self.mFightSkeletons) do
				v:runAction(cc.Sequence:create(cc.FadeOut:create(0.15), cc.RemoveSelf:create()))
			end
			self.mFightSkeletons = {}

			self.mRoundLabel:setOpacity(0)
			self.mRoundLabel:runAction(cc.FadeIn:create(0.35))
			self.mRoundLabel:setString(string.format(TR("%d/%d回合"), self.mRound, Fight_Rounds))
		elseif self.mProgress == Fight_Progress.eFightOver then
			loopNode:stopAllActions()
			-- 展示战斗结算
			local layer = require("Pet.PetTeamHuntFightResultLayer").new()
			self:addChild(layer, 100)
		end
	end

	local loopNode = cc.Node:create()
	self.mNodeRoot:addChild(loopNode)

	schedule(loopNode, function ( ... )
		fightProgress(loopNode)
	end, 0)
end

return PetTeamHuntFightScene