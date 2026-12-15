--[[
    文件名: GuildPvpArmyLayer.lua
    描述：公会跨服战公会军团
    创建人：yuechunlin
    创建时间：2017.04.24
-- ]]

local GuildPvpArmyLayer = class("GuildPvpArmyLayer", function ( ... )
	local layer
	layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        onCloseCallback = function ( ... )
        	if layer.mIsNeedRefresh then
        		local _ = layer.mCallBack and layer.mCallBack()
        	end
           	layer:removeFromParent()
        end
    })
    layer.mBgSprite:setTexture("xsbz_1.jpg")
    layer.mBgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))
    return layer
end)

--[[
	GuildId 公会Id
]]
function GuildPvpArmyLayer:ctor( args )
	self.mGuildId = args and args.GuildId
	self.mFightRound = args and args.FightRound
	self.mCallBack = args and args.Callback

	-- 是否鼓舞了需要刷新钻石显示
	self.mIsNeedRefresh = false

	-- 是否是自己的公会,是否可以布阵	
	self.mIsSelfGuild = (self.mGuildId == NetworkResData:getPlayerInfo().GuildId)

	-- 如果是自己的公会是否可以布阵
	self.mCanAlterTeam = self.mIsSelfGuild
	if self.mCanAlterTeam then
		-- 自己的公会信息
		local tempPostId = NetworkResData:getGuildInfo().PlayerGuildInfo.PostId
		self.mCanAlterTeam = require("Guild.GuildCommonFunc").isHavePowerByJob(GuildAuth.eGuildBattleSetting, tempPostId)
	end

	self.mData = require("Guild.GuildPVP.GuildPvpCacheData")

	self:createUI()

	-- 公会的队伍信息
	self.mTeamInfo = {}

	-- 是自己的公会且公会在本轮的战斗列表中
	if self.mIsSelfGuild and self.mData:isGuildInBattle() then
		self.mData:requestBattleTeamInfo(self.mGuildId, function ( response )
			-- 处理下公会的组队信息
			self:dealGuildTeamInfo(response.GuildBattleTeam.PlayerInfo)
		
			-- 加载玩家组队信息
			self:loadTeamView()
	
			self.mData:requestGetInspireInfo(function ( response )
				self:dealGuildInSpireInfo(response)
	
				-- 加载玩家的鼓舞信息
				self:loadInspireView()
			end)
		end)
	else
		self.mData:requestGuildInfoInBattle(self.mFightRound, self.mGuildId, function ( isSuccess, response )
			if isSuccess then
				local tempData = {}
				for i,v in ipairs(response.GuildMembersInfo) do
					if v.GuildId == self.mGuildId then
						tempData = v
						break
					end
				end
	
				-- 处理军团信息
				self:dealGuildTeamInfo(cjson.decode(tempData.Member))
	
				self:loadTeamView()
			else
				self:removeFromParent()
			end
		end)
	end
end

function GuildPvpArmyLayer:createUI( ... )
	local titleLabel = ui.newLabel({
		text 		 = TR("公会军团"),
		font 		 = _FONT_PANGWA,
		size 		 = 32,
		needOutLine  = true,
		outlineColor = ColorList.ccGray,
	})
	titleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
	self.mBgSprite:addChild(titleLabel)

	self.mCellSize = cc.size(self.mBgSize.width, 130)
	self.mPlayerViewSize = cc.size(self.mCellSize.width / 4.5, self.mCellSize.height)
	self.mArmyPoints = {
		[self.mData.ArmyType.eTopArmy] 	  = cc.p(0, self.mBgSize.height * 0.6),
		[self.mData.ArmyType.eMiddleArmy] = cc.p(0, self.mBgSize.height * 0.35),
		[self.mData.ArmyType.eDownArmy]   = cc.p(0, self.mBgSize.height * 0.1),
	}

	local armyStr = {
		[self.mData.ArmyType.eTopArmy] 	  = TR("上军"),
		[self.mData.ArmyType.eMiddleArmy] = TR("中军"),
		[self.mData.ArmyType.eDownArmy]   = TR("下军")
	}
	for k, v in pairs(self.mArmyPoints) do
		local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = "ghfb_3.png",
            labelStr    = armyStr[k],
            fontSize    = 24,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            alignType   = ui.TEXT_ALIGN_CENTER,
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(v.x + 20, v.y + 130))
        self.mBgSprite:addChild(tempSprite)

        local tempSprite = ui.newScale9Sprite("gh_107.png")
        tempSprite:setContentSize(self.mCellSize)
        tempSprite:setAnchorPoint(cc.p(0.5, 0))
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, v.y - 5))
        self.mBgSprite:addChild(tempSprite)
	end

	--  是否可以布阵
	if self.mCanAlterTeam and self.mData:isGuildInBattle() then
		local descLabel = ui.newLabel({
            text            = TR("拖动玩家头像即可更换出战顺序"),
            size            = 24,
            font            = _FONT_PANGWA,
            outlineColor    = ColorList.ccOranger
        })
        descLabel:setScale(0.9)
        descLabel:setPosition(cc.p(self.mBgSize.width / 2, 30))
        self.mBgSprite:addChild(descLabel)

        descLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.ScaleTo:create(1,1),
            cc.ScaleTo:create(1,0.9)
        )))
	end
