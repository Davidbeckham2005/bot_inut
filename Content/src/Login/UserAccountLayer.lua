--[[
文件名：UserAccountLayer.lua
描述：用户账号管理页面
创建人：shuaixitao
创建时间：2015.03.07
--]]

local UserAccountLayer = class("UserAccountLayer", function()
local layer =  CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "dl_52.png",
title = "dl_54.png",
titlePos = cc.p(100, 540),
useBgAsParent = true,
closeBtnImage = "",
}))

local function onNodeEvent(event)
if "enter" == event then
    if layer.onEnter then
        layer:onEnter()
    end
elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
layer:onEnterTransitionFinish()
elseif "exit" == event then
if layer.onExit then
    layer:onExit()
end
end
end
layer:registerScriptHandler(onNodeEvent)

return layer
end)

function UserAccountLayer:ctor(callback)
    self.mDeviceUUID = IPlatform:getInstance():getDeviceUUID()
    print("Current Device UUID:", self.mDeviceUUID)
    self.mCallBack = callback
    self.mAccountList = LocalData:getAccountList() or {}
    self.mCurrentAccount = LocalData:getCurrentAccount()
    self.mOnCallback = callback
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mParentSpirte = self.mBgSprite

    local lblDesc = ui.newLabel({
    text = TR("在摩奇卡卡注册的通行证适用于摩奇卡卡所有游戏"),
    size = 18,
    x = 227,
    y = 25,
    color = cc.c3b(0x98, 0x00, 0x00)--ColorList.ccGold,
    })
    self.mParentSpirte:addChild(lblDesc)
end

function UserAccountLayer:onEnterTransitionFinish()
    LoadingWait:begin(self)
    local manage = require("Login.AccountManageEx")
    -- 查询该设备是否已经有快速登录的账号
    manage:requestDefaultAccount(function(response)
    LoadingWait:ends()
    if self.mCurrentAccount then
        if self.mCurrentAccount.type == 0 then
            self:defalutLoginLayer(self.mCurrentAccount.name)
        else
        self:oldPlayerLayer(self.mCurrentAccount)
    end
    if response.State == 1 then
        self.mDefaultAccount = response.Result.Id or ""
    end
    return
end
if response.State == 1 then
    if response.Result.Type == 0 then
        self:defalutLoginLayer(response.Result.Id)
    else
    self:oldPlayerLayer({name = response.Result.Id, verify = ""})
end
elseif response.State == -1110009 then
self:newPlayerLayer()
end
end, self.mDeviceUUID)
end

-- 使用默认账号登录的用户页面
function UserAccountLayer:defalutLoginLayer(accountName)
    self.mDefaultLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mDefaultLayer)

    local headIcon = cc.Sprite:create("dl_50.png")
    headIcon:setPosition(55, 450)
    self.mDefaultLayer:addChild(headIcon)

    local lblDefaultAccount = ui.newLabel({
    text = accountName,
    size = 32,
    x = 265,
    y = 445,
    color = ColorList.ccBlack,
    dimensions = cc.size(353, 46)
    })
    self.mDefaultLayer:addChild(lblDefaultAccount)
    self.mListViewVisbel = false

    local btnMoreAccount = ui.newButton({
    normalImage = "dl_51.png",
    position = cc.p(400, 448),
    clickAction = function()
    if self.mListViewVisbel then
        self:closeAccountHistList(self.mDefaultLayer)
    else
    self:openAccountHistList(self.mDefaultLayer)
end
self.mListViewVisbel = not self.mListViewVisbel
end,
})
self.mDefaultLayer:addChild(btnMoreAccount)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mDefaultLayer:addChild(divider)

-- 登 录
self.mButtonLogin = ui.newButton({
normalImage = "dl_47.png",
text = TR("登录"),
fontSize = 32,
position = cc.p(457/2, 355),
--size = cc.size(154, 60),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
-- 直接使用UUID进行登陆
self:requestSpeedLogin(self.mDeviceUUID)
end,
})
self.mDefaultLayer:addChild(self.mButtonLogin)

self.mButtonRegister = ui.newButton({
normalImage = "dl_46.png",
text = TR("注册"),
fontSize = 32,
position = cc.p(457/2, 260),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
-- 进入注册页面
self.mParentSpirte:removeChild(self.mDefaultLayer)
self:loadRegisterLayer(3)
end,
})
self.mDefaultLayer:addChild(self.mButtonRegister)

self.mBtnBindAccount = ui.newButton({
normalImage = "dl_45.png",
text = TR("绑定账号"),
fontSize = 32,
position = cc.p(457/2, 165),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
self.mParentSpirte:removeChild(self.mDefaultLayer)
self:loadBindLayer()
end,
})
self.mDefaultLayer:addChild(self.mBtnBindAccount)

