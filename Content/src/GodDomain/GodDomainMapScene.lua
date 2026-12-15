--[[
	文件名：GodDomainMapScene.lua
	描述：神域争霸地图
	创建人 yuechunlin
	创建时间：2017.01.09
--]]

local GodDomainMapScene = class("GodDomainMapScene", function(params)
    return ui.newScene()
end)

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

local function addButton(parent, anchor, pos, btnImg, callback)
    local button = ui.newButton({
        normalImage     = btnImg,
        position        = pos,
        clickAction     = callback,
    })
    button:setAnchorPoint(anchor)
    parent:addChild(button)

    return button
end

local function removeOneNode(node)
    if (node ~= nil) then
        node:removeFromParent()
        node = nil
    end
end

local function convertServerPos(pos)
    if pos.x and pos.y then
        return pos
    else
        return cc.p(pos[1], pos[2])
    end
end

function GodDomainMapScene:ctor(params)
    -- 公共资源
    self.footholdNodeList = {}          -- 据点列表
    self.aerocraftNodeList = {}         -- 飞行器列表

    -- 初始化界面
    self:setUI()

    -- 弹出界面
    self.mPopLayer = nil

    -- 判断比赛是否已经结束
    if (GodDomainHelper.battleResultData ~= nil) then
        local layer = require("GodDomain.GodDomainEndPopLayer").new({
                pageInfo = GodDomainHelper.battleResultData
            })
        self:addPopLayer(layer)
        return
    end

    -- 判断当前玩家是否在据点里
    local isInFoothold = false
    for _,v in pairs(GodDomainHelper.playerList) do
        if (v.PlayerId == NetworkResData:getPlayerInfo().PlayerId) then
            isInFoothold = (v.Status == 1)
            break
        end
    end

    -- 读取玩家所在的阵营（为nil说明还没收到推送信息）
    if (GodDomainHelper.myTeamName ~= nil) then
        self:loadMap()
    end

    -- 注册socket通知事件
    self:registerEvents()

    self:registerScriptHandler(function(eventType)
        if eventType == "enterTransitionFinish" then
            self:checkRebirth()
            self:refreshAllSkillView()
        elseif eventType == "exit" then
        end
    end)

    if (isInFoothold == true) then
        performWithDelay(self.bgSprite, function ()
            local layer = require("GodDomain.GodDomainStrongholdLayer").new()
            self:addPopLayer(layer)
        end, 0)
    end
end

-- 添加弹出界面
function GodDomainMapScene:addPopLayer( layer )
    if not tolua.isnull(self.mPopLayer) then
        self.mPopLayer:removeFromParent()
    end

    self.mPopLayer = layer
    self:addChild(self.mPopLayer)
end

-- 创建滚动的云
function GodDomainMapScene:createScrollCloud( ... )
    local cloudList = {}
    for i = 1, 2 do
        local cloudSprite = ui.newSprite("syzb_22.png")
        cloudSprite:setPosition(cc.p(self.bgSize.width / 2 + (i - 1) * self.bgSize.width, self.bgSize.height / 2))
        cloudSprite:setScale(Adapter.MinScale)
        self.bgSprite:addChild(cloudSprite)

        table.insert(cloudList, cloudSprite)
    end

    local speed = 5
    schedule(cloudList[1], function ( ... )
        local _, cloudSprite = next(cloudList)
        local x,y = cloudSprite:getPosition()
        if x + self.bgSize.width / 2 - speed < 0 then
            table.remove(cloudList, 1)

            local endIdx = table.maxn(cloudList)
            cloudSprite:setPositionX(cloudList[endIdx]:getPositionX() + self.bgSize.width)
            table.insert(cloudList, cloudSprite)
        end

        for i,v in ipairs(cloudList) do
            local x,y = v:getPosition()
            x = x - speed
            v:setPosition(cc.p(x, y))
        end
    end, 0)
end

