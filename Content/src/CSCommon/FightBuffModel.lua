--[[
--    文件名：FightBuffModel
--    描述：战斗BUFF模型处理
--    创建人：饶建华
--    创建时间：2014-07-11 16:01
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local FightBuffModel = {}

--[[
--由attack_model触发的BUFF，不需要判断“触发条件1”和“触发条件2”
--]]

require("Config.AttackModel") --攻击模型表
require("Config.BuffModel") --BUFF模型表
require("CSCommon.FightEnum") --各种战斗相关枚举
local mTargetModeType = require("CSCommon.TargetModeType") --目标模式类型定义
local mTarget = require("CSCommon.Target") --目标选择表
require("CSCommon.FightRetData") --每个战斗回合的返回数据结构(对外模块接口)
local mTypeConvert = require("CSCommon.LMType.TypeConvert") --Lua类型转换
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作
local mFightExpression = require("CSCommon.FightExpression") --战斗计算表达式
local mAttackModelOperator = require("CSCommon.AttackModelOperator") --攻击模型相关操作
local mContinuousAttack = require("CSCommon.ContinuousAttack") --连续攻击相关操作

local locMathMin = math.min
local locMathMax = math.max
local locMathFloor = math.floor
local locMathCeil = math.ceil
local locTableRemove = table.remove
local locTableInsert = table.insert
local locAttackModel = AttackModel
local locBuffModel = BuffModel


--需要特殊处理的BUFF类型
buffTypeSpecialHandleEnum = {
    [FightEnum_BuffType.eStateTrigger] = true, --状态触发
    [FightEnum_BuffType.eComparisonAttribute] = true, --属性比较
    --[FightEnum_BuffType.eComparisonAliveHeroCount] = true, --双方存活人数比较触发(此触发条件当攻击多个目标时，只执行一次[这点与"属性比较"不同]；因此不加入此表)
}

--需要预先计算出来的英雄属性[后面会排除计算这些属性](用于BUFF处理时，需要在计算前预先处理的BUFF属性提升值)
heroAttributeLevel5 = {
    --5级英雄属性中需要预先计算出来的
    [FightEnum_FightAttr.banact] = true, --"眩晕"
    [FightEnum_FightAttr.banra] = true, --"沉默"
    [FightEnum_FightAttr.banna] = true, --"麻痹"
    [FightEnum_FightAttr.banrp] = true, --"封怒"
    [FightEnum_FightAttr.banhp] = true, --"封血"

    --6级英雄属性中需要预先计算出来的(此属性后面计算时不能排除，所以不能加入此表中)
    --[FightEnum_FightAttr.hpdot] = true, --"中毒"
    --[FightEnum_FightAttr.hphot] = true, --"持续恢复"

    --7级英雄属性中需要预先计算出来的
    [FightEnum_FightAttr.immunebanact] = true, --"免疫眩晕"
    [FightEnum_FightAttr.immunebanra] = true, --"免疫沉默"
    [FightEnum_FightAttr.immunebanna] = true, --"免疫麻痹"
    [FightEnum_FightAttr.immunebanrp] = true, --"免疫封怒"
    [FightEnum_FightAttr.immunebanhp] = true, --"免疫封血"
    [FightEnum_FightAttr.immunecutrp] = true, --"免疫降怒"
    [FightEnum_FightAttr.immunethorn] = true, --"免疫反伤"
    [FightEnum_FightAttr.immunedebuff] = true, --"免疫负面效果(非控制类)"
}

--需要预先计算出来***但不排除***的英雄属性
heroAttributePreCalcOther = {
    --6级英雄属性中需要预先计算出来的(此属性后面计算时不能排除，所以不能加入此表中)
    [FightEnum_FightAttr.hpdot] = true, --"中毒"
    [FightEnum_FightAttr.hphot] = true, --"持续恢复"
}


--BUFF提升值计算时需要用到的缩放值
local buffAddTypeNumericalScale = 1e2 --BUFF提升类型为 数值 型时的缩放值
local buffAddTypeTotalRatioScale = 1e4 --BUFF提升类型为 总值比率% 型时的缩放值
local buffAddTypeCurrentRatioScale = 1e4 --BUFF提升类型为 当前值比率% 型时的缩放值
local buffAddTypeFightHeroAttackRatioScale = 1e4 --BUFF提升类型为 施放者攻击比% 型时的缩放值
local buffAddTypeDesignatedHeroAttackRatioScale = 1e4 --BUFF提升类型为 指定者攻击比% 型时的缩放值
local buffAddTypeFightHeroDefenseRatioScale = 1e4 --BUFF提升类型为 施放者防御比% 型时的缩放值
local buffAddTypeFightHeroHPRatioScale = 1e4 --BUFF提升类型为 施放者总血量比% 型时的缩放值


--BUFF信息结构
FightBuffModel_BuffInfo = {
    attackID = nil, --指定哪个攻击产生的BUFF，若为0，则忽略(因为主角英雄可能存在多个技能ID，使用前要先进行匹配)[作为另一个触发条件]
    buffModelInfo = nil, --BUFF信息数据(结构如：BuffModel.items[xxxxxxx])
    buffTargets = {}, --BUFF受体信息表
    --[[
        buffTargets 中存储的每个元素的结构：
        {
            bitmapIndex = nil, --目标位图索引
            changeValue = nil, --此目标的改变值
        }
    --]]
    uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
    whoAddBuff = nil, --BUFF施加者英雄槽位号(指示是这个BUFF是哪个英雄加上的)
    bBuffAddBeforeOrAfterCalc = nil, --计算之前附加的BUFF还是计算之后附加的BUFF(true：计算之前附加的; false：计算之后附加的)
    --- 特殊数据
    -- ”护盾“相关数据
    -- shieldAbsorbableAttackValue = nil, --护盾可吸收的伤害值(此值由提升属性、提升值决定)
    shieldAbsorbedAttackValue = nil, --护盾已吸收的伤害值
    -- ”持续类“相关数据
    -- continuedLastEffectToNowTime = nil, --中毒、持续恢复时，上次生效后到现在的时间
    buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
}


--- 获取BUFF目标位图索引表
-- @param buffModelInfo BUFF数据
-- @param battleCalc 战役计算模块
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列
-- 返回获取到的BUFF目标英雄位图索引序列
function FightBuffModel:getBuffTargetBitmapIndex(buffModelInfo, battleCalc, bAttack, buffHero, attackHero, attackTargetBitmapIndex)
    local targetBitmapIndex = {}

    local locBuffModelInfoTargetCampEnum = buffModelInfo.targetCampEnum
    if locBuffModelInfoTargetCampEnum == FightEnum_TargetCamp.eTarget then
        --目标(攻击的默认目标)
        if bAttack then
            --攻击(攻击时，”目标“为被物理攻击的所有英雄)
            if attackTargetBitmapIndex then
                targetBitmapIndex = attackTargetBitmapIndex
            end
        else
            --被攻击(被攻击时，”目标“为攻击者)
            if attackHero then
                targetBitmapIndex[#targetBitmapIndex + 1] = attackHero:getHeroBitmapIndex()
            end
        end
    elseif locBuffModelInfoTargetCampEnum == FightEnum_TargetCamp.eSelfCamp then
        --我方
        targetBitmapIndex = mTarget:targetSelectByTargetEnum(buffHero, battleCalc, buffModelInfo.targetEnum, true, buffModelInfo.targetNum, buffModelInfo, attackTargetBitmapIndex)
    elseif locBuffModelInfoTargetCampEnum == FightEnum_TargetCamp.eOtherCamp then
        --敌方
        targetBitmapIndex = mTarget:targetSelectByTargetEnum(buffHero, battleCalc, buffModelInfo.targetEnum, false, buffModelInfo.targetNum, buffModelInfo, attackTargetBitmapIndex)
    elseif locBuffModelInfoTargetCampEnum == FightEnum_TargetCamp.eSelf then
        --自身
        targetBitmapIndex = mTarget:targetSelect(buffHero, battleCalc, mTargetModeType.eSelf)
    end

    return targetBitmapIndex
end

--- 计算出绝对参照值(RP为值，其它属性为百分比)
-- @param hero (根据需要传入对应的英雄) 需要计算BUFF队列的英雄(携带BUFF的英雄) 或 (物理)被攻击英雄
-- @param buffInfoNode BUFF信息结点
-- 返回绝对参照值
function FightBuffModel:calcRefValue(hero, buffInfoNode)
    local absoluteRefValue = 0

    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr
    local refValue = locBuffInfoNodeBuffModelInfo.refValue
    if refAttr ~= 0 then
        if refAttr == FightEnum_FightAttr.rp then
            --RP为数值
            absoluteRefValue = locMathCeil(refValue / 10000)
        else
            --非RP，取百分比
            if refAttr == FightEnum_FightAttr.dam then
                --伤害值取当前值的百分比
                absoluteRefValue = locMathCeil(hero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr]) * refValue / 10000)
            elseif refAttr >= 500 then
                --5级及以上属性作为数字处理，表示当前是否存在此状态(若为0，则表示非此状态;非0表示为此状态)
                absoluteRefValue = locMathFloor(refValue / 10000)
                if absoluteRefValue ~= 0 then
                    --状态类如果存在该状态，即取1
                    absoluteRefValue = 1
                end
            else
                --原始值的百分比
                absoluteRefValue = locMathCeil(hero:getOriginalFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr]) * refValue / 10000)
            end
        end
    end

    return absoluteRefValue
end

--- 检查参照条件是否满足
-- @param heroAttrValue 英雄属性值
-- @param refCondition 参照条件
-- @param absoluteRefValue 绝对参照值
-- 若满足返回true;否则返回false
function FightBuffModel:checkRefCondition(heroAttrValue, refCondition, absoluteRefValue)
    if refCondition == FightEnum_RefCondition.eGreaterEqual then
        --大于等于(>=)
        if heroAttrValue >= absoluteRefValue then
            return true
        end
    elseif refCondition == FightEnum_RefCondition.eGreater then
        --大于(>)
        if heroAttrValue > absoluteRefValue then
            return true
        end
    elseif refCondition == FightEnum_RefCondition.eEqual then
        --等于(=)
        if heroAttrValue == absoluteRefValue then
            return true
        end
    elseif refCondition == FightEnum_RefCondition.eLess then
        --小于(<)
        if heroAttrValue < absoluteRefValue then
            return true
        end
    elseif refCondition == FightEnum_RefCondition.eLessEqual then
        --小于等于(<=)
        if heroAttrValue <= absoluteRefValue then
            return true
        end
    end

    return false
end

