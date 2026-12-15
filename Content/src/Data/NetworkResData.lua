--[[
    文件名：NetWorkResData.lua
	描述： 服务器返回的相关缓存数据
	创建人：shuaixitao
	创建时间：2014.03.21
-- ]]

require("Config.Enums")

-- 卡槽的总数(包括可以战斗的学员最大个数和小伙伴入口位置)
MAX_HERO_SLOT_COUNT = 7
-- 可上阵小伙伴的最大数目
MAX_MATE_SLOT_COUNT = 10   -- 最终数据通过配置表计算
-- 点星可以开启的小伙伴最大数目
MAX_MATE_SLOT_COUNT_STAR = 8  -- 最终数据通过配置表计算

-- 通过配置表计算小伙伴的最大数目和通过点星可以开启的最大数目
local function setMateSlotMaxCount()
    require("Config.AttrtreeSlotRelation")
    require("Config.VipSlotRelation")
    -- 先计算点星可以开启的小伙伴最大数目
    local mateStarIndexIncr = 20
    local tempMax = 0
    for index, item in pairs(AttrtreeSlotRelation.items or {}) do
        if index > mateStarIndexIncr then
            tempMax = math.max(tempMax, index - mateStarIndexIncr)
        end
    end
    MAX_MATE_SLOT_COUNT_STAR = tempMax
    -- 再计算可上阵小伙伴的最大数目
    MAX_MATE_SLOT_COUNT = MAX_MATE_SLOT_COUNT_STAR + VipSlotRelation.items_count
end
setMateSlotMaxCount()

NetworkResData = {
    --- 当前服务器时间戳
    mTimeTick = 0,
    mZoneInfo = {},
    --- 玩家登录后需要获取的初始数据定义
    InitLoginData = {
        1,      --:玩家信息
        1,      --模块开启信息
        1,       --玩家装备信息
        1,       --玩家装备洗炼记录信息(移动到EquipBLL里面的GetExtraEquipAttrRecordList方法)
        1,       --武将碎片信息
        1,       --装备碎片信息
        1,       --道具
        1,       --玩家宝物信息
        1,       --玩家宝物碎片信息
        1,       --卡槽信息
        1,       --学员信息
        1,       --布阵信息
        1,       --小伙伴信息
        1,       --背包信息
        1,       --玩家技能列表信息，格式参考获取技能列表格式
        1,       --充值配置信息
        1,       --玩家星宿信息
        1,       --玩家妖灵果信息(包含碎片)
        1,       --玩家新妖灵
        1,       --时装
                 --其他:需要时再加
    },

    -- 模块信息
    mModuleInfo = {},
    --- 新学员实例Id列表
    mNewHeroIdList = {},
    --- 新装备实例Id列表
    mNewEquipIdList = {},
    --- 新宝物实例Id列表
    mNewTreasureIdList = {},
    --- 新道具实例Id列表
    mNewGoodsIdList = {},
    ----
    mNewGodindiaSmallList = {},
    --
    mNewGodindiaBigList = {},
    --- 小红点信息
    mRedDotInfo = {},
    --- 公会信息
    mGuildInfo = {
        PlayerGuildInfo = {},
        GuildInfo       = {},
        GuildBuildInfo  = {},
        GlobalGuildRedInfo = {},
        GlobalGuildNewsInfo = {},
    },
    -- 支持的所有通用活动
    mAllCommonHoliday = {
        [ModuleSub.eCommonHoliday1] = true,    -- "通用活动-累计充值"
        [ModuleSub.eCommonHoliday2] = true,    -- "通用活动-单笔充值"
        [ModuleSub.eCommonHoliday3] = true,    -- "通用活动-兑换"
        [ModuleSub.eCommonHoliday4] = true,    -- "通用活动-宝库抽奖"
        [ModuleSub.eCommonHoliday5] = true,    -- "通用节日-摇钱树"
        [ModuleSub.eCommonHoliday6] = true,    -- "通用节日-砸金蛋"
        [ModuleSub.eCommonHoliday7] = true,    -- "通用节日-财神送喜"
        [ModuleSub.eCommonHoliday8] = true,    -- "通用节日-累计登录"
        [ModuleSub.eCommonHoliday9] = true,    -- "通用节日-消费送"
        [ModuleSub.eCommonHoliday10] = true,    -- "通用节日-BOSS掉落"
        [ModuleSub.eCommonHoliday11] = true,    -- "通用节日-积分商城"
        [ModuleSub.eCommonHoliday12] = true,    -- "通用节日-新累计充值"
    },
    -- 支持的所有节日活动
    mAllFestivalActivity = {
        [ModuleSub.eFestivalActivity1] = true,    -- "节日活动-累计充值"
        [ModuleSub.eFestivalActivity2] = true,    -- "节日活动-单笔充值"
        [ModuleSub.eFestivalActivity3] = true,    -- "节日活动-兑换"
        [ModuleSub.eFestivalActivity4] = true,    -- "节日活动-宝库抽奖"
        [ModuleSub.eFestivalActivity5] = true,    -- "节日活动-摇钱树"
        [ModuleSub.eFestivalActivity6] = true,    -- "节日活动-砸金蛋"
        [ModuleSub.eFestivalActivity7] = true,    -- "节日活动-财神送喜"
        [ModuleSub.eFestivalActivity8] = true,    -- "节日活动-累计登录"
        [ModuleSub.eFestivalActivity9] = true,    -- "节日活动-消费送"
        [ModuleSub.eFestivalActivity10] = true,    -- "节日活动-BOSS掉落"
        [ModuleSub.eFestivalActivity11] = true,    -- "节日活动-积分商城"
        [ModuleSub.eFestivalActivity12] = true,    -- "节日活动-新累计充值"
    },
    --需要踢掉的限时活动
    mNeedEliminateActivity =
    {
        [ModuleSub.eTimedWelfareMaxJJC] = true,   -- "福利多多-競技場"
        [ModuleSub.eTimedWelfareMaxYCJK] = true,    -- "福利多多-勇闖金庫"
        [ModuleSub.eTimedWelfareMaxDWDH] = true, -- "福利多多-鬥武大會"
        [ModuleSub.eTimedWelfareMaxBDD] = true,  -- "福利多多-血戰妖域戰功翻倍"
    }

}

