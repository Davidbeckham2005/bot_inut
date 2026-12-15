--[[
    文件名：ArenaHomeScene
	描述：竞技场主页面
	创建人：liaoyuangang
	创建时间：2015.02.02
-- ]]

require("Data.Rule")
--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
local ArenaHomeScene = class("ArenaHomeScene", function(onCloseCallback)
    return ui.newScene("ArenaHomeScene")
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()
local sharedDirector = cc.Director:getInstance()

-- 调用战斗页面后重新回到这个页面是需要的数据
local LastArenaData = {}

-- 是否需要使用该页面上次的数据
local needLastData = nil

-- 获取战斗数据前的等级
local beforeFightLv = nil

-- 获取玩家从某排名提升到另外一个排名可获得的钻石
local function getUpgradeRankRewardDiamond(oldRank, oldStep, newRank)
    local tempReward = ConfigFunc:getUpgradeRankReward(oldRank, oldStep, newRank)
    for _, item in pairs(tempReward) do
        if item.resourcetypeSub == ResourcetypeSub.eDiamond then
            print("getUpgradeRankRewardDiamond:", item.count)
            return item.count
        end
    end
    return 0
end

--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function ArenaHomeScene:ctor(onCloseCallback)
    -- 关闭该窗体时通知调用者的回调函数
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mSelfIndexInList = 1

    --新建个Layer容器，存放所有元素
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    self.mBgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "jd_8.jpg",
        closeBtnImage = "c_15.png",
        returnAction = function()
            if not self.onCloseCallback then
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            else
                self.onCloseCallback()
            end
        end })
    self:addChild(self.mBgLayer)

    -- 页面右半部分的大小 (Safe Area aware)
    local scale = Adapter.MinScale
    self.mSafeLeft = Adapter.SafeLeft or 0
    self.mSafeRight = Adapter.SafeRight or display.width
    self.mSafeBottom = Adapter.SafeBottom or 0
    self.mSafeTop = Adapter.SafeTop or display.height

    local safeWidth = self.mSafeRight - self.mSafeLeft
    local safeHeight = self.mSafeTop - self.mSafeBottom
    self.mRightBgSize = cc.size(570 * scale, math.max(240 * scale, safeHeight - 195 * scale))
    -- 页面右半部分列表中cell的大小
    self.mRightCellSize = cc.size(self.mRightBgSize.width, 130 * scale)
    -- 页面左半部分的大小
    self.mLeftBgSize = cc.size(math.max(260 * scale, safeWidth - self.mRightBgSize.width - 30 * scale), safeHeight)
    self.mRightPanelLeft = self.mSafeRight - 15 * scale - self.mRightBgSize.width
    self.mRightPanelBottom = self.mSafeBottom + 110 * scale
    --
    self.mRightBgSprite = cc.Scale9Sprite:create("jd_2.png")
    self.mRightBgSprite:setContentSize(self.mRightBgSize)
    self.mRightBgSprite:setPosition(cc.p(
        self.mRightPanelLeft + self.mRightBgSize.width / 2,
        self.mRightPanelBottom + self.mRightBgSize.height / 2
    ))
    self.mBgLayer:addChild(self.mRightBgSprite)

    -- 竞技场数据, 界面展示的依据
    if not needLastData then
        LastArenaData.mArenaInfo = {}
    end

    -- 创建领奖倒计时Label
    self.mRewardEndTimeLabel = nil
    -- 创建页面左半部分
    self:createLayerLeft()
    -- 创建页面右半部分
    self:createLayerRight()
end

function ArenaHomeScene:onEnterTransitionFinish()
    if not self.mRefreshHandle then
        local tempScheduler = cc.Director:getInstance():getScheduler()
        self.mRefreshHandle = tempScheduler:scheduleScriptFunc(function(delay)
        -- 刷新领奖倒计时
            if not tolua.isnull(self) and not tolua.isnull(self.mRewardEndTimeLabel) then
                local currTime = NetworkResData:getCurrentTime()
                -- 如果领奖倒计时小于当前时间，需要手动修正一下倒计时
                if currTime < LastArenaData.mArenaInfo.RewardTimeStart then
                    local endTime = LastArenaData.mArenaInfo.RewardTimeStart - currTime
                    self.mRewardEndTimeLabel:setString(formatTimeEx(endTime))
                elseif currTime < LastArenaData.mArenaInfo.RewardTimeEnd then
                    self.mRewardEndTimeLabel:setString(TR("发奖中..."))
                else
                    LastArenaData.mArenaInfo.RewardTimeStart = LastArenaData.mArenaInfo.RewardTimeStart + 24 * 60 * 60
                    LastArenaData.mArenaInfo.RewardTimeEnd = LastArenaData.mArenaInfo.RewardTimeEnd + 24 * 60 * 60
                    local endTime = math.max(0, LastArenaData.mArenaInfo.RewardTimeStart - currTime)
                    self.mRewardEndTimeLabel:setString(formatTimeEx(endTime))
                end

                -- 刷新倒计时
                if LastArenaData.mArenaInfo.RefreshDate then
                    local tempTime = LastArenaData.mArenaInfo.RefreshDate - currTime
                    if tempTime >= 0 then
                        self.mUnlockRefreshLabel:setString(formatTimeEx(tempTime))
                    else
                        self.mUnlockRefreshLabel:setString("")
                    end
                else
                    self.mUnlockRefreshLabel:setString("")
                end
--                self:refreshLayer()
            end
        end, 0.5, false)
    end

    if not self.mNotFirstOnEnter then
        self.mNotFirstOnEnter = true
        if not needLastData then
            beforeFightLv = nil
            -- 向服务器请求竞技场数据
            self:getPVPInfoRequest()

            -- 执行该页面当前的新手引导
            self:executeGuide()
        end
    end

    self:dealLastViewData()
    self:refreshLayer()
end

function ArenaHomeScene:onExitTransitionStart()
    if self.mRefreshHandle then
        local tempScheduler = cc.Director:getInstance():getScheduler()
        tempScheduler:unscheduleScriptEntry(self.mRefreshHandle)
        self.mRefreshHandle = nil
    end
end

--- 刷新页面数据
function ArenaHomeScene:refreshLayer()
    local player = NetworkResData:getPlayerInfo()

    -- 玩家当前排名
    --    if self.mRankLabel then
    --        self.mRankLabel:setString(string.format(TR("当前排名：%d"), self.mArenaInfo.Rank or 0))
    --    end

    -- 玩家的总战力
    if self.mPlayerFAPLabel then
        self.mPlayerFAPLabel:setString(string.format(TR("总战力: {FFFFFF}%d"), player.FAP))
    end
    if self.mSTALabel then
        self.mSTALabel:setString(string.format(TR("耐力：%d/%d"), player.STA, player.STAMaxNum))
    end

    if self.mPlayerLvLabel then
        self.mPlayerLvLabel:setString(string.format("%d", player.Lv))
    end

    if self.mMaxRankLabel then
        self.mMaxRankLabel:setString(string.format(TR("最高排名：%d"), LastArenaData.mArenaInfo.HistoryMaxRank or 0))
    end

    -- 当前决斗场的阶数
    if self.mStepLabel then
        local tempInfo = LastArenaData.mArenaInfo
        local tempCount = getUpgradeRankRewardDiamond(tempInfo.HistoryMaxRank or 1000, tempInfo.HistoryMaxStep or 1, 1)
        if tempInfo.Rank ~= 1 then
            local tempStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
            self.mStepLabel:setString(string.format(TR("%d阶最高获得{%s}{FFFFFF}%d"), tempInfo.HistoryMaxStep or 1, tempStr, tempCount))
        else
            self.mStepLabel:setString(string.format(TR("%d阶决斗场"), tempInfo.HistoryMaxStep or 1))
        end
    end

    --
    if self.mRewardHintLabel then
        local lastRewardRank = #PvpRankFirstRewardRelation.items[LastArenaData.mArenaInfo.HistoryMaxStep or 1]
        self.mRewardHintLabel:setString(string.format(TR("最高排名进入前%d名，每次排名上升可获得钻石"), lastRewardRank))
    end

    self:refreshPlayerReward()
end

