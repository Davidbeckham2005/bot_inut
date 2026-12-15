--[[
	文件名：GodDomainStrongholdLayer.lua
	描述：神域争霸据点界面
	创建人：yuechunlin
	创建时间：2016.6.15
--]]

local GodDomainStrongholdLayer = class("GodDomainStrongholdLayer", function(params)
    return display.newLayer()
end)

-- 飞机创建配置
local planePos = {
    -- 我方飞机
    ["Our"] = {
        cc.p(150 , 100), cc.p(150, 200), cc.p(150, 300), cc.p(150, 400), cc.p(150, 500),
        cc.p(150 , 100), cc.p(150, 200), cc.p(150, 300), cc.p(150, 400), cc.p(150, 500),
        
    },
    -- 敌方飞机
    ["Enemy"] = {
        cc.p(986 , 100), cc.p(986, 200), cc.p(986, 300), cc.p(986, 400), cc.p(986, 500),
        cc.p(986 , 100), cc.p(986, 200), cc.p(986, 300), cc.p(986, 400), cc.p(986, 500),
    },
}

-- 阵营枚举
local sideType = {
    Our         = 1,
    Enemy       = 2,
}

local Scheduler = cc.Director:getInstance():getScheduler()

--[[
    params:
    Table params:
    {
        subType: 默认显示的子页面
        subData: 传给子页面的参数
    }
--]]
function GodDomainStrongholdLayer:ctor()
    self.mOurPlane       = {} -- 保存我方飞机列表
    self.mEnemyPlane     = {} -- 保存敌方飞机列表
    self.mCurrentResInfo = {} -- 保存刷新之前GodDomainHelper.enterResInfo 刷新飞机后更新

    -- 屏蔽底层点击事件
    ui.registerSwallowTouch({node = self})

    -- 初始化界面
    self:setUI()

    -- 重新进入游戏 在节点中 wz 7.1
    if GodDomainHelper.enterResInfo then
        -- 刷新页面
        self:refreshLayer()
        -- 刷新飞机
        self:refreshPlane()
    end

    local function registerParentEvents( ... )
        local pParent = self:getParent()
        if not tolua.isnull(pParent) and pParent.registerEvents then
            pParent:registerEvents()
        end
    end

    -- 当前资源点数据 wz 7.1
    local event_node_1 = cc.Node:create()
    self:addChild(event_node_1)

    Notification:registerAutoObserver(event_node_1, function ()
        -- 刷新页面
        self:refreshLayer()
        -- 刷新飞机
        self:refreshPlane()
    end, {GodDomainHelper.Events.eGodDomainResInfo})

    -- 某玩家进入或退出了资源点
    local event_node_2 = cc.Node:create()
    self:addChild(event_node_2)

    Notification:registerAutoObserver(event_node_2, function (node, resData)
        -- 当自己收到退出消息时，关闭当前界面
        if resData.PlayerId == NetworkResData:getPlayerInfo().PlayerId and resData.IsEnter == false then
            registerParentEvents()
            -- 退出消息
            self:removeFromParent()
            Notification:postNotification(GodDomainHelper.Events.eGodDomainEnterOrQuiteRes)
        else
            -- 刷新页面
            self:refreshLayer()
            -- 刷新飞机
            self:refreshPlane()
        end
    end, {GodDomainHelper.Events.eGodDomainEnterOrQuiteRes})

    -- 发生了战斗
    local event_node_3 = cc.Node:create()
    self:addChild(event_node_3)

    Notification:registerAutoObserver(event_node_3, function (node, data)
        -- 优化用 mCurrentResInfo 判断 是否需要刷新
        -- 自己发起的挑战 不走这个逻辑
        if data.attackPlayerId == NetworkResData:getPlayerInfo().PlayerId then
            return
        end

        -- 自己被打败 退出至map
        if not next(GodDomainHelper.enterResInfo) then
            registerParentEvents()
            -- 
            self:removeFromParent()

            Notification:postNotification(GodDomainHelper.Events.eGodDomainFightOver)
            return
        end

        -- 刷新页面
        self:refreshLayer()
        -- 刷新飞机
        self:refreshPlane()
    end, {GodDomainHelper.Events.eGodDomainFightOver})
