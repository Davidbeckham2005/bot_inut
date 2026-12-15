--[[
    文件名：Notification.lua
    描述：自定义消息分发类，用于控制控件数据的自动更新
    创建人：heguanghui
    创建时间：2015.4.13
-- ]]

-- 消息通知类
Notification = {
    -- 消息通知保存
    _notifyTable = {},
    _moduleFunc = {}
}

-- 事件通知的名称
EventsName = {
    eHeadImageId        = "eHeadImageId",    -- 玩家头像使用的哪个学员资源的学员模型Id
    ePlayerName         = "ePlayerName",     -- 玩家昵称
    eLv                 = "eLv",            -- 玩家等级
    eFAP                = "eFAP",           -- 战斗力
    eVip                = "eVip",           -- Vip等级
    eVITNextRecoverTime = "eVITNextRecoverTime",    -- 下次体力恢复时间戳
    eSTAMaxNum          = "eSTAMaxNum",             -- 耐力上限
    eSTANextRecoverTime = "eSTANextRecoverTime",    -- 下次耐力恢复时间戳
    eEXP                = "eEXP",       -- "经验值"
    eVIT                = "eVIT",       -- "体力值"
    eSTA                = "eSTA",       -- "耐力值"
    eVipEXP             = "eVipEXP",    -- "Vip经验"
    eIfCharge           = "eIfCharge",  -- 是否已首冲
    eDiamond            = "eDiamond",   -- "钻石"
    eGold               = "eGold",      -- "金币"
    eContribution       = "eContribution", -- "贡献"
    eCredit             = "eCredit",    -- "学分"
    ePVPCoin            = "ePVPCoin",   -- "声望"
    eHeroCoin           = "eHeroCoin",  -- "精元"
    eHeroEXP            = "eHeroEXP",   -- "将魂"
    eGDDHCoin           = "eGDDHCoin",  -- "功勋"
    eBossCoin           = "eBossCoin",  -- "Boss积分"
    eGXCoin             = "eGXCoin",    -- "妖灵碎片"
    eGXExp              = "eGXExp",     -- "妖灵经验"
    eZBCoin             = "eZBCoin",    -- "卡牌碎片"
    eStarId             = "eStarId",    -- 玩家点星节点Id
    eAppErrorLevel      = "eAppErrorLevel", -- 服务器收集客户端调试信息的等级
    eGuildId            = "eGuildId",           --
    eMarqueeInterval    = "eMarqueeInterval",   --
    eXYCurCount         = "eXYCurCount",    -- 寻玉次数
    eTowerCount         = "eTowerCount",    -- 妖灵塔的层数
    eMerit              = "eMerit",         -- 战功
    ePetCoin              = "ePetCoin",         -- 兽币
    ePetEXP             = "ePetEXP",         -- 兽魂
    eHasDrawSuccessReward   = "eHasDrawSuccessReward",  --七日大奖是否领取
    eMonthCardExpireTime    = "eMonthCardExpireTime",   --月卡过期时间
    eIfDisableSendMsg       = "eIfDisableSendMsg",      -- 是否需要禁止玩家聊天
    eIsZhiZunFirstCharge    = "eIsZhiZunFirstCharge", -- 是否显示首充
    eFashionModelId     = "eFashionModelId", -- 主角穿戴的时装模型Id

    -- 小红点相关事件名称的前缀，由于小红点事件与模块Id相关，具体有哪些需要根据配置表确定，
    -- 所以事件名称的格式为 "eRedDot"+模块Id， 如：“eRedDot1100”（武将模块的小红点）
    eRedDotPrefix = "eRedDot",
    -- 队伍卡槽小红点相关事件名称的前缀，格式为 “eSlotRedDot” + SlotId, 如：“eSlotRedDot1” (队伍第一个卡槽的小红点)
    eSlotRedDotPrefix = "eSlotRedDot",
    -- 道具数量改变小红点相关事件名称的前缀， 格式为 “ePropRedDot” + ModelId, 如："ePropRedDot16050003" (召唤符改变的小红点)
    ePropRedDotPrefix = "ePropRedDot",
    -- 限购信息改变小红点相关事件名称的前缀，格式为 “eExchangeRedDot” + dayIndex, 如： “eExchangeRedDot1” （限购第一天的小红点）
    eExchangeRedDotPrefix = "eExchangeRedDot",
    -- pvp排名兑换的小红点点
    ePvpRankBuy = "ePvpRankBuyRedDot",
    -- 神装殿商店的小红点
    eXZYYStore = "eXZYYStoreRedDot",
    -- 刷新工会大厅小红点的事件名称
    eGuildHomeAll = "eGuildHomeAllRedDot",
    -- 宝物碎片数量改变小红点相关事件名称的前缀， 格式为 “eTreasureDebrisRedDot” + ModelId, 如："eTreasureDebrisRedDot15040101" (召唤符改变的小红点)
    eTreasureDebrisRedDotPrefix = "eTreasureDebrisRedDot",

    -- 道具new标识事件名称前缀，格式为 "ePropNew" + 道具实例Id， 如：“ePropNew600123000-0007-0600-0000-000000000009”
    ePropNewPrefix = "ePropNew",
    -- 装备new标识事件名称前缀，格式为 "eEquipNew" + 道具实例Id， 如：“eEquipNew600123000-0007-0600-0000-000000000009”
    eEquipNewPrefix = "eEquipNew",
    -- 宝物new标识事件名称前缀，格式为 "eTreasureNew" + 道具实例Id， 如：“eTreasureNew600123000-0007-0600-0000-000000000009”
    eTreasureNewPrefix = "eTreasureNew",
    -- 人物new标识事件名称前缀，格式为 "eHeroNew" + 道具实例Id， 如：“eHeroNew600123000-0007-0600-0000-000000000009”
    eHeroNewPrefix = "eHeroNew",
    -- 新开限时活动标识事件名称
    eNewTimedActivity = "eNewTimedActivity",

    -- 副本引导开始和结束(用来判断HomeScene里的手指是否显示) by chengjia
    eCopyGuideStart = "eCopyGuideStart",
    eCopyGuideEnd = "eCopyGuideEnd",

    -- 有新的聊天消息
    eChatNewMsg = "eChatNewMsg",
    -- 组队副本提示 by chengjia
    eTeamCopy = "eTeamCopy",
    -- 西漠邀请事件
    eTeambattleInvite = "eTeambattleInvite",
    -- 公会BOSS排行事件
    eGuildBossRank = "eGuildBossRank",
    -- 公会BOSS鼓舞事件
    eGuildBossBoost = "eGuildBossBoost",
    -- 拍卖变化事件
    eAuctionChange = "eAuctionChange",
    -- 微信红包信息改变事件
    eWeChatRedBagChange = "eWeChatRedBagChange",

    --普天同庆红包
    eCelebrate = "eCelebrate",

    -- 神域争霸
    eGoddoMainMatch  = "eGoddoMainMatch",       -- 开始组队
    eGoddoMainTeam   = "eGoddoMainTeam",        -- 队伍信息变化
    eGoddoMainChat   = "eGoddoMainChat",        -- 队伍聊天
    eGoddoMainInvite = "eGoddoMainInvite",      -- 组队邀请

    eGodDomainGlory  = "eGodDomainGlory",       -- 神域争霸荣誉点

    eGuildFB          = "eGuildFB",             -- 公会副本章节进度变化
    eGuildFBChallenge = "eGuildFBChallenge",    -- 公会副本章节进度变化

    ePetTeamHuntInvite = "ePetTeamHuntInvite",  -- 宠物组队邀请
    eTeamhuntChange    = "eTeamhuntChange",     -- 组队狩猎队伍信息变更

    eFairPvp         = "eFairPvp",              -- 万古会匹配成功

    eUncharted = "eUncharted",                  -- 匹配成功

    --秘境领地争夺
    eUnchartedTerritory = "eUnchartedTerritory",
}

