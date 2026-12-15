--[[
文件名：GameLoginScene.lua
描述：游戏登陆Scene
创建人：shuaixitao
创建时间：2014.04.01
-- ]]

require("Common.LoadingWait")
require("Network.HttpClient")
local scheduler = cc.Director:getInstance():getScheduler()

local autoLoginSchedule = nil -- 延迟自动登陆的计时器

local GameLoginScene = class("GameLoginScene", function()
return ui.newScene()
end)

function GameLoginScene:ctor()
    if type(ResetHttpAuthSession) == "function" then
        pcall(ResetHttpAuthSession)
    elseif type(__host_clear_auth_session) == "function" then
        pcall(__host_clear_auth_session)
    end
    NetworkResData:clearPlayerCacheInfo()  -- 这样做的目的是考虑重新登录的情况
    NetworkResData:setUserLoginInfo(nil)
    if LocalData and type(LocalData.saveLoginInfo) == "function" then
        LocalData:saveLoginInfo(nil)
    end

    local channel = IPlatform:getInstance():getConfigItem("Channel")
    self.mIsMqkk = (not channel or channel == "" or string.lower(channel) == "mqkk")
    -- 开始页面的背景和特效，整理到了StartPageBgLayer中，因为预加载页面也需要相同的效果
    local tempLayer = require("Common.StartPageBgLayer").new()
    self:addChild(tempLayer)
    if type(self.registerScriptHandler) == "function" then
        self:registerScriptHandler(function(event)
            if event == "exit" or event == "cleanup" then
                if autoLoginSchedule then
                    scheduler:unscheduleScriptEntry(autoLoginSchedule)
                    autoLoginSchedule = nil
                end
            end
        end)
    end
    --
    --    local debugModel = tonumber(IPlatform:getInstance():getConfigItem("Debug"))
    --    if debugModel > 0 and CCApplication:getInstance():getTargetPlatform() ~= kTargetAndroid then
    --        self:createDebugUi()
    --    end
    --]]
    if not self.mIsMqkk then
        print("onEnter thrid platform")
        self:createThirdPlatformUI()
        return
    end

    local debugModel = tonumber(IPlatform:getInstance():getConfigItem("Debug")) or 0
    if debugModel > 0 then
        self:createDebugUi()
    end
    self:createMqkkUI()
end

function GameLoginScene:onEnterTransitionFinish()
    IPlatform:getInstance():onEnter()

    -- 對 0.6 版本的玩家提示需要強制更新版本
    local tempVersion = IPlatform:getInstance():getConfigItem("ClientVersion")
    if tempVersion == "0.6" then
        local errorMsgLayer = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "",
        title = TR("提示"),
        content = TR("您的客户端需要升级，是否前往下载？"),
        leftBtnTitle = TR("退出"),
        rightBtnTitle = TR("确定"),
        rightBtnCallback = function()
        local args = {"https://play.google.com/store/apps/details?id=com.infinite.inuyasha&hl=zh-TW"}
        local sigs = "(Ljava/lang/String;)V"
        local luaj = require "cocos.cocos2d.luaj"
        local className = "com/moqikaka/sdk/MQHelper"
        local ok,ret  = luaj.callStaticMethod(className,"JniOpenUrl",args,sigs)
        if not ok then
            dump(ret, "luaj error:")
        else
        dump(ret, "The ret is:")
    end
    --                IPlatform:getInstance():openUrl("https://play.google.com/store/apps/details?id=com.infinite.inuyasha&hl=zh-TW")
end,
leftBtnCallback = function(parent)
--parent:removeFromParent()
--closeTopLayer()
cc.Director:getInstance():endToLua()
end
})
self:addChild(errorMsgLayer, 512)
return
end

