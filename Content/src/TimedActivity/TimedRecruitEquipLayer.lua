--[[
-- 文件名：TimedRecruitEquipLayer.lua
-- 描述：限时神兵
-- 创建人：杨科
-- 创建时间：2015.06.1
--]]

pcall(require, "Config.XssbModel")
if not XssbModel or not XssbModel.items or not XssbModel.items[1] then
    XssbModel = {
        items = {
            [1] = {
                recruitPrice = 280,
                recruitPriceTen = 2680,
            }
        }
    }
end
local Ctrl = require("Common.Ctrl")
local tickCache = require("Common.TimeTickCache")
local CacheData = require("Common.PlayerCacheData")

local TimedRecruitEquipLayer = class("TimedRecruitEquipLayer", function(params)
return Ctrl.newNode()
end)

function TimedRecruitEquipLayer:ctor(params)
    self.mParams = params

    if params.endDate then
        tickCache:setTick("TimedRecruitEquipLayer.EndDate", params.endDate - NetworkResData:getCurrentTime())
    end

    self:setContentSize(params.size)

    self:createUI(params)

    local cache, _, timing = CacheData:get("TimedXssbInfo.GetInfo")
    if not cache or timing > 180 then
        self:requestInfo()
    else
    self:refreshAllInfo(cache)
    self:onTimer()
end
end

function TimedRecruitEquipLayer:onEnterTransitionFinish()

end

function TimedRecruitEquipLayer:createUI(params)
    local backSprite = ui.newSprite(params.background)
    backSprite:setPosition(params.size.width / 2, params.size.height / 2)
    self:addChild(backSprite)

    self.mEffectFire = ui.newEffect{
    parent      = self,
    effectName  = "effect_ui_xianshihuodong",
    position    = cc.p(params.size.width / 2 - 10, params.size.height / 2 - 60),
    animation   = "huo",
    loop        = true,
    endRelease  = false,
    }

    local line1_height = params.size.height - 85
    local line2_height = params.size.height - 128

    -- 活动倒计时
    self.mEndTimeLabel = ui.newLabel{
    text = TR("{FFFFFF}活动倒计时"),
    x = params.size.width * 0.05,
    y = line2_height,
    }
    self.mEndTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    self:addChild(self.mEndTimeLabel)
    self:onTimer()

    self.mCountForPurpleSprite = cc.Sprite:create("xshd_29.png")
    self.mCountForPurpleSprite:setPosition(params.size.width / 2 - 25, 170)
    self:addChild(self.mCountForPurpleSprite)
    -- 再召唤X次获得紫装
    self.mTimesCountForPurple = ui.newLabel{
    text        = "8",
    font        = _FONT_PANGWA,
    color       = ColorList.ccGold,
    needOutLine = true,
    size        = 29,
    x           = params.size.width / 2 - 45 - 25,
    y           = 165,
    }
    self.mTimesCountForPurple:setAnchorPoint(cc.p(0.5, 0.5))
    self:addChild(self.mTimesCountForPurple)

    -- 底图
    local sprite = cc.Sprite:create("c_129.png")
    sprite:setScaleX(0.58)
    sprite:setScaleY(0.9)
    sprite:setPosition(params.size.width / 2 - 25, 120)
    self:addChild(sprite)
    -- XXX之后可以免费召唤
    self.mTimeForFree = ui.newLabel{
    text        = TR("99:99:99后免费召唤一次"),
    font        = _FONT_PANGWA,
    color       = ColorList.ccGold,
    needOutLine = true,
    x           = params.size.width / 2 - 25,
    y           = 120,
    }
    self.mTimeForFree:setAnchorPoint(cc.p(0.5, 0.5))
    self:addChild(self.mTimeForFree)

    -- 召唤一次消耗
    local onceCostDiamond = Ctrl.newCountNode({
    type    = ResourcetypeSub.eDiamond,
    value   = XssbModel.items[1].recruitPrice,
    outline = true,
    })
    onceCostDiamond:setPosition(params.size.width / 2 - 25 - 80, 20)
    self:addChild(onceCostDiamond)
    self.mOnceCostNode = onceCostDiamond

    -- 召唤按钮
    local btnRecruitOnce = ui.newButton{
    normalImage = "c_8.png",
    text        = TR("召唤"),
    position    = cc.p(params.size.width / 2 - 25 - 80, 60),
    clickAction = function()
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipRecruit)
    if not isOpen then
        return ui.showFlashView({parent = self.mParams.parent, text = retInfo.openMessage})
    end

    local tickFreeDate = tickCache:getTick("TimedRecruitEquipLayer.FreeDate")
    print("tickFreeDate:", tickFreeDate)
    if tickFreeDate == 0 then
        -- 免费召唤
        self:requestRecruite(1, 1)
    else
    if Ctrl.isItemEnough({type = ResourcetypeSub.eDiamond, id = 0, value = XssbModel.items[1].recruitPrice}) then
        -- 花钻石
        self:requestRecruite(3, 1)
    end
