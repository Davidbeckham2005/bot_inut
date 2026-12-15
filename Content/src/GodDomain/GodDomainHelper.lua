--[[
    文件名：GodDomainHelper.lua
    描述：神域争霸Helper（单例）
    创建人：peiyaoqiang
    创建时间：2016.6.24
-- ]]
GodDomainHelper = {
    socketMgr = nil,
    url = nil,              -- 服务器URL
    worldSize = {0, 0},     -- 地图大小
    heartTick = 0,          -- 心跳计时

    myTeamName = nil,       -- 我所在的阵营
    playerList = {},        -- 队员（飞行器）信息列表
    enterResInfo = {},      -- 当前进入的资源点信息
    teamResCount = 0,       -- 我方据点个数
    enemyResCount = 0,      -- 敌方据点个数
    teamResScore = 0,       -- 我方资源点数
    enemyResScore = 0,      -- 敌方资源点数
    remainTime = 1800,      -- 游戏倒计时
    chatCache = {},         -- 聊天消息列表
    reportList = {},        -- 战绩列表
    rebirthTime = 0,        -- 复活倒计时
    battleResultData = nil, -- 战场结束数据

    -- 资源点列表，除了基本属性，还需要维护各个据点的被占领状态
    allResList = clone(GoddomainPointModel.items),

    -- 玩家拥有的法器列表
    mountList = {},
    currMountModelId = 26010001,
    currMountLv = 1,
    currMountSkillSlotInfo = {},

    mBuffUpdateList = {},
}

GodDomainHelper.BuffStatus = {
    eReady = 1,         -- 技能就绪,可以使用
    eInUse = 2,         -- 技能正在使用中
    eInCD = 3,          -- 技能正在CD中
    eRemove = 4,
}

local Cache = {}

function Cache:set(key, value)
    if not self._cache then
        self._cache = {}
    end
    self._cache[key] = value

    -- 存储更新日期
    if not self._tiCachee then
        self._tiCachee = {}
    end
    self._tiCachee[key] = self:getCurrentDay()
end

function Cache:get(key)
    if self._cache and key and self._tiCachee then
        if self._tiCachee[key] ~= self:getCurrentDay() then
            self._cache[key] = nil
        end
        return self._cache[key]
    end
end

function Cache:clean()
    self._cache = {}
    self._tiCachee = {}
end

function Cache:getCurrentDay()
    local timeTable = os.date("*t");
    return timeTable.day
end

--  缓存下神域的一些数据
GodDomainHelper.Cache = Cache

-- 服务器确定阵营名
GodDomainHelper.teamA = "A"
GodDomainHelper.teamB = "B"

GodDomainHelper.enumFootholdStatus = {
    clear       = 0,       -- 空闲
    teamIng     = 1,       -- 我方正在占领
    teamEnd     = 2,       -- 我方已经占领
    enemyIng    = 3,       -- 敌人正在占领
    enemyEnd    = 4,       -- 敌人已经占领
}

GodDomainHelper.enumAerocraftType = {
    myself      = 0,       -- 自己
    teammate    = 1,       -- 队友
    enemy       = 2,       -- 敌人
}

-- GodDomainHelper事件集合
GodDomainHelper.Events = {
    eGodDomainEnterBattle       = "eGodDomainEnterBattle",            -- 进入战场通知
    eGodDomainResCountChanged   = "eGodDomainResCountChanged",        -- 战场上占领资源数量变化
    eGodDomainPosTargetChanged  = "eGodDomainPosTargetChanged",       -- 某玩家的位置变化
    eGodDomainEnterOrQuiteRes   = "eGodDomainEnterOrQuiteRes",        -- 某玩家进入或退出了资源点
    eGodDomainFightOver         = "eGodDomainFightOver",              -- 通知战斗结束及结果
    eGodDomainResInfo           = "eGodDomainResInfo",                -- 当前资源点数据
    eGodDomainChatInfo          = "eGodDomainChatInfo",               -- 聊天消息
    eGodDomainPlayerChatInfo    = "eGodDomainPlayerChatInfo",         -- 玩家聊天消息
    eGodDomainFightResult       = "eGodDomainFightResult",            -- 战场结束
    eGodDomainCancelTeam        = "eGodDomainCancelTeam",             -- 某玩家取消了组队
    eGodDomainUseSkill          = "eGodDomainUseSkill",               -- 玩家使用了技能
}

-- 进入比赛
function GodDomainHelper:connect(callFunc, faildFunc)
    if (self.url == nil) then
        return
    end
    self.heartTick = NetworkResData:getCurrentTime()

    -- 防止重复连接
    if (self.socketMgr ~= nil) then
        if callFunc then
            callFunc()
        end
        return
    end

    -- 设置世界的大小
    local size = ui.getImageSize("syzb_21.jpg")
    GodDomainHelper:setWorldSize(size)

    -- 连接服务器
    self.socketMgr = require("Chat.SocketMng")
    self.socketMgr:addGlobalPushFunc("BattleInfo", handler(self, self.battleInfoCallback))
    self.socketMgr:addGlobalPushFunc("MoveInfo", handler(self, self.moveInfoCallback))
    self.socketMgr:addGlobalPushFunc("ResPointStatus", handler(self, self.resPointStatusCallback))
    self.socketMgr:addGlobalPushFunc("PlayerEnterOrQuite", handler(self, self.playerEnterOrQuiteCallback))
    self.socketMgr:addGlobalPushFunc("ChatInfo", handler(self, self.chatInfoCallback))
    self.socketMgr:addGlobalPushFunc("LoginAgainInfo", handler(self, self.loginAgainInfoCallback))
    self.socketMgr:addGlobalPushFunc("FightInfo", handler(self, self.fightInfoCallback))
    self.socketMgr:addGlobalPushFunc("ResInfo", handler(self, self.resPointInfoCallback))
    self.socketMgr:addGlobalPushFunc("BattleResult", handler(self, self.fightResultCallback))
    self.socketMgr:addGlobalPushFunc("CancelTeam", handler(self, self.cancelTeamCallback))
    self.socketMgr:addGlobalPushFunc("ResourceOutputInfo", handler(self, self.resOutputCallback))
    self.socketMgr:addGlobalPushFunc("SkillEffect", handler(self, self.skillEffectCallback))

    -- 如服务器连接异常断开并重连失败，则提示重新进入
    self.socketMgr:addGlobalPushFunc(self.socketMgr.globalDisconnectName, function ()
        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage             = "c_43.png",
            title               = TR("提示"),
            closeBtnImage       = "",
            content             = TR("服务器连接已断开，点击确定重新进入!"),
            middleBtnTitle      = TR("确定"),
            middleBtnCallback   = function ( ... )
                self:leave()
                game.replaceScene(require("GodDomain.GodDomainStartScene").new())
            end
        })
        cc.Director:getInstance():getRunningScene():addChild(messageBox, 256)
    end)
    self.socketMgr:new(
        self.url,
        function()
            if callFunc then
                callFunc()
            end
        end,
        function()
            if faildFunc then
                faildFunc()
            end
        end)

    -- 开启心跳倒计时
    self.heartSheduler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function (dt)
        if self.socketMgr and self.socketMgr:isConnected() then
            -- 检查是否需要发送心跳包
            if (NetworkResData:getCurrentTime() - self.heartTick) > 30 then
                self.socketMgr:sendMessage({ModuleName = "Player", MethodName = "Beat", Parameters = {}})
                self.heartTick = NetworkResData:getCurrentTime()
            end
        end
    end, 1, false)
