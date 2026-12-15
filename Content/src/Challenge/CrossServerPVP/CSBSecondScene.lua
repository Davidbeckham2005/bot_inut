--[[
    文件名: CSBSecondScene.lua
    描述：跨服战2期页面
    创建人：yuechunlin
    创建时间：2016.05.09
-- ]]
require("Data.Rule")
local TabView = require("Common.TabView")

local GroupType = {
	eGroup_1 = 1,
	eGroup_2 = 2,
	eGroup_3 = 3,
	eGroup_4 = 4,
}

local StageType = {
	eStage_32 = 32,
	eStage_16 = 16,
	eStage_8  = 8,
	eStage_4  = 4,
	eStage_2  = 2,
	eStage_1  = 1,
}

local stageText = {
    [StageType.eStage_32] = TR("三十二强"),
    [StageType.eStage_16] = TR("十六强"),
    [StageType.eStage_8]  = TR("八强"),
    [StageType.eStage_4]  = TR("半决"),
    [StageType.eStage_2]  = TR("决"),
    [StageType.eStage_1]  = TR("天照王者"),
}

local selfData = {}
selfData.stageRecord        = {}            -- 每个分组每个阶段的信息
selfData.guessInfo          = nil           -- 玩家的竞猜信息
selfData.selfBattleRecord   = nil           -- 自己的战报
selfData.needClear          = false

-- 清空数据
local function clearSelfData( ... )
    selfData.stageRecord        = {}
    selfData.guessInfo          = nil
    selfData.selfBattleRecord   = nil
    selfData.needClear          = false
end

-- 处理界面二级窗口,动作,创建
local function runCommonLayerOpenAction( layer )
    local scaleAction = cc.ScaleTo:create(0.1,1.0)
    local fadeAction = cc.FadeTo:create(0.1,180)

    layer:runAction(fadeAction)
    layer:runAction(scaleAction)
end

local function runCommonLayerCloseAction( layer )
    local scaleAction = cc.ScaleTo:create(0.1,1.2)
    local fadeAction = cc.FadeTo:create(0.1,0)

    layer:runAction(fadeAction)
    layer:runAction(cc.Sequence:create(scaleAction,cc.CallFunc:create(function()layer:removeFromParent()end)))
end

local function createCommonLayerRoot( titleText )
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = titleText,
        onCloseCallback = function ( layer )
            runCommonLayerCloseAction(layer)
        end
    }))
    layer:setOpacity(0)
    layer:setScale(1.2)
    layer:setLocalZOrder(10)
    return layer
end

-- 转换成二进制数组,表示玩家几场战斗的结果
local function convertToByte( arg )
    arg = tonumber(arg) or 0
    -- 前十六中1表示有这场比赛
    local arrBit32 = bit._d2b(arg)
    local totalRonda = 0
    for i = 32,17,-1 do
        if arrBit32[i] > 0 then
            totalRonda = 1 + totalRonda
        else
            break
        end
    end

    -- 后十六位每一位代表本场比赛输赢
    local arr = {}
    for i = 16,17 - totalRonda,-1 do
        arr[17 - i] = arrBit32[i]
    end
    dump(arr,"winArray")
    return arr
end

-- 转换成二进制,表示玩家的胜负
local function isWin( arg )
    arg = tonumber(arg) or 0
    -- 前十六中1表示有这场比赛
    local arrBit32 = bit._d2b(arg)
    local totalRonda = 0
    for i = 32,17,-1 do
        if arrBit32[i] > 0 then
            totalRonda = 1 + totalRonda
        else
            break
        end
    end

    -- 后十六位每一位代表本场比赛输赢
    local winRonda = 0
    for i = 16,17 - totalRonda,-1 do
        if arrBit32[i] > 0 then
            winRonda = winRonda + 1
        end
    end

    if totalRonda > 0 and winRonda >= math.ceil(totalRonda / 2) then
        return true
    end
    return false
end

-- 判断某玩家是否进行下注
local function isGuessSomePlayer( data,stage,group )
    if not selfData.guessInfo then return false end

    for i,v in ipairs(selfData.guessInfo) do
        if v.Strong == stage and v.TargetId == data.Id and v.GroupId == group then
            return true
        end
    end
    return false
end

-- 判断是否对某一轮玩家下注
local function isGuessSomeStage( stage )
    if not selfData.guessInfo then return false end

    for i,v in ipairs(selfData.guessInfo) do
        if v.Strong == stage then
            return true
        end
     end
     return false
end

local CSBSecondScene = class("CSBSecondScene", function( isLookBack )
    return ui.newScene("CSBSecondScene")
end)

function CSBSecondScene:ctor( isLookBack,checkBattleBackData )
    -- 是否是回看
    self.mIsLookBack = isLookBack
    -- 当前进行到几强的战斗,0表示需要服务器返回进行到几强的具体数据
    self.mCurBattleStage = isLookBack and StageType.eStage_1 or 0--StageType.eStage_32
    -- 当前选中的几强
	self.mCurStageType = isLookBack and StageType.eStage_1 or 0
    -- 当前选中哪一组
    self.mCurGroupType = GroupType.eGroup_1

    self:createBg()
    self:createButton()
    self:createPlayerListView()
    self:createGroupTabView()

    if checkBattleBackData then
        self.mCurBattleStage = checkBattleBackData.curStage or StageType.eStage_1
        self.mCurStageType = checkBattleBackData.stage or StageType.eStage_1
        self.mCurGroupType = checkBattleBackData.group or StageType.eStage_1
        if self._refresh_some_stage then
            self._refresh_some_stage(self.mCurStageType)
        end
    end

    dump(self.mCurBattleStage)

    if selfData.stageRecord and selfData.stageRecord[self.mCurGroupType] and selfData.stageRecord[self.mCurGroupType][self.mCurStageType]then
        if self.mPlayerListView and self.mPlayerListView._reload_data then
            self.mPlayerListView._reload_data(selfData.stageRecord[self.mCurGroupType][self.mCurStageType])
        end
    else
        if not selfData.guessInfo then
            self:requestMyGuessInfo(function ( ... )
                self:requestBattleRecord(self.mCurGroupType,self.mCurStageType)
            end)
        end
    end
end

function CSBSecondScene:onExit( ... )
    -- 清空数据
    if selfData.needClear then
        clearSelfData()
    end
 end

function CSBSecondScene:createBg( ... )
	-- 创建控件背景图
    local noodRoot = require("Common.CommonBgLayer").new({
        bgSprite = "jd_8.jpg",
        closeFile = "c_22.png",
        bgSize = cc.size(1136,640),
        returnAction = function()
            selfData.needClear = true
            if self.mIsLookBack then
                game.replaceScene(require("Challenge.CrossServerPVP.CrossServerBattleScene").new(1))
            else
                game.replaceRootScene(require("Home.HomeScene").new())
            end
        end
    })
    self:addChild(noodRoot)
    self.mNodeRoot = noodRoot
end

