--[[
    文件名: CrossServerBattleScene.lua
    描述：跨服战页面
    创建人：yuechunlin
    创建时间：2016.03.21
-- ]]
require("Data.Rule")
local Ctrl = require("Common.Ctrl")

-- 更新时间间隔
local timeInterval = 300

-- 需要保存下本次拉取的数据
local selfData = {}

--等级差
local LVCHA

-- 晋级赛比赛场次
selfData.mTotalUpGrade = 0

local DanType = {
    eBronze     = 1,    -- 青铜
    eSliver     = 2,    -- 白银
    eGold       = 3,    -- 黄金
    ePt         = 4,    -- 铂金
    eDiamond    = 5,    -- 钻石
    eMaster     = 6,    -- 大师
    eKing       = 7,    -- 王者
    eMostKing   = 8,    -- 最强王者
}

local function normalizeDan(rawDan)
    local d = tonumber(rawDan) or 1
    if d == 100 then d = 8
    elseif d > 20 then d = d - 20 end
    if d < 1 then d = 1 end
    if d > 8 then d = 8 end
    if not PvpinterLvRelation.items[d] then d = 1 end
    return d
end

local DanImgType = {
    eBox    = 1,           -- 段位框
    eMark   = 2,           -- 段位标记图
    eTitle  = 3,           -- 段位标题
}

local CrossServerBattleScene = class("CrossServerBattleScene", function(canLookCSBSecond)
    return ui.newScene("CrossServerBattleScene")
end)

-- 根据段位和图片类型获取文件名
function CrossServerBattleScene:getFileNameByDanType( type , dan)
    local d = normalizeDan(dan)
    if type == DanImgType.eBox then
        return PvpinterLvRelation.items[d].rankHeadFrame
    elseif type == DanImgType.eMark then
        return string.format("kfpw_%d.png", d)
    end
    return ""
end

-- 积分转换为胜点
function CrossServerBattleScene:rateConvertToVictor( rate,lv )
    local d = normalizeDan(lv)
    local needRating = PvpinterLvRelation.items[d].needRating
    local k = PvpinterConfig.items[1].exchangeRate

    return math.max(0, math.floor(0.5 + ((tonumber(rate) or 0) - needRating) / k))
end

function CrossServerBattleScene:ctor(canLookCSBSecond)
    -- 在一定的时间间隔内 再次拉取数据
    if selfData.lastUpdateTime and NetworkResData:getCurrentTime() - selfData.lastUpdateTime >= timeInterval then
        selfData.mBattleRecordList = nil
    end

    -- 是否可以查看上一期跨服2期战报
    self.mIsCanLookCSBSecond = canLookCSBSecond

    -- 晋级成功
    if selfData.mIsSucess == 2 or selfData.mIsDownDan then
        local layer = require("Challenge.CrossServerPVP.CrossServerBlanceLayer").new({
                baseGetGameResourceList = selfData.mCurPvpBattleInfo.BaseGetGameResourceList,
                level                   = selfData.mCrossServerInfo.PVPinterInfo.Lv,
                isUp                    = selfData.mIsDownDan,
            })
        self:addChild(layer,100)
    elseif selfData.mIsSucess == 1 then
        ui.showFlashView({parent = self,text = TR("晋级失败")})
    end

    selfData.mCurPvpBattleInfo = nil
    selfData.mIsSucess         = nil
    selfData.mIsDownDan        = false
    selfData.mCrossServerInfo  = nil

    self:createUI()
    if not selfData.mCrossServerInfo then
        self:requestCrossSeverInfo()
    else
        self:createMySelfInfoUI()
    end
end

function CrossServerBattleScene:createUI( ... )
	-- body
    self.mBattleRecordUI = nil
    self.mBattleListUI   = nil
    self.mKingListUI    = nil

    -- 创建控件背景图,设背景图为当前所有控件父节点 (Safe Area fitted)
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    local scale = Adapter.MinScale
    local safeScale = Adapter.SafeMinScale or scale
    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeBottom = Adapter.SafeBottom or 0
    local safeTop = Adapter.SafeTop or display.height
    local originX = (safeLeft + safeRight - CONFIG_SCREEN_WIDTH * safeScale) / 2
    local originY = (safeBottom + safeTop - CONFIG_SCREEN_HEIGHT * safeScale) / 2

    local noodRoot = require("Common.CommonBgLayer").new({
        bgSprite     = "jd_8.jpg",
        closeBtnImage = "c_15.png",
        useBgAsParent = false,
        closeBtnPos  = cc.p(originX + 1080 * safeScale, originY + 580 * safeScale),
        returnAction = function()
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    })
    self:addChild(noodRoot)
    self.mNodeRoot = cc.Node:create()
    self.mNodeRoot:setPosition(originX, originY)
    self.mNodeRoot:setScale(safeScale / math.max(0.01, scale))
    noodRoot:addChild(self.mNodeRoot)
    self.mContentHeight = CONFIG_SCREEN_HEIGHT * scale

    self:createBattleRecordUI()
end

