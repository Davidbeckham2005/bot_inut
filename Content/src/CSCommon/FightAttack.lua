--[[
--    文件名：FightAttack
--    描述：战斗攻击处理
--    创建人：饶建华
--    创建时间：2014-06-27 16:16
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local FightAttack = {}

require("CSCommon.FightEnum") --各种战斗相关枚举
require("CSCommon.LMOperation.PrintCtrl") --打印信息控制
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作
local mTargetModeType = require("CSCommon.TargetModeType") --目标模式类型定义
local mTarget = require("CSCommon.Target") --目标选择表
local mFightBuffModel = require("CSCommon.FightBuffModel") --战斗BUFF模型处理
local mAttackModelOperator = require("CSCommon.AttackModelOperator") --攻击模型相关操作
local mFightExpression = require("CSCommon.FightExpression") --战斗计算表达式

local locMathFloor = math.floor
local locMathMin = math.min
local locMathCeil = math.ceil
local locTableInsert = table.insert


--- 计算出所有存活英雄的5级(5级属性为可能影响到英雄所用技能的状态类BUFF)属性提升的BUFF(正常情况下，BUFF目标阵营不可能为”目标“，因为此时还不知道攻击的”目标“)
-- @param battleCalc 战役计算模块
--
function FightAttack:calcAllHerosBuffLevel5(battleCalc)
    --BUFF触发条件：各类攻击与被攻击、计算前
    local buffUseConditions = {
        attackID = 0, --攻击类型ID
        addAttrEnumIncludeTable = newObject(heroAttributeLevel5), --提升属性允许表(可能为多个条件;只要满足其中一个即可)，加入5级需要预先处理的BUFF
        triggerCondition1Table = {
            [FightEnum_TriggerCondition1.eAttack] = true, --攻击
            [FightEnum_TriggerCondition1.eNormalAttack] = true, --普攻
            [FightEnum_TriggerCondition1.eSkillAttack] = true, --技攻
            [FightEnum_TriggerCondition1.eAttacked] = true, --被攻击
            [FightEnum_TriggerCondition1.eNormalAttacked] = true, --被普攻
            [FightEnum_TriggerCondition1.eSkillAttacked] = true, --被技攻
            [FightEnum_TriggerCondition1.eBeTreated] = true, --被治疗
        }, --触发条件1[1个或多个FightEnum_TriggerCondition1枚举类型]
        triggerCondition2Table = {
            --这里修改为全条件预计算(不管是计算前，计算后，还是某种攻击类型后，都预计算出来)
            [FightEnum_TriggerCondition2.eBeforeCalculation] = true, --计算前
            [FightEnum_TriggerCondition2.eAfterCrit] = true, --暴击后
            [FightEnum_TriggerCondition2.eAfterDodge] = true, --闪避后
            [FightEnum_TriggerCondition2.eAfterBlock] = true, --格挡后
            [FightEnum_TriggerCondition2.eAfterCalculation] = true, --计算后
        }, --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
    }

    --仅计算BUFF值，而不执行加血、加怒动作;不增加到返回数据中(指定的属性不执行实际动作)
    battleCalc.bOnlyCalcBuffValue = newObject(heroAttributeLevel5)

    --将其它不排除的但需要预计算的属性加入提升属性允许表;并且设置为仅计算标志，不进行实质操作
    for k, v in pairs(heroAttributePreCalcOther) do
        buffUseConditions.addAttrEnumIncludeTable[k] = v
        battleCalc.bOnlyCalcBuffValue[k] = v
    end

    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            --存活英雄

            --BUFF计算逻辑
            mFightBuffModel:buffCalc(battleCalc, existHero, buffUseConditions, battleCalc.mFightRetData, nil, nil, nil, nil, nil, nil)
        end
    end

    --取消仅计算BUFF值标志
    battleCalc.bOnlyCalcBuffValue = nil
end

--- 检查眩晕状态(不能进行攻击)
-- @param hero 英雄
-- 如果英雄处于眩晕状态返回true;否则返回false
function FightAttack:checkBanactStat(hero)
    return (hero:getCurrentFightAttributesByKeyNameString("banact") > 0)
end

--- 检查沉默状态(不能进行技攻)
-- @param hero 英雄
-- 如果英雄处于沉默状态返回true;否则返回false
function FightAttack:checkBanraStat(hero)
    return (hero:getCurrentFightAttributesByKeyNameString("banra") > 0)
end

--- 检查麻痹状态(不能进行普攻)
-- @param hero 英雄
-- 如果英雄处于麻痹状态返回true;否则返回false
function FightAttack:checkBannaStat(hero)
    return (hero:getCurrentFightAttributesByKeyNameString("banna") > 0)
end

--- 检查封怒状态(不能涨怒气)
-- @param hero 英雄
-- 如果英雄处于封怒状态返回true;否则返回false
function FightAttack:checkBanrpStat(hero)
    return (hero:getCurrentFightAttributesByKeyNameString("banrp") > 0)
end

--- 检查封血状态(不能涨生命)
-- @param hero 英雄
-- 如果英雄处于封血状态返回true;否则返回false
function FightAttack:checkBanhpStat(hero)
    return (hero:getCurrentFightAttributesByKeyNameString("banhp") > 0)
end

--- 检查英雄是否可以使用技攻
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param bManSkill 是否为手动释放的技能
-- 1) 如果可以使用技攻返回true;否则返回false 2) 返回技攻所需要的怒气值
function FightAttack:checkSkillAttack(battleCalc, hero, bManSkill)
    local needRPValue = 0 --技攻所需要的怒气值

    if hero == nil then
        --英雄不存在
        return false
    end

    if not hero:isAlive() then
        --英雄非生存状态
        return false
    end

    if bManSkill then
        if not hero:getIsFriendsHero() then
            --非“我方”英雄，不允许手动释放技能
            return false
        end
    end

    if self:checkBanactStat(hero) then
        --英雄处于眩晕状态(不能进行攻击)
        return false
    end

    if self:checkBanraStat(hero) then
        --英雄处于沉默状态(不能进行技攻;但能进行普通攻击)
        return false
    end

    if not bManSkill then
        --非手动释放技能

        --获取普通攻击次数
        if self:getNormalAttackedTimes(battleCalc, hero:getSlotID()) > 0 then
            --已攻击英雄表中，普通攻击次数大于0;此时不能进行普通攻击(本回合已进行过普攻)
            return false
        end

        --获取技能攻击次数
        if self:getSkillAttackedTimes(battleCalc, hero:getSlotID()) > 0 then
            --已攻击英雄表中，技能攻击次数大于0;此时不能进行普通攻击(多进行过技攻，减少普攻次数)
            return false
        end
    end

    needRPValue = mAttackModelOperator:skillNeedRP(hero:getRAID())
    if (hero:getRP() < needRPValue) then
        --怒气值不足
        return false
    end

    return true, needRPValue
