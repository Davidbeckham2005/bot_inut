--[[
    AutoAdventure.lua
    描述：自动战斗功能
    创建人：xiaoxiang
    创建时间：2015.4.21
-- ]]

local AutoAdventure = {}

--计时时间 3秒
local CountDown = 3

--是否自动战斗
local autoFlag = false

--当前搜索星数
local curStarLv = 1
--最大搜索星数
local maxStarLv

--第一次初始化需要跳转到未挑战关卡
local firstInit = false
--是否需要从头开始搜寻战役节点
local needLookBack = true

--自动战斗搜索的章节
local maxChapter = 1

--
local playerID
local BattleDataCache

--保存下是是否触发了boss
local ifBoss
--保存下是否触发了限时商店
local ifTrader
--是否是噩梦副本的自动推图
local isNightmare

--[[
    初始化自动战斗功能
    参数：isWinFight 是否战斗胜利
         addCall 计时结束执行函数

    返回值：node  计时描述界面
    isNightmare:是否是噩梦副本
]]
function AutoAdventure:init( isWinFight,dropBoxButton,addCall,parent, onCallback,isNightmare)
    --玩家id
    playerID = NetworkResData:getPlayerInfo().PlayerId
    -- body
    local node = cc.Node:create()
    --模块是否开放
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleAutomatic)
    if not isOpen then
        return node
    end

    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 271 or  eventId == 273 then
             return node
        end
    end

    self.parent = parent
    self.addCall = addCall
    self.onCallback = onCallback
    --创建checkbox
    local checkBox = ccui.CheckBox:create()
    checkBox:loadTextureBackGround("c_48.png")
    checkBox:loadTextureBackGroundSelected("c_48.png")
    checkBox:loadTextureFrontCross("c_47.png")
    node:addChild(checkBox)
    checkBox:setScale(Adapter.MinScale)

   --  --需要个扩散效果提示玩家
   --  local effectLabel = ui.newLabel({
   --          -- text = TR("自动开战"),
   --          text = TR(""),
   --          font = _FONT_TITLE,
   --          size = 24,
   --          needOutLine = true,
   --          outlineColor = ColorList.ccWhite,
   --      })
   --  effectLabel:setPosition(Adapter.AutoPos(effectLabel:getContentSize().width * 0.7,-5))
   --  effectLabel:setScale(Adapter.MinScale)
   --  effectLabel:setOpacity(0.6 * 255)
   --  --effectLabel:setAnchorPoint(cc.p(0,0.5))
   --  node:addChild(effectLabel)
   --  local a1 = cc.ScaleTo:create(1,1.5)
   --  local a2 = cc.FadeOut:create(1)
   -- -- effectLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(a1,a2)))
   --  effectLabel:runAction(a1)
   --  effectLabel:runAction(a2)

    --创建倒计时的label
    local textLabel = ui.newLabel({
            text = TR("自动开战"),
            font = _FONT_TITLE,
            size = 24,
            needOutLine = true,
        })
    textLabel:setPosition(Adapter.AutoPos(textLabel:getContentSize().width * 0.3, -5))
    textLabel:setScale(Adapter.MinScale)
    textLabel:setAnchorPoint(cc.p(0,0.5))
    node:addChild(textLabel)

    self.textLabel = textLabel

    local timeLeft = CountDown + 1

    local function createActionRun()
        if GuideMng:haveGuide() then
            self.textLabel:setString(TR("提示:新手引导"))
            return
        end
        -- body
        --开始计时
        local a1 = cc.DelayTime:create(1)
        local a2 = cc.CallFunc:create(function()

            if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum then
                node:stopAllActions()
                self.textLabel:setString(TR("Không đủ Thể Lực"))
                showStaOrVitNotEnough(ResourcetypeSub.eVIT)
                return
            end
            timeLeft = timeLeft - 1
            textLabel:setString(timeLeft .. TR("秒后开战"))
            if timeLeft <= 0 then
                node:stopAllActions()
                --第一次初始化 curstart lv 为 1星
                if firstInit then
                    curStarLv = 1
                    --maxChapter = 1
                    --需要从当前的章节开始
                    local fightInfo = clone(BattleDataCache:getFightInfo())
                    local chapterList = BattleDataCache:readChapterList()
                    for i = 1, table.maxn(chapterList) do
                        if chapterList[i].ChapterModelId == fightInfo.chapter.ChapterModelId then
                            maxChapter = i
                            break
                        end
                    end

                    if maxChapter == 1 then
                        needLookBack = false
                    else
                        needLookBack = true
                    end
                else
                    --战斗失败，提升星级
                    if not isWinFight then
                        local fightInfo = clone(BattleDataCache:getFightInfo())
                        curStarLv = fightInfo.startCount + 1
                    end
                end

                --找到需要挑战的信息
                local info = self:getNeedChallengeInfo()

                if info then
                    --无新手引导
                    if not GuideMng:haveGuide() then
                        self:startFight(info)
                    else
                        self.textLabel:setString(TR("提示:新手引导"))
                    end
                else
                    self.textLabel:setString(TR("无法继续挑战"))
                end
            else

            end
        end)
        local a3 = cc.Sequence:create(a1, a2)
        node:runAction(cc.RepeatForever:create(a3))
    end

    checkBox:addEventListener(function( instance,event )
        -- body
        if event == 0 then
            createActionRun()
            autoFlag = true
            --
            firstInit = true
        else
            node:stopAllActions()
            timeLeft = CountDown + 1
            autoFlag = false
            textLabel:setString(TR("自动开战"))
            --
            firstInit = false
        end
        if not GuideMng:haveGuide() then
           local _ = self.onCallback and self.onCallback(autoFlag)
        end
    end)

    --恢复默认状态
    checkBox:setSelected(autoFlag)

    if not GuideMng:haveGuide() then
        local _ = self.onCallback and self.onCallback(autoFlag)
    end

    --帮玩家领取地图宝箱奖励
    self.node = node
    self.callA = function()
        -- body
        node:stopAllActions()
    end
    self.callB = function()
        -- body
        if autoFlag then
            createActionRun()
        end
    end

    if autoFlag then
        --需要首先获取所有的章节的节点信息
        self:requestAllNodeList(function()
            createActionRun()
            --打开固定宝箱
            --修改為升級按鈕
            if dropBoxButton and NetworkResData:lvIsUpdate() then
                dropBoxButton.mClickAction()
            end
        end)
    else
        --也需要获取节点信息
        self:requestAllNodeList(function()

        end)
    end

    self.battleFlag = false
    node:registerScriptHandler(function(event)
        if event == "cleanup" and not self.battleFlag then
            autoFlag = false
        end
        if event == "cleanup" then
            firstInit = false
            self.node = nil
        end
    end)

    --设置下返回的标志
    BattleDataCache:setAutoBackFlag(autoFlag)

    return node
