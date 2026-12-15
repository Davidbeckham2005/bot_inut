-- User: shuaixitao
-- Date: 14-3-26
-- Time: AM11:29

-- 游戏账号注册，昵称修改，密码修改相关数据请求和处理模块

local __AppID = 99
local __OnlineSDKAddr = "http://passport.moqikaka.com"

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
    --    AccountManage:initEncodeKey(IPlatform:getInstance():getConfigItem("LoginKey"))
    AccountManage:initEncodeKey("shenmo" .. "_moqikaka_" .. "shenmo")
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

-- Gửi mã OTP xác thực đăng ký tài khoản qua Email
function AccountManage:requestSendRegisterOtp(handler, email)
    local url = __OnlineSDKAddr.."/sdk/register_otp_send?email=%s&appid=%d"
    local formatUrl = string.format(url, email, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 新玩家注册 (bắt buộc kèm mã OTP 6 số gửi về Email)
function AccountManage:requestRegister(handler, account, password, phone, udid, otp)
    local url = __OnlineSDKAddr.."/sdk/Register?email=%s&pwd=%s&phone=%s&otp=%s&appid=%d&udid=%s"
    local md5Password = MD5.sumhexa(password)
    local formatUrl = string.format(url, account, md5Password, phone or "", tostring(otp or ""), __AppID, udid or "")
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 注册玩家登录
function AccountManage:requestLogin(handler, account, password, encrypted)
    local md5Password = ""
    local url = __OnlineSDKAddr.."/sdk/login?email=%s&pwd=%s&appid=%d"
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
    local url = __OnlineSDKAddr.."/sdk/bind?email=%s&pwd=%s&phone=%s&udid=%s&appid=%d"
    local md5Password = MD5.sumhexa(password)
    local formatUrl = string.format(url, account, md5Password, phone, udid, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 密码重置(修改)
function AccountManage:requestResetPassword(handler, account, oldPwd, newPwd)
    local url = __OnlineSDKAddr.."/sdk/pwdreset?email=%s&oldPwd=%s&pwd=%s&appid=%d"
    local md5OldPwd = MD5.sumhexa(oldPwd)
    local md5NewPwd = MD5.sumhexa(newPwd)
    local formatUrl = string.format(url, account, md5OldPwd, md5NewPwd, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 玩家密码找回 (gửi OTP qua Brevo)
function AccountManage:requestGetPassword(handler, account)
    local url = __OnlineSDKAddr.."/sdk/pwdfindback?email=%s&appid=%d"
    local formatUrl = string.format(url, account, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- Gửi mã OTP đặt lại mật khẩu qua Brevo
function AccountManage:requestSendResetOtp(handler, account)
    local url = __OnlineSDKAddr.."/sdk/otp_send?email=%s&appid=%d"
    local formatUrl = string.format(url, account, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- Xác thực OTP và cập nhật mật khẩu mới
function AccountManage:requestResetPasswordByOtp(handler, account, otp, newPwd)
    local url = __OnlineSDKAddr.."/sdk/otp_reset?email=%s&otp=%s&pwd=%s&appid=%d"
    local md5Password = MD5.sumhexa(newPwd)
    local formatUrl = string.format(url, account, otp, md5Password, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    AccountManage:sendRequeset(urlWithSign, handler)
end

-- 检查账号是否已经存在
function AccountManage:requestAccountExist(handler, account)
    local url = __OnlineSDKAddr.."/sdk/Exists?email=%s&appid=%d"
    local formatUrl = string.format(url, account, __AppID)
    local urlWithSign = AccountManage:addUrlSignString(formatUrl)
    print(urlWithSign)
    AccountManage:sendRequeset(urlWithSign, handler)
end

---发送请求
function AccountManage:sendRequeset(url, callback)
    print("sendRequeset url:", url)
    local xhr = cc.XMLHttpRequest:new()
    xhr:setUnzip(false)
    xhr.responseType = cc.XMLHTTPREQUEST_RESPONSE_STRING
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
        print("request.response:", request.response)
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
if retValue.State and retValue.State < 0 then
    local errText = AccountStatus[retValue.State]
    if (not errText or errText == "") and type(retValue.Message) == "string" and #retValue.Message > 0 then
        errText = retValue.Message
    end
    ui.showFlashView({image = nil, text = errText or
    string.format("Đã xảy ra lỗi kết nối (%d), vui lòng thử lại sau!", retValue.State)})
end
return retValue
end

return AccountManage