--- 创建玩家当前排名以及可以获得的奖励
function ArenaHomeScene:refreshPlayerReward()
    if not self.mLeftRewardNode then
        -- 玩家属性的背景
        self.mLeftRewardNode = cc.Node:create()
        self.mLeftRewardNode:setPosition(cc.p(0, 0))
        self.mLeftNode:addChild(self.mLeftRewardNode)
    end
    self.mLeftRewardNode:removeAllChildren()

    local tempPosY = self.mLeftBgSize.height * 0.28
    -- 当前排名奖励 标题
    local titleLabel = ui.newLabel({
        text = TR("当前排名奖励(每日22:00结算)"),
        size = 28 * Adapter.MinScale,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mLeftBgSize.width / 2,
        y = tempPosY,
        needShadow = true,                  -- 是否需要阴影
    })
    titleLabel:setAnchorPoint(cc.p(0.5, 1))
    self.mLeftRewardNode:addChild(titleLabel)
    tempPosY = tempPosY - 40 * Adapter.MinScale


    local player = NetworkResData:getPlayerInfo()
    require("Config.PvpRankRewardRelation")
    local tempStep = math.max(1, math.min(LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.HistoryMaxStep or 1, PvpRankRewardRelation.items_count))
    local stepRows = PvpRankRewardRelation.items[tempStep] or PvpRankRewardRelation.items[1]
    local maxCount = stepRows and #stepRows or 0
    local rawRank = LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.Rank
    local tempRank = (rawRank and rawRank >= 1) and math.min(math.floor(rawRank), math.max(1, maxCount)) or math.max(1, maxCount)
    local tempRewardItem = stepRows and stepRows[tempRank]

    -- 如果玩家排名没有在1000名以内，则没有排名奖励
    if not LastArenaData.mArenaInfo or not rawRank or rawRank < 1 or rawRank > maxCount or not tempRewardItem then
        local tempLabel = ui.newLabel({
            text = string.format(TR("%d名以内可获得每日奖励"), maxCount),
            size = 26 * Adapter.MinScale,
            color = ColorList.ccGold,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mLeftBgSize.width / 2,
            y = tempPosY,
            needShadow = true,                  -- 是否需要阴影
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 1))
        self.mLeftRewardNode:addChild(tempLabel)
        return
    end

    -- 可获得奖励
    -- 当前排名可获得声望
    local tempPosX = self.mLeftBgSize.width * 0.2
    -- 声望图标
    local tempSprite = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.ePVPCoin))
    tempSprite:setPosition(cc.p(tempPosX, tempPosY))
    tempSprite:setAnchorPoint(cc.p(1, 1))
    self.mLeftRewardNode:addChild(tempSprite)
    -- 声望值和背景
    tempSprite, self.mRewardPvpCoinLabel = ui.createLabelWithBg({
        bgFilename = "c_63.png",
        labelStr = tostring(tempRewardItem.PVPCoin),
        fontName = _FONT_DEFAULT,
        fontSize = 24,
        color = ColorList.ccWhite,
        alignType = ui.TEXT_ALIGN_LEFT,
        offsetRate = 0.1,
        needShadow = true,                  -- 是否需要阴影
    })
    tempSprite:setScale(Adapter.MinScale)
    tempSprite:setPosition(cc.p(tempPosX, tempPosY))
    tempSprite:setAnchorPoint(cc.p(0, 1))
    self.mLeftRewardNode:addChild(tempSprite)

    tempPosX = self.mLeftBgSize.width * 0.2 + 180 * Adapter.MinScale
    -- 金币图标
    tempSprite = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGold))
    tempSprite:setPosition(cc.p(tempPosX, tempPosY))
    tempSprite:setAnchorPoint(cc.p(1, 1))
    self.mLeftRewardNode:addChild(tempSprite)
    -- 金币值和背景
    tempSprite, self.mRewardGoldLabel = ui.createLabelWithBg({
        bgFilename = "c_63.png",
        labelStr = tostring(tempRewardItem.rawGold * player.Lv),
        fontName = _FONT_DEFAULT,
        fontSize = 24,
        color = ColorList.ccWhite,
        alignType = ui.TEXT_ALIGN_LEFT,
        offsetRate = 0.1,
        needShadow = true,                  -- 是否需要阴影
    })
    tempSprite:setScale(Adapter.MinScale)
    tempSprite:setPosition(cc.p(tempPosX, tempPosY))
    tempSprite:setAnchorPoint(cc.p(0, 1))
    self.mLeftRewardNode:addChild(tempSprite)
end