end
end,
}
self:addChild(btnRecruitOnce)

-- 召唤按钮小红点
self.mRecruitBubble = Ctrl.newBubble()
self.mRecruitBubble:setValue(-1)
self.mRecruitBubble:setPosition(params.size.width / 2 - 25 - 40, 80)
self:addChild(self.mRecruitBubble)

-- 召唤十次消耗
local tenCostDiamond = Ctrl.newCountNode({
type    = ResourcetypeSub.eDiamond,
value   = XssbModel.items[1].recruitPriceTen,
outline = true,
})
tenCostDiamond:setPosition(params.size.width / 2 - 25 + 80, 20)
self:addChild(tenCostDiamond)

-- 召唤十次按钮
local btnRecruitTen = ui.newButton{
normalImage = "c_8.png",
text        = TR("召十次"),
position    = cc.p(params.size.width / 2 - 25 + 80, 60),
clickAction = function()
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipRecruit)
if not isOpen then
    return ui.showFlashView({parent = self.mParams.parent, text = retInfo.openMessage})
end

if Ctrl.isItemEnough({type = ResourcetypeSub.eDiamond, id = 0, value = XssbModel.items[1].recruitPriceTen}) then
    self:requestRecruite(3, 10)
end
end,
}
self:addChild(btnRecruitTen)
-- "额外积分"
local tmpSprite = cc.Sprite:create("xshd_57.png")
tmpSprite:setPosition(100, 45)
btnRecruitTen:addChild(tmpSprite)

-- 规则按钮
local ruleBtn = ui.newButton{
normalImage = "zh_4.png",
position    = cc.p(params.size.width - 60, 360),
clickAction = function()
ui.showRole(RuleDescription.eTimedMagic.desInfor)
end,
}
self:addChild(ruleBtn)

-- 排名奖励
local rankRewardsBtn = ui.newButton{
normalImage = "xshd_27.png",
position    = cc.p(params.size.width - 60, 240),
clickAction = function()
if self.mTimedXssbInfo and self.mRankList then
    self.mParams.parent:addChild(require("TimedActivity.TimedEquipRankLayer").new{
    myIntegral = self.mTimedXssbInfo["Integral"],
    myRank     = self.mTimedXssbInfo["Rank"],
    rankList   = self.mRankList,
    })
else
return ui.showFlashView{parent = self.mParams.parent, text = TR("请稍候重试")}
end
end,
}
self:addChild(rankRewardsBtn)
end

