--[[
    文件名: GuildPvpScene.lua
    描述：公会跨服战
    创建人：yuechunlin
    创建时间：2017.04.21
--]]

local OpreateTag = {
	eBattleTeam = 1,
	eBattleRecord = 2,
}

local GuildPvpScene = class("GuildPvpScene", function ( ... )
	return ui.newScene()
end)

function GuildPvpScene:ctor( ... )
	self.mData = require("Guild.GuildPVP.GuildPvpCacheData")
	self.mData:init()
	self.mSelectedRound = self.mData:getCurrFightRound()
	if not self.mSelectedRound or self.mSelectedRound < 0 then
		self.mSelectedRound = self.mData.Round.eRound_32
	end

	-- 保存下某些需要用到的按钮
	self.mOpreateNode = {}

	self:createUI()

	--local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
	--local time = os.date("*t", NetworkResData:getCurrentTime())
	--local timeLabel = ui.newLabel({
	--	text 		= string.format("星期%d,%02d:%02d:%02d", week, time.hour, time.min, time.sec),
	--	color 		= ColorList.ccGreen,
	--	needOutLine = true,
	--	font 		= _FONT_PANGWA,
	--})
	--timeLabel:setAnchorPoint(cc.p(1, 0))
	--timeLabel:setPosition(cc.p(self.mSize.width, 5))
	--self.mNodeRoot:addChild(timeLabel)
--
	--schedule(timeLabel, function ( ... )
	--	local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
	--	local time = os.date("*t", NetworkResData:getCurrentTime())
	--	timeLabel:setString(string.format("星期%d,%02d:%02d:%02d", week, time.hour, time.min, time.sec))
	--end, 1)

	self.mData:getTotalInfo(self.mSelectedRound, function ( retVal )
		self:visibleOpreateBtn()
		self:createPageView()
	end)
end

