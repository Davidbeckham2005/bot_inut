

--[[
    文件名：LocalData.lua
	描述：保存游戏状态数据，包括玩家设置，登陆信息等等
	创建人：liaoyuangang
	创建时间：2014.03.10
-- ]]

-- 提交服务器调试信息等级
DebugInfoLv = {
    lv1 = 1, -- 最重要的调试信息，同时纪录的信息也是最简洁的，目前游戏异常信息、缺少图片信息、配置信息不全等信息都为该等级
    lv2 = 2, -- 一般重要的调试信息，对大多数玩家不会造成影响，但会有使游戏异常的风险的地方需要添加该类调试信息，详细程度一般。
    lv3 = 3, -- 不重要的调试信息，如果需要更多的调试信息来分析问题可以添加该类调试信息，该类信息应该是最详细的，比如异常的调用栈信息。
}

-- 缺少文件资源的处理函数，该函数由C++代码调用
function DealMissingFile(filename)
    print("lua DealMissingFile:", filename)
    LocalData:addMissingFile(filename)
end

-- base64编码时用的key
local base64EncodeKey = "" -- moqikaka-base64-encode-key

local loginDataFile = "LoginData.txt"       -- 保存玩家登录信息的文件
local updateDataFile = "UserData.txt"-- 保存资源在线更新信息的文件   (方便老张使用)
local gameVersionDataFile = "gameVersionData.txt" --游戏版本号
local userSettingFile = "UserSetting.txt"   -- 保存玩家设置信息的文件
local guideLogFile = "GuideLog.txt"         -- 新手引导纪录信息的文件
local noneResLogFile = "NoneResLog.txt"     -- 缺少资源纪录信息的文件
local rechargeFile = "RechargeLog.txt"       -- 充值订单记录，只记录失败的信息，供下次再次尝试
local playerIdFile = "PlayerId.txt"
local bindingCacheFile = "BindingCache.txt"     -- 绑定游客帐号暂存数据
local newTimedActivityFile = "newTimedActivity.txt" -- 新限时活动相关信息
-- .....

--- ============================ 纪录各种类型数据公用的函数 =======================
LocalData = {}
-- 初始化本地文件数据对象
function LocalData:initLocalData()
    self.mAutoLogin = true --默认自动登录第三方SDK

    self.mEncodeClass = CommunicationDataEncodeClass:new()
    self.mEncodeClass:SetKey(base64EncodeKey)

    -- 使保存在文件中的用户设置生效
    self:takeEffectUserSetting()
end

-- 读取文件的数据到内存
--[[
-- 参数：
    filename: 保存文件的文件名
    defaultRet: 如果文件不存在或为空，默认的返回值，如果改参数为nil，则返回 {}
 ]]
function LocalData:readFileData(filename, defaultRet)
    local fileUtils = cc.FileUtils:getInstance()
    local tempPath = fileUtils:getWritablePath() .. filename
    print("LocalData:readFileData:", tempPath)
    require("Common.CommonFunc")
    defaultRet = clone(defaultRet) or {}
    if io.exists(tempPath) then
        local content = io.readfile(tempPath)

        local function checkContent(aData)
            -- 简单判断数据是否为json字符串
            local ret = string.trim(aData or "")
            local tempLen = string.len(ret)
            if tempLen < 2 then
                return
            end
            local firstChar, endChar = string.sub(ret, 1, 1), string.sub(ret, -1)
            if firstChar ~= "{" and firstChar ~= "[" or endChar ~= "}" and endChar ~= "]" then
                return
            end

            return ret
        end
        local data = checkContent(content)
        if not data then
            -- 兼容加密存储的版本
            content = self.mEncodeClass:DecryptDataWithBase64(content)
            data = checkContent(content)
            if not data then
                return defaultRet
            end
        end
        if not json then
            require "cocos.cocos2d.json"
        end

        return cjson.decode(data) or defaultRet
    end
    return defaultRet
end

-- 保存内存中的数据到文件中
function LocalData:saveDataToFile(filename, data)
    data = data or {}
    local fileUtils = cc.FileUtils:getInstance()
    local tempPath = fileUtils:getWritablePath() .. filename

    if not json then
        require "cocos.cocos2d.json"
    end

    -- 存储文件改为明文存储，这里不存在信息安全大问题。
    local content = json.encode(data)
    io.writefile(tempPath, content)
end

--- ============================= 玩家登录信息相关接口 ========================

function LocalData:saveLoginServerInfo(server)
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end

    if not server then
        return
    end

    -- 保存NetworkResData中存储的登录服务器信息
    self.mLoginData.serverInfo = clone(server)
    self:saveDataToFile(loginDataFile, self.mLoginData)
end

function LocalData:getLoginServer()
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end
    return self.mLoginData.serverInfo
end