function CSBSecondScene:createButton( ... )
	local buttonInfoList = {
		[1] = {
        	normalImage = "zh_4.png",
        	position = cc.p(95 * Adapter.MinScale, display.height - 100 * Adapter.MinScale),
        	scale = Adapter.MinScale,
        	clickAction = function()
                ui.showRole(RuleDescription.eCSBSecond.desInfor)
        	end,
    	},
        [2] = {
        	normalImage = "c_76.png",
        	text = TR("我的战斗"),
            position = cc.p(1000 * Adapter.MinScale,45 * Adapter.MinScale),
            scale = Adapter.MinScale,
            clickAction = function()
                if not selfData.selfBattleRecord then
                    self:requestSelfBattleInfo()
                else
                    self:createBattleRecordLayer(selfData.selfBattleRecord,true)
                end
            end
    	},
    	[3] = {
        	normalImage = "c_76.png",
        	text = TR("我的竞猜"),
            position = cc.p(850 * Adapter.MinScale,45 * Adapter.MinScale),
            scale = Adapter.MinScale,
            clickAction = function()
                self:createMyGuessLayer()
            end
    	},
        [4] = {
            normalImage = "c_76.png",
            text = TR("奖励"),
            position = cc.p(700 * Adapter.MinScale,45 * Adapter.MinScale),
            scale = Adapter.MinScale,
            clickAction = function()
                self:createRewardView()
            end
        },
	}
	for _,v in ipairs(buttonInfoList) do
        local btn = ui.newButton(v)
        self.mNodeRoot:addChild(btn,5)
    end

    local stageList = {
    	[StageType.eStage_32] = "kfpw2_1.png",
    	[StageType.eStage_16] = "kfpw2_2.png",
    	[StageType.eStage_8]  = "kfpw2_3.png",
    	[StageType.eStage_4]  = "kfpw2_5.png",
    	[StageType.eStage_2]  = "kfpw2_6.png",
    	[StageType.eStage_1]  = "rrb_10002.png",
	}

	local stageSprite = ui.newSprite(stageList[StageType.eStage_32])
	stageSprite:setPosition(cc.p(95 * Adapter.MinScale, 70 * Adapter.MinScale))
	stageSprite:setScale(Adapter.MinScale)
	stageSprite:setTag(self.mCurStageType)
    stageSprite:setVisible(false)
	self.mNodeRoot:addChild(stageSprite)

	local function refreshSomeStage( stage )
		stageSprite:setVisible(true)
		stageSprite:setTexture(stageList[stage])
	end
	self._refresh_some_stage = refreshSomeStage

	buttonInfoList = {
		[1] = {
		-- sub
			normalImage = "c_59.png",
            position = cc.p(30 * Adapter.MinScale,70 * Adapter.MinScale),
            clickAction = function(pSender)
            	if self.mCurStageType * 2  > StageType.eStage_32 then
            		self.mCurStageType = self.mCurBattleStage
            	else
            		self.mCurStageType = math.ceil(self.mCurStageType * 2)
            	end

                refreshSomeStage(self.mCurStageType)

                if selfData.stageRecord[self.mCurGroupType] and selfData.stageRecord[self.mCurGroupType][self.mCurStageType] then
                    self.mPlayerListView._reload_data(selfData.stageRecord[self.mCurGroupType][self.mCurStageType])
                else
                    self:requestBattleRecord(self.mCurGroupType,self.mCurStageType)
                end
            end
		},
		-- add
		[2] = {
			normalImage = "c_29.png",
            position = cc.p(160 * Adapter.MinScale,70 * Adapter.MinScale),
            clickAction = function(pSender)
                if self.mCurStageType / 2 < self.mCurBattleStage then
            		self.mCurStageType = StageType.eStage_32
            	else
            		self.mCurStageType = math.ceil(self.mCurStageType / 2)
            	end
                refreshSomeStage(self.mCurStageType)

                if selfData.stageRecord[self.mCurGroupType] and selfData.stageRecord[self.mCurGroupType][self.mCurStageType] then
                    self.mPlayerListView._reload_data(selfData.stageRecord[self.mCurGroupType][self.mCurStageType])
                else
                    self:requestBattleRecord(self.mCurGroupType,self.mCurStageType)
                end
            end
		},
	}
	for _,v in ipairs(buttonInfoList) do
        local btn = ui.newButton(v)
        self.mNodeRoot:addChild(btn,5)
    end
end

function CSBSecondScene:createGroupTabView( ... )
	local curSelectBtn = nil
	local function swapSelect( pSender )
		if curSelectBtn then
			curSelectBtn:loadTexture("xshd_2.png",ccui.TextureResType.localType)
		end

		pSender:loadTexture("xshd_1.png",ccui.TextureResType.localType)
		curSelectBtn = pSender

		self.mCurGroupType = pSender:getTag()
        if selfData.stageRecord[self.mCurGroupType] and selfData.stageRecord[self.mCurGroupType][self.mCurStageType] then
            if self._refresh_some_stage then
                self._refresh_some_stage(self.mCurStageType)
            end

            if self.mPlayerListView and self.mPlayerListView._reload_data then
                self.mPlayerListView._reload_data(selfData.stageRecord[self.mCurGroupType][self.mCurStageType])
            end
        else
            self:requestBattleRecord(self.mCurGroupType,self.mCurStageType)
        end
	end

	local tabList = {
		[1] = {
			titleText = TR("杀殿粉丝"),
			tag = GroupType.eGroup_1,
			isDefault = true,
			y = 210,
		},
		[2] = {
			titleText = TR("犬迷部落"),
			tag = GroupType.eGroup_2,
			isDefault = false,
			y = 140,
		},
		[3] = {
			titleText = TR("奈落联盟"),
			tag = GroupType.eGroup_3,
			isDefault = false,
			y = 70,
		},
		[4] = {
			titleText = TR("桔梗大大"),
			tag = GroupType.eGroup_4,
			isDefault = false,
			y = 0,
		},
	}

	local layoutSize = cc.size(190,280)
	local layout = ccui.Layout:create()
	layout:setContentSize(layoutSize)
	layout:setTouchEnabled(false)
	layout:setAnchorPoint(cc.p(0,0))
	layout:setPosition(cc.p(0,display.height * 0.5 - layoutSize.height * 0.5))
	layout:setScale(Adapter.MinScale)
	self.mNodeRoot:addChild(layout)

	for i,v in ipairs(tabList) do
		local image = ccui.ImageView:create("xshd_2.png",ccui.TextureResType.localType)
        image:setTag(v.tag)
        image:setScale(0.6)
        image:setAnchorPoint(cc.p(0.5,0))
        image:setPosition(cc.p(layoutSize.width * 0.5,v.y))
        image:setTouchEnabled(true)
        layout:addChild(image)

        local label = ui.newLabel({
        	text = v.titleText,
        	size = 26,
        	font = _FONT_PANGWA,
        	color = ColorList.ccWhite,
        	needOutLine = true,
        })
        label:setAnchorPoint(cc.p(0.5,0.5))
        label:setPosition(cc.p(layoutSize.width * 0.5,v.y + image:getContentSize().height * 0.5 * 0.6))
        layout:addChild(label,5)

       	image:addTouchEventListener(function ( pSender,eventType )
       		if ccui.TouchEventType.ended ~= eventType or pSender == curSelectBtn then
				return
			end
			swapSelect(pSender)
       	end)

       	if v.isDefault then
            self.mCurGroupType = v.tag
       		image:loadTexture("xshd_1.png",ccui.TextureResType.localType)
            curSelectBtn = image
       	end
	end
end