-- 忘记密码
self.mBtnLostPswd = ui.newButton({
normalImage = "dl_44.png",
position = cc.p(370, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mDefaultLayer)
self:loadForgetPswdLayer(3)
end
})
self.mDefaultLayer:addChild(self.mBtnLostPswd)

-- 修改密码
self.mBtnAlterPswd = ui.newButton({
normalImage = "dl_58.png",
position = cc.p(80, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mDefaultLayer)
self:loadAlertPswdLayer(3)
end
})
self.mDefaultLayer:addChild(self.mBtnAlterPswd)
end

-- 已有账号的登录页面
function UserAccountLayer:oldPlayerLayer(selAccount)
    print("UserAccountLayer:oldPlayerLayer")
    self.mOldPlayerLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mOldPlayerLayer)
    self.mPasswardChange = false

    local function onNameEditBoxEventHandle(event, pSender)
    if event == "began" or event == "changed" then
        self.mUserPswdEditBox:setText("")
    end
end

local function onPasswordEditBoxEventHandle(event,pSender)
if event == "began" or event == "changed" then
    self.mPasswardChange = true
end
end
--- 账号
local headIcon = cc.Sprite:create("dl_36.png")
headIcon:setPosition(55, 450)
self.mOldPlayerLayer:addChild(headIcon)

self.mUserNameEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(285, 46),
x = 230,
y = 445,
fontColor = ColorList.ccBlack,
})
self.mUserNameEditBox:setPlaceHolder(TR("账号"))
self.mUserNameEditBox:registerScriptEditBoxHandler(onNameEditBoxEventHandle)
self.mOldPlayerLayer:addChild(self.mUserNameEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mOldPlayerLayer:addChild(divider)

-- 密码
local lockerIcon = cc.Sprite:create("dl_39.png")
lockerIcon:setPosition(55, 360)
self.mOldPlayerLayer:addChild(lockerIcon)

self.mUserPswdEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 350,
fontColor = ColorList.ccBlack,
})
self.mUserPswdEditBox:setPlaceHolder(TR("密码"))
self.mUserPswdEditBox:setInputFlag(0)
self.mUserPswdEditBox:registerScriptEditBoxHandler(onPasswordEditBoxEventHandle)
self.mOldPlayerLayer:addChild(self.mUserPswdEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 330)
self.mOldPlayerLayer:addChild(divider)

self.mListViewVisbel = false

local btnMoreAccount = ui.newButton({
normalImage = "dl_51.png",
position = cc.p(400, 448),
clickAction = function()
if self.mListViewVisbel then
    self:closeAccountHistList(self.mOldPlayerLayer)
else
self:openAccountHistList(self.mOldPlayerLayer)
end
self.mListViewVisbel = not self.mListViewVisbel
end,
})
self.mOldPlayerLayer:addChild(btnMoreAccount)

if selAccount then
    self.mUserNameEditBox:setText(selAccount.name)
    self.mUserPswdEditBox:setText(selAccount.verify)
else
end
--[[
if self.mCurrentAccount and self.mCurrentAccount.type ~= 0 then
    self.mUserNameEditBox:setText(self.mCurrentAccount.name)
    self.mUserPswdEditBox:setText(self.mCurrentAccount.verify)
else
if bindAccount then
    self.mUserNameEditBox:setText(bindAccount)
    self.mUserPswdEditBox:setText("")
end
end
--]]
-- 登 录
self.mButtonLogin = ui.newButton({
normalImage = "dl_47.png",
text = TR("登录"),
fontSize = 32,
position = cc.p(457/2, 285),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
if not matchValidedString(self.mUserPswdEditBox:getText()) then
    ui.showFlashView({parent = self, image = nil, text = TR("密码输入错误！")})
    return
end
local userInfo = {}
-- 非默认账号
userInfo.type = 1
if self.mCurrentAccount and not self.mPasswardChange then
    userInfo = self.mCurrentAccount
else
userInfo.name = self.mUserNameEditBox:getText()
userInfo.verify = MD5.sumhexa(self.mUserPswdEditBox:getText())
end
self:requestLogin(userInfo)
end,
})
self.mOldPlayerLayer:addChild(self.mButtonLogin)

self.mButtonRegister = ui.newButton({
normalImage = "dl_46.png",
text = TR("注册"),
fontSize = 32,
position = cc.p(457/2, 205),
--size = cc.size(154, 60),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
-- 进入注册页面
self.mParentSpirte:removeChild(self.mOldPlayerLayer)
self:loadRegisterLayer(2)
end,
})
self.mOldPlayerLayer:addChild(self.mButtonRegister)

self.mBtnBindEmail = ui.newButton({
normalImage = "dl_45.png",
text = TR("邮箱绑定"),
fontSize = 32,
position = cc.p(457/2, 125),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
-- 进入注册页面
self.mParentSpirte:removeChild(self.mOldPlayerLayer)
self:bindEmailLayer()
end
})
self.mOldPlayerLayer:addChild(self.mBtnBindEmail)