end

function GodDomainHelper:scheduleTime()
    local function update( dt )
        -- 战斗倒计时
        if self.remainTime > 0 then
            self.remainTime = self.remainTime - 1
        end

        -- 占领资源计算
        if self.teamResCount > 0 then
            self.teamResScore = self.teamResScore + GoddomainPointoutputRelation.items[self.teamResCount].getResourcePerSecond
        end

        if self.enemyResCount > 0 then
            self.enemyResScore = self.enemyResScore + GoddomainPointoutputRelation.items[self.enemyResCount].getResourcePerSecond
        end

        -- 计算复活剩余时间
        if self.rebirthTime > 0 then
            self.rebirthTime = self.rebirthTime - 1
        end

        -- 占领倒计时
        if self.enterResInfo and self.enterResInfo.Time then
            self.enterResInfo.Time = self.enterResInfo.Time - 1
        end

        -- 更新技能信息
        self:updateSkill(dt)

        -- 所有玩家的位置移动(仅处于移动状态时)
        for _,v in ipairs(self.playerList) do
            if v.Status == 2 then
                local stepX = v.TargetPos[1] - v.CurPos[1]
                local stepY = v.TargetPos[2] - v.CurPos[2]
                local distance = math.sqrt(math.pow(stepX, 2) + math.pow(stepY, 2))
                if distance > 0 then
                    local speedPerSecond = v.Speed--self:getMountSpeed(v.MountModelId, v.MountModelLevel)
                    if stepX ~= 0 then
                        v.CurPos[1] = v.CurPos[1] + (speedPerSecond * stepX) / distance
                    end
                    if stepY ~= 0 then
                        v.CurPos[2] = v.CurPos[2] + (speedPerSecond * stepY) / distance
                    end
                end
            end
        end
    end

    if not self.socketSheduler then
        -- 创建定时器
        self.socketSheduler = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function (dt)
            if self.socketMgr and self.socketMgr:isConnected() and self.myTeamName then
                update(dt)
            end
        end, 1, false)
    end
end

-- 离开比赛
function GodDomainHelper:leave()
    -- 销毁定时器
    if self.heartSheduler then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.heartSheduler)
        self.heartSheduler = nil
    end

    if self.socketSheduler then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.socketSheduler)
        self.socketSheduler = nil
    end

    if (self.socketMgr ~= nil) then
        -- 关闭socket，删除断线回调
        self.socketMgr:delGlobalPushFunc(self.socketMgr.globalDisconnectName)
        self.socketMgr:destroy()
        self.socketMgr = nil
    end
end

function GodDomainHelper:resetCache()
    -- 清空缓存数据
    self.url = nil
    self.myTeamName = nil
    self.playerList = {}
    self.enterResInfo = {}
    self.teamResCount = 0
    self.enemyResCount = 0
    self.teamResScore = 0
    self.enemyResScore = 0
    self.remainTime = 1800
    self.chatCache = {}
    self.reportList = {}
    self.rebirthTime = 0
    self.battleResultData = nil
    self.allResList = clone(GoddomainPointModel.items)
    self.mountList = {}
    self.currMountModelId = 26010001
    self.currMountLv = 1
    self.currMountSkillSlotInfo = {}
    self.mBuffUpdateList = {}
    self.selfInfoIdx = nil
end

-- 战场结束，界面关闭时调用此方法，防止数据出错时不断显示战场结算
function GodDomainHelper:clearUpBattleResult()
    self.battleResultData = nil
end

-- 位置数据翻转，仅自己处于B阵营时
function GodDomainHelper:convertPosArray(pos)
    if self.myTeamName == GodDomainHelper.teamB then
        if pos.x or pos.y then
            return cc.p(self.worldSize[1] - pos.x, self.worldSize[2] - pos.y)
        else
            return {self.worldSize[1] - pos[1], self.worldSize[2] - pos[2]}
        end
    end
    return pos
end

--[[---------------------------------解析服务端返回的数据---------------------------------------]]

-- 推送类型:首次登陆,推送整个战场的初始信息
--[[
    {
    "InfoName":"BattleInfo",
    "Info '类型:([]map[string]interface{})'":
        [
            {
            "Name": "玩家名称",
            "PlayerId": "玩家id",
            "MountModelId": "法宝id",
            "TeamName": "玩家阵营",
            "BornPoint": "出生点"
            }
        ]
    }
--]]
function GodDomainHelper:battleInfoCallback(data)
    -- 清空缓存
    self:resetCache()
    self.battleResultData = nil

    -- 需要处理下, 把玩家的主动技能处理进去
    for i, v in ipairs(data.Info) do
        local tempTable = {}
        for _, buffId in ipairs(v.SkillIds) do
            local tempBuffModel = GoddomainChipbuffModel.items[buffId] 
            if tempBuffModel.buffFireType == 1 then
                table.insert(tempTable, {
                    SkillId     = buffId,
                    CdTime      = 0,
                    ValidTime   = 0,
                })
            end
        end
        data.Info[i].ActiveSkillsInfo = tempTable
        data.Info[i].ReceiveActiveSkillInfo = {}
    end
    self:splitAllPlayerData(data.Info)

    -- 初始化资源点状态
    for _,v in ipairs(self.allResList) do
        v.occupyState = GodDomainHelper.enumFootholdStatus.clear
    end
    -- 开启定时器
    self:scheduleTime()

    -- 通知进入战场页面
    Notification:postNotification(GodDomainHelper.Events.eGodDomainEnterBattle)
end

