--[[
    文件名: GuildPvpCacheData.lua
    描述：公会跨服战数据缓存
    创建人：yuechunlin
    创建时间：2017.04.21
-- ]]

local GuildPvpCacheData = {}
local TimeCalc = require("Guild.GuildPVP.GuildPvpCalcTime")

GuildPvpCacheData.Round = {
	eRound_32  = 32,
	eRound_16  = 16,
	eRound_8   = 8,
	eRound_4   = 4,
	eRound_2   = 2,
	eRound_1   = 1,
}

GuildPvpCacheData.ArmyType = {
    eTopArmy    = 1,
    eMiddleArmy = 2,
    eDownArmy   = 3,
}

-- 每一个军团的玩家数量
GuildPvpCacheData.ArmyCount = 4

function GuildPvpCacheData:init( )
	self.mCurrRound = TimeCalc.calcCurrFightRound()

	-- 所有的公会数据
	self.mTotalInfo = {}

    -- 我的下注信息
    self.mBetInfo = {}
end

-- 清空公会的缓存数据
function GuildPvpCacheData:clear( ... )
    self.mCurrRound = nil
    self.mTotalInfo = {}
    self.mBetInfo = {}
end

-- 获取某一个阶段的信息
function GuildPvpCacheData:getTotalInfo( round, callback )
	if not self.mTotalInfo[round] then
        self:requestTotalInfo(round, function ( ... )
            local _ = callback and callback(self.mTotalInfo[round])
        end)
    else
        local _ = callback and callback(self.mTotalInfo[round])
    end
end

function GuildPvpCacheData:getCurrFightRound( ... )
    return self.mCurrRound
end

function GuildPvpCacheData:getTotalGuildInfo( round )
    local info = self.mTotalInfo and self.mTotalInfo[round]
    return (info and info.TotalGuildInfo) or {}
end

function GuildPvpCacheData:getFightResult( round )
    local info = self.mTotalInfo and self.mTotalInfo[round]
    return (info and info.Result) or {}
end

function GuildPvpCacheData:getBetInfo( ... )
    return self.mBetInfo or {}
end

-- 获取某一公会的战斗结果,胜利或者失败
function GuildPvpCacheData:getGuildIsWin( round, guildId )
    local info = self.mTotalInfo and self.mTotalInfo[round]
    return info and info.Result and info.Result[guildId]
end

-- 判断当前阶段是否战斗已经完成战斗
function GuildPvpCacheData:isFightOver( round )
    if round ~= self.mCurrRound then
        return true
    end

    local ret = false
    local tempInfo = self.mTotalInfo[round]
    if tempInfo and tempInfo.Result and next(tempInfo.Result) then
        ret = true
    end
    return ret
end

-- 获取冠军公会
function GuildPvpCacheData:getChampionInfo( ... )
    local ret = {}
    if self.mCurrRound == 2 and self:isFightOver(self.mCurrRound) then
        local tempInfo = self.mTotalInfo[self.mCurrRound]
        for i,v in ipairs(tempInfo.TotalGuildInfo) do
            if tempInfo.Result[v.GuildId] then
                table.insert(ret, v)
            end
        end
    end
    return ret
end

-- 是否可以下注竞猜
function GuildPvpCacheData:canBet( round )
    if self.mCurrRound ~= round then
        return false
    else
        if TimeCalc.canBet() then
            return (not self.mTotalInfo[round].IsBet)
        end
        return false
    end
end

-- 是否可以鼓舞
function GuildPvpCacheData:canInSpire( )
    return TimeCalc.canInSpire()
end

-- 是否可以操作自己的公会军团
function GuildPvpCacheData:canOpreateBattleTeam( ... )
    return TimeCalc.canEmBattle()
end

-- 是否可以查看其他玩家公会的布阵信息
function GuildPvpCacheData:canCheckBattleTeam( round )
    return (self.mCurrRound ~= round)
end

-- 判断自己的公会是否在参战的公会列表中
function GuildPvpCacheData:isGuildInBattle( round )
    local tempRoundInfo = self.mTotalInfo[round or self.mCurrRound]
    if not tempRoundInfo then
        return false
    end
    if tempRoundInfo.GuildInBattle ~= nil then
        return tempRoundInfo.GuildInBattle
    end

    local battleGuildList = tempRoundInfo.TotalGuildInfo or {}
    local myGuildId = NetworkResData:getPlayerInfo().GuildId

    local ret = false
    for i,v in ipairs(battleGuildList) do
        if v.GuildId == myGuildId then
            ret = true
            break
        end
    end
    tempRoundInfo.GuildInBattle = ret

    return ret
