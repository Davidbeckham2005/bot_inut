--[[
-- 文件名：PlayerCacheData.lua
-- 描述：缓存容器(切换玩家后清空)
-- 创建人：杨科
-- 创建时间：2015.06.10
--]]

local cache = {}
local cacheTime = {}
local cacheDuration = {}
local PlayerCacheData = {}

-- 五分钟
local MAX_DURATION = 5 * 60

--[[
-- 缓存数据
-- !!存入后时长超过 MAX_DURATION 有可能被释放
-- @tag:字符串标识  data:数据   max_duration:超时时间(单位秒,默认五分钟,小于等于0永不超时)
-- 返回旧的缓存,存入时本地时间戳,存入时长
-- 不会对data进行clone,如有需要,自行clone
-- data传入nil即删除缓存
--]]
function PlayerCacheData:set(tag, data, max_duration)
    local old, cacheTimeStamp, timing = self:get(tag)

    self:clearOutTimeData()

    cache[tag] = data
    if data then
        cacheTime[tag] = os.time()
        cacheDuration[tag] = max_duration or MAX_DURATION
    else
    cacheTime[tag] = nil
    cacheDuration[tag] = nil
end

return old, cacheTimeStamp, timing
end

-- 获取缓存内容
function PlayerCacheData:get(tag)
    self:clearOutTimeData()

    local data, cacheTimeStamp, timing
    if cache[tag] then
        data = cache[tag]
        cacheTimeStamp = cacheTime[tag] or 0
        timing = os.time() - cacheTimeStamp
    end
    return data, cacheTimeStamp, timing
end

-- 清空缓存内容
function PlayerCacheData:clear()
    cache = {}
    cacheTime = {}
    cacheDuration = {}
end

-- 清除超时缓存
local last_check_date = os.time()
function PlayerCacheData:clearOutTimeData()
    if os.time() - last_check_date < 5 then
        return
    end
    last_check_date = os.time()
    for tag, data in pairs(cache) do
        local max_duration = cacheDuration[tag] or 0
        if max_duration > 0 then
            local duration = os.time() - (cacheTime[tag] or 0)
            if duration > max_duration then
                cache[tag] = nil
                cacheTime[tag] = nil
                cacheDuration[tag] = nil
            end
        end
    end
end

return PlayerCacheData


