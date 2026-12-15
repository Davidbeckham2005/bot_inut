--[[
--    文件名：LMMath.Bit
--    描述：位操作
--    创建人：饶建华
--    创建时间：2014-03-26 17:48
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local Bit = {}


--类型检测
local mTypeDetect = require("CSCommon.LMType.TypeDetect")

Bit.MAX_VALID_NUMBER = (1e14 - 1) --能处理的最大10进制数

local locStringSub = string.sub
local locTableConcat = table.concat
local locTableInsert = table.insert
local locTableRemove = table.remove
local locMathHuge = math.huge


--- string型的bit转为table
-- @param bitString string型的bit
-- 若成功则返回table，否则返回nil
function Bit:bitStringToTable(bitString)
    --类型检测
    if not mTypeDetect:isType(bitString, {"table", "string"}) then
        return nil
    end
    if type(bitString) == "table" then
        return bitString --原样返回
    end

    local bitTable = {}

    for i = 1, #bitString do
        bitTable[i] = tonumber(locStringSub(bitString, i, i))
        if not mTypeDetect:isInteger(bitTable[i], 0, 1) then
            return nil
        end
    end

    return bitTable
end

--- table型的bit转为string
-- @param bitTable table型的bit
-- 若成功则返回string，否则返回nil
function Bit:bitTableToString(bitTable)
    --类型检测
    if not mTypeDetect:isType(bitTable, {"table", "string"}) then
        return nil
    end
    if type(bitTable) == "string" then
        return bitTable --原样返回
    end

    for _, v in ipairs(bitTable) do
        if not mTypeDetect:isInteger(v, 0, 1) then
            return nil
        end
    end

    local bitString = locTableConcat(bitTable)

    return bitString
end

--- 检测位流是否有效
-- @param bit 待检测的位流(table或string)
-- 全部有效返回true，否则返回false
function Bit:bitValid(bit)
    bit = self:bitStringToTable(bit)
    if bit == nil then
        return false
    end

    for i, _ in ipairs(bit) do
        if not mTypeDetect:isInteger(bit[i], 0, 1) then
            return false
        end
    end

    return true
end

--- 将两个bit流长度调整到相同长度
-- @param bit1 string或table类型
-- @param bit2 string或table类型
-- 成功则返回两个调整后的bit流，失败返回nil
function Bit:bitLengthAdjust(bit1, bit2)
    bit1 = self:bitStringToTable(bit1)
    bit2 = self:bitStringToTable(bit2)
    if not (bit1 and bit2) then
        return nil
    end

    --位对齐
    if #bit1 > #bit2 then
        --bit1比bit2长，bit2需要补齐
        while #bit1 ~= #bit2 do locTableInsert(bit2, 1, 0) end
        elseif #bit1 < #bit2 then
        --bit2比bit1长，bit1需要补齐
        while #bit1 ~= #bit2 do locTableInsert(bit1, 1, 0) end
        end

        return bit1, bit2
    end

    --- 数字(大于等于0的整数)转为位串(注意：超过14位10进制数后，计算结果受到精度影响而导致结果不准确)
    -- @param integer 需要转换为位串的数字(number型中的0和正整数)
    -- @param forceBitLen 若有此参数，则强制将结果调整为这里指定的位数(若结果超过指定位，则截掉高位;多余高位补0)(number型中的正整数)
    -- 若成功则返回位串，否则返回nil(返回的位串[1]为最高位)
    function Bit:integerToBit(integer, forceBitLen)
        --因受精度影响，数值过大会造成计算误差
        integer = tonumber(integer) --传入的值有可能是其它进制，统一转为10进制
        if not mTypeDetect:isInteger(integer, 0, self.MAX_VALID_NUMBER) then
            return nil
        end

        --检查forceBitLen是否合法，不合法返回nil
        if forceBitLen and (not mTypeDetect:isInteger(forceBitLen, 1)) then
            return nil --检测是否为number型
        end

        local bitLen = 0

        --计算需要多少位才能存储转换后的位串
        for i = 1, locMathHuge do
            bitLen = i
            if integer < 2 ^ bitLen then
                break
            end
        end

        --数字转为位
        local bit = {}

        for i = 1, bitLen do
            if integer >= 2 ^ (bitLen - i) then
                bit[i] = 1
                integer = integer - 2 ^ (bitLen - i)
            else
            bit[i] = 0
        end
    end

    if forceBitLen then
        if #bit ~= forceBitLen then
            --位数不合适，需要调整
            if #bit > forceBitLen then
                --实际结果位过长，截掉高位
                while #bit ~= forceBitLen do locTableRemove(bit, 1) end
                else
                --实际结果位过短，高位补0
                while #bit ~= forceBitLen do locTableInsert(bit, 1, 0) end
                end
            end
        end

        return bit
    end

    --- 位串转为数字
    -- @param bit 需要转换为数字的位串(table型或string型)
    -- 若成功则返回数字，否则返回nil
    function Bit:bitToInteger(bit)
        --string型转为table型
        bit = self:bitStringToTable(bit)
        if bit == nil then
            return nil
        end

        if not self:bitValid(bit) then
            return nil --无效bit流
        end

        --计算返回值
        local integer = 0

        for i = 1, #bit do
            if bit[i] == 1 then
                integer = integer + 2 ^ (#bit - i)
            end
        end

        return integer
    end

    --- 位and运算
    -- @param bit1 第一个bit串(table或string型)
    -- @param bit2 第二个bit串(table或string型)
    -- 若成功则返回and后的bit结果(table)，否则返回nil
    function Bit:bitAnd(bit1, bit2)
        --位对齐
        bit1, bit2 = self:bitLengthAdjust(bit1, bit2)
        if not (self:bitValid(bit1) and self:bitValid(bit2)) then
            return nil --无效bit流
        end

        --计算返回值
        local bit = {}

        for i = 1, #bit1 do
            if (bit1[i] == 1) and (bit2[i] == 1) then
                bit[i] = 1
            else
            bit[i] = 0
        end
    end

    return bit
end

--- 位or运算
-- @param bit1 第一个bit串(table或string型)
-- @param bit2 第二个bit串(table或string型)
-- 若成功则返回or后的bit结果(table)，否则返回nil
function Bit:bitOr(bit1, bit2)
    --位对齐
    bit1, bit2 = self:bitLengthAdjust(bit1, bit2)
    if not (self:bitValid(bit1) and self:bitValid(bit2)) then
        return nil --无效bit流
    end

    --计算返回值
    local bit = {}

    for i = 1, #bit1 do
        if (bit1[i] == 1) or (bit2[i] == 1) then
            bit[i] = 1
        else
        bit[i] = 0
    end
end

return bit
end

--- 位xor运算
-- @param bit1 第一个bit串(table或string型)
-- @param bit2 第二个bit串(table或string型)
-- 若成功则返回xor后的bit结果(table)，否则返回nil
function Bit:bitXor(bit1, bit2)
    --位对齐
    bit1, bit2 = self:bitLengthAdjust(bit1, bit2)
    if not (self:bitValid(bit1) and self:bitValid(bit2)) then
        return nil --无效bit流
    end

    --计算返回值
    local bit = {}

    for i = 1, #bit1 do
        if bit1[i] ~= bit2[i] then
            bit[i] = 1
        else
        bit[i] = 0
    end
end

return bit
end

--- 将bit循环左移disp位
-- @param bit 待循环左移的位(table或string型)
-- @param disp 循环左移位数(number型)
-- 若成功则返回结果，否则返回nil
function Bit:lrotate(bit, disp)
    disp = tonumber(disp) --传入的值有可能是其它进制，统一转为10进制
    if not self:bitValid(bit) then
        return nil --无效bit流
    end

    if not mTypeDetect:isInteger(disp) then
        return nil --参数类型错误
    end

    bit = self:bitStringToTable(bit)
    disp = disp % 32 --bit32.lrotate(number, disp) == bit32.lrotate(number, disp % 32)

    if disp > 0 then
        for i = 1, disp do
            locTableInsert(bit, locTableRemove(bit, 1))
        end
    end

    return bit
end

--- 将bit循环右移disp位
-- @param bit 待循环右移的位(table或string型)
-- @param disp 循环右移位数(number型)
-- 若成功则返回结果，否则返回nil
function Bit:rrotate(bit, disp)
    disp = tonumber(disp) --传入的值有可能是其它进制，统一转为10进制
    if not mTypeDetect:isInteger(disp) then
        return nil --参数类型错误
    end

    disp = disp % 32 --bit32.lrotate(number, disp) == bit32.lrotate(number, disp % 32)
    disp = 32 - disp --比如循环左移8位，等价于循环右移24位

    return self:lrotate(bit, disp)
end


--- 返回
--
return Bit
