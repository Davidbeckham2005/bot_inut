--[[
-- 文件名：XunYuScene.lua
-- 描述：寻玉模块
-- 创建人：zhangwei
-- 创建时间：2015.04.20
--]]

require("Config.ExploreConfig")
require("Config.ExploreDropTextRelation")
require("Config.ExploreBaseAwardsRelation")
require("Config.ExploreResetUseRelation")
require("Config.ExploreRewardModel")
require("Config.ExploreRewardNumsRelation")
require("Config.VipModel")
require("Config.ModuleSubModel")

local gExited = false

local CacheData = require("Common.PlayerCacheData")


local Ctrl = require("Common.Ctrl")
local XunYuRecoverTime = 0

local XunYuScene = class("XunYuScene", function(params)
    return Ctrl.newFrame({
        name= "XunYuScene",
        background= "gh_47.jpg",
    })
end)

function XunYuScene:convertPosition(x, y)
    local lo, hi = self._safeMin, self._safeMax
    return cc.p(
        lo.x + (x or 0) * (hi.x - lo.x) / CONFIG_SCREEN_WIDTH,
        lo.y + (y or 0) * (hi.y - lo.y) / CONFIG_SCREEN_HEIGHT
    )
end

--[[
params:
{
    onCloseCallback = function
}
--]]
function XunYuScene:ctor(params)
    self.mParams = params or {}

    gExited = false

    local parent = self:getInnerContainer()
    self._safeMin = parent:convertToNodeSpace(cc.p(
        Adapter.SafeLeft or 0, Adapter.SafeBottom or 0
    ))
    self._safeMax = parent:convertToNodeSpace(cc.p(
        Adapter.SafeRight or display.width, Adapter.SafeTop or display.height
    ))

    local moduleSub = ModuleSubModel.items[ModuleSub.ePracticeOneKeyExplore]
    local player = NetworkResData:getPlayerInfo()
    self.model = {
        player = player,
        -- 恢复
        restore_interval = ExploreConfig.items[1].restoreFightNumDaily,
        restore_time = 0,
        -- 购买
        buy_max = VipModel.items[player.Vip].exploreMaxNum,
        buy_num = 0,
        -- 寻玉
        xun_max = ExploreConfig.items[1].fightNumMax,
        xun_num = player.XYCurCount or 0,
        xun_run = false,
        xun_pending = 0,
        xun_day_num = 0,  -- 今日次数
        -- 一键寻玉
        auto_state = false,
        auto_viplv = moduleSub.advancedOpenVIPLv,
    }
    self.handler = {}
    self._rview_lane = 0
    self:initCachedTime()


    -- action
    self.model.action_time = 0
    self.model.action_duration = 1.0
    self.model.action_running = false

    -- effect
    self.model.effect_queue = {}

    -- request
    self.model.request_block = false
    self.model.request_running = false
    self.model.xunyu_result = nil


    local function autoPos(x, y)
        return self:convertPosition(x, y)
    end

    -- hd
    local pos11 = autoPos(930, 325)
    local pos12 = autoPos(-250, 300)

    local pos21 = autoPos(930, 325)
    local pos22 = autoPos(-250, 150)

    local pos31 = autoPos(930, 325)
    local pos32 = autoPos(-250, -120)

    local pos41 = autoPos(930, 325)
    local pos42 = autoPos(0, -100)

    local pos51 = autoPos(930, 325)
    local pos52 = autoPos(400, -120)
    self.model.action_hd_list = {
        {
            node = nil,
            image = "xy_hd1.png",
            [1] = {x= pos11.x, y= pos11.y, scale= 0.2, fade= 255},
            [4] = {x= pos12.x, y= pos12.y, scale= 2.0, fade= 255},
        },
        {
            node = nil,
            image = "xy_hd2.png",
            [1] = {x= pos21.x, y= pos21.y, scale= 0.2, fade= 255},
            [4] = {x= pos22.x, y= pos22.y, scale= 2.0, fade= 255},
        },
        {
            node = nil,
            image = "xy_hd3.png",

            [1] = {x= pos31.x, y= pos31.y, scale= 0.2, fade= 255},
            [4] = {x= pos32.x, y= pos32.y, scale= 2.0, fade= 255},
        },
        {
            node = nil,
            image = "xy_hd4.png",
            [1] = {x= pos41.x, y= pos41.y, scale= 0.2, fade= 255},
            [4] = {x= pos42.x, y= pos42.y, scale= 2.0, fade= 255},
        },
        {
            node = nil,
            image = "xy_hd5.png",
            [1] = {x= pos51.x, y= pos51.y, scale= 0.2, fade= 255},
            [4] = {x= pos52.x, y= pos52.y, scale= 2.0, fade= 255},
        },
    }
    self:tweenHaiDao()

    -- yc
    local pos11 = autoPos(400, 530)
    local pos12 = autoPos(0, 630)

    local pos21 = autoPos(630, 400)
    local pos22 = autoPos(400, 430)

    local pos31 = autoPos(900, 460)
    local pos32 = autoPos(1300, 560)

    local pos41 = autoPos(850, 550)
    local pos42 = autoPos(1000, 700)
    self.model.action_yc_list = {
        {
            node = nil,
            image = "xy_yc1.png",
            [1] = {x= pos11.x, y= pos11.y, scale= 1.0, fade= 0},
            [4] = {x= pos12.x, y= pos12.y, scale= 2.0, fade= 0},
        },
        --[[{
            node = nil,
            image = "xy_yc2.png",
            [1] = {x= 660, y= 450, scale= 1.0, fade= 0},
            [4] = {x= 500, y= 490, scale= 2.0, fade= 0},
        },--]]
        {
            node = nil,
            image = "xy_yc3.png",
            [1] = {x= pos21.x, y= pos21.y, scale= 0.8, fade= 0},
            [4] = {x= pos22.x, y= pos22.y, scale= 1.6, fade= 0},
        },
        {
            node = nil,
            image = "xy_yc4.png",
            [1] = {x= pos31.x, y= pos31.y, scale= 1.0, fade= 0},
            [4] = {x= pos32.x, y= pos32.y, scale= 2.0, fade= 0},
        },
        {
            node = nil,
            image = "xy_yc5.png",
            [1] = {x= pos41.x, y= pos41.y, scale= 1.0, fade= 0},
            [4] = {x= pos42.x, y= pos42.y, scale= 2.0, fade= 0},
        },
    }
    self:tweenYunCai()

    -- 初始化界面
    self:initUI()
