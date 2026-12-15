--[[
    文件名：GGZJHomeScene
	描述：  过关斩将
	创建人：yangke (大)
	创建时间：2014.09.23
-- ]]

local Ctrl = require("Common.Ctrl")
require("Config.GgzjConfig")

local GGZJHomeScene = class("GGZJHomeScene", function()
    return ui.newScene("GGZJHomeScene")
end)

local cache = require("Common.PlayerCacheData")
local formationPosCount = 6

--[[
-- [params]:
--  {
--      [closeCallBack]
--      [showVSAction]
--  }
-- ]]
function GGZJHomeScene:ctor(params)
    params = params or {}
    self.mIsShowVSAction = params.showVSAction
    local tmpFunction = params.closeCallBack
    self.mCloseCallBack = tmpFunction

    -- 关闭前检查阵容是否改变
    params.closeCallBack = function()
        local function formationReady(res)
            LoadingWait:ends()
            if tmpFunction then
                tmpFunction()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end

        if self:isFormationChanged() == true and #self.mCloneFormation > 0 then
            LoadingWait:begin(self)
            HttpRequest("GGZJ", "FormationChang", self.mCloneFormation, formationReady)
        else
            formationReady()
        end
    end

    -- 本地数据
    self.mCloneFormation = {}   -- 阵容信息
    local formation = NetworkResData:getFormationInfo(true)
    self.mSlotInfo = formation.SlotInfos

    -- 招募佣兵的战力
    self.mShareHeroFAP = 0

    -- 界面
    self:createUI(params)
end

function GGZJHomeScene:onExit()
    self:killTimer()
end

function GGZJHomeScene:createUI(params)
    self.mBgLayer = require("Common.CommonBgLayer").new({
        title           = TR("勇闯金库"),
        bgSprite        = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        useBgAsParent   = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond, ResourcetypeSub.eSTA,},
        returnAction    = params.closeCallBack,
    })
    self.mBgLayer:setPosition(0, 0)
    self:addChild(self.mBgLayer)

    -- 背景图
    self.mBgSprite = self.mBgLayer.mBgSprite
    -- 背景图大小
    local bgSize = self.mBgLayer.mBgSize

    local bgFrameSprite = cc.Sprite:create("ggzj_7.jpg")
    bgFrameSprite:setPosition(bgSize.width / 2, 10)
    bgFrameSprite:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(bgFrameSprite)

    -- 开战按钮
    self.mBtnFight = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("战斗"),
        fontSize    = 28,
        outlineColor= ColorList.ccOutline,
        position    = cc.p(bgSize.width / 2, 50),
        clickAction = function ()
            cache:set("GGZJAutoFlag", false, -1)
            self.mSetControlStatusByFlag()
            self:onFightBtnClicked()
        end
    }
    self.mBgSprite:addChild(self.mBtnFight)

    -- 消耗耐力
    local tmpLabel = ui.newLabel{
        text = string.format(TR("消耗耐力:%s%s"),ColorList.green,GgzjConfig.items[1].fightSTASuccessful),
        x = 70,
        y = 70,
        font = _FONT_PANGWA,
        needOutLine = true,
    }
    self.mBtnFight:addChild(tmpLabel)

    -- 倒计时文字
    self.mTimeLabel = ui.newLabel{
        x       = bgSize.width / 2 + 20,
        y       = 60,
    }
    self.mBgSprite:addChild(self.mTimeLabel)

    -- 顶部信息视图
    self.mTopInfoView = self:createTopInfoView()
    self.mTopInfoView:setPosition(cc.p(0, bgSize.height - 110))
    self.mBgSprite:addChild(self.mTopInfoView)

    -- 右边阵容视图
    self.mRightFormation = self:createRightFormationView()
    self.mBgSprite:addChild(self.mRightFormation)

    -- 左边阵容视图
    self.mLeftFormation = self:createLeftFormationView()
    self.mBgSprite:addChild(self.mLeftFormation)

    self.mBoxReward = self:createBoxRewardView()
    self.mBgSprite:addChild(self.mBoxReward)

    -- 设置拖动位置交换时回调
    self.mLeftFormation:setSwitchCallBack(handler(self, self.onSwitchCallBack))

    self.mFlagSprite = cc.Sprite:create("ggzj_16.png")
    self.mFlagSprite:setPosition(bgSize.width * 0.75, 50)
    self.mFlagSprite:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(self.mFlagSprite)

    --根据自动战斗标志改变控件状态
    self.mSetControlStatusByFlag = function()
        local flag = cache:get("GGZJAutoFlag")
        self.mAutoFightTipLabel:stopAllActions()

        if not flag then  --没开启
            self.mAutoFightFlagLabel:setString(TR("关闭"))
            self.mAutoFightTipLabel:setString("")
        else  --开启
            self.mAutoFightFlagLabel:setString(TR("开启"))
            local time = 3
            self.mAutoFightTipLabel:setString(string.format(TR("%d秒后自动战斗"), time))
            schedule(self.mAutoFightTipLabel,function ()
                time = time - 1
                if time <= 0 then
                    self.mAutoFightTipLabel:stopAllActions()
                    self.mAutoFightTipLabel:setString("")
                    self:onFightBtnClicked()
                    return
                end
                self.mAutoFightTipLabel:setString(string.format(TR("%d秒后自动战斗"), time))
            end, 1)
        end
    end

    -- 自动战斗按钮
    self.mAutoFightBtn = ui.newButton{
        normalImage = "c_50028.png",
        outlineColor= ColorList.ccOutline,
        position    = cc.p(950, 430),
        scale = 0.8,
        clickAction = function()
            local flag = cache:get("GGZJAutoFlag")
            cache:set("GGZJAutoFlag", not flag, -1)
            self.mSetControlStatusByFlag()
        end
    }
    self.mBgSprite:addChild(self.mAutoFightBtn)
    --自动战斗是否开启标签
    self.mAutoFightFlagLabel = ui.newLabel{
        size = 20,
        text = "",
        x = self.mAutoFightBtn:getContentSize().width / 2,
        y = -10,
        align = ui.TEXT_ALIGN_CENTER,
        font = _FONT_PANGWA,
        needOutLine = true,
        --needShadow = true,
    }
    self.mAutoFightBtn:addChild(self.mAutoFightFlagLabel)

    --自动战斗倒计时提示标签
    self.mAutoFightTipLabel = ui.newLabel{
        size = 20,
        text = "",
        x = self.mAutoFightBtn:getContentSize().width / 2,
        y = -32,
        align = ui.TEXT_ALIGN_CENTER,
        font = _FONT_PANGWA,
        needOutLine = true,
        --needShadow = true,
    }
    self.mAutoFightBtn:addChild(self.mAutoFightTipLabel)
end

function  GGZJHomeScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
        -- 开放时间判断
        if not self:isGGZJActive() then
            self:setIsActive(false,  NetworkResData:getServerData())

            -- 休战期间
            for i = 1, formationPosCount do
                local heroInfo = self.mSlotInfo[i]

                if heroInfo and heroInfo.HeroModelId ~= INVALID_NUMBER then
                    self.mLeftFormation:setHero(i, heroInfo)
                else
                    self.mLeftFormation:setHero(i)
                end
            end

            -- 设置个人信息
            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self.mTopInfoView:setLeftInfo({
                ServerName  = serverInfo["ServerName"],
                FAP         = playerInfo["FAP"] + self.mShareHeroFAP,
                Name        = playerInfo["PlayerName"],
                Lv          = playerInfo["Lv"],
                HeroModelId = playerInfo.HeadImageId,
                FashionModelId = NetworkResData:getPlayerInfo().FashionModelId,
                PVPInterLv = NetworkResData:getPlayerInfo().PVPInterLv
            })
        else
            self:setIsActive(true)

            -- 服务端数据
            self:requestBaseInfo()
        end

        -- 执行该页面当前的新手引导
        self:correctGuideEventId()
        self:executeGuide()
    end
end

