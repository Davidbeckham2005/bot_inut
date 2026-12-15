--[[
    文件名: GuildPvpFightReplayLayer.lua
    描述：公会跨服战战斗过程回放
    创建人：yuechunlin
    创建时间：2017.05.02
-- ]]

-- 阵营类型
local GroupType = {
	eBlue 	= 1,
	eRed 	= 2,
}

-- 人物停留的时候的坐标
local  StayPoint = {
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
	eFightStart    = 7,
}

local GuildPvpFightReplayLayer = class("GuildPvpFightReplayLayer", function ( ... )
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        needDealMargin  = true,
        title 			= TR("战斗回放"),
    })
end)

function GuildPvpFightReplayLayer:ctor( args )
	self.mGuildInfo = args and args.GuildInfo
	self.mBattleRecord = args and args.BattleRecord

	self.mPlayerCards = {}
	self.mSkeletons = {}

	-- 需要分别计算双方的对战回合
	self.mFightRound = {
		[GroupType.eBlue] = {
			FightIdx = 1,  			-- 战斗到第几个玩家
			FightCount = 1,         -- 当前玩家战斗了几次
		},
		[GroupType.eRed] = {
			FightIdx = 1,
			FightCount = 1,
		},
	}

	self:createUI()
	self:createPlayerCards()

	self:doFight()
end

