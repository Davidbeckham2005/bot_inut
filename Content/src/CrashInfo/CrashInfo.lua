--[[
文件名：CrashInfo.lua
描述： 崩溃信息内容
创建人：杨科
创建时间：2015.04.27
-- ]]

--[[
崩溃日志接口文档
接受日志接口: http://crash.moqikaka.com/API/Crash.ashx
传输数据方式: post
传输内容：json格式
GameID:          游戏编号 (1)
Vesion:          游戏版本 (getConfigItem("ClientVersion"))
PartnerID:       合作商ID (getConfigItem("PartnerID"))
DeviceProduct:   设备厂商 (getConfigItem("Product"))
DeviceModel:     设备型号 (getConfigItem("Model"))
DeviceOS:        设备系统 (getConfigItem("OSVersion"))
CrashLog:        操作日志信息 (路径， getConfigItem("CrashLogPath"))
CrashTime:       崩溃时间 (2015-05-26 15:32:33, getConfigItem("CrashTime"))
MemoryTotal:     崩溃时内存总大小单位M (getConfigItem("MemoryTotal"))
MemoryAvail:     崩溃时内存可用大小单位M (getConfigItem("MemoryAvali"))
MemoryUsed:      崩溃时间游戏自身使用内存大小单位M (getConfigItem("MemoryUsed"))
Sign:            签名信息(见计算方法)
Data：{
Type:        崩溃类型 (getConfigItem("CrashType"), java或者cpp, cpp需要base64)
Dump:        崩溃文件路径 (路径， getConfigItem("CrashDumpPath"))
}

注:
Sign计算方法:MD5(Appkey+Vesion+ParterID)
gameid：1
appkey：843368c7f5414ea3bba68edf5cde35c7
--]]

--[[--------------------------------配置信息---------------------------------]]--
local _APPKEY = "bbf6c912ecba487ab4d8993642e1d4ff"
local _GAMEID = 7

local _ITEM_FILE_FLAG = "file"                      -- 文件item标识
local _PATTERN_STRING = "file:(%d+):(%d):(%a+)"     -- 正则匹配 文件大小限制、是否需要压缩、文件存储的item
local function MakeFileItem(itemKey, sizeLimit, compress)
sizeLimit = sizeLimit or 600 -- KB  文件大小限制,超出该大小则不发送并删除文件
compress = compress or false
return string.format("%s:%d:%s:%s", _ITEM_FILE_FLAG, sizeLimit, compress and "1" or "0", itemKey)
end

---- 获取信息配置 ---
local _CRASH_LOG_PATH_ITEM = "CrashLogPath"     -- 操作日志路径item
local _DUMP_FILE_PATH_ITEM = "CrashDumpPath"    -- 崩溃文件路径item
local _CRASH_TYPE_ITEM     = "CrashType"        -- 崩溃类型

-- CrashDataConfig:
-- {发送的字段名称:本地保存的item名称}
--      MakeFileItem ->部分以文件形式保存的数据,item存储的是文件路径
-- 修改后可能受影响的函数: @get @isDumpDataOK @signData
local CrashDataConfig = {
Version       = "ClientVersion",        -- 游戏版本
PartnerID     = "PartnerID",            -- 合作商ID
DeviceProduct = "Product",              -- 设备厂商
DeviceModel   = "Model",                -- 设备型号
DeviceOS      = "OSVersion",            -- 设备系统
CrashTime     = "CrashTime",            -- 崩溃时间
MemoryTotal   = "MemoryTotal",          -- 崩溃时内存总大小           单位M

-- 左右单词不一样哟,服务器接收MemoryAvail，配置文件写的MemoryAvali ...
MemoryAvail   = "MemoryAvali",          -- 崩溃时内存可用大小          单位M

MemoryUsed    = "MemoryUsed",           -- 崩溃时间游戏自身使用内存大小  单位M
DeviceMAC     = "DeviceMAC",
CrashLog      = MakeFileItem(_CRASH_LOG_PATH_ITEM),   -- 操作日志路径item
Data = {
Type = _CRASH_TYPE_ITEM,            -- 崩溃类型
Dump = MakeFileItem(_DUMP_FILE_PATH_ITEM, nil, true),   -- 崩溃文件路径item
},
}

-- 崩溃类型以及是否需要对Dump数据编码
local CrashTypeNeedBase64 = {
java = true,
cpp  = true,
}
local _NULL_CRASH_TYPE = "null"
--[[------------------------------------------------------------------------]]--

local CrashInfo = {}

local platform = IPlatform:getInstance()
local FileUtils = cc.FileUtils:getInstance()

-- 获取崩溃信息
-- 有Crash信息返回table, else returen nill
function CrashInfo:get()
    -- platform:setConfigItems("ClientVersion=0.0.1|PartnerID=130|Product=TEST|Model=1.0|OSVersion=TestOS|CrashTime=2015-05-06|MemoryTotal=1000|MemoryAvail=500|MemoryUsed=500")
    -- platform:setConfigItems("CrashType=cpp|CrashDumpPath=/Users/moqikaka5/Downloads/cpp.dump")
    -- 是否需要发送
    if not self:isHaveCrashLog() then
        return nil
    end

    -- 获取发送内容
    local data = self:getConfigData(CrashDataConfig)

    -- 检查Dump数据
    if not self:isDumpDataOK(data) then
        return nil
    end

    data["GameID"] = _GAMEID

    -- sign it
    self:signData(data)

    return data
