--[[
    文件名：TimeSpikeLayer.lua
    描述： 限时秒杀界面
    创建人：yejiyun
    创建时间：2016.5.13
-- ]]

local TimeSpikeLayer = class("TimeSpikeLayer", function(params)
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "xshd_78.png",     
        closeBtnImage = "c_15.png",
        closeBtnPos = cc.p(890, 400),      
        returnAction = function()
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

function TimeSpikeLayer:ctor(params)
	--界面数据
	self.mEndTime = 0  	--结束时间
	self.mGoodsData = {} 	--奖励物品
	self.mItemIndex = 1    --活动索引 
	self.mReceiveMoney = 0      --已充值数
	self.mMoneyNum = 0		--所需充值数
	self.mDiamondNum = 0		--购买所需钻石数
    self.mGiveDiamondNum = 0   --充值赠送的钻石数 
	self.mReturnCallFunc = params and params.returnCallback  --回调函数
 	--创建界面
 	self:createUI()
end

function TimeSpikeLayer:onExit()

end

function TimeSpikeLayer:onEnterTransitionFinish()
	if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
        --请求消息
        self:requestInfo()
    end
end

function TimeSpikeLayer:createUI()
	--重置背景图位置
	self.mBgSprite:setPosition(Adapter.AutoPos(530, 385))
	--消息来以后创建的控件的容器
	self.mWidgetContainer = ccui.Widget:create()
	self.mWidgetContainer:setAnchorPoint(cc.p(0, 0))
	self.mWidgetContainer:setPosition(cc.p(0, 0))
	self.mBgSprite:addChild(self.mWidgetContainer)
end

--创建物品列表
function TimeSpikeLayer:createGoodsScrollView(viewSize)
	local goodsScrollView = ccui.ScrollView:create()
	goodsScrollView:setDirection(ccui.ScrollViewDir.horizontal)
	goodsScrollView:setBounceEnabled(true)
	goodsScrollView:setTouchEnabled(true)
	goodsScrollView:setContentSize(viewSize)
	goodsScrollView:setAnchorPoint(cc.p(0.5, 0.5))
	goodsScrollView:setPosition(cc.p(560, 210))
	return goodsScrollView
end

--创建所有物品
function TimeSpikeLayer:createGoods(viewSize)
	local cardSize = cc.size(92, 92)
	local layoutSize = cc.size(140, viewSize.height)
	for i = 1, #self.mGoodsData do
		if self.mGoodsData[i] then 
			local cardNode = self:creatGoodsItem(self.mGoodsData[(i) ], {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName})
			local layout = self:createLayout(layoutSize)
			local posX = (layoutSize.width - cardSize.width) / 2 
			local posY = (layoutSize.height - cardSize.height + 20) / 2 
			cardNode:setPosition(cc.p(posX, posY))
			layout:addChild(cardNode)
			layout:setPosition(cc.p(layoutSize.width * (i - 1), 0))
			self.mGoodsScrollView:addChild(layout)
		end
	end
	local innerWidth = (#self.mGoodsData) * layoutSize.width
	self.mGoodsScrollView:setInnerContainerSize(cc.size(math.max(innerWidth, viewSize.width), viewSize.height))
end

--一个物品的容器
function TimeSpikeLayer:createLayout(layoutSize)
	local layout = ccui.Layout:create()
	layout:setContentSize(layoutSize)
	layout:setAnchorPoint(cc.p(0, 0))
	return layout
end

--创建一个物品
function TimeSpikeLayer:creatGoodsItem(data, showAttr)
	local cardNode = createCardNode({
        resourceTypeSub = data.resourcetypeSub,
        modelId = data.modelId,
        num = data.count,
        isTouch = true,
        cardShowAttrs = showAttr
    })
	cardNode:setAnchorPoint(cc.p(0, 0))
	return cardNode
end

--计算获得当前是第几个活动
function TimeSpikeLayer:getItemIndex(triggerLv)
 	local player = NetworkResData:getPlayerInfo()
 	for i = 1 ,TimespikeModel.items_count do
    	if TimespikeModel.items and TimespikeModel.items[i] and TimespikeModel.items[i].triggerLV and triggerLv >= TimespikeModel.items[i].triggerLV then 
    		self.mItemIndex = i
    	end
   	end	
end

--重新加载界面的数据
function TimeSpikeLayer:loadData(triggerLv)
	self:getItemIndex(triggerLv)
	self.mGoodsData = {}
	self.mMoneyNum = TimespikeModel.items and TimespikeModel.items[self.mItemIndex] and TimespikeModel.items[self.mItemIndex].receiveCondition or 0 	--充值花费
	self.mDiamondNum = TimespikeModel.items and TimespikeModel.items[self.mItemIndex] and (tonumber(TimespikeModel.items[self.mItemIndex].buyPrice)) or 0 	--花费钻石数
    self.mGiveDiamondNum = TimespikeModel.items and TimespikeModel.items[self.mItemIndex] and (tonumber(TimespikeModel.items[self.mItemIndex].des)) or 0  --充值赠送钻石数
	if TimespikeModel.items and TimespikeModel.items[self.mItemIndex] and TimespikeModel.items[self.mItemIndex].reward then
		local reward = {}
		reward = AnalysisStrResList(TimespikeModel.items[self.mItemIndex].reward)
		for j = 1, #reward do
			table.insert(self.mGoodsData, reward[j])  
		end 
	end
end

--刷新界面
function TimeSpikeLayer:refreshView()
	--清空组件
	self.mWidgetContainer:removeAllChildren()

	--充值按钮
	self.mRechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text = TR("立即充值"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(430, 80),
        clickAction = function()
            self:onBtnRecharge()
        end,
    })
	self.mWidgetContainer:addChild(self.mRechargeBtn)

	--购买按钮
	self.mBuyBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("购买"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(680, 80),
        clickAction = function()
            self:onBtnBuy()
        end,
    })
	self.mWidgetContainer:addChild(self.mBuyBtn)

	--剩余时间
    self.mLeftTimeLable = ui.newLabel{
        text = "{FBFE00}",
        size = 22,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGold,
        font = _FONT_DEFAULT,
    }
    self.mLeftTimeLable:setPosition(cc.p(540, 310))
    local strLeftTime = string.format("%s%s%s", TR("剩余时间:"), ColorList.green, formatTime(self.mEndTime - NetworkResData:getCurrentTime()))
    self.mLeftTimeLable:setString(strLeftTime)
    self.mWidgetContainer:addChild(self.mLeftTimeLable)
   
    local posX = 310
    local tempSprite = ui.newSprite("xshd_93.png")
    tempSprite:setAnchorPoint(cc.p(0,0.5))
    tempSprite:setPosition(cc.p(posX,350))
    self.mWidgetContainer:addChild(tempSprite)

    posX = posX + tempSprite:getContentSize().width + 5
    --所需充值金额
    self.mMoneyNumLable = ui.newLabel{
        text = string.format("%d", self.mMoneyNum),
        size = 38,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGold,
        font = _FONT_PANGWA,
    }
    self.mMoneyNumLable:setAnchorPoint(cc.p(0,0.5))
    self.mMoneyNumLable:setPosition(cc.p(posX, 350))
    self.mWidgetContainer:addChild(self.mMoneyNumLable)

    posX = posX + self.mMoneyNumLable:getContentSize().width + 5

    tempSprite = ui.newSprite("xshd_94.png")
    tempSprite:setAnchorPoint(cc.p(0,0.5))
    tempSprite:setPosition(cc.p(posX,350))
    self.mWidgetContainer:addChild(tempSprite)

	--赠送钻石数
    --self.mGiveDiamondNumLable = ui.newLabel{
    --	text = string.format("%d", self.mGiveDiamondNum),
    --    size = 38,
    --    needOutLine = true,
    --    align = ui.TEXT_ALIGN_CENTER,
    --    color = ColorList.ccGold,
    --    font = _FONT_PANGWA,
    --}
    --self.mGiveDiamondNumLable:setVisible(false)
    --self.mGiveDiamondNumLable:setPosition(cc.p(680, 350))
    --self.mWidgetContainer:addChild(self.mGiveDiamondNumLable)

    --充值提示
    local labelText 
    if self.mReceiveMoney >= self.mMoneyNum then 
    	labelText = string.format("%s", TR("已充值成功，可立即购买"))
    else
    	local moneyOffest = self.mMoneyNum - self.mReceiveMoney 
    	labelText = string.format("%s%s%d%s%s%s%d%s%s", TR("当前已充值"), ColorList.green, self.mReceiveMoney, ColorList.gold, TR(", 再充值"), ColorList.green, moneyOffest, ColorList.gold, TR("即可购买"))
    end
    self.mRechargeLable = ui.newLabel{
    	text = labelText,
        size = 20,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGold,
        font = _FONT_DEFAULT,
    }
    self.mRechargeLable:setPosition(cc.p(550, 30))
    self.mWidgetContainer:addChild(self.mRechargeLable)
    
    --所需钻石数
    local imageStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
    self.mDiamondNumLable = ui.newLabel{
    	text = string.format("{%s}{FFFFFF}%d" , imageStr, self.mDiamondNum),
        size = 22,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        font = _FONT_DEFAULT,
    }
    self.mDiamondNumLable:setPosition(cc.p(810, 85))
    self.mWidgetContainer:addChild(self.mDiamondNumLable)

	--物品列表
	self.mGoodsScrollView = self:createGoodsScrollView(cc.size(490, 140))
	self.mWidgetContainer:addChild(self.mGoodsScrollView)
	self:createGoods(self.mGoodsScrollView:getContentSize())
   
