--[[
--    文件名：Target
--    描述：目标选择表
--    创建人：饶建华
--    创建时间：2014-04-10 15:24
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

require("CSCommon.FightEnum") --各种战斗相关枚举
local mTargetModeType = require("CSCommon.TargetModeType") --目标模式类型定义
local mTargetFunction = require("CSCommon.TargetFunction") --目标处理函数

-- 目标模式类型定义与目标处理函数对应表(通过函数可获取目标)
local Target = {
[mTargetModeType.eSelf] = mTargetFunction.targetSelf, --自身
[mTargetModeType.eSingleFront] = mTargetFunction.targetSingleFront, --单前
[mTargetModeType.eSingleBack] = mTargetFunction.targetSingleBack, --单后
[mTargetModeType.eRowFront] = mTargetFunction.targetRowFront, --前排
[mTargetModeType.eRowBack] = mTargetFunction.targetRowBack, --后排
[mTargetModeType.eOneColumn] = mTargetFunction.targetOneColumn, --竖排
[mTargetModeType.eRandom] = mTargetFunction.targetRandom, --随机(此函数多一个randCount参数，以指定随机英雄的个数)
[mTargetModeType.eAll] = mTargetFunction.targetAll, --全体
[mTargetModeType.eHPMax] = mTargetFunction.targetHPMax, --生命最高
[mTargetModeType.eHPMin] = mTargetFunction.targetHPMin, --生命最低
[mTargetModeType.eRPMax] = mTargetFunction.targetRPMax, --怒气最高
[mTargetModeType.eRPMin] = mTargetFunction.targetRPMin, --怒气最低
[mTargetModeType.eHPLossMax] = mTargetFunction.targetHPLossMax, --损血最多
[mTargetModeType.eFightingForceMax] = mTargetFunction.targetFightingForceMax, --战力最高
[mTargetModeType.eSputteringRange] = mTargetFunction.targetSputteringRange, --溅射范围
[mTargetModeType.eDesignatedHero] = mTargetFunction.targetDesignatedHero, --指定目标
}

-- 目标选择枚举值[策划枚举] 与 目标模式枚举值[自定义枚举] 对照表(实验表明：直接访问表，比执行多个if..elseif..elseif..end效率更高)
local targetEnumToTargetModeTypeTable = {
[FightEnum_Target.eSingleFront] = mTargetModeType.eSingleFront, --单前
[FightEnum_Target.eSingleBack] = mTargetModeType.eSingleBack, --单后
[FightEnum_Target.eRowFront] = mTargetModeType.eRowFront, --前排
[FightEnum_Target.eRowBack] = mTargetModeType.eRowBack, --后排
[FightEnum_Target.eOneColumn] = mTargetModeType.eOneColumn, --竖排
[FightEnum_Target.eAll] = mTargetModeType.eAll, --全体
[FightEnum_Target.eRandom] = mTargetModeType.eRandom, --随机
[FightEnum_Target.eHPMax] = mTargetModeType.eHPMax, --生命最高
[FightEnum_Target.eHPMin] = mTargetModeType.eHPMin, --生命最低
[FightEnum_Target.eRPMax] = mTargetModeType.eRPMax, --怒气最高
[FightEnum_Target.eRPMin] = mTargetModeType.eRPMin, --怒气最低
[FightEnum_Target.eHPLossMax] = mTargetModeType.eHPLossMax, --损血最多
[FightEnum_Target.eFightingForceMax] = mTargetModeType.eFightingForceMax, --战力最高
[FightEnum_Target.eSputteringRange] = mTargetModeType.eSputteringRange, --溅射范围
[FightEnum_Target.eDesignatedHero] = mTargetModeType.eDesignatedHero, --指定目标
}

-- 目标选择时，需要带数量的目标模式类型表
local haveNumberTargetModeTypeTable = {
[mTargetModeType.eRandom] = true, --随机
[mTargetModeType.eHPMax] = true, --生命最高
[mTargetModeType.eHPMin] = true, --生命最低
[mTargetModeType.eRPMax] = true, --怒气最高
[mTargetModeType.eRPMin] = true, --怒气最低
[mTargetModeType.eHPLossMax] = true, --损血最多
[mTargetModeType.eFightingForceMax] = true, --战力最高
}

--- 选择攻击目标(根据目标模式枚举值[自定义枚举])
-- @param attackHero 攻击者英雄
-- @param battleCalc 战役计算模块
-- @param targetModeType 目标模式枚举值[自定义枚举]
-- @param reverseTarget 目标阵营是否逆转
-- @param targetNumber 目标选择个数(某些目标选择需要用到此值)
-- @param buffModelInfo BUFF数据(只有在选择BUFF目标时，才有此数据)
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列(只有在选择BUFF目标时，才有此数据)
-- 返回已选择的目标英雄位图索引序列
function Target:targetSelect(attackHero, battleCalc, targetModeType, reverseTarget, targetNumber, buffModelInfo, attackTargetBitmapIndex)
    local targetBitmapIndex = {}

    if targetModeType == nil then
        return targetBitmapIndex
    end

    --单独处理参数不一致的类型;剩余类型都统一处理
    if targetModeType == mTargetModeType.eSelf then
        --自身
        targetBitmapIndex = Target[targetModeType](attackHero:getSlotID(), battleCalc.mBattleMatrix)
    elseif targetModeType == mTargetModeType.eSputteringRange then
    --溅射范围
    --需要传入被物理攻击的目标
    targetBitmapIndex = Target[targetModeType](attackHero:getSlotID(), battleCalc.mBattleMatrix, attackTargetBitmapIndex)
elseif targetModeType == mTargetModeType.eDesignatedHero then
--指定目标[选择指定英雄模型ID的英雄]
--需要传入英雄模型ID参数(buffModelInfo.refValue 直接作为英雄模型ID使用，不需要除以10000)
targetBitmapIndex = Target[targetModeType](attackHero:getSlotID(), battleCalc.mBattleMatrix, reverseTarget, buffModelInfo.refValue)
elseif haveNumberTargetModeTypeTable[targetModeType] then
--带数量的目标选择
targetBitmapIndex = Target[targetModeType](attackHero:getSlotID(), battleCalc.mBattleMatrix, reverseTarget, targetNumber)
else
--其它(调用参数都一致)
targetBitmapIndex = Target[targetModeType](attackHero:getSlotID(), battleCalc.mBattleMatrix, reverseTarget)
end

return targetBitmapIndex
end

--- 将目标选择枚举值[策划枚举]转换为目标模式枚举值[自定义枚举]
-- @param targetEnum 目标选择枚举值[策划枚举]
-- 返回目标模式枚举值[自定义枚举]
function Target:targetEnumToTargetModeType(targetEnum)
    return targetEnumToTargetModeTypeTable[targetEnum]
end

--- 选择攻击目标(根据目标选择枚举值[策划枚举])
-- @param attackHero 攻击者英雄
-- @param battleCalc 战役计算模块
-- @param targetEnum 目标选择枚举值[策划枚举]
-- @param reverseTarget 目标阵营是否逆转
-- @param targetNumber 目标选择个数(某些目标选择需要用到此值)
-- @param buffModelInfo BUFF数据(只有在选择BUFF目标时，才有此数据)
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列(只有在选择BUFF目标时，才有此数据)
-- 返回已选择的目标英雄位图索引序列
function Target:targetSelectByTargetEnum(attackHero, battleCalc, targetEnum, reverseTarget, targetNumber, buffModelInfo, attackTargetBitmapIndex)
    local targetModeType = self:targetEnumToTargetModeType(targetEnum)

    return self:targetSelect(attackHero, battleCalc, targetModeType, reverseTarget, targetNumber, buffModelInfo, attackTargetBitmapIndex)
end


--- 返回
--
return Target
