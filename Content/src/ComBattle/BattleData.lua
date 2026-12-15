--[[
    文件名：BattleData
	描述：前端显示用战斗数据
	创建人：luoyibo
	创建时间：2015.04.29
-- ]]

BattleData = {
	game = {			--存储的变量生命周期为整个游戏时间
		LogicCore,		--战斗的计算核心
		effectConfig,	--读取的技能、普攻配置
		firstLogin = true,
		tuoguan,		--托管在状态
		tuoguan_backup,	--上次的托管状态
		viewName,		--显示人物名称
		speed,			--播放速度
		lastBattleStats,--Thống kê Sát thương / Hồi phục / Gánh chịu trận gần nhất
	},
	battle = {			--存储的变量生命周期为一场战斗
		initThread,
		layer,			--战斗场景
		params,			--战斗传入参数
		stageIdx,		--战斗场次
		records,		--战斗记录，用于传回服务器端校验
		recordHP,		--记录生命

		data,			--经过转换后的数据
		allFinish,		--整个战斗都结束，用于战斗胜利动作
		----------------------------------
		guider_BattleCallback,	--剧情中的战斗完成回调
		guider_step,	--剧情用计步器
	},
	stage = {			--存储的变量生命周期为一个关卡.
		nodeList,		--人物节点列表
		step,			--当前步骤
		round,			--当前回合数
		registeList,	--注册的回调
    	requestCount, 	--回调标记计数
    	BattleFinishValue,	--战斗结束返回的数据
    	isCallFinish,	--是否执行过结束回调
    	isPause,		--战斗暂停标识
    	logicValve,		--逻辑步骤是否结束的控制开关

    	recordIdx,		--逻辑核心执行次数，用于战斗校验
    	skillIndex,		--当前选择的技能列表
    	maskLayerList,	--技能列表于遮罩层的缓存

    	skipFlag,		--跳过标志，一个场景只能跳过一次

    	sumDamage,		--累加我方伤害
    	-----------------------------------
    	mBattleCalc,	--测试用战斗核心
    	-----------------------------------
    	challenge,		--挑战
    	treasureId,		--宝藏奖励类型
    	skipCallback,	--跳过的回调函数
    	-----------------------------------
    	petData,			--宠物数据 <friend、enemy>
	},
}

--[[
	人物节点定义：每个节点为一个cocos2dx中的一个node
	node{
		figure		骨骼动画(是node的子节点)
		shadow		人物阴影(是node的子节点)
		progressBar	人物血条(是plant的子节点)
		rageEffect	满怒气效果(是node的子节点)
		head 		头的位置
		followNode 	跟随人物的节点，(是plant的子节点)
		config		配置信息(table)
		{
			idx		位置信息
			standType 是队友还是敌人(bd.StandType)
			heroId	模型id
			figure	形象
			cHP     当前生命		这个数据可能被分割成小数，导致不准确
			mHP     最大生命
			cRage   当前怒气
			mRage   最大怒气
			normalId普攻id
			skillId	技攻id
			enableTouch 是否允许点击
			skillStay 	放技能是的等待时间（这段时间不会再次显示技能效果）
			scale	当前node的放大倍数
			actionState 动作状态(bd.BattleHeroState)
			name 	人物名字（为空的取默认名字）
			tupo	突破次数
			rebirth 转生次数
			---------------
			property	剧情需要，特殊创建的人物配置
		}
		stateList 	状态列表
	}
--]]

--创建人物节点
--[[
	params:
		idx			显示位置
		heroId		人物id
		figure		人物形象
		normalId	普攻id
		skillId		技攻id
		cHP 		当前生命值
		mHP 		最大生命值
		cRage 		当期怒气值
		mRage 		最大怒气值
		name 		名字
		quality 	品质
		scale 		大小
		isBoss 		是否是boss
		tupo 		突破次数
		rebirth
		progressBar 是否显示血条
		---------------
		property	配置
	return:
		node
]]
function BattleData:createNode(params)
	if params.figure and not params.heroId then
		--存在形象但未设置heroId
        params.heroId = bd.getHeroIdByFigure(params.figure)
	end

	local node = cc.Node:create()
	node.config = {
		idx = params.idx,
		heroId = params.heroId,
		figure = params.figure,
		normalId = params.normalId,
		skillId = params.skillId,
		cHP = params.cHP,
		mHP = params.mHP,
		cRage = params.cRage,
		mRage = params.mRage,
		standType = (params.idx > 6) and bd.StandType.eEnemy or bd.StandType.eTeammate,
		scale = params.scale,
		actionState = bd.BattleHeroState.eNormal,
		name = params.name,
		quality = params.quality,
		property = params.property,
		isBoss = params.isBoss,
		tupo = params.tupo,
		rebirth = params.rebirth,
		progressBar = (params.progressBar == nil and true or params.progressBar),
		DemonLv = params.DemonLv,
        DemonFashionId = params.DemonFashionId
	}
	if not BattleData.stage.nodeList then
		BattleData.stage.nodeList = {}
	end
	BattleData.stage.nodeList[params.idx] = node
	return node
end

--查询对应位置的节点
function BattleData:findNodeByPos(posId)
	if posId == bd.BattleTeamPet then
		return BattleData.battle.layer.plant.frientPet
	end
	if posId == bd.BattleEnemyPet then
		return BattleData.battle.layer.plant.enemyPet
	end
    if self.stage.nodeList and self.stage.nodeList[posId] then
    	return self.stage.nodeList[posId]
    end
