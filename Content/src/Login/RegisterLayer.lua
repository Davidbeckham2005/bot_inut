--[[
文件名: RegisterLayer.lua
描述：Đăng ký tài khoản trong game — bắt buộc xác thực mã OTP 6 số qua Email
--]]

local RegisterLayer = class("RegisterLayer", function()
    local layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_43.png",
        title = TR("账号注册"),
        closeBtnImage = "c_15.png",
    })
    return layer
end)

local function cleanField(s)
    s = tostring(s or ""):gsub("%z", ""):gsub("\194\160", " "):gsub("\226\128\139", ""):gsub("\239\187\191", "")
    return string.trim(s)
end

function RegisterLayer:ctor(callback)
    self.mOnCallback = callback
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSize or self.mBgSprite:getContentSize()
    local w, h = self.mParentSize.width, self.mParentSize.height

    self.mOtpCooldown = 0
    self.mCooldownAction = nil

    local labelX = w * 0.09
    local inputX = w * 0.635
    local inputSize = cc.size(295, 39)
    local emailInputSize = cc.size(188, 39)
    local emailInputX = w * 0.54
    local otpBtnX = w * 0.815

    local rowY1 = h * 0.755
    local rowY2 = h * 0.640
    local rowY3 = h * 0.525
    local rowY4 = h * 0.410
    local rowY5 = h * 0.295

    local function addRowLabel(txt, yPos)
        local lbl = ui.newLabel({
            text = txt,
            size = 18,
            color = ColorList.ccBlack,
        })
        lbl:setAnchorPoint(cc.p(0, 0.5))
        lbl:setPosition(cc.p(labelX, yPos))
        self.mParentLayer:addChild(lbl)
        return lbl
    end

    -- Row 1: Email + Send OTP button
    addRowLabel("Email:", rowY1)
    self.mAccountNameEditBox = ui.newEditBox({
        image = "c_71.png",
        size = emailInputSize,
        x = emailInputX,
        y = rowY1,
        fontColor = ColorList.ccBlack,
    })
    self.mAccountNameEditBox:setPlaceHolder(TR("请输入邮箱地址"))
    self.mParentLayer:addChild(self.mAccountNameEditBox)

    self.mBtnSendOtp = ui.newButton({
        normalImage = "c_7.png",
        text = "Gửi OTP",
        fontSize = 16,
        size = cc.size(98, 40),
        position = cc.p(otpBtnX, rowY1),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:onClickSendOtp()
        end,
    })
    self.mParentLayer:addChild(self.mBtnSendOtp)

    -- Row 2: Mã OTP 6 số (bắt buộc)
    addRowLabel("Mã OTP:", rowY2)
    self.mOtpEditBox = ui.newEditBox({
        image = "c_71.png",
        size = inputSize,
        x = inputX,
        y = rowY2,
        fontColor = ColorList.ccBlack,
    })
    self.mOtpEditBox:setPlaceHolder("Nhập mã OTP 6 số từ Email")
    self.mParentLayer:addChild(self.mOtpEditBox)

    -- Row 3: Mật khẩu
    addRowLabel(TR("密码:"), rowY3)
    self.mAccountPswEditBox = ui.newEditBox({
        image = "c_71.png",
        size = inputSize,
        x = inputX,
        y = rowY3,
        fontColor = ColorList.ccBlack,
    })
    self.mAccountPswEditBox:setPlaceHolder(TR("6~12位字母或数字"))
    self.mAccountPswEditBox:setInputFlag(0)
    self.mParentLayer:addChild(self.mAccountPswEditBox)

    -- Row 4: Nhập lại mật khẩu
    addRowLabel(TR("确认密码 ："), rowY4)
    local accountSurePasseditBox = ui.newEditBox({
        image = "c_71.png",
        size = inputSize,
        x = inputX,
        y = rowY4,
        fontColor = ColorList.ccBlack,
        listener = function() end,
    })
    accountSurePasseditBox:setPlaceHolder(TR("重复输入一次密码"))
    accountSurePasseditBox:setInputFlag(0)
    self.mParentLayer:addChild(accountSurePasseditBox)

    -- Row 5: Số điện thoại (tùy chọn)
    addRowLabel(TR("手 机 号 ："), rowY5)
    local accountPhoneNumeditBox = ui.newEditBox({
        image = "c_71.png",
        size = inputSize,
        x = inputX,
        y = rowY5,
        fontColor = ColorList.ccBlack,
    })
    accountPhoneNumeditBox:setPlaceHolder(TR("可选"))
    self.mParentLayer:addChild(accountPhoneNumeditBox)

    local function acceptButtonTouchDownAction()
        local accountName = cleanField(self.mAccountNameEditBox and self.mAccountNameEditBox:getText() or "")
        local otpCode = cleanField(self.mOtpEditBox and self.mOtpEditBox:getText() or "")
        local accountPass = cleanField(self.mAccountPswEditBox and self.mAccountPswEditBox:getText() or "")
        local accountSurePasse = cleanField(accountSurePasseditBox and accountSurePasseditBox:getText() or "")
        local phoneNum = cleanField(accountPhoneNumeditBox and accountPhoneNumeditBox:getText() or "")

        if (matchEmailAddress(accountName) == nil or matchEmailAddress(accountName) == false) then
            ui.showFlashView({parent = self, image = nil, text = TR("请输入合法的邮件地址")})
            return
        end
        if not otpCode:match("^%d%d%d%d%d%d$") then
            ui.showFlashView({parent = self, image = nil, text = "Vui lòng bấm Gửi OTP và nhập đúng mã 6 chữ số!"})
            return
        end
        if (matchValidedString(accountPass) == false) then
            ui.showFlashView({parent = self, image = nil, text = TR("输入的密码格式不对！")})
            return
        end
        if (accountPass ~= accountSurePasse) then
            ui.showFlashView({parent = self, image = nil, text = TR("两次输入的密码不相同！")})
            return
        end
        if ((phoneNum ~= nil) and (#phoneNum > 0)) then
            if (matchPhoneNumber(phoneNum) == false) then
                ui.showFlashView({parent = self, image = nil, text = TR("输入的手机号码不正确！")})
                return
            end
            phoneNum = phoneNum:gsub("[%s%-%.%(%)]+", "")
            if phoneNum:sub(1, 1) == "+" then
                phoneNum = phoneNum:sub(2)
            end
        end

        self.account = accountName
        self.authen = MD5.sumhexa(accountPass)
        LoadingWait:begin(self)
        local AccountMange = require("Login.AccountManage")
        local udid = (IPlatform and IPlatform.getInstance and IPlatform:getInstance():getDeviceUUID()) or ""
        AccountMange:requestRegister(handler(self, self.responseRegister), accountName, accountPass, phoneNum, udid, otpCode)
    end

    -- Xác nhận đăng ký
    local btnOk = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确认注册"),
        fontSize = 20,
        size = cc.size(150, 48),
        position = cc.p(w * 0.67, h * 0.145),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = acceptButtonTouchDownAction,
    })
    self.mParentLayer:addChild(btnOk)

    -- Xóa nhập lại
    local btnReset = ui.newButton({
        normalImage = "c_7.png",
        text = TR("清除重填"),
        fontSize = 20,
        size = cc.size(150, 48),
        position = cc.p(w * 0.33, h * 0.145),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self.mAccountNameEditBox:setText("")
            self.mOtpEditBox:setText("")
            self.mAccountPswEditBox:setText("")
            accountSurePasseditBox:setText("")
            accountPhoneNumeditBox:setText("")
        end,
    })
    self.mParentLayer:addChild(btnReset)