-- 判断是否需要解压分包
local fileUtils = cc.FileUtils:getInstance()
local obbFilePath = IPlatform:getInstance():getConfigItem("ObbMain") -- fileUtils:getWritablePath() .. "Download/res.zip"  --
if fileUtils:isFileExist(obbFilePath) then  --
    local downloadPath = fileUtils:getWritablePath() .. "Download/"
    if not fileUtils:isDirectoryExist(downloadPath) then
        fileUtils:createDirectory(downloadPath)
    end
    if not fileUtils:isFileExist(downloadPath .. "obbhaveUnzip") then  -- 需要重新解压obb包
        self:unzipObbFile(obbFilePath, downloadPath)
        return
    end
end
self:autoLogin()
end

function GameLoginScene:unzipObbFile(obbFilePath, destPath)
    local tempLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 168))
    self:addChild(tempLayer, 1024)

    -- 等待的特效
    local tempEffect = ui.newEffect({
    parent = tempLayer,
    effectName = "effect_ui_loading",
    position = cc.p(display.cx, 300 * Adapter.AutoScaleY),
    loop = true,
    scale = Adapter.MinScale,
    endRelease = false,
    })

    -- 提示信息
    local hintLabel = ui.newLabel({
    text = TR("正在加载资源，此过程不需要流量"),                          -- 显示的内容
    font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
    size = 26 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
    color = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
    needShadow = true,
    align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
    x = display.cx,             -- x坐标，默认为0
    y = 200 * Adapter.AutoScaleX,           -- y坐标，默认为0
    })
    tempLayer:addChild(hintLabel)

    --进度条
    local tempProgBar = require("Common.ProgressBar").new({
    barImage = "dl_18.png",
    bgImage = "dl_19.png",
    currValue = 0,
    maxValue=  100,
    barType = ProgressBarType.eHorizontal,
    color = ColorList.ccWhite,
    needLabel = true
    })
    tempProgBar:setPosition(cc.p(display.cx, 150 * Adapter.AutoScaleX))
    tempProgBar:setScale(Adapter.MinScale)
    tempLayer:addChild(tempProgBar)

    -- 处理触摸事件
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function(touch, event)
    return true
end, cc.Handler.EVENT_TOUCH_BEGAN)
local eventDispatcher = self:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, tempLayer)

local upzipObj
local function unzipListener(type ,value, count)
dump({type, value}, "unzipListener  type, value:")
if type == "unzipSuccess" then  -- 解压成功
    LocalData:saveDataToFile("Download/obbhaveUnzip", {})  -- 写入解压成功标记文件
    tempLayer:removeFromParent()

    self:autoLogin()
elseif type == "unzipFailed" then -- 解压失败
tempLayer:removeFromParent()
-- Todo
elseif type == "unzip" then
tempProgBar:setCurrValue(value)
end
end

upzipObj = UnzipFile:new(unzipListener)
upzipObj:unzip(obbFilePath, destPath)
tempLayer:addChild(upzipObj)
end

function GameLoginScene:autoLogin()
    if not autoLoginSchedule and not self.mIsMqkk and LocalData:isAutoLogin() then
        print("wait 4s to auto login...")
        LoadingWait:begin(self)
        autoLoginSchedule = scheduler:scheduleScriptFunc(function()
        if autoLoginSchedule then
            scheduler:unscheduleScriptEntry(autoLoginSchedule)
            autoLoginSchedule = nil
        end

        print("auto login beg")
        launchStepInfo(4, 0, "login beg")
        IPlatform:getInstance():login()
        print("auto login end")
        LocalData:setAutoLogined()

        LoadingWait:ends()
    end, 2.0, false)
end
end

