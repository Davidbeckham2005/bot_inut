--[[
文件名：RetrievePasswordLayer.lua
描述：Quên mật khẩu — xác thực OTP qua email (Brevo) & đổi mật khẩu
--]]

local RetrievePasswordLayer = class("RetrievePasswordLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        useBgAsParent = true,
        closeBtnImage = "c_15.png",
    }))
end)

local function cleanField(s)
    s = tostring(s or ""):gsub("%z", ""):gsub("\194\160", " "):gsub("\226\128\139", ""):gsub("\239\187\191", "")
    return s:match("^%s*(.-)%s*$") or ""
end

function RetrievePasswordLayer:ctor()
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    local w = self.mParentSize.width
    local h = self.mParentSize.height
    self.mCloseButton:setPosition(cc.p(w - 28, h - 28))
    self.mOtpCooldown = 0
    self.mCooldownAction = nil

    local lblLayerTitle = ui.newLabel({
        text = "Quên Mật Khẩu",
        x = w * 0.5,
        y = h - 46,
        font = _FONT_TITLE,
        size = 32,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    self.mParentLayer:addChild(lblLayerTitle)

    local function addRowLabel(txt, yPos)
        local lbl = ui.newLabel({
            text = txt,
            size = 21,
            x = 42,
            y = yPos,
            font = _FONT_TITLE,
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
            align = ui.TEXT_ALIGN_LEFT,
        })
        lbl:setAnchorPoint(cc.p(0, 0.5))
        self.mParentLayer:addChild(lbl)
        return lbl
    end

    -- Row 1: Email + Send OTP button
    local yEmail = h - 122
    addRowLabel("Email:", yEmail)
    self.mEmailEditBox = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(230, 44),
        x = 248,
        y = yEmail,
        fontColor = ColorList.ccBlack,
    })
    self.mEmailEditBox:setPlaceHolder("Nhập email đăng ký")
    self.mParentLayer:addChild(self.mEmailEditBox)

    self.mBtnSendOtp = ui.newButton({
        normalImage = "c_7.png",
        text = "Gửi OTP",
        fontSize = 18,
        size = cc.size(120, 44),
        position = cc.p(w - 92, yEmail),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:onClickSendOtp()
        end,
    })
    self.mParentLayer:addChild(self.mBtnSendOtp)

    -- Row 2: OTP 6 digits
    local yOtp = h - 186
    addRowLabel("Mã OTP:", yOtp)
    self.mOtpEditBox = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(362, 44),
        x = 314,
        y = yOtp,
        fontColor = ColorList.ccBlack,
    })
    self.mOtpEditBox:setPlaceHolder("Nhập mã OTP 6 số gửi về email")
    self.mParentLayer:addChild(self.mOtpEditBox)

    -- Row 3: New Password
    local yPwd = h - 250
    addRowLabel("MK mới:", yPwd)
    self.mNewPwdEditBox = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(362, 44),
        x = 314,
        y = yPwd,
        fontColor = ColorList.ccBlack,
    })
    self.mNewPwdEditBox:setPlaceHolder("Mật khẩu mới (6~20 ký tự)")
    self.mNewPwdEditBox:setInputFlag(0)
    self.mParentLayer:addChild(self.mNewPwdEditBox)

    -- Row 4: Confirm New Password
    local yConfirm = h - 314
    addRowLabel("Nhập lại:", yConfirm)
    self.mConfirmPwdEditBox = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(362, 44),
        x = 314,
        y = yConfirm,
        fontColor = ColorList.ccBlack,
    })
    self.mConfirmPwdEditBox:setPlaceHolder("Nhập lại mật khẩu mới")
    self.mConfirmPwdEditBox:setInputFlag(0)
    self.mParentLayer:addChild(self.mConfirmPwdEditBox)

    -- Status hint
    self.mLblInfo = ui.newLabel({
        text = "Bấm Gửi OTP để nhận mã 6 số qua email (kiểm tra cả Hộp thư rác / Spam).",
        size = 18,
        x = w * 0.5,
        y = h - 372,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
        dimensions = cc.size(w - 76, 0),
    })
    self.mParentLayer:addChild(self.mLblInfo)

    -- Confirm Reset button
    self.mButtonConfirm = ui.newButton({
        normalImage = "c_7.png",
        text = "Xác nhận đổi MK",
        fontSize = 22,
        size = cc.size(220, 52),
        position = cc.p(w * 0.5, 76),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:onClickConfirmReset()
        end,
    })
    self.mParentLayer:addChild(self.mButtonConfirm)
