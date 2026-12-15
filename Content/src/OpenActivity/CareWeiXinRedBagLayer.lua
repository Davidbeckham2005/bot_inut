--[[	
	文件名:CareWeiXinRedBagLayer
	文件描述:关注微信红包和微信活动
	创建人:ydl
	创建时间:2016.10.9
]]

local CareWeiXinRedBagLayer = class("CareWeiXinRedBagLayer", function()
	return ui.newScene("CareWeiXinRedBagLayer")
end)

--全局枚举
local PageType = {
	eGuanZhu   = 1,	 	-- 微信关注
	eAcitivity = 2,     -- 微信活动
	eSigned    = 3,     -- 微信签到
}

function CareWeiXinRedBagLayer:ctor(onCloseCallback)
	self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite 		= "wxhb_2.jpg",
        useBgAsParent 	= true,
        title 			= "",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction	= function()
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
    end})
    self:addChild(self.mBkgLayer)

    self.mBgSprite = self.mBkgLayer:getBackgroundSprite()
    self.mBgSize = self.mBgSprite:getContentSize()

    -- 保存几个活动的网络缓存信息
    self.mData = {}

    -- 几个活动的模块信息
    self.mModuleInfo = {
    	{
    		moduleId = ModuleSub.eFollowGift,
    		_type    = PageType.eGuanZhu,
    		func     = self.requestWeiXinGuanZhu,
    	},
    	{
    		moduleId = ModuleSub.eWeChatGift,
    		_type    = PageType.eAcitivity,
    		func     = self.requestWeiXinActivity,
    	},
    	{
    		moduleId = ModuleSub.eWeiXinQianDao,
    		_type 	 = PageType.eSigned,
    	}
	}
	local totalRequestCnt = 0
	for i = #self.mModuleInfo, 1, -1 do
		if not NetworkResData:moduleIsOpenInServer(self.mModuleInfo[i].moduleId) then
			table.remove(self.mModuleInfo, i)
		elseif self.mModuleInfo[i].func then
			totalRequestCnt = totalRequestCnt + 1
		end
	end

	-- 请求完成再创建页面
    local requestCount = 0
    local function callback( ... )
    	requestCount = requestCount + 1
	    if requestCount == totalRequestCnt then
    		self:createUI()
    	end
    end

    -- 请求网络数据
    for i, v in ipairs(self.mModuleInfo) do
    	local _ = v.func and v.func(self, callback)
    end
end

