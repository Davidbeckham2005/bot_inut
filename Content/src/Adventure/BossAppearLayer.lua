--[[
文件名：BossAppearLayer.lua
描述： Boss出现提示页
创建人：shuaixitao
创建时间：2014.05.27
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()
local MessageBoxLayer = require("Common.MessageBoxLayer")
local ModalColorLayer = require("Common.ModalColorLayer")
local BattleDataCache = require("Adventure.BattleDataCache")

local BossAppearLayer = class("BossAppearLayer", function(_, callback)
    local layer = CCLayerExtend.extend(ModalColorLayer.new({
        bgImage = "zy_12.png",
        useBgAsParent = true,
        onCloseCallback = function(self)
            if callback then
                callback(self)
            else
                self:removeFromParent()
            end
        end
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

function BossAppearLayer:ctor(bossID, callback)
    self.mVimRecoverTime = 0
    self.mBossAwayTime = 0
    self.mTriggerBossId = bossID
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mDrawBoxCallback = cbDrawBox
    self.mMaxFightCount = VipModel.items[NetworkResData:getPlayerInfo().Vip].attackLuckBossMaxNum

    local titleSprite = cc.Sprite:create("zy_11.png")
    titleSprite:setPosition(cc.p(self.mParentSize.width / 2, 320))
    self.mParentLayer:addChild(titleSprite)

    self.mLabelFightCount = ui.newLabel({
        text = string.format(TR("挑战次数: {fbe82a}%d/%d"), 0, self.mMaxFightCount),
        x = 340,
        y = 240,
        size = 28,
        --font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mLabelFightCount)

    self.mLabelRecoverTitle = ui.newLabel({
        text = string.format(TR("恢复时间: {fbe82a}00:00:00")),
        x = 640,
        y = 240,
        size = 28,
        --font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mLabelRecoverTitle)

    self.mLableBossInfo = ui.newLabel({
        text = TR("1.普通妖王"),
        size = 32,
        x = self.mParentSize.width / 2,
        y = 180,
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mLableBossInfo)

    self.mLabelBossRunTime = ui.newLabel({
        text = string.format(TR("逃走时间: {35FF50}00:00:00")) ,
        size = 28,
        x = 380,
        y = 120,
        --font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mLabelBossRunTime)

    local lblBossLeftHp = ui.newLabel({
        text = TR("剩余血量:"),
        size = 28,
        x = 325,
        y = 60,
        --font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(lblBossLeftHp)

    --- BOSS掉落
    local labelBossDrop  = ui.newLabel({
        text = TR("妖王掉落:"),
        size = 28,
        x = 620,
        y = 120,
        --font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(labelBossDrop)

    -- 好友助战 按钮
    local btnNotifyFriend = ui.newButton({
        normalImage = "c_7.png",
        text = TR("全服邀战"),
        fontSize = 24,
        position = cc.p(300, -50),
        size = cc.size(130,52),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            --全服邀战需要限定时间
            if NetworkResData:getCurrentTime() <= self.mTriggerBossInfo.CanHelpTime then
                ui.showFlashView({parent = nil, image = nil, text = TR("邀请过于频繁,请") .. math.ceil(self.mTriggerBossInfo.CanHelpTime - NetworkResData:getCurrentTime()) .. TR("秒后再试")})
                return
            end
            self:requestFriendHelp(bossID)
        end
    })
    self.mParentLayer:addChild(btnNotifyFriend)

    -- 开战 按钮
    local btnFight = ui.newButton({
        normalImage = "c_7.png",
        text = TR("开战"),
        fontSize = 24,
        position = cc.p(480, -50),
        size = cc.size(130,52),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:requestGetFightInfo(0)
        end
    })
    self.mParentLayer:addChild(btnFight)

    --显示消耗的体力
    local vitLabel = ui.newLabel({
            text = TR("消耗体力") .. VitConfig.items[1].perUseNum,
            needShadow = true,
        })
    self.mParentLayer:addChild(vitLabel)
    --vitLabel:setAnchorPoint(cc.p(0.5,0))
    vitLabel:setPositionX(self.mParentLayer:getContentSize().width * 0.75)
    vitLabel:setPositionY(self.mParentLayer:getContentSize().height * 0.68)


    -- 全力一击 按钮
    local btnFightOnce = ui.newButton({
        normalImage = "c_7.png",
        text = TR("全力一击"),
        fontSize = 24,
        position = cc.p(660, -50),
        size = cc.size(130,52),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()

            --在这里检查玩家的体力是否足够
            --全力一击
            if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000 then
                --玩家体力不足
                showStaOrVitNotEnough(ResourcetypeSub.eVIT)
                return
            end


            require("Config.LuckbossConfig")
            local alloutAttackUse = LuckbossConfig.items[1].alloutAttackUseR / 10000
            local alloutAttackAttrUp = LuckbossConfig.items[1].alloutAttackAttrUpR / 10000
            local hintStr = string.format(TR("全力一击花费{6c0101}%d{000000}次挑战次数,并且本次攻击力提升{6c0101}%d{000000}倍,初始满怒气。消耗体力{6c0101}%d{000000}。{000000}确定要使用全力一击?"), alloutAttackUse, alloutAttackAttrUp,VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000)
            self.mLayerHint = MessageBoxLayer.new({
                bgImage = "c_43.png",
                content = hintStr,
                title = TR("全力一击"),
                leftBtnTitle = TR("取消"),
                rightBtnTitle = TR("确定"),
                rightBtnCallback = function()
                    self:requestGetFightInfo(1)
                end,
                leftBtnCallback = function()
                    self:removeChild(self.mLayerHint)
                    self.mLayerHint = nil
                    self:removeFromParent()
                end
            })
            self:addChild(self.mLayerHint)
        end
    })
    self.mParentLayer:addChild(btnFightOnce)

    --显示全力一击上面的攻击几倍
    local attackLabel = cc.Sprite:create("c_191.png")
    btnFightOnce:addChild(attackLabel)
    attackLabel:setPositionX(btnFightOnce:getContentSize().width * 0.95)
    attackLabel:setPositionY(btnFightOnce:getContentSize().height * 0.8)


    --设置为不显示
    self:setVisible(false)

end

function BossAppearLayer:onEnter()
    if self.mScheduleHandle then return end
    local onSchedule = function()
        if self.mBossAwayTime > 0 then
            self.mBossAwayTime = self.mBossAwayTime - 1
            self.mLabelBossRunTime:setString(string.format(TR("逃走时间: {35FF50}%s"), formatTimeEx(self.mBossAwayTime)))
        end
        if self.mVimRecoverTime > 0 then
            self.mVimRecoverTime = self.mVimRecoverTime - 1
            self.mLabelRecoverTitle:setString(string.format(TR("恢复时间: {00ECFF}%s"), formatTimeEx(self.mVimRecoverTime)))
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onSchedule, 1.0, false)
end

function BossAppearLayer:onEnterTransitionFinish()
    self:requestTriggerBossInfo()
    --local action = CCOrbitCamera:create(0.8, 1, 0, 270, 90, 90, 0)
    --self.mBgSprite:runAction(action)
end

function BossAppearLayer:onExit()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
    end
    self.mScheduleHandle = nil
end


function BossAppearLayer:getBossScale(modelId)
    local tempScale = 0.6
    local position = cc.p(120, 15)
    if modelId == 12010054 then
        tempScale = 0.5
        position = cc.p(165, 45)
    elseif modelId == 12010055 then
        tempScale = 0.35
        position = cc.p(110, 15)
    elseif modelId == 12010050 then
        position = cc.p(90, 15)
        tempScale = 0.8
    elseif modelId == 12010051 then
        position = cc.p(125, 20)
    elseif modelId == 12010052 then
        tempScale = 0.7
        position = cc.p(125, 20)
    elseif modelId == 12010053 then
        position = cc.p(115, 20)
    end
    return tempScale, position
end

function BossAppearLayer:updateLayer()

    local text = string.format(TR("挑战次数: {fbe82a}%d/%d"), self.mBattleInfo.AttackNum, self.mMaxFightCount)
    self.mLabelFightCount:setString(text)

    local _scale, _position = self:getBossScale(self.mTriggerBossInfo.BossModelId)
    local heroNode = cc.Node:create()
    heroNode.figure = figure.createFigure({
        heroModelID = self.mTriggerBossInfo.BossModelId,
        parent = heroNode,
        position = cc.p(0, 0),
        scale = _scale,
    })
    if self.mTriggerBossInfo.BossModelId == 12010054 then
        heroNode:setRotationSkewY(180)
    end
    heroNode:setPosition(_position)
    self.mParentLayer:addChild(heroNode)

    self.mLableBossInfo:setString(string.format("%d.%s", self.mTriggerBossInfo.Lv, self.mTriggerBossInfo.Name))
    local tempCard, cardInfo = createCardNode({
        resourceTypeSub = self.mTriggerBossInfo.DropResource.TypeId,
        modelId = self.mTriggerBossInfo.DropResource.ModelId,
        num = 1,
        cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
        isTouch = true, --是否可点击
        target = self
    })
    tempCard:setScale(0.8)
    tempCard:setPosition(cc.p(735, 120))
    cardInfo[CardShowAttr.eName].label:setPosition(cc.p(150, 55))
    self.mParentLayer:addChild(tempCard)

    --添加溜边的效果
    local tempTypeId = self.mTriggerBossInfo.DropResource.TypeId
    if tempTypeId then
        local tempModelId
        if ResourceSubIsTreasure(tempTypeId) then
            tempModelId = self.mTriggerBossInfo.DropResource.ModelId
        elseif ResourceSubIsTresureDebris(tempTypeId) then
            local tempItem = TreasureDebrisModel.items[self.mTriggerBossInfo.DropResource.ModelId]
            tempModelId = tempItem and tempItem.treasureModelID
        end
        if tempModelId then
            local tempItem = TreasureModel.items[tempModelId]
            if tempItem and tempItem.maxLV ~= 0 then
                local effect = ui.newEffect({
                    parent = tempCard,
                    effectName = "effect_ui_dapeikuang_tishi",
                    position = cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 2),
                    loop = true,
                    endRelease = true,
                })
            end
        end
    end



    local hpProgrBar = require("Common.ProgressBar").new({
        bgImage = "zdjs_12.png",
        barImage = "zdjs_13.png",
        currValue = self.mTriggerBossInfo.CurHP,
        maxValue= self.mTriggerBossInfo.TotalHP,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        percentView = true
    })
    hpProgrBar:setPosition(cc.p(645, 60))
    self.mParentLayer:addChild(hpProgrBar)


end

----------------------------------------------------
----网络请求和响应
----------------------------------------------------
--- 获取精英战役的节点信息列表
function BossAppearLayer:requestTriggerBossInfo()
    LoadingWait:begin(self)
    HttpRequest("BossBattle", "GetBossInfo", {self.mTriggerBossId}, handler(self, self.responseTriggerBossInfo))
end

function BossAppearLayer:responseTriggerBossInfo(response)
    LoadingWait:ends()
    if response.Status == 0 then

        self:setVisible(true)

        local curSvrTime = NetworkResData:getCurrentTime()
        self.mTriggerBossInfo = clone(response.Value.BossInfo)
        self.mBattleInfo = clone(response.Value.BattleInfo)
        self.mBossAwayTime = response.Value.BossInfo.AwayTime - curSvrTime
        self.mVimRecoverTime = response.Value.BattleInfo.RecoverTime - curSvrTime
        BattleDataCache:updateBossInfo(true)
        self:updateLayer()

        --有数据才显示特效果
        local action = CCOrbitCamera:create(0.8, 1, 0, 270, 90, 90, 0)
        self.mBgSprite:runAction(action)

    else
        self:removeFromParent()
    end
end

function BossAppearLayer:requestGetFightInfo(fullFight)


    --检测玩家的体力是否足够
    if fullFight == 0 then
        if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum then
            --玩家体力不足
            showStaOrVitNotEnough(ResourcetypeSub.eVIT)
            return
        end
    elseif fullFight == 1 then
        --全力一击
        if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000 then
            --玩家体力不足
            showStaOrVitNotEnough(ResourcetypeSub.eVIT)
            return
        end
    end



    local count = 1
    if fullFight == 1 then
        count = LuckbossConfig.items[1].alloutAttackUseR / 10000
    end
    if self.mBattleInfo.AttackNum < count then
        local maxBuyCount = VipModel.items[NetworkResData:getPlayerInfo().Vip].allowBuyLuckBossFightNum
            if self.mBattleInfo.BuyCount + 1 > maxBuyCount then
                if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                    ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("购买次数不足，提升会员等级可增加每日购买次数")})
                else
                    ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("达到今日购买上限")})
                end
                return
            end
            --创建购买界面
            local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
                    bgImage = "c_43.png",
                    title = TR("购买次数")
            }))
            self:addChild(layer)
            local w,h = layer.mBgSprite:getContentSize().width, layer.mBgSprite:getContentSize().height

            --请选择购买斗舞的次数
            local tipLabel = ui.newLabel({
                text = TR("请选择购买的妖王挑战次数"),
                x = w * 0.5,
                y = h * 0.7,
                color = ColorList.ccBlack,
                font = _FONT_LiSHU,
                size = 30,
            })
            layer.mBgSprite:addChild(tipLabel)

            --创建总价的描述
            --找到钻石的图标
            local imageStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
            local priceLabel = ui.newLabel({
                text = TR("总价:").."{"..imageStr .. "}" .. "{6c0101}0",
                font = _FONT_LiSHU,
                size = 30,
                color = ColorList.ccBlack,
            })
            priceLabel:setPosition(w * 0.5,h * 0.36)
            layer.mBgSprite:addChild(priceLabel)

            local count = 1
            --计算总价格
            local function getPrice()
                require("Config.LuckbossConfig")
                local totalPrice = 0
                local buyAttackNumBaseUseNum = LuckbossConfig.items[1].buyAttackNumBaseUseNum
                for i = self.mBattleInfo.BuyCount + 1, self.mBattleInfo.BuyCount + count do
                    totalPrice = totalPrice + (math.ceil(i/10) * buyAttackNumBaseUseNum)
                end
                return  totalPrice
            end

            local function getMaxCanBuy()
                require("Config.VipModel")
                local maxBuyCount = VipModel.items[NetworkResData:getPlayerInfo().Vip].allowBuyLuckBossFightNum
                return math.max(1, maxBuyCount - self.mBattleInfo.BuyCount)
            end

            --显示玩家当前需要购买的次数（支持直接输入数字）
            local buyCountLable = ui.newCountEditBox({
                image     = "sc_3.png",
                x         = w * 0.5,
                y         = h * 0.54,
                fontName  = _FONT_DEFAULT,
                fontSize  = 26,
                fontColor = ColorList.ccWhite,
                value     = count,
                minValue  = 1,
                maxValue  = getMaxCanBuy,
                onChange  = function(val)
                    count = val
                    self.mPrice = getPrice()
                    priceLabel:setString(TR("总价:{") .. imageStr .. "}" .. "{6c0101}" .. self.mPrice)
                end,
            })
            layer.mBgSprite:addChild(buyCountLable)

            local function onClick(n)
                require("Config.VipModel")
                local maxBuyCount = VipModel.items[NetworkResData:getPlayerInfo().Vip].allowBuyLuckBossFightNum
                if self.mBattleInfo.BuyCount + count + n > maxBuyCount then
                    print(self.mBattleInfo.BuyCount + count + n)
                    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                        ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("购买次数不足，提升会员等级可增加每日购买次数")})
                    else
                        ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("达到今日购买上限")})
                    end
                    return
                end
                count = math.max(count + n, 1)
                buyCountLable:setString(count)
                --计算价格
                self.mPrice = getPrice()
                priceLabel:setString(TR("总价:{") .. imageStr .. "}" .. "{6c0101}" .. self.mPrice)
            end

            --创建4个按钮
            local btInfo = {
                {"-10",-10,cc.p(w * 0.18,h * 0.54)},
                {"-1",-1,cc.p(w * 0.32,h * 0.54)},
                {"+1",1,cc.p(w * 0.68,h * 0.54)},
                {"+10",10,cc.p(w * 0.82,h * 0.54)},
            }
            for k,v in pairs(btInfo) do
                local bt = ui.newButton({
                    normalImage = "bb_4.png",
                    text = v[1],
                    position = v[3],
                    textColor = ColorList.ccWhite, --cc.c3b(250,250,200),
                    outlineColor = ColorList.ccOutline,
                    fontName = _FONT_DEFAULT,
                    fontSize = 20,
                    clickAction = function( ... )
                        onClick(v[2])
                    end
                })
                layer.mBgSprite:addChild(bt)
            end

            --创建确定按钮
            local confirmBt = ui.newButton({
                normalImage = "c_8.png",
                text = TR("确定"),
                outlineColor = ColorList.ccOutline,
                fontSize = 28,
                outlineSize = 2,
                clickAction = function()
                --需要判断下玩家的砖石是否足够
                    if NetworkResData:getPlayerInfo().Diamond < self.mPrice then
                        ui.showFlashView({self.mParentNode, image = nil, text = TR("钻石不足")})
                        return
                    end
                    --请求服务器购买挑战次数
                    self:requestBuyFightCount(count)
                    layer:removeFromParent()
                end
            })
            confirmBt:setPosition(w * 0.35,h * 0.2)
            layer.mBgSprite:addChild(confirmBt)

            --创建取消按钮
            local cancelBt = ui.newButton({
                normalImage = "c_8.png",
                text = TR("取消"),
                outlineColor = ColorList.ccOutline,
                fontSize = 28,
                outlineSize = 2,
                clickAction = function()
                    layer:removeFromParent()
                end
            })
            cancelBt:setPosition(w * 0.65,h * 0.2)
            layer.mBgSprite:addChild(cancelBt)

            self.mPrice = getPrice()
            priceLabel:setString(TR("总价:{" .. imageStr .. "}" .. "{6c0101}" .. self.mPrice))
        return
    end

    LoadingWait:begin(self)
    self.mIsFullFight = fullFight
    BattleDataCache:setFightBossInfo({Id = self.mTriggerBossInfo.Id, IsFullFight = fullFight})
    HttpRequest("BossBattle", "GetFightInfo", {self.mTriggerBossId, fullFight}, handler(self, self.responseGetFightInfo))

end
function BossAppearLayer:responseGetFightInfo(response)
    LoadingWait:ends()
    if response.Status == 0 then
        local display = getBattleDisplayInfo(BattleType.eBoss)
        display.tuoguan.state = require("Adventure.AutoAdventure"):isAutoAdventure() and BattleTuoguanState.eJiasuTuoguan or nil
        require("ComBattle.BattleEntry"):startBattle({
            --自动战斗中的boss
            --autoBattle = require("Adventure.AutoAdventure"):isAutoAdventure(),
            data = response.Value.FightInfo,
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            mapId = ConfigFunc:getBattleNodeBgList(),
            callback = function(result, layer)
                local scene = cc.Director:getInstance():getRunningScene()
                if scene then
                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eBoss), 255)
                end
            end
        })
    end
end

function BossAppearLayer:requestFriendHelp(bossId)
    LoadingWait:begin(self)
    HttpRequest("BossBattle", "FriendHelp", {bossId}, handler(self, self.responseFriendHelp))
end

function BossAppearLayer:responseFriendHelp(response)
    LoadingWait:ends()
    if response.Status == 0 then
        ui.showFlashView({parent = self, image = nil, text = TR("全服邀战消息发送成功")})
        --更新玩家全服邀战的冷却时间
        self.mTriggerBossInfo.CanHelpTime = response.Value.CanHelpTime
    end
end

function BossAppearLayer:requestBuyFightCount(count)
    LoadingWait:begin(self)
    HttpRequest("BossBattle", "BuyCount", {count}, handler(self, self.responseBuyFightCount))
end

function BossAppearLayer:responseBuyFightCount(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("购买妖王挑战次数成功")})
        self.mBattleInfo.BuyCount = response.Value.BuyCount
        self.mBattleInfo.AttackNum = response.Value.AttackNum
        self.mLabelFightCount:setString(string.format(TR("挑战次数: %d/%d"), self.mBattleInfo.AttackNum, self.mMaxFightCount))
    end
end

return BossAppearLayer