-- 忘记密码
self.mBtnLostPswd = ui.newButton({
normalImage = "dl_44.png",
position = cc.p(370, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mOldPlayerLayer)
self:loadForgetPswdLayer(2)
end
})
self.mOldPlayerLayer:addChild(self.mBtnLostPswd)

-- 修改密码
self.mBtnAlterPswd = ui.newButton({
normalImage = "dl_58.png",
position = cc.p(80, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mOldPlayerLayer)
self:loadAlertPswdLayer(2)
end
})
self.mOldPlayerLayer:addChild(self.mBtnAlterPswd)
end

-- 新用户登录页面
function UserAccountLayer:newPlayerLayer()
    self.mNewPlayerLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mNewPlayerLayer)

    --- 账号
    local headIcon = cc.Sprite:create("dl_36.png")
    headIcon:setPosition(55, 450)
    self.mNewPlayerLayer:addChild(headIcon)

    self.mUserNameEditBox = ui.newEditBox({
    image = "dl_59.png",
    size = cc.size(353, 46),
    x = 265,
    y = 445,
    fontColor = ColorList.ccBlack,
    })
    self.mUserNameEditBox:setPlaceHolder(TR("账号"))
    self.mNewPlayerLayer:addChild(self.mUserNameEditBox)

    local divider = cc.Sprite:create("dl_55.png")
    divider:setPosition(457/2, 420)
    self.mNewPlayerLayer:addChild(divider)

    -- 密码
    local lockerIcon = cc.Sprite:create("dl_39.png")
    lockerIcon:setPosition(55, 360)
    self.mNewPlayerLayer:addChild(lockerIcon)

    self.mUserPswdEditBox = ui.newEditBox({
    image = "dl_59.png",
    size = cc.size(353, 46),
    x = 265,
    y = 350,
    fontColor = ColorList.ccBlack,
    })
    self.mUserPswdEditBox:setPlaceHolder(TR("密码"))
    self.mUserPswdEditBox:setInputFlag(0)
    self.mNewPlayerLayer:addChild(self.mUserPswdEditBox)

    local divider = cc.Sprite:create("dl_55.png")
    divider:setPosition(457/2, 330)
    self.mNewPlayerLayer:addChild(divider)

    self.mButtonRegister = ui.newButton({
    normalImage = "dl_48.png",
    text = TR("注册"),
    fontSize = 32,
    position = cc.p(120, 260),
    --size = cc.size(154, 60),
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    clickAction = function()
    -- 进入注册页面
    self.mParentSpirte:removeChild(self.mNewPlayerLayer)
    self:loadRegisterLayer(1)
end,
})
self.mNewPlayerLayer:addChild(self.mButtonRegister)

-- 登 录
self.mButtonLogin = ui.newButton({
normalImage = "dl_49.png",
text = TR("登录"),
fontSize = 32,
position = cc.p(332, 260),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
if not matchValidedString(self.mUserPswdEditBox:getText()) then
    ui.showFlashView({parent = self, image = nil, text = TR("密码输入错误！")})
    return
end
local userInfo = {}
userInfo.type = 1
userInfo.name = self.mUserNameEditBox:getText()
userInfo.verify = MD5.sumhexa(self.mUserPswdEditBox:getText())
self:requestLogin(userInfo)
end,
})
self.mNewPlayerLayer:addChild(self.mButtonLogin)

self.mBtnQuickStart = ui.newButton({
normalImage = "dl_45.png",
text = TR("快速开始"),
fontSize = 32,
position = cc.p(457/2, 165),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
self:requestSpeedLogin(self.mDeviceUUID)
end,
})
self.mNewPlayerLayer:addChild(self.mBtnQuickStart)

-- 忘记密码
self.mBtnLostPswd = ui.newButton({
normalImage = "dl_44.png",
position = cc.p(370, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mNewPlayerLayer)
self:loadForgetPswdLayer(1)
end
})
self.mNewPlayerLayer:addChild(self.mBtnLostPswd)

-- 修改密码
self.mBtnAlterPswd = ui.newButton({
normalImage = "dl_58.png",
position = cc.p(80, 60),
clickAction = function()
self.mParentSpirte:removeChild(self.mNewPlayerLayer)
self:loadAlertPswdLayer(1)
end
})
self.mNewPlayerLayer:addChild(self.mBtnAlterPswd)
end

--- 注册页面
function UserAccountLayer:loadRegisterLayer(page)

    self.mRegisterLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mRegisterLayer)

    local btnBack = ui.newButton({
    normalImage = "dl_53.png",
    position = cc.p(45, 540),
    clickAction = function()
    --返回登录页面
    self.mParentSpirte:removeChild(self.mRegisterLayer)
    if page then
        if page == 1 then
            self:newPlayerLayer()
        elseif page == 2 then
        self:oldPlayerLayer(self.mCurrentAccount)
    elseif page == 3 then
    self:defalutLoginLayer(self.mDefaultAccount)
end
return
end
self:newPlayerLayer()
end,
})
self.mRegisterLayer:addChild(btnBack)

