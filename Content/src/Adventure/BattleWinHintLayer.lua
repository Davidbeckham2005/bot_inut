--[[
    文件名：BattleWinHintLayer.lua
	描述：战斗胜利结算页面
	创建人：shuaixitao
	创建时间：2014.07.08
-- ]]
local CardNode = require("Common.CardNode")

local function CalcUpdataLvExp()
    require("Config.PlayerLvRelation")
    local function calcExpTotalForLv(lv)
        local n = tonumber(lv) or 0
        local item = n > 0 and PlayerLvRelation.items[n] or nil
        if item and item.EXPTotal ~= nil then return item.EXPTotal end
        if n >= 120 then
            local k = n - 120
            return 750104864 + 26489904 * k + 235728 * k * (k + 1)
        end
        return nil
    end
    local surplusExp = 0
    local player = NetworkResData:getPlayerInfo() or {}
    local pLv = tonumber(player.Lv) or 1
    local exp = calcExpTotalForLv(pLv)
    local nextLvExp = calcExpTotalForLv(pLv + 1)
    if not exp or not nextLvExp then return 0, 100 end
    if pLv == 1 then
        surplusExp = player.EXP or 0
    else
        surplusExp = (player.EXP or 0) - exp
    end
    return surplusExp, math.max(1, nextLvExp - exp)
end

local function getStarCountName(starCount)
    if starCount == 1 then
        return "yixing"
    elseif starCount == 2 then
        return "erxing"
    elseif starCount == 3 then
        return "sanxing"
    end
end

local BattleWinHintLayer = class("BattleWinHintLayer", function()
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "zdjs_5.png",
        closeBtnImage = "",
    })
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

