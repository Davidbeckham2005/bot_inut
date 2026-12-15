--[[
    文件名：GGZJWinHintLayer
	描述：  勇闯金库 => 战斗胜利提示页面
	创建人：yangke (大)
	创建时间：2014.10.20
-- ]]

local GGZJWinHintLayer = class("GGZJWinHintLayer", function()
    return require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 256 * 0.8),
        bgImage = "zdjs_5.png",
        closeBtnImage = "",
    })
end)
local cache = require("Common.PlayerCacheData")
--[[
-- <params>:
--  {
--      <response>:             战斗结束请求的结果
--      <leftInfo>:
--      {
--          <name>
--          <FAP>
--      }
--      <rightInfo>:
--      {
--          <name>
--          <FAP>
--      }
--      [closeCallBack]:        关闭响应
--  }
-- ]]
function GGZJWinHintLayer:ctor(params)
    self.mResponse      = params.response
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
    self.mSoundId = playEffect("music_battle_win.mp3")
end

function GGZJWinHintLayer:onExit()
    if self.mSoundId then
        stopEffect(self.mSoundId)
    end
    resumeGameBackgroundMusic()
end

function GGZJWinHintLayer:createUI(params)
    self.mBgSprite:setPosition(display.cx, display.cy + 10)

    self.mBgSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
    self.mBgSprite = cc.Node:create()
    self.mBgSprite:setContentSize(self.mBgSize)
    self:addChild(self.mBgSprite)
    Adapter.AbsScale(self.mBgSprite, Adapter.MinScale, Adapter.MinScale)

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    self.mSplitStats = (lastStats ~= nil)
    local cx = self.mSplitStats and (self.mBgSize.width * 0.24) or (self.mBgSize.width / 2)
    local leftScale = self.mSplitStats and 0.80 or 1.0
    local vsOffX = self.mSplitStats and 120 or 215
    local fapOffX = self.mSplitStats and 112 or 190

    local effect = ui.newEffect({
        parent = self.mBgSprite,
        effectName = "effect_ui_zhandoushengli",
        animation = "xunzhuan",
        position = cc.p(cx, self.mBgSize.height / 2 + 195),
        loop = true,
        endRelease = false
    })
    if self.mSplitStats then effect:setScale(leftScale) end

    local effect2 = ui.newEffect({
        parent = self.mBgSprite,
        effectName = "effect_ui_zhandoushengli",
        animation = "zhandoushengli",
        position = cc.p(cx, self.mBgSize.height / 2 + 195),
        loop = false,
        endRelease = false,
    })
    if self.mSplitStats then effect2:setScale(leftScale) end

    -- "vs"
    local vsSprite = cc.Sprite:create("zdjs_9.png")
    vsSprite:setPosition(cx, self.mBgSize.height / 2 + 100)
    if self.mSplitStats then vsSprite:setScale(0.75) end
    self.mBgSprite:addChild(vsSprite)

    local tipLabel = ui.newLabel{
        text    = TR("点击宝箱获得奖励"),
        x       = cx,
        y       = self.mBgSize.height / 2 + 20,
        color   = ColorList.ccBlack,
    }
    self.mBgSprite:addChild(tipLabel)

    --  左边玩家名称
    local leftNameLabel = ui.createLabelWithBg{
        bgFilename = "zdjs_11.png",
        labelStr = string.format("%s%s", ColorList.gold, params.leftInfo.name),
        fontSize = self.mSplitStats and 20 or 24,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_LEFT,
        offset = self.mSplitStats and 18 or 30,
    }
    leftNameLabel:setPosition(cx - vsOffX, self.mBgSize.height / 2 + 120)
    if self.mSplitStats then leftNameLabel:setScale(0.76) end
    self.mBgSprite:addChild(leftNameLabel)
    -- 左边玩家战力
    local leftFAPLabel = ui.createLabelWithBg{
        bgFilename = "zdjs_11.png",
        labelStr = string.format(TR("%s战斗力:%s%s"), ColorList.gold, ColorList.white, params.leftInfo.FAP),
        fontSize = self.mSplitStats and 19 or 24,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_LEFT,
        offset = self.mSplitStats and 18 or 30,
    }
    leftFAPLabel:setPosition(cx - fapOffX, self.mBgSize.height / 2 + 80)
    if self.mSplitStats then leftFAPLabel:setScale(0.76) end
    self.mBgSprite:addChild(leftFAPLabel)

    --  右边玩家名称
    local rightNameLabel = ui.createLabelWithBg{
        bgFilename = "zdjs_11.png",
        labelStr = string.format("%s%s", ColorList.gold, params.rightInfo.name),
        fontSize = self.mSplitStats and 20 or 24,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_RIGHT,
        offset = self.mSplitStats and -18 or -30,
    }
    rightNameLabel:setPosition(cx + vsOffX, self.mBgSize.height / 2 + 120)
    if self.mSplitStats then rightNameLabel:setScale(0.76) end
    self.mBgSprite:addChild(rightNameLabel)
    -- 右边玩家战力
    local rightFAPLabel = ui.createLabelWithBg{
        bgFilename = "zdjs_11.png",
        labelStr = string.format(TR("%s战斗力:%s%s"), ColorList.gold, ColorList.white, params.rightInfo.FAP),
        fontSize = self.mSplitStats and 19 or 24,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_RIGHT,
        offset = self.mSplitStats and -18 or -30,
    }
    rightFAPLabel:setPosition(cx + fapOffX, self.mBgSize.height / 2 + 80)
    if self.mSplitStats then rightFAPLabel:setScale(0.76) end
    self.mBgSprite:addChild(rightFAPLabel)

    -- 宝箱
    self.mBtnBox = ui.newButton{
        normalImage = "ggzj_14.png",
        position    = cc.p(cx, self.mBgSize.height / 2 - 100),
        clickAction = function(btn)
            self.mBtnBox:stopAllActions()
            self.mBtnBox:setVisible(false)

            playEffect("sound_kaibaoxiang.mp3")
            local node = cc.Node:create()
            self.mBgSprite:addChild(node)
            local effect = ui.newEffect({
                parent      = node,
                effectName  = "effect_ui_kaibaoxiang",
                position    = cc.p(cx, self.mBgSize.height / 2 - 100),
                loop        = false,
                endRelease  = false,
                endListener = function(effect)
                    -- 金币特效
                    local golds = require("GGZJ.GoldSpray").new{
                        imageFile = "c_178.png",
                        duration  = 1.5,
                    }
                    golds:setPosition(cx + 10, self.mBgSize.height / 2 - 80)
                    self.mBgSprite:addChild(golds)

                    local scheduler = cc.Director:getInstance():getScheduler()
                    btn.scheduleHandle = scheduler:scheduleScriptFunc(function ()
                        node:setVisible(false)
                        local list = self:createRewardsList(self.mResponse.Value.BaseGetGameResourceList)
                        list:setPosition(cx, self.mBgSize.height / 2 - 90)
                        if self.mSplitStats then list:setScale(0.84) end
                        self.mBgSprite:addChild(list)
                        list:startScale()

                        scheduler:unscheduleScriptEntry(btn.scheduleHandle)
                    end, 1.5, false)
                end,
            })
        end
    }
    self.mBgSprite:addChild(self.mBtnBox)

    -- 宝箱动画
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
        cc.DelayTime:create(0.8))

    self.mBtnBox:runAction(cc.RepeatForever:create(act))

    self.mBtnClose = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("确定"),
        fontSize    = 30,
        position    = cc.p(cx, self.mBgSize.height / 2 - 230),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        clickAction = handler(self, self.onClose)
    })
    self.mBtnClose:setVisible(false)
    self.mBgSprite:addChild(self.mBtnClose)

    if self.mSplitStats then
        local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
            stats     = lastStats,
            allyName  = (params.leftInfo and params.leftInfo.name) or "Phe Ta",
            enemyName = (params.rightInfo and params.rightInfo.name) or "Đối Thủ",
            isWin     = true,
            width     = 616,
            height    = 548,
        })
        inlineStats:setPosition(cc.p(self.mBgSize.width * 0.725, self.mBgSize.height * 0.50))
        self.mBgSprite:addChild(inlineStats, 20)
    end

    --自动战斗时自动领取宝箱
    if cache:get("GGZJAutoFlag") then
        self.mBtnBox:setTouchEnabled(false)
        self.mBtnClose:setTouchEnabled(false)
        schedule(self.mBtnBox, function()
            self.mBtnBox:stopAllActions()
            self.mBtnBox.mClickAction(self.mBtnBox)
        end, 0.5)
    end