end

function GodDomainStrongholdLayer:createScrollCloud( ... )
    local bgSize = cc.size(1586, 880)

    local cloudList = {}
    for i = 1, 2 do
        local cloudSprite = ui.newSprite("syzb_22.png")
        cloudSprite:setPosition(cc.p(bgSize.width / 2 + (i - 1) * bgSize.width, bgSize.height / 2))
        self.mBgLayer.mBgSprite:addChild(cloudSprite)

        table.insert(cloudList, cloudSprite)
    end

    local speed = 5
    schedule(cloudList[1], function ( ... )
        local _, cloudSprite = next(cloudList)
        local x,y = cloudSprite:getPosition()
        if x + bgSize.width / 2 - speed < 0 then
            table.remove(cloudList, 1)
            table.insert(cloudList, cloudSprite)
            cloudSprite:setPositionX(cloudList[1]:getPositionX() + bgSize.width)
        end

        for i,v in ipairs(cloudList) do
            local x,y = v:getPosition()
            x = x - speed
            v:setPosition(cc.p(x, y))
        end
    end, 0)
end

function GodDomainStrongholdLayer:setUI()
    -- 创建背景
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "syzb_21.jpg",
        onCloseCallback = function ( ... )
            GodDomainHelper:quitPoint(GodDomainHelper.enterResInfo.ResPointId, function()
            end)
        end
    }))
    self:addChild(layer)

    local widget = ccui.Widget:create()
    widget:setAnchorPoint(cc.p(0.5, 0.5))
    widget:setPosition(cc.p(layer.mBgSize.width / 2, layer.mBgSize.height / 2))
    widget:setContentSize(cc.size(1136, 640))
    layer.mBgSprite:addChild(widget, 5)

    self.mBgLayer  = layer
    self.bgSprite  = widget
    self.mBgSize   = cc.size(1136, 640)

    -- 重新设置关闭按钮位置
    layer.mCloseButton:retain()
    layer.mCloseButton:removeFromParent()
    self.bgSprite:addChild(layer.mCloseButton, 5)
    layer.mCloseButton:setPosition(cc.p(1096, 600))
    layer.mCloseButton:release()

    -- 滚动的云
    self:createScrollCloud()

    -- 辅助函数
    local function addLabel(parent, anchor, pos, strText, textSize, textColor)
        local label = ui.newLabel({
            text            = strText, 
            color           = textColor, 
            size            = textSize, 
            x               = pos.x, 
            y               = pos.y, 
            needOutLine     = true,
            font            = _FONT_PANGWA,
        })
        label:setAnchorPoint(anchor)
        parent:addChild(label)

        return label
    end

    -- 创建导航栏
    local topBgSprite = ui.newScale9Sprite("c_158.png")
    topBgSprite:setContentSize(cc.size(370, 130))
    topBgSprite:setAnchorPoint(cc.p(0.5, 1))
    topBgSprite:setPosition(cc.p(display.cx, display.height))
    topBgSprite:setScale(Adapter.MinScale)

    local topBgSize = topBgSprite:getContentSize()
    self:addChild(topBgSprite)

    -- 资源和倒计时信息Label
    self.ourResLabel = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.8), "", 22, ColorList.ccGreen)
    self.otherResLabel = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.54), "", 22, ColorList.ccRed)
    self.remainTimeLabel = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.28), "", 22)

    local needScore = GoddomainConfig.items[1].victoryNeedResource
    local function resetResLabel()
        self.ourResLabel:setString(string.format(TR("我方据点: %d  资源: %d/%d"), GodDomainHelper.teamResCount, GodDomainHelper.teamResScore, needScore))
        self.otherResLabel:setString(string.format(TR("敌方据点: %d  资源: %d/%d"), GodDomainHelper.enemyResCount, GodDomainHelper.enemyResScore, needScore))
    end
    resetResLabel()

    -- 显示倒计时
    local secRemain = GodDomainHelper.remainTime
    schedule(self.remainTimeLabel, function ( ... )
        resetResLabel()
        -- 处理时间
        secRemain = secRemain - 1
        if (secRemain <= 0) then
            self.remainTimeLabel:stopAllActions()
            return
        end
        self.remainTimeLabel:setString(string.format(TR("结束倒计时: %02d:%02d"), secRemain / 60, secRemain % 60))
    end, 1)

    -- 注册定时器删除事件
    self.remainTimeLabel:registerScriptHandler(function(eventType)
        if eventType == "exit" then
            if self.schelTime ~= nil then
                Scheduler:unscheduleScriptEntry(self.schelTime)
                self.schelTime = nil
            end
        end
    end)
