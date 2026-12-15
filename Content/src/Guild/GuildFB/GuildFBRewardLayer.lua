--[[
    文件名: GuildFBRewardLayer.lua
    描述：工会副本奖励
    创建人：yuechunlin
    创建时间：2017.02.20
-- ]]

local GuildFBRewardLayer = class("GuildFBRewardLayer", function ( ... )
	return require("Common.ModalColorLayer").new({
        bgImage         = "phb_7.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    })
end)

function GuildFBRewardLayer:ctor( guildScore )
	-- 保存下玩家的抽奖信息
	self.mRewardData = {}
	self.mSelectedScore = 0

	local tempSprite = ui.newSprite("ghfb_7.png")
	tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2))
	self.mBgSprite:addChild(tempSprite)

	local tempLabel = ui.newLabel({
		text 		= TR("奖励预览"),
		font 		= _FONT_PANGWA,
		size 		= 26,
		color 		= ColorList.ccGold,
		needOutLine = true,
		outlineColor = cc.c3b(252, 194, 54),
	})
	tempLabel:setPosition(cc.p(190, 520))
	self.mBgSprite:addChild(tempLabel)

	local lotteryBtn = ui.newButton({
		normalImage = "ghfb_5.png",
		clickAction = function ( ... )
			local rewardEntry = self.mRewardData and self.mRewardData[self.mSelectedScore]
			if not rewardEntry then
				ui.showFlashView({text = TR("正在加载奖励信息，请稍候")})
				return
			end
			local Status = rewardEntry.RewardStatus
			if Status == 0 then
				ui.showFlashView({text = TR("你还不能抽取奖励哦!")})
			elseif Status == 2 then
				ui.showFlashView({text = TR("你已经抽取了奖励哦!")})
			else
				self:requestLottery(self.mSelectedScore)
			end
		end
	})
	lotteryBtn:setPosition(cc.p(980, 140))
	self.mBgSprite:addChild(lotteryBtn)

	local scoreLabel = ui.newLabel({
		text 		= string.format(TR("公会积分:%s%d"), ColorList.green, guildScore),
		font 		= _FONT_PANGWA,
		size 		= 24,
		needOutLine = true,
		color 		= cc.c3b(252, 194, 54),
	})
	scoreLabel:setAnchorPoint(cc.p(1, 0.5))
	scoreLabel:setPosition(cc.p(920, 120))
	self.mBgSprite:addChild(scoreLabel)

	self:creaetListView()
	self:createTabView()
end

function GuildFBRewardLayer:createTabView( ... )
	local tabInfo = {}
	for k,v in pairs(GuildFbPointsRelation.items) do
		local tempTable = {
			text 		= string.format(TR("%d积分"), k),
			tag  		= k,
			normalColor = cc.c3b(0, 255, 0),
		}
		table.insert(tabInfo, tempTable)
	end

	table.sort(tabInfo, function ( l, r )
		return l.tag < r.tag
	end)

	self.mTabListSize = cc.size(710, 60)
	self.mTabCellSize = cc.size(110, self.mTabListSize.height)

	self.mTabListView = ccui.ListView:create()
    self.mTabListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mTabListView:setBounceEnabled(true)
    self.mTabListView:setContentSize(self.mTabListSize)
    self.mTabListView:setPosition(cc.p(270, 502))
    self.mBgSprite:addChild(self.mTabListView)

    local function selectedBtn( tempBtn )
    	local tag = tempBtn:getTag()
    	if tag == self.mSelectedScore then
    		return
    	end

        self:refreshView(tag)

        if self.mTabBtns[self.mSelectedScore] then
    		self.mTabBtns[self.mSelectedScore]:loadTextures("ghfb_26.png", "ghfb_26.png")
    	end

    	self.mSelectedScore = tag
    	tempBtn:loadTextures("ghfb_6.png", "ghfb_6.png")
    end

    -- 保存下所有的积分选择按钮
    self.mTabBtns = {}
    for i,v in ipairs(tabInfo) do
    	local layout = ccui.Layout:create()
    	layout:setContentSize(self.mTabCellSize)

    	local tempBtn = ui.newButton({
    		normalImage = "ghfb_26.png",
    		text 		= v.text,
    		clickAction = selectedBtn,
    	})
    	tempBtn:setTag(v.tag)
    	tempBtn:setPosition(cc.p(self.mTabCellSize.width / 2, self.mTabCellSize.height / 2))
    	layout:addChild(tempBtn)

    	self.mTabBtns[v.tag] = tempBtn

    	self.mTabListView:pushBackCustomItem(layout)
    end

    -- 默认选中第一个
    local tempBtn = self.mTabBtns[tabInfo[1].tag]
    selectedBtn(tempBtn)
