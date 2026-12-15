--[[
-- 文件名：TimedMoneyTreeLayer.lua
-- 描述：摇钱树
-- 创建人：yuechunlin
-- 创建时间：2016.11.29
--]]

local randomPoint = {
	cc.p(85,300),
	cc.p(170,400),
	cc.p(480,310),
	cc.p(320,370),
	--cc.p(300,460),
	cc.p(230,250),
	--cc.p(430,440),
}

local Ctrl = require("Common.Ctrl")

local TimedMoneyTreeLayer = class("TimedMoneyTreeLayer",function ( ... )
	return Ctrl.newNode()
end)

function TimedMoneyTreeLayer:ctor( params )
	self.params = params

	self.mSize = params.size

	self:createUI()

	self:requestBaseInfo()
end

function TimedMoneyTreeLayer:createUI( )
	local descBgSprite = ui.newSprite("c_233.png")
	descBgSprite:setPosition(cc.p(300,self.mSize.height - 25))
	descBgSprite:setScaleY(0.3)
	self:addChild(descBgSprite, 5)

	local descLabel = ui.newLabel({
		text 		= TR("招财进宝:每次可随机获得金币,钻石,道具.."),
		font 		= _FONT_PANGWA,
		size 		= 24,
		color 		= cc.c3b(182,232,61),
		needOutLine = true,
	})
	descLabel:setPosition(cc.p(300,self.mSize.height - 25))
	self:addChild(descLabel,5)

	-- 规则按钮
    local ruleBtn = ui.newButton{
        normalImage = "zh_4.png",
        position    = cc.p(self.mSize.width - 240, self.mSize.height - 90),
        clickAction = function()
        	require("Data.Rule")
            ui.showRole(RuleDescription.eTimedMoneyTree.desInfor)
        end,
    }
    self:addChild(ruleBtn,10)

	 -- 活动时间小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, self.mSize.width - 185, self.mSize.height - 25)
    self:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 25,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, self.mSize.width - 160, self.mSize.height - 25)
    self:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(190, 36))
    timeSprite:align(display.LEFT_CENTER, self.mSize.width - 180, self.mSize.height - 70)
    self:addChild(timeSprite)

    -- 倒计时
    self.mCountDownLab = ui.newLabel({
        text  		= "",
        font  		= _FONT_PANGWA,
        color 		= ColorList.ccBlue,
        size  		= 25,
        needOutLine = true,
    })
    self.mCountDownLab:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(self.mCountDownLab)

    schedule(self.mCountDownLab,function ( ... )
    	if self.params and self.params.endDate then
    		local timeVal = self.params.endDate - NetworkResData:getCurrentTime()
    		if timeVal < 0 then
    			self.mCountDownLab:stopAllActions()
    			ui.showFlashView({text = TR("活动已结束")})
    		else
    			self.mCountDownLab:setString(formatTime(timeVal))
    		end
    	end
    end,1)

    -- 招财的时候消耗
    --self.mOneCostNode = ui.newLabel({
    --    text 		= string.format("{%s}%d", "yqs_01.png", 1),
    --    font    	= _FONT_PANGWA,
    --    needOutLine = true,
    --})
    --self.mOneCostNode:setPosition(cc.p(self.mSize.width * 0.4, 95))
    --self:addChild(self.mOneCostNode, 5)
--
    --self.mTenCostNode = ui.newLabel({
    --    text 		= string.format("{%s}%d", "yqs_01.png", 10),
    --    font    	= _FONT_PANGWA,
    --    needOutLine = true,
    --})
    --self.mTenCostNode:setPosition(cc.p(self.mSize.width * 0.65, 95))
    --self:addChild(self.mTenCostNode, 5)

    --self.mHadCountLabel = ui.newLabel({
    --	text		= string.format(TR("拥有{%s}%d"), "yqs_01.png", 0),
    --	font 		= _FONT_PANGWA,
    --	needOutLine = true,
    --})
    --self.mHadCountLabel:setPosition(cc.p(self.mSize.width * 0.15, 95))
    --self:addChild(self.mHadCountLabel, 5)

    -- 操作按钮
    self:createOpreateBtn()

	self.mTreeSprite = ui.newSprite("xshd_110.png")
	self.mTreeSprite:setPosition(cc.p(self.mSize.width * 0.4,self.mSize.height / 2))
	self:addChild(self.mTreeSprite)
