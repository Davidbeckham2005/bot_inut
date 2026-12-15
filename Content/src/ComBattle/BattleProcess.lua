--[[
文件名：BattleProcess
描述：核心战斗流程，不保留数据
创建人：luoyibo
创建时间：2015.04.29
-- ]]

require("ComBattle.BattleData")

local BattleProcess = {}

--初始化战斗
--[[
params:
data
callback 	完成回调
return:
NULL
]]
function BattleProcess:init(params)
    --[[
    <循环>:指显示线程不断向逻辑线程取数据的循环
    这里延迟一帧，因为在下段代码中包含重新初始化<循环>的功能，
    但是这段代码本身可能就在<循环>中，这样会导致在接下来的请求被取消。
    --]]
    BattleData:coreInitThread()
    BattleData:coreInit({
    data = params.data,
    callback = function()
    if params.callback then
        params.callback()
    end
end
})
end

function BattleProcess:onBattleStart( ... )
    for i , v in pairs(BattleData.stage.nodeList) do
        v:refreshTouchEnable()
    end

    self:onCoreLoop()
end

--核心循环（递归调用）
function BattleProcess:onCoreLoop()
    if not BattleData.stage.BattleFinishValue and not BattleData.stage.isPause then
        BattleData:coreNext({
        posId = nil,
        callback = function(data , id)
        local display = false
        if data and data.action
            and (data.action.fromPos ~= bd.BattleTeamPet)
            and (data.action.fromPos ~= bd.BattleEnemyPet) then
            local node = BattleData:findNodeByPos(data.action.fromPos)

            if node.config.standType == bd.StandType.eTeammate then
                --己方
                if node.config.skillId == data.action.skillId then
                    --是怒技
                    display = true
                    --加入缓存列表
                    if not BattleData.stage.dealDataList then
                        BattleData.stage.dealDataList = {}
                    end
                    table.insert(BattleData.stage.dealDataList , {data = data , id = id , posId = data.action.fromPos})
                    --设置放技能锁定
                    node.config.skillStay = true
                    node:refreshTouchEnable()
                    --立即播放技能准备效果
                    require("ComBattle.BattleSkillAction"):onInputSkillFlash({posId = data.action.fromPos , requestId = id , data = data , callback = function()
                    --技能展示
                    self:checkSkillPrevFinish(id)
                end})
            end
        end
    end

    if not display then
        BattleProcess:onDealAction({data = data , requestId =id})
    end
end,
beforeCB = function(requestId)
if not BattleData.stage.logicValve then
    BattleData.stage.logicValve = {}
end
table.insert(BattleData.stage.logicValve , requestId)
end
})
end
end

--移动到指定位置
--[[
params:
data 			数据（action）
callback 	 	回调
flash		 	是否是瞬间移动
return:
NULL
]]
function BattleProcess:onMoveTo(params)
    if params.data.affect[1] then

        --
        local atkIdx = params.data.fromPos
        local node = BattleData:findNodeByPos(atkIdx)

        local isMoveAttack
        --判断是普攻还是技攻
        local isNormal = false

        isMoveAttack = bd.getSkillMoveType(params.data.skillId)
        local findSkill = false
        if type(node.config.normalId) == "table" then
            for i , v in pairs(node.config.normalId) do
                if v == params.data.skillId then
                    findSkill = true
                end
            end
        end
        if findSkill or params.data.skillId == node.config.normalId then
            isNormal = true
        end

        -- 获取移动位置
        local movePos, effectPos = bd.getAttackMovePos(params.data.skillId, atkIdx, params.data.affect, isNormal)

        if params.flash then
            node:setPosition(movePos)
            if (params.callback) then
                params.callback(effectPos)
            end
        else
        if isMoveAttack then
            node:runAction(cc.Sequence:create({
            mq.TrackAction:create(0.2 / BattleData.game.speed, movePos),
            cc.CallFunc:create(function()

            params.callback(effectPos)
        end)
        }))
    else
    node:runAction(cc.Sequence:create({
    cc.DelayTime:create(0.1 / BattleData.game.speed),
    cc.CallFunc:create(function()
    params.callback(effectPos)
end)
}))
end
end
else
if (params.callback) then
    params.callback(effectPos)