-- 保存用户登录的历史服务器列表
function LocalData:addHistoryServerList(server, manageCenter)
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end
    if not self.mLoginData.histroyList then
        self.mLoginData.histroyList = {}
    end

    -- 保存当前的ManageCenter
    self.mLoginData.ManageCenter = manageCenter
    -- 判断是否已经在最近登陆列表内
    local isExist = false
    for _,v in pairs(self.mLoginData.histroyList) do
        if v.ServerID == server.ServerID then
            isExist = true
            break;
        end
    end
    if not isExist then
        table.insert(self.mLoginData.histroyList, server)
    end
    self:saveDataToFile(loginDataFile, self.mLoginData)
end

function LocalData:getHistoryServerList()
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end

    return self.mLoginData.histroyList or {}
end

function LocalData:updateServerList(serverList, manageCenter)
    if not self.mLoginData then
        return
    end
    if not self.mLoginData.histroyList then
        if self.mLoginData.serverInfo then
            for i = 1, table.maxn(serverList) do
                local server = serverList[i]
                if self.mLoginData.serverInfo.ServerID == server.ServerID then
                    self.mLoginData.serverInfo = clone(server)
                    break
                end
            end
            self:saveDataToFile(loginDataFile, self.mLoginData)
        end
        return
    end
    -- ManageCenter地址变化，清空历史登录记录
    if self.mLoginData.ManageCenter ~= manageCenter then
        print("ManageCenter地址变化，清空历史登录记录")
        self.mLoginData.ManageCenter = manageCenter
        self.mLoginData.histroyList = nil
        self.mLoginData.serverInfo = nil
        self:saveDataToFile(loginDataFile, self.mLoginData)
        return
    end

    for i = 1, table.maxn(self.mLoginData.histroyList) do
        local oldServer = self.mLoginData.histroyList[i]
        for j = 1, table.maxn(serverList) do
            local newServer = serverList[j]
            if oldServer.ServerID  == newServer.ServerID then
                oldServer.ServerUrl = newServer.ServerUrl
                oldServer.ServerName = newServer.ServerName
                oldServer.ServerLoad = newServer.ServerLoad
                oldServer.ServerState = newServer.ServerState
                oldServer.OfficialOrTest = newServer.OfficialOrTest
                oldServer.ServerHeat = newServer.ServerHeat
            end
        end
    end

    for i = 1, table.maxn(self.mLoginData.histroyList) do
        local server = self.mLoginData.histroyList[i]
        if self.mLoginData.serverInfo.ServerID == server.ServerID then
            self.mLoginData.serverInfo = clone(server)
            break
        end
    end
    self:saveDataToFile(loginDataFile, self.mLoginData)
end

-- 保存用户登录信息
function LocalData:saveLoginAccount(loginInfo)
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end

    self.mLoginData.AccountInfo = self.mLoginData.AccountInfo or {}
    self.mLoginData.AccountInfo.account = loginInfo.account
    self.mLoginData.AccountInfo.verify = loginInfo.verify

    self:saveDataToFile(loginDataFile, self.mLoginData)
end

function LocalData:getLoginAccount()
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end

    return self.mLoginData.AccountInfo
end

--获得登录状态
function LocalData:getLoginStatus()
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end
    if self.mLoginData.LoginStatus then
        if NetworkResData:getPlayerInfo(false).PlayerId then
            return self.mLoginData.LoginStatus[NetworkResData:getPlayerInfo(false).PlayerId]
        end
    end
end

--写入状态
function LocalData:setLoginStatus(day, isTodaySelect)
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end
    if not self.mLoginData.LoginStatus then
        self.mLoginData.LoginStatus = {}
    end

    if NetworkResData:getPlayerInfo(false).PlayerId then
        if not self.mLoginData.LoginStatus[NetworkResData:getPlayerInfo(false).PlayerId] then
            self.mLoginData.LoginStatus[NetworkResData:getPlayerInfo(false).PlayerId] = {}
        end
        self.mLoginData.LoginStatus[NetworkResData:getPlayerInfo(false).PlayerId].day = day
        self.mLoginData.LoginStatus[NetworkResData:getPlayerInfo(false).PlayerId].isTodaySelect = isTodaySelect
        self:saveDataToFile(loginDataFile, self.mLoginData)
    end
end

--保存超级月卡信息
function LocalData:saveMonthCardInfos(info)
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end

    if not info then
        return
    end

    self.mLoginData.monthCardInfos = clone(info)
    self:saveDataToFile(loginDataFile, self.mLoginData)
end

--获得超级月卡信息
function LocalData:getMonthCardInfos()
    -- 如果 self.mLoginData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mLoginData then
        self.mLoginData = self:readFileData(loginDataFile)
    end
    return self.mLoginData.monthCardInfos
end


--- ============================= 在线更新信息相关接口  ===========================