end

function TimedMoneyTreeLayer:createBuyCount( ... )
	local tempModel = self.mBaseInfo.Relation
	local maxIdx = #(tempModel)

    local totalPrice = 0
    local count = 0
    local tempData = {
        Title = TR("购买次数"),
        BtnInfo = {
            {key = "cancle"},
            {
                key = "ok",
                clickAction = function ( layer, pSender )
                    if GetResourceCount(tempModel[1].resourcetypeSub, tempModel[1].modelId) >= totalPrice then
                    	--请求服务器购买挑战次数
                        self:requestBuyCount(count)
                        layer:removeFromParent()
                    else
                        layer:removeFromParent()
                        if tempModel[1].resourcetypeSub == ResourcetypeSub.eDiamond then
                        	ShowBuyDiamondHint()
                        else
                        	ui.showFlashView({text = string.format(TR("%s不足"), 
                        		GetResourceName(tempModel[1].resourcetypeSub, tempModel[1].modelId))})
                        end
                    end
                end
            },
        },
        DIYCallback = function ( p,parent,viewSize )
            p:showBuyCountView({
                desc            = TR("请选择购买的数量"),
                maxCount        = 99,
                getPriceFunc    = function ( diffVal )
                    count = diffVal
                    totalPrice = 0

                    if self.mBaseInfo.Num >= maxIdx then
                        totalPrice = count * tempModel[maxIdx].count
                    else
                        local start = self.mBaseInfo.Num
                        for i = 1, count do
                            if start + i >= maxIdx then
                                totalPrice = totalPrice + tempModel[maxIdx].count
                            else
                                totalPrice = totalPrice + tempModel[start + i].count
                            end
                        end
                    end

                    return {{
                            resourceTypeSub = tempModel[1].resourcetypeSub,
                            modelId         = tempModel[1].modelId,
                            num             = totalPrice,
                        }}
                end
            })
        end 
    }

    --创建购买界面
    local layer = require("Common.CommonPopLayer").new(tempData)
    self.params.parent:addChild(layer, 20)
end

function TimedMoneyTreeLayer:createOpreateBtn( ... )
	local function showMessageBox( times )
		local tempModel = self.mBaseInfo.Relation
		local maxIdx = #(tempModel)
		local totalPrice = 0

        if self.mBaseInfo.Num >= maxIdx then
            totalPrice = times * tempModel[maxIdx].count
        else
            local start = self.mBaseInfo.Num
            for i = 1, times do
                if start + i >= maxIdx then
                    totalPrice = totalPrice + tempModel[maxIdx].count
                else
                    totalPrice = totalPrice + tempModel[start + i].count
                end
            end
        end

		local tempStr = string.format(TR("是否花费{%s}#00FF00%d#000000购买#00FF00%d#000000个{%s}摇奖?"), 
			getDaibiImage(ResourcetypeSub.eDiamond, 0),
			totalPrice,
			times,
			"yqs_01.png")

		local tempLayer
		tempLayer = require("Common.MessageBoxLayer").new({
            bgImage 		 = "c_43.png",
            content 		 = tempStr,
            title 			 = TR("提示"),
            leftBtnTitle 	 = TR("取消"),
            rightBtnTitle 	 = TR("确定"),
            leftBtnCallback  = function()
            	tempLayer:removeFromParent()
            end,
            rightBtnCallback = function()
            	tempLayer:removeFromParent()

            	if totalPrice > GetResourceCount(ResourcetypeSub.eDiamond, 0) then
            		ShowBuyDiamondHint()
            		return
            	end
            	self:requestSnakeReward(times)
            end,
        })
        self.params.parent:addChild(tempLayer)
	end


	local bntInfo = {
		{
			normalImage = "c_78.png",
			text 		= TR("立即充值"),
			position    = cc.p(self.mSize.width * 0.15, 50),
			clickAction = function ( ... )
				self.params.rechargeHandler()
			end,
		},
		{
			normalImage = "c_76.png",
			text 		= TR("招财进宝"),
			position    = cc.p(self.mSize.width * 0.4, 50),
			clickAction = function ( ... )
				showMessageBox(1)
			end,
		},
		{
			normalImage = "c_76.png",
			text 		= TR("招十次"),
			position    = cc.p(self.mSize.width * 0.65, 50),
			clickAction = function ( ... )
				showMessageBox(10)
			end,
		}
	}

	for i, v in ipairs(bntInfo) do
		local tempBtn = ui.newButton(v)
		self:addChild(tempBtn,5)
	end
