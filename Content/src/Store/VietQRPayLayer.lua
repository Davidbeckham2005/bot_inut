--[[
    文件名：VietQRPayLayer.lua
    描述：Popup thanh toán VietQR tự động (SePay / PayOS) hiển thị trực tiếp trong game
         - Vẽ mã VietQR chuẩn NAPAS bằng cc.DrawNode (hoạt động 100% đồng nhất trên Web, iOS .ipa, Android .apk, Windows .exe)
         - Tự động kiểm tra trạng thái đơn mỗi 3 giây, nhận tiền là cộng Kim Cương + VIP ngay tại chỗ
         - Hỗ trợ mở trang Web Nạp (nap.html?order=...) để lưu ảnh QR trên điện thoại
--]]

local VietQRPayLayer = class("VietQRPayLayer", function()
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 200))
    ui.registerSwallowTouch({ node = layer })
    return layer
end)

local function c4f(r, g, b, a)
    return cc.c4f((r or 0) / 255, (g or 0) / 255, (b or 0) / 255, (a == nil and 255 or a) / 255)
end

local function buildRoundedVerts(x, y, w, h, radius, opts)
    opts = opts or {}
    local segs = opts.segs or 8
    local r = math.max(0, math.min(radius or 0, w * 0.5, h * 0.5))
    local rTL = opts.bottomOnly and 0 or r
    local rTR = opts.bottomOnly and 0 or r
    local rBR = opts.topOnly and 0 or r
    local rBL = opts.topOnly and 0 or r
    local verts = {}
    local function addArc(cx, cy, rad, a0, a1)
        if rad <= 0.5 then
            verts[#verts + 1] = cc.p(cx, cy)
            return
        end
        for i = 0, segs do
            local ang = a0 + (a1 - a0) * (i / segs)
            verts[#verts + 1] = cc.p(cx + math.cos(ang) * rad, cy + math.sin(ang) * rad)
        end
    end
    addArc(x + w - rBR, y + rBR, rBR, -math.pi * 0.5, 0)
    addArc(x + w - rTR, y + h - rTR, rTR, 0, math.pi * 0.5)
    addArc(x + rTL, y + h - rTL, rTL, math.pi * 0.5, math.pi)
    addArc(x + rBL, y + rBL, rBL, math.pi, math.pi * 1.5)
    return verts
end

local function drawRoundedOn(dn, x, y, w, h, radius, fillColor, borderW, borderColor, opts)
    if not dn or w <= 0 or h <= 0 then return end
    local verts = buildRoundedVerts(x, y, w, h, radius, opts)
    local n = #verts
    if n < 3 then return end
    local bw = tonumber(borderW) or 0
    if fillColor and bw > 0 and borderColor then
        if type(dn.drawPolygon) == "function" then
            local ok = pcall(dn.drawPolygon, dn, verts, n, fillColor, bw, borderColor)
            if ok then return end
        end
        if type(dn.drawSolidPoly) == "function" then pcall(dn.drawSolidPoly, dn, verts, n, fillColor) end
        if type(dn.drawPoly) == "function" then
            if dn.setLineWidth then pcall(dn.setLineWidth, dn, bw) end
            pcall(dn.drawPoly, dn, verts, n, true, borderColor)
        end
    elseif fillColor then
        if type(dn.drawSolidPoly) == "function" then
            pcall(dn.drawSolidPoly, dn, verts, n, fillColor)
        elseif type(dn.drawPolygon) == "function" then
            pcall(dn.drawPolygon, dn, verts, n, fillColor, 0, fillColor)
        end
    elseif bw > 0 and borderColor and type(dn.drawPoly) == "function" then
        if dn.setLineWidth then pcall(dn.setLineWidth, dn, bw) end
        pcall(dn.drawPoly, dn, verts, n, true, borderColor)
    end
end

local function addRoundedBox(parent, x, y, w, h, r, fillC, bw, borderC, opts, z)
    if cc.DrawNode and type(cc.DrawNode.create) == "function" then
        local dn = cc.DrawNode:create()
        if dn then
            drawRoundedOn(dn, x, y, w, h, r, fillC, bw, borderC, opts)
            parent:addChild(dn, z or 0)
            return dn
        end
    end
    return nil
end

local function createPillBtn(text, w, h, fontSize, fillC, borderC, onClick)
    local btn = ccui.Layout:create()
    btn:setContentSize(cc.size(w, h))
    btn:setAnchorPoint(cc.p(0.5, 0.5))
    btn:setTouchEnabled(true)
    local r = h * 0.5
    local dn = cc.DrawNode and cc.DrawNode:create()
    if dn then
        drawRoundedOn(dn, 0, -2, w, h, r, c4f(18, 12, 8, 120), 0, nil)
        drawRoundedOn(dn, 0, 0, w, h, r, fillC, 1.8, borderC)
        drawRoundedOn(dn, 6, h * 0.52, w - 12, h * 0.34, h * 0.17, c4f(255, 255, 255, 55), 0, nil)
        btn:addChild(dn)
    end
    local lbl = ui.newLabel({
        text         = text,
        size         = fontSize,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    lbl:setPosition(cc.p(w * 0.5, h * 0.5))
    btn:addChild(lbl)
    if onClick and btn.addClickEventListener then
        btn:addClickEventListener(onClick)
    end
    return btn
end

local function fmtVnd(amount)
    local n = math.floor(tonumber(amount) or 0)
    local s = tostring(n)
    local out = s
    while true do
        local nextOut, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1.%2")
        out = nextOut
        if k == 0 then break end
    end
    return out .. " đ"
end

local function fmtNum(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s
    while true do
        local nextOut, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1.%2")
        out = nextOut
        if k == 0 then break end
    end
    return out
end

local function openExternalUrl(url)
    if not url or url == "" then return false end
    local ok = false
    if cc.Application and cc.Application.getInstance then
        local app = cc.Application:getInstance()
        if app and type(app.openURL) == "function" then
            ok = pcall(app.openURL, app, url)
        end
    end
    if not ok and IPlatform and IPlatform.getInstance then
        local plat = IPlatform:getInstance()
        if plat and type(plat.openURL) == "function" then
            ok = pcall(plat.openURL, plat, url)
        end
    end
    return ok
end

-- Vẽ ma trận QR chuẩn trên nền trắng bằng cc.DrawNode (gom run ngang để ít draw-op, nét căng đa nền tảng)
local function createQrMatrixNode(qrMatrix, boxSize)
    local container = cc.Node:create()
    container:setContentSize(cc.size(boxSize, boxSize))

    local dn = cc.DrawNode and cc.DrawNode:create()
    if not dn then return container end
    container:addChild(dn)

    -- Nền trắng bo tròn có viền vàng cổ
    drawRoundedOn(dn, 0, 0, boxSize, boxSize, 14, c4f(255, 255, 255, 255), 2, c4f(212, 166, 86, 235))

    if type(qrMatrix) ~= "table" or type(qrMatrix.rows) ~= "table" or #qrMatrix.rows == 0 then
        return container
    end

    local n = tonumber(qrMatrix.size) or #qrMatrix.rows
    if n <= 0 then return container end

    local quiet = 2
    local pad = 12
    local usable = boxSize - pad * 2
    local cell = usable / (n + quiet * 2)
    local originX = pad + quiet * cell
    local originY = pad + quiet * cell
    local black = c4f(18, 16, 14, 255)

    -- Vẽ gộp từng đoạn màu đen liên tiếp trên mỗi hàng (giảm ~65% số drawSolidRect!)
    for rowIdx = 1, n do
        local rowStr = qrMatrix.rows[rowIdx]
        if type(rowStr) == "string" then
            local yTop = originY + (n - rowIdx + 1) * cell
            local yBot = originY + (n - rowIdx) * cell
            local col = 1
            while col <= n do
                if string.byte(rowStr, col) == 49 then -- '1'
                    local runEnd = col
                    while runEnd < n and string.byte(rowStr, runEnd + 1) == 49 do
                        runEnd = runEnd + 1
                    end
                    local x1 = originX + (col - 1) * cell
                    local x2 = originX + runEnd * cell
                    dn:drawSolidRect(cc.p(x1, yBot), cc.p(x2, yTop), black)
                    col = runEnd + 1
                else
                    col = col + 1
                end
            end
        end
    end

    return container
end

function VietQRPayLayer:ctor(params)
    params = params or {}
    self.mOrder = params.order or {}
    self.mOnSuccess = params.onSuccess
    self.mOnClose = params.onClose
    self.mPolling = false
    self.mFinished = false
    self.mPollEntry = nil
    self.mTickEntry = nil
    self.mStartTime = os.time()

    local expireAt = tonumber(self.mOrder.ExpireAt) or 0
    local createdAt = tonumber(self.mOrder.CreatedAt) or 0
    local ttl = (expireAt > createdAt) and (expireAt - createdAt) or 900
    self.mExpireLocal = self.mStartTime + math.max(60, math.min(3600, ttl))

    local w, h = 900, 540
    local headerH = 52
    self.mBgSize = cc.size(w, h)

    local panel = cc.Node:create()
    panel:setContentSize(self.mBgSize)
    panel:setAnchorPoint(cc.p(0.5, 0.5))
    panel:ignoreAnchorPointForPosition(false)
    panel:setPosition(cc.p(Adapter.SafeCx or display.cx, Adapter.SafeCy or display.cy))
    panel:setScale((Adapter.fitSafeScale and Adapter.fitSafeScale(w, h)) or Adapter.MinScale)
    self:addChild(panel)
    self.mPanel = panel

    -- Khung cuộn giấy InuYasha bo tròn
    local bgDn = cc.DrawNode and cc.DrawNode:create()
    if bgDn then
        drawRoundedOn(bgDn, 4, -5, w, h, 24, c4f(14, 7, 3, 125), 0, nil)
        drawRoundedOn(bgDn, 0, 0, w, h, 22, c4f(64, 35, 21, 255), 2.5, c4f(26, 13, 6, 255))
        drawRoundedOn(bgDn, 3.5, 3.5, w - 7, h - 7, 19, c4f(216, 170, 90, 255), 0, nil)
        drawRoundedOn(bgDn, 6, 6, w - 12, h - 12, 16.5, c4f(252, 243, 223, 255), 0, nil)
        local hdrY = h - 6 - headerH
        drawRoundedOn(bgDn, 6, hdrY, w - 12, headerH, 16.5, c4f(96, 52, 34, 255), 0, nil, { topOnly = true })
        drawRoundedOn(bgDn, 8, h - 8 - 22, w - 16, 22, 14.5, c4f(132, 76, 50, 125), 0, nil, { topOnly = true })
        drawRoundedOn(bgDn, 6, hdrY - 2, w - 12, 3, 1.5, c4f(216, 170, 90, 240), 0, nil)
        panel:addChild(bgDn)
    end

    local hdrCenterY = h - 6 - headerH * 0.5
    local titleLbl = ui.newLabel({
        text         = "NẠP VIETQR TỰ ĐỘNG 24/7",
        size         = 26,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    titleLbl:setPosition(cc.p(w * 0.5, hdrCenterY))
    panel:addChild(titleLbl)

    local closeBtn = ui.newButton({
        normalImage = "c_15.png",
        position    = cc.p(w - 28, hdrCenterY),
        clickAction = function()
            self:closeSelf()
        end,
    })
    panel:addChild(closeBtn, 10)

    -- ======================== CỘT TRÁI: MÃ VIETQR ========================
    local leftX = 24
    local leftW = 328
    local bodyBottom = 24
    local bodyH = h - headerH - 42

    addRoundedBox(panel, leftX, bodyBottom, leftW, bodyH, 16, c4f(242, 228, 198, 220), 1.4, c4f(198, 162, 106, 165))

    local qrTitle = ui.newLabel({
        text  = "QUÉT MÃ VIETQR ĐỂ THANH TOÁN",
        size  = 17,
        font  = _FONT_PANGWA,
        color = cc.c3b(122, 54, 26),
    })
    qrTitle:setPosition(cc.p(leftX + leftW * 0.5, bodyBottom + bodyH - 26))
    panel:addChild(qrTitle)

    local qrSize = 274
    local qrX = leftX + math.floor((leftW - qrSize) * 0.5)
    local qrY = bodyBottom + bodyH - 46 - qrSize

    local hasQr = (self.mOrder.BankConfigured ~= false) and type(self.mOrder.QrMatrix) == "table" and type(self.mOrder.QrMatrix.rows) == "table"
    if hasQr then
        local qrNode = createQrMatrixNode(self.mOrder.QrMatrix, qrSize)
        qrNode:setPosition(cc.p(qrX, qrY))
        panel:addChild(qrNode)
    else
        addRoundedBox(panel, qrX, qrY, qrSize, qrSize, 14, c4f(255, 252, 245, 255), 1.8, c4f(212, 152, 68, 230))
        local warnLbl = ui.newLabel({
            text       = "Chưa cấu hình STK\nngân hàng nhận VietQR!\n\nAdmin vào adnim.html\n→ Đối Soát Nạp & VIP\n→ Cấu Hình VietQR",
            size       = 17,
            font       = _FONT_PANGWA,
            color      = cc.c3b(168, 52, 34),
            align      = ui.TEXT_ALIGN_CENTER,
            valign     = ui.TEXT_VALIGN_CENTER,
            dimensions = cc.size(qrSize - 24, qrSize - 24),
        })
        warnLbl:setPosition(cc.p(qrX + qrSize * 0.5, qrY + qrSize * 0.5))
        panel:addChild(warnLbl)
    end

    local scanHint = ui.newLabel({
        text  = "Hỗ trợ mọi App Ngân Hàng · MoMo · ZaloPay",
        size  = 14,
        font  = _FONT_PANGWA,
        color = cc.c3b(96, 70, 44),
    })
    scanHint:setPosition(cc.p(leftX + leftW * 0.5, qrY - 22))
    panel:addChild(scanHint)

    -- Đếm ngược thời gian hết hạn
    addRoundedBox(panel, leftX + 24, bodyBottom + 16, leftW - 48, 36, 18, c4f(104, 62, 36, 225), 1.3, c4f(226, 180, 96, 235))
    self.mTimerLbl = ui.newLabel({
        text         = "Hiệu lực đơn: 15:00",
        size         = 17,
        font         = _FONT_PANGWA,
        color        = cc.c3b(255, 238, 162),
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    self.mTimerLbl:setPosition(cc.p(leftX + leftW * 0.5, bodyBottom + 34))
    panel:addChild(self.mTimerLbl)

    -- ======================== CỘT PHẢI: THÔNG TIN CHUYỂN KHOẢN ========================
    local rightX = leftX + leftW + 18
    local rightW = w - rightX - 24

    -- Thẻ gói nạp & phần thưởng
    local packCardH = 92
    local packCardY = bodyBottom + bodyH - packCardH
    addRoundedBox(panel, rightX, packCardY, rightW, packCardH, 14, c4f(248, 222, 148, 95), 1.6, c4f(218, 158, 48, 220))

    local prodTitle = tostring(self.mOrder.ProductLabel or (self.mOrder.IsMonthCard and "Thẻ Tháng" or "Gói Kim Cương"))
    local packLbl = ui.newLabel({
        text  = prodTitle,
        size  = 22,
        font  = _FONT_PANGWA,
        color = cc.c3b(76, 36, 16),
    })
    packLbl:setAnchorPoint(cc.p(0, 0.5))
    packLbl:setPosition(cc.p(rightX + 16, packCardY + packCardH - 26))
    panel:addChild(packLbl)

    local totalDia = tonumber(self.mOrder.TotalDiamond) or 0
    local rewardStr = string.format("Nhận: +%s Kim Cương", fmtNum(totalDia))
    if self.mOrder.IsFirstDouble then
        rewardStr = rewardStr .. "  (x2 Lần Đầu!)"
    elseif self.mOrder.IsMonthCard then
        rewardStr = string.format("Kích hoạt 30 ngày + Nhận ngay %s KC", fmtNum(totalDia))
    end
    local rewLbl = ui.newLabel({
        text  = rewardStr,
        size  = 16,
        font  = _FONT_PANGWA,
        color = cc.c3b(20, 128, 52),
    })
    rewLbl:setAnchorPoint(cc.p(0, 0.5))
    rewLbl:setPosition(cc.p(rightX + 16, packCardY + 26))
    if rewLbl:getContentSize().width > (rightW - 32) then
        rewLbl:setScale((rightW - 32) / rewLbl:getContentSize().width)
    end
    panel:addChild(rewLbl)

    -- Bảng chi tiết chuyển khoản
    local infoCardH = 220
    local infoCardY = packCardY - 12 - infoCardH
    addRoundedBox(panel, rightX, infoCardY, rightW, infoCardH, 14, c4f(255, 251, 240, 240), 1.3, c4f(198, 162, 108, 175))

    local rows = {
        { label = "Ngân hàng:", value = tostring(self.mOrder.BankName or self.mOrder.BankCode or "Chưa cấu hình"), color = cc.c3b(58, 38, 22) },
        { label = "Số tài khoản:", value = tostring(self.mOrder.AccountNo ~= "" and self.mOrder.AccountNo or "---"), color = cc.c3b(32, 82, 148) },
        { label = "Chủ tài khoản:", value = tostring(self.mOrder.AccountName ~= "" and self.mOrder.AccountName or "---"), color = cc.c3b(58, 38, 22) },
        { label = "Số tiền:", value = fmtVnd(self.mOrder.AmountVnd or 0), color = cc.c3b(198, 36, 30), big = true },
    }
    for i, r in ipairs(rows) do
        local ry = infoCardY + infoCardH - 26 - (i - 1) * 36
        local l = ui.newLabel({
            text  = r.label,
            size  = 17,
            font  = _FONT_PANGWA,
            color = cc.c3b(110, 82, 54),
        })
        l:setAnchorPoint(cc.p(0, 0.5))
        l:setPosition(cc.p(rightX + 16, ry))
        panel:addChild(l)

        local v = ui.newLabel({
            text  = r.value,
            size  = r.big and 22 or 18,
            font  = _FONT_PANGWA,
            color = r.color,
        })
        v:setAnchorPoint(cc.p(1, 0.5))
        v:setPosition(cc.p(rightX + rightW - 16, ry))
        if v:getContentSize().width > (rightW - 155) then
            v:setScale((rightW - 155) / v:getContentSize().width)
        end
        panel:addChild(v)
    end

    -- Ô nội dung chuyển khoản nổi bật
    local memoBoxY = infoCardY + 14
    local memoBoxH = 54
    addRoundedBox(panel, rightX + 12, memoBoxY, rightW - 24, memoBoxH, 12, c4f(255, 232, 164, 210), 1.6, c4f(218, 126, 26, 235))

    local memoTitle = ui.newLabel({
        text  = "Nội dung CK (bắt buộc giữ nguyên):",
        size  = 14,
        font  = _FONT_PANGWA,
        color = cc.c3b(122, 62, 18),
    })
    memoTitle:setAnchorPoint(cc.p(0, 0.5))
    memoTitle:setPosition(cc.p(rightX + 24, memoBoxY + memoBoxH - 15))
    panel:addChild(memoTitle)

    local payCode = tostring(self.mOrder.PayCode or self.mOrder.OrderId or "")
    local memoVal = ui.newLabel({
        text         = payCode,
        size         = 24,
        font         = _FONT_PANGWA,
        color        = cc.c3b(202, 34, 26),
        needOutLine  = true,
        outlineColor = cc.c3b(255, 250, 230),
    })
    memoVal:setAnchorPoint(cc.p(1, 0.5))
    memoVal:setPosition(cc.p(rightX + rightW - 24, memoBoxY + memoBoxH * 0.5))
    panel:addChild(memoVal)

    local memoSub = ui.newLabel({
        text  = "Tiền vào cộng KC tự động trong 2–5 giây!",
        size  = 13,
        font  = _FONT_PANGWA,
        color = cc.c3b(26, 126, 54),
    })
    memoSub:setAnchorPoint(cc.p(0, 0.5))
    memoSub:setPosition(cc.p(rightX + 24, memoBoxY + 14))
    panel:addChild(memoSub)

    -- Thanh trạng thái realtime
    local statusY = infoCardY - 12 - 42
    self.mStatusDn = addRoundedBox(panel, rightX, statusY, rightW, 42, 12, c4f(42, 134, 198, 42), 1.3, c4f(46, 126, 186, 165))
    self.mStatusLbl = ui.newLabel({
        text  = "Đang chờ bạn chuyển khoản VietQR...",
        size  = 17,
        font  = _FONT_PANGWA,
        color = cc.c3b(28, 92, 148),
    })
    self.mStatusLbl:setPosition(cc.p(rightX + rightW * 0.5, statusY + 21))
    panel:addChild(self.mStatusLbl)

    -- Hàng 3 nút hành động bo tròn
    local btnY = bodyBottom + 24
    local checkBtn = createPillBtn("Kiểm tra ngay", 168, 44, 18, c4f(42, 158, 68, 255), c4f(242, 206, 112, 245), function()
        self:checkOrderStatus(true)
    end)
    checkBtn:setPosition(cc.p(rightX + 86, btnY))
    panel:addChild(checkBtn)

    local webBtn = createPillBtn("Mở Web / Lưu QR", 184, 44, 18, c4f(198, 122, 28, 255), c4f(248, 218, 132, 245), function()
        local targetUrl = (self.mOrder.CheckoutUrl and self.mOrder.CheckoutUrl ~= "" and self.mOrder.CheckoutUrl)
            or self.mOrder.WebPayUrl
            or "https://inuyasha.onrender.com/nap.html"
        local opened = openExternalUrl(targetUrl)
        if opened then
            ui.showFlashView({ parent = self, text = "Đang mở trang thanh toán VietQR trên trình duyệt..." })
        else
            ui.showFlashView({ parent = self, text = "Truy cập: " .. targetUrl })
        end
    end)
    webBtn:setPosition(cc.p(rightX + 272, btnY))
    panel:addChild(webBtn)

    local closePill = createPillBtn("Đóng", 118, 44, 18, c4f(142, 82, 52, 245), c4f(218, 178, 116, 230), function()
        self:closeSelf()
    end)
    closePill:setPosition(cc.p(rightX + rightW - 60, btnY))
    panel:addChild(closePill)

    -- Bắt đầu polling tự động 3s + đếm ngược 1s
    self:registerScriptHandler(function(event)
        if event == "exit" then
            self:stopTimers()
        end
    end)
    self:startTimers()
end

function VietQRPayLayer:startTimers()
    local scheduler = cc.Director:getInstance():getScheduler()
    self.mTickEntry = scheduler:scheduleScriptFunc(function()
        if self.mFinished then return end
        local left = math.max(0, self.mExpireLocal - os.time())
        local mm = math.floor(left / 60)
        local ss = left % 60
        if self.mTimerLbl then
            self.mTimerLbl:setString(string.format("Hiệu lực đơn: %02d:%02d", mm, ss))
        end
        if left <= 0 then
            self.mFinished = true
            self:stopTimers()
            if self.mStatusLbl then
                self.mStatusLbl:setString("Đơn đã hết hạn — vui lòng tạo đơn mới!")
                self.mStatusLbl:setTextColor(cc.c4b(188, 44, 34, 255))
            end
        end
    end, 1.0, false)

    self.mPollEntry = scheduler:scheduleScriptFunc(function()
        if not self.mFinished then
            self:checkOrderStatus(false)
        end
    end, 3.0, false)
end

function VietQRPayLayer:stopTimers()
    local scheduler = cc.Director:getInstance():getScheduler()
    if self.mTickEntry then
        pcall(scheduler.unscheduleScriptEntry, scheduler, self.mTickEntry)
        self.mTickEntry = nil
    end
    if self.mPollEntry then
        pcall(scheduler.unscheduleScriptEntry, scheduler, self.mPollEntry)
        self.mPollEntry = nil
    end
end

function VietQRPayLayer:checkOrderStatus(isManual)
    if self.mPolling or self.mFinished then return end
    local code = self.mOrder.OrderId or self.mOrder.PayCode
    if not code or code == "" then return end
    self.mPolling = true
    if isManual and self.mStatusLbl then
        self.mStatusLbl:setString("Đang kiểm tra giao dịch với ngân hàng...")
    end

    HttpRequest("PlayerCharge", "CheckOrderStatus", { code }, function(response)
        self.mPolling = false
        if tolua and tolua.isnull and tolua.isnull(self) then return end
        if not response or response.Status ~= 0 or type(response.Value) ~= "table" then
            if isManual then
                ui.showFlashView({ parent = self, text = "Chưa ghi nhận chuyển khoản, thử lại sau vài giây!" })
            end
            return
        end

        local v = response.Value
        local st = tonumber(v.Status) or 0
        if st == 1 then
            self.mFinished = true
            self:stopTimers()
            local dia = tonumber(v.TotalDiamond) or tonumber(self.mOrder.TotalDiamond) or 0
            local vip = tonumber(v.CurrentVip) or tonumber(v.VipAfter) or 0
            if self.mStatusLbl then
                self.mStatusLbl:setString(string.format("NẠP THÀNH CÔNG! +%s Kim Cương · VIP %d", fmtNum(dia), vip))
                self.mStatusLbl:setTextColor(cc.c4b(18, 134, 52, 255))
            end
            if self.mTimerLbl then
                self.mTimerLbl:setString("GIAO DỊCH HOÀN TẤT")
            end
            ui.showFlashView({
                parent = self,
                text = string.format("Nạp thành công! +%s Kim Cương (VIP %d)", fmtNum(dia), vip),
            })
            if type(self.mOnSuccess) == "function" then
                pcall(self.mOnSuccess, v)
            end
        elseif st == -1 then
            self.mFinished = true
            self:stopTimers()
            if self.mStatusLbl then
                self.mStatusLbl:setString("Đơn nạp đã bị hủy.")
                self.mStatusLbl:setTextColor(cc.c4b(188, 44, 34, 255))
            end
        elseif st == -2 then
            self.mFinished = true
            self:stopTimers()
            if self.mStatusLbl then
                self.mStatusLbl:setString("Đơn đã hết hạn — vui lòng tạo đơn mới!")
                self.mStatusLbl:setTextColor(cc.c4b(188, 44, 34, 255))
            end
        else
            if isManual then
                local note = (v.ReconcileNote and v.ReconcileNote ~= "") and v.ReconcileNote
                    or "Chưa nhận được tiền — hệ thống sẽ tự cộng sau 2–5 giây khi CK xong!"
                if self.mStatusLbl then self.mStatusLbl:setString(note) end
                ui.showFlashView({ parent = self, text = note })
            end
        end
    end)
end

function VietQRPayLayer:closeSelf()
    self:stopTimers()
    if type(self.mOnClose) == "function" then
        pcall(self.mOnClose)
    end
    self:removeFromParent()
end

return VietQRPayLayer
