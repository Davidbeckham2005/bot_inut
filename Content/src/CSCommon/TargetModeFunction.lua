--[[
--    文件名：TargetModeFunction
--    描述：目标模式处理函数(与当前英雄的存在状态无关，只与英雄的可能分布位置有关)
--    创建人：饶建华
--    创建时间：2014-04-04 16:08
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--    注意：缓存带有状态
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

local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测

local locMathAbs = math.abs

-------------------------------------------
-- 普通函数

--- 目标模式参数检查
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战役矩阵
-- 通过检查返回true;否则返回false
local function checkParameters(heroBitmapIndex, battleMatrix)
--[[
--参数检查
if not mTypeDetect:isType(battleMatrix, "table") then
    return false
end
if not mTypeDetect:isType(battleMatrix.mHeros, "table") then
    return false
end
if not mTypeDetect:isType(battleMatrix.mHeroBitmap, "table") then
    return false
end
if not mTypeDetect:isInteger(battleMatrix.x, 1) then
    return false
end
if not mTypeDetect:isInteger(battleMatrix.y, 1) then
    return false
end
if not mTypeDetect:isAbsInteger(heroBitmapIndex, 1, battleMatrix.x * battleMatrix.y) then
    return false
end
if not battleMatrix.mHeroBitmap[heroBitmapIndex] then
    return false --发起攻击的英雄不存在
end
--]]

return true
end

--- 检测位图索引是否已经在排除位图索引表中，并将位图索引添加到排除位图索引表中
-- @param excludeBitmapIndex 排除位图索引表
-- @param bitmapIndex 位图索引
-- 若排除位图索引表中不存在，则返回true;否则返回false
local function excludeBitmapIndexDetectAdd(excludeBitmapIndex, bitmapIndex)
--[[
--参数检查
if not mTypeDetect:isType(excludeBitmapIndex, "table") then
    return false
end
if not mTypeDetect:isAbsInteger(bitmapIndex, 1) then
    return false
end
--]]

if excludeBitmapIndex[bitmapIndex] then
    return false --排除位图索引表中已存在
end

--排除位图索引表中不存在
excludeBitmapIndex[bitmapIndex] = true

return true
end

--- 添加位图索引到目标序列表
-- @param battleMatrix 战役矩阵
-- @param targetSequenceTable 目标序列表
-- @param excludeBitmapIndex 排除位图索引表
-- @param bitmapIndex 位图索引
-- 成功返回true;否则返回false
local function addBitmapIndexToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, bitmapIndex)
if not battleMatrix.mHeroBitmap[bitmapIndex] then
    return false --不存在英雄
end

--bitmapIndex先经排除位图索引表检测，以确认未重复则添加一次目标
if not excludeBitmapIndexDetectAdd(excludeBitmapIndex, bitmapIndex) then
    return false
end

local oneTarget = {} --一次目标所包含的对方英雄(组)
oneTarget[#oneTarget + 1] = bitmapIndex --本次目标包含这个英雄

targetSequenceTable[#targetSequenceTable + 1] = oneTarget --添加一次目标

return true
end

--- 添加坐标对应的位图索引到目标序列表
-- @param battleMatrix 战役矩阵
-- @param targetSequenceTable 目标序列表
-- @param excludeBitmapIndex 排除位图索引表
-- @param x x坐标
-- @param y y坐标
-- 成功返回true;否则返回false
local function addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, x, y)
local bitmapIndex = battleMatrix:coordinateToBitmapIndex(x, y)
if not bitmapIndex then
    return false --坐标转为位图索引出错
end

return addBitmapIndexToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, bitmapIndex)
end

-------------------------------------------
-- 目标模式处理函数
local TargetModeFunction =
{
------------------------------------------------------------
--- 目标模式：单前
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetSingleFront = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable --参数检查
end

--缓存中查找(将reverseTarget二值化成两个字符串;默认情况下reverseTarget可能存在三态：true、false、nil)
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetSingleFront", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

local heroCoordinate = {} --存储英雄坐标
heroCoordinate.x, heroCoordinate.y = battleMatrix:bitmapIndexToCoordinate(heroBitmapIndex)

--1.攻击对方位图表中同列最前端的一个非空英雄（标记此位置为[targetPoint]）;若不存在非空英雄，则[targetPoint]位置设为同列最前端（第一排）
--获取对方同一列位图
local bitmapColumns = battleMatrix:getColumnBitmap(magic * locMathAbs(heroCoordinate.y))
local targetPoint = {}
local excludeBitmapIndex = {} --被排除的位图索引，防止同一英雄出现在序列中的多个位置

if #bitmapColumns > 0 then
    --存在英雄位
    targetPoint.x, targetPoint.y = battleMatrix:bitmapIndexToCoordinate(bitmapColumns[1])

    --添加一个坐标到目标攻击序列
    addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, targetPoint.y)
else
--不存在英雄位
targetPoint.y = magic * locMathAbs(heroCoordinate.y) --对方对应列
targetPoint.x = magic * 1 --第一排
end

--2.修正[targetPoint]位置到第一排
targetPoint.x = magic * 1 --第一排

while true do
    --3.攻击对方与[targetPoint]同排英雄;若有多个，则先攻击距离[targetPoint]最近者;若最近距离英雄有多个，则取编号较小者
    local bitmapRows = battleMatrix:getRowBitmap(targetPoint.x)
    for i = 1, battleMatrix.y - 1 do
        --按照距离targetPoint从近到远的顺序（距离相同则编号从小到大）将存在的英雄依次加入目标攻击序列表

        if (locMathAbs(targetPoint.y) - i) > 0 then
            local y = magic * (locMathAbs(targetPoint.y) - i)
            if mTypeDetect:isAbsInteger(y, 1, battleMatrix.y) then
                --添加一个坐标到目标攻击序列
                addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, y)
            end
        end

        local y = magic * (locMathAbs(targetPoint.y) + i)
        if mTypeDetect:isAbsInteger(y, 1, battleMatrix.y) then
            --添加一个坐标到目标攻击序列
            addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, y)
        end
    end

    --4.若[targetPoint]已在最后一排，则该功能结束，返回;否则[targetPoint]英雄位置往后排移一格，攻击此位置上的英雄
    if locMathAbs(targetPoint.x) >= battleMatrix.x then
        break
    end

    --非最后一排
    targetPoint.x = targetPoint.x + magic --往后排移一格

    --添加一个坐标到目标攻击序列
    addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, targetPoint.y)

    --5.循环到（3）继续
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetSingleFront", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,