end

--更换目标位置上的人物数据（主要是特殊关卡使用）
function BattleData:setNodeByPos(posId , node)
	self.stage.nodeList[posId] = node
	if node then
		node.config.idx = posId
		node.config.standType = (posId > 6) and bd.StandType.eEnemy or bd.StandType.eTeammate
	end
end

--查询对应位置的人物的技能
function BattleData:getSkillByPos( posId , skillId)
	if self.stage.nodeList[posId] then
		local name = nil
		if type(self.stage.nodeList[posId].config.skillId) == "table" then
			for i , v in pairs(self.stage.nodeList[posId].config.skillId) do
				if v == skillId then
					name = bd.getSkillConfigFileName(skillId)
				end
			end
		else
			name = bd.getSkillConfigFileName(self.stage.nodeList[posId].config.skillId)
		end

		if name then
			if not self.game.effectConfig or not self.game.effectConfig[name] then
				BattleData:loadEffectRes(name)
			end
			return BattleData.game.effectConfig[name]
		else
			dump("找不到位置%对应的技能id" , posId)
			error("找不到位置%对应的技能id")
		end
    end
end

--查询对应位置的人物的普攻
function BattleData:getAttackByPos( posId , skillId)
	if self.stage.nodeList[posId] then
		local name = nil
		if type(self.stage.nodeList[posId].config.normalId) == "table" then
			for i , v in pairs(self.stage.nodeList[posId].config.normalId) do
				if v == skillId then
					name = bd.getSkillConfigFileName(skillId)
				end
			end
		else
			name = bd.getSkillConfigFileName(self.stage.nodeList[posId].config.normalId)
		end
		if name then
			if not self.game.effectConfig or not self.game.effectConfig[name] then
				BattleData:loadEffectRes(name)
			end
	    	return BattleData.game.effectConfig[name]
	    else
	    	dump("找不到位置%对应的普攻id" , posId)
	    	error("找不到位置%对应的普攻id")
	    end
    end
end

--加载普攻或者技攻的资源
function BattleData:loadEffectRes(fileName)
	if not BattleData.game.effectConfig then
    	BattleData.game.effectConfig = {}
    end
	if not BattleData.game.effectConfig[fileName] then
		local config = require("ComBattle.Config." .. fileName)
	    if checkDefaul and checkDefaul[fileName] then
	        dump("技能配置文件 "..fileName.." 是原始文件，未做处理")
	    else
		    BattleData.game.effectConfig[fileName] = config
	    end
	end
end

function BattleData:clearBattle( ... )
	self.battle = {}
	collectgarbage("collect")
end

function BattleData:clearStage( ... )
	self.stage = {}
	collectgarbage("collect")
end

--修改缓存数据(生命、怒气等) FightEnum_FightAttr
function BattleData:fixValue(posId , type , value)
    local node = self:findNodeByPos(posId)
    if not node or not value then
        return
    end
    require("CSCommon.FightEnum")
    if type == FightEnum_FightAttr.hp then--生命
        node.config.cHP = node.config.cHP + value
        node.config.cHP = (node.config.cHP > node.config.mHP) and node.config.mHP or node.config.cHP
        node.config.cHP = (node.config.cHP < 0) and 0 or node.config.cHP
    elseif type == FightEnum_FightAttr.rp then--怒气
        node.config.cRage = node.config.cRage + value
        if node.config.cRage < 0 then
            --ui.showFlashView({text = "人物怒气减到"..node.config.cRage , duration = 2})
        end
    end
end

--设置步骤数
function BattleData:setStep(step)
	BattleData.stage.step = step
end

--设置回合数
function BattleData:setRound(round)
	BattleData.stage.round = round
end

--转换buff结构
local function convertBuffState(buffRecords)
    if not buffRecords then
        return nil
    end
    --buff效果
    local stateList = {}
    for p, q in pairs(buffRecords) do
        --buff类型
        local buff = {}
        buff.buffState = q.buffState    --buff状态（开始，持续，结束
        buff.posId = q.posID            --影响的位置id
        buff.id = q.buffID              --buffId
        buff.changeType = q.attrType    --变化的数值类型
        buff.changeValue = q.attrChangeValue --变化的数值
        buff.display = q.bUIDisplayable --是否显示
        buff.buffFlag = q.buffFlag      --是否是特殊buff
        buff.changeFlag = q.attrPromoteOrReduce  --数值是增长还是减少（只在技能激活时生效）
        buff.fromPos = q.buffHeroPosID  --buff来源
        table.insert(stateList , buff)
    end
    return stateList
end

function BattleData:getCurrentStage( ... )
	return BattleData.battle.data[BattleData.battle.stageIdx]
end

function BattleData:getMaxStageCount( ... )
	return BattleData.battle.data and #BattleData.battle.data or 1
end

-- Khởi tạo bảng thống kê Sát thương / Hồi phục / Gánh chịu cho trận mới (tổng trận + từng hiệp)
function BattleData:resetBattleStats()
	BattleData.game.lastBattleStats = {
		stages = 1,
		rounds = 0,
		stageBaseRounds = 0,
		lastStageIdx = 1,
		ally = {},
		enemy = {},
		byRound = {},
		roundOrder = {},
		stageEnemyKeyMap = {},
	}
end