-- 保存当前更新的资源版本Id
function LocalData:saveResourceID(id)
    -- 如果 self.mOnlineUpdateData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mOnlineUpdateData then
        self.mOnlineUpdateData = self:readFileData(updateDataFile)
    end

    self.mOnlineUpdateData.resourceID = id
    self:saveDataToFile(updateDataFile, self.mOnlineUpdateData)
end

-- 保存当前游戏的版本号到本地文件中
function LocalData:setGameVersion(id)
    -- 如果 self.mGameVersionData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGameVersionData then
        self.mGameVersionData = self:readFileData(gameVersionDataFile)
    end

    self.mGameVersionData.versionId = id
    self:saveDataToFile(gameVersionDataFile, self.mGameVersionData)
end

-- 获取保存在文件中的游戏到版本号，用于和当前版本比较，如果不相同，则需要删除原来的更新文件。
function LocalData:getVesion()
    -- 如果 self.mGameVersionData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGameVersionData then
        self.mGameVersionData = self:readFileData(gameVersionDataFile)
    end

    return self.mGameVersionData.versionId or 0
end

--- ============================= 玩家设置信息相关接口 ==========================

-- 获取默认用户设置
local function getDefaultUserSetting()
    local default = {
        musicEnabled = true,    -- 是否打开背景音乐，默认为 true
        effectEnabled = true,   -- 是否打开音效，默认为 true
        pushEnabled = true,     -- 是否打开消息推送，默认为 true
        musicVolume = 60,       -- 背景音乐音量，默认为 60
        effectVolume = 80,      -- 音效音量，默认为 80
        dayNightMode = "auto",  -- "auto" (19h-7h) | "day" | "night"
        vfxMode = "full",       -- "full" | "lite" | "off"
        uiIconScale = 1.0,      -- 0.85 | 1.0 | 1.12
        displayRes = "auto",    -- "auto" | "0.75" | "1.0" | "1.25" | "1.5"
        gfxCustom = false,      -- true khi người chơi chọn chế độ Tùy Chỉnh
        screenScale = "100",    -- "90" | "95" | "100"
        battleSpeed = 2,        -- 1 | 2 | 3
        battleAuto = true,      -- true | false
        showDamageNum = true,   -- true | false
    }
    return default
end

-- 恢复系统设置为默认值
function LocalData:restoreSetting()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile)
    end

    -- 把最新设置在游戏中表现出来
    local engine = cc.SimpleAudioEngine:getInstance()
    engine:resumeMusic()      -- 唤醒背景音乐
    engine:resumeAllEffects() -- 唤醒所有音效
    engine:setMusicVolume(0.6) -- 设置背景音乐音量大小
    engine:setEffectsVolume(0.8) -- 设置音效音量大小
    -- 把最新设置存到文件
    self.mUserSetting.musicEnabled = true
    self.mUserSetting.effectEnabled = true
    self.mUserSetting.pushEnabled = true
    self.mUserSetting.musicVolume = 60
    self.mUserSetting.effectVolume = 80
    self.mUserSetting.dayNightMode = "auto"
    self.mUserSetting.vfxMode = "full"
    self.mUserSetting.uiIconScale = 1.0
    self.mUserSetting.displayRes = "auto"
    self.mUserSetting.gfxCustom = false
    self.mUserSetting.screenScale = "100"
    self.mUserSetting.battleSpeed = 2
    self.mUserSetting.battleAuto = true
    self.mUserSetting.showDamageNum = true
    self:saveDataToFile(userSettingFile, self.mUserSetting)
    if type(__host_set_vfx_level) == "function" then pcall(__host_set_vfx_level, "full") end
    if type(__host_set_display_resolution) == "function" then pcall(__host_set_display_resolution, "auto") end
    if type(__host_set_screen_scale) == "function" then pcall(__host_set_screen_scale, "100") end
    if type(_G.__INU_APPLY_GLOBAL_UI_SCALE__) == "function" then
        pcall(_G.__INU_APPLY_GLOBAL_UI_SCALE__)
    end
    if _G.currViewHomeObj then
        if type(_G.currViewHomeObj.refreshDayNightNow) == "function" then
            pcall(_G.currViewHomeObj.refreshDayNightNow, _G.currViewHomeObj)
        end
        if type(_G.currViewHomeObj.applyUiIconScale) == "function" then
            pcall(_G.currViewHomeObj.applyUiIconScale, _G.currViewHomeObj)
        end
    end
end

-- 返回系统设置
--[[
-- 返回值：
    {
        musicEnabled = true,    -- 是否打开背景音乐，默认为 true
        effectEnabled = true,   -- 是否打开音效，默认为 true
        pushEnabled = true,     -- 是否打开消息推送，默认为 true
        musicVolume = 80,       -- 背景音乐音量，默认为 80
        effectVolume = 80,      -- 音效音量，默认为 80
    }
 ]]
function LocalData:getSetting()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then

        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting
end

-- 获取用户设置的背景音乐是否打开
function LocalData:getMusicEnabled()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting.musicEnabled
end