--- 创建页面左半部分
function ArenaHomeScene:createLayerLeft()
    self.mLeftNode = cc.Node:create()
    self.mLeftNode:setPosition(cc.p(self.mSafeLeft or 0, self.mSafeBottom or 0))
    self.mBgLayer:addChild(self.mLeftNode)

    local player = NetworkResData:getPlayerInfo()

    -- 领衔主将的阴影
    local tempSprite = cc.Sprite:create("c_67.png")
    tempSprite:setScale(Adapter.MinScale)
    tempSprite:setPosition(cc.p(self.mLeftBgSize.width / 2, self.mLeftBgSize.height * 0.3))
    self.mLeftNode:addChild(tempSprite)

    -- 创建玩家领衔主将
    local formInfo = NetworkResData:getFormationInfo()
    local tempSlot = formInfo and formInfo.SlotInfos and formInfo.SlotInfos[1]

    --领衔战将取玩家的头像模型ID
    local cardNode = require("Common.CardNode").new({isBigCard = true,})
    cardNode:setPosition(self.mLeftBgSize.width / 2, self.mLeftBgSize.height * 0.2)
    cardNode:setScale(0.8 * Adapter.MinScale)
    cardNode:setAnchorPoint(cc.p(0.5, 0))
    self.mLeftNode:addChild(cardNode)
    cardNode:setHero({HeroModelId = NetworkResData:getPlayerInfo().HeadImageId},
        {}, true, "", player.FashionModelId)

    -- 领衔战将 (horizontal ribbon cleanly above player/warrior name)
    local fontBg = ui.newSprite("bz_2.png")
    fontBg:setRotation(-90)
    fontBg:setScale(Adapter.MinScale)
    fontBg:setPosition(cc.p(self.mLeftBgSize.width * 0.22, self.mLeftBgSize.height * 0.77))
    self.mLeftNode:addChild(fontBg)

    local tempSprite = ui.newLabel({
        text = TR("领衔战将"),
        size = 20 * Adapter.MinScale,
        font = _FONT_DEFAULT,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        needShadow = true,
    })
    tempSprite:setPosition(cc.p(self.mLeftBgSize.width * 0.22, self.mLeftBgSize.height * 0.77))
    self.mLeftNode:addChild(tempSprite)
    -- 领衔战将的名字
    require("Config.HeroModel")
    local tempModel = HeroModel.items[NetworkResData:getPlayerInfo().HeadImageId]
    --战将的名字
    local nameWarrior = tempModel and tempModel.name or ""
    --如果玩家的头像模型ID  specialType == 255
    if tempModel and tempModel.specialType == 255 then
        nameWarrior = NetworkResData:getPlayerInfo().PlayerName
    end
    local tempLabel = ui.newLabel({
        text = TR(nameWarrior),
        font = _FONT_DEFAULT,
        size = 24 * Adapter.MinScale,
        color = GetColorByQuality(tempModel and tempModel.quality or 1, 1,true),
        needShadow = true,                  -- 是否需要阴影
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mLeftBgSize.width * 0.22,
        y = self.mLeftBgSize.height * 0.69,
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
    self.mLeftNode:addChild(tempLabel)

    -- 玩家的等级
    self.mPlayerLvLabel = ui.newLabel({
        text = string.format("%d", player.Lv),
        font = _FONT_DEFAULT,
        size = 26 * Adapter.MinScale,
        color = ColorList.ccWhite,
        needShadow = true,                  -- 是否需要阴影
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mLeftBgSize.width * 0.3,
        y = self.mLeftBgSize.height * 0.95,
    })
    self.mLeftNode:addChild(self.mPlayerLvLabel)

    -- 玩家名字
    tempLabel = ui.newLabel({
        text = player.PlayerName,
        font = _FONT_DEFAULT,
        size = 26 * Adapter.MinScale,
        color = ColorList.ccWhite,
        needShadow = true,                  -- 是否需要阴影
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mLeftBgSize.width * 0.6,
        y = self.mLeftBgSize.height * 0.95,
    })
    self.mLeftNode:addChild(tempLabel)

    -- 显示玩家的总战力
    tempSprite, self.mPlayerFAPLabel = ui.createLabelWithBg({
        bgFilename = "jd_1.png",
        labelStr = string.format(TR("总战力: {FFFFFF}%d"), player.FAP),
        fontSize = 22,
        fontName = _FONT_TITLE,
        color = cc.c3b(0xFB, 0xFE, 0x00),
        alignType = ui.TEXT_ALIGN_LEFT,
        needShadow = true,                  -- 是否需要阴影
    })
    tempSprite:setScale(Adapter.MinScale)
    tempSprite:setPosition(cc.p(self.mLeftBgSize.width * 0.36, self.mLeftBgSize.height * 0.88))
    self.mLeftNode:addChild(tempSprite)

    -- 耐力
    self.mSTALabel = ui.newLabel({
        text = string.format(TR("耐力：%d/%d"), player.STA, player.STAMaxNum),
        font = _FONT_DEFAULT,
        size = 26 * Adapter.MinScale,
        color = ColorList.ccWhite,
        needShadow = true,                  -- 是否需要阴影
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mLeftBgSize.width * 0.65,
        y = self.mLeftBgSize.height * 0.88,
    })
    self.mSTALabel:setAnchorPoint(cc.p(0, 0.5))
    self.mLeftNode:addChild(self.mSTALabel)

    -- 创建玩家当前排名以及可以获得的奖励
    self:refreshPlayerReward()

    -- 创建兑换按钮
    local exchangeBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("兑换"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mLeftBgSize.width * 0.32, self.mLeftBgSize.height * 0.1),
        clickAction = function()
            print("点击兑换按钮")
            local tempLayer
            tempLayer = require("Challenge.ArenaPVP.ArenaExchangeLayer").new({
                historyMaxStep = LastArenaData.mArenaInfo.HistoryMaxStep,
                historyMaxRank = LastArenaData.mArenaInfo.HistoryMaxRank,
                shopInfos = LastArenaData.mArenaInfo.PVPShopInfo,
                onCloseCallback = function()
                    if allowRankShop(LastArenaData.mArenaInfo.PVPShopInfo, LastArenaData.mArenaInfo.HistoryMaxRank, LastArenaData.mArenaInfo.HistoryMaxStep) then
                        self.mexchangeBubble:setVisible(true)
                    else
                        self.mexchangeBubble:setVisible(false)
                    end
                    self.mBgLayer:removeChild(tempLayer)
                end
            })
            tempLayer:setPosition(cc.p(0, 0))
            self.mBgLayer:addChild(tempLayer)
        end,
    })
    exchangeBtn:setScale(Adapter.MinScale)
    self.mLeftNode:addChild(exchangeBtn)

    -- 兑换按钮上的小红点
    local btnSize = ui.getImageSize("c_8.png")
    self.mexchangeBubble = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mexchangeBubble:setVisible(false)
    self.mexchangeBubble:setPosition(cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
    exchangeBtn:getExtendNode2():addChild(self.mexchangeBubble)

    require("Challenge.ArenaPVP.ArenaExchangeLayer")
    if allowRankShop(LastArenaData.mArenaInfo.PVPShopInfo, LastArenaData.mArenaInfo.HistoryMaxRank, LastArenaData.mArenaInfo.HistoryMaxStep) then
        self.mexchangeBubble:setVisible(true)
    else
        self.mexchangeBubble:setVisible(false)
    end

    -- 创建排行按钮
    local rankBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("排行"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mLeftBgSize.width * 0.66, self.mLeftBgSize.height * 0.1),
        clickAction = function()
            print("点击排行按钮")
            local tempLayer
            tempLayer = require("Challenge.ArenaPVP.ArenaRankLayer").new({
                playerStep = LastArenaData.mArenaInfo.HistoryMaxStep,
                playerRank = LastArenaData.mArenaInfo.Rank,
                currentReward = LastArenaData.mArenaInfo.CurrentReward,
                onCloseCallback = function()
                    self.mBgLayer:removeChild(tempLayer)
                end
            })
            tempLayer:setPosition(cc.p(0, 0))
            self.mBgLayer:addChild(tempLayer)
        end,
    })
    rankBtn:setScale(Adapter.MinScale)
    self.mLeftNode:addChild(rankBtn)

    -- 创建布阵按钮
    local embattleBtn = ui.newButton({
        normalImage = "jd_17.png",
        position = cc.p(self.mLeftBgSize.width * 0.85, self.mLeftBgSize.height * 0.75),
        clickAction = function()
            local tempLayer = require("Formation.EmbattleLayer").new({embattleCallBack = function()
                print("布阵界面返回回调函数")
            end})

            tempLayer:setPosition(cc.p(0, 0))
            self.mBgLayer:addChild(tempLayer)
        end,
    })
    embattleBtn:setScale(Adapter.MinScale)
    self.mLeftNode:addChild(embattleBtn)

    -- 阶段预览按钮
    local stepPreviewBtn = ui.newButton({
        normalImage = "jd_16.png",
        position = cc.p(self.mLeftBgSize.width * 0.85, self.mLeftBgSize.height * 0.6),
        clickAction = function()
            ui.showRole(RuleDescription.eArena.desInfor)
        end,
    })
    stepPreviewBtn:setScale(Adapter.MinScale)
    self.mLeftNode:addChild(stepPreviewBtn)
end

--- 创建页面右半部分
function ArenaHomeScene:createLayerRight()
    local player = NetworkResData:getPlayerInfo()
    local scale = Adapter.MinScale
    local headerX = self.mRightPanelLeft + 12 * scale
    local footerY = self.mSafeBottom + 63 * scale
    local refreshX = self.mSafeRight - 70 * scale
    local quickX = refreshX - 148 * scale

    -- 当前决斗场的阶数
    self.mStepLabel = ui.newLabel({
        text = TR("1阶最高获得0{db_1111.png}"),
        font = _FONT_TITLE,                   -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 25 * Adapter.MinScale,           -- 显示字体的大小,默认为24号字
        color = cc.c3b(0xFB, 0xFE, 0x00),              -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                     -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,             -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_CENTER,         -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = headerX,
        y = self.mSafeTop - 40 * scale,
    })
    self.mStepLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgLayer:addChild(self.mStepLabel)

    -- 显示玩家的最高排名
    local tempSprite = cc.Sprite:create("jd_12.png")
    tempSprite:setScale(Adapter.MinScale)
    tempSprite:setPosition(cc.p(self.mSafeRight - 259 * scale, self.mSafeTop - 40 * scale))
    self.mBgLayer:addChild(tempSprite)
    --
    self.mMaxRankLabel = ui.newLabel({
        text = string.format(TR("最高排名：%d"), LastArenaData.mArenaInfo.HistoryMaxRank or 0),
        font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 25,                          -- 显示字体的大小,默认为24号字
        color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                  -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = 10,   -- x坐标， 默认为0
        y = 20,                       -- y坐标，默认为0
    })
    self.mMaxRankLabel:setAnchorPoint(cc.p(0, 0.5))
    tempSprite:addChild(self.mMaxRankLabel)

    -- 显示关于改变最高排名后的奖励描述
    self.mRewardHintLabel = ui.newLabel({
        text = TR("最高排名进入前500名，每次排名上升可获得钻石"),
        font = _FONT_DEFAULT,                   -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 20 * Adapter.MinScale,           -- 显示字体的大小,默认为24号字
        color = ColorList.ccWhite,              -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                     -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,             -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_CENTER,         -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = headerX,
        y = self.mSafeTop - 70 * scale,
    })
    self.mRewardHintLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgLayer:addChild(self.mRewardHintLabel)

    -- 挑战列表的Title
    local tempLabel = ui.newLabel({
        text = string.format("%s                 %s", TR("排名"), TR("信息")),
        font = _FONT_DEFAULT,
        size = 26 * Adapter.MinScale,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mRightBgSize.width * 0.1,
        y = self.mRightBgSize.height - 20 * Adapter.MinScale,
    })
    tempLabel:setAnchorPoint(cc.p(0, 1))
    self.mRightBgSprite:addChild(tempLabel)

    -- 挑战人物上阵个数限制描述
    tempLabel = ui.newLabel({
        text = TR("3阶及以上决斗场需要6人同时上阵"),
        font = _FONT_DEFAULT,                   -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 18 * Adapter.MinScale,           -- 显示字体的大小,默认为24号字
        color = ColorList.ccWhite,              -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                     -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,             -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_CENTER,         -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = headerX,
        y = footerY,
        dimensions = cc.size(math.max(120 * scale, quickX - headerX - 91 * scale), 0),
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgLayer:addChild(tempLabel)

    local oneKeyChallenge = ui.newButton({
        normalImage     = "c_7.png" ,
        text            = TR("吊打5次"),
        fontSize        = 20,
        position        = cc.p(quickX, footerY),
        clickAction     = function()
            require("Config.StaConfig")
            local staItem = StaConfig and StaConfig.items and StaConfig.items[1]
            local needSta = (staItem and staItem.perUseNum or 2) * 5
            local playerInfo = NetworkResData:getPlayerInfo()
            if needSta > (playerInfo and playerInfo.STA or 0) then
                showStaOrVitNotEnough(ResourcetypeSub.eSTA,function ( ... )
                    self:refreshLayer()
                end)
            else
                self:requestOneKeyChallenge() 
            end
        end
    })
    oneKeyChallenge:setScale(Adapter.MinScale)
    self.mBgLayer:addChild(oneKeyChallenge)

    -- 换一批按钮
    local tempBtn = ui.newButton({
        normalImage     = "c_8.png" ,
        text            = TR("换一批"),
        fontSize        = 24,
        position        = cc.p(refreshX, footerY),
        clickAction     = function()
            if not LastArenaData.mArenaInfo or not LastArenaData.mArenaInfo.RefreshDate then
                return
            end

            local currTime = NetworkResData:getCurrentTime()
            -- 刷新时间间隔

            if currTime < LastArenaData.mArenaInfo.RefreshDate then
                ui.showFlashView({parent = self, text = TR("刷新冷却中..."),})
                return
            end

            self:refreshRequest()
        end,
    })
    tempBtn:setScale(Adapter.MinScale)
    self.mBgLayer:addChild(tempBtn)

    -- 换一批解锁倒计时
    self.mUnlockRefreshLabel = ui.newLabel({
        text = "00:00:00",
        font = _FONT_DEFAULT,                   -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 20 * Adapter.MinScale,           -- 显示字体的大小,默认为24号字
        color = ColorList.ccWhite,              -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                     -- 是否需要描边
        x = refreshX,
        y = self.mSafeBottom + 20 * scale,
    })
    self.mBgLayer:addChild(self.mUnlockRefreshLabel)

    -- 挑战列表
    self:createListView()
end

-- 列表的tableview
function ArenaHomeScene:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mRightBgSize.width, self.mRightBgSize.height - 75 * Adapter.MinScale))
    self.mListView:setPosition(cc.p(self.mRightPanelLeft, self.mRightPanelBottom + 22 * Adapter.MinScale))
    if self.mListView.setClippingEnabled then
        self.mListView:setClippingEnabled(true)
    end
    self.mBgLayer:addChild(self.mListView)
    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function ArenaHomeScene:refreshList(isViewRankChange)
    self.mListView:removeAllItems()
    if not LastArenaData.mArenaInfo.RankList then
        return
    end
    local tempList = isViewRankChange and LastArenaData.mActionRankList or LastArenaData.mArenaInfo.RankList
    for index = 1, #tempList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mRightCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index, isViewRankChange)
    end
    self.mListView:forceDoLayout()