end

--- 检查英雄是否可以使用普攻
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- 1) 如果可以使用普攻返回true;否则返回false 2) 返回下一次目标选择是否改为选择对方英雄(是否选择对方目标)
function FightAttack:checkNormalAttack(battleCalc, hero)
    if hero == nil then
        --英雄不存在
        return false
    end

    if not hero:isAlive() then
        --英雄非生存状态
        return false
    end

    if self:checkBanactStat(hero) then
        --英雄处于眩晕状态(不能进行攻击)
        --改变下次选择攻击英雄的目标阵营
        return false, true
    end

    if self:checkBannaStat(hero) then
        --英雄处于麻痹状态(不能进行普攻)
        --改变下次选择攻击英雄的目标阵营
        return false, true
    end

    --获取普通攻击次数
    if self:getNormalAttackedTimes(battleCalc, hero:getSlotID()) > 0 then
        --已攻击英雄表中，普通攻击次数大于0;此时不能进行普通攻击(本回合已进行过普攻)
        --改变下次选择攻击英雄的目标阵营
        return false, true
    end

    --获取技能攻击次数
    if self:getSkillAttackedTimes(battleCalc, hero:getSlotID()) > 0 then
        --已攻击英雄表中，技能攻击次数大于0;此时不能进行普通攻击(多进行过技攻，减少普攻次数)
        --改变下次选择攻击英雄的目标阵营
        return false, true
    end

    return true
end

--- 当使用技能时，重置(清0)其怒气值
-- @param hero 英雄
--
function FightAttack:resetRPWhenUseSkill(hero)
    hero:setRP(0)
end

--- 攻击目标选择
-- @param attackHero 攻击者英雄
-- @param battleCalc 战役计算模块
-- 返回被攻击英雄位图索引序列、攻击类型、伤害系数值
function FightAttack:attackTarget(attackHero, battleCalc)
    local targetBitmapIndex = {}
    local attackType --攻击类型(0：伤害;1：治疗)
    local attackFactor --伤害系数值

    local skillID = attackHero:getAttackType() --获取使用的技能ID
    if skillID == nil then
        --技能ID异常
        PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "技能ID异常，检查英雄属性中的naid和raid值是否已设置")
        return targetBitmapIndex, attackType, attackFactor
    end

    --获取技能信息
    local skillInfo = mAttackModelOperator:getSkillInfoFromSkillID(skillID)
    if not skillInfo then
        --此技能属性不存在
        return targetBitmapIndex, attackType, attackFactor
    end

    attackType = skillInfo.type
    attackFactor = skillInfo.factor / 10000 --伤害系数值 = 伤害系数值% / 10000

    --根据目标阵营、目标、目标个数来选择攻击目标
    if skillInfo.targetCampEnum == FightEnum_TargetCamp.eSelfCamp then
        --我方
        targetBitmapIndex = mTarget:targetSelectByTargetEnum(attackHero, battleCalc, skillInfo.targetEnum, true, skillInfo.targetNum)
    elseif skillInfo.targetCampEnum == FightEnum_TargetCamp.eOtherCamp then
        --敌方
        targetBitmapIndex = mTarget:targetSelectByTargetEnum(attackHero, battleCalc, skillInfo.targetEnum, false, skillInfo.targetNum)
    elseif skillInfo.targetCampEnum == FightEnum_TargetCamp.eSelf then
        --自身
        --已确定了攻击目标(攻击者自已)
        targetBitmapIndex = mTarget:targetSelect(attackHero, battleCalc, mTargetModeType.eSelf)
    else
        --非法目标阵营
    end

    return targetBitmapIndex, attackType, attackFactor
end

--- 创建已攻击英雄表
-- @param battleCalc 战役计算模块
--
function FightAttack:createAttackedHerosTable(battleCalc)
    battleCalc.mAttackedHeros = {normal = {}, skill = {}, } --已进行过攻击的英雄列表(槽位号=使用次数)[区分普通攻击和技能攻击](每个回合开始时使用过的次数减1)
end

--- 获取普通攻击次数
-- @param battleCalc 战役计算模块
-- @param heroSlotID 英雄槽位号
-- 返回普通攻击次数
function FightAttack:getNormalAttackedTimes(battleCalc, heroSlotID)
    return battleCalc.mAttackedHeros.normal[heroSlotID] or 0
end

--- 普通攻击次数加1
-- @param battleCalc 战役计算模块
-- @param heroSlotID 英雄槽位号
--
function FightAttack:incNormalAttackedTimes(battleCalc, heroSlotID)
    if battleCalc.mAttackedHeros.normal[heroSlotID] == nil then
        battleCalc.mAttackedHeros.normal[heroSlotID] = 0
    end
    battleCalc.mAttackedHeros.normal[heroSlotID] = battleCalc.mAttackedHeros.normal[heroSlotID] + 1
end

--- 获取技能攻击次数
-- @param battleCalc 战役计算模块
-- @param heroSlotID 英雄槽位号
-- 返回技能攻击次数
function FightAttack:getSkillAttackedTimes(battleCalc, heroSlotID)
    return battleCalc.mAttackedHeros.skill[heroSlotID] or 0
end

--- 技能攻击次数加1
-- @param battleCalc 战役计算模块
-- @param heroSlotID 英雄槽位号
--
function FightAttack:incSkillAttackedTimes(battleCalc, heroSlotID)
    if battleCalc.mAttackedHeros.skill[heroSlotID] == nil then
        battleCalc.mAttackedHeros.skill[heroSlotID] = 0
    end
    battleCalc.mAttackedHeros.skill[heroSlotID] = battleCalc.mAttackedHeros.skill[heroSlotID] + 1
end

