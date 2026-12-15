--[[
    文件名：FightBalanceLayer
	描述：PVP战斗结算
	创建人：黄涛（大）
	创建时间：2014.12.01
-- ]]


local FightBalanceLayer = class("FightBalanceLayer", function(params)

    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = params.fightValue.IsWinFight == 1 and "zdjs_5.png" or "zdjs_6.png",
        closeBtnImage = ""
    }))
end)
--[[
--参数params
  {
   type:类型 BattleType ={
        eGrab,        夺宝
        eArena,       决斗
        eWrestle,     斗舞大会
        eGGZJ,        勇闯金库
        eCrossServer  跨服战
        eGodDomain    神域
        eUncharted    秘境
        eUnchartedTerritory 秘境领土 
    }
    enemyName:敌方名字
    enemyFap:敌方战斗力
    enemyId:敌方ID
    fifhtValue:战斗数据
    debrisModelId:碎片ID(夺宝中使用)
    buttonFunc:按钮回调函数（夺宝里面在抢一次）
    callBackFunc:关闭当前界面的回调函数
    zhanji: {win = 0, lose = 0} 战绩(跨服战)
  }

-- ]]
local  FightData = { }
function FightBalanceLayer:ctor(params)
    local function onNodeEvent(event)
        if "exit" == event then
            self:onExit()
        end
    end
    self:registerScriptHandler(onNodeEvent)

    FightData                   = params
    self.mReplayParams          = params
    self.mType                  = params.type
    self.mEnemyName             = params.enemyName
    self.mEnemyFap              = params.enemyFap
    self.mEnemyId               = params.enemyId
    self.mEnemyZone             = params.enemyZone
    self.mFightValue            = params.fightValue

    self.mButtonFunc            = params.buttonFunc
    self.mCallBackFunc          = params.callBackFunc

    self.mTreasureDebrisModelId = params.debrisModelId
    self.mSpriteList            = {}

    local getGold       = 0  --金币
    local getEXP        = 0   --经验
    local pvpCoin       = 0  --声望(决斗)
    local bossCoin      = 0  --积分(斗舞大会)
    local GDDHCoin      = 0  --功勋(斗舞大会)

    local xuanzhang     = 0   --勋章（跨服战）
    local shengDian     = params.shengdian or 0    -- 胜点 (跨服战)
    local score         = params.score or 0        -- 积分 (万古会)

    self.mZhanji = params and params.zhanji or {win = 0, lose = 0}   --战绩(跨服战)

    if self.mType == BattleType.eWrestle then
        bossCoin = self.mFightValue.AddIntegral
    end

    for i , v1 in pairs(self.mFightValue.BaseGetGameResourceList or {}) do
        for j, v2 in pairs(v1.PlayerAttr or {}) do
            if v2.ResourceTypeSub == ResourcetypeSub.eGold then
                getGold = getGold+ v2.Num
            elseif v2.ResourceTypeSub == ResourcetypeSub.eEXP then
                getEXP  = getEXP + v2.Num
            elseif v2.ResourceTypeSub == ResourcetypeSub.ePVPCoin then
                pvpCoin = pvpCoin + v2.Num
            elseif v2.ResourceTypeSub == ResourcetypeSub.eGDDHCoin then
                GDDHCoin = GDDHCoin + v2.Num
            end
        end

        --跨服战里面存在道具
        for j, v2 in pairs(v1.Goods or {}) do
            if v2.ResourceTypeSub == ResourcetypeSub.eFunctionProps then
                xuanzhang = xuanzhang + v2.Num
            end
        end
    end

    --斗武大会里面，当积分达到指定值的时候
    if  self.mType == BattleType.eWrestle then
        if self.mFightValue.IntegralRewardIdList and self.mFightValue.IntegralRewardIdList[1] then
            local temp = self.mFightValue.IntegralRewardIdList[1]
            local tempReward = splitStrBySep(GddhAttackRewardRelation.items[temp].reward, "||")
            local reward = splitStrBySep(tempReward[1], ",")
            getGold = getGold - reward[3] * NetworkResData:getPlayerInfo(false).Lv
        end
    end

    local tempList = {
        {
            value = getGold,
            type  = ResourcetypeSub.eGold,
        },
        {
            value = getEXP,
            type  = ResourcetypeSub.eEXP,
        },
        {
            value = pvpCoin,
            type  = ResourcetypeSub.ePVPCoin,
        },
        {
            value = bossCoin,
            type  = ResourcetypeSub.eBossCoin,
        },
        {
            value = GDDHCoin,
            type  = ResourcetypeSub.eGDDHCoin,
        },
        {
            value   = xuanzhang,
            type    = ResourcetypeSub.eFunctionProps,
            modelId = 16050062
        },
        {
            value = shengDian,
        },
        {
            value = score,
        },
    }
    for i ,v in pairs(tempList) do
        if i == 2 and ConfigFunc:playerIsMaxLv() == true then
        elseif tempList[i].value ~= 0 then
            if tempList[i].type then
                local tempSprite, lable = ui.createLabelWithBg({
                    bgFilename  = getDaibiImage(tempList[i].type, tempList[i].modelId),
                    labelStr    = tostring(tempList[i].value),
                    fontName    = _FONT_PANGWA,
                    fontSize    = 24,
                    color       = ColorList.ccWhite,
                    alignType   = ui.TEXT_ALIGN_LEFT,
                    offsetRate  = 1.1,
                    needShadow  = true
                })
                table.insert(self.mSpriteList, tempSprite)
            elseif self.mType == BattleType.eCrossServer then -- 胜点单独处理
                local tempLabel = ui.newLabel({
                    text        = string.format(TR("胜点: %d"), tempList[i].value),
                    size        = 24,
                    font        = _FONT_PANGWA,
                    needOutLine = true,
                })
                table.insert(self.mSpriteList, tempLabel)
            elseif self.mType == BattleType.eFairPvp then -- 积分单独处理
                local tempLabel = ui.newLabel({
                    text        = string.format(TR("积分: %d"), tempList[i].value),
                    size        = 24,
                    font        = _FONT_PANGWA,
                    needOutLine = true,
                })
                table.insert(self.mSpriteList, tempLabel)
            end
        end
    end

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    local haveGuide = (GuideMng and GuideMng:haveGuide()) or false
    self.mLastBattleStats = lastStats
    self.mSplitStats = (lastStats ~= nil) and (not haveGuide)

    if self.mFightValue.IsWinFight == 1 then
        self:winFight()
    else
        self:loseFight()
    end

    local centerIdx = (#self.mSpriteList + 1) / 2
    for i, v in pairs(self.mSpriteList) do
        local tempX
        if self.mSplitStats then
            local leftCx = self.mBgSize.width * 0.228
            local gap = (#self.mSpriteList >= 3) and 132 or 155
            tempX = leftCx + (i - centerIdx) * gap
            v:setScale(0.88)
            v:setPosition(cc.p(tempX, self.mBgSize.height * 0.545))
        else
            tempX = self.mBgSize.width * (0.5 + (i - centerIdx) * 0.2)
            v:setPosition(cc.p(tempX, self.mBgSize.height * 0.57))
        end
        self.mBgSprite:addChild(v)
    end

    -- Bảng Thống Kê Sát thương / Hồi phục / Gánh chịu 2 phe song song (Đấu Liên Server, Đấu Võ, Đấu Nội Server, Đoạt Bảo...)
    if self.mSplitStats then
        local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
            stats     = lastStats,
            allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
            enemyName = self.mEnemyName or "Đối Thủ",
            isWin     = (self.mFightValue and self.mFightValue.IsWinFight == 1),
            width     = 636,
            height    = 564,
        })
        inlineStats:setPosition(cc.p(self.mBgSize.width * 0.716, self.mBgSize.height * 0.50))
        self.mBgSprite:addChild(inlineStats, 20)
        self.mInlineStatsPanel = inlineStats
    end

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

