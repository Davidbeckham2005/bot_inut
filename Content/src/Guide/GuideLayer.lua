--[[
    文件名：GuideLayer
	描述：新手引导操作页面
	创建人：liaoyuangang
	创建时间：2014.10.08
-- ]]

-- 透明区域图片效果类型
CrystalCoverType = {
    eListCell = 1, -- 常用于显示列表中的一个Cell，使用 "guide_6.png"
    eBigView = 2, -- 常用于显示大区域，使用 “guide_7.png”
    eNormal = 3, -- 正常区域，使用 “guide_8.png”
    eSmallView = 4, -- 常用于小区域， 使用“guide_9.png”
}

-- 语音提示对象Id
local soundId = nil
local lastGuidInfo = { -- 上一次引导信息, 用于防止同一个音效重复播放
    eventID = nil,
    musicFile = nil
}

local jumpChat = {}  -- 标记是否需要跳过所有对话

local function isNodeAndAncestorsVisible(aNode)
    local cur = aNode
    while cur do
        if tolua and tolua.isnull and tolua.isnull(cur) then
            return false
        end
        if cur.isVisible and not cur:isVisible() then
            return false
        end
        cur = cur.getParent and cur:getParent() or nil
    end
    return true
end

local function isRectOnScreen(rect)
    if not rect or (rect.width or 0) <= 0 or (rect.height or 0) <= 0 then
        return false
    end
    local winW = (display and display.width) or 1136
    local winH = (display and display.height) or 640
    local minX = math.max(0, rect.x or 0)
    local minY = math.max(0, rect.y or 0)
    local maxX = math.min(winW, (rect.x or 0) + rect.width)
    local maxY = math.min(winH, (rect.y or 0) + rect.height)
    return (maxX - minX) >= 4 and (maxY - minY) >= 4
end

function getControlWorldSpaceRect(aNode)
    local ret = cc.rect(0, 0, 0, 0)
    if not aNode or (tolua and tolua.isnull and tolua.isnull(aNode)) or not aNode:getParent() then
        print("getControlWorldSpaceRect aNode is nil, so return nil")
        return nil
    end
    if not isNodeAndAncestorsVisible(aNode) then
        return nil
    end

    local nodeSize = aNode:getContentSize()
    if nodeSize and nodeSize.width > 0 and nodeSize.height > 0 and aNode.convertToWorldSpace then
        local okBl, bl = pcall(aNode.convertToWorldSpace, aNode, cc.p(0, 0))
        local okTr, tr = pcall(aNode.convertToWorldSpace, aNode, cc.p(nodeSize.width, nodeSize.height))
        if okBl and okTr and bl and tr then
            local x1 = math.min(bl.x, tr.x)
            local y1 = math.min(bl.y, tr.y)
            local w = math.abs(tr.x - bl.x)
            local h = math.abs(tr.y - bl.y)
            if w > 0 and h > 0 then
                return cc.rect(x1, y1, w, h)
            end
        end
    end

    local nodePos = aNode:getParent():convertToWorldSpace(cc.p(aNode:getPosition()))
    local nodeAnchorPoint = cc.p(aNode:getAnchorPoint())

    ret.width = nodeSize.width * Adapter.MinScale
    ret.height = nodeSize.height * Adapter.MinScale
    ret.x = nodePos.x - ret.width * nodeAnchorPoint.x
    ret.y = nodePos.y - ret.height * nodeAnchorPoint.y

    return ret
end

local GuideLayer = class("GuideLayer", function()
    return cc.Layer:create()
end)

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数 params 中各个字段为：
    {
        eventID: 表现Id
        alwaysCallNext: 无论有无事件穿透区域，始终需要调用 nextStepCb 回调

        getCrystalRectCb: 获取透明区的回调函数, 参数: (eventId)
        getClickRectCb: 获取点击事件穿透区域的回调函数, 参数: (eventId)
        getHintPosCb: 获取精灵提示的位置
        nextStepCb: 通知调用者跳转到下一步的回调, 参数: (eventId)
    }