end

-- 创建顶部进度条
function XunYuScene:createScoreProcess()
    local rawRewardsItems = (ExploreRewardNumsRelation and ExploreRewardNumsRelation.items) or {}
    local rewardsItems = {}
    if type(rawRewardsItems) == "table" then
        for _, v in pairs(rawRewardsItems) do
            if type(v) == "table" and v.ID ~= nil then
                table.insert(rewardsItems, clone(v))
            end
        end
    end
    table.sort(rewardsItems, function(a, b)
        -- 看似ID，实则次数
        return (tonumber(a.ID) or 0) < (tonumber(b.ID) or 0)
    end)

    -- 以次数为索引
    local rewardModelIndexByScore = {}
    for _, v in ipairs(rewardsItems) do
        rewardModelIndexByScore[v.ID] = clone(v)
        rewardModelIndexByScore[v.ID].rewards = AnalysisStrResList(v.rewards)
    end

    local function getBoxImageByStatus(score, status)
        status = status or 0

        local idx = 1
        for i, v in ipairs(rewardsItems) do
            if v.ID == score then
                idx = i
                break
            end
        end

        local img = {
            -- [1]  = "dj_20005.png",
            -- [2]  = "dj_20003.png",
            [1] = "dj_20001.png",
            [2] = "c_105.png",
            [3] = "c_106.png",
        }

        local imgOpen = {
            -- [1]  = "c_101.png",
            -- [2]  = "c_100.png",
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

    local progressSize = Ctrl.getImageSize("xy_11.png")
    -- 绿色底图
    local baseNode = ccui.Widget:create()
    baseNode:setAnchorPoint(cc.p(0.5,0.5))
    baseNode:setContentSize(progressSize)

    local progressNode = require("Common.ProgressBar").new({
        bgImage = "xy_10.png",
        barImage = "xy_11.png",
        currValue = 0,
        maxValue = #rewardsItems + 1,
        barType = ProgressBarType.eHorizontal,
    })
    progressNode:setPosition(cc.p(progressSize.width * 0.5, -45))
    baseNode:addChild(progressNode)

    local cursorSprite = ui.newSprite("xy_yc6.png")
    cursorSprite:setPosition(cc.p(0,10))
    progressNode:addChild(cursorSprite)

    -- 宝箱点击响应
    local boxClickAction = function(btn)
        local score = btn:getTag()

        local rewardCfg = rewardModelIndexByScore[score]
        local layer
        layer = require("Task.TaskRewardPreviewLayer").new{
            rewards = rewardCfg and rewardCfg.rewards or {},
            status  = btn.status,
            score   = score,
            fmt     = TR("寻玉达到%s%d次%s可领取"),
            callback = function ()
                if btn.status == 1 then
                    self:requestNumReward(score, function()
                        ui.showFlashView{ parent = self, text = TR("领取成功") }
                        baseNode:setBoxStatus(score, 2)
                        layer:removeFromParent(true)
                    end)
                elseif btn.status == 2 then
                    return ui.showFlashView{text = TR("已领取") }
                else
                    return ui.showFlashView{text = TR("未达到领取要求")}
                end
            end
        }
        self:addChild(layer)
    end

    local boxWidth = 80
    local barWidth = progressSize.width
    local boxCnt = #rewardsItems       -- 宝箱数量
    local maxNums = boxCnt > 0 and rewardsItems[boxCnt].ID or 0
    local boxBtns, boxStatus = {}, {}  -- 保存宝箱按钮和宝箱状态

    local percentList = {1/4,2/4,3/4,1}

    if boxCnt > 0 then
        for i, v in ipairs(rewardsItems) do
            local xPos = barWidth * (percentList[i] or (i / math.max(boxCnt, 1)))
            -- 创建宝箱
            local boxBtn = ui.newButton{
                normalImage = getBoxImageByStatus(v.ID, 0),
                position    = cc.p(xPos, 15),
                clickAction = boxClickAction,
            }
            boxBtn:setTag(v.ID)
            baseNode:addChild(boxBtn, 1)

            boxBtns[v.ID] = boxBtn  -- 以积分为键值保存宝箱按钮
            boxBtn.status = 0

            -- 积分描述
            local label = ui.newLabel{
                text    = string.format(TR("%d次"), v.ID),
                font    = _FONT_PANGWA,
                color   = ColorList.ccGold,
                x       = xPos,
                y       = -8,
                needOutLine = true,
            }
            baseNode:addChild(label, 1)
            boxBtn.label = label
        end
    end

    -- 设置宝箱状态(0:不可领取  1:可领取   2:已领取)
    function baseNode.setBoxStatus(_, score, status,curNums)
        local btn = boxBtns[score]
        if tolua.isnull(btn) then
            return
        end

        btn.status = status

        -- 加载宝箱状态对应图片(关闭/打开)
        btn:loadTextureNormal(getBoxImageByStatus(score, status))
        btn:loadTexturePressed(getBoxImageByStatus(score, status))

        if curNums then
            local progressVal = 0
            for i,v in ipairs(rewardsItems) do
                local diffVal = rewardsItems[i - 1] and rewardsItems[i - 1].ID or 0
                local stepSpan = (v.ID or 0) - diffVal
                if curNums - diffVal >= 0 and stepSpan > 0 then
                    progressVal = progressVal + (math.min(curNums - diffVal, stepSpan) / stepSpan)
                elseif curNums - diffVal < 0 then
                    break
                end
            end

            local rewardMaxNum = #rewardsItems > 0 and rewardsItems[#rewardsItems].ID or 0
            if rewardMaxNum > 0 and curNums > rewardMaxNum then
                local totalXunNum = self.model.xun_max
                local tempTab = ExploreResetUseRelation and ExploreResetUseRelation.items
                local maxTabIdx = type(tempTab) == "table" and table.maxn(tempTab) or 0
                if type(tempTab) == "table" and maxTabIdx > 0 then
                    for i = 1,self.model.buy_max do
                        local entry = tempTab[i] or tempTab[maxTabIdx]
                        if entry and entry.buyNum then
                            totalXunNum = totalXunNum + entry.buyNum
                        end
                    end
                end
                progressVal = progressVal + (curNums - rewardMaxNum) / 80--(totalXunNum - rewardMaxNum)
            end
            progressNode:setCurrValue(progressVal)

            local cursorPosX = barWidth * progressVal / 4
            cursorSprite:setPosition(cc.p(cursorPosX,15))
        end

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

    return baseNode
end

-- 点击宝箱
function XunYuScene:onBtnBoxesClicked()
    local score = btn:getTag()
    local rewards = AnalysisStrResList(info.resourceList)
end

function XunYuScene:initCachedTime()
    local time = 0
    if self.model.xun_num < self.model.xun_max and XunYuRecoverTime > 0 then
        local restoreTime = XunYuRecoverTime - NetworkResData:getCurrentTime()
        while restoreTime < 0 do
            restoreTime = restoreTime + self.model.restore_interval
        end
        time = restoreTime
    end
    self.model.restore_time = time
end

function XunYuScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self:requestSync()

        self:executeGuide()
    end
end

function XunYuScene:onExitTransitionStart()
    self.model.xun_pending = 0
    self:setTimeEvent(false)
end

function XunYuScene:onClose()
    self.model.xun_pending = 0
    if not self.model.request_running then
        if self.mParams.onCloseCallback then
            return self.mParams.onCloseCallback()
        else
            self:removeSelf()
        end
    end
end


function XunYuScene:initUI()
    local parent = self:getInnerContainer()
    local nodeSize = parent:getContentSize()

    local safeMin, safeMax = self._safeMin, self._safeMax
    local safeWidth = safeMax.x - safeMin.x
    local safeHeight = safeMax.y - safeMin.y

    local absSX, absSY = Adapter.getNodeAbsScale(parent)
    absSX = math.max(0.01, tonumber(absSX) or 1)
    absSY = math.max(0.01, tonumber(absSY) or 1)
    local cover = math.max(display.width / 568, display.height / 440)
    local backSprite1 = ui.newSprite("xy_bg.jpg")
    backSprite1:setScaleX(cover / absSX)
    backSprite1:setScaleY(cover / absSY)
    backSprite1:setPosition(parent:convertToNodeSpace(cc.p(display.width * 0.5, display.height * 0.5)))
    parent:addChild(backSprite1, -2)

    local close = self.mCloseButton
    if close and not tolua.isnull(close) then
        local closeSize = close:getContentSize()
        close:setPosition(
            safeMax.x - closeSize.width * close:getScaleX() * 0.5 - 8,
            safeMax.y - closeSize.height * close:getScaleY() * 0.5 - 8
        )
    end

    backSprite1:runAction(cc.RepeatForever:create(cc.Sequence:create({
        cc.CallFunc:create(function()
            self:effectShuiBo()
            self:effectWu()
        end),
        cc.DelayTime:create(0.45)
    })))


    local wrapper = Ctrl.newNode()
    wrapper:setContentSize(nodeSize)
    parent:addChild(wrapper, 1)
    parent = wrapper
    self._wrapper = wrapper

    -- 太阳
    ui.newEffect({
        parent     = backSprite1,
        effectName = "effect_ui_xunyu",
        scale      = 0.7 / 2,
        loop       = true,
        animation  = "taiyang",
        position   = cc.p(376, 260),
    })

    for i, v in ipairs(self.model.action_hd_list) do
        v.node = ui.newSprite(v.image)
        parent:addChild(v.node)
        self:runPresetAction(v["node"], v[1], v[2])
    end

    for i, v in ipairs(self.model.action_yc_list) do
        v.node = ui.newSprite(v.image)
        parent:addChild(v.node)
        self:runPresetAction(v["node"], v[1], v[2])
    end

    local qiu = ui.newEffect({
        parent = backSprite1,
        effectName = "effect_ui_xunyu",
        --scale = 0.70,
        loop = true,
        animation= "qiu",
        position = cc.p(90, 180),
    })
    qiu:setScale(0.7 / 2)
    self._qiu = qiu

    --------------- 顶部横条 ------------
    local bannerSprite = ui.newSprite("xy_2.png")
    bannerSprite:setContentSize(cc.size(safeWidth, 50))
    bannerSprite:align(display.LEFT_TOP, safeMin.x, safeMax.y)
    parent:addChild(bannerSprite)

    local offsetY = 25
    local fontColor = cc.c3b(200, 245, 245)

    local restoreText = ui.newLabel({
        text       = TR("次数恢复："),
        needShadow = true,
        size       = 22,
        color      = fontColor,
    })
    restoreText:align(display.LEFT_CENTER, 150, offsetY)
    bannerSprite:addChild(restoreText)

    -- 恢复时间
    local restoreValue = ui.newLabel({
        text       = formatTime(self.model.restore_time, {hour= false}),
        needShadow = true,
        size       = 22,
        color      = fontColor,
    })
    restoreValue:align(display.LEFT_CENTER, 260, offsetY)
    bannerSprite:addChild(restoreValue)

    local xunyuText = ui.newLabel({
        text       = TR("累计次数："),
        needShadow = true,
        size       = 22,
        color      = fontColor,
    })
    xunyuText:align(display.LEFT_CENTER, 400, offsetY)
    bannerSprite:addChild(xunyuText)

    -- 当日寻玉次数
    local xunyuValue = ui.newLabel({
        text       = "",
        needShadow = true,
        size       = 22,
        color      = fontColor,
    })
    xunyuValue:align(display.LEFT_CENTER, 505, offsetY)
    bannerSprite:addChild(xunyuValue)

    -- "一键寻玉"
    local autoText = Ctrl.newLiteral({
        text       = TR("一键寻玉"),
        needShadow = true,
        size       = 22,
        color      = fontColor,
    })
    autoText:align(display.LEFT_CENTER, 720, offsetY)
    bannerSprite:addChild(autoText, 1)

    -- check box
    local autoBtn = Ctrl.newToggleButton({
        selected   = false,
        tapHandler = function(sender, event)
            if self.model.player.Vip < self.model.auto_viplv then
                sender:setSelectedState(false)
                CacheData:set("XunYuScene.auto_state", nil)
                ui.showFlashView(TR("会员等级不足"))
            elseif event == "selected" then
                self.model.auto_state = true
                CacheData:set("XunYuScene.auto_state", true, 0)
            else
                self.model.auto_state = false
                CacheData:set("XunYuScene.auto_state", nil)
            end
        end,
    })
    autoBtn:setScale(0.8)
    autoBtn:setPosition(680, offsetY+4)
    bannerSprite:addChild(autoBtn)

    if CacheData:get("XunYuScene.auto_state") then
        autoBtn:setSelectedState(true)
        self.model.auto_state = true
    end
    ---------------------------------------------------


    self.mProssTime = require("Common.ProgressBar").new({
        barImage = "xy_4.png",
        bgImage = "xy_5.png",
        contentSize = cc.size(safeWidth, 32),
        currValue = 1,
        maxValue = 10000,
        barType = ProgressBarType.eHorizontal,
        color = ColorList.ccWhite,
        needLabel = true
    })
    self.mProssTime:setAnchorPoint(display.ANCHOR_POINTS[display.LEFT_BOTTOM])
    self.mProssTime:setPosition(safeMin)
    parent:addChild(self.mProssTime, 1)

    self.handler.player_exp = function(noAction)
        require("Config.PlayerLvRelation")
        local function expTotal(lv)
            local item = lv > 0 and PlayerLvRelation.items[lv] or nil
            if item and item.EXPTotal ~= nil then
                return item.EXPTotal
            end
            if lv >= 120 then
                local k = lv - 120
                return 750104864 + 26489904 * k + 235728 * k * (k + 1)
            end
            return nil
        end
        local level = tonumber(self.model.player.Lv) or 1
        local currLvExpTotal = expTotal(level)
        local nextLvExpTotal = expTotal(level + 1)
        if currLvExpTotal == nil or nextLvExpTotal == nil then
            currLvExpTotal, nextLvExpTotal = 0, 100
        end
        local currMax = math.max(1, nextLvExpTotal - currLvExpTotal)
        local currValue = math.max(0, math.min(currMax, (tonumber(self.model.player.EXP) or 0) - currLvExpTotal))

        self.mProssTime:setMaxValue(currMax)
        self.mProssTime:setCurrValue(currValue, noAction)
    end
    self.handler.player_exp(true)

    -- 创建宝箱
    local progressBar = self:createScoreProcess()
    progressBar:setAnchorPoint(cc.p(0.5, 0.5))
    progressBar:setPosition((safeMin.x + safeMax.x) * 0.5, safeMax.y - 95)
    parent:addChild(progressBar, 2)
    self.mProgressBar = progressBar

    -- 战役按钮
    local battleBtn = ui.newButton({
        normalImage= "c_147.png",
        clickAction= function()
            if not self.model.request_running then
                game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCTransitionShrinkGrow", 0.3)
            end
        end,
    })
    battleBtn:setPosition(self:convertPosition(1050, 460))
    parent:addChild(battleBtn, 1)

    local function clickHandler(sender, event)
        -- 新手引导 --
        local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 1633 then -- 箭头指向“寻玉”按钮
                self:nextStep(eventId)
            end
        end
        -------------

        if self.model.xun_num > 0 then
            if self.model.xun_run then
            self:requestXunyu()
            elseif checkBagSpace() then
                self:requestXunyu()
            end
        else
            self:showBuyBox()
        end
    end
    self.handler.xun_yu = clickHandler

    -- 创建透明按钮(支持大范围点击进行寻玉)
    local tapBottom = safeMin.y + 32
    local tapTop = safeMax.y - 50
    local xunyuBtn1 = ui.newButton({
        normalImage = "null.png",
        size        = cc.size(safeWidth, math.max(1, safeHeight - 82)),
        clickAction = clickHandler,
        position    = cc.p((safeMin.x + safeMax.x) * 0.5, (tapBottom + tapTop) * 0.5),
    })
    parent:addChild(xunyuBtn1)

    -- 寻玉按钮
    local xunyuBtn2 = ui.newButton({
        normalImage= "xy_1.png",
        clickAction= clickHandler,
    })
    xunyuBtn2:setPosition(self:convertPosition(940, 120))
    parent:addChild(xunyuBtn2, 1)
    self.mXunYunBtn = xunyuBtn2

    local btnSize = xunyuBtn2:getContentSize()

    -- 黑底
    local bgFrame = ui.newSprite("sy_100.png")
    bgFrame:setPosition(btnSize.width / 2, 20)
    xunyuBtn2:addChild(bgFrame)

    -- 寻玉按钮上显示剩余次数
    local remainLabel = ui.newLabel{
        color = ColorList.ccGold,
        x     = btnSize.width / 2,
        y     = 20,
        size  = 26,
    }
    remainLabel:setAnchorPoint(cc.p(0.5, 0.5))
    xunyuBtn2:addChild(remainLabel)

    self.handler.xun_num = function()
        -- 设置顶部累计次数
        xunyuValue:setString(tostring(self.model.xun_day_num))

        -- 设置剩余次数
        remainLabel:setString(string.format("%s/%s", self.model.xun_num, self.model.xun_max))
    end

    self.handler.restore_time = function()
        restoreValue:setString(formatTime(self.model.restore_time, {hour= false}))
    end
end


function XunYuScene:onTimer(delta)
    if self.model.xun_num < self.model.xun_max then
        local time = self.model.restore_time - delta
        if time < 0 then
            time = self.model.restore_interval
            self.model.xun_num = self.model.xun_num + 1
            self.handler.xun_num()
        end
        self.model.restore_time = time
        self.handler.restore_time()
    end
end


-- 复用已创建的效果
function XunYuScene:newEffect(params)
    local key = params.effectName .. params.animation
    local queue = self.model.effect_queue[key]

    local config = clone(params)

    config.action = params.animation
    if queue and #queue > 0 then
        config.skeleton = queue[1] -- 复用之前的骨骼动画
        table.remove(queue, 1)
    elseif not queue then
        self.model.effect_queue[key] = {}
    end

    config.endRelease = false
    config.endListener = nil
    config.completeListener = function(state)
        config.skeleton:setVisible(false)
        config.skeleton:removeAllChildren()

        -- 动作完成后添加可复用队列
        table.insert(self.model.effect_queue[key], config.skeleton)
    end

    if config.skeleton then
        config.skeleton:stopAllActions()
        config.skeleton:setPosition(config.position)
                config.skeleton:setVisible(true)
            config.startListener = nil
        SkeletonAnimation.action(config)
    else
        config.skeleton = ui.newEffect(config)
    end

    return config.skeleton
end


function XunYuScene:showRView(rewardConfig, baselist, dropConfig, droplist)
    local parent = self._wrapper
    self._rview_lane = ((self._rview_lane or 0) % 3) + 1
    local lane = self._rview_lane - 1
    local x, y = 470 + lane * 30, 260 + lane * 45

    local namelist = {
        [ResourcetypeSub.eGold]    = TR("金币"),
        [ResourcetypeSub.eEXP]     = TR("经验"),
        [ResourcetypeSub.eHeroExp] = TR("魂晶"),
    }

    local config = {
        parent     = parent,
        effectName = "effect_ui_xunyu",
        animation  = "guangtiao",
        position   = self:convertPosition(x, y),
    }
    for i, v in ipairs(baselist) do
        local rotation = i % 2 > 0 and 0 or 180

        local itemName = namelist[v.ResourceTypeSub] or Ctrl.getItemName({type= v.ResourceTypeSub})
        local text = ui.newLabel({
            text       = string.format(TR("获得 {FFFF66}%s +%s"), itemName, v.Num),
            size       = 24,
            color      = ColorList.ccWhite,
            needShadow = true,
        })
        text:setAnchorPoint(cc.p(0, 0.5))
        text:setRotation(rotation)
        text:setPosition(0, 0)

        local guangtiao = self:newEffect(config)
        guangtiao:setRotation(rotation)
        guangtiao:addChild(text)

        config.position.y = config.position.y + 40
    end


    local imagelist = {[2]= "xy_6.png", [4]= "xy_7.png", [8]= "xy_8.png"}
    local image = imagelist[rewardConfig.bonusMultiple]
    if image then
        local node = Ctrl.newNode()
        node:setCascadeOpacityEnabled(true)
        node:setPosition(self:convertPosition(868, 300 + #baselist * 20))
        parent:addChild(node)

        local spin = ui.newSprite("rw_6.png")
        spin:setScale(0.5)
        spin:runAction(cc.RepeatForever:create(cc.RotateBy:create(1.0, 360)))
        node:addChild(spin)

        local bonus = ui.newSprite(image)
        node:addChild(bonus)

        node:setOpacity(0)
        node:setScale(4.0)
        node:runAction(cc.Sequence:create({
            cc.EaseExponentialIn:create(cc.Spawn:create({
                cc.FadeTo:create(0.4, 255),
                cc.ScaleTo:create(0.4, 1.0),
            })),
            cc.DelayTime:create(0.4),
            cc.FadeOut:create(0.2),
            cc.CallFunc:create(function()
                node:removeFromParent()
            end)
        }))
    end


    local function finishHandler()
        self.model.action_running = false
        if dropConfig and #droplist > 0 then
            self:showDropBox(dropConfig, droplist)
        end
    end
    parent:runAction(cc.Sequence:create({
        cc.DelayTime:create(0.9),
        cc.CallFunc:create(finishHandler),
    }))
end

function XunYuScene:showBuyBox()
    local frame = Ctrl.newFrame({
        name= "MessageBoxLayer",
        background= "c_43.png",
        title = TR("购买次数"),
    })

    local parent = frame:getInnerContainer()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)

    local xun_num = self.model.xun_num
    local buy_max = self.model.buy_max
    local buy_num = self.model.buy_num
    local buyable = buy_max > buy_num
    local buy_config = nil


    if buyable then
        local index = buy_num+1
        while not ExploreResetUseRelation.items[index] and index > 0 do
            index = index - 1
        end
        local config = ExploreResetUseRelation.items[index]
        local message
        if config then
            buy_config = config
            message = string.format(TR("是否花费 {db_1111.png}{FF0000}%d{000000} 钻石购买 {FF0000}%d{000000} 次寻玉次数？"),
            config.useDiamond, config.buyNum)
        else
            message = TR("今日购买次数已用完！")
        end

        local desc1Text = ui.newLabel({
            text= string.format(TR("当前可购买次数：{FF0000}%d{000000}，拥有钻石：{db_1111.png}{FF0000}%d"),
            buy_max-buy_num,
            self.model.player.Diamond),
            size= 22,
            color= ColorList.ccBlack,
        })
        desc1Text:setPosition(nodeSize.width/2, nodeSize.height-100)
        container:addChild(desc1Text)

        local desc2Text = ui.newLabel({
            text= message,
            size= 22,
            color= ColorList.ccBlack,
        })
        desc2Text:align(display.CENTER, nodeSize.width/2, nodeSize.height-140)
        container:addChild(desc2Text)
    else
        local desc1Text = ui.newLabel({
            text= string.format(TR("当前可购买次数：{FF0000}%d"), math.max(buy_max-buy_num, 0)),
            font= _FONT_DEFAULT,
            size= 22,
            color= ColorList.ccBlack,
        })
        desc1Text:setPosition(nodeSize.width/2, nodeSize.height-100)
        container:addChild(desc1Text)

        local desc2Text = ui.newLabel({
            text= TR("是否充值提升{FF0000}VIP{000000}等级，增加可购买次数？"),
            font= _FONT_DEFAULT,
            size= 22,
            color= ColorList.ccBlack,
        })
        desc2Text:align(display.CENTER, nodeSize.width/2, nodeSize.height-140)
        container:addChild(desc2Text)
    end


    local confirmBtn = ui.newButton({
        normalImage= "c_7.png",
        text= buyable and TR("购买") or TR("充值"),
        clickAction= function()
            if buyable then
                if self.model.player.Diamond < buy_config.useDiamond then
                    ui.showFlashView(TR("钻石不足"))
                else
                    self:requestBuy()
                end
            else
                game.replaceScene(require("Store.RechargeScene").new(function()
                    game.replaceScene(require("Practice.XunYuScene").new())
                end), "CCtransitionCrossFade", 0.3)
            end
        end,
    })
    confirmBtn:setPosition(nodeSize.width/2 - 100, 60)
    container:addChild(confirmBtn)


    local cancelBtn = ui.newButton({
        normalImage = "c_77.png",
        text = TR("去冒险"),
        clickAction = function()
            game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal))
        end
    })
    cancelBtn:setPosition(nodeSize.width/2 + 100, 60)
    container:addChild(cancelBtn)


    frame:addSelf()
    self._buyview = frame
