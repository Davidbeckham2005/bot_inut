--[[
    文件名：InstanceNewMainScene
	描述：工会主界面
	创建人：黄涛（大）
	创建时间：2015.03.06
-- ]]


require("Data.Rule")
local BattleDataCache = require("Adventure.BattleDataCache")

local quickButton = {
    quickFight =1, -- 快速战斗
    quickZhen = 2  --快速镇守
}


local InstanceNewMainScene = class("InstanceNewMainScene", function()
    return ui.newScene("InstanceNewMainScene")
end)

function InstanceNewMainScene:ctor(pargrams)

    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({title = "", bgSprite = "gh_75.jpg", closeBtnImage = "c_15.png", useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        if pargrams and pargrams.onCloseCallback then
            pargrams.onCloseCallback()
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBgLayer)

    self.Bgsprite = self.mBgLayer:getBackgroundSprite()
    self.mBgSize = self.Bgsprite:getContentSize()

    self.mSelectId = pargrams and pargrams.selectId or 1

    --奖励节点
    self.mRewardNode = cc.Node:create()
    self.Bgsprite:addChild(self.mRewardNode, 1)
    --难度节点
    self.mNanduNode = cc.Node:create()
    self.Bgsprite:addChild(self.mNanduNode, 1)



    self:createUi()
    self:createRewardView()

    --请求副本状态数据
    self:requestInstanceInfor()
end
function InstanceNewMainScene:createUi()


    --奖励底图
    local rewardBgSprite1 = cc.Sprite:create("zdfb_5.png")
    rewardBgSprite1:setPosition(cc.p(self.mBgSize.width * 0.28, self.mBgSize.height * 0.5 - 180))
    self.mRewardNode:addChild(rewardBgSprite1)

    local rewardBgSprite2 = cc.Sprite:create("zdfb_5.png")
    rewardBgSprite2:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.5 - 180))
    self.mRewardNode:addChild(rewardBgSprite2)

    --标题底图

    local bgSprite = cc.Sprite:create("zdfb_1.png")
    bgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5 + 270))
    bgSprite:setScale(2)
    self.Bgsprite:addChild(bgSprite)

    --标题
    self.mTitle = ui.newLabel({
        text = TR("组队副本"),
        font = _FONT_PANGWA,
        size = 36,
    })
    self.mTitle:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5 + 270))
    self.mTitle:setColor(ColorList.ccGold)
    self.Bgsprite:addChild(self.mTitle)

    --建议战斗力地图
    local fapBgSprite = cc.Sprite:create("gh_77.png")
    fapBgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5 + 220))
    self.Bgsprite:addChild(fapBgSprite)

    --建议战斗力
    self.mSuggest = ui.newLabel({
        text = "12314",
        font = _FONT_PANGWA,
        size = 26,
    })
    self.mSuggest:setPosition(cc.p(fapBgSprite:getContentSize().width * 0.5, fapBgSprite:getContentSize().height * 0.5))
    self.mSuggest:setAnchorPoint(cc.p(0, 0.5))
    fapBgSprite:addChild(self.mSuggest)



    --按钮
    local button = {
        {
            --兑换
            normalImage   = "gh_74.png",
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                self:addChild(require("InstanceZones.InstanceExchangeLayer").new())
            end,
            position = cc.p(self.mBgSize.width * 0.5 + 200, self.mBgSize.height * 0.5 + 220),

        },
        {
            --快速开始
            normalImage   = "c_7.png",
            text = TR("快速匹配"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                if self.mHaveReard then
                    ui.showFlashView({parent = self, text = TR("请先领取奖励！")})
                    return
                end
                if self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needLV > NetworkResData:getPlayerInfo().Lv then
                    ui.showFlashView({parent = self, text = string.format(TR("挑战该节点需要%d级"), self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needLV)})
                    return
                end

                if not self.mSeverInstanceData[self.mSelectId] or not self.mSeverInstanceData[self.mSelectId][self.mSelectNandu] then
                    local needCrossId = self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needNodeModelID
                    local name = TeambattleNodeModel.items[tonumber(needCrossId)].name
                    local stringList = {
                        TR("普通"),
                        TR("困难"),
                        TR("噩梦"),
                        TR("地狱"),
                    }
                    if needCrossId and needCrossId ~= "" then
                        ui.showFlashView({parent = self, text = string.format(TR("需要通关%s的%s的难度才可挑战"),name,stringList[tonumber(needCrossId) % 10])})
                    end
                    return
                end

                if self.mQuickStatus == quickButton.quickFight then
                    self:requestFastFight(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].ID)
                else
                    local hodeTime = 0
                    for i, v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                        if v.TodayIsHolding  then
                            hodeTime = v.HoldEndTime
                            break
                        end
                    end

                    local serverTime = NetworkResData:getCurrentTime()
                    local h,m,s = getDateFromSeconds(hodeTime - serverTime , true)
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        title = TR("提示"),
                        leftBtnTitle = TR("取消"),
                        rightBtnTitle = TR("确定"),
--                        contentPos = cc.p(cc.p(230,300)),
                        content = string.format(TR("快速镇守可以直接获取镇守奖励，需要花费钻石%d，确定要快速镇守吗？？"), TeambattleConfig.items[1].holdTimeOver * (h + 1)),
                        rightBtnCallback =function(target)
                            target:removeFromParent()
                            self:requestZhenshou(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].ID)
                        end
                    })
                    self:addChild(messageBox, 100)
                end
            end,
            position = cc.p(self.mBgSize.width * 0.5 + 300, self.mBgSize.height * 0.5 - 300),
        },
        {
            --自由组队
            normalImage   = "c_7.png",
            text = TR("自由组队"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                if self.mHaveReard then
                    ui.showFlashView({parent = self, text = TR("请先领取奖励！")})
                    return
                end

                if self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needLV > NetworkResData:getPlayerInfo().Lv then
                    ui.showFlashView({parent = self, text = string.format(TR("挑战该节点需要%d级"), self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needLV)})
                    return
                end

                if not self.mSeverInstanceData[self.mSelectId] or not self.mSeverInstanceData[self.mSelectId][self.mSelectNandu] then
                    local needCrossId = self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].needNodeModelID
                    local name = TeambattleNodeModel.items[tonumber(needCrossId)].name
                    local stringList = {
                        TR("普通"),
                        TR("困难"),
                        TR("噩梦"),
                        TR("地狱"),
                    }
                    if needCrossId and needCrossId ~= "" then
                        ui.showFlashView({parent = self, text = string.format(TR("需要通关%s的%s的难度才可挑战"),name,stringList[tonumber(needCrossId) % 10])})
                    end

                    return
                end
                self:requestFreeFight(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].ID)
            end,
            position = cc.p(self.mBgSize.width * 0.5 + 50, self.mBgSize.height * 0.5 - 300),
        },
        {
            --规则
            normalImage= "zh_4.png",
            fontSize= 24,
            textColor = ColorList.ccBtnText,
            anchorPoint = cc.p(0.5, 0),
            clickAction= function()
                ui.showRole(RuleDescription.eTeam.desInfor)
            end,
            position = cc.p(self.mBgSize.width * 0.5 + 380, self.mBgSize.height * 0.5 + 220),

        }

    }

    table.foreach(button, function(i, var)
        local pButton = ui.newButton(var)
        if i == 2 then
            self.mRewardNode:addChild(pButton)
            self.mQuickButton = pButton
        elseif i == 3 then
            self.mFightButton = pButton
            self.mRewardNode:addChild(pButton)
        else
            self.Bgsprite:addChild(pButton)
        end
    end)

    --提示语
    self.mTishiLabel = ui.newLabel({
        text = TR("自由组队会获得额外的战力提升"),
        font = _FONT_PANGWA,
        size = 22,
        needOutLine = true
    })
    self.mTishiLabel:setPosition(cc.p(self.mBgSize.width * 0.3, self.mBgSize.height * 0.5 - 270))
    self.mRewardNode:addChild(self.mTishiLabel)

    --普通掉落文字
    self.mFirstReardLabel = ui.newLabel({
        text = TR("首通\n掉落"),
        font = _FONT_PANGWA,
        size = 24,
        needOutLine = true
    })
    self.mFirstReardLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mFirstReardLabel:setColor(ColorList.ccGold)
    self.mFirstReardLabel:setPosition(cc.p(self.mBgSize.width * 0.5 - 500, self.mBgSize.height * 0.5 - 180))
    self.mRewardNode:addChild(self.mFirstReardLabel)

    --通关掉落文字

    local crossLabel = ui.newLabel({
        text = TR("通关\n掉落"),
        font = _FONT_PANGWA,
        size = 24,
        needOutLine = true
    })
    crossLabel:setAnchorPoint(cc.p(0, 0.5))
    crossLabel:setColor(ColorList.ccGold)
    crossLabel:setPosition(cc.p(self.mBgSize.width * 0.5 + 20, self.mBgSize.height * 0.5 - 180))
    self.mRewardNode:addChild(crossLabel)

    self:createTouchEventLayer()


    self.mNanduList = {}

