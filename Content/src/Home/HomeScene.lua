--[[
    文件名：HomeScene.lua
	描述：游戏首页，包含其他模块的入口。
	创建人：liaoyuangang
	创建时间：2014.03.11
-- ]]

local moduleSubAdd = 1000000  -- 使用重复模块Id的其中某个需要加上这个值作为区分
local userClickedFirstRecharge = false -- 玩家是否已点击了首冲豪礼按钮
local currViewHomeObj = nil    -- 当前显示的homeScene对象

local onlineRewardInfo = false    -- 在线奖励信息, 当从服务器获取对应信息后，值为nil或table表
local traderEndTime = nil         -- 限时商店的结束时间
local currPlayerId = nil          -- 当前玩家的Id
local playerLastFAP = nil       -- 玩家上一次离开该页面时的战力

local nextFunctionmodule =  6666666  --“下一级”功能开放提示的功能模块ID
local yiYuanDuoBaoInfo = false    --一元夺宝信息

-- 防沉迷处理, 弹出提醒
local antiAddictionInfo = {
    {onlineTime = 3, isShow = false},
    {onlineTime = 5, isShow = false},
}

-- 需要缓存的数据对象
local cacheTextureList = {
    bgImg = {   -- 背景资源
        plistTexture = nil,
        plistFileDay = "home_plist_day.plist",
        pngFileDay = "home_plist_day.png",
        plistFileNight = "home_plist_night.plist",
        pngFileNight = "home_plist_night.png",
        plistNewyear = "home_plist_newyear.plist",
        pngNewyear = "home_plist_newyear.png",
        plistChristmas = "home_plist_christmas.plist",
        pngChristmas = "home_plist_christmas.png",
    },
    mainBtnImg = {   -- 大按钮
        plistTexture = nil,
        plistFileDay = "home_main_btn_day.plist",
        pngFileDay = "home_main_btn_day.png",
        plistFileNight = "home_main_btn_night.plist",
        pngFileNight = "home_main_btn_night.png",
        plistNewyear = "home_main_btn_newyear.plist",
        pngNewyear = "home_main_btn_newyear.png",
        plistChristmas = "home_main_btn_christmas.plist",
        pngChristmas = "home_main_btn_christmas.png",
    },
    naviBtnImg = {   -- 导航按钮
        plistTexture = nil,
        plistFileDay = "homeNaviBtn.plist",
        pngFileDay = "homeNaviBtn.png",
        plistFileNight = "homeNaviBtn.plist",
        pngFileNight = "homeNaviBtn.png",
        plistNewyear = "homeNaviBtn.plist",
        pngNewyear = "homeNaviBtn.png",
        plistChristmas = "homeNaviBtn.plist",
        pngChristmas = "homeNaviBtn.png",
    },
}

local HomeScene = class("HomeScene", function()
    return ui.newScene("HomeScene")
end)

local homeSceneMinPosX = -100 * Adapter.HeightScale
local homeScenePos = cc.p(homeSceneMinPosX, 0)
local loginPlayer = nil

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

function HomeScene:ctor()
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    -- 右下角按钮列表
    self.mBottomBtnList = {}
    -- 右边按钮列表
    self.mRightBtnList = {}
    --上边的按钮列表
    self.mTopBtnList = {}
    -- 模块入口按钮列表，其中的每项为：[moduleId] = button
    self.mModuleButtonList = {}
    -- 泡泡控件列表，其中的每项为：[moduleId] = {label = nil, sprite = nil}
    self.mBubbleList = {}
    -- 需要延迟加载动画效果的信息列表, 每个条目的字段为：{createFunc = nil, parent = nil, hadCreate = false}
    self.mEffectInfoList = {}
    -- 当前是否需要新手引导
    self.mNeedGuide = false
    -- 背景大小
    self.mBgSize = cc.size(2048, 640) -- ui.getImageSize("sy_01.jpg")
    CCLog("self.mBgSize.width = %d, height = %d", self.mBgSize.width, self.mBgSize.height)
    -- 是否是夜晚模式场景
    self.mIsNightMode = NetworkResData:getTimeIsNight()
    -- 跟踪直接挂在场景上的天空/月亮节点，切换日夜时清理避免残影
    self.mBgSkyNodes = {}


    -- 是否显示新年主题
    self.mIsNewyearMode = self:checkNewYearMode()
    -- 是否显示圣诞主题
    self.mIsChristmasMode = self:checkoutChristmas()



    -- 如果是第一次进入该页面或切换账号后第一次进入该页面，需要重置缓存数据
    if currPlayerId ~= NetworkResData:getPlayerInfo().PlayerId then
        currPlayerId = NetworkResData:getPlayerInfo().PlayerId
        userClickedFirstRecharge = false
        onlineRewardInfo = false
        yiYuanDuoBaoInfo = false
        traderEndTime = nil
        playerLastFAP = nil
    end

    -- 刷新缓存图片资源
    self:refreshCacheTextureList()

    -- 创建错层视角效果父空间
    self.mParallaxNode = cc.ParallaxNode:create()
    self.mParallaxNode:setPosition(cc.p(-80 * Adapter.AutoScaleX, 0))
    self:addChild(self.mParallaxNode)
    -- 左边按钮父控件
    self.mLeftLayer = cc.Layer:create()
    self.mLeftLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mLeftLayer)
    -- 底部按钮父控件
    self.mBottomLayer = cc.Layer:create()
    self.mBottomLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mBottomLayer)
    -- 右边按钮父控件
    self.mRightLayer = cc.Layer:create()
    self.mRightLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mRightLayer)
    -- 顶部按钮父控件
    self.mTopLayer = cc.Layer:create()
    self.mTopLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mTopLayer)
    -- 玩家信息父控件
    self.mPlayerInfoLayer = cc.Layer:create()
    self.mPlayerInfoLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mPlayerInfoLayer)

    -- 新手引导遮罩对象(防止在新手引导过程中玩家操作过快中断引导)
    self.mGuideLayer = require("Guide.GuideLayer").new()
    self.mGuideLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mGuideLayer)

    -- 创建错层效果控件的子控件
    self:createParallaxChild()
    local tempPlayerId = NetworkResData:getPlayerInfo().PlayerId
    --开工提示
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eStartworkReward) and NetworkResData:getRedDotInfoById(ModuleSub.eStartworkReward) > 0 and loginPlayer ~= tempPlayerId and not self.mNeedGuide then
        self.mStartworkRewardTipLayer = require("ExtraActivity.StartworkRewardTipLayer").new()
        self:addChild(self.mStartworkRewardTipLayer)
    end
    -- 创建游戏公告页面。
    if not self.mNeedGuide and loginPlayer ~= tempPlayerId then
        loginPlayer = tempPlayerId
        self.mAnnouncementLayer = require("System.AnnouncementLayer").new({
            onCloseCallback = function()
                self:removeChild(self.mAnnouncementLayer)
                self.mAnnouncementLayer = nil

                --如果已经领取了万钻大奖就不弹出该界面
                local player = NetworkResData:getPlayerInfo()
                --模块是否开放
                local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eSuccessReward)
                local serverOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eSuccessReward)

                if player.HasDrawSuccessReward and player.HasDrawSuccessReward == 0 and isOpen and serverOpen then
                    self:addChild(require("OpenActivity.SuccessTargetLayer"):createHintLayer(function ()
                        self.mModalLayer = require("OpenActivity.SuccessTargetLayer").new({onCloseCallback = function()
                            --self:removeModalLayer()
                            self:refreshPage()
                            -- 创建页面上部控件
                            self:createTopLayer()
                        end})
                        self:addChild(self.mModalLayer)
                    end))
                end
            end,
        })
        self:addChild(self.mAnnouncementLayer, 200)
    end

    -- 防沉迷状态码
    self.mFangChenMi = IPlatform:getInstance():getConfigItem("FangChenMi")
    if self.mFangChenMi == "" then
        self.mFangChenMi = 2
    else
        self.mFangChenMi = tonumber(self.mFangChenMi)
    end
end


--检测是否显示超级月卡图标
function HomeScene:isShowMonthCardIcon()
    -- Ẩn icon 超值月卡 tiếng Trung trùng lặp trên HomeScene (Thẻ Tháng đã có trong Nạp & Thông tin NV)
    return false
end

function HomeScene:_unused_isShowMonthCardIcon()
    local monthCardInfos = LocalData:getMonthCardInfos()
    if monthCardInfos then
        local monthCardInfoItem = monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId]
        if monthCardInfoItem and monthCardInfoItem.lastClickTime then 
            if isSameDay(NetworkResData:getCurrentTime(), monthCardInfoItem.lastClickTime) then
                return false
            end
        end
    end
    return true
end

function HomeScene:isShowTheMillionaire()
    local activityInfo     = NetworkResData:getTimedActivityOpenInfo(true, true)
    local activityMuduleId = ModuleSub.eTheMillionaire

    local theMillionaireInfo = activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1]
    
    if not theMillionaireInfo then return false end

    local currentTime = NetworkResData:getCurrentTime()
    local startDate   = tonumber(theMillionaireInfo.StartDate) or 0
    local endDate     = tonumber(theMillionaireInfo.EndDate) or (currentTime + 86400)

    return startDate <= currentTime and currentTime <= endDate
end

function HomeScene:isShowActiveFeedback()
    local activityInfo     = NetworkResData:getTimedActivityOpenInfo(true, true)
    local activityMuduleId = ModuleSub.eActiveFeedback

    local activeFeedbackInfo = activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1]
    
    if not activeFeedbackInfo then return false end

    local currentTime = NetworkResData:getCurrentTime()
    local startDate   = tonumber(activeFeedbackInfo.StartDate) or 0
    local endDate     = tonumber(activeFeedbackInfo.EndDate) or (currentTime + 86400)

    return startDate <= currentTime and currentTime <= endDate
end

function HomeScene:isShowIntegralRanking()
    local activityInfo     = NetworkResData:getTimedActivityOpenInfo(true, true)
    local activityMuduleId = ModuleSub.eIntegralRanking

    local integralRankingInfo = activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1]
    
    if not integralRankingInfo then return false end

    local currentTime = NetworkResData:getCurrentTime()
    local startDate   = tonumber(integralRankingInfo.StartDate) or 0
    local endDate     = tonumber(integralRankingInfo.EndDate) or (currentTime + 86400)

    return startDate <= currentTime and currentTime <= endDate
end

--保存超级月卡信息
function HomeScene:saveMonthCardInfos()
    local monthCardInfos = LocalData:getMonthCardInfos()
    if monthCardInfos then
        local monthCardInfoItem = monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId]
        if monthCardInfoItem then
            monthCardInfoItem.lastClickTime = NetworkResData:getCurrentTime()
        else
            monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId] = {}
            monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId].lastClickTime = NetworkResData:getCurrentTime()
        end
        LocalData:saveMonthCardInfos(monthCardInfos)
    else
        local monthCardInfos = {}
        monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId] = {}
        monthCardInfos[NetworkResData:getPlayerInfo(false).PlayerId].lastClickTime = NetworkResData:getCurrentTime()
        LocalData:saveMonthCardInfos(monthCardInfos)
    end
end

-- 判断是否显示新年皮肤
function HomeScene:checkNewYearMode()
    -- 判断服务器是否开启新年界面
    local newyearMode = false
    local moduleInfo = NetworkResData:getModuleInfoById(ModuleSub.eNewYearsInterFace)
    if moduleInfo and moduleInfo.IfOpen == 1 then
        newyearMode = true
    end

    if newyearMode == true then
        self.mIsNightMode = true
    end

    return newyearMode
end

-- 判断是否显示圣诞
function  HomeScene:checkoutChristmas()
    -- 判断服务器是否开启新年界面
    local christmas = false
    local moduleInfo = NetworkResData:getModuleInfoById(ModuleSub.eChristmasInterFace)
    if moduleInfo and moduleInfo.IfOpen == 1 then
        christmas = true
    end
    return christmas
end

function HomeScene:onEnter()
    -- 该函数里面已判断了是否第一次调用。
    self:initUI()


--    self.mEffectLayer = require("Home.OpenNewFunctionEffect").new(
--        self,
--        self.mBottomLayer,
--        cacheTextureList,
--        self.mBottomBtnList,
--        ModuleSub.eArtifact,
--        function()
--            self.mEffectLayer:removeFromParent()
--            self.mEffectLayer = nil
--        end)
--    self:addChild(self.mEffectLayer, 255)

    -- 恢复到上次打开页面的位置
    if homeScenePos then
        self:setParallaxNodePos(homeScenePos)
    end
end

function HomeScene:onEnterTransitionFinish()
    currViewHomeObj = self
    _G.currViewHomeObj = self

    -- 创建定时刷新定时器
    self:createSchedule()
    -- 获取在线奖励信息
    if onlineRewardInfo == false then
        self:requestOnlineRewardInfo()
    end
    --一元夺宝
    if yiYuanDuoBaoInfo == false and NetworkResData:getRedDotInfoById(ModuleSub.eYiYuanDuoBao) > 0 then
        self:requestYiYuanDuoBaoInfo()
    end
    -- 获取限时商店倒计时信息
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eTrader) and NetworkResData:modulePlayerIsOpen(ModuleSub.eTrader) then
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eTrader)
        if tempCount < 0 or tempCount == 1 then
            if not traderEndTime or traderEndTime < NetworkResData:getCurrentTime() then
                self:requestTraderInfo()
            end
        end
    end

    if not self.mModalLayer then
        local okGuide, errGuide = xpcall(function()
            -- 纠正跟该页面相关的引导步骤
            self:correctGuideEventId()
            -- 执行该页面当前的新手引导
            self:restoreGuide()
        end, function(e)
            return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
        end)
        if not okGuide then
            CCLog("[HomeScene:onEnterTransitionFinish] guide restore failed: %s", tostring(errGuide))
            self.mNeedGuide = false
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
        end
    else
        -- Modal already open: never leave an idle ctor GuideLayer blocking touches
        if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) and not self.mGuideLayer.mHasGuideParams then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end
    end

    self:showFAPChangeEffect()
end

function HomeScene:onExit()
    if self.mRefreshHandle then
        local tempScheduler = cc.Director:getInstance():getScheduler()
        tempScheduler:unscheduleScriptEntry(self.mRefreshHandle)
        self.mRefreshHandle = nil
    end
end

function HomeScene:onExitTransitionStart()
    homeScenePos = cc.p(self.mParallaxNode:getPosition())
    currViewHomeObj = nil
    if _G.currViewHomeObj == self then
        _G.currViewHomeObj = nil
    end
end

-- 布局初始化, 该函数中该对象生命周期内只能执行一次，所以需要标识是否已调用过了
function HomeScene:initUI()
    if self.firstEnter then
        return
    end
    self.firstEnter = true

    local function safeRun(name, fn)
        local ok, err = xpcall(fn, function(e)
            return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
        end)
        if not ok then
            CCLog("[HomeScene:initUI] %s failed: %s", tostring(name), tostring(err))
        end
    end

    -- 创建页面左侧控件
    safeRun("createLeftLayer", function() self:createLeftLayer() end)
    -- 创建页面底部控件
    safeRun("createBottomLayer", function() self:createBottomLayer() end)
    -- 创建页面右侧控件
    safeRun("createRightLayer", function() self:createRightLayer() end)
    -- 创建页面上部控件
    safeRun("createTopLayer", function() self:createTopLayer() end)
    -- 创建玩家信息
    safeRun("createPlayerInfo", function() self:createPlayerInfo() end)
    -- 刷新在线奖励控件
    safeRun("refreshTimeBtnAttr", function() self:refreshTimeBtnAttr() end)
end