-- 推送类型:玩家二次登陆后,向玩家推送战场中的所有信息
--[[
    {
    "InfoName":"LoginAgainInfo",
    "Info":
        {
        "ChatInfo '所有玩家聊天的信息 类型:[]map[string]interface{}'":
            [
                {
                "Type":"消息类型 (int'1、聊天消息类型; 2、资源状态类型')",
                "PointId":"资源点id (int)",
                "PlayerId":"玩家id (string)",
                "PlayerName":"玩家名称 (string)",
                "Status":"资源点状态 (int'1、正在占领;2、被占领;3、防守住')"
                },
                {
                "Type":"消息类型 (int'1:聊天消息类型;2:资源状态类型')",
                "Name":"发言玩家名称 (sting)",
                "Content":"发言内容 (string)"
                }
            ],
        "AllPlayerInfo '所有玩家的信息 类型:[]map[string]interface{}'":
            [
                {
                    "PlayerId":"玩家id (string)",
                    "MountModelId":"法宝id (int)",
                    "PlayerName":"玩家名称 (string)",
                    "TeamName": "玩家阵营",
                    "Status":"玩家状态 (int '1:在资源点内; 2:移动中; 3:资源点上')",
                    "CurPos":"当前坐标点 ([2]int)",
                    "TargetPos":"目标坐标点 ([2]int)"
                }
            ],
        "ResInfo '玩家所在资源点内的玩家集合(注意:玩家在资源点内,才有这个字段) 类型:map[string]interface{}'":
            {
                "ResPointId":"资源点id (int)",
                "ResPointStatus":"资源点状态 (int 0:初始状态 1:资源点正在占领; 2:资源点被占领)"
                "Time":"倒计时 (int 单位:秒)"
                "TeamName":"哪个阵营正在占领该资源点 (string)"
                "A":"阵营A中的玩家id集合 ([]string)",
                "B":"阵营B中的玩家id集合 ([]string)"
            },
        }
    }
--]]
function GodDomainHelper:loginAgainInfoCallback(data)
    -- 清空缓存
    self:resetCache()

    self.battleResultData = nil
    local dataInfo = data.Info
    self:splitAllPlayerData(dataInfo.AllPlayerInfo)

    -- 当前资源点信息，如存在
    self.enterResInfo = dataInfo.ResInfo or {}

    -- 当前资源点数量
    local pointNum = data.Info.OutPutPointNum
    if self.myTeamName == GodDomainHelper.teamA then
        self.teamResScore = pointNum.OutputNumA
        self.enemyResScore = pointNum.OutputNumB
        self.teamResCount = pointNum.A
        self.enemyResCount = pointNum.B
    else
        self.teamResScore = pointNum.OutputNumB
        self.enemyResScore = pointNum.OutputNumA
        self.teamResCount = pointNum.B
        self.enemyResCount = pointNum.A
    end
    -- 战斗剩余时间
    self.remainTime = pointNum.Time
    -- 设置资源点状态
    for _,v in ipairs(self.allResList) do
        v.occupyState = GodDomainHelper.enumFootholdStatus.clear
    end
    for _,v in ipairs(dataInfo.AllResOccupyedInfo) do
        for _,res in ipairs(self.allResList) do
            if v.ResPointId == res.Id and (v.ResPointStatus == 2 or v.ResPointStatus == 1) then
                local isResOccupied = (v.ResPointStatus == 2)
                -- 设置己方占领或对方占领
                if v.TeamName == self.myTeamName then
                    res.occupyState = isResOccupied and GodDomainHelper.enumFootholdStatus.teamEnd or GodDomainHelper.enumFootholdStatus.teamIng
                elseif string.len(v.TeamName) > 0 then
                    res.occupyState = isResOccupied and GodDomainHelper.enumFootholdStatus.enemyEnd or GodDomainHelper.enumFootholdStatus.enemyIng
                end
                break
            end
        end
    end

    -- 开启定时器
    self:scheduleTime()
    -- 通知进入战场页面
    Notification:postNotification(GodDomainHelper.Events.eGodDomainEnterBattle)

    -- 通知聊天消息变化
    if data.Info.ChatInfo then
        for i,v in ipairs(data.Info.ChatInfo) do
            self:addNewChatInfo(v)
        end
        Notification:postNotification(GodDomainHelper.Events.eGodDomainChatInfo)
    end
end

function GodDomainHelper:splitAllPlayerData( playerData )
    self.playerList = {}        -- 玩家的信息
    self.selfInfoIdx = nil

    -- 找到我所在的阵营
    local tempMyData = {}
    for _,v in pairs(playerData) do
        if (v.PlayerId == NetworkResData:getPlayerInfo().PlayerId) then
            self.myTeamName = v.TeamName
            break
        end
    end

    local myTeam = {}
    local enenmyTeam = {}
    for _, v in pairs(playerData) do
        -- 当自己处于B阵营时，所有人坐标翻转
        if v.CurPos then
            v.TargetPos = self:convertPosArray(v.TargetPos)
            v.CurPos    = self:convertPosArray(v.CurPos)
        else
            v.CurPos    = self:getCurrentResourcePos(v.BornPoint)
            v.TargetPos = clone(v.CurPos)
        end
        -- 初始时所有人在移动中
        v.Status = v.Status or 2

        -- 分敌人和友方处理数据
        if (v.PlayerId == NetworkResData:getPlayerInfo().PlayerId) then
            v.PlayerType = GodDomainHelper.enumAerocraftType.myself
            table.insert(myTeam, v)
        elseif (v.TeamName == self.myTeamName) then
            v.PlayerType = GodDomainHelper.enumAerocraftType.teammate
            table.insert(myTeam, v)
        else
            v.PlayerType = GodDomainHelper.enumAerocraftType.enemy
            table.insert(enenmyTeam, v)
        end 
    end

    local tempSortFunc = function ( l, r )
        return l.Fap > r.Fap
    end

    table.sort(myTeam, tempSortFunc)
    table.sort(enenmyTeam, tempSortFunc)

    -- 编号
    for i, v in ipairs(myTeam) do
        v.Index = i
        if (v.PlayerId == NetworkResData:getPlayerInfo().PlayerId) then
            self.selfInfoIdx = i
        end
    end

    self.playerList = myTeam
    for i, v in ipairs(enenmyTeam) do
        v.Index = i
        table.insert(self.playerList, v)
    end
end

function GodDomainHelper:getCurrentResourcePos(pointIndex)
    local pointPos = {GoddomainPointModel.items[pointIndex].X, GoddomainPointModel.items[pointIndex].Y}
    return self:convertPosArray(pointPos)
end

-- 推送类型:推送玩家移动信息
--[[
    {
    "InfoName":"MoveInfo",
    "Info '类型: map[string]interface{}'":
        {
        "PlayerId": "玩家id (int)",
        "CurPos": "玩家当前坐标 ([2]int)",
        "TargetPos": "玩家目标点坐标 ([2]int)"
        }
    }
--]]
function GodDomainHelper:moveInfoCallback(data)
    local moveData = data.Info
    -- 己方或敌方移动事件
    for _,v in ipairs(self.playerList) do
        if v.PlayerId == moveData.PlayerId then
            -- 服务器传来的坐标，如自己在B阵营需要翻转
            v.CurPos = self:convertPosArray(moveData.CurPos)
            v.TargetPos = self:convertPosArray(moveData.TargetPos)
            -- 修改玩家状态为移动
            v.Status = 2
            -- 通知某玩家位置或目标变化
            Notification:postNotification(GodDomainHelper.Events.eGodDomainPosTargetChanged)
            break
        end
    end
end