function FightBalanceLayer:onExit()
    if self.mSoundId then
        stopEffect(self.mSoundId)
    end
    resumeGameBackgroundMusic()
end

function FightBalanceLayer:winFight()
    --播放音效
    pauseGameBackgroundMusic()
    self.mSoundId = playEffect("music_battle_win.mp3")

    local bgLayer =  self.mBgSprite
    local size = self.mBgSprite:getContentSize()
    local cx = self.mSplitStats and (size.width * 0.228) or (size.width * 0.5)
    local effScale = self.mSplitStats and 0.80 or 1.0

    local effect = ui.newEffect({
        parent     = bgLayer,
        effectName = "effect_ui_zhandoushengli",
        animation  = "xunzhuan",
        position   = cc.p(cx, self.mEnemyName and size.height * 0.76 or size.height * 0.68),
        loop       = true,
        endRelease = true,
    })
    if self.mSplitStats then effect:setScale(effScale) end

    local effect1 = ui.newEffect({
        parent = bgLayer,
        effectName       = "effect_ui_zhandoushengli",
        animation        = "zhandoushengli",
        position         = cc.p(cx, self.mEnemyName and (size.width * 0.58 + 5) or (size.width * 0.5 + 5)),
        loop             = false,
        endRelease       = false,
    })
    if self.mSplitStats then effect1:setScale(effScale) end

    self:showPlayerInfo()

    local isLootSucessLable =  ui.newLabel({
        text        = "",
        size        = self.mSplitStats and 23 or 26,
        needOutLine = true,
    })
    isLootSucessLable:setPosition(cc.p(cx, self.mSplitStats and (size.height * 0.49) or (size.height * 0.52)))
    bgLayer:addChild(isLootSucessLable)
    --
    if self.mFightValue.IsWinLootSuccess == 1 then
        local debrisTable = TreasureDebrisModel.items[self.mTreasureDebrisModelId]
        isLootSucessLable:setString(string.format(TR("成功抢到碎片%s！"), debrisTable.name))
        isLootSucessLable:setColor(cc.c3b(0x06,0xff,0x00))
    else
        isLootSucessLable:setString(TR("本次战斗没有抢到碎片！"))
        isLootSucessLable:setColor(cc.c3b(0xe7,0x13,0x12))
    end

    if self.mType ~= BattleType.eGrab then
        isLootSucessLable:setString(TR("请选择战利品！"))
        isLootSucessLable:setColor(cc.c3b(0xff,0xff,0xff))

        if self.mType == BattleType.eUncharted then
            local mapId    = self.mFightValue.MapId
            local prestige = UnchartedMapModel.items[mapId].prestige

            isLootSucessLable:setString(string.format(TR("获得威望：%d"), prestige))
            isLootSucessLable:setColor(cc.c3b(0xff,0xff,0xff))
        end
    end

    --玩家是否已经翻牌的标识
    local isGetReward = nil
    --Card
    --实际获得的东西
    local getCard
    --虚拟获得的物品
    local virtualCardList = {}
    local cardInfor = {}
    local isShowEffect = false
    local colorLv = 0

    for i , v in pairs(self.mFightValue.ChoiceGetGameResource or {}) do
        if v.IsDrop == 1 then
            cardInfor = v
            self.getGoodmodelID = v.ModelId
            local resourceTypeSub = cardInfor.ResourceTypeSub
            if ResourceSubIsEquip(resourceTypeSub) or ResourceSubIsTresureDebris(resourceTypeSub) then    -- 装备或者"宝物碎片"
                local quality = GetResourceQuality(resourceTypeSub, self.getGoodmodelID)
                if getColorLvByQuality(quality) >= 4 then
                    isShowEffect = true
                    colorLv = getColorLvByQuality(quality)
                end

                local excpetList = {
                    15040301,15040302,15040303,15040401,15040402,15040403,
                    15032301,15032302,15032303,15032401,15032402,15032403
                }

                for i ,v in pairs(excpetList) do
                    if self.getGoodmodelID == v then
                        isShowEffect = false
                        break
                    end
                end
            end
        else
            table.insert(virtualCardList, v)
        end
    end

    -- 翻牌按钮对象
    self.mCardButtonList = {}

    --显示3张卡牌 (仅当存在实际掉落且至少有2张虚拟卡时启用三选一翻牌)
    if cardInfor and cardInfor.ResourceTypeSub and #virtualCardList >= 2 then
        for i = 1, 3 do
            local pButton = ui.newButton({
                normalImage = "c_45.png",
                clickAction = function(pButton, event)
                    self.mCardButtonList[1]:setTouchEnabled(false)
                    self.mCardButtonList[2]:setTouchEnabled(false)
                    self.mCardButtonList[3]:setTouchEnabled(false)
                    self.mCardButtonList[1]:stopActionByTag(2)
                    self.mCardButtonList[2]:stopActionByTag(2)
                    self.mCardButtonList[3]:stopActionByTag(2)
                    local baseCardScale = self.mSplitStats and 0.80 or 1
                    self.mCardButtonList[1]:setScale(baseCardScale)
                    self.mCardButtonList[2]:setScale(baseCardScale)
                    self.mCardButtonList[3]:setScale(baseCardScale)
                    local camer1 = CCOrbitCamera:create(0.4, 1, 30, 0, 90, 0, 0)
                    local camer2 = CCOrbitCamera:create(0.4, 1, 30, 90, 90, 0, 0)

                    local actionArray = {}
                    table.insert(actionArray, camer1)
                    table.insert(actionArray,cc.CallFunc:create(function()
                        pButton:loadTextures("c_143.png", "c_143.png")
                        local cardNode, cardInfor =  createCardNode({resourceTypeSub = cardInfor.ResourceTypeSub, modelId = cardInfor.ModelId, num = cardInfor.Num, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true, target = self})
                        cardNode:setPosition(cc.p(pButton:getContentSize().width / 2, pButton:getContentSize().height / 2))
                        cardNode:setScaleX(-1)
                        cardInfor[CardShowAttr.eName].label:setPositionY(-22)
                        pButton:addChild(cardNode)
                    end))

                    table.insert(actionArray, cc.CallFunc:create(function()
                    --创建选中标记
                        local selectSprite = cc.Sprite:create("c_145.png")
                        pButton:addChild(selectSprite)
                        selectSprite:setPosition(cc.p(pButton:getContentSize().width / 2, pButton:getContentSize().height / 2))

                        --按钮变为常亮
                        isGetReward = true
                        if self.mType ~= BattleType.eGrab or self.getGoodmodelID ~= self.mTreasureDebrisModelId then
                            self.mReGrab:loadTextures("c_7.png", "c_7.png")
                        end
                        self.mOkBtn:loadTextures("c_7.png", "c_7.png")

                        local j = 1
                        for i, v in pairs(self.mCardButtonList) do
                            if v~= pButton then
                                v:setTouchEnabled(false)
                                local camer1 = cc.OrbitCamera:create(0.4, 1, 30, 0, 90, 0, 0)
                                local camer2 = cc.OrbitCamera:create(0.4, 1, 30, 90, 90, 0, 0)

                                local actionArray = {}
                                table.insert(actionArray, camer1)
                                table.insert(actionArray, cc.CallFunc:create(function()
                                    v:loadTextures("c_143.png", "c_143.png")
                                    local card, cardInfor = createCardNode({resourceTypeSub = virtualCardList[j].ResourceTypeSub, modelId = virtualCardList[j].ModelId, num = virtualCardList[j].Num, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName}, isTouch = true, target = self})
                                    card:setPosition(cc.p(pButton:getContentSize().width / 2, pButton:getContentSize().height / 2))
                                    card:setScaleX(-1)
                                    cardInfor[CardShowAttr.eName].label:setPositionY(-22)
                                    v:addChild(card)
                                    j = j + 1
                                end))
                                table.insert(actionArray, camer2)
                                v:runAction(cc.Sequence:create(actionArray))

                            end
                        end
                    end))
                    table.insert(actionArray, camer2)
                    if isShowEffect == true then
                        table.insert(actionArray,cc.CallFunc:create(function()
                            local layer = require("Grab.ShowEffectLayer").new(colorLv, self.getGoodmodelID)
                            self:addChild(layer)
                            layer:runAction(cc.Sequence:create({cc.DelayTime:create(1.5), cc.CallFunc:create(function()layer:removeFromParent()end)}))
                        end))
                    end
                    pButton:runAction(cc.Sequence:create(actionArray))

                    --- 新手引导逻辑
                    local otherGuideId = GuideMng:getOtherGuideId()
                    if otherGuideId then
                        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                        if eventId == 1791 then-- 箭头指向翻牌界面中的确定按钮
                            self:nextStep(eventId, otherGuideId)
                        end
                    end
                --- 新手引导逻辑结束
                end,
                position = self.mSplitStats
                    and cc.p(cx + (i - 2) * 144, size.height * 0.37)
                    or cc.p(size.width * 0.35 + (i - 1) * size.width * 0.15, size.height * 0.4),
            })
            if self.mSplitStats then pButton:setScale(0.80) end
            bgLayer:addChild(pButton)
            table.insert(self.mCardButtonList, pButton)
        end

        local cBase = self.mSplitStats and 0.80 or 1.0
        local cPeak = cBase * 1.18
        local actionArray = {}
        table.insert(actionArray, cc.ScaleTo:create(0.2, cPeak))
        table.insert(actionArray, cc.ScaleTo:create(0.2, cBase))
        table.insert(actionArray, cc.CallFunc:create(function()
            local actionArray = {}
            table.insert(actionArray, cc.ScaleTo:create(0.2, cPeak))
            table.insert(actionArray, cc.ScaleTo:create(0.2, cBase))
            table.insert(actionArray, cc.CallFunc:create(function()
                local actionArray = {}
                table.insert(actionArray, cc.ScaleTo:create(0.2, cPeak))
                table.insert(actionArray, cc.ScaleTo:create(0.2, cBase))
                table.insert(actionArray, cc.CallFunc:create(function()
                end))
                local action = self.mCardButtonList[3]:runAction(cc.Sequence:create(actionArray))
                action:setTag(2)
            end))
            table.insert(actionArray, cc.DelayTime:create(0.5))
            local action = self.mCardButtonList[2]:runAction(cc.Sequence:create(actionArray))
            action:setTag(2)
        end))
        table.insert(actionArray, cc.DelayTime:create(1.0))
        local action = self.mCardButtonList[1]:runAction(cc.RepeatForever:create(cc.Sequence:create(actionArray)))
        action:setTag(2)
    else
        isGetReward =  true
        if self.mType ~= BattleType.eUncharted then
            isLootSucessLable:setVisible(false)
        end

        if self.mType == BattleType.eCrossServer then
            local zhanji = cc.Sprite:create("kfpw_38.png")
            bgLayer:addChild(zhanji)
            zhanji:setPosition(cc.p(cx, self.mSplitStats and (size.height * 0.44) or (size.height * 0.5)))
            if self.mSplitStats then zhanji:setScale(0.84) end

            --胜 (kfpw_38.png 406x52: "KQ:" 12..68, gap 69..137, "THẮNG" 138..240, gap 241..296, "THUA" 297..381)
            local win = ui.newLabel({
                text = self.mZhanji.win,
                size = 30,
                needOutLine = true,
                font = _FONT_PANGWA,
            })
            win:setPosition(cc.p(103, 26))
            zhanji:addChild(win)

            --失败
            local lose = ui.newLabel({
                text = self.mZhanji.lose,
                size = 30,
                needOutLine = true,
                font = _FONT_PANGWA,
            })
            lose:setPosition(cc.p(268, 26))
            zhanji:addChild(lose)
        end
    end

    --按钮
    local buttons = {
        {
            normalImage = "c_84.png",
            text        = TR("再抢一次"),
            clickAction = function()
                if not isGetReward then
                    ui.showFlashView({parent = self, text = TR("请获取翻牌奖励！")})
                    return
                end
                --获得的碎片是否为抢夺目标碎片
                if self.getGoodmodelID ~= nil and self.getGoodmodelID == self.mTreasureDebrisModelId then
                    ui.showFlashView({parent = self, text = TR("你已经通过翻牌奖励获得该碎片！")})
                    return
                end
                --判断当前耐力是否足够
                if StaConfig.items[1].perUseNum > NetworkResData:getPlayerInfo().STA then
                    showStaOrVitNotEnough(ResourcetypeSub.eSTA)
                    return
                end
                --背包是否已满的判断
                if checkBagSpace({parent = self}) == false then
                    return
                end

                self.mButtonFunc(self)
            end,
            position = self.mSplitStats
                and cc.p(cx + 98, size.height * 0.22)
                or cc.p(size.width  * 0.6, size.height  * 0.25),
        },
        {
            normalImage = (self.mType == BattleType.eCrossServer 
                or self.mType == BattleType.eGodDomain
                or self.mType == BattleType.eFairPvp
                or self.mType == BattleType.eUncharted
                or self.mType == BattleType.eUnchartedTerritory) and "c_76.png" or "c_84.png",
            text        = TR("确 定"),
            clickAction = function()
                if not isGetReward then
                    ui.showFlashView({parent = self, text = TR("请获取翻牌奖励！")})
                    return
                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                if self.mType == BattleType.eArena then
                    self.mButtonFunc()
                elseif self.mType == BattleType.eGrab then
                    if self.mCallBackFunc then
                        self.mCallBackFunc()
                    end
                elseif self.mType == BattleType.eWrestle then
                    self.mButtonFunc()
                elseif self.mType == BattleType.eCrossServer then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eGodDomain then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eFairPvp then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eUncharted then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eUnchartedTerritory then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eGGZJ then
                    if self.mButtonFunc then self.mButtonFunc(self)
                    elseif self.mCallBackFunc then self.mCallBackFunc() end
                end
            end,
            position = self.mSplitStats
                and cc.p(cx - 98, size.height * 0.22)
                or cc.p(size.width  * 0.4, size.height  * 0.25),
        },
    }

    for i, var in ipairs(buttons) do
        local pButton = ui.newButton(var)
        bgLayer:addChild(pButton)

        if self.mFightValue.IsWinLootSuccess == 1 
            or self.mType == BattleType.eArena 
            or self.mType == BattleType.eWrestle 
            or self.mType == BattleType.eGGZJ 
            or self.mType == BattleType.eCrossServer 
            or self.mType == BattleType.eGodDomain 
            or self.mType == BattleType.eFairPvp 
            or self.mType == BattleType.eUncharted 
            or self.mType == BattleType.eUnchartedTerritory then
                if i == 1 then
                    pButton:setVisible(false)
                elseif i == 2 then
                    pButton:setPositionX(cx)
                end
        end

        if i == 1 then
            self.mReGrab = pButton
        end
        --- 翻牌确定按钮， 用于新手引导
        if i == 2 then
            self.mOkBtn = pButton
        end
    end