-- 创建界面UI
function GodDomainMapScene:setUI()
    -- 创建背景
    local bgSprite = ui.newSprite("syzb_21.jpg")
    local bgSize = bgSprite:getContentSize()

    self.bgSprite = bgSprite
    self.bgSize = cc.size(bgSize.width * Adapter.MinScale, bgSize.height * Adapter.MinScale)

    -- 创建移动的云
    self:createScrollCloud()

    -- 创建可拖动区域
    local bgScrollView = ccui.ScrollView:create()
    bgScrollView:setContentSize(cc.size(display.width, display.height))
    bgScrollView:setInnerContainerSize(self.bgSize)
    bgScrollView:setAnchorPoint(cc.p(0.5, 0.5))
    bgScrollView:setPosition(cc.p(display.cx, display.cy))
    bgScrollView:setDirection(ccui.ScrollViewDir.both)
    self:addChild(bgScrollView)

    self.bgSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.bgSprite:setScale(Adapter.MinScale)
    self.bgSprite:setPosition(cc.p(self.bgSize.width * 0.5, self.bgSize.height * 0.5))
    bgScrollView:addChild(self.bgSprite)

    -- 自动居中显示
    performWithDelay(self.bgSprite, function ()
        local x, y = (display.width - self.bgSize.width) / 2, (display.height - self.bgSize.height) / 2
        bgScrollView:getInnerContainer():setPosition(cc.p(x, y))
    end, 0)

    -- 创建导航栏
    local topBgSprite = ui.newScale9Sprite("c_158.png")
    topBgSprite:setContentSize(cc.size(370, 130))
    topBgSprite:setAnchorPoint(cc.p(0.5, 1))
    topBgSprite:setPosition(cc.p(display.cx, display.height))
    topBgSprite:setScale(Adapter.MinScale)

    local topBgSize = topBgSprite:getContentSize()
    self:addChild(topBgSprite)

    -- 关闭按钮
    local btnClose = ui.newButton({
        normalImage = "c_15.png",
        anchorPoint = cc.p(1, 0.5),
        clickAction = function()
            GodDomainHelper:leave()
            GodDomainHelper:resetCache()
            
            game.replaceScene(require("Home.HomeScene").new())
        end
    })
    btnClose:setAnchorPoint(cc.p(1, 1))
    btnClose:setPosition(cc.p(display.width + 10, display.height + 10))
    btnClose:setScale(Adapter.MinScale)
    self:addChild(btnClose)

    -- 聊天按钮
    local btnChat = ui.newButton({
        normalImage = "syzb_40.png",
        position    = cc.p(10, topBgSize.height * 0.5),
        clickAction = function()
        end
    })
    btnChat:setAnchorPoint(cc.p(0.5, 0))
    btnChat:setPosition(cc.p(display.cx - 200 * Adapter.MinScale, 20 * Adapter.MinScale))
    btnChat:setScale(Adapter.MinScale * 0.8)
    self:addChild(btnChat)

    local chatInfoList = {}
    local curChat = nil

    local function createChatPopView( ... )
        local function createOneChatView( )
            local chatBgSprite = ui.newScale9Sprite("syzb_52.png")
            chatBgSprite:setPosition(cc.p(110, 100))
            chatBgSprite:setAnchorPoint(cc.p(0, 0.5))
            chatBgSprite:setOpacity(0)
            btnChat:addChild(chatBgSprite)

            local _, tempInfo = next(chatInfoList)
            local tempLabel = ui.newLabel({
                text            = string.format("#00FF00%s#FFFFFF:%s", tempInfo.Name, tempInfo.Content),
                font            = _FONT_PANGWA,
                size            = 24,
                needOutLine     = true,
                dimensions      = cc.size(400, 0),
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            chatBgSprite:addChild(tempLabel)

            local labelSize = tempLabel:getContentSize()
            local chatBgSize = cc.size(450, labelSize.height + 5 > 42 and labelSize.height + 5 or 42)

            chatBgSprite:setContentSize(chatBgSize)
            tempLabel:setPosition(cc.p(20, chatBgSize.height / 2))

            chatBgSprite:runAction(cc.Sequence:create(
                cc.FadeIn:create(0.25),
                cc.DelayTime:create(5),
                cc.CallFunc:create(function ( ... )
                    chatBgSprite:removeFromParent()
                    table.remove(chatInfoList, 1)
                    if next(chatInfoList) then
                        curChat = createOneChatView()
                    end
                end)
            ))
            return chatBgSprite
        end

        Notification:registerAutoObserver(btnChat, function(node, info)
            if next(chatInfoList) then
                table.insert(chatInfoList, info)
            else
                table.insert(chatInfoList, info)
                curChat = createOneChatView()
            end
        end, {GodDomainHelper.Events.eGodDomainPlayerChatInfo})
    end

    btnChat:setClickAction(function ( ... )
        --  手动注销事件
        Notification:unregisterObserver(btnChat, GodDomainHelper.Events.eGodDomainPlayerChatInfo)

        if not tolua.isnull(curChat) then
            curChat:stopAllActions()
            curChat:removeFromParent()

            chatInfoList = {}
        end

        local layer = require("GodDomain.GodDomainDlgChatLayer").new(function ( ... )
            createChatPopView()
        end)
        self:addPopLayer(layer)
    end)

    createChatPopView()

    -- 显示资源信息
    self.ourResLabel     = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.8), "",  22, ColorList.ccGreen)
    self.otherResLabel   = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.54), "", 22, ColorList.ccRed)
    self.remainTimeLabel = addLabel(topBgSprite, cc.p(0.5, 0.5), cc.p(topBgSize.width * 0.5, topBgSize.height * 0.28), "", 22, ColorList.ccWhite)

    local needScore = GoddomainConfig.items[1].victoryNeedResource
    self.resetResLabel = function ()
        self.ourResLabel:setString(string.format(TR("我方据点: %d  资源: %d/%d"),   GodDomainHelper.teamResCount,  GodDomainHelper.teamResScore,  needScore))
        self.otherResLabel:setString(string.format(TR("敌方据点: %d  资源: %d/%d"), GodDomainHelper.enemyResCount, GodDomainHelper.enemyResScore, needScore))
    end
    self.resetResLabel()

    -- 显示倒计时
    local secRemain = GodDomainHelper.remainTime
    schedule(self.remainTimeLabel, function ( ... )
        secRemain = secRemain - 1
        if (secRemain <= 0) then
            self.remainTimeLabel:stopAllActions()
            return
        end
        self.remainTimeLabel:setString(string.format(TR("结束倒计时: %02d:%02d"), secRemain / 60, secRemain % 60))

        -- 刷新拥有的据点和资源数量
        self.resetResLabel()
    end, 1)
end