function GodDomainHelper:calcTimeForOccupy( playerId )
    local tempPlayerInfo = table.foreach(self.playerList, function ( k, v )
        if v.PlayerId == playerId then
            return v
        end
    end)

    local occupyTime = GoddomainConfig.items[1].occupyNeedSeconds
    for _, v in ipairs(tempPlayerInfo.ReceivePassiveSkills or {}) do
        local tempBuffModel = GoddomainChipbuffModel.items[v]
        if tempBuffModel.buffEffectType == GoddomainChipbuff.eOccupyTime then
            occupyTime = occupyTime + tempBuffModel.changeValue
        end
    end

    return occupyTime
end

-- 推送类型:推送资源点抢占情况
--[[
    {
    "InfoName":"ResPointStatus",
    "Info '类型: map[string]interface{}'":{
        "ResPointId":"资源点id (int)",
        "TeamName":"阵营名字 (string)",
        "ResPointStatus":"资源点状态 (int 1:资源点正在占领; 2:资源点被占领)"
        }
    }
--]]
function GodDomainHelper:resPointStatusCallback(data)
    if self.enterResInfo.ResPointId == data.Info.ResPointId then
        -- 当前资源点信息
        self.enterResInfo.ResPointStatus = data.Info.ResPointStatus
        self.enterResInfo.TeamName       = data.Info.TeamName
        self.enterResInfo.OccupyTeamName = data.Info.OccupyTeamName or ""

        -- 有人点下抢占按钮时 倒计时开始 读取配置
        if self.enterResInfo.ResPointStatus == 1 then
            if self.enterResInfo.Time and self.enterResInfo.Time > 0 then
                self.enterResInfo.TotalTime = self:calcTimeForOccupy(data.Info.PlayerId) 
            else
                self.enterResInfo.Time = self:calcTimeForOccupy(data.Info.PlayerId)
                self.enterResInfo.TotalTime = self.enterResInfo.Time
            end
        else
            self.enterResInfo.Time = nil
            self.enterResInfo.TotalTime = nil
        end

        -- 推送当前资源点的数据
        Notification:postNotification(GodDomainHelper.Events.eGodDomainResInfo)
    end

    -- 更新占领资源点数量
    if self.myTeamName == GodDomainHelper.teamA then
        self.teamResCount = data.Info.A
        self.enemyResCount = data.Info.B
    else
        self.teamResCount = data.Info.B
        self.enemyResCount = data.Info.A
    end

    -- 资源点已被占领状态
    local isResOccupied = (data.Info.ResPointStatus == 2)
    if data.Info.ResPointStatus == 2 or data.Info.ResPointStatus == 1 then
        for _,v in ipairs(self.allResList) do
            if v.Id == data.Info.ResPointId then
                -- 设置己方占领或对方占领
                if data.Info.TeamName == self.myTeamName then
                    v.occupyState = isResOccupied and GodDomainHelper.enumFootholdStatus.teamEnd or GodDomainHelper.enumFootholdStatus.teamIng
                else
                    v.occupyState = isResOccupied and GodDomainHelper.enumFootholdStatus.enemyEnd or GodDomainHelper.enumFootholdStatus.enemyIng
                end
                -- 通知占领资源点数据变化
                Notification:postNotification(GodDomainHelper.Events.eGodDomainResCountChanged)
                break
            end
        end
    end
end

--推送类型:向玩家推送所在资源点内的玩家集合
--[[
    {
    "InfoName":"ResInfo",
    "Info  '类型: map[string]interface{}'":
        {
            "ResPointId":"资源点id (int)",
            "ResPointStatus":"资源点状态 (int 0:初始状态 1:资源点正在占领; 2:资源点被占领)"
            "Time":"倒计时 (int 单位:秒)"
            "TeamName":"哪个阵营正在操作该资源点 (string)"
            "OccupyTeamName": "占领该资源点的阵营名称 (string)"
            "A":"阵营A中的玩家id集合 ([]string)",
            "B":"阵营B中的玩家id集合 ([]string)"
        }
    }
--]]
function GodDomainHelper:resPointInfoCallback(data)
    -- 当前资源点信息
    self.enterResInfo = data.Info or {}
    
    -- 有人点下抢占按钮时 倒计时开始 读取配置
    if self.enterResInfo.ResPointStatus == 1 then
        if self.enterResInfo.Time then
            self.enterResInfo.TotalTime = self:calcTimeForOccupy(data.Info.OperatePlayerId)
        else
            -- 倒计时
            self.enterResInfo.Time = self:calcTimeForOccupy(data.Info.OperatePlayerId)
            self.enterResInfo.TotalTime = self.enterResInfo.Time
        end
    else
        self.enterResInfo.Time = nil
        self.enterResInfo.TotalTime = nil
    end

    -- 推送当前资源点的数据
    Notification:postNotification(GodDomainHelper.Events.eGodDomainResInfo)
end

-- 推送类型:推送玩家进入退出资源点信息
--[[
    {
    "InfoName":"PlayerEnterOrQuite",
    "Info  '类型: map[string]interface{}'":{
        "ResPointId":"资源点id (int)",
        "TeamName": "阵营名称 (string)",
        "PlayerId": "玩家id (string)",
        "IsEnter": "玩家是否进入 (bool)"
        }
    }
--]]
function GodDomainHelper:playerEnterOrQuiteCallback(data)
    local resData = data.Info

    local function changeEnterResInfo()
        -- 如果在我所在的节点里有其他飞机进出 改变enterResInfo值 wz
        -- 自己进出 不做处理
        if resData.PlayerId == NetworkResData:getPlayerInfo().PlayerId then return end
        -- 没有 赋值 enterResInfo
        if (not self.enterResInfo) or next(self.enterResInfo) == nil then return end
        if resData.ResPointId == self.enterResInfo.ResPointId then
            if not self.enterResInfo.A then self.enterResInfo.A = {} end
            if not self.enterResInfo.B then self.enterResInfo.B = {} end

            if self.myTeamName == resData.TeamName then
                -- 队友信息改变
                if self.myTeamName == GodDomainHelper.teamA then
                    -- 进入
                    if resData.IsEnter then
                        table.insert(self.enterResInfo.A, resData.PlayerId)
                    -- 退出
                    else
                        for i = #self.enterResInfo.A, 1, -1 do
                            if self.enterResInfo.A[i] == resData.PlayerId then
                                table.remove(self.enterResInfo.A, i)
                            end
                        end
                    end
                else
                    -- 进入
                    if resData.IsEnter then
                        table.insert(self.enterResInfo.B, resData.PlayerId)
                    -- 退出
                    else
                        for i = #self.enterResInfo.B, 1, -1 do
                            if self.enterResInfo.B[i] == resData.PlayerId then
                                table.remove(self.enterResInfo.B, i)
                            end
                        end
                    end
                end
            else
                -- 敌人信息改变
                if self.myTeamName == GodDomainHelper.teamA then
                    -- 进入
                    if resData.IsEnter then
                        table.insert(self.enterResInfo.B, resData.PlayerId)
                    -- 退出
                    else
                        for i = #self.enterResInfo.B, 1, -1 do
                            if self.enterResInfo.B[i] == resData.PlayerId then
                                table.remove(self.enterResInfo.B, i)
                            end
                        end
                    end
                else
                    -- 进入
                    if resData.IsEnter then
                        table.insert(self.enterResInfo.A, resData.PlayerId)
                    -- 退出
                    else
                        for i = #self.enterResInfo.A, 1, -1 do
                            if self.enterResInfo.A[i] == resData.PlayerId then
                                table.remove(self.enterResInfo.A, i)
                            end
                        end
                    end
                end
            end
        end
    end

    local function changePlayerStatusFunc(info)
        if info.PlayerId == resData.PlayerId then
            if resData.IsEnter then
                info.Status = 1 -- 进入资源点
            else
                info.Status = 3 -- 停留资源点上
                -- 出资源点之后，重设当前位置
                info.CurPos = self:getCurrentResourcePos(resData.ResPointId)
            end

            changeEnterResInfo()
            -- 通知某玩家位置或目标变化
            Notification:postNotification(GodDomainHelper.Events.eGodDomainEnterOrQuiteRes, resData)
        end
    end

    -- 己方或敌方移动事件
    for _,v in ipairs(self.playerList) do
        changePlayerStatusFunc(v)
    end
