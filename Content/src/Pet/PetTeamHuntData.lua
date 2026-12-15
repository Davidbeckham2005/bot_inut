--[[
	文件名: PetTeamHuntData.lua
	描述: 组队狩猎网络数据处理
	创建人: yuechunlin
	创建时间:  2017.03.16
--]]

local PetTeamHuntData = {
	mBaseInfo  = {},
	mTeamInfo  = {},
	mFightInfo = {},
}

function PetTeamHuntData:init( callback )
	self:_newRequest("GetInfo", {}, function ( response )
		self:setBaseInfo(response.Info)

		--if response.TeamInfo then
			self:setTeamInfo(response.TeamInfo and response.TeamInfo.TeamInfo)
		--end

		local _ = callback and callback()
		--	self:createTeam( function ( ... )
		--		local _ = callback and callback()
		--	end )
		--end
	end)
end

-- 清下数据
function PetTeamHuntData:clear( ... )
	self.mBaseInfo  = {}
	self.mTeamInfo  = {}
	self.mFightInfo = {}
end

function PetTeamHuntData:setBaseInfo( baseInfo )
	self.mBaseInfo = baseInfo or {}
	self.mBaseInfo.HuntInfo = self.mBaseInfo.HuntInfo or {}

	local targetInfo = self.mBaseInfo.HuntInfo.TargetInfo or {}
	for i,v in ipairs(targetInfo) do
		targetInfo[i].FightOrder = i
	end
end

function PetTeamHuntData:setTeamInfo( teamInfo )
	self.mTeamInfo = teamInfo or {}

	table.sort(self.mTeamInfo, function ( l, r )
		return (l.FightOrder or 0) < (r.FightOrder or 0)
	end)
end

function PetTeamHuntData:getInfo( ... )
	return self.mBaseInfo
end

function PetTeamHuntData:getTeamInfo( ... )
	return self.mTeamInfo
end

function PetTeamHuntData:getFightCacheInfo( ... )
	return self.mFightInfo
end

function PetTeamHuntData:getGroupHeros( ... )
	return self.mTeamInfo, self.mBaseInfo.HuntInfo.TargetInfo
end

-- 是否为队长
function PetTeamHuntData:isLeader( ... )
	local ret = false
	local myId = NetworkResData:getPlayerInfo().PlayerId
	if not self.mTeamInfo then
		return ret
	end

	for i, v in ipairs(self.mTeamInfo) do
		if v.IsLeader == 1 and v.PlayerId == myId then
			ret = true
			break
		end
	end

	return ret
end

-- 是否可以拖动顺序
function PetTeamHuntData:isSwapFightSort( ... )
	local ret = self:isLeader()
	if not ret then
		return ret
	end

	ret = self:teamIsFull()
	return ret
end

-- 是否满员
function PetTeamHuntData:teamIsFull( ... )
	return self.mTeamInfo and #(self.mTeamInfo) >= 3
end

-- 是否在队伍中
function PetTeamHuntData:isHaveTeam( ... )
	local ret = false
	if self.mTeamInfo and next(self.mTeamInfo) then
		ret = true
	end
	return ret
end

-- 计算每次碰到丢失血量的百分比,当前也可以用随机来计算
function PetTeamHuntData:calcUnitLostPercent( ... )
	local tempCsHp = self.mFightInfo.TargetCsHp
	local tempTotalHp = self.mFightInfo.TargetTotalHp

	local ret = {}
	for k, v in pairs(tempTotalHp) do
		local lostHp = v - tempCsHp[k]
		ret[k] = (100 * lostHp / v)
	end
	return ret
end

-- 计算当前回合我方是否胜利
function PetTeamHuntData:isSuccessThisRound( round )
	local tempData = self.mFightInfo.FightInfo[round]
	if not tempData then
		-- 没有具体的战斗数据的时候根据剩余血量来判断胜负
		local roundToIdx = {
			[1] = {1, 2},
			[2] = {3, 4},
			[3] = {5, 6}
		}
		local csHp = self.mFightInfo.TargetCsHp
		if csHp then
			return csHp[roundToIdx[round][1]] > csHp[roundToIdx[round][2]]
		end
	end
	return tempData.IsWinFight == 1
