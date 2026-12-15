
--[[
    文件名：BattleLayer
	描述：战斗场景
	创建人：luoyibo
	创建时间：2015.04.22
-- ]]

require("ComBattle.BattleDefine")
require("ComBattle.BattleData")

local BattleLayer = class("BattleLayer", function(params)
    local layer = cc.Layer:create()

    -- layer:setContentSize(cc.size(640, 1136))
    -- layer:ignoreAnchorPointForPosition(false)
    -- layer:setAnchorPoint(cc.p(0.5, 0.5))
    -- layer:setPosition(cc.p(display.cx, display.cy))
    -- layer:setScale(Adapter.MinScale)

    local function onNodeEvent(event)
        if "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        elseif "enterTransitionFinish" == event then
            if layer.onEnterTransitionFinish then
                layer:onEnterTransitionFinish()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    --注册触摸事件 屏蔽层
    ui.registerSwallowTouch({node = layer})
    return layer
end)

local BattleParentLayer = class("BattleParentLayer", function(params)
    return cc.Layer:create()
end)

function BattleParentLayer:ctor(params)
    self:addChild(BattleLayer.new(params))
end

function BattleLayer:onExit( ... )
    -- 恢复可能仍在执行的死亡慢动作镜头速度
    if BattleData and BattleData.battle and BattleData.battle.cameraCleanup then
        pcall(BattleData.battle.cameraCleanup)
    end
    --移除索引，清理缓存才能立即删除数据
    self:clear()

    --清理资源