-- 注册通知事件
function GodDomainMapScene:registerEvents(  )
    -- 某个玩家的位置发生变化
    Notification:registerAutoObserver(self.bgSprite, function (node, info)
        self:moveAerocraft()
    end, {GodDomainHelper.Events.eGodDomainPosTargetChanged})

    -- 有玩家进入或离开资源点
    Notification:registerAutoObserver(self.bgSprite, function (node, info)
        if not next(self.aerocraftNodeList) or not next(self.footholdNodeList) then
            self:loadMap()
            self:refreshAllSkillView()
            return
        end
        -- 进入或者离开据点
        self:leaveOrEnterFoothold()
    end, {GodDomainHelper.Events.eGodDomainEnterOrQuiteRes})

    -- 战场上占领资源变化
    Notification:registerAutoObserver(self.bgSprite, function (node, info)
        for _,v in pairs(GodDomainHelper.allResList) do
            local fhItem = self.footholdNodeList[v.Id]
            if (fhItem ~= nil) then
                fhItem:resetStatus(v.occupyState)
            end
        end
    end, {GodDomainHelper.Events.eGodDomainResCountChanged})

    -- 比赛结束
    Notification:registerAutoObserver(self.bgSprite, function(node, info)
        local layer = require("GodDomain.GodDomainEndPopLayer").new({
                pageInfo = info
            })
        self:addPopLayer(layer)
        
        self.resetResLabel()
        self.remainTimeLabel:setString(TR("本场比赛已结束"))
    end, {GodDomainHelper.Events.eGodDomainFightResult})

    -- 复活页面
    Notification:registerAutoObserver(self.bgSprite, function ( node, info )
        if info.attackPlayerId == NetworkResData:getPlayerInfo().PlayerId then
            -- 如果自己是进攻者,返回
            return
        end
        self:checkRebirth()
    end, {GodDomainHelper.Events.eGodDomainFightOver})

    -- 有玩家使用了技能
    Notification:registerAutoObserver(self.bgSprite, function ( node, info )
        local tempItem = self.aerocraftNodeList[info.playerInfo.PlayerId]
        if not tempItem then
            return
        end

        if info.updater:getBuffStatus() == GodDomainHelper.BuffStatus.eInUse then
            tempItem:refreshSpeed()
            tempItem:useActiveSkill(info.buffInfo.SkillId)
        end

        info.updater:setRefreshCallBack(function ( updater, playerInfo )
            if tolua.isnull(self) then
                updater:setRefreshCallBack(nil)
                return
            end

            local tempItem = self.aerocraftNodeList[playerInfo.PlayerId]
            tempItem:refreshSpeed()
            tempItem:useActiveSkillEnd(info.buffInfo.SkillId)
        end)

        if info.isSelfUse == true then
            -- 需要更新下剩余时间和冷却cd
            self:refreshSkillInfo(info.buffInfo.SkillId, info.updater)
        end
    end, GodDomainHelper.Events.eGodDomainUseSkill)
    
end

-- 推送消息过来了，创建地图内的元素
function GodDomainMapScene:loadMap( ... )
    self:refreshFoothold()
    self:refreshAerocraft()
    self:createPlayerPreView()
    self:createActiveSkill()

    -- 调用一次移动接口
    self:moveAerocraft()
end

-- 检查是否是处于需要复活的状态
function GodDomainMapScene:checkRebirth(  )
    if GodDomainHelper.rebirthTime and GodDomainHelper.rebirthTime > 0 then
        local layer = require("GodDomain.GodDomainRebirthPopLayer").new()
        self:addPopLayer(layer)

        schedule(layer, function ( ... )
            if GodDomainHelper.rebirthTime <= 0 then
                layer:stopAllActions()
                layer:removeFromParent()

                self:moveAerocraft()
                self:leaveOrEnterFoothold()
            end
        end, 0)
    end
end

-- 两边显示玩家的信息,等级,名字,战力
function GodDomainMapScene:createPlayerPreView( ... )
    local cellSize = cc.size(180, 60)
    local teamMembersCount = table.maxn(GodDomainHelper.playerList) / 2

    local friendBgSprite = ui.newSprite("syzb_50.png")
    local tempSize = friendBgSprite:getContentSize()
    friendBgSprite:setScale(Adapter.MinScale)
    friendBgSprite:setPosition(cc.p(Adapter.MinScale * tempSize.width / 2, Adapter.MinScale * tempSize.height / 2))
    self:addChild(friendBgSprite)

    -- 己方队员的信息
    for i = 1, teamMembersCount do
        local tempData = GodDomainHelper.playerList[i]
        if tempData then
            local layout = ccui.Layout:create()
            layout:setContentSize(cellSize)

            -- 添加编号的显示
            local indexBgSprite = ui.newSprite("syzb_49.png")
            indexBgSprite:setPosition(cc.p(15, cellSize.height / 2))
            layout:addChild(indexBgSprite)

            local labelColor = (tempData.TeamName == GodDomainHelper.myTeamName and ColorList.blue or ColorList.red)
            -- 编号
            addLabel(indexBgSprite, cc.p(0.5, 0.5), cc.p(13, 13), labelColor .. tostring(tempData.Index),  24)
            addLabel(layout, cc.p(0, 0.5), cc.p(30, 42), string.format("%d%s%s", tempData.PlayerLevel, labelColor, tempData.PlayerName or tempData.Name), 18)
            addLabel(layout, cc.p(0, 0.5), cc.p(30, 18), string.format(TR("战力:%s%s"), ColorList.gold, NumberToBigUnit(tempData.Fap)), 18)

            local x, y = 0, tempSize.height - i * cellSize.height - 11
            layout:setPosition(cc.p(x, y))
            friendBgSprite:addChild(layout)
        end
    end

    local enemyBgSprite = ui.newSprite("syzb_50.png")
    enemyBgSprite:setPosition(cc.p(display.width - Adapter.MinScale * tempSize.width / 2, Adapter.MinScale * tempSize.height / 2))
    enemyBgSprite:setScale(Adapter.MinScale)
    enemyBgSprite:setFlippedX(true)
    self:addChild(enemyBgSprite)

    -- 敌方的队员信息
    for i = teamMembersCount + 1, teamMembersCount * 2 do
        local tempData = GodDomainHelper.playerList[i]
        if tempData then
            local layout = ccui.Layout:create()
            layout:setContentSize(cellSize)

            -- 添加编号的显示
            local indexBgSprite = ui.newSprite("syzb_49.png")
            indexBgSprite:setPosition(cc.p(15, cellSize.height / 2))
            layout:addChild(indexBgSprite)

            local labelColor = (tempData.TeamName == GodDomainHelper.myTeamName and ColorList.blue or ColorList.red)
            -- 编号
    
            addLabel(indexBgSprite, cc.p(0.5, 0.5), cc.p(13, 13), labelColor .. tostring(tempData.Index),  24)
            addLabel(layout, cc.p(0, 0.5), cc.p(30, 42), string.format("%d%s%s", tempData.PlayerLevel, labelColor, tempData.PlayerName or tempData.Name), 17)
            addLabel(layout, cc.p(0, 0.5), cc.p(30, 18), string.format(TR("战力:%s%s"), ColorList.gold, NumberToBigUnit(tempData.Fap)), 17)

            local x, y = 0, tempSize.height - (i - teamMembersCount) * cellSize.height - 11
            layout:setPosition(cc.p(x, y))
            enemyBgSprite:addChild(layout)
        end
    end

    -- 初始状态为展开
    local function createHideOrShow( parent )
        local x, y = parent:getPosition()
        local size = parent:getContentSize()

        local tempBtn = ui.newButton({
            normalImage = "lt_9.png",
            scale       = 0.8,
            clickAction = function ( pSender )
                local centralPoint = cc.p(x > display.cx and display.width or 0, 0)
                local tag = pSender:getTag()
                if tag == 1 then
                    local endPoint = cc.p(0, 0)
                    if x < display.cx then
                        endPoint = cc.pSub(centralPoint, cc.pMul(cc.p(size.width / 2, size.height / 2), Adapter.MinScale))
                    else
                        endPoint = cc.pAdd(centralPoint, cc.pMul(cc.p(size.width / 2, -size.height / 2), Adapter.MinScale))
                    end

                    pSender:setTouchEnabled(false)
                    parent:runAction(cc.Sequence:create(cc.MoveTo:create(0.25, endPoint),cc.CallFunc:create(function ( ... )
                        pSender:setScale(1.2)
                        pSender:setTouchEnabled(true)
                        pSender:setRotation3D(cc.vec3(180, x > display.cx and 0 or 180, 0))
                    end)))
                    pSender:setTag(0)
                else
                    local endPoint = cc.p(0, 0)
                    if x < display.cx then
                        endPoint = cc.pAdd(centralPoint, cc.pMul(cc.p(size.width / 2, size.height / 2), Adapter.MinScale))
                    else
                        endPoint = cc.pSub(centralPoint, cc.pMul(cc.p(size.width / 2, -size.height / 2), Adapter.MinScale))
                    end

                    pSender:setTouchEnabled(false)
                    parent:runAction(cc.Sequence:create(cc.MoveTo:create(0.25, endPoint),cc.CallFunc:create(function ( ... )
                        pSender:setScale(0.8)
                        pSender:setTouchEnabled(true)
                        pSender:setRotation3D(cc.vec3(0, x > display.cx and 180 or 0, 0))
                    end)))
                    pSender:setTag(1)
                end
            end
        })
        tempBtn:setTag(1)
        tempBtn:setPosition(cc.p(x < display.cx and size.width + 10 or -10, size.height + 10))

        if x > display.cx then
            tempBtn:setRotation3D(cc.vec3(0, 180, 0))
        end
        parent:addChild(tempBtn)
    end

    createHideOrShow(friendBgSprite)
    createHideOrShow(enemyBgSprite)