-- 创建顶部界面
function GGZJHomeScene:createTopInfoView()
    local topView = cc.Node:create()

    local bgWidth = self.mBgLayer.mBgSize.width

    -- "VS"
    local sprite = cc.Sprite:create("ggzj_2.png")
    sprite:setPosition(bgWidth / 2, 0)
    topView:addChild(sprite)

    ----------------------------------------------------
    -- 圆圈BathNode
    local circleBathNode = cc.SpriteBatchNode:create("ggzj_3.png", 2)
    topView:addChild(circleBathNode)
    -- 左边圈圈
    local sprite = cc.Sprite:createWithTexture(circleBathNode:getTexture())
    sprite:setPosition(70, 0)
    circleBathNode:addChild(sprite)
    -- 右边圈圈
    local sprite = cc.Sprite:createWithTexture(circleBathNode:getTexture())
    sprite:setPosition(bgWidth - 70, -100)
    circleBathNode:addChild(sprite)

    -- "关卡"
    local sprite = cc.Sprite:create("ggzj_4.png")
    sprite:setPosition(70, 15)
    topView:addChild(sprite)

    -- 刷新对手按钮
    local btnRefreshNPC = ui.newButton{
        normalImage = "ggzj_18.png",
        outlineColor= ColorList.ccOutline,
        position    = cc.p(bgWidth - 70, 0),
        clickAction = handler(self, self.onBtnRefreshNPCClicked),
    }
    self.mBaseNodeOfRefreshButton = cc.Node:create()
    self.mBaseNodeOfRefreshButton:addChild(btnRefreshNPC)
    topView:addChild(self.mBaseNodeOfRefreshButton)

    -- 检查服务器是否开启VIP
    if not NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
        btnRefreshNPC:setVisible(false)
    end

    -- 问号按钮
    local btnRule = ui.newButton{
        normalImage = "ggzj_5.png",
        position    = cc.p(bgWidth - 70, -100),
        clickAction = function ( ... )
            require("Data.Rule")
            ui.showRole(RuleDescription.eGGZJ.desInfor)
        end
    }
    topView:addChild(btnRule)

    -- 奖励预览
    local rewardsPreviewBtn = ui.newButton{
        normalImage = "dwdh_11.png",
        position    = cc.p(bgWidth - 70, -190),
        clickAction = function()
            require("Config.GgzjRewardViewModel")
            self:addChild(require("GGZJ.GGZJRewardsPreviewLayer").new(GgzjRewardViewModel.items))
        end
    }
    topView:addChild(rewardsPreviewBtn)

    -- 关卡进度: n/10
    local roundLabel = ui.newLabel{
        text    = "0/15",
        font    = _FONT_PANGWA,
        size    = 26,
        x       = 70,
        y       = -15,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
    }
    topView:addChild(roundLabel)

    ----------------------------------------------------
    -- 名字/战力底图BatchNode
    local frameBatchNode = cc.SpriteBatchNode:create("c_12.png", 4)
    topView:addChild(frameBatchNode)

    -- X坐标
    local xPos = {
        [1] = 180,
        [2] = bgWidth / 2 + 200,
    }
    local ctrls = {}
    for index, x in ipairs(xPos) do
        -- Y坐标
        local config = {
            [1] = {
                y   = 0,
                text= TR("服务器"),
            },
            [2] = {
                y   = -30,
                text= TR("战斗力"),
            },
        }

        local inforParentNode = cc.Node:create()
        topView:addChild(inforParentNode)
        for _, v in ipairs(config) do
            local label = ui.newLabel{
                text    = v.text,
                font    = _FONT_PANGWA,
                x       = x,
                y       = v.y,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                outlineSize  = 2,
            }
            inforParentNode:addChild(label)

            local sprite = cc.Sprite:create("c_12.png")
            sprite:setPosition(x + 115, v.y)
            sprite:setScale(0.85)
            inforParentNode:addChild(sprite)
        end

        -- 服务器名
        local serverLabel = ui.newLabel{
            text = "",
            x       = x + 55,
            y       = config[1].y,
            font    = _FONT_PANGWA, --_FONT_DEFAULT,
            color   = ColorList.ccGold, --cc.c3b(0xF5, 0xC5, 0x35),
            needOutLine = true,
        }
        serverLabel:setAnchorPoint(cc.p(0, 0.5))
        inforParentNode:addChild(serverLabel)
        -- 战斗力数字
        local powerLabel = ui.newLabel{
            text = "",
            x       = x + 55,
            y       = config[2].y,
            font    = _FONT_PANGWA, --_FONT_DEFAULT,
            color   = ColorList.ccGold, --cc.c3b(0xF5, 0xC5, 0x35),
            needOutLine = true,
        }
        powerLabel:setAnchorPoint(cc.p(0, 0.5))
        inforParentNode:addChild(powerLabel)

        -- 玩家等级
        local levelLabel = ui.newLabel{
            text    = "",
            x       = x,
            y       = 35,
            size    = 27,
            font    = _FONT_PANGWA,
            -- color   = cc.c3b(230, 230, 160),
            color   = cc.c3b(255, 255, 0),
            --needShadow = true,
            outlineColor = ColorList.ccOutline,
            outlineSize  = 2,
        }
        -- levelLabel:setScaleX(0.75)
        inforParentNode:addChild(levelLabel)

        -- 玩家名字
        local nameLabel = ui.newLabel{
            text    = "",
            x       = x + 45,
            y       = 35,
            size    = 26,
            --needShadow = true,
            color   = ColorList.ccGreen,
            needOutLine = true,
            font    = _FONT_PANGWA,
        }
        nameLabel:setScaleX(0.9)
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        inforParentNode:addChild(nameLabel)

        -- 保存
        ctrls[index] = {
            node        = inforParentNode,
            serverLabel = serverLabel,
            powerLabel  = powerLabel,
            levelLabel  = levelLabel,
            nameLabel   = nameLabel,
        }
    end

    -- 左边玩家头像
    local card = require("Common.CardNode").new{
        isTouchEnabled = false,
    }
    card:setPosition(bgWidth / 2 - 110, 0)
    ctrls[1].node:addChild(card)
    ctrls[1].card = card

    -- 右边玩家头像
    local card = require("Common.CardNode").new{
        isTouchEnabled = false,
    }
    card:setPosition(bgWidth / 2 + 110, 0)
    ctrls[2].node:addChild(card)
    ctrls[2].card = card

    ctrls[2].passedLabel = ui.newLabel{
        text    = TR(""),
        x       = bgWidth / 2 + 250,
        y       = 0,
        size    = 25,
        font    = _FONT_PANGWA,
        needOutLine = true,
    }
    ctrls[2].passedLabel:setAnchorPoint(cc.p(0.5, 0.5))
    topView:addChild(ctrls[2].passedLabel)

    -- tips
    local tips = ui.newLabel{
        text    = TR("可拖动佣兵上阵或改变阵型"),
        color   = ColorList.ccBlue,
        size    = 22,
        x       = 100,
        y       = -110,
        --needShadow = true,
        needOutLine = true,
        font    = _FONT_PANGWA,
        outlineColor = ColorList.ccOutline,
    }
    tips:setAnchorPoint(cc.p(0, 0.5))
    topView:addChild(tips)

    ----------------------------------------------------
    -- 挑战次数 ❤ ❤ ❤
    local timesLabel = ui.newLabel{
        text    = TR("挑战次数:"),
        size    = 24,
        font    = _FONT_PANGWA,
        x       = bgWidth / 2,
        y       = -80,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        --outlineSize  = 2,
    }
    timesLabel:setAnchorPoint(cc.p(1, 0.5))
    topView:addChild(timesLabel)

    -- 设置玩家信息
    local function setPlayerInfo(ctrls, info)
        local function setInfo()
            ctrls.card:setHero({
                HeroModelId = info.HeroModelId,
            }, {CardShowAttr.eBorder,CardShowAttr.eRank}, false, nil, info.FashionModelId,info.PVPInterLv)

            ctrls.serverLabel:setString(info["ServerName"])
            ctrls.powerLabel:setString(info["FAP"])
            ctrls.levelLabel:setString(info["Lv"])
            ctrls.nameLabel:setString(info["Name"])
        end

        local fadeOut = cc.FadeOut:create(0.15)
        local fadeIn  = cc.FadeIn:create(0.25)

        setInfo()
        local act = cc.Sequence:create(fadeOut, cc.CallFunc:create(setInfo), fadeIn)
        ctrls.card:runAction(act:clone())

        local act = cc.Sequence:create(fadeOut, fadeIn)
        ctrls.serverLabel:runAction(act:clone())
        ctrls.powerLabel:runAction(act:clone())
        ctrls.levelLabel:runAction(act:clone())
        ctrls.nameLabel:runAction(act:clone())
    end

    -- 设置左边玩家信息(自身)
    function topView.setLeftInfo(_, info)
        setPlayerInfo(ctrls[1], info)
    end

    -- 设置右边玩家信息
    function topView.setRightInfo(_, info)
        local isPassed = (type(info) ~= "table")
        ctrls[2].node:setVisible(not isPassed)
        ctrls[2].passedLabel:setVisible(isPassed)
        if type(info) == "table" then
            setPlayerInfo(ctrls[2], info)
        elseif info == 0 then
            ctrls[2].passedLabel:setString(TR("恭喜已通关"))
        else
            ctrls[2].passedLabel:setString(string.format(TR("%s为休战时间"), "23:50-24:00"))
        end
    end

    local maxTime = GgzjConfig.items[1].perNodeDareNumMax
    -- ❤ ❤ ❤ BatchNode
    local heartBatchNode = cc.SpriteBatchNode:create("ggzj_1.png", maxTime)
    topView:addChild(heartBatchNode)
    -- 用来保存 ❤ ❤ ❤
    local heartNodes = {}

    -- 设置剩余挑战次数 ❤ ❤ ❤
    function topView.setFightCount(_, cnt)
        -- FWQ返回的已战斗次数(用最大次数减去)
        cnt = maxTime - cnt

        local cache = require("Common.PlayerCacheData")
        local lastCnt = cache:get("GGZJHomeScene.fight_chance") or cnt
        cache:set("GGZJHomeScene.fight_chance", cnt, 0)

        -- 挑战次数不足
        if cnt == 0 then
            timesLabel:setString(TR("挑战失败"))
            self.mBtnFight:setVisible(false)
            self.mAutoFightBtn:setVisible(false)
            cache:set("GGZJAutoFlag", false, -1)
        end

        -- 删除旧的节点
        for i = 1, #heartNodes do
            heartNodes[i]:removeFromParent(true)
        end
        heartNodes = {}

        if lastCnt < cnt then
            lastCnt = cnt
        end

        for i = 1, lastCnt do
            local heart = cc.Sprite:createWithTexture(heartBatchNode:getTexture())
            heart:setPosition(bgWidth / 2 + 40 * i - 20, -80)
            heartBatchNode:addChild(heart)
            heartNodes[i] = heart
        end

        ---- 重设❤❤❤数量
        if cnt < #heartNodes then
            -- 挑战次数减少，❤渐隐
            for i = cnt + 1, #heartNodes do
                local tmp = heartNodes[i]

                if tmp then
                    function shade(_)
                        -- 抖动后删除自身
                        self:shadeSprite(tmp, function()
                            local act = cc.Sequence:create(
                                cc.FadeOut:create(1),
                                cc.CallFunc:create(function()
                                    tmp:removeFromParent(true)
                                end))
                            tmp:runAction(act)
                        end)
                    end

                    -- 放大后抖动
                    local act = cc.Sequence:create(
                        cc.ScaleTo:create(0.07, 2),
                        cc.CallFunc:create(shade)
                    )
                    tmp:runAction(act)
                end
            end

            while heartNodes[cnt + 1] do
                table.remove(heartNodes, cnt + 1)
            end
        end
    end

    local cache = require("Common.PlayerCacheData")
    local lastCnt = cache:get("GGZJHomeScene.fight_chance")
    if lastCnt then
        topView:setFightCount(maxTime - lastCnt)
    end

    ----------------------------------------------------
    -- 设置关卡进度
    function topView.setCurRound(_, curRound, maxRound)
        maxRound = maxRound or GgzjConfig.items[1].nodeTotal
        if curRound == 0 then
            roundLabel:setString(TR("已通关"))
            self.mBaseNodeOfRefreshButton:setVisible(false)
            self.mBtnFight:setVisible(false)
            self.mAutoFightBtn:setVisible(false)
            cache:set("GGZJAutoFlag", false, -1)
            tips:setVisible(false)
            timesLabel:setVisible(false)
            for i = 0, #heartNodes do
                if not tolua.isnull(heartNodes[i]) then
                    heartNodes[i]:removeFromParent(true)
                end
            end
            heartNodes = {}
        elseif curRound > 0 then
            roundLabel:setString(string.format("%d/%d", curRound, maxRound))
            tips:setVisible(true)
            timesLabel:setVisible(true)
        else
            self.mBaseNodeOfRefreshButton:setVisible(false)
            self.mBtnFight:setVisible(false)
            self.mAutoFightBtn:setVisible(false)
            cache:set("GGZJAutoFlag", false, -1)
            tips:setVisible(false)
            timesLabel:setVisible(false)
            roundLabel:setString(TR("未开始"))
        end
    end

    return topView
