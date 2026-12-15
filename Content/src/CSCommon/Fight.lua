--[[
--    文件名：Fight
--    描述：具体的战斗模块
--    创建人：饶建华
--    创建时间：2014-04-04 15:00
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local Fight = {}

require("CSCommon.LMOperation.PrintCtrl")
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作
local mFightAttack = require("CSCommon.FightAttack") --战斗攻击处理
local mFightBuffModel = require("CSCommon.FightBuffModel") --战斗BUFF模型处理
local mFightTalModel = require("CSCommon.FightTalModel") --战斗天赋模型处理
local mContinuousAttack = require("CSCommon.ContinuousAttack") --连续攻击相关操作

local locTableInsert = table.insert


--[[
--- 恢复英雄原始顺序
-- @param battleCalc 战役计算模块
--
function Fight:resortHeros(battleCalc)
    local locBattleCalcHeros = {}
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        locBattleCalcHeros[existHero:getSlotID()] = existHero
    end

    battleCalc.mHeros = locBattleCalcHeros
end
--]]

--- 重置所有英雄的RPChangedValue和CurTotalDamValue
-- @param battleCalc 战役计算模块
--
function Fight:resetAllHerosRPChangedValueAndCurTotalDamValue(battleCalc)
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        existHero:resetRPChangedValue() --重置RPChangedValue
        existHero:resetCurTotalDamValue() --重置CurTotalDamValue
    end
end

--- 检测英雄是否为本轮阵亡
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- 若刚阵亡则返回true;否则返回false
function Fight:isJustNowDead(battleCalc, hero)
    local locBattleCalcDeadHeros = battleCalc.mDeadHeros
    local heroSlotID = hero:getSlotID()

    if not locBattleCalcDeadHeros[heroSlotID] then
        --英雄本次阵亡
        --加入已阵亡表
        locBattleCalcDeadHeros[heroSlotID] = true

        return true
    end

    --非本次阵亡
    return false
end

--- 检测并返回本轮阵亡的英雄
-- @param battleCalc 战役计算模块
-- 返回本轮阵亡的英雄位图索引表(并自动设置了battleCalc.mFightRetData.deadHeros)
function Fight:detectDeadHeros(battleCalc)
    local locBattleCalcFightRetData = battleCalc.mFightRetData
    local deadHeroBitmapIndex = {} --本轮阵亡英雄位图索引表
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if not existHero:isAlive() then
            --阵亡英雄
            --检测是否为本轮阵亡
            if self:isJustNowDead(battleCalc, existHero) then
                --英雄刚阵亡
                --检测是否已存在于被攻击阵亡英雄表中
                if not locBattleCalcFightRetData:isDeadHeroInDeadHeros(existHero:getSlotID()) then
                    --未存在于被攻击阵亡英雄表中
                    --加入本轮阵亡英雄表
                    --构造阵亡英雄返回结构
                    local deadHero = locBattleCalcFightRetData:newDeadHero()
                    deadHero.deadSlotID = existHero:getSlotID() --阵亡英雄槽位号
                    locBattleCalcFightRetData:insertDeadHero(deadHero) --构造好数据后才能加入，因为加入数据时，需要根据上面的参数来做一些操作

                    --若存在影子英雄，则清除英雄阵亡表中对应的数据;以避免在第二个英雄阵亡时，显示端收不到阵亡消息的问题
                    if battleCalc.mShadowHeros:getSdwHero(existHero:getSlotID()) then
                        battleCalc.mDeadHeros[existHero:getSlotID()] = nil
                    end
                end

                --加入阵亡英雄位图索引表返回
                deadHeroBitmapIndex[#deadHeroBitmapIndex + 1] = existHero:getHeroBitmapIndex()
            end
        end
    end

    return deadHeroBitmapIndex
end

--- 检测手动技能是否合法
-- @param battleCalc 战役计算模块
-- 如果手动技能合法则返回手动释放技能的英雄;否则返回nil
function Fight:checkManSkill(battleCalc)
    local locBattleCalcParam = battleCalc.mParam
    if locBattleCalcParam and locBattleCalcParam.skill then
        --手动释放技能
        --获取手动释放技能的英雄
        local manSkillHero = battleCalc.mHeros[locBattleCalcParam.skill.posID]

        local bCanUseSkill, needRPValue = mFightAttack:checkSkillAttack(battleCalc, manSkillHero, true) --检查英雄是否可以使用技攻
        if not bCanUseSkill then
            --不能使用技攻
            PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "手动使用技能时，不满足使用技攻条件")

            --手动使用技能时，不满足使用技攻条件
            battleCalc.mFightRetData.invokeErrorStatus = FightRetData_InvokeErrorStatus.eErrorUseManSkill
        else
        --可以使用技攻
        return manSkillHero
    end
end

--手动技能释放不合法
return nil
end

--- 获取一个攻击英雄槽位号
-- @param battleCalc 战役计算模块
-- 返回攻击英雄槽位号
function Fight:getAttackHeroSlotID(battleCalc)
    local attackHeroSlotID

    while (attackHeroSlotID == nil) do
        if battleCalc.mIsFriendsAttack == nil then
            --初始值由battleCalc.mIsFriendsAttackPriority确定
            battleCalc.mIsFriendsAttack = battleCalc.mIsFriendsAttackPriority
        end

        if (not battleCalc.mHeroAttackFriendsOrder[battleCalc.mHeroAttackFriendsOrderIdx]) and (not battleCalc.mHeroAttackEnemyOrder[battleCalc.mHeroAttackEnemyOrderIdx]) then
            --双方英雄都已攻击过
            --一个新的回合

            --宠物一次出手
            local bPetsAttack = battleCalc.mPets:fight(battleCalc)
            if bPetsAttack then
                --有宠物进行过攻击，直接返回给显示层进行显示
                break
            end

            battleCalc.mIsFriendsAttack = nil --置空，待下一轮循环时赋初值
            battleCalc.mHeroAttackFriendsOrderIdx = 1 --我方英雄攻击顺序表索引值置1
            battleCalc.mHeroAttackEnemyOrderIdx = 1 --敌方英雄攻击顺序表索引值置1
            battleCalc.mCurRoundCount = battleCalc.mCurRoundCount + 1 --当前战斗回合数加1
            -- battleCalc.mCurFightCount = 1 --重置战斗次数(现在战斗次数不重置，一直累加)

            --一些其它与回合数有关的操作
            mFightAttack:cleanARoundAttackedTimes(battleCalc) --一个回合完成后清除一次已攻击英雄表
        else
        --至少有一方还有英雄未攻击过
        local isFriendsAttack
        if battleCalc.mIsFriendsAttack then
            --我方攻击
            if battleCalc.mHeroAttackFriendsOrder[battleCalc.mHeroAttackFriendsOrderIdx] then
                --取我方英雄槽位号
                isFriendsAttack = true
            else
            --我方英雄已全部攻击过
            --取敌方英雄槽位号
            isFriendsAttack = false
        end
    else
    --敌方攻击
    if battleCalc.mHeroAttackEnemyOrder[battleCalc.mHeroAttackEnemyOrderIdx] then
        --取敌方英雄槽位号
        isFriendsAttack = false
    else
    --敌方英雄已全部攻击过
    --取我方英雄槽位号
    isFriendsAttack = true
end
end

if isFriendsAttack then
    --选我方英雄槽位号
    attackHeroSlotID = battleCalc.mHeroAttackFriendsOrder[battleCalc.mHeroAttackFriendsOrderIdx]
    --我方英雄攻击顺序表索引值加1
    battleCalc.mHeroAttackFriendsOrderIdx = battleCalc.mHeroAttackFriendsOrderIdx + 1
else
--选敌方英雄槽位号
attackHeroSlotID = battleCalc.mHeroAttackEnemyOrder[battleCalc.mHeroAttackEnemyOrderIdx]
--敌方英雄攻击顺序表索引值加1
battleCalc.mHeroAttackEnemyOrderIdx = battleCalc.mHeroAttackEnemyOrderIdx + 1
end
end
end

return attackHeroSlotID
end

--去掉返回信息中的所有函数信息
function Fight:removeFightRetDataFunctionInfo(battleCalc)
    if battleCalc.mFightRetData.deadHeros and (#battleCalc.mFightRetData.deadHeros == 0) then
        --没有阵亡英雄
        battleCalc.mFightRetData.deadHeros = nil
    end
    --移除不需要返回的结构
    battleCalc.mFightRetData.deadHerosSlotID = nil

    --去掉table中所有函数信息
    mTable:removeTableContentByType(battleCalc.mFightRetData, "function")
end

--- 进行一次战斗
-- @param battleCalc 战役计算模块
-- 如果战役结束则返回（友军成功返回true;失败返回false）;否则返回nil
function Fight:fightATimes(battleCalc)
    local fightFinished = nil --战役是否结束和战役结果标识

    --设置计算之前附加的BUFF标志
    battleCalc.bBuffAddBeforeOrAfterCalc = true

    --重置所有英雄的RPChangedValue和当前dam值
    self:resetAllHerosRPChangedValueAndCurTotalDamValue(battleCalc)

    --清空所有存活英雄BUFF中的buffTargets
    mFightBuffModel:resetAllHerosChangeValueAndBuffTargetInBuff(battleCalc)

    --触发条件：攻击、计算前
    --计算出所有存活英雄的5级(5级属性为可能影响到英雄所用技能的状态类BUFF)属性提升的BUFF(正常情况下，BUFF目标阵营不可能为”目标“，因为此时还不知道攻击的”目标“)
    mFightAttack:calcAllHerosBuffLevel5(battleCalc)

    --调用状态标志
    battleCalc.mFightRetData.invokeErrorStatus = FightRetData_InvokeErrorStatus.eOK

    local attackHero --指定攻击者英雄
    local continuousAttack --连续攻击数据结构[ContinuousAttack_AttackInfo结构]

    --选择攻击者英雄
    local manSkillHero = self:checkManSkill(battleCalc) --检查手动技能是否合法
    if manSkillHero then
        --手动释放技能
        manSkillHero:setAttackType(manSkillHero:getRAID()) --设置怒攻ID
        manSkillHero:setIsUseSkill(true) --设置使用技攻标志
        manSkillHero:setIsManSkill(true) --设置为手动释放技能
        -- battleCalc.mCurFightCount = battleCalc.mCurFightCount + 1 --每个回合内的战斗次数加1
        attackHero = manSkillHero --指定攻击者英雄
    elseif not (battleCalc.mParam and battleCalc.mParam.skill) then
    --非手动释放技能

    --这里检测连续攻击数据
    continuousAttack = mContinuousAttack:getFirstAttackInfo(battleCalc) --获取mContinuousAttacks中的第一条数据，并从此表中删除此数据
    if continuousAttack then
        --存在连续攻击数据
        attackHero = continuousAttack.attackHero --取连续攻击数据结构中的攻击者
        attackHero:setIsUseSkill(continuousAttack.isUseSkill) --设置使用技攻还是普攻标志
        attackHero:setAttackType(continuousAttack.attackType) --设置怒攻ID或普攻ID
    else
    --不存在连续攻击数据，走正常攻击目标选择流程

    local autoPlay = battleCalc.mParam and battleCalc.mParam.autoPlay --是否为托管状态

    --攻击者英雄选择
    --英雄数*一个值的目的：以防止英雄中状态类BUFF或手动放多次技能导致无攻击英雄的情况
    local maxCount = battleCalc.mBattleMatrix.mHeroCount * 10
    --while加次数限制的目的：防止程序死循环
    while maxCount > 0 do
        local curHeroSlotID = self:getAttackHeroSlotID(battleCalc) --获取一个攻击英雄槽位号
        if not curHeroSlotID then
            --通常为一个回合结束后，执行宠物攻击
            break
        end

        local curHero = battleCalc.mHeros[curHeroSlotID] --当前攻击者英雄

        if curHero then
            if not curHero:getBuffFightRoundManageBeforeCalcDontInvoke() then
                --需要检测此英雄对其它英雄的回合数限制

                --英雄存在，无论其是否存活，都要检测其施加的BUFF，检测回合数(非存活的英雄有可能在存活时给其它英雄附加了BUFF)
                local buffFightRoundCount = mFightBuffModel:buffFightRoundManage(battleCalc, true, curHero) --对计算前的BUFF回合数进行管理
                if (buffFightRoundCount == 0) and (not curHero:isAlive()) then
                    --英雄已阵亡，并且没有对其它英雄的回合数限制
                    --标记此英雄，使下次不再调用计算前的回合数限制检测
                    curHero:setBuffFightRoundManageBeforeCalcDontInvoke(true)
                end
            end
        end

        --检查英雄是否可以使用技攻
        local bCanUseSkillAttack, needRPValue = mFightAttack:checkSkillAttack(battleCalc, curHero)
        if bCanUseSkillAttack and (autoPlay or (not curHero:getIsFriendsHero())) then
            --托管状态或者“敌方”英雄在非托管状态下，满足使用技攻条件
            --可以进行技攻
            curHero:setAttackType(curHero:getRAID()) --设置怒攻ID
            curHero:setIsUseSkill(true) --设置使用技攻标志
            attackHero = curHero --指定攻击者英雄
            if battleCalc.mIsFriendsAttack ~= nil then
                --非空情况下取反，如果为nil，则不能操作
                battleCalc.mIsFriendsAttack = not battleCalc.mIsFriendsAttack --取另一方作为攻击方
            end
            break
        end

        --检查英雄是否可以使用普攻
        local bCanUseNormalAttack, bChangeTargetCamp = mFightAttack:checkNormalAttack(battleCalc, curHero)
        if bCanUseNormalAttack then
            --可以进行普攻
            curHero:setAttackType(curHero:getNAID()) --设置普攻ID
            curHero:setIsUseSkill(false) --设置使用技攻标志
            attackHero = curHero --指定攻击者英雄
            if battleCalc.mIsFriendsAttack ~= nil then
                --非空情况下取反，如果为nil，则不能操作
                battleCalc.mIsFriendsAttack = not battleCalc.mIsFriendsAttack --取另一方作为攻击方
            end
            break
        end

        if curHero then
            if not curHero:getBuffFightRoundManageAfterCalcDontInvoke() then
                --需要检测此英雄对其它英雄的回合数限制

                --英雄存在，无论其是否存活，都要检测其施加的BUFF，检测回合数(非存活的英雄有可能在存活时给其它英雄附加了BUFF)
                local buffFightRoundCount = mFightBuffModel:buffFightRoundManage(battleCalc, false, curHero) --对计算后的BUFF回合数进行管理
                if (buffFightRoundCount == 0) and (not curHero:isAlive()) then
                    --英雄已阵亡，并且没有对其它英雄的回合数限制
                    --标记此英雄，使下次不再调用计算后的回合数限制检测
                    curHero:setBuffFightRoundManageAfterCalcDontInvoke(true)
                end
            end
        end

        --不能进行技攻和普攻的情况下，检测是否改变下次选择攻击英雄的目标阵营
        if bChangeTargetCamp then
            if battleCalc.mIsFriendsAttack ~= nil then
                --改变下次选择攻击英雄的目标阵营
                battleCalc.mIsFriendsAttack = not battleCalc.mIsFriendsAttack --取另一方作为攻击方
            end
        end

        maxCount = maxCount - 1
    end
end

if attackHero then
    --记录最近一个“我方”非手动使用技能的英雄
    battleCalc.mLastFriendsNonManSkillAttackHero = attackHero:getSlotID()
end
end

if attackHero then
    battleCalc.mCurFightCount = battleCalc.mCurFightCount + 1 --战斗次数加1

    --首次调用时，重新设置BUFF中whoAddBuff为nil的对象
    if battleCalc.mFirstFight then
        --重写BattleCalc:init初始化的BuffInfo中的whoAddBuff等相关字段(使非附加的BUFF能够正确的执行回合数限制)
        mFightBuffModel:rewriteWhoAddBuffInBuffInfo(battleCalc, attackHero:getSlotID())
    end

    --指定了一个攻击者英雄，进行攻击操作
    mFightAttack:heroAttackATimes(battleCalc, attackHero, continuousAttack)

    if not continuousAttack then
        --不存在连续攻击数据（若此次执行连续攻击，则不对BUFF回合数进行处理;否则容易造成刚加上的限BUFF，在连续攻击后BUFF立即消失的问题）

        mFightBuffModel:buffFightRoundManage(battleCalc, false, attackHero) --对计算后的BUFF回合数进行管理
    end

    attackHero:setIsManSkill(false) --清除手动释放技能标志
end

--设置计算之后附加的BUFF标志
battleCalc.bBuffAddBeforeOrAfterCalc = false

--检测并返回本轮阵亡的英雄
local deadHeroBitmapIndex = self:detectDeadHeros(battleCalc)
--移除本轮阵亡的英雄的所有BUFF
mFightBuffModel:removeDeadHerosAllBuff(battleCalc, deadHeroBitmapIndex)

--影子英雄替换操作
battleCalc.mShadowHeros:insteadSdwHeros(battleCalc, deadHeroBitmapIndex)

--这里为了高效执行，去掉所有英雄所有BUFF结点检测的方法;改为按需执行

--检测所有英雄的BUFF队列，移除”限次“或“限回合”已达到的BUFF结点
--mFightBuffModel:removeMaxNumOrMaxTimeArrivedFromBuffInfo(battleCalc)

--遍历需要进行Buff移除检测的英雄表
for _, v in ipairs(battleCalc.mNeedRemoveBuffNodeHeros) do
    --移除一个英雄中”限次“或“限回合”已达到的BUFF结点
    mFightBuffModel:removeAHeroMaxNumOrMaxTimeArrivedFromBuffInfo(battleCalc, v)
end

--heros返回前，恢复英雄原始顺序(为了高效执行，这里去掉非必须的功能)
--self:resortHeros(battleCalc)

--检测战役是否结束(根据上面是否检测同时死亡的情况，可能出现同时死亡)
if battleCalc.mBattleMatrix:getAliveHeroCount(1) == 0 then
    --友方无存活英雄(若同时死亡，战斗失败)
    --战役失败
    fightFinished = false
    if battleCalc.mBattleMatrix:getAliveHeroCount(-1) == 0 then
        --战役因双方同时阵亡而结束
        battleCalc.mFightRetData.resultType = FightRetData_ResultType.eResultAllDead
    else
    --战役正常结束
    battleCalc.mFightRetData.resultType = FightRetData_ResultType.eResultNormal
end
elseif battleCalc.mBattleMatrix:getAliveHeroCount(-1) == 0 then
--敌方无存活英雄
--战役胜利
fightFinished = true
--战役正常结束
battleCalc.mFightRetData.resultType = FightRetData_ResultType.eResultNormal
end

--去掉返回信息中的所有函数信息
self:removeFightRetDataFunctionInfo(battleCalc)

return fightFinished
end

--- 处理一些额外的初始化操作
-- @param battleCalc 战役计算模块
-- 初始化成功返回true;否则返回false
function Fight:initExtra(battleCalc)
    mFightAttack:createAttackedHerosTable(battleCalc) --创建已攻击英雄表

    mFightTalModel:initTal(battleCalc) --天赋初始化操作
    mFightBuffModel:initAttackBuff(battleCalc) --初始化攻击BUFF

    return true
end


--- 返回
--
return Fight
