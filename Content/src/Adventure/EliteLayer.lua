--[[
    文件名：EliteLayer.lua
	描述： 精英战役Layer
	创建人：shuaixitao
	创建时间：2015.04.14
-- ]]

require("Config.ElitebattleConfig")
local BattleDataCache = require("Adventure.BattleDataCache")
local MessageBoxLayer = require("Common.MessageBoxLayer")

local EliteLayer = class("EliteLayer", function()
    local layer =  cc.Layer:create()
    layer:registerScriptHandler(function(event)
        if "enter" == event and layer.onEnter then
            layer:onEnter()
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event and layer.onExit then
            layer:onExit()
        end
    end)
    return layer
end)

local ConsumeType = {
    free = 1,
    props  = 2,
    diamond = 3,
}
function EliteLayer:ctor(titleBkg, parentLayer)

    self.mEliteNodeList = {}
    self.mTitleBkg = titleBkg
    self.mParentLayer = parentLayer
    self.mElitebattleConfig = ElitebattleConfig.items[1]

    local background = cc.Sprite:create("jygq_bg.jpg")
    background:setScaleX(Adapter.FullScaleX or Adapter.AutoScaleX)
    background:setScaleY(Adapter.FullScaleY or Adapter.AutoScaleY)
    background:setPosition(Adapter.AutoPos(568, 320))
    self:addChild(background)

    local labelGetReward = ui.newLabel({
        text = TR("挑战次数:"),
        size = 18,
        x = 435,
        y = 30,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    labelGetReward:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(labelGetReward)
    self.mLabelGetRewardTitle = labelGetReward

    local countPosX = labelGetReward:getPositionX() + (labelGetReward:getContentSize().width or 145) + 6
    self.mLabelGetReward = ui.newLabel({
        text = "0",
        x = countPosX,
        y = 30,
        size = 18,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
    })
    self.mLabelGetReward:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(self.mLabelGetReward)

    local labelResetHint = ui.newLabel({
        text = TR("每天{06FF00}0点，18点{FFFFFF}重置挑战"),
        size = 16,
        x = math.max(635, countPosX + 48),
        y = 30,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    labelResetHint:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(labelResetHint)
    self.mLabelResetHint = labelResetHint

    local resource = AnalysisStrResList(self.mElitebattleConfig.addFightNumUseResource)
    local resCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
    -- 剩余精英挑战令数量
    --[[self.mLabelCount = ui.newLabel({
        text = string.format(TR("挑战令{db_50014.png}:%d"), resCount),
        x = 400,
        y = 31,
        size = 25,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
    })
    self.mLabelCount:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(self.mLabelCount)]]

    --显示玩家的体力
    self.vitLable = ui.newLabel({
        text = TR("体力:") .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT),
        x = 935,
        y = 30,
        size = 20,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
    })
    self.vitLable:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(self.vitLable)

    --挑战触发妖王的提示
    local labelBossTip = ui.newLabel({
        text = TR("{ffcc00}每次挑战胜利会触发一次妖王"),
        size = 22,
        x = display.cx,
        y = Adapter.AutoPosY(30),
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    labelBossTip:setScale(Adapter.MinScale)
    self:addChild(labelBossTip)


    self:createListView()
end

function EliteLayer:onEnterTransitionFinish()
    self:requestEliteNodeList()

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

function EliteLayer:onExit()
    if self.mEmptyHintSprite then
       self.mEmptyHintSprite:removeFromParent()
    end
end

-- 创建精英战役的ListView
function EliteLayer:createListView()
    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(Adapter.AutoSize(1136, 500))
    self.mListView:setPosition(Adapter.AutoPos(0, 45))
    self:addChild(self.mListView)
end

function EliteLayer:refershListView()

    if not self.mListView then
        print("NOT ListView, return ")
        return
    end
    require("Config.ElitebattleNodeModel")
    self.mListView:removeAllChildren()
    for i = 1, table.maxn(self.mEliteNodeList) do
        local eliteInfo = self.mEliteNodeList[i]
        local eliteModel = ElitebattleNodeModel.items[eliteInfo.NodeModelId]
        eliteInfo.model = eliteModel
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(Adapter.AutoSize(340, 500))
        local pButton = ui.newButton({
            normalImage = eliteModel.pic..".png",
            position = Adapter.AutoPos(170, 250),
            clickAction = function()
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 215 then -- 箭头指向第一关
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
                local isOpen = self:isEliteNodeOpen(eliteInfo)
                if  isOpen then
                    --- 挑战次数是否足够
                    --[[
                    if self.mLeftFightCount <= 0 then
                        local resource = AnalysisStrResList(self.mElitebattleConfig.addFightNumUseResource)
                        local resCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
                        if resCount <= 0 then
                            ui.showFlashView({parent = self.mParentLayer, image = nil,
                                text = TR("今日挑战次数已用完!")})
                            return
                        end
                    end
                    --]]
                    self.mCurElite = eliteInfo
                    BattleDataCache:setSelectEliteIndex(i)
                    self.mParentLayer:addChild(require("Adventure.EliteDropLayer").new(self.mEliteInfo, eliteInfo, handler(self, self.requestFightInfo)))
                end
            end
        })
        pButton:setScale(Adapter.MinScale)
        pButton:setPressedActionEnabled(false)
        lvItem:addChild(pButton)

        --- 根据状态值判断 13032841495
        if eliteInfo.Flag == 0 then
            local maskImg = cc.Sprite:create("zdjd_26.png")
            --maskImg:setScale(Adapter.MinScale)
            maskImg:setPosition(cc.p(155, 249))
            pButton:addChild(maskImg)

            local chapterName,chapterID = self:getMappingChapterName(eliteModel.needBattleNodeModelID)
            local hintStr = string.format(TR("{ffcc00}需要:通关第%d章"),chapterID - 10)
            local preElite = self:getPreElite(eliteInfo.NodeModelId)
            if preElite then
                if preElite.Flag == 1 then
                    hintStr =  string.format(TR("{ffcc00}通关《%s》"), preElite.model.name)
                end
            end
            print("hintStr = ", hintStr)
            local lblCondition = ui.newLabel({
                text = hintStr,
                size = 20,
                x = (160),
                y = (60),
                font = _FONT_TITLE,
                color = ColorList.ccWhite,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_ALIGN_CENTER,
            })
            --lblCondition:setScale(Adapter.MinScale)
            pButton:addChild(lblCondition)
        end

        local nameBkg = cc.Sprite:create("c_20.png")
        --nameBkg:setScale(Adapter.MinScale)
        nameBkg:setPosition(150, 100)
        pButton:addChild(nameBkg)
        nameBkg:setLocalZOrder(1)

        local lblName= ui.newLabel({
            text = eliteModel.name,
            size = 28,
            x = 100,
            y = 20,
            font = _FONT_TITLE,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        nameBkg:addChild(lblName)

        if eliteInfo.Flag ~= 0 then
            local lblProposeFAP = ui.newLabel({
                text = string.format(TR("推荐战力:") .. eliteModel.proposeFAP),
                size = 22,
                x = 100,
                y = 360,
                font = _FONT_TITLE,
                color = cc.c3b(0xff,0xcc,0x00),
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER,
            })
            nameBkg:addChild(lblProposeFAP)
        end

        -- 可以挑战并且首通奖励没有领取
        if (eliteInfo.Flag == 1 and  eliteInfo.CanDraw == "False") or
                (eliteInfo.Flag == 2 and eliteInfo.CanDraw == "True") then
            local lblFirstPass = ui.newLabel({
                text = TR("首通奖励:"),
                size = 22,
                x = 120,
                y = 60,
                font = _FONT_TITLE,
                color = ColorList.ccWhite,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER,
            })
            --lblFirstPass:setScale(Adapter.MinScale)
            pButton:addChild(lblFirstPass)

            local btnDrawReward = ui.newButton({
                normalImage = "c_106.png",
                position = cc.p(230, 65),
                clickAction = function()
                    if eliteInfo.CanDraw == "False" then
                        local firstReward = AnalysisStrResList(eliteModel.firstReward)
                        self.mParentLayer:addChild(require("Adventure.EliteFirstRewardLayer").new(firstReward))
                        return
                    end
                    self:drawFirstReward(eliteInfo.NodeModelId)
                end,
            })
            --btnDrawReward:setScale(Adapter.MinScale)
            pButton:addChild(btnDrawReward)

            if eliteInfo.CanDraw == "True" then
                local boxFlashLight = cc.Sprite:create("zy_30.png")
                local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
                local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
                local sequence = cc.Sequence:create(spawn1, spawn2)
                boxFlashLight:setPosition(45, 45)
                btnDrawReward:addChild(boxFlashLight, -1)
                boxFlashLight:runAction(cc.RepeatForever:create(sequence))

                local digress = 7.5
                local rotateLeft = cc.RotateTo:create(0.1, -digress)
                local rotateRight= cc.RotateTo:create(0.1, digress)
                local act = cc.Sequence:create(
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    cc.RotateTo:create(0.05, 0),
                    cc.DelayTime:create(1.2))
                btnDrawReward:runAction(cc.RepeatForever:create(act))
            end
        end
        self.mListView:pushBackCustomItem(lvItem)

        -- 缓存关卡按钮, 用于新手引导
        eliteInfo.button = pButton
    end
    self.mListView:forceDoLayout()
    local index = BattleDataCache:getSelectEliteIndex()
    local totalCount = table.maxn(self.mEliteNodeList)
    if totalCount >= 4 then
        local targetIdx = (index and index > 0) and index or nil
        if not targetIdx then
            local lastOpenIdx = 1
            local firstUnstarOpenIdx = nil
            for idx = 1, totalCount do
                local info = self.mEliteNodeList[idx]
                if info and info.Flag ~= 0 then
                    lastOpenIdx = idx
                    if not firstUnstarOpenIdx and (tonumber(info.StarCount) or 0) == 0 then
                        firstUnstarOpenIdx = idx
                    end
                end
            end
            targetIdx = firstUnstarOpenIdx or lastOpenIdx
        end
        targetIdx = math.max(1, math.min(totalCount, targetIdx))

        local firstItem = self.mListView:getItem(0)
        local itemW = (firstItem and firstItem:getContentSize().width > 0) and firstItem:getContentSize().width or (340 * (Adapter.WidthScale or 1))
        local viewW = self.mListView:getContentSize().width
        local innerW = math.max(self.mListView:getInnerContainerSize().width, itemW * totalCount)
        local minOffset = math.min(0, viewW - innerW)
        local centeredX = math.max(0, (targetIdx - 1) * itemW - math.max(0, (viewW - itemW) * 0.5))
        local offset = math.max(minOffset, math.min(0, -centeredX))

        self.mListView:getInnerContainer():setPosition(cc.p(offset, 0))
        self.mListView:runAction(cc.CallFunc:create(function()
            if not tolua.isnull(self.mListView) then
                self.mListView:getInnerContainer():setPosition(cc.p(offset, 0))
            end
        end))
    end
end

--- 刷新当前页面
function EliteLayer:updateLayer()
    self.mLeftFightCount = self.mEliteInfo.FightCount + (self.mEliteInfo.BuyCount - self.mEliteInfo.ConsumeBuyCount)
    self.mLabelGetReward:setString(string.format("%d",  self.mLeftFightCount))
    if self.mLabelResetHint and not tolua.isnull(self.mLabelResetHint) then
        local countEnd = self.mLabelGetReward:getPositionX() + (self.mLabelGetReward:getContentSize().width or 36) + 12
        self.mLabelResetHint:setPositionX(math.max(635, countEnd))
    end
    self:refershListView()


    --检测是否有妖王
    --- 刷新战斗节点列表
    local bossId = BattleDataCache:getTriggerBossId()
    if bossId then
        local effect = ui.newEffect({
            parent = self.mParentLayer,
            effectName = "effect_ui_yaowanglaixi",
            position = Adapter.AutoPos(568, 320),
            loop = false,
            endRelease = true,
            startListener = function()
                --self.mBkgLayer.mCloseButton:setVisible(false)
                playEffect("sound_yaowanglaixi.mp3")
            end,
            completeListener = function()
                --self.mBkgLayer.mCloseButton:setVisible(true)
                self.mParentLayer:addChild(require("Adventure.BossAppearLayer").new(bossId))
            end
        })
        effect:setScale(Adapter.MinScale)

        --用layer屏蔽点击事件
        local layer = cc.Layer:create()
        layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
        layer:setTouchEnabled(true)
        layer:registerScriptTouchHandler(function( ... )
            return true
        end)
        effect:addChild(layer)

    else
        -- 检查限时任务
        TimedTask:checkForNotice()
    end

end

function EliteLayer:updateBattleInfo(info)
    self.mEliteInfo.BuyCount = info.BuyCount
    self.mEliteInfo.FightCount = info.FightCount
    self.mEliteInfo.RefreshCount = info.RefreshCount
    self.mEliteInfo.FreeRefreshCount = info.FreeRefreshCount or info.RefreshCount
    self.mEliteInfo.ConsumeBuyCount = info.ConsumeBuyCount
    self.mEliteInfo.CanFightTime = info.CanFightTime
    self.mLeftFightCount = self.mEliteInfo.FightCount + (self.mEliteInfo.BuyCount - self.mEliteInfo.ConsumeBuyCount)
    self.mLabelGetReward:setString(string.format("%d",  self.mLeftFightCount))
    if self.mLabelResetHint and not tolua.isnull(self.mLabelResetHint) then
        local countEnd = self.mLabelGetReward:getPositionX() + (self.mLabelGetReward:getContentSize().width or 36) + 12
        self.mLabelResetHint:setPositionX(math.max(635, countEnd))
    end
end

function EliteLayer:getMappingChapterName(id)
    require("Config.BattleNodeModel")
    require("Config.BattleChapterModel")
    local battleNode = BattleNodeModel.items[id]
    if battleNode then
        local chapterModel = BattleChapterModel.items[battleNode.chapterModelID]
        if chapterModel then
            return chapterModel.name,chapterModel.ID
        end
    end
    return ""
end

function EliteLayer:isEliteNodeOpen(elite)
    --- 优先判断等级是否满足
    local player = NetworkResData:getPlayerInfo()
    if player.Lv < elite.model.needLV then
        ui.showFlashView({parent = self.mParentLayer, image = nil,
            text = string.format("Đạt Lv%d để mở khóa", elite.model.needLV)})
        print("等级不够")
        return false
    end
    --- 根据状态值判断
    if elite.Flag == 0 then
        print("未解锁")
        return false
    end

    --- 第一个节点只要满足等级和战役章节通过即可
    local preElite = self:getPreElite(elite.NodeModelId)
    if preElite and preElite.Flag == 1 then
        print("通关上一个精英节点后开启")
        ui.showFlashView({parent = self.mParentLayer, image = nil,
            text = TR("通关上一个精英节点后开启")})
        return false
    end

    return true
end

function EliteLayer:getPreElite(nodeModelId)

    if table.maxn(self.mEliteNodeList) < 2 then
        return nil
    end
    for i = 1, table.maxn(self.mEliteNodeList) do
        local v = self.mEliteNodeList[i]
        if v.NodeModelId == nodeModelId then
            return self.mEliteNodeList[i-1]
        end
    end
    return nil
end

function EliteLayer:updateEliteNodeList(currentNode, nextNode)
    for k, v in pairs(self.mEliteNodeList) do
        if v.NodeModelId == currentNode.NodeModelId then
            v.Flag = currentNode.Flag
            v.PassTime = currentNode.PassTime
        end
        if v.NodeModelId == nextNode.NodeModelId then
            v.Flag = nextNode.Flag
            v.PassTime = nextNode.PassTime
        end
    end
end

----------------------------------------------------
----网络请求和响应
----------------------------------------------------
--- 获取精英战役的节点信息列表
function EliteLayer:requestEliteNodeList()
    LoadingWait:begin(self.mParentLayer)
    --@ Int32：为1，则返回战役信息
    --@ Int32：为1，则返回节点列表
    HttpRequest("EliteBattle", "GetBattleInfo", {1, 1}, handler(self, self.responseEliteNodeList))
end
function EliteLayer:responseEliteNodeList(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end

    if response and response.Status == 0 and response.Value then
        self.mEliteNodeList = clone(response.Value.NodeList)
        self.mEliteInfo =clone(response.Value.BattleInfo)
        self:updateLayer()
        -- 执行该页面当前的新手引导
        self:executeGuide()
    else
        print("no eliteList info")
        self.mEmptyHintSprite = cc.Sprite:create("c_136.png")
        self.mEmptyHintSprite:setPosition(cc.p(1136 / 2, 320))
        self.mParentLayer:addChild(self.mEmptyHintSprite)
        local lableNoBossHint = ui.newLabel({
            text = TR("没有获取到精英关卡信息"),
            x = 435,
            y = 130,
            font = _FONT_TITLE,
            size = 32,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER
        })
        self.mEmptyHintSprite:addChild(lableNoBossHint)
    end
end

function EliteLayer:requestFightInfo()
    local textString = ""
    if self.mLeftFightCount <= 0 then
        local resource = AnalysisStrResList(self.mElitebattleConfig.addFightNumUseResource)
        local resCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
        local props = GoodsModel.items[resource[1].modelId]
        textString = string.format(TR("花费: {%s}{6c0101}X%d {000000}挑战一次\n拥有:{%s}{6c0101}X%d"),"db_"..props.pic..".png",
            resource[1].count, "db_"..props.pic..".png", resCount)
        self.mLayerHint = MessageBoxLayer.new({
            bgImage = "c_43.png",
            content = textString,
            --contentPos = cc.p(573/2, 420),
            title = TR("精英挑战"),
            leftBtnTitle = TR("取消"),
            rightBtnTitle = TR("确定"),
            leftBtnCallback = function()
                self.mParentLayer:removeChild(self.mLayerHint)
                self.mLayerHint = nil
            end,
            rightBtnCallback = function()
                self:requestFightByProps(ConsumeType.props, self.mCurElite)
                self.mParentLayer:removeChild(self.mLayerHint)
                self.mLayerHint = nil
            end
        })
        self.mParentLayer:addChild(self.mLayerHint, 128)
        return
    end
    LoadingWait:begin(self.mParentLayer)
    --[[ 参数顺序说明:
    --@ Int32:挑战的节点
    --]]
    BattleDataCache:setEliteNodeId(self.mCurElite.NodeModelId)
    HttpRequest("EliteBattle", "GetFightInfo", {self.mCurElite.NodeModelId}, handler(self, self.responseFightInfo))
end
function EliteLayer:responseFightInfo(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end

    if response and response.Status == 0 and response.Value then

        local display = getBattleDisplayInfo(BattleType.eElite, self.mCurElite.Flag == 2)

        require("ComBattle.BattleEntry"):startBattle({
            data = response.Value.FightInfo,
            mapId = ConfigFunc:getBattleNodeBgList(self.mCurElite.NodeModelId),
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            callback = function(result, layer)
                local scene = cc.Director:getInstance():getRunningScene()
                if scene then
                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eElite), 255)
                end
            end})
    end
end

function EliteLayer:requestFightByProps(type, eliteInfo)
    LoadingWait:begin(self.mParentLayer)
    self.mCurElite = eliteInfo
    HttpRequest("EliteBattle", "BuyFightCount", {type}, handler(self, self.responseFightByProps))
end

function EliteLayer:responseFightByProps(response)
    if tolua.isnull(self) then
        LoadingWait:ends()
        return
    end
    if response and response.Status == 0 and response.Value then
        self:updateBattleInfo(response.Value.BattleInfo)
        BattleDataCache:setEliteNodeId(self.mCurElite.NodeModelId)
        HttpRequest("EliteBattle", "GetFightInfo", {self.mCurElite.NodeModelId}, handler(self, self.responseFightInfo))
    else
        LoadingWait:ends()
    end
end

function EliteLayer:drawFirstReward(eliteId)
    LoadingWait:begin(self.mParentLayer)
    HttpRequest("EliteBattle", "DrawFirstReward", {eliteId}, handler(self, self.responseDrawFirstReward))
end

function EliteLayer:responseDrawFirstReward(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self.mEliteFirstPassRewardLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("首通奖励"),
            closeBtnImage = "",
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function(target)
                if self.mEliteFirstPassRewardLayer then
                    self.mEliteFirstPassRewardLayer:removeFromParent()
                    self.mEliteFirstPassRewardLayer = nil
                end
            end
        })
        self.mParentLayer:addChild(self.mEliteFirstPassRewardLayer)
        self.mEliteFirstPassRewardLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList)
        self:updateEliteList(response.Value.NodeInfo)
    end
end

function EliteLayer:updateEliteList(nodeInfo)
    for i = 1, table.maxn(self.mEliteNodeList) do
        if self.mEliteNodeList[i].NodeModelId == nodeInfo.NodeModelId then
            self.mEliteNodeList[i].CanDraw = nodeInfo.CanDraw
            break
        end
    end
    self:refershListView()
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function EliteLayer:executeGuide()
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
        if eventId == 215 then -- 箭头指向第一关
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
function EliteLayer:getGuideCrystalRect(eventId)
    if eventId == 215 then -- 箭头指向第一关
        if self.mEliteNodeList and #self.mEliteNodeList > 0 then
            return getControlWorldSpaceRect(self.mEliteNodeList[1].button)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function EliteLayer:getClickRect(eventId)
    if eventId == 215 then -- 箭头指向“精英关卡”页签
        if self.mEliteNodeList and #self.mEliteNodeList > 0 then
            return getControlWorldSpaceRect(self.mEliteNodeList[1].button)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function EliteLayer:nextStep(eventId, guideId)
    if eventId == 215 then -- 箭头指向第一关
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return EliteLayer


