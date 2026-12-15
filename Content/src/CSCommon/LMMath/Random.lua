--[[
--    文件名：LMMath.Random
--    描述：随机数创建(服务端接口)
--    创建人：饶建华
--    创建时间：2014-03-31 17:58
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local Random = {}

--[[
-- 服务端产生一个随机值作为 BattleCalc:init函数的randomKey参数;并传到客户端(客户端的此函数参数也需要使用此值)
-- 服务端用法：
--  local mRandom = require("CSCommon.LMMath.Random")
--  local randomKey = mRandom.getRandom(0, 1e9 - 1) --此值即可使用4字节来保存传输
--]]

--类型检测
local mTypeDetect = require("CSCommon.LMType.TypeDetect")

local locOsClock = os.clock
local locOsTime = os.time
local locMathRandomseed = math.randomseed
local locMathRandom = math.random

--- 初始化随机数种子(使用随机数之前要先设置随机数种子)
-- @param seed 随机数种子(可选)
--
function Random:init(seed)
    self.mSeed = locOsClock() * 1e6

    if mTypeDetect:isType(seed, "number") then
        --存在随机数种子并且有效
        locMathRandomseed(seed)
    else
    --使用当前时间做为随机数种子
    locMathRandomseed(locOsTime() + locOsClock() * 1e6)
end
end

--- 获取随机值(可指定范围;参数及返回值如math.random)
-- @param ... 参数(可选)
-- 返回产生的随机数;参数异常返回nil
function Random:getRandom(...)
    --若未设置过随机数种子，则自动设置
    if not self.mSeed then
        self:init()
    end

    --重新初始化随机数种子
    self.mSeed = self.mSeed + 1
    self:init(locMathRandom(1, 1e8) + self.mSeed)

    --参数检查
    local argCount = select("#", ...)
    if not mTypeDetect:isInteger(argCount, 0, 2) then
        return nil --参数个数检查
    end
    local num = select(1, ...)
    if not mTypeDetect:isType(num, {"nil", "number"}) then
        return nil --参数类型检查
    end
    local num = select(2, ...)
    if not mTypeDetect:isType(num, {"nil", "number"}) then
        return nil --参数类型检查
    end

    return locMathRandom(...)
end

--- 产生指定个数的随机数
-- @param count 需要产生的随机数个数
-- @param ... 产生随机数参数(可选)
-- 返回产生的随机数数组;参数异常返回nil
function Random:getRandomArray(count, ...)
    if not mTypeDetect:isInteger(count, 1) then
        return nil
    end

    local randArray = {}

    --产生指定个数随机数
    for i = 1, count do
        randArray[i] = self:getRandom(...)
    end

    if #randArray == 0 then
        return nil --获取随机数失败
    end

    return randArray
end


--- 返回
--
return Random