end

-- 推送类型:推送阵营聊天信息
--[[
    {
    "InfoName":"ChatInfo",
    "Info  '类型: []map[string]interface{}'":
        [
            {
            "Type":"消息类型 (int'1、聊天消息类型; 2、资源状态类型')",
            "PointId":"资源点id (int)",
            "PlayerId":"玩家id (string)",
            "PlayerName":"玩家名称 (string)",
            "Status":"资源点状态 (int'1、正在占领;2、被占领;3、防守住')"
            },
            {
            "Type":"消息类型 (int'1:聊天消息类型;2:资源状态类型')",
            "Name":"发言玩家名称 (sting)",
            "Content":"发言内容 (string)"
            }
        ]
    }
--]]
function GodDomainHelper:chatInfoCallback(data)
    -- dump(data, "chatInfoCallback")
    local chatInfo = data.Info
    for i,v in ipairs(chatInfo) do
        self:addNewChatInfo(v)
        -- 玩家聊天消息，特别推送
        if v.Type == 1 then
            Notification:postNotification(GodDomainHelper.Events.eGodDomainPlayerChatInfo, v)
        end
    end
    Notification:postNotification(GodDomainHelper.Events.eGodDomainChatInfo)
end

-- 拼接聊天消息
function GodDomainHelper:addNewChatInfo(v)
    local postData = {}
    if v.Type == 2 then -- 系统消息
        if v.Status == 1 then
            postData.message = string.format(TR("#00FF00%s#FFFFFF正在占领#FF0000据点%d"), v.PlayerName, v.PointId)
        elseif v.Status == 2 then
            postData.message = string.format(TR("#FF0000据点%d#FFFFFF被#00FF00%s#FFFFFF占领"), v.PointId, v.PlayerName)
        elseif v.Status == 3 then
            postData.message = string.format(TR("#00FF00%s#FFFFFF防守住#FF0000据点%d"), v.PlayerName, v.PointId)
        end
        postData.name = TR("系统消息")
        postData.isSelf = false
    elseif v.Type == 1 then -- 玩家聊天消息
        postData.name = v.Name
        postData.message = v.Content
        postData.isSelf = (v.Name == NetworkResData:getPlayerInfo().PlayerName)
    end

    if table.getn(postData) then
        table.insert(self.chatCache, postData)
    end
end

-- 推送类型:向客户端推送玩家战斗结果
--[[
    {
    "InfoName":"FightInfo",
    "Info  '类型: map[string]interface{}'":
        {
        "attackPlayerId":"攻击方玩家id (string)",
        "targetPlayerId":"目标方玩家id (string)"
        "isWin":"战斗结果 (bool 'false:失败; true:胜利')",
        }
    }
--]]
function GodDomainHelper:fightInfoCallback(data)
    -- dump(data, "fightInfoCallback")
    -- 处理enterResInfo缓存变化 wz
    if self.enterResInfo and next(self.enterResInfo) then
        -- 攻方胜利
        if data.Info.isWin == true then
            if self.enterResInfo.A then
                for i = #self.enterResInfo.A, 1 , -1 do
                    if self.enterResInfo.A[i] == data.Info.targetPlayerId then
                        table.remove(self.enterResInfo.A, i)
                    end
                end
            end

            if self.enterResInfo.B then
                for i = #self.enterResInfo.B, 1 , -1 do
                    if self.enterResInfo.B[i] == data.Info.targetPlayerId then
                        table.remove(self.enterResInfo.B, i)
                    end
                end
            end
        -- 守方胜利
        else
            if self.enterResInfo.A then
                for i = #self.enterResInfo.A, 1 , -1 do
                    if self.enterResInfo.A[i] == data.Info.attackPlayerId then
                        table.remove(self.enterResInfo.A, i)
                    end
                end
            end

            if self.enterResInfo.B then
                for i = #self.enterResInfo.B, 1 , -1 do
                    if self.enterResInfo.B[i] == data.Info.attackPlayerId then
                        table.remove(self.enterResInfo.B, i)
                    end
                end
            end
        end
    end

    -- 获取死亡的玩家ID
    local deathId = data.Info.isWin and data.Info.targetPlayerId or data.Info.attackPlayerId
    -- 死亡后，开始复活倒计时，设置到重生点
    if NetworkResData:getPlayerInfo().PlayerId == deathId then
        self.enterResInfo = {}
        self.rebirthTime = GoddomainConfig.items[1].resurrectSecond
    end
    -- 重置该玩家的初始位置
    for _, player in ipairs(self.playerList) do
        if player.PlayerId == deathId then
            player.CurPos = self:getCurrentResourcePos(player.BornPoint)
            player.TargetPos = player.CurPos
            player.Status = 2   -- 玩家已死亡，默认处于等待界面
            break
        end
    end

    -- 推送战斗完成及结果
    Notification:postNotification(GodDomainHelper.Events.eGodDomainFightOver, data.Info)

    -- 检查是否需要提示击败
    local function checkKillCount(pId, count)
        local pName, pTeamName = nil, nil
        for _, player in ipairs(self.playerList) do
            if player.PlayerId == pId then
                pName = player.PlayerName
                pTeamName = player.TeamName
                break
            end
        end
        local noticeCount = count
        if (noticeCount >=3 and noticeCount < 5) then
            noticeCount = 3
        elseif (noticeCount >=5 and noticeCount < 8) then
            noticeCount = 5
        elseif (noticeCount >=8 and noticeCount < 10) then
            noticeCount = 8
        elseif noticeCount >=10 then
            noticeCount = 10
        end
        local countMsgTabel = {[3]=TR("正在大杀特杀！"), [5]=TR("已经所向披靡！"), [8]=TR("接近举世无双！"), [10]=TR("已然天下无敌！")}
        if pName and countMsgTabel[noticeCount] then
            local campName = pTeamName == self.myTeamName and TR("我方") or TR("敌方")
            ui.showFlashView({text = string.format(TR("#D9D919%s的[%s],%s"), campName, pName, countMsgTabel[noticeCount])})
        end
    end
    if data.Info.isWin then
        checkKillCount(data.Info.attackPlayerId, data.Info.attackPlayerKillNum)
    else
        checkKillCount(data.Info.targetPlayerId, data.Info.targetPlayerKillNum)
    end