--- 账号
local headIcon = cc.Sprite:create("dl_36.png")
headIcon:setPosition(55, 450)
self.mRegisterLayer:addChild(headIcon)

self.mSignInName = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 445,
fontColor = ColorList.ccBlack,
})
self.mSignInName:setPlaceHolder(TR("账号"))
self.mRegisterLayer:addChild(self.mSignInName)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mRegisterLayer:addChild(divider)

-- 密码
local lockerIcon = cc.Sprite:create("dl_39.png")
lockerIcon:setPosition(55, 360)
self.mRegisterLayer:addChild(lockerIcon)

self.mSignInPswd = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 350,
fontColor = ColorList.ccBlack,
})
self.mSignInPswd:setPlaceHolder(TR("密码"))
self.mSignInPswd:setInputFlag(0)
self.mRegisterLayer:addChild(self.mSignInPswd)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 330)
self.mRegisterLayer:addChild(divider)

-- 确认密码
local lockerIcon2 = cc.Sprite:create("dl_40.png")
lockerIcon2:setPosition(60, 270)
self.mRegisterLayer:addChild(lockerIcon2)

self.mConfirmSignInPswd = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 260,
fontColor = ColorList.ccBlack,
})
self.mConfirmSignInPswd:setPlaceHolder(TR("确认密码"))
self.mConfirmSignInPswd:setInputFlag(0)
self.mRegisterLayer:addChild(self.mConfirmSignInPswd)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 240)
self.mRegisterLayer:addChild(divider)

self.mBtnSignInCommit = ui.newButton({
normalImage = "dl_47.png",
text = TR("提交"),
fontSize = 32,
position = cc.p(457/2, 165),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local accountName = self.mSignInName and self.mSignInName:getText() or ""
local accountPass = self.mSignInPswd and self.mSignInPswd:getText() or ""
local accountSurePasse = self.mConfirmSignInPswd and self.mConfirmSignInPswd:getText() or ""
--验证密码
if (matchValidedString(accountPass) == false) then
    ui.showFlashView({parent = self, image = nil, text = TR("输入的密码格式不对！")})
    return
end
--验证确认密码
if (accountPass ~= accountSurePasse) then
    ui.showFlashView({parent = self, image = nil, text = TR("两次输入的密码不相同！")})
    return
end

self.account = accountName;
self.authen = MD5.sumhexa(accountPass)
LoadingWait:begin(self)
local AccountMange = require("Login.AccountManageEx")
AccountMange:requestRegister(handler(self, self.responseRegister), accountName, accountPass, "", "")
end,
})
self.mRegisterLayer:addChild(self.mBtnSignInCommit)
end

--- 找回密码页面
function UserAccountLayer:loadForgetPswdLayer(page)
    self.mForgetPswdLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mForgetPswdLayer)

    local btnBack = ui.newButton({
    normalImage = "dl_53.png",
    position = cc.p(45, 540),
    clickAction = function()
    --返回登录页面
    self.mParentSpirte:removeChild(self.mForgetPswdLayer)
    if page == 1 then
        self:newPlayerLayer()
    elseif page == 2 then
    self:oldPlayerLayer(self.mCurrentAccount)
elseif page == 3 then
self:defalutLoginLayer(self.mDefaultAccount)
end
end,
})
self.mForgetPswdLayer:addChild(btnBack)

--账号
local lblUseEmail = ui.newLabel({
text = TR("1.通过绑定的邮件地址找回密码:"),
size = 24,
x = 30,
y = 460,
color = ColorList.ccBlack,
dimensions = cc.size(406, 33)
})
lblUseEmail:setAnchorPoint(cc.p(0, 0.5))
self.mForgetPswdLayer:addChild(lblUseEmail)

local userIcon = cc.Sprite:create("dl_37.png")
userIcon:setPosition(55, 405)
self.mForgetPswdLayer:addChild(userIcon)

self.mAccountEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(350, 46),
x = 260,
y = 400,
fontColor = ColorList.ccBlack,
})
self.mAccountEditBox:setPlaceHolder(TR("账户"))
self.mForgetPswdLayer:addChild(self.mAccountEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 375)
self.mForgetPswdLayer:addChild(divider)

local emailIcon = cc.Sprite:create("dl_37.png")
emailIcon:setPosition(55, 315)
self.mForgetPswdLayer:addChild(emailIcon)

self.mEmailEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(350, 46),
x = 260,
y = 310,
fontColor = ColorList.ccBlack,
})
self.mEmailEditBox:setPlaceHolder(TR("邮件地址"))
self.mForgetPswdLayer:addChild(self.mEmailEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 285)
self.mForgetPswdLayer:addChild(divider)

