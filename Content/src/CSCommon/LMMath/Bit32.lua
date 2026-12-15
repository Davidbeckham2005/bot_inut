--[[
--    文件名：LMMath.Bit32
--    描述：32位位操作(实现部分Lua5.2版本的bit32功能[Lua5.1版本无此功能])
--    创建人：饶建华
--    创建时间：2014-05-13 16:55
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]


local Bit32 = {}

local mBit = require("CSCommon.LMMath.Bit") --位操作
local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测

--- 将任意数值转换为32位范围内的正整数
-- @param number 需要调整的数
-- 返回32位范围内的正整数
function Bit32:_number2Bit32(number)
    return number % 0x100000000
end

--- 两个数进行32位bit运算
-- @param number1
-- @param number2
-- 返回结果;若出错则返回nil
function Bit32:_xor(number1, number2)
    number1 = self:_number2Bit32(number1)
    number2 = self:_number2Bit32(number2)

    local bit1 = mBit:integerToBit(number1, 32)
    local bit2 = mBit:integerToBit(number2, 32)

    local bit = mBit:bitXor(bit1, bit2)
    if bit == nil then
        return nil
    end

    return mBit:bitToInteger(bit)
end

--- 任意个数的xor运算(对外接口)
-- @param ... 大于等于2个整数的参数
-- 返回运算结果;若出错则返回nil
function Bit32.bxor(...)
    local argCount = select("#", ...)
    if not mTypeDetect:isInteger(argCount, 2) then
        return nil --参数个数小于2
    end

    --参数检查
    for i = 1, argCount do
        local num = select(i, ...)
        num = tonumber(num) --传入的值有可能是其它进制，统一转为10进制
        if not mTypeDetect:isInteger(num) then
            return nil --参数非整数
        end
    end

    local num1 = select(1, ...)
    num1 = tonumber(num1) --传入的值有可能是其它进制，统一转为10进制
    local num2 = select(2, ...)
    num2 = tonumber(num2) --传入的值有可能是其它进制，统一转为10进制
    local number = Bit32:_xor(num1, num2)
    if argCount > 2 then
        for i = 3, argCount do
            local num = select(i, ...)
            num = tonumber(num) --传入的值有可能是其它进制，统一转为10进制
            number = Bit32:_xor(number, num)
        end
    end

    return number
end

--- 循环左移disp位(对外接口)
-- @param number 需要左移的数
-- @param disp 左移位数
-- 返回结果;若出错则返回nil
function Bit32.lrotate(number, disp)
    number = tonumber(number) --传入的值有可能是其它进制，统一转为10进制
    disp = tonumber(disp) --传入的值有可能是其它进制，统一转为10进制
    if not mTypeDetect:isInteger(number) then
        return nil --参数类型错误
    end

    number = Bit32:_number2Bit32(number)
    local bit = mBit:integerToBit(number, 32)

    bit = mBit:lrotate(bit, disp)
    if bit == nil then
        return nil
    end

    return mBit:bitToInteger(bit)
end

--- 循环右移disp位(对外接口)
-- @param number 需要右移的数
-- @param disp 右移位数
-- 返回结果;若出错则返回nil
function Bit32.rrotate(number, disp)
    number = tonumber(number) --传入的值有可能是其它进制，统一转为10进制
    disp = tonumber(disp) --传入的值有可能是其它进制，统一转为10进制
    if not mTypeDetect:isInteger(number) then
        return nil --参数类型错误
    end

    number = Bit32:_number2Bit32(number)
    local bit = mBit:integerToBit(number, 32)

    bit = mBit:rrotate(bit, disp)
    if bit == nil then
        return nil
    end

    return mBit:bitToInteger(bit)
end

--- 返回
--
return Bit32
