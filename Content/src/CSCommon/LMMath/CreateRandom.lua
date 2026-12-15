--[[
--    文件名：LMMath.CreateRandom
--    描述：产生伪随机数
--    创建人：饶建华
--    创建时间：2014-04-09 16:59
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local CreateRandom = {}

--随机数盒子(60 * 10个伪随机字节)
--[[
-- 产生方式：
-- math.randomseed(os.time()) out="" for i=1, 60 * 10 do out=out .. string.format("%02x", math.random(0,255)) end print(out)
--]]
CreateRandom.mBox = "" ..
--第一批产生的随机数(60 * 10)
"4f4a4d677d13cc2eb2a3bc0e43ff92274a4595736fb803bb3f729a4452e2f0638da5bc601a4e7e458ac2edbf5252e176b037a72d42c8cc07b8a34066" ..
"fd8cce9a66396a700f193620595954b77c67ceeb886813ae27717739e2692b25b066366600f649c2cadc4243a30a4dde351ad4165c9d48856110096a" ..
"ddf62301e04e50272a10f3af481fe1de03ab846c3e913e1b71b241b985c3d61e8a469d47a2f7ba78fb9745f4e708d957e94af466adede85d29a6b370" ..
"7b028530eb9cc9fab91f4adff8f2c4c82b8b465a7cea3fdaf463a527361a821557f621eaf152d883d6ee57b93e20b32770b576d8d8191eb08afabaec" ..
"921982d290142d12247a9d55129677d040ccb19538ec2bbc31cadb53c885a63fe3957686c4e2ee61e6c86a104217e359c2f91085beb4337770763441" ..
"a93987da9f6c033063d14dcaccb2b35c1a0641910f8a776d6101e5ba65171c95bcba4b7426511c2961b817af6abfd65f91989a0b5f0ae861683033dc" ..
"c7ca42da8c6e1d11d4d127619b63377f60f4a073657759ff1ff8526b04dd8a1b8422a9a97e47fafee2eb4f3907614cbc4150c50715ddf66be1936df7" ..
"60d156e543960a9116dde88a04ab397e73e71b9e45e89f98babe39d0b5fba8c69de75ff9091a4945f954e3a9a177d48f3fb2266b04b792a9a6042849" ..
"59be782a588e410859f1906e1bc9855f03e70a79bc8bf26fd5b3f8af2eb672b6d684601b383f3f8f940f936b69a1b837abec4e9ab24bad9ae3a5b260" ..
"f24cc9f97a944a9b9eec42dc8326d5fe8826b2c0c0163d5092593c558c9ddde8814101f2ea92922d57a3e8446c3caeb54e6908744794414b54f84f8e" ..
--第二批产生的随机数(60 * 10)
"1485bf374d7b37296c495840aea2732fee60087b06eafcc5ac731cbbaad5e934bf5c234f89f0d886bdfac30fb08ccd7ba436a75e5edecf7e86be7e7c" ..
"b484fe1219a154f2ffe0392442668e859af308ca69b2a69fcc5f6a795b86b13f06489ab0d03495ea8f36c1fcc25e54b456e87ad172308946495db62a" ..
"4be648f6f76fb4ca133ac5ed90efcb8dd786a6ab7c584d1a20f02eabe8356c8bb60f88ced2cb66f286d1558044d850be049f3225969931cb8a5d7444" ..
"b088002ecdf2f67c571998cba6d2896969df3b98620db068964fb36f5edf20eff1e697ec99e38297f2461eb429cf53ff5535b8705456deaa96e96914" ..
"589eb9d7e9d87d756b5580615f40eb07f5505ba3620f75e0000d2f5dd891252a8f970d68a6f393576496906dd6f327c93451a8343df0196e84316693" ..
"63cb95bc0d2a946fbe5da5855b8d59b5e33cfcc192b1dc5c1f7b4139376c7183779786126fe0adb8266676e91fb4fc8ec087ede7799dacb3fe020e1d" ..
"a9afe5261b498870bfec6939883a84c6d676a28ec1cd0da169a5245c14017f4d2a518bc2435cf6aa4d603b818a1ac20a6a2849292ad9c258281cd97b" ..
"b779f86f1cb520f76ad89c6617d583443db61492904b065cf20ed9efe6b75e71aa62dc5ac15d3954f1f7a7f9426be93d676ef481d322e8980e4c21ac" ..
"07c09c1a86953651c4dfc86058e39b5d1f67b56daa0211071fff16318154f09d2c0d74df07f04c0fef1025348915f01b3bb8f02a8d0bc183f4ee29ac" ..
"81cb4a91d1bd9b2281fd68622d4da0394bc2592145aae7fba2886962a1d26d3d16090e5c0379966e886cc8fbe01e6b800b1cca3376471e1b7ca0065d"



--[[
-- 注意：避免直接使用默认实例，使用时，需要用newObject产生实体;用法如：
-- local mCreateRandom = newObject(CreateRandom)
--]]

if bit32 == nil then
    --Lua版本不支持bit32运算，需要自己提供(自己实现了部分功能)
    bit32 = require("CSCommon.LMMath.Bit32")
end

--local mMd5 = require("CSCommon.LMMath.Md5") --md5算法
local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测
local mAryConversion = require("CSCommon.LMMath.AryConversion") --进制转换

local locStringSub = string.sub
local locBit32Bxor = bit32.bxor
local locBit32Lrotate = bit32.lrotate
local locBit32Rrotate = bit32.rrotate

--- 初始化伪随机数的创建种子
-- @param randomKey 生成伪随机数的种子
--
function CreateRandom:init(randomKey)
    if not mTypeDetect:isType(randomKey, "number") then
        return
    end

    local locSelfRandomKey = self.mRandomKey
    locSelfRandomKey = randomKey
    locSelfRandomKey = locBit32Bxor(locSelfRandomKey, locBit32Lrotate(locSelfRandomKey, 23), locBit32Rrotate(locSelfRandomKey, 5))
    self.mVar = locSelfRandomKey % (1e3 - 1)
    self.mRandomKey = locSelfRandomKey
end

--- 利用自定义算法产生[min,max]范围的伪随机值(min/max必须为整数;范围最好不要超过1e9-1)
-- @param min 最小值
-- @param max 最大值
-- 如果参数问题或未初始化则返回nil;否则返回产生的随机值;
function CreateRandom:getRandom(min, max)
    local locSelfRandomKey = self.mRandomKey
    local locSelfBox = self.mBox
    if locSelfRandomKey == nil then
        --未初始化，返回nil
        return nil
    end

    --参数检查
    if not mTypeDetect:isInteger(min) then
        return nil
    end
    if not mTypeDetect:isInteger(max, min) then
        return nil
    end

    local randKey = locSelfRandomKey
    local startPos = (randKey % (#locSelfBox - 7)) + 1
    local char8 = locStringSub(locSelfBox, startPos, startPos + 7)
    local int4 = tonumber(char8, 16) --转为16进制值

    --修改伪随机种子
    local locSelfVar = self.mVar
    locSelfVar = locSelfVar + 1
    if locSelfVar >= 1e10 then
        locSelfVar = 0
    end

    local result = (int4 % (max - min + 1)) + min
    locSelfRandomKey = locBit32Bxor(randKey, "0x" .. char8, locSelfVar, result) --混合(多值因素混合)
    --自混合扩展(防止聚集导致不随机均匀)
    locSelfRandomKey = locBit32Bxor(locSelfRandomKey, locBit32Lrotate(locSelfRandomKey, locSelfVar % 7 + 16), locBit32Rrotate(locSelfRandomKey, locSelfVar % 3 + 2))
    --转为十六进制
    locSelfRandomKey = mAryConversion:DecimalToHex(locSelfRandomKey, "%08x")
    --修改mBox
    self.mBox = locStringSub(locSelfBox, 1, startPos - 1) .. locSelfRandomKey .. locStringSub(locSelfBox, startPos + #locSelfRandomKey)
    --转为十进制
    self.mRandomKey = tonumber(locSelfRandomKey, 16)

    self.mVar = locSelfVar

    return result
end

--[[
--- 利用MD5算法产生[min,max]范围的伪随机值(min/max必须为整数;范围最好不要超过1e9-1)[注：此函数效率不高，不能大批量调用]
-- @param min 最小值
-- @param max 最大值
-- 如果参数问题或未初始化则返回nil;否则返回产生的随机值;
function CreateRandom:getMd5Random(min, max)
    if self.mRandomKey == nil then
        --未初始化，返回nil
        return nil
    end

    --参数检查
    if not mTypeDetect:isInteger(min) then
        return nil
    end
    if not mTypeDetect:isInteger(max, min) then
        return nil
    end

    --使用md5生成伪随机值
    local char8 = mMd5.sumhex8(tostring(self.mRandomKey)) --产出8位16进制字符
    local int4 = tonumber(char8, 16) --转为16进制值

    --修改伪随机种子
    local locSelfVar = self.mVar
    locSelfVar = locSelfVar + 1
    if locSelfVar >= 1e10 then
        locSelfVar = 0
    end
    self.mRandomKey = locBit32Bxor("0x" .. char8, locSelfVar)

    self.mVar = locSelfVar

    return (int4 % (max - min + 1)) + min
end
--]]


--- 返回
--
return CreateRandom