self.mBtnSignInCommit = ui.newButton({
normalImage = "dl_47.png",
text = TR("提交"),
fontSize = 32,
position = cc.p(457/2, 230),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
self:requestGetPassword(self.mAccountEditBox:getText(), self.mEmailEditBox:getText())
end
})
self.mForgetPswdLayer:addChild(self.mBtnSignInCommit)

-- 通过联系客服找回密码
local lblUseClientService = ui.newLabel({
text = TR("2.通过客户服务找回密码:"),
size = 24,
x = 30,
y = 150,
color = ColorList.ccBlack,
dimensions = cc.size(406, 33)
})
lblUseClientService:setAnchorPoint(cc.p(0, 0.5))
self.mForgetPswdLayer:addChild(lblUseClientService)

local lblCsContent = ui.newLabel({
text = "Dùng Quên Mật Khẩu (OTP Email) hoặc Web Portal để khôi phục.",
size = 20,
x = 32,
y = 45,
color = ColorList.ccGreen,
align = ui.TEXT_ALIGN_LEFT,
valign = ui.TEXT_VALIGN_TOP,
dimensions = cc.size(409, 80)
})
lblCsContent:setAnchorPoint(cc.p(0, 0))
self.mForgetPswdLayer:addChild(lblCsContent)
end

--- 修改密码页面
function UserAccountLayer:loadAlertPswdLayer(page)
    self.mAlertPswdLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mAlertPswdLayer)
    self.mCurrentPage = page

    local btnBack = ui.newButton({
    normalImage = "dl_53.png",
    position = cc.p(45, 540),
    clickAction = function()
    --返回登录页面
    self.mParentSpirte:removeChild(self.mAlertPswdLayer)
    if page == 1 then
        self:newPlayerLayer()
    elseif page == 2 then
    self:oldPlayerLayer(self.mCurrentAccount)
elseif page == 3 then
self:defalutLoginLayer(self.mDefaultAccount)
end
end,
})
self.mAlertPswdLayer:addChild(btnBack)

--- 账号
local headIcon = cc.Sprite:create("dl_36.png")
headIcon:setPosition(55, 450)
self.mAlertPswdLayer:addChild(headIcon)

self.mUserNameEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 445,
fontColor = ColorList.ccBlack,
})
self.mUserNameEditBox:setPlaceHolder(TR("账号"))
self.mAlertPswdLayer:addChild(self.mUserNameEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mAlertPswdLayer:addChild(divider)

-- 原密码
local oldLockerIcon = cc.Sprite:create("dl_57.png")
oldLockerIcon:setPosition(60, 360)
self.mAlertPswdLayer:addChild(oldLockerIcon)

self.mOldPassword = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 350,
fontColor = ColorList.ccBlack,
})
self.mOldPassword:setPlaceHolder(TR("原密码"))
self.mOldPassword:setInputFlag(0)
self.mAlertPswdLayer:addChild(self.mOldPassword)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 330)
self.mAlertPswdLayer:addChild(divider)

-- 新密码
local newLockerIcon = cc.Sprite:create("dl_56.png")
newLockerIcon:setPosition(60, 270)
self.mAlertPswdLayer:addChild(newLockerIcon)

self.mNewPasswrod = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 260,
fontColor = ColorList.ccBlack,
})
self.mNewPasswrod:setPlaceHolder(TR("新密码"))
self.mNewPasswrod:setInputFlag(0)
self.mAlertPswdLayer:addChild(self.mNewPasswrod)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 240)
self.mAlertPswdLayer:addChild(divider)

-- 确认新密码
local oldLockerIcon = cc.Sprite:create("dl_40.png")
oldLockerIcon:setPosition(60, 180)
self.mAlertPswdLayer:addChild(oldLockerIcon)

self.mUserPswdEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 170,
fontColor = ColorList.ccBlack,
})
self.mUserPswdEditBox:setPlaceHolder(TR("确认密码"))
self.mUserPswdEditBox:setInputFlag(0)
--self.mUserPswdEditBox:registerScriptEditBoxHandler(onNameEditBoxTextEventHandle)
self.mAlertPswdLayer:addChild(self.mUserPswdEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 150)
self.mAlertPswdLayer:addChild(divider)

self.mBtnClearAll = ui.newButton({
normalImage = "dl_48.png",
text = TR("全部清空"),
fontSize = 32,
position = cc.p(120, 80),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
    if self.mUserNameEditBox then self.mUserNameEditBox:setText("") end
    if self.mOldPassword then self.mOldPassword:setText("") end
    if self.mNewPasswrod then self.mNewPasswrod:setText("") end
    if self.mUserPswdEditBox then self.mUserPswdEditBox:setText("") end
end,
})
self.mAlertPswdLayer:addChild(self.mBtnClearAll)

