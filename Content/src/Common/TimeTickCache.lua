local TimeTick = {}

TimeTick._mTickCache   = {}
TimeTick._mTimeCorrect = 0

function TimeTick:clear()
    self._mTickCache   = {}
    self._mTimeCorrect = 0
end

-- @缓存倒计时
-- name : 名称
-- seconds : 秒
function TimeTick:setTick(name, seconds)
    self._mTickCache[name] = {
    stamp = os.time(),
    tick  = seconds,
    }
end

-- @获取倒计时
-- 返回剩余时间,已到时间返回0
function TimeTick:getTick(name)
    local Tick = self._mTickCache[name]
    if not Tick or not Tick.tick then
        return -1
    end

    local stamp     = Tick.stamp
    local seconds   = Tick.tick
    local currStamp = os.time()

    -- 剩余时间
    local resetSeconds = seconds - (currStamp - stamp)

    return (resetSeconds > 0) and resetSeconds or 0
end

-- @校准服务器时间戳
function TimeTick:setServerTimeStamp(serverTimeStamp)
    if serverTimeStamp then
        self._mTimeCorrect = os.time() - serverTimeStamp
    end
end

-- @获取服务器时间戳
function TimeTick:getServerTimeStamp()
    return (os.time() - self._mTimeCorrect)
end

return TimeTick
