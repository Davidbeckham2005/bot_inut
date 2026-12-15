--[[
-- 	文件名：TimedMountExchangeLayer.lua
-- 	描述：显示飞行器兑换
-- 	创建人：yuechunlin
-- 	创建时间：2017.01.18
--]]

local TagType = {
	eMount = 1,
	eMountSkill = 2,
}

local Ctrl = require("Common.Ctrl")

local TimedMountExchangeLayer = class("TimedMountExchangeLayer", function ( args )
	return Ctrl.newNode()
end)

function TimedMountExchangeLayer:ctor( args )
	self.mArgs = args
	self.mSize = args.size

	self.mCurrSelected = TagType.eMount
	-- 兑换信息
	self.mExchangeInfo = {}
	self.mActivityInfo = {}

	self:createUI()
	self:requestBaseInfo()
end

function TimedMountExchangeLayer:createUI( ... )
	-- 活动时间小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, self.mSize.height - 20)
    self:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 24,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 50, self.mSize.height - 20)
    self:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(190, 36))
    timeSprite:align(display.LEFT_CENTER, 200, self.mSize.height - 20)
    self:addChild(timeSprite)

    -- 倒计时
    self.mCountDownLab = ui.newLabel({
        text  		= "",
        font  		= _FONT_PANGWA,
        color 		= ColorList.ccBlue,
        size  		= 24,
        needOutLine = true,
    })
    self.mCountDownLab:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(self.mCountDownLab)

    local timeSpot1 = ui.newSprite("jchd_4.png")
    timeSpot1:align(display.LEFT_CENTER, 30, self.mSize.height - 60)
    self:addChild(timeSpot1)

    local descLabel = ui.newLabel({
		text 		= TR("活动期间,每充值1元获得1积分,活动结束清零"),
		font 		= _FONT_PANGWA,
		color 		= ColorList.ccGold,
		size 		= 24,
		needOutLine = true,
	})
	descLabel:setAnchorPoint(cc.p(0, 0.5))
	descLabel:setPosition(cc.p(50,self.mSize.height - 60))
	self:addChild(descLabel,5)

	local timeSpot2 = ui.newSprite("jchd_4.png")
    timeSpot2:align(display.LEFT_CENTER, 30, self.mSize.height - 100)
    self:addChild(timeSpot2)

    self.mScoreLabel = ui.newLabel({
    	text 		= TR("积分:").."#00FF000",
    	font 		= _FONT_PANGWA,
    	color 		= ColorList.ccGold,
    	size 		= 24,
    	needOutLine = true,
    })
    self.mScoreLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mScoreLabel:setPosition(cc.p(50, self.mSize.height - 100))
    self:addChild(self.mScoreLabel)

	-- 规则按钮
    local ruleBtn = ui.newButton{
        normalImage = "zh_4.png",
        position    = cc.p(self.mSize.width - 250, self.mSize.height - 30),
        clickAction = function()
        	require("Data.Rule")
            ui.showRole(RuleDescription.eTimedMountExchange.desInfor)
        end,
    }
    self:addChild(ruleBtn)

    local chargeBtn = ui.newButton({
    	normalImage = "c_77.png",
		text 		= TR("立即充值"),
		fontSize    = 26,
		position    = cc.p(self.mSize.width - 100,self.mSize.height - 30),
		clickAction = function ( ... )
			self.mArgs.rechargeHandler()
		end,
    })
    self:addChild(chargeBtn)

    self:createListView()
end

function TimedMountExchangeLayer:createListView( ... )
    local bgFrame = ui.newScale9Sprite("xshd_3.png")
    bgFrame:setContentSize(cc.size(self.mSize.width - 30, self.mSize.height - 200))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    self.mListSize = cc.size(self.mSize.width - 40, self.mSize.height - 210)
    self.mCellSize = cc.size(self.mListSize.width, 140)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(self.mListSize)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setPosition(cc.p(10, 5))
    bgFrame:addChild(self.mListView)

    local tabView = require("Common.TabView").new({
        normalImage   = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  	  = cc.size(0, 0),
        default 	  = self.mCurrSelected,
        tabAlign      = 4,
        tabList 	  = {
            {tag = TagType.eMount, text = TR("精灵兑换")},
            {tag = TagType.eMountSkill, text = TR("技能兑换")}
        },
        cellHandler = function ( parent, tag )
        	if tag == self.mCurrSelected then
        		return
        	end
        	self.mCurrSelected = tag

        	self:refreshLayer()
        end,
    })
    tabView:setPosition(cc.p(15, self.mSize.height - 201))
    bgFrame:addChild(tabView)