function GameLoginScene:createMqkkUI()
    print("current channel is mqkk")
    self.mPasswardChange = false
    self.mLoginInfo = LocalData:getLoginAccount() or {}

    -- Giao diện khung đăng nhập dạng popup nhỏ gọn giống Cài Đặt (c_43.png) & Đăng Ký
    local loginPanel = require("Common.ModalColorLayer").new({
    color4B = cc.c4b(0, 0, 0, 120),
    title = "Đăng Nhập",
    bgImage = "c_43.png",
    closeBtnImage = "",
    })
    self:addChild(loginPanel)
    self.mLoginPanel = loginPanel

    local panel = loginPanel.mBgSprite
    local w, h = loginPanel.mBgSize.width, loginPanel.mBgSize.height
    local isWebHost = (type(__host_get_platform_name) == "function") and (__host_get_platform_name() == "Web")
    if isWebHost then
        -- Dịch khung Đăng Nhập sang bên trái để đặt 3 khung tải iOS / Android APK / Windows ở bên phải
        panel:setPosition(cc.p(display.cx - 175 * Adapter.MinScale, display.cy))
    else
        panel:setPosition(cc.p(display.cx, display.cy))
    end

    local lblAccountTitle = ui.newLabel({
    text = TR("账号:"),
    size = 24,
    color = ColorList.ccBlack,
    })
    lblAccountTitle:setAnchorPoint(cc.p(0, 0.5))
    lblAccountTitle:setPosition(cc.p(w * 0.13, h * 0.66))
    panel:addChild(lblAccountTitle)

    local function onNameEditBoxTextEventHandle(event, pSender)
    if event == "began" then
        self.mPswEditBox:setText("")
        self.mPasswardChange = true
    end
end
local function pswEditBoxTextEventHandle(event,pSender)
if event == "began" or event == "changed" or event == "ended" or event == "return" then
    self.mPasswardChange = true
end
end
--Account Name textField
self.mEmailEditBox = ui.newEditBox({
image = "c_71.png",
size = cc.size(295, 50),
fontColor = ColorList.ccBlack,
})
self.mEmailEditBox:setPosition(cc.p(w * 0.60, h * 0.66))
self.mEmailEditBox:setPlaceHolder(TR("请输入邮件地址"))
self.mEmailEditBox:registerScriptEditBoxHandler(onNameEditBoxTextEventHandle)
panel:addChild(self.mEmailEditBox)

local lblPswTitle = ui.newLabel({
text = TR("密码:"),
size = 24,
color = ColorList.ccBlack,
})
lblPswTitle:setAnchorPoint(cc.p(0, 0.5))
lblPswTitle:setPosition(cc.p(w * 0.13, h * 0.52))
panel:addChild(lblPswTitle)

self.mPswEditBox = ui.newEditBox({
image = "c_71.png",
size = cc.size(295, 50),
x = w * 0.60,
y = h * 0.52,
fontColor = ColorList.ccBlack,
})
self.mPswEditBox:setInputFlag(0)
panel:addChild(self.mPswEditBox)
self.mPswEditBox:registerScriptEditBoxHandler(pswEditBoxTextEventHandle)
if self.mLoginInfo then
    self.mEmailEditBox:setText(self.mLoginInfo.account)
    self.mPswEditBox:setText(self.mLoginInfo.verify)
end

-- 登 录
self.mButtonLogin = ui.newButton({
normalImage = "c_7.png",
text = TR("登录"),
fontSize = 24,
size = cc.size(140, 60),
position = cc.p(w * 0.66, h * 0.25),
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local function cleanField(s)
    s = tostring(s or ""):gsub("%z", ""):gsub("\194\160", " "):gsub("\226\128\139", ""):gsub("\239\187\191", "")
    return string.trim(s)
end
local emailTxt = cleanField(self.mEmailEditBox:getText())
local pswTxt = cleanField(self.mPswEditBox:getText())
if not matchEmailAddress(emailTxt) then
    ui.showFlashView({parent = self, image = nil, text = TR("账号输入有误！")})
    return
end
if not matchValidedString(pswTxt) then
    ui.showFlashView({parent = self, image = nil, text = TR("密码输入错误！")})
    return
end
local loginInfo = {}
loginInfo.account = emailTxt
if self.mLoginInfo and IsValueExist(self.mLoginInfo.verify) and self.mPasswardChange == false and pswTxt == self.mLoginInfo.verify then
    loginInfo.verify = self.mLoginInfo.verify
else
    loginInfo.verify = MD5.sumhexa(pswTxt)
end

if self.mPidEditBox and self.mPidEditBox:getText() ~= "" then
    IPlatform:getInstance():setConfigItems("PartnerID=" .. self.mPidEditBox:getText())
    IPlatform:getInstance():setConfigItems("LoginKey=" .. "1d7f0abf-7822-4c68-a18a-48522680cfdf")
end

self:requestAccountLogin(loginInfo)
end,
})
panel:addChild(self.mButtonLogin)