end


function XunYuScene:showDropBox(dropConfig, droplist)

    local model = droplist[1]
    if model.GoodsModelId then
        model.modelId = model.GoodsModelId
    elseif model.HeroModelId then
        model.ResourceTypeSub = ResourcetypeSub.eHero
        model.modelId = model.HeroModelId
    elseif model.EquipModelId then
        require("Config.EquipModel")
        model.ResourceTypeSub = EquipModel.items[model.EquipModelId].typeID
        model.modelId = model.EquipModelId
    elseif model.TreasureModelId then
        model.modelId = model.TreasureModelId
    elseif model.TreasureDebrisModelId then
        model.modelId = model.TreasureDebrisModelId
    end

    local itemNode = createCardNode({
        resourceTypeSub = model.ResourceTypeSub,
        modelId         = model.modelId,
        num             = model.Num,
        cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
        isTouch         = true,
    })
    itemNode:setOpacity(0)
    itemNode:setPosition(display.cx, display.cy)
    itemNode:setScale(Adapter.MinScale)
    self:addChild(itemNode, 30)

    itemNode:runAction(cc.Sequence:create(
        cc.FadeIn:create(0.2),
        cc.DelayTime:create(0.6),
        cc.Spawn:create(
            cc.FadeOut:create(0.3),
            cc.MoveBy:create(0.3, cc.p(0, 100 * Adapter.MinScale))
        ),
        cc.CallFunc:create(function()
            itemNode:removeFromParent()
        end)
    ))