--]]
function GuideLayer:ctor(params)
    -- 该页面所有控件的容器
    self.mParentNode = cc.Node:create()
    self.mParentNode:setPosition(cc.p(0, 0))
    self:addChild(self.mParentNode)

    self:setGuideInfo(params)

    local function touchBegin(touch, event)
        if not self.mHasGuideParams or self.mTargetMissing then
            return false
        end
        if self.mParentNode and not (tolua and tolua.isnull and tolua.isnull(self.mParentNode)) and not self.mParentNode:isVisible() then
            return false
        end
        if (not self.mClickRect) or (not self.ok_) then
            -- Safety watchdog: if the 0.1s activation action was cancelled during scene transition,
            -- never permanently soft-lock touch input on the screen.
            if self.mParamsSetAt and (os.clock() - self.mParamsSetAt) > 1.5 then
                self.mTargetMissing = true
                self:setVisible(false, false)
                return false
            end
            return true
        end

        local isContain = cc.rectContainsPoint(self.mClickRect, touch:getLocation())
        if isContain then
            self.mTargetWasClicked = true
            if self.mAlwaysCallNext then
                self:gotoNextGuideView()
            end
        end
        return not isContain
    end
    local function touchMoved(touch, event)
        -- Todo
        return true
    end
    local function touchEnd(touch, event)
        if not self.mClickRect then
            return
        end

        -- 没有穿透区域的情况下，点击屏幕任何位置都需要通知调用者跳到下一步
        if self.mClickRect.width == 0 and self.mClickRect.height == 0 then
            local prevEventId = self.mEventID
            self:gotoNextGuideView()
            -- Watchdog: if nextStepCb failed to advance or remove GuideLayer, never soft-lock touches
            if not (tolua and tolua.isnull and tolua.isnull(self))
                and self.mEventID == prevEventId
                and self.mClickRect and self.mClickRect.width == 0 and self.mClickRect.height == 0 then
                self.mTargetMissing = true
                self.mClickRect = nil
                self:setVisible(false, false)
            end
        end
    end

    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN)
    tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED)
    tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED)

    local eventDispatcher = self:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)

    local function onNodeEvent(event)
        if "enter" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            -- Todo
        elseif "exit" == event then
            self:stopTargetTracker()
        end
    end
    self:registerScriptHandler(onNodeEvent)
    -- "Bỏ qua HD" button permanently disabled per product requirement.
    self.mSkipBtn = nil
end

-- 设置引导页面当前的引导步骤
--[[
-- 参数 params 中各个字段为：
    {
        eventID: 表现Id
        alwaysCallNext: 无论有无事件穿透区域，始终需要调用 nextStepCb 回调

        getCrystalRectCb: 获取透明区的回调函数
        getClickRectCb: 获取点击事件穿透区域的回调函数
        nextStepCb: 通知调用者跳转到下一步的回调
    }
 ]]
function GuideLayer:setGuideInfo(params)
    self:stopTargetTracker()
    self.mTargetMissing = false
    self.mTargetWasClicked = false
    self.mMissingTicks = 0
    self.mHadTargetRect = false
    if not params or not params.eventID or params.eventID == 0 then
        self.mHasGuideParams = false
        self.mTargetMissing = true
        self.mClickRect = nil
        self.ok_ = false
        self.mGetClickRectCb = nil
        self:setVisible(false, false)
        return
    end
    self.mHasGuideParams = true
    self.mParamsSetAt = os.clock()
    self.ok_ = false
    self.mIsMute = params.mute
    self:setVisible(true, false)
    self.mClickRect = nil  -- 置为nil是避免玩家点击太快跳过某些引导步骤，因为获取该值做了延迟处理。
    self.mDragToRect = nil -- 拖动到某个区域
    self.mAllowSound = true
    self.mGetClickRectCb = params.getClickRectCb

    -- dump(params)
    self.mEventID =  params.eventID

    self:stopAllActions()
    local moveAction = cc.DelayTime:create(0.1)
    local callFunc = cc.CallFunc:create(function()
        self.ok_ = true
        self.mEventID =  params.eventID
        self.mAlwaysCallNext = params.alwaysCallNext
        self.nextStepCb = params.nextStepCb
        self.getHintPosCb = params.getHintPosCb
        self.mGetClickRectCb = params.getClickRectCb
        self:setOpacityUI(params.getCrystalRectCb)
        self:setClickRect(params.getClickRectCb)
        self:analysisGuideInfo()
        self:startTargetTracker()
    end)
    self:runAction(cc.Sequence:create(moveAction, callFunc))
