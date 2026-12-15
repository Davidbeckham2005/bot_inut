-- User: shuaixitao
-- Date: 14-3-26
-- Time: AM11:29

-- 游戏账号注册，昵称修改，密码修改相关数据请求和处理模块

local __AppID = 98
local __OnlineSDKAddr = "http://192.168.1.226:8889/v2" --- "http://passport.moqikaka.com"

local AccountStatus = {
-- 账号相关
[-1110001] = TR("玩家账号不存在"),
[-1110002] = TR("通行证密码错误"),
[-1110003] = TR("通行证已被禁用"),
[-1110004] = TR("通行证已被占用"),
[-1110005] = TR("密码不正确"),
[-1110006] = TR("账号已经被注册"),
[-1110007] = TR("通行证不符合规则"),
[-1110008] = TR("邮箱不正确"),
[-1110009] = TR("默认账号不存在"),
[-1110010] = TR("邮箱不存在"),

[-1111001] = TR("应用不存在"),
--[[------华丽分割线--------]]--
[-1102001] = TR("玩家账号不存在"),
[-1102002] = TR("玩家密码不匹配"),
[-1102003] = TR("玩家账号不符合规则"),
[-1102004] = TR("玩家邮箱不符合规则"),
[-1102005] = TR("玩家账号绑定不匹配"),
[-1102006] = TR("玩家设备令牌不一致"),
[-1102007] = TR("玩家账号已经存在"),
[-1102009] = TR("用户名和邮箱不匹配"),
[-1102010] = TR("禁止登陆"),
[-1102011] = TR("账号系统异常"),
}

local AccountManage = {}

function AccountManage:initEncodeKey(key)
    -- 设置请求的加密key
    self.DataEncodeClass = CommunicationDataEncodeClass:new()
    self.DataEncodeClass:SetKey(key)
end

function AccountManage:encryptDataWithBase64(data)
    -- 对输入内容加密并BASE64
    local encryptData = self.DataEncodeClass:EncryptDataAndBase64(data, string.len(data))
    return encryptData
end

function AccountManage:decryptDataWithBase64(data)
    local decryptData = self.DataEncodeClass:DecryptDataWithBase64(data)
    return decryptData
end

function AccountManage:addUrlSignString(url)
    --分离出get数据
    AccountManage:initEncodeKey(IPlatform:getInstance():getConfigItem("LoginKey"))
    local startLocation = string.find(url, '?') + 1
    local getParam = string.sub(url, startLocation)
    local signString = self:encryptDataWithBase64(getParam)
    --替换掉回车换行
    signString = string.gsub(signString, "\r\n", "")
    --MD5签名
    signString = MD5.sumhexa(signString, false)
    signUrl = url .. "&sign=" .. signString

    return signUrl
end

-- 新玩家注册
function AccountManage:requestRegister(handler, account, password, phone, udid)
    local url = __OnlineSDKAddr.."/sdk/Register?account=%s&pwd=%s&phone=%s&appid=%d&udid=%s"
    local md5Password = MD5.sumhexa(password)
    local formatUrl = string.format(url, account, md5Password, phone, __AppID, udid)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 注册玩家登录
function AccountManage:requestLogin(handler, account, password, encrypted)
    local md5Password = ""
    local url = __OnlineSDKAddr.."/sdk/login?account=%s&pwd=%s&appid=%d"
    if encrypted then
        md5Password = password
    else
    md5Password = MD5.sumhexa(password)
end
local formatUrl = string.format(url, account, md5Password, __AppID)
local urlWithSign = AccountManage:addUrlSignString(formatUrl)
AccountManage:sendRequeset(urlWithSign, handler)
end

-- 未注册前(外部绑定)玩家默认登陆,快速登录
function AccountManage:requestSpeedLogin(handler, udid)
    local url = __OnlineSDKAddr.."/sdk/Default?udid=%s&appid=%d"
    local formatUrl = string.format(url, udid, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 给默认账号创建账号密码(通过快速登录注册的用户)
function AccountManage:requestBindAccount(handler, account, password, phone, udid)
    local url = __OnlineSDKAddr.."/sdk/bind?account=%s&pwd=%s&phone=%s&udid=%s&appid=%d"
    local formatUrl = string.format(url, account, password, phone, udid, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 密码修改
function AccountManage:requestResetPassword(handler, account, oldPwd, newPwd)
    local url = __OnlineSDKAddr.."/sdk/pwdreset?account=%s&oldPwd=%s&pwd=%s&appid=%d"
    local md5OldPwd = MD5.sumhexa(oldPwd)
    local md5NewPwd = MD5.sumhexa(newPwd)
    local formatUrl = string.format(url, account, md5OldPwd, md5NewPwd, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 玩家密码找回
function AccountManage:requestGetPassword(handler, account, email)
    local url = __OnlineSDKAddr.."/sdk/pwdfindback?account=%s&email=%s&appid=%d"
    local formatUrl = string.format(url, account, email, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 检查账号是否已经存在
function AccountManage:requestAccountExist(handler, account)
    local url = __OnlineSDKAddr.."/sdk/Exists?account=%s&appid=%d"
    local formatUrl = string.format(url, account, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 查询当前设备存在的默认账号信息
function AccountManage:requestDefaultAccount(handler, uuid)
    local url = __OnlineSDKAddr.."/sdk/Default/%s?appid=%d"
    local formatUrl = string.format(url, uuid, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 账号绑定邮箱地址
function AccountManage:requestBindEmail(handler, account, password, email)
    local url = __OnlineSDKAddr.."/sdk/bindemail?account=%s&pwd=%s&email=%s&appid=%d"
    local formatUrl = string.format(url, account, password, email, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

---发送请求
function AccountManage:sendRequeset(url, callback)
    print("sendRequeset")
    local xhr = cc.XMLHttpRequest:new()
    xhr.responseType = cc.XMLHTTPREQUEST_RESPONSE_JSON
    xhr:open("GET", url)
    local value
    local function onResponse(event)
    if event == "SUCCESS" then
        value = AccountManage:parseResponseData(xhr)
    end
    if not value then
        value = {}
        value.State = -9999
        value.Message = TR("请检查当前网络连接是否成功")
    end
    if callback then
        callback(value)
    end
end
xhr:registerScriptHandler(onResponse)
xhr:send()
end

-- 解析响应数据
function AccountManage:parseResponseData(request)
    local retValue = {}
    if (request.status == 200) then
        local decryptData = AccountManage:decryptDataWithBase64(request.response)
        local okDec, decoded = pcall(cjson.decode, decryptData or "")
        if okDec and type(decoded) == "table" then
            retValue = decoded
        else
            retValue.State = -9999
            retValue.Message = TR("请检查当前网络连接是否成功")
        end
    else
    retValue.State = -9999
    if (request.status == -1) then
        retValue.Message = TR("请检查当前网络连接是否成功")
    elseif (request.status == 503 or request.status == 404) then
    retValue.Message = ("Máy chủ đang bảo trì (tạm đóng)")
elseif (request.status == 500) then
retValue.Message = ("Lỗi máy chủ nội bộ")
end
end
if retValue.State and retValue.State < 0 and retValue.State ~= -9999 and retValue.State ~= -1110009 then
    ui.showFlashView({image = nil, text = AccountStatus[retValue.State] or
    string.format("Đã xảy ra lỗi không xác định (%d), vui lòng thử lại sau!", retValue.State)})
end
dump(retValue)
return retValue
end

return AccountManage