function GuildPvpFightReplayLayer:createUI( ... )
	local tempSprite = ui.newScale9Sprite("xcw_09.png")
    tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.98, 575))
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.46))
    self.mBgSprite:addChild(tempSprite)

    self.mCardViewSize = cc.size(145, 500)

    local function createCellBg( cellCount )
    	local tempLayout = ccui.Layout:create()
    	tempLayout:setContentSize(cc.size(145, 545))
    	tempLayout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        tempLayout:setBackGroundColor(cc.c3b(0, 0, 0))
        tempLayout:setBackGroundColorOpacity(80)

        local tempSprite = cc.DrawNode:create()
    	tempLayout:addChild(tempSprite)
    	tempSprite:drawRect(cc.p(0, 0), cc.p(145, 545), cc.c4f(0, 0, 0, 1))

    	local tempCellH = (545 - 45) / cellCount
    	for i = 1, cellCount do
    		local tempLine = cc.DrawNode:create()
    		tempLine:setPosition(cc.p(0, i * tempCellH))
    		tempLayout:addChild(tempLine)
    		tempLine:drawLine(cc.p(0, 0), cc.p(145, 0), cc.c4f(0, 0, 0, 1))
    	end

        return tempLayout
    end

    local tempPoint = {cc.p(25, 23), cc.p(966, 23)}
    local tempColor = {
    	{
    		color = ColorList.ccBlue,
    		outlineColor = ColorList.ccPurple,
    	},
    	{
    		color = cc.c3b(255, 50, 50),
    		outlineColor = cc.c3b(50, 50, 50),
    	},
    }

    for i, v in ipairs(self.mBattleRecord) do
    	tempSprite = createCellBg(#v.Member)
    	tempSprite:setPosition(tempPoint[i])
    	self.mBgSprite:addChild(tempSprite, 5)

    	local tempLabel = ui.newLabel({
    		text 		= self.mGuildInfo[v.GuildId].GuildName,
    		color 		= tempColor[i].color,
    		font 		= _FONT_PANGWA,
    		needOutLine = true,
    		size 		= 28,
    		outlineColor = tempColor[i].outlineColor,
    	})
    	tempLabel:setPosition(cc.p(72, 520))
    	tempSprite:addChild(tempLabel, 5)
    end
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

	local quality = GetResourceQuality(ResourcetypeSub.eHero, playerInfo.HeroModelId)
	tempLabel = ui.newLabel({
		text 		= playerInfo.PlayerName,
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
    	tempData.heroModelID = playerInfo.HeadImageId
    end
	local tempSkeleton = figure.createFigure(tempData)

    return tempSkeleton
end

-- 创建玩家的卡牌显示
function GuildPvpFightReplayLayer:createPlayerCards( ... )
	local tempPoint = {
		[GroupType.eBlue] = cc.p(97, 23),
		[GroupType.eRed]  = cc.p(1039, 23),
	}

	for group, v in ipairs(self.mBattleRecord) do
		-- 分组保存card节点
		self.mPlayerCards[group] = {}

		local cellW = self.mCardViewSize.width
		local cellH = self.mCardViewSize.height / (#v.Member)

		local tempScale = (#v.Member == 4 and 0.8 or 1)

		for idx, player in ipairs(v.Member) do
			local tempCard = createPlayerCard(player)
			tempCard:setPosition(cc.p(tempPoint[group].x, tempPoint[group].y + self.mCardViewSize.height - (idx - 1) * cellH - 5))
			tempCard:setAnchorPoint(cc.p(0.5, 1))
			tempCard:setScale(tempScale)
			tempCard:setOpacity(0)
			self.mBgSprite:addChild(tempCard, 10)

			table.insert(self.mPlayerCards[group], tempCard)
		end
	end

	local tempDelay = 0.25
	local fadeInTime = 0.15
	local longerTime = 0

	for _, v in pairs(self.mPlayerCards) do
		longerTime = math.max(longerTime, #v * tempDelay + fadeInTime)
		for idx, tempCard in ipairs(v) do
			tempCard:runAction(cc.Sequence:create(
				cc.DelayTime:create(idx * tempDelay), 
				cc.FadeIn:create(fadeInTime)))
		end
	end

	performWithDelay(self.mBgSprite, function ( ... )
		self.mProgress = Fight_Progress.eFightStart
	end, longerTime)
end

-- 创建玩家骨骼显示
function GuildPvpFightReplayLayer:jumpToFight( group, round )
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

	local tempCard = self.mPlayerCards[group][round]
	local tempInfo = self.mBattleRecord[group].Member[round]

	-- 根据阵营分别创建我方和敌方
	local x, y = tempCard:getPosition()
	local endPoint = StayPoint[group]
	local midPoint = cc.pMidpoint(cc.p(x, y), endPoint)
	local controller1 = cc.pAdd(midPoint, cc.p(0, 100))
	local bezierConfig = {controller1, controller1, endPoint}

	local tempSkeleton = createPlayerSkeleton(tempInfo)
	tempSkeleton:setScale(0)
	tempSkeleton:setPosition(cc.p(x, y))
	self.mBgSprite:addChild(tempSkeleton, 10)

	if group == GroupType.eRed then
		-- 红色方做个Y轴的翻转
		tempSkeleton:setRotation3D(cc.vec3(0, 180, 0))
	end

	local effectStr = getEffectByColorLv(tempInfo.HeadImageId)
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
	self.mSkeletons[group] = tempSkeleton
	
	if tolua.isnull(self.mVsSprite) then
		self.mVsSprite = ui.newSprite("xcw_05.png")
		self.mVsSprite:setOpacity(0)
		self.mVsSprite:setScale(2.5)
		self.mVsSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.5))
		self.mBgSprite:addChild(self.mVsSprite, 15)
	
		-- 事件处理
		performWithDelay(self.mBgSprite, function ( ... )
			self.mVsSprite:runAction(cc.FadeIn:create(0.15))
			self.mVsSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15, 1), cc.CallFunc:create(function ( ... )
				self.mProgress = Fight_Progress.eFight
			end), cc.DelayTime:create(0.3), cc.FadeOut:create(0.15), cc.RemoveSelf:create()))
		end, tempDelay)
	end
end

-- 卡牌上添加胜负的标记
function GuildPvpFightReplayLayer:setCardSuccessOrFailMark( group, round, isSuccess )
	local function setMark( tempCard, markFile )
		local tempSprite = ui.newSprite(markFile)
		tempSprite:setScale(2)
		tempSprite:setPosition(cc.p(20, tempCard:getContentSize().height * 0.75))
		tempCard:addChild(tempSprite, 5)
		tempSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15, 1), cc.CallFunc:create(function ( ... )
			tempCard:setLocalZOrder(1)
		end)))
	end

	local fileStr = isSuccess and "xcw_03.png" or "xcw_04.png"
	local tempCard = self.mPlayerCards[group][round]
	setMark(tempCard, fileStr)

	-- 失败的时候要加个效果
	if not isSuccess then
		local tempSprite = ui.newSprite("zd_20.png")
		tempSprite:setPosition(cc.p(tempCard:getContentSize().width * 0.5, tempCard:getContentSize().height / 2))
		tempSprite:setScale(1.5)
		tempCard:addChild(tempSprite)
		tempSprite:runAction(cc.ScaleTo:create(0.15, 1))
	end
end