end

-- 创建左边阵容界面
function GGZJHomeScene:createLeftFormationView()
    --[[
    -- @ 设置主将信息
    --      leftView:setHero(idx, heroInfo)
    --
    -- @ 交换主将位置
    --      leftView:switchHero(idx1, idx2)
    --
    -- @ 设置交换主将位置后回调函数  拖动主将交换位置调用:callBackFunction(idx1, idx2)
    --      leftView:setSwitchCallBack(callBackFunction)
    --
    -- @ 显示/隐藏 招募按钮
    --      leftView:showHireBtn(isShow)
    -- ]]
    local leftView = cc.Node:create()

    -- 保存主将信息
    leftView.heroes = {}

    -- 主将位置
    local pos = {
        [1] = cc.p(455, 250),
        [2] = cc.p(395, 157),
        [3] = cc.p(335, 57),
        [4] = cc.p(315, 250),
        [5] = cc.p(240, 157),
        [6] = cc.p(160, 57),
        [7] = cc.p(122, 280)
    }
    -------------------------位置---------------------------
    -- 位置标识
    local batchNode = cc.SpriteBatchNode:create("bz_1.png", 7)
    leftView:addChild(batchNode)
    for i = 1, #pos do
        local sprite = cc.Sprite:createWithTexture(batchNode:getTexture())
        sprite:setScale(0.6 * self:getScaleByDistance(pos[i].y))
        sprite:setPosition(pos[i])
        batchNode:addChild(sprite)
    end

    -------------------------主将---------------------------
    -- 查找主将所在位置
    local function findHeroIdx(heroAni)
        for i = 1, #pos do
            if heroAni == leftView.heroes[i] then
                return i
            end
        end
    end

    -- 拖动主将结束，检查是否交换位置
    local function onTouchEnd(heroAni)
        local x, y = heroAni:getPosition()
        local targetPos, minDistance = findHeroIdx(heroAni), 9999999
        local curPos = targetPos

        -- 如果招募按钮可见，则不能移动到招募按钮所在位置(最后一个位置)
        local canMoveCount = leftView.btnHire:isVisible() == true and (#pos - 1) or #pos

        for i = 1, canMoveCount do
            local distance = math.pow(x - pos[i].x, 2) + math.pow(y - pos[i].y, 2)
            if distance < minDistance and distance < 10000 then
                targetPos = i
                minDistance = distance
            end
        end

        -- 新手引导检查
        if self._guide_drag_to then
            if targetPos ~= self._guide_drag_to then
                targetPos = curPos
            end
        end

        if (curPos == 7 and self.mCloneFormation[targetPos] == 1)
            or (targetPos == 7 and self.mCloneFormation[curPos] == 1)  then
            ui.showFlashView{parent = self, text = TR("主角不能下阵") }
            targetPos = curPos
        end
        leftView:switchHero(curPos, targetPos)
        if self._guide_drag_to then
            if self._guide_drag_to == targetPos then
                self._guide_drag_to = nil
                self:nextStep(295)
            end
        end
    end

    ---@ 设置指定位置的主将形象
    --  info 为nil时只删除旧形象不创建新形象
    function leftView.setHero(_, idx, info)
        -- 删除旧的节点
        if not tolua.isnull(leftView.heroes[idx]) then
            leftView.heroes[idx]:removeFromParent()
        end

        if not info then
            return
        end

        local heroModel = HeroModel.items[info.HeroModelId]
        local figureName = heroModel.largePic
        if heroModel.specialType == 255 then  -- 主角
            local fashionModelId = NetworkResData:getPlayerInfo().FashionModelId
            if fashionModelId and FashionModel.items[fashionModelId] then
                figureName = FashionModel.items[fashionModelId].actionPic
            end
        end

        local tempHeroInfo = NetworkResData:getHero(info.HeroId)
        if tempHeroInfo and tempHeroInfo.DemonFashionModelId and ModelIdIsValid(tempHeroInfo.DemonFashionModelId) then
            local tempFashionModel = DemonFashionModel.items[tempHeroInfo.DemonFashionModelId]
            if tempFashionModel then
                figureName = tempFashionModel.actionPic
            end
        end

        local ZOrderNormal = (idx - 1) % 3
        local heroAni
        heroAni = figure.createFigure({
            figureName  = figureName,
            parent      = leftView,
            position    = pos[idx],
            scale       = self:getHeroScale(pos[idx].y),
            clickAction = function(event, x, y, contains, cardNode, touch)
                if self.mIsActive == false then
                    return false
                end
            --处理拖动事件
                if event == "moved" then
                    --获取移动坐标
                    local x, y = heroAni:getPositionX() + touch:getDelta().x,
                    heroAni:getPositionY() + touch:getDelta().y
                    heroAni:setPosition(x, y)
                elseif event == "ended" then
                    heroAni:setLocalZOrder(ZOrderNormal)
                    onTouchEnd(heroAni)
                elseif event == "begin" then
                    --设置较大Z序
                    heroAni:setLocalZOrder(10)
                end
            end})

        -- 名称
        local bgSprite = cc.Sprite:create("jchd_5.png")
        bgSprite:setRotationSkewX(180)
        bgSprite:setScale(2.2)
        bgSprite:setPosition(50, 400)
        heroAni:addChild(bgSprite)

        -- 获取主将名字
        require("Config.HeroModel")
        local model = HeroModel.items[info.HeroModelId]
        -- 获取主将突破等级
        -- 系统佣兵使用step字段，公会佣兵使用Step字段，再则是自己的佣兵....
        local step = info["step"] or info["Step"]
        if not step then
            if info["HeroId"] then
                step = tempHeroInfo.Step
            end
            step = step or 0
        end
        local nameLabel = ui.newLabel{
            text    = model.name .. string.format("+%s", step),
            color   = GetColorByQuality(model.quality, 1,true),
            size    = 55,
            font    = _FONT_PANGWA,
            needOutLine = true,
        }
        nameLabel:setPosition(50, 400)
        heroAni:addChild(nameLabel)

        -- 重写setPosition (根据Y坐标设置缩放大小)
        local _setPosition = heroAni.setPosition
        function heroAni.setPosition(heroAni, x, y)
            local yPos = y
            if type(x) == "table" then
                yPos = x.y
            else
                x = cc.p(x, y)
            end
            heroAni:setScale(self:getHeroScale(yPos))
            _setPosition(heroAni, x.x, x.y)
        end
        heroAni:setLocalZOrder(ZOrderNormal)
        heroAni:setPosition(pos[idx])

        -- 保存节点
        leftView.heroes[idx] = heroAni
    end

    -- 移动主将
    local function moveHero(hero, toIdx)
        local mov = cc.MoveTo:create(0.2, pos[toIdx])
        local func = cc.CallFunc:create(function()
            hero:setPosition(pos[toIdx])
            hero:setLocalZOrder((toIdx - 1) % 3)
        end)

        local act = cc.Sequence:create(mov, func)
        hero:runAction(act)
    end

    ---@ 交换主将
    function leftView.switchHero(_, idx1, idx2)
        if idx1 < 1 or idx1 > #pos then
            return
        elseif idx2 < 1 or idx2 > #pos then
            return
        end
        local hero1 = leftView.heroes[idx1]
        local hero2 = leftView.heroes[idx2]

        if hero1 then
            -- hero1移动
            moveHero(hero1, idx2)
        end
        if idx2 ~= idx1 and hero2 then
            -- hero2移动
            moveHero(hero2, idx1)
        end

        -- 回调
        if idx2 ~= idx1 then
            leftView.heroes[idx1], leftView.heroes[idx2] = hero2, hero1
            local _  = leftView.switchCallBack and leftView.switchCallBack(idx1, idx2)
        end
    end

    ---@ 设置交换主将后调用函数
    function leftView.setSwitchCallBack(_, func)
        leftView.switchCallBack = func
    end

    -- 招募按钮
    leftView.btnHire = ui.newButton{
        normalImage = "bz_1.png",
        text        = TR("招募佣兵"),
        fontSize    = 36,
        position    = pos[#pos],
        outlineColor= ColorList.ccOutline,
        clickAction = function()
            -----------------新手引导-----------------
            self:nextStep(292)
            -----------------------------------------
            if self.mIsActive == false then
                return ui.showFlashView{parent = self, text = TR("休战中")}
            end
            local formationReady = function(res)
                LoadingWait:ends()
                if res and res.Status == 0 then
                    for i, v in ipairs(self.mCloneFormation) do
                        self.mBaseInfo["Formation" .. i] = v
                    end

                    self.mGGZJHeroHireLayer = require("GGZJ.GGZJHeroHireLayer").new{
                        successCallback = function()
                            self.mGGZJHeroHireLayer = nil
                            self:requestBaseInfo()
                            self:executeGuide()
                        end,
                        onCloseCallback = function(layer)
                            self.mGGZJHeroHireLayer = nil
                            layer:removeFromParent()
                        end,
                    }
                    self:addChild(self.mGGZJHeroHireLayer)
                end
            end

            LoadingWait:begin(self)
            -- 检查是否需要修改阵容
            if self:isFormationChanged() == true then
                HttpRequest("GGZJ", "FormationChang", self.mCloneFormation, formationReady)
            else
                formationReady({
                    Status = 0,
                })
            end
        end
    }
    leftView.btnHire:setScale(0.6)
    leftView:addChild(leftView.btnHire, 1)

    ---@ 显示/隐藏招募按钮
    function leftView.showHireBtn(_, isShow)
        leftView.btnHire:setVisible(isShow)
    end

    --- @ 获取对应位置坐标
    function leftView.getIndexPos(_, idx)
        return pos[idx]
    end

    return leftView
end

function GGZJHomeScene:createRightFormationView()
    local rightView = cc.Node:create()

    -- 主将位置
    local pos = {
        [1] = cc.p(CONFIG_SCREEN_WIDTH - 455, 250),
        [2] = cc.p(CONFIG_SCREEN_WIDTH - 395, 157),
        [3] = cc.p(CONFIG_SCREEN_WIDTH - 335, 57),
        [4] = cc.p(CONFIG_SCREEN_WIDTH - 315, 250),
        [5] = cc.p(CONFIG_SCREEN_WIDTH - 240, 157),
        [6] = cc.p(CONFIG_SCREEN_WIDTH - 160, 57),
    }

    local heroNodes = {}

    function rightView.replaceHeroes(_, formationInfo, name)
        for i, node in ipairs(heroNodes) do
            node:stopAllActions()
            local fadeOut = cc.FadeOut:create(0.3)
            local call = cc.CallFunc:create(function()
                node:removeFromParent(true)
            end)
            node:runAction(cc.Sequence:create(fadeOut, call))
        end

        formationInfo = formationInfo or {}

        -- 清空
        heroNodes = {}

        -- 创建新主将
        for i, v in ipairs(formationInfo) do
            local ZOrderNormal = (i - 1) % 3

            local heroModel = HeroModel.items[v.HeroModelId]
            local figureName = heroModel.largePic
            if heroModel.specialType == 255 then  -- 主角
                local fashionModelId = formationInfo.FashionModelId
                if fashionModelId and FashionModel.items[fashionModelId] then
                    figureName = FashionModel.items[fashionModelId].actionPic
                end
            end

            local heroAni
            heroAni = figure.createFigure({
                figureName = figureName,
                step        = v["Step"],
                parent      = rightView,
                position    = cc.p(CONFIG_SCREEN_WIDTH, CONFIG_SCREEN_HEIGHT - 410),
                scale       = self:getHeroScale(pos[v["Formation"]].y),
                clickAction = function(event, x, y, contains, cardNode, touch)
                end})

            heroAni:setLocalZOrder(ZOrderNormal)
            heroAni:setRotationSkewY(180)

            -- 名称底图
            local bgSprite = cc.Sprite:create("jchd_5.png")
            bgSprite:setRotation(180)
            bgSprite:setScale(2.2)
            bgSprite:setPosition(-50, 400)
            heroAni:addChild(bgSprite)

            -- 英雄名称
            require("Config.HeroModel")
            local model = HeroModel.items[v["HeroModelId"]]

            local tmpString
            if model.specialType == 255 then
                tmpString = name .. string.format("+%d", v["Step"])
            else
                tmpString = model.name .. string.format("+%d", v["Step"])
            end
            local nameLabel = ui.newLabel{
                text    = tmpString,
                color   = GetColorByQuality(model.quality, 1,true),
                size    = 55,
                scale   = 1 / heroAni:getScale(),
                font    = _FONT_PANGWA,
                needOutLine = true,
            }
            nameLabel:setRotationSkewY(180)
            nameLabel:setPosition(-50, 400)
            heroAni:addChild(nameLabel)

            heroNodes[i] = heroAni

            local action = cc.JumpTo:create(0.5, pos[v["Formation"]], 150, 1)
            heroAni:runAction(action)
        end
    end

    return rightView
end

function GGZJHomeScene:createBoxRewardView( ... )
    local node = cc.Node:create()
    node:setPosition(cc.p(self.mBgLayer.mBgSize.width / 2,220))

    local tempTab = {}
    for k,v in pairs(GgzjBoxRewardRelation.items) do
        table.insert(tempTab,v)
    end

    table.sort(tempTab,function ( l,r )
        return l.nodeModelID < r.nodeModelID
    end)

    function node.setBoxReward( ... )
        if not tolua.isnull(node) then
            node:removeAllChildren()
        end
    
        local nextBox
        for i,v in ipairs(tempTab) do
            if v.nodeModelID > self.mBaseInfo.BoxProcess then
                nextBox = v.nodeModelID
                break
            end
        end

        if not nextBox then
            -- 已经领取完了
            return
        end

        local curNodeId = self.mBaseInfo.NodeId
        -- 已经打完了所有节点
        if curNodeId == 0 then
            curNodeId = table.maxn(GgzjBoxRewardRelation.items) + 1
        end

        local function runShake( node )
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

            node:runAction(cc.RepeatForever:create(act))
        end

        node:setScale(0)
        node:runAction(cc.ScaleTo:create(0.25,1))

        local boxSprite = ui.newButton({
            normalImage = "ggzj_21.png",
            clickAction = function ( pSender )
                if curNodeId > nextBox then
                    self:requestBoxReward(nextBox)
                else
                    local layer = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        title = TR("奖励"),
                        closeBtnImage = "c_15.png",
                        middleBtnTitle = TR("确定"),
                        middleBtnCallback = function(target)
                            target:removeFromParent()
                        end,
                    })
                    self:addChild(layer)

                    layer:showGetGameResoureList(GgzjBoxRewardRelation.items[nextBox].reward,TR("获得胜利过后获得奖励："))
                end
            end
        })
        node:addChild(boxSprite)

        if curNodeId > nextBox then
            runShake(boxSprite)
        end

        local progressLabel = ui.newLabel({
            text    = string.format(TR("%s%d%s胜宝箱"),curNodeId > nextBox and ColorList.green or ColorList.red,nextBox,ColorList.green),
            font    = _FONT_PANGWA,
            size    = 30,
            needOutLine = true,
        })
        progressLabel:setPosition(cc.p(0,-60))
        node:addChild(progressLabel)
    end
    return node
