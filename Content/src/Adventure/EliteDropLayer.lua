--[[
文件名：EliteDropLayer.lua
描述：战役产出预览页
创建人：shuaixitao
创建时间：2014.04.10
-- ]]


--local MessageBoxLayer = require("ProjCommon.MessageBoxLayer")

local EliteDropLayer = class("EliteDropLayer", function()
return require("Common.ModalColorLayer").new({
bgImage = "c_36.png",
title = TR("副本预览"),
})
end)

function EliteDropLayer:ctor(battleInfo, eliteData, fightCallback)
    self.mBattleInfo = battleInfo
    self.mCurElite = eliteData
    self.mFightCallback = fightCallback
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mDrawBoxCallback = cbDrawBox

    self:registerScriptHandler(function(event)
    if "enter" == event then
    elseif "exit" == event then
elseif "enterTransitionFinish" == event then
self:onEnterTransitionFinish()
elseif "exitTransitionStart" == event then
end
end)

local titleImg = cc.Sprite:create("c_72.png")
titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 575))
self.mParentLayer:addChild(titleImg)

local titleBkgImg = cc.Sprite:create("c_20.png")
titleBkgImg:setPosition(cc.p(130, 8))
titleImg:addChild(titleBkgImg)
end

function EliteDropLayer:onEnterTransitionFinish()
    --战胜奖励
    require("Config.ElitebattleNodeModel")

    local baseDrop = ElitebattleNodeModel.items[self.mCurElite.NodeModelId]
    local rewardStr = string.format(TR("战胜获得") .. "  {%s} %d         {%s}%d",
    GetPlayerAttrImage(ResourcetypeSub.eHeroExp),baseDrop.dropHeroExp,
    GetPlayerAttrImage(ResourcetypeSub.eGold), baseDrop.dropGold)

    local rewardLabel = ui.newLabel({
    text = rewardStr,
    size = 25,
    x = 1061 / 2,
    y = 480,
    font = _FONT_DEFAULT,
    color = ColorList.ccBlack,
    --outlineColor = ColorList.ccWhite,
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(rewardLabel)

    local listViewBkg = cc.Sprite:create("zy_22.jpg")
    listViewBkg:setPosition(cc.p(self.mParentSize.width * 0.5, 285))
    self.mParentLayer:addChild(listViewBkg)

    local upLineImg = cc.Sprite:create("c_38.png")
    upLineImg:setPosition(cc.p(self.mParentSize.width * 0.5, 428))
    self.mParentLayer:addChild(upLineImg)

    local downLineImg = cc.Sprite:create("c_38.png")
    downLineImg:setPosition(cc.p(self.mParentSize.width * 0.5, 141))
    self.mParentLayer:addChild(downLineImg)

    self.mBtnChallenge = ui.newButton({
    normalImage = "c_7.png",
    text = TR("战斗"),
    fontSize = 28,
    position = cc.p(self.mParentSize.width * 0.5, 90),
    textColor = ColorList.ccWhite,
    --outlineColor = cc.c3b(0,0,0),
    clickAction = function()
    --- 新手引导逻辑
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
        if eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
            self:nextStep(eventId, otherGuideId)
        end
    end
    --- 新手引导逻辑结束
    if self.mBattleInfo.FightCount + (self.mBattleInfo.BuyCount - self.mBattleInfo.ConsumeBuyCount)  <= 0 then
        local resource = AnalysisStrResList(ElitebattleConfig.items[1].addFightNumUseResource)
        local resCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
        if resCount <= 0 then
            ui.showFlashView({parent = self, image = nil, text = TR("今日挑战次数已用完!")})
            return
        end
    end
    local bagSpace = checkBagSpace({switchType = 1,
    callback = function()
    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eElite), "CCtransitionCrossFade",0.1)
end
})
if not bagSpace or bagSpace == false then
    return
end

--检测玩家的体力是否足够
if NetworkResData:getPlayerInfo().VIT < ElitebattleConfig.items[1].fightVITSuccessful then
    --玩家体力不足
    showStaOrVitNotEnough(ResourcetypeSub.eVIT)
    return
end

self.mFightCallback()
self:removeFromParent()
end
})
self.mParentLayer:addChild(self.mBtnChallenge)


