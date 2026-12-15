--[[
    文件名：GoddessKissScene
	描述：校花之吻
	创建人：黄涛（大）
	创建时间：2014.06.23
-- ]]

require("Data.Rule")
require("Config.XhzwConfig")
require("Config.XhzwRewardModel")
require("Config.XhzwLipRelation")

local GoddessKissScene = class("GoddessKissScene", function()
    return ui.newScene("GoddessKissScene")
end)

function GoddessKissScene:ctor(onCloseCallback)
    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({
        title           = "", 
        bgSprite        = "xyzy_1.jpg", 
        closeBtnImage   = "c_15.png", 
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold}, 
        useBgAsParent   = true, 
        returnAction    = function()
            -- 关闭按钮执行不同的操作
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end
    })
    self:addChild(self.mBgLayer)

    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    self.mBgSize = self.mParentSprite:getContentSize()

    --规则,奖励预览,开始转动按钮
    local buttonList = {
        {
            normalImage = "xyzy_9.png",
            text = TR("规则"),
            fontSize = 24,
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            position =  cc.p(self.mBgSize.width / 2 - 65 , self.mBgSize.height / 2 + 227),
            clickAction = function()
                ui.showRole(RuleDescription.eKiss.desInfor)
            end,
        },
        {
            normalImage = "xyzy_9.png",
            text = TR("领取奖励"),
            fontSize = 24,
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            position =  cc.p(self.mBgSize.width / 2 + 358, self.mBgSize.height / 2 + 227),
            clickAction = function()
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 240 then -- 箭头指向“领取奖励”按钮。
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                if not self.mGodKissInfor then
                    return
                end
                local KissRewardPreviewLayer = require("Practice.KissRewardPreviewLayer").new(self.mGodKissInfor.IfOpenRefresh, self.mGodKissInfor.XhzwRewardInfo, self.mGodKissInfor.Integral, self.mGodKissInfor.RewardRefreshCount,handler(self, self.refreshDiamond))
                cc.Director:getInstance():getRunningScene():addChild(KissRewardPreviewLayer)
            end,
        }
    }
    for i, buttonInfo1 in ipairs(buttonList) do
        local pButton = ui.newButton(buttonInfo1)
        self.mParentSprite:addChild(pButton)
        if i==2 then
            self.mGetRewardButton = pButton
        end
    end

    --幸运物品节点
    self.mGoodNode = cc.Node:create()
    self.mParentSprite:addChild(self.mGoodNode)

    --转动节点
    self.mTurnNode = cc.Node:create()
    self.mParentSprite:addChild(self.mTurnNode, 5)

    --转运节点
    self.mChangeLuck = cc.Node:create()
    self.mParentSprite:addChild(self.mChangeLuck)

    --经验进度条
    self.mEXPProgressBar = require("Common.ProgressBar").new({
        barImage = "xyzy_17.png",
        bgImage = "xyzy_16.png",
        currValue = 1,
        maxValue=  XhzwLipRelation.items[6].integral * XhzwConfig.items[1].maxNum,
        barType = ProgressBarType.eHorizontal,
        color = ColorList.ccWhite,
        needLabel = true
    })
    self.mEXPProgressBar:setPosition(cc.p(self.mBgSize.width / 2 + 150, self.mBgSize.height / 2 + 160))
    self.mParentSprite:addChild(self.mEXPProgressBar, 10)
--
--    --经验进度条的底图
--    local bgProgressBar = cc.Sprite:create("xhzw_24.png")
--    bgProgressBar:setPosition(cc.p(595, 425))
--    self.mParentSprite:addChild(bgProgressBar, 10)
--
--    --覆盖层
--    local sprite = cc.Sprite:create("xhzw_11.png")
--    sprite:setPosition(cc.p(20,10))
--    sprite:setAnchorPoint(cc.p(0, 0))
--    self.mParentSprite:addChild(sprite, 5)
--    self:createAnimation(1)

    -- 执行该页面当前的新手引导
    self:executeGuide()

end

function GoddessKissScene:onEnterTransitionFinish()
    --请求校花之吻初试数据
    self:requestIniData()
end

-- 进度条效果
function GoddessKissScene:progressEffect()
    pcall(ui.newEffect, {
        parent = self.mEXPProgressBar,
        effectName = "effect_ui_xunyuzhiyuan",
        animation = "guangsu",
        position = cc.p(self.mEXPProgressBar:getContentSize().width / 2 , self.mEXPProgressBar:getContentSize().height / 2),
        loop = false,
        startListener = function()
        end,
        completeListener = function()
        end,
        endRelease = true,
    })