--- 目标模式：单后
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetSingleBack = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

--缓存中查找
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetSingleBack", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

local heroCoordinate = {} --存储英雄坐标
heroCoordinate.x, heroCoordinate.y = battleMatrix:bitmapIndexToCoordinate(heroBitmapIndex)

--1.攻击对方位图表中同列最后端的一个非空英雄位图（标记此位置为[targetPoint]）;若不存在非空英雄位图，则[targetPoint]位置设为同列最后端（最后一排）
--获取对方同一列位图
local bitmapColumns = battleMatrix:getColumnBitmap(magic * locMathAbs(heroCoordinate.y))
local targetPoint = {}
local excludeBitmapIndex = {} --被排除的位图索引，防止同一英雄出现在序列中的多个位置

if #bitmapColumns > 0 then
    --存在英雄位
    targetPoint.x, targetPoint.y = battleMatrix:bitmapIndexToCoordinate(bitmapColumns[#bitmapColumns])

    --添加一个坐标到目标攻击序列
    addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, targetPoint.y)
else
--不存在英雄位
targetPoint.y = magic * locMathAbs(heroCoordinate.y) --对方对应列
targetPoint.x = magic * battleMatrix.x --最后一排
end

--2.修正[targetPoint]位置到最后一排
targetPoint.x = magic * battleMatrix.x --最后一排

while true do
    --3.攻击对方与[targetPoint]同排英雄;若有多个，则先攻击距离[targetPoint]最近者;若最近距离英雄有多个，则取编号较小者
    local bitmapRows = battleMatrix:getRowBitmap(targetPoint.x)
    for i = 1, battleMatrix.y - 1 do
        --按照距离targetPoint从近到远的顺序（距离相同则编号从小到大）将存在的英雄依次加入目标攻击序列表

        if (locMathAbs(targetPoint.y) - i) > 0 then
            local y = magic * (locMathAbs(targetPoint.y) - i)
            if mTypeDetect:isAbsInteger(y, 1, battleMatrix.y) then
                --添加一个坐标到目标攻击序列
                addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, y)
            end
        end

        local y = magic * (locMathAbs(targetPoint.y) + i)
        if mTypeDetect:isAbsInteger(y, 1, battleMatrix.y) then
            --添加一个坐标到目标攻击序列
            addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, y)
        end
    end

    --4.若[targetPoint]已在第一排，则该功能结束，返回;否则[targetPoint]位置往前排移一格，攻击此位置上的英雄
    if locMathAbs(targetPoint.x) <= 1 then
        break
    end

    --非第一排
    targetPoint.x = targetPoint.x - magic --往前排移一格

    --添加一个坐标到目标攻击序列
    addCoordinateToTargetSequenceTable(battleMatrix, targetSequenceTable, excludeBitmapIndex, targetPoint.x, targetPoint.y)

    --5.循环到（3）继续
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetSingleBack", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,

--- 目标模式：前排
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetRowFront = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