end


function XunYuScene:requestSync()
    self.model.request_block = true
    self:newRequest({
        module= "Explore",
        method= "GetInfo",
        callback= self.handleSync,
        context= self,
    })
end


function XunYuScene:handleSync(ok, content)
    if not ok then return end
    self.model.request_block = false

    local now = NetworkResData:getCurrentTime()
    XunYuRecoverTime = content["RecoverTime"]
    self.model.restore_time = XunYuRecoverTime - now
    self.model.buy_num = content["ResetNum"]
    self.model.buy_max = content["MaxResetNum"]
    self.model.xun_num = content["RemainNum"]
    self.model.xun_max = content["MaxNum"]
    self.model.xun_day_num = content["DailyNum"]

    -- 已领取的次数奖励
    if content["DrawnNums"] then
        local dailyDraw = string.split(content["DrawnNums"], ",")
        self.model.draw_rewards = {}
        for _, v in ipairs(dailyDraw) do
            self.model.draw_rewards[v] = true
        end
    end

    local activedReward   -- 可领取的次数奖励
    if content["DailyNum"] and self.model.draw_rewards then
        local dailyNum = content["DailyNum"]
        for _, v in pairs(ExploreRewardNumsRelation.items) do
            if dailyNum >= v.ID then
                if not self.model.draw_rewards[tostring(v.ID)] then
                    self.mProgressBar:setBoxStatus(v.ID,1,dailyNum)
                else
                    self.mProgressBar:setBoxStatus(v.ID,2,dailyNum)
                end
            else
                self.mProgressBar:setBoxStatus(v.ID,0,dailyNum)
            end
        end
    end

    self.handler.xun_num()
    self:setTimeEvent(true)