end

-- 创建玩家的主动技能使用
function GodDomainMapScene:createActiveSkill( ... )
    self.mActiveSkillNode = {}

    local skills = GodDomainHelper:getActiveSkills()
    for i, v in ipairs(skills) do
        local tempCard = require("Common.CardNode").new({
            isTouchEnabled = true,
        })

        tempCard:setScale(1 * Adapter.MinScale)
        tempCard:setCardData({
            resourceTypeSub = ResourcetypeSub.eChip,
            modelId         = GoddomainChipbuffModel.items[v.SkillId].ID,
            cardShowAttrs   = {},
        })

        tempCard:setPosition(cc.p(display.cx + (i - 1) * 120, 60 * Adapter.MinScale * Adapter.MinScale))    
        self:addChild(tempCard)

        local tempSize = tempCard:getContentSize()
        local tempScale = tempCard:getScale()

        tempCard.validTimeLabel = ui.newLabel({
            text        = "",
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 22 / tempScale,
            color       = ColorList.ccGreen,
        })
        tempCard.validTimeLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height + 10))
        tempCard:addChild(tempCard.validTimeLabel)
    
        tempCard.cdTimeLabel = ui.newLabel({
            text        = "",
            font        = _FONT_PANGWA,
            color       = ColorList.ccRed,
            needOutLine = true,
            size        = 22  / tempScale,
        })
        tempCard.cdTimeLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height / 2))
        tempCard:addChild(tempCard.cdTimeLabel)

        tempCard:setClickCallback(function ( ... )
            GodDomainHelper:useSkill(v.SkillId, function ( ... )
                
            end)
        end)

        self.mActiveSkillNode[v.SkillId] = tempCard
    end
end

-- 创建冷却时间和效果持续时间的显示
function GodDomainMapScene:refreshSkillInfo( skillId, skillUpdater )
    local tempCard = self.mActiveSkillNode[skillId]
    if tolua.isnull(tempCard) then
        return
    end
    tempCard:setGray(true)
    tempCard.validTimeLabel:setVisible(true)
    tempCard.cdTimeLabel:setVisible(true)

    skillUpdater:setUpdaterCallBack(function ( updater, skillInfo )
        if tolua.isnull(self) then
            updater:setUpdaterCallBack(nil)
            return
        end

        local buffStatus = updater:getBuffStatus()
        if buffStatus == GodDomainHelper.BuffStatus.eInUse then
            tempCard.validTimeLabel:setString(string.format(TR("剩余:%d秒"), skillInfo.ValidTime))
            tempCard.cdTimeLabel:setString(string.format(TR("冷却:%d秒"), skillInfo.CdTime))
        elseif buffStatus == GodDomainHelper.BuffStatus.eInCD then
            tempCard.validTimeLabel:setVisible(false)
            tempCard.cdTimeLabel:setString(string.format(TR("冷却:%d秒"), skillInfo.CdTime))
        elseif buffStatus == GodDomainHelper.BuffStatus.eReady then
            tempCard.validTimeLabel:setVisible(false)
            tempCard.cdTimeLabel:setVisible(false)
            tempCard.validTimeLabel:setString("")
            tempCard.cdTimeLabel:setString("")
            tempCard:setGray(false)
        end
    end)
end

