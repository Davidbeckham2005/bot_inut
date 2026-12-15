--[[
    文件名：CommonPopLayer.lua
	描述：提示性的弹窗
	创建人：yuechunlin
	创建时间：2016.11.11
--]]

--[[
	{
		Title			    -- 标题 str or png
		BtnInfo {
			{
				key = "ok"...  -- 按键类型,
				text 		   -- 按键上的文字,
				clickAction    -- 默认都是关闭界面
			}
			...
		}
		DesStr				-- 描述性文字
		DIYCallback  		-- 动作执行完后的回调
		CloseCallback       -- 窗口关闭的回调
	}
]]

local CommonPopLayer = class("CommonPopLayer",function ( ... )
	return ccui.Layout:create()
end)

function CommonPopLayer:ctor( args )
	self.mArgs = args or {}

	self.mClipSize = require("Common.Ctrl").getImageSize("c_50044.png")
    self.mBgSize = self.mClipSize
	self.mStartSpeed = 40
	self.mClipAnchorY = 70 / self.mClipSize.height
	self.mASpeed = 10

	self:createUI()
    self:doSkeleton()
end

function CommonPopLayer:createUI( ... )
	self:setContentSize(cc.size(display.width,display.height))
    self:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
    self:setBackGroundColor(cc.c3b(0,0,0))
    self:setBackGroundColorOpacity(200)
    self:setTouchEnabled(true)
    self:setOpacity(0)

    self.mAutoWidget = ccui.Widget:create()
    self.mAutoWidget:setAnchorPoint(cc.p(0.5,0.5))
    self.mAutoWidget:setContentSize(cc.size(display.width,display.height))
    self.mAutoWidget:setPosition(cc.p(display.width / 2,display.height / 2))
    self.mAutoWidget:setScale(Adapter.MinScale)
    self:addChild(self.mAutoWidget)

    self.mCloseBtn = ui.newButton({
        normalImage = "c_15.png",
        clickAction = function ( ... )
        	self:doClose()
        end
    })
    self.mCloseBtn:setPosition(cc.p(display.width / 2 + self.mClipSize.width / 2,display.height / 2 + self.mClipSize.height / 2 - 5))
    self.mCloseBtn:setVisible(false)
    self.mAutoWidget:addChild(self.mCloseBtn,10)

    local startPosY = display.height / 2 - self.mClipSize.height * (1 - self.mClipAnchorY) / 2
    self.mClippingNode = ccui.Layout:create()
    self.mClippingNode:setContentSize(cc.size(self.mClipSize.width,0))
    self.mClippingNode:setAnchorPoint(cc.p(0,self.mClipAnchorY))
    self.mClippingNode:setClippingEnabled(true)
    self.mClippingNode:setPosition(cc.p(display.width / 2 - self.mClipSize.width / 2,startPosY))
    self.mClippingNode:setVisible(false)
    self.mAutoWidget:addChild(self.mClippingNode)

    self.mBgSprite = ui.newSprite("c_50044.png")
    self.mBgSprite:setAnchorPoint(cc.p(0,0.5))
    self.mBgSprite:setPosition(cc.p(0,self.mClipSize.height / 2))
    self.mClippingNode:addChild(self.mBgSprite)

    self.mTopSprite = ui.newSprite("c_50043.png")
    self.mTopSprite:setPosition(cc.p(display.width / 2,startPosY + 12))
    self.mTopSprite:setVisible(false)
    self.mAutoWidget:addChild(self.mTopSprite,5)

    self:setTitle(self.mTopSprite)

    self:runAction(cc.FadeIn:create(0.15))
end

function CommonPopLayer:doSkeleton( ... )
	local clipSize = require("Common.Ctrl").getImageSize("c_50044.png")
	self.mSkeletonNode = SkeletonAnimation.create({
		file = "hero_qibao",
	})
	self.mSkeletonNode:setTimeScale(1.5)
	self.mSkeletonNode:setScale(0.7)
	self.mSkeletonNode:setPosition(cc.p(display.width / 2 - clipSize.width / 2 - 30,display.height / 2 - clipSize.height / 2 - 20))
	self.mAutoWidget:addChild(self.mSkeletonNode,5)

	SkeletonAnimation.action({
        skeleton = self.mSkeletonNode,
        action   = "animation",
        loop     = false,
        completeListener = function ( ... )
        	self.mSkeletonNode:setTimeScale(1)
            SkeletonAnimation.action({
                skeleton = self.mSkeletonNode,
                action   = "daiji",
                loop     = true,
            })
        end
    })
	self:runAction(cc.Sequence:create(cc.DelayTime:create(0.6),cc.CallFunc:create(function ( ... )
        self.mClippingNode:setVisible(true)
        self.mTopSprite:setVisible(true)
		self:doAction(1,function ( ... )
            self.mCloseBtn:setVisible(true)
            self:doAfterAction(self.mBgSprite)
        end)
	end)))