end

-- 根据Y坐标获取获取主将缩放大小
function GGZJHomeScene:getHeroScale(yPos)
    return 0.35 * self:getScaleByDistance(yPos)
end

-- 根据Y坐标获取缩放大小
function GGZJHomeScene:getScaleByDistance(yPos)
    return 1 - (yPos - 107) * 0.00108
end

-- 交换主将位置后调用
function GGZJHomeScene:onSwitchCallBack(idx1, idx2)
    self.mCloneFormation[idx1], self.mCloneFormation[idx2] = self.mCloneFormation[idx2], self.mCloneFormation[idx1]
end

-- 检查是否有主将交换了位置
function GGZJHomeScene:isFormationChanged()
    self:sortFormation()
    if not self.mBaseInfo then
        return false
    end
    for i = 1, formationPosCount + 1 do
        local oldSlotIndex = self.mBaseInfo["Formation" .. i]
        local newSlotIndex = self.mCloneFormation[i]

        if newSlotIndex ~= oldSlotIndex then    -- 存在位置交换
            --[[ --!! 有了sortFormation 可以取消这段直接return true
            local oldHeroInfo = self.mSlotInfo[oldSlotIndex]
            local newHeroInfo = self.mSlotInfo[newSlotIndex]

            -- 任意一个位置有主将
            if (newHeroInfo and newHeroInfo.HeroModelId ~= INVALID_NUMBER)
                or (oldHeroInfo and oldHeroInfo.HeroModelId ~= INVALID_NUMBER) then
                return true
            end
            --]]
            return true
        end
    end

    return false
