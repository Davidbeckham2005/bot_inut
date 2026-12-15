--[[
    文件名：System.SettingLayer.lua
    描述：游戏设置界面 (3 Tab: Hệ Thống | Đồ Họa & Âm | Chiến Đấu + Thanh chân trang ID/Phiên bản)
    创建人：xiaoxiang
    升级：InuYasha Cross-Platform Settings (Web / Windows / Android / iOS)
-- ]]

local SettingLayer = class("SettingLayer", function()
    local self
    self = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 140),
        title = TR("游戏设置"),
        bgImage = "c_139.png",
        closeBtnImage = "c_15.png",
        titlePos = cc.p(833 * 0.5, 631 - 48),
        closeBtnPos = cc.p(833 - 48, 631 - 46),
        onCloseCallback = function()
            self:removeFromParent()
        end
    })
    return self
end)

local updateFunction

local function getAppVersionText()
    if type(__host_get_app_version) == "function" then
        local ok, v = pcall(__host_get_app_version)
        if ok and type(v) == "string" and v ~= "" and v ~= "r0" then
            return v
        end
    end
    return "Mới nhất"
end

local function getPlatformLabel()
    if type(__host_get_platform_name) == "function" then
        local ok, p = pcall(__host_get_platform_name)
        if ok and type(p) == "string" and p ~= "" then
            return p
        end
    end
    return "Web"
end

local function getCurrentGfx()
    if type(__host_get_graphics_quality) == "function" then
        local ok, q = pcall(__host_get_graphics_quality)
        if ok and type(q) == "string" and q ~= "" then
            return q
        end
    end
    return "high"
end

local function getCurrentVfx()
    if type(__host_get_vfx_level) == "function" then
        local ok, v = pcall(__host_get_vfx_level)
        if ok and type(v) == "string" and v ~= "" then
            return v
        end
    end
    if LocalData and type(LocalData.getVfxMode) == "function" then
        return LocalData:getVfxMode()
    end
    return "full"
end

local function getCurrentDisplayRes()
    if type(__host_get_display_resolution) == "function" then
        local ok, r = pcall(__host_get_display_resolution)
        if ok and type(r) == "string" and r ~= "" then
            return r
        end
    end
    if LocalData and type(LocalData.getDisplayRes) == "function" then
        return LocalData:getDisplayRes()
    end
    return "auto"
end

local function getCurrentScreenScale()
    if type(__host_get_screen_scale) == "function" then
        local ok, s = pcall(__host_get_screen_scale)
        if ok and type(s) == "string" and s ~= "" then
            return s
        end
    end
    if LocalData and type(LocalData.getScreenScale) == "function" then
        return LocalData:getScreenScale()
    end
    return "100"
end

