--[[
	文件名：FairCacheData.lua
	描述：万古大会数据缓存
	创建人：yuechunlin
	创建时间：2017.05.16
-- ]]

local FairCacheData = {}

function FairCacheData:init( ... )
	self.mInfo = {}
end

function FairCacheData:clear( ... )
	self.mInfo = {}
end

-- 所有的基本信息
function FairCacheData:getInfo() return self.mInfo end
-- 获取游戏状态
function FairCacheData:getGameState() return self.mInfo.State end
function FairCacheData:setGameState(state) self.mInfo.State = state end
-- 阵容信息
function FairCacheData:getFormation() return self.mInfo.FairpvpFormationInfo end
-- 可以上阵的学员模型列表
function FairCacheData:getModelList() return self.mInfo.HeroModelIdInfo end

-- 根据slotId 获取上阵的学员ModelId
function FairCacheData:getModelIdBySlotId( slotId )
	local key = string.format("Formation%d", slotId)
	return self.mInfo.FairpvpFormationInfo[key]
end

-- 获取当前还有好多次数可以挑战
function FairCacheData:getFightCount( ... )
    if self.mInfo and self.mInfo.FightCount ~= nil then
        return math.max(0, tonumber(self.mInfo.FightCount) or 0)
    end
    local defaultCnt = FairpvpConfig.items[1].challengeNum
    return math.max(0, (self.mInfo.BuyCount or 0) + (defaultCnt - (self.mInfo.ChallengeNum or 0)))
end

--  是否在休战
function FairCacheData:isTruce( ... )
    local ret = false
    local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
    if week == 0  then
        local time = os.date("*t", NetworkResData:getCurrentTime())
        if time.hour >= 23 then
            ret = true
        end
    end
    return ret
end

-- 在匹配中的时候是不能进行上下阵和交换的操作
function FairCacheData:canOpreateFormation( ... )
    return self.mInfo.State < 2
end

-- 只有当所有的位置都上阵了学员才能开始匹配
function FairCacheData:canMatch( ... )
    local ret = true
    for k, v in pairs(self:getFormation()) do
        if not ModelIdIsValid(v) then
            ret = false
            break
        end
    end
    return ret
end

-- 基本信息
function FairCacheData:requestFairpvpData( callback )
	LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetFairpvpData", {}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
        	self.mInfo = response.Value

            local _ = callback and callback()
        end
    end)
end

function FairCacheData:requestBuyCount( count, callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "BuyCount", {count}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mInfo.BuyCount = response.Value.BuyCount
            if response.Value.FightCount ~= nil then
                self.mInfo.FightCount = response.Value.FightCount
            end

            local _ = callback and callback()
        end
    end)
end

-- 开始匹配
function FairCacheData:reuqestStartMatch( callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "Match", {}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self:setGameState(2)
            if response.Value then
                if response.Value.ChallengeNum ~= nil then self.mInfo.ChallengeNum = response.Value.ChallengeNum end
                if response.Value.FightCount ~= nil then self.mInfo.FightCount = response.Value.FightCount end
                if response.Value.Point ~= nil then
                    self.mInfo.Point = response.Value.Point
                    self.mInfo.SeasonFightScore = response.Value.SeasonFightScore or response.Value.Point
                end
                if response.Value.WinNum ~= nil then self.mInfo.WinNum = response.Value.WinNum end
            end

            local _ = callback and callback(true, response.Value)
        else
            local _ = callback and callback(false)
        end
    end)
end

-- 取消匹配
function FairCacheData:requestCancleMathch( callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "CancelMatch", {}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self:setGameState(0)
            
            local _ = callback and callback(true)
        else
            local _ = callback and callback(false)
        end
    end)
end

-- 获取战斗信息
function FairCacheData:requestGetFightInfo( fightId, callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetFightInfo", {fightId}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 获取战报信息
function FairCacheData:requestGetReportList( callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetReportList", {}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 交换阵容信息
function FairCacheData:requestChangeFormation( formation, callback )
	LoadingWait:begin(self)
    HttpRequest("FairpvpFormation", "ChangeFairpvpFormation", formation, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
        	self.mInfo.FairpvpFormationInfo = response.Value.FairpvpFormationInfo

            local _ = callback and callback(true)
        else
        	local _ = callback and callback(false)
        end
    end)
end

-- 上阵学员
function FairCacheData:requestComBatHero( slotId, modelId, callback )
	LoadingWait:begin(self)
    HttpRequest("FairpvpFormation", "FairpvpFormationCombat", {slotId, modelId}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
        	self.mInfo.FairpvpFormationInfo = response.Value.FairpvpFormationInfo

            local _ = callback and callback()
        end
    end)
end

return FairCacheData