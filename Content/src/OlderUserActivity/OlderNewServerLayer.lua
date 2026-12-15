--[[
-- 文件名：OlderNewServerLayer.lua
-- 描述：老手新服活动
-- 创建人：yuechunlin
-- 创建时间：2016.07.07
--]]

local ActivityType = {
    eLevel = 1,
    eCrazyCharge = 2,
    eDiamond = 3,
}

local ActivityList = {
    [1] = {
        activityId = ActivityType.eLevel,
        name = TR("等级礼包"),
    },
    [2] = {
        activityId = ActivityType.eCrazyCharge,
        name = TR("狂冲商城"),
    },
    [3] = {
        activityId = ActivityType.eDiamond,
        name = TR("钻石回馈")
    },
}

local OlderNewServerLayer = class("OlderNewServerLayer", function(params)
    local layer 
    layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("一飞冲天礼包"),
        closeBtnImage = "c_15.png",
        isEnterAction = true,
        onCloseCallback = function()
            layer:removeFromParent()
        end
    }))

    -- 标题上装饰图片
    local tempSprite = cc.Sprite:create("c_20.png")
    tempSprite:setPosition(cc.p(layer.mBgSize.width / 2, layer.mBgSize.height * 0.84))
    layer.mBgSprite:addChild(tempSprite)
    
    tempSprite = cc.Sprite:create("c_72.png")
    tempSprite:setPosition(cc.p(layer.mBgSize.width / 2, layer.mBgSize.height * 0.9))
    layer.mBgSprite:addChild(tempSprite)

    layer.mNodeRoot = layer.mBgSprite
    return layer
end)

function OlderNewServerLayer:ctor(params)
    -- 缓存数据
    self.mData = {}
    self:requestActivityInfo(function ( ... )
        self:createLeftActivityList()
        self:createRightUI()
        self:switchTabShow(ActivityType.eLevel)
    end)
end

function OlderNewServerLayer:createLeftActivityList( ... )
    local listViewSize = cc.size(200,270)
    local listCellSize = cc.size(listViewSize.width,(listViewSize.height - 30) / 3)

    local listView  = ccui.ListView:create()
    listView:setContentSize(listViewSize)
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setItemsMargin(10)
    listView:setTouchEnabled(false)
    listView:setPosition(cc.p(100,195))
    self.mNodeRoot:addChild(listView)

    -- 当前选中的Tab
    local curSelectedTab
    -- 选中一个Tab的事件处理
    local function selectedTab( pSender,event )
        if event == ccui.TouchEventType.ended then
            if not tolua.isnull(curSelectedTab) then
                curSelectedTab:loadTexture("xshd_2.png")
            end
            pSender:loadTexture("xshd_1.png")
            self:switchTabShow(pSender:getTag())
            curSelectedTab = pSender
        end 
    end

    for k,v in ipairs(ActivityList) do
        local layout = ccui.Layout:create()
        layout:setContentSize(listCellSize)

        local tabImage = ccui.ImageView:create(k == 1 and "xshd_1.png" or "xshd_2.png")
        tabImage:setScale(listCellSize.width / 278,listCellSize.height / 114)
        tabImage:setPosition(cc.p(listCellSize.width / 2,listCellSize.height / 2))
        tabImage:setTouchEnabled(true)
        tabImage:addTouchEventListener(selectedTab)
        tabImage:setTag(k)
        layout:addChild(tabImage)
        
        local nameLabel = ui.newLabel({
            text = v.name,
            color = ColorList.ccWhite,
            needOutLine = true,
            size = 30,
            font = _FONT_PANGWA,
        })
        nameLabel:setPosition(cc.p(listCellSize.width / 2,listCellSize.height / 2))
        layout:addChild(nameLabel)

        listView:pushBackCustomItem(layout)

        if k == ActivityType.eLevel then
            curSelectedTab = tabImage
        end
    end
end

function OlderNewServerLayer:switchTabShow( tag )
    if tag == ActivityType.eLevel then
        self:createLevelGift()
    elseif tag == ActivityType.eCrazyCharge then
        self:createCrazyChargeStore()
    elseif tag == ActivityType.eDiamond then
        self:createDiamonsFeedback()
    end
end

function OlderNewServerLayer:createRightUI( ... )
    self.mRightBg = ui.newScale9Sprite("c_26.png")
    self.mRightBg:setContentSize(cc.size(740,430))
    self.mRightBg:setPosition(cc.p(658,285))
    self.mNodeRoot:addChild(self.mRightBg)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(cc.size(720,410))
    self.mListView:setPosition(cc.p(298,80))
    self.mListView:setItemsMargin(3)
    self.mNodeRoot:addChild(self.mListView)
