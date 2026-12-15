--[[
    文件名：BattleUILayer
    描述：战斗场景UI界面
    创建人：严伟才
    创建时间：2015.04.28
-- ]]

local BattleUILayer = class("BattleUILayer", function()
    local layer = cc.Layer:create()
    local function onNodeEvent(event)
        if "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        end
    end
    layer:registerScriptHandler(onNodeEvent)
    return layer
end)

function BattleUILayer:ctor(params)
    local function changeSpeed()
        local prefFast = (LocalData and type(LocalData.getBattleSpeed) == "function") and (tonumber(LocalData:getBattleSpeed()) or 2) or 2
        if prefFast < 2 then prefFast = bd.BattleSpeedTuoguan end
        if BattleData.game.tuoguan ~= BattleTuoguanState.eNormal then
            --托管状态下加速 (tôn trọng mức x2/x3 đã chọn trong Cài Đặt)
            BattleData.game.speed = prefFast
        else
            BattleData.game.speed = bd.BattleSpeedOriginal
        end
        --更新速度
        BattleData:updateSpeed()
    end
    local function getSpeedBtnPic( ... )
        if BattleData.game.tuoguan == BattleTuoguanState.eJiasuTuoguan then
            return "zd_11.png"
        elseif BattleData.game.tuoguan == BattleTuoguanState.eJiasu then
            return "zd_22.png"
        elseif BattleData.game.tuoguan == BattleTuoguanState.eNormal then
            return "zd_31.png"
        end
    end
    local function changeTuoguan( ... )
        if BattleData.game.tuoguan == BattleTuoguanState.eJiasuTuoguan then
            BattleData.game.tuoguan = BattleTuoguanState.eNormal
        elseif BattleData.game.tuoguan == BattleTuoguanState.eJiasu then
            BattleData.game.tuoguan = BattleTuoguanState.eJiasuTuoguan
        elseif BattleData.game.tuoguan == BattleTuoguanState.eNormal then
            BattleData.game.tuoguan = BattleTuoguanState.eJiasu
        end
    end
    --是否显示托管按钮
    if BattleData.battle.params.tuoguan.display and getSpeedBtnPic() then
        --[[-- 加速按钮
        self.btnSpeed = ui.newButton({
            normalImage = getSpeedBtnPic(),
            position = bd.AutoPos(80, 38),
            clickAction = function (pSender)
                if not BattleData.game.tuoguan then
                    changeSpeed()
                    --更新按钮图片
                    pSender:loadTextureNormal(getSpeedBtnPic())
                    pSender:loadTexturePressed(getSpeedBtnPic())
                end
            end,
            scale = bd.MinScale,
        })
        self:addChild(self.btnSpeed)
        --]]
        -- 托管按钮
        local uiScale = (LocalData and type(LocalData.getUiIconScale) == "function") and (tonumber(LocalData:getUiIconScale()) or 1.0) or 1.0
        local btnHosted = ui.newButton({
            --normalImage = "zd_tuoguan.png",
            normalImage = getSpeedBtnPic(),
            position = cc.p(
                math.max(bd.AutoPos(123 * uiScale, 0).x, (Adapter.SafeLeft or 0) + 34.5 * bd.MinScale * uiScale),
                bd.AutoPos(0, 640 - (640 - 581) * uiScale).y
            ),
            clickAction = function (pSender)
                --if not BattleData.battle.params.data.guider then
                    local func = BattleData.battle.params.tuoguan.func
                    if not func or (func and func()) then
                        changeTuoguan()
                        --刷新技能状态
                        for i , v in pairs(BattleData.stage.nodeList) do
                            v:refreshTouchEnable()
                        end

                        changeSpeed()

                        --更新按钮图片
                        local tex = getSpeedBtnPic()
                        pSender:loadTextureNormal(tex)
                        pSender:loadTexturePressed(tex)
                        --[[self.btnSpeed:loadTextureNormal(getSpeedBtnPic())
                        self.btnSpeed:loadTexturePressed(getSpeedBtnPic())
                        self.btnSpeed:setEnabled(not BattleData.game.tuoguan)
                        --]]
                    end
                --end
            end,
            scale = bd.MinScale * uiScale,
        })
        self:addChild(btnHosted)
    end

    local uiScaleSkip = (LocalData and type(LocalData.getUiIconScale) == "function") and (tonumber(LocalData:getUiIconScale()) or 1.0) or 1.0
    local posSkip = bd.AutoPos(1136 - (1136 - 1047) * uiScaleSkip, 640 - (640 - 581) * uiScaleSkip)
    posSkip.x = math.min(posSkip.x, (Adapter.SafeRight or display.width) - 34.5 * bd.MinScale * uiScaleSkip)
    if not BattleData.battle.params.skill.state then
        --posSkip = bd.AutoPos(596, 38)
    end
    --是否显示跳过按钮
    if BattleData.battle.params.skip.display then
        -- 跳过按钮
        local btnSkip = ui.newButton({
            normalImage = "zd_18.png",
            position = posSkip,
            scale = bd.MinScale * uiScaleSkip,
            clickAction = function (pSender)
                if not BattleData.battle.params.data.guider then
                    local func = BattleData.battle.params.skip.tips
                    if (not func) or (func and func(BattleData.stage.round or 1)) then
                        pSender:setVisible(false)
                        if type(pSender.setTouchEnabled) == "function" then
                            pSender:setTouchEnabled(false)
                        end
                        -- Defer skip 1 tick so C++ axui::Button::releaseUpEvent finishes before uiLayer:removeFromParent()
                        local hostNode = (BattleData.battle and BattleData.battle.layer and not tolua.isnull(BattleData.battle.layer))
                            and BattleData.battle.layer or self
                        performWithDelay(hostNode, function()
                            require("ComBattle.BattleProcess"):onSkipBattle()
                        end, 0.01)
                    end
                else
                    ui.showFlashView(TR("剧情关卡，无法跳过!") , 3)
                end
            end,
        })
        self.btnSkip = btnSkip
        self:addChild(btnSkip)

        --设置状态
        if BattleData.battle.params.skip.func and
            not BattleData.battle.params.skip.func(BattleData.stage.round or 1) then
            self:setSkipButtonEnable(false)
        else
            self:setSkipButtonEnable(true)
        end

        --[[-----------新手引导-----------]]--
        if GuideMng then
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)
                if eventId == 1790 then  -- 挂机->指向挂机按钮
                    performWithDelay(btnSkip, function()
                        local guideLayer = require("Guide.GuideLayer").new({
                            eventID          = eventId,
                            getCrystalRectCb = function ()
                                return getControlWorldSpaceRect(btnSkip)
                            end,
                            getClickRectCb   = function ()
                                return getControlWorldSpaceRect(btnSkip)
                            end,
                            nextStepCb       = function()
                                end,
                        })
                        display.getRunningScene():addChild(guideLayer)

                        btnSkip:runAction(cc.RepeatForever:create(
                            cc.Sequence:create(
                                cc.DelayTime:create(0.2),
                                cc.CallFunc:create(function()
                                    if tolua.isnull(btnSkip) then
                                        guideLayer:removeFromParent()
                                    else
                                        guideLayer:setVisible(btnSkip:isVisible())
                                    end
                                end)
                            )
                        ))
                    end, 0)
                end
            end
        end
        --------------------------------------
    end

    --回合
    -- local roundSprite = cc.Sprite:create("zd_19.png")
    -- self:addChild(roundSprite)
    -- roundSprite:setScale(bd.MinScale)
    -- roundSprite:setPosition(cc.p(bd.cx - 50 *bd.MinScale , bd.height - 38 *bd.MinScale))
    --回合数
    self.roundLabel = cc.Label:createWithTTF(bd.formatRoundText(1, bd.getBattleRoundMax()), _FONT_PANGWA, 35)
    -- self.roundLabel = bd.createLabel({
    --     text = "1/"..bd.getBattleRoundMax().." Hiệp",
    --     --color = ColorList.ccBlack,
    --     size = 35,
    --     --anchorPoint = cc.p(0, 1),
    --     x = bd.cx,
    --     y = bd.height - 38 *bd.MinScale,
    --     outlineColor = cc.c3b(0x41, 0x27, 0x0F),
    --     outlineSize = 3,
    -- })
    --self.roundLabel:setColor(ColorList.ccBlack)
    self.roundLabel:setPosition(bd.cx , bd.height - 38 *bd.MinScale)
    if _G.__INU_NATIVE_CPP__ then
        if type(self.roundLabel.enableShadow) == "function" then
            pcall(self.roundLabel.enableShadow, self.roundLabel, cc.c4b(0x41, 0x27, 0x0F, 255), cc.size(2, -2), 0)
        end
    else
        self.roundLabel:enableOutline(cc.c3b(0x41, 0x27, 0x0F), 3)
    end
    self:addChild(self.roundLabel)
    self.roundLabel:setScale(bd.MinScale)

    --显示挑战数据
    self:displayChallenge()

    --显示宝藏奖励
    self:displayCoinReward()

    -- 创建拖尾效果
    self.streak = cc.MotionStreak:create(0.25, 3, 6, cc.c3b(253, 211, 100), "resManual/motion_streak.jpg")
    self:addChild(self.streak)
    self.streak:setLocalZOrder(1)