-- 显示战力变化效果
function HomeScene:showFAPChangeEffect()
    if not currViewHomeObj or not self.mFAPLabel or self.mModalLayer then  -- 当有弹窗在首页上面时不验测显示战力变化
        return
    end

    -- 如果正在播放战力变化的特效，那么掉用该次函数返回
    --if self.mPlayingFAPChange then
    --    return
    --end

    local currFAP = NetworkResData:getPlayerInfo().FAP -- 玩家最新的战力值
    if not playerLastFAP or (playerLastFAP == currFAP) then -- 如果玩家切换账号后第一次进入，则直接显示，不需要变化效果
        self.mFAPLabel:setString(NumberToBigUnit(currFAP))
        playerLastFAP = currFAP
        if self.mStrongButton then
            self.mStrongButton:setPosition(cc.p(150 + self.mFAPLabel:getContentSize().width, 25))
        end
        return
    end
    --self.mPlayingFAPChange = true

    local oldFAP = playerLastFAP
    playerLastFAP = currFAP

    -- 战斗力
    local fapDelta = (currFAP or 0) - (oldFAP or 0)
    local tempLabel = ui.newLabel({
        text = (fapDelta >= 0 and "+" or "-") .. string.formatNumberThousands(math.abs(fapDelta)),
        font = _FONT_TITLE,
        size = 60 * Adapter.MinScale,
        color = currFAP - oldFAP > 0 and ColorList.ccGreen or ColorList.ccRed,
        needOutLine = true,                  -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    tempLabel:setScale(4)
    tempLabel:setOpacity(0)
    tempLabel:setPosition(cc.p(display.width / 2,display.height / 2))
    self:addChild(tempLabel)

    local fapBgWorldPoint = self.mFAPBgSprite:getWorldPosition()
    fapBgWorldPoint.x = fapBgWorldPoint.x + self.mFAPBgSprite:getContentSize().width / 2

    -- 延时,效果更好
    performWithDelay(tempLabel,function ( ... )
        if tolua.isnull(tempLabel) then
            return
        end

        tempLabel:runAction(cc.Sequence:create({
            [1] = cc.FadeIn:create(0.15),
            [2] = cc.DelayTime:create(0.25),
            [3] = cc.EaseExponentialIn:create(cc.MoveTo:create(0.5,fapBgWorldPoint)),
            [4] = cc.CallFunc:create(function ( ... )
                if not tolua.isnull(tempLabel) then
                    tempLabel:removeFromParent()
                end
                ui.setLabelNumberChangeEffect(self.mFAPLabel,oldFAP,currFAP)
            end)
        }))

        tempLabel:runAction(cc.Sequence:create({
            [1] = cc.ScaleTo:create(0.15,2),
            [2] = cc.DelayTime:create(0.25),
            [3] = cc.ScaleTo:create(0.5,0.5),
        }))
    end,0.5)


    -- 设置变化效果
    --local changeCount = math.min(math.abs(currFAP - oldFAP), 30)
    --local changeDelaytime = changeCount < 10 and 0.1 or  changeCount < 20 and 0.05 or 0.03
    --local changeIndex = 1
    --local actList = {
    --    -- 播放战力变化特效之 变化值移动效果
    --    cc.Sequence:create({
    --        cc.ScaleTo:create(0.1, 1.2),
    --        cc.ScaleTo:create(0.05, 1),
    --        cc.DelayTime:create(0.2)
    --    }),
    --    cc.Spawn:create({
    --        cc.MoveBy:create(0.5, cc.p(0, 30)),
    --        cc.FadeOut:create(0.5),
    --    }),
    --    -- 播放战力变化特效之数字变化
    --    cc.Repeat:create(cc.Sequence:create({
    --        cc.CallFunc:create(function()
    --            local tempFAP = (changeIndex == changeCount) and currFAP or (oldFAP + math.ceil((currFAP - oldFAP) * changeIndex / changeCount))
    --            if currViewHomeObj then
    --                self.mFAPLabel:setString(tostring(tempFAP))
    --                if self.mStrongButton then
    --                    self.mStrongButton:setPosition(cc.p(150 + self.mFAPLabel:getContentSize().width, 25))
    --                end
    --            end
    --            changeIndex = changeIndex + 1
    --        end),
    --        cc.DelayTime:create(changeDelaytime),
    --    }), changeCount),
--
    --    -- 播放战力变化特效结束
    --    cc.CallFunc:create(function()
    --        self.mPlayingFAPChange = false
    --        if currViewHomeObj then
    --            tempLabel:removeFromParent()
    --        end
    --    end)
    --}
    --tempLabel:runAction(cc.Sequence:create(actList))
end

-- 创建错层效果控件的子控件
function HomeScene:createParallaxChild()
    self.mParallaxNode:removeAllChildren()
    -- 创建背景图层

    self:createBgLayer()
    -- 设置页面主按钮
    self:setMainButtons()
    -- 创建触摸层
    self:createTouchLayer()
end

-- 创建定时刷新定时器
function HomeScene:createSchedule()
    --
    local refreshOneTime = 0
    -- 20秒 定时刷新
    local refreshPageTime = 0
    -- 5秒 检查日夜切换（19:00 切换夜间，07:00 恢复白天）
    local checkNightTime = 0
    -- 加载动画的间隔时间
    local refreshOnlineTime = 0
    -- 刷新组队副本的时间
    local refreshSpecialTeamBattleTime = 0
    -- 当前加载动画的index
    local createEffectIndex = 1

    if not self.mRefreshHandle then
        local tempScheduler = cc.Director:getInstance():getScheduler()
        self.mRefreshHandle = tempScheduler:scheduleScriptFunc(function(delay)
            if not currViewHomeObj or currViewHomeObj ~= self then
                return
            end

            refreshPageTime = refreshPageTime + delay
            checkNightTime = checkNightTime + delay
            refreshOneTime = refreshOneTime + delay
            if refreshOneTime > 1 and refreshOneTime < 5 then
                refreshOneTime = refreshOneTime + 5
                self:refreshPage()
            end

            if checkNightTime > 5 then
                checkNightTime = 0
                -- 判断是否需要切换夜间模式和白天模式
                local lastNightMode = self.mIsNightMode
                local lastNewyearMode = self.mIsNewyearMode
                local lastChristmasMode = self.mIsChristmasMode
                self.mIsNightMode = NetworkResData:getTimeIsNight()
                self.mIsNewyearMode = self:checkNewYearMode()
                self.mIsChristmasMode = self:checkoutChristmas()

                if self.mIsNightMode ~= lastNightMode
                    or self.mIsNewyearMode ~= lastNewyearMode
                    or self.mIsChristmasMode ~= lastChristmasMode then
                    self:refreshCacheTextureList()
                    self:createParallaxChild()
                end
            end

            if refreshPageTime > 20 then
                refreshPageTime = 0
                self:refreshPage()
            end

            -- 组队副本邀请
            if NetworkResData:getRedDotInfoById(ModuleSub.eTeambattleInvite) > 0 then
                refreshSpecialTeamBattleTime = refreshSpecialTeamBattleTime + delay
                if refreshSpecialTeamBattleTime > 60 then
                    refreshSpecialTeamBattleTime = 0
                    NetworkResData:setSpecificRed(ModuleSub.eTeambattleInvite, 0)
                    self:refreshPage()
                end
            end

            -- 刷新在线奖励控件
            refreshOnlineTime = refreshOnlineTime + delay
            if refreshOnlineTime > 0.3 then
                refreshOnlineTime = 0
                self:refreshTimeBtnAttr()
            end

            -- 延迟创建动画效果，是为了能快速加载页面
            while createEffectIndex <= #self.mEffectInfoList do
                local tempItem = self.mEffectInfoList[createEffectIndex]
                if not tempItem.hadCreate and tempItem.createFunc and tempItem.parent
                    and (not tolua or not tolua.isnull(tempItem.parent)) then
                    tempItem.createFunc(tempItem.parent)
                    tempItem.hadCreate = true
                    createEffectIndex = createEffectIndex + 1
                    break
                else
                    createEffectIndex = createEffectIndex + 1
                end
            end

            -- 防沉迷弹出提醒 (disabled on Web)
            local isOpen = false
            if isOpen then
                if self.mFangChenMi <= 1 then
                    local onlineTime = NetworkResData:getOnlineTime()
                    for i = #antiAddictionInfo, 1, -1 do
                        local tempData = antiAddictionInfo[i]
                        if tempData.onlineTime <= onlineTime and tempData.isShow == false then
                            tempData.isShow = true
        
                            self:removeModalLayer()
                            self.mModalLayer = require("Home.AntiAddictionLayer").new()
                            self:addChild(self.mModalLayer)
                            break
                        end
                    end
                end
            end
        end, 0.1, false)
    end
end

--
function HomeScene:refreshCacheTextureList()
    if not cacheTextureList then
        return
    end
    for _, item in pairs(cacheTextureList) do
        -- 缓存图片资源
        local plistFileName = self.mIsNightMode and item.plistFileNight or item.plistFileDay
        local pngFileName = self.mIsNightMode and item.pngFileNight or item.pngFileDay

        if self.mIsNewyearMode == true then
            plistFileName = item.plistNewyear
            pngFileName = item.pngNewyear
        elseif self.mIsChristmasMode then
            plistFileName = item.plistChristmas
            pngFileName = item.pngChristmas
        end

        cc.SpriteFrameCache:getInstance():addSpriteFrames(plistFileName)


        local plistTexture = shareTextureCache:addImage(pngFileName)
        if plistTexture then
            if item.plistTexture == nil then
                item.plistTexture = plistTexture
                plistTexture:retain()
                -- 移除上一次的图片缓存
            elseif item.plistTexture ~= plistTexture then
                item.plistTexture:release()
                item.plistTexture = plistTexture
                plistTexture:retain()
            end
        end
    end
end

function HomeScene:refreshPage()
    -- 刷新玩家属性显示
    local player = NetworkResData:getPlayerInfo()
    if player then
        self:showFAPChangeEffect()
    end

    -- 判断冒险按钮的手指是否需要显示
    if self.mBattleShowzhiNode then
        self.mBattleShowzhiNode:setVisible(not self.mNeedGuide)
    end

    -- 刷新屏幕顶部动态显示按钮的状态
    self:setTopBtnAttr()
end

-- 删除在本页面打开的模态layer
function HomeScene:removeModalLayer()
    if self.mModalLayer and not tolua.isnull(self.mModalLayer) then
        self:removeChild(self.mModalLayer)
    end
    self.mModalLayer = nil
end

--- 设置背景的位置
function HomeScene:setParallaxNodePos(pos)
    if pos.x > homeSceneMinPosX then
        pos.x = homeSceneMinPosX
    end

    local tempWidth = (self.mBgSize.width - 100) * Adapter.HeightScale
    local tempPosX = (display.width - tempWidth) / 0.5
    if pos.x < tempPosX then
        pos.x = tempPosX
    end
    self.mParallaxNode:setPosition(pos)
end

-- 添加流星效果
function HomeScene:addLiuxingEffect()
    if self.mIsNightMode then
        local t = math.random(3, 40)
        performWithDelay(self, function()
            if not self.mIsNightMode then
                return
            end
            local posx = math.random(display.cx, display.width)
            local effect = ui.newEffect({
                parent = self,
                effectName = "effect_ui_liuxingsanguang",
                animation = "liuxing",
                position = cc.p(posx, 0),
                endRelease = true,
                completeListener = function()
                    if self.mIsNightMode then
                        self:addLiuxingEffect()
                    end
                end
            })

            if effect then
                effect:setLocalZOrder(-2)
            end
        end, t)
    end
end

--- 创建背景图层
function HomeScene:createBgLayer()
    -- 清理上一次日夜模式直接添加到场景上的天空和月亮节点
    if self.mBgSkyNodes then
        for _, node in ipairs(self.mBgSkyNodes) do
            if node and (not tolua or not tolua.isnull(node)) then
                pcall(function() node:removeFromParent() end)
            end
        end
    end
    self.mBgSkyNodes = {}
    if not self.mIsNightMode then
        self.hasLiuxingCreated = nil
    end

    local tempWidth, tempHeight = self.mBgSize.width * Adapter.HeightScale, self.mBgSize.height * Adapter.HeightScale

    local homePlist = "home_plist_day.plist"
    local tmpImage1, tmpImage2, tmpImage3, tmpImage4, tmpImage5 = "sy_01.jpg", "sy_10.png", "sy_03.png", "sy_04.png", "sy_12.png"
    local tmpImage6, tmpImage7, tmpImage8, tmpImage9, tmpImage10, tmpImage11 = "sy_08.png", "sy_07.png", "sy_06.png", "sy_60.png", "sy_05.png", "sy_11.png"

    if self.mIsNightMode == true then
        if self.mIsNewyearMode == true then
            tmpImage1, tmpImage2, tmpImage3, tmpImage4, tmpImage5 = "new_sy_69.jpg", "sy_68.png", "new_sy_66.png", "new_sy_67.png", "new_sy_79.png"
            tmpImage6, tmpImage7, tmpImage8, tmpImage9, tmpImage10, tmpImage11 = "new_sy_64.png", "new_sy_63.png", "new_sy_70.png", "new_sy_71.png", "new_sy_62.png", "new_sy_61.png"
            homePlist = "home_plist_newyear.plist"
        else
            tmpImage1, tmpImage2, tmpImage3, tmpImage4, tmpImage5 = "sy_69.jpg", "sy_68.png", "sy_66.png", "sy_67.png", "sy_79.png"
            tmpImage6, tmpImage7, tmpImage8, tmpImage9, tmpImage10, tmpImage11 = "sy_64.png", "sy_63.png", "sy_70.png", "sy_71.png", "sy_62.png", "sy_61.png"
            homePlist = "home_plist_night.plist"
        end
    end

    if  self.mIsChristmasMode then
        tmpImage1, tmpImage2, tmpImage3, tmpImage4, tmpImage5 = "christmas_sy_69.jpg", "sy_68.png", "christmas_sy_66.png", "christmas_sy_67.png", "christmas_sy_79.png"
        tmpImage6, tmpImage7, tmpImage8, tmpImage9, tmpImage10, tmpImage11 = "christmas_sy_64.png", "christmas_sy_63.png", "christmas_sy_70.png", "christmas_sy_71.png", "christmas_sy_62.png", "christmas_sy_61.png"
        homePlist = "home_plist_christmas.plist"
    end


    -- 远背景
    local fargroundSprite = tmpImage1
    local bgSizeWidth = self.mIsNightMode and 188 or 18
    local copyCount = math.ceil(2048 / bgSizeWidth / 2)
    for i = 0, copyCount - 1 do
        local tempSprite = cc.Sprite:createWithSpriteFrameName(fargroundSprite)
        tempSprite:setScale(Adapter.HeightScale * 2)
        tempSprite:setPosition(cc.p(bgSizeWidth * Adapter.HeightScale * i * 2, display.height))
        tempSprite:setAnchorPoint(cc.p(0, 1))

        self:addChild(tempSprite, -3)
        table.insert(self.mBgSkyNodes, tempSprite)
        if math.mod(i, 2) ~= 0 then
            tempSprite:setFlippedX(true)
        end
    end

    -- 夜间模式创建月亮
    if self.mIsNightMode then
--        -- 添加星星效果    (屏蔽掉星星,部分机型有问题)
--        local starNode = ShaderNode:create("star.vsh", "star.fsh")
--        starNode:setPosition(cc.p(display.width/2, display.height/2));
--        starNode:setSize(display.width,display.height);
--        self:addChild(starNode, -3)

        --
        if self.hasLiuxingCreated == nil then
            self:addLiuxingEffect()
            self:addLiuxingEffect()
            self:addLiuxingEffect()

            self.hasLiuxingCreated = true
        end

        local tempSprite = cc.Sprite:create("sy_78.png")
        tempSprite:setScale(Adapter.HeightScale)
        tempSprite:setPosition(cc.p(700, 520))
        self:addChild(tempSprite, -1)
        table.insert(self.mBgSkyNodes, tempSprite)
    end

    -- 第一层 显示云彩
    local tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.06, 1), cc.p(0, 0))

    -- 最上方漂浮的云层
    local cloud_Sprite = ScrollSprite:create(16, 0, tmpImage2)

    cloud_Sprite:setScale(Adapter.HeightScale * 2)
    cloud_Sprite:setPosition(cc.p(0, tempHeight))
    cloud_Sprite:setAnchorPoint(cc.p(0 , 1))
    tempNode:addChild(cloud_Sprite)

    -- 第二层，远处的两山
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.4, 1), cc.p(0, 0))
    -- 左山
    local tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage3) -- modify * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(tempWidth * 0.13, tempHeight * 0.43))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)
    -- 右山
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage4) -- modify * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(tempWidth * 0.56, tempHeight * 0.47))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)

    -- 第三层， 山间的薄雾
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.38, 1), cc.p(0, 0))

    local tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage5)
    tempSprite:setScaleX(Adapter.HeightScale * (2048 / 72))
    tempSprite:setScaleY(Adapter.HeightScale)
    tempSprite:setPosition(cc.p(0, tempHeight * 0.3))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)

    -- 第四层，近山
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.4, 1), cc.p(0, 0))
    --
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage6)  -- modify  * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(0, tempHeight * 0.23))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)

    -- 第五层，远树
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.45, 1), cc.p(0, 0))
    --
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage7) -- modify * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(0, tempHeight * 0.3))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)

    -- 第六层，近树
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.5, 1), cc.p(0, 0))
    -- 左树
    local leftTreeWidth = 332  -- modify * 0.5
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage8)
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(0, 0))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)
    -- 草皮
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage9) -- modify * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(leftTreeWidth * Adapter.HeightScale * 2, 0))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempNode:addChild(tempSprite)
    -- 右树
    tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage10) -- modify * 0.5
    tempSprite:setScale(Adapter.HeightScale * 2)
    tempSprite:setPosition(cc.p(tempWidth, tempHeight))
    tempSprite:setAnchorPoint(cc.p(1, 1))
    tempNode:addChild(tempSprite)

    -- 第七层，围栏
    tempNode = cc.Node:create()
    self.mParallaxNode:addChild(tempNode, 0, cc.p(0.7, 1), cc.p(0, 0))
    local tempSize = ui.getImageSize(tmpImage11, ccui.TextureResType.plistType, homePlist)
    -- 围栏
    for i = 0, 1 do
        tempSprite = cc.Sprite:createWithSpriteFrameName(tmpImage11)
        tempSprite:setScale(Adapter.HeightScale)
        if i == 0 then
            tempSprite:setPosition(cc.p( (tempSize.width * Adapter.HeightScale) * i - i, 0))
        else
            tempSprite:setPosition(cc.p( (tempSize.width * Adapter.HeightScale) * i - i, -2))
        end
        tempSprite:setAnchorPoint(cc.p(0, 0))
        tempNode:addChild(tempSprite)
    end
end

--- 创建页面的滑动触摸层
function HomeScene:createTouchLayer()
    local tempWidth= (self.mBgSize.width - 100) * Adapter.HeightScale
    -- 背景拖动事件触碰层
    self.mBgLayer = cc.Layer:create()
    self.mParallaxNode:addChild(self.mBgLayer, 128, cc.p(1, 1), cc.p(0, 0))

    -- 最右边景物所在node的ratio
    local rightmostRatio = cc.p(0.5, 1)
    -- 设置触控事件
    local start = {x = 0, y = 0}
    local prev = {x = 0, y = 0}

    -- 校正移动x坐标
    local function adjustMovex(value)
        if value == 0 then
            return value
        end
        local tempValue = math.abs(value)
        return value + (CONFIG_SCREEN_WIDTH - tempValue) / (CONFIG_SCREEN_WIDTH + tempValue) * tempValue * value / tempValue
    end
    -- self.mBgLayer 触摸开始事件
    local function bgLayerTouchBegin(touch, event)
        if self.mNeedGuide then -- 有新手引导的时候不能滑动
            return false
        end

        self.mParallaxNode:stopAllActions()
        local tempPos = touch:getLocation()
        CCLog("tempPos.x = %d, y = %d", tempPos.x, tempPos.y)
        -- 限制首页点击范围
        local movedRect = cc.rect(0, 0, display.width, display.height)
        if cc.rectContainsPoint(movedRect, tempPos) then
            prev.x, prev.y = tempPos.x, tempPos.y
            start.x, start.y = tempPos.x, tempPos.y
            print("cc.Handler.EVENT_TOUCH_BEGAN")
            return true
        end

        return false
    end
    -- self.mBgLayer 触摸移动事件
    local posXVec = {}
    local function bgLayerTouchMoved(touch, event)
        local tempPos = touch:getLocation()
        local diffx = adjustMovex(tempPos.x - prev.x)
        local diffy = tempPos.y - prev.y
        prev.x, prev.y = tempPos.x , tempPos.y

        local currentPosx, currentPosy = self.mParallaxNode:getPosition()
        local newPosx = currentPosx + diffx
        -- 限制范围
        if newPosx > homeSceneMinPosX then
            newPosx = homeSceneMinPosX
        end
        local tempPosX = (display.width - tempWidth) / rightmostRatio.x
        if newPosx < tempPosX then
            newPosx = tempPosX
        end
        local offset = {x = 0, y = 0}
        offset.x, offset.y = newPosx, currentPosy
        self.mParallaxNode:setPosition(offset)

        if #posXVec == 0 then
            table.insert(posXVec,self.mParallaxNode:getPositionX())
            table.insert(posXVec,self.mParallaxNode:getPositionX())
        else
            table.remove(posXVec,1)
            table.insert(posXVec,self.mParallaxNode:getPositionX())
        end
    end
    -- self.mBgLayer 触摸结束事件
    local function bgLayerTouchEnd(touch, event)
        local tempPos = touch:getLocation()
        local currentPosx, currentPosy = self.mParallaxNode:getPosition()
        local diffx = adjustMovex(tempPos.x - start.x)
        --local newPosx = diffx + currentPosx

        posXVec[1] = posXVec[1] or self.mParallaxNode:getPositionX()
        local speed = self.mParallaxNode:getPositionX() - posXVec[1]
        posXVec = {}
        local newPosx = speed * 6 + currentPosx

        -- 限制范围
        if newPosx > homeSceneMinPosX then
            newPosx = homeSceneMinPosX
        end
        local tempPosX = (display.width - tempWidth) / rightmostRatio.x
        if newPosx < tempPosX  then
            newPosx = tempPosX
        end

        local offset = {x = 0, y = 0}
        offset.x, offset.y = newPosx, currentPosy

        local moveAction = cc.EaseIn:create(cc.EaseQuadraticActionOut:create(cc.MoveTo:create(math.abs(speed * 0.006), offset)), 0.5)
        local callFunc = cc.CallFunc:create(function() self:executeGuide() end)
        self.mParallaxNode:stopAllActions()
        self.mParallaxNode:runAction(cc.Sequence:create(moveAction, callFunc))
        print("offset.x, offset.y", offset.x, offset.y)
    end

    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(false)
    tempListener:registerScriptHandler(bgLayerTouchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(bgLayerTouchMoved, cc.Handler.EVENT_TOUCH_MOVED )
    tempListener:registerScriptHandler(bgLayerTouchEnd, cc.Handler.EVENT_TOUCH_ENDED )

    local eventDispatcher = self.mBgLayer:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self.mBgLayer)
end

-- pos 显示星光效果的位置
local function showStarEffect1(parent,  pos)
    if parent.effect1 == nil then
        parent.effect1 = ui.newEffect({
            parent = parent,
            effectName = "effect_ui_zhujiemian_daoguang",
            position = pos,
            endRelease = false,
        })
    else
        SkeletonAnimation.action({skeleton = parent.effect1, action = "animation", })
    end
end

local function showStarEffect2(parent,  pos)
    if parent.effect2 == nil then
        parent.effect2 = ui.newEffect({
            parent = parent,
            effectName = "effect_ui_zhujiemian_daoguang",
            position = pos,
            endRelease = false,
        })
    else
        SkeletonAnimation.action({skeleton = parent.effect2, action = "animation", })
    end
end

-- 显示挑战按钮刀光效果
local function showChallengeIconEffect(parent)
    local clip1 = ui.showMaskEffect({
            parent = parent,
            maskSprite = "effect_ui_zhujiemian_daoguang_tianshengyazhegai.png",
            lightSprite = "effect_ui_zhujiemian_daoguang_tianshengyadaoguang.png",
            fromPos = cc.p(85, 105),
            toPos = cc.p(-50, - 133),
            time = 1.5,
            callback = function()
                performWithDelay(parent, function()
                    showStarEffect1(parent, cc.p(-24.5 - 37, -17 - 83))
                end, 0.2)
            end
        })
    clip1:setPosition(-26, -17)

    local clip2 = ui.showMaskEffect({
            parent = parent,
            maskSprite = "effect_ui_zhujiemian_daoguang_tiesuiyazhegai.png",
            lightSprite = "effect_ui_zhujiemian_daoguang_tiesuiyadaoguang.png",
            fromPos = cc.p(61, -123),
            toPos = cc.p(-78, 79),
            time = 1.5,
            callback = function()
                performWithDelay(parent, function()
                    showStarEffect2(parent, cc.p(-13 - 50, -37 + 60))
                end, 0.1)
            end
        })
    clip2:setPosition(-13, -37)

    parent:setPosition(481/2, 348/2)
end

-- 显示主界面角色
local function showFigureAnimation(parent, figureName, pos, scale)
    scale = scale or 1
    figure.createFigure({figureName = figureName, parent = parent,
            position = pos, scale = scale, shadow = false})
end

-- 点击冒险按钮的业务逻辑
function HomeScene:clickBattleBtn()
    --- 新手引导逻辑
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId == 111 -- 箭头指向大厅的“冒险”按钮
        or eventId == 139 -- 点击“冒险
        or eventId == 1188
        or eventId == 10211
      then -- 突破完成后 箭头指向大厅的“冒险”
        self:nextStep(eventId)
    else
        local otherGuideId = GuideMng:getOtherGuideId()
        if otherGuideId then
            eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
            if eventId == 213 then-- 箭头指向“冒险”
                self:nextStep(eventId, otherGuideId)
            end
        end
    end
    --- 新手引导逻辑结束
    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCTransitionShrinkGrow", 0.1)
end