end

-- 刷新列表中的一条记录
function ArenaHomeScene:refreshListItem(index, isViewRankChange)
    if index < 1 then
        return
    end
    local player = NetworkResData:getPlayerInfo()
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mRightCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    if index == 1 then
        -- 条目间的分隔线
        local tempSprite = cc.Scale9Sprite:create("c_19.png")
        tempSprite:setContentSize(cc.size(self.mRightCellSize.width * 0.9, 7))
        tempSprite:setPosition(cc.p(self.mRightCellSize.width / 2, self.mRightCellSize.height * 0.97))
        tempSprite:setScale(Adapter.MinScale)
        lvItem:addChild(tempSprite)
    end

    local tempList = isViewRankChange and LastArenaData.mActionRankList or LastArenaData.mArenaInfo.RankList
    -- 当前cell需要显示的数据
    local tempData = tempList and tempList[index] or nil
    if tempData then
        local cardPosY = self.mRightCellSize.height * 0.28
        -- 可获得的钻石奖励
        local rewardDiamond = getUpgradeRankRewardDiamond(LastArenaData.mArenaInfo.HistoryMaxRank, LastArenaData.mArenaInfo.HistoryMaxStep, tempData.Rank)
        if rewardDiamond > 0 then
            local jiang = ui.newLabel({
                text = TR("奖"),
                size = 22 * Adapter.MinScale,
                font = _FONT_PANGWA,
                color = ColorList.ccWhite,
                needOutLine = true
            })
            jiang:setPosition(cc.p(self.mRightCellSize.width * 0.08, cardPosY - 20))
            lvItem:addChild(jiang)

            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename = GetPlayerAttrImage(ResourcetypeSub.eDiamond),
                labelStr = tostring(rewardDiamond),
                fontSize = 20,
                fontName = _FONT_PANGWA,
                alignType = ui.TEXT_ALIGN_LEFT,
                offsetRate = 1,
                needOutLine = true,
            })
            tempSprite:setScale(Adapter.MinScale)
            tempSprite:setPosition(cc.p(self.mRightCellSize.width * 0.14, cardPosY - 20))
            lvItem:addChild(tempSprite)
        end

        local rankPosY = rewardDiamond > 0 and (cardPosY + 35) or (cardPosY + 20)
        -- 排名
        local tempSprite = cc.Sprite:create("jd_6.png")
        tempSprite:setScale(Adapter.MinScale)
        tempSprite:setPosition(cc.p(self.mRightCellSize.width * 0.15, rankPosY))
        lvItem:addChild(tempSprite)
        --
        local tempLabel = ui.newLabel({
            text = tostring(tempData.Rank),
            font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 32 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
            color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mRightCellSize.width * 0.15,   -- x坐标， 默认为0
            y = rankPosY,                       -- y坐标，默认为0
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
        lvItem:addChild(tempLabel)

        if IdIsValid(tempData.PlayerId) then -- 等级
            local tempLabel = ui.newLabel({
                text = string.format("%d", tempData.Lv),
                font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 24 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccWhite,           -- 显示的颜色，默认为 ColorList.ccWhite
                needShadow = true,                  -- 是否需要阴影
                align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = self.mRightCellSize.width * 0.3,           -- x坐标， 默认为0
                y = self.mRightCellSize.height * 0.68,            -- y坐标，默认为0
                --  dimensions = cc.size(150, 100),      -- 显示区域大小，默认不设置大小
            })
            lvItem:addChild(tempLabel)
            -- 角色名
            local tempLabel = ui.newLabel({
                text = tempData.Name,
                font = _FONT_DEFAULT, -- _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 24 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccWhite,           -- 显示的颜色，默认为 ColorList.ccWhite
                needShadow = true,                  -- 是否需要阴影
                align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = self.mRightCellSize.width * 0.5,           -- x坐标， 默认为0
                y = self.mRightCellSize.height * 0.68,            -- y坐标，默认为0
                --  dimensions = cc.size(150, 100),      -- 显示区域大小，默认不设置大小
            })
            lvItem:addChild(tempLabel)
            -- 战力
            tempLabel = ui.newLabel({
                text = string.format(TR("战力：%s%s"), ColorList.blue, NumberToBigUnit(tempData.FAP or 0)),
                font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 24 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccGold,           -- 显示的颜色，默认为 ColorList.ccWhite
                --needShadow = true,                  -- 是否需要阴影
                align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = self.mRightCellSize.width * 0.65,           -- x坐标， 默认为0
                y = self.mRightCellSize.height * 0.68,            -- y坐标，默认为0
                --  dimensions = cc.size(150, 100),      -- 显示区域大小，默认不设置大小
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            lvItem:addChild(tempLabel)

            -- 玩家拥有的学员
            local cardStartPosX = self.mRightCellSize.width * 0.35
            local slotList = tempData.SlotHeroModelIdList  or {}
            for slotIndex = 1, 3 do
                -- 创建主角小卡
                local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
                local slotEntry = slotIndex <= #slotList and slotList[slotIndex]
                local slotMid = type(slotEntry) == "table" and tonumber(slotEntry.HeroModelId)
                if slotMid and HeroModel and HeroModel.items and HeroModel.items[slotMid] then
                    tempCard:setHero({HeroModelId = slotMid},
                        {CardShowAttr.eBorder}, false, nil, tempData.FashionModelId)
                else
                    tempCard:setEmpty()
                end
                tempCard:setScale(0.7 * Adapter.MinScale)
                lvItem:addChild(tempCard)
                --            local tempSize = tempCard:getContentSize()
                tempCard:setPosition(cc.p(cardStartPosX + (slotIndex - 1) * 80 * Adapter.MinScale, cardPosY))
            end
        else -- 空位
            local tempLabel = ui.newLabel({
                text = TR("空位"),
                font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 32 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccWhite,   -- 显示的颜色，默认为 ColorList.ccWhite
                needOutLine = true,                  -- 是否需要阴影
                align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = self.mRightCellSize.width * 0.4,   -- x坐标， 默认为0
                y = cardPosY + 20,                       -- y坐标，默认为0
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            lvItem:addChild(tempLabel)
        end

        if tempData.PlayerId == player.PlayerId then  -- 玩家自己
            self.mSelfIndexInList = index
            print("self.mSelfIndexInList", self.mSelfIndexInList)
            -- 倒计时提示
            local tempLabel = ui.newLabel({
                text = TR("领奖倒计时"),
                size = 26 * Adapter.MinScale,
                color = ColorList.ccWhite,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
                needShadow = true,                  -- 是否需要阴影
            })
            tempLabel:setPosition(cc.p(self.mRightCellSize.width * 0.8, self.mRightCellSize.height * 0.38))
            lvItem:addChild(tempLabel)
            -- 倒计时
            self.mRewardEndTimeLabel = ui.newLabel({
                text = "",
                font = _FONT_HELVETICA,
                size = 22 * Adapter.MinScale,
                color = ColorList.ccWhite,
                needShadow = true,                  -- 是否需要阴影
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
            })
            self.mRewardEndTimeLabel:setPosition(cc.p(self.mRightCellSize.width * 0.8, self.mRightCellSize.height * 0.18))
            lvItem:addChild(self.mRewardEndTimeLabel)

            -- 如果是玩家自己，需要用边框标识
            local tempSprite = cc.Sprite:create("jd_3.png")
            tempSprite:setScaleX(Adapter.MinScale)
            tempSprite:setScaleY(Adapter.MinScale * 0.9)
            tempSprite:setPosition(cc.p(self.mRightCellSize.width / 2, self.mRightCellSize.height * 0.43))
            lvItem:addChild(tempSprite)
        else
            -- 挑战按钮或查看其他玩家阵容按钮
            local tempBtn = ui.newButton({
                normalImage = (tempData.IfAllowRank == 1) and "c_8.png" or "c_8.png" ,
                text = (tempData.IfAllowRank == 1) and TR("挑战") or TR("阵容"),
                fontSize = 25,
                textColor = ColorList.ccBtnText,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                position = cc.p(self.mRightCellSize.width - 80 * Adapter.MinScale, cardPosY),
                clickAction = function()
                    if tempData.IfAllowRank == 1 then
                        -- 判断是否是发奖时间
                        local currTime = NetworkResData:getCurrentTime()
                        if currTime >= LastArenaData.mArenaInfo.RewardTimeStart and currTime <= LastArenaData.mArenaInfo.RewardTimeEnd then
                            local beginTime = os.date("%H:%M", LastArenaData.mArenaInfo.RewardTimeStart)
                            local endTime = os.date("%H:%M", LastArenaData.mArenaInfo.RewardTimeEnd)
                            local tempStr = string.format(TR("每天%s到%s为发奖时间，无法挑战"), beginTime, endTime)
                            ui.showFlashView({parent = self, text = tempStr,})
                            return
                        end

                        -- 3 阶及以上需要6人上阵
                        if LastArenaData.mArenaInfo.HistoryMaxStep > 2 and NetworkResData:getInFormationHeroCount(true) < 6 then
                            ui.showFlashView({parent = self, text = TR("3阶及以上决斗场需要6人同时上阵"),})
                            return
                        end

                        -- 判断耐力是否足够
                        require("Config.StaConfig")
                        if StaConfig.items[1].perUseNum > NetworkResData:getPlayerInfo().STA then
                            showStaOrVitNotEnough(ResourcetypeSub.eSTA)
                            return
                        end
                        if checkBagSpace() == true then
                            self:PVPFightRequest(tempData)
                        end
                    else
                        -- 查看其他玩家的阵容
                        self:otherFormationRequest(tempData.PlayerId, tempData.Lv)
                    end
                end,
            })
            tempBtn:setScale(Adapter.MinScale)
            lvItem:addChild(tempBtn)
        end
    end
    -- 条目间的分隔线
    local tempSprite = cc.Scale9Sprite:create("c_19.png")
    tempSprite:setContentSize(cc.size(self.mRightCellSize.width * 0.9, 7))
    tempSprite:setPosition(cc.p(self.mRightCellSize.width / 2, -10 * Adapter.MinScale))
    tempSprite:setScale(Adapter.MinScale)
    lvItem:addChild(tempSprite)
end

--- 处理上一次进入页面的数据
function ArenaHomeScene:dealLastViewData()
    if needLastData then
        needLastData = false
        if LastArenaData.mCurrPvpFightData.IsWinFight ~= 0 then
            self:refreshList(true)  -- 战斗完成后还需要播放排名变化效果
            self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))

            self:runAction(cc.Sequence:create({
                cc.DelayTime:create(0.2),
                cc.CallFunc:create(function()
                    self:playRankChangeAction()
                end)
            }))
        else
            self:refreshList()
            self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))
        end

        if beforeFightLv and beforeFightLv < NetworkResData:getPlayerInfo().Lv then
            -- 向服务器请求竞技场数据
            self:getPVPInfoRequest()
        end
    end
end

--- 播放战斗
function ArenaHomeScene:playFight()
    if not LastArenaData.mCurrPvpRankItem or not LastArenaData.mCurrPvpFightData then
        return
    end

    local isWinFight = LastArenaData.mCurrPvpFightData.IsWinFight ~= 0
    -- 播放战斗结束后的逻辑处理
    local function dealFightEnd(haveFight)
        needLastData = true
        local blanceLayer
        blanceLayer = require("Grab.FightBalanceLayer").new({
            type = BattleType.eArena,
            enemyName = haveFight and LastArenaData.mCurrPvpRankItem.Name or nil,
            enemyFap = haveFight and LastArenaData.mCurrPvpRankItem.FAP or nil,
            enemyId = LastArenaData.mCurrPvpRankItem.PlayerId,
            fightValue = LastArenaData.mCurrPvpFightData,
            buttonFunc = function()
                if haveFight then
                    local scene = require("Challenge.ArenaPVP.ArenaHomeScene").new()
                    game.replaceScene(scene, "CCtransitionCrossFade", 0.0);
                    if isWinFight then
                        -- 检查是否触发限时任务
                        TimedTask:checkForNotice(scene)
                    end
                else
                    blanceLayer:removeFromParent()
                    self:dealLastViewData()

                    if isWinFight then
                        -- 检查是否触发限时任务
                        TimedTask:checkForNotice(self)
                    end
                end
            end,
        })
        cc.Director:getInstance():getRunningScene():addChild(blanceLayer, 256)

        NetworkResData:showUpdateLayer(function()
        -- 检查是否有新功能开始，如果有显示跳转页面
            GuideMng:checkModuleJump()
        end)
    end

    if IdIsValid(LastArenaData.mCurrPvpRankItem.PlayerId) and LastArenaData.mCurrPvpFightData.FightInfo then
        local preFightRankList = clone(LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.RankList or {})
        local fightData = LastArenaData.mCurrPvpFightData.FightInfo
        if fightData and type(fightData.FightObjs) == "table" then
            for _, obj in pairs(fightData.FightObjs) do
                if type(obj) == "table" then
                    obj.CombatRounds = -1
                end
            end
        end
        local display = getBattleDisplayInfo(BattleType.eArena)
        require("ComBattle.BattleEntry"):startBattle({
            data = fightData,
            --nameLeft = NetworkResData:getPlayerInfo().PlayerName,	--左侧名字（默认为玩家名）
            --nameRight =	LastArenaData.mCurrPvpRankItem.Name, --右侧名字(默认为enemy)
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            mapId = ConfigFunc:getBattleNodeBgList(),
            callback = function(result)
                local hasRealResult = type(result) == "table" and result.result ~= nil
                local realWin = isWinFight
                if hasRealResult then
                    realWin = (result.result == true or result.result == 1)
                end
                if hasRealResult and realWin ~= isWinFight then
                    isWinFight = realWin
                    local winInt = realWin and 1 or 0
                    LastArenaData.mCurrPvpFightData.IsWinFight = winInt
                    LastArenaData.mCurrPvpFightData.IsWin = winInt
                    LastArenaData.mCurrPvpFightData.FightResult = winInt
                    LastArenaData.mCurrPvpFightData.Win = realWin
                    local fightToken = LastArenaData.mCurrPvpFightData and LastArenaData.mCurrPvpFightData.FightToken or ""
                    LoadingWait:begin()
                    HttpRequest("PVP", "PVPFightSync", {LastArenaData.mCurrPvpRankItem.PlayerId, LastArenaData.mCurrPvpRankItem.Rank, winInt, fightToken}, function(syncRet)
                        LoadingWait:ends()
                        if syncRet and syncRet.Status == 0 and type(syncRet.Value) == "table" then
                            if syncRet.Value.FightResult ~= nil then
                                local srvWin = (syncRet.Value.FightResult == 1)
                                LastArenaData.mCurrPvpFightData.IsWinFight = srvWin and 1 or 0
                                LastArenaData.mCurrPvpFightData.IsWin = srvWin and 1 or 0
                                LastArenaData.mCurrPvpFightData.FightResult = srvWin and 1 or 0
                                LastArenaData.mCurrPvpFightData.Win = srvWin
                            end
                            if syncRet.Value.BaseGetGameResourceList then
                                LastArenaData.mCurrPvpFightData.BaseGetGameResourceList = syncRet.Value.BaseGetGameResourceList
                            end
                            if syncRet.Value.Rank then
                                LastArenaData.mArenaInfo.Rank = syncRet.Value.Rank
                            end
                            if syncRet.Value.HistoryMaxRank then
                                LastArenaData.mArenaInfo.HistoryMaxRank = syncRet.Value.HistoryMaxRank
                            end
                            if syncRet.Value.PVPCoin then
                                LastArenaData.mArenaInfo.PVPCoin = syncRet.Value.PVPCoin
                            end
                            if syncRet.Value.CurrentReward then
                                LastArenaData.mArenaInfo.CurrentReward = syncRet.Value.CurrentReward
                            end
                            if type(syncRet.Value.RankList) == "table" then
                                LastArenaData.mCurrPvpFightData.RankList = syncRet.Value.RankList
                                LastArenaData.mArenaInfo.RankList = syncRet.Value.RankList
                                if realWin and self and not tolua.isnull(self) then
                                    self:dealActionRankList(preFightRankList, syncRet.Value.RankList)
                                end
                            end
                        else
                            -- Revert optimistic override if sync failed so UI matches server state
                            local fallbackWin = (not realWin) and 1 or 0
                            LastArenaData.mCurrPvpFightData.IsWinFight = fallbackWin
                            LastArenaData.mCurrPvpFightData.IsWin = fallbackWin
                            LastArenaData.mCurrPvpFightData.FightResult = fallbackWin
                            LastArenaData.mCurrPvpFightData.Win = (fallbackWin == 1)
                        end
                        dealFightEnd(true)
                    end)
                    return
                end
                dealFightEnd(true)
            end})
    else  -- 空位的情况
        dealFightEnd(false)
    end
end

--- 整理排名变化效果的数据列表
function ArenaHomeScene:dealActionRankList(oldRankList, newRankList)
    if type(oldRankList) ~= "table" or type(newRankList) ~= "table" then
        return
    end
    local player = NetworkResData:getPlayerInfo()
    LastArenaData.mNewRankIndex, LastArenaData.mOldRankIndex = 100, 0  -- 玩家决斗前后的排名在列表中的位置
    LastArenaData.mActionRankList = {}
    -- 把最新的排名数据都加到效果排名中
    local newRankItem
    for index = 1, #newRankList do
        local tempItem = newRankList[index]
        if tempItem.PlayerId == player.PlayerId then
            LastArenaData.mNewRankIndex = index
            newRankItem = tempItem
            break
        else
            table.insert(LastArenaData.mActionRankList, clone(tempItem))
        end
    end

    -- 把原来排名信息中排在新排名之后的数据添加到效果排名中
    if newRankItem then
        for index = 1, #oldRankList do
            local tempItem = oldRankList[index]
            if tempItem.PlayerId == player.PlayerId then
                table.insert(LastArenaData.mActionRankList, clone(tempItem))
                LastArenaData.mOldRankIndex = #LastArenaData.mActionRankList
                break
            elseif tempItem.Rank >= newRankItem.Rank then
                table.insert(LastArenaData.mActionRankList, clone(tempItem))
            end
        end
    end
end

-- 显示排名突破奖励
function ArenaHomeScene:showUpgradeReward()
    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "jd_13.png",
        closeBtnImage = "c_15.png",
        color4B = cc.c4b(0, 0, 0, 120),
        isCloseOnTouch = true,
        DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
            -- 修正关闭按钮的位置
            target.mCloseButton:setPosition(cc.p(msgBoxBgSize.width * 0.97, msgBoxBgSize.height * 0.65))
            -- 玩家最高排名提升的名次
            local tempLabel = ui.newLabel({
                text = string.format(TR("最高排名提升：%s+%d  {c_91.png}"), ColorList.green, LastArenaData.mOldMaxRank - LastArenaData.mArenaInfo.HistoryMaxRank),
                font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 22,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
                needOutLine = true,                 -- 是否需要描边
                align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = msgBoxBgSize.width * 0.42,       -- x坐标， 默认为0
                y = msgBoxBgSize.height * 0.43,      -- y坐标，默认为0
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            msgBoxBgSprite:addChild(tempLabel)

            -- 排名突破奖励的钻石数的文字提示
            local rewardCount = getUpgradeRankRewardDiamond(LastArenaData.mOldMaxRank, LastArenaData.mOldMaxStep, LastArenaData.mArenaInfo.HistoryMaxRank)
            tempLabel = ui.newLabel({
                text = TR("突破奖励："),
                font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 22,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
                needOutLine = true,                 -- 是否需要描边
                align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                x = msgBoxBgSize.width * 0.42,      -- x坐标， 默认为0
                y = msgBoxBgSize.height * 0.28,      -- y坐标，默认为0
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            msgBoxBgSprite:addChild(tempLabel)
            -- 排名突破奖励的钻石数
            local tempScale = 1.5
            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename = GetPlayerAttrImage(ResourcetypeSub.eDiamond),
                labelStr = string.format("%+d", rewardCount),
                fontSize = 22 / tempScale,
                fontName = _FONT_PANGWA,
                color = ColorList.ccGreen,
                alignType = ui.TEXT_ALIGN_LEFT,
                offsetRate = 1,
                needOutLine = true,
            })
            tempSprite:setScale(tempScale)
            tempSprite:setPosition(cc.p(msgBoxBgSize.width * 0.64, msgBoxBgSize.height * 0.28))
            msgBoxBgSprite:addChild(tempSprite)

            -- 钻石上的特效
            local starEffect
            starEffect =  ui.newEffect({
                parent = tempSprite,
                effectName = "effect_ui_zuanshisanguang",
                position = cc.p(20, 20),
                loop = false,
                endRelease = false,
                completeListener = function()
                    SkeletonAnimation.action({skeleton = starEffect, action = "animation", })
                end
            })
        end,
    })
    self:addChild(messageBox, 255)
end

-- 播放排名变化效果
function ArenaHomeScene:playRankChangeAction()
    print("LastArenaData.mNewRankIndex, LastArenaData.mOldRankIndex:", LastArenaData.mNewRankIndex, LastArenaData.mOldRankIndex)
    if  not LastArenaData.mNewRankIndex or not LastArenaData.mOldRankIndex or LastArenaData.mNewRankIndex >= LastArenaData.mOldRankIndex then
        self:refreshList()
        self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))
        return
    end

    self:setItemInViewPos(LastArenaData.mOldRankIndex, cc.p(0, 0))
    local oldIndex = LastArenaData.mOldRankIndex
    local listViewSize = self.mListView:getContentSize()
    local viewCount = math.floor(listViewSize.height / self.mRightCellSize.height)
    local selfMoveCount = oldIndex - LastArenaData.mNewRankIndex
    local selfMoveHeight = self.mRightCellSize.height * selfMoveCount
    local selfMoveTime = math.sqrt(selfMoveCount) * 0.35
    local selfFinalPos = cc.p(0, selfMoveHeight)
    if selfMoveCount > viewCount then  -- 如果移动的条目不在显示范围内，还需要移动listView的容器控件位置
        selfFinalPos = cc.p(0, 2 * self.mRightCellSize.height)
        self:runAction(cc.Sequence:create({
            cc.DelayTime:create(0.3),
            cc.CallFunc:create(function()
                self:setItemInViewPos(LastArenaData.mNewRankIndex, cc.p(0, 2 * self.mRightCellSize.height), true, selfMoveTime - 0.3)
            end),
        }))
    end
    for index = LastArenaData.mNewRankIndex, oldIndex do
        local tempItem = self.mListView:getItem(index - 1)
        if tempItem then
            if index < oldIndex then
                tempItem:runAction(cc.MoveBy:create(0.35, cc.p(0, -self.mRightCellSize.height)))
            else
                tempItem:runAction(cc.Sequence:create({
                    cc.MoveBy:create(selfMoveTime, cc.p(0, selfMoveHeight)),
                    cc.CallFunc:create(function()
                        local tempPos = cc.p(tempItem:getPosition())
                        self:refreshList()
                        self:setItemInViewPos(self.mSelfIndexInList, selfFinalPos)

                        local firstStepItems = PvpRankFirstRewardRelation.items[LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.HistoryMaxStep or 1] or PvpRankFirstRewardRelation.items[1]
                        local lastRewardRank = firstStepItems and #firstStepItems or 0
                        if LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.HistoryMaxRank and LastArenaData.mOldMaxRank and LastArenaData.mArenaInfo.HistoryMaxRank <= lastRewardRank and LastArenaData.mArenaInfo.HistoryMaxRank < LastArenaData.mOldMaxRank then
                            self:showUpgradeReward()
                        end
                    end)
                }))
            end
        end
    end