-- 系统设置背景音乐开关
function LocalData:setMusicEnabled(enable)
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    self.mUserSetting.musicEnabled = enable
    self:saveDataToFile(userSettingFile, self.mUserSetting)

    local engine = cc.SimpleAudioEngine:getInstance()
    if enable then
        engine:resumeMusic()
    else
        engine:pauseMusic()
    end
end

-- 获取用户设置的音效是否打开
function LocalData:getEffectEnabled()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting.effectEnabled
end

-- 系统设置音效开关
function LocalData:setEffectEnabled(enable)
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    self.mUserSetting.effectEnabled = enable
    self:saveDataToFile(userSettingFile, self.mUserSetting)

    local engine = cc.SimpleAudioEngine:getInstance()
    if enable then
        engine:resumeAllEffects()
    else
        engine:pauseAllEffects()
    end
end

-- 获取用户设置的消息推送是否打开
function LocalData:getPushEnabled()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting.pushEnabled
end

-- 系统设置消息推送开关
function LocalData:setPushEnabled(enable)
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    self.mUserSetting.pushEnabled = enable
    self:saveDataToFile(userSettingFile, self.mUserSetting)
end

-- 获取用户设置的背景音乐音量
function LocalData:getMusicVolume()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting.musicVolume
end

-- 系统设置背景音乐音量
function LocalData:setMusicVolume(volume)
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    self.mUserSetting.musicVolume = volume
    self:saveDataToFile(userSettingFile, self.mUserSetting)
    --
    cc.SimpleAudioEngine:getInstance():setMusicVolume(volume/100.0)
end

-- 获取用户设置的音效音量
function LocalData:getEffectVolume()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    return self.mUserSetting.effectVolume
end

-- 系统设置音效音量
function LocalData:setEffectVolume(volume)
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    self.mUserSetting.effectVolume = volume
    self:saveDataToFile(userSettingFile, self.mUserSetting)
    --
    cc.SimpleAudioEngine:getInstance():setEffectsVolume(volume/100.0)
end

-- 使历史纪录文件中保存的用户设置生效
function LocalData:takeEffectUserSetting()
    -- 如果 self.mUserSetting为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end

    self:setMusicVolume(self.mUserSetting.musicVolume or 80)
    self:setEffectVolume(self.mUserSetting.effectVolume or 80)
    _G.__INU_LUA_VFX_MODE__ = self:getVfxMode()
    if type(__host_set_screen_scale) == "function" and self.mUserSetting.screenScale then
        pcall(__host_set_screen_scale, tostring(self.mUserSetting.screenScale))
    end
end

function LocalData:_ensureUserSetting()
    if not self.mUserSetting then
        self.mUserSetting = self:readFileData(userSettingFile, getDefaultUserSetting())
    end
    return self.mUserSetting
end

function LocalData:getDayNightMode()
    local s = self:_ensureUserSetting()
    local m = tostring(s.dayNightMode or "auto")
    if m ~= "auto" and m ~= "day" and m ~= "night" then m = "auto" end
    return m
end

function LocalData:setDayNightMode(mode)
    local s = self:_ensureUserSetting()
    local m = tostring(mode or "auto")
    if m ~= "auto" and m ~= "day" and m ~= "night" then m = "auto" end
    s.dayNightMode = m
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getVfxMode()
    local s = self:_ensureUserSetting()
    local m = string.lower(tostring(s.vfxMode or "full"))
    if m ~= "full" and m ~= "lite" and m ~= "off" then m = "full" end
    return m
end

function LocalData:setVfxMode(mode)
    local s = self:_ensureUserSetting()
    local m = string.lower(tostring(mode or "full"))
    if m ~= "full" and m ~= "lite" and m ~= "off" then m = "full" end
    s.vfxMode = m
    _G.__INU_LUA_VFX_MODE__ = m
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getUiIconScale()
    local s = self:_ensureUserSetting()
    local sc = tonumber(s.uiIconScale) or 1.0
    if sc < 0.75 or sc > 1.25 then sc = 1.0 end
    return sc
end

function LocalData:setUiIconScale(scaleVal)
    local s = self:_ensureUserSetting()
    local sc = tonumber(scaleVal) or 1.0
    if sc < 0.75 then sc = 0.75 elseif sc > 1.25 then sc = 1.25 end
    s.uiIconScale = sc
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getDisplayRes()
    local s = self:_ensureUserSetting()
    local m = string.lower(tostring(s.displayRes or "auto"))
    if m ~= "auto" and m ~= "0.75" and m ~= "1.0" and m ~= "1.25" and m ~= "1.5" then m = "auto" end
    return m
end