local function ensureRoundStat(stats, totalRound, stageIdx, stageRound)
	if not stats then return nil end
	local r = tonumber(totalRound) or 1
	if r < 1 then r = 1 end
	stats.byRound = stats.byRound or {}
	stats.roundOrder = stats.roundOrder or {}
	local roundObj = stats.byRound[r]
	if not roundObj then
		roundObj = {
			round = r,
			stageIdx = tonumber(stageIdx) or 1,
			stageRound = math.max(1, tonumber(stageRound) or 1),
			ally = {},
			enemy = {},
			allyTotals = { dmg = 0, heal = 0, tank = 0 },
			enemyTotals = { dmg = 0, heal = 0, tank = 0 },
		}
		stats.byRound[r] = roundObj
		table.insert(stats.roundOrder, r)
	end
	return roundObj
end

local function addStatValue(roundObj, entry, isAlly, field, delta)
	if not entry or not delta or delta <= 0 then return end
	entry[field] = (entry[field] or 0) + delta
	if roundObj then
		local rBucket = isAlly and roundObj.ally or roundObj.enemy
		local rEntry = rBucket[entry.key]
		if not rEntry then
			rEntry = {
				key = entry.key,
				posId = entry.posId,
				stageIdx = entry.stageIdx,
				dmg = 0,
				heal = 0,
				tank = 0,
			}
			rBucket[entry.key] = rEntry
		end
		rEntry[field] = (rEntry[field] or 0) + delta
		local totals = isAlly and roundObj.allyTotals or roundObj.enemyTotals
		totals[field] = (totals[field] or 0) + delta
	end
end

local function ensureStatEntry(stats, posId, stageIdx)
	if not stats then return nil end
	local pos = tonumber(posId)
	if not pos then return nil end
	local sIdx = tonumber(stageIdx) or (BattleData.battle and BattleData.battle.stageIdx) or 1
	local isAlly = (pos >= 1 and pos <= 6) or (bd and pos == bd.BattleTeamPet)
	local isEnemy = (pos >= 7 and pos <= 12) or (bd and pos == bd.BattleEnemyPet)
	if not isAlly and not isEnemy then return nil end

	local bucket = isAlly and stats.ally or stats.enemy
	local key
	if isAlly then
		key = pos
	else
		local sMap = stats.stageEnemyKeyMap[sIdx]
		if sMap and sMap[pos] then
			key = sMap[pos]
		elseif bd and pos == bd.BattleEnemyPet then
			key = "pet_enemy"
		else
			key = string.format("%d_%d", sIdx, pos)
		end
	end

	local entry = bucket[key]
	if not entry then
		local isPet = (bd and (pos == bd.BattleTeamPet or pos == bd.BattleEnemyPet))
		entry = {
			key = key,
			posId = pos,
			stageIdx = sIdx,
			heroId = 0,
			name = isPet and "Sủng Vật" or ("Tướng " .. tostring(pos)),
			quality = 13,
			tupo = 0,
			fashionModelId = 0,
			isBoss = false,
			isPet = isPet and true or false,
			dmg = 0,
			heal = 0,
			tank = 0,
		}
		bucket[key] = entry
	end
	return entry, isAlly
end

-- Đăng ký danh sách tướng của từng wave/ải vào bảng thống kê
function BattleData:registerStageStatsHeroes(stageIdx, heros)
	if not BattleData.game.lastBattleStats then
		BattleData:resetBattleStats()
	end
	local stats = BattleData.game.lastBattleStats
	local sIdx = tonumber(stageIdx) or 1
	if sIdx > (stats.stages or 1) then
		stats.stages = sIdx
	end
	if sIdx ~= stats.lastStageIdx then
		stats.stageBaseRounds = stats.rounds or 0
		stats.lastStageIdx = sIdx
	end
	stats.stageEnemyKeyMap[sIdx] = stats.stageEnemyKeyMap[sIdx] or {}

	if type(heros) ~= "table" then return end
	for rawPos, h in pairs(heros) do
		local pos = tonumber(rawPos)
		if pos and type(h) == "table" and next(h) ~= nil then
			local heroId = (type(h.getHeroID) == "function") and (tonumber(h:getHeroID()) or 0) or (tonumber(h.heroId or h.HeroModelId) or 0)
			local dispName = h.displayName or h.name or h.Name
			if (not dispName or dispName == "") and heroId > 0 and HeroModel and HeroModel.items and HeroModel.items[heroId] then
				dispName = HeroModel.items[heroId].name
			end
			local isEnemy = (pos >= 7 and pos <= 12)
			if isEnemy then
				-- Với ải nhiều wave, tách khóa theo wave+pos để không ghi đè quái wave trước
				local eKey = string.format("%d_%d", sIdx, pos)
				stats.stageEnemyKeyMap[sIdx][pos] = eKey
			end
			local entry = ensureStatEntry(stats, pos, sIdx)
			if entry then
				if heroId > 0 then entry.heroId = heroId end
				if dispName and dispName ~= "" then entry.name = tostring(dispName) end
				if h.quality then entry.quality = tonumber(h.quality) or entry.quality end
				if h.tupo then entry.tupo = tonumber(h.tupo) or entry.tupo end
				if h.DemonFashionId then entry.fashionModelId = tonumber(h.DemonFashionId) or 0 end
				if type(h.getIsBoss) == "function" then
					entry.isBoss = (h:getIsBoss() == true)
				end
			end
		end
	end
end

