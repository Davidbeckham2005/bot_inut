--[[
--    文件名：LMType.TypeDetect
--    描述：类型检测
--    创建人：饶建华
--    创建时间：2014-03-28 10:05
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local TypeDetect = {}

local locMathAbs = math.abs

--- 检测数据是否为指定的类型（或是否为指定的多种类型中的一种）
-- types可能的类型值{"nil","number","string","boolean","table","function","thread","userdata"}
-- @param data 需要检测的数据
-- @param types 指定类型（string[一种类型]或table[多种类型]）
-- 若为指定的类型则返回true;若types类型不符，则返回nil;否则返回false
function TypeDetect:isType(data, types)
    --检测types类型，不符合则返回nil
    if not ((type(types) == "string") or (type(types) == "table")) then
        return nil
    end

    if type(types) == "string" then
        --string类型
        return (type(data) == types)
    else
    --table类型
    for _, v in pairs(types) do
        if type(v) ~= "string" then
            return nil
        end
        if type(data) == v then
            return true
        end
    end

    --未指定的类型
    return false
end
end

--- 检测数据是否为整数(或指定范围内的整数)[注意：受精度影响，极小浮点值可能会被认为是整数]
-- @param data 需要检测的数据
-- @param min 最小整数(可选)
-- @param max 最大整数(可选)
-- 若为整数(或指定范围内的整数)则返回true;若可选参数错误则返回nil;否则返回false
function TypeDetect:isInteger(data, min, max)
    if not data then
        return false
    end

    --检测min max有效性
    if min and not self:isInteger(min) then
        return nil --递归检测min是否为整数
    end
    if max and not self:isInteger(max) then
        return nil --递归检测max是否为整数
    end
    if min and max and (min > max) then
        return nil
    end

    --检测data是否为整数
    if type(data) ~= "number" then
        return false --非number型
    end
    if data % 1 ~= 0 then
        return false --非整数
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

--- 检测数据的绝对值是否为整数(或指定范围内的整数)[注意：受精度影响，极小浮点值可能会被认为是整数]
-- @param data 需要检测的数据
-- @param min 最小整数(可选)
-- @param max 最大整数(可选)
-- 若为整数(或指定范围内的整数)则返回true;若可选参数错误则返回nil;否则返回false
function TypeDetect:isAbsInteger(data, min, max)
    if not data then
        return false
    end
    if not self:isType(data, "number") then
        return nil
    end

    return self:isInteger(locMathAbs(data), min, max)
end


--- 返回
--
return TypeDetect
