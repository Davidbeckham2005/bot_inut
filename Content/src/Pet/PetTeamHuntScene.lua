--[[
	文件名: PetTeamHuntScene.lua
	描述: 组队狩猎组队界面
	创建人: yuechunlin
	创建时间:  2017.03.16
--]]

-- 队伍里面共有三个成员
local teamCount = 3

local OpreateTag = {
	eRefresh 		= 1,
	eCreateTeam     = 2,
	eExitTeam   	= 3,
	eDismissTeam 	= 4,
	eKickOut 		= 5,
	eNormalMatch 	= 6,
	eHighMatch 		= 7,
	eStartFight 	= 8,
}

local PetTeamHuntScene = class("PetTeamHuntScene", function ( ... )
	return ui.newScene()
end)

function PetTeamHuntScene:ctor( ... )
	self.mData = require("Pet.PetTeamHuntData")

	self:createUI()

	self:init()

	local event_node = cc.Node:create()
	self:addChild(event_node)

	-- 宠物组队信息变化
    Notification:registerAutoObserver(event_node, function ( node, data )
    	-- 当前是否在队伍中
    	self.mData:getMyTeamInfo(function ( response )
    		if response.FightInfo then
    			local scene = require("Pet.PetTeamHuntFightScene").new()
				game.replaceScene(scene)
    		else
    			if not self.mData:isHaveTeam() and not self.mData:isLeader() then
    				ui.showFlashView({text = TR("很遗憾,队长大大已经解散了队伍!")})
    				self:init()
    			else
    				self:createMyTeam()
        			self:createOpreateBtn()
        		end
        	end
    	end)
    end, {EventsName.eTeamhuntChange})
end

function PetTeamHuntScene:init( ... )
	self.mData:init(function ( ... )
		self:createPetInfo()
		self:createEnemys()
		self:createMyTeam()
		self:createOpreateBtn()
	end)
end

