--[[
--    文件名：CacheManager
--    描述：通用缓存管理
--    创建人：饶建华
--    创建时间：2015-01-21 16:00
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local CacheManager = {
mContainer = {}, --缓存容器
mIsEnable = false, --是否启用缓存功能(默认禁用缓存)
}

require("CSCommon.NewObject") --将各种类实例化出实体
local mTable = require("CSCommon.LMOperation.Table") --Table常用操作

--- 清除所有缓存
--
function CacheManager:clean()
    --直接清空容器内容
    self.mContainer = {}
end

--- 设置是否启用缓存功能
-- @param isEnable 是否启用缓存
--
function CacheManager:setIsEnable(isEnable)
    self.mIsEnable = isEnable
end

--- 检测缓存表，看其是否存在缓存
-- @param tag 标志(以此区分是哪个缓存)[字符串型]
-- @param ... 一个或多个检测条件(条件满足才能取到相应的缓存内容)
-- 若存在缓存，则返回缓存内容;否则返回nil
function CacheManager:detectCache(tag, ...)
    if not self.mIsEnable then
        --关闭缓存功能;［带分身系统后，缓存会导致某些数据未刷新而出现意料之外的问题］
        return nil
    end

    if type(tag) ~= "string" then
        return nil
    end

    local locSelfTag = self.mContainer[tag]
    if not locSelfTag then
        return nil
    end

    local argCount = select("#", ...)
    --遍历所有可变参数
    for i = 1, argCount do
        local strArgContent = tostring(select(i, ...))

        --检测缓存是否存在
        if not locSelfTag[strArgContent] then
            --检测到不存在，立即返回
            return nil
        end

        locSelfTag = locSelfTag[strArgContent]
    end

    return locSelfTag[0]
end

--- 加入缓存数据(若以前已经存在，则更新)
-- @param tag 标志(以此区分是哪个缓存)[字符串型]
-- @param value 缓存存储的内容(任意内容)
-- @param bClone 标志是否深拷贝value(注意：对于value很复杂的，不宜做深拷贝)
-- @param ... 一个或多个检测条件(条件满足才能取到相应的缓存内容)
--
function CacheManager:insertCache(tag, value, bClone, ...)
    if not self.mIsEnable then
        --关闭缓存功能;［带分身系统后，缓存会导致某些数据未刷新而出现意料之外的问题］
        return
    end

    if value == nil then
        --加入缓存的值为nil
        return
    end

    if type(tag) ~= "string" then
        --tag非字符串
        return
    end

    if not self.mContainer[tag] then
        self.mContainer[tag] = {}
    end

    local locSelfTag = self.mContainer[tag]

    local argCount = select("#", ...)
    --遍历所有可变参数
    for i = 1, argCount do
        local strArgContent = tostring(select(i, ...))

        if not locSelfTag[strArgContent] then
            --生成table
            locSelfTag[strArgContent] = {}
        end

        locSelfTag = locSelfTag[strArgContent]
    end

    --存入缓存内容(这里使用数字型0，为了不会与传入的检测条件冲突[检测条件都是转成了字符串型])
    locSelfTag[0] = bClone and newObject(value) or value
end

--[[
--- 显示缓存内容(测试时使用)
function CacheManager:displayCache()
    dump(self.mContainer, "CacheManager:displayCache")
end
--]]


--- 返回
--
return CacheManager
