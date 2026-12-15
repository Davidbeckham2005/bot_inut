--[[
    文件名：BattleSettleLayer.lua
	描述：战斗结算页面
	创建人：shuaixitao
	创建时间：2014.07.08
-- ]]

local BattleDataCache
local NightmareDataCache = require("Adventure.NightmareDataCache")
local MessageBoxLayer = require("Common.MessageBoxLayer")

local BattleSettleLayer = class("BattleSettleLayer", function()
    local layer = cc.Layer:create()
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

local function isBattleSuccessVal(v)
    if v == true then return true end
    if type(v) == "string" then return string.lower(v) == "true" end
    return false
end

function BattleSettleLayer:ctor(result, type, callback, extraArgs)
    self.mBattleType    = type
    self.mFightResult   = result
    self.mCallback      = callback

    self.mExtraArgs     = extraArgs

    if type == BattleType.eNightmare then
        self.mBattleDataCache = require("Adventure.NightmareDataCache")
    else
        self.mBattleDataCache = require("Adventure.BattleDataCache")
    end

    if type == BattleType.eNormal then
        self.mFightNodeInfo = self.mBattleDataCache:getFightInfo()
    elseif type == BattleType.eElite then
        self.mEliteNodeId = self.mBattleDataCache:getEliteNodeId()
    elseif type == BattleType.eBoss then
        self.mFightBossInfo = self.mBattleDataCache:getFightBossInfo()
    elseif type == BattleType.eTower then
        self.mTowerInfor =  self.mBattleDataCache:getTowerInfor()
    elseif type  == BattleType.eXZYY then
        self.mXZYYData = self.mBattleDataCache:getXZYYData()
    elseif type  == BattleType.eXSBZ then
        self.mXSBZData = self.mBattleDataCache:getXSBZData()
    elseif type == BattleType.eNightmare then
        self.mFightNodeInfo = NightmareDataCache:getFightInfo()
    end
end

function BattleSettleLayer:onEnter()
if not self.mOnEnterTransitionFinished then
self.mOnEnterTransitionFinished = true
self:doRequestFightResult()
end

end

function BattleSettleLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self:doRequestFightResult()
    end
end

function BattleSettleLayer:doRequestFightResult()
    if self.mBattleType == BattleType.eNormal or self.mBattleType == BattleType.eNightmare  then
        self:requestFightResult()
    elseif self.mBattleType == BattleType.eElite then
        self:requestEliteVerify()
    elseif self.mBattleType == BattleType.eBoss then
        self:requestBossFight()
    elseif self.mBattleType == BattleType.eTower then
        self:requestFightTower()
    elseif self.mBattleType == BattleType.eXZYY then
        self:requestXZYY()
    elseif self.mBattleType == BattleType.eXSBZ then
        self:requestXSBZ()
    elseif self.mBattleType == BattleType.eGuildBoss then
        self:requestGuildBossFight()
    elseif self.mBattleType == BattleType.eGuildFB then
        self:requestGuildFBFight()
    end
end

--- 普通战役战斗结算请求
function BattleSettleLayer:requestFightResult()
    --[[
        @参数顺序说明:
        Int32:章节模型Id
        Int32:节点模型Id
        Byte:节点星数难度
        Boolean:战斗结果
        String:战斗过程产生的操作数据
    ]]--

    local isBreak = false
    if self.mFightResult.skipCallback then
        isBreak = true
    end
    LoadingWait:begin(self)
    HttpRequest(self.mBattleType == BattleType.eNightmare and "Nightmare" or "Battle","Fight", {
            self.mFightNodeInfo.chapter.ChapterModelId,
            self.mFightNodeInfo.nodeInfo.NodeModelId,
        self.mBattleType == BattleType.eNightmare and self.mFightResult.leftHero or self.mFightNodeInfo.startCount,
            self.mFightResult.result, self.mFightResult.data or "",
            isBreak
        },
        handler(self, self.responseFightResult))
end

function BattleSettleLayer:responseFightResult(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then 
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        local isWin = isBattleSuccessVal(response.Value.IsSuccess)
        if self.mFightResult and self.mFightResult.skipCallback then
            self.mFightResult.skipCallback(isWin, response.Value.TargetCsHp)
        end
        if isWin then
            self.mBattleDataCache:udpateCacheData(response.Value)
            self.mWiner = true
            if response.Value.NextChapter then
                self.mNextChapter = response.Value.NextChapter
                self.mBattleDataCache:setNextChapter(response.Value.NextChapter)
            end
            local nodeType =  self.mFightNodeInfo.nodeInfo.ModelData.rimType
            local nodeFlag = self.mFightNodeInfo.nodeInfo.Flag
            local isShowFirstBox = false
            if nodeType > 0 and nodeFlag == 1 then
                isShowFirstBox = true
            end

            --普通战役表示星星,噩梦副本表示剩余人物
            local start = self.mFightNodeInfo.startCount
            if self.mBattleType == BattleType.eNightmare then
                if self.mFightResult and self.mFightResult.skipCallback then
                    start = 0
                    -- 计算跳过状态下的己方剩余人数
                    if type(response.Value.TargetCsHp) == "table" then
                        for k,v in pairs(response.Value.TargetCsHp) do
                            local posKey = type(v) == "table" and tonumber(v.PosId) or tonumber(k)
                            local hpVal = type(v) == "table" and tonumber(v.HP) or tonumber(v) or 0
                            if posKey and posKey <= 6 and hpVal > 0 then
                                start = start + 1
                            end
                        end
                    end
                    if start <= 0 then
                        start = math.max(1, tonumber(self.mFightResult.leftHero) or 6)
                    end
                else
                    start = self.mFightResult and self.mFightResult.leftHero or 6
                end
            end
            self.mBattleWinHintLayer = require("Adventure.BattleWinHintLayer").new( response,
                start,
                handler(self, self.onSettleLayerClose),
                self.mBattleType == BattleType.eNightmare and BattleType.eNightmare or BattleType.eNormal,
                isShowFirstBox)
            self:addChild(self.mBattleWinHintLayer)

            self.mFightResult = nil
        else
            self.mWiner = false
            self.mBattleLoseHintLayer = require("Adventure.BattleLoseHintLayer").new(response, 
                handler(self, self.onSettleLayerClose),
                nil, self.mBattleType)
            self:addChild(self.mBattleLoseHintLayer)
        end
        if self.mBattleType == BattleType.eNormal then
            -- 保存是否触发了限时商店
            self.mBattleDataCache:setIsTriggerTrader(response.Value.IsTriggerTrader)
            ---保存触发的BOSSID信息
            if response.Value.BossId and response.Value.BossId > 0 then
                self.mBattleDataCache:setTriggerBossId(response.Value.BossId)
            end
        end

        if self.mBattleType ~= BattleType.eNightmare then
             -- 设置自动战斗页面
            self:setAutoAdventure()
        end

    else
        self:retryGetFightResult()
    end
end

function BattleSettleLayer:retryGetFightResult()
    if self.mLayerHint and not tolua.isnull(self.mLayerHint) then
        return
    end
    local retryCount = self.mBattleDataCache:getFightRetryCount()
    print("retryCount = ", retryCount)
    if retryCount == -1 then
        self.mLayerHint = MessageBoxLayer.new({
            bgImage = "c_43.png",
            title = TR("网络错误"),
            closeBtnImage = "",
            content = TR("尝试失败,请检查网络连接是否畅通再试!"),
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function()
                if self.mLayerHint and not tolua.isnull(self.mLayerHint) then
                    self:removeChild(self.mLayerHint)
                end
                self.mLayerHint = nil
                self:onClose()
            end,
        })
        self:addChild(self.mLayerHint)
        return
    end

    self.mLayerHint = MessageBoxLayer.new({
        bgImage = "c_43.png",
        title = TR("重 试"),
        closeBtnImage = "",
        content = TR("获取战斗结果失败，是否重试一次?"),
        leftBtnTitle = TR("取消"),
        rightBtnTitle = TR("确定"),
        leftBtnCallback = function()
            print("close")
            if self.mLayerHint and not tolua.isnull(self.mLayerHint) then
                self:removeChild(self.mLayerHint)
            end
            self.mLayerHint = nil
            self:onClose()
        end,
        rightBtnCallback = function()
            print("retry")
            if self.mLayerHint and not tolua.isnull(self.mLayerHint) then
                self:removeChild(self.mLayerHint)
            end
            self.mLayerHint = nil
            self:doRequestFightResult()
        end
    })
    self:addChild(self.mLayerHint)
end

function BattleSettleLayer:onSettleLayerClose()
    if NetworkResData:showUpdateLayer(handler(self, self.onClose)) then 
        return
    end
    self:onClose()
end

function BattleSettleLayer:onClose()
    require("Config.BattleChapterModel")
    if self.mBattleType == BattleType.eNormal then
        local battleInfo = self.mBattleDataCache:readBattleInfo()
        if self.mFightNodeInfo and self.mFightNodeInfo.chapter then
            local chapterInfo = self.mBattleDataCache:readChapter(self.mFightNodeInfo.chapter.ChapterModelId)
            if chapterInfo then
                chapterInfo.ModelData = clone(BattleChapterModel.items[self.mFightNodeInfo.chapter.ChapterModelId])
            end
        end
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
    elseif self.mBattleType == BattleType.eXZYY then
        local scene = require("NewXZYY.XzyyMainScene").new(nil,true,self.mShowLimitStore)
        -- 检查限时任务
        TimedTask:checkForNotice(scene)
        game.replaceScene(scene, "CCtransitionCrossFade", 0.2);
    elseif self.mBattleType == BattleType.eXSBZ then
        local scene = require("Practice.TimedTreasure").new(nil,self.mXSBZData.NodeId)
        -- 检查限时任务
        TimedTask:checkForNotice(scene)
        game.replaceScene(scene, "CCtransitionCrossFade", 0.15)
    elseif self.mBattleType == BattleType.eElite then
        local scene = require("Adventure.AdventureScene").new(self.mBattleType)
        game.replaceScene(scene, "CCtransitionCrossFade",0)
    elseif self.mBattleType == BattleType.eGuildBoss then
        if self.mCallback then
            self.mCallback()
        else
            local guildHome = require("Guild.GuildHomeScene").new()
            game.replaceScene(guildHome)
            
            guildHome:addChild(require("Guild.GuildBossLayer").new(),5)
        end
    elseif self.mBattleType == BattleType.eGuildFB then
        if self.mCallback then
            self.mCallback()
        else
            game.replaceScene(require("Guild.GuildFB.GuildFBScene").new())
        end
    else
        local scene = require("Adventure.AdventureScene").new(self.mBattleType)
        -- 检查限时任务
        --TimedTask:checkForNotice(scene)
        if not GuideMng:checkModuleJump(scene) then 
            TimedTask:checkForNotice(scene)
        end
        game.replaceScene(scene, "CCtransitionCrossFade",0)
    end
end

function BattleSettleLayer:onAutoFightStatus(isAuto)
    if self.mBattleWinHintLayer then 
        self.mBattleWinHintLayer:setAutoFight(isAuto)
    end
    if self.mBattleLoseHintLayer then
        self.mBattleLoseHintLayer:setAutoFight(isAuto)
    end
end

function BattleSettleLayer:setAutoAdventure()
    if self.mBattleType ~= BattleType.eNormal and  self.mBattleType ~= BattleType.eNightmare then
        dump("非普通战役，没有自动战斗功能")
        return
    end

    local function createAutoAdventure(self)
        local btnClose = nil
        if self.mBattleWinHintLayer then
            btnClose = self.mBattleWinHintLayer:getCloseButton()
        end
        require("Adventure.AutoAdventure"):setNightmare(self.mBattleType == BattleType.eNightmare)
        local node = require("Adventure.AutoAdventure"):init(self.mWiner, btnClose,nil,self, handler(self, self.onAutoFightStatus))
        node:setPosition(Adapter.AutoPos(830, 80))
        self:addChild(node)
    end

    if self.mWiner then
        if self.mNextChapter then
            dump("有新章节开放")
            local ret, notList = self.mBattleDataCache:readBattleNodes(self.mNextChapter.ChapterModelId)
             if ret and notList then
                dump("从缓存中能读取到对应章节下的节点列表.")
                createAutoAdventure(self)
                return
            end
            LoadingWait:begin(self)
            HttpRequest(self.mBattleType == BattleType.eNightmare and "Nightmare" or "Battle","GetNodeList", {self.mNextChapter.ChapterModelId}, function(response)
                LoadingWait:ends()
                if tolua.isnull(self) then return end
                if response and response.Status == 0 and response.Value then
                    dump("新章节数据写入缓存.")
                    self.mBattleDataCache:writeBattleNodes(self.mNextChapter.ChapterModelId, response.Value)
                    createAutoAdventure(self)
                end
            end)
            return
        end
        createAutoAdventure(self)
    else
        createAutoAdventure(self)
    end
end
--- 精英战役战斗结算请求
function BattleSettleLayer:requestEliteVerify()
    --[[ 参数顺序说明:
        Int32:挑战的节点
        Boolean:战斗结果
        String:战斗过程产生的操作数据
   --]]
    local isBreak = false
    if self.mFightResult.skipCallback then
        isBreak = true
    end
    LoadingWait:begin(self)
    HttpRequest("EliteBattle", "Fight", {
    		self.mEliteNodeId, self.mFightResult.result, 
		self.mFightResult.data, 
		isBreak
	}, 
        handler(self, self.responseEliteVerify))
end
function BattleSettleLayer:responseEliteVerify(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        local isWin = isBattleSuccessVal(response.Value.IsSuccess)
        ---保存触发的BOSSID信息
        if self.mFightResult and self.mFightResult.skipCallback then
           self.mFightResult.skipCallback(isWin, response.Value.TargetCsHp)
        end
        if response.Value.BossId and response.Value.BossId > 0 then
            self.mBattleDataCache:setTriggerBossId(response.Value.BossId)
        end
        if isWin then
            self.mWiner = true
            self:addChild(require("Adventure.BattleWinHintLayer").new(response, 0, handler(self, self.onSettleLayerClose), BattleType.eElite))
        else
            self.mWiner = false
            self:addChild(require("Adventure.BattleLoseHintLayer").new(response, handler(self, self.onSettleLayerClose)))
        end
    else
        self:retryGetFightResult()
    end
end

--[[ Boss战役结算请求
--]]
function BattleSettleLayer:requestBossFight()
    --[[ 参数顺序说明
     Guid：Boss唯一Id
     Int32:是否全力一击(0为否，1为全力一击)
     String:战斗过程产生的操作数据
    --]]
    LoadingWait:begin(self)
    HttpRequest("BossBattle", "Fight",
        {self.mFightBossInfo.Id, self.mFightBossInfo.IsFullFight, self.mFightResult.result, self.mFightResult.data, self.mFightResult.damage},
        handler(self, self.responseBossFight))
end

function BattleSettleLayer:responseBossFight(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        response.BossInfo = self.mFightBossInfo
        if response.Value.IsSuccess ~= nil and not isBattleSuccessVal(response.Value.IsSuccess) then
            self:addChild(require("Adventure.BattleLoseHintLayer").new(response, handler(self, self.onSettleLayerClose)))
        else
            self:addChild(require("Adventure.BattleWinHintLayer").new(response, 0,handler(self, self.onSettleLayerClose), BattleType.eBoss))
        end
    else
        self:retryGetFightResult()
    end
end

-- 工会boss 战斗
function BattleSettleLayer:requestGuildBossFight(  )
    local cache = require("Adventure.BattleDataCache")

    --[[Boolean:战斗结果
    String:战斗数据
    Double:伤害
    Boolean:是否跳过]]

    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "Fight",
        {self.mFightResult.result,self.mFightResult.data,self.mFightResult.damage,cache:getIsSkip()},handler(self, self.responseGuildBossFight))
end

-- 工会boss
function BattleSettleLayer:responseGuildBossFight(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        if response.Value.IsSuccess ~= nil and not isBattleSuccessVal(response.Value.IsSuccess) then
            self:addChild(require("Adventure.BattleLoseHintLayer").new(response, function()
                if self.mCallback then self.mCallback(response) end
            end))
        else
            self:addChild(require("Adventure.BattleWinHintLayer").new(response, 0, function ( ... )
                if self.mCallback then
                    self.mCallback(response)
                end
            end, BattleType.eGuildBoss))
        end
    else
        self:retryGetFightResult()
    end
end

-- 工会副本
function BattleSettleLayer:requestGuildFBFight(  )
    local cache = require("Adventure.BattleDataCache")

    --[[Boolean:战斗结果
    String:战斗数据
    Double:伤害
    Boolean:是否跳过]]

    --self.mFightResult.damage,
    --self.mFightResult.result,

    LoadingWait:begin(self)
    HttpRequest("GuildFb", "Fight", {
        self.mExtraArgs.chapterId,
        self.mExtraArgs.nodeId,
        self.mFightResult.data,
        cache:getIsSkip(),
        self.mFightResult.damage
    },handler(self, self.responseGuildFBFight))
end

function BattleSettleLayer:responseGuildFBFight( response )
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        dump(response)
        if response.Value.IsSuccess ~= nil and not isBattleSuccessVal(response.Value.IsSuccess) then
            self:addChild(require("Adventure.BattleLoseHintLayer").new(response, function()
                if self.mCallback then self.mCallback(response) end
            end))
        else
            self:addChild(require("Adventure.BattleWinHintLayer").new(response, 0, function ( ... )
                if self.mCallback then
                    self.mCallback(response)
                end
            end, BattleType.eGuildFB))
        end
    else
        self:retryGetFightResult()
    end
end

--占领妖灵塔
function BattleSettleLayer:requestFightTower()
    LoadingWait:begin(self)
    HttpRequest("MonstertowerInfo", "Fight",
        {self.mTowerInfor.fightNode, self.mFightResult.result, self.mFightResult.data},
        handler(self, self.responseFightTower))
end

function BattleSettleLayer:responseFightTower(event)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    dump(event)
    if event and event.Status == 0 and event.Value then
        if self.mBattleDataCache and self.mBattleDataCache.resetFightRetryCount then
            self.mBattleDataCache:resetFightRetryCount()
        end
        if isBattleSuccessVal(event.Value.IsSuccess) then
            self.mWiner = true
            if event.Value.ExtraGetGameResource then
                self.mTowerRewad = event.Value.ExtraGetGameResource
            end
            NetworkResData:updateTowerCount(self.mTowerInfor.fightNode + 1)
            self:addChild(require("Adventure.BattleWinHintLayer").new(event, 0, handler(self, self.onSettleLayerClose), BattleType.eTower))
        else
            self.mWiner = false
            self:addChild(require("Adventure.BattleLoseHintLayer").new(event, handler(self, self.onSettleLayerClose)))
        end
    else
        self:retryGetFightResult()
    end


end

function BattleSettleLayer:requestXZYY()
    LoadingWait:begin(self)
    HttpRequest("BddInfo", "Fight",
        {self.mXZYYData.NodeId, self.mXZYYData.Nandu, self.mFightResult.result,self.mFightResult.data, self.mFightResult.optional},
        handler(self, self.responseXZYY))
end
function BattleSettleLayer:responseXZYY(event)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if event and event.Value and isBattleSuccessVal(event.Value.IsSuccess) then
        self:addChild(require("Adventure.BattleWinHintLayer").new(event, self.mXZYYData.Nandu, handler(self, self.onSettleLayerClose), BattleType.eXZYY, self.mXZYYData.NodeId))
    else
        if event and event.Value and event.Value.IsTriggerTrader and event.Value.IsTriggerTrader == 1 then
            self.mShowLimitStore = true
            self:addChild(require("Adventure.BattleLoseHintLayer").new(event, handler(self, self.onSettleLayerClose), self.mXZYYData.NodeId))
        else
            self:addChild(require("Adventure.BattleLoseHintLayer").new(event, handler(self, self.onSettleLayerClose), self.mXZYYData.NodeId))
        end
    end

end

function BattleSettleLayer:requestXSBZ()
    local cache = require("Adventure.BattleDataCache")
    LoadingWait:begin(self)
    HttpRequest("Xxbz", "Fight",
        {self.mXSBZData.NodeId ,self.mFightResult.result,self.mFightResult.data, self.mFightResult.damage,self.mFightResult.reward, cache:getXSBZSkip()},
        handler(self, self.responseXSBZ))
end
function BattleSettleLayer:responseXSBZ(event)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    local cache = require("Adventure.BattleDataCache")
    if event and event.Status == 0 and event.Value then
        if event.Value.IsSuccess ~= nil and not isBattleSuccessVal(event.Value.IsSuccess) then
            self:addChild(require("Adventure.BattleLoseHintLayer").new(event, handler(self, self.onSettleLayerClose)))
        else
            self:addChild(require("Adventure.BattleWinHintLayer").new(event,cache:getXSBZSkip() and event.Value.HurtValue or self.mFightResult.damage, handler(self, self.onSettleLayerClose), BattleType.eXSBZ))
        end
    else
        self:retryGetFightResult()
    end
end

return BattleSettleLayer