end



function InstanceNewMainScene:createTouchEventLayer()
    -- 添加触摸事件处理
    local touchLayer = cc.Layer:create()

    local prev = {x = 0, y = 0}
    local start = {x = 0, y = 0}

    --设置滑动操作
    local function onTouch(eventType, x, y)
        if not self._ellipseLayer then return end
        if eventType == "began" then
            prev.x = x prev.y = y
            start.x = x start.y = y
            return true
        elseif eventType == "moved" then
            local diffx = x - prev.x

            prev.x = x prev.y = y

            if diffx > 0 then self._ellipseLayer:setRadiansOffset(-10) end
            if diffx < 0 then self._ellipseLayer:setRadiansOffset(10) end

        elseif eventType == "ended" or eventType == "cancelled" then
            local diffx = x - start.x

            if diffx > 100 then self._ellipseLayer:moveToPreviousItem() return end
            if diffx < -100 then self._ellipseLayer:moveToNextItem() return end

            self._ellipseLayer:alignTheLayer(true)
        end
    end


    local  listenner = cc.EventListenerTouchOneByOne:create()
    listenner:setSwallowTouches(true)
    listenner:registerScriptHandler(function(touch, event)
        local p = touch:getLocation()
        return onTouch("began", p.x, p.y)
    end,cc.Handler.EVENT_TOUCH_BEGAN )
    listenner:registerScriptHandler(function(touch, event)
        local p = touch:getLocation()
        onTouch("moved", p.x, p.y)
    end,cc.Handler.EVENT_TOUCH_MOVED )
    listenner:registerScriptHandler(function(touch, event)
        local p = touch:getLocation()
        onTouch("ended", p.x, p.y)
    end,cc.Handler.EVENT_TOUCH_ENDED )
    listenner:registerScriptHandler(function(touch, event)
        local p = touch:getLocation()
        onTouch("ended", p.x, p.y)
    end,cc.Handler.EVENT_TOUCH_CANCELLED )

    local eventDispatcher = touchLayer:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(listenner, self)

    self:addChild(touchLayer)