-- Ghi nhận số liệu sát thương / hồi phục / gánh chịu từ kết quả 1 lượt tính (dùng chung cho cả đánh thường & Bỏ Qua)
function BattleData:recordFightRetStats(mFightRetData)
	if type(mFightRetData) ~= "table" then return end
	local stats = BattleData.game.lastBattleStats
	if not stats then return end
	local sIdx = (BattleData.battle and BattleData.battle.stageIdx) or stats.lastStageIdx or 1

	local rawRound = tonumber(mFightRetData.roundCount)
	local curRound = (rawRound and rawRound > 0) and rawRound or 1
	local totalR = (stats.stageBaseRounds or 0) + curRound
	if totalR > (stats.rounds or 0) then
		stats.rounds = totalR
	end
	local roundObj = ensureRoundStat(stats, totalR, sIdx, curRound)

	local hpAttr = FightEnum_FightAttr and FightEnum_FightAttr.hp or nil
	local damAttr = FightEnum_FightAttr and FightEnum_FightAttr.dam or nil

	local function recordBuffRecords(records, fallbackFromPos)
		if type(records) ~= "table" then return end
		for _, q in pairs(records) do
			if type(q) == "table" and q.attrType ~= nil and q.attrChangeValue ~= nil then
				if (hpAttr and q.attrType == hpAttr) or (damAttr and q.attrType == damAttr) then
					local val = tonumber(q.attrChangeValue) or 0
					if val ~= 0 then
						local toPos = tonumber(q.posID)
						local fromPos = tonumber(q.buffHeroPosID) or fallbackFromPos or toPos
						local toEntry, toIsAlly = ensureStatEntry(stats, toPos, sIdx)
						local fromEntry, fromIsAlly = ensureStatEntry(stats, fromPos, sIdx)
						if val < 0 then
							local absVal = -val
							addStatValue(roundObj, toEntry, toIsAlly, "tank", absVal)
							if fromEntry and (fromIsAlly ~= toIsAlly or fromPos ~= toPos) then
								addStatValue(roundObj, fromEntry, fromIsAlly, "dmg", absVal)
							end
						else
							if fromEntry and fromIsAlly == toIsAlly then
								addStatValue(roundObj, fromEntry, fromIsAlly, "heal", val)
							elseif toEntry then
								addStatValue(roundObj, toEntry, toIsAlly, "heal", val)
							end
						end
					end
				end
			end
		end
	end

	if type(mFightRetData.FightRecords) == "table" then
		for _, path in pairs(mFightRetData.FightRecords) do
			if type(path) == "table" then
				local fromPos = tonumber(path.posID)
				local fromEntry, fromIsAlly = ensureStatEntry(stats, fromPos, sIdx)
				local pathHp = tonumber(path.hp) or 0
				if pathHp > 0 and fromEntry then
					addStatValue(roundObj, fromEntry, fromIsAlly, "heal", pathHp)
				elseif pathHp < 0 and fromEntry then
					addStatValue(roundObj, fromEntry, fromIsAlly, "tank", -pathHp)
				end
				if type(path.AffectLists) == "table" then
					for _, q in pairs(path.AffectLists) do
						if type(q) == "table" then
							local toPos = tonumber(q.posID)
							local toEntry, toIsAlly = ensureStatEntry(stats, toPos, sIdx)
							local qHp = tonumber(q.hp) or 0
							if qHp < 0 then
								local absVal = -qHp
								if fromEntry and (fromIsAlly ~= toIsAlly or fromPos ~= toPos) then
									addStatValue(roundObj, fromEntry, fromIsAlly, "dmg", absVal)
								end
								addStatValue(roundObj, toEntry, toIsAlly, "tank", absVal)
							elseif qHp > 0 then
								if fromEntry and fromIsAlly == toIsAlly then
									addStatValue(roundObj, fromEntry, fromIsAlly, "heal", qHp)
								elseif toEntry then
									addStatValue(roundObj, toEntry, toIsAlly, "heal", qHp)
								end
							end
							recordBuffRecords(q.beforeCalcBuffRecords, fromPos)
							recordBuffRecords(q.afterCalcBuffRecords, fromPos)
						end
					end
				end
				recordBuffRecords(path.beforeCalcBuffRecords, fromPos)
				recordBuffRecords(path.afterCalcBuffRecords, fromPos)
			end
		end
	end

	recordBuffRecords(mFightRetData.beforeCalcBuffRecords, nil)
	recordBuffRecords(mFightRetData.afterCalcBuffRecords, nil)
end

function BattleData:getLastBattleStats()
	local stats = BattleData.game and BattleData.game.lastBattleStats
	if type(stats) ~= "table" then return nil end
	if next(stats.ally or {}) == nil and next(stats.enemy or {}) == nil then
		return nil
	end
	return stats
end

--记录战斗数据
function BattleData:recordStepData(data)
    if not BattleData.battle.records[BattleData.battle.stageIdx] then
        BattleData.battle.records[BattleData.battle.stageIdx] = {}
    end
    data.step = BattleData.stage.recordIdx
    table.insert(BattleData.battle.records[BattleData.battle.stageIdx] , data)
end

--将战斗记录转换成字符串
function BattleData:convertRecordsToString(callback)
	require("CSCommon.jsonlua")
    local string = _json._encode(BattleData.battle.records)
    BattleData:version({callback = function(data)
		hp = _json._encode(BattleData.battle.recordHP)
        string = string.format("{\"checkData\":%s,\"version\":\"%s\",\"configVersion\":\"%s\",\"hp\":%s,\"round\":%d}" , string , data.version, data.resVer , hp , bd.getBattleRoundMax())
        if callback then
            callback(string)
        end
    end})