end

function CommonPopLayer:doAction( dir,endCallback )
    local curClipSize = self.mClippingNode:getContentSize()
    local topPosY = self.mTopSprite:getPositionY()
	
	local speed = self.mStartSpeed      
    schedule(self.mAutoWidget,function ( ... )
        local diffY = dir * speed
        speed = speed + self.mASpeed

        if curClipSize.height + diffY >= self.mClipSize.height then
            diffY = self.mClipSize.height - curClipSize.height
        elseif curClipSize.height + diffY <= 0 then
            diffY = 0 - curClipSize.height
        end

        curClipSize = cc.size(curClipSize.width,curClipSize.height + diffY)
        topPosY     = topPosY + (1 - self.mClipAnchorY) * diffY 

        self.mClippingNode:setContentSize(curClipSize)
        self.mTopSprite:setPositionY(topPosY)

        if curClipSize.height == self.mClipSize.height or curClipSize.height == 0 then
            self.mAutoWidget:stopAllActions()
            local _ = endCallback and endCallback()
        end
    end,0)
end

function CommonPopLayer:doClose( ... )
	self.mCloseBtn:setVisible(false)
	self:doAction(-1,function ( ... )
		if self.mArgs.CloseCallback then
			self.mArgs.CloseCallback(self)
		else
			self:removeFromParent()
		end
	end)
end

function CommonPopLayer:doAfterAction(  )
	if self.mArgs.BtnInfo then
		self:setOpreateBtn(self.mArgs.BtnInfo)
	end

	if self.mArgs.DesStr then
		self:setContent(self.mArgs.DesStr)
	end

	if self.mArgs.DIYCallback then
		self.mArgs.DIYCallback(self,self.mBgSprite,self.mClipSize)
	end

    -- 提供给子类的一个方法
    if self.DIYCallback then
        self:DIYCallback()
    end
end

function CommonPopLayer:setTitle( parent )
	if not self.mArgs.Title then
		return
	end

	local point = cc.p(parent:getContentSize().width / 2,parent:getContentSize().height / 2 + 5)
	if strIsImageFilename(self.mArgs.Title) then
		local titleSprite = ui.newSprite(self.mArgs.Title)
		titleSprite:setPosition(point)
		parent:addChild(titleSprite,10)
	else
		local titleLabel = ui.newLabel({
			text  		= self.mArgs.Title,
			color 		= ColorList.ccGold,
			size  		= 32,
			font  		= _FONT_PANGWA,
			needOutLine = true,
		})
		titleLabel:setPosition(point)
		parent:addChild(titleLabel,10)
	end
end

function CommonPopLayer:setOpreateBtn( btnInfo )
	local btnStrInfo = {
		ok 		= TR("确定"),
		cancle  = TR("取消"),
		close   = TR("关闭"),
		recive  = TR("领取"),
	}
	local defaultNormalImage = "c_76.png"

	local function defaultCallback( ... )
		self:doClose()
	end

	local pointY = self.mClipSize.height * 0.15
	local startX = self.mClipSize.width * 0
	local btnCount = #btnInfo

	if not next(btnInfo) then
		table.insert(btnInfo,{key = "ok"})
	end

	for i,v in ipairs(btnInfo) do
		local tempBtn = ui.newButton({
				normalImage = v.normalImage or defaultNormalImage,
				text 		= v.text or btnStrInfo[v.key],
                scale       = 0.9,
                fontSize    = 26,
				clickAction = function ( pSender )
					if v.clickAction then
						v.clickAction(self,pSender)
					else
						defaultCallback()
					end
				end
			})
		if not tolua.isnull(tempBtn) then
			tempBtn:setPosition(cc.p(startX + self.mClipSize.width * i / (btnCount + 1),pointY))
			self.mBgSprite:addChild(tempBtn)
		end
	end
end

function CommonPopLayer:setContent( desStr )
	local descLabel = ui.newLabel({
		text  		= desStr,
		color 		= ColorList.ccGold,
		size  		= 24,
		font  		= _FONT_PANGWA,
		needOutLine = true,
		dimensions  = cc.size(self.mClipSize.width * 0.8,0)
	})
	descLabel:setPosition(cc.p(self.mClipSize.width / 2,self.mClipSize.height * 0.65))
	self.mBgSprite:addChild(descLabel)
end