end

-- 设置
function GuideLayer:setVisible(visible, allowSound)
    self.mParentNode:setVisible(visible)

    self.mAllowSound = visible and allowSound == nil or allowSound
    if self.mAllowSound then
        self:playerGuideEffect()
    else
        if soundId then
            stopEffect(soundId)
            soundId = nil
        end
    end
end

function GuideLayer:getEventID( )
    -- body
    return self.mEventID
end

-- ========================== 私有函数 区域 ==========================
-- 设置可点击区域
function GuideLayer:setClickRect(getClickRectCb)
    self.mClickRect = self.mCrystalRect
    self.mDragToRect = nil
    if getClickRectCb then
        local ok, clickRect, dragRect = pcall(getClickRectCb, self.mEventID)
        if ok then
            self.mClickRect, self.mDragToRect = clickRect, dragRect
        else
            self.mClickRect, self.mDragToRect = nil, nil
        end
    end
    if isRectOnScreen(self.mClickRect) then
        self.mHadTargetRect = true
        self.mTargetMissing = false
    elseif self.mClickRect and (self.mClickRect.width or 0) > 0 and (self.mClickRect.height or 0) > 0 then
        -- Target rect exists in world space but is completely off-screen (e.g. preloaded chapter/scrolled out);
        -- NEVER swallow full-screen touches with an invisible off-screen target!
        self.mTargetMissing = true
        self.mClickRect = nil
        self:setVisible(false, false)
    elseif not self.mClickRect then
        self.mTargetMissing = true
        self:setVisible(false, false)
    else
        -- Zero-size rect: only valid for tap-anywhere dialog/hint steps; if an ePoint/eGoto step has no text and no target, dismiss safely.
        require("Config.GuideEventModel")
        local evModel = GuideEventModel and GuideEventModel.items and GuideEventModel.items[self.mEventID]
        local evType = evModel and evModel.eventTypeEnum
        local hasText = evModel and type(evModel.dialogList) == "string" and evModel.dialogList ~= ""
        if (evType == GuideEventType.ePoint or evType == GuideEventType.eGoto) and not hasText then
            self.mTargetMissing = true
            self.mClickRect = nil
            self:setVisible(false, false)
        end
    end
end

function GuideLayer:isEventStillCurrent(eventId)
    if not eventId or eventId == 0 or not GuideMng then
        return false
    end
    if GuideMng.isAllSkipped and GuideMng:isAllSkipped() then
        return false
    end
    if GuideMng:getGuideEventID(GuideMng.mainGuideId) == eventId then
        return true
    end
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId and GuideMng:getGuideEventID(otherGuideId) == eventId then
        return true
    end
    if GuideMng.getAppendGuideInfo then
        local _, _, appendEventId = GuideMng:getAppendGuideInfo()
        if appendEventId == eventId then
            return true
        end
    end
    if GuideMng.getSpecialGuide then
        local specialGuideId = GuideMng:getSpecialGuide()
        if specialGuideId and GuideMng:getGuideEventID(specialGuideId) == eventId then
            return true
        end
    end
    return false
end

function GuideLayer:stopTargetTracker()
    if self.mTrackNode and not (tolua and tolua.isnull and tolua.isnull(self.mTrackNode)) then
        self.mTrackNode:stopAllActions()
    end
end

function GuideLayer:startTargetTracker()
    self:stopTargetTracker()
    if not self.mGetClickRectCb or not self.mGuideInfo then
        return
    end
    local evType = self.mGuideInfo.eventTypeEnum
    if evType ~= GuideEventType.ePoint and evType ~= GuideEventType.eGoto then
        return
    end
    if not self.mTrackNode or (tolua and tolua.isnull and tolua.isnull(self.mTrackNode)) then
        self.mTrackNode = cc.Node:create()
        self:addChild(self.mTrackNode)
    end
    self.mTrackNode:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.DelayTime:create(0.2),
        cc.CallFunc:create(function()
            self:syncTargetRect()
        end)
    )))
end