function HomeScene:createRedDot(muduleId, parent, pos)
    -- 判断是否需要显示new标识
    local function needShowNewSprite()
        if muduleId == ModuleSub.eHero then
            return not NetworkResData:newHeroIdListIsEmpty()
        elseif muduleId == ModuleSub.eBag then
            return not NetworkResData:newEquipIdListIsEmpty() or not NetworkResData:newGoodsIdListIsEmpty() or not NetworkResData:newTreasureIdListIsEmpty() or not NetworkResData:newHeroIdListIsEmpty()
        elseif muduleId == ModuleSub.eTimedActivity then --限时活动
            return (NetworkResData:haveNewTimedActivity() and NetworkResData:getRedDotInfoById(muduleId) == 0)
        elseif muduleId == ModuleSub.eCommonHoliday then -- 通用活动
            return (NetworkResData:haveNewCommonHoliday() and NetworkResData:getRedDotInfoById(muduleId) == 0)
        elseif muduleId == ModuleSub.eFestivalActivity then -- 节日活动
            return (NetworkResData:haveNewFestivalActivity() and NetworkResData:getRedDotInfoById(muduleId) == 0)
        end
        return false
    end

    -- 创建小红点
    local function dealRedDotVisible(redDotSprite)
        local isOpen
        if muduleId == ModuleSub.eDaiJinJuan then
           isOpen = true
        else
           isOpen = NetworkResData:modulePlayerIsOpen(muduleId)
        end
        if not isOpen then
           redDotSprite:setVisible(false)
           return
        end

        local redDotData = NetworkResData:getRedDotInfoById(muduleId)
        if redDotData == 1 then
            if muduleId == ModuleSub.eMiaoSha then  --秒杀王红点特殊判断
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eMiaoShaHongDian)
            elseif muduleId == ModuleSub.eShaDianBaoZang then 
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eShaDianBaoZangHongDian)
            elseif muduleId == ModuleSub.eGodDomain then 
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eGoddomainSpecial)
            elseif muduleId == ModuleSub.eGoddoMainInvite then
                redDotData = 0
            elseif muduleId == ModuleSub.eTimeLimitTheBounty then
                redDotData = 0
                local triggerLv = NetworkResData:getLimitedBountyTriggerLv()
                if triggerLv > 0 then
                    for i,v in ipairs(LimitthebountyModel.items) do
                        if v.triggerLV == triggerLv then
                            if v.receiveLV <= NetworkResData:getPlayerInfo().Lv then
                                redDotData = 1
                                break
                            end
                        end
                    end
                end
            elseif muduleId == ModuleSub.eMonthCard then  --超级月卡特殊判断
                redDotData = (NetworkResData:getRedDotInfoById(ModuleSub.eMonthCard30) == 1 or NetworkResData:getRedDotInfoById(ModuleSub.eMonthCard50) == 1) and 1 or 0
            elseif muduleId == ModuleSub.eActiveFeedback then 
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eActiveFeedbackHongDian)
            end
        else
            if muduleId == ModuleSub.eEmail then
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eFriend)
            elseif muduleId == ModuleSub.eActiveFeedback then 
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eActiveFeedbackHongDian)
            elseif muduleId == ModuleSub.eRecruit then -- 召唤
                local tempCount = NetworkResData:getGoodsCountByModelId(16050003)
                redDotData = tempCount >= 20 and 1 or redDotData
            elseif muduleId == ModuleSub.eBag then --判断是否有可合成的人物碎片
                local goodsData = NetworkResData:getGoodsList()
                local heroDebris = goodsData["HeroDebris"]
                for _, v in pairs(heroDebris) do
                    local goodsModel = GoodsModel.items[v.GoodsModelId]
                    if goodsModel and goodsModel.maxNum <= v.Num then
                        redDotData = 1
                        break
                    end
                end
            elseif muduleId == ModuleSub.eChallenge then -- 挑战是否有小红点通过玩家耐力来判断
                redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eChallengeGrab)
            elseif muduleId == ModuleSub.eFormation then
                local heroCount = NetworkResData:getInFormationHeroCount(true)
                if slotIsOpen(heroCount + 1) or -- 判断第 heroCount + 1 个卡槽是否已开启
                        CalcPrefData:slotHeroCanStep() or -- 主角可以突破
                        CalcPrefData:havePreferableEquip() or -- 判断是否有更优装备
                        CalcPrefData:getSlotEquipCanStep() or -- 判断是否有装备可以进阶
                        CalcPrefData:havePrefNewWraith() or -- 判断卡槽是否有未上阵的新妖灵
                        CalcPrefData:slotPetCanStep() or -- 宠物可以点天赋
                        CalcPrefData:havePreferableGodIndiaSmall() or -- 有更好的神纹上阵
                        CalcPrefData:havePreferableGodIndiaBig() then -- 有更好的铭刻上阵

                    redDotData = 1
                end
            elseif muduleId == ModuleSub.eEquip then  -- 锻造页面需要判读是否有可以进阶的装备
                if CalcPrefData:getSlotEquipCanStep() then
                    redDotData = 1
                end
            elseif muduleId == ModuleSub.eDaiJinJuan then
                local currentGoods = NetworkResData:getPropsList(true, false)
                for i,v in pairs(currentGoods) do
                    if v.Status and (v.Status == 0 or v.Status == 1) then
                        redDotData = 1
                        break
                    end
                end
            elseif muduleId == ModuleSub.eGuild then
                if NetworkResData:getRedDotInfoById(ModuleSub.eGuildFBPoints) + NetworkResData:getRedDotInfoById(ModuleSub.eGuildFB) >= 1 then
                    redDotData = 1
                end
            elseif muduleId == ModuleSub.eExtraActivity then
                if NetworkResData:getRedDotInfoById(ModuleSub.eExtraActivityDinner) == 1
                    or NetworkResData:getRedDotInfoById(ModuleSub.eMonthSign) == 1
                    or NetworkResData:getRedDotInfoById(ModuleSub.eExtraActivityVIPWelfare) == 1
                    or NetworkResData:getRedDotInfoById(ModuleSub.eExtraActivityGrowPlan) == 1 then
                    redDotData = 1
                end
            end
        end
        
        redDotSprite:setVisible(redDotData == 1)
    end

    local tempSprite

    -- 秘境 天空之城 红点用圈特效表示
    if muduleId == ModuleSub.eUncharted or muduleId == ModuleSub.eGodDomain then
        tempSprite = cc.Sprite:create("ef_quan.png")
        tempSprite:setBlendFunc(0x302, 0x1)
        local actionBy = cc.RotateBy:create(2, 360)
        tempSprite:runAction(cc.RepeatForever:create(actionBy))
    else
        tempSprite = ui.createBubble({position = pos})
    end

    parent:addChild(tempSprite)

    local eventNames = {EventsName.eRedDotPrefix .. tostring(muduleId) }
    if muduleId == ModuleSub.eFormation then -- 队伍
        table.insert(eventNames, EventsName.ePropRedDotPrefix .. "16050001")
    elseif muduleId == ModuleSub.eChallenge then  -- 挑战需要耐力判断
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eChallengeGrab))
    elseif muduleId == ModuleSub.eRecruit then -- 召唤
        table.insert(eventNames, EventsName.ePropRedDotPrefix.."16050003")
    elseif muduleId == ModuleSub.eOpenActivity then
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eSuccessReward))
    elseif muduleId == ModuleSub.eTimedActivity then
        table.insert(eventNames, EventsName.eNewTimedActivity)
    elseif muduleId == ModuleSub.eActiveFeedback then
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eActiveFeedbackHongDian))
    elseif muduleId == ModuleSub.eExtraActivity then
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eExtraActivityDinner))
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eMonthSign))
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eExtraActivityVIPWelfare))
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eExtraActivityGrowPlan))
    elseif muduleId == ModuleSub.eEquip then  -- 需要判断装备是否可以进阶
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
    elseif muduleId == ModuleSub.eRandomRedBag then
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eRandomRedBag))
    elseif muduleId == ModuleSub.eShaDianBaoZang then --杀殿宝藏
        table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eShaDianBaoZangHongDian))
    -- elseif muduleId == ModuleSub.eGodDomain then --神域
    --     table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eGoddomainSpecial))
    elseif muduleId == ModuleSub.ePracticeExplore then
        tempSprite:removeFromParent()
        tempSprite = ui.createBubble({
            imgName = "c_50046.png",
            needFlash = false,
            position = cc.p(parent:getContentSize().width * 0.5 + 5,parent:getContentSize().height + 60)
        })
        tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.ScaleTo:create(0.7,0.9),
            cc.ScaleTo:create(0.7,1))))
        parent:addChild(tempSprite)

        local arrowSprite = ui.newSprite("c_50047.png")
        arrowSprite:setPosition(cc.p(tempSprite:getContentSize().width / 2,-8))
        tempSprite:addChild(arrowSprite)
    end
    Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
    dealRedDotVisible(tempSprite)

    -- 人物和背包需要判断是否显示new标识
    if muduleId == ModuleSub.eHero or muduleId == ModuleSub.eBag or muduleId == ModuleSub.eTimedActivity or muduleId == ModuleSub.eCommonHoliday or muduleId == ModuleSub.eFestivalActivity then
        local function dealNewVisible(newSprite)
            newSprite:setVisible(needShowNewSprite())
        end
        local tempSprite = ui.createNewSprite({pos = pos})
        parent:addChild(tempSprite)
        local newEventName
        if muduleId == ModuleSub.eHero then
            newEventName = EventsName.eHeroNewPrefix
        elseif muduleId == ModuleSub.eTimedActivity or muduleId == ModuleSub.eCommonHoliday or muduleId == ModuleSub.eFestivalActivity then
            newEventName = {EventsName.eNewTimedActivity, EventsName.eRedDotPrefix .. tostring(muduleId)}
        else
            newEventName = {EventsName.ePropNewPrefix, EventsName.eEquipNewPrefix, EventsName.eTreasureNewPrefix}
        end
        Notification:registerAutoObserver(tempSprite, dealNewVisible, newEventName)
        dealNewVisible(tempSprite)
    end
end

