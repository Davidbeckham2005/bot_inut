--[[
文件名：game
描述：
创建人：liaoyuangang
创建时间：2014.11.13
-- ]]

require("config")
require("Common.Utf8")
require("Common.CCLayerExtend")
require("Common.CCNodeExtend")
require("Common.Display")
require("Common.Adapter")
require("Language")
require("Common.Ui")
require("Data.EnumType")
require("Common.LocalData")
require("Common.CommonFunc")
require("Common.MD5")
require("Data.Notification")
require("Pet.PetHelper")
require("Helper.GodIndiaHelper")


game = class("game")

function game:ctor()
    -- Preserve 60/45 FPS tier if already configured (e.g. after OTA in-app soft-reboot)
    local dir = cc.Director:getInstance()
    local curInterval = nil
    if dir and type(dir.getAnimationInterval) == "function" then
        local ok, val = pcall(dir.getAnimationInterval, dir)
        if ok and type(val) == "number" and val > 0 then
            curInterval = val
        end
    end
    if not curInterval or curInterval > (1 / 40) then
        dir:setAnimationInterval(1 / 30)
    end
end

function game:run()
    IPlatform:getInstance():onEnter()
    -- Clear any prior C++ lifecycle listeners before re-registering (safe across soft-reboot)
    local mq = MQHandlerHelper and MQHandlerHelper.getInstance and MQHandlerHelper:getInstance()
    if mq and type(mq.removeEventHandler) == "function" then
        pcall(mq.removeEventHandler, mq, "LUASCRIPT")
        pcall(mq.removeEventHandler, mq, "LOGIN")
        pcall(mq.removeEventHandler, mq, "LOGOUT")
        pcall(mq.removeEventHandler, mq, "BINDING")
    end
    -- Preserve LoginData.txt across restarts so Android APK & Web retain the player's
    -- saved account/server selection instead of wiping credentials on every launch.
    -- 比较游戏版本号
    local versionId = LocalData:getVesion()
    if IPlatform:getInstance():getConfigItem("Version") ~= versionId then

        local addr = cc.FileUtils:getInstance():getWritablePath().."Download"

        if cc.FileUtils:getInstance():isDirectoryExist(addr) == true then
            cc.FileUtils:getInstance():removeDirectory(addr)
            LocalData:saveResourceID(0)
        end
        LocalData:setGameVersion(IPlatform:getInstance():getConfigItem("Version"))
    end

    MQHandlerHelper:getInstance():addEventHandler("LUASCRIPT", function(eventName)
    print(eventName)
    if eventName == "applicationDidEnterBackground" then
        self:applicationDidEnterBackground()
    elseif eventName == "applicationWillEnterForeground" then
    self:applicationWillEnterForeground()

    Notification:postNotification("EnterForegroundVideoResume")

    --如果没有背景音乐需要停用
    if not LocalData:getMusicEnabled() then
        cc.SimpleAudioEngine:getInstance():pauseMusic()
    end
elseif eventName == "KeyBack" or eventName == "closeTopLayerOrDestroyApp" then  -- 关闭顶层页面 或 退出游戏
closeTopLayer()
end
end)

-- 获取partnerId
local partnerId = IPlatform:getInstance():getConfigItem("PartnerID")
if partnerId then
    partnerId = tonumber(partnerId)
end

local function buildURL(root, params)
local cutter = "?"
local url = root
for k, v in pairs(params) do
    url = string.format("%s%s%s=%s", url, cutter, k, v)

    if cutter ~= "&" then
        cutter = "&"
    end
end
return url
end

-- 发送get请求
local function send_get_request(params, cbResponse, background)
local debugModel = tonumber(IPlatform:getInstance():getConfigItem("Debug"))
if CCApplication:getInstance():getTargetPlatform() == kTargetAndroid then
    local godModel = tonumber(IPlatform:getInstance():getConfigItem("GodModel"))
    if godModel and godModel > 0 then
        debugModel = 1
    else
    debugModel = 0
end
end

local visitorApi
if debugModel and debugModel > 0 then
    visitorApi = string.format("%sAPI/Visitor.ashx", IPlatform:getInstance():getConfigItem("DebugDomain"))
else
visitorApi = string.format("%sAPI/Visitor.ashx", IPlatform:getInstance():getConfigItem("ReleaseDomain"))
end

