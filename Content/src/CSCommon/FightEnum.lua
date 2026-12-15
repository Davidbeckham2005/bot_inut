--[[
--    文件名：FightEnum
--    描述：各种战斗相关枚举
--    创建人：饶建华
--    创建时间：2014-06-26 20:57
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

require("Config.Enums") --各类配置表
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作

local locStringSub = string.sub
local locStringLower = string.lower

--目标阵营
FightEnum_TargetCamp = {
    eTarget = 0, --目标(攻击的默认目标)
    eSelfCamp = 1, --我方
    eOtherCamp = 2, --敌方
    eSelf = 3, --自身
}

--目标枚举
FightEnum_Target = {
    eNone = 0, --无(默认)
    eSingleFront = 1, --单体
    eSingleBack = 2, --后排单体
    eRowFront = 3, --横排
    eRowBack = 4, --后排
    eOneColumn = 5, --直线
    eAll = 6, --全体
    eRandom = 7, --随机
    eHPMax = 8, --生命最高
    eHPMin = 9, --生命最低
    eRPMax = 10, --怒气最高
    eRPMin = 11, --怒气最低
    eHPLossMax = 12, --损血最多
    eFightingForceMax = 13, --战力最高
    eSputteringRange = 14, --溅射范围
    eDesignatedHero = 15, --指定目标
}

--BUFF类型
FightEnum_BuffType = {
    eLossAddition = 0, --损失加成
    eSacrificeAddition = 1, --牺牲加成
    eInstantaneousChange = 2, --瞬时改变
    eStateTrigger = 3, --状态触发
    eComparisonAttribute = 4, --属性比较
    eSpecial = 5, --特殊
    eAdditional = 6, --附加
    eTransformation = 7, --转化
    eSteal = 8, --偷取
    eSelfStateTrigger = 9, --自身状态触发
    eComparisonAliveHeroCount = 10, --双方存活人数比较触发
}

--触发条件枚举1
FightEnum_TriggerCondition1 = {
    eFixed = 0, --固定
    eAttack = 1, --攻击
    eNormalAttack = 2, --普攻
    eSkillAttack = 3, --技攻
    eAttacked = 4, --被攻击
    eNormalAttacked = 5, --被普攻
    eSkillAttacked = 6, --被技攻
    eStartFighting = 7, --开场触发
    eBeTreated = 8, --被治疗
}

--触发条件枚举2
FightEnum_TriggerCondition2 = {
    eNone = 0, --无
    eBeforeCalculation = 1, --计算前
    eAfterCrit = 2, --暴击后
    eAfterDodge = 3, --闪避后
    eAfterBlock = 4, --格挡后
    eAfterCalculation = 5, --计算后
}

--提升值类型
FightEnum_AddType = {
    eNone = 0, --无
    eNumerical = 1, --数值
    eTotalRatio = 2, --总值比率%
    eCurrentRatio = 3, --当前值比率%
    eFightHeroAttackRatio = 4, --施放者攻击比%
    eDesignatedHeroAttackRatio = 5, --指定者攻击比%
    eFightHeroDefenseRatio = 6, --施放者防御比%
    eFightHeroHpRatio = 7, --施放者总血量比%
}

--参照条件
FightEnum_RefCondition = {
    eNone = 0, --无
    eGreaterEqual = 1, --大于等于(>=)
    eGreater = 2, --大于(>)
    eEqual = 3, --等于(=)
    eLess = 4, --小于(<)
    eLessEqual = 5, --小于等于(<=)
}

--战斗属性
FightEnum_FightAttr = {}
local locFightEnum_FightAttr = FightEnum_FightAttr
--动态生成战斗属性表
for k, v in pairs(Fightattr) do
    --将key处理一下
    local key = locStringSub(k, 2) --去掉e
    key = locStringLower(key) --转为全小写
    locFightEnum_FightAttr[key] = v --制作新的战斗属性表
end

--生成FightEnum_FightAttr(战斗属性)反转表
FightEnum_reverseFightAttr = mTable:createReverseTable(locFightEnum_FightAttr)