--- 创建主功能按钮
function HomeScene:setMainButtons()
    local tempWidth, tempHeight = self.mBgSize.width * Adapter.HeightScale, self.mBgSize.height * Adapter.HeightScale
    local plistTmpFileName = cacheTextureList.mainBtnImg.plistFileDay
    local btnImage1, btnImage2, btnImage3, btnImage4, btnImage5 = "sy_13.png", "sy_16.png", "sy_15.png", "sy_19.png", "sy_18.png"
    if self.mIsNightMode == true then
        if self.mIsNewyearMode == true then
            btnImage1, btnImage2, btnImage3, btnImage4, btnImage5 = "btn_newyear1.png", "btn_newyear2.png", "btn_newyear3.png", "btn_newyear4.png", "btn_newyear5.png"
            plistTmpFileName = cacheTextureList.mainBtnImg.plistNewyear
        elseif self.mIsChristmasMode then
            btnImage1, btnImage2, btnImage3, btnImage4, btnImage5 = "btn_christmas1.png", "btn_christmas2.png", "btn_christmas3.png", "btn_christmas4.png", "btn_christmas5.png"
            plistTmpFileName = cacheTextureList.mainBtnImg.plistNewyear
        else
            btnImage1, btnImage2, btnImage3, btnImage4, btnImage5 = "sy_76.png", "sy_72.png", "sy_74.png", "sy_75.png", "sy_77.png"
            plistTmpFileName = cacheTextureList.mainBtnImg.plistFileNight
        end
    end

    if self.mIsChristmasMode then
        btnImage1, btnImage2, btnImage3, btnImage4, btnImage5 = "btn_christmas1.png", "btn_christmas2.png", "btn_christmas3.png", "btn_christmas4.png", "btn_christmas5.png"
        plistTmpFileName = cacheTextureList.mainBtnImg.plistNewyear
    end


    local mainBtnInfos = {
        {   --  召唤
            normalImage = btnImage1,
            position = cc.p(tempWidth * 0.13, tempHeight * 0.43),
            parallaxRatio = cc.p(0.5, 1),
            bubblePosRate = cc.p(0.2, 0.4),
            muduleId = ModuleSub.eRecruit,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = plistTmpFileName,
            effect = function(button)
                showFigureAnimation(button:getExtendNode2(), "ui_zhujiemiangewei", cc.p(60, -120))
            end,
            noDelayEffect = function(button)
                if self.mIsNewyearMode == true then
                    local tmpEffect = ui.newEffect({
                        parent = button:getExtendNode2(),
                        effectName = "effect_changjing_chunjiexuejing",
                        animation = "a",
                        position = cc.p(0, -120),
                        speed = 0.5,
                        loop = true,
                        endRelease = true,
                    })
                    button:getExtendNode2():setPosition(cc.p(281/2, 285/2))
                    --button:getExtendNode2():setLocalZOrder(-5)
                end
            end,
            clickAction = function()
                print("按下召唤按钮")
                --- 新手引导逻辑
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 103  -- 箭头指向召唤模块
                    or eventId == 129 then -- 精灵引导指向召唤模块
                    self:nextStep(eventId)
                else
                    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                    eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
                    if eventId == 7501 then -- 箭头指向大厅的召唤神龛(招募装备)
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
                game.replaceScene(require("Store.RecruitScene").new(), "CCTransitionShrinkGrow", 0.2);
            end,
        },
        {   -- 锻造
            normalImage = btnImage2,
            position = cc.p(tempWidth * 0.3, tempHeight * 0.46),
            bubblePosRate = cc.p(-0.2, 0.35),
            parallaxRatio = cc.p(0.5, 1),
            muduleId = ModuleSub.eEquip,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = plistTmpFileName,
            effect = function(button)
                ui.newEffect({
                    parent = button:getExtendNode2(),
                    effectName = "effect_ui_zhujiemian_duanzao",
                    animation = "shangcenghuoyang",
                    position = cc.p(123, -33),
                    loop = true,
                    endRelease = true,
                })
                button:getExtendNode2():setPosition(cc.p(190, 127))

                --
                showFigureAnimation(button:getExtendNode2(), "ui_daodaozhai", cc.p(50, -150))
            end,
            noDelayEffect = function(button)
                if self.mIsNewyearMode == true then
                    local tmpEffect = ui.newEffect({
                        parent = button:getExtendNode2(),
                        effectName = "effect_changjing_chunjiexuejing",
                        animation = "b",
                        position = cc.p(0, -120),
                        speed = 0.5,
                        loop = true,
                        endRelease = true,
                    })
                    button:getExtendNode2():setPosition(cc.p(190, 127))
                    --button:getExtendNode2():setLocalZOrder(-5)
                end
            end,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquip)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local tempParams
--                if CalcPrefData:getSlotEquipCanStep() then
--                    require("Equipment.EquipmentScene")
--                    tempParams = { currLayerFlag = EquipPageFlag.eExtraPage }
--                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 302 -- 宝物合成->指向锻造
                        or eventId == 332 -- 进阶大师->指向锻造
                        then
                        tempParams = {
                            currLayerFlag = EquipPageFlag.eComposePage
                        }
                        self:nextStep(eventId)
                    end
                end

                game.replaceScene(require("Equipment.EquipmentScene").new(tempParams), "CCTransitionShrinkGrow", 0.2)
            end,
        },
        {   -- 挑战
            normalImage = btnImage3,
            position = cc.p(tempWidth * 0.48, tempHeight * 0.45),
            bubblePosRate = cc.p(-0.26, 0.21),
            parallaxRatio = cc.p(0.5, 1),
            muduleId = ModuleSub.eChallenge,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = plistTmpFileName,
            effect = function(button)
                showChallengeIconEffect(button:getExtendNode2())

                showFigureAnimation(button:getExtendNode2(), "ui_zhujiemianquanyecha", cc.p(60, -150))
            end,
            noDelayEffect = function(button)
                if self.mIsNewyearMode == true then
                    local tmpEffect = ui.newEffect({
                        parent = button:getExtendNode2(),
                        effectName = "effect_changjing_chunjiexuejing",
                        animation = "c",
                        position = cc.p(0, -130),
                        speed = 0.5,
                        loop = true,
                        endRelease = true,
                    })
                    button:getExtendNode2():setPosition(cc.p(481/2, 348/2))
                    --button:getExtendNode2():setLocalZOrder(-5)
                end
            end,
            clickAction = function()
                print("按下挑战按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallenge)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local function callChallenge()
                    self:removeModalLayer()
                    self.mModalLayer = require("Challenge.ChallengeListLayer").new(function()
                        playGameBackgroundMusic("music_uimain.mp3")
                        self:removeModalLayer()
                        self:refreshPage()
                    end)
                    self:addChild(self.mModalLayer)
                    playGameBackgroundMusic("music_practice.mp3")
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 176 -- 箭头指向大厅中的“挑战”模块
                            or eventId == 1761 then-- 给予玩家两个宝物碎片
                        requestGetStepCountReward(otherGuideId, 1761, callChallenge)
                        return
                    elseif eventId == 188 -- 箭头指向大厅中的“挑战”模块
                            or eventId == 1881 then-- 给予玩家两个宝物碎片
                        requestGetStepCountReward(otherGuideId, 1881, callChallenge)
                        return
                    elseif eventId == 204 -- 箭头指向大厅中的“挑战”模块(决斗)
                            or eventId == 232  -- 箭头指向大厅的“挑战”模块(勇闯金库)
                            or eventId == 242 -- 箭头指向挑战(斗武大会)
                            or eventId == 312  -- 箭头指向大厅中的“挑战”模块(神兵地穴)
                          then
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
                callChallenge()
            end,
        },
        {   -- 修炼
            normalImage = btnImage4,
            position = cc.p(tempWidth * 0.675, tempHeight * 0.44),
            bubblePosRate = cc.p(-0.27, 0.38),
            parallaxRatio = cc.p(0.5, 1),
            effect = function(button)
                local tmpeffect = ui.newEffect({
                    parent = button:getExtendNode2(),
                    effectName = "effect_ui_zhujiemian_xiulian",
                    position = cc.p(2, 0),
                    loop = true,
                    endRelease = true,
                })
                button:getExtendNode2():setPosition(cc.p(392/2, 284/2))
                tmpeffect:setScale(1.05)

                --
                showFigureAnimation(button:getExtendNode2(), "ui_zhejiemianmile", cc.p(0, -150))
            end,
            noDelayEffect = function(button)
                if self.mIsNewyearMode == true then
                    local tmpEffect = ui.newEffect({
                        parent = button:getExtendNode2(),
                        effectName = "effect_changjing_chunjiexuejing",
                        animation = "d",
                        position = cc.p(0, -110),
                        speed = 0.5,
                        loop = true,
                        endRelease = true,
                    })
                    button:getExtendNode2():setPosition(cc.p(392/2, 284/2))
                    --button:getExtendNode2():setLocalZOrder(-5)
                end
            end,
            muduleId = ModuleSub.ePractice,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = plistTmpFileName,
            clickAction = function()
                print("按下修炼所按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePractice)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local function callPractice()
                    self:removeModalLayer()
                    self.mModalLayer = require("Practice.PracticeListLayer").new(function()
                        playGameBackgroundMusic("music_uimain.mp3")
                        self:removeModalLayer()
                        self:refreshPage()
                    end)
                    self:addChild(self.mModalLayer)
                    playGameBackgroundMusic("music_practice.mp3")
                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 218 -- 箭头指向大厅的“修炼”模块
                            or eventId == 2181 then-- 给予玩家3个冥魄
                        requestGetStepCountReward(otherGuideId, 2181, callPractice)
                        return
                        --                    elseif eventId == 222 -- 箭头指向大厅的“修炼”模块
                    elseif eventId == 236
                        or eventId == 262
                        or eventId == 282
                        then-- 箭头指向大厅的“修炼”模块
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
                callPractice()
            end,
        },
        {   --  转化
            normalImage = btnImage5,
            position = cc.p(tempWidth * 0.83, tempHeight * 0.44),
            bubblePosRate = cc.p(-0.27, 0.42),
            parallaxRatio = cc.p(0.5, 1),
            zOrder = 1,
            effect = function(button)
                 button:getExtendNode2():setPosition(cc.p(140, 135))
                 showFigureAnimation(button:getExtendNode2(), "ui_qibao", cc.p(40, -125))
            end,
            noDelayEffect = function(button)
                if self.mIsNewyearMode == true then
                    local tmpEffect = ui.newEffect({
                        parent = button:getExtendNode(),
                        effectName = "effect_changjing_chunjiexuejing",
                        animation = "e",
                        position = cc.p(-8, -125),
                        speed = 0.5,
                        loop = true,
                        endRelease = true,
                    })
                end
local firePosX = (self.mIsNightMode == true or self.mIsChristmasMode == true) and -6 or 8


                ui.newEffect({
                    parent = button:getExtendNode(),
                    effectName = "effect_ui_zhujiemian_zhuanhua",
                    position = cc.p(firePosX, -10),
                    scale = 0.88,
                    loop = true,
                    endRelease = true,
                })
                button:getExtendNode():setPosition(cc.p(140, 135))
                button:getExtendNode():setLocalZOrder(-5)
            end,
            muduleId = ModuleSub.eDisassemble,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = plistTmpFileName,
            clickAction = function()
                print("按下转化所按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDisassemble)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 208  -- 箭头指向大厅的转化模块
                            or eventId == 2071 then -- 给予玩家五个特殊将
                        requestGetStepCountReward(otherGuideId, 2071, function()
                            game.replaceScene(require("Disassemble.DisassembleNewScene").new())
                        end)
                        return
                    end
                end
                --- 新手引导逻辑结束
                game.replaceScene(require("Disassemble.DisassembleNewScene").new(), "CCTransitionShrinkGrow", 0.2)
            end,
        },
    }
    table.foreach(mainBtnInfos, function(i, buttonInfo)
        buttonInfo.scale = Adapter.HeightScale
        local pButton = ui.newButton(buttonInfo)

        -- 添加动画效果(优化页面的加载速度，动画需要延迟加载)
        if buttonInfo.effect ~= nil then
            table.insert(self.mEffectInfoList, {createFunc = buttonInfo.effect, parent = pButton, hadCreate = false})
           -- buttonInfo.effect(pButton)
        end

        if buttonInfo.noDelayEffect ~= nil then
            buttonInfo.noDelayEffect(pButton)
        end

        if buttonInfo.muduleId then
            -- 添加到模块入口按钮列表中
            self.mModuleButtonList[buttonInfo.muduleId] = pButton
            -- 创建弹泡泡控件
            local btnSize = ui.getImageSize(buttonInfo.normalImage)
            local tempRateX = buttonInfo.bubblePosRate and buttonInfo.bubblePosRate.x or 0.2
            local tempRateY = buttonInfo.bubblePosRate and buttonInfo.bubblePosRate.y or 0.3
            self:createRedDot(buttonInfo.muduleId, pButton:getExtendNode2(), cc.p(btnSize.width * tempRateX, btnSize.height * tempRateY))
        end

        local tempNode = cc.Node:create()
        self.mParallaxNode:addChild(tempNode, buttonInfo.zOrder or 0, buttonInfo.parallaxRatio, cc.p(0, 0))
        tempNode:addChild(pButton, buttonInfo.zOrder or 0)
    end)
end

-- 创建页面左侧控件
function HomeScene:createLeftLayer()
    local leftBtnInfos = {}

    -- 聊天
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eChat) then
        --聊天的界面
        self.mChatLayer = require("Chat.ChatLayer").new({mini = true})
        self:addChild(self.mChatLayer)
    end

    local debugModel = tonumber(IPlatform:getInstance():getConfigItem("Debug"))
    if CCApplication:getInstance():getTargetPlatform() == kTargetAndroid then
        local godModel = tonumber(IPlatform:getInstance():getConfigItem("GodModel"))
        if godModel and godModel > 0 then
            debugModel = 1
        else
            debugModel = 0
        end
    end

    if debugModel and debugModel > 0 then
        table.insert(leftBtnInfos, {   -- 上帝模式
            normalImage = "c_34.png",
            text = TR("上帝模式"),
            fontSize = Adapter.FontSize(22),
            textColor = cc.c3b(255, 0, 0),
            clickAction = function()
                print("按下上帝模式按钮")
                game.replaceScene(require("Home.GetGoodsScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        })

        table.insert(leftBtnInfos, {   -- 测试入口
            normalImage = "c_34.png",
            text = TR("测试入口"),
            fontSize = Adapter.FontSize(22),
            textColor = cc.c3b(255, 0, 0),
            clickAction = function()
                -- self:addChild(require("Bag.GodIndiaBagLayer").new({}))
                
            end,
        })
    end

    local tempWidth = ui.getImageSize("sy_21.png").width
    local posYStart = (Adapter.SafeBottom or 0) + 200 * (Adapter.SafeScaleY or Adapter.AutoScaleY)
    for index, btnInfo in pairs(leftBtnInfos) do
        local btnSize = ui.getImageSize(btnInfo.normalImage)
        posYStart = posYStart + (btnSize.height / 2)* Adapter.MinScale
        --
        btnInfo.scale = Adapter.MinScale
        btnInfo.anchorPoint = cc.p(0.5, 0.5)
        btnInfo.position = cc.p((Adapter.SafeLeft or 0) + (btnSize.width / 2 + 30) * Adapter.MinScale, posYStart)
        local pButton = ui.newButton(btnInfo)
        self.mLeftLayer:addChild(pButton)

        if btnInfo.effect then
            btnInfo.effect(pButton)
        end

        if btnInfo.muduleId then
            -- 添加到模块入口按钮列表中
            local btnKey = btnInfo.btnKey or btnInfo.muduleId
            self.mModuleButtonList[btnKey] = pButton
            if btnInfo.btnKey and not self.mModuleButtonList[btnInfo.muduleId] then
            self.mModuleButtonList[btnInfo.muduleId] = pButton
            end
            -- 创建弹泡泡控件
            self:createRedDot(btnInfo.muduleId, pButton:getExtendNode(), cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
        end

        btnSize.height = math.max(120, btnSize.height)
        posYStart = posYStart + (btnSize.height / 2 + 5)* Adapter.MinScale
    end
end

-- 创建底部layer
function HomeScene:createBottomLayer()
    -- 待展开的功能按钮
    local bottomBtnInfos = {
        {   -- 出战
            normalImage = "sy_88.png",
            muduleId = ModuleSub.eBattle,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            noDelayEffect = function(button)
                -- 当玩家等级小于20级并且玩家体力大于5点时，都需要显示手指
                local playerInfo = NetworkResData:getPlayerInfo()

                -- 背景层
                button:getExtendNode():setLocalZOrder(-6)
                button:getExtendNode2():setLocalZOrder(1)
                button:getExtendNode2():setPosition(61, 56)

--                local bkimage = cc.Sprite:createWithSpriteFrameName("sy_87.png")
--                -- bkimage:setPosition(cc.p(64, 53))
--                button:getExtendNode():addChild(bkimage)

                -- 后层特效
                local backEffect = ui.newEffect({
                    parent = button:getExtendNode(),
                    effectName = "effect_ui_zhujiemian_shendaomen",
                    animation = "daquan",
                    position = cc.p(-3, 3),
                    loop = true,    -- 是否循环显示
                    endRelease = true
                })
                -- 前层特效
                local frontEffect = ui.newEffect({
                    parent = button:getExtendNode2() ,
                    effectName = "effect_ui_zhujiemian_shendaomen",
                    animation = "animation",
                    position = cc.p(5, -28),
                    loop = true,    -- 是否循环显示
                    endRelease = true
                })

                if playerInfo.Lv < 20 and not (GuideMng and GuideMng.isAllSkipped and GuideMng:isAllSkipped()) then
                    self.mBattleShowzhiNode = cc.Node:create()
                    button:getExtendNode2():addChild(self.mBattleShowzhiNode)

                    ui.newEffect({
                        parent = self.mBattleShowzhiNode,
                        effectName = "effect_ui_dianjitishi",
                        animation = "tidian",
                        -- position = cc.p(61, 56),
                        loop = true,    -- 是否循环显示
                        endRelease = true
                    })

                    ui.newEffect({
                        parent = self.mBattleShowzhiNode,
                        effectName = "effect_ui_dianjitishi",
                        animation = "shouzhi",
                        -- position = cc.p(61, 56),
                        loop = true,    -- 是否循环显示
                        endRelease = true
                    })

                    self.mBattleShowzhiNode:setVisible(not self.mNeedGuide)
                    self.mBattleShowzhiNode:setRotation(180)
                end

                -- 添加文字
                local titleImage = cc.Sprite:createWithSpriteFrameName("sy_89.png")
                titleImage:setPosition(cc.p(4, -36))
                button:getExtendNode2():addChild(titleImage)

            end,
            clickAction = function()
                print("按下出战按钮")
                self:clickBattleBtn()
            end,
        },
        {   -- 系统
            normalImage = "sy_49.png",
            muduleId = ModuleSub.eEmail,   --由于没有系统的模块Id, 并且系统按钮上没有新手引导，并且只有里面的邮件涉及小红点，所以借用邮件的模块Id
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("System.SystemLayer").new(function()
                    self:removeModalLayer()
                    self:refreshPage()
                end)
                self:addChild(self.mModalLayer)
                print("按下菜单按钮")
            end,
        },

        {   -- 寻玉
            normalImage = "sy_90.png",
            muduleId = ModuleSub.ePracticeExplore,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下寻玉")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeExplore)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 1632 or eventId == 1871 then-- 箭头指向大厅的“寻玉”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                game.replaceScene(require("Practice.XunYuScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },

        {   -- 工会
            normalImage = "sy_26.png",
            muduleId = ModuleSub.eGuild,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下工会按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGuild)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 229 then-- 箭头指向大厅的“公会”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                -- 显示申请页面
                local function applyGuild()
                    self:addChild(require("Guild.GuildApplyLayer").new())
                end

                -- 进入公会主界面
                local function enterGuildHome()
                    game.replaceScene(require("Guild.GuildHomeScene").new(), "CCTransitionShrinkGrow", 0.2)
                end

                -- IsEnterGuild:(1:加入公会 2:自己退出公会 3:被踢出公会 4:公会解散)
                if not NetworkResData:getGuildInfo().IsEnterGuild then  -- 是否加入公会状态未改变
                    if NetworkResData:getPlayerInfo().GuildId == EMPTY_ENTITY_ID then
                        applyGuild()
                    else
                        enterGuildHome()
                    end
                elseif NetworkResData:getGuildInfo().IsEnterGuild == 1 then
                    -- 初次加入公会(可能PlayerInfo.GuildId为空)
                    enterGuildHome()
                elseif NetworkResData:getGuildInfo().IsEnterGuild == 2 then
                    -- 清除公会缓存数据(包括IsEnterGuild)
                    NetworkResData:clearGuildInfo()
                    NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID
                    applyGuild()
                elseif NetworkResData:getGuildInfo().IsEnterGuild == 3 then
                    -- 清除公会Id
                    NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID
                    -- 提示被踢出公会 然后显示公会申请页面
                    local layer = require("Common.MessageBoxLayer").new{
                        title   = TR("提示"),
                        bgImage = "c_43.png",
                        closeBtnImage = "",
                        content = TR("您被管理员移出公会"),
                        middleBtnTitle = TR("诅咒TA"),
                        middleBtnCallback = function(box)
                            -- 清除公会缓存数据(包括IsEnterGuild)
                            NetworkResData:clearGuildInfo()
                            applyGuild()

                            box:removeFromParent(true)
                        end,
                    }
                    self:addChild(layer)
                elseif NetworkResData:getGuildInfo().IsEnterGuild == 4 then
                    -- 清除公会Id
                    NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID

                    local GuildFunc = require("Guild.GuildCommonFunc")
                    -- 如果自己是会长不提示
                    if GuildFunc.isHavePowerByJob(1) == true then
                        NetworkResData:clearGuildInfo()
                        applyGuild()
                    else
                        local function btnOKClicked(box)
                            -- 清除公会缓存数据(包括IsEnterGuild)
                            NetworkResData:clearGuildInfo()
                            applyGuild()

                            box:removeFromParent(true)
                        end

                        -- 会长名字
                        local gCache = NetworkResData:getGuildInfo()
                        local leaderName = (type(gCache) == "table" and type(gCache.GuildInfo) == "table" and gCache.GuildInfo.LeaderName) or TR("会长")
                        -- 提示公会解散 然后显示公会申请页面
                        local layer = require("Common.MessageBoxLayer").new{
                            title   = TR("提示"),
                            bgImage = "c_43.png",
                            closeBtnImage = "",
                            rightBtnTitle = TR("诅咒TA"),
                            rightBtnCallback = btnOKClicked,
                            leftBtnTitle = TR("确定"),
                            leftBtnCallback = btnOKClicked,
                            DIYUiCallback = function ( layer, bgSprite, bgSize )
                                local lineSprite = cc.Sprite:create("rw_10.png")
                                lineSprite:setPosition(bgSize.width / 2, 305)
                                bgSprite:addChild(lineSprite)

                                local sprite = cc.Sprite:create("bb_5.png")
                                sprite:setPosition(bgSize.width / 2, 120)
                                sprite:setScaleX(5.0)
                                sprite:setScaleY(3.7)
                                sprite:setAnchorPoint(cc.p(0.5, 0))
                                bgSprite:addChild(sprite)

                                local content = string.format(TR("%s会长%s %s %s解散了你所在的公会，请大家自谋出路吧~"),
                                    ColorList.white, ColorList.pink, leaderName or " ", ColorList.white)
                                local tempLabel = ui.newLabel{
                                    text = content,
                                    size = 24,
                                    outlineColor = nil,
                                    color = ColorList.ccBlack,
                                    align = ui.TEXT_ALIGN_LEFT,
                                    valign = ui.TEXT_VALIGN_TOP ,
                                    dimensions = cc.size(bgSize.width * 0.7, bgSize.height)
                                }
                                tempLabel:setAnchorPoint(cc.p(0, 1))
                                tempLabel:setPosition(70, 280)
                                bgSprite:addChild(tempLabel)
                            end
                        }
                        self:addChild(layer)
                    end
                else    -- 公会有时点击无反应
                    -- 清除公会缓存数据(包括IsEnterGuild)
                    NetworkResData:clearGuildInfo()
                    enterGuildHome()
                end
            end,
        },
        {   -- 背包
            normalImage = "sy_28.png",
            muduleId = ModuleSub.eBag,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                game.replaceScene(require("Bag.BagScene").new(), "CCTransitionShrinkGrow", 0.2);
            end,
        },
        {   -- 队伍
            normalImage = "sy_41.png",
            muduleId = ModuleSub.eFormation,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                local eventId
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    eventId = GuideMng:getGuideEventID(otherGuideId)
                end

                if eventId and eventId ~= 0 then
                    local block = require("Guide.GuideLayer").new({})
                    self:addChild(block)
                    performWithDelay(block, function()
                        block:removeFromParent()
                    end, 0.7)
                end

                local tempParams = {
                    isMyself        = true,
                    initViewRightPage = eventId == 185 and FormationRightPageType.eEquipment or nil,
                    onCloseCallback = function()
                        self:removeModalLayer()
                        -- 纠正跟该页面相关的引导步骤
                        self:correctGuideEventId()
                        self:executeGuide()
                        self:refreshPage()
                    end
                }

                local function callFormation()
                    self:removeModalLayer()
                    require("Formation.PlayerFormationLayer")

                    -- 如果不在新手引导内并且主角不可以突破时，需要检测是否需要检测是否有更优装备可以上阵
                    if not GuideMng:haveGuide() and not CalcPrefData:slotHeroCanStep() then
                        local preferEquip = NetworkResData:havePreferableEquip()  -- 如果有卡槽有最优装备没有上阵，则需跳转到对应卡槽的装备字段
                        if preferEquip then
                            tempParams.initViewSlot = preferEquip.slotId
                            tempParams.initViewRightPage = FormationRightPageType.eEquipment
                        else
                            -- 如果妖果模块已开启，需要判断卡槽是否有妖果未上阵
                            if NetworkResData:moduleIsOpenInServer(ModuleSub.eNewWraith) and NetworkResData:modulePlayerIsOpen(ModuleSub.eNewWraith) then
                                local havePref, slotId = CalcPrefData:havePrefNewWraith()  -- 判断卡槽是否有新妖灵未上阵
                                if havePref then
                                    tempParams.initViewSlot = slotId
                                    tempParams.initViewRightPage = FormationRightPageType.eNewWraith
                                end
                            end
                        end
                    end

                    self.mModalLayer = require("Formation.MyFormationLayer").new(tempParams)
                    self.mModalLayer:setPosition(cc.p(0, 0))
                    self:addChild(self.mModalLayer)
                end
                --- 新手引导逻辑
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 107 -- 箭头大厅的“队伍”按钮
                        or eventId == 129 -- 精灵引导指向召唤模块
                        or eventId == 133 -- 箭头指向“队伍”按钮
                        or eventId == 1183 then -- 箭头指向“人物”
                    self:nextStep(eventId)
                else -- 非主引导
                    local otherGuideId = GuideMng:getOtherGuideId()
                    if otherGuideId then
                        eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                        if eventId == 164 -- 上阵装备 箭头指向“队伍”图标
                                or eventId == 1641 then -- 给予玩家武器
                            requestGetStepCountReward(otherGuideId, 1641, callFormation)
                            return
                        elseif eventId == 1902 -- 上阵第四个武将 箭头指向“队伍”图标
                                or eventId == 183 then-- 上阵宝物 箭头指向队伍按钮
                            self:nextStep(eventId, otherGuideId)
                        elseif eventId == 312 -- 妖灵引导->点击队伍
                            or eventId == 313 then -- 妖灵引导->赠送一个妖灵
                            -- 选中第一个卡槽
                            tempParams.initViewSlot = 1
                            requestGetStepCountReward(otherGuideId, 313, callFormation)
                            return
                        end
                    end
                end
                --- 新手引导逻辑结束
                callFormation()
            end,
        },
    }
    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGodDomain)
    if isOpen then
        local needOpen, ret = NetworkResData:modulePlayerIsOpen(ModuleSub.eGodDomain)
        if needOpen then
            table.insert(bottomBtnInfos,{
                normalImage = "sy_152.png",
                muduleId    = ModuleSub.eGodDomain,
                clickAction = function()
                    local godDomainScene = require("GodDomain.GodDomainStartScene").new()
                    game.replaceScene(godDomainScene)
                end
            })
        end
    end

    local expBgSize = ui.getImageSize("sy_44.png")
    -- 经验进度条
    local function calcExpTotalForLv(lv)
        local n = tonumber(lv) or 0
        local item = n > 0 and PlayerLvRelation.items[n] or nil
        if item and item.EXPTotal ~= nil then
            return item.EXPTotal
        end
        if n >= 120 then
            local k = n - 120
            return 750104864 + 26489904 * k + 235728 * k * (k + 1)
        end
        return nil
    end
    local function setExpProgress(progBar)
        local player = NetworkResData:getPlayerInfo() or {}
        local pLv = tonumber(player.Lv) or 1
        local currLvExpTotal = calcExpTotalForLv(pLv)
        local nextLvExpTotal = calcExpTotalForLv(pLv + 1)
        if not currLvExpTotal or not nextLvExpTotal then
            currLvExpTotal, nextLvExpTotal = 0, 100
        end
        local maxVal = math.max(1, nextLvExpTotal - currLvExpTotal)
        local curVal = math.max(0, math.min(maxVal, (player.EXP or 0) - currLvExpTotal))
        progBar:setMaxValue(maxVal)
        progBar:setCurrValue(curVal)
    end

    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeBottom = Adapter.SafeBottom or 0
    local expScale = Adapter.MinScale
    local expHeight = 19
    if display and display.isIOSNative and safeBottom > 0 then
        -- Fill cleanly down to y=0 while lifting bottom buttons flush above iOS auto-hidden Home bar (zero gap)
        expHeight = math.max(19, math.min(safeBottom / math.max(0.01, expScale), 26))
    end
    local expProgressBar = require("Common.ProgressBar").new({
        bgImage     = "sy_44.png",
        barImage    = "sy_29.png",
        contentSize = cc.size(display.width / expScale, expHeight),
        currValue   = 0,
        maxValue    = 100,
        barType     = ProgressBarType.eHorizontal,
        needLabel   = true
    })
    -- Thanh EXP sát đáy toàn màn hình (không phóng to chiều cao theo FullScaleX); nút menu ngồi sát ngay trên mép thanh EXP
    local expBarY = expHeight * 0.5 * expScale
    expProgressBar:setPosition(cc.p(0, expBarY))
    expProgressBar:setAnchorPoint(cc.p(0, 0.5))
    expProgressBar:setScale(expScale)
    self.mBottomLayer:addChild(expProgressBar)
    setExpProgress(expProgressBar)
    Notification:registerAutoObserver(expProgressBar, setExpProgress, {EventsName.eEXP, EventsName.eLv})

    -- 经验标识
    local tempSprite = cc.Sprite:create("sy_40.png")
    tempSprite:setScale(expScale)
    tempSprite:setPosition(cc.p(safeLeft, math.max(2, (expHeight - 15) * 0.5) * expScale))
    tempSprite:setAnchorPoint(cc.p(0, 0))
    self.mBottomLayer:addChild(tempSprite)
    self._inuExpBarTop = expHeight * expScale

--    -- 出战按钮的大小
--    local battleBtnSize = ui.getImageSize("sy_26.png")
    -- 底部按钮
    local posXStart = safeRight - 5 * expScale
    for index = 1, #bottomBtnInfos do
    local btnInfo = bottomBtnInfos[index]
        local isInGuide = false

        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
        if eventId then
            if eventId == 1632 and btnInfo.muduleId == ModuleSub.ePracticeExplore then
                -- 寻玉引导中不创建
                isInGuide = true
            elseif eventId == 229 and btnInfo.muduleId == ModuleSub.eGuild then
                -- 公会引导中不创建
                isInGuide = true
            end
        end

        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(btnInfo.muduleId)
        if not isOpen or isInGuide then
            -- 不创建
        else
            print(btnInfo.normalImage)
            local btnSize = ui.getImageSize(btnInfo.normalImage, btnInfo.textureResType, btnInfo.texturePlist)
            posXStart = posXStart - (btnSize.width / 2)* Adapter.MinScale
            --
            local btnY = self._inuExpBarTop + (btnSize.height / 2) * Adapter.MinScale
            btnInfo.scale = Adapter.MinScale
            btnInfo.anchorPoint = cc.p(0.5, 0.5)
            btnInfo.position = cc.p(posXStart, btnY)
            local pButton = ui.newButton(btnInfo)
            self:setHudNodeBasePos(pButton, posXStart, btnY)
            self.mBottomLayer:addChild(pButton)

            table.insert(self.mBottomBtnList, pButton)

            -- 添加动画效果(优化页面的加载速度，动画需要延迟加载)
            if btnInfo.effect ~= nil then
                table.insert(self.mEffectInfoList, {createFunc = btnInfo.effect, parent = pButton, hadCreate = false})
                -- buttonInfo.effect(pButton)
            end
            if btnInfo.noDelayEffect ~= nil then
                btnInfo.noDelayEffect(pButton)
            end

            if btnInfo.muduleId then
                -- 添加到模块入口按钮列表中
                self.mModuleButtonList[btnInfo.muduleId] = pButton
                -- 创建弹泡泡控件
                self:createRedDot(btnInfo.muduleId,pButton:getExtendNode2(),cc.p(btnSize.width / 2 - 10, btnSize.height / 2 - 10))
            end

            posXStart = posXStart - (btnSize.width / 2 + 5) * Adapter.MinScale
        end

    end
    self:applyUiIconScale()
end

-- Lưu metadata HUD trong bảng yếu của HomeScene (không ghi trường lạ trực tiếp lên raw C++ userdata trên Axmol iOS/Android)
function HomeScene:getHudNodeMeta(node)
    if not node then return nil end
    if not self._inuNodeMeta then
        self._inuNodeMeta = setmetatable({}, { __mode = "k" })
    end
    local meta = self._inuNodeMeta[node]
    if not meta then
        meta = {}
        self._inuNodeMeta[node] = meta
    end
    return meta
end

function HomeScene:setHudNodeBasePos(node, x, y)
    local meta = self:getHudNodeMeta(node)
    if meta then
        meta.basePos = { x = x, y = y }
    end
end

-- Áp dụng tức thì tỷ lệ kích thước + khoảng cách icon HUD sát nhau theo góc màn hình (Nhỏ 85% / Chuẩn 100% / Lớn 112%)
function HomeScene:applyUiIconScale()
    local uiScale = 1.0
    if LocalData and type(LocalData.getUiIconScale) == "function" then
        uiScale = tonumber(LocalData:getUiIconScale()) or 1.0
    end
    local expBarTop = self._inuExpBarTop or (22 * Adapter.MinScale)
    local safeRightAnchor = Adapter.SafeRight or display.width
    local safeTopAnchor = Adapter.SafeTop or display.height
    local groups = {
        { list = self.mTopBtnList,    ax = safeRightAnchor, ay = safeTopAnchor },
        { list = self.mRightBtnList,  ax = safeRightAnchor, ay = safeTopAnchor },
        { list = self.mBottomBtnList, ax = safeRightAnchor, ay = expBarTop },
    }
    for _, grp in ipairs(groups) do
        local list = grp.list
        if type(list) == "table" then
            for _, btn in ipairs(list) do
                if btn and not tolua.isnull(btn) and type(btn.getScale) == "function" and type(btn.setScale) == "function" then
                    local meta = self:getHudNodeMeta(btn)
                    if meta and not meta.isContainer then
                        if not meta.baseUiScale then
                            meta.baseUiScale = btn:getScale()
                        end
                        btn:setScale(meta.baseUiScale * uiScale)
                        if not meta.basePos and type(btn.getPosition) == "function" then
                            local px, py = btn:getPosition()
                            if px and py then
                                meta.basePos = { x = px, y = py }
                            end
                        end
                        if meta.basePos and type(btn.setPosition) == "function" then
                            local nx = grp.ax + (meta.basePos.x - grp.ax) * uiScale
                            local ny = grp.ay + (meta.basePos.y - grp.ay) * uiScale
                            btn:setPosition(nx, ny)
                        end
                    end
                end
            end
        end
    end
    if self._inuPlayerInfoCard and not tolua.isnull(self._inuPlayerInfoCard) then
        local card = self._inuPlayerInfoCard
        local meta = self:getHudNodeMeta(card)
        if meta then
            if not meta.baseUiScale then
                meta.baseUiScale = card:getScale()
            end
            card:setScale(meta.baseUiScale * uiScale)
            if meta.basePos then
                local safeLeft = Adapter.SafeLeft or 0
                local safeTop = Adapter.SafeTop or display.height
                local nx = safeLeft + (meta.basePos.x - safeLeft) * uiScale
                local ny = safeTop + (meta.basePos.y - safeTop) * uiScale
                card:setPosition(nx, ny)
            end
        end
    end
end

-- Chuyển đổi giao diện Ngày / Đêm ngay lập tức khi đổi trong Cài Đặt
function HomeScene:refreshDayNightNow()
    local lastNightMode = self.mIsNightMode
    self.mIsNightMode = NetworkResData:getTimeIsNight()
    if self.mIsNightMode ~= lastNightMode then
        self:refreshCacheTextureList()
        self:createParallaxChild()
    end
end

-- 创建右侧layer
function HomeScene:createRightLayer()
    if self.mRightLayer and not tolua.isnull(self.mRightLayer) then
        self.mRightLayer:removeAllChildren()
    end
    self.mRightBtnList = {}
    -- 待展开的功能按钮
    local rightBtnInfos = {
        {   -- 每日任务
            normalImage = "sy_33.png",
            muduleId = ModuleSub.eDaliyTask,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下每日任务按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDaliyTask)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 226 then -- 箭头指向大厅的“每日任务”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
                self:removeModalLayer()
                self.mModalLayer = require("Task.DailyTasksLayer").new({onCloseCallback = function()
                    self:removeModalLayer()
                    self:refreshPage()

                    -- 纠正跟该页面相关的引导步骤
                    self:correctGuideEventId()
                    self:executeGuide()
                end})
                self:addChild(self.mModalLayer)
            end,
        },

        {   -- 神秘商店
            normalImage = "sy_36.png",
            muduleId = ModuleSub.eMysteryShop,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下神秘商店按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eMysteryShop)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Store.MysticalStoreScene").new(), "CCTransitionShrinkGrow", 0.2)
            end,
        },
        {   -- 商城
            normalImage = "sy_43.png",
            muduleId = ModuleSub.eStore,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下商城按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eStore)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 195 then -- 箭头指向“商城”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                game.replaceScene(require("Store.StoreScene").new(), "CCTransitionShrinkGrow", 0.2)
            end,
        },

    }
    local currentGoods = NetworkResData:getPropsList(true, false)
    for i,v in pairs(currentGoods or {}) do
        if v.Status then
            table.insert(rightBtnInfos,{
                normalImage = "sy_122.png",
                muduleId = ModuleSub.eDaiJinJuan,
                clickAction = function()
                    self:addChild(require("System/LiQuanLayer").new())
                    print("按下礼券按钮")
                end})
            break
        end
    end
    --获取功能列表
    require("Config.FunctionOpenModel")
    local openList = FunctionOpenModel.items
    local player = NetworkResData:getPlayerInfo()

    self.mTempValue = nil
    for lv, item in pairs(openList) do
        if lv > player.Lv then
            if self.mTempValue and self.mTempValue[1] then
                if lv < self.mTempValue[1].openLv then
                    self.mTempValue = item
                end
            else
                self.mTempValue = item
            end
        end
    end

    -- Helper: check if frame exists in homeNaviBtn.plist without calling unsafe FileUtils:getValueMapFromFile (Axmol 2.x compat)
    local function isHomeNaviPlistFrame(picName)
        if not picName or picName == "" then return false end
        local frameKey = picName .. ".png"
        local sfc = cc and cc.SpriteFrameCache and cc.SpriteFrameCache:getInstance()
        if sfc then
            local ok1, sf1 = pcall(sfc.getSpriteFrame, sfc, frameKey)
            if ok1 and sf1 then return true end
            pcall(sfc.addSpriteFrames, sfc, "homeNaviBtn.plist")
            local ok2, sf2 = pcall(sfc.getSpriteFrame, sfc, frameKey)
            if ok2 and sf2 then return true end
        end
        local fu = cc and cc.FileUtils and cc.FileUtils:getInstance()
        if fu and type(fu.getValueMapFromFile) == "function" then
            local ok, spriteFrame = pcall(fu.getValueMapFromFile, fu, "homeNaviBtn.plist")
            if ok and type(spriteFrame) == "table" and type(spriteFrame["frames"]) == "table" and spriteFrame["frames"][frameKey] then
                return true
            end
        end
        return false
    end

    --开放功能的图片是否是纹理
    local isTexture = false
    if self.mTempValue and self.mTempValue[1] and self.mTempValue[1].pic and self.mTempValue[1].pic ~= "" then
        isTexture = isHomeNaviPlistFrame(self.mTempValue[1].pic)
    end
         --下一级需要开放的功能
     local nextButonInfor = {
         normalImage = self.mTempValue and self.mTempValue[1].pic ~="" and self.mTempValue[1].pic..".png" or "yj_2.png",
         muduleId = nextFunctionmodule,
         isNextFucBtn = true,
         textureResType = isTexture == true and ccui.TextureResType.plistType or nil,
         texturePlist = isTexture == true  and cacheTextureList.naviBtnImg.plistFileDay or nil,
         clickAction = function()
             local messageBox = require("Common.MessageBoxLayer").new({
                 bgImage = "c_43.png",
                 closeBtnImage = "c_15.png",
                 title = TR("新功能开放"),
                 color4B = cc.c4b(0, 0, 0, 120),
                 DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
                 --提示语
                     local tishiyu = ui.newLabel{
                         text = string.format(TR("{06ff00}%d{ffffff}级开放"), self.mTempValue[1].openLv),
                         size = 24,
                         needOutLine = true,
                         font = _FONT_PANGWA,
                     }
                     tishiyu:setPosition(cc.p(msgBoxBgSize.width * 0.5, msgBoxBgSize.height * 0.72))
                     msgBoxBgSprite:addChild(tishiyu)

                     local position
                     if #self.mTempValue == 1 then
                         position = cc.p(msgBoxBgSize.width * 0.34, msgBoxBgSize.height * 0.3)
                     else
                         position = cc.p(msgBoxBgSize.width * 0.1, msgBoxBgSize.height * 0.3)
                     end

                     --功能
                     local tempListView = ccui.ListView:create()
                     tempListView:setContentSize(cc.size(msgBoxBgSize.width * 0.8, msgBoxBgSize.width * 0.4))
                     tempListView:setPosition(position)
                     tempListView:setDirection(ccui.ScrollViewDir.horizontal)
                     tempListView:setTouchEnabled(#self.mTempValue > 2)
                     tempListView:setBounceEnabled(true)
                     msgBoxBgSprite:addChild(tempListView)

                     for index, item in pairs(self.mTempValue) do
                         local cellSize = cc.size(230, msgBoxBgSize.width * 0.4)
                         local cell = ccui.Layout:create()
                         cell:setContentSize(cellSize)

                         if item.pic and item.pic ~= "" then
                             local isTexture = isHomeNaviPlistFrame(item.pic)

                             local button =ui.newButton({
                                 normalImage =  item.pic..".png" or "yj_2.png",
                                 muduleId = item.aliasId,
                                 textureResType = isTexture == true and ccui.TextureResType.plistType or nil,
                                 texturePlist = isTexture == true  and cacheTextureList.naviBtnImg.plistFileDay or nil,
                                 clickAction = function()

                                 end
                             })
                             button:setPosition(cc.p(100, 130))
                             button:setTouchEnabled(false)
                             cell:addChild(button)
                         end

                         tempListView:pushBackCustomItem(cell)
                     end

                     --说明
                     local posy =  msgBoxBgSize.height * 0.37
                     for i = 1,#self.mTempValue do

                         local name = ui.newLabel{
                             text = self.mTempValue[i].name..": ",
                             size = 20,
                             needOutLine = true,
                             font = _FONT_PANGWA,
                         }
                         name:setAnchorPoint(cc.p(0, 1))
                         msgBoxBgSprite:addChild(name)
                         name:setColor(ColorList.ccGold)
                         name:setPosition(cc.p(msgBoxBgSize.width * 0.12,posy))

                         local tempLable = ui.newLabel{
                             text = self.mTempValue[i].des,
                             size = 20,
                             font = _FONT_DEFAULT,
                         }
                         tempLable:setMaxLineWidth(msgBoxBgSize.width * 0.77 - name:getContentSize().width)

                         local tempSize = tempLable:getContentSize()
                         tempLable:setPosition(cc.p(msgBoxBgSize.width * 0.12+ name:getContentSize().width, posy - 2))
                         tempLable:setAnchorPoint(cc.p(0,1))
                         tempLable:setColor(ColorList.ccBlack)
                         msgBoxBgSprite:addChild(tempLable)

                         posy = posy - tempSize.height
                     end
                 end

             })
             self:addChild(messageBox)
         end,
     }

    if self.mTempValue then
        table.insert(rightBtnInfos, nextButonInfor)
    end


    local tempWidth = ui.getImageSize("sy_33.png", ccui.TextureResType.plistType, "homeNaviBtn.plist").width * 0.9
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDaliyTask)
    if not isOpen then
        tempWidth = ui.getImageSize("sy_43.png", ccui.TextureResType.plistType, "homeNaviBtn.plist").width * 0.9
    end

    local posYStart = (Adapter.SafeTop or display.height) - 5 * Adapter.MinScale
    local posXStart = (Adapter.SafeRight or display.width) - (tempWidth / 2 + 5) * Adapter.MinScale
    for index, btnInfo in pairs(rightBtnInfos) do

        local isInGuide = false

        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
        if eventId then
            if  eventId == 226 and btnInfo.muduleId == ModuleSub.eDaliyTask then
                -- 每日任务中引导不创建
                isInGuide = true
            end
        end

        local isOpen, retInfo
        if btnInfo.muduleId == ModuleSub.eBaseVoucher or btnInfo.isNextFucBtn then
            isOpen = true
        else
            isOpen, retInfo = NetworkResData:modulePlayerIsOpen(btnInfo.muduleId)
            if isOpen and btnInfo.muduleId and not NetworkResData:moduleIsOpenInServer(btnInfo.muduleId) then
                isOpen = false
            end
        end
        if not isOpen or isInGuide  then

        else
            local btnSize = ui.getImageSize(btnInfo.normalImage, btnInfo.textureResType, btnInfo.texturePlist)
            btnSize.width = btnSize.width * 0.9
            btnSize.height = btnSize.height * 0.9

            local effectiveW = btnSize.width
            if btnInfo.isNextFucBtn then
                local nextBanner = ui.getImageSize("sy_100.png")
                if nextBanner and nextBanner.width then
                    effectiveW = math.max(effectiveW, nextBanner.width * 0.9)
                end
            end
            posXStart = (Adapter.SafeRight or display.width) - (effectiveW / 2 + 5) * Adapter.MinScale

            if #self.mRightBtnList == 0 and btnInfo.muduleId ~= ModuleSub.eDaliyTask then
                posYStart = posYStart - (btnSize.height / 2 + 4 ) * Adapter.MinScale
            else
                posYStart = posYStart - (btnSize.height / 2 ) * Adapter.MinScale
            end

            btnInfo.scale = Adapter.MinScale * 0.9
            btnInfo.anchorPoint = cc.p(0.5, 0.5)
            btnInfo.position = cc.p(posXStart, posYStart)

            local pButton
            if btnInfo.isNextFucBtn == true then
                pButton = cc.Node:create()
                pButton:setPosition(cc.p(posXStart, posYStart))
                self:setHudNodeBasePos(pButton, posXStart, posYStart)
                self.mRightLayer:addChild(pButton)

                if btnSize.width > 100 then
                    btnInfo.scale = 85 / btnSize.width * Adapter.MinScale * 0.9
                else
                    btnInfo.scale = Adapter.MinScale * 0.9
                end
                btnInfo.position = cc.p(0, 0)
                local button = ui.newButton(btnInfo)
                pButton:addChild(button)

                local tempSprite = cc.Sprite:create("sy_100.png")
                if tempSprite then
                    tempSprite:setScale(0.9 * Adapter.MinScale)
                    tempSprite:setAnchorPoint(cc.p(0.5, 1))
                    tempSprite:setPosition(cc.p(0, -5 - btnInfo.scale * btnSize.height * 0.5))
                    pButton:addChild(tempSprite)

                    --提示语
                    local tishiyu = ui.newLabel{
                        text = string.format(TR("{06ff00}%d{f5c535}级开放"),self.mTempValue[1].openLv),
                        size = 20,
                        needOutLine = true,
                        font = _FONT_PANGWA,
                    }
                    tishiyu:setPosition(cc.p(110, 15))
                    tishiyu:setAnchorPoint(cc.p(1,0.5))
                    tempSprite:addChild(tishiyu)

                    --特效
                    local func
                    func = function()
                        local effect = ui.newEffect({
                            parent = tempSprite,
                            animation = "guang",
                            effectName = "effect_ui_dengjikaifang",
                            position = cc.p(60, 15),
                            loop = false,    -- 是否循环显示
                            endRelease = true,
                            completeListener = function()
                                local effect = ui.newEffect({
                                    parent = tempSprite,
                                    animation = "zi",
                                    effectName = "effect_ui_dengjikaifang",
                                    position = cc.p(75, 15),
                                    loop = false,    -- 是否循环显示
                                    endRelease = true,
                                    completeListener = func
                                })

                            end
                        })
                    end
                    pcall(func)
                end

            else
                pButton = ui.newButton(btnInfo)
                self:setHudNodeBasePos(pButton, posXStart, posYStart)
                self.mRightLayer:addChild(pButton)
            end
            table.insert(self.mRightBtnList, pButton)

            if btnInfo.muduleId and not btnInfo.isNextFucBtn then
                -- 添加到模块入口按钮列表中
                self.mModuleButtonList[btnInfo.muduleId] = pButton

                -- 创建弹泡泡控件
                self:createRedDot(btnInfo.muduleId, pButton:getExtendNode2(), cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
            end

            posYStart = posYStart - (btnSize.height / 2 + 5) * Adapter.MinScale
        end

    end
    self:applyUiIconScale()
end

-- 创建顶部layer
function HomeScene:createTopLayer()

    self.mTopLayer:removeAllChildren()
    self.mTopBtnList = {}
    if self.mModuleButtonList and self.mTopBtnInfos then
    for _, oldInfo in pairs(self.mTopBtnInfos) do
    if oldInfo.btnKey then self.mModuleButtonList[oldInfo.btnKey] = nil end
    if oldInfo.muduleId then self.mModuleButtonList[oldInfo.muduleId] = nil end
    end
    end
    local player = NetworkResData:getPlayerInfo()


    local isShowFirstCharge = true
    if  player.IfCharge == 1 and player.IsZhiZunFirstCharge == 0 then
        isShowFirstCharge = false
    end
    self.mTopBtnInfos = {
        -- 排行榜
        {
            normalImage = "sy_116.png",
            muduleId = ModuleSub.eLeaderBoard,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                game.replaceScene(require("Home.RankScene").new())
            end,
        },
        -- 首冲豪礼
        {
            normalImage = isShowFirstCharge == false and "sy_99.png" or "sy_39.png",
            muduleId = isShowFirstCharge == false and ModuleSub.eCharge or ModuleSub.eFirstRecharge,
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                if  isShowFirstCharge == true then
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eFirstRecharge)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end
                    userClickedFirstRecharge = true
                    self:removeModalLayer()
                    self.mModalLayer = require("Home.FirstRechargeLayer").new(function()
                        self:removeModalLayer()
                        self:createTopLayer()
                        self:refreshPage()
                    end)
                    self:addChild(self.mModalLayer)
                else
                    game.replaceScene(require("Store.RechargeScene").new(), "CCTransitionShrinkGrow", 0.2);
                end
            end,
        },
        {
            normalImage = "sy_25.png",
            muduleId = ModuleSub.eExtraActivity, -- 精彩活动
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eExtraActivity)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("ExtraActivity.ExtraActivityScene").new(),"CCTransitionShrinkGrow", 0.3)
            --local layer = require("ExtraActivity.ExtraActivityLayer").new()
            --self:addChild(layer)
            end,
        },  -- 精彩活动
        {
            normalImage = "sy_23.png",
            muduleId = ModuleSub.eSuccessReward,  -- 开服礼包
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                -------------- 新手引导 --------------
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)

                if eventId and eventId == 322 then
                    self:nextStep(eventId)
                end
                -------------------------------------------------

                self:removeModalLayer()
                self.mModalLayer = require("OpenActivity.SuccessTargetLayer").new({onCloseCallback = function()
                    --self:removeModalLayer()
                    self:refreshPage()
                    -- 创建页面上部控件
                    self:createTopLayer()
                end})
                self:addChild(self.mModalLayer)
            end,
        },  -- 七日大奖和成就奖励
