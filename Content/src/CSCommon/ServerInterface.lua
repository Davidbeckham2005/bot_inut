--[[
--    文件名：ServerInterface
--    描述：服务端调用Lua接口封装
--    创建人：饶建华
--    创建时间：2014-07-09 17:38
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

--增加TR定义[多语言处理](服务端中的TR可能未定义)
if TR == nil then
    function TR(srcStr)
        return srcStr
    end
end

require("Config.HeroModel")
require("CSCommon.NewObject")
local Hero = require("CSCommon.Hero") --英雄模块(对外模块接口)
local BattleCalc = require("CSCommon.BattleCalc") --战役计算模块(对外模块接口)

--- 初始化一次战役(每个用户的每次战役调用一次此接口)
-- @param heros 友敌双方英雄数据(结构见BattleCalc模块)
-- @param teamData 决定哪方优先出手所需要的参数(结构见BattleCalc模块)
-- @param maxRoundCount 最大战斗回合数
-- @param randomKey 产生随机数使用的种子参数(服务端先产生此值并传入;客户端接收服务端传过来的相对应的值并传入;需保证客户端与服务端的值一致)
-- 1)返回初始化后的战役模块 2)是否初始化成功(成功后，mBattleCalc才有效)
function InitABattle(heros, teamData, maxRoundCount, randomKey)
    local mBattleCalc = newObject(BattleCalc) --产生一个战役模块实例

    --调用战役初始化接口
    local isInitSuccess = mBattleCalc:init(heros, teamData, maxRoundCount, randomKey)

    return mBattleCalc, isInitSuccess
end

--- 战斗一个回合调用一次(详见BattleCalc:fightATimes)
-- @param battleCalc InitABattle返回的mBattleCalc
-- @param param (参见BattleCalc:fightATimes)
-- 如果战役已经结束，则返回nil;否则返回FightRetData结构
function FightATimes(battleCalc, param)
    return battleCalc:fightATimes(param)
end

--- 产生指定个数的英雄实例
-- @param count 需要实例化的个数
-- 返回实例化后的英雄(详见newObject说明)
function CreateHeros(count)
    local mHeros = newObject(Hero, count)

    --若只产生1个英雄，则直接返回该英雄实例
    --若产生多个英雄，则返回英雄实例数组
    return mHeros
end

