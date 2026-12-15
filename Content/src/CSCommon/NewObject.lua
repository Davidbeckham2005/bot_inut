--[[
--    文件名：NewObject
--    描述：将各种类实例化出实体(确保此模块首先被require[此模块被require后，查找路径被自动添加])
--    创建人：饶建华
--    创建时间：2014-04-04 11:37
--    模块是否包含状态：无(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

-- package.path = package.path .. ";./src/CSCommon/?.lua" .. ";./CSCommon/?.lua" --添加客户端正常使用时require查找路径
-- package.path = package.path .. ";../?.lua" --增加上层目录文件require功能(命令行测试调用时需要用到的搜索路径)

local locMathFloor = math.floor

--- 深拷贝对象
local function cloneObject(object)
local lookup_table = {}
local function _copy(object)
if type(object) ~= "table" then
    return object
elseif lookup_table[object] then
return lookup_table[object]
end
local new_table = {}
lookup_table[object] = new_table
for key, value in pairs(object) do
    new_table[_copy(key)] = _copy(value)
end
return setmetatable(new_table, getmetatable(object))
end

return _copy(object)
end

--- 合并对象
-- @param objSource 源对象
-- @param objTarget 目标对象(合并后的结果对象)
-- @param ignoreType 忽略类型(Table类型);如：{"string", "table"}(objSource相应的类型不复制到objTarget)
function mergeObject(objSource, objTarget, ignoreType)
    ignoreype = ignoreType or {}

    local function isIgnoreType(tp)
    for _, v in ipairs(ignoreType) do
        if tp == v then
            return true
        end
    end

    return false
end

local function _copy(objSource, objTarget)
--table
if type(objTarget) ~= "table" then
    objTarget = {}
end

for k, v in pairs(objSource) do
    if not isIgnoreType(v) then
        if type(v) == "table" then
            if type(objTarget[k]) ~= "table" then
                objTarget[k] = {}
            end
            _copy(v, objTarget[k])
        else
        objTarget[k] = v
    end
end
end

return
end

--过滤忽略类型
if isIgnoreType(type(objSource)) then
    --不处理此类型
    return
end

if type(objSource) ~= "table" then
    return
end

return _copy(objSource, objTarget)
end

--- 将传入的类进行实例化（全局函数）
-- @param class 需要实例化的类
-- @param objCount 需要实例化的个数
-- 返回实例化后的对象（或对象集）
-- 说明：如果只实例化1个对象，则直接返回unpack对象;若有多个对象，则不执行unpack，返回值即为table[table中为对象]
--[[
用法示例：
local mHero1 = newObject(Hero)
local mHero1, mHero2 = newObject(Hero, 2) --(旧示例;Lua5.1不支持table.pack功能)
local mHeros = table.pack(newObject(Hero, 10)) --(旧示例;Lua5.1不支持table.pack功能)
local mHeros = newObject(Hero, 10) --(新示例;现在的版本)
--]]
function newObject(class, objCount)
    if class == nil then
        return nil
    end

    objCount = objCount or 1
    local obj = {}
    for i = 1, locMathFloor(objCount) do
        obj[i] = cloneObject(class)
        if (type(obj[i]) == "table") and (type(obj[i]._setMeta) == "function") then
            --如果类存在_setMeta方法，则直接调用该方法来自动设置元表操作
            obj[i]:_setMeta()
        end
    end

    if #obj == 1 then
        return unpack(obj) --Lua 5.1为unpack，并非table.unpack
    end

    return obj
end