--- ========can========= 模块私有接口，只在本模块内调用 =======================
--- 修改学员、装备、宝物...数据缓存列表中的一条记录，
--[[
-- 参数
    srcTable: 需要修改的表，要求表中的每一条记录都包含“Id”字段
    dstItem: 修改后的数据，数据内容为，记录中必须包含“Id”字段
    {
        Id: 实体Id
        ...
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
-- 弱引用哈希索引：将 modifyTableItem 从 O(N) 降为均摊 O(1)，deleteTableItems 从 O(N*M + N^2) 降为 O(N + M)
local _tableIdIndexCache = setmetatable({}, { __mode = "k" })

local function invalidateTableIdIndex(srcTable)
    if srcTable then
        _tableIdIndexCache[srcTable] = nil
    end
end

local function _getOrBuildIdIndex(srcTable)
    local idxMap = _tableIdIndexCache[srcTable]
    local curLen = #srcTable
    if idxMap and idxMap.__len == curLen then
        return idxMap
    end
    idxMap = { __len = curLen }
    for index, item in pairs(srcTable) do
        if type(item) == "table" and item.Id then
            idxMap[item.Id] = index
        end
    end
    _tableIdIndexCache[srcTable] = idxMap
    return idxMap
end

local function modifyTableItem(srcTable, dstItem, needInsert)
    if (not srcTable or not dstItem or not IdIsValid(dstItem.Id)) then
        return false
    end
    local targetId = dstItem.Id
    local idxMap = _getOrBuildIdIndex(srcTable)
    local hitIdx = idxMap[targetId]
    if hitIdx ~= nil then
        local existing = srcTable[hitIdx]
        if type(existing) == "table" and existing.Id == targetId then
            srcTable[hitIdx] = clone(dstItem)
            return true
        end
        -- 外部直接改写了表结构导致索引失效，重建一次索引
        _tableIdIndexCache[srcTable] = nil
        idxMap = _getOrBuildIdIndex(srcTable)
        hitIdx = idxMap[targetId]
        if hitIdx ~= nil and type(srcTable[hitIdx]) == "table" and srcTable[hitIdx].Id == targetId then
            srcTable[hitIdx] = clone(dstItem)
            return true
        end
    end
    if needInsert then
        local newIdx = #srcTable + 1
        srcTable[newIdx] = clone(dstItem)
        idxMap[targetId] = newIdx
        idxMap.__len = newIdx
    end
    return false
end

--- 删除学员、装备、宝物...数据缓存列表中的一组记录（单趟原地压缩 O(N + M)）
--[[
-- 参数
    srcTable: 需要修改的表，要求表中的每一条记录都包含“Id”字段
    needDelList: 需要删除的记录列表，要求表中的每一条记录都包含“Id”字段
    {
        Id: 实体Id
        ...
    }
--]]
local function deleteTableItems(srcTable, needDelList)
    if (not srcTable or not needDelList) then
        return
    end
    local delSet = {}
    local hasDel = false
    for _, item in pairs(needDelList) do
        local id = type(item) == "table" and item.Id or item
        if id then
            delSet[id] = true
            hasDel = true
        end
    end
    if not hasDel then
        return
    end

    -- 数组部分单趟原地压缩 O(N)，零 table.remove 搬移
    local n = #srcTable
    local writeIdx = 0
    local newIdxMap = {}
    for readIdx = 1, n do
        local srcItem = srcTable[readIdx]
        if srcItem and not (type(srcItem) == "table" and delSet[srcItem.Id]) then
            writeIdx = writeIdx + 1
            if writeIdx ~= readIdx then
                srcTable[writeIdx] = srcItem
            end
            if type(srcItem) == "table" and srcItem.Id then
                newIdxMap[srcItem.Id] = writeIdx
            end
        end
    end
    for i = writeIdx + 1, n do
        srcTable[i] = nil
    end
    -- 兼容非连续/字典键的罕见情况
    for k, srcItem in pairs(srcTable) do
        if type(k) ~= "number" or k < 1 or k > writeIdx or math.floor(k) ~= k then
            if type(srcItem) == "table" and delSet[srcItem.Id] then
                srcTable[k] = nil
            elseif type(srcItem) == "table" and srcItem.Id then
                newIdxMap[srcItem.Id] = k
            end
        end
    end
    newIdxMap.__len = writeIdx
    _tableIdIndexCache[srcTable] = newIdxMap
end

--- ========================================================

-- 保存账户登陆相关信息（与游戏登陆有区别，可能多个游戏服务器登陆信息对应一个账户登陆信息，账户登陆信息与渠道相关，游戏登陆与渠道不相关）
--[[
-- 缓存的数据格式为：
    {
        LoginInfo:
        UserID:
        ExtraData:
    }
 ]]
function NetworkResData:setUserLoginInfo(value)
    if not value then
        self.mUserLoginInfo = nil
    else
        if not self.mUserLoginInfo then
            self.mUserLoginInfo = {}
        end
        for key, item in pairs(value) do
            self.mUserLoginInfo[key] = item
        end
    end
end

function NetworkResData:getUserLoginInfo()
    return self.mUserLoginInfo
end

--- 清空玩家角色缓存数据
function NetworkResData:clearPlayerCacheInfo()
    self.mTimeTick = 0
    if GuideMng then
        GuideMng.mEventIdMap = nil
        GuideMng.mLevelGuideIdMap = nil
        GuideMng.mAppendGuideIdMap = nil
        GuideMng.mSpecialGuideMap = nil
    end

    -- 卸载定时器的
    self:unInstallTimer()
    if CalcPrefData and CalcPrefData.stopCheck then
        CalcPrefData:stopCheck()
    end
    if self.mPlayerInfo then
        CalcPrefData:setPlayerInit(false)
    end

    -- 重置角色的基本信息
    self.mPlayerInfo = nil
    self.mUpdateLvInfo = nil
    -- 清空学员列表及辅助索引
    self.mHeroList = nil
    self.mHeroAssistCache = nil
    -- 清空装备列表及辅助索引
    self.mEquipList = nil
    self.mEquipAssistCache = nil
    -- 清空宝物列表及辅助索引
    self.mTreasureList = nil
    self.mTreasureAssistCache = nil
    -- 清空物品道具、学员碎片、装备碎片 列表
    self.mGoodsList = nil
    -- 清空宝物碎片列表
    self.mTreasureDebrisInfo = nil
    -- 清空背包缓存信息　
    self.mBagInfo = nil
    -- 清空阵容缓存信息及衍生上阵索引
    self.mFormationInfo = nil
    self.mInFormationData = nil
    -- 清空主角技能缓存数据
    self.mSkillList = nil
    -- 清空公会信息
    self.mGuildInfo = {
        PlayerGuildInfo = {},
        GuildInfo       = {},
        GuildBuildInfo  = {},
        GlobalGuildRedInfo = {},
        GlobalGuildNewsInfo = {},
    }
    -- 清空模块信息
    self.mModuleInfo = {}
    -- 清空星宿信息 & 新妖灵
    self.mStarSignList = nil
    self.mNewWraithList = nil
    -- 清空小红点模块信息
    self.mRedDotInfo = {}
    -- 清空新学员缓存列表
    self:clearNewHeroId()
    -- 清空新装备缓存列表
    self:clearEquipId()
    -- 清空新宝物缓存列表
    self:clearTreasureId()
    -- 清空新物品缓存列表
    self:clearGoodsId()
    -- 清空新手引导信息
    self.mGuideInfo = {}
    -- 清空时装列表
    self.mHeroFashionList = {}
    -- 清空宝石列表
    self.mGemList = {}
    -- 清空宠物列表及辅助索引
    self.mPetList = {}
    self.mPetAssistCache = { modelList = {}, IdList = {} }
    self.mPetFormationInfo = {}
    -- 清空战灵 / 阵决 / 芯片 / 神将时装 / 转生材料
    self.mWarfarespirit = {}
    self.mZhenJueList = {}
    self.mZhenJueDebrisList = {}
    self.mChipInfo = {}
    self.mDemonFashionList = {}
    self.mDemonFashionDebrisList = {}
    self.mRebornGoodsList = {}
    self.mRebornGoodsCache = { idList = {}, modelList = {} }
    self.mComposeStatusList = {}
    self.mRebornDashiLv = 0
    self.mRebornAttr = nil
    -- 清空神器 / 炼体 / 限时活动 / 走马灯 / 在线统计
    self.mEquipArtifactInfo = nil
    self.mLiantiInfor = nil
    self.mTimedActivityOpenInfo = nil
    self._mTimedActivitySig = nil
    self.newTimeActivity = nil
    self.mMarqueeMessage = nil
    self.mShowMarqueeIndex = nil
    self.mLastGetMsgTime = nil
    self.mOnlineTime = 0
    self.mCurLoginTime = 0
    self.mCelebrateInfor = nil
    self.mGodDomainInvitedId = nil
    -- 清空神纹及辅助索引
    self.mGodindiaSmallList = {}
    self.mGodindiaSmallAssistCache = { modelList = {}, IdList = {} }
    self.mGodindiaSmallEquippedIds = {}
    -- 清空铭刻及辅助索引
    self.mGodindiaBigList = {}
    self.mGodindiaBigAssistCache = { modelList = {}, IdList = {} }
    self.mGodindiaBigEquippedIds = {}
    --
    self:clearGodindiaSmallId()
    self:clearGodindiaBigId()

    LocalData:clearPlayerId()
    local battleCache = require("Adventure.BattleDataCache")
    battleCache:clear()

    local battleCache = require("Adventure.NightmareDataCache")
    battleCache:clear()

    local TimeTick = require("Common.TimeTickCache")
    TimeTick:clear()

    local dataHelper = require("Territory.TerritoryDataHelper")
    dataHelper:clear()

    local cache = require("Common.PlayerCacheData")
    cache:clear()
end

--- 保持客服端与游戏服务器时间同步。
function NetworkResData:updateTimeTick(timeTick)
    local oldTime = self.mTimeTick
    self.mTimeTick = timeTick   -- 全局计时变量
    self.mRefreshCount = 0 -- 定时刷新计时，当重新请求服务器接口后，该计时清零(即重新开始计时)，这里不能用局部变量，因为局部变量会与scheduleGlobal函数形成闭包，导致不能清零

    local function checkRereshNewTimed(oldTime, newTime)
        local isSecondDay = not isAtSameDay(oldTime, newTime)
        if isSecondDay and type(self.mTimedActivityOpenInfo) == "table" and next(self.mTimedActivityOpenInfo) ~= nil then
            self:refreshNewTimedActivity(self.mTimedActivityOpenInfo)
        end
    end
    checkRereshNewTimed(oldTime, self.mTimeTick)

    -- 同步服务器avatar数据检测
    local function syncAvatarInfoCheck()
        if not self.mPlayerInfo.VITNextRecoverTime or not self.mPlayerInfo.STANextRecoverTime then
            return
        end
        -- 检查倒计时到期的情况
        local VITNextTime = self.mPlayerInfo.VITNextRecoverTime - self.mTimeTick -- 下次体力恢复剩余时间
        local STANextTime = self.mPlayerInfo.STANextRecoverTime - self.mTimeTick -- 下次耐力恢复剩余时间
        local VITMax = VitConfig.items[1] and VitConfig.items[1].maxNum  or 150  -- 体力上限是由配置表固定的，不会随其他属性而增长

        if (VITNextTime <= 0 and self.mPlayerInfo.VIT < VITMax) or  -- 体力未回复满并且下一次回复时间已到
                (STANextTime <= 0 and self.mPlayerInfo.STA < self.mPlayerInfo.STAMaxNum) or -- 耐力未回复满并且下一次回复时间已到
                (self.mRefreshCount > 300) then   -- 每5分钟后台同步一次，避免每分钟无意义请求 DB

            if VITNextTime <= 0 and self.mPlayerInfo.VIT < VITMax then
                local VITRecoverCD = VitConfig.items[1] and VitConfig.items[1].recoverCD  or 360
                self.mPlayerInfo.VITNextRecoverTime = self.mTimeTick + VITRecoverCD
            elseif STANextTime <= 0 and self.mPlayerInfo.STA < self.mPlayerInfo.STAMaxNum then
                local STARecoverCD = StaConfig.items[1] and StaConfig.items[1].recoverCD or 900
                self.mPlayerInfo.STANextRecoverTime = self.mTimeTick + STARecoverCD
            end

            self.mRefreshCount = 0
            -- 同步客服端和服务器的Avatar信息
            SyncAvatarInfoRequest()
        end
    end

    if not self.mScheduleHandle and self.mPlayerInfo then
        print("self.mPlayerInfo.PlayerID:", self.mPlayerInfo.PlayerId)
        local tempSchedule = cc.Director:getInstance():getScheduler()
        -- 释放计数器为0的未使用资源的计时器
        local purgeCachedDataTime = 0
        self.mScheduleHandle = tempSchedule:scheduleScriptFunc(function(delay)
            self.mTimeTick = self.mTimeTick + delay
            self.mRefreshCount = self.mRefreshCount + delay
            purgeCachedDataTime = purgeCachedDataTime + delay

            checkRereshNewTimed(self.mTimeTick - delay, self.mTimeTick)

            syncAvatarInfoCheck() -- 同步服务器avatar数据检测

            -- 定时释放未使用的资源
            if purgeCachedDataTime > 2 then
                purgeCachedDataTime = 0
                local scene = cc.Director:getInstance():getRunningScene()
                if scene and scene.__cname ~= self.mLastSceneName then
                    self.mLastSceneName = scene.__cname
                    if scene.__cname ~= "BattleScene" and scene.__cname ~= "WrestleRaceScene" then
                        if _G.__INU_NATIVE_CPP__ then
                            pcall(function()
                                local sfc = cc.SpriteFrameCache and cc.SpriteFrameCache.getInstance and cc.SpriteFrameCache:getInstance()
                                if sfc and sfc.removeUnusedSpriteFrames then sfc:removeUnusedSpriteFrames() end
                                local tc = cc.Director:getInstance():getTextureCache()
                                if tc and tc.removeUnusedTextures then tc:removeUnusedTextures() end
                            end)
                        else
                            cc.Director:getInstance():purgeCachedData()
                        end
                    end
                end
            end
        end, 0.5, false)
    end
end

--- 返回当前时间(根据服务器时间进行的计时)
function NetworkResData:getCurrentTime()
	return self.mTimeTick
end

--- 返回当前日期(来自服务器)
--[[
{
    [hour]      0~24
    [min]       0~59
    [wday]      1~7  星期天为1
    [day]       1~31
    [month]     1~12
    [year]      2014年
    [sec]       0~59
    [yday]      1~366
    [isdst]
}
--]]
function NetworkResData:getServerData()
    return os.date("*t", self.mTimeTick or 0)
end

-- 获取当前是否是夜间 (Hỗ trợ tùy chỉnh Ngày/Đêm trong Cài Đặt; mặc định Tự động 19:00 -> 07:00 giờ VN UTC+7)
function NetworkResData:getTimeIsNight()
    if LocalData and type(LocalData.getDayNightMode) == "function" then
        local mode = LocalData:getDayNightMode()
        if mode == "day" then
            return false
        elseif mode == "night" then
            return true
        end
    end
    local ts = self.mTimeTick
    if not ts or ts <= 0 then
        ts = os.time()
    end
    local vnHour = math.floor(((math.floor(ts) + 7 * 3600) % 86400) / 3600)
    return vnHour < 7 or vnHour >= 19
end

--- 提供一个卸载定时器的方法，可选使用
function NetworkResData:unInstallTimer()
	if self.mScheduleHandle then
        local tempHandle = self.mScheduleHandle
        self.mScheduleHandle = nil
        local tempSchedule = cc.Director:getInstance():getScheduler()
        tempSchedule:unscheduleScriptEntry(tempHandle)
	end
end

function NetworkResData:getServerInfo(isClone)
    local server = LocalData:getLoginServer()
    if isClone then
        return clone(server)
    end
    return server
end

--- 玩家等级是否已更新
function NetworkResData:lvIsUpdate()
    return self.mUpdateLvInfo and self.mUpdateLvInfo.oldLv ~= self.mUpdateLvInfo.newLv or false
end

--@callback:关闭回调通知
function NetworkResData:showUpdateLayer(callback)
    local ret = false
    if self.mUpdateLvInfo and self.mUpdateLvInfo.oldLv ~= self.mUpdateLvInfo.newLv then
        print(self.mUpdateLvInfo.oldLv, self.mUpdateLvInfo.newLv)
        local scene = cc.Director:getInstance():getRunningScene()
        scene:addChild(require("Common.UpgradeLayer").new(self.mUpdateLvInfo, callback), 256)
        self.mUpdateLvInfo.oldLv =  self.mUpdateLvInfo.newLv
        self.mUpdateLvInfo.oldMaxSTA = self.mUpdateLvInfo.newMaxSTA
        self.mUpdateLvInfo.oldXYCurCount = self.mUpdateLvInfo.newXYCurCount
        ret = true
    else
        if callback then
            callback()
        end
    end
    return ret
end

--- 玩家Avatar数据同步更新
function NetworkResData:updateAvatar(avatar)
    if not avatar then
        return
    end

    -- 更新 avatar中 PlayerInfo的数据
    local function changePlayerInfo()
        if not self.mPlayerInfo then
            return
        end
        local attrNames = {
            "Gender",       -- 玩家性别（男0，女1）
            "HeadImageId",    -- 玩家头像使用的哪个学员资源的学员模型Id
            "IsDefaultName", -- 是否默认玩家名称(0：非默认名称，不可修改；1：默认名称，可以修改)
            "IsNewPlayer",      -- 是否新用户（0：非新用户；1：新用户）
            "PlayerName",     -- 玩家昵称
            "Lv",            -- 玩家等级
            "FAP",           -- 战斗力
            "Vip",           -- Vip等级
            "VITNextRecoverTime",    -- 下次体力恢复时间戳
            "STAMaxNum",             -- 耐力上限
            "STANextRecoverTime",    -- 下次耐力恢复时间戳
            "EXP",       -- "经验值"
            "VIT",       -- "体力值"
            "STA",       -- "耐力值"
            "VipEXP",    -- "Vip经验"
            "IfCharge",  -- 是否已首冲
            "Diamond",   -- "钻石"
            "Gold",      -- "金币"
            "Contribution", -- "贡献"
            "RedBagFund", -- "紅包基金"
            "Credit",    -- "学分"
            "PVPCoin",   -- "声望"
            "HeroCoin",  -- "精元"
            "HeroEXP",   -- "将魂"
            "GDDHCoin",  -- "功勋"
            "BossCoin",  -- "Boss积分"
            "GXCoin",    -- "妖灵碎片"
            "GXExp",     -- "妖灵经验"
            "ZBCoin",    -- "卡牌碎片"
            "StarId",    -- 玩家点星节点Id
            "AppErrorLevel", -- 服务器收集客户端调试信息的等级
            "GuildId",           -- 工会Id
            "GuildName",        --  工会名称
            "MarqueeInterval",   --
            "XYCurCount",    -- 寻玉次数
            "TowerCount",    -- 妖灵塔的层数
            "Merit",         -- 战功
            "HasDrawSuccessReward",  --七日大奖是否领取
            "MonthCardExpireTime",   --月卡过期时间
            "IfDisableSendMsg",      -- 是否需要禁止玩家聊天
            "IsZhiZunFirstCharge", -- 是否显示首充
            "FashionModelId", -- 主角穿戴的时装模型Id
            "ActivityName", --通用活动的名字
            "ActivityPic", -- 通用活动的图片名
            "PVPInterLv", --跨服战排位
            "PetCoin", -- 兽币
            "PetEXP", -- 兽魂
            "RebornCoin", -- 感悟灵晶
            "SvipState",--贵宾邮件
            "GodDomainGlory", -- 神域争霸荣誉点
            "StarCount" -- 副本星数
        }
        for _, name in ipairs(attrNames) do
            if avatar[name] ~= nil then
                if name == "Lv" then
                    print("avatar.Lv", avatar.Lv)
                    self.mUpdateLvInfo = self.mUpdateLvInfo or {}
                    self.mUpdateLvInfo.oldLv = self.mPlayerInfo.Lv
                    self.mUpdateLvInfo.newLv = avatar.Lv
                    self.mUpdateLvInfo.oldMaxSTA = self.mPlayerInfo.STA
                    self.mUpdateLvInfo.oldXYCurCount = self.mPlayerInfo.XYCurCount
                    self.mUpdateLvInfo.newXYCurCount = avatar.XYCurCount or self.mUpdateLvInfo.newXYCurCount -- 最新寻玉次数上限
                    self.mUpdateLvInfo.newMaxSTA = avatar.STA or self.mPlayerInfo.STA -- 最新耐力上限

                    self.mPlayerInfo.Lv = avatar.Lv
                    -- 修改主角的等级，主角等级和玩家等级相同
                    self:modifyMainHeroLv(self.mPlayerInfo.Lv)

                    -- 设置卡槽是否有未上阵新妖灵未未准备好状态
                    CalcPrefData:setPrefNewWraithNotReady()
                    -- 重置卡槽人物是否可以突破的缓存数据为未准备好状态
                    CalcPrefData:setSlotHeroStepNotReady()

                    -- 给平台设置等级变化的统计信息
                    local userLoginInfo = NetworkResData:getUserLoginInfo()
                    local curPlayerInfo = NetworkResData:getPlayerInfo()
                    local lvTable = {
                        Type="LevelChanged",
                        Level = avatar.Lv,
                        PlayerLevel = avatar.Lv,
                        UserID = userLoginInfo and userLoginInfo.UserID or "",
                        RoleID = curPlayerInfo and curPlayerInfo.PlayerId or "",
                    }
                    if IPlatform and IPlatform.getInstance then
                        pcall(function()
                            IPlatform:getInstance():cpInfo(json.encode(lvTable))
                        end)
                    end
                    dump(lvTable, "Call IPlatform cpInfo LevelChanged:")
                else
                    self.mPlayerInfo[name] = avatar[name]
                    if name == "PlayerName" then
                        ConfigFunc:modifyMainHeroName(avatar.PlayerName)
                    elseif name == "Gold" then
                        CalcPrefData:setSlotWarefareActivatNotReady()
                        Notification:postNotification(EventsName.eWarfareRedPrefix)
                    elseif name == "STA" then  -- 耐力
                        -- 如果耐力满需要客户端设置夺宝的小红点为1状态
                        local tempRedDot = self.mRedDotInfo and self.mRedDotInfo[ModuleSub.eChallengeGrab]
                        local tempStr = tostring(ModuleSub.eChallengeGrab)
                        local STAMax = self.mPlayerInfo["STAMaxNum"] or 20
                        if avatar[name] >= STAMax then
                            if not tempRedDot or tempRedDot == 0 then
                                self:setRedDotInfo({[tempStr] = 1})
                            end
                        elseif tempRedDot == 1 then
                            if not self:haveRedDotTreasureDebris() then
                                self:setRedDotInfo({[tempStr] = 0})
                            end
                        end
                    elseif name == "GuildId" then -- 工会Id
                        if not IdIsValid(avatar[name]) then -- 如果工会Id无效，则设置工会名称为空
                            self.mPlayerInfo.GuildName = ""
                        end
                    end
                end
                -- 通知刷新
                if EventsName["e"..name] then
                    Notification:postNotification(EventsName["e"..name])
                end
            end
        end
    end

    -- 更新 avatar中 PlayerInfo的数据
    changePlayerInfo()

    if avatar.PetInfo then
        self:updatePetList(avatar.PetInfo)
    end
    if avatar.AddPet then
        local added = type(avatar.AddPet) == "table" and avatar.AddPet or {}
        local delPetIds = {}
        if added.Id then
            if added.Num ~= nil and tonumber(added.Num) <= 0 then
                table.insert(delPetIds, added.Id)
            else
                self:insertPet(added)
            end
        elseif next(added) ~= nil then
            local hasInserted = false
            for _, p in pairs(added) do
                if type(p) == "table" and p.Id then
                    if p.Num ~= nil and tonumber(p.Num) <= 0 then
                        table.insert(delPetIds, p.Id)
                    else
                        self:insertPet(p, true)
                        hasInserted = true
                    end
                end
            end
            if hasInserted then
                self:refreshPetAssistCache()
            end
        end
        if #delPetIds > 0 then
            self:deletePetItems(delPetIds)
        end
    end
    if avatar.ModPet then
        local modded = type(avatar.ModPet) == "table" and avatar.ModPet or {}
        local delPetIds = {}
        if modded.Id then
            if modded.Num ~= nil and tonumber(modded.Num) <= 0 then
                table.insert(delPetIds, modded.Id)
            else
                self:modifyPetItem(modded)
            end
        elseif next(modded) ~= nil then
            for _, p in pairs(modded) do
                if type(p) == "table" and p.Id then
                    if p.Num ~= nil and tonumber(p.Num) <= 0 then
                        table.insert(delPetIds, p.Id)
                    else
                        self:modifyPetItem(p)
                    end
                end
            end
        end
        if #delPetIds > 0 then
            self:deletePetItems(delPetIds)
        end
    end
    if avatar.DelPet then
        if type(avatar.DelPet) == "table" then
            local deleted = avatar.DelPet
            if deleted.Id then
                self:deletePetItems({ deleted })
            elseif next(deleted) ~= nil then
                self:deletePetItems(deleted)
            end
        elseif (type(avatar.DelPet) == "string" and avatar.DelPet ~= "") or type(avatar.DelPet) == "number" then
            self:deletePetItems({ avatar.DelPet })
        end
    end

    --- 服务器模块开启状况信息
    if avatar.ModuleInfo then
        self:updateModuleInfo(avatar.ModuleInfo)
    end

    if avatar.GodindiaSmall then
        self:setGodindiaSmallList(avatar.GodindiaSmall)
    end

    if avatar.GodindiaBig then
        self:setGodindiaBigList(avatar.GodindiaBig)
    end

    if avatar.IsEnterGuild then
        if not self.mGuildInfo or avatar.IsEnterGuild == 2 or avatar.IsEnterGuild == 3 or avatar.IsEnterGuild == 4 then
            self:clearGuildInfo()
        end
        self.mGuildInfo.IsEnterGuild = avatar.IsEnterGuild
        -- IsEnterGuild:改变的公会加入退出状态枚举(1:加入公会 2:自己退出公会 3:被踢出公会 4:公会解散)
    end

    --- 更新卡槽属性信息
    if avatar.SlotInfo then
        NetworkResData:updateSlotInfo(avatar.SlotInfo)
    end
    --- 更新物品道具信息
    if avatar.GoodsInfo then
        for modelId, itemList in pairs(avatar.GoodsInfo) do
            -- 先删除缓存数据中相关模型Id的数据
            local delItemList = self:deleteGoodsByModelId(modelId)
            local oldNumById = {}
            for _, item in pairs(delItemList or {}) do
                if type(item) == "table" and item.Id ~= nil then
                    oldNumById[item.Id] = item.Num
                end
            end
            -- 把请求到的数据更新到缓存中
            local normalizedList = itemList
            if type(itemList) == "table" and (itemList.Id ~= nil or itemList.GoodsModelId ~= nil or itemList.ModelId ~= nil) then
                normalizedList = { itemList }
            end
            for _, item in pairs(type(normalizedList) == "table" and normalizedList or {}) do
                if type(item) == "table" then
                    self:insertGoodsItem(item, oldNumById[item.Id] or 0)
                end
            end

            local numModelId = tonumber(modelId)
            if numModelId == 16050003 or numModelId == 16050001 or numModelId == 16050061 then -- 召唤符 、突破石
                if numModelId == 16050001 then
                    -- 重置卡槽人物是否可以突破的缓存数据为未准备好状态（增加或消耗均需刷新）
                    CalcPrefData:setSlotHeroStepNotReady()
                end

                Notification:postNotification(EventsName.ePropRedDotPrefix .. tostring(numModelId))
            end

            if numModelId and (math.floor(numModelId / 10000) == ResourcetypeSub.eWarfareArms or numModelId == 16050086) then   -- 战纹
                CalcPrefData:setSlotWarefareActivatNotReady()
                Notification:postNotification(EventsName.eWarfareRedPrefix)
            end
        end
    end

    --- 更新宝物碎片
    if avatar.TreasureDebrisInfo then
        for modelId, itemList in pairs(avatar.TreasureDebrisInfo) do
            -- 先删除缓存数据中相关模型Id的数据
            local delItemList = self:deleteTreasureDebrisByModelId(modelId)
            -- 把请求到的数据更新到缓存中
            for index, item in pairs(itemList) do
                self:insertTreasureDebrisItem(item)
            end

            -- 宝物碎片信息改变通知
            Notification:postNotification(EventsName.eTreasureDebrisRedDotPrefix .. tostring(modelId))
        end
    end

    --- 模块小红点信息（延后到所有实体缓存同步完成后再派发，避免监听器读到旧缓存）
    local pendingRedDotInfo = avatar.RedDotInfo

    --- 走马灯信息
    if type(avatar.MarqueeMessage) == "table" then
        print_X(avatar.MarqueeMessage, "avatar.MarqueeMessage")
        self.mMarqueeMessage = self.mMarqueeMessage or {}

        -- 服务器删除系统走马灯的情况（MarqueeMessage列表为空或MarqueeMessage中有系统走马灯信息）
        local needDelSys = false
        if #avatar.MarqueeMessage == 0 and next(avatar.MarqueeMessage) == nil then
            needDelSys = true
        else
            for _, item in pairs(avatar.MarqueeMessage) do
                if type(item) == "table" and item.TemplateName == "System" then
                    needDelSys = true
                    break
                end
            end
        end
        if needDelSys then
            for index = #self.mMarqueeMessage, 1, -1 do
                if self.mMarqueeMessage[index] and self.mMarqueeMessage[index].TemplateName == "System" then
                    table.remove(self.mMarqueeMessage, index)
                end
            end
        end

        for _, item in pairs(avatar.MarqueeMessage) do
            if type(item) == "table" then
                table.insert(self.mMarqueeMessage, item)
            end
        end
        table.sort(self.mMarqueeMessage, function(item1, item2)
            local weight1 = item1.Weight or 0
            local weight2 = item2.Weight or 0
            return weight1 > weight2
        end)
    end

    -- 新手引导数据
    if avatar.StepCountList then
        self:updateGuideInfo(avatar.StepCountList)
    end

    -- 新的普通战役章节开放信息
    if avatar.ChapterInfo then
        local BattleDataCache = require("Adventure.BattleDataCache")
        BattleDataCache:insertChapter(avatar.ChapterInfo)
    end

    -- 限时活动信息
    if avatar.TimedActivityOpenInfo then
        self:updateTimedActivityOpenInfo(avatar.TimedActivityOpenInfo)
    end
-- 动态模块开关同步
if avatar.ModulesInfo then
self:updateModuleInfo(avatar.ModulesInfo)
end


    -- 限时任务触发
    if avatar.IsTimedRedirect then
        if avatar.IsTimedRedirect >= 1 then
            dump("触发限时任务啦", "avatar.IsTimedRedirect")
            local cache = require("Common.PlayerCacheData")
            cache:set("TimedTask.isNotice", true, 0)
        end
    end

    -- 神器相关数据
    if avatar.EquipArtifactInfo then
        self:updateEquipArtifactInfo(avatar.EquipArtifactInfo)
    end

    -- 炼体大师
    if avatar.LiantiDashiStep then
        self:updateLiantiInfor(avatar.LiantiDashiStep)
    end

    -- 限时秒杀
    if avatar.TimespikeTriggerLv then
        self.mTimespikeTriggerLv = tonumber(avatar.TimespikeTriggerLv)
    end

    -- 限时赏金
    if avatar.LimitthebountyTriggerLv then
        self.mLimitthebountyTriggerLv = tonumber(avatar.LimitthebountyTriggerLv)
        Notification:postNotification(EventsName.eRedDotPrefix..tostring(ModuleSub.eTimeLimitTheBounty))
    end
    --代金卷充值金额
    if avatar.TodayChargeMoney then
        self.mTodayChargeMoney = tonumber(avatar.TodayChargeMoney)
    end
     -- 更新转身材料信息
    if avatar.RebornGoodsList then
        self:modifyRebornGoods(avatar.RebornGoodsList)
    end

    -- 更新转身材料合成状态
    if avatar.RebornnComposeStatus then
        self:modifyComposeStatusList(avatar.RebornnComposeStatus)
    end

    -- 更新阵决（妖魂）列表（增量 O(1) 合并 + Num==0 批量删除）
    if avatar.ZhenjueInfo then
        local hasZhenjue = false
        local delZjList = {}
        for _, zjItem in pairs(avatar.ZhenjueInfo) do
            if type(zjItem) == "table" and IdIsValid(zjItem.Id) then
                if zjItem.Num ~= nil and tonumber(zjItem.Num) <= 0 then
                    table.insert(delZjList, { Id = zjItem.Id })
                else
                    self:modifyZhenJueInfo(zjItem, true)
                    hasZhenjue = true
                end
            end
        end
        if #delZjList > 0 then
            self:deleteZhenJue(delZjList)
            hasZhenjue = true
        end
        if hasZhenjue and CalcPrefData and CalcPrefData.setZhenJueSlotNotReady then
            CalcPrefData:setZhenJueSlotNotReady()
        end
    end

    -- 增量合并宝物更新（包含堆叠数量同步 + Num==0 批量删除）
    if avatar.TreasureInfo then
        local treasureBatch = {}
        local delTrList = {}
        for _, trItem in pairs(avatar.TreasureInfo) do
            if type(trItem) == "table" and IdIsValid(trItem.Id) then
                if trItem.Num ~= nil and tonumber(trItem.Num) <= 0 then
                    table.insert(delTrList, { Id = trItem.Id })
                else
                    self:insertTreasureItem(trItem, true)
                    table.insert(treasureBatch, trItem)
                end
            end
        end
        if #delTrList > 0 then
            self:deleteTreasureItems(delTrList)
        end
        if #treasureBatch > 0 then
            self:refreshTreasureAssistCache()
            if CalcPrefData and CalcPrefData.checkPreferableTreasure then
                CalcPrefData:checkPreferableTreasure(treasureBatch)
            end
        end
    end

    -- 增量合并学员（Tướng）列表（O(M) 合并 + Num==0 批量删除）
    if avatar.HeroInfo then
        local hasHero = false
        local delHeroList = {}
        for _, heroItem in pairs(avatar.HeroInfo) do
            if type(heroItem) == "table" and IdIsValid(heroItem.Id) then
                if heroItem.Num ~= nil and tonumber(heroItem.Num) <= 0 then
                    table.insert(delHeroList, { Id = heroItem.Id })
                else
                    self:insertHero(heroItem, true)
                    hasHero = true
                end
            end
        end
        if #delHeroList > 0 then
            self:deleteHeroItems(delHeroList)
            hasHero = true
        end
        if hasHero then
            self:refreshHeroAssistCache()
            if CalcPrefData and CalcPrefData.setSlotHeroStepNotReady then
                CalcPrefData:setSlotHeroStepNotReady()
            end
        end
    end

    -- 增量合并装备（Trang Bị）列表（O(M) 合并 + Num==0 批量删除）
    if avatar.EquipInfo then
        local equipBatch = {}
        local delEqList = {}
        for _, eqItem in pairs(avatar.EquipInfo) do
            if type(eqItem) == "table" and IdIsValid(eqItem.Id) then
                if eqItem.Num ~= nil and tonumber(eqItem.Num) <= 0 then
                    table.insert(delEqList, { Id = eqItem.Id })
                else
                    self:insertEquipItem(eqItem, true)
                    table.insert(equipBatch, eqItem)
                end
            end
        end
        if #delEqList > 0 then
            self:deleteEquipItems(delEqList)
        end
        if #equipBatch > 0 then
            self:refreshEquipAssistCache()
            if CalcPrefData then
                if CalcPrefData.checkPreferableEquip then
                    CalcPrefData:checkPreferableEquip(equipBatch)
                end
                if CalcPrefData.checkSlotEquipStepUse then
                    CalcPrefData:checkSlotEquipStepUse(equipBatch)
                end
            end
        end
    end

    -- 同步背包容量信息
    if avatar.BagInfo then
        self:updateAllBagInfo(avatar.BagInfo)
    end

    -- 更新宝石（灵石）列表（增量 O(1) 合并 + Num==0 批量删除）
    if avatar.GemInfo then
        local hasGem = false
        local delGemList = {}
        for _, gemItem in pairs(avatar.GemInfo) do
            if type(gemItem) == "table" and IdIsValid(gemItem.Id) then
                if gemItem.Num ~= nil and tonumber(gemItem.Num) <= 0 then
                    table.insert(delGemList, { Id = gemItem.Id })
                else
                    self:insertGemItem(gemItem, true)
                    hasGem = true
                end
            end
        end
        if #delGemList > 0 then
            self:deleteGemItems(delGemList)
            hasGem = true
        end
        if hasGem and CalcPrefData and CalcPrefData.setPreferableGemNotReady then
            CalcPrefData:setPreferableGemNotReady()
        end
    end

    -- 更新战灵（灵珠/Ngọc Kết Giới）列表（增量 O(1) 合并 + Num==0 批量删除）
    local warfareDelta = avatar.WarfarespiritInfo or avatar.WarfareSpirit
    if warfareDelta then
        local delWsList = {}
        for _, wsItem in pairs(warfareDelta) do
            if type(wsItem) == "table" and IdIsValid(wsItem.Id) then
                if wsItem.Num ~= nil and tonumber(wsItem.Num) <= 0 then
                    table.insert(delWsList, { Id = wsItem.Id })
                else
                    self:insertWarfarespirits(wsItem)
                end
            end
        end
        if #delWsList > 0 then
            self:deleteWarfarespirits(delWsList)
        end
    end

    -- 更新主角时装列表（增量合并）
    if avatar.FashionInfo then
        local fashionList = (type(avatar.FashionInfo) == "table" and avatar.FashionInfo.Id ~= nil)
            and { avatar.FashionInfo }
            or avatar.FashionInfo
        if type(fashionList) == "table" then
            for _, fItem in pairs(fashionList) do
                if type(fItem) == "table" and IdIsValid(fItem.Id) then
                    self:insertHeroFashion(fItem)
                end
            end
        end
    end

    -- 更新飞行精灵技能（Chip）列表（按 ChipId 增量更新 + Num==0 批量删除）
    local chipDelta = avatar.ChipInfo or avatar.Chip
    if type(chipDelta) == "table" then
        local chipList = (chipDelta.ChipId ~= nil or chipDelta.Id ~= nil) and { chipDelta } or chipDelta
        local delChipIds = {}
        for _, chipItem in pairs(chipList) do
            if type(chipItem) == "table" and (chipItem.ChipId ~= nil or chipItem.Id ~= nil) then
                if chipItem.Num ~= nil and tonumber(chipItem.Num) <= 0 then
                    table.insert(delChipIds, chipItem.ChipId or chipItem.Id)
                else
                    self:modifyChipInfo(chipItem)
                end
            end
        end
        if #delChipIds > 0 then
            self:deleteChipByIdList(delChipIds)
        end
    end

    -- 更新神将时装列表（按 FashionId 增量更新，支持新增与属性变更）
    if type(avatar.DemonFashion) == "table" then
        local dfList = (avatar.DemonFashion.FashionId ~= nil or avatar.DemonFashion.Id ~= nil)
            and { avatar.DemonFashion }
            or avatar.DemonFashion
        self:insertDemonFashion(dfList)
    end

    -- 更新阵决碎片
    if avatar.GoodsZhenjueDebrisInfo then
        self:updateZhenJueDebrisInfo(avatar.GoodsZhenjueDebrisInfo)
    end

    -- 更新宠物碎片（即使同包同时带 GoodsInfo，也同步 GoodsPetDebrisInfo 中未包含的条目）
    if avatar.GoodsPetDebrisInfo then
        for modelId, itemList in pairs(avatar.GoodsPetDebrisInfo) do
            local alreadyInGoods = avatar.GoodsInfo and (avatar.GoodsInfo[modelId] ~= nil or avatar.GoodsInfo[tostring(modelId)] ~= nil or avatar.GoodsInfo[tonumber(modelId)] ~= nil)
            if not alreadyInGoods then
                local delItemList = self:deleteGoodsByModelId(modelId)
                local function getOldItemNum(id)
                    for _, item in pairs(delItemList or {}) do
                        if item.Id == id then
                            return item.Num
                        end
                    end
                    return 0
                end
                for _, item in pairs(itemList or {}) do
                    self:insertGoodsItem(item, getOldItemNum(item.Id))
                end
            end
        end
    end

    -- 更新技能顺序
    if avatar.PetFormationInfo then
        self:setPetFormationInfo(avatar.PetFormationInfo)
    end

    -- 更新神将时装碎片
    if avatar.DemonFashionDebris then
        self:updateDemonFashionDebrisList(avatar.DemonFashionDebris)
    end

    -- 所有缓存同步完成后再派发模块小红点通知
    if pendingRedDotInfo then
        self:setRedDotInfo(pendingRedDotInfo)
    end
end

--- 设置更新小红点信息
function NetworkResData:setRedDotInfo(info)
    if info then
        self.mRedDotInfo = self.mRedDotInfo or {}
        local rewardDotChanged = false
        -- 服务器每次传回来的是改变的部分，所以只需修改其中改变的条目
        for key, value in pairs(info) do
            local numKey = tonumber(key)
            if numKey then
                local prevVal = self.mRedDotInfo[numKey]
                self.mRedDotInfo[numKey] = value
                if ModuleSub and numKey == ModuleSub.eRewardCenter and prevVal ~= value then
                    rewardDotChanged = true
                end

                -- 由于小红点事件与模块Id相关，具体有哪些需要根据配置表确定，
                -- 所以事件名称的格式为 "eRedDot"+模块Id， 如：“eRedDot1100”（武将模块的小红点）
                Notification:postNotification(EventsName.eRedDotPrefix .. tostring(numKey))
            end
        end
        if rewardDotChanged and Notification and Notification.postNotification then
            Notification:postNotification("EVENT_LIVE_ADMIN_SYNC")
        end
    end
end

--组队副本里面小红点信息单独处理
function NetworkResData:setSpecificRed(key, value)     --这个key理应不存在与self.mRedDotInfo中
    self.mRedDotInfo[key] = value or 1
end

--插入普天同庆的数据信息
function NetworkResData:insertCelebrateInfor(celebrateInfor)
    if celebrateInfor then
        self.mCelebrateInfor = self.mCelebrateInfor or {}
        if #self.mCelebrateInfor > 20 then  --大于二十条, 删除最老的一条数据
            table.remove(self.mCelebrateInfor, 1)
        end
        table.insert(self.mCelebrateInfor, celebrateInfor)
    end
end

--获得普天同庆的信息
function NetworkResData:getCelebrateInfor()
    return self.mCelebrateInfor or {}
end
--[[
--删除某一条普天同庆的信息
-- ]]
function NetworkResData:deleteOneCelebrate(id)
     for i ,v in pairs(self.mCelebrateInfor or {}) do
         if v.WechatGiftBagId == id then
             table.remove(self.mCelebrateInfor, i)
             break
         end
     end
end

--- 添加掉落物品到缓存数据中(学员、装备、宝物、星宿、新妖灵, 时装、宝石)
--[[
-- 参数
    dropResData 掉落物品，其数据格式为：
    {
        BaseGetResource = { -- 基础掉落
            {
                PlayerAttr = {  -- 玩家属性(钻石、金币、贡献...)，该函数中不解析这段数据，因为在Avarar数据中已处理
                    {
                        ResourceTypeSub:资源类型
                        Num:数量
                    },
                    ...
                },
                Goods  = {  -- 道具、学员碎片、装备碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                    {
                        ResourceTypeSub:资源类型
                        GoodsModelId:道具模型Id
                        Num:数量
                        ...
                    },
                    ...
                },
                TreasureDebris = { -- 宝物碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                    {
                        ResourceTypeSub:资源类型
                        TreasureDebrisModelId: 宝物碎片模型Id
                        Num: 数量
                    },
                    ...
                },
                Hero = {   -- 学员，该函数要解析的数据
                    {
                        Id:1,
                        HeroModelId:1,
                        Lv:1,
                        Step:1,
                        HP:1,
                        AP:1,
                        DEF:1
                    },
                    ...
                },
                Equip = { -- 装备，该函数要解析的数据
                    {
                        Id: 实体Id
                        EquipModelId: 模型Id
                        Lv: 强化等级
                        Gold: 强化消耗金币
                        ExtraCount: 成功洗练次数
                        APExtra: 生命洗练
                        HPExtra: 攻击洗练
                        DEFExtra: 防御洗练
                        DAMADDExtra: 伤害加成洗练
                        DAMCUTExtra: 伤害减免洗练
                    },
                    ...
                },
                Treasure = { -- 宝物，该函数要解析的数据
                    {
                        Id: 实体Id
                        TreasureModelId: 模型Id
                        Lv: 强化等级(LV)
                        Step: 精炼等级(Step)
                        EXP: 强化积累经验
                    },
                    ...
                }
                ...
            },
        },
        ChoiceResourceList = {  -- 玩家翻牌抽取列表，该函数只解析学员、装备和宝物资源。
            ResourcetypeSub = 1101,
            ModelId:模型Id
	        Num:数量
            DetailInfo = {
                -- 根据不同资源类型组织不同的详细数据，如果不是玩家抽取得到的数据，字段中没有实例Id
            }
        },
        ExtraGetResource = {  -- 额外获得的物品列表
            PlayerAttr = {  -- 玩家属性(钻石、金币、贡献...)，该函数中不解析这段数据，因为在Avarar数据中已处理
                -- 列表：每条记录包含 资源类型 和 数量
            },
            Goods  = {  -- 道具、学员碎片、装备碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                -- 列表：每条记录包含道具、学员碎片、装备碎片的完整数据
            },
            TreasureDebris = { -- 宝物碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                -- 列表：每条记录包含宝物碎片的完整数据
            },
            Hero = {   -- 学员，该函数要解析的数据
                -- 列表：每条记录包含学员的完整数据
            },
            Equip = { -- 装备，该函数要解析的数据
                -- 列表：每条记录包含装备的完整数据
            },
            Treasure = { -- 宝物，该函数要解析的数据
                -- 列表：每条记录包含宝物的完整数据
            }
        }
    }
 ]]
function NetworkResData:addDropToResData(dropResData)
    if not dropResData then
        return
    end
    --
    local function dealOneDrop(oneData)
        if type(oneData) ~= "table" then
            return
        end
        if oneData.Hero then    -- 掉落了学员
            local hasHero = false
            for index, item in pairs(oneData.Hero) do
                self:insertHero(item, true)
                hasHero = true
            end
            if hasHero then
                self:refreshHeroAssistCache()
            end
        end
        if oneData.Equip then   -- 掉落了装备
            local equipBatch = {}
            for index, item in pairs(oneData.Equip) do
                self:insertEquipItem(item, true)
                table.insert(equipBatch, item)
            end
            if #equipBatch > 0 then
                self:refreshEquipAssistCache()
                CalcPrefData:checkPreferableEquip(equipBatch)
                CalcPrefData:checkSlotEquipStepUse(equipBatch)
            end
        end
        if oneData.Treasure then   -- 掉落了宝物
            local treasureBatch = {}
            for index, item in pairs(oneData.Treasure) do
                self:insertTreasureItem(item, true)
                table.insert(treasureBatch, item)
            end
            if #treasureBatch > 0 then
                self:refreshTreasureAssistCache()
                CalcPrefData:checkPreferableTreasure(treasureBatch)
            end
        end
        if oneData.StarSign then -- 掉落了星宿
            for index, item in pairs(oneData.StarSign) do
                self:insertStarSign(item)
            end
        end

        if oneData.NewWraith then -- 掉落了新妖灵
            for index, item in pairs(oneData.NewWraith) do
                self:insertNewWraith(item)
            end
            CalcPrefData:setPrefNewWraithNotReady()
        end

        if oneData.Fashion then -- 时装掉落
            for index, item in pairs(oneData.Fashion) do
                self:insertHeroFashion(item)
            end
        end

        if oneData.Gem then  -- 宝石掉落
            local hasGem = false
            for index, item in pairs(oneData.Gem) do
                self:insertGemItem(item, true)
                hasGem = true
            end
            if hasGem then
                CalcPrefData:checkPreferableGem(self.mGemList)
            end
        end

        if oneData.Pet then -- 宠物掉落
            local hasPet = false
            for index, item in pairs(oneData.Pet) do
                self:insertPet(item, true)
                hasPet = true
            end
            if hasPet then
                self:refreshPetAssistCache()
            end
        end

        local warfareDrop = oneData.WarfarespiritInfo or oneData.WarfareSpirit
        if warfareDrop then -- 战灵掉落
            for index, item in pairs(warfareDrop) do
                self:insertWarfarespirits(item)
            end
        end

        -- 阵决掉落
        if oneData.Zhenjue then
            local hasZhenjue = false
            for index, item in pairs(oneData.Zhenjue) do
                self:modifyZhenJueInfo(item, true)
                hasZhenjue = true
            end
            if hasZhenjue and CalcPrefData and CalcPrefData.setZhenJueSlotNotReady then
                CalcPrefData:setZhenJueSlotNotReady()
            end
        end

        -- 技能的掉落
        if oneData.Chip then
            self:insertChip(oneData.Chip)
        end

        -- 时装的掉落
        if oneData.DemonFashion then
            self:insertDemonFashion(oneData.DemonFashion)
        end

        -- 神纹掉落
        if oneData.GodindiaSmall then
            self:insertGodindiaSmallList(oneData.GodindiaSmall)
        end

        -- 铭刻掉落
        if oneData.GodindiaBig then
            self:insertGodindiaBigList(oneData.GodindiaBig)
        end
    end

    -- 有基础掉落
    if type(dropResData.BaseGetResource) == "table" then
        for index, item in pairs(dropResData.BaseGetResource) do
            dealOneDrop(item)
        end
    end

    -- 处理选择掉落
    if type(dropResData.ChiceResource) == "table" then
        local cHasHero, cHasPet, cHasGem, cHasZhenjue = false, false, false, false
        local cEquipBatch, cTreasureBatch = {}, {}
        for index, item in pairs(dropResData.ChiceResource) do
            if type(item) == "table" and item.IsDrop == 1 and type(item.DetailInfo) == "table" then    -- 0:不掉落资源1:掉落资源
                local subType = item.ResourceTypeSub
                if subType == ResourcetypeSub.eHero then    -- "学员"
                    self:insertHero(item.DetailInfo, true)
                    cHasHero = true
                elseif ResourceSubIsEquip(subType) then -- "装备"
                    self:insertEquipItem(item.DetailInfo, true)
                    table.insert(cEquipBatch, item.DetailInfo)
                elseif ResourceSubIsTreasure(subType) then   -- "兵书" 和 “战马”
                    self:insertTreasureItem(item.DetailInfo, true)
                    table.insert(cTreasureBatch, item.DetailInfo)
                elseif subType == ResourcetypeSub.eStarSign then  -- 星宿
                    self:insertStarSign(item.DetailInfo)
                elseif subType == ResourcetypeSub.eFashion then -- 主角时装
                    self:insertHeroFashion(item.DetailInfo)
                elseif subType == ResourcetypeSub.ePet then  -- 宠物
                    self:insertPet(item.DetailInfo, true)
                    cHasPet = true
                elseif subType == ResourcetypeSub.eGem then -- 宝石
                    self:insertGemItem(item.DetailInfo, true)
                    cHasGem = true
                elseif subType == ResourcetypeSub.eWarfareSpirit then
                    self:insertWarfarespirits(item.DetailInfo)
                elseif subType == ResourcetypeSub.eNewZhenJue then -- 阵决
                    self:modifyZhenJueInfo(item.DetailInfo, true)
                    cHasZhenjue = true
                elseif subType == ResourcetypeSub.eChip then -- 技能的掉落
                    self:modifyChipInfo(item.DetailInfo)
                elseif subType == ResourcetypeSub.eDemonFashion then -- 神将时装
                    self:insertDemonFashion({ item.DetailInfo })
                elseif subType == ResourcetypeSub.eGodIndiaSmall then -- 小神印
                    self:insertGodindiaSmallList({ item.DetailInfo })
                elseif subType == ResourcetypeSub.eGodIndiaBig then -- 大神印
                    self:insertGodindiaBigList({ item.DetailInfo })
                end
            end
        end
        if cHasHero then self:refreshHeroAssistCache() end
        if #cEquipBatch > 0 then
            self:refreshEquipAssistCache()
            CalcPrefData:checkPreferableEquip(cEquipBatch)
            CalcPrefData:checkSlotEquipStepUse(cEquipBatch)
        end
        if #cTreasureBatch > 0 then
            self:refreshTreasureAssistCache()
            CalcPrefData:checkPreferableTreasure(cTreasureBatch)
        end
        if cHasPet then self:refreshPetAssistCache() end
        if cHasGem then CalcPrefData:checkPreferableGem(self.mGemList) end
        if cHasZhenjue and CalcPrefData and CalcPrefData.setZhenJueSlotNotReady then
            CalcPrefData:setZhenJueSlotNotReady()
        end
    end

    -- 处理额外掉落
    if dropResData.ExtraGetResource then
        dealOneDrop(dropResData.ExtraGetResource)
    end
end

--- 更新初始化数据
--[[
-- 更新玩家初始化缓存数据
-- 其中包括：
   {
        PlayerInfo          -- 玩家信息
        EquipInfo           -- 玩家装备信息
        TreasureInfo        -- 玩家宝物信息
        SlotInfo            -- 卡槽信息
        HeroInfo,           -- 学员信息
        SlotFormationInfo   -- 布阵信息
        MateInfo            -- 小伙伴信息
        GoodsHeroDebrisInfo = 1,    ---武将碎片信息
        GoodsEquipDebrisInfo = 1,   ---装备碎片信息
        GoodsPropsInfo = 1,         ---道具
        BagInfo = 1,                ---背包信息
        TreasureDebrisInfo = 1,     ---玩家宝物碎片信息
        ...
   }
]]
function NetworkResData:updateInitData(initData)
    initData = initData or {}
    -- 玩家数据
    if initData.PlayerInfo then
        self:updatePlayerInfo(initData.PlayerInfo)
    end
    -- 学员数据列表
    if (initData.HeroInfo) then
        self:updateHeroList(initData.HeroInfo)
    end
    -- 装备数据列表
    if (initData.EquipInfo) then
        self:updateEquipList(initData.EquipInfo)
    end
    -- 宝物数据列表
    if (initData.TreasureInfo) then
        self:updateTreasureList(initData.TreasureInfo)
    end
    -- 玩家阵容信息、布阵信息、小伙伴信息
    if (initData.SlotInfo or initData.MateInfo or initData.SlotFormationInfo) then
        self:updateFormationInfo(initData.SlotInfo, initData.MateInfo, initData.SlotFormationInfo)
    end
    -- 学员碎片、装备碎片、道具、...
    if initData.GoodsHeroDebrisInfo 
        or initData.GoodsEquipDebrisInfo 
        or initData.GoodsPropsInfo 
        or initData.GoodsPetDebrisInfo 
        then

        local tempInfo = {}
        tempInfo.GoodsHeroDebrisInfo = initData.GoodsHeroDebrisInfo -- 学员碎片
        tempInfo.GoodsEquipDebrisInfo = initData.GoodsEquipDebrisInfo -- 装备碎片
        tempInfo.GoodsPetDebrisInfo = initData.GoodsPetDebrisInfo -- 装备碎片
        tempInfo.GoodsPropsInfo = initData.GoodsPropsInfo           -- 道具
        self:updateGoodsList(tempInfo)
    end
    -- 宝物碎片
    if initData.TreasureDebrisInfo then
        self:updateTreasureDebrisInfo(initData.TreasureDebrisInfo)
    end
    -- 背包信息
    if initData.BagInfo then
        self:updateAllBagInfo(initData.BagInfo)
    end
    -- 玩家主角技能列表信息
    if initData.SkillList then
        self:updateSkillList(initData.SkillList)
    end
    -- 模块信息
    if initData.ModulesInfo then
        self:updateModuleInfo(initData.ModulesInfo)
    end

    -- 星宿信息
    if initData.StarSignInfo then
        self:updateStarSignInfo(initData.StarSignInfo)
    end

    -- 寻玉次数信息
    if initData.XYCurCount and self.mPlayerInfo then
        self.mPlayerInfo.XYCurCount = initData.XYCurCount
    end

    -- 时装信息
    if initData.FashionInfo then
        self:updateHeroFashionInfo(initData.FashionInfo)
    end

    -- 宝石信息
    if initData.GemInfo then
        self:updateGemInfo(initData.GemInfo)
    end

    -- 宠物信息
    if initData.PetInfo then
        self:updatePetList(initData.PetInfo)
    end

    --开服比拼状态
    if initData.OpencontestState and self.mPlayerInfo then
        self.mPlayerInfo.OpencontestState = initData.OpencontestState
    end

    --战灵
    if initData.WarfarespiritInfo then
        self:updataWarfarespiritInfo(initData.WarfarespiritInfo)
    end

    -- 微信红包信息
    if initData.RedBag then
        self:setRedBagInfo(initData.RedBag)
    end

    -- 转身材料
    if initData.RebornGoodsList then
        self:setRebornGoodsList(initData.RebornGoodsList)
    end

    -- 材料合成状态
    if initData.RebornnComposeStatus then
        self:modifyComposeStatusList(initData.RebornnComposeStatus)
    end

    -- 阵决
    if initData.ZhenjueInfo then
        self:updateZhenJueInfo(initData.ZhenjueInfo)
    end

    -- 阵决碎片
    if initData.GoodsZhenjueDebrisInfo then
        self:setZhenJueDebrisInfo(initData.GoodsZhenjueDebrisInfo)
    end

    if initData.PetFormationInfo then
        self:setPetFormationInfo(initData.PetFormationInfo)
    end

    if initData.ChipInfo then
        self:setChipInfo(initData.ChipInfo)
    end

    if initData.OnlineTime then
        self.mOnlineTime = initData.OnlineTime
        self.mCurLoginTime = self.mTimeTick
    end

    if initData.DemonFashion then
        self:setDemonFashionList(initData.DemonFashion)
    end

    if initData.DemonFashionDebris then
        self:setDemonFashioDebris(initData.DemonFashionDebris)
    end

    if initData.GodindiaSmall then
        self:setGodindiaSmallList(initData.GodindiaSmall)
    end

    if initData.GodindiaBig then
        self:setGodindiaBigList(initData.GodindiaBig)
    end

    if initData.ZoneInfo then
        self:setZoneInfo(initData.ZoneInfo)
    end

    -- Bậc Thầy Tiến Bậc Trang Bị (khởi tạo im lặng lúc đăng nhập, không bật popup)
    if initData.EquipArtifactInfo then
        self:setEquipArtifactInfoSilent(initData.EquipArtifactInfo)
    end

    -- 限时活动开启信息（登录初始化一并同步）
    if initData.TimedActivityOpenInfo then
        self:updateTimedActivityOpenInfo(initData.TimedActivityOpenInfo)
    end

    -- 所有实体数据初始化完毕后再派发小红点信息，避免监听器读到半初始化缓存
    if initData.RedDotInfo then
        self:setRedDotInfo(initData.RedDotInfo)
    end

    -- 获取初始化数据结束后启动最优上阵数据计算
    CalcPrefData:setPlayerInit(true)
    CalcPrefData:beginCheck(false)
    --获取转生大师
    self:computeDashiInfo()
end

--- 更新玩家数据信息
function NetworkResData:updatePlayerInfo(player)
    if not player then
        return
    end
    self.mPlayerInfo = self.mPlayerInfo or {}
    local curPid = self.mPlayerInfo.PlayerId
    local nextPid = player.PlayerId
    -- SECURITY: Never let a mismatched player's payload overwrite the active player's profile!
    if curPid and curPid ~= "" and nextPid and nextPid ~= "" and tostring(curPid) ~= tostring(nextPid) then
        return
    end
    local prevSession = self.mPlayerInfo.Session
    for key, value in pairs(player) do
        if key == "Session" then
            if value and value ~= "" then
                self.mPlayerInfo.Session = value
            elseif prevSession and prevSession ~= "" then
                self.mPlayerInfo.Session = prevSession
            end
        else
            self.mPlayerInfo[key] = value
        end
    end
    if (not self.mPlayerInfo.Session or self.mPlayerInfo.Session == "") and prevSession and prevSession ~= "" then
        self.mPlayerInfo.Session = prevSession
    end

    -- 如果耐力超过最大值，挑战按钮需要显示小红点
    if tonumber(self.mPlayerInfo.STA) and tonumber(self.mPlayerInfo.STAMaxNum) and self.mPlayerInfo.STA >= self.mPlayerInfo.STAMaxNum then
        self:setRedDotInfo({[tostring(ModuleSub.eChallengeGrab)] = 1})
    end

    ConfigFunc:modifyMainHeroName(self.mPlayerInfo.PlayerName)
    -- 新手引导数据
    if player.StepCountList then
        self:updateGuideInfo(player.StepCountList)
    end
end

function NetworkResData:setPlayerInfo(playerInfo)
    if not playerInfo then
        return
    end
    self.mPlayerInfo = clone(playerInfo)
end

--- 返回玩家数据信息副本
--参数: clone = true 返回一份副本数据，否则返回引用数据
function NetworkResData:getPlayerInfo(isClone)
    if isClone then
        return clone(self.mPlayerInfo)
    end
    return self.mPlayerInfo
end

--- 根据资源类型获取玩家属性
-- 参数 resourcetypeSub： 玩家属性资源类型(在Enums.lua中的ResourcetypeSub中定义)
function NetworkResData:getPlayerAttr(resourcetypeSub)
    local typeAndNameMap = {
        [ResourcetypeSub.eEXP]              = "EXP",              --- "经验值"
        [ResourcetypeSub.eVIT]              = "VIT",              --- "体力值"
        [ResourcetypeSub.eSTA]              = "STA",              --- "耐力值"
        [ResourcetypeSub.eVIPEXP]           = "VipEXP",           --- "VIP经验值"
        [ResourcetypeSub.eDiamond]          = "Diamond",          --- "钻石"
        [ResourcetypeSub.eGold]             = "Gold",             --- "金币"
        [ResourcetypeSub.eCredit]           = "Credit",           --- "学分"
        [ResourcetypeSub.ePVPCoin]          = "PVPCoin",          --- "声望"
        [ResourcetypeSub.eHeroCoin]         = "HeroCoin",         --- "勾玉"
        [ResourcetypeSub.eHeroExp]          = "HeroEXP",          --- "战魂"
        [ResourcetypeSub.eGDDHCoin]         = "GDDHCoin",         --- "功勋"
        [ResourcetypeSub.eBossCoin]         = "BossCoin",         --- "Boss积分"
        [ResourcetypeSub.eGXCoin]           = "GXCoin",           --- "妖灵碎片"
        [ResourcetypeSub.eZBCoin]           = "ZBCoin",           --- "卡牌碎片"
        [ResourcetypeSub.eGXExp]            = "GXExp",            --- "妖灵经验"
        [ResourcetypeSub.eMerit]            = "Merit",            --- "战功"
        [ResourcetypeSub.eContribution]     = "Contribution",     --- "贡献"
        [ResourcetypeSub.eRebornCoin]       = "RebornCoin",       --- 感悟灵晶
        [ResourcetypeSub.ePetEXP]           = "PetEXP",           --- 兽魂
        [ResourcetypeSub.ePetCoin]          = "PetCoin",          --- 兽币
        [ResourcetypeSub.eGodDomainGlory]   = "GodDomainGlory"    -- 神域争霸荣誉点
    }
    local tempName = typeAndNameMap[resourcetypeSub]
    return tempName and self.mPlayerInfo[tempName] or 0
end

--- 获取一条走马灯信息
--[[
-- 走马灯的内容为：
    {
        TemplateName:模板名 (运营类型消息模板为: System)
        Weight: 权重
		AriseNum:显示次数
		StarTime: 开始显示时间
		EndTime: 结束显示时间
		Content = {
		    {
			    ResourceTypeSub:资源类型Id
			    Count:数量
				Value:值
			}
			....
		}
    }
 ]]
function NetworkResData:getMarqueeMessage(getScene)
    local currScene = cc.Director:getInstance():getRunningScene()
    -- 如果不是当前scene，则返回空; 如果当前走马灯信息列表为空，则返回空
    if currScene ~= getScene or not self.mMarqueeMessage or #self.mMarqueeMessage == 0 then
        return ""
    end

    -- 当前需要播放的走马灯的index
    if not self.mShowMarqueeIndex or self.mShowMarqueeIndex > #self.mMarqueeMessage then
        self.mShowMarqueeIndex = 1
    end
    -- 如果列表中走马灯的播放权重都相同，则播放上次记录的条目，否则需要先播放权重高的条目
    local tempIndex = self.mShowMarqueeIndex
    if self.mMarqueeMessage[1].Weight > self.mMarqueeMessage[tempIndex].Weight then
        tempIndex = 1
    end
    -- 校正播放开始时间内的走马灯信息
    local foundOne = false
    for index = tempIndex, #self.mMarqueeMessage do
        if (tonumber(self.mMarqueeMessage[index].StarTime) or 0) < self.mTimeTick then
            tempIndex = index
            foundOne = true
            break
        end
    end
    if not foundOne then
        for index = 1, tempIndex do
            if (tonumber(self.mMarqueeMessage[index].StarTime) or 0) < self.mTimeTick then
                tempIndex = index
                foundOne = true
                break
            end
        end
    end
    if not foundOne then  -- 没有找到需要开始播放的条目
        return ""
    end

    local tempItem = self.mMarqueeMessage[tempIndex]
    local ret = clone(tempItem)
    -- 连续获取两条消息的间隔时间不能小于某个值，否则认为是同一次获取，暂定为1秒
    if not self.mLastGetMsgTime or (self.mTimeTick - self.mLastGetMsgTime > 2) then
        self.mLastGetMsgTime = self.mTimeTick
        local ariseNum = (tonumber(tempItem.AriseNum) or 1) - 1
        tempItem.AriseNum = ariseNum
        local endTime = tonumber(tempItem.EndTime)
        if ariseNum < 1 or (endTime and endTime < self.mTimeTick) then
            table.remove(self.mMarqueeMessage, tempIndex)
            self.mShowMarqueeIndex = (tempIndex <= #self.mMarqueeMessage) and tempIndex or 1
        else
            self.mShowMarqueeIndex = tempIndex + 1
        end
    end
    return ret
end
--- ================= 小红点相关接口 ============================

--- 获取所有模块的小红点信息
function NetworkResData:getRedDotInfo()
    return self.mRedDotInfo
end

--- 根据模块Id获取当前模块的小红点信息
--[[
-- 参数
     moduleSub： 在Enums.lua文件的 ModuleSub 枚举中定义的值
-- 返回值
    1: 表示显示不确定数量的提示，可能是小红点
     0: 表示没有提示
    <0: 其绝对值表示显示具体数量的提示。
 ]]
function NetworkResData:getRedDotInfoById(moduleSub)
    if self.mRedDotInfo then
        return self.mRedDotInfo[moduleSub] or 0
    end
    return 0
end

--- ================= 新物品相关接口 ============================

-- ------------------新学员相关-------------------------------------
--- 获取新得到学员的Id列表
function NetworkResData:getNewHeroIdList()
    return self.mNewHeroIdList
end

--- 新得到学员的Id列表是否为空
function NetworkResData:newHeroIdListIsEmpty()
    return not self.mNewHeroIdList or #self.mNewHeroIdList == 0
end

--- 学员是否在新得到的Id列表中
function NetworkResData:heroInNewHeroIdList(heroId)
    if not heroId or self:newHeroIdListIsEmpty() then
        return false
    end
    for index, item in pairs(self.mNewHeroIdList) do
        if item == heroId then
            return true
        end
    end
    return false
end

--- 清除新得到学员Id列表中值，如参数 heroId 不为nil，则只把该heroId(或Id列表)从列表中清除，否则清除所有
function NetworkResData:clearNewHeroId(heroId)
    if heroId then
        if type(heroId) == "table" then
            if self:newHeroIdListIsEmpty() then
                return
            end
            local removeSet = {}
            for _, id in pairs(heroId) do
                removeSet[id] = true
            end
            local kept = {}
            for _, item in ipairs(self.mNewHeroIdList) do
                if not removeSet[item] then
                    kept[#kept + 1] = item
                end
            end
            self.mNewHeroIdList = kept
            return
        end
        if not self.mNewHeroIdList then return end
        for index = #self.mNewHeroIdList, 1, -1 do
            if self.mNewHeroIdList[index] == heroId then
                table.remove(self.mNewHeroIdList, index)
            end
        end
    else
        self.mNewHeroIdList = {}
    end
end

-- --------------------新装备相关-----------------------------------
--- 获取新得到装备的Id列表
function NetworkResData:getNewEquipIdList()
    return self.mNewEquipIdList
end

--- 新得到装备的Id列表是否为空
function NetworkResData:newEquipIdListIsEmpty()
    return not self.mNewEquipIdList or #self.mNewEquipIdList == 0
end

--- 装备是否在新得到的Id列表中
function NetworkResData:equipInNewEquipIdList(equipId)
    if not equipId or self:newEquipIdListIsEmpty() then
        return false
    end
    for index, item in pairs(self.mNewEquipIdList) do
        if item == equipId then
            return true
        end
    end
    return false
end

--- 清除新得到装备Id列表中值，如参数 equipId 不为nil，则只把该equipId从列表中清除，否则清除所有
function NetworkResData:clearEquipId(equipId)
    if equipId then
        if not self.mNewEquipIdList then return end
        for index = #self.mNewEquipIdList, 1, -1 do
            if self.mNewEquipIdList[index] == equipId then
                table.remove(self.mNewEquipIdList, index)
            end
        end
    else
        self.mNewEquipIdList = {}
    end
end

-- ----------------------新宝物相关-----------------------------------
--- 获取新得到宝物的Id列表
function NetworkResData:getNewTreasureIdList()
    return self.mNewTreasureIdList
end

--- 新得到宝物的Id列表是否为空
function NetworkResData:newTreasureIdListIsEmpty()
    return not self.mNewTreasureIdList or #self.mNewTreasureIdList == 0
end

--- 装备是否在新得到的Id列表中
function NetworkResData:treasureInNewEquipIdList(treasureId)
    if not treasureId or self:newTreasureIdListIsEmpty() then
        return false
    end
    for index, item in pairs(self.mNewTreasureIdList) do
        if item == treasureId then
            return true
        end
    end
    return false
end

--- 清除新得到宝物Id列表中值，如参数 treasureId 不为nil，则只把该treasureId从列表中清除，否则清除所有
function NetworkResData:clearTreasureId(treasureId)
    if treasureId then
        if not self.mNewTreasureIdList then return end
        for index = #self.mNewTreasureIdList, 1, -1 do
            if self.mNewTreasureIdList[index] == treasureId then
                table.remove(self.mNewTreasureIdList, index)
            end
        end
    else
        self.mNewTreasureIdList = {}
    end
end

-- ----------------------新道具相关------------------------------------
--- 获取新得到道具的Id列表
function NetworkResData:getNewGoodsIdList()
    return self.mNewGoodsIdList
end

--- 新得到道具的Id列表是否为空
function NetworkResData:newGoodsIdListIsEmpty()
    return not self.mNewGoodsIdList or #self.mNewGoodsIdList == 0
end

--- 道具是否在新得到的Id列表中
function NetworkResData:goodsInNewGoodsIdList(goodsId)
    if not goodsId or self:newGoodsIdListIsEmpty() then
        return false
    end
    for index, item in pairs(self.mNewGoodsIdList) do
        if item == goodsId then
            return true
        end
    end
    return false
end

--- 清除新得到道具Id列表中值，如参数 goodsId 不为nil，则只把该goodsId从列表中清除，否则清除所有
function NetworkResData:clearGoodsId(goodsId)
    if goodsId then
        if not self.mNewGoodsIdList then return end
        for index = #self.mNewGoodsIdList, 1, -1 do
            if self.mNewGoodsIdList[index] == goodsId then
                table.remove(self.mNewGoodsIdList, index)
            end
        end
    else
        self.mNewGoodsIdList = {}
    end
end

--- ================= 学员缓存数据相关接口 =======================
--- 更新学员列表的缓存数据,
--[[
-- 单个学员数据的json格式为：
    {
        Id:1,
        HeroModelId:1,
        Lv:1,
        Step:1,
        HP:1,
        AP:1,
        DEF:1
	},
 ]]
function NetworkResData:updateHeroList(heroList)
    self.mHeroList = heroList or {}
    self:refreshHeroAssistCache()
end

-- 刷新学员辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshHeroAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mHeroList) do
        IdList[item.Id] = item
        modelList[item.HeroModelId] = modelList[item.HeroModelId] or {}
        table.insert(modelList[item.HeroModelId], item)
    end
    self.mHeroAssistCache = {modelList = modelList, IdList = IdList }
end

--- 返回学员列表数据
--[[
-- 返回学员列表数据
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值单个学员的信息为：
    {
        Id:1,
        HeroModelId:1,
        Lv:1,
        Step:1,
        HP:1,
        AP:1,
        DEF:1
    },
--]]
function NetworkResData:getHeroList(needClone, needIndex)
    self.mHeroList = self.mHeroList or {}
    self.mHeroAssistCache = self.mHeroAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mHeroAssistCache.IdList) or clone(self.mHeroList)
    else
        return needIndex and self.mHeroAssistCache.IdList or self.mHeroList
    end
end

--- 获取学员信息,
--[[
-- 获取学员信息,
-- 参数：
    heroId:学员实例id
-- 返回值：
    {
        Id:1,
        HeroModelId:1,
        Lv:1,
        Step:1,
        HP:1,
        AP:1,
        DEF:1
    },
--]]
function NetworkResData:getHero(heroId)
    local tempHero = self.mHeroAssistCache and self.mHeroAssistCache.IdList and self.mHeroAssistCache.IdList[heroId]
    if tempHero then
        return clone(tempHero)
    end
end

--- 判断玩家是否拥有某种类型的学员
--[[
-- 参数
    modelId: 学员的模型Id
    needRetData: 如果拥有该类型的学员，是否需要返回该类型的学员数据, 默认为false
-- 返回值
    第一个值：返回是否拥有该学员，如果有返回 true，否则返回 false
    第二个值：如果 needRetData 参数为true，那么返回该类型的学员数据，否则返回nil
 ]]
function NetworkResData:findHeroByModelId(modelId, needRetData, noClone)
    local tempList = self.mHeroAssistCache and self.mHeroAssistCache.modelList and self.mHeroAssistCache.modelList[modelId]
    if not tempList then
        return false, nil
    end
    return true, needRetData and (noClone and tempList or clone(tempList)) or nil
end

--- 获取玩家拥有某种装备的数量
function NetworkResData:getHeroCountByModelId(modelId)
    local tempList = (self.mHeroAssistCache and self.mHeroAssistCache.modelList and self.mHeroAssistCache.modelList[modelId]) or {}
    local total = 0
    for _, item in ipairs(tempList) do
        total = total + math.max(1, tonumber(item.Num) or 1)
    end
    return total
end

--- 修改学员列表中的一条记录
--[[
-- 修改学员列表中的一条记录
-- 参数
    heroItem: 修改后的数据，数据内容为
    {
        Id: 实体Id
        HeroModelId: 模型Id
        Lv: 等级(LV)
        Step: 精炼等级
        HP:1,
        AP:1,
        DEF:1
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyHeroItem(heroItem)
    self.mHeroList = self.mHeroList or {}
    local ret = modifyTableItem(self.mHeroList, heroItem)
    self:refreshHeroAssistCache()
    return ret
end

--- 删除学员列表中的一批记录
--[[
-- 删除学员列表中的一批记录
-- 参数
    needDelList: 需要删除的学员记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id: 实体Id
        HeroModelId: 模型Id
        Lv: 等级(LV)
        Step: 精炼等级
        HP:1,
        AP:1,
        DEF:1
    }
--]]
function NetworkResData:deleteHeroItems(needDelList)
    self.mHeroList = self.mHeroList or {}
    deleteTableItems(self.mHeroList, needDelList)
    self:refreshHeroAssistCache()
    if needDelList and not self:newHeroIdListIsEmpty() then
        local delIds = {}
        for _, item in pairs(needDelList) do
            local id = type(item) == "table" and item.Id or item
            if id ~= nil then table.insert(delIds, id) end
        end
        if #delIds > 0 then self:clearNewHeroId(delIds) end
    end
end

--- 插入一条学员数据(招募)
--[[
-- heroItem 的数据内容为
    {
        Id: 实体Id
        HeroModelId: 模型Id
        Lv: 等级(LV)
        Step: 精炼等级
        HP:1,
        AP:1,
        DEF:1
    }
 ]]
function NetworkResData:insertHero(heroItem, skipRefresh)
    self.mHeroList = self.mHeroList or {}
    local isModidy = modifyTableItem(self.mHeroList, heroItem, true)
    if not skipRefresh then
        self:refreshHeroAssistCache()
    end

    -- 同时把实例Id存入新得到的Id列表中
    local tempModel = HeroModel.items[heroItem.HeroModelId]
    local colorLv = getColorLvByQuality(tempModel and tempModel.quality)
    if not isModidy and colorLv > 2 then
        self.mNewHeroIdList = self.mNewHeroIdList or {}
        table.insert(self.mNewHeroIdList, heroItem.Id)
    end
end

--- 修改主角的等级
function NetworkResData:modifyMainHeroLv(newLv)
    local slot1 = self.mFormationInfo and self.mFormationInfo.SlotInfos and self.mFormationInfo.SlotInfos[1]
    if not slot1 or not self.mHeroAssistCache then return end
    local tempHeroId = slot1.HeroId
    local mainHero = tempHeroId and self.mHeroAssistCache.IdList[tempHeroId]
    if mainHero then
        mainHero.Lv = newLv
    end
end

--- 修改主角的模型Id
function NetworkResData:modifyMainHeroModelId(newModelId)
    local slot1 = self.mFormationInfo and self.mFormationInfo.SlotInfos and self.mFormationInfo.SlotInfos[1]
    if not self.mHeroAssistCache or not slot1 then
        return
    end
    local tempHeroId = slot1.HeroId
    local mainHero = tempHeroId and self.mHeroAssistCache.IdList and self.mHeroAssistCache.IdList[tempHeroId]
    if mainHero and mainHero.HeroModelId ~= newModelId then
        mainHero.HeroModelId = newModelId
        for _, h in ipairs(self.mHeroList or {}) do
            if h.Id == tempHeroId then
                h.HeroModelId = newModelId
                break
            end
        end
        self:refreshHeroAssistCache()
    end
end

--- ================= 装备缓存数据相关接口 =======================
--- 更新装备列表的缓存数据
--[[
-- 单个装备的信息json格式为：
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
--]]
function NetworkResData:updateEquipList(equipList)
    self.mEquipList = equipList or {}
    self:refreshEquipAssistCache()
end

-- 刷新装备辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshEquipAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mEquipList) do
        IdList[item.Id] = item
        modelList[item.EquipModelId] = modelList[item.EquipModelId] or {}
        table.insert(modelList[item.EquipModelId], item)
    end
    self.mEquipAssistCache = {modelList = modelList, IdList = IdList }
end

--- 装备列表中添加一条记录
--[[
-- 参数
    equipItem: 需要添加的数据，数据内容为
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
--]]
function NetworkResData:insertEquipItem(equipItem, skipRefresh)
    self.mEquipList = self.mEquipList or {}
    local isModify = modifyTableItem(self.mEquipList, equipItem, true)
    if not skipRefresh then
        self:refreshEquipAssistCache()
    end

    local tempModel = EquipModel.items[equipItem.EquipModelId]
    local colorLv = getColorLvByQuality(tempModel and tempModel.quality)
    if not isModify and colorLv > 3 then    -- 紫色或以上显示NEW标识
        self.mNewEquipIdList = self.mNewEquipIdList or {} -- 同时把实例Id存入新得到的Id列表中
        table.insert(self.mNewEquipIdList, equipItem.Id)
    end

    if not skipRefresh then
        -- 检测最优装备列表为未准备好状态
        CalcPrefData:checkPreferableEquip({equipItem})
        -- 检测是否需要设置用于进阶的空闲装备信息为未准备好状态
        CalcPrefData:checkSlotEquipStepUse({equipItem})
    end
end

--- 修改装备列表中的一条记录
--[[
-- 参数
    equipItem: 修改后的数据，数据内容为
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyEquipItem(equipItem)
    local ret = modifyTableItem(self.mEquipList, equipItem)
    self:refreshEquipAssistCache()

    -- 检测最优装备列表为未准备好状态
    CalcPrefData:checkPreferableEquip({equipItem})
    -- 检测是否需要设置用于进阶的空闲装备信息为未准备好状态
    CalcPrefData:checkSlotEquipStepUse({equipItem})

    return ret
end

--[[
-- 删除装备列表中的一批记录
-- 参数
    needDelList: 需要删除的装备记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
--]]
function NetworkResData:deleteEquipItems(needDelList)
    self.mEquipList = self.mEquipList or {}
    deleteTableItems(self.mEquipList, needDelList)
    self:refreshEquipAssistCache()
    if needDelList and not self:newEquipIdListIsEmpty() then
        for _, item in pairs(needDelList) do
            local id = type(item) == "table" and item.Id or item
            if id ~= nil then self:clearEquipId(id) end
        end
    end

    -- 检测最优装备列表为未准备好状态
    CalcPrefData:checkPreferableEquip(needDelList, true)
    -- 检测是否需要设置用于进阶的空闲装备信息为未准备好状态
    CalcPrefData:checkSlotEquipStepUse(needDelList, true)
end

--[[
-- 获取装备数据列表
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值单个装备的信息为：
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
 ]]
function NetworkResData:getEquipList(needClone, needIndex)
    self.mEquipList = self.mEquipList or {}
    self.mEquipAssistCache = self.mEquipAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mEquipAssistCache.IdList) or clone(self.mEquipList)
    else
        return needIndex and self.mEquipAssistCache.IdList or self.mEquipList
    end
end

--[[
-- 获取未上阵的装备列表
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值单个装备的信息为：
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    }
 ]]
function NetworkResData:getUnequipList(needClone, needIndex)
    local unequipList, unequipListIndex = {}, {}

    local tempList = self:getInFormationEquip()
    for _, item in ipairs(self.mEquipList) do
        if not tempList[item.Id] then
            table.insert(unequipList, item)
            unequipListIndex[item.Id] = item
        end
    end
    if needClone then
        return needIndex and clone(unequipListIndex) or clone(unequipList)
    else
        return needIndex and unequipListIndex or unequipList
    end
end

--- 获取单个装备信息
--[[
-- 参数：
    equipId: 装备的实例id
-- 返回值：
    {
        Id: 实体Id
        EquipModelId: 模型Id
        Lv: 强化等级
        Gold: 强化消耗金币
        ExtraCount: 成功洗练次数
        APExtra: 攻击洗练
        HPExtra: 生命洗练
        DEFExtra: 防御洗练
        DAMADDExtra: 伤害加成洗练
        DAMCUTExtra: 伤害减免洗练
    },
 ]]
function NetworkResData:getEquipment(equipId)
    local tempEquip = self.mEquipAssistCache and self.mEquipAssistCache.IdList and self.mEquipAssistCache.IdList[equipId]
    if tempEquip then
        return clone(tempEquip)
    end
end

--- 判断玩家是否拥有某种类型的装备
--[[
-- 参数
    modelId: 装备的模型Id
    needRetData: 如果拥有该类型的装备，是否需要返回该类型的装备数据, 默认为false
-- 返回值
    第一个值：返回是否拥有该装备，如果有返回 true，否则返回 false
    第二个值：如果 needRetData 参数为true，那么返回该类型的装备数据，否则返回nil
 ]]
function NetworkResData:findEquipByModelId(modelId, needRetData, noClone)
    local tempList = self.mEquipAssistCache and self.mEquipAssistCache.modelList and self.mEquipAssistCache.modelList[modelId]
    if not tempList then
        return false, nil
    end
    return true, needRetData and (noClone and tempList or clone(tempList)) or nil
end

--- 获取玩家拥有某种装备的数量
function NetworkResData:getEquipCountByModelId(modelId)
    local tempList = (self.mEquipAssistCache and self.mEquipAssistCache.modelList and self.mEquipAssistCache.modelList[modelId]) or {}
    local total = 0
    for _, item in ipairs(tempList) do
        total = total + math.max(1, tonumber(item.Num) or 1)
    end
    return total
end

--- ================= 宝物缓存数据相关接口 =======================
--- 更新宝物列表的缓存数据
--[[
-- 单个宝物的信息json格式为：
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
]]--
function NetworkResData:updateTreasureList(treasureList)
    self.mTreasureList = treasureList or {}
    self:refreshTreasureAssistCache()
end

-- 刷新宝物辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshTreasureAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mTreasureList) do
        IdList[item.Id] = item
        modelList[item.TreasureModelId] = modelList[item.TreasureModelId] or {}
        table.insert(modelList[item.TreasureModelId], item)
    end
    self.mTreasureAssistCache = {modelList = modelList, IdList = IdList }
end

--- 宝物列表中添加一条记录
--[[
-- 参数
    treasureItem: 需要添加的数据，数据内容为
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
--]]
function NetworkResData:insertTreasureItem(treasureItem, skipRefresh)
    self.mTreasureList = self.mTreasureList or {}
    local isModify = modifyTableItem(self.mTreasureList, treasureItem, true)
    if not skipRefresh then
        self:refreshTreasureAssistCache()
    end

    local tempModel = TreasureModel.items[treasureItem.TreasureModelId]
    local colorLv = getColorLvByQuality(tempModel and tempModel.quality)
    if not isModify and colorLv > 3 then    -- 紫色或以上显示NEW标识
        self.mNewTreasureIdList = self.mNewTreasureIdList or {} -- 同时把实例Id存入新得到的Id列表中
        table.insert(self.mNewTreasureIdList, treasureItem.Id)
    end

    if not skipRefresh then
        -- 检测最优宝物列表为未准备好状态
        CalcPrefData:checkPreferableTreasure({treasureItem})
    end
end

--- 修改宝物列表中的一条记录
--[[
-- 参数
    treasureItem: 修改后的数据，数据内容为
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyTreasureItem(treasureItem)
    self.mTreasureList = self.mTreasureList or {}
    local ret = modifyTableItem(self.mTreasureList, treasureItem)
    self:refreshTreasureAssistCache()

    -- 检测最优宝物列表为未准备好状态
    CalcPrefData:checkPreferableTreasure({treasureItem})

    return ret
end

--- 删除宝物列表中的一批记录
--[[
-- 参数
    needDelList: 需要删除的宝物记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
--]]
function NetworkResData:deleteTreasureItems(needDelList)
    self.mTreasureList = self.mTreasureList or {}
    deleteTableItems(self.mTreasureList, needDelList)
    self:refreshTreasureAssistCache()
    if needDelList and not self:newTreasureIdListIsEmpty() then
        for _, item in pairs(needDelList) do
            local id = type(item) == "table" and item.Id or item
            if id ~= nil then self:clearTreasureId(id) end
        end
    end

    -- 检测最优宝物列表为未准备好状态
    CalcPrefData:checkPreferableTreasure(needDelList, true)
end

--- 获取宝物数据列表
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值单个宝物的信息为：
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
 ]]
function NetworkResData:getTreasureList(needClone, needIndex)
    self.mTreasureList = self.mTreasureList or {}
    self.mTreasureAssistCache = self.mTreasureAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mTreasureAssistCache.IdList) or clone(self.mTreasureList)
    else
        return needIndex and self.mTreasureAssistCache.IdList or self.mTreasureList
    end
end

--- 获取未上阵宝物数据列表
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值单个宝物的信息为：
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    }
 ]]