end

--按钮动画（中间先消失，再出两边）
function GoddessKissScene:createAnimation1()

    --⬅左边按钮
    local animation = cc.Animation:create()
    local name
    for i = 18, 24 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 6.0)

    local action = cc.Animate:create(animation)
    self.mSprite1 = cc.Sprite:create("xyzy_18.png")
    self.mParentSprite:addChild(self.mSprite1)
    self.mSprite1:setVisible(false)
    self.mSprite1:setPosition(cc.p(self.mBgSize.width / 2 - 110, self.mBgSize.height / 2 - 220))
    self.mSprite1:runAction(cc.Sequence:create(cc.DelayTime:create(0.9), cc.CallFunc:create(function()self.mSprite1:setVisible(true)end), action))


    --右边按钮
    local animation = cc.Animation:create()
    local name
    for i = 25, 30 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 5.0)

    local action = cc.Animate:create(animation)
    self.mSprite2 = cc.Sprite:create("xyzy_25.png")
    self.mParentSprite:addChild(self.mSprite2)
    self.mSprite2:setVisible(false)
    self.mSprite2:setPosition(cc.p(self.mBgSize.width / 2 + 210, self.mBgSize.height / 2 - 220))
    self.mSprite2:runAction(cc.Sequence:create(cc.DelayTime:create(0.9), cc.CallFunc:create(function()self.mSprite2:setVisible(true)end), action))

    --中间按钮
    local animation = cc.Animation:create()
    local name
    for i = 31, 37 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 6.0)
--    animation:setRestoreOriginalFrame(true)

    local action = cc.Animate:create(animation)
    local sprite3 = cc.Sprite:create("xyzy_37.png")
    self.mParentSprite:addChild(sprite3)
    sprite3:setPosition(cc.p(self.mBgSize.width / 2 + 150, self.mBgSize.height / 2 - 220))
    sprite3:runAction(cc.Sequence:create(cc.CallFunc:create(function()self.mTurnNode:removeAllChildren() end), action:reverse(),cc.CallFunc:create(function()
            sprite3:removeFromParent()end)))

end
--按钮动画2（两边先消失，再出中间）
function GoddessKissScene:createAnimation2()

    --左边按钮
    local animation = cc.Animation:create()
    local name
    for i = 18, 24 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 6.0)


    self.mChangeLuck:removeAllChildren()

    local action = cc.Animate:create(animation)
    local sprite1 = cc.Sprite:create("xyzy_24.png")
    self.mParentSprite:addChild(sprite1)
    sprite1:setPosition(cc.p(self.mBgSize.width / 2 - 110, self.mBgSize.height / 2 - 220))
    sprite1:runAction(cc.Sequence:create(action:reverse(), cc.CallFunc:create(function()sprite1:removeFromParent()end)))


    --右边按钮
    local animation = cc.Animation:create()
    local name
    for i = 25, 30 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 5.0)

    local action = cc.Animate:create(animation)
    local sprite2 = cc.Sprite:create("xyzy_30.png")
    self.mParentSprite:addChild(sprite2)
    sprite2:setPosition(cc.p(self.mBgSize.width / 2 + 210, self.mBgSize.height / 2 - 220))
    sprite2:runAction(cc.Sequence:create(action:reverse(), cc.CallFunc:create(function()sprite2:removeFromParent()end)))

    --中间按钮
    local animation = cc.Animation:create()
    local name
    for i = 31, 37 do
        name = "xyzy_"..i..".png"
        animation:addSpriteFrameWithFile(name)
    end
    animation:setDelayPerUnit(0.8 / 6.0)
    --    animation:setRestoreOriginalFrame(true)
    local callfunc = function()
        self:turnNode()
        self:createGoodsNode(0)
    end
    local action = cc.Animate:create(animation)
    local sprite3 = cc.Sprite:create("xyzy_31.png")
    sprite3:setVisible(false)
    self.mParentSprite:addChild(sprite3)
    sprite3:setPosition(cc.p(self.mBgSize.width / 2 + 150, self.mBgSize.height / 2 - 220))
    sprite3:runAction(cc.Sequence:create(cc.DelayTime:create(0.9), cc.CallFunc:create(function()sprite3:setVisible(true)end) , action, cc.CallFunc:create(function()sprite3:removeFromParent()
        end),cc.CallFunc:create(callfunc)))