end

function AutoAdventure:runAutoFight()
    if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum then
        autoFlag = false
        if self.node and not tolua.isnull(self.node) then
            self.node:stopAllActions()
        end
        if self.textLabel and not tolua.isnull(self.textLabel) then
            self.textLabel:setString("Không đủ Thể Lực")
        end
        showStaOrVitNotEnough(ResourcetypeSub.eVIT)
        return
    end

    if firstInit then
        --初始化数据
        curStarLv = 1
        --maxChapter = 1
        --需要从当前的章节开始
        local fightInfo = clone(BattleDataCache:getFightInfo())
        local chapterList = BattleDataCache:readChapterList()
        for i = 1, table.maxn(chapterList) do
            if chapterList[i].ChapterModelId == fightInfo.chapter.ChapterModelId then
                maxChapter = i
                break
            end
        end

        if maxChapter == 1 then
            needLookBack = false
        else
            needLookBack = true
        end

        firstInit = false
    end

    --找到需要挑战的信息
    local info = self:getNeedChallengeInfo()
    if info then
        self.node:stopAllActions()
        self:startFight(info)
    else
        --self.textLabel:setString(TR("提示:没有可挑战的关卡"))
        ui.showFlashView({parent = nil, text = TR("提示:没有可挑战的关卡")})
    end
end

--检测是否有妖王 或者限时商店
function AutoAdventure:eventCheck()
    -- body
    --检测限时商店
    local isTrader = BattleDataCache:getIsTriggerTrader()
    if isTrader then
        self.parent:addChild(require("Store.LimitStoreHintLayer").new(function( layer )
            -- body
            if layer then
                layer:removeFromParent()
            end
        end))

        ifTrader = true
    else
        --print("没有商店")
    end
    --检测妖王来袭
    local bossId = BattleDataCache:getTriggerBossId()
    if bossId and bossId > 0 then
        --显示妖王来袭的特效
        local effect = ui.newEffect({
            parent = self.parent,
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
                if self.parent and not tolua.isnull(self.parent) then
                    self.parent:addChild(require("Adventure.BossAppearLayer").new(bossId))
                end
            end
        })
        effect:setScale(Adapter.MinScale)

        --用layer屏蔽点击事件
        local layer = cc.Layer:create()
        layer:setContentSize(cc.Director:getInstance():getWinSize())
        layer:setTouchEnabled(true)
        layer:registerScriptTouchHandler(function( ... )
            return true
        end)
        effect:addChild(layer)

        ifBoss = true
    else

        --print("没有妖王")

    end
end

function AutoAdventure:getEvent()
    -- body
    local r1,r2 = ifBoss,ifTrader
    ifBoss,ifTrader = false,false
    return r1,r2
end


--检测是否有宝箱奖励
function AutoAdventure:drawBox()
    local fightInfo = clone(BattleDataCache:getFightInfo())
    --ModelData chapter
    fightInfo.chapter.ModelData = clone(BattleChapterModel.items[fightInfo.chapter.ChapterModelId])

    --需要从缓存中更新玩家当前章节的星数和宝箱领取状况
    local chapterList = BattleDataCache:readChapterList()
    for i = 1, table.maxn(chapterList) do
        if fightInfo.chapter.ChapterModelId == chapterList[i].ChapterModelId then
            for k,v in pairs(chapterList[i]) do
                fightInfo.chapter[k] = v
            end
            break
        end
    end
    --宝箱a
    if not fightInfo.chapter.IfDrawBoxA
        and fightInfo.chapter.StarCount >= fightInfo.chapter.ModelData.boxANeedStar
        and fightInfo.chapter.ModelData.boxANeedStar ~= 0 then
            self:requsetDrawBox(fightInfo.chapter.ModelData.boxAID)
        return
    end
    --宝箱b
    if not fightInfo.chapter.IfDrawBoxB
        and fightInfo.chapter.StarCount >= fightInfo.chapter.ModelData.boxBNeedStar
        and fightInfo.chapter.ModelData.boxBNeedStar ~= 0
        then

        self:requsetDrawBox(fightInfo.chapter.ModelData.boxBID)

        return
    end
    --宝箱c
    if not fightInfo.chapter.IfDrawBoxC
        and fightInfo.chapter.StarCount >= fightInfo.chapter.ModelData.boxCNeedStar
        and fightInfo.chapter.ModelData.boxCNeedStar ~= 0
        then

        self:requsetDrawBox(fightInfo.chapter.ModelData.boxCID)

        return
    end


    self:eventCheck()

end

--请求服务器领取宝箱
function AutoAdventure:requsetDrawBox( boxId )
    -- body
    local fightInfo = clone(BattleDataCache:getFightInfo())
    LoadingWait:begin(self.parent)
    self.callA()
    HttpRequest(isNightmare and "Nightmare" or "Battle", "DrawBox", {fightInfo.chapter.ChapterModelId, boxId}, function(response)
        LoadingWait:ends()
        if not self.parent or tolua.isnull(self.parent) then return end
        self.callB()
        if response and response.Status == 0 and response.Value then
            BattleDataCache:updateChapterInfo(response.Value.Chapter)
            if response.Value then
                self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("宝箱奖励"),
                    closeBtnImage = "",
                    middleBtnTitle = TR("确定"),
                    middleBtnCallback = function(target)
                        if self.mMessageBoxLayer then
                            self.mMessageBoxLayer:removeFromParent()
                            self.mMessageBoxLayer = nil
                        end
                    end,
                })
                self.parent:addChild(self.mMessageBoxLayer)
                self.mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil,
                    function( ... )
                        -- body
                    end
                )
                self:eventCheck()
            end
        end
    end)
