--[[
    文件名: GodDomainStartScene.lua
    描述: 神域争霸初始进入页面
    创建人: yuechunlin
    创建时间: 2017.01.03
-- ]]

-- open -n  Client/runtime/mac/Inuyasha-desktop.app

require("GodDomain.GodDomainHelper")

local GodDomainStartScene = class("GodDomainStartScene", function(params)
    return ui.newScene()
end)

function GodDomainStartScene:ctor(params)
    -- 匹配计时
    self.mTime            = 0

    -- 挂机惩罚结束时间
    self.mHangUpResetTime = 0

    -- 页面数据 请求服务端
    self.mPageInfo        = {}

    -- 初始化界面
    self:setUI()
end

function GodDomainStartScene:onEnter( ... )
    local callback = function ( ... )
        -- 注册匹配通知
        local event_node_1 = cc.Node:create()
        self:addChild(event_node_1)
    
        Notification:registerAutoObserver(event_node_1, function (node, data)
            -- 获取数据
            self:getData(function ( ... )
                local _ = self.mTeamLayer and self.mTeamLayer:refreshInfo(EventsName.eGoddoMainMatch)
            end)
        end, {EventsName.eGoddoMainMatch})
    
        -- 注册取消匹配通知
        local event_node_2 = cc.Node:create()
        self:addChild(event_node_2)
    
        Notification:registerAutoObserver(event_node_2, function (node, data)
            -- 获取数据
            self:getData(function ( ... )
                local _ = self.mTeamLayer and self.mTeamLayer:refreshInfo(GodDomainHelper.Events.eGodDomainCancelTeam)
            end)
        end, {GodDomainHelper.Events.eGodDomainCancelTeam})
    
        -- 注册队伍信息变化事件
        local event_node_3 = cc.Node:create()
        self:addChild(event_node_3)
    
        Notification:registerAutoObserver(event_node_3, function (node)
            -- 获取信息
            self:getData(function ( ... )
                local _ = self.mTeamLayer and self.mTeamLayer:refreshInfo(EventsName.eGoddoMainTeam)
            end)
        end, {EventsName.eGoddoMainTeam})
    end

    -- 先请求totalData
    self:requestTotalInfo(function ( ... )
        self:getData(function ( ... )
            -- 创建右边的组队界面
            self.mTeamLayer:loadTeamInfo()
        end)
        callback()
    end)
end

