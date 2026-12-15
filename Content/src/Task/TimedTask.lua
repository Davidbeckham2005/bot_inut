--[[
-- 文件名：TimedTask.lua
-- 描述：限时任务相关
-- 创建人：杨科
-- 创建时间：2015.06.15
--]]

local cache = require("Common.PlayerCacheData")

-- 全局变量
TimedTask = {}

--[[
在相关位置调用此函数判断是否弹出限时任务提示:
函数功能:
< 检查是否触发限时任务 >
|              |
| yes          | no
|              |
[ 显示提示 ]      ( nil )
|
|
( true )
-- 参数:
parent: 跳转页面的parent，如果为nil，则取当前的 RunningScene
closeCallback: 关闭跳转页面的回调
-- 返回值:
返回true表示有模块开启引导提示，否则表示没有
--]]
function TimedTask:checkForNotice(parent, closeCallback)
    local isNeedNotice = cache:get("TimedTask.isNotice") -- 该标志位在TimedTaskListLayer中被清除

    if isNeedNotice then
        local scene = parent or cc.Director:getInstance():getRunningScene()

        local layer = require("Task.TimedTaskListLayer").new({
        isNotice = true,
        })
        layer:setPosition(cc.p(0, 0))
        scene:addChild(layer, 256)
    end

    return isNeedNotice
end
