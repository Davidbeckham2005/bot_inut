--[[
--    文件名：FightRetData
--    描述：每个战斗回合的返回数据结构(对外模块接口)
--    创建人：饶建华
--    创建时间：2014-04-08 16:10
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

require("CSCommon.NewObject") --将各种类实例化出实体

local locTableInsert = table.insert

--[[
-- 注意：避免直接使用默认实例，使用时，需要用newObject产生实体;用法如：
-- local mFightRetData = newObject(FightRetData)
--]]

---------------------------------------
-- 结构类型
FightRetData_StructType = {
eStructFightRecord = 1, --每一次攻击步骤的数据结构
eStructAffectList = 2, --每一个被攻击者数据结构
eStructAffectBuffInfo = 3, --BUFF信息数据结构
}

---------------------------------------
-- BUFF状态(表明现在是因为什么原因才产生此结构数据)
FightRetData_BuffState = {
eBuffStateStart = 1, --BUFF开始
eBuffStateEnd = 2, --BUFF结束
eBuffStateChangeAttr = 3, --BUFF导致的属性改变
}

---------------------------------------
-- BUFF的标志(根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRetData_BuffFlag = {
eBuffFlagReborn = 1, --重生(受致命伤不死)
eBuffFlagDeBuff = 2, --清除负面效果
eBuffFlagSelfCampAddBlood = 3, --给我方队员加血
eBuffFlagOtherCampAddHurt = 4, --给敌方队员增加伤害
eBuffFlagImmuneBanAct = 5, --免疫眩晕功能触发
eBuffFlagImmuneBanRA = 6, --免疫沉默功能触发
eBuffFlagImmuneBanNA = 7, --免疫麻痹功能触发
eBuffFlagImmuneBanRP = 8, --免疫封怒功能触发
eBuffFlagImmuneBanHP = 9, --免疫封血功能触发
eBuffFlagImmuneCUTRP = 10, --免疫降怒功能触发
eBuffFlagImmuneThorn = 11, --免疫反伤功能触发
eBuffFlagImmuneDebuff = 12, --免疫负面效果(非控制类)功能触发
eBuffFlagImmuneDie = 13, --免疫致命一击功能触发
}

---------------------------------------
-- 战役结果的类型
FightRetData_ResultType = {
eResultNormal = 1, --战役正常结束
eResultTimeout = 2, --战役超时结束
eResultAllDead = 3, --双方英雄同时阵亡
}

---------------------------------------
-- 攻击效果类型
FightRetData_EffectType = {
--闪避>暴击>格挡>正常伤害
eEffectDodge = 1, --闪避
eEffectCrit = 2, --暴击
eEffectBlock = 3, --格挡
eEffectNormalAttack = 4, --正常伤害(普通攻击)
eEffectTreatment = 5, --治疗
eEffectCritTreatment = 6, --暴击治疗
}

---------------------------------------
-- 调用错误状态码类型(出现非eInvokeErrorStatus_OK状态时，说明程序或使用异常，可以立即终止战斗[战斗作为失败处理])
FightRetData_InvokeErrorStatus = {
eOK = 1, --调用正常
eErrorUseManSkill = 2, --手动使用技能时，不满足使用技攻条件
eNoVictimHero = 3, --未找到被攻击英雄(现在未使用)
}

---------------------------------------
-- 对服务端的错误提示(提示服务端发生的错误)
-- FightRetData_ServerErrorNotice = {
-- }

--========================================
--返回数据结构示例
--[[
local FightRetData = {
invokeErrorStatus = nil, --调用错误状态码类型[FightRetData_InvokeErrorStatus]
isWin = nil, --是否胜利(true:胜利; false:失败; nil:战役未结束)
resultType = nil, --战役结果类型[FightRetData_ResultType](如：正常、超时、双方同时阵亡等)[只在战役结果时返回此值;其它情况下返回nil]
roundCount = nil, --当前回合数
fightCount = nil, --每个回合内的战斗次数
deadHeros = --本次阵亡的英雄列表(一个或多个DeadHero结构)
{
{
--DeadHero 1(本次阵亡的一个英雄数据结构)
deadSlotID = nil, --阵亡英雄槽位号
attackSlotID = nil, --攻击英雄槽位号(不一定存在此值)
attackHeroAddRP = nil, --攻击英雄怒气增加值(不一定存在此值)
},
--更多此结构
--...
},
FightRecords = --每一次攻击步骤的数据(一个或多个FightRecord结构)
{
{
--FightRecord 1(一次攻击步骤的数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
stepID = nil, --当前攻击步骤ID
hp = nil, --攻击者生命值增减(如BUFF影响等)
rp = nil, --攻击者怒气值增减(如：使用技能后，怒气值减少)
-- spd = nil, --攻击者速度
posID = nil, --攻击者位置(见BattleCalc模块)
isSecondFight = nil, --攻击者是否为第二批上场英雄
SkillID = nil, --攻击者使用的技能ID
AffectLists = --每一次攻击步骤中，每一个被攻击者的数据或BUFF信息数据(一个或多个AffectList结构)
{
{
--AffectList 1(一个被攻击者数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
posID = nil, --被攻击者位置(见BattleCalc模块)
isSecondFight = nil, --被攻击者是否为第二批上场英雄
hp = nil, --被攻击者生命值增减
rp = nil, --被攻击者怒气值增减
effect = nil, --被攻击者效果类型[FightRetData_EffectType](如：普通、暴击、闪避、格挡等)
FightRecords = {}, --嵌套攻击数据
},
{--AffectList 2
},
--AffectList n
--可能存在多个此结构
--...
{
--AffectBuffInfo 1(一个BUFF信息数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = {}, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
}
{--AffectBuffInfo 2
},
--AffectBuffInfo n
--可能存在多个此结构
--...
},
beforeCalcBuffRecords = --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
{
{
--AffectBuffInfo 1(一个BUFF信息数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = {}, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
},
{--AffectBuffInfo 2
},
--AffectBuffInfo n
--可能存在多个此结构
--...
},
afterCalcBuffRecords = --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)
{
{
--AffectBuffInfo 1(一个BUFF信息数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = {}, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
},
{--AffectBuffInfo 2
},
--AffectBuffInfo n
--可能存在多个此结构
--...
},
},
{--FightRecord 2
},
--FightRecord n
--可能存在多个此结构
--...
},
beforeCalcBuffRecords = --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
{
{
--AffectBuffInfo 1(一个BUFF信息数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = {}, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
},
{--AffectBuffInfo 2
},
--AffectBuffInfo n
--可能存在多个此结构
--...
},
afterCalcBuffRecords = --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)
{
{
--AffectBuffInfo 1(一个BUFF信息数据结构)
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = {}, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
},
{--AffectBuffInfo 2
},
--AffectBuffInfo n
--可能存在多个此结构
--...
},
}
--]]

---------------------------------------
-- 每一个被攻击者数据结构
local AffectList = {
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
posID = nil, --被攻击者位置(见BattleCalc模块)
isSecondFight = nil, --被攻击者是否为第二批上场英雄
hp = nil, --被攻击者生命值增减
rp = nil, --被攻击者怒气值增减
effect = nil, --被攻击者效果类型[FightRetData_EffectType](如：普通、暴击、闪避、格挡等)
FightRecords = nil, --嵌套攻击数据
beforeCalcBuffRecords = nil, --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
afterCalcBuffRecords = nil, --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)
}

---------------------------------------
-- BUFF信息数据结构
local AffectBuffInfo = {
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
bStartFighting = nil, --指示是否为开场触发
buffState = nil, --BUFF状态[FightRetData_BuffState枚举]，表明现在是因为什么原因才产生此结构数据(BUFF开始、BUFF结束、BUFF导致的属性改变)
buffHeroPosID = nil, --携带BUFF的英雄位置ID(注意：不一定是BUFF作用者英雄[BUFF作用者英雄由posID指定])[FightRetData_BuffState.eBuffStateChangeAttr状态下发送]
buffID = nil, --BUFF技能ID
uniqueID = nil, --用于以区分同一个BuffID在BUFF队列中存在多条(实例ID)
posID = nil, --BUFF受体位置(见BattleCalc模块)
bUIDisplayable = nil, --指示该BUFF是否可以显示在界面上(若为true，则可以显示;否则不显示)
--某些条件下(比如当buffState==FightRetData_BuffState.eBuffStateEnd时)，以下字段可能为nil
changeCurrentValue = nil, --改变的是当前值还是原始值(boolean:true改变当前值;false改变原始值)
attrType = nil, --属性值(见FightEnum_FightAttr枚举)
attrPromoteOrReduce = nil, --指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
attrChangeValue = nil, --属性改变值
buffFlag = nil, --BUFF的标志[FightRetData_BuffFlag枚举](根据此标志，可能会返回给调用者特殊的状态标志;如：英雄受致命伤不死;清除负面效果 等)
FightRecords = nil, --嵌套攻击数据(比如当”护盾“结束时，会给对方所有英雄造成伤害)
}

---------------------------------------
-- 每一次攻击步骤的数据结构
local FightRecord = {
structType = nil, --指示此结构的类型(见FightRetData_StructType枚举)
stepID = nil, --当前攻击步骤ID
hp = nil, --攻击者生命值增减(如BUFF影响等)
rp = nil, --攻击者怒气值增减(如：使用技能后，怒气值减少)
-- spd = nil, --攻击者速度
posID = nil, --攻击者位置(见BattleCalc模块)
isSecondFight = nil, --攻击者是否为第二批上场英雄
SkillID = nil, --攻击者使用的技能ID
AffectLists = nil, --每一次攻击步骤中，每一个被攻击者的数据或BUFF信息数据(一个或多个AffectList结构)
beforeCalcBuffRecords = nil, --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
afterCalcBuffRecords = nil, --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)
}

---------------------------------------
--- 新创建一个攻击步骤的数据结构
-- 返回新创建的攻击步骤数据结构
function AffectList:newFightRecord()
    local fightRecord = newObject(FightRecord)
    fightRecord.structType = FightRetData_StructType.eStructFightRecord

    return fightRecord
end

--- 新创建一个BUFF信息数据结构
-- 返回新创建的BUFF信息数据结构
function AffectList:newAffectBuffInfo()
    local affectBuffInfo = newObject(AffectBuffInfo)
    affectBuffInfo.structType = FightRetData_StructType.eStructAffectBuffInfo

    return affectBuffInfo
end

--- 将新创建并填充好内容的数据结构加入相应位置
-- @param data 加入的数据结构
-- @param bBeforeBuff 指示是否为计算之前的BUFF
--
function AffectList:insertData(data, bBeforeBuff)
    if data.structType == FightRetData_StructType.eStructFightRecord then
        if self.FightRecords == nil then
            self.FightRecords = {}
        end

        locTableInsert(self.FightRecords, data)
    elseif data.structType == FightRetData_StructType.eStructAffectBuffInfo then
    if bBeforeBuff then
        --计算之前的BUFF
        if self.beforeCalcBuffRecords == nil then
            self.beforeCalcBuffRecords = {}
        end

        locTableInsert(self.beforeCalcBuffRecords, data)
    else
    --计算之后的BUFF
    if self.afterCalcBuffRecords == nil then
        self.afterCalcBuffRecords = {}
    end

    locTableInsert(self.afterCalcBuffRecords, data)
end
end
end

---------------------------------------

--- 新创建一个攻击步骤的数据结构
-- 返回新创建的攻击步骤数据结构
function AffectBuffInfo:newFightRecord()
    local fightRecord = newObject(FightRecord)
    fightRecord.structType = FightRetData_StructType.eStructFightRecord

    return fightRecord
end

--- 将新创建并填充好内容的数据结构加入相应位置
-- @param data 加入的数据结构
--
function AffectBuffInfo:insertData(data)
    if data.structType == FightRetData_StructType.eStructFightRecord then
        if self.FightRecords == nil then
            self.FightRecords = {}
        end

        locTableInsert(self.FightRecords, data)
    end
end

--- 设置指示改变值是提升还是降低(这里只是说明 1：提升 或 -1：降低; 不会指明具体值[因为此时还不知道具体值])
function AffectBuffInfo:setAttrPromoteOrReduce(addValue)
    if addValue >= 0 then
        --提升
        self.attrPromoteOrReduce = 1
    else
    --降低
    self.attrPromoteOrReduce = -1
end
end

---------------------------------------

--- 获取AffectLists条目数
-- 返回AffectLists条目数
function FightRecord:getAffectListCount()
    if self.AffectLists == nil then
        return 0
    end

    return #self.AffectLists
end

--- 新创建一个被攻击者数据结构
-- 返回新创建的被攻击者数据结构
function FightRecord:newAffectList()
    local affectList = newObject(AffectList)
    affectList.structType = FightRetData_StructType.eStructAffectList

    return affectList
end

--- 新创建一个BUFF信息数据结构
-- 返回新创建的BUFF信息数据结构
function FightRecord:newAffectBuffInfo()
    local affectBuffInfo = newObject(AffectBuffInfo)
    affectBuffInfo.structType = FightRetData_StructType.eStructAffectBuffInfo

    return affectBuffInfo
end

--- 将新创建并填充好内容的数据结构加入相应位置
-- @param data 加入的数据结构
-- @param bBeforeBuff 指示是否为计算之前的BUFF
--
function FightRecord:insertData(data, bBeforeBuff)
    if data.structType == FightRetData_StructType.eStructAffectList then
        if self.AffectLists == nil then
            self.AffectLists = {}
        end

        locTableInsert(self.AffectLists, data)
    elseif data.structType == FightRetData_StructType.eStructAffectBuffInfo then
    if bBeforeBuff then
        --计算之前的BUFF
        if self.beforeCalcBuffRecords == nil then
            self.beforeCalcBuffRecords = {}
        end

        locTableInsert(self.beforeCalcBuffRecords, data)
    else
    --计算之后的BUFF
    if self.afterCalcBuffRecords == nil then
        self.afterCalcBuffRecords = {}
    end

    locTableInsert(self.afterCalcBuffRecords, data)
end
end
end

---------------------------------------
-- 本次阵亡的一个英雄数据结构
local DeadHero = {
deadSlotID = nil, --阵亡英雄槽位号
attackSlotID = nil, --攻击英雄槽位号(不一定存在此值)
attackHeroAddRP = nil, --攻击英雄怒气增加值(不一定存在此值)
}

---------------------------------------
-- 每个战斗回合的返回数据结构
local FightRetData = {
invokeErrorStatus = nil, --调用错误状态码类型[FightRetData_InvokeErrorStatus]
isWin = nil, --是否胜利(true:胜利; false:失败; nil:战役未结束)
resultType = nil, --战役结果类型[FightRetData_ResultType](如：正常、超时、双方同时阵亡等)[只在战役结果时返回此值;其它情况下返回nil]
roundCount = nil, --当前回合数
fightCount = nil, --每个回合内的战斗次数
deadHeros = {}, --本次阵亡的英雄列表(一个或多个DeadHero结构)
FightRecords = nil, --每一次攻击步骤的数据(一个或多个FightRecord结构)
beforeCalcBuffRecords = nil, --每一次攻击所带的单独计算之前的BUFF信息数据(一个或多个AffectBuffInfo结构)
afterCalcBuffRecords = nil, --每一次攻击所带的单独计算之后的BUFF信息数据(一个或多个AffectBuffInfo结构)

--以下结构不会返回，只作为临时存储数据使用
deadHerosSlotID = {}, --本次阵亡英雄槽位号列表(用于快速检测指定英雄是否已存在于阵亡表中)
}

--- 获取FightRecords条目数
-- 返回FightRecords条目数
function FightRetData:getFightRecordCount()
    if self.FightRecords == nil then
        return 0
    end

    return #self.FightRecords
end

--- 新创建一个阵亡英雄数据结构
-- 返回新创建的阵亡英雄数据结构
function FightRetData:newDeadHero()
    local deadHero = newObject(DeadHero)

    return deadHero
end

--- 将新创建并填充好内容的阵亡英雄数据结构加入相应位置
-- @param deadHero 加入的阵亡英雄数据结构
--
function FightRetData:insertDeadHero(deadHero)
    locTableInsert(self.deadHeros, deadHero)
    if self.deadHerosSlotID and deadHero.deadSlotID then
        self.deadHerosSlotID[deadHero.deadSlotID] = true
    end
end

--- 检测阵亡英雄是否已存在于阵亡英雄表中
-- @param deadSlotID 阵亡英雄槽位号
-- 如果存在于阵亡英雄表中则返回 true;否则返回 false 或 nil
function FightRetData:isDeadHeroInDeadHeros(deadSlotID)
    return self.deadHerosSlotID and self.deadHerosSlotID[deadSlotID]
end

--- 新创建一个攻击步骤的数据结构
-- 返回新创建的攻击步骤数据结构
function FightRetData:newFightRecord()
    local fightRecord = newObject(FightRecord)
    fightRecord.structType = FightRetData_StructType.eStructFightRecord

    return fightRecord
end

--- 新创建一个BUFF信息数据结构
-- 返回新创建的BUFF信息数据结构
function FightRetData:newAffectBuffInfo()
    local affectBuffInfo = newObject(AffectBuffInfo)
    affectBuffInfo.structType = FightRetData_StructType.eStructAffectBuffInfo

    return affectBuffInfo
end

--- 将新创建并填充好内容的数据结构加入相应位置
-- @param data 加入的数据结构
-- @param bBeforeBuff 指示是否为计算之前的BUFF
--
function FightRetData:insertData(data, bBeforeBuff)
    if data.structType == FightRetData_StructType.eStructFightRecord then
        if self.FightRecords == nil then
            self.FightRecords = {}
        end

        locTableInsert(self.FightRecords, data)
    elseif data.structType == FightRetData_StructType.eStructAffectBuffInfo then
    if bBeforeBuff then
        --计算之前的BUFF
        if self.beforeCalcBuffRecords == nil then
            self.beforeCalcBuffRecords = {}
        end

        locTableInsert(self.beforeCalcBuffRecords, data)
    else
    --计算之后的BUFF
    if self.afterCalcBuffRecords == nil then
        self.afterCalcBuffRecords = {}
    end

    locTableInsert(self.afterCalcBuffRecords, data)
end
end
end


---------------------------------------
--- 返回
--
return FightRetData