if not background then
    LoadingWait:begin()
end

-- GameName
params.GameName = string.format("Inuyasha-360iOS-%s", partnerId)

-- 生成URL
local url = buildURL(visitorApi, params)

local requestObj = cc.XMLHttpRequest:new()
requestObj.responseType = cc.XMLHTTPREQUEST_RESPONSE_STRING
requestObj:open("GET", url)

dump(url, "GET")

-- 注册回调
requestObj:registerScriptHandler(handler(self, function (event)
if not background then
    LoadingWait:ends()
end

if (requestObj.status == -1) then
    ui.showFlashView{text = TR("请检查当前网络连接是否成功")}
elseif (requestObj.status == 503 or requestObj.status == 404) then
ui.showFlashView{text = TR("服务器维护（站点关闭")}
elseif (requestObj.status == 500) then
ui.showFlashView{text = TR("服务器维护中")}
elseif requestObj.status == 200 then
else
ui.showFlashView{text = string.format(TR("未知错误%s"), requestObj.status)}
end
-- 调用回调函数
cbResponse(requestObj, event)
end))

-- 发送
requestObj:send()
end

-- 获取设备标识
local function getDeviceTag()
local UUID = IPlatform:getInstance():getDeviceUUID() or ""
local IMEI = IPlatform:getInstance():getDeviceIMEI() or ""
local tempStr = UUID .. IMEI
return MD5.sumhexa(tempStr)
end

local LIFECYCLE_EVENTS = {
    applicationDidEnterBackground = true,
    applicationWillEnterForeground = true,
    KeyBack = true,
    closeTopLayerOrDestroyApp = true,
}

-- 接收第三方渠道登录的消息
MQHandlerHelper:getInstance():addEventHandler("LOGIN", function(loginInfo)
if type(loginInfo) == "string" and LIFECYCLE_EVENTS[loginInfo] then
    return
end
launchStepInfo(4, 1, "login end")
-- 登入游戏
local function do_login(info)
dump(info, "do_login")
game.replaceRootScene(require("Login.StartGameScene").new(info, true), "CCtransitionCrossFade", 0)
end

if partnerId and partnerId == 119 then
    -- 360 iOS特殊处理
    if not loginInfo or loginInfo == "" then
        -- 没有登录信息表示当前为游客登录
        local deviceID = getDeviceTag()
        do_login(json.encode({
        accessToken = deviceID,
        }))
    else -- loginInfo is not null
    -- 有登录信息表示当前为360用户登录，需要请求binding信息，然后使用服务器返回信息进行登录

    -- json decode
    local loginInfo = cjson.decode(loginInfo)

    -- 1.获取本地binding信息
    local bindinginfo = LocalData:getBindingInfo()
    if bindinginfo and bindinginfo.qid and bindinginfo.DeviceID then
        --[[
        -- 如果本地保存了binding信息，则使用绑定的DeviceID登录
        -- 为了避免这种情况发生：绑定请求时失败，但是玩家使用帐号登录，
        --                    如果这时使用qid登录，则相当于一个新帐号，应该用旧的DeviceID登录
        --]]
        if bindinginfo.qid == loginInfo.accessToken then
            -- 使用deviceID登录
            do_login(json.encode({
            accessToken = bindinginfo.DeviceID,
            }))
        end
    else
    -- 取出accessToken(其实是qid)
    local params = {
    Method = "GetVisitor",
    qid    = loginInfo.accessToken,
    }
    -- 发送请求
    send_get_request(params, function(requestObj, event)
    if requestObj.status == 200 then
        local response = cjson.decode(requestObj.response)
        dump(response, "getuser")
        if response.State == 0 then         -- State为0表示没有找到绑定信息
            -- 使用qid登录
            do_login(json.encode({
            accessToken = response["Result"]["QId"],  -- 注意qid大小写
            }))
        elseif response.State == 1 then     -- State为1表示有对应的绑定信息
        -- 使用deviceID登录
        do_login(json.encode({
        accessToken = response["Result"]["DeviceId"],
        }))
    else
    ui.showFlashView{text = TR("请求帐号数据失败,请重试;如多次出错请联系客服")}
end
end
end)
end
end
else -- partnerId ~= 119，直接登录
do_login(loginInfo)
end
end)