--初始化战斗数据
--formationData 		服务器端返回数据
function ConvertDataToBattleData(formationData)
	local function createHero(m_hero , v)
		m_hero:setHP(v.HP)
		m_hero:setHPTotal(v.TotalHp)
        m_hero:setAP(v.AP)
        m_hero:setDEF(v.DEF)
        m_hero:setRP(v.RP)

        m_hero:setHIT(v.HIT/100)
        m_hero:setDOD(v.DOD/100)
        m_hero:setCRI(v.CRI/100)
        m_hero:setTEN(v.TEN/100)
        m_hero:setBLO(v.BLO/100)
        m_hero:setBOG(v.BOG/100)
        m_hero:setCRID(v.CRId/100)
        m_hero:setTEND(v.TEND/100)
        m_hero:setNAID(v.NAId)
        m_hero:setRAID(v.RAId)

        m_hero:setHeroID(v.HeroModelId)
        if v.NpcName and v.NpcName ~= "" then
        	m_hero.displayName = v.NpcName
        end
        if v.Quality ~= 0 then
        	m_hero.quality = v.Quality
        end

        m_hero.mCurrentFightAttributes.dam = v.DAM --伤害值
        --m_hero.mCurrentFightAttributes.apr = v.APR/10000 --攻击加成%
        --m_hero.mCurrentFightAttributes.hpr = v.HPR/10000 --生命加成%
        --m_hero.mCurrentFightAttributes.defr = v.DEFR/10000 --防御加成%
        m_hero.mCurrentFightAttributes.cp = v.CP --治疗值
        m_hero.mCurrentFightAttributes.bcp = v.BCP --被治疗值
        m_hero.mCurrentFightAttributes.cpr = v.CPR/10000 --治疗率%
        m_hero.mCurrentFightAttributes.bcpr = v.BCPR/10000 --被治疗率%
        m_hero.mCurrentFightAttributes.damadd = v.DAMADD --伤害加成
        m_hero.mCurrentFightAttributes.damcut = v.DAMCUT --伤害减免
        m_hero.mCurrentFightAttributes.damaddr = v.DAMADDR/10000 --伤害加成%
        m_hero.mCurrentFightAttributes.damcutr = v.DAMCUTR/10000 --伤害减免%

        m_hero:setHeroCountry(v.RaceId)

        m_hero:setHeroCountryRxdamaddr(Hero_Country.eA , (v.RADAMADDR or 0)/10000)
        m_hero:setHeroCountryRxdamcutr(Hero_Country.eA , (v.RADAMCUTR or 0)/10000)

        m_hero:setHeroCountryRxdamaddr(Hero_Country.eB , (v.RBDAMADDR or 0)/10000)
        m_hero:setHeroCountryRxdamcutr(Hero_Country.eB , (v.RBDAMCUTR or 0)/10000)

        m_hero:setHeroCountryRxdamaddr(Hero_Country.eC , (v.RCDAMADDR or 0)/10000)
        m_hero:setHeroCountryRxdamcutr(Hero_Country.eC , (v.RCDAMCUTR or 0)/10000)

        m_hero.talBuffList = v.BuffList
        m_hero:setIsBoss(v.IsBoss or false)

        if v.BodyTypeR then
        	m_hero.scale = v.BodyTypeR/10000
        else
        	m_hero.scale = 1
        end
        if v.Step then
        	m_hero.tupo = v.Step
        end
        if v.RebornId then
        	m_hero.rebirth = RebornLvModel.items[v.RebornId].rebornNum
        end
        m_hero.DemonLv = v.DemonLv
        m_hero.DemonFashionId = v.DemonFashionId

        m_hero.figurePic = v.LargePic
	end
	local result = {}
	for p , q in pairs(formationData.FightObjs) do
		local mHeros = newObject(Hero, 12)      --详见newObject说明

    	for i , v in pairs(q.Heros) do
			if next(v) ~= nil then
				createHero(mHeros[i] , v)
	       	else
	       		mHeros[i] = nil
	       	end
    	end

    	local teamData = {
		    friendsData = { --友方数据
		        fsp = q.TeamData[1].Fsp, --先攻值
		        fap = q.TeamData[1].Fap, --战力值
		    },
		    enemyData = { --敌方数据
		        fsp = q.TeamData[2].Fsp, --先攻值
		        fap = q.TeamData[2].Fap, --战力值
		    },
		}

		local petData = {}
        --存在战宠
        if q.Pets and next(q.Pets) ~= nil then
            local function insert_one(t, i, v)
                if v and next(v) ~= nil then
                    local pet = newObject(Hero)
                    createHero(pet, v)
                    pet:setPet2HeroSlotID(v.FormationId)

                    t.fsp = t.fsp + v.FSP
                    t.pets[i] = pet
                    t.buffList[i] = v.BuffList
                    -- table.insert(t.buffList, cjson.encode({tostring(v.BuffList)}))
                else
                    t.pets[i] = nil
                    t.buffList[i] = nil
                end
            end

            petData.friendsPets = {
                pets     = {},
                buffList = {},
                fsp      = 0,
            }
            for i = 1, 6 do
                local v = q.Pets[i]
                insert_one(petData.friendsPets, i, v)
            end
            if next(petData.friendsPets.pets) == nil then
                petData.friendsPets = nil
            end

            petData.enemyPets = {
                pets     = {},
                buffList = {},
                fsp      = 0,
            }
            for i = 7, 12 do
                local v = q.Pets[i]
                insert_one(petData.enemyPets, i - 6, v)
            end
            if next(petData.enemyPets.pets) == nil then
                petData.enemyPets = nil
            end
        end

    	table.insert(result , {heros = mHeros ,
    		randNums = q.RandNum ,
    		teamData = teamData,
    		isPvP = q.IsPVP,
    		petData = petData,
    	})
	end
	return result , formationData.Condition , formationData.TreasureId
end

-- 客户端使用托管方式进行一次战役计算
function ClientBattleCallOnce(battleInitData)
	local bBattleResult = false

	local mBattleCalc = newObject(BattleCalc)
    local bInitSuccess, mFightRetData = mBattleCalc:init(battleInitData.heros, battleInitData.teamData, 30, battleInitData.randNums, battleInitData.isPvP)
    if not bInitSuccess then
    	--初始化失败
    	return bBattleResult
    end

    local BattleFinishValue = nil
    while(true) do
        mFightRetData = mBattleCalc:fightATimes({autoPlay = true})
        if (mFightRetData) then
            if (mFightRetData.isWin ~= nil) or (mFightRetData.resultType ~= nil) then
                if mFightRetData.isWin then
                	--战斗胜利
                	bBattleResult = true
                end
                break
            end
        else
            break
        end
    end

	return bBattleResult
end

-- 客户端使用托管方式直接计算出战斗结果的接口
-- @param formationData 		服务器端返回的数据
-- 返回战斗结果是成功还是失败(true-成功;否则失败)
function ClientBattleTest(formationData)
	local bBattleResult = false

	-- 构造和获取战斗所需数据
	local battleInitDatas , _ , _ = ConvertDataToBattleData(formationData)

	for i, v in ipairs(battleInitDatas) do
		-- 客户端使用托管方式进行一次战役计算
    	bBattleResult = ClientBattleCallOnce(v)
    	if not bBattleResult then
    		--一次战役失败(整场战役都失败)
    		break
    	end
	end

	return bBattleResult
end

