--[[
文件名：StartGameScene.lua
描述：游戏启动进入的第一个页面
创建人：shuaixitao
创建时间：2014.04.01
-- ]]

local sharedDirector = cc.Director:getInstance()
local scheduler = sharedDirector:getScheduler()

local StartGameScene = class("StartGameScene", function()
return ui.newScene("StartGameScene")
end)

function StartGameScene:ctor(loginInfo, thridChannel, name, debugPid, debugUserId)
    NetworkResData:clearPlayerCacheInfo()  -- 这样做的目的是考虑重新登录的情况


    dump(name)
    dump(debugPid)
    dump(debugUserId)
    --debug下面玩家输入的名字
    self.debugName = name
    --debug下面的userId
    self.debugUserId = debugUserId
    --debug下面的PID
    self.debugPid = debugPid

    if loginInfo and loginInfo ~= "" then  -- 如果 loginInfo 不为nil，说明玩家刚才执行了账户登陆，需要更新缓存的账户登陆数据
        local tempPartnerID = IPlatform:getInstance():getConfigItem("PartnerID")
        if tempPartnerID == "1121" then -- 台湾黑桃
            local tempData = cjson.decode(loginInfo)
            NetworkResData:setUserLoginInfo({
            LoginInfo = loginInfo,
            UserID = tempData.uid,
            PartnerId = tempData.platformId,
            })

            self.mLoginInfo = loginInfo
        else
            if type(loginInfo) == "string" then
                local existingInfo = NetworkResData:getUserLoginInfo()
                local keptToken = (existingInfo and tostring(existingInfo.UserID or "") == tostring(loginInfo) and existingInfo.LoginInfo and existingInfo.LoginInfo ~= "")
                    and tostring(existingInfo.LoginInfo)
                    or loginInfo
                NetworkResData:setUserLoginInfo({
                    LoginInfo = keptToken,
                    UserID = tostring(loginInfo),
                    PartnerId = tostring(tempPartnerID or "1"),
                })
                self.mLoginInfo = keptToken
            else
                NetworkResData:setUserLoginInfo()
                self.mLoginInfo = loginInfo
            end
        end
    else
        local cachedUserInfo = NetworkResData:getUserLoginInfo()
        local fallbackLogin = (cachedUserInfo and cachedUserInfo.LoginInfo and cachedUserInfo.LoginInfo ~= "") and cachedUserInfo.LoginInfo
            or (cachedUserInfo and cachedUserInfo.UserID and cachedUserInfo.UserID ~= "") and cachedUserInfo.UserID
            or (LocalData and LocalData.getLoginInfo and LocalData:getLoginInfo())
            or loginInfo
        self.mLoginInfo = fallbackLogin
    end
self.mIsThridChannel = thridChannel
self.mServerInfoList = {}

-- 开始页面的背景和特效，整理到了StartPageBgLayer中，因为预加载页面也需要相同的效果
local tempLayer = require("Common.StartPageBgLayer").new()
self:addChild(tempLayer)

--选择服务器名按钮
local selSvrNameBtn = ui.newButton({
normalImage = "dl_7.png",
position = Adapter.AutoPos(568, 180),
clickAction = function()
local function callServerListLayer()
if not self.mServerInfoList or #self.mServerInfoList == 0 then
    ui.showFlashView({parent = self, text = TR("未获取到服务器列表")})
    return
end
local layer = require("Login.ServerListLayer").new(self.mServerInfoList,
self.mHistoryServerIdList, handler(self, self.onSelectServer))
self:addChild(layer)
end

if not self.mServerInfoList or #self.mServerInfoList == 0 then
    self:requestServerList(callServerListLayer)
    return
end

callServerListLayer()
end,
})
selSvrNameBtn:setScale(Adapter.MinScale)
self:addChild(selSvrNameBtn)

local statusSprite =  cc.Sprite:create("dl_8.png")
statusSprite:setPosition(cc.p(30, 35))
selSvrNameBtn:addChild(statusSprite)

-- 创建服务器名Label
self.serverNameLabel = ui.newLabel({
text = "",
x = 220,
y = 40,
size = 25,
color = ColorList.ccWhite,
})
selSvrNameBtn:addChild(self.serverNameLabel)

-- 开始按钮
local btnEnterGame = ui.newButton({
normalImage = "c_7.png",
position = Adapter.AutoPos(568, 100),
text = TR("进入游戏"),
fontSize = 26,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
clickAction = function()
if not self.mSelectServer then
    ui.showFlashView({parent = self, image = nil,text = TR("请先选择登录的服务器！")})
    return
end
launchStepInfo(6, 0, "click enter game")
self:requestEnterGame()
end
})
btnEnterGame:setScale(Adapter.MinScale)
self:addChild(btnEnterGame)