end


--刷新小红点
--[[
--当前积分
-- ]]
function GoddessKissScene:changeRedWaring(integral, goodList)
    local isRed = false
    if goodList then
        self.mGodKissInfor.XhzwRewardInfo = goodList
    end
    for i ,v in pairs(self.mGodKissInfor.XhzwRewardInfo) do
        if v.RewardStatus == 1 then
            isRed = true
        end
    end

    if self.mRed then
        self.mRed:removeFromParent()
        self.mRed = nil
    end

    if isRed == true then
        self.mRed = ui.createBubble({
            needFlash = true
        })
        self.mGetRewardButton:addChild(self.mRed)
        self.mRed:setPosition(cc.p(self.mGetRewardButton:getContentSize().width, self.mGetRewardButton:getContentSize().height))
    end

    if integral then
        self.mGodKissInfor.Integral = integral
    end

end

function GoddessKissScene:createPickerView()
    if not self.mSliderView then
        self.mSliderView = require("Practice.NewKissPickerView").new({
            turnNumList     = {1,2,3,4},
            nextKissCount   = 0,
            lastKissCount   = self.mGodKissInfor.LipNum,
            callback        = handler(self, self.refreshUi),
            callback2       = handler(self, self.progressEffect),
        })
        self.mSliderView:setPosition(cc.p(354, 360))
        self.mParentSprite:addChild(self.mSliderView)
    end
end

function GoddessKissScene:refreshUi()
    --满积分
    self.fullIntegral = XhzwLipRelation.items[6].integral * XhzwConfig.items[1].maxNum

    self.mEXPProgressBar:setCurrValue(self.mGodKissInfor.Integral)

    self.mEXPProgressBar:setMaxValue(self.fullIntegral)

    if self.mGodKissInfor.LipNum == 0 then
        self:turnNode()
    else
        self:changeLuckNode()
    end

    --更改奖励列表状态

    for i, v in pairs(self.mGodKissInfor.XhzwRewardInfo) do
        if v.RewardStatus == 3 and self.mGodKissInfor.Integral >= XhzwRewardModel.items[v.RewardId].needIntegral then
            v.RewardStatus = 1
        end
    end
    --小红点
    self:changeRedWaring()
    self:refreshDiamond()
end

-- 刷新钻石
 function GoddessKissScene:refreshDiamond(refeshCount,rewardList)
     if refeshCount then
         self.mGodKissInfor.RewardRefreshCount = refeshCount
     end

     if rewardList then
         self.mGodKissInfor.XhzwRewardInfo = {}
         self.mGodKissInfor.XhzwRewardInfo = clone(rewardList)
     end
 end