--[[
    params:
    node: 绑定的结点, 不能设置为Layer中的self变量
    notifyFunc: 事件回调函数
    nameList: 事件名或者是事件列表
--]]
function Notification:registerAutoObserver(node, notifyFunc, nameList)
    local function registerOneObserver(name)
        --查找是否存在此name
        if not self._notifyTable[name] then
            self._notifyTable[name] = {}
        end

        -- 不能对相同node注册相同的事件
        for i,v in ipairs(self._notifyTable[name]) do
            if v.node == node then
                return
            end
        end
        table.insert(self._notifyTable[name], {node=node, func=notifyFunc})
    end
    
    local addedNames = {}
    if type(nameList) == "table" then
        for _, name in ipairs(nameList) do
            registerOneObserver(name)
            table.insert(addedNames, name)
        end
    elseif nameList ~= nil then
        registerOneObserver(nameList)
        table.insert(addedNames, nameList)
    end

    -- 累计同一 node 上所有已注册事件名，避免多次调用 registerAutoObserver 互相覆盖 cleanup 句柄导致泄漏
    self._nodeAutoNames = self._nodeAutoNames or setmetatable({}, { __mode = "k" })
    local tracked = self._nodeAutoNames[node]
    local needBindCleanup = (tracked == nil)
    if not tracked then
        tracked = {}
        self._nodeAutoNames[node] = tracked
    end
    for _, name in ipairs(addedNames) do
        tracked[name] = true
    end

    if needBindCleanup and node and type(node.registerScriptHandler) == "function" then
        -- 添加自动删除事件
        node:registerScriptHandler(function(eventType)
            if eventType == "cleanup" then
                local namesMap = self._nodeAutoNames and self._nodeAutoNames[node]
                if namesMap then
                    for name, _ in pairs(namesMap) do
                        self:unregisterObserver(node, name)
                    end
                    self._nodeAutoNames[node] = nil
                end
            end
        end)
    end