function LocalData:setDisplayRes(mode)
    local s = self:_ensureUserSetting()
    local m = string.lower(tostring(mode or "auto"))
    if m ~= "auto" and m ~= "0.75" and m ~= "1.0" and m ~= "1.25" and m ~= "1.5" then m = "auto" end
    s.displayRes = m
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getGfxCustom()
    local s = self:_ensureUserSetting()
    return s.gfxCustom == true
end

function LocalData:setGfxCustom(enabled)
    local s = self:_ensureUserSetting()
    s.gfxCustom = (enabled == true)
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getScreenScale()
    local s = self:_ensureUserSetting()
    local m = tostring(s.screenScale or "100")
    if m ~= "90" and m ~= "95" and m ~= "100" then m = "100" end
    return m
end

function LocalData:setScreenScale(mode)
    local s = self:_ensureUserSetting()
    local m = tostring(mode or "100")
    if m ~= "90" and m ~= "95" and m ~= "100" then m = "100" end
    s.screenScale = m
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getBattleSpeed()
    local s = self:_ensureUserSetting()
    local sp = tonumber(s.battleSpeed) or 2
    if sp ~= 1 and sp ~= 2 and sp ~= 3 then sp = 2 end
    return sp
end

function LocalData:setBattleSpeed(sp)
    local s = self:_ensureUserSetting()
    local n = tonumber(sp) or 2
    if n ~= 1 and n ~= 2 and n ~= 3 then n = 2 end
    s.battleSpeed = n
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getBattleAuto()
    local s = self:_ensureUserSetting()
    if s.battleAuto == nil then return true end
    return s.battleAuto and true or false
end

function LocalData:setBattleAuto(enable)
    local s = self:_ensureUserSetting()
    s.battleAuto = enable and true or false
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getDamageNumMode()
    local s = self:_ensureUserSetting()
    local m = s.damageNumMode
    if m == "after_skill" then
        return "total_only"
    end
    if m == "off" or m == "per_hit" or m == "total_only" or m == "both" then
        return m
    end
    if s.showDamageNum == false then
        return "off"
    end
    return "per_hit"
end

function LocalData:setDamageNumMode(mode)
    local s = self:_ensureUserSetting()
    if mode == "after_skill" then
        mode = "total_only"
    end
    if mode ~= "off" and mode ~= "per_hit" and mode ~= "total_only" and mode ~= "both" then
        mode = "per_hit"
    end
    s.damageNumMode = mode
    s.showDamageNum = (mode ~= "off")
    self:saveDataToFile(userSettingFile, s)
end

function LocalData:getShowDamageNum()
    return self:getDamageNumMode() ~= "off"
end

function LocalData:setShowDamageNum(enable)
    self:setDamageNumMode(enable and "per_hit" or "off")
end

--- ================================ 新手引导纪录信息相关接口 ==========================

-- 获取新手引导的文件缓存数据
function LocalData:getGuideData(playerId)
    if not playerId or playerId == "" then
        return {}
    end
    -- 如果 self.mGuideData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    if not self.mGuideData then
        self.mGuideData = {}
        self:saveDataToFile(guideLogFile, self.mGuideData)
    end
    return clone(self.mGuideData[playerId])
end

-- 保存新手引导数据到文件中
--[[
-- 参数
    guideId：引导Id
    ordinal：当前步骤
 ]]
function LocalData:saveGuideData(playerId, guideId, ordinal)
    if not playerId or playerId == "" then
        return
    end
    -- 如果 self.mGuideData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    if not self.mGuideData[playerId] then
        self.mGuideData[playerId] = {}
    end

    local foundOld = false
    for _, item in pairs(self.mGuideData[playerId]) do
        if item.guideId == guideId then
            item.guideId = guideId
            item.ordinal = ordinal
            foundOld = true
            break
        end
    end
    if not foundOld then
        local tempItem = {}
        tempItem.guideId = guideId
        tempItem.ordinal = ordinal
        table.insert(self.mGuideData[playerId], tempItem)
    end

    self:saveDataToFile(guideLogFile, self.mGuideData)
end

-- 获取战斗章节引导信息
function LocalData:getBattleChapterData(playerId, chapterId)
    if not playerId or playerId == "" or not chapterId then
        return nil
    end
    -- 如果 self.mGuideData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    if not self.mGuideData.battleChapter then
        self.mGuideData.battleChapter = {}
    end

    if not self.mGuideData.battleChapter[playerId] then
        return nil
    end

    chapterId = tostring(chapterId) -- 转化为json保存时，索引不能为数字
    return clone(self.mGuideData.battleChapter[playerId][chapterId])
end

-- 保存战斗章节引导信息
function LocalData:saveBattleChapterData(playerId, chapterId, data)
    if not playerId or playerId == "" or not chapterId then
        return
    end
    -- 如果 self.mGuideData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    if not self.mGuideData.battleChapter then
        self.mGuideData.battleChapter = {}
    end
    if not self.mGuideData.battleChapter[playerId] then
        self.mGuideData.battleChapter[playerId] = {}
    end

    chapterId = tostring(chapterId) -- 转化为json保存时，索引不能为数字
    self.mGuideData.battleChapter[playerId][chapterId] = clone(data)
    self:saveDataToFile(guideLogFile, self.mGuideData)