function NetworkResData:getUnequipTreasureList(needClone, needIndex)
    local unbattleList, unbattleListIndex = {}, {}

    local tempList = self:getInFormationEquip()
    for _, item in ipairs(self.mTreasureList) do
        if not tempList[item.Id] then
            table.insert(unbattleList, item)
            unbattleListIndex[item.Id] = item
        end
    end
    if needClone then
        return needIndex and clone(unbattleListIndex) or clone(unbattleList)
    else
        return needIndex and unbattleListIndex or unbattleList
    end
end

--- 获取单个宝物信息
--[[
-- 参数：
    treasureId: 宝物的实例id
-- 返回值：
    {
        Id: 实体Id
        TreasureModelId: 模型Id
        Lv: 强化等级(LV)
        Step: 精炼等级(Step)
        EXP: 强化积累经验
    },
 ]]
function NetworkResData:getTreasure(treasureId)
    local tempItem = self.mTreasureAssistCache and self.mTreasureAssistCache.IdList and self.mTreasureAssistCache.IdList[treasureId]
    if tempItem then
        return clone(tempItem)
    end
end

--- 判断玩家是否拥有某种类型的宝物
--[[
-- 参数
    modelId: 宝物的模型Id
    needRetData: 如果拥有该类型的宝物，是否需要返回该类型的宝物数据, 默认为false
-- 返回值
    第一个值：返回是否拥有该宝物，如果有返回 true，否则返回 false
    第二个值：如果 needRetData 参数为true，那么返回该类型的宝物数据，否则返回nil
 ]]