self.mBtnConfirm = ui.newButton({
normalImage = "dl_49.png",
text = TR("确认"),
fontSize = 32,
position = cc.p(335, 80),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
    local newPwd = self.mNewPasswrod and self.mNewPasswrod:getText() or ""
    local confirmPwd = self.mUserPswdEditBox and self.mUserPswdEditBox:getText() or ""
    if newPwd ~= confirmPwd then
        ui.showFlashView({parent = self, image = nil, text = "Mật khẩu mới nhập lại không khớp!"})
        return
    end
    self:requestReSetPassword(self.mUserNameEditBox:getText(), self.mOldPassword:getText(), newPwd)
end,
})
self.mAlertPswdLayer:addChild(self.mBtnConfirm)

end

function UserAccountLayer:loadBindLayer()
    self.mBindLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mBindLayer)

    local btnBack = ui.newButton({
    normalImage = "dl_53.png",
    position = cc.p(45, 540),
    clickAction = function()
    --返回
    self.mParentSpirte:removeChild(self.mBindLayer)
    self:defalutLoginLayer(self.mDefaultAccount)
end,
})
self.mBindLayer:addChild(btnBack)

--- 账号
local headIcon = cc.Sprite:create("dl_36.png")
headIcon:setPosition(55, 450)
self.mBindLayer:addChild(headIcon)

self.mSignInName = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 445,
fontColor = ColorList.ccBlack,
})
self.mSignInName:setPlaceHolder(TR("账号"))
self.mBindLayer:addChild(self.mSignInName)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mBindLayer:addChild(divider)

-- 密码
local lockerIcon = cc.Sprite:create("dl_39.png")
lockerIcon:setPosition(55, 360)
self.mBindLayer:addChild(lockerIcon)

self.mSignInPswd = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 350,
fontColor = ColorList.ccBlack,
})
self.mSignInPswd:setPlaceHolder(TR("密码"))
self.mSignInPswd:setInputFlag(0)
self.mBindLayer:addChild(self.mSignInPswd)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 330)
self.mBindLayer:addChild(divider)

-- 确认密码
local lockerIcon2 = cc.Sprite:create("dl_40.png")
lockerIcon2:setPosition(60, 270)
self.mBindLayer:addChild(lockerIcon2)

self.mConfirmSignInPswd = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 260,
fontColor = ColorList.ccBlack,
})
self.mConfirmSignInPswd:setPlaceHolder(TR("确认密码"))
self.mConfirmSignInPswd:setInputFlag(0)
self.mBindLayer:addChild(self.mConfirmSignInPswd)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 240)
self.mBindLayer:addChild(divider)

self.mBtnSignInCommit = ui.newButton({
normalImage = "dl_47.png",
text = TR("提交"),
fontSize = 32,
position = cc.p(457/2, 165),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local accountName = self.mSignInName and self.mSignInName:getText() or ""
local accountPass = self.mSignInPswd and self.mSignInPswd:getText() or ""
local accountSurePasse = self.mConfirmSignInPswd and self.mConfirmSignInPswd:getText() or ""

--验证密码
if (matchValidedString(accountPass) == false) then
    ui.showFlashView({parent = self, image = nil, text = TR("输入的密码格式不对！")})
    return
end

--验证确认密码
if (accountPass ~= accountSurePasse) then
    ui.showFlashView({parent = self, image = nil, text = TR("两次输入的密码不相同！")})
    return
end
self:requestBindAccount(accountName,  MD5.sumhexa(accountPass))
end,
})
self.mBindLayer:addChild(self.mBtnSignInCommit)
end

--- 绑定邮箱页面
function UserAccountLayer:bindEmailLayer()
    self.mBindEmailLayer = cc.Layer:create()
    self.mParentSpirte:addChild(self.mBindEmailLayer)

    local btnBack = ui.newButton({
    normalImage = "dl_53.png",
    position = cc.p(45, 540),
    clickAction = function()
    --返回登录页面
    self.mParentSpirte:removeChild(self.mBindEmailLayer)
    self:oldPlayerLayer(self.mCurrentAccount)
end,
})
self.mBindEmailLayer:addChild(btnBack)

--- 账号
local headIcon = cc.Sprite:create("dl_36.png")
headIcon:setPosition(55, 450)
self.mBindEmailLayer:addChild(headIcon)

self.mUserNameEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(285, 46),
x = 230,
y = 445,
fontColor = ColorList.ccBlack,
})
self.mUserNameEditBox:setPlaceHolder(TR("账号"))
self.mBindEmailLayer:addChild(self.mUserNameEditBox)
self.mListViewVisbel = false

local btnMoreAccount = ui.newButton({
normalImage = "dl_51.png",
position = cc.p(400, 448),
clickAction = function()
if self.mListViewVisbel then
    self:closeAccountHistList(self.mBindEmailLayer)
else
self:openAccountHistList(self.mBindEmailLayer)
end
self.mListViewVisbel = not self.mListViewVisbel
end,
})
self.mBindEmailLayer:addChild(btnMoreAccount)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 420)
self.mBindEmailLayer:addChild(divider)