end

-- 整理阵容位置信息
function GGZJHomeScene:sortFormation()
    local isHero = function(idx)
        local heroInfo = self.mSlotInfo[idx]

        if heroInfo and heroInfo.HeroModelId ~= INVALID_NUMBER then
            return true
        end
        return false
    end

    for i = 1, #self.mCloneFormation - 1 do
        -- 该卡槽没有英雄 && 位置ID与卡槽ID不对应
        if not isHero(self.mCloneFormation[i]) and i ~= self.mCloneFormation[i] then
            -- 检查与位置对应的卡槽ID是否有主将
            for idx = 1, #self.mCloneFormation do
                if self.mCloneFormation[idx] == i then
                    if not isHero(self.mCloneFormation[idx]) then
                        self.mCloneFormation[i], self.mCloneFormation[idx] = self.mCloneFormation[idx], self.mCloneFormation[i]
                    end
                    break
                end
            end
        end
    end
end

-- 摇晃精灵
function GGZJHomeScene:shadeSprite(sprite, callback)
    local rotateLeft = cc.RotateTo:create(0.03, -8)
    local rotateRight = cc.RotateTo:create(0.03, 8)
    local rotateMiddle = cc.RotateTo:create(0.03, 0)

    local act = cc.Sequence:create({
        rotateLeft:clone(),
        rotateRight:clone(),
        rotateLeft:clone(),
        rotateRight:clone(),
        rotateLeft:clone(),
        rotateRight:clone(),
        rotateLeft:clone(),
        rotateRight:clone(),
        rotateLeft:clone(),
        rotateRight:clone(),
        rotateMiddle:clone(),
        cc.DelayTime:create(0.3),
        cc.CallFunc:create(callback or function() end) })

    sprite:runAction(act)
end

-- 显示对阵信息动画
function GGZJHomeScene:showFightInfo(left, right, round, callback)
    local colorLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 180))
    -- 屏蔽点击
    local function touchBegin(touch, event)
        return colorLayer:isVisible()
    end
    local function touchMoved(touch, event)
    end
    local function touchEnd(touch, event)
    end

    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED )
    tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED )

    local eventDispatcher = self:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, colorLayer)
    self:addChild(colorLayer)

    local midleNode = cc.Node:create()
    midleNode:setScale(Adapter.MinScale)
    midleNode:setPosition(display.cx, display.cy)
    colorLayer:addChild(midleNode)

    local bgFrameSize = Ctrl.getImageSize("ggzj_10.png")

    local createInfoLabel = function(parent, info, startX, startY)
        -- 等级
        local lvLabel = ui.newLabel{
            text    = TR("等级.") .. info.Lv,
            size    = 26,
            color   = cc.c3b(230, 230, 160),
            x       = startX - 50,
            y       = startY
        }
        parent:addChild(lvLabel)

        -- 姓名
        local nameLabel = ui.newLabel{
            text    = info.Name,
            font    = _FONT_PANGWA,
            size    = 26,
            x       = startX + 80,
            y       = startY,
            needOutLine = true,
        }
        parent:addChild(nameLabel)

        startX = startX - 10
        startY = startY - 40

        -- "服务器"
        local serverLabel = ui.newLabel{
            text    = TR("服务器"),
            size    = 24,
            font    = _FONT_PANGWA,
            x       = startX,
            y       = startY,
            needOutLine = true,
        }
        serverLabel:setAnchorPoint(cc.p(1, 0.5))
        parent:addChild(serverLabel)

        -- 服务器名
        local server = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.ServerName,
            fontSize    = 24,
            fontName    = _FONT_DEFAULT,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        server:setAnchorPoint(cc.p(0, 0.5))
        server:setPosition(startX + 5, startY)
        parent:addChild(server)

        startY = startY - 40

        -- "战斗力"
        local FAPLabel = ui.newLabel{
            text    = TR("战斗力"),
            size    = 24,
            font    = _FONT_PANGWA,
            x       = startX,
            y       = startY,
            needOutLine = true,
        }
        FAPLabel:setAnchorPoint(cc.p(1, 0.5))
        parent:addChild(FAPLabel)

        -- 战力
        local FAP =ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.FAP,
            fontSize    = 24,
            fontName    = _FONT_DEFAULT,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        FAP:setAnchorPoint(cc.p(0, 0.5))
        FAP:setPosition(startX + 5, startY)
        parent:addChild(FAP)
    end

    ---- 左边 ----
    local leftNode = cc.Node:create()
    leftNode:setPosition(0, -20)
    midleNode:addChild(leftNode)

    local startX = -bgFrameSize.width * 0.7
    local startY = bgFrameSize.height / 2 - 30

    local bgFrame = cc.Sprite:create("ggzj_10.png")
    bgFrame:setPosition(startX, 0)
    bgFrame:setRotationSkewY(180)
    leftNode:addChild(bgFrame)


    local viewRect = cc.LayerColor:create(cc.c4b(0, 0, 0, 255))
    viewRect:setPosition(startX + 150, -80)
    viewRect:setContentSize(cc.size(200, 300))
    local clippingNode = cc.ClippingNode:create(viewRect)

    local heroModel = HeroModel.items[left.HeroModelId]
    local figureName = heroModel.largePic
    if heroModel.specialType == 255 and left.FashionModelId then -- 主角
        fashionModel = FashionModel.items[left.FashionModelId]
        if fashionModel then
            figureName = fashionModel.actionPic
        end
    end
    figure.createFigure({
        figureName = figureName,
        parent = clippingNode,
        static = true,
        scale = 0.6,
        position = cc.p(startX + 230, -110),
    })
    leftNode:addChild(clippingNode)

    createInfoLabel(leftNode, left, startX, startY)

    ---- 右边 ----
    local rightNode = cc.Node:create()
    rightNode:setPosition(0, -40)
    midleNode:addChild(rightNode)

    local startX = bgFrameSize.width * 0.7
    local startY = bgFrameSize.height / 2 - 30

    local bgFrame = cc.Sprite:create("ggzj_10.png")
    bgFrame:setPosition(startX, 0)
    rightNode:addChild(bgFrame)

    ----
    local viewRect = cc.LayerColor:create(cc.c4b(0, 0, 0, 255))
    viewRect:setPosition(startX - 300, -80)
    viewRect:setContentSize(cc.size(200, 300))
    local clippingNode = cc.ClippingNode:create(viewRect)

    local heroModel = HeroModel.items[right.HeroModelId]
    local figureName = heroModel.largePic
    if heroModel.specialType == 255 and right.FashionModelId then -- 主角
        fashionModel = FashionModel.items[right.FashionModelId]
        if fashionModel then
            figureName = fashionModel.actionPic
        end
    end
    local figure = figure.createFigure({
        figureName = figureName,
        parent = clippingNode,
        static = true,
        scale = 0.6,
        position = cc.p(startX - 200, -110),
    })
    figure:setRotationSkewY(180)
    rightNode:addChild(clippingNode)

    createInfoLabel(rightNode, right, startX - 50, startY)

    -- "vs"
    local vsSprite = cc.Sprite:create("ggzj_2.png")
    vsSprite:setScale(6)        -- 放大
    vsSprite:setPosition(0, -30)
    vsSprite:setOpacity(0)
    midleNode:addChild(vsSprite, 1)

    --  顶部"第X关"
    local roundLabel = ui.createLabelWithBg{
        bgFilename  = "ggzj_11.png",
        labelStr    = string.format(TR("第%s关"), round),
        fontSize    = 35,
        fontName    = _FONT_PANGWA,
        offsetY     = 10,
        color       = ColorList.ccGold,
        needOutLine = true,
        alignType   = ui.TEXT_ALIGN_CENTER,
    }
    roundLabel:setPosition(0, 150)
    roundLabel:setOpacity(0)    -- 透明
    roundLabel:setScale(6)      -- 放大
    midleNode:addChild(roundLabel)

    leftNode:setPosition(-self.mBgLayer.mBgSize.width * 0.6, -20)
    rightNode:setPosition(self.mBgLayer.mBgSize.width * 0.6, -40)
    -----------------------------
    local inTime = 0.2      -- 飞入飞出时间
    local stayTime = 1      -- 停留时间

    -- 左边信息动作
    local leftAction = {
        cc.MoveTo:create(inTime, cc.p(0, -20)),
        cc.DelayTime:create(stayTime + inTime),
        cc.MoveTo:create(inTime, cc.p(-self.mBgLayer.mBgSize.width * 0.6, -20)),
    }

    -- 右边信息动作
    local rightAction = {
        cc.MoveTo:create(inTime, cc.p(0, -40)),
        cc.DelayTime:create(stayTime + inTime),
        cc.MoveTo:create(inTime, cc.p(self.mBgLayer.mBgSize.width * 0.6, -20)),
    }

    -- 顶部第几关动作
    local roundAction = {
        cc.Spawn:create{
            cc.ScaleTo:create(inTime * 2, 1),
            cc.FadeIn:create(inTime * 2),
        },
        cc.DelayTime:create(stayTime),
        cc.MoveTo:create(inTime, cc.p(0, self.mBgLayer.mBgSize.height * 0.6))
    }

    -- VS精灵动作
    local vsAction = {
        cc.Spawn:create{
            cc.ScaleTo:create(inTime, 1),
            cc.FadeIn:create(inTime),
        },
        cc.DelayTime:create(stayTime + inTime),
        cc.FadeOut:create(inTime),
        cc.CallFunc:create(function()
            local _ = callback and callback()
            colorLayer:removeFromParent(true)
        end)
    }

    leftNode:runAction(cc.Sequence:create(leftAction))
    rightNode:runAction(cc.Sequence:create(rightAction))
    roundLabel:runAction(cc.Sequence:create(roundAction))
    vsSprite:runAction(cc.Sequence:create(vsAction))
