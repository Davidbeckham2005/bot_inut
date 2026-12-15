--[[
--    文件名：ServerRandomInterface
--    描述：服务端获取随机数模块(对外模块接口)
--    创建人：饶建华
--    创建时间：2015-11-26 17:18
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local CreateRandom = require("CSCommon.LMMath.CreateRandom") --产生伪随机数

local mCreateRandom

-- 初始化随机数种子
-- @param randomKey 生成伪随机数的种子
function InitRandom(randomKey)
    mCreateRandom = newObject(CreateRandom)

    --设置随机种子
    mCreateRandom:init(randomKey)
end

--- 利用自定义算法产生[min,max]范围的伪随机值(min/max必须为整数;范围最好不要超过1e9-1)
-- @param min 最小值
-- @param max 最大值
-- 如果参数问题或未初始化则返回nil;否则返回产生的随机值;
function GetRandom(min, max)
    if mCreateRandom then
        return mCreateRandom:getRandom(min, max)
    end

    return nil
end