end

function GuildPvpArmyLayer:dealGuildTeamInfo( teamData )
	-- 清空数据
	self.mTeamInfo = {}

	-- 按照armytype处理teamInfo
	for _, v in ipairs(teamData or {}) do
		if not self.mTeamInfo[v.ArmyType] then
			self.mTeamInfo[v.ArmyType] = {}
		end
		self.mTeamInfo[v.ArmyType][v.LocationId] = v
	end
end

function GuildPvpArmyLayer:dealGuildInSpireInfo( tempData )
	self.mInSpireInfo = {}

	--  是否已经被鼓舞了
	self.mIfInSpire = false

	-- 按照armyType处理
	for _, v in ipairs(tempData.InspireInfo or {}) do
		self.mInSpireInfo[v.ArmyType] = v

		if v.IfInspire == true then
			self.mIfInSpire = true
		end
	end
end

function GuildPvpArmyLayer:getPlayerInfo( army, locationId )
	local tempArmyData = self.mTeamInfo[army]
	return tempArmyData and tempArmyData[locationId]
end

function GuildPvpArmyLayer:createPlayerView( playerInfo )
	local tempLayout = ccui.Layout:create()
	tempLayout:setContentSize(self.mPlayerViewSize)

	local function setPlayerView( playerInfo )
		if playerInfo and next(playerInfo) then
			local tempCard = require("Common.CardNode").new({
				isBigCard 	   = false,
			})
			tempCard:setHero({HeroModelId = playerInfo.HeadImageId}, {CardShowAttr.eBorder}, false, false, playerInfo.FashionId, nil)
			tempCard:setPosition(cc.p(70, self.mPlayerViewSize.height / 2))
			tempLayout:addChild(tempCard)
	
			local tempHeroModel = HeroModel.items[playerInfo.HeadImageId]
			local tempLabel = ui.newLabel({
				text 		= playerInfo.PlayerName or "",
				color 		= GetColorByQuality((tempHeroModel and tempHeroModel.quality) or 1, 1, true),
				needOutLine = true,
				font 		= _FONT_PANGWA,
			})
			tempLabel:setAnchorPoint(cc.p(0, 0.5))
			tempLabel:setPosition(cc.p(120, self.mPlayerViewSize.height * 0.7))
			tempLayout:addChild(tempLabel)
	
			tempLabel = ui.newLabel({
				text 		= TR("战力:") .. NumberToBigUnit(playerInfo.FAP, 1), 
				needOutLine = true,
				font 		= _FONT_PANGWA,
			})
			tempLabel:setAnchorPoint(cc.p(0, 0.5))
			tempLabel:setPosition(cc.p(120, self.mPlayerViewSize.height * 0.3))
			tempLayout:addChild(tempLabel)
		else
			local emptyView = cc.DrawNode:create(4)
			emptyView:setPosition(cc.p(70, self.mPlayerViewSize.height / 2))
			tempLayout:addChild(emptyView)
	
			emptyView:drawRect(cc.p(-42, -42), cc.p(42, 42), cc.c4f(1, 1, 1, 1))
		end
	end
	-- 创建
	setPlayerView(playerInfo)

	-- 重建
	function tempLayout:reSetPlayerView( playerInfo )
		self:removeAllChildren()
		setPlayerView(playerInfo)
	end

	function tempLayout:setArmy(army) self.mArmy = army end
	function tempLayout:setLocationId(locationId) self.mLocationId = locationId end
	function tempLayout:getArmy() return self.mArmy end
	function tempLayout:getLocationId() return self.mLocationId end

	return tempLayout
