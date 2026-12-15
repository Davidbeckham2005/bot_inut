--[[
    文件名：BootLoadingScene.lua
    描述：Màn hình khởi động & cập nhật bắt buộc TRƯỚC khi đăng nhập tài khoản.
          Áp dụng đồng bộ cho Web/PWA, Android APK, iOS IPA và Windows EXE:
            1. Kiểm tra & tải bản cập nhật / bản vá OTA mới nhất trước (tránh lỗi ở màn Tài khoản không tải được vá).
            2. Tải toàn bộ Lua chunks, cấu hình (RequireAllConfig) và tài nguyên cốt lõi.
            3. Hoàn tất 100% mới chuyển sang GameLoginScene cho người chơi đăng nhập.
--]]

local sharedDirector = cc.Director:getInstance()
local scheduler = sharedDirector:getScheduler()

local BootLoadingScene = class("BootLoadingScene", function()
    return ui.newScene("BootLoadingScene")
end)

local function buildPreloadConfigList()
    local ret = {
        "Common.ConfigFunc",
        "Data.Notification",
        "Data.CalcPrefData",
        "Data.NetworkResData",
        "Common.figure",
        "Common.CardNode",
        "Common.CommonBgLayer",
        "Common.ModalColorLayer",
        "Common.TabView",
        "Common.SliderTableView",
        "Guide.GuideMng",
        "Formation.PlayerFormationLayer",
        "Formation.MyFormationLayer",
        "Hero.HeroUpdateScene",
        "Home.HomeScene",
        "Task.TimedTask",
    }
    local okCfg, tempList = pcall(require, "Config.RequireAllConfig")
    if okCfg and type(tempList) == "table" then
        for index = 1, #tempList do
            table.insert(ret, tempList[index])
        end
    end
    return ret
end

local function buildPreloadImageList()
    local ret = {
        "c_1.png",
        "c_2.png",
        "c_3.png",
        "c_4.png",
        "c_5.png",
        "c_6.png",
        "c_175.png",
        "c_7.png",
        "c_8.png",
        "c_9.png",
        "c_10.png",
        "c_15.png",
        "c_25.jpg",
        "c_27.png",
        "c_36.png",
        "c_37.png",
        "c_43.png",
        "c_50.jpg",
        "c_51.png",
        "c_52.png",
        "c_54.png",
        "c_64.png",
        "c_76.png",
        "c_77.png",
        "c_78.png",
        "c_79.png",
        "c_80.png",
        "c_81.png",
        "c_82.png",
        "c_83.png",
        "c_84.png",
        "sy_59.jpg",
        "c_86.png",
        "c_87.png",
        "c_88.png",
        "c_89.png",
        "c_90.png",
        "c_134.png",
        "db_2.jpg",
        "jd_8.jpg",
        "jd_2.png",
        "zhh_46.jpg",
        "dz_26.png",
        "dz_30.png",
        "dz_31.png",
        "dz_37.png",
        "dz_38.png",
        "an_jygq.png",
        "an_jygq2.png",
        "an_ptgq.png",
        "an_ptgq2.png",
        "an_ywlx.png",
        "an_ywlx2.png",
        "bx0.png",
        "bx1.png",
        "bx3.png",
        "bx5.png",
        "bx6.png",
        "dot.png",
        "guanqia_00.png",
        "guanqia_10.png",
        "guanqia_20.png",
        "guanqia_21.png",
        "guanqia_30.png",
        "guanqia_31.png",
        "mainbg.png",
        "zhangjie_0.png",
    }
    local okChap = pcall(require, "Config.BattleChapterModel")
    if okChap and BattleChapterModel and type(BattleChapterModel.items) == "table" then
        for _, item in pairs(BattleChapterModel.items) do
            if item and item.pic and item.pic ~= "" then
                table.insert(ret, tostring(item.pic) .. ".png")
            end
        end
    end
    return ret
end

