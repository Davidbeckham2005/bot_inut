--[[
--    文件名：TargetFunction
--    描述：目标处理函数(与当前英雄的存在状态相关)
--    创建人：饶建华
--    创建时间：2014-04-10 15:24
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

--[[
-- 目标模式:
--1.单前:攻击一个英雄
--      以下计算都以攻击矩阵位图来计算
--      1.攻击对方位图表中同列最前端的一个非空英雄位图（标记此位置为[targetPoint]）;若不存在非空英雄位图，则[targetPoint]位置设为同列最前端（第一排）
--      2.修正[targetPoint]位置到第一排
--      3.攻击对方与[targetPoint]同排英雄;若有多个，则先攻击距离[targetPoint]最近者;若最近距离英雄有多个，则取编号较小者
--      4.若[targetPoint]已在最后一排，则该功能结束，返回;否则[targetPoint]位置往后排移一格，攻击此位置上的英雄
--      5.循环到（3）继续
--2.单后:攻击一个英雄
--      以下计算都以攻击矩阵位图来计算
--      1.攻击对方位图表中同列最后端的一个非空英雄位图（标记此位置为[targetPoint]）;若不存在非空英雄位图，则[targetPoint]位置设为同列最后端（最后一排）
--      2.修正[targetPoint]位置到最后一排
--      3.攻击对方与[targetPoint]同排英雄;若有多个，则先攻击距离[targetPoint]最近者;若最近距离英雄有多个，则取编号较小者
--      4.若[targetPoint]已在第一排，则该功能结束，返回;否则[targetPoint]位置往前排移一格，攻击此位置上的英雄
--      5.循环到（3）继续
--3.前排;攻击最靠前一排;若该位置无英雄，则依次往后查找，直到找到最靠前一排
--4.后排;攻击最靠后一排;若该位置无英雄，则依次往前查找，直到找到最靠后一排
--5.竖排;攻击对方对应的一列英雄;若该位置无英雄，则先攻击列距离最近者;若列距离最近者有多个，则取列编号较小者
--6.随机;随机攻击对方指定个数的英雄
--7.全体;攻击对方所有英雄
--...特殊攻击(如：生命值高低;怒气值高低等)
--]]

local mTargetModeType = require("CSCommon.TargetModeType") --目标模式类型定义
local mTargetMode = require("CSCommon.TargetMode") --目标模式
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作

--- 从被攻击方的目标序列表中获取目标
-- @param targetSequenceTable 目标序列表
-- @param battleMatrix 战斗矩阵
-- 返回目标位图索引
local function getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)
local target = {}

--结合目标序列表及英雄状态，确定目标
local locBattleMatrixHeros = battleMatrix.mHeros
for _, v in ipairs(targetSequenceTable) do
    target = {}
    for _, vv in ipairs(v) do
        if locBattleMatrixHeros[vv] and locBattleMatrixHeros[vv]:isAlive() then
            --英雄存在，并且存活
            target[#target + 1] = vv
        end
    end

    if #target > 0 then
        --已获取目标
        break
    end
end

return target
end

--- 移除无效的英雄位图目标序列表中的索引
-- @param targetSequenceTable 目标序列表
-- @param battleMatrix 战斗矩阵
--
local function removeInvalidHeroBitmapIndexOfTargetSequenceTable(targetSequenceTable, battleMatrix)
--结合目标序列表及英雄状态，确定目标
local removeIndexTable1 = {}
local locBattleMatrixHeros = battleMatrix.mHeros
for i, v in ipairs(targetSequenceTable) do
    local removeIndexTable2 = {}
    for ii, vv in ipairs(v) do
        if (not locBattleMatrixHeros[vv]) or (not locBattleMatrixHeros[vv]:isAlive()) then
            --无效英雄位置索引
            removeIndexTable2[#removeIndexTable2 + 1] = ii
        end
    end

    mTable:removeElementsByIndexTable(v, removeIndexTable2)

    if #v == 0 then
        --空table，移除
        removeIndexTable1[#removeIndexTable1 + 1] = i
    end
end

mTable:removeElementsByIndexTable(targetSequenceTable, removeIndexTable1)
end

-- 移除目标位图索引中无效的英雄位图索引
local function removeInvalidHeroBitmapIndex(targetBitmapIndex, battleMatrix)
local removeIndexTable = {}
local locBattleMatrixHeros = battleMatrix.mHeros
for i, v in ipairs(targetBitmapIndex) do
    if (not locBattleMatrixHeros[v]) or (not locBattleMatrixHeros[v]:isAlive()) then
        --无效英雄位置索引
        removeIndexTable[#removeIndexTable + 1] = i
    end
end

mTable:removeElementsByIndexTable(targetBitmapIndex, removeIndexTable)
end

-- 目标处理函数
local TargetFunction =
{
------------------------------------------------------------
--- 目标模式：自身
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetSelf = function(slotID, battleMatrix)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex then
    --槽位号转位图索引成功
    targetBitmapIndex[#targetBitmapIndex + 1] = heroBitmapIndex
end

return targetBitmapIndex
end,

------------------------------------------------------------
--- 目标模式：单前
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetSingleFront = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eSingleFront](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

return targetBitmapIndex
end,

--- 目标模式：单后
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetSingleBack = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eSingleBack](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

return targetBitmapIndex
end,

--- 目标模式：前排
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetRowFront = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eRowFront](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

return targetBitmapIndex
end,

--- 目标模式：后排
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetRowBack = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eRowBack](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

return targetBitmapIndex
end,

--- 目标模式：竖排
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetOneColumn = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--选选择单前目标
--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eSingleFront](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

if #targetBitmapIndex > 0 then
    --选择单前目标同一竖排的有效目标
    local x, y = battleMatrix:bitmapIndexToCoordinate(targetBitmapIndex[1]) --位图转为坐标
    targetBitmapIndex = battleMatrix:getColumnBitmap(y) --获取这一竖排的英雄位图(可能不存在英雄或非存活的英雄)
    removeInvalidHeroBitmapIndex(targetBitmapIndex, battleMatrix) --移除目标位图索引中无效的英雄位图索引
end

return targetBitmapIndex
end,

--- 目标模式：随机
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetRandom = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--随机选取targetNumber个存活的英雄
local allAliveHeros = battleMatrix:getRandAliveHeros(magic, targetNumber)
for _, v in ipairs(allAliveHeros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：全体
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetAll = function(slotID, battleMatrix, reverseTarget)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

--获取被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
local targetSequenceTable = mTargetMode[mTargetModeType.eAll](heroBitmapIndex, battleMatrix, reverseTarget)

--结合攻击目标序列表及英雄状态，确定攻击目标
targetBitmapIndex = getTargetFromTargetSequenceTable(targetSequenceTable, battleMatrix)

return targetBitmapIndex
end,

--- 目标模式：生命最高
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetHPMax = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取生命值最高的存活英雄
local heros = battleMatrix:getHPMaxAliveHeros(magic, targetNumber)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：生命最低
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetHPMin = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取生命值最高的存活英雄
local heros = battleMatrix:getHPMinAliveHeros(magic, targetNumber)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：怒气最高
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetRPMax = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取生命值最高的存活英雄(排除攻击者自身)
local heros = battleMatrix:getRPMaxAliveHeros(magic, targetNumber, slotID)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：怒气最低
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetRPMin = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取生命值最低的存活英雄(排除攻击者自身)
local heros = battleMatrix:getRPMinAliveHeros(magic, targetNumber, slotID)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：损血最多
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetHPLossMax = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取损血最多的存活英雄
local heros = battleMatrix:getHPLossMaxAliveHeros(magic, targetNumber)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：战力最高
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param targetNumber 选取多少个英雄(默认1个)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetFightingForceMax = function(slotID, battleMatrix, reverseTarget, targetNumber)
targetNumber = targetNumber or 1 --默认选1个英雄
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取战力最高的存活英雄
local heros = battleMatrix:getFightingForceMaxAliveHeros(magic, targetNumber)
--获取各个英雄的位图索引
for _, v in ipairs(heros) do
    targetBitmapIndex[#targetBitmapIndex + 1] = v:getHeroBitmapIndex()
end

return targetBitmapIndex
end,

--- 目标模式：溅射范围(只能用在BUFF目标选择中;物理攻击不能使用此目标模式)
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param attackTargetBitmapIndex (物理)被攻击英雄(目标)位图序列(只有在选择BUFF目标时，才有此数据)
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetSputteringRange = function(slotID, battleMatrix, attackTargetBitmapIndex)
--[[
先取物理攻击目标;取每个物理攻击周围(+)的目标;然后去重复，去物理攻击目标
例：
4(4) 1(1)     7(-1) 10(-4)
5(5) 2(2)     8(-2) 11(-5)
6(6) 3(3)     9(-3) 12(-6)
如：物理攻击 8/11
8->7/9/11
11->8/10/12
结果：7/9/10/12(槽位号)
返回：{-1,-3,-4,-6}(位图索引)
--]]
local targetBitmapIndex = {}
local bitmapIndexs = {}

--坐标检测，如果存在存活英雄，则在bitmapIndexs中标记位图索引
function checkCoordinate(x, y)
    local neighborsBitmapIndex = battleMatrix:checkCoordinateValid(x, y) --相邻存活英雄的位图索引
    if neighborsBitmapIndex then
        bitmapIndexs[neighborsBitmapIndex] = true --标志此位图为相邻的存活英雄
    end
end

-- 遍历所有被物理攻击的目标，标志四周存活的英雄位图索引
for _, v in ipairs(attackTargetBitmapIndex) do
    local x, y = battleMatrix:bitmapIndexToCoordinate(v) --位图索引转坐标

    --检测相邻四周是否存在存活英雄(这种设计具有去重复功能)
    checkCoordinate(x + 1, y)
    checkCoordinate(x - 1, y)
    checkCoordinate(x, y + 1)
    checkCoordinate(x, y - 1)
end

--去除物理攻击目标
for _, v in ipairs(attackTargetBitmapIndex) do
    bitmapIndexs[v] = nil
end

--构造返回结果
for k, v in pairs(bitmapIndexs) do
    if v then
        targetBitmapIndex[#targetBitmapIndex + 1] = k
    end
end

return targetBitmapIndex
end,

--- 目标模式：指定目标[选择指定英雄模型ID的英雄](只能用在BUFF目标选择中;物理攻击不能使用此目标模式)
-- @param slotID 发起攻击的英雄槽位号
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- @param heroModelID 英雄模型ID
-- 返回被攻击方的一次攻击目标位图索引表{英雄位置索引1[,英雄位置索引2,...]}
targetDesignatedHero = function(slotID, battleMatrix, reverseTarget, heroModelID)
local targetBitmapIndex = {}
local heroBitmapIndex = battleMatrix:slotIDToHeroBitmapIndex(slotID) --根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
if heroBitmapIndex == nil then
    --槽位号转位图索引失败
    return targetBitmapIndex
end

if heroModelID == nil then
    --无效的英雄模型ID
    return targetBitmapIndex
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--获取指定目标英雄
local hero = battleMatrix:getHeroByHeroModelID(magic, heroModelID)
--获取英雄的位图索引
if hero then
    targetBitmapIndex[#targetBitmapIndex + 1] = hero:getHeroBitmapIndex()
end

return targetBitmapIndex
end,
}


--- 返回
--
return TargetFunction
