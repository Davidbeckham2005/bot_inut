--[[
--    文件名：Hero
--    描述：英雄模块(对外模块接口)
--    创建人：饶建华
--    创建时间：2014-04-03 15:40
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

require("CSCommon.NewObject")
require("CSCommon.FightEnum") --各种战斗相关枚举
local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测
local mRange = require("CSCommon.LMMath.Range") --数字型范围检测和处理
local mFloatCalc = require("CSCommon.LMMath.FloatCalc") --浮点精度相关计算

local locMathMax = math.max
local locMathMin = math.min

Hero_MAX_RP_VALUE = 200 --定义最大怒气值


--英雄国别
Hero_Country = {
    eNone = 0, --无国别(如：主角英雄)
    eA = 1, --A国
    eB = 2, --B国
    eC = 3, --C国
}


--[[
-- 注意：避免直接使用默认实例，使用时，需要用newObject产生实体;用法如：
-- local mHeros = table.pack(newObject(Hero, 10)) --(旧示例;Lua5.1不支持table.pack功能)
-- local mHeros = newObject(Hero, 10) --(新示例;现在的版本)
--
-- 注意：避免直接操作Hero中的属性(使用提供的方法操作，以避免属性名改变造成访问异常)
--]]
local Hero = {
    -------------------------------
    -- 以下字段需要初始化时提供
    -------------------------------

    --当前战斗属性(mCurrentFightAttributesContent的影子表)
    mCurrentFightAttributes = {
        -- 战斗属性

        -- 一级

        -- 二级
        hp = nil, --生命(若初始生命即为总生命值，则只需要设置此值)
        hpTotal = nil, --总生命值(当初始生命值与总生命值不一致时，设置此值;此值作为总生命)[此值程序内部忽略，只用于传入参数时的临时值]
        ap = nil, --攻击
        def = nil, --防御
        spd = nil, --冷却速度(实际与时间有关，冷却速度;只要冷却速度达到即出手)
        rp = nil, --怒气

        -- 三级
        hit = nil, --命中
        dod = nil, --闪避
        cri = nil, --暴击
        ten = nil, --韧性
        blo = nil, --格挡
        bog = nil, --破击
        crid = nil, --必杀
        tend = nil, --守护

        ----------------------------
        -- 因四级及以上属性太多，没有对应的get/set接口，通过直接存取

        -- 四级
        dam = nil, --伤害值
        apr = nil, --攻击加成%
        hpr = nil, --生命加成%
        defr = nil, --防御加成%
        cp = nil, --治疗值
        bcp = nil, --被治疗值
        cpr = nil, --治疗率%
        bcpr = nil, --被治疗率%
        damadd = nil, --伤害加成
        damcut = nil, --伤害减免
        damaddr = nil, --伤害加成%
        damcutr = nil, --伤害减免%

        -- radamaddr = nil, --魏国阵营伤害加成%
        -- radamcutr = nil, --魏国阵营伤害减免%
        -- rbdamaddr = nil, --蜀国阵营伤害加成%
        -- rbdamcutr = nil, --蜀国阵营伤害减免%
        -- rcdamaddr = nil, --吴国阵营伤害加成%
        -- rcdamcutr = nil, --吴国阵营伤害减免%
        -- rddamaddr = nil, --群雄阵营伤害加成%
        -- rddamcutr = nil, --群雄阵营伤害减免%

        hpadd = nil, --生命加成
        apadd = nil, --攻击加成
        defadd = nil, --防御加成

        debuff = nil, --负面效果(非控制类)

        -- 五级
        banact = nil, --眩晕(不能进行攻击)
        banra = nil, --沉默(不能进行技攻)
        banna = nil, --麻痹(不能进行普攻)
        banrp = nil, --封怒(不能涨怒气)
        banhp = nil, --封血(不能涨生命)

        -- 六级
        shield = nil, --护盾
        hpdot = nil, --中毒
        hphot = nil, --持续恢复

        -- 七级(免疫类) 免疫类BUFF程序默认为是100%生效。 否则就是BUFF配置错误！！！（这种情况可能会出现免疫失效的问题）
        immunebanact = nil, --免疫眩晕
        immunebanra = nil, --免疫沉默
        immunebanna = nil, --免疫麻痹
        immunebanrp = nil, --免疫封怒
        immunebanhp = nil, --免疫封血
        immunecutrp = nil, --免疫降怒 **特殊处理**
        immunethorn = nil, --免疫反伤 **特殊处理**
        immunedebuff = nil, --免疫负面效果(非控制类) **特殊处理**
    },

    -------------------------------
    -- 学员属性 -> 模型属性
    heroModelID = nil, --英雄模型ID

    --普攻ID和怒攻ID值对应的技能ID（利用技能ID与攻击模式对应表，即可确定攻击目标）
    naid = nil, --普攻ID
    raid = nil, --怒攻ID

    -------------------------------
    -- 特殊BUFF目标选择时使用
    fightingForce = nil, --战斗力

    -------------------------------
    -- 天赋BUFF技能ID串(若有多个BUFF，中间用逗号隔开)
    talBuffList = nil,

    -------------------------------
    -- 此英雄是否为BOSS的标志
    mIsBoss = nil,

    -------------------------------
    -- 宠物对应的英雄槽位号
    mPet2HeroSlotID = nil,

    -------------------------------
    -- 影子英雄相关属性
    mIsShadowHero = nil, --此英雄是否为影子英雄的标志
    mIsSecondFight = nil, --是否为第二批战斗英雄

    -------------------------------
    -- 英雄国别
    heroCountry = nil, --Hero_Country枚举值
    rxdamaddr = {}, --各国别伤害加成%
    rxdamcutr = {}, --各国别伤害减免%


    -------------------------------
    -- 以下字段不必提供（程序内部自动生成并使用）
    -------------------------------
    -- 位置关系
    mSlotID = nil, --在战斗矩阵(对外)中的位置索引
    mHeroID = nil, -- 配置文件中的英雄id
    mHeroBitmapIndex = nil, --在战斗矩阵(对内)中的位图索引

    --辅助功能变量
    mAttackType = nil, --英雄使用的攻击类型（比如：普通、技能ID 等）
    mIsUseSkill = nil, --是否使用技能攻击（boolean值）
    mRPChangedValue = nil, --怒气实际变化值(只要怒气值有变化，此值就会自动计算;可以调用resetRPChangedValue清空此值)
    mIsFriendsHero = nil, --bool指示是否为“我方”英雄
    mIsManSkill = nil, --bool指示是否为手动释放技能
    mHeroMaxRpValue = nil, --英雄最大怒气值[此值暂时未使用](当英雄怒气值达到此值后，怒气不会再增加)[此值在初始化时计算＝读取配置中的技能释放怒气值 × 2]
    mBuffRoundFastDetectInfo = {beforeCalc = {}, afterCalc = {}}, --记录此英雄BUFF中含有回合数限制的BUFF快速检测信息

    --原始战斗属性(mOriginalFightAttributesContent的影子表)
    mOriginalFightAttributes = {},

    --BUFF属性
    mBuffInfo = {}, --Buff信息表[FightBuffModel_BuffInfo结构集合](英雄所带的BUFF都在此表中)
    mBuffInfoUniqueIDCreator = 1, --用于产生BUFF信息结点中的uniqueID值[uniqueID:用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)]
    mBuffFightRoundManageBeforeCalcDontInvoke = nil, --bool指示此英雄在计算之前是否需要调用buffFightRoundManage函数来对回合数进行管理(true表示不需要调用)
    mBuffFightRoundManageAfterCalcDontInvoke = nil, --bool指示此英雄在计算之后是否需要调用buffFightRoundManage函数来对回合数进行管理(true表示不需要调用)
    --特殊BUFF变量区
    mSpecialBuffImmuneRA = nil, --免疫沉默
    mSpecialBuffImmuneRAProbability = nil, --免疫沉默生效概率
    mSpecialBuffImmuneAct = nil, --免疫眩晕
    mSpecialBuffImmuneActProbability = nil, --免疫眩晕生效概率
    mSpecialBuffDontDecRP = nil, --怒气不会减少
    mSpecialBuffAgainstAttacker = nil, --被攻击时，反扣攻击者生命(反弹)
    mSpecialBuffAgainstAttackerRate = nil, --被攻击时，反扣攻击者生命比率
    mSpecialBuffSkillAttackDontAgainst = nil, --技攻时，不被反弹伤害
    mSpecialBuffSputteringAttackFactor = nil, --溅射攻击系数(溅射攻击条件及固定值：普通攻击、溅射概率：100%、指定的伤害系数值)
    mSpecialBuffReduceProbabilityOfBanactAndBanra = nil, --降低受 眩晕、沉默 影响的指定概率
    mSpecialBuffImmuneDie = nil, --免疫致命一击
    mSpecialBuffImmuneDieProbability = nil, --免疫致命一击的生效概率
    mShieldCount = 0, --标记此英雄存在的"护盾"数

    --对上层的可访问性
    mBattleCalc = nil, --战役计算模块(战役初始化时，自动设置此值)

    --- 战斗属性真实存储区，上面的属性为影子表(通过元表控制属性的存取)[上面的影子表是不存储真实数据，通过元表访问这里的存储区来读写]
    -- 当前战斗属性存储区(mCurrentFightAttributes为影子表)
    mCurrentFightAttributesContent = {},
    --当前战斗属性控制元表
    mCurrentFightAttributesMeta = {},
    --原始战斗属性存储区(mOriginalFightAttributes为影子表)(初始化时，自动深拷贝当前战斗属性到此值)
    mOriginalFightAttributesContent = {},
    --原始战斗属性控制元表
    mOriginalFightAttributesMeta = {},
}

--- 将传入的英雄表数据拷贝到新创建的英雄对象中
-- @param heroData 英雄表数据
-- 返回完成后的英雄对象
function heroDataToHeroObject(heroData)
    local mHero = newObject(Hero)
    mergeObject(heroData, mHero, {"function"}) --合并，忽略函数类型
    return mHero
end

--- 检查英雄是否还存活
-- @param ignoreHPInBuff 是否忽略BUFF中的HP(即只以当前真实血量计算，而不涉及BUFF中的血量影响)
-- 存活返回true;否则返回false
function Hero:isAlive(ignoreHPInBuff)
    if ignoreHPInBuff then
        --忽略BUFF中的血量影响
        return (self.mCurrentFightAttributesContent.hp and (self.mCurrentFightAttributesContent.hp > 0))
    else
        --默认情况下要计算BUFF中的血量
        return (self.mCurrentFightAttributes.hp and (self.mCurrentFightAttributes.hp > 0))
    end
end

--- 通过Key名字符串获取当前战斗属性值
-- @param keyNameString Key名字符串
-- 返回Key名字符串对应的当前战斗属性值
function Hero:getCurrentFightAttributesByKeyNameString(keyNameString)
    return self.mCurrentFightAttributes[keyNameString]
end

--- 通过Key名字符串设置当前战斗属性值
-- @param keyNameString Key名字符串
-- @param value 需要设置的值
--
function Hero:setCurrentFightAttributesByKeyNameString(keyNameString, value)
    if FightEnum_FightAttr[keyNameString] == FightEnum_FightAttr.rp then
        --改变怒气值;通过接口来修改(因为涉及到自动修改mRPChangedValue)
        self:setRP(value)
    elseif FightEnum_FightAttr[keyNameString] == FightEnum_FightAttr.hp then
        --改变生命值;通过接口来修改(以保证范围)
        self:setHP(value)
    else
        --直接修改
        self.mCurrentFightAttributes[keyNameString] = value
    end
end

--- 通过Key名字符串获取原始战斗属性值
-- @param keyNameString Key名字符串
-- 返回Key名字符串对应的原始战斗属性值
function Hero:getOriginalFightAttributesByKeyNameString(keyNameString)
    return self.mOriginalFightAttributes[keyNameString]
end

--- 通过Key名字符串设置原始战斗属性值
-- @param keyNameString Key名字符串
-- @param value 需要设置的值
--
function Hero:setOriginalFightAttributesByKeyNameString(keyNameString, value)
    self.mOriginalFightAttributes[keyNameString] = value
end

--- 获取英雄生命值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄生命值
function Hero:getHP(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes and self.mOriginalFightAttributes.hp or 0
    end

    return self.mCurrentFightAttributes.hp or 0
end

--- 设置英雄生命值
-- @param hp 英雄生命值
-- @param isOriginal 是否为操作原始值
--
function Hero:setHP(hp)
    --生命范围只能在[0~原始生命值]之间
    hp = locMathMax(hp, 0)
    if self.mOriginalFightAttributes and self.mOriginalFightAttributes.hp and (self.mOriginalFightAttributes.hp ~= 0) then
        hp = locMathMin(hp, self.mOriginalFightAttributes.hp)
    end

    self.mCurrentFightAttributes.hp = hp
end

--- 获取英雄总生命值
-- 返回英雄总生命值
function Hero:getHPTotal()
    return self.mCurrentFightAttributes.hpTotal or 0
end

--- 设置英雄总生命值(当初始生命值与总生命值不一致时，设置此值[若初始生命与此总生命值相同，则不需要设置];此值作为总生命)
-- @param hpTotal 英雄总生命值
--
function Hero:setHPTotal(hpTotal)
    self.mCurrentFightAttributes.hpTotal = hpTotal
end

--- 设置英雄生命值增量(正负都允许)
-- @param incValue 血增量
-- 返回实际改变值
function Hero:incHP(incValue)
    if not mTypeDetect:isType(incValue, "number") then
        return 0
    end

    self.mCurrentFightAttributesContent.hp = self.mCurrentFightAttributesContent.hp or 0

    local orgHP = self.mCurrentFightAttributesContent.hp --记录原始生命值

    if incValue >= 0 then
        --增加血
        --生命增加不能超过原始值
        local result = mRange:addRange(self.mCurrentFightAttributesContent.hp, incValue, self.mOriginalFightAttributes and self.mOriginalFightAttributes.hp)
        if result == nil then
            return 0
        end

        self:setHP(result) --改变生命统一接口
    else
        --减少血
        incValue = -1 * incValue
        local result = mRange:subRange(self.mCurrentFightAttributesContent.hp, incValue, 0)
        if result == nil then
            return 0
        end

        --检测并修正因计算精度引起的问题
        if mFloatCalc:isZero(result) then
            result = 0
        end

        self:setHP(result) --改变生命统一接口
    end

    return self.mCurrentFightAttributesContent.hp - orgHP
end

--- 获取英雄速度值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄速度值
function Hero:getSPD(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.spd or 0
    end

    return self.mCurrentFightAttributes.spd or 0
end

--- 设置英雄速度值
-- @param spd 英雄速度值
-- @param isOriginal 是否为操作原始值(boolean值)
--
function Hero:setSPD(spd, isOriginal)
    spd = locMathMax(spd, 0)
    if isOriginal == true then
        self.mOriginalFightAttributes.spd = spd
    else
        self.mCurrentFightAttributes.spd = spd
    end
end

--- 设置英雄速度值增量(正负都允许)
-- @param incValue 速度增量
-- 返回实际改变值
function Hero:incSPD(incValue)
    if not mTypeDetect:isType(incValue, "number") then
        return 0
    end

    self.mCurrentFightAttributesContent.spd = self.mCurrentFightAttributesContent.spd or 0

    local orgSPD = self.mCurrentFightAttributesContent.spd --记录原始速度值

    if incValue >= 0 then
        --增加速度
        local result = mRange:addRange(self.mCurrentFightAttributesContent.spd, incValue)
        if result == nil then
            return 0
        end

        self:setSPD(result) --改变速度统一接口
    else
        --减少速度
        incValue = -1 * incValue
        local result = mRange:subRange(self.mCurrentFightAttributesContent.spd, incValue, 0)
        if result == nil then
            return 0
        end

        --检测并修正因计算精度引起的问题
        if mFloatCalc:isZero(result) then
            result = 0
        end

        self:setSPD(result) --改变速度统一接口
    end

    return self.mCurrentFightAttributesContent.spd - orgSPD
end

--- 获取英雄攻击值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄攻击值
function Hero:getAP(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.ap or 0
    end

    return self.mCurrentFightAttributes.ap or 0
end

--- 设置英雄攻击值
-- @param ap 攻击值
--
function Hero:setAP(ap)
    self.mCurrentFightAttributes.ap = ap
end

--- 获取英雄防御值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄防御值
function Hero:getDEF(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.def or 0
    end

    return self.mCurrentFightAttributes.def or 0
end

--- 设置英雄防御值
-- @param def 防御值
--
function Hero:setDEF(def)
    self.mCurrentFightAttributes.def = def
end

--- 获取英雄怒气值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄怒气值
function Hero:getRP(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.rp or 0
    end

    return self.mCurrentFightAttributes.rp or 0
end

--- 设置英雄怒气值
-- @param rp 怒气值
--
function Hero:setRP(rp)
    self.mCurrentFightAttributesContent.rp = self.mCurrentFightAttributesContent.rp or 0
    rp = rp or 0
    self.mRPChangedValue = self.mRPChangedValue or 0

    local orgRP = self.mCurrentFightAttributesContent.rp --记录原始怒气值
    rp = locMathMax(rp, 0) --这两句代码控制rp值在[0,6]
    rp = locMathMin(rp, Hero_MAX_RP_VALUE)
    self.mCurrentFightAttributes.rp = rp

    self.mRPChangedValue = self.mRPChangedValue + self.mCurrentFightAttributesContent.rp - orgRP --怒气实际变化值
end

--- 设置英雄怒气值增量(正负都允许)
-- @param incValue 怒气增量
-- 返回实际改变值
function Hero:incRP(incValue)
    if not mTypeDetect:isType(incValue, "number") then
        return 0
    end

    self.mCurrentFightAttributesContent.rp = self.mCurrentFightAttributesContent.rp or 0

    local orgRP = self.mCurrentFightAttributesContent.rp --记录原始怒气值

    if incValue >= 0 then
        --增加怒气
        local result = mRange:addRange(self.mCurrentFightAttributesContent.rp, incValue, Hero_MAX_RP_VALUE)
        if result == nil then
            return 0
        end

        self:setRP(result) --设置速度统一接口
    else
        --减少怒气
        incValue = -1 * incValue
        local result = mRange:subRange(self.mCurrentFightAttributesContent.rp, incValue, 0)
        if result == nil then
            return 0
        end

        --检测并修正因计算精度引起的问题
        if mFloatCalc:isZero(result) then
            result = 0
        end

        self:setRP(result) --设置速度统一接口
    end

    return self.mCurrentFightAttributesContent.rp - orgRP
end

--- 获取英雄命中值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄命中值
function Hero:getHIT(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.hit or 0
    end

    return self.mCurrentFightAttributes.hit or 0
end

--- 设置英雄命中值
-- @param hit 命中值
--
function Hero:setHIT(hit)
    self.mCurrentFightAttributes.hit = hit
end

--- 获取英雄闪避值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄闪避值
function Hero:getDOD(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.dod or 0
    end

    return self.mCurrentFightAttributes.dod or 0
end

--- 设置英雄闪避值
-- @param dod 闪避值
--
function Hero:setDOD(dod)
    self.mCurrentFightAttributes.dod = dod
end

--- 获取英雄暴击值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄暴击值
function Hero:getCRI(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.cri or 0
    end

    return self.mCurrentFightAttributes.cri or 0
end

--- 设置英雄暴击值
-- @param cri 暴击值
--
function Hero:setCRI(cri)
    self.mCurrentFightAttributes.cri = cri
end

--- 获取英雄韧性值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄韧性值
function Hero:getTEN(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.ten or 0
    end

    return self.mCurrentFightAttributes.ten or 0
end

--- 设置英雄韧性值
-- @param ten 韧性值
--
function Hero:setTEN(ten)
    self.mCurrentFightAttributes.ten = ten
end

--- 获取英雄格挡值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄格挡值
function Hero:getBLO(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.blo or 0
    end

    return self.mCurrentFightAttributes.blo or 0
end

--- 设置英雄格挡值
-- @param blo 格挡值
--
function Hero:setBLO(blo)
    self.mCurrentFightAttributes.blo = blo
end

--- 获取英雄破击值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄破击值
function Hero:getBOG(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.bog or 0
    end

    return self.mCurrentFightAttributes.bog or 0
end

--- 设置英雄破击值
-- @param bog 破击值
--
function Hero:setBOG(bog)
    self.mCurrentFightAttributes.bog = bog
end

--- 获取英雄必杀值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄必杀值
function Hero:getCRID(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.crid or 0
    end

    return self.mCurrentFightAttributes.crid or 0
end

--- 设置英雄必杀值
-- @param crid 必杀值
--
function Hero:setCRID(crid)
    self.mCurrentFightAttributes.crid = crid
end

--- 获取英雄守护值
-- @param isOriginal 是否为操作原始值(boolean值)
-- 返回英雄守护值
function Hero:getTEND(isOriginal)
    if isOriginal == true then
        return self.mOriginalFightAttributes.tend or 0
    end

    return self.mCurrentFightAttributes.tend or 0
end

--- 设置英雄守护值
-- @param tend 守护值
--
function Hero:setTEND(tend)
    self.mCurrentFightAttributes.tend = tend
end

--- 获取英雄模型ID值
-- 返回英雄模型ID值
function Hero:getHeroModelID()
    return self.heroModelID or 0
end

--- 设置英雄模型ID值
-- @param heroModelID 模型ID值
--
function Hero:setHeroModelID(heroModelID)
    self.heroModelID = heroModelID
end

--- 获取英雄普攻ID值
-- 返回英雄普攻ID值
function Hero:getNAID()
    return self.naid
end

--- 设置英雄普攻ID值
-- @param naid 普攻ID值
--
function Hero:setNAID(naid)
    self.naid = naid
end

--- 获取英雄怒攻ID值
-- 返回英雄怒攻ID值
function Hero:getRAID()
    return self.raid
end

--- 设置英雄怒攻ID值
-- @param raid 怒攻ID值
--
function Hero:setRAID(raid)
    self.raid = raid
end

--- 获取战斗力
-- 返回战斗力
function Hero:getFightingForce()
    return self.fightingForce
end

--- 设置战斗力
-- @param fightingForce 战斗力
--
function Hero:setFightingForce(fightingForce)
    self.fightingForce = fightingForce
end

--- 获取天赋BUFF技能ID串(若有多个BUFF，中间用逗号隔开)
-- 返回天赋BUFF技能ID串
function Hero:getTalBuffList()
    return self.talBuffList
end

--- 设置天赋BUFF技能ID串(若有多个BUFF，中间用逗号隔开)
-- @param talBuffList 天赋BUFF技能ID串
--
function Hero:setTalBuffList(talBuffList)
    self.talBuffList = talBuffList
end

--- 获取此英雄是否为BOSS的标志
-- 返回此英雄是否为BOSS的标志
function Hero:getIsBoss()
    return self.mIsBoss
end

--- 设置此英雄是否为BOSS的标志
-- @param isBoss 是否为BOSS的标志
--
function Hero:setIsBoss(isBoss)
    self.mIsBoss = isBoss
end

--- 获取宠物对应的英雄槽位号
-- 返回宠物对应的英雄槽位号
function Hero:getPet2HeroSlotID()
    return self.mPet2HeroSlotID
end

--- 设置宠物对应的英雄槽位号
-- @param pet2HeroSlotID 宠物对应的英雄槽位号
--
function Hero:setPet2HeroSlotID(pet2HeroSlotID)
    self.mPet2HeroSlotID = pet2HeroSlotID
end

--- 获取此英雄是否为影子英雄的标志
-- 返回此英雄是否为影子英雄的标志
function Hero:getIsShadowHero()
    return self.mIsShadowHero
end

--- 设置此英雄是否为影子英雄的标志
-- @param isShadowHero 是否为影子英雄的标志
--
function Hero:setIsShadowHero(isShadowHero)
    self.mIsShadowHero = isShadowHero
end

--- 获取此英雄是否为第二批战斗英雄
-- 返回此英雄是否为第二批战斗英雄
function Hero:getIsSecondFight()
    return self.mIsSecondFight
end

--- 设置此英雄是否为第二批战斗英雄
-- @param isSecondFight 是否为第二批战斗英雄
--
function Hero:setIsSecondFight(isSecondFight)
    self.mIsSecondFight = isSecondFight
end

--- 获取英雄国别(Hero_Country枚举值)
-- 返回英雄国别(Hero_Country枚举值)
function Hero:getHeroCountry()
    return (self.heroCountry or Hero_Country.eNone)
end

--- 设置英雄国别(Hero_Country枚举值)
-- @param heroCountry 英雄国别(Hero_Country枚举值)
--
function Hero:setHeroCountry(heroCountry)
    self.heroCountry = heroCountry
end

--- 获取英雄指定国别的伤害加成%
-- @param country 指定的国别(Hero_Country枚举值)
-- 返回英雄指定国别的伤害加成%
function Hero:getHeroCountryRxdamaddr(country)
    return (self.rxdamaddr[country] or 0)
end

--- 设置英雄指定国别的伤害加成%
-- @param country 指定的国别(Hero_Country枚举值)
-- @param rxdamaddr 伤害加成%
--
function Hero:setHeroCountryRxdamaddr(country, rxdamaddr)
    self.rxdamaddr[country] = rxdamaddr
end

--- 获取英雄指定国别的伤害减免%
-- @param country 指定的国别(Hero_Country枚举值)
-- 返回英雄指定国别的伤害减免%
function Hero:getHeroCountryRxdamcutr(country)
    return (self.rxdamcutr[country] or 0)
end

--- 设置英雄指定国别的伤害减免%
-- @param country 指定的国别(Hero_Country枚举值)
-- @param rxdamcutr 伤害减免%
--
function Hero:setHeroCountryRxdamcutr(country, rxdamcutr)
    self.rxdamcutr[country] = rxdamcutr
end

--- 获取英雄槽位号
-- 返回英雄槽位号
function Hero:getSlotID()
    return self.mSlotID
end

--- 设置英雄槽位号
-- @param slotID 槽位号
--
function Hero:setSlotID(slotID)
    self.mSlotID = slotID
end

-- 获取英雄id
-- 返回英雄id
function Hero:getHeroID()
    return self.mHeroID
end

-- 设置英雄id
-- @param heroId 英雄id
function Hero:setHeroID(heroId)
    self.mHeroID = heroId
end

--- 获取英雄矩阵中的位图索引
-- 返回英雄矩阵中的位图索引
function Hero:getHeroBitmapIndex()
    return self.mHeroBitmapIndex
end

--- 设置英雄矩阵中的位图索引
-- @param heroBitmapIndex 矩阵中的位图索引
--
function Hero:setHeroBitmapIndex(heroBitmapIndex)
    self.mHeroBitmapIndex = heroBitmapIndex
end

--- 获取英雄使用的攻击类型
-- 返回英雄使用的攻击类型
function Hero:getAttackType()
    return self.mAttackType
end

--- 设置英雄使用的攻击类型
-- @param mAttackType 英雄使用的攻击类型
--
function Hero:setAttackType(mAttackType)
    self.mAttackType = mAttackType
end

--- 获取英雄是否使用技能攻击
-- 返回英雄是否使用技能攻击
function Hero:getIsUseSkill()
    return self.mIsUseSkill
end

--- 设置英雄是否使用技能攻击
-- @param mIsUseSkill 英雄是否使用技能攻击
--
function Hero:setIsUseSkill(mIsUseSkill)
    self.mIsUseSkill = mIsUseSkill
end

--- 获取怒气实际变化值(此值会根据incRP接口自动计算)
-- 返回怒气实际变化值
function Hero:getRPChangedValue()
    return self.mRPChangedValue or 0
end

--- 重置RPChangedValue
--
function Hero:resetRPChangedValue()
    self.mRPChangedValue = 0
end

--- 获取指示是否为“我方”英雄
-- 返回指示是否为“我方”英雄
function Hero:getIsFriendsHero()
    return self.mIsFriendsHero
end

--- 设置指示是否为“我方”英雄
-- @param isFriendsHero 是否为“我方”英雄
--
function Hero:setIsFriendsHero(isFriendsHero)
    self.mIsFriendsHero = isFriendsHero
end

--- 获取指示是否为手动释放技能
-- 返回指示是否为手动释放技能
function Hero:getIsManSkill()
    return self.mIsManSkill
end

--- 设置指示是否为手动释放技能
-- @param isManSkill 是否为手动释放技能
--
function Hero:setIsManSkill(isManSkill)
    self.mIsManSkill = isManSkill
end

--- 获取英雄最大怒气值
-- 返回英雄最大怒气值
function Hero:getHeroMaxRpValue()
    return self.mHeroMaxRpValue
end

--- 设置英雄最大怒气值
-- @param heroMaxRpValue 英雄最大怒气值
--
function Hero:setHeroMaxRpValue(heroMaxRpValue)
    self.mHeroMaxRpValue = heroMaxRpValue
end

--- 获取记录此英雄BUFF中含有回合数限制的BUFF快速检测信息
-- @param isBeforeCalc 计算之前(true)还是计算之后(false)
-- @param whoAddBuff 谁添加的BUFF
-- 返回英雄BUFF中含有回合数限制的BUFF快速检测信息
function Hero:getBuffRoundFastDetectInfo(isBeforeCalc, whoAddBuff)
    if isBeforeCalc then
        --计算之前
        return self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] or 0
    else
        --计算之后
        return self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] or 0
    end
end

--- 记录此英雄BUFF中含有回合数限制的BUFF快速检测信息加1
-- @param isBeforeCalc 计算之前(true)还是计算之后(false)
-- @param whoAddBuff 谁添加的BUFF
--
function Hero:incBuffRoundFastDetectInfo(isBeforeCalc, whoAddBuff)
    if isBeforeCalc then
        --计算之前
        self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] = (self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] or 0) + 1
    else
        --计算之后
        self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] = (self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] or 0) + 1
    end
end

--- 记录此英雄BUFF中含有回合数限制的BUFF快速检测信息减1
-- @param isBeforeCalc 计算之前(true)还是计算之后(false)
-- @param whoAddBuff 谁添加的BUFF
--
function Hero:decBuffRoundFastDetectInfo(isBeforeCalc, whoAddBuff)
    if isBeforeCalc then
        --计算之前
        if (self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] or 0) > 0 then
            self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] = self.mBuffRoundFastDetectInfo.beforeCalc[whoAddBuff] - 1
        end
    else
        --计算之后
        if (self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] or 0) > 0 then
            self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] = self.mBuffRoundFastDetectInfo.afterCalc[whoAddBuff] - 1
        end
    end
end

--- 自动设置原始战斗属性值(深拷贝当前战斗属性)
--
function Hero:autoSetOriginalFightAttributes()
    self.mOriginalFightAttributesContent = newObject(self.mCurrentFightAttributesContent)
    --处理含有总生命的问题(当显示指定了总生命时，将此作为原始生命)
    if self.mOriginalFightAttributesContent.hpTotal then
        --存在原始生命
        --原始生命取较大者(以保证原始生命大于等于当前生命)
        self.mOriginalFightAttributesContent.hpTotal = locMathMax(self.mOriginalFightAttributesContent.hpTotal, self.mOriginalFightAttributesContent.hp)
    end
    self.mOriginalFightAttributesContent.hp = self.mOriginalFightAttributesContent.hpTotal or self.mOriginalFightAttributesContent.hp
end

--- 获取本轮作为攻击者给被攻击者造成的总生命值
-- 返回本轮作为攻击者给被攻击者造成的总生命值
function Hero:getCurTotalDamValue()
    return self.mCurrentFightAttributes.dam or 0
end

--- 设置本轮作为攻击者给被攻击者造成的总生命值
-- @param mCurTotalDamValue 本轮作为攻击者给被攻击者造成的总生命值
--
function Hero:setCurTotalDamValue(mCurTotalDamValue)
    self.mCurrentFightAttributes.dam = mCurTotalDamValue
end

--- 重置本轮作为攻击者给被攻击者造成的总生命值
--
function Hero:resetCurTotalDamValue()
    self.mCurrentFightAttributes.dam = 0
end

--- 获取Buff信息表
-- 返回Buff信息表
function Hero:getBuffInfo()
    return self.mBuffInfo
end

--- 添加BUFF信息结点到Buff信息表
-- @param buffInfoNode BUFF信息[FightBuffModel_BuffInfo结构]
--
function Hero:insertBuffInfo(buffInfoNode)
    --BUFF信息结点产生一个实例ID，以区分同一BuffID的不同实例
    buffInfoNode.uniqueID = self.mBuffInfoUniqueIDCreator
    self.mBuffInfoUniqueIDCreator = self.mBuffInfoUniqueIDCreator + 1

    --加入BUFF队列
    self.mBuffInfo[#self.mBuffInfo + 1] = buffInfoNode
end

--- 获取bool指示此英雄在计算之前是否需要调用
-- 返回bool指示此英雄在计算之前是否需要调用
function Hero:getBuffFightRoundManageBeforeCalcDontInvoke()
    return self.mBuffFightRoundManageBeforeCalcDontInvoke
end

--- 设置bool指示此英雄在计算之前是否需要调用
-- @param buffFightRoundManageBeforeCalcDontInvoke bool指示此英雄在计算之前是否需要调用
--
function Hero:setBuffFightRoundManageBeforeCalcDontInvoke(buffFightRoundManageBeforeCalcDontInvoke)
    self.mBuffFightRoundManageBeforeCalcDontInvoke = buffFightRoundManageBeforeCalcDontInvoke
end

--- 获取bool指示此英雄在计算之后是否需要调用
-- 返回bool指示此英雄在计算之后是否需要调用
function Hero:getBuffFightRoundManageAfterCalcDontInvoke()
    return self.mBuffFightRoundManageAfterCalcDontInvoke
end

--- 设置bool指示此英雄在计算之后是否需要调用
-- @param buffFightRoundManageAfterCalcDontInvoke bool指示此英雄在计算之后是否需要调用
--
function Hero:setBuffFightRoundManageAfterCalcDontInvoke(buffFightRoundManageAfterCalcDontInvoke)
    self.mBuffFightRoundManageAfterCalcDontInvoke = buffFightRoundManageAfterCalcDontInvoke
end

--- 获取是否免疫沉默
-- 返回是否免疫沉默
function Hero:getSpecialBuffImmuneRA()
    return self.mSpecialBuffImmuneRA
end

--- 设置是否免疫沉默
-- @param specialBuffImmuneRA 是否免疫沉默
--
function Hero:setSpecialBuffImmuneRA(specialBuffImmuneRA)
    self.mSpecialBuffImmuneRA = specialBuffImmuneRA
end

--- 获取免疫沉默生效概率
-- 返回免疫沉默生效概率
function Hero:getSpecialBuffImmuneRAProbability()
    return self.mSpecialBuffImmuneRAProbability
end

--- 设置免疫沉默生效概率
-- @param specialBuffImmuneRAProbability 免疫沉默生效概率
--
function Hero:setSpecialBuffImmuneRAProbability(specialBuffImmuneRAProbability)
    self.mSpecialBuffImmuneRAProbability = specialBuffImmuneRAProbability
end

--- 获取免疫致命一击与概率
-- 返回是否免疫致命一击与概率
function Hero:getSpecialBuffImmuneDieAndProbability()
    return self.mSpecialBuffImmuneDie, self.mSpecialBuffImmuneDieProbability
end

--- 设置是否免疫致命一击与概率
-- @param specialBuffImmuneDie 是否免疫致命一击
-- @param specialBuffImmuneDieProbability 免疫致命一击的生效概率
--
function Hero:setSpecialBuffImmuneDieAndProbability(specialBuffImmuneDie, specialBuffImmuneDieProbability)
    self.mSpecialBuffImmuneDie = specialBuffImmuneDie
    self.mSpecialBuffImmuneDieProbability = specialBuffImmuneDieProbability
end

--- 获取"护盾"数
-- 返回"护盾"数
function Hero:getShieldCount()
    return self.mShieldCount
end

--- "护盾"数加1
--
function Hero:incShieldCount()
    self.mShieldCount = self.mShieldCount + 1
end

--- "护盾"数减1
--
function Hero:decShieldCount()
    if self.mShieldCount > 0 then
        self.mShieldCount = self.mShieldCount - 1
    end
end

--- 获取是否免疫眩晕
-- 返回是否免疫眩晕
function Hero:getSpecialBuffImmuneAct()
    return self.mSpecialBuffImmuneAct
end

--- 设置是否免疫眩晕
-- @param specialBuffImmuneAct 是否免疫眩晕
--
function Hero:setSpecialBuffImmuneAct(specialBuffImmuneAct)
    self.mSpecialBuffImmuneAct = specialBuffImmuneAct
end

--- 获取免疫眩晕生效概率
-- 返回免疫眩晕生效概率
function Hero:getSpecialBuffImmuneActProbability()
    return self.mSpecialBuffImmuneActProbability
end

--- 设置免疫眩晕生效概率
-- @param specialBuffImmuneActProbability 免疫眩晕生效概率
--
function Hero:setSpecialBuffImmuneActProbability(specialBuffImmuneActProbability)
    self.mSpecialBuffImmuneActProbability = specialBuffImmuneActProbability
end

--- 获取怒气是否可以减少标志
-- 返回怒气是否可以减少标志
function Hero:getSpecialBuffDontDecRP()
    return self.mSpecialBuffDontDecRP
end

--- 设置怒气是否可以减少标志
-- @param specialBuffDontDecRP 怒气是否可以减少标志
--
function Hero:setSpecialBuffDontDecRP(specialBuffDontDecRP)
    self.mSpecialBuffDontDecRP = specialBuffDontDecRP
end

--- 获取被攻击时，是否反扣攻击者生命标志和比率
-- 返回被攻击时，是否反扣攻击者生命标志和比率
function Hero:getSpecialBuffAgainstAttacker()
    return self.mSpecialBuffAgainstAttacker, self.mSpecialBuffAgainstAttackerRate
end

--- 设置被攻击时，是否反扣攻击者生命标志和比率
-- @param specialBuffAgainstAttacker 被攻击时，反扣攻击者生命标志
-- @param specialBuffAgainstAttackerRate 被攻击时，反扣攻击者生命比率
--
function Hero:setSpecialBuffAgainstAttacker(specialBuffAgainstAttacker, specialBuffAgainstAttackerRate)
    self.mSpecialBuffAgainstAttacker = specialBuffAgainstAttacker
    self.mSpecialBuffAgainstAttackerRate = specialBuffAgainstAttackerRate
end

--- 获取技攻时，是否被反弹伤害标志
-- 返回技攻时，是否被反弹伤害标志
function Hero:getSpecialBuffSkillAttackDontAgainst()
    return self.mSpecialBuffSkillAttackDontAgainst
end

--- 设置技攻时，是否被反弹伤害标志
-- @param specialBuffSkillAttackDontAgainst 技攻时，是否被反弹伤害标志
--
function Hero:setSpecialBuffSkillAttackDontAgainst(specialBuffSkillAttackDontAgainst)
    self.mSpecialBuffSkillAttackDontAgainst = specialBuffSkillAttackDontAgainst
end

--- 获取溅射攻击系数
-- 返回溅射攻击系数
function Hero:getSpecialBuffSputteringAttackFactor()
    return self.mSpecialBuffSputteringAttackFactor
end

--- 设置溅射攻击系数
-- @param specialBuffSputteringAttackFactor 溅射攻击系数
--
function Hero:setSpecialBuffSputteringAttackFactor(specialBuffSputteringAttackFactor)
    self.mSpecialBuffSputteringAttackFactor = specialBuffSputteringAttackFactor
end

--- 获取降低受 眩晕、沉默 影响的指定概率
-- 返回降低受 眩晕、沉默 影响的指定概率
function Hero:getSpecialBuffReduceProbabilityOfBanactAndBanra()
    return self.mSpecialBuffReduceProbabilityOfBanactAndBanra or 0
end

--- 设置降低受 眩晕、沉默 影响的指定概率
-- @param specialBuffReduceProbabilityOfBanactAndBanra 降低受 眩晕、沉默 影响的指定概率
--
function Hero:setSpecialBuffReduceProbabilityOfBanactAndBanra(specialBuffReduceProbabilityOfBanactAndBanra)
    self.mSpecialBuffReduceProbabilityOfBanactAndBanra = specialBuffReduceProbabilityOfBanactAndBanra
end

--- 获取战役计算模块
-- 返回战役计算模块
function Hero:getBattleCalc()
    return self.mBattleCalc
end

--- 设置战役计算模块
-- @param battleCalc 战役计算模块
--
function Hero:setBattleCalc(battleCalc)
    self.mBattleCalc = battleCalc
end

--- 检查英雄自身的位图索引是否在BUFF受体信息中
-- @param selfBitmapIndex 英雄自身的位图索引
-- @param buffTargets BUFF受体信息表
-- 如果在则返回BUFF受体结构;否则返回nil
function Hero:isInRangeOfTargetBitmapIndex(selfBitmapIndex, buffTargets)
    for _, v in ipairs(buffTargets) do
        if selfBitmapIndex == v.bitmapIndex then
            return v
        end
    end

    return nil
end

--- 遍历BUFF队列，属性提升值累加
-- @param heroAttrString 英雄属性字符串(读取属性)
-- 返回BUFF导致该属性值的变化值
function Hero:checkHeroAttrAccess(heroAttrString)
    --读取所有英雄的BUFF队列，并结合**buff目标**来判断是否影响返回的属性值
    local changeValue = 0
    local breakAll = false --是否直接跳出所有循环的标志
    local selfBitmapIndex = self:getHeroBitmapIndex() --获取自身的位图索引号
    local buffInfoTable
    local locBuffModelInfo
    local buffTarget

    local locSelfBattleCalc = self.mBattleCalc
    local locFightEnum_FightAttr = FightEnum_FightAttr
    if locSelfBattleCalc then
        --遍历所有英雄
        for _, existHero in ipairs(locSelfBattleCalc.mExistHeros) do
            if existHero:isAlive(true) then
                --存活英雄

                --获取英雄BUFF队列
                buffInfoTable = existHero:getBuffInfo()
                for _, v in ipairs(buffInfoTable) do
                    locBuffModelInfo = v.buffModelInfo
                    if locFightEnum_FightAttr[heroAttrString] == locBuffModelInfo.addAttrEnum then
                        --符合提升属性
                        buffTarget = self:isInRangeOfTargetBitmapIndex(selfBitmapIndex, v.buffTargets)
                        if buffTarget then
                            --英雄自身的位图索引是否在BUFF受体信息中

                            --特殊处理速度”限次“(速度的”限次“为每恢复一次原始速度，则”限次“减一)
                            if locFightEnum_FightAttr[heroAttrString] == locFightEnum_FightAttr.spd then
                                --这里传入的heroAttrString为"spd"时，肯定就是读取原始速度(因为读取当前速度不会调用此函数)
                                if locBuffModelInfo.maxNum == -1 then
                                    --无”限次“的限制
                                    changeValue = changeValue + (buffTarget.changeValue or 0)
                                else
                                    if locBuffModelInfo.maxNum > 0 then
                                        --”限次“减1，并且此次BUFF中提升的属性有效
                                        locBuffModelInfo.maxNum = locBuffModelInfo.maxNum - 1
                                        if locBuffModelInfo.maxNum == 0 then
                                            --达到"限次"
                                            if self.mBattleCalc then
                                                self.mBattleCalc.mNeedRemoveBuffNodeHeros[#self.mBattleCalc.mNeedRemoveBuffNodeHeros + 1] = self
                                            end
                                        end
                                        changeValue = changeValue + (buffTarget.changeValue or 0)
                                    end
                                end
                            else
                                --非速度属性
                                changeValue = changeValue + (buffTarget.changeValue or 0)

                                if locFightEnum_FightAttr[heroAttrString] >= 500 then
                                    --状态类属性，非0即返回1
                                    changeValue = (changeValue == 0) and 0 or 1
                                    if changeValue == 1 then
                                        breakAll = true --标志跳出所有循环
                                        break
                                    end
                                end
                            end
                        end
                    end
                end --for
            end

            if breakAll then
                --跳出所有循环
                break
            end
        end --for
    end

    return changeValue
end

--- 设置元表操作(在生成实例后，此函数会自动被调用[自动处理])
--
function Hero:_setMeta()
    --- 读取当前战斗属性(并且self.mCurrentFightAttributes不存在对应的key)时触发
    -- 读取 self.mCurrentFightAttributes 表时，返回 self.mCurrentFightAttributesContent 表中对应的值
    -- @param table 读取的影子表
    -- @param key 读取影子表的KEY
    -- 返回存储区中对应的值
    self.mCurrentFightAttributesMeta.__index = function(table, key)
        local changeValue = 0 --BUFF导致的属性提升总值

        if FightEnum_FightAttr[key] ~= FightEnum_FightAttr.spd then
            changeValue = self:checkHeroAttrAccess(key)
        end

        return (self.mCurrentFightAttributesContent[key] or 0) + changeValue
    end
    --- 写入当前战斗属性(无论是否存在)时触发
    -- 写入 self.mCurrentFightAttributes 表时，写入 self.mCurrentFightAttributesContent 表中对应的值
    -- @param table 写入的影子表
    -- @param key 写入影子表的KEY
    -- @param value 写入影子表的值
    --
    self.mCurrentFightAttributesMeta.__newindex = function(table, key, value)
        --获取修改之前的属性值
        local beforeAttr = self.mCurrentFightAttributesContent[key] or 0

        if FightEnum_FightAttr[key] == FightEnum_FightAttr.rp then
            --修改怒气值

            if ((value or 0) > beforeAttr) and (self.mCurrentFightAttributes.banrp > 0) then
                --受”封怒“影响，不修改怒气属性值
                return
            end
        elseif FightEnum_FightAttr[key] == FightEnum_FightAttr.hp then
            --修改生命值

            if ((value or 0) > beforeAttr) and (self.mCurrentFightAttributes.banhp > 0) then
                --受”封血“影响，不修改生命属性值
                return
            end
        end

        --修改相应属性值
        self.mCurrentFightAttributesContent[key] = value
    end
    --- 读取原始战斗属性(并且self.mOriginalFightAttributes不存在对应的key)时触发
    -- 读取 self.mOriginalFightAttributes 表时，返回 self.mOriginalFightAttributesContent 表中对应的值
    -- @param table 读取的影子表
    -- @param key 读取影子表的KEY
    -- 返回存储区中对应的值
    self.mOriginalFightAttributesMeta.__index = function(table, key)
        local changeValue = 0 --BUFF导致的属性提升总值

        if FightEnum_FightAttr[key] == FightEnum_FightAttr.spd then
            changeValue = self:checkHeroAttrAccess(key)
        end
        return (self.mOriginalFightAttributesContent[key] or 0) + changeValue
    end
    --- 写入原始战斗属性(无论是否存在)时触发
    -- 写入 self.mOriginalFightAttributes 表时，写入 self.mOriginalFightAttributesContent 表中对应的值
    -- @param table 写入的影子表
    -- @param key 写入影子表的KEY
    -- @param value 写入影子表的值
    --
    self.mOriginalFightAttributesMeta.__newindex = function(table, key, value)
        self.mOriginalFightAttributesContent[key] = value
    end

    setmetatable(self.mCurrentFightAttributes, self.mCurrentFightAttributesMeta) --设置当前战斗属性元表
    setmetatable(self.mOriginalFightAttributes, self.mOriginalFightAttributesMeta) --设置原始战斗属性元表
end


--- 返回
--
return Hero