end
end
end

--移动回对象位置
--[[
params:
idx 		移动对象位置
callback	回调
return:
NULL
]]
function BattleProcess:onMoveBack(params)
    local node = BattleData:findNodeByPos(params.idx)
    if not node or (tolua and tolua.isnull and tolua.isnull(node)) then
        if params.callback then params.callback() end
        return
    end
    local target = bd.BattlePos[params.idx]
    if not target then
        if params.callback then params.callback() end
        return
    end
    local cb = params.callback or function() end
    --BattleData:fixNodeState(node.config.idx , bd.BattleHeroState.eNormal)
    local posx ,posy = node:getPosition()
    local spd = math.max(1, BattleData.game.speed or 1)

    if math.abs(posx - target.x) < 1 and math.abs(posy - target.y) < 1 then
        node:runAction(cc.Sequence:create({
        cc.DelayTime:create(0.2 / spd),
        cc.CallFunc:create(cb)
        }))
    else
    node:runAction(cc.Sequence:create({
    mq.TrackAction:create(0.2 / spd , target),
    cc.CallFunc:create(cb)
    }))
end
end

--处理
--[[
params:
data 		逻辑反馈的战斗数据
requestId	逻辑请求的id号
yuanchen 	远程特殊处理（远程不会再做一次动作）
view 		释放显示准备阶段（闪光）
return:
NULL
]]
function BattleProcess:onDealAction(params)
    if params.view == nil then
        params.view = true
    end

    --战斗结束
    if (not params.data) or (not params.data.action and params.data.result) then
        --步骤结束
        BattleProcess:onStepOver(params.requestId)
        return
    end

    --宠物技能
    if (params.data.action.fromPos == bd.BattleTeamPet)
        or (params.data.action.fromPos == bd.BattleEnemyPet) then
        --处理每回合战斗前buff
        require("ComBattle.BattleStateAction"):excute({data = params.data.beforeStateList, callback = function( ... )
        --处理攻击者攻击前的buff
        require("ComBattle.BattleStateAction"):excute({data = params.data.action.beforeStateList, callback = function( ... )
        --处理宠物攻击效果
        require("ComBattle.BattleSkillAction"):onPetSkillAction({data = params.data , callback = function()
        --处理攻击者攻击后的buff
        require("ComBattle.BattleStateAction"):excute({data = params.data.action.afterStateList, callback = function( ... )
        --关闭背景
        require("ComBattle.BattleSkillAction"):maskLayerDeleteView(params.data.action.fromPos)
        --处理每回合战斗后buff
        require("ComBattle.BattleStateAction"):excute({data = params.data.afterStateList, callback = function( ... )
        local function finishDelayState( ... )
        local affectCount = #params.data.action.affect
        if affectCount == 0 then
            BattleProcess:onStepOver(params.requestId)
            return
        end
        for i , v in pairs(params.data.action.affect) do
            --处理被攻击者受伤后的buff
            require("ComBattle.BattleStateAction"):excute({
            data = v.afterStateList,
            callback = function( ... )
            affectCount = affectCount - 1
            if affectCount == 0 then
                BattleProcess:onStepOver(params.requestId)
            end
        end
        })
    end
end
for i , v in pairs(params.data.action.affect) do
    --处理被攻击者受伤前的buff
    require("ComBattle.BattleStateAction"):excute({
    data = v.beforeStateList,
    callback = function( ... )
end
})
end
--设置放技能结束
if params.data.dead and #params.data.dead ~= 0 then
    local deadCount = #params.data.dead
    for i , v in pairs(params.data.dead) do
        require("ComBattle.BattleFigureNode").killAddRage({posId = v.attackSlotID , rage = v.attackHeroAddRP})
        require("ComBattle.BattleFigureNode").dead({posId = v.deadSlotID , callback = function( ... )
        deadCount = deadCount - 1
        if deadCount == 0 then
            --步骤结束
            if params.data.result and params.data.result.value ~= nil then
                finishDelayState()
            end
        end
    end})
end

if not (params.data.result and params.data.result.value ~= nil) then
    finishDelayState()
end
else
--步骤结束
finishDelayState()
end
end})
end})
end})
end})
end})
return
end

