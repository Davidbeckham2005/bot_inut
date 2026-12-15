--[[
--    文件名：AttackModelOperator
--    描述：攻击模型相关操作
--    创建人：饶建华
--    创建时间：2014-11-05 10:20
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local AttackModelOperator = {}

require("CSCommon.LMOperation.PrintCtrl") --打印信息控制
require("Config.AttackModel") --攻击模型表

local locMathHuge = math.huge
local locAttackModel = AttackModel

--- 使用技能所需要的怒气值
-- @param skillID 技能ID
-- 返回使用技能所需要的怒气值
function AttackModelOperator:skillNeedRP(skillID)
    if locAttackModel.items[skillID] and locAttackModel.items[skillID].useRP then
        return locAttackModel.items[skillID].useRP
    end

    PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "技能ID：" .. skillID .. " 配置表中未找到所需要的怒气值！")

    --返回一个极大值(即不允许使用该技能)
    return locMathHuge
end

--- 获取技能信息
-- @param skillID 技能ID
-- 返回技能信息;若技能不存在，则返回nil
function AttackModelOperator:getSkillInfoFromSkillID(skillID)
    --在AttackModel表中查找对应攻击ID的属性
    local skillInfo = locAttackModel.items[skillID]
    if not skillInfo then
        --此技能属性不存在
        PrintCtrl_PrintData(PrintCtrl_OutputCtrlLevel.eOutputError, "AttackModel表中未找到 skillID: " .. skillID)
    end

    return skillInfo
end


--- 返回
--
return AttackModelOperator