end


--检测关卡信息是否有效
function AutoAdventure:infoAvailable( info, allowSameNode )
    local fightInfo = clone(BattleDataCache:getFightInfo())
    --挑战关卡不能是当前的关卡 (unless fallback pass when no other node is available)
    if not allowSameNode and fightInfo and fightInfo.nodeInfo and info.nodeInfo.NodeModelId == fightInfo.nodeInfo.NodeModelId then
        return false
    end

    if not info.nodeInfo or not info.nodeInfo.ModelData then
        return false
    end

    -- body
    if  --挑战次数
        (info.nodeInfo.FightCount or 0) < (info.nodeInfo.ModelData.fightNumMax or 999)
        --挑战的星级不能超过关卡最大星级
        and (isNightmare and (info.startCount == 0) or (info.startCount <= info.nodeInfo.ModelData.starCount))
        --挑战星级不能超过节点当前星级 + 1
        and info.startCount <= (info.nodeInfo.StarCount or 0) + 1
        then
        return true
    end

end




--开始战斗
function AutoAdventure:startFight( info ,parent, retryCount)
    retryCount = tonumber(retryCount) or 0
    --检测背包
    if not checkBagSpace({expantCallback = function()
    end,switchType = 1,callback = function()
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
    end})

    then
        autoFlag = false
        if self.node and not tolua.isnull(self.node) then
            self.node:stopAllActions()
        end
        if self.textLabel and not tolua.isnull(self.textLabel) then
            self.textLabel:setString(TR("提示:背包已满"))
        end
        return
    end

    -- body
    LoadingWait:begin(self.parent)
    BattleDataCache:setFightInfo(info)

    self.mChapter = info.chapter
    self.mSelectFightNode = info.nodeInfo
    local starLv = info.startCount

    local scene = cc.Director:getInstance():getRunningScene()

    HttpRequest(isNightmare and "Nightmare" or "Battle","GetFightInfo", {self.mChapter.ChapterModelId, self.mSelectFightNode.NodeModelId, starLv},
        function(response)
            LoadingWait:ends()
            if response and response.Status == 0 then
                --成功进入下一关
                self.battleFlag = true
                if self.addCall then
                    self.addCall()
                end
                local isPassed = self.mSelectFightNode.StarCount >= starLv
                local needChat = self.mSelectFightNode.StarCount == 0 and not isNightmare
                print("self.mSelectFightNode.StarCount", self.mSelectFightNode.StarCount)

                local tempFightNodeId = self.mSelectFightNode.NodeModelId
                local _data, _guider
                local modelFile = string.format("ComBattle.Script.BattleScript%d", tempFightNodeId)
                local nodeCfg = (not isNightmare) and BattleNodeModel.items[tempFightNodeId] or nil
                local guideType = nodeCfg and nodeCfg.guideType or 0

                if not guideType or guideType == 0 then  -- 没有剧情
                _data = response.Value.FightInfo
                elseif guideType == 1 then -- 全剧情
                _data = (self.mSelectFightNode.Flag == 1) and require(modelFile) or response.Value.FightInfo
                elseif  guideType == 2 then -- 半剧情
                _data = (self.mSelectFightNode.Flag == 1) and require(modelFile) or nil
                end
                -- 确保下战斗数据不为空
                if not _data or self.mNightmare then
                    _data = response.Value.FightInfo
                end

                if not tolua.isnull(scene) then
                    scene:removeAllChildren()
                end

                GuideMng:showDialogGuide(display.getRunningScene(), GuideTriggerType.echapteropen, self.mChapter.ChapterModelId, function()
                    local  displayInfo = getBattleDisplayInfo(BattleType.eNormal, isPassed)
                    displayInfo.tuoguan.state = 2
                    require("ComBattle.BattleEntry"):startBattle({
                        data = _data,
                        skip = displayInfo.skip,
                        tuoguan = displayInfo.tuoguan,
                        skill = displayInfo.skill,
                        mapId = ConfigFunc:getBattleNodeBgList(self.mSelectFightNode.NodeModelId),
                        forceSkip = needChat and (self.mSelectFightNode.NodeModelId == 1111 or
                                self.mSelectFightNode.NodeModelId == 1112 or self.mSelectFightNode.NodeModelId == 1113),
                        beforeBattleFunc = function(layer, cb)
                            GuideMng:showDialogGuide(layer, GuideTriggerType.eBattleNodeOrdinalStar, tempFightNodeId, cb)
                        end,
                        callback = function(result)
                            local scene = cc.Director:getInstance():getRunningScene()
                            if scene then
                                GuideMng:showDialogGuide(display.getRunningScene(), GuideTriggerType.eBattleNodeOrdinalEnd, tempFightNodeId, function()
                                    local callback = BattleDataCache:getCallback()
                                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, isNightmare and BattleType.eNightmare or BattleType.eNormal, callback), 255)
                                end)
                            end
                        end
                    })
                    -----
                    autoFlag = true
                end)
            else
                if response and response.Status ~= -1119 and response.Status ~= -1129 and response.Status ~= -1127 and retryCount < 2 and autoFlag and self.node and not tolua.isnull(self.node) then
                    self.node:runAction(cc.Sequence:create(
                        cc.DelayTime:create(1.5),
                        cc.CallFunc:create(function()
                            if autoFlag then
                                self:startFight(info, parent, retryCount + 1)
                            end
                        end)
                    ))
                    return
                end
                if self.node then
                    local hintStr = ""
                    if response and response.Status == -1119 then
                        hintStr = TR("提示:玩家体力不足")
                    elseif response and (response.Status == -1129 or response.Status == -1127) then
                        hintStr = TR("提示:章节未开放")
                    else
                        hintStr = TR("提示:数据错误")
                    end
                    if self.textLabel and not tolua.isnull(self.textLabel) then
                         self.textLabel:setString(hintStr)
                    else
                        ui.showFlashView({text = hintStr})
                    end
                end
            end
        end)
