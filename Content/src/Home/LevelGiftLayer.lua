--[[
文件名：LevelGiftLayer
描述：等级礼包页面
创建人：liaoyuangang
创建时间：2014.06.19
-- ]]

--[[
-- 参数
onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]

local LevelGiftLayer = class("LevelGiftLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
bgImage = "c_36.png",
title = TR("等级礼包"),
closeBtnImage = "c_15.png",
onCloseCallback = function(self)
--- 新手引导逻辑
local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
if eventId == 127 then -- 精灵引导指向等级礼包界面的关闭按钮
    self:nextStep(eventId)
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
end
}))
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
function LevelGiftLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self:registerScriptHandler(function(event)
    if "enter" == event then
        -- Todo
    elseif "exit" == event then
    -- Todo
elseif "enterTransitionFinish" == event then
-- 执行该页面的新手引导
self:enterTransitionFinish()
elseif "exitTransitionStart" == event then
-- Todo
end
end)
end

function LevelGiftLayer:createUi()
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

    -- 组织列表的显示数据  self.mViewDataList
    self:refreshViewDataList(nil, true)
    -- 创建显示等级礼包的列表
    self:createListView()
    -- 获取等级礼包初始化数据
    self:getLvGiftBagsRequest()
end

function LevelGiftLayer:enterTransitionFinish()
    --    self:createUi()
end

-- 组织列表的显示数据
--[[
-- 参数
canDrawIdList: 可以领取的礼包Id列表，格式为 {Id1, Id2, ....}
]]
function LevelGiftLayer:refreshViewDataList(canDrawIdList, isFirst)
    self.mViewDataList = {}
    local playerLv = NetworkResData:getPlayerInfo().Lv
    require("Config.GiftLvRelation")
    for lv, item in pairs(GiftLvRelation.items) do
        local viewItem = {}
        viewItem.Lv = lv
        viewItem.resourceList = AnalysisStrResList(item.resourceList)

        viewItem.status = (lv > playerLv or isFirst) and giftStatus.eUnableOpen or giftStatus.eHadOpen
        if canDrawIdList then
            for k, v in pairs(canDrawIdList) do
                if tonumber(v) == lv then
                    viewItem.status = giftStatus.eAbleOpen
                    break
                end
            end
        end
        table.insert(self.mViewDataList, viewItem)
    end
    table.sort(self.mViewDataList, function(item1, item2)
    return item1.Lv < item2.Lv
end)
end

-- 列表的tableview
function LevelGiftLayer:createListView()
    self.mListView = require("Common.SliderTableView").new({
    width = self.mCellSize.width,
    height = self.mBgSize.height * 0.73,
    isVertical = true,
    selectIndex = 0,
    selItemOnMiddle = false,
    itemCountOfSlider = function(sliderView)
    return #self.mViewDataList
end,
itemSizeOfSlider = function(sliderView)
return self.mCellSize.width, self.mCellSize.height
end,
sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
if index >= #self.mViewDataList or index < 0 then
    return
end
local tempIndex = index + 1
itemNode:removeAllChildren()

-- cell 的背景
local cellBgSprite = cc.Sprite:create("c_81.png")
cellBgSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
itemNode:addChild(cellBgSprite)

-- 当前cell需要显示的数据
local tempData = self.mViewDataList[tempIndex]
-- 奖励预览
if tempData then
    -- 显示等级的背景
    local tempSprite = cc.Sprite:create("djlb_1.png")
    tempSprite:setScale(0.8)
    tempSprite:setPosition(cc.p(self.mCellSize.width * 0.15, self.mCellSize.height * 0.5))
    itemNode:addChild(tempSprite)
    -- 显示等级
    local tempLabel = ui.newLabel({
    text = string.format("%d ", tempData.Lv),
    font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
    size = 32,                          -- 显示字体的大小,默认为24号字
    color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
    needOutLine = true,
    align = ui.TEXT_ALIGN_RIGHT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
    x = self.mCellSize.width * 0.125,           -- x坐标， 默认为0
    y = self.mCellSize.height * 0.5,            -- y坐标，默认为0
    --            dimensions = cc.size(150, 100),      -- 显示区域大小，默认不设置大小
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0))
    itemNode:addChild(tempLabel)

    -- 奖励预览列表
    local cardStartPosX = self.mCellSize.width * 0.3
    for index, item in ipairs(tempData.resourceList) do
        -- 创建卡牌
        local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
        tempCard:setCardData({
        resourceTypeSub = item.resourcetypeSub, -- 资源类型
        modelId = item.modelId,  -- 模型Id
        num = item.count, -- 资源数量
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eDebris}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
        })
        tempCard:setPosition(cc.p(cardStartPosX + (index - 1) * 120, self.mCellSize.height * 0.55))
        itemNode:addChild(tempCard)
    end
    -- 获取按钮上文字的颜色
    local function getBtnTitleColor()
    local ret
    if tempData.status == giftStatus.eAbleOpen then
        ret = ColorList.ccWhite
    else
    ret = cc.c3b(0xA8, 0xA8, 0xA8)
end
return ret
end
-- 领取按钮
local tempSize = cellBgSprite:getContentSize()
local tempButton = ui.newButton({
normalImage = (tempData.status == giftStatus.eAbleOpen) and "c_7.png" or "c_84.png",
text = (tempData.status == giftStatus.eHadOpen) and TR("已领取") or TR("领取"),
fontSize = 24,
textColor = ColorList.ccWhite, -- getBtnTitleColor(),
outlineColor = (tempData.status ~= giftStatus.eUnableOpen) and ColorList.ccOutline or nil,
position = cc.p(tempSize.width - 110, tempSize.height * 0.5),
clickAction = function()
if tempData.status == giftStatus.eUnableOpen then
    ui.showFlashView({parent = self, text = string.format(TR("升级到%d级后可领取"), tempData.Lv),})
    return
elseif tempData.status == giftStatus.eHadOpen then
ui.showFlashView({parent = self, text = TR("该礼包已领取"),})
return
end

if checkBagSpace() == true then
    self:drawGiftBagsRequest(tempData.Lv)
end
end,
})
cellBgSprite:addChild(tempButton)

-- 新手引导用
tempData.drawButton = tempButton
end
end,
selectItemChanged = function(sliderView, selectIndex)
-- Todo
end,
})
self.mListView:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 40))
self.mBgSprite:addChild(self.mListView)
end