end

--更新游戏速度
function BattleData:updateSpeed( ... )
	if BattleData.stage.nodeList then
	    for i , v in pairs(BattleData.stage.nodeList) do
	        if v.figure then
	            SkeletonAnimation.update({skeleton = v.figure , speed = BattleData.game.speed})
	        end
	    end
	end
end

--修改人物状态
function BattleData:fixNodeState(posId , state)
	local node = BattleData:findNodeByPos(posId)
	if node then
		if node.config.actionState ~= bd.BattleHeroState.eDead then
			--死亡之后不再改变状态
			node.config.actionState = state
		end
	end
end

--获取人物状态
function BattleData:getNodeState( posId )
	local node = BattleData:findNodeByPos(posId)
	if node then
		return node.config.actionState
	end
end
----------------------------------逻辑相关--------------------------------------
local function coreCalc_addList(idx , callback)
	table.insert(BattleData.stage.registeList , {
    	idx = idx,
    	callback = callback
    })
    --排序由小到大
    table.sort(BattleData.stage.registeList , function(v1,v2)
        return v1.idx < v2.idx
    end)
end

function BattleData:coreInitThread( ... )
	if bd.ThreadCalc and BattleData.game.LogicCore then
	    --重置统计计算
	    BattleData.stage.requestCount = 0
	    BattleData.stage.registeList = {}

	    local function findIdx_registeList(idx)
			for i , v in pairs(BattleData.stage.registeList) do
	            if idx == v.idx then
	            	local callback = v.callback
	                table.remove(BattleData.stage.registeList , i)
	                return callback
	            end
	        end
	        return nil
	    end
	    --注册刷新函数
	    local scene = BattleData.battle.layer
	    scene:unscheduleUpdate()
	    scene:scheduleUpdateWithPriorityLua(function(time)
	        --每次刷新都获取计算结果
	        local res = BattleData.game.LogicCore:checkResult()
	        if res then
	            for p , q in pairs(res) do
	            	local idx = tonumber(p)
	            	local callback = findIdx_registeList(idx)
	            	if callback then
	            		--回调结束后有可能已经释放资源
	                	callback(q , idx)
	            	else
	            		ui.showFlashView({text = TR("逻辑错误，存在未解析的数据！%d" , idx) , duration = 5})
	            	end
	            end
	        end
	    end, 0)

	    if not BattleData.battle.initThread then
			--初始化线程
			BattleData.game.LogicCore:init()
			BattleData.battle.initThread = true
		end
	else
		--单线程也要使用（用于步骤是否完成的计数）
		BattleData.stage.requestCount = 0
	end
end

--初始化战斗逻辑核心
--[[
	params:
		data
		callback	完成回调
	return:
		NULL
]]
function BattleData:coreInit(params)
	local prefSpeed = (LocalData and type(LocalData.getBattleSpeed) == "function") and (tonumber(LocalData:getBattleSpeed()) or 2) or 2
	local prefAuto = (LocalData and type(LocalData.getBattleAuto) == "function") and LocalData:getBattleAuto() or true
	--传入状态才会修改记录，未传则沿用设置默认状态
	if BattleData.battle.params.tuoguan.state ~= nil then
		BattleData.game.tuoguan = BattleData.battle.params.tuoguan.state
	else
		if prefAuto then
			BattleData.game.tuoguan = BattleTuoguanState.eJiasuTuoguan
		elseif prefSpeed >= 2 then
			BattleData.game.tuoguan = BattleTuoguanState.eJiasu
		else
			BattleData.game.tuoguan = BattleTuoguanState.eNormal
		end
	end
	--默认加速托管
	if BattleData.game.tuoguan == nil then
		BattleData.game.tuoguan = BattleTuoguanState.eJiasuTuoguan
	end
	BattleData.game.tuoguan_backup = nil
	--修改速度 (Hỗ trợ tốc độ mặc định x1 / x2 / x3 từ Cài Đặt)
	-- Bot override: cho phép tốc độ > 3 qua nút "Tốc độ" của bot.
	local spdOverride = tonumber(_G.__INU_BATTLE_SPEED)
	if spdOverride and spdOverride >= 1 then
		BattleData.game.speed = spdOverride
	elseif (BattleData.game.tuoguan == BattleTuoguanState.eJiasuTuoguan)
		or (BattleData.game.tuoguan == BattleTuoguanState.eJiasu) then
		BattleData.game.speed = math.max(1, prefSpeed)
	else
		BattleData.game.speed = (prefSpeed == 1) and bd.BattleSpeedOriginal or prefSpeed
	end

	--初始化战宠信息
	require("CSCommon.jsonlua")
	BattleData.stage.petData = BattleData.stage.petData or {}
	if params.data.petData and params.data.petData.friendsPets then
		BattleData.stage.petData.friendSkill = {}
		BattleData.stage.petData.friendsPets = params.data.petData.friendsPets
		local friendBuffList = type(params.data.petData.friendsPets.buffList) == "table" and params.data.petData.friendsPets.buffList or {}
		for k, v in pairs(friendBuffList) do
			BattleData.stage.petData.friendSkill[k] = {}
			local tmp  = string:split(v)
			if type(tmp) == "table" then
				for _, id in ipairs(tmp) do
					table.insert(BattleData.stage.petData.friendSkill[k], tonumber(id))
				end
			end
		end
	end
	if params.data.petData and params.data.petData.enemyPets then
		BattleData.stage.petData.enemySkill = {}
		BattleData.stage.petData.enemyPets = params.data.petData.enemyPets
		BattleData.stage.petData.pets = params.data.petData.pets
		local enemyBuffList = type(params.data.petData.enemyPets.buffList) == "table" and params.data.petData.enemyPets.buffList or {}
		for k, v in pairs(enemyBuffList) do
			BattleData.stage.petData.enemySkill[k] = {}
			local tmp  = string:split(v)
			if type(tmp) == "table" then
				for _, id in ipairs(tmp) do
					table.insert(BattleData.stage.petData.enemySkill[k], tonumber(id))
				end
			end
		end
	end

	--performWithDelay(BattleData.battle.layer, function ( ... )
		if bd.ThreadCalc and BattleData.game.LogicCore then
			local tmp = {
				heros = params.data.heros,
				teamData = params.data.teamData,
				round = bd.getBattleRoundMax(),
				randNums = params.data.randNums,
		        isPvP = params.data.isPvP,
		        petData = params.data.petData,
			}

			require("CSCommon.jsonlua")
		    local jsonString = _json._encode(tmp)

			BattleData.stage.requestCount = BattleData.stage.requestCount + 1
			BattleData.game.LogicCore:setup(BattleData.stage.requestCount , jsonString)
			coreCalc_addList(BattleData.stage.requestCount , function(reString)
		        local tmpTable = _json._decode(reString)
		        if tmpTable and params.callback then
		            params.callback(tmpTable.result , tmpTable.initData)
		        end
		    end)
		else
			--未使用多线程
			require("CSCommon.NewObject") --这里面加了对Lua搜索路径的处理
	        -- BattleCalc 战役数值计算(对外接口)测试
	        local BattleCalc = require("CSCommon.BattleCalc")
	        BattleData.stage.mBattleCalc = newObject(BattleCalc)
	        local result , initData = BattleData.stage.mBattleCalc:init(params.data.heros, params.data.teamData ,params.data.petData, bd.getBattleRoundMax(), params.data.randNums , params.data.isPvP)
	        if not result then
	            error("战斗初始化失败")
	        end

			if result and params.callback then
				params.callback()
			end
		end
	--end , 0)
