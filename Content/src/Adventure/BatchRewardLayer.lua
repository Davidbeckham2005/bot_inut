--[[
    文件名：BatchRewardLayer.lua
	描述：批量战斗奖励页面(战十次奖励页面)
	创建人：shuaixitao
	创建时间：2014.07.17
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()

local BatchRewardLayer = class("BatchRewardLayer", function()
    local layer  = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 210),
        bgImage = "c_36.png",
        closeBtnImage = "",
    }))
    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    return layer
end)

function BatchRewardLayer:ctor(reward, onClose)
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.onCloseCallback = onClose

    local titleImg = cc.Sprite:create("c_72.png")
    titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 575))
    self.mParentLayer:addChild(titleImg)

    local titleBkgImg = cc.Sprite:create("c_20.png")
    titleBkgImg:setPosition(cc.p(130, 8))
    titleImg:addChild(titleBkgImg)

    local lblLayerTitle = ui.newLabel({
        text = TR("连战战报"),
        x = 88,
        y = 15,
        font = _FONT_TITLE,
        size = 35,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    titleBkgImg:addChild(lblLayerTitle)


    self.mRewardList = clone(reward)
    dump(self.mRewardList)
    self:createListView()
end

function BatchRewardLayer:onExit()
    self:closeScheduler()
end

function BatchRewardLayer:createListView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction        vertical  horizontal
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(960, 465))
    self.mListView:setPosition(cc.p(90, 45))
    self.mParentLayer:addChild(self.mListView)

    self.mCurrentIndex = 1
    self.mListItemCount = table.maxn(self.mRewardList)
    local function onScheduler()
        if  self.mScheduleHandle then
            if (self.mCurrentIndex > self.mListItemCount) then
                self:closeScheduler()
                local lvItem = ccui.Layout:create()
                lvItem:setContentSize(cc.size(960, 90))
                local btnConfirm = ui.newButton({
                    normalImage = "c_7.png",
                    text = TR("确定"),
                    fontSize = 24,
                    position = cc.p(480, 40),
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        self:setVisible(false)
                        NetworkResData:showUpdateLayer(handler(self, self.onCloseLayer))
                    end
                })
                lvItem:addChild(btnConfirm)
                self.mListView:pushBackCustomItem(lvItem)
                self.mListView:forceDoLayout()
                self.mListView:jumpToBottom()
                return
            end
            self:refreshListView()
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 0.5, false)
end

function BatchRewardLayer:closeScheduler()
    if self.mScheduleHandle then
    	print("BatchRewardLayer:closeScheduler")
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

function BatchRewardLayer:refreshListView()

    self.mListView:removeAllChildren()
    for i = 1, self.mCurrentIndex do
        local data = self.mRewardList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(960, 172))

        local cellBkg = cc.Sprite:create("c_81.png")
        cellBkg:setPosition(cc.p(480, 70))
        lvItem:addChild(cellBkg)

        local titleBkg = cc.Sprite:create("zy_4.png")
        titleBkg:setPosition(cc.p(330, 165))
        cellBkg:addChild(titleBkg)
        local cards = {}
        for key, value in pairs(data) do
            if key == "PlayerAttr" then 