-- 添加所有玩家的主被动技能显示，如果技能正在释放或者cd 中的时候
function GodDomainMapScene:refreshAllSkillView(  )
    --  暂停之前所有技能的更新
    GodDomainHelper:stopAllSkillUpdate()

    for _, v in pairs(GodDomainHelper.playerList) do
        local tempItem = self.aerocraftNodeList[v.PlayerId]
        if not tempItem then
            return
        end

        -- 被动技能显示
        for _, skillId in ipairs(v.ReceivePassiveSkills) do
            tempItem:addPassSkillEffect(skillId)
        end

        -- 主动技能
        GodDomainHelper:startActiveSkillsInUse(v)
    end
end

-- 刷新据点
function GodDomainMapScene:refreshFoothold()
    -- 清空之前的据点
    for _,v in pairs(self.footholdNodeList) do
        if (v.pointNode ~= nil) then
            v.pointNode:removeFromParent()
            v.pointNode = nil
        end
    end
    self.footholdNodeList = {}

    -- 据点按钮事件
    local function footholdClickAction(fhId)
        if (fhId == nil) then
            return
        end

        -- 读取据点信息
        local fhItem = self.footholdNodeList[fhId]
        if (fhItem == nil) or (fhItem.pointNode == nil) then
            return
        end

        -- 重生点忽略点击操作
        if (not fhItem.nodeCanOccupy) then
            return
        end

        -- 读取玩家的法宝信息
        local myAerocraft = self:getMyAerocraft()
        if (myAerocraft == nil) then
            return
        end

        -- 找到自己所在的位置
        local myCurPos, myDstPos = nil, nil
        for _,v in pairs(GodDomainHelper.playerList) do
            if (v.PlayerId == NetworkResData:getPlayerInfo().PlayerId) then
                myCurPos = convertServerPos(v.CurPos)
                myDstPos = convertServerPos(v.TargetPos)
                break
            end
        end

        if (myCurPos == nil) then
            return
        end

        -- 如果当前位置和据点位置相同
        if (myCurPos.x == fhItem.nodePos.x) and (myCurPos.y == fhItem.nodePos.y) then
            GodDomainHelper:enterPoint(fhId, nil)
        else
            -- 判断目标位置是否就是当前据点，防止重复点击
            if (myDstPos.x ~= fhItem.nodePos.x) or (myDstPos.y ~= fhItem.nodePos.y) then
                myAerocraft:leaveFoothold()
                GodDomainHelper:playerMove(fhId, nil)
            end
        end
    end

    -- 重新创建所有据点
    for _,v in pairs(GodDomainHelper.allResList) do
        if (v.Id ~= nil) and (self.footholdNodeList[v.Id] == nil) then
            local tmpNode = self:createOneFoothold(v, GodDomainHelper:convertPosArray(cc.p(v.X, v.Y)), function ()
                    footholdClickAction(v.Id)
                end)
            self.footholdNodeList[v.Id] = tmpNode
        end
    end
end

-- 调用飞行器的移动接口
function GodDomainMapScene:moveAerocraft( ... )
    for _,v in pairs(GodDomainHelper.playerList) do
        local nodeItem = self.aerocraftNodeList[v.PlayerId]
        if (nodeItem ~= nil) then
            nodeItem:resetDestPos(convertServerPos(v.CurPos), convertServerPos(v.TargetPos))
        end
    end
end

-- 飞行器离开后者进入据点
function GodDomainMapScene:leaveOrEnterFoothold( ... )
    for _,v in pairs(GodDomainHelper.playerList) do
        local nodeItem = self.aerocraftNodeList[v.PlayerId]
        if (nodeItem ~= nil) then
            if (v.Status == 1) then
                if nodeItem:enterOneFoothold() then
                    break
                end
            else
                nodeItem:leaveFoothold()
            end
        end
    end
end

-- 刷新飞行器
function GodDomainMapScene:refreshAerocraft()
    -- 清空之前的飞行器
    for _,v in pairs(self.aerocraftNodeList) do
        if (v.aeroNode ~= nil) then
            v.aeroNode:removeFromParent()
            v.aeroNode = nil
        end
    end
    self.aerocraftNodeList = {}

    -- 飞行器点击事件
    local function aerocraftClickAction(acId)
        if (acId == nil) then
            return
        end

        -- 读取飞行器信息
        local acItem = self.aerocraftNodeList[acId]
        if (acItem == nil) or (acItem.aeroNode == nil) then
            return
        end

        -- 在飞行器的边缘显示出“查看”按钮，同时显示出运动轨迹线
        acItem:showPathline(not acItem.isPathline)
    end

    -- 重新创建所有飞行器
    for _, v in pairs(GodDomainHelper.playerList) do
        local tmpNode = self:createOneAerocraft(v, convertServerPos(v.CurPos), function ()
                aerocraftClickAction(v.PlayerId)
            end)

        self.aerocraftNodeList[v.PlayerId] = tmpNode
    end
end

