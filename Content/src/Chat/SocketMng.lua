--[[
--    文件名：SocketMng.lua
--    描述：socket模块功能封装
--    创建人：heguanghui
--    创建时间：2016-6-20
--]]

local SocketMng = {}
SocketMng.globalPushMap = {}
SocketMng.globalDisconnectName = "SocketDisconnect"

 --- socket状态码
SocketMng.MSG_TYPE_NOT_INIT                 = 0
SocketMng.MSG_TYPE_SOCKET_OPEN              = 1
SocketMng.MSG_TYPE_RECEIVE_NEW_MESSAGE      = 2
SocketMng.MSG_TYPE_SOCKET_ERROR             = 3
SocketMng.MSG_TYPE_SOCKET_CLOSE             = 4
SocketMng.MSG_TYPE_SEND_NEW_MESSAGE         = 5
SocketMng.MSG_TYPE_SOCKET_RECONNECT_OPEN    = 6
SocketMng.MSG_TYPE_SOCKET_RECONNECT_ERROR   = 7
SocketMng.MSG_TYPE_RECEIVE_HEART_BEAT       = 100
SocketMng.MSG_TYPE_SEND_HEART_BEAT          = 101
SocketMng.MAX_RECONNECT_COUNT               = 5

-- socket 创建和初始化
--[[
    params:
    Table params:
    {
        serverUrl: 连接的服务器地址
        callback: 连接成功的回调(function (data) end)
    }
]]
function SocketMng:new(serverUrl, callback, errorback)
	self.mConnStatus = false
	self.mReconConnt = 0

    -- 全局唯一id
    self.globalID = 1
    self.callbackMap = {}
    self.callbackErrorMap = {}

    -- 初始化socket, 设置监听回调 (Web-safe guard)
    if not SocketListener or not SocketManager then
        print("SocketMng: native SocketManager unavailable on Web; running in HTTP-only fallback mode")
        return
    end
    self.mListener_ = self.mListener_ or SocketListener:new()
    self.mSocketMng = SocketManager:create()

    if self.mListener_.setExtFuncID then
        self.mListener_:setExtFuncID(handler(self, self.onRecvMessage))
    elseif self.mListener_.setFuncID then
        self.mListener_:setFuncID(handler(self, self.onRecvMessage))
    end

    -- 取出IP，port
    local chatServer = string.split(string.trim(serverUrl), ":")
    local ip, port = chatServer[1], tonumber(chatServer[2])
    if ip and port then
        -- 登陆IP
        local result = self.mSocketMng:init(ip, port, "", self.mListener_)
        if not result then
            self.mListener_ = nil
            print("连接地址失败，请检查当前网络后再试!")
        else
            -- 登陆玩家角色
            self:login(callback, errorback)
        end
    else
        self.mListener_ = nil
    end
end

function SocketMng:destroy()
	print("SocketMng:destroy")
	if not self.mSocketMng then
		return
	end
	self.mSocketMng:destroy()
	self.mSocketMng = nil
	self.mListener_ = nil

    -- 清除缓存数据
    self.globalID = 1
    self.callbackMap = {}
    self.callbackErrorMap = {}
    self.globalPushMap = {}
end

-- 登录socket服务器，内部调用
function SocketMng:login(callFunc, errorFunc)
    local playerId = NetworkResData:getPlayerInfo().PlayerId
    self:sendMessage({ModuleName = "Player", MethodName = "Login", Parameters = {playerId}, callback = callFunc, errorback = errorFunc})
end

function SocketMng:isConnected()
    return self.mConnStatus
end

-- 添加全局推送回调函数
--[[
    params:
    name: 服务器推送名
    callback: 对应回调函数(function (data) end)
--]]
function SocketMng:addGlobalPushFunc(name, callback)
    self.globalPushMap[name] = callback
end

-- 删除全局推送回调
function SocketMng:delGlobalPushFunc(name)
    self.globalPushMap[name] = nil
end

-- 处理网络状态
function SocketMng:onRecvMessage(event, id, value)
    local function chatReconnect()
        self.mConnStatus = false
        if self.mReconConnt < SocketMng.MAX_RECONNECT_COUNT then
            print("连接断开，尝试重连" .. self.mReconConnt)
            self.mReconConnt = self.mReconConnt + 1
            -- 创建定时器
            if not self.socketSheduler then
                self.socketSheduler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function (dt)
                    self.mSocketMng:reconnect()
                    print("与服务器断开,重新连接中")
                    -- 关闭定时器
                    cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.socketSheduler)
                    self.socketSheduler = nil
                end, 1, false)
            end
        else
            -- 提示服务器断开
            if self.globalPushMap[self.globalDisconnectName] then
                self.globalPushMap[self.globalDisconnectName]()
            end
            print("尝试次数达到上限")
            self.mReconConnt = 0
            self:destroy()
        end
    end

    if event == SocketMng.MSG_TYPE_SOCKET_ERROR then
        print("创建连接失败")
        self.mConnStatus = false
        self:destroy()
    elseif event == SocketMng.MSG_TYPE_SOCKET_OPEN then
        print("连接建立成功")
        self.mConnStatus = true
    elseif event == SocketMng.MSG_TYPE_SOCKET_CLOSE then
        chatReconnect()
        self.mConnStatus = false
    elseif event == SocketMng.MSG_TYPE_SOCKET_RECONNECT_OPEN then
        print("重连成功")
        self.mReconConnt = 0
        self.mConnStatus = true
        -- 重新登陆服务器
        self:login()
    elseif event == SocketMng.MSG_TYPE_SOCKET_RECONNECT_ERROR then
        chatReconnect()
        self.mConnStatus = false
    elseif event == SocketMng.MSG_TYPE_RECEIVE_NEW_MESSAGE then
        retValue = json.decode(value)
        self:handleDecodeData(id, retValue)
    end