end

-- 把排名列表中某条目显示在当前屏幕
function ArenaHomeScene:setIndexItemView(itemIndex, needAction)
    local listViewSize = self.mListView:getContentSize()
    local cellCount = #self.mListView:getItems()
    local offsetMinY = listViewSize.height - self.mRightCellSize.height * cellCount
    local offsetY = self.mRightCellSize.height * (itemIndex - cellCount)
    if offsetY > 0 then
        offsetY = 0
    elseif offsetY < offsetMinY then
        offsetY = offsetMinY
    end
    if needAction then
        self.mListView:getInnerContainer():runAction(cc.MoveTo:create(0.5, cc.p(0, offsetY)))
    else
        self.mListView:getInnerContainer():setPosition(cc.p(0, offsetY))
    end
end

-- 设置列表条目相对与ListView的位置
function ArenaHomeScene:setItemInViewPos(itemIndex, itemInViewPos, needAction, actionTime)
    if itemIndex < math.floor(self.mListView:getContentSize().height / self.mRightCellSize.height) then
        return
    end

    local cellCount = #self.mListView:getItems()
    local itemPos = cc.p(0, (cellCount - itemIndex) * self.mRightCellSize.height)

    local listInnerPos = cc.p(itemInViewPos.x - itemPos.x, itemInViewPos.y - itemPos.y)
    if needAction then
        self.mListView:getInnerContainer():runAction(cc.MoveTo:create(actionTime or 0.5, listInnerPos))
    else
        self.mListView:getInnerContainer():setPosition(listInnerPos)
    end
