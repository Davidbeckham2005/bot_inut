--[[
--    文件名：LMMath.AryConversion
--    描述：进制转换
--    创建人：饶建华
--    创建时间：2014-04-11 17:18
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local AryConversion = {}


local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测

local locStringFormat = string.format

--- 将指定进制数转换为十进制
-- @param data 需要转换的数据字符串
-- @param xAry 需要转换的数据进制数(2 ~ 36)
-- 成功则返回十进制字符串;否则返回nil
function AryConversion:toDecimal(data, xAry)
    --参数检测
    if not mTypeDetect:isType(data, "string") then
        return nil
    end
    if not mTypeDetect:isInteger(xAry, 2, 36) then
        return nil
    end

    return tonumber(data, xAry)
end

--- 十进制转十六进制
-- @param data 需要转换的数字
-- @param format 格式化字符串(可选)
-- 成功则返回十六进制字符串;否则返回nil
function AryConversion:DecimalToHex(data, format)
    --参数检测
    if not mTypeDetect:isType(data, "number") then
        return nil
    end
    if not mTypeDetect:isType(format, {"nil", "string"}) then
        return nil
    end

    if format then
        --自定义格式
        return locStringFormat(format, data)
    else
    --默认格式
    return locStringFormat("%x", data)
end
end

--- 十进制转八进制
-- @param data 需要转换的数字
-- @param format 格式化字符串(可选)
-- 成功则返回十六进制字符串;否则返回nil
function AryConversion:DecimalToOctal(data, format)
    --参数检测
    if not mTypeDetect:isType(data, "number") then
        return nil
    end
    if not mTypeDetect:isType(format, {"nil", "string"}) then
        return nil
    end

    if format then
        --自定义格式
        return locStringFormat(format, data)
    else
    --默认格式
    return locStringFormat("%o", data)
end
end


--- 返回
--
return AryConversion