end

function BattleUILayer:setSkipButtonEnable(value)
    if not self.btnSkip or tolua.isnull(self.btnSkip) then return end
    self.btnSkip:setTouchEnabled(value)
    if value then
        self.btnSkip:setColor(cc.c3b(255,255,255))
    else
        self.btnSkip:setColor(cc.c3b(100,100,100))
    end
end

function BattleUILayer:refreshRoundLabel( ... )
    self.roundLabel:setString(bd.formatRoundText(BattleData.stage.round or 1, bd.getBattleRoundMax()))
end

function BattleUILayer:onExit( ... )
    if self.actionHandle then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.actionHandle)
        self.actionHandle = nil
    end
    if self.streak and not tolua.isnull(self.streak) then
        self.streak:removeFromParent()
        self.streak = nil
    end
end

--挑战数据
function BattleUILayer:getChallengeValue()
    if BattleData.stage.challenge then
        if BattleData.stage.challenge.Type == bd.BattleChallengeType.eType1 then
            --敌方全灭
            local value = 0
            for i ,v in pairs((BattleData.stage and BattleData.stage.nodeList) or {}) do
                if v and v.config and v.config.standType == bd.StandType.eEnemy and (tonumber(v.config.cHP) or 0) > 0 then
                    value = value + 1
                end
            end
            return value    --敌方剩余人数
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType2 then
            --x回合内获胜
            return BattleData.stage.round or 1   --当前回合数
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType3 then
            --我方总生命高于x%
            local current = 0.01
            local max = 0.01
            for i , v in pairs(BattleData.stage.nodeList) do
                if v.config.standType == bd.StandType.eTeammate then
                    max = max + v.config.mHP
                    if v.config.cHP > 0 then
                        current = current + v.config.cHP
                    end
                end
            end
            return math.floor(current/max * 100) --当前总生命
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType4 then
            --我方存活不少于x人
            local value = 0
            for i ,v in pairs(BattleData.stage.nodeList) do
                if v.config.standType == bd.StandType.eTeammate and v.config.cHP > 0 then
                    value = value + 1
                end
            end
            return value
        else
            return 0
        end
    end