end

-- 获取列表条目相对与ListView的位置
function ArenaHomeScene:getItemInViewPos(itemIndex)
    local cellCount = #self.mListView:getItems()
    local itemPos = cc.p(0, (cellCount - itemIndex) * self.mRightCellSize.height)
    local listInnerPos = cc.p(self.mListView:getInnerContainer():getPosition())
    return cc.p(itemPos.x + listInnerPos.x, itemPos.y + listInnerPos.y)
end

--- 查看其他玩家的阵容
function ArenaHomeScene:otherFormationRequest(playerId, playerLv)
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "SlotFormations", {playerId},    -- PlayerId = playerId
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
                local tempLayer = require("Formation.PlayerFormationLayer").new({
                    isMyself = false,        -- 是不是玩家自己
                    formationInfo = retVal.Value, -- 阵容信息
                    battleSkills = retVal.Value.SkillInfos or retVal.SkillInfos or {},     -- 上阵的主角技能
                    combatPet = retVal.Value.CombatPet,
                    playerLv = playerLv,           -- 玩家等级
                })
                self.mBgLayer:addChild(tempLayer)
                tempLayer:setPosition(cc.p(0, 0))
            end
        end)
end

--- 高阶决斗场开启提示
function ArenaHomeScene:showHighStepOpenHint()
    if not LastArenaData.mArenaInfo.highStepOpen then
        return
    end

    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "zdjs_5.png",
        closeBtnImage = "",
        color4B = cc.c4b(0, 0, 0, 120),
        isCloseOnTouch = false,
        DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
            -- 标题
            local tempSprite = cc.Sprite:create("jd_15.png")
            tempSprite:setScale(Adapter.MinScale)
            tempSprite:setPosition(cc.p(display.cx, display.cy + 120 * Adapter.MinScale))
            target:addChild(tempSprite)

            -- 提示内容
            local playerInfo = NetworkResData:getPlayerInfo()
            local tempLabel = ui.newLabel({
                text = string.format(TR("等级达到{06FF00}%d{FFFFFF}级，进入%d阶决斗场\n获得%d阶决斗场的所有排名奖励"),
                    playerInfo.Lv, LastArenaData.mArenaInfo.HistoryMaxStep, LastArenaData.mArenaInfo.HistoryMaxStep - 1),
                size = 24 * Adapter.MinScale,
                color = ColorList.ccWhite,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
                needOutLine = true,
                x = display.cx,
                y = display.cy + 30 * Adapter.MinScale,
                dimensions = Adapter.MinSize(450, 120),
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            target:addChild(tempLabel)

            -- 获得的钻石
            local diamondCount = 0
            for _, item in pairs(LastArenaData.mArenaInfo.BaseGetGameResourceList or {}) do
                --基础属性的显示
                if item.PlayerAttr then
                    for _, item2 in pairs(item.PlayerAttr) do
                        if item2.ResourceTypeSub == ResourcetypeSub.eDiamond then
                            diamondCount = diamondCount + item2.Num
                        end
                    end
                end
            end
            tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename = GetPlayerAttrImage(ResourcetypeSub.eDiamond),
                labelStr = string.format("%+d", diamondCount),
                fontSize = 22,
                fontName = _FONT_PANGWA,
                color = ColorList.ccGreen,
                alignType = ui.TEXT_ALIGN_LEFT,
                offsetRate = 1,
                needOutLine = true,
            })
            tempSprite:setScale(Adapter.MinScale)
            tempSprite:setPosition(cc.p(display.cx - 60 * Adapter.MinScale, display.cy - 50 * Adapter.MinScale))
            target:addChild(tempSprite)
            -- 钻石上的特效
            local starEffect
            starEffect =  ui.newEffect({
                parent = tempSprite,
                effectName = "effect_ui_zuanshisanguang",
                position = cc.p(20, 20),
                loop = false,
                endRelease = false,
                completeListener = function()
                    SkeletonAnimation.action({skeleton = starEffect, action = "animation", })
                end
            })

            -- 关闭按钮
            local closeBtn = ui.newButton({
                normalImage = "c_8.png",
                text = TR("确定"),
                fontSize = 25,
                textColor = ColorList.ccBtnText,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                position = cc.p(display.cx, display.cy - 120 * Adapter.MinScale),
                clickAction = function()
                    self:removeChild(target)
                end,
            })
            closeBtn:setScale(Adapter.MinScale)
            target:addChild(closeBtn)
        end,
    })
    self:addChild(messageBox, 256)
