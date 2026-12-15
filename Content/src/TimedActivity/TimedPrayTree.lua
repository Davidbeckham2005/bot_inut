--[[
文件名：TimedPrayTree
描述：  许愿树
创建人：黄涛（大）
创建时间：2015.06.05
-- ]]
local Ctrl = require("Common.Ctrl")
local CacheData = require("Common.PlayerCacheData")
local TimedPrayTree = class("EquipmentComposeLayer", function()
return Ctrl.newNode()
end)
--[[
activity.id = v.SubModuleId
activity.enumId = v.Id
activity.name = v.Name

activity.index = i
activity.size = size
activity.parent = self
activity.player = player
activity.updateHandler = updateHandler
activity.bubbleHandler = bubbleHandler
activity.rechargeHandler = rechargeHandler
--]]
function TimedPrayTree:ctor(params)
    self.mParent = params.parent
    self.mSize =  params.size
    self:setContentSize(params.size)
    self:createUi(params)
    self.mUpdater = params.updateHandler

    local cache = CacheData:get("TimedPrayTree")

    if not cache  then
        self:requestTreeData()
    else
    self.mNeedDiamond = cache.NeedNum
    self.mCurrentDiamond = cache.Num
    self.mTotalDay = cache.RewardNum
    self:refreshUi(cache.EndTime, cache.NeedNum, cache.Num, self.mTotalDay)
    self:createListView(cache.RewardList)
end

end
function TimedPrayTree:createUi(params)
    -- list背景底图
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    local bgFrameSize = cc.size(params.size.width - 20, params.size.height - 110)
    bgFrame:setPreferredSize(bgFrameSize)
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(10, 15))
    self:addChild(bgFrame)

    --右边地图
    local rightBgSprite = cc.Sprite:create("xshd_23.png")
    rightBgSprite:setAnchorPoint(cc.p(0.5, 1))
    rightBgSprite:setPosition(bgFrameSize.width / 2, bgFrameSize.height - 10)
    bgFrame:addChild(rightBgSprite)

    -- 充值按钮
    local rechargeButton = ui.newButton({
    normalImage = "c_77.png",
    text        = TR("立即充值"),
    clickAction = function()
    params.rechargeHandler()
end,
})
rechargeButton:setPosition(cc.p(params.size.width - 100, params.size.height - 30))
self:addChild(rechargeButton, 1)

--提示语
self.mTishi = ui.newLabel({
text        = string.format(TR("活动期间，累计充满{fbfe00}%d{db_1111.png}{ffffff}可激活许愿树，领取{fbfe00}%d{ffffff}天许愿奖励"),0,0),
needOutLine = true,
font        = _FONT_PANGWA,
size        = 23,
})
rightBgSprite:addChild(self.mTishi)
self.mTishi:setAnchorPoint(cc.p(0,0.5))
self.mTishi:setPosition(cc.p(10,20))

--活动倒计时
local timeSpot = ui.newSprite("jchd_4.png")
timeSpot:setPosition(cc.p(10, params.size.height-30))
self:addChild(timeSpot)

local time = ui.newLabel({
text        = string.format(TR("%s活动倒计时:%s"), "{fbfe00}", "{jchd_5.png}"),
needOutLine = true,
font        = _FONT_PANGWA,
size        = 25,
})
self:addChild(time)
time:setAnchorPoint(cc.p(0,1))
time:setPosition(cc.p(30, params.size.height-10))

self.mTimeLabel = ui.newLabel({
text        = "",
needOutLine = true,
font        = _FONT_PANGWA,
size        = 25,
color       = cc.c3b(90, 230, 230),
})
self:addChild(self.mTimeLabel)
self.mTimeLabel:setAnchorPoint(cc.p(0,1))
self.mTimeLabel:setPosition(cc.p(215, params.size.height-15))

--当前已充值
local chargeSpot = ui.newSprite("jchd_4.png")
chargeSpot:setPosition(cc.p(10, params.size.height - 70))
self:addChild(chargeSpot)

local charge = ui.newLabel({
text        = string.format(TR("%s当前已充值:%s"), "{fbfe00}", "{jchd_5.png}"),
needOutLine = true,
font        = _FONT_PANGWA,
size        = 25,
})
self:addChild(charge)
charge:setAnchorPoint(cc.p(0, 0.5))
charge:setPosition(cc.p(30, params.size.height - 70))

self.mChargeLabel = ui.newLabel({
text        = "{FFFFFF}",
needOutLine = true,
font        = _FONT_PANGWA,
size        = 25,
color       = cc.c3b(90, 230, 230)
})
self:addChild(self.mChargeLabel)
self.mChargeLabel:setAnchorPoint(cc.p(0, 0.5))
self.mChargeLabel:setPosition(cc.p(215, params.size.height - 70))
end
--[[
--time:时间戳
--needDiamond:需要的钻石
--currentDiamond:当前钻石
--day:几天奖励
-- ]]
function TimedPrayTree:refreshUi(missTime, needDiamond, currentDiamond,day)
    if needDiamond > currentDiamond then
        self.mChargeLabel:setString(string.format("{db_1111.png}%d",currentDiamond))
    else
    self.mChargeLabel:setString(string.format("{db_1111.png}%d",currentDiamond))
end
self.mTishi:setString(string.format(TR("活动期间，累计充满{fbfe00}%d{db_1111.png}{ffffff}可激活许愿树，领取{fbfe00}%d{ffffff}天许愿奖励"),needDiamond,day))

--计时器
self.mTimeLabel:scheduleUpdateWithPriorityLua(function()
local serverTime = NetworkResData:getCurrentTime()
local time = missTime - serverTime
if time <= 0 then
    self.mTimeLabel:setString("00:00:00")
else
local h,m,s = getDateFromSeconds(time, true)
self.mTimeLabel:setString(string.format("%02d:%02d:%02d", h, m, s))
end
end, 1)