function NetworkResData:findTreasureByModelId(modelId, needRetData, noClone)
    local tempList = self.mTreasureAssistCache and self.mTreasureAssistCache.modelList and self.mTreasureAssistCache.modelList[modelId]
    if not tempList then
        return false, nil
    end
    return true, needRetData and (noClone and tempList or clone(tempList)) or nil
end

--- 获取某种类型宝物的数量
--[[
-- 参数
    modelId: 宝物的模型Id
-- 返回值
    对应类型宝物的数量
 ]]
function NetworkResData:getTreasureCountByModelId(modelId)
    local tempList = (self.mTreasureAssistCache and self.mTreasureAssistCache.modelList and self.mTreasureAssistCache.modelList[modelId]) or {}
    local total = 0
    for _, item in ipairs(tempList) do
        total = total + math.max(1, tonumber(item.Num) or 1)
    end
    return total
end

--- ================= 物品道具、学员碎片、装备碎片 缓存数据相关接口 =======================
--- 更新物品列表缓存数据
--[[
-- goodsList的数据格式为：
    {
        HeroDebris = {  -- 学员碎片
            {
                Id:实体Id
                GoodsModelId:道具模型Id
                Num:数量
                Crdate:最近获得时间
                LastTime:有效持续时间(小时)
                BeginTime:有效起始时间
                EndTime:有效结束时间
            },
            ...
        },
        EquipmentDebris = {    -- 装备碎片
            ...
        },
        Props = { -- 道具碎片
            ...
        },
        ...
    }
 ]]
function NetworkResData:updateGoodsList(goodsList)
    self.mGoodsList = self.mGoodsList or {}

    if goodsList.GoodsPropsInfo then -- 道具
        self.mGoodsList.Props = goodsList.GoodsPropsInfo
    end
    if goodsList.GoodsHeroDebrisInfo then -- 学员碎片
        self.mGoodsList.HeroDebris = goodsList.GoodsHeroDebrisInfo
    end
    if goodsList.GoodsEquipDebrisInfo then -- 装备碎片
        self.mGoodsList.EquipmentDebris = goodsList.GoodsEquipDebrisInfo
    end
    if goodsList.GoodsPetDebrisInfo then -- 宠物碎片
        self.mGoodsList.PetDebris = goodsList.GoodsPetDebrisInfo
    end
end

--- 获取物品列表
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的物品列表,如果为false，则不能对返回值做任何修改
-- 返回值，返回所有物品(道具、学员碎片，装备碎片，但是是分区域返回的)，返回值形式如下：
    {
        HeroDebris = {  -- 学员碎片
            {
                Id:实体Id
                GoodsModelId:道具模型Id
                Num:数量
                Crdate:最近获得时间
                LastTime:有效持续时间(小时)
                BeginTime:有效起始时间
                EndTime:有效结束时间
            },
            ...
        },
        EquipmentDebris = {    -- 装备碎片
            ...
        },
        Props = { -- 道具
            ...
        },
        ...
    }
 ]]
function NetworkResData:getGoodsList(needClone)
    self:getChargeMoneyStatus()
    return needClone and clone(self.mGoodsList or {}) or self.mGoodsList or {}
end