-- 密码
local lockerIcon = cc.Sprite:create("dl_39.png")
lockerIcon:setPosition(55, 360)
self.mBindEmailLayer:addChild(lockerIcon)

self.mUserPswdEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 350,
fontColor = ColorList.ccBlack,
})
self.mUserPswdEditBox:setPlaceHolder(TR("密码"))
self.mUserPswdEditBox:setInputFlag(0)
self.mBindEmailLayer:addChild(self.mUserPswdEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 330)
self.mBindEmailLayer:addChild(divider)

local eMailIcon = cc.Sprite:create("dl_37.png")
eMailIcon:setPosition(55, 270)
self.mBindEmailLayer:addChild(eMailIcon)

self.mEmailEditBox = ui.newEditBox({
image = "dl_59.png",
size = cc.size(353, 46),
x = 265,
y = 260,
fontColor = ColorList.ccBlack,
})
self.mEmailEditBox:setPlaceHolder(TR("邮箱"))
self.mBindEmailLayer:addChild(self.mEmailEditBox)

local divider = cc.Sprite:create("dl_55.png")
divider:setPosition(457/2, 240)
self.mBindEmailLayer:addChild(divider)

-- 提交
self.mButtonLogin = ui.newButton({
normalImage = "dl_47.png",
text = TR("提交"),
fontSize = 32,
position = cc.p(457/2, 165),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local password = MD5.sumhexa(self.mUserPswdEditBox:getText())
local email = self.mEmailEditBox:getText()
self:requestBindEmail(self.mUserNameEditBox:getText(), password, email)
end
})
self.mBindEmailLayer:addChild(self.mButtonLogin)
end

function UserAccountLayer:checkLoginRecord()
    return false
end

function UserAccountLayer:closeAccountHistList(parent)
    if self.mListView then
        parent:removeChild(self.mListView)
        self.mListView = nil
    end
end

function UserAccountLayer:openAccountHistList(parent)
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setBackGroundImage("dl_60.png")
    self.mListView:setContentSize(cc.size(420, 248))
    self.mListView:setPosition(cc.p(20, 195))
    parent:addChild(self.mListView)

    for i = 1, table.maxn(self.mAccountList) do
        local account = self.mAccountList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(420, 70))
        local lvButton = ui.newButton({
        normalImage = "dl_46.png",
        text = account.name,
        fontSize = 24,
        fontName = _FONT_DEFAULT,
        position = cc.p(210, 15),
        textColor = ColorList.ccBlack,
        needShadow = false,
        needOutLine = false,
        clickAction = function()
        if parent == self.mDefaultLayer then
            self:closeAccountHistList(parent)
            if account.type == 1 then
                self.mParentSpirte:removeChild(parent)
                self:oldPlayerLayer(account)
            end
            return
        end
        if parent == self.mOldPlayerLayer then
            self:closeAccountHistList(parent)
            if account.type == 0 then
                self.mParentSpirte:removeChild(parent)
                self:defalutLoginLayer(account.name)
            else
            self.mUserNameEditBox:setText(account.name)
            self.mUserPswdEditBox:setText(account.verify)
        end
        return
    end
    if parent == self.mBindEmailLayer then
        self:closeAccountHistList(parent)
        self.mUserNameEditBox:setText(account.name)
        self.mUserPswdEditBox:setText("")
    end
end
})
lvItem:addChild(lvButton)
self.mListView:pushBackCustomItem(lvItem)
end

if parent == self.mDefaultLayer then
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(cc.size(420, 70))
    local button = ui.newButton({
    normalImage = "dl_46.png",
    text = TR("其它账号"),
    fontSize = 24,
    fontName = _FONT_DEFAULT,
    position = cc.p(210, 15),
    textColor = ColorList.ccBlack,
    needShadow = false,
    needOutLine = false,
    clickAction = function()
    self:closeAccountHistList(parent)
    self.mParentSpirte:removeChild(parent)
    self:oldPlayerLayer()
end
})
lvItem:addChild(button)
self.mListView:pushBackCustomItem(lvItem)
end

end

--- 游戏账号登录
function UserAccountLayer:requestLogin(userInfo)
    local manage = require("Login.AccountManageEx")
    LoadingWait:begin(self)
    self.mCurrentAccount = userInfo
    manage:requestLogin(handler(self, self.onResponseLogin), userInfo.name, userInfo.verify, true)
end

function UserAccountLayer:onResponseLogin(response)
    LoadingWait:ends()
    if response.State == 1 then
        if response.Result.UserID and IsValueExist(response.Result.UserID) then
            LocalData:pushAccountList(self.mCurrentAccount)
            if self.mCallBack then
                self.mCallBack(response.Result.UserID)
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