end

function GuildFBRewardLayer:creaetListView( ... )
	self.mLeftListView = ccui.ListView:create()
	self.mLeftListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mLeftListView:setBounceEnabled(true)
    self.mLeftListView:setContentSize(cc.size(120, 400))
    self.mLeftListView:setPosition(cc.p(130, 100))
    self.mBgSprite:addChild(self.mLeftListView)

    self.mRightListView = ccui.ListView:create()
	self.mRightListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mRightListView:setBounceEnabled(true)
    self.mRightListView:setContentSize(cc.size(700, 350))
    self.mRightListView:setPosition(cc.p(250, 140))
    self.mBgSprite:addChild(self.mRightListView)
end

function GuildFBRewardLayer:refreshRedDot( ... )
	-- 刷新小红点
	for k, v in pairs(self.mTabBtns) do
		if not tolua.isnull(v.redDotSprite) then
			v.redDotSprite:removeFromParent()
		end
	end

	for i,v in ipairs(self.mLotteryList or {}) do
		local tempBtn = self.mTabBtns[v]
		if tempBtn and not tolua.isnull(tempBtn) then
			tempBtn.redDotSprite = ui.createBubble({
					needFlash = false,
					position = cc.p(tempBtn:getContentSize().width * 0.9, tempBtn:getContentSize().height * 0.8),
				})
			tempBtn:addChild(tempBtn.redDotSprite)
		end
	end
end