end

-- 获取战斗关卡是否已播放了对话信息
--[[
-- 参数
    nodeId：关卡Id
    dlgType = ：关卡对话类型，在 EnumType.lua文件的BattleNodeDlgType 中定义
    playerId： 玩家Id, 默认为当前登陆玩家的Id
-- 返回值
    如果已播放了该类型的对话返回true，否则返回false或nil
 ]]
function LocalData:getBattleNodeDlg(nodeId, dlgType, playerId)
    if not nodeId or not dlgType then
        print("LocalData:getBattleNodeDlg not nodeId or not dlgType, so return")
        return false
    end
    require("Data.NetworkResData")
    playerId = playerId or NetworkResData:getPlayerInfo().PlayerId
    -- 如果 self.mGuideData为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    if not self.mGuideData.battleNode then
        return false
    end
    if not self.mGuideData.battleNode[playerId] then
        return false
    end
    nodeId = tostring(nodeId) -- 转化为json保存时，索引不能为数字
    local battleNodeData = self.mGuideData.battleNode[playerId][nodeId]
    if not battleNodeData then
        return false
    end

    require("Data.EnumType")
    if dlgType == BattleNodeDlgType.eClickNode then
        return battleNodeData.clickNode
    elseif dlgType == BattleNodeDlgType.eFirstBefore then
        return battleNodeData.firstBefore
    elseif dlgType == BattleNodeDlgType.eFirstAfter then
        return battleNodeData.firstAfter
    elseif dlgType == BattleNodeDlgType.eSecondBefore then
        return battleNodeData.secondBefore
    elseif dlgType == BattleNodeDlgType.eSecondAfter then
        return battleNodeData.secondAfter
    elseif dlgType == BattleNodeDlgType.eThirdBefore then
        return battleNodeData.thirdBefore
    elseif dlgType == BattleNodeDlgType.eThirdAfter then
        return battleNodeData.thirdAfter
    end
end

-- 保存战斗关卡是否已播放对话信息
--[[
-- 参数
    nodeId = 关卡Id
    dlgTypeList = {BattleNodeDlgType.eClickNode, BattleNodeDlgType.eFirstBefore, ...} ：关卡对话类型列表，在 EnumType.lua文件的BattleNodeDlgType 中定义
    playerId  -- 玩家Id, 默认为当前登陆玩家的Id
 ]]
function LocalData:setBattleNodeDlg(nodeId, dlgTypeList, playerId)
    if not nodeId or not dlgTypeList then
        return
    end
    -- 如果 self.mGuideData 为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mGuideData then
        self.mGuideData = self:readFileData(guideLogFile)
    end

    require("Data.NetworkResData")
    playerId = playerId or NetworkResData:getPlayerInfo().PlayerId
    if not self.mGuideData.battleNode then
        self.mGuideData.battleNode = {}
    end
    if not self.mGuideData.battleNode[playerId] then
        self.mGuideData.battleNode[playerId] = {}
    end

    nodeId = tostring(nodeId)   -- 转化为json保存时，索引不能为数字
    if not self.mGuideData.battleNode[playerId][nodeId] then
        self.mGuideData.battleNode[playerId][nodeId] = {}
    end

    require("Data.EnumType")
    for _, item in pairs(dlgTypeList) do
        if item == BattleNodeDlgType.eClickNode then
            self.mGuideData.battleNode[playerId][nodeId].clickNode = true
        elseif item == BattleNodeDlgType.eFirstBefore then
            self.mGuideData.battleNode[playerId][nodeId].firstBefore = true
        elseif item == BattleNodeDlgType.eFirstAfter then
            self.mGuideData.battleNode[playerId][nodeId].firstAfter = true
        elseif item == BattleNodeDlgType.eSecondBefore then
            self.mGuideData.battleNode[playerId][nodeId].secondBefore = true
        elseif item == BattleNodeDlgType.eSecondAfter then
            self.mGuideData.battleNode[playerId][nodeId].secondAfter = true
        elseif item == BattleNodeDlgType.eThirdBefore then
            self.mGuideData.battleNode[playerId][nodeId].thirdBefore = true
        elseif item == BattleNodeDlgType.eThirdAfter then
            self.mGuideData.battleNode[playerId][nodeId].thirdAfter = true
        end
    end

    self:saveDataToFile(guideLogFile, self.mGuideData)
end