--本地校验 通过生命判断
function FuncCheckHP(string_server , string_loacl)
	if not string_server or not string_loacl then
		return true
	end
    require("CSCommon.jsonlua")
    local serverData = _json._decode(string_server)
    local localData = _json._decode(string_loacl)
    if #serverData ~= #localData then
        --dump("战斗场次不同 ， 服务器"..#serverData.." 本地"..#localData)
        return false
    end
    for i , v in pairs(serverData) do
        for p , q in pairs(v) do
            if q.PosId == localData[i][p].PosId then
             	if q.HP == localData[i][p].HP then
           		else
                	--dump("第"..i.."场第"..p.."位数据不同！！！！")
                	return false
                end
            end
        end
        --dump("第"..i.."场校验结束")
    end
    return true
end

-- string_server 服务器端传给客户端的初始数据
-- string_client 客户端返回给服务器端的玩家操作数据（string)
-- return @1 战斗胜利还是失败 @2 当前生命值 @3 战斗内部错误码(当校验不一致时，服务端记录此值，以供分析错误使用) @4 客户端版本号 @5 服务端版本号
--[[
"校验初始化失败！"   1
"战斗逻辑版本号不对"  2
"校验失败！"  3
"生命校验不正确"  4
"资源版本号不正确  5"
--]]
function CheckBattleResult(string_server , string_client)
	require("CSCommon.jsonlua")
	local ret3 = 0x00000000
	local battleData
	if type(string_server) == "string" then
		local jsonData = _json._decode(string_server)
		battleData , _ , _  = ConvertDataToBattleData(jsonData)
	else
		battleData = string_server
	end

	local cData = _json._decode(string_client)
	local parseData = cData.checkData or cData
	local version = cData.version
	local checkHP = cData.hp
	local configVersion = cData.configVersion
	local maxRound = cData.round or 30
	local tmpHpData = {}
    for idx ,battle in pairs(battleData) do
        -- BattleCalc 战役数值计算(对外接口)测试
		local mBattleCalc = newObject(BattleCalc)
        local result = mBattleCalc:init(battle.heros,battle.teamData ,battle.petData , maxRound, battle.randNums , battle.isPvP)
        if not result then
            -- print("校验初始化失败！")
            ret3 = -0x80000000 + ret3
            return 1, nil, ret3
        end

        if version and version ~= mBattleCalc:getVersion() then
        	ret3 = -0x01000000 + ret3
        	return 2, nil, ret3, version, mBattleCalc:getVersion()
        end

        if configVersion and configVersion ~= mBattleCalc:getConfigVersion() then
        	return 5 , nil , ret3 , configVersion , mBattleCalc:getConfigVersion()
        end

        local function getBattleResult(pData)
        	if not pData then
        		-- print("无战斗数据"..idx)
        		ret3 = -0x00000100 + ret3
        		return 1
        	end
	        local stepCount = 1         --当前步骤(执行次数)
	        local tuoguanState = nil    --托管状态
	        local tiaoguoState = nil    --跳过状态
	        while(true) do
	            local skill = nil
	            if tiaoguoState == true then
	                tuoguanState = true
	            else
	                for i ,v in pairs(pData) do
	                    if v.step == stepCount then
                    		if v.afk ~= nil then
	                            tuoguanState = v.afk
	                        end
	                        if v.skip ~= nil then
	                            tiaoguoState = v.skip
	                        end
	                        if v.posID ~= nil then
	                            skill = {posID = v.posID}
	                        end
	                        break
	                    end
	                end
	            end

                if tiaoguoState == true then
                    tuoguanState = true
                end
	            local mFightRetData = mBattleCalc:fightATimes({autoPlay = (not skill) and tuoguanState , skill = skill})
	            stepCount = stepCount + 1
	            if (mFightRetData) then
	                if (mFightRetData.isWin ~= nil) or (mFightRetData.resultType ~= nil) then
	                    --finish
	                    ret3 = -0x00000010 + ret3
	                    if mFightRetData.isWin then
	                    	--战斗胜利，最高位加1
	                    	ret3 = -0x10000000 + ret3
	                    end
	                    return mFightRetData.isWin
	                end
	            else
	                -- print("校验失败！校验过程出错！")
	                ret3 = -0x00000001 + ret3
	                return 1
	            end
	        end
	    end
	    --单独一场的反馈数据
	    local output = getBattleResult(parseData[idx])
	    if type(output) ~= "boolean" then
	    	ret3 = -0x00100000 + ret3
	    	return 3, nil, ret3
	    end
	    --记录单场的生命
	    local tmpData = {}
        for i ,v in pairs(mBattleCalc.mHeros) do
        	local tmp = {
        		PosId = i,
        		HP = v:getHP(),
        		RP = v:getRP(),
        	}
        	table.insert(tmpData , tmp)
 		end
 		table.insert(tmpHpData , tmpData)

 		--判断战斗是否结束
	    if idx < #(parseData) then
	    	if output == false then
	    		local outputString = _json._encode(tmpHpData)
	    		ret3 = -0x00010000 + ret3

	    		if checkHP then
	    			checkHP = _json._encode(checkHP)
	    		end
	    		return false , checkHP , outputString, ret3
	 		end
	 	else
	 		local outputString = _json._encode(tmpHpData)
	 		ret3 = -0x00001000 + ret3

	 		if checkHP then
	 			checkHP = _json._encode(checkHP)
	 		end
    		return output , checkHP , outputString, ret3
	    end
    end
    return 3, nil, ret3
end