function TimedRecruitEquipLayer:getProgressBar(rewards, info)
    local maxValue = rewards[#rewards]["Credit"]
    local boxCnt = #rewards

    -- 创建新的进度条
    if not self.mProgressNode then
        self.mProgressNode = require("Common.ProgressBar").new({
        barImage    = "c_56.png",
        bgImage     = "c_55.png",
        currValue   = 0,
        maxValue    = maxValue,
        barType     = ProgressBarType.eHorizontal,
        needLabel   = true,
        })
        self.mProgressNode:setPosition(self.mParams.size.width / 2 - 30, self.mParams.size.height - 100)
        self:addChild(self.mProgressNode)

        self.mProgressNode:setScale(0.75)
        self.mProgressNode.mBoxBtn = {}
    end

    -- 当前积分和最大积分
    self.mProgressNode:setCurrValue(info["Integral"] > maxValue and maxValue or info["Integral"])
    self.mProgressNode:setMaxValue(maxValue)

    -- 隐藏所有宝箱
    for _, v in ipairs(self.mProgressNode.mBoxBtn) do
        v:setVisible(false)
    end

    --------- 图片定义 --------
    local img = {
    [1] = "dj_20005.png",
    [2] = "dj_20003.png",
    [3] = "dj_20001.png",
    [4] = "c_105.png",
    [5] = "c_106.png",
    }

    local imgOpen = {
    [1] = "c_101.png",
    [2] = "c_100.png",
    [3] = "c_102.png",
    [4] = "c_103.png",
    [5] = "c_104.png",
    }
    -- 创建宝箱
    local boxWidth = 80
    local barWidth = Ctrl.getImageSize("c_56.png").width - boxWidth -- 减boxWidth为两段留空位

    -- 保存奖励信息
    self.mProgressNode.mRewards = rewards

    -- 宝箱点击响应
    local boxClickAction = function(idx)
    local v = self.mProgressNode.mRewards[idx]

    local layer
    layer = require("Task.TaskRewardPreviewLayer").new{
    rewards = v.rewards,
    status  = v.status,
    score   = v.Credit,
    callback = function ()
    if v.status == 1 then
        self:requestReward(v.Credit or v.NeedIntegral or v.Id, function()
        if not tolua.isnull(layer) then
            layer:removeFromParent(true)
        end
    end)
elseif v.status == 2 then
return ui.showFlashView{text = TR("已领取") }
else
return ui.showFlashView{text = TR("未达到需求积分")}
end
end
}
self.mParams.parent:addChild(layer)
end

-- 创建按钮
for i, v in ipairs(rewards) do
    local percent = v["Credit"] / maxValue
    local x =  barWidth * percent * 1.09
    if not self.mProgressNode.mBoxBtn[i] then
        -- 宝箱按钮
        local btn = ui.newButton {
        normalImage = img[i] or img[5],
        position    = cc.p(x, 90),
        clickAction = function()
        boxClickAction(i)
    end,
    }
    btn:setScale(1.2)
    self.mProgressNode:addChild(btn)
    self.mProgressNode.mBoxBtn[i] = btn

    -- 积分提示
    local scoreLabel = ui.newLabel{
    color      = ColorList.ccGold,
    needShadow = true,
    x          = 45,
    y          = 5,
    }
    btn.scoreLabel = scoreLabel
    btn:addChild(scoreLabel)

    -- 可领取发光
    btn.flash = ui.newEffect({
    parent     = btn,
    effectName = "effect_ui_meirihuodong",
    position   = cc.p(45, 45),
    loop       = true,
    })
    btn.flash:setAnchorPoint(cc.p(0.5, 0.5))
    btn.flash:setVisible(false)
end

local btn = self.mProgressNode.mBoxBtn[i]
-- 设置位置
btn:setPosition(x, 90)
-- 设置图片
if v.status == 2 then
    btn:loadTextureNormal(imgOpen[i] or imgOpen[5])
    btn:loadTexturePressed(imgOpen[i] or imgOpen[5])
else
btn:loadTextureNormal(img[i] or img[5])
btn:loadTexturePressed(img[i] or img[5])
end

-- 可领取发光
btn.flash:setVisible(v.status == 1)

-- 设置积分
btn.scoreLabel:setString(string.format(TR("%s积分"), v["Credit"]))

btn:setVisible(true)
end

return self.mProgressNode
end

-- 刷新进度条信息
function TimedRecruitEquipLayer:refreshProgress()
    if not self.mXssbCreditRelationInfo then
        return
    end
    if not self.mTimedXssbInfo then
        return
    end
    -- 当前积分
    local Integral = tonumber(self.mTimedXssbInfo["Integral"]) or 0

    local function getScoreReward()
    local rewards = clone(self.mXssbCreditRelationInfo)

    -- 已领取的奖励
    local gotReward = {}
    for _, v in ipairs(string.split(tostring(self.mTimedXssbInfo["RewardIdStr"] or ""), ",")) do
        gotReward[v] = true
    end

    for i, v in ipairs(rewards) do
        local creditVal = tonumber(v["Credit"] or v["NeedIntegral"]) or 0
        v["Credit"] = creditVal
        if creditVal > Integral then
            v.status = 0 -- 不能领取
        elseif gotReward[tostring(creditVal)] or (v["Id"] and gotReward[tostring(v["Id"])]) then
        v.status = 2 -- 已领取
    else
    v.status = 1 -- 未领取
end

-- 解析奖励
v.rewards = AnalysisStrResList(v["CreditReward"])
end

return rewards
end

self:getProgressBar(getScoreReward(), self.mTimedXssbInfo)

-- local totalScore = self:getTasksTotalScore()

-- local node = require("Common.ProgressBar").new({
--     barImage    = "c_56.png",
--     bgImage     = "c_55.png",
--     currValue   = 0,
--     maxValue    = totalScore,
--     barType     = ProgressBarType.eHorizontal,
--     needLabel   = true,
-- })

-- require("Config.DailytaskRewardModel")

-- local boxWidth = 80
-- local barWidth = Ctrl.getImageSize("c_56.png").width - boxWidth -- 减boxWidth为两段留空位
-- local boxCnt = DailytaskRewardModel.items_count     -- 宝箱数量
-- local boxBtns, boxStatus = {}, {}                  -- 保存宝箱按钮和宝箱状态

-- if boxCnt > 0 then
--     -- local xPos, xOffset = boxWidth, (barWidth - boxWidth) / (boxCnt - 1)
--     for _, v in ipairs(rewardModel) do
--         -- 小三角
--         local percent = v.needCredit / totalScore
--         local x =  barWidth * percent * 1.09
--         local trangle = cc.Sprite:create("mrrw_8.png")
--         trangle:setPosition(x, 32)
--         node.mBgSprite:addChild(trangle)

--         -- 创建宝箱
--         local boxBtn = ui.newButton{
--             normalImage = self:getBoxImageByStatus(v.needCredit, 0),
--             position    = cc.p(x, 82),
--             clickAction = handler(self, self.onBtnBoxesClicked)
--         }
--         boxBtn:setTag(v.needCredit)
--         node:addChild(boxBtn, 1)

--         -- 可领取发光
--         boxBtn.flash = ui.newEffect({
--             parent     = node,
--             effectName = "effect_ui_meirihuodong",
--             position   = cc.p(x, 80),
--             loop       = true,
--         })
--         boxBtn.flash:setAnchorPoint(cc.p(0.5, 0.5))
--         boxBtn.flash:setVisible(false)

--         boxBtns[v.needCredit] = boxBtn  -- 以积分为键值
--         boxStatus[v.needCredit] = 0

--         -- 积分描述
--         local label = ui.newLabel{
--             text    = string.format(TR("%d积分"), v.needCredit),
--             color   = ColorList.ccBlack,
--             x       = x,
--             y       = 43,
--             -- outlineColor = ColorList.ccOutline,
--         }
--         node:addChild(label, 1)
--         boxBtn.label = label
--     end
-- end

-- -- 设置宝箱状态(0:不可领取  1:可领取   2:已领取)
-- function node.setBoxStatus(_, score, status)
--     local btn = boxBtns[score]
--     if tolua.isnull(btn) then
--         return
--     end

--     local model = DailytaskRewardModel.items[score]
--     if model then
--         if model.needLV > NetworkResData:getPlayerInfo().Lv then
--             btn.label:setString(string.format(TR("%s级开启"), model.needLV))
--             status = 0
--         else
--             btn.label:setString(string.format(TR("%d积分"), model.needCredit))
--         end
--     end

--     boxStatus[score] = status

--     btn:loadTextureNormal(self:getBoxImageByStatus(score, status))
--     btn:loadTexturePressed(self:getBoxImageByStatus(score, status))

--     btn:stopAllActions()

--     btn.flash:setVisible(status == 1)
--     if status == 1 then -- 可领取
--         local digress = 5
--         local rotateLeft = cc.RotateTo:create(0.1, -digress)
--         local rotateRight= cc.RotateTo:create(0.1, digress)

--         local act = cc.Sequence:create(
--             rotateLeft,
--             rotateRight,
--             rotateLeft,
--             rotateRight,
--             rotateLeft,
--             cc.RotateTo:create(0.05, 0),
--             cc.DelayTime:create(1.2))

--         btn:runAction(cc.RepeatForever:create(act))
--     end
-- end

-- -- 获得宝箱状态
-- function node.getBoxStatus(_, score)
--     return boxStatus[score]
-- end

-- return node
end

function TimedRecruitEquipLayer:onTimer()
    local tickEndDate = tickCache:getTick("TimedRecruitEquipLayer.EndDate")
    if self.mEndTimeLabel then
        if tickEndDate > 0 then
            self.mEndTimeLabel:setString(string.format(TR("{FFFFFF}活动倒计时:{06FF00}%s"), formatTime(tickEndDate)))
        elseif tickEndDate == 0 then
        self.mEndTimeLabel:setString(TR("活动已结束"))
    end
end

local tickFreeDate = tickCache:getTick("TimedRecruitEquipLayer.FreeDate")
if self.mTimeForFree and self.mOnceCostNode then
    if tickFreeDate > 0 then
        self.mRecruitBubble:setValue(-1)
        self.mTimeForFree:setString(formatTime(tickFreeDate) .. TR("后免费召唤一次"))
        self.mOnceCostNode:setValue(XssbModel.items[1].recruitPrice, false)
    elseif tickFreeDate  == 0 and NetworkResData:getRedDotInfoById(ModuleSub.eTimedMagic) > 0 then
    self.mRecruitBubble:setValue(0)
    self.mTimeForFree:setString(TR("立即免费召唤吧"))
    self.mOnceCostNode:setValue(0, false)
end
end
end

function TimedRecruitEquipLayer:tryShowRewards(content)
    -- 是否有奖励
    local hasRwards = false
    for _, v in pairs(content.BaseGetGameResourceList or {}) do
        if table.nums(v) > 0 then
            hasRwards = true
            break
        end
    end

    -- 展示奖励
    if hasRwards then
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("奖励"),
        middleBtnTitle  = TR("确定"),
        })
        self.mParams.parent:addChild(messageBoxLayer)

        messageBoxLayer:showGetGameResoureList(content.BaseGetGameResourceList)
    end