local node = BattleData:findNodeByPos(params.data.action.fromPos)
--人物正在动作
BattleData:fixNodeState(params.data.action.fromPos , bd.BattleHeroState.eSkill)

--处理每回合战斗前buff
require("ComBattle.BattleStateAction"):excute({data = params.data.beforeStateList, callback = function( ... )
--处理攻击者攻击前的buff
require("ComBattle.BattleStateAction"):excute({data = params.data.action.beforeStateList, callback = function( ... )
--判断是普攻还是技攻
if params.data.action.skillId == node.config.normalId then
    --刷新攻击者怒气和生命
    require("ComBattle.BattleFigureNode").changeAction({
    idx = params.data.action.fromPos,
    hp = params.data.action.hp,
    rp = params.data.action.rage,
    })

    --移动到指定位置
    BattleProcess:onMoveTo({data = params.data.action, callback = function( effectPos )
    require("ComBattle.BattleAttackAction"):excute({
    effectPos = effectPos,
    data = params.data.action,
    attackCallback = function( ... )
    --处理攻击者攻击后的buff
    require("ComBattle.BattleStateAction"):excute({data = params.data.action.afterStateList, callback = function( ... )
    BattleData:fixNodeState(params.data.action.fromPos , bd.BattleHeroState.eNormal)
    --处理每回合战斗后buff
    require("ComBattle.BattleStateAction"):excute({data = params.data.afterStateList, callback = function( ... )
    local function finishDelayState( ... )
    local affectCount = #params.data.action.affect
    if affectCount == 0 then
        BattleProcess:onStepOver(params.requestId)
        return
    end
    for i , v in pairs(params.data.action.affect) do
        --处理被攻击者受伤后的buff
        require("ComBattle.BattleStateAction"):excute({
        data = v.afterStateList,
        callback = function( ... )
        affectCount = affectCount - 1
        if affectCount == 0 then
            BattleProcess:onStepOver(params.requestId)
        end
    end
    })
end
end
if params.data.dead and #params.data.dead ~= 0 then
    local deadCount = #params.data.dead
    for i , v in pairs(params.data.dead) do
        require("ComBattle.BattleFigureNode").killAddRage({posId = v.attackSlotID , rage = v.attackHeroAddRP})
        require("ComBattle.BattleFigureNode").dead({posId = v.deadSlotID , callback = function( ... )
        deadCount = deadCount - 1
        if deadCount == 0 then
            --步骤结束
            if params.data.result and params.data.result.value ~= nil then
                finishDelayState()
            end
        end
    end})
end

if not (params.data.result and params.data.result.value ~= nil) then
    finishDelayState()
end
else
--步骤结束
finishDelayState()
end
end})
end})
end,
firstAttackCallback = function( ... )
for i , v in pairs(params.data.action.affect) do
    --处理被攻击者受伤前的buff
    require("ComBattle.BattleStateAction"):excute({
    data = v.beforeStateList,
    callback = function( ... )
end
})
end
if (params.data.result and params.data.result.value ~= nil) then
    if params.data.dead and #params.data.dead ~= 0 then
        require("ComBattle.BattleCameraAction"):deathAnimation({
        parent = BattleData.battle.layer ,
        deadList = params.data.dead,
        })
    end
end
end,
finishCallback = function( ... )
--require("ComBattle.BattleFigureNode").daiji({posId = params.data.action.fromPos , force = false})
end,
})
end})
else
--设置放技能开始
node.config.skillStay = true
--刷新攻击者怒气和生命
require("ComBattle.BattleFigureNode").changeAction({
idx = params.data.action.fromPos,
hp = params.data.action.hp,
rp = params.data.action.rage,
})

node:runAction(cc.ScaleTo:create(0.2, 1.3 * node.originalScale))

require("ComBattle.BattleSkillAction"):onAutoSkillFlash({posId = params.data.action.fromPos , view = params.view , callback = function()
BattleProcess:onMoveTo({data = params.data.action , flash = false, callback = function( effectPos )
require("ComBattle.BattleSkillAction"):excute({
effectPos = effectPos,
data = params.data.action,
yuanchen = params.yuanchen,
attackCallback = function( ... )
--处理攻击者攻击后的buff
require("ComBattle.BattleStateAction"):excute({data = params.data.action.afterStateList, callback = function( ... )
--移动回原地
BattleData:fixNodeState(params.data.action.fromPos , bd.BattleHeroState.eNormal)
--关闭背景
require("ComBattle.BattleSkillAction"):maskLayerDeleteView(params.data.action.fromPos)
--处理每回合战斗后buff
require("ComBattle.BattleStateAction"):excute({data = params.data.afterStateList, callback = function( ... )
local function finishDelayState( ... )
local affectCount = #params.data.action.affect
if affectCount == 0 then
    BattleProcess:onStepOver(params.requestId)
    return
end
for i , v in pairs(params.data.action.affect) do
    --处理被攻击者受伤后的buff
    require("ComBattle.BattleStateAction"):excute({
    data = v.afterStateList,
    callback = function( ... )
    affectCount = affectCount - 1
    if affectCount == 0 then
        BattleProcess:onStepOver(params.requestId)
    end
end
})
end
end
--设置放技能结束
node.config.skillStay = false
if params.data.dead and #params.data.dead ~= 0 then
    local deadCount = #params.data.dead
    for i , v in pairs(params.data.dead) do
        require("ComBattle.BattleFigureNode").killAddRage({posId = v.attackSlotID , rage = v.attackHeroAddRP})
        require("ComBattle.BattleFigureNode").dead({posId = v.deadSlotID , callback = function( ... )
        deadCount = deadCount - 1
        if deadCount == 0 then
            --步骤结束
            if params.data.result and params.data.result.value ~= nil then
                finishDelayState()
            end
        end
    end})
end

if not (params.data.result and params.data.result.value ~= nil) then
    finishDelayState()
end
else
--步骤结束
finishDelayState()
end
end})
end})
end,
finishCallback = function( ... )
--require("ComBattle.BattleFigureNode").daiji({posId = params.data.action.fromPos , force = false})
end,
firstAttackCallback = function( ... )
for i , v in pairs(params.data.action.affect) do
    --处理被攻击者受伤前的buff
    require("ComBattle.BattleStateAction"):excute({
    data = v.beforeStateList,
    callback = function( ... )
end
})
end
if (params.data.result and params.data.result.value ~= nil) then
    if params.data.dead and #params.data.dead ~= 0 then
        require("ComBattle.BattleCameraAction"):deathAnimation({
        parent = BattleData.battle.layer ,
        deadList = params.data.dead,
        })
    end
end
end
})
end})
end})
end
end})
end})
end

