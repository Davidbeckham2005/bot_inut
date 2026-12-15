--[[
--    文件名：BattleCalc
--    描述：战役计算模块(对外模块接口)
--    创建人：饶建华
--    创建时间：2014-03-24 16:39
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--    项目：犬夜叉
--
--    致逆向人员：请尊重当地法律及游戏知识产权，谢谢！
--    若有兴趣，请联系并加入我们： sunjing@moqikaka.com
--]]

local BattleCalc = {
    --------------------
    --PVE
    mPVEHeroAttackFriendsOrder = {1, 2, 3, 4, 5, 6}, --我方英雄攻击顺序表(slotID)
    mPVEHeroAttackEnemyOrder = {9, 8, 7, 12, 11, 10}, --敌方英雄攻击顺序表(slotID)
    --PVP
    mPVPHeroAttackFriendsOrder = {1, 2, 3, 4, 5, 6}, --我方英雄攻击顺序表(slotID)
    mPVPHeroAttackEnemyOrder = {7, 8, 9, 10, 11, 12}, --敌方英雄攻击顺序表(slotID)
    --------------------
    mHeroAttackFriendsOrder = {}, --我方英雄攻击顺序表(slotID)
    mHeroAttackFriendsOrderIdx = 1, --我方英雄攻击顺序表索引值(指示我方英雄当前该哪个开始进攻)
    mHeroAttackEnemyOrder = {}, --敌方英雄攻击顺序表(slotID)
    mHeroAttackEnemyOrderIdx = 1, --敌方英雄攻击顺序表索引值(指示敌方英雄当前该哪个开始进攻)
    mIsFriendsAttack = nil, --指示当前攻击方(初始值由mIsFriendsAttackPriority确定)
    mIsFriendsAttackPriority = nil, --指示哪方优先攻击(由teamData确定)
    mInited = false, --指示是否已经初始化过
    mFirstFight = true, --指示是否为第一次调用战斗接口(BattleCalc:fightATimes)
    mCalcEffectDodge = false, --指示计算结果是否为”闪避“
    mBuffAttackValid = true, --指示攻击类(攻击、普攻、技攻)BUFF是否可以被执行
    mBuffBeAttackedValid = true, --指示被攻击类(被攻击、被普攻、被技攻)BUFF是否可以被执行
    mContinuousAttackBuffTypeExcludeTable = nil, --指示连续攻击时，需要排除的BUFF类型(不执行相应的BUFF)
    mAllAddValueTypeTable = {}, --所有提升属性类型表
    mNeedRemoveBuffNodeHeros = nil, --需要进行Buff移除检测的英雄表

    ---------------------
    --针对团队的开场触发天赋相关信息
    --mTeamTal = {friends = {}, enemy = {}}, --当某一团队天赋ID执行过，则记录下来，如：ID = 2004200 self.mTeamTal.friends[ID] = true

    --针对英雄的开场触发天赋相关信息
    mHeroTal = {}, --self.mHeroTal[PosID][ID]

    mVersion = "201703230001", --战斗模块版本号(战斗模块每修改一次，版本号相应的修改一次)
}

--[[
-- 注意：避免直接使用默认实例，使用时，需要用newObject产生实体;用法如：
-- local mBattleCalc = newObject(BattleCalc)
--]]

require("CSCommon.NewObject") --将各种类实例化出实体
require("Config.SystemVersionNumber") --配置文件版本号
local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测
local BattleMatrix = require("CSCommon.BattleMatrix") --战役矩阵
local FightRetData = require("CSCommon.FightRetData") --每个战斗回合的返回数据结构
local mFight = require("CSCommon.Fight") --具体的战斗模块
local mFightBuffModel = require("CSCommon.FightBuffModel") --战斗BUFF模型处理
local CreateRandom = require("CSCommon.LMMath.CreateRandom") --产生伪随机数
local BattleCheck = require("CSCommon.BattleCheck") --战役客户端和服务端调用一致性检测相关功能
local Pets = require("CSCommon.Pets") --宠物数据及相关操作
local ShadowHeros = require("CSCommon.ShadowHeros") --影子英雄管理

