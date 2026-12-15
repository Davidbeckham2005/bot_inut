--[[
    文件名：LimitthebountyLayer.lua
    描述： 限时赏金界面
    创建人：yejiyun
    创建时间：2016.5.12
-- ]]

--每一行的物品数
local numX = 4
local LimitthebountyLayer = class("LimitthebountyLayer", function(params)
	local layer
    layer = require("Common.ModalColorLayer").new({
        bgImage = "xssj_1.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
        	else
            	layer:removeFromParent()
       		end
        end
    })
    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)
    return layer
end)

function LimitthebountyLayer:ctor(params)
	self.mReceiveLv = 0 --领取等级
	self.mReturnCallFunc = params and params.returnCallback --回调函数

 	self:createUI()
end

function LimitthebountyLayer:onEnter()
    self:requestInfo()
end

function LimitthebountyLayer:createUI()
    self.mCloseButton:setPosition(cc.p(1050,590))

    local tempLabel = ui.newLabel({
        text        = TR("限时时间内,升级到对应等级就可领取丰厚奖励~~"),
        color       = ColorList.ccBlue,
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
        dimensions  = cc.size(770,0)
    })
    tempLabel:setPosition(cc.p(self.mBgSize.width / 2,525))
    self.mBgSprite:addChild(tempLabel)

    self.mCountDownLab = ui.newLabel({
        text        = TR("倒计时:00:00:00"),
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    self.mCountDownLab:setPosition(cc.p(800,525))
    self.mBgSprite:addChild(self.mCountDownLab)

    self.mListViewSize = cc.size(930,440)
    self.mCellSize     = cc.size(930,130)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(false)
    self.mListView:setTouchEnabled(true)
    self.mListView:setContentSize(self.mListViewSize)
    self.mListView:setPosition(cc.p(103,65))
    self.mBgSprite:addChild(self.mListView)

    self:loadListViewData()
end

function LimitthebountyLayer:loadListViewData( ... )
    local function getReceviceStatus( recevieLv )
        if recevieLv < self.mReceiveLv then
            return 2
        elseif NetworkResData:getPlayerInfo().Lv >= recevieLv and recevieLv >= self.mReceiveLv then
            return 1
        else
            return 0
        end
    end

    local function cellForListView( data )
        local layout = ccui.Layout:create()
        layout:setContentSize(self.mCellSize)

        local lvBgSprite = ui.newSprite("c_60.png")
        lvBgSprite:setPosition(cc.p(90,self.mCellSize.height / 2))
        lvBgSprite:setScale(0.8)
        layout:addChild(lvBgSprite)

        local lvLabel = ui.newLabel({
            text        = string.format(TR("%d级"),data.receiveLV),
            color       = cc.c3b(181,244,58),
            font        = _FONT_PANGWA,
            size        = 30,
            needOutLine = true,
        })
        lvLabel:setPosition(cc.p(80,self.mCellSize.height / 2))
        layout:addChild(lvLabel)

        local rewardGift = AnalysisStrResList(data.reward)
        local startPoint = cc.p(200,self.mCellSize.height / 2)

        local rewardList = ccui.ListView:create()
        rewardList:setDirection(ccui.ScrollViewDir.horizontal)
        rewardList:setBounceEnabled(false)
        rewardList:setTouchEnabled(table.maxn(rewardGift) > 5)
        rewardList:setContentSize(cc.size(620,self.mCellSize.height))
        rewardList:setPosition(cc.p(160,0))
        layout:addChild(rewardList)

        for i,v in ipairs(rewardGift) do
            local cardSprite = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                isTouch         = true,
                cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eName,CardShowAttr.eHeroRace,CardShowAttr.eNum},
            })
            cardSprite:setContentSize(cc.size(120,80))
            rewardList:pushBackCustomItem(cardSprite)
            
            --cardSprite:setOpacity(0)
            --cardSprite:runAction(cc.Sequence:create(cc.DelayTime:create(0.15*i),cc.FadeIn:create(0.15)))
        end

        local normalImage = "c_7.png"
        local text = TR("领取")
        local status = getReceviceStatus(data.receiveLV)
        if status == 2 then
            normalImage = "c_7.png"
            text = TR("已领取")
        elseif status == 0 then
            normalImage = "c_77.png"
            text = TR("去冒险")
        end

        local reciveBtn = ui.newButton({
            normalImage = normalImage,
            text = text,
            fontSize = 26,
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(580, 60),
            clickAction = function()
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)
                    if eventId == 273 then
                        GuideMng:addGuideOrdinal(otherGuideId)
                        self:executeGuide()
                    end
                end

                local status = getReceviceStatus(data.receiveLV)
                if status == 2 then
                    ui.showFlashView({parent = self,text = TR("你已经领取了奖励")})
                elseif status == 0 then
                    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal))
                else
                    self:requestReceiveReward()
                end
            end,
        })
        reciveBtn:setScale(0.8)
        reciveBtn:setPosition(cc.p(850,self.mCellSize.height / 2))
        layout:addChild(reciveBtn)

        if tolua.isnull(self.mReceiveRewardBtn) and status == 1 then
            self.mReceiveRewardBtn = reciveBtn
        end

        if status == 1 then
            local effectNode = ui.newEffect{
                parent      = reciveBtn,
                effectName  = "effect_ui_shouchong",
                position    = cc.p(reciveBtn:getContentSize().width * 0.5, reciveBtn:getContentSize().height * 0.5 + 1),
                loop        = true,
                endRelease  = false,
            }
            effectNode:setScale(0.8)
        end

        return layout
    end

    self.mReceiveRewardBtn = nil
    self.mListView:removeAllItems()

    local tempTab = {}
    for i,v in ipairs(LimitthebountyModel.items) do
         table.insert(tempTab,v)
    end

    local lv = NetworkResData:getPlayerInfo().Lv 
    table.sort(tempTab,function ( l,r )
        if lv >= l.receiveLV and l.receiveLV >= self.mReceiveLv and lv >= r.receiveLV and r.receiveLV >= self.mReceiveLv then
            return l.receiveLV < r.receiveLV
        elseif lv >= l.receiveLV and l.receiveLV >= self.mReceiveLv then
            return true
        elseif lv >= r.receiveLV and r.receiveLV >= self.mReceiveLv then
            return false
        elseif l.receiveLV >= self.mReceiveLv and r.receiveLV >= self.mReceiveLv then
            return l.receiveLV < r.receiveLV
        elseif l.receiveLV < self.mReceiveLv and r.receiveLV < self.mReceiveLv then
            return l.receiveLV < r.receiveLV
        else
            return l.receiveLV > self.mReceiveLv
        end
    end)

    for i,v in ipairs(tempTab) do
        local item = cellForListView(v)
        if not tolua.isnull(item) then
            self.mListView:pushBackCustomItem(item)
        end
    end
