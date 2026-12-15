
CC_USE_DEPRECATED_API = true
require "cocos.init"
require "Data.ServerInfo"

local requireList = {"main"}

if oneTime == nil then
    orgRequire = require
end
oneTime = oneTime or 0

function newRequire(str)
    if not package.loaded[str] then
        table.insert(requireList, str)
    end
    return orgRequire(str)
end
require = newRequire

-- cclog
CCLog = function(...)
IPlatform:getInstance():dump(string.format(...))
end

-- for CCLuaEngine traceback
function __G__TRACKBACK__(msg)
    require("Common.LocalData")
    LocalData:addErrorInfo(tostring(msg))  -- 错误信息，
    LocalData:addDebugData(debug.traceback(msg, 2), DebugInfoLv.lv2) -- 错误信息，包括错误信息的调用栈

    CCLog("MQE:\n----------------------------------------\n" ..
    debug.traceback(msg, 2) .. "\n" ..
    "----------------------------------------\n")
    return msg
end

local function main()
collectgarbage("collect")
-- avoid memory leak
collectgarbage("setpause", 100)
collectgarbage("setstepmul", 5000)

local log = IPlatform:getInstance():getConfigItem("Debug");
if not log or tonumber(log) == 0 then
    dump = function(...) end
    print = function(...) end
    release_print = function(...) end
end

local projectName = IPlatform:getInstance():getConfigItem("ProjectName")   -- Inuyasha
-- 检查是否需要使用测试 managecentertest 地址，如果对于上线版本，可以在可写目录中放一个“debug”的文件来切换到测试服测试。
if cc.FileUtils:getInstance():isFileExist(string.format("%s%s", cc.FileUtils:getInstance():getWritablePath(), "debug")) then
    local debugManageCenter = string.format("%sAPI/ServerList_Client.ashx", IPlatform:getInstance():getConfigItem("DebugDomain"))
    IPlatform:getInstance():setConfigItems(string.format("DebugModel=1|ManageCenter=%s", debugManageCenter))
    IPlatform:getInstance():setConfigItems(string.format("ReleaseOnDebugServer=true")) -- 标识release下修改为debug地址
end

-- 检查是否需要使用线上正式 ManageCenter 地址，如果对于找开发人员编的debug版本，可以在可写目录中放一个“release”的文件来切换到正式服测试。
if cc.FileUtils:getInstance():isFileExist(string.format("%s%s", cc.FileUtils:getInstance():getWritablePath(), "release")) then
    local releaseManageCenter = string.format("%sAPI/ServerList_Client.ashx", IPlatform:getInstance():getConfigItem("ReleaseDomain"))
    IPlatform:getInstance():setConfigItems(string.format("DebugModel=0|ManageCenter=%s", releaseManageCenter))
end

require("game").new():run()
end

getRequireList = function()
return  requireList
end

clearRequireList = function()
for i ,v in ipairs(getRequireList()) do
    if package.loaded[v] then
        package.loaded[v] = nil
    end
end
requireList = {"main"}
end

local status, msg = xpcall(main, __G__TRACKBACK__)
if not status then
    error(msg)
end