function GodDomainStartScene:setUI()
    -- 创建背景
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "syzb_16.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond, ResourcetypeSub.eGodDomainGlory},
        onCloseCallback = function ( ... )
            if GodDomainHelper.Cache:get("GodDomainState") == 2 then
                self:cancelMatch(function ( ... )
                    GodDomainHelper:leave()
                    GodDomainHelper:resetCache()

                    game.replaceScene(require("Home.HomeScene").new())
                end)
            else
                game.replaceScene(require("Home.HomeScene").new())
            end
        end
    }))
    self:addChild(layer)

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    local tempSprite = ui.newScale9Sprite("phb_6.png")
    tempSprite:setContentSize(cc.size(self.mSize.width,54))
    tempSprite:setPosition(cc.p(self.mSize.width / 2,613))
    self.mNodeRoot:addChild(tempSprite)

    -- 标题
    local tempLabel = ui.newLabel({
        text         = TR("#F6D908天空之城"),
        size         = 30,
        font         = _FONT_PANGWA,
        needOutLine  = true,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(340, 27))
    tempSprite:addChild(tempLabel)

    --我的队伍
    self.mTeamLayer = require("GodDomain.GodDomainTeamLayer").new()
    self.mNodeRoot:addChild(self.mTeamLayer)

    -- 左边功能按钮
    self:createOpreateBtn()

    -- 飞行器名字背景框
    local tempSprite = ui.newSprite("c_11.png")
    tempSprite:setPosition(cc.p(345, 550))
    self.mNodeRoot:addChild(tempSprite)

    -- 速度提升三角形
    tempSprite = ui.newSprite("c_29.png")
    tempSprite:setPosition(cc.p(345, 210))
    tempSprite:setScale(0.8, 0.6)
    self.mNodeRoot:addChild(tempSprite)

    -- 剩余时间
    self.mRemainTimeLabel = ui.newLabel({
        text            = string.format(TR("#F5F5F5本赛季倒计时: #00FF00%s"), "00:00:00"),
        size            = 22,
        needOutLine     = true,
        font            = _FONT_PANGWA,
    })
    self.mRemainTimeLabel:setPosition(cc.p(345,255))
    self.mNodeRoot:addChild(self.mRemainTimeLabel)

    -- 升级按钮
    self.mUpLvPlaneBtn = ui.newButton({
        normalImage     = "c_76.png",
        text            = TR("升 级"),
        scale           = 0.85,
        position        = cc.p(250, 45),
        clickAction     = function()
        end,
    })
    self.mNodeRoot:addChild(self.mUpLvPlaneBtn)

    -- 更换按钮
    self.mChangePlaneBtn = ui.newButton({
        normalImage     = "c_76.png",
        text            = TR("更换精灵"),
        scale           = 0.85,
        position        = cc.p(440, 45),
        clickAction     = function()
            local layer = require("GodDomain.GodDomainDlgCombatLayer").new({
                callback = function ( modelId )
                    GodDomainHelper:changeMyMount(modelId, function ()
                        self:getData()
                    end)
                end
            })
            self:addChild(layer)
        end,
    })
    self.mNodeRoot:addChild(self.mChangePlaneBtn)

    -- 匹配按钮
    self.mPPbtn = ui.newButton({
        normalImage     = "c_76.png",
        text            = TR("开始匹配"),
        position        = cc.p(448, 220),
        clickAction     = function()
        end,
    })
    self.mPPbtn:setPosition(cc.p(840, 60))
    self.mNodeRoot:addChild(self.mPPbtn)
    self.mPPbtn:setVisible(false)

    -- 未匹配
    self.mPPbtn:setTag(0)

    -- "今日再参与%d次,可领取参与奖励" & 匹配计时label
    self.mRunTimeLabel = ui.newLabel({
        text        = TR(""),
        size        = 20,
        font        = _FONT_PANGWA,
        color       = ColorList.ccBlack,
    })
    self.mRunTimeLabel:setPosition(cc.p(840,103))
    self.mNodeRoot:addChild(self.mRunTimeLabel)

    -- 注册匹配成功的通知事件
    Notification:registerAutoObserver(self.mNodeRoot, function ()
        performWithDelay(self.mNodeRoot, function ( ... )
            local fightScene = require("GodDomain.GodDomainMapScene").new()
            game.replaceScene(fightScene)
        end, 0)
    end, {GodDomainHelper.Events.eGodDomainEnterBattle})
end

function GodDomainStartScene:createOpreateBtn( ... )
    local tempList = {
        {
            normalImage = "zh_4.png",
            position    = cc.p(70, 540),
            clickAction = function()
                require("Data.Rule")
                ui.showRole(RuleDescription.eGodDomain.desInfor)
            end
        },
        {
            normalImage = "c_50051.png",
            position    = cc.p(70, 430),
            clickAction = function()
                local layer = require("GodDomain.GodDomainExchangeLayer").new(function (  )
                    if self.mBgLayer.refreshPlayerAttrs then
                        self.mBgLayer:refreshPlayerAttrs()
                    end
                    self:refreshPlaneInfo()
                end)
                self:addChild(layer)
            end,
        },
        {
            normalImage = "c_50052.png",
            position    = cc.p(70, 320),
            clickAction = function()
                local layer = require("GodDomain.GodDomainRewardLayer").new()
                self:addChild(layer)
            end
        },
        {
            normalImage = "c_50054.png",
            position    = cc.p(70, 210),
            clickAction = function()
                local layer = require("GodDomain.GodDomainRankLayer").new()
                self:addChild(layer)
            end
        },
        {
            normalImage = "c_50055.png",
            position    = cc.p(70, 100),
            clickAction = function()
                local layer = require("GodDomain.GodDomainDayBoxLayer").new(self.mPageInfo, function ( ... )
                    if self.mBgLayer.refreshPlayerAttrs then
                        self.mBgLayer:refreshPlayerAttrs()
                    end

                    self:refreshRedDot()
                    self:refreshPlaneInfo()
                end)
                self:addChild(layer)
            end
        },
    }

    self.mOperateBtn = {}
    for i,v in ipairs(tempList) do
        local tempBtn = ui.newButton(v)
        self.mNodeRoot:addChild(tempBtn)

        table.insert(self.mOperateBtn, tempBtn)
    end
end

function GodDomainStartScene:cancelMatch( callback )
    self.mPPbtn:setEnabled(false)
    GodDomainHelper:cancelMatch(
        function()
            self:refreshMatchStatus(false)

            local _ = callback and callback()
        end,
        function()
            if GodDomainHelper.Cache:get("GodDomainLeaderId") == EMPTY_ENTITY_ID or
                GodDomainHelper.Cache:get("GodDomainLeaderId") == NetworkResData:getPlayerInfo().PlayerId then
                self.mPPbtn:setEnabled(true)
            else
                self.mPPbtn:setEnabled(false)
            end

            local _ = callback and callback()
        end)
end

function GodDomainStartScene:refreshRedDot( ... )
    local function getRedDotCount(  )
        local ret = 0
        if self.mPageInfo and self.mPageInfo.RewardState then
            if string.len(self.mPageInfo.RewardState) > 0 then
                ret = ret + 1
                return ret
            end
        end

        if self.mPageInfo and self.mPageInfo.GainReward then
            local tempList = string.split(self.mPageInfo.GainReward, ",")

            for k, v in pairs(GoddomainGainRelation.items) do
                if self.mPageInfo.ChallengeNum >= v.gainNum then
                    local canDraw = true
                    for _, gainNum in ipairs(tempList) do
                        if tonumber(gainNum) == v.gainNum then
                            canDraw = false
                        end
                    end

                    if canDraw then
                        ret = ret + 1
                        break
                    end
                end
            end
        end
        return ret
    end

    local opreateBtn = self.mOperateBtn[5] 
    local redDotCnt = getRedDotCount()
    if redDotCnt > 0 then
        if tolua.isnull(opreateBtn.redDot) then
            local tempSprite = ui.createBubble()
            tempSprite:setPosition(cc.p(opreateBtn:getContentSize().width * 0.8, opreateBtn:getContentSize().height * 0.8))
            opreateBtn:addChild(tempSprite)

            opreateBtn.redDot = tempSprite
        end
    else
        if not tolua.isnull(opreateBtn.redDot) then
            opreateBtn.redDot:removeFromParent()
        end
    end
end

-- 刷新页面
function GodDomainStartScene:refreshLayer()
    if self.mPPbtn then
        self.mPPbtn:setClickAction(function()
            local residueTime = self.mHangUpResetTime - NetworkResData:getCurrentTime() 
            if residueTime > 0 then
                ui.showFlashView({text = string.format(TR("挂机惩罚中，请%s后再进行匹配"), formatTime(residueTime))})
                return
            end

            if (self.mPPbtn:getTag() == 0) then
                -- 开始匹配神域
                self:StartMatch()
            else
                self:cancelMatch()
            end
        end)

        if GodDomainHelper.Cache:get("GodDomainState") == 2 then
            self.mPPbtn:setTag(1)
            self.mPPbtn:setTitleText(TR("取消匹配"))
        elseif GodDomainHelper.Cache:get("GodDomainState") == 1 then
            self.mPPbtn:setTag(0)
            self.mPPbtn:setTitleText(TR("开始匹配"))
        end

        if GodDomainHelper.Cache:get("GodDomainLeaderId") == EMPTY_ENTITY_ID or
            GodDomainHelper.Cache:get("GodDomainLeaderId") == NetworkResData:getPlayerInfo().PlayerId then
            self.mPPbtn:setEnabled(true)
        else
            self.mPPbtn:setEnabled(false)
        end
    end

    if self.mRunTimeLabel then
        -- 匹配中
        if GodDomainHelper.Cache:get("GodDomainState") == 2 then
            if self.schelTime then 
                return 
            end

            self.mRunTimeLabel:setString(string.format(TR("匹配中: %s"), formatTime(self.mTime)))
            -- 开始计时
            self.schelTime = schedule(self.mRunTimeLabel, function()
                self.mTime = self.mTime + 1
            
                if self.mTime > 300 then
                    self.mRunTimeLabel:stopAllActions()
                    self.mTime      = 0
                    self.schelTime  = nil
                    
                    local messageBox
                    messageBox = require("Common.MessageBoxLayer").new({
                        bgImage             = "c_43.png",
                        title               = TR("提示"),
                        closeBtnImage       = "",
                        content             = TR("您太长时间没匹配到玩家，请调整网络或稍后重试!"),
                        middleBtnTitle      = TR("确定"),
                        middleBtnCallback   = function ( ... )
                            messageBox:removeFromParent()
                        end
                    })
                    self:addChild(messageBox)

                    -- 取消匹配
                    self:cancelMatch()
                else
                    self.mRunTimeLabel:setString(string.format(TR("匹配中: %s"), formatTime(self.mTime)))
                end
            end, 1.0)
        else
            -- 停止计时
            if self.schelTime then
                self.mRunTimeLabel:stopAllActions()
                self.mTime      = 0
                self.schelTime  = nil
            end

            -- 恢复显示
            if self.mRunTimeLabel then
                local needNum = 0
                for k, v in ipairs(GoddomainWinnerboxRelation.items) do
                    if self.mPageInfo.WinNum < v.winNum then
                        needNum = v.winNum - self.mPageInfo.WinNum
                        break
                    end
                end

                if needNum > 0 then
                    self.mRunTimeLabel:setString(string.format(TR("今日再参与%d次,可领取参与奖励"), needNum))
                else
                    self.mRunTimeLabel:setString("")
                end
            end
        end
    end

    -- 匹配中 不允许点击顶部一些按钮
    local topBtnEnable = true
    if GodDomainHelper.Cache:get("GodDomainState") == 2 or GodDomainHelper.Cache:get("GodDomainState") == 3 then
        topBtnEnable = false
    end

    self.mUpLvPlaneBtn:setEnabled(topBtnEnable)
    self.mChangePlaneBtn:setEnabled(topBtnEnable)
end

-- 刷新飞机信息
function GodDomainStartScene:refreshPlaneInfo()
    local currPlaneModelId = GodDomainHelper:getMountModelId()
    local currPlaneLv = GodDomainHelper:getMountLv()

    local modelConfig = GoddomainMountModel.items[currPlaneModelId] or GoddomainMountModel.items[26010001]
    local levelConfig = GoddomainMountLvRelation.items[currPlaneLv] or GoddomainMountLvRelation.items[1]
    if not modelConfig or not levelConfig then
        return
    end

    -- 飞机
    if self.mPlaneNode then
        self.mPlaneNode:removeFromParent()
        self.mPlaneNode = nil
    end

    self.mPlaneNode = ui.newEffect({
        effectName = modelConfig.pic,
        loop       = true,
        scale      = 0.8,
    })
    self.mPlaneNode:setPosition(cc.p(345, 350))
    self.mNodeRoot:addChild(self.mPlaneNode)

    -- 飞机名字
    if not self.mLeftPlaneNameLabel then
        self.mLeftPlaneNameLabel = ui.newLabel({
            text        = string.format("%d %s%s",currPlaneLv, GetColorByColorLv(modelConfig.colorLv, 2), modelConfig.name),
            size        = 28,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        self.mLeftPlaneNameLabel:setPosition(cc.p(345, 550))
        self.mNodeRoot:addChild(self.mLeftPlaneNameLabel)
    else
        self.mLeftPlaneNameLabel:setString(string.format("%d %s%s",currPlaneLv, GetColorByColorLv(modelConfig.colorLv, 2), modelConfig.name))
    end

    -- 飞机速度加成
    local leftSpeedStr = string.format(TR("#F6D908速度:#00FF00%s"), math.floor(levelConfig.speed * modelConfig.speedPro * 10))
    if not self.mLeftPlaneSpeedLabel then
        self.mLeftPlaneSpeedLabel = ui.newLabel({
            text        = leftSpeedStr,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
        })
        self.mLeftPlaneSpeedLabel:setPosition(cc.p(225, 210))
        self.mNodeRoot:addChild(self.mLeftPlaneSpeedLabel)
    else
        self.mLeftPlaneSpeedLabel:setString(leftSpeedStr)
    end

    -- 到最大等级的时候特殊显示
    local rightSpeedStr = ""
    if currPlaneLv < modelConfig.maxLevel then
        local nextLevelConfig = GoddomainMountLvRelation.items[currPlaneLv + 1]
        rightSpeedStr = string.format(TR("#00FF00%s"), math.floor(nextLevelConfig.speed * modelConfig.speedPro * 10))
    else
        rightSpeedStr = TR("#FF0000已达最大")
    end

    -- 飞机速度加成
    if not self.mRightPlaneSpeedLabel then
        self.mRightPlaneSpeedLabel = ui.newLabel({
            text        = rightSpeedStr,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
        })
        self.mRightPlaneSpeedLabel:setPosition(cc.p(445, 210))
        self.mNodeRoot:addChild(self.mRightPlaneSpeedLabel)
    else
        self.mRightPlaneSpeedLabel:setString(rightSpeedStr)
    end

    -- 升级飞机消耗资源列表
    local costList = AnalysisStrResList(levelConfig.lvUpUseResource)
    local needDiamond, needGold, needGoods = 0, 0, 0

    local defaultSize = cc.size(400, 120)
    local cellSize = cc.size(120, defaultSize.height)

    if #costList * cellSize.width < defaultSize.width then
        defaultSize.width = #costList * cellSize.width
    end

    if not self.mUpLvCostView then
        self.mUpLvCostView = ccui.ListView:create()
        self.mUpLvCostView:setAnchorPoint(cc.p(0.5, 0.5))
        self.mUpLvCostView:setPosition(cc.p(345, 130))
        self.mUpLvCostView:setDirection(ccui.ScrollViewDir.horizontal)
        self.mUpLvCostView:setBounceEnabled(true)
        self.mUpLvCostView:setTouchEnabled(true)
        self.mNodeRoot:addChild(self.mUpLvCostView)
    else
        self.mUpLvCostView:removeAllItems()
    end
    
    -- 重新设置下大小
    self.mUpLvCostView:setContentSize(defaultSize)

    -- 显示奖励内容
    for i,v in ipairs( costList ) do
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local tempCard = createCardNode({
            resourceTypeSub     = v.resourcetypeSub,
            modelId             = v.modelId,
            num                 = v.count,
            cardShowAttrs       = {CardShowAttr.eBorder},
            isTouch             = true,
        })
        tempCard:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2))
        tempCard:setScale(0.9)
        cell:addChild(tempCard)

        local hadCount = GetResourceCount(v.resourcetypeSub, v.modelId)
        local numBg,numLabel = ui.createLabelWithBg({
            bgFilename      = "c_49.png",  
            labelStr        = string.format("%s/%s", NumberToBigUnit(hadCount), NumberToBigUnit(v.count)),
            fontSize        = 20,
            color           = v.count > hadCount and ColorList.ccRed or ColorList.ccGreen,
            fontName        = _FONT_PANGWA,
            alignType       = ui.TEXT_ALIGN_CENTER,
            needOutLine     = true,
        })
        numBg:setPosition(cc.p(tempCard:getContentSize().width / 2,10))
        tempCard:addChild(numBg)

        self.mUpLvCostView:pushBackCustomItem(cell)
    end

    -- 升级按钮
    if self.mUpLvPlaneBtn then
        self.mUpLvPlaneBtn:setClickAction(function()
            for i,v in ipairs(costList) do
                local hadCount = GetResourceCount(v.resourcetypeSub, v.modelId)
                if hadCount < v.count then
                    if v.resourcetypeSub == ResourcetypeSub.eDiamond then
                        ShowBuyDiamondHint()
                    elseif v.resourcetypeSub == ResourcetypeSub.eGold then
                        showGoldNotEnough()
                    else
                        ui.showFlashView({text = string.format(TR("%s不足哦"),GetResourceName(v.resourcetypeSub, v.modelId))})
                    end
                    return
                end
            end

            -- 升级飞机
            self:PlaneLvUp()
        end)
    end

    if self.mUpLvPlaneBtn then
        if GodDomainHelper.Cache:get("GodDomainState") == 2 or GodDomainHelper.Cache:get("GodDomainState") == 3 then
            self.mUpLvPlaneBtn:setEnabled(false)
        else
            self.mUpLvPlaneBtn:setEnabled(true)
        end
    end
end

-- 刷新飞行器技能信息
function GodDomainStartScene:refreshPlaneSkill( ... )
    local tempPlaneModelId = GodDomainHelper:getMountModelId()
    local tempPlaneLv = GodDomainHelper:getMountLv()
    local tempSlotInfo = GodDomainHelper:getMountChipSlotInfo()

    local tempModel = GoddomainMountModel.items[tempPlaneModelId]
    local tempSlotMax = tempModel.slotMax

    -- 重新加载
    if self.mSlotNodeList then
        for i, v in ipairs(self.mSlotNodeList) do
            if not tolua.isnull(v) then
                v:removeFromParent()
            end
        end
    end
    self.mSlotNodeList = {}

    local centerPoint = cc.p(345, 475)
    local center = (tempSlotMax + 1) / 2
    for slotId = 1, tempSlotMax do
        local tempInfo = GodDomainHelper:getChipInfoBySlot(slotId)
        local tempCard = require("Common.CardNode").new({
                isTouchEnabled = true,
            })
        tempCard:setScale(0.8)

        local slotStatus = GodDomainHelper:checkSlotStatus(tempInfo)
        if slotStatus <= 0 then
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            
            tempCard:setClickCallback(function ( ... )
                local layer = require("GodDomain.GDM_ChipInfoLayer").new(slotId, function ( ... )
                    self:refreshPlaneSkill()
                    if self.mBgLayer.refreshPlayerAttrs then
                        self.mBgLayer:refreshPlayerAttrs()
                    end
                end)
                self:addChild(layer)
            end)
        elseif slotStatus == 1 then
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png")
            local tempSize = tempCard:getContentSize()

            ui.createGlitterSprite({
                filename = "c_58.png",
                parent   = tempCard,
                position = cc.p(tempSize.width / 2, tempSize.height / 2),
            })

            tempCard:setClickCallback(function ( ... )
                local tempLayer = require("GodDomain.GDM_SelectedChipLayer").new(tempInfo, function ( Id )
                    self:requestCombatSkill(tempInfo.SlotId, Id)
                end, true)
                self:addChild(tempLayer)
            end)
        else
            tempCard:setCardData({
                resourceTypeSub = ResourcetypeSub.eChip,
                modelId         = tempInfo.ChipModelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eChipType}
            })

            tempCard:setClickCallback(function ( ... )
                local layer = require("GodDomain.GDM_ChipInfoLayer").new(slotId, function ( ... )
                    self:refreshPlaneSkill()
                    if self.mBgLayer.refreshPlayerAttrs then
                        self.mBgLayer:refreshPlayerAttrs()
                    end
                end)
                self:addChild(layer)
            end)
        end

        local tempSize = tempCard:getContentSize()
        local tempPoint = cc.p(centerPoint.x + (slotId - center) * tempSize.width * 1.1, centerPoint.y)
        tempCard:setPosition(tempPoint)
        self.mNodeRoot:addChild(tempCard)

        table.insert(self.mSlotNodeList, tempCard)
    end