function GuildPvpScene:createUI( ... )
	-- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
        	self.mData:clear()
            game.replaceScene(require("Guild.GuildHomeScene").new())
        end
    })
    self:addChild(layer)

    layer.mBgSprite:setTexture("jd_8.jpg")
    layer.mBgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    -- 段位标题背景图
    local tempSprite = ui.newSprite("kfpw_22.png")
    tempSprite:setPosition(cc.p(self.mSize.width / 2, self.mSize.height * 0.95))
    self.mNodeRoot:addChild(tempSprite)

    local tempLab = ui.newLabel({
        text         = TR("公会跨服战"),
        size         = 32,
        color        = ColorList.ccGold,
        needOutLine  = true,
        outlineColor = cc.c3b(50, 50, 50),
        outlineSize  = 2,
        font         = _FONT_PANGWA,
    })
    tempLab:setPosition(cc.p(tempSprite:getContentSize().width / 2, 30))
    tempSprite:addChild(tempLab)

    -- 排名
	local tempBtnInfo = {
        { -- 排名
            normalImage = "c_50054.png",
            scale 		= 0.85,
            position    = cc.p(60, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Guild.GuildPVP.GuildPvpRankLayer").new()
                self:addChild(tempLayer)
            end
        },
        { -- 奖励
            normalImage = "c_50052.png",
            scale 		= 0.85,
            position    = cc.p(160, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Guild.GuildPVP.GuildPvpRankRewardLayer").new()
                self:addChild(tempLayer)
            end
        },
        { -- 帮组 
            normalImage = "zh_4.png",
            position    = cc.p(260, self.mSize.height * 0.92),
            clickAction = function()
            	require("Data.Rule")
                ui.showRole(RuleDescription.eGuildPvp)
            end
        },
        {-- 公会军团
        	normalImage = "c_76.png",
        	text 		= TR("公会军团"),
        	opreateTag  = OpreateTag.eBattleTeam,
            position    = cc.p(self.mSize.width * 0.35, self.mSize.height * 0.05),
            clickAction = function()
            	local tempLayer = require("Guild.GuildPVP.GuildPvpArmyLayer").new({
            		GuildId 	= NetworkResData:getPlayerInfo().GuildId,
            		FightRound  = self.mSelectedRound,
            		Callback    = function ( ... )
            			self.mBgLayer:refreshPlayerAttrs()
            		end
            	})
            	self:addChild(tempLayer)
            end
    	},
    	{-- 我的竞猜
    		normalImage = "c_76.png",
    		text 		= TR("我的竞猜"),
            position    = cc.p(self.mSize.width * 0.5, self.mSize.height * 0.05),
            clickAction = function()
            	local tempLayer = require("Guild.GuildPVP.GuildPvpGuessRecordLayer").new()
            	self:addChild(tempLayer)
            end
    	},
    	{-- 对战记录
    		normalImage = "c_76.png",
    		text 		= TR("对战记录"),
    		opreateTag  = OpreateTag.eBattleRecord,
            position    = cc.p(self.mSize.width * 0.65, self.mSize.height * 0.05),
            clickAction = function()
            	if self.mData:isFightOver(self.mSelectedRound) then
            		local tempLayer = require("Guild.GuildPVP.GuildPvpBattleRecordLayer").new({
            			GuildId    = NetworkResData:getPlayerInfo().GuildId,
            			FightRound = self.mSelectedRound,
            		})
            		self:addChild(tempLayer)
            	else
            		ui.showFlashView({text = TR("当前阶段的战斗还未结算")})
            	end
            end
    	},
    }
    for _, v in ipairs(tempBtnInfo) do
    	local tempBtn = ui.newButton(v)
    	self.mNodeRoot:addChild(tempBtn)

    	if v.opreateTag then
    		self.mOpreateNode[v.opreateTag] = tempBtn
    	end
    end

    -- 选择阶段的按钮
    self:createChoiceRoundController()
end

function GuildPvpScene:visibleOpreateBtn( ... )
	local visible = self.mData:isGuildInBattle(self.mSelectedRound)
	for k, v in pairs(self.mOpreateNode) do
		if not tolua.isnull(v) then
			v:setVisible(visible)
		end
	end
end

function GuildPvpScene:createChoiceRoundController( ... )
	local tempRoundList = {
    	[self.mData.Round.eRound_32] = "kfpw2_1.png",
    	[self.mData.Round.eRound_16] = "kfpw2_2.png",
    	[self.mData.Round.eRound_8]  = "kfpw2_3.png",
    	[self.mData.Round.eRound_4]  = "kfpw2_5.png",
    	[self.mData.Round.eRound_2]  = "kfpw2_6.png",
    	[self.mData.Round.eRound_1]  = "rrb_10002.png",
	}

	local roundSprite = ui.newSprite(tempRoundList[self.mSelectedRound])
	roundSprite:setPosition(cc.p(95, 50))
    roundSprite:setVisible(true)
	self.mNodeRoot:addChild(roundSprite)

	local function refreshPage( round )
		if self.mSelectedRound == round then
			return
		end
		self.mSelectedRound = round

		roundSprite:setTexture(tempRoundList[round])

		self.mData:getTotalInfo(round, function ( ... )
			if tolua.isnull(self) then return end
			self:visibleOpreateBtn()
			if self.mPageView then
				self.mPageView:reloadData()
			end
		end)
	end

	-- 当前可以查看的round列表
	local tempList = {}
	for k, v in pairs(self.mData.Round) do
		if v >= self.mSelectedRound then
			table.insert(tempList, v)
		end
	end
	table.sort(tempList, function ( l, r )
		return l < r
	end)

	local selectedIdx = 1
	local tempTable = {
		{
			normalImage = "c_59.png",
			position 	= cc.p(30, 50),
			clickAction = function ( ... )
				selectedIdx = cc.clampf(selectedIdx + 1, 1, #tempList)
				refreshPage(tempList[selectedIdx])
			end
		},
		{
			normalImage = "c_29.png",
            position 	= cc.p(160, 50),
            clickAction = function()
            	selectedIdx = cc.clampf(selectedIdx - 1, 1, #tempList)
            	refreshPage(tempList[selectedIdx])
        	end
		},
	}
	for _,v in ipairs(tempTable) do
        local btn = ui.newButton(v)
        self.mNodeRoot:addChild(btn, 5)
    end
end

function GuildPvpScene:createPageView( ... )
    self.mPageSize = cc.size(self.mSize.width * 0.9, self.mSize.height * 0.7)
    self.mPageView = require("Common.PageView").new{
        pageSize       = self.mPageSize,
        indicator  	   = "cursor",
        numberHandler  = function ( ... )
        	local totalGuild = self.mData:getTotalGuildInfo(self.mSelectedRound)
        	return math.ceil(#totalGuild / 8)
        end,
        cellHandler    = function(parent, pageIdx)
        	parent:removeAllChildren()
            self:pageHandler(parent, parent:getContentSize(), pageIdx)
        end,
    }
    local actuallySize = self.mPageView:getContentSize()
    self.mPageView:setPosition(cc.p((self.mSize.width - actuallySize.width) / 2 , (self.mSize.height - actuallySize.height) * 0.4))
    self.mNodeRoot:addChild(self.mPageView)
end

function GuildPvpScene:pageHandler( parent, parentSize, pageIdx )
	local alignType = {eLeft = 1, eRight = 2} -- 对齐方式,左右对齐
	local groupSize = cc.size(self.mPageSize.width / 2, self.mPageSize.height / 2)

	local function createGuildInfoView( guildInfo )
		local tempSprite = ui.newSprite("gh_104.png")
		local tempSize = tempSprite:getContentSize()

		local tempLabel = ui.newLabel({
			text 		= guildInfo.Zone,
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 22,
		})
		tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.7))
		tempSprite:addChild(tempLabel)

		tempLabel = ui.newLabel({
			text 		= guildInfo.GuildName,
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 24,
		})
		tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.3))
		tempSprite:addChild(tempLabel)

		return tempSprite
	end

	local function createGroupView( guildL, guildR, align )
		-- 创建一组选手的对决
		local tempLayout = ccui.Layout:create()
		tempLayout:setContentSize(groupSize)

		local dirR = (align == alignType.eRight and -1 or 1)
		local offsetX = (align == alignType.eRight and groupSize.width or 0)

		local tempTable = {}
		if guildL then
			table.insert(tempTable, {info = guildL, point = cc.p(offsetX + dirR * 250, groupSize.height * 0.75)})
		end
		if guildR then
			table.insert(tempTable, {info = guildR, point = cc.p(offsetX + dirR * 250, groupSize.height * 0.25)})
		end
		for _, v in ipairs(tempTable) do
			local tempSprite = createGuildInfoView(v.info)
			tempSprite:setPosition(v.point)
			tempLayout:addChild(tempSprite)

			if self.mData:canCheckBattleTeam(self.mSelectedRound) then
				local tempCheckBtn = ui.newButton({
					normalImage = "c_8.png",
					scale 		= 0.85,
					text 		= TR("查 看"),
					clickAction = function ( ... )
						if v.info.IsHaveMember == true then
							local tempLayer = require("Guild.GuildPVP.GuildPvpArmyLayer").new({
            					GuildId 	= v.info.GuildId,
            					FightRound  = self.mSelectedRound,
            				})
            				self:addChild(tempLayer)
            			else
							ui.showFlashView({text = TR("没有布阵数据可以查看")})
						end
					end
				})
				tempCheckBtn:setPosition(cc.p(offsetX + dirR * 60, v.point.y))
				tempLayout:addChild(tempCheckBtn)
			end

			local tempLineColor = cc.c4f(0, 0, 0, 1)
			if self.mData:isFightOver(self.mSelectedRound) then
				local tempIsWin = self.mData:getGuildIsWin(self.mSelectedRound, v.info.GuildId)
				if tempIsWin then
					tempSprite:setTexture("gh_105.png")
					tempLineColor = cc.c4f(0, 1, 0, 1)
				end
			end

			local tempBtn = nil
			if self.mData:canBet(self.mSelectedRound) then
				-- 竞猜按钮
				tempBtn = ui.newButton({
					normalImage = "gh_106.png",
					clickAction = function ( ... )
						local layer = require("Guild.GuildPVP.GuildPvpGuessLayer").new({
							guildInfo = {guildL, guildR},
							callback  = function ( guildInfo )
								self.mData:requestBet(self.mSelectedRound, guildInfo.GuildId, function ( ... )
									self.mPageView:reloadData()
									self.mBgLayer:refreshPlayerAttrs()
								end)
							end
						})
						self:addChild(layer)
					end
				})
				tempBtn:setVisible(false)
				tempLayout:addChild(tempBtn, 5)
			else
				-- 查看战斗过程
				if self.mData:canCheckBattleTeam(self.mSelectedRound) then
					tempBtn = ui.newButton({
						normalImage = "gh_109.png",
						clickAction = function ( ... )
							local tempLayer = require("Guild.GuildPVP.GuildPvpBattleRecordLayer").new({
								FightRound = self.mSelectedRound,
								GuildId    = v.info.GuildId,
							})
							self:addChild(tempLayer)
						end
					})
					tempBtn:setVisible(false)
					tempLayout:addChild(tempBtn, 5)
				end
			end
				
			local x, y = tempSprite:getPosition()
			local lineStartPoint = cc.p(dirR * tempSprite:getContentSize().width / 2 + x - dirR * 5, y)
			local lineEndPoint1 = cc.p(lineStartPoint.x + dirR * 100, lineStartPoint.y)
			local lineEndPoint2 = cc.p(lineEndPoint1.x, groupSize.height * 0.5)

			local linesNode = cc.DrawNode:create(4 * Adapter.MinScale)
			tempLayout:addChild(linesNode)

			local xAdd = 0
			local yAdd = 0
			local xSpeed = 5
			local ySpeed = 5

			schedule(linesNode, function ( ... )
				-- 清除上一帧画线缓存
				linesNode:clear()

				local tempX = cc.clampf(lineStartPoint.x + xAdd, math.min(lineStartPoint.x, lineEndPoint1.x), math.max(lineStartPoint.x, lineEndPoint1.x))
				linesNode:drawLine(lineStartPoint, cc.p(tempX, lineEndPoint1.y), tempLineColor)

				if tempX == lineEndPoint1.x then
					local tempY = cc.clampf(lineEndPoint1.y + yAdd, math.min(lineEndPoint1.y, lineEndPoint2.y), math.max(lineEndPoint1.y, lineEndPoint2.y))
					linesNode:drawLine(lineEndPoint1, cc.p(lineEndPoint1.x, tempY), tempLineColor)

					if tempY == lineEndPoint2.y then
						linesNode:stopAllActions()

						-- 显示具体的按钮
						if tempBtn then
							tempBtn:setVisible(true)
							tempBtn:setPosition(lineEndPoint2)
						end
					end
					if lineEndPoint2.y ~= lineEndPoint1.y then
						yAdd = yAdd + ySpeed * (lineEndPoint2.y - lineEndPoint1.y) / math.abs(lineEndPoint2.y - lineEndPoint1.y)
					end
				else
					xAdd = xAdd + xSpeed * dirR
				end
			end, 0)
		end
		return tempLayout
	end

	local totalGuild = self.mData:getTotalGuildInfo(self.mSelectedRound)
	local pageCnt = (self.mSelectedRound / 8 >= 1 and 8 or self.mSelectedRound)

	local rowCnt = (pageCnt >= 4 and 4 or pageCnt)
    local colCnt = (pageCnt >= 4 and pageCnt / 4 or 1)

    local pageData = {}
    for col = 1, colCnt do
    	for row = 1, rowCnt do
    		local tempDataIdx = (pageIdx - 1) * pageCnt + (col - 1) * rowCnt + row
    		table.insert(pageData, totalGuild[tempDataIdx])
    	end
    end

    if #pageData > 2 then
    	local layoutCnt = 0
    	local tempX = 0
    	local key = 1
    	while(pageData[key]) do
    		-- 左对齐还是右对齐
    		local tempAlignType = (key % 4 == 3 and alignType.eLeft or alignType.eRight)
    		local tempLayout = createGroupView(pageData[key], pageData[key + 1], tempAlignType)
    		-- 索引+2
    		key = key + 2
		
			-- 节点数量+1
    		layoutCnt = layoutCnt + 1
    		tempX = tempX + self.mPageSize.width / 2
    		if tempX >= self.mPageSize.width then
    			tempX = 0
    		end

    		local tempY = self.mPageSize.height * 0.5 * ((colCnt / 2) - math.ceil(layoutCnt / 2) + 1)  
    		tempLayout:setPosition(cc.p(tempX, tempY))
    		parent:addChild(tempLayout)
    	end
    else
    	-- 是否已经是总决赛
    	if self.mData:isFightOver(self.mSelectedRound) then
    		pageData = self.mData:getChampionInfo()
    	end

    	--决赛的时候需要特殊处理显示
    	local tempTable = {
    		{bg = "gh_103.png", point = cc.p(self.mPageSize.width * 0.5, self.mPageSize.height * 0.6)},
    		{bg = "gh_102.png", point = cc.p(self.mPageSize.width * 0.5, self.mPageSize.height * 0.6)},
    	}
    	for i, v in ipairs(pageData) do
    		local tempSprite = ui.newSprite(tempTable[i].bg)
    		tempSprite:setPosition(cc.p(tempTable[i].point.x + (i - ((#pageData + 1) / 2)) * self.mPageSize.width * 0.35, tempTable[i].point.y))
    		parent:addChild(tempSprite)

    		local tempSize = tempSprite:getContentSize()
    		local tempLabel = ui.newLabel({
				text 		= v.Zone,
				font 		= _FONT_PANGWA,
				needOutLine = true,
				size 		= 22,
			})
			tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.6))
			tempSprite:addChild(tempLabel)
	
			tempLabel = ui.newLabel({
				text 		= v.GuildName,
				font 		= _FONT_PANGWA,
				needOutLine = true,
				size 		= 24,
			})
			tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.45))
			tempSprite:addChild(tempLabel)

			if self.mData:canCheckBattleTeam(self.mSelectedRound) or #pageData == 1 then 
				local tempCheckBtn = ui.newButton({
					normalImage = "c_8.png",
					scale 		= 0.85,
					text 		= TR("查 看"),
					clickAction = function ( ... )
						if v.IsHaveMember == true then
							local tempLayer = require("Guild.GuildPVP.GuildPvpArmyLayer").new({
            					GuildId 	= v.GuildId,
            					FightRound  = self.mSelectedRound,
            				})
            				self:addChild(tempLayer)
            			else
							ui.showFlashView({text = TR("没有布阵数据可以查看")})
						end
					end
				})
				tempCheckBtn:setPosition(cc.p(tempSize.width / 2, -30))
				tempSprite:addChild(tempCheckBtn)
			end
    	end
    	
    	if #pageData == 2 then
    		if self.mData:canBet(self.mSelectedRound) then
    			local tempBetBtn = ui.newButton({
					normalImage = "gh_106.png",
					clickAction = function ( ... )
						local layer = require("Guild.GuildPVP.GuildPvpGuessLayer").new({
							guildInfo = pageData,
							callback  = function ( guildInfo )
								self.mData:requestBet(self.mSelectedRound, guildInfo.GuildId, function ( ... )
									self.mPageView:reloadData()
									self.mBgLayer:refreshPlayerAttrs()
								end)
							end
						})
						self:addChild(layer)
					end
				})
				tempBetBtn:setPosition(cc.p(self.mPageSize.width / 2, self.mPageSize.height / 2))
				parent:addChild(tempBetBtn, 5)
    		end
    	else

    	end
    end
end

return GuildPvpScene