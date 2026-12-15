--[[
--    文件名：LMOperation.Table
--    描述：Table常用操作
--    创建人：饶建华
--    创建时间：2014-07-15 11:24
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local Table = {}

local locTableSort = table.sort
local locTableRemove = table.remove

--- 生成逆表
-- @param orgTable 原始表
-- 返回生成的逆表
function Table:createReverseTable(orgTable)
    local newTable = {}

    if type(orgTable) ~= "table" then
        return newTable
    end

    for k, v in pairs(orgTable) do
        newTable[v] = k
    end

    return newTable
end

--- 根据需要移除的表元素索引组来移除表中的元素
-- @param tab 待操作的表
-- @param removeIndexTable 需要移除的表元素索引组(如：{3,4,1,6,...})
--
function Table:removeElementsByIndexTable(tab, removeIndexTable)
    --removeIndexTable从大到小排序
    locTableSort(removeIndexTable, function(a, b)
    return a > b
end)

for _, v in ipairs(removeIndexTable) do
    locTableRemove(tab, v)
end
end

--- 全数字型表中元素降序排序(按从大到小进行排序)
-- @param numberTable 全数字型表(如：{3,4,1,6,...})
--
function Table:sortNumberTableDesc(numberTable)
    locTableSort(numberTable, function(a, b)
    return a > b
end)
end

--- 合并无KEY类的表(将table2中的元素拷贝到table1原有之后)[无KEY类的表：(无显式的KEY)即两个表的KEY都为从1开始的连续自然数]
-- @param table1 合并后的结果表
-- @param table2 待合并的表
--
function Table:mergeNoKeyTable(table1, table2)
    for _, v in ipairs(table2) do
        table1[#table1 + 1] = v
    end
end

--- 获取table内元素数量
-- 返回元素数量
function Table:tableNumberOfElement(tab)
    local count = 0

    for _, _ in pairs(tab) do
        count = count + 1
    end

    return count
end

--- 检测tab中的所有类型为types的项，并回调func
-- @param tab 待操作的表
-- @param types 类型(如："function");可能的类型值{"nil","number","string","boolean","table","function","thread","userdata"}
-- @param func 回调函数; 回调原型： func(parent, k) [parent为父结点;k为table中的k字符串]
-- @param deleteEmptyTab 是否清除非顶层空table
function Table:loopDetect(tab, types, func, deleteEmptyTab)
    local function _loop(t, p, p_k)
    if type(t) ~= "table" then
        return
    end

    --table类型，遍历
    for k, v in pairs(t or {}) do
        if type(t[k]) == types then
            --回调
            func(t, k)
        end

        --递归
        _loop(t[k], t, k)
    end

    if (self:tableNumberOfElement(t) == 0) and p and p_k then
        --此table内已没有元素了，并且非顶层table
        if deleteEmptyTab then
            --将些table清除
            p[p_k] = nil
        end
    end
end

_loop(tab) --递归遍历(深度优先遍历)
end

--- 将table中所有指定类型的内容置nil
-- @param tab 待操作的表
-- @param types 类型(如："function");可能的类型值{"nil","number","string","boolean","table","function","thread","userdata"}
function Table:removeTableContentByType(tab, types)
    --回调时，将函数置为nil
    local function removeFunction(parent, k)
    parent[k] = nil
end

self:loopDetect(tab, types, removeFunction, true)
end

--- 检测是否table内容为空
-- @param tab 待操作的表
-- 空表返回true;否则返回false
function Table:isEmptyTable(tab)
    if next(tab) then
        --非空表
        return false
    else
    --空表
    return true
end
end


--- 返回
--
return Table