end

function AutoAdventure:isAutoAdventure( ... )
    -- body
    if  NetworkResData:getPlayerInfo().PlayerId ~= playerID then
        playerID = NetworkResData:getPlayerInfo().PlayerId
        autoFlag = false
    end


    return autoFlag
end

local price
local currentNUm
--冒险界面需要自动战斗界面
function AutoAdventure:popupPanel( parent,onCloseCallback,chapterID)

    --需要从当前章节开始
    local chapterList = BattleDataCache:readChapterList()
    for i = 1, table.maxn(chapterList) do
        if chapterList[i].ChapterModelId == chapterID then
            maxChapter = i
            break
        end
    end

    --玩家id
    playerID = NetworkResData:getPlayerInfo().PlayerId


    local layer
    layer = require("Common.CommonPopLayer").new({
        Title = TR("自动战斗"),
        CloseCallback = function( ... )
            -- body
            if onCloseCallback then
                onCloseCallback()
            end
            layer:removeFromParent()
        end,
    })
    --layer:setLocalZOrder(10)
    local w,h = layer.mBgSize.width,layer.mBgSize.height
    --设置一下关闭按钮的位置
    --layer.mCloseButton:setPosition(w * 0.92,h * 0.88)

    self.node = layer

    if parent then
        parent:addChild(layer)
    else
        cc.Director:getInstance():getRunningScene():addChild(layer)
    end
    self.parent = parent

    --描述字符串
    local textLabel = ui.newLabel({
            text = TR("自动战斗开始,系统将自动挑战未战胜的节点"),
            color = ColorList.ccBlack,
            size = 22,
        })
    --textLabel:setMaxLineWidth(300)
    textLabel:setPosition(cc.p(w * 0.5,h * 0.85))
    layer.mBgSprite:addChild(textLabel)

    --两个横杠背景图
    local lineBg1 = cc.Sprite:create("zy_35.png")
    local lineBg2 = cc.Sprite:create("zy_36.png")
    layer.mBgSprite:addChild(lineBg1)
    layer.mBgSprite:addChild(lineBg2)
    lineBg1:setPosition(w * 0.5,h * 0.72)
    lineBg2:setPosition(w * 0.5,h * 0.55)


    --显示玩家的体力
    local vitLabel = ui.newLabel({
            text = TR("体力:") .. "{bc0101}" .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT),
            color = ColorList.ccBlack,
            size = 22,
        })

    vitLabel:setPosition(cc.p(w * 0.5,h * 0.28))
    layer.mBgSprite:addChild(vitLabel)

    -- --显示提示玩家是否VIP能使用高级挂机 eSeniorBattleAutomatic
    -- local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eSeniorBattleAutomatic)
    -- local vipLv = ModuleSubModel.items[ModuleSub.eSeniorBattleAutomatic].advancedOpenVIPLv
    -- local vipLable  = ui.newLabel({
    --         text = isOpen and TR("已开启高级推图,不用进战斗,推图轻松,试试吧") or "VIP" .. vipLv .. TR("可使用高级推图,不用进战斗,推图更轻松"),
    --         color = ColorList.ccBlack,
    --         size = 20,
    --     })
    -- vipLable:setPosition(cc.p(w * 0.5,h * 0.4))
    -- layer.mBgSprite:addChild(vipLable)

    --显示玩家的体力丹数量
    --[[local vitPointLabel = ui.newLabel({
            text = TR("拥有"),
            color = ColorList.ccBlack,
            size = 22,
        })
    layer.mBgSprite:addChild(vitPointLabel)
    vitPointLabel:setPosition(cc.p(w * 0.6,h * 0.5))]]

    local vitIcon = cc.Sprite:create("dj_" .. GoodsModel.items[16030006].pic .. ".png")
    layer.mBgSprite:addChild(vitIcon)
    vitIcon:setPosition(cc.p(w * 0.2,h * 0.72))
    vitIcon:setScale(0.7)

    --体力丹的数量
    local vitPointCountLabel = ui.newLabel({
            text = "x " .. NumberToBigUnit(NetworkResData:getGoodsCountByModelId(16030006)),
            color = ColorList.ccWhite,
            size = 24,
            needOutLine = true,
        })
    layer.mBgSprite:addChild(vitPointCountLabel)
    vitPointCountLabel:setAnchorPoint(cc.p(0,0.5))
    vitPointCountLabel:setPosition(cc.p(w * 0.2 + 40,h * 0.72))

    --使用体力丹的按钮
    local useVitBt = ui.newButton({
              normalImage = "c_8.png",
                text = TR("使用"),
                fontSize = 26,
                needOutLine = true,
                position = cc.p(w * 0.75,h * 0.72),
                clickAction = function(parameters)
                    AutoAdventure:useVit(function( ... )
                        -- body
                        vitLabel:setString(TR("体力:") .. "{bc0101}" .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT))
                        vitPointCountLabel:setString("x " .. NumberToBigUnit(NetworkResData:getGoodsCountByModelId(16030006)))
                        --diamondLable:setString(price)
                    end)
            end
        })
     layer.mBgSprite:addChild(useVitBt)

    --显示玩家的钻石数量
    local diamondIcon = cc.Sprite:create("dj_" .. GoodsModel.items[16030006].pic .. ".png")
    diamondIcon:setPosition(cc.p(w * 0.2,h * 0.55))
    layer.mBgSprite:addChild(diamondIcon)
    diamondIcon:setScale(0.7)
    self.my_icon = diamondIcon


    local diamondLable = ui.newLabel({
            text =  "{db_1111.png}" .. NumberToBigUnit(NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond)),
            --color = ColorList.ccBlack,
            needOutLine = true,
            size = 24,
        })
    diamondLable:setAnchorPoint(cc.p(0,0.5))
    diamondLable:setPosition(cc.p(w * 0.2 - 20,h * 0.55))
    layer.mBgSprite:addChild(diamondLable)

    self.my_icon:setAnchorPoint(cc.p(0,0.5))
    self.my_icon:setPosition(cc.p(w * 0.2 - 20 + diamondLable:getContentSize().width,h * 0.55))

    --购买体力丹按钮
     local buyVitBt = ui.newButton({
              normalImage = "c_8.png",
                text = TR("购买"),
                fontSize = 26,
                needOutLine = true,
                position = cc.p(w * 0.75,h * 0.55),
                clickAction = function(parameters)
                    AutoAdventure:buyVit(function( ... )
                        -- body
                        vitLabel:setString(TR("体力:") .. "{bc0101}" .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT))
                        vitPointCountLabel:setString("x " .. NumberToBigUnit(NetworkResData:getGoodsCountByModelId(16030006)))
                        diamondLable:setString(price .. "{db_1111.png}/")
                        self.my_icon:setPosition(cc.p(w * 0.2 - 20 + diamondLable:getContentSize().width,h * 0.55))
                    end)
                end
        })
     layer.mBgSprite:addChild(buyVitBt)

     --- 检查体力是否足够
    --[[if self.mPlayerInfo.VIT < fightCount * self.mVITConsume then
        showStaOrVitNotEnough(ResourcetypeSub.eVIT, function()
            self.mLabelSpendHp:setString(tostring(NetworkResData:getPlayerInfo().VIT))
            if self.mRefreshVIT then
                self.mRefreshVIT()
            end
        end)
        return false
    end]]

    --开启自动战斗按钮
    local bt
    bt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("自动战斗"),
        fontSize = 26,
        needOutLine = true,
        position = cc.p(w * 0.5,h * 0.15),
        clickAction = function(parameters)
            if not tolua.isnull(bt.guideLayer) then
                bt.guideLayer:removeFromParent()
            end
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)
                if eventId == 1643 then  -- 挂机->指向挂机按钮
                    GuideMng:addGuideOrdinal(otherGuideId)
                end
            end
            -- 取消 高级高级功能
            -- --是否可以使用高级挂机
            -- local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eSeniorBattleAutomatic)
            -- if isOpen then
            --     --开始高级挂机
            --     self:seniorAutoBattle(parent,chapterID)
            --     layer:removeFromParent()
            --     return
            -- end

            --模块是否开放
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleAutomatic)
            if not isOpen then
                ui.showFlashView({parent = nil, text = retInfo.openMessage,})
                return
            end

            --开始自动战斗  从第一个章节的节点开始
            local chapterList = BattleDataCache:readChapterList()
            local info_
            for i = 1, table.maxn(chapterList) do
                local chapter = chapterList[i]
                if chapter then
                    local temp,nodelist = BattleDataCache:readBattleNodes(chapter.ChapterModelId)
                    if nodelist then
                        info_ = {chapter = chapter, nodeInfo = nodelist[1], startCount = 1}
                        break
                    else
                        --ui.showFlashView({parent = nil, text = TR("章节") .. chapter.ChapterModelId .. TR("没有关卡信息")})
                    end
                end
            end

            if not info_ then
                ui.showFlashView({parent = nil, text = TR("没有关卡信息")})
                return
            end

                --
                firstInit = true

                --第一次初始化 curstart lv 为 1星
                if firstInit then
                    if maxChapter == 1 then
                        needLookBack = false
                    else
                        needLookBack = true
                    end
                    curStarLv = 1
                    --maxChapter = 1
                end

                firstInit = false

                --找到需要挑战的信息
                --这里把当前关卡设置为Nil
                BattleDataCache:setFightInfo(nil)
                local info = AutoAdventure:getNeedChallengeInfo()

                if info then
                    dump("AAAAAA33333")
                    --检测背包状态
                     if not checkBagSpace({expantCallback = function()

                        end})
                        then
                            return
                        end

                    AutoAdventure:startFight(info,parent)
                else
                    --
                    ui.showFlashView({parent = nil, text = TR("没有可以挑战的关卡"),})
                end
        end,
    })
    layer.mBgSprite:addChild(bt)


    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 1643 then  -- 挂机->指向挂机按钮
            local block =require("Guide.GuideLayer").new({})
            layer:addChild(block)

            bt:runAction(cc.Sequence:create(
                cc.DelayTime:create(0.8),
                cc.CallFunc:create(function()
                    if not tolua.isnull(block) then
                        block:removeFromParent()
                    end
                    bt.guideLayer = require("Guide.GuideLayer").new({
                        eventID          = eventId,
                        getCrystalRectCb = function ()
                            return getControlWorldSpaceRect(bt)
                        end,
                        getClickRectCb   = function ()
                            return getControlWorldSpaceRect(bt)
                        end,
                        getHintPosCb     = function()
                            return cc.p(display.cx + 100 * Adapter.MinScale, display.cy - 90 * Adapter.MinScale)
                        end,
                        nextStepCb       = function()
                            end,
                    })
                    layer:addChild(bt.guideLayer)
                end)
            ))
        end
    end


    LoadingWait:begin(self.parent)
    HttpRequest("ShopGoods", "GetShopGoodsInfo", {16030006}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            price = event.Value[1].CurrPrice
            currentNUm = event.Value[1].Num

            diamondLable:setString(price .. "{db_1111.png}/")
            self.my_icon:setPosition(cc.p(w * 0.2 - 20 + diamondLable:getContentSize().width,h * 0.55))

            --获取所有章节的节点信息
            AutoAdventure:requestAllNodeList()

        else

        end
    end)