end

function BattleUILayer:displayChallenge()
    if BattleData.stage.challenge then
        local function createMainString(string)
            if not self.mainString then
                local bg = cc.Sprite:create("zdjd_6.png")
                bg:setPosition(cc.p(100*bd.AutoScaleX, 450*bd.AutoScaleY))
                bg:setOpacity(150)
                self:addChild(bg)

                self.mainString = bd.createLabel({
                    text = string,
                    size = (25),
                    x = 20*bd.AutoScaleX,
                    y = 450*bd.AutoScaleY,
                    font = _FONT_PANGWA,
                    align = cc.TEXT_ALIGNMENT_LEFT,
                    valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
                    color = cc.c3b(255,255,100),
                    needShadow = true,
                    outlineSize = 2,
                    outlineColor = ColorList.ccBlack,
                })
                self.mainString:setScale(bd.MinScale)
                self.mainString:setAnchorPoint(cc.p(0 , 0.5))
                self:addChild(self.mainString)
            else
                self.mainString:setString(string)
            end
        end

        local function createSecondaryString(string)
            if not self.secondString then
                local bg = cc.Sprite:create("zdjd_6.png")
                bg:setPosition(cc.p(100*bd.AutoScaleX, 380*bd.AutoScaleY))
                bg:setOpacity(150)
                self:addChild(bg)

                self.secondString = bd.createLabel({
                    text = string,
                    size = (25),
                    x = 20*bd.AutoScaleX,
                    y = 380*bd.AutoScaleY,
                    font = _FONT_PANGWA,
                    align = cc.TEXT_ALIGNMENT_LEFT,
                    valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
                    color = cc.c3b(255,255,100),
                    needShadow = true,
                    outlineSize = 2,
                    outlineColor = ColorList.ccBlack,
                })
                self.secondString:setScale(bd.MinScale)
                self.secondString:setAnchorPoint(cc.p(0 , 0.5))
                self:addChild(self.secondString)
            else
                self.secondString:setString(string)
            end
        end

        if BattleData.stage.challenge.Type == bd.BattleChallengeType.eType1 then
            --敌方全灭
            createMainString(TR("敌方全灭"))
            createSecondaryString(string.format(TR("敌方剩余人数：%d") , self:getChallengeValue()))
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType2 then
            --x回合内获胜
            createMainString(string.format(TR("%d回合内获胜") , BattleData.stage.challenge.Value))
            local value = self:getChallengeValue()
            createSecondaryString(string.format(TR("当前回合：%d") , value))
            if BattleData.stage.challenge.Value >= value  then
                --达标
                self.secondString:setTextColor(cc.c3b(255,255,255))
            else
                self.secondString:setTextColor(cc.c3b(255,0,0))
            end
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType3 then
            --我方总生命高于x%
            createMainString(string.format(TR("我方总生命高于%d%%") , BattleData.stage.challenge.Value))
            local value = self:getChallengeValue()
            createSecondaryString(string.format(TR("当前总生命：%d%%") , value))
            if BattleData.stage.challenge.Value < value  then
                --达标
                self.secondString:setTextColor(cc.c3b(255,255,255))
            else
                self.secondString:setTextColor(cc.c3b(255,0,0))
            end
        elseif BattleData.stage.challenge.Type == bd.BattleChallengeType.eType4 then
            --我方存活不少于x人
            if BattleData.stage.challenge.Value == 6 then
                createMainString(string.format(TR("我方存活%d人") , BattleData.stage.challenge.Value))
            else
                createMainString(string.format(TR("我方存活不少于%d人") , BattleData.stage.challenge.Value))
            end
            local value = self:getChallengeValue()
            createSecondaryString(string.format(TR("当前存活人数：%d") , value))
            if value >= BattleData.stage.challenge.Value then
                --达标
                self.secondString:setTextColor(cc.c3b(255,255,255))
            else
                self.secondString:setTextColor(cc.c3b(255,0,0))
            end
        end
    end