--@ isShowFirstBox:是否显示开宝箱方式显示掉落
--@ starCount :当为神秘宝藏的时候：该字段表示造成的伤害
function BattleWinHintLayer:ctor(response, starCount, onCloseCallback, battleType, isShowFirstBox, newChapter)
    self.mGoodsList         = {}
    self.mGood              = 0
    self.mExp               = 0
    self.mHeroExp           = 0
    self.mParentLayer       = self
    self.mNewChapter        = newChapter
    self.mOnCloseCallback   = onCloseCallback
    self.mBattleType        = battleType
    self.mBossInfo          = response.BossInfo
    self.mShowFirstBox      = isShowFirstBox
    self.mResponse          = response

    self:initRewardList(response)

    local haveGuide = GuideMng:haveGuide()
    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    self.mLastBattleStats = lastStats
    self.mSplitStats = (lastStats ~= nil) and (not haveGuide)

    local leftCenterX = self.mSplitStats and 275 or (1136 / 2)
    local closeBtnPosX = leftCenterX
    local effectPosY = self.mSplitStats and 465 or 440
    local effectScale = self.mSplitStats and (0.86 * (Adapter.SafeMinScale or Adapter.MinScale)) or Adapter.MinScale

    local effect = ui.newEffect({
        parent      = self.mParentLayer,
        effectName  = "effect_ui_zhandoushengli",
        animation   = "xunzhuan",
        position    = Adapter.SafePos(leftCenterX, effectPosY),
        loop        = true,
        endRelease  = false
    })
    effect:setScale(effectScale)

    if self.mBattleType == BattleType.eBoss or self.mBattleType == BattleType.eXSBZ then
        local textSprite = cc.Sprite:create("zdjs_1.png")
        textSprite:setPosition(cc.p(0, 0))
        effect:addChild(textSprite)

        self:createBossView(starCount)
        if self.mBattleType == BattleType.eBoss and self.mBtnInviteFriend then
            closeBtnPosX = self.mSplitStats and 365 or 680
        end
        effect:setPositionY(Adapter.AutoPosY(490))
    elseif self.mBattleType == BattleType.eGuildBoss then
        self:createGuildBossView()

        local textSprite = cc.Sprite:create("zdjs_1.png")
        textSprite:setPosition(cc.p(0, 0))
        effect:addChild(textSprite)
        effect:setPositionY(Adapter.AutoPosY(490))
    elseif self.mBattleType == BattleType.eGuildFB then
        self:createGuildFBView()

        local textSprite = cc.Sprite:create("zdjs_1.png")
        textSprite:setPosition(cc.p(0, 0))
        effect:addChild(textSprite)
        effect:setPositionY(Adapter.AutoPosY(490))
    else
        local effect2 = ui.newEffect({
            parent = self.mParentLayer,
            effectName = "effect_ui_zhandoushengli",
            animation = "zhandoushengli",
            position = Adapter.AutoPos(leftCenterX, effectPosY),
            loop = false,
            endRelease = false,
            completeListener = function()
                if starCount > 0 then
                    if  self.mBattleType == BattleType.eNightmare then
                        local nmBaseX = self.mSplitStats and 160 or 400
                        for i = 1, starCount do
                            self:runAction(cc.Sequence:create({cc.DelayTime:create(0.3 * (i -1)), cc.CallFunc:create(function()
                                local effect3 = ui.newEffect({
                                    parent = self.mParentLayer,
                                    effectName = "effect_ui_zhandoushengli",
                                    speed = 1.0,
                                    animation = "yixing",
                                    position = cc.p(Adapter.AutoPosX(nmBaseX + i * 50), Adapter.AutoPosY(self.mSplitStats and 500 or 490)),
                                    loop = false,
                                    endRelease = false,
                                    startListener =  function()
                                        playEffect("sound_xingxing.mp3")
                                    end
                                })
                                effect3:setScale(effectScale)
                              end)
                            }))
                        end
                    else
                        local effect3 = ui.newEffect({
                            parent = self.mParentLayer,
                            effectName = "effect_ui_zhandoushengli",
                            speed = 1.0,
                            animation = getStarCountName(starCount),
                            position = Adapter.AutoPos(leftCenterX, self.mSplitStats and 500 or 490),
                            loop = false,
                            endRelease = false,
                            startListener =  function()
                                playEffect("sound_xingxing.mp3")
                            end
                        })
                        effect3:setScale(effectScale)
                    end
                end
            end
        })
        effect2:setScale(effectScale)
        if self.mBattleType == BattleType.eXZYY then
            self.mXzyyData =  isShowFirstBox
            self.mShowFirstBox = false
            self:createXzyyInfor()
        else
            --- 添加数值奖励信息，包含经验，钱币，将魂
            self:addReceiptInfo({coin = self.mGood, exp = self.mExp, heroExp = self.mHeroExp})
            --- 添加当前等级，和经验值进度显示
            self:addCurExpProg()
        end
    end

    local btTip = TR("关闭")
    if self.mBattleType == BattleType.eNormal
        and require("Adventure.AutoAdventure"):isAutoAdventure()
        and not haveGuide then
        closeBtnPosX = self.mSplitStats and 195 or 475
        btTip = TR("结束挂机")
    end

    self.mCloseBtn = ui.newButton({
        normalImage     = "c_7.png",
        text            =  btTip,
        fontSize        = 26,
        position        = Adapter.SafePos(closeBtnPosX, 75),
        textColor       = ColorList.ccWhite,
        outlineColor    = ColorList.ccOutline,
        clickAction     = handler(self, self.onBtnCloseClicked)
    })
    self.mCloseBtn:setVisible(false)
    self.mCloseBtn:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(self.mCloseBtn)

    if self.mBattleType ~= BattleType.eNightmare then
        self.btnAutoFight = ui.newButton({
            normalImage     = "c_7.png",
            text            =  TR("继续挂机"),
            fontSize        = 26,
            position        = Adapter.SafePos(self.mSplitStats and 365 or 655, 75),
            textColor       = ColorList.ccWhite,
            outlineColor    = ColorList.ccOutline,
            clickAction     = function()
                require("Adventure.AutoAdventure"):setNightmare(self.mBattleType == BattleType.eNightmare)
                require("Adventure.AutoAdventure"):runAutoFight()
            end
        })
        self.btnAutoFight:setVisible(false)
        self.btnAutoFight:setScale(Adapter.MinScale)
        self.mParentLayer:addChild(self.btnAutoFight)
    end

    -- 添加获取的战利品(道具)显示
    self:addPropsListView()

    -- Bảng Thống Kê Sát thương / Hồi phục / Gánh chịu ở nửa phải cho MỌI loại trận đấu
    if lastStats and not haveGuide then
        if self.mSplitStats then
            local enemyLabel = "Đội Địch"
            if self.mBattleType == BattleType.eBoss or self.mBattleType == BattleType.eGuildBoss or self.mBattleType == BattleType.eXSBZ then
                enemyLabel = "Yêu Vương"
            elseif self.mBattleType == BattleType.eGuildFB then
                enemyLabel = "Phó Bản Bang"
            end
            local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
                stats     = lastStats,
                allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
                enemyName = enemyLabel,
                isWin     = true,
                width     = 626,
                height    = 544,
            })
            inlineStats:setPosition(Adapter.SafePos(816, 326))
            inlineStats:setScale((Adapter.fitSafeScale and Adapter.fitSafeScale(626, 544)) or Adapter.MinScale)
            self.mParentLayer:addChild(inlineStats, 15)
            self.mInlineStatsPanel = inlineStats
        else
            local statsBtn = ui.newButton({
                normalImage  = "c_8.png",
                text         = "Thống kê",
                fontSize     = 22,
                textColor    = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position     = Adapter.AutoPos(1005, 560),
                clickAction  = function()
                    local running = cc.Director:getInstance():getRunningScene()
                    local layer = require("ComBattle.BattleStatsLayer").new({
                        stats     = lastStats,
                        allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
                        enemyName = "Đội Địch",
                        isWin     = true,
                    })
                    if running then
                        running:addChild(layer, 500)
                    else
                        self.mParentLayer:addChild(layer, 500)
                    end
                end,
            })
            statsBtn:setScale(Adapter.MinScale)
            self.mParentLayer:addChild(statsBtn, 20)
            self.mStatsBtn = statsBtn
        end
    end

    -- 执行该页面当前的新手引导
    self:executeGuide()

    pauseGameBackgroundMusic()
    self.mSoundId = playEffect("music_battle_win.mp3")
    print("mSoundId =", self.mSoundId)