end

function FightBalanceLayer:loseFight()
    --播放音效
    pauseGameBackgroundMusic()
    self.mSoundId = playEffect("music_battle_lost.mp3")

    local bgLayer = self.mBgSprite
    local size = self.mBgSprite:getContentSize()
    local cx = self.mSplitStats and (size.width * 0.228) or (size.width * 0.5)
    local effScale = self.mSplitStats and 0.80 or 1.0

    local effect = ui.newEffect({
        parent      = bgLayer,
        effectName  = "effect_ui_zhandoushibai",
        animation   = "xuanzhuan",
        position    = cc.p(cx, self.mSplitStats and (size.height * 0.75) or (size.height * 0.72)),
        loop        = true,
    })
    if self.mSplitStats then effect:setScale(effScale) end

    local effect = ui.newEffect({
        parent      = bgLayer,
        effectName  = "effect_ui_zhandoushibai",
        animation   = "zi",
        position    = cc.p(cx, self.mSplitStats and (size.height * 0.75) or (size.height * 0.72)),
        loop        = false,
        endRelease  = false,
    })
    if self.mSplitStats then effect:setScale(effScale) end

    self:showPlayerInfo()

    --失败提示语
    local isLootSucessLable =  ui.newLabel({
        text        = "{ffffff}"..TR("胜负乃兵家常事，通过以下方式都可以提升战斗力"),
        size        = self.mSplitStats and 20 or 26,
        needOutLine = true,
    })
    isLootSucessLable:setPosition(cc.p(cx, size.height * 0.49))
    if self.mSplitStats and isLootSucessLable:getContentSize().width > 480 then
        isLootSucessLable:setScale(480 / isLootSucessLable:getContentSize().width)
    end
    bgLayer:addChild(isLootSucessLable)

    --去强化装备，强化学员，观星，占卜
    local btnY = self.mSplitStats and (size.height * 0.21) or (size.height * 0.22)
    local buttons = {
        {
            normalImage = "c_7.png",
            text        = TR("敌方阵容"),
            position    = cc.p(self.mSplitStats and (cx - 154) or (size.width * 0.3), btnY),
            clickAction = function()
            --- 查看其他玩家的阵容
                if not self.mEnemyId then
                    ui.showFlashView({parent = self, text = TR("跨服战暂未开放该功能")})
                    return
                end

                LoadingWait:begin(self)    --
                HttpRequest("Slot", "SlotFormations", {self.mEnemyId},
                    function(event)
                        LoadingWait:ends()
                        if event and event.Status == 0 then
                            local tempLayer = require("Formation.PlayerFormationLayer").new({
                                isMyself = false,        -- 是不是玩家自己
                                formationInfo = event.Value, -- 阵容信息
                                battleSkills = event.SkillInfos,     -- 上阵的主角技能
                                combatPet = event.Value.CombatPet,
                                playerLv = event.Value.PlayerInfo.Lv,           -- 玩家等级
                            })
                            cc.Director:getInstance():getRunningScene():addChild(tempLayer, 256)
                            tempLayer:setPosition(cc.p(0, 0))
                        end
                    end)
            end,
        },
        {
            normalImage = "c_7.png",
            text        = TR("重播"),
            position    = cc.p(cx, btnY),
            clickAction = function()
                local display = getBattleDisplayInfo(self.mType)
                local fightInfo = self.mFightValue.FightInfo
                local replayParams = self.mReplayParams or FightData
                cc.Director:getInstance():getRunningScene():removeAllChildren()

                require("ComBattle.BattleEntry"):startBattle({
                    data     = fightInfo,
                    skip     = display.skip,
                    tuoguan  = display.tuoguan,
                    skill    = display.skill,
                    mapId    = ConfigFunc:getBattleNodeBgList(),
                    callback = function(result)
                        local blanceLayer = require("Grab.FightBalanceLayer").new(replayParams)
                        cc.Director:getInstance():getRunningScene():addChild(blanceLayer, 256)
                    end})
            end,
        },
        {
            normalImage = "c_7.png",
            text        = TR("确定"),
            position    = cc.p(self.mSplitStats and (cx + 154) or (size.width * 0.7), btnY),
            clickAction = function()
                if self.mType == BattleType.eArena then
                    self.mButtonFunc()
                elseif self.mType == BattleType.eGrab then
                    if self.mCallBackFunc then
                        self.mCallBackFunc()
                    end
                elseif self.mType == BattleType.eWrestle then
                    self.mButtonFunc()
                elseif self.mType == BattleType.eCrossServer then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eGodDomain then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eFairPvp then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eUncharted then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eUnchartedTerritory then
                    self.mButtonFunc(self)
                elseif self.mType == BattleType.eGGZJ then
                    if self.mButtonFunc then self.mButtonFunc(self)
                    elseif self.mCallBackFunc then self.mCallBackFunc() end
                end
            end,
        },
    }

    if self.mType == BattleType.eGodDomain
        or self.mType == BattleType.eFairPvp 
        or self.mType == BattleType.eUncharted 
        or self.mType == BattleType.eUnchartedTerritory then
        local tempBtn = ui.newButton(buttons[3])
        if tempBtn then
            tempBtn:setPosition(cc.p(cx, btnY))
            if self.mSplitStats then tempBtn:setScale(0.86) end
            bgLayer:addChild(tempBtn)
        end
    else
        for i, var in ipairs(buttons) do
            local pButton = ui.newButton(var)
            if self.mSplitStats then pButton:setScale(0.82) end
            bgLayer:addChild(pButton)
        end
    end

    --- 战斗结算后的处

    -- 模块跳转按钮
    local jumpItems = {
        { -- 人物升级
            imgName = "c_119.png",
            clickAction = function()
                game.replaceScene(require("Hero.HeroListScene").new(), "CCtransitionCrossFade", 0.15)
            end
        },
        { -- 装备锻造
            imgName = "c_113.png",
            clickAction = function()
                game.replaceScene(require("Equipment.EquipmentScene").new({
                    currLayerFlag = EquipPageFlag.eEnhancePage,
                }))
            end
        },
        { -- 四魂神龛
            imgName = "c_127.png",
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeShrine)
                if not isOpen then
                   ui.showFlashView({parent = self, text = retInfo.openMessage})
                   return
                end
                game.replaceScene(require("Practice.ShrineScene").new(), "CCtransitionCrossFade", 0.15)
            end
        },
        {  -- 白灵悟道
            imgName = "c_117.png",
            clickAction = function()
            --需要判定开放等级
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
            end
        },
        { -- 猎妖
            imgName = "c_123.png",
            clickAction = function()
                ui.showFlashView({parent = self, text = TR("暂未开放"),})
            end
        },
        { -- 集魂
            imgName = "c_128.png",
            clickAction = function()
                ui.showFlashView({parent = self, text = TR("暂未开放"),})
            end
        },
    }
    local listSize = self.mSplitStats and cc.size(456, 128) or cc.size(size.width * 0.53, 140)
    local tempListView = ccui.ListView:create()
    tempListView:setDirection(ccui.ScrollViewDir.horizontal)
    tempListView:setBounceEnabled(true)
    tempListView:setItemsMargin(10)
    tempListView:setContentSize(listSize)
    tempListView:setPosition(self.mSplitStats
        and cc.p(cx - listSize.width * 0.5, size.height * 0.29)
        or cc.p(size.width * 0.235, size.height * 0.3))
    bgLayer:addChild(tempListView)
    local cellSize = self.mSplitStats and cc.size(116, listSize.height) or cc.size(140, listSize.height)
    for index = 1, #jumpItems do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cellSize)
        tempListView:pushBackCustomItem(lvItem)
        local tempItem = {}
        tempItem.normalImage = jumpItems[index].imgName
        tempItem.anchorPoint = cc.p(0.5, 0.5)
        tempItem.position = cc.p(cellSize.width / 2, cellSize.height / 2)
        tempItem.clickAction = jumpItems[index].clickAction
        local tempBtn = ui.newButton(tempItem)
        lvItem:addChild(tempBtn)
    end