--- 获取道具列表
--[[
-- 参数
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的物品列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值，返回道具列表，每个记录为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:getPropsList(needClone, needIndex)
    self:getChargeMoneyStatus()
    if not self.mGoodsList or not self.mGoodsList.Props then
        print("NetworkResData:getPropsList self.mGoodsList or self.mGoodsList.Props is nil, so return empty")
        return {}
    end

    if (not needClone) then
        return self.mGoodsList.Props
    end
    if (not needIndex) then
        return clone(self.mGoodsList.Props)
    end

    local ret = {}
    for _, item in pairs(self.mGoodsList.Props) do
        ret[item.Id] = clone(item)
    end
    return ret
end

function NetworkResData:getChargeMoneyStatus()
    if not self.mGoodsList or not self.mGoodsList.Props then
        return
    end
    -- status      0 可以使用    1 到了使用开始时间但需要充值   2 :未到使用开始时间   3:过期
    local goodsModel = GoodsDjqModel.items
    for _, item in pairs(self.mGoodsList.Props) do
        local tempType = math.floor((tonumber(item.GoodsModelId) or 0) / 10000)
        if tempType == ResourcetypeSub.eBaseVoucher or tempType == ResourcetypeSub.eAdvancedVoucher or tempType == ResourcetypeSub.eEnjoyableVoucher then
            if item.GoodsVoucherConfig  then
                if item.GoodsVoucherConfig.ValidTime then --有有效期字段改变状态，没有默认为过期
                --计算开始时间和结束时间
                    local beginTime, endTime = getMoneyChargeTime(item)
                    local curTime = NetworkResData:getCurrentTime()
                    if curTime < beginTime then
                        item.Status = 2
                    elseif curTime > endTime then
                        item.Status = 3
                    elseif curTime <= endTime and curTime >= beginTime then
                        if item.GoodsVoucherConfig.UseVoucherLimit > NetworkResData:getTodayChargeMoney() then
                            item.Status = 1
                        else
                            item.Status = 0
                        end
                    end
                else
                    item.Status = 3
                end
            end
        end
    end
end
--- 获取学员碎片列表
--[[
-- 参数
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的物品列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值，返回学员碎片列表，每个记录为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:getHeroDebrisList(needClone, needIndex)
    if not self.mGoodsList or not self.mGoodsList.HeroDebris then
        print("NetworkResData:getHeroDebrisList self.mGoodsList or self.mGoodsList.HeroDebris is nil, so return empty")
        return {}
    end

    if (not needClone) then
        return self.mGoodsList.HeroDebris
    end
    if (not needIndex) then
        return clone(self.mGoodsList.HeroDebris)
    end

    local ret = {}
    for _, item in pairs(self.mGoodsList.HeroDebris) do
        ret[item.Id] = clone(item)
    end
    return ret
end

--- 获取宠物碎片列表
--[[
-- 参数
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的物品列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值，宠物碎片列表
    
 ]]
function NetworkResData:getPetDebrisList(needClone, needIndex)
    if not self.mGoodsList or not self.mGoodsList.PetDebris then
        print("NetworkResData:getHeroDebrisList self.mGoodsList or self.mGoodsList.PetDebris is nil, so return empty")
        return {}
    end

    if (not needClone) then
        return self.mGoodsList.PetDebris
    end
    if (not needIndex) then
        return clone(self.mGoodsList.PetDebris)
    end

    local ret = {}
    for _, item in pairs(self.mGoodsList.PetDebris) do
        ret[item.Id] = clone(item)
    end
    return ret
end

--- 获取装备碎片列表
--[[
-- 参数
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的物品列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
-- 返回值，返回装备碎片列表，每个记录为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:getEquipmentDebrisList(needClone, needIndex)
    if not self.mGoodsList or not self.mGoodsList.EquipmentDebris then
        print("NetworkResData:getEquipmentDebrisList self.mGoodsList or self.mGoodsList.EquipmentDebris is nil, so return empty")
        return {}
    end

    if (not needClone) then
        return self.mGoodsList.EquipmentDebris
    end
    if (not needIndex) then
        return clone(self.mGoodsList.EquipmentDebris)
    end

    local ret = {}
    for _, item in pairs(self.mGoodsList.EquipmentDebris) do
        ret[item.Id] = clone(item)
    end
    return ret
end

--- 根据资源类型获取相应的道具列表
--[[
-- 参数：
     resourcetypeSub: 资源子类型（定义在枚举ResourcetypeSub中的道具部分）
-- 返回值为过滤后的道具列表，每个记录为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:getPropsByResourceTypeSub(resourcetypeSub)
    require("Config.GoodsModel")
    local ret = {}
    if not resourcetypeSub then
        print("NetworkResData:getPropsByResType resourcetypeSub is nil, so return empty")
        return
    end
    if not self.mGoodsList or not self.mGoodsList.Props then
        print("NetworkResData:getPropsByResType self.mGoodsList or self.mGoodsList.Props is nil, so return empty")
        return
    end
    for _, item in pairs(self.mGoodsList.Props) do
        local tempModel = GoodsModel.items[item.GoodsModelId]
        if tempModel and tempModel.typeID == resourcetypeSub then
            table.insert(ret, clone(item))
        end
    end
    if table.maxn(ret) > 0 then
        return ret
    end
end

--- 根据模型Id获取某种物品
--[[
-- 参数
    modelId: 物品的模型Id
-- 返回值，返回对应物品列表，每个记录为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:getGoodsItemByModelId(modelId)
    require("Config.GoodsModel")
    if not self.mGoodsList or not modelId then
        print("NetworkResData:getGoodsItemByModelId self.mGoodsList is nil, so return empty")
        return {}
    end
    modelId = tonumber(modelId) or modelId
    local tempModel
    if type(modelId) == "number" and ResourceSubIsCharge(math.floor(modelId / 10000)) then
        tempModel = GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[modelId]
    else
        tempModel = GoodsModel.items[modelId]
    end
    if not tempModel then
        print("NetworkResData:getGoodsItemByModelId not found modelItem, so return empty", modelId)
        return {}
    end

    local ret = {}
    if tempModel.typeID == ResourcetypeSub.eHeroDebris then -- 学员碎片
        for index, item in pairs(self.mGoodsList.HeroDebris or {}) do
            if tonumber(item.GoodsModelId) == modelId then
                table.insert(ret, clone(item))
            end
        end
    elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then -- 装备碎片
        for index, item in pairs(self.mGoodsList.EquipmentDebris or {}) do
            if tonumber(item.GoodsModelId) == modelId then
                table.insert(ret, clone(item))
            end
        end 
    elseif tempModel.typeID == ResourcetypeSub.ePetDebris then -- 宠物碎片
        for index, item in pairs(self.mGoodsList.PetDebris or {}) do
            if tonumber(item.GoodsModelId) == modelId then
                table.insert(ret, clone(item))
            end
        end
    else -- 道具
        for index, item in pairs(self.mGoodsList.Props or {}) do
            if tonumber(item.GoodsModelId) == modelId then
                table.insert(ret, clone(item))
            end
        end
    end
    return ret
end

--- 根据模型Id获取某种物品的数量
--[[
-- 参数
    modelId: 物品的模型Id
-- 返回值，返回对应物品的总数
 ]]
function NetworkResData:getGoodsCountByModelId(modelId)
    if not self.mGoodsList or not modelId then
        return 0
    end
    require("Config.GoodsModel")
    modelId = tonumber(modelId) or modelId
    local tempModel
    if type(modelId) == "number" and ResourceSubIsCharge(math.floor(modelId / 10000)) then
        tempModel = GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[modelId]
    else
        tempModel = GoodsModel.items[modelId]
    end
    if not tempModel then
        return 0
    end
    local bucket
    if tempModel.typeID == ResourcetypeSub.eHeroDebris then
        bucket = self.mGoodsList.HeroDebris
    elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then
        bucket = self.mGoodsList.EquipmentDebris
    elseif tempModel.typeID == ResourcetypeSub.ePetDebris then
        bucket = self.mGoodsList.PetDebris
    else
        bucket = self.mGoodsList.Props
    end
    local count = 0
    for _, item in pairs(bucket or {}) do
        if tonumber(item.GoodsModelId) == modelId then
            count = count + (tonumber(item.Num) or 0)
        end
    end
    return count
end

--- 道具列表中添加一条记录
--[[
-- 参数
    goodsItem: 需要添加的数据，数据内容为
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
    oldNum: 该纪录原来的数量
--]]
function NetworkResData:insertGoodsItem(goodsItem, oldNum)
    if not goodsItem then
        return
    end
    local numVal = tonumber(goodsItem.Num)
    if numVal ~= nil and numVal <= 0 then
        return
    end

    local modelIdNum = tonumber(goodsItem.GoodsModelId)
    if not modelIdNum then
        return
    end
    goodsItem.GoodsModelId = modelIdNum
    local tempModel

    if ResourceSubIsCharge(math.floor(modelIdNum / 10000)) then
        tempModel = GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[modelIdNum]
    else
        tempModel = GoodsModel.items[modelIdNum]
    end
    if not tempModel then -- 物品模型表中没有找到对应的模型记录
        return
    end
    self.mGoodsList = self.mGoodsList or {}
    if tempModel.typeID == ResourcetypeSub.eHeroDebris then -- 学员碎片
        self.mGoodsList.HeroDebris = self.mGoodsList.HeroDebris or {}
        modifyTableItem(self.mGoodsList.HeroDebris, goodsItem, true)
    elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then -- 装备碎片
        self.mGoodsList.EquipmentDebris = self.mGoodsList.EquipmentDebris or {}
        modifyTableItem(self.mGoodsList.EquipmentDebris, goodsItem, true)
    elseif tempModel.typeID == ResourcetypeSub.ePetDebris then -- 宠物碎片
        self.mGoodsList.PetDebris = self.mGoodsList.PetDebris or {}
        modifyTableItem(self.mGoodsList.PetDebris, goodsItem, true)
    else  -- 其他的都归为道具
        self.mGoodsList.Props = self.mGoodsList.Props or {}
        modifyTableItem(self.mGoodsList.Props, goodsItem, true)

        -- 同时把实例Id存入新得到的Id列表中
        local showNewGoodsModelId = {
            [16020001] = true, -- 黄金宝匣
            [16020002] = true, -- 黄金钥匙
            [16020003] = true, -- 白银宝匣
            [16020004] = true, -- 白银钥匙
            [16020005] = true, -- 青铜宝匣
            [16020006] = true, -- 青铜钥匙
            [16020009] = true, -- 蓝妖笺碎片包
            [16020010] = true, -- 蓝御驾碎片包
            [16020011] = true, -- 紫妖笺碎片包
            [16020012] = true, -- 紫御驾碎片包
            [16020013] = true, -- 橙色人物随机包
            [16020014] = true, -- 橙色宝物碎片包
            [16020015] = true, -- 高级橙色人物随机包
            [16020016] = true, -- 橙色宝物随机包
            [16020007] = true, -- 紫宝物碎片包
            [16020008] = true, -- 随机橙色人物碎片包
            [16020025] = true, -- 中级妖灵石
            [16020026] = true, -- 高级妖灵石
            [16020027] = true, -- 极品妖灵石
            [16020021] = true, -- 紫色装备石
            [16020022] = true, -- 橙色装备石
            [16020023] = true, -- 粉色装备石
            [16020024] = true, -- 红色装备石
        }
        oldNum = oldNum or 0
        if showNewGoodsModelId[goodsItem.GoodsModelId] and goodsItem.Num > oldNum then
            self.mNewGoodsIdList = self.mNewGoodsIdList or {}
            table.insert(self.mNewGoodsIdList, goodsItem.Id)
        end
    end
end

--- 修改道具列表中的一条记录
--[[
-- 参数
    goodsItem: 修改后的数据，数据内容为
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyGoodsItem(goodsItem)
    if (not self.mGoodsList or not goodsItem) then
        return false
    end
    local modelIdNum = tonumber(goodsItem.GoodsModelId)
    if not modelIdNum then
        return false
    end
    local tempModel
    if ResourceSubIsCharge(math.floor(modelIdNum / 10000)) then
        tempModel = GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[modelIdNum]
    else
        tempModel = GoodsModel.items[modelIdNum]
    end
    if not tempModel then -- 物品模型表中没有找到对应的模型记录
        return false
    end

    if tempModel.typeID == ResourcetypeSub.eHeroDebris then -- 学员碎片
        if not self.mGoodsList.HeroDebris then
            return false
        end
        return modifyTableItem(self.mGoodsList.HeroDebris, goodsItem)
    elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then -- 装备碎片
        if not self.mGoodsList.EquipmentDebris then
            return false
        end
        return modifyTableItem(self.mGoodsList.EquipmentDebris, goodsItem)
    elseif tempModel.typeID == ResourcetypeSub.ePetDebris then -- 宠物碎片
        if not self.mGoodsList.PetDebris then
            return false
        end
        return modifyTableItem(self.mGoodsList.PetDebris, goodsItem)
    else  -- 其他的都归为道具
        if not self.mGoodsList.Props then
            return false
        end
        return modifyTableItem(self.mGoodsList.Props, goodsItem)
    end
end

--- 根据实例Id删除道具列表中的一批记录
--[[
-- 参数
    needDelList: 需要删除的宝物记录列表，其中每条数据的类容为，除了Id 和 GoodsModelId，其他字段为可选
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
--]]
function NetworkResData:deleteGoodsItems(needDelList)
    if not needDelList or not self.mGoodsList then
        return
    end
    for index, item in pairs(needDelList) do
        local tempModel

        if ResourceSubIsCharge(math.floor(item.GoodsModelId / 10000)) then
            tempModel = GoodsDjqModel.items[item.GoodsModelId]
        else
            tempModel = GoodsModel.items[item.GoodsModelId]
        end

        if tempModel then
            local tempList = nil
            if tempModel.typeID == ResourcetypeSub.eHeroDebris then
                tempList = self.mGoodsList.HeroDebris
            elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then
                tempList = self.mGoodsList.EquipmentDebris
            elseif tempModel.typeID == ResourcetypeSub.ePetDebris then
                tempList = self.mGoodsList.PetDebris
            else
                tempList = self.mGoodsList.Props
            end
            -- 找到了对应数据列表
            if tempList then
                for srcIndex = #tempList, 1, -1 do
                    local srcItem = tempList[srcIndex]
                    if srcItem and item.Id == srcItem.Id then
                        table.remove(tempList, srcIndex)
                        invalidateTableIdIndex(tempList)
                        if item.Id ~= nil then self:clearGoodsId(item.Id) end
                        break
                    end
                end
            end
        end
    end
end

--- 更具模型Id删除道具列表中的数据
--[[
-- 参数
    modelId: 道具模型Id
-- 返回值
    被删除的数据列表，其中每条数据为：
    {
        Id:实体Id
        GoodsModelId:道具模型Id
        Num:数量
        Crdate:最近获得时间
        LastTime:有效持续时间(小时)
        BeginTime:有效起始时间
        EndTime:有效结束时间
    }
 ]]
function NetworkResData:deleteGoodsByModelId(modelId)
    if not modelId or not self.mGoodsList then
        return {}
    end
    if type(modelId) ~= "number" then
        modelId = tonumber(modelId)
    end
    if not modelId then
        return {}
    end
    local tempModel
    if ResourceSubIsCharge(math.floor(modelId / 10000)) then
        tempModel = GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[modelId]
    else
        tempModel = GoodsModel.items[modelId]
    end
    if not tempModel then
        return {}
    end
    local tempList = nil
    if tempModel.typeID == ResourcetypeSub.eHeroDebris then
        tempList = self.mGoodsList.HeroDebris
    elseif tempModel.typeID == ResourcetypeSub.eEquipmentDebris then
        tempList = self.mGoodsList.EquipmentDebris
    elseif tempModel.typeID == ResourcetypeSub.ePetDebris then
        tempList = self.mGoodsList.PetDebris
    else
        tempList = self.mGoodsList.Props
    end
    if not tempList then
        return {}
    end
    --
    local ret = {}
    local removedMain = false
    for index = #tempList, 1, -1 do
        if tonumber(tempList[index].GoodsModelId) == modelId then
            table.insert(ret, clone(tempList[index]))
            table.remove(tempList, index)
            removedMain = true
        end
    end
    if removedMain then
        invalidateTableIdIndex(tempList)
    end
    -- Also purge any stray misplaced copy in Props if this is a debris item
    if tempList ~= self.mGoodsList.Props and self.mGoodsList.Props then
        local removedProps = false
        for index = #self.mGoodsList.Props, 1, -1 do
            if tonumber(self.mGoodsList.Props[index].GoodsModelId) == modelId then
                table.insert(ret, clone(self.mGoodsList.Props[index]))
                table.remove(self.mGoodsList.Props, index)
                removedProps = true
            end
        end
        if removedProps then
            invalidateTableIdIndex(self.mGoodsList.Props)
        end
    end
    return ret
end

--- ================= 宝物碎片缓存数据相关接口 =======================
--- 更新宝物碎片列表
--[[
-- debrisList的数据格式为：
    {
        {
            Id:实体ID
            TreasureDebrisModelId: 宝物碎片模型Id
            Num: 数量
        }
        ...
    }
-- 缓存中把兵书和战马分段存储，存储格式为：
    {
        BookDebris = {
            {
                Id:实体ID
                TreasureDebrisModelId: 宝物碎片模型Id
                Num: 数量
            }
            ...
        },
        HorseDebris = {
            {
                Id:实体ID
                TreasureDebrisModelId: 宝物碎片模型Id
                Num: 数量
            }
            ...
        }
    }
 ]]
function NetworkResData:updateTreasureDebrisInfo(debrisList)
    if not debrisList then
        return
    end
    self.mTreasureDebrisInfo = {}
    self.mTreasureDebrisInfo.BookDebris = {}
    self.mTreasureDebrisInfo.HorseDebris = {}
    for index, item in pairs(debrisList) do
        local tempModel = TreasureDebrisModel.items[item.TreasureDebrisModelId]
        if tempModel then
            if tempModel.typeID == ResourcetypeSub.eBookDebris then
                modifyTableItem(self.mTreasureDebrisInfo.BookDebris, item, true)
            elseif tempModel.typeID == ResourcetypeSub.eHorseDebris then
                modifyTableItem(self.mTreasureDebrisInfo.HorseDebris, item, true)
            end
        end
    end

    if self:haveRedDotTreasureDebris() then  -- 如果有紫色即以上宝物碎片，需要客服端设置显示夺宝的小红点
        self:setRedDotInfo({[tostring(ModuleSub.eChallengeGrab)] = 1})
    end
end

--- 获取宝物碎片列表
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的宝物碎片列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
    resourcetypeSub：资源子类型（兵书碎片、战马碎片），枚举定义在“Enums.lua”的“ResourcetypeSub”中
-- 返回值：
-- 如果传入了资源自类型或needIndex为true，返回的格式如下：
     {
        {
            Id:实体ID
            TreasureDebrisModelId: 宝物碎片模型Id
            Num: 数量
        }
        ...
    }
-- 如果没有传入子类型并且needIndex为false时，返回值格式如下
   {
        BookDebris = {
            {
                Id:实体ID
                TreasureDebrisModelId: 宝物碎片模型Id
                Num: 数量
            }
            ...
        },
        HorseDebris = {
            {
                Id:实体ID
                TreasureDebrisModelId: 宝物碎片模型Id
                Num: 数量
            }
            ...
        }
   }
 ]]
function NetworkResData:getTreasureDebrisInfo(needClone, needIndex, resourcetypeSub)
    if not self.mTreasureDebrisInfo then
        return {}
    end
    local tempList = nil
    if resourcetypeSub then
        if resourcetypeSub == ResourcetypeSub.eBookDebris then
            tempList = self.mTreasureDebrisInfo.BookDebris
        elseif resourcetypeSub == ResourcetypeSub.eHorseDebris then
            tempList = self.mTreasureDebrisInfo.HorseDebris
        end
    else    -- 直接返回所有碎片数据
        tempList = self.mTreasureDebrisInfo
    end
    if not tempList then  -- 没有找到对应的数据，所以返回nil
        return {}
    end
    -- 找到了对应的数据，更具调用者的需求返回数据列表
    if (not needClone) then
        return tempList
    end
    if (not needIndex) then
        return clone(tempList)
    end
    -- 返回值可以通过实例id索引
    local ret = {}
    if resourcetypeSub then
        for index, item in pairs(tempList) do
            ret[item.Id] = clone(item)
        end
    else
        for index, item in pairs(tempList.BookDebris) do
            ret[item.Id] = clone(item)
        end
        for index, item in pairs(tempList.HorseDebris) do
            ret[item.Id] = clone(item)
        end
    end
    return ret
end

--- 根据模型Id获取宝物碎片记录
--[[
-- 参数：
    modelId: 宝物碎片模型Id
    needClone: 是否需要克隆
-- 返回值：
    {
        {
            Id:实体ID
            TreasureDebrisModelId: 宝物碎片模型Id
            Num: 数量
        }
        ...
    }
 ]]
function NetworkResData:getTreasureDebrisByModelId(modelId, needClone)
    if not modelId or not self.mTreasureDebrisInfo then
        return {}
    end
    if type(modelId) ~= "number" then
        modelId = tonumber(modelId)
    end
    local tempModel = TreasureDebrisModel.items[modelId]
    if not tempModel then
        return {}
    end
    local tempList = nil
    if tempModel.typeID == ResourcetypeSub.eBookDebris then
        tempList = self.mTreasureDebrisInfo.BookDebris
    elseif tempModel.typeID == ResourcetypeSub.eHorseDebris then
        tempList = self.mTreasureDebrisInfo.HorseDebris
    end
    if not tempList then
        return {}
    end
    --
    local ret = {}
    for index = #tempList, 1, -1 do
        if tempList[index].TreasureDebrisModelId == modelId then
            table.insert(ret, (needClone ~= false) and clone(tempList[index]) or tempList[index])
        end
    end
    return ret
end

--- 根据模型Id获取宝物碎片的数量
function NetworkResData:getTreasureDebrisCountByModelId(modelId)
    local tempList = self:getTreasureDebrisByModelId(modelId, false)
    local total = 0
    for _, item in ipairs(tempList or {}) do
        total = total + (tonumber(item.Num) or 1)
    end
    return total
end

--- 宝物碎片列表中添加一条记录
--[[
-- 参数
    treasureDebris: 需要添加的数据，数据内容为
    {
        Id:实体ID
        TreasureDebrisModelId: 宝物碎片模型Id
        Num: 数量
    }
    oldNum: 该纪录原来的数量
 ]]
function NetworkResData:insertTreasureDebrisItem(treasureDebris, oldNum)
    if not treasureDebris then
        return
    end
    local tempModel = TreasureDebrisModel.items[treasureDebris.TreasureDebrisModelId]
    if not tempModel then -- 物品模型表中没有找到对应的模型记录
        return
    end
    self.mTreasureDebrisInfo = self.mTreasureDebrisInfo or {}
    if tempModel.typeID == ResourcetypeSub.eBookDebris then -- 兵书碎片
        self.mTreasureDebrisInfo.BookDebris = self.mTreasureDebrisInfo.BookDebris or {}
        table.insert(self.mTreasureDebrisInfo.BookDebris, treasureDebris)
    elseif tempModel.typeID == ResourcetypeSub.eHorseDebris then -- 战马碎片
        self.mTreasureDebrisInfo.HorseDebris = self.mTreasureDebrisInfo.HorseDebris or {}
        table.insert(self.mTreasureDebrisInfo.HorseDebris, treasureDebris)
    end

    -- 如果获得了紫色及以上的宝物碎片，需要提示玩家小红点
    local treasureModel = TreasureModel.items[tempModel.treasureModelID]
    if treasureModel and treasureModel.maxLV > 0 and getColorLvByQuality(tempModel.quality) > 3 then -- 紫色即以上需要判断，但经验宝物除外
        oldNum = oldNum or 0
        if oldNum < (tonumber(treasureDebris.Num) or 0) then
            self:setRedDotInfo({[tostring(ModuleSub.eChallengeGrab)] = 1})
        end
    end
end

--- 根据模型Id删除宝物碎片列表中的数据
--[[
-- 参数
    modelId: 宝物碎片模型Id
-- 返回值
    被删除的数据列表，其中每条数据为：
    {
        Id:实体ID
        TreasureDebrisModelId: 宝物碎片模型Id
        Num: 数量
    }
 ]]
function NetworkResData:deleteTreasureDebrisByModelId(modelId)
    if not modelId or not self.mTreasureDebrisInfo then
        return {}
    end
    if type(modelId) ~= "number" then
        modelId = tonumber(modelId)
    end
    local tempModel = TreasureDebrisModel.items[modelId]
    if not tempModel then
        return {}
    end
    local tempList = nil
    if tempModel.typeID == ResourcetypeSub.eBookDebris then
        tempList = self.mTreasureDebrisInfo.BookDebris
    elseif tempModel.typeID == ResourcetypeSub.eHorseDebris then
        tempList = self.mTreasureDebrisInfo.HorseDebris
    end
    if not tempList then
        return {}
    end
    --
    local ret = {}
    for index = #tempList, 1, -1 do
        if tempList[index].TreasureDebrisModelId == modelId then
            table.insert(ret, clone(tempList[index]))
            table.remove(tempList, index)
        end
    end
    return ret
end

-- 获取是否有需要提示小红点的宝物碎片
function NetworkResData:haveRedDotTreasureDebris(returnModelId)
    local ret, retModelId, retModelColor = false, nil, 0
    if self.mTreasureDebrisInfo then
        for _, debris in ipairs({self.mTreasureDebrisInfo.BookDebris or {}, self.mTreasureDebrisInfo.HorseDebris or {}}) do
            for _, item in pairs(debris) do
                local tempModel = TreasureDebrisModel.items[item.TreasureDebrisModelId]
                local tempColorLv = tempModel and getColorLvByQuality(tempModel.quality) or 0
                local treasureModel = TreasureModel.items[tempModel and tempModel.treasureModelID or 0]
                if treasureModel and treasureModel.maxLV > 0 and tempColorLv > 3 then
                    ret = true
                    if not returnModelId then
                        break
                    end
                    if tempColorLv > retModelColor then
                        retModelColor, retModelId = tempColorLv, tempModel.treasureModelID
                    end
                end
            end
            if ret and not returnModelId then
                break
            end
        end
    end

    return ret, retModelId
end


--- ================= 背包缓存数据相关接口 =======================
--- 更新背包信息缓存数据
--[[
-- bagInfo 的数据格式为：
   {
        {
            BagModelId = 1001, -- 背包类型ID
            Size = 100,      -- 背包大小
            ExpandNum = 100, -- 背包扩展次数
        },
        ...
   }
 ]]
function NetworkResData:updateAllBagInfo(bagInfo)
    if not bagInfo then
        return
    end
    self.mBagInfo = self.mBagInfo or {}
    for index, item in pairs(bagInfo) do
        if type(item) == "table" and item.BagModelId ~= nil then
            self.mBagInfo[item.BagModelId] = clone(item)
        end
    end
end

--- 获取全部背包信息
--[[
-- 返回值为一个数组，数据格式为：
    {
        背包类型ID ＝ {
            BagModelId = 1001,  -- 背包类型ID
            Size = 100,         -- 背包大小
            ExpandNum = 100,    -- 背包扩展次数
        },
        ...
    }
 ]]
function NetworkResData:getAllBagInfo()
    if not self.mBagInfo then
        return nil
    end
    return clone(self.mBagInfo)
end

--- 获取某一种背包的信息
--[[
-- 参数
    bagModelId: 背包类型模型Id
-- 返回值
    {
        BagModelId = 1001,  -- 背包类型ID
        Size = 100,         -- 背包大小
        ExpandNum = 100,    -- 背包扩展次数
    },
 ]]
function NetworkResData:getBagInfo(bagModelId)
    if bagModelId and self.mBagInfo and self.mBagInfo[bagModelId] then
        return clone(self.mBagInfo[bagModelId])
    end
    return nil
end

--- 修改某种背包的背包信息
--[[
-- 参数
    bagInfo: 修改后的背包信息，其数据格式为
    {
        BagModelId = 1001,  -- 背包类型ID
        Size = 100,         -- 背包大小
        ExpandNum = 100,    -- 背包扩展次数
    },
 ]]
function NetworkResData:modifyBagInfo(bagInfo)
    if not bagInfo or not bagInfo.BagModelId then
        print("NetworkResData:modifyBagInfo bagInfo or BagModelId is nil, so return")
        return
    end
    if not self.mBagInfo then
        self.mBagInfo = {}
    end
    self.mBagInfo[bagInfo.BagModelId] = clone(bagInfo)
end

--- ================= 阵容缓存数据相关接口 =======================
--- 更新整容信息的缓存数据

-- 刷新上阵物品信息，主要用于优化数据查找
function NetworkResData:refreshInFormationData()
    self.mInFormationData = {
        slotHeros = {},  -- 卡槽人物信息
        mateHeros = {},  -- 小伙伴人物信息
        slotEquips = {}, -- 上阵装备信息
        slotTreasures = {}, -- 上阵宝物信息
        slotNewWraith = {}, -- 上阵新妖灵信息
        slotGem = {}, -- 上阵宝石信息
        slotPet = {},  --上阵宠物信息
        slotWarfarespirit = {}, -- 上阵战灵信息
        slotZhenJue = {},       -- 上阵阵决信息
        heroModels = {}, -- 上阵人物的模型Id列表，包含小伙伴 {modelId = ture}
        equipModels = {}, -- 上阵装备模型Id列表，包含宝物
        newWraithModels = {}, -- 上阵新妖灵模型Id

        goodEquip = {}, -- 可以激活神器效果的装备数量（紫色及以上的装备），
    }
    if not self.mFormationInfo then
        return
    end

    local equipTypeNameList = {"Weapon", "Helmet", "Clothes", "Necklace", "Book", "Horse" }
    local slotHeros, mateHeros = self.mInFormationData.slotHeros, self.mInFormationData.mateHeros
    local slotEquips, slotTreasure = self.mInFormationData.slotEquips, self.mInFormationData.slotTreasures
    local slotNewWraith, newWraithModels = self.mInFormationData.slotNewWraith, self.mInFormationData.newWraithModels
    local slotGem = self.mInFormationData.slotGem
    local slotPet = self.mInFormationData.slotPet
    local slotZhenJue = self.mInFormationData.slotZhenJue
    local heroModels, equipModels = self.mInFormationData.heroModels, self.mInFormationData.equipModels
    local goodEquip = self.mInFormationData.goodEquip
    local slotWarfarespirit = self.mInFormationData.slotWarfarespirit
    for slotIdx, slotInfo in pairs(self.mFormationInfo.SlotInfos or {}) do
        goodEquip.openSlotCount = (goodEquip.openSlotCount or 0) + 1
        if IdIsValid(slotInfo.HeroId) then
            -- 统计上阵卡槽人物信息
            slotHeros.count = (slotHeros.count or 0) + 1
            slotHeros[slotInfo.HeroId] = {Id = slotInfo.HeroId, HeroModelId = slotInfo.HeroModelId, slotId = slotIdx}
            heroModels[slotInfo.HeroModelId] = true

            -- 统计上阵装备信息
            for _, typeName in pairs(equipTypeNameList) do
                local tempEquip = slotInfo[typeName]
                if tempEquip and IdIsValid(tempEquip.Id) then
                    if tempEquip.EquipModelId then
                        slotEquips.count = (slotEquips.count or 0) + 1
                        slotEquips[tempEquip.Id] = {Id = tempEquip.Id, EquipModelId = tempEquip.EquipModelId, slotId = slotIdx}
                        equipModels[tempEquip.EquipModelId] = true

                        local tempModel = EquipModel.items[tempEquip.EquipModelId]
                        if tempModel and tempModel.colorLV > 3 then -- 紫色及以上
                            goodEquip[typeName] = (goodEquip[typeName] or 0) + 1
                        end
                    else
                        slotTreasure.count = (slotTreasure.count or 0) + 1
                        slotTreasure[tempEquip.Id] = {Id = tempEquip.Id, EquipModelId = tempEquip.TreasureModelId, slotId = slotIdx}
                        equipModels[tempEquip.TreasureModelId] = true
                    end
                end
            end

            -- 统计上阵新妖灵信息
            for _, newWraith in pairs(slotInfo.NewWraith or {}) do
                if type(newWraith) == "table" and IdIsValid(newWraith.Id) then
                    slotNewWraith.count = (slotNewWraith.count or 0) + 1
                    slotNewWraith[newWraith.Id] = {Id = newWraith.Id, EquipModelId = newWraith.NewWraithModelId, slotId = slotIdx}
                    newWraithModels[newWraith.NewWraithModelId] = true
                end
            end

            -- 统计上阵宝石信息
            for _, gem in pairs(slotInfo.Gem or {}) do
                if type(gem) == "table" and IdIsValid(gem.Id) then
                    slotGem.count = (slotGem.count or 0) + 1
                    slotGem[gem.Id] = {Id = gem.Id, ModelId = gem.ModelId, slotId = slotIdx}
                end
            end
            --统计上阵宠物信息
            local petEntityId = type(slotInfo.Pet) == "table" and (slotInfo.Pet.Id or "") or (slotInfo.Pet or "")
            slotPet[slotIdx] = {Id = petEntityId, slotId = slotIdx, HeroId = slotInfo.HeroId }

            --统计上阵战灵信息
            for _, warfarespirit in pairs(slotInfo.Warfarespirit or {}) do
                if type(warfarespirit) == "table" and IdIsValid(warfarespirit.Id) then
                    slotWarfarespirit.count = (slotWarfarespirit.count or 0) + 1
                    slotWarfarespirit[warfarespirit.Id] = {Id = warfarespirit.Id, ModelId = warfarespirit.ModelId, slotId = slotIdx}
                end
            end

            for _, v in pairs(slotInfo.Zhenjue or {}) do
                if type(v) == "table" and IdIsValid(v.Id) then
                    slotZhenJue.count = (slotZhenJue.count or 0) + 1
                    slotZhenJue[v.Id] = {Id = v.Id, ModelId = v.ModelId, slotId = slotIdx}
                end
            end
        end
    end

    -- 统计小伙伴信息
    for index, mateInfo in pairs(self.mFormationInfo.MateInfos or {}) do
        if IdIsValid(mateInfo.HeroId) then
            mateHeros.count = ( mateHeros.count or 0) + 1
            mateHeros[mateInfo.HeroId] = {Id = mateInfo.HeroId, HeroModelId = mateInfo.HeroModelId, slotId = index}
            heroModels[mateInfo.HeroModelId] = true
        end
    end
end

--[[
-- 参数：
    slotInfo：卡槽信息
    mateInfo: 小伙伴信息
    embattleInfo: 布阵信息
 ]]
function NetworkResData:updateFormationInfo(slotInfo, mateInfo, embattleInfo)
    self:initFormationInfo()
    if (slotInfo) then -- 卡槽信息，卡槽信息中包含学员、装备和宝物信息
        for index, item in pairs(slotInfo) do
            if (item.SlotId) then
                self.mFormationInfo.SlotInfos[item.SlotId] = item
            else
                self.mFormationInfo.SlotInfos[index] = item
            end

            for index, gem in pairs(item.Gem or {}) do
                if IdIsValid(gem.Id) then
                    require("Config.GemModel")
                    local gemMid = tonumber(gem.ModelId or gem.GemModelId)
                    if gemMid then gem.ModelId = gemMid end
                    local tempModel = gemMid and GemModel.items[gemMid]
                    if tempModel then
                        gem.Lv = tempModel.LV
                        gem.Limit = tempModel.limit
                        gem.GemType = tempModel.gemType
                    end
                end
            end
        end
    end
    -- 小伙伴信息
    if mateInfo then
        for index, item in pairs(mateInfo) do
            if (item.SlotId) then
                self.mFormationInfo.MateInfos[item.SlotId] = item
            else
                self.mFormationInfo.MateInfos[index] = item
            end
        end
    end
    -- 布阵信息
    self.mFormationInfo.embattle = embattleInfo or self.mFormationInfo.embattle

    self:refreshInFormationData()
end

-- 初始化阵容数据
function NetworkResData:initFormationInfo()
    if (not self.mFormationInfo) then
        self.mFormationInfo = {}
        self.mFormationInfo.mateCount = MAX_MATE_SLOT_COUNT -- 小伙伴的最大数
        self.mFormationInfo.slotCount = MAX_HERO_SLOT_COUNT -- 卡槽的总数(包括可以战斗的学员个数和小伙伴入口位置)
        self.mFormationInfo.SlotInfos = {} -- 卡槽信息，卡槽信息中包含学员、装备和宝物信息
        self.mFormationInfo.MateInfos = {} -- 小伙伴信息
        self.mFormationInfo.embattle = {} -- 布阵信息
    end
end

--- 更新整容中的小伙伴数据
--[[
-- 参数
    mateSlotId: 需要更新的小伙伴卡槽Id
    mateInfo: 更新后的信息
 ]]
function NetworkResData:updateMateSlotInfo(mateInfo, mateSlotId)
    if (not mateSlotId or mateSlotId < 1) then
        return
    end
    self:initFormationInfo()
    self.mFormationInfo.MateInfos[mateSlotId] = clone(mateInfo)

    self:refreshInFormationData()
end

--- 更新整容中上阵卡槽的基本属性和其他属性信息
--[[
-- 参数
    slotInfos 的数据为
    [
        {
            HeroId:实体Id,
            HeroModelId:玩家模型id,
            SlotId:卡槽id,
            Property:{
                HP:生命,
                AP:攻击,
                DEF:防御,
                SPD:速度,
                RP:怒气,
                HIT:命中,
                DOD:闪避,
                CRI:暴击,
                TEN:韧性,
                BLO:格挡,
                BOG:破击,
                CRId:必杀,
                TEND:守护,
                APR:攻击加成%,
                HPR:生命加成%,
                DEFR:防御加成%,
                CP:治疗值,
                BCP:被治疗值,
                CPR:治疗率%,
                BCPR:被治疗率%,
                DAMADD:伤害加成,
                DAMCUT:伤害减免,
                DAMADDR:伤害加成%,
                DAMCUTR:伤害减免%,
                RADAMADDR:魏国阵营伤害加成%,
                RADAMCUTR:魏国阵营伤害减免%,
                RBDAMADDR:蜀国阵营伤害加成%,
                RBDAMCUTR:蜀国阵营伤害减免%,
                RCDAMADDR:吴国阵营伤害加成%,
                RCDAMCUTR:吴国阵营伤害减免%,
                RDDAMADDR:群雄阵营伤害加成%,
                RDDAMCUTR:群雄正营伤害减免%
            },
            Weapon:武器实体
            {
                  Id =装备id,
                  EquipModelId =装备模型id,
                  Lv =装备等级
            },
            Helmet:头部实体
            {
                  Id =装备id,
                  EquipModelId =装备模型id,
                  Lv =装备等级
            },
            Clothes:衣服实体
            {
                  Id =装备id,
                  EquipModelId =装备模型id,
                  Lv =装备等级
            },
            Necklace:项链实体
            {
                  Id =装备id,
                  EquipModelId =装备模型id,
                  Lv =装备等级
            },
            Book:兵书实体
            {
                  Id =宝物id,
                  TreasureModelId =宝物模型id,
                  Lv =宝物等级
            },
            Horse:战马实体
            {
                  Id =宝物id,
                  TreasureModelId =宝物模型id,
                  Lv =宝物等级
            }
        },
        ...
    ]

 ]]
function NetworkResData:updateSlotInfo(slotInfos)
    self:initFormationInfo()
    for _, slotItem in pairs(slotInfos or {}) do
        if slotItem.SlotId then
            if not IdIsValid(slotItem.HeroId) and slotItem.Hero and IdIsValid(slotItem.Hero.Id) then
                slotItem.HeroId = slotItem.Hero.Id
            end
            self.mFormationInfo.SlotInfos[slotItem.SlotId] = slotItem

            if slotItem.SlotId == 1 then -- 修改主角的模型Id
                self:modifyMainHeroModelId(slotItem.HeroModelId)
            end

            for index, gem in pairs(slotItem.Gem or {}) do
                if IdIsValid(gem.Id) then
                    require("Config.GemModel")
                    local gemMid = tonumber(gem.ModelId or gem.GemModelId)
                    if gemMid then gem.ModelId = gemMid end
                    local tempModel = gemMid and GemModel.items[gemMid]
                    if tempModel then
                        gem.Lv = tempModel.LV
                        gem.Limit = tempModel.limit
                        gem.GemType = tempModel.gemType
                    end
                end
            end
        end
    end
    self:refreshInFormationData()

    -- 设置该卡槽的最优装备列表和宝物列表为未准备好状态
    CalcPrefData:setPreferableEquipNotReady()
    CalcPrefData:setPreferableTreasureNotReady()
    -- 标记用于某卡槽进阶的空闲装备信息为未准备好状态
    CalcPrefData:setSlotEquipStepUseNotReady()

    -- 设置卡槽是否有未上阵新妖灵未未准备好状态
    CalcPrefData:setPrefNewWraithNotReady()

    -- 重置卡槽人物是否可以突破的缓存数据为未准备好状态
    CalcPrefData:setSlotHeroStepNotReady()

    -- 设置宝石卡槽最优宝石为未准备好状态
    CalcPrefData:setPreferableGemNotReady()

    -- 重置战阵是否可激活,升级,突破的缓存数据为未准备好
    CalcPrefData:setSlotWarefareActivatNotReady()

    -- 重置阵决的最优上阵
    CalcPrefData:setZhenJueSlotNotReady()
    -- 重置
    CalcPrefData:setGodIndiaSmallSlotNotReady()
    CalcPrefData:setGodIndiaBigSlotNotReady()

    --更新已装备的神纹ID
    self:updateGodindiaSmallEquippedIds()
    --更新已装备的铭刻ID
    self:updateGodindiaBigEquippedIds()
end

--- 获取阵容信息
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
-- 返回值的信息为：
{
    slotInfo = {
        [1] = {
            SlotId: 卡槽Id
            HeroId:实体Id,
            HeroModelId:玩家模型id,
            Property: 卡槽属性信息
            {
                HP:生命,
                AP:攻击,
                DEF:防御,
                SPD:速度,
                RP:怒气,
                HIT:命中,
                DOD:闪避,
                CRI:暴击,
                TEN:韧性,
                BLO:格挡,
                BOG:破击,
                CRId:必杀,
                TEND:守护,
                APR:攻击加成%,
                HPR:生命加成%,
                DEFR:防御加成%,
                CP:治疗值,
                BCP:被治疗值,
                CPR:治疗率%,
                BCPR:被治疗率%,
                DAMADD:伤害加成,
                DAMCUT:伤害减免,
                DAMADDR:伤害加成%,
                DAMCUTR:伤害减免%,
                RADAMADDR:魏国阵营伤害加成%,
                RADAMCUTR:魏国阵营伤害减免%,
                RBDAMADDR:蜀国阵营伤害加成%,
                RBDAMCUTR:蜀国阵营伤害减免%,
                RCDAMADDR:吴国阵营伤害加成%,
                RCDAMCUTR:吴国阵营伤害减免%,
                RDDAMADDR:群雄阵营伤害加成%,
                RDDAMCUTR:群雄正营伤害减免%
            },
            Weapon:武器实体
            {
                Id =装备id,
                EquipModelId =装备模型id,
                Lv =装备等级
            },
            Helmet:头部实体
            {
                Id =装备id,
                EquipModelId =装备模型id,
                Lv =装备等级
            },
            Clothes:衣服实体
            {
                Id =装备id,
                EquipModelId =装备模型id,
                Lv =装备等级
            },
            Necklace:项链实体
            {
                Id =装备id,
                EquipModelId =装备模型id,
                Lv =装备等级
            },
            Book:兵书实体
            {
                Id =宝物id,
                TreasureModelId =宝物模型id,
                Lv =宝物等级
            },
            Horse:战马实体
            {
                Id =宝物id,
                TreasureModelId =宝物模型id,
                Lv =宝物等级
            }
        }
        ...
    }
    mate = { -- 小伙伴信息列表
        [1] = {   -- 小伙伴1
            HeroId:学员id,
            HeroModelId:学员模型id
        },
        ...
    }
    embattle = {   -- 布阵信息列表，每个记录的格式为：[站位Id] = 卡槽Id
        Formation1 = 2
        Formation2 = 0
        Formation3 = 1
        Formation4 = 0
        Formation5 = 0
    }
    mateCount = MAX_MATE_SLOT_COUNT -- 小伙伴的最大数
    slotCount = MAX_HERO_SLOT_COUNT -- 卡槽的总数(包括可以战斗的学员个数和小伙伴入口位置)
}
--]]
function NetworkResData:getFormationInfo(needClone)
    self:initFormationInfo()
    return needClone and clone(self.mFormationInfo) or self.mFormationInfo
end

--- 获取主角卡槽信息
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
-- 返回值：
     {
         SlotId: 卡槽Id
         HeroId:实体Id,
         HeroModelId:玩家模型id,
         Property: 卡槽属性信息
         {
             HP:生命,
             AP:攻击,
             DEF:防御,
             SPD:速度,
             RP:怒气,
             HIT:命中,
             DOD:闪避,
             CRI:暴击,
             TEN:韧性,
             BLO:格挡,
             BOG:破击,
             CRId:必杀,
             TEND:守护,
             APR:攻击加成%,
             HPR:生命加成%,
             DEFR:防御加成%,
             CP:治疗值,
             BCP:被治疗值,
             CPR:治疗率%,
             BCPR:被治疗率%,
             DAMADD:伤害加成,
             DAMCUT:伤害减免,
             DAMADDR:伤害加成%,
             DAMCUTR:伤害减免%,
             RADAMADDR:魏国阵营伤害加成%,
             RADAMCUTR:魏国阵营伤害减免%,
             RBDAMADDR:蜀国阵营伤害加成%,
             RBDAMCUTR:蜀国阵营伤害减免%,
             RCDAMADDR:吴国阵营伤害加成%,
             RCDAMCUTR:吴国阵营伤害减免%,
             RDDAMADDR:群雄阵营伤害加成%,
             RDDAMCUTR:群雄正营伤害减免%
         },
         Weapon:武器实体
         {
             Id =装备id,
             EquipModelId =装备模型id,
             Lv =装备等级
         },
         Helmet:头部实体
         {
             Id =装备id,
             EquipModelId =装备模型id,
             Lv =装备等级
         },
         Clothes:衣服实体
         {
             Id =装备id,
             EquipModelId =装备模型id,
             Lv =装备等级
         },
         Necklace:项链实体
         {
             Id =装备id,
             EquipModelId =装备模型id,
             Lv =装备等级
         },
         Book:兵书实体
         {
             Id =宝物id,
             TreasureModelId =宝物模型id,
             Lv =宝物等级
         },
         Horse:战马实体
         {
             Id =宝物id,
             TreasureModelId =宝物模型id,
             Lv =宝物等级
         }
     }
 ]]
function NetworkResData:getMainSlotInfo(needClone)
    self:initFormationInfo()
    local ret = self.mFormationInfo.SlotInfos[1]
    return needClone and clone(ret) or ret
end

---  获取阵容中学员的模型Id
--[[
-- 返回值
    {
        [HeroModelId] = HeroId
        ...
    }
--]]
function NetworkResData:getFormationHeroModel()
    return (self.mInFormationData and self.mInFormationData.heroModels) or {}
end

--- 获取某卡槽上阵的装备模型Id
--[[
-- 参数
    slotId：卡槽Id
-- 返回值
    {
        [equipModelId] = equipId
        ...
    }
--]]
function NetworkResData:getFormationEquipModel(slotId)
    local ret = {}
    local tempSlotId = (type(slotId) == "number") and slotId or tonumber(slotId)
    if (self.mFormationInfo.SlotInfos[tempSlotId]) then
        local slotInfo = self.mFormationInfo.SlotInfos[tempSlotId]
        if (slotInfo.Weapon and IdIsValid(slotInfo.Weapon.Id)) then
            ret[slotInfo.Weapon.EquipModelId] = slotInfo.Weapon.Id
        end
        if (slotInfo.Helmet and IdIsValid(slotInfo.Helmet.Id)) then
            ret[slotInfo.Helmet.EquipModelId] = slotInfo.Helmet.Id
        end
        if (slotInfo.Necklace and IdIsValid(slotInfo.Necklace.Id)) then
            ret[slotInfo.Necklace.EquipModelId] = slotInfo.Necklace.Id
        end
        if (slotInfo.Clothes and IdIsValid(slotInfo.Clothes.Id)) then
            ret[slotInfo.Clothes.EquipModelId] = slotInfo.Clothes.Id
        end
    end
    return ret
end

--- 获取某卡槽上阵的宝物模型Id
--[[
-- 参数
    slotId：卡槽Id
-- 返回值
    {
        [treasureModelId] = treasureId
        ...
    }
--]]
function NetworkResData:getFormationTreasureModel(slotId)
    local ret = {}
    local tempSlotId = (type(slotId) == "number") and slotId or tonumber(slotId)
    if (self.mFormationInfo.SlotInfos[tempSlotId]) then
        local slotInfo = self.mFormationInfo.SlotInfos[tempSlotId]
        if (slotInfo.Book and IdIsValid(slotInfo.Book.Id)) then
            ret[slotInfo.Book.TreasureModelId] = slotInfo.Book.Id
        end
        if (slotInfo.Horse and IdIsValid(slotInfo.Horse.Id)) then
            ret[slotInfo.Horse.TreasureModelId] = slotInfo.Horse.Id
        end
    end
    return ret
end

--- 判断学员是否已经上阵
--[[
-- 参数
    heroId: 学员实例Id
-- 返回值：
    第一个值，学员已上阵为True，否则为False；
    第二个值，学员已上阵,并且处于小伙伴卡槽True，否则为False；
    第三个值，如果学员已上阵，表示所在的卡槽Id，如果是上阵在小伙伴中，则是小伙伴的卡槽Id
 ]]
function NetworkResData:heroInFormation(heroId)
    if not self.mInFormationData then
        return false, false
    end
    local slotHero = self.mInFormationData.slotHeros and self.mInFormationData.slotHeros[heroId]
    if slotHero then
        return true, false, slotHero.slotId
    end
    local mateHero = self.mInFormationData.mateHeros and self.mInFormationData.mateHeros[heroId]
    if mateHero then
        return true, true, mateHero.slotId
    end

    return false, false
end

--- 判断装备是否已上阵
--[[
-- 参数：
    equipId: 装备实例Id
-- 返回值:
    第一个值，装备已上阵为true，否则为False
    第二个值，如果装备已上阵为上阵的卡槽Id，否则为nil
 ]]
function NetworkResData:equipInFormation(entity)
    if not self.mInFormationData then
        return false, nil
    end
    local tempEntityId = type(entity) == "table" and entity.Id or entity
    local ret = (self.mInFormationData.slotEquips and self.mInFormationData.slotEquips[tempEntityId])
        or (self.mInFormationData.slotTreasures and self.mInFormationData.slotTreasures[tempEntityId])
    if ret then
        return true, ret.slotId
    end
    return false, nil
end

--- 获取已上阵的装备列表
--[[
-- 参数
    equipType: 装备类型在enums.lua中有定义, 如果传入的值不是武器、头盔、衣服、项链、兵书、坐骑，那么表示需要获取所有上阵装备
-- 返回值
    列表中每个条目的数据为：
    [Id] = {
        slotId: 所在的卡槽Id
        Id: 装备实例Id
        modelId: 装备模型Id
    }
 ]]
function NetworkResData:getInFormationEquip(equipType)
    if not self.mFormationInfo or not self.mFormationInfo.SlotInfos then
        return {}
    end
    local typeList = {
        [ResourcetypeSub.eHelmet] = "Helmet",
        [ResourcetypeSub.eWeapon] = "Weapon",
        [ResourcetypeSub.eNecklace] = "Necklace",
        [ResourcetypeSub.eClothes] = "Clothes",
        [ResourcetypeSub.eBook] = "Book",
        [ResourcetypeSub.eHorse] = "Horse",
    }

    local ret = {}
    for index, slotinfo in ipairs(self.mFormationInfo.SlotInfos) do
        local function dealOneType(typeName)
            local object = slotinfo[typeName]
            if object and IdIsValid(object.Id) then
                ret[object.Id] = {
                    slotId = index,
                    Id = object.Id,
                    modelId = object.EquipModelId or object.TreasureModelId,
                }
            end
        end

        if equipType and typeList[equipType] then
            dealOneType(typeList[equipType])
        else
            for _, typeName in pairs(typeList) do
                dealOneType(typeName)
            end
        end
    end

    return ret
end

--- 判断装备列表中是否有未上阵的某类型装备
--[[
-- 参数
    equipType: 装备类型在enums.lua中有定义
-- 返回值: 返回 true表示有未上阵的某类型装备，false表示没有
 ]]
function NetworkResData:haveIdleEquip(equipType)
    local ret = false
    local tempList = self.mInFormationData.slotEquips
    for index, item in ipairs(self.mEquipList) do
        local tempModel = EquipModel.items[item.EquipModelId]
        if tempModel and tempModel.typeID == equipType then
            if not tempList[item.Id] then
                ret = true
                break
            end
        end
    end
    -- 如果在装备中没有空闲的，检查是否未宝物类型，并检查宝物列表
    if not ret then
        tempList = self.mInFormationData.slotTreasures
        for index, item in pairs(self.mTreasureList) do
            local tempModel = TreasureModel.items[item.TreasureModelId]
            if tempModel and tempModel.typeID == equipType and tempModel.maxLV > 0 then
                if not tempList[item.Id] then
                    ret = true
                    break
                end
            end
        end
    end

    return ret
end

--- 获取已上阵学员
--[[
-- 参数：
    onlyBattleHero：传入True只返回参加战斗的学员，传入False则返回包含小伙伴在内的上阵学员
-- 返回值
    第一个返回值：列表中每个条目的数据为：
    [Id] = {
        Id: 学员实例Id
        modelId:学员模型Id
    }
    第二个返回值：上阵学院的个数
 ]]
function NetworkResData:getInFormationHero(onlyBattleHero)
    local ret, count = {}, 0
    for key, item in pairs(self.mInFormationData.slotHeros) do
        if key ~= "count" then
            ret[item.Id] = item
            count = count + 1
        end
    end
    -- 判断是否需要包含小伙伴
    if not onlyBattleHero then
        for key, item in pairs(self.mInFormationData.mateHeros) do
            if key ~= "count" then
                ret[item.Id] = item
                count = count + 1
            end
        end
    end

    return ret, count
end

--- 获取上阵学员的数量
--[[
-- 参数：
    onlyBattleHero：传入True只返回参加战斗的学员，传入False则返回包含小伙伴在内的上阵学员
-- 返回值
    上阵学院的个数
 ]]
function NetworkResData:getInFormationHeroCount(onlyBattleHero)
    local ret = self.mInFormationData.slotHeros.count
    -- 判断是否需要包含小伙伴
    if (not onlyBattleHero) then
        ret = ret + self.mInFormationData.mateHeros.count
    end

    return ret
end

--- 判断阵容的卡槽是否满足某羁绊
--[[
-- 参数
    slotId: 卡槽Id
    prModelItem: 羁绊模型数据，PrModel列表中的记录
    isMateSlot: 是否为小伙伴卡槽
-- 返回值
    满足返回true，否则返回false
 ]]
function NetworkResData:slotHavePrMember(slotId, prModelItem, isMateSlot)
    if not prModelItem then
        return false
    end

    local equipList = not isMateSlot and self:getFormationEquipModel(slotId) or {}  -- 卡槽上的装备
    local treasureList = not isMateSlot and self:getFormationTreasureModel(slotId) or {} -- 卡槽上的宝物
    local heroList = self:getFormationHeroModel() -- 已上阵的学员

    -- 获取羁绊的成员列表
    local prMemberList = ConfigFunc:getPrMember(prModelItem)
    local function findOneInList(srcList, findList)
        local ret = false
        if #findList == 0 then
            ret = true
        else
            for _, item in pairs(findList) do
                if srcList[item] then
                    ret = true
                    break
                end
            end
        end

        return ret
    end

    if (prModelItem.typeID == ResourcetypeSub.eHero) then     -- 学员搭配是用“,”分隔的一组模型id
        for i, item in pairs(prMemberList) do
            if not findOneInList(heroList, item) then
                return false
            end
        end
    else    -- 装备和宝物，只有一个装备或宝物的模型Id
        if ResourceSubIsEquip(prModelItem.typeID) then
            for i, item in pairs(prMemberList) do
                if not findOneInList(equipList, item) then
                    return false
                end
            end
        elseif ResourceSubIsTreasure(prModelItem.typeID) then
            for i, item in pairs(prMemberList) do
                if not findOneInList(treasureList, item) then
                    return false
                end
            end
        else
            return false
        end
    end
    return true
end

--- 判断学员是否满足某羁绊
--[[
-- 参数
    heroId: 学员实例Id
    prModelItem: 羁绊模型数据，PrModel列表中的记录
-- 返回值
    满足返回true，否则返回false
 ]]
function NetworkResData:heroHavePrMember(heroId, prModelItem)
    if not prModelItem then
        return false
    end

    local isInFormation, isInMateSlot, slotId = self:heroInFormation(heroId)
    if isInFormation then
        return self:slotHavePrMember(slotId, prModelItem, isInMateSlot)
    else
        local heroList = self:getFormationHeroModel() -- 已上阵的学员
        local prMemberList = ConfigFunc:getPrMember(prModelItem)
        for _, item in pairs(prMemberList) do
            for _, modelId in pairs(item) do
                if heroList[modelId] then
                    return true
                end
            end
        end
        return false
    end
end

--- 获取与上阵学员有羁绊的学员模型表
-- @quality: 指定上阵人物的品质
--[[
-- 返回值
    {
        [heroModelID] = true
        ...
    }
 ]]
function NetworkResData:getInFormationPrHeroModel(quality)
    local ret = {}
    for _, slotItem in pairs(self.mFormationInfo.SlotInfos) do
        if IdIsValid(slotItem.HeroId) then
            local hero = HeroModel.items[slotItem.HeroModelId]
            if (not quality) or (quality and hero.quality >= quality) then
                local heroPrList = ConfigFunc:getHeroPrInfos(slotItem.HeroModelId)
                for _, prItem in pairs(heroPrList) do
                    if prItem.typeID == ResourcetypeSub.eHero then
                        local prMemberList = ConfigFunc:getPrMember(prItem)
                        for _, item in pairs(prMemberList) do
                            for _, modelId in pairs(item) do
                                ret[modelId] = true
                            end
                        end
                    end
                end
            end
        end
    end

    return ret
end

--- 获取是否有更优的装备可以上阵
--[[
-- 参数
    aSlotId： 如果该参数不为nil，则获取该卡槽的更优装备，否则会遍历所有卡槽，直到有最优卡槽为止

-- 返回值：
    {
        slotId: 可以优化的卡槽Id

        Weapon:武器实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Helmet:头部实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Clothes:衣服实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Necklace:项链实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Book:兵书实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        },
        Horse:战马实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        }
    }
 ]]
function NetworkResData:havePreferableEquip(aSlotId)
    return CalcPrefData:havePreferableEquip(aSlotId)
end

--- 获取某卡槽是否有需要抢夺的宝物碎片
--[[
-- 参数
    slotId： 上阵卡槽Id
    resourcetypeSub：宝物的资源类型
-- 返回值：
     当某卡槽的某宝物位置为空，并且当前没有空闲的该类型宝物可以上阵，并且有与该卡槽人物有羁绊的宝物碎片时，返回该宝物的模型Id，否则返回false
 ]]
function NetworkResData:slotHaveGrabDebris(slotId, resourcetypeSub)
    if not slotId or resourcetypeSub ~= ResourcetypeSub.eBook and resourcetypeSub ~= ResourcetypeSub.eHorse then
        return false
    end
    if not self.mFormationInfo or not self.mFormationInfo.SlotInfos or not self.mFormationInfo.SlotInfos[slotId] then
        return false
    end
    -- 如果该卡槽没有人物，返回false
    local tempSlotInfo = self.mFormationInfo.SlotInfos[slotId]
    if not IdIsValid(tempSlotInfo.HeroId) then
        return false
    end

    -- 查找是否有与该卡槽人物形成羁绊的宝物碎片
    local function foundPrTreasureDebris(resourcetypeSub)
        if not self.mTreasureDebrisInfo then
            return false
        end
        local heroPrInfos = ConfigFunc:getHeroPrInfos(tempSlotInfo.HeroModelId)
        local prTreasureModelId
        if heroPrInfos then
            for _, item in pairs(heroPrInfos) do
                if item.typeID == resourcetypeSub then
                    prTreasureModelId = tonumber(item.member) -- 宝物羁绊类型中，成员只会出现一个
                    break
                end
            end
        end
        if not prTreasureModelId then -- 该人物没有宝物羁绊搭配
            return false
        end
        local debrisList = (resourcetypeSub == ResourcetypeSub.eHorse) and self.mTreasureDebrisInfo.HorseDebris or self.mTreasureDebrisInfo.BookDebris
        if not debrisList then
            return false
        end
        for _, item in pairs(debrisList) do
            local debrisModel = TreasureDebrisModel.items[item.TreasureDebrisModelId]
            if debrisModel and debrisModel.treasureModelID == prTreasureModelId then
                return debrisModel.treasureModelID
            end
        end
        return false
    end

    -- 查找是否有空闲的某类型宝物
    local function foundIdleTreasure(resourcetypeSub)
        local ret = false
        -- 如果有空闲的妖笺没有上阵，那么返回false
        local formationTreasure = NetworkResData:getInFormationEquip(resourcetypeSub)
        if self.mTreasureList then
            for index, item in ipairs(self.mTreasureList) do
                local tempModel = TreasureModel.items[item.TreasureModelId]
                if tempModel and tempModel.typeID == resourcetypeSub and tempModel.maxLV > 0 and not formationTreasure[item.Id] then
                    ret = true
                    break
                end
            end
        end
        return ret
    end

    if resourcetypeSub == ResourcetypeSub.eBook then
        -- 查找与卡槽有羁绊的宝物碎片对应的宝物模型Id
        local tempModelId = foundPrTreasureDebris(resourcetypeSub)
        if not tempModelId then
            return false
        end

        -- 如果该卡槽已有达成羁绊的宝物，返回false
        if tempSlotInfo.Book and IdIsValid(tempSlotInfo.Book.Id) and tempSlotInfo.Book.TreasureModelId == tempModelId then
            return false
        end

        -- 如果有空闲的妖笺没有上阵，那么返回false
        if foundIdleTreasure(resourcetypeSub) then
            return false
        end

        return tempModelId
    elseif resourcetypeSub == ResourcetypeSub.eHorse then
        -- 查找与卡槽有羁绊的宝物碎片对应的宝物模型Id
        local tempModelId = foundPrTreasureDebris(resourcetypeSub)
        if not tempModelId then
            return false
        end

        -- 如果该卡槽已有达成羁绊的宝物，返回false
        if tempSlotInfo.Horse and IdIsValid(tempSlotInfo.Horse.Id) and tempSlotInfo.Horse.TreasureModelId == tempModelId then
            return false
        end

        -- 如果有空闲的坐骑没有上阵，那么返回false
        if foundIdleTreasure(resourcetypeSub) then
            return false
        end

        return tempModelId
    end
end

-- @param heroModelID
--
-- @param heroModelID
--
---查找当前玩家的英雄是否能更换为背包中更好的英雄
--param : heroModelID 查找的目标英雄的
--return : true 有可以更换更好的的英雄 false没有可以更换的英雄
function NetworkResData:haveBetterHero(heroModelID)
    -- 获取目标英雄的详细信息
    local heroInfo = HeroModel.items[heroModelID]
    if not heroInfo or heroInfo.specialType == 255 then -- 如果是主角，则不能更换
        return false
    end

    local heroModelIds = self:getFormationHeroModel()-- 上阵人物模型Id列表
    local oldColorLv = getColorLvByQuality(heroInfo.quality)
    if oldColorLv < 5 then -- 如果是橙色以下品质的人物，需要判断是否有更好的品质的可以上阵
        for _, item in pairs(self.mHeroList or {}) do
            local tempModel = HeroModel.items[item.HeroModelId]
            local tempColorLv = tempModel and getColorLvByQuality(tempModel.quality) or 0
            if oldColorLv < tempColorLv and not heroModelIds[item.HeroModelId] then
                return true
            end
        end
        return false
    else    -- 如果是橙色人物，就不用提示更换了
        return false
    end
end

--- 获取新妖灵卡槽信息的开启等级
--[[
-- 参数
    slotIndex: 新妖灵的卡槽Id
-- 返回值
    开启需要的等级
 ]]
function NetworkResData:getNewWraithSlotOpenLv(slotIndex)
    if not self.mNewWraithSlotOpenInfo then
        local tempList = {}
        for index, item in pairs(PlayerLvRelation.items) do
            if not tempList[item.newWraithSlotMax] then
                tempList[item.newWraithSlotMax] = item.LV
            else
                tempList[item.newWraithSlotMax] = math.min(tempList[item.newWraithSlotMax], item.LV)
            end
        end

        self.mNewWraithSlotOpenInfo = {}
        -- 有可能在某等级开启多个新妖灵卡槽，所以还需要做容错
        for slotId, openLv in pairs(tempList) do
            self.mNewWraithSlotOpenInfo[slotId] = openLv
            for index = slotId - 1, 1, -1 do
                if tempList[index] then
                    break
                end
                self.mNewWraithSlotOpenInfo[index] = openLv
            end
        end
    end

    return self.mNewWraithSlotOpenInfo[slotIndex] or 100
end

--- 获取宝石卡槽信息的开启等级
--[[
-- 参数
    slotIndex: 宝石的卡槽Id
-- 返回值
    开启需要的等级
 ]]
function NetworkResData:getGemSlotOpenLv(slotIndex)
    if not self.mGemSlotOpenInfo then
        local tempList = {}
        for index, item in pairs(PlayerLvRelation.items) do
            if not tempList[item.gemSlotMax] then
                tempList[item.gemSlotMax] = item.LV
            else
                tempList[item.gemSlotMax] = math.min(tempList[item.gemSlotMax], item.LV)
            end
        end

        self.mGemSlotOpenInfo = {}
        -- 有可能在某等级开启多个宝石卡槽，所以还需要做容错
        for slotId, openLv in pairs(tempList) do
            self.mGemSlotOpenInfo[slotId] = openLv
            for index = slotId - 1, 1, -1 do
                if tempList[index] then
                    break
                end
                self.mGemSlotOpenInfo[index] = openLv
            end
        end
    end

    return self.mGemSlotOpenInfo[slotIndex] or 100
end

-- 获取已上阵的新妖灵getInFormationNewWraith
--[[
-- 返回值
    {
        [Id] = {
            Id:实体Id
            NewWraithModelId:新妖灵模型Id
        }
        ...
    }
 ]]
function NetworkResData:getInFormationNewWraith()
    return self.mInFormationData.newWraithModels
end

--- ================= 主角技能缓存数据相关接口 =======================
--- 更新主角技能信息的缓存数据
--[[
-- 参数
    skillList 中的数据为：
    {
        {
            ClassId = 1,    -- 技能id
            Lv = 1,         -- 等级
            IsActive = 1,   -- (0未激活，1已激活)
            IsBattle = 1,   -- (0未上阵，1上阵)
            TreeNodes = {1,2,3,4,5,6,7,8,9,10}, -- 点亮的经脉列表
        }
        ......
    }
 ]]
function NetworkResData:updateSkillList(skillList)
    if not skillList then
        print("NetworkResData:updateSkillList skillList is nil, so return")
        return
    end
    self.mSkillList = clone(skillList)
end

--- 获取主角技能信息列表
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的技能列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要Skill Id索引条目, 当needClone为false时，该参数无效
-- 返回值：
    {
        {
            ClassId = 1,    -- 技能id
            Lv = 1,         -- 等级
            IsActive = 1,   -- (0未激活，1已激活)
            IsBattle = 1,   -- (0未上阵，1上阵)
            TreeNodes = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, -- 点亮的经脉列表
        }
        ......
    }
 ]]
function NetworkResData:getSkillList(needClone, needIndex)
    if not self.mSkillList then
        print("NetworkResData:getSkillList self.mSkillList is nil, so return empty")
        return {}
    end
    if (not needClone) then
        return self.mSkillList
    end
    if (not needIndex) then
        return clone(self.mSkillList)
    end
    local ret = {}
    for index, item in pairs(self.mSkillList) do
        ret[item.ClassId] = clone(item)
    end
    return ret
end

--- 在主角技能列表中添加一条记录
--[[
-- 参数
    skillItem: 需要添加的记录，数据内容为
    {
        ClassId = 1,    -- 技能id
        Lv = 1,         -- 等级
        IsActive = 1,   -- (0未激活，1已激活)
        IsBattle = 1,   -- (0未上阵，1上阵)
        TreeNodes = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, -- 点亮的经脉列表
    }
 ]]
function NetworkResData:insertSkillItem(skillItem)
    if not skillItem then
        print("NetworkResData:insertSkillItem skillItem is nil, so return")
        return
    end

    if not self.mSkillList then
        self.mSkillList = {}
    end
    table.insert(self.mSkillList, clone(skillItem))
end

--- 修改主角技能列表中的一条记录
--[[
-- 参数
    skillItem: 修改后的数据，数据内容为
    {
        ClassId = 1,    -- 技能id
        Lv = 1,         -- 等级
        IsActive = 1,   -- (0未激活，1已激活)
        IsBattle = 1,   -- (0未上阵，1上阵)
        TreeNodes = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, -- 点亮的经脉列表
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifySkillItem(skillItem)
    if not self.mSkillList or not skillItem then
        print("NetworkResData:modifySkillItem self.mSkillList or skillItem is nil, so return false")
        return false
    end
    local isFound = false
    for index, item in pairs(self.mSkillList) do
        if (item.ClassId == skillItem.ClassId) then
            self.mSkillList[index] = clone(skillItem)
            isFound = true
            break
        end
    end
    return isFound
end

--- 设置上阵的主角技能Id列表
--[[
-- 参数：
   classIdList: 上阵的技能Id列表，数据格式为
    {
        classId1,
        classId2,
        classId3,
    }
 ]]
function NetworkResData:setBattleSkillIdList(classIdList)
    if not self.mSkillList or not classIdList then
        return
    end
    for _, item in pairs(self.mSkillList) do
        item.IsBattle = 0
        for index, classId in pairs(classIdList) do
            if item.ClassId == classId then
                item.IsBattle = 1
            end
        end

    end
end

--- 获取已上阵的主角技能信息
--[[
-- 返回值
    {
        {
            ClassId = 1,    -- 技能id
            Lv = 1,         -- 等级
            IsActive = 1,   -- (0未激活，1已激活)
            IsBattle = 1,   -- (0未上阵，1上阵)
            TreeNodes = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, -- 点亮的经脉列表
        }
        ......
    }
 ]]
function NetworkResData:getBattleSkillList()
    if not self.mSkillList then
        return {}
    end
    local ret = {}
    for index, item in pairs(self.mSkillList) do
        if item.IsBattle == 1 then
            table.insert(ret, item)
        end
    end
    return ret
end

--- ============== 模块信息 缓存数据相关接口 ===========================
--- 更新模块信息的缓存数据
--[[
-- 参数
    modulesInfo 中的数据为:
    {
        {
            SubModuleId = 2702,  -- 子模块Id
            OrderNum = 1,        -- 模块显示优先级
            IfOpen = 1,          -- 模块在服务器是否已开启，1:开启； 0:未开启
        }
        ...
    }
 ]]
function NetworkResData:updateModuleInfo(moduleInfo)
    if not moduleInfo then
        print("NetworkResData:updateModuleInfo modulesInfo is nil, so return")
        return
    end
    local changed = false
    local hadPrev = (self.mModuleInfo ~= nil and next(self.mModuleInfo) ~= nil)
    self.mModuleInfo = self.mModuleInfo or {}
    for index, item in pairs(moduleInfo) do
        if type(item) == "table" and item.SubModuleId then
        local prev = self.mModuleInfo[item.SubModuleId]
        if not prev or prev.IfOpen ~= item.IfOpen then
        changed = true
        end
        self.mModuleInfo[item.SubModuleId] = clone(item)
    end
    end
    if hadPrev and changed and Notification and Notification.postNotification then
    Notification:postNotification("EVENT_LIVE_ADMIN_SYNC")
    end
end

--- 获取模块信息
--[[
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存的技能列表,如果为false，则不能对返回值做任何修改
-- 返回值：
    {
        [SubModuleId] = {
            SubModuleId = 2702,  -- 子模块Id
            OrderNum = 1,        -- 模块显示优先级
            IfOpen = 1,          -- 模块在服务器是否已开启，1:开启； 0:未开启
        }
        ...
    }
 ]]
function NetworkResData:getModulesInfo(needClone)
    if not self.mModuleInfo then
        print("NetworkResData:getModulesInfo self.mModuleInfo is nil, so return empty")
        return {}
    end
    if (not needClone) then
        return self.mModuleInfo
    end
    return clone(self.mModuleInfo)
end

--- 根据模块Id获取其模块信息
--[[
-- 参数
    moduleId： 模块Id，在 Enums.lua 文件的 ModuleSub 枚举中定义
-- 返回值：
    {
        SubModuleId = 2702,  -- 子模块Id
        OrderNum = 1,        -- 模块显示优先级
        IfOpen = 1,          -- 模块在服务器是否已开启，1:开启； 0:未开启
    }
 ]]
function NetworkResData:getModuleInfoById(moduleId)
    if not moduleId or not self.mModuleInfo then
        return
    end
    local ret = self.mModuleInfo[moduleId]
    return ret and clone(ret) or nil
end

--- 获取某服务器是否已开启
--[[
-- 参数
    moduleId： 模块Id，在 Enums.lua 文件的 ModuleSub 枚举中定义
-- 返回值：true表示已开启，false表示没有开启
 ]]
function NetworkResData:moduleIsOpenInServer(moduleId)
    if not moduleId or not self.mModuleInfo then
        return true
    end
    local tempItem = self.mModuleInfo[moduleId]
    if not tempItem then
        return true
    end
    return tempItem.IfOpen == 1
end

--- 判断玩家某模块是否达到开放等级
--[[
-- 参数
    moduleId: 模块Id，取值在 “Enums.lua” 文件的 “ModuleSub”中定义
-- 返回值
    第一个返回值：玩家当前模块是否已开启，true表示已开启，false表示未开启
    第二个返回值：是一个表，包含玩家该模块开启的相关信息
        {
            openLv: 普通玩家的开启等级
            advancedOpenVIPLv: VIP玩家开启的VIP等级
            VIPNeedLv: VIP玩家开启的玩家等级
            openMessage: 玩家模块开启的提示信息
        }
 ]]
function NetworkResData:modulePlayerIsOpen(moduleId)
    require("Config.ModuleSubModel")

    if not moduleId then
        return false, {openMessage = "Tính năng không hợp lệ"}
    end
    if not self.mPlayerInfo then
    return false, {openMessage = ""}
    end
    local moduleSubItem = ModuleSubModel.items[moduleId]
    if not moduleSubItem then
        return false, {openMessage = "Tính năng không hợp lệ"}
    end
    local ret, retTable = false, {}
    retTable.openLv = moduleSubItem.openLv
    retTable.advancedOpenVIPLv = moduleSubItem.advancedOpenVIPLv
    retTable.VIPNeedLv = moduleSubItem.VIPNeedLv
    retTable.openMessage = ""
    local curVip = tonumber(self.mPlayerInfo.Vip) or 0
    local curLv = tonumber(self.mPlayerInfo.Lv) or 0
    if curVip < moduleSubItem.advancedOpenVIPLv or moduleSubItem.advancedOpenVIPLv == 0 then    -- 当普通玩家处理
        if curLv < moduleSubItem.openLv then
            -- 玩家最高等级（支持无上限等级 > 120）
            local maxPlayerLv = 999

            -- 判断服务器是否已开启VIP模块
            local tempStr
            if self:moduleIsOpenInServer(ModuleSub.eVIP) and moduleSubItem.advancedOpenVIPLv ~= 0 then
                if retTable.openLv >= maxPlayerLv then  -- 玩家最高等级为
                    if curLv >= moduleSubItem.VIPNeedLv then
                        if moduleSubItem.advancedOpenVIPLv >= SUPER_VIP_LEVEL then
                            retTable.openMessage = string.format(TR("超级会员%d玩家开启"),
                                moduleSubItem.advancedOpenVIPLv - SUPER_VIP_LEVEL + 1)
                        else
                            retTable.openMessage = string.format(TR("会员%d玩家开启"),
                                moduleSubItem.advancedOpenVIPLv)
                        end
                    else
                        if moduleSubItem.advancedOpenVIPLv >= SUPER_VIP_LEVEL then
                            retTable.openMessage = string.format(TR("超级会员%d %d级开启"),
                                moduleSubItem.advancedOpenVIPLv - SUPER_VIP_LEVEL + 1, moduleSubItem.VIPNeedLv)
                        else
                            retTable.openMessage = string.format(TR("会员%d %d级开启"),
                                moduleSubItem.advancedOpenVIPLv, moduleSubItem.VIPNeedLv)
                        end
                    end
                else
                    if curLv >= moduleSubItem.VIPNeedLv then
                        if moduleSubItem.advancedOpenVIPLv >= SUPER_VIP_LEVEL then
                            retTable.openMessage = string.format(TR("玩家等级达到%d级或超级会员%d开启"),
                                retTable.openLv, moduleSubItem.advancedOpenVIPLv - SUPER_VIP_LEVEL + 1)
                        else
                            retTable.openMessage = string.format(TR("玩家等级达到%d级或会员%d开启"),
                                retTable.openLv, moduleSubItem.advancedOpenVIPLv)
                        end
                    else
                        if moduleSubItem.advancedOpenVIPLv >= SUPER_VIP_LEVEL then
                            retTable.openMessage = string.format(TR("%d级开启该模块或超级会员%d %d级开启"),
                                retTable.openLv, moduleSubItem.advancedOpenVIPLv - SUPER_VIP_LEVEL + 1, moduleSubItem.VIPNeedLv)
                        else
                            retTable.openMessage = string.format(TR("%d级开启该模块或会员%d %d级开启"),
                                retTable.openLv, moduleSubItem.advancedOpenVIPLv, moduleSubItem.VIPNeedLv)
                        end
                    end
                end
            else
                if retTable.openLv >= maxPlayerLv then
                    retTable.openMessage = string.format(TR("该模块暂未开放"))
                else
                    retTable.openMessage = string.format(TR("%d级开启该模块"), retTable.openLv)
                end
            end
        else
            ret = true
            retTable.openMessage = TR("该模块已开启")
        end
    else -- 达到开启的Vip等级
        if curLv < moduleSubItem.VIPNeedLv then
            retTable.openMessage = string.format(TR("%d级开启该模块"), moduleSubItem.VIPNeedLv)
        else
            ret = true
            retTable.openMessage = TR("该模块已开启")
        end
    end
    return ret, retTable
end

--- ============= 星宿数缓存据相关接口 ===================================
--- 更新星宿缓存数据列表
--[[
-- 单个星宿对数据结构为：
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    }
 ]]
function NetworkResData:updateStarSignInfo(starSignInfo)
    if not starSignInfo then
        print("NetworkResData:updateStarSignList starSignList is nil, so return")
        return
    end
    self.mStarSignList = clone(starSignInfo)
end

--- 获取星宿列表数据
--[[
-- 参数：
    starSignStatus: 需要获取的星宿类型，该枚举在 “EnumType.lua” 文件中定义
-- 返回值单个星宿的信息为：
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    },
--]]
function NetworkResData:getStarSignList(starSignStatus)
    if not self.mStarSignList or not starSignStatus then
        print("NetworkResData:getStarSignList self.mStarSignList or starSignStatus is nil, so return empty")
        return {}
    end

    local ret = {}
    if starSignStatus == StarSignStatus.eAll then   -- 获取所有的星宿
        ret = clone(self.mStarSignList)
    else
        for index, item in pairs(self.mStarSignList) do
            if item.Status == starSignStatus then
                table.insert(ret, clone(item))
            end
        end
    end
    return ret
end

--- 获取星宿信息
--[[
-- 参数：
    starSignId:学员实例id
-- 返回值：
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    },
--]]
function NetworkResData:getStarSign(starSignId)
    if not self.mStarSignList then
        return
    end
    for index, item in pairs(self.mStarSignList) do
        if item.Id == starSignId then
            return clone(item)
        end
    end
end

--- 修改星宿列表中的一条记录
--[[
-- 参数
    starSignItem: 修改后的数据，数据内容为
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyStarSignItem(starSignItem)
    if (not self.mStarSignList or not starSignItem) then
        print("NetworkResData:modifyStarSignItem self.mStarSignList or starSignItem is nil, so return false")
        return false
    end
    return modifyTableItem(self.mStarSignList, starSignItem)
end

--- 删除星宿列表中的一批记录
--[[
-- 参数
    needDelList: 需要删除的星宿记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    }
--]]
function NetworkResData:deleteStarSignItems(needDelList)
    if (not self.mStarSignList or not needDelList) then
        print("NetworkResData:deleteStarSignItems self.mStarSignList or needDelList is nil, so return")
        return
    end
    deleteTableItems(self.mStarSignList, needDelList)
end

--- 插入一条星宿数据
--[[
-- starSignItem 的数据内容为
    {
        Id:实体Id,
        StarSignModelId:星宿模型Id,
        Status:(0未收取,1已收取)
        Lv:星宿等级
    }
 ]]
function NetworkResData:insertStarSign(starSignItem)
    if (not starSignItem) then
        print("NetworkResData:insertStarSign starSignItem is nil, so return")
        return
    end
    if (not self.mStarSignList) then
        self.mStarSignList = {}
    end
    local isModidy = modifyTableItem(self.mStarSignList, starSignItem, true)
end

-- ============= 新妖灵(本质就是原来的星宿，与妖兽版本的妖灵有本质的不同)数据缓存相关接口 ==============================
-- 新妖灵的类型(NewWraithType)的枚举定义还没有确定

--[[
-- 单个新妖灵的数据结构为：
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    }
 ]]
function NetworkResData:updateNewWraithInfo(newWraithInfo)
    self.mNewWraithList = newWraithInfo
end

--- 获取新妖灵列表数据
--[[
-- 参数：
    needClone: 是否需要克隆，如果只需要获取其引用，则不能修改返回值中条目的内容
-- 返回值单个星宿的信息为：
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    },
--]]
function NetworkResData:getNewWraithList(needClone)
    if not self.mNewWraithList then
        return {}
    end
    return needClone and clone(self.mNewWraithList) or self.mNewWraithList
end

--- 获取新妖灵信息
--[[
-- 参数：
    newWraithId:新妖灵实例id
-- 返回值：
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    },
--]]
function NetworkResData:getNewWraith(newWraithId)
    if not self.mNewWraithList then
        return
    end
    for index, item in pairs(self.mNewWraithList) do
        if item.Id == newWraithId then
            return clone(item)
        end
    end
