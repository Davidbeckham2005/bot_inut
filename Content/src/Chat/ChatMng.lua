--[[
--    文件名：ChatMng.lua
--    描述：聊天的socket封装
--    创建人：shuaixitao
--    创建时间：2015-1-15
--]]

ChatMng = {}

-- 聊天频道的定义
ChatMng.CHANNEL_TYPE_SYSTEM  = 0 --"System"
ChatMng.CHANNEL_TYPE_WORLD  = 1 --"World"
ChatMng.CHANNEL_TYPE_UNION  = 2 --"Union"
ChatMng.CHANNEL_TYPE_PRIVATE  = 3 --"Private"
ChatMng.CHANNEL_TYPE_AVATAR = 4     -- Avatar频道，用于游戏服务器通知客户端

-- 同服务器约定的 CommandType 消息类型
ChatMng.CMD_TYPE_LOGIN                = 1 -- "Login"
ChatMng.CMD_TYPE_LOGOUT               = 2 -- "Logout"
ChatMng.CMD_TYPE_SEND_MSG             = 3 -- "SendMessage"
ChatMng.CMD_TYPE_UPDATE_PLAYER_INFO   = 4 -- "UpdatePlayerInfo"
ChatMng.CMD_TYPE_GET_PLAYER_LIST      = 5 -- "GetPlayerList"

--- socket状态码
ChatMng.MSG_TYPE_NOT_INIT                 = 0
ChatMng.MSG_TYPE_SOCKET_OPEN              = 1
ChatMng.MSG_TYPE_RECEIVE_NEW_MESSAGE      = 2
ChatMng.MSG_TYPE_SOCKET_ERROR             = 3
ChatMng.MSG_TYPE_SOCKET_CLOSE             = 4
ChatMng.MSG_TYPE_SEND_NEW_MESSAGE         = 5
ChatMng.MSG_TYPE_SOCKET_RECONNECT_OPEN    = 6
ChatMng.MSG_TYPE_SOCKET_RECONNECT_ERROR   = 7
ChatMng.MSG_TYPE_RECEIVE_HEART_BEAT       = 100
ChatMng.MSG_TYPE_SEND_HEART_BEAT          = 101
ChatMng.MAX_RECONNECT_COUNT               = 20

--系统消息枚举
ChatMng.System_Tag ={
    SYS = 0, -- 系统推送的普通系统消息
    WSB = 1, -- 世界频道发送红包消息
    WRB = 2, -- 世界频道领取红包消息
    USB = 3, -- 公会频道发送红包消息
    URB = 4, -- 公会频道领取红包消息
}



--保留最大的消息条数
ChatMng.MaxInfoCount = 30
--重新连接次数
local ReconnCount = 0
--保存世界聊天内容
local WorldChatInfo = {}
--保存宗门聊天内容
local GuildChatInfo = {}
--保存私聊内容
local PrivateChatInfo = {}
--保存所有内容
local AllChatInfo = {}

-- socket 创建和初始化
function ChatMng:new()
    -- 清空历史消息
    WorldChatInfo = {}
    GuildChatInfo = {}
    PrivateChatInfo = {}
    AllChatInfo = {}

    self.mConnStatus = false
    self.mReconConnt = 0

    -- 初始化socket, 设置监听回调
    self.mListener_ = self.mListener_ or SocketListener:new()
    self.mSocketMng = SocketManager:create()
    self.mListener_:setFuncID(handler(self, self.onRecvMessage))

    -- 取出IP，port
    --local chatServer = LocalData.serverInfo.ChatServerUrl
    local serverInfo = NetworkResData:getServerInfo(true)
    local chatServer = serverInfo.ChatServerUrl
    chatServer = splitStrBySep(string.trim(chatServer), ":")
    local ip, port = chatServer[1], tonumber(chatServer[2])
    if ip and port then
        -- 登陆IP
        print("chat server:", ip, port)
        local result = self.mSocketMng:init(ip, port, "", self.mListener_)
        if not result then
            self.mListener_ = nil
            print("连接地址失败，请检查当前网络后再试!")
        else
            -- 登陆玩家角色
            self:login()
            -- 更新玩家信息，玩家数据可能变化
            self:updatePlayerInfo()
        end
    else
        self.mListener_ = nil
    end

    self:startScheduleHeartbeat()