end

-- 刷新飞机
function GodDomainStrongholdLayer:refreshPlane()
    -- 判断是否属于B队 自己队伍显示在下方
    if GodDomainHelper:isInTeamB() then
        -- 我方没有飞机 第一次创建
        if next(self.mOurPlane) == nil then
            for k, id in ipairs(GodDomainHelper.enterResInfo.B or {}) do
                local planInfo = {}
                planInfo.Id = id
                planInfo.plan = self:addPlane({
                    playerId        = planInfo.Id,
                    position        = planePos.Our[k],
                    side            = sideType.Our,
                })
                table.insert(self.mOurPlane, planInfo)
            end
        -- 之后的刷新
        else
            -- 先删除
            local delList = self:getTeamBDelList()
            self:deletePlaneInOurTeam(delList)
            -- 再添加
            local addList = self:getTeamBAddList()
            self:addPlaneToOurTeam(addList)
        end

        -- 敌方飞机 第一次创建
        if next(self.mEnemyPlane) == nil then
            for k, id in ipairs(GodDomainHelper.enterResInfo.A or {}) do
                local planInfo = {}
                planInfo.Id = id
                planInfo.plan = self:addPlane({
                    playerId    = planInfo.Id,
                    position    = planePos.Enemy[k],
                    side        = sideType.Enemy,
                })
                table.insert(self.mEnemyPlane, planInfo)
            end
        -- 之后的刷新
        else
            -- 先删除
            local delList = self:getTeamADelList()
            self:deletePlaneInEnemyTeam(delList)
            -- 再添加
            local addList = self:getTeamAAddList()
            self:addPlaneToEnemyTeam(addList)
        end
    else
        if next(self.mOurPlane) == nil then
            for k, id in ipairs(GodDomainHelper.enterResInfo.A or {}) do
                local planInfo = {}
                planInfo.Id = id
                planInfo.plan = self:addPlane({
                    playerId    = planInfo.Id,
                    position    = planePos.Our[k],
                    side        = sideType.Our,
                })
                table.insert(self.mOurPlane, planInfo)
            end
        else
            local delList = self:getTeamADelList()
            self:deletePlaneInOurTeam(delList)

            local addList = self:getTeamAAddList()
            self:addPlaneToOurTeam(addList)
        end

        if next(self.mEnemyPlane) == nil then
            for k, id in ipairs(GodDomainHelper.enterResInfo.B or {}) do
                local planInfo = {}
                planInfo.Id = id
                planInfo.plan = self:addPlane({
                    playerId    = planInfo.Id,
                    position    = planePos.Enemy[k],
                    side        = sideType.Enemy,
                })
                table.insert(self.mEnemyPlane, planInfo)
            end
        else
            local delList = self:getTeamBDelList()
            self:deletePlaneInEnemyTeam(delList)

            local addList = self:getTeamBAddList()
            self:addPlaneToEnemyTeam(addList)
        end
    end

    -- 暂存本次数据 做下次对比用
    self.mCurrentResInfo = clone(GodDomainHelper.enterResInfo)
end