end

--逻辑的跳过功能
--[[
	params:
		callback	完成回调
	return:
		NULL
]]
function BattleData:coreSkip(params)
	--战斗记录
	if not BattleData.battle.records then
		BattleData.battle.records = {}
	end
	if not BattleData.stage.recordIdx then
		BattleData.stage.recordIdx = 0
	end
	BattleData.stage.recordIdx = BattleData.stage.recordIdx + 1
	BattleData:recordStepData({skip = true})

	local targetStage = BattleData.stage
	local function finalizeSkip(finishVal)
		if targetStage then
			targetStage._skipCalculating = false
		end
		if BattleData.stage ~= targetStage then
			return
		end
		if finishVal.round ~= nil then
			BattleData:setRound(finishVal.round)
		end
		if finishVal.step ~= nil then
			BattleData:setStep(finishVal.step)
		end

		-- Only advance uninitialized remaining stages if the current stage was won
		if finishVal.value == true and BattleData.battle and BattleData.battle.data then
			while BattleData.battle.stageIdx < #BattleData.battle.data do
				BattleData.stage.recordIdx = 1
				BattleData.battle.stageIdx = BattleData.battle.stageIdx + 1
				BattleData:recordStepData({skip = true})
			end
		end

		BattleData.stage.BattleFinishValue = finishVal
		if params and params.callback then
			params.callback(BattleData.stage.BattleFinishValue)
		end
	end

	if targetStage and targetStage.mBattleCalc and not (bd.ThreadCalc and BattleData.game.LogicCore) then
		targetStage._skipCalculating = true
		local calc = targetStage.mBattleCalc
		local iter = 0
		local maxSkipIter = 2500
		local finishVal = nil

		local function stepChunk()
			local chunkStart = os.clock()
			local chunkSteps = 0
			while iter < maxSkipIter and chunkSteps < 20 do
				iter = iter + 1
				chunkSteps = chunkSteps + 1
				local okStep, mFightRetData = pcall(calc.fightATimes, calc, {autoPlay = true})
				if not okStep then
					pcall(collectgarbage, "restart")
					break
				end
				if mFightRetData then
					BattleData:recordFightRetStats(mFightRetData)
					if (mFightRetData.isWin ~= nil) or (mFightRetData.resultType ~= nil) then
						finishVal = {
							value = (mFightRetData.isWin == true),
							type = mFightRetData.resultType,
							round = mFightRetData.roundCount,
							step = mFightRetData.fightCount,
						}
						return true
					end
				else
					break
				end
				if (os.clock() - chunkStart) >= 0.012 then
					break
				end
			end
			if iter >= maxSkipIter or finishVal ~= nil then
				return true
			end
			return false
		end

		local function buildFallbackResult()
			if finishVal then
				return finishVal
			end
			local friendsAlive = (calc.mBattleMatrix and calc.mBattleMatrix.getAllAliveHeros) and #calc.mBattleMatrix:getAllAliveHeros(1) or 0
			local enemyAlive = (calc.mBattleMatrix and calc.mBattleMatrix.getAllAliveHeros) and #calc.mBattleMatrix:getAllAliveHeros(-1) or 0
			return {
				value = (friendsAlive > enemyAlive),
				round = targetStage.mRound or calc.mCurRoundCount or 0,
				step = targetStage.mStep or calc.mCurFightCount or 0,
			}
		end

		-- Fast path: if battle concludes within the first 12ms slice, resolve immediately
		if stepChunk() then
			finalizeSkip(buildFallbackResult())
			return
		end

		-- Otherwise yield across frames so Fengari/JS never freezes the tab
		local scheduler = cc.Director:getInstance():getScheduler()
		local handle = nil
		handle = scheduler:scheduleScriptFunc(function()
			if BattleData.stage ~= targetStage or not BattleData.battle or not BattleData.battle.layer or tolua.isnull(BattleData.battle.layer) then
				if handle then
					scheduler:unscheduleScriptEntry(handle)
					handle = nil
				end
				if targetStage then
					targetStage._skipCalculating = false
				end
				return
			end
			if stepChunk() then
				if handle then
					scheduler:unscheduleScriptEntry(handle)
					handle = nil
				end
				finalizeSkip(buildFallbackResult())
			end
		end, 0, false)
	else
		local serverWin = BattleData.battle and BattleData.battle.params and BattleData.battle.params.data and BattleData.battle.params.data.IsWinFight
		local finishVal = { value = (serverWin == 1) }
		if finishVal.value == true and BattleData.battle and BattleData.battle.data then
			while BattleData.battle.stageIdx < #BattleData.battle.data do
				BattleData.stage.recordIdx = 1
				BattleData.battle.stageIdx = BattleData.battle.stageIdx + 1
				BattleData:recordStepData({skip = true})
			end
		end
		finalizeSkip(finishVal)
	end