end


-- 购买寻玉次数
function XunYuScene:requestBuy()
    self.model.request_block = true
    self:newRequest({
        module= "Explore",
        method= "BuyExploreNum",
        callback= self.handleBuy,
        context= self,
    })
end


function XunYuScene:handleBuy(ok, content)
    self.model.request_block = false

    if not ok then return end

    local now = NetworkResData:getCurrentTime()
    self.model.restore_time = content["RecoverTime"] - now
    self.model.buy_num = content["ResetNum"]
    self.model.buy_max = content["MaxResetNum"]
    self.model.xun_num = content["RemainNum"]
    self.model.xun_max = content["MaxNum"]

    self.handler.xun_num()

    self._buyview:removeSelf()
end


-- 请求一次寻玉
function XunYuScene:requestXunyu()
    --LoadingWait:begin(self)
    if not self.model.xun_run then
        self.model.xun_run = true

        playEffect("sound_bailingwudao.mp3")
        self:newRequest({
            module   = "Explore",
            method   = self.model.auto_state and "OneKeyExplore" or "Explore",
            callback = self.handleXunyu,
            context  = self,
        })

        local function finishHandler()
            if self.model.request_running then
                self:runXunyuAction(finishHandler)
            end
        end
        self:runXunyuAction(finishHandler)
    elseif not self.model.auto_state then
    self.model.xun_pending = math.min((self.model.xun_pending or 0) + 1, 20)
    end
