--[[
AdventureScene.lua
描述：冒险主场景
创建人：shuaixitao
创建时间：2015.04.
-- ]]

local TAG_REA_DOT = 0x1000

--页面类型对应的按钮数据
local AdventureList = {
[1] = {type = BattleType.eNormal, text = TR("普通关卡"), pos = cc.p(60, 585),
normalImage = "an_ptgq.png", selectImage = "an_ptgq2.png"},
[2] = {type = BattleType.eElite, text = TR("精英关卡"), pos = cc.p(160, 585),
normalImage = "an_jygq.png", selectImage = "an_jygq2.png"},
[3] = {type = BattleType.eBoss, text = TR("妖王来袭"), pos = cc.p(260, 585),
normalImage = "an_ywlx.png", selectImage = "an_ywlx2.png"},
}

local AdventureScene = class("AdventureScene", function()
return ui.newScene("AdventureScene")
end)


function AdventureScene:ctor(adventureType, battleInfo, chapterInfo, nodeModelId, onCloseCallback)

    self.mAdventureType = nil
    self.mBattleInfo = battleInfo
    self.mChapterInfo = chapterInfo
    self.mJumpToNodeId = nodeModelId
    self.mOnCloseCallbakc = onCloseCallback

    self.mBtnAdventureList = {}
    self.mParentLayer = cc.Layer:create()
    self:addChild(self.mParentLayer, 10)

    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    local uiScale = (LocalData and type(LocalData.getUiIconScale) == "function") and (tonumber(LocalData:getUiIconScale()) or 1.0) or 1.0
    self.mUiScale = uiScale
    self.mHudScale = Adapter.MinScale * uiScale

    local safeCenter = Adapter.SafeCx or display.cx
    local safeTop = Adapter.SafeTop or display.height
    local safeRight = Adapter.SafeRight or display.width
    self.mTitleBkg = cc.Sprite:create("mainbg.png")
    local tbBaseX = safeCenter + (500 - (CONFIG_SCREEN_WIDTH or 1136) * 0.5) * Adapter.MinScale
    local tbBaseY = safeTop - ((CONFIG_SCREEN_HEIGHT or 640) - 590) * Adapter.MinScale
    self.mTitleBkg:setPosition(safeCenter + (tbBaseX - safeCenter) * uiScale, safeTop + (tbBaseY - safeTop) * uiScale)
    self.mTitleBkg:setScale(self.mHudScale)
    self.mParentLayer:addChild(self.mTitleBkg)

    -- 创建按钮列表
    self:createPageButton()

    local closeSize = ui.getImageSize("c_15.png")
    local btnClose = ui.newButton({
    normalImage = "c_15.png",
    position = cc.p(
        safeRight - (closeSize.width * 0.5 + 8) * self.mHudScale,
        safeTop - (closeSize.height * 0.5 + 8) * self.mHudScale
    ),
    clickAction = function()
    if onCloseCallback then
        onCloseCallback()
    else
    game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
end
end
})
btnClose:setScale(self.mHudScale)
self.mParentLayer:addChild(btnClose)
self.mCloseButton = btnClose  --  保存为成员变量是为了在按钮手机上点击返回键时退出改页面

self:registerScriptHandler(function(event)
    if event == "exit" and self.mParentLayer and not tolua.isnull(self.mParentLayer) then
        self.mParentLayer:stopAllActions()
    end
end)

self:setAdventure(adventureType)
end

function AdventureScene:onEnterTransitionFinish()
    --执行该页面当前的新手引导
    self:executeGuide()
end