--        {
--            normalImage = "sy_97.png",
--            muduleId = ModuleSub.eMonthSign,-- 月签到
--            textureResType = ccui.TextureResType.plistType,
--            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
--            clickAction = function(pSender, touchEventType)
--                self:removeModalLayer()
--                self.mModalLayer = require("Home.MonthlySignLayer").new({
--                    onCloseCallback = function()
--                        self:removeModalLayer()
--                        self:refreshPage()
--                    end
--                })
--                self:addChild(self.mModalLayer)
--            end,
--        },  -- 月签到
        {
            normalImage = "sy_32.png",
            muduleId = ModuleSub.eRewardCenter,-- 领奖中心
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function(pSender, touchEventType)
                self:removeModalLayer()
                self.mModalLayer = require("Home.RewardCenterLayer").new(function()
                    self:removeModalLayer()
                    self:refreshPage()
                end)
                self:addChild(self.mModalLayer)
            end,
        },  -- 领奖中心
        {
            normalImage = "sy_147.png",
            muduleId = ModuleSub.eTimedRecruit, -- 限时活动
            clickAction = function()
                self:removeModalLayer()
                local layer = require("TimedActivity.LimittedTimedRecruitLayer").new()
                self.mModalLayer = layer
                self:addChild(self.mModalLayer)
            end,
        },
        {
            normalImage = "sy_81.png",
            muduleId = ModuleSub.eTimedActivity, -- 限时活动
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                game.replaceScene(require("TimedActivity.TimedActivityScene").new(),"CCTransitionShrinkGrow", 0.2 )
            end,
        },  -- 限时活动
        {
            normalImage = player.ActivityPic ~= "" and player.ActivityPic or "sy_107.png",
            activityName = player.ActivityName,
            muduleId = ModuleSub.eCommonHoliday, --通用活动
            clickAction = function()
                game.replaceScene(require("TimedActivity.CommonHolidayScene").new(),"CCTransitionShrinkGrow", 0.2 )
            end,
        },
        -- 通用活动
        {
            normalImage = "sy_107.png",
            muduleId = ModuleSub.eFestivalActivity, -- 节日活动
            clickAction = function()
                game.replaceScene(require("TimedActivity.FestivalActivityScene").new(),"CCTransitionShrinkGrow", 0.2 )
            end,
        },
        -- 节日活动
        {
            normalImage = "sy_82.png",
            muduleId = ModuleSub.eTrader,  -- 限时商店
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                print("按下限时商店按钮")
                game.replaceScene(require("Store.LimitStoreScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },  -- 限时商店
        {
            normalImage = "sy_91.png",
            muduleId = ModuleSub.eTimedCriticalTasks, -- 限时任务
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                self:addChild(require("Task.TimedTaskListLayer").new({
                    onCloseCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent(true)
                    end
                }))
            end,
        },  -- 限时任务
        {
            normalImage = "sy_56.png",
            muduleId = ModuleSub.eOnlineReward,  -- 在线奖励
            textureResType = ccui.TextureResType.plistType,
            texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
            clickAction = function()
                if type(onlineRewardInfo) ~= "table" or onlineRewardInfo.CooledTime == nil then
                    return
                end
                local tempCount = onlineRewardInfo.CooledTime - NetworkResData:getCurrentTime()
                if tempCount <= 0 then   -- 表示该次领奖时间已到，可以领取了
                    print("self:requestDrawOnlineReward()")
                    self:requestDrawOnlineReward()
                else
                    local rewardList = type(onlineRewardInfo.ResourceList) == "table" and onlineRewardInfo.ResourceList or {}
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        closeBtnImage = "c_15.png",
                        title = TR("在线奖励预览"),
                        color4B = cc.c4b(0, 0, 0, 120),
                        DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
                        -- 提示信息
                            local tempLabel = ui.newLabel{
                                text = string.format(TR("在线%d分钟奖励"), tonumber(onlineRewardInfo.NeedReachedNum) or 0),
                                size = 24,
                                outlineColor = nil,
                                color = ColorList.ccBlack
                            }
                            tempLabel:setPosition(cc.p(msgBoxBgSize.width / 2, msgBoxBgSize.height * 0.7))
                            msgBoxBgSprite:addChild(tempLabel)

                            -- 确定按钮
                            local confirmButton = ui.newButton({
                                normalImage = "c_7.png",
                                text = TR("确定"),
                                fontSize = 24,
                                textColor = ColorList.ccBtnText,
                                outlineColor = ColorList.ccOutline,
                                outlineSize = 2,
                                clickAction = function() target:removeFromParent() end,
                            })
                            confirmButton:setPosition(cc.p(msgBoxBgSize.width / 2, msgBoxBgSize.height * 0.25))
                            msgBoxBgSprite:addChild(confirmButton)

                            -- 奖励列表, 如果小于5个则不需要使用listview
                            local tempCount = #rewardList
                            if tempCount < 5 then
                                local starPosY = msgBoxBgSize.height * 0.5
                                local startPosX = msgBoxBgSize.width / 2 - (tempCount - 1) / 2 * 120
                                for index, item in pairs(rewardList) do
                                    local tempRow = math.floor((index - 1) / 4)-- 所在行
                                    local tempCol = math.mod(index - 1, 4)-- 所在列
                                    local tempPosX = startPosX + tempCol * 120
                                    local tempPosY = starPosY - tempRow * 120

                                    local tempCard = createCardNode({
                                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                                        modelId = item.ModelId,  -- 模型Id
                                        num = item.Count, -- 资源数量
                                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                                        isTouch = true, --是否可点击
                                    })
                                    tempCard:setPosition(cc.p(tempPosX, tempPosY))
                                    msgBoxBgSprite:addChild(tempCard)
                                end
                            else
                                local tempListView = ccui.ListView:create()
                                tempListView:setContentSize(cc.size(msgBoxBgSize.width * 0.85, 180))
                                tempListView:setPosition(cc.p(msgBoxBgSize.width * 0.075, msgBoxBgSize.height * 0.3))
                                tempListView:setDirection(ccui.ScrollViewDir.horizontal)
                                tempListView:setTouchEnabled(true)
                                tempListView:setBounceEnabled(true)
                                msgBoxBgSprite:addChild(tempListView)

                                for index, item in pairs(onlineRewardInfo.ResourceList) do
                                    local cellSize = cc.size(120, 180)
                                    local cell = ccui.Layout:create()
                                    cell:setContentSize(cellSize)

                                    local tempCard = createCardNode({
                                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                                        modelId = item.ModelId,  -- 模型Id
                                        num = item.Count, -- 资源数量
                                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                                        isTouch = true, --是否可点击
                                    })
                                    local tempSize = tempCard:getContentSize()
                                    tempCard:setPosition(cc.p(tempSize.width / 2, 90))
                                    cell:addChild(tempCard)
                                    tempListView:pushBackCustomItem(cell)
                                end
                            end
                        end,
                    })
                    self:addChild(messageBox)
                end
            end
        },  
        -- 组队副本邀请信息
        {
            normalImage = "zdfb_16.png",
            muduleId = ModuleSub.eTeambattleInvite,
            clickAction = function()
                self:removeModalLayer()
                LoadingWait:begin(self)
                HttpRequest("TeambattleInfo","GetInviteInfo", {}, function(event)
                    LoadingWait:ends()
                    if tolua.isnull(self) then return end
                    if not event or event.Status ~= 0 or type(event.Value) ~= "table" or not event.Value.InviteInfo then
                        return
                    end
                    NetworkResData:setSpecificRed(ModuleSub.eTeambattleInvite, 0)
                    self.mModalLayer = require("InstanceZones.TeamInviteLayer").new(event.Value.InviteInfo)
                    self:addChild(self.mModalLayer)
                end)
            end,
        },
        -- "限时赏金"
        {
            normalImage = "sy_117.png",
            muduleId = ModuleSub.eTimeLimitTheBounty,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("TimedActivity.LimitthebountyLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        }, -- "限时秒杀"
        {
            normalImage = "sy_118.png",
            muduleId = ModuleSub.eTimeSpike,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("TimedActivity.TimeSpikeLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        }, --"秒杀王"
        {
            normalImage = "sy_123.png",
            muduleId = ModuleSub.eMiaoSha,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("TimedActivity.TimeSpikeKingLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        },
        {--"杀殿宝藏"
            normalImage = "sy_131.png",
            muduleId = ModuleSub.eShaDianBaoZang,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("TimedActivity.ShaDianBaoZangLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        },
        -- 跨服红包
        {
            normalImage = "sy_121.png",
            muduleId = ModuleSub.eRandomRedBag,
            clickAction = function()
                local layer = require("Home.RandomRedBagLayer").new()
                self:addChild(layer)
            end,
        },
        -- 拍卖行
        {
            normalImage = "sy_124.png",
            muduleId = ModuleSub.eAuction,
            clickAction = function()
                local layer = require("Guild.GuildAuctionLayer").new()
                self:addChild(layer)
            end,
        },
        -- 老手新服活动
        {
            normalImage = "sy_127.png",
            muduleId = ModuleSub.eOldPlayerNewService,
            clickAction = function()
                local layer = require("OlderUserActivity.OlderNewServerLayer").new()
                self:addChild(layer)
            end,
        },
        --老友回归
        {
            normalImage = "sy_126.png",
            muduleId = ModuleSub.eOldPlayerOldService,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("OlderUserActivity.OldUserComeBackLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        },
        --遗迹夺宝
        {
            normalImage = "sy_128.png",
            muduleId = ModuleSub.eYiYuanDuoBao,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer = require("TimedActivity.YiJiDuoBaoLayer").new({
                    returnCallback = function(layer)
                        self:refreshPage()
                        layer:removeFromParent()
                    end,
                })
                self:addChild(self.mModalLayer)
            end,
        },
        --开服战力比拼
        {
            normalImage = "sy_129.png",
            muduleId = ModuleSub.eOpenContest,
            clickAction = function()
                local layer = require("OpenActivity.OpenSeriveCompetitionLayer").new()
                self:addChild(layer)
            end,
        },
        --十万元宝
        {
            normalImage = "sy_141.png",
            muduleId = ModuleSub.eShiWanYuanBao,
            clickAction = function()
                local layer = require("Home.ShiWanDiamond").new()
                self:addChild(layer)
            end,
        },
        --微信活动
        {
            normalImage = "sy_142.png",
            muduleId = ModuleSub.eWechatFollow,
            clickAction = function()
                game.replaceScene(require("OpenActivity.CareWeiXinRedBagLayer").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        --微信红包
        {
            normalImage = "sy_143.png",
            muduleId = ModuleSub.eWechatGiftBag,
            clickAction = function()
                game.replaceScene(require("OpenActivity.FapRedBagLayer").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        --普天同庆
        {
            normalImage = "sy_144.png",
            muduleId = ModuleSub.eCelebrate,
            clickAction = function()
                self:removeModalLayer()
                self.mModalLayer  = require("Home.GetCelebrateLayer").new()
                self:addChild(self.mModalLayer)
            end,
        },
        -- 贵宾邮件
        {
            normalImage = "sy_145.png",
            muduleId = ModuleSub.eVipMail,
            clickAction = function()
                self.mModalLayer = require("Email.EmailListLayer").new({})
                self:addChild(self.mModalLayer)
            end,
        },
        -- 神域邀请
        {
            normalImage = "zdfb_16.png",
            muduleId = ModuleSub.eGoddoMainInvite,
            clickAction = function(pSender)
                self:removeModalLayer()

                local tempInviteInfo = NetworkResData:getInvitedInfo()
                if not tempInviteInfo or not next(tempInviteInfo) then
                    NetworkResData:setSpecificRed(ModuleSub.eGoddoMainInvite, 0)
                    self:refreshPage()
                    return
                end

                LoadingWait:begin(self)
                HttpRequest("GodDomainTeam","GetInviteInfo", {tempInviteInfo}, function(retVal)
                    LoadingWait:ends()
                    if retVal and retVal.Status == 0 then
                        NetworkResData:setSpecificRed(ModuleSub.eGoddoMainInvite, 0)

                        self:setTopBtnAttr()

                        self.mModalLayer = require("GodDomain.GodDomainTeamInvitedLayer").new(retVal.Value)
                        self:addChild(self.mModalLayer)
                    end
                end)
            end,
        },
        -- 宠物组队狩猎邀请信息
        {
            normalImage = "zdfb_16.png",
            muduleId    = ModuleSub.eTeamhuntInvite,
            clickAction = function()
                self:removeModalLayer()

                LoadingWait:begin(self)
                HttpRequest("TeamhuntInfo","GetInviteInfo", {}, function(event)
                    LoadingWait:ends()
                    if tolua.isnull(self) then return end
                    if not event or event.Status ~= 0 or type(event.Value) ~= "table" or not event.Value.InviteInfo then
                        return
                    end
                    NetworkResData:setSpecificRed(ModuleSub.eTeamhuntInvite, 0)
                    self.mModalLayer = require("Pet.PetTeamHuntJoinLayer").new(event.Value.InviteInfo)
                    self:addChild(self.mModalLayer)
                end)
            end,
        },
        -- 超级月卡
        {
            normalImage = "sy_158.png",
            muduleId    = ModuleSub.eMonthCard,
            clickAction = function(pSender)
                self:saveMonthCardInfos()
                game.replaceScene(require("Store.RechargeScene").new(nil, ModuleSub.eMonthCard30))
            end,
        },
        -- 大富翁
        {
            normalImage = "sy_167.png",
            muduleId    = ModuleSub.eTheMillionaire,
            clickAction = function(pSender)
                game.replaceScene(require("TimedActivity.DafuWengScene").new())
            end,
        },
        -- 活跃回馈
        {
            normalImage = "sy_171.png",
            muduleId    = ModuleSub.eActiveFeedback,
            clickAction = function(pSender)
                self:removeModalLayer()

                self.mModalLayer = require("Home.ActiveFeedbackLayer").new()
                self:addChild(self.mModalLayer)
            end,
        },
        -- 防沉迷
        {
            normalImage = "sy_168.png",
            muduleId    = ModuleSub.eAntiAddiction,
            clickAction = function ( ... )
                self:removeModalLayer()

                self.mModalLayer = require("Home.AntiAddictionLayer").new()
                self:addChild(self.mModalLayer)
            end
        },
        --秘境
        {
            normalImage = "ldzd_25.png",
            muduleId    = ModuleSub.eUncharted,
            clickAction = function ()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eUncharted)
                if not isOpen then
                    ui.showFlashView({parent = nil, text = retInfo.openMessage})
                    return
                end

                local slotInfos = NetworkResData:getFormationInfo(true).SlotInfos

                if (#slotInfos<6) then
                    ui.showFlashView({parent = nil, text = TR("必须上阵6人才能参与秘境争霸")})
                    return
                end

                for k, v in ipairs(slotInfos) do
                    if v.HeroId == EMPTY_ENTITY_ID then
                        ui.showFlashView({parent = nil, text = TR("必须上阵6人才能参与秘境争霸")})
                        return
                    end
                end

                LoadingWait:begin(self)
                HttpRequest("Uncharted", "GetInfo", {}, function( response )
                    LoadingWait:ends()
                    if tolua.isnull(self) then return end
                    if response and response.Status == 0 then
                        game.replaceScene(require("Uncharted.UnchartedTerritoryMainScene").new({pageInfo = response.Value}), "CCtransitionCrossFade", 0.15)
                    end        
                end)
            end
        },
        -- 新积分排行
        {
            normalImage = "xssj_20.png",
            muduleId    = ModuleSub.eIntegralRanking,
            clickAction = function ()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eIntegralRanking)
                if not isOpen then
                    ui.showFlashView({parent = nil, text = retInfo.openMessage})
                    return
                end

                game.replaceScene(require("TimedActivity.IntegralRankingScene").new(), "CCtransitionCrossFade", 0.15)
            end
        },
        -- 活动预告
        {
            normalImage = "sy_202.png",
            muduleId    = ModuleSub.eActivityTrailer,
            clickAction = function ()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eActivityTrailer)
                if not isOpen then
                    ui.showFlashView({parent = nil, text = retInfo.openMessage})
                    return
                end

                self:addChild(require("System.SystemAnnounceLayer").new({}))
            end
        },
        --客服系统
        {
            normalImage = "sy_200.png",
            muduleId    = ModuleSub.eCustomer,
            clickAction = function ()
                LoadingWait:begin()
                HttpRequest("Customer", "GetInfo", {}, function(retVal)
                    LoadingWait:ends()
                    if retVal and retVal.Status == 0 then
                        IPlatform:getInstance():openUrl(retVal.Value.Link or "")
                    end
                end)
            end
        },
    }

    -- Hỗ trợ hiển thị đồng thời nhiều sự kiện KM Tướng (ModuleSub.eTimedRecruit = 9300)
    do
        local activityInfoAll = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
        local recruitList = activityInfoAll[ModuleSub.eTimedRecruit]
        if type(recruitList) == "table" and #recruitList > 0 then
            local sortedRecruit = {}
            for _, rv in ipairs(recruitList) do
                table.insert(sortedRecruit, rv)
            end
            table.sort(sortedRecruit, function(a, b)
                local xa = tonumber(a.Xssx) or 999
                local xb = tonumber(b.Xssx) or 999
                if xa ~= xb then return xa < xb end
                local ea = (a.ExtraInfo and tonumber(a.ExtraInfo.ActivityEnumId)) or tonumber(a.ActivityId) or 0
                local eb = (b.ExtraInfo and tonumber(b.ExtraInfo.ActivityEnumId)) or tonumber(b.ActivityId) or 0
                return ea < eb
            end)

            local badgeMap = { [81] = "A", [82] = "B", [83] = "D", [84] = "I", [85] = "S", [86] = "N" }
            local expanded = {}
            for _, info in ipairs(self.mTopBtnInfos) do
                if info.muduleId == ModuleSub.eTimedRecruit then
                    local seenEnum = {}
                    for rIdx, rv in ipairs(sortedRecruit) do
                        local enumId = (rv.ExtraInfo and tonumber(rv.ExtraInfo.ActivityEnumId)) or tonumber(rv.ActivityId) or 81
                        if not seenEnum[enumId] then
                            seenEnum[enumId] = true
                            local m = TimedRecruitModel and TimedRecruitModel.items and TimedRecruitModel.items[enumId]
                            local pic = m and m.btnPic
                            local img = (pic and pic ~= "") and (pic .. ".png") or "sy_147.png"
                            local capturedEnumId = enumId
                            local capturedItem = rv
                            table.insert(expanded, {
                                normalImage = img,
                                muduleId = ModuleSub.eTimedRecruit,
                                btnKey = "eTimedRecruit_" .. tostring(enumId),
                                recruitEnumId = enumId,
                                recruitBadge = (#sortedRecruit > 1 or not pic or pic == "") and badgeMap[enumId] or nil,
                                clickAction = function()
                                    self:removeModalLayer()
                                    local layer = require("TimedActivity.LimittedTimedRecruitLayer").new({
                                        activityEnumId = capturedEnumId,
                                        activityItem = capturedItem,
                                    })
                                    self.mModalLayer = layer
                                    self:addChild(self.mModalLayer)
                                end,
                            })
                        end
                    end
                else
                    table.insert(expanded, info)
                end
            end
            self.mTopBtnInfos = expanded
        end
    end

    for index, btnInfo in pairs(self.mTopBtnInfos) do
        local isInGuide = false

        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)

        if eventId then
            -- 七日大奖
            if eventId == 322 and btnInfo.muduleId and btnInfo.muduleId == ModuleSub.eSuccessReward then
                isInGuide = true
            end
        end

        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(btnInfo.muduleId)
        if  (not isOpen or isInGuide) then
            -- 不创建
        else
            --限时神将需要根据不同的activityID来使用不同的图标
            if btnInfo.muduleId == ModuleSub.eTimedRecruit then
                local enumId = btnInfo.recruitEnumId
                if not enumId then
                local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
                local _,v = next(activityInfo[ModuleSub.eTimedRecruit] or {})
                enumId = v and v.ExtraInfo and v.ExtraInfo.ActivityEnumId
                end
                if enumId then
                local m = TimedRecruitModel.items[enumId]
                local pic = m and m.btnPic
                if pic and pic ~= "" then
                btnInfo.normalImage = pic..".png"
                else
                btnInfo.normalImage = "sy_147.png"
                end
                end
            end

            local pButton
            local btnSize = ui.getImageSize(btnInfo.normalImage, btnInfo.textureResType, btnInfo.texturePlist)
            btnSize.width = btnSize.width * 0.9
            btnSize.height = btnSize.height * 0.9

            local effectiveW = btnSize.width
            if btnInfo.isNextFucBtn then
                local nextBanner = ui.getImageSize("sy_100.png")
                if nextBanner and nextBanner.width then
                    effectiveW = math.max(effectiveW, nextBanner.width * 0.9)
                end
            end
            posXStart = (Adapter.SafeRight or display.width) - (effectiveW / 2 + 5) * Adapter.MinScale

            btnInfo.scale = Adapter.MinScale * 0.9
            btnInfo.anchorPoint = cc.p(0.5, 0.5)
            pButton = ui.newButton(btnInfo)
            self.mTopLayer:addChild(pButton)

if btnInfo.recruitBadge then
local tagLabel = ui.newLabel({
text = tostring(btnInfo.recruitBadge),
font = _FONT_PANGWA,
size = 22,
color = ColorList.ccGold,
needOutLine = true,
})
tagLabel:setPosition(cc.p(pButton:getContentSize().width - 14, pButton:getContentSize().height - 14))
pButton:addChild(tagLabel, 5)
end

            --通用活动增加名字
            if btnInfo.activityName then
                local avtivityName = ui.newLabel({
                    text = btnInfo.activityName,
                    font = _FONT_PANGWA,
                    size = 25,
                    color = ColorList.ccOranger,
                    needOutLine = true
                })
                pButton:addChild(avtivityName)
                avtivityName:setPosition(cc.p(pButton:getContentSize().width * 0.5, 15))
            end

            if btnInfo.muduleId then
                -- 添加到模块入口按钮列表中
                local btnKey = btnInfo.btnKey or btnInfo.muduleId
                self.mModuleButtonList[btnKey] = pButton
                if btnInfo.btnKey and not self.mModuleButtonList[btnInfo.muduleId] then
                self.mModuleButtonList[btnInfo.muduleId] = pButton
end

                if btnInfo.muduleId == ModuleSub.eTrader then -- 创建显示限时商店倒计时的label
                    self.mTraderTimeLabel = ui.newLabel({
                        text = "",
                        font = _FONT_DEFAULT,
                        size = 24,
                        color = ColorList.ccGold,
                        needShadow = true,                  -- 是否需要阴影
                        align = ui.TEXT_ALIGN_CENTER,
                        valign = ui.TEXT_VALIGN_CENTER,
                        dimensions = cc.size(150, 40),
                    })
                    pButton:getExtendNode2():addChild(self.mTraderTimeLabel)
                elseif btnInfo.muduleId == ModuleSub.eTimedActivity then  -- 添加高亮特效
                    -- 添加遮罩效果
                    local clip1 = ui.showMaskEffect({
                        parent = pButton:getExtendNode2(),
                        maskSprite = "sy_81_zhezhao.png",
                        lightSprite = "sy_81_guang.png",
                        fromPos = cc.p(-41, 10),
                        toPos = cc.p(40, 10),
                        time = 47/30,
                    })
                    clip1:setPosition(0, -2)

                    local effect = ui.newEffect({
                        parent = pButton:getExtendNode2(),
                        effectName = "ui_xianshihuodong",
                        position = cc.p(0, -32),
                        loop = true,
                        speed = 1,
                    })
                    -- 创建弹泡泡控件
                    self:createRedDot(btnInfo.muduleId, pButton:getExtendNode2(), cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
                elseif btnInfo.muduleId == ModuleSub.eOnlineReward then -- 在线奖励需要倒计时
                    self.mOnlineRewardBtn = pButton
                    -- 创建倒计时
                    self.mOnlineRewardLabel = ui.newLabel({
                        text = TR("领奖倒计时"),
                        font = _FONT_DEFAULT,
                        size = 24,
                        color = ColorList.ccGold,
                        needShadow = true,                  -- 是否需要阴影
                        align = ui.TEXT_ALIGN_CENTER,
                        valign = ui.TEXT_VALIGN_CENTER,
                        dimensions = cc.size(150, 0),
                    })
                    pButton:getExtendNode2():addChild(self.mOnlineRewardLabel)
                --
                elseif btnInfo.muduleId == ModuleSub.eFirstRecharge then -- 首冲豪礼
                    local tempSize = pButton:getContentSize()
                    local cirSprite = cc.Sprite:create("ef_quan.png")
                    cirSprite:setBlendFunc(0x302, 0x1)
                    pButton:getExtendNode():addChild(cirSprite)
                    local actionBy = cc.RotateBy:create(2, 360)
                    cirSprite:runAction(cc.RepeatForever:create(actionBy))
                    self:createRedDot(btnInfo.muduleId, pButton:getExtendNode2(), cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
                elseif btnInfo.muduleId == ModuleSub.eYiYuanDuoBao then -- 一元夺宝需要倒计时
                    self.mYiYuanDuoBaoBtn = pButton
                    -- 创建倒计时
                    self.mYiYuanDuoBaoLabel = ui.newLabel({
                        text = TR(""),
                        font = _FONT_DEFAULT,
                        size = 24,
                        color = ColorList.ccGold,
                        needShadow = true,                  -- 是否需要阴影
                        align = ui.TEXT_ALIGN_CENTER,
                        valign = ui.TEXT_VALIGN_CENTER,
                        dimensions = cc.size(150, 40),
                    })
                    pButton:getExtendNode2():addChild(self.mYiYuanDuoBaoLabel)
                elseif btnInfo.muduleId ~= nextFunctionmodule then
                    -- 创建弹泡泡控件 (KM Tướng có chữ D/B/A/S/I/N ở góc trên phải nên đặt chấm đỏ ở góc trên trái cho rõ)
                    local dotPos = (btnInfo.muduleId == ModuleSub.eTimedRecruit and btnInfo.recruitBadge)
                        and cc.p(-btnSize.width/2 + 14, btnSize.height/2 - 10)
                        or cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10)
                    self:createRedDot(btnInfo.muduleId, pButton:getExtendNode2(), dotPos)
                end
            end
        end
    end

    self:setTopBtnAttr()

    --主界面邀请信息注册
    Notification:registerAutoObserver(self.mTopLayer,function()
        local Infor = NetworkResData:getCelebrateInfor()
        if #Infor == 1 then
            self:setTopBtnAttr()
        end
    end, {EventsName.eCelebrate})
-- Tự động cập nhật thanh sự kiện & tính năng ngay khi Admin thay đổi mà không cần đăng xuất
Notification:registerAutoObserver(self.mTopLayer, function()
if self._pendingLiveTopRefresh then return end
self._pendingLiveTopRefresh = true
local function doRefresh()
self._pendingLiveTopRefresh = false
if not tolua.isnull(self) and not tolua.isnull(self.mTopLayer) then
self:createTopLayer()
if self.createRightLayer then
self:createRightLayer()
end
end
end
if performWithDelay then
performWithDelay(self, doRefresh, 0.05)
else
doRefresh()
end
end, {"EVENT_LIVE_ADMIN_SYNC"})


    --主界面邀请信息注册
    Notification:registerAutoObserver(self.mTopLayer, function(node, data)
        self:setTopBtnAttr() 
    end, {EventsName.eTeambattleInvite})

    -- 神域邀请按钮
    Notification:registerAutoObserver(self.mTopLayer, function(node, data)
        self:setTopBtnAttr()
    end, {EventsName.eGoddoMainInvite})

    -- 宠物组队狩猎
    Notification:registerAutoObserver(self.mTopLayer, function ( node, data )
        self:setTopBtnAttr()
    end, {EventsName.ePetTeamHuntInvite})
end

-- 设置顶部控件的位置等属性
function HomeScene:setTopBtnAttr()
    if not self.mTopBtnInfos then
        return
    end
    if self.mEffectLayer then
        return
    end

    local tempSize = ui.getImageSize("sy_33.png", ccui.TextureResType.plistType, "homeNaviBtn.plist")
    tempSize.width = tempSize.width * 0.9
    tempSize.height = tempSize.height * 0.9

    local safeRightTop = Adapter.SafeRight or display.width
    local tempPosX = safeRightTop - (tempSize.width + 9) * Adapter.MinScale
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDaliyTask)
    if not isOpen then
        local tempSize = ui.getImageSize("sy_43.png", ccui.TextureResType.plistType, "homeNaviBtn.plist")
        tempSize.width = tempSize.width * 0.9
        tempSize.height = tempSize.height * 0.9
        tempPosX = safeRightTop - (tempSize.width + 9) * Adapter.MinScale
    end

    local needVisibleCount = 0 -- 需要显示按钮的个数
    self.mTopBtnList = {}

    for index = 1, #self.mTopBtnInfos do

        local btnInfo = self.mTopBtnInfos[index]
        local tempBtn = self.mModuleButtonList[btnInfo.btnKey or btnInfo.muduleId]

        if tempBtn then
            -- 判断该按钮是否需要显示，首先判断该模块服务器是否已开启，
            local needVisible = NetworkResData:moduleIsOpenInServer(btnInfo.muduleId)
            -- 检查需要通过小红点来判断是否需要显示的模块
            if needVisible then
                if btnInfo.muduleId == ModuleSub.eRewardCenter  -- 领奖中心
                    or btnInfo.muduleId == ModuleSub.eTrader -- 限时商店
                    or btnInfo.muduleId == ModuleSub.eTeambattleInvite -- 组队副本
                    or btnInfo.muduleId == ModuleSub.eTimedCriticalTasks  -- 限时任务
                    or btnInfo.muduleId == ModuleSub.eTimeSpike    -- "限时秒杀"
                    or btnInfo.muduleId == ModuleSub.eMiaoSha  --秒杀王
                    or btnInfo.muduleId == ModuleSub.eTimeLimitTheBounty -- "限时赏金"
                    or btnInfo.muduleId == ModuleSub.eOldPlayerOldService  --老友回归奖励
                    or btnInfo.muduleId == ModuleSub.eOldPlayerNewService --  老手新服
                    or btnInfo.muduleId == ModuleSub.eRandomRedBag   -- 跨服红包
                    or btnInfo.muduleId == ModuleSub.eShaDianBaoZang -- 神域组队--杀殿宝藏
                    or btnInfo.muduleId == ModuleSub.eGoddoMainInvite -- 神域组队
                    or btnInfo.muduleId == ModuleSub.eTeamhuntInvite  then--宠物组队狩猎 
                    
                    local tempCount = 0
                    if btnInfo.muduleId == ModuleSub.eShaDianBaoZang then
                        tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eShaDianBaoZangXianShi)
                    elseif btnInfo.muduleId == ModuleSub.eMiaoSha then
                        tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eMiaoShaXianShi)
                    else
                        tempCount = NetworkResData:getRedDotInfoById(btnInfo.muduleId)
                    end
                    needVisible = tempCount == -1 or tempCount > 0
                elseif btnInfo.muduleId == ModuleSub.eFirstRecharge then -- 首冲按钮
                    local pInfo = NetworkResData:getPlayerInfo()
                    local tempCount = pInfo and pInfo.IsZhiZunFirstCharge -- 是否有小红点
                elseif btnInfo.muduleId == ModuleSub.eCelebrate then   --普天同庆信息
                     local celebrateInfo = NetworkResData:getCelebrateInfor()
                     needVisible = (#celebrateInfo > 0)
                end
            end

            -- 需要特殊判断的模块
            if needVisible then
                if  btnInfo.muduleId == ModuleSub.eTrader then -- 限时商店
                    local tempTime = (traderEndTime or 0) - NetworkResData:getCurrentTime()
                    needVisible = tempTime > 0 -- 判断倒计时
                end

                if  btnInfo.muduleId == ModuleSub.eOnlineReward then -- 在线奖励
                    tempBtn:stopAllActions()
                    self.mOnlineRewardAction = nil
                    needVisible = onlineRewardInfo and onlineRewardInfo.CooledTime and not self.mNeedGuide
                end

                if  btnInfo.muduleId == ModuleSub.eAuction then -- 拍卖行
                    --检测是否加入公会
                    needVisible = NetworkResData:getPlayerInfo(false).GuildName ~= "" and true or false
                end

                if btnInfo.muduleId == ModuleSub.eOpenContest then -- 开服比拼
                    if NetworkResData:getPlayerInfo(false).OpencontestState then
                        needVisible = (NetworkResData:getPlayerInfo(false).OpencontestState == 1)
                    else
                        needVisible = false
                    end
                end

                if  btnInfo.muduleId == ModuleSub.eYiYuanDuoBao then -- 一元夺宝
                    needVisible = (yiYuanDuoBaoInfo and NetworkResData:getCurrentTime() < yiYuanDuoBaoInfo.DrawEndTime and not self.mNeedGuide) or false
                end

                if btnInfo.muduleId == ModuleSub.eWechatGiftBag then
                    local redGagInfo = NetworkResData:getRedBagInfo()
                    local currentTime = NetworkResData:getCurrentTime()
                    if redGagInfo and (redGagInfo.WechatSelfEndTime < currentTime) and (redGagInfo.WechatWorldEndTime < currentTime) then
                        needVisible =  false
                    end
                end

                if btnInfo.muduleId == ModuleSub.eVipMail then
                    needVisible = ((NetworkResData:getPlayerInfo().SvipState or 0) > 0)
                end

                if btnInfo.muduleId == ModuleSub.eTimedRecruit then
                    local activityList = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
                    local activityInfo = activityList[ModuleSub.eTimedRecruit]
                    if not activityInfo or not next(activityInfo) then
                        needVisible = false
                        end
                        elseif btnInfo.muduleId == ModuleSub.eTimedActivity then
                        local activityList = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
                        local hasAny = false
                        for k, v in pairs(activityList) do
                        local kn = tonumber(k) or 0
                        if kn >= 4401 and kn <= 4499 and type(v) == "table" and next(v) then
                        hasAny = true
                        break
                        end
                        end
                        if not hasAny then
                        needVisible = false
                        end
                        elseif btnInfo.muduleId == ModuleSub.eFestivalActivity then
                        local activityList = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
                        local hasAny = false
                        local hasCommon64 = false
                        for k, v in pairs(activityList) do
                        local kn = tonumber(k) or 0
                        if kn >= 6301 and kn <= 6399 and type(v) == "table" and next(v) then
                        hasAny = true
                        elseif kn >= 6401 and kn <= 6499 and type(v) == "table" and next(v) then
                        hasCommon64 = true
                        end
                        end
                        if not hasAny or hasCommon64 then
                        needVisible = false
                    end
                        elseif btnInfo.muduleId == ModuleSub.eCommonHoliday then
                        local activityList = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
                        local hasAny = false
                        for k, v in pairs(activityList) do
                        local kn = tonumber(k) or 0
                        if kn >= 6401 and kn <= 6499 and type(v) == "table" and next(v) then
                        hasAny = true
                        break
                        end
                        end
                        if not hasAny then
                        needVisible = false
                    end
                end

                if btnInfo.muduleId == ModuleSub.eMonthCard then --超级月卡 
                    needVisible = self:isShowMonthCardIcon()
                end

                if btnInfo.muduleId == ModuleSub.eTheMillionaire then --大富翁 
                    needVisible = self:isShowTheMillionaire()
                end

                if btnInfo.muduleId == ModuleSub.eActiveFeedback then
                    needVisible = self:isShowActiveFeedback()
                end

                if btnInfo.muduleId == ModuleSub.eIntegralRanking then
                    needVisible = self:isShowIntegralRanking()
                end

                if btnInfo.muduleId == ModuleSub.eActivityTrailer
                    or btnInfo.muduleId == ModuleSub.eCustomer
                    or btnInfo.muduleId == ModuleSub.eWechatFollow
                    or btnInfo.muduleId == ModuleSub.eWechatGiftBag
                    or btnInfo.muduleId == ModuleSub.eVipMail
                    or btnInfo.muduleId == ModuleSub.eAntiAddiction then
                    -- Hide CN-only SDK/WeChat/QQ/Anti-Addiction icons on Web
                    needVisible = false
                end
            end
            tempBtn:setVisible(needVisible)

            if needVisible then

                --插入需要显示的
                table.insert(self.mTopBtnList, tempBtn)

                needVisibleCount = needVisibleCount + 1
                local btnSize = ui.getImageSize(btnInfo.normalImage, btnInfo.textureResType, btnInfo.texturePlist)
                btnSize.width = btnSize.width * 0.9
                btnSize.height = btnSize.height * 0.9

                local tempPosY = (Adapter.SafeTop or display.height) - btnSize.height * (0.6 + 1.1 * (math.ceil(needVisibleCount / 7) - 1)) * Adapter.MinScale
                local xDir = (math.ceil(needVisibleCount / 7) % 2 ~= 0) and -1 or 1

                tempPosX = tempPosX + xDir * (btnSize.width / 2) * Adapter.MinScale
                self:setHudNodeBasePos(tempBtn, tempPosX, tempPosY)
                tempBtn:setPosition(cc.p(tempPosX, tempPosY))
            
                tempPosX = tempPosX + xDir * (btnSize.width / 2) * Adapter.MinScale
                if needVisibleCount % 7 ~= 0 then
                    tempPosX = tempPosX + xDir * 5 * Adapter.MinScale
                end
            end
        end
    end
    self:applyUiIconScale()
end

-- 创建玩家信息
function HomeScene:createPlayerInfo()
    -- 玩家信息背景的大小
    local tempBgSize = ui.getImageSize("sy_46.png")
    -- 玩家信息的背景
    local tempBgSprite = cc.Sprite:create("sy_46.png")
    tempBgSprite:setScale(Adapter.MinScale)
    local pCardX = (Adapter.SafeLeft or 0) + 15 * Adapter.MinScale
    local pCardY = (Adapter.SafeTop or display.height) - 5 * Adapter.MinScale
    tempBgSprite:setPosition(cc.p(pCardX, pCardY))
    tempBgSprite:setAnchorPoint(cc.p(0, 1))
    self:setHudNodeBasePos(tempBgSprite, pCardX, pCardY)
    self._inuPlayerInfoCard = tempBgSprite
    self.mPlayerInfoLayer:addChild(tempBgSprite)
    self:applyUiIconScale()

    local player = NetworkResData:getPlayerInfo()

    -- 战斗力背景
    self.mFAPBgSprite = ccui.ImageView:create("sy_42.png")
    self.mFAPBgSprite:setPosition(cc.p(-15, -8))
    self.mFAPBgSprite:setAnchorPoint(cc.p(0, 0.5))
    tempBgSprite:addChild(self.mFAPBgSprite)

    -- 战斗力
    self.mFAPLabel = ui.newLabel({
        text        = NumberToBigUnit(playerLastFAP or player.FAP),
        font        = _FONT_TITLE,
        size        = 26,
        color       = ColorList.ccGold,
        needOutLine = true,                  -- 是否需要描边
        outlineColor = cc.c3b(150, 0, 0),
        align       = ui.TEXT_ALIGN_LEFT,
        valign      = ui.TEXT_VALIGN_CENTER,
        x           = 120,
        y           = 25,
    })
    self.mFAPLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mFAPBgSprite:addChild(self.mFAPLabel)
    Notification:registerAutoObserver(self.mFAPLabel, function()
        self:showFAPChangeEffect()
    end, {EventsName.eFAP})

    -- 玩家主角头像
    local headPos = cc.p(tempBgSize.width * 0.15, tempBgSize.height * 0.385)
    local playerHead = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = true, onClickCallback = function()
        self:removeModalLayer()
        self.mModalLayer = require("Home.RoleInforLayer").new(function()
            self:refreshPage()
        end)
        self:addChild(self.mModalLayer)
    end})
    playerHead:setHero({HeroModelId = player.HeadImageId or 0}, {}, false, nil, player.FashionModelId)
    playerHead:setPosition(headPos)
    tempBgSprite:addChild(playerHead)
    Notification:registerAutoObserver(playerHead, function()
        playerHead:setHero({HeroModelId = player.HeadImageId or 0}, {}, false, nil, player.FashionModelId)
    end, {EventsName.eHeadImageId, EventsName.eFashionModelId})

    local namePosX = tempBgSize.width * 0.32 -- 名字的x坐标
    local function getDisplayPlayerName()
        local curPlayer = (NetworkResData and NetworkResData.getPlayerInfo and NetworkResData:getPlayerInfo()) or player
        local raw = tostring((curPlayer and curPlayer.PlayerName) or "")
        local clean = raw
        if type(SanitizeUtmText) == "function" then
            clean = SanitizeUtmText(clean)
        end
        clean = string.gsub(clean, "{[%w_/%.%,%-%s]*}", "")
        clean = string.gsub(clean, "#%x%x%x%x%x%x", "")
        if string.gsub(clean, "[%s%c]+", "") == "" then
            local pidStr = tostring((curPlayer and curPlayer.PlayerId) or "")
            local suffix = #pidStr >= 4 and string.sub(pidStr, -4) or (pidStr ~= "" and pidStr or "0001")
            return "Chiến Binh " .. suffix
        end
        return clean
    end
    -- 角色名
    local playerNameLabel = ui.newLabel({
         text         = getDisplayPlayerName(),
         size         = 26,
         font         = _FONT_PANGWA,
         color        = ColorList.ccWhite,
         needOutLine  = true,                  -- 是否需要阴影
         noAutoFormat = true,
         align        = ui.TEXT_ALIGN_LEFT,
         valign       = ui.TEXT_VALIGN_TOP,
         x            = namePosX,
         y            = tempBgSize.height,
         dimensions   = cc.size(200, 35),
    })
    playerNameLabel:setAnchorPoint(cc.p(0, 1))
    tempBgSprite:addChild(playerNameLabel)
    Notification:registerAutoObserver(playerNameLabel, function()
        playerNameLabel:setString(getDisplayPlayerName())
    end, {EventsName.ePlayerName})

    -- VIP 等级
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
        -- VIP 图片
        local vipBgSprite = ui.newSprite(player.Vip >= SUPER_VIP_LEVEL and "sy_104.png" or "sy_103.png")
        vipBgSprite:setAnchorPoint(cc.p(1, 0.5))
        vipBgSprite:setPosition(cc.p(55, tempBgSize.height - 10))
        tempBgSprite:addChild(vipBgSprite)
        -- VIP label
        local vipLabel = ui.newLabel({
            text  = tostring((player.Vip >= SUPER_VIP_LEVEL) and (player.Vip - SUPER_VIP_LEVEL + 1) or player.Vip),
            size  = 21,
            font  = _FONT_PANGWA,
            color = ColorList.ccGold,
            x     = 53,
            y     = tempBgSize.height - 14,
        })
        vipLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(vipLabel)

        Notification:registerAutoObserver(vipLabel, function()
            local shareTextureCache = cc.Director:getInstance():getTextureCache()
            vipBgSprite:setTexture(shareTextureCache:addImage(player.Vip >= SUPER_VIP_LEVEL and "sy_104.png" or "sy_103.png"))
            vipLabel:setString(tostring((player.Vip >= SUPER_VIP_LEVEL) and (player.Vip - SUPER_VIP_LEVEL + 1) or player.Vip))
        end, {EventsName.eVip})
    end


    local VITPosY = tempBgSize.height * 0.6
    local VITPosX = tempBgSize.width * 0.36  -- 体力的x坐标
    -- 体力进度条
    local VITProgressBar = require("Common.ProgressBar").new({
        -- bgImage = "sy_52.png",
        barImage    = "sy_50.png",
        currValue   = player.VIT,
        maxValue    = VitConfig.items[1] and VitConfig.items[1].maxNum or 150,
        barType     = ProgressBarType.eHorizontal,
        needLabel   = true,
        font        = _FONT_PANGWA,
        needOutline = true,                  -- 是否需要阴影
    })
    VITProgressBar:setPosition(cc.p(VITPosX, VITPosY))
    VITProgressBar:setAnchorPoint(cc.p(0, 0.5))
    tempBgSprite:addChild(VITProgressBar)
    Notification:registerAutoObserver(VITProgressBar, function()
        VITProgressBar:setCurrValue(player.VIT)
    end, {EventsName.eVIT})

    local STAPosY = tempBgSize.height * 0.39
    -- 耐力进度条
    local STAProgressBar = require("Common.ProgressBar").new({
        -- bgImage = "sy_52.png",
        barImage    = "sy_51.png",
        currValue   = player.STA,
        maxValue    = player.STAMaxNum,
        barType     = ProgressBarType.eHorizontal,
        needLabel   = true,
        needOutline = true,                  -- 是否需要阴影
        font        = _FONT_PANGWA,
    })
    STAProgressBar:setPosition(cc.p(VITPosX, STAPosY))
    STAProgressBar:setAnchorPoint(cc.p(0, 0.5))
    tempBgSprite:addChild(STAProgressBar)
    Notification:registerAutoObserver(STAProgressBar, function()
        STAProgressBar:setMaxValue(player.STAMaxNum)
        STAProgressBar:setCurrValue(player.STA)
    end, {EventsName.eSTA})

    local diamondPosY = tempBgSize.height * 0.107
    -- 钻石
    local diamondLabel = ui.newLabel({
        text        = NumberToBigUnit(player.Diamond),
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,                  -- 是否需要阴影
        font        = _FONT_PANGWA,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_VALIGN_CENTER,
        x           = tempBgSize.width * 0.49,
        y           = diamondPosY,
        dimensions  = cc.size(150, 35),
    })
    tempBgSprite:addChild(diamondLabel)
    Notification:registerAutoObserver(diamondLabel, function()
        diamondLabel:setString(NumberToBigUnit(player.Diamond))
    end, {EventsName.eDiamond})

    -- 金币
    local goldLabel = ui.newLabel({
        text        = NumberToBigUnit(player.Gold),
        size        = 20,
        color       = ColorList.ccWhite,
        needOutLine = true,                  -- 是否需要阴影
        font        = _FONT_PANGWA,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_VALIGN_CENTER,
        x           = tempBgSize.width * 0.83,
        y           = diamondPosY,
        dimensions  = cc.size(150, 35),
    })
    tempBgSprite:addChild(goldLabel)
    Notification:registerAutoObserver(goldLabel, function()
        goldLabel:setString(NumberToBigUnit(player.Gold))
    end, {EventsName.eGold})

    -- 等级
    local tempSprite, lvLabel = ui.createLabelWithBg({
        bgFilename  = "sy_45.png",
        labelStr    = player.Lv,
        fontSize    = 22,
        color       = ColorList.ccGold,
        alignType   = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,                  -- 是否需要阴影
        font        = _FONT_PANGWA,
    })
    tempSprite:setAnchorPoint(cc.p(0, 0.5))
    tempSprite:setPosition(cc.p(0, diamondPosY))
    tempBgSprite:addChild(tempSprite)
    Notification:registerAutoObserver(lvLabel, function()
        lvLabel:setString(tostring(player.Lv))
    end, {EventsName.eLv})

    --我要变强
    self.mStrongButton = ui.newButton({
        normalImage = "null.png",
        size        = cc.size(100,100),
        clickAction = function()
            self:removeModalLayer()
            self.mModalLayer = require("Home.BecomeStrongLayer").new()
            self:addChild(self.mModalLayer)
        end
    })
    self.mFAPBgSprite:addChild(self.mStrongButton)
    self.mStrongButton:setPosition(cc.p(150 + self.mFAPLabel:getContentSize().width, 25))

    local tempSprite =cc.Sprite:create("dwdh_20.png")
    self.mStrongButton:addChild(tempSprite)
    tempSprite:setPosition(cc.p(50,50))
end

-- 刷新倒计时相关的按钮属性
function HomeScene:refreshTimeBtnAttr()
    local needSetTopBtnAttr = false
    if self.mOnlineRewardBtn then
        local oldVisible = self.mOnlineRewardBtn:isVisible()
        local newvisible = true

        if onlineRewardInfo and onlineRewardInfo.CooledTime and not self.mNeedGuide then
            local tempCount = onlineRewardInfo.CooledTime - NetworkResData:getCurrentTime()
            if tempCount <= 0 then   -- 表示该次领奖时间已到，可以领取了
                if not self.mOnlineRewardAction then
                    local array = {
                        cc.MoveBy:create(0.2, cc.p(0, 20)),
                        cc.MoveBy:create(0.3, cc.p(0, -20)),
                        cc.DelayTime:create(2),
                    }
                    self.mOnlineRewardAction = self.mOnlineRewardBtn:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                end
                self.mOnlineRewardLabel:setString(TR("可领取"))
            else
                if self.mOnlineRewardAction then
                    self.mOnlineRewardAction = nil
                    self.mOnlineRewardBtn:stopAllActions()
                    needSetTopBtnAttr = true
                end
                self.mOnlineRewardLabel:setString(formatTimeEx(tempCount))
            end
        else
            newvisible = false
        end

        -- 如果显示状态发生改变，需要重新设置顶部按钮的位置
        if newvisible ~= oldVisible then
            needSetTopBtnAttr = true
        end
    end

    -- 限时商店
    if self.mTraderTimeLabel and traderEndTime then
        local oldVisible = self.mModuleButtonList[ModuleSub.eTrader]:isVisible()
        local newvisible = true
        local tempCount = traderEndTime - NetworkResData:getCurrentTime()
        if tempCount > 0 then
            self.mTraderTimeLabel:setString(formatTimeEx(tempCount))
        else
            self.mTraderTimeLabel:setString("")
            newvisible = false
        end

        if newvisible ~= oldVisible then
            needSetTopBtnAttr = true
        end
    end

    --一元夺宝
    if self.mYiYuanDuoBaoBtn then
        local oldVisible = self.mYiYuanDuoBaoBtn:isVisible()
        local newvisible = true

        if yiYuanDuoBaoInfo and yiYuanDuoBaoInfo.EndTime and yiYuanDuoBaoInfo.DrawEndTime and not self.mNeedGuide then
            local tempCount = -1
            if NetworkResData:getCurrentTime() < yiYuanDuoBaoInfo.EndTime then
                tempCount = yiYuanDuoBaoInfo.EndTime - NetworkResData:getCurrentTime()
                self.mYiYuanDuoBaoLabel:setString(formatTimeEx(tempCount))
            elseif NetworkResData:getCurrentTime() < yiYuanDuoBaoInfo.DrawEndTime then
                tempCount = yiYuanDuoBaoInfo.DrawEndTime - NetworkResData:getCurrentTime()
                self.mYiYuanDuoBaoLabel:setString(formatTimeEx(tempCount))
            else
                newvisible = false
            end
            self.mYiYuanDuoBaoLabel:setVisible(tempCount >= 0)
        else
            newvisible = false
        end

        -- 如果显示状态发生改变，需要重新设置顶部按钮的位置
        if newvisible ~= oldVisible then
            needSetTopBtnAttr = true
        end
    end

    if needSetTopBtnAttr then
        self:setTopBtnAttr()
    end
end

-- =============================== 获取服务器数据相关函数 ======================

-- 获取限时商店的信息时间信息
function HomeScene:requestTraderInfo()
    HttpRequest("TraderInfo","GetInfo", {}, function(response)
        if response.Status == 0 then
            traderEndTime = response.Value.OpenDate
            if currViewHomeObj and currViewHomeObj == self then
                if self.mTraderTimeLabel and traderEndTime then
                    local tempCount = traderEndTime - NetworkResData:getCurrentTime()
                    if tempCount > 0 then
                        self.mTraderTimeLabel:setString(formatTimeEx(tempCount))
                    end
                end
                self:setTopBtnAttr()
            end
        end
    end)
end

-- 获取玩家在线奖励信息
--[[
--  OnlineRewardInfo 的格式为：
--  {
           NeedReachedNum:奖励所需达到的分钟数
           CooledTime:冷却后的时间(可领取奖励的时间)
           ResourceList:
                    [
                        {
                            ResourceTypeSub:资源类型
                            ModelId:模型Id
                            Num:数量
                        }
                        ......
                    ]
        }
 ]]
function HomeScene:requestOnlineRewardInfo()
    HttpRequest("OnlineReward", "OnlineRewardInfo", {}, function(response)
        if response.Status == 0 then
            onlineRewardInfo = response.Value and response.Value.OnlineRewardInfo
            if currViewHomeObj and currViewHomeObj == self then
                self:refreshTimeBtnAttr()
            end
        end
    end)
end

-- 领取玩家在线奖励
function HomeScene:requestDrawOnlineReward()
    LoadingWait:begin(self)
    HttpRequest("OnlineReward", "DrawOnlineReward", {}, function(response)
        LoadingWait:ends()
        if response.Status == 0 then
            onlineRewardInfo = response.Value and response.Value.OnlineRewardInfo
            if onlineRewardInfo and not onlineRewardInfo.CooledTime and onlineRewardInfo.NeedReachedNum then
                onlineRewardInfo.CooledTime = NetworkResData:getCurrentTime() + onlineRewardInfo.NeedReachedNum * 60
            end
            self:refreshTimeBtnAttr()
            -- 刷新页面
            self:refreshPage()

            if response.Value and response.Value.BaseGetGameResourceList then
                -- 展示获取到的奖励
                local messageBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("在线奖励"),
                    closeBtnImage = "c_15.png",
                    middleBtnTitle = TR("确定"),
                })
                self:addChild(messageBox)
                messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)
            end
        else
            self:requestOnlineRewardInfo()
        end
    end)
end

--获取一元夺宝信息
function HomeScene:requestYiYuanDuoBaoInfo()
    HttpRequest("YiYuan", "GetInfo", {}, function(response)
        if response.Status == 0 then
            yiYuanDuoBaoInfo = response.Value
            if currViewHomeObj and currViewHomeObj == self then
                self:refreshTimeBtnAttr()
            end
        end
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正与首页相关模块的引导步骤
function HomeScene:correctGuideEventId()
    local heroCount = #NetworkResData:getHeroList()
    local formationHeroCount = NetworkResData:getInFormationHeroCount(true)

    local guideId = GuideMng.mainGuideId
    local eventId = GuideMng:getGuideEventID(guideId)
    local newEventId = eventId
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if eventId == 104 -- 箭头指向宿命召唤
        or eventId == 105 -- 箭头指向召唤结算界面的关闭按钮
        or eventId == 1051 -- 精灵引导指向宿命召唤模块（130）
        or eventId == 1052 -- 精灵引导指向宿命召唤模块（130）
        or eventId == 106 -- 箭头指向召唤界面的关闭按钮
      then -- 箭头大厅的“队伍”按钮
        if formationHeroCount >= 2 then
            newEventId = 111
        elseif heroCount >= 2 then
            newEventId = 107
        else
            newEventId = 103
        end
    elseif eventId == 107
            or eventId == 1071
            or eventId == 109 -- 箭头指向蓝色战将对应的上阵按钮
            or eventId == 1091 -- 箭头指向3号位的选项框（1331）
            or eventId == 1092 -- 箭头指向战将对应的上阵按钮（135）
            or eventId == 110 -- 箭头指向队伍界面上的关闭按钮
            or eventId == 111 then -- 箭头指向大厅的“冒险”按钮
        -- GuideRelation chỉ hướng dẫn xuất trận slot 2 (107->1071->109->110->111, tổng 2 tướng);
        -- kiểm tra < 3 cũ gây vòng lặp vô hạn 107->1071->110->111->107 trên acc mới!
        if formationHeroCount >= 2 or heroCount <= 1 then
            newEventId = 111
        else
            newEventId = 107    -- 箭头指向“队伍”按钮
        end
    elseif otherGuideId then
        guideId = otherGuideId
        eventId = GuideMng:getGuideEventID(otherGuideId)
        newEventId = eventId
        if eventId == 1801 -- 箭头指向合成确认界面的确认按钮
                or eventId == 181 -- 箭头指向宝物界面右上方的关闭按钮
                or eventId == 182 then -- 箭头指向挑战界面右上方的关闭按钮
            newEventId = 183
        end
    end

    if newEventId ~= eventId then
        GuideMng:setGuideOrdinalByEventId(guideId, newEventId)
    end
end

--- 该页面新手引导现场恢复
function HomeScene:restoreGuide()
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if eventId == 1071 -- 箭头指向2号位的卡槽位
            or eventId == 109 -- 箭头指向蓝色战将对应的上阵按钮
            or eventId == 1091 -- 箭头指向3号位的选项框（1331）
            or eventId == 1092 then -- 箭头指向战将对应的上阵按钮（135）
        -- 进入队伍页面
        self.mNeedGuide = true
        if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end
        self:removeModalLayer()
        local okForm, formLayer = xpcall(function()
            return require("Formation.MyFormationLayer").new({isMyself = true,
                onCloseCallback = function()
                    self:removeModalLayer()
                    self:refreshPage()
                    -- 纠正跟该页面相关的引导步骤
                    self:correctGuideEventId()
                    self:executeGuide()
                end})
        end, function(e)
            return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
        end)
        if okForm and formLayer then
            self.mModalLayer = formLayer
            self.mModalLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mModalLayer)
        else
            CCLog("[HomeScene:restoreGuide] MyFormationLayer failed: %s", tostring(formLayer))
            self:correctGuideEventId()
            self:executeGuide()
        end
    elseif otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
        dump(eventId, "restoreGuide - home")
        if eventId == 165 -- 箭头指向“装备”页签
                or eventId == 1651 -- 箭头指向第一个装备栏
                or eventId == 166 -- 箭头指向第一件装备后方的“装备”按钮
                or eventId == 1661 -- 箭头指向“强化”按钮
                or eventId == 167 -- 箭头指向下方的装备“强10次”按钮
                or eventId == 168 -- 指头装备界面右上角的关闭按钮
                or eventId == 169 -- 指头指向队伍界面右上角的关闭按钮
                -- 装备第四个武将
                or eventId == 1903 -- 箭头指向尚未上阵角色的四号位
                or eventId == 1904 -- 无箭头提示
--                or eventId == 172 -- 箭头指向尚未上阵角色的三号位
--                or eventId == 173 -- 武将选择列表
                -- 装备宝物
                or eventId == 184 -- 箭头指向“装备”页签
                or eventId == 185 -- 箭头指向空置的“御驾”装备格子
                or eventId == 186 -- 箭头指向刚获得的御驾后方的装备按钮
                or eventId == 187 -- 箭头指向队伍界面的右上角关闭按钮
            then
            -- 进入队伍页面
            self.mNeedGuide = true
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            self:removeModalLayer()

            local params = {
                isMyself = true,
                initViewRightPage = eventId == 185 and FormationRightPageType.eEquipment or nil,
                onCloseCallback = function()
                    self:removeModalLayer()
                    self:refreshPage()

                    -- 纠正跟该页面相关的引导步骤
                    self:correctGuideEventId()
                    self:executeGuide()
                end}

            self.mModalLayer = require("Formation.MyFormationLayer").new(params)
            self.mModalLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mModalLayer)
        elseif eventId == 177 -- 箭头指向“夺宝
                or eventId == 189 -- 箭头指向“夺宝”
                or eventId == 205 -- 箭头指向决斗按钮
                or eventId == 206 -- 进入决斗页面（无箭头提示）
                or eventId == 233 -- 箭头指向大厅的“决战妖域”按钮
                or eventId == 234  -- 在 “决战妖域” 页面，无箭头提示
                or eventId == 243 -- 箭头指向斗武大会
                or eventId == 313 -- 箭头指向血战妖域
                then
            -- 进入挑战项列表
            self.mNeedGuide = true
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            self:removeModalLayer()
            self.mModalLayer = require("Challenge.ChallengeListLayer").new(function()
                -- 纠正跟该页面相关的引导步骤
                self:correctGuideEventId()
                self:executeGuide()
            end)
            self:addChild(self.mModalLayer)
        elseif eventId == 219 -- 箭头指向“四魂神龛”。
                or eventId == 220 -- 箭头指向第一个冥魄图标

--                or eventId == 223 -- 箭头指向“白灵悟道”
--                or eventId == 224 -- 箭头指向“悟道”按钮
--                or eventId == 2241 -- 箭头指向加成数值
--                or eventId == 2242 -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
--                or eventId == 2243 -- 箭头指向“悟道”按钮

                or eventId == 237 -- 箭头指向寻玉之愿按钮
                or eventId == 238 -- 箭头指向抽取礼物按钮
                or eventId == 239 -- 无箭头提示
                or eventId == 240 -- 箭头指向“领取奖励”按钮
                or eventId == 263 -- 箭头指向领地征讨
                or eventId == 283 -- 箭头指向神秘宝藏
                then
            self.mNeedGuide = true
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            self:removeModalLayer()
            self.mModalLayer = require("Practice.PracticeListLayer").new(function()
                -- 纠正跟该页面相关的引导步骤
                self:correctGuideEventId()
                self:executeGuide()
            end)
            self:addChild(self.mModalLayer)
        elseif eventId == 193 -- 箭头指向第一天奖励后方的“领取”按钮
                or eventId == 194 then -- 箭头指向每日签到界面右上角的关闭按钮
            -- 进入连续签到页面
            self.mNeedGuide = true
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            self:removeModalLayer()
            self.mModalLayer = require("Home.ContinuousSignLayer").new(function()
                self:removeModalLayer()
                self:refreshPage()

                -- 纠正跟该页面相关的引导步骤
                self:correctGuideEventId()
                -- 连续签到页面关闭后，重新检查该页面当前是否有新手引导
                self:executeGuide()
            end)
            self:addChild(self.mModalLayer)
        else
            -- 纠正跟该页面相关的引导步骤
            self:correctGuideEventId()
            self:executeGuide()
        end
    else
        -- 纠正跟该页面相关的引导步骤
        self:correctGuideEventId()
        self:executeGuide()
    end

    if self.mNeedGuide and self.mAnnouncementLayer then
        self:removeChild(self.mAnnouncementLayer)
        self.mAnnouncementLayer = nil
    end
    if self.mNeedGuide and self.mStartworkRewardTipLayer then
        self:removeChild(self.mStartworkRewardTipLayer)
        self.mStartworkRewardTipLayer = nil
    end
end

--- 执行该页面当前的引导步骤
function HomeScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mAnnouncementLayer then
            self:removeChild(self.mAnnouncementLayer)
            self.mAnnouncementLayer = nil
        end
        if self.mStartworkRewardTipLayer then
            self:removeChild(self.mStartworkRewardTipLayer)
            self.mStartworkRewardTipLayer = nil
        end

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
            self:addChild(self.mGuideLayer)
        end
    end

    self.mNeedGuide = true
    -- 判断冒险按钮的手指是否需要显示
    if self.mBattleShowzhiNode then
        self.mBattleShowzhiNode:setVisible(false)
    end
    if self.mChatLayer then
        self.mChatLayer:setVisible(false)
    end

    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if (not eventId or eventId == 0) and ((not otherGuideId) or otherGuideId == 0) then
        local _guideID, ordinal, _eventID = GuideMng:getAppendGuideInfo()
        otherGuideId = _guideID
        eventId = _eventID
    end
    if eventId == 102  -- 播放对话
        or eventId == 103 -- 箭头指向召唤模块
        or eventId == 107 -- 箭头大厅的“队伍”按钮
        or eventId == 111
        or eventId == 10211
      then -- 箭头指向大厅的“冒险”按钮
        if eventId == 102 or eventId == 103 then
            playGameBackgroundMusic("music_battle_common.mp3")
        end

        self:setParallaxNodePos(cc.p(0, 0))
        createGuideLayer(eventId)
        return
    elseif otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 163 -- 上阵装备之前的对话
            or eventId == 164 -- 箭头指向“队伍”图标
            or eventId == 1641  -- 给予玩家武器   -- Add
            -- 上阵第四个武将
            or eventId == 1902 -- 箭头指向“队伍”图标
--                or eventId == 171 -- 箭头指向“队伍”图标
            -- 夺宝
            or eventId == 175 -- 触发大厅对话
            or eventId == 176 -- 箭头指向大厅中的“挑战”模块
            or eventId == 1761 -- 给予玩家两个宝物碎片  -- Add
            or eventId == 183 -- 箭头指向队伍按钮
            or eventId == 188 -- 箭头指向大厅中的“挑战”模块
            or eventId == 1881 -- 给予玩家两个宝物碎片   -- Add
            -- 每日签到
            or eventId == 192 -- 箭头指向“每日签到”按钮
            or eventId == 195 -- 箭头指向“商城”按钮
            -- 决斗
            or eventId == 203 -- 决斗前的触发大厅对话
            or eventId == 204 -- 箭头指向大厅中的“挑战”模块
            -- 炼化
            or eventId == 208 -- 箭头指向大厅的转化模块
            or eventId == 2071 -- 给予玩家五个特殊将(在208后面)  -- Add
            -- 精英战斗
            or eventId == 213 -- 箭头指向“冒险”
            -- 四魂神龛
            or eventId == 218 -- 箭头指向大厅的“修炼”模块
            or eventId == 2181 -- 给予玩家3个冥魄   -- Add
--            -- 鸣动之釜
--            or eventId == 222 -- 箭头指向大厅的“修炼”模块
            -- 每日任务
            or eventId == 226 -- 箭头指向大厅的“每日任务”按钮
            -- 公会
            or eventId == 229 -- 箭头指向大厅的“公会”按钮
            -- 决战妖域
            or eventId == 232 -- 箭头指向大厅的“挑战”模块
            -- 寻玉之愿
            or eventId == 236 -- 箭头指向大厅的“修炼”模块
            -- 斗武大会
            or eventId == 242  -- 箭头指向挑战(斗武大会)
            -- 妖灵塔
            or eventId == 312 -- 箭头指向大厅的“挑战”模块
            -- 领地征讨
            or eventId == 262 -- 箭头指向大厅的“修炼”模块
            -- 神秘宝藏征讨
            or eventId == 282 -- 箭头指向大厅的“修炼”模块
            -- 招募装备引导
            or eventId == 7501 -- 箭头指向大厅的召唤神龛(招募装备)
            or eventId == 1632 -- 箭头指向大厅的“寻玉”按钮
            or eventId == 1871
            or eventId == 312 -- 妖灵引导->点击队伍
            or eventId == 313 -- 妖灵引导->赠送一个妖灵
            or eventId == 302 -- 宝物合成->指向锻造
            or eventId == 322 -- 7日大奖->指向7日大奖按钮
            or eventId == 332 -- 进阶大师->指向锻造
            or eventId == 342
            then

            if eventId == 208
                    or eventId == 2071 -- 给予玩家五个特殊将(在208后面)  -- Add
                    or eventId == 218
                    or eventId == 2181 -- 给予玩家3个冥魄   -- Add
                    --                    or eventId == 222
                    or eventId == 236 then
                self:setParallaxNodePos(cc.p(-3500 * Adapter.HeightScale, 0))
            elseif eventId == 176 -- 箭头指向大厅中的“挑战”模块
                    or eventId == 188 -- 箭头指向大厅中的“挑战”模块
                    or eventId == 204 -- 箭头指向大厅中的“挑战”模块
                    or eventId == 232 -- 箭头指向大厅的“挑战”模块
                    or eventId == 242 -- 箭头指向挑战(斗武大会)
                    or eventId == 312 -- 箭头指向大厅的“挑战”模块
                    or eventId == 262 -- 箭头指向大厅的“修炼”模块
                    or eventId == 282 -- 箭头指向大厅的“修炼”模块
            then
                self:setParallaxNodePos(cc.p(-1500 * Adapter.HeightScale, 0))
            else
                self:setParallaxNodePos(cc.p(-100 * Adapter.HeightScale, 0))
            end

            local btnParent
            local moduleID
            local btnList
            if eventId == 1632 then -- 箭头指向大厅的“寻玉”按钮
                btnParent = self.mBottomLayer
                moduleID  = ModuleSub.ePracticeExplore
                btnList   = self.mBottomBtnList
            elseif eventId == 229 then -- 指向"公会"按钮
                btnParent = self.mBottomLayer
                moduleID  = ModuleSub.eGuild
                btnList   = self.mBottomBtnList
            elseif eventId == 226 then -- 指向 每日任务
                btnParent = self.mRightLayer
                moduleID  = ModuleSub.eDaliyTask
                btnList   = self.mRightBtnList
            elseif eventId == 322 then -- 7日大奖->指向7日大奖按钮
                btnParent = self.mTopLayer
                moduleID  = ModuleSub.eSuccessReward
                btnList   = self.mTopBtnList
            end

            if btnParent and moduleID and btnList then
                self.mEffectLayer = require("Home.OpenNewFunctionEffect").new(
                    self,
                    btnParent,
                    cacheTextureList,
                    btnList,
                    moduleID,
                    function()
                        createGuideLayer(eventId)
                        self.mEffectLayer:removeFromParent()
                        self.mEffectLayer = nil
                    end)
                self:addChild(self.mEffectLayer, 255)
            else
                createGuideLayer(eventId)
            end

            return
        elseif eventId == 341 then
            local scene = parent or cc.Director:getInstance():getRunningScene()
            local tempLayer = require("Common.ModuleJumpLayer").new(function()
                return self:executeGuide()
            end)
            tempLayer:setPosition(cc.p(0, 0))
            scene:addChild(tempLayer, 256)

            self.mNeedGuide = true
            return
        end
    end
    -- 判断冒险按钮的手指是否需要显示
    if self.mBattleShowzhiNode then
        self.mBattleShowzhiNode:setVisible(not (GuideMng and GuideMng.isAllSkipped and GuideMng:isAllSkipped()))
    end
    if self.mChatLayer then
        self.mChatLayer:setVisible(true)
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
    --检测限时秒杀和赏金
    --GuideMng:checkActivity()
    self.mNeedGuide = false
end

local function scaleRect(rect, scaleX, scaleY)
    if not rect then
        return
    end
    scaleX = scaleX or 1
    scaleY = scaleY or 1
    rect.x = rect.x + rect.width * (1 - scaleX) / 2
    rect.y = rect.y + rect.height * (1 - scaleY) / 2
    rect.width = rect.width * scaleX
    rect.height = rect.height * scaleY
    return rect
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function HomeScene:getGuideCrystalRect(eventId)
    if eventId == 102 then -- 播放对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 103 then -- 箭头指向召唤模块
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eRecruit])
    elseif eventId == 107 then -- 箭头大厅的“队伍”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 111 or eventId == 10211 then -- 箭头指向大厅的“冒险”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eBattle])
    --- 非主引导步骤
    elseif eventId == 163 then -- 上阵装备之前的对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 164  -- 箭头指向“队伍”图标
            or eventId == 1641 then -- 给予玩家武器   -- Add
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 1902 then-- 上阵第四个武将 箭头指向“队伍”图标
--    elseif eventId == 171 then -- 上阵第三个武将 箭头指向“队伍”图标
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 175 then -- 触发大厅对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 176  -- 箭头指向大厅中的“挑战”模块
            or eventId == 1761 then-- 给予玩家两个宝物碎片  -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 183 then -- 箭头指向队伍按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 188  -- 箭头指向大厅中的“挑战”模块
            or eventId == 1881 then -- 给予玩家两个宝物碎片   -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 192 then -- 箭头指向“每日签到”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eContinuousSign])
    elseif eventId == 195 then -- 箭头指向“商城”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eStore])
    elseif eventId == 203 then -- 决斗前的触发大厅对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 204 then -- 箭头指向大厅中的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 208  -- 箭头指向大厅的转化模块
            or eventId == 2071 then -- 给予玩家五个特殊将(在208后面)  -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eDisassemble]), 0.9, 0.9)
    elseif eventId == 213 then -- 精英战斗 箭头指向“冒险”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eBattle])
    elseif  eventId == 218  -- 箭头指向大厅的“修炼”模块
            or eventId == 2181 then -- 给予玩家3个冥魄   -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