end

--充值操作
function TimeSpikeLayer:onBtnRecharge()
    game.replaceScene(require("Store.RechargeScene").new(function()
        local scene = require("Home.HomeScene").new()
        local layer 
        layer = require("TimedActivity.TimeSpikeLayer").new({
            returnCallback = function(layer)
                scene:refreshPage()
                layer:removeFromParent()
            end,
            })
        scene:addChild(layer)
        game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
    end), "CCtransitionCrossFade", 0.3)
end

--购买操作
function TimeSpikeLayer:onBtnBuy()
	if self.mReceiveMoney >= self.mMoneyNum then 
		if NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) >= self.mDiamondNum then 
			self:requestBuy()
		else
			ShowBuyDiamondHint()
		end
	else
		 ui.showFlashView({text = string.format(TR("当前充值金额不足，还需充值%d"), self.mMoneyNum - self.mReceiveMoney)})
	end
end

--请求消息
function TimeSpikeLayer:requestInfo()
    LoadingWait:begin(self)
	HttpRequest("Timespike", "GetInfo", {}, function(result)
        LoadingWait:ends()
        self:responseInfo(result)
    end)
end

--请求消息回复
function TimeSpikeLayer:responseInfo(result)
	if result and result.Status == 0 then 
		self.mEndTime = tonumber(result.Value.EndDate)
		if self.mEndTime - NetworkResData:getCurrentTime() > 0 then 
			self.mReceiveMoney = result.Value.ReceiveMoney
	   	 	self:loadData(result.Value.TriggerLv)
			self:refreshView()
			if self.mLeftTimeLable then 
		        schedule(self.mLeftTimeLable, function()
		      		if self.mLeftTimeLable then 
		      			if self.mEndTime - NetworkResData:getCurrentTime() <= 0 then 
		           	 		if self.mReturnCallFunc then 
			        			self.mReturnCallFunc(self)
			        		else
			     				self:removeFromParent()
			        		end
		        		else
    		        		local strLeftTime = string.format("%s%s%s", TR("剩余时间:"), ColorList.green, formatTime(math.round(self.mEndTime - NetworkResData:getCurrentTime())))
                            self.mLeftTimeLable:setString(strLeftTime)
		        		end
		        	end
		        end, 1)
		    end
	    else
			if self.mReturnCallFunc then 
        		self.mReturnCallFunc(self)
	        else
	     		self:removeFromParent()
	        end
	    end
	end
end

--请求购买
function TimeSpikeLayer:requestBuy()
    LoadingWait:begin(self)
	HttpRequest("Timespike", "ReceivedReward", {}, function(result)
        LoadingWait:ends()
        self:responseBuy(result)
    end)
end

--请求购买回复
function TimeSpikeLayer:responseBuy(result)
    if result and result.Status == 0 then
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
     	end
     	if NetworkResData:getTimedSpikeTriggerLv() > 0 then 
     		self:requestInfo()
     	else
     		if self.mReturnCallFunc then 
        		self.mReturnCallFunc(self)
        	else
     			self:removeFromParent()
        	end
     	end
    end
end

return TimeSpikeLayer