--跳过战斗
function BattleProcess:onSkipBattle()
    if not BattleData.stage or not BattleData.battle or BattleData.stage.skipFlag then
        return
    end
    BattleData.stage.skipFlag = true
    if BattleData.battle and BattleData.battle.cameraCleanup then
        pcall(BattleData.battle.cameraCleanup)
    end

    BattleData.stage.isPause = true
    BattleData.stage.logicValve = BattleData.stage.logicValve or {}

    -- Watchdog: if an in-flight attack/Spine animation fails to drain logicValve on skip, finish cleanly
    local battleLayer = BattleData.battle.layer
    if battleLayer and not tolua.isnull(battleLayer) then
        local targetStage = BattleData.stage
        local waitTicks = 0
        local function scheduleWatchdog()
            performWithDelay(battleLayer, function()
                if BattleData.stage ~= targetStage or targetStage.isCallFinish then
                    return
                end
                waitTicks = waitTicks + 1
                if targetStage._skipCalculating and waitTicks < 25 then
                    scheduleWatchdog()
                    return
                end
                targetStage._skipCalculating = false
                if not targetStage.BattleFinishValue then
                    targetStage.BattleFinishValue = { value = false }
                end
                targetStage.logicValve = {}
                targetStage.skillIndex = {}
                targetStage.maskLayerList = {}
                if battleLayer.maskLayer and not tolua.isnull(battleLayer.maskLayer) then
                    battleLayer.maskLayer:stopAllActions()
                    battleLayer.maskLayer:removeFromParent()
                    battleLayer.maskLayer = nil
                end
                BattleProcess:onFinishStage()
            end, 0.5)
        end
        scheduleWatchdog()
    end

    if BattleData.battle.params and BattleData.battle.params.data and
        type(BattleData.battle.params.data.TargetCsHp) == "table" and
        #(BattleData.battle.params.data.TargetCsHp) ~= 0 then

        --快速跳过功能
        BattleData.stage.BattleFinishValue = {value = (BattleData.battle.params.data.IsWinFight == 1) }

        BattleProcess:onStepOver()
    else
    if not BattleData.stage.BattleFinishValue then
        --local waitLayer = require("Common.WaitingLayer").new()
        --BattleData.battle.layer:addChild(waitLayer , bd.BattleLayerZorder.eLoading)
        BattleData:coreSkip({callback = function( ... )
        --waitLayer:removeFromParent()
        BattleData.stage.skipCallback = function(value , data)
        self:refreshSkipHp(value , data)
    end
    --在onStepOver结束
    BattleProcess:onStepOver()
end})
else
BattleProcess:onFinishStage()
end
end
end