end

function GuildPvpArmyLayer:showChangePlayer( )
	local tempCombatList = {}
	for _, v in pairs(self.mTeamInfo) do
		for _, playerInfo in pairs(v) do
			tempCombatList[playerInfo.PlayerId] = 1
		end
	end

	local tempLayer = require("Guild.GuildPVP.GuildPvpChangePlayerLayer").new({
		comBatList = tempCombatList,
		callback   = function ( playerId )
			local tempSortList = {}
			for k, v in pairs(self.mTeamInfo) do
				for _, playerInfo in pairs(v) do
					local tempData = {
						ArmyType   = playerInfo.ArmyType,
       		           	LocationId = playerInfo.LocationId,
       		           	PlayerId   = playerInfo.PlayerId,
					}
					if k == self.mSelectedArmy and self.mSelectedLocationId == playerInfo.LocationId then
						tempData.PlayerId = playerId
					end
					table.insert(tempSortList, tempData)
				end
			end
			
			table.sort(tempSortList, function ( l, r )
				if l.ArmyType ~= r.ArmyType then
					return l.ArmyType < r.ArmyType
				else
					return l.LocationId < r.LocationId
				end
			end)

			self.mData:requestAlterTeam(self.mGuildId, cjson.encode(tempSortList), function ( isSuccess, response )
				if isSuccess then
					self:dealGuildTeamInfo(response.GuildBattleTeam.PlayerInfo)

					local tempLayout = nil
					for _, v in pairs(self.mPlayerNodeList) do
						for _, item in pairs(v) do
							if item:getArmy() == self.mSelectedArmy and item:getLocationId() == self.mSelectedLocationId then
								tempLayout = item
								break
							end
						end
					end

					if tempLayout then
						tempLayout:reSetPlayerView(self:getPlayerInfo(self.mSelectedArmy, self.mSelectedLocationId))
					end
				end
			end)
		end
	})
	self:addChild(tempLayer)
end

function GuildPvpArmyLayer:showPlayerFormation( )
	local playerInfo = self:getPlayerInfo(self.mSelectedArmy, self.mSelectedLocationId)

	if NetworkResData:getPlayerInfo().PlayerId == playerInfo.PlayerId then
		local tempLayer = require("Formation.MyFormationLayer").new({
            isMyself      =  true, -- 是不是玩家自己
        })
        self:addChild(tempLayer)
	else
		-- 判断是否是跨服的数据
		LoadingWait:begin()
    	HttpRequest("Slot", "SlotFormations", {playerInfo.PlayerId}, function(retVal)
    		LoadingWait:ends()
    	    if retVal and retVal.Status == 0 then
    	        local layer = require("Formation.PlayerFormationLayer").new({
    	        	isMyself      = false,
    	            formationInfo = retVal.Value,
    	            battleSkills  = retVal.SkillInfos,
    	            combatPet 	  = retVal.Value.CombatPet,
    	        })
    	        self:addChild(layer)
    	    end
    	end)
	end
end