end

function ChatMng:destroy()
    print("ChatMng:destroy")
    if not self.mSocketMng then
        return
    end
    self.mSocketMng:destroy()
    self.mSocketMng = nil
    self.mListener_ = nil

    self:stopScheduleHeartbeat()
end

function ChatMng:sendHeartbeat()
    self.mSocketMng:addMessageToSendQueue("")
end

function ChatMng:startScheduleHeartbeat()
    -- 创建定时器
    if not self.heartbeatSheduler then
        self.heartbeatSheduler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function (dt)
            if self.mSocketMng and self.mConnStatus then
                print("发送心跳包")
                self:sendHeartbeat()
            end
        end, 30, false)
    end
end

function ChatMng:stopScheduleHeartbeat()
    -- 关闭定时器
    if self.heartbeatSheduler then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.heartbeatSheduler)
    end
    self.heartbeatSheduler = nil
end

-- 登录聊天服务器
function ChatMng:login()
    print("ChatMng:login")
    local player = NetworkResData:getPlayerInfo() or {}
    local playerId = player.PlayerId or ""
    local playerName = player.PlayerName or ""
    local sign = string.md5Content(playerId.."-"..playerName.."-".."7DE9DAA1-E87C-FF51-BCE3-15946DBE9462")

    local rawGid = (type(player.GuildId) == "table" and player.GuildId.Id) or player.GuildId or ""
    if rawGid == "00000000-0000-0000-0000-000000000000" then rawGid = "" end
    local GuildId = rawGid
    local partnerId = IPlatform:getInstance():getConfigItem("PartnerID")
    local serverInfo = NetworkResData:getServerInfo(true) or {}
    local serverId = serverInfo.ServerID or 1
    local sessId = (NetworkResData and NetworkResData.mSessionId)
        or (LocalData and LocalData.getSessionId and LocalData:getSessionId())
        or ""

    local ctx = {
        Id = playerId,
        Name = playerName,
        UnionId = GuildId,
        Session = sessId,
        PartnerId = tonumber(partnerId) or 1,
        ServerId = tonumber(serverId) or 1,
        ExtraMsg = self:autoEncodeSendExt(),--一些客户端需要使用到的玩家信息
        Sign = sign, --签名字符串(md5(Id-Name-LoginKey))
        Lv = player.Lv or 1,
        Vip = player.Vip or 0,
    }

    local cmd = json.encode({CommandType = ChatMng.CMD_TYPE_LOGIN, Command = ctx})
    dump(cmd, "login")
    self.mSocketMng:addMessageToSendQueue(cmd)
end

-- 登出聊天服务器
function ChatMng:logout()
    if not self.mSocketMng then
        return
    end
    -- 清空历史消息
    WorldChatInfo = {}
    GuildChatInfo = {}
    PrivateChatInfo = {}
    AllChatInfo = {}

    print("ChatMng:logout")
    local cmd = json.encode({CommandType = ChatMng.CMD_TYPE_LOGOUT, Command = ""})
    self.mSocketMng:addMessageToSendQueue(cmd)

    --由服务器返回信息删除manager对象
    self:destroy()
end

function ChatMng:getTypeChatData(type)
    if type == ChatMng.CHANNEL_TYPE_WORLD then
        return WorldChatInfo
    elseif type == ChatMng.CHANNEL_TYPE_UNION then
        return GuildChatInfo
    elseif type == ChatMng.CHANNEL_TYPE_PRIVATE then
        return PrivateChatInfo
    else
        return AllChatInfo
    end