end

-- 返回具体战斗数据，根据回合
function PetTeamHuntData:getFightObjsByRound( round )
	local tempData = self.mFightInfo.FightInfo
	return tempData and tempData[round]
end

function PetTeamHuntData:getTeamMemberByFightOrder( order )
	local ret
	for i, v in ipairs(self.mTeamInfo or {}) do
		if v.FightOrder == order then
			ret = v
			break
		end
	end
	return ret
end

function PetTeamHuntData:getMyTeamInfo( callback )
	self:_newRequest("GetMyTeamInfo", {}, function ( response )
		self:setTeamInfo(response.TeamsInfo)
		if response.FightInfo then
			self.mFightInfo = response
		end
		local _ = callback and callback(response)
	end)
end

function PetTeamHuntData:createTeam( callback )
	--  检查下自己是否已经存在队伍了
	if self.mBaseInfo.FightCount <= 0 then
		ui.showFlashView({text = TR("挑战次数不足,不能创建组队!")})
		self:setTeamInfo({})
		local _ = callback and callback()
		return
	end

	self:_newRequest("CreatTeams", {}, function ( response )
		self:setTeamInfo(response.TeamInfo)
		local _ = callback and callback()
	end)
end

-- matchType, 1为自由匹配,2为高级自由匹配
function PetTeamHuntData:fightForMatch( matchType, callback )
	if self.mBaseInfo.FightCount <= 0 then
		ui.showFlashView({text = TR("挑战次数不足,不能创建组队!")})
		return
	end

	-- 检查下队伍是否有三个组员了
	if self.mTeamInfo and #(self.mTeamInfo) >= 3 then
		ui.showFlashView({text = TR("你的队伍已经满员了")})
		return
	end

	local method = (matchType == 1 and "FightForMatch" or "FightForHighMatch")
	self:_newRequest(method, {}, function ( response )
		self:setTeamInfo(response.TeamsInfo)
		self.mFightInfo = response.FightInfo

		local _ = callback and callback(response)
	end)
end

-- 退出组队
function PetTeamHuntData:exitTeam( callback, failCallback )
	-- 判断是否在组队中
	if not self.mTeamInfo or not next(self.mTeamInfo) then
		return
	end

	self:_newRequest("ExitTeam", {}, function ( response )
		self.mTeamInfo = {}
		local _ = callback and callback()
	end, function ( ... )
		self.mTeamInfo = {}
		local _ = failCallback and failCallback()
	end)
end

-- 解散组队
function PetTeamHuntData:DismissTeam( callback )
	-- 如果当前只有自己,且自己是队长,则直接返回
	--if #self.mTeamInfo == 1 then
	--	if self:isLeader() then
	--		return
	--	end
	--end
--
	---- 分别踢出除开自己的队员
	--if not self:isLeader() then
--
	--else
	--	local myId = NetworkResData:getPlayerInfo().PlayerId
--
	--	local tempIdList = {}
	--	for i, v in ipairs(self.mTeamInfo) do
	--		if v.PlayerId ~= myId and v.IsLeader ~= 1 then
	--			table.insert(tempIdList, v.PlayerId)
	--		end
	--	end
--
	--	local responseCount = 0
	--	local maxCount = #tempIdList
--
	--	LoadingWait:begin()
	--	for i,v in ipairs(tempIdList) do
	--		HttpRequest("TeamhuntInfo", "KickOutTeam", {v}, function ( retVal )
	--			responseCount = responseCount + 1
	--			if responseCount == maxCount then
	--				for i = #self.mTeamInfo, 1, -1 do
	--					if self.mTeamInfo[i].PlayerId ~= myId then
	--						table.remove(self.mTeamInfo, i)
	--					end
	--				end
	--				local _ = callback and callback()
	--				LoadingWait:ends()
	--			end
	--		end)
	--	end
	--end

	if not self.mTeamInfo or not next(self.mTeamInfo) then
		ui.showFlashView({text = TR("你当前还没有队伍!")})
		return
	end

	self:_newRequest("DismissTeam", {}, function ( response )
		self.mTeamInfo = {}
		local _ = callback and callback()
	end)