function GuildFBRewardLayer:refreshView( score )
	self.mLeftListView:removeAllItems()
	self.mRightListView:removeAllItems()

	local tempTable = GuildFbPointsRelation.items[score]
	local cellSize = cc.size(120, 130)
	for i, v in ipairs(tempTable or {}) do
		local layout = ccui.Layout:create()
		layout:setContentSize(cellSize)

		local tempLabel = ui.newLabel({
			text 		= v.name,
			font 		= _FONT_PANGWA,
			size 		= 22,
			needOutLine = true,
		})
		tempLabel:setPosition(cc.p(cellSize.width / 2, cellSize.height - 20))
		layout:addChild(tempLabel)

		local reward = AnalysisStrResList(v.reward)[1]
		local tempCard = createCardNode({
			resourceTypeSub = reward.resourcetypeSub,
        	modelId 		= reward.modelId,
        	num 			= reward.count,
        	cardShowAttrs 	= {CardShowAttr.eNum, CardShowAttr.eBorder, CardShowAttr.eZhenJueType},
        	isTouch 		= true,
		})
		tempCard:setPosition(cc.p(cellSize.width / 2, 50))
		layout:addChild(tempCard)

		self.mLeftListView:pushBackCustomItem(layout)
	end

	--cellSize = cc.size()
	local function reloadRewardRecord( ... )
		if not tolua.isnull(self.mEmptyHintSprite) then
			self.mEmptyHintSprite:removeFromParent()
		end

		cellSize = cc.size(700, 175)
		local rewardData = self.mRewardData[score].GuildFbPointsRewardInfo or {}
		if next(rewardData) then
			local i = 0
			while(i < #rewardData) do
				local layout = ccui.Layout:create()
				layout:setContentSize(cellSize)

				for j = 1, 4 do
					i = i + 1
					local tempData = rewardData[i]
					if tempData then
						local tempCard = createCardNode({
							resourceTypeSub = ResourcetypeSub.eHero,
        					modelId 		= tempData.HeadImageId,
        					cardShowAttrs 	= {CardShowAttr.eBorder},
						})
						tempCard:setPosition(cc.p((j - 1) * 170 + 90, cellSize.height / 2))
						layout:addChild(tempCard)

						local cardSize = tempCard:getContentSize()

						local gradeName = { TR("特等奖"),TR("一等奖"),TR("二等奖"),TR("三等奖"),TR("四等奖")}
						local gradeLabel = ui.newLabel({
							text 		= gradeName[tempData.Grade],
							font 		= _FONT_PANGWA,
							size 		= 24,
							needOutLine = true,
						})
						gradeLabel:setPosition(cc.p(cardSize.width / 2, cardSize.height + 20))
						tempCard:addChild(gradeLabel)

						local playerNameLabel = ui.newLabel({
							text 		= tempData.Name,
							font 		= _FONT_PANGWA,
							size 		= 22,
							color 		= GetColorByQuality(GetResourceQuality(ResourcetypeSub.eHero, tempData.HeadImageId), 1, true),
							needOutLine = true,
						})
						playerNameLabel:setPosition(cc.p(cardSize.width / 2, -15))
						tempCard:addChild(playerNameLabel)
					end
				end
				self.mRightListView:pushBackCustomItem(layout)
			end
		else
			self.mEmptyHintSprite =  ui.createLabelWithBg{
        	    bgFilename      = "c_136.png",
        	    labelStr        = TR("暂无抽奖记录"),
        	    fontSize        = 32,
        	    fontName        = _FONT_PANGWA,
        	    needOutLine     = true,
        	    offsetY         = -30,
        	    offset          = 300,
        	}
        	self.mEmptyHintSprite:setScale(0.8)
        	self.mEmptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 300))
        	self.mBgSprite:addChild(self.mEmptyHintSprite)
		end
	end

	if not self.mRewardData[score] then
		self:requestRewardInfo(score, function ( ... )
			reloadRewardRecord()
		end)
	else
		reloadRewardRecord()
	end
end

--请求积分奖励的基本信息
function GuildFBRewardLayer:requestRewardInfo( score, callBack )
	LoadingWait:begin()
    HttpRequest("GuildFb", "GetPointsRewardInfo", {score}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
        	--  缓存下数据
        	self.mRewardData[score] = response.Value

        	if response.Value.UsePointsList then
        		self.mLotteryList = response.Value.UsePointsList
        		self:refreshRedDot()
        	end

            if callBack then
                callBack(response)
            end
        end
    end)
end

-- 积分抽奖
function GuildFBRewardLayer:requestLottery( score )
	LoadingWait:begin()
    HttpRequest("GuildFb", "LotteryPointsReward", {score}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
        	self.mRewardData[score] = response.Value or {}
        	self:refreshView(score)

        	if response.Value.UsePointsList then
        		self.mLotteryList = response.Value.UsePointsList
        		self:refreshRedDot()
        	end

        	-- 加个动作展示
        	local tempSprite = ui.newSprite("ghfb_5.png")
        	tempSprite:setScale(0)
        	tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2))
        	self.mBgSprite:addChild(tempSprite)

        	tempSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.25, 3),cc.CallFunc:create(function ( ... )
        		-- 宝箱晃动actions
    			local digress = 20
    			local rotateLeft = cc.RotateTo:create(0.05, -digress)
    			local rotateRight = cc.RotateTo:create(0.05, digress)
    			
    			local act = cc.Sequence:create(rotateLeft,
    				rotateRight,
    				rotateLeft,
    				rotateRight,
    				rotateLeft,
    				cc.RotateTo:create(0.05, 0),
    				cc.CallFunc:create(function ( ... )
    					-- 奖励展示
            			ShowRewardGoods(response.Value.BaseGetGameResourceList)
    				end),
    				cc.RemoveSelf:create())
    			tempSprite:runAction(act)
        	end)))
        end
    end)
end

return GuildFBRewardLayer