--- 设置当前页面
function AdventureScene:setAdventure(adventureType)
    if self.mAdventureType == adventureType then
        for _, button in pairs(self.mBtnAdventureList) do
            if button.type == self.mAdventureType then
                button:setHighlighted(true)
            end
        end
        return
    end
    if adventureType == BattleType.eElite then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleElite)
        if not isOpen then
            ui.showFlashView({parent = self, text = retInfo.openMessage})
            return
        end
    end
    if adventureType == BattleType.eBoss then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleBoss)
        if not isOpen then
            ui.showFlashView({parent = self, text = retInfo.openMessage})
            return
        end
    end


    if adventureType == BattleType.eNightmare then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eNightmare)
        if not isOpen then
            ui.showFlashView({parent = self, text = retInfo.openMessage})
            return
        end
    end

    self.mAdventureType = adventureType
    for _, button in pairs(self.mBtnAdventureList) do
        button:setHighlighted(button.type == self.mAdventureType)
    end

    if self.mChildLayer then
        self.mTitleBkg:removeAllChildren()
        self.mChildLayer:removeFromParent()
    end

    if self.mAdventureType == BattleType.eNormal then
        self.mChildLayer = require("Adventure.BattleLayer").new(self.mTitleBkg,
        self.mParentLayer, self.mBattleInfo, self.mChapterInfo, self.mJumpToNodeId)
        self:addChild(self.mChildLayer)
    elseif self.mAdventureType == BattleType.eElite then
    self.mChildLayer = require("Adventure.EliteLayer").new(self.mTitleBkg, self.mParentLayer)
    self:addChild(self.mChildLayer)
elseif self.mAdventureType == BattleType.eBoss then
self.mChildLayer =require("Adventure.MonsterLayer").new(self.mTitleBkg, self.mParentLayer)
self:addChild(self.mChildLayer)
elseif self.mAdventureType == BattleType.eNightmare then
self.mChildLayer = require("Adventure.BattleLayer").new(self.mTitleBkg,
self.mParentLayer, self.mBattleInfo, self.mChapterInfo, self.mJumpToNodeId, true)
self:addChild(self.mChildLayer)
end

self:refreshRedDot()

if self.mParentLayer:getNumberOfRunningActions() == 0 then
    --间隔时间刷新小红点
    self.mParentLayer:runAction(cc.RepeatForever:create(
    cc.Sequence:create(
    cc.DelayTime:create(3),
    cc.CallFunc:create(function( ... )
    self:refreshRedDot()
end)
)
)
)
end
end


function AdventureScene:createPageButton()
    local adventureList = clone(AdventureList)
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eNightmare) then
        table.insert(adventureList,{
        type = BattleType.eNightmare,
        text = TR("噩梦副本"),
        pos = cc.p(360, 585),
        normalImage = "zy_44.png",
        selectImage = "zy_45.png"
        })
    end


    local uiScale = self.mUiScale or ((LocalData and type(LocalData.getUiIconScale) == "function") and (tonumber(LocalData:getUiIconScale()) or 1.0) or 1.0)
    local hudScale = self.mHudScale or (Adapter.MinScale * uiScale)
    local safeLeft = Adapter.SafeLeft or 0
    local safeTop = Adapter.SafeTop or display.height
    local designH = CONFIG_SCREEN_HEIGHT or 640
    for i = 1, table.maxn(adventureList) do
        local tmpData = adventureList[i]
        local baseX = safeLeft + tmpData.pos.x * Adapter.MinScale
        local baseY = safeTop - (designH - tmpData.pos.y) * Adapter.MinScale
        local tabPos = cc.p(safeLeft + (baseX - safeLeft) * uiScale, safeTop + (baseY - safeTop) * uiScale)
        local pButton = ui.newButton({
        normalImage = tmpData.normalImage,
        lightedImage = tmpData.selectImage,
        position = tabPos,
        clickAction = function()
        --- 新手引导逻辑
        if tmpData.type == BattleType.eElite then
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 214 then -- 箭头指向“精英关卡”页签
                    self:nextStep(eventId, otherGuideId)
                end
            end
        end
        --- 新手引导逻辑结束
        self:setAdventure(tmpData.type)
    end
    })
    pButton:setScale(hudScale)
    self.mParentLayer:addChild(pButton)
    pButton.type = tmpData.type

    if tmpData.type ~= BattleType.eNormal then
        local tempSprite, tempLabel = ui.createBubble({
        hintStr = "",
        needFlash = true,
        })
        tempSprite:setVisible(false)
        tempSprite:setTag(TAG_REA_DOT)
        tempSprite:setPosition(cc.p(80,76))
        pButton:addChild(tempSprite)
    end
    table.insert(self.mBtnAdventureList, pButton)
end
end