end

function ChatMng:getLastRecData()
    return self.lastRecData
end

function ChatMng:isConnected()
    return self.mConnStatus
end

-- 处理网络状态
function ChatMng:onRecvMessage(event, value)
    local function chatReconnect()
        self.mConnStatus = false
        if not self.mSocketMng then
            return
        end
        ReconnCount = ReconnCount + 1
        local delaySec = math.min(15, 1 + ReconnCount * 2)
        print("聊天服务器连接断开，尝试重连" .. ReconnCount .. " (" .. delaySec .. "s)")
        -- 创建定时器 (backoff so Render ~30s restarts never permanently destroy ChatMng during AFK)
        if not self.socketSheduler then
            self.socketSheduler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function (dt)
                local entry = self.socketSheduler
                self.socketSheduler = nil
                if entry then
                    pcall(function()
                        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(entry)
                    end)
                end
                if self.mSocketMng then
                    self.mSocketMng:reconnect()
                    print("与聊天服务器断开,重新连接中")
                end
            end, delaySec, false)
        end
    end

    if event == ChatMng.MSG_TYPE_SOCKET_ERROR then
        print("创建连接失败")
        self.mConnStatus = false
        chatReconnect()
    elseif event == ChatMng.MSG_TYPE_SOCKET_OPEN then
        print("连接建立成功")
        self.mConnStatus = true
        --LoadingWait:ends()
    elseif event == ChatMng.MSG_TYPE_SOCKET_CLOSE then
        chatReconnect()
    elseif event == ChatMng.MSG_TYPE_SOCKET_RECONNECT_OPEN then
        print("重连成功")
        ReconnCount = 0
        self.mConnStatus = true
        self:login()
        -- ui.showFlashView({text = TR("重新连接到网络，请尝试重新发送")})
    elseif event == ChatMng.MSG_TYPE_SOCKET_RECONNECT_ERROR then
        chatReconnect()
    elseif event == ChatMng.MSG_TYPE_RECEIVE_NEW_MESSAGE then
        local okDecode, retValue = pcall(cjson.decode, value)
        if not okDecode or type(retValue) ~= "table" then return end
        print("收到新消息", dump(retValue))
        local dealCode = self:handleDecode(retValue)
        if dealCode and retValue.CommandType == ChatMng.CMD_TYPE_SEND_MSG then
            local retData = retValue.Data
            --收到消息保存到本地
            if type(retData.ChannelType) ~= "number" then
                retData.ChannelType = tonumber(retData.ChannelType)
            end
            if retData.ChannelType == ChatMng.CHANNEL_TYPE_WORLD then
                --世界聊天消息
                self:addWorldChat(retData)
                self:addAllChat( retData )
            elseif retData.ChannelType == ChatMng.CHANNEL_TYPE_UNION then
                --宗门消息
                self:addGuildChat(retData)
                self:addAllChat( retData )
            elseif retData.ChannelType == ChatMng.CHANNEL_TYPE_PRIVATE then
                --私聊消息
                self:addPrivateChat(retData)
                self:addAllChat( retData )
            elseif retData.ChannelType == ChatMng.CHANNEL_TYPE_AVATAR then

            elseif retData.ChannelType == ChatMng.CHANNEL_TYPE_SYSTEM then
                local messageInfo = cjson.decode(retData.Message)
                if messageInfo.Type == ChatMng.System_Tag.URB or messageInfo.Type == ChatMng.System_Tag.WRB then
                    dump(messageInfo.ExcludeIds)
                    for i,v in pairs(messageInfo.ExcludeIds) do
                        if v == NetworkResData:getPlayerInfo().PlayerId then
                            return
                        end
                    end
                end
                if messageInfo.Type == ChatMng.System_Tag.SYS or messageInfo.Type == ChatMng.System_Tag.WSB or messageInfo.Type == ChatMng.System_Tag.WRB then
                    self:addWorldChat(retData)
                elseif messageInfo.Type == ChatMng.System_Tag.URB or messageInfo.Type == ChatMng.System_Tag.USB then
                    self:addGuildChat(retData)
                end
                self:addAllChat(retData)
            end
        end
    end