end

-- 等级礼包
function OlderNewServerLayer:createLevelGift( ... )
    local listViewSize = cc.size(720,410)
    local listCellSize = cc.size(listViewSize.width,114)    

    if not tolua.isnull(self.mListView) then
        self.mRightBg:removeAllChildren()
        self.mListView:removeAllItems()
        self.mListView:setContentSize(listViewSize)
        self.mListView:setVisible(true)
        self.mListView:setTouchEnabled(true)
    end

    local function isGetReward( id )
        local isGetReward = string.split(self.mData.Reward.ReceiveLvStr,",")
        for k,v in pairs(isGetReward) do
            if tonumber(v) and tonumber(v) == id then
                return true
            end
        end
        return false
    end

    local function cellForListView( data )
        local layout = ccui.Layout:create()
        layout:setContentSize(listCellSize)

        local bgSprite = ui.newSprite("c_80.png")
        bgSprite:setScale(listCellSize.width / 970,listCellSize.height / 147)
        bgSprite:setPosition(cc.p(listCellSize.width / 2,listCellSize.height / 2))
        layout:addChild(bgSprite)

        local indexBgSprite = ui.newSprite("c_60.png")
        indexBgSprite:setScale(0.6)
        indexBgSprite:setPosition(cc.p(80,listCellSize.height / 2))
        layout:addChild(indexBgSprite)

        local indexLabel = ui.newLabel({
            text = tostring(data.Id)..TR("级"),
            color = ColorList.ccGold,
            needOutLine = true,
            font = _FONT_PANGWA,
            size = 26,
        })
        indexLabel:setPosition(cc.p(75,listCellSize.height / 2))
        layout:addChild(indexLabel)

        local rewardListView = ccui.ListView:create()
        rewardListView:setDirection(ccui.ScrollViewDir.horizontal)
        rewardListView:setBounceEnabled(true)
        rewardListView:setContentSize(cc.size(420,80))
        rewardListView:setPosition(cc.p(130,17))
        layout:addChild(rewardListView)

        for i,v in ipairs(AnalysisStrResList(data.Reward or "")) do
            local tempCard = createCardNode({
                isBigCard = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled = false,
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder},
                isTouch = true,
            })
            tempCard:setScale(0.8)
            rewardListView:pushBackCustomItem(tempCard)
        end

        local getRewardBtn 
        getRewardBtn = ui.newButton({
            normalImage = "c_8.png",
            text = (isGetReward(data.Id) and TR("已领取") or TR("领取")),
            clickAction = function ( ... )
                if self.mData.Reward.EndTime - NetworkResData:getCurrentTime() <= 0 then
                    ui.showFlashView({parent = self,text = TR("活动已结束!")})
                    return
                end

                if isGetReward(data.Id) then
                    ui.showFlashView({parent = self,text = TR("你已经领取了!")})
                    return
                end

                self:requestGetLevelReward(data.Id,function ( ... )
                    getRewardBtn:setTitleText(TR("已领取"))
                end)
            end
        })
        getRewardBtn:setPosition(cc.p(620,listCellSize.height / 2))
        layout:addChild(getRewardBtn)

        return layout
    end

    for k,v in pairs(self.mData.LevelReward or {}) do
        local item = cellForListView(v)
        if not tolua.isnull(item) then
            self.mListView:pushBackCustomItem(item)
        end
    end
end