--- ========================= 纪录缺少资源、运行错误、提价服务器调试信息等相关接口 ========================
--- 由于可能在一时间段内可能频繁调用添加信息的接口，所以在写文件时不是及时写入,以提高有效的运行效率
--- 目前根据纪录信息的重要程度和详细程度分为 1、2、3 三个等级
-- 等级 1: 最重要的调试信息，同时纪录的信息也是最简洁的，目前游戏异常信息、缺少图片信息、配置信息不全等信息都为该等级
-- 等级 2: 一般重要的调试信息，对大多数玩家不会造成影响，但会有使游戏异常的风险的地方需要添加该类调试信息，详细程度一般。
-- 等级 3: 不重要的调试信息，如果等级1和等级2的调试信息都无法分析出问题的原因，需要更多的调试信息是可以添加该类调试信息，该类信息应该是最详细的，比如异常的调用栈信息。

-- 获取缺少资源信息
function LocalData:getNoneResData()
    -- 如果 self.mNoneResData 为nil表示还没有从文件中读取过数据，需要从文件中读取原始数据
    if not self.mNoneResData then
        self.mNoneResData = {}
        return self.mNoneResData
    end

    local ret = {}
    for _, item in pairs(self.mNoneResData) do
        local tempStr = self.mEncodeClass:EncryptDataAndBase64(item, string.len(item))
        table.insert(ret, tempStr)
    end
    return ret
end

-- 缺少资源缓存数据中添加数据纪录
--[[
-- 参数
    aTable: 缓存调试信息的表
    aData: 需要提交的调试信息内容
    debugInfoLv: DebugInfoLv类型中定义的等级
 ]]
function LocalData:insertNoneDataToTable(aData, debugInfoLv)
    if not aData or aData == "" then
        return
    end
    debugInfoLv = debugInfoLv or DebugInfoLv.lv3 -- 默认为最低级别
    require("Data.NetworkResData")
    local playerInfo = NetworkResData:getPlayerInfo()
    local serverNeedLv = playerInfo and playerInfo.AppErrorLevel or DebugInfoLv.lv1 -- 默认为最重要等级
    if serverNeedLv < debugInfoLv then -- 如果传入的信息等级比服务器需要的等级大，则抛弃
        return
    end

    if not self.mNoneResData then
        self.mNoneResData = {}
    end
    local foundSame = false
    if not self.mAllNoneResData then   -- mAllNoneResData 用于纪录程序运行期间所有需要提交服务器的信息，mNoneResData 纪录还未提交服务器的信息
        self.mAllNoneResData = clone(self.mNoneResData)
    end
    for index, item in pairs(self.mAllNoneResData) do
        if item == aData then
            foundSame = true
            break
        end
    end

    if not foundSame then
        table.insert(self.mNoneResData, aData)
        table.insert(self.mAllNoneResData, aData)
    end
end

-- 向缓存中添加缺少图片资源的信息
function LocalData:addMissingFile(noneImgName)
    if not noneImgName or type(noneImgName) ~= "string" or noneImgName == "" then
        return
    end

    local tempDevice = IPlatform:getInstance():getConfigItem("Product") .. IPlatform:getInstance():getConfigItem("Model")
    local tempStr = string.format("设备'%s' 缺少文件：%s", tempDevice, noneImgName)
    release_print(tempStr)
    self:insertNoneDataToTable(tempStr, DebugInfoLv.lv1)
end

-- 向缓存中添加缺少配置文件条目的信息
function LocalData:addNoneConfigItem(tableName, noneConfigId)
    if not tableName or not noneConfigId then
        return
    end
     -- 需要忽略的表
    local ignoreConfig = {
        HeroStepRelation = true,
        EquipStepRelation = true,
        TreasureLvRelation = true,
    }
    if ignoreConfig[tableName] then
        return
    end

    local tempStr = string.format("表“%s”中缺少Id为“%s”的条目", tostring(tableName), tostring(noneConfigId))
    self:insertNoneDataToTable(tempStr, DebugInfoLv.lv1)
end

-- 向缓存中添加错误信息
function LocalData:addErrorInfo(errorStr, debugInfoLv)
    if not errorStr or errorStr == "" then
        return
    end

    local tempDevice = IPlatform:getInstance():getConfigItem("Product") .. IPlatform:getInstance():getConfigItem("Model")
    local tempStr = string.format("设备'%s' 出错：%s", tempDevice, errorStr)
    release_print(tempStr)
    self:insertNoneDataToTable(tempStr, debugInfoLv or DebugInfoLv.lv1)
end

-- 向缓存中添加一条调试的信息
function LocalData:addDebugData(resInfo, debugInfoLv)
    if not resInfo then
        return
    end

    self:insertNoneDataToTable(resInfo, debugInfoLv or DebugInfoLv.lv3)
end

-- 清空缺少资源信息列表
function LocalData:clearNoneResData()
    if not self.mNoneResData then
        return
    end
    self.mNoneResData = {}
end

