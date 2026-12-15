--[[
文件名：ContinuousSignLayer
描述：连续签到页面（又叫 开服奖励 或 连续签到7日）
创建人：liaoyuangang
创建时间：2014.06.19
-- ]]

--[[
-- 参数
onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]

local ContinuousSignLayer = class("ContinuousSignLayer", function(onCloseCallback)
local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
bgImage = "c_36.png",
title = TR("连续签到"),
closeBtnImage = "c_15.png",
onCloseCallback = function(self)
--- 新手引导逻辑
local otherGuideId = GuideMng:getOtherGuideId()
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    if eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
        self:nextStep(eventId, otherGuideId)
    end
end
--- 新手引导逻辑结束

if self.onCloseCallback then
    self.onCloseCallback(self)
else
self:removeFromParent()
end
end,
isEnterAction = true,
enterActionFunc = function(self)
self:createUi()
self:executeGuide()

end
}))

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

-- 礼包的状态
local giftStatus = {
eUnableOpen = 0,    -- 不能领取
eAbleOpen = 1,  -- 可以领取
eHadOpen = 2,   -- 已经领取
}
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数
onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function ContinuousSignLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mSignList = {} -- 七日签到数据记录
end

function ContinuousSignLayer:createUi()
    -- 重新设置基类中控件的位置
    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.84))
        self.mBgSprite:addChild(tempSprite)

        --
        tempSprite = cc.Sprite:create("c_72.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.9))
        self.mBgSprite:addChild(tempSprite)
    end

    -- 列表中每个Cell的大小
    self.mCellSize = cc.size(self.mBgSize.width * 0.9, 185)

    -- 连续签到提示
    local tempLabel = ui.newLabel({
    text = string.format(TR("连续登陆达%s七天%s，可以领取最高档奖励，中间断掉要重来！"), "{6C0101}", ColorList.black),
    font = _FONT_DEFAULT,                -- 显示的字体, 默认为 _FONT_DEFAULT
    size = 24,                          -- 显示字体的大小,默认为24号字
    color = ColorList.ccBlack,   -- 显示的颜色，默认为 ColorList.ccWhite
    outlineColor = nil,                 -- 描边的颜色，可选设置，不设置表示不需要描边
    outlineSize = 0,                    -- 描边的大小，可选设置，如果 outlineColor 为nil，该参数无效，默认为 1
    align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
    })
    tempLabel:setMaxLineWidth(self.mBgSize.width * 0.7)
    tempLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.78))
    self.mBgSprite:addChild(tempLabel)
    --    -- 提示与列表的分隔线
    --    local tempSprite = cc.Sprite:create("c_38.png")
    --    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.75))
    --    self.mBgSprite:addChild(tempSprite)
    self:createListView()
    -- 获取签到信息
    self:getSignDataRequest()
end

function ContinuousSignLayer:onEnterTransitionFinish()

end

-- 列表的tableview
function ContinuousSignLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mCellSize.width, self.mBgSize.height * 0.64))
    self.mListView:setPosition(cc.p((self.mBgSize.width - self.mCellSize.width) / 2, 45))
    self.mBgSprite:addChild(self.mListView)
    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function ContinuousSignLayer:refreshList()
    self.mListView:removeAllItems()
    self.mFirstAbleOpenIndex = nil
    for index = 1, #self.mSignList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index)
    end

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