function GodDomainStrongholdLayer:refreshLayer()
    -- 停止定时器
    if self.schelTime ~= nil then
        Scheduler:unscheduleScriptEntry(self.schelTime)
        self.schelTime = nil
    end

    -- 进度条
    if self.mTimeProgress then
        self.mTimeProgress:removeFromParent()
        self.mTimeProgress = nil
    end

    -- 剩余时间
    if self.mRemainTimeLabel then
        self.mRemainTimeLabel:removeFromParent()
        self.mRemainTimeLabel = nil
    end

    -- 占领按钮
    if self.mGetBtn then
        self.mGetBtn:removeFromParent()
        self.mGetBtn = nil
    end

    if self:checkGetBtnStatus() then
        -- 占领按钮
        self.mGetBtn = ui.newButton({
            normalImage     = "syzb45.png",
            scale           = 0.8,
            position        = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.3),
            clickAction     = function()
            end
        })
        self.bgSprite:addChild(self.mGetBtn, 5)

        self:setGetBtnAction()
    end

    if not self.mResNode then
        if GodDomainHelper.enterResInfo and GodDomainHelper.enterResInfo.ResPointId then
            local pic = GoddomainPointModel.items[GodDomainHelper.enterResInfo.ResPointId].pic
            self.mResNode = ui.newSprite(pic..".png")
            self.mResNode:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.55))
            self.mResNode:setScale(1.5)
            self.bgSprite:addChild(self.mResNode)
        end
    end

    -- 如果正在占领资源点
    if GodDomainHelper.enterResInfo.ResPointStatus == 1 then
        if tolua.isnull(self.mTimeProgress) then
            local curTime = cc.clampf(GodDomainHelper.enterResInfo.Time, 0, GoddomainConfig.items[1].occupyNeedSeconds)
            -- 创建进度条
            self.mTimeProgress = require("Common.ProgressBar").new({
                barImage    = "xyzy_17.png",
                bgImage     = "xyzy_16.png",
                currValue   = GodDomainHelper.enterResInfo.TotalTime - curTime,
                maxValue    = GodDomainHelper.enterResInfo.TotalTime,
                barType     = ProgressBarType.eHorizontal,
                needLabel   = true,
                font        = _FONT_PANGWA,
                size        = 30,
                color       = ColorList.ccWhite,
            })
            self.mTimeProgress:setScale(0.9)
            self.mTimeProgress:setPosition(cc.p(self.mBgSize.width / 2, 100))
            self.bgSprite:addChild(self.mTimeProgress)
        end

        local formatStr = ""
        -- 操作玩家阵营
        if self:checkPlayerSide() == sideType.Our then
            formatStr = TR("#00FF00我方#F6D908正在占领，剩余时间#00FF00%s#F6D908秒")
        elseif self:checkPlayerSide() == sideType.Enemy then
            formatStr = TR("#FF0000敌方#F6D908正在占领，剩余时间#00FF00%s#F6D908秒")
        end

        self.mRemainTimeLabel = ui.newLabel({
            text        = string.format(formatStr, GodDomainHelper.enterResInfo.Time),
            size        = 26,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        self.bgSprite:addChild(self.mRemainTimeLabel)
        self.mRemainTimeLabel:setPosition(cc.p(self.mBgSize.width / 2, 60))

        if not self.schelTime then
            self.schelTime = Scheduler:scheduleScriptFunc(handler(self, self.upTime), 1.0, false)
        end
    end

    -- 如果已经占领资源点
    if GodDomainHelper.enterResInfo.ResPointStatus == 2 then
        local formatStr = ""
        -- 操作玩家阵营
        if self:checkPlayerSide() == sideType.Our then
            formatStr = TR("#00FF00我方#F6D908占领该据点")
        elseif self:checkPlayerSide() == sideType.Enemy then
            formatStr = TR("#FF0000敌方#F6D908占领该据点")
        end

        self.mRemainTimeLabel = ui.newLabel({
            text            = formatStr,
            size            = 26,
            font            = _FONT_PANGWA,
            needOutLine     = true,
        })
        self.bgSprite:addChild(self.mRemainTimeLabel)
        self.mRemainTimeLabel:setPosition(cc.p(self.mBgSize.width / 2, 60))
    end

    if self.mTimeProgress then
        self.mTimeProgress:setVisible(GodDomainHelper.enterResInfo.ResPointStatus == 1)
    end
end

-- 定时器刷新
function GodDomainStrongholdLayer:upTime()
    -- 服务端倒计时比客户端快时
    if (not GodDomainHelper.enterResInfo.Time) or GodDomainHelper.enterResInfo.Time < 0 then
        if self.schelTime ~= nil then
            Scheduler:unscheduleScriptEntry(self.schelTime)
            self.schelTime = nil
        end
        return
    end

    if GodDomainHelper.enterResInfo.Time >= 0 then
        if self.mTimeProgress then
            self.mTimeProgress:setCurrValue(GodDomainHelper.enterResInfo.TotalTime - GodDomainHelper.enterResInfo.Time, true, 1)
        end

        if self.mRemainTimeLabel then
            if self:checkPlayerSide() == sideType.Our then
                self.mRemainTimeLabel:setString(string.format(TR("#00FF00我方#F6D908正在占领，剩余时间#00FF00%s#F6D908秒"), GodDomainHelper.enterResInfo.Time))
            elseif self:checkPlayerSide() == sideType.Enemy then
                self.mRemainTimeLabel:setString(string.format(TR("#FF0000敌方#F6D908正在占领，剩余时间#00FF00%s#F6D908秒"), GodDomainHelper.enterResInfo.Time))
            end
        end
    else
        -- 停止定时器
        if self.schelTime ~= nil then
            Scheduler:unscheduleScriptEntry(self.schelTime)
            self.schelTime = nil
        end
        -- 仅播放倒计时 结束后等待推送
    end
end

-- params:
--     position : 位置
--     side     : sideType 区分敌我
--     playerId : 玩家id
function GodDomainStrongholdLayer:addPlane(params)
    local nodeSize = cc.size(120, 120)

    local node = ccui.Widget:create()
    node:setAnchorPoint(cc.p(0.5, 0.5))
    node:setContentSize(nodeSize)
    node:setPosition(params.position)
    node:setTouchEnabled(true)
    self.bgSprite:addChild(node)

    local playerInfo = self:getPlayerInfoInPlayerList(params.playerId)
    if not playerInfo then
        node:removeFromParent()
        return nil
    end
    local PlaneConfig = GoddomainMountModel.items[playerInfo.MountModelId] or GoddomainMountModel.items[26010001]

    -- 飞机
    local planeEff = ui.newEffect({
        parent      = node,
        effectName  = PlaneConfig.pic,
        scale       = ConfigFunc:getGodDomainMountScale(playerInfo.MountModelLevel),
        loop        = true,
        endRelease  = false,
    })
    planeEff:setPosition(cc.p(60, 60))

    if params.side == sideType.Our then
        -- 蓝色的弧形的图片
        local tempSprite = ui.newSprite("syzb_29.png")
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(110, 60))
        node:addChild(tempSprite)
    elseif params.side == sideType.Enemy then
        -- 红色的弧形的图片
        local tempSprite = ui.newSprite("syzb_28.png") 
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(110, 60))
        node:addChild(tempSprite)
        node:setRotation3D(cc.vec3(0, 180, 0))
    end

    node:addTouchEventListener(function(pSender, eventType)
        if eventType == ccui.TouchEventType.ended then
            if not tolua.isnull(self.mCheckBtn) or not tolua.isnull(self.mFightBtn) then
                if not tolua.isnull(self.mCheckBtn) then
                    self.mCheckBtn:removeFromParent()
                    self.mCheckBtn = nil
                end

                if not tolua.isnull(self.mFightBtn) then
                    self.mFightBtn:removeFromParent()
                    self.mFightBtn = nil
                end
                return
            end

            -- 当前节点的坐标
            local node_X,node_Y = node:getPosition()

            -- 重建查看按钮
            self.mCheckBtn = ui.newButton({
                normalImage = "syzb_23.png",
                clickAction = function()
                    local clickItem = nil
                    for _,v in pairs(GodDomainHelper.playerList) do
                        if (v.PlayerId == params.playerId) then
                            clickItem = {ModelId = v.MountModelId, Guid = v.PlayerId, Name = v.PlayerName}
                            break
                        end
                    end

                    if (clickItem ~= nil) then
                        local layer = require("GodDomain.GodDomainDlgLookLayer").new({AeroInfo = clickItem})
                        self:addChild(layer)
                    end
                end
            })
            self.mCheckBtn:setAnchorPoint(cc.p(1, 1))
            self.mCheckBtn:setPosition(cc.p(node_X - nodeSize.width * 0.15, node_Y - nodeSize.height * 0.15))
            self.bgSprite:addChild(self.mCheckBtn)

            -- 重建战斗按钮
            if params.side == sideType.Enemy then
                self.mFightBtn  = ui.newButton({
                    normalImage = "syzb_24.png",
                    clickAction = function()
                        self:fightBtnClicked(params.playerId)
                    end
                })
                self.mFightBtn:setAnchorPoint(cc.p(0, 1))
                self.mFightBtn:setPosition(cc.p(node_X + nodeSize.width * 0.15, node_Y - nodeSize.height * 0.15))
                self.bgSprite:addChild(self.mFightBtn)
            end
        end
    end)

    return node