end

-- 修改开战状态
function GGZJHomeScene:setIsActive(isActive, date)
    self.mIsActive = isActive

    self.mBtnFight:setVisible(isActive)
    self.mAutoFightBtn:setVisible(isActive)
    if not isActive then
        cache:set("GGZJAutoFlag", false, -1)
    end
    self.mBaseNodeOfRefreshButton:setVisible(isActive)
    self.mFlagSprite:setVisible(isActive == false)
    self.mTopInfoView:setCurRound(isActive == false and -1 or 1)
    self.mTopInfoView:setRightInfo(isActive == false and -1 or 1)
    self.mTimeLabel:setVisible(isActive == false)

    if isActive == false then
        self.mCDTimeCount = 60 * (59 - date.min) + (60 - date.sec)
        self.mTimeLabel:setString(string.format(TR("%s后开始"),
            formatTime(self.mCDTimeCount, {sec= true, min= true, hour = false})))
        self:setTimer()
    end
end

function GGZJHomeScene:setTimer()
    if not self.mCDTimerHandler then
        local scheduler = cc.Director:getInstance():getScheduler()
        -- 创建Timer
        self.mCDTimerHandler = scheduler:scheduleScriptFunc(function()
            if self.mCDTimeCount then
                self.mCDTimeCount = self.mCDTimeCount - 1   -- 计数减一

                if not tolua.isnull(self.mTimeLabel) then
                    if self.mCDTimeCount > 0 then
                        self.mTimeLabel:setString(string.format(TR("%s后开始"),
                            formatTime(self.mCDTimeCount, {sec= true, min= true, hour =  false})))
                    else
                        self:killTimer()
                        self:setIsActive(true)
                        self:requestBaseInfo()
                    end
                end
            end
        end, 1.0, false)
    end
end

function GGZJHomeScene:killTimer()
    if self.mCDTimerHandler then
        local scheduler = cc.Director:getInstance():getScheduler()

        scheduler:unscheduleScriptEntry(self.mCDTimerHandler)
        self.mCDTimerHandler = nil
    end
end

function GGZJHomeScene:isGGZJActive()
    local date = NetworkResData:getServerData()
    if date.hour == 23 and date.min >= 50 then
        return false
    end
    return true
end

--[[-------------------- 事件 --------------------]]--

-- 点击开战按钮
function GGZJHomeScene:onFightBtnClicked()
    self:nextStep(296)
    if not self:isGGZJActive() then
        cache:set("GGZJAutoFlag", false, -1)
        self.mSetControlStatusByFlag()
        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage         = "c_43.png",
            closeBtnImage   = "",
            title           = TR("提示"),
            middleBtnTitle  = TR("确定"),
            middleBtnCallback = function(target)
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
                target:removeFromParent(true)
            end,
            content = TR("已进入休战时间，12:00后开战"),
        })
        self:addChild(messageBox)
        return
    end
    if NetworkResData:getPlayerAttr(ResourcetypeSub.eSTA) >= GgzjConfig.items[1].fightSTASuccessful then
        if checkBagSpace() == true then
            self:requestBattleInfo()
        end
    else
        cache:set("GGZJAutoFlag", false, -1)
        self.mSetControlStatusByFlag()
        showStaOrVitNotEnough(ResourcetypeSub.eSTA, function()
            self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eSTA,})
        end)
    end
end

-- 点击更换对手
function GGZJHomeScene:onBtnRefreshNPCClicked()
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eRefreshGGZJNPC)
    if not isOpen then
        return ui.showFlashView{parent = self, text = retInfo.openMessage, }
    end

    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("更换对手"),
        leftBtnTitle    = TR("取消"),
        rightBtnTitle   = TR("确定"),
        rightBtnCallback = function(target)
            if Ctrl.isItemEnough{
                    type  = ResourcetypeSub.eDiamond,
                    id    = 0,
                    value = GgzjConfig.items[1].refreshUseDiamond}
                then

                self:requestRefreshNPC()
                target:removeFromParent(true)
            end
        end,
        DIYUiCallback   = function(target, bgSprite, bgSize)
            -- 消耗
            local img = Ctrl.getItemImage{type = ResourcetypeSub.eDiamond, modelId = 0, size = "icon"}
            local label = ui.newLabel{
                text       = string.format(TR("是否使用{%s}{8A0604}%s{000000}更换对手"), img, GgzjConfig.items[1].refreshUseDiamond),
                size       = 30,
                color      = ColorList.ccBlack,
                x          = bgSize.width / 2,
                y          = bgSize.height / 2 + 50,
                dimensions = cc.size(bgSize.width - 200, bgSize.height - 200),
            }
            bgSprite:addChild(label)
        end,
    })
    self:addChild(messageBox)
end

-- 显示通关宝箱
function GGZJHomeScene:showTreasureBox(isCanDraw)
    if self.mTreasureBox then
        self.mTreasureBox:removeFromParent()
        self.mTreasureBox = nil
    end

    self.mTreasureBox = ui.newButton{
        scale       = 1.2,
        normalImage = isCanDraw and "ggzj_19.png" or "ggzj_20.png",
        position    = isCanDraw and cc.p(self.mBgLayer.mBgSize.width / 2, 300)
                        or cc.p(self.mBgLayer.mBgSize.width / 2, 200),
        clickAction = function()
            if isCanDraw then
                self:shadeSprite(self.mTreasureBox, function()
                    self:requestTreasureBox()
                end)
            end
        end,
    }
    self.mBgSprite:addChild(self.mTreasureBox, 10)

    if not isCanDraw then -- 已领取直接返回
        return
    end

    local endPos = cc.p(self.mBgLayer.mBgSize.width / 2, 200)

    -- 初始隐藏
    self.mTreasureBox:setOpacity(0)

    self.mTreasureBox:runAction(cc.Sequence:create(
        cc.FadeIn:create(0.35),
        cc.EaseIn:create(cc.MoveTo:create(0.2, endPos), 10),
        cc.CallFunc:create(function()
            playEffect("effect_c_chenmo.mp3")

            local effect = ui.newEffect{
                parent     = self.mBgSprite,
                effectName = "effect_tongyi_qitiaoyanchen" ,
                position   = cc.p(self.mBgLayer.mBgSize.width / 2, 160),
                speed      = 1,
                scale      = 1.5,
                endRelease = true,
                completeListener = function()
                    -- 宝箱发光
                    local boxFlashLight = cc.Sprite:create("zy_30.png")
                    boxFlashLight:runAction(cc.RepeatForever:create(
                        cc.Sequence:create(
                            cc.Spawn:create(cc.RotateBy:create(1, 120),
                                cc.ScaleTo:create(0.3, 2),
                                cc.FadeTo:create(0.5, 255 * 0.6)
                            ),
                            cc.Spawn:create(cc.RotateBy:create(1, 120),
                                cc.ScaleTo:create(0.3, 1.3),
                                cc.FadeTo:create(0.5, 255 * 0.85)
                            )
                        )
                    ))
                    boxFlashLight:setPosition(110, 100)

                    self.mTreasureBox:addChild(boxFlashLight, -1)
                end,
            }
            effect:setLocalZOrder(self.mTreasureBox:getLocalZOrder() - 1)

            ------------------ 窗体抖动 ------------------
            local acts = {
                cc.MoveBy:create(0.03, cc.p(2, -8)),
                cc.MoveBy:create(0.03, cc.p(-2, -3)),
                cc.MoveBy:create(0.03, cc.p(2, -1)),
                cc.MoveBy:create(0.03, cc.p(-2, 2)),
                cc.MoveBy:create(0.03, cc.p(0, 10)),
                cc.MoveTo:create(0.03, cc.p(display.cx, display.cy)),
            }
            self.mBgSprite:runAction(cc.Sequence:create(acts))
            ---------------------------------------------
        end)
    ))
end

--[[-------------------- 网络 --------------------]]--

-- 请求 界面信息
function GGZJHomeScene:requestBaseInfo()
    LoadingWait:begin(self)
    HttpRequest("GGZJ",
        "GetGGZJInfo", nil, handler(self, self.responseBaseInfo))
end