function CareWeiXinRedBagLayer:createUI()
	--添加顶部
	local titleBg = ccui.Scale9Sprite:create("c_233.png")
	titleBg:setPreferredSize(cc.size(900,50))
	titleBg:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 25))
	self.mBgSprite:addChild(titleBg, 0)

	local titleLabel = ui.newLabel{
		text 		= TR("微信活动"),
		size 		= 30,
		color 		= ColorList.ccGold,
		font 		= _FONT_PANGWA,
		needOutLine = true,
	}

	titleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 25))
	self.mBgSprite:addChild(titleLabel)

	--添加右侧人物背景
	local leftPng = ui.newSprite("wxhb_3.png")
	leftPng:setPosition(cc.p(self.mBgSize.width - 150,self.mBgSize.height / 2 - 25))
	self.mBgSprite:addChild(leftPng)

	local tempInfo = {
		[PageType.eGuanZhu]   = {
			image1 		= "wxhb_15.png",
			image2 		= "wxhb_12.png",
		},
		[PageType.eAcitivity] = {
			image1 		= "wxhb_13.png",
			image2 		= "wxhb_14.png",
		},
		[PageType.eSigned] 	  = {
			image1 		= "c_10.png",
			image2 		= "c_9.png",
			text        = "Điểm Danh",
		}
	}

	local tempBtnList = {}
	local function swithPage( tempType )
		for i, v in ipairs(tempBtnList) do
			v:setHighlighted(v:getTag() == tempType)
		end
		if self.mCurrentType == tempType then
			return
		end
		self.mCurrentType = tempType

		if tempType == PageType.eAcitivity then
			self:createWeiXinActivityUI()
		elseif tempType == PageType.eGuanZhu then
			self:createGuanZhuUI()
		elseif tempType == PageType.eSigned then
			if self.mData[PageType.eSigned] then
				self:createSignedUI()
			else
				self:requestWeiXinSigned(function ( ... )
					self:createSignedUI()
				end)
			end
		end
	end

	local tempIdx = 1
	for _, v in ipairs(self.mModuleInfo) do
		local needVisible = true
		if v.moduleId == ModuleSub.eWeChatGift then
			if not self.mData[v._type] or self.mData[v._type].EndDate - NetworkResData:getCurrentTime() < 0 then
				needVisible = false
			end
		end

		if needVisible then
			local tempPoint = cc.p(85 + (tempIdx - 1) * 110, 535)
			--按钮背景
			local tempBtnBg = ui.newSprite("wxhb_18.png")
			tempBtnBg:setPosition(tempPoint)
			self.mBgSprite:addChild(tempBtnBg)

			--添加按钮
			local tempBtn
			local tabCfg = tempInfo[v._type]
			tempBtn = ui.newButton({
				normalImage 	= tabCfg.image1,
				lightedImage 	= tabCfg.image2,
				text            = tabCfg.text,
				fontSize        = tabCfg.text and 17 or nil,
				scale           = tabCfg.text and 0.82 or nil,
			    position 		= tempPoint,
			    clickAction 	= function()
			    	swithPage(tempBtn:getTag())
			   	end,
			})
			tempBtn:setTag(v._type)
			self.mBgSprite:addChild(tempBtn)

			table.insert(tempBtnList, tempBtn)
			tempIdx = tempIdx + 1
		end
	end

	--添加容器
	self.mWidgetContainer = ccui.Widget:create()
	self.mWidgetContainer:setAnchorPoint(cc.p(0, 0))
	self.mWidgetContainer:setPosition(cc.p(0, 0))
	self.mBgSprite:addChild(self.mWidgetContainer)

	swithPage(self.mModuleInfo[1]._type)
end

