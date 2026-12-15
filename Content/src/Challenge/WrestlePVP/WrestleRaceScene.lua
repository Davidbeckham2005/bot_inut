--[[
--
    文件名：WrestleRaceScene.lua
    描述：格斗大会主页
    创建人：xiaoxiang
    创建时间：2014.07.09
-- ]]

local Ctrl = require("Common.Ctrl")

--当否活动时间进入活动界面
local isApply --是否报名
local IsInTruce --是否休战
local SignupInfo --保存斗舞大会的赛季信息
local serverTime --保存服务器的时间
local buyRankCount = 0 --玩家购买的挑战次数
local WinCount = 0--保存玩家的比武胜利次数

local isFullPower = false --是否是全力一击

--保存界面的状态
local alive = false

local mCurrPvpFightData
local mTargetHero
local mOnCloseCallback

local CardNode = require("Common.CardNode")
local scheduler = cc.Director:getInstance():getScheduler()

local WrestleRaceScene = class("WrestleRaceScene", function()
    return ui.newScene("WrestleRaceScene")
end)

local GroupEnum = {
    eWind = 1,
    eForest = 2,
    eFire = 3,
    eMount = 4,
    eGuild = 5,
}

local RankGroup = {
    [1] = {type = GroupEnum.eWind,    text = TR("风") },
    [2] = {type = GroupEnum.eForest,  text = TR("林") },
    [3] = {type = GroupEnum.eFire,    text = TR("火") },
    [4] = {type = GroupEnum.eMount,   text = TR("山") },
    [5] = {type = GroupEnum.eGuild,   text = TR("公会 ") },
}

function WrestleRaceScene:popup(onCloseCallback)
    mOnCloseCallback = onCloseCallback

    --判定是否是格斗大会第一赛季未开启
    self:requestSignupInfo(function()
        --如果是第一赛季且未开始比赛
        if SignupInfo.IsFirst == 1 and serverTime < SignupInfo.BeginDate then
            ui.showFlashView({text = TR("斗武大会开始时间") .. os.date("%Y/%m/%d/%H:%M", SignupInfo.BeginDate),})
            --game.replaceScene(self.new(onCloseCallback), "CCtransitionCrossFade", 0.1);
            return
        else
            --判断是否报名
            if SignupInfo.IsJoin == 0 and serverTime > SignupInfo.BeginDate then
                self:applyGroup(function(id)
                    local l = cc.LayerColor:create(cc.c4b(0,0,0,150))
                        l:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
                        l:setTouchEnabled(true)
                        l:registerScriptTouchHandler(function( ... )
                            -- body
                            return true
                        end)
                        cc.Director:getInstance():getRunningScene():addChild(l)

                        local aniVec = {"feng","ling","huo","shan"}
                        local flashStr = {
                            TR("你被分到了‘风’组"),
                            TR("你被分到了‘林’组"),
                            TR("你被分到了‘火’组"),
                            TR("你被分到了‘山’组"),
                        }

                        local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
                        local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT

                        local effect = ui.newEffect({
                                parent = l,
                                effectName = "effect_ui_chouqian",
                                position = cc.p(display.cx,display.cy * 0.45),
                                scale = scaleX < scaleY and scaleX or scaleY,
                                loop = false,
                                animation = aniVec[id],
                                endRelease = false,
                                speed = 0.7,
                                endListener = function( ... )
                                    local a1 = cc.DelayTime:create(1)
                                    --需要flash提示下
                                    local a2 = cc.CallFunc:create(function()
                                        ui.showFlashView({text = flashStr[id]})
                                    end)
                                    local a3 = cc.DelayTime:create(2)
                                    local a4 = cc.CallFunc:create(function()
                                        game.replaceScene(self.new(onCloseCallback))
                                    end)
                                    l:runAction(cc.Sequence:create(a1,a2,a3,a4))
                                end
                            })
                end)
            else
                game.replaceScene(self.new(onCloseCallback));
            end
        end
    end)
end

--播放字符的渐进的动画
function WrestleRaceScene:playNumberAni(label,from,to,duration,onEnd,needScale)
    local speed = (to - from) / duration

    label:setScale(1)
    label:stopAllActions()
    label:scheduleUpdateWithPriorityLua(function( dt )
        duration = duration - dt
        if math.abs(dt * speed) >= math.abs(to - from)
            or duration <= 0
            then
            label:setString(to)
            label:unscheduleUpdate()
            --设置个显示动画
            local a1 = cc.ScaleTo:create(0.1,1.4)
            a1 = cc.EaseOut:create(a1,0.2)
            local a2 = cc.ScaleTo:create(0.1,1)
            a2 = cc.EaseOut:create(a2,0.2)
            local a3 = cc.CallFunc:create(function( ... )
                local result = onEnd and onEnd()
            end)
            local a4 = cc.DelayTime:create(0.8)

            label:runAction(needScale and cc.Sequence:create(a1,a4,a2,a3) or cc.Sequence:create(a2,a3))

            return
        end
        from = from + dt * speed
        label:setString(math.ceil(from))
    end,0)
end