end

-- 创建奖励列表
function GGZJWinHintLayer:createRewardsList(rewards)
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

    local function do_action( func , delta)
        for i, card in ipairs(cards) do
            if func == "startScale" then
                card.bgSprite:setVisible(false)
            end
            local act = cc.Sequence:create(cc.DelayTime:create(delta * i), cc.CallFunc:create(function()
                card[func](card, delta)
            end))

            card:runAction(act)
        end

        local showBtn = cc.Sequence:create(cc.DelayTime:create(#cards * delta), cc.CallFunc:create(function()
            self.mBtnClose:setVisible(true)
             --自动战斗时自动点击确定
            if cache:get("GGZJAutoFlag") then 
                schedule(self.mBtnClose, function()
                    self.mBtnClose:stopAllActions()
                    self.mBtnClose.mClickAction()
                end, 0.5)
            end
        end))
        list:runAction(showBtn)
    end

    function list.startRotate(list, ...)
        do_action("startRotate", 0.5)
    end

    function list.startScale( list , ...)
        do_action("startScale", 0.3)
    end

    return list
end

-- 创建每项奖励卡牌
function GGZJWinHintLayer:createRewardItem(cardData)
    local node = cc.Node:create()

    local card = createCardNode(cardData)
    card:setVisible(false)
    node:addChild(card)

    if cardData.name then
        card:setCardName(cardData.name, 11)
    end

    local bgSprite = cc.Sprite:create("c_45.png")
    node.bgSprite = bgSprite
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

    function node:startScale(delta)
        card:setScale(1.5)
        card:setVisible(true)

        local scaleAction = cc.Sequence:create(
            cc.ScaleTo:create(delta * 0.8, 0.8),
            cc.ScaleTo:create(delta * 0.2, 1.0) )

        print(delta * 0.8)

        card:runAction(scaleAction)
    end

    return node