end



function InstanceNewMainScene:createTeamPreview()
    --全服邀请开关
    local allInvite = ui.newButton({
        normalImage = self.mInstanceInfor.IsAllInviteFlg == 1 and "c_48.png" or "c_47.png",
        clickAction = function(sender)
            LoadingWait:begin(self)
            local status = 1
            if self.mInstanceInfor.IsAllInviteFlg == 1 then
                status = 0
            end
            HttpRequest("TeambattleInfo","UpdateAllInviteFlag", {status}, function(event)
                LoadingWait:ends()
                if event and event.Status == 0 then

                  if self.mInstanceInfor.IsAllInviteFlg == 1 then
                        self.mInstanceInfor.IsAllInviteFlg = 0
                        sender:loadTextures("c_47.png", "c_47.png")
                    else
                        self.mInstanceInfor.IsAllInviteFlg = 1
                        sender:loadTextures("c_48.png", "c_48.png")
                    end
                end
            end)
        end
    })
    self.Bgsprite:addChild(allInvite)
    allInvite:setPosition(cc.p(self.mBgSize.width * 0.1, self.mBgSize.height * 0.5 + 260))

    local pingbiLabel = ui.newLabel({
        text = TR("屏蔽全服邀请"),
        font = _FONT_PANGWA,
        size = 24,
        needOutLine = true
    })
    pingbiLabel:setAnchorPoint(cc.p(0, 0.5))
    self.Bgsprite:addChild(pingbiLabel)
    pingbiLabel:setPosition(cc.p(self.mBgSize.width * 0.15, self.mBgSize.height * 0.5 + 260))

    local tempTable = clone(TeambattleNodeModel.items)
    --本地配置表
    self.mTeamcopyModelTable = {}

    for i, v in pairs(tempTable) do
        local ID = v.chapterModelID - 10
        if not self.mTeamcopyModelTable[ID] then
            self.mTeamcopyModelTable[ID] = {}
            table.insert(self.mTeamcopyModelTable[ID],v)
        else
            table.insert(self.mTeamcopyModelTable[ID],v)
        end
    end

    for i,v in pairs(self.mTeamcopyModelTable) do
        table.sort(v,function(n1,n2)
            return n1.ID < n2.ID
        end)
    end


    --服务器数据
    self.mSeverInstanceData = {}


    for i, v in ipairs(self.mInstanceInfor.TeambattleFightinfo) do
        local ID = math.floor(v.NodeModelID / 100 - 10)
        if not self.mSeverInstanceData[ID] then
            self.mSeverInstanceData[ID] = {}
        end
        self.mSeverInstanceData[ID][v.NodeModelID % 10] = v
    end

    self._ellipseLayer = require("InstanceZones.NewListView").new({
        totalItemNum = TeambattleNodeModel.items_count / 4,
        unlockItemNum = 5,
        itemWidth = 450,
        currentIndex = self.mSelectId,
        itemContentCallback = function(parent, index)
            --创建圈圈
            local quanquan = cc.Sprite:create("bz_1.png")
            parent:addChild(quanquan)
            quanquan:setPosition(cc.p(80, 100))

            --该节点是正在镇守
            local ZhenshouStatus =  0      --  0：未通关    1:通关了未镇守     2:正在镇守  3 :今日镇守完毕
            local isReward =  false    --是否有镇守奖励领取
            local isFirstReward =  false  --是否有首通奖励
            local currentId = {}            --状态信息节点Id
            local firstReardId = {}         --具有首通奖励的节点ID
            local zhenRewardId = {}         --具有镇守信息的节点ID
            local fightId = {}              --查看战斗信息的节点
            local fightStatus = 0          --战斗状态       0:正在战斗        1:战斗完毕

            --该节点是否
            if self.mSeverInstanceData[index] then
                --判断是否在战斗
                for i,v in pairs(self.mSeverInstanceData[index]) do
                    if v.IsInTeam then
                        fightStatus = 1
                        fightId = v
                        self.mNanduList[index] = i
                        break
                    elseif v.IsFight then
                        fightId = v
                        fightStatus = 2
                        self.mNanduList[index] = i
                        break
                    end
                end

                 --判断是否有奖励
                if fightStatus == 0 then
                    for i,v in pairs(self.mSeverInstanceData[index]) do
                        if v.HoldRewardIsCanDraw then
                            isReward = true
                            zhenRewardId = v
                            self.mNanduList[index] = i
                            break
                        elseif v.IsCanDrawFirstReward then
                            isFirstReward = true
                            firstReardId = v
                            self.mNanduList[index] = i
                            break
                        end
                    end

                    --判断玩家镇守状态
                    if not isReward and not isFirstReward then
                        for i,v in pairs(self.mSeverInstanceData[index]) do
                            if v.TodayIsHolding then
                                ZhenshouStatus = 2
                                currentId = v
                                self.mNanduList[index] = i
                                break
                            elseif v.TodayIsHolded then
                                ZhenshouStatus = 3
                                currentId = v
                                self.mNanduList[index] = i
                                break
                            elseif v.TodayIsSuccess then
                                ZhenshouStatus = 1
                                currentId = v
                                self.mNanduList[index] = i
                                break
                            end
                        end
                    end
                end
            end

            --该节点是否有奖励可以领取
            if isReward or isFirstReward then
                local roadBoxTip = ui.newButton({
                    normalImage = isReward and "zdfb_18.png" or "zdfb_17.png",
                    scale = 0.9,
                    clickAction = function()
                        if self.mSelectId ~= index then
                            return
                        end
                        self:responseGetFirstReward(isReward and zhenRewardId.NodeModelID or firstReardId.NodeModelID, isFirstReward)
                    end
                })
                roadBoxTip:setPosition(80,170)
                parent:addChild(roadBoxTip,1)

                local digress = 7.5
                local rotateLeft = cc.RotateTo:create(0.1, -digress)
                local rotateRight= cc.RotateTo:create(0.1, digress)
                local act = cc.Sequence:create(
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    cc.RotateTo:create(0.05, 0),
                    cc.DelayTime:create(1.2))
                roadBoxTip:runAction(cc.RepeatForever:create(act))

                return
            end

            local createFigure = function(heroModelId, nameString)
            --武将
                local figureNode = cc.Node:create()
                parent:addChild(figureNode,0,100)

                figureNode.figure = figure.createFigure({
                    heroModelID = tonumber(heroModelId),
                    parent =  figureNode,
                    position = cc.p(0, 0),
                    scale = 0.63,
                })
                figureNode:setPosition(cc.p(80, 100))

                local node = cc.Sprite:create("c_20.png")
                parent:addChild(node)
                node:setScale(0.9)
                node:setPosition(cc.p(80,100))

                local namelabel = ui.newLabel({
                    text = nameString,
                    font = _FONT_DEFAULT,
                    size = 23,
                    needOutLine = true
                })
                namelabel:setColor(ColorList.ccGold)
                namelabel:setPosition(cc.p(88, 10))
                node:addChild(namelabel)

            end

            self.mSelectNandu = self.mNanduList[index] or 1

            if ZhenshouStatus == 0 then
                local heroModelTd = self.mTeamcopyModelTable[index][1].heroModelID
                local nameString = string.format(TR("妖王 %s"), HeroModel.items[heroModelTd].name)
                createFigure(heroModelTd, nameString)

            elseif ZhenshouStatus == 1 then



                local infoBgSprite = ui.newScale9Sprite("c_49.png")
                infoBgSprite:setContentSize(cc.size(280, 30))
                infoBgSprite:setPosition(cc.p(85, 260))
                parent:addChild(infoBgSprite)

                --显示当前体力
                local currentVit = ui.newLabel({
                    text = TR("当前体力:").."{06ff00}"..NetworkResData:getPlayerInfo().VIT,
                    font = _FONT_DEFAULT,
                    size = 20,
--                    needOutLine = true
                })
                currentVit:setPosition(cc.p(150, 260))
                parent:addChild(currentVit)

                --消耗体力
                local currentVit = ui.newLabel({
                    text = TR("消耗体力:").."{06ff00}"..TeambattleConfig.items[1].needVIT,
                    font = _FONT_DEFAULT,
                    size = 20,
--                    needOutLine = true
                })
                currentVit:setPosition(cc.p(25, 260))
                parent:addChild(currentVit)

                --创建加号
                local addFunc = ui.newButton({
                    normalImage = "zdfb_7.png",
                    scale = 0.9,
                    clickAction= function(sender)

                        if self.mSelectId ~= index then
                            return
                        end

                        if isReward or isFirstReward then
                            ui.showFlashView({parent = self, text = TR("请先领取奖励！")})
                            return
                        end
                        local layer
                        layer = require("InstanceZones.SelectTeamHeroLayer").new({NodeModelID = self.mInstanceInfor.NodeModelID, returnCallFunc = function(Id)
                            if NetworkResData:getPlayerInfo().VIT < TeambattleConfig.items[1].needVIT then
                                showStaOrVitNotEnough(ResourcetypeSub.eVIT, function()end)
                                return
                            end

                            LoadingWait:begin(self)
                            HttpRequest("TeambattleHoldinfo","HeroHold", {currentId.NodeModelID,Id}, function(event)
                                LoadingWait:ends()
                                if event and event.Status == 0 then
                                    layer:removeFromParent()
                                    for i,v in pairs(self.mSeverInstanceData[index]) do
                                        if v.NodeModelID == currentId.NodeModelID then
                                            v.TodayIsHolded = false
                                            v.TodayIsHolding = true
                                            v.TodayIsSuccess = false
                                            table.insert(self.mInstanceInfor.NodeModelID, Id)
                                            break
                                        end
                                    end
                                    self._ellipseLayer:refreshItem()

                                end
                            end)
                        end})
                        cc.Director:getInstance():getRunningScene():addChild(layer)
                    end})
                addFunc:setPosition(cc.p(80, 200))

                parent:addChild(addFunc)
            elseif ZhenshouStatus == 2 then
                LoadingWait:begin(self)
                HttpRequest("TeambattleHoldinfo","GetHoldInfo", {currentId.NodeModelID}, function(event)
                    LoadingWait:ends()
                    if event and event.Status == 0 then
                        --创建镇守的人物
                        local hodeInfor = event.Value.HoldInfo

                        for i,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                            if v.NodeModelID == currentId.NodeModelID then
                                v.HoldEndTime= hodeInfor.HoldEndTime
                                break
                            end
                        end

                        local heroModelTd = hodeInfor.HeroModelID
                        local nameString = string.format(TR("镇守者 %s"), HeroModel.items[heroModelTd].name)
                        createFigure(heroModelTd, nameString)

                       -- 创建镇守的时间Label

                        local timeLael = ui.newLabel({
                            text = "",
                            font = _FONT_PANGWA,
                            size = 24,
                            color = ColorList.ccGreen,
                            needOutLine = true
                        })
                        timeLael:setAnchorPoint(cc.p(0, 0.5))
                        timeLael:setPosition(cc.p(20,70))
                        parent:addChild(timeLael)

                        timeLael:scheduleUpdateWithPriorityLua(function()
                            local serverTime = NetworkResData:getCurrentTime()
                            local leftTime  = hodeInfor.HoldEndTime - serverTime
                            if leftTime < 0 then
                                for i,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                                    if v.NodeModelID == currentId.NodeModelID then
                                        v.TodayIsHolded = true
                                        v.TodayIsHolding = false
                                        break
                                    end
                                end
                                self._ellipseLayer:refreshItem()
                                timeLael:removeFromParent()
                            else
                                local h,m,s = getDateFromSeconds(leftTime, true)
                                timeLael:setString(string.format(TR("%02d:%02d:%02d"),h,m,s))
                            end
                        end,1)
                    end
                end)

            elseif ZhenshouStatus == 3 then
                local finishSprit = cc.Sprite:create("zdfb_15.png")
                finishSprit:setPosition(cc.p(120, 190))
                parent:addChild(finishSprit)
            end
            --战斗
            if fightStatus ~= 0 then
                LoadingWait:begin(self)
                HttpRequest("TeambattleInfo","GetMyTeamInfo", {}, function(event)
                    LoadingWait:ends()
                    if event and event.Status == 0 then
                        --还在队伍中
                        if event.Value.TeamsInfo then
                            game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 1, teamInfor = event.Value.TeamsInfo, fightInfor = event.Value.FightInfo, instanceId = event.Value.TeamsInfo[1].NodeModelId, fastSkip = self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0}), "CCtransitionCrossFade", 0.15)
                        elseif event.Value.FightInfo then   --直接播放战斗
                            BattleDataCache:setTeamData(self.mSelectId)
                            local display = getBattleDisplayInfo(BattleType.eTeam,self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0)
                            display.skip.display = self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0
                            require("ComBattle.BattleEntry"):startBattle({
                                data = event.Value.FightInfo,
                                skip = display.skip,
                                tuoguan = display.tuoguan,
                                skill = display.skill,
                                --display = getBattleDisplayInfo(BattleType.eTeam, self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0),
                                --map = ConfigFunc:getBattleNodeBgList(),
                                --fastSkip = self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0,
                                mapId = TeambattleNodeModel.items[fightId.NodeModelID].fightBgPic,
                                callback = function(result)
                                    local params = clone(event.Value)
                                    params.IsWinFight = event.Value.FightInfo.IsWinFight
                                    params.TeamInfo = event.Value.FightInfo.TeamInfo
                                    params.closeCallBack = function(layer)
                                        game.replaceScene(require("InstanceZones.InstanceNewMainScene").new({selectId = BattleDataCache:getTeamData()}), "CCtransitionCrossFade", 0.15)
                                    end

                                    local winHintLayer = require("InstanceZones.InstanceWinHintLayer").new(params)
                                    cc.Director:getInstance():getRunningScene():addChild(winHintLayer, DefaultZOrder.eMsgBox)
                                end})
                        end
                    end
                end)
            end
        end,
        alignCallback = function(index,parent)
            self.mSelectId = index
            self:refreshRewardView(parent)
        end
    })
    self._ellipseLayer:setPosition( cc.p(50, 270) )

    self.Bgsprite:addChild(self._ellipseLayer)