end

function TimedMoneyTreeLayer:createTreeRewards( )
	local rewardsCount = table.maxn(self.mBaseInfo.ShowRewards)
	rewardsCount = math.min(5, rewardsCount)

	local pointList = {}
	while(#pointList < rewardsCount) do
		local randomIdx = math.random(1, #randomPoint)

		local isExist = false
		for i,v in ipairs(pointList) do
			if v == randomIdx then
				isExist = true
			end
		end

		if not isExist then
			table.insert(pointList,randomIdx)
		end
	end

	for i,v in ipairs(self.mBaseInfo.ShowRewards) do
		local reward = v.Reward[1]
		local cardSprite = createCardNode({
			resourceTypeSub = reward.ResourceTypeSub,
			modelId			= reward.ModelId,
			num				= reward.Count,
			cardShowAttrs	= {CardShowAttr.eBorder,CardShowAttr.eNum},--CardShowAttr.eName,
			isTouch			= true,
		})
		cardSprite:setScale(0)
		cardSprite:setPosition(randomPoint[pointList[i]])
		self.mTreeSprite:addChild(cardSprite)
		cardSprite:runAction(cc.ScaleTo:create(0.25,0.8))
	end
end

function TimedMoneyTreeLayer:createTimesReward(  )
	if self.mProgress and not tolua.isnull(self.mProgress) then
		self.mProgress:removeFromParent()
		self.mProgress = nil
	end
	if self.mProgressLab and not tolua.isnull(self.mProgressLab) then
		self.mProgressLab:removeFromParent()
		self.mProgressLab = nil
	end
	if self.mRewardsLabel then
		for _, oldCard in pairs(self.mRewardsLabel) do
			if oldCard and not tolua.isnull(oldCard) then
				oldCard:removeFromParent()
			end
		end
	end
	local rewardPoint = {
		cc.p(self.mSize.width - 130, self.mSize.height * 0.2),
		cc.p(self.mSize.width - 130, self.mSize.height * 0.38),
		cc.p(self.mSize.width - 130, self.mSize.height * 0.56),
		cc.p(self.mSize.width - 130, self.mSize.height * 0.75),
	}
	-- "c_59.png"
	self.mProgress = require("Common.ProgressBar").new({
		bgImage		= "xyzy_16.png",
		barImage	= "xyzy_17.png",
		currValue	= 0,
		maxValue	= 4,
	})
	self.mProgress:setPosition(cc.p(self.mSize.width - 30,self.mSize.height * 0.42))
	self.mProgress:setScale(0.75)
	self.mProgress:setRotation(-90)
	self:addChild(self.mProgress)

	self.mProgressLab = ui.newLabel({
		text 		= string.format(TR("%d次"),self.mBaseInfo.Num),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 20,
	})
	self.mProgressLab:setPosition(cc.p(self.mSize.width - 30,self.mSize.height * 0.42))
	self:addChild(self.mProgressLab)

	local function setHadReceviced( pSender,delay)
		if not pSender.mHadReceviced then
			local hadReceviced = ui.newSprite("c_231.png")
			hadReceviced:setPosition(cc.p(pSender:getContentSize().width * 0.9,pSender:getContentSize().height * 0.8))
			hadReceviced:setScale(2)
			hadReceviced:setVisible(false)
			pSender:addChild(hadReceviced)

			hadReceviced:runAction(cc.Sequence:create(
				cc.DelayTime:create(delay),
				cc.CallFunc:create(function ( ... )
					hadReceviced:setVisible(true)
				end),cc.ScaleTo:create(0.15,1)))

			pSender.mHadReceviced = hadReceviced
		end
	end

	self.mRewardsLabel = {}
	local maxIdx = table.maxn(self.mBaseInfo.Rewards)
	for i,v in ipairs(self.mBaseInfo.Rewards) do
		local reward = v.Reward[1]
		local cardSprite = createCardNode({
			resourceTypeSub = reward.ResourceTypeSub,
			modelId			= reward.ModelId,
			num				= reward.Count,
			cardShowAttrs	= {CardShowAttr.eBorder,CardShowAttr.eNum},
			isTouch			= true,
			callFunc        = function ( pSender, eventType )
				local status,tips = self:isReceviceTimesReward(v.Num)
				if status == 1 then
					self:requestDrawReward(v.Num,function ( ... )
						setHadReceviced(pSender,0)
						
						if not tolua.isnull(pSender.flash) then
							pSender.flash:removeFromParent()
						end
					end)
				else
					showResourceInfo({
						resourceTypeSub = reward.ResourceTypeSub,
						modelId         = reward.ModelId,
					})
				end
			end,
		})
		cardSprite:setScale(maxIdx == i and 0.9 or 0.8)
		cardSprite:setOpacity(0)
		cardSprite:setPosition(rewardPoint[i])
		self:addChild(cardSprite)

		local status,tips = self:isReceviceTimesReward(v.Num)
		local color = (status >= 1 and ColorList.green or ColorList.red)
		local descLabel = ui.newLabel({
			text 		= string.format(TR("达到%s%d%s次"), color, v.Num, ColorList.white),
			size  		= 22,
			needOutLine = true,
			font  		= _FONT_PANGWA,
		})
		descLabel:setPosition(cc.p(cardSprite:getContentSize().width * 0.5,-15))
		cardSprite:addChild(descLabel)

		cardSprite.label = descLabel

		--  次数更新时要刷新下数字的颜色
		self.mRewardsLabel[v.Num] = cardSprite

		if status == 2 then
			setHadReceviced(cardSprite,i * 0.15 + 0.15)
		elseif status == 1 then
		end

		cardSprite:runAction(cc.Sequence:create(
				cc.DelayTime:create(i * 0.15),
				cc.FadeIn:create(0.15)))
	end
end

function TimedMoneyTreeLayer:calcTimeProgress( ... )
	local progress = 0
	local tempVal = 0

	for i,v in ipairs(self.mBaseInfo.Rewards) do
		if self.mBaseInfo.Num < v.Num then
			progress = progress + (self.mBaseInfo.Num - tempVal) / (v.Num - tempVal)
			break
		else
			tempVal = v.Num
			progress = progress + 1
		end
	end
	return progress
end

function TimedMoneyTreeLayer:refreshView( ... )
	self.mProgress:setCurrValue(self:calcTimeProgress())
	self.mProgressLab:setString(string.format(TR("%d次"), self.mBaseInfo.Num))

	for i,v in ipairs(self.mBaseInfo.Rewards) do
		local status,tips = self:isReceviceTimesReward(v.Num)
		local color = (status >= 1 and ColorList.green or ColorList.red)

		local cardSprite = self.mRewardsLabel[v.Num]
		cardSprite.label:setString(string.format(TR("达到%s%d%s次"), color, v.Num, ColorList.white))

		if status == 1 and tolua.isnull(cardSprite.flash) then
			local effectNode = ui.newEffect({
				parent	   = cardSprite,
				effectName = "effect_ui_liubianshanguang",
				loop	   = true,
				speed 	   = 0.5,
			})
			effectNode:setScale(0.8)
			effectNode:setPosition(cc.p(cardSprite:getContentSize().width / 2, cardSprite:getContentSize().height / 2))

			cardSprite.flash = effectNode
		end
	end
end

function TimedMoneyTreeLayer:isReceviceTimesReward( times )
	if self.mBaseInfo.DrawnNums[times] then
		return 2,TR("你已经领取了奖励~")
	else
		if self.mBaseInfo.Num >= times then
			return 1,TR("你现在可以领取奖励~")
		else
			return 0,TR("你现在还不能领取奖励哦")
		end
	end
end

function TimedMoneyTreeLayer:updateInfo( data,isInit )
	if data.EndTime and tonumber(data.EndTime) and tonumber(data.EndTime) > 0 then
		self.params = self.params or {}
		self.params.endDate = tonumber(data.EndTime)
		if self.mCountDownLab and not tolua.isnull(self.mCountDownLab) then
			local tv = math.max(0, self.params.endDate - NetworkResData:getCurrentTime())
			self.mCountDownLab:setString(formatTime(tv))
		end
	end
	if data.DrawnNums then
		local draws = string.split(data.DrawnNums,",")
		local _,v = next(draws)
		if v == "" then draws = {} end

		local ret = {}
		for i,v in ipairs(draws) do
			ret[tonumber(v)] = 1
		end
		data.DrawnNums = ret
	end

	if data.Relation then
		local ret = {}
		for k, v in ipairs(data.Relation) do
			ret[k] = AnalysisStrResList(v.Use)[1]
		end
		data.Relation = ret
	end

	local prevRewardsSig = ""
	if self.mBaseInfo and type(self.mBaseInfo.Rewards) == "table" then
		for _, rv in ipairs(self.mBaseInfo.Rewards) do prevRewardsSig = prevRewardsSig .. tostring(rv.Num) .. "," end
	end
	self.mBaseInfo = self.mBaseInfo or {}
	for k, v in pairs(data) do
		if self.mBaseInfo[k] or isInit then
			self.mBaseInfo[k] = v
		end
	end
	local nextRewardsSig = ""
	if type(self.mBaseInfo.Rewards) == "table" then
		for _, rv in ipairs(self.mBaseInfo.Rewards) do nextRewardsSig = nextRewardsSig .. tostring(rv.Num) .. "," end
	end

	if data.BaseGetGameResourceList then
		ShowRewardGoods(data.BaseGetGameResourceList)
	end

	if isInit then
		self:createTreeRewards()
        self:createTimesReward()
	elseif prevRewardsSig ~= "" and nextRewardsSig ~= "" and prevRewardsSig ~= nextRewardsSig then
        self:createTimesReward()
	end

	self:refreshView()
	self.params.updateHandler()
end

function TimedMoneyTreeLayer:requestBaseInfo( ... )
	LoadingWait:begin(self)
	HttpRequest("TimedMoneyTree", "GetInfo", {self.params.enumId}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value then
        	self:updateInfo(retVal.Value, true)
        	
        	--self.mHadCountLabel:setString(string.format(TR("拥有{%s}%d"), "yqs_01.png", self.mBaseInfo.BuyCount))
        end
    end)
end

-- 购买摇钱树道具
function TimedMoneyTreeLayer:requestBuyCount( count )
	if self.mMoneyTreeBusy then return end
	self.mMoneyTreeBusy = true
	LoadingWait:begin(self)
	HttpRequest("TimedMoneyTree", "Buy", {self.params.enumId, count}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        self.mMoneyTreeBusy = false
        if retVal and retVal.Status == 0 and retVal.Value then
        	if self.mBaseInfo then
        		self.mBaseInfo.BuyCount = retVal.Value.BuyCount
        	end

        	--self.mHadCountLabel:setString(string.format(TR("拥有{%s}%d"), "yqs_01.png", self.mBaseInfo.BuyCount))

        	self.params.updateHandler()
        end
    end)
end

function TimedMoneyTreeLayer:requestSnakeReward( snakeTimes )
	if self.mMoneyTreeBusy then return end
	self.mMoneyTreeBusy = true
	LoadingWait:begin(self)
	HttpRequest("TimedMoneyTree", "ShakeTree", {self.params.enumId, snakeTimes}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        self.mMoneyTreeBusy = false
        if retVal and retVal.Status == 0 and retVal.Value then
        	self:updateInfo(retVal.Value)
        	--self.mHadCountLabel:setString(string.format(TR("拥有{%s}%d"), "yqs_01.png", self.mBaseInfo.BuyCount))
        end
    end)
end

function TimedMoneyTreeLayer:requestDrawReward( times,callfunc )
	if self.mMoneyTreeBusy then return end
	self.mMoneyTreeBusy = true
	LoadingWait:begin(self)
	HttpRequest("TimedMoneyTree", "DrawReward", {self.params.enumId, times}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        self.mMoneyTreeBusy = false
        if retVal and retVal.Status == 0 and retVal.Value then
        	self:updateInfo(retVal.Value)
        	
        	if callfunc then
        		callfunc()
        	end
        end
    end)
end

return TimedMoneyTreeLayer