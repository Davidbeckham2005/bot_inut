--[[
    文件名：InstanceWinHintLayer
	描述：  副本 战斗胜利页面
	创建人：yangke (大)
	创建时间：2015.02.10
-- ]]

local InstanceWinHintLayer = class("InstanceWinHintLayer", function(params)
    if params.IsWinFight > 0 then
        params.IsWinFight = true
    else
        params.IsWinFight = false
    end
    return require("Common.ModalColorLayer").new({
        bgImage = params.IsWinFight and "zdjs_5.png" or "zdjs_6.png",
        closeBtnImage = "",
    })
end)

--[[
-- <params>:
--  {
--      <IsWinFight>:                       战斗结果
--      <TeamInfo>:                        队伍信息
--      {
--      }
--      <RewardTeamcopyModelId>             副本ID
--      [BaseGetGameResourceList]           奖励内容
--      [closeCallBack]:                    关闭响应
--  }
-- ]]
function InstanceWinHintLayer:ctor(params)
    self.mCloseCallBack = params.closeCallBack

    local function onNodeEvent(event)
        if "enter" == event then
            if self.onEnter then
                self:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (self.onEnterTransitionFinish) then
            self:onEnterTransitionFinish()
        elseif "exit" == event then
            if self.onExit then
                self:onExit()
            end
        end
    end
    self:registerScriptHandler(onNodeEvent)

    self:createUI(params)

    pauseGameBackgroundMusic()
    if params.IsWinFight then
        self.mSoundId = playEffect("music_battle_win.mp3")
    else
        self.mSoundId = playEffect("music_battle_lost.mp3")
    end
end

function InstanceWinHintLayer:onExit()
    if self.mSoundId then
        stopEffect(self.mSoundId)
    end
    resumeGameBackgroundMusic()
end

function InstanceWinHintLayer:onEnterTransitionFinish()
    if self.mRewardsListView then
        self.mRewardsListView:startRotate()
    end
end