--- BUFF目标生效效果处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
-- @param changeValue 提升值(某些类型的BUFF会根据参照来直接计算出提升值，当存在此值时，就直接使用此值来作为提升值)
-- @param addAttrTimes 提升属性次数(默认值1)
-- @param bStartFighting 指示是否为开场触发(开场触发的BUFF，返回结构中带有开场触发标志)
function FightBuffModel:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, changeValue, addAttrTimes, bStartFighting)
    local bBuffProcessed = false --标识是否已经处理此BUFF

    --获取标志(仅计算BUFF值，而不执行加血、加怒动作;不增加到返回数据中)
    local bOnlyCalcBuffValue = false

    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo

    if battleCalc.bOnlyCalcBuffValue and battleCalc.bOnlyCalcBuffValue[locBuffInfoNodeBuffModelInfo.addAttrEnum] then
        --这些属性不进行实质操作
        bOnlyCalcBuffValue = true
    end

    addAttrTimes = addAttrTimes or 1

    if not bOnlyCalcBuffValue then

        if locBuffInfoNodeBuffModelInfo.addAttrEnum == 0 then
            --特殊：当提升属性位置为0时，特殊处理，把提升值当作BuffID来附加一条BUFF
            self:buffRuleAdditional(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, true)

            return
        end

        --当bOnlyCalcBuffValue未指定时，才进行“限次”处理(若指定bOnlyCalcBuffValue为true，则不处理“限次”)
        if (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) and (locBuffInfoNodeBuffModelInfo.maxNum > 0) then
            --减少1次“限次”
            locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
            if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
                --达到"限次"
                battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
            end
        end
    end

    --遍历BUFF目标
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    for _, v in ipairs(buffInfoNode.buffTargets) do
        local buffTarget = v --BUFF目标信息
        local buffTargetHero = locBattleCalcBattleMatrixHeros[buffTarget.bitmapIndex] --目标英雄

        while true do

            ----------------------------------
            --预计算控制区，遇到已计算过的预计算值，这里忽略，不再进行逻辑处理和显示返回
            if buffTarget.preCalc then
                --预计算值，忽略
                break
            end

            if bOnlyCalcBuffValue then
                buffTarget.preCalc = true --标志为预计算值
            end
            ----------------------------------

            --计算BUFF受体提升属性值
            --将对每个英雄的影响值单独存放
            buffTarget.changeValue = self:calcChangePropertyValues(battleCalc, buffInfoNode, buffHero, buffTargetHero)

            --强制使用传入的提升值(某些类型的BUFF会根据参照来直接计算出提升值，当存在此值时，就直接使用此值来作为提升值)
            buffTarget.changeValue = changeValue or buffTarget.changeValue

            --改变值需要乘以提升属性次数
            buffTarget.changeValue = buffTarget.changeValue * addAttrTimes

            local changeValue = buffTarget.changeValue or 0
            if (buffTargetHero:getSpecialBuffDontDecRP()) and (locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.rp) and (changeValue < 0) then
                --特殊BUFF：怒气不会减少
                break
            end

            --检查是否清除负面BUFF
            if locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.debuff then
                --清除负面BUFF(特殊处理)
                local buffInfoTable = buffTargetHero:getBuffInfo()
                local tableRemoveIndex = {}
                for ii, vv in ipairs(buffInfoTable) do
                    if vv.buffModelInfo.isDebuff then
                        --负面BUFF
                        vv.buffFlag = FightRetData_BuffFlag.eBuffFlagDeBuff --清除负面效果
                        tableRemoveIndex[#tableRemoveIndex + 1] = ii
                    end
                end

                if not bOnlyCalcBuffValue then
                    --清除目标英雄BUFF队列中的负面BUFF
                    self:removeAHeroInvalidBuff(battleCalc, buffTargetHero, tableRemoveIndex)
                end
            else
                --非清除负面BUFF

                --构造返回结构
                local affectBuffInfo = fightRecord:newAffectBuffInfo()
                if locBuffInfoNodeBuffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
                    --计算前
                    if not bOnlyCalcBuffValue then
                        fightRecord:insertData(affectBuffInfo, true)
                    end
                else
                    --计算后
                    if not bOnlyCalcBuffValue then
                        fightRecord:insertData(affectBuffInfo)
                    end
                end

                affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
                affectBuffInfo.bStartFighting = bStartFighting --开场触发指示
                affectBuffInfo.buffHeroPosID = buffHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
                affectBuffInfo.buffID = locBuffInfoNodeBuffModelInfo.ID
                affectBuffInfo.uniqueID = buffInfoNode.uniqueID
                affectBuffInfo.posID = buffTargetHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
                affectBuffInfo.changeCurrentValue = true
                affectBuffInfo.attrType = locBuffInfoNodeBuffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)
                affectBuffInfo.buffFlag = buffInfoNode.buffFlag ----BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)

                -- 满足这些条件才显示效果（BUFF返回类型加个字段控制是否可以显示）：
                -- 触发条件2=计算前
                -- 类型=瞬时改变
                -- 目标阵营枚举=自身
                if (locBuffInfoNodeBuffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation) and
                    (locBuffInfoNodeBuffModelInfo.typeEnum == FightEnum_BuffType.eInstantaneousChange) and
                    (locBuffInfoNodeBuffModelInfo.targetCampEnum == FightEnum_TargetCamp.eSelf)
                then
                    affectBuffInfo.bUIDisplayable = true --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
                end

                --处理持续类BUFF(中毒和持续恢复)
                if locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.hpdot then
                    --中毒(计算出来的changeValue都是正值;中毒需要改成负值)
                    buffTarget.changeValue = -1 * buffTarget.changeValue --中毒为生命减少
                    affectBuffInfo.attrType = FightEnum_FightAttr.hp --中毒影响的英雄属性为生命
                elseif locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.hphot then
                    --持续恢复
                    affectBuffInfo.attrType = FightEnum_FightAttr.hp --持续恢复影响的英雄属性为生命
                end

                --检查提升属性是否为速度(特殊处理)
                if locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.spd then
                    --速度处理
                    buffTarget.changeValue = -1 * buffTarget.changeValue --速度值越大，速度越慢
                    affectBuffInfo.changeCurrentValue = false --修改原始值
                end

                affectBuffInfo.attrChangeValue = buffTarget.changeValue --属性改变值

                if affectBuffInfo.attrType == FightEnum_FightAttr.hp then
                    --生命处理

                    --英雄属性生命改变
                    local changeValue = buffTarget.changeValue or 0
                    local hpChanged = changeValue

                    affectBuffInfo.attrChangeValue = hpChanged --返回给显示的值为计算值，并非实际值

                    if not bOnlyCalcBuffValue then
                        local bIncHP = true --允许加血
                        --注意：这里检测英雄是否阵亡，不能使用默认的isAlive(默认的isAlive会把当前buff中的值进行总值计算)
                        --     这里直接去获取hp值(buffTargetHero.mCurrentFightAttributesContent.hp)进行检测
                        --     这里在isAlive中增加了个直接获取hp值的功能(设置ignoreHPInBuff参数为true，忽略BUFF影响)
                        if not buffTargetHero:isAlive(true) then
                        --if buffTargetHero.mCurrentFightAttributesContent.hp <= 0 then
                            --待加血英雄阵亡
                            if affectBuffInfo.buffFlag ~= FightRetData_BuffFlag.eBuffFlagReborn then
                                --待加血英雄已阵亡，并且非重生
                                --不能加血(英雄阵亡后，只允许重生的情况下加血)
                                bIncHP = false --不许加血

                                --这里特殊处理BUFF的返回加血量
                                affectBuffInfo.attrChangeValue = 0 --返回给显示的值为计算值，并非实际值
                            end
                        end

                        if bIncHP then
                            --允许加血
                            hpChanged = buffTargetHero:incHP(changeValue) --修改生命
                        end
                    end

                    --再次检测重生标记的条件是否满足(除了配置文件中的各种条件外，这里还要检测英雄是否真的重生了)
                    if affectBuffInfo.buffFlag == FightRetData_BuffFlag.eBuffFlagReborn then
                        --上面已经标记为重生
                        --这里检测此英雄是否真的重生了
                        if not buffTargetHero:isAlive() then
                            --实际没有重生起来
                            affectBuffInfo.buffFlag = nil --取消重生标记
                        end
                    end

                    -- affectBuffInfo.attrChangeValue = hpChanged --修正属性改变值

                    if locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.hp then
                        --直接修改生命的，标记为BUFF已处理(还可能存在中毒和持续恢复，这两种情况下，不能设置BUFF为已处理)
                        bBuffProcessed = true --此BUFF标志为已处理
                    end
                elseif affectBuffInfo.attrType == FightEnum_FightAttr.rp then
                    --怒气处理

                    --英雄属性怒气改变
                    local changeValue = buffTarget.changeValue or 0

                    if (changeValue < 0) and (buffTargetHero:getCurrentFightAttributesByKeyNameString("immunecutrp") > 0) then
                        --被降怒英雄存在”免疫降怒“功能
                        --构造并返回”免疫降怒“相关功能
                        affectBuffInfo.attrChangeValue = nil --必须将属性改变值置空，否则显示的时候将减去相应的属性值
                        affectBuffInfo.attrType = nil --属性类型直接置空
                        affectBuffInfo.buffHeroPosID = buffTargetHero:getSlotID() --BUFF携带者英雄槽位号直接使用被BUFF攻击的英雄槽位号
                        affectBuffInfo.buffFlag = FightRetData_BuffFlag.eBuffFlagImmuneCUTRP --返回”免疫降怒“标志
                    else
                        --被降怒英雄不存在”免疫降怒“功能
                        local rpChanged = changeValue
                        if not bOnlyCalcBuffValue then
                            rpChanged = buffTargetHero:incRP(changeValue) --修改怒气
                        end

                        affectBuffInfo.attrChangeValue = rpChanged --修正属性改变值
                    end

                    bBuffProcessed = true --此BUFF标志为已处理
                end
            end

            break
        end
    end

    if not bBuffProcessed then
        --检测buffInfoNode.buffTargets中是否所有changeValue都为nil
        --若都为空，说明所有BUFF目标都免疫掉(免疫沉默和眩晕)，此时清空BUFF中的buffTargets
        local isAllNil = true
        for _, v in ipairs(buffInfoNode.buffTargets) do
            if v.changeValue then
                isAllNil = false
                break
            end
        end

        if isAllNil then
            bBuffProcessed = true --此BUFF标志为已处理
        end
    end

    if bBuffProcessed then
        --清空英雄BUFF中的buffTargets
        buffInfoNode.buffTargets = {}
    end
end

--- 损失加成BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
function FightBuffModel:buffRuleLossAddition(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --检查参照条件
    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr
    local curRefAttrValue = buffHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr]) --获取当前参照属性值
    local orgRefAttrValue = buffHero:getOriginalFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr]) --获取原始参照属性值
    --计算出绝对参照值
    local absoluteRefValue = self:calcRefValue(buffHero, buffInfoNode) --即差值达到此值，即可提升一次属性
    local addAttrTimes = locMathFloor((orgRefAttrValue - curRefAttrValue) / absoluteRefValue) --可提升属性次数

    if addAttrTimes == 0 then
        --不能提升属性值
        return
    end

    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, nil, addAttrTimes) --BUFF目标生效效果处理
end

--- 牺牲加成BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
function FightBuffModel:buffRuleSacrificeAddition(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --计算出绝对参照值
    local absoluteRefValue = self:calcRefValue(buffHero, buffInfoNode) --当前属性需要减少此值
    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr
    --获取当前属性值
    local curAttrValue = buffHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr])
    local modifyAttrValue = locMathMax(curAttrValue - absoluteRefValue, 1) --最少要给当前属性剩余1点
    local actualChangeValue = modifyAttrValue - curAttrValue --属性实际改变值
    buffHero:setCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr], modifyAttrValue)

    --构造返回结构(上面修改了属性值，这里增加属性值修改的返回)
    local affectBuffInfo = fightRecord:newAffectBuffInfo()
    if locBuffInfoNodeBuffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
        --计算前
        fightRecord:insertData(affectBuffInfo, true)
    else
        --计算后
        fightRecord:insertData(affectBuffInfo)
    end
    affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
    affectBuffInfo.buffHeroPosID = buffHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
    affectBuffInfo.buffID = locBuffInfoNodeBuffModelInfo.ID
    affectBuffInfo.uniqueID = buffInfoNode.uniqueID
    affectBuffInfo.posID = buffHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
    affectBuffInfo.changeCurrentValue = true
    affectBuffInfo.attrType = refAttr --属性值(见FightEnum_FightAttr枚举)
    affectBuffInfo.attrChangeValue = actualChangeValue --属性改变值

    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
end

--- 瞬时改变BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
function FightBuffModel:buffRuleInstantaneousChange(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
end

--- 状态触发BUFF规则处理(参照条件为参照目标的[不同目标计算出来的提升值可能不同!!])
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param attackHero 攻击者英雄
-- @param attackTargetHero (物理)被攻击英雄[本轮：一次被攻击者英雄遍历循环中]
function FightBuffModel:buffRuleStateTrigger(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --buffHero自己
    local targetHero
    if bAttack then
        --携带BUFF的英雄为攻击者;目标取被攻击者英雄
        targetHero = attackTargetHero
    else
        --携带BUFF的英雄为被攻击者;目标取攻击者英雄
        targetHero = attackHero
    end

    if targetHero == nil then
        --缺少目标英雄(本条BUFF配置有问题)
        return
    end

    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr
    local heroAttrValue = targetHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr])
    local refCondition = locBuffInfoNodeBuffModelInfo.refCondition
    --计算出绝对参照值
    local absoluteRefValue = self:calcRefValue(targetHero, buffInfoNode)

    if self:checkRefCondition(heroAttrValue, refCondition, absoluteRefValue) then
        --满足参照条件

        self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
    end
end

--- 属性比较BUFF规则处理(参照条件为：自己属性与对方属性比较[自己是攻击者，则与被攻击者属性比较;自己是被攻击者，则与攻击者属性比较])
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param attackHero 攻击者英雄
-- @param attackTargetHero (物理)被攻击英雄[本轮：一次被攻击者英雄遍历循环中]
function FightBuffModel:buffRuleComparisonAttribute(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --buffHero自己
    local targetHero
    if bAttack then
        --携带BUFF的英雄为攻击者;目标取被攻击者英雄
        targetHero = attackTargetHero
    else
        --携带BUFF的英雄为被攻击者;目标取攻击者英雄
        targetHero = attackHero
    end

    if targetHero == nil then
        --缺少目标英雄(本条BUFF配置有问题)
        return
    end

    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr
    local selfAttrValue = buffHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr])
    local targetAttrValue = targetHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr])
    local refCondition = locBuffInfoNodeBuffModelInfo.refCondition
    if self:checkRefCondition(selfAttrValue, refCondition, targetAttrValue) then
        --满足参照条件

        self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
    end
end