--                local textReward = string.format("第%d次战斗获得:{%s}%d  {%s}%d  {%s}%d", i,
--                    GetPlayerAttrImage(value[1].ResourceTypeSub), value[1].Num,
--                    GetPlayerAttrImage(value[2].ResourceTypeSub), value[2].Num,
--                    GetPlayerAttrImage(value[3].ResourceTypeSub), value[3].Num)
                local textReward = TR("第") .. i .. TR("次战斗获得")
                for j, v2 in pairs(value) do
                    textReward = textReward..string.format("{%s}%d  ",GetPlayerAttrImage(v2.ResourceTypeSub),v2.Num)
                end

                local label = ui.newLabel({
                    text = textReward,
                    x = 260,
                    y = 40,
                    font = _FONT_TITLE,
                    size = 22,
                    color = ColorList.ccGold,
                    needShadow = true,
                    --outlineColor = ColorList.ccOutline,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_ALIGN_CENTER,
                })
                titleBkg:addChild(label)
            else
                if key == "Goods" then
                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        local card = require("Common.CardNode").new()
                        card:setGoods({GoodsModelId = data.GoodsModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end
                end
                if key == "RebornGoods" then
                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        local card = require("Common.CardNode").new()
                        card:setRebornGoods({ModelId = data.ModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end
                end
                if key == "Hero" then
                    local heroList = {}
                    local filterHeroList = function(hero)
                        if table.maxn(heroList) == 0 then
                            hero.Num = 1
                            table.insert(heroList, hero)
                            return
                        end
                        local isFind = false
                        for _, v in pairs(heroList) do
                            if v.HeroModelId == hero.HeroModelId then
                                v.Num = v.Num + 1
                                isFind = true
                                break
                            end
                        end
                        if isFind == false then
                            hero.Num = 1
                            table.insert(heroList, hero)
                        end
                    end

                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        filterHeroList(data)
                    end
                    for k = 1, table.maxn(heroList) do
                        local data = heroList[k]
                        local card = require("Common.CardNode").new()
                        card:setHero({HeroModelId = data.HeroModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end

                end
                if key == "Equip" then
                    local equipList = {}
                    local filterEquipList = function(equip)
                        if table.maxn(equipList) == 0 then
                            equip.Num = 1
                            table.insert(equipList, equip)
                            return
                        end
                        local isFind = false
                        for _, v in pairs(equipList) do
                            if v.EquipModelId == equip.EquipModelId then
                                v.Num = v.Num + 1
                                isFind = true
                                break
                            end
                        end
                        if isFind == false then
                            equip.Num = 1
                            table.insert(equipList, equip)
                        end
                    end
                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        filterEquipList(data)
                    end
                    for k = 1, table.maxn(equipList) do
                        local data = equipList[k]
                        local card = require("Common.CardNode").new()
                        card:setEquipment({EquipModelId = data.EquipModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end
                end
                if key == "Treasure" then
                    local treasureList = {}
                    local filterTreasureList = function(treasure)
                        if table.maxn(treasureList) == 0 then
                            treasure.Num = 1
                            table.insert(treasureList, treasure)
                            return
                        end
                        local isFind = false
                        for _, v in pairs(treasureList) do
                            if v.TreasureModelId == treasure.TreasureModelId then
                                v.Num = v.Num + 1
                                isFind = true
                                break
                            end
                        end
                        if isFind == false then
                            treasure.Num = 1
                            table.insert(treasureList, treasure)
                        end
                    end
                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        filterTreasureList(data)
                    end

                    for k = 1, table.maxn(treasureList) do
                        local data = treasureList[k]
                        local card = require("Common.CardNode").new()
                        card:setTreasure({TreasureModelId = data.TreasureModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end
                end
                if key == "TreasureDebris" then
                    local treasureDebrisList = {}
                    local filterTreasureDebrisList = function(treasureDebris)
                        if table.maxn(treasureDebrisList) == 0 then
                            treasureDebris.Num = 1
                            table.insert(treasureDebrisList, treasureDebris)
                            return
                        end
                        local isFind = false
                        for _, v in pairs(treasureDebrisList) do
                            if v.TreasureDebrisModelId == treasureDebris.TreasureDebrisModelId then
                                v.Num = v.Num + 1
                                isFind = true
                                break
                            end
                        end
                        if isFind == false then
                            treasureDebris.Num = 1
                            table.insert(treasureDebrisList, treasureDebris)
                        end
                    end

                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        filterTreasureDebrisList(data)
                    end

                    for k = 1, table.maxn(treasureDebrisList) do
                        local data = treasureDebrisList[k]
                        local card = require("Common.CardNode").new()
                        card:setTreasureDebris({TreasureDebrisModelId = data.TreasureDebrisModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        table.insert(cards, card)
                    end
                end
            end
        end

        local cardCount = #cards
        if cardCount > 0 then
            local stepX = 120
            local startX = 130
            local cardScale = 1.0
            if cardCount > 7 then
                stepX = math.max(74, math.floor(760 / math.max(1, cardCount - 1)))
                startX = math.max(75, math.floor(480 - (cardCount - 1) * stepX * 0.5))
                cardScale = math.min(1.0, stepX / 115)
            end
            for idx, card in ipairs(cards) do
                if cardScale < 1.0 then
                    card:setScale(cardScale)
                end
                card:setPosition(cc.p(startX + (idx - 1) * stepX, 100))
                cellBkg:addChild(card)
            end
        else
            local label = ui.newLabel({
                text = TR("该次战斗没有掉落任何物品"),
                x = 480,
                y = 100,
                font = _FONT_TITLE,
                size = 32,
                color = ColorList.ccBlack,
                --outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER,
            })
            cellBkg:addChild(label)
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
    self.mListView:forceDoLayout()

    if self.mCurrentIndex > 2 then
        self.mListView:getInnerContainer():setPosition(cc.p(0, 10))
    end
    self.mCurrentIndex  = self.mCurrentIndex + 1
end


function BatchRewardLayer:onCloseLayer()
    if self.onCloseCallback then
        self.onCloseCallback()
    end
    self:removeFromParent()
end

return BatchRewardLayer