end


function XunYuScene:handleXunyu(ok, content)
--    LoadingWait:ends()
    self.model.xun_run = false
    if not ok then
        self.model.xun_pending = 0
        self.model.action_running = false
        return
    end

    local now = NetworkResData:getCurrentTime()
    self.model.restore_time = content["RecoverTime"] - now
    self.model.buy_num = content["ResetNum"]
    self.model.buy_max = content["MaxResetNum"]
    self.model.xun_num = content["RemainNum"]
    self.model.xun_max = content["MaxNum"]
    self.model.daily_num = content["DailyNum"]
    self.model.xun_day_num = content["DailyNum"]

    self.handler.xun_num()
    self.handler.player_exp()


    local dropId = content["DropTextId"] or -1
    local rewardId = content["RewardModelId"] or -1
    local resourceList = content["BaseGetGameResourceList"]

    local baselist = {}
    local droplist = {}

    local index = self.model.player.Lv
    while not ExploreBaseAwardsRelation.items[index] and index > 0 do
        index = index - 1
    end

    local baseConfig = ExploreBaseAwardsRelation.items[index]
    local dropConfig = ExploreDropTextRelation.items[dropId]
    local rewardConfig = ExploreRewardModel.items[rewardId] or {
        bonusMultiple = 1,
    }

    if not self.model.auto_state then
        for _, v in ipairs(resourceList) do
            for k, w in pairs(v) do
                local list
                if k == "PlayerAttr" then
                    for _, z in ipairs(w) do
                        key = nil
                        if z.ResourceTypeSub == ResourcetypeSub.eGold then
                            key = "dropGold"
                        elseif z.ResourceTypeSub == ResourcetypeSub.eEXP then
                            key = "dropExp"
                        elseif z.ResourceTypeSub == ResourcetypeSub.eHeroExp then
                            key = "dropHeroExp"
                        end
                        if key then
                            local num = baseConfig[key] * rewardConfig.bonusMultiple
                            if z.Num > num then
                                local item = copyTable(z)
                                z.Num = num
                                item.Num = item.Num - num
                                table.insert(droplist, item)
                            end
                            if z.Num > 0 then
                                table.insert(baselist, z)
                            end
                        else
                            table.insert(droplist, z)
                        end
                    end
                else
                    for _, z in ipairs(w) do
                        table.insert(droplist, z)
                    end
                end
            end
        end

        self:showRView(rewardConfig, baselist, dropConfig, droplist)
    else
        ShowRewardGoods(resourceList)
    end

    -- 已领取的次数奖励
    if content["DrawnNums"] then
        local dailyDraw = string.split(content["DrawnNums"], ",")
        self.model.draw_rewards = {}
        for _, v in ipairs(dailyDraw) do
            self.model.draw_rewards[v] = true
        end
    end

    local activedReward   -- 可领取的次数奖励
    if content["DailyNum"] and self.model.draw_rewards then
        local dailyNum = content["DailyNum"]
        for _, v in pairs(ExploreRewardNumsRelation.items) do
            if dailyNum >= v.ID then
                if not self.model.draw_rewards[tostring(v.ID)] then
                    self.mProgressBar:setBoxStatus(v.ID,1,dailyNum)
                else
                    self.mProgressBar:setBoxStatus(v.ID,2,dailyNum)
                end
            else
                self.mProgressBar:setBoxStatus(v.ID,0,dailyNum)
            end
        end
    end

    -- 检查升级情况
    local showedUpgrade = NetworkResData:showUpdateLayer(function()
        -- 检查是否有新功能开始，如果有显示跳转页面
        if GuideMng:checkModuleJump() then
        end
    end)