--- ================================ 充值订单日志 ===================================
function LocalData:saveRechargeLog(data)
    print("saveRechargeLog beg")
    if not self.mRechargeLog then
        self.mRechargeLog = {}
    end
    table.insert(self.mRechargeLog, data)
    self:saveDataToFile(rechargeFile, self.mRechargeLog)
    print("saveRechargeLog end = ", table.maxn(self.mRechargeLog))
end

function LocalData:clearRechargeLog(orderId)
    if self.mRechargeLog then
        print("clearRechargeLog beg = ", orderId)
        local index = 0
        for i = 1, table.maxn(self.mRechargeLog) do
            local v = self.mRechargeLog[i]
            if v.OrderID == orderId then
                index = i
                break
            end
        end
        if index > 0 then
            table.remove(self.mRechargeLog, index)
            dump(self.mRechargeLog)
        end
        self:saveDataToFile(rechargeFile, self.mRechargeLog)
        print("clearRechargeLog end =", table.maxn(self.mRechargeLog))
    end
end

function LocalData:readRechargeLog()
    print("readRechargeLog")
    self.mRechargeLog = self:readFileData(rechargeFile)
    print("rechargeLog count = ", table.maxn(self.mRechargeLog))
    return self.mRechargeLog
end

---保存PlayerId, 避免NetWorkResData中的数据被污染导致请求失败
function LocalData:savePlayerId(playerId)
    if not self.mPlayer then
        self.mPlayer = {}
    end
    self.mPlayer.PlayerId = playerId
    self:saveDataToFile(playerIdFile, self.mPlayer)
end

function LocalData:clearPlayerId()
    self.mPlayer = {}
    self:saveDataToFile(playerIdFile, self.mPlayer)
end

function LocalData:readPlayerId()
    self.mPlayer = self:readFileData(playerIdFile)
    if not self.mPlayer then
        self.mPlayer = {}
        self.mPlayer.PlayerId = ""
    end
    return self.mPlayer.PlayerId
end

---
function LocalData:saveNewTimedActivity(data)
    local saveData = {}
    saveData.timeTick = saveData.timeTick
    saveData.timedActivity = {}
    for key, value in pairs(data and data.timedActivity or {}) do
        saveData.timedActivity[tostring(key)] = value
    end
    saveData.newTimedActivity = {}
    for key, value in pairs(data and data.newTimedActivity or {}) do
        saveData.newTimedActivity[tostring(key)] = value
    end

    self:saveDataToFile(newTimedActivityFile, saveData)
end

function LocalData:getNewTimedActivity()
    local tempData = self:readFileData(newTimedActivityFile)
    local ret = {}
    ret.timeTick = tempData.timeTick
    ret.timedActivity = {}
    for key, value in pairs(tempData and tempData.timedActivity or {}) do
        ret.timedActivity[tonumber(key)] = value
    end
    ret.newTimedActivity = {}
    for key, value in pairs(tempData and tempData.newTimedActivity or {}) do
        ret.newTimedActivity[tonumber(key)] = value
    end

    return ret
end

--- ================================ 不需要保存到文件中的信息 =========================

-- 保存和读取当前登录ID
function LocalData:saveLoginInfo(info)
    self.mLoginInfo = info
end

function LocalData:getLoginInfo()
    return self.mLoginInfo
end

--设置和读取预加载状态
function LocalData:setPreLoadStatus(status)
    self.mIsPreLoad = status
end

function LocalData:getPreLoadStatus()
    return self.mIsPreLoad or false
end

function LocalData:isAutoLogin()
    return self.mAutoLogin
end

function LocalData:setAutoLogined()
    self.mAutoLogin = false
end

-- ManageCenter 和 版本号信息
function LocalData:saveManageCenter(manageCenter)
    print("select =", manageCenter)
    self.mManageCenter = manageCenter
end

function LocalData:getManageCenter()
    return self.mManageCenter
end

function LocalData:saveDebugVersion(version)
    self.mDebugVersion = version
end

function LocalData:getDebugVersion()
    print("DebugVersion=", self.mDebugVersion)
    return self.mDebugVersion
end

function LocalData:getResourceVersionName()
    if not self.mResourceName then
        -- 加载资源版本号
        local MANIFEST_FILE = "project.manifest"
        local STORAGE_PATH = cc.FileUtils:getInstance():getWritablePath() .. "Download/"
        local am_ = require("Login.AssetsMgr").new{
            manifest = MANIFEST_FILE,
            storage  = STORAGE_PATH,
        }
        self.mResourceName = am_:getLocalManifest():getVersion()
        am_:release()
    end

    return self.mResourceName or ""
end


---------------- bindingCache ----------------
function LocalData:setBindingInfo(info)
    self:saveDataToFile(bindingCacheFile, info)
    self.mBindingInfo = info
end

function LocalData:getBindingInfo()
    if not self.mBindingInfo then
        self.mBindingInfo = self:readFileData(bindingCacheFile)
    end
    return self.mBindingInfo
end

-- 初始化历史数据
LocalData:initLocalData()