--转动功能
function GoddessKissScene:turnNode()
    if self.mTurnNode then
        self.mTurnNode:removeAllChildren()
    end
    if self.mChangeLuck then
        self.mChangeLuck:removeAllChildren()
    end

    self.mTurnButton = ui.newButton( {
        normalImage = "xyzy_37.png",
        position =  cc.p(self.mBgSize.width / 2 + 150, self.mBgSize.height / 2 - 220),
        clickAction = function()
            --转动
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 238 then -- 箭头指向抽取礼物按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            if self.mGodKissInfor.TurnCount >=  XhzwConfig.items[1].maxNum then
                ui.showFlashView({parent = display.getRunningScene(), text = TR("今天抽取礼物的次数已用完")})
                return
            end

            self:requuestTurn()
        end,
    })

    self.mTurnNode:addChild(self.mTurnButton)

    --免费转动次数
    local freeTurnLable = ui.newLabel({
        text        = string.format("#fbfe00"..TR("剩余抽取次数:").."#00FF00%d#fbfe00"..TR("次"), 
            XhzwConfig.items[1].maxNum - self.mGodKissInfor.TurnCount),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    freeTurnLable:setPosition(cc.p(self.mBgSize.width / 2 + 360, self.mBgSize.height / 2 - 240))
    freeTurnLable:setAnchorPoint(cc.p(0.5, 0.5))
    self.mTurnNode:addChild(freeTurnLable)

    -- 执行该页面当前的新手引导
    self:executeGuide()
end
function GoddessKissScene:applyLuckLockValue(value)
if not value or not self.mGodKissInfor then return end
if value.Integral ~= nil then self.mGodKissInfor.Integral = value.Integral end
if value.PerIntegral ~= nil then self.mGodKissInfor.DayIntegral = value.PerIntegral end
if value.LipNum ~= nil then self.mGodKissInfor.LipNum = value.LipNum end
if value.AlterCount ~= nil then self.mGodKissInfor.AlterCount = value.AlterCount end
if value.XhzwRewardInfo ~= nil then self.mGodKissInfor.XhzwRewardInfo = value.XhzwRewardInfo end
if self.mEXPProgressBar and self.mGodKissInfor.Integral ~= nil then
self.mEXPProgressBar:setCurrValue(self.mGodKissInfor.Integral)
end
for _, v in pairs(self.mGodKissInfor.XhzwRewardInfo or {}) do
if v.RewardStatus == 3 and self.mGodKissInfor.Integral >= XhzwRewardModel.items[v.RewardId].needIntegral then
v.RewardStatus = 1
end
end
self:changeRedWaring()
end


--改运功能
function GoddessKissScene:changeLuckNode()
    if self.mTurnNode then
        self.mTurnNode:removeAllChildren()
    end
    if self.mChangeLuck then
        self.mChangeLuck:removeAllChildren()
    end
    if self.mSprite2 then
        self.mSprite2:removeFromParent()
        self.mSprite2 = nil
    end
    if self.mSprite1 then
        self.mSprite1:removeFromParent()
        self.mSprite1 = nil
    end

    self.mChangeLuckButton = ui.newButton({
        normalImage = "xyzy_30.png",
        position    =  cc.p(self.mBgSize.width / 2 + 210, self.mBgSize.height / 2 - 220),
        clickAction = function()
            self:requestChangeLuck()
        end,
    })
    self.mChangeLuck:addChild(self.mChangeLuckButton)

    self.mSureButton = ui.newButton({
        normalImage = "xyzy_24.png",
        position    =  cc.p(self.mBgSize.width / 2 - 110, self.mBgSize.height / 2 - 220),
        clickAction = function()
            self.mChangeLuckButton:setTouchEnabled(false)
            LoadingWait:begin(self)
            HttpRequest("Xhzw","XhzwAlterLuckLock", {}, function(event)
                LoadingWait:ends()
                if event and event.Status == 0 then
                    self:applyLuckLockValue(event.Value)
                    self:createAnimation2()
                    self.mSliderView:reSetKiss()
                else
                    self.mChangeLuckButton:setTouchEnabled(true)
                end
            end)
        end,
    })
    self.mChangeLuck:addChild(self.mSureButton)

    --亲密度
    local qinmiduLable = ui.newLabel({
        text        = string.format("#fbfe00"..TR("愿望值:").."#00FF00+%d", XhzwLipRelation.items[self.mGodKissInfor.LipNum].integral),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    qinmiduLable:setPosition(cc.p(self.mBgSize.width / 2 - 30 , self.mBgSize.height / 2 - 250))
    qinmiduLable:setAnchorPoint(cc.p(0, 0.5))
    self.mChangeLuck:addChild(qinmiduLable)

    --改运道具
    self.mGoodforRose = splitStrBySep(XhzwConfig.items[1].refreshUseResource, ",")

    -- 刷新消耗
    local refreshCost = AnalysisStrResList(XhzwConfig.items[1].refreshUse)[1]

    ---- 一键转运的消耗
    --local OneKeyCost = ui.newLabel({
    --    text        = string.format("{%s}X%d", getDaibiImage(refreshCost.resourcetypeSub, refreshCost.modelId), refreshCost.count * (self.mGodKissInfor.TotalAlterCount - self.mGodKissInfor.AlterCount)),
    --    font        = _FONT_PANGWA,
    --    color       = ColorList.ccGreen,
    --    needOutLine = true, 
    --})
    --OneKeyCost:setPosition(cc.p(self.mBgSize.width / 2 + 400, self.mBgSize.height / 2 - 195))
    --self.mChangeLuck:addChild(OneKeyCost)

    local oneKeyChangeLuck = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("一键转运"),
        position    = cc.p(self.mBgSize.width / 2 + 400, self.mBgSize.height / 2 - 240),
        clickAction = function ( ... )
            self:requestOnekeyChangeLuck()
        end
    })
    self.mChangeLuck:addChild(oneKeyChangeLuck)

    if self.mGodKissInfor.MaxFreeRefreshNum - self.mGodKissInfor.TotalAlterCount <= 0 then
        --获取刷新令的数量
        if  NetworkResData:getGoodsCountByModelId(tonumber(self.mGoodforRose[2])) <=0 then
            local diamondLable = ui.newLabel({
                text        = string.format("{%s}X%d", getDaibiImage(refreshCost.resourcetypeSub, refreshCost.modelId), refreshCost.count),
                size        = 24,
                font        = _FONT_PANGWA,
                color       = ColorList.ccGreen,
                needOutLine = true,
            })
            diamondLable:setPosition(cc.p(self.mBgSize.width / 2 - 25, self.mBgSize.height / 2 - 210))
            diamondLable:setAnchorPoint(cc.p(0, 0.5))
            self.mChangeLuck:addChild(diamondLable)
        else
            local diamondLable = ui.newLabel({
                text        = string.format("{%s}X%d", getDaibiImage(self.mGoodforRose[1], self.mGoodforRose[2]), 
                    GetResourceCount(self.mGoodforRose[1], self.mGoodforRose[2])),
                size        = 24,
                color       = ColorList.ccGreen,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            diamondLable:setPosition(cc.p(self.mBgSize.width / 2 - 25, self.mBgSize.height / 2 - 210))
            diamondLable:setAnchorPoint(cc.p(0, 0.5))
            self.mChangeLuck:addChild(diamondLable)
        end
    else
        --免费次数刷新
        local freeRefreshLable = ui.newLabel({
            text        = string.format("#fbfe00"..TR("免费:").."#00FF00%d#fbfe00"..TR("次"), 
                self.mGodKissInfor.MaxFreeRefreshNum - self.mGodKissInfor.TotalAlterCount),
            size        = 24,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        freeRefreshLable:setPosition(cc.p(self.mBgSize.width / 2 - 25, self.mBgSize.height / 2 - 210))
        freeRefreshLable:setAnchorPoint(cc.p(0, 0.5))
        self.mChangeLuck:addChild(freeRefreshLable)
    end

    local bgSprite = cc.Sprite:create("xyzy_10.png")
    bgSprite:setPosition(cc.p(750, 30))
    self.mChangeLuck:addChild(bgSprite)

    local warningLable = ui.newLabel({
        text        = string.format("#fbfe00"..TR("许愿免费次数用完消耗").."{%s}#00FF00X%d#fbfe00"..TR("或者").."{%s}#00FF00X%d",
            getDaibiImage(self.mGoodforRose[1], self.mGoodforRose[2]), tonumber(self.mGoodforRose[3]),
            getDaibiImage(refreshCost.resourcetypeSub, refreshCost.modelId), refreshCost.count),
        size        = 24,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    warningLable:setPosition(cc.p(self.mBgSize.width / 2 + 120, self.mBgSize.height / 2 - 290))
    self.mChangeLuck:addChild(warningLable)
end

--幸运物品节点加载物品
--[[
--参数
 -count 吻的数量
-- ]]
function GoddessKissScene:createGoodsNode(count)
    --根据红唇书得到对应的积分
    local integral = 0
    if count > 0 and count < XhzwLipRelation.items_count then
        integral = XhzwLipRelation.items[count].integral
    end
    --总积分
    self.mGoodNode:removeAllChildren()

end

--获得物品的弹出框
function GoddessKissScene:createGoodsBox()

    if self.getReward and #self.getReward > 0 then
        local messageBoxLayer = require("ProjCommon.MessageBoxLayer").new({
            bgImage           = "temp_common_056.png",
            title             = TR("获得奖励"),
            middleBtnTitle    = TR("确定"),
            middleBtnCallback = function(target)
                if self.mGodKissInfor.LipNum >= 6 then
                    self:createGoodsNode(0)
                end
                target:removeFromParent()
            end,
            DIYUiCallback     =function(sender, bgSprite, bgSize)
            end})
        messageBoxLayer:showBaseGetResource(TR("获得奖励"), self.getReward)
        self:addChild(messageBoxLayer)
    end


end
--获取校花之吻初始网络数据
function GoddessKissScene:requestIniData()
    LoadingWait:begin(self)
    HttpRequest("Xhzw","GetXhzwInfo", nil, handler(self, self.responseIniData))
end

function GoddessKissScene:responseIniData(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mGodKissInfor = {}
        -- Integral:玩家积分
        self.mGodKissInfor.Integral = event.Value.Integral
        --玩家每天的积分
        self.mGodKissInfor.DayIntegral = event.Value.PerIntegral
        -- TurnCount:当前转动次数
        self.mGodKissInfor.TurnCount = event.Value.TurnCount
        -- LipNum:当前红唇数
        self.mGodKissInfor.LipNum = event.Value.LipNum
        -- AlterCount:当前改运次数
        self.mGodKissInfor.AlterCount = event.Value.AlterCount
        -- TotalAlterCount:总共改运次数
        self.mGodKissInfor.TotalAlterCount = event.Value.TotalAlterCount
        -- MaxFreeRefreshNum:系统最大免费改运次数
        self.mGodKissInfor.MaxFreeRefreshNum = event.Value.MaxFreeRefreshNum
        -- LastRefreshTime:下次系统刷新时间
        self.mGodKissInfor.LastRefreshTime = event.Value.LastRefreshTime
        -- IfOpenRefresh:是否开启奖励列表刷新(0:未开启1:已开启)
        self.mGodKissInfor.IfOpenRefresh = event.Value.IfOpenRefresh
        --奖励刷新的次数
        self.mGodKissInfor.RewardRefreshCount = event.Value.RewardRefreshCount
        -- XhzwRewardInfo:刷新奖励列表
        --        [
        --        RewardId:奖励Id
        --        RewardResource:资源列表字符串
        --        ]
        self.mGodKissInfor.XhzwRewardInfo = event.Value.XhzwRewardInfo

        self:createPickerView()
        --刷新界面
        self:refreshUi()
        --上一天奖励未领取的提示
    end
end

--转动网络函数
function GoddessKissScene:requuestTurn()
    LoadingWait:begin(self)
    HttpRequest("Xhzw","XhzwTurn", nil, handler(self, self.reponseTurn))
--    local turnList = {}
--    for i = 1, 6 do
--        table.insert(turnList, i)
--    end
--    self.mSliderView:setTurnList(turnList)
--    -- LipNum:当前红唇数
--    self.mGodKissInfor.LipNum = 6
--    self.mSliderView:setNextKissCount(6)
--    --开始转动老虎机
--    self.mSliderView:begainMove()
--    self:createAnimation1()
end

function GoddessKissScene:reponseTurn(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        -- 刷新货币显示
        self.mBgLayer:refreshPlayerAttrs()
        -- Integral:玩家总积分
        self.mGodKissInfor.Integral = event.Value.Integral
        --玩家每天的积分
        self.mGodKissInfor.DayIntegral = event.Value.PerIntegral
        -- TurnCount:当前转动次数
        self.mGodKissInfor.TurnCount = event.Value.TurnCount
        -- 获得的奖励
        if event.Value.BaseGetGameResourceList and #event.Value.BaseGetGameResourceList > 0 then
            self.getReward = event.Value.BaseGetGameResourceList
        else
            self.getReward = nil
        end

        --设置老虎机的状态
        self.mSliderView:setNextKissCount(event.Value.LipNum)
        -- LipNum:当前红唇数
        self.mGodKissInfor.LipNum = event.Value.LipNum
        --开始转动老虎机
        self.mSliderView:start()
        --播放按钮动画
        self:createAnimation1()
    end
end

--改运网络函数

function GoddessKissScene:requestChangeLuck()
    self.mChangeLuckButton:setTouchEnabled(false)
    if self.mGodKissInfor.LipNum >= 6 then
        LoadingWait:begin(self)
        HttpRequest("Xhzw","XhzwAlterLuckLock", {}, function(event)
            LoadingWait:ends()
            if event and event.Status ==0 then
                self:applyLuckLockValue(event.Value)
                self:applyLuckLockValue(event.Value)
                self:createAnimation2()
                self.mSliderView:reSetKiss()
            else
                self.mChangeLuckButton:setTouchEnabled(true)
            end
        end)

        return
    end

    local type = 1
    if self.mGodKissInfor.MaxFreeRefreshNum - self.mGodKissInfor.TotalAlterCount <= 0 then
        if NetworkResData:getGoodsCountByModelId(tonumber(self.mGoodforRose[2])) <=0 then
            type = 3
        else
            type = 2
        end
    end

    LoadingWait:begin(self)
    HttpRequest("Xhzw","XhzwAlterLuck", {type}, handler(self, self.reponseChangeLuck))
end

function GoddessKissScene:reponseChangeLuck(event)
    LoadingWait:ends()
    self.mChangeLuckButton:setTouchEnabled(true)
    if event and event.Status == 0 then
        -- 刷新货币显示
        self.mBgLayer:refreshPlayerAttrs()
        -- Integral:玩家积分
        self.mGodKissInfor.Integral = event.Value.Integral
        --玩家每天的积分
        self.mGodKissInfor.DayIntegral = event.Value.PerIntegral
        -- AlterCount:当前改运次数
        self.mGodKissInfor.AlterCount = event.Value.AlterCount
        -- TotalAlterCount:总共改运次数
        self.mGodKissInfor.TotalAlterCount = event.Value.TotalAlterCount
        -- 获得的奖励
        if event.Value.BaseGetGameResourceList  then
            self.getReward = event.Value.BaseGetGameResourceList
        else
            self.getReward = nil
        end
        --设置老虎机的状态
        self.mSliderView:setNextKissCount(event.Value.LipNum)-- - self.mGodKissInfor.LipNum)
        -- LipNum:当前红唇数
        self.mGodKissInfor.LipNum = event.Value.LipNum
--        self.bgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond})
        self.mSliderView:setCallBack(handler(self, self.refreshUi))
        --开始转动老虎机
        self.mSliderView:start()
    end
end

function GoddessKissScene:requestOnekeyChangeLuck( ... )
    LoadingWait:begin(self)
    HttpRequest("Xhzw","XhzwAlterLuckForOneKey", {}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            -- 刷新货币显示
            self.mBgLayer:refreshPlayerAttrs()

            -- Integral:玩家积分
            self.mGodKissInfor.Integral = response.Value.Integral
            --玩家每天的积分
            self.mGodKissInfor.DayIntegral = response.Value.PerIntegral
            -- AlterCount:当前改运次数
            self.mGodKissInfor.AlterCount = response.Value.AlterCount
            -- TotalAlterCount:总共改运次数
            self.mGodKissInfor.TotalAlterCount = response.Value.TotalAlterCount
            -- 获得的奖励
            if response.Value.BaseGetGameResourceList  then
                self.getReward = response.Value.BaseGetGameResourceList
            else
                self.getReward = nil
            end
            
            --设置老虎机的状态
            self.mSliderView:setNextKissCount(response.Value.LipNum)-- self.mGodKissInfor.LipNum)
            -- LipNum:当前红唇数
            self.mGodKissInfor.LipNum = response.Value.LipNum

            self.mSliderView:setCallBack(handler(self, self.refreshUi))
            --开始转动老虎机
            self.mSliderView:start()
        end
    end)
end

function GoddessKissScene:changeValue()
    self.mGodKissInfor.IfOpenRefresh = 1
end



-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function GoddessKissScene:executeGuide()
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
        if eventId == 238 then  -- 箭头指向抽取礼物按钮
            if self.mTurnButton and not tolua.isnull(self.mTurnButton) then
                createGuideLayer(eventId)
                return
            end
        elseif eventId == 239 -- 无箭头提示
                or eventId == 240 then-- 箭头指向“领取奖励”按钮。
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
function GoddessKissScene:getGuideCrystalRect(eventId)
    if eventId == 238 then -- 箭头指向抽取礼物按钮
        return getControlWorldSpaceRect(self.mTurnButton)
    elseif eventId == 239 then -- 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 240 then-- 箭头指向“领取奖励”按钮。
        return getControlWorldSpaceRect(self.mGetRewardButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GoddessKissScene:getClickRect(eventId)
    if eventId == 238 then -- 箭头指向抽取礼物按钮
        return getControlWorldSpaceRect(self.mTurnButton)
    elseif eventId == 239 then -- 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 240 then-- 箭头指向“领取奖励”按钮。
        return getControlWorldSpaceRect(self.mGetRewardButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GoddessKissScene:nextStep(eventId, guideId)
    if eventId == 238  -- 箭头指向抽取礼物按钮
            or eventId == 239 -- 无箭头提示
            or eventId == 240 then-- 箭头指向“领取奖励”按钮。
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return GoddessKissScene