end

-- playerId 挑战玩家ID
function GodDomainStrongholdLayer:fightBtnClicked(playerId)
    -- 避免多次点击
    self.mFightBtn:setEnabled(false)

    -- 屏蔽所有点击
    local snode = cc.Node:create()
    snode:setContentSize(640, 1136)
    self.bgSprite:addChild(snode)

    ui.registerSwallowTouch({node = snode})

    self.mLockTime = 0

    schedule(snode, function(node)
        self.mLockTime = self.mLockTime + 1
        if self.mLockTime > 4 then
            node:removeFromParent()
        end
    end, 1.0)

    local function startBattle( info )
        local display = getBattleDisplayInfo(BattleType.eGodDomain)  
        require("ComBattle.BattleEntry"):startBattle({
            data        = info,
            mapId       = ConfigFunc:getBattleNodeBgList(),
            skip        = display.skip,
            tuoguan     = display.tuoguan,
            skill       = display.skill,
            callback    = function(result)
                -- 根据本地结果设置下胜利或者失败
                info.IsWinFight = (info.Result.IsWin == true and 1 or 0)
                -- 弹出结算界面
                local layer = require("Grab.FightBalanceLayer").new({
                    type            = BattleType.eGodDomain,
                    enemyName       = info.TargetName,
                    enemyFap        = info.TargetFap,
                    fightValue      = info,
                    buttonFunc      = function(layer)
                        game.replaceScene(require("GodDomain.GodDomainMapScene").new())
                    end
                })
                cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            end
        })
    end

    -- 调用战斗
    GodDomainHelper:playerFight(playerId, GodDomainHelper.enterResInfo.ResPointId, function(info)
        if not tolua.isnull(snode) then
            snode:removeFromParent()
        end
        if not tolua.isnull(self.mFightBtn) then
            self.mFightBtn:setEnabled(true)
        end
        if info then
            startBattle(info)
        end
    end)