end

--添加世界聊天信息
function ChatMng:addWorldChat(data)
    table.insert(WorldChatInfo,data)
    --超过最大的信息条数删除掉
    if #WorldChatInfo > ChatMng.MaxInfoCount then
        table.remove(WorldChatInfo, 1)
    end
    self.lastRecData = data
    Notification:postNotification(EventsName.eChatNewMsg)
end

--添加帮派聊天信息
function ChatMng:addGuildChat( data )
    table.insert(GuildChatInfo,data)
    --超过最大的信息条数删除掉
    if #GuildChatInfo > ChatMng.MaxInfoCount then
        table.remove(GuildChatInfo, 1)
    end
    self.lastRecData = data
    Notification:postNotification(EventsName.eChatNewMsg)
end

--添加私聊信息
function ChatMng:addPrivateChat( data )
    table.insert(PrivateChatInfo,data)
    --超过最大的信息条数删除掉
    if #PrivateChatInfo > ChatMng.MaxInfoCount then
        table.remove(PrivateChatInfo, 1)
    end
    self.lastRecData = data
    Notification:postNotification(EventsName.eChatNewMsg)
end

--添加所有消息
function ChatMng:addAllChat( data )
   table.insert(AllChatInfo,data)
   if #AllChatInfo > ChatMng.MaxInfoCount then
       table.remove(AllChatInfo, 1)
   end
end