-- 注册账号
self.mButtonRegister = ui.newButton({
normalImage = "c_7.png",
text = TR("注册"),
fontSize = 23,
position = cc.p(w * 0.34, h * 0.25),
size = cc.size(140, 60),
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
self:addChild(require("Login.RegisterLayer").new(handler(self, self.onRegister)))
end,
})
panel:addChild(self.mButtonRegister)

-- 找回密码
self.mBtnRetrievePsw = ui.newButton({
normalImage = "dl_32.png",
position = cc.p(w * 0.72, h * 0.40),
clickAction = function()
self:addChild(require("Login.RetrievePasswordLayer").new())
end,
})
self.mBtnRetrievePsw:setScale(0.88)
panel:addChild(self.mBtnRetrievePsw)

-- 3 khung Cài Đặt / Tải Game (iOS, Android APK, Windows EXE) nằm cùng lớp (loginPanel) bên phải khung Đăng Nhập
if isWebHost then
local function createInstallCard(posY, titleText, descText, btnText, platformKey)
    local cardW, cardH = 315, 156
    local card = ccui.Scale9Sprite:create(cc.rect(50, 95, 5, 5), "c_43.png")
    card:setContentSize(cc.size(cardW, cardH))
    card:setPosition(cc.p(display.cx + 260 * Adapter.MinScale, posY))
    card:setScale(Adapter.MinScale)
    loginPanel:addChild(card)

    local lblTitle = ui.newLabel({
    text = titleText,
    size = 21,
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    outlineSize = 2,
    })
    lblTitle:setPosition(cc.p(cardW * 0.5, cardH - 22))
    card:addChild(lblTitle)

    local lblDesc = ui.newLabel({
    text = descText,
    size = 16,
    color = ColorList.ccBlack,
    align = ui.TEXT_ALIGN_CENTER,
    dimensions = cc.size(cardW - 38, 0),
    })
    lblDesc:setPosition(cc.p(cardW * 0.5, cardH * 0.54))
    card:addChild(lblDesc)

    local btnInstall = ui.newButton({
    normalImage = "c_7.png",
    text = btnText,
    fontSize = 18,
    size = cc.size(204, 46),
    position = cc.p(cardW * 0.5, 36),
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    clickAction = function()
    if __host_trigger_pwa_install then
        pcall(__host_trigger_pwa_install, platformKey)
    end
end,
})
card:addChild(btnInstall)
return card
end

self.mIosInstallCard = createInstallCard(
display.cy + 170 * Adapter.MinScale,
"Cài Đặt iOS",
"Tạo icon & chơi full\nmàn hình iPhone/iPad",
"Cài đặt iOS",
"ios"
)
self.mAndroidInstallCard = createInstallCard(
display.cy,
"Tải APK Android",
"Bản Android mới nhất\n~233 MB • Tải trực tiếp",
"Tải APK Android",
"android_apk"
)
self.mWindowsInstallCard = createInstallCard(
display.cy - 170 * Adapter.MinScale,
"Tải Game Windows",
"Bản Windows mới nhất\n~217 MB • Tải trực tiếp",
"Tải bản Windows",
"windows"
)
end
end

function GameLoginScene:createThirdPlatformUI()
    -- 登 录
    self.mButtonLogin = ui.newButton({
    normalImage = "c_7.png",
    text = TR("登录"),
    fontSize = 24,
    position = Adapter.AutoPos(568, 110),
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    clickAction = function()
    IPlatform:getInstance():login()
end,
})
self.mButtonLogin:setScale(Adapter.MinScale)
self:addChild(self.mButtonLogin)
end