performWithDelay(self, function()
LoadingWait:begin(self)

self:requestServerList(function(event)
LoadingWait:ends()
if event == "SUCCESS" and self.mXhrReq and self.mXhrReq.status == 200 and self.mXhrReq.response and self.mXhrReq.response ~= "" then
    local okDec, value = pcall(cjson.decode, self.mXhrReq.response)
    if okDec and type(value) == "table" and value.Data and type(value.Data.Notice) == "table" and #value.Data.Notice > 0 and type(value.Data.Notice[1]) == "table" and value.Data.Notice[1].Content and value.Data.Notice[1].Content ~= "" then
        --公告
        local gonggao = require("Login.NewAnnouncementLayer").new(value.Data.Notice)
        self:addChild(gonggao, 1025)
    end
end
end)
end, 0.01)
end

function StartGameScene:onEnterTransitionFinish()
end

function StartGameScene:onSelectServer(server)
    if server then
        self.mSelectServer = clone(server)
        self.serverNameLabel:setString(server.ServerName)
        LocalData:saveLoginServerInfo(server)
    end
end

-- 配置预加载
function StartGameScene:preLoadResource()
    if self.mScheduleHandle then
        return
    end
    if (StartGameScene._webPreloadDone or _G.__INU_BOOT_PRELOAD_DONE__) and GoodsDjqModel ~= nil then
        StartGameScene._webPreloadDone = true
        return
    end
    StartGameScene._webPreloadDone = false

    -- 整理需要预加载的配置文件
    local function getPreLoadConfigFiles()
    -- 需要预先加载的配置文件
    local ret = {}
    table.insert(ret, "Common.ConfigFunc")
    table.insert(ret, "Data.Notification")
    table.insert(ret, "Data.CalcPrefData")
    table.insert(ret, "Data.NetworkResData")
    --table.insert(ret, "Common.LoadingWait")
    --table.insert(ret, "Network.HttpClient")
    table.insert(ret, "Common.figure")
    table.insert(ret, "Common.CardNode")
    table.insert(ret, "Common.CommonBgLayer")
    table.insert(ret, "Common.ModalColorLayer")
    table.insert(ret, "Common.TabView")
    table.insert(ret, "Common.SliderTableView")
    table.insert(ret, "Guide.GuideMng")
    table.insert(ret, "Formation.PlayerFormationLayer")
    table.insert(ret, "Formation.MyFormationLayer")
    table.insert(ret, "Hero.HeroUpdateScene")
    table.insert(ret, "Home.HomeScene")
    table.insert(ret, "Task.TimedTask")
    local tempList = require("Config.RequireAllConfig")
    for index = 1, #tempList do
        table.insert(ret, tempList[index])
    end
    return ret
end
-- 整理需要与加载的图片文件
local function getPreLoadImages()
-- 需要预先加载的图片文件
local ret = {
"c_1.png",  -- 小卡品质框 白
"c_2.png",  -- 小卡品质框 绿
"c_3.png",  -- 小卡品质框 蓝
"c_4.png",  -- 小卡品质框 紫
"c_5.png",  -- 小卡品质框 橙
"c_6.png",  -- 小卡品质框 粉
"c_175.png",  -- 小卡品质框 红

"c_7.png",  -- 按钮 正常大小
"c_8.png",  -- 按钮 稍大一点的
"c_9.png",  -- 按钮 选择按钮 正常状态
"c_10.png", -- 按钮 选择按钮 未选状态
"c_15.png", -- 关闭按钮

"c_25.jpg", -- 默认的背景框
"c_27.png", -- 页面详细内容的背景框 （比如队伍页面，学员碎片页面）
"c_36.png", -- 弹窗的背景
"c_37.png", -- 不是很常用的弹窗背景
"c_43.png", -- 弹窗提示背景图
"c_50.jpg", -- 列表背景 （比如学员选择列表和装备选择列表）
"c_51.png", -- 竖排的导航按钮
"c_52.png", -- 竖排的导航按钮
"c_54.png",
"c_64.png", -- 弹窗背景
"c_76.png", -- 按钮
"c_77.png", -- 按钮
"c_78.png", -- 按钮
"c_79.png", -- 按钮
"c_80.png", -- 列表条目的背景
"c_81.png", -- 列表条目的背景
"c_82.png", -- 列表条目的背景
"c_83.png", -- 按钮
"c_84.png", -- 按钮
"sy_59.jpg", -- 大背景

"c_86.png", -- 大卡品质框 白
"c_87.png", -- 大卡品质框 绿
"c_88.png", -- 大卡品质框 蓝
"c_89.png", -- 大卡品质框 紫
"c_90.png", -- 大卡品质框 金

"c_134.png", -- 按钮

"db_2.jpg", -- 夺宝页面的背景图

"jd_8.jpg", -- 决斗页面的背景
"jd_2.png", --

"zhh_46.jpg", -- 装备页面的背景
"dz_26.png", --
--            "dz_27.png",
--            "dz_28.png",
"dz_30.png",
"dz_31.png",
"dz_37.png",
"dz_38.png",

"an_jygq.png",  -- 战斗地图页面相关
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
--
require("Config.BattleChapterModel")
for _, item in pairs(BattleChapterModel.items) do
    table.insert(ret, item.pic..".png")
end

return ret
end

self.mPreLoadConfig = getPreLoadConfigFiles()
self.mPreLoadImg = getPreLoadImages()

local tempLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 168))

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
self.mHintLabel = ui.newLabel({
text = "Đang kiểm tra phiên bản mới nhất...",                          -- 显示的内容
font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
size = 26 * Adapter.MinScale,                          -- 显示字体的大小,默认为24号字
color = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
--        needOutLine = true,
needShadow = true,
align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
x = display.cx,             -- x坐标，默认为0
y = 200 * Adapter.AutoScaleX,           -- y坐标，默认为0
})
tempLayer:addChild(self.mHintLabel)