--创建花费的耐力
local vitLabel = ui.newLabel({
text = TR("体力:") .. ElitebattleConfig.items[1].fightVITSuccessful,
color = ColorList.ccBlack,
})
vitLabel:setPosition(cc.p(self.mParentSize.width * 0.65, 90))
self.mParentLayer:addChild(vitLabel)



--- 初始化掉落预览
self:initDropGoods()

self:createTableView()

-- 执行该页面当前的新手引导
self:executeGuide()
end

function EliteDropLayer:initDropGoods()
    require("Config.ElitebattleNodeDropRelation")
    self.mDropGoodsList = {}
    local heroList = {}
    local equipList = {}
    local goodsList = {}

    local dropGoodsList = {}
    for i = 1, table.maxn(ElitebattleNodeDropRelation.items) do
        local v = ElitebattleNodeDropRelation.items[i]
        if v.nodeModelID == self.mCurElite.NodeModelId then
            v.quality = GetResourceQuality(v.typeID, v.modelID) or 1
            table.insert(dropGoodsList, v)
        end
    end
    for i =  1,  table.maxn(dropGoodsList) do
        local v = dropGoodsList[i]
        if v.typeID == ResourcetypeSub.eHero or v.typeID == ResourcetypeSub.eHeroDebris then
            table.insert(heroList, v)
        elseif ResourceSubIsEquip(v.typeID) or v.typeID == ResourcetypeSub.eEquipmentDebris then
        table.insert(equipList, v)
    else
    table.insert(goodsList, v)
end
end
table.sort(heroList,  function(item1, item2) return item1.quality > item2.quality end)
table.sort(equipList, function(item1, item2) return item1.quality > item2.quality end)
table.sort(goodsList, function(item1, item2) return item1.quality > item2.quality end)

for i = 1, table.maxn(equipList) do
    table.insert(self.mDropGoodsList,equipList[i])
end
for i = 1, table.maxn(heroList) do
    table.insert(self.mDropGoodsList,heroList[i])
end
for i = 1, table.maxn(goodsList) do
    local v = goodsList[i]
    if v.typeID == ResourcetypeSub.eDiamond then -- 把钻石显示放置到首位
        table.insert(self.mDropGoodsList,1, goodsList[i])
    else
    table.insert(self.mDropGoodsList,goodsList[i])
end
end
end

-- TableView使用实例
function EliteDropLayer:createTableView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction   horizontal    vertical
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(920, 281))
    self.mListView:setPosition(cc.p(72, 144))
    self.mParentLayer:addChild(self.mListView)

    for i = 1, math.ceil(table.maxn(self.mDropGoodsList) / 5) do
        local custom_item = ccui.Layout:create()
        custom_item:setContentSize(cc.size(920, 281/2))
        for k = 1, 5 do
            local index = 5 * (i - 1) + k
            if index <= table.maxn(self.mDropGoodsList) then
                local item  = self.mDropGoodsList[index]
                local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = false,
                --nameOutlineColor = ColorList.ccOutline
                })
                tempCard:setPosition(cc.p(145 + ((k - 1) * 170), 90))
                tempCard:setCardData({modelId = item.modelID, resourceTypeSub = item.typeID, num = item.num, cardShowAttrs = {
                CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName
                }})
                custom_item:addChild(tempCard)
            end
        end
        self.mListView:addChild(custom_item)
    end
    self.mListView:setItemsMargin(1.5)

    local tempSprite = cc.Sprite:create("c_35.png")
    tempSprite:setPosition(cc.p(self.mParentSize.width * 0.5, 140))
    self.mParentLayer:addChild(tempSprite)
end

function EliteDropLayer:updateBattleInfo(info)
    self.mBattleInfo.FightCount  = info.FightCount
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function EliteDropLayer:executeGuide()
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
    if eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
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
function EliteDropLayer:getGuideCrystalRect(eventId)
    if eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
        return getControlWorldSpaceRect(self.mBtnChallenge)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function EliteDropLayer:getClickRect(eventId)
    if eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
        return getControlWorldSpaceRect(self.mBtnChallenge)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function EliteDropLayer:nextStep(eventId, guideId)
    if eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return EliteDropLayer