end

--使用体力丸
function AutoAdventure:useVit( onEnd )
    -- body
    local count = NetworkResData:getGoodsCountByModelId(16030006)
    if count <= 0 then
        ui.showFlashView({parent = nil, text = TR("数量不足!")})
    else
        local good = NetworkResData:getGoodsItemByModelId(16030006)
        LoadingWait:begin(self.parent)
        HttpRequest("Goods","GoodsUse", {good[1].Id, good[1].GoodsModelId, 1}, function(event)
            LoadingWait:ends()
            if event and event.Status == 0 then
                count = NetworkResData:getGoodsCountByModelId(16030006)
                ui.showFlashView({parent = nil, text = TR("使用成功"),})
                --onEnd
                if onEnd then
                    onEnd()
                end
            end
        end)
    end
end

--购买体力丸
function AutoAdventure:buyVit( onEnd )
    -- body
    --购买次数
    local total = VipBuyLimitModel.items[NetworkResData:getPlayerInfo(false).Vip][1603][16030006]
    if currentNUm >= total.buyMaxNum then
        ui.showFlashView({parent = nil, text = TR("今天购买数量已达到上限，请明日再来！")})
        return
    end
    --钻石不足
    if price > NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) then
        --target:removeFromParent()
        ShowBuyDiamondHint()
        return
    end

    local good = NetworkResData:getGoodsItemByModelId(16030006)
    LoadingWait:begin(self.parent)
    HttpRequest("ShopGoods", "BuyGoods",{16030006, 1},function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            currentNUm = event.Value.Num
            price = event.Value.CurrPrice
            ui.showFlashView({parent = nil, text = TR("购买成功")})

            --onEnd
            if onEnd then
                onEnd()
            end

        end
    end
    )