end

function BattleUILayer:getCoinReward()
    --当前总伤害
    local total = 0
    for i , v in pairs((BattleData.stage and BattleData.stage.nodeList) or {}) do
        if v and v.config and v.config.standType == bd.StandType.eEnemy then
            total = total + math.max(0, (tonumber(v.config.mHP) or 0) - (tonumber(v.config.cHP) or 0))
        end
    end
    if BattleData.stage.treasureId and BattleData.stage.treasureId ~= 0 then
        --基础奖励
        local baseReward = 0
        require("Config.XxbzRewardBaseRelation")
        for i , v in pairs(XxbzRewardBaseRelation.items) do
            if v.treasureID == BattleData.stage.treasureId then
                if total >= v.needLower then
                    baseReward = v.rewardNum
                end
            end
        end

        --奖励系数
        local fix = 0
        local base = 0
        require("Config.XxbzRewardConditionRelation")
        for i , v in pairs(XxbzRewardConditionRelation.items) do
            if v.treasureID == BattleData.stage.treasureId then
                if v.conditionLower <= total then
                    fix = v.rewardNumR or 0
                    base = v.baseNum or 0
                end
            end
        end
        --当前这一步的奖励
        local cValue = math.ceil(total * fix / 1000000 + base)

        return total , cValue + baseReward
    end
    return total , nil
