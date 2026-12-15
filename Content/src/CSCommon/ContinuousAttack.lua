--[[
--    文件名：ContinuousAttack
--    描述：连续攻击相关操作
--    创建人：饶建华
--    创建时间：2014-11-07 15:12
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local ContinuousAttack = {}

require("CSCommon.NewObject") --将各种类实例化出实体

local locTableInsert = table.insert
local locTableRemove = table.remove

--连续攻击数据结构(某些特殊BUFF需要在一定条件下执行连续攻击行为)
local ContinuousAttack_AttackInfo = {
attackHero = nil, --连续攻击者
targetBitmapIndex = nil, --连续攻击的目标位图序列
isUseSkill = nil, --指示是否使用技能攻击
attackType = nil, --指示攻击类型ID
attackScale = nil, --伤害比率(计算出来的最终伤害值乘以此比率，得到最终伤害值)
buffTypeExcludeTable = nil, --BUFF类型排除表(可能为多个条件;只要其中一个不满足，则返回false)
buffID = nil, --BuffID
dontAddRP = nil, --普攻不加怒气
}

--- 获取mContinuousAttacks中的第一条数据，并从此表中删除此数据
-- @param battleCalc 战役计算模块
-- 若存在数据，则返回第一条;否则返回nil
function ContinuousAttack:getFirstAttackInfo(battleCalc)
    if #battleCalc.mContinuousAttacks > 0 then
        local continuousAttack = battleCalc.mContinuousAttacks[1]

        locTableRemove(battleCalc.mContinuousAttacks, 1)

        return continuousAttack
    end

    --没有数据
    return nil
end

--- 新建一个ContinuousAttack_AttackInfo结构
-- 返回背反创建的ContinuousAttack_AttackInfo结构
function ContinuousAttack:newAttackInfo()
    return newObject(ContinuousAttack_AttackInfo)
end

--- 将ContinuousAttack_AttackInfo结构数据加入mContinuousAttacks表末端
-- @param battleCalc 战役计算模块
-- @param continuousAttack 连续攻击数据(ContinuousAttack_AttackInfo结构)
function ContinuousAttack:insertAttackInfo(battleCalc, continuousAttack)
    locTableInsert(battleCalc.mContinuousAttacks, continuousAttack)
end


--- 返回
--
return ContinuousAttack