end

--处理decode  如系统消息等
function SocketMng:handleDecodeData(id, decode)
    if decode.Code == 0 then
        local resData = decode.Data
        -- 返回的消息内容
        if resData then
            dump(resData, "收到新消息")
        else
            print("收到空新消息")
        end
        if self.callbackMap[id] then
            self.callbackMap[id](resData)
            self.callbackMap[id] = nil
        end
        if resData and resData.InfoName and self.globalPushMap[resData.InfoName] then
            self.globalPushMap[resData.InfoName](resData)
        end
    else
        -- 错误时，回调错误码
        local isCallBackReturn = nil
        if self.callbackErrorMap[id] then
            isCallBackReturn = self.callbackErrorMap[id](decode.Code)
            self.callbackErrorMap[id] = nil
        end
        -- 提示错误信息
        if decode.Code ~= -8811 and not isCallBackReturn then
            ui.showFlashView({text = self:tipErrorInfo(decode.Code)})
        end
    end
end

-- 发送消息
--[[
    params:
    Table:
    {
        ModuleName: 模块名
        MethodName: 方法名
        Parameters: 传递的内容，与NetworkRequest类似
        callback: 回调函数(function (data) end)，默认为nil
        errorback: 错误时回调函数(function (code) end)，可选参数
    }
--]]
function SocketMng:sendMessage(params)
    if not self.mSocketMng or not self.mSocketMng.addMessageToSendQueue then
        if params and params.errorback then pcall(params.errorback, {Status = -1}) end
        return
    end
    if self.mSocketMng then
	   local cmd = json.encode({ModuleName = params.ModuleName, MethodName = params.MethodName, Parameters = params.Parameters})
        self.mSocketMng:addIdMessageToSendQueue(tostring(self.globalID), cmd)

        -- 保存回调函数
        if params.callback then
            self.callbackMap[self.globalID] = params.callback
        end

        if params.errorback then
            self.callbackErrorMap[self.globalID] = params.errorback
        end

        self.globalID = self.globalID + 1
        dump("SocketMng:sendMessage : " .. cmd)
    end
end


function SocketMng:tipErrorInfo(code)
    local errorTip = {
        [-12] = TR("无效的用户自定义编号"),
        [-13] = TR("未找到目标方法"),
        [-14] = TR("数据错误"),
        [-47] = TR("参数不匹配"),
        [-48] = TR("参数无效"),
        [-52] = TR("客户端请求数据格式错误"),
        [-1101] = TR("重复登陆"),
        [-1116] = TR("未找到玩家对象"),
        [-1144] = TR("玩家尚未登陆"),
        [-8801] = TR("玩家死亡"),
        [-8802] = TR("玩家不能移动"),
        [-8803] = TR("目标玩家死亡"),
        [-8804] = TR("玩家不能取消匹配"),
        [-8805] = TR("玩家不在据点内部"),
        [-8806] = TR("玩家不在据点上面"),
        [-8810] = TR("目标据点不存在"),
        [-8811] = TR("前往据点重复"),
        [-8812] = TR("目标据点不能前往"),
        [-8813] = TR("据点中还有敌方玩家"),
        [-8814] = TR("据点正在占领中"),
        [-8815] = TR("据点已被己方占领"),
        [-8816] = TR("双方不在同一个据点"),
        [-8817] = TR("获取战斗结果失败"),
        -- 以下为圣渊大陆添加
        [-8818] = TR("神符不存在"),
        [-8819] = TR("玩家已经拥有该物品"),
        [-8820] = TR("玩家正在战斗中"),
        [-8821] = TR("敌人正在战斗中"),
        [-8822] = TR("玩家正在保护中"),
        [-8823] = TR("敌人正在保护中"),
        [-8824] = TR("玩家正在进入保护时间内"),
        -- 技能相关错误
        [-9000] = TR("技能不存在"),
        [-9001] = TR("技能不能使用"),
    }
    return errorTip[code] or TR("未知错误%d", code)
end

return SocketMng