end

function BattleWinHintLayer:createBossView( starCount )
    local cx = self.mSplitStats and 275 or (1136 / 2)
    local lblHint = ui.newLabel({
        text        = self.mBattleType == BattleType.eBoss and TR("本次挑战对妖王造成的伤害:") or TR("本次挑战对妖王造成的伤害:"),
        x           = Adapter.SafePosX(cx),
        y           = self.mBattleType == BattleType.eBoss and Adapter.AutoPosY(433) or Adapter.AutoPosY(410),
        size        = self.mSplitStats and 22 or (self.mBattleType == BattleType.eBoss and 26 or 30),
        font        = _FONT_TITLE,
        color       = ColorList.ccWhite,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    lblHint:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblHint)

    local lblDamage = ui.newLabel({
        text        = self.mBattleType == BattleType.eBoss and tostring(self.mResponse.Value.HurtValue) or starCount,
        x           = Adapter.SafePosX(cx),
        y           = self.mBattleType == BattleType.eBoss and Adapter.AutoPosY(393) or Adapter.AutoPosY(350),
        size        = 28,
        font        = _FONT_TITLE,
        color       = ColorList.ccGreen,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    lblDamage:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblDamage)

    if self.mBattleType == BattleType.eBoss then
        local lblJiFen = ui.newLabel({
            text        = string.format(TR("获得积分:{06FF00}%d"), self.mResponse.Value.SingleJiFen) ,
            x           = Adapter.SafePosX(cx),
            y           = Adapter.AutoPosY(360),
            size        = 23,
            font        = _FONT_TITLE,
            color       = ColorList.ccWhite,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = ui.TEXT_ALIGN_CENTER,
        })
        lblJiFen:setScale(Adapter.MinScale)
        self.mParentLayer:addChild(lblJiFen)

        local playerInfo = NetworkResData:getPlayerInfo()
        if playerInfo.PlayerId == self.mBossInfo.playerId and self.mResponse.Value.BossExist then
            self.mBtnInviteFriend = ui.newButton({
                normalImage = "c_7.png",
                text        = TR("全服邀战"),
                fontSize    = 23,
                position    = Adapter.SafePos(self.mSplitStats and 185 or 460, 75),
                clickAction = function()
                    self:requestFriendHelp()
                end
            })
            self.mBtnInviteFriend:setScale(Adapter.MinScale)
            self.mParentLayer:addChild(self.mBtnInviteFriend)
        end
        --- 添加当前等级，和经验值进度显示
        self:addCurExpProg()
    end
end

function BattleWinHintLayer:createGuildBossView( ... )
    local cx = self.mSplitStats and 275 or (1136 / 2)
    local lblHint = ui.newLabel({
        text         = TR("本次挑战对妖王造成的伤害:"),
        x            = Adapter.SafePosX(cx),
        y            = Adapter.AutoPosY(410),
        size         = self.mSplitStats and 22 or 30,
        font         = _FONT_TITLE,
        color        = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needOutLine  = true,
        align        = ui.TEXT_ALIGN_CENTER,
        valign       = ui.TEXT_ALIGN_CENTER,
    })
    lblHint:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblHint)

    local lblDamage = ui.newLabel({
        text         = tostring(self.mResponse.Value.HurtValue or self.mResponse.Value.Damage or 0),
        x            = Adapter.SafePosX(cx),
        y            = Adapter.AutoPosY(350),
        size         = 28,
        font         = _FONT_TITLE,
        color        = ColorList.ccGreen,
        outlineColor = ColorList.ccOutline,
        needOutLine  = true,
        align        = ui.TEXT_ALIGN_CENTER,
        valign       = ui.TEXT_ALIGN_CENTER,
    })
    lblDamage:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblDamage)