function BattleProcess:checkSkillPrevFinish(requestId)
    if not BattleData.stage.skillIndex then
        BattleData.stage.skillIndex = {}
    end

    local allFinish = true
    if #BattleData.stage.skillIndex > 0 then
        for i , v in pairs(BattleData.stage.skillIndex) do
            if (not v.data) or (not v.animFinish)
                or (BattleData:getNodeState(v.posId) == bd.BattleHeroState.eSkill) then
                allFinish = false
                break
            end
        end
    else
    allFinish = false
end
--使用技能失败，可能导致成功多次。
if allFinish then
    local list = {}
    if BattleData.stage.skillIndex and #BattleData.stage.skillIndex > 0 then
        for i , v in pairs(BattleData.stage.skillIndex) do
            table.insert(list , v.data.action)
        end
    end
    if #list ~= 0 then
        local tmp = clone(BattleData.stage.skillIndex)
        for i , v in pairs(tmp) do
            --使用技能立即清除怒气效果
            local tmpNode = BattleData:findNodeByPos(v.posId)
            tmpNode.config.skillStay = true
            tmpNode:refreshTouchEnable()
        end
        --保证第二次执行不会成功
        BattleData.stage.skillIndex = {}
        --技能展示
        require("ComBattle.BattleSkillAction"):skillFeature({dataList = list , callback = function( ... )
        for i , v in pairs(tmp) do
            if #list == 1 and not bd.getSkillMoveType(v.data.action.skillId) then
                BattleProcess:onDealAction({data = v.data , requestId = v.requestId , yuanchen = true , view = false})
            else
            BattleProcess:onDealAction({data = v.data , requestId = v.requestId , view = false})
        end
    end
    tmp = {}
end})
end
end
end

--主动使用技能
function BattleProcess:onSkillInput(idx)
    local currentNode = BattleData:findNodeByPos(idx)
    --设置正在放技能
    currentNode.config.skillStay = true
    currentNode:refreshTouchEnable()

    --向逻辑请求结果
    BattleData:coreNext({
    posId = idx,
    callback = function(data , id)
    if not data or data.state ~= FightRetData_InvokeErrorStatus.eOK then
        dump("使用技能失败！"..id)
        --设置正在放技能
        currentNode.config.skillStay = false
        --currentNode:refreshTouchEnable()
        --技能使用失败，则不加入缓存
        for i , v in pairs(BattleData.stage.skillIndex) do
            if v.posId == idx and v.requestId == id then
                --这里直接删除，会导致checkAllFinish执行成功多次。这个问题在checkAllFinish中解决。
                table.remove(BattleData.stage.skillIndex , i)
                require("ComBattle.BattleSkillAction"):maskLayerDeleteView(v.posId)
                BattleProcess:onStepOver(id)
                dump("释放失败技能的id！"..id)
                break
            end
        end
        --关闭背景
        require("ComBattle.BattleSkillAction"):maskLayerDeleteView(idx)
    else
    --加入缓存列表
    if not BattleData.stage.dealDataList then
        BattleData.stage.dealDataList = {}
    end
    table.insert(BattleData.stage.dealDataList , {data = data , id = id , posId = idx})
    --设置完成标记
    for i , v in pairs(BattleData.stage.skillIndex) do
        if v.posId == idx and v.requestId == id then
            v.data = data
        end
    end
    --检查动作完成
    self:checkSkillPrevFinish(id)
end
end,
beforeCB = function(requestId)
--立即播放技能准备效果
require("ComBattle.BattleSkillAction"):onInputSkillFlash({posId = idx , requestId = requestId , callback = function()
--检查释放所有完成
self:checkSkillPrevFinish(requestId)
end})

if not BattleData.stage.logicValve then
    BattleData.stage.logicValve = {}
end
table.insert(BattleData.stage.logicValve , requestId)
end,
})
end

