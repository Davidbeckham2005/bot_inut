--[[
	文件名：UnchartedTerritoryMapScene.lua
	描述：秘境领土争夺地图
	创建人:yejiyun
	创建时间：2017.08.11
--]]

local UnchartedTerritoryMapScene = class("UnchartedTerritoryMapScene", function(params)
    return ui.newScene("UnchartedTerritoryMapScene")
end)

function UnchartedTerritoryMapScene:ctor(params)
    --领土ID
    self.mMapId = params and params.mapId
    self:initData()
    self:createUI()
end

--初始数据
function UnchartedTerritoryMapScene:initData()
    --背景大小
    self.mBgSize = ui.getImageSize("ldzt_13.jpg")
    --领土列表每行列数
    self.mTerritoryListViewColOfRow = 2
    --领土列表大小
    self.mTerritoryListViewSize = cc.size(self.mBgSize.width, 465)
    --领土条目大小
    self.mTerritoryListViewitemSize = cc.size(self.mBgSize.width, 270)
    --列表是否第一次加载数据
    self.mTerritoryListViewFirstLoadData = true
    --领土条目图名
    self.mTerritoryItemPicNames =
    {   
        "ldzt_14.png",
        "ldzt_19.png",
        "ldzt_15.png",
        "ldzt_16.png",
        "ldzt_17.png",
    }
    self.mMapDataModel = UnchartedMapModel
    --争夺点数量
    self.mTerritoryItemNum = self.mMapDataModel.items[self.mMapId].territoryNum
    --每次减少属性的时间
    self.mPerDegressiveTime = self.mMapDataModel.items[self.mMapId].buckleTime
    --每次减少属性的值
    self.mPerDegressiveAttr = self.mMapDataModel.items[self.mMapId].buckleAttrR
    --属性最低
    self.mMinAttr = self.mMapDataModel.items[self.mMapId].buckleAttrMinR
    --属性最大
    self.mMaxAttr = 10000
    --是否显示下拉箭头
    if self.mTerritoryItemNum * self.mTerritoryListViewitemSize.height > self.mTerritoryListViewSize.height then
        self.mShowPullDownArrow = true
    else
        self.mShowPullDownArrow = false
    end
    --是否已读取聊天推送消息,为了解决服务器可能同时推送多条消息过来,造成战斗界面卡死。
    self.mChatPushInfoRead = false
end