function GuideLayer:applyHintLayout()
    if not self.mClickRect then
        return
    end
    if self.mArrowSprite and not (tolua and tolua.isnull and tolua.isnull(self.mArrowSprite)) then
        if self.mClickRect.width == 0 or self.mClickRect.height == 0 then
            self.mArrowSprite:setVisible(false)
        else
            local tempRotation = self:getArrowRotation(cc.p(cc.rectGetMidX(self.mClickRect), cc.rectGetMidY(self.mClickRect)))
            self.mArrowSprite:setRotation(tempRotation)
            self.mArrowSprite:setPosition(cc.p(self.mClickRect.x + self.mClickRect.width / 2,
                self.mClickRect.y + self.mClickRect.height / 2))
            self.mArrowSprite:setVisible(true)
        end
    end

    local hintPos, needFlipX
    if self.getHintPosCb then
        local ok, pos, flip = pcall(self.getHintPosCb, self.mEventID)
        if ok and pos then
            hintPos, needFlipX = pos, flip
        else
            hintPos, needFlipX = self:getHintViewPos(self.mClickRect)
        end
    else
        hintPos, needFlipX = self:getHintViewPos(self.mClickRect)
    end
    if self.mHintBgSprite and not (tolua and tolua.isnull and tolua.isnull(self.mHintBgSprite)) then
        self.mHintBgSprite:setPosition(hintPos)
        self.mHintBgSprite:setFlippedX(needFlipX == true)
    end
    if self.mHintLabel and not (tolua and tolua.isnull and tolua.isnull(self.mHintLabel)) then
        self.mHintLabel:setPosition(hintPos)
    end
    if self.mHintEffect and self.mHintEffectOffset and not (tolua and tolua.isnull and tolua.isnull(self.mHintEffect)) then
        if needFlipX then
            self.mHintEffect:setRotationSkewY(180)
            self.mHintEffect:setPosition(cc.p(hintPos.x - self.mHintEffectOffset.width, hintPos.y - self.mHintEffectOffset.height))
        else
            self.mHintEffect:setRotationSkewY(0)
            self.mHintEffect:setPosition(cc.p(hintPos.x + self.mHintEffectOffset.width, hintPos.y - self.mHintEffectOffset.height))
        end
    end
end

function GuideLayer:syncTargetRect()
    if tolua and tolua.isnull and tolua.isnull(self) then
        return
    end
    if not self.mParentNode or not self.mParentNode:isVisible() or not self.mGetClickRectCb then
        return
    end
    -- If the guide step already advanced elsewhere, clean up any stale ring/finger immediately.
    if not self:isEventStillCurrent(self.mEventID) then
        self:stopTargetTracker()
        self.mClickRect = nil
        self.mTargetMissing = true
        if self.mViewNode and not (tolua and tolua.isnull and tolua.isnull(self.mViewNode)) then
            self.mViewNode:removeAllChildren()
        end
        self:setVisible(false, false)
        return
    end
    if not self.mHadTargetRect then
        return
    end

    local ok, newRect, newDrag = pcall(self.mGetClickRectCb, self.mEventID)
    local valid = ok and isRectOnScreen(newRect)
    if valid then
        self.mMissingTicks = 0
        self.mTargetMissing = false
        local moved = (not self.mClickRect)
            or math.abs((newRect.x or 0) - (self.mClickRect.x or 0)) > 2
            or math.abs((newRect.y or 0) - (self.mClickRect.y or 0)) > 2
            or math.abs((newRect.width or 0) - (self.mClickRect.width or 0)) > 2
            or math.abs((newRect.height or 0) - (self.mClickRect.height or 0)) > 2
        self.mClickRect = newRect
        self.mDragToRect = newDrag
        if moved then
            self:applyHintLayout()
        elseif self.mArrowSprite and not (tolua and tolua.isnull and tolua.isnull(self.mArrowSprite)) then
            self.mArrowSprite:setVisible(true)
        end
    else
        self.mMissingTicks = (self.mMissingTicks or 0) + 1
        -- Immediately hide stale pointer so it never points at empty space.
        if self.mArrowSprite and not (tolua and tolua.isnull and tolua.isnull(self.mArrowSprite)) then
            self.mArrowSprite:setVisible(false)
        end
        if self.mMissingTicks >= 3 then
            self:stopTargetTracker()
            if self.mTargetWasClicked and self.nextStepCb then
                self.mTargetWasClicked = false
                self:gotoNextGuideView()
            else
                self.mTargetMissing = true
                self.mClickRect = nil
                if self.mViewNode and not (tolua and tolua.isnull and tolua.isnull(self.mViewNode)) then
                    self.mViewNode:removeAllChildren()
                end
                self:setVisible(false, false)
            end
        end
    end