if showedUpgrade or self.model.auto_state or (self.model.xun_num or 0) <= 0 then
self.model.xun_pending = 0
elseif (self.model.xun_pending or 0) > 0 then
self.model.xun_pending = self.model.xun_pending - 1
self:requestXunyu()
end
end


function XunYuScene:runXunyuAction(callback)
    local function runPresetAction(from, to)
        local hd_list = self.model.action_hd_list
        local yc_list = self.model.action_yc_list
        for i=1, math.max(#hd_list, #yc_list) do
            local x, y = hd_list[i], yc_list[i]
            if x then self:runPresetAction(x["node"], x[from], x[to]) end
            if y then self:runPresetAction(y["node"], y[from], y[to]) end
        end
    end

    SkeletonAnimation.update({skeleton= self._qiu, speed= 4.0})

    local parent = self:getInnerContainer()
    local nodeSize = parent:getContentSize()
    local quad = cc.ParticleSystemQuad:create("effect_ui_zhangjie_lizi.plist")
    quad:setPosition(nodeSize.width/3*2, nodeSize.height/4)
    quad:setPosVar(cc.p(5 * Adapter.MinScale, nodeSize.height/4))
    quad:setRotation(-20)
    quad:setGravity(cc.p(-3000, 0))
    quad:setStartSize(100)
    quad:setEndSize(130)
    parent:addChild(quad)

    if self._quad then self._quad:removeFromParent() end
    self._quad = quad

    self.model.action_running = true
    self:runAction(cc.Sequence:create({
        cc.CallFunc:create(function()
            runPresetAction(3, 4)
        end),
        cc.DelayTime:create(0.51),
        cc.CallFunc:create(function()
            self:tweenHaiDao()
            runPresetAction(1, 2)
        end),
        cc.DelayTime:create(0.51),
        cc.CallFunc:create(function()
            if self._quad then
                self._quad:removeFromParent()
                self._quad = false
            end
            SkeletonAnimation.update({skeleton= self._qiu, speed= 1.0})
            if self.model.request_running then
                self:runXunyuAction(callback)
            else
                return callback and callback()
            end
        end),
    }))
end


function XunYuScene:runPresetAction(obj, src, dst, callback)
    local duration = 0.5

    obj:setPosition(src.x, src.y)
    obj:setScale(src.scale)
    obj:setOpacity(src.fade)

    obj:stopAllActions()
    obj:runAction(cc.Sequence:create({
        cc.Spawn:create({
            cc.MoveTo:create(duration, cc.p(dst.x, dst.y)),
            cc.ScaleTo:create(duration, dst.scale),
            cc.FadeTo:create(duration, dst.fade),
        }),
        cc.CallFunc:create(function()
            return callback and callback()
        end)
    }))
end


function XunYuScene:tween(v, ratio)
    local src, dst = v[1], v[4]
    local xx, yy = src.x-dst.x, src.y-dst.y

    local R = math.sqrt(xx * xx + yy * yy)
    local r = R * ratio

    local x = src.x - r * (xx / R)
    local y = src.y - r * (yy / R)

    local scale = (r / R) * (dst.scale - src.scale) + src.scale
    local fade = (r / R) * (dst.fade - dst.fade) + src.fade

    local interpolate = {x= x, y= y, scale= scale, fade= fade}

    v[2] = interpolate
    v[3] = interpolate
end


function XunYuScene:tweenHaiDao()
    for _, v in ipairs(self.model.action_hd_list) do
        self:tween(v, math.random(200, 550) / 1000)
    end
end


function XunYuScene:tweenYunCai()
    for _, v in ipairs(self.model.action_yc_list) do
        self:tween(v, 0.5)
        v[2].fade = 255
    end

    local tmp, yc = nil, nil

    yc = self.model.action_yc_list[2]
    yc[1], yc[3] = yc[3], yc[1]
    yc[2], yc[4] = yc[4], yc[2]

    yc = self.model.action_yc_list[4]
    yc[1], yc[3] = yc[3], yc[1]
    yc[2], yc[4] = yc[4], yc[2]

    --[[tmp = yc3[1]
    yc3[1] = yc3[3]
    yc3[3] = tmp

    tmp = yc3[2]
    yc3[2] = yc3[4]
    yc3[4] = tmp--]]
end


-- 水波效果
function XunYuScene:effectShuiBo()
    local parent = self:getInnerContainer()
    local names = {"shuibo1", "shuibo2", "shuibo3"}
    local config = {
        parent = parent,
        effectName = "effect_ui_xunyu",
        scale = 0.7,
        rotation= 45,
        endRelease = true,
    }

    for i=1, 2 do
        config.animation = names[math.random(1, 3)]
        config.position = cc.p(math.random(150, 1080), math.random(120, 340))
        self:newEffect(config)
    end
end


-- 雾气效果
function XunYuScene:effectWu()
    local parent = self:getInnerContainer()
    self:newEffect({
        parent     = parent,
        effectName = "effect_ui_xunyu",
        animation  = "wu",
        endRelease = true,
        position   = cc.p(math.random(150, 1080), math.random(120, 340)),
    })
end


-- 请求领取次数奖励
function XunYuScene:requestNumReward(num, callback)
    self.model.request_block = true
    self:newRequest({
        module   = "Explore",
        method   = "DrawDailyReward",
        data     = {num},
        callback = function(ok, content)
            self.model.request_block = false
            if not ok then
                return
            end

            local _ = callback and callback()
        end,
    })
end

-- 网络请求
function XunYuScene:newRequest(config)
    self.model.request_running = true
    if self.model.request_block then
        LoadingWait:begin(self)
    end

    HttpRequest(config.module, config.method, config.data, function(retVal)
        self.model.request_running = false
        if self.model.request_block then
            LoadingWait:ends()
        end

        local args = {}
        if config.context then table.insert(args, config.context) end

        if retVal then
            if retVal.Status == 0 then
                table.insert(args, true)
                table.insert(args, retVal.Value)
            else
                table.insert(args, false)
                table.insert(args, retVal.Status)
            end

            config.callback(unpack(args))
        else
            print("[error] no response")
        end
    end)
end


-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function XunYuScene:executeGuide()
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
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        print("GuideMng:getGuideEventID(otherGuideId)", eventId)
        if eventId == 1633 then -- 箭头指向“寻玉”按钮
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
function XunYuScene:getGuideCrystalRect(eventId)
    if eventId == 1633 then -- 箭头指向大厅的“寻玉”按钮
        return getControlWorldSpaceRect(self.mXunYunBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function XunYuScene:getClickRect(eventId)
    if eventId == 1633 then -- 箭头指向大厅的“寻玉”按钮
        return getControlWorldSpaceRect(self.mXunYunBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function XunYuScene:nextStep(eventId, guideId)
    if eventId == 1633 then -- 箭头指向大厅的“寻玉”按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return XunYuScene
