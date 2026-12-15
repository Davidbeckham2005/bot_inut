--[[
    文件名：NewKissPickerView
	描述：替换老虎机
	创建人：yuechunlin
	创建时间：2017.04.05
--]]

local KissCount = 6

local NewKissPickerView = class("NewKissPickerView", function ( ... )
	return cc.Node:create()
end)

function NewKissPickerView:ctor( args )
	self.mLastKissCount = args.lastKissCount or 0
    self.mNextKissCount = args.nextKissCount or 0
    self.mActionEndCall = args.callback or nil
    self.mEffectEndCall = args.callback2 or nil
    self.mTurnNum 		= args.turnNumList or nil

    self.mSpriteList = {}
    for i = 1, KissCount do
    	local tempSprite = ui.newSprite("xyzy_8.png")
    	tempSprite:setPosition(cc.p(60 + (i - 1) * 117, 60))
    	tempSprite:setOpacity(150)
    	self:addChild(tempSprite)

    	table.insert(self.mSpriteList, tempSprite)
    end

    -- Sáng sẵn các lá đã đạt khi mở lại màn (cảnh truyền số lá vào lastKissCount)
    if self.mNextKissCount == 0 and self.mLastKissCount > 0 then
        self.mNextKissCount = math.min(KissCount, self.mLastKissCount)
        for i = 1, self.mNextKissCount do
            self.mSpriteList[i]:setOpacity(255)
        end
    end

    self:registerScriptHandler(function(event)
        if event == "exit" or event == "cleanup" then
            self:clearEmptyLayer()
        end
    end)
end

function NewKissPickerView:clearEmptyLayer()
    if self.mEmptyLayer and not tolua.isnull(self.mEmptyLayer) then
        self.mEmptyLayer:removeFromParent()
    end
    self.mEmptyLayer = nil
end

function NewKissPickerView:setNextKissCount( count )
	self.mLastKissCount = self.mNextKissCount
	self.mNextKissCount = count
end

function NewKissPickerView:setCallBack(callback)
    self.mActionEndCall = callback
end

function NewKissPickerView:start( ... )
	self:clearEmptyLayer()
	self.mEmptyLayer = require("Common.EmptyLayer").new()
    display.getRunningScene():addChild(self.mEmptyLayer)

    self:startEffect()
end

function NewKissPickerView:startEffect( ... )
	local totalCount = math.max(0, KissCount - self.mLastKissCount)
	if totalCount == 0 then
		self:startAction()
		return
	end
	local actionDoCount = 0

	local tempOrder = 1
	for i = self.mLastKissCount + 1, KissCount do
		local tempSprite = self.mSpriteList[i]
		tempSprite:runAction(cc.Sequence:create(cc.DelayTime:create(0.15 * tempOrder)
			, cc.CallFunc:create(function ( ... )
				pcall(ui.newEffect, {
        		    parent 		= tempSprite,
        		    effectName 	= "effect_ui_xunyuzhiyuan",
        		    animation 	= "gaung",
        		    position 	= cc.p(tempSprite:getContentSize().width / 2 , tempSprite:getContentSize().height / 2),
        		    endRelease 	= true,
        		})
        		actionDoCount = actionDoCount + 1
			end)))
        tempOrder = tempOrder + 1
	end

	local elapsed = 0
	schedule(self, function ()
		-- schedule() truyền node (không phải dt) vào callback
		elapsed = elapsed + 0.016
		if actionDoCount >= totalCount or elapsed >= 2.0 then
			self:stopAllActions()
			self:startAction()
		end
	end, 0)
end

function NewKissPickerView:startAction( ... )
	local function createShakeAction( callback )
		local digress = 20
    	local rotateLeft = cc.RotateTo:create(0.05, -digress)
    	local rotateRight = cc.RotateTo:create(0.05, digress)
    	
    	return cc.Sequence:create(rotateLeft
    		, rotateRight
    		, rotateLeft
    		, rotateRight
    		, rotateLeft
    		, cc.RotateTo:create(0.05, 0)
    		, cc.CallFunc:create(callback))
	end

	local function finishAction()
		self:stopAllActions()
		if self.mActionEndCall then self.mActionEndCall() end
		if self.mEffectEndCall then self.mEffectEndCall() end
		self:clearEmptyLayer()
	end

	local totalCount = math.max(0, self.mNextKissCount - self.mLastKissCount)
	if totalCount == 0 then
		finishAction()
		return
	end
	local actionDoCount = 0

	for i = self.mLastKissCount + 1, self.mNextKissCount do
		local tempSprite = self.mSpriteList[i]
		local slotDone = false
		local function markDone()
			if not slotDone then
				slotDone = true
				actionDoCount = actionDoCount + 1
			end
		end
		tempSprite:runAction(cc.FadeIn:create(0.15))
		tempSprite:runAction(createShakeAction(function ( ... )
			local ok = pcall(ui.newEffect, {
        	    parent 		= tempSprite,
        	    effectName 	= "effect_ui_xunyuzhiyuan",
        	    animation 	= "gaung",
        	    position 	= cc.p(tempSprite:getContentSize().width / 2 , tempSprite:getContentSize().height / 2),
        	    endRelease 	= true,
        	    completeListener = function ( ... )
        	  		pcall(ui.newEffect, {
        	    		parent 		= tempSprite,
        	    		effectName 	= "effect_ui_xunyuzhiyuan",
        	    		animation 	= "xunhuan",
        	    		position 	= cc.p(tempSprite:getContentSize().width / 2 , tempSprite:getContentSize().height / 2),
        	    		loop 		= true,
        	    		endRelease 	= false,
        			})
        			markDone()
        	    end
        	})
			if not ok then
				markDone()
			else
				tempSprite:runAction(cc.Sequence:create(cc.DelayTime:create(0.35), cc.CallFunc:create(markDone)))
			end
		end))
	end

	local elapsed = 0
	schedule(self, function ()
		elapsed = elapsed + 0.016
		if actionDoCount >= totalCount or elapsed >= 2.5 then
			finishAction()
		end
	end, 0)
end

function NewKissPickerView:reSetKiss( ... )
	for i, v in ipairs(self.mSpriteList) do
		v:setOpacity(150)
		v:removeAllChildren()
	end

	self.mLastKissCount = 0
	self.mNextKissCount = 0
end

return NewKissPickerView