end

--- 修改新妖灵列表中的一条记录
--[[
-- 参数
    newWraithItem: 修改后的数据，数据内容为
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyNewWraithItem(newWraithItem)
    if not self.mNewWraithList or not newWraithItem then
        return false
    end
    local ret = modifyTableItem(self.mNewWraithList, newWraithItem)

    CalcPrefData:setPrefNewWraithNotReady()
    return ret
end

--- 根据模型Id获取新妖灵的数量
function NetworkResData:getNewWraithCountByModelId(modelId)
    if not self.mNewWraithList then
        return 0
    end
    local ret = 0
    for index, item in pairs(self.mNewWraithList) do
        if item.NewWraithModelId == modelId then
            ret = ret + 1
        end
    end
    return ret
end

--- 删除新妖灵列表中的一批记录
--[[
-- 参数
    needDelList: 需要删除的新妖灵记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    }
--]]
function NetworkResData:deleteNewWraithItems(needDelList)
    if not self.mNewWraithList or not needDelList then
        return
    end
    deleteTableItems(self.mNewWraithList, needDelList)

    CalcPrefData:setPrefNewWraithNotReady()
end

--- 插入一条新妖灵数据
--[[
-- newWraithItem 的数据内容为
    {
        Id:实体Id
        NewWraithModelId:新妖灵模型Id
        Lv:等级
        TotalExp:总经验
    }
 ]]
function NetworkResData:insertNewWraith(newWraithItem)
    self.mNewWraithList = self.mNewWraithList or {}
    local isModidy = modifyTableItem(self.mNewWraithList, newWraithItem, true)
end

--- ========================== 新手引导缓存相关接口 ================================
-- 更新新手引导信息
function NetworkResData:updateGuideInfo(guideInfo)
    self.mGuideInfo = self.mGuideInfo or {}
    for key, value in pairs(guideInfo or {}) do
        self.mGuideInfo[tonumber(key)] = value
    end
end

-- 获取新手引导信息
function NetworkResData:getGuideInfo()
    return clone(self.mGuideInfo)
end

--- ========================== 公会信息缓存相关接口 ================================
-- 更新公会信息
--[[
{
    IsEnterGuild:改变的公会加入退出状态枚举(1:加入公会 2:自己退出公会 3:被踢出公会 4:公会解散) 状态改变时在Avatar里返回此字段
    PlayerGuildInfo:玩家的公会信息
    {
        FundTotal:个人累计贡献
        IfCanBuildTime:今日是否可以建设
        IfCanShare:今日是否可以共享佣兵
        PostId:职位
    }
    GuildInfo:公会信息
    {
        Id:社团Id
        Name:社团名称
        Lv:社团等级
        GuildFund:公会资金
        GuildFundTotal:公会累计资金
        GuildFundWeek:每周公会累计资金
        Notice:公告
        GuildBuildCount:每日累计建设次数
        LeaderName:公会会长名称
        MemberCount:成员数量
        RandNum:公会排名
        IsAutoApply:是否免审核
    }
    GuildBuildInfo:公会建筑信息(可以升级的建筑)
    {
        BuildingId:建筑ID
        Lv:建筑等级
    }
    GlobalGuildNewsInfo:公会信息
    {
        Id:信息ID
        Content:内容
    }
    GlobalGuildRedInfo
    {
        ApplyList:申请列表
        PostLack:成员职务空缺
        BuildingLv:建筑升级
    }
}
-- ]]
function NetworkResData:updateGuildInfo(guildInfo)
    if not guildInfo then
        print("NetworkResData:updateGuildInfo guildInfo is nil, so return")
        return
    end

    self.mGuildInfo = table.deepMerge(self.mGuildInfo, guildInfo)
end

--- 清空公会数据
function NetworkResData:clearGuildInfo()
    self.mGuildInfo = {
        PlayerGuildInfo = {},
        GuildInfo       = {},
        GuildBuildInfo  = {},
        GlobalGuildRedInfo = {},
        GlobalGuildNewsInfo = {},
    }
end

--- 公会Avatar数据更新(response.GuildAvatar)
--[[
-- GuildAvatar:
-- {
--      Fund:公会资金
--      FundTotal:累计资金
--      MemberCount:成员数量
--      GuildBuildCount:每日累计建设次数
--      PostId:职位更改
--      Notice:公告
--      Declaration:宣言
--      BuildLv:公会升级信息
--      {
--          {建筑Id, 建筑等级}
--      }
--      GuildNews:公会信息
--      {
--          {Id, Content}
--      }
--      IfApplyList:是否有申请列表
--      IfPostLack:是否有成员职务空缺
--      IfBuildingLv:是否有建筑升级
-- }
-- ]]
function NetworkResData:updateGuildAvatar(avatar)
    local updateInfo = {
        PlayerGuildInfo = {},
        GuildInfo       = {},
        GuildBuildInfo  = {},
        GlobalGuildRedInfo = {},
        GlobalGuildNewsInfo = self.mGuildInfo.GlobalGuildNewsInfo,
    }
    --公会名称
    updateInfo.GuildInfo.Name = avatar.GuildName
    
    -- Fund:公会资金
    updateInfo.GuildInfo.GuildFund = avatar.Fund

    -- FundTotal:累计资金
    updateInfo.GuildInfo.GuildFundTotal = avatar.FundTotal

    -- MemberCount:成员数量
    updateInfo.GuildInfo.MemberCount = avatar.MemberCount

    -- GuildBuildCount:每日累计建设次数
    updateInfo.GuildInfo.GuildBuildCount = avatar.GuildBuildCount

    -- PostId:职位更改
    updateInfo.PlayerGuildInfo.PostId = avatar.PostId

    -- Notice:公告
    updateInfo.GuildInfo.Notice = avatar.Notice

    -- Declaration:宣言
    updateInfo.GuildInfo.Declaration = avatar.Declaration

    -- BuildLv:公会升级信息
    -- {
    --     {建筑Id, 建筑等级}
    -- }
    self.mGuildInfo.GuildBuildInfo = self.mGuildInfo.GuildBuildInfo or {}
    for id, lv in pairs(avatar.BuildLv or {}) do
        local bid = tonumber(id)
        local updated = false
        for _, old in ipairs(self.mGuildInfo.GuildBuildInfo) do
            if old.BuildingId == bid then
                old.Lv = lv
                updated = true
                break
            end
        end
        if not updated and bid then
            table.insert(self.mGuildInfo.GuildBuildInfo, { BuildingId = bid, Lv = lv })
        end
        -- 公会大厅等级
        if bid == 34004000 then
            updateInfo.GuildInfo.Lv = lv
        end
    end

    -- GuildNews:公会信息
    -- {
    --     {Id, Content}
    -- }
    for i, v in ipairs(avatar.GuildNews or {}) do
        table.insert(self.mGuildInfo.GlobalGuildNewsInfo, 1, v)
    end

    ----------------- 小红点信息 -----------------
    -- IfApplyList:是否有申请列表
    -- IfPostLack:是否有成员职务空缺
    -- IfBuildingLv:是否有建筑升级
    updateInfo.GlobalGuildRedInfo.ApplyList   = avatar.IfApplyList
    updateInfo.GlobalGuildRedInfo.PostLack    = avatar.IfPostLack
    updateInfo.GlobalGuildRedInfo.BuildingLv  = avatar.IfBuildingLv

    NetworkResData:updateGuildInfo(updateInfo)
end

--- 获取公会信息
function NetworkResData:getGuildInfo(needClone)
    if not self.mGuildInfo then
        self:clearGuildInfo()
    end
    if needClone then
        return clone(self.mGuildInfo)
    end
    return self.mGuildInfo
end

--- 修改玩家头像ID
function NetworkResData:updateHeadImageId(headId)
    self.mPlayerInfo.HeadImageId = headId
end

---修改当前妖灵塔
function NetworkResData:updateTowerCount(count)
    self.mPlayerInfo.TowerCount = count
end

-- ==================== 限时活动缓存相关接口 ====================================
--- 更新限时活动缓存数据
--[[
-- 限时活动的数据结构为:
    {
        1140: (Int32 活动子模块id)
            [
                {
                    ActivityId:Int32 限时活动id
                    Name:String限时活动名称
                    ExtraInfo:
                    {
                    }
                }
                ...
            ],
        1150:
            [
                {
                    ActivityId:Int32 限时活动id
                    Name:String限时活动名称
                    ExtraInfo:
                    {
                    }
                }
                ...
            ],
        ...
    }
 ]]
function NetworkResData:updateTimedActivityOpenInfo(timedActivityOpenInfo)
    local prevSig = self._mTimedActivitySig
    self.mTimedActivityOpenInfo = {}
    local sigParts = {}
    for index, item in pairs(timedActivityOpenInfo) do
        local tempIndex = tonumber(index)
        self.mTimedActivityOpenInfo[tempIndex] = item
    if type(item) == "table" then
    for _, sub in ipairs(item) do
    if type(sub) == "table" then
    local eid = (sub.ExtraInfo and sub.ExtraInfo.ActivityEnumId) or sub.ActivityId or 0
    table.insert(sigParts, tostring(tempIndex) .. ":" .. tostring(sub.ActivityId or 0) .. ":" .. tostring(eid) .. ":" .. tostring(sub.EndDate or 0))
    end
end
end
end
table.sort(sigParts)
local newSig = table.concat(sigParts, "|")
self._mTimedActivitySig = newSig

    self:refreshNewTimedActivity(self.mTimedActivityOpenInfo)
if prevSig ~= nil and prevSig ~= newSig and Notification and Notification.postNotification then
Notification:postNotification("EVENT_LIVE_ADMIN_SYNC")
end
end

--- 获取所有限时活动信息
--[[
-- 参数：
    needModuleId: 是否需要模块Id作为key，默认为false
    needClone：是否需要克隆数据，默认为false
-- 返回值：
    如果 needModuleId 为nil 或 false，返回值为：
    [
        {
            ActivityId:Int32 限时活动id
            Name:String限时活动名称
            ExtraInfo:
                {
                }
        }
        ...
    ]
    如果 needModuleId 为 true，返回值为：
    {
        1140: (Int32 活动子模块id)
            [
                {
                    ActivityId:Int32 限时活动id
                    Name:String限时活动名称
                    ExtraInfo:
                    {
                    }
                }
                ...
            ],
        1150:
            [
                {
                    ActivityId:Int32 限时活动id
                    Name:String限时活动名称
                    ExtraInfo:
                    {
                    }
                }
                ...
            ],
        ...
    }
 ]]
function NetworkResData:getTimedActivityOpenInfo(needModuleId, needClone)
    if not self.mTimedActivityOpenInfo then
        return
    end
    if needModuleId then
        if needClone then
            return clone(self.mTimedActivityOpenInfo)
        else
            return self.mTimedActivityOpenInfo
        end
    else
        local ret = {}
        for _, item in pairs(self.mTimedActivityOpenInfo) do
            for _, itemObj in pairs(item) do
                if needClone then
                    table.insert(ret, clone(itemObj))
                else
                    table.insert(ret, itemObj)
                end
            end
        end
        return ret
    end
end

--- 获取某类限时活动的数据
--[[
-- 参数
    moduleSub: 模块Id，在 Enums.lua文件中定义的ModuleSub枚举值
    needClone: 是否需要克隆数据，默认为false
-- 返回值
     [
         {
             ActivityId:Int32 限时活动id
             Name:String限时活动名称
             ExtraInfo:
                    {
                    }
         }

         ...
     ],
 ]]
function NetworkResData:getTimeActivityItem(moduleSub, needClone)
    if not moduleSub or not self.mTimedActivityOpenInfo then
        return
    end

    local ret = self.mTimedActivityOpenInfo[moduleSub]
    if needClone and ret then
        return clone(ret)
    end
    return ret
end

--- 获取是否有新开的限时活动
function NetworkResData:haveNewTimedActivity()
    local ret = false
    for key, value in pairs(self.newTimeActivity or {}) do
        if value and not self.mNeedEliminateActivity[key] and not self.mAllCommonHoliday[key] and not self.mAllFestivalActivity[key] then
            ret = true
            break
        end
    end

    return ret
end

--- 获取是否有新开的通用活动
function NetworkResData:haveNewCommonHoliday()
    local ret = false
    for key, value in pairs(self.newTimeActivity or {}) do
        if value and self.mAllCommonHoliday[key] then
            ret = true
            break
        end
    end

    return ret
end

--- 获取是否有新开的节日活动
function NetworkResData:haveNewFestivalActivity()
    local ret = false
    for key, value in pairs(self.newTimeActivity or {}) do
        if value and self.mAllFestivalActivity[key] then
            ret = true
            break
        end
    end

    return ret
end




--- 某限时活动是否为新开的限时活动
--[[
-- 参数
    moduleSub：限时活动的模块Id：翻倍活动（10086）、 单笔充值（eTimedChargeSingle）
                宝库抽奖（eTimedLuckDraw）、累计充值天数（eChargeDays）、累计充值（eTimedChargeTotal）、
                累计消费（eTimedUseTotal）、限时招募（eTimedRecruit）、限时兑换（eTimedExchange）
 ]]
function NetworkResData:timedActivityIsNew(moduleSub)
    if not self.newTimeActivity then
        return false
    end

    return self.newTimeActivity[moduleSub]
end

--- 刷新新开限时活动中的条目
function NetworkResData:refreshNewTimedActivity(timedActivity)
    local tempTimeInfo = LocalData:getNewTimedActivity()  -- 新开限时活动列表
    if isAtSameDay(self.mTimeTick, tempTimeInfo.timeTick) then
        tempTimeInfo.timedActivity = tempTimeInfo.timedActivity or {}
        tempTimeInfo.newTimedActivity = tempTimeInfo.newTimedActivity or {}
        -- 先删除已关闭了的活动信息
        for key, value in pairs(tempTimeInfo.timedActivity) do
            if not timedActivity[key] then
                tempTimeInfo.timedActivity[key] = nil
                tempTimeInfo.newTimedActivity[key] = nil
            end
        end
        -- 添加新开的活动信息
        for key, value in pairs(timedActivity or {}) do
            if not tempTimeInfo.timedActivity[key] then
                tempTimeInfo.timedActivity[key] = true
                tempTimeInfo.newTimedActivity[key] = true
            end
        end
    else
        tempTimeInfo.timedActivity = {}
        tempTimeInfo.newTimedActivity = {}
        for key, value in pairs(timedActivity or {}) do
            tempTimeInfo.timedActivity[key] = true
            tempTimeInfo.newTimedActivity[key] = true
        end
    end
    tempTimeInfo.timeTick = self.mTimeTick
    self.newTimeActivity = tempTimeInfo.newTimedActivity

    Notification:postNotification(EventsName.eNewTimedActivity)
    LocalData:saveNewTimedActivity(tempTimeInfo)
end

--- 去除新开限时活动中的条目
--[[
-- 参数
    moduleSub：限时活动的模块Id：翻倍活动（10086）、 单笔充值（eTimedChargeSingle）
                宝库抽奖（eTimedLuckDraw）、累计充值天数（eChargeDays）、累计充值（eTimedChargeTotal）、
                累计消费（eTimedUseTotal）、限时招募（eTimedRecruit）、限时兑换（eTimedExchange）
 ]]
function NetworkResData:deleteNewActivity(moduleSub)
    if not self.newTimeActivity then
        return
    end
    if self:timedActivityIsNew(moduleSub) then
        self.newTimeActivity[moduleSub] = nil
        Notification:postNotification(EventsName.eNewTimedActivity)

        -- 通知新开限时活动信息改变
        local tempTimeInfo = LocalData:getNewTimedActivity()  -- 新开限时活动列表
        tempTimeInfo.newTimedActivity = self.newTimeActivity
        LocalData:saveNewTimedActivity(tempTimeInfo)
    end
end

-- =================== 神器缓存相关接口 =======================================

--- 刷新神器数据
--[[
-- infos 的数据结构为
    {
        "1" = {
            "Lv" = 1,
            "OldLv" = 1,
            "ArtifactModelId" = 1,
        },
        "4" = {
            "Lv" = 1,
            "OldLv" = 1,
            "ArtifactModelId" = 4,
        },

        ....
    }
 ]]

function NetworkResData:setEquipArtifactInfoSilent(infor)
    if not infor then return end
    self.mEquipArtifactInfo = {}
    for key, item in pairs(infor) do
        local index = tonumber(key)
        if index then
            self.mEquipArtifactInfo[index] = item
        end
    end
end

function NetworkResData:updateEquipArtifactInfo(infor)
    if infor then
        if not self.mEquipArtifactInfo then
            self.mEquipArtifactInfo = {}
        end
        for key,item in pairs(infor) do
            local index = tonumber(key)
            if index then
                if not self.mEquipArtifactInfo[index] or self.mEquipArtifactInfo[index].Id ~= item.Id then
                    if item.Id ~= 0 and display.getRunningScene() then
                        local tempLayer = require("Equipment.ArtifactBoxLayer").new({currentAdd = item,nextAdd = self.mEquipArtifactInfo and self.mEquipArtifactInfo[index]})
                        display.getRunningScene():addChild(tempLayer)
                    end
                end
                self.mEquipArtifactInfo[index] = item
            end
        end
    end
end

--- 获取神器数据
function NetworkResData:getEquipArtifactInfo(needClone)
    if not self.mEquipArtifactInfo then
        return {}
    end

    if  needClone then
        return clone(self.mEquipArtifactInfo)
    else
        return self.mEquipArtifactInfo
    end
end


--- 微信红包
-- 设置微信红包信息
--[[
-- 参数
		RedBag :
		{
			WechatSelfEndTime : 2016-10-13T00:00:00
			WechatWorldEndTime : 2016-10-13T00:00:00
		}
]]
function NetworkResData:setRedBagInfo(redBagInfo)
    self.mRedBagInfo = redBagInfo
end
-- 获取微信红包信息
--[[
-- 返回值为：
		RedBag :
		{
			WechatSelfEndTime : 2016-10-13T00:00:00
			WechatWorldEndTime : 2016-10-13T00:00:00
		}
]]
function NetworkResData:getRedBagInfo()
    return self.mRedBagInfo
end

function NetworkResData:updateLiantiInfor(infor)
    if self.mLiantiInfor and self.mLiantiInfor ~= infor and display.getRunningScene() then
        local tempLayer = require("Hero.lianHunDaShiUpdateBoxLayer").new({currentAdd = infor, lastAdd = self.mLiantiInfor})
        display.getRunningScene():addChild(tempLayer)
    end
    self.mLiantiInfor = infor
end

-- ================== 时装数据缓存相关接口 =======================
--- 更新时装列表的缓存数据
--[[
-- 单个装备的信息json格式为：
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    }
--]]
function NetworkResData:updateHeroFashionInfo(heroFashionList)
    self.mHeroFashionList = heroFashionList or {}