end

-- 删除Crash信息
function CrashInfo:delete()
    -- 将CrashType置为非法值
    platform:setConfigItems(string.format("%s=%s", _CRASH_TYPE_ITEM, _NULL_CRASH_TYPE))

    local _2DeleteFile = {
    _DUMP_FILE_PATH_ITEM,
    _CRASH_LOG_PATH_ITEM,
    }
    -- 删除相关文件
    for _, item in pairs(_2DeleteFile) do
        local filePath = platform:getConfigItem(item)
        if filePath and filePath ~= "" and FileUtils:isFileExist(filePath) then
            FileUtils:removeFile(filePath)
        end
    end
end

-------------------------------------------------------------------------------
-- 根据CrashType判断是否发送崩溃日志
function CrashInfo:isHaveCrashLog()
    local crashType = platform:getConfigItem(_CRASH_TYPE_ITEM)

    -- 判断崩溃类型是否合法
    return (crashType and CrashTypeNeedBase64[crashType] ~= nil)
end

-- 根据配置获取数据
function CrashInfo:getConfigData(dataConfig)
    local ret = {}
    for p, item in pairs(dataConfig) do
        local value

        if type(item) == "string" then      -- string 获取内容
            value = self:getItemData(item)
        elseif type(item) == "table" then   -- table 继续解析
        value = self:getConfigData(item)
    end

    if value then
        ret[p] = value
        --dump(value, p)
    end
end

return ret
end

-- 获取配置项数据
function CrashInfo:getItemData(item)
    local limitSize, compress, itemString = string.match(item, _PATTERN_STRING)

    if limitSize and itemString then
        local filePath = self:getFilePath(tonumber(limitSize), itemString)
        if not filePath then
            --dump("return nil cause 'not filePath'", "CrashInfo:getItemData")
            return nil
        end

        if tostring(compress) == "1" and CZlibCompress then
            --dump(string.format("compressFileAndBase64(%s)...", filePath))
            -- 压缩文件&Base64
            return CZlibCompress:compressFileAndBase64(filePath)
        elseif tostring(compress) == "0" then
        --dump(string.format("FileUtils:getStringFromFile(%s)...", filePath))
        -- 直接读取文件
        return FileUtils:getStringFromFile(filePath)
    end
else
--dump(string.format("getConfigItem(%s)", item))
return platform:getConfigItem(item)
end
end

function CrashInfo:getFilePath(limitSize, itemString)
    -- 获取文件路径
    local filePath = platform:getConfigItem(itemString)
    --dump(string.format("getConfigItem(%s)  in CrashInfo:getFilePath", itemString))
    if not filePath or filePath == "" or not FileUtils:isFileExist(filePath) then
        --dump(string.format("FileUtils:isFileExist(%s) failed.", filePath), "CrashInfo:getFilePath")
        return nil
    end

    -- 获取文件大小
    local fileSize = FileUtils:getFileSize(filePath)

    -- 超过文件大小限制不发送,并删除文件
    if (limitSize > 0 and (fileSize / 1024) > limitSize) or fileSize == 0 then
        FileUtils:removeFile(filePath)
        --dump(string.format("%s(%s) too large or zero.", filePath, fileSize), "CrashInfo:getFilePath")
        return nil
    end

    return filePath
end

-- 判断发送数据是否合法
function CrashInfo:isDumpDataOK(data)
    --dump("enter", "CrashInfo:isDumpDataOK")
    if (not data) or (not data["Data"]) then
        --dump("return false cause (not data) or (not data[Data])", "CrashInfo:isDumpDataOK")
        return false
    elseif not data["Data"]["Type"] or CrashTypeNeedBase64[data["Data"]["Type"]] == nil then
    --dump("return false cause not data[Data][Type] or CrashTypeNeedBase64[data[Data][Type]] == nil", "CrashInfo:isDumpDataOK")
    return false
elseif not data["Data"]["Dump"] then
--dump("return false cause not data[Data][Dump]", "CrashInfo:isDumpDataOK")
return false
else
--dump("return true", "CrashInfo:isDumpDataOK")
-- 是否有操作日志
if not data["CrashLog"] then
    data["CrashLog"] = "no logfile or logfile is out of size limit"
end
return true
end
end

-- base64
function CrashInfo:base64Encode(data, len)
    local base64Encoder = CommunicationDataEncodeClass:new()
    base64Encoder:SetKey("")

    return base64Encoder:EncryptDataAndBase64(data, len)
end

-- sign验证字段
function CrashInfo:signData(data)
    -- 判断是否获取到 游戏版本
    if not data.Version or data.Version == "" then
        data.Version = "Version is null"
    end

    -- 判断是否获取到 渠道ID
    if not data.PartnerID or data.PartnerID == "" then
        data.PartnerID = "PartnerID is null"
    end

    -- 计算MD5
    data.Sign = MD5.sumhexa(_APPKEY .. data.Version .. data.PartnerID)
end

return CrashInfo