--每一个步骤结束的回调
function BattleProcess:onStepOver(finishTagId)
    if not BattleData.battle or not BattleData.battle.layer or not BattleData.stage then
        return
    end
    if BattleData.battle.layer.uiLayer then
        --刷新回合数
        BattleData.battle.layer.uiLayer:refreshRoundLabel()
        --刷新挑战数据
        BattleData.battle.layer.uiLayer:displayChallenge()
        --刷新宝藏数据
        BattleData.battle.layer.uiLayer:displayCoinReward()
    end
    --判断是否能跳过
    if BattleData.battle.params and BattleData.battle.params.skip and BattleData.battle.params.skip.display and BattleData.battle.params.skip.func then
        local value = BattleData.battle.params.skip.func(BattleData.stage.round or 1)
        if BattleData.battle.layer.uiLayer then
            BattleData.battle.layer.uiLayer:setSkipButtonEnable(value)
        end
    end

    --判断缓存列表是否执行完成
    self:checkSkillPrevFinish()

    BattleData.stage.logicValve = BattleData.stage.logicValve or {}
    --串行普攻和主动使用技能的流程 减去计数
    if finishTagId then
        local findData = false
        for i , v in pairs(BattleData.stage.logicValve) do
            if v == finishTagId then
                findData = true
                table.remove(BattleData.stage.logicValve , i)
                break
            end
        end
        if not findData then
            dump(finishTagId)
            return
        end
    end

    --能执行下一步骤数据
    local flag = (#(BattleData.stage.logicValve) == 0)
    --延迟一帧，减少卡顿现象
    if BattleData.stage.BattleFinishValue then
        --战斗结束，不用在执行核心循环，只用判断在动画完成后，执行结束代码。
        if flag then
            --战斗结束回调
            BattleProcess:onFinishStage()
        end
    else
    if flag then
        BattleProcess:onCoreLoop()
    end
end
end

--关卡结束
function BattleProcess:onFinishStage( ... )
    if not BattleData.stage or not BattleData.battle then
        return
    end
    --这里先不清理数据，因为战斗结束回调时，动作不一定结束。BattleData中的函数会出错
    --BattleData:clearStage()
    --更新技能状态
    for i , v in pairs(BattleData.stage.nodeList or {}) do
        v:refreshTouchEnable()
    end

    if BattleData.stage.isCallFinish then
        return
    end

    BattleData.stage.isCallFinish = true

    if BattleData.stage.skipCallback then
        --快速跳过
        BattleProcess:onFinishBattle()
    else
    if BattleData.battle.params.data and BattleData.battle.params.data.TeamInfo then
        --组队战
        --判断战斗是否结束
        local isFinish = (BattleData.battle.stageIdx >= #BattleData.battle.data)
        if isFinish then
            BattleProcess:onFinishBattle()
        else
        BattleData.battle.stageIdx = BattleData.battle.stageIdx + 1
        BattleData.battle.layer:onFinishStage()
    end
else
if BattleData.battle.params.data and
    type(BattleData.battle.params.data.TargetCsHp) == "table" and
    #(BattleData.battle.params.data.TargetCsHp) ~= 0 then

    BattleProcess:onFinishBattle()
else
if BattleData.battle.params.data.guider then
    BattleData.battle.guider_BattleCallback()
else
--纪录每场战斗的剩余生命
BattleData:hpRage({callback = function(hp)
if not BattleData.battle.recordHP then
    BattleData.battle.recordHP = {}
end
table.insert(BattleData.battle.recordHP , hp)

--判断战斗是否结束
local isFinish = (BattleData.battle.stageIdx >= #BattleData.battle.data)
if isFinish or not (BattleData.stage.BattleFinishValue and BattleData.stage.BattleFinishValue.value) then
    BattleProcess:onFinishBattle()
else
BattleData.battle.stageIdx = BattleData.battle.stageIdx + 1
if BattleData.battle.params.guider then
    BattleData.battle.guider_BattleCallback()
else
BattleData.battle.layer:onFinishStage()
end
end
end})
end
end
end
end
end

--刷新当前人物血量和怒气
--data可以由服务传，也可以自己计算
function BattleProcess:refreshSkipHp(value , data)
    if type(data) == "table" then
        for i , v in pairs(data) do
            if type(v) == "table" and v.PosId then
                local node = BattleData:findNodeByPos(v.PosId)
                if node then
                    --更新生命数据
                    local targetHp = tonumber(v.HP) or 0
                    local targetRp = tonumber(v.RP) or 0
                    require("ComBattle.BattleFigureNode").changeAction({
                    idx = v.PosId,
                    hp = targetHp - (node.config.cHP or 0),
                    rp = targetRp - (node.config.cRage or 0),
                    isView = false
                    })
                    node:setPosition3D(bd.BattlePos[node.config.idx])
                    if targetHp <= 0 then
                        BattleData:fixNodeState(v.PosId , bd.BattleHeroState.eDead)
                        node:setNodeVisible(false)
                    end
                    if (value and node.config.standType == bd.StandType.eTeammate)
                        or ((not value) and node.config.standType == bd.StandType.eEnemy) then
                        require("ComBattle.BattleFigureNode").win({
                        posId = v.PosId,
                        })
                    end
                end
            end
        end
    end
end

--战斗结束
function BattleProcess:onFinishBattle( ... )
    if not BattleData.stage or not BattleData.battle then
        return
    end
    local finishVal = BattleData.stage.BattleFinishValue and BattleData.stage.BattleFinishValue.value
    local resolvedWin = (finishVal == true)
    if BattleData.stage.skipCallback then
        local skipCb = BattleData.stage.skipCallback
        --标记战斗已结束
        BattleData.battle.allFinish = true
        BattleData:hpRage({callback = function(hpData)
            if skipCb then
                skipCb(resolvedWin, hpData)
            end
            --转换记录为字符串
            BattleData:convertRecordsToString(function(data)
                if BattleData.battle and BattleData.battle.layer and not tolua.isnull(BattleData.battle.layer) then
                    BattleData.battle.layer:onFinishBattle({value = resolvedWin, data = data, isSkip = true})
                end
            end)
        end})
    else
        if BattleData.battle.params and BattleData.battle.params.data and
            type(BattleData.battle.params.data.TargetCsHp) == "table" and
            #(BattleData.battle.params.data.TargetCsHp) ~= 0 then

            local data = BattleData.battle.params.data.TargetCsHp
            --刷新血量
            self:refreshSkipHp(finishVal, data)

            --标记战斗已结束
            BattleData.battle.allFinish = true
            if BattleData.battle.layer and not tolua.isnull(BattleData.battle.layer) then
                BattleData.battle.layer:onFinishBattle({value = resolvedWin, data = data, isSkip = BattleData.stage.skipFlag})
            end
        else
            --获取剩余的生命
            BattleData:hpRage({callback = function(data)
                --刷新血量
                self:refreshSkipHp(finishVal, data)
                --标记战斗已结束
                BattleData.battle.allFinish = true

                --转换记录为字符串
                BattleData:convertRecordsToString(function(strData)
                    if BattleData.battle and BattleData.battle.layer and not tolua.isnull(BattleData.battle.layer) then
                        BattleData.battle.layer:onFinishBattle({value = resolvedWin, data = strData, isSkip = BattleData.stage and BattleData.stage.skipFlag})
                    end
                end)
            end})
        end
    end
end

return BattleProcess