end

--- 时装列表中添加一条记录
--[[
-- 参数
    heroFashionItem: 需要添加的数据，数据内容为
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    }
--]]
function NetworkResData:insertHeroFashion(heroFashion)
    self.mHeroFashionList = self.mHeroFashionList or {}
    local isModify = modifyTableItem(self.mHeroFashionList, heroFashion, true)
end

--- 修改时装列表中的一条记录
--[[
-- 参数
    heroFashionItem: 修改后的数据，数据内容为
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyHeroFashion(heroFashion)
    local ret = modifyTableItem(self.mHeroFashionList, heroFashion)
    return ret
end

--[[
-- 删除时装列表中的一批记录
-- 参数
    needDelList: 需要删除的时装记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    }
--]]
function NetworkResData:deleteHeroFashion(needDelList)
    self.mHeroFashionList = self.mHeroFashionList or {}
    deleteTableItems(self.mHeroFashionList, needDelList)
end

--[[
-- 获取时装数据列表
-- 参数：

-- 返回值单个时装的信息为：
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    }
 ]]
function NetworkResData:getHeroFashionList()
    return self.mHeroFashionList
end

--- 获取单个时装信息
--[[
-- 参数：
    heroFashionId: 时装的实例id
-- 返回值：
    {
        Id:实体Id
        FashionModelId:主角时装信息模型Id
    },
 ]]
function NetworkResData:getHeroFashion(heroFashionId)
    for _, item in pairs(self.mHeroFashionList or {}) do
        if heroFashionId == item.Id then
            return item
        end
    end
end

--- 获取玩家拥有某种时装的数量
function NetworkResData:getHeroFashionCountByModelId(modelId)
    local ret = 0
    for _, item in pairs(self.mHeroFashionList or {}) do
        if modelId == item.FashionModelId then
            ret = ret + 1
        end
    end

    return ret
end

--获取用于分解的时装
function NetworkResData:getHeroFashionResolveModel(modelId)
    local fashionList = NetworkResData:getHeroFashionList()
    for k, v in pairs(fashionList) do
        if v.FashionModelId == modelId then
            if v.Step and v.Step == 0 and (not v.IsDressIn or v.IsDressIn == 0) then
                return v
            end
        end
    end
end

--获得用于进阶的时装列表
function NetworkResData:getHeroFashionStepModelList()
    local fashionList = NetworkResData:getHeroFashionList()
    local tempList = {}
    for k, v in pairs(fashionList) do
         if not tempList[v.FashionModelId] then
            local fashionModel = NetworkResData:getHeroFashionStepModel(v.FashionModelId)
            tempList[v.FashionModelId] = fashionModel
        end
    end
    return tempList
end

--获得用于进阶的时装模型
function NetworkResData:getHeroFashionStepModel(modelId)
    local fashionList = NetworkResData:getHeroFashionList()
    local index
    for k, v in pairs(fashionList) do
        if v.FashionModelId == modelId then
            index = k
            if v.Step and v.Step > 0 then
                return v
            end
        end
    end
    return index and fashionList[index]
end

-- ================== 宝石数据缓存相关接口 =======================

--- 更新宝石列表的缓存数据
--[[
-- 单个宝石备的信息json格式为：
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    }
--]]
local function _hydrateGemFields(item)
    if type(item) ~= "table" then return end
    pcall(require, "Config.GemModel")
    local mid = tonumber(item.ModelId or item.GemModelId)
    if mid then
        item.ModelId = mid
    end
    local tempModel = mid and GemModel and GemModel.items and GemModel.items[mid]
    if tempModel then
        item.Lv = tempModel.LV
        item.Limit = tempModel.limit
        item.GemType = tempModel.gemType
    elseif mid and mid >= 20000000 and mid < 20010000 then
        local gType = math.floor(mid / 1000) % 10
        local gLv = mid % 100
        item.Lv = tonumber(item.Lv) or (gLv > 0 and gLv or 1)
        item.Limit = tonumber(item.Limit) or (gType > 0 and gType or 1)
        item.GemType = tonumber(item.GemType) or (gType > 0 and gType or 1)
    end
end

function NetworkResData:updateGemInfo(gemList)
    require("Config.GemModel")
    self.mGemList = {}
    for _, item in ipairs(gemList or {}) do
        _hydrateGemFields(item)
        table.insert(self.mGemList, item)
    end
end

--- 判断玩家是否拥有未上阵的某卡槽的宝石
--[[
    参数
    gemLimit: 获取该卡槽限定类型的宝石，传值为 Data.Enumtype.lua 文件中的 GemLimitType 类型
]]
function NetworkResData:haveUnbattleGem(gemLimit)
    local battleGemList = self.mInFormationData and self.mInFormationData.slotGem or {}
    for _, item in pairs(self.mGemList or {}) do
        if not item.Limit then _hydrateGemFields(item) end
        if item.Limit == gemLimit and not battleGemList[item.Id] then
            return true
        end
    end
    return false
end

--- 宝石列表中添加一条记录
--[[
-- 参数
    gemItem: 需要添加的数据，数据内容为
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    }
--]]
function NetworkResData:insertGemItem(gemItem, skipRefresh)
    require("Config.GemModel")
    self.mGemList = self.mGemList or {}
    local tempItem = gemItem
    _hydrateGemFields(tempItem)

    local isModify = modifyTableItem(self.mGemList, tempItem, true)

    if not skipRefresh then
        CalcPrefData:checkPreferableGem(self.mGemList)
    end
end

--- 修改宝石列表中的一条记录
--[[
-- 参数
    gemItem: 修改后的数据，数据内容为
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    }
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyGemItem(gemItem)
    self.mGemList = self.mGemList or {}
    local tempItem = gemItem
    _hydrateGemFields(tempItem)

    local ret = modifyTableItem(self.mGemList, tempItem)

    CalcPrefData:checkPreferableGem(self.mGemList)

    return ret
end

--[[
-- 删除宝石列表中的一批记录
-- 参数
    needDelList: 需要删除的宝石记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    }
--]]
function NetworkResData:deleteGemItems(needDelList)
    self.mGemList = self.mGemList or {}
    deleteTableItems(self.mGemList, needDelList)

    CalcPrefData:checkPreferableGem(self.mGemList,true)
end

--[[
-- 获取宝石数据列表
-- 参数：
    filter = {   --过滤条件
        unbattle: 为上阵类型，去值为 true  或 false
        gemType: 获取该类型的宝石，如果需要该过滤，传值为 GemModel 中的 gemType
        gemLimit: 获取该卡槽限定类型的宝石，传值为 Data.Enumtype.lua 文件中的 GemLimitType 类型
    }

-- 返回值单个宝石的信息为：
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    }
 ]]
function NetworkResData:getGemList(filter)
    for _, item in pairs(self.mGemList or {}) do
        if type(item) == "table" and (not item.Limit or not item.GemType or not item.Lv) then
            _hydrateGemFields(item)
        end
    end
    if not filter then
        return self.mGemList
    end

    local slotGem = self.mInFormationData and self.mInFormationData.slotGem or {}
    local unbattle, gemType, gemLimit = filter.unbattle, filter.gemType, filter.gemLimit
    local function checkCondition(gemItem)
        if unbattle and slotGem[gemItem.Id] then
            return false
        end
        if gemType and gemType ~= gemItem.GemType then
            return false
        end
        if gemLimit and gemLimit ~= gemItem.Limit then
            return false
        end

        return true
    end

    local ret = {}
    local noClone = filter.noClone
    for _, item in pairs(self.mGemList or {}) do
        if checkCondition(item) then
            table.insert(ret, noClone and item or clone(item))
        end
    end

    return ret
end

--- 获取单个宝石信息
--[[
-- 参数：
    gemId: 宝石的实例id
-- 返回值：
    {
        Id:实体Id
        ModelId:宝石模型Id
        Lv:宝石等级
        Limit:卡槽位置限定
        GemType:宝石类型
    },
 ]]
function NetworkResData:getGem(gemId)
    for _, item in pairs(self.mGemList or {}) do
        if item.Id == gemId then
            return item
        end
    end
end

-- 宝石是否可以升级
--[[
    --参数:
    gemModelId:宝石的模型Id
    --返回值:
    true --可升级
    false -- 不可升级
]]
function NetworkResData:gemIsUpLevel( gemModelId )
    if not gemModelId or not GemModel.items[gemModelId + 1] then
        return false
    end

    local gemList = self:getGemList({unbattle = true})

    local count = 0
    for i,v in ipairs(gemList) do
        if v.ModelId == gemModelId and IdIsValid(v.Id) then
            count = count + 1
            if count >= 3 then
                return true
            end
        end
    end
    return false
end

-- ================== 宠物数据缓存相关接口 =======================

--- 更新宠物列表的缓存数据
--[[
-- 单个宠物的信息json格式为：
    {
        BuffId         = 26120100
        CanUseTalNum   = 40
        Id             = "397e8099-2fc2-4784-a3c9-226a86ae85ee"
        Layer          = 0
        Lv             = 90
        ModelId        = 23010605
        TalentInfoList = {
            }
        TotalNum       = 40
    }
--]]
function NetworkResData:updatePetList(PetList)
    self.mPetList = PetList or {}
    self:refreshPetAssistCache()
end

-- 刷新宠物辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshPetAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mPetList) do
        IdList[item.Id] = item
        modelList[item.ModelId] = modelList[item.ModelId] or {}
        table.insert(modelList[item.ModelId], item)
    end
    self.mPetAssistCache = {modelList = modelList, IdList = IdList}
end

--- 返回所有宠物列表数据
--[[
-- 返回学员列表数据
-- 参数：
    needClone：是否需要返回克隆数据，如果为True，调用者可以对返回值做任何操作而不会影响缓存对学员列表,如果为false，则不能对返回值做任何修改
    needIndex: 是否需要实例Id索引条目, 当needClone为false时，该参数无效
--]]
function NetworkResData:getPetList(needClone, needIndex)
    self.mPetList = self.mPetList or {}
    self.mPetAssistCache = self.mPetAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mPetAssistCache.IdList) or clone(self.mPetList)
    else
        return needIndex and self.mPetAssistCache.IdList or self.mPetList
    end
end
--- 返回宠物,根据参数返回在阵容中的宠物或者非阵容中的宠物
--[[
--  true :上阵宠物   false :非上阵宠物
-- ]]
function NetworkResData:getbattlePetList(isBattle, noClone)
    local battle = {}
    local unBattle = {}
    local inTeam = {}
    local slotInfos = self:getFormationInfo(false).SlotInfos or {}
    for _, slot in ipairs(slotInfos) do
        if slot.Pet and type(slot.Pet) == "table" and slot.Pet.Id and slot.Pet.Id ~= "" then
            inTeam[slot.Pet.Id] = true
        end
    end

    self.mPetAssistCache = self.mPetAssistCache or { modelList = {}, IdList = {} }
    for key, tempPet in pairs(self.mPetAssistCache.IdList) do
        local entry = noClone and tempPet or clone(tempPet)
        if inTeam[key] then
            table.insert(battle, entry)
        else
            table.insert(unBattle, entry)
        end
    end

    return isBattle and battle or unBattle
end

--获取阵容中的宠物(包括所属的人物)
--[[
--Id:实体Id
  slotId:卡槽Id
  HeroId:人物实体Id
-- ]]
function NetworkResData:getFormationPet()
    local temp = {}
    local slotPet = self.mInFormationData and self.mInFormationData.slotPet or {}
    for i,v in pairs(slotPet) do
        if v.Id ~= "" then
            temp[i] = clone(v)
        end
    end

    return temp
end

--- 获取宠物信息,
--[[
-- 参数：
    petId:宠物实例id
--]]
function NetworkResData:getPet(petId, needClone)
    self.mPetAssistCache = self.mPetAssistCache or { modelList = {}, IdList = {} }
    local tempPet = self.mPetAssistCache.IdList[petId]
    if tempPet then
        if needClone == false then
            return tempPet
        end
        return clone(tempPet)
    end
end

--- 修改宠物列表中的一条记录
--[[
-- 修改学员列表中的一条记录
-- 参数
--参考单条宠物信息数据
-- 返回值
    在表中找到对应记录返回true，否则返回false
--]]
function NetworkResData:modifyPetItem(petItem)
    self.mPetList = self.mPetList or {}
    self.mPetAssistCache = self.mPetAssistCache or { modelList = {}, IdList = {} }
    local prevRef = petItem and petItem.Id and self.mPetAssistCache.IdList[petItem.Id]
    local ret = modifyTableItem(self.mPetList, petItem)
    if ret and prevRef and petItem.ModelId and prevRef.ModelId == petItem.ModelId then
        local idxMap = _getOrBuildIdIndex(self.mPetList)
        local stored = self.mPetList[idxMap[petItem.Id]]
        if stored then
            self.mPetAssistCache.IdList[petItem.Id] = stored
            local bucket = self.mPetAssistCache.modelList[petItem.ModelId]
            if bucket then
                for i, v in ipairs(bucket) do
                    if v.Id == petItem.Id then
                        bucket[i] = stored
                        break
                    end
                end
            else
                self:refreshPetAssistCache()
            end
            return ret
        end
    end
    self:refreshPetAssistCache()
    return ret
end

--- 删除宠物列表中的一批记录
--[[
-- 删除学员列表中的一批记录
-- 参数
    needDelList: 需要删除的学员记录列表，其中每条数据的类容为，除了Id，其他字段为可选
    --参考单条宠物信息数据
--]]
function NetworkResData:deletePetItems(needDelList)
    self.mPetList = self.mPetList or {}
    deleteTableItems(self.mPetList, needDelList)
    self:refreshPetAssistCache()
end

--- 插入一条宠物数据(掉落)
--[[
    --参考单条宠物信息数据
 ]]
function NetworkResData:insertPet(petItem, skipRefresh)
    self.mPetList = self.mPetList or {}
    local isModidy = modifyTableItem(self.mPetList, petItem, true)
    if not skipRefresh then
        self:refreshPetAssistCache()
    end
end

--- 战灵
--[[
     Lv:等级,
     Exp:经验,
     ModelId:模型ID
     Id:实体Id
-- ]]
local function _hydrateWarfarespiritFields(item)
    if type(item) ~= "table" then return end
    local mid = tonumber(item.ModelId or item.WarfarespiritModelId)
    if mid and mid > 0 then
        item.ModelId = mid
        item.WarfarespiritModelId = mid
    end
    item.Lv = tonumber(item.Lv) or 0
    local expVal = tonumber(item.Exp or item.EXP) or 0
    item.Exp = expVal
    item.EXP = expVal
end

function NetworkResData:updataWarfarespiritInfo(WarfarespiritInfo)
    self.mWarfarespirit = {}
    for _, item in ipairs(WarfarespiritInfo or {}) do
        if type(item) == "table" then
            _hydrateWarfarespiritFields(item)
            table.insert(self.mWarfarespirit, item)
        end
    end
end

-- 判断战灵的卡槽
--[[
    参数
        Id： 战灵的实例Id
    返回值
        如果战灵未上阵，返回nil
        如果宝石已上阵，返回 slotId
]]
function NetworkResData:getWarfarespiritSlot(WarfarespiritId)
    local betterGemList = self.mInFormationData and self.mInFormationData.slotWarfarespirit or {}
    return betterGemList[WarfarespiritId] and betterGemList[WarfarespiritId].slotId
end
---获取战灵
--[[
--needClone:是否克隆
-- ]]
function NetworkResData:getWarfarespiritInfo(needClone)
    if needClone then
        return clone(self.mWarfarespirit)
    else
        return self.mWarfarespirit
    end
end
---删除战灵
--[[
--战灵数据
-- ]]
function NetworkResData:deleteWarfarespirits(needDelList)
    self.mWarfarespirit = self.mWarfarespirit or {}
    deleteTableItems(self.mWarfarespirit, needDelList)
end
---插入战灵
--[[
--战灵数据
-- ]]
function NetworkResData:insertWarfarespirits(WarfarespiritItem)
    self.mWarfarespirit = self.mWarfarespirit or {}
    if type(WarfarespiritItem) ~= "table" then return false end
    _hydrateWarfarespiritFields(WarfarespiritItem)
    local isModidy = modifyTableItem(self.mWarfarespirit, WarfarespiritItem, true)
    return isModidy
end

--修改战灵
function NetworkResData:modifyWarfarespirits(WarfarespiritItem)
    self.mWarfarespirit = self.mWarfarespirit or {}
    if type(WarfarespiritItem) ~= "table" then return false end
    _hydrateWarfarespiritFields(WarfarespiritItem)
    local ret = modifyTableItem(self.mWarfarespirit,WarfarespiritItem)
    return ret
end

--- 获取玩家拥有某种时装的数量
function NetworkResData:getGemCountByModelId(modelId)
    local ret = 0
    for _, item in pairs(self.mGemList or {}) do
        if item.ModelId == modelId then
            ret = ret + math.max(1, tonumber(item.Num) or 1)
        end
    end
    return ret
end

-- 获取当前限时秒杀活动等级
function NetworkResData:getTimedSpikeTriggerLv()
    return self.mTimespikeTriggerLv or 0
end

-- 获取当前限时赏金活动等级
function NetworkResData:getLimitedBountyTriggerLv()
    return self.mLimitthebountyTriggerLv or 0
end

--获取带金卷充值金额
function NetworkResData:getTodayChargeMoney()
    return self.mTodayChargeMoney or 0
end


                    ---转生材料相关


-- 设置转生材料列表
function NetworkResData:setRebornGoodsList(rebornGoodsList)
    self.mRebornGoodsList = rebornGoodsList or {}
    self:refreshRebornGoodsCache()
end

-- 刷新转生材料辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshRebornGoodsCache()
    self.mRebornGoodsCache = {
        idList = {},
        modelList = {}
    }

    for _, item in pairs(self.mRebornGoodsList) do
        self.mRebornGoodsCache.idList[item.Id] = item

        self.mRebornGoodsCache.modelList[item.ModelId] = self.mRebornGoodsCache.modelList[item.ModelId] or {}
        table.insert(self.mRebornGoodsCache.modelList[item.ModelId], item)
    end
end

function NetworkResData:modifyRebornGoods(modifyItems)
    self.mRebornGoodsList = self.mRebornGoodsList or {}
    -- 根据转生材料模型删除转生材料列表中对应条目
    local function deleteItemByModelId(dataList, modelId)
        local ret = {}
        for index = #dataList, 1, -1 do
            if tonumber(dataList[index].ModelId) == modelId then
                table.insert(ret, dataList[index])
                table.remove(dataList, index)
            end
        end

        return ret
    end

    -- 获取条目原来的数量
    local function getOldItemNum(id, itemList)
        for _, item in pairs(itemList) do
            if item.Id == id then
                return item.Num
            end
        end
        return 0
    end

    for key, itemList in pairs(modifyItems or {}) do
        local modelId = tonumber(key)
        if modelId and type(itemList) == "table" then
            -- 先删除缓存数据中相关模型Id的数据
            local delItemList = deleteItemByModelId(self.mRebornGoodsList, modelId)

            if #itemList > 0 then
                -- 把请求到的数据更新到缓存中（忽略 Num <= 0 的残留条目）
                for index, item in pairs(itemList) do
                    if type(item) == "table" and (tonumber(item.Num) or 0) > 0 then
                        local oldNum = getOldItemNum(item.Id, delItemList)
                        table.insert(self.mRebornGoodsList, item)
                    end
                end
            elseif itemList.Id and (tonumber(itemList.Num) or 0) > 0 then
                local item = itemList
                table.insert(self.mRebornGoodsList, item)
            end
        end
    end

    self:refreshRebornGoodsCache()
end