--    elseif  eventId == 222 then -- 箭头指向大厅的“修炼”模块
--        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif  eventId == 226 then -- 箭头指向大厅的“每日任务”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eDaliyTask])
    elseif  eventId == 229 then -- 箭头指向大厅的“公会”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eGuild])
    elseif  eventId == 232 then -- 箭头指向大厅的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif  eventId == 236 then-- 箭头指向大厅的“修炼”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 242 then -- 箭头指向挑战(斗武大会)
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 312 or eventId == 313 then -- 箭头指向大厅的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 262 then
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 282 then
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 7501 then -- 箭头指向大厅的召唤神龛(招募装备)
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eRecruit])
    elseif eventId == 1632 or eventId == 1871 then -- 【箭头指向大厅的“寻玉”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeExplore])
    elseif eventId == 302 then -- 宝物合成->指向锻造
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eEquip]), 0.6, 0.8)
    elseif eventId == 322 then -- 7日大奖->指向7日大奖按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eSuccessReward])
    elseif eventId == 332 then -- 进阶大师->指向锻造
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eEquip]), 0.6, 0.8)
    elseif eventId == 342 then -- 宠物
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePet])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function HomeScene:getClickRect(eventId)
    if eventId == 102 then -- 播放对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 103 then -- 箭头指向召唤模块
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eRecruit])
    elseif eventId == 107 then -- 箭头大厅的“队伍”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 111 or eventId == 10211 then -- 箭头指向大厅的“冒险”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eBattle])
    --- 非主引导步骤
    elseif eventId == 163 then -- 上阵装备之前的对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 164  -- 箭头指向“队伍”图标
            or eventId == 1641 then -- 给予玩家武器   -- Add
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 1902 then-- 上阵第四个武将 箭头指向“队伍”图标
--    elseif eventId == 171 then -- 上阵第三个武将 箭头指向“队伍”图标
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 175 then -- 触发大厅对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 176  -- 箭头指向大厅中的“挑战”模块
            or eventId == 1761 then-- 给予玩家两个宝物碎片  -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 183 then -- 箭头指向队伍按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eFormation])
    elseif eventId == 188  -- 箭头指向大厅中的“挑战”模块
            or eventId == 1881 then -- 给予玩家两个宝物碎片   -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 192 then -- 箭头指向“每日签到”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eContinuousSign])
    elseif eventId == 195 then -- 箭头指向“商城”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eStore])
    elseif eventId == 203 then -- 决斗前的触发大厅对话
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 204 then -- 箭头指向大厅中的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 208  -- 箭头指向大厅的转化模块
            or eventId == 2071 then -- 给予玩家五个特殊将(在208后面)  -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eDisassemble]), 0.9, 0.9)
    elseif eventId == 213 then -- 精英战斗 箭头指向“冒险”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eBattle])
    elseif  eventId == 218  -- 箭头指向大厅的“修炼”模块
            or eventId == 2181 then -- 给予玩家3个冥魄   -- Add
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
--    elseif  eventId == 222 then -- 箭头指向大厅的“修炼”模块
--        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif  eventId == 226 then -- 箭头指向大厅的“每日任务”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eDaliyTask])
    elseif  eventId == 229 then -- 箭头指向大厅的“公会”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eGuild])
    elseif  eventId == 232 then -- 箭头指向大厅的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif  eventId == 236 then-- 箭头指向大厅的“修炼”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 242 then -- 箭头指向挑战(斗武大会)
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 312 or eventId == 313 then -- 箭头指向大厅的“挑战”模块
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallenge]), 0.6, 0.8)
    elseif eventId == 262 then
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 282 then
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePractice]), 0.6, 0.8)
    elseif eventId == 7501 then -- 箭头指向大厅的召唤神龛(招募装备)
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eRecruit])
    elseif eventId == 1632 or eventId == 1871 then -- 箭头指向大厅的“寻玉”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeExplore])
    elseif eventId == 302 then -- 宝物合成->指向锻造
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eEquip]), 0.6, 0.8)
    elseif eventId == 322 then -- 7日大奖->指向7日大奖按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eSuccessReward])
    elseif eventId == 332 then -- 进阶大师->指向锻造
        return scaleRect(getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eEquip]), 0.6, 0.8)
    elseif eventId == 342 then -- 宠物
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePet])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function HomeScene:nextStep(eventId, guideId)
    if eventId == 163 -- 上阵装备之前的对话
            or eventId == 164 -- 箭头指向“队伍”图标
            or eventId == 1641  -- 给予玩家武器   -- Add
            -- 上阵第三个武将
            or eventId == 1902 -- 上阵第四个武将 箭头指向“队伍”图标