function GuildPvpArmyLayer:showPlayerMenu( army, locationId )
	self.mSelectedArmy = army
	self.mSelectedLocationId = locationId

	if tolua.isnull(self.mPlayerMenu) then
		self.mPlayerMenu = ui.newScale9Sprite("gh_108.png")
		self.mPlayerMenu:setPreferredSize(cc.size(140, 120))
		self.mBgSprite:addChild(self.mPlayerMenu, 25)

		local formationBtn = ui.newButton({
			normalImage = "c_8.png",
			text 		= TR("阵 容"),
			scale 		= 0.8,
			position 	= cc.p(60, 90),
			clickAction = function ( ... )
				self.mPlayerMenu:stopAllActions()
				self.mPlayerMenu:setVisible(false)

				self:showPlayerFormation()
			end
		})
		formationBtn:setPosition(cc.p(85, 85))
		self.mPlayerMenu:addChild(formationBtn)

		local changeBtn = ui.newButton({
			normalImage = "c_8.png",
			text 		= TR("更 换"),
			scale 		= 0.8,
			position 	= cc.p(60, 40),
			clickAction = function ( ... )
				self.mPlayerMenu:stopAllActions()
				self.mPlayerMenu:setVisible(false)

				if self.mData:canOpreateBattleTeam() then
					self:showChangePlayer()
				else
					ui.showFlashView({text = TR("正在准备战斗, 不能更换哦！")})
				end
			end	
		})
		changeBtn:setPosition(cc.p(85, 30))
		self.mPlayerMenu:addChild(changeBtn)
	end

	local tempPoint = self.mArmyPoints[army]
	local tempX = tempPoint.x + (locationId - 1) * self.mPlayerViewSize.width + 120
	local tempY = tempPoint.y + self.mPlayerViewSize.height - 40

	self.mPlayerMenu:setAnchorPoint(cc.p(0, 1))
	self.mPlayerMenu:setPosition(cc.p(tempX, tempY))
	self.mPlayerMenu:setVisible(true)
	self.mPlayerMenu:setOpacity(255)
	
	self.mPlayerMenu:runAction(cc.Sequence:create(
		cc.DelayTime:create(3),
		cc.FadeOut:create(0.1),
		cc.CallFunc:create(function ( ... )
			self.mPlayerMenu:setVisible(false)
		end)))
end

-- 加载玩家信息展示
function GuildPvpArmyLayer:loadTeamView( ... )
	-- 保存玩家信息的节点
	self.mPlayerNodeList = {}

	-- 创建玩家信息的展示
	for k = 1, 3 do
		local v = self.mTeamInfo[k]
		if v or self.mCanAlterTeam then
			v = v or {}
			-- 某个军团的坐标起始点
			local tempPoint = self.mArmyPoints[k]
			for i = 1, self.mData.ArmyCount do
				local tempData = v[i]
				if tempData or self.mCanAlterTeam then
					local tempLayout = self:createPlayerView(tempData)
					tempLayout:setArmy(k)
					tempLayout:setLocationId(i)
					tempLayout:setPosition(cc.p(tempPoint.x + (i - 1) * self.mPlayerViewSize.width, tempPoint.y))
					self.mBgSprite:addChild(tempLayout, 5)

					if not self.mPlayerNodeList[k] then
						self.mPlayerNodeList[k] = {}
					end
					table.insert(self.mPlayerNodeList[k], tempLayout)
				end
			end
		end
	end

	if self.mCanAlterTeam and self.mData:isGuildInBattle() then
		-- 注册移动事件，交换顺序
		self:registerMovePlayerEvent()
	elseif self.mIsSelfGuild then
		-- 注册点击事件，查看玩家信息
		for k, v in pairs(self.mPlayerNodeList) do
			for _, tempLayout in ipairs(v) do
				tempLayout:setTouchEnabled(true)
				tempLayout:addTouchEventListener(function ( pSender, eventType )
					if eventType == ccui.TouchEventType.ended or ccui.TouchEventType.canceled then
						local beginPos = pSender:getTouchBeganPosition()
            			local endPos = pSender:getTouchEndPosition()
            			local distance = math.sqrt(math.pow(endPos.x - beginPos.x, 2) + math.pow(endPos.y - beginPos.y, 2))
            			if distance < (40 * Adapter.MinScale) then
            			    playEffect("sound_dianji.mp3")

            			    pSender:setTouchEnabled(false)

            			    self.mSelectedArmy = tempLayout:getArmy()
            			    self.mSelectedLocationId = tempLayout:getLocationId()
            			    self:showPlayerFormation()
            			    pSender:setTouchEnabled(true)
            			end
					end
				end)
			end
		end
	end
end

