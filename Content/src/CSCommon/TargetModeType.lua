--[[
--    文件名：TargetModeType
--    描述：目标模式类型定义
--    创建人：饶建华
--    创建时间：2014-04-04 16:08
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

-- 目标模式类型定义
local TargetModeType =
{
eSelf = 1, --自身
eSingleFront = 2, --单前
eSingleBack = 3, --单后
eRowFront = 4, --前排
eRowBack = 5, --后排
eOneColumn = 6, --竖排
eRandom = 7, --随机
eAll = 8, --全体
eHPMax = 9, --生命最高
eHPMin = 10, --生命最低
eRPMax = 11, --怒气最高
eRPMin = 12, --怒气最低
eHPLossMax = 13, --损血最多
eFightingForceMax = 14, --战力最高
eSputteringRange = 15, --溅射范围
eDesignatedHero = 16, --指定目标
}


--- 返回
--
return TargetModeType
