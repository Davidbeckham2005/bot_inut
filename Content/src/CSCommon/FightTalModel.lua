--[[
--    文件名：FightTalModel
--    描述：战斗天赋模型处理
--    创建人：饶建华
--    创建时间：2014-08-04 16:42
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local FightTalModel = {}

local mFightBuffModel = require("CSCommon.FightBuffModel") --战斗BUFF模型处理
local mTypeConvert = require("CSCommon.LMType.TypeConvert") --Lua类型转换


--- 初始化一个英雄的天赋
-- @param battleCalc 战役计算模块
-- @param hero 英雄
--
function FightTalModel:initAHeroTal(battleCalc, hero)
    local rawBuffList = hero:getTalBuffList()
    local buffIdTable
    if type(rawBuffList) == "table" then
        buffIdTable = {}
        local seen = {}
        for _, v in ipairs(rawBuffList) do
            local id = tonumber(v)
            if id and id ~= 0 and not seen[id] then
                seen[id] = true
                buffIdTable[#buffIdTable + 1] = id
            end
        end
    else
        buffIdTable = mTypeConvert:stringWithCommaToNumberTable(rawBuffList, true, true)
    end
    for _, v in ipairs(buffIdTable) do
        --加入BUFF队列(将whoAddBuff设置为空)
        mFightBuffModel:addBuffToBuffList(battleCalc, hero, v, nil, nil, nil, true, 0, battleCalc.mFightRetData, nil, nil, nil)
    end
end

--- 天赋初始化操作
-- @param battleCalc 战役计算模块
--
function FightTalModel:initTal(battleCalc)
    --遍历英雄，处理天赋相关的BUFF技能ID串
    local existHeros = battleCalc.mShadowHeros:existHerosWithShadow(battleCalc) --获取包含影子英雄在内的所有存活英雄

    for _, existHero in ipairs(existHeros) do
        if existHero:isAlive() then
            --增加开场触发后，开场时有可能将某些英雄打死，此时死亡的英雄不再加载天赋BUFF
            self:initAHeroTal(battleCalc, existHero)
        end
    end
end

--- 返回
--
return FightTalModel