-- 响应 界面信息
function GGZJHomeScene:responseBaseInfo(result, showVSAction)
    --[[
     {
        NodeId:节点Id(0表示打完所有节点)
        FightCount:节点挑战次数
        ShareType:雇佣类型(0:未雇佣1:拥有公会雇佣兵2:雇佣神将)
        ShareId:公会雇佣兵属性Id
        HeroModelId:神将模型Id
        HeroLv:神将等级
        BoxProcess:宝箱领取进度
        Formation1:阵型1号
        Formation2:阵型2号
        Formation3:阵型3号
        Formation4:阵型4号
        Formation5:阵型5号
        Formation6:阵型6号
        Formation7:雇佣兵7号
        Target:对手阵容
        {
            NodeId:节点Id
            Lv:玩家等级
            Name:玩家名称
            ServerName:玩家区名
            "FAP":玩家战斗力
            HeroModelId:玩家头像Id
            SlotFormationInfo:阵容信息
            {
                [
                    Formation:阵型站位
                    HeroModelId:学员模型Id
                    Step:阶数
                    Lv:等级LV
                    FAP:战力
                ]
            }
        }
    }
    --]]
    if result and result.Status == 0 then
        showVSAction = showVSAction or self.mIsShowVSAction
        self.mIsShowVSAction = nil

        local value = result.Value
        self.mBaseInfo = value      -- 保存信息

        -- 是否显示招募按钮
        self.mLeftFormation:showHireBtn(value["ShareType"] == 0)

        -- 设置宝箱领取状态
        self.mBoxReward.setBoxReward()

        -- 设置左边主将形象(我方阵容信息准备好后调用)
        local function onHireHeroReady()
            LoadingWait:ends()

            self.mCloneFormation = {}   -- 保存当前整容信息

            for i = 1, formationPosCount + 1 do
                local slotIndex = value["Formation" .. i]
                local heroInfo = self.mSlotInfo[slotIndex]

                self.mCloneFormation[i] = slotIndex

                if heroInfo and heroInfo.HeroModelId ~= INVALID_NUMBER and heroInfo.HeroId ~= EMPTY_ENTITY_ID then
                    self.mLeftFormation:setHero(i, heroInfo)
                else
                    self.mLeftFormation:setHero(i)
                end
            end

            -- 设置个人信息
            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self.mTopInfoView:setLeftInfo({
                ServerName  = serverInfo["ServerName"],
                FAP         = playerInfo["FAP"] + self.mShareHeroFAP,
                Name        = playerInfo["PlayerName"],
                Lv          = playerInfo["Lv"],
                HeroModelId = playerInfo.HeadImageId,
                FashionModelId = NetworkResData:getPlayerInfo().FashionModelId,
                PVPInterLv = NetworkResData:getPlayerInfo().PVPInterLv
            })
        end

        -- 如果使用公会佣兵且尚未获取该佣兵数据则请求公会佣兵列表查找该佣兵信息
        if value["ShareType"] == 1 and not self.mSlotInfo[7] then
            local function onResponseShareHero(res)
                if res and res.Status == 0 then
                    local heroes = res.Value["GuildShareInfo"]

                    -- 查找雇佣的佣兵
                    for _, v in ipairs(heroes) do
                        if v["ShareId"] == value["ShareId"] then
                            self.mShareHeroFAP = v.FAP or 0
                            self.mSlotInfo[7] = v
                            break
                        end
                    end

                    -- 没有查找到佣兵信息?
                    if not self.mSlotInfo[7] then
                        ui.showFlashView{parent = self, text = TR("佣兵信息错误"),}
                    end

                    onHireHeroReady()
                else
                    LoadingWait:ends()
                end
            end
            -- 请求公会佣兵信息
            HttpRequest("Guild", "GetGuildShare", nil, onResponseShareHero)
        else
            if value["ShareType"] == 2 then
                require("Config.GgzjSystemHeroRelation")
                local v = GgzjSystemHeroRelation.items[value["HeroLv"]][1][value["HeroModelId"]]
                v.HeroModelId = value["HeroModelId"]
                v.Lv          = value["HeroLv"]
                self.mShareHeroFAP  = v.FAP or 0
                self.mSlotInfo[7] = v
            elseif value["ShareType"] == 3 then
                require("Config.GgzjSystemHeroRelation")
                local v = GgzjSystemHeroRelation.items[value["HeroLv"]][2][value["HeroModelId"]]
                v.HeroModelId = value["HeroModelId"]
                v.Lv          = value["HeroLv"]
                self.mShareHeroFAP  = v.FAP or 0
                self.mSlotInfo[7] = v
            end
            onHireHeroReady()
        end

        -- 设置当前关卡
        self.mTopInfoView:setCurRound(value["NodeId"])

        -- 设置顶部敌方信息
        self.mTopInfoView:setRightInfo((value["NodeId"] == 0) and 0 or value["Target"][1])

        local onActionEnd = function()
            if value["NodeId"] == 0 then
                if value["Target"] then
                    value["Target"][1]["SlotFormationInfo"] = {}
                end

                local speed = (showVSAction == true) and 1 or 100

                ui.newEffect{
                    parent      = self.mBgSprite,
                    effectName  = "effect_ui_gongxitongguan",
                    scale       = 0.8,
                    position    = cc.p(self.mBgLayer.mBgSize.width / 2 + 280, self.mBgLayer.mBgSize.height / 2 - 80),
                    loop        = false,
                    speed       = speed,
                    endRelease  = false,
                    endListener = nil
                }
                if showVSAction == true then
                    playEffect("sound_tongguan.mp3")
                end

                -- 显示通关宝箱
                --self:showTreasureBox(not value["IsReceiveClearanceRewards"])
            else
                -- 设置剩余挑战次数
                self.mTopInfoView:setFightCount(value["FightCount"])

                -- 设置敌方阵容
                self.mRightFormation:replaceHeroes(value["Target"][1]["SlotFormationInfo"], value["Target"][1]["Name"] )
            end
            self.mSetControlStatusByFlag()
        end

        -- 显示对战信息动画
        if showVSAction == true and value["NodeId"] > 0 then
            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self:showFightInfo(
                {   -- 左边信息
                    ServerName  = serverInfo["ServerName"],
                    FAP         = playerInfo["FAP"] + self.mShareHeroFAP,
                    Name        = playerInfo["PlayerName"],
                    Lv          = playerInfo["Lv"],
                    HeroModelId = NetworkResData:getPlayerInfo().HeadImageId,
                    FashionModelId = NetworkResData:getPlayerInfo().FashionModelId
                },
                value["Target"][1], -- 右边信息
                value["NodeId"],    -- 第几关
                onActionEnd)        -- callback
        else
            onActionEnd()
        end

        -- 战斗失败触发引导
        local guideId = GuideMng:getSpecialGuide()
        if guideId and guideId == 21 then
            self:correctGuideEventId()
            self:executeGuide()
        end
    else
        LoadingWait:ends()
    end
end

-- 请求战斗数据
function GGZJHomeScene:requestBattleInfo()
    LoadingWait:begin(self)

    local formationReady = function(res)
        if res and res.Status == 0 then
            for i, v in ipairs(self.mCloneFormation) do
                self.mBaseInfo["Formation" .. i] = v
            end

            -- 请求战斗信息
            HttpRequest("GGZJ", "GetFightBeforeInfo", nil, handler(self, self.responseBattlInfo))
        else
            LoadingWait:ends()
        end
    end

    -- 检查是否需要修改阵容
    if self:isFormationChanged() == true then
        HttpRequest("GGZJ", "FormationChang", self.mCloneFormation, formationReady)
    else
        formationReady({
            Status = 0,
        })
    end
end

function GGZJHomeScene:responseBattlInfo(res)
    LoadingWait:ends()
    if res and res.Status == 0 then
        self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eSTA})

        local mCloseCallBack = self.mCloseCallBack
        local mShareHeroFAP  = self.mShareHeroFAP
        local mBaseInfo      = self.mBaseInfo

        local battleController = getBattleDisplayInfo(BattleType.eGGZJ)
        require("ComBattle.BattleEntry"):startBattle{
            mapId           = "jinku",
            data            = res.Value.FightInfo,
            skip            = battleController.skip,
            tuoguan         = battleController.tuoguan,
            skill           = battleController.skill,
            --nameRight       = mBaseInfo["Target"][1]["Name"],
            --display         = getBattleDisplayInfo(BattleType.eGGZJ),
            callback        = function(battleData)
                local responseBattleResult = function(isWin, res)
                    if res and res.Status == 0 then
                        --------- 跳过 ---------
                        if battleData.skipCallback then
                            battleData.skipCallback(res.Value.IsSuccess == "True", res.Value.TargetCsHp)
                        end
                        ------------------------

                        if battleData.skipCallback or isWin then
                            isWin = res.Value.IsSuccess == "True"
                        end

                        local playerInfo = NetworkResData:getPlayerInfo()
                        local layer
                        if isWin == true then
                            layer = "GGZJ.GGZJWinHintLayer"
                        else
                            -- 过关斩将战斗失败触发招神将
                            GuideMng:activeSpecialEvent(21)
                            layer = "GGZJ.GGZJLoseHintLayer"
                            --取消自动战斗
                            cache:set("GGZJAutoFlag", false, -1)
                        end
                        display.getRunningScene():addChild(require(layer).new({
                            closeCallBack = function(layer)
                                local scene = require("GGZJ.GGZJHomeScene").new({
                                    closeCallBack = mCloseCallBack,
                                    showVSAction = true,
                                })
                                game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
                            end,
                            response = res,
                            leftInfo = {
                                name = playerInfo["PlayerName"],
                                FAP  = playerInfo["FAP"] + mShareHeroFAP,
                            },
                            rightInfo = {
                                name = mBaseInfo["Target"][1]["Name"],
                                FAP  = mBaseInfo["Target"][1]["FAP"],
                            },
                        }), 76)

                        NetworkResData:showUpdateLayer(function()
                            -- 检查是否有新功能开始，如果有显示跳转页面
                            if not GuideMng:checkModuleJump() then
                                -- 检查是否触发限时任务
                                TimedTask:checkForNotice()
                            end
                        end)
                    end
                end
                HttpRequest("GGZJ", "Fight", {battleData.result, battleData.data, battleData.skipCallback ~= nil}, function(res)
                    responseBattleResult(battleData.result, res)
                end)
            end,}
    end