function CSBSecondScene:createPlayerListView( ... )
	-- 段位标题背景图
    local tempSprite = ui.newSprite("kfpw_22.png")
    tempSprite:setPosition(cc.p((display.width - 190 * Adapter.MinScale) * 0.5 + 190 * Adapter.MinScale, display.height - 30 * Adapter.MinScale))
    tempSprite:setScale(Adapter.MinScale * 1.2)
    self.mNodeRoot:addChild(tempSprite)

    -- 段位
    local stageLab = ui.newLabel({
        text = string.format(TR("%s赛"),stageText[self.mCurStageType] or ""),
        size = 30,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        font = _FONT_PANGWA,
    })
    stageLab:setAnchorPoint(cc.p(0.5,0.5))
    stageLab:setPosition(cc.p(tempSprite:getContentSize().width / 2,33))
    tempSprite:setVisible(false)
    tempSprite:addChild(stageLab)

    local timeNode = cc.Node:create()
    timeNode:setPosition(cc.p((display.width - 190 * Adapter.MinScale) * 0.5 + 190 * Adapter.MinScale, display.height - 100 * Adapter.MinScale))
    timeNode:setVisible(false)
    self.mNodeRoot:addChild(timeNode)

    local bgTimeDownSprite = ui.newSprite("c_129.png")
    bgTimeDownSprite:setScale(0.3,0.8)
    timeNode:addChild(bgTimeDownSprite)

    local timeDownLab = ui.newLabel({
        text = TR("倒计时:"),
        color = ColorList.ccGreen,
        size = 24,
        font = _FONT_PANGWA,
    })
    timeDownLab:setAnchorPoint(cc.p(1,0.5))
    timeDownLab:setPosition(cc.p(-15,0))
    timeNode:addChild(timeDownLab)

    local timeDownValueLab = ui.newLabel({
        text = TR("00:00:00"),
        color = ColorList.ccWhite,
        font = _FONT_PANGWA,
        size = 24,
    })
    timeDownValueLab:setAnchorPoint(cc.p(0,0.5))
    timeDownValueLab:setPosition(cc.p(-10,0))
    timeNode:addChild(timeDownValueLab)

    local function refreshLabel( time )
        if self.mCurStageType == StageType.eStage_1 then
            stageLab:setString(stageText[self.mCurStageType])
        else
            stageLab:setString(string.format(TR("%s赛"),stageText[self.mCurStageType]))
        end
        tempSprite:setVisible(true)

        if not time or type(time) == "string" then return end
        local isVisible = (time - NetworkResData:getCurrentTime()) > 0 and true or false
        if isVisible then
            timeDownValueLab:setString(formatTime(time - NetworkResData:getCurrentTime()))
            timeDownValueLab:stopAllActions()

            schedule(timeDownValueLab,function ( ... )
                local timeVal = time - NetworkResData:getCurrentTime()
                if timeVal < 0 then
                    timeDownValueLab:setString("00:00:00")
                    timeDownValueLab:stopAllActions()

                    clearSelfData()
                    game.replaceScene(require("Challenge.CrossServerPVP.CSBSecondScene").new())
                else
                    timeDownValueLab:setString(formatTime(timeVal))
                end
            end,1)
        end

        timeNode:setVisible(isVisible)
    end

	local listViewSize = cc.size(950,500)
	local cellSize = cc.size(listViewSize.width,400)
	self.mPlayerListView = ccui.ListView:create()
    self.mPlayerListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mPlayerListView:setBounceEnabled(true)
    self.mPlayerListView:setContentSize(listViewSize)
    self.mPlayerListView:setPosition(cc.p((1136 - 950) * Adapter.MinScale,(display.height - 500 * Adapter.MinScale) * 0.45))
    self.mPlayerListView:setScale(Adapter.MinScale)
    self.mNodeRoot:addChild(self.mPlayerListView)

    local function cellFor_Root( ... )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)
        return layout
    end

    local function createCheckOrGuessButton( data,parent,stage,position )
        local clickCallback = nil
        local textStr = TR("查看")
        local isVisible = true
        if self.mCurBattleStage == stage then
            if not isGuessSomeStage(self.mCurStageType) then
                textStr = TR("竞猜")
                clickCallback = function ( ... )
                    self:createGuessLayer(data)
                end
            else
                isVisible = false
            end
        else
            clickCallback = function ( ... )
                self:createBattleRecordLayer(data,false)
            end
        end

        if isVisible then
            local guessButton = ui.newButton({
                normalImage = "c_8.png",
                text = textStr,
                scale = 0.8,
                position = position,--cc.p(cellSize.width * 0.5,cellSize.height * 0.15),
                clickAction = clickCallback,
            })
            parent:addChild(guessButton)
        end
    end

    local function cellFor_32( data )
        local layout = cellFor_Root()
    	local function createPlayerInfoUI( info )
    		local playerCard = require("Common.CardNode").new({
                isBigCard       = false,
                isTouchEnabled  = false,
                onClickCallback = function(cardNode, data)end
            })
            playerCard:setHero({HeroModelId = info.HeadImageId},{CardShowAttr.eBorder})

           	local cardSize = playerCard:getContentSize()
            if isGuessSomePlayer(info,self.mCurStageType,self.mCurGroupType) then
                local isGuessSprite = ui.newSprite("rrb_10003.png")
                isGuessSprite:setPosition(cc.p(cardSize.width * 0.75,cardSize.height * 0.75))
                playerCard:addChild(isGuessSprite,5)
            end

            local playerNameLab = ui.newLabel({
                text        = info.Name,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 22,
            })
            playerNameLab:setPosition(cc.p(cardSize.width * 0.5,-15))
            playerCard:addChild(playerNameLab)

            local serverLab = ui.newLabel({
                text        = info.Zone,
                size        = 20,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            serverLab:setPosition(cc.p(cardSize.width * 0.5,-50))
            playerCard:addChild(serverLab)

            return playerCard
    	end

    	for k,v in ipairs(data) do
    		local bgSprite = ui.newScale9Sprite("jd_2.png")
    		bgSprite:setContentSize(cc.size(cellSize.width,cellSize.height * 0.5))
    		bgSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * (k == 1 and 0.25 or 0.75)))
    		layout:addChild(bgSprite)

            local vsSprite = ui.newSprite("ggzj_2.png")
            vsSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.3))
            vsSprite:setScale(0.8)
            bgSprite:addChild(vsSprite,5)

            createCheckOrGuessButton(v,bgSprite,StageType.eStage_32,cc.p(cellSize.width * 0.5,cellSize.height * 0.15))

            for i,j in ipairs(v) do
                if not j then break end
                local playerCard = createPlayerInfoUI(j)
                playerCard:setPosition(cc.p(cellSize.width * (i == 1 and 0.2 or 0.8),cellSize.height * 0.32))
                bgSprite:addChild(playerCard)

                if self.mCurBattleStage ~= StageType.eStage_32 then
                    local cardSize = playerCard:getContentSize()
                    local winSprite = ui.newSprite("kfpw2_9.png")
                    if (isWin(v.IsWin) and i == 1) or (not isWin(v.IsWin) and i == 2) then
                        winSprite:setPosition(cc.p(cardSize.width * (i == 1 and 0.9 or 0.1),cardSize.height * 0.9))
                        playerCard:addChild(winSprite)
                    end
                end
            end
    	end
        return layout
    end

    local function cellFor_16( data )
        local layout = cellFor_Root()
        local function createPlayerInfoUI( info )
            local playerCard = require("Common.CardNode").new({
                isBigCard       = false,
                isTouchEnabled  = false,
                onClickCallback = function(cardNode, data)end
            })
            playerCard:setHero({HeroModelId = info.HeadImageId},{CardShowAttr.eBorder})

            local cardSize = playerCard:getContentSize()
            if isGuessSomePlayer(info,self.mCurStageType,self.mCurGroupType) then
                local isGuessSprite = ui.newSprite("rrb_10003.png")
                isGuessSprite:setPosition(cc.p(cardSize.width * 0.75,cardSize.height * 0.75))
                playerCard:addChild(isGuessSprite,5)
            end

            local playerNameLab = ui.newLabel({
                text        = info.Name,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 22,
            })
            playerNameLab:setPosition(cc.p(cardSize.width * 0.5,-15))
            playerCard:addChild(playerNameLab)

            local serverLab = ui.newLabel({
                text        = info.Zone,
                size        = 20,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            serverLab:setPosition(cc.p(cardSize.width * 0.5,-50))
            playerCard:addChild(serverLab)

            return playerCard
        end

        for k,v in ipairs(data) do
            local bgSprite = ui.newScale9Sprite("jd_2.png")
            bgSprite:setContentSize(cc.size(cellSize.width,cellSize.height * 0.5))
            bgSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * (k == 1 and 0.25 or 0.75)))
            layout:addChild(bgSprite)

            local vsSprite = ui.newSprite("ggzj_2.png")
            vsSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.3))
            vsSprite:setScale(0.8)
            bgSprite:addChild(vsSprite,5)

            createCheckOrGuessButton(v,bgSprite,StageType.eStage_16,cc.p(cellSize.width * 0.5,cellSize.height * 0.15))

            for i,j in ipairs(v) do
                if not j then break end
                local playerCard = createPlayerInfoUI(j)
                playerCard:setPosition(cc.p(cellSize.width * (i == 1 and 0.2 or 0.8),cellSize.height * 0.32))
                bgSprite:addChild(playerCard)

                if self.mCurBattleStage ~= StageType.eStage_16 then
                    local cardSize = playerCard:getContentSize()
                    local winSprite = ui.newSprite("kfpw2_9.png")
                    if (isWin(v.IsWin) and i == 1) or (not isWin(v.IsWin) and i == 2) then
                        winSprite:setPosition(cc.p(cardSize.width * (i == 1 and 0.9 or 0.1),cardSize.height * 0.9))
                        playerCard:addChild(winSprite)
                    end
                end
            end
        end
        return layout
    end

   	local function cellFor_8( data )
        local layout = cellFor_Root()
        local function createPlayerInfoUI( data,index )
            local node = ccui.Layout:create()
            node:setContentSize(cc.size(320,80))
            node:setAnchorPoint(cc.p(0.5,0.5))

            local bgSprite = ui.newScale9Sprite("kfpw2_8.png")
            bgSprite:setContentSize(cc.size(320,80))
            bgSprite:setPosition(cc.p(160,40))
            bgSprite:setRotation((index == 1 and 180 or 0))
            node:addChild(bgSprite)

            local heroModel = HeroModel.items[data.HeadImageId] or HeroModel.items[12010004] or {}
            local figureName = heroModel.largePic or "r_12010004"
            if heroModel.specialType == 255 and data.FashionModelId then -- 主角
                local fashionModel = FashionModel.items[data.FashionModelId]
                if fashionModel then
                    figureName = fashionModel.actionPic
                end
            end

            local figure = figure.createFigure({
                figureName = figureName,
                parent = node,
                --static = true,
                scale = 0.5,
                position = cc.p(index == 1 and 280 or 40,-40),
            })

            if isGuessSomePlayer(data,self.mCurStageType,self.mCurGroupType) then
                local isGuessSprite = ui.newSprite("rrb_10003.png")
                isGuessSprite:setPosition(cc.p(60, 260))
                isGuessSprite:setScale(1.5)
                figure:addChild(isGuessSprite,5)
            end

            local playerNameLab = ui.newLabel({
                text        = data.Name,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 22,
            })
            playerNameLab:setPosition(cc.p(index == 1 and 140 or 190,60))
            node:addChild(playerNameLab)

            local serverLab = ui.newLabel({
                text        = data.Zone,
                size        = 20,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            serverLab:setPosition(cc.p(index == 1 and 140 or 190,20))
            node:addChild(serverLab)

            return node
        end

        for k,v in ipairs(data) do
            local bgLayout = ccui.Layout:create()
            bgLayout:setContentSize(cc.size(cellSize.width,cellSize.height * 0.5))
            bgLayout:setPosition(cc.p(0,cellSize.height * 0.5 * (k - 1)))
            layout:addChild(bgLayout)

            local vsSprite = ui.newSprite("ggzj_2.png")
            vsSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.3))
            bgLayout:addChild(vsSprite,5)

            createCheckOrGuessButton(v,bgLayout,StageType.eStage_8,cc.p(cellSize.width * 0.5,cellSize.height * 0.1))

            for i,j in ipairs(v) do
                if not j then break end
                local playerinfoUI = createPlayerInfoUI(j,i)
                playerinfoUI:setPosition(cc.p(cellSize.width * (i == 1 and 0.2 or 0.8),cellSize.height * 0.5 * (i == 1 and 0.55 or 0.45)))
                bgLayout:addChild(playerinfoUI)

                if self.mCurBattleStage ~= StageType.eStage_8 then
                    local cardSize = playerinfoUI:getContentSize()
                    local winSprite = ui.newSprite("kfpw2_9.png")
                    if (isWin(v.IsWin) and i == 1) or (not isWin(v.IsWin) and i == 2) then
                        winSprite:setPosition(cc.p(cardSize.width * (i == 1 and 0.7 or 0.0),cardSize.height * 0.9))
                        playerinfoUI:addChild(winSprite)
                    end
                end
            end
        end
        return layout
   	end

   	local function cellFor_4( data )
   		local layout = cellFor_Root()
        local function createPlayerInfoUI( data )
            local bgLayout = ccui.Layout:create()
            bgLayout:setContentSize(cc.size(0,0))

            local sHeroNodeBkg = cc.Sprite:create("bz_1.png")
            sHeroNodeBkg:setPosition(cc.p(0,50))
            sHeroNodeBkg:setScale(0.9)
            bgLayout:addChild(sHeroNodeBkg)

            local heroModel = HeroModel.items[data.HeadImageId] or HeroModel.items[12010004] or {}
            local figureName = heroModel.largePic or "r_12010004"
            if heroModel.specialType == 255 and data.FashionModelId then -- 主角
                local fashionModel = FashionModel.items[data.FashionModelId]
                if fashionModel then
                    figureName = fashionModel.actionPic
                end
            end

            local figure = figure.createFigure({
                figureName  = figureName,
                parent      = bgLayout,
                scale       = 0.6,
                position    = cc.p(0,50),
            })

            if isGuessSomePlayer(data,self.mCurStageType,self.mCurGroupType) then
                local isGuessSprite = ui.newSprite("rrb_10003.png")
                isGuessSprite:setPosition(cc.p(60, 280))
                isGuessSprite:setScale(1.5)
                figure:addChild(isGuessSprite,5)
            end

            local playerNameLab = ui.newLabel({
                text        = data.Name,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 22,
            })
            playerNameLab:setPosition(cc.p(0,30))
            bgLayout:addChild(playerNameLab,5)

            local serverLab = ui.newLabel({
                text        = data.Zone,
                size        = 20,
                color       = ColorList.ccWhite,
                needOutLine = true,
                font        = _FONT_PANGWA,
            })
            serverLab:setPosition(cc.p(0,-5))
            bgLayout:addChild(serverLab,5)

            return bgLayout
        end

        local vsSprite = ui.newSprite("ggzj_2.png")
        vsSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.6))
        layout:addChild(vsSprite,5)

        createCheckOrGuessButton(data,layout,StageType.eStage_4,cc.p(cellSize.width * 0.5,cellSize.height * 0.1))

        for i,j in ipairs(data) do
            if not j then break end
            local playerinfoUI = createPlayerInfoUI(j)
            playerinfoUI:setPosition(cc.p(cellSize.width * (i == 1 and 0.25 or 0.75),cellSize.height * 0.2))
            layout:addChild(playerinfoUI)

            if self.mCurBattleStage ~= StageType.eStage_4 then
                local cardSize = playerinfoUI:getContentSize()
                local winSprite = ui.newSprite("kfpw2_9.png")
                if (isWin(data.IsWin) and i == 1) or (not isWin(data.IsWin) and i == 2) then
                    winSprite:setPosition(cc.p(i == 1 and 80 or -80,250))
                    playerinfoUI:addChild(winSprite)
                end
            end
        end
        return layout
   	end

   	local function cellFor_2( data )
   		local layout = cellFor_Root()
        local function createPlayerInfoUI( data )
            local bgLayout = ccui.Layout:create()
            bgLayout:setContentSize(cc.size(0,0))

            local sHeroNodeBkg = cc.Sprite:create("bz_1.png")
            sHeroNodeBkg:setPosition(cc.p(0,50))
            bgLayout:addChild(sHeroNodeBkg)

            local heroModel = HeroModel.items[data.HeadImageId] or HeroModel.items[12010004] or {}
            local figureName = heroModel.largePic or "r_12010004"
            if heroModel.specialType == 255 and data.FashionModelId then -- 主角
                local fashionModel = FashionModel.items[data.FashionModelId]
                if fashionModel then
                    figureName = fashionModel.actionPic
                end
            end

            local figure = figure.createFigure({
                figureName = figureName,
                parent = bgLayout,
                scale = 0.8,
                position = cc.p(0,50),
            })

            if isGuessSomePlayer(data,self.mCurStageType,self.mCurGroupType) then
                local isGuessSprite = ui.newSprite("rrb_10003.png")
                isGuessSprite:setPosition(cc.p(60, 290))
                isGuessSprite:setScale(1.2)
                figure:addChild(isGuessSprite,5)
            end

            local playerNameLab = ui.newLabel({
                text = data.Name,
                color = ColorList.ccWhite,
                font = _FONT_PANGWA,
                needOutLine = true,
                size = 25,
            })
            playerNameLab:setPosition(cc.p(0,30))
            bgLayout:addChild(playerNameLab,5)

            local serverLab = ui.newLabel({
                text = data.Zone,
                size = 20,
                color = ColorList.ccWhite,
                font = _FONT_PANGWA,
                needOutLine = true,
            })
            serverLab:setPosition(cc.p(0,0))
            bgLayout:addChild(serverLab,5)

            return bgLayout
        end

        local vsSprite = ui.newSprite("ggzj_2.png")
        vsSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.5))
        layout:addChild(vsSprite,5)

        createCheckOrGuessButton(data,layout,StageType.eStage_2,cc.p(cellSize.width * 0.5,cellSize.height * 0.1))

        for k,v in ipairs(data) do
            if not v then break end
            local playerinfoUI = createPlayerInfoUI(v)
            playerinfoUI:setPosition(cc.p(cellSize.width * (k == 1 and 0.3 or 0.7),cellSize.height * 0.1))
            layout:addChild(playerinfoUI)

            if self.mCurBattleStage ~= StageType.eStage_2 then
                local cardSize = playerinfoUI:getContentSize()
                local winSprite = ui.newSprite("kfpw2_9.png")
                if (isWin(data.IsWin) and k == 1) or (not isWin(data.IsWin) and k == 2) then
                    winSprite:setPosition(cc.p(k == 1 and 80 or -80,250))
                    playerinfoUI:addChild(winSprite)
                end
            end
        end
        return layout
   	end

   	local function cellFor_1( data )
        local layout = cellFor_Root()

        -- 特效
        ui.newEffect({
            parent = layout,
            effectName = "effect_ui_renwutupo_beijingguang",
            animation = "guang",
            position = cc.p(cellSize.width * 0.5, 200),
            loop = true,
            scale = 0.8,
            endRelease = true,
            startListener = function()
            end,
            completeListener = function()
            end,
        })

        local sHeroNodeBkg = cc.Sprite:create("bz_1.png")
        sHeroNodeBkg:setPosition(cc.p(cellSize.width * 0.5,50))
        sHeroNodeBkg:setScale(1.1)
        layout:addChild(sHeroNodeBkg)

   		local ch = data and data[1] or { HeadImageId = 12010004, FashionModelId = 0, Name = "" }
   		local heroModel = HeroModel.items[ch.HeadImageId] or HeroModel.items[12010004] or {}
        local figureName = heroModel.largePic or "r_12010004"
        if heroModel.specialType == 255 and ch.FashionModelId then -- 主角
            local fashionModel = FashionModel.items[ch.FashionModelId]
            if fashionModel then
                figureName = fashionModel.actionPic
            end
        end
        local figure = figure.createFigure({
            figureName = figureName,
            parent = layout,
            scale = 0.9,
            position = cc.p(cellSize.width * 0.5,50),
        })

        local playerNameLab = ui.newLabel({
            text = data[1].Name,
            color = ColorList.ccWhite,
            font = _FONT_PANGWA,
            needOutLine = true,
            size = 28,
        })
        playerNameLab:setPosition(cc.p(cellSize.width * 0.5,50))
        layout:addChild(playerNameLab,5)

        local serverLab = ui.newLabel({
            text = data[1].Zone,
            size = 24,
            color = ColorList.ccWhite,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        serverLab:setPosition(cc.p(cellSize.width * 0.5,15))
        layout:addChild(serverLab,5)

        local worshipButton = ui.newButton({
            normalImage = "kfpw2_7.png",
            position = cc.p(cellSize.width * 0.7,cellSize.height * 0.4),
            clickAction = function()
                self:requestWorship(self.mCurGroupType)
            end
        })
        layout:addChild(worshipButton)

        local function dealRedDotVisible(redDotSprite)
            local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eGodWorship)
            if not isOpen then
                redDotSprite:setVisible(false)
                return
            end

            local redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eGodWorship)
            redDotSprite:setVisible(redDotData == 1)
        end

        local tempSprite = ui.createBubble({
            position = cc.p(worshipButton:getContentSize().width * 0.9, worshipButton:getContentSize().height * 0.9)
        })
        worshipButton:addChild(tempSprite)

        local eventNames = {EventsName.eRedDotPrefix .. tostring(ModuleSub.eGodWorship) }
        Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(tempSprite)

        return layout
   	end

    local function formatData( data )
        if not data then return nil end
        local newTable = {}
        for i,key in ipairs({"Attacker","Defender"}) do
            -- 测试数据HeadImageId 为0
            if data[key.."HeadImageId"] == 0 then
                data[key.."HeadImageId"] = NetworkResData:getPlayerInfo().HeadImageId
            end

            table.insert(newTable,{
                Id              = data[key.."Id"],
                Name            = data[key.."Name"],
                HeadImageId     = data[key.."HeadImageId"],
                ServerId        = data[key.."ServerId"],
                Zone            = data[key.."Zone"],
                GuildName       = data[key.."GuildName"],
                FashionModelId  = data[key.."FashionModelId"],
                FAP             = data[key.."FAP"],
            })
        end
        newTable.BattleReportId = string.split(data.BattleReportId,",")
        newTable.IsWin          = data.IsWin
        newTable.BattleTime     = data.BattleTime
        return newTable
    end

    local function reloadData( data )
        -- 清空下listview的items
        refreshLabel(data.BattleTime)

        self.mPlayerListView:getInnerContainer():setPosition(cc.p(0,0))
        --self.mPlayerListView:jumpToTop()
        self.mPlayerListView:removeAllItems()
        self.mPlayerListView:setTouchEnabled(self.mCurStageType >= StageType.eStage_8)

        local k = 1
        while(data.BattleReport[k]) do
            -- 方便创建UI
            local cell = nil
            local curFormateData = formatData(data.BattleReport[k])
            local nextFormateData = formatData(data.BattleReport[k + 1])
            if self.mCurStageType == StageType.eStage_1 then
                cellSize = cc.size(950,cellSize.height)
                cell = cellFor_1(curFormateData)
                k = k + 1
            elseif self.mCurStageType == StageType.eStage_2 then
                cellSize = cc.size(950,cellSize.height)
                cell = cellFor_2(curFormateData)
                k = k + 1
            elseif self.mCurStageType == StageType.eStage_4 then
                cellSize = cc.size(475,cellSize.height)
                cell = cellFor_4(curFormateData)
                k = k + 1
            elseif self.mCurStageType == StageType.eStage_8 then
                cellSize = cc.size(950,cellSize.height)
                cell = cellFor_8({[1] = curFormateData,[2] = nextFormateData})
                k = k + 2
            elseif self.mCurStageType == StageType.eStage_16 then
                cellSize = cc.size(475,cellSize.height)
                cell = cellFor_16({[1] = curFormateData,[2] = nextFormateData})
                k = k + 2
            elseif self.mCurStageType == StageType.eStage_32 then
                cellSize = cc.size(475,cellSize.height)
                cell = cellFor_32({[1] = curFormateData,[2] = nextFormateData})
                k = k + 2
            else
                k = k + 1
            end

            if not tolua.isnull(cell) then
                self.mPlayerListView:pushBackCustomItem(cell)
            end
        end
    end
    self.mPlayerListView._reload_data = reloadData
