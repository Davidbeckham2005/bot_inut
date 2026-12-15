--[[
文件名：BattleAttackAction
描述：普攻动作的统一入口
创建人：luoyibo
创建时间：2015.05.11
-- ]]

local BattleAttackAction = {}

--执行普攻动作
--[[
params:
effectPos 		技能特效播放位置
data			动作数据
attackCallback	攻击回调
finishCallback	完成回调
firstAttackCallback 第一次伤害回调
return:
NULL
]]
function BattleAttackAction:excute(params)
    local node = BattleData:findNodeByPos(params.data.fromPos)
    if not node or not node.figure or tolua.isnull(node) then
        if params.attackCallback then
            local cb = params.attackCallback
            params.attackCallback = nil
            cb()
        end
        if params.finishCallback then
            params.finishCallback()
        end
        return
    end

    --造成的伤害比例
    local damageCount = 0
    local totalCount = table.getn(params.data.affect)

    -- 表示第几次打击
    local dmgTimes = 0
    local BattleFigureLabel = require("ComBattle.BattleFigureLabel")
    local showPerHit = BattleFigureLabel.shouldShowPerHit()
    local showTotalBanner = BattleFigureLabel.shouldShowTotalBanner()
    local deferredFlushed = false
    local function flushTotalDamageOnce()
        if not showTotalBanner or deferredFlushed then return end
        deferredFlushed = true
        BattleFigureLabel.showActionTotalSummary(params.data)
    end

    local affect_handle_func = function(affectData, affectValue)
    damageCount = damageCount + affectValue

    if affectData.hp and affectData.hp < 0 then
        --加血不会挨打动作
        require("ComBattle.BattleFigureNode").aida({posId = affectData.toPos , callback = function( ... )
        require("ComBattle.BattleFigureNode").daiji({posId = affectData.toPos})
    end})
end

local hpDelta = affectData.hp and affectData.hp * affectValue

require("ComBattle.BattleFigureNode").changeAction({
idx = affectData.toPos,
hp = hpDelta,
rp = affectData.rage and affectData.rage * affectValue,
effect = affectData.effect,
isView = showPerHit,
})
end

local damage_handle_func = function(value, affect)
value = tonumber(value) or 0
if params.firstAttackCallback then
    params.firstAttackCallback()
    params.firstAttackCallback = nil
end
flushTotalDamageOnce()
if affect then
    affect_handle_func(affect, value)
else
for i ,v in pairs(params.data.affect) do
    affect_handle_func(v, value)
end
end

--达到1时表示伤害计算结束
if damageCount - totalCount > 0.01 then
    ui.showFlashView(TR("多次伤害结算！"), 3)
end
if totalCount - damageCount < 1e-5 then
    if params.attackCallback then
        local cb = params.attackCallback
        params.attackCallback = nil
        cb()
    end
end
end

local movedBack = false
local function ensureMoveBack()
    if movedBack then return end
    movedBack = true
    if node and not (tolua and tolua.isnull and tolua.isnull(node)) and node.originalScale then
        node:runAction(cc.ScaleTo:create(0.1, node.originalScale))
    end
    require("ComBattle.BattleProcess"):onMoveBack({idx = params.data.fromPos , callback = function( ... )
        require("ComBattle.BattleFigureNode").daiji({posId = params.data.fromPos})
    end})
end

if BattleData.battle and BattleData.battle.layer then
    performWithDelay(BattleData.battle.layer, function()
        ensureMoveBack()
        if params.attackCallback then
            local remPerTarget = totalCount > 0 and math.max(0, (totalCount - damageCount) / totalCount) or 0
            if remPerTarget > 1e-5 then
                damage_handle_func(remPerTarget)
            end
            if params.attackCallback then
                local cb = params.attackCallback
                params.attackCallback = nil
                cb()
            end
        end
    end, 5.0 / math.max(1, BattleData.game.speed or 1))
end
-- 获得技能配置
local skill_config = BattleData:getAttackByPos(params.data.fromPos , params.data.skillId) or require("ComBattle.Config.config_jinzhan_danti_a")
SkeletonAnimation.action({skeleton = node.figure , action = "pugong" , loop = false ,
completeListener = function(p)
ensureMoveBack()
if params.finishCallback then
    params.finishCallback()
end
end,
eventListener = function(p)
--抖动
p.self = node.figure
bd.handleShakeEvent(p)
-- 处理打击点
local value = bd.checkActionType_daji(p.event.stringValue)
local attack = bd.checkActionType_attack(p.event.stringValue)
if value and skill_config.explode then
    dmgTimes = dmgTimes + 1
    skill_config.explode({from = params.data.fromPos, to = params.data.affect, dmgTimes = dmgTimes, effectPos = clone(params.effectPos), attackCallback = function(newvalue , affect)
    newvalue = newvalue or 1
    damage_handle_func(value * newvalue, affect)
end})
-- 播放技能音效
elseif p.event.stringValue == "audio" then
if skill_config.audiofunc then
    skill_config.audiofunc()
end
-- 播放技能特效
elseif p.event.stringValue == "effect" then
if skill_config.excute then
    skill_config.excute({from = params.data.fromPos, to = params.data.affect, effectPos = params.effectPos, attackCallback = damage_handle_func})
end
elseif p.event.stringValue == "end" then
ensureMoveBack()
elseif attack then
if skill_config.attack then
    skill_config.attack({idx = attack , from = params.data.fromPos, to = params.data.affect, effectPos = params.effectPos, attackCallback = function(value , affect)
    damage_handle_func(value , affect)
    if attack == totalCount then
        ensureMoveBack()
    end
end})
end
end
end
})
end

return BattleAttackAction
