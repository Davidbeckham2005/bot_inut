--[[
--    文件名：LMMath.FloatCalc
--    描述：浮点精度相关计算(主要是解决因浮点计算精度容易引起的常规问题)
--    创建人：饶建华
--    创建时间：2014-06-24 18:08
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local FloatCalc = {}

local locMathAbs = math.abs

FloatCalc.MIN_FLOAT_VALUE = 1e-8 --最小浮点值(用于检测并修正因计算精度而引起的问题)

--- 检测数是否为0(忽略计算精度的情况下)
-- @param float
-- 若为0则返回true;否则返回false
function FloatCalc:isZero(float)
    if locMathAbs(float) < self.MIN_FLOAT_VALUE then
        return true
    end

    return false
end

--- 检测两个数是否相等(忽略计算精度的情况下)
-- @param float1
-- @param float2
-- 若两数相等返回true;否则返回false
function FloatCalc:equal(float1, float2)
    if locMathAbs(float1 - float2) < self.MIN_FLOAT_VALUE then
        return true
    end

    return false
end


--- 返回
--
return FloatCalc