-- 刷新列表中的一条记录
function ContinuousSignLayer:refreshListItem(index)
    if index < 1 then
        return
    end
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    -- cell 的背景
    local cellBgSprite = cc.Sprite:create("c_81.png")
    cellBgSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(cellBgSprite)

    -- 签到天数的背景
    local tempSprite = cc.Sprite:create("c_60.png")
    tempSprite:setScale(0.8)
    tempSprite:setPosition(cc.p(self.mCellSize.width * 0.15, self.mCellSize.height * 0.5))
    lvItem:addChild(tempSprite)
    -- 签到天数
    local tempLabel = ui.newLabel({
    text = string.format(TR("%d天"), index),
    font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
    size = 32,                          -- 显示字体的大小,默认为24号字
    color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
    needOutLine = true,
    align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
    x = self.mCellSize.width * 0.14,           -- x坐标， 默认为0
    y = self.mCellSize.height * 0.5,            -- y坐标，默认为0
    --        dimensions = cc.size(self.mBgSize.width * 0.7, 50),      -- 显示区域大小，默认不设置大小
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
    lvItem:addChild(tempLabel)

    -- 奖励预览
    require("Config.GiftLoginRelation")
    local tempItem = GiftLoginRelation.items[index]
    if tempItem then
        local tempList = AnalysisStrResList(tempItem.resourceList)
        local cardStartPosX = self.mCellSize.width * 0.3
        for index, item in pairs(tempList) do
            -- 创建卡牌
            local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
            tempCard:setCardData({
            resourceTypeSub = item.resourcetypeSub, -- 资源类型
            modelId = item.modelId,  -- 模型Id
            num = item.count, -- 资源数量
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eDebris}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
            })
            tempCard:setPosition(cc.p(cardStartPosX + (index - 1) * 120, self.mCellSize.height * 0.55))
            lvItem:addChild(tempCard)
        end
    end

    local tempData = self.mSignList[index]
    -- 获取按钮上文字的颜色
    local function getBtnTitleColor()
    local ret
    if tempData.Status == giftStatus.eAbleOpen then
        ret = ColorList.ccWhite
    else
    ret = cc.c3b(0xA8, 0xA8, 0xA8)
end
return ret
end

-- 领取按钮
local tempSize = cellBgSprite:getContentSize()
local tempButton = ui.newButton({
normalImage = (tempData.Status == giftStatus.eAbleOpen) and "c_7.png" or "c_84.png",
text = (tempData.Status == giftStatus.eHadOpen) and TR("已领取") or TR("领取"),
fontSize = 24,
textColor = ColorList.ccWhite, --getBtnTitleColor(),
outlineColor = (tempData.Status ~= giftStatus.eUnableOpen) and ColorList.ccOutline or nil,
position = cc.p(tempSize.width - 110, tempSize.height * 0.5),
clickAction = function()
if tempData.Status == giftStatus.eUnableOpen then
    ui.showFlashView({parent = self, text = string.format(TR("连续签到%d天后领取"), index)})
    return
elseif tempData.Status == giftStatus.eHadOpen then
ui.showFlashView({parent = self, text = TR("该礼包已领取")})
return
end
if checkBagSpace() == true then
    self:getGiftBoxRequest(index)
end
end,
})
cellBgSprite:addChild(tempButton)

print("tempData.status == giftStatus.eAbleOpen", tempData.status, giftStatus.eAbleOpen)
if tempData.Status == giftStatus.eAbleOpen then
    if not self.mFirstAbleOpenIndex then
        self.mFirstAbleOpenIndex = index
    else
    self.mFirstAbleOpenIndex = math.min(self.mFirstAbleOpenIndex, index)
end
end

tempData.drawButton = tempButton
end

--- 获取连续签到信息的数据请求
function ContinuousSignLayer:getSignDataRequest()
    LoadingWait:begin(self)    --
    HttpRequest("GiftLogin", "SignInfo", {}, function(retVal)
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        self.mSignList = retVal.Value and retVal.Value.GiftList or {}
        -- 刷新页面
        self:refreshList()

        print("self.mFirstAbleOpenIndex", self.mFirstAbleOpenIndex)
        if not self.mIsNotFirstReq and self.mFirstAbleOpenIndex then
            self.mIsNotFirstReq = true
            local listViewSize = self.mListView:getContentSize()
            local cellCount = #self.mSignList

            local offsetMinY = listViewSize.height - self.mCellSize.height * cellCount
            local offsetY = self.mCellSize.height * (self.mFirstAbleOpenIndex - 1 - cellCount) + listViewSize.height
            if offsetY > 0 then
                offsetY = 0
            elseif offsetY < offsetMinY then
            offsetY = offsetMinY
        end
        self.mListView:forceDoLayout()
        self.mListView:getInnerContainer():setPosition(cc.p(0, offsetY))
    end
end
end)
end

--- 领取礼包的数据请求
--[[
-- 参数：
num: 连续签到的次数
-- 返回值：无
]]
function ContinuousSignLayer:getGiftBoxRequest(Id)
    --- 新手引导逻辑
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
        if eventId == 193 then -- 箭头指向第一天奖励后方的“领取”按钮
            GuideMng:addGuideOrdinal(otherGuideId)
        end
    end
    --- 新手引导逻辑结束

    LoadingWait:begin(self)    --
    HttpRequest("GiftLogin", "DrawGiftBox", {Id}, function(retVal) -- Id = Id
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        for index, item in pairs(self.mSignList) do
            if item.Id == Id then
                item.Status = giftStatus.eHadOpen   -- 修改为已领取
                self:refreshListItem(index)
                break
            end
        end

        -- 提示获得的物品
        if retVal.Value then
            self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function(target)
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 1931 then -- 精灵引导指向奖励界面的确定按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            self.mMessageBoxLayer:removeFromParent()
            self.mMessageBoxLayer = nil
        end,
        })
        self:addChild(self.mMessageBoxLayer)
        self.mMessageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList)
    end