--进度条
self.mProgressBar = require("Common.ProgressBar").new({
barImage = "dl_18.png",
bgImage = "dl_19.png",
currValue = 0,
maxValue=  100,
barType = ProgressBarType.eHorizontal,
color = ColorList.ccWhite,
needLabel = true
})
self.mProgressBar:setPosition(cc.p(display.cx, 150 * Adapter.AutoScaleX))
self.mProgressBar:setScale(Adapter.MinScale)
tempLayer:addChild(self.mProgressBar)

-- 处理触摸事件
local tempListener = cc.EventListenerTouchOneByOne:create()
tempListener:setSwallowTouches(true)
tempListener:registerScriptHandler(function(touch, event)
return true
end, cc.Handler.EVENT_TOUCH_BEGAN)
local eventDispatcher = self:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, tempLayer)

-- 先检查更新，确认最新版后再加载配置与资源
local total = #self.mPreLoadConfig + #self.mPreLoadImg
local progIndex = 0
local isBusy = false
local loadPhase = "update"
local updateCompletedAt = nil
local lastHintMsg = "Đang kiểm tra phiên bản mới nhất..."

local stopPreload

local function stopPreloadScheduler()
    isBusy = false
    if _G.__INU_STOP_PRELOAD__ == stopPreload then
        _G.__INU_STOP_PRELOAD__ = nil
    end
    if self.mScheduleHandle then
        local handle = self.mScheduleHandle
        self.mScheduleHandle = nil
        scheduler:unscheduleScriptEntry(handle)
    end
end

stopPreload = function()
    stopPreloadScheduler()
    isBusy = false
    if tempLayer and not tolua.isnull(tempLayer) then
        tempLayer:removeFromParent()
        tempLayer = nil
    end
end
_G.__INU_STOP_PRELOAD__ = stopPreload

local function reportPreloadError(message)
    print("[StartGameScene] Preload failed: " .. tostring(message))
    stopPreloadScheduler()
    isBusy = false
    if self.mHintLabel and not tolua.isnull(self.mHintLabel) then
        self.mHintLabel:setString("Lỗi tải tài nguyên, vui lòng bấm Thử lại!")
    end
    if not self._preloadRetryBtn and ui and type(ui.newButton) == "function" then
        local retryBtn = ui.newButton({
            normalImage = "c_19.png",
            text = "Thử lại",
            fontSize = 24,
            position = cc.p(320, 260),
            clickAction = function()
                if self._preloadRetryBtn and not tolua.isnull(self._preloadRetryBtn) then
                    self._preloadRetryBtn:removeFromParent()
                end
                self._preloadRetryBtn = nil
                pcall(function()
                    local parentLayer = (tempLayer and not tolua.isnull(tempLayer)) and tempLayer or self
                    if tempLayer and not tolua.isnull(tempLayer) then
                        tempLayer:removeFromParent()
                        tempLayer = nil
                    end
                    self:preLoadResource()
                end)
            end,
        })
        local targetParent = (tempLayer and not tolua.isnull(tempLayer)) and tempLayer or self
        if retryBtn and targetParent and not tolua.isnull(targetParent) then
            targetParent:addChild(retryBtn, 10)
            self._preloadRetryBtn = retryBtn
        end
    end
end

local function setPreloadProgress(value)
    value = math.max(0, math.min(100, math.floor(value)))
    self.mProgressBar:setCurrValue(value, true)
end

local function setHintText(msg)
    msg = tostring(msg or "")
    if msg ~= "" and msg ~= lastHintMsg and self.mHintLabel and not tolua.isnull(self.mHintLabel) then
        lastHintMsg = msg
        self.mHintLabel:setString(msg)
    end
end

local function beginResourcePhase()
    loadPhase = "preload"
    setPreloadProgress(0)
    setHintText(TR("正在加载资源，此过程不需要流量"))
    if __host_start_lua_chunks then
        pcall(__host_start_lua_chunks)
    end
end