local locSystemVersionNumber = SystemVersionNumber


--- 战役阵容的初始化
-- @param heros 友敌双方英雄数据(结构见下方)
-- @param sdwHeros 影子英雄数据(结构同heros)
-- @param teamData 团队公共数据[如：决定哪方优先出手所需要的参数(结构见下方)等]
-- @param petsData 宠物数据(结构见下方)
-- @param maxRoundCount 最大战斗回合数
-- @param randomKey 产生随机数使用的种子参数(服务端先产生此值并传入;客户端接收服务端传过来的相对应的值并传入;需保证客户端与服务端的值一致)
-- @param bPvpOrPve 指示是PVP还是PVE战斗(true为PVP;否则为PVE)
-- 1)初始化成功返回true;否则返回false 2)若初始化成功，则返回FightRetData结构
--
-- 注意：每个传入的hero对象都要在战斗计算逻辑里面使用newObject新生成一个对象来使用，以此来设置元表控制属性存取;
--      若不进行newObject，则可能在存取属性时出问题(已见过表现为属性值实际存储表为空，导致获取到的数据为0)
--
--[[
--服务端randomKey值的生成示例：
-- local mRandom = require("CSCommon.LMMath.Random")
-- mRandom:init()
-- ...
-- local randomKey = mRandom:getRandom(0, 1e9 - 1)
--]]
--[[ heros 结构(对外)
-- {Hero1, Hero2, Hero3, Hero4, Hero5,   Hero6, Hero7, Hero8, Hero9, Hero10}
-- 若某个位置无英雄，则用nil代替，如：
-- {Hero1, Hero2,   nil,   nil, Hero5,   Hero6,   nil, Hero8, Hero9,    nil}
-- friends                        |  enemy
-- +---+---+                      |  +---+---+
-- | 4 | 1 |                      |  | 7 | 10|
-- +---+---+                      |  +---+---+
-- | 5 | 2 |                      |  | 8 | 11|
-- +---+---+                      |  +---+---+
-- | 6 | 3 |                      |  | 9 | 12|
-- +---+---+                      |  +---+---+
--]]
--[[
teamData = {
    -----------------------------
    --决定哪方优先出手所需要的参数
    friendsData = { --友方数据
        fsp = nil, --先攻值
        fap = nil, --战力值
    },
    enemyData = { --敌方数据
        fsp = nil, --先攻值
        fap = nil, --战力值
    },
    -----------------------------
    --
}
--]]
--[[
--战宠数据
petsData = {
    --注意事项：
    --    pets 和 buffList 要存在一一对应关系，以回合执行顺序为序传入
    --    BUFF目标不能为：单体、后排单体、直线、溅射范围 等

    --我方战宠数据
    friendsPets = {
        pets = <hero对象组;如 BattleCalc:init 中的heros结构[数量有差异]>, --战宠对象数组
        buffList = "..", --BUFF列表(每个回合结束后执行)
        fsp = nil, --先攻值(确定两只战宠的出手顺序)
        pet = <hero对象>, --战宠对象(传入时为nil即可，这个保留为程序内部使用)
    },
    --敌方战宠数据
    enemyPets = {
        pets = <hero对象组;如 BattleCalc:init 中的heros结构[数量有差异]>, --战宠对象数组
        buffList = "..", --BUFF列表(每个回合结束后执行)
        fsp = nil, --先攻值(确定两只战宠的出手顺序)
        pet = <hero对象>, --战宠对象(传入时为nil即可，这个保留为程序内部使用)
    },
}
--]]
--function BattleCalc:init(heros, sdwHeros, teamData, petsData, maxRoundCount, randomKey, bPvpOrPve)
function BattleCalc:init(heros, teamData, petsData, maxRoundCount, randomKey, bPvpOrPve)
    if self.mInited then
        --已经初始化过，再次初始化时失败
        return false
    end

    self.mInited = true --标识已经初始化过

    heros = heros or {}
    sdwHeros = sdwHeros or {}

    --是否存在影子英雄
    local haveShadow = (#sdwHeros ~= 0)
    --是否允许缓存功能(不存在影子英雄则启用缓存功能)
    local enableCache = not haveShadow

    --产生影子英雄管理实例
    self.mShadowHeros = newObject(ShadowHeros)
    --- 处理影子英雄和真身之间的出场顺序(影子英雄先出场)
    -- 注意：这里会将外部的真身和影子英雄做一个转换
    --      转换前：heros为真身英雄 sdwHeros为影子英雄(对外部来说的真身和影子英雄)
    --      转换后：heros为先出场的英雄 sdwHeros为先出场英雄死亡后才出场的英雄(战斗逻辑内部均以此结构为基准来进行战斗)
    self.mShadowHeros:adjustHerosOrder(BattleMatrix.mHeroCount, heros, sdwHeros)

    --参数检查
    maxRoundCount = maxRoundCount or 1
    if maxRoundCount ~= -1 and not mTypeDetect:isInteger(maxRoundCount, 1) then
        return false
    end

    if not mTypeDetect:isType(randomKey, "number") then
        return false
    end

    if not (teamData and teamData.friendsData and teamData.enemyData) then
        return false
    end

    --新建一个战役客户端和服务端调用一致性检测相关功能实例
    -- self.mBattleCheck = newObject(BattleCheck)

    --检测是PVP还是PVE
    if bPvpOrPve then
        --PVP
        self.mHeroAttackFriendsOrder = self.mPVPHeroAttackFriendsOrder
        self.mHeroAttackEnemyOrder = self.mPVPHeroAttackEnemyOrder
    else
        --PVE
        self.mHeroAttackFriendsOrder = self.mPVEHeroAttackFriendsOrder
        self.mHeroAttackEnemyOrder = self.mPVEHeroAttackEnemyOrder
    end

    --计算优先出手顺序
    self.mIsFriendsAttackPriority = true
    if teamData.enemyData.fsp > teamData.friendsData.fsp then
        --敌方优先出手
        self.mIsFriendsAttackPriority = false
    elseif teamData.enemyData.fsp == teamData.friendsData.fsp then
        --先攻值相同，比较战力值
        if teamData.enemyData.fap > teamData.friendsData.fap then
            --敌方优先出手
            self.mIsFriendsAttackPriority = false
        end
    end

    self.mMaxRoundCount = maxRoundCount --最大战斗回合数
    self.mCurRoundCount = 1 --当前战斗回合数
    self.mCurFightCount = 0 --战斗次数
    self.mDeadHeros = {} --记录所有阵亡的英雄槽位号
    self.mContinuousAttacks = {} --连续攻击数据表[ContinuousAttack_AttackInfo结构](某些特殊BUFF需要在一定条件下执行连续攻击行为)
    self.mLastFriendsNonManSkillAttackHero = nil --记录最近一个“我方”非手动使用技能的英雄
    --新建一个产生伪随机数的对象，并且使用随机种子初始化
    self.mCreateRandom = newObject(CreateRandom)
    self.mCreateRandom:init(randomKey)
    self.mFightFinished = nil --战役是否结束和战役结果标识(true:胜利; false:失败; nil:战役未结束)
    --创建一个战役矩阵实例(每次执行到这里都要新产生一个实例，以免使用默认实例)
    self.mBattleMatrix = newObject(BattleMatrix)
    --战役矩阵实例中添加产生伪随机数的对象
    self.mBattleMatrix.mCreateRandom = self.mCreateRandom

    --去除原始传入heros中的杂项，只保留英雄信息(以便后面使用pairs时排除杂项的干扰)
    self.mHeros = {}
    local locSelfHeros = self.mHeros
    --存在的英雄表(包含存活和阵亡的英雄)
    self.mExistHeros = {}
    local locSelfExistHeros = self.mExistHeros
    --创建英雄对象
    for i = 1, self.mBattleMatrix.mHeroCount do
        if heros[i] then
            --深拷贝英雄到战斗模块内部
            locSelfHeros[i] = newObject(heros[i])
            --编入槽位号
            locSelfHeros[i]:setSlotID(i)
            --初始化针对英雄的开场触发天赋相关信息
            self.mHeroTal[i] = {}
            --在每个英雄对象上增加对战役计算模块的引用
            locSelfHeros[i]:setBattleCalc(self)
            --自动设置原始战斗属性值(深拷贝当前战斗属性)
            locSelfHeros[i]:autoSetOriginalFightAttributes()
            --将存在的英雄加入存在英雄表
            locSelfExistHeros[#locSelfExistHeros + 1] = locSelfHeros[i]
        end
    end

    --创建战役矩阵图
    if not self.mBattleMatrix:create(locSelfHeros, enableCache) then
        return false
    end

    --初始化影子英雄
    self.mShadowHeros:init(self, sdwHeros)

    --初始化宠物数据
    self.mPets = newObject(Pets)
    self.mPets:init(petsData, self)

    --初始化返回结构
    self.mFightRetData = newObject(FightRetData)
    self.mFightRetData.roundCount = self.mCurRoundCount --当前战斗回合数
    self.mFightRetData.fightCount = self.mCurFightCount --战斗次数
    --调用状态标志
    self.mFightRetData.invokeErrorStatus = FightRetData_InvokeErrorStatus.eOK

    self.mNeedRemoveBuffNodeHeros = {} --需要进行Buff移除检测的英雄表置空

    --处理一些额外的初始化操作
    if not mFight:initExtra(self) then
        return false
    end

    --移除不可能被执行到的BUFF结点(以提升后面每次调用时的执行效率)
    mFightBuffModel:removeCantBeUsedBuffNode(self)

    --去掉返回信息中的所有函数信息
    mFight:removeFightRetDataFunctionInfo(self)

    return true, self.mFightRetData
end

--- 战斗一次调用一次
-- @param param 本次调用参数
--[[
param = {
    skill = {--使用主角技能时才有此参数(根据检测skill是否为空来确定是否主动使用技能)
        posID = xxxx, --使用技能的英雄位置ID
    },
    autoPlay = (true or false),--是否处于托管状态(托管状态才有此参数)
}
--]]
-- 如果战役已经结束，则返回nil;否则返回FightRetData结构
function BattleCalc:fightATimes(param)
    --停止垃圾回收功能，以提高执行效率
    collectgarbage("stop")

    --检查战役是否已经结束
    if self.mFightFinished ~= nil then
        --战役已经结束，返回nil
        return nil
    end

    --连续攻击BUFF类型排除表
    self.mContinuousAttackBuffTypeExcludeTable = nil

    --记录BattleCalc:fightATimes(param)接口参数
    -- self.mBattleCheck:stepFightATimes(param)

    --初始化返回结构
    self.mFightRetData = newObject(FightRetData)

    --计算结果非”闪避“
    self.mCalcEffectDodge = false
    --指示攻击类(攻击、普攻、技攻)BUFF可以被执行
    self.mBuffAttackValid = true
    --指示被攻击类(被攻击、被普攻、被技攻)BUFF可以被执行
    self.mBuffBeAttackedValid = true

    self.mNeedRemoveBuffNodeHeros = {} --需要进行Buff移除检测的英雄表置空

    --开始战斗
    self.mParam = param --保存参数
    self.mFightFinished = mFight:fightATimes(self)

    self.mFightRetData.roundCount = self.mCurRoundCount --当前战斗回合数
    self.mFightRetData.fightCount = self.mCurFightCount --战斗次数

    --调整返回结构
    self.mFightRetData.isWin = self.mFightFinished

    --战斗最大回合数检测 (mMaxRoundCount == -1 chỉ dùng cho Quyết đấu & Liên server: mở rộng 150 hiệp thay vì 30 hiệp, tránh treo vòng lặp bất tận)
    local isUnlimited = (self.mMaxRoundCount == -1)
    local hitRoundLimit = false
    if isUnlimited then
        hitRoundLimit = (self.mCurRoundCount > 150)
    elseif type(self.mMaxRoundCount) == "number" and self.mMaxRoundCount > 0 then
        hitRoundLimit = (self.mCurRoundCount > self.mMaxRoundCount)
    end
    if hitRoundLimit then
        --已经达到最大战斗回合数，并且还没有结果
        local isWinMaxRoundCount = false --默认初始化为战斗失败

        --存活人数多的获胜;若存活人数相同，则友方战斗失败
        local friendsHeros = self.mBattleMatrix:getAllAliveHeros(1) --友方存活英雄
        local friendsHerosCount = #friendsHeros --友方存活英雄数
        local enemyHeros = self.mBattleMatrix:getAllAliveHeros(-1) --敌方存活英雄
        local enemyHerosCount = #enemyHeros --敌方存活英雄数
        
        if friendsHerosCount > enemyHerosCount then
            isWinMaxRoundCount = true --战斗胜利
        end

        --修改返回结果
        self.mFightRetData.isWin = isWinMaxRoundCount --是否胜利(true:胜利; false:失败; nil:战役未结束)
        self.mFightRetData.resultType = FightRetData_ResultType.eResultTimeout --战役结果类型[FightRetData_ResultType](如：正常、超时、双方同时阵亡等)[只在战役结果时返回此值;其它情况下返回nil]
        self.mFightRetData.roundCount = isUnlimited and 150 or self.mMaxRoundCount --当前回合数
        self.mFightRetData.fightCount = self.mCurFightCount - 1 --每个回合内的战斗次数

        --[[
        --重新生成一个返回结构体
        self.mFightRetData = {
            invokeErrorStatus = FightRetData_InvokeErrorStatus.eOK, --调用错误状态码类型[FightRetData_InvokeErrorStatus]
            isWin = isWinMaxRoundCount, --是否胜利(true:胜利; false:失败; nil:战役未结束)
            resultType = FightRetData_ResultType.eResultTimeout, --战役结果类型[FightRetData_ResultType](如：正常、超时、双方同时阵亡等)[只在战役结果时返回此值;其它情况下返回nil]
            roundCount = self.mMaxRoundCount, --当前回合数
            fightCount = self.mCurFightCount - 1, --每个回合内的战斗次数
            deadHeros = nil, --本次阵亡的英雄列表(一个或多个DeadHero结构)
            FightRecords = nil, --每一次攻击步骤的数据(一个或多个FightRecord结构)
            beforeCalcBuffRecords = nil, --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
            afterCalcBuffRecords = nil, --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)
        }
        --]]

        self.mFightFinished = isWinMaxRoundCount --设置战役结束标志(根据上面计算得出胜利或失败)
    end

    --将self.mFirstFight设置为false
    self.mFirstFight = false

    --重新启用垃圾回收功能(经测试：这样会提高执行效率，并且不会造成内存泄漏)
    --测试数据：调用15次，MAC上执行：不使用垃圾回收限制时需要0.14s左右，增加垃圾回收限制需要0.10s左右
    --这里不能使用"collect"，这个会强制lua进行一次彻底的垃圾回收，执行时间比不使用垃圾回收功能时大大增加
    collectgarbage("restart")

    return self.mFightRetData
end

--- 获取战斗模块版本号(传递此版本号到服务端，以比较客户端和服务端战斗模块版本是否一致)
-- 返回战斗模块版本号(字符串)
function BattleCalc:getVersion()
    return self.mVersion
end

-- 获取配置文件版本号(传递此版本号到服务端，以比较客户端和服务端配置文件版本是否一致)
-- 返回配置文件版本号(字符串)
function BattleCalc:getConfigVersion()
    return locSystemVersionNumber and locSystemVersionNumber.items and locSystemVersionNumber.items[1] and locSystemVersionNumber.items[1].systemNum or "noVersion"
end


--- 返回
--
return BattleCalc