function BootLoadingScene:ctor()
    self.mScheduleHandle = nil
    self.mStarted = false
    self.mFinished = false

    local bgLayer = require("Common.StartPageBgLayer").new()
    self:addChild(bgLayer)

    local overlay = cc.LayerColor:create(cc.c4b(0, 0, 0, 150))
    self:addChild(overlay, 10)
    self.mOverlay = overlay

    -- Loading Spine animation
    pcall(function()
        ui.newEffect({
            parent = overlay,
            effectName = "effect_ui_loading",
            position = cc.p(display.cx, 300 * Adapter.AutoScaleY),
            loop = true,
            scale = Adapter.MinScale,
            endRelease = false,
        })
    end)

    -- Status text
    self.mHintLabel = ui.newLabel({
        text = "Đang kiểm tra bản cập nhật mới nhất...",
        font = _FONT_DEFAULT,
        size = 26 * Adapter.MinScale,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = display.cx,
        y = 205 * Adapter.AutoScaleX,
    })
    overlay:addChild(self.mHintLabel)

    -- Progress bar
    self.mProgressBar = require("Common.ProgressBar").new({
        barImage = "dl_18.png",
        bgImage = "dl_19.png",
        currValue = 0,
        maxValue = 100,
        barType = ProgressBarType.eHorizontal,
        color = ColorList.ccWhite,
        needLabel = true,
    })
    self.mProgressBar:setPosition(cc.p(display.cx, 150 * Adapter.AutoScaleX))
    self.mProgressBar:setScale(Adapter.MinScale)
    overlay:addChild(self.mProgressBar)

    -- Version label (bottom-right, refreshed live once OTA resolves latest version)
    local verLabel = ui.newLabel({
        text = "",
        font = _FONT_DEFAULT,
        size = 18 * Adapter.MinScale,
        color = cc.c3b(220, 220, 220),
        needShadow = true,
        align = ui.TEXT_ALIGN_RIGHT,
        valign = ui.TEXT_VALIGN_BOTTOM,
        x = display.width - 18 * Adapter.MinScale,
        y = 18 * Adapter.MinScale,
    })
    verLabel:setAnchorPoint(cc.p(1, 0))
    overlay:addChild(verLabel)
    self.mVerLabel = verLabel
    self.mLastVerText = ""
    self:refreshVersionLabel()

    -- Swallow touches during mandatory boot loading
    local touchListener = cc.EventListenerTouchOneByOne:create()
    touchListener:setSwallowTouches(true)
    touchListener:registerScriptHandler(function()
        return true
    end, cc.Handler.EVENT_TOUCH_BEGAN)
    self:getEventDispatcher():addEventListenerWithSceneGraphPriority(touchListener, overlay)
    self._touchListener = touchListener
end

function BootLoadingScene:onEnterTransitionFinish()
    if self.mStarted then
        return
    end
    self.mStarted = true
    self:startBootPipeline()
end

function BootLoadingScene:onExit()
    self:stopBootScheduler()
    if self.mRebootWatchdog then
        local w = self.mRebootWatchdog
        self.mRebootWatchdog = nil
        pcall(scheduler.unscheduleScriptEntry, scheduler, w)
    end
    if self._touchListener and not tolua.isnull(self._touchListener) then
        pcall(function()
            self:getEventDispatcher():removeEventListener(self._touchListener)
        end)
        self._touchListener = nil
    end
end

function BootLoadingScene:stopBootScheduler()
    if self.mScheduleHandle then
        local h = self.mScheduleHandle
        self.mScheduleHandle = nil
        scheduler:unscheduleScriptEntry(h)
    end
end

function BootLoadingScene:setProgress(val)
    local pct = math.max(0, math.min(100, math.floor(tonumber(val) or 0)))
    if self.mProgressBar and not tolua.isnull(self.mProgressBar) then
        self.mProgressBar:setCurrValue(pct, true)
    end
end

function BootLoadingScene:refreshVersionLabel()
    if not self.mVerLabel or tolua.isnull(self.mVerLabel) then
        return
    end
    local resolved = ""
    if type(_G.InuOta) == "table" then
        if type(_G.InuOta.getProgress) == "function" then
            local okP, p = pcall(_G.InuOta.getProgress)
            if okP and type(p) == "table" then
                local rv = tostring(p.remoteVersion or "")
                local lv = tostring(p.localVersion or "")
                if rv ~= "" and rv ~= "r0" then
                    resolved = rv
                elseif lv ~= "" and lv ~= "r0" then
                    resolved = lv
                end
            end
        end
        if resolved == "" and type(_G.InuOta.getCurrentVersion) == "function" then
            local okC, cv = pcall(_G.InuOta.getCurrentVersion)
            cv = okC and tostring(cv or "") or ""
            if cv ~= "" and cv ~= "r0" then
                resolved = cv
            end
        end
    end
    if resolved == "" and type(__host_get_app_version) == "function" then
        local okV, v = pcall(__host_get_app_version)
        if okV and type(v) == "string" and v ~= "" and v ~= "r0" and v ~= "r196" then
            resolved = v
        end
    end
    local verStr = (resolved ~= "") and ("Phiên bản: " .. resolved) or ""
    if verStr ~= self.mLastVerText then
        self.mLastVerText = verStr
        self.mVerLabel:setString(verStr)
        self.mVerLabel:setVisible(verStr ~= "")
    end
end

function BootLoadingScene:setHint(msg)
    msg = tostring(msg or "")
    if msg ~= "" and msg ~= self.mLastHint and self.mHintLabel and not tolua.isnull(self.mHintLabel) then
        self.mLastHint = msg
        self.mHintLabel:setString(msg)
    end