end

--- 获取竞技场信息数据请求
--[[
-- 获取到的数据格式为：
    {
        RefreshDate:下次刷新时间
        PVPCoin:声望
        RewardTimeStart:下次领奖开始时间
        RewardTimeEnd:下次领奖结束时间
        Rank:当前排名
        HistoryMaxStep:历史最高阶数(当前阶数)
        HistoryMaxRank:历史最高排名
        BaseGetGameResourceList:突破奖励.没有奖励则没有此项
        CurrentReward:当前排名预计领奖结果
        [
            {
	            ResourceTypeSub:资源类型
	            ModelId:模型ID
	            Num:数量
            }
        ]
        RankList :挑战列表
        [
            PlayerId:玩家ID
            Lv :等级
            Name  :名称
            FAP  :战斗力
            Rank  :排位
            Guild:社团
            IfAllowRank:是否可以挑战(0:不能挑战1:可以挑战)
            SlotHeroModelIdList :卡槽模型ID类别
            [
                Id:ID顺序
                HeroModelId:学员模型ID
            ]
        ]
        PVPShopInfo:商城出售列表
        [
            {
                ShopId:商品Id
                TypeId:商品资源类型
                ModelId:商品模型ID
                Num:商品数量
                NeedStep:需要等阶
                NeedRank:需要排名
                NeedPVPCoin:售卖声望
                PerMaxNum:每日限购
                TotalMaxNum:总限购
                BuyNum:当天购买次数
                BuyTotalNum:所以购买次数
            }
        ]
    }
 ]]