end

--逻辑获取下一步数据
--[[
	params:
		posId		使用技能的位置id
		beforeCB  	计数累加完成的回调（会在callback之前执行）
		callback	完成回调
	return:
		NULL
]]
function BattleData:coreNext(params)
	--战斗记录
	if not BattleData.battle.records then
		BattleData.battle.records = {}
	end
	if not BattleData.stage.recordIdx then
		BattleData.stage.recordIdx = 0
	end
	BattleData.stage.recordIdx = BattleData.stage.recordIdx + 1

	--构造记录结构
	local tmpRecord = {}
	if params.posId then
		tmpRecord.posID = params.posId
	end
	--当tuoguan_backup为空表示入场状态，需要记录一次
	if (BattleData.game.tuoguan_backup == nil) or
		(bd.convertTuoguanState(BattleData.game.tuoguan) ~= bd.convertTuoguanState(BattleData.game.tuoguan_backup)) then
		tmpRecord.afk = bd.convertTuoguanState(BattleData.game.tuoguan)
		BattleData.game.tuoguan_backup = BattleData.game.tuoguan
	end
	if table.nums(tmpRecord) > 0 then
		BattleData:recordStepData(tmpRecord)
	end

    --解析返回参数
    local function parseRetData(mFightRetData)
        if (mFightRetData) then
            --记录当前步骤
            BattleData:setRound(mFightRetData.roundCount)
            BattleData:setStep(mFightRetData.fightCount)
            BattleData:recordFightRetStats(mFightRetData)

            local res = {}
            if (mFightRetData.FightRecords) then
                local path = mFightRetData.FightRecords[1]
                --动作数据
                local action = {}
                --攻击者id
                action.fromPos = path.posID
                --技能id
                action.skillId = path.SkillID
                --攻击者怒气变化
                action.rage = path.rp
                --攻击者生命变化
                action.hp = path.hp
                --攻击效果
                action.affect = {}
                if not path.AffectLists then
                    path.AffectLists = {
                        {
                            posID = path.posID,
                        },
                    }
                end
                if path.AffectLists then
                    for p , q in pairs(path.AffectLists) do
                        --攻击类型
                        local target = {}
                        target.effect = q.effect    --攻击类型
                        target.hp = q.hp            --造成的伤害
                        target.toPos = q.posID      --目标id
                        target.rage = q.rp          --怒气
                        --受击者的buff效果
                        target.beforeStateList = convertBuffState(q.beforeCalcBuffRecords)
                        target.afterStateList = convertBuffState(q.afterCalcBuffRecords)
                        table.insert(action.affect , target)
                    end
                end
                --攻击者的buff效果
                action.beforeStateList = convertBuffState(path.beforeCalcBuffRecords)
                action.afterStateList = convertBuffState(path.afterCalcBuffRecords)
                res.action = action
            else
            	local function findPetId(records)
            		local petId, buffID
            		if records then
	            		for i , v in pairs(records) do
	            			if v.buffHeroPosID == bd.BattleTeamPet then
	            				petId = bd.BattleTeamPet
	            				buffID = v.buffID
	            				break
	            			elseif v.buffHeroPosID == bd.BattleEnemyPet then
	            				petId = bd.BattleEnemyPet
	            				buffID = v.buffID
	            				break
	            			end
	            		end
	            	end
	            	return petId, buffID
            	end
            	local stateList = convertBuffState(mFightRetData.beforeCalcBuffRecords)
            	local petId, buffID = findPetId(mFightRetData.beforeCalcBuffRecords)
            	if not petId then
            		stateList = convertBuffState(mFightRetData.afterCalcBuffRecords)
            		petId, buffID = findPetId(mFightRetData.afterCalcBuffRecords)
            		mFightRetData.afterCalcBuffRecords = nil
            	else
            		mFightRetData.beforeCalcBuffRecords = nil
            	end

        		if petId then
        			local action = {
						fromPos   = petId,
						buffID    = buffID,
						stateList = stateList,
        			}
        			local pet

        			local function find_(t, pets)
        				for i, v in pairs(t) do
        					if i == BattleData.stage.round then
        						pet = pets[i]
        						if pet then
            						action.buffList = v
            						action.heroSlotID = pet:getPet2HeroSlotID()
            						action.modelID = pet:getHeroID()
            					end
        					end
        				end
        			end
        			if petId == bd.BattleTeamPet then
        				find_(BattleData.stage.petData.friendSkill
        					, BattleData.stage.petData.friendsPets.pets)
        			elseif petId == bd.BattleEnemyPet then
        				find_(BattleData.stage.petData.enemySkill
        					, BattleData.stage.petData.enemyPets.pets)
        			end
        			if pet then
        				res.action = action
        			end
        		end
            end

            --独立buff
            res.beforeStateList = convertBuffState(mFightRetData.beforeCalcBuffRecords)
            res.afterStateList = convertBuffState(mFightRetData.afterCalcBuffRecords)

            --战斗结果
            res.result = {value= mFightRetData.isWin , type = mFightRetData.resultType}
            --战斗错误检查
            res.state = mFightRetData.invokeErrorStatus
            --本次死亡的posId
            res.dead = mFightRetData.deadHeros or {}

            --标记战斗结束
            if mFightRetData.isWin ~= nil then
                BattleData.stage.BattleFinishValue = res.result
            end
            return res
        else
            return nil
        end
    end

    --performWithDelay(BattleData.battle.layer, function ( ... )
	    --判断是否启用多线程
		if bd.ThreadCalc and BattleData.game.LogicCore then
			local tmp = {
				autoPlay = (not params.posId) and bd.convertTuoguanState(BattleData.game.tuoguan),
				skill = params.posId and {posID = params.posId} or nil,
			}

			require("CSCommon.jsonlua")
		    local jsonString = _json._encode(tmp)

			BattleData.stage.requestCount = BattleData.stage.requestCount + 1
			if params.beforeCB then
				params.beforeCB(BattleData.stage.requestCount)
			end
			BattleData.game.LogicCore:nextStep(BattleData.stage.requestCount , jsonString)
			coreCalc_addList(BattleData.stage.requestCount , function(reString , requestId)
				local tmpTable = _json._decode(reString)
		        if params.callback then
		            params.callback(parseRetData(tmpTable) , requestId)
		        end
			end)
		else
			--计算战斗结果
			BattleData.stage.requestCount = BattleData.stage.requestCount + 1
	        local mFightRetData = BattleData.stage.mBattleCalc:fightATimes({autoPlay = (not params.posId) and bd.convertTuoguanState(BattleData.game.tuoguan) ,
	        	skill = params.posId and {posID = params.posId} or nil})
	        if params.beforeCB then
				params.beforeCB(BattleData.stage.requestCount)
			end
	        if params.callback then
	            params.callback(parseRetData(mFightRetData) , BattleData.stage.requestCount)
	        end
		end
	--end , 0)