end

function TimedRecruitEquipLayer:parseRewards(rewards)
    local rs = {}
    for i, v in ipairs(rewards) do
        table.insert(rs, {
        modelId = v["Equip"][1]["EquipModelId"],
        num = #v["Equip"],
        })
    end

    return rs
end

function TimedRecruitEquipLayer:createRewardCard(info)
    local v = clone(info)
    v.cardShowAttrs = {
    CardShowAttr.eBorder,
    CardShowAttr.eName,
    CardShowAttr.eNum,
    }
    v.isTouch = true
    v.resourceTypeSub = Resourcetype.eEquipment
    local card = createCardNode(v)

    -- 暴击标识
    local img = {
    [2] = "xshd_50.png",
    [3] = "xshd_51.png",
    [4] = "xshd_61.png",
    }
    if img[v.num] then
        local sprite = cc.Sprite:create(img[v.num])
        sprite:setPosition(85, 85)
        card:addChild(sprite)
    end

    return card
end

-- 展示召唤一次奖励
function TimedRecruitEquipLayer:showOnceReward(rewards)
    local rewards = self:parseRewards(rewards)

    local bgSize = self.mParams.size
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 180))
    layer:setContentSize(bgSize)
    self:addChild(layer, 86)

    local function touchBegin(touch, event)
    return self:isVisible()
