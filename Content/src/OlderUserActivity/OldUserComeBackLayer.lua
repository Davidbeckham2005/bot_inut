--[[
文件名:OldUserComeBackLayer.lua
文件描述：老友回归界面
创建人:ydl
创建时间:2016.7.6
]]

--全局枚举
RewardType = {
eBack = 1,      -- 回归礼包
eDaily = 2,     -- 每日礼包
}

local OldUserComeBackLayer = class("OldUserComeBackLayer",function ()
return require("Common.ModalColorLayer").new({
bgImage = "ls_1.png",
closeBtnImage = "c_15.png",
closeBtnPos = cc.p(910, 450),
onCloseCallback = function (self)
self:removeFromParent()
end
})

end)

--初始化
function OldUserComeBackLayer:ctor( ... )
    --奖励列表
    self.mRewardList = {}
    --当前的领取天数
    self.mCurrentDay = 0
    --活动开放时间
    self.mOpenTime = 0
    --剩余时间
    self.mLeftTime = 0
    --是否接受回归奖励
    self.mIsReceiveBackReward = nil
    --是否接受日常奖励
    self.mIsReceiveDailyReward = nil
    --请求获得奖励信息
    self:requestGetRewardInfo()

end

--创建UI
function OldUserComeBackLayer:createUI()

    --创建持续时间
    self:createTimeLabel()

    --判断礼包领取状态
    if  not self.mIsReceiveBackReward then
        self:createReward(RewardType.eBack)
    else
    self:createReward(RewardType.eDaily)
end
end

function OldUserComeBackLayer:createReward(type)

    self:createListView(type)
    local pic,txt= nil,nil
    if type == RewardType.eDaily then
        self.mBgSprite:setTexture("ls_2.png")
        if self.mIsReceiveDailyReward then
            pic = "c_134.png"
            txt = TR("已领取")
        else
        pic = "c_7.png"
        txt = TR("领取")
    end
    self.mButton = ui.newButton({
    normalImage = pic,
    text = txt,
    textColor = ColorList.ccWhite,
    position = cc.p(570, 40),
    clickAction = function()
    self:requestReceiveDailyReward()
end,
})
self.mBgSprite:addChild(self.mButton)
local totalOpenTime = 10
local dec = ui.newLabel{
text = string.format(TR("每天可领取一次，可领取%d天"),totalOpenTime),
size = 20,
font = _FONT_DEFAULT,
needOutLine = true,
color = ColorList.ccGold,
}
dec:setPosition(cc.p(570,90))
self.mBgSprite:addChild(dec)
--显示领取的次数
local timeDec = ui.newLabel{
text = string.format("%d/%d",self.mCurrentDay + 1,totalOpenTime),
size = 20,
font = _FONT_DEFAULT,
color = ColorList.ccGold,
needOutLine = true,
}
timeDec:setPosition(cc.p(720,40))
self.mBgSprite:addChild(timeDec)
elseif type == RewardType.eBack then
if self.mIsReceiveBackReward then
    pic = "c_134.png"
    txt = TR("已领取")
else
pic = "c_7.png"
txt = TR("领取")
end
self.mRewardButton = ui.newButton({
normalImage = pic,
text = txt,
textColor = ColorList.ccWhite,
position = cc.p(570, 70),
clickAction = function()
self:requestReceiveBackReward()
end,
})
self.mBgSprite:addChild(self.mRewardButton)
end

end

function OldUserComeBackLayer:refreshButton()
    local btn = ui.newButton({
    normalImage = "c_134.png",
    text = TR("已领取"),
    textColor = ColorList.ccWhite,
    position = cc.p(570, 40),
    clickAction = function()
    self:requestReceiveDailyReward()
end,
})
self.mBgSprite:addChild(btn)
end