end

-- 判断该资源点占领玩家阵营 返回 sideType枚举
function GodDomainStrongholdLayer:checkPlayerSide()
    if GodDomainHelper:isInTeamB() then
        if GodDomainHelper.enterResInfo.TeamName == GodDomainHelper.teamA then
            return sideType.Enemy
        elseif GodDomainHelper.enterResInfo.TeamName == GodDomainHelper.teamB then
            return sideType.Our
        end
    else
        if GodDomainHelper.enterResInfo.TeamName == GodDomainHelper.teamA then
            return sideType.Our
        elseif GodDomainHelper.enterResInfo.TeamName == GodDomainHelper.teamB then
            return sideType.Enemy
        end
    end
end

-- 占领按钮显示状态 true false
function GodDomainStrongholdLayer:checkGetBtnStatus()
    local flag = false

    -- 初始状态 显示
    if (not GodDomainHelper.enterResInfo.ResPointStatus) or GodDomainHelper.enterResInfo.ResPointStatus == 0 then
        flag = true
    end

    -- 占领中 不显示
    if GodDomainHelper.enterResInfo.ResPointStatus == 1 then
        -- 我方占领 不显示
        if self:checkPlayerSide() == sideType.Our then
        end

        -- 敌方占领
        if self:checkPlayerSide() == sideType.Enemy then
            flag = true
        end
    end

    -- 被占领 看状态
    if GodDomainHelper.enterResInfo.ResPointStatus == 2 then
        -- 我方占领 不显示
        if self:checkPlayerSide() == sideType.Our then
        end

        -- 敌方占领
        if self:checkPlayerSide() == sideType.Enemy then
            flag = true
        end
    end

    return flag