end

--- 新手引导逻辑
local otherGuideId = GuideMng:getOtherGuideId()
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    if eventId == 1931 then -- 箭头指向第一天奖励后方的“领取”按钮
        self:executeGuide()
    end
end
--- 新手引导逻辑结束
end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function ContinuousSignLayer:executeGuide()
    local function createGuideLayer(parent, eventId)
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end

    self.mGuideLayer = require("Guide.GuideLayer").new({
    eventID = eventId,
    getCrystalRectCb = handler(self, self.getGuideCrystalRect),
    getClickRectCb = handler(self, self.getClickRect),
    nextStepCb = handler(self, self.nextStep),
    })
    self.mGuideLayer:setPosition(cc.p(0, 0))
    parent:addChild(self.mGuideLayer)
end

local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)
    if eventId == 193 -- 箭头指向第一天奖励后方的“领取”按钮
        or eventId == 1931 -- 精灵引导指向奖励界面的确定按钮
        or eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
        if eventId == 1931 then
            if self.mMessageBoxLayer then
                createGuideLayer(self.mMessageBoxLayer, eventId)
                return
            end
        else
        self.mListView:setTouchEnabled(true)
        createGuideLayer(self, eventId)
        return
    end
end
end

-- 如果当前步骤没有在该页面内，则不需要引导页面对象了
if self.mGuideLayer then
    self.mGuideLayer:removeFromParent()
    self.mGuideLayer = nil
end
end

--- 获取引导的透明区域
--[[
-- 参数：
eventId：事件ID
]]
function ContinuousSignLayer:getGuideCrystalRect(eventId)
    if eventId == 193 then -- 箭头指向第一天奖励后方的“领取”按钮
        if self.mFirstAbleOpenIndex and self.mFirstAbleOpenIndex  > 0 and self.mFirstAbleOpenIndex <= #self.mSignList then
            return getControlWorldSpaceRect(self.mSignList[self.mFirstAbleOpenIndex ].drawButton)
        end
    elseif eventId == 1931 then -- 精灵引导指向奖励界面的确定按钮
    local tempList = self.mMessageBoxLayer.mBbtnInfoList
    local tempCount = tempList and #tempList or 0
    if tempCount > 0 then
        return getControlWorldSpaceRect(tempList[#tempList].button)
    end
elseif eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
return getControlWorldSpaceRect(self.mCloseButton)
end

return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function ContinuousSignLayer:getClickRect(eventId)
    if eventId == 193 then -- 箭头指向第一天奖励后方的“领取”按钮
        if self.mFirstAbleOpenIndex and self.mFirstAbleOpenIndex  > 0 and self.mFirstAbleOpenIndex <= #self.mSignList then
            return getControlWorldSpaceRect(self.mSignList[self.mFirstAbleOpenIndex ].drawButton)
        end
    elseif eventId == 1931 then -- 精灵引导指向奖励界面的确定按钮
    local tempList = self.mMessageBoxLayer.mBbtnInfoList
    local tempCount = tempList and #tempList or 0
    if tempCount > 0 then
        return getControlWorldSpaceRect(tempList[#tempList].button)
    end
elseif eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
return getControlWorldSpaceRect(self.mCloseButton)
end

return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function ContinuousSignLayer:nextStep(eventId, guideId)
    if eventId == 193 -- 箭头指向第一天奖励后方的“领取”按钮
        or eventId == 1931 -- 精灵引导指向奖励界面的确定按钮
        or eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return ContinuousSignLayer