function InstanceWinHintLayer:createUI(params)
    self.mBgSprite:setPosition(display.cx, display.cy + 10)

    self.mBgSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
    self.mBgSprite = cc.Node:create()
    self.mBgSprite:setContentSize(self.mBgSize)
    self:addChild(self.mBgSprite)
    Adapter.AbsScale(self.mBgSprite, Adapter.MinScale, Adapter.MinScale)

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    self.mSplitStats = (lastStats ~= nil)
    local cx = self.mSplitStats and (self.mBgSize.width * 0.24) or (self.mBgSize.width / 2)
    local effScale = self.mSplitStats and 0.80 or 1.0

    if params.IsWinFight then
        local effect = ui.newEffect({
            parent = self.mBgSprite,
            effectName = "effect_ui_zhandoushengli",
            animation = "xunzhuan",
            position = cc.p(cx, self.mBgSize.height / 2 + 195),
            loop = true,
            endRelease = false
        })
        if self.mSplitStats then effect:setScale(effScale) end

        local effect2 = ui.newEffect({
            parent = self.mBgSprite,
            effectName = "effect_ui_zhandoushengli",
            animation = "zhandoushengli",
            position = cc.p(cx, self.mBgSize.height / 2 + 195),
            loop = false,
            endRelease = false,
        })
        if self.mSplitStats then effect2:setScale(effScale) end
    else
        local effect = ui.newEffect({
            parent      = self.mBgSprite,
            effectName  = "effect_ui_zhandoushibai",
            animation   = "xuanzhuan",
            position    = cc.p(cx, self.mBgSize.height / 2 + 180),
            loop        = true,
            endRelease  = false
        })
        if self.mSplitStats then effect:setScale(effScale) end

        local effect2 = ui.newEffect({
            parent      = self.mBgSprite,
            effectName  = "effect_ui_zhandoushibai",
            animation   = "zi",
            position    = cc.p(cx, self.mBgSize.height / 2 + 180),
            loop        = false,
            endRelease  = false
        })
        if self.mSplitStats then effect2:setScale(effScale) end
    end

    local baseNode = cc.Node:create()
    self.mBgSprite:addChild(baseNode)

    local vsSprite = cc.Sprite:create("zdjs_9.png")
    vsSprite:setPosition(cx, self.mBgSize.height / 2 + 95)
    if self.mSplitStats then vsSprite:setScale(0.76) end
    baseNode:addChild(vsSprite)

    local cardSc = self.mSplitStats and 0.64 or 0.8
    local posLeft = self.mSplitStats and {
        [1] = cc.p(cx - 150, self.mBgSize.height / 2 + 112),
        [2] = cc.p(cx - 66,  self.mBgSize.height / 2 + 112),
        [3] = cc.p(cx - 108, self.mBgSize.height / 2 + 30),
    } or {
        [1] = cc.p(cx - 220, self.mBgSize.height / 2 + 120),
        [2] = cc.p(cx - 100, self.mBgSize.height / 2 + 120),
        [3] = cc.p(cx - 160, self.mBgSize.height / 2 + 25),
    }
    for i, v in ipairs(params.TeamInfo or {}) do
        params.RewardTeamcopyModelId = v.NodeModelId
        local card = require("Common.CardNode").new{ isTouchEnabled = false, }
        card:setHero({
            HeroModelId = tonumber(v.HeadImageId),
        }, {CardShowAttr.eBorder, CardShowAttr.eName}, false, v.Name)
        card:setScale(cardSc)
        if posLeft[i] then card:setPosition(posLeft[i]) end
        baseNode:addChild(card)
    end

    local instanceModel = TeambattleNodeModel.items[params.RewardTeamcopyModelId] or TeambattleNodeModel.items[1111]

    local card = require("Common.CardNode").new{isTouchEnabled = false,}
    card:setHero({
        HeroModelId = tonumber(instanceModel.heroModelID),
    }, {CardShowAttr.eBorder, CardShowAttr.eName}, false, instanceModel.name)
    card:setPosition(cx + (self.mSplitStats and 115 or 160), self.mBgSize.height / 2 + 88)
    card:setScale(self.mSplitStats and 0.86 or 1.2)
    baseNode:addChild(card)

    if params.IsWinFight then
        local tipLabel = ui.newLabel{
        text    = TR("恭喜殿下,获得战利品:"),
        x       = cx,
        y       = self.mBgSize.height / 2 - 20,
        color   = ColorList.ccBlack,
        align   = ui.TEXT_ALIGN_CENTER,
        valign  = ui.TEXT_VALIGN_CENTER,
    }
    baseNode:addChild(tipLabel)
    end

    local rewardsListView, cardData = self:createRewardsList(params.BaseGetGameResourceList or {})
    rewardsListView:setAnchorPoint(cc.p(0.5, 0))
    rewardsListView:setPosition(cx, self.mBgSize.height / 2 - 100)
    if self.mSplitStats then rewardsListView:setScale(0.82) end
    self.mBgSprite:addChild(rewardsListView)
    self.mRewardsListView = rewardsListView

    self.mBtnClose = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("确定"),
        fontSize    = 30,
        position    = cc.p(cx, params.IsWinFight and (self.mBgSize.height / 2 - 230) or (self.mBgSize.height / 2 - 180)),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        clickAction = handler(self, self.onClose)
    })
    self.mBtnClose:setVisible(false)
    self.mBgSprite:addChild(self.mBtnClose)

    if self.mSplitStats then
        local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
            stats     = lastStats,
            allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
            enemyName = (instanceModel and instanceModel.name) or "BOSS Tổ Đội",
            isWin     = params.IsWinFight == true,
            width     = 616,
            height    = 548,
        })
        inlineStats:setPosition(cc.p(self.mBgSize.width * 0.725, self.mBgSize.height * 0.50))
        self.mBgSprite:addChild(inlineStats, 20)
    end
end

-- 创建奖励列表
function InstanceWinHintLayer:createRewardsList(rewards)
    local list = cc.Node:create()

    -- 单个卡牌所占宽度
    local nodeWidth = 130
    -- 卡牌数据
    local cardData = self:rewardsListToCardData(rewards)
    -- 卡牌数量
    local nodeCount = #cardData
    -- 卡牌起始坐标
    local xPos = -nodeWidth * nodeCount / 2 + (nodeWidth / 2)

    local cards = {}

    for i, v in ipairs(cardData) do
        local card = self:createRewardItem(v)
        card:setPosition(xPos, 0)
        xPos = xPos + nodeWidth

        list:addChild(card)

        table.insert(cards, card)
    end

    function list.startRotate(list)
        for i, card in ipairs(cards) do
            local act = cc.Sequence:create(cc.DelayTime:create(0.1 + 0.3 * i), cc.CallFunc:create(function()
                card:startRotate(0.6)
            end))

            card:runAction(act)
        end

        local showBtn = cc.Sequence:create(cc.DelayTime:create(#cards * 0.6), cc.CallFunc:create(function()
            self.mBtnClose:setVisible(true)
        end))
        list:runAction(showBtn)
    end

    return list, cardData