end

-- 更具战斗排行获取对应下注的配置
--[[local playerFAPSort = {}
function CSBSecondScene:getFAPSortForGuess( data )
    if playerFAPSort[self.mCurGroupType] and playerFAPSort[self.mCurGroupType][self.mCurStageType] and playerFAPSort[self.mCurGroupType][self.mCurStageType][data.Id] then
        return playerFAPSort[self.mCurGroupType][self.mCurStageType][data.Id]
    end

    local sort = 1
    for k,v in pairs(selfData.stageRecord[self.mCurGroupType][self.mCurStageType]) do
        if data.Id ~= v.AttackerId then
            if data.FAP < v.AttackerFAP then
                sort = sort + 1
            end
        end

        if data.Id ~= v.DefenderId then
            if data.FAP < v.DefenderFAP then
                sort = sort + 1
            end
        end
    end

    if not playerFAPSort[self.mCurGroupType] then
        playerFAPSort[self.mCurGroupType] = {}
        if not playerFAPSort[self.mCurGroupType][self.mCurStageType] then
            playerFAPSort[self.mCurGroupType][self.mCurStageType] = {}
        end
    end
    playerFAPSort[self.mCurGroupType][self.mCurStageType][data.Id] = sort
    return sort
end
]]
-- 创建竞猜界面
function CSBSecondScene:createGuessLayer( playerData )
	local layer = createCommonLayerRoot(TR("选择竞猜玩家"))
    self:addChild(layer)

    local layout = ccui.Layout:create()
	layout:setContentSize(cc.size(layer.mBgSize.width * 0.75,layer.mBgSize.height * 0.38))
	layout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
	layout:setBackGroundColor(cc.c3b(167,201,203))
	layout:setPosition(cc.p(layer.mBgSize.width * 0.125,layer.mBgSize.height * 0.37))
	layer.mBgSprite:addChild(layout)

	local VSSprite = ui.newSprite("ggzj_2.png")
    VSSprite:setPosition(cc.p(layer.mBgSize.width * 0.5,layer.mBgSize.height * 0.55))
    layer.mBgSprite:addChild(VSSprite,5)

    local tempLabel = ui.newLabel({
        text    = TR("下注金额:"),
        color   = ColorList.ccBlack,
        size    = 24,
    })
    tempLabel:setPosition(cc.p(160,175))
    layer.mBgSprite:addChild(tempLabel)

    local moneyBgSprite = ui.newScale9Sprite("c_63.png")
    moneyBgSprite:setContentSize(cc.size(105,40))
    moneyBgSprite:setPosition(cc.p(320,175))
    layer.mBgSprite:addChild(moneyBgSprite)

    local function getGuessMoney( type )
        local stageTier = math.max(1, math.ceil((self.mCurStageType or 2) / 2))
        local stageTbl = PvpinterTopGamble.items[stageTier] or PvpinterTopGamble.items[1]
        local guessConfig = stageTbl and stageTbl[type]
        return guessConfig and AnalysisStrResList(guessConfig.betsAmount)[1].count or 10000
    end

    local moneyLabel = ui.newLabel({
        text    = getGuessMoney(1),
        color   = ColorList.ccWhite,
        size    = 24,
        font    = _FONT_PANGWA,
    })
    moneyLabel:setPosition(cc.p(320,175))
    layer.mBgSprite:addChild(moneyLabel,5)

    local curSelected = 1
    local curSelectedType = 1

    local function selectGuessPlayer( pSender,eventType )
    	local selected = (eventType == ccui.CheckBoxEventType.selected and true or false)
    	local other = (pSender:getTag() == 1 and 2 or 1)
    	curSelected = selected and pSender:getTag() or other

        curSelectedType = 1

        moneyLabel:setString(tostring(getGuessMoney(curSelectedType)))

        if not tolua.isnull(playerData[other].checkBox) then
    	   playerData[other].checkBox:setSelected(not selected)
        end
    end

	for i,v in ipairs(playerData) do
		local playerCard = require("Common.CardNode").new({
            isBigCard       = false,
            isTouchEnabled  = false,
            onClickCallback = function(cardNode, v)end
        })
        playerCard:setHero({HeroModelId = v.HeadImageId},{CardShowAttr.eBorder},nil,nil,v.FashionModelId)
		playerCard:setPosition(cc.p(layer.mBgSize.width * (i == 1 and 0.28 or 0.72),layer.mBgSize.height * 0.66))
		layer.mBgSprite:addChild(playerCard,5)

        local cardSize = playerCard:getContentSize()
        local playerNameLab = ui.newLabel({
            text        = v.Name or "",
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 20,
        })
        playerNameLab:setPosition(cc.p(cardSize.width * 0.5,-15))
        playerCard:addChild(playerNameLab,5)

        local serverLab = ui.newLabel({
            text        = v.Zone or "",
            size        = 18,
            needOutLine = true,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
        })
        serverLab:setPosition(cc.p(cardSize.width * 0.5,-42))
        playerCard:addChild(serverLab,5)

        local FAPLab = ui.newLabel({
            text        = TR("战力:")..ColorList.green..v.FAP,
            size        = 18,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        FAPLab:setPosition(cc.p(cardSize.width * 0.5,-65))
        playerCard:addChild(FAPLab,5)

        local checkBox = ccui.CheckBox:create()
        checkBox:loadTextureBackGround("c_48.png")
        checkBox:loadTextureBackGroundSelected("c_48.png")
        checkBox:loadTextureFrontCross("c_47.png")
        checkBox:setPosition(cc.p(cardSize.width * 0.52,-95))
        checkBox:setScale(0.6)
        checkBox:setTag(i)
        playerCard:addChild(checkBox)
        checkBox:addEventListener(selectGuessPlayer)
        playerData[i].checkBox = checkBox

        if i == curSelected then
        	checkBox:setSelected(true)
        end
	end

	local subButton = ui.newButton({
		normalImage = "bb_4.png",
       	text        = "-",
       	fontSize    = 35,
       	textColor   = cc.c3b(255,254,160),
        position    = cc.p(240,175),
        clickAction = function()
            curSelectedType = curSelectedType - 1
            curSelectedType = math.max(curSelectedType,1)
            moneyLabel:setString(tostring(getGuessMoney(curSelectedType)))
        end
	})
	layer.mBgSprite:addChild(subButton)

	local addButton = ui.newButton({
		normalImage = "bb_4.png",
       	text        = "+",
       	fontSize    = 35,
       	textColor   = cc.c3b(255,254,160),
        position    = cc.p(400,175),
        clickAction = function()
            local maxType = table.nums(PvpinterTopGamble.items[1])
            curSelectedType = curSelectedType + 1
            curSelectedType = math.min(curSelectedType,maxType)
            
            moneyLabel:setString(tostring(getGuessMoney(curSelectedType)))
        end
	})
	layer.mBgSprite:addChild(addButton)

	local uploadButton = ui.newButton({
		normalImage = "c_7.png",
       	text        = TR("提交"),
        position    = cc.p(layer.mBgSize.width * 0.5,110),
        clickAction = function()
            layer:removeFromParent()

            self:requestGuessBattle(curSelectedType,playerData[curSelected].Id)
        end
	})
	layer.mBgSprite:addChild(uploadButton)

    runCommonLayerOpenAction(layer)
end

-- 创建战报界面
function CSBSecondScene:createBattleRecordLayer( data ,isMySelf )
	local layer = createCommonLayerRoot(TR("战报"))
    self:addChild(layer)

   	local listViewSize = cc.size(layer.mBgSize.width * 0.75,layer.mBgSize.height * 0.6)
	local cellSize = cc.size(layer.mBgSize.width * 0.8,170)
	local recordListView = ccui.ListView:create()
    recordListView:setDirection(ccui.ScrollViewDir.vertical)
    recordListView:setBounceEnabled(true)
    recordListView:setContentSize(listViewSize)
    recordListView:setPosition(cc.p(layer.mBgSize.width * 0.125,layer.mBgSize.height * 0.15))
    layer.mBgSprite:addChild(recordListView)

    -- 创建三或者五场战斗的展示
    local function createARoundUI( data )
        local textRonda = {[1] = TR("第一场"),[2] = TR("第二场"),[3] = TR("第三场"),[4] = TR("第四场"),[5] = TR("第五场")}
        for i,v in ipairs(convertToByte(data.IsWin)) do
            local layout = ccui.Layout:create()
            layout:setContentSize(cc.size(listViewSize.width,cellSize.height))

            local recordDescLabel = ui.newLabel({
                text = string.format(TR("【%s赛】"),data.Strong and stageText[data.Strong] or stageText[self.mCurStageType]),
                color = ColorList.ccBlack,
                size = 25,
            })
            recordDescLabel:setAnchorPoint(cc.p(0,0.5))
            recordDescLabel:setPosition(cc.p(-10,cellSize.height * 0.9))
            layout:addChild(recordDescLabel)

            local rondaLabel = ui.newLabel({
                text = textRonda[i],
                color = ColorList.ccBlack,
                size = 20,
            })
            rondaLabel:setAnchorPoint(cc.p(0,0.5))
            rondaLabel:setPosition(cc.p(-10 + recordDescLabel:getContentSize().width,cellSize.height * 0.9))
            layout:addChild(rondaLabel)

            local bgLayout = ccui.Layout:create()
            bgLayout:setContentSize(cc.size(listViewSize.width,cellSize.height * 0.8))
            bgLayout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
            bgLayout:setBackGroundColor(cc.c3b(167,201,203))
            layout:addChild(bgLayout)

            local vsSprite = ui.newSprite("ggzj_2.png")
            vsSprite:setPosition(cc.p(listViewSize.width * 0.375,cellSize.height * 0.5))
            vsSprite:setScale(0.6)
            layout:addChild(vsSprite)

            local checkButton = ui.newButton({
                normalImage = "c_8.png",
                text = TR("查看"),
                position = cc.p(listViewSize.width * 0.85,cellSize.height * 0.4),
                clickAction = function()
                    self:requestCheckBattleRecord(data.GroupId or self.mCurGroupType,data.Strong or self.mCurStageType,data.BattleReportId[i],
                        {[1]=data[1].Name,[2]=data[2].Name})
                end
            })
            layout:addChild(checkButton)

            dump(data)

            for i,j in ipairs(data) do
                local playerCard = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = false,
                    onClickCallback = function(cardNode, j)end
                })
                playerCard:setHero({HeroModelId = j.HeadImageId},{CardShowAttr.eBorder},nil,nil,j.FashionModelId)
                playerCard:setPosition(cc.p(cellSize.width * (i == 1 and 0.15 or 0.55),cellSize.height * 0.5))
                layout:addChild(playerCard,5)

                local cardSize = playerCard:getContentSize()
                local winSprite = ui.newSprite("kfpw2_9.png")
                if v == 1 and i == 1 then
                    winSprite:setPosition(cc.p(cardSize.width * 0.9,cardSize.height * 0.9))
                    playerCard:addChild(winSprite)
                elseif v == 0 and i == 2 then
                    winSprite:setPosition(cc.p(cardSize.width * 0.9,cardSize.height * 0.9))
                    playerCard:addChild(winSprite)
                end

                local playerNameLab = ui.newLabel({
                    text = j.Name,
                    color = ColorList.ccWhite,
                    font = _FONT_PANGWA,
                    needOutLine = true,
                    size = 18,
                })
                playerNameLab:setPosition(cc.p(cardSize.width * 0.5,-20))
                playerCard:addChild(playerNameLab,5)
            end
            recordListView:pushBackCustomItem(layout)
        end
    end

    if isMySelf then
        if table.nums(data or {}) <= 0 then
            local emptyHintSprite =  ui.createLabelWithBg{
                bgFilename  = "c_136.png",
                labelStr    = TR("暂时还没有战报哦!"),
                fontSize    = 32,
                fontName    = _FONT_DEFAULT,
                needOutLine = true,
                offsetY     = -30,
                offset      = 300,
            }
            emptyHintSprite:setPosition(cc.p(layer.mBgSize.width / 2, layer.mBgSize.height / 2))
            emptyHintSprite:setScale(0.7)
            layer.mBgSprite:addChild(emptyHintSprite)
        else
            for i,v in ipairs(data) do
                local newTable = {}
                for i,key in ipairs({"Attacker","Defender"}) do
                    -- 测试数据HeadImageId 为0
                    if v[key.."HeadImageId"] == 0 then
                        v[key.."HeadImageId"] = NetworkResData:getPlayerInfo().HeadImageId
                    end

                    table.insert(newTable,{
                        Id              = v[key.."Id"],
                        Name            = v[key.."Name"],
                        HeadImageId     = v[key.."HeadImageId"],
                        ServerId        = v[key.."ServerId"],
                        Zone            = v[key.."Zone"],
                        GuildName       = v[key.."GuildName"],
                        FashionModelId  = v[key.."FashionModelId"],
                        FAP             = v[key.."FAP"],
                    })
                end
                newTable.BattleReportId = string.split(v.BattleReportId,",")
                newTable.IsWin      = v.IsWin
                newTable.Strong     = v.Strong
                newTable.GroupId    = v.GroupId
                createARoundUI(newTable)
            end
        end
    else
        createARoundUI(data)
    end

    -- 创建弹出动画
    runCommonLayerOpenAction(layer)
