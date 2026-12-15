--[[
-- 文件名：StartworkRewardLayer.lua
-- 描述：开工活动
-- 创建人：yejiyun
-- 创建时间：2016.05.11
--]]

local Ctrl = require("Common.Ctrl")

local StartworkRewardLayer = class("StartworkRewardLayer", function(params)
return ui.newSprite(params.background)
end)

function StartworkRewardLayer:ctor(params)
    self.params = params
    self.mAllRewardInfo = {} --所有奖励
    self.mCurRewardInfo = {} --当天奖励
    self:createUI()
    --请求奖励消息
    self:requestSync()
end

--加载奖励信息
function StartworkRewardLayer:loadRewardInfoData(value)
    for i, v in ipairs(value) do
        for j, k in pairs(v) do
            if not self.mCurRewardInfo[tonumber(j)] then
                self.mAllRewardInfo[tonumber(j)] = {}
            end
            table.insert(self.mAllRewardInfo[tonumber(j)], k)
        end
    end
    local wday = self:convertTime()
    for i, v in ipairs(self.mAllRewardInfo[wday] or self.mAllRewardInfo[2] or {}) do --如果当天没数据默认加载星期二的
        if v.Diamond and v.Multiple then
            table.insert(self.mCurRewardInfo, {
            ResourceTypeSub = ResourcetypeSub.eDiamond,
            ModelId = 0,
            Count = v.Diamond * v.Multiple})
        end
        for j, k in ipairs(v.Resource) do
            table.insert(self.mCurRewardInfo, k)
        end
    end
end

--创建界面
function StartworkRewardLayer:createUI()
    self:createRewardListView()
    --加倍图标
    local doubleSprite = ui.newSprite("jchd_61.png")
    doubleSprite:setPosition(cc.p(330, 420))
    self:addChild(doubleSprite)
    --领取按钮
    local getBtn = ui.newButton({
    normalImage = "jchd_62.png",
    position = cc.p(self:getContentSize().width / 2 + 30, 60),
    clickAction = function()
    if not self.mAllRewardInfo[self:convertTime()] then
        ui.showFlashView({text = TR("请在周1,周2,周3,周4领取奖励")})
    elseif  NetworkResData:getRedDotInfoById(ModuleSub.eStartworkReward) <= 0 then
    ui.showFlashView({text = TR("奖励已领取")})
else
self:requestGetReward()
end
end
})
self:addChild(getBtn)
end

--创建奖励列表
function StartworkRewardLayer:createRewardListView()
    local listSize = cc.size(200, (200))
    local function cellHandlerFunc(parent, index, model, nextcall)
    local card = createCardNode({
    resourceTypeSub = model.ResourceTypeSub,
    modelId = model.ModelId,
    num = model.Count,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
    isTouch = true})
    card:setPosition(cc.p(parent:getContentSize().width / 2, parent:getContentSize().height / 2))
    parent:addChild(card)
end
self.mRewardListView = ui.newListView({
direction= "horizontal",
viewSize= listSize,
margin= 1,
itemSize= cc.size(100, 150),
numberHandler = function()
return self.mCurRewardInfo and #self.self.mCurRewardInfo or 0
end,
cellHandler= cellHandlerFunc,
})
self.mRewardListView:setAnchorPoint(cc.p(0.5, 0.5))
self.mRewardListView:setPosition(cc.p(515, 350))
self:addChild(self.mRewardListView)
end

--转换时间
function StartworkRewardLayer:convertTime()
    local time = NetworkResData:getServerData()
    local wday = 0
    if time.wday == 1 then  --1为星期天
        wday = 7
    else
    wday = time.wday - 1
end
return wday
end

--请求奖励信息
function StartworkRewardLayer:requestSync()
    self.params.parent:newRequest({
    module = "StartWorkReward",
    method = "GetStartworkRewardInfo",
    callback = self.handleSync,
    context = self,
    })
end

--请求奖励消息回复
function StartworkRewardLayer:handleSync(ok, content)
    if not ok then return end
        if content.StartWorkReward then
            self:loadRewardInfoData(content.StartWorkReward)
            if self.mRewardListView then
                self.mRewardListView:reloadData(self.mCurRewardInfo)
            end
        end
    end

    --请求获取奖励
    function StartworkRewardLayer:requestGetReward()
        self.params.parent:newRequest({
        module = "StartWorkReward",
        method = "GetStartworkReward",
        callback = self.handleGetReward,
        context = self,
        })
    end

    --获得奖励回复
    function StartworkRewardLayer:handleGetReward(ok, content)
        if not ok then return end
            self.params.updateHandler()
            self.params.bubbleHandler()
            Ctrl.showRewardList(content)
        end

        return StartworkRewardLayer
