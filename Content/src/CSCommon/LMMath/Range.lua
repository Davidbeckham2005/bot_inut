--[[
--    文件名：LMMath.Range
--    描述：数字型范围检测和处理
--    创建人：饶建华
--    创建时间：2014-03-31 14:59
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local Range = {}


--类型检测
local mTypeDetect = require("CSCommon.LMType.TypeDetect")

local locMathMax = math.max
local locMathMin = math.min

-------------------------------------------------------
-- number型操作

--- 检测数据在指定范围内
-- @param data 需要检测的数据
-- @param min 最小数(可选)
-- @param max 最大数(可选)
-- 若为指定范围内的数则返回true;否则返回false;参数问题返回nil
function Range:isRange(data, min, max)
    --参数类型检查
    if not mTypeDetect:isType(data, "number") then
        return nil
    end
    if not mTypeDetect:isType(min, { "nil", "number" }) then
        return nil
    end
    if not mTypeDetect:isType(max, { "nil", "number" }) then
        return nil
    end

    if min and max and (min > max) then
        return nil --min与max参数范围不正确
    end

    if min and data < min then
        return false --小于指定的最小值
    end
    if max and data > max then
        return false --大于指定的最大值
    end

    --符合条件
    return true
end

--- 在指定最大值范围内相加(若结果超过最大值，则调整为最大值)
-- @param data 原始数据
-- @param addValue 增量数据
-- @param max 允许的最大值(可选)
-- 参数问题返回nil;否则返回结果
function Range:addRange(data, addValue, max)
    --参数类型检查
    if not mTypeDetect:isType(data, "number") then
        return nil
    end
    if not mTypeDetect:isType(addValue, "number") then
        return nil
    end
    if not mTypeDetect:isType(max, { "nil", "number" }) then
        return nil
    end

    data = data + addValue
    if max then
        data = locMathMin(data, max) --如果超过最大值，调整为最大值
    end

    return data
end

--- 在指定最小值范围内相减(若结果小于最小值，则调整为最小值)
-- @param data 原始数据
-- @param subValue 减量数据
-- @param min 允许的最小值(可选)
-- 参数问题返回nil;否则返回结果
function Range:subRange(data, subValue, min)
    --参数类型检查
    if not mTypeDetect:isType(data, "number") then
        return nil
    end
    if not mTypeDetect:isType(subValue, "number") then
        return nil
    end
    if not mTypeDetect:isType(min, { "nil", "number" }) then
        return nil
    end

    data = data - subValue
    if min then
        data = locMathMax(data, min) --如果小于最小值，调整为最小值
    end

    return data
end

-------------------------------------------------------
-- 整数操作

--- 检测数据是否为整数(或指定范围内的整数)[注意：受精度影响，极小浮点值可能会被认为是整数]
-- @param data 需要检测的数据
-- @param min 最小整数(可选)
-- @param max 最大整数(可选)
-- 若为整数(或指定范围内的整数)则返回true;否则返回false;参数问题返回nil
function Range:isIntegerRange(data, min, max)
    return mTypeDetect:isInteger(data, min, max)
end

--- 返回
--
return Range