end

-- 刷新匹配状态
function GodDomainStartScene:refreshMatchStatus(isMatched)
    if GodDomainHelper.Cache:get("GodDomainLeaderId") == EMPTY_ENTITY_ID or
        GodDomainHelper.Cache:get("GodDomainLeaderId") == NetworkResData:getPlayerInfo().PlayerId then
        self.mPPbtn:setEnabled(true)
    else
        self.mPPbtn:setEnabled(false)
    end

    if isMatched then
        self.mPPbtn:setTag(1)
        self.mPPbtn:setTitleText(TR("取消匹配"))
    else
        self.mPPbtn:setTag(0)
        self.mPPbtn:setTitleText(TR("开始匹配"))
    end
end

-- 处理状态
function GodDomainStartScene:dealWithState( )
    -- 判断当前状态
    if GodDomainHelper.Cache:get("GodDomainState") == 1 then
    elseif GodDomainHelper.Cache:get("GodDomainState") == 3 or GodDomainHelper.Cache:get("GodDomainState") == 2 then
        -- 已经连接了匹配战斗
        self.mPPbtn:setEnabled(false)

        GodDomainHelper:setUrl(self.mPageInfo.IP)
        GodDomainHelper:connect(
            function()
                if GodDomainHelper.Cache:get("GodDomainState") == 3 then
                    -- 手动通知进入战场页面
                    Notification:postNotification(GodDomainHelper.Events.eGodDomainEnterBattle)
                else
                    if not tolua.isnull(self) then
                        self:refreshMatchStatus(true)
                    end
                end
            end,
            function()
                if not tolua.isnull(self) then
                    if GodDomainHelper.Cache:get("GodDomainLeaderId") == EMPTY_ENTITY_ID or
                        GodDomainHelper.Cache:get("GodDomainLeaderId") == NetworkResData:getPlayerInfo().PlayerId then
                        self.mPPbtn:setEnabled(true)
                    else
                        self.mPPbtn:setEnabled(false)
                    end
                end
            end)
    elseif GodDomainHelper.Cache:get("GodDomainState") == 0 then
        self.mPPbtn:setTag(0)
        self.mPPbtn:setTitleText(TR("开始匹配"))
    end