MQHandlerHelper:getInstance():addEventHandler("LOGOUT", function(ev)
if type(ev) == "string" and LIFECYCLE_EVENTS[ev] then
    return
end
-- 退出聊天功能
require("Chat.ChatMng")
if ServerInfo then
    ServerInfo:setLoginInfo()
    ServerInfo:setServerListInfo()
end
ChatMng:logout()
game.replaceRootScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0)
end)


if partnerId and partnerId == 119 then
    local function send_binding_info(info)
    info.Method = "Bind"
    send_get_request(info, function(requestObj, event)
    if requestObj.status == 200 then
        local response = cjson.decode(requestObj.response)
        if response.State == 1 then
            -- 绑定成功
            -- 清除binding信息
            dump("binding successed.")
            LocalData:setBindingInfo({})
        end
    end
end, true)
end

-- 获取缓存的binding信息并发送请求
local bindinginfo = LocalData:getBindingInfo()
if bindinginfo and bindinginfo.qid and bindinginfo.DeviceID then
    -- 发送binding请求
    send_binding_info(bindinginfo)
end

-- 注册BINDING请求回调
MQHandlerHelper:getInstance():addEventHandler("BINDING", function(info)
if type(info) == "string" and LIFECYCLE_EVENTS[info] then
    return
end
local info = cjson.decode(info)
-- 360iOS请求绑定
local deviceID = getDeviceTag()
local bindinginfo = {
qid      = info.accessToken,
DeviceID = deviceID,
}

dump(bindinginfo, "save binding info")
-- 暂存binding信息
LocalData:setBindingInfo(bindinginfo)
-- 发送binding请求
send_binding_info(bindinginfo)
end)
end

-- 进入游戏的时候播放登陆页面的背景音乐
playGameBackgroundMusic("music_login.mp3")
launchStepInfo(3, 0, "game")

-- 启动LOG -> Luôn kiểm tra cập nhật & tải toàn bộ tài nguyên (BootLoadingScene) TRƯỚC khi mở đăng nhập
local thirdLogo1 = IPlatform:getInstance():getConfigItem("ThirdLogo1")
local thirdLogo2 = IPlatform:getInstance():getConfigItem("ThirdLogo2")
if thirdLogo1 and cc.FileUtils:getInstance():isFileExist(thirdLogo1) then
    game.replaceScene(require("Login.GameBootScene").new(thirdLogo1, thirdLogo2), "CCtransitionCrossFade", 0)
else
    game.replaceScene(require("Login.BootLoadingScene").new(), "CCtransitionCrossFade", 0)
end
end

function game:applicationDidEnterBackground()
    local scene = cc.Director:getInstance():getRunningScene()
    if scene and scene.name ~= "BootLoadingScene" then
        if scene.onExitTransitionStart then
            scene:onExitTransitionStart()
        end
        if scene.onExit then
            scene:onExit()
        end
    end
end

function game:applicationWillEnterForeground()
    --  刷新当前页面
    local function refreshCurrScene()
    local scene = cc.Director:getInstance():getRunningScene()
    if scene and scene.name ~= "BootLoadingScene" then
        if scene.onEnter then
            scene:onEnter()
        end
        if scene.onEnterTransitionFinish then
            scene:onEnterTransitionFinish()
        end

        -- 刷新页面Title上的属性
        for index, child in pairs(scene:getChildren()) do
            if child.refreshPlayerAttrs then
                child:refreshPlayerAttrs()
            end
        end
    end
end

require("Data.NetworkResData")
local playerInfo = NetworkResData:getPlayerInfo()
if not playerInfo or not playerInfo.PlayerId or playerInfo.PlayerId == "" then
    local tempScheduler = cc.Director:getInstance():getScheduler()
    local tempHandle
    tempHandle = tempScheduler:scheduleScriptFunc(function()
    tempScheduler:unscheduleScriptEntry(tempHandle)
    refreshCurrScene()
end, 0.2, false)

return
end

-- 同步服务器数据
SyncAvatarInfoRequest(refreshCurrScene)
end

function game.replaceScene(newScene, action, time)
    display.replaceScene(newScene, action, time)
end

-- 把某scene作为rootScene，其他的scene都销毁掉
function game.replaceRootScene(newScene, action, time)
    cc.Director:getInstance():popToRootScene()
    display.replaceScene(newScene, action, time)
end

return game