--    display.removeSpriteFrames("effect_ui_skill_display.plist" , "effect_ui_skill_display.png")

    BattleData:clearStage()
    BattleData:clearBattle()

    if bd.ThreadCalc then
        if BattleData.game.LogicCore then
            BattleData.game.LogicCore:release()
            BattleData.game.LogicCore = nil
        end
    end

    -- Giữ tài nguyên (spine/audio) nóng giữa các trận liên tiếp để không phải
    -- nạp lại từ đầu mỗi trận (gây "treo" ở màn hình tải trận khi auto cày).
    -- Chỉ gom và xả mỗi 5 trận, hoặc khi không chạy auto Mộ Thần Binh.
    local function farming()
        local b = _G.__INU_BOT__
        return b and b.xzyyAuto
    end
    local res = _G.__inuLoadedRes or {}
    local aud = _G.__inuLoadedAudio or {}
    for _, f in ipairs(self.loadRes or {}) do res[f] = true end
    for _, f in ipairs(self.loadAudio or {}) do aud[f] = true end
    _G.__inuLoadedRes = res
    _G.__inuLoadedAudio = aud
    _G.__inuBattleExit = (_G.__inuBattleExit or 0) + 1

    if ((_G.__inuBattleExit % 5) == 0) or (not farming()) then
        local loader = require("ComBattle.BattleLoadingLayer")
        local rlist, alist = {}, {}
        for f in pairs(res) do rlist[#rlist + 1] = f end
        for f in pairs(aud) do alist[#alist + 1] = f end
        pcall(function() loader:releaseSpineRes(rlist) end)
        pcall(function() loader:releaseAudioRes(alist) end)
        _G.__inuLoadedRes = {}
        _G.__inuLoadedAudio = {}
        pcall(function()
            local sfc = cc.SpriteFrameCache and cc.SpriteFrameCache.getInstance and cc.SpriteFrameCache:getInstance()
            if sfc and sfc.removeUnusedSpriteFrames then
                sfc:removeUnusedSpriteFrames()
            end
            local dir = cc.Director and cc.Director:getInstance()
            local tc = dir and dir.getTextureCache and dir:getTextureCache()
            if tc and tc.removeUnusedTextures then
                tc:removeUnusedTextures()
            end
        end)
    end
    if type(collectgarbage) == "function" then
        pcall(collectgarbage, "collect")
    end
end

function BattleLayer:ctor(params)
    --转换默认参数
    --params = require("ComBattle.BattleEntry"):defaultValue(params)
    BattleData.game.firstLogin = true

    --初始化逻辑线程
    if bd.ThreadCalc then
        if BattleData.game.LogicCore then
            ui.showFlashView({text = "Chưa xóa logic trận đấu!", duration = 5})
        end
        BattleData.game.LogicCore = BattleLogicCalc:getInstance()
    end

    --记录数据
    BattleData.battle.params = params
    --记录主场景
    BattleData.battle.layer = self
    --初始化战斗场次
    BattleData.battle.stageIdx = 1
    BattleData:resetBattleStats()

    --创建人物平台
    self:createBattlePlant()

    --背景
    require("ComBattle.BattleMap"):createMap()

    if BattleData.game.firstLogin then
        --预加载界面
        local loadingLayer = require("ComBattle.BattleLoadingLayer").new({
            scene = self,
            callback = function(layer , loadingList , audioList)
                self.loadRes = loadingList
                self.loadAudio = audioList
                --删除加载界面
                layer:removeFromParent(true)

                BattleData.game.firstLogin = false

                if BattleData.battle.params.beforeBattleFunc then
                    BattleData.battle.params.beforeBattleFunc(self , function( ... )
                        self:onEnterTransitionFinish()
                    end)
                else
                    self:onEnterTransitionFinish()
                end
            end
        })
        self:addChild(loadingLayer , bd.BattleLayerZorder.eLoading)
    end

    self.justOneFlag = true
end

function BattleLayer:forceSkipDisplay( ... )
    -- 跳过按钮
    local btnSkip = ui.newButton({
        position = bd.MinPos(1080 , 580),
        normalImage = "zd_18.png",
        clickAction = function (pSender)
            pSender:setVisible(false)
            if type(pSender.setTouchEnabled) == "function" then
                pSender:setTouchEnabled(false)
            end
            performWithDelay(self, function()
                if not tolua.isnull(pSender) then
                    pSender:removeFromParent()
                end
                if BattleData.battle.guider_messageLayer then
                    BattleData.battle.guider_messageLayer:removeFromParent()
                end
                BattleData.battle.guider_messageLayer = nil
                if self.onFinishBattle then
                    self:onFinishBattle({
                        isSkip = true,
                        value = true,
                    })
                end
            end, 0.01)
        end,
        scale = bd.MinScale,
    })
    self:addChild(btnSkip , 127)
end

function BattleLayer:onEnterTransitionFinish( ... )
    if not BattleData.game.firstLogin then
        if self.justOneFlag then
            --第一场战斗的强制跳过
            if BattleData.battle.params.forceSkip then
                self:forceSkipDisplay()
            end

            --剧情模式
            if BattleData.battle.params.data.guider then
                BattleData.game.speed = 2
                --剧情显示名字
                BattleData.game.viewName = true

                require("ComBattle.BattleGuider"):convertGuiderFormation()

                self:createView()

                --初始化简单对话剧情逻辑
                require("ComBattle.BattleGuider"):process()
            elseif BattleData.battle.params.guider then
                --剧情显示名字
                BattleData.game.viewName = true

                require("ComBattle.BattleGuider"):convertGuiderFormation()

                self:createView()

                --初始化简单对话剧情逻辑
                require("ComBattle.BattleGuider"):process()
            else
                --开始转化格式
                require("CSCommon.ServerInterface")
                local v1 , v2 , v3 = ConvertDataToBattleData(BattleData.battle.params.data)
                bd.convertNameFromServer(v1)
                BattleData.battle.data = v1
                BattleData.stage.challenge = v2
                BattleData.stage.treasureId = v3

                self:parseBattleData(function( ... )
                    --不显示名字
                    BattleData.game.viewName = true

                    self:createView()

                    --初始化按键
                    self:initTouchLayer()
                    --启动循环

                    require("ComBattle.BattleMap"):HeroMoveAction_firstStage({callback = function( ... )
                        --创建UI
                        self:createUI()
                        require("ComBattle.BattleProcess"):onBattleStart()
                    end})
                end)
            end
        end

        self.justOneFlag = false
    end
end

--关卡结束(开始下一关卡战斗)
function BattleLayer:onFinishStage( ... )
    dump("第"..BattleData.battle.stageIdx.."关")
    --清除上一场战斗数据
    BattleData:clearStage()
    --清理场景资源
    self:clear()

    --战斗场景
    self:createBattlePlant()

    --初始化逻辑
    self:parseBattleData(function( ... )
        --创建显示
        self:createView()
        --初始化按键
        self:initTouchLayer()
        --开始逻辑循环
        if BattleData.battle.params.data.TeamInfo then
            --组队战
            --require("ComBattle.BattleMap"):HeroMoveAction_thirdStage({callback = function( ... )
                --创建UI
                self:createUI()
                require("ComBattle.BattleProcess"):onBattleStart()
            --end})
        else
            require("ComBattle.BattleMap"):HeroMoveAction_secondStage({callback = function( ... )
                --创建UI
                self:createUI()
                require("ComBattle.BattleProcess"):onBattleStart()
            end})
        end
    end)
end

function BattleLayer:guider_start(callback)
    BattleData:clearStage()

    --清理场景资源
    self:clear()

    --战斗场景
    self:createBattlePlant()

    if BattleData.battle.params.data.guider then
        if callback then
            callback()
        end
    else
        --开始转化格式
        require("CSCommon.ServerInterface")
        local v1 , v2 , v3 = ConvertDataToBattleData(BattleData.battle.params.data)
        bd.convertNameFromServer(v1)
        BattleData.battle.data = v1
        BattleData.stage.challenge = v2
        BattleData.stage.treasureId = v3

        --剧情显示名字
        BattleData.game.viewName = true

        self:parseBattleData(function( ... )
            self:createView()

            --初始化按键
            self:initTouchLayer()

            --启动循环
            require("ComBattle.BattleMap"):HeroMoveAction_firstStage({callback = function( ... )
                if callback then
                    callback()
                end
            end})
        end)
    end
end

--解析数据
function BattleLayer:parseBattleData(callback)
    local data = BattleData:getCurrentStage()
    BattleData:registerStageStatsHeroes(BattleData.battle.stageIdx or 1, data and data.heros)
    for i , v in pairs(data.heros) do
        if next(v) ~= nil then
            local node = BattleData:createNode({
                idx = i ,
                heroId = v:getHeroID(),
                figure = v.figurePic,
                normalId = v:getNAID(),
                skillId = v:getRAID(),
                cHP = v:getHP(),
                mHP = v:getHPTotal(),
                cRage = v:getRP(),
                mRage = 200,
                name = v.displayName,
                quality = v.quality,
                isBoss = v:getIsBoss(),
                scale = v.scale,
                tupo = v.tupo,
                rebirth = v.rebirth,
                DemonLv = v.DemonLv,
                DemonFashionId = v.DemonFashionId,
            })
            self.plant:addChild(node)
        end
    end

    --初始化逻辑
    require("ComBattle.BattleProcess"):init({
        data = data,
        callback = function( ... )
            if callback then
                callback()
            end
        end
    })
end

--创建显示
function BattleLayer:createView( )
    --人物
    if BattleData.stage.nodeList then
        for i , v in pairs(BattleData.stage.nodeList) do
            self:displayFigure(v)
        end
    end

    BattleData:updateSpeed()
end

--创建ui界面(在loadinglayer中调用)
function BattleLayer:createUI()
    if self.uiLayer then
        self.uiLayer:removeFromParent()
    end
    self.uiLayer = require("ComBattle.BattleUILayer").new()
    self:addChild(self.uiLayer , bd.BattleLayerZorder.eUI)

    if self.bossHpNode then
        self.bossHpNode:setVisible(true)
    end
end

--创建显示人物(在loadinglayer中调用)
function BattleLayer:displayFigure(node)
    require("ComBattle.BattleFigureNode").create({
        node = node ,
        shadow = true,
        progressBar = node.config.progressBar,
    })
    --更新速度
    SkeletonAnimation.update({skeleton = node.figure , speed = BattleData.game.speed})

    local pos = bd.BattlePos[node.config.idx]
    node:setPosition3D(pos)
    node:setLocalZOrder(-pos.y)
end

--创建战斗平台
function BattleLayer:createBattlePlant()
    --战斗场景
    self.plant = cc.Layer:create()
    --self.plant:setNormalizedPosition(cc.p(0.5,0.2))
    self:addChild(self.plant , bd.BattleLayerZorder.eNodeParent)

    --创建一个不显示宠物节点，供放技能使用
    self.plant.frientPet = cc.Node:create()
    self.plant.frientPet.config = {
        idx = 1,--表示我方
        standType = bd.StandType.eTeammate
    }
    self.plant:addChild(self.plant.frientPet)
    --敌方
    self.plant.enemyPet = cc.Node:create()
    self.plant.enemyPet.config = {
        idx = 7,--表示我方
        standType = bd.StandType.eEnemy
    }
    self.plant:addChild(self.plant.enemyPet)

end

--战斗结束
--[[
    params:
        value       战斗结果
        data        校验参数
    return:
        NULL
]]
function BattleLayer:onFinishBattle(params)
    if self._didFinishBattle then
        return
    end
    self._didFinishBattle = true
    if params.data and DEBUG and DEBUG > 1 then
        --require("ComBattle.BattleVerify"):self_test({data = params.data , result = params.value})
    end
    if self.uiLayer then
        --刷新回合数
        self.uiLayer:refreshRoundLabel()
        --刷新挑战数据
        self.uiLayer:displayChallenge()
        --刷新宝藏数据
        self.uiLayer:displayCoinReward()

        self.uiLayer:removeFromParent()
        self.uiLayer = nil
        self.viewHeaderList = nil
    end

    if self.touchLayer then
        self.touchLayer:removeFromParent()
        self.touchLayer = nil
    end

    local leftHero = 0
    if params and params.value then
        --获取我方存活人数
        for i ,v in pairs((BattleData.stage and BattleData.stage.nodeList) or {}) do
            if v and v.config and v.config.standType == bd.StandType.eTeammate and (tonumber(v.config.cHP) or 0) > 0 then
                leftHero = leftHero + 1
            end
        end
    end

    --清理缓存
    -- if IPlatform:getInstance():isLowMemory() then
    --     cc.Director:getInstance():purgeCachedData()
    -- end
    if BattleData.battle
        and BattleData.battle.params
        and BattleData.battle.params.callback
      then
        local cb = BattleData.battle.params.callback
        BattleData.battle.params.callback = nil

        local uiMod = require("ComBattle.BattleUILayer")
        local okReward, damage, reward = pcall(function() return uiMod:getCoinReward() end)
        if not okReward then damage, reward = 0, nil end
        local okOpt, optionalVal = pcall(function() return uiMod:getChallengeValue() end)
        if not okOpt then optionalVal = nil end

        local okCb = xpcall(function()
            cb({
                isSkip = params and params.isSkip,
                layer = self:getParent(),
                result = params and params.value,
                data = params and params.data,
                optional = optionalVal,
                damage = damage,
                reward = reward,
                leftHero = leftHero,
                skipCallback = BattleData.stage and BattleData.stage.skipCallback,
            })
        end, __G__TRACKBACK__ or print)
        if not okCb then
            pcall(function()
                if game and game.replaceScene then
                    game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
                end
            end)
        end
    end
end

-- 初始化触摸层
function BattleLayer:initTouchLayer( ... )
    require("ComBattle.BattleControl"):init()
end

-- 清理
function BattleLayer:clear( ... )
    if self.uiLayer then
        self.uiLayer:removeFromParent()
        self.uiLayer = nil
        self.viewHeaderList = nil
    end
    if self.bossHpNode then
        self.bossHpNode:removeFromParent()
        self.bossHpNode = nil
    end
    if self.plant then
        self.plant:removeFromParent()
        self.plant = nil
    end
    if self.touchLayer then
        self.touchLayer:removeFromParent()
        self.touchLayer = nil
    end
    if self.maskLayer then
        self.maskLayer:removeFromParent()
        self.maskLayer = nil
    end
    --背景不清除
end

return BattleParentLayer