end

-- 获取公会战参与公会对战的信息
function GuildPvpCacheData:requestTotalInfo( fightRound, callback )
	LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareRank", "GetTotalInfo", {fightRound}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            self.mTotalInfo[fightRound] = response.Value
            -- 这里处理下公会战斗结果的数据
            local tempResult = {}
            for _, v in ipairs(response.Value.Result or {}) do
               tempResult[v.GuildId1] = (v.GuildId1 == v.WinGuildId)
               tempResult[v.GuildId2] = (v.GuildId2 == v.WinGuildId)
            end
            self.mTotalInfo[fightRound].Result = tempResult
            local _ = callback and callback()
        end
    end)
end

-- 获取某个参与公会的公会信息
function GuildPvpCacheData:requestGuildInfoInBattle( fightRound, guildId, callback )
	LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareRank", "GetBattleInfo", {fightRound, guildId}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            local _ = callback and callback(true, response.Value)
        else
            local _ = callback and callback(false, response.Value)
        end
    end)
end

-- 获取某两个公会对战的详细信息
function GuildPvpCacheData:requestBattleDetail( fightRound, battleId )
	LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareRank", "GetBattleDetail", {fightRound, battleId}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then

        end
    end)
end

-- 获取某个公会的布阵信息
function GuildPvpCacheData:requestGetTeamInfo( battleId, fightRound, callback )
	LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareRank", "GetTeamInfo", {battleId, fightRound}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 下注竞猜相关请求
-- 获取自己的下注竞猜信息
function GuildPvpCacheData:requestGetBetInfo( callback )
    if next(self.mBetInfo) then
        local _ = callback and callback(self.mBetInfo)
        return
    end

    LoadingWait:begin()
    HttpRequest("GuildWarfareBet", "GetBetInfo", {}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mBetInfo = response.Value

            local _ = callback and callback(self.mBetInfo)
        end
    end)
end

-- 给某个公会下注
function GuildPvpCacheData:requestBet( round, guildId, callback )
    LoadingWait:begin()
    HttpRequest("GuildWarfareBet", "Bet", {round, guildId}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mBetInfo.BattleBetInfo = response.Value.BattleBetInfo
            self.mBetInfo.TotalMoney = response.Value.TotalMoney or self.mBetInfo.TotalMoney or 0

            -- 修改当前是否已经竞猜
            if self.mTotalInfo[round] then
                self.mTotalInfo[round].IsBet = true
            end
            
            local _ = callback and callback()
        end
    end)
end

-- 获取下注的玩家数量
function GuildPvpCacheData:requestGetBetNumInfo( guildId1, guildId2, callback )
    LoadingWait:begin()
    HttpRequest("GuildWarfareBet", "GetBetNumInfo", {guildId1, guildId2}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 公会战布阵处理
-- 获取公会战布阵信息
function GuildPvpCacheData:requestBattleTeamInfo( guildId, callback )
    LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareTeam", "GetGuildBattleTeam", {guildId}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 公会战布阵修改
function GuildPvpCacheData:requestAlterTeam( guildId, teamInfo, callback )
    LoadingWait:begin()
    HttpRequest("GlobalGuildWarfareTeam", "AlterGuildBattleTeam", {guildId, teamInfo}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            local _ = callback and callback(true, response.Value)
        else
            local _ = callback and callback(false)
        end
    end)
end

-- 公会战鼓舞信息处理
-- 获取公会战鼓舞信息
function GuildPvpCacheData:requestGetInspireInfo( callback )
    LoadingWait:begin()
    HttpRequest("GuildWarfareInspireInfo", "GetGuildBattleInspireInfo", {}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

-- 公会战鼓舞
function GuildPvpCacheData:requestInspire( armyType, callback )
    LoadingWait:begin()
    HttpRequest("GuildWarfareInspireInfo", "GuildBattleInspire", {armyType}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            local _ = callback and callback(response.Value)
        end
    end)
end

return GuildPvpCacheData