-- 创建个人基本信息的UI
function CrossServerBattleScene:createMySelfInfoUI( ... )
    -- body
    local PVPinterInfo = selfData.mCrossServerInfo.PVPinterInfo
    local PVPinterSeasonInfo = selfData.mCrossServerInfo.PVPinterSeasonInfo

    -- 段位
    local dan = PVPinterInfo and PVPinterInfo.Lv or DanType.eKing

    if dan == 0 or dan == DanType.eBronze then
        LVCHA = PvpinterLvRelation.items[dan].needRating
    elseif dan < DanType.eMaster then
        LVCHA = PvpinterLvRelation.items[dan].needRating - PvpinterLvRelation.items[dan - 1].needRating
    else
        LVCHA = PvpinterLvRelation.items[dan].needRating
    end

    -- 段位标题背景图
    local tempSprite = ui.newSprite("kfpw_22.png")
    tempSprite:setPosition(cc.p(245 * Adapter.MinScale, self.mContentHeight - 70 * Adapter.MinScale))
    tempSprite:setScale(Adapter.MinScale)
    self.mNodeRoot:addChild(tempSprite)

    -- 段位
    local tempLab = ui.newLabel({
        text         = PvpinterLvRelation.items[dan].name or "",
        size         = 36, --* Adapter.MinScale,
        color        = ColorList.ccGold,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
        outlineSize  = 2,
        font         = _FONT_PANGWA,
    })
    tempLab:setAnchorPoint(cc.p(0.5,0.5))
    tempLab:setPosition(cc.p(tempSprite:getContentSize().width / 2,40))
    tempSprite:addChild(tempLab)

    -- 段位标示图
    tempSprite = ui.newSprite(self:getFileNameByDanType(DanImgType.eMark,dan))
    tempSprite:setPosition(cc.p(245 * Adapter.MinScale,self.mContentHeight - 295 * Adapter.MinScale))
    tempSprite:setScale(0.8 * Adapter.MinScale)
    self.mNodeRoot:addChild(tempSprite)

    -- 赛季结束倒计时为最后三天才显示
    if PVPinterSeasonInfo then--and PVPinterSeasonInfo.EndDate - NetworkResData:getCurrentTime() <= 24 * 3600 then
        local SeasonInfoLab = ui.newLabel({
            text  = string.format(TR("赛季结束:%s"),formatTime(PVPinterSeasonInfo.EndDate - NetworkResData:getCurrentTime())),
            size  = 28 * Adapter.MinScale,
            color = ColorList.ccRed,
        })
        SeasonInfoLab:align(display.CENTER,475 * Adapter.MinScale,self.mContentHeight - 30 * Adapter.MinScale)
        self.mNodeRoot:addChild(SeasonInfoLab)

        schedule(SeasonInfoLab,function ( ... )
            -- 刷新倒计时
            SeasonInfoLab:setString(string.format(TR("赛季结束:%s"),formatTime(PVPinterSeasonInfo.EndDate - NetworkResData:getCurrentTime())))
            SeasonInfoLab:setAnchorPoint(cc.p(0.5,0.5))
        end,1.0)
    end

    -- 未开启排位赛
    if not selfData.mCrossServerInfo.IsOpen then
        tempSprite = ui.newSprite("kfpw_20.png")
        tempSprite:setPosition(245 * Adapter.MinScale,self.mContentHeight - 440 * Adapter.MinScale)
        tempSprite:setScale(Adapter.MinScale)
        self.mNodeRoot:addChild(tempSprite,5)

        tempLab = ui.newLabel({
            text        = tostring(selfData.mCrossServerInfo.OpenDay or 0),
            size        = 50 * Adapter.MinScale,
            font        = _FONT_PANGWA,
            color       = ColorList.ccGold,
            needOutLine = true,
        })
        tempLab:setPosition(cc.p(245 * Adapter.MinScale,self.mContentHeight - 540 * Adapter.MinScale))
        self.mNodeRoot:addChild(tempLab,5)

        tempSprite = ui.newSprite("kfpw_21.png")
        tempSprite:setPosition(cc.p((245 + tempLab:getContentSize().width + tempSprite:getContentSize().width / 2) * Adapter.MinScale,
            self.mContentHeight - 540 * Adapter.MinScale))
        tempSprite:setScale(Adapter.MinScale)
        self.mNodeRoot:addChild(tempSprite,5)

        self:createTopButton()
        self:createBattleRecordUI()
        self.mBattleRecordView._reload_data({})
        if not selfData.mBattleRecordList then
            --self:requestBattleRecordList()
        else
            --self.mBattleRecordView._reload_data(selfData.mBattleRecordList)
        end
    else
        tempLab = ui.newLabel({
            text        = TR("排名:"),
            font        = _FONT_PANGWA,
            size        = 24 * Adapter.MinScale,
            needOutLine = true,
        })
        tempLab:setAnchorPoint(cc.p(0.5,0.5))
        tempLab:setPosition(cc.p(180 * Adapter.MinScale,200 * Adapter.MinScale))
        self.mNodeRoot:addChild(tempLab,5)

        if not selfData.mCrossServerInfo.Rank then
            -- 暂无排行 在50名外
            tempLab = ui.newLabel({
                text        = TR("暂无排名"),
                size        = 24 * Adapter.MinScale,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLab:setPosition(cc.p(230 * Adapter.MinScale,200 * Adapter.MinScale))
            tempLab:setAnchorPoint(cc.p(0,0.5))
            self.mNodeRoot:addChild(tempLab,5)
        else
            tempLab = ui.newLabel({
                text        = tostring(selfData.mCrossServerInfo.Rank or 0),
                size        = 24 * Adapter.MinScale,
                font        = _FONT_PANGWA,
                needOutLine = true,
                color       = ColorList.ccGreen,
            })
            tempLab:setPosition(cc.p(230 * Adapter.MinScale,200 * Adapter.MinScale))
            tempLab:setAnchorPoint(cc.p(0,0.5))
            self.mNodeRoot:addChild(tempLab,5)
        end

        if PVPinterInfo.Lv >= PvpinterConfig.items[1].maxLv then
            tempLab = ui.newLabel({
                text        = TR("积分:"),
                size        = 24 * Adapter.MinScale,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLab:align(display.CENTER,180 * Adapter.MinScale,140 * Adapter.MinScale)
            self.mNodeRoot:addChild(tempLab)

            local bgSprite,lab = ui.createLabelWithBg({
                bgFilename  = "c_63.png",
                bgSize      = cc.size(117,33),
                labelStr    = PVPinterInfo.Rate,
                fontSize    = 24,
                fontName    = _FONT_PANGWA,
                alignType   = ui.TEXT_ALIGN_CENTER,
                color       = ColorList.ccGreen,
                needOutLine = true,
            })
            bgSprite:setPosition(cc.p(290 * Adapter.MinScale,140 * Adapter.MinScale))
            self.mNodeRoot:addChild(bgSprite)
        else
            tempLab = ui.newLabel({
                text        = TR("胜点:"),
                size        = 24 * Adapter.MinScale,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLab:align(display.CENTER,180 * Adapter.MinScale,140 * Adapter.MinScale)
            self.mNodeRoot:addChild(tempLab)

            -- 胜点进度条
            --local victorNumProgress = require("Common.ProgressBar").new({
            --    barImage    = "xyzy_17.png",
            --    bgImage     = "xyzy_16.png",
            --    currValue   = self:rateConvertToVictor(PVPinterInfo.Rate,PVPinterInfo.Lv),
            --    maxValue    = LVCHA,
            --    barType     = ProgressBarType.eHorizontal,
            --    needLabel   = true,
            --    font        = _FONT_PANGWA,
            --    size        = 32, --* Adapter.MinScale,
            --    color       = ColorList.ccWhite,
            --})
            --victorNumProgress:setPosition(cc.p(290 * Adapter.MinScale,120 * Adapter.MinScale))
            --victorNumProgress:setScale(0.6 * Adapter.MinScale)
            --self.mNodeRoot:addChild(victorNumProgress)

            local bgSprite,lab = ui.createLabelWithBg({
                bgFilename  = "c_63.png",
                bgSize      = cc.size(117,33),
                labelStr    = string.format("%d/%d",self:rateConvertToVictor(PVPinterInfo.Rate,PVPinterInfo.Lv),100),
                fontSize    = 24,
                fontName    = _FONT_PANGWA,
                alignType   = ui.TEXT_ALIGN_CENTER,
                color       = ColorList.ccGreen,
                needOutLine = true,
            })
            bgSprite:setPosition(cc.p(290 * Adapter.MinScale,140 * Adapter.MinScale))
            self.mNodeRoot:addChild(bgSprite)
        end

        local downY = 45 * Adapter.MinScale

        -- 宝箱奖励
        self:createBoxRewards()

        -- 匹配模式
        if not selfData.mCrossServerInfo.PVPinterUpingInfo then
            --剩余次数
            tempLab = ui.newLabel({
                text        = TR("今日剩余次数:"),
                size        = 22 * Adapter.MinScale,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLab:setAnchorPoint(cc.p(0,0.5))
            tempLab:setPosition(cc.p(570 * Adapter.MinScale,downY))
            self.mNodeRoot:addChild(tempLab)

            local maxFightCount = math.max(10, tonumber(selfData.mCrossServerInfo.PVPinterInfo.MaxFightCount) or 10)
            local bgSprite,battleTimesLab = ui.createLabelWithBg({
                bgFilename  = "dz_4.png",
                labelStr    = string.format("%d/%d",selfData.mCrossServerInfo.PVPinterInfo.FightCount or 0,maxFightCount),
                fontSize    = 20, --* Adapter.MinScale,
                alignType   = ui.TEXT_ALIGN_CENTER,
                offsetY     = 2,
                needOutLine = true,
            })
            bgSprite:setScale(Adapter.MinScale)
            bgSprite:setPosition(cc.p(760 * Adapter.MinScale,downY))
            self.mNodeRoot:addChild(bgSprite,5)

            -- 更新战斗剩余次数
            local function updateBattleTims( num )
                -- body
                local curMax = math.max(10, tonumber(selfData.mCrossServerInfo.PVPinterInfo and selfData.mCrossServerInfo.PVPinterInfo.MaxFightCount) or 10)
                battleTimesLab:setString(string.format("%d/%d",tonumber(num) or 0,curMax))
            end
            self._update_battle_times = updateBattleTims

            ---- 添加次数按钮
            --local addBattleTimsBtn = ui.newButton({
            --    normalImage = "dwdh_20.png",
            --    position    = cc.p(815 * Adapter.MinScale, downY),
            --    clickAction = function()
            --        self:createBuyBattleTimes()
            --    end
            --})
            --addBattleTimsBtn:setScale(Adapter.MinScale)
            --self.mNodeRoot:addChild(addBattleTimsBtn,10)

            -- 开始匹配按钮
            local matchBtn = ui.newButton({
                normalImage = "c_7.png",
                text        = TR("开始匹配"),
                position    = cc.p(965 * Adapter.MinScale, downY),
                clickAction = function()
                    if NetworkResData:getPlayerInfo().STA < PvpinterConfig.items[1].fightSTA then
                        showStaOrVitNotEnough(ResourcetypeSub.eSTA,function( ... )end)
                        return
                    end
                    self:requestBattleForMatch()
                end
            })
            matchBtn:setScale(Adapter.MinScale)
            self.mNodeRoot:addChild(matchBtn,10)

            self:createTopButton()
            self:createBattleRecordUI()

            if not selfData.mBattleRecordList then
                self:requestBattleRecordList()
            else
                self.mBattleRecordView._reload_data(selfData.mBattleRecordList)
            end
        else
            -- 晋级赛
            self:createPromotionBattleView()
        end
    end
end

-- 宝箱奖励
function CrossServerBattleScene:createBoxRewards( ... )
    local pvpinterLv = normalizeDan(selfData.mCrossServerInfo.PVPinterInfo.Lv or 1)
    local WinCount = tonumber(selfData.mCrossServerInfo.PVPinterInfo.TodayWinCount or selfData.mCrossServerInfo.PVPinterInfo.WinCount) or 0

    local rewardModelIndexByWinCount = PvpinterWinBoxModel.items[pvpinterLv] or PvpinterWinBoxModel.items[1] or {}
    local rewardsItems = {}
    for k,v in pairs(rewardModelIndexByWinCount) do
        table.insert(rewardsItems,v)
    end

    table.sort(rewardsItems, function(a, b)
        return a.winNum < b.winNum
    end)

    local tempLab = ui.newLabel({
        text        = TR("胜利宝箱:"),
        size        = 20 * Adapter.MinScale,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    tempLab:setPosition(cc.p(65 * Adapter.MinScale,90 * Adapter.MinScale))
    self.mNodeRoot:addChild(tempLab)

    local function getBoxImageByStatus(winNum, status)
        status = status or 0

        local idx = nil
        for k, v in ipairs(rewardsItems) do
            if v.winNum == winNum then
                idx = k
                break
            end
        end
        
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

    -- 绿色底图
    local baseNode = ui.newSprite("xy_11.png")
    baseNode:setPosition(cc.p(245 * Adapter.MinScale,45 * Adapter.MinScale))
    baseNode:setScale(0.9 * Adapter.MinScale)
    self.mNodeRoot:addChild(baseNode)

    -- 宝箱点击响应
    local boxClickAction = function(btn)
        local winNum = btn:getTag()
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

        if WinCount < winNum then
            showRewardsInfo(rewardModelIndexByWinCount[winNum].reward,TR("你需要完成更多的挑战才能领取奖励!"))
            return
        end

        -- 宝箱的领取状态
        local rewardsStatus = selfData.mCrossServerInfo.PVPinterInfo.WinBox

        local canRecive = false
        for k, v in pairs(rewardsStatus or {}) do
            if tonumber(k) == winNum and v == 1 then
                canRecive = true
                break
            end
        end

        if not canRecive then
            showRewardsInfo(rewardModelIndexByWinCount[winNum].reward,TR("你今天已经领取了奖励了!"))
        else
            LoadingWait:begin(self)
            HttpRequest("PVPinter","RewardWinBox",{tostring(winNum)},function(response)
                LoadingWait:ends()
                if response.Status == 0 then
                    -- 更新跨服战基本信息
                    selfData.mCrossServerInfo.PVPinterInfo = response.Value.PVPinterInfo

                    baseNode.setBoxStatus(winNum,2)
                    showRewardsInfo(response.Value.BaseGetGameResourceList,TR("恭喜你获得了以下奖励"))
                end
            end)
        end
    end

    local boxWidth = 80
    local barWidth = Ctrl.getImageSize("xy_11.png").width
    local boxCnt = #rewardsItems     -- 宝箱数量
    local boxBtns, boxStatus = {}, {}                       -- 保存宝箱按钮和宝箱状态

    if boxCnt > 0 then
        local xPos, xOffset = 0, (boxCnt > 1) and (barWidth / (boxCnt - 1)) or 0
        for _, v in ipairs(rewardsItems) do
            -- 创建宝箱
            local boxBtn = ui.newButton{
                normalImage = getBoxImageByStatus(v.winNum, 0),
                position    = cc.p(xPos, 15),
                clickAction = boxClickAction,
            }
            boxBtn:setTag(v.winNum)
            baseNode:addChild(boxBtn, 1)

            boxBtns[v.winNum] = boxBtn  -- 以积分为键值保存宝箱按钮
            boxBtn.status = 0

            -- 积分描述
            local label = ui.newLabel{
                text    = string.format(TR("%d/%d次"), WinCount,v.winNum),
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
    function baseNode.setBoxStatus(winNum, status)
        local btn = boxBtns[winNum]
        if tolua.isnull(btn) then
            return
        end

        btn.label:setString(string.format(TR("%d/%d次"), WinCount,rewardModelIndexByWinCount[winNum].winNum))
        btn.status = status

        -- 加载宝箱状态对应图片(关闭/打开)
        btn:loadTextureNormal(getBoxImageByStatus(winNum, status))
        btn:loadTexturePressed(getBoxImageByStatus(winNum, status))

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
    function baseNode.getBoxStatus(_, winNum)
        return boxBtns[winNum] and boxBtns[winNum].status
    end

    -- 宝箱的领取状态
    local rewardsStatus = selfData.mCrossServerInfo.PVPinterInfo.WinBox

    for k,v in pairs(rewardModelIndexByWinCount) do
        if WinCount < k then
            baseNode.setBoxStatus(k,0)
        else
            local canReceive = table.foreach(rewardsStatus or {},function ( j,o )
                if k == tonumber(j) and o == 1 then
                    return true
                end
            end)

            if canReceive then
                baseNode.setBoxStatus(k,1)
            else
                baseNode.setBoxStatus(k,2)
            end
        end
    end
end

function CrossServerBattleScene:createTopButton( ... )
    -- body
    local btnInfoList = {
        -- 排名
        [1] = {
            normalImage = "xzyy_10.png",
            position    = cc.p(865 * Adapter.MinScale,self.mContentHeight - 60 * Adapter.MinScale),
            scaleX      = 1.1 * Adapter.MinScale,
            scaleY      = 1.1 * Adapter.MinScale,
            visible     = true,
            clickAction = function()
                local layer = require("Challenge.CrossServerPVP.CrossServerRankLayer").new({
                    --bgFile = "c_23.png",
                    --bgSize = cc.size(940,580),
                    --titleFile = self:getFileNameByDanType(DanImgType.eTitle,DanType.eKing),
                })
                self:addChild(layer,10)
            end
        },
        -- 兑换
        [2] = {
            normalImage = "dwdh_13.png",
            position    = cc.p(975 * Adapter.MinScale, self.mContentHeight - 60 * Adapter.MinScale),
            scaleX      = 1 * Adapter.MinScale,
            scaleY      = 1 * Adapter.MinScale,
            visible     = selfData.mCrossServerInfo.PVPinterInfo and true or false,
            clickAction = function()
                local layer = require("Challenge.CrossServerPVP.CrossServerShopLayer").new({
                        level = selfData.mCrossServerInfo.PVPinterInfo.Lv,
                    })
                self:addChild(layer,10)
            end
        },
        -- 帮助
        [3] = {
            normalImage = "zh_4.png",
            position    = cc.p(755 * Adapter.MinScale, self.mContentHeight - 60 * Adapter.MinScale),
            scaleX      = 1 * Adapter.MinScale,
            scaleY      = 1 * Adapter.MinScale,
            visible     = true,
            clickAction = function()
                ui.showRole(RuleDescription.eCrossServer.desInfor)
            end
        },
        [4] = {
            normalImage = "kfpw2_10.png",
            position    = cc.p(645 * Adapter.MinScale, self.mContentHeight - 60 * Adapter.MinScale),
            scaleX      = 1 * Adapter.MinScale,
            scaleY      = 1 * Adapter.MinScale,
            visible     = (self.mIsCanLookCSBSecond == 1),
            redDotId    = ModuleSub.eGodWorship,
            clickAction = function()
                game.replaceScene(require("Challenge.CrossServerPVP.CSBSecondScene").new(true))
            end
        },
    }

    for _,v in ipairs(btnInfoList) do
        local tempBtn = ui.newButton(v)
        tempBtn:setScale(v.scaleX,v.scaleY)
        tempBtn:setVisible(v.visible)
        self.mNodeRoot:addChild(tempBtn,5)

        if v.redDotId then
            local redCount = NetworkResData:getRedDotInfoById(v.redDotId)
            if redCount >= 1 then
                local tempSprite = ui.createBubble({
                    position = cc.p(tempBtn:getContentSize().width * 0.9, tempBtn:getContentSize().height * 0.9)
                })
                tempBtn:addChild(tempSprite)
            end
        end
    end
end

function CrossServerBattleScene:createBuyBattleTimes( ... )
    -- body
    -- 创建匹配次数购买界面
    local layer
    layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_43.png",
        closeBtnImage = "c_15.png",
        returnAction  = function()
        --关闭按钮执行不同的操作
            layer:removeFromParent()
        end
    }))
    self:addChild(layer,10)
    local w,h = layer.mBgSprite:getContentSize().width,layer.mBgSprite:getContentSize().height

    layer.mCloseButton:setPosition(w * 0.92,h * 0.88)
    --请选择购买斗舞的次数
    local titleLabel = ui.createLabelWithBg({
        bgFilename      = "c_20.png",
        labelStr        = TR("购买次数"),
        color           = ColorList.ccWhite,
        outlineColor    = ColorList.ccOutline,
        outlineSize     = 2,
        fontSize        = 30,
        offsetY         = 10,
        offset          = 20,
        needOutLine     = true,
    })
    titleLabel:setPosition(w * 0.5,h * 0.82)
    layer.mBgSprite:addChild(titleLabel)

    --请选择购买斗舞的次数
    local tipLabel = ui.newLabel({
        text    = TR("请选择购买的次数"),
        x       = w * 0.5,
        y       = h * 0.7,
        color   = ColorList.ccBlack,
        font    = _FONT_LiSHU,
        size    = 30,
    })
    layer.mBgSprite:addChild(tipLabel)

    --找到钻石的图标
    local imageStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
    --创建总价的描述
    local priceLabel = ui.newLabel({
        text    = TR("总价:") .. "{" .. imageStr .. "}" .. "{6c0101}" .. "0",
        font    = _FONT_LiSHU,
        size    = 30,
        color   = ColorList.ccBlack,
    })
    priceLabel:setPosition(w * 0.5,h * 0.36)
    layer.mBgSprite:addChild(priceLabel)

    local vipRow = VipModel.items[NetworkResData:getPlayerInfo().Vip]
    local limitTimes = (vipRow and vipRow.buyKuafuNum) or 10
    local alreadyBought = (selfData.mCrossServerInfo and selfData.mCrossServerInfo.PVPinterInfo and selfData.mCrossServerInfo.PVPinterInfo.BuyCount) or 0
    local canBuyCount = math.max(0, limitTimes - alreadyBought)

    local count = 1
    --计算总价格
    local totalPrice = 0
    local function getPrice()
        --超过11次都按11次的价格计算
        totalPrice = 0
        if selfData.mCrossServerInfo.PVPinterInfo.BuyCount > PvpinterBuynumRelation.items_count then
            totalPrice = count * PvpinterBuynumRelation.items[PvpinterBuynumRelation.items_count].price
        else
            local start = selfData.mCrossServerInfo.PVPinterInfo.BuyCount
            for i = 1,count do
                start = start + 1
                if start > PvpinterBuynumRelation.items_count then
                    totalPrice = totalPrice + PvpinterBuynumRelation.items[PvpinterBuynumRelation.items_count].price
                else
                    totalPrice = totalPrice + PvpinterBuynumRelation.items[start].price
                end
            end
        end
        priceLabel:setString(TR("总价:") .. "{" .. imageStr .. "}" .. totalPrice)
    end

    --显示玩家当前需要购买的次数（支持直接输入数字）
    local buyCountLable = ui.newCountEditBox({
        image     = "sc_3.png",
        x         = w * 0.5,
        y         = h * 0.54,
        fontName  = _FONT_DEFAULT,
        fontSize  = 26,
        fontColor = ColorList.ccWhite,
        value     = count,
        minValue  = 1,
        maxValue  = math.max(1, canBuyCount),
        onChange  = function(val)
            count = val
            getPrice()
        end,
    })
    layer.mBgSprite:addChild(buyCountLable)

    local function onClick(n)
        --if selfData.mCrossServerInfo.PVPinterInfo.BuyCount >= limitTimes then
        --    ui.showFlashView({parent = self,text = TR("购买次数已用完,vip等级越高购买次数越多")})
        --else
            count = count + n
            count = count < 1 and 1 or count
            --if canBuyCount <= count then
            --    ui.showFlashView({parent = self,text = string.format(TR("你当前的vip只能购买%d次"),canBuyCount)})
            --end

            count = count <= canBuyCount and count or canBuyCount
        --end
        buyCountLable:setString(count)
    end

    --创建4个按钮
    local btInfo = {
        {[1] = "-10",[2] = -10,[3] = cc.p(w * 0.18,h * 0.54)},
        {[1] = "-1", [2] = -1, [3] = cc.p(w * 0.32,h * 0.54)},
        {[1] = "+1", [2] = 1,  [3] = cc.p(w * 0.68,h * 0.54)},
        {[1] = "+10",[2] = 10, [3] = cc.p(w * 0.82,h * 0.54)},
    }

    for k,v in pairs(btInfo) do
        local bt = ui.newButton({
            normalImage  = "dwdh_14.png",
            text         = v[1],
            position     = v[3],
            textColor    = cc.c3b(250,250,200),
            outlineColor = ColorList.ccOutline,
            fontSize     = 24,
            clickAction  = function( ... )
                onClick(v[2])
                 --计算价格
                getPrice()
            end
        })
        layer.mBgSprite:addChild(bt)
    end

    --创建确定按钮
    local confirmBt = ui.newButton({
        normalImage  = "c_7.png",
        text         = TR("确定"),
        outlineColor = ColorList.ccOutline,
        fontSize     = 28,
        outlineSize  = 2,
        clickAction  = function()
            if selfData.mCrossServerInfo.PVPinterInfo.BuyCount >= limitTimes then
                ui.showFlashView({parent = self,text = TR("购买次数已用完,会员等级越高购买次数越多")})
                return
            end
            --需要判断下玩家的砖石是否足够
            if NetworkResData:getPlayerInfo().Diamond >= totalPrice then
                --请求服务器购买挑战次数
                self:requestBuyBattleTims(count)
                layer:removeFromParent()
            else
                layer:removeFromParent()
                ShowBuyDiamondHint()
            end
        end
    })
    confirmBt:setPosition(w * 0.68,h * 0.2)
    layer.mBgSprite:addChild(confirmBt)

    --创建取消按钮
    local cancelBt = ui.newButton({
        normalImage  = "c_7.png",
        text         = TR("取消"),
        outlineColor = ColorList.ccOutline,
        fontSize     = 28,
        outlineSize  = 2,
        clickAction  = function()
            layer:removeFromParent()
        end
    })
    cancelBt:setPosition(w * 0.32,h * 0.2)
    layer.mBgSprite:addChild(cancelBt)

    getPrice()
end

-- 玩家匹配赛战斗记录
function CrossServerBattleScene:createBattleRecordUI( ... )
	-- body
    local listViewBgSprite = ui.newScale9Sprite("jd_2.png")
    local listviewBgSize = cc.size(540 * Adapter.MinScale,self.mContentHeight - 215 * Adapter.MinScale)
    listViewBgSprite:setContentSize(listviewBgSize)
    listViewBgSprite:setPosition(cc.p(555 * Adapter.MinScale,115 * Adapter.MinScale))
    listViewBgSprite:setAnchorPoint(cc.p(0,0))
    self.mNodeRoot:addChild(listViewBgSprite)
    listViewBgSprite:setVisible(false)

    local listViewSize = cc.size(506 * Adapter.MinScale,self.mContentHeight - 255 * Adapter.MinScale)
    self.mBattleRecordView = ccui.ListView:create()
    self.mBattleRecordView:setDirection(ccui.ScrollViewDir.vertical)
    self.mBattleRecordView:setBounceEnabled(true)
    self.mBattleRecordView:setContentSize(listViewSize)
    self.mBattleRecordView:setPosition(cc.p(18 * Adapter.MinScale, 20 * Adapter.MinScale))
    listViewBgSprite:addChild(self.mBattleRecordView)

    local defaultW = 506
    local defaultH = 130

    local cellSize = cc.size(listViewSize.width,130 * Adapter.MinScale)

    --普通战报
    local function cellForListView( index,data )
        -- body
        -- item 父节点
        local cellRoot = ccui.Layout:create()
        cellRoot:setContentSize(cellSize)

        local tempSprite = cc.Scale9Sprite:create("c_19.png")
        tempSprite:setContentSize(cc.size(cellSize.width, cellSize.height * 7 / defaultH ))
        tempSprite:setPosition(cc.p(cellSize.width / 2, cellSize.height * 5 / defaultH))
        tempSprite:setScale(Adapter.MinScale)
        cellRoot:addChild(tempSprite)

        -- 时间
        local timeLab = ui.newLabel({
            text        = formatTime(data.Crdate - NetworkResData:getCurrentTime())..TR("前"),
            color       = ColorList.ccGold,
            needOutLine = true,
            size        = 22 * Adapter.MinScale,
            font        = _FONT_PANGWA,
        })
        timeLab:align(display.LEFT_CENTER,cellSize.width * 5 / defaultW,cellSize.height * 110 / defaultH)
        cellRoot:addChild(timeLab)

        -- 胜负
        local resultSprite = ui.newSprite(data.IfWin and "kfpw_17.png" or "kfpw_18.png")
        resultSprite:setScale(Adapter.MinScale)
        resultSprite:setPosition(cc.p(cellSize.width * 230 /  defaultW,cellSize.height * 110 / defaultH))
        cellRoot:addChild(resultSprite)

        local resultStr = data.IfWin and ColorList.green.."+" or ColorList.red.."-"
        resultStr = resultStr..tostring(math.abs(self:calcVictorNum(data.BeforeRate,data.BeforeLv,data.AfterRate,data.AfterLv,data.IsUp)))

        -- 分数结果
        local resultLab = ui.newLabel({
            text        = data.IsUp and ColorList.green..TR("晋级赛") or resultStr,
            size        = 24 * Adapter.MinScale,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        resultLab:align(display.LEFT_CENTER,cellSize.width * 270 / defaultW,cellSize.height * 110 / defaultH)
        cellRoot:addChild(resultLab)

        local mySelfInfo = NetworkResData:getPlayerInfo(false)
        local battlePlayerData = {
            [1] = {
                HeadImageId = mySelfInfo.HeadImageId,
                FAP         = mySelfInfo.FAP,
                name        = mySelfInfo.PlayerName,
            },
            [2] = {
                HeadImageId = data.TargetHeadImageId,
                FAP         = data.TargetFAP,
                name        = data.TargetName,
            },
        }

        for i,v in ipairs(battlePlayerData) do
            local dynamicPosX = ( i - 1 ) * 270 * Adapter.MinScale
            local playerCard = require("Common.CardNode").new({
                isBigCard       = false,
                isTouchEnabled  = false,
                onClickCallback = function(cardNode, data)end
            })
            playerCard:setPosition(cc.p(40 * Adapter.MinScale + dynamicPosX, cellSize.height / 2 - 15 * Adapter.MinScale))
            playerCard:setScale(0.8 * Adapter.MinScale)
            playerCard:setHero({HeroModelId = v.HeadImageId},{CardShowAttr.eBorder})
            cellRoot:addChild(playerCard)

            local playerNameLab = ui.newLabel({
                text        = v.name,
                color       = ColorList.ccWhite,
                size        = 20 * Adapter.MinScale,
                needOutLine = true,
                font        = _FONT_PANGWA,
            })
            playerNameLab:align(display.LEFT_CENTER,80 * Adapter.MinScale + dynamicPosX,cellSize.height / 2 + 3 * Adapter.MinScale)
            cellRoot:addChild(playerNameLab)

            local FAPLab = ui.newLabel({
                text        = TR("战力:"),
                size        = 20 * Adapter.MinScale,
                color       = ColorList.ccWhite,
                needOutLine = true,
                font        = _FONT_PANGWA,
            })
            FAPLab:align(display.LEFT_CENTER,80 * Adapter.MinScale + dynamicPosX,cellSize.height / 2 -33 * Adapter.MinScale)
            cellRoot:addChild(FAPLab)

            local FAPValueLab = ui.newLabel({
                text        = NumberToBigUnit(v.FAP),
                size        = 20 * Adapter.MinScale,
                color       = ColorList.ccGreen,
                needOutLine = true,
                font        = _FONT_PANGWA,
            })
            FAPValueLab:align(display.LEFT_CENTER,130 * Adapter.MinScale + dynamicPosX,cellSize.height / 2 -33 * Adapter.MinScale)
            cellRoot:addChild(FAPValueLab)
        end

        local VSSprite = ui.newSprite("ggzj_2.png")
        VSSprite:setPosition(cc.p(cellSize.width / 2 - 15 * Adapter.MinScale,cellSize.height / 2 - 15 * Adapter.MinScale))
        VSSprite:setScale(0.8 * Adapter.MinScale)
        cellRoot:addChild(VSSprite)

        return cellRoot
    end

    -- 时间掉分战报
    local function cellForListView_IsTimeDown( index,data )
        -- body
        local cellRoot = ccui.Layout:create()
        cellRoot:setContentSize(cellSize)

        local tempSprite = cc.Scale9Sprite:create("c_19.png")
        tempSprite:setContentSize(cc.size(cellSize.width, cellSize.height * 7 / defaultH))
        tempSprite:setPosition(cc.p(cellSize.width / 2, cellSize.height * 10 / defaultH))
        cellRoot:addChild(tempSprite)

        local loseVictorNum = self:calcVictorNum(data.BeforeRate,data.BeforeLv,data.AfterRate,data.AfterLv,data.IsUp)
        local tempLab = ui.newLabel({
            text        = string.format(TR("%s你已经%s%d%s天没有参加跨服战,胜点损失:%s%d"),ColorList.green,ColorList.red,data.TimeDownDays,ColorList.green,ColorList.red,loseVictorNum),
            size        = 20 * Adapter.MinScale,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLab:align(display.LEFT_CENTER,10 * Adapter.MinScale,cellSize.height / 2)
        cellRoot:addChild(tempLab)

        return cellRoot
    end

    local function reloadData( data )
        -- body
        listViewBgSprite:setVisible(true)
        if not tolua.isnull(self.mBattleRecordView) then
            self.mBattleRecordView:removeAllItems()
        end
        if not tolua.isnull(self.mEmptyBattleHint) then
            self.mEmptyBattleHint:removeFromParent()
            self.mEmptyBattleHint = nil
        end

        if #data > 0 then
            for k,v in ipairs(data) do
                local item
                if v.IsTimeDown then
                    item = cellForListView_IsTimeDown(k,v)
                else
                    item = cellForListView(k,v)
                end
                self.mBattleRecordView:pushBackCustomItem(item)
            end
        else
            local emptyHintSprite = ui.createLabelWithBg{
                bgFilename  = "c_136.png",
                labelStr    = TR("暂无战报"),
                fontSize    = 34,
                fontName    = _FONT_PANGWA,
                needOutLine = true,
                offsetY     = -30,
                offset      = 300,
            }
            emptyHintSprite:setPosition(listViewBgSprite:getContentSize().width * 0.5, listViewBgSprite:getContentSize().height * 0.6)
            emptyHintSprite:setScale(0.7)
            listViewBgSprite:addChild(emptyHintSprite)
            self.mEmptyBattleHint = emptyHintSprite
        end
    end
    self.mBattleRecordView._reload_data = reloadData
end

-- 显示对阵信息动画
function CrossServerBattleScene:showFightInfo(left, right, callback)
    local tempLayer = require("Common.ModalColorLayer").new({
        bgImage         = "",
        needDealMargin  = false,
        closeBtnImage   = "",
    })
    self:addChild(tempLayer)
    ui.registerSwallowTouch({node = tempLayer})

    local function createPlayerInfo( parent, info, offsetX )
        local tempSize = parent:getContentSize()
        local tempLabel = ui.newLabel{
            text        = string.format(TR("等级%d %s"), info.Lv, info.Name),
            size        = 24,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.8))
        parent:addChild(tempLabel)

        tempLabel = ui.newLabel{
            text        = TR("服务器"),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.5))
        parent:addChild(tempLabel)

        local tempSprite = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.ServerName,
            fontSize    = 22,
            fontName    = _FONT_PANGWA,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(155 + offsetX, tempSize.height * 0.5))
        parent:addChild(tempSprite)

        tempLabel = ui.newLabel{
            text        = TR("战斗力"),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.2))
        parent:addChild(tempLabel)

        tempSprite = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.FAP,
            fontSize    = 22,
            fontName    = _FONT_PANGWA,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(155 + offsetX, tempSize.height * 0.2))
        parent:addChild(tempSprite)
    end

    local function createFigure( info )
        local tempHeroModel = HeroModel.items[info.HeroModelId]
        local figureName = tempHeroModel.largePic
        if tempHeroModel.specialType == 255 and info.FashionModelId then -- 主角
            local fashionModel = FashionModel.items[info.FashionModelId]
            if fashionModel then
                figureName = fashionModel.actionPic
            end
        end

        return figure.createFigure({
            figureName  = figureName,
            static      = true,
            scale       = 0.6,
        })
    end

    local tempInfo = {
        {
            Info   = left,
            Point1 = cc.p(0, display.cy),
            Point2 = cc.p(display.cx - 280, display.cy),
            Point3 = cc.p(0, display.cy),
            Point4 = cc.p(1, -0.2),
            BgSkewY = 180,
            OffsetX = -20,
        },
        {
            Info   = right,
            Point1 = cc.p(display.width, display.cy),
            Point2 = cc.p(display.cx + 280, display.cy),
            Point3 = cc.p(display.width, display.cy),
            Point4 = cc.p(0, -0.2),
            BgSkewY = 0,
            OffsetX = -10,
        }
    }
    for i, v in ipairs(tempInfo) do
        local tempWidget = ccui.Widget:create()
        tempWidget:setPosition(v.Point1)
        tempWidget:setAnchorPoint(cc.p(0.5, 0.5))
        tempLayer:addChild(tempWidget)

        local tempSprite = ui.newSprite("ggzj_10.png")
        local tempSize = tempSprite:getContentSize()
        tempSprite:setTextureRect(cc.rect(0, 20, tempSize.width - 80, tempSize.height - 40))
        tempSize.height = tempSize.height - 40
        tempSize.width = tempSize.width - 80
        tempWidget:setContentSize(tempSize)

        tempSprite:setRotationSkewY(v.BgSkewY)
        tempSprite:setPosition(cc.p(tempSize.width / 2, tempSize.height / 2))
        tempWidget:addChild(tempSprite)

        createPlayerInfo(tempWidget, v.Info, v.OffsetX)

        local tempSize = tempSprite:getContentSize()
        local tempFigure = createFigure(v.Info)
        tempFigure:setPosition(cc.p(tempSize.width * v.Point4.x, tempSize.height * v.Point4.y))
        tempWidget:addChild(tempFigure)

        local tempAction = {
            cc.MoveTo:create(0.25, v.Point2),
            cc.DelayTime:create(0.5),
            cc.MoveTo:create(0.25, v.Point3),
        }
        tempWidget:runAction(cc.Sequence:create(tempAction))
    end
    
    local vsSprite = cc.Sprite:create("ggzj_2.png")
    vsSprite:setScale(6)
    vsSprite:setPosition(cc.p(display.cx, display.cy))
    vsSprite:setOpacity(0)
    tempLayer:addChild(vsSprite)

    -- VS精灵动作
    local vsAction = {
        cc.Spawn:create{
            cc.ScaleTo:create(0.25, 1),
            cc.FadeIn:create(0.25),
        },
        cc.DelayTime:create(0.5),
        cc.FadeOut:create(0.25),
        cc.CallFunc:create(function()
            local _ = callback and callback()
            tempLayer:removeFromParent()
        end)
    }
    vsSprite:runAction(cc.Sequence:create(vsAction))
end

-- 晋级赛挑战者列表
function CrossServerBattleScene:createPromotionBattleView( ... )
    -- body
    local playerData = {
        [1] = cc.p(820 * Adapter.MinScale, self.mContentHeight - 240 * Adapter.MinScale),
        [2] = cc.p(610 * Adapter.MinScale, 270 * Adapter.MinScale),
        [3] = cc.p(1030 * Adapter.MinScale, 270 * Adapter.MinScale),
    }

    local needVictorNum = 2
    for i,v in ipairs(playerData) do
        local tempData = selfData.mCrossServerInfo.PVPinterUpingInfo[i]
        if not tempData then
            return
        end

        local rootNode = cc.Node:create()
        rootNode:setPosition(v)
        rootNode:setVisible(false)
        rootNode:setScale(Adapter.MinScale)
        self.mNodeRoot:addChild(rootNode,5)

        local headModel = HeroModel.items[tempData.HeadImageId]
        local nameLabel = require("Formation.EmbattleLayer"):createNameLabel(tempData.Name,
            (headModel and GetColorByQuality(headModel.quality,1,true)) or ColorList.ccBlack)
        nameLabel:setPosition(-90, 180)
        nameLabel:setLocalZOrder(10)
        rootNode:addChild(nameLabel)

        local danItem = PvpinterLvRelation.items[normalizeDan(tempData.PVPInterLv)] or PvpinterLvRelation.items[1]
        local danLab = ui.newLabel({
            text        = tostring(tempData.Lv)..TR(" 段位:")..(danItem and danItem.name or ""),
            size        = 20,
            font        = _FONT_PANGWA,
            needOutLine = true,
            color       = ColorList.ccWhite,
        })
        danLab:setAnchorPoint(cc.p(0.5,0.5))
        danLab:setPosition(cc.p(0,-35))
        rootNode:addChild(danLab,5)

        local FAPLabel = ui.newLabel({
            text        = string.format("%s%s%d",TR("战斗力:"),ColorList.green,tempData.FAP),
            size        = 20,
            font        = _FONT_PANGWA,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = ui.TEXT_ALIGN_CENTER,
        })
        FAPLabel:setAnchorPoint(cc.p(0.5,0.5))
        FAPLabel:setPosition(cc.p(0,-65))
        rootNode:addChild(FAPLabel,5)

        local sHeroNodeBkg = cc.Sprite:create("bz_1.png")
        sHeroNodeBkg:setPosition(cc.p(0,0))
        sHeroNodeBkg:setScale(0.9)
        rootNode:addChild(sHeroNodeBkg)

        local figureNode = figure.createFigure({
            heroModelID  = tempData.HeadImageId,
            figureName   = ConfigFunc:getHeroLargePic(tempData.HeadImageId),
            parent       = rootNode,
            position     = cc.p(0,0),
            shadow       = false,
            scale        = 0.5,
            buttonAction = function ( ... )
                -- body
                if NetworkResData:getPlayerInfo().STA < PvpinterConfig.items[1].fightSTA then
                    showStaOrVitNotEnough(ResourcetypeSub.eSTA,function( ... )end)
                    return
                end

                self:requestBattleForUpGrade(tempData.TargetId,{
                    Name = tempData.Name,
                    FAP = tempData.FAP
                })
            end,
        })

        local imgStr
        if tempData.Status == 0 then
            --imgStr = "kfpw_36.png"
        elseif tempData.Status == 1 then
            imgStr = "kfpw_36.png"
        else
            imgStr = "kfpw_37.png"
            needVictorNum = needVictorNum - 1
        end

        if imgStr then
            local resultImg = ui.newSprite(imgStr)
            resultImg:setPosition(50,10)
            rootNode:addChild(resultImg)
        end
        rootNode:setVisible(true)
    end

    -- 晋级赛胜利奖励
    local rewardNode = cc.Node:create()
    rewardNode:setPosition(cc.p(585 * Adapter.MinScale,20 * Adapter.MinScale))
    rewardNode:setScale(Adapter.MinScale)
    self.mNodeRoot:addChild(rewardNode,5)

    local rewardBgSprite = ui.newSprite("jd_2.png")
    rewardBgSprite:setScale(520 / rewardBgSprite:getContentSize().width,130 / rewardBgSprite:getContentSize().height)
    rewardBgSprite:setPosition(cc.p(250,65))
    rewardNode:addChild(rewardBgSprite)

    local PVPinterInfo = selfData.mCrossServerInfo.PVPinterInfo
    local curDan = normalizeDan(PVPinterInfo.Lv)
    local nextDan = math.min(8, curDan + 1)
    local upgradeData = PvpinterLvRelation.items[nextDan] or PvpinterLvRelation.items[curDan] or PvpinterLvRelation.items[1]

    local upgradeLab = ui.newLabel({
        text        = string.format(TR("胜利%s%d%s场晋级%s"),ColorList.gold,needVictorNum,ColorList.white,upgradeData.name),
        size        = 20,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    upgradeLab:align(display.LEFT_CENTER,10,105)
    rewardNode:addChild(upgradeLab)

    local timeDownLab = ui.newLabel({
        text        = TR("挑战倒计时:"),
        size        = 20,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    timeDownLab:align(display.LEFT_CENTER,220,105)
    rewardNode:addChild(timeDownLab)

    local timeDownValueLab = ui.newLabel({
        text        = formatTime(selfData.mCrossServerInfo.PVPinterUpDefaultTime - NetworkResData:getCurrentTime()),
        color       = ColorList.ccGreen,
        size        = 22,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    timeDownValueLab:align(display.LEFT_CENTER,350,105)
    rewardNode:addChild(timeDownValueLab)

    schedule(timeDownValueLab, function()
        local tempCount = selfData.mCrossServerInfo.PVPinterUpDefaultTime - NetworkResData:getCurrentTime()
        timeDownValueLab:setString(formatTime(tempCount))
        timeDownValueLab:setAnchorPoint(cc.p(0,0.5))
    end, 1.0)

    local rewardLab = ui.newLabel({
        text        = string.format("Thưởng %s:",upgradeData.name),
        size        = 22,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    rewardLab:align(display.LEFT_CENTER,10,50)
    rewardNode:addChild(rewardLab)

    -- 判断是否是赛季第一次晋级到下一个段位
    if PVPinterInfo.Lv + 1 > PVPinterInfo.HistoryMaxLv then
        local rewardListView = ccui.ListView:create()
        rewardListView:setDirection(ccui.ScrollViewDir.horizontal)
        rewardListView:setBounceEnabled(true)
        rewardListView:setContentSize(cc.size(360,70))
        rewardListView:setPosition(cc.p(15 + rewardLab:getContentSize().width, 10))
        rewardNode:addChild(rewardListView)

        for i,v in ipairs(AnalysisStrResList(upgradeData.lvUpRewardsFirst)) do
            local tempCard = require("Common.CardNode").new({
                isBigCard        = false,
                isTouchEnabled   = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled   = true,
            })

            tempCard:setCardData({
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            tempCard:setScale(0.8)
            rewardListView:pushBackCustomItem(tempCard)
        end
    else
        local remindLab = ui.newLabel({
            text        = TR("暂无奖励"),
            size        = 22,
            needOutLine = true,
        })
        remindLab:align(display.LEFT_CENTER,15 + rewardLab:getContentSize().width,50)
        rewardNode:addChild(remindLab)
    end
end

-- 开始跨服战
function CrossServerBattleScene:startBattle( ... )
    -- body
    local isLookCSBSecond = self.mIsCanLookCSBSecond
    local fightData = selfData.mCurPvpBattleInfo.FightInfo
    if fightData and type(fightData.FightObjs) == "table" then
        for _, obj in pairs(fightData.FightObjs) do
            if type(obj) == "table" then
                obj.CombatRounds = -1
            end
        end
    end
    local display = getBattleDisplayInfo(BattleType.eCrossServer)  
    require("ComBattle.BattleEntry"):startBattle({
        data        = fightData,
        mapId       = ConfigFunc:getBattleNodeBgList(),
        skip        = display.skip,
        tuoguan     = display.tuoguan,
        skill       = display.skill,
        callback    = function(result)
            local hasRealResult = (type(result) == "table" and result.result ~= nil)
            local curInfo = selfData.mCurPvpBattleInfo
            local serverWin = (curInfo and curInfo.IsWinFight == 1)
            local realWin = serverWin
            if hasRealResult then
                realWin = (result.result == true or result.result == 1)
            end
            local beforeSnap = selfData.mCurBattleBeforeInfo or {}
            local isUpBattle = (beforeSnap.IsUp == true)

            local function showBalance()
                local layer = require("Grab.FightBalanceLayer").new({
                    type        = BattleType.eCrossServer,
                    enemyName   = curInfo.TargetInfo.Name,
                    enemyFap    = curInfo.TargetInfo.FAP,
                    enemyId     = curInfo.TargetInfo.PlayerId or curInfo.TargetInfo.Id,
                    fightValue  = curInfo,
                    shengdian   = curInfo.VictorNum,
                    zhanji      = curInfo.BattleStatus,
                    buttonFunc  = function(layer)
                        game.replaceRootScene(require("Challenge.CrossServerPVP.CrossServerBattleScene").new(isLookCSBSecond))
                    end
                })
                cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            end

            if hasRealResult and curInfo and (realWin ~= serverWin) then
                local winInt = realWin and 1 or 0
                local targetId = curInfo.TargetInfo and (curInfo.TargetInfo.PlayerId or curInfo.TargetInfo.Id) or ""
                curInfo.IsWinFight = winInt
                curInfo.IsWin = winInt
                curInfo.FightResult = winInt
                curInfo.Win = realWin
                HttpRequest("PVPinter", "FightSync", { tostring(targetId), winInt }, function(syncRet)
                    if syncRet and syncRet.Status == 0 and type(syncRet.Value) == "table" then
                        local v = syncRet.Value
                        if v.IsWinFight ~= nil then
                            curInfo.IsWinFight = v.IsWinFight
                            curInfo.IsWin = v.IsWin or v.IsWinFight
                            curInfo.FightResult = v.FightResult or v.IsWinFight
                        end
                        if v.BaseGetGameResourceList ~= nil then
                            curInfo.BaseGetGameResourceList = v.BaseGetGameResourceList
                        end
                        if v.PVPinterInfo then
                            local bRate = v.BeforeRate or beforeSnap.Rate or v.PVPinterInfo.Rate
                            local bLv = v.BeforeLv or beforeSnap.Lv or v.PVPinterInfo.Lv
                            curInfo.PVPinterInfo = v.PVPinterInfo
                            curInfo.VictorNum = self:calcVictorNum(bRate, bLv, v.PVPinterInfo.Rate, v.PVPinterInfo.Lv, isUpBattle)
                            selfData.mIsDownDan = ((v.PVPinterInfo.Lv - bLv) < 0)
                        end
                        if v.PVPinterFightLog then
                            curInfo.PVPinterFightLog = v.PVPinterFightLog
                            if type(selfData.mBattleRecordList) == "table" and #selfData.mBattleRecordList > 0 then
                                selfData.mBattleRecordList[1] = v.PVPinterFightLog
                            end
                        end
                        if isUpBattle then
                            selfData.mIsSucess = v.IsSucess
                            local nextTotalUp = (beforeSnap.TotalUpGradeBefore or 0) + 1
                            local battleStatus = { win = 0, lose = 0 }
                            if not v.PVPinterUpingInfo then
                                if selfData.mIsSucess == 2 then
                                    battleStatus.win = 2
                                    battleStatus.lose = math.max(0, nextTotalUp - 2)
                                elseif selfData.mIsSucess == 1 then
                                    battleStatus.lose = 2
                                    battleStatus.win = math.max(0, nextTotalUp - 2)
                                end
                                selfData.mTotalUpGrade = 0
                            else
                                for _, upItem in ipairs(v.PVPinterUpingInfo) do
                                    if upItem.Status == 1 then
                                        battleStatus.lose = battleStatus.lose + 1
                                    elseif upItem.Status == 2 then
                                        battleStatus.win = battleStatus.win + 1
                                    end
                                end
                                selfData.mTotalUpGrade = nextTotalUp
                            end
                            curInfo.BattleStatus = battleStatus
                        end
                        self:updateCrossSeverInfo({
                            PVPinterInfo = v.PVPinterInfo,
                            PVPinterUpingInfo = v.PVPinterUpingInfo,
                        }, isUpBattle)
                    end
                    showBalance()
                end)
                return
            end
            showBalance()
        end})
end

-- 需要自己计算胜点,显示
function CrossServerBattleScene:calcVictorNum( beforeRate,beforeLv,afterRate,afterLv,isUp )
    -- body
    local beforeVit,afterVit
    if beforeLv < afterLv or isUp then
        -- 晋级
        beforeVit = self:rateConvertToVictor(beforeRate,beforeLv)
        afterVit = self:rateConvertToVictor(afterRate,beforeLv)
        return math.max(0, afterVit - beforeVit)
    elseif beforeLv > afterLv then
        -- 掉级
        beforeVit = self:rateConvertToVictor(beforeRate,beforeLv)
        afterVit = LVCHA - self:rateConvertToVictor(afterRate,afterLv)
        return -(beforeVit + afterVit)
    else
        -- 正常
        beforeVit = self:rateConvertToVictor(beforeRate,beforeLv)
        afterVit = self:rateConvertToVictor(afterRate,beforeLv)
        return afterVit - beforeVit
    end
    return 0
end


-- 请求数据,截取基本信息 进行更新
function CrossServerBattleScene:updateCrossSeverInfo( val,isUp )
    if val.PVPinterInfo then
        -- 更新基本信息
        selfData.mCrossServerInfo.PVPinterInfo = val.PVPinterInfo
    end

    if val.PVPinterUpingInfo or isUp then
        -- 更新晋级赛信息
        selfData.mCrossServerInfo.PVPinterUpDefaultTime = NetworkResData:getCurrentTime() + 24 * 3600
        selfData.mCrossServerInfo.PVPinterUpingInfo = val.PVPinterUpingInfo
    end

    -- 每次进行战斗要求返回此次战报,避免重新拉取
    if val.PVPinterFightLog then
            selfData.mBattleRecordList = selfData.mBattleRecordList or {}
        table.insert(selfData.mBattleRecordList,1,val.PVPinterFightLog)
        if #selfData.mBattleRecordList > 10 then
            if selfData.mBattleRecordList[11] then
                table.remove(selfData.mBattleRecordList,11)
            end
        end
    end
    selfData.lastUpdateTime = NetworkResData:getCurrentTime()
end

--[[function  CrossServerBattleScene:getRestoreData( ... )
    -- body
    -- 加入上次更新个人信息时间
    return { --battleRecordList = self.mBattleRecordList,
             crossSeverInfo = selfData.mCrossServerInfo or nil,
             isSucess = self.mCurPvpBattleInfo.IsSucess or nil,
             isDownDan = self.mIsDownDan or false,
             battleInfo = self.mCurPvpBattleInfo or nil,
             lastUpdateTime = NetworkResData:getCurrentTime()}
end]]

------  网络请求 ------

-- 请求跨服战基本信息
function CrossServerBattleScene:requestCrossSeverInfo( ... )
    -- body
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "GetPVPInterInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            selfData.mCrossServerInfo = retVal.Value
            self:createMySelfInfoUI()
        end
    end)
end

-- 请求对战记录列表
function CrossServerBattleScene:requestBattleRecordList( ... )
    -- body
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "GetPVPinterFightLog", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            selfData.mBattleRecordList = retVal.Value.PVPinterFightLog
            selfData.lastUpdateTime = NetworkResData:getCurrentTime()
            self.mBattleRecordView._reload_data(selfData.mBattleRecordList)
        end
    end)
end

-- 请求快速匹配
function CrossServerBattleScene:requestBattleForMatch( ... )
    -- body
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "FightForMatch", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 判断是否掉段位
            if retVal.Value.PVPinterInfo.Lv - selfData.mCrossServerInfo.PVPinterInfo.Lv < 0 then
                selfData.mIsDownDan = true
            end

            selfData.mCurPvpBattleInfo = retVal.Value

            local beforeInfo = selfData.mCrossServerInfo.PVPinterInfo
            local afterInfo = retVal.Value.PVPinterInfo
            selfData.mCurBattleBeforeInfo = {
                Rate = beforeInfo and beforeInfo.Rate or afterInfo.Rate,
                Lv = beforeInfo and beforeInfo.Lv or afterInfo.Lv,
                IsUp = false,
                TotalUpGradeBefore = selfData.mTotalUpGrade or 0,
            }
            selfData.mCurPvpBattleInfo.VictorNum = self:calcVictorNum(beforeInfo.Rate,beforeInfo.Lv,afterInfo.Rate,afterInfo.Lv)

            -- 匹配赛需要取之前的段位计算
            self:updateCrossSeverInfo(retVal.Value,false)

            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self:showFightInfo(
                {   -- 左边信息
                    ServerName  = serverInfo["ServerName"],
                    FAP         = playerInfo["FAP"],
                    Name        = playerInfo["PlayerName"],
                    Lv          = playerInfo["Lv"],
                    HeroModelId = playerInfo["HeadImageId"],
                    FashionModelId = playerInfo["FashionModelId"],
                },
                {
                    ServerName  = retVal.Value.TargetInfo["Zone"],
                    FAP         = retVal.Value.TargetInfo["FAP"],
                    Name        = retVal.Value.TargetInfo["Name"],
                    Lv          = retVal.Value.TargetInfo["Lv"],
                    HeroModelId = retVal.Value.TargetInfo["HeadImageId"],
                    FashionModelId = retVal.Value.TargetInfo["FashionModelId"],
                },
                function ( ... )
                    self:startBattle()
                end)        -- callback
        end
    end)
end

-- 请求晋级赛挑战
function CrossServerBattleScene:requestBattleForUpGrade( id ,targetInfo )
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "FightForUping", { id }, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            selfData.mIsSucess = retVal.Value.IsSucess
            selfData.mCurPvpBattleInfo = retVal.Value
            selfData.mCurPvpBattleInfo.TargetInfo = targetInfo
            selfData.mBattleRecordList = nil
            local prevTotalUp = selfData.mTotalUpGrade or 0
            selfData.mTotalUpGrade = prevTotalUp + 1
            -- 晋级赛需要取当前段位计算
            local beforeInfo = selfData.mCrossServerInfo.PVPinterInfo
            local afterInfo = retVal.Value.PVPinterInfo
            selfData.mCurBattleBeforeInfo = {
                Rate = beforeInfo and beforeInfo.Rate or afterInfo.Rate,
                Lv = beforeInfo and beforeInfo.Lv or afterInfo.Lv,
                IsUp = true,
                TotalUpGradeBefore = prevTotalUp,
            }
            selfData.mCurPvpBattleInfo.VictorNum = self:calcVictorNum(beforeInfo.Rate,beforeInfo.Lv,afterInfo.Rate,afterInfo.Lv,true)

            -- 晋级赛结算计算当前晋级赛战绩 几胜几负
            local battleStatus = {
                    win = 0,
                    lose = 0,
                }

            -- 晋级成功或失败后不再返回晋级赛信息
            if not retVal.Value.PVPinterUpingInfo then
                if selfData.mIsSucess == 2 then
                    battleStatus.win = 2
                    battleStatus.lose = selfData.mTotalUpGrade - 2
                elseif selfData.mIsSucess == 1 then
                    battleStatus.lose = 2
                    battleStatus.win = selfData.mTotalUpGrade - 2
                end
                selfData.mTotalUpGrade = 0
            else
                for _,v in ipairs(retVal.Value.PVPinterUpingInfo or {}) do
                    if v.Status == 1 then
                        battleStatus.lose = battleStatus.lose + 1
                    elseif v.Status == 2 then
                        battleStatus.win = battleStatus.win + 1
                    end
                end
            end
            dump(battleStatus,"晋级赛比赛情况")
            selfData.mCurPvpBattleInfo.BattleStatus = battleStatus

            self:updateCrossSeverInfo(retVal.Value,true)
            self:startBattle()
        end
    end)
end

-- 请求购买匹配次数
function CrossServerBattleScene:requestBuyBattleTims( times , callback )
    -- body
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "BuyFightCount", {times}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            ui.showFlashView({parent = self,text = TR("购买成功!")})
            -- 更新次数显示
            self._update_battle_times(retVal.Value.PVPinterInfo.FightCount)
            -- 更新需要更新的基本信息
            selfData.mCrossServerInfo.PVPinterInfo.FightCount = retVal.Value.PVPinterInfo.FightCount
            selfData.mCrossServerInfo.PVPinterInfo.BuyCount = retVal.Value.PVPinterInfo.BuyCount
        else
            ui.showFlashView({parent = self,text = TR("购买失败!")})
        end
    end)
end

return CrossServerBattleScene