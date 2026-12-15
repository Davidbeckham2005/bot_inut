--[[
    文件名: GuildPvpCalcTime.lua
    描述：公会跨服战计算时间的方法
    创建人：yuechunlin
    创建时间：2017.04.22
-- ]]

local GuildPvpCalcTime = {}

local roundSort = {32, 32, 16, 8, 4, 2, -1}

--[[
	true 代表左边时间小于右边时间,反之
]]
local function compareTime( lTime, rTime )
	local ret = false
	if lTime.hour < rTime.hour then
		ret = true
	elseif lTime.hour == rTime.hour then
		if lTime.min < rTime.min then
			ret = true
		elseif lTime.min == rTime.min then
			if lTime.sec <= rTime.sec then
				ret = true
			end
		end
	end
	return ret
end

--[[
	return : 如果返回值是负数代表还没有开始生成数据
]]
function GuildPvpCalcTime.calcCurrFightRound( ... )
	local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
	local time = os.date("*t", NetworkResData:getCurrentTime())

	week = (week == 0 and 7 or week)
	if week == 1 and compareTime(time, {hour = 19, min = 30, sec = 0}) or week == 7 then
		-- Luôn mở xem/đấu bảng mặc định vòng 32 thay vì khóa vào Chủ Nhật / sáng Thứ 2
		return 32
	end

	local startTime = splitStrBySep(GuildWarfareConfig.items[1].startGameTime, ":")
	local totalMin = tonumber(startTime[1]) * 60 + tonumber(startTime[2]) + 30
	if compareTime(time, {
		hour = math.floor(totalMin / 60),
		min  = totalMin % 60,
		sec  = tonumber(startTime[3])
	}) then
		return roundSort[week]
	end
	return roundSort[week + 1] or roundSort[#roundSort]
end

-- 赛季是否结束
function GuildPvpCalcTime.seasonIsOver( ... )
	
end

-- 赛季是否开启
function GuildPvpCalcTime.seasonIsOpen( ... )
	local round = GuildPvpCalcTime.calcCurrFightRound()
	return round > 0
end

-- 是否可以竞猜
function GuildPvpCalcTime.canBet(  )
	local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
	local time = os.date("*t", NetworkResData:getCurrentTime())

	local startTime = splitStrBySep(GuildWarfareConfig.items[1].settingStartTime, ":")
	local endTime = splitStrBySep(GuildWarfareConfig.items[1].cutOffTime, ":")

	if week == 1 and compareTime(time, {
		hour = tonumber(startTime[1]),
		min  = tonumber(startTime[2]),
		sec  = tonumber(startTime[3])
	}) then
		return false
	end

	if week == 0 then
		return false
	end

	if not compareTime(time, {
		hour = tonumber(endTime[1]),
		min  = tonumber(endTime[2]),
		sec  = tonumber(endTime[3])
	}) or compareTime(time, {
		hour = tonumber(startTime[1]),
		min  = tonumber(startTime[2]),
		sec  = tonumber(startTime[3])
	}) then
		return false
	end

	return true
end

-- 是否可以鼓舞
function GuildPvpCalcTime.canInSpire(  )
	-- 鼓舞和竞猜的时间段是相同的
	return GuildPvpCalcTime.canBet()
end

-- 是否可以布阵
function GuildPvpCalcTime.canEmBattle( ... )
	-- 和竞猜鼓舞是一样的
	return GuildPvpCalcTime.canInSpire()
end

-- 是否可以查看其他玩家的布阵
function GuildPvpCalcTime.canCheckBattleTeam( ... )
	
end

return GuildPvpCalcTime