setPreloadProgress(0)
if __host_start_update_check then
    pcall(__host_start_update_check)
else
    beginResourcePhase()
end

self.mScheduleHandle = scheduler:scheduleScriptFunc(function(delay)
    if not self.mScheduleHandle or isBusy then
        return
    end
    isBusy = true

    local ok, err = pcall(function()
        if loadPhase == "update" then
            if not __host_get_update_check_progress then
                beginResourcePhase()
                return
            end
            local pct, done, reloading, stage, msg = __host_get_update_check_progress()
            if msg and msg ~= "" then
                setHintText(msg)
            end
            setPreloadProgress(tonumber(pct) or 0)
            if reloading then
                return
            end
            if done then
                local nowMs = __host_now_ms and __host_now_ms() or (os.clock() * 1000)
                if not updateCompletedAt then
                    updateCompletedAt = nowMs
                    setPreloadProgress(100)
                    return
                end
                if (nowMs - updateCompletedAt) < 600 then
                    return
                end
                beginResourcePhase()
            end
            return
        end

        if __host_get_lua_chunk_progress then
            local doneFiles, totalFiles, completed, chunkErr = __host_get_lua_chunk_progress()
            if chunkErr then
                error("Lua chunk download: " .. tostring(chunkErr))
            end
            if not completed then
                local ratio = 0
                if tonumber(totalFiles) and tonumber(totalFiles) > 0 then
                    ratio = (tonumber(doneFiles) or 0) / tonumber(totalFiles)
                end
                setPreloadProgress(math.floor(math.max(0, math.min(1, ratio)) * 40))
                return
            end
        end

        local started = __host_now_ms and __host_now_ms()
        local frameBudgetMs = _G.__INU_NATIVE_CPP__ and 10.0 or 3.5
        local processed = 0
        while progIndex < total do
            if processed > 0 then
                if not started or not __host_now_ms then
                    break
                end
                if __host_now_ms() - started >= frameBudgetMs then
                    break
                end
            end

            progIndex = progIndex + 1
            processed = processed + 1
            if progIndex <= #self.mPreLoadConfig then
                local moduleName = self.mPreLoadConfig[progIndex]
                local loaded, loadErr = pcall(require, moduleName)
                if not loaded then
                    error("require(" .. tostring(moduleName) .. "): " .. tostring(loadErr))
                end
            else
                local imageIndex = progIndex - #self.mPreLoadConfig
                local tempFile = self.mPreLoadImg[imageIndex]
                local textureCache = cc.Director:getInstance():getTextureCache()
                local alphaFormat = display.TEXTURES_PIXEL_FORMAT[tempFile]
                if alphaFormat then
                    cc.Texture2D:setDefaultAlphaPixelFormat(alphaFormat)
                elseif string.lower(tempFile):match("[^%s+]%.jpg") then
                    alphaFormat = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888
                    cc.Texture2D:setDefaultAlphaPixelFormat(alphaFormat)
                end
                local loaded, loadErr = pcall(function()
                    if textureCache:reloadTexture(tempFile) then
                        local texture = textureCache:getTextureForKey(tempFile)
                        if texture then
                            texture:retain()
                        end
                    end
                end)
                if alphaFormat then
                    cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888)
                end
                if not loaded then
                    error("image " .. tostring(tempFile) .. ": " .. tostring(loadErr))
                end
            end
        end
        if processed > 0 then
            setPreloadProgress(40 + math.ceil(progIndex / total * 60))
        end

        if progIndex >= total then
            if GoodsDjqModel == nil then
                error("GoodsDjqModel is unavailable after preload")
            end
            setPreloadProgress(100)
            StartGameScene._webPreloadDone = true
            LocalData:setPreLoadStatus(true)
            stopPreload()
            if self._pendingEnterGame then
                self._pendingEnterGame = false
                self:requestEnterGame()
            end
        end
    end)

    isBusy = false
    if not ok then
        reportPreloadError(err)
    end
end, 0, false)

self:addChild(tempLayer, 1024)
end

