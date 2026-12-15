--[[
--    文件名：ShadowHeros
--    描述：影子英雄管理
--    创建人：饶建华
--    创建时间：2016-06-01 20:32
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local ShadowHeros = {
mSdwHeros = {}, --影子英雄
}


--- 处理影子英雄和真身之间的出场顺序(影子英雄先出场)
-- 注意：这里会将外部的真身和影子英雄做一个转换
--      转换前：heros为真身英雄 sdwHeros为影子英雄(对外部来说的真身和影子英雄)
--      转换后：heros为先出场的英雄 sdwHeros为先出场英雄死亡后才出场的英雄(战斗逻辑内部均以此结构为基准来进行战斗)
-- @param maxHeroCount 最大英雄数
-- @param heros 友敌双方英雄数据
-- @param sdwHeros 影子英雄数据
--
function ShadowHeros:adjustHerosOrder(maxHeroCount, heros, sdwHeros)
    for i = 1, maxHeroCount do
        if heros[i] and sdwHeros[i] then
            --真身和影子英雄均存在
            --设置影子英雄标志
            sdwHeros[i]:setIsShadowHero(true)
            --影子英雄先出战，所以这里进行交换
            heros[i], sdwHeros[i] = sdwHeros[i], heros[i]
        end
    end
end

--- 初始化
-- @param battleCalc 战役计算模块
-- @param shadowHeros 影子英雄数据
--
function ShadowHeros:init(battleCalc, sdwHeros)
    local locSelfSdwHeros = self.mSdwHeros
    for i = 1, battleCalc.mBattleMatrix.mHeroCount do
        if battleCalc.mHeros[i] and sdwHeros[i] then
            --深拷贝影子英雄到战斗模块内部
            locSelfSdwHeros[i] = newObject(sdwHeros[i])
            --设置此英雄为第二批战斗英雄
            locSelfSdwHeros[i]:setIsSecondFight(true)
            --编入槽位号
            locSelfSdwHeros[i]:setSlotID(i)
            --在每个英雄对象上增加对战役计算模块的引用
            locSelfSdwHeros[i]:setBattleCalc(battleCalc)
            --自动设置原始战斗属性值(深拷贝当前战斗属性)
            locSelfSdwHeros[i]:autoSetOriginalFightAttributes()
            --设置位图索引
            locSelfSdwHeros[i]:setHeroBitmapIndex(battleCalc.mHeros[i]:getHeroBitmapIndex())
            --设置是否为“我方英雄”
            locSelfSdwHeros[i]:setIsFriendsHero(battleCalc.mHeros[i]:getIsFriendsHero())
        end
    end
end

--- 影子英雄替换操作
function ShadowHeros:insteadSdwHeros(battleCalc, deadHeroBitmapIndex)
    local locBattleCalcBattleMatrixHeros = battleCalc.mBattleMatrix.mHeros
    local locSelfSdwHeros = self.mSdwHeros
    for _, v in ipairs(deadHeroBitmapIndex) do
        local hero = locBattleCalcBattleMatrixHeros[v]
        local heroSlotID = hero:getSlotID()

        if locSelfSdwHeros[heroSlotID] then
            --存在影子英雄

            --影子英雄替换掉死亡的英雄
            battleCalc.mHeros[heroSlotID] = locSelfSdwHeros[heroSlotID] --替换battleCalc中的英雄
            locBattleCalcBattleMatrixHeros[v] = locSelfSdwHeros[heroSlotID] --替换mBattleMatrix中的英雄
            for i, existHero in ipairs(battleCalc.mExistHeros) do
                if existHero:getSlotID() == heroSlotID then
                    battleCalc.mExistHeros[i] = locSelfSdwHeros[heroSlotID] --替换battleCalc.mExistHeros中的英雄
                    break
                end
            end

            locSelfSdwHeros[heroSlotID] = nil --影子英雄使用后清空
        end
    end
end

--- 获取影子英雄
-- @param idx 影子英雄索引号
-- 返回影子英雄
function ShadowHeros:getSdwHero(idx)
    return self.mSdwHeros[idx]
end

--- 设置影子英雄
-- @param idx 影子英雄索引号
-- @param sdwHero 影子英雄
--
function ShadowHeros:setSdwHero(idx, sdwHero)
    self.mSdwHeros[idx] = sdwHero
end

--- 获取包含影子英雄在内的所有存活英雄
-- @param battleCalc 战役计算模块
-- 返回获取的包含影子英雄在内的所有存活英雄
function ShadowHeros:existHerosWithShadow(battleCalc)
    local existHeros = {}

    --新生成一个存在英雄表
    for _, v in ipairs(battleCalc.mExistHeros) do
        existHeros[#existHeros + 1] = v
    end

    --将影子英雄表中的英雄加入新生成的存在英雄表中
    for _, sdwHero in pairs(self.mSdwHeros) do
        existHeros[#existHeros + 1] = sdwHero
    end

    return existHeros
end


--- 返回
--
return ShadowHeros