-- 微信关注
function CareWeiXinRedBagLayer:createGuanZhuUI()
	self.mWidgetContainer:removeAllChildren()
	
	local tempSprite = ui.newSprite("wxhb_16.png")
	tempSprite:setPosition(700, 454)
	self.mWidgetContainer:addChild(tempSprite)

	--创建文本的背景
	tempSprite = ui.newSprite("wxhb_1.png")
	tempSprite:setPosition(cc.p(self.mBgSize.width / 2 - 60, self.mBgSize.height / 2 - 75))
	self.mWidgetContainer:addChild(tempSprite)

	local tempLabel = ui.newLabel{
	   	text 		= TR("关注官方微信号领取"),
	   	size 		= 26,
	   	color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
	}
	tempLabel:setPosition(280, 440)
	self.mWidgetContainer:addChild(tempLabel)

	tempLabel = ui.newLabel{
		text 		= TR("  打开微信-点击右上“+”号添加朋友，查找公众号-输入官方微信号：\n“qycsy520”关注后，输入“微信礼包”即可获得激活码,在游戏的精彩\n  活动-礼品兑换中输入激活码即可获得下列奖励\n  关注官方微博，更多超值礼包大奖等你来拿！"),
		size 		= 24,
		color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
	}
	tempLabel:setPosition(cc.p(505, 300))
	self.mWidgetContainer:addChild(tempLabel)

	--创建奖励
	local listSize = cc.size(self.mBgSize.width * 0.5, 120)
	local cellSize = cc.size(140, 120)

	local tempListView = ccui.ListView:create()
	tempListView:setContentSize(listSize)
	tempListView:setDirection(ccui.ScrollViewDir.horizontal)
	tempListView:setTouchEnabled(true)
	tempListView:setBounceEnabled(true)
	self.mWidgetContainer:addChild(tempListView)
	
	local tempInfo = self.mData[PageType.eGuanZhu]
	local tempRewardList = AnalysisStrResList(tempInfo.Reward or {})
	for i, v in ipairs(tempRewardList) do
		local tempLayout = ccui.Layout:create()
		tempLayout:setContentSize(cellSize)

		local tempCard = createCardNode({
			resourceTypeSub = v.resourcetypeSub, 
			modelId 		= v.modelId,
			num 			= v.count, 
			cardShowAttrs 	= {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName}, 
			isTouch 		= true
		})
		tempCard:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.6))
		tempLayout:addChild(tempCard)

		tempListView:pushBackCustomItem(tempLayout)
	end
	tempListView:setPosition(cc.p((self.mBgSize.width - #tempRewardList * cellSize.width) / 2 - 60, 100))
end

-- 微信活动
function CareWeiXinRedBagLayer:createWeiXinActivityUI()
	self.mWidgetContainer:removeAllChildren()

	local tempInfo = self.mData[PageType.eAcitivity]
	local tempLabel = ui.newLabel{
	   	text 		= string.format(TR("%s"), tempInfo.Title or ""),
	   	size 		= 26,
	   	color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
		--dimensions 	= cc.size(530, 0),
	}
	tempLabel:setAnchorPoint(cc.p(0.5, 1))
	tempLabel:setPosition(cc.p(self.mBgSize.width / 2, 550))
	self.mWidgetContainer:addChild(tempLabel, 1)

	--活动时间
	tempLabel = ui.newLabel{
		text 		= TR("活动时间:\n") .. string.format(TR("%s"), tempInfo.DateRange or ""),
		size 		= 22,
	   	color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
	}
	tempLabel:setAnchorPoint(cc.p(0, 0.5))
	tempLabel:setPosition(10, 425)
	self.mWidgetContainer:addChild(tempLabel)

	tempLabel =  ui.newLabel{
		text 		= TR("活动奖励:"),
		size 		= 24,
	   	color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
	}
	tempLabel:setAnchorPoint(cc.p(0, 0.5))
	tempLabel:setPosition(10,370)
	self.mWidgetContainer:addChild(tempLabel)

	local tempHeight = 0
	local tempRewardList = splitStrBySep(tempInfo.Reward, "\n")
	for i, v in ipairs(tempRewardList) do
			-- --活动奖励
		local tempLabel = ui.newLabel{
			text 		= v,
			size 		= 22,
	    	color 		= ColorList.ccWhite,
			needOutLine = true,
			font 		= _FONT_PANGWA,
			dimensions  = cc.size(340, 0)
		}
		tempLabel:setAnchorPoint(cc.p(0, 1))
		tempLabel:setPosition(10, 340 - tempHeight)
		self.mWidgetContainer:addChild(tempLabel)

		tempHeight = tempHeight + tempLabel:getContentSize().height
	end

	--活动图片背景
	local acitivityBg = ccui.Scale9Sprite:create("wxhb_4.png")
	acitivityBg:setPreferredSize(cc.size(523, 350))
	acitivityBg:setPosition(cc.p(self.mBgSize.width / 2 + 50, self.mBgSize.height / 2 ))
	self.mWidgetContainer:addChild(acitivityBg)

	--创建图片滑动的pageView
	local tempPngList = {"wxhb_22.png"}
	local sliderView = require("Common.SliderTableView").new({
        width 			  = 523,
        height 			  = 350,
        isVertical		  = false,
        selectIndex 	  = 0,
        selItemOnMiddle   = true,
        itemCountOfSlider = function(sliderView)
            return #tempPngList
        end,
        itemSizeOfSlider = function(sliderView)
            return 520, 350
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            local tempSprite = ui.newSprite(tempPngList[index + 1])
            tempSprite:setPosition(cc.p(520 / 2, 350 / 2))
            itemNode:addChild(tempSprite)
        end,
        selectItemChanged = function(sliderView, selectIndex)
        end
    })
    sliderView:setPosition(cc.p(self.mBgSize.width / 2 + 50, self.mBgSize.height / 2))
    self.mWidgetContainer:addChild(sliderView)

	--添加左右的箭头
	-- 创建左箭头
	local leftSprite = cc.Sprite:create("c_59.png")
	leftSprite:setPosition(cc.p(370,330))
	leftSprite:setScale(0.7)
	self.mWidgetContainer:addChild(leftSprite)

	-- 创建右箭头
	local rightSprite = cc.Sprite:create("c_29.png")
	rightSprite:setPosition(cc.p(870,330))
	rightSprite:setScale(0.7)
	self.mWidgetContainer:addChild(rightSprite)

	--添加参与按钮
	local tempJoinBtn = ui.newButton({
		normalImage = "c_77.png",
	    position 	= cc.p(self.mBgSize.width / 2 + 50, 100),
	    text 		= TR("点击参与"),
	    clickAction = function ( ... )
	    	IPlatform:getInstance():openUrl(tempInfo.Url or "")
	    end
	})
	self.mWidgetContainer:addChild(tempJoinBtn)

	tempLabel = ui.newLabel({
		text 		= TR("详情请关注《犬夜叉》官方微信号：“qycsy520”"),
		size 		= 24,
		color 		= ColorList.ccGold,
		needOutLine = true,
		font 		= _FONT_PANGWA,
	})
	tempLabel:setPosition(cc.p(self.mBgSize.width / 2 + 50, 50))
	self.mWidgetContainer:addChild(tempLabel)
end

-- 微信签到
function CareWeiXinRedBagLayer:createSignedUI( ... )
	self.mWidgetContainer:removeAllChildren()

	local tempText = {
		ColorList.gold .. TR("签到规则:"),
		TR("关注犬夜叉-寻玉之旅"),
		TR("官方微信公众号"),
		TR("“qycsy520”"),
		TR("参与微信每日签到"),
		TR("即可领取奖励～"),
	}
	for i, v in ipairs(tempText) do
		local tempLabel = ui.newLabel({
			text 		= v,
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 22,
		})
		tempLabel:setAnchorPoint(cc.p(0, 0.5))
		tempLabel:setPosition(cc.p(40, 420 - (i - 1) * 40))
		self.mWidgetContainer:addChild(tempLabel)
	end

	-- 签到的相关信息
	local tempInfo = self.mData[PageType.eSigned]
	-- 已经领取了的奖励
	local tempGetList = splitStrBySep(tempInfo.RewardOfWeek, ",")
	local HadGetList = {}
	for i, v in ipairs(tempGetList) do
	 	HadGetList[tonumber(v)] = i
	end

	-- 中文数字
	local chineseCount = {TR("一"), TR("二"), TR("三"), TR("四"), TR("五"), TR("六"), TR("日")}
	local weekColor = {
		cc.c3b(255, 0,   0  ), 
		cc.c3b(255, 125, 0  ), 
		cc.c3b(255, 255, 0  ), 
		cc.c3b(0,   255, 0  ), 
		cc.c3b(0,   0,   255), 
		cc.c3b(0,   255, 255), 
		cc.c3b(255, 0,   255)
	}

	local centerX = 580
	local defaultColCnt = 4

	for i, v in ipairs(tempInfo.Relation) do
		local tempReward = AnalysisStrResList(v.Reward)
		local tempCard = createCardNode({
			resourceTypeSub = tempReward[1].resourcetypeSub, 
			modelId 		= tempReward[1].modelId,
			num 			= tempReward[1].count, 
			cardShowAttrs 	= {CardShowAttr.eBorder,CardShowAttr.eNum},
			isTouch 		= true
		})
		self.mWidgetContainer:addChild(tempCard)

		local tempSize = tempCard:getContentSize()

		local tempNameLabel = ui.newLabel({
			text 		= GetResourceName(tempReward[1].resourcetypeSub, tempReward[1].modelId),
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 20,
			color 		= GetColorByQuality(GetResourceQuality(tempReward[1].resourcetypeSub, tempReward[1].modelId), 1),
		})
		tempNameLabel:setPosition(cc.p(tempSize.width / 2, -15))
		tempCard:addChild(tempNameLabel)

		local weekLabel = ui.newLabel({
			text 		= string.format(TR("星期%s"), chineseCount[i]),
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 22,
			outlineColor = cc.c3b(50, 50, 50),
			color 		= weekColor[i],
		})
		weekLabel:setPosition(cc.p(tempSize.width / 2, 110))
		tempCard:addChild(weekLabel)

		local row = math.ceil(i / defaultColCnt)
		
		local tempCnt = #tempInfo.Relation - (row - 1) * defaultColCnt
		local colCnt = (tempCnt >= defaultColCnt and defaultColCnt or tempCnt)
		local col = i - math.floor(i / defaultColCnt) * defaultColCnt
		col = (col <= 0 and defaultColCnt or col)
		
		local tempX = centerX + (col - (colCnt + 1) / 2) * 130
		local tempY = 380 - (row - 1) * 160
		tempCard:setPosition(cc.p(tempX, tempY))

		if HadGetList[v.Id] then
			tempCard:setGray(true)

			local tempSprite = ui.newSprite("c_231.png")
			tempSprite:setPosition(cc.p(tempSize.width * 0.9, tempSize.height * 0.8))
			tempCard:addChild(tempSprite)
		end
	end
	
	local status, tips, btnStr = 1, "", TR("领取奖励")
	if not tempInfo.IsBound then
		status, tips, btnStr = -1, TR("你的账号还未在微信公众号绑定"), TR("未绑定")
	else
		if #tempGetList >= #tempInfo.Relation then
			status, tips, btnStr = 2, TR("你已经签到并领取完了所有奖励"), TR("已领取")
		else
			if not tempInfo.IsCanReward then
				-- 今天是星期几
				local week = tonumber(os.date("%w", NetworkResData:getCurrentTime()))
				week = (week ~= 0 and week or 7)

				if HadGetList[week] then
					status, tips, btnStr = 3, TR("你已经领取了奖励,明天记得去签到来领取奖励哦！"), TR("已领取")
				else
					status, tips, btnStr = 4, TR("你还没有签到哦，快去微信公众号签到吧"), TR("未签到")
				end
			end
		end
	end

	local tempGetBtn = ui.newButton({
		normalImage = "c_76.png",
		text 		= btnStr,
		fontSize 	= 26,
		scale 		= 0.9,
		clickAction = function ( ... )
			if status ~= 1 then
				ui.showFlashView({text = tips})
			else
				self:requestGetSignedReward()
			end
		end
	})
	tempGetBtn:setPosition(cc.p(self.mBgSize.width / 2, 60))
	self.mWidgetContainer:addChild(tempGetBtn)
end

--网络相关
--请求微信关注信息
function CareWeiXinRedBagLayer:requestWeiXinGuanZhu( callback )
   LoadingWait:begin(self)
    HttpRequest("WeChat", "GetInfo", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
	        self.mData[PageType.eGuanZhu] = result.Value

	        local _ = callback and callback()
        end
    end)
end

--请求微信活动接口
function CareWeiXinRedBagLayer:requestWeiXinActivity( callback )
	LoadingWait:begin(self)
    HttpRequest("ShareInvite", "GetWeChatActivityConfig", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
        	dump(result)
	       	self.mData[PageType.eAcitivity] = result.Value.WeChatActivityConfig

	       	local _ = callback and callback()
        end
    end)
end

-- 请求微信签到
function CareWeiXinRedBagLayer:requestWeiXinSigned( callback )
	LoadingWait:begin(self)
    HttpRequest("WechatSign", "GetInfo", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
	       	self.mData[PageType.eSigned] = result.Value

	       	local _ = callback and callback()
        end
    end)
end

-- 领取微信签到奖励
function CareWeiXinRedBagLayer:requestGetSignedReward( callback )
	LoadingWait:begin(self)
    HttpRequest("WechatSign", "Reward", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
        	ShowRewardGoods(result.Value.BaseGetGameResourceList)

        	self.mBkgLayer:refreshPlayerAttrs()

        	self.mData[PageType.eSigned].RewardOfWeek = result.Value.RewardOfWeek
        	self.mData[PageType.eSigned].IsCanReward = false

        	self:createSignedUI()
        end
    end)
end

return CareWeiXinRedBagLayer