function StartGameScene:selectDefaultServer()
    if not self.mServerInfoList or #self.mServerInfoList == 0 then
        return
    end
    -- Ưu tiên server người chơi đã chọn gần nhất trong LoginData.txt (ví dụ S1)
    local savedSrv = LocalData and LocalData.getLoginServer and LocalData:getLoginServer()
    if savedSrv and savedSrv.ServerID then
        for _, item in ipairs(self.mServerInfoList) do
            if item.ServerID == savedSrv.ServerID and item.ServerState == 1 then
                return item
            end
        end
    end

    -- Sau đó mới xét ServerHistory từ backend
    if self.mHistoryServerIdList and #self.mHistoryServerIdList > 0 then
        local otherDefault = nil
        local tempId = tonumber(self.mHistoryServerIdList[1])
        for _, item in ipairs(self.mServerInfoList) do
            if item.ServerID == tempId and item.ServerState == 1 then
                return item
            end
            if not otherDefault then
                if item.ServerState == 1 and item.ServerHeat == 2 then
                    otherDefault = item
                end
            end
        end
        if otherDefault then
            return otherDefault
        end
    end

    -- Fallback: nếu chưa có ServerHistory, ưu tiên server đã chọn trước đó trong LoginData.txt
    local savedSrv = LocalData and LocalData.getLoginServer and LocalData:getLoginServer()
    if savedSrv and savedSrv.ServerID then
        for _, item in ipairs(self.mServerInfoList) do
            if item.ServerID == savedSrv.ServerID and item.ServerState == 1 then
                return item
            end
        end
    end

    -- 优先使用推荐服务器
    for _, item in ipairs(self.mServerInfoList) do
        if item.ServerState == 1 and item.ServerHeat == 3 then  -- 推荐
            return item
        end
    end
    -- 其次是新服务器
    for _, item in ipairs(self.mServerInfoList) do
        if item.ServerState == 1 and item.ServerHeat == 2 then -- 新服
            return item
        end
    end

    -- 如果没有找到最近访问的服务器和推荐的服务器，则返回第一个服务器
    return self.mServerInfoList[1]
end

--- 获取服务器列表的地址
function StartGameScene:getManageCenterAddress()
    local ret = LocalData:getManageCenter()
    if not ret then
        ret = IPlatform:getInstance():getConfigItem("ManageCenter")
    end
    print("StartGameScene ManageCenter:", ret)
    return ret
end

--- 获取服务器列表的参数
function StartGameScene:getManageCenterPostData()
    local tempPartnerID = IPlatform:getInstance():getConfigItem("PartnerID")
    if tempPartnerID == "1121" then -- 台湾黑桃
        tempPartnerID = tostring(NetworkResData:getUserLoginInfo().PartnerId)
    end

    local randNum = Random()
    local gameVersion = LocalData:getDebugVersion()
    if not gameVersion then
        gameVersion = IPlatform:getInstance():getConfigItem("Version")
    end
    local userID, loginInfoStr = "", ""
    local userInfo = NetworkResData:getUserLoginInfo()
    if userInfo and userInfo.UserID and userInfo.UserID ~= "" then
        userID = tostring(userInfo.UserID)
    end
    local effectiveLogin = (self.mLoginInfo and self.mLoginInfo ~= "") and self.mLoginInfo
        or (userInfo and userInfo.LoginInfo and userInfo.LoginInfo ~= "") and userInfo.LoginInfo
        or (userInfo and userInfo.UserID and userInfo.UserID ~= "") and userInfo.UserID
        or (LocalData and LocalData.getLoginInfo and LocalData:getLoginInfo())
        or nil
    if userID == "" and type(effectiveLogin) == "string" and effectiveLogin ~= "" then
        userID = effectiveLogin
    end
    local loginInfo = effectiveLogin and type(effectiveLogin) == "table" and json.encode(effectiveLogin) or effectiveLogin
    if self.mIsThridChannel then
        loginInfoStr = loginInfo or ""
    elseif effectiveLogin and effectiveLogin ~= "" then
        loginInfoStr = json.encode({sessionId = effectiveLogin})
    else
        loginInfoStr = ""
    end

    local encryptStr = MD5.sumhexa(tempPartnerID..gameVersion..
    tostring(randNum)..IPlatform:getInstance():getConfigItem("LoginKey"))
    local resVerName = LocalData:getResourceVersionName()
    local ret
    if self.debugUserId then
        ret = string.format("gameID=%d&PartnerID=%d&GameVersionID=%s&EncryptedString=%s&RandNum=%d&ResourceVersionName=%s&UserID=%s&LoginInfo=%s",
        0, tempPartnerID, gameVersion, encryptStr, randNum, resVerName,self.debugUserId, "")
    else
    ret = string.format("gameID=%d&PartnerID=%d&GameVersionID=%s&EncryptedString=%s&RandNum=%d&ResourceVersionName=%s&UserID=%s&LoginInfo=%s",
    0, tempPartnerID, gameVersion, encryptStr, randNum, resVerName, userID, loginInfoStr or "")
end

dump(ret, "StartGameScene:requestServerList post data !!!!!!!:")
return ret
end

---网络请求部分
function StartGameScene:requestServerList(afterResponse)
    self.mManageCenter = self:getManageCenterAddress()
    local data = self:getManageCenterPostData()

    LoadingWait:begin()
    self.mXhrReq = cc.XMLHttpRequest:new()
    self.mXhrReq.responseType = cc.XMLHTTPREQUEST_RESPONSE_DOCUMENT
    self.mXhrReq:open("POST", self.mManageCenter)
    self.mXhrReq:registerScriptHandler(function(event)
    self:responseServerList(event)
    -- 服务器列表请求完成后需要执行的业务
    if afterResponse then
        afterResponse(event)
    end
end)
self.mXhrReq:send(data)
end