end

function InstanceNewMainScene:createRewardView()

    --普通掉落
    self.mShListView = ccui.ListView:create()
    self.mShListView:setContentSize(cc.size(370, 90))
    self.mShListView:setPosition(cc.p(self.mBgSize.width * 0.28, self.mBgSize.height * 0.5 - 180))
    self.mShListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mShListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mShListView:setTouchEnabled(true)
    self.mShListView:setBounceEnabled(true)
    self.mRewardNode:addChild(self.mShListView)

    --通关掉落
    self.mToListView = ccui.ListView:create()
    self.mToListView:setContentSize(cc.size(370, 90))
    self.mToListView:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.5 - 180))
    self.mToListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mToListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mToListView:setTouchEnabled(true)
    self.mToListView:setBounceEnabled(true)
    self.mRewardNode:addChild(self.mToListView)
end

function InstanceNewMainScene:refreshRewardView(parent, needRefrehBoss)

    self.mSelectNandu = self.mNanduList[self.mSelectId] or 1

    if parent then
        self.mParent = parent
    end

    if self.mParent:getChildByTag(100) and needRefrehBoss then
        self.mParent:getChildByTag(100):removeAllChildren()
        self.mParent:getChildByTag(100).figure = figure.createFigure({
            heroModelID = tonumber(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].heroModelID),
            parent = self.mParent:getChildByTag(100),
            position = cc.p(0, 0),
            scale = 0.65
        })
    end

    self.mHaveReard = false
    local status = 0
    local nodeId = 0
    local haveSusessCount = 0

    if self.mSeverInstanceData[self.mSelectId] then
        for i ,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
            if v.HoldRewardIsCanDraw then
                --                status = 4
                haveSusessCount = v.SuccessFightCount
                nodeId = v.NodeModelID
                self.mHaveReard = true
                break
            elseif v.IsCanDrawFirstReward then
                --                status = 5
                haveSusessCount = v.SuccessFightCount
                nodeId = v.NodeModelID
                self.mHaveReard = true
                break
            end
        end

        if not self.mHaveReard then
            for i ,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                if v.TodayIsHolding then
                    status = 2
                    haveSusessCount = v.SuccessFightCount
                    nodeId = v.NodeModelID
                    break
                elseif v.TodayIsHolded then
                    status = 3
                    haveSusessCount = v.SuccessFightCount
                    nodeId = v.NodeModelID
                    break
                elseif v.TodayIsSuccess then
                    status = 1
                    nodeId = v.NodeModelID
                    haveSusessCount = v.SuccessFightCount
                    break
                end
            end
        end
    end


    if status == 1 then
        self.mRewardNode:setVisible(true)
        self.mTishiLabel:setString(TR("点击添加镇守武将，可获得该武将的碎片"))
        self.mFirstReardLabel:setString(TR("镇守\n奖励"))
        self.mQuickButton:setVisible(false)
        self.mFightButton:setVisible(false)
    elseif status == 2 then
        self.mTishiLabel:setString(TR("花费一定钻石可直接完成镇守"))
        self.mFirstReardLabel:setString(TR("镇守\n奖励"))
        self.mQuickButton:setVisible(true)
        self.mFightButton:setVisible(false)
        self.mQuickButton:setTitleText(TR("快速镇守"))
        self.mQuickStatus = quickButton.quickZhen
    elseif status == 3 then
        self.mRewardNode:setVisible(true)
        self.mTishiLabel:setString(TR("今日镇守完毕"))
        self.mQuickButton:setVisible(false)
        self.mFightButton:setVisible(false)
    elseif status == 4 or status == 5 then

    else
        self.mTishiLabel:setString(TR("自由组队会获得额外的战力提升"))
        self.mFirstReardLabel:setString(TR("首通\n奖励"))
        self.mQuickButton:setTitleText(TR("快速匹配"))
        self.mQuickButton:setVisible(true)
        self.mQuickStatus = quickButton.quickFight
        self.mFightButton:setVisible(true)
        self.mRewardNode:setVisible(true)
    end

    if haveSusessCount > 0 then
        self.mFirstReardLabel:setString(TR("镇守\n奖励"))
    end


    --普通掉落
    self.mShListView:removeAllItems()
    local putongReward = {}
    if haveSusessCount > 0 or status ~= 0 then
        for i,v in pairs(TeambattleHoldDropoddsRelation.items) do
            if v.nodeModelID == nodeId then
                table.insert(putongReward, v.dropResource)
            end
        end
    else
        putongReward = splitStrBySep(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].firstReward,"||")
    end

    for i, v in ipairs(putongReward) do
        local reward = splitStrBySep(v,",")

        local cellSize = cc.size(110, 150)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)


        local card = createCardNode({resourceTypeSub = tonumber(reward[1]), modelId = tonumber(reward[2]),num = tonumber(reward[3]), cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eNum,CardShowAttr.eName}, isTouch = true})
        cell:addChild(card)
        card:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))

        self.mShListView:pushBackCustomItem(cell)
    end


    --通关掉落
    self.mToListView:removeAllItems()

    local toReward = splitStrBySep(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].fightRewards,"||")

    for i, v in ipairs(toReward) do
        local reward = splitStrBySep(v,",")

        local cellSize = cc.size(110, 150)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)


        local card = createCardNode({resourceTypeSub = tonumber(reward[1]), modelId = tonumber(reward[2]),num = tonumber(reward[3]), cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eNum,CardShowAttr.eName}, isTouch = true})
        cell:addChild(card)
        card:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))

        self.mToListView:pushBackCustomItem(cell)
    end

    --匹配战斗力
    self.mSuggest:setString(self.mTeamcopyModelTable[self.mSelectId][self.mSelectNandu].matchPAP)

    self.mNanduNode:removeAllChildren()

    if status == 0 then
        --创建4个难度选择按钮
        local nanduImage = {
            "zdfb_2.png",
            "zdfb_3.png",
            "zdfb_4.png",
            "zdfb_20.png",
        }
        for i,v in pairs(nanduImage) do
            local sprite = cc.Sprite:create(v)
            self.mNanduNode:addChild(sprite)
            sprite:setPosition(cc.p(self.mBgSize.width * (0.38 + (i - 1) * 0.1), self.mBgSize.height * 0.5 - 120))


            local button = ui.newButton({
                normalImage = "c_48.png",
                scale = 0.5,
                clickAction= function(sender)

                    if self.mTeamcopyModelTable[self.mSelectId][i].needLV > NetworkResData:getPlayerInfo().Lv then
                        ui.showFlashView({parent = self, text = string.format(TR("挑战该节点需要%d级"), self.mTeamcopyModelTable[self.mSelectId][i].needLV)})
                        return
                    end

                    if not self.mSeverInstanceData[self.mSelectId] or not self.mSeverInstanceData[self.mSelectId][i] then
                        local needCrossId = self.mTeamcopyModelTable[self.mSelectId][i].needNodeModelID
                        dump(self.mSelectId)
                        dump(self.mSelectNandu)
                        dump(needCrossId)
                        local name = TeambattleNodeModel.items[tonumber(needCrossId)].name
                        local stringList = {
                            TR("普通"),
                            TR("困难"),
                            TR("噩梦"),
                            TR("地狱"),
                        }
                        if needCrossId and needCrossId ~= "" then
                            ui.showFlashView({parent = self, text = string.format(TR("需要通关%s的%s的难度才可挑战"),name,stringList[tonumber(needCrossId) % 10])})
                        end
                        return
                    end

                    self.mSelect:retain()
                    self.mSelect:removeFromParent()
                    sender:addChild(self.mSelect)

                    self.mNanduList[self.mSelectId] = i

                    self:refreshRewardView(nil,true)
                end
            })
            sprite:addChild(button)
            button:setPosition(- 20, 25)

            if i == self.mSelectNandu then
                self.mSelect = cc.Sprite:create("c_47.png")
                button:addChild(self.mSelect)
                self.mSelect:setPosition(42, 42)
            end

            if self.mSeverInstanceData[self.mSelectId] and self.mSeverInstanceData[self.mSelectId][i] then
                button:setOpacity(255)
            else
                button:setOpacity(80)
            end
        end
    end