end


--从服务器获取所有的章节信息
function AutoAdventure:requestAllNodeList( onEnd,flag )

    local index = {}
    local chapterList = BattleDataCache:readChapterList()
    for i = 1, table.maxn(chapterList) do
        local chapter = chapterList[i]
        if chapter then
            local temp,nodelist = BattleDataCache:readBattleNodes(chapter.ChapterModelId)
            --该章节没有节点信息
            if not nodelist then
               table.insert(index,chapter.ChapterModelId)
            end
        end
    end

    --获取需要获取章节节点的信息
    if #index > 0 then
        LoadingWait:begin(self.parent)
        HttpRequest(isNightmare and "Nightmare" or "Battle","AllChapterInfo", {index}, function( response )
            LoadingWait:ends()
            if response and response.Status == 0 then
                --写入数据
                for k,v in pairs(response.Value) do
                    BattleDataCache:writeBattleNodes(v.ChapterModelId, v.NodeList)
                end

                if onEnd then
                    onEnd()
                end

            end
        end)
    else
        if onEnd then
            onEnd()
        end
    end

end

--调用服务器接口
function AutoAdventure:requestNodeList( chapter,onEnd )
    -- body
    --LoadingWait:begin(self.node:getParent())
    HttpRequest(isNightmare and "Nightmare" or "Battle","GetNodeList", {chapter.ChapterModelId}, function( response )
        -- body
        --LoadingWait:ends()
        if response and response.Status == 0 then
            --写入节点信息
            BattleDataCache:writeBattleNodes(chapter.ChapterModelId, response.Value)
        end
        AutoAdventure:requestAllNodeList(onEnd,true)
    end)

end


--新的方式，获取需要挑战的节点和星数
function AutoAdventure:getNeedChallengeInfo(allowSameNode)
    -- body
    --查找每个章节
    local chapterList = BattleDataCache:readChapterList()
    if not chapterList then return nil end
    local totalChapters = table.maxn(chapterList)
    if maxChapter < 1 or maxChapter > totalChapters then
        maxChapter = 1
    end

    local function findInRange(startCh, startStar, sameNodeOk)
        for i = startCh, totalChapters do
            local chapter = chapterList[i]
            if chapter then
                local temp,nodelist = BattleDataCache:readBattleNodes(chapter.ChapterModelId)

                if nodelist then
                    local sortedNodes = {}
                    for _, v in pairs(nodelist) do
                        table.insert(sortedNodes, v)
                    end
                    table.sort(sortedNodes, function(a, b)
                        return (tonumber(a.NodeModelId) or 0) < (tonumber(b.NodeModelId) or 0)
                    end)

                    --查找该章节中是否有未挑战的星级
                    if isNightmare then
                        for _,v in ipairs(sortedNodes) do
                            v.ModelData = clone(NightmareNodeModel.items[v.NodeModelId])
                            if v.StarCount == 0 then
                                if AutoAdventure:infoAvailable( {chapter = chapter, nodeInfo = v, startCount = 0}, sameNodeOk ) then
                                    maxChapter = i
                                    return {chapter = chapter, nodeInfo = v, startCount = 0}
                                end
                            end
                        end
                    else
                        for lv = startStar, maxStarLv do
                            for _,v in ipairs(sortedNodes) do
                                v.ModelData = clone(isNightmare and NightmareNodeModel.items[v.NodeModelId] or BattleNodeModel.items[v.NodeModelId])
                                if v.ModelData and lv <= v.ModelData.starCount and v.StarCount < lv then
                                    if AutoAdventure:infoAvailable( {chapter = chapter, nodeInfo = v, startCount = lv}, sameNodeOk ) then
                                        maxChapter = i
                                        return {chapter = chapter, nodeInfo = v, startCount = lv}
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local found = findInRange(maxChapter, curStarLv, allowSameNode)
    if found then return found end

    --查找是否有下一章节
    local chapter = chapterList[maxChapter + 1]
    if curStarLv > 1 and chapter then
        curStarLv = 1
        maxChapter = maxChapter + 1
        found = findInRange(maxChapter, curStarLv, allowSameNode)
        if found then return found end
    end

    --如果不是从第一章节开始搜寻,未找到可用章节需要从第一章节从新开始
    if needLookBack then
        needLookBack = false
        maxChapter = 1
        curStarLv = 1
        found = findInRange(1, 1, allowSameNode)
        if found then return found end
    end

    -- Fallback: allow retrying the current node at next star level / remaining count instead of stopping
    if not allowSameNode then
        found = findInRange(1, 1, true)
        if found then return found end
    end