end
local function touchMoved(touch, event)
-- Todo
end
local function touchEnd(touch, event)
if self.mIsCloseOnTouch then
    if self.onCloseCallback then
        self.onCloseCallback(self)
    else
    self:removeFromParent()
end
end
end

local tempListener = cc.EventListenerTouchOneByOne:create()
tempListener:setSwallowTouches(true)
tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED )
tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED )

local eventDispatcher = layer:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, layer)

-- 召唤一次次消耗
local tenCostDiamond = Ctrl.newCountNode({
type    = ResourcetypeSub.eDiamond,
value   = XssbModel.items[1].recruitPrice,
outline = true,
font    = _FONT_PANGWA,
})
tenCostDiamond:setPosition(bgSize.width / 2 - 120, 45)
layer:addChild(tenCostDiamond)

-- 召唤十次按钮
local btnRecruitTen = ui.newButton{
normalImage = "c_7.png",
text        = TR("再召一次"),
position    = cc.p(bgSize.width / 2 - 120, 100),
clickAction = function()
if Ctrl.isItemEnough({type = ResourcetypeSub.eDiamond, id = 0, value = XssbModel.items[1].recruitPrice}) then
    layer:removeFromParent(true)
    self:requestRecruite(3, 1)
end
end,
}
layer:addChild(btnRecruitTen)

