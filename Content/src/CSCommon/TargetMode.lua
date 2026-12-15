--[[
--    文件名：TargetMode
--    描述：目标模式
--    创建人：饶建华
--    创建时间：2014-04-01 10:26
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local mTargetModeType = require("CSCommon.TargetModeType") --目标模式类型定义
local mTargetModeFunction = require("CSCommon.TargetModeFunction") --目标模式处理函数

-- 目标模式类型定义与目标模式处理函数对应表(通过函数可获取目标位图索引序列表)
local TargetMode = {
[mTargetModeType.eSingleFront] = mTargetModeFunction.targetSingleFront, --单前
[mTargetModeType.eSingleBack] = mTargetModeFunction.targetSingleBack, --单后
[mTargetModeType.eRowFront] = mTargetModeFunction.targetRowFront, --前排
[mTargetModeType.eRowBack] = mTargetModeFunction.targetRowBack, --后排
[mTargetModeType.eOneColumn] = mTargetModeFunction.targetOneColumn, --竖排
[mTargetModeType.eRandom] = mTargetModeFunction.targetAll, --随机(返回全体位图，以供下一步随机选择活着的英雄)
[mTargetModeType.eAll] = mTargetModeFunction.targetAll, --全体
}


--- 返回
--
return TargetMode