end

--
function GGZJWinHintLayer:rewardsListToCardData(baseGetResource)
    --玩家属性
    local attList = {}
    --道具
    local goodList = {}
    --碎片
    local debrisList = {}

    local goodCardInforlist = {}

    for i , v1 in pairs(baseGetResource) do
        --获得的武将
        if v1.Hero then
            for _, v2 in pairs(v1.Hero) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eHero
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, }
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
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, }
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得宝物
        if v1.Treasure then
            for _, v2 in pairs(v1.Treasure) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eBook
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, }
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

        if v1.WarfarespiritInfo then
            for _, v2 in pairs(v1.WarfarespiritInfo) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eWarfareSpirit
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, }
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end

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

    for i, v in pairs(attList) do
        if i == ResourcetypeSub.eGold then
            require("Config.VipModel")
            local vipLv = NetworkResData:getPlayerInfo().Vip
            local model = VipModel.items[vipLv]
            if model and model.ggzjMutipleR then
                local default = math.floor(v * 100 / model.ggzjMutipleR)
                local addition = v - default

                table.insert(goodCardInforlist, {
                    resourceTypeSub = i,
                    num             = default,
                    isTouch         = true,
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum },
                })

                if addition > 0 then
                    local text
                    if vipLv >= SUPER_VIP_LEVEL then
                        text = string.format(TR("超级会员%s加成%s%%"), vipLv - SUPER_VIP_LEVEL + 1, model.ggzjMutipleR - 100)
                    else
                        text = string.format(TR("会员%s加成%s%%"), vipLv, model.ggzjMutipleR - 100)
                    end

                    table.insert(goodCardInforlist, {
                        resourceTypeSub = i,
                        num             = addition,
                        isTouch         = true,
                        name            = text,
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum },
                    })
                end
            else
                local tempData = {
                    resourceTypeSub = i,
                    num     = v,
                    isTouch = true,
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum },
                }
                table.insert(goodCardInforlist, tempData)
            end
        else
            local tempData = {
                resourceTypeSub = i,
                num     = v,
                isTouch = true,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum },
            }
            table.insert(goodCardInforlist, tempData)
        end
    end

    return goodCardInforlist
end

function GGZJWinHintLayer:onClose()
    if self.mCloseCallBack then
        self.mCloseCallBack(self)
    else
        self:removeFromParent()
    end
end

return GGZJWinHintLayer