end

-- 根据透明区域获取默认的遮罩图片类型
--[[
-- 参数：
    crystalRect: 透明区域，是经过屏幕适配后的大小
-- 返回值：
    --
 ]]
function GuideLayer:getCoverPicType(crystalRect)
    if not crystalRect then
        return CrystalCoverType.eNormal
    end
    local tempWidth = crystalRect.width / Adapter.MinScale
    local tempHeight = crystalRect.height / Adapter.MinScale
    if (tempWidth / tempHeight) > 3 then -- 如果宽度是高度的3倍以上，这使用 "guide_6.png"
        return CrystalCoverType.eListCell
    elseif tempWidth > 500 and tempHeight > 300 then -- 如果宽度和高度都比较大，这使用 “guide_7.png”
        return CrystalCoverType.eBigView
    elseif tempWidth < 250 and tempHeight < 250 then -- 如果宽度和高度都比较小这使用 “guide_9.png”
        return CrystalCoverType.eSmallView
    else -- 其他情况都使用 “guide_8.png”
        return CrystalCoverType.eNormal
    end
end

-- 设置不透明区域
function GuideLayer:setOpacityUI(getCrystalRectCb)
    self.mCrystalRect = cc.rect(0, 0, 0, 0)
    -- Todo
end

-- 解析引导信息
function GuideLayer:analysisGuideInfo()
    self.mGuideInfoIndex = 1
    self.mGuideInfo = {}
    require("Config.GuideEventModel")
    local eventModel = GuideEventModel.items[self.mEventID]
    if not eventModel then
        return
    end

    self.mGuideInfo.eventTypeEnum = eventModel.eventTypeEnum
    if eventModel.eventTypeEnum == GuideEventType.ePoint then -- 指引
        self.mGuideInfo.dialogList = eventModel.dialogList
    else
        self.mGuideInfo.dialogList = ""
    end
    if eventModel.sound and eventModel.sound ~= "" then
        self.mGuideInfo.sound = eventModel.sound
    end

    self:setGuideView()
end

--
function GuideLayer:gotoNextGuideView()
    if not self.nextStepCb then
        print("GuideLayer:gotoNextGuideView self.nextStepCb is nil")
    end
    if self.mGuideInfo.eventTypeEnum == GuideEventType.eDailog then
        if self.mGuideInfoIndex > #self.mGuideInfo.dialogList  then
            if self.nextStepCb then
                self.nextStepCb(self.mEventID)
            else
                self:removeFromParent()
            end
        else
            self:setGuideView()
        end
    else
        if self.nextStepCb then
            self.nextStepCb(self.mEventID)
        else
            self:removeFromParent()
        end
    end
end

-- 设置引导内容
function GuideLayer:setGuideView()
    if not self.mViewNode then
        self.mViewNode = cc.Node:create()
        self.mViewNode:setPosition(cc.p(0, 0))
        self.mParentNode:addChild(self.mViewNode)
    end
    self.mViewNode:removeAllChildren()

    if self.mGuideInfo.eventTypeEnum == GuideEventType.ePoint then -- 指引
        self:setHintView()
        self:playerGuideEffect()
    elseif self.mGuideInfo.eventTypeEnum == GuideEventType.eDailog then -- 对话
        GuideMng:doShowDialogGuide(self, nil, nil, self.mEventID, function()
            self.nextStepCb(self.mEventID)
        end)
    elseif self.mGuideInfo.eventTypeEnum == GuideEventType.eGoto then -- 跳转
        self:setHintView()
        self:playerGuideEffect()
    else
        -- Todo
    end
end