--- 双方存活人数比较触发BUFF规则处理(参照条件为：已方存活人数与对方存活人数比较[自己是攻击者，则与被攻击者方比较;自己是被攻击者，则与攻击者方比较])
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param attackHero 攻击者英雄
-- @param attackTargetHero (物理)被攻击英雄[本轮：一次被攻击者英雄遍历循环中]
function FightBuffModel:buffRuleComparisonAliveHeroCount(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    local magic = buffHero:getIsFriendsHero() and 1 or -1 --指示Buff携带者为友方还是敌方
    local buffHeroAliveCount = battleCalc.mBattleMatrix:getAliveHeroCount(magic) --获取Buff携带者已方存活的英雄数
    local buffHeroAnotherAliveCount = battleCalc.mBattleMatrix:getAliveHeroCount(-1 * magic) --获取Buff携带者对方存活的英雄数
    local refCondition = locBuffInfoNodeBuffModelInfo.refCondition

    if self:checkRefCondition(buffHeroAliveCount, refCondition, buffHeroAnotherAliveCount) then
        --满足参照条件

        self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
    end
end

--- 特殊BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列
function FightBuffModel:buffRuleSpecial(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, attackTargetBitmapIndex)
    --根据BUFF提升值中对应的BuffID来处理特殊BUFF

    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if (locBuffInfoNodeBuffModelInfo.addValue >= 90020000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90029999) then
        --普通攻击杀死目标后继续攻击下一个目标(可能触发BUFF，继续杀死目标后一直继续)

        if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
            --概率不触发
            return
        end

        if not buffHero:isAlive() then
            --BUFF携带者非存活状态
            return
        end

        --限次检测
        if (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) and (locBuffInfoNodeBuffModelInfo.maxNum > 0) then
            --减少1次“限次”
            locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
            if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
                --达到"限次"
                battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
            end
        end

        local bTargetKilled = false --指示是否杀死物理攻击目标
        --遍历所有被物理攻击的英雄位图序列
        local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
        for _, v in ipairs(attackTargetBitmapIndex) do
            local mVictimHero = locBattleCalcBattleMatrixHeros[v] --被攻击者英雄
            if mVictimHero and (not mVictimHero:isAlive()) then
                --被攻击者英雄阵亡
                bTargetKilled = true
                break
            end
        end

        if bTargetKilled then
            --触发继续攻击下一个目标

            --新建一个ContinuousAttack_AttackInfo结构，并加入battleCalc.mContinuousAttacks
            local continuousAttack = mContinuousAttack:newAttackInfo()
            mContinuousAttack:insertAttackInfo(battleCalc, continuousAttack)

            continuousAttack.attackHero = buffHero --连续攻击者
            continuousAttack.isUseSkill = false --使用普通攻击
            continuousAttack.attackType = buffHero:getNAID() --设置普攻ID
            if locBuffInfoNodeBuffModelInfo.refValue ~= 0 then
                -- 如果配置为0，即直接按普攻结果计算，不再乘伤害比率;否则设置伤害比率值
                continuousAttack.attackScale = locBuffInfoNodeBuffModelInfo.refValue / 10000 --伤害比率(计算出来的最终伤害值乘以此比率，得到最终伤害值)
            end
            continuousAttack.buffTypeExcludeTable = nil --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
            continuousAttack.buffID = locBuffInfoNodeBuffModelInfo.ID
        end
    elseif (locBuffInfoNodeBuffModelInfo.addValue >= 90030000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90039999) then
        --发动2次普通攻击(第二次单独计算，不触发特殊BUFF，二次普攻要加怒气)

        if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
            --概率不触发
            return
        end

        if not buffHero:isAlive() then
            --BUFF携带者非存活状态
            return
        end

        --限次检测
        if (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) and (locBuffInfoNodeBuffModelInfo.maxNum > 0) then
            --减少1次“限次”
            locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
            if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
                --达到"限次"
                battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
            end
        end

        --新建一个ContinuousAttack_AttackInfo结构，并加入battleCalc.mContinuousAttacks
        local continuousAttack = mContinuousAttack:newAttackInfo()
        mContinuousAttack:insertAttackInfo(battleCalc, continuousAttack)

        continuousAttack.attackHero = buffHero --连续攻击者
        continuousAttack.isUseSkill = false --使用普通攻击
        --continuousAttack.dontAddRP = true --二次普攻不加怒气(修改为：要加怒气)
        continuousAttack.attackType = buffHero:getNAID() --设置普攻ID
        if locBuffInfoNodeBuffModelInfo.refValue ~= 0 then
            -- 如果配置为0，即直接按普攻结果计算，不再乘伤害比率;否则设置伤害比率值
            continuousAttack.attackScale = locBuffInfoNodeBuffModelInfo.refValue / 10000 --伤害比率(计算出来的最终伤害值乘以此比率，得到最终伤害值)
        end
        --屏蔽“特殊BUFF”类型的执行
        continuousAttack.buffTypeExcludeTable = {[FightEnum_BuffType.eSpecial] = true} --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
        continuousAttack.buffID = locBuffInfoNodeBuffModelInfo.ID
    elseif (locBuffInfoNodeBuffModelInfo.addValue >= 90050000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90059999) then
        --格挡后反击目标，造成攻击伤害(所有BUFF都不执行[改为允许"状态触发"、"属性比较"、"自身状态触发"类型的BUFF触发];不加怒气)

        if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
            --概率不触发
            return
        end

        if not buffHero:isAlive() then
            --BUFF携带者非存活状态
            return
        end

        --限次检测
        if (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) and (locBuffInfoNodeBuffModelInfo.maxNum > 0) then
            --减少1次“限次”
            locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
            if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
                --达到"限次"
                battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
            end
        end

        --新建一个ContinuousAttack_AttackInfo结构，并加入battleCalc.mContinuousAttacks
        local continuousAttack = mContinuousAttack:newAttackInfo()
        mContinuousAttack:insertAttackInfo(battleCalc, continuousAttack)

        continuousAttack.attackHero = buffHero --连续攻击者
        continuousAttack.targetBitmapIndex = {attackHero:getHeroBitmapIndex()} --连续攻击的目标位图序列(反击攻击者)
        continuousAttack.isUseSkill = false --使用普通攻击
        continuousAttack.dontAddRP = true --不加怒气
        continuousAttack.attackType = buffHero:getNAID() --设置普攻ID
        if locBuffInfoNodeBuffModelInfo.refValue ~= 0 then
            -- 如果配置为0，即直接按普攻结果计算，不再乘伤害比率;否则设置伤害比率值
            continuousAttack.attackScale = locBuffInfoNodeBuffModelInfo.refValue / 10000 --伤害比率(计算出来的最终伤害值乘以此比率，得到最终伤害值)
        end
        --屏蔽“所有BUFF”类型的执行[改为允许"状态触发"、"属性比较"、"自身状态触发"、"双方存活人数比较触发"类型的BUFF触发]
        continuousAttack.buffTypeExcludeTable = {}
        for _, v in pairs(FightEnum_BuffType) do
            continuousAttack.buffTypeExcludeTable[v] = true
        end
        continuousAttack.buffTypeExcludeTable[FightEnum_BuffType.eStateTrigger] = nil --允许 状态触发
        continuousAttack.buffTypeExcludeTable[FightEnum_BuffType.eComparisonAttribute] = nil --允许 属性比较
        continuousAttack.buffTypeExcludeTable[FightEnum_BuffType.eSelfStateTrigger] = nil --允许 自身状态触发
        continuousAttack.buffTypeExcludeTable[FightEnum_BuffType.eComparisonAliveHeroCount] = nil --允许 双方存活人数比较触发
        --continuousAttack.buffTypeExcludeTable = {[FightEnum_BuffType.eSpecial] = true} --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
        continuousAttack.buffID = locBuffInfoNodeBuffModelInfo.ID
    elseif locBuffInfoNodeBuffModelInfo.addValue == 2004008 then
        --怒气不会减少

        if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
            --概率不触发
            return
        end

        if not buffHero:isAlive() then
            --BUFF携带者非存活状态
            return
        end

        --限次检测
        if (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) and (locBuffInfoNodeBuffModelInfo.maxNum > 0) then
            --减少1次“限次”
            locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
            if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
                --达到"限次"
                battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
            end
        end

        --将BUFF携带者设置怒气不会减少标志
        buffHero:setSpecialBuffDontDecRP(true)
    elseif ((locBuffInfoNodeBuffModelInfo.addValue >= 90080000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90089999)) --已方
        or ((locBuffInfoNodeBuffModelInfo.addValue >= 90090000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90099999)) --对方
        then
        --已方/对方每减员N人都会增加相应的N倍提升值

        if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
            --概率不触发
            return
        end

        if not buffHero:isAlive() then
            --BUFF携带者非存活状态
            return
        end

        --获取已方死亡英雄数(注意：这里不是友方/敌方，而是已方/对方)
        local magic = buffHero:getIsFriendsHero() and 1 or -1 --指示Buff携带者为友方还是敌方
        if (locBuffInfoNodeBuffModelInfo.addValue >= 90090000) and (locBuffInfoNodeBuffModelInfo.addValue <= 90099999) then
            --对方
            magic = -1 * magic --取对方
        end
        local deadCount = battleCalc.mBattleMatrix:getDeadHeroCount(magic)

        local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
        for _, v in ipairs(buffInfoNode.buffTargets) do
            local buffTarget = v --BUFF目标信息
            local buffTargetHero = locBattleCalcBattleMatrixHeros[buffTarget.bitmapIndex] --目标英雄

            --计算BUFF受体提升属性值
            --将对每个英雄的影响值单独存放
            --这里计算需要使用到addValue值，但addValue值已作为区分哪种特殊BUFF的标志，真正需要使用的addValue值存放在refValue中
            --这里先将addValue值备份下来，然后根据refValue与数值类型时addValue的比值来缩放到正确值后，赋给addValue
            --计算结束后，再恢复addValue值
            local tmpAddValue = locBuffInfoNodeBuffModelInfo.addValue
            locBuffInfoNodeBuffModelInfo.addValue = locBuffInfoNodeBuffModelInfo.refValue / 10000 * 100 --因为refValue使用时需要除以10000，而addValue作为数值类型时，需要除以100(所以这儿要先乘100)
            buffTarget.changeValue = self:calcChangePropertyValues(battleCalc, buffInfoNode, buffHero, buffTargetHero)
            locBuffInfoNodeBuffModelInfo.addValue = tmpAddValue

            --改变值需要乘以提升属性次数
            buffTarget.changeValue = buffTarget.changeValue * deadCount

            --构造返回结构(上面修改了属性值，这里增加属性值修改的返回)
            local affectBuffInfo = fightRecord:newAffectBuffInfo()
            if locBuffInfoNodeBuffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
                --计算前
                fightRecord:insertData(affectBuffInfo, true)
            else
                --计算后
                fightRecord:insertData(affectBuffInfo)
            end
            affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
            affectBuffInfo.buffHeroPosID = buffHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
            affectBuffInfo.buffID = locBuffInfoNodeBuffModelInfo.ID
            affectBuffInfo.uniqueID = buffInfoNode.uniqueID
            affectBuffInfo.posID = buffTargetHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
            affectBuffInfo.changeCurrentValue = true
            affectBuffInfo.attrType = locBuffInfoNodeBuffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)
            affectBuffInfo.attrChangeValue = buffTarget.changeValue --属性改变值
        end
    else
        PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "特殊BUFF规则处理 *** 暂时未实现 *** " .. " BuffID: " .. tostring(locBuffInfoNodeBuffModelInfo.ID) .. " addValue: " .. tostring(locBuffInfoNodeBuffModelInfo.addValue))

        --这里故意制造一个造成lua crash的代码，以便找错
        --crashLua.crash = 0
    end
end

--- 附加BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄(当此值为nil时，表示不确定谁是攻击者;若在首次攻击之前指定nil，则会在适当时间自动填写BUFF结点中的whoAddBuff)
-- @param bDontCalcModifyAddValue 强制不修改modifyAddValue值
function FightBuffModel:buffRuleAdditional(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, bDontCalcModifyAddValue)
    --产生一个新的BUFF并附加到BUFF队列中

    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    local modifyAddValue
    if not bDontCalcModifyAddValue then
        local buffRefAttr = locBuffInfoNodeBuffModelInfo.refAttr
        local buffRefValue = locBuffInfoNodeBuffModelInfo.refValue
        if (buffRefAttr ~= 0) and (buffRefValue ~= 0) then
            --计算修改提升值
            --计算出绝对参照值
            modifyAddValue = self:calcRefValue(buffHero, buffInfoNode)
        end
    end
    local buffID = locBuffInfoNodeBuffModelInfo.addValue --新产生的BuffID
    local attackID = buffInfoNode.attackID --使用产生此BUFF的父BUFF相同的攻击ID

    if (locBuffInfoNodeBuffModelInfo.maxNum > 0) and (locBuffInfoNodeBuffModelInfo.addAttrEnum ~= FightEnum_FightAttr.spd) then
        --减少1次“限次”
        locBuffInfoNodeBuffModelInfo.maxNum = locBuffInfoNodeBuffModelInfo.maxNum - 1
        if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
            --达到"限次"
            battleCalc.mNeedRemoveBuffNodeHeros[#battleCalc.mNeedRemoveBuffNodeHeros + 1] = buffHero
        end
    end

    --遍历BUFF目标
    local locBattleCalcLastFriendsNonManSkillAttackHero = battleCalc.mLastFriendsNonManSkillAttackHero
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    for _, v in ipairs(buffInfoNode.buffTargets) do
        --这里应该设置增加BUFF者为攻击者槽位号(不能取buffHero，因为有些BUFF是被攻击时生效，这样取到的是被攻击者槽位号，导致回合数计算出问题)
        -- local whoAddBuff = buffHero:getSlotID() --设置BUFF施加者英雄槽位号(指示是这个BUFF是哪个英雄加上的)
        local whoAddBuff = attackHero and attackHero:getSlotID() --获取攻击者槽位号
        if (not attackHero) or attackHero:getIsManSkill() then
            --不存在攻击者(宠物BUFF) 或 攻击者手动释放技能
            if locBattleCalcLastFriendsNonManSkillAttackHero then
                --如果存在最近一个“我方”非手动技能攻击者
                --设置BUFF施加者英雄槽位号(指示是这个BUFF是哪个英雄加上的)为最近一个“我方”非手动技能攻击者
                whoAddBuff = locBattleCalcLastFriendsNonManSkillAttackHero
            end
        end

        local buffTargetHero = locBattleCalcBattleMatrixHeros[v.bitmapIndex] --目标英雄
        local buffTriggerOdds = locBuffInfoNodeBuffModelInfo.triggerOdds --buff触发概率

        --特殊处理降低受 眩晕、沉默 影响的指定概率
        local buffItem = locBuffModel.items[buffID] --新附加的buff
        if buffItem then
            if (buffItem.addAttrEnum == FightEnum_FightAttr.banact) or (buffItem.addAttrEnum == FightEnum_FightAttr.banra) or (buffItem.addAttrEnum == FightEnum_FightAttr.banna) then
                --新附加的buff为眩晕、沉默或麻痹

                --获取降低概率值
                local reduceProbability = buffTargetHero:getSpecialBuffReduceProbabilityOfBanactAndBanra()

                --降低新buff的附加概率
                buffTriggerOdds = locMathMax(buffTriggerOdds - reduceProbability * 10000, 0)
            end
        end

        if self:isTriggerBuff(buffTriggerOdds, battleCalc.mCreateRandom) then
            --概率触发

            self:addBuffToBuffList(battleCalc, buffTargetHero, buffID, modifyAddValue, nil, whoAddBuff, battleCalc.bBuffAddBeforeOrAfterCalc, attackID, fightRecord, buffInfoNode, buffHero, attackHero)
        end
    end
end

--- 转化BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
function FightBuffModel:buffRuleTransformation(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --计算出改变值(计算出的值存放在BUFF结点中，使用时自动从BUFF队列中查找累加)
    --计算出绝对参照值(这里属性提升值即为绝对参照值)
    local changeValue = self:calcRefValue(buffHero, buffInfoNode)

    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, changeValue) --BUFF目标生效效果处理
end

--- 偷取BUFF规则处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列
function FightBuffModel:buffRuleSteal(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, attackTargetBitmapIndex)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --所有被物理攻击的英雄都减去指定属性值
    local refAttr = locBuffInfoNodeBuffModelInfo.refAttr --参照属性
    --计算出绝对参照值
    local absoluteRefValue = self:calcRefValue(buffHero, buffInfoNode)
    for _, v in ipairs(attackTargetBitmapIndex) do
        local attackTargetHero = battleCalc.mBattleMatrix.mHeros[v] --物理攻击目标英雄
        local curValue = attackTargetHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr])
        curValue = locMathMax(curValue - absoluteRefValue, 0)
        attackTargetHero:setCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[refAttr], curValue)

        --构造返回结构
        local affectBuffInfo = fightRecord:newAffectBuffInfo()
        if locBuffInfoNodeBuffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
            --计算前
            fightRecord:insertData(affectBuffInfo, true)
        else
            --计算后
            fightRecord:insertData(affectBuffInfo)
        end
        affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
        affectBuffInfo.buffHeroPosID = buffHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
        affectBuffInfo.buffID = locBuffInfoNodeBuffModelInfo.ID
        affectBuffInfo.uniqueID = buffInfoNode.uniqueID
        affectBuffInfo.posID = attackTargetHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
        affectBuffInfo.changeCurrentValue = true
        affectBuffInfo.attrType = locBuffInfoNodeBuffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)

        --检查提升属性是否为速度(特殊处理)
        if locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.spd then
            --速度处理
            absoluteRefValue = -1 * absoluteRefValue --速度值越大，速度越慢
            affectBuffInfo.changeCurrentValue = false --修改原始值
        end

        affectBuffInfo.attrChangeValue = absoluteRefValue --属性改变值
    end

    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理
end