end

function BattleUILayer:displayCoinReward( ... )
    if BattleData.stage.treasureId and BattleData.stage.treasureId ~= 0 then
        local total , reward = self:getCoinReward()

        if not self.hpLabel then
            local bg = cc.Sprite:create("zdjd_6.png")
            bg:setPosition(cc.p(100*Adapter.AutoScaleX, 450*Adapter.AutoScaleY))
            bg:setOpacity(150)
            self:addChild(bg)

            self.hpLabel = bd.createLabel({
                text = string.format(TR("伤害：%d") , total),
                size = (25),
                x = 20*bd.AutoScaleX,
                y = 450*bd.AutoScaleY,
                font = _FONT_PANGWA,
                align = cc.TEXT_ALIGNMENT_LEFT,
                valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
                color = cc.c3b(255,255,100),
                needShadow = true,
                outlineSize = 2,
                outlineColor = ColorList.ccBlack,
            })
            self.hpLabel:setScale(bd.MinScale)
            self.hpLabel:setAnchorPoint(cc.p(0 , 0.5))
            self:addChild(self.hpLabel)
        else
            self.hpLabel:setString(string.format(TR("伤害：%d") , total))
        end

        --奖励类型
        local fix = nil
        local dtext = ""
        require("Config.XxbzModel")
        for i , v in pairs(XxbzModel.items) do
            if v.ID == BattleData.stage.treasureId then
                dtext = GetResourceName(v.rewardTypeID , v.rewardModelID)
            end
        end

        if not self.cornLabel then
            local bg = cc.Sprite:create("zdjd_6.png")
            bg:setPosition(cc.p(100*Adapter.AutoScaleX, 380*Adapter.AutoScaleY))
            bg:setOpacity(150)
            self:addChild(bg)

            self.cornLabel = bd.createLabel({
                text = dtext.."："..reward,
                size = (25),
                x = 20*bd.AutoScaleX,
                y = 380*bd.AutoScaleY,
                font = _FONT_PANGWA,
                align = cc.TEXT_ALIGNMENT_LEFT,
                valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
                color = cc.c3b(255,255,100),
                needShadow = true,
                outlineSize = 2,
                outlineColor = ColorList.ccBlack,
            })
            self.cornLabel:setAnchorPoint(cc.p(0 , 0.5))
            self.cornLabel:setScale(bd.MinScale)
            self:addChild(self.cornLabel)
        else
            self.cornLabel:setString(dtext.."："..reward)
        end
    end
end

function BattleUILayer:teamBattleView(callback)
    callback()
end

return BattleUILayer