end

--逻辑版本号
--[[
	params:
		callback	完成回调
	return:
		NULL
]]
function BattleData:version(params)
	--performWithDelay(BattleData.battle.layer, function ( ... )
		if bd.ThreadCalc and BattleData.game.LogicCore then
			BattleData.stage.requestCount = BattleData.stage.requestCount + 1
			BattleData.game.LogicCore:version(BattleData.stage.requestCount)
			coreCalc_addList(BattleData.stage.requestCount , function(reString)
				local tmpTable = _json._decode(reString)
		        if tmpTable and params.callback then
		            params.callback(tmpTable)
		        end
			end)
		else
			local version = BattleData.stage.mBattleCalc:getVersion()
			local resVer = BattleData.stage.mBattleCalc:getConfigVersion()
	        if params.callback then
	            params.callback({version = version , resVer = resVer})
	        end
		end
	--end , 0)
end

--逻辑获取生命
--[[
	params:
		callback	完成回调
	return:
		NULL
]]
function BattleData:hpRage(params)
	--performWithDelay(BattleData.battle.layer, function ( ... )
		if bd.ThreadCalc and BattleData.game.LogicCore then
			BattleData.stage.requestCount = BattleData.stage.requestCount + 1
			BattleData.game.LogicCore:hpRage(BattleData.stage.requestCount)
			coreCalc_addList(BattleData.stage.requestCount , function(reString)
				local tmpTable = _json._decode(reString)
		        if tmpTable and params.callback then
		        	local tmpData = {}
		        	for i , v in pairs(tmpTable) do
		        		local tmp = {
			                PosId = i,
			                HP = v.hp,
			                RP = v.rage,
			            }
			            table.insert(tmpData , tmp)
		        	end
		            params.callback(tmpData)
		        end
			end)
		else
	        local tmpData = {}
	        for i ,v in pairs(BattleData.stage.mBattleCalc.mHeros) do
	            local tmp = {
	                PosId = i,
	                HP = v:getHP(),
	                RP = v:getRP(),
	            }
	            table.insert(tmpData , tmp)
	        end

	        if params.callback then
	            params.callback(tmpData)
	        end
		end
	--end , 0)
end