end

function RegisterLayer:startOtpCooldown(seconds)
    self.mOtpCooldown = tonumber(seconds) or 60
    if self.mCooldownAction then
        self:stopAction(self.mCooldownAction)
        self.mCooldownAction = nil
    end
    local function updateBtn()
        if not self.mBtnSendOtp or tolua.isnull(self.mBtnSendOtp) then return end
        if self.mOtpCooldown > 0 then
            self.mBtnSendOtp:setEnabled(false)
            if self.mBtnSendOtp.setTitleText then
                self.mBtnSendOtp:setTitleText(string.format("%ds", self.mOtpCooldown))
            end
        else
            self.mBtnSendOtp:setEnabled(true)
            if self.mBtnSendOtp.setTitleText then
                self.mBtnSendOtp:setTitleText("Gửi OTP")
            end
        end
    end
    updateBtn()
    self.mCooldownAction = self:runAction(cc.RepeatForever:create(cc.Sequence:create({
        cc.DelayTime:create(1.0),
        cc.CallFunc:create(function()
            self.mOtpCooldown = math.max(0, self.mOtpCooldown - 1)
            updateBtn()
            if self.mOtpCooldown <= 0 and self.mCooldownAction then
                self:stopAction(self.mCooldownAction)
                self.mCooldownAction = nil
            end
        end),
    })))
end

function RegisterLayer:onClickSendOtp()
    if self.mSendingOtp then
        return
    end
    if self.mOtpCooldown > 0 then
        ui.showFlashView({parent = self, image = nil, text = string.format("Vui lòng đợi %d giây trước khi gửi lại!", self.mOtpCooldown)})
        return
    end
    local emailTxt = cleanField(self.mAccountNameEditBox and self.mAccountNameEditBox:getText() or "")
    if (matchEmailAddress(emailTxt) == nil or matchEmailAddress(emailTxt) == false) then
        ui.showFlashView({parent = self, image = nil, text = TR("请输入合法的邮件地址")})
        return
    end
    self.mSendingOtp = true
    local AccountManage = require("Login.AccountManage")
    LoadingWait:begin(self)
    AccountManage:requestSendRegisterOtp(handler(self, self.onResponseSendOtp), emailTxt)
end

function RegisterLayer:onResponseSendOtp(response)
    LoadingWait:ends()
    self.mSendingOtp = false
    if tolua.isnull(self) then return end
    if response and response.State == 1 then
        local cd = (type(response.Result) == "table" and tonumber(response.Result.Cooldown)) or 60
        self:startOtpCooldown(cd)
        ui.showFlashView({parent = self, image = nil, text = response.Message or "Đã gửi mã OTP 6 số về Email! Kiểm tra cả thư mục Spam."})
    end
end

function RegisterLayer:responseRegister(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.State == 1 and response.Result and response.Result.UserID then
        local loginInfo = {}
        loginInfo.account = self.account or cleanField(self.mAccountNameEditBox:getText())
        loginInfo.verify = self.authen or MD5.sumhexa(cleanField(self.mAccountPswEditBox:getText()))
        LocalData:saveLoginAccount(loginInfo)
        local tok = (response.Result.Token and IsValueExist(response.Result.Token)) and response.Result.Token
            or (response.Result.Session and IsValueExist(response.Result.Session)) and response.Result.Session
            or response.Result.UserID
        NetworkResData:setUserLoginInfo({
            UserID = response.Result.UserID,
            LoginInfo = tok,
            PartnerId = tostring(response.Result.PartnerId or "1"),
        })
        if self.mOnCallback then
            self.mOnCallback(response.Result.UserID, loginInfo)
        end
    end
end

return RegisterLayer