-- 创建Debug版选择服务器地址和版本号的界面
function GameLoginScene:createDebugUi()
    local debugManageCenter = string.format("%sAPI/ServerList_Client.ashx", "http://loginsvrtest.ynqyc.moqikaka.com/")
    local releaseManageCenter = string.format("%sAPI/ServerList_Client.ashx", "http://loginsvr.ynqyc.moqikaka.com/")

    local lblVersion = ui.newLabel({
    text = TR("版本号:"),
    size = 18,
    x = Adapter.AutoPosX(50),
    y = Adapter.AutoPosY(100),
    color = ColorList.ccWhite,
    needShadow = true,
    shadowColor = ColorList.ccBlack
    })
    lblVersion:setScale(Adapter.MinScale)
    self:addChild(lblVersion)

    local function editBoxEventHandle(event, pSender)
    if event == "changed" then
        local version = self.mVersionEditBox:getText()
        if string.match(version, "^%d+$") then
            print(version)
            if version ~= "" then
                LocalData:saveDebugVersion(version)
            end
        else
        ui.showFlashView({parent = self, image = nil, text = "Số phiên bản chỉ được chứa chữ số"})
    end
end
end


local editBg = ccui.Scale9Sprite:create("c_84.png")
editBg:setContentSize(cc.size(291, 53))
editBg:setPosition(cc.p(160,400))
self:addChild(editBg)

self.mFindFriendEditBox = ui.newEditBox({
image = "null.png",
size  = cc.size(270, 40),
x     = 291/2,
y     = 53/2,
})
self.mFindFriendEditBox:setFontColor(ColorList.ccBlack)
self.mFindFriendEditBox:setPlaceHolder(TR("玩家名称"))
editBg:addChild(self.mFindFriendEditBox)


local editBg = ccui.Scale9Sprite:create("c_84.png")
editBg:setContentSize(cc.size(291, 53))
editBg:setPosition(cc.p(160,340))
self:addChild(editBg)

self.mUserEditBox = ui.newEditBox({
image = "null.png",
size  = cc.size(270, 40),
x     = 291/2,
y     = 53/2,
})
self.mUserEditBox:setFontColor(ColorList.ccBlack)
self.mUserEditBox:setPlaceHolder(TR("userId"))
editBg:addChild(self.mUserEditBox)


local editBg = ccui.Scale9Sprite:create("c_84.png")
editBg:setContentSize(cc.size(291, 53))
editBg:setPosition(cc.p(160,280))
self:addChild(editBg)

self.mPidEditBox = ui.newEditBox({
image = "null.png",
size  = cc.size(270, 40),
x     = 291/2,
y     = 53/2,
})
self.mPidEditBox:setFontColor(ColorList.ccBlack)
self.mPidEditBox:setPlaceHolder(TR("pid"))
editBg:addChild(self.mPidEditBox)



self.mVersionEditBox = ui.newEditBox({
image = "c_84.png",
size = Adapter.AutoSize(145, 45),
fontColor = ColorList.ccBlack,
})
local ver = IPlatform:getInstance():getConfigItem("Version")
self.mVersionEditBox:setText(ver)
LocalData:saveDebugVersion(ver)
self.mVersionEditBox:setPosition(Adapter.AutoPos(160, 100))
self.mVersionEditBox:setScale(Adapter.MinScale)
self.mVersionEditBox:setPlaceHolder(TR("版本号"))
self.mVersionEditBox:registerScriptEditBoxHandler(editBoxEventHandle)
self:addChild(self.mVersionEditBox)



self.mBtnTestManageCenter = ui.newButton({
normalImage = "c_7.png",
lightedImage = "c_151.png",
text = TR("测试服"),
fontSize = 22,
size = Adapter.AutoSize(145, 45),
position = Adapter.AutoPos(160, 220),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
LocalData:saveManageCenter(debugManageCenter)
self.mBtnTestManageCenter:setHighlighted(true)
if self.mBtnManageCenter then
    self.mBtnManageCenter:setHighlighted(false)
end
end,
})
self.mBtnTestManageCenter:setHighlighted(true)
self.mBtnTestManageCenter:setScale(Adapter.MinScale)
self:addChild(self.mBtnTestManageCenter)