--- 一个回合完成后清除一次已攻击英雄表
-- @param battleCalc 战役计算模块
--
function FightAttack:cleanARoundAttackedTimes(battleCalc)
    local locBattleCalcAttackedHerosNormal = battleCalc.mAttackedHeros.normal
    local locBattleCalcAttackedHerosSkill = battleCalc.mAttackedHeros.skill
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            local heroSlotID = existHero:getSlotID()
            if self:getNormalAttackedTimes(battleCalc, heroSlotID) > 0 then
                --进行过普通攻击
                --清除一次普通攻击记录
                locBattleCalcAttackedHerosNormal[heroSlotID] = locBattleCalcAttackedHerosNormal[heroSlotID] - 1
            elseif self:getSkillAttackedTimes(battleCalc, heroSlotID) > 0 then
                --没进行过普通攻击;进行过技能攻击
                --清除一次技能攻击记录
                locBattleCalcAttackedHerosSkill[heroSlotID] = locBattleCalcAttackedHerosSkill[heroSlotID] - 1
            end
        end
    end
end

--- 溅射攻击功能处理
-- @param battleCalc 战役计算模块
-- @param attackHero 攻击者英雄
-- @param victimHero 被攻击者英雄
-- @param fightRecord 新攻击步骤的数据结构
-- @param displayHP 此次攻击造成的生命显示值
--
function FightAttack:SputteringAttack(battleCalc, attackHero, victimHero, fightRecord, displayHP)
    --根据物理攻击显示值，检测和处理”溅射“功能
    displayHP = displayHP or 0
    local specialBuffSputteringAttackFactor = attackHero:getSpecialBuffSputteringAttackFactor()
    if specialBuffSputteringAttackFactor and (not attackHero:getIsUseSkill()) then
        --攻击者设置过溅射值，并且为普通攻击;此时达到溅射条件(生效概率固定为100%)

        --计算溅射影响值(溅射攻击系数 * 显示生命);计算结果应为负值(伤害值)
        local specialBuffSputteringAttackValue = locMathFloor(specialBuffSputteringAttackFactor * displayHP)
        if specialBuffSputteringAttackValue < 0 then
            --获取被攻击者位图索引，并检测上下周边是否存在有效英雄，将存在的有效英雄加入列表
            local bitmapIndex = victimHero:getHeroBitmapIndex()
            local x, y = battleCalc.mBattleMatrix:bitmapIndexToCoordinate(bitmapIndex) --位图索引转坐标
            local neighborsBitmapIndexArray = {}
            --检测坐标对应的英雄是否有效且存活
            local neighborsBitmapIndex = battleCalc.mBattleMatrix:checkCoordinateValid(x, y + 1)
            if neighborsBitmapIndex then
                neighborsBitmapIndexArray[#neighborsBitmapIndexArray + 1] = neighborsBitmapIndex
            end

            --检测坐标对应的英雄是否有效且存活
            neighborsBitmapIndex = battleCalc.mBattleMatrix:checkCoordinateValid(x, y - 1)
            if neighborsBitmapIndex then
                neighborsBitmapIndexArray[#neighborsBitmapIndexArray + 1] = neighborsBitmapIndex
            end

            local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros

            --遍历此次溅射英雄
            for _, v in ipairs(neighborsBitmapIndexArray) do
                --这里先获取受溅射影响的英雄
                local mSputteringHero = locBattleCalcBattleMatrixHeros[v]
                --实际减去受溅射影响的英雄生命
                mSputteringHero:incHP(specialBuffSputteringAttackValue)

                --返回溅射值，用于显示
                --新创建一个被攻击者数据结构
                local mAffectList = fightRecord:newAffectList()
                --将新创建并填充好内容的被攻击者数据结构加入FightRecord.AffectLists
                fightRecord:insertData(mAffectList)

                mAffectList.effect = FightRetData_EffectType.eEffectNormalAttack --攻击类型(如：闪避、暴击、格挡、正常伤害、治疗、暴击治疗)
                mAffectList.posID = mSputteringHero:getSlotID() --被攻击者位置(见BattleCalc模块)
                mAffectList.isSecondFight = mSputteringHero:getIsSecondFight() --被攻击者是否为第二批上场英雄
                mAffectList.hp = specialBuffSputteringAttackValue --被攻击者生命值增减(这里返回用于显示的生命值)
            end
        end
    end
end

--- 一个攻击者英雄进行一次攻击
-- @param battleCalc 战役计算模块
-- @param attackHero 攻击者英雄
-- @param continuousAttack 连续攻击数据结构[ContinuousAttack_AttackInfo结构]
--
function FightAttack:heroAttackATimes(battleCalc, attackHero, continuousAttack)
    local heroSlotID = attackHero:getSlotID()

    if continuousAttack and continuousAttack.buffTypeExcludeTable and (not mTable:isEmptyTable(continuousAttack.buffTypeExcludeTable)) then
        --连续攻击BUFF类型排除表
        battleCalc.mContinuousAttackBuffTypeExcludeTable = continuousAttack.buffTypeExcludeTable
    end

    --在已攻击英雄表中增加记录
    if attackHero:getIsUseSkill() then
        --技能攻击

        --如果指定了连续攻击数据，则不影响此值
        if not continuousAttack then
            self:incSkillAttackedTimes(battleCalc, heroSlotID) --技能攻击次数加1
        end
    else
        --普通攻击

        --如果指定了连续攻击数据，则不影响此值
        if not continuousAttack then
            self:incNormalAttackedTimes(battleCalc, heroSlotID) --普通攻击次数加1
        end
    end

    local targetBitmapIndex
    local attackType --攻击类型(0：伤害;1：治疗)
    local attackFactor --伤害系数值

    --根据attackHero:getAttackType()攻击类型来确定攻击目标
    targetBitmapIndex, attackType, attackFactor = self:attackTarget(attackHero, battleCalc)

    if attackType == 1 then
        --治疗
        --指示被攻击类(被攻击、被普攻、被技攻)BUFF不可以被执行
        battleCalc.mBuffBeAttackedValid = false
    end

    if continuousAttack and continuousAttack.targetBitmapIndex and #continuousAttack.targetBitmapIndex > 0 then
        --指定了攻击目标;强制设置攻击目标为指定目标
        targetBitmapIndex = continuousAttack.targetBitmapIndex
    end

    if (#targetBitmapIndex == 0) and ((battleCalc.mBattleMatrix:getAliveHeroCount(1) == 0) or (battleCalc.mBattleMatrix:getAliveHeroCount(-1) == 0)) then
        --某一方已经没有攻击目标了;并且战役胜负已定
        return
    end

    --新创建一个攻击步骤的数据结构
    local mFightRecord = battleCalc.mFightRetData:newFightRecord()
    --新创建的攻击步骤数据结构加入FightRetData.FightRecords(以避免后面加入时，某些数据加到了此数据前面[那样顺序就混乱了])
    battleCalc.mFightRetData:insertData(mFightRecord)
    mFightRecord.stepID = battleCalc.mFightRetData:getFightRecordCount() --当前攻击步骤ID
    mFightRecord.rp = 0
    -- mFightRecord.rp = attackHero:getRPChangedValue() --攻击者怒气实际变化值
    attackHero:resetRPChangedValue() --重置RPChangedValue
    -- mFightRecord.spd = attackHero:getSPD() --攻击者速度(这里已经攻击者英雄已经恢复了原始冷却速度)
    mFightRecord.posID = attackHero:getSlotID() --攻击者位置(见BattleCalc模块)
    mFightRecord.isSecondFight = attackHero:getIsSecondFight() --攻击者是否为第二批上场英雄
    mFightRecord.SkillID = attackHero:getAttackType() --攻击者使用的技能ID

    --现在允许存在没有被攻击者的情况(比如攻击方只有一个英雄，目标选择配的“怒气最低”(排除自身)，这种情况下没有目标)
    -- if #targetBitmapIndex == 0 then
    --     --未找到被攻击英雄
    --     PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "未找到被攻击英雄")

    --     --设置调用状态标志-未找到被攻击英雄
    --     battleCalc.mFightRetData.invokeErrorStatus = FightRetData_InvokeErrorStatus.eNoVictimHero

    --     return
    -- end

    --这里处理战斗英雄计算前的BUFF队列(攻击目标targetBitmapIndex)
    --这里注意主角使用技能时，某些BUFF需要屏蔽(与BUFF中攻击ID不为0时，需要进行比对，不符者此BUFF不处理)
    --attackHero:getAttackType()攻击ID

    --BUFF触发条件：攻击与(普攻或技攻)、计算前
    local buffUseConditionsAttackHero = {
        attackID = attackHero:getAttackType(), --攻击类型ID
        addAttrEnumExcludeTable = newObject(heroAttributeLevel5), --提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
        triggerCondition1Table = {
            [FightEnum_TriggerCondition1.eAttack] = true, --攻击
        }, --触发条件1[1个或多个FightEnum_TriggerCondition1枚举类型]
        triggerCondition2Table = {
            [FightEnum_TriggerCondition2.eBeforeCalculation] = true, --计算前
        }, --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
        --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
        buffTypeExcludeTable = newObject(buffTypeSpecialHandleEnum), --需要特殊处理的BUFF类型(这里不处理这类BUFF)
    }

    --增加BUFF触发条件
    if attackHero:getIsUseSkill() then
        --技攻
        buffUseConditionsAttackHero.triggerCondition1Table[FightEnum_TriggerCondition1.eSkillAttack] = true
    else
        --普攻
        buffUseConditionsAttackHero.triggerCondition1Table[FightEnum_TriggerCondition1.eNormalAttack] = true
    end

    --BUFF计算逻辑
    mFightBuffModel:buffCalc(battleCalc, attackHero, buffUseConditionsAttackHero, mFightRecord, true, attackHero, targetBitmapIndex, nil, nil, nil)
    --将BUFF类型排除表清空，以免影响到下面的条件使用
    buffUseConditionsAttackHero.buffTypeExcludeTable = nil

    local attackHeroIncRp = 0
    local bHitTarget = false --标志是否命中目标(用于普通攻击，若命中目标，则增加怒气值)
    local attackHeroRP = attackHero:getRP() --获取攻击者英雄的怒气值

    --只要被攻击对象中出现过一次该效果，都需要执行相应的BUFF
    local bEffectCrit = false --指示是否出现过”暴击“或”暴击治疗“
    local bEffectDodge = false --指示是否出现过“闪避”
    local bEffectBlock = false --指示是否出现过“格挡”

    if attackHero:getIsUseSkill() then
        --攻击者使用技能攻击;使用后将怒气值清0
        self:resetRPWhenUseSkill(attackHero) --清空攻击者怒气值

        --清空怒气值之前，需要将减少的怒气值体现在返回值中，否则界面显示不正确
        mFightRecord.rp = mFightRecord.rp - attackHeroRP
    end

    --保存指示被攻击类(被攻击、被普攻、被技攻)BUFF可以被执行标志
    local buffBeAttackedValid = battleCalc.mBuffBeAttackedValid

    --遍历被攻击者
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    for _, v in ipairs(targetBitmapIndex) do
        local affectHP --被攻击者生命值增减
        local affectRP = 0 --被攻击者怒气值增减(被攻击者不增减怒气)
        local effectType --攻击类型(如：闪避、暴击、格挡、正常伤害、治疗、暴击治疗)

        --计算结果非”闪避“
        battleCalc.mCalcEffectDodge = false
        --指示攻击类(攻击、普攻、技攻)BUFF可以被执行
        battleCalc.mBuffAttackValid = true
        --还原指示被攻击类(被攻击、被普攻、被技攻)BUFF可以被执行标志
        battleCalc.mBuffBeAttackedValid = buffBeAttackedValid

        --设置计算之前附加的BUFF标志
        battleCalc.bBuffAddBeforeOrAfterCalc = true

        local mVictimHero = locBattleCalcBattleMatrixHeros[v] --被攻击者英雄

        --新创建一个被攻击者数据结构
        local mAffectList = mFightRecord:newAffectList()
        --将新创建并填充好内容的被攻击者数据结构加入FightRecord.AffectLists
        mFightRecord:insertData(mAffectList)

        ----------------------------------------

        --这里进行攻击者的特殊BUFF处理
        --BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
        buffUseConditionsAttackHero.buffTypeIncludeTable = newObject(buffTypeSpecialHandleEnum) --需要特殊处理的BUFF类型(这里处理这类BUFF)

        buffUseConditionsAttackHero.triggerCondition2Table = {
            --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
            [FightEnum_TriggerCondition2.eBeforeCalculation] = true, --计算前
        }

        --BUFF计算逻辑
        mFightBuffModel:buffCalc(battleCalc, attackHero, buffUseConditionsAttackHero, mFightRecord, true, attackHero, targetBitmapIndex, mVictimHero, nil, nil)
        --将BUFF类型允许表清空，以免影响到下面的条件使用
        buffUseConditionsAttackHero.buffTypeIncludeTable = nil

        ----------------------------------------
        --这里处理被攻击英雄计算前的BUFF队列

        --BUFF触发条件：被攻击与(被普攻或被技攻)、计算前
        local buffUseConditionsVictimHero = {
            attackID = 0, --攻击类型ID
            addAttrEnumExcludeTable = newObject(heroAttributeLevel5), --提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
            triggerCondition1Table = {
                [FightEnum_TriggerCondition1.eAttacked] = true, --被攻击
            }, --触发条件1[1个或多个FightEnum_TriggerCondition1枚举类型]
            triggerCondition2Table = {
                [FightEnum_TriggerCondition2.eBeforeCalculation] = true, --计算前
            }, --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
        }

        if attackType == 1 then
            --被治疗
            --添加 被治疗 类型BUFF执行条件
            buffUseConditionsVictimHero.triggerCondition1Table[FightEnum_TriggerCondition1.eBeTreated] = true
        end

        --增加BUFF触发条件
        if attackHero:getIsUseSkill() then
            --被技攻
            buffUseConditionsVictimHero.triggerCondition1Table[FightEnum_TriggerCondition1.eSkillAttacked] = true
        else
            --被普攻
            buffUseConditionsVictimHero.triggerCondition1Table[FightEnum_TriggerCondition1.eNormalAttacked] = true
        end

        --BUFF计算逻辑
        mFightBuffModel:buffCalc(battleCalc, mVictimHero, buffUseConditionsVictimHero, mAffectList, false, attackHero, targetBitmapIndex, mVictimHero, nil, nil)

        ----------------------------------------

        --计算被攻击者效果类型和伤害值/治疗值(*** 战斗伤害计算模块 ***)
        effectType, affectHP = mFightExpression:calc(attackHero, mVictimHero, battleCalc.mCreateRandom, attackFactor, attackType, attackHeroRP, battleCalc)
        mAffectList.effect = effectType --攻击类型(如：闪避、暴击、格挡、正常伤害、治疗、暴击治疗)
        if effectType ~= FightRetData_EffectType.eEffectDodge then
            --非闪避
            bHitTarget = true --命中目标
        else
            --闪避(不执行计算后的攻击类和被攻击类BUFF)

            --计算结果为”闪避“
            battleCalc.mCalcEffectDodge = true
            --指示攻击类(攻击、普攻、技攻)BUFF不可以被执行
            battleCalc.mBuffAttackValid = false
            --指示被攻击类(被攻击、被普攻、被技攻)BUFF不可以被执行
            battleCalc.mBuffBeAttackedValid = false
        end

        --设置各种计算效果(以便后面执行BUFF条件为各种效果后使用)
        if effectType == FightRetData_EffectType.eEffectDodge then
            --闪避
            bEffectDodge = true
        elseif (effectType == FightRetData_EffectType.eEffectCrit) or (effectType == FightRetData_EffectType.eEffectCritTreatment) then
            --暴击
            bEffectCrit = true
        elseif effectType == FightRetData_EffectType.eEffectBlock then
            --格挡
            bEffectBlock = true
        end

        if continuousAttack and continuousAttack.attackScale then
            --计算出来的伤害值*伤害比率，得到最终伤害值
            affectHP = locMathCeil(affectHP * continuousAttack.attackScale) --伤害比率
        end

        --处理免疫致命一击功能
        if (mVictimHero:getHP() + affectHP) <= 0 then
            --致命一击

            local specialBuffImmuneDie, specialBuffImmuneDieProbability = mVictimHero:getSpecialBuffImmuneDieAndProbability()
            if specialBuffImmuneDie and mFightBuffModel:isTriggerBuff(specialBuffImmuneDieProbability, battleCalc.mCreateRandom) then
                --免疫致命一击

                --将计算出的生命置0
                affectHP = 0
                --清除免疫致命一击功能(已使用过了;只能使用一次)
                mVictimHero:setSpecialBuffImmuneDieAndProbability(nil, 0)

                --返回给显示端
                --返回一条免疫的BUFF结构
                local affectBuffInfo = mFightRecord:newAffectBuffInfo()
                --计算后
                mFightRecord:insertData(affectBuffInfo)

                affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
                affectBuffInfo.buffHeroPosID = mVictimHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
                affectBuffInfo.buffID = 0
                affectBuffInfo.uniqueID = 0
                affectBuffInfo.posID = mVictimHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
                affectBuffInfo.changeCurrentValue = true
                affectBuffInfo.buffFlag = FightRetData_BuffFlag.eBuffFlagImmuneDie --免疫致命一击功能触发
            end
        end

        --设置计算之后附加的BUFF标志
        battleCalc.bBuffAddBeforeOrAfterCalc = false

        if attackHero:getSlotID() ~= mVictimHero:getSlotID() then
            --当攻击者与被攻击者不是同一个英雄时，才清除
            
            --这里清除被攻击英雄计算前产生的BUFF属性提升值
            mFightBuffModel:resetAHeroChangeValueAndBuffTargetInBuff(battleCalc, mVictimHero)
        end

        --清空攻击者英雄计算前产生的buffTypeSpecialHandleEnum类型的BUFF
        mFightBuffModel:resetAHeroChangeValueAndBuffTargetInBuff(battleCalc, attackHero, buffTypeSpecialHandleEnum)

        --BUFF引起的HP变化，“护盾”是否进行防御？能(每个BUFF单独算，如果某个BUFF减血，则“护盾”起作用一次)(现在暂时不防御;不好处理)
        --DAM伤害值是否计算BUFF对HP的影响？算(现在没有计算)

        --BUFF引起的HP、RP暂时不影响到护盾;后面最好将是否使用护盾的检测放到英雄的

        local shieldDefValue = 0

        --这里在需要存在"护盾"时才进行计算
        if mVictimHero:getShieldCount() > 0 then
            --英雄存在"护盾"

            --“护盾”防御物理攻击和减血类BUFF攻击
            local shieldAffectHP = locMathMin(0, affectHP)
            --如果被攻击者有”护盾“，则进行护盾操作(返回护盾的防御量)
            shieldDefValue = mFightBuffModel:useShield(battleCalc, mVictimHero, shieldAffectHP) --使用护盾(如果有可用的话)
        end

        --被攻击者生命增减
        --影响英雄生命属性
        local displayAffectHP = affectHP --保存计算出来的生命值，用于界面显示[返回值](此值仅用于显示)
        affectHP = mVictimHero:incHP(affectHP + shieldDefValue)

        -- 处理反弹伤害(修改为：使用实际减生命来计算;而非之前使用的计算出来的生命)
        local specialBuffAgainstAttacker, specialBuffAgainstAttackerRate = mVictimHero:getSpecialBuffAgainstAttacker()
        if specialBuffAgainstAttacker and (affectHP < 0) then
            -- 如果需要处理概率生效问题，在这里处理

            -- 如果攻击者有特殊天赋（使用技能攻击时，不被反弹伤害），并且使用技能攻击时，不被反弹伤害
            -- if not (attackHero:getSpecialBuffSkillAttackDontAgainst() and attackHero:getIsUseSkill()) then
            -- 修改：如果攻击者有特殊天赋（不被反弹伤害），则不被反弹伤害(之前是要求技攻时才不受反弹影响;现在修改为不管普攻还是技攻，都不受反弹影响)
            --if not attackHero:getSpecialBuffSkillAttackDontAgainst() then
            -- 修改：这里直接修改为检测是否存在”免疫反弹“BUFF
            if attackHero:getCurrentFightAttributesByKeyNameString("immunethorn") > 0 then
                --存在”免疫反伤“
                --返回相应的结构用于显示

                --返回一条免疫的BUFF结构
                local affectBuffInfo = mFightRecord:newAffectBuffInfo()
                --计算后
                mFightRecord:insertData(affectBuffInfo)

                affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
                affectBuffInfo.buffHeroPosID = attackHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
                affectBuffInfo.buffID = 0
                affectBuffInfo.uniqueID = 0
                affectBuffInfo.posID = attackHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
                affectBuffInfo.changeCurrentValue = true
                affectBuffInfo.buffFlag = FightRetData_BuffFlag.eBuffFlagImmuneThorn --相应的免疫功能触发
            else
                --不存在”免疫反伤“
                --可以被反弹伤害

                --被攻击时，反扣攻击者生命(因为affectHP为负值，计算结果为负值，这里如果需要向上取整的话，需要用math.floor，而不是math.ceil)
                local attackHeroHP = locMathFloor(affectHP * specialBuffAgainstAttackerRate)
                --返回攻击者生命减少值
                mFightRecord.hp = (mFightRecord.hp or 0) + attackHeroHP
                --实际减少攻击者生命
                attackHeroHP = attackHero:incHP(attackHeroHP)
            end
        end

        local attackHeroAddRP = 25 --至一个受害者死亡时，攻击者额外增加的怒气值
        local bVictimHeroNotBossAndDead = false --受害者英雄是否为非BOSS且死亡

        --如果受害者死亡，不管是否“重生”，攻击者都要加怒气(但这里不返回英雄死亡信息)
        if not mVictimHero:isAlive() then
            --受害者死亡

            if not attackHero:getIsBoss() then
                --攻击者非BOSS(若攻击者为BOSS，则不增加怒气)

                bVictimHeroNotBossAndDead = true --受害者英雄非BOSS且死亡

                --攻击者额外增加怒气
                attackHeroIncRp = attackHeroIncRp + attackHeroAddRP
                --修改攻击者返回结构中的怒气值(这里减去下面会加上的此怒气值[攻击导致其它英雄阵亡的怒气值单独位置返回，不在这里返回])
                mFightRecord.rp = mFightRecord.rp - attackHeroAddRP
            else
                --攻击者是BOSS，将增加怒气值置nil(下面返回英雄死亡数据时，会使用到此数据)
                attackHeroAddRP = nil
            end
        end

        --计算伤害值DAM(护盾不影响DAM;影响生命类的BUFF要影响DAM)
        --attackType --攻击类型(0：伤害;1：治疗)
        if affectHP < 0 then
            --伤害
            attackHero:setCurTotalDamValue(attackHero:getCurTotalDamValue() + (-1 * affectHP)) --设置本轮作为攻击者给被攻击者造成的总生命值
            if not mVictimHero:getIsBoss() then
                --受害者非BOSS(受害者为BOSS，则不增加怒气)
                affectRP = locMathFloor(-1 * affectHP / mVictimHero:getHP(true) * 100) --受害者英雄增加怒气值
            end
        end

        --被攻击者怒气增减
        affectRP = mVictimHero:incRP(affectRP)
        -- affectRP = mVictimHero:getRPChangedValue() --获取怒气实际变化值
        mVictimHero:resetRPChangedValue() --重置RPChangedValue

        mAffectList.posID = mVictimHero:getSlotID() --被攻击者位置(见BattleCalc模块)
        mAffectList.isSecondFight = mVictimHero:getIsSecondFight() --被攻击者是否为第二批上场英雄
        if affectHP == 0 then
            affectHP = nil --若生命值没减少，则传nil
        end
        if displayAffectHP == 0 then
            displayAffectHP = nil
        end
        mAffectList.hp = displayAffectHP --被攻击者生命值增减(这里返回用于显示的生命值)
        if affectRP == 0 then
            affectRP = nil --若生命值没减少，则传nil
        end
        mAffectList.rp = affectRP --被攻击者怒气值增减

        --处理溅射攻击(此BUFF特殊处理，放在物理攻击这儿来做)
        self:SputteringAttack(battleCalc, attackHero, mVictimHero, mFightRecord, displayAffectHP)

        ----------------------------------------
        --这里处理被攻击英雄计算后的BUFF队列(注意：”暴击治疗“也属于”暴击“的触发条件)

        --直接使用上面已定义的buffUseConditionsVictimHero，修改一些触发条件2后使用
        buffUseConditionsVictimHero.triggerCondition2Table = {
            --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
            [FightEnum_TriggerCondition2.eAfterCalculation] = true, --计算后
        }

        --根据effectType来执行相应攻击效果后的BUFF
        if (effectType == FightRetData_EffectType.eEffectCrit) or (effectType == FightRetData_EffectType.eEffectCritTreatment) then
            --”暴击“或”暴击治疗“;处理”暴击后“
            buffUseConditionsVictimHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterCrit] = true --暴击后
        elseif effectType == FightRetData_EffectType.eEffectDodge then
            --处理“闪避后”
            buffUseConditionsVictimHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterDodge] = true --闪避后
        elseif effectType == FightRetData_EffectType.eEffectBlock then
            --处理“格挡后”
            buffUseConditionsVictimHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterBlock] = true --格挡后
        end

        --BUFF计算逻辑(调用完成后，自动清除BUFF结果)
        mFightBuffModel:buffCalc(battleCalc, mVictimHero, buffUseConditionsVictimHero, mAffectList, false, attackHero, targetBitmapIndex, mVictimHero, true, nil)


        --在BUFF执行完成后再检测受害者英雄是否阵亡(某些英雄具有“重生”的BUFF;如果在前面就检测，会导致“重生”的英雄行为异常)
        if not mVictimHero:isAlive() then
            --受害者死亡

            --增加一个DeadHero结构体，并加入battleCalc.mFightRetData.deadHeros结构体中
            --构造阵亡英雄返回结构
            local deadHero = battleCalc.mFightRetData:newDeadHero()
            deadHero.deadSlotID = mVictimHero:getSlotID() --阵亡英雄槽位号
            deadHero.attackSlotID = attackHero:getSlotID() --攻击英雄槽位号
            deadHero.attackHeroAddRP = attackHeroAddRP --攻击英雄怒气增加值
            battleCalc.mFightRetData:insertDeadHero(deadHero) --构造好数据后才能加入，因为加入数据时，需要根据上面的参数来做一些操作
        else
            --受害者未死亡
            if bVictimHeroNotBossAndDead then
                --但此前已标记为非BOSS且死亡(一般为“重生”)
                --增加的怒气值通过mFightRecord.rp返回(因为此时不会返回英雄死亡结构[原本增加的怒气值是通过此结构返回的])

                --逻辑层上面已经增加了怒气，这里让显示层也增加相应的怒气值
                mFightRecord.rp = mFightRecord.rp + attackHeroAddRP
            end
        end

        ----------------------------------------
        --执行攻击者BUFF，条件：buffTypeSpecialHandleEnum，并且为非计算前类型

        --这里进行攻击者的特殊BUFF处理
        --BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
        buffUseConditionsAttackHero.buffTypeIncludeTable = newObject(buffTypeSpecialHandleEnum) --需要特殊处理的BUFF类型(这里处理这类BUFF)

        buffUseConditionsAttackHero.triggerCondition2Table = {
            --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
            [FightEnum_TriggerCondition2.eAfterCalculation] = true, --计算后
        }

        --根据effectType来执行相应攻击效果后的BUFF
        if (effectType == FightRetData_EffectType.eEffectCrit) or (effectType == FightRetData_EffectType.eEffectCritTreatment) then
            --”暴击“或”暴击治疗“;处理”暴击后“
            buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterCrit] = true --暴击后
        elseif effectType == FightRetData_EffectType.eEffectDodge then
            --处理“闪避后”
            buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterDodge] = true --闪避后
        elseif effectType == FightRetData_EffectType.eEffectBlock then
            --处理“格挡后”
            buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterBlock] = true --格挡后
        end

        --BUFF计算逻辑(调用完成后，自动清除BUFF结果)
        mFightBuffModel:buffCalc(battleCalc, attackHero, buffUseConditionsAttackHero, mFightRecord, true, attackHero, targetBitmapIndex, mVictimHero, true, nil)

        --将BUFF类型允许表清空，以免影响到下面的条件使用
        buffUseConditionsAttackHero.buffTypeIncludeTable = nil

        ----------------------------------------
        --执行攻击者BUFF，条件：非buffTypeSpecialHandleEnum，并且目标阵营枚举为”目标“，非计算前类型

        --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
        buffUseConditionsAttackHero.buffTypeExcludeTable = newObject(buffTypeSpecialHandleEnum) --需要特殊处理的BUFF类型(这里排除这类BUFF)
        --设置目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
        buffUseConditionsAttackHero.targetCampEnumIncludeTable = {[FightEnum_TargetCamp.eTarget] = true}

        --BUFF计算逻辑(调用完成后，自动清除BUFF结果)[设置BUFF目标为被攻击者]
        mFightBuffModel:buffCalc(battleCalc, attackHero, buffUseConditionsAttackHero, mFightRecord, true, attackHero, targetBitmapIndex, mVictimHero, true, {mVictimHero:getHeroBitmapIndex()})

        --取消目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
        buffUseConditionsAttackHero.targetCampEnumIncludeTable = nil
        --将BUFF类型排除表清空，以免影响到下面的条件使用
        buffUseConditionsAttackHero.buffTypeExcludeTable = nil
    end

    --这里清除攻击者英雄计算前产生的BUFF属性提升值
    mFightBuffModel:resetAHeroChangeValueAndBuffTargetInBuff(battleCalc, attackHero)

    if not attackHero:getIsUseSkill() then
        --攻击者使用普通攻击
        if bHitTarget then
            --命中目标

            local isAddRP = true
            if continuousAttack and continuousAttack.dontAddRP then
                --排除某些特殊情况下普攻不加怒气（如：某种特殊的连续攻击）
                isAddRP = false
            end

            if isAddRP then
                --普攻需要加怒气
                if attackHero:getIsBoss() then
                    -- 攻击者为BOSS，怒气增加20
                    attackHeroIncRp = attackHeroIncRp + 20 --使用普通攻击并击中目标的时候，攻击者英雄怒气值增加
                else
                    -- 攻击者非BOSS，怒气增加25
                    attackHeroIncRp = attackHeroIncRp + 25 --使用普通攻击并击中目标的时候，攻击者英雄怒气值增加
                end
            end
        end
    end

    attackHeroIncRp = attackHero:incRP(attackHeroIncRp) --攻击者英雄增加的怒气值(如：攻击导致对方死亡后，需要加额外的怒气值)

    --获取怒气改变值，此值影响到攻击者怒气返回值
    -- mFightRecord.rp = mFightRecord.rp + attackHero:getRPChangedValue()
    mFightRecord.rp = mFightRecord.rp + attackHeroIncRp
    if mFightRecord.rp == 0 then
        mFightRecord.rp = nil --怒气值没变化，传nil
    end
    attackHero:resetRPChangedValue() --清空怒气改变值

    --这里处理战斗英雄计算后的BUFF队列(注意：”暴击治疗“也属于”暴击“的触发条件)

    --设置BUFF类型排除表
    buffUseConditionsAttackHero.buffTypeExcludeTable = newObject(buffTypeSpecialHandleEnum) --需要特殊处理的BUFF类型(这里不处理这类BUFF)

    --直接使用上面已定义的buffUseConditionsAttackHero，修改一些触发条件2后使用
    buffUseConditionsAttackHero.triggerCondition2Table = {
        --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
        [FightEnum_TriggerCondition2.eAfterCalculation] = true, --计算后
    }

    --根据effectType来执行相应攻击效果后的BUFF
    if bEffectCrit then
        --”暴击“或”暴击治疗“;处理”暴击后“
        buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterCrit] = true --暴击后
    end

    if bEffectDodge then
        --处理“闪避后”
        buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterDodge] = true --闪避后
    end

    if bEffectBlock then
        --处理“格挡后”
        buffUseConditionsAttackHero.triggerCondition2Table[FightEnum_TriggerCondition2.eAfterBlock] = true --格挡后
    end

    --因为在被攻击者循环内已经执行了目标阵营枚举为”目标“的BUFF，这里将其排除
    --设置目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
    buffUseConditionsAttackHero.targetCampEnumExcludeTable = {[FightEnum_TargetCamp.eTarget] = true}

    --BUFF计算逻辑(调用完成后，自动清除BUFF结果)
    mFightBuffModel:buffCalc(battleCalc, attackHero, buffUseConditionsAttackHero, mFightRecord, true, attackHero, targetBitmapIndex, nil, true, nil)

    --取消目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
    buffUseConditionsAttackHero.targetCampEnumExcludeTable = nil

    ------------------------
    -- 处理某些情况下攻击者或被攻击者死亡后未执行重生功能
    -- 现实场景：处理攻击者计算后的BUFF导致被攻击者死亡而无法重生的问题
    local deadHeroList = {}

    if not attackHero:isAlive() then
        --攻击者死亡
        if self:hasHeroRebornBuff(attackHero) then
            --带有重生BUFF
            deadHeroList[#deadHeroList + 1] = {bitmapIndex = attackHero:getHeroBitmapIndex(), bAttack = true, }
        end
    end

    --遍历被攻击者
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    for _, v in ipairs(targetBitmapIndex) do
        local mVictimHero = locBattleCalcBattleMatrixHeros[v] --被攻击者英雄

        if not mVictimHero:isAlive() then
            --被攻击者死亡
            if self:hasHeroRebornBuff(mVictimHero) then
                --带有重生BUFF
                deadHeroList[#deadHeroList + 1] = {bitmapIndex = mVictimHero:getHeroBitmapIndex(), bAttack = false, }
            end
        end
    end

    --执行指定条件的BUFF
    for _, v in ipairs(deadHeroList) do
        --这些指定的英雄存在重生功能，并且现在都是死亡状态
        local hero = locBattleCalcBattleMatrixHeros[v.bitmapIndex] --被攻击者英雄

        --BUFF执行条件
        local buffUseConditionsHero = {
            attackID = 0, --攻击类型ID
            triggerCondition1Table = {
                [FightEnum_TriggerCondition1.eAttack] = true, --攻击
                [FightEnum_TriggerCondition1.eNormalAttack] = true, --普攻
                [FightEnum_TriggerCondition1.eSkillAttack] = true, --技攻
                [FightEnum_TriggerCondition1.eAttacked] = true, --被攻击
                [FightEnum_TriggerCondition1.eNormalAttacked] = true, --被普攻
                [FightEnum_TriggerCondition1.eSkillAttacked] = true, --被技攻
                [FightEnum_TriggerCondition1.eBeTreated] = true, --被治疗
            }, --触发条件1[1个或多个FightEnum_TriggerCondition1枚举类型]
            triggerCondition2Table = {
                --这里修改为全条件预计算(不管是计算前，计算后，还是某种攻击类型后，都预计算出来)
                [FightEnum_TriggerCondition2.eBeforeCalculation] = true, --计算前
                [FightEnum_TriggerCondition2.eAfterCrit] = true, --暴击后
                [FightEnum_TriggerCondition2.eAfterDodge] = true, --闪避后
                [FightEnum_TriggerCondition2.eAfterBlock] = true, --格挡后
                [FightEnum_TriggerCondition2.eAfterCalculation] = true, --计算后
            }, --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
            addAttrEnumIncludeTable = {
                [FightEnum_FightAttr.hp] = true, --生命
            },
            buffTypeIncludeTable = {
                [FightEnum_BuffType.eSelfStateTrigger] = true, --自身状态触发
            },
            targetCampEnumIncludeTable = {
                [FightEnum_TargetCamp.eSelf] = true, --自身
            },
        }

        --BUFF计算逻辑(调用完成后，自动清除BUFF结果)
        mFightBuffModel:buffCalc(battleCalc, hero, buffUseConditionsHero, mFightRecord, v.bAttack, attackHero, targetBitmapIndex, nil, true, nil)
    end
end

--- 英雄是否带有重生BUFF
-- @param hero 英雄
-- 若带有重生BUFF返回true；否则返回false
function FightAttack:hasHeroRebornBuff(hero)
    local buffInfoTable = hero:getBuffInfo()
    for _, v in ipairs(buffInfoTable) do
        local locBuffInfoNodeBuffModelInfo = v.buffModelInfo

        --特殊返回值：重生(受致命伤不死)
        if (locBuffInfoNodeBuffModelInfo.typeEnum == FightEnum_BuffType.eSelfStateTrigger) --自身状态触发
            and (locBuffInfoNodeBuffModelInfo.refAttr == FightEnum_FightAttr.hp) --参照属性：生命
            and ((locBuffInfoNodeBuffModelInfo.refCondition == FightEnum_RefCondition.eEqual) or (locBuffInfoNodeBuffModelInfo.refCondition == FightEnum_RefCondition.eLessEqual)) --参照条件：等于或小于等于
            and (locBuffInfoNodeBuffModelInfo.refValue == 0) --参照值：0
            and (locBuffInfoNodeBuffModelInfo.targetCampEnum == FightEnum_TargetCamp.eSelf) --目标阵营枚举：自身
            and (locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.hp) --提升属性：生命
        then
            --英雄自身死亡回血(重生)
            return true
        end
    end

    return false
end


--- 返回
--
return FightAttack