end

-- 组队踢人
function PetTeamHuntData:kickPlayer( playerId, callback )
	if not self:isLeader() then
		ui.showFlashView({text = TR("只有队长才能踢人")})
		return 
	end

	self:_newRequest("KickOutTeam", {playerId}, function ( response )
		-- 把被踢出的玩家从队伍中删除
		for i = #self.mTeamInfo, 1, -1 do
			if self.mTeamInfo[i].PlayerId == playerId then
				table.remove(self.mTeamInfo, i)
				break
			end
		end
		local _ = callback and callback()
	end)
end

-- 修改战斗顺序
function PetTeamHuntData:swapFightSort( args, callback )
	if not self:isSwapFightSort() then
		ui.showFlashView({text = TR("只有队长,并且队伍满员了才能交换哦!")})
		return
	end

	self:_newRequest("ChangeFightOrder", args, function ( response )
		self:setTeamInfo(response.TeamsInfo.TeamInfo)
		local _ = callback and callback(true)
	end, function ( Status )
		local _ = callback and callback(false)
	end)
end

-- 购买组队次数
function PetTeamHuntData:buyFightCount( count, callback )
	self:_newRequest("BugFightCount", {count}, function ( response )
		self.mBaseInfo.FightCount = count + self.mBaseInfo.FightCount
		self.mBaseInfo.BuyFightCount = count + self.mBaseInfo.BuyFightCount

		local _ = callback and callback()
	end)
end

-- 获取当前刷新的消耗,为{}代表免费刷新
function PetTeamHuntData:getRefreshCost( ... )
	return TeamhuntConfig.items[1].refreshUseDiamond
end

-- 购买刷新组队狩猎的次数
function PetTeamHuntData:refreshPetHunt( callback )
	if self.mBaseInfo.RefreshCount <= 0 then
		ui.showFlashView({text = TR("你今日的刷新次数已用完!")})
		return
	end

	if self:isHaveTeam() then
		ui.showFlashView({text = TR("你已经在队伍中了,请先解散或者退出队伍再刷新!")})
		return
	end

	if NetworkResData:getPlayerInfo().Diamond < self:getRefreshCost() then
		ShowBuyDiamondHint()
		return
	end

	self:_newRequest("RefreshTamHunt", {3}, function ( response )
		self:setBaseInfo(response)
		local _ = callback and callback()
	end)
end

-- 是否开启全服邀战
function PetTeamHuntData:setInvitedFlag( callback )
	local flag = self.mBaseInfo.IsAllInviteFlg
	flag = (flag == 0 and 1 or 0)

	self:_newRequest("UpdateAllInviteFlag", {flag}, function ( response )
		self.mBaseInfo.IsAllInviteFlg = flag
		
		local tips = (flag == 1 and TR("开启全服邀请") or TR("关闭全服邀请"))
		ui.showFlashView({text = tips})

		local _ = callback and callback()
	end)
end

-- 获取战斗信息
function PetTeamHuntData:getFightInfo( callback )
	if self.mFightInfo and next(self.mFightInfo) then
		local _ = callback and callback(self.mFightInfo)
		return
	end

	self:_newRequest("Fight", {}, function ( response )
		self.mFightInfo = response
		local _ = callback and callback(response)
	end)
end

function PetTeamHuntData:_newRequest( method, args, callback, failCallback )
	LoadingWait:begin()
    HttpRequest("TeamhuntInfo", method, args, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            local _ = callback and callback(retVal.Value)
        else
        	local _ = failCallback and failCallback(retVal and retVal.Status)
        end
    end)
end

return PetTeamHuntData