end

-- 占领按钮点击
function GodDomainStrongholdLayer:setGetBtnAction()
    if not self.mGetBtn then return end

    -- 初始状态 显示
    if (not GodDomainHelper.enterResInfo.ResPointStatus) or GodDomainHelper.enterResInfo.ResPointStatus == 0 then
        self.mGetBtn:setClickAction(function()
            GodDomainHelper:occupyPoint(GodDomainHelper.enterResInfo.ResPointId, function()
                    end)
            end)
        return
    end

    -- 有无敌方飞机
    if GodDomainHelper:isInTeamB() then
        if GodDomainHelper.enterResInfo.A and next(GodDomainHelper.enterResInfo.A) then
            self.mGetBtn:setClickAction(function()
                ui.showFlashView({text = TR("占领前先打败所有敌人")})
            end)
        else
            self.mGetBtn:setClickAction(function()
                GodDomainHelper:occupyPoint(GodDomainHelper.enterResInfo.ResPointId, function()
                    end)
            end)
        end
    else
        if GodDomainHelper.enterResInfo.B and next(GodDomainHelper.enterResInfo.B) then
            self.mGetBtn:setClickAction(function()
                ui.showFlashView({text = TR("占领前先打败所有敌人")})
            end)
        else
            self.mGetBtn:setClickAction(function()
                GodDomainHelper:occupyPoint(GodDomainHelper.enterResInfo.ResPointId, function()
                    end)
            end)
        end
    end
end

-- 根据玩家ID查询 playerList 中对应玩家数据
function GodDomainStrongholdLayer:getPlayerInfoInPlayerList(playerId)
    local info
    if not playerId then return end

    for k, v in ipairs(GodDomainHelper.playerList) do
        if v.PlayerId == playerId then
            info = v
        end
    end

    return info
end

-- 获得A方应该删除的id列表
function GodDomainStrongholdLayer:getTeamADelList()
    local list = {}

    for k, cid in ipairs(self.mCurrentResInfo.A or {}) do
        local flag = false
        for _, id in ipairs(GodDomainHelper.enterResInfo.A or {}) do
            if cid == id then
                flag = true
            end
        end

        if not flag then
            table.insert(list, cid)
        end
    end

    return list
end

-- 获得A方应该添加的id列表
function GodDomainStrongholdLayer:getTeamAAddList()
    local list = {}

    for _, id in ipairs(GodDomainHelper.enterResInfo.A or {}) do
        local flag = false

        for k, cid in ipairs(self.mCurrentResInfo.A or {}) do
            if cid == id then
                flag = true
            end
        end

        if not flag then
            table.insert(list, id)
        end
    end

    return list
end

-- 获得B方应该删除的id列表
function GodDomainStrongholdLayer:getTeamBDelList()
    local list = {}

    for k, cid in ipairs(self.mCurrentResInfo.B or {}) do
        local flag = false
        for _, id in ipairs(GodDomainHelper.enterResInfo.B or {}) do
            if cid == id then
                flag = true
            end
        end

        if not flag then
            table.insert(list, cid)
        end
    end

    return list