end

-- 提示更新客户端
--[[
params:
    url: 新版本下载url
    rewardEnabled: 是否可领取奖励
--]]
function GodDomainStartScene:noticeUpdateClient(params)
    local messageBox 
    messageBox = require("Common.MessageBoxLayer").new({
        bgImage          = "c_43.png",
        closeBtnImage    = "",
        title            = TR("提示"),
        DIYUiCallback    = function(target, BgSprite, bgSize)
            local downloadUrl = params.url

            local tempListView = ccui.ListView:create()
            tempListView:setContentSize(cc.size(bgSize.width * 0.8, 180))
            tempListView:setPosition(cc.p(bgSize.width * 0.097, bgSize.height * 0.3))
            tempListView:setDirection(ccui.ScrollViewDir.horizontal)
            tempListView:setTouchEnabled(true)
            BgSprite:addChild(tempListView)
            
            local cellSize = cc.size(120, 180)
            -- 显示奖励内容
            local rewardList = AnalysisStrResList(GoddomainConfig.items[1].newClientReward)
            for i,v in ipairs(rewardList) do
                local cell = ccui.Layout:create()
                cell:setContentSize(cellSize)

                local tempCard = createCardNode({
                    resourceTypeSub = v.resourcetypeSub,
                    modelId         = v.modelId,
                    num             = v.count,
                    cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eName,CardShowAttr.eNum},
                    isTouch         = true,
                })
                local tempSize = tempCard:getContentSize()
                tempCard:setPosition(cc.p(tempSize.width / 2, 90))
                cell:addChild(tempCard)

                tempListView:pushBackCustomItem(cell)
            end
            -- 让listview 剧中显示
            tempListView:setPositionX((bgSize.width - cellSize.width * #rewardList) / 2)

            local noticeLabel = ui.newLabel({
                text        = TR("首次进入天空之城便可领取丰厚奖励!"),
                size        = 22,
                color       = ColorList.ccGreen,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            noticeLabel:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.68))
            BgSprite:addChild(noticeLabel)

            -- 判断是下载还是领奖
            if params.rewardEnabled then
                local rewardBtn = ui.newButton({
                    normalImage     = "c_76.png",
                    text            = TR("领 取"),
                    position        = cc.p(bgSize.width / 2, 120),
                    clickAction     = function()
                        LoadingWait:begin(self)
                        HttpRequest("GodDomain", "DrawFirstEnterReward", {}, function( retVal )
                            LoadingWait:ends()
                            if retVal and retVal.Status == 0 then
                                ShowRewardGoods(retVal.Value.BaseGetGameResourceList)

                                game.replaceScene(require("GodDomain.GodDomainStartScene").new())
                            end
                        end)
                        messageBox:removeFromParent()
                    end
                })
                BgSprite:addChild(rewardBtn)
            else
                -- 离开按钮或确定
                local isUrlValid = type(downloadUrl) == "string" and string.len(downloadUrl) > 0
                local cancelBtn = ui.newButton({
                    normalImage     = "c_76.png",
                    text            = isUrlValid and TR("认怂离开") or TR("确定"),
                    position        = isUrlValid and cc.p(bgSize.width * 0.3, 67) or cc.p(bgSize.width * 0.5, 120),
                    clickAction     = function()
                        game.replaceScene(require("Home.HomeScene").new())
                    end
                })
                BgSprite:addChild(cancelBtn)
        
                -- 下载按钮
                if isUrlValid then
                    local downloadBtn = ui.newButton({
                        normalImage     = "c_76.png",
                        text            = TR("下载开战"),
                        position        = cc.p(bgSize.width * 0.7, 120),
                        clickAction     = function()
                            game.replaceScene(require("Home.HomeScene").new())
                            -- 打开指定url
                            IPlatform:getInstance():openUrl(downloadUrl)
                        end
                    })
                    BgSprite:addChild(downloadBtn)
                end
            end
        end,
    })
    self:addChild(messageBox)
end

----------------------网络相关-------------------------
function GodDomainStartScene:requestTotalInfo( callBack )
    LoadingWait:begin(self)
    HttpRequest("GodDomainTotal", "GetInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            GodDomainHelper.Cache:set("GodDomainTeamModuleId", retVal.Value.GameModuleId or 0)
            GodDomainHelper.Cache:set("GodDomainState", retVal.Value.State or 0)

            if type(retVal.Value.LeaderId) ~= "table" or next(retVal.Value.LeaderId) == nil then
                GodDomainHelper.Cache:set("GodDomainLeaderId", EMPTY_ENTITY_ID)
            else
                GodDomainHelper.Cache:set("GodDomainLeaderId", retVal.Value.LeaderId[1].LeaderId)
                GodDomainHelper.Cache:set("GodDomainTeamModuleId", retVal.Value.LeaderId[1].GameModuleId)
            end

            if SocketManager.create then
                self.mRemainTime = retVal.Value.SessionState == 1 and retVal.Value.EndTime or NetworkResData:getCurrentTime()
                -- 添加定时更新 (避免重复创建计时器)
                self.mRemainTimeLabel:stopAllActions()
                schedule(self.mRemainTimeLabel, function() 
                    self.mPPbtn:setVisible(true)

                    local timeVal = self.mRemainTime - NetworkResData:getCurrentTime()
                    if timeVal > 0 then
                        self.mRemainTimeLabel:setString(string.format(TR("#F5F5F5本赛季倒计时: #8EF20D%s"), formatTime(timeVal)))
                    else
                        self.mRemainTimeLabel:setString(TR("#F5F5F5赛季结算中"))
                        -- 匹配按钮不可用
                        self.mPPbtn:setTitleText(TR("结算中"))
                        self.mPPbtn:setEnabled(false)
                    end
                end, 1)

                -- 获取时间后
                if retVal.Value.FirstEnterRewardState == 0 then
                    self:noticeUpdateClient({rewardEnabled = true})
                else
                    local _ = callBack and callBack()
                end
            else
                self:noticeUpdateClient({url = retVal.Value.GameVersionUrl})
            end

            if self.mBgLayer.refreshPlayerAttrs then
                self.mBgLayer:refreshPlayerAttrs()
            end
        end
    end)
end

function GodDomainStartScene:getData( callback )
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GetGodDomainData", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 页面数据
            self.mPageInfo = retVal.Value

            -- 保存飞行器信息
            GodDomainHelper:setMountInfo(retVal.Value)

            -- 保存队伍状态 10.12修改 wz 服务端修改了数据结构
            GodDomainHelper.Cache:set("GodDomainState", retVal.Value.State)
            if type(retVal.Value.LeaderId) ~= "table" or next(retVal.Value.LeaderId) == nil then
                GodDomainHelper.Cache:set("GodDomainLeaderId", EMPTY_ENTITY_ID)
            else
                GodDomainHelper.Cache:set("GodDomainLeaderId", retVal.Value.LeaderId[1].LeaderId)
            end

            self.mHangUpResetTime = retVal.Value.HangUpResetTime

            -- 刷新每日宝箱的红点
            self:refreshRedDot()

            if retVal.Value.State ~= 3 then
                -- 刷新队伍显示
                local _ = callback and callback()  
            end

            -- 刷新页面
            self:refreshLayer()

            -- 刷新飞机信息
            self:refreshPlaneInfo()
            self:refreshPlaneSkill()

            -- 处理State：状态增加为四种 0：初始状态 1：已存在队伍 2：匹配中 3：神域争霸游戏中
            self:dealWithState()
        end
    end)