-- 辅助函数：创建一个据点
function GodDomainMapScene:createOneFoothold(item, pos, clickCallback)
    local tempItem = {
        nodeId        = item.Id, 
        nodePos       = pos, 
        nodeCanOccupy = item.isCanOccupy
    }

    -- 创建据点的显示
    local btnFoothold = ui.newButton({
        normalImage = string.format("%s.png", item.pic),
        position    = pos,
        clickAction = clickCallback,
    })
    btnFoothold:setEnabled(item.isCanOccupy)
    btnFoothold:setScale(1.4)
    btnFoothold:setBright(true)
    self.bgSprite:addChild(btnFoothold, 0)

    -- 保存据点的节点
    tempItem.pointNode = btnFoothold

    -- 对外接口：修改状态
    tempItem.resetStatus = function(target, newStatus)
        if (not item.isCanOccupy) then
            return
        end
        if (target.status ~= nil) and (target.status == newStatus) then
            return
        end

        -- 删除之前的状态动画
        if (target.stateEffect ~= nil) then
            target.stateEffect:removeFromParent()
            target.stateEffect = nil
        end

        -- 重建状态动画
        local strEffect, strAnimation = "effect_ui_shenyuzhengbachuansong", "texiaolan"
        if (newStatus == GodDomainHelper.enumFootholdStatus.teamEnd) then           -- 已被我方占领
            strEffect, strAnimation = "effect_ui_shenyuzhengbachuansong_1", "texiaolv"
        elseif (newStatus == GodDomainHelper.enumFootholdStatus.teamIng) then       -- 我方正在占领
            strEffect, strAnimation = "effect_ui_shenyuzhengbachuansong", "texiaolv"
        elseif (newStatus == GodDomainHelper.enumFootholdStatus.enemyEnd) then      -- 已被敌人占领
            strEffect, strAnimation = "effect_ui_shenyuzhengbachuansong_1", "texiaohong"
        elseif (newStatus == GodDomainHelper.enumFootholdStatus.enemyIng) then      -- 敌人正在占领
            strEffect, strAnimation = "effect_ui_shenyuzhengbachuansong", "texiaohong"
        end

        target.stateEffect = ui.newEffect({
            parent          = target.pointNode:getExtendNode2(),
            effectName      = strEffect,
            animation       = strAnimation,
            loop            = true,
            endRelease      = false,
            position        = cc.p(0, 0),
        })
        target.status = newStatus
    end
    tempItem:resetStatus((item.occupyState or GodDomainHelper.enumFootholdStatus.clear))

    return tempItem
end