--处理decode  如系统消息等
function ChatMng:handleDecode( decode )
    local info = decode.Data
    if decode.Code ~= 0 then
        --处理错误消息
        if decode.Message == "CantSendMessageToSelf" then
            ui.showFlashView({text = TR("不能给自己发送消息")})
        elseif decode.Message == "NotFoundTarget" then
            ui.showFlashView({text = TR("玩家不在线")})
        elseif decode.Message == "DataError" then
            ui.showFlashView({text = TR("可能包含不能解析的符号,数据错误")})
        elseif decode.Message == "PlayerIsForbidden" then
            ui.showFlashView({text = TR("账号被禁止使用")})
        elseif decode.Message == "PlayerIsInSilent" then
            ui.showFlashView({text = TR("你被禁止发言")})
        elseif decode.Message == "NameError" then
            ui.showFlashView({text = TR("名称错误")})
        elseif decode.Message == "UnionIdError" then
            ui.showFlashView({text = TR("宗门ID错误")})
        elseif decode.Message == "NoLogin" then
            ui.showFlashView({text = TR("未登录")})
        elseif decode.Message == "LoginOnAnotherDevice" then
            -- 异地登录，退出网络连接
            local ServerMessage = require("Network.ServerMessage")
            gameLogout(ServerMessage[-1101] or TR("已经登录"))
        elseif decode.Message == "TargetPlayerOffline" then
            ui.showFlashView({text = TR("目标玩家不在线")})
        elseif decode.Message == "LvError" then
            ui.showFlashView({text = TR("等级错误")})
        elseif decode.Message == "VipError" then
            ui.showFlashView({text = TR("会员等级错误")})
        elseif decode.Message == "SendMessageTooFast" then
            ui.showFlashView({text = TR("发送消息太快")})
        elseif decode.Message == "LvIsNotEnough" then
            ui.showFlashView({text = TR("等级不足，系统未开放")})
        elseif decode.Message == "RepeatTooMuch" then
            ui.showFlashView({text = TR("重复次数太多")})
        else
            dump(decode, "未知错误")
        end
        return false
    elseif decode.CommandType == ChatMng.CMD_TYPE_SEND_MSG and info.ChannelType == ChatMng.CHANNEL_TYPE_AVATAR then
        local pushContent = cjson.decode(info.Message)
        -- 处理系统推送消息
        if pushContent.Module == "System" then
            decode.Data.systemMsg = pushContent.Message
        else
            dump(pushContent.Module)
            -- 处理其它推送消息，不需要加入消息列表中
            if pushContent.Module == tostring(ModuleSub.eTeambattleHelp) then
                -- 修改主队副本邀请的状态
            elseif pushContent.Module == tostring(ModuleSub.eTeambattleTeam) then
                -- 修改主队副本邀请的状态
            elseif pushContent.Module == tostring(ModuleSub.eGuildBossBuff) then
                Notification:postNotification(EventsName.eGuildBossBoost)
            elseif pushContent.Module == tostring(ModuleSub.eGuildBossRank) then
                Notification:postNotification(EventsName.eGuildBossRank)
            elseif pushContent.Module == tostring(ModuleSub.eAuction) then
                local changeData = cjson.decode(pushContent.Message)
                Notification:postNotification(EventsName.eAuctionChange, changeData)
            elseif pushContent.Module == tostring(ModuleSub.eTeambattleInvite) then
                NetworkResData:setSpecificRed(ModuleSub.eTeambattleInvite)
                Notification:postNotification(EventsName.eTeambattleInvite)
            elseif pushContent.Module == tostring(ModuleSub.eCelebrate) then
                local changeData = cjson.decode(pushContent.Message)
                NetworkResData:insertCelebrateInfor(changeData)
                Notification:postNotification(EventsName.eCelebrate)
            elseif pushContent.Module == tostring(ModuleSub.eGoddoMainInvite) then
                NetworkResData:setInvitedInfo(pushContent.Message)
                NetworkResData:setSpecificRed(ModuleSub.eGoddoMainInvite)
                Notification:postNotification(EventsName.eGoddoMainInvite, pushContent.Message)
            elseif pushContent.Module == tostring(ModuleSub.eGoddoMainTeam) then
                Notification:postNotification(EventsName.eGoddoMainTeam)
            elseif pushContent.Module == tostring(ModuleSub.eGoddoMainChat) then
                local message = pushContent.Message
                Notification:postNotification(EventsName.eGoddoMainChat, message)
            elseif pushContent.Module == tostring(ModuleSub.eGoddoMainMatch) then
                local message = pushContent.Message
                Notification:postNotification(EventsName.eGoddoMainMatch, message)
            elseif pushContent.Module == tostring(ModuleSub.eGuildFB) then
                Notification:postNotification(EventsName.eGuildFB, pushContent.Message)
                Notification:postNotification(EventsName.eGuildFBChallenge, pushContent.Message)
            elseif pushContent.Module == tostring(ModuleSub.eTeamhuntTeam) or pushContent.Module == tostring(ModuleSub.eTeamhuntHelp) then
                NetworkResData:setSpecificRed(ModuleSub.eTeamhuntInvite)
                Notification:postNotification(EventsName.ePetTeamHuntInvite)
            elseif pushContent.Module == tostring(ModuleSub.eTeamhuntChange) then 
                Notification:postNotification(EventsName.eTeamhuntChange)
            elseif pushContent.Module == tostring(ModuleSub.eFairpvp) then
                Notification:postNotification(EventsName.eFairPvp, pushContent.Message)
            elseif pushContent.Module == tostring(ModuleSub.eUnchartedTerritory) then
                local message = cjson.decode(pushContent.Message)
                Notification:postNotification(EventsName.eUnchartedTerritory, message)
            elseif pushContent.Module == tostring(ModuleSub.eUncharted) then
                local message = cjson.decode(pushContent.Message)
                Notification:postNotification(EventsName.eUncharted, message)
            else
                dump(pushContent, "undefined chat event")
            end
            return false
        end
    end
    return true
end