end

--刷新界面
function LimitthebountyLayer:refreshView( value )
    for k,v in pairs(LimitthebountyModel.items) do
        if v.triggerLV == value.TriggerLv then
            self.mReceiveLv = v.receiveLV
            break
        end
    end

    if value.EndDate then
        self.mEndData = value.EndDate

        schedule(self.mCountDownLab,function ( ... )
        local countDown = self.mEndData - NetworkResData:getCurrentTime()
            if countDown <= 0 then
                self.mCountDownLab:stopAllActions()
                ui.showFlashView({parent = nil,text = TR("活动已结束!")})
                self:removeFromParent()
                return
            end
            self.mCountDownLab:setString(string.format(TR("倒计时:%s"),formatTime(countDown)))
        end,1)
    end

    self:loadListViewData()
end

--请求消息
function LimitthebountyLayer:requestInfo()
	LoadingWait:begin(self)
	HttpRequest("Limitthebounty", "GetInfo", {}, function(result)
		LoadingWait:ends()
        self:responseInfo(result)
    end)
end

--请求消息回复
function LimitthebountyLayer:responseInfo(result)
	if result and result.Status == 0 then
		self:refreshView(result.Value)
        self:executeGuide()
	end
end

--请求获得奖励
function LimitthebountyLayer:requestReceiveReward()
	LoadingWait:begin(self)
	HttpRequest("Limitthebounty", "ReceivedReward", {}, function(result)
		LoadingWait:ends()
        self:responseReceiveReward(result)
    end)
end

--请求获得奖励回复
function LimitthebountyLayer:responseReceiveReward(result)
    local function check( )
        if NetworkResData:getLimitedBountyTriggerLv() > 0 then
            self:requestInfo()
        else
            if self.mReturnCallFunc then
                self.mReturnCallFunc(self)
            else
                self:removeFromParent()
            end
        end
    end

    if result and result.Status == 0 then
        if next(result.Value.BaseGetGameResourceList) then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
     	end
        check()
    end
end

function LimitthebountyLayer:executeGuide()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if not tolua.isnull(self.mGuideLayer) then
            self.mGuideLayer:removeFromParent()
        end
        if eventId == 273 then
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID          = eventId,
                getCrystalRectCb = function ()
                    return getControlWorldSpaceRect(self.mReceiveRewardBtn)
                end,
                getClickRectCb   = function ()
                    return getControlWorldSpaceRect(self.mReceiveRewardBtn)
                end,
                getHintPosCb     = function()
                    return cc.p(display.cx + 100 * Adapter.MinScale, display.cy - 90 * Adapter.MinScale)
                end,
                nextStepCb       = function()
                    end,
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        elseif eventId == 275 then
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID          = eventId,
                getCrystalRectCb = function ()
                    return getControlWorldSpaceRect(self.mCloseButton)
                end,
                getClickRectCb   = function ()
                    return getControlWorldSpaceRect(self.mCloseButton)
                end,
                getHintPosCb     = function()
                    return cc.p(display.cx + 100 * Adapter.MinScale, display.cy - 90 * Adapter.MinScale)
                end,
                nextStepCb       = function()
                    end,
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    else
        if not tolua.isnull(self.mGuideLayer) then
            self.mGuideLayer:removeFromParent()
        end
    end
end

return LimitthebountyLayer