end

function TimedMountExchangeLayer:refreshLayer( )
	self:reloadListData()
	self.mCountDownLab:stopAllActions()

	if self.mActivityInfo then
		self.mScoreLabel:setString(string.format(TR("积分:#00FF00%d"),self.mActivityInfo.Score))
		schedule(self.mCountDownLab,function ( ... )
    		if self.mActivityInfo and self.mActivityInfo.ShowEndDate then
    			local timeVal = self.mActivityInfo.ShowEndDate - NetworkResData:getCurrentTime()
    			if timeVal < 0 then
    				self.mCountDownLab:stopAllActions()
    				ui.showFlashView({text = TR("活动已结束")})
    			else
    				self.mCountDownLab:setString(formatTime(timeVal))
    			end
    		end
    	end,1)
    else
    	ui.showFlashView({text = TR("活动已结束")})
    end
end

function TimedMountExchangeLayer:reloadListData( ... )
	local function cellForListView( data )
		local layout = ccui.Layout:create()
		layout:setContentSize(self.mCellSize)

		local lineSprite = ui.newScale9Sprite("c_19.png")
		lineSprite:setContentSize(cc.size(self.mCellSize.width * 0.9, 6))
		lineSprite:setPosition(cc.p(self.mCellSize.width / 2, 3))
		layout:addChild(lineSprite)

		local exchangeModel = GoddomainMountModel.items[data.TargetMountModelId]
		local needModel = GoddomainMountModel.items[data.BaseMountModelId]

		local needCard = require("Common.CardNode").new()
		needCard:setCardData({
			isBigCard 		= false,
			resourceTypeSub = ResourcetypeSub.ePvpMagic,
            modelId         = data.BaseMountModelId,
            cardShowAttrs   = {CardShowAttr.eBorder},
		})
		needCard:setPosition(cc.p(60, 85))
		layout:addChild(needCard)

		local needCardName = ui.newLabel({
			text 		= needModel.name,
			color 		= GetColorByColorLv(needModel.colorLv, 1),
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 24,
		})
		needCardName:setPosition(cc.p(60, 25))
		layout:addChild(needCardName)

		local tempSprite = ui.newSprite("syzb_48.png")
		tempSprite:setPosition(cc.p(170, 85))
		tempSprite:setScale(1.5)
		layout:addChild(tempSprite)

		local priceInfo = {
			{
				text = string.format(TR("#00FF00%d"), data.Price * data.Discount),
				point = cc.p(250, 90),
			},
			{
				text = TR("积分"),
				point = cc.p(250, 60)
			},
		}

		for i,v in ipairs(priceInfo) do
			local tempLabel = ui.newLabel({
				text 			= v.text,
				font 			= _FONT_PANGWA,
				needOutLine 	= true,
				size 			= 24,
			})
			tempLabel:setPosition(v.point)
			layout:addChild(tempLabel)
		end

		local arrowSprite = ui.newSprite("c_29.png")
		arrowSprite:setPosition(cc.p(330, 85))
		layout:addChild(arrowSprite)

		local exchangeCard = require("Common.CardNode").new()
		exchangeCard:setCardData({
			isBigCard 		= false,
			resourceTypeSub = ResourcetypeSub.ePvpMagic,
            modelId         = data.TargetMountModelId,
            cardShowAttrs   = {CardShowAttr.eBorder},
		})
		exchangeCard:setPosition(cc.p(450, 85))
		layout:addChild(exchangeCard)

		local exchangeCardName = ui.newLabel({
			text 		= exchangeModel.name,
			color 		= GetColorByColorLv(exchangeModel.colorLv, 1),
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 24,
		})
		exchangeCardName:setPosition(cc.p(450, 25))
		layout:addChild(exchangeCardName)

		local exchangeBtn = ui.newButton({
			normalImage = "c_76.png",
			text 		= data.IsHaveTargetMount == 1 and TR("已获得") or TR("兑 换"),
			clickAction = function ( ... )
				if self.mActivityInfo.Score < data.Discount * data.Price then
					ui.showFlashView({text = TR("积分不足")})
				elseif data.IsHaveTargetMount == 1 then
					ui.showFlashView({text = string.format(TR("你已经拥有了%s%s"),GetColorByColorLv(exchangeModel.colorLv, 2),exchangeModel.name)})
				elseif data.IsHaveBaseMount == 0 then
					ui.showFlashView({text = string.format(TR("你还没有%s%s"),GetColorByColorLv(needModel.colorLv, 2),needModel.name)})
				else
					self:requestExchange(data.ExchangeId)
				end
			end
		})
		exchangeBtn:setPosition(cc.p(660, 85))
		layout:addChild(exchangeBtn)

		return layout
	end

	local function cellForListView_MountSkill( data )
		local layout = ccui.Layout:create()
		layout:setContentSize(self.mCellSize)

		local lineSprite = ui.newScale9Sprite("c_19.png")
		lineSprite:setContentSize(cc.size(self.mCellSize.width * 0.9, 6))
		lineSprite:setPosition(cc.p(self.mCellSize.width / 2, 3))
		layout:addChild(lineSprite)

		local rewardList = ccui.ListView:create()
        rewardList:setDirection(ccui.ScrollViewDir.horizontal)
        rewardList:setBounceEnabled(true)
        rewardList:setTouchEnabled(true)
        rewardList:setPosition(cc.p(40, 5))
        rewardList:setContentSize(cc.size(410, 140))
        rewardList:setPropagateTouchEvents(true)
        layout:addChild(rewardList)

        for i, v in ipairs(data.Reward) do
            local card = createCardNode({
                resourceTypeSub = v.ResourceTypeSub, 
                modelId         = v.ModelId, 
                num             = v.Count,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch         = true
            })
            card:setScale(0.9)

            rewardList:pushBackCustomItem(card)
        end

        local tempLabel = ui.newLabel({
        	text 		= TR("价格"),string.format(TR("价格\n#00FF00%d#FFFFFF积分"), data.Price * data.Discount),
        	font 		= _FONT_PANGWA,
        	needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(470, self.mCellSize.height * 0.65))
        layout:addChild(tempLabel)

        tempLabel = ui.newLabel({
        	text 		= string.format(TR("#00FF00%d#FFFFFF积分"), data.Price * data.Discount),
        	font 		= _FONT_PANGWA,
        	needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(470, self.mCellSize.height * 0.45))
        layout:addChild(tempLabel)

        local exchangeBtn = ui.newButton({
			normalImage = "c_76.png",
			text 		= TR("购买"),
			clickAction = function ( ... )
				if self.mActivityInfo.Score < data.Discount * data.Price then
					ui.showFlashView({text = TR("积分不足")})
				else
					self:requestBuyChip(data.BuyId)
				end
			end
		})
		exchangeBtn:setPosition(cc.p(660, 85))
		layout:addChild(exchangeBtn)

		return layout
	end

	local func = {
		[TagType.eMount] = cellForListView,
		[TagType.eMountSkill] = cellForListView_MountSkill
	}

	self.mListView:removeAllItems()

	for i,v in ipairs(self.mExchangeInfo[self.mCurrSelected]) do
		local tempItem = func[self.mCurrSelected](v)
		if not tolua.isnull(tempItem) then
			self.mListView:pushBackCustomItem(tempItem)
		end
	end
end

function TimedMountExchangeLayer:requestBaseInfo( ... )
	LoadingWait:begin(self)
	HttpRequest("TimedMountExchange","GetInfo",{},function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	dump(retVal.Value)
        	self.mActivityInfo = retVal.Value.ActivityInfo

        	self.mExchangeInfo[TagType.eMount] = retVal.Value.MountExchangeInfo
        	self.mExchangeInfo[TagType.eMountSkill] = retVal.Value.ChipBuyInfo

        	self:refreshLayer()
        end
    end)
end

function TimedMountExchangeLayer:requestExchange( id )
	LoadingWait:begin(self)
	HttpRequest("TimedMountExchange","Exchange",{id},function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	self.mActivityInfo = retVal.Value.ActivityInfo
        	self.mExchangeInfo[TagType.eMount] = retVal.Value.MountExchangeInfo

        	self:refreshLayer()

        	ui.showFlashView({text = TR("兑换成功~~")})
        end
    end)
end

function TimedMountExchangeLayer:requestBuyChip( id )
	LoadingWait:begin(self)
	HttpRequest("TimedMountExchange", "BuyChip", {id}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	self.mActivityInfo = retVal.Value.ActivityInfo

        	self.mExchangeInfo[TagType.eMount] = retVal.Value.MountExchangeInfo
        	self.mExchangeInfo[TagType.eMountSkill] = retVal.Value.ChipBuyInfo

        	self:refreshLayer()

        	ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
        end
    end)
end

return TimedMountExchangeLayer