--[[
{
ServerState: 服务器状态（1：正常，2：维护）
ServerHeat: 服务器热度 （1: 正常, 2: 新服, 3: 推荐）
}
]]
function StartGameScene:responseServerList(event)
    if tolua.isnull(self) then
        LoadingWait:ends()
        return
    end
    self.mServerDataList = {}
    local xhrStatus = self.mXhrReq and self.mXhrReq.status or -1
    dump(event, xhrStatus)
    LoadingWait:ends()
    if event ~= "SUCCESS" or xhrStatus ~= 200 then
        if self.errMsgBox and not tolua.isnull(self.errMsgBox) then
            self.errMsgBox:removeFromParent()
            self.errMsgBox = nil
        end
        self.errMsgBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "",
        title = TR("网络错误"),
        content = TR("请检查当前网络连接是否可用,点击选择服务器可刷新服务器列表"),
        leftBtnTitle = TR("退出"),
        rightBtnTitle = TR("确定"),
        rightBtnCallback = function()
        if self.errMsgBox and not tolua.isnull(self.errMsgBox) then
            self.errMsgBox:removeFromParent()
        end
        self.errMsgBox = nil
        self:requestServerList()  -- 重试拉取服务器列表
    end,
    leftBtnCallback = function(parent)
    --parent:removeFromParent()
    --closeTopLayer()
    cc.Director:getInstance():endToLua()
end
})
self:addChild(self.errMsgBox)
return
end

local okDec, value = pcall(cjson.decode, self.mXhrReq.response or "")

dump(value)
if not okDec or type(value) ~= "table" or type(value.Data) ~= "table" then
    ui.showFlashView({parent = self, image = nil, text = TR("获取服务器列表失败，请稍后再试或联系客服~")})
    self:preLoadResource()  -- 预加载资源
    return
end

if value.Code == 0 and type(value.Data.Server) == "table" then
    local histManageCenter = LocalData:getManageCenter()
    if histManageCenter and histManageCenter ~= self.mManageCenter then
        local addr = cc.FileUtils:getInstance():getWritablePath().."Download"
        if cc.FileUtils:getInstance():isDirectoryExist(addr) == true then
            print("luaDeleteDirExcept")
            cc.FileUtils:getInstance():removeDirectory(addr)
            LocalData:saveResourceID(0)
        end
    end
    -- 最近访问服务器列表Id
    self.mHistoryServerIdList = type(value.Data.ServerHistory) == "table" and clone(value.Data.ServerHistory) or {}
    -- 排序服务器列表
    self.mServerInfoList = clone(value.Data.Server)
    -- 获取默认选中的服务器列表
    self.mSelectServer = self:selectDefaultServer()

    if self.mSelectServer then
        LocalData:saveLoginServerInfo(self.mSelectServer)
        self.serverNameLabel:setString(self.mSelectServer.ServerName or "")
    end
elseif value.Code == 6 then --有资源更新

end

-- 缓存账户登陆相关信息 (giữ nguyên handoff_token nếu serverlist trả LoginInfo rỗng, và lưu LoginInfo thay vì bare UserID)
if value.Data.UserInfo and ((value.Data.UserInfo.UserID and value.Data.UserInfo.UserID ~= "") or (value.Data.UserInfo.LoginInfo and value.Data.UserInfo.LoginInfo ~= "")) then
    local prevInfo = NetworkResData:getUserLoginInfo() or {}
    local mergedUid = (value.Data.UserInfo.UserID and value.Data.UserInfo.UserID ~= "")
        and tostring(value.Data.UserInfo.UserID)
        or (prevInfo.UserID and tostring(prevInfo.UserID) or "")
    local mergedTok = (value.Data.UserInfo.LoginInfo and value.Data.UserInfo.LoginInfo ~= "")
        and tostring(value.Data.UserInfo.LoginInfo)
        or (prevInfo.LoginInfo and prevInfo.LoginInfo ~= "" and tostring(prevInfo.LoginInfo) or "")
    NetworkResData:setUserLoginInfo({
        UserID = mergedUid,
        LoginInfo = mergedTok,
        PartnerId = tostring(value.Data.UserInfo.PartnerId or prevInfo.PartnerId or "1"),
    })
    if mergedTok ~= "" then
        LocalData:saveLoginInfo(mergedTok)
        self.mLoginInfo = mergedTok
    elseif mergedUid ~= "" and (not self.mLoginInfo or self.mLoginInfo == "") then
        self.mLoginInfo = mergedUid
    end
end