function SettingLayer:ctor()
    local w, h = self.mBgSize.width, self.mBgSize.height
    updateFunction = {}
    self.mTabNodes = {}
    self.mTabButtons = {}
    self.mTabScrolls = {}
    self.mActiveTab = 1
    self.mForceCustomPreset = (LocalData and type(LocalData.getGfxCustom) == "function" and LocalData:getGfxCustom()) == true

    local playerInfo = NetworkResData and NetworkResData.getPlayerInfo and NetworkResData:getPlayerInfo() or {}
    local serverInfo = NetworkResData and NetworkResData.getServerInfo and NetworkResData:getServerInfo(true) or {}
    local playerId = tostring(playerInfo.PlayerId or "N/A")
    local playerName = tostring(playerInfo.PlayerName or playerInfo.Name or "Người chơi")
    local playerLv = tostring(playerInfo.Lv or 1)
    local serverName = tostring(serverInfo.ServerName or "Máy chủ")

    local PRESET_CONFIGS = {
        low    = { fps = "low",    vfx = "off",  res = "0.75" },
        medium = { fps = "medium", vfx = "lite", res = "1.0"  },
        high   = { fps = "ultra",  vfx = "full", res = "1.5"  },
    }

    local function matchesAnyPreset()
        local fps = tostring(getCurrentGfx())
        local vfx = tostring(getCurrentVfx())
        local res = tostring(getCurrentDisplayRes())
        for key, cfg in pairs(PRESET_CONFIGS) do
            if fps == cfg.fps and vfx == cfg.vfx and res == cfg.res then
                return key
            end
        end
        return nil
    end

    local function getCurrentPreset()
        if self.mForceCustomPreset then
            return "custom"
        end
        return matchesAnyPreset() or "custom"
    end

    local function syncCustomModeAfterManualEdit()
        if not self.mForceCustomPreset and not matchesAnyPreset() then
            self.mForceCustomPreset = true
            if LocalData and type(LocalData.setGfxCustom) == "function" then
                LocalData:setGfxCustom(true)
            end
        end
    end

    local function allowScrollPropagation(btn)
        if btn then
            if btn.setSwallowTouches then pcall(btn.setSwallowTouches, btn, false) end
            if btn.setPropagateTouchEvents then pcall(btn.setPropagateTouchEvents, btn, true) end
        end
        return btn
    end

    -- Helper: create labeled text row
    local function addRowLabel(parent, text, x, y, size, color)
        local lbl = ui.newLabel({
            text = text,
            size = size or 22,
            color = color or ColorList.ccBlack,
            font = _FONT_LiSHU,
        })
        lbl:setAnchorPoint(cc.p(0, 0.5))
        lbl:setPosition(x, y)
        parent:addChild(lbl)
        return lbl
    end

    -- Helper: create scrollable container inside a tab (same dimensions on Web & Native)
    local SCROLL_X, SCROLL_Y, SCROLL_W, SCROLL_H = 55, 78, 722, 412
    local function createTabScroll(tabNode, totalH, tabId)
        local innerH = math.max(SCROLL_H, totalH)
        local sv = ccui.ScrollView:create()
        sv:setDirection(ccui.ScrollViewDir.vertical)
        sv:setContentSize(cc.size(SCROLL_W, SCROLL_H))
        sv:setInnerContainerSize(cc.size(SCROLL_W, innerH))
        sv:setPosition(cc.p(SCROLL_X, SCROLL_Y))
        if sv.setBounceEnabled then sv:setBounceEnabled(true) end
        if sv.setScrollBarEnabled then sv:setScrollBarEnabled(false) end
        if sv.setTouchEnabled then sv:setTouchEnabled(true) end
        tabNode:addChild(sv)
        if tabId then
            self.mTabScrolls[tabId] = sv
        end
        return sv, innerH
    end

    -- Helper: subtle parchment row card inside ScrollView
    local function addRowCard(parent, y, rowH, alpha)
        local hCard = rowH or 60
        local card = cc.LayerColor:create(cc.c4b(180, 145, 98, alpha or 34), SCROLL_W - 12, hCard)
        card:setPosition(6, y - hCard * 0.5)
        parent:addChild(card)
        return card
    end

    -- Helper: aligned column center positions across [200 .. 706]
    local GRID_COLS = {
        [4] = { size = cc.size(122, 48), fontSize = 20, xs = { 261, 389, 517, 645 } },
        [3] = { size = cc.size(162, 48), fontSize = 21, xs = { 281, 453, 625 } },
        [2] = { size = cc.size(246, 50), fontSize = 22, xs = { 323, 583 } },
    }

    -- Helper: create radio option group with crisp Scale9 alignment
    local function addOptionGroup(parent, options, y, btnScaleOrSize, fontSize, getter, onSelect)
        local btns = {}
        local isSize = type(btnScaleOrSize) == "table" and btnScaleOrSize.width and btnScaleOrSize.height
        for _, opt in ipairs(options) do
            local btn = ui.newButton({
                normalImage = "c_84.png",
                text = opt.label,
                color = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                fontSize = fontSize or 21,
                size = isSize and btnScaleOrSize or nil,
                position = cc.p(opt.x, y),
                clickAction = function()
                    onSelect(opt)
                    self:updateUserInteface()
                    if opt.toast and opt.toast ~= "" then
                        ui.showFlashView({ parent = self, text = opt.toast })
                    end
                end,
            })
            if not isSize then
                btn:setScale(btnScaleOrSize or 0.78)
            end
            allowScrollPropagation(btn)
            parent:addChild(btn)
            btns[opt.key] = btn
        end
        table.insert(updateFunction, { btns, function(map)
            local cur = getter()
            for key, btn in pairs(map) do
                local tex = (tostring(key) == tostring(cur)) and "c_7.png" or "c_84.png"
                if btn.loadTextures then
                    btn:loadTextures(tex, tex)
                end
            end
        end })
        return btns
    end

    -- Helper: build a cleanly aligned row using GRID_COLS[count]
    local function addGridOptionRow(parent, labelText, y, options, getter, onSelect, cardAlpha)
        addRowCard(parent, y, 60, cardAlpha)
        addRowLabel(parent, labelText, 18, y, 22, cc.c3b(68, 32, 10))
        local layout = GRID_COLS[#options] or GRID_COLS[4]
        local positioned = {}
        for i, opt in ipairs(options) do
            local item = {}
            for k, v in pairs(opt) do item[k] = v end
            item.x = item.x or layout.xs[i]
            table.insert(positioned, item)
        end
        return addOptionGroup(parent, positioned, y, layout.size, layout.fontSize, getter, onSelect)
    end

    -- =========================================================================
    -- 1. Thanh 3 Tab ở trên cùng (Hệ Thống | Đồ Họa & Âm | Chiến Đấu)
    -- =========================================================================
    local tabDefs = {
        { id = 1, label = "Hệ Thống",    x = w * 0.22 },
        { id = 2, label = "Đồ Họa & Âm", x = w * 0.50 },
        { id = 3, label = "Chiến Đấu",   x = w * 0.78 },
    }
    local tabY = h - 104
    for _, td in ipairs(tabDefs) do
        local tabNode = cc.Node:create()
        tabNode:setVisible(td.id == 1)
        self.mBgSprite:addChild(tabNode)
        self.mTabNodes[td.id] = tabNode

        local tBtn = ui.newButton({
            normalImage = td.id == 1 and "c_7.png" or "c_84.png",
            text = td.label,
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            fontSize = 23,
            size = cc.size(188, 52),
            position = cc.p(td.x, tabY),
            clickAction = function()
                self:switchTab(td.id)
            end,
        })
        self.mBgSprite:addChild(tBtn)
        self.mTabButtons[td.id] = tBtn
    end

    -- Top & Bottom thin divider lines
    local topDiv = cc.LayerColor:create(cc.c4b(120, 82, 52, 95), w - 124, 2)
    topDiv:setPosition(62, tabY - 33)
    self.mBgSprite:addChild(topDiv)

    local botDiv = cc.LayerColor:create(cc.c4b(120, 82, 52, 95), w - 124, 2)
    botDiv:setPosition(62, 74)
    self.mBgSprite:addChild(botDiv)

    -- =========================================================================
    -- 2. TAB 1: HỆ THỐNG (Tài khoản, Copy ID, Giftcode nhanh, Cập nhật, Cache)
    -- =========================================================================
    local t1 = self.mTabNodes[1]

    -- Khung thông tin tài khoản
    local infoCard = cc.LayerColor:create(cc.c4b(180, 145, 98, 52), w - 136, 102)
    infoCard:setPosition(68, 374)
    t1:addChild(infoCard)

    addRowLabel(t1, string.format("Nhân vật: %s  (Lv.%s)", playerName, playerLv), 84, 448, 22, cc.c3b(72, 34, 10))
    addRowLabel(t1, string.format("Máy chủ: %s", serverName), 445, 448, 22, cc.c3b(72, 34, 10))

    local idShort = #playerId > 28 and (string.sub(playerId, 1, 26) .. "...") or playerId
    addRowLabel(t1, "ID: " .. idShort, 84, 402, 21, cc.c3b(45, 45, 45))

    local copyIdBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Sao Chép ID",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 21,
        size = cc.size(164, 48),
        position = cc.p(w - 158, 402),
        clickAction = function()
            local ok = false
            if IPlatform and type(IPlatform.getInstance) == "function" then
                local inst = IPlatform:getInstance()
                if inst and type(inst.copyWords) == "function" then
                    local callOk, res = pcall(inst.copyWords, inst, playerId)
                    ok = callOk and (res ~= false)
                end
            end
            if ok then
                ui.showFlashView({ parent = self, text = "Đã sao chép ID: " .. playerId })
            else
                ui.showFlashView({ parent = self, text = "ID nhân vật: " .. playerId })
            end
        end,
    })
    t1:addChild(copyIdBtn)

    -- Nhập Giftcode nhanh
    local giftCard = cc.LayerColor:create(cc.c4b(180, 145, 98, 42), w - 136, 82)
    giftCard:setPosition(68, 280)
    t1:addChild(giftCard)

    addRowLabel(t1, "Giftcode:", 84, 321, 22, cc.c3b(72, 34, 10))

    local giftBox = ui.newEditBox({
        image = "c_71.png",
        size = cc.size(370, 48),
        fontSize = 22,
        fontColor = ColorList.ccBlack,
        placeHolder = "Nhập mã Giftcode...",
        listener = function() end,
    })
    giftBox:setAnchorPoint(cc.p(0, 0.5))
    giftBox:setPosition(195, 321)
    t1:addChild(giftBox)
    self.mGiftEditBox = giftBox

    local claimGiftBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Nhận Quà",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 21,
        size = cc.size(164, 48),
        position = cc.p(w - 158, 321),
        clickAction = function()
            local code = string.trim(tostring(giftBox:getText() or ""))
            if #code == 0 then
                ui.showFlashView({ parent = self, text = "Vui lòng nhập mã Giftcode!" })
                return
            end
            if not string.match(code, "^[%a%d_%-]+$") then
                ui.showFlashView({ parent = self, text = "Mã Giftcode không hợp lệ!" })
                return
            end
            LoadingWait:begin(self)
            HttpRequest("ActiveGift", "ActiveGift", { code }, function(event)
                LoadingWait:ends()
                if tolua.isnull(self) then return end
                if event and event.Status == 0 then
                    giftBox:setText("")
                    local okCtrl, Ctrl = pcall(require, "Common.Ctrl")
                    if okCtrl and Ctrl and type(Ctrl.showRewardList) == "function" and event.Value then
                        pcall(Ctrl.showRewardList, event.Value)
                    end
                    ui.showFlashView({ parent = self, text = "Đổi Giftcode thành công!" })
                end
            end)
        end,
    })
    t1:addChild(claimGiftBtn)

    -- Hàng nút Hệ Thống: Kiểm Tra Cập Nhật / Xóa Cache / Khôi Phục Mặc Định
    local checkUpdateBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Cập Nhật",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 22,
        size = cc.size(188, 54),
        position = cc.p(w * 0.23, 224),
        clickAction = function()
            local curVer = getAppVersionText()
            local platLabel = getPlatformLabel()
            self._rebootTriggered = false
            local hadPendingRebootVer = (_G.__INU_PENDING_SOFT_REBOOT_VER__ and _G.__INU_PENDING_SOFT_REBOOT_VER__ ~= "")
                and tostring(_G.__INU_PENDING_SOFT_REBOOT_VER__) or nil

            if type(__host_check_update_now) == "function" then
                pcall(__host_check_update_now)
            end
            ui.showFlashView({ parent = self, text = "Đang kiểm tra cập nhật (hiện tại: " .. curVer .. ")..." })

            if self._otaPollNode and not tolua.isnull(self._otaPollNode) then
                self._otaPollNode:stopAllActions()
            else
                self._otaPollNode = cc.Node:create()
                self:addChild(self._otaPollNode)
            end

            -- Branch A: Native C++ (Windows EXE / Android APK / iOS IPA)
            if _G.__INU_NATIVE_CPP__ and type(_G.InuOta) == "table" and type(_G.InuOta.getProgress) == "function" then
                local ticks = 0
                local checkStartedAt = os.clock()
                local function triggerSoftRebootSafe(targetVer, flashMsg)
                    if self._rebootTriggered then return end
                    self._rebootTriggered = true
                    self._otaPollNode:stopAllActions()
                    if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                        self.mFooterRight:setString("Đang nạp lại bản " .. targetVer .. "...")
                    end
                    if type(_G.__INU_TRIGGER_SOFT_REBOOT__) == "function" then
                        ui.showFlashView({ parent = self, text = flashMsg })
                        self._otaPollNode:runAction(cc.Sequence:create(
                            cc.DelayTime:create(0.55),
                            cc.CallFunc:create(function()
                                pcall(_G.__INU_TRIGGER_SOFT_REBOOT__, targetVer, "Đang nạp bản cập nhật " .. targetVer .. "...")
                            end)
                        ))
                    else
                        if type(_G.__INU_SAFE_APPLY_OTA_MODULES__) == "function" then
                            pcall(_G.__INU_SAFE_APPLY_OTA_MODULES__, true)
                        elseif type(_G.InuOta.applySearchPaths) == "function" then
                            pcall(_G.InuOta.applySearchPaths)
                        end
                        ui.showFlashView({ parent = self, text = "Đã cập nhật " .. targetVer .. "!" })
                    end
                end
                local function pollOnce()
                    if tolua.isnull(self) or not self._otaPollNode or tolua.isnull(self._otaPollNode) then return end
                    ticks = ticks + 1
                    local okP, p = pcall(_G.InuOta.getProgress)
                    if not okP or type(p) ~= "table" then
                        self._otaPollNode:stopAllActions()
                        return
                    end
                    local st = tonumber(p.state) or 0
                    local rv = tostring(p.remoteVersion or "")
                    local lv = tostring(p.localVersion or "")
                    local verShow = (rv ~= "" and rv ~= "r0") and rv or ((lv ~= "" and lv ~= "r0") and lv or curVer)
                    -- Guard against reading a stale state==5 left over from an earlier boot check during the first 0.6s
                    if st == 5 and (os.clock() - checkStartedAt) < 0.6 and tostring(_G.__INU_NATIVE_OTA_REBOOTED_VER__ or "") == verShow then
                        return
                    end
                    if st == 2 or st == 3 then
                        local doneF = tonumber(p.completedFiles) or 0
                        local totalF = tonumber(p.totalFiles) or 0
                        if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                            self.mFooterRight:setString(string.format("Đang tải %s (%d/%d)...", verShow, doneF, totalF))
                        end
                        if ticks >= 240 then
                            self._otaPollNode:stopAllActions()
                            ui.showFlashView({ parent = self, text = "Tải cập nhật mất quá lâu, vui lòng thử lại sau." })
                        end
                    elseif st == 5 then
                        if verShow ~= "" then
                            _G.__INU_NATIVE_OTA_APPLIED_VER__ = verShow
                        end
                        _G.__INU_PENDING_SOFT_REBOOT_VER__ = nil
                        triggerSoftRebootSafe(verShow, "Đã tải xong " .. verShow .. "! Đang tự nạp lại game...")
                        return
                    elseif st == 4 then
                        self._otaPollNode:stopAllActions()
                        if hadPendingRebootVer and type(_G.__INU_TRIGGER_SOFT_REBOOT__) == "function" then
                            _G.__INU_PENDING_SOFT_REBOOT_VER__ = nil
                            triggerSoftRebootSafe(hadPendingRebootVer, "Đang nạp bản cập nhật " .. hadPendingRebootVer .. "...")
                            return
                        end
                        if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                            self.mFooterRight:setString(string.format("Phiên bản: %s (%s)", getAppVersionText(), platLabel))
                        end
                        ui.showFlashView({ parent = self, text = "Đã là phiên bản mới nhất (" .. verShow .. ")!" })
                        return
                    elseif st == 6 or ticks >= 60 then
                        self._otaPollNode:stopAllActions()
                        if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                            self.mFooterRight:setString(string.format("Phiên bản: %s (%s)", getAppVersionText(), platLabel))
                        end
                        ui.showFlashView({ parent = self, text = "Chưa kiểm tra được bản mới, vui lòng thử lại sau." })
                        return
                    end
                end
                self._otaPollNode:runAction(cc.RepeatForever:create(cc.Sequence:create(
                    cc.DelayTime:create(0.5),
                    cc.CallFunc:create(pollOnce)
                )))
                return
            end

            -- Branch B: Web / iOS PWA / Capacitor / Electron — poll __host_get_update_check_progress
            if type(__host_get_update_check_progress) == "function" then
                local ticks = 0
                local function pollWebOnce()
                    if tolua.isnull(self) or not self._otaPollNode or tolua.isnull(self._otaPollNode) then return end
                    ticks = ticks + 1
                    local okW, _pct, done, reloading, stage, msg = pcall(__host_get_update_check_progress)
                    if not okW then
                        self._otaPollNode:stopAllActions()
                        return
                    end
                    if type(msg) == "string" and msg ~= "" and self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                        self.mFooterRight:setString(msg)
                    end
                    if reloading then
                        self._otaPollNode:stopAllActions()
                        ui.showFlashView({ parent = self, text = (msg and msg ~= "") and msg or "Đang nạp bản cập nhật mới..." })
                        return
                    end
                    if done then
                        self._otaPollNode:stopAllActions()
                        local verNow = getAppVersionText()
                        if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                            self.mFooterRight:setString(string.format("Phiên bản: %s (%s)", verNow, platLabel))
                        end
                        if stage == "up_to_date" then
                            ui.showFlashView({ parent = self, text = "Đã là phiên bản mới nhất (" .. verNow .. ")!" })
                        elseif stage == "offline" then
                            ui.showFlashView({ parent = self, text = "Chưa kiểm tra được bản mới, vui lòng thử lại sau." })
                        else
                            ui.showFlashView({ parent = self, text = (msg and msg ~= "") and msg or ("Phiên bản hiện tại: " .. verNow) })
                        end
                        return
                    end
                    if ticks >= 120 then
                        self._otaPollNode:stopAllActions()
                        if self.mFooterRight and not tolua.isnull(self.mFooterRight) then
                            self.mFooterRight:setString(string.format("Phiên bản: %s (%s)", getAppVersionText(), platLabel))
                        end
                        ui.showFlashView({ parent = self, text = "Kiểm tra cập nhật hết thời gian, vui lòng thử lại sau." })
                    end
                end
                self._otaPollNode:runAction(cc.RepeatForever:create(cc.Sequence:create(
                    cc.DelayTime:create(0.4),
                    cc.CallFunc:create(pollWebOnce)
                )))
            end
        end,
    })
    t1:addChild(checkUpdateBtn)

    local clearCacheBtn = ui.newButton({
        normalImage = "c_84.png",
        text = "Xóa Cache",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 22,
        size = cc.size(188, 54),
        position = cc.p(w * 0.50, 224),
        clickAction = function()
            if type(__host_clear_cache_now) == "function" then
                pcall(__host_clear_cache_now)
            end
            local plat = getPlatformLabel()
            if plat == "Web" then
                ui.showFlashView({ parent = self, text = "Đang xóa bộ nhớ đệm và tải lại..." })
            else
                ui.showFlashView({ parent = self, text = "Đã dọn dẹp bộ nhớ đệm tài nguyên!" })
            end
        end,
    })
    t1:addChild(clearCacheBtn)

    local defaultBtn = ui.newButton({
        normalImage = "c_84.png",
        text = "Mặc Định",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 22,
        size = cc.size(188, 54),
        position = cc.p(w * 0.77, 224),
        clickAction = function()
            self.mForceCustomPreset = false
            LocalData:restoreSetting()
            if type(__host_set_graphics_quality) == "function" then
                pcall(__host_set_graphics_quality, "default")
            end
            self:updateUserInteface()
            ui.showFlashView({ parent = self, text = "Đã khôi phục toàn bộ cài đặt mặc định!" })
        end,
    })
    t1:addChild(defaultBtn)

    -- Nút Đổi Tài Khoản / Đăng Xuất
    local switchAccBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "Đổi TK / Đăng Xuất",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 21,
        size = cc.size(250, 54),
        position = cc.p(w * 0.50, 140),
        clickAction = function()
            local okLayer, AccLayer = pcall(require, "System.AccountSwitchLayer")
            if okLayer and AccLayer then
                self:addChild(AccLayer.new())
            else
                ServerInfo:setLoginInfo()
                ServerInfo:setServerListInfo()
                game.replaceRootScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0)
            end
        end,
    })
    t1:addChild(switchAccBtn)

    -- =========================================================================
    -- 3. TAB 2: ĐỒ HỌA & ÂM THANH (Scrollable, nút lớn, gióng hàng Thấp -> Cao)
    -- =========================================================================
    local t2 = self.mTabNodes[2]
    local totalH2 = 768
    local sv2, innerH2 = createTabScroll(t2, totalH2, 2)

    -- Tiêu đề nhóm 1 + gợi ý cuộn
    addRowLabel(sv2, "CẤU HÌNH ĐỒ HỌA", 14, innerH2 - 22, 20, cc.c3b(122, 54, 14))
    local scrollHint = ui.newLabel({
        text = "Vuốt lên / xuống để xem thêm",
        size = 18,
        color = cc.c3b(118, 68, 28),
        font = _FONT_LiSHU,
    })
    scrollHint:setAnchorPoint(cc.p(1, 0.5))
    scrollHint:setPosition(SCROLL_W - 14, innerH2 - 22)
    sv2:addChild(scrollHint)

    -- Hàng 1 (Đầu hàng): Cài Đặt Chung (Thấp | Trung | Cao | Tùy Chỉnh)
    addGridOptionRow(sv2, "Cài Đặt Chung:", innerH2 - 68, {
        { key = "low",    label = "Thấp",      toast = "Cài đặt chung: Thấp (Siêu mượt)" },
        { key = "medium", label = "Trung",     toast = "Cài đặt chung: Trung (Cân bằng)" },
        { key = "high",   label = "Cao",       toast = "Cài đặt chung: Cao (Tối đa)" },
        { key = "custom", label = "Tùy Chỉnh", toast = "Chế độ Tùy Chỉnh: chọn từng mục bên dưới" },
    }, getCurrentPreset, function(opt)
        if opt.key == "custom" then
            self.mForceCustomPreset = true
            if LocalData and type(LocalData.setGfxCustom) == "function" then
                LocalData:setGfxCustom(true)
            end
            return
        end
        self.mForceCustomPreset = false
        if LocalData and type(LocalData.setGfxCustom) == "function" then
            LocalData:setGfxCustom(false)
        end
        local cfg = PRESET_CONFIGS[opt.key]
        if not cfg then return end
        if type(__host_set_graphics_quality) == "function" then
            pcall(__host_set_graphics_quality, cfg.fps)
        end
        LocalData:setVfxMode(cfg.vfx)
        if type(__host_set_vfx_level) == "function" then
            pcall(__host_set_vfx_level, cfg.vfx)
        end
        LocalData:setDisplayRes(cfg.res)
        if type(__host_set_display_resolution) == "function" then
            pcall(__host_set_display_resolution, cfg.res)
        end
    end, 44)

    -- Hàng 2: Khung Hình FPS (Thấp 30 -> Cao 120)
    addGridOptionRow(sv2, "Khung Hình:", innerH2 - 138, {
        { key = "low",    label = "30 FPS",  toast = "Khung hình: 30 FPS (Tiết kiệm)" },
        { key = "medium", label = "45 FPS",  toast = "Khung hình: 45 FPS (Vừa)" },
        { key = "high",   label = "60 FPS",  toast = "Khung hình: 60 FPS (Mượt)" },
        { key = "ultra",  label = "120 FPS", toast = "Khung hình: 120 FPS (Cao nhất)" },
    }, getCurrentGfx, function(opt)
        if type(__host_set_graphics_quality) == "function" then
            pcall(__host_set_graphics_quality, opt.key)
        end
        syncCustomModeAfterManualEdit()
    end, 26)

    -- Hàng 3: Hiệu Ứng VFX (Tắt -> Giảm Nhẹ -> Đầy Đủ, gióng thẳng từ Thấp đến Cao)
    addGridOptionRow(sv2, "Hiệu Ứng VFX:", innerH2 - 208, {
        { key = "off",  label = "Tắt VFX",  toast = "Hiệu ứng VFX: Tắt" },
        { key = "lite", label = "Giảm Nhẹ", toast = "Hiệu ứng VFX: Giảm Nhẹ" },
        { key = "full", label = "Đầy Đủ",   toast = "Hiệu ứng VFX: Đầy Đủ" },
    }, getCurrentVfx, function(opt)
        LocalData:setVfxMode(opt.key)
        if type(__host_set_vfx_level) == "function" then
            pcall(__host_set_vfx_level, opt.key)
        end
        syncCustomModeAfterManualEdit()
    end, 38)

    -- Hàng 4: Độ Phân Giải (75% -> 100% -> 150% | Auto)
    addGridOptionRow(sv2, "Độ Phân Giải:", innerH2 - 278, {
        { key = "0.75", label = "75%",  toast = "Độ phân giải: 75% (Nhẹ máy)" },
        { key = "1.0",  label = "100%", toast = "Độ phân giải: 100% (Chuẩn)" },
        { key = "1.5",  label = "150%", toast = "Độ phân giải: 150% (Sắc nét)" },
        { key = "auto", label = "Auto", toast = "Độ phân giải: Tự động theo thiết bị" },
    }, getCurrentDisplayRes, function(opt)
        LocalData:setDisplayRes(opt.key)
        if type(__host_set_display_resolution) == "function" then
            pcall(__host_set_display_resolution, opt.key)
        end
        syncCustomModeAfterManualEdit()
    end, 26)

    -- Hàng 5: Cỡ Giao Diện Toàn App (Nhỏ -> Chuẩn -> Lớn)
    addGridOptionRow(sv2, "Cỡ Giao Diện:", innerH2 - 348, {
        { key = "0.85", label = "Nhỏ 85%",    val = 0.85, toast = "Cỡ Giao Diện: Nhỏ (85%)" },
        { key = "1.0",  label = "Chuẩn 100%", val = 1.0,  toast = "Cỡ Giao Diện: Chuẩn (100%)" },
        { key = "1.12", label = "Lớn 112%",   val = 1.12, toast = "Cỡ Giao Diện: Lớn (112%)" },
    }, function()
        local sc = tonumber(LocalData:getUiIconScale()) or 1.0
        if sc < 0.92 then return "0.85" elseif sc > 1.05 then return "1.12" end
        return "1.0"
    end, function(opt)
        LocalData:setUiIconScale(opt.val)
        if type(_G.__INU_APPLY_GLOBAL_UI_SCALE__) == "function" then
            pcall(_G.__INU_APPLY_GLOBAL_UI_SCALE__)
        elseif _G.currViewHomeObj and type(_G.currViewHomeObj.applyUiIconScale) == "function" then
            pcall(_G.currViewHomeObj.applyUiIconScale, _G.currViewHomeObj)
        end
    end, 38)

    -- Hàng 6: Tỷ Lệ Khung (Scale) + Toàn Màn Hình
    local frameScaleRowY = innerH2 - 418
    addRowCard(sv2, frameScaleRowY, 60, 26)
    addRowLabel(sv2, "Tỷ Lệ Khung:", 18, frameScaleRowY, 22, cc.c3b(68, 32, 10))
    addOptionGroup(sv2, {
        { key = "90",  label = "90%",  toast = "Tỷ lệ khung hình: 90%",        x = 261 },
        { key = "95",  label = "95%",  toast = "Tỷ lệ khung hình: 95%",        x = 389 },
        { key = "100", label = "100%", toast = "Tỷ lệ khung hình: 100% (Đầy)", x = 517 },
    }, frameScaleRowY, cc.size(122, 48), 20, getCurrentScreenScale, function(opt)
        LocalData:setScreenScale(opt.key)
        if type(__host_set_screen_scale) == "function" then
            pcall(__host_set_screen_scale, opt.key)
        end
    end)

    local fsBtn = ui.newButton({
        normalImage = "c_84.png",
        text = "Toàn MH",
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 20,
        size = cc.size(122, 48),
        position = cc.p(645, frameScaleRowY),
        clickAction = function()
            local toggled = false
            if type(__host_toggle_fullscreen) == "function" then
                local ok, res = pcall(__host_toggle_fullscreen)
                toggled = ok and res
            end
            local plat = getPlatformLabel()
            if plat == "Windows" and not toggled then
                ui.showFlashView({ parent = self, text = "Nhấn phím F11 để bật/tắt Toàn Màn Hình trên Windows!" })
            else
                ui.showFlashView({ parent = self, text = toggled and "Đã bật Toàn Màn Hình" or "Đã thoát Toàn Màn Hình" })
            end
            self:updateUserInteface()
        end,
    })
    allowScrollPropagation(fsBtn)
    sv2:addChild(fsBtn)
    table.insert(updateFunction, { fsBtn, function(btn)
        local isFs = false
        if type(__host_is_fullscreen) == "function" then
            local ok, res = pcall(__host_is_fullscreen)
            isFs = ok and res
        end
        local tex = isFs and "c_7.png" or "c_84.png"
        if btn.loadTextures then btn:loadTextures(tex, tex) end
    end })

    -- Hàng 7: Giao diện Ngày / Đêm
    addGridOptionRow(sv2, "Ngày / Đêm:", innerH2 - 488, {
        { key = "day",   label = "Ban Ngày", toast = "Giao diện: Ban Ngày" },
        { key = "auto",  label = "Tự Động",  toast = "Ngày/Đêm: Tự động (19h–7h)" },
        { key = "night", label = "Ban Đêm",  toast = "Giao diện: Ban Đêm" },
    }, function() return LocalData:getDayNightMode() end, function(opt)
        LocalData:setDayNightMode(opt.key)
        if _G.currViewHomeObj and type(_G.currViewHomeObj.refreshDayNightNow) == "function" then
            pcall(_G.currViewHomeObj.refreshDayNightNow, _G.currViewHomeObj)
        end
    end, 38)

    -- Tiêu đề nhóm 2: ÂM THANH & THÔNG BÁO
    addRowLabel(sv2, "ÂM THANH & THÔNG BÁO", 14, innerH2 - 542, 20, cc.c3b(122, 54, 14))

    -- Hàng 8: 3 Checkboxes gọn thoáng, dễ bấm trên mobile
    local cbRowY = innerH2 - 590
    addRowCard(sv2, cbRowY, 62, 34)
    local cbDefs = {
        {
            label = "Thông báo", lx = 24, cx = 190,
            onChange = function(_, event) LocalData:setPushEnabled(event ~= 1) end,
            onSync = function(inst) inst:setSelected(LocalData:getPushEnabled()) end,
        },
        {
            label = "Tắt nhạc", lx = 264, cx = 412,
            onChange = function(_, event) LocalData:setMusicEnabled(event == 1) end,
            onSync = function(inst) inst:setSelected(not LocalData:getMusicEnabled()) end,
        },
        {
            label = "Tắt hiệu ứng", lx = 486, cx = 668,
            onChange = function(_, event) LocalData:setEffectEnabled(event == 1) end,
            onSync = function(inst) inst:setSelected(not LocalData:getEffectEnabled()) end,
        },
    }
    for _, cb in ipairs(cbDefs) do
        addRowLabel(sv2, cb.label, cb.lx, cbRowY, 22, cc.c3b(68, 32, 10))
        local checkBox = ccui.CheckBox:create()
        checkBox:loadTextureBackGround("c_48.png")
        checkBox:loadTextureBackGroundSelected("c_48.png")
        checkBox:loadTextureFrontCross("c_47.png")
        checkBox:setScale(0.76)
        checkBox:setPosition(cb.cx, cbRowY)
        checkBox:addEventListener(cb.onChange)
        allowScrollPropagation(checkBox)
        sv2:addChild(checkBox)
        table.insert(updateFunction, { checkBox, cb.onSync })
    end

    -- Helper hàng chỉnh âm lượng lớn, gióng thẳng theo col3 [200..706]
    local function addVolumeRow(labelText, y, getter, setter, alpha)
        addRowCard(sv2, y, 60, alpha)
        addRowLabel(sv2, labelText, 18, y, 22, cc.c3b(68, 32, 10))
        local minusBtn = ui.newButton({
            normalImage = "c_84.png",
            text = "-",
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            fontSize = 28,
            size = cc.size(162, 48),
            position = cc.p(281, y),
            clickAction = function()
                local v = math.max(0, (tonumber(getter()) or 0) - 10)
                setter(v)
                self:updateUserInteface()
            end,
        })
        allowScrollPropagation(minusBtn)
        sv2:addChild(minusBtn)

        local pctLbl = addRowLabel(sv2, "0%", 453, y, 24, cc.c3b(72, 34, 10))
        pctLbl:setAnchorPoint(cc.p(0.5, 0.5))
        table.insert(updateFunction, { pctLbl, function(lbl)
            lbl:setString(string.format("%d%%", tonumber(getter()) or 0))
        end })

        local plusBtn = ui.newButton({
            normalImage = "c_7.png",
            text = "+",
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            fontSize = 26,
            size = cc.size(162, 48),
            position = cc.p(625, y),
            clickAction = function()
                local v = math.min(100, (tonumber(getter()) or 0) + 10)
                setter(v)
                self:updateUserInteface()
            end,
        })
        allowScrollPropagation(plusBtn)
        sv2:addChild(plusBtn)
    end

    addVolumeRow("Nhạc Nền:", innerH2 - 660, function() return LocalData:getMusicVolume() end, function(v) LocalData:setMusicVolume(v) end, 26)
    addVolumeRow("Âm Thanh:", innerH2 - 730, function() return LocalData:getEffectVolume() end, function(v) LocalData:setEffectVolume(v) end, 38)

    sv2:jumpToTop()

    -- =========================================================================
    -- 4. TAB 3: CHIẾN ĐẤU (Scrollable + gióng thẳng theo chuẩn cột)
    -- =========================================================================
    local t3 = self.mTabNodes[3]
    local totalH3 = 412
    local sv3, innerH3 = createTabScroll(t3, totalH3, 3)

    addRowLabel(sv3, "TÙY CHỌN CHIẾN ĐẤU", 14, innerH3 - 22, 20, cc.c3b(122, 54, 14))

    addGridOptionRow(sv3, "Tốc Độ Trận:", innerH3 - 70, {
        { key = "1", val = 1, label = "x1 (Thường)", toast = "Tốc độ trận mặc định: x1" },
        { key = "2", val = 2, label = "x2 (Nhanh)",  toast = "Tốc độ trận mặc định: x2" },
        { key = "3", val = 3, label = "x3 (Siêu)",   toast = "Tốc độ trận mặc định: x3" },
    }, function() return tostring(LocalData:getBattleSpeed()) end, function(opt)
        LocalData:setBattleSpeed(opt.val)
    end, 38)

    addGridOptionRow(sv3, "Tự Động Đánh:", innerH3 - 144, {
        { key = "false", val = false, label = "Thủ Công", toast = "Vào trận: Đánh thủ công" },
        { key = "true",  val = true,  label = "Bật Auto", toast = "Vào trận: Tự động đánh (Auto)" },
    }, function() return LocalData:getBattleAuto() and "true" or "false" end, function(opt)
        LocalData:setBattleAuto(opt.val)
    end, 26)

    addGridOptionRow(sv3, "Số Sát Thương:", innerH3 - 218, {
        { key = "off",        val = "off",        label = "Tắt",      toast = "Đã tắt toàn bộ hiển thị số sát thương" },
        { key = "per_hit",    val = "per_hit",    label = "Từng Đòn", toast = "Hiện sát thương theo từng đợt đánh" },
        { key = "total_only", val = "total_only", label = "Tổng ST",  toast = "Chỉ hiện bảng Tổng Sát Thương / Hồi HP phía dưới" },
        { key = "both",       val = "both",       label = "Đầy Đủ",   toast = "Hiện đầy đủ số từng đòn và bảng Tổng Sát Thương" },
    }, function()
        if type(LocalData.getDamageNumMode) == "function" then
            return LocalData:getDamageNumMode()
        end
        return LocalData:getShowDamageNum() and "per_hit" or "off"
    end, function(opt)
        if type(LocalData.setDamageNumMode) == "function" then
            LocalData:setDamageNumMode(opt.val)
        else
            LocalData:setShowDamageNum(opt.val ~= "off")
        end
    end, 38)

    local tipBg = cc.LayerColor:create(cc.c4b(180, 145, 98, 48), SCROLL_W - 12, 92)
    tipBg:setPosition(6, innerH3 - 364)
    sv3:addChild(tipBg)

    local tipLbl = ui.newLabel({
        text = "Mẹo: [Tổng ST] chỉ hiện tổng sát thương đầy đủ phía dưới (thoáng màn, ít lag); [Đầy Đủ] hiện đồng thời số từng đòn và tổng phía dưới.",
        size = 20,
        color = cc.c3b(92, 48, 16),
        font = _FONT_LiSHU,
        dimensions = cc.size(SCROLL_W - 44, 0),
        align = ui.TEXT_ALIGN_LEFT,
    })
    tipLbl:setAnchorPoint(cc.p(0, 0.5))
    tipLbl:setPosition(22, innerH3 - 318)
    sv3:addChild(tipLbl)

    sv3:jumpToTop()

    -- =========================================================================
    -- 5. Thanh thông tin chân trang (hiện cố định ở cả 3 Tab)
    -- =========================================================================
    local footerLeft = ui.newLabel({
        text = string.format("ID: %s  |  %s", #playerId > 22 and (string.sub(playerId, 1, 20) .. "...") or playerId, serverName),
        size = 18,
        color = cc.c3b(80, 52, 28),
        font = _FONT_LiSHU,
    })
    footerLeft:setAnchorPoint(cc.p(0, 0.5))
    footerLeft:setPosition(72, 46)
    self.mBgSprite:addChild(footerLeft)

    local footerRight = ui.newLabel({
        text = string.format("Phiên bản: %s (%s)", getAppVersionText(), getPlatformLabel()),
        size = 18,
        color = cc.c3b(80, 52, 28),
        font = _FONT_LiSHU,
    })
    footerRight:setAnchorPoint(cc.p(1, 0.5))
    footerRight:setPosition(w - 72, 46)
    self.mBgSprite:addChild(footerRight)
    self.mFooterRight = footerRight

    self:updateUserInteface()
end

function SettingLayer:switchTab(tabId)
    self.mActiveTab = tabId
    for id, node in pairs(self.mTabNodes) do
        node:setVisible(id == tabId)
    end
    for id, btn in pairs(self.mTabButtons) do
        local tex = (id == tabId) and "c_7.png" or "c_84.png"
        if btn.loadTextures then
            btn:loadTextures(tex, tex)
        end
    end
    self:updateUserInteface()
end

function SettingLayer:updateUserInteface()
    for _, v in pairs(updateFunction) do
        v[2](v[1])
    end
end

function SettingLayer:onExit()
    if self._otaPollNode and not tolua.isnull(self._otaPollNode) then
        self._otaPollNode:stopAllActions()
        self._otaPollNode:removeFromParent()
        self._otaPollNode = nil
    end
end

return SettingLayer