-- 确定按钮
local btnRecruitTen = ui.newButton{
normalImage = "c_7.png",
text        = TR("确定"),
position    = cc.p(bgSize.width / 2 + 120, 100),
clickAction = function()
layer:removeFromParent(true)
end,
}
layer:addChild(btnRecruitTen)

local card = self:createRewardCard(rewards[1])
layer:addChild(card)
card:setPosition(bgSize.width / 2 - 10, bgSize.height / 2 )
card:setScale(0)
card:runAction(cc.Sequence:create(
cc.Spawn:create(
cc.ScaleTo:create(0.4, 1),
cc.MoveTo:create(0.4, cc.p(bgSize.width / 2, bgSize.height / 2 + 50))
)
))
end

-- 展示召唤十次奖励
function TimedRecruitEquipLayer:showTenReward(rewards)
    local rewards = self:parseRewards(rewards)

    local bgSize = self.mParams.size
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 180))
    layer:setContentSize(bgSize)
    self:addChild(layer, 86)

    local function touchBegin(touch, event)
    return self:isVisible()
end
local function touchMoved(touch, event)
-- Todo
end
local function touchEnd(touch, event)
if self.mIsCloseOnTouch then
    if self.onCloseCallback then
        self.onCloseCallback(self)
    else
    self:removeFromParent()
end
end
end

local tempListener = cc.EventListenerTouchOneByOne:create()
tempListener:setSwallowTouches(true)
tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED )
tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED )

local eventDispatcher = layer:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, layer)

-- 召唤十次消耗
local tenCostDiamond = Ctrl.newCountNode({
type    = ResourcetypeSub.eDiamond,
value   = XssbModel.items[1].recruitPriceTen,
outline = true,
font    = _FONT_PANGWA,
})
tenCostDiamond:setPosition(bgSize.width / 2 - 120, 45)
layer:addChild(tenCostDiamond)

-- 召唤十次按钮
local btnRecruitTen = ui.newButton{
normalImage = "c_7.png",
text        = TR("再召十次"),
position    = cc.p(bgSize.width / 2 - 120, 100),
clickAction = function()
if Ctrl.isItemEnough({type = ResourcetypeSub.eDiamond, id = 0, value = XssbModel.items[1].recruitPriceTen}) then
    layer:removeFromParent(true)
    self:requestRecruite(3, 10)
end
end,
}
layer:addChild(btnRecruitTen)