end

function FightBalanceLayer:showPlayerInfo( ... )
    local cx = self.mSplitStats and (self.mBgSize.width * 0.228) or (self.mBgSize.width * 0.5)
    --VS
    local vs = cc.Sprite:create("ggzj_2.png")
    vs:setPosition(cc.p(cx, self.mBgSize.height * 0.65))
    if self.mSplitStats then vs:setScale(0.72) end
    self.mBgSprite:addChild(vs, 5)

    local infoScale = self.mSplitStats and 0.74 or 1.0
    local sideDx = 128

    if self.mEnemyName then
        -- 我方名字
        local myName = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}%s", NetworkResData:getPlayerInfo().PlayerName),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            myName:setAnchorPoint(cc.p(0.5, 0.5))
            myName:setPosition(cc.p(cx - sideDx, self.mBgSize.height * 0.665))
            myName:setScale(infoScale)
        else
            myName:setPosition(cc.p(self.mBgSize.width * 0.2 , self.mBgSize.height * 0.66))
            myName:setAnchorPoint(cc.p(0, 0.5))
        end
        self.mBgSprite:addChild(myName)

        --敌方名字
        local enemyName = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}%s", self.mEnemyName),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            enemyName:setAnchorPoint(cc.p(0.5, 0.5))
            enemyName:setPosition(cc.p(cx + sideDx, self.mBgSize.height * 0.665))
            enemyName:setScale(infoScale)
        else
            enemyName:setPosition(cc.p(self.mBgSize.width * 0.8 , self.mBgSize.height * 0.66))
            enemyName:setAnchorPoint(cc.p(1, 0.5))
        end
        self.mBgSprite:addChild(enemyName)
    end

    if self.mEnemyFap then
        --我方战斗力
        local myFAP = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}"..TR("战斗力：").."{ffffff}%d", NetworkResData:getPlayerInfo().FAP),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            myFAP:setAnchorPoint(cc.p(0.5, 0.5))
            myFAP:setPosition(cc.p(cx - sideDx, self.mBgSize.height * 0.615))
            myFAP:setScale(infoScale)
        else
            myFAP:setPosition(cc.p(self.mBgSize.width * 0.25 , self.mBgSize.height * 0.62))
            myFAP:setAnchorPoint(cc.p(0, 0.5))
        end
        self.mBgSprite:addChild(myFAP)

        --敌方战斗力
        local enemyFAP = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}"..TR("战斗力：").."{ffffff}%d", self.mEnemyFap),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            enemyFAP:setAnchorPoint(cc.p(0.5, 0.5))
            enemyFAP:setPosition(cc.p(cx + sideDx, self.mBgSize.height * 0.615))
            enemyFAP:setScale(infoScale)
        else
            enemyFAP:setPosition(cc.p(self.mBgSize.width * 0.75 , self.mBgSize.height * 0.62))
            enemyFAP:setAnchorPoint(cc.p(1, 0.5))
        end
        self.mBgSprite:addChild(enemyFAP)
    end

    if self.mEnemyZone then
        --我方战斗力
        local myZone = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}"..TR("服务器：").."{ffffff}%s", NetworkResData:getServerInfo().ServerName),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            myZone:setAnchorPoint(cc.p(0.5, 0.5))
            myZone:setPosition(cc.p(cx - sideDx, self.mBgSize.height * 0.615))
            myZone:setScale(infoScale)
        else
            myZone:setPosition(cc.p(self.mBgSize.width * 0.25 , self.mBgSize.height * 0.62))
            myZone:setAnchorPoint(cc.p(0, 0.5))
        end
        self.mBgSprite:addChild(myZone)

        --敌方战斗力
        local enemyZone = ui.createLabelWithBg({
            bgFilename  = "zdjs_11.png",
            labelStr    = string.format("{fbfe00}"..TR("服务器：").."{ffffff}%s", self.mEnemyZone),
            fontSize    = 24,
            labelWidth  = 500,
            alignType   = ui.TEXT_ALIGN_CENTER,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
        })
        if self.mSplitStats then
            enemyZone:setAnchorPoint(cc.p(0.5, 0.5))
            enemyZone:setPosition(cc.p(cx + sideDx, self.mBgSize.height * 0.615))
            enemyZone:setScale(infoScale)
        else
            enemyZone:setPosition(cc.p(self.mBgSize.width * 0.75 , self.mBgSize.height * 0.62))
            enemyZone:setAnchorPoint(cc.p(1, 0.5))
        end
        self.mBgSprite:addChild(enemyZone)
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function FightBalanceLayer:executeGuide()
    local function createGuideLayer(parent, eventId)
        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end
        self.mGuideLayer = require("Guide.GuideLayer").new({
            eventID = eventId,
            getCrystalRectCb = handler(self, self.getGuideCrystalRect),
            getClickRectCb = handler(self, self.getClickRect),
            nextStepCb = handler(self, self.nextStep),
        })
        self.mGuideLayer:setPosition(cc.p(0, 0))
        parent:addChild(self.mGuideLayer)
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 1790 then
            GuideMng:addGuideOrdinal(otherGuideId)
            eventId = 1791
        end
        if eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
                or eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
            createGuideLayer(self, eventId)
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
function FightBalanceLayer:getGuideCrystalRect(eventId)
    if eventId == 1791 then -- 箭头指向翻牌界面中的第一张牌
        if self.mCardButtonList and #self.mCardButtonList > 0 then
            return getControlWorldSpaceRect(self.mCardButtonList[#self.mCardButtonList])
        end
    elseif eventId == 1792 then -- 箭头指向翻牌界面中的确定按钮
        return getControlWorldSpaceRect(self.mOkBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function FightBalanceLayer:getClickRect(eventId)
    if eventId == 1791 then -- 箭头指向翻牌界面中的第一张牌
        if self.mCardButtonList and #self.mCardButtonList > 0 then
            return getControlWorldSpaceRect(self.mCardButtonList[#self.mCardButtonList])
        end
    elseif eventId == 1792 then -- 箭头指向翻牌界面中的确定按钮
        return getControlWorldSpaceRect(self.mOkBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function FightBalanceLayer:nextStep(eventId, guideId)
    if eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
            or eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return FightBalanceLayer
