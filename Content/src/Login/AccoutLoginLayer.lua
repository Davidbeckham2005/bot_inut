--[[
文件名：AccountLoginLayer.lua
描述：账号登录页面
创建人：shuaixitao
创建时间：2014.04.04
-- ]]

local AccountLoginLayer = class("AccountLoginLayer", function()
local layer =  CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 200),
bgImage = "c_36.png",
title = TR("账号登陆"),
titlePos = cc.p(500, 550),
useBgAsParent = true,
closeBtnImage = "c_15.png",
closeBtnPos = cc.p(1020, 545),
}))

return layer
end)

function AccountLoginLayer:ctor(loginInfo, callback)
    self.mPasswardChange = false
    self.mLoginInfo = loginInfo
    self.mOnCallback = callback
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()

    local lblAccountTitle = ui.newLabel({
    text = TR("账号:"),
    size = 30,
    x = 240,
    y = 400,
    align = ui.TEXT_ALIGN_CENTER,
    color = ColorList.ccBlack,
    })
    self.mParentLayer:addChild(lblAccountTitle)

    local function onNameEditBoxTextEventHandle(strEventName,pSender)
    local strFmt
    if strEventName == "began" then
        self.mPswEditBox:setText("")
    end
end

--Account Name textField
self.mEmailEditBox = ui.newEditBox({
image = "c_71.png",
size = cc.size(400, 60),
x = 500,
y = 400,
fontColor = ColorList.ccBlack,
})
self.mEmailEditBox:setPlaceHolder(TR("请输入邮件地址"))
self.mEmailEditBox:registerScriptEditBoxHandler(onNameEditBoxTextEventHandle)
self.mParentLayer:addChild(self.mEmailEditBox)

local lblPswTitle = ui.newLabel({
text = TR("密 码:"),
size = 30,
x = 240,
y = 320,
color = ColorList.ccBlack,
})
self.mParentLayer:addChild(lblPswTitle)

local function pswEditBoxTextEventHandle(strEventName,pSender)
local strFmt
if strEventName == "began" or strEventName == "changed" then
    self.mPasswardChange = true
end
end

self.mPswEditBox = ui.newEditBox({
image = "c_71.png",
size = cc.size(400, 60),
x = 500,
y = 320,
fontColor = ColorList.ccBlack,
})
self.mPswEditBox:setInputFlag(0)
self.mParentLayer:addChild(self.mPswEditBox)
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
position = cc.p(538, 232),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local function cleanField(s)
    s = tostring(s or ""):gsub("%z", ""):gsub("\194\160", " "):gsub("\226\128\139", ""):gsub("\239\187\191", "")
    return s:match("^%s*(.-)%s*$") or ""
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
if self.mOnCallback then
    local loginInfo = {}
    loginInfo.account = emailTxt
    if self.mLoginInfo and self.mPasswardChange == false then
        loginInfo.verify = self.mLoginInfo.verify
    else
    loginInfo.verify = MD5.sumhexa(pswTxt)
end
self.mOnCallback(loginInfo)
end
self:removeFromParent()
end,
})
self.mParentLayer:addChild(self.mButtonLogin)

-- 注册账号
self.mButtonRegister = ui.newButton({
normalImage = "c_7.png",
text = TR("注册"),
fontSize = 23,
position = cc.p(800, 400),
size = cc.size(140, 60),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local cb = self.mOnCallback
self:getParent():addChild(require("Login.RegisterLayer").new(function(_, loginInfo)
    if cb then
        cb(type(loginInfo) == "table" and loginInfo or LocalData:getLoginAccount())
    end
end))
self:removeFromParent()
end,
})
self.mParentLayer:addChild(self.mButtonRegister)

-- 忘记密码
self.mButtonRegister = ui.newButton({
normalImage = "c_7.png",
text = TR("忘记密码"),
fontSize = 23,
position = cc.p(800, 320),
size = cc.size(140, 60),
color = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
local parent = self:getParent()
if parent then
    parent:addChild(require("Login.RetrievePasswordLayer").new())
end
self:removeFromParent()
end
})
self.mParentLayer:addChild(self.mButtonRegister)

end

return AccountLoginLayer
