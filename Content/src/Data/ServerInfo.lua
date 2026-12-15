--[[
    文件名：ServerInfo.lua
	描述：第三方SDK登陆数据, 服务器列表
	创建人：shuaixitao
	创建时间：2014.05.28
-- ]]

ServerInfo = {

}

function ServerInfo:setLoginInfo(loginInfo)
    self.mLoginInfo = loginInfo
end

function ServerInfo:getLoginInfo()
    return self.mLoginInfo
end

function ServerInfo:setServerListInfo(serverListInfo)
    self.mServerList = serverListInfo
end

function ServerInfo:getServerListInfo()
    return self.mServerList
end