end

function BootLoadingScene:showRetryButton(errText)
    self:stopBootScheduler()
    self:setHint("Lỗi tải tài nguyên: " .. tostring(errText or "Mất kết nối mạng"))
    if self.mRetryBtn and not tolua.isnull(self.mRetryBtn) then
        self.mRetryBtn:setVisible(true)
        return
    end
    local retryBtn = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(display.cx, 85 * Adapter.AutoScaleX),
        text = "Thử lại",
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            if self.mRetryBtn and not tolua.isnull(self.mRetryBtn) then
                self.mRetryBtn:setVisible(false)
            end
            self:startBootPipeline()
        end,
    })
    retryBtn:setScale(Adapter.MinScale)
    self.mOverlay:addChild(retryBtn, 5)
    self.mRetryBtn = retryBtn
end

function BootLoadingScene:enterLoginScene()
    if self.mFinished then
        return
    end
    self:setProgress(100)
    self:setHint("Tải hoàn tất! Đang mở màn hình đăng nhập...")
    -- Require GameLoginScene AFTER update & preload so any OTA patch to Login takes effect immediately
    local ok, loginScene = pcall(function()
        return require("Login.GameLoginScene").new()
    end)
    if not ok or not loginScene then
        print("[BootLoadingScene] Failed to construct GameLoginScene: " .. tostring(loginScene))
        self:stopBootScheduler()
        self:setHint("Lỗi mở màn hình đăng nhập. Vui lòng bấm Thử lại.")
        if type(self.showRetryButton) == "function" then
            self:showRetryButton("Lỗi mở màn hình đăng nhập. Vui lòng bấm Thử lại.")
        end
        return
    end
    self.mFinished = true
    self:stopBootScheduler()
    _G.__INU_BOOT_PRELOAD_DONE__ = true
    if LocalData and type(LocalData.setPreLoadStatus) == "function" then
        pcall(LocalData.setPreLoadStatus, LocalData, true)
    end
    game.replaceScene(loginScene, "CCtransitionCrossFade", 0.25)
end