function WrestleRaceScene:ctor(onCloseCallback)
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeBottom = Adapter.SafeBottom or 0
    local safeTop = Adapter.SafeTop or display.height
    local minScale = math.min(
        (safeRight - safeLeft) / CONFIG_SCREEN_WIDTH,
        (safeTop - safeBottom) / CONFIG_SCREEN_HEIGHT
    )
    local originX = (safeLeft + safeRight - CONFIG_SCREEN_WIDTH * minScale) / 2
    local originY = (safeBottom + safeTop - CONFIG_SCREEN_HEIGHT * minScale) / 2

    --- 玩家分组列表
    self.mAllGroupsList = {}
    self.mCurrentGroupList = {}
    -- 待挑战玩家节点
    self.mChallengerNodeList = {}

    --新建个Layer容器，存放所有元素
    local bkgLayer = require("Common.CommonBgLayer").new({
        bgSprite      = "dwdh_15.jpg",
        closeBtnImage = "c_15.png",
        useBgAsParent = false,
        closeBtnPos   = cc.p(originX + 1080 * minScale, originY + 580 * minScale),
        returnAction  = function()
            if not onCloseCallback then
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            else
                onCloseCallback()
            end
        end 
    })
    self:addChild(bkgLayer)

    local winLayer = cc.Node:create()
    winLayer:setContentSize(cc.size(CONFIG_SCREEN_WIDTH, CONFIG_SCREEN_HEIGHT))
    winLayer:setScale(minScale)
    winLayer:setPosition(originX, originY)
    self:addChild(winLayer)

    self.mParentLayer = winLayer

    local lableBkg = cc.Node:create()
    lableBkg:setPosition(440, 595)
    winLayer:addChild(lableBkg)

    --背景上的装饰图
    local brushwork1,brushwork2 = cc.Sprite:create("dwdh_8.png"),cc.Sprite:create("dwdh_8.png")
    brushwork1:setPosition(100, -35)
    brushwork2:setPosition(100, 5)
    lableBkg:addChild(brushwork1)
    lableBkg:addChild(brushwork2)

    self.mLabelPlayerSAT = ui.newLabel({
        text        = TR("耐力:") .. "{00FF00}".."10/10",
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    self.mLabelPlayerSAT:setPosition(cc.p(0, -30))
    self.mLabelPlayerSAT:setAnchorPoint(cc.p(0, 0.5))
    lableBkg:addChild(self.mLabelPlayerSAT)

    --帮助按钮显示斗舞大会的规则
    self.mHelpButton = ui.newButton({
        normalImage = "zh_4.png",
        position    = cc.p(1080, 100),
        clickAction = function()
            require("Data.Rule")
            ui.showRole(RuleDescription.eWrestleRace.desInfor)
        end
    })
    self.mHelpButton:setLocalZOrder(100)
    self.mParentLayer:addChild(self.mHelpButton)

    --布阵按钮
    self.mButtonEmbattle = ui.newButton({
        normalImage = "jd_17.png",
        position    = cc.p(1080, 300),
        clickAction = function()
            local tempLayer = require("Formation.EmbattleLayer").new({embattleCallBack = function()
                print("布阵界面返回回调函数")
            end})
            self:addChild(tempLayer)
        end
    })
    self.mButtonEmbattle:setLocalZOrder(100)
    self.mParentLayer:addChild(self.mButtonEmbattle)

    --- 兑换按钮
    self.mButtonExchange = ui.newButton({
        normalImage = "dwdh_13.png",
        position    = cc.p(1080, 500),
        clickAction = function()
            self:addChild(require("Challenge.WrestlePVP.WrestleExchangeLayer").new(self.mGDDHCoin,self.mHistortRank,function( visible )
                --更新主界面小红点
                self.exchangeBubble:setVisible(visible)
            end))
        end
    })
    self.mButtonExchange:setLocalZOrder(100)
    self.mParentLayer:addChild(self.mButtonExchange)

    --兑换按钮需要小红点
    local bubble1 = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    bubble1:setPosition(self.mButtonExchange:getContentSize().width - 20,self.mButtonExchange:getContentSize().height - 20)
    self.mButtonExchange:addChild(bubble1)
    self.exchangeBubble = bubble1
    bubble1:setVisible(false)

    --- 复仇按钮
    self.mButtonRevenge = ui.newButton({
        normalImage = "dwdh_12.png",
        position = cc.p(1080, 400),
        scaleX = 1,
        scaleY = 1,
        clickAction = function()
            self:addChild(require("Challenge.WrestlePVP.WrestleRevengeLayer").new(IsInTruce,self))
        end
    })
    self.mButtonRevenge:setLocalZOrder(100)
    self.mParentLayer:addChild(self.mButtonRevenge)

    --复仇按钮需要小红点
    local bubble = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    bubble:setPosition(self.mButtonRevenge:getContentSize().width - 20,self.mButtonRevenge:getContentSize().height - 20)
    self.mButtonRevenge:addChild(bubble)
    self.revengeBubble = bubble
    bubble:setVisible(false)

    --- 奖励按钮
    self.mButtonReward = ui.newButton({
        normalImage = "dwdh_11.png",
        position    = cc.p(1080, 200),
        clickAction = function()
            self:addChild(require("Challenge.WrestlePVP.WrestleRewardLayer").new(WinCount))
        end
    })
    self.mButtonReward:setLocalZOrder(100)
    self.mParentLayer:addChild(self.mButtonReward)

    ---刷新按钮
    self.mButtonRefersh = ui.newButton({
        normalImage     = "c_76.png",
        text            = TR("立即刷新"),
        fontSize        = 22,
        textColor       = cc.c3b(0xf8, 0xca, 0x4c),
        position        = cc.p(790, 43),
        textColor       = ColorList.ccBtnText,
        outlineColor    = ColorList.ccOutline,
        outlineSize     = 2,
        clickAction     = function()
            if self.mRefershChallengerCD > 0 then
                ui.showFlashView({parent = self,text = TR("刷新冷却中!")})
                return
            end
            self:requestRefershChallenger()
        end
    })
    self.mParentLayer:addChild(self.mButtonRefersh)

    local fullPowerLabel = ui.newLabel({
        text        = TR("开启全力一击"),
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccGreen,
    })
    fullPowerLabel:setAnchorPoint(cc.p(1, 0.5))
    fullPowerLabel:setPosition(630, 43)
    local fullPowerW = fullPowerLabel:getContentSize().width
    if fullPowerW > 205 then
        fullPowerLabel:setScale(205 / fullPowerW)
    end
    self.mParentLayer:addChild(fullPowerLabel)

    --  是否是全力一击
    self.mFullPowerCheckBox = ui.newCheckBox{
        normalImage     = "c_48.png",
        selectedImage   = "c_47.png",
        crossNormal     = "c_47.png",
        tapHandler      = function ( ... )
            isFullPower = not isFullPower
            self:updateChallengerEffect()
        end
    }
    self.mFullPowerCheckBox:setSelected(isFullPower)
    self.mFullPowerCheckBox:setPosition(660, 43)
    self.mFullPowerCheckBox:setScale(0.6)
    self.mParentLayer:addChild(self.mFullPowerCheckBox)

    --一键挑战
    local oneKeyChallengeBtn = ui.newButton({
        normalImage     = "c_76.png",
        text            = TR("一键挑战"),
        position        = cc.p(990, 43),
        clickAction     = function()
            if self:getChallengeChance() < 1 then
                self:createBuyChallengeCount()
                return
            end

            local playerInfo = NetworkResData:getPlayerInfo()
            if StaConfig.items[1].perUseNum > playerInfo.STA then
                showStaOrVitNotEnough(ResourcetypeSub.eSTA,function ( ... )
                    self.mLabelPlayerSAT:setString(string.format(TR("耐力:") .. "{00FF00}"..NetworkResData:getPlayerInfo().STA))
                end)
            else
                self:requestOneKeyChallenge() 
            end
        end
    })
    self.mParentLayer:addChild(oneKeyChallengeBtn)

    ---
    self.mLabelRefershCD = ui.newLabel({
        text        = string.format(TR("%s{FFFFFF}后刷新"), "00:00:00"),
        font        = _FONT_PANGWA,
        color       = ColorList.ccGreen,
        needOutLine = true,
        size        = 24,
    })
    self.mLabelRefershCD:setPosition(790, 92)
    self.mParentLayer:addChild(self.mLabelRefershCD)

    self.mLabelWrestleCount  = ui.newLabel({
        text        = TR("比武次数:") .. "{00FF00}".."0/0",
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    self.mLabelWrestleCount:setPosition(cc.p(0, 10))
    self.mLabelWrestleCount:setAnchorPoint(cc.p(0,0.5))
    lableBkg:addChild(self.mLabelWrestleCount)

    --创建购买体力按钮
    local buyButton = ui.newButton({
        normalImage = "dwdh_20.png",
        position    = cc.p(205,10),
        clickAction = function()
            self:createBuyChallengeCount()
        end
    })
    lableBkg:addChild(buyButton)

    ---创建玩家分组信息的UI
    self:createPlayerGroupUI()
    ---创建主场景玩家信息
    self:createMainSceneInfo()

    alive = true
    self:registerScriptHandler(function(event)
        if event == "cleanup" then
            alive = false
        end
        if "enter" == event then
            release_print("scene ", self.__cname, " enter")
            if self.onEnter then
                self:onEnter()
            end
        elseif "enterTransitionFinish" == event then
            release_print("scene ", self.__cname, " enterTransitionFinish")
            if self.onEnterTransitionFinish then
                self:onEnterTransitionFinish()
            end
        elseif "exit" == event then
            release_print("scene ", self.__cname, " exit")
            if self.onExit then
                self:onExit()
            end
        elseif "exitTransitionStart" == event and (self.onExitTransitionStart) then
            release_print("scene ", self.__cname, " exitTransitionStart")
            self:onExitTransitionStart()
        end
    end)

    --获取斗武大会的信息
    self:requestWrestleRaceInfo()
end

function WrestleRaceScene:createBuyChallengeCount( ... )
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
                        self:BuyRankCount(count)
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
                desc            = TR("请选择购买的斗武次数"),
                maxCount        = 99,
                getPriceFunc    = function ( diffVal )
                    count = diffVal
                    totalPrice = 0
                    if buyRankCount > 29 then
                        totalPrice = count * GddhBuynumRelation.items[30].price
                    else
                        local start = buyRankCount
                        for i = 1,count do
                            start = start + 1
                            if start > 29 then
                                totalPrice = totalPrice + GddhBuynumRelation.items[30].price
                            else
                                totalPrice = totalPrice + GddhBuynumRelation.items[start].price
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
    layer:setLocalZOrder(10)
    self:addChild(layer)
end

--玩家可以挑战的次数等于赠送的挑战次数加上购买的次数减去挑战的次数
function WrestleRaceScene:getChallengeChance()
    return self.mRankCount
end

function WrestleRaceScene:onEnter()
    self:createTimer()
    self:updateTimerLable()
end

function WrestleRaceScene:onExit()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

function WrestleRaceScene:onEnterTransitionFinish()
    if not self.mTimerStart then
        -- TODO::
        --获取斗武大会的信息
        --self:requestWrestleRaceInfo()
        self.mTimerStart = true
    end
end

function WrestleRaceScene:createPlayerGroupUI()
    --- 当前分组
    self.mCurrentGroup = 0
    self.mRefershChallengerCD = 0
    --- 分组按钮管理列表
    self.mGroupButtonList = {}

    self.mGroupBackground = cc.Node:create()
    self.mGroupBackground:setPosition(20, 0)
    self.mParentLayer:addChild(self.mGroupBackground)

    --- 分组按钮创建
    for i = 1, table.maxn(RankGroup) do
        local btnData = RankGroup[i]
        local button = ui.newButton({
            normalImage      = "c_150.png",
            highlightedImage = "c_150.png",
            text             = btnData.text,
            fontSize         = 26,
            scale            = 0.8,
            textColor        = cc.c3b(0xf8, 0xca, 0x4c),
            position         = cc.p(35 + (i - 1) * 85, 32),
            textColor        = ColorList.ccBtnText,
            outlineColor     = ColorList.ccOutline,
            outlineSize      = 2,
            clickAction      = function()
                self:swichGrouping(btnData.type)
            end
        })
        button.group = btnData.type
        table.insert(self.mGroupButtonList, button)
        self.mGroupBackground:addChild(button)

        local beloneGroupBkg = CCSprite:create("dwdh_22.png")
        beloneGroupBkg:setPosition(cc.p(10, 50))
        beloneGroupBkg:setRotation3D(cc.vec3(0, 180, 0))
        beloneGroupBkg:setVisible(false)
        button:addChild(beloneGroupBkg)
    end
end

function WrestleRaceScene:createMainSceneInfo()
    --倒计时的背景图
    local timeBg = cc.Sprite:create("dwdh_19.png")
    timeBg:setPosition(880, 505)
    self.mParentLayer:addChild(timeBg)

    local itemBkg1 = cc.Node:create()
    itemBkg1:setPosition(735, 601)
    self.mParentLayer:addChild(itemBkg1)

    ---  每日奖励领取倒计时信息
    self.mLabelDayRewardTime = ui.newLabel({
        text        = string.format(TR("每日奖励:%s"), "00:00:00"),
        size        = 22,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mLabelDayRewardTime:setVisible(false)
    self.mLabelDayRewardTime:setAnchorPoint(cc.p(0,0.5))
    itemBkg1:addChild(self.mLabelDayRewardTime)
    self.mLabelDayRewardTime:setPosition(0,-30)

    local itemBkg2 = cc.Node:create()
    itemBkg2:setPosition(145, -96)
    itemBkg1:addChild(itemBkg2)

    --- 三日大奖
    self.mLabel3DayRewardTime = ui.newLabel({
        text        = string.format(TR("大奖:%s"), "{00FF00}00:00:00"),
        size        = 22,
        font        = _FONT_PANGWA,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mLabel3DayRewardTime:setAnchorPoint(cc.p(0.5,0.5))
    itemBkg2:addChild(self.mLabel3DayRewardTime)

    --斗舞大会挑战次数恢复时间
    self.mLabelRecoveTime = ui.newLabel({
        text        = string.format(TR("恢复时间:%s"), "{00FF00}00:00:00"),
        size        = 22,
        font        = _FONT_PANGWA,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mLabelRecoveTime:setAnchorPoint(cc.p(0,0.5))
    self.mLabelRecoveTime:setPosition(0, 10)
    itemBkg1:addChild(self.mLabelRecoveTime)
end

-- 创建宝箱领取
function WrestleRaceScene:createTreasureChests( ... )
    local rewardsItems = {}
    for k,v in pairs(GddhAttackRewardRelation.items) do
        table.insert(rewardsItems,v)
    end

    table.sort(rewardsItems, function(a, b)
        return a.needAttNums < b.needAttNums
    end)

    -- 以次数为索引
    local rewardModelIndexByScore = GddhAttackRewardRelation.items

    local function getBoxImageByStatus(score, status)
        status = status or 0

        local idx = table.foreach(rewardsItems,function ( k,v )
            if v.needAttNums == score then
                return k
            end
        end)
        
        local img = {
            [1] = "dj_20001.png",
            [2] = "c_105.png",
            [3] = "c_106.png",
        }

        local imgOpen = {
            [1] = "c_102.png",
            [2] = "c_103.png",
            [3] = "c_104.png",
        }

        if status == 2 then -- 已领取
            return imgOpen[idx]
        else
            return img[idx]
        end

        return "dj_20005.png"
    end

    -- 绿色底图 (避免重复创建泄漏)
    if not tolua.isnull(self.mRewardBoxBaseNode) then
        self.mRewardBoxBaseNode:removeFromParent()
        self.mRewardBoxBaseNode = nil
    end
    local baseNode = ui.newSprite("xy_11.png")
    baseNode:setPosition(860, 565)
    baseNode:setScale(0.6)
    self.mParentLayer:addChild(baseNode)
    self.mRewardBoxBaseNode = baseNode

    -- 宝箱点击响应
    local boxClickAction = function(btn)
        local score = btn:getTag()
        local function showRewardsInfo( rewards,remindStr )
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("奖励"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(rewards,remindStr)
        end

        if WinCount < score then
            showRewardsInfo(rewardModelIndexByScore[score].reward,TR("你需要完成更多的挑战才能领取奖励!"))
            return
        end

        local canRecive = false
        for _, v in pairs(self.mReceiveRewardRecord or {}) do
            if v == score then
                canRecive = true
                break
            end
        end

        if not canRecive then
            showRewardsInfo(rewardModelIndexByScore[score].reward,TR("你今天已经领取了奖励了!"))
        else
            LoadingWait:begin(self)
            HttpRequest("Gddh","ReceiveReward",{tostring(score)},function(response)
                LoadingWait:ends()
                if response.Status == 0 then
                    baseNode.setBoxStatus(score,2)
                    showRewardsInfo(response.Value.BaseGetGameResourceList,TR("恭喜你获得了以下奖励"))
                    
                    for k,v in pairs(self.mReceiveRewardRecord) do
                        if v == score then
                            table.remove(self.mReceiveRewardRecord,k)
                            break
                        end
                    end
                end
            end)
        end
    end

    local barWidth = Ctrl.getImageSize("xy_11.png").width
    local boxCnt = #rewardsItems                            -- 宝箱数量
    local boxBtns, boxStatus = {}, {}                       -- 保存宝箱按钮和宝箱状态

    if boxCnt > 0 then
        local xPos = boxCnt == 1 and barWidth / 2 or 0
        local xOffset = boxCnt > 1 and barWidth / (boxCnt - 1) or 0
        for _, v in ipairs(rewardsItems) do
            -- 创建宝箱
            local boxBtn = ui.newButton{
                normalImage = getBoxImageByStatus(v.needAttNums, 0),
                position    = cc.p(xPos, 15),
                clickAction = boxClickAction,
            }
            boxBtn:setTag(v.needAttNums)
            baseNode:addChild(boxBtn, 1)

            boxBtns[v.needAttNums] = boxBtn  -- 以积分为键值保存宝箱按钮
            boxBtn.status = 0

            -- 积分描述
            local label = ui.newLabel{
                text    = string.format(TR("%d/%d次"), WinCount,v.needAttNums),
                font    = _FONT_PANGWA,
                size    = 26,
                color   = ColorList.ccGold,
                x       = xPos,
                y       = -8,
                needOutLine = true,
            }
            baseNode:addChild(label, 1)
            boxBtn.label = label

            xPos = xPos + xOffset
        end
    end

    -- 设置宝箱状态(0:不可领取  1:可领取   2:已领取)
    function baseNode.setBoxStatus(score, status)
        local btn = boxBtns[score]
        if tolua.isnull(btn) then
            return
        end

        btn.label:setString(string.format(TR("%d/%d次"), WinCount,rewardModelIndexByScore[score].needAttNums))
        btn.status = status

        -- 加载宝箱状态对应图片(关闭/打开)
        btn:loadTextureNormal(getBoxImageByStatus(score, status))
        btn:loadTexturePressed(getBoxImageByStatus(score, status))

        btn:stopAllActions()

        if status == 1 then -- 可领取
            if tolua.isnull(btn.flash) then -- 可领取发光
                btn.flash = ui.newEffect({
                    parent     = baseNode,
                    effectName = "effect_ui_meirihuodong",
                    position   = cc.p(btn:getPositionX() - 1, 15),
                    loop       = true,
                })
                btn.flash:setAnchorPoint(cc.p(0.5, 0.5))
            end

            -- 宝箱晃动actions
            local digress = 5
            local rotateLeft = cc.RotateTo:create(0.1, -digress)
            local rotateRight= cc.RotateTo:create(0.1, digress)

            local act = cc.Sequence:create(
                rotateLeft,
                rotateRight,
                rotateLeft,
                rotateRight,
                rotateLeft,
                cc.RotateTo:create(0.05, 0),
                cc.DelayTime:create(1.2))

            btn:runAction(cc.RepeatForever:create(act))
        else
            if not tolua.isnull(btn.flash) then
                btn.flash:removeFromParent()
                btn.flash = nil
            end
        end
    end

    -- 获得宝箱状态
    function baseNode.getBoxStatus(_, score)
        return boxBtns[score] and boxBtns[score].status
    end

    for k,v in pairs(rewardModelIndexByScore) do
        if WinCount < k then
            baseNode.setBoxStatus(k,0)
        else
            local canReceive = false
            for _, o in pairs(self.mReceiveRewardRecord or {}) do
                if o == k then
                    canReceive = true
                    break
                end
            end

            if canReceive then
                baseNode.setBoxStatus(k,1)
            else
                baseNode.setBoxStatus(k,2)
            end
        end
    end
end

--- 添加固定显示玩家的信息
function WrestleRaceScene:addPlayerInfo()
    local uiVec = {}

    --- 分隔线，上部分是其他玩家的滑动显示列表，下部分固定显示当前玩家信息
    local separateBkg = CCSprite:create("c_19.png")
    separateBkg:setPosition(cc.p(170, 75))
    separateBkg:setScale(0.6)
    self.mGroupBackground:addChild(separateBkg)
    table.insert(uiVec,separateBkg)

    --- 分隔线
    local separateBkg2 = ui.newScale9Sprite("c_34.png")
    separateBkg2:setContentSize(cc.size(390, 130))
    separateBkg2:setPosition(cc.p(191, 135))
    self.mGroupBackground:addChild(separateBkg2)
    table.insert(uiVec,separateBkg2)

    if not self.mPlayerWrestleInfo then
        print("self.mPlayerWrestleInfo not EXIST!!!!")
        return
    end

    local playerInfo = NetworkResData:getPlayerInfo()
    --- 玩家头像展示
    local playerCard = require("Common.CardNode").new({
        isBigCard       = false,
        isTouchEnabled  = false,
        onClickCallback = function(cardNode, data)
        end
    })
    playerCard:setPosition(cc.p(105, 130))
    playerCard:setHero({HeroModelId = playerInfo.HeadImageId or 0},
        {CardShowAttr.eBorder,CardShowAttr.eRank}, false, nil, playerInfo.FashionModelId,playerInfo.PVPInterLv)
    self.mGroupBackground:addChild(playerCard)
    table.insert(uiVec,playerCard)

    ---玩家等级和昵称
    local lblPlayerName = ui.newLabel({
        text        = string.format(TR("等级.").."%d    %s", self.mPlayerWrestleInfo.Lv, self.mPlayerWrestleInfo.Name),
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    --设置锚点
    lblPlayerName:setPosition(cc.p(165, 165))
    lblPlayerName:setAnchorPoint(cc.p(0,0.5))
    self.mGroupBackground:addChild(lblPlayerName)
    table.insert(uiVec,lblPlayerName)

    --如果没有社团显示暂无
    local Sociaty = string.len(self.mPlayerWrestleInfo.Sociaty) == 0 and TR("暂无") or self.mPlayerWrestleInfo.Sociaty

    local sociatyLabel =  ui.createLabelWithBg({
        bgFilename  = "c_63.png",
        labelStr    = "",
        needOutLine = true,
        fontName    = _FONT_PANGWA,
        fontSize    = 20,
        offsetRate  = 0.1
    })
    sociatyLabel:setPosition(300,130)
    self.mGroupBackground:addChild(sociatyLabel)
    table.insert(uiVec,sociatyLabel)

    local sociatyLabelName = ui.newLabel({
        text        = "#ffff00" .. Sociaty,
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
    })
    sociatyLabelName:setPosition(cc.p(12, 16))
    sociatyLabelName:setAnchorPoint(cc.p(0, 0.5))
    sociatyLabel:addChild(sociatyLabelName)

    --- 社团名称
    local lblCorporName = ui.newLabel({
        text        = string.format(TR("公会:")),
        size        = 20,
        color       = ColorList.ccWhite,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    lblCorporName:setPosition(cc.p(165, 130))
    lblCorporName:setAnchorPoint(cc.p(0,0.5))
    self.mGroupBackground:addChild(lblCorporName)
    table.insert(uiVec,lblCorporName)

    local pointsLabel = ui.createLabelWithBg({
        bgFilename  = "c_63.png",
        labelStr    = "{ffff00}" .. self.mPlayerWrestleInfo.Integral,
        needOutLine  = true,
        fontName    = _FONT_PANGWA,
        fontSize    = 20,
        offsetRate = 0.1
    })
    pointsLabel:setPosition(300,95)
    self.mGroupBackground:addChild(pointsLabel)
    table.insert(uiVec,pointsLabel)

    --- 格斗积分
    local lblWrestlePoints = ui.newLabel({
        text        = string.format(TR("积分:")),
        size        = 20,
        color       = ColorList.ccWhite,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    lblWrestlePoints:setPosition(cc.p(165, 95))
    lblWrestlePoints:setAnchorPoint(cc.p(0,0.5))
    self.mGroupBackground:addChild(lblWrestlePoints)
    table.insert(uiVec,lblWrestlePoints)

    local labelAtlasRank = ui.newLabel({
        text        = tostring(self.mPlayerWrestleInfo.Rank),
        font        = _FONT_BUTTON,
        size        = 36,
        color       = ColorList.ccGold,
        outlineColor = ColorList.ccRed,
        needOutLine = true,
    })
    labelAtlasRank:setPosition(cc.p(22, 130))
    self.mGroupBackground:addChild(labelAtlasRank)

    table.insert(uiVec,labelAtlasRank)

    --更新玩家的信息 排名 和 积分
    local curPoints = self.mPlayerWrestleInfo.Integral
    self.updataPlayerInfo = function(rank,integral)
        local curRank = tonumber(labelAtlasRank:getString())
        if curRank ~= rank then
            self:playNumberAni(labelAtlasRank,curRank,rank,math.abs(curRank - rank) * 0.02,nil,true)
        end
        pointsLabel:setString("#ffff00" .. integral)
    end

    self.showPlayerInfo = function( show )
        for k,v in pairs(uiVec) do
            v:setVisible(show)
        end
    end
end

function WrestleRaceScene:addRankTableView()
    local function cellSizeHandler(tableview)
        return 81, 340
    end

    -- 辅助函数：返回列表的行数
    local function cellNumberHandler(tableview)
        return table.maxn(self.mCurrentGroupList)
    end

    local function cellInTableHandler(tableview, idx)
        local cell = ccui.Widget:create()
        cell:setContentSize(cc.size(350, 102))

        local cellBkg = CCSprite:create("c_19.png")
        cellBkg:setPosition(cc.p(200, 0))
        cellBkg:setScale(0.6)
        cell:addChild(cellBkg)

        local rankPos = cc.p(33, 50)
        local item = self.mCurrentGroupList[idx + 1]
        
        --如果是玩家自己需要加一个背景框
        if item.PlayerId == NetworkResData:getPlayerInfo().PlayerId then
            local bg = CCSprite:create("dwdh_23.png")
            bg:setAnchorPoint(cc.p(0,0))
            bg:setPosition(cc.p(0,-10))
            cell:addChild(bg)
        end

        --前三名的玩家排名信息使用特殊图显示
        local rankImage = {"dwdh_3.png","dwdh_4.png","dwdh_5.png"}
        local labelAtlasRank
        if rankImage[item.Rank] then
            labelAtlasRank = cc.Node:create()
            local numberSprite = cc.Sprite:create(rankImage[item.Rank])
            numberSprite:setPosition(labelAtlasRank:getContentSize().width * 0.5, labelAtlasRank:getContentSize().height * 0.4)
            labelAtlasRank:addChild(numberSprite)
            rankPos = cc.p(30, 50)
        else
            labelAtlasRank = ui.newLabel({
                text        = tostring(item.Rank),
                font        = _FONT_BUTTON,
                size        = 40,
                color       = ColorList.ccGold,
                outlineColor = ColorList.ccRed,
                needOutLine = true,
            })
        end
        labelAtlasRank:setPosition(rankPos)
        cell:addChild(labelAtlasRank)

        --- 玩家头像展示
        local playerCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = false,
            onClickCallback = function(cardNode, data)
            end
        })
        playerCard:setPosition(cc.p(110, 50))
        playerCard:setHero({HeroModelId = item.HeadImageId},{CardShowAttr.eBorder}, false, nil, item.FashionModelId)
        cell:addChild(playerCard)

        ---玩家等级和昵称
        local lblPlayerName = ui.newLabel({
            text        = string.format(TR("等级.").."%d    %s", item.Lv, item.Name),
            size        = 20,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        lblPlayerName:setPosition(cc.p(170, 82))
        lblPlayerName:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblPlayerName)

        --没有公会显示暂无
        local Sociaty = string.len(item.Guild or "") == 0 and TR("暂无") or item.Guild

        local sociatyLabel = ui.createLabelWithBg({
            bgFilename  = "c_63.png",
            labelStr    = "",
            needOutLine = true,
            fontName    = _FONT_PANGWA,
            fontSize    = 20,
            offsetRate  = 0.1
        })
        sociatyLabel:setPosition(295, 52)
        cell:addChild(sociatyLabel)

        local sociatyLabelName = ui.newLabel({
            text        = "{ffff00}" .. Sociaty,
            size        = 20,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        sociatyLabelName:setPosition(cc.p(12, 16))
        sociatyLabelName:setAnchorPoint(cc.p(0, 0.5))
        sociatyLabel:addChild(sociatyLabelName)

        --- 社团名称
        local lblCorporName = ui.newLabel({
            text        = TR("公会:"),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        lblCorporName:setPosition(cc.p(170, 52))
        lblCorporName:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblCorporName)

        local pointsLabel = ui.createLabelWithBg({
            bgFilename = "c_63.png",
            labelStr = "{ffff00}" .. item.Integral,
            needOutLine = true,
            fontName = _FONT_PANGWA,
            fontSize = 20,
            offsetRate = 0.1
        })
        pointsLabel:setPosition(295, 22)
        cell:addChild(pointsLabel)

        --- 格斗积分
        local lblWrestlePoints = ui.newLabel({
            text        = string.format(TR("积分:")),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        lblWrestlePoints:setPosition(cc.p(170, 22))
        lblWrestlePoints:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblWrestlePoints)

        return cell
    end

    --创建cocos2d 3.2版本的listView
    self.mTableView = self.mTableView and self.mTableView:removeFromParent()
    local listView = ccui.ListView:create()

    --当前组为玩家的组且排名在5名外需要创建玩家的固定位置
    if self.mPlayerGroup == self.mCurrentGroup
        and self.mPlayerWrestleInfo
        and self.mPlayerWrestleInfo.Rank > 5
        then
        self.showPlayerInfo(true)
        listView:setPosition(-4, 212)
    else
        self.showPlayerInfo(false)
        listView:setPosition(-4, 88)
    end

    --需要根据分辨率来适配Listview的高度
    local listTop = CONFIG_SCREEN_HEIGHT - 12
    listView:setAnchorPoint(cc.p(0, 0))
    listView:setContentSize(cc.size(410, math.max(120, listTop - listView:getPositionY())))
    listView:setDirection(ccui.ScrollViewDir.vertical)
    if listView.setClippingEnabled then
        listView:setClippingEnabled(true)
    end

    listView:setBounceEnabled(true)
    self.mGroupBackground:addChild(listView)
    for i = 1,table.maxn(self.mCurrentGroupList) do
        local widget = cellInTableHandler(nil,i - 1)
        listView:pushBackCustomItem(widget)
    end
    self.mTableView = listView
end

function WrestleRaceScene:swichGrouping(type)
    local function focusButton(button,isFocus)
        if not button then
            return
        end
        if isFocus then
            button:getExtendNode2():stopAllActions()
            button:getRendererClicked():setVisible(true)
            button:getRendererClicked():setScale(1.1)
            button:setHighlighted(true)

            local a1 = cc.ScaleTo:create(0.05,1.2)
            button:getRendererClicked():runAction(a1)
            button:getExtendNode2():runAction(a1:clone())
        else
            button:setHighlighted(false)
        end
    end

    for _, button in pairs(self.mGroupButtonList) do
        if  button.group == type then
            focusButton(button,true)
        else
            focusButton(button,false)
        end
    end

    if self.mPlayerGroup == type then
        for _, button in pairs(self.mGroupButtonList) do
            if  button.group == self.mPlayerGroup and isApply == 1 then
                if not button.tags then
                    local tempSprite = ui.newSprite("dwdh_22.png")
                    local btnPosX, btnPosY = button:getPosition()
                    tempSprite:setPosition(cc.p(btnPosX - 18, btnPosY + 17))
                    tempSprite:setRotation(-20)
                    tempSprite:setScale(0.8)
                    self.mGroupBackground:addChild(tempSprite, 10)
                    button.tags = true
                end
                break
            end
        end
    end

    self.mCurrentGroup = type
    ---取当前分组列表
    self.mCurrentGroupList = self.mAllGroupsList[type]

    --如果是显示公会排名
    if type == GroupEnum.eGuild then
        self:addGuildRankTableView()
    else
        self:addRankTableView()
    end

    if IsInTruce == 1 and type ~= GroupEnum.eGuild then
         --休息时间挑战者列表
         self.mChallengerList = {}
         self.mChallengerList[1] = self.mCurrentGroupList[1]
         self.mChallengerList[2] = self.mCurrentGroupList[2]
         self.mChallengerList[3] = self.mCurrentGroupList[3]
         self:updateChallenger()
    end
end

--添加公会排名界面
function WrestleRaceScene:addGuildRankTableView( ... )
    -- body
    local function cellInTableHandler(tableview, idx)
        local cell = ccui.Widget:create()
        cell:setContentSize(cc.size(350,110))

        local cellBkg = CCSprite:create("c_19.png")
        cellBkg:setPosition(cc.p(200, 0))
        cellBkg:setScale(0.6)
        cell:addChild(cellBkg)

        local rankPos = cc.p(33, 50)
        local item = self.mCurrentGroupList[idx + 1]
        
        --如果是玩家自己的公会需要加一个背景框
        if item.IsSelfGuild then
            local bg = CCSprite:create("dwdh_23.png")
            bg:setAnchorPoint(cc.p(0,0))
            bg:setPosition(cc.p(0,-10))
            cell:addChild(bg)
        end

        --前三名的玩家排名信息使用特殊图显示
        local rankImage = {"dwdh_3.png","dwdh_4.png","dwdh_5.png"}
        local labelAtlasRank
        if rankImage[item.Rank] then
            labelAtlasRank = cc.Node:create()--cc.Sprite:create("dwdh_16.png")
            local numberSprite = cc.Sprite:create(rankImage[item.Rank])
            numberSprite:setPosition(labelAtlasRank:getContentSize().width * 0.5, labelAtlasRank:getContentSize().height * 0.4)
            labelAtlasRank:addChild(numberSprite)
            rankPos = cc.p(30, 50)
        else
            labelAtlasRank = ui.newLabel({
                text        = tostring(item.Rank),
                font        = _FONT_BUTTON,
                size        = 40,
                color       = ColorList.ccGold,
                outlineColor = ColorList.ccRed,
                needOutLine = true,
            })
        end
        labelAtlasRank:setPosition(rankPos)
        cell:addChild(labelAtlasRank)

        --没有公会显示暂无
        local Sociaty = item.GuildName
        local sociatyLabel = ui.createLabelWithBg({
            bgFilename  = "c_63.png",
            labelStr    = "",
            needOutLine = true,
            fontName    = _FONT_PANGWA,
            fontSize    = 20,
            offsetRate  = 0.1
        })
        sociatyLabel:setPosition(230,85)
        cell:addChild(sociatyLabel)

        local sociatyLabelName = ui.newLabel({
            text        = "{ffff00}" .. Sociaty,
            size        = 20,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        sociatyLabelName:setPosition(cc.p(12, 16))
        sociatyLabelName:setAnchorPoint(cc.p(0,0.5))
        sociatyLabel:addChild(sociatyLabelName)

        --- 社团名称
        local lblCorporName = ui.newLabel({
            text        = TR("公会:"),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        lblCorporName:setPosition(cc.p(80, 85))
        lblCorporName:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblCorporName)

        local pointsLabel = ui.createLabelWithBg({
            bgFilename  = "c_63.png",
            labelStr    = "{ffff00}" .. item.Integral,
            needOutLine = true,
            fontName    = _FONT_PANGWA,
            fontSize    = 20,
            offsetRate  = 0.1
        })
        pointsLabel:setPosition(230,55)
        cell:addChild(pointsLabel)

        --- 格斗积分
        local lblWrestlePoints = ui.newLabel({
            text        = string.format(TR("积分:")),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        lblWrestlePoints:setPosition(cc.p(80, 55))
        lblWrestlePoints:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblWrestlePoints)

        --公会等级
        local guildLv = ui.newLabel({
            text        = string.format(TR("等级:")),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        guildLv:setPosition(cc.p(80, 20))
        guildLv:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(guildLv)

        local lvLabel = ui.createLabelWithBg({
            bgFilename  = "c_63.png",
            labelStr    = "{ffff00}" .. item.LV,
            needOutLine = true,
            fontName    = _FONT_PANGWA,
            fontSize    = 20,
            offsetRate  = 0.1
        })
        lvLabel:setPosition(230,20)
        cell:addChild(lvLabel)

        return cell
    end

    --创建cocos2d 3.2版本的listView
    self.mTableView = self.mTableView and self.mTableView:removeFromParent()
    local listView = ccui.ListView:create()

    --当前组为玩家的组且排名在5名外需要创建玩家的固定位置
    if self.mPlayerGroup == self.mCurrentGroup
        and self.mPlayerWrestleInfo
        and self.mPlayerWrestleInfo.Rank > 5
        then
        self.showPlayerInfo(true)
        listView:setPosition(-4, 212)
    else
        self.showPlayerInfo(false)
        listView:setPosition(-4, 88)
    end

    --需要根据分辨率来适配Listview的高度
    local listTop = CONFIG_SCREEN_HEIGHT - 12
    listView:setAnchorPoint(cc.p(0, 0))
    listView:setContentSize(cc.size(410, math.max(120, listTop - listView:getPositionY())))
    listView:setDirection(ccui.ScrollViewDir.vertical)
    if listView.setClippingEnabled then
        listView:setClippingEnabled(true)
    end

    listView:setBounceEnabled(true)
    self.mGroupBackground:addChild(listView)
    for i = 1,table.maxn(self.mCurrentGroupList) do
        local widget = cellInTableHandler(nil,i - 1)
        listView:pushBackCustomItem(widget)
    end
    self.mTableView = listView
end

function WrestleRaceScene:createTimer()
    if self.mScheduleHandle then
        return
    end

    --计时需要使用系统时间
    local lastTimeTick = os.time()

    self.mScheduleHandle = scheduler:scheduleScriptFunc(function()
        if not self.mTimerStart then
            return
        end

        local deltaTime = os.time() - lastTimeTick
        lastTimeTick = os.time()

        if IsInTruce == 1 and serverTime < SignupInfo.InitBeginDate then
            --休战时不计算剩余奖励时间
            self.mDrawDayRewardSecond = 0
            --领取三日大奖的剩余时间
            self.mDrawThreeDayRewardSecond = 0
        end

        if self.mDrawThreeDayRewardSecond > 0 then
            self.mDrawThreeDayRewardSecond = self.mDrawThreeDayRewardSecond - deltaTime
            self.mDrawThreeDayRewardSecond = self.mDrawThreeDayRewardSecond < 0 and 0 or self.mDrawThreeDayRewardSecond
        end
        if self.mRefershChallengerCD > 0 then
            self.mRefershChallengerCD = self.mRefershChallengerCD - deltaTime
            self.mRefershChallengerCD = self.mRefershChallengerCD < 0 and 0 or self.mRefershChallengerCD
        end
        if self.mLabelRecoveTimeSecond > 0 then
            self.mLabelRecoveTimeSecond = self.mLabelRecoveTimeSecond - deltaTime
            self.mLabelRecoveTimeSecond = self.mLabelRecoveTimeSecond < 0 and 0 or self.mLabelRecoveTimeSecond
        end

        --- 刷新倒计时时间
        self:updateTimerLable()
    end, 1.0, false)
end

function WrestleRaceScene:updateTimerLable()
    if self.mDrawThreeDayRewardSecond < 0 then
        self.mLabel3DayRewardTime:setString(TR("奖励发放中..."))
    else
        local text2 = string.format(TR("大奖:%s"), "{00FF00}"..formatTime(self.mDrawThreeDayRewardSecond))
        self.mLabel3DayRewardTime:setString(text2)
    end

    local text3 = string.format(TR("{00FF00}%s{FFFFFF}后刷新"), formatTime(self.mRefershChallengerCD))
    self.mLabelRefershCD:setString(text3)

    if self.mDrawThreeDayRewardSecond == 0 then
        self.mLabel3DayRewardTime:setString(string.format(TR("大奖:{00FF00}%s"), "--:--"))
    end

    --刷新比武次数的恢复时间
    local text4 = string.format(TR("恢复时间:%s"),"{00FF00}"..formatTime(self.mLabelRecoveTimeSecond))
    self.mLabelRecoveTime:setString(text4)
    --计时结束判定是否需要继续重新开始计时次数恢复
    if self.mLabelRecoveTimeSecond == 0
        and self:getChallengeChance()
        then
        if self:getChallengeChance() < GddhConfig.items[1].attckNumMax then
            self.mLabelRecoveTimeSecond = GddhConfig.items[1].attckNumRecoverCD
            if self:getChallengeChance() then
                --需要更新界面上显示的挑战次数
                self.mRankCount = self.mRankCount + 1
                self.mLabelWrestleCount:setString(TR("比武次数:") .. "{00FF00}"..string.format("%d/%d", self:getChallengeChance(), self.mLimitRankCount))
            end
        else
            self.mLabelRecoveTime:setString(TR("恢复时间:{FF0000}已达上限"))
        end
    end
end

function WrestleRaceScene:updateLayer()
    self.mLabelWrestleCount:setString(TR("比武次数:") .. "{00FF00}"..string.format("%d/%d", self:getChallengeChance(), self.mLimitRankCount))
    self.mLabelPlayerSAT:setString(TR("耐力:") .. "{00FF00}"..NetworkResData:getPlayerInfo().STA)

    self:addPlayerInfo()
    self:createTreasureChests()
    self:swichGrouping(self.mPlayerGroup)

    if IsInTruce == 0 then
        self:updateChallenger()
    end
end

function WrestleRaceScene:updateChallengerEffect( ... )
    for i, v in ipairs(self.mChallengerNodeList) do
        if not tolua.isnull(v) then
            if isFullPower and tolua.isnull(v.effect) then
                local tempEffect = ui.newEffect({
                    effectName  = "effect_ui_chongwu_hong",
                    loop        = true,
                })
                tempEffect:setPosition(cc.p(0, 100))
                tempEffect:setScale(0.7)
                tempEffect:setLocalZOrder(-1)
                v:addChild(tempEffect)

                v.effect = tempEffect
            else
                if not tolua.isnull(v.effect) then
                    v.effect:removeFromParent()
                end
            end
        end
    end
end

function WrestleRaceScene:updateChallenger()
    if not self.mChallengerList then
        return
    end

    local function createPlayerView( playerInfo, slotIdx )
        local tempNode = cc.Node:create()

        local tempSprite = ui.newSprite("bz_1.png")
        tempSprite:setPosition(cc.p(0, -10))
        tempNode:addChild(tempSprite)

        local tempModel = HeroModel.items[playerInfo.HeadImageId] or HeroModel.items[12010001]
        local figureName = tempModel.largePic
        if tempModel.specialType == 255 then  -- 主角
            local fashionModelId = playerInfo.FashionModelId
            if fashionModelId and FashionModel.items[fashionModelId] then
                figureName = FashionModel.items[fashionModelId].actionPic
            end
        end

        local tempSkeleton = figure.createFigure({
            figureName   = figureName,
            parent       = tempNode,
            position     = cc.p(0, 0),
            scale        = 0.5,
            buttonAction = function()
                self.mTargetHero = playerInfo
                self:requestRankWrestleRace(playerInfo.PlayerId, 0)
            end,
        })

        tempSprite = ui.newSprite("bz_2.png")
        tempSprite:setPosition(cc.p(-105, 105))
        tempNode:addChild(tempSprite)

        -- 名字标签
        local tempLabel = ui.newLabel({
            text        = utf8CharLineFeed(playerInfo.Name or ""),
            color       = GetColorByQuality(tempModel.quality, 1),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 22,
        })
        tempLabel:setPosition(cc.p(tempSprite:getContentSize().width / 2, tempSprite:getContentSize().height / 2))
        tempSprite:addChild(tempLabel)

        -- 等级
        tempLabel = ui.newLabel({
            text        = string.format((TR("等级.").."%d"), tonumber(playerInfo.Lv) or 1),
            size        = 20,
            color       = ColorList.ccLabelText,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(0, 0))
        tempNode:addChild(tempLabel)

        -- 公会
        local guildStr = tostring(playerInfo.Guild or "")
        tempLabel = ui.newLabel({
            text        = guildStr:len() == 0 and "#ffee33" .. TR("暂无公会") or guildStr,
            size        = 20,
            color       = cc.c3b(254,197,53),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(0, -25))
        tempNode:addChild(tempLabel)

        --设置超高积分的颜色
        local integralStr
        if playerInfo.HighValueMin ~= nil then
            integralStr = playerInfo.HighValueMin == 1 and ColorList.purple .. TR("高积分") or ColorList.blue .. TR("一般积分")
            --如果跟玩家是同组需要加个标签
            if self.mPlayerWrestleInfo and playerInfo.GroupId == self.mPlayerWrestleInfo.GroupId then
                local sameGroupTag = cc.Sprite:create("c_196.png")
                sameGroupTag:setPosition(50, 120)
                tempNode:addChild(sameGroupTag)
            end
        else
            local rank = tonumber(playerInfo.Rank) or slotIdx or 1
            if rank == 1 then
                integralStr = ColorList.purple .. TR("第一名")
            elseif rank == 2 then
                integralStr = ColorList.blue .. TR("第二名")
            elseif rank == 3 then
                integralStr = ColorList.green .. TR("第三名")
            else
                integralStr = ColorList.blue .. string.format(TR("第%d名"), rank)
            end
        end
        tempLabel = ui.newLabel({
            text        = integralStr,
            size        = 20,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(0, -50))
        tempNode:addChild(tempLabel)
    
        return tempNode
    end

    -- 挑战者的坐标
    local tempPoint = {cc.p(710, 310), cc.p(550, 180), cc.p(920, 180)}

    -- 删除之前创建的
    for i,v in ipairs(self.mChallengerNodeList) do
        if not tolua.isnull(v) then
            v:removeFromParent()
        end
    end
    self.mChallengerNodeList = {}

    for i, v in ipairs(self.mChallengerList) do
        if tempPoint[i] then
            local tempNode = createPlayerView(v, i)
            tempNode:setPosition(tempPoint[i])
            self.mParentLayer:addChild(tempNode)

            table.insert(self.mChallengerNodeList, tempNode)
        end
    end

    self:updateChallengerEffect()
end

--- 战斗结算后的处理
function WrestleRaceScene:afterFightResultMsg(callback)
    cc.Director:getInstance():popScene()
    self:runAction(cc.Sequence:create({
        cc.DelayTime:create(0.2),
        cc.CallFunc:create(function()
            if callback then
                callback()
            end
        end)
    }))
end

--计算奖励的剩余时间
function WrestleRaceScene:calculateAwardTime()
    --次数恢复的时间
    self.mLabelRecoveTimeSecond = 0
    if IsInTruce == 1 and serverTime < SignupInfo.InitBeginDate then
        --休战时不计算剩余奖励时间
        self.mDrawDayRewardSecond = 0
        --领取三日大奖的剩余时间
        self.mDrawThreeDayRewardSecond = 0
    else
        ----更新每日大奖的剩余时间
        self.mDrawDayRewardSecond = 0
        --更新三日大奖的剩余时间
        self.mDrawThreeDayRewardSecond = SignupInfo.EndRewardDate - serverTime
    end
end

function WrestleRaceScene:playFight(addCall)
    if self.mCurrPvpFightData and self.mCurrPvpFightData.FightInfo and self.mTargetHero then
        local battleController = getBattleDisplayInfo(BattleType.eArena) 
        require("ComBattle.BattleEntry"):startBattle({
            data = self.mCurrPvpFightData.FightInfo,
            mapId = ConfigFunc:getBattleNodeBgList(),
            skip = battleController.skip,
            tuoguan = battleController.tuoguan,
            skill = battleController.skill,
            callback = function(result)
                --战斗结算界面调用外部接口
                local okBtnCallback
                self.mCurrPvpFightData = mCurrPvpFightData
                self.mTargetHero = mTargetHero

                local hasRealResult = (type(result) == "table" and result.result ~= nil)
                local serverWin = (self.mCurrPvpFightData.IsWinFight ~= 0)
                local realWin = serverWin
                if hasRealResult then
                    realWin = (result.result == true or result.result == 1)
                end

                local function finishWrestleBattle()
                    local winInt = realWin and 1 or 0
                    self.mCurrPvpFightData.IsWinFight = winInt
                    self.mCurrPvpFightData.IsWin = winInt
                    self.mCurrPvpFightData.FightResult = winInt
                    self.mCurrPvpFightData.Win = realWin
                    self.mCurrPvpFightData.AddIntegral = realWin and 10 or 5

                    --挑战次数
                    WinCount = WinCount + 1

                    if self.mCurrPvpFightData.IsWinFight ~= 0 then


                    okBtnCallback = function()
                        self = WrestleRaceScene.new(mOnCloseCallback)
                        game.replaceScene(self);

                        -- 检查是否触发限时任务
                        TimedTask:checkForNotice(self)

                         self.mCurrPvpFightData = mCurrPvpFightData
                         self.mTargetHero = mTargetHero

                        --self.mCurrPvpFightData.IntegralRewardIdList = {[1] = 20}
                        --需要检测是否获得了固定奖励
                        local winRewardIds = self.mCurrPvpFightData and self.mCurrPvpFightData.IntegralRewardIdList
                        local winRewardId = (type(winRewardIds) == "table" and #winRewardIds > 0) and winRewardIds[1] or nil
                        local winRewardItem = winRewardId and GddhAttackRewardRelation and GddhAttackRewardRelation.items and GddhAttackRewardRelation.items[winRewardId] or nil
                        if winRewardId and winRewardItem and winRewardItem.reward and winRewardItem.reward ~= "" then
                            --创建layer
                            local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
                                    bgImage = "c_43.png",
                                    closeBtnImage = "c_15.png"
                                }))
                            layer:setLocalZOrder(10)

                            local mixScale = self.mParentLayer:getScaleX() < self.mParentLayer:getScaleY()
                                             and self.mParentLayer:getScaleX() or self.mParentLayer:getScaleY()

                            layer.mBgSprite:setScale(0.5 * mixScale)
                            local a1 = cc.ScaleTo:create(0.5,1 * mixScale)
                            a1 = cc.EaseElasticOut:create(a1)
                            layer.mBgSprite:runAction(a1)

                            self:addChild(layer)

                            --设置一下关闭按钮的位置
                            layer.mCloseButton:setPosition(550,460)

                            local view = ccui.ScrollView:create()
                            view:setPosition(60,40)
                            view:setContentSize(480,415)
                            layer.mBgSprite:addChild(view)
                            --创建固定奖励的详细列表
                            --获得固定奖励列表的ID
                            local ID = winRewardId
                            local label = ui.newLabel({
                                    text = TR("恭喜获得挑战") .. "{6c0101}" .. ID .. TR("{000000}次奖励"),
                                    font = _FONT_BUTTON,
                                    size = 30,
                                    color = ColorList.ccBlack,
                                    --needOutLine = true,
                                })
                            local w,h = layer.mBgSprite:getContentSize().width,layer.mBgSprite:getContentSize().height
                            label:setPosition(w * 0.5,h * 0.7)
                            layer.mBgSprite:addChild(label)

                            --设置一下关闭按钮的位置
                            layer.mCloseButton:setPosition(w * 0.92,h * 0.9)
                            --取消关闭按钮
                            layer.mCloseButton:setVisible(false)

                            --找到奖励物品的详细
                            local rewardList = AnalysisStrResList(winRewardItem.reward) or {}

                            local node = ccui.ScrollView:create()
                            node:setContentSize(cc.size(450,150))
                            node:setBounceEnabled(true)
                            node:setDirection(ccui.ListViewDirection.horizontal)


                            local width = 120
                            --创建物品的详细奖励
                            for k,v in pairs(rewardList) do
                                local tempCard = CardNode.new({
                                    isBigCard = false,
                                    isTouchEnabled = false,
                                    nameOutlineColor = ColorList.ccOutline,
                                    isTouchEnabled = true,
                                    --onClickCallback = function(node, data) end
                                })

                                --处理下原始金币
                                if v.resourcetypeSub == 2112 then
                                    v.resourcetypeSub = 1112
                                    v.count = v.count * NetworkResData:getPlayerInfo().Lv
                                end

                                tempCard:setCardData({
                                    resourceTypeSub = v.resourcetypeSub,
                                    modelId = v.modelId,
                                    num = v.count,
                                    cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
                                })

                                node:addChild(tempCard)

                                local addX = 80
                                if #rewardList == 1 then
                                    addX = 220
                                elseif #rewardList == 2 then
                                    addX = 150
                                end

                                tempCard:setPosition((k - 1) * width + addX,80)
                            end
                            node:setInnerContainerSize(cc.size(120 * #rewardList + 80,150))
                            node:setPosition(w * 0.11,h * 0.35)
                            layer.mBgSprite:addChild(node)

                            --添加一个确定按钮
                            local bt = ui.newButton({
                                    normalImage = "c_7.png",
                                    position = cc.p(w * 0.5, h * 0.2),
                                    text = TR("确定"),
                                    fontSize = 30,
                                    clickAction = function()
                                        layer:removeFromParent()
                                    end,
                                })
                            layer.mBgSprite:addChild(bt)
                        end
                    end
                else
                    okBtnCallback = function()
                        local scene = WrestleRaceScene.new(mOnCloseCallback)
                        self = scene
                        game.replaceScene(scene);

                        -- 检查是否触发限时任务
                        TimedTask:checkForNotice(scene)

                        self.mCurrPvpFightData = mCurrPvpFightData
                         self.mTargetHero = mTargetHero

                        --self.mCurrPvpFightData.IntegralRewardIdList = {[1] = 20}
                        --需要检测是否获得了固定奖励
                        local loseRewardIds = self.mCurrPvpFightData and self.mCurrPvpFightData.IntegralRewardIdList
                        local loseRewardId = (type(loseRewardIds) == "table" and #loseRewardIds > 0) and loseRewardIds[1] or nil
                        local loseRewardItem = loseRewardId and GddhAttackRewardRelation and GddhAttackRewardRelation.items and GddhAttackRewardRelation.items[loseRewardId] or nil
                        if loseRewardId and loseRewardItem and loseRewardItem.reward and loseRewardItem.reward ~= "" then
                            --创建layer
                            local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
                                    bgImage = "c_43.png",
                                    closeBtnImage = "c_15.png"}))
                            layer:setLocalZOrder(10)

                            local mixScale = self.mParentLayer:getScaleX() < self.mParentLayer:getScaleY()
                                             and self.mParentLayer:getScaleX() or self.mParentLayer:getScaleY()


                            layer.mBgSprite:setScale(0.5 * mixScale)
                            local a1 = cc.ScaleTo:create(0.5,1 * mixScale)
                            a1 = cc.EaseElasticOut:create(a1)
                            layer.mBgSprite:runAction(a1)


                            self:addChild(layer)

                            --设置一下关闭按钮的位置
                            layer.mCloseButton:setPosition(550,460)

                            local view = ccui.ScrollView:create()
                            view:setPosition(60,40)
                            view:setContentSize(480,415)
                            layer.mBgSprite:addChild(view)
                            --创建固定奖励的详细列表
                            --获得固定奖励列表的ID
                            local ID = loseRewardId
                            local label = ui.newLabel({
                                    text = TR("恭喜获得挑战胜利") .. "{6c0101}" .. ID .. TR("{000000}次奖励"),
                                    font = _FONT_BUTTON,
                                    size = 30,
                                    color = ColorList.ccBlack,
                                    --needOutLine = true,
                                })
                            local w,h = layer.mBgSprite:getContentSize().width,layer.mBgSprite:getContentSize().height
                            label:setPosition(w * 0.5,h * 0.7)
                            layer.mBgSprite:addChild(label)

                            --设置一下关闭按钮的位置
                            layer.mCloseButton:setPosition(w * 0.92,h * 0.9)
                            --取消关闭按钮
                            layer.mCloseButton:setVisible(false)

                            --找到奖励物品的详细
                            local rewardList = AnalysisStrResList(loseRewardItem.reward) or {}

                            local node = ccui.ScrollView:create()
                            node:setContentSize(cc.size(450,150))
                            node:setBounceEnabled(true)
                            node:setDirection(ccui.ListViewDirection.horizontal)


                            local width = 120
                            --创建物品的详细奖励
                            for k,v in pairs(rewardList) do
                                local tempCard = CardNode.new({
                                    isBigCard = false,
                                    isTouchEnabled = false,
                                    nameOutlineColor = ColorList.ccOutline,
                                    isTouchEnabled = true,
                                    --onClickCallback = function(node, data) end
                                })

                                --处理下原始金币
                                if v.resourcetypeSub == 2112 then
                                    v.resourcetypeSub = 1112
                                    v.count = v.count * NetworkResData:getPlayerInfo().Lv
                                end

                                tempCard:setCardData({
                                    resourceTypeSub = v.resourcetypeSub,
                                    modelId = v.modelId,
                                    num = v.count,
                                    cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
                                })

                                node:addChild(tempCard)

                                local addX = 80
                                if #rewardList == 1 then
                                    addX = 220
                                elseif #rewardList == 2 then
                                    addX = 150
                                end

                                tempCard:setPosition((k - 1) * width + addX,80)
                            end
                            node:setInnerContainerSize(cc.size(120 * #rewardList + 80,150))
                            node:setPosition(w * 0.11,h * 0.35)
                            layer.mBgSprite:addChild(node)

                            --添加一个确定按钮
                            local bt = ui.newButton({
                                    normalImage = "c_7.png",
                                    position = cc.p(w * 0.5, h * 0.2),
                                    text = TR("确定"),
                                    fontSize = 30,
                                    clickAction = function()
                                        layer:removeFromParent()
                                    end,
                                })
                            layer.mBgSprite:addChild(bt)
                        end
                    end
                end

                    local blanceLayer = require("Grab.FightBalanceLayer").new({
                        type = BattleType.eWrestle,
                        enemyName = self.mTargetHero.Name,
                        enemyFap = self.mTargetHero.FAP or 0,
                        enemyId = self.mTargetHero.PlayerId,
                        fightValue = self.mCurrPvpFightData,
                        buttonFunc = okBtnCallback,
                    })
                    cc.Director:getInstance():getRunningScene():addChild(blanceLayer, 256)

                    NetworkResData:showUpdateLayer(function()
                        -- 检查是否有新功能开始，如果有显示跳转页面
                        GuideMng:checkModuleJump()
                    end)

                    local _ = addCall and addCall()
                end

                if hasRealResult and realWin ~= serverWin then
                    local targetId = self.mTargetHero and self.mTargetHero.PlayerId or ""
                    HttpRequest("Gddh", "FightSync", {tostring(targetId), realWin and 1 or 0}, function(syncRet)
                        if syncRet and syncRet.Status == 0 and type(syncRet.Value) == "table" then
                            if syncRet.Value.Rank then self.mCurrPvpFightData.Rank = syncRet.Value.Rank end
                            if syncRet.Value.Integral then self.mCurrPvpFightData.Integral = syncRet.Value.Integral end
                        end
                        finishWrestleBattle()
                    end)
                    return
                end
                finishWrestleBattle()
            end
        })
    end
end

--- 查看其他玩家的阵容
function WrestleRaceScene:otherFormationRequest(playerId, playerLv)
    LoadingWait:begin(self)
    HttpRequest("Slot", "SlotFormations", {playerId}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            local tempLayer = require("Formation.PlayerFormationLayer").new({
                isMyself      = false,
                formationInfo = response.Value,
                battleSkills  = response.SkillInfos,
                combatPet     = response.Value.CombatPet,
                playerLv      = playerLv,
            })
            self:addChild(tempLayer)
        end
    end)
end

---请求格斗大会基本信息
function WrestleRaceScene:requestWrestleRaceInfo()
    LoadingWait:begin(self)
    HttpRequest("Gddh","GetWrestleRaceInfo",{},handler(self, self.responseWrestleRaceInfo))
end

function WrestleRaceScene:responseWrestleRaceInfo(response)
    LoadingWait:ends()
    local retVal = response
    if retVal and retVal.Status == 0 then
        isApply = retVal.Value.IsApply
        IsInTruce = retVal.Value.IsInTruce or 1

        --保存下玩家当前的购买次数
        buyRankCount = retVal.Value.BuyRankCount or 0

        self.mTimerStart = isApply == 1 and true or false

        --- 分组列表
        self.mAllGroupsList[GroupEnum.eWind] = clone(retVal.Value.GddhRankList.One)
        self.mAllGroupsList[GroupEnum.eForest] = clone(retVal.Value.GddhRankList.Two)
        self.mAllGroupsList[GroupEnum.eFire] = clone(retVal.Value.GddhRankList.Three)
        self.mAllGroupsList[GroupEnum.eMount] = clone(retVal.Value.GddhRankList.Four)
        self.mAllGroupsList[GroupEnum.eGuild] = clone(retVal.Value.GddhRankList.GuildInfo)

        --保存玩家比武次数的恢复时间
        self.mLabelRecoveTimeSecond = (retVal.Value.LastRecoveTime or retVal.TimeTick) - retVal.TimeTick

        local guildName = NetworkResData:getPlayerInfo().GuildName

        local function baceInfoInit()
            --- 基本信息
            self.mGDDHCoin = retVal.Value.GDDHCoin
            self.mRankCount = retVal.Value.RankCount
            self.mLimitRankCount = GddhConfig.items[1].attckNumMax
            self.mRefershChallengerCD = retVal.Value.LastRefreshTime - NetworkResData:getCurrentTime()

            local playerInfo = NetworkResData:getPlayerInfo()
            self.mPlayerWrestleInfo = {
                Rank     = retVal.Value.Rank,
                GroupId  = retVal.Value.GroupId,
                Integral = retVal.Value.Integral,
                Sociaty  = guildName or "",
                Lv       = playerInfo.Lv,
                PlayerId = playerInfo.PlayerId,
                Name     = playerInfo.PlayerName
            }
            self.mPlayerGroup = self.mPlayerWrestleInfo.GroupId
        end

        local function emptyInfoInit()
            --- 基本信息
            self.mGDDHCoin = 0
            self.mRankCount = GddhConfig.items[1].attckNumMax
            self.mLimitRankCount = GddhConfig.items[1].attckNumMax
            self.mRefershChallengerCD = 0

            local playerInfo = NetworkResData:getPlayerInfo()
            self.mPlayerWrestleInfo = {
                Rank     = 0,
                GroupId  = 1,
                Integral = 0,
                Sociaty  = guildName or "",
                Lv       = playerInfo.Lv,
                PlayerId = playerInfo.PlayerId,
                Name     = playerInfo.PlayerName
            }
            self.mPlayerGroup = 1
        end

        --已经报名且不是休战状态
        if isApply == 1 and IsInTruce == 0 then
            baceInfoInit()
            ---待挑战者列表
            self.mChallengerList = clone(retVal.Value.GddhRankTargetList)

        elseif isApply == 1 and IsInTruce == 1 then
            --已经报名且是休战的状态
            --休息时间挑战者列表
            self.mChallengerList = {}
            self.mChallengerList[1] = retVal.Value.GddhRankList.One[1]
            self.mChallengerList[2] = retVal.Value.GddhRankList.One[2]
            self.mChallengerList[3] = retVal.Value.GddhRankList.One[3]

            baceInfoInit()
        elseif  isApply == 0 and IsInTruce == 1 then
            --休战状态未报名
            emptyInfoInit()
            self.mChallengerList = {}
            self.mChallengerList[1] = retVal.Value.GddhRankList.One[1]
            self.mChallengerList[2] = retVal.Value.GddhRankList.One[2]
            self.mChallengerList[3] = retVal.Value.GddhRankList.One[3]
        elseif  isApply == 0 and IsInTruce == 0 then
             --未报名不是休战状态
             emptyInfoInit()
            ---待挑战者列表
            self.mChallengerList = clone(retVal.Value.GddhRankTargetList)
        end

        --记录下玩家的历史最高排名
        self.mHistortRank = retVal.Value.HistortRank or 0

        --刷新复仇按钮的小红点
        if isApply == 1 and IsInTruce == 0 then
            self:requestRevengeList()
        else
            --兑换的小红点
            self:requestExchangeList()
        end

        --保存玩家的每日比武次数
        WinCount = retVal.Value.PerRankCount or 0

        -- 玩家奖励领取记录
        self.mReceiveRewardRecord = retVal.Value.ReceiveIdList or {}

        self:updateLayer()
    end
end

---刷新等待挑战的玩家
function WrestleRaceScene:requestRefershChallenger()
    --休战状态检查
    if IsInTruce == 1 then
        ui.showFlashView({parent = self, text = TR("休战期间无法刷新玩家"),})
        return
    end
    LoadingWait:begin(self)
    HttpRequest("Gddh","RefreshWrestleRaceRankList",{},handler(self, self.responseRefershChallenger))
end

function WrestleRaceScene:responseRefershChallenger(response)
    LoadingWait:ends()
    local retVal = response
    if retVal and retVal.Status == 0 then
        self.mChallengerList = clone(retVal.Value.GddhRankTargetList)
        self.mRefershChallengerCD = retVal.Value.LastRefreshTime - NetworkResData:getCurrentTime()
        local text3 = string.format(TR("{00FF00}%s{FFFFFF}后刷新"), formatTime(self.mRefershChallengerCD))
        self.mLabelRefershCD:setString(text3)
        self:updateChallenger()
    end
end

--获取玩家不能挑战的tip信息
function WrestleRaceScene:getTip()
    --获取服务器时间
    local time = NetworkResData:getCurrentTime()

    if time < SignupInfo.InitBeginDate then
        --休战期间
        --显示详细休战时间

        local today = os.date("%d", NetworkResData:getCurrentTime())
        local date = os.date("%d", SignupInfo.InitBeginDate)
        --local count = tonumber(date) - tonumber(today)
        local count = (SignupInfo.InitBeginDate - NetworkResData:getCurrentTime()) / (24 * 60 * 60)
        count = math.modf(count) + 1

        return TR("休战期间无法挑战,下一赛季开启时间为") .. count .. TR("天后") .. os.date("%H:%M", SignupInfo.InitBeginDate),TR("休战中")
    elseif time >= SignupInfo.InitBeginDate and time <= SignupInfo.BeginDate then
        --比赛未开始
        return TR("比武活动未开启,") .. os.date("%Y/%m/%d/%H:%M", SignupInfo.BeginDate) .. TR("可挑战"),TR("休战中")
    elseif time > SignupInfo.BeginDate then
        if time >= SignupInfo.EndRewardDate and time <= SignupInfo.EndDate then
            return TR("奖励发放中")
        end
    end
end

--- 格斗大会挑战接口
function WrestleRaceScene:requestRankWrestleRace(playerId, revenge, addCall)
    --进行时间检查
    local tip = self:getTip()
    --跟新提示
    if tip then
        ui.showFlashView({parent = self, text = tip,})
        return
    end

    --需要检查下玩家耐力是否足够
    if NetworkResData:getPlayerInfo().STA < StaConfig.items[1].perUseNum then
        showStaOrVitNotEnough(ResourcetypeSub.eSTA,function( ... )
             self.mLabelPlayerSAT:setString(string.format(TR("耐力:") .. "{00FF00}"..NetworkResData:getPlayerInfo().STA))
        end)
        return
    end

    local costCount = isFullPower and 2 or 1
    --检查玩家挑战次数
    if self:getChallengeChance() < costCount then
        local tipStr = TR("挑战次数不足")
        if costCount == 1 and self:getChallengeChance() == 1 then
            tipStr = tipStr .. TR(",全力一击消耗2次挑战次数哦!")
        end
        ui.showFlashView({text = tipStr})
        self:createBuyChallengeCount()
        return
    end

    --检查下背包
    if not checkBagSpace() then
        return
    end

    LoadingWait:begin(self)
    HttpRequest("Gddh","RankWrestleRace",{playerId, revenge, isFullPower and 1 or 0},function(response)
        self:responseRankWrestleRace(response)
        local result = addCall and addCall(response)
    end)

end
function WrestleRaceScene:responseRankWrestleRace(response)
    LoadingWait:ends()
    local retVal = response
    if retVal and retVal.Status == 0 then
        self.mCurrPvpFightData = retVal.Value
        mCurrPvpFightData = retVal.Value
        mTargetHero = self.mTargetHero
        self:playFight()

        --更新下挑战次数恢复时间
        self.mLabelRecoveTimeSecond = retVal.Value.LastRecoveTime - retVal.TimeTick
    end
end

--获取斗舞大会赛季信息
function WrestleRaceScene:requestSignupInfo(callBack)
    LoadingWait:begin()
    HttpRequest("Gddh","SignupInfo",{},function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            SignupInfo = response.Value
            serverTime = response.TimeTick

            --计算奖励时间倒计时信息
            self:calculateAwardTime()

            local result = callBack and callBack()
        end
    end)
end

--斗武大会报名
function WrestleRaceScene:applyGroup(callBack)
    LoadingWait:begin()
    HttpRequest("Gddh","ApplyGroup",{},function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            local result = callBack and callBack(response.Value.GroupId)
        end
    end)

end

--斗舞大会购买挑战次数
function WrestleRaceScene:BuyRankCount(count,callback)
    if count == 0 then
        return
    end

    if IsInTruce == 1 then
        ui.showFlashView({parent = self,text = TR("休战期间不能购买!")})
        return
    end

    LoadingWait:begin(self)
    HttpRequest("Gddh","BuyRankCount",{count},function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            ui.showFlashView({parent = self,text = TR("购买成功!")})
            --跟新玩家的挑战次数
            --保存下玩家当前的购买次数

            --跟新玩家已经有的比武次数
            self.mRankCount = self.mRankCount + (response.Value.BuyRankCount - buyRankCount)

            buyRankCount = response.Value.BuyRankCount

            self.mLabelWrestleCount:setString(TR("比武次数:") .. "{00FF00}"..string.format("%d/%d", self:getChallengeChance(), self.mLimitRankCount))


            --更新下挑战次数恢复时间
            self.mLabelRecoveTimeSecond = response.Value.LastRecoveTime - response.TimeTick
        else
            ui.showFlashView({parent = self, text = TR("购买失败!")})
        end

        local result = callBack and callBack(response)
    end)
end

--刷新复仇按钮的小红点
function WrestleRaceScene:requestRevengeList()
    HttpRequest("Gddh","GetWrestleRaceReviveList",{},handler(self, self.responseRevengeList))
end

function WrestleRaceScene:responseRevengeList(response)
    local retVal = response
    if retVal.Status == 0 and alive then
        local visible = true
        if #retVal.Value == 0 then
            visible = false
        end
        self.revengeBubble:setVisible(visible)

        --兑换的小红点
        self:requestExchangeList()

    end
end

--排名兑换需要小红点
function WrestleRaceScene:requestExchangeList( ... )
    HttpRequest("GddhShop", "GetWrestleRaceShopInfo", {}, function( response )
        local retVal = response
        if retVal.Status == 0 and alive then
            local shopGoodsList = clone(retVal.Value)
            local function isExchangeEnabled( goodsItem )
                -- body
                local player = NetworkResData:getPlayerInfo()

                local configData = GddhShopModel.items[goodsItem.ShopId]

                --只检测排名兑换
                if configData.needRank == 0 then
                    return false
                end


                if self.mHistortRank > configData.needRank and configData.needRank ~= 0 then
                    return false
                elseif player.Lv < goodsItem.NeedLv or self.mGDDHCoin < goodsItem.NeedGDDHCoin then
                    return false
                end

                if goodsItem.PerMaxNum > 0 then
                    if goodsItem.BuyNum >= goodsItem.PerMaxNum then
                       return false
                    end
                elseif goodsItem.SeasonMaxNum > 0 then
                    if goodsItem.BuySeasonNum >= goodsItem.SeasonMaxNum then
                        return false
                    end
                elseif goodsItem.TotalMaxNum > 0 then
                    if goodsItem.BuyTotalNum >= goodsItem.TotalMaxNum then
                        return false
                    end
                end

                return true
            end

            --排名兑换需要小红点
            for k,v in pairs(shopGoodsList) do
                if isExchangeEnabled(v) then
                    self.exchangeBubble:setVisible(true)
                end
            end
        end
    end)
end

function WrestleRaceScene:requestOneKeyChallenge( ... )
    LoadingWait:begin(self)
    HttpRequest("Gddh", "OneKeyChallenge", {},function ( retVal )
        LoadingWait:ends()
        if retVal.Status == 0 then
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage             = "c_43.png",
                closeBtnImage       = "",
                title               = TR("奖励"),
                middleBtnTitle      = TR("确定"),
                middleBtnCallback   = function ( ... )
                    require("Challenge.WrestlePVP.WrestleRaceScene"):popup()
                end 
            })
            self:addChild(messageBoxLayer)

            local getScore = string.format(TR("恭喜获得%s%d%s积分"),ColorList.green,retVal.Value.IntervalNum,ColorList.black)
            messageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList,getScore)
        end
    end)
end

return WrestleRaceScene