end

-- 创建我的竞猜界面
function CSBSecondScene:createMyGuessLayer( data )
    local layer = createCommonLayerRoot(TR("我的竞猜"))
    self:addChild(layer)

    local listViewSize = cc.size(layer.mBgSize.width * 0.75,280)
    local cellSize = cc.size(listViewSize.width,70)
    local guessListView = ccui.ListView:create()
    guessListView:setDirection(ccui.ScrollViewDir.vertical)
    guessListView:setBounceEnabled(true)
    guessListView:setItemsMargin(5)
    guessListView:setContentSize(listViewSize)
    guessListView:setPosition(cc.p(layer.mBgSize.width * 0.125,layer.mBgSize.height * 0.25))
    layer.mBgSprite:addChild(guessListView)

    local function createOneGuessInfo( data )
        local layout = ccui.Layout:create()
        layout:setContentSize(cc.size(listViewSize.width,cellSize.height))
        layout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        layout:setBackGroundColor(cc.c3b(167,201,203))

        local stageLabel = ui.newLabel({
            text = string.format(TR("【%s赛】"),stageText[data.Strong]),
            color = ColorList.ccBlack,
            size = 25,
        })
        stageLabel:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.7))
        layout:addChild(stageLabel)

        local guessLabel = ui.newLabel({
            text        = data.IsWin >= 0 and (data.IsWin > 0 and TR("竞猜成功") or TR("正在竞猜")) or TR("竞猜失败"),
            color       = data.IsWin >= 0 and ColorList.ccGreen or ColorList.ccRed,
            size        = 20,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        guessLabel:setAnchorPoint(cc.p(0,0.5))
        guessLabel:setPosition(cc.p(10,20))
        layout:addChild(guessLabel)

        local stageTier = math.max(1, math.ceil((data.Strong or 2) / 2))
        local stageTbl = PvpinterTopGamble.items[stageTier] or PvpinterTopGamble.items[1]
        local guessConfig = stageTbl and (stageTbl[data.BetsType] or stageTbl[1])
        local timesLabel = ui.newLabel({
            text        = string.format(TR("赔率:%s,"), (guessConfig and guessConfig.oddsDes) or "1:2"),
            size        = 20,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        timesLabel:setAnchorPoint(cc.p(0,0.5))
        timesLabel:setPosition(cc.p(guessLabel:getContentSize().width + 15,20))
        layout:addChild(timesLabel)

        local moneyLabel = ui.newLabel({
            text        = data.IsWin >= 0 and (data.IsWin > 0 and TR("获得奖金") or TR("下注金额")) or TR("失去本金"),
            size        = 20,
            color       = data.IsWin >= 0 and ColorList.ccGreen or ColorList.ccRed,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        moneyLabel:setAnchorPoint(cc.p(0,0.5))
        moneyLabel:setPosition(cc.p(timesLabel:getContentSize().width + timesLabel:getPositionX(),20))
        layout:addChild(moneyLabel)

        local rewardConfig = AnalysisStrResList(guessConfig.rewardAmount)
        local coinSprite = ui.newSprite(getDaibiImage(rewardConfig[1].resourcetypeSub,rewardConfig[1].modelId))
        coinSprite:setAnchorPoint(cc.p(0,0.5))
        coinSprite:setPosition(cc.p(moneyLabel:getContentSize().width + moneyLabel:getPositionX(),20))
        layout:addChild(coinSprite)

        local coinNumLabel = ui.newLabel({
            text        = tostring(data.IsWin > 0 and rewardConfig[1].count or AnalysisStrResList(guessConfig.betsAmount)[1].count),
            size        = 20,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        coinNumLabel:setAnchorPoint(cc.p(0,0.5))
        coinNumLabel:setPosition(cc.p(coinSprite:getContentSize().width + coinSprite:getPositionX(),20))
        layout:addChild(coinNumLabel)

        if data.IsReward == 1 then
            local tempSprite = ui.newSprite("c_231.png")
            tempSprite:setPosition(cc.p(listViewSize.width * 0.93,cellSize.height * 0.7))
            layout:addChild(tempSprite)
        end

        return layout,(data.IsWin > 0 and rewardConfig[1].count or 0)
    end

    local getTotalMoney = 0
    local isReciveReward = false
    local function reloadData( ... )
        getTotalMoney = 0
        isReciveReward = false
        guessListView:removeAllItems()
        if table.nums(selfData.guessInfo or {}) > 0 then
            for i,v in ipairs(selfData.guessInfo or {}) do
                local item,getMoney = createOneGuessInfo(v)
                if not tolua.isnull(item) then
                    if v.IsReward == 0 and v.IsWin == 1 then
                        isReciveReward = true
                    end
                    guessListView:pushBackCustomItem(item)
                end
                getTotalMoney = getTotalMoney + getMoney
            end
        else
            local emptyHintSprite =  ui.createLabelWithBg{
                bgFilename  = "c_136.png",
                labelStr    = TR("你暂时还没有竞猜哦!"),
                fontSize    = 32,
                fontName    = _FONT_DEFAULT,
                needOutLine = true,
                offsetY     = -30,
                offset      = 300,
            }
            emptyHintSprite:setPosition(cc.p(layer.mBgSize.width / 2, layer.mBgSize.height / 2))
            emptyHintSprite:setScale(0.7)
            layer.mBgSprite:addChild(emptyHintSprite)
        end
    end
    -- 加载竞猜信息
    reloadData()

    local moneyLabel = ui.newLabel({
        text        = TR("累积获得"),
        size        = 22,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    moneyLabel:setAnchorPoint(cc.p(0,0.5))
    moneyLabel:setPosition(cc.p(70,110))
    layer.mBgSprite:addChild(moneyLabel)

    local coinSprite = ui.newSprite(getDaibiImage(1112,0))
    coinSprite:setAnchorPoint(cc.p(0,0.5))
    coinSprite:setPosition(cc.p(moneyLabel:getContentSize().width + moneyLabel:getPositionX() + 5,110))
    layer.mBgSprite:addChild(coinSprite)

    local coinNumLabel = ui.newLabel({
        text = tostring(getTotalMoney),
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    coinNumLabel:setAnchorPoint(cc.p(0,0.5))
    coinNumLabel:setPosition(cc.p(coinSprite:getContentSize().width + coinSprite:getPositionX() + 5,110))
    layer.mBgSprite:addChild(coinNumLabel)

    local getRewardButton 
    getRewardButton = ui.newButton({
        normalImage = (isReciveReward and "c_76.png" or "c_84.png"),
        text = TR("领取奖励"),
        position = cc.p(layer.mBgSize.width * 0.75,110),
        clickAction = function()
            if not isReciveReward then
                ui.showFlashView({parent = layer,text =TR("暂无可以领取的奖励")})
                return
            end

            self:requestReciveGuessReward(function ( ... )
                reloadData()

                if not isReciveReward then
                    getRewardButton:loadTextures("c_84.png","c_84.png")
                end
            end)
        end
    })
    layer.mBgSprite:addChild(getRewardButton)

    runCommonLayerOpenAction(layer)
end

-- 创建奖励预览界面
function CSBSecondScene:createRewardView( ... )
    local layer = createCommonLayerRoot(TR("排名奖励预览"))
    self:addChild(layer)

    local listViewSize = cc.size(layer.mBgSize.width * 0.75,layer.mBgSize.height * 0.6)
    local cellSize = cc.size(listViewSize.width,120)
    local rewardListView = ccui.ListView:create()
    rewardListView:setDirection(ccui.ScrollViewDir.vertical)
    rewardListView:setBounceEnabled(true)
    rewardListView:setItemsMargin(5)
    rewardListView:setContentSize(listViewSize)
    rewardListView:setPosition(cc.p(layer.mBgSize.width * 0.125,layer.mBgSize.height * 0.15))
    layer.mBgSprite:addChild(rewardListView)

    local function cellForList( data )
        local layout = ccui.Layout:create()
        layout:setBackGroundImage("c_27.png")
        layout:setBackGroundImageScale9Enabled(true)
        layout:setContentSize(cellSize)

        local rankBgSprite = ui.newSprite("c_60.png")
        rankBgSprite:setScale(0.7)
        rankBgSprite:setPosition(cc.p(90, 60))
        layout:addChild(rankBgSprite)

        if data.rankMax == data.rankMin and data.rankMax == 1 then
            local rankSprite = ui.newSprite("kfpw2_13.png")
            rankSprite:setPosition(cc.p(75,60))
            rankSprite:setScale(0.9)
            layout:addChild(rankSprite)
        else
            local rankLabel = ui.newLabel({
                text = (data.rankMax == data.rankMin and string.format(TR("第%d名"),data.rankMax) or (data.rankMin.."~"..data.rankMax..TR("名"))),
                size = 24,
                font = _FONT_BUTTON,
                color = ColorList.ccGold,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                needOutLine = true,
            })
            rankLabel:setPosition(cc.p(75,60))
            layout:addChild(rankLabel)
        end

        local listview = ccui.ListView:create()
        listview:setDirection(ccui.ScrollViewDir.horizontal)
        listview:setBounceEnabled(true)
        listview:setItemsMargin(5)
        listview:setContentSize(cc.size(285,120))
        listview:setPosition(cc.p(125,10))
        layout:addChild(listview)

        for i,v in ipairs(AnalysisStrResList(data.reward)) do
            local tempCard = createCardNode({
                isBigCard = false,
                isTouch = true,
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            tempCard:setScale(0.8)
            listview:pushBackCustomItem(tempCard)
         end
         return layout
    end

    for i = table.nums(PvpinterTopRewardRelation.items),1,-1 do
        local item = cellForList(PvpinterTopRewardRelation.items[i])
        if not tolua.isnull(item) then
            rewardListView:pushBackCustomItem(item)
        end
    end
    runCommonLayerOpenAction(layer)
end

-- 查看战斗,玩家开始战斗入口
function CSBSecondScene:startBattle( data,playerData,battleMeta )
    local isLookBack = self.mIsLookBack
    local curData = {
        curStage = self.mCurBattleStage,
        stage = self.mCurStageType,
        group = self.mCurGroupType,
    }

    -- 缓存数据，不清理
    selfData.needClear = false
    if type(data) == "table" and type(data.FightObjs) == "table" then
        for _, obj in pairs(data.FightObjs) do
            if type(obj) == "table" then
                obj.CombatRounds = -1
            end
        end
    end
    local leftName = (type(playerData) == "table" and playerData[1]) or "Bên Trái"
    local rightName = (type(playerData) == "table" and playerData[2]) or "Bên Phải"
    local display = getBattleDisplayInfo(BattleType.eCheckBattle)
    require("ComBattle.BattleEntry"):startBattle({
        data = data,
        --display = getBattleDisplayInfo(BattleType.eCheckBattle),
        --nameLeft = leftName,
        --nameRight = rightName,
        skip = display.skip,
        tuoguan = display.tuoguan,
        skill = display.skill,
        mapId = ConfigFunc:getBattleNodeBgList(),
        callback = function(result)
            local hasRealResult = (type(result) == "table" and result.result ~= nil)
            local leftWin = hasRealResult and (result.result == true or result.result == 1)
            local function returnToBracket()
                local nextScene = require("Challenge.CrossServerPVP.CSBSecondScene").new(isLookBack, curData)
                game.replaceRootScene(nextScene)
                if hasRealResult and ui and ui.showFlashView then
                    local winnerName = leftWin and leftName or rightName
                    ui.showFlashView({
                        text = string.format("Kết quả trận đấu: %s giành chiến thắng!", tostring(winnerName)),
                    })
                end
            end

            if hasRealResult and type(battleMeta) == "table" and battleMeta.guid then
                -- Clear cached bracket/report so refreshed Chiến Báo reflects verified real outcome
                selfData.stageRecord = {}
                selfData.selfBattleRecord = nil
                selfData.selfBattleReport = nil
                HttpRequest("PVPinterTop", "SyncBattleResult", {
                    battleMeta.groupId or curData.group or 1,
                    battleMeta.stage or curData.stage or 32,
                    tostring(battleMeta.guid),
                    leftWin and 1 or 0,
                }, function()
                    returnToBracket()
                end)
            else
                returnToBracket()
            end
        end})
end

-- 获取战报
function CSBSecondScene:requestBattleRecord( group,stage,callback )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "GetBattleReport", {group,stage}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if self.mCurBattleStage <= 0 then
                self.mCurBattleStage = retVal.Value.Strong
            end

            self.mCurStageType = retVal.Value.Strong

            if not selfData.stageRecord[group] then
                selfData.stageRecord[group] = {}
            end

            selfData.stageRecord[group][self.mCurStageType] = retVal.Value

            if self._refresh_some_stage then
                self._refresh_some_stage(self.mCurStageType)
            end

            if self.mPlayerListView and self.mPlayerListView._reload_data then
                self.mPlayerListView._reload_data(selfData.stageRecord[group][self.mCurStageType])
            end

            if callback then
                callback()
            end
        end
    end)
end

-- 请求队某场战斗进行竞猜
function CSBSecondScene:requestGuessBattle( type,guid )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "Bet", {type,guid,self.mCurStageType,self.mCurGroupType}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            ui.showFlashView({parent = self,text = TR("下注成功")})

            selfData.guessInfo = selfData.guessInfo or {}
            -- 下注成功后,更新下我的竞猜信息
            if retVal.Value.PVPinterTopBetInfo then
                table.insert(selfData.guessInfo,retVal.Value.PVPinterTopBetInfo)
            end
            -- 需要刷新下显示
            local curStageData = selfData.stageRecord and selfData.stageRecord[self.mCurGroupType] and selfData.stageRecord[self.mCurGroupType][self.mCurStageType]
            if curStageData and self.mPlayerListView and self.mPlayerListView._reload_data then
                self.mPlayerListView._reload_data(curStageData)
            end
        end
    end)
end

-- 请求我的具体战斗信息
function CSBSecondScene:requestSelfBattleInfo( playerId )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "GetOwnBattleReport", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            selfData.selfBattleReport = retVal.Value.BattleReport
            self:createBattleRecordLayer(selfData.selfBattleReport,true)
        end
    end)
end

-- 获取我的竞猜信息
function CSBSecondScene:requestMyGuessInfo( callback )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "GetOwnInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            selfData.guessInfo = retVal.Value.PVPinterTopBetInfo
            if callback then
                callback()
            end
        end
    end)
end

-- 查看玩家对战
function CSBSecondScene:requestCheckBattleRecord( groupId,stage,guid,data )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "GetBattleContent", {groupId,stage,guid}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            if retVal.Value.FightInfo and retVal.Value.FightInfo.ClientRes then
                self:startBattle(retVal.Value.FightInfo.ClientRes, data, {
                    groupId = groupId,
                    stage = stage,
                    guid = guid,
                })
            end
        end
    end)
end

-- 膜拜每个分组的冠军
function CSBSecondScene:requestWorship( groupId )
    LoadingWait:begin(self)
    HttpRequest("PvpinterTopWorshipInfo", "Worship", {groupId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
        end
    end)
end

function CSBSecondScene:requestReciveGuessReward( callback )
    LoadingWait:begin(self)
    HttpRequest("PVPinterTop", "BetReward", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)

            if type(retVal.Value.PVPinterTopBetInfo) == "table" then
                selfData.guessInfo = retVal.Value.PVPinterTopBetInfo
            else
                for i,v in ipairs(selfData.guessInfo or {}) do
                    if v.IsWin > 0 and v.IsReward == 0 then
                        v.IsReward = 1
                    end
                end
            end

            if callback then
                callback()
            end
        end
    end)
end

return CSBSecondScene