-- 注册移动事件,来交换玩家之间的顺序或者军队类型
function GuildPvpArmyLayer:registerMovePlayerEvent( ... )
	-- 回原位
	local function reSetPoint( nodeList )
		for _, v in ipairs(nodeList) do
			local tempArmy = v:getArmy()
			local tempLocationId = v:getLocationId()
			local tempPoint = self.mArmyPoints[tempArmy]

			v:runAction(cc.Sequence:create(
				cc.MoveTo:create(0.15, cc.p(tempPoint.x + (tempLocationId - 1) * self.mPlayerViewSize.width, tempPoint.y)),
				cc.CallFunc:create(function ( ... )
					v:setLocalZOrder(5)
				end)
			))
		end
	end

	-- 交换顺序
	local function swapSort( l, r )
		local lArmy = l:getArmy()
		local lLocationId = l:getLocationId()
		local rArmy = r:getArmy()
		local rLocationId = r:getLocationId()

		local lIdx = 0
		local rIdx = 0
		local tempIdx = 1

		local tempSortList = {}
		for k, v in pairs(self.mTeamInfo) do
			for _, playerInfo in pairs(v) do
				lIdx = (lArmy == playerInfo.ArmyType and lLocationId == playerInfo.LocationId) and tempIdx or lIdx
				rIdx = (rArmy == playerInfo.ArmyType and rLocationId == playerInfo.LocationId) and tempIdx or rIdx

				table.insert(tempSortList, {
					ArmyType   = playerInfo.ArmyType,
                   	LocationId = playerInfo.LocationId,
                   	PlayerId   = playerInfo.PlayerId,
				})
				tempIdx = tempIdx + 1
			end
		end

		if lIdx == 0 and rIdx == 0 then
			reSetPoint({l, r})
			return
		end

		if tempSortList[lIdx] then
			tempSortList[lIdx].ArmyType = rArmy
			tempSortList[lIdx].LocationId = rLocationId
		end

		if tempSortList[rIdx] then
			tempSortList[rIdx].ArmyType = lArmy
			tempSortList[rIdx].LocationId = lLocationId
		end

		table.sort(tempSortList, function ( l, r )
			if l.ArmyType ~= r.ArmyType then
				return l.ArmyType < r.ArmyType
			else
				return l.LocationId < r.LocationId
			end
		end)

		self.mData:requestAlterTeam(self.mGuildId, cjson.encode(tempSortList), function ( isSuccess, response )
			if isSuccess then
				self:dealGuildTeamInfo(response.GuildBattleTeam.PlayerInfo)

				-- 交换按钮table的顺序
				l:setArmy(rArmy)
				l:setLocationId(rLocationId)

				r:setArmy(lArmy)
				r:setLocationId(lLocationId)

				reSetPoint({l, r})
			else
				reSetPoint({l, r})
			end
		end)
	end

	-- 处理出战顺序的移动
	local pSenderPos = cc.p(0, 0)
	local startPos = cc.p(0, 0)

	local function eventCallback( pSender, eventType, armyType )
		if eventType == ccui.TouchEventType.began then
			-- 关闭玩家的菜单
			if not tolua.isnull(self.mPlayerMenu) then
				self.mPlayerMenu:stopAllActions()
				self.mPlayerMenu:setVisible(false)
			end

			pSender:setLocalZOrder(10)
			startPos = pSender:getTouchBeganPosition()
			pSenderPos.x, pSenderPos.y = pSender:getPosition()

		elseif eventType == ccui.TouchEventType.moved then
			local tempX = pSenderPos.x + pSender:getTouchMovePosition().x - startPos.x
			local tempY = pSenderPos.y + pSender:getTouchMovePosition().y - startPos.y
            pSender:setPosition(cc.p(tempX, tempY))

		elseif eventType == ccui.TouchEventType.canceled or eventType == ccui.TouchEventType.ended then
			local function halfRectIntersection( v )
                local pSenderSize = pSender:getContentSize()
                pSenderPos.x, pSenderPos.y = pSender:getPosition()
                local pSenderRect = cc.rect(pSenderPos.x, pSenderPos.y, pSenderSize.width, pSenderSize.height)

                local vSize = v:getContentSize()
                local vX,vY = v:getPosition()
                local vRect = cc.rect(vX, vY, vSize.width, vSize.height)

                -- 判断相交区域是否大于一半
                local intersection = cc.rectIntersection(pSenderRect, vRect)
                if intersection.width > 0 and intersection.height > 0 and intersection.width * intersection.height >= vSize.width * vSize.height / 2 then
                    return true
                end
                return false
            end

           	for k, v in pairs(self.mPlayerNodeList) do
           		for _, node in ipairs(v) do
           			if node ~= pSender and halfRectIntersection(node) then
           				if not self.mData:canOpreateBattleTeam() then
							ui.showFlashView({text = TR("正在准备战斗, 不能更换出战位置哦！")})
							reSetPoint({pSender})
							return
						end

           				swapSort(pSender, node)
           				return
           			end
           		end
           	end

           	local tempArmy = pSender:getArmy()
           	local tempLocationId = pSender:getLocationId()
           	-- 不是空位
           	if self:getPlayerInfo(tempArmy, tempLocationId) then
           		local endPos = pSender:getTouchEndPosition()
            	local distance = math.sqrt(math.pow(endPos.x - startPos.x, 2) + math.pow(endPos.y - startPos.y, 2))
            	if distance < 40 then
            	    playEffect("sound_dianji.mp3")
            	    self:showPlayerMenu(tempArmy, tempLocationId)
            	end
            end

            -- 回原位
            reSetPoint({pSender})
		end
	end

	-- 添加事件处理
	for k, v in pairs(self.mPlayerNodeList) do
		for _, node in ipairs(v) do
			node:setTouchEnabled(true)
			node:addTouchEventListener(function ( pSender, eventType )
				eventCallback(pSender, eventType, k)
			end)
		end
	end