-- 发送聊天信息
-- 参数:channel: 频道, text:消息内容, playerId:私聊的目标玩家Id（如果是私聊才发此数据，反之则不发）
-- 返回值:
--[[ {
	ChannelType:聊天频道
	Message:消息内容
	FromId:发送消息的玩家的Id
	FromName:发送消息的玩家的名称
} --]]
function ChatMng:sendMessage(channel, text, playerId)
    print("ChatMng:sendMessage")

    local ctx = {
        ChannelType = channel,
        Message = text,
    }
    if channel == ChatMng.CHANNEL_TYPE_PRIVATE then
        ctx.ToPlayerId = playerId
    end
    local cmd = json.encode({CommandType = ChatMng.CMD_TYPE_SEND_MSG, Command = ctx})
    print("send:", cmd)
    self.mSocketMng:addMessageToSendQueue(cmd)
end

-- 获取聊天玩家的列表
-- 参数: index,索引起始值(从0开始), count: 获取的数量
-- 返回值:
--[[{
	Count:总共玩家的数量
	PlayerList:对应玩家的信息数组，其中每一项为：
	 Id:玩家Id
	 Name:玩家名称
	 Image:玩家头像
	 Lv:玩家等级
	 Vip:玩家vip等级
	 UnionId:玩家公会Id，没有公会传空字符串
	 ExtraMsg:额外信息（可为空字符串）
}--]]
function ChatMng:getPlayerList(index, count)
    print("ChatMng:getPlayerList")
    local ctx = {
        Index = index, --:从0开始的索引
        Count = count -- 想要获取的玩家数量
    }
    local cmd = json.encode({CommandType = ChatMng.CMD_TYPE_GET_PLAYER_LIST, Command = ctx})
    self.mSocketMng:addMessageToSendQueue(cmd)
end

-- 通知聊天服务器玩家信息更新:(PS:聊天服务器与游戏服务器独立的，所以需要此接口)
function ChatMng:updatePlayerInfo()
    print("ChatMng:updatePlayerInfo")
    -- 如socket不存在，则重建
    if not self.mSocketMng then
        self:new()
    end
    local player = NetworkResData:getPlayerInfo() or {}
    local ctx = {
        Name = player.PlayerName or "",
        UnionId = player.GuildId,
        ExtraMsg = self:autoEncodeSendExt(),--一些客户端需要使用到的玩家信息
        Lv = player.Lv or 1,
        Vip = player.Vip or 0,
    }
    local cmd = json.encode({CommandType = ChatMng.CMD_TYPE_UPDATE_PLAYER_INFO, Command = ctx})

    print(cmd, "updatePlayerInfo")
    self.mSocketMng:addMessageToSendQueue(cmd)
end

-- 自动生成需要传递的游戏数据
function ChatMng:autoEncodeSendExt()
    local player = NetworkResData:getPlayerInfo() or {}
    local formationInfo = NetworkResData:getFormationInfo()
    local slotInfos = formationInfo and formationInfo.SlotInfos
    local heroInfo = slotInfos and slotInfos[1]
    local heroModelId = (heroInfo and heroInfo.HeroModelId and heroInfo.HeroModelId ~= 0)
        and heroInfo.HeroModelId
        or player.HeadImageId
        or 12010001
    local heroCfg = HeroModel and HeroModel.items and HeroModel.items[heroModelId]
    local userLogin = (NetworkResData.getUserLoginInfo and NetworkResData:getUserLoginInfo()) or {}
    local extTable = {
        name            = player.PlayerName or "",
        image           = player.HeadImageId or heroModelId,
        quality         = (heroCfg and heroCfg.quality) or 10,
        fashionId       = player.FashionModelId or 0,
        PVPInterLv      = player.PVPInterLv or 0,
        vip             = player.Vip or 0,
        lv              = player.Lv or 1,
        userId          = userLogin.UserID or player.PlayerId or "",
        ap              = player.FAP or 0,
    }
    return json.encode(extTable)
end