-- 辅助函数：创建一个飞行器
function GodDomainMapScene:createOneAerocraft(item, pos, clickCallback)
    -- 读取飞行器信息
    local baseInfo = GoddomainMountModel.items[item.MountModelId]
    if (baseInfo == nil) then
        return
    end

    -- 创建飞行器
    local tempItem = {
        ModelId     = item.MountModelId, 
        Guid        = item.PlayerId, 
        Name        = item.PlayerName, 
        Type        = item.PlayerType, 
        Level       = item.MountModelLevel,
        IsEnemy     = item.PlayerType == GodDomainHelper.enumAerocraftType.enemy,
    }

    -- 创建飞行器父节点
    local nodeSize = cc.size(100, 100)
    local planeNode = ccui.Widget:create()
    planeNode:setContentSize(nodeSize)
    planeNode:setTouchEnabled(true)
    planeNode:setAnchorPoint(cc.p(0.5, 0.5))
    planeNode:addTouchEventListener(function ( pSender, eventType )
        if eventType == ccui.TouchEventType.ended then
           local _ = clickCallback and clickCallback() 
        end
    end)
    self.bgSprite:addChild(planeNode, 2)

    local isNeedHide = (item.Status == 1)
    planeNode:setVisible((not isNeedHide))

    --  根据等级来设置缩放
    local tempScale = ConfigFunc:getGodDomainMountScale(item.MountModelLevel)
    --  创建飞行器
    local planeSkeleton = ui.newEffect({
        effectName      = baseInfo.pic,
        scale           = tempScale,
        loop            = true,
        endRelease      = false,
    })
    planeSkeleton:setPosition(cc.p(nodeSize.width * 0.5, nodeSize.height * 0.5))
    planeNode:addChild(planeSkeleton)
    ui.drawRect(planeSkeleton)

    -- 敌方的需要左右翻转
    if tempItem.IsEnemy == true then
        planeNode:setRotation3D(cc.vec3(0, 180, 0))
    end

    local dirImage, indexImage = "syzb_29.png", "syzb_49.png"
    if tempItem.IsEnemy == true then
        dirImage = "syzb_28.png"
    end

    -- 添加编号的显示
    local indexBgSprite = ui.newSprite(indexImage)
    indexBgSprite:setPosition(cc.p(nodeSize.width * 1.3, nodeSize.height / 2))
    planeNode:addChild(indexBgSprite, 2)

    local indexLabel = ui.newLabel({
        text        = tostring(item.Index),
        color       = (tempItem.IsEnemy == true and ColorList.ccRed or ColorList.ccBlue),
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    indexLabel:setPosition(cc.p(13, 13))
    indexBgSprite:addChild(indexLabel)

    if tempItem.IsEnemy == true then
        indexBgSprite:setRotation3D(cc.vec3(0, 180, 0))
    end

    -- 添加朝向
    local dirSprite = ui.newSprite(dirImage)
    dirSprite:setAnchorPoint(cc.p(0, 0.5))
    dirSprite:setPosition(cc.p(nodeSize.width, nodeSize.height * 0.5))
    planeNode:addChild(dirSprite)

    -- 添加被动技能显示
    local skillNodeList = {}
    local skillsCount = #item.ReceivePassiveSkills
    local centerPoint = cc.p(50, 100)
    local center = (skillsCount + 1) / 2
    
    for i, v in ipairs(item.ReceivePassiveSkills or {}) do
        local tempCard = require("Common.CardNode").new({
                isTouchEnabled = true,
            })
        tempCard:setScale(0.5)
        tempCard:setCardData({
            resourceTypeSub = ResourcetypeSub.eChip,
            modelId         = GoddomainChipbuffModel.items[v].ID,
            cardShowAttrs   = {},
        })

        local tempSize = tempCard:getContentSize()
        local tempPoint = cc.p(centerPoint.x + (i - center) * tempSize.width * 0.5, centerPoint.y)
        tempCard:setPosition(tempPoint)
        planeNode:addChild(tempCard)

        skillNodeList[v] = tempCard
    end

    tempItem.aeroNode     = planeNode        -- 飞行器父节点
    tempItem.skeletonNode = planeSkeleton    -- 飞行器骨骼
    tempItem.indexNode    = indexBgSprite    -- 编号
    tempItem.skillNodeList = skillNodeList   -- 飞行器技能节点
    tempItem.destPos      = nil              -- 飞行的目标位置
    tempItem.lineNodes    = {}               -- 轨迹线节点列表
    tempItem.isPathline   = false            -- 是否显示轨迹线：默认不显示
    tempItem.skillEffects = {}               -- 技能特效的缓存

    local function setRotate3D( node, rotate )
        if not node then return end
        if (-270 < rotate and rotate < -90) or (90 < rotate and rotate < 270) then
            node:setRotation3D(cc.vec3(180, 0, 0))
        else
            node:setRotation3D(cc.vec3(0, 0, 0))
        end
    end

    -- 初始化旋转角度
    local tmpCurPos, tmpDstPos = convertServerPos(item.CurPos), convertServerPos(item.TargetPos)
    if (tmpCurPos.x ~= tmpDstPos.x) or (tmpCurPos.y ~= tmpDstPos.y) then
        local tmpRotate = getRotationStepLists(tmpCurPos, tmpDstPos)
        if tempItem.IsEnemy == true then
            tmpRotate = tmpRotate - 180
        end
        planeNode:setRotation(tmpRotate)

        -- 设置下飞行器的翻转
        setRotate3D(planeSkeleton, tmpRotate)
        indexBgSprite:runAction(cc.RotateTo:create(0.5, (tempItem.IsEnemy == true) and tmpRotate or -1 * tmpRotate))
    end

    -- 对外接口：是否自己的飞行器
    tempItem.isMyself = function(target)
        return (target.Guid == NetworkResData:getPlayerInfo().PlayerId)
    end

    -- 对外接口: 停止之前的移动动画和轨迹线
    tempItem.stopMove = function ( target )
        if (target.moveAction ~= nil) then
            target.aeroNode:stopAction(target.moveAction)
            target.moveAction = nil
        end
        for _,v in pairs(target.lineNodes or {}) do
            if (v.node ~= nil) then
                v.node:removeFromParent()
                v.node = nil
            end
        end
        target.lineNodes = {}
    end

    -- 对外接口: 飞行器开始移动
    tempItem.startMove = function ( target, newCurPos, newDestPos )
        -- 读取轨迹线用到的图片
        local pathlineDotImg = "syzb_43.png"
        if target.isMyself(target) == true then
            pathlineDotImg = "syzb_41.png"
        elseif target.IsEnemy == true then
            pathlineDotImg = "syzb_42.png"
        end

        -- 计算两点之间的动画节点
        local curPos, endPos = newCurPos, newDestPos
        local newRotate, nodePosList = getRotationStepLists(curPos, endPos)
        local distance = math.sqrt(math.pow(endPos.x - curPos.x, 2) + math.pow(endPos.y - curPos.y, 2))
        local time = (distance / GodDomainHelper:getMountSpeed(target.Guid)) / table.maxn(nodePosList)

        -- 如果是敌方，旋转角度需要重新设置下
        if target.IsEnemy == true then
            newRotate = newRotate - 180
        end

        -- 设置下飞行器的翻转
        if target.skeletonNode then
            setRotate3D(target.skeletonNode, newRotate)
        end

        -- 生成飞行动画
        local array, spwanList = {}, {}
        for _,v in ipairs(nodePosList) do
            -- 创建节点
            local nodeSprite = ui.newSprite(pathlineDotImg)
            nodeSprite:setPosition(v)
            nodeSprite:setVisible(target.isPathline)
            self.bgSprite:addChild(nodeSprite, 1)
            table.insert(target.lineNodes, {node = nodeSprite})
        end

        for i,v in ipairs(nodePosList) do
            -- 生成动画
            table.insert(array, cc.MoveTo:create(time, v))
            table.insert(array, cc.CallFunc:create(function ()
                target.lineNodes[i].node:removeFromParent()
                target.lineNodes[i].node = nil
            end))
        end

        -- 移动和旋转同时进行
        table.insert(spwanList, cc.RotateTo:create(0.5, newRotate))
        table.insert(spwanList, cc.Sequence:create(array))
        target.moveAction = cc.Spawn:create(spwanList)
        target.aeroNode:runAction(target.moveAction)

        return newRotate
    end

    -- 对外接口: 飞行到某个坐标
    tempItem.resetDestPos = function(target, newCurPos, newDestPos)
        -- 判断是否重复
        if (target.destPos ~= nil) and (target.destPos.x == newDestPos.x) and (target.destPos.y == newDestPos.y) then
            -- 判断坐标是否正确
            return
        end

        -- 保存飞行器的目标位置
        target.aeroNode:setPosition(newCurPos)
        target.destPos = newDestPos

        -- 停止飞行器的运动
        target.stopMove(target)

        -- 判断起点和终点位置是否相同
        if (newCurPos.x == newDestPos.x) and (newCurPos.y == newDestPos.y) then
            return
        end

        -- 开始移动飞行器
        local newRotate = target.startMove(target, newCurPos, newDestPos)
        -- 如果是自己，则自动显示出轨迹线
        if (target:isMyself() == true) then
            target:showPathline(true)
        end

        -- 重新设置查看按钮的旋转角度
        if not tolua.isnull(target.lookButton) then
            target.lookButton:runAction(cc.RotateTo:create(0.5, (target.IsEnemy == true) and newRotate or -1 * newRotate))
        end
        target.indexNode:runAction(cc.RotateTo:create(0.5, (target.IsEnemy == true) and newRotate or -1 * newRotate))
    end

    -- 对外接口: 飞行器的速度发生了变化,需要重新执行动作
    tempItem.refreshSpeed = function ( target, newCurPos, newDestPos )
        -- 停止飞行器的运动
        target.stopMove(target)

        local x, y = target.aeroNode:getPosition()
        if x == target.destPos.x and y == target.destPos.y then
            return
        end
        target.startMove(target, cc.p(x, y), target.destPos)
    end

    -- 对外接口: 进入某个据点
    tempItem.enterOneFoothold = function(target)
        -- 隐藏飞行器
        if target.aeroNode:isVisible() == false then
            return
        end

        target.aeroNode:setVisible(false)

        -- 如果是玩家自己，则切换到占领界面
        if (target:isMyself() == true) then
            local layer = require("GodDomain.GodDomainStrongholdLayer").new()
            self:addPopLayer(layer)
            return true
        end
    end

    -- 对外接口：退出当前据点
    tempItem.leaveFoothold = function(target)
        target.aeroNode:setVisible(true)
    end

    -- 对外接口：显示/隐藏轨迹线
    tempItem.showPathline = function(target, visible)
        if (target.lookButton == nil) then
            local nodeSize = target.aeroNode:getContentSize()
            target.lookButton = addButton(target.aeroNode, cc.p(0.5, 0.5), 
                cc.p(nodeSize.width * 0.2, nodeSize.height * 0.2), "syzb_23.png", function()

                    local layer = require("GodDomain.GodDomainDlgLookLayer").new({AeroInfo = target})
                    self:addPopLayer(layer)

                    -- 查看之后自动隐藏
                    target:showPathline((not visible))
                end)
            target.lookButton:setScale(0.7)
            target.lookButton:setLocalZOrder(2)
            target.lookButton:setVisible(visible)

            if target.IsEnemy == true then
                target.lookButton:setRotation3D(cc.vec3(0, 180, 0))

                local aeroRotate = target.aeroNode:getRotation()
                target.lookButton:runAction(cc.RotateTo:create(0.5, (target.IsEnemy == true) and aeroRotate or -1 * aeroRotate))
            end
        end

        if (target.isPathline == visible) then
            return
        end

        -- 自己的轨迹线一直显示
        local isVisible = visible
        if (target:isMyself() == true) then
            isVisible = true
        end

        -- 隐藏/显示所有轨迹点
        for _,v in pairs(target.lineNodes or {}) do
            if (v.node ~= nil) then
                v.node:setVisible(isVisible)
            end
        end

        target.lookButton:setVisible(visible)
        target.isPathline = visible
    end

    -- 对外接口: 重新设置飞行器技能的显示
    tempItem.reSetSkillNode = function ( target, skills )
        for _, v in pairs(target.skillNodeList) do
            v:setVisible(false)
        end

        for i, v in ipairs(skills) do
            if not target.skillNodeList[v] then
                local tempCard = require("Common.CardNode").new({
                        isTouchEnabled = true,
                    })
                tempCard:setVisible(false)
                tempCard:setScale(0.5)
                tempCard:setCardData({
                    resourceTypeSub = ResourcetypeSub.eChip,
                    modelId         = GoddomainChipbuffModel.items[v].ID,
                    cardShowAttrs   = {},
                })
                target.skillNodeList[v] = tempCard
            end
            
            local tempSize = target.skillNodeList[v]:getContentSize()
            local tempPoint = cc.p(centerPoint.x + (i - center) * tempSize.width * 0.5, centerPoint.y)
            target.skillNodeList[v]:setPosition(tempPoint)
            target.skillNodeList[v]:setVisible(true)
            target:addChild(target.skillNodeList[v])
        end
    end

    -- 内部调用,根据buff 的类型获取对应的特效名字
    tempItem.getEffectAnimation = function ( stoneType )
        local animation = {
            [2] = "jieshouzhufu",
            [3] = "jiasu",
        }
        return animation[stoneType]
    end

    -- 对外借口: 添加被动buff的特效
    tempItem.addPassSkillEffect = function ( target, skillId )
        local chipModeId = GoddomainChipbuffModel.items[skillId].ID
        local chipType = GoddomainChipModel.items[chipModeId].stoneType
        local animationName = target.getEffectAnimation(chipType)
        if animationName and tolua.isnull(target.skillEffects[skillId]) then
            local tempEffect = ui.newEffect({
                parent          = target.aeroNode,
                effectName      = "effect_ui_zhengbabuff",
                animation       = animationName,
                loop            = true,
                position        = cc.p(nodeSize.width / 2, nodeSize.height / 2),
            })
            target.skillEffects[skillId] = tempEffect
        end
    end

    -- 对外接口: 释放主动技能添加特效
    tempItem.useActiveSkill = function ( target, skillId )
        ui.newEffect({
            parent          = target.aeroNode,
            effectName      = "effect_ui_zhengbabuff",
            animation       = "shifang",
            loop            = false,
            endRelease      = true,
            position        = cc.p(nodeSize.width / 2, nodeSize.height / 2),
            completeListener = function ( ... )
                local chipModeId = GoddomainChipbuffModel.items[skillId].ID
                local chipType = GoddomainChipModel.items[chipModeId].stoneType

                local animationName = target.getEffectAnimation(chipType)
                if animationName and not target.skillEffects[skillId] then
                    local tempEffect = ui.newEffect({
                        parent          = target.aeroNode,
                        effectName      = "effect_ui_zhengbabuff",
                        animation       = animationName,
                        loop            = true,
                        position        = cc.p(nodeSize.width / 2, nodeSize.height / 2),
                    })
                    tempEffect:setRotation(-90)
                    target.skillEffects[skillId] = tempEffect
                end
            end
        })
    end

    -- 对外接口: 技能使用完毕
    tempItem.useActiveSkillEnd = function ( target, skillId )
        if not tolua.isnull(target.skillEffects[skillId]) then
            target.skillEffects[skillId]:removeFromParent()
            target.skillEffects[skillId] = nil
        end
    end

    return tempItem
end

-- 获取玩家自己的飞行器信息
function GodDomainMapScene:getMyAerocraft()
    local retItem = nil
    for _,v in pairs(self.aerocraftNodeList) do
        if (v:isMyself() == true) then
            retItem = v
            break
        end
    end

    return retItem
end

-- 找到某人对应的飞行器
function GodDomainMapScene:getAerocraftById(playerId)
    local retItem = nil
    for _,v in pairs(self.aerocraftNodeList) do
        if (v.Guid == playerId) then
            retItem = v
            break
        end
    end

    return retItem
end

return GodDomainMapScene