-- 判断是否有资源需要更新
if (table.nums(value.Data.Resource) > 0) then
    local resourceList = value.Data.Resource
    local tipsLayer = require("Common.MessageBoxLayer").new({
    bgImage          = "c_43.png",
    closeBtnImage    = "",
    title            = TR("资源更新"),
    content          = string.format(TR("有新的资源需要更新，是否立即下载"), resSizeStr),
    leftBtnTitle     = TR("退出"),
    rightBtnTitle    = TR("确定"),
    rightBtnCallback = function()
    game.replaceScene(require("Login.CheckUpdateScene").new(value.Data.Resource), "CCtransitionCrossFade", 0.15)
end,
leftBtnCallback = function(parent)
--parent:removeFromParent()
--closeTopLayer()
cc.Director:getInstance():endToLua()
end
})
self:addChild(tipsLayer)

-- 检查是否支持预先获取更新大小
local MANIFEST_FILE = "project.manifest"
local STORAGE_PATH = cc.FileUtils:getInstance():getWritablePath()
if cc.Application:getInstance():getTargetPlatform() == cc.PLATFORM_OS_MAC then
    STORAGE_PATH = STORAGE_PATH .. "Inuyasha/"
end
STORAGE_PATH = STORAGE_PATH .. "Download/"
local am_ = require("Login.AssetsMgr").new{
manifest = MANIFEST_FILE,
storage  = STORAGE_PATH,
max_thread = 10,
}
am_:setPackageUrl(resourceList["Url"], resourceList["ResourceVersionName"])
tipsLayer.mMsgLabel:setString(TR("正在检查更新"))

local function set_visible(visible)
for k, v in pairs(tipsLayer.mBbtnInfoList) do
    v.button:setVisible(visible)
end
end
set_visible(false)

am_
:on(cc.EventAssetsManagerEx.EventCode.UPDATE_PROGRESSION, function(event)
if tolua.isnull(tipsLayer) then
    return
end
local assetId = event:getAssetId()
local percent = event:getPercent()

if assetId == cc.AssetsManagerExStatic.MANIFEST_ID then
    tipsLayer.mMsgLabel:setString(TR("正在检查更新 %d%%", percent))
end
end)
:on(cc.EventAssetsManagerEx.EventCode.NEW_VERSION_FOUND, function()
if tolua.isnull(tipsLayer) then
    return
end

local bytes = am_:getDownloadSize()
tipsLayer.mMsgLabel:setString(string.format(TR("有新的资源需要更新（%s），是否立即下载")
, ByteToViewStr(bytes)))
set_visible(true)
am_:release()
end)
:on(cc.EventAssetsManagerEx.EventCode.ALREADY_UP_TO_DATE, function()
if tolua.isnull(tipsLayer) then
    return
end

LayerManager.removeLayer(tipsLayer)
am_:release()
end)
:on(cc.EventAssetsManagerEx.EventCode.ERROR_DOWNLOAD_MANIFEST, function()
if tolua.isnull(tipsLayer) then
    return
end

tipsLayer.mMsgLabel:setString(TR("有新的资源需要更新，是否立即下载"))
set_visible(true)
am_:release()
end)
:preDownloadManifest()
else
self:preLoadResource()  -- 预加载资源
end
end

function StartGameScene:requestEnterGame()
    local chunksReady = true
    if __host_get_lua_chunk_progress then
        local doneFiles, totalFiles, completed, chunkErr = __host_get_lua_chunk_progress()
        chunksReady = completed and not chunkErr
    end
    if not (StartGameScene._webPreloadDone or _G.__INU_BOOT_PRELOAD_DONE__) or GoodsDjqModel == nil or not chunksReady then
        self._pendingEnterGame = true
        if not self.mScheduleHandle then
            self:preLoadResource()
        end
        return
    end
    LoadingWait:begin(self)
    local playerId = ""
    local randNum = Random()

    local tempPartnerID = IPlatform:getInstance():getConfigItem("PartnerID")
    if tempPartnerID == "1121" then -- 台湾黑桃
        tempPartnerID = tostring(NetworkResData:getUserLoginInfo().PartnerId)
    end

    LocalData:saveLoginServerInfo(self.mSelectServer)
    local tempStr = tempPartnerID..tostring(self.mSelectServer.ServerID)..
    playerId..tostring(randNum)..IPlatform:getInstance():getConfigItem("LoginKey")
    dump(tempStr, "encrypted before string:")
    local encryptedString = MD5.sumhexa(tempStr)
    local model = tostring(IPlatform:getInstance():getOSType() or "android")
    local version = tostring(IPlatform:getInstance():getOSVersion() or "1.0")
    local postData = {}
    local userInfo = NetworkResData:getUserLoginInfo() or {}
    local savedLogin = (LocalData and LocalData.getLoginInfo and LocalData:getLoginInfo()) or ""
    local fallbackTok = (type(self.mLoginInfo) == "string" and self.mLoginInfo ~= "") and self.mLoginInfo
        or (type(savedLogin) == "string" and savedLogin ~= "") and savedLogin
        or ""
    local sendLoginInfo = (userInfo.LoginInfo and userInfo.LoginInfo ~= "") and userInfo.LoginInfo or fallbackTok
    local sendUserId = (userInfo.UserID and userInfo.UserID ~= "") and userInfo.UserID or sendLoginInfo
    -- Nếu chỉ có UserID số cũ (lưu từ bản trước r194, không có handoff_token), chuyển về màn hình đăng nhập
    -- thay vì gửi Player.Login bị -1101 hiện popup "đăng nhập ở thiết bị khác".
    local isBareLegacyId = (type(sendLoginInfo) == "string" and sendLoginInfo == sendUserId and string.match(sendLoginInfo, "^%d+$") and #sendLoginInfo <= 12)
    if not self.debugName and ((sendLoginInfo == "" and sendUserId == "") or isBareLegacyId) then
        LoadingWait:ends()
        if LocalData and type(LocalData.saveLoginInfo) == "function" then
            pcall(LocalData.saveLoginInfo, LocalData, nil)
        end
        ui.showFlashView({parent = self, text = "Phiên đăng nhập cũ đã hết hạn, vui lòng đăng nhập lại!"})
        performWithDelay(self, function()
            game.replaceRootScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0)
        end, 0.5)
        return
    end
    if self.debugName then
        HttpRequest("Player", "Login_ForTest", {model, version, randNum, encryptedString, self.debugUserId, self.debugName},
        handler(self, self.responseEnterGame), true)
    else
        HttpRequest("Player", "Login", {model, version, randNum, encryptedString, sendLoginInfo, sendUserId},
        handler(self, self.responseEnterGame), true)
    end