end

-- 升级飞机
function GodDomainStartScene:PlaneLvUp()
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GodDomainPlaneLvUp", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 保存数据页面数据
            GodDomainHelper:setMountInfo(retVal.Value)

            -- 刷新飞机信息
            self:refreshPlaneInfo()

            -- 刷新货币显示
            if self.mBgLayer.refreshPlayerAttrs then
                self.mBgLayer:refreshPlayerAttrs()
            end
        end
    end)
end

-- 开始匹配
function GodDomainStartScene:StartMatch()
    self.mPPbtn:setEnabled(false)

    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "StartMatch", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            GodDomainHelper.Cache:set("GodDomainState", (retVal.Value and retVal.Value.State) or 2)
            if retVal.Value and retVal.Value.IP and self.mPageInfo then
                self.mPageInfo.IP = retVal.Value.IP
            end
            self:dealWithState()
        else
            self:refreshMatchStatus(false)
            if not tolua.isnull(self.mPPbtn) then
                self.mPPbtn:setEnabled(true)
            end
        end
    end)
end

-- 给某个卡槽上阵技能
function GodDomainStartScene:requestCombatSkill( slotIdx, id )
    LoadingWait:begin(self)
    HttpRequest("GoddomainChip", "GodDomainMountInlayChip", {id, slotIdx}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if IdIsValid(id) then
                local tempChipInfo = NetworkResData:getChipInfoById(id)
                tempChipInfo.MountModelId = GodDomainHelper:getMountModelId()
            else
                local tempSlotInfo = GodDomainHelper:getChipInfoBySlot(slotIdx)
                local tempChipInfo = NetworkResData:getChipInfoById(tempSlotInfo.ChipId)
                tempChipInfo.MountModelId = 0
            end

            GodDomainHelper:setMountChipSlotInfo(retVal.Value.SlotInfo)
            self:refreshPlaneSkill()
        end
    end)
end

return GodDomainStartScene