end

-- 创建每项奖励卡牌
function InstanceWinHintLayer:createRewardItem(cardData)
    local node = cc.Node:create()

    local card = createCardNode(cardData)
    card:setVisible(false)
    node:addChild(card)

    local bgSprite = cc.Sprite:create("c_45.png")
    node:addChild(bgSprite)

    function node:startRotate(delta)
        delta = delta or 0.4
        delta = delta / 2

        -- CCOrbitCamera::create 第一个参数是旋转的时间，第二个参数是起始半径，第三个参数半径差，第四个参数是起始Z角，
        -- 第五个参数是旋转Z角差，第六个参数是起始X角，最后一个参数旋转X角差，
        local camer = CCOrbitCamera:create(delta, 1, 30, 0, 90, 0, 0)
        local act = cc.Sequence:create(camer, cc.CallFunc:create(function()
            bgSprite:setVisible(false)
            card:setVisible(true)

            local camer = CCOrbitCamera:create(delta, 1, 30, -90, 90, 0, 0)
            card:runAction(camer)
        end))
        bgSprite:runAction(act)
    end

    return node
end

--
function InstanceWinHintLayer:rewardsListToCardData(baseGetResource)
    --玩家属性
    local attList = {}
    --道具
    local goodList = {}
    --碎片
    local debrisList = {}

    local goodCardInforlist = {}

    for i , v1 in pairs(baseGetResource) do
        --基础属性的显示
        if v1.PlayerAttr then
            for _, v2 in pairs(v1.PlayerAttr) do
                if not attList[v2.ResourceTypeSub] then
                    attList[v2.ResourceTypeSub] = v2.Num
                else
                    attList[v2.ResourceTypeSub] = attList[v2.ResourceTypeSub] + v2.Num
                end
            end
        end
        --获得的武将
        if v1.Hero then
            for _, v2 in pairs(v1.Hero) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eHero
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eLevel}
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得装备
        if v1.Equip then
            for _, v2 in pairs(v1.Equip) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eWeapon
                tempData.instanceData = v2
                tempData.isTouch = true
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eLevel}
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得宝物
        if v1.Treasure then
            for _, v2 in pairs(v1.Treasure) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eBook
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eLevel}
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得宝物碎片
        if v1.TreasureDebris then
            for _, v2 in pairs(v1.TreasureDebris) do
                if not debrisList[v2.TreasureDebrisModelId] then
                    local temp = {}
                    temp.Num = v2.Num
                    temp.ResourceTypeSub = v2.ResourceTypeSub
                    debrisList[v2.TreasureDebrisModelId] = temp
                else
                    debrisList[v2.TreasureDebrisModelId].Num = debrisList[v2.TreasureDebrisModelId].Num + v2.Num
                end
            end
        end
        --获得道具
        if v1.Goods then
            for j, v2 in pairs(v1.Goods) do
                if not goodList[v2.GoodsModelId] then
                    local temp = { }
                    temp.Num = v2.Num
                    temp.ResourceTypeSub = v2.ResourceTypeSub
                    goodList[v2.GoodsModelId] = temp
                else
                    goodList[v2.GoodsModelId].Num = goodList[v2.GoodsModelId].Num + v2.Num
                end
            end
        end
    end

    for i, v in pairs(attList) do
        local tempData = {
            resourceTypeSub = i,
            num     = v,
            isTouch = true,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum },
        }
        table.insert(goodCardInforlist, tempData)
    end
    for i, v in pairs(goodList) do
        local tempData = {
            resourceTypeSub = v.ResourceTypeSub,
            modelId = i,
            num     = v.Num,
            isTouch = true,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
        }
        table.insert(goodCardInforlist, tempData)
    end
    for i, v in pairs(debrisList) do
        local tempData = {
            resourceTypeSub = v.ResourceTypeSub,
            modelId = i,
            num     = v.Num,
            isTouch = true,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
        }
        table.insert(goodCardInforlist, tempData)
    end

    return goodCardInforlist
end

function InstanceWinHintLayer:onClose()
    if self.mCloseCallBack then
        self.mCloseCallBack(self)
    else
        self:removeFromParent()
    end
end

return InstanceWinHintLayer