end

--高级挂机
function AutoAdventure:seniorAutoBattle( parent, chapterID )
    -- body
    dump("AAAAAA5555555")
    if not checkBagSpace({expantCallback = function()

    end})
    then
        --背包已满
        --game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
        return
    end

    local layer  = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 210),
        bgImage = "c_36.png",
        closeBtnImage = "",
    }))
    parent:addChild(layer)
    local titleImg = cc.Sprite:create("c_72.png")
    titleImg:setPosition(cc.p(layer.mBgSprite:getContentSize().width * 0.5, 575))
    layer.mBgSprite:addChild(titleImg)

    --创建listview
    local listView = ccui.ListView:create()
    listView:setBounceEnabled(true)
    listView:setContentSize(cc.size(960, 395))
    listView:setPosition(cc.p(90, 120))
    layer.mBgSprite:addChild(listView)

    --创建结束挂机按钮
    local btnConfirm = ui.newButton({
        normalImage = "c_7.png",
        text = TR("结束挂机"),
        fontSize = 24,
        position = cc.p(layer.mBgSprite:getContentSize().width * 0.5,layer.mBgSprite:getContentSize().height * 0.12),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            layer:removeFromParent()
            local function onClose( ... )
                -- body
                game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
            end
            if NetworkResData:showUpdateLayer(onClose) then
                return
            end
            onClose()
        end
    })
    layer.mBgSprite:addChild(btnConfirm)


    --创建倒计时
    local textLabel = ui.newLabel({
            text = TR("自动进行下一关战斗"),
            font = _FONT_TITLE,
            size = 22,
            needOutLine = true,
        })
    textLabel:setPosition(cc.p(layer.mBgSprite:getContentSize().width * 0.6,layer.mBgSprite:getContentSize().height * 0.12))
    textLabel:setAnchorPoint(cc.p(0,0.5))
    layer.mBgSprite:addChild(textLabel)


    local titleBkgImg = cc.Sprite:create("c_20.png")
    titleBkgImg:setPosition(cc.p(130, 8))
    titleImg:addChild(titleBkgImg)

    local lblLayerTitle = ui.newLabel({
        text = TR("挂机战报"),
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

    --初始化数据
    --
    firstInit = true

    --第一次初始化 curstart lv 为 1星
    if firstInit then

        --需要从当前章节开始
        local chapterList = BattleDataCache:readChapterList()
        for i = 1, table.maxn(chapterList) do
            if chapterList[i].ChapterModelId == chapterID then
                maxChapter = i
                break
            end
        end

        --从第一章开始
        maxChapter = 1


        if maxChapter == 1 then
            needLookBack = false
        else
            needLookBack = true
        end
        curStarLv = 1
        --maxChapter = 1

    end

    firstInit = false

    --找到需要挑战的信息
    --这里把当前关卡设置为Nil
    BattleDataCache:setFightInfo(nil)
    local info = AutoAdventure:getNeedChallengeInfo()


    --创建战斗胜利的item
    local function createWinItem(response)
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(960, 172))

        local cellBkg = cc.Sprite:create("c_81.png")
        cellBkg:setPosition(cc.p(480, 70))
        lvItem:addChild(cellBkg)

        local titleBkg = cc.Sprite:create("zy_4.png")
        titleBkg:setPosition(cc.p(330, 165))
        cellBkg:addChild(titleBkg)

        listView:pushBackCustomItem(lvItem)


        --记录获得的物品数量
        local index = 0
        for key, value in pairs(response.Value.BaseGetGameResourceList[1]) do
            if key == "PlayerAttr" then
--                local textReward = string.format("第%d次战斗获得:{%s}%d  {%s}%d  {%s}%d", i,
--                    GetPlayerAttrImage(value[1].ResourceTypeSub), value[1].Num,
--                    GetPlayerAttrImage(value[2].ResourceTypeSub), value[2].Num,
--                    GetPlayerAttrImage(value[3].ResourceTypeSub), value[3].Num)
                local textReward =  info.nodeInfo.ModelData.name .. " " .. info.startCount .. TR("星,战斗胜利获得:")
                for j, v2 in pairs(value) do
                    textReward = textReward..string.format("{%s}%d  ",GetPlayerAttrImage(v2.ResourceTypeSub),v2.Num)
                end

                local label = ui.newLabel({
                    text = textReward,
                    x = 20,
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
                label:setAnchorPoint(cc.p(0,0.5))
            else
                if key == "Goods" then
                    for k = 1, table.maxn(value) do
                        local data = value[k]
                        local card = require("Common.CardNode").new()
                        card:setGoods({GoodsModelId = data.GoodsModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        card:setPosition(cc.p(130 + (index) * 120, 100))
                        cellBkg:addChild(card)
                        index = index + 1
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
                        card:setPosition(cc.p(130 + (index) * 120, 100))
                        cellBkg:addChild(card)
                        index = index + 1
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
                        card:setPosition(cc.p(130 + (index) * 120, 100))
                        cellBkg:addChild(card)
                        index = index + 1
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
                        card:setPosition(cc.p(130 + (index) * 120, 100))
                        cellBkg:addChild(card)
                        index = index + 1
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
                        setTreasureDebris({TreasureDebrisModelId = data.TreasureDebrisModelId, Num = data.Num or data.num},
                            {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum})
                        card:setPosition(cc.p(130 + (index) * 120, 100))
                        cellBkg:addChild(card)
                        index = index + 1
                    end
                end
            end
        end

        if index == 0 then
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


    end
    --创建战斗失败的item
    local function createLoseItem( str )
        -- body
        -- body
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(960, 172))

        local cellBkg = cc.Sprite:create("c_81.png")
        cellBkg:setPosition(cc.p(480, 70))
        lvItem:addChild(cellBkg)

        local titleBkg = cc.Sprite:create("zy_4.png")
        titleBkg:setPosition(cc.p(330, 165))
        cellBkg:addChild(titleBkg)

        listView:pushBackCustomItem(lvItem)


        local label = ui.newLabel({
                text = str,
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

        local textReward =  info.nodeInfo.ModelData.name .. " " .. info.startCount .. TR("星")
        local label = ui.newLabel({
            text = textReward,
            x = 20,
            y = 30,
            font = _FONT_TITLE,
            size = 22,
            color = ColorList.ccGold,
            needShadow = true,
            --outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        titleBkg:addChild(label)
        label:setAnchorPoint(cc.p(0,0.5))
    end

    --创建提示item
    local function createTipItem( str )
        -- body
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(960, 172))

        local cellBkg = cc.Sprite:create("c_81.png")
        cellBkg:setPosition(cc.p(480, 70))
        lvItem:addChild(cellBkg)

        listView:pushBackCustomItem(lvItem)

         local label = ui.newLabel({
                text = str,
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



    if info then

        local responseHiAutoFight
        responseHiAutoFight = function( response )
            btnConfirm:setEnabled(true)
            -- body
            --下一个需要挑战的关卡
            local nextInfo
            if response and response.Status == 0 then
                if response.Value.IsSuccess == "True" then
                    --战斗胜利
                    createWinItem(response)
                    nextInfo = AutoAdventure:getNeedChallengeInfo()
                else
                    --战斗失败，提升星级
                    local fightInfo = clone(BattleDataCache:getFightInfo())
                    curStarLv = fightInfo.startCount + 1
                    --战斗失败
                    createLoseItem(TR("战斗失败"))
                    nextInfo = AutoAdventure:getNeedChallengeInfo()

                end
            else
                --在debug模式下战斗验证失败也属于战斗失败
                if response.Status == -1734 then
                    --战斗失败，提升星级
                    local fightInfo = clone(BattleDataCache:getFightInfo())
                    curStarLv = fightInfo.startCount + 1

                    createLoseItem(TR("战斗失败"))
                    nextInfo = AutoAdventure:getNeedChallengeInfo()
                elseif response.Status == -1119 then
                    createTipItem(TR("提示:玩家体力不足"))
                    listView:runAction(cc.CallFunc:create(function( ... )
                        -- body
                        listView:jumpToBottom()
                    end))
                    return
                end
            end

            --如果找到下一个挑战的关卡 继续挂机
            if nextInfo then
                dump("AAAAAA")
                --检查背包
                if not checkBagSpace({expantCallback = function()
                end,switchType = 1,callback = function()
                    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
                    end})

                then
                    --背包已满
                    --game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
                    createTipItem(TR("提示:背包已满"))
                    listView:runAction(cc.CallFunc:create(function( ... )
                        -- body
                        listView:jumpToBottom()
                    end))
                    return
                end
                info = nextInfo
                layer:runAction(cc.Sequence:create(
                    cc.DelayTime:create(3),
                    cc.CallFunc:create(function()

                    btnConfirm:setEnabled(false)
                    AutoAdventure:seniorStartFight(nextInfo,responseHiAutoFight)
                end)
                ))

                --倒计时
                textLabel:setString(TR("3秒后开始自动战斗"))
                textLabel:runAction(
                    cc.Sequence:create(
                            cc.DelayTime:create(1),
                            cc.CallFunc:create(function()
                                -- body
                                textLabel:setString(TR("2秒后开始自动战斗"))
                            end),
                            cc.DelayTime:create(1),
                            cc.CallFunc:create(function( )
                                -- body
                                textLabel:setString(TR("1秒后开始自动战斗"))
                            end),
                            cc.DelayTime:create(1),
                            cc.CallFunc:create(function()
                                -- body
                                textLabel:setString(TR("自动进行下一关战斗"))
                            end)
                        )
                    )
            else
                createTipItem(TR("提示:没有可以挑战的关卡"))
            end

            listView:runAction(cc.CallFunc:create(function()
                -- body
                listView:jumpToBottom()
            end))

        end
        btnConfirm:setEnabled(false)
        AutoAdventure:seniorStartFight(info,responseHiAutoFight)

    else
        createTipItem(TR("没有可以挑战的关卡"))
    end
end

--高级挂机的战斗
function AutoAdventure:seniorStartFight( info ,callFunc )
    -- body
    -- body
    BattleDataCache:setFightInfo(info)
    self.mChapter = info.chapter
    self.mSelectFightNode = info.nodeInfo
    local starLv = info.startCount
    LoadingWait:begin(self.parent)
    HttpRequest(isNightmare and "Nightmare" or "Battle","HiAutoFight", {self.mChapter.ChapterModelId, self.mSelectFightNode.NodeModelId, starLv},
        function(response)
            LoadingWait:ends()

            --跟新本地缓存数据
            local callFlag
            if response and response.Status == 0 then
                if response.Value.IsSuccess == "True" then
                    BattleDataCache:udpateCacheData(response.Value)
                    if response.Value.NextChapter then
                        callFlag = true
                        BattleDataCache:setNextChapter(response.Value.NextChapter)
                        --获取新章节的的节点数据
                        LoadingWait:begin(self)
                        HttpRequest(isNightmare and "Nightmare" or "Battle","GetNodeList", {response.Value.NextChapter.ChapterModelId}, function( _response )
                            -- body
                            LoadingWait:ends()
                            if _response and _response.Status == 0 then
                                BattleDataCache:writeBattleNodes(response.Value.NextChapter.ChapterModelId, _response.Value)
                            end
                            callFunc(response)
                        end)
                    end

                    BattleDataCache:setAutoBackFlag(true)
                    if response.Value.IsTriggerTrader then
                        ifTrader = true
                    end
                    if response.Value.BossId then
                        ifBoss = true
                    end

                end
            end

            if not callFlag then
                callFunc(response)
            end

        end)
end

function AutoAdventure:setNightmare(nightmare)
    -- body
    isNightmare = nightmare
    if isNightmare then
        BattleDataCache = require("Adventure.NightmareDataCache")
        maxStarLv = 6
    else
        BattleDataCache = require("Adventure.BattleDataCache")
        maxStarLv = 3
    end
end


return AutoAdventure
