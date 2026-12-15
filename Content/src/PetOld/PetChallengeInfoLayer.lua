--[[
    文件名：PetChallengeInfoLayer.lua
    描述： 封印之洞挑战信息界面
    创建人：yejiyun
    创建时间：2016.6.20
-- ]]

local PetChallengeInfoLayer = class("PetChallengeInfoLayer", function(params)
	local layer
    layer = require("Common.ModalColorLayer").new({
        bgImage = "cw_13.jpg",
        closeBtnImage = "c_15.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.ePetCoin},
        returnAction = function()
            layer:removeFromParent()
        end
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

function PetChallengeInfoLayer:ctor(params)
    self.mParams = params
	self:createUI()
    self:requestInfo()
end

function PetChallengeInfoLayer:onExit()

end

function PetChallengeInfoLayer:onEnterTransitionFinish()

end


--加载数据
function PetChallengeInfoLayer:loadData(data)
    --关卡信息
    self.mNodeModel = {}
    for i,v in pairs(PetoutNodeModel.items) do
        self.mNodeModel[v.nodeID] = clone(v)
    end
    --战胜奖励数据
    self.mRewardData = {}
    local strRes = AnalysisStrResList(self.mNodeModel[self.mParams.curNodeId].victoryReward)
    for i , v in ipairs(strRes) do
        self.mRewardData[#self.mRewardData + 1] = v
    end
    strRes = AnalysisStrResList(self.mNodeModel[self.mParams.curNodeId].fightReward)
    for i , v in ipairs(strRes) do
        self.mRewardData[#self.mRewardData + 1] = v
    end
    --挑战需要行动力
    self.mChanllengeNeedPower = PetoutConfig.items[PetoutConfig.items_count].stepUse
    --挑战需要耐力
    self.mChanllengeNeedEndurance = PetoutConfig.items[PetoutConfig.items_count].needSTA
    self.mServerData = data
    self.mSlotFormationInfo = data.SlotFormationInfo
    self.mFashionModelId = data.FashionModelId
    self.mName = data.Name
    self.mFap = data.FAP
    self.mPVPInterLv = data.PVPInterLv
    self.mServerName = data.ServerName
    self.mLv = data.Lv
    self.mHeroModelId = data.HeroModelId
    self.mPetId = data.PetId
end


--创建界面
function PetChallengeInfoLayer:createUI()
    --等级名字背景
    local baseInfoSprite = ui.newSprite("cw_15.png")
    baseInfoSprite:setPosition(cc.p(250, 570))
    self.mBgSprite:addChild(baseInfoSprite)
    --等级名字
    local baseInfoLabel = ui.newLabel{
        text = TR(""),
        size = 20,
        needOutLine = true,
        color = ColorList.ccGold,
        font = _FONT_DEFAULT,
    }
    baseInfoLabel:setPosition(cc.p(baseInfoSprite:getContentSize().width / 2, baseInfoSprite:getContentSize().height / 2))
    baseInfoSprite:addChild(baseInfoLabel)
    self.mBaseInfoLabel = baseInfoLabel
    --主角模型
    local card = require("Common.CardNode").new()
    card:setPosition(cc.p(250, 370))
    self.mBgSprite:addChild(card)
    self.mMainHeroCard = card
    --布阵
    local formationBtn = ui.newButton({
        normalImage = "cw_14.png",
        position = cc.p(240, 100),
        clickAction = function()
            local tempLayer = require("Formation.EmbattleLayer").new()
            tempLayer:setPosition(cc.p(0, 0))
            self:addChild(tempLayer)
        end
    })
    self.mBgSprite:addChild(formationBtn)
    self:createInfo()
end

--创建详细信息
function PetChallengeInfoLayer:createInfo()
     local infoSize = cc.size(600, 560)
    --详细信息背景
    local infoBgSprite = ui.newScale9Sprite("xshd_3.png")
    infoBgSprite:setContentSize(infoSize)
    infoBgSprite:setPosition(cc.p(810, self.mBgSize.height / 2 - 20))
    self.mBgSprite:addChild(infoBgSprite)
    --等级
    local levelLabel = ui.newLabel{
        text = TR("{06FF00}"),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    levelLabel:setAnchorPoint(cc.p(0, 0.5))
    levelLabel:setPosition(cc.p(70, infoSize.height - 30))
    infoBgSprite:addChild(levelLabel)
    self.mLevelLabel = levelLabel
    --战力
    local powerLabel = ui.newLabel{
        text = TR("{06FF00}"),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    powerLabel:setAnchorPoint(cc.p(0, 0.5))
    powerLabel:setPosition(cc.p(300, infoSize.height - 30))
    infoBgSprite:addChild(powerLabel)
    self.mPowerLabel = powerLabel
    --名字
    local nameLabel = ui.newLabel{
        text = TR("{06FF00}"),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    nameLabel:setPosition(cc.p(70, infoSize.height - 75))
    infoBgSprite:addChild(nameLabel)
    self.mNameLabel = nameLabel
    --分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(infoSize.width - 40, 4)
    lineSprite:align(display.CENTER_BOTTOM, infoSize.width / 2, infoSize.height - 100)
    infoBgSprite:addChild(lineSprite)
    --战胜奖励
    local rewardTitleBgSprite= cc.Sprite:create("c_20.png")
    rewardTitleBgSprite:setAnchorPoint(cc.p(0.5, 1))
    rewardTitleBgSprite:setPosition(cc.p(infoSize.width / 2, infoSize.height - 110))
    infoBgSprite:addChild(rewardTitleBgSprite)
    local rewardTitleLabel = ui.newLabel({
        text = TR("战胜奖励"),
        size = 20,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    rewardTitleLabel:setPosition(cc.p(rewardTitleBgSprite:getContentSize().width / 2 , rewardTitleBgSprite:getContentSize().height / 2))
    rewardTitleBgSprite:addChild(rewardTitleLabel)
    self.mRewardLabels = {}
    --3个奖励
    for i = 1, 3 do
        local rewardLabel = ui.newLabel({
            text = TR("{06FF00}"),
            size = 20,
            color = ColorList.ccGreen,
            needOutLine = true,
        })
        rewardLabel:setAnchorPoint(cc.p(0, 0.5))
        rewardLabel:setPosition(cc.p(65 + (i - 1) * 180, infoSize.height - 165))
        infoBgSprite:addChild(rewardLabel)
        self.mRewardLabels[#self.mRewardLabels + 1] = rewardLabel
    end
    --分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(infoSize.width - 40, 4)
    lineSprite:align(display.CENTER_BOTTOM, infoSize.width / 2, infoSize.height - 200)
    infoBgSprite:addChild(lineSprite)
    --阵容
    self.mSlotFormationCards = {}
    local widgetSize = cc.size(450, 250)
    --容器
    local widget = ccui.Widget:create()
    widget:setAnchorPoint(cc.p(0, 1))
    widget:setPosition(cc.p(70, infoSize.height - 310))
    widget:setContentSize(widgetSize)
    local cardOffestSize = cc.size(120, 130)
    for i = 1, 6 do
        local card = require("Common.CardNode").new({isTouchEnabled = true})
        local posX = ((i - 1) % 3) * cardOffestSize.width
        local posY = widgetSize.height - math.floor(((i - 1) / 3)) * cardOffestSize.height
        card:setAnchorPoint(cc.p(0, 0))
        card:setPosition(cc.p(posX, posY))
        widget:addChild(card)
        --血量背景
        local hpBgSprite = ui.newSprite("c_55.png")
        hpBgSprite:setScaleX(0.08)
        hpBgSprite:setScaleY(0.9)
        hpBgSprite:setPosition(cc.p(posX + card:getContentSize().width / 2 - 4, posY - 10))
        widget:addChild(hpBgSprite)
        card.hpBgSprite = hpBgSprite
        --血量前景
        local hpFrontSprite = ui.newSprite("c_56.png")
        hpFrontSprite:setAnchorPoint(cc.p(0, 0))
        hpFrontSprite:setPosition(cc.p(0, 0))
        hpBgSprite:addChild(hpFrontSprite)
        hpBgSprite:setVisible(false)
        card.hpFrontSprite = hpFrontSprite
        --百分比
        local percentLabel = ui.newLabel({
        text = TR(""),
        size = 15,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
        })
        percentLabel:setPosition(cc.p(posX + card:getContentSize().width / 2 - 4, posY - 10))
        widget:addChild(percentLabel)
        card.percentLabel = percentLabel
        self.mSlotFormationCards[#self.mSlotFormationCards + 1] = card
    end
    infoBgSprite:addChild(widget)
    --宠物
    --无宠物
    local nullPetBgSprite =  ui.newSprite("c_5.png")
    nullPetBgSprite:setPosition(cc.p(480, 220))
    local nullPetFrontSprite = ui.newSprite("c_34.png")
    nullPetFrontSprite:setPosition(cc.p(nullPetBgSprite:getContentSize().width / 2, nullPetBgSprite:getContentSize().height / 2))
    nullPetBgSprite:addChild(nullPetFrontSprite)
    local nullPetLabel= ui.newLabel({
    text = TR("无出\n战宠"),
    size = 25,
    color = ColorList.ccGold,
    align = ui.TEXT_ALIGN_CENTER,
    needOutLine = true,
    })
    nullPetLabel:setPosition(cc.p(nullPetBgSprite:getContentSize().width / 2, nullPetBgSprite:getContentSize().height / 2))
    nullPetBgSprite:addChild(nullPetLabel)
    infoBgSprite:addChild(nullPetBgSprite)
    self.mNullPetBgSprite = nullPetBgSprite
    self.mNullPetBgSprite:setVisible(false)
    --有宠物
    local card = require("Common.CardNode").new({isTouchEnabled = true})
    card:setPosition(cc.p(480, 220))
    infoBgSprite:addChild(card)
    self.mPetCard = card
    self.mPetCard:setVisible(false)
    --挑战按钮
    local challengeBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("挑战"),
        position = cc.p(infoSize.width / 2, infoSize.height - 505),
        clickAction = function()
            if not self.mServerData then return end
            if self.mParams.isOver then --是否已挑战成功
                ui.showFlashView({text = TR("已挑战成功")})
            elseif self.mParams.powerNum < self.mChanllengeNeedPower then
                ui.showFlashView({text = TR("行动力不足")})
            elseif NetworkResData:getPlayerAttr(ResourcetypeSub.eSTA) < self.mChanllengeNeedEndurance then
                showStaOrVitNotEnough(ResourcetypeSub.eSTA)
            else
                self:requestFight()
            end
        end
    })
    infoBgSprite:addChild(challengeBtn)
end

--刷新界面
function PetChallengeInfoLayer:refreshView()
    for i , v in ipairs(self.mRewardData) do
        if self.mRewardLabels[i] ~= nil then
            if v.resourcetypeSub == ResourcetypeSub.eRawGold then
                self.mRewardLabels[i]:setString(string.format("{%s}%d", GetPlayerAttrImage(ResourcetypeSub.eGold), v.count * NetworkResData:getPlayerInfo(false).Lv))
            else
                self.mRewardLabels[i]:setString(string.format("{%s}%d", GetPlayerAttrImage(v.resourcetypeSub), v.count))
            end
        end
    end
    if self.mPetId ~= 0 then
        self.mPetCard:setVisible(true)
        self.mPetCard:setPet({ModelId = self.mPetId}, {CardShowAttr.eBorder}, false)
        self.mNullPetBgSprite:setVisible(false)
    else
        self.mNullPetBgSprite:setVisible(true)
        self.mPetCard:setVisible(false)
    end
    if self.mSlotFormationInfo then
        for i, v in ipairs(self.mSlotFormationInfo) do
            self.mSlotFormationCards[i]:setHero(v, {CardShowAttr.eBorder}, false)
            self.mSlotFormationCards[i].hpBgSprite:setVisible(true)
            self.mSlotFormationCards[i].percentLabel:setString(string.format("%.2f%%", v.CurrentHP / v.TotalHP * 100))
            self.mSlotFormationCards[i].hpFrontSprite:setScaleX(v.CurrentHP / v.TotalHP)
        end
    end
    self.mMainHeroCard:setHero({HeroModelId = self.mHeroModelId},{}, self.mName, true, self.mFashionModelId, self.mPVPInterLv)
    self.mBaseInfoLabel:setString(string.format(TR("%d:%s"), self.mLv , self.mName))
    self.mLevelLabel:setString(string.format(TR("等级:{06FF00}%d"), self.mLv))
    self.mNameLabel:setString(string.format(TR("%s:{06FF00}%s"), self.mServerName, self.mName))
    self.mPowerLabel:setString(string.format(TR("战力:{06FF00}%d"), self.mFap))
end

--请求关卡信息
function PetChallengeInfoLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "Formation", {self.mParams.targetId}, function(result)
        LoadingWait:ends()
        self:responseInfo(result)
    end)
end

--请求关卡信息回复
function PetChallengeInfoLayer:responseInfo(result)
    if result and result.Status == 0 then
        self:loadData(result.Value.Formation)
        self:refreshView()
    end
end

--请求挑战
function PetChallengeInfoLayer:requestFight()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "Fight", {self.mParams.targetId}, function(result)
        LoadingWait:ends()
        self:reponseFight(result)
    end)
end

--请求挑战回复
function PetChallengeInfoLayer:reponseFight(result)
    local BattleDataCache = require("Adventure.BattleDataCache")
    local battleResult = result
    if battleResult and battleResult.Status == 0 then
        local display = getBattleDisplayInfo(BattleType.ePetBattle)
        require("ComBattle.BattleEntry"):startBattle({
        data = battleResult.Value.FightInfo,
        skip = display.skip,
        tuoguan = display.tuoguan,
        skill = display.skill,
        --display = getBattleDisplayInfo(BattleType.ePetBattle),
        --nameRight = self.mName,
        mapId = ConfigFunc:getBattleNodeBgList(),
        --fastSkip = true,
        callback = function(result)
            local callback = function()
                game.replaceRootScene(require("Pet.PetChallengeScene").new({pet = battleResult.Value.BaseGetGameResourceList[1].Pet}), "CCtransitionCrossFade", 0.3)
            end
            if battleResult.Value.IsWin == true then
                 local layer = require("Adventure.BattleWinHintLayer").new(battleResult, 0, callback, BattleType.ePetBattle)
                 cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            else
                local layer = require("Adventure.BattleLoseHintLayer").new(battleResult, callback, nil, BattleType.ePetBattle)
                cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            end
        end
        })
    end
end

return PetChallengeInfoLayer