end

-- 请求刷新对手
function GGZJHomeScene:requestRefreshNPC()
    LoadingWait:begin(self)
    HttpRequest("GGZJ", "RefreshGGZJNPC", nil, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond})

            local value = ret.Value

            self.mBaseInfo["Target"][1] = value["Target"][1]

            local onActionEnd = function()
                -- 设置敌方阵容
                self.mRightFormation:replaceHeroes(value["Target"][1]["SlotFormationInfo"], value["Target"][1]["Name"] )
            end

            -- 设置顶部敌方信息
            self.mTopInfoView:setRightInfo(value["Target"][1])

            -- 显示对战信息动画
            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self:showFightInfo(
                {   -- 左边信息
                    ServerName  = serverInfo["ServerName"],
                    FAP         = playerInfo["FAP"] + self.mShareHeroFAP,
                    Name        = playerInfo["PlayerName"],
                    Lv          = playerInfo["Lv"],
                    HeroModelId = NetworkResData:getPlayerInfo().HeadImageId,
                    FashionModelId = NetworkResData:getPlayerInfo().FashionModelId
                },
                value["Target"][1],         -- 右边信息
                self.mBaseInfo["NodeId"],   -- 第几关
                onActionEnd)                -- callback
        end
    end)
end

-- 请求通关宝箱
function GGZJHomeScene:requestTreasureBox()
    LoadingWait:begin(self)
    HttpRequest("GGZJ", "ReceiveClearanceRewards", nil, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            -- 显示
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("通关宝箱"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)

            messageBoxLayer:showGetGameResoureList(ret.Value.BaseGetGameResourceList)

            --self:showTreasureBox(false)
        end
    end)
end

function GGZJHomeScene:requestBoxReward( id )
    LoadingWait:begin(self)
    HttpRequest("GGZJ", "ReceiveBoxRewards",{id},function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            ShowRewardGoods(ret.Value.BaseGetGameResourceList)
            self.mBaseInfo.BoxProcess = ret.Value.BoxProcess
            self.mBoxReward.setBoxReward()
        end
    end)
end

-- =============================== 新手引导相关逻辑 ============================
-- 纠正引导
function GGZJHomeScene:correctGuideEventId()
    local guideId, ordinal = GuideMng:getSpecialGuide()
    if guideId then
        local eventId = GuideMng:getGuideEventID(guideId, ordinal)
        local newEventId = eventId
        if eventId == 291 then
            eventId = 292
        end

        if eventId == 292 then -- 指向“招募佣兵”
            if self.mBaseInfo then
                local slotIndex = self.mBaseInfo["Formation" .. tostring(formationPosCount + 1)]
                local heroInfo = self.mSlotInfo[slotIndex]
                if heroInfo and heroInfo.HeroModelId ~= INVALID_NUMBER  then
                    -- 已经招募佣兵,跳过该引导
                    local maxOrdinal = #GuideRelation.items[guideId]
                    GuideMng:setGuideOrdinal(guideId, maxOrdinal + 1)
                    return
                end
            end
        elseif eventId == 293 then -- 请求十个佣兵令

        elseif eventId == 294 then -- 指向神久夜招募按钮
            if not self.mGGZJHeroHireLayer then
                self.mGGZJHeroHireLayer = require("GGZJ.GGZJHeroHireLayer").new{
                    successCallback = function()
                        self.mGGZJHeroHireLayer = nil
                        self:requestBaseInfo()
                        self:executeGuide()
                    end,
                    tag = 2, -- 选中神将
                }
            end
        elseif eventId == 295 then -- 拖动神将上阵到4号位置
            if self.mBaseInfo then
                local slotIndex = self.mBaseInfo["Formation" .. tostring(formationPosCount + 1)]
                local heroInfo = self.mSlotInfo[slotIndex]
                if not heroInfo or heroInfo.HeroModelId == INVALID_NUMBER or slotIndex ~= (formationPosCount + 1) then
                    -- 没有佣兵或者佣兵已上阵 跳过该引导
                    local maxOrdinal = #GuideRelation.items[guideId]
                    GuideMng:setGuideOrdinal(guideId, maxOrdinal + 1)
                    return
                end
            end
        end

        if eventId ~= newEventId then
            GuideMng:setGuideOrdinalByEventId(guideId, newEventId)
        end
    end
end


--- 执行该页面当前的引导步骤
function GGZJHomeScene:executeGuide()
    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end

    local function createGuideLayer(eventId, getHintPosCb)
        self.mGuideLayer = require("Guide.GuideLayer").new({
            eventID = eventId,
            getCrystalRectCb = handler(self, self.getGuideCrystalRect),
            getClickRectCb = handler(self, self.getClickRect),
            nextStepCb = handler(self, self.nextStep),
            getHintPosCb = getHintPosCb,
        })
        self.mGuideLayer:setPosition(cc.p(0, 0))
        self:addChild(self.mGuideLayer)
    end


    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 234 then -- 无箭头提示
            createGuideLayer(eventId)
            return
        end
    end

    local specialGuideId, ordinal = GuideMng:getSpecialGuide()
    if specialGuideId then
        local eventId = GuideMng:getGuideEventID(specialGuideId, ordinal)
        if eventId == 292 then  -- 指向招募按钮
            createGuideLayer(eventId)
        elseif eventId == 295 then   -- 指引拖动上阵
            createGuideLayer(eventId, function()
                return cc.p(display.cx, display.cy)
            end)
        elseif eventId == 296 then   -- 指向战斗按钮
            createGuideLayer(eventId)
        end
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHomeScene:getGuideCrystalRect(eventId)
    if eventId == 234 then -- 无箭头提示
        -- Todo
    elseif eventId == 292 then -- 箭头指向招募佣兵按钮
        return getControlWorldSpaceRect(self.mLeftFormation.btnHire)
    elseif eventId == 295 then
        local no4 = self:getNumber4()
        if not no4 then
            return
        end

        local leftRect
        if self.mSystemHero then
            leftRect = getControlWorldSpaceRect(self.mSystemHero)
        else
            leftRect = getControlWorldSpaceRect(self.mLeftFormation.btnHire)
            leftRect.y = leftRect.y + (40 * Adapter.MinScale)
            leftRect.width = leftRect.width * 1.2
            leftRect.height = leftRect.height * 1.2
        end
    elseif eventId == 296 then -- 指向战斗按钮
        return getControlWorldSpaceRect(self.mBtnFight)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHomeScene:getClickRect(eventId)
    if eventId == 234 then -- 无箭头提示
        -- Todo
    elseif eventId == 292 then -- 箭头指向招募佣兵按钮
        return getControlWorldSpaceRect(self.mLeftFormation.btnHire)
    elseif eventId == 295 then
        local no4 = self:getNumber4()
        if not no4 then
            return
        end

        local leftRect = getControlWorldSpaceRect(self.mLeftFormation.btnHire)
        leftRect.y = leftRect.y + (10 * Adapter.MinScale)
        leftRect.height = leftRect.height * 2
        return leftRect, getControlWorldSpaceRect(no4)
    elseif eventId == 296 then -- 指向战斗按钮
        return getControlWorldSpaceRect(self.mBtnFight)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHomeScene:nextStep(eventId, guideId)
    if eventId == 234 -- 无箭头提示
        or eventId == 292 -- 点击招募
        or eventId == 295 -- 拖动上阵
        or eventId == 296 -- 点击战斗
    then
        repeat
            local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                local curEventId = GuideMng:getGuideEventID(otherGuideId)
                if eventId == curEventId then
                    GuideMng:addGuideOrdinal(otherGuideId)
                    break
                end
            end

            local specialGuideId, ordinal = GuideMng:getSpecialGuide()
            if specialGuideId then
                local curEventId = GuideMng:getGuideEventID(specialGuideId, ordinal)
                if eventId == curEventId then
                    GuideMng:addGuideOrdinal(specialGuideId)
                    break
                end
            end
        until true
    end

    self:executeGuide()
end

-- 获取四号位
function GGZJHomeScene:getNumber4()
    if not self.mBaseInfo then
        return
    end

    local function getRect(idx)
        local pos = self.mLeftFormation:getIndexPos(idx)
        local node = cc.Node:create()
        node:setPosition(pos.x, pos.y + 40)
        node:setContentSize(cc.size(1, 1))
        self.mLeftFormation:addChild(node)

        self._guide_drag_to = idx

        return node
    end

    local slotIndex = self.mBaseInfo["Formation4"]
    local heroInfo = self.mSlotInfo[slotIndex]
    if heroInfo and heroInfo.HeroModelId ~= INVALID_NUMBER then
        if Ctrl.isPlayerModel(heroInfo.HeroModelId) then
            return getRect(5)
        end
    end
    return getRect(4)
end

return GGZJHomeScene