function BootLoadingScene:startBootPipeline()
    self:stopBootScheduler()

    local loadPhase = "update"
    local updateCompletedAt = nil
    local chunksDone = false
    local configList = nil
    local imageList = nil
    local totalItems = 0
    local progIndex = 0
    local isBusy = false

    local function beginChunkAndResourcePhase()
        loadPhase = "chunks"
        self:setProgress(0)
        self:setHint("Đang tải dữ liệu trò chơi...")
        if type(__host_start_lua_chunks) == "function" then
            pcall(__host_start_lua_chunks)
        end
    end

    local function beginPreloadLists()
        loadPhase = "preload"
        configList = buildPreloadConfigList()
        imageList = buildPreloadImageList()
        totalItems = #configList + #imageList
        progIndex = 0
        self:setHint("Đang nạp tài nguyên game (không tốn dung lượng)...")
        if totalItems <= 0 then
            self:enterLoginScene()
        end
    end

    self:setProgress(0)
    self:setHint("Đang kiểm tra bản cập nhật mới nhất...")
    if type(__host_start_update_check) == "function" then
        pcall(__host_start_update_check)
    else
        beginChunkAndResourcePhase()
    end

    self.mScheduleHandle = scheduler:scheduleScriptFunc(function()
        if not self.mScheduleHandle or isBusy or self.mFinished then
            return
        end
        isBusy = true

        local ok, stepErr = pcall(function()
            -- PHASE 1: Check & download latest update / OTA patch BEFORE loading Login or resources
            if loadPhase == "update" then
                if type(__host_get_update_check_progress) ~= "function" then
                    beginChunkAndResourcePhase()
                    return
                end
                local pct, done, reloading, _stage, msg = __host_get_update_check_progress()
                self:refreshVersionLabel()
                if msg and msg ~= "" then
                    self:setHint(msg)
                end
                self:setProgress(tonumber(pct) or 0)
                if reloading then
                    -- App/Web is reloading into the newly installed update; halt boot loop cleanly
                    self:stopBootScheduler()
                    -- Watchdog: if reload/soft-reboot ever fails silently, recover after 6s instead of hanging
                    if not self.mRebootWatchdog then
                        self.mRebootWatchdog = scheduler:scheduleScriptFunc(function()
                            if self.mRebootWatchdog then
                                local w = self.mRebootWatchdog
                                self.mRebootWatchdog = nil
                                pcall(scheduler.unscheduleScriptEntry, scheduler, w)
                            end
                            if not self.mFinished and not tolua.isnull(self) then
                                print("[BootLoadingScene] Reload watchdog fired - showing retry")
                                _G.__INU_SOFT_REBOOT_IN_PROGRESS__ = false
                                self:showRetryButton("Không thể tự nạp lại bản cập nhật, vui lòng bấm Thử lại.")
                            end
                        end, 6.0, false)
                    end
                    return
                end
                if done then
                    local nowMs = (__host_now_ms and __host_now_ms()) or (os.clock() * 1000)
                    if not updateCompletedAt then
                        updateCompletedAt = nowMs
                        self:setProgress(100)
                        return
                    end
                    if (nowMs - updateCompletedAt) < 350 then
                        return
                    end
                    beginChunkAndResourcePhase()
                end
                return
            end

            -- PHASE 2A: Download Lua chunks & offline asset sync (0% -> 40%)
            if loadPhase == "chunks" then
                if type(__host_get_lua_chunk_progress) == "function" then
                    local doneFiles, totalFiles, completed, chunkErr = __host_get_lua_chunk_progress()
                    if chunkErr then
                        error("Tải gói mã nguồn thất bại: " .. tostring(chunkErr))
                    end
                    if not completed then
                        local ratio = 0
                        if tonumber(totalFiles) and tonumber(totalFiles) > 0 then
                            ratio = (tonumber(doneFiles) or 0) / tonumber(totalFiles)
                        end
                        local pct = math.floor(math.max(0, math.min(1, ratio)) * 40)
                        self:setProgress(pct)
                        if tonumber(totalFiles) and tonumber(totalFiles) > 0 then
                            self:setHint(string.format("Đang tải tài nguyên (%d/%d)...", math.floor(tonumber(doneFiles) or 0), math.floor(tonumber(totalFiles))))
                        end
                        return
                    end
                end
                chunksDone = true
                self:setProgress(40)
                beginPreloadLists()
                return
            end

            -- PHASE 2B: Preload all game Configs & core UI/battle textures (40% -> 100%)
            if loadPhase == "preload" and chunksDone then
                local started = __host_now_ms and __host_now_ms()
                local frameBudgetMs = _G.__INU_NATIVE_CPP__ and 10.0 or 4.0
                local processed = 0
                local cfgCount = #configList
                while progIndex < totalItems do
                    if processed > 0 then
                        if not started or not __host_now_ms then
                            break
                        end
                        if (__host_now_ms() - started) >= frameBudgetMs then
                            break
                        end
                    end
                    progIndex = progIndex + 1
                    processed = processed + 1

                    if progIndex <= cfgCount then
                        local moduleName = configList[progIndex]
                        local loaded, loadErr = pcall(require, moduleName)
                        if not loaded then
                            print("[BootLoadingScene] Config preload warn (" .. tostring(moduleName) .. "): " .. tostring(loadErr))
                        end
                    else
                        local imgIdx = progIndex - cfgCount
                        local tempFile = imageList[imgIdx]
                        local textureCache = cc.Director:getInstance():getTextureCache()
                        if _G.__INU_NATIVE_CPP__ then
                            pcall(function()
                                if textureCache and textureCache.addImage then
                                    textureCache:addImage(tempFile)
                                end
                            end)
                        else
                            local alphaFormat = display and display.TEXTURES_PIXEL_FORMAT and display.TEXTURES_PIXEL_FORMAT[tempFile] or nil
                            if alphaFormat then
                                cc.Texture2D:setDefaultAlphaPixelFormat(alphaFormat)
                            elseif string.lower(tempFile):match("[^%s+]%.jpg") then
                                alphaFormat = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888 or cc.TEXTURE_D_PIXEL_FORMAT_RG_B888
                                if alphaFormat then
                                    cc.Texture2D:setDefaultAlphaPixelFormat(alphaFormat)
                                end
                            end
                            pcall(function()
                                if textureCache and textureCache:reloadTexture(tempFile) then
                                    local tex = textureCache:getTextureForKey(tempFile)
                                    if tex and tex.retain then
                                        tex:retain()
                                    end
                                end
                            end)
                            local defaultFmt = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888 or cc.TEXTURE_D_PIXEL_FORMAT_RGB_A8888
                            if alphaFormat and defaultFmt then
                                cc.Texture2D:setDefaultAlphaPixelFormat(defaultFmt)
                            end
                        end
                    end
                end

                if processed > 0 and totalItems > 0 then
                    self:setProgress(40 + math.ceil((progIndex / totalItems) * 60))
                end

                if progIndex >= totalItems then
                    self:enterLoginScene()
                end
            end
        end)

        isBusy = false
        if not ok then
            print("[BootLoadingScene] Boot step error: " .. tostring(stepErr))
            self:showRetryButton(stepErr)
        end
    end, 0, false)
end

return BootLoadingScene