end

function Notification:unregisterObserver(node, name)
    if self._notifyTable[name] then
        -- 移除事件对应的node
        for i = #self._notifyTable[name], 1, -1 do
            if node == self._notifyTable[name][i].node then
                table.remove(self._notifyTable[name], i)
            end
        end
    end
end

function Notification:postNotification(name, data)
    local list = self._notifyTable[name]
    if list and #list > 0 then
        -- 快照迭代：避免回调中关闭界面触发 unregisterObserver 导致后续监听器被跳过
        local snapshot = {}
        for i = 1, #list do
            snapshot[i] = list[i]
        end
        for i = 1, #snapshot do
            local v = snapshot[i]
            if v and v.node and not tolua.isnull(v.node) and type(v.func) == "function" then
                local ok, err = pcall(v.func, v.node, data)
                if not ok then
                    print("[Notification] observer error:", tostring(name), tostring(err))
                end
            end
        end
    end
end

function Notification:clean()
    -- 清空所有通知消息
    self._notifyTable = {}
    self._nodeAutoNames = setmetatable({}, { __mode = "k" })
end


-- 设置聊天界面的注册函数
--[[
-- ModuleSub :功能块
-- func:回调函数 (如果该值为nil,表明清空,在执行回调函数的时候, 返回的第一个参数为服务器返回数据, 第二个参数为调用者自定义数据)
-- data:回调函数的参数
-- ]]
function Notification:setCallFunc(ModuleSub, func, data)
    self._moduleFunc[ModuleSub] = {}
    self._moduleFunc[ModuleSub].func = func
    self._moduleFunc[ModuleSub].data = data
end

function Notification:callFunc(ModuleSub, responseData)
    if self._moduleFunc[ModuleSub] then
        if self._moduleFunc[ModuleSub].func then
            self._moduleFunc[ModuleSub].func(responseData, self._moduleFunc[ModuleSub].data)
        end
    end
end