function CommonPopLayer:showGetGameResoureList( baseGetResource,extraResource,contentText )
	local goodCardInforlist = analysisGameResoureList(baseGetResource,extraResource)
	-- 展示奖励列表
    local tempCount = #goodCardInforlist
    if tempCount < 5 then
        local starPosY = self.mClipSize.height * 0.45
        local startPosX = self.mClipSize.width / 2 - (tempCount - 1) / 2 * 120
        for index, item in pairs(goodCardInforlist) do
            local tempRow = math.floor((index - 1) / 4)-- 所在行
            local tempCol = math.mod(index - 1, 4)-- 所在列
            local tempPosX = startPosX + tempCol * 120
            local tempPosY = starPosY - tempRow * 120

            local tempCard = createCardNode(goodCardInforlist[index])
            tempCard:setPosition(cc.p(tempPosX, tempPosY))
            self.mBgSprite:addChild(tempCard)
        end
    else
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(self.mClipSize.width * 0.8, 180))
        tempListView:setPosition(cc.p(self.mClipSize.width * 0.097, self.mClipSize.height * 0.3))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        self.mBgSprite:addChild(tempListView)

        for index, item in pairs(goodCardInforlist) do
            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = createCardNode(goodCardInforlist[index])
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end
    end

    local lableText = ui.newLabel{
        text = contentText or TR("恭喜你获得以下奖励:"),
        size = 24,
        color = ColorList.ccGold,
        font = _FONT_PANGWA,
    }
    lableText:setPosition(cc.p(self.mClipSize.width / 2, self.mClipSize.height * 0.82))
    self.mBgSprite:addChild(lableText)
end

--[[
	desc     		-- 描述性文字
	maxCount		-- 最大购买次数限制
	getPriceFunc    -- 获取次数价格回调-->{resourceTypeSub,modelId,num}...
]]
function CommonPopLayer:showBuyCountView( args )
	if args.desc then
		local tempLabel = ui.newLabel({
			text = args.desc,
            font = _FONT_PANGWA,
            size = 26,
            color = ColorList.ccGold,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(self.mClipSize.width * 0.5, self.mClipSize.height * 0.82))
        self.mBgSprite:addChild(tempLabel)
	end

    local priceLab = ui.newLabel({
    	text 		= "",
    	size 		= 28,
    	needOutLine = true,
    	font        = _FONT_PANGWA,
    })
    priceLab:setPosition(cc.p(self.mClipSize.width / 2,self.mClipSize.height * 0.35))
    self.mBgSprite:addChild(priceLab)

    local count = 1
    local priceList = {}
    local maxLimit = math.max(1, tonumber(args.maxCount) or 99)

    local function setPrice( targetCount )
    	if args.getPriceFunc then
        	local str = ""
        	priceList = args.getPriceFunc(targetCount)
            if type(priceList) == "table" then
                str = str..TR("总价")..ColorList.gold
        	    for i,v in ipairs(priceList) do
        		  str = str..string.format("{%s}%s%d",getDaibiImage(v.resourceTypeSub,v.modelId),ColorList.green,v.num)
        	    end
            elseif type(priceList) == "string" then
                str = priceList
            elseif type(priceList) == "boolean" then
                return priceList
            end
            
        	priceLab:setString(str)
            return true
        end
        return false
    end

    setPrice(count)

    local buyCountLab
    local function applyCount(newVal, showLimitTip)
        local target = math.floor(tonumber(newVal) or 1)
        if args.maxCount and target > args.maxCount then
            if showLimitTip then
                ui.showFlashView({parent = self,text = string.format(TR("你当前只能购买%d次"),args.maxCount)})
            end
            target = args.maxCount
        end
        target = cc.clampf(target, 1, maxLimit)
        if setPrice(target) then
            count = target
            if buyCountLab then
                buyCountLab:setString(tostring(count))
            end
            return count
        else
            setPrice(count)
            return count
        end
    end

    buyCountLab = ui.newCountEditBox({
        image     = "sc_3.png",
        x         = self.mClipSize.width * 0.5,
        y         = self.mClipSize.height * 0.6,
        fontName  = _FONT_PANGWA,
        fontSize  = 30,
        fontColor = ColorList.ccGold,
        value     = count,
        minValue  = 1,
        maxValue  = maxLimit,
        onChange  = function(val, isFinal)
            return applyCount(val, isFinal)
        end,
    })
    self.mBgSprite:addChild(buyCountLab)

    local function onClick( diffVal )
        applyCount(count + diffVal, true)
    end

	local addBtnInfo = {
		{str = "-10",val = -10, x = 0.18},
        {str = "- 1",val = -1,  x = 0.32},
        {str = "+ 1",val = 1,   x = 0.68,},
        {str = "+10",val = 10,  x = 0.82},
	}

	for i,v in ipairs(addBtnInfo) do
		local tempBtn = ui.newButton({
            normalImage = "dwdh_14.png",
            text        = v.str,
            position    = cc.p(self.mClipSize.width * v.x,self.mClipSize.height * 0.6),
            clickAction = function( ... )
                onClick(v.val)
            end,
        })
        self.mBgSprite:addChild(tempBtn)
	end
end

return CommonPopLayer