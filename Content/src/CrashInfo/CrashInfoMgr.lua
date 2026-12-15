--[[
文件名：CrashInfoMgr.lua
描述：  崩溃信息发送
创建人：杨科
创建时间：2015.04.27
-- ]]

local CrashInfo = require("CrashInfo.CrashInfo")

local _POST_URL = "http://crash.moqikaka.com/API/Crash.ashx"
-- local _POST_URL = "http://192.168.1.222:80/api/crash.ashx" -- 测试地址
-- local _POST_URL = "http://192.168.1.245:8080/api/crash.ashx" -- 测试地址

local CrashInfoMgr = {}
function CrashInfoMgr:start()
    local postData = CrashInfo:get()
    if postData then
        local sendJson = json.encode(postData)
        self:send(sendJson, handler(self, self.response))
    else
    dump("crash postData nil")
end
end

function CrashInfoMgr:send(data, cbResponse)
    local requestObj = cc.XMLHttpRequest:new()
    requestObj.responseType = cc.XMLHTTPREQUEST_RESPONSE_STRING

    requestObj:open("POST", _POST_URL)

    requestObj:registerScriptHandler(handler(self, function (event)
    cbResponse(requestObj, event)
end))

requestObj:send(data)
end

function CrashInfoMgr:response(requestObj, event)
    dump(requestObj.status, "CrashInfoMgr:response status")
    if requestObj.status == 200 then
        local response  = requestObj.response
        dump(response, "CrashInfoMgr:response response")

        if response == "1" then
            CrashInfo:delete()
        end
    end
end

return CrashInfoMgr