end


--获取组队副本信息
function InstanceNewMainScene:requestInstanceInfor()
    LoadingWait:begin(self)
    HttpRequest("TeambattleFightinfo","GetInfo", {nil}, handler(self, self.responseInstanceInfor))
end

function InstanceNewMainScene:responseInstanceInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mInstanceInfor = event.Value
        self:createTeamPreview()
    end

end

-- 快速匹配
function InstanceNewMainScene:requestFastFight(Id)

    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","FightForMatch", {Id}, function(event)
        LoadingWait:ends()
        if event.Value and event.Value.TeamsInfo then
            game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 2, teamInfor = event.Value.TeamsInfo, fightInfor = event.Value.FightInfo, instanceId = Id, fastSkip = self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0 }), "CCtransitionCrossFade", 0.15)
        end
        end)

end


-- 自由组队

function InstanceNewMainScene:requestFreeFight(Id)
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","CreatTeams", {Id}, function(event)
        LoadingWait:ends()
        if event.Value then
        game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 1, teamInfor = event.Value.TeamsInfo or event.Value, instanceId = Id, fastSkip = self.mSeverInstanceData[self.mSelectId][self.mSelectNandu].SuccessFightCount > 0}), "CCtransitionCrossFade", 0.15)
        end
    end)

end