--            or eventId == 171 -- 箭头指向“队伍”图标
            -- 夺宝
            or eventId == 175 -- 触发大厅对话
            or eventId == 176 -- 箭头指向大厅中的“挑战”模块
            or eventId == 1761 -- 给予玩家两个宝物碎片  -- Add
            or eventId == 183 -- 箭头指向队伍按钮
            or eventId == 188 -- 箭头指向大厅中的“挑战”模块
            or eventId == 1881 -- 给予玩家两个宝物碎片   -- Add
            -- 每日签到
            or eventId == 192 -- 箭头指向“每日签到”按钮
            or eventId == 195 -- 箭头指向“商城”按钮
            -- 决斗
            or eventId == 203 -- 决斗前的触发大厅对话
            or eventId == 204 -- 箭头指向大厅中的“挑战”模块
            -- 炼化
            or eventId == 208 -- 箭头指向大厅的转化模块
            or eventId == 2071 -- 给予玩家五个特殊将(在208后面)  -- Add
            -- 精英战斗
            or eventId == 213 -- 箭头指向“冒险”
            -- 四魂神龛
            or eventId == 218 -- 箭头指向大厅的“修炼”模块
            or eventId == 2181 -- 给予玩家3个冥魄   -- Add
            -- 鸣动之釜
