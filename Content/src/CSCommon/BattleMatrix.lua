--[[
--    文件名：BattleMatrix
--    描述：战役矩阵
--    创建人：饶建华
--    创建时间：2014-04-01 11:05
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

-- x/y 战役矩阵的行数与列数
-- mHeroCount 总英雄数(包括了友敌双方)
local BattleMatrix = { x = 2, y = 3, mHeroCount = (2 * 3) * 2 }

local locMathAbs = math.abs
local locMathFloor = math.floor
local locTableSort = table.sort
local locTableRemove = table.remove

--[[
-- 注意：避免直接使用默认实例，使用时，需要用newObject产生实体;用法如：
-- local mBattleMatrix = newObject(BattleMatrix)
--]]

--[[(对内)
--    friends               enemy
--
--      2   1 <- x       x -> -1  -2
--    +---+---+  y       y  +---+---+
--    | 4 | 1 |  1      -1  |-1 |-4 |
--    +---+---+             +---+---+
--    | 5 | 2 |  2      -2  |-2 |-5 |
--    +---+---+             +---+---+
--    | 6 | 3 |  3      -3  |-3 |-6 |
--    +---+---+             +---+---+
--
--矩阵中上图显示的竖排为"行"(Row)x;横排为"列"(Column)y
--x/y为正：表示为友方;x/y为负;表示敌方
-- 例：x=1, y=3 取出来的结果为：friends 中的3
-- 例：x=-2, y=-1 取出来的结果为：enemy 中的-4
--]]

local mTypeDetect = require("CSCommon.LMType.TypeDetect") --类型检测
local CacheManager = require("CSCommon.CacheManager") --通用缓存管理
local mFloatCalc = require("CSCommon.LMMath.FloatCalc") --浮点精度相关计算

--- 创建战役矩阵
-- @param heros 友敌双方英雄数据
-- @param enableCache 是否启用缓存功能
-- 成功返回true;否则返回false
function BattleMatrix:create(heros, enableCache)
    self.mHeros = nil --英雄数组矩阵
    self.mHeroBitmap = nil --同时建立一个英雄位置图，记录英雄可用的位置及编号信息（该位图用于战役攻击模式计算;与英雄存在与否及英雄状态无关）

    --参数检查
    if not mTypeDetect:isType(heros, "table") then
        return false
    end

    --创建友敌双方矩阵和位图
    local k = 1
    self.mHeros = {}
    self.mHeroBitmap = {}
    local locSelfHeros = self.mHeros
    local locSelfHeroBitmap = self.mHeroBitmap
    for i = 1, self.x * self.y, 1 do
        locSelfHeros[i] = heros[k]
        locSelfHeroBitmap[i] = i
        if locSelfHeros[i] then
            locSelfHeros[i]:setHeroBitmapIndex(locSelfHeroBitmap[i]) --英雄属性中增加位图索引
            locSelfHeros[i]:setIsFriendsHero(true) --设置是否为“我方英雄”
        end
        locSelfHeros[-1 * i] = heros[k + self.mHeroCount / 2]
        locSelfHeroBitmap[-1 * i] = -1 * i
        if locSelfHeros[-1 * i] then
            locSelfHeros[-1 * i]:setHeroBitmapIndex(locSelfHeroBitmap[-1 * i]) --英雄属性中增加位图索引
            locSelfHeros[-1 * i]:setIsFriendsHero(false) --设置是否为“我方英雄”
        end
        if k >= self.mHeroCount / 2 then
            break --已经存储了指定英雄数
        end
        k = k + 1
    end

    --产生一个通用缓存管理实例
    self.mCacheManager = newObject(CacheManager)
    --设置是否启用缓存功能
    self.mCacheManager:setIsEnable(enableCache)

    return true
end

--- 根据槽位号找到英雄位图索引(对外英雄矩阵编号转为对内英雄矩阵编号)
-- @param slotID 槽位号
-- 若找到英雄位图索引则返回;否则返回nil
function BattleMatrix:slotIDToHeroBitmapIndex(slotID)
    --缓存检测
    local heroBitmapIndexCached = self.mCacheManager:detectCache("BattleMatrix:slotIDToHeroBitmapIndex", slotID)
    if heroBitmapIndexCached then
        return heroBitmapIndexCached
    end

    --遍历英雄查找指定槽位号
    for _, v in pairs(self.mHeros) do
        if v:getSlotID() == slotID then
            local heroBitmapIndex = v:getHeroBitmapIndex()
            --加入缓存
            self.mCacheManager:insertCache("BattleMatrix:slotIDToHeroBitmapIndex", heroBitmapIndex, true, slotID)
            return heroBitmapIndex
        end
    end

    return nil
end

--- 根据英雄位图索引找到槽位号(对内英雄矩阵编号转为对外英雄矩阵编号)
-- @param slotID 槽位号
-- 若找到英雄位图索引则返回;否则返回nil
function BattleMatrix:heroBitmapIndexToSlotID(heroBitmapIndex)
    if self.mHeros[heroBitmapIndex] then
        return self.mHeros[heroBitmapIndex]:getSlotID()
    end

    return nil
end

--[[
--- 返回英雄位图
-- 返回格式化后的位图字符串
function BattleMatrix:getHeroBitmap()
    local heroBitmap = ""

    if self.mHeroBitmap then
        heroBitmap = heroBitmap .. "HeroBitmap\n\n"
        heroBitmap = heroBitmap .. "enemy\n"
        for i = self.y, 1, -1 do
            for j = 1, self.x do
                if self.mHeroBitmap[-1 * ((i - 1) * self.y + j)] then
                    heroBitmap = heroBitmap .. self.mHeroBitmap[-1 * ((i - 1) * self.y + j)] .. " "
                else
                    heroBitmap = heroBitmap .. " . "
                end
            end

            heroBitmap = heroBitmap .. "\n"
        end

        heroBitmap = heroBitmap .. "friends\n"
        for i = 1, self.y do
            for j = 1, self.x do
                if self.mHeroBitmap[(i - 1) * self.y + j] then
                    heroBitmap = heroBitmap .. " " .. self.mHeroBitmap[(i - 1) * self.y + j] .. " "
                else
                    heroBitmap = heroBitmap .. " . "
                end
            end

            heroBitmap = heroBitmap .. "\n"
        end
    end

    return heroBitmap
end
--]]

--[[
--- 返回存活的英雄图
-- 返回格式化后存活的英雄图字符串
function BattleMatrix:getAliveHeroMap()
    local aliveHeroMap = ""

    if self.mHeros then
        aliveHeroMap = aliveHeroMap .. "AliveHeroMap\n\n"
        aliveHeroMap = aliveHeroMap .. "enemy\n"
        for i = self.y, 1, -1 do
            for j = 1, self.x do
                if self.mHeros[-1 * ((i - 1) * self.y + j)] and self.mHeros[-1 * ((i - 1) * self.y + j)]:isAlive() then
                    aliveHeroMap = aliveHeroMap .. self.mHeros[-1 * ((i - 1) * self.y + j)]:getHeroBitmapIndex() .. " "
                else
                    aliveHeroMap = aliveHeroMap .. " . "
                end
            end

            aliveHeroMap = aliveHeroMap .. "\n"
        end

        aliveHeroMap = aliveHeroMap .. "friends\n"
        for i = 1, self.y do
            for j = 1, self.x do
                if self.mHeros[(i - 1) * self.y + j] and self.mHeros[(i - 1) * self.y + j]:isAlive() then
                    aliveHeroMap = aliveHeroMap .. " " .. self.mHeros[(i - 1) * self.y + j]:getHeroBitmapIndex() .. " "
                else
                    aliveHeroMap = aliveHeroMap .. " . "
                end
            end

            aliveHeroMap = aliveHeroMap .. "\n"
        end
    end

    return aliveHeroMap
end
--]]

--- 位图索引值转换为坐标
-- @param bitmapIndex 需要转换的位图索引值
-- 成功返回x/y坐标;否则返回nil
function BattleMatrix:bitmapIndexToCoordinate(bitmapIndex)
    --参数检测
    if not mTypeDetect:isAbsInteger(bitmapIndex, 1, self.x * self.y) then
        return nil
    end

    local absBitmapIndex = locMathAbs(bitmapIndex) --取bitmapIndex的绝对值

    local x = locMathFloor((absBitmapIndex - 1) / self.y) + 1
    local y = ((absBitmapIndex - 1) % self.y) + 1

    if bitmapIndex < 0 then
        --敌方坐标转换
        x = -1 * x
        y = -1 * y
    end

    return x, y
end

--- 坐标转换为位图索引
-- @param x x坐标
-- @param y y坐标
-- 成功返回位图索引;否则返回nil
function BattleMatrix:coordinateToBitmapIndex(x, y)
    --参数检测
    if not mTypeDetect:isAbsInteger(x, 1, self.x) then
        return nil
    end
    if not mTypeDetect:isAbsInteger(y, 1, self.y) then
        return nil
    end
    if x * y < 0 then
        return nil --x/y不同符号(一个正，一个负)
    end

    local absX, absY = locMathAbs(x), locMathAbs(y) --取坐标绝对值

    local bitmapIndex = (absX - 1) * self.y + absY

    if x < 0 then
        --敌方位图索引转换
        bitmapIndex = -1 * bitmapIndex
    end

    return bitmapIndex
end

--- 检测x是否为有效坐标
-- @param x 待检测的x坐标
-- 若x为有效坐标则返回true;否则返回false
function BattleMatrix:isXValid(x)
    if mTypeDetect:isAbsInteger(x, 1, self.x) then
        return true
    end

    return false
end

--- 检测y是否为有效坐标
-- @param y 待检测的y坐标
-- 若y为有效坐标则返回true;否则返回false
function BattleMatrix:isYValid(y)
    if mTypeDetect:isAbsInteger(y, 1, self.y) then
        return true
    end

    return false
end

--- 检测x,y坐标对应的英雄是否有效且存活
-- 有效且存活返回对应英雄的位图索引;否则返回nil
function BattleMatrix:checkCoordinateValid(x, y)
    local bitmapIndex

    local idx = self:coordinateToBitmapIndex(x, y) --坐标转为位图索引
    if idx and self.mHeros[idx] and self.mHeros[idx]:isAlive() then
        --英雄存活
        bitmapIndex = idx --返回此位图索引
    end

    return bitmapIndex
end

--- 获取指定行英雄位图
-- @param x 指定哪一行(正值表示友方;负值表示敌方)
-- 返回获取的英雄位图数组表
function BattleMatrix:getRowBitmap(x)
    local bitmapRows = {}
    local absX = locMathAbs(x) --取x的绝对值
    local magic = (x >= 0) and 1 or -1 --此值指示是友方还是敌方;用于控制取友方数据还是敌方数据

    --检测参数有效性
    if not mTypeDetect:isInteger(absX, 1, self.x) then
        return bitmapRows
    end

    --遍历该行，查找非空结点
    local startIndex = (absX - 1) * self.y + 1
    local locSelfHeroBitmap = self.mHeroBitmap
    for i = startIndex, startIndex + self.y - 1 do
        --locSelfHeroBitmap[magic * i] 为英雄或nil(当为nil时，不会影响执行结果)
        bitmapRows[#bitmapRows + 1] = locSelfHeroBitmap[magic * i]
    end

    return bitmapRows
end

--- 获取指定行英雄结点
-- @param x 指定哪一行(正值表示友方;负值表示敌方)
-- 返回获取的英雄结点数组表
function BattleMatrix:getRow(x)
    local rows = {}

    --缓存检测
    local rowsCached = self.mCacheManager:detectCache("BattleMatrix:getRow", x)
    if rowsCached then
        return rowsCached
    end

    local bitmapRows = self:getRowBitmap(x)

    local locSelfHeros = self.mHeros
    for _, v in ipairs(bitmapRows) do
        --locSelfHeros[v] 为英雄或nil(当为nil时，不会影响执行结果)
        rows[#rows + 1] = locSelfHeros[v]
    end

    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getRow", rows, false, x)

    return rows
end

--- 获取指定列英雄位图
-- @param y 指定哪一列(正值表示友方;负值表示敌方)
-- 返回获取的英雄位图数组表
function BattleMatrix:getColumnBitmap(y)
    local bitmapColumns = {}
    local absY = locMathAbs(y) --取y的绝对值
    local magic = (y >= 0) and 1 or -1 --此值指示是友方还是敌方;用于控制取友方数据还是敌方数据

    --检测参数有效性
    if not mTypeDetect:isInteger(absY, 1, self.y) then
        return bitmapColumns
    end

    --遍历该行，查找非空结点
    local endIndex = absY + (self.x - 1) * self.y
    local locSelfHeroBitmap = self.mHeroBitmap
    for i = absY, endIndex, self.y do
        --locSelfHeroBitmap[magic * i] 为英雄或nil(当为nil时，不会影响执行结果)
        bitmapColumns[#bitmapColumns + 1] = locSelfHeroBitmap[magic * i]
    end

    return bitmapColumns
end

--- 获取指定列英雄结点
-- @param y 指定哪一列(正值表示友方;负值表示敌方)
-- 返回获取的英雄结点数组表
function BattleMatrix:getColumn(y)
    local columns = {}

    --缓存检测
    local columnsCached = self.mCacheManager:detectCache("BattleMatrix:getColumn", y)
    if columnsCached then
        return columnsCached
    end

    local bitmapColumns = self:getColumnBitmap(y)

    local locSelfHeros = self.mHeros
    for _, v in ipairs(bitmapColumns) do
        --locSelfHeros[v] 为英雄或nil(当为nil时，不会影响执行结果)
        columns[#columns + 1] = locSelfHeros[v]
    end

    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getColumn", columns, false, y)

    return columns
end

--- 获取第一行英雄结点;若第一行不存在英雄，则依次往后，直到获取有英雄的最前行
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回获取的英雄结点数组表
function BattleMatrix:getFirstRow(magic)
    local rows = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return rows
    end

    --缓存检测
    local rowsCached = self.mCacheManager:detectCache("BattleMatrix:getFirstRow", magic)
    if rowsCached then
        return rowsCached
    end

    for i = 1, self.x do
        rows = self:getRow(magic * i)
        if #rows > 0 then
            return rows
        end
    end

    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getFirstRow", rows, false, magic)

    return rows
end

--- 获取最后一行英雄结点;若最后一行不存在英雄，则依次往前，直到获取有英雄的最后行
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回获取的英雄结点数组表
function BattleMatrix:getLastRow(magic)
    local rows = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return rows
    end

    --缓存检测
    local rowsCached = self.mCacheManager:detectCache("BattleMatrix:getLastRow", magic)
    if rowsCached then
        return rowsCached
    end

    for i = self.x, 1, -1 do
        rows = self:getRow(magic * i)
        if #rows > 0 then
            return rows
        end
    end

    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getLastRow", rows, false, magic)

    return rows
end

--- 获取友方或敌方的英雄数
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回英雄数
function BattleMatrix:getHeroCount(magic)
    local count = 0

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return count
    end

    --缓存检测
    local countCached = self.mCacheManager:detectCache("BattleMatrix:getHeroCount", magic)
    if countCached then
        return countCached
    end

    local locSelfHeros = self.mHeros
    for i = 1, self.x * self.y do
        if locSelfHeros[magic * i] then
            count = count + 1
        end
    end

    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getHeroCount", count, true, magic)

    return count
end

--- 获取友方或敌方还存活的英雄数
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回存活的英雄数
function BattleMatrix:getAliveHeroCount(magic)
    local count = 0

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return count
    end

    local locSelfHeros = self.mHeros
    for i = 1, self.x * self.y do
        local hero = locSelfHeros[magic * i]
        if hero and hero:isAlive() then
            --存在，且存活
            count = count + 1
        end
    end

    return count
end

--- 获取友方或敌方阵亡的英雄数
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回阵亡的英雄数
function BattleMatrix:getDeadHeroCount(magic)
    local count = 0

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return count
    end

    local locSelfHeros = self.mHeros
    for i = 1, self.x * self.y do
        local hero = locSelfHeros[magic * i]
        if hero and (not hero:isAlive()) then
            --存在，但已阵亡
            count = count + 1
        end
    end

    return count
end

--- 获取所有英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回所有英雄
function BattleMatrix:getAllHeros(magic)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end

    --[[
    -- 当存在分身时，缓存的加入会影响到分身相关的英雄对象取值
    --缓存检测
    local herosCached = self.mCacheManager:detectCache("BattleMatrix:getAllHeros", magic)
    if herosCached then
        return herosCached
    end
    --]]

    local locSelfHeros = self.mHeros
    for i = 1, self.x * self.y do
        --locSelfHeros[magic * i] 为英雄或nil(当为nil时，不会影响执行结果)
        heros[#heros + 1] = locSelfHeros[magic * i]
    end

    --[[
    --加入缓存
    self.mCacheManager:insertCache("BattleMatrix:getAllHeros", heros, false, magic)
    --]]

    return heros
end

--- 获取所有存活的英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- 返回所有存活的英雄
function BattleMatrix:getAllAliveHeros(magic)
    local heros = {}
    local allHeros = self:getAllHeros(magic)

    for _, v in ipairs(allHeros) do
        if v:isAlive() then
            heros[#heros + 1] = v
        end
    end

    return heros
end

--[[
--- 随机获取指定数量英雄(若超过实际英雄数，则返回所有英雄)
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 需要获取的英雄数
-- 返回所获取的英雄
function BattleMatrix:getRandHeros(magic, count)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allHeros = self:getAllHeros(magic)

    if count >= #allHeros then
        return allHeros --返回所有英雄
    end

    --mCreateRandom随机选取count个英雄
    local locSelfCreateRandom = self.mCreateRandom
    for i = 1, count do
        local index = locSelfCreateRandom:getRandom(1, #allHeros)
        heros[i] = allHeros[index]
        locTableRemove(allHeros, index)
    end

    return heros
end
--]]

--- 随机获取指定数量存活的英雄(若超过实际存活英雄数，则返回所有存活的英雄)
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 需要获取的存活英雄数
-- 返回所获取的存活英雄
function BattleMatrix:getRandAliveHeros(magic, count)
    local aliveHeros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return aliveHeros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return aliveHeros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)

    if count >= #allAliveHeros then
        return allAliveHeros --返回所有存活的英雄
    end

    --mCreateRandom随机选取count个英雄
    local locSelfCreateRandom = self.mCreateRandom
    for i = 1, count do
        local index = locSelfCreateRandom:getRandom(1, #allAliveHeros)
        aliveHeros[i] = allAliveHeros[index]
        locTableRemove(allAliveHeros, index)
    end

    return aliveHeros
end

--- 获取指定模型ID的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 需要获取的存活英雄数
-- 成功则返回找到的英雄;否则返回nil
function BattleMatrix:getHeroByHeroModelID(magic, heroModelID)
    local allAliveHeros = self:getAllAliveHeros(magic)

    --缓存中检测
    local cached = self.mCacheManager:detectCache("BattleMatrix:getHeroByHeroModelID", magic, heroModelID)
    if cached then
        return cached
    end

    for _, v in ipairs(allAliveHeros) do
        -- 使用 mFloatCalc:equal 比较，以排除浮点计算精度问题
        if mFloatCalc:equal(v:getHeroModelID(), heroModelID) then
            --加入缓存
            self.mCacheManager:insertCache("BattleMatrix:getHeroByHeroModelID", v, false, magic, heroModelID)
            return v
        end
    end

    return nil
end

--- 获取生命值最高的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- 返回生命值最高的存活英雄
function BattleMatrix:getHPMaxAliveHeros(magic, count)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(生命从大到小)
        locTableSort(allAliveHeros, function(a, b)
            return a:getHP() > b:getHP()
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end

--- 获取生命值最低的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- 返回生命值最低的存活英雄
function BattleMatrix:getHPMinAliveHeros(magic, count)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(生命从小到大)
        locTableSort(allAliveHeros, function(a, b)
            return a:getHP() < b:getHP()
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end

--- 在指定英雄集中排除指定槽位号的英雄
-- @param heros 英雄集
-- @param excludeSlotID 需要排除的槽位号
--
function BattleMatrix:herosExcludeBySlotID(heros, excludeSlotID)
    if heros and #heros > 0 then
        for i, v in ipairs(heros) do
            if v:getSlotID() == excludeSlotID then
                --移除指定英雄
                locTableRemove(heros, i)
                break
            end
        end
    end
end

--- 获取怒气值最高的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- @param attackHeroSlotID 攻击者英雄槽位号(返回集中需要排除此英雄)
-- 返回怒气值最高的存活英雄
function BattleMatrix:getRPMaxAliveHeros(magic, count, attackHeroSlotID)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)
    --在指定英雄集中排除指定槽位号的英雄
    self:herosExcludeBySlotID(allAliveHeros, attackHeroSlotID)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(怒气从大到小)
        locTableSort(allAliveHeros, function(a, b)
            return a:getRP() > b:getRP()
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end

--- 获取怒气值最低的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- @param attackHeroSlotID 攻击者英雄槽位号(返回集中需要排除此英雄)
-- 返回怒气值最低的存活英雄
function BattleMatrix:getRPMinAliveHeros(magic, count, attackHeroSlotID)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)
    --在指定英雄集中排除指定槽位号的英雄
    self:herosExcludeBySlotID(allAliveHeros, attackHeroSlotID)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(怒气从小到大)
        locTableSort(allAliveHeros, function(a, b)
            return a:getRP() < b:getRP()
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end

--- 获取损血最多的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- 返回损血最多的存活英雄
function BattleMatrix:getHPLossMaxAliveHeros(magic, count)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(损血从大到小)
        locTableSort(allAliveHeros, function(a, b)
            return (a:getHP(true) - a:getHP()) > (b:getHP(true) - b:getHP())
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end

--- 获取战力最高的存活英雄
-- @param magic 指示是友方还是敌方(1友方;-1表示敌方)
-- @param count 选取多少个英雄
-- 返回战力最高的存活英雄
function BattleMatrix:getFightingForceMaxAliveHeros(magic, count)
    local heros = {}

    --参数检查
    if not mTypeDetect:isAbsInteger(magic, 1, 1) then
        return heros
    end
    if not mTypeDetect:isInteger(count, 1) then
        return heros
    end

    local allAliveHeros = self:getAllAliveHeros(magic)

    if #allAliveHeros == 0 then
        return heros
    end

    if #allAliveHeros >= 2 then
        --对allAliveHeros排序(战力从大到小)
        locTableSort(allAliveHeros, function(a, b)
            return (a:getFightingForce() or 0) > (b:getFightingForce() or 0)
        end)
    end

    --选出指定个数
    for i = 1, count do
        if not allAliveHeros[i] then
            --不存在存活英雄，则退出
            break
        end
        heros[#heros + 1] = allAliveHeros[i]
    end

    return heros
end


--- 返回
--
return BattleMatrix