end

-- 推送类型:向客户端推送战场结算信息(战场结束)
--[[
    {
    "InfoName":"BattleResult",
    "Info  'A,B阵营的玩家战斗结算信息  类型: map[string] map[string]interface{}'":
        [
            {
            "A '阵营A的战斗结果  类型:map[string]interface{}'":
                {
                "Name": "玩家名字 (string)",
                "ServerName": "服务器名字 (string)",
                "Lv" : "玩家等级 (int)",
                "KillNum": "击败人数 (int)",
                "OccupyResNum": "占领资源点数量 (int)",
                "Glory": "荣誉值 (int)"
                }
            },
            {
            "B '阵营B的战斗结果  类型:map[string]interface{}'":
                {
                "Name": "玩家名字 (string)",
                "ServerName": "服务器名字 (string)",
                "Lv" : "玩家等级 (int)",
                "KillNum": "击败人数 (int)",
                "OccupyResNum": "占领资源点数量 (int)",
                "Glory": "荣誉值 (int)"
                }
            }
        ]
    }
--]]
function GodDomainHelper:fightResultCallback(data)
    -- dump(data, "fightResultCallback")
    -- 校正当前资源点产出
    if self.myTeamName == GodDomainHelper.teamA then
        self.teamResScore = data.Info.ResourceOutputA
        self.enemyResScore = data.Info.ResourceOutputB
    else
        self.teamResScore = data.Info.ResourceOutputB
        self.enemyResScore = data.Info.ResourceOutputA
    end
    -- 推送战场结束及结果
    Notification:postNotification(GodDomainHelper.Events.eGodDomainFightResult, data.Info)
    -- 保存结束的数据
    self.battleResultData = data.Info
    -- 断开网络连接
    self:leave()
end

-- 推送类型:向客户端推送取消组队消息
--[[
    {
    "InfoName":"CancelTeam",
    "Info  '类型: map[string]interface{}'":
        {
        "PlayerId":"谁发起取消组队的玩家id (string)",
        }
    }
--]]
function GodDomainHelper:cancelTeamCallback(data)
    -- 推送战场结束及结果
    Notification:postNotification(GodDomainHelper.Events.eGodDomainCancelTeam, data.Info)
end

-- 推送类型:向客户端推送资源点产出校正信息
--[[
    {
    "InfoName":"ResourceOutputInfo",
    "Info  'A,B阵营的资源点产出数量  类型: map[string]interface{}'":
        {
        "A": "阵营A的资源点产出数量  (类型: int)":
        "B": "阵营B的资源点产出数量  (类型: int)":
        }
    }
--]]
function GodDomainHelper:resOutputCallback(data)
    -- dump(data, "ResourceOutputInfo")
    -- 校正当前资源点产出
    if self.myTeamName == GodDomainHelper.teamA then
        self.teamResScore = data.Info.A
        self.enemyResScore = data.Info.B
    else
        self.teamResScore = data.Info.B
        self.enemyResScore = data.Info.A
    end
end

-- 推送类型：向客户端推送玩家使用了某个主动技能
--[[
    {
    "InfoName":"SkillEffect",
    "Info  '技能效果信息  类型: map[string]interface{}'":
            {
            "PlayerId": "技能释放者 (类型: string)":
            "SkillId": "释放的技能id (类型: int)":
            "EffectInfo": "该技能影响的玩家 (类型：[]map[string]interface{})"
            [
                {
                    "PlayerId": "玩家id (string)" 
                    "FinalValue": "改变后玩家的最终值 (float64)"
                }
            ]
        }
    }
]]
function GodDomainHelper:skillEffectCallback( data )
    local tempBuffModel = GoddomainChipbuffModel.items[data.Info.SkillId]
    local buffInfo = {
        SkillId     = data.Info.SkillId,
        CdTime      = tempBuffModel.CD,
        ValidTime   = tempBuffModel.duration,
    }

    --  新释放的主动技能
    local activeList = {}
    for _, v in ipairs(data.Info.EffectInfo or {}) do
        for idx, playerInfo in ipairs(self.playerList) do
            if v.PlayerId == data.Info.PlayerId and data.Info.PlayerId == playerInfo.PlayerId then
                local tempBuffInfo = table.foreach(playerInfo.ActiveSkillsInfo, function ( j, buff )
                    if buff.SkillId == data.Info.SkillId then
                        buff.CdTime = buffInfo.CdTime
                        buff.ValidTime = buffInfo.ValidTime
                        return buff
                    end
                end)

                self:startActiveSkill({
                    playerInfo  = playerInfo, 
                    buffInfo    = tempBuffInfo,
                    usePlayerId = playerInfo.PlayerId,
                })
            else
                if playerInfo.PlayerId == v.PlayerId then
                    local tempBuffInfo = clone(buffInfo)
                    table.insert(playerInfo.ReceiveActiveSkillInfo, tempBuffInfo)
                    
                    self:startActiveSkill({
                        playerInfo  = playerInfo,
                        buffInfo    = tempBuffInfo,
                        usePlayerId = data.Info.PlayerId, -- 使用者的Id
                        isAffect    = true,
                    })
                end
            end
        end
    end
end

-----------GodDomainHelper数值获取接口----------------

-- 对外接口：获取玩家拥有的法器列表
function GodDomainHelper:getMountList(callFunc)
    if (callFunc == nil) then
        return
    end

    LoadingWait:begin()
    HttpRequest("GodDomain", "GetGodDomainMountData", {}, function( retVal )
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
            self.mountList = retVal.Value.MountInfo
            callFunc(self.mountList)
        end
    end)
end

-- 对外接口：添加一个新的法器
function GodDomainHelper:addOneMountItem(item)
    if (item ~= nil) and (item.MountModelId ~= nil) and (item.MountModelId > 0) then
        if (self:isHaveOneMount(item.MountModelId) == false) then
            table.insert(self.mountList, clone(item))
        end
    end
end

-- 对外接口：删除一个法器
function GodDomainHelper:delOneMountItem(mountModelId)
    -- 招魂幡不能被删除
    if (mountModelId ~= nil) and (mountModelId ~= 24010001) then
        for i,v in ipairs(self.mountList) do
            if (v.MountModelId ~= nil) and (v.MountModelId == mountModelId) then
                table.remove(self.mountList, i)
                break
            end
        end
    end