-- 播放胜利或者失败的动作
function GuildPvpFightReplayLayer:setSkeletonSuccessOrFail( group, isSuccess )
	local actionDoCount = 0

	local tempSkeleton = self.mSkeletons[group]
	tempSkeleton:setTimeScale(1.5)
	SkeletonAnimation.action({
		skeleton 		 = tempSkeleton, 
		action 			 = isSuccess and "win" or "die",
		loop 			 = false,
		completeListener = function ( ... )
			if not isSuccess then
				tempSkeleton:removeFromParent()
				self.mProgress = Fight_Progress.eNextRound
			end
		end
	})
end

-- 播放战斗的特效
function GuildPvpFightReplayLayer:playFightEffect( ... )
	local fightPoint = {
		[GroupType.eBlue] = cc.pAdd(StayPoint[GroupType.eBlue], cc.p(60, 50)),
		[GroupType.eRed] = cc.pAdd(StayPoint[GroupType.eRed], cc.p(-60, 50))
	}

	-- 每回合战斗动画名
	local fightSkill = {
		[1] = "nuji",
		[2] = "pugong",
	}

	local moveDelay = 0.15
	local actionDoCount = 0
	for k, v in pairs(self.mSkeletons) do
		local aciontSequence = cc.Sequence:create(
			cc.MoveTo:create(moveDelay, fightPoint[k]),
			cc.CallFunc:create(function ( ... )
				local tempEffect = ui.newEffect({
					effectName  = "effect_fengyaozhandou",
					loop 		= false,
					endRelease  = true,
					position 	= cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.46),
				})
				self.mBgSprite:addChild(tempEffect, 20)

				-- 播放战斗特效
				v:setTimeScale(1.5)
				SkeletonAnimation.action({
					skeleton 		 = v, 
					action 			 = "pugong",
					loop 			 = false,
					completeListener = function ( ... )
						local moveBackAction = cc.Sequence:create(
							cc.MoveTo:create(moveDelay * 0.5, StayPoint[k]),
							cc.CallFunc:create(function ( ... )
								actionDoCount = actionDoCount + 1
							end))
						v:runAction(moveBackAction)
					end
				})
			end))
		v:runAction(aciontSequence)
	end

	schedule(self.mBgSprite, function ( ... )
		if actionDoCount == 2 then
			self.mBgSprite:stopAllActions()
			self.mProgress = Fight_Progress.eThisRoundOver
		end
	end, 0)
end

-- 获取当前战斗的结果
function GuildPvpFightReplayLayer:getFightResult( group ,roundInfo )
	local tempPlayerInfo = self.mBattleRecord[group].Member[roundInfo.FightIdx]
	return tempPlayerInfo.Result[roundInfo.FightCount]
end

-- 修改当前战斗的蓝红方战斗Idx,以及战斗数
function GuildPvpFightReplayLayer:modifyFightInfo( ... )
	for k, v in pairs(self.mFightRound) do
		local result = self:getFightResult(k, v)
		if result then
			self.mFightRound[k].FightCount = self.mFightRound[k].FightCount + 1
		else
			self.mFightRound[k].FightIdx = self.mFightRound[k].FightIdx + 1
			self.mFightRound[k].FightCount = 1
		end
	end
end

-- 检查当前战斗是否结束
function GuildPvpFightReplayLayer:checkFightOver( ... )
	local isOver, loseGroup = false, 0
	for i, v in ipairs(self.mBattleRecord) do
		if self.mFightRound[i].FightIdx > #v.Member then
			isOver = true
			loseGroup = i
			break
		end
	end
	return isOver, loseGroup
end