self.mBtnManageCenter = ui.newButton({
normalImage = "c_7.png",
lightedImage = "c_151.png",
text = TR("正式服"),
fontSize = 22,
size = Adapter.AutoSize(145, 45),
position = Adapter.AutoPos(160, 160),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
LocalData:saveManageCenter(releaseManageCenter)
self.mBtnManageCenter:setHighlighted(true)
if self.mBtnTestManageCenter then
    self.mBtnTestManageCenter:setHighlighted(false)
end
end,
})
self.mBtnManageCenter:setScale(Adapter.MinScale)
self:addChild(self.mBtnManageCenter)
-- 默认地址
local manageCenter = IPlatform:getInstance():getConfigItem("ManageCenter")
LocalData:saveManageCenter(manageCenter)

if manageCenter == debugManageCenter then
    self.mBtnTestManageCenter:setHighlighted(true)
    self.mBtnManageCenter:setHighlighted(false)
elseif manageCenter == releaseManageCenter then
self.mBtnTestManageCenter:setHighlighted(false)
self.mBtnManageCenter:setHighlighted(true)
end
end

--- 游戏账号登录
function GameLoginScene:requestAccountLogin(loginInfo)
    local manage = require("Login.AccountManage")
    LoadingWait:begin(self)
    self.mLoginInfo = loginInfo
    manage:requestLogin(handler(self, self.onResponseAccountLogin), loginInfo.account, loginInfo.verify, true)
end

function GameLoginScene:onResponseAccountLogin(response)
    LoadingWait:ends()
    if response.State == 1 then
        if response.Result and response.Result.UserID and IsValueExist(response.Result.UserID) then
            local tok = (response.Result.Token and IsValueExist(response.Result.Token)) and response.Result.Token
                or (response.Result.Session and IsValueExist(response.Result.Session)) and response.Result.Session
                or response.Result.UserID
            local pid = tostring(response.Result.PartnerId or "1")
            -- 保存账号信息
            LocalData:saveLoginAccount(self.mLoginInfo)
            -- 保存登录Token (handoff_token) thay vì bare UserID để lần sau vào không bị -1101
            LocalData:saveLoginInfo(tok)
            NetworkResData:setUserLoginInfo({
                UserID = response.Result.UserID,
                LoginInfo = tok,
                PartnerId = pid,
            })

            if self.mFindFriendEditBox and self.mFindFriendEditBox:getText() ~= "" then
                local name = self.mFindFriendEditBox:getText()
                local debugPid = self.mPidEditBox:getText()
                local debugUserId = self.mUserEditBox:getText()
                game.replaceScene(require("Login.StartGameScene").new(response.Result.UserID, nil, name, debugPid, debugUserId), "CCtransitionCrossFade", 0)
            else
            game.replaceScene(require("Login.StartGameScene").new(response.Result.UserID), "CCtransitionCrossFade", 0)
        end
    end
    return
end
if response.State == -9999 then
    self.errMsgBox = require("Common.MessageBoxLayer").new({
    bgImage = "c_43.png",
    closeBtnImage = "",
    title = TR("网络错误"),
    content = response.Message,
    leftBtnTitle = TR("退出"),
    rightBtnTitle = TR("确定"),
    rightBtnCallback = function()
    self.errMsgBox:removeFromParent()
end,
leftBtnCallback = function(parent)
--parent:removeFromParent()
--closeTopLayer()
cc.Director:getInstance():endToLua()
end
})
self:addChild(self.errMsgBox)
end
end

function GameLoginScene:onRegister(userId)
    if userId and IsValueExist(userId) then
        local uInfo = NetworkResData and NetworkResData.getUserLoginInfo and NetworkResData:getUserLoginInfo()
        local tok = (uInfo and uInfo.LoginInfo and uInfo.LoginInfo ~= "") and uInfo.LoginInfo or userId
        LocalData:saveLoginInfo(tok)
        game.replaceScene(require("Login.StartGameScene").new(userId), "CCtransitionCrossFade", 0)
    end
end

return GameLoginScene