function UserAccountLayer:responseRegister(response)
    LoadingWait:ends()
    if response.State == 1 then
        local userInfo  = {}
        userInfo.type = 1
        userInfo.name = self.mSignInName:getText()
        userInfo.verify = MD5.sumhexa(self.mSignInPswd:getText())
        LocalData:pushAccountList(userInfo)
        if response.Result.UserID and IsValueExist(response.Result.UserID) then
            if self.mCallBack then
                self.mCallBack(response.Result.UserID)
            end
        end
    end
end

-- 快速注册并开始
-- @udid: 唯一设备ID号，用于生成默认账号
function UserAccountLayer:requestSpeedLogin(udid)
    local manage = require("Login.AccountManageEx")
    LoadingWait:begin(self)
    manage:requestSpeedLogin(handler(self, self.onResponseSpeedLogin), udid)
end

function UserAccountLayer:onResponseSpeedLogin(response)
    LoadingWait:ends()
    if response.State == 1 then
        local account = {}
        account.verify = ""
        account.name = response.Result.ID
        account.type = response.Result.Type
        LocalData:pushAccountList(account)
        if response.Result.UserID and IsValueExist(response.Result.UserID) then
            local tok = (response.Result.Token and IsValueExist(response.Result.Token)) and tostring(response.Result.Token)
                or (response.Result.Session and IsValueExist(response.Result.Session)) and tostring(response.Result.Session)
                or tostring(response.Result.UserID)
            NetworkResData:setUserLoginInfo({
                UserID = tostring(response.Result.UserID),
                LoginInfo = tok,
                PartnerId = tostring(response.Result.PartnerId or "1"),
            })
            LocalData:saveLoginInfo(tok)
            if self.mCallBack then
                self.mCallBack(tostring(response.Result.UserID))
            end
        end
    end
end

function UserAccountLayer:requestBindAccount(account, password, phone)
    LoadingWait:begin(self)
    local AccountMange = require("Login.AccountManageEx")
    self.mBindAccountName = account
    AccountMange:requestBindAccount(function(response)
    LoadingWait:ends()
    if response.State == 1 then
        LocalData:bindDefaultAccount(self.mBindAccountName)
        self.mCurrentAccount.name = self.mBindAccountName
        self.mCurrentAccount.verify = ""
        ui.showFlashView({parent = self, image = nil, text = TR("账号绑定成功，请使用账号密码登陆")})
        self.mParentSpirte:removeChild(self.mBindLayer)
        self.mBindLayer = nil
        self:oldPlayerLayer(self.mCurrentAccount)
    end
end, account, password, (phone or ""), self.mDeviceUUID)
end


-- 密码重置
function UserAccountLayer:requestGetPassword(account, email)
    local manage = require("Login.AccountManageEx")
    LoadingWait:begin(self)
    manage:requestGetPassword(handler(self, self.onResponseGetPassword), account, email)
end

function UserAccountLayer:onResponseGetPassword(response)
    LoadingWait:ends()
    if response.State == 1 then
        ui.showFlashView({parent = self, image = nil, text = TR("请到邮箱中收取重置密码的链接地址")})
    end
end

--- 密码修改
function UserAccountLayer:requestReSetPassword(account, oldPwd, newPwd)
    local manage = require("Login.AccountManageEx")
    LoadingWait:begin(self)
    self.mResetPswAccount = account
    manage:requestResetPassword(handler(self, self.onResponseReSetPassword), account, oldPwd, newPwd)
end

function UserAccountLayer:onResponseReSetPassword(response)
    LoadingWait:ends()
    if response.State == 1 then
        LocalData:resetPassword(self.mResetPswAccount)
        ui.showFlashView({parent = self, image = nil, text = TR("密码重置成功,请使用密码登录")})
        self.mParentSpirte:removeChild(self.mAlertPswdLayer)
        if self.mCurrentPage == 1 then
            self:newPlayerLayer()
        elseif self.mCurrentPage == 2 then
        self:oldPlayerLayer(self.mCurrentAccount)
    elseif self.mCurrentPage == 3 then
    self:defalutLoginLayer(self.mDefaultAccount)
end
end
end

function UserAccountLayer:requestBindEmail(account, password, email)
    local manage = require("Login.AccountManageEx")
    LoadingWait:begin(self)
    self.mCurrentName = account
    manage:requestBindEmail(handler(self, self.onResponseBindEmail), account, password, email)
end

function UserAccountLayer:onResponseBindEmail(response)
    LoadingWait:ends()
    if response.State == 1 then
        ui.showFlashView({parent = self, image = nil, text = TR("邮箱绑定成功!")})
        if self.mBindEmailLayer then
            self.mParentSpirte:removeChild(self.mBindEmailLayer)
            self.mBindEmailLayer = nil
            self:oldPlayerLayer(self.mCurrentAccount)
        end
    end
end

return UserAccountLayer