end

function TimedPrayTree:createListView(reWardList)
    local bgFrameSize = cc.size(self.mSize.width - 20, self.mSize.height - 110)
    local listSize = cc.size(bgFrameSize.width - 20, bgFrameSize.height - 238)
    local listCellSize = cc.size(listSize.width, 140)

    local function cellHandler(parent, index)
    local cellSize = parent:getContentSize()

    -- 多少天底图
    local dayBg = cc.Sprite:create("ggzj_3.png")
    dayBg:setScale(0.7)
    parent:addChild(dayBg)
    dayBg:setPosition(cc.p(cellSize.width * 0.06, cellSize.height * 0.5))

    -- X天
    local text = ui.newLabel({
    text        = reWardList[index].Days .. TR("天"),
    size        = 30,
    font        = _FONT_PANGWA,
    needOutLine = true
    })
    text:setColor(ColorList.ccGold)
    text:setPosition(cc.p( cellSize.width * 0.06, cellSize.height * 0.5))
    parent:addChild(text)

    --领取按钮
    local button  = ui.newButton({
    normalImage= "c_8.png",
    text= TR("领取"),
    clickAction= function()
    self.mIndex =  self.mListview:getIndex(parent)

    if reWardList[index].CanDraw == 0 then
        if self.mCurrentDiamond < self.mNeedDiamond then
            ui.showFlashView({parent = self.mParent, text = TR("请先充值激活许愿树！")})
        else
        ui.showFlashView({parent = self.mParent, text = TR("只能领取当天的奖励哦！")})
    end
    return
end
self:requestReward(reWardList[index].Days)
end
})
button:setPosition(cellSize.width * 0.9, cellSize.height * 0.5)
parent:addChild(button)

if  reWardList[index].CanDraw ~= 1  then
    button:loadTextures("c_183.png", "c_183.png")
end

local lineSprite = ui.newScale9Sprite("c_19.png")
lineSprite:setContentSize(cc.size(cellSize.width-30, 8))
lineSprite:setPosition(cc.p(cellSize.width * 0.48, 0))
parent:addChild(lineSprite)

--奖励的listiew
local tempListView = ccui.ListView:create()
tempListView:setContentSize(cc.size(cellSize.width * 0.65, 130))
tempListView:setPosition(cc.p(cellSize.width * 0.15, 5))
tempListView:setDirection(ccui.ScrollViewDir.horizontal)
tempListView:setTouchEnabled(true)
tempListView:setBounceEnabled(true)
parent:addChild(tempListView)

local cardInfor = splitStrBySep(reWardList[index].ResourceList,"||")
local goodsInfor = {}
for j,v in pairs(cardInfor) do
    local temp = splitStrBySep(v,",")
    table.insert(goodsInfor,temp)
end
for index, item in ipairs(goodsInfor) do
    local cellSize = cc.size(120, 130)
    local cell = ccui.Layout:create()
    cell:setContentSize(cellSize)

    local tempCard = createCardNode({resourceTypeSub = tonumber(item[1]), modelId = tonumber(item[2]),num = tonumber(item[3]),cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true})
    local tempSize = tempCard:getContentSize()
    tempCard:setPosition(cc.p(tempSize.width / 2, 75))
    cell:addChild(tempCard)
    tempListView:pushBackCustomItem(cell)
end

if #goodsInfor < 4 then
    tempListView:setBounceEnabled(false)
end

end

self.mListview = ui.newListView({
direction   = "vertical",
viewSize    = listSize,
itemSize    = listCellSize,
itemCount   = #reWardList,
cellHandler = cellHandler,
})
self.mListview:setPosition(20, 18)
self:addChild(self.mListview)
self.mListview:reloadData()
end

function TimedPrayTree:requestTreeData()
    LoadingWait:begin(self)
    HttpRequest("TimedHopetreeInfo","GetInfo", nil, handler(self, self.responseTreeData))
end
function TimedPrayTree:responseTreeData(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mNeedDiamond = event.Value.NeedNum
        self.mCurrentDiamond =  event.Value.Num
        self.mTotalDay = event.Value.RewardNum
        self.mEndTime = event.Value.EndTime
        self:refreshUi(self.mEndTime, self.mNeedDiamond, self.mCurrentDiamond, self.mTotalDay)
        self:createListView(event.Value.RewardList)

        CacheData:set("TimedPrayTree", event.Value)
    end
end
--[[
--领取奖励
-- ]]
function TimedPrayTree:requestReward(id)
    LoadingWait:begin(self)
    HttpRequest("TimedHopetreeInfo","DrawReward", {id}, handler(self, self.responseReward))
end

function TimedPrayTree:responseReward(event)
    LoadingWait:ends()
    if event and event.Status == 0 then

        local messageBoxLayer = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        title = TR("奖励"),
        closeBtnImage = "c_15.png",
        middleBtnTitle = TR("确定"),
        DIYUiCallback = function(target,BgSprite,mBgSize)
    end
    })
    self.mParent:addChild(messageBoxLayer)
    messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList)

    self.mListview:removeItem(self.mIndex)

    if self.mUpdater then
        self.mUpdater()
    end

    local cache ={}
    cache.NeedNum = self.mNeedDiamond
    cache.Num = self.mCurrentDiamond
    cache.RewardNum = self.mTotalDay
    cache.EndTime = self.mEndTime
    cache.RewardList = event.Value.RewardList

    CacheData:set("TimedPrayTree", cache)
end
end

return TimedPrayTree