function NetworkResData:getRebornGoodsList(needClone)
    self.mRebornGoodsList = self.mRebornGoodsList or {}
    if needClone then
        return clone(self.mRebornGoodsList)
    else
        return self.mRebornGoodsList
    end
end


function NetworkResData:findByModelId(modelId)
    return self.mRebornGoodsCache and self.mRebornGoodsCache.modelList and self.mRebornGoodsCache.modelList[modelId]
end

--- 获取玩家拥有某种转生材料的数量
function NetworkResData:getRebornCountByModelId(modelId)
    local ret = 0
    local tempList = (self.mRebornGoodsCache and self.mRebornGoodsCache.modelList and self.mRebornGoodsCache.modelList[modelId]) or {}
    for _, item in pairs(tempList) do
        ret = (tonumber(item.Num) or 0) + ret
    end
    return ret
end

-- 转生材料合成状态数据改变
function NetworkResData:modifyComposeStatusList(composeStatusList)
    self.mComposeStatusList = self.mComposeStatusList or {}
    for _, item in pairs(composeStatusList or {}) do
        if type(item) == "table" and item.GoodsId ~= nil then
            self.mComposeStatusList[item.GoodsId] = item.Status
        end
    end
end

-- 判断转生材料是否可以合成
function NetworkResData:getComposeStatus(modelId)
    return self.mComposeStatusList and self.mComposeStatusList[modelId]
end

--计算转生大师等级
--[[
--返回值: rebornInfo:当前转生大师的加成Info
--       self.mRebornDashiLv:当前的转生大师等级
-- ]]
function NetworkResData:computeDashiInfo()
    local herobornInfo = {}
    self.mRebornDashiLv = nil

    local formationInfo = self:getFormationInfo(false)
    local slotInfos = formationInfo and formationInfo.SlotInfos or {}
    local slotCount = 0
    for i, v in pairs(slotInfos) do
        slotCount = slotCount + 1
        if IdIsValid(v.HeroId) then
            local hero = self:getHero(v.HeroId)
            local step = 0
            if not hero or not hero.RebornId then
                step = 0
            else
                local rebornModel = RebornLvModel.items[hero.RebornId]
                step = rebornModel and rebornModel.rebornNum or 0
            end

            if not self.mRebornDashiLv then
                self.mRebornDashiLv = step
            else
                if step < self.mRebornDashiLv then
                    self.mRebornDashiLv = step
                end
            end
        else
            self.mRebornDashiLv = 0
        end
    end

    if slotCount < 6 then
        self.mRebornDashiLv = 0
    end
    self.mRebornDashiLv = tonumber(self.mRebornDashiLv) or 0
    
    self.mRebornAttr = {
        AP = 0,
        DEF = 0,
        HP = 0,
    }
    for i = 1, self.mRebornDashiLv do
        local activeItem = RebornLvActiveModel and RebornLvActiveModel.items and RebornLvActiveModel.items[i]
        local attr = activeItem and activeItem.PRType
        if attr == "APR" then
            self.mRebornAttr.AP = self.mRebornAttr.AP + (activeItem.PRRatio or 0)
        elseif attr == "DEFR" then
            self.mRebornAttr.DEF = self.mRebornAttr.DEF + (activeItem.PRRatio or 0)
        elseif attr == "HPR" then
            self.mRebornAttr.HP = self.mRebornAttr.HP + (activeItem.PRRatio or 0)
        end
    end
end
function NetworkResData:getRebornLv()
    return self.mRebornDashiLv
end

function NetworkResData:getRebornAttr()
    return self.mRebornAttr
end

-- 保存下神域邀请者的Guid
function NetworkResData:setInvitedInfo( guid )
    self.mGodDomainInvitedId = self.mGodDomainInvitedId or {}
    if guid then
        table.insert(self.mGodDomainInvitedId, guid)
    end
end

function NetworkResData:getInvitedInfo(  )
    local tempIdList = self.mGodDomainInvitedId
    self.mGodDomainInvitedId = nil
    return tempIdList
end

-- 阵决相关数据缓存
function NetworkResData:updateZhenJueInfo( zhenJueList )
    self.mZhenJueList = zhenJueList or {}
end

function NetworkResData:getZhenJueList( isClone, unbattle )
    self.mZhenJueList = self.mZhenJueList or {}
    local ret = {}
    if unbattle then
        local slotZj = (self.mInFormationData and self.mInFormationData.slotZhenJue) or {}
        for i,v in ipairs(self.mZhenJueList) do
            if not slotZj[v.Id] then
                table.insert(ret, v)
            end
        end
    else
        ret = self.mZhenJueList
    end

    if isClone then
        return clone(ret)
    end
    return ret
end

-- 修改阵决碎片的信息
function NetworkResData:modifyZhenJueInfo( modifyItem, skipRefresh )
    self.mZhenJueList = self.mZhenJueList or {}
    modifyTableItem(self.mZhenJueList, modifyItem, true)
    if not skipRefresh and CalcPrefData and CalcPrefData.setZhenJueSlotNotReady then
        CalcPrefData:setZhenJueSlotNotReady()
    end
end

-- 删除阵决碎片的信息
function NetworkResData:deleteZhenJue( deleteList )
    self.mZhenJueList = self.mZhenJueList or {}
    deleteTableItems(self.mZhenJueList, deleteList)
    if CalcPrefData and CalcPrefData.setZhenJueSlotNotReady then
        CalcPrefData:setZhenJueSlotNotReady()
    end
end

-- 获取某一类型的阵决
function NetworkResData:getZhenJueListByType( typeID )
    local tempModels = ZhenjueModel.items
    local ret = {}
    for i,v in ipairs(self.mZhenJueList) do
        local tempModel = tempModels[v.ModelId]
        if tempModel and tempModel.typeID == typeID then
            table.insert(ret, v)
        end
    end
    return ret
end

--根据模型ID获得可用于阵决进阶消耗的阵决
function NetworkResData:getZhenJueUseToStepUpByModelId(modelId)
    local ret = {}
    local inFormationIds = {}
    local fomationInfo = NetworkResData:getFormationInfo(false)
    if fomationInfo and fomationInfo.SlotInfos then
        for _, slotInfo in pairs(fomationInfo.SlotInfos) do
            if slotInfo.Zhenjue then
                for _, zhenJueItem in pairs(slotInfo.Zhenjue) do
                    if zhenJueItem.Id then
                        inFormationIds[zhenJueItem.Id] = true
                    end
                end
            end
        end
    end
    for _, v in ipairs(self.mZhenJueList or {}) do
        if v.ModelId == modelId and (v.UpAttrRecord or 0) < 1 and (v.Step or 0) < 1 and not inFormationIds[v.Id] then
            table.insert(ret, v)
        end
    end
    return ret
end

-- Fast O(1)-early-exit check used by red-dot & formation checks (avoids allocating tables / scanning entire bag)
function NetworkResData:hasZhenJueUseToStepUpByModelId(modelId, needCount, excludeId)
    needCount = tonumber(needCount) or 1
    if needCount <= 0 then return true end
    local slotZj = self.mInFormationData and self.mInFormationData.slotZhenJue
    if not slotZj then
        slotZj = {}
        local fomationInfo = NetworkResData:getFormationInfo(false)
        if fomationInfo and fomationInfo.SlotInfos then
            for _, slotInfo in pairs(fomationInfo.SlotInfos) do
                if slotInfo.Zhenjue then
                    for _, zhenJueItem in pairs(slotInfo.Zhenjue) do
                        if zhenJueItem.Id then
                            slotZj[zhenJueItem.Id] = true
                        end
                    end
                end
            end
        end
    end
    local count = 0
    for _, v in ipairs(self.mZhenJueList or {}) do
        if v.ModelId == modelId and (not excludeId or v.Id ~= excludeId) and (v.UpAttrRecord or 0) < 1 and (v.Step or 0) < 1 and not slotZj[v.Id] then
            count = count + math.max(1, tonumber(v.Num) or 1)
            if count >= needCount then
                return true
            end
        end
    end
    return false
end

-- 初始化阵决碎片
function NetworkResData:setZhenJueDebrisInfo( info )
    local cleaned = {}
    for _, item in ipairs(info or {}) do
        if type(item) == "table" and (tonumber(item.Num) or 0) > 0 then
            local mid = tonumber(item.GoodsModelId)
            if mid then item.GoodsModelId = mid end
            table.insert(cleaned, item)
        end
    end
    self.mZhenJueDebrisList = cleaned
end

-- 更新阵决碎片的信息
function NetworkResData:updateZhenJueDebrisInfo( info )
    self.mZhenJueDebrisList = self.mZhenJueDebrisList or {}
    if type(info) ~= "table" then return end
    local modelIdList = {}
    for k, v in pairs(info) do
        local numK = tonumber(k)
        if numK then
            modelIdList[numK] = k
        end
    end

    -- 删除原来的modelId 相同的数据
    for i = #self.mZhenJueDebrisList, 1, -1 do
        local tempData = self.mZhenJueDebrisList[i]
        local mid = tempData and tonumber(tempData.GoodsModelId)
        if mid and modelIdList[mid] then
            table.remove(self.mZhenJueDebrisList, i)
        end
    end

    -- 把新的数据插入进去（忽略 Num <= 0）
    for _, v in pairs(info) do
        if type(v) == "table" then
            for _, item in ipairs(v) do
                if type(item) == "table" and (tonumber(item.Num) or 0) > 0 then
                    local mid = tonumber(item.GoodsModelId)
                    if mid then item.GoodsModelId = mid end
                    table.insert(self.mZhenJueDebrisList, item)
                end
            end
        end
    end
    invalidateTableIdIndex(self.mZhenJueDebrisList)
end

-- 获取阵决碎片
function NetworkResData:getZhenJueDebrisList( isClone )
    if isClone then
        return clone(self.mZhenJueDebrisList or {})
    end
    return self.mZhenJueDebrisList or {}
end

-- 获取阵决碎片的数量
function NetworkResData:getZhenJueDebrisCountByModelId( modelId )
    local targetMid = tonumber(modelId) or modelId
    local count = 0
    for i, v in ipairs(self.mZhenJueDebrisList or {}) do
        if (tonumber(v.GoodsModelId) or v.GoodsModelId) == targetMid then
            count = (tonumber(v.Num) or 0) + count
        end
    end
    return count
end

-- 初始化宠物技能顺序
function NetworkResData:setPetFormationInfo(info)
    self.mPetFormationInfo = info or {}
end

-- 获取宠物技能顺序
function NetworkResData:getPetFormationInfo(isClone)
    if isClone then
        return clone(self.mPetFormationInfo or {})
    end
    return self.mPetFormationInfo or {}
end

-------------   飞行精灵技能的数据缓存  -------------
function NetworkResData:setChipInfo( chipInfos )
    self.mChipInfo = chipInfos or {}
end

function NetworkResData:getChipInfo( isClone, unComBat )
    self.mChipInfo = self.mChipInfo or {}
    local ret = {}
    if unComBat then
        for i, v in ipairs(self.mChipInfo) do
            if not ModelIdIsValid(v.MountModelId) then
                table.insert(ret, v)
            end
        end
    else
        ret = self.mChipInfo
    end
    return isClone and clone(ret) or ret
end

function NetworkResData:getChipInfoById( id )
    for _, v in ipairs(self.mChipInfo or {}) do
        if v.ChipId == id then
            return v
        end
    end
end

function NetworkResData:modifyChipInfo( modifyItem )
    if type(modifyItem) ~= "table" then return false end
    self.mChipInfo = self.mChipInfo or {}
    local chipId = modifyItem.ChipId or modifyItem.Id
    if not IdIsValid(chipId) then return false end
    local copy = clone(modifyItem)
    copy.ChipId = chipId
    for idx, cur in ipairs(self.mChipInfo) do
        if type(cur) == "table" and (cur.ChipId or cur.Id) == chipId then
            self.mChipInfo[idx] = copy
            return true
        end
    end
    table.insert(self.mChipInfo, copy)
    return false
end

function NetworkResData:insertChip( chipInfos )
    self.mChipInfo = self.mChipInfo or {}
    if type(chipInfos) ~= "table" then return end
    local list = (chipInfos.ChipId ~= nil or chipInfos.Id ~= nil) and { chipInfos } or chipInfos
    for _, v in ipairs(list) do
        if type(v) == "table" then
            self:modifyChipInfo(v)
        end
    end
end

function NetworkResData:deleteChip( chipInfos )
    if not self.mChipInfo or not chipInfos then return end
    local ids = {}
    for _, item in pairs(chipInfos) do
        local cid = type(item) == "table" and (item.ChipId or item.Id) or item
        if cid ~= nil then
            table.insert(ids, cid)
        end
    end
    self:deleteChipByIdList(ids)
end

function NetworkResData:deleteChipByIdList( idList )
    if not self.mChipInfo or not idList then return end
    local delSet = {}
    local hasDel = false
    for _, v in ipairs(idList) do
        if v ~= nil then
            delSet[v] = true
            hasDel = true
        end
    end
    if not hasDel then return end
    local writeIdx = 0
    for readIdx = 1, #self.mChipInfo do
        local cur = self.mChipInfo[readIdx]
        local cid = cur and (cur.ChipId or cur.Id)
        if cur and not delSet[cid] then
            writeIdx = writeIdx + 1
            if writeIdx ~= readIdx then
                self.mChipInfo[writeIdx] = cur
            end
        end
    end
    for i = writeIdx + 1, #self.mChipInfo do
        self.mChipInfo[i] = nil
    end
    _tableIdIndexCache[self.mChipInfo] = nil
end

-- 获取已经在线的时长
function NetworkResData:getOnlineTime( ... )
    local timeDiffVal = math.floor((self:getCurrentTime() - self.mCurLoginTime) / 60)
    return (self.mOnlineTime + timeDiffVal) / 60
end

---------- 神将时装相关 ---------
function NetworkResData:setDemonFashionList( fashionList )
    self.mDemonFashionList = fashionList or {}
end

-- 获取神将时装列表
function NetworkResData:getDemonFashionList( unBattle )
    self.mDemonFashionList = self.mDemonFashionList or {}
    local ret = {}
    if unBattle then
        -- 先获取已经上阵了的fashionIdList
        local tempList = {}
        local slotInfos = self:getFormationInfo(false).SlotInfos or {}
        for _, v in pairs(slotInfos) do
            if type(v) == "table" and v.HeroId and IdIsValid(v.HeroId) then
                local tempHeroInfo = self:getHero(v.HeroId)
                if tempHeroInfo and tempHeroInfo.DemonFashion and IdIsValid(tempHeroInfo.DemonFashion) then
                    tempList[tempHeroInfo.DemonFashion] = 1
                end
            end
        end

        -- 再从所有列表中筛选出未穿戴的
        for _, v in ipairs(self.mDemonFashionList) do
            if v.FashionId and IdIsValid(v.FashionId) and not tempList[v.FashionId] then
                table.insert(ret, v)
            end
        end
    else
        ret = self.mDemonFashionList
    end

    return ret
end

function NetworkResData:insertDemonFashion( list )
    self.mDemonFashionList = self.mDemonFashionList or {}
    if type(list) ~= "table" then return end
    local items = (list.FashionId ~= nil or list.Id ~= nil) and { list } or list
    local idxById = {}
    for i, cur in ipairs(self.mDemonFashionList) do
        local fid = type(cur) == "table" and (cur.FashionId or cur.Id)
        if fid ~= nil then idxById[fid] = i end
    end
    for _, v in ipairs(items) do
        if type(v) == "table" then
            local fid = v.FashionId or v.Id
            local copy = clone(v)
            if fid ~= nil then
                copy.FashionId = fid
                local hit = idxById[fid]
                if hit then
                    self.mDemonFashionList[hit] = copy
                else
                    local newIdx = #self.mDemonFashionList + 1
                    self.mDemonFashionList[newIdx] = copy
                    idxById[fid] = newIdx
                end
            else
                table.insert(self.mDemonFashionList, copy)
            end
        end
    end
end

-- 删除神将时装的信息
function NetworkResData:deleteDemonFashion( deleteList )
    if (not self.mDemonFashionList or not deleteList) then
        return
    end
    local delSet = {}
    local hasDel = false
    for _, item in pairs(deleteList) do
        local fid = type(item) == "table" and (item.FashionId or item.Id) or item
        if fid ~= nil then
            delSet[fid] = true
            hasDel = true
        end
    end
    if not hasDel then return end
    local writeIdx = 0
    for readIdx = 1, #self.mDemonFashionList do
        local srcItem = self.mDemonFashionList[readIdx]
        if srcItem and not delSet[srcItem.FashionId] then
            writeIdx = writeIdx + 1
            if writeIdx ~= readIdx then
                self.mDemonFashionList[writeIdx] = srcItem
            end
        end
    end
    for i = writeIdx + 1, #self.mDemonFashionList do
        self.mDemonFashionList[i] = nil
    end
end

-- 根据时装Id获取ModelId
function NetworkResData:getDemonFashionModelId( fashionId )
    for _, v in ipairs(self.mDemonFashionList or {}) do
        if fashionId == v.FashionId then
            return v.ModelId
        end
    end
end

-- 神将时装碎片
function NetworkResData:setDemonFashioDebris( list )
    local cleaned = {}
    for _, item in ipairs(list or {}) do
        if type(item) == "table" and (tonumber(item.Num) or 0) > 0 then
            local mid = tonumber(item.GoodsModelId)
            if mid then item.GoodsModelId = mid end
            table.insert(cleaned, item)
        end
    end
    self.mDemonFashionDebrisList = cleaned
end

-- 获取神将时装列表
function NetworkResData:getDemonFashionDebrisList( ... )
    self.mDemonFashionDebrisList = self.mDemonFashionDebrisList or {}
    return self.mDemonFashionDebrisList
end

-- 获取神将时装碎片的数量
function NetworkResData:getDemonFashionDebrisCountByModelId( modelId )
    local targetMid = tonumber(modelId) or modelId
    local ret = 0
    for _, v in ipairs(self.mDemonFashionDebrisList or {}) do
        if (tonumber(v.GoodsModelId) or v.GoodsModelId) == targetMid then
            ret = ret + (tonumber(v.Num) or 0)
        end
    end
    return ret
end

-- 更新阵决碎片的信息
function NetworkResData:updateDemonFashionDebrisList( list )
    self.mDemonFashionDebrisList = self.mDemonFashionDebrisList or {}
    if type(list) ~= "table" then return end
    local modelIdList = {}
    for k, v in pairs(list) do
        local numK = tonumber(k)
        if numK then
            modelIdList[numK] = k
        end
    end

    -- 删除原来的modelId 相同的数据
    for i = #self.mDemonFashionDebrisList, 1, -1 do
        local tempData = self.mDemonFashionDebrisList[i]
        local mid = tempData and tonumber(tempData.GoodsModelId)
        if mid and modelIdList[mid] then
            table.remove(self.mDemonFashionDebrisList, i)
        end
    end

    -- 把新的数据插入进去（忽略 Num <= 0）
    for _, v in pairs(list) do
        if type(v) == "table" then
            for _, item in ipairs(v) do
                if type(item) == "table" and (tonumber(item.Num) or 0) > 0 then
                    local mid = tonumber(item.GoodsModelId)
                    if mid then item.GoodsModelId = mid end
                    table.insert(self.mDemonFashionDebrisList, item)
                end
            end
        end
    end
    invalidateTableIdIndex(self.mDemonFashionDebrisList)
end

-- 修改神将时装碎片的信息
function NetworkResData:modifyDemonFashionDebris( modifyItem )
    self.mDemonFashionDebrisList = self.mDemonFashionDebrisList or {}
    if type(modifyItem) == "table" and modifyItem.Num ~= nil and (tonumber(modifyItem.Num) or 0) <= 0 then
        if modifyItem.Id ~= nil then
            deleteTableItems(self.mDemonFashionDebrisList, { modifyItem })
        end
        return
    end
    modifyTableItem(self.mDemonFashionDebrisList, modifyItem, true)
end

-- 删除神将时装碎片的信息
function NetworkResData:deleteDemonFashionDebris( deleteList )
    self.mDemonFashionDebrisList = self.mDemonFashionDebrisList or {}
    deleteTableItems(self.mDemonFashionDebrisList, deleteList)
end

----------------------- 神纹相关 -----------------------
function NetworkResData:setGodindiaSmallList(list)
    self.mGodindiaSmallList = list or {}
    self:updateGodindiaSmallEquippedIds()
    self:refreshGodindiaSmallAssistCache()
    -- 同步清理已不存在于仓库中的“新神纹”ID
    if self.mNewGodindiaSmallList and #self.mNewGodindiaSmallList > 0 then
        local validIds = self.mGodindiaSmallAssistCache and self.mGodindiaSmallAssistCache.IdList or {}
        for i = #self.mNewGodindiaSmallList, 1, -1 do
            if not validIds[self.mNewGodindiaSmallList[i]] then
                table.remove(self.mNewGodindiaSmallList, i)
            end
        end
    end
end

--更新已装备的神纹ID
function NetworkResData:updateGodindiaSmallEquippedIds()
    local equipped = {}
    local equipmentParts = GodIndiaHelper and GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall and GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall() or {}
    local formInfo = NetworkResData:getFormationInfo(false)
    local slotInfo = formInfo and formInfo.SlotInfos or {}
    for _, slotItemInfo in pairs(slotInfo) do
        if type(slotItemInfo) == "table" then
            for _, equipmentPart in ipairs(equipmentParts) do
                local equipmentPartInfo = slotItemInfo[equipmentPart]
                if type(equipmentPartInfo) == "table"
                    and type(equipmentPartInfo.GodindiaSmall) == "table"
                    and IdIsValid(equipmentPartInfo.GodindiaSmall.Id) then
                    equipped[equipmentPartInfo.GodindiaSmall.Id] = true
                end
            end
        end
    end
    self.mGodindiaSmallEquippedIds = equipped
    return self.mGodindiaSmallEquippedIds
end

--获得已装备的神纹ID
function NetworkResData:getGodindiaSmallEquippedIds()
    return self.mGodindiaSmallEquippedIds or {}
end

-- 刷新神纹辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshGodindiaSmallAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mGodindiaSmallList or {}) do
        if type(item) == "table" and item.Id ~= nil then
            IdList[item.Id] = item
            if item.ModelId ~= nil then
                modelList[item.ModelId] = modelList[item.ModelId] or {}
                table.insert(modelList[item.ModelId], item)
            end
        end
    end
    self.mGodindiaSmallAssistCache = {modelList = modelList, IdList = IdList }
end

-- 获取神纹列表
function NetworkResData:getGodindiaSmallList(needClone, needIndex)
    self.mGodindiaSmallList = self.mGodindiaSmallList or {}
    self.mGodindiaSmallAssistCache = self.mGodindiaSmallAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mGodindiaSmallAssistCache.IdList) or clone(self.mGodindiaSmallList)
    else
        return needIndex and self.mGodindiaSmallAssistCache.IdList or self.mGodindiaSmallList
    end
end

-- 神纹添加
function NetworkResData:insertGodindiaSmallList( list )
    self.mGodindiaSmallList = self.mGodindiaSmallList or {}
    self.mNewGodindiaSmallList = self.mNewGodindiaSmallList or {}
    for i, v in ipairs(list or {}) do
        local isModify = modifyTableItem(self.mGodindiaSmallList, v, true)
        if not isModify and v.Id and not self:idInNewGodindiaSmallList(v.Id) then
            table.insert(self.mNewGodindiaSmallList, v.Id)
        end
    end
    self:refreshGodindiaSmallAssistCache()
    CalcPrefData:setGodIndiaSmallSlotNotReady()
end

-- 删除神纹的信息
function NetworkResData:deleteGodindiaSmall( deleteList )
    if (not self.mGodindiaSmallList or not deleteList) then
        return
    end
    
    deleteTableItems(self.mGodindiaSmallList, deleteList)
    for _, item in pairs(deleteList) do
        local id = type(item) == "table" and item.Id or item
        if id ~= nil then self:clearGodindiaSmallId(id) end
    end
    self:refreshGodindiaSmallAssistCache()
    CalcPrefData:setGodIndiaSmallSlotNotReady()
end

-- 修改神纹的信息
function NetworkResData:modifyGodindiaSmall(item)
    self.mGodindiaSmallList = self.mGodindiaSmallList or {}
    local ret = modifyTableItem(self.mGodindiaSmallList, item)
    self:refreshGodindiaSmallAssistCache()
    CalcPrefData:setGodIndiaSmallSlotNotReady()
    return ret
end
----------------------- 铭刻相关 -----------------------
function NetworkResData:setGodindiaBigList(list)
    self.mGodindiaBigList = list or {}
    self:updateGodindiaBigEquippedIds()
    self:refreshGodindiaBigAssistCache()
    if self.mNewGodindiaBigList and #self.mNewGodindiaBigList > 0 then
        local validIds = self.mGodindiaBigAssistCache and self.mGodindiaBigAssistCache.IdList or {}
        for i = #self.mNewGodindiaBigList, 1, -1 do
            if not validIds[self.mNewGodindiaBigList[i]] then
                table.remove(self.mNewGodindiaBigList, i)
            end
        end
    end
end

--更新已装备的铭刻ID
function NetworkResData:updateGodindiaBigEquippedIds()
    local equipped = {}
    local formInfo = NetworkResData:getFormationInfo(false)
    local slotInfo = formInfo and formInfo.SlotInfos or {}
    for _, slotItemInfo in pairs(slotInfo) do
        if type(slotItemInfo) == "table" then
            local godIndiaBigInfo = slotItemInfo.GodindiaBig
            if type(godIndiaBigInfo) == "table" and IdIsValid(godIndiaBigInfo.Id) then
                equipped[godIndiaBigInfo.Id] = true
            end
        end
    end
    self.mGodindiaBigEquippedIds = equipped
    return self.mGodindiaBigEquippedIds
end

--获得已装备的神纹ID
function NetworkResData:getGodindiaBigEquippedIds()
    return self.mGodindiaBigEquippedIds or {}
end

-- 刷新神纹辅助缓存，主要用于数据获取时效率优化
function NetworkResData:refreshGodindiaBigAssistCache()
    local modelList, IdList = {}, {}
    for _, item in pairs(self.mGodindiaBigList or {}) do
        if type(item) == "table" and item.Id ~= nil then
            IdList[item.Id] = item
            if item.ModelId ~= nil then
                modelList[item.ModelId] = modelList[item.ModelId] or {}
                table.insert(modelList[item.ModelId], item)
            end
        end
    end
    self.mGodindiaBigAssistCache = {modelList = modelList, IdList = IdList }
end

-- 获取神纹列表
function NetworkResData:getGodindiaBigList(needClone, needIndex)
    self.mGodindiaBigList = self.mGodindiaBigList or {}
    self.mGodindiaBigAssistCache = self.mGodindiaBigAssistCache or { modelList = {}, IdList = {} }
    if needClone then
        return needIndex and clone(self.mGodindiaBigAssistCache.IdList) or clone(self.mGodindiaBigList)
    else
        return needIndex and self.mGodindiaBigAssistCache.IdList or self.mGodindiaBigList
    end
end

-- 铭刻添加
function NetworkResData:insertGodindiaBigList(list)
    self.mGodindiaBigList = self.mGodindiaBigList or {}
    self.mNewGodindiaBigList = self.mNewGodindiaBigList or {}
    for i, v in ipairs(list or {}) do
        local isModify = modifyTableItem(self.mGodindiaBigList, v, true)
        if not isModify and v.Id and not self:idInNewGodindiaBigList(v.Id) then
            table.insert(self.mNewGodindiaBigList, v.Id)
        end
    end
    NetworkResData:refreshGodindiaBigAssistCache()
    CalcPrefData:setGodIndiaBigSlotNotReady()
end

-- 删除铭刻的信息
function NetworkResData:deleteGodindiaBig(deleteList)
    if (not self.mGodindiaBigList or not deleteList) then
        return
    end
    
    deleteTableItems(self.mGodindiaBigList, deleteList)
    for _, item in pairs(deleteList) do
        local id = type(item) == "table" and item.Id or item
        if id ~= nil then self:clearGodindiaBigId(id) end
    end
    NetworkResData:refreshGodindiaBigAssistCache()
    CalcPrefData:setGodIndiaBigSlotNotReady()
end

-- 修改铭刻的信息
function NetworkResData:modifyGodindiaBig(item)
    self.mGodindiaBigList = self.mGodindiaBigList or {}
    local ret = modifyTableItem(self.mGodindiaBigList, item)
    NetworkResData:refreshGodindiaBigAssistCache()
    CalcPrefData:setGodIndiaBigSlotNotReady()
    return ret
end

--更新某个卡槽铭刻
function NetworkResData:modifyGodindiaBigOfSlotItem(slotIndex, godIndiaBigInfo)
    if not self.mFormationInfo or not self.mFormationInfo.SlotInfos or not self.mFormationInfo.SlotInfos[slotIndex] then
        return
    end
    self.mFormationInfo.SlotInfos[slotIndex].GodindiaBig = clone(godIndiaBigInfo)
    self:updateGodindiaBigEquippedIds()
end

-- -------------------- 新神纹相关 -----------------------------------
--- 获取新得到神纹的Id列表
function NetworkResData:getNewGodindiaSmallList()
    return self.mNewGodindiaSmallList
end

--- 新得到神纹的Id列表是否为空
function NetworkResData:newGodindiaSmallListisEmpty()
    return not self.mNewGodindiaSmallList or #self.mNewGodindiaSmallList == 0
end

--- 神纹是否在新得到的Id列表中
function NetworkResData:idInNewGodindiaSmallList(id)
    if not id or self:newGodindiaSmallListisEmpty() then
        return false
    end
    for index, item in pairs(self.mNewGodindiaSmallList) do
        if item == id then
            return true
        end
    end
    return false
end

--- 清除新得到神纹Id列表中值，如参数 equipId 不为nil，则只把该equipId从列表中清除，否则清除所有
function NetworkResData:clearGodindiaSmallId(id)
    if id then
        if not self.mNewGodindiaSmallList then return end
        for index = #self.mNewGodindiaSmallList, 1, -1 do
            if self.mNewGodindiaSmallList[index] == id then
                table.remove(self.mNewGodindiaSmallList, index)
            end
        end
    else
        self.mNewGodindiaSmallList = {}
    end
end

-- -------------------- 新铭刻相关 -----------------------------------
--- 获取新得到铭刻的Id列表
function NetworkResData:getNewGodindiaBigList()
    return self.mNewGodindiaBigList
end

--- 新得到铭刻的Id列表是否为空
function NetworkResData:newGodindiaBigListisEmpty()
    return not self.mNewGodindiaBigList or #self.mNewGodindiaBigList == 0
end

--- 铭刻是否在新得到的Id列表中
function NetworkResData:idInNewGodindiaBigList(id)
    if not id or self:newGodindiaBigListisEmpty() then
        return false
    end
    for index, item in pairs(self.mNewGodindiaBigList) do
        if item == id then
            return true
        end
    end
    return false
end

--- 清除新得到铭刻Id列表中值，如参数 equipId 不为nil，则只把该equipId从列表中清除，否则清除所有
function NetworkResData:clearGodindiaBigId(id)
    if id then
        if not self.mNewGodindiaBigList then return end
        for index = #self.mNewGodindiaBigList, 1, -1 do
            if self.mNewGodindiaBigList[index] == id then
                table.remove(self.mNewGodindiaBigList, index)
            end
        end
    else
        self.mNewGodindiaBigList = {}
    end
end

-- 时区值信息
function NetworkResData:setZoneInfo(value)
    self.mZoneInfo = value
end

function NetworkResData:getZoneInfo()
    return self.mZoneInfo
end
