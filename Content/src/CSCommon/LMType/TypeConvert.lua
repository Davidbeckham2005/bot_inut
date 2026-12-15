--[[
--    文件名：LMType.TypeConvert
--    描述：Lua类型转换
--    创建人：饶建华
--    创建时间：2014-07-11 16:28
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local TypeConvert = {}

local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测

local locStringGmatch = string.gmatch

--- 将使用逗号分隔的数字字符串转换为存储数字的table(当数字为0时，忽略)
-- @param numsString 用逗号分隔的不定个数数字的字符串
-- @param removeRepeate 是否去掉重复数据
-- @param ignoreZero 是否忽略0(默认不忽略)
-- 返回转换后的table
function TypeConvert:stringWithCommaToNumberTable(numsString, removeRepeate, ignoreZero)
    local numsTable = {}
    if not mTypeDetect:isType(numsString, "string") then
        return numsTable
    end

    --- 检测数字n是否已存在于t表中
    -- @param t 存储n集合的table
    -- @param n number型，被检测者
    function checkRepeate(t, n)
        local bRepeate = false

        for _, v in ipairs(t) do
            if v == n then
                bRepeate = true --已存在
                break
            end
        end

        return bRepeate
    end

    for buff in locStringGmatch(numsString, "[0-9]+") do
        local numBuff = tonumber(buff)
        if (not ignoreZero) or (numBuff ~= 0) then
            --允许加入0，或者非0
            if (not removeRepeate) or (not checkRepeate(numsTable, numBuff)) then
                --不需要去重复 或者 去重复的情况下，非重复
                numsTable[#numsTable + 1] = numBuff
            end
        end
    end

    return numsTable
end


--- 返回
--
return TypeConvert