--            or eventId == 222 -- 箭头指向大厅的“修炼”模块
            -- 每日任务
            or eventId == 226 -- 箭头指向大厅的“每日任务”按钮
            -- 公会
            or eventId == 229 -- 箭头指向大厅的“公会”按钮
            -- 决战妖域
            or eventId == 232 -- 箭头指向大厅的“挑战”模块
            -- 寻玉之愿
            or eventId == 236 -- 箭头指向大厅的“修炼”模块
            -- 斗武大会
            or eventId == 242  -- 箭头指向挑战(斗武大会)
            or eventId == 312 or eventId == 313 -- 箭头指向大厅中的“挑战”模块(血战妖域)
            or eventId == 262 -- 箭头指向大厅中的“修炼”模块(领地征讨)
            or eventId == 282 -- 箭头指向大厅中的“修炼”模块(显示宝藏)
            -- 招募装备
            or eventId == 7501 -- 箭头指向大厅的召唤神龛(招募装备)
            or eventId == 1632 -- 箭头指向大厅的“寻玉”按钮
            or eventId == 1871
            or eventId == 302 -- 宝物合成->指向锻造
            or eventId == 322 -- 7日大奖->指向7日大奖按钮
            or eventId == 332 -- 进阶大师引导
            or eventId == 342
            then
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end

    self:executeGuide()
end

return HomeScene