end

-- 对外接口：判断是否拥有某种法器
function GodDomainHelper:isHaveOneMount(mountModelId)
    if (mountModelId == nil) then
        return false
    end

    for _,v in pairs(self.mountList) do
        if (v.MountModelId ~= nil) and (v.MountModelId == mountModelId) then
            return true
        end
    end

    return false
end

-- 对外接口：更换玩家上阵的法器
function GodDomainHelper:changeMyMount(newMountModelId, callFunc)
    if (newMountModelId == nil) then
        return
    end

    LoadingWait:begin()
    HttpRequest("GodDomain", "GodDomainMountCombat", {newMountModelId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:setMountModelId(newMountModelId)

            -- 执行回调
            if (callFunc ~= nil) then
                callFunc()
            end
        end
    end)
end

-- 对外接口: 设置法器的信息
function GodDomainHelper:setMountInfo( mountInfo )
    self:setMountModelId(mountInfo.PlaneModelId or mountInfo.ModelId)
    self:setMountLv(mountInfo.MountLv)
    self:setMountChipSlotInfo(mountInfo.SlotInfo)
end

-- 对外接口: 保存玩家的法器模型id
function GodDomainHelper:setMountModelId(mountModelId)
    if mountModelId ~= nil and GoddomainMountModel and GoddomainMountModel.items and GoddomainMountModel.items[mountModelId] then
        self.currMountModelId = mountModelId
    elseif not (GoddomainMountModel and GoddomainMountModel.items and GoddomainMountModel.items[self.currMountModelId]) then
        self.currMountModelId = 26010001
    end
end

-- 对外接口：获取玩家的法器模型id
function GodDomainHelper:getMountModelId()
    return self.currMountModelId
end

-- 对外接口：保存玩家的法器等级
function GodDomainHelper:setMountLv(mountLv)
    if (mountLv ~= nil) then
        self.currMountLv = mountLv
    end
end

-- 对外接口：获取玩家的法器等级
function GodDomainHelper:getMountLv()
    return self.currMountLv
end

-- 对外接口: 设置法器的技能卡槽信息
function GodDomainHelper:setMountChipSlotInfo( slotInfo )
    if (slotInfo ~= nil) then
        self.currMountSkillSlotInfo = slotInfo
    end
end

-- 对外接口: 获取法器的技能卡槽信息
function GodDomainHelper:getMountChipSlotInfo(  )
    return self.currMountSkillSlotInfo
end

-- 对外接口: 根据卡槽Id获取对应的技能信息
function GodDomainHelper:getChipInfoBySlot( slotIdx )
    local ret
    for i, v in ipairs(self.currMountSkillSlotInfo) do
        if v.SlotId == slotIdx then
            ret = v
        end
    end
    return ret
end

-- 判断当前卡槽的状态,是否解锁，是否镶嵌
function GodDomainHelper:checkSlotStatus( slotInfo )
    local ret = 0

    local tempSlotInfo = slotInfo
    if not tempSlotInfo or not next(tempSlotInfo) then
        ret = 0
    else
        if tempSlotInfo.ChipId and IdIsValid(tempSlotInfo.ChipId) then
            ret = 2
        else
            ret = 1
        end
    end
    return ret
end

-- 判断当前的卡槽能否解锁
function GodDomainHelper:checkSlotCanUnLock( slotId )
    local ret = false
    local canUnLockSlotId = 1

    local slotMax = GoddomainMountModel.items[self.currMountModelId].slotMax
    for tempSlotId = 1, slotMax do
        local tempInfo = self:getChipInfoBySlot(tempSlotId)
        if self:checkSlotStatus(tempInfo) <= 0 then
            ret = (tempSlotId >= slotId)
            canUnLockSlotId = tempSlotId
            break
        end
    end

    return ret, canUnLockSlotId
end

-- 根据技能的信息获取当前属性和下一级属性加成
function GodDomainHelper:getAttrAddition( chipInfo )
    local tempModel = GoddomainChipLvBuffRelation.items[chipInfo.ChipModelId]

    local curBuffModelId = tempModel[chipInfo.ChipLv].buffID
    local nextBuffModelId = tempModel[chipInfo.ChipLv + 1] and tempModel[chipInfo.ChipLv + 1].buffID

    local curBuffModel = GoddomainChipbuffModel.items[curBuffModelId]
    local nextBuffModel = nextBuffModelId and GoddomainChipbuffModel.items[nextBuffModelId]

    local ret = {}
    for _, v in ipairs({curBuffModel, nextBuffModel}) do
        local buffId, buffName = v.buffEffectType, ConfigFunc:getChipBuffName(v.buffEffectType)
        table.insert(ret, {
            buffId      = buffId,
            buffName    = buffName,
            buffVal     = v.changeValue,
        })
    end
    return ret
end

--[[---------------------------------set接口---------------------------------------]]

function GodDomainHelper:setUrl(newUrl)
    if (self.url ~= newUrl) then
        self.url = newUrl
    end
end

-- params: CCSize, 地图大小
function GodDomainHelper:setWorldSize(size)
    self.worldSize = {size.width, size.height}
end

-- 返回当前玩家是否处理阵容B(需要转换地图), 登录后可用
function GodDomainHelper:isInTeamB()
    return self.myTeamName == GodDomainHelper.teamB
end

-- 返回当前玩家的数据信息
function GodDomainHelper:getSelfData()
    for _,v in ipairs(self.playerList) do
        if v.PlayerId == NetworkResData:getPlayerInfo().PlayerId then
            return v
        end
    end
end

-- 计算飞行器的速度
function GodDomainHelper:calcMountSpeed( mountModelId, mountLv, skillSlotInfos )
    local modelSpeed = GoddomainMountModel.items[mountModelId] and GoddomainMountModel.items[mountModelId].speedPro or 1
    local levelSpeed = GoddomainMountLvRelation.items[mountLv] and GoddomainMountLvRelation.items[mountLv].speed or 1
    local baseSpeed = modelSpeed * levelSpeed

    for _, v in ipairs(skillSlotInfos or {}) do
        local tempBuffModelId = GoddomainChipLvBuffRelation.items[v.ChipModelId][v.ChipLv].buffID
        local tempBuffModel = GoddomainChipbuffModel.items[tempBuffModelId]
        if tempBuffModel.buffEffectType == GoddomainChipbuff.eSpeed then
            baseSpeed = baseSpeed + tempBuffModel.changeValue
        end
    end
    return baseSpeed
end

-- 根据PlayerId获取飞行器的速度，playerId为nil代表获取自己的
function GodDomainHelper:getMountSpeed( playerId )
    if not playerId or playerId == NetworkResData:getPlayerInfo().PlayerId then
        if not self.selfInfoIdx then
            return self:calcMountSpeed(self.currMountModelId, self.currMountLv, self.currMountSkillSlotInfo)
        end
        return self.playerList[self.selfInfoIdx].Speed
    end

    local ret = 1
    for i, v in ipairs(self.playerList) do
        if v.PlayerId == playerId then
            ret = v.Speed
            break
        end
    end
    return ret
end

-- 返回当前玩家的数据信息
function GodDomainHelper:rebirth()
    self.rebirthTime = 0
end

--[[---------------------------------GodDomainHelper功能区---------------------------------------]]

-- 取消匹配
function GodDomainHelper:cancelMatch(callFunc, errorFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Cancel", Parameters = {}, callback = callFunc, errorback = errorFunc})
    else
        HttpRequest("GodDomainTeam", "CancelMatch", {}, function(response)
            if self.Cache then
                self.Cache:set("GodDomainState", 1)
            end
            if callFunc then
                callFunc()
            end
        end)
    end
end

-- 玩家移动(资源点)
function GodDomainHelper:playerMove(pointId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Move", Parameters = {pointId}, callback = callFunc})
    end
end

-- 击败某个玩家
function GodDomainHelper:playerFight(playerId, pointId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Fight", Parameters = {playerId, pointId}, callback = callFunc})
    end
end

-- 查看玩家信息
function GodDomainHelper:playerViewInfo(playerId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "ViewMemberInfo", Parameters = {playerId}, callback = callFunc})
    end
end

-- 查看玩家战绩
--[[
    {
    "Name":"名字",
    "ServerName":"服务器名称",
    "Lv":"等级",
    "KillNum":"杀人数",
    "OccupyResNum":"占领资源点数量",
    "Glory":"荣誉值"
    }
--]]
function GodDomainHelper:playerViewBattle(callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "ViewBattleInfo", Parameters = {}, callback = callFunc})
    end
end

-- 查看玩家战报
--[[
    string:目标玩家的id
    int: 战报索引
--]]
function GodDomainHelper:viewFightReport(playerId, idx, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "ViewFightReport", Parameters = {playerId, idx}, callback = callFunc})
    end
end

-- 占领某个资源点
function GodDomainHelper:occupyPoint(pointId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Occupy", Parameters = {pointId}, callback = callFunc})
    end
end

-- 进入某个资源点
function GodDomainHelper:enterPoint(pointId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Enter", Parameters = {pointId}, callback = callFunc})
    end
end

-- 退出当前资源点
function GodDomainHelper:quitPoint(pointId, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Quit", Parameters = {pointId}, callback = callFunc})
    end
end

-- 发起聊天
function GodDomainHelper:chatToAll(strText, callFunc)
    if (self.socketMgr ~= nil) then
        self.socketMgr:sendMessage({ModuleName = "GodDomain", MethodName = "Chat", Parameters = {strText}, callback = callFunc})
    end
end

-- 使用技能
function GodDomainHelper:useSkill( skillId, callFunc )
    if (self.socketMgr ~= nil) then
        local ret = self:checkUseSkill(skillId)
        if ret == GodDomainHelper.BuffStatus.eReady then
            self.socketMgr:sendMessage({
                ModuleName = "GodDomain", 
                MethodName = "Skill", 
                Parameters = {skillId, ""}, 
                callback   = callFunc,
            })
        else
            if ret == GodDomainHelper.BuffStatus.eInUse then
                ui.showFlashView({text = TR("技能正在使用中...")})
            elseif ret == GodDomainHelper.BuffStatus.eInCD then
                ui.showFlashView({text = TR("技能正在CD中...")})
            end
        end
    end
end

-- 飞行起技能相关处理 --
-- 获取自己的主动技能
function GodDomainHelper:getActiveSkills(  )
    return self.playerList[self.selfInfoIdx].ActiveSkillsInfo
end

-- 获取自己受到的主动技能
function GodDomainHelper:getReceiceActiveSkills(  )
    return self.playerList[self.selfInfoIdx].ReceiveActiveSkillInfo
end

-- 判断自己当前的主动技能是否可以释放
function GodDomainHelper:checkUseSkill( skillId )
    local tempPlayerInfo = self.playerList[self.selfInfoIdx]
    local skillInfo = table.foreach(tempPlayerInfo.ActiveSkillsInfo, function ( i, v )
        if v.SkillId == skillId then
            return v
        end
    end)
    
    if skillInfo.ValidTime > 0 then
        return GodDomainHelper.BuffStatus.eInUse
    else
        if skillInfo.CdTime > 0 then
            return GodDomainHelper.BuffStatus.eInCD
        else
            return GodDomainHelper.BuffStatus.eReady
        end
    end
end

-- 使用技能
--[[
    playerInfo:   玩家信息的引用
    buffInfo:     要使用的技能的引用
    usePlayerId:  使用者的Id
    isAffect:     是否是其他玩家的技能影响
]]
function GodDomainHelper:startActiveSkill( args )
    self.mBuffUpdateList = self.mBuffUpdateList or {}

    local buffUpdater = require("GodDomain.GodDomainChipBuffCalc").new(args)
    table.insert(self.mBuffUpdateList, buffUpdater)

    -- 通知下前端 
    Notification:postNotification(GodDomainHelper.Events.eGodDomainUseSkill, {
        playerInfo = args.playerInfo,
        buffInfo   = args.buffInfo,
        updater    = buffUpdater,
        isSelfUse  = (args.usePlayerId == NetworkResData:getPlayerInfo().PlayerId)
    })
end

function GodDomainHelper:stopAllSkillUpdate( ... )
    self.mBuffUpdateList = {}
end

-- 更新技能的cd时间和持续时间
function GodDomainHelper:updateSkill( dt )
    for i = #self.mBuffUpdateList, 1, -1 do
        local tempUpdater = self.mBuffUpdateList[i]
        local tempStatus = tempUpdater:update(dt)
        if tempStatus == GodDomainHelper.BuffStatus.eRemove or tempStatus == GodDomainHelper.BuffStatus.eReady then
            table.remove(self.mBuffUpdateList, i)
        end
    end
end

-- 检查当前的飞行器是否正在释放技能,如果是,则返回正在释放的技能列表
function GodDomainHelper:startActiveSkillsInUse( playerInfo )
    local ret = {}
    for _, v in ipairs(playerInfo.ActiveSkillsInfo) do
        if v.CdTime > 0 or v.ValidTime > 0 then
            table.insert(ret, {
                playerInfo  = playerInfo,
                buffInfo    = v,
                usePlayerId = playerInfo.PlayerId,
                isSelfUse   = (playerInfo.PlayerId == NetworkResData:getPlayerInfo().PlayerId)
            })
        end
    end

    --for _, v in ipairs(playerInfo.ReceiveActiveSkillInfo) do
    --    if v.ValidTime > 0 then
    --        table.insert(ret, {
    --            playerInfo = playerInfo,
    --            buffInfo   = v,
    --        })
    --    end
    --end
    for _, v in ipairs(ret) do
        self:startActiveSkill(v)
    end
end