function AdventureScene:refreshRedDot()
    --print("AdventureScene:refreshRedDot")
    for _, v in pairs(self.mBtnAdventureList) do
        local isDotVisible = false
        local redDot = v:getChildByTag(TAG_REA_DOT)
        if redDot then
            if v.type == BattleType.eElite then
                local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleElite)
                local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eBattleElite)
                isDotVisible= isOpen and (tempCount == -1 or tempCount > 0)
            end
            if v.type == BattleType.eBoss then
                local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleBoss)
                local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eBattleBoss)
                isDotVisible = isOpen and (tempCount == -1 or tempCount > 0)

                local isOpen2 = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleBossBox)
                local tempCount2 = NetworkResData:getRedDotInfoById(ModuleSub.eBattleBossBox)
                isDotVisible = isDotVisible or (isOpen2 and (tempCount2 == -1 or tempCount2 > 0))
            end

            redDot:setVisible(isDotVisible)
        end
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function AdventureScene:correctGuideEventId()
    local function nodeIsPassed(nodeIndex)
    local tempData = self.mBattleNodeList[nodeIndex].svrData
    return tempData and tempData.Flag == NODE_PASSED
end

local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
local newEventId = eventId
if eventId == 113   -- 箭头指向第1关
    or eventId == 1132 -- 无箭头，小精灵展示
    or eventId == 114  --  箭头指向结算界面的确定按钮
    or eventId == 115 -- 箭头指向恭喜升级的确定按钮（2级）
    or eventId == 1231 -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
    or eventId == 1232 -- 箭头指向武器装备位
    or eventId == 1233 -- 箭头指向获得武器后方的穿戴按钮
    or eventId == 1234 -- 箭头指向“强化”按钮
    or eventId == 1235 -- 箭头指向下方的装备“强10次”按钮
    or eventId == 1236 then --  指头装备界面右上角的关闭按钮，返回节点选择界面
    if nodeIsPassed(1) then
        if eventId == 1236 then
            newEventId = 116
        else
        newEventId = 1231
    end
else
newEventId = 113
end
elseif eventId == 116 -- 箭头指向第2关战斗按钮
or eventId == 1161 -- 无箭头，小精灵展示
or eventId == 117 -- 箭头指向结算界面的确定按钮
or eventId == 118  -- 箭头指向恭喜升级的确定按钮（3级）
or eventId == 1237 -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
or eventId == 1238 -- 箭头指向头部装备位
or eventId == 1239 -- 箭头指向获得头部装备后方的穿戴按钮
or eventId == 1242 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
if nodeIsPassed(2) then
    if eventId == 1242 then
        newEventId = 119
    else
    newEventId = 1237
end
else
newEventId = 116
end
elseif eventId == 119       -- 箭头指向第3关战斗按钮
or eventId == 7600  --  箭头指向结算界面的确定按钮。
or eventId == 7601  --  箭头指向“锻造”快捷按钮，进入“合成”页面。
or eventId == 7602  --  箭头指向“一键放入”按钮。
or eventId == 7603  --  箭头指向“合成”按钮
or eventId == 7604  --  箭头指向弹出的确认框中的“确定”按钮
or eventId == 7605  --  箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
or eventId == 7606  --  箭头指向“一键装备”按钮
or eventId == 76061 --  箭头指向“一键强化”按钮
or eventId == 7607  then -- 箭头指向“关闭”按钮，返回战斗节点界面
if nodeIsPassed(3) then
    if eventId == 119
        or eventId == 7600
        or eventId == 7601
        or eventId == 7602
        or eventId == 7603 then
        newEventId = 7601
    else
    newEventId = 7608
end
else
newEventId = 119
end
end

if eventId ~= newEventId then
    GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, newEventId)
end
end

--- 执行该页面当前的引导步骤
function AdventureScene:executeGuide()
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
    self.mParentLayer:addChild(self.mGuideLayer)
end
end

local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)
    if eventId == 214 then -- 箭头指向“精英关卡”页签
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
function AdventureScene:getGuideCrystalRect(eventId)
    if eventId == 214 then -- 箭头指向“精英关卡”页签
        return getControlWorldSpaceRect(self.mBtnAdventureList[BattleType.eElite])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function AdventureScene:getClickRect(eventId)
    if eventId == 214 then -- 箭头指向“精英关卡”页签
        return getControlWorldSpaceRect(self.mBtnAdventureList[BattleType.eElite])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function AdventureScene:nextStep(eventId, guideId)
    if eventId == 214 then -- 箭头指向“精英关卡”页签
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return AdventureScene