--- 自身状态触发BUFF规则处理(参照条件为参照自身的)
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackHero 攻击者英雄
function FightBuffModel:buffRuleSelfStateTrigger(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    --检测“限次”
    local locBuffInfoNodeBuffModelInfo = buffInfoNode.buffModelInfo
    if locBuffInfoNodeBuffModelInfo.maxNum == 0 then
        --“限次”已到，BUFF不能生效
        return
    end

    if not self:isTriggerBuff(locBuffInfoNodeBuffModelInfo.triggerOdds, battleCalc.mCreateRandom) then
        --概率不触发
        return
    end

    --检查是否满足条件
    local heroAttrValue = buffHero:getCurrentFightAttributesByKeyNameString(FightEnum_reverseFightAttr[locBuffInfoNodeBuffModelInfo.refAttr])
    local refCondition = locBuffInfoNodeBuffModelInfo.refCondition
    --计算出绝对参照值
    local absoluteRefValue = self:calcRefValue(buffHero, buffInfoNode)

    if self:checkRefCondition(heroAttrValue, refCondition, absoluteRefValue) then
        --满足参照条件

        --特殊返回值：重生(受致命伤不死)
        if (locBuffInfoNodeBuffModelInfo.typeEnum == FightEnum_BuffType.eSelfStateTrigger) --自身状态触发
            and (locBuffInfoNodeBuffModelInfo.refAttr == FightEnum_FightAttr.hp) --参照属性：生命
            and ((locBuffInfoNodeBuffModelInfo.refCondition == FightEnum_RefCondition.eEqual) or (locBuffInfoNodeBuffModelInfo.refCondition == FightEnum_RefCondition.eLessEqual)) --参照条件：等于或小于等于
            and (locBuffInfoNodeBuffModelInfo.refValue == 0) --参照值：0
        then
            --自身死亡

            if (locBuffInfoNodeBuffModelInfo.targetCampEnum == FightEnum_TargetCamp.eSelf) --目标阵营枚举：自身
                and (locBuffInfoNodeBuffModelInfo.addAttrEnum == FightEnum_FightAttr.hp) --提升属性：生命
            then
                --英雄自身死亡回血
                buffInfoNode.buffFlag = FightRetData_BuffFlag.eBuffFlagReborn --重生(受致命伤不死)
            elseif (locBuffInfoNodeBuffModelInfo.targetCampEnum == FightEnum_TargetCamp.eSelfCamp) then --目标阵营枚举：我方
                --不管给“我方”英雄加什么属性，都标记为给我方加血
                buffInfoNode.buffFlag = FightRetData_BuffFlag.eBuffFlagSelfCampAddBlood --给我方队员加血
            elseif (locBuffInfoNodeBuffModelInfo.targetCampEnum == FightEnum_TargetCamp.eOtherCamp) then --目标阵营枚举：敌方
                --不管给“敌方”英雄减什么属性，都标记为给敌方伤害
                buffInfoNode.buffFlag = FightRetData_BuffFlag.eBuffFlagOtherCampAddHurt --给敌方队员增加伤害
            end
        end

        self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero) --BUFF目标生效效果处理

        buffInfoNode.buffFlag = nil --清空BUFF标志
    end
end

--- 按BUFF规则中的不同类型来进行分类处理
-- @param buffInfoNode BUFF信息结点
-- @param battleCalc 战役计算模块
-- @param fightRecord 新攻击步骤的数据结构
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param attackHero 攻击者英雄
-- @param attackTargetHero (物理)被攻击英雄[本轮：一次被攻击者英雄遍历循环中]
--
function FightBuffModel:buffRule(buffInfoNode, battleCalc, fightRecord, buffHero, attackTargetBitmapIndex, bAttack, attackHero, attackTargetHero)
    --按各种BUFF类型进行分别处理
    local locBuffInfoNodeBuffModelInfoTypeEnum = buffInfoNode.buffModelInfo.typeEnum

    if locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eInstantaneousChange then
        --瞬时改变
        self:buffRuleInstantaneousChange(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eAdditional then
        --附加
        self:buffRuleAdditional(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, nil)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eStateTrigger then
        --状态触发
        self:buffRuleStateTrigger(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eComparisonAttribute then
        --属性比较
        self:buffRuleComparisonAttribute(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eSelfStateTrigger then
        --自身状态触发
        self:buffRuleSelfStateTrigger(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eLossAddition then
        --损失加成
        self:buffRuleLossAddition(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eSacrificeAddition then
        --牺牲加成
        self:buffRuleSacrificeAddition(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eTransformation then
        --转化
        self:buffRuleTransformation(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eSteal then
        --偷取
        self:buffRuleSteal(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, attackTargetBitmapIndex)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eSpecial then
        --特殊
        self:buffRuleSpecial(buffInfoNode, battleCalc, fightRecord, buffHero, attackHero, attackTargetBitmapIndex)
    elseif locBuffInfoNodeBuffModelInfoTypeEnum == FightEnum_BuffType.eComparisonAliveHeroCount then
        --双方存活人数比较触发
        self:buffRuleComparisonAliveHeroCount(buffInfoNode, battleCalc, fightRecord, buffHero, bAttack, attackHero, attackTargetHero)
    end
end

--- BUFF计算逻辑[各个地方处理BUFF队列的入口函数]
-- @param battleCalc 战役计算模块
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param buffUseConditions BUFF使用条件
-- @param fightRecord 新攻击步骤的数据结构
-- @param bAttack 攻击还是被攻击(true攻击;false被攻击)[攻击与被攻击，在选择目标时，若”目标阵营“为”目标“，则选择对象不同]
-- @param attackHero 攻击者英雄
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列
-- @param attackTargetHero (物理)被攻击英雄[本轮：一次被攻击者英雄遍历循环中]
-- @param bCleanBuffWhenFinished 指示是否在调用完成时，清除BUFF结果
-- @param useThisTargetBitmapIndex 若存在此BUFF目标，则强制使用，不再进行目标选择
--
--[[
buffUseConditions = {
    attackID = nil, --攻击类型ID
    triggerCondition1Table = {}, --触发条件1[1个或多个FightEnum_TriggerCondition1枚举类型]
    triggerCondition2Table = {}, --触发条件2[1个或多个FightEnum_TriggerCondition2枚举类型]
    addAttrEnumIncludeTable = {}, --提升属性允许表(可能为多个条件;只要满足其中一个即可)
    addAttrEnumExcludeTable = {}, --提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
    buffTypeIncludeTable = {}, --BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
    buffTypeExcludeTable = {}, --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
    targetCampEnumIncludeTable = {}, --目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
    targetCampEnumExcludeTable = {}, --目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
}
--]]
function FightBuffModel:buffCalc(battleCalc, buffHero, buffUseConditions, fightRecord, bAttack, attackHero, attackTargetBitmapIndex, attackTargetHero, bCleanBuffWhenFinished, useThisTargetBitmapIndex)
    if not buffUseConditions then
        --BUFF使用条件为nil
        return
    end

    if battleCalc and battleCalc.mCreateRandom then
        local effPct = 0
        if battleCalc.mMaxRoundCount == -1 then
            local curRound = battleCalc.mCurRoundCount or 1
            if curRound >= 16 then
                effPct = 10 + 2 * (curRound - 15)
            elseif curRound >= 11 then
                effPct = 2 * (curRound - 10)
            end
        end
        battleCalc.mCreateRandom._pvpFatigueEffPct = effPct
    end

    --做一个触发条件1的拷贝(使这里的操作不影响到buffUseConditions.triggerCondition1Table)
    local triggerCondition1Table = newObject(buffUseConditions.triggerCondition1Table)
    local triggerCondition2Table = newObject(buffUseConditions.triggerCondition2Table)
    local buffTypeExcludeTable = newObject(buffUseConditions.buffTypeExcludeTable)

    ------------------------------------------------
    -- BUFF排除
    -- 现在需要的逻辑：凡是治疗的情况，被攻击类BUFF都不执行;
    --               凡是闪避的情况，被攻击类和攻击类BUFF都不执行;

    --是否存在闪避
    local haveDodge = false

    if triggerCondition2Table then

        --标志是否存在”闪避后“的条件
        local haveAfterDodge = triggerCondition2Table[FightEnum_TriggerCondition2.eAfterDodge]

        if haveAfterDodge and battleCalc.mCalcEffectDodge then
            --存在”闪避后“的条件，并且此次结果结果为”闪避“

            --使”触发条件2“只存在”闪避后“的唯一条件(此时只执行”闪避后“的触发条件)
            triggerCondition2Table = {[FightEnum_TriggerCondition2.eAfterDodge] = true}

            --设置此标志，使下面不再检测”触发条件1“
            haveDodge = true
        end
    end

    if triggerCondition1Table then
        if not haveDodge then
            --执行非闪避条件

            --被攻击类(被攻击、被普攻、被技攻)BUFF不可以被执行
            if not battleCalc.mBuffAttackValid then
                --不能执行攻击类BUFF(攻击、普攻、技攻)
                triggerCondition1Table[FightEnum_TriggerCondition1.eAttack] = nil
                triggerCondition1Table[FightEnum_TriggerCondition1.eNormalAttack] = nil
                triggerCondition1Table[FightEnum_TriggerCondition1.eSkillAttack] = nil
            end

            if not battleCalc.mBuffBeAttackedValid then
                --不能执行被攻击类BUFF(被攻击、被普攻、被技攻)
                triggerCondition1Table[FightEnum_TriggerCondition1.eAttacked] = nil
                triggerCondition1Table[FightEnum_TriggerCondition1.eNormalAttacked] = nil
                triggerCondition1Table[FightEnum_TriggerCondition1.eSkillAttacked] = nil
            end

            if mTable:isEmptyTable(triggerCondition1Table) then
                --触发条件1中的条件已清空，不会有符合条件的BUFF
                --直接返回
                return
            end
        end
    end

    if battleCalc.mContinuousAttackBuffTypeExcludeTable then
        --增加BUFF类型排除表
        if buffTypeExcludeTable == nil then
            buffTypeExcludeTable = {}
        end

        for k, _ in pairs(battleCalc.mContinuousAttackBuffTypeExcludeTable) do
            buffTypeExcludeTable[k] = true
        end
    end

    --选出符合条件的BUFF
    local appropriateConditionsBuffInfoTable = self:getBuffTableByAppropriateConditions(battleCalc, buffHero, buffUseConditions.attackID, triggerCondition1Table, triggerCondition2Table, buffUseConditions.addAttrEnumIncludeTable, buffUseConditions.addAttrEnumExcludeTable, buffUseConditions.buffTypeIncludeTable, buffTypeExcludeTable, buffUseConditions.targetCampEnumIncludeTable, buffUseConditions.targetCampEnumExcludeTable)

    for _, v in ipairs(appropriateConditionsBuffInfoTable) do
        --选择BUFF目标(并将此目标附加到BUFF中的buffTargets)
        local targetBitmapIndex
        if useThisTargetBitmapIndex then
            --强制使用传入的BUFF目标
            targetBitmapIndex = useThisTargetBitmapIndex
        else
            --根据BUFF信息进行目标选择
            targetBitmapIndex = self:getBuffTargetBitmapIndex(v.buffModelInfo, battleCalc, bAttack, buffHero, attackHero, attackTargetBitmapIndex)
        end

        --如果是buffTypeSpecialHandleEnum中所包含的BUFF类型，并且BUFF目标为“目标”时，将目标替换为被攻击者(单个)
        if buffTypeSpecialHandleEnum[v.buffModelInfo.typeEnum] then
            --buffTypeSpecialHandleEnum中指定的BUFF类型
            if v.buffModelInfo.targetCampEnum == FightEnum_TargetCamp.eTarget then
                --目标阵营为："目标"

                if attackTargetHero then
                    --当前正在被攻击的英雄存在

                    --BUFF目标替换为当前正在被攻击的英雄
                    targetBitmapIndex = {attackTargetHero:getHeroBitmapIndex()}
                end
            end
        end

        --将目标位图索引构造为 FightBuffModel_BuffInfo.buffTargets 结构
        for _, vv in ipairs(targetBitmapIndex) do
            v.buffTargets[#v.buffTargets + 1] = {bitmapIndex = vv,}
        end

        --类各种BUFF类型进行分别处理;处理过程中：计算BUFF中所后续需要用到的临时值-changeValue
        self:buffRule(v, battleCalc, fightRecord, buffHero, attackTargetBitmapIndex, bAttack, attackHero, attackTargetHero)

        if bCleanBuffWhenFinished then
            --调用完成时，清除BUFF结果
            if v.buffModelInfo.addAttrEnum < 500 then
                --持续型BUFF的结果不清除
                v.buffTargets = {}
            end
        end
    end
end

--- 获取英雄中指定BUFF的个数
-- @param hero 英雄
-- @param buffID BuffID
-- 返回英雄中指定BUFF的个数
function FightBuffModel:getBuffIDCount(hero, buffID)
    local buffInfoTable = hero:getBuffInfo()
    local buffIDCount = 0

    for _, v in ipairs(buffInfoTable) do
        if v.buffModelInfo.ID == buffID then
            buffIDCount = buffIDCount + 1
        end
    end

    return buffIDCount
end

--- 清空指定英雄BUFF中的buffTargets
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param buffTypeIncludeTable BUFF类型包含表(只清除包含有此类型的BUFF)
-- @param resetAll 是否重置所有(若此值不为true，则不会清除提升属性大于500的部分)
--
function FightBuffModel:resetAHeroChangeValueAndBuffTargetInBuff(battleCalc, hero, buffTypeIncludeTable, resetAll)
    local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
    for _, v in ipairs(buffInfoTable) do
        if buffTypeIncludeTable then
            --包含BUFF类型包含表，只清除包含有此类型的BUFF
            local locBuffModelInfoTypeEnum = v.buffModelInfo.typeEnum
            if buffTypeIncludeTable[locBuffModelInfoTypeEnum] then
                --需要清除此BUFF
                v.buffTargets = {} --清空BUFF受体图索引表
            end
        else
            if resetAll then
                --清除所有
                v.buffTargets = {} --清空BUFF受体图索引表
            else
                --没有BUFF类型包含表，所有都要清空
                if v.buffModelInfo.addAttrEnum < 500 then
                    --持续型BUFF的结果不清除
                    v.buffTargets = {} --清空BUFF受体图索引表
                end
            end
        end
    end
end

--- 清空所有存活英雄BUFF中的buffTargets
-- @param battleCalc 战役计算模块
--
function FightBuffModel:resetAllHerosChangeValueAndBuffTargetInBuff(battleCalc)
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            self:resetAHeroChangeValueAndBuffTargetInBuff(battleCalc, existHero, nil, true)
        end
    end
end

--- 移除本轮阵亡的英雄的所有BUFF
-- @param battleCalc 战役计算模块
-- @param deadHeroBitmapIndex 阵亡
--
function FightBuffModel:removeDeadHerosAllBuff(battleCalc, deadHeroBitmapIndex)
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    for _, v in ipairs(deadHeroBitmapIndex) do
        local hero = locBattleCalcBattleMatrixHeros[v]
        local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
        local tableRemoveIndex = {}
        for i, _ in ipairs(buffInfoTable) do
            tableRemoveIndex[#tableRemoveIndex + 1] = i
        end

        --移除英雄中的所有BUFF
        self:removeAHeroInvalidBuff(battleCalc, hero, tableRemoveIndex)
    end
end

--- 护盾自爆
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param buffInfoTable BUFF队列表
-- @param removeIndex 等移除的BUFF队列索引
-- @param affectBuffInfo Buff信息返回结构
--
function FightBuffModel:shieldExplode(battleCalc, hero, buffInfoTable, removeIndex, affectBuffInfo)
    --完成”自爆“效果
    --找到目标：对方所有英雄
    local targetBitmapIndex = {}

    if affectBuffInfo == nil then
        --新创建一个BUFF信息数据结构
        affectBuffInfo = battleCalc.mFightRetData:newAffectBuffInfo()
        --新创建一个BUFF信息数据结构加入FightRetData.FightRecords
        --所有BUFF结束都放在计算后，以免引起显示混乱
        -- if buffInfoTable[removeIndex].buffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
        --     --计算前
        --     battleCalc.mFightRetData:insertData(affectBuffInfo, true)
        -- else
            --计算后
            battleCalc.mFightRetData:insertData(affectBuffInfo)
        -- end
        affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateEnd --BUFF结束
        affectBuffInfo.buffID = buffInfoTable[removeIndex].buffModelInfo.ID --BUFF技能ID
        affectBuffInfo.uniqueID = buffInfoTable[removeIndex].uniqueID --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
        affectBuffInfo.posID = hero:getSlotID() --BUFF受体位置
        affectBuffInfo.attrType = buffInfoTable[removeIndex].buffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)
    end

    --攻击者信息
    local fightRecord = affectBuffInfo:newFightRecord() --新建个FightRecord记录
    affectBuffInfo:insertData(fightRecord)
    fightRecord.stepID = 1 --步骤ID
    fightRecord.posID = hero:getSlotID() --攻击者位置ID
    fightRecord.isSecondFight = hero:getIsSecondFight() --攻击者是否为第二批上场英雄

    --对方全体
    targetBitmapIndex = mTarget:targetSelect(hero, battleCalc, mTargetModeType.eAll, false)
    --给对方所有英雄造成的伤害值：buffInfoTable[removeIndex].changeValue
    local affectHP = (-1 * buffInfoTable[removeIndex].changeValue) or 0
    if affectHP ~= 0 then
        local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
        for _, v in ipairs(targetBitmapIndex) do
            --被攻击者信息
            local hero = locBattleCalcBattleMatrixHeros[v]
            if hero and hero:isAlive() then
                local affectList = fightRecord:newAffectList()
                fightRecord:insertData(affectList)

                local hpChanged = hero:incHP(affectHP) --减血

                affectList.posID = hero:getSlotID() --被攻击者位置ID
                affectList.isSecondFight = hero:getIsSecondFight() --被攻击者是否为第二批上场英雄
                if hpChanged == 0 then
                    hpChanged = nil
                end
                affectList.hp = hpChanged --生命变化值
                affectList.effect = FightRetData_EffectType.eEffectNormalAttack --正常伤害(普通攻击)
            end
        end
    end
end

--- 带特殊处理的BUFF移除(处理护盾自爆等)[BUFF结点统一移除接口;当移除一个BUFF时，都调用此接口来实现]
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param buffInfoTable BUFF队列表
-- @param removeIndex 等移除的BUFF队列索引
--
function FightBuffModel:removeABuffIDAndSpecialHandling(battleCalc, hero, buffInfoTable, removeIndex)
    --增加返回结构，提示已清除了此BUFF

    --新创建一个BUFF信息数据结构
    local affectBuffInfo = battleCalc.mFightRetData:newAffectBuffInfo()
    --新创建一个BUFF信息数据结构加入FightRetData.FightRecords
    --所有BUFF结束都放在计算后，以免引起显示混乱
    -- if buffInfoTable[removeIndex].buffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
    --     --计算前
    --     battleCalc.mFightRetData:insertData(affectBuffInfo, true)
    -- else
        --计算后
        battleCalc.mFightRetData:insertData(affectBuffInfo)
    -- end
    affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateEnd --BUFF结束
    affectBuffInfo.buffID = buffInfoTable[removeIndex].buffModelInfo.ID --BUFF技能ID
    affectBuffInfo.uniqueID = buffInfoTable[removeIndex].uniqueID --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
    affectBuffInfo.posID = hero:getSlotID() --BUFF受体位置
    affectBuffInfo.attrType = buffInfoTable[removeIndex].buffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)
    affectBuffInfo.buffFlag = buffInfoTable[removeIndex].buffFlag --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
    buffInfoTable[removeIndex].buffFlag = nil --清空BUFF标志

    --解除记录此英雄BUFF中含有回合数限制的BUFF快速检测信息
    if buffInfoTable[removeIndex].whoAddBuff and (buffInfoTable[removeIndex].buffModelInfo.maxTime >= 0) then
        --添加BUFF者明确，并且存在最大回合数限制
        --记录此英雄BUFF中含有回合数限制的BUFF快速检测信息减1
        hero:decBuffRoundFastDetectInfo(buffInfoTable[removeIndex].bBuffAddBeforeOrAfterCalc, buffInfoTable[removeIndex].whoAddBuff)
    end

    if buffInfoTable[removeIndex].buffModelInfo.addAttrEnum == FightEnum_FightAttr.shield then
        --护盾;开始自爆程序(其中已返回了BUFF结束消息)
        -- *** 暂时不需要使用护盾自爆功能;若以后需要，再启用下面代码 ***
        --self:shieldExplode(battleCalc, hero, buffInfoTable, removeIndex, affectBuffInfo)
        --"护盾"数减1
        hero:decShieldCount()
    end

    locTableRemove(buffInfoTable, removeIndex) --从列队中移除
end

--- 移除指定英雄BUFF表中指定无效了的BUFF(可以为多个)(限次或持续时间到达时，会统一调用此函数来移除该BUFF)
-- @param battleCalc 战役计算模块
-- @param hero BUFF受体
-- @param tableRemoveIndex BUFF移除列表
--
function FightBuffModel:removeAHeroInvalidBuff(battleCalc, hero, tableRemoveIndex)
    --移除无效的BUFF(tableRemoveIndex指定了无效的BUFF)
    local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
    mTable:sortNumberTableDesc(tableRemoveIndex) --全数字型表中元素降序排序(按从大到小进行排序)
    for _, v in ipairs(tableRemoveIndex) do
        --buffInfoTable[v]
        self:removeABuffIDAndSpecialHandling(battleCalc, hero, buffInfoTable, v)
    end
end

--- 移除一个英雄指定提升属性的所有BUFF
-- @param battleCalc 战役计算模块
-- @param hero BUFF受体
-- @param addAttrEnum 提升属性
--
function FightBuffModel:removeAHeroBuffByAddAttrEnum(battleCalc, hero, addAttrEnum)
    local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
    local tableRemoveIndex = {}
    for i, v in ipairs(buffInfoTable) do
        if v.buffModelInfo.addAttrEnum == addAttrEnum then
            tableRemoveIndex[#tableRemoveIndex + 1] = i
        end
    end

    --移除英雄中的所有指定BUFF
    self:removeAHeroInvalidBuff(battleCalc, hero, tableRemoveIndex)
end

--- 移除一个英雄指定提升属性并且提升值为负数的所有BUFF
-- @param battleCalc 战役计算模块
-- @param hero BUFF受体
-- @param addAttrEnum 提升属性
--
function FightBuffModel:removeAHeroBuffByAddAttrEnumAndAddValueIsNegative(battleCalc, hero, addAttrEnum)
    local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
    local tableRemoveIndex = {}
    for i, v in ipairs(buffInfoTable) do
        if (v.buffModelInfo.addAttrEnum == addAttrEnum) and (v.buffModelInfo.addValue < 0) then
            tableRemoveIndex[#tableRemoveIndex + 1] = i
        end
    end

    --移除英雄中的所有指定BUFF
    self:removeAHeroInvalidBuff(battleCalc, hero, tableRemoveIndex)
end

--- 移除一个指定ID的BUFF(BUFF队列最靠前端的)
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param buffID BuffID
--
function FightBuffModel:removeABuffID(battleCalc, hero, buffID)
    local buffInfoTable = hero:getBuffInfo()

    for i, v in ipairs(buffInfoTable) do
        if v.buffModelInfo.ID == buffID then
            --移除该Buff信息结点
            self:removeABuffIDAndSpecialHandling(battleCalc, hero, buffInfoTable, i)
            break
        end
    end
end

--- 根据可叠加次数限制来移除多余的BUFF
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param buffModelInfo Buff信息
--
function FightBuffModel:checkBuffOverlayNumber(battleCalc, hero, buffModelInfo)
    if buffModelInfo.overlayNum ~= -1 then
        local buffIDCount = self:getBuffIDCount(hero, buffModelInfo.ID)
        if buffIDCount >= buffModelInfo.overlayNum then
            --移除多余的BUFF(从队列最前面开始移除)
            local removeCount = buffIDCount - buffModelInfo.overlayNum + 1
            while removeCount > 0 do
                --移除一个BUFF
                self:removeABuffID(battleCalc, hero, buffModelInfo.ID)

                removeCount = removeCount - 1
            end
        end
    end
end

--- 移除一个英雄中”限次“或“限回合”已达到的BUFF结点
-- @param battleCalc 战役计算模块
-- @param hero 英雄
--
function FightBuffModel:removeAHeroMaxNumOrMaxTimeArrivedFromBuffInfo(battleCalc, hero)
    local tableRemoveIndex = {}
    local buffInfoTable = hero:getBuffInfo() --获取英雄BUFF队列
    for i, v in ipairs(buffInfoTable) do
        if v.buffModelInfo.maxNum == 0 then
            --“限次”已到
            --加入移除列表
            tableRemoveIndex[#tableRemoveIndex + 1] = i
        elseif v.buffModelInfo.maxTime == 0 then
            --“限回合”已到
            --加入移除列表
            tableRemoveIndex[#tableRemoveIndex + 1] = i
        end
    end

    --移除”限次“已达到的BUFF结点
    self:removeAHeroInvalidBuff(battleCalc, hero, tableRemoveIndex)
end

--[[
--- 检测所有英雄的BUFF队列，移除”限次“或“限回合”已达到的BUFF结点
-- @param battleCalc 战役计算模块
--
function FightBuffModel:removeMaxNumOrMaxTimeArrivedFromBuffInfo(battleCalc)
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            --存活英雄
            --移除一个英雄中”限次“或“限回合”已达到的BUFF结点
            self:removeAHeroMaxNumOrMaxTimeArrivedFromBuffInfo(battleCalc, existHero)
        end
    end
end
--]]

--- 计算改变属性值
-- @param battleCalc 战役计算模块
-- @param buffInfoNode Buff信息结点(BUFF队列中的结点)
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param buffTargetHero BUFF目标(受BUFF影响到的英雄)
-- 返回提升属性值计算结果
function FightBuffModel:calcChangePropertyValues(battleCalc, buffInfoNode, buffHero, buffTargetHero)
    local buffModelInfo = buffInfoNode.buffModelInfo
    local addAttrEnum = buffModelInfo.addAttrEnum
    local heroAttrString = FightEnum_reverseFightAttr[addAttrEnum] --英雄属性字符串
    local changeValue = 0
    if buffModelInfo.addType == FightEnum_AddType.eNone then
        --无(此值未使用;如：附加类等)
        changeValue = 0
    elseif buffModelInfo.addType == FightEnum_AddType.eNumerical then
        --数值(addValue除以buffAddTypeNumericalScale)
        changeValue = buffModelInfo.addValue / buffAddTypeNumericalScale
    elseif buffModelInfo.addType == FightEnum_AddType.eTotalRatio then
        --hero应该为受BUFF影响的目标
        --总值比率%(addValue除以buffAddTypeTotalRatioScale)
        --buffTargetHero:getOriginalFightAttributesByKeyNameString(heroAttrString) --获取原始战斗属性值
        changeValue = buffTargetHero:getOriginalFightAttributesByKeyNameString(heroAttrString) * buffModelInfo.addValue / buffAddTypeTotalRatioScale
    elseif buffModelInfo.addType == FightEnum_AddType.eCurrentRatio then
        --hero应该为受BUFF影响的目标
        --当前值比率%(addValue除以buffAddTypeCurrentRatioScale)
        --buffTargetHero:getCurrentFightAttributesByKeyNameString(heroAttrString) --获取当前战斗属性值
        changeValue = buffTargetHero:getCurrentFightAttributesByKeyNameString(heroAttrString) * buffModelInfo.addValue / buffAddTypeCurrentRatioScale
    elseif buffModelInfo.addType == FightEnum_AddType.eFightHeroAttackRatio then
        --hero应该为BUFF携带者
        --施放者攻击比%(addValue除以buffAddTypeFightHeroAttackRatioScale)
        --(攻击者ap * buffModelInfo.addValue / buffAddTypeFightHeroAttackRatioScale)
        changeValue = buffHero:getAP() * buffModelInfo.addValue / buffAddTypeFightHeroAttackRatioScale
    elseif buffModelInfo.addType == FightEnum_AddType.eDesignatedHeroAttackRatio then
        --hero应该为我方指定模型ID的存活英雄(buffModelInfo.refValue 字段指定英雄模型ID;这里使用refValue时，不需要再除以10000[策划生成配置时已处理过])
        --指定者攻击比%(addValue除以buffAddTypeDesignatedHeroAttackRatioScale)
        --(我方指定模型ID的存活英雄ap * buffModelInfo.addValue / buffAddTypeDesignatedHeroAttackRatioScale)
        local hero = battleCalc.mBattleMatrix:getHeroByHeroModelID(1, buffModelInfo.refValue)
        if hero then
            changeValue = hero:getAP() * buffModelInfo.addValue / buffAddTypeDesignatedHeroAttackRatioScale
        end
    elseif buffModelInfo.addType == FightEnum_AddType.eFightHeroDefenseRatio then
        --hero应该为BUFF携带者
        --施放者防御比%(addValue除以buffAddTypeFightHeroDefenseRatioScale)
        --(攻击者def * buffModelInfo.addValue / buffAddTypeFightHeroDefenseRatioScale)
        changeValue = buffHero:getDEF() * buffModelInfo.addValue / buffAddTypeFightHeroDefenseRatioScale
    elseif buffModelInfo.addType == FightEnum_AddType.eFightHeroHpRatio then
        --hero应该为BUFF携带者
        --施放者总血量比%(addValue除以buffAddTypeFightHeroHPRatioScale)
        --(攻击者总hp * buffModelInfo.addValue / buffAddTypeFightHeroHPRatioScale)
        changeValue = buffHero:getHPTotal() * buffModelInfo.addValue / buffAddTypeFightHeroHPRatioScale
    end

    --某些属性如果是小数，不能转化为整型
    local needFloatAttribute = { --不能转换为整型的属性
        [FightEnum_FightAttr.apr] = true, --攻击加成%
        [FightEnum_FightAttr.hpr] = true, --生命加成%
        [FightEnum_FightAttr.defr] = true, --防御加成%
        [FightEnum_FightAttr.cpr] = true, --治疗率%
        [FightEnum_FightAttr.bcpr] = true, --被治疗率%
        [FightEnum_FightAttr.damaddr] = true, --伤害加成%
        [FightEnum_FightAttr.damcutr] = true, --伤害减免%
    }

    local bNeedFloat = false --指示是否需要的结果为浮点
    if needFloatAttribute[addAttrEnum] then
        --需要结果为浮点
        bNeedFloat = true
    end

    if not bNeedFloat then
        --需要结果为整形
        changeValue = locMathFloor(changeValue + 0.5) --使用四舍五入法取整
    end

    return changeValue
end

--- 检测BUFF结点中的各种条件是否满足条件(参数为各种条件，关系and式;即，需要满足指定的所有条件的BUFF才返回;忽略的条件参数传nil)
-- @param buffNode BUFF结点
-- @param attackID 攻击ID(条件)
-- @param triggerCondition1Table 触发条件1允许表(可能为多个条件;只要满足其中一个即可)
-- @param triggerCondition2Table 触发条件2允许表(可能为多个条件;只要满足其中一个即可)
-- @param addAttrEnumIncludeTable 提升属性允许表(可能为多个条件;只要满足其中一个即可)
-- @param addAttrEnumExcludeTable 提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- @param buffTypeIncludeTable BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
-- @param buffTypeExcludeTable BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- @param targetCampEnumIncludeTable 目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
-- @param targetCampEnumExcludeTable 目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- 若满足所有条件则返回true;否则返回false
function FightBuffModel:detectAppropriateConditions(buffNode, attackID, triggerCondition1Table, triggerCondition2Table, addAttrEnumIncludeTable, addAttrEnumExcludeTable, buffTypeIncludeTable, buffTypeExcludeTable, targetCampEnumIncludeTable, targetCampEnumExcludeTable)
    --暂时禁用此条件检测
    --检测是否满足条件;满足返回true;否则返回false
    -- if attackID then
    --     --攻击ID(条件)
    --     if buffNode.attackID ~= 0 then
    --         --比较attackID
    --         if buffNode.attackID ~= attackID then
    --             --不满足条件
    --             return false
    --         end
    --     end
    -- end

    if triggerCondition1Table then
        --触发条件1允许表(可能为多个条件;只要满足其中一个即可)
        if not triggerCondition1Table[buffNode.buffModelInfo.triggerCondition1] then
            return false
        end
    end

    if triggerCondition2Table then
        --触发条件2允许表(可能为多个条件;只要满足其中一个即可)
        if not triggerCondition2Table[buffNode.buffModelInfo.triggerCondition2] then
            return false
        end
    end

    if addAttrEnumIncludeTable then
        --提升属性允许表(可能为多个条件;只要满足其中一个即可)
        if not addAttrEnumIncludeTable[buffNode.buffModelInfo.addAttrEnum] then
            return false
        end
    end

    if addAttrEnumExcludeTable then
        --提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
        if addAttrEnumExcludeTable[buffNode.buffModelInfo.addAttrEnum] then
            return false
        end
    end

    if buffTypeIncludeTable then
        --BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
        if not buffTypeIncludeTable[buffNode.buffModelInfo.typeEnum] then
            return false
        end
    end

    if buffTypeExcludeTable then
        --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
        if buffTypeExcludeTable[buffNode.buffModelInfo.typeEnum] then
            return false
        end
    end

    if targetCampEnumIncludeTable then
        --目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
        if not targetCampEnumIncludeTable[buffNode.buffModelInfo.targetCampEnum] then
            return false
        end
    end

    if targetCampEnumExcludeTable then
        --目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
        if targetCampEnumExcludeTable[buffNode.buffModelInfo.targetCampEnum] then
            return false
        end
    end

    --满足所有条件
    return true
end

--- 根据BUFF触发概率来计算是否触发
-- @param triggerOdds BUFF触发概率
-- @param createRandom 产生伪随机数的对象
-- 触发返回true;否则返回false
function FightBuffModel:isTriggerBuff(triggerOdds, createRandom)
    if createRandom and triggerOdds then
        local rand = createRandom:getRandom(0, 9999) --产生0~9999之间的随机值
        local extra = (createRandom._pvpFatigueEffPct and createRandom._pvpFatigueEffPct > 0) and (createRandom._pvpFatigueEffPct * 100) or 0
        return (rand < (triggerOdds + extra))
    else
        return false
    end
end

--- 从英雄BUFF队列中选出符合各种条件的BUFF(参数为各种条件，关系and式;即，需要满足指定的所有条件的BUFF才返回;忽略的条件参数传nil)
-- @param battleCalc 战役计算模块
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param attackID 攻击ID(条件)
-- @param triggerCondition1Table 触发条件1允许表(可能为多个条件;只要满足其中一个即可)
-- @param triggerCondition2Table 触发条件2允许表(可能为多个条件;只要满足其中一个即可)
-- @param addAttrEnumIncludeTable 提升属性允许表(可能为多个条件;只要满足其中一个即可)
-- @param addAttrEnumExcludeTable 提升属性排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- @param buffTypeIncludeTable BUFF类型允许表(可能为多个条件;只要满足其中一个即可)
-- @param buffTypeExcludeTable BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- @param targetCampEnumIncludeTable 目标阵营枚举允许表(可能为多个条件;只要满足其中一个即可)
-- @param targetCampEnumExcludeTable 目标阵营枚举排除表(可能为多个条件;只要其中一个不满足，则返回false)
-- 返回符合各种条件的BUFF新队列
function FightBuffModel:getBuffTableByAppropriateConditions(battleCalc, buffHero, attackID, triggerCondition1Table, triggerCondition2Table, addAttrEnumIncludeTable, addAttrEnumExcludeTable, buffTypeIncludeTable, buffTypeExcludeTable, targetCampEnumIncludeTable, targetCampEnumExcludeTable)
    local appropriateConditionsBuffInfoTable = {} --待返回的符合各种条件的BUFF新队列
    --提取出BUFF队列中满足各种条件的BUFF，返回新的BUFF队列
    local buffInfoTable = buffHero:getBuffInfo()
    for _, v in ipairs(buffInfoTable) do
        if self:detectAppropriateConditions(v, attackID, triggerCondition1Table, triggerCondition2Table, addAttrEnumIncludeTable, addAttrEnumExcludeTable, buffTypeIncludeTable, buffTypeExcludeTable, targetCampEnumIncludeTable, targetCampEnumExcludeTable) then
            --加入符合各种条件的BUFF新队列
            appropriateConditionsBuffInfoTable[#appropriateConditionsBuffInfoTable + 1] = v
        end
    end

    return appropriateConditionsBuffInfoTable
end

--- 将BUFF加到BUFF队列中(添加BUFF的情形：1:天赋初始化时 2:攻击带的BUFF初始化时 3:附加类型产生的新BUFF)
-- @param battleCalc 战役计算模块
-- @param buffHero 需要计算BUFF队列的英雄(携带BUFF的英雄)
-- @param buffID buffID
-- @param modifyAddValue 是否修改新产生BUFF的提升值(若为nil，则不修改;否则修改)[一般在附加类型产生新BUFF时，若附加类型中存在参照条件才传入此值]
-- @param triggerCondition1 触发条件1(一般指明是普攻还是怒攻)，为nil时不修改此字段
-- @param whoAddBuff BUFF施加者英雄槽位号(指示是这个BUFF是哪个英雄加上的)
-- @param bBuffAddBeforeOrAfterCalc 计算之前附加的BUFF还是计算之后附加的BUFF(true：计算之前附加的; 否则计算之后附加的)
-- @param attackID 攻击ID()，默认为0(0为忽略)
-- @param fightRecord 新攻击步骤的数据结构
-- @param parentBuffInfoNode 父BUFF结点
-- @param parentBuffHero 指示此BUFF是哪个英雄附加上的(若为nil，则表示是buffHero自己附加上的)
-- @param attackHero 攻击者英雄
-- @param isPetBuff 当前是否执行的宠物BUFF
--
function FightBuffModel:addBuffToBuffList(battleCalc, buffHero, buffID, modifyAddValue, triggerCondition1, whoAddBuff, bBuffAddBeforeOrAfterCalc, attackID, fightRecord, parentBuffInfoNode, parentBuffHero, attackHero, isPetBuff)
    bBuffAddBeforeOrAfterCalc = bBuffAddBeforeOrAfterCalc or false
    attackID = attackID or 0 --默认为0(0为忽略)
    parentBuffHero = parentBuffHero or buffHero --若不存在BUFF附加的父英雄，则表示此BUFF为携带BUFF的英雄自己附加的
    local buffItem = locBuffModel.items[buffID]
    if buffItem then
        --buffID存在

        local bStartFighting --指示是否为开场触发

        if buffItem.addAttrEnum == FightEnum_FightAttr.shield then
            --英雄加入"护盾"，使其在特定时间进行"护盾"计算
            --"护盾"数加1
            buffHero:incShieldCount()
        end

        --加入记录此英雄BUFF中含有回合数限制的BUFF快速检测信息
        if whoAddBuff and (buffItem.maxTime >= 0) then
            --添加BUFF者明确，并且存在最大回合数限制
            --记录此英雄BUFF中含有回合数限制的BUFF快速检测信息加1
            buffHero:incBuffRoundFastDetectInfo(bBuffAddBeforeOrAfterCalc, whoAddBuff)
        end

        if buffItem.typeEnum == FightEnum_BuffType.eSpecial then
            --特殊BUFF处理区
            local specialBuffID = buffItem.addValue --取addValue值作为特殊BUFF判断条件

            if specialBuffID == 2004008 then
                --特殊天赋BUFF,必须在此时处理
                --设置怒气不能减少标志
                buffHero:setSpecialBuffDontDecRP(true)

                return
            elseif specialBuffID == 2004009 then
                --技攻时，不被反弹伤害
                buffHero:setSpecialBuffSkillAttackDontAgainst(true)

                return
            elseif (specialBuffID >= 90010000) and (specialBuffID <= 90019999) then
                --含有此天赋技能的英雄，受 沉默、眩晕 控制的概率降低10%(降低的概率根据配置)
                buffHero:setSpecialBuffReduceProbabilityOfBanactAndBanra(buffItem.refValue / 10000)

                return
            elseif (specialBuffID >= 90040000) and (specialBuffID <= 90049999) then
                --作为攻击者时”溅射“攻击周边英雄 *** 此功能特殊处理，不作为BUFF处理;在物理攻击时直接处理 ***
                --普通攻击可对相邻目标造成额外伤害(相邻：上下相邻[y-1,y+1];若无相邻，则不额外伤害;多目标单独操作，互不影响;按给定的参照值系数作为伤害系数值)
                --条件及固定值：普通攻击、溅射概率：100%、指定的伤害系数值
                --设置溅射攻击系数
                buffHero:setSpecialBuffSputteringAttackFactor(buffItem.refValue / 10000)

                return
            elseif (specialBuffID >= 90060000) and (specialBuffID <= 90069999) then
                --特殊天赋BUFF，必须在此时处理
                --设置被攻击时反扣攻击者生命标志;BUFF ID区间[2004100,2004199]
                buffHero:setSpecialBuffAgainstAttacker(true, buffItem.refValue / 10000)

                return
            elseif (specialBuffID >= 90070000) and (specialBuffID <= 90079999) then
                --设置 免疫致命一击 标志(当被攻击生命大于等于自身剩余生命时，根据生效概率来启用此功能;此功能启用一次后，即清空此标志;)
                buffHero:setSpecialBuffImmuneDieAndProbability(true, buffItem.triggerOdds)

                return
            end
        end

        --检测是否为开场触发(是否开场触发根据触发条件枚举1来检测;开场触发所支持的BUFF类型现在只有：瞬时改变、附加)
        --宠物BUFF处理与开场触发处理相似，一同放到这里来进行代码复用
        if isPetBuff or (buffItem.triggerCondition1 == FightEnum_TriggerCondition1.eStartFighting) then
            --开场触发或宠物BUFF(需要立即执行)

            --第二批战斗英雄的“开场触发”类型不允许执行
            if (buffItem.triggerCondition1 == FightEnum_TriggerCondition1.eStartFighting) and buffHero:getIsSecondFight() then
                --第二批战斗英雄的“开场触发”buff，不允许执行，直接返回
                return
            end

            local bAdditional = false --指示是否为附加BUFF
            if buffItem.typeEnum == FightEnum_BuffType.eAdditional then
                -- 附加BUFF
                bAdditional = true
            end

            local useTal = false    --指示是否该立即执行此天赋

            --[[
            --针对团队的开场天赋
            if buffHero:getIsFriendsHero() then
                --我方
                if not battleCalc.mTeamTal.friends[buffID] then
                    --该队还未使用过此天嵌，立即使用天赋
                    useTal = true
                    battleCalc.mTeamTal.friends[buffID] = true
                end
            else
                --敌方
                if not battleCalc.mTeamTal.enemy[buffID] then
                    --该队还未使用过此天嵌，立即使用天赋
                    useTal = true
                    battleCalc.mTeamTal.enemy[buffID] = true
                end
            end
            --]]

            if isPetBuff then
                --宠物触发的BUFF为无条件执行
                useTal = true
            else
                --针对英雄的开场天赋
                if not battleCalc.mHeroTal[buffHero:getSlotID()][buffID] then
                    --该英雄还未使用过此天赋，立即使用天赋
                    useTal = true
                    battleCalc.mHeroTal[buffHero:getSlotID()][buffID] = true
                end
            end

            if useTal then
                --立即执行此天赋

                -- 这里要选最先出手的英雄(作为攻击者)，这样才是正确的回合数
                -- 此时只需要将 whoAddBuff 和 buffRuleAdditional中的attackHero 参数设置为nil，则生成的BUFF结点中whoAddBuff为空
                -- 首次战斗时，会自动将BUFF结点中所有whoAddBuff为空的重写为首个攻击者槽位号(FightBuffModel:rewriteWhoAddBuffInBuffInfo)

                if not bAdditional then
                    -- 非附加，这里需要检查生效概率

                    --检查生效概率
                    if not self:isTriggerBuff(buffItem.triggerOdds, battleCalc.mCreateRandom) then
                        --概率不触发
                        return
                    end
                end

                -- 生成一个孤立的BUFF结点，不加入任何结点链。仅使用这一次
                local buffInfoNode = newObject(FightBuffModel_BuffInfo)
                buffInfoNode.uniqueID = buffID * (buffHero:getIsFriendsHero() and 1 or 2) --使用buffID(敌方使用buffID * 2)作为唯一ID(因为此结点没有加入结点链，所以不会自动产生唯一ID值)
                buffInfoNode.whoAddBuff = whoAddBuff
                buffInfoNode.bBuffAddBeforeOrAfterCalc = bBuffAddBeforeOrAfterCalc
                buffInfoNode.attackID = attackID
                buffInfoNode.buffModelInfo = newObject(buffItem)
                local targetBitmapIndex = self:getBuffTargetBitmapIndex(buffInfoNode.buffModelInfo, battleCalc, true, buffHero, buffHero, {})
                --将目标位图索引构造为 FightBuffModel_BuffInfo.buffTargets 结构
                buffInfoNode.buffTargets = {}
                for _, vv in ipairs(targetBitmapIndex) do
                    buffInfoNode.buffTargets[#buffInfoNode.buffTargets + 1] = {bitmapIndex = vv,}
                end

                if not isPetBuff then
                    --非宠物BUFF;即为开场触发，设置开场触发标志
                    bStartFighting = true --开场触发标志
                end

                if bAdditional then
                    -- 附加BUFF
                    -- 附加BUFF规则处理
                    self:buffRuleAdditional(buffInfoNode, battleCalc, fightRecord, buffHero, nil, nil)
                else
                    -- 非附加BUFF
                    -- 立即执行BUFF(返回值中增加开场触发标志)
                    self:buffTargetEffect(buffInfoNode, battleCalc, fightRecord, buffHero, buffHero, nil, nil, bStartFighting) --BUFF目标生效效果处理
                end

                if isPetBuff then
                    --宠物BUFF
                    --修改返回的槽位号
                    local slotID
                    if buffHero:getIsFriendsHero() then
                        --友方
                        slotID = battleCalc.mBattleMatrix.mHeroCount + 4
                    else
                        --敌方
                        slotID = battleCalc.mBattleMatrix.mHeroCount + 5
                    end

                    local function changeSlotID(parent, k)
                        if k == "buffHeroPosID" then
                            parent[k] = slotID
                        end
                    end

                    mTable:loopDetect(fightRecord, "number", changeSlotID, false)

                    --直接返回
                    --附加类BUFF会有“开始状态”，非附加类BUFF只有“属性改变”
                    return
                end
            end
        end

        --免疫类BUFF的处理，两种情况 ：
        --1)如果此次添加的为可能被免疫的BUFF，则检测是否存在相应的免疫类BUFF;
        --          如果存在，则被免疫掉，不加入BUFF列表，并返回相应的免疫类触发功能
        --          如果不存在，则按下面的流程正常执行
        --2)如果此次添加的BUFF为免疫类BUFF，则清除buffHero英雄中所有相应被免疫的BUFF
        --         （强制修改免疫类BUFF概率为100% buffItem.triggerOdds = 10000）
        --         （强制修改免疫类BUFF目标为自身 buffItem.targetCampEnum = FightEnum_TargetCamp.eSelf）

        --处理第1)种情况：

        --免疫类检测对应配置表1
        local immuneConfig1 = {
            --每条配置按以下格式：{被免疫属性,对应的免疫属性,免疫属性名,免疫后返回的标志}
            [FightEnum_FightAttr.banact] = {"immunebanact", FightRetData_BuffFlag.eBuffFlagImmuneBanAct}, --免疫眩晕
            [FightEnum_FightAttr.banra] = {"immunebanra", FightRetData_BuffFlag.eBuffFlagImmuneBanRA}, --免疫沉默
            [FightEnum_FightAttr.banna] = {"immunebanna", FightRetData_BuffFlag.eBuffFlagImmuneBanNA}, --免疫麻痹
            [FightEnum_FightAttr.banrp] = {"immunebanrp", FightRetData_BuffFlag.eBuffFlagImmuneBanRP}, --免疫封怒
            [FightEnum_FightAttr.banhp] = {"immunebanhp", FightRetData_BuffFlag.eBuffFlagImmuneBanHP}, --免疫封血
            [FightEnum_FightAttr.debuff] = {"immunedebuff", FightRetData_BuffFlag.eBuffFlagImmuneDebuff}, --免疫负面效果(非控制类)
        }

        local buffFlag

        if immuneConfig1[buffItem.addAttrEnum] then
            if buffHero:getCurrentFightAttributesByKeyNameString(immuneConfig1[buffItem.addAttrEnum][1]) > 0 then
                --相应的免疫生效
                buffFlag = immuneConfig1[buffItem.addAttrEnum][2]
            end
        end

        -- *** 特殊免疫生效时的处理 ***
        if (buffItem.addAttrEnum == FightEnum_FightAttr.rp) and ((modifyAddValue or buffItem.addValue) < 0) and (buffHero:getCurrentFightAttributesByKeyNameString("immunecutrp") > 0) then
            --”免疫降怒“生效时的处理
            --降怒的情况：1)使用技能攻击[这种情况也要免疫，但不是在这个逻辑中免疫] 2)BUFF类降怒[这种情况需要免疫]
            buffFlag = FightRetData_BuffFlag.eBuffFlagImmuneCUTRP
        end

        if buffFlag then
            --免疫功能生效

            --返回一条免的BUFF结构
            local affectBuffInfo = fightRecord:newAffectBuffInfo()
            if parentBuffInfoNode.buffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
                --计算前
                fightRecord:insertData(affectBuffInfo, true)
            else
                --计算后
                fightRecord:insertData(affectBuffInfo)
            end
            affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateChangeAttr --BUFF导致的属性改变
            affectBuffInfo.buffHeroPosID = buffHero:getSlotID() --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])
            affectBuffInfo.buffID = buffItem.ID
            affectBuffInfo.uniqueID = 0
            affectBuffInfo.posID = buffHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
            affectBuffInfo.changeCurrentValue = true
            affectBuffInfo.buffFlag = buffFlag --相应的免疫功能触发

            --不用添加到BUFF队列
            return
        end

        --处理第2)种情况：

        --免疫类检测对应配置表2
        local immuneConfig2 = {
            --每条配置按以下格式：{被免疫属性,对应的免疫属性,免疫属性名,免疫后返回的标志}
            [FightEnum_FightAttr.immunebanact] = FightEnum_FightAttr.banact, --免疫眩晕
            [FightEnum_FightAttr.immunebanra] = FightEnum_FightAttr.banra, --免疫沉默
            [FightEnum_FightAttr.immunebanna] = FightEnum_FightAttr.banna, --免疫麻痹
            [FightEnum_FightAttr.immunebanrp] = FightEnum_FightAttr.banrp, --免疫封怒
            [FightEnum_FightAttr.immunebanhp] = FightEnum_FightAttr.banhp, --免疫封血
            [FightEnum_FightAttr.immunedebuff] = FightEnum_FightAttr.debuff, --免疫负面效果(非控制类)
        }

        if immuneConfig2[buffItem.addAttrEnum] then
            --相应的免疫加入BUFF表

            --强制修改免疫类BUFF概率为100% *** 这里经策划确认，只可能存在触发概率100%的情况，否则就是BUFF配置错误！！！ ***
            buffItem.triggerOdds = 10000
            --强制修改免疫类BUFF目标为自身 *** 这里经策划确认，只可能存在免疫目标为自身的情况，否则就是BUFF配置错误！！！ ***
            buffItem.targetCampEnum = FightEnum_TargetCamp.eSelf

            --因为BUFF目标只可能为"自身"，所以清除 buffHero 英雄中所有相应被免疫的BUFF
            self:removeAHeroBuffByAddAttrEnum(battleCalc, buffHero, immuneConfig2[buffItem.addAttrEnum])
        end

        --处理特殊免疫类

        --其它特殊类免疫加入时的处理
        --修改生效概率为100%并且设置目标为自身
        local specialImmuneConfig = {
            [FightEnum_FightAttr.immunecutrp] = true, --免疫降怒 **特殊处理**
            [FightEnum_FightAttr.immunethorn] = true, --免疫反伤 **特殊处理**
        }

        if specialImmuneConfig[buffItem.addAttrEnum] then
            --相应的免疫加入BUFF表

            --强制修改免疫类BUFF概率为100% *** 这里经策划确认，只可能存在触发概率100%的情况，否则就是BUFF配置错误！！！ ***
            buffItem.triggerOdds = 10000
            --强制修改免疫类BUFF目标为自身 *** 这里经策划确认，只可能存在免疫目标为自身的情况，否则就是BUFF配置错误！！！ ***
            buffItem.targetCampEnum = FightEnum_TargetCamp.eSelf
        end

        -- *** 特殊情况之一：”免疫降怒“加入时的处理 ***
        --移除BUFF链中所有降怒的BUFF
        if buffItem.addAttrEnum == FightEnum_FightAttr.immunecutrp then
            --移除一个英雄指定提升属性并且提升值为负数的所有BUFF
            self:removeAHeroBuffByAddAttrEnumAndAddValueIsNegative(battleCalc, buffHero, FightEnum_FightAttr.rp)
        end


        --生成一个BUFF信息结点
        local buffInfoNode = newObject(FightBuffModel_BuffInfo)
        buffInfoNode.whoAddBuff = whoAddBuff
        buffInfoNode.bBuffAddBeforeOrAfterCalc = bBuffAddBeforeOrAfterCalc
        buffInfoNode.attackID = attackID
        buffInfoNode.buffModelInfo = newObject(buffItem)
        if triggerCondition1 then
            --存在强制修改触发条件1的标志
            --        FightEnum_TriggerCondition1.eNormalAttack
            --        FightEnum_TriggerCondition1.eSkillAttack
            buffInfoNode.buffModelInfo.triggerCondition1 = triggerCondition1 --修改触发条件1
        end

        --根据可叠加次数限制来移除多余的BUFF
        self:checkBuffOverlayNumber(battleCalc, buffHero, buffInfoNode.buffModelInfo)

        --修改新产生BUFF的提升值
        buffInfoNode.buffModelInfo.addValue = modifyAddValue or buffInfoNode.buffModelInfo.addValue

        --将BUFF信息结点加入BUFF队列
        buffHero:insertBuffInfo(buffInfoNode)

        if buffInfoNode.buffModelInfo.typeEnum ~= FightEnum_BuffType.eAdditional then
            --附加类型不需要返回给调用者

            --返回BUFF开始的数据给调用者
            --构造返回结构
            local affectBuffInfo = fightRecord:newAffectBuffInfo()
            if parentBuffInfoNode then
                --存在父BUFF结点，为附加加入的BUFF

                if attackHero and (buffInfoNode.buffModelInfo.maxTime > 0) and (whoAddBuff == attackHero:getSlotID()) and (bBuffAddBeforeOrAfterCalc == false) then
                    --需要将回合数加1(因为本次调用在此条件下，会减少1个回合数)
                    buffInfoNode.buffModelInfo.maxTime = buffInfoNode.buffModelInfo.maxTime + 1
                end

                --如果存在 修改新产生BUFF的提升值，则调整为合适的值
                if modifyAddValue then
                    if buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eNone then
                        --无
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eNumerical then
                        --数值
                        modifyAddValue = modifyAddValue * buffAddTypeNumericalScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eTotalRatio then
                        --总值比率%
                        modifyAddValue = modifyAddValue * buffAddTypeTotalRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eCurrentRatio then
                        --当前值比率%
                        modifyAddValue = modifyAddValue * buffAddTypeCurrentRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eFightHeroAttackRatio then
                        --施放者攻击比%
                        modifyAddValue = modifyAddValue * buffAddTypeFightHeroAttackRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eDesignatedHeroAttackRatio then
                        --指定者攻击比%
                        modifyAddValue = modifyAddValue * buffAddTypeDesignatedHeroAttackRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eFightHeroDefenseRatio then
                        --施放者防御比%
                        modifyAddValue = modifyAddValue * buffAddTypeFightHeroDefenseRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    elseif buffInfoNode.buffModelInfo.addType == FightEnum_AddType.eFightHeroHpRatio then
                        --施放者总血量比%
                        modifyAddValue = modifyAddValue * buffAddTypeFightHeroHPRatioScale --与 FightBuffModel:calcChangePropertyValues 缩放值相对应
                    end

                    --修改新产生BUFF的提升值
                    buffInfoNode.buffModelInfo.addValue = modifyAddValue
                end

                if parentBuffInfoNode.buffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
                    --计算前
                    fightRecord:insertData(affectBuffInfo, true)
                else
                    --计算后
                    fightRecord:insertData(affectBuffInfo)
                end

                if parentBuffInfoNode.buffModelInfo.triggerCondition1 == FightEnum_TriggerCondition1.eStartFighting then
                    --父结点为"开场触发"，此子结果也要设置为“开场触发”标志
                    bStartFighting = true
                end
            else
                --不存在BUFF结点，为初始化加入的BUFF

                if buffInfoNode.buffModelInfo.triggerCondition2 == FightEnum_TriggerCondition2.eBeforeCalculation then
                    --计算前
                    fightRecord:insertData(affectBuffInfo, true)
                else
                    --计算后
                    fightRecord:insertData(affectBuffInfo)
                end
            end
            affectBuffInfo.buffState = FightRetData_BuffState.eBuffStateStart --BUFF开始
            affectBuffInfo.bStartFighting = bStartFighting --开场触发标志
            affectBuffInfo.buffHeroPosID = parentBuffHero and parentBuffHero:getSlotID() --携带BUFF的英雄位置ID
            affectBuffInfo.buffID = buffInfoNode.buffModelInfo.ID
            affectBuffInfo.uniqueID = buffInfoNode.uniqueID
            affectBuffInfo.posID = buffHero:getSlotID() --BUFF受体位置(见BattleCalc模块)
            affectBuffInfo.changeCurrentValue = true
            affectBuffInfo.attrType = buffInfoNode.buffModelInfo.addAttrEnum --属性值(见FightEnum_FightAttr枚举)
            --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
            affectBuffInfo:setAttrPromoteOrReduce(buffInfoNode.buffModelInfo.addValue)
        end
    end
end

--- 检查英雄所带的护盾所防御的攻击值
-- @param battleCalc 战役计算模块
-- @param hero 英雄
-- @param affectHP 攻击值(为负值)
-- 返回护盾此次防御的攻击值(正值)
function FightBuffModel:useShield(battleCalc, hero, affectHP) --使用护盾(如果有可用的话)
    local shieldDefValue = 0 --护盾防御值

    if affectHP >= 0 then
        return shieldDefValue
    end

    local shieldBuffTable = {} --护盾在BUFF中的索引值
    --先遍历查找护盾BUFF
    local buffInfoTable = hero:getBuffInfo() --获取Buff信息表
    for i, v in ipairs(buffInfoTable) do
        if v.buffModelInfo.addAttrEnum == FightEnum_FightAttr.shield then
            --找到护盾
            shieldBuffTable[#shieldBuffTable + 1] = i
        end
    end

    local shieldExplodeTable = {} --护盾自爆索引
    for _, v in ipairs(shieldBuffTable) do
        --BUFF表中找到了护盾
        local tempShieldDefValue = 0 --一个护盾的防御值
        buffInfoTable[v].shieldAbsorbedAttackValue = buffInfoTable[v].shieldAbsorbedAttackValue or 0 --防止nil值导致语法问题
        local shieldAbsorbableAttackValue = self:calcChangePropertyValues(battleCalc, buffInfoTable[v], hero, hero) --护盾可吸收的伤害值(因为护盾只能给自己防护，所以这里两个参数者是hero)
        local shieldAbsorbedAttackValue = buffInfoTable[v].shieldAbsorbedAttackValue --护盾已吸收的伤害值
        local shieldDefAttackValue = locMathMax(0, shieldAbsorbableAttackValue - shieldAbsorbedAttackValue) --护盾可以防御的伤害值
        tempShieldDefValue = locMathMin(-1 * affectHP, shieldDefAttackValue)
        shieldDefValue = shieldDefValue + tempShieldDefValue --护盾的总防御值
        affectHP = affectHP + tempShieldDefValue

        buffInfoTable[v].shieldAbsorbedAttackValue = buffInfoTable[v].shieldAbsorbedAttackValue + tempShieldDefValue
        if buffInfoTable[v].shieldAbsorbedAttackValue >= shieldAbsorbableAttackValue then
            --护盾已吸收的伤害值达到或超过可吸收的伤害值，护盾自爆
            shieldExplodeTable[#shieldExplodeTable + 1] = v
        end

        if affectHP == 0 then
            --护盾已经完全防御
            break
        end
    end

    --护盾自爆(移除BUFF)
    self:removeAHeroInvalidBuff(battleCalc, hero, shieldExplodeTable)

    return shieldDefValue
end

--- 根据攻击ID获取BUFF列表
-- @param attackID
-- 返回BUFF列表
function FightBuffModel:getBuffListFromAttackID(attackID)
    local buffIdTable = {}

    local buffIdString = locAttackModel.items[attackID] and locAttackModel.items[attackID].buffList
    if buffIdString then
        buffIdTable = mTypeConvert:stringWithCommaToNumberTable(buffIdString, true, true)
    end

    return buffIdTable
end

--- 重写BattleCalc:init初始化的BuffInfo中的whoAddBuff等相关字段(使非附加的BUFF能够正确的执行回合数限制)
-- @param battleCalc 战役计算模块
-- @param firstHeroSlotID 整个战斗首次出手的英雄槽位号
function FightBuffModel:rewriteWhoAddBuffInBuffInfo(battleCalc, firstHeroSlotID)
    --遍历所有英雄
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            --存活英雄
            --遍历英雄Buff表
            local buffInfoTable = existHero:getBuffInfo()
            for _, v in ipairs(buffInfoTable) do
                if v.whoAddBuff == nil then
                    v.whoAddBuff = firstHeroSlotID --标记为第一个出手的英雄添加的BUFF
                    v.bBuffAddBeforeOrAfterCalc = true --计算之前附加的BUFF(初始化时标记为计算之后附加的BUFF)
                    --因为首个英雄计算之前的检测回合数限制时，没能减少回合数;
                    --所以这里重写为“首个英雄计算前”回合数减1(第一回合不会减少，从第二回合计算前开始检测回合数限制)，就不再需要调整BuffInfo中的回合数了

                    --加入记录此英雄BUFF中含有回合数限制的BUFF快速检测信息
                    if v.whoAddBuff and (v.buffModelInfo.maxTime >= 0) then
                        --添加BUFF者明确，并且存在最大回合数限制
                        --记录此英雄BUFF中含有回合数限制的BUFF快速检测信息加1
                        existHero:incBuffRoundFastDetectInfo(v.bBuffAddBeforeOrAfterCalc, v.whoAddBuff)
                    end
                end
            end
        end
    end
end

--- 对计算前或计算后的BUFF回合数进行管理
-- @param battleCalc 战役计算模块
-- @param bBeforeOrAfterCalc 处理计算之前的BUFF还是计算之后的BUFF(true：计算之前的; false：计算之后的)
-- @param addBuffHero BUFF施加者英雄(指示是这个BUFF是哪个英雄加上的)
-- 返回回合数限制生效次数
function FightBuffModel:buffFightRoundManage(battleCalc, bBeforeOrAfterCalc, addBuffHero)
    local whoAddBuff = addBuffHero:getSlotID() --获取BUFF施加者英雄槽位号
    local buffFightRoundCount = 0 --回合数限制生效次数
    local buffInfoTable

    bBeforeOrAfterCalc = bBeforeOrAfterCalc or false

    --遍历所有英雄
    for _, existHero in ipairs(battleCalc.mExistHeros) do
        if existHero:isAlive() then
            --存活英雄

            --获取记录此英雄BUFF中含有回合数限制的BUFF快速检测信息
            if existHero:getBuffRoundFastDetectInfo(bBeforeOrAfterCalc, whoAddBuff) > 0 then
                --此英雄需要遍历BUFF表进行回合数检测

                --遍历英雄Buff表
                buffInfoTable = existHero:getBuffInfo()
                local tableRemoveIndex = {}
                for i, v in ipairs(buffInfoTable) do
                    if (v.whoAddBuff == whoAddBuff) and (v.bBuffAddBeforeOrAfterCalc == bBeforeOrAfterCalc) then
                        --符合限回合数的BUFF
                        if v.buffModelInfo.maxTime > 0 then
                            --有回合数限制，回合数减1
                            v.buffModelInfo.maxTime = v.buffModelInfo.maxTime - 1
                            if v.buffModelInfo.maxTime == 0 then
                                tableRemoveIndex[#tableRemoveIndex + 1] = i
                            end
                            --回合数限制生效次数加1
                            buffFightRoundCount = buffFightRoundCount + 1
                        end
                    end
                end

                if #tableRemoveIndex > 0 then
                    --移除”限次“已达到的BUFF结点
                    self:removeAHeroInvalidBuff(battleCalc, existHero, tableRemoveIndex)
                end
            end
        end
    end

    return buffFightRoundCount
end

--- 初始化一个英雄的攻击BUFF
-- @param battleCalc 战役计算模块
-- @param hero 英雄
--
function FightBuffModel:initAHeroAttackBuff(battleCalc, hero)
    local heroNaid = hero:getNAID() --获取普攻ID
    local heroRaid = hero:getRAID() --获取怒攻ID
    if heroNaid then
        --存在普攻ID
        local buffIdTable = self:getBuffListFromAttackID(tonumber(heroNaid))
        for _, v in ipairs(buffIdTable) do
            --遍历BUFF表，将BUFF加到BUFF队列中(将whoAddBuff设置为空)
            self:addBuffToBuffList(battleCalc, hero, v, nil, FightEnum_TriggerCondition1.eNormalAttack, nil, false, heroNaid, battleCalc.mFightRetData, nil, nil, nil)
        end
    end

    if heroRaid then
        --存在怒攻ID
        local buffIdTable = self:getBuffListFromAttackID(tonumber(heroRaid))
        for _, v in ipairs(buffIdTable) do
            --遍历BUFF表，将BUFF加到BUFF队列中(将whoAddBuff设置为空)
            self:addBuffToBuffList(battleCalc, hero, v, nil, FightEnum_TriggerCondition1.eSkillAttack, nil, false, heroRaid, battleCalc.mFightRetData, nil, nil, nil)
        end
    end
end

--- 攻击BUFF初始化操作
-- @param battleCalc 战役计算模块
--
function FightBuffModel:initAttackBuff(battleCalc)
    --遍历英雄，处理技能相关的BUFF技能ID串
    local existHeros = battleCalc.mShadowHeros:existHerosWithShadow(battleCalc) --获取包含影子英雄在内的所有存活英雄

    for _, existHero in ipairs(existHeros) do
        if existHero:isAlive() then
            --若开场触发就导致某些英雄死亡，则这里死亡的英雄不再加载相应的BUFF
            self:initAHeroAttackBuff(battleCalc, existHero)
        end
    end
end

--虚拟战斗属性值-反弹伤害(虚拟反伤属性)
--此值应该取Fightattr表中未使用到的属性值
--取此值的目的是为了将一些特殊的检测转换为使用普通检测方法统一实现
local virtualFightAttr_Thorn = 0x31796c6441

--不能被执行BUFF关系表（指示某个BUFF需要存在另一个BUFF的情况下才可能被执行）
local cantBeUsedRelationshipTable = {
    --格式： 如果此BUFF中指定的提升值需要被执行 = 则必须在 battleCalc.mAllAddValueTypeTable 表中存在此提升值类型,
    --如果某条BUFF结点中的提升值在此表的KEY中，但VALUE在battleCalc.mAllAddValueTypeTable中对应的VALUE非true，则应删除该BUFF结点
    [FightEnum_FightAttr.immunebanact] = FightEnum_FightAttr.banact, --免疫眩晕生效条件=必须要有眩晕
    [FightEnum_FightAttr.immunebanra] = FightEnum_FightAttr.banra, --免疫沉默生效条件=必须要有沉默
    [FightEnum_FightAttr.immunebanna] = FightEnum_FightAttr.banna, --免疫麻痹生效条件=必须要有麻痹
    [FightEnum_FightAttr.immunebanrp] = FightEnum_FightAttr.banrp, --免疫封怒生效条件=必须要有封怒
    [FightEnum_FightAttr.immunebanhp] = FightEnum_FightAttr.banhp, --免疫封血生效条件=必须要有封血
    [FightEnum_FightAttr.immunedebuff] = FightEnum_FightAttr.debuff, --免疫负面效果(非控制类)生效条件=必须要有负面效果(非控制类)
    [FightEnum_FightAttr.immunethorn] = virtualFightAttr_Thorn, --免疫反伤生效条件=必须要有虚拟反弹属性
}

--- 制作battleCalc.mAllAddValueTypeTable表
-- @param battleCalc 战役计算模块
--
function FightBuffModel:makeAllAddValueTypeTable(battleCalc)
    --检测所有英雄的所有BUFF表，将所有提升属性值存入 battleCalc.mAllAddValueTypeTable 表中

    local existHeros = battleCalc.mShadowHeros:existHerosWithShadow(battleCalc) --获取包含影子英雄在内的所有存活英雄

    for _, existHero in ipairs(existHeros) do
        --只要有英雄存在getSpecialBuffAgainstAttacker()[反弹伤害标志]，则在 battleCalc.mAllAddValueTypeTable 表中将 virtualFightAttr_Thorn 置为true
        local specialBuffAgainstAttacker, _ = existHero:getSpecialBuffAgainstAttacker() --获取是否有反伤标志
        if specialBuffAgainstAttacker then
            --存在反伤
            --设置虚拟反伤属性为true
            battleCalc.mAllAddValueTypeTable[virtualFightAttr_Thorn] = true
        end

        --遍历英雄BUFF表
        local buffInfoTable = existHero:getBuffInfo() --获取Buff信息表
        for _, v in ipairs(buffInfoTable) do
            if v.buffModelInfo.typeEnum == FightEnum_BuffType.eAdditional then
                --附加BUFF
                local buffID = v.buffModelInfo.addValue --获取需要附加的BuffID
                local buffItem = locBuffModel.items[buffID]
                if buffItem then
                    --被附加的BUFF存在
                    --将提升属性类型加入battleCalc.mAllAddValueTypeTable
                    battleCalc.mAllAddValueTypeTable[buffItem.addAttrEnum] = true
                end
            else
                --非附加BUFF
                --将提升属性类型加入battleCalc.mAllAddValueTypeTable
                battleCalc.mAllAddValueTypeTable[v.buffModelInfo.addAttrEnum] = true
            end
        end
    end

    --宠物所带的BUFF提升属性加入battleCalc.mAllAddValueTypeTable表中

    --获取所有宠物的所有BuffID
    local allPetsBuffIDs = battleCalc.mPets:getAllPetsBuffIDs()
    for k, _ in pairs(allPetsBuffIDs) do
        local buffItem = locBuffModel.items[k]
        if buffItem then
            if buffItem.typeEnum == FightEnum_BuffType.eAdditional then
                --附加BUFF
                buffItem = locBuffModel.items[buffItem.addValue] --取出被附加的BuffID，然后再查此子BuffID信息
                if buffItem then
                    --被附加的BUFF
                    --将提升属性类型加入battleCalc.mAllAddValueTypeTable
                    battleCalc.mAllAddValueTypeTable[buffItem.addAttrEnum] = true
                end
            else
                --非附加BUFF
                --将提升属性类型加入battleCalc.mAllAddValueTypeTable
                battleCalc.mAllAddValueTypeTable[buffItem.addAttrEnum] = true
            end
        end
    end
end

--- 根据battleCalc.mAllAddValueTypeTable表检测需要移除的BUFF结点
-- @param battleCalc 战役计算模块
--
function FightBuffModel:detectBuffNodeByAllAddValueTypeTable(battleCalc)
    local existHeros = battleCalc.mShadowHeros:existHerosWithShadow(battleCalc) --获取包含影子英雄在内的所有存活英雄

    for _, existHero in ipairs(existHeros) do
        local tableRemoveIndex = {}

        --遍历英雄BUFF表
        local buffInfoTable = existHero:getBuffInfo() --获取Buff信息表
        for i, v in ipairs(buffInfoTable) do
            local locBuffModelInfoAddAttrEnum = v.buffModelInfo.addAttrEnum --提升属性值
            if cantBeUsedRelationshipTable[locBuffModelInfoAddAttrEnum] then
                if not battleCalc.mAllAddValueTypeTable[cantBeUsedRelationshipTable[locBuffModelInfoAddAttrEnum]] then
                    --移除此BUFF结点(因为此BUFF结果不可能被执行到)
                    tableRemoveIndex[#tableRemoveIndex + 1] = i
                end
            end
        end

        if #tableRemoveIndex > 0 then
            --移除英雄中的所有指定BUFF
            self:removeAHeroInvalidBuff(battleCalc, existHero, tableRemoveIndex)
        end
    end
end

--- 移除不可能被执行到的BUFF结点(以提升后面每次调用时的执行效率)
-- @param battleCalc 战役计算模块
--
function FightBuffModel:removeCantBeUsedBuffNode(battleCalc)
    --制作battleCalc.mAllAddValueTypeTable表
    self:makeAllAddValueTypeTable(battleCalc)

    --根据battleCalc.mAllAddValueTypeTable表检测需要移除的BUFF结点
    self:detectBuffNodeByAllAddValueTypeTable(battleCalc)
end


--- 返回
--
return FightBuffModel