function ArenaHomeScene:getPVPInfoRequest()
    LoadingWait:begin(self)    --
    HttpRequest("PVP", "GetPVPInfo", {},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
                LastArenaData.mArenaInfo = retVal.Value
            end
            if type(LastArenaData.mArenaInfo) ~= "table" then
                return
            end

            self:refreshLayer()
            self:refreshList()
            self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))

            if self.mexchangeBubble then
                require("Challenge.ArenaPVP.ArenaExchangeLayer")
                if allowRankShop(LastArenaData.mArenaInfo.PVPShopInfo, LastArenaData.mArenaInfo.HistoryMaxRank, LastArenaData.mArenaInfo.HistoryMaxStep) then
                    self.mexchangeBubble:setVisible(true)
                else
                    self.mexchangeBubble:setVisible(false)
                end
            end

            -- 判断有没有高阶决斗场开启
            if retVal and retVal.Value and retVal.Value.BaseGetGameResourceList then
                LastArenaData.mArenaInfo.highStepOpen = true
                self:showHighStepOpenHint()
            else
                LastArenaData.mArenaInfo.highStepOpen = false
            end
        end)
end

--- 刷新挑战列表
--[[
-- 获取到的数据格式为：
    {
        RefreshDate:下次刷新时间
        RankList :挑战列表
        [
            PlayerId:玩家ID
            Lv :等级
            Name  :名称
            FAP  :战斗力
            Step  :阶数
            Rank  :排位
            Guild:社团
            IfAllowRank:是否可以挑战(0:不能挑战1:可以挑战)
            SlotHeroModelIdList :卡槽模型ID类别
            [
                Id:ID顺序
                HeroModelId:学员模型ID
            ]
        ]
    }
 ]]
function ArenaHomeScene:refreshRequest()
    LoadingWait:begin(self)    --
    HttpRequest("PVP", "Refresh", {},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
                -- 下一次挑战列表刷新时间
                if retVal.Value.RefreshDate then
                    LastArenaData.mArenaInfo.RefreshDate = retVal.Value.RefreshDate
                end
                if retVal.Value.Rank then
                    LastArenaData.mArenaInfo.Rank = retVal.Value.Rank
                end
                if retVal.Value.HistoryMaxRank then
                    LastArenaData.mArenaInfo.HistoryMaxRank = retVal.Value.HistoryMaxRank
                end
                if retVal.Value.CurrentReward then
                    LastArenaData.mArenaInfo.CurrentReward = retVal.Value.CurrentReward
                end
                if retVal.Value.PVPCoin then
                    LastArenaData.mArenaInfo.PVPCoin = retVal.Value.PVPCoin
                end
                if retVal.Value.RankList then
                    LastArenaData.mArenaInfo.RankList = retVal.Value.RankList
                end

                self:refreshLayer()
                self:refreshList()
                self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))
            end
        end)
end

--- 获取挑战信息数据请求
--[[
-- 获取到的数据格式为
    {
        Rank:当前排名
        PVPCoin:声望
        RankList :挑战列表(不是最新数据或者排位有变化的时候才有刷新列表)
        [
            PlayerId:玩家ID
            Lv :等级
            Name  :名称
            FAP  :战斗力
            Rank  :排位
            Guild:社团
            IfAllowRank:是否可以挑战(0:不能挑战1:可以挑战)
            SlotHeroModelIdList :卡槽模型ID类别
            [
                Id:ID顺序
                HeroModelId:学员模型ID
            ]
        ]
        BaseGetGameResourceList:基础获得资源
        ChoiceGetGameResource:翻牌获得资源
        IsWinFight:是否胜利
        FightInfo:战斗信息
        {
            ClientHeros:阵容信息
            RandNum:战斗随机数
        }
        CurrentReward:当前排名预计领奖结果
        [
            {
    	          ResourceTypeSub:资源类型
    	          ModelId:模型ID
    	          Num:数量
            }
        ]
    }
 ]]
function ArenaHomeScene:PVPFightRequest(rankItem)
    LastArenaData.mCurrPvpRankItem = clone(rankItem)
    LoadingWait:begin(self)
    beforeFightLv = NetworkResData:getPlayerInfo().Lv
    HttpRequest("PVP", "PVPFight", {rankItem.PlayerId, rankItem.Rank}, -- {TargetId = rankItem.PlayerId, TargetRank = rankItem.Rank}
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
                LastArenaData.mNewRankIndex, LastArenaData.mOldRankIndex = nil, nil
                LastArenaData.mOldMaxRank = LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.HistoryMaxRank
                LastArenaData.mOldMaxStep = LastArenaData.mArenaInfo and LastArenaData.mArenaInfo.HistoryMaxStep
                LastArenaData.mArenaInfo = LastArenaData.mArenaInfo or {}
                LastArenaData.mArenaInfo.HistoryMaxRank = retVal.Value.HistoryMaxRank or LastArenaData.mArenaInfo.HistoryMaxRank
                if retVal.Value.RankList then
                    self:dealActionRankList(LastArenaData.mArenaInfo.RankList, retVal.Value.RankList)
                    LastArenaData.mArenaInfo.RankList = retVal.Value.RankList
                    self:refreshList(true)  -- 战斗完成后还需要播放排名变化效果
                    self:setItemInViewPos(self.mSelfIndexInList, cc.p(0, 0))
                end

                LastArenaData.mArenaInfo.Rank = retVal.Value.Rank or LastArenaData.mArenaInfo.Rank
                LastArenaData.mArenaInfo.PVPCoin = retVal.Value.PVPCoin or LastArenaData.mArenaInfo.PVPCoin
                LastArenaData.mArenaInfo.CurrentReward = retVal.Value.CurrentReward or LastArenaData.mArenaInfo.CurrentReward

                self:refreshLayer()
                LastArenaData.mCurrPvpFightData = retVal.Value
                if not IdIsValid(LastArenaData.mCurrPvpRankItem.PlayerId) then
                    LastArenaData.mCurrPvpFightData.IsWinFight = 1
                end
                self:playFight()
            end
        end)
end

--一键挑战
function ArenaHomeScene:requestOneKeyChallenge( ... )
    LoadingWait:begin(self)
    HttpRequest("PVP", "PVPFightForOneKey", {},function ( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            LastArenaData.mArenaInfo = LastArenaData.mArenaInfo or {}
            if retVal.Value.PVPCoin then
                LastArenaData.mArenaInfo.PVPCoin = retVal.Value.PVPCoin
            end
            if retVal.Value.Rank then
                LastArenaData.mArenaInfo.Rank = retVal.Value.Rank
            end
            if retVal.Value.CurrentReward then
                LastArenaData.mArenaInfo.CurrentReward = retVal.Value.CurrentReward
            end
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("奖励"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList,TR("恭喜你获得以下奖励!"))

            self:refreshLayer()
        end
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function ArenaHomeScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self.mBgLayer:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 206 then-- 进入决斗页面 无箭头提示
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function ArenaHomeScene:getGuideCrystalRect(eventId)
    if eventId == 206 then-- 进入决斗页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function ArenaHomeScene:getClickRect(eventId)
    if eventId == 206 then-- 进入决斗页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function ArenaHomeScene:nextStep(eventId, guideId)
    if eventId == 206 then-- 进入决斗页面 无箭头提示
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return ArenaHomeScene