function OldUserComeBackLayer:createTimeLabel()
    --持续时间
    self.mLeftTimeLable = ui.newLabel{
    text = "{FBFE00}",
    size = 22,
    needOutLine = true,
    align = ui.TEXT_ALIGN_CENTER,
    color = ColorList.ccGold,
    font = _FONT_DEFAULT,
    }
    self.mLeftTimeLable:setPosition(cc.p(570,self.mBgSprite:getContentSize().height * 2 / 3  - 48))
    self.mBgSprite:addChild(self.mLeftTimeLable)
    self:refershLeftTime()
    if self.mLeftTime > 0 then
        if self.mLeftTimeLable then
            schedule(self.mLeftTimeLable, function()
            self.mLeftTime = self.mLeftTime - 1
            self:refershLeftTime()
        end, 1)
    end
end
end

--刷新剩下的时间
function OldUserComeBackLayer:refershLeftTime()
    local strLeftTime = string.format("%s%s%s", TR("活动持续时间:"), ColorList.green, formatTime(self.mLeftTime))
    self.mLeftTimeLable:setString(strLeftTime)
end

--创建listView
function OldUserComeBackLayer:createListView(type)
    local bgSize = self.mBgSprite:getContentSize()
    --创建一个奖励列表
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(bgSize.width * 0.54, 150))
    listView:setPosition(cc.p(300, 150))
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setTouchEnabled(true)
    listView:setBounceEnabled(true)
    if not self.mRewardList then return end
        for k,v in pairs(self.mRewardList) do
            if v.Days == self.mCurrentDay  and v.RewardType == tonumber(type) then
                local ret = AnalysisStrResList(v.Reward)
                local pos = nil
                local cellSize = cc.size(135, 150)
                if ret then
                    if  #ret == 1 then
                        pos = cc.p(cellSize.width * 2, cellSize.height / 2)
                    elseif #ret == 2 then
                    pos = cc.p(cellSize.width, cellSize.height / 2)
                elseif #ret >=3 then
                pos = cc.p(cellSize.width / 2, cellSize.height / 2)
            end
        end
        for i,v in ipairs(ret) do
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)
            local goodsCard = createCardNode({
            resourceTypeSub = ret[i].resourcetypeSub,
            modelId = ret[i].modelId,
            num =  ret[i].count,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},
            isTouch = true,
            })
            goodsCard:setPosition(pos)
            cell:addChild(goodsCard)
            listView:pushBackCustomItem(cell)
        end
        break
    end
end
self.mBgSprite:addChild(listView)
self.mListView = listView
end

--网络请求
--获取礼包信息
function OldUserComeBackLayer:requestGetRewardInfo()
    LoadingWait:begin(self)
    HttpRequest("OldPlayer", "GetInfo",{},
    function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        --dump(result.Value)
        self.mRewardList = result.Value.Config
        dump(self.mRewardList)
        self.mCurrentDay = result.Value.OldPlayerInfo.CurrentDay
        self.mIsReceiveBackReward = result.Value.OldPlayerInfo.IsReceiveBackReward
        self.mIsReceiveDailyReward = result.Value.OldPlayerInfo.IsReceiveDailyReward
        self.mOpenTime = result.Value.OldPlayerInfo.OpenDay
        local totalTime = (result.Value.OldPlayerInfo.OpenDay +self.mCurrentDay) * 24 * 3600
        local endDate= result.Value.OldPlayerInfo.BackTime + totalTime
        self.mLeftTime = math.max(tonumber(endDate) - NetworkResData:getCurrentTime(), 0)
        self:createUI()
    end
end)
end

--领取回归礼包
function OldUserComeBackLayer:requestReceiveBackReward()
    LoadingWait:begin(self)
    HttpRequest("OldPlayer", "ReceiveBackReward",{},
    function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        --dump(result.Value)
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        if self.mRewardButton then
            self.mRewardButton:removeFromParent()
        end
        if self.mListView then
            self.mListView:removeFromParent()
        end
        self:createReward(RewardType.eDaily)
    end
end)
end

--领取每日奖励
function OldUserComeBackLayer:requestReceiveDailyReward()
    LoadingWait:begin(self)
    HttpRequest("OldPlayer", "ReceiveDailyReward",{},
    function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        --dump(result.Value)
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        self.mButton:removeFromParent()
        self:refreshButton()
    end

end)
end

return OldUserComeBackLayer