end

function BattleWinHintLayer:createGuildFBView( ... )
    local cx = self.mSplitStats and 275 or (1136 / 2)
    local lblHint = ui.newLabel({
        text        = TR("本次挑战造成的伤害:"),
        x           = Adapter.SafePosX(cx),
        y           = Adapter.AutoPosY(433),
        size        = self.mSplitStats and 22 or 26,
        font        = _FONT_TITLE,
        color       = ColorList.ccWhite,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    lblHint:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblHint)

    local lblDamage = ui.newLabel({
        text        = tostring(self.mResponse.Value.HurtValue or self.mResponse.Value.Damage or 0),
        x           = Adapter.SafePosX(cx),
        y           = Adapter.AutoPosY(393),
        size        = 28,
        font        = _FONT_TITLE,
        color       = ColorList.ccGreen,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    lblDamage:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblDamage)

    local lblJiFen = ui.newLabel({
        text        = string.format(TR("获得公会积分:{06FF00}%d"), tonumber(self.mResponse.Value.Points or self.mResponse.Value.Score) or 0) ,
        x           = Adapter.SafePosX(cx),
        y           = Adapter.AutoPosY(350),
        size        = self.mSplitStats and 22 or 26,
        font        = _FONT_TITLE,
        color       = ColorList.ccWhite,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    lblJiFen:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(lblJiFen)
end

function BattleWinHintLayer:onBtnCloseClicked()
    --- 新手引导逻辑
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if ((not eventId) or eventId == 0) and otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
    end
    if eventId == 114  -- 箭头指向结算界面的确定按钮
        or eventId == 117  -- 箭头指向结算界面的确定按钮
        or eventId == 7600
        or eventId == 7609
        or eventId == 7611
        or eventId == 7614
        or eventId == 7616
        or eventId == 10213
        or eventId == 11866
        or eventId == 11868
        or eventId == 16261
        or eventId == 16263
        or eventId == 16265
        or eventId == 16267
      then -- 箭头指向结算界面的确定按钮
        self:nextStep(eventId)
        if eventId == 10213 then
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
            return
        end
    end
    --- 新手引导逻辑结束
    if self.mOnCloseCallback then
        self.mOnCloseCallback()
    end
end

function BattleWinHintLayer:onEnterTransitionFinish()
    if self.mNewChapter then
        dump("有新章节开放")
        local ret, nodeList = BattleDataCache:readBattleNodes(self.mNewChapter.ChapterModelId)
        if ret and nodeList then
            dump("从缓存中能读取到对应章节下的节点列表了")
            return
        end
        LoadingWait:begin(self)
        HttpRequest("Battle","GetNodeList", {self.mNewChapter.ChapterModelId}, handler(self, self.responseNodeList))
    end
end

function BattleWinHintLayer:responseNodeList(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value and self.mNewChapter then
        BattleDataCache:writeBattleNodes(self.mNewChapter.ChapterModelId, response.Value)
    end
end

function BattleWinHintLayer:onExit()
    if self.mSoundId then
        stopEffect(self.mSoundId)
    end
    resumeGameBackgroundMusic()
end

function BattleWinHintLayer:getCloseButton()
    return self.mCloseBtn
end

function BattleWinHintLayer:initRewardList( response )
    if not response or not response.Value or not response.Value.BaseGetGameResourceList then 
        return 
    end

    self.mRawRewards = response.Value.BaseGetGameResourceList or {}
    for k, list in pairs(response.Value.BaseGetGameResourceList[1] or {}) do
        if k == "PlayerAttr" then
            for _, v in pairs(list) do
                if v.ResourceTypeSub == ResourcetypeSub.eEXP then
                    self.mExp = v.Num
                elseif v.ResourceTypeSub == ResourcetypeSub.eGold  then
                    if  self.mBattleType == BattleType.eXSBZ then
                        v.type = "PlayerAttr"
                        v.quality = 13
                        table.insert(self.mGoodsList, v)
                    else
                        self.mGood = v.Num
                    end
                elseif v.ResourceTypeSub == ResourcetypeSub.eHeroExp then
                    self.mHeroExp = v.Num
                    v.Num = v.Num
                    v.quality = 17
                    v.propsModelId = 0
                    v.ResourceTypeSub = ResourcetypeSub.eHeroExp
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub == ResourcetypeSub.eDiamond then
                    v.type = "PlayerAttr"
                    v.quality = 18
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub ==  ResourcetypeSub.eMerit then
                    v.type = "PlayerAttr"
                    v.quality = 18
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub ==  ResourcetypeSub.eHeroCoin and self.mBattleType == BattleType.eXSBZ then
                    v.type = "PlayerAttr"
                    v.quality = 18
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub == ResourcetypeSub.ePetEXP then
                    v.type = "PlayerAttr"
                    v.quality = 13
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub == ResourcetypeSub.ePetCoin then
                    v.type = "PlayerAttr"
                    v.quality = 13
                    table.insert(self.mGoodsList, v)
                elseif v.ResourceTypeSub == ResourcetypeSub.eContribution then
                    v.type = "PlayerAttr"
                    v.quality = 13
                    table.insert(self.mGoodsList, v)
                end
            end
        else
            for _, v in pairs(list) do
                if k == "Hero" then
                    v.propsModelId = v.HeroModelId
                    v.quality = GetResourceQuality(ResourcetypeSub.eHero, v.HeroModelId) or 1
                elseif k == "Goods" then
                    v.propsModelId = v.GoodsModelId
                    v.quality = GetResourceQuality(v.ResourceTypeSub, v.GoodsModelId) or 1
                elseif k == "Equip" then
                    v.propsModelId = v.EquipModelId
                    v.quality = GetResourceQuality(Resourcetype.eEquipment, v.EquipModelId) or 1
                elseif k == "TreasureDebris" then
                    v.propsModelId = v.TreasureDebrisModelId
                    v.quality = GetResourceQuality(ResourcetypeSub.eBookDebris, v.TreasureDebrisModelId) or 1
                elseif k == "Treasure" then
                    v.propsModelId = v.TreasureModelId
                    v.quality = GetResourceQuality(Resourcetype.eTreasure, v.TreasureModelId) or 1
                elseif k == "NewWraith" then
                    v.propsModelId = v.NewWraithModelId
                    v.quality = GetResourceQuality(Resourcetype.eTreasure, v.NewWraithModelId) or 1
                elseif k == "Pet" then
                    v.propsModelId = v.ModelId
                    v.quality = GetResourceQuality(Resourcetype.ePet, v.ModelId) or 1
                elseif k == "RebornGoods" then
                    v.propsModelId = v.ModelId
                    v.quality = GetResourceQuality(Resourcetype.ePet, v.ModelId) or 1
                elseif k == "Zhenjue" then
                    v.propsModelId = v.ModelId
                    v.quality = GetResourceQuality(ResourcetypeSub.eNewZhenJue, v.ModelId) or 1
                end

                v.quality = v.quality or 1
                v.type = k
                table.insert(self.mGoodsList, v)
            end
        end
    end
    table.sort(self.mGoodsList, function(v1,v2)
        return v1.quality > v2.quality
    end)

    --如果是精英战役需要按照预览顺序排列掉落物品
    if self.mBattleType == BattleType.eElite then
        local heroList = {}
        local equipList = {}
        local goodsList = {}
        for i =  1,  table.maxn(self.mGoodsList) do
            local v = self.mGoodsList[i]
            if v.ResourceTypeSub == ResourcetypeSub.eHero or v.ResourceTypeSub == ResourcetypeSub.eHeroDebris then
                table.insert(heroList, v)
            elseif ResourceSubIsEquip(v.ResourceTypeSub) or v.ResourceTypeSub == ResourcetypeSub.eEquipmentDebris
                or v.type == "Equip"
                then
                table.insert(equipList, v)
            else
                table.insert(goodsList, v)
            end
        end
        table.sort(heroList,  function(item1, item2) return item1.quality > item2.quality end)
        table.sort(equipList, function(item1, item2) return item1.quality > item2.quality end)
        table.sort(goodsList, function(item1, item2) return item1.quality > item2.quality end)
        self.mGoodsList = {}
        for i = 1, table.maxn(equipList) do
            table.insert(self.mGoodsList,equipList[i])
        end
        for i = 1, table.maxn(heroList) do
            table.insert(self.mGoodsList,heroList[i])
        end
        for i = 1, table.maxn(goodsList) do
            table.insert(self.mGoodsList,goodsList[i])
        end
    end
end

function BattleWinHintLayer:addReceiptInfo(receipt)

    --- 将金币，经验和将魂数据重新组织，方便实现
    local imgGold = GetPlayerAttrImage(ResourcetypeSub.eGold)
    local heroExpIcon = GetPlayerAttrImage(ResourcetypeSub.eHeroExp)
    local imgExt = GetPlayerAttrImage(ResourcetypeSub.eEXP) or "c_46.png"
    local rewardData = self.mSplitStats and {
        {icon = imgGold, posX = 135, posY = 368, count = receipt.coin},
        {icon = imgExt,  posX = 315, posY = 368, count = receipt.exp},
    } or {
        {icon = imgGold, posX = 420, posY = 375, count = receipt.coin},
        {icon = imgExt,  posX = 680, posY = 375, count = receipt.exp},
        --{icon = heroExpIcon, posX = 720, posY = 375, count = receipt.heroExp},
    }
    local countOffset = self.mSplitStats and 96 or 110
    for i = 1, 2 do
        if rewardData[i].count then
            local icon = cc.Sprite:create(rewardData[i].icon)
            icon:setPosition(Adapter.SafePos(rewardData[i].posX, rewardData[i].posY))
            icon:setScale(Adapter.MinScale)
            self.mParentLayer:addChild(icon)

            local labelCount = ui.newLabel({
                text = "+"..tostring(rewardData[i].count),
                x = Adapter.SafePosX(rewardData[i].posX + countOffset),
                y = Adapter.SafePosY(rewardData[i].posY),
                size = 24,
                color = ColorList.ccBlack,
                --outlineColor = ccc3(0,0,0),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
                dimensions = cc.size(135, 31)
            })
            labelCount:setScale(Adapter.MinScale)
            self.mParentLayer:addChild(labelCount)
        end
    end
end

--- 添加当前等级，和经验值进度显示
function BattleWinHintLayer:addCurExpProg()
    --- 显示当前等级
    local level = NetworkResData:getPlayerInfo().Lv
    local expY = self.mSplitStats and 594 or 320
    local lvX = self.mSplitStats and 40 or 300
    local labelCount = ui.newLabel({
        text = TR("等级.")..tostring(level),
        x = Adapter.SafePosX(lvX),
        y = Adapter.SafePosY(expY),
        size = self.mSplitStats and 21 or 23,
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    if self.mSplitStats then
        labelCount:setAnchorPoint(cc.p(0, 0.5))
    end
    labelCount:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(labelCount)

    ---计算当前等级下的剩余经验，以及升级到下一级需要的经验
    local exp, maxExp = CalcUpdataLvExp()
    self.mExp = self.mExp and self.mExp or 0
    local curExp = exp - self.mExp > 0 and exp - self.mExp or 0
     --如果有升级经验也需要从0开始
    curExp = NetworkResData:lvIsUpdate() and 0 or curExp
    self.mProgressBar = require("Common.ProgressBar").new({
        bgImage = "zdjs_12.png",
        barImage = "zdjs_13.png",
        currValue = curExp,
        maxValue= maxExp,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccBlack
    })
    if self.mSplitStats then
        self.mProgressBar:setScale(0.68 * (Adapter.SafeMinScale or Adapter.MinScale))
        self.mProgressBar:setPosition(Adapter.SafePos(300, expY))
    else
        self.mProgressBar:setScale(Adapter.MinScale)
        self.mProgressBar:setPosition(Adapter.SafePos(568 + 25, expY))
    end
    self.mParentLayer:addChild(self.mProgressBar)

    --经验条需要动态
    local totalTime = 0
    local time = NetworkResData:lvIsUpdate() and exp or self.mExp
    time = time > 50 and 2 or 1
    self.mProgressBar:scheduleUpdateWithPriorityLua(function(dt)
        if totalTime == 0 then
            self.mProgressBar:doProgress(exp,time)
        end
        totalTime = totalTime + dt
        local curValue = curExp + totalTime / time * (NetworkResData:lvIsUpdate() and exp or self.mExp)
        curValue = math.floor(curValue)
        curValue = curValue > exp and exp or curValue
        self.mProgressBar.mProgressLabel:setString(curValue .. " / " .. maxExp)
        if curValue >= exp then
            self.mProgressBar.mProgressLabel:setString(exp .. " / " .. maxExp)
            self.mProgressBar:unscheduleUpdate()
        end
    end,0)

end

--- 添加获取的战利品(道具)显示
function BattleWinHintLayer:addPropsListView()
    local textStr = TR("恭喜殿下,获得战利品:")
    local txtSize = 26
    local txtPosY = self.mSplitStats and 305 or 270
    if table.maxn(self.mGoodsList) == 0 then
        self.mCloseBtn:setVisible(true)
        textStr =  TR("没有战利品掉落!")
        txtSize = 30
        txtPosY = self.mSplitStats and 220 or 200
    end
    local titleLabel = ui.newLabel({
        text = textStr,
        x = self.mSplitStats and Adapter.SafePosX(275) or (Adapter.SafeCx or display.cx),
        y = Adapter.SafePosY(txtPosY),
        size = txtSize,
        color = ColorList.ccBlack, --cc.c3b(0xf6, 0xf2, 0x86),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    titleLabel:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(titleLabel)

    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    if self.mListView.setScrollBarEnabled then self.mListView:setScrollBarEnabled(false) end
    self.mListView:setContentSize(Adapter.SafeSize(self.mSplitStats and 450 or 480, 128))
    self.mListView:setPosition(Adapter.SafePos(self.mSplitStats and 50 or 330, self.mSplitStats and 150 or 125))
    self.mParentLayer:addChild(self.mListView)

    local cellW = self.mSplitStats and 112 or 120
    local firstStartX = self:getFirstPositionX()
    local index = 1

    local function createDropCrad()
        local data = self.mGoodsList[index]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mSplitStats and Adapter.SafeSize(cellW, 120) or Adapter.AutoSize(cellW, 120))
        local v = {
            resourceTypeSub = data.ResourceTypeSub,
            modelId = data.propsModelId,
            num = data.Num,
            cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
            isTouch = true, --是否可点击
            target = self
        }
        local tempCard = createCardNode(v)
        tempCard:setScale(Adapter.MinScale)
        if self.mSplitStats then
            tempCard:setPosition(cc.p(Adapter.SafeWidth(firstStartX), Adapter.SafeHeight(70)))
        else
            tempCard:setPosition(Adapter.AutoPos(firstStartX, 70))
        end
        lvItem:addChild(tempCard)
        tempCard:setScale(1.5 * Adapter.MinScale)
        local scaleAction = cc.Sequence:create(cc.ScaleTo:create(1/30 * 7, 0.8 * Adapter.MinScale), cc.ScaleTo:create(1/30 * 2, 1.0 * Adapter.MinScale),
            cc.CallFunc:create(function()
                index = index + 1
                if index > table.maxn(self.mGoodsList) then
                    self.mCloseBtn:setVisible(true)
                    return
                end
                if index > 4 and not self.mLeftArrows then
                    self.mLeftArrows = cc.Sprite:create("c_59.png")
                    self.mLeftArrows:setPosition(Adapter.SafePos(self.mSplitStats and 42 or 310, self.mSplitStats and 220 or 195))
                    self.mParentLayer:addChild(self.mLeftArrows)
                end
                local stepPx = self.mSplitStats and Adapter.SafeWidth(cellW) or cellW
                self.mListView:getInnerContainer():setPosition(cc.p(-stepPx * math.max(index - 4, 0), 0))
                createDropCrad()
            end))
        tempCard:runAction(scaleAction)
        print("add index = ", index)
        self.mListView:pushBackCustomItem(lvItem)
    end
    if table.maxn(self.mGoodsList) > 0 then
        createDropCrad()
    end
end

function BattleWinHintLayer:createXzyyInfor()
    require("Config.BddClearanceModel")
    require("Config.BddNodeModel")
    local cx = self.mSplitStats and 275 or (1136 / 2)

    --标题
    local title = ui.newLabel({
        text = TR("通关评价"),
        x = Adapter.SafePosX(cx),
        y = Adapter.AutoPosY(360),
        font = _FONT_TITLE,
        size = self.mSplitStats and 26 or 30,
        color = ColorList.ccGold,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    title:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(title)


    local text = BddClearanceModel.items[BddNodeModel.items[self.mXzyyData].clearanceID].description
    local labelCount = ui.newLabel({
        text = TR("恭喜达成通关条件:") .. text,
        x = Adapter.SafePosX(cx),
        y = Adapter.AutoPosY(320),
        font = _FONT_TITLE,
        size = self.mSplitStats and 20 or 24,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    labelCount:setScale(Adapter.MinScale)
    if self.mSplitStats and labelCount:getContentSize().width > 450 then
        labelCount:setScale((450 / labelCount:getContentSize().width) * Adapter.MinScale)
    end
    self.mParentLayer:addChild(labelCount)

end

function BattleWinHintLayer:getFirstPositionX()
    local half = self.mSplitStats and 56 or 60
    local x = half
    local dropsCount = table.maxn(self.mGoodsList)
    if dropsCount < 4 then
        x = half * (5 - dropsCount)
    end
    return x
end

function BattleWinHintLayer:setAutoFight(isAuto)
    if isAuto then
        self.mCloseBtn:setTitleText(TR("结束挂机"))
        self.mCloseBtn:setPositionX(Adapter.SafePosX(self.mSplitStats and 195 or 475))
        if self.btnAutoFight then
            self.btnAutoFight:setVisible(true)
        end
    else
        self.mCloseBtn:setTitleText(TR("关闭"))
        self.mCloseBtn:setPositionX(Adapter.SafePosX(self.mSplitStats and 275 or 568))
        if self.btnAutoFight then
            self.btnAutoFight:setVisible(false)
        end
    end
end

function BattleWinHintLayer:requestFriendHelp()
    LoadingWait:begin(self)
    self.mBtnInviteFriend:setTouchEnabled(false)
    HttpRequest("BossBattle", "FriendHelp", {self.mBossInfo.Id}, handler(self, self.responseFriendHelp))
end

function BattleWinHintLayer:responseFriendHelp(response)
    LoadingWait:ends()
    if response.Status == 0 then
        ui.showFlashView({parent = self, image = nil, text = TR("全服邀战消息发送成功"), callback = self.mOnCloseCallback})
    else
        self.mBtnInviteFriend:setTouchEnabled(true)
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function BattleWinHintLayer:executeGuide()
    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if (not eventId) or eventId == 0 then
        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        if otherGuideId then
            eventId = GuideMng:getGuideEventID(otherGuideId)
        end
    end
    print("eventId:", eventId)
    if eventId == 1132 -- 无箭头，小精灵展示
            or eventId == 1161 -- 无箭头，小精灵展示
            or eventId == 114  -- 箭头指向结算界面的确定按钮
            or eventId == 117  -- 箭头指向结算界面的确定按钮
            or eventId == 7600
            or eventId == 7609
            or eventId == 7611
            or eventId == 7614
            or eventId == 7616
            or eventId == 10213
            or eventId == 11866
            or eventId == 11868
            or eventId == 16261
            or eventId == 16263
            or eventId == 16265
            or eventId == 16267
          then -- 箭头指向结算界面的确定按钮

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

        return
    end

    if GuideMng:haveNewModuleOpen() then
        if require("Adventure.AutoAdventure"):isAutoAdventure() then
            self:onBtnCloseClicked()
        end
        return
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
function BattleWinHintLayer:getGuideCrystalRect(eventId)
    if eventId == 1132 -- 无箭头，小精灵展示
            or eventId == 1161 then -- 无箭头，小精灵展示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 114  -- 箭头指向结算界面的确定按钮
            or eventId == 117  -- 箭头指向结算界面的确定按钮
            or eventId == 7600
            or eventId == 7609
            or eventId == 7611
            or eventId == 7614
            or eventId == 7616
            or eventId == 10213
            or eventId == 11866
            or eventId == 11868
            or eventId == 16261
            or eventId == 16263
            or eventId == 16265
            or eventId == 16267
          then -- 箭头指向结算界面的确定按钮
        return cc.rect(0, 0, display.width, display.height)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleWinHintLayer:getClickRect(eventId)
    if eventId == 1132 -- 无箭头，小精灵展示
            or eventId == 1161 then -- 无箭头，小精灵展示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 114  -- 箭头指向结算界面的确定按钮
            or eventId == 117  -- 箭头指向结算界面的确定按钮
            or eventId == 7600 -- 箭头指向结算界面的确定按钮
            or eventId == 7609
            or eventId == 7611
            or eventId == 7614
            or eventId == 7616
            or eventId == 10213
            or eventId == 11866
            or eventId == 11868
            or eventId == 16261
            or eventId == 16263
            or eventId == 16265
            or eventId == 16267
          then
        return getControlWorldSpaceRect(self.mCloseBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleWinHintLayer:nextStep(eventId)
    local eid = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if eid == eventId then
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    elseif ((not eid) or eid == 0) and otherGuideId then
        eid = GuideMng:getGuideEventID(otherGuideId)
        if eid == eventId then
            GuideMng:addGuideOrdinal(otherGuideId)
        end
    end

    self:executeGuide()
end

return BattleWinHintLayer