--快速镇守
function InstanceNewMainScene:requestZhenshou(Id)
    LoadingWait:begin(self)
    HttpRequest("TeambattleHoldinfo","QuickDrawHoldReward", {Id}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            if event.Value.BaseGetGameResourceList then
                --奖励列表
                local messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("快速镇守"),
                    closeBtnImage = "c_15.png",
                    middleBtnTitle = TR("确定"),
                    DIYUiCallback = function(target,BgSprite,mBgSize)
                    end
                })
                self:addChild(messageBoxLayer,10)
                messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList, TR("快速镇守成功，获得以下奖励"))

                for i,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                    if v.NodeModelID == Id then
                        v.TodayIsHolded = true
                        v.TodayIsHolding = false
                        break
                    end
                end

                self._ellipseLayer:refreshItem()
            end
        end
    end)
end

-- 领取首通奖励
function InstanceNewMainScene:responseGetFirstReward(Id,isFirstReward)
    LoadingWait:begin(self)
    local methodName
    local moduleName
    if isFirstReward then
        moduleName = "TeambattleFightinfo"
        methodName = "DrawFirstReward"
    else
        moduleName = "TeambattleHoldinfo"
        methodName = "DrawHoldReward"
    end
    HttpRequest(moduleName, methodName, {Id}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            --奖励列表
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = isFirstReward and TR("首通奖励") or TR("镇守奖励"),
                closeBtnImage = "c_15.png",
                middleBtnTitle = TR("确定"),
                DIYUiCallback = function(target,BgSprite,mBgSize)
                end
            })
            self:addChild(messageBoxLayer,10)
            messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList, TR("获得以下奖励"))

            for i,v in pairs(self.mSeverInstanceData[self.mSelectId]) do
                if v.NodeModelID == Id then
                    if isFirstReward then
                        v.IsCanDrawFirstReward = false
                    else
                        v.HoldRewardIsCanDraw = false
                    end

                    break
                end
            end

            self._ellipseLayer:refreshItem()
        end
    end)

end



return InstanceNewMainScene