end

-- 创建公会战鼓舞信息的显示
function GuildPvpArmyLayer:loadInspireView( ... )
	local function showCostTips( callback )
		local inspireCost = AnalysisStrResList(GuildWarfareConfig.items[1].spending)[1]
		local tempLayer
        tempLayer = require("Common.MessageBoxLayer").new({
           	bgImage     	= "c_43.png",
           	title       	= TR("提示"),
           	leftBtnTitle  	= TR("确定"),
           	rightBtnTitle   = TR("取消"),
           	content     	= string.format(TR("鼓舞将提高公会成员攻防基础属性,需要花费{%s}{06FF00}%d{000000},你确定要鼓舞吗?"),
           	    getDaibiImage(inspireCost.resourcetypeSub, inspireCost.modelId), inspireCost.count),
           	leftBtnCallback = function ( ... )
           	    tempLayer:removeFromParent()
           	    if NetworkResData:getPlayerAttr(inspireCost.resourcetypeSub) < inspireCost.count then
           	        ShowBuyDiamondHint()
           	        return
           	    end
           	    local _ = callback and callback()
           	end,
           	rightBtnCallback = function ( ... )
           	    tempLayer:removeFromParent()
           	end
        })
        self:addChild(tempLayer)
	end

	for k, v in pairs(self.mInSpireInfo) do
		local tempPoint = self.mArmyPoints[k]

		local tempInspireCountLabel = ui.newLabel({
			text 		= string.format(TR("鼓舞%d次"), v.InspireCount),
			font 		= _FONT_PANGWA,
			color 		= ColorList.ccGold,
			needOutLine = true,
			size 		= 22,
		})
		tempInspireCountLabel:setPosition(cc.p(self.mBgSize.width - 70, tempPoint.y + 95))
		self.mBgSprite:addChild(tempInspireCountLabel, 20)

		local tempInSpireBtn = ui.newButton({
			normalImage = "ghboss_1.png",
			clickAction = function ( ... )
				if not self.mData:canOpreateBattleTeam() then
					ui.showFlashView({text = TR("正在准备战斗, 不能鼓舞哦！")})
					return
				end

				if self.mIfInSpire then
					ui.showFlashView({text = TR("你已经鼓舞了哦！")})
					return
				end

				showCostTips(function ( ... )
					self.mData:requestInspire(v.ArmyType, function ( response )
						self.mIsNeedRefresh = true
						self:dealGuildInSpireInfo(response)
						tempInspireCountLabel:setString(string.format(TR("鼓舞%d次"), self.mInSpireInfo[k].InspireCount))
						ui.showFlashView({text = TR("鼓舞军团成功!")})
					end)
				end)
			end
		})
		tempInSpireBtn:setPosition(cc.p(self.mBgSize.width - 70, tempPoint.y + 55))
		self.mBgSprite:addChild(tempInSpireBtn, 15)
	end
end

return GuildPvpArmyLayer