function PetTeamHuntScene:createUI( ... )
	-- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "xcw_01.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.ePetCoin},
        onCloseCallback = function ( ... )
        	local callback = function ( ... )
        		self.mData:clear()
            	game.replaceScene(require("Home.HomeScene").new())
        	end

        	--  退出界面,队长解散组队
        	if self.mData:isHaveTeam() and self.mData:isLeader() then
        		self.mData:exitTeam(function ( ... )
        			local _ = callback and callback()
        		end, function ( ... )
        			local _ = callback and callback()
        		end)
        	else
        		local _ = callback and callback()
        	end
        end
    })
    self:addChild(layer)

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    -- 宠物名字背景框
    local tempSprite = ui.newSprite("c_11.png")
    tempSprite:setPosition(cc.p(260, 590))
    self.mNodeRoot:addChild(tempSprite)

    -- 战斗奖励背景
    tempSprite = ccui.Layout:create()
    tempSprite:setContentSize(cc.size(450, 140))
    tempSprite:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
	tempSprite:setBackGroundColor(cc.c3b(0, 0, 0))
	tempSprite:setOpacity(150)
	tempSprite:setPosition(cc.p(255, 150))
	tempSprite:setAnchorPoint(cc.p(0.5, 0.5))
	self.mNodeRoot:addChild(tempSprite, 1)

	local tempLabel = ui.newLabel({
		text 		= TR("战斗奖励"),
		color 		= ColorList.ccGold,
		font 		= _FONT_PANGWA,
		outlineColor = cc.c3b(200, 0, 0),
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(90, 200))
	self.mNodeRoot:addChild(tempLabel, 1)

	tempLabel = ui.newLabel({
		text 		= TR("屏蔽全服邀战"),
		font 		= _FONT_PANGWA,
		color 		= ColorList.ccGreen,
		needOutLine = true,
		size 		= 20,
	})
	tempLabel:setPosition(cc.p(450, 500))
	self.mNodeRoot:addChild(tempLabel)

	self.mCheckBox = ui.newCheckBox{
        normalImage 	= "c_48.png",
        selectedImage 	= "c_47.png",
        crossNormal 	= "c_47.png",
        tapHandler 		= function ( pSender, event )
        	self.mData:setInvitedFlag(function ( ... )	
        	end)
        end
    }
    self.mCheckBox:setScale(0.6)
    self.mCheckBox:setPosition(cc.p(450, 470))
    self.mNodeRoot:addChild(self.mCheckBox)

    self.mChallengeLabel = ui.newLabel({
    	text 		= string.format(TR("挑战次数:%s%d"), ColorList.green, 0),
    	font 		= _FONT_PANGWA,
    	needOutLine = true,
    	size 		= 24,
    })
    self.mChallengeLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mChallengeLabel:setPosition(cc.p(640, 613))
    self.mNodeRoot:addChild(self.mChallengeLabel)

    --右边背景
	tempSprite = ui.newScale9Sprite("c_27.png")
	tempSprite:setContentSize(cc.size(600, 556))
	tempSprite:setPosition(cc.p(820, 290))
	tempSprite:setOpacity(150)
	self.mNodeRoot:addChild(tempSprite)

	tempSprite = ui.newScale9Sprite("c_20.png")
	tempSprite:setContentSize(cc.size(250, 20))
	tempSprite:setPosition(cc.p(660, 315))
	self.mNodeRoot:addChild(tempSprite)

	tempLabel = ui.newLabel({
		text 		= TR("拖动玩家调整出战顺序"),
		font 		= _FONT_PANGWA,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(660, 320))
	self.mNodeRoot:addChild(tempLabel)

	tempSprite = ui.newScale9Sprite("c_158.png")
	tempSprite:setOpacity(80)
	tempSprite:setContentSize(cc.size(530, 190))
	tempSprite:setPosition(cc.p(820, 450))
	self.mNodeRoot:addChild(tempSprite)

	tempSprite = ui.newScale9Sprite("c_158.png")
	tempSprite:setOpacity(80)
	tempSprite:setContentSize(cc.size(530, 190))
	tempSprite:setPosition(cc.p(820, 210))
	self.mNodeRoot:addChild(tempSprite)

	tempSprite = ui.newSprite("ggzj_2.png")
	tempSprite:setPosition(cc.p(820, 335))
	tempSprite:setScale(0.8)
	self.mNodeRoot:addChild(tempSprite)

    -- 刷新消耗
	tempLabel = require("Common.Ctrl").newCountNode({
        type 	= ResourcetypeSub.eDiamond,
        value 	= self.mData:getRefreshCost(),
        size 	= 22,
        color 	= ColorList.ccWhite,
        outline = true,
        font    = _FONT_PANGWA,
    })
    tempLabel:setAnchorPoint(cc.p(1, 0.5))
    tempLabel:setPosition(cc.p(190, 40))
    self.mNodeRoot:addChild(tempLabel)

	-- 强力匹配消耗
	self.matchCost = require("Common.Ctrl").newCountNode({
        type 	= ResourcetypeSub.eDiamond,
        value 	= TeamhuntConfig.items[1].diamondMatch,
        size 	= 22,
        color 	= ColorList.ccWhite,
        outline = true,
        font    = _FONT_PANGWA,
    })
    self.matchCost:setPosition(cc.p(980, 102))
    self.mNodeRoot:addChild(self.matchCost)

	local btnInfo =	{
		{
			normalImage = "c_76.png",
			text        = TR("宠物商店"),
			fontSize    = 20,
			position 	= cc.p(82, 500),
			clickAction = function ( ... )
				local layer = require("Pet.PetStoreLayer").new(function ( ... )
					self.mBgLayer:refreshPlayerAttrs()
				end)
				self:addChild(layer)
			end
		},
		{
			normalImage = "c_76.png",
			text        = TR("宠物背包"),
			fontSize    = 20,
			position = cc.p(82, 420),
			clickAction = function ( ... )
				local layer = require("Pet.PetBagLayer").new({})
				self:addChild(layer)
			end
		},
		{
			normalImage = "c_76.png",
			text 		= TR("刷 新"),
			position 	= cc.p(250, 40),
			clickAction = function ( pSender )
				self.mData:refreshPetHunt(function ( ... )
					pSender:setEnabled(false)
					pSender:runAction(cc.Sequence:create(cc.DelayTime:create(0.5), cc.CallFunc:create(function ( ... )
						pSender:setEnabled(true)
					end)))

					self.mBgLayer:refreshPlayerAttrs()

					self:createPetInfo(true)
					self:createEnemys()
				end)
			end
		},
		{
			normalImage = "dwdh_20.png",
			position    = cc.p(670, 613),
			clickAction = function ( ... )
				self:createBuyChallengeCount()
			end
		},
	}
	for i,v in ipairs(btnInfo) do
		local tempBtn = ui.newButton(v)
		self.mNodeRoot:addChild(tempBtn, 20)
	end
end

function PetTeamHuntScene:createBuyChallengeCount( ... )
	local maxIdx = TeamhuntBuyhunttimesRelation.items_count
	local tempModel = TeamhuntBuyhunttimesRelation.items

    local totalPrice = 0
    local count = 0
    local tempData = {
        Title = TR("购买次数"),
        BtnInfo = {
            {key = "cancle"},
            {
                key = "ok",
                clickAction = function ( layer,pSender )
                    if NetworkResData:getPlayerInfo().Diamond >= totalPrice then
                        --请求服务器购买挑战次数
                        self.mData:buyFightCount(count, function ( ... )
                        	local tempStr = string.format(TR("挑战次数:%s%d"), ColorList.green, self.mData:getInfo().FightCount)
                        	self.mChallengeLabel:setString(tempStr)

                        	self.mBgLayer:refreshPlayerAttrs()
                        end)
                        layer:removeFromParent()
                    else
                        layer:removeFromParent()
                        ShowBuyDiamondHint()
                    end
                end
            },
        },
        DIYCallback = function ( p,parent,viewSize )
            p:showBuyCountView({
                desc            = TR("请选择购买的挑战次数"),
                maxCount        = 99,
                getPriceFunc    = function ( diffVal )
                    count = diffVal
                    totalPrice = 0
                    if self.mData:getInfo().BuyFightCount >= maxIdx then
                        totalPrice = count * tempModel[maxIdx].useDiamond
                    else
                        local start = self.mData:getInfo().BuyFightCount
                        for i = 1, count do
                            if start + i >= maxIdx then
                                totalPrice = totalPrice + tempModel[maxIdx].useDiamond
                            else
                                totalPrice = totalPrice + tempModel[start + i].useDiamond
                            end
                        end
                    end
                    return {{
                            resourceTypeSub = ResourcetypeSub.eDiamond,
                            modelId         = 0,
                            num             = totalPrice,
                        }}
                end
            })
        end 
    }

    --创建购买界面
    local layer = require("Common.CommonPopLayer").new(tempData)
    self:addChild(layer, 20)
end

function PetTeamHuntScene:createPetInfo( isRefresh )
	local tempInfo = self.mData:getInfo()
	local petId = tempInfo and tempInfo.HuntInfo and tempInfo.HuntInfo.PetId
	local petModel = (petId and PetModel.items[petId]) or PetModel.items[24010601]
	if not petModel then
		return
	end

	-- 名字
	local tempStr = string.format(TR("等级%d  %s%s"), 1, GetColorByQuality(petModel.quality, 2), petModel.name)
	if tolua.isnull(self.mNameLabel) then
		self.mNameLabel = ui.newLabel({
			text 		= tempStr,
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 24,
		})
		self.mNameLabel:setPosition(cc.p(260, 590))
		self.mNodeRoot:addChild(self.mNameLabel, 5)
	else
		self.mNameLabel:setString(tempStr)
	end

	-- 星级
	local starSize = ui.getImageSize("c_30.png")
	local starLv = getStarLvByQuality(petModel.quality)
	if not self.mStarSprites then
		self.mStarSprites = {}
		for i = 1, starLv do
			local tempSprite = ui.newSprite("c_30.png")
        	tempSprite:setVisible(false)
        	self.mNodeRoot:addChild(tempSprite, 5)

        	table.insert(self.mStarSprites, tempSprite)
		end
	else
		for i,v in ipairs(self.mStarSprites) do
			v:setVisible(false)
		end

		for i = #self.mStarSprites + 1, starLv do
			local tempSprite = ui.newSprite("c_30.png")
        	tempSprite:setVisible(false)
        	self.mNodeRoot:addChild(tempSprite, 5)

        	table.insert(self.mStarSprites, tempSprite)
		end
	end

	local centerPoint = cc.p(260, 530)
	local center = (starLv + 1) / 2
	for i = 1, starLv do
		local tempStar = self.mStarSprites[i]
		local tempPoint = cc.p(centerPoint.x + (i - center) * starSize.width * 1.2, centerPoint.y)
		tempStar:setPosition(tempPoint)
		tempStar:setScale(0)
		tempStar:setVisible(true)
		tempStar:runAction(cc.Sequence:create(cc.DelayTime:create(i * 0.1), cc.ScaleTo:create(0.1, 1)))
	end

	-- 图片
	if tolua.isnull(self.mPetSprite) then
		self.mPetSprite = ui.newSprite(petModel.pic)
		self.mPetSprite:setScale(0.7)
		self.mPetSprite:setPosition(cc.p(260, 350))
		self.mNodeRoot:addChild(self.mPetSprite)
	else
		if isRefresh then
			self.mPetSprite:stopAllActions()
			self.mPetSprite:setOpacity(0)
		end
		self.mPetSprite:setTexture(petModel.pic)
	end

	if isRefresh then
		ui.newEffect({
			parent 		= self.mNodeRoot,
			effectName  = "effect_ui_renwutupo",
			animation   = "bao",
			position 	= cc.p(260, 200),
			loop 		= false,
			endRelease  = true,
		})
		self.mPetSprite:runAction(cc.FadeIn:create(0.15))
	end

	-- 奖励
	if tolua.isnull(self.mRewardList) then
		self.mRewardList = ccui.ListView:create()
    	self.mRewardList:setDirection(ccui.ScrollViewDir.horizontal)
    	self.mRewardList:setBounceEnabled(true)
    	self.mRewardList:setContentSize(cc.size(420, 120))
    	self.mRewardList:setPosition(cc.p(45, 80))
    	self.mRewardList:setItemsMargin(10)
    	self.mNodeRoot:addChild(self.mRewardList, 5)
	else
		self.mRewardList:setBounceEnabled(true)
		self.mRewardList:removeAllItems()
	end

	-- 加载战斗奖励
	local tempRewards = AnalysisStrResList(tempInfo.RewardStr)
	if next(tempRewards) then
		for i,v in ipairs(tempRewards) do
			local tempCard = createCardNode({
        	    resourceTypeSub = v.resourcetypeSub, 
        	    modelId 		= v.modelId, 
        	    num 			= v.count,
        	    cardShowAttrs 	= {CardShowAttr.eBorder, CardShowAttr.eNum},
        	    isTouch 		= true,
        	    isBigCard 		= false,
        	})
        	tempCard:setOpacity(0)
        	tempCard:runAction(cc.Sequence:create(cc.DelayTime:create(i * 0.05), cc.FadeIn:create(0.1)))
			self.mRewardList:pushBackCustomItem(tempCard)
		end
	else
		local tempLayout = ccui.Layout:create()
		tempLayout:setContentSize(cc.size(420, 120))

		self.mRewardList:setBounceEnabled(false)
		self.mRewardList:pushBackCustomItem(tempLayout)
		
		local tempLabel = ui.newLabel({
			text 		= TR("没有战斗奖励可以获得"),
			font 		= _FONT_PANGWA,
			size 		= 24,
			needOutLine = true,
		})
		tempLabel:setPosition(cc.p(210, 60))
		tempLayout:addChild(tempLabel)
	end

	tempStr = string.format(TR("剩余刷新次数%s%d"), ColorList.green, tempInfo.RefreshCount)
	if tolua.isnull(self.mRefreshCountLabel) then
		self.mRefreshCountLabel = ui.newLabel({
			text 		= tempStr,
			font 		= _FONT_PANGWA,
			size 		= 22,
			needOutLine = true,
		})
		self.mRefreshCountLabel:setAnchorPoint(cc.p(0, 0.5))
		self.mRefreshCountLabel:setPosition(cc.p(330, 40))
		self.mNodeRoot:addChild(self.mRefreshCountLabel)
	else
		self.mRefreshCountLabel:setString(tempStr)
	end

	-- 设置当前全服邀战的状态
	self.mCheckBox:setSelected(tempInfo.IsAllInviteFlg == 0)

	local tempStr = string.format(TR("挑战次数:%s%d"), ColorList.green, tempInfo.FightCount)
    self.mChallengeLabel:setString(tempStr)
end

-- 创建一个玩家的信息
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

	local heroMid = playerInfo.HeroModelId or playerInfo.HeadImageId or 12011004
	local quality = GetResourceQuality(ResourcetypeSub.eHero, heroMid) or 10
	local tempLabel = ui.newLabel({
		text 		= string.format(TR("%d %s%s"), tonumber(playerInfo.Lv) or 50, GetColorByQuality(quality, 2, true), tostring(playerInfo.Name or "")),
		font 		= _FONT_PANGWA,
		size 		= 20,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(tempSize.width / 2, -12))
	tempCard:addChild(tempLabel)

	-- 显示公会或者服务器
	local tempStr = playerInfo.ServerName
	if not tempStr or tempStr == "" then
		tempStr = playerInfo.Guild or ""
		if tempStr == "" then
			tempStr = TR("暂无公会")
		end
	end
	
	tempLabel = ui.newLabel({
		text 		= string.format(TR("%s"), tostring(tempStr)),
		font 		= _FONT_PANGWA,
		size 		= 20,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(tempSize.width / 2, -35))
	tempCard:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text 		= string.format(TR("战力:%s%s"), ColorList.green, NumberToBigUnit(tonumber(playerInfo.FAP) or 10000, 1)),
		font 		= _FONT_PANGWA,
		size 		= 20,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(tempSize.width / 2, - 58))
	tempCard:addChild(tempLabel)
	
	return tempCard
end

-- 创建敌方玩家的信息
function PetTeamHuntScene:createEnemys( ... )
	local tempInfo = self.mData:getInfo()
	if tolua.isnull(self.mElemyNode) then
		self.mElemyNode = ccui.Layout:create()
		self.mElemyNode:setContentSize(cc.size(540, 166))
		self.mElemyNode:setClippingEnabled(true)
		self.mElemyNode:setPosition(cc.p(550, 368))
		self.mNodeRoot:addChild(self.mElemyNode)

		for i,v in ipairs(tempInfo.HuntInfo.TargetInfo) do
			local tempItem = createPlayerCard(v)
			tempItem:setPosition(cc.p(-90 + i * 180, 115))
			self.mElemyNode:addChild(tempItem, 5)
		end
	else
		local _child = self.mElemyNode:getChildren()
		for i,v in ipairs(_child) do
			v:runAction(cc.Sequence:create(cc.MoveBy:create(0.3, cc.p(0, -185)),cc.RemoveSelf:create()))
		end

		for i,v in ipairs(tempInfo.HuntInfo.TargetInfo) do
			local tempItem = createPlayerCard(v)
			tempItem:setPosition(cc.p(-90 + i * 180, 300))
			self.mElemyNode:addChild(tempItem, 5)

			tempItem:runAction(cc.MoveBy:create(0.3, cc.p(0, -185)))
		end
	end
end

function PetTeamHuntScene:createMyTeam( ... )
	local function createEmptyCard( ... )
		local tempCard = require("Common.CardNode").new({
			isTouchEnabled = true,
			isBigCard 	   = false,
		})
		tempCard:setEmpty({}, "c_92.png")

		local tempSize = tempCard:getContentSize()

		ui.createGlitterSprite({
			filename = "c_58.png",
			position = cc.p(tempSize.width / 2, tempSize.height / 2),
			parent   = tempCard,
		})

		if self.mData:isLeader() then
			local tempSprite = ui.newSprite("zdfb_16.png")
			tempSprite:setPosition(cc.p(tempSize.width * 0.9, tempSize.height * 0.9))
			tempSprite:setScale(0)
			tempCard:addChild(tempSprite)

			tempSprite:runAction(cc.ScaleTo:create(0.15, 0.5))

			tempCard:setClickCallback(function ( ... )
			-- 邀请队友
			local layer = require("Pet.PetTeamHuntInvitedLayer").new()
				self:addChild(layer)
			end)
		end
		
		return tempCard
	end

	local function removeTeamMember( ... )
		if self.mTeamList then
			for i,v in ipairs(self.mTeamList) do
				if not tolua.isnull(v) then
					v:removeFromParent()
				end
			end
		end
		self.mTeamList = {}
	end

	local teamInfo = self.mData:getTeamInfo()
	if not teamInfo or not next(teamInfo) then
		removeTeamMember()
		return
	end

	-- 移除之前创建的
	removeTeamMember()

	for i = 1, teamCount do
		local tempInfo = self.mData:getTeamMemberByFightOrder(i)
		local tempCard = nil

		if tempInfo then
			tempCard = createPlayerCard(tempInfo)
			tempCard:setTag(tempInfo.FightOrder)

			if self.mData:isLeader() and tempInfo.IsLeader ~= 1 then
				local kickBtn = ui.newButton({
					normalImage = "zdfb_6.png",
					clickAction = function ( ... )
						self.mData:kickPlayer(tempInfo.PlayerId, function ( ... )
							self:createMyTeam()
							self:createOpreateBtn()
						end)
					end
				})
				local tempSize = tempCard:getContentSize()
				kickBtn:setPosition(cc.p(tempSize.width * 0.9, tempSize.height * 0.9))
				tempCard:addChild(kickBtn, 5)
			end
		else
			tempCard = createEmptyCard()
		end

		if not tolua.isnull(tempCard) then
			tempCard:setPosition(cc.p(460 + i * 180, 240))
			self.mNodeRoot:addChild(tempCard)
	
			table.insert(self.mTeamList, tempCard)
		end
	end

	-- 设置是否可以交换顺序
	self:dealSwapFightSort()
end

-- 处理队伍交换出战顺序
function PetTeamHuntScene:dealSwapFightSort( ... )
	if not self.mData:isSwapFightSort() then
		return
	end

	-- 回原位
	local function reSetPoint( ... )
		for i,v in ipairs(self.mTeamList) do
			v:runAction(cc.Sequence:create(cc.MoveTo:create(0.15, cc.p(460 + i * 180, 240)),cc.CallFunc:create(function ( ... )
				v:setLocalZOrder(5)
			end)))
		end
	end

	-- 交换顺序
	local function swapSort( l, r )
		local lIdx = 0
		local rIdx = 0
		local tempIdList = {}

		for i, v in ipairs(self.mData:getTeamInfo()) do
			lIdx = (l == v.FightOrder and i or lIdx)
			rIdx = (r == v.FightOrder and i or rIdx)
			table.insert(tempIdList, v.PlayerId)
		end

		local tempId = tempIdList[lIdx]
		tempIdList[lIdx] = tempIdList[rIdx]
		tempIdList[rIdx] = tempId

		self.mData:swapFightSort(tempIdList, function ( isSuccess )
			if isSuccess then
				-- 交换按钮table的顺序
				local tempBtn = self.mTeamList[lIdx]
				self.mTeamList[lIdx] = self.mTeamList[rIdx]
				self.mTeamList[rIdx] = tempBtn

				self.mTeamList[lIdx]:setTag(l)
				self.mTeamList[rIdx]:setTag(r)

				reSetPoint()
			else
				reSetPoint()
			end
		end)
	end

	-- 处理出战顺序的移动
	local pSenderPos = cc.p(0, 0)
	local start = cc.p(0, 0)
	local maxIdx = #self.mTeamList
	local function dealMoveFunc( pSender, event ) 
		if event == ccui.TouchEventType.began then
			pSender:setLocalZOrder(10)
			start = pSender:getTouchBeganPosition()
			pSenderPos.x, pSenderPos.y = pSender:getPosition()
		elseif event == ccui.TouchEventType.moved then
			-- 最左边不能向左边移动,最右边不能向最右边移动
            -- 移动到最左边或者最右边不能移动
            local changePositionX = pSenderPos.x + pSender:getTouchMovePosition().x - start.x
            if pSender:getTag() == 1 and pSender:getTouchMovePosition().x - start.x < 0 then
                return 
            elseif pSender:getTag() == maxIdx and pSender:getTouchMovePosition().x - start.x > 0 then
                return
            elseif pSender:getTag() ~= 1 and changePositionX <= self.mTeamList[1]:getPositionX() then
                changePositionX = self.mTeamList[1]:getPositionX()
                return
            elseif pSender:getTag() ~= maxIdx and changePositionX >= self.mTeamList[maxIdx]:getPositionX() then
                changePositionX = self.mTeamList[maxIdx]:getPositionX()
                return
            end
            pSender:setPositionX(changePositionX)
		elseif event == ccui.TouchEventType.canceled or event == ccui.TouchEventType.ended then
			local function halfRectIntersection( v )
                local pSenderSize = pSender:getContentSize()
                pSenderPos.x,pSenderPos.y = pSender:getPosition()

                local pSenderRect = cc.rect(pSenderPos.x - pSenderSize.width / 2,pSenderPos.y - pSenderSize.height / 2,
                    pSenderSize.width,pSenderSize.height)

                local vSize = v:getContentSize()
                local vX,vY = v:getPosition()
                local vRect = cc.rect(vX - vSize.width / 2,vY - vSize.height / 2,vSize.width,vSize.height)

                -- 判断相交区域是否大于一半
                local intersection = cc.rectIntersection(pSenderRect,vRect)
                if intersection.width * intersection.height >= vSize.width * vSize.height / 2 then
                    dump("相交一半")
                    return true
                end
                return false
            end

            for i,v in ipairs(self.mTeamList) do
            	if v ~= pSender and halfRectIntersection(v) then
            		swapSort(pSender:getTag(), v:getTag())
            		return
            	end
            end

            -- 回原位
            reSetPoint()
		end	
	end

	for i,v in ipairs(self.mTeamList) do
		if not tolua.isnull(v) then
			v:setTouchEnabled(true)
			v:addTouchEventListener(function ( pSender, event )
				if self.mData:isSwapFightSort() then
					dealMoveFunc(pSender, event)
				end
			end)
		end
	end
end

function PetTeamHuntScene:createOpreateBtn( ... )
	local function updateTeamView( ... )
		self:createMyTeam()
		self:createOpreateBtn()
	end

	local btnInfo = {
		[OpreateTag.eExitTeam] = {
			normalImage = "c_76.png",
			text 		= TR("退出组队"),
			clickAction = function ( ... )
				self.mData:exitTeam(function ( ... )
					-- 退出组队需要重新获取信息
					self:init()
				end)	
			end
		},
		[OpreateTag.eCreateTeam] = {
			normalImage = "c_76.png",
			text 		= TR("创建队伍"),
			clickAction = function ( ... )
				self.mData:createTeam(updateTeamView)
			end
		},
		[OpreateTag.eDismissTeam] = {
			normalImage = "c_76.png",
			text 		= TR("解散队伍"),
			clickAction = function ( ... )
				self.mData:DismissTeam(updateTeamView)
			end
		},
		[OpreateTag.eHighMatch] = {
			normalImage = "c_76.png",
			text 		= TR("强力匹配"),
			clickAction = function ( ... )
				if NetworkResData:getPlayerInfo().Diamond >= TeamhuntConfig.items[1].diamondMatch then
					self.mData:fightForMatch(2, function ( ... )
						updateTeamView()
						self.mBgLayer:refreshPlayerAttrs()
					end)
                else
                    ShowBuyDiamondHint()
                end
			end
		},
		[OpreateTag.eNormalMatch] = {
			normalImage = "c_76.png",
			text 		= TR("快速匹配"),
			clickAction = function ( ... )
				self.mData:fightForMatch(1, updateTeamView)
			end
		},
		[OpreateTag.eStartFight] = {
			normalImage = "c_76.png",
			text 		= TR("开始战斗"),
			clickAction = function ( ... )
				self.mData:getFightInfo(function ( ... )
					local scene = require("Pet.PetTeamHuntFightScene").new()
					game.replaceScene(scene)
				end)
			end
		},
	}

	local teamInfo = self.mData:getTeamInfo()
	local tagList = {}
	if not teamInfo or not next(teamInfo) then
		tagList = {OpreateTag.eCreateTeam}
	elseif self.mData:isLeader() then
		table.insert(tagList, OpreateTag.eDismissTeam)
		if self.mData:teamIsFull() then
			table.insert(tagList, OpreateTag.eStartFight)
		else
			table.insert(tagList, OpreateTag.eNormalMatch)
			table.insert(tagList, OpreateTag.eHighMatch)
		end
	else
		table.insert(tagList, OpreateTag.eExitTeam)
	end

	if not self.mOpreateBtnList then
		self.mOpreateBtnList = {}
	else
		for i,v in ipairs(self.mOpreateBtnList) do
			v:setVisible(false)
			v:setTouchEnabled(false)
		end
	end

	-- 只有在可以强力匹配的时候才显示
	self.matchCost:setVisible(false)

	local centerPoint = cc.p(820, 55)
	local center = (#tagList + 1) / 2

	for i, v in ipairs(tagList) do
		local tempBtn = self.mOpreateBtnList[i]
		local tempBtnInfo = btnInfo[v]
		if not tolua.isnull(tempBtn) then
			tempBtn:setTitleText(tempBtnInfo.text)
			tempBtn:loadTextures(tempBtnInfo.normalImage, tempBtnInfo.normalImage)
			tempBtn:setClickAction(tempBtnInfo.clickAction)
		else
			tempBtn = ui.newButton(tempBtnInfo)
			self.mNodeRoot:addChild(tempBtn, 5)
			table.insert(self.mOpreateBtnList, tempBtn)
		end

		tempBtn:setVisible(true)
		tempBtn:setTouchEnabled(true)
		tempBtn:setPosition(cc.p(centerPoint.x + (i - center) * 160, centerPoint.y))

		if v == OpreateTag.eHighMatch then
			self.matchCost:setVisible(true)
		end
	end
end

return PetTeamHuntScene