end

-- 获得B方应该添加的id列表
function GodDomainStrongholdLayer:getTeamBAddList()
    local list = {}

    for _, id in ipairs(GodDomainHelper.enterResInfo.B or {}) do
        local flag = false

        for k, cid in ipairs(self.mCurrentResInfo.B or {}) do
            if cid == id then
                flag = true
            end
        end

        if not flag then
            table.insert(list, id)
        end
    end

    return list
end

-- 删除我方该删除的飞机
function GodDomainStrongholdLayer:deletePlaneInOurTeam(delList)
    if next(delList) == nil then
        return
    end

    for k, did in ipairs(delList) do
        for _, planInfo in ipairs(self.mOurPlane) do
            if planInfo.Id == did then
                planInfo.Id = nil
                planInfo.plan:removeFromParent()
                planInfo.plan = nil
            end
        end
    end
end

-- 添加我方飞机
function GodDomainStrongholdLayer:addPlaneToOurTeam(addlist)
    if next(addlist) == nil then
        return
    end

    local remainList = clone(addlist)
    local index = 1
    local planeNum = 0

    -- 补空位
    for k, planInfo in ipairs(self.mOurPlane) do
        if planInfo.Id == nil then
            if addlist[index] then
                planInfo.Id = addlist[index]
                planInfo.plan = self:addPlane({
                    playerId = planInfo.Id,
                    position = planePos.Our[k],
                    side     = sideType.Our,
                    })
                index = index + 1
                table.remove(remainList, 1)
            end
        end
    end

    -- 如果补完
    if next(remainList) == nil then return end

    -- 当前飞机个数
    for k, planInfo in ipairs(self.mOurPlane) do
        if planInfo.Id ~= nil then
            planeNum = planeNum + 1
        end
    end

    -- 往后加
    for k, id in ipairs(remainList) do
        local posid = planeNum + k
        local planInfo = {}
        planInfo.Id = id
        planInfo.plan = self:addPlane({
            playerId = planInfo.Id,
            position = planePos.Our[posid],
            side     = sideType.Our,
            })
        table.insert(self.mOurPlane, planInfo)
    end
end

-- 删除敌方该删除的飞机
function GodDomainStrongholdLayer:deletePlaneInEnemyTeam(delList)
    if next(delList) == nil then
        return
    end

    for k, did in ipairs(delList) do
        for _, planInfo in ipairs(self.mEnemyPlane) do
            if planInfo.Id == did then
                planInfo.Id = nil
                planInfo.plan:removeFromParent()
                planInfo.plan = nil
            end
        end
    end
end

-- 添加敌方该添加的飞机
function GodDomainStrongholdLayer:addPlaneToEnemyTeam(addlist)
    if next(addlist) == nil then
        return
    end

    local remainList = clone(addlist)
    local index      = 1
    local planeNum   = 0

    -- 补空位
    for k, planInfo in ipairs(self.mEnemyPlane) do
        if planInfo.Id == nil then
            if addlist[index] then
                planInfo.Id = addlist[index]
                planInfo.plan = self:addPlane({
                    playerId = planInfo.Id,
                    position = planePos.Enemy[k],
                    side     = sideType.Enemy,
                    })
                index = index + 1
                table.remove(remainList, 1)
            end
        end
    end

    -- 如果补完
    if next(remainList) == nil then return end

    -- 当前飞机个数
    for k, planInfo in ipairs(self.mEnemyPlane) do
        if planInfo.Id ~= nil then
            planeNum = planeNum + 1
        end
    end

    -- 往后加
    for k, id in ipairs(remainList) do
        local posid = planeNum + k
        local planInfo = {}
        planInfo.Id = id
        planInfo.plan = self:addPlane({
            playerId = planInfo.Id,
            position = planePos.Enemy[posid],
            side     = sideType.Enemy,
            })
        table.insert(self.mEnemyPlane, planInfo)
    end
end

return GodDomainStrongholdLayer