-- 确定按钮
local btnRecruitTen = ui.newButton{
normalImage = "c_7.png",
text        = TR("确定"),
position    = cc.p(bgSize.width / 2 + 120, 100),
clickAction = function()
layer:removeFromParent(true)
end,
}
layer:addChild(btnRecruitTen)

local baseNode = cc.Node:create()
baseNode:setPosition(bgSize.width / 2, bgSize.height / 2 + 50)
layer:addChild(baseNode)
for i, v in ipairs(rewards) do
    local card = self:createRewardCard(v)
    local x = (((i - 1) % 5) + 1 - 3) * 130
    local y = (1 - math.floor((i - 1) / 5) - 0.5) * 150
    card:setPosition(-10, -50)

    card:setScale(0)
    card:runAction(cc.Sequence:create(
    cc.DelayTime:create(0.2 * i),
    cc.Spawn:create(
    cc.ScaleTo:create(0.2, 1),
    cc.MoveTo:create(0.2, cc.p(x, y))
    )
    ))
    baseNode:addChild(card)
end
end

-- 刷新界面
function TimedRecruitEquipLayer:refreshAllInfo(content)
    local cache = CacheData:get("TimedXssbInfo.GetInfo")
    if not cache then
        cache = {}
    end

    local serverTime = NetworkResData:getCurrentTime()
    -- EndDate:获得结束时间
    if content["EndDate"] then
        cache["EndDate"] = content["EndDate"]

        tickCache:setTick("TimedRecruitEquipLayer.EndDate", content["EndDate"] - serverTime)
    end

    --[[
    XssbCreditRelationInfo:限时活动-限时神兵积分奖励配置
    [
    {
    Credit:积分
    CreditReward:积分奖励
    }
    ]
    --]]
    local XssbCreditRelationInfo = content["XssbCreditRelationInfo"]
    if XssbCreditRelationInfo then
        for _, item in ipairs(XssbCreditRelationInfo) do
            item["Credit"] = tonumber(item["Credit"] or item["NeedIntegral"]) or 0
        end
        cache["XssbCreditRelationInfo"] = XssbCreditRelationInfo

        self.mXssbCreditRelationInfo = XssbCreditRelationInfo
        table.sort(self.mXssbCreditRelationInfo, function(r1, r2)
        return (tonumber(r1["Credit"] or r1["NeedIntegral"]) or 0) < (tonumber(r2["Credit"] or r2["NeedIntegral"]) or 0)
    end)
end

--[[
TimedXssbInfo:玩家限时神兵信息
{
Integral:玩家当前累计积分
RewardIdStr:玩家领取奖励Id
CallCount:必出紫间次数
FreeDate:下次免费招募时间
Rank:自己排名
}
--]]
local TimedXssbInfo = content["TimedXssbInfo"]
if TimedXssbInfo then
    cache["TimedXssbInfo"] = content["TimedXssbInfo"]

    self.mTimedXssbInfo = TimedXssbInfo

    if TimedXssbInfo["FreeDate"] then
        -- FreeDate:下次免费招募时间
        tickCache:setTick("TimedRecruitEquipLayer.FreeDate", TimedXssbInfo["FreeDate"] - serverTime)
    end

    self.mCountForPurpleSprite:setVisible(TimedXssbInfo["CallCount"] > 0)
    if TimedXssbInfo["CallCount"] > 0 then
        -- CallCount:必出紫间次数
        self.mTimesCountForPurple:setString(tostring(TimedXssbInfo["CallCount"]))
    else
    self.mTimesCountForPurple:setString(TR("本次必出紫装"))
end
end