-- 狂冲商城
function OlderNewServerLayer:createCrazyChargeStore( ... )
    local listViewSize = cc.size(720,335)
    local listCellSize = cc.size(listViewSize.width,listViewSize.height / 2)    

    if not tolua.isnull(self.mListView) then
        self.mListView:removeAllItems() 
        self.mRightBg:removeAllChildren()
        self.mListView:setContentSize(listViewSize)
        self.mListView:setVisible(true)
        self.mListView:setTouchEnabled(true)
    end

    local desLabel = ui.newLabel({
        text = TR("每日可兑换次数和全服可兑换次数都会在每日重置"),
        color = ColorList.ccWhite,
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    desLabel:setPosition(cc.p(self.mRightBg:getContentSize().width / 2,self.mRightBg:getContentSize().height * 0.93))
    self.mRightBg:addChild(desLabel)

    local timeDownLabel = ui.newLabel({
        text = TR("活动倒计时:"),
        color = ColorList.ccWhite,
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    timeDownLabel:setAnchorPoint(cc.p(0,0.5))
    timeDownLabel:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.3,self.mRightBg:getContentSize().height * 0.85))
    self.mRightBg:addChild(timeDownLabel)

    local endTime = self.mData.Exchange.EndTime - NetworkResData:getCurrentTime()
    local timeDownValLabel = ui.newLabel({
        text = endTime > 0 and formatTime(endTime) or TR("活动已结束"),
        color = ColorList.ccGreen,
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    timeDownValLabel:setAnchorPoint(cc.p(0,0.5))
    timeDownValLabel:setPosition(cc.p(timeDownLabel:getPositionX() + timeDownLabel:getContentSize().width + 5,self.mRightBg:getContentSize().height * 0.85))
    self.mRightBg:addChild(timeDownValLabel)

    if endTime > 0 then
        schedule(timeDownValLabel,function ( ... )
            endTime = self.mData.Exchange.EndTime - NetworkResData:getCurrentTime()
            if endTime < 0 then
                timeDownValLabel:setString(TR("活动已结束"))
                timeDownValLabel:stopAllActions()
            else
                timeDownValLabel:setString(formatTime(endTime))
            end
        end,1)
    end

    local function getExchangeTimes( id )
        dump(self.mData.Exchange.ReceiveExchangeStr)
        local itemList = string.split(self.mData.Exchange.ReceiveExchangeStr, "|")
        for index, item in pairs(itemList) do
            local tempList = string.split(item, ",")
            if tonumber(tempList[1]) and tonumber(tempList[1]) == id then
                return tonumber(tempList[2])
            end
        end
        return 0
    end

    local function cellForListView( config )
        local layout = ccui.Layout:create()
        layout:setContentSize(listCellSize)
        --layout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
        --layout:setBackGroundColor(cc.c3b(167,201,203))

        local tempSprite = ui.newSprite("c_69.png")
        tempSprite:setPosition(cc.p(15,150))
        layout:addChild(tempSprite)

        local timesLabel = ui.newLabel({
            text = string.format(TR("每日可兑换%d次,已兑换%d次"),config.ExcMaxNum,getExchangeTimes(config.Id)),
            color = ColorList.ccWhite,
            size = 20,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        timesLabel:setAnchorPoint(cc.p(0,0.5))
        timesLabel:setPosition(cc.p(30,150))
        layout:addChild(timesLabel)

        local rewardListView = ccui.ListView:create()
        rewardListView:setDirection(ccui.ScrollViewDir.horizontal)
        rewardListView:setBounceEnabled(true)
        rewardListView:setContentSize(cc.size(515,155))
        rewardListView:setItemsMargin(5)
        rewardListView:setPosition(cc.p(25,5))
        layout:addChild(rewardListView)

        for i,v in ipairs(AnalysisStrResList(config.ConsumeResource or "")) do
            local tempCard = createCardNode({
                isBigCard = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled = false,
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder},
                isTouch = true,
            })
            tempCard:setScale(0.9)
            rewardListView:pushBackCustomItem(tempCard)
        end

        local arrowSprite = ccui.ImageView:create("c_29.png")
        rewardListView:pushBackCustomItem(arrowSprite)

        for i,v in ipairs(AnalysisStrResList(config.ExchangeResource or "")) do
            local tempCard = createCardNode({
                isBigCard = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled = false,
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder},
                isTouch = true,
            })
            tempCard:setScale(0.9)
            rewardListView:pushBackCustomItem(tempCard)
        end

        local playerInfo = NetworkResData:getPlayerInfo()
        local tempLabel = ui.newLabel({
            text = string.format(TR("需要会员等级%d"),config.NeedVipLv),
            color = (playerInfo.Vip < config.NeedVipLv) and ColorList.ccRed or ColorList.ccBlack,
        })
        tempLabel:setPosition(cc.p(630,20))
        layout:addChild(tempLabel)

        tempLabel = ui.newLabel({
            text = string.format(TR("需要玩家等级%d"),config.NeedLv),
            color = (playerInfo.Lv < config.NeedLv) and ColorList.ccRed or ColorList.ccBlack,
        })
        tempLabel:setPosition(cc.p(630,50))
        layout:addChild(tempLabel)

        local exchangeBtn 
        exchangeBtn = ui.newButton({
            normalImage = "c_8.png",
            text = TR("兑换"),
            clickAction = function ( ... )
                if endTime < 0 then
                    ui.showFlashView({parent = self,text = TR("活动已结束!")})
                    return
                end

                if playerInfo.Vip < config.NeedVipLv then
                    ui.showFlashView({parent = self,text = TR("你的会员等级不够哦!")})
                    return
                end

                if playerInfo.Lv < config.NeedLv then
                    ui.showFlashView({parent = self,text = TR("你的等级不够哦!")})
                    return
                end

                if getExchangeTimes(config.Id) >= config.ExcMaxNum then
                    ui.showFlashView({parent = self,text = TR("今日兑换次数已用完!")})
                    return
                end

                self:requestExchangeItem(config.Id,function ( ... )
                    timesLabel:setString(string.format(TR("每日可兑换%d次,已兑换%d次"),config.ExcMaxNum,getExchangeTimes(config.Id)))
                end)
            end,
        })
        exchangeBtn:setPosition(cc.p(630,100))
        layout:addChild(exchangeBtn)

        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width * 0.95,6))
        lineSprite:setPosition(cc.p(listCellSize.width / 2,5))
        layout:addChild(lineSprite)

        return layout
    end

    for k,v in pairs(self.mData.ItemExchange) do
        local item = cellForListView(v)
        if not tolua.isnull(item) then
            self.mListView:pushBackCustomItem(item)
        end
    end
end

-- 钻石回馈
function OlderNewServerLayer:createDiamonsFeedback( ... )
    if not tolua.isnull(self.mListView) then
        self.mListView:removeAllItems()
        self.mListView:setVisible(false)
        self.mListView:setTouchEnabled(false)
    end

    local bgSprite = ui.newSprite("ls_3.png")
    bgSprite:setPosition(cc.p(self.mRightBg:getContentSize().width / 2,self.mRightBg:getContentSize().height / 2))
    self.mRightBg:addChild(bgSprite)

    local gemSprite = ui.newSprite("ls_4.png")
    gemSprite:setPosition(cc.p(400,280))
    bgSprite:addChild(gemSprite)

    local rewardList = AnalysisStrResList(self.mData.OldPlayerInfo.Reward)
    local tempLabel = ui.newLabel({
        text = rewardList[1] and rewardList[1].count or 0,
        color = ColorList.ccWhite,
        size = 30,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    tempLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2,120))
    bgSprite:addChild(tempLabel)

    local acceptBtn 
    acceptBtn = ui.newButton({
        normalImage = "c_8.png",
        text = self.mData.OldPlayerInfo.IsReceive and TR("已领取") or TR("领取"),
        clickAction = function ( ... )
            if self.mData.OldPlayerInfo.IsReceive then
                ui.showFlashView({parent = self,text = TR("你已经领取了奖励")})
                return
            end

            if self.mData.OldPlayerInfo.EndTime - NetworkResData:getCurrentTime() < 0 then
                ui.showFlashView({parent = self,text = TR("活动已结束")})
                return
            end

            self:requestGetDiamond(function ( ... )
                acceptBtn:setTitleText(TR("已领取"))
            end)
        end
    })
    acceptBtn:setPosition(cc.p(bgSprite:getContentSize().width / 2,50))
    bgSprite:addChild(acceptBtn)
end

-- 几个活动的基本信息
function OlderNewServerLayer:requestActivityInfo( callback )
    LoadingWait:begin(self)
    HttpRequest("OldPlayerNewServer", "GetInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mData = retVal.Value
            if callback then
                callback()
            end
        end
    end)
end

-- 领取奖励
function OlderNewServerLayer:requestGetLevelReward( id,callback )
    LoadingWait:begin(self)
    HttpRequest("OldPlayerNewServer", "ReceiveLvReward", {id}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mData.Reward.ReceiveLvStr = retVal.Value.reciveLvList
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            if callback then
                callback()
            end
        end
    end)
end

-- 兑换
function OlderNewServerLayer:requestExchangeItem( id,callback )
    LoadingWait:begin(self)
    HttpRequest("OldPlayerNewServer", "ItemExchange", {id}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mData.Exchange.ReceiveExchangeStr = retVal.Value.ReceiveExchangeStr
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            if callback then
                callback()
            end
        end
    end)
end

-- 钻石回馈
function OlderNewServerLayer:requestGetDiamond( callback )
    LoadingWait:begin(self)
    HttpRequest("OldPlayerNewServer", "ReceiveDoubleDomain", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 设置领取状态
            self.mData.OldPlayerInfo.IsReceive = true
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            if callback then
                callback()
            end
        end
    end)
end

return OlderNewServerLayer