-- 根据点击位置获取点击手指的旋转角度
function GuideLayer:getArrowRotation(clickPos)
    if not clickPos then
        return 0
    end
    local minPosX = 100 * Adapter.AutoScaleX
    local minPosY = 100 * Adapter.AutoScaleY
    local maxPosX = 1000 * Adapter.AutoScaleX
    local maxPosY = 540 * Adapter.AutoScaleY

    local ret = 0
    if clickPos.x <= minPosX then
        if clickPos.y < minPosY then -- 在左下角
            ret = -90
        end
    elseif clickPos.x >= maxPosX then
        if clickPos.y <= minPosY then -- 在右下角
            ret = 180
        elseif clickPos.y >= maxPosY then -- 在右上角
            ret = 90
        else -- 右侧
            ret = 135
        end
    else
        if clickPos.y <= minPosY then -- 底部
            ret = -135
        elseif clickPos.y >= maxPosY then -- 顶部
            ret = 45
        end
    end
    return ret
end

-- 根据点击区域获取提示内容的位置
function GuideLayer:getHintViewPos(clickRect)
    print_X(clickRect, "GuideLayer:getHintViewPos")
    local ret = cc.p(display.cx, display.cy)
    local needFlipX = false
    if not clickRect or clickRect.width == 0 and clickRect.height == 0 then
        return ret
    end

    local rectWidth, rectHeight = clickRect.width, clickRect.height
    local rectMidX, rectMidY = cc.rectGetMidX(clickRect), cc.rectGetMidY(clickRect)

    local minPosY = 250 * Adapter.AutoScaleY
    local maxPosY = 400 * Adapter.AutoScaleY

    if rectMidY < minPosY then -- 显示在上边
        ret.y = rectMidY + math.max(200 * Adapter.AutoScaleY, rectHeight / 2)
        if rectMidX > display.cx then -- 显示在左边
            ret.x = rectMidX - math.max(220 * Adapter.AutoScaleX, rectWidth / 2)
            needFlipX = true
        else -- 显示在右边
            ret.x = rectMidX + math.max(220 * Adapter.AutoScaleX, rectWidth / 2)
        end
    else
        if rectMidY > maxPosY then
            ret.y = rectMidY - math.max(200 * Adapter.AutoScaleY, rectHeight / 2)
        else
            ret.y = rectMidY - math.min(100 * Adapter.AutoScaleY, rectHeight / 2)
        end

        if rectMidX > display.cx then -- 显示在左边
            ret.x = rectMidX - math.max(220 * Adapter.AutoScaleX, rectWidth / 2)
            needFlipX = true
        else -- 显示在右边
            ret.x = rectMidX + math.max(220 * Adapter.AutoScaleX, rectWidth / 2)
        end
    end
    return ret, needFlipX
end