--[[
RankReward:排名对应的奖励
[
{
RankMin:排名上限
RankMax:排名下限
RankReward:排名奖励
}
]
--]]
local RankReward = content["RankReward"]
if RankReward then
    cache["RankReward"] = content["RankReward"]

    self.mRankReward = {}
    for _, v in ipairs(RankReward) do
        local rewards = AnalysisStrResList(v["RankReward"] or "")
        local rMin = tonumber(v["RankMin"] or v["Rank"])
        local rMax = tonumber(v["RankMax"] or v["Rank"])
        if rMin and rMax then
            for i = rMin, rMax do
                self.mRankReward[i] = rewards
            end
        end
    end
end

--[[
RankList:玩家限时神兵信息
[
{
Name:玩家名称
Integral:积分
Rank:排名
}
]
--]]
local RankList = content["RankList"]
if RankList and self.mRankReward then
    cache["RankList"] = content["RankList"]

    self.mRankList = {}
    for _, v in ipairs(RankList) do
        table.insert(self.mRankList,{
        rank = v["Rank"],
        name = v["Name"],
        score = v["Integral"],
        rewards = self.mRankReward[v["Rank"]],
        })
    end
end

-- 刷新进度条
self:refreshProgress()

-- 刷新金币、钻石数量
self.mParams.updateHandler()
-- 刷新小红点
self.mParams.bubbleHandler()

CacheData:set("TimedXssbInfo.GetInfo", cache)
end

----------------------------网络----------------------------
-- 请求活动信息
function TimedRecruitEquipLayer:requestInfo()
    LoadingWait:begin(self.mParams.parent)
    HttpRequest("TimedXssbInfo", "GetInfo", nil, function(ret)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if ret and ret.Status == 0 and ret.Value then
        self:refreshAllInfo(ret.Value)
    end
end)
end


--[[
{
TimedLuckdrawInfo:玩家限时神兵信息
{
Integral:玩家当前累计积分
RewardIdStr:玩家领取奖励Id
CallCount:必出紫间次数
FreeDate:下次免费招募时间
Rank:自己排名
}
RankList:玩家限时神兵信息
[
{
Name:玩家名称
Integral:积分
Rank:排名
}
]
BaseGetGameResourceList:活得资源
{....}
}
--]]
-- 请求召唤装备
function TimedRecruitEquipLayer:requestRecruite(type, count)
    LoadingWait:begin(self.mParams.parent)
    HttpRequest("TimedXssbInfo", "CallEquip", {type, count}, function(ret)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if ret and ret.Status == 0 and ret.Value then
        Ctrl.blockTouch(true)
        self.mEffectFire:setVisible(false)
        ui.newEffect({
        parent           = self,
        effectName       = "effect_ui_xianshihuodong",
        animation        = "bao",
        position         = cc.p(self.mParams.size.width / 2 - 10, self.mParams.size.height / 2 - 10),
        loop             = false,
        endRelease       = true,
        completeListener = function()
        Ctrl.blockTouch(false)
        if tolua.isnull(self) then return end
        self.mEffectFire:setVisible(true)
        self:refreshAllInfo(ret.Value)
        if count == 1 then
            self:showOnceReward(ret.Value.BaseGetGameResourceList)
        else
        self:showTenReward(ret.Value.BaseGetGameResourceList)
    end
end,
})
end -- End of 'if ret and ret.Status == 0 then'
end)
end


--[[
{
TimedLuckdrawInfo:玩家限时神兵信息
{
Integral:玩家当前累计积分
RewardIdStr:玩家领取奖励Id
CallCount:必出紫间次数
FreeDate:下次免费招募时间
Rank:自己排名
}
BaseGetGameResourceList:活得资源
{....}
}
--]]
-- 请求领奖
function TimedRecruitEquipLayer:requestReward(id, callback)
    LoadingWait:begin(self.mParams.parent)
    HttpRequest("TimedXssbInfo", "ReceiveReward", {id}, function(ret)
    LoadingWait:ends()
    if tolua.isnull(self) then return end

    if ret and ret.Status == 0 and ret.Value then
        self:refreshAllInfo(ret.Value)
        self:tryShowRewards(ret.Value)

        local _ = callback and callback()
    end
end)
end

return TimedRecruitEquipLayer