--创建UI
function UnchartedTerritoryMapScene:createUI()
	--背景层
	self.mBgLayer = require("Common.CommonBgLayer").new({
		title = TR(""), 
		bgSprite = "ldzt_13.jpg", 
		closeBtnImage = "c_15.png", 
		useBgAsParent = true, 
		returnAction = function()
            LoadingWait:begin(self)
            HttpRequest("Uncharted", "GetInfo", {}, function(response)
                LoadingWait:ends()
                if response and response.Status == 0 then
                    game.replaceScene(require("Uncharted.UnchartedTerritoryMainScene").new({pageInfo = response.Value}), "CCtransitionCrossFade", 0.15)
                else
                    game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.15)
                end       
            end)
    	end,
    })
    self:addChild(self.mBgLayer)

    self.mBgSprite = self.mBgLayer.mBgSprite

    --标题背景
    local titleBgSize = cc.size(950, 70)
    local titleBgSprite = ui.newScale9Sprite("xshd_35.png")
    titleBgSprite:setContentSize(titleBgSize)
    titleBgSprite:setPosition(self.mBgSize.width / 2, 700)
    self.mBgSprite:addChild(titleBgSprite)

    --标题标签
    local titleLabel = ui.newLabel({
        text = TR("领土争夺"),
        x = titleBgSize.width / 2,
        y = titleBgSize.height / 2,
        size = 45,
        needOutLine = true,
    })
    titleLabel:align(display.CENTER, titleBgSize.width / 2, titleBgSize.height / 2)
    titleBgSprite:addChild(titleLabel)

    --提示标签
    local tipLabel = ui.newLabel({
        text = TR("占领时间越长,获得威望也就越多,但全属性也会随之下降"),
        size = 26,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    tipLabel:align(display.LEFT_CENTER, 280, 630)
    self.mBgSprite:addChild(tipLabel)

    --创建领土列表
    self:createTerritoryListView()

    --排行榜按钮
    local rankBtn = ui.newButton({
        normalImage = "ldzd_17.png",
        position = cc.p(120, 625),
        clickAction = function()
            local rankLayer = require("Uncharted.UnchartedTerritoryRankLayer").new({
                mapId = self.mMapId,
            })
            self:addChild(rankLayer)
        end
    })
    self.mBgSprite:addChild(rankBtn)

    --刷新按钮
    local refreshBtn = ui.newButton({
        normalImage = "ldzd_20.png",
        position = cc.p(220, 625),
        clickAction = function()
            self:requestInfo()
        end
    })
    self.mBgSprite:addChild(refreshBtn)

    --战报按钮
    local refreshBtn = ui.newButton({
        normalImage = "ldzd_30.png",
        scale = 0.9,
        position = cc.p(120, 530),
        clickAction = function()
            local reportLayer = require("Uncharted.UnchartedTerritoryFigthReportLayer").new({mapId = self.mMapId})
            self:addChild(reportLayer)
        end
    })
    self.mBgSprite:addChild(refreshBtn)

    --下拉箭头
    self.mPullDownArrowSprite = ui.newSprite("c_35.png")
    self.mPullDownArrowSprite:setPosition(self.mBgSize.width / 2, 150)
    local actionTime = 0.5
    local offesetY = 20
    local sequenceAction =  cc.Sequence:create({
        cc.MoveBy:create(actionTime, cc.p(0, offesetY)),
        cc.MoveBy:create(actionTime, cc.p(0, -offesetY)),
    })
    self.mPullDownArrowSprite:setVisible(self.mShowPullDownArrow)
    self.mPullDownArrowSprite:runAction(cc.RepeatForever:create(sequenceAction))
    self.mBgSprite:addChild(self.mPullDownArrowSprite)
end

--创建领土列表
function UnchartedTerritoryMapScene:createTerritoryListView()
    --领土列表
    self.mTerritoryListView = ui.newListView({
        direction   = "vertical",
        viewSize    = self.mTerritoryListViewSize,
        itemSize    = self.mTerritoryListViewitemSize,
        dataset     = {},
        cellHandler = handler(self, self.createTerritoryListViewItemsOfRow),
    })
    self.mTerritoryListView:setAnchorPoint(cc.p(0.5, 1))
    self.mTerritoryListView:setPosition(self.mBgSize.width / 2, 590)
    self.mTerritoryListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    self.mBgSprite:addChild(self.mTerritoryListView)
    if self.mShowPullDownArrow then 
        self:addTerritoryListViewEventListener()
    end
end

--添加领土列表事件监听器
function UnchartedTerritoryMapScene:addTerritoryListViewEventListener()
    local function scrollViewEvent(sender, eventType)
        if eventType == ccui.ScrollviewEventType.bounceBottom or 
            eventType == ccui.ScrollviewEventType.scrollToBottom then
            if self.mPullDownArrowSprite:isVisible() then 
                self.mPullDownArrowSprite:setVisible(false)
            end
        elseif eventType == ccui.ScrollviewEventType.scrolling then 
            if not self.mPullDownArrowSprite:isVisible() then 
                self.mPullDownArrowSprite:setVisible(true)
            end
        end
    end
    self.mTerritoryListView:addScrollViewEventListener(scrollViewEvent)
end

--创建一行的领土
function UnchartedTerritoryMapScene:createTerritoryListViewItemsOfRow(parent, index, model)
    local parentSize = parent:getContentSize()
    for i = 1, self.mTerritoryListViewColOfRow do  
        if model[i] then
            --领土条目容器
            local item = ccui.Widget:create()
            item:setContentSize(cc.size(parentSize.width / self.mTerritoryListViewColOfRow, parentSize.height))
            item:setPosition(parentSize.width / (self.mTerritoryListViewColOfRow * 2) * (1 + (i - 1) * 2), parentSize.height / 2)
            parent:addChild(item)

            --领土展示图
            local picNameIndex = ((index - 1) * self.mTerritoryListViewColOfRow + i) % #self.mTerritoryItemPicNames
            picNameIndex = picNameIndex == 0 and #self.mTerritoryItemPicNames or picNameIndex
            local itemPicName = self.mTerritoryItemPicNames[picNameIndex]
            local itemSprite = ui.newSprite(itemPicName)
            itemSprite:setAnchorPoint(cc.p(0, 0.5))
            itemSprite:setScale(0.7)
            itemSprite:setPosition(10, parentSize.height / 2)
            item:addChild(itemSprite)

            --领土条目信息背景图
            local infoBgSize = cc.size(310, 150)
            local infoBgSprite = ui.newScale9Sprite("gh_7.png")
            infoBgSprite:setContentSize(infoBgSize)
            infoBgSprite:setAnchorPoint(cc.p(0, 0.5))
            infoBgSprite:setPosition(250, parentSize.height / 2)
            item:addChild(infoBgSprite)

            if next(model[i].data) then 
                self:createHaveLordView(infoBgSprite, infoBgSize, model[i])
            else 
                self:createNotHaveLordView(infoBgSprite, infoBgSize, model[i])
            end
        end
    end
end

--创建有领主的界面
function UnchartedTerritoryMapScene:createHaveLordView(parent, parentSize, model)
    local pointId = model.pointId
    local data = model.data

    --领主头像
    local lordHeadCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId =  data.HeadImageId,
        fashionModelId = data.FashionModelId,
        PVPInterLv = data.PVPInterLv,
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false
    })
    lordHeadCard:setPosition(55, parentSize.height / 2)
    parent:addChild(lordHeadCard)

    --参考坐标X
    local referencePosX = 110
    --参考字体大小
    local referenceFontSize = 22

    --领主名标签
    local lordNameLabel = ui.newLabel({
        text = data.PlayerName or "",
        size = referenceFontSize,
        x = referencePosX,
        y = 120,
        color = GetColorByQuality(HeroModel.items[data.HeadImageId].quality, 1),
        needOutLine = true,
    })
    lordNameLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(lordNameLabel)

    --下降值标签
    local degressiveValueLabel = ui.newLabel({
        text = string.format("%s{%s}", self:getDegressiveValueStr(data.TurritoryTime), "ldzd_5.png"),
        size = referenceFontSize,
        x = 245,
        y = 120,
        color = ColorList.ccRed,
        needOutLine = true,
    })
    degressiveValueLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(degressiveValueLabel)

    --战力字标签
    local fapWordLabel = ui.newLabel({
        text = TR("战力:"),
        size = referenceFontSize,
        x = referencePosX,
        y = 80,
        needOutLine = true,
    })
    fapWordLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(fapWordLabel)

    --战力背景图
    local fapBgSize = cc.size(130, 30)
    local fapBgSprite = ui.newScale9Sprite("dz_4.png")
    fapBgSprite:setContentSize(fapBgSize)
    fapBgSprite:setPosition(235, 80)
    parent:addChild(fapBgSprite)

    --战力值标签
    local fapLabel = ui.newLabel({
        text = NumberToBigUnit(data.FAP),
        size = referenceFontSize,
        x = fapBgSize.width / 2,
        y = fapBgSize.height / 2,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    fapBgSprite:addChild(fapLabel)

    --操作按钮
    local btnImageName
    local clickActionFunc
    if data.PlayerId ~= NetworkResData:getPlayerInfo().PlayerId then 
        btnImageName = "ldzd_19.png"
        clickActionFunc = function()
            if self.mOwnOnePoint then
                ui.showFlashView{text = TR("您已经是领主了,不能再攻打其它领土")}
            else
                self:requestAttack(pointId)
            end
        end
    else
        btnImageName = "ldzd_18.png"
        clickActionFunc = function()
            local messageBox = require("Common.MessageBoxLayer").new({
                bgImage       = "c_43.png",
                closeBtnImage = "c_15.png",
                content       = TR("已产出的威望将会清零，确定放弃吗?"),
                title         = TR("提示"),
                leftBtnTitle  = TR("确认"),
                rightBtnTitle = TR("取消"),
                leftBtnCallback = function(target)
                    self:requestGiveUp(pointId)
                    target:removeFromParent()
                end,
                rightBtnCallback = function(target)
                    target:removeFromParent()
                end,
            })
            self:addChild(messageBox, 256)
        end
    end
    local operationBtn = ui.newButton({
        normalImage = btnImageName,
        position = cc.p(referencePosX, 35),
        anchorPoint = cc.p(0, 0.5),
        clickAction = function()
            clickActionFunc()
        end
    })
    parent:addChild(operationBtn)

    --威望值标签
    local prestigeValueLabel = ui.newLabel({
        text = string.format(TR("威望:%s"), NumberToBigUnit(data.AddPrestige)),
        size = referenceFontSize - 2,
        x = 200,
        y = 35,
        needOutLine = true,
    })
    prestigeValueLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(prestigeValueLabel)
end

--获得下降值字符串
function UnchartedTerritoryMapScene:getDegressiveValueStr(turritoryTime)
    local curTime = NetworkResData:getCurrentTime()
    local degressiveTimes = math.floor((curTime - turritoryTime) / self.mPerDegressiveTime)
    local degressiveValue = math.max(self.mMaxAttr - degressiveTimes * self.mPerDegressiveAttr, self.mMinAttr)

    return string.format("%d%%", 100 - math.floor(degressiveValue / 10000 * 100))
end

--创建无领主的界面
function UnchartedTerritoryMapScene:createNotHaveLordView(parent, parentSize, model)
    local pointId = model.pointId
    
    --无主标签
    local notHaveLordLabel = ui.newLabel({
        text = TR("无主之地"),
        size = 26,
        x = parentSize.width / 2,
        y = 110,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    parent:addChild(notHaveLordLabel)

    --占领按钮
    local captureBtn = ui.newButton({
        normalImage = "ldzd_8.png",
        position = cc.p(parentSize.width / 2, 50),
        clickAction = function()
            if self.mOwnOnePoint then
                ui.showFlashView{text = TR("您已经是领主了,不能再占领其它领土")}
            else
                self:requestCapture(pointId)
            end
        end
    })
    parent:addChild(captureBtn)
end

function UnchartedTerritoryMapScene:onEnterTransitionFinish()
    self:registerAutoObserver()
    self:requestInfo()
    self:beginSchedulers()
end

--注册通知事件
function UnchartedTerritoryMapScene:registerAutoObserver()
    Notification:registerAutoObserver(
        self.mBgSprite,
        function(node, response)
            LoadingWait:ends()
            if not self.mChatPushInfoRead then 
                self.mChatPushInfoRead = true
                self:requestFightInfo(response)
            end
        end, 
        {EventsName.eUnchartedTerritory}
    )
end

--开启定时器
function UnchartedTerritoryMapScene:beginSchedulers()
    schedule(self.mBgSprite, function()
        self:requestInfo()
    end, 60)
end

--加载服务器数据
function UnchartedTerritoryMapScene:loadServerData(serverData)
    for _, territoryItemData in ipairs(serverData) do
        self.mTerritoryData[territoryItemData.PointId].data = territoryItemData
        if territoryItemData.PlayerId == NetworkResData:getPlayerInfo().PlayerId then 
            self.mOwnOnePoint = true
        end
    end

    local tempTerritoryData = {}
    for _, territoryItemData in pairs(self.mTerritoryData) do
        table.insert(tempTerritoryData, territoryItemData)
    end
    table.sort(tempTerritoryData, function (itemA, itemB)
        return itemA.pointId < itemB.pointId
    end)

    --划分数据
    self.mTerritoryData = {}
    for index, territoryItemData in ipairs(tempTerritoryData) do
        local tempColIndex = index % self.mTerritoryListViewColOfRow
        local colIndex = tempColIndex == 0 and self.mTerritoryListViewColOfRow or tempColIndex
        local rowIndex = math.ceil(index / self.mTerritoryListViewColOfRow)
        self.mTerritoryData[rowIndex] = self.mTerritoryData[rowIndex] or {}
        self.mTerritoryData[rowIndex][colIndex] = territoryItemData
    end
end

--重设初始数据
function UnchartedTerritoryMapScene:resetInitData()
    --领土数据
    self.mTerritoryData = {}
    for i = 0, self.mTerritoryItemNum - 1 do
        local pointId = i
        local territoryItemData = {}
        territoryItemData.data = {}
        territoryItemData.pointId = pointId
        self.mTerritoryData[pointId] = territoryItemData
    end
    --自己是否拥有一个据点
    self.mOwnOnePoint = false
end

--刷新界面
function UnchartedTerritoryMapScene:refreshLayer()
    --刷新领土列表
    local innerContainerPos = self.mTerritoryListView:getInnerContainerPosition()
    self.mTerritoryListView:reloadData(self.mTerritoryData, true)
    if self.mTerritoryListViewFirstLoadData then
        self.mTerritoryListViewFirstLoadData = false
    else
        self.mTerritoryListView:setInnerContainerPosition(innerContainerPos)
    end
end 

--请求信息
function UnchartedTerritoryMapScene:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetTerritory", {self.mMapId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:resetInitData()
            self:loadServerData(result.Value.Territory)
            self:refreshLayer()
        end
    end)
end

--请求占领
function UnchartedTerritoryMapScene:requestCapture(pointId)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "Territory", {self.mMapId, pointId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            ui.showFlashView{text = TR("占领成功")}
            self:requestInfo()
        end
    end) 
end

--请求攻打
function UnchartedTerritoryMapScene:requestAttack(pointId)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "Territory", {self.mMapId, pointId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            LoadingWait:begin(self)
        end
    end) 
end

--请求放弃
function UnchartedTerritoryMapScene:requestGiveUp(pointId)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "CancelTerritory", {self.mMapId, pointId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            ui.showFlashView{text = TR("放弃成功")}
            self:requestInfo()
        end
    end) 
end

--请求战斗信息
function UnchartedTerritoryMapScene:requestFightInfo(chatPushInfo)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetFightInfo", {chatPushInfo.BattleReportId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            local fightInfo = cjson.decode(result.Value.FightInfo)
            fightInfo.IsWinFight = result.Value.GameResult
            local display = getBattleDisplayInfo(BattleType.eUnchartedTerritory)
            local mapId = self.mMapId
            require("ComBattle.BattleEntry"):startBattle({
            data = fightInfo,
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            mapId = ConfigFunc:getBattleNodeBgList(),
            callback = function(result)
                local layer = require("Grab.FightBalanceLayer").new({
                    type = BattleType.eUnchartedTerritory,
                    enemyName = chatPushInfo.TargetName,
                    enemyFap = chatPushInfo.FAP,
                    enemyId = chatPushInfo.TargetId,
                    fightValue = fightInfo,
                    buttonFunc = function(layer)
                        game.replaceScene(require("Uncharted.UnchartedTerritoryMapScene").new({mapId = mapId}))
                    end
                })
                cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            end
            })
        else
            self.mChatPushInfoRead = false
        end
    end) 
end

return UnchartedTerritoryMapScene