-- 显示提示引导内容
function GuideLayer:setHintView()
    if not self.mClickRect then
        print("GuideLayer:setHintView not self.mClickRect, so return")
        return
    end
    -- 提示背景的大小
    local hintBgSize = ui.getImageSize("guide_3.png")
    -- 指示箭头的大小
    local arrowSize = {
        height = 97,
        width = 96,
    }

    -- 云母
    local hintEffect = ui.newEffect({
        parent = self.mViewNode,
        effectName = "ui_yunmuzhengmian",
        position = cc.p(hintBgSize.width, -150),
        scale = 0.6 * Adapter.MinScale,
        loop = true,
        endRelease = true,
    })
    local effectOffset = cc.size((hintBgSize.width / 2 + 30) * Adapter.MinScale, (hintBgSize.height / 2 + 60) * Adapter.MinScale)

    -- 提示内容的背景
    local hintBgSprite = cc.Sprite:create("guide_3.png")
    hintBgSprite:setScale(Adapter.MinScale)
    self.mViewNode:addChild(hintBgSprite)
    -- 指示箭头
    local arrowSprite = cc.Node:create()
    self.mViewNode:addChild(arrowSprite)
    local tmp = ui.newEffect({
        parent = arrowSprite,
        effectName = "effect_ui_dianjitishi",
        animation = "tidian",
        scale = Adapter.MinScale,
        loop = true,    -- 是否循环显示
        endRelease = false
    })

    -- 拖动到目的区域
    if self.mDragToRect then
        local tmp  = ui.newEffect({
            parent     = arrowSprite,
            effectName = "effect_ui_dianjitishi",
            animation  = "tidian",
            scale      = Adapter.MinScale,
            loop       = true,    -- 是否循环显示
            endRelease = false
        })
        local x = cc.rectGetMidX(self.mDragToRect) - cc.rectGetMidX(self.mClickRect)
        local y = cc.rectGetMidY(self.mDragToRect) - cc.rectGetMidY(self.mClickRect)
        tmp:setPosition(x, y)
    end

    local effect = ui.newEffect({
        parent = arrowSprite,
        effectName = "effect_ui_dianjitishi",
        animation = "shouzhi",
        scale = Adapter.MinScale,
        loop = true,    -- 是否循环显示
        endRelease = false
    })

    -- 拖动到目的区域
    if self.mDragToRect then
        local x = cc.rectGetMidX(self.mDragToRect) - cc.rectGetMidX(self.mClickRect)
        local y = cc.rectGetMidY(self.mDragToRect) - cc.rectGetMidY(self.mClickRect)
        effect:runAction(cc.RepeatForever:create(
            cc.Sequence:create(
                cc.MoveTo:create(0.05, cc.p(-20, 20)),
                cc.MoveTo:create(1.1, cc.p(x-20, y+20))
            )
        ))
    end

    -- 提示内容的Label
    local hintLabel = ui.newLabel({
        text = self.mGuideInfo.dialogList,
        font = _FONT_DEFAULT,
        size = 22 * Adapter.MinScale,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        dimensions = cc.size(hintBgSize.width * 0.8 * Adapter.MinScale, hintBgSize.height * 0.8 * Adapter.MinScale)
    })
    hintLabel:setPosition(cc.p(hintBgSize.width / 2 * Adapter.MinScale, hintBgSize.height / 2* Adapter.MinScale))
    self.mViewNode:addChild(hintLabel)

    self.mArrowSprite = arrowSprite
    self.mHintBgSprite = hintBgSprite
    self.mHintLabel = hintLabel
    self.mHintEffect = hintEffect
    self.mHintEffectOffset = effectOffset

    if not self.mGuideInfo.dialogList or self.mGuideInfo.dialogList == "" then
        hintBgSprite:setVisible(false)
        hintLabel:setVisible(false)
        hintEffect:setVisible(false)
    end
    self:applyHintLayout()
end

-- 获取对话列表
--[[
-- 参数：
    dialogStr：对话数据列表的字符串形式
-- 返回值
    {
        {
            modelId = nil, -- 对话模型Id
            data = nil,  -- 对话内容
        },
        ...
    }
 ]]
function GuideLayer:getDialogList(dialogStr)
    local ret = {}

    if type(dialogStr) == "string" then
        local itemList = string.split(dialogStr, ";&||")
        for index, item in pairs(itemList) do
            local tempList = string.split(item, ";&,")
            if #tempList == 2 then
                local tempItem = {}
                tempItem.modelId = tonumber(tempList[1])
                tempItem.data = tempList[2]

                table.insert(ret, tempItem)
            end
        end
    end
    -- dump(ret)
    return ret
end

--[[
-- 参数
    priPlayMusic：优先播放的音效
 ]]
function GuideLayer:playerGuideEffect(priPlayMusic)
    local fileName = priPlayMusic   -- 音效文件名
    if not fileName or fileName == "" then
        if self.mAllowSound and self.mGuideInfo and self.mGuideInfo.sound then
            fileName = self.mGuideInfo.sound
        end
    end
    dump(lastGuidInfo, "AAAAAAAAAA:")
    print("BBBBBBBBBB:", self.mEventID, fileName)
    if not fileName or fileName == "" or lastGuidInfo.eventID == self.mEventID and lastGuidInfo.musicFile == fileName then
        print("CCCCCCCCCCCC")
        return
    end

    if soundId and (not self.mIsMute) then
        stopEffect(soundId)
        soundId = nil
    end

    if not self.mIsMute then
        soundId = playEffect(fileName..".mp3")
        if self.mEventID == 1642 then
            soundId = nil
        end
        lastGuidInfo = {eventID = self.mEventID, musicFile = fileName}
    end
end

return GuideLayer