end

function StartGameScene:responseEnterGame(response)
    if tolua.isnull(self) then
        LoadingWait:ends()
        return
    end
    launchStepInfo(6, 1, "response enter game")
    -- 需要登录游戏服务器成功
    if response and response.Status == 0 and type(response.Value) == "table" then
        --保存玩家的登录信息
        NetworkResData:setPlayerInfo(response.Value)
        --暂时保留PlayerId写文件
        LocalData:savePlayerId(response.Value.PlayerId)

        -- 初始化该玩家的最优上阵数据
        CalcPrefData:initCalcProfData(response.TimeTick, response.Value.LastLoginTime)

        local isNewPlayer = tonumber(response.Value.IsNewPlayer)
        if isNewPlayer == 0 then
            -- 获取玩家初始化数据
            self:requestGameInitData()
        elseif isNewPlayer == 1 then
            LoadingWait:ends()
            game.replaceScene(require("Login.RoleCreateScene").new(), "CCtransitionCrossFade", 0.15)
        else
            LoadingWait:ends()
            ui.showFlashView({parent = self, text = TR("登录数据异常，请重试！")})
        end
        return
    end
    LoadingWait:ends()
    local errMsg = (type(response) == "table" and (response.Msg or response.Message or response.Error))
        or "Không thể kết nối máy chủ, vui lòng thử lại!"
    if ui and type(ui.showFlashView) == "function" then
        pcall(ui.showFlashView, {parent = self, text = tostring(errMsg)})
    end
end

function StartGameScene:requestGameInitData()
    launchStepInfo(9, 0, "init data beg")
    -- 需要请求的初始化信息字段在  NetworkResData.InitLoginData 添加
    HttpRequest("Player", "GetInitData", NetworkResData.InitLoginData, handler(self, self.responseGameInitData))
end

function StartGameScene:responseGameInitData(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        NetworkResData:updateInitData(response.Value)
        launchStepInfo(9, 1, "init data end")
        -- 登陆聊天服务器
        require("Chat.ChatMng")
        launchStepInfo(9, 2, "chat init beg")
        ChatMng:new()
        launchStepInfo(9, 3, "chat init end")

        -- 给平台设置进入游戏的统计信息
        local serverInfo = LocalData:getLoginServer()
        local playerInfo = NetworkResData:getPlayerInfo()
        local enterTable = {Type="EnterGame",
        ServerID = tostring(serverInfo.ServerID),
        ServerName = serverInfo.ServerName,
        PlayerID = playerInfo.PlayerId,
        PlayerName = playerInfo.PlayerName,
        PlayerLevel = tostring(playerInfo.Lv),
        IsNewPlayer = "0"}
        IPlatform:getInstance():cpInfo(json.encode(enterTable))
        dump(enterTable, "Call IPlatform cpInfo EnterGame:")

        -- 由该函数确定该跳转到什么页面，应为如果还在新手引导期间，需要做现场回复，而不是简单地跳转到首页
        GuideMng:enterGamePage()
    else
        local errMsg = (type(response) == "table" and (response.Msg or response.Message or response.Error))
            or "Lỗi tải dữ liệu nhân vật, vui lòng bấm Vào game thử lại!"
        if not tolua.isnull(self) and ui and type(ui.showFlashView) == "function" then
            pcall(ui.showFlashView, {parent = self, text = tostring(errMsg)})
        end
    end
end

return  StartGameScene