--缓存中查找
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetRowFront", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--遍历排
for i = 1, battleMatrix.x do
    local bitmapRows = battleMatrix:getRowBitmap(magic * i)
    if #bitmapRows > 0 then
        --添加目标攻击序列
        targetSequenceTable[#targetSequenceTable + 1] = bitmapRows
    end
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetRowFront", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,

--- 目标模式：后排
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetRowBack = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

--缓存中查找
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetRowBack", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--遍历排
for i = battleMatrix.x, 1, -1 do
    local bitmapRows = battleMatrix:getRowBitmap(magic * i)
    if #bitmapRows > 0 then
        --添加目标攻击序列
        targetSequenceTable[#targetSequenceTable + 1] = bitmapRows
    end
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetRowBack", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,

--- 目标模式：竖排
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetOneColumn = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

--缓存中查找
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetOneColumn", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

local heroCoordinate = {} --存储英雄坐标
heroCoordinate.x, heroCoordinate.y = battleMatrix:bitmapIndexToCoordinate(heroBitmapIndex)

local y = magic * locMathAbs(heroCoordinate.y) --被攻击方列
local bitmapColumns = battleMatrix:getColumnBitmap(y)
if #bitmapColumns > 0 then
    --添加目标攻击序列
    targetSequenceTable[#targetSequenceTable + 1] = bitmapColumns
end

for i = 1, battleMatrix.y - 1 do
    --依次将最近最小的列加入目标攻击序列

    if (locMathAbs(y) - i) > 0 then
        local yy = magic * (locMathAbs(y) - i)
        if mTypeDetect:isAbsInteger(yy, 1, battleMatrix.y) then
            local bitmapColumns = battleMatrix:getColumnBitmap(yy)
            if #bitmapColumns > 0 then
                --添加目标攻击序列
                targetSequenceTable[#targetSequenceTable + 1] = bitmapColumns
            end
        end
    end

    local yy = magic * (locMathAbs(y) + i)
    if mTypeDetect:isAbsInteger(yy, 1, battleMatrix.y) then
        local bitmapColumns = battleMatrix:getColumnBitmap(yy)
        if #bitmapColumns > 0 then
            --添加目标攻击序列
            targetSequenceTable[#targetSequenceTable + 1] = bitmapColumns
        end
    end
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetOneColumn", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,

--[[ (返回随机位图无实际意义)
--- 目标模式：随机
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetRandom = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--遍历所有
local allTarget = {} --一次攻击所包含的对方英雄(组)
for i = 1, battleMatrix.x * battleMatrix.y do
    if battleMatrix.mHeroBitmap[magic * i] then
        allTarget[#allTarget + 1] = magic * i --本次攻击包含这个英雄
    end
end

if #allTarget > 0 then
    local oneTarget = {}
    --随机选取一个攻击目标
    oneTarget[#oneTarget + 1] = allTarget[mCreateRandom:getRandom(1, #allTarget)]

    if #oneTarget > 0 then
        targetSequenceTable[#targetSequenceTable + 1] = oneTarget --添加一次攻击
    end
end

return targetSequenceTable
end,
--]]

--- 目标模式：全体
-- @param heroBitmapIndex 发起攻击的英雄位图索引
-- @param battleMatrix 战斗矩阵
-- @param reverseTarget 目标逆转[boolean](选择已方目标)
-- 返回被攻击方的攻击目标序列表{{英雄位置索引1[,英雄位置索引2,...]},{英雄位置索引1[,英雄位置索引2,...]},...}
targetAll = function(heroBitmapIndex, battleMatrix, reverseTarget)
local targetSequenceTable = {}
--参数检查
if not checkParameters(heroBitmapIndex, battleMatrix) then
    return targetSequenceTable
end

--缓存中查找
local targetSequenceTableCacheTable = battleMatrix.mCacheManager:detectCache("TargetModeFunction.targetAll", heroBitmapIndex, reverseTarget and "true" or "false")
if targetSequenceTableCacheTable then
    --缓存中已经存在，直接返回缓存中的结果
    return targetSequenceTableCacheTable
end

local magic = (heroBitmapIndex > 0) and 1 or -1 --指示攻击方为友方还是敌方
magic = -1 * magic --指示被攻击方为友方还是敌方
magic = reverseTarget and (-1 * magic) or magic --若目标逆转，则置反标志

--遍历所有
local oneTarget = {} --一次攻击所包含的对方英雄(组)
local locBattleMatrixHeroBitmap = battleMatrix.mHeroBitmap
for i = 1, battleMatrix.x * battleMatrix.y do
    if locBattleMatrixHeroBitmap[magic * i] then
        oneTarget[#oneTarget + 1] = magic * i --本次攻击包含这个英雄
    end
end

if #oneTarget > 0 then
    targetSequenceTable[#targetSequenceTable + 1] = oneTarget --添加一次攻击
end

--将结果存入缓存
battleMatrix.mCacheManager:insertCache("TargetModeFunction.targetAll", targetSequenceTable, true, heroBitmapIndex, reverseTarget and "true" or "false")

return targetSequenceTable
end,
}


--- 返回
--
return TargetModeFunction