end

function RetrievePasswordLayer:startOtpCooldown(seconds)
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

function RetrievePasswordLayer:onClickSendOtp()
    if self.mSendingOtp then
        return
    end
    if self.mOtpCooldown > 0 then
        ui.showFlashView({parent = self, image = nil, text = string.format("Vui lòng đợi %d giây trước khi gửi lại!", self.mOtpCooldown)})
        return
    end
    local emailTxt = cleanField(self.mEmailEditBox:getText())
    if not matchEmailAddress(emailTxt) then
        ui.showFlashView({parent = self, image = nil, text = "Vui lòng nhập đúng địa chỉ email đã đăng ký!"})
        return
    end
    self.mSendingOtp = true
    local AccountManage = require("Login.AccountManage")
    LoadingWait:begin(self)
    AccountManage:requestSendResetOtp(handler(self, self.onResponseSendOtp), emailTxt)
end

function RetrievePasswordLayer:onResponseSendOtp(response)
    LoadingWait:ends()
    self.mSendingOtp = false
    if tolua.isnull(self) then return end
    if response and response.State == 1 then
        local cd = (type(response.Result) == "table" and tonumber(response.Result.Cooldown)) or 60
        self:startOtpCooldown(cd)
        if self.mLblInfo and not tolua.isnull(self.mLblInfo) then
            self.mLblInfo:setString("Đã gửi mã OTP 6 số về email! Mã có hiệu lực trong 5 phút.")
        end
        ui.showFlashView({parent = self, image = nil, text = response.Message or "Đã gửi mã OTP về email!"})
    end
end

function RetrievePasswordLayer:onClickConfirmReset()
    local emailTxt = cleanField(self.mEmailEditBox:getText())
    local otpTxt = cleanField(self.mOtpEditBox:getText())
    local newPwd = cleanField(self.mNewPwdEditBox:getText())
    local confirmPwd = cleanField(self.mConfirmPwdEditBox:getText())

    if not matchEmailAddress(emailTxt) then
        ui.showFlashView({parent = self, image = nil, text = "Vui lòng nhập đúng địa chỉ email đã đăng ký!"})
        return
    end
    if not otpTxt:match("^%d%d%d%d%d%d$") then
        ui.showFlashView({parent = self, image = nil, text = "Vui lòng nhập đúng mã OTP gồm 6 chữ số!"})
        return
    end
    if #newPwd < 6 or #newPwd > 20 then
        ui.showFlashView({parent = self, image = nil, text = "Mật khẩu mới phải từ 6 đến 20 ký tự!"})
        return
    end
    if newPwd ~= confirmPwd then
        ui.showFlashView({parent = self, image = nil, text = "Hai lần nhập mật khẩu mới không khớp!"})
        return
    end

    self.mResetEmail = emailTxt
    local AccountManage = require("Login.AccountManage")
    LoadingWait:begin(self)
    AccountManage:requestResetPasswordByOtp(handler(self, self.onResponseResetPassword), emailTxt, otpTxt, newPwd)
end

function RetrievePasswordLayer:onResponseResetPassword(response)
    LoadingWait:ends()
    if response and response.State == 1 then
        if LocalData and type(LocalData.resetPassword) == "function" and self.mResetEmail then
            pcall(function() LocalData:resetPassword(self.mResetEmail) end)
        end
        ui.showFlashView({
            parent = self,
            image = nil,
            text = response.Message or "Đổi mật khẩu thành công! Vui lòng đăng nhập lại.",
            callback = function()
                if not tolua.isnull(self) then
                    self:removeFromParent()
                end
            end,
        })
    end
end

return RetrievePasswordLayer