-- 获取第一条可以领取的index
function LevelGiftLayer:getFirstAbleOpenIndex()
    if not self.mViewDataList then
        return 1
    end

    local ret
    for index, item in pairs(self.mViewDataList) do
        if item.status == giftStatus.eAbleOpen then
            ret = math.min(ret or 100, index)
        end
    end
    return ret or 1
end

-- 获取等级礼包的初始化数据请求
--[[
-- 等级礼包数据的格式为:
{
Bags:[1,2,3,4]对应礼包的id
}
]]
function LevelGiftLayer:getLvGiftBagsRequest()
    LoadingWait:begin(self)    --
    HttpRequest("GiftLv", "LvGiftBags", {}, function(retVal)
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        self:refreshViewDataList(retVal.Value.Bags)

        if not self.mIsNotFirstReq then
            self.mIsNotFirstReq = true
            local tempIndex = self:getFirstAbleOpenIndex()
            local offsetY = self.mCellSize.height * (tempIndex - 1) + self.mListView:getContentSize().height
            self.mListView:setContentOffset(cc.p(0, offsetY))
        end
        self.mListView:reloadData()

        -- 执行该页面的新手引导
        self:executeGuide()
    end
end)
end

-- 领取等级礼包数据请求
function LevelGiftLayer:drawGiftBagsRequest(level)
    --- 新手引导逻辑
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId == 125 then -- 精灵引导指向等级礼包界面的领取按钮
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end
    --- 新手引导逻辑结束

    LoadingWait:begin(self)    --
    HttpRequest("GiftLv", "DrawGiftBags", {level}, function(retVal) -- Id = level
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        -- 更新显示列表的数据
        for index, item in pairs(self.mViewDataList) do
            if item.Lv == level then
                item.status = giftStatus.eHadOpen
                self.mListView:refreshItem(index - 1)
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
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 126 then -- 精灵引导指向奖励界面的确定按钮
                self:nextStep(eventId)
            end

            self.mMessageBoxLayer:removeFromParent()
            self.mMessageBoxLayer = nil
        end,

        DIYUiCallback = function(target, BgSprite, mBgSize)
    end
    })
    self:addChild(self.mMessageBoxLayer)
    self.mMessageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList, nil, nil, function()
    -- 执行该页面当前的新手引导
    self:executeGuide()
end)
end
--- 新手引导逻辑
local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
if eventId == 126 then -- 精灵引导指向奖励界面的确定按钮
    self:executeGuide()
end
--- 新手引导逻辑结束
end
end)

-- 执行该页面当前的新手引导
self:executeGuide()
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function LevelGiftLayer:executeGuide()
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

-- 获取强制引导的当前步骤的eventId
local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
print("eventId:", eventId)
if eventId == 125  -- 精灵引导指向等级礼包界面的领取按钮
    or eventId == 126 -- 精灵引导指向奖励界面的确定按钮
    or eventId == 127 then -- 精灵引导指向等级礼包界面的关闭按钮
    if eventId == 126 then
        if self.mMessageBoxLayer then
            createGuideLayer(self.mMessageBoxLayer, eventId)
            return
        end
    else
    --            self.mListView:setTouchEnabled(false)
    createGuideLayer(self, eventId)
    return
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
function LevelGiftLayer:getGuideCrystalRect(eventId)
    if eventId == 125 then -- 精灵引导指向等级礼包界面的领取按钮
        return getControlWorldSpaceRect(self.mViewDataList[1].drawButton)
    elseif eventId == 126 then-- 精灵引导指向奖励界面的确定按钮
    local tempList = self.mMessageBoxLayer.mBbtnInfoList
    local tempCount = tempList and #tempList or 0
    if tempCount > 0 then
        return getControlWorldSpaceRect(tempList[#tempList].button)
    end
elseif eventId == 127 then -- 精灵引导指向等级礼包界面的关闭按钮
return getControlWorldSpaceRect(self.mCloseButton)
end

return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function LevelGiftLayer:getClickRect(eventId)
    if eventId == 125 then -- 精灵引导指向等级礼包界面的领取按钮
        return getControlWorldSpaceRect(self.mViewDataList[1].drawButton)
    elseif eventId == 126 then-- 精灵引导指向奖励界面的确定按钮
    local tempList = self.mMessageBoxLayer.mBbtnInfoList
    local tempCount = tempList and #tempList or 0
    if tempCount > 0 then
        return getControlWorldSpaceRect(tempList[#tempList].button)
    end
elseif eventId == 127 then -- 精灵引导指向等级礼包界面的关闭按钮
return getControlWorldSpaceRect(self.mCloseButton)
end

return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function LevelGiftLayer:nextStep(eventId)
    GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    --    GuideMng:setGuideOrdinal(GuideMng.mainGuideId, 2)

    self:executeGuide()
end

return LevelGiftLayer