-- 展示战斗结束效果
function GuildPvpFightReplayLayer:showFightResult( ... )
	local tempLayer = require("Common.ModalColorLayer").new({
        bgImage        = "zdjs_5.png",
        closeBtnImage  = "",
    })
    self:addChild(tempLayer)

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    local splitStats = (lastStats ~= nil)
    local leftX = splitStats and Adapter.SafePosX(275) or display.cx
    local effScale = splitStats and (0.84 * (Adapter.SafeMinScale or Adapter.MinScale)) or Adapter.MinScale

    local tempEffect = ui.newEffect({
        parent      = tempLayer,
        effectName  = "effect_ui_zhandoushengli",
        animation   = "xunzhuan",
        position    = cc.p(leftX, Adapter.AutoPosY(450)),
        loop        = true,
        endRelease  = false
    })
    tempEffect:setScale(effScale)

    tempEffect = ui.newEffect({
        parent      = tempLayer,
        effectName  = "effect_ui_zhandoushengli",
        animation   = "zhandoushengli",
        position    = cc.p(leftX, Adapter.AutoPosY(485)),
        loop        = false,
        endRelease  = false,
    })
    tempEffect:setScale(effScale)

    local tempLabel = ui.newLabel({
    	text 		= TR("恭喜获得此军团战胜利"),
    	size 		= splitStats and 23 or 26,
    	font        = _FONT_PANGWA,
    	color 		= ColorList.ccGold,
    	needOutLine = true,
    })
    tempLabel:setPosition(cc.p(leftX, Adapter.AutoPosY(355)))
    tempLayer:addChild(tempLabel)

    local winGuildId = table.foreach(self.mBattleRecord, function ( k, v )
    	if v.IsWin == true then
    		return v.GuildId
    	end
    end)

    local tempGuildInfo = self.mGuildInfo[winGuildId]
    local tempLabel = ui.newLabel({
        text        = tempGuildInfo and tempGuildInfo.GuildName or "",
        font        = _FONT_PANGWA,
        size 		= 25,
        needOutLine = true,
    })
    tempLabel:setPosition(cc.p(leftX, Adapter.AutoPosY(295)))
    tempLayer:addChild(tempLabel)

    tempLabel = ui.newLabel({
        text        = tempGuildInfo and tempGuildInfo.Zone or "",
        font        = _FONT_PANGWA,
        size 		= 23,
        needOutLine = true,
    })
    tempLabel:setPosition(cc.p(leftX, Adapter.AutoPosY(255)))
    tempLayer:addChild(tempLabel)

    local tempSureBtn = ui.newButton({
    	normalImage = "c_8.png",
    	text 		= TR("确 定"),
    	clickAction = function ( ... )
    		self:removeFromParent()
    	end
    })
    tempSureBtn:setPosition(cc.p(leftX, Adapter.AutoPosY(100)))
    tempLayer:addChild(tempSureBtn)

    if splitStats then
        local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
            stats     = lastStats,
            allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
            enemyName = "Quân Đoàn Địch",
            isWin     = true,
            width     = 626,
            height    = 544,
        })
        inlineStats:setPosition(Adapter.SafePos(816, 326))
        inlineStats:setScale(Adapter.SafeMinScale or Adapter.MinScale)
        tempLayer:addChild(inlineStats, 15)
    end
end

-- 开始战斗
function GuildPvpFightReplayLayer:doFight( ... )
	local function fightProgress( loopNode )
		if self.mProgress == Fight_Progress.eFightStart then
			self.mProgress = Fight_Progress.eWait

			for k, v in pairs(self.mFightRound) do
				self:jumpToFight(k, v.FightIdx)
			end
		elseif self.mProgress == Fight_Progress.eWait then

		elseif self.mProgress == Fight_Progress.eJump then
			self.mProgress = Fight_Progress.eWait

			-- 显示当前胜负
			for k, v in pairs(self.mFightRound) do
				if tolua.isnull(self.mSkeletons[k]) then
					self:jumpToFight(k, v.FightIdx)
				end
			end
		elseif self.mProgress == Fight_Progress.eFight then
			self.mProgress = Fight_Progress.eWait
			
			self:playFightEffect()
		elseif self.mProgress == Fight_Progress.eThisRoundOver then
			self.mProgress = Fight_Progress.eWait

			-- 显示当前胜负
			for k, v in pairs(self.mFightRound) do
				local result = self:getFightResult(k, v)
				if not result then
					-- 添加胜负标记
					self:setCardSuccessOrFailMark(k, v.FightIdx, result)
				end
				-- 角色死亡动作
				self:setSkeletonSuccessOrFail(k, result)
			end
		elseif self.mProgress == Fight_Progress.eNextRound then
			self:modifyFightInfo()

			local isOver, loseGroup = self:checkFightOver()
			if isOver then
				self.mProgress = Fight_Progress.eFightOver
				return
			end

			self.mProgress = Fight_Progress.eJump
		elseif self.mProgress == Fight_Progress.eFightOver then
			loopNode:stopAllActions()
			-- 展示战斗结算
			self:showFightResult()
		end
	end

	local loopNode = cc.Node:create()
	self.mBgSprite:addChild(loopNode)

	schedule(loopNode, function ( ... )
		fightProgress(loopNode)
	end, 0)
end

return GuildPvpFightReplayLayer