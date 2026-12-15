--[[
--    文件名：FightExpression
--    描述：战斗计算表达式
--    创建人：饶建华
--    创建时间：2014-11-05 14:26
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local FightExpression = {}

require("CSCommon.FightRetData") --每个战斗回合的返回数据结构
local mAttackModelOperator = require("CSCommon.AttackModelOperator") --攻击模型相关操作

local locMathCeil = math.ceil
local locMathMax = math.max
local locMathMin = math.min

--[[
--- 获取攻方英雄(防方国别)对应的伤害加成%
-- @param attackHero 攻击者英雄
-- @param victimHero 受害者英雄
-- 返回英雄对应国别的伤害加成%
function FightExpression:getHeroCountryDamaddr(attackHero, victimHero)
    local heroCountry = victimHero:getHeroCountry()

    if heroCountry == Hero_Country.eCountryNone then
        --无国别(主角英雄)
        return 0
    elseif heroCountry == Hero_Country.eCountryWei then
    --魏国
    return attackHero.mCurrentFightAttributes.radamaddr
elseif heroCountry == Hero_Country.eCountryShu then
--蜀国
return attackHero.mCurrentFightAttributes.rbdamaddr
elseif heroCountry == Hero_Country.eCountryWu then
--吴国
return attackHero.mCurrentFightAttributes.rcdamaddr
elseif heroCountry == Hero_Country.eCountryQX then
--群雄
return attackHero.mCurrentFightAttributes.rddamaddr
end

return nil
end

--- 获取防方英雄(攻方国别)对应的伤害减免%
-- @param attackHero 攻击者英雄
-- @param victimHero 受害者英雄
-- 返回英雄对应国别的伤害减免%
function FightExpression:getHeroCountryDamcutr(attackHero, victimHero)
    local heroCountry = attackHero:getHeroCountry()

    if heroCountry == Hero_Country.eCountryNone then
        --无国别(主角英雄)
        return 0
    elseif heroCountry == Hero_Country.eCountryWei then
    --魏国
    return victimHero.mCurrentFightAttributes.radamcutr
elseif heroCountry == Hero_Country.eCountryShu then
--蜀国
return victimHero.mCurrentFightAttributes.rbdamcutr
elseif heroCountry == Hero_Country.eCountryWu then
--吴国
return victimHero.mCurrentFightAttributes.rcdamcutr
elseif heroCountry == Hero_Country.eCountryQX then
--群雄
return victimHero.mCurrentFightAttributes.rddamcutr
end

return nil
end
--]]

--- 计算被攻击者效果类型和伤害值/治疗值
-- @param attackHero 攻击者英雄
-- @param victimHero 受害者英雄
-- @param mCreateRandom 产生伪随机值的对象
-- @param attackFactor 伤害系数值
-- @param attackType 攻击类型(0：伤害;1：治疗)
-- @param attackHeroRP 攻击者英雄的怒气值(不直接从英雄属性里读取，而使用传入的值)
-- 返回被攻击者效果类型、伤害值/治疗值(伤害值为负数、治疗值为正数)
function FightExpression:calc(attackHero, victimHero, mCreateRandom, attackFactor, attackType, attackHeroRP, battleCalc)
    --[[
    这个计算是针对每个被攻击目标的计算(最终计算公式参考文档，以下公式更新不一定及时)

    1.  攻击效果
    采用圆桌理论,圆桌总值为100,根据属性优先级(闪避>暴击>格挡>正常伤害)逐个相加,一旦达到100则结束,抛弃往后的优先级较低部分的属性. 群攻每个目标的攻击效果单独计算.
    具体算法:
    闪避值=Max( ( 守方闪避 - 攻方命中 ) , 0 ) ;
    暴击值=Max( ( 攻方暴击 - 守方韧性 ) , 0 ) ;
    格挡值=Max( ( 守方格挡 - 攻方破击 ) , 0 ) ;

    闪避区间: [ 0 , 闪避值 ) ;
    暴击区间: [ 闪避值, 闪避值 + 暴击值 ) ;
    格挡区间: [ 闪避值 + 暴击值, 闪避值 + 暴击值 + 格挡值 ) ;
    正常伤害区间: [ 闪避值 + 暴击值 + 格挡值, 100 ) ;

    随机[0,100)区间数值, 用此值去判断它属于上述那个区间, 则最终攻击效果就是对应区间的攻击效果;


    2.  伤害公式(现在强制非闪避伤害最小生命为1):
    原始伤害值= Max((攻方攻击 * (攻方攻击加成% + 1) - 防方防御 * (防方防御加成% + 1)) * 技能系数值Factor(根据技能ID去技能模型表取), 1) ;
    正常伤害值= Max((原始伤害值+(攻方伤害加成-防方伤害减免) ) * (1 + (攻方伤害加成% - 防方伤害减免%) + (攻方阵营伤害加成% - 防方阵营伤害减免%)), 1) ;
    暴击伤害率= 1.5 + ( 攻方必杀 - 守方守护 ) / 100 ;
    暴击伤害值= Max(正常伤害 * 暴击伤害率, 1) ;
    格挡伤害值= Max(正常伤害 * 0.5, 1) ;
    闪避伤害值=0

    3.  原始治疗值 = 施放者AP * 技能系数值Factor(根据技能ID去技能模型表取);
    正常治疗值 = Max(( 原始治疗值 + 施放者CP + 承受者BCP  ) * ( 1 + 施放者CPR + 承受者BCPR ), 0 );
    暴击治疗值 = Max(正常治疗值 * ( 1.5 + 施放者必杀/100 ), 1)
    --]]

    -- Cap tránh bất tử/tuyệt đối ở bậc cao: Né <= 60%, Bạo <= 85%, Đỡ Đòn <= 70%
    local valueOfDod = locMathMin(locMathMax(victimHero:getDOD() - attackHero:getHIT() + 100, 0), 60) --闪避值
    local valueOfCri = locMathMin(locMathMax(attackHero:getCRI() - victimHero:getTEN(), 0), 85) --暴击值
    local valueOfBlo = locMathMin(locMathMax(victimHero:getBLO() - attackHero:getBOG(), 0), 70) --格挡值

    -- Đấu 1 server (Quyết đấu) & Liên server (mMaxRoundCount == -1):
    -- Round 8..10: +5% Công cố định (không cộng dồn)
    -- Round 11..15: cộng dồn mỗi hiệp +2% Công, +2% Hiệu ứng, -1% Thủ (cộng dồn trên mốc 8-10)
    -- Round 16+: cộng dồn mỗi hiệp +2% Công, +2% Hiệu ứng, -2% Thủ (cộng dồn trên mốc 10-15)
    local atkPct, effPct, defRedPct = 0, 0, 0
    if battleCalc and battleCalc.mMaxRoundCount == -1 then
        local curRound = battleCalc.mCurRoundCount or 1
        if curRound >= 16 then
            local d = curRound - 15
            atkPct = 15 + 2 * d
            effPct = 10 + 2 * d
            defRedPct = 5 + 2 * d
        elseif curRound >= 11 then
            local d = curRound - 10
            atkPct = 5 + 2 * d
            effPct = 2 * d
            defRedPct = d
        elseif curRound >= 8 then
            atkPct = 5
        end
    end
    if mCreateRandom then
        mCreateRandom._pvpFatigueEffPct = effPct
    end
    if atkPct > 0 then
        valueOfCri = locMathMin(locMathMax(valueOfCri + atkPct, 0), 85)
    end
    if defRedPct > 0 then
        valueOfDod = locMathMin(locMathMax(valueOfDod - defRedPct, 0), 60)
        valueOfBlo = locMathMin(locMathMax(valueOfBlo - defRedPct, 0), 70)
    end

    --产生[0, 100)区间伪随机数值
    local rand = mCreateRandom:getRandom(0, 100 - 1)
    local effectType --返回的效果类型
    local valueOfNormalHurt --正常伤害值
    local valueOfNormalTreatment --正常治疗值
    local valueRet --返回值(伤害或治疗值)

    --攻方攻击
    local attackAP = attackHero:getAP() * (attackHero.mCurrentFightAttributes.apr + 1)
    if atkPct > 0 and attackType ~= 1 then
        attackAP = attackAP * (1 + atkPct / 100)
    end
    --防方防御
    local victimDEF = victimHero:getDEF() * (victimHero.mCurrentFightAttributes.defr + 1)
    if defRedPct > 0 then
        victimDEF = locMathMax(victimDEF * locMathMax(1 - defRedPct / 100, 0), 0)
    end

    if attackType == 1 then
        --原始治疗值
        local valueOfOrgTreatment = attackAP * attackFactor
        --正常治疗值
        valueOfNormalTreatment = locMathMax((valueOfOrgTreatment + attackHero.mCurrentFightAttributes.cp + victimHero.mCurrentFightAttributes.bcp) * (1 + attackHero.mCurrentFightAttributes.cpr + victimHero.mCurrentFightAttributes.bcpr), 0)
        if defRedPct > 0 then
            valueOfNormalTreatment = locMathMax(valueOfNormalTreatment * locMathMax(1 - defRedPct / 100, 0), 0)
        end
    else
    --原始伤害值
    local valueOfOrgHurt
    --伤害强度
    local hurtStrength = locMathMax(attackAP - victimDEF, attackAP * 0.1)
    if attackHero:getIsUseSkill() then
        --技攻
        local attackHeroSkillNeedRP = mAttackModelOperator:skillNeedRP(attackHero:getAttackType()) --获取攻击者英雄使用技能所需要的怒气值
        valueOfOrgHurt = hurtStrength * attackFactor * (1 + (attackHeroRP - attackHeroSkillNeedRP) / 200)
    else
    --普攻
    valueOfOrgHurt = hurtStrength * attackFactor
end

--计算国别伤害
local countryHurt = attackHero:getHeroCountryRxdamaddr(victimHero:getHeroCountry()) - victimHero:getHeroCountryRxdamcutr(attackHero:getHeroCountry())

--正常伤害值
--valueOfNormalHurt = locMathMax(valueOfOrgHurt + (attackHero.mCurrentFightAttributes.damadd - victimHero.mCurrentFightAttributes.damcut), 1) * locMathMax(1 + (attackHero.mCurrentFightAttributes.damaddr - victimHero.mCurrentFightAttributes.damcutr) + countryHurt, 0.01)
valueOfNormalHurt = valueOfOrgHurt * locMathMax(1 + (attackHero.mCurrentFightAttributes.damaddr - victimHero.mCurrentFightAttributes.damcutr) + countryHurt, 0.15)
if atkPct > 0 then
    valueOfNormalHurt = valueOfNormalHurt * (1 + atkPct / 100)
end
end

if attackType == 1 then
    --治疗
    --因治疗时判断正常治疗和暴击治疗的区间有修改，这里强制修改治疗值
    --强制修改后，使治疗时，只可能进入 "正常伤害(普通攻击)"和"暴击" 其中之一
    --暴击值直接取攻击者的暴击值
    --修改后，暴击值valueOfCri的含义举例：10：10％的概率暴击 100:100%的概率暴击 0:0%的概率暴击(不会暴击)
    valueOfCri = locMathMin(locMathMax(attackHero:getCRI(), 0), 85)
    valueOfDod = 0
    valueOfBlo = 0
end

if rand >= (valueOfDod + valueOfCri + valueOfBlo) then
    --正常伤害(普通攻击)
    if attackType == 1 then
        --治疗
        effectType = FightRetData_EffectType.eEffectTreatment --正常治疗
        valueRet = locMathCeil(valueOfNormalTreatment)
    else
    --攻击
    effectType = FightRetData_EffectType.eEffectNormalAttack
    valueRet = locMathCeil(valueOfNormalHurt)
end
elseif rand >= (valueOfDod + valueOfCri) then
--格挡
if attackType == 1 then
    --治疗
    effectType = FightRetData_EffectType.eEffectTreatment --正常治疗
    valueRet = locMathCeil(valueOfNormalTreatment)
else
--攻击
effectType = FightRetData_EffectType.eEffectBlock
valueRet = locMathMax(locMathCeil(valueOfNormalHurt * 0.5), 1) --最小伤害1
end
elseif rand >= valueOfDod then
--暴击
if attackType == 1 then
    --治疗
    effectType = FightRetData_EffectType.eEffectCritTreatment --暴击治疗
    valueRet = locMathMax(locMathCeil(valueOfNormalTreatment * 1.5), 1)
else
--攻击
effectType = FightRetData_EffectType.eEffectCrit
valueRet = locMathMax(locMathCeil(valueOfNormalHurt * (1.5 + (attackHero:getCRID() - victimHero:getTEND()) / 100)), 1) --最小伤害1
end
else --闪避
if attackType == 1 then
    --治疗
    effectType = FightRetData_EffectType.eEffectTreatment --正常治疗
    valueRet = locMathCeil(valueOfNormalTreatment)
else
--攻击
effectType = FightRetData_EffectType.eEffectDodge
valueRet = 0
end
end

--这里对攻击非闪避的情况进行处理(攻击的返回值为负值，在下面取负)
if (effectType ~= FightRetData_EffectType.eEffectDodge) and (attackType ~= 1) then
    --攻击并且非闪避(闪避不受此公式影响)
    valueRet = -1 * locMathMax(valueRet + (attackHero.mCurrentFightAttributes.damadd - victimHero.mCurrentFightAttributes.damcut), 1)
end

return effectType, valueRet
end


--- 返回
--
return FightExpression
