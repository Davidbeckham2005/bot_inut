--[[
文件名：GuildAuctionLayer.lua
描述：帮会拍卖行界面
创建人：yejiyun
创建时间：2016.6.6
-- ]]

local GuildAuctionLayer = class("GuildAuctionLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "xshd_37.jpg",
closeBtnImage = "c_15.png",
useBgAsParent = true,
showPlayerAttrs = { ResourcetypeSub.eDiamond,},
returnAction = function()
layer:removeFromParent()
end
})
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

function GuildAuctionLayer:ctor(params)
    --拍卖消耗品信息
    self.mResInfo = AnalysisStrResList(AuctionShop.items[1].needIchor)
    --兑换比例
    self.mExchangePro = AuctionConfig.items[1].exchangePro
    self:createUI()
end

function GuildAuctionLayer:onExit()
    if not tolua.isnull(self.mLeftTimeLable) then
        self.mLeftTimeLable:stopAllActions()
    end
    self:requestExitAuction()
end

function GuildAuctionLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        Notification:registerAutoObserver(self.mBgSprite,function(response)
        self:reloadDataFromMessage(response)
        self:refreshView(true)
    end, {EventsName.eAuctionChange})
    self.mOnEnterTransitionFinished = true
    --请求进入
    self:requestGetInAuction()
end
end

--创建界面
function GuildAuctionLayer:createUI()

    local posX, posY = self.mPlayerAttrNodes[ResourcetypeSub.eDiamond].sprite:getPosition()
    -- 顶部标题
    local titleBgFrame = ui.newScale9Sprite("xshd_35.png")
    titleBgFrame:setContentSize(cc.size(self.mBgSize.width, 70))
    titleBgFrame:setAnchorPoint(cc.p(0.5, 1))
    titleBgFrame:setPosition(cc.p(self.mBgSize.width / 2, posY + 30))
    -- 标题文字
    local titleLabel = ui.newLabel{
    text = TR("拍卖行"),
    size  = 35,
    color = ColorList.ccGold,
    align = ui.TEXT_ALIGN_CENTER,
    }
    titleLabel:setPosition(cc.p(titleBgFrame:getContentSize().width / 2,  titleBgFrame:getContentSize().height / 2))
    titleBgFrame:addChild(titleLabel)
    self.mBgSprite:addChild(titleBgFrame)

    --金锭数
    local imageStr = getDaibiImage(self.mResInfo[1].resourcetypeSub, self.mResInfo[1].modelId)
    local tempValue = NumberToBigUnit(NetworkResData:getGoodsCountByModelId(self.mResInfo[1].modelId))
    local tempSprite, tempLabel = ui.createLabelWithBg({
    bgFilename = imageStr,
    labelStr = tempValue,
    fontSize = 24,
    fontName = _FONT_PANGWA,
    alignType = ui.TEXT_ALIGN_LEFT,
    offsetRate = 1,
    needOutLine = true,
    })
    tempSprite:setAnchorPoint(cc.p(0, 0.5))
    tempSprite:setPosition(cc.p(posX - 200, posY))
    self.mBgSprite:addChild(tempSprite)
    self.mCoinSprite = tempSprite

    --人物头像
    local peopleSprite = ui.newSprite("pmh_2.png")
    peopleSprite:setPosition(cc.p(300, 395))
    self.mBgSprite:addChild(peopleSprite)
    --倒计时文本
    local timeLabel = ui.newLabel({
    text        = TR("拍卖倒计时:"),
    needOutLine = true,
    size        = 25,
    color       = ColorList.ccGold,
    align = ui.TEXT_ALIGN_RIGHT,
    })
    timeLabel:align(display.RIGHT_CENTER, 540, 660)
    self.mBgSprite:addChild(timeLabel)
    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 545, 660)
    --倒计时
    self.mLeftTimeLable = ui.newLabel({
    text  = "",
    color = ColorList.ccLabelText,
    size  = 25,
    needOutLine = true,
    })
    self.mLeftTimeLable:align(display.LEFT_CENTER, 15, timeSprite:getContentSize().height / 2)
    timeSprite:addChild(self.mLeftTimeLable)
    self.mBgSprite:addChild(timeSprite)

    local function cellHandlerFunc(parent, index, model, nextcall)
    --背景
    local bgSprite =  ui.newScale9Sprite("c_81.png")
    bgSprite:setContentSize(parent:getContentSize())
    bgSprite:setPosition(cc.p(parent:getContentSize().width / 2, parent:getContentSize().height / 2))
    parent:addChild(bgSprite)
    --物品
    local goodsInfo = model.GoodsInfo and model.GoodsInfo[1]
    if not goodsInfo then
        return
    end
    local goodsCard = createCardNode({
    resourceTypeSub = goodsInfo.resourcetypeSub,
    modelId = goodsInfo.modelId,
    num = goodsInfo.count,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName,CardShowAttr.eNum},
    isTouch = true})
    goodsCard:setPosition(cc.p(80, 100))
    parent:addChild(goodsCard)
    --现价
    local priceLable = ui.newLabel({
    text = string.format(TR("现价:{06FF00}%d"), model.AuctionUseResouceCount),
    size = 23,
    needOutLine = true,
    })
    priceLable:setAnchorPoint(cc.p(0, 0.5))
    priceLable:setPosition(cc.p(150, 120))
    parent:addChild(priceLable)
    --出价者
    local nameLable = ui.newLabel({
    text = model.PlayerName ~= "" and string.format(TR("出价者:{06FF00}%s"), model.PlayerName) or TR("暂无出价者") ,
    size = 23,
    needOutLine = true,
    })
    nameLable:setAnchorPoint(cc.p(0, 0.5))
    nameLable:setPosition(cc.p(150, 80))
    parent:addChild(nameLable)
    --竞标按钮
    local bidBtn = ui.newButton({
    normalImage = "c_7.png",
    text = TR("竞标"),
    fontSize = 25,
    textColor = ColorList.ccBtnText,
    outlineColor = ColorList.ccOutline,
    outlineSize = 2,
    position = cc.p(parent:getContentSize().width - 100, parent:getContentSize().height / 2),
    clickAction = function()
    local function callback(id, goodsNum, diamondNum)
    if self.mEndTime - NetworkResData:getCurrentTime() <= 0 then
        ui.showFlashView{text = TR("拍卖时间已结束")}
        return
    end
    LoadingWait:begin(self)
    HttpRequest("Auction", "Auction", {id, goodsNum, diamondNum}, function(response)
    LoadingWait:ends()
    if response and  response.Status == 0 then
        ui.showFlashView{text = TR("竞拍成功")}
        self:refreshPlayerAttrs()
        self:reloadData(response)
        self:refreshView()
    end
end)
end
if self.mEndTime - NetworkResData:getCurrentTime() <= 0 then
    ui.showFlashView{text = TR("拍卖时间已结束")}
else
self:addChild(require("Guild.GuildAuctionBidLayer").new({auctionInfo = model, returnCallback = callback}))
end
end
})
parent:addChild(bidBtn)
end
local listSize = cc.size(700, 500)
--拍卖列表
self.mGoodsListView = ui.newListView({
direction= "vertical",
viewSize= listSize,
margin= 1,
itemSize= cc.size(listSize.width, 180),
itemCount = 0,
cellHandler= cellHandlerFunc,
})
self.mGoodsListView:setAnchorPoint(cc.p(0.5, 1))
self.mGoodsListView:setPosition(cc.p(700, 640))

self.mBgSprite:addChild(self.mGoodsListView)
end

--刷新界面
function GuildAuctionLayer:refreshView(isOffest)
    self.mGoodsListView:reloadData(self.mAuctionInfo, isOffest)
    self.mCoinSprite:setString(NumberToBigUnit(NetworkResData:getGoodsCountByModelId(self.mResInfo[1].modelId)))
    self.mLeftTimeLable:stopAllActions()
    if self.mEndTime - NetworkResData:getCurrentTime() <= 0 then
        self.mLeftTimeLable:setString(TR("拍卖时间已结束"))
    else
    self.mLeftTimeLable:setString(string.format("%s", formatTime(self.mEndTime - NetworkResData:getCurrentTime())))
    schedule(self.mLeftTimeLable, function()
    if self.mLeftTimeLable then
        if self.mEndTime - NetworkResData:getCurrentTime() <= 0 then
            self.mLeftTimeLable:stopAllActions()
            self.mLeftTimeLable:setString(TR("拍卖时间已结束"))
        else
        self.mLeftTimeLable:setString(string.format("%s", formatTime(math.round(self.mEndTime - NetworkResData:getCurrentTime()))))
    end
end
end, 1)
end
end

--重新加载数据
function GuildAuctionLayer:reloadData(data)
    for i, v in ipairs(self.mAuctionInfo) do
        if v.AuctionGoodsID ==  data.Value.AuctionInfo.AuctionGoodsID then
            v.PlayerName = data.Value.AuctionInfo.PlayerName
            v.AuctionUseResouceCount = 0
            for k, j in ipairs(data.Value.AuctionInfo.AuctionUseResouce) do
                if j.ResourcetypeSub == ResourcetypeSub.eDiamond then --如果是钻石乘以比例
                    v.AuctionUseResouceCount = v.AuctionUseResouceCount + j.Count * self.mExchangePro
                else
                v.AuctionUseResouceCount = v.AuctionUseResouceCount + j.Count
            end
        end
        break
    end
end
end
--从聊天消息中重新加载数据
function GuildAuctionLayer:reloadDataFromMessage(data)
    for i, v in ipairs(self.mAuctionInfo) do
        for j, k in pairs(data) do
            if tonumber(j) ~= nil then
                if v.AuctionGoodsID == k.AuctionGoodsID then
                    v.PlayerName = k.PlayerName
                    v.AuctionUseResouceCount = 0
                    for j1, k1 in ipairs(k.AuctionUseResouce) do
                        if k1.ResourcetypeSub == ResourcetypeSub.eDiamond then --如果是钻石乘以比例
                            v.AuctionUseResouceCount = v.AuctionUseResouceCount + k1.Count * self.mExchangePro
                        else
                        v.AuctionUseResouceCount = v.AuctionUseResouceCount + k1.Count
                    end
                end
            end
        end
    end
end
end

--加载数据
function GuildAuctionLayer:loadData(data)
    --结束时间
    self.mEndTime = data.Value.AuctionEndTime
    --竞拍信息
    self.mAuctionInfo = {}
    for i,v in pairs(data.Value.AuctionInfo or {}) do
        local shopRow = AuctionShop.items[v.AuctionGoodsID]
        if shopRow then
            --竞拍物品
            v.GoodsInfo = AnalysisStrResList(shopRow.auctionGoods)
            v.AuctionUseResouceCount = 0
            for k, j in ipairs(v.AuctionUseResouce or {}) do
                if j.ResourcetypeSub == ResourcetypeSub.eDiamond then --如果是钻石乘以比例
                    v.AuctionUseResouceCount = v.AuctionUseResouceCount + j.Count * self.mExchangePro
                else
                    v.AuctionUseResouceCount = v.AuctionUseResouceCount + j.Count
                end
            end
            self.mAuctionInfo[#self.mAuctionInfo + 1] = v
        end
    end
end

--请求进入
function GuildAuctionLayer:requestGetInAuction()
    LoadingWait:begin(self)
    HttpRequest("Auction", "GetInAuction", {}, function(response)
    LoadingWait:ends()
    --请求信息
    self:requestInfo()
end)
end

--请求退出
function GuildAuctionLayer:requestExitAuction()
    LoadingWait:begin(self)
    HttpRequest("Auction", "ExitAuction", {}, function(response)
    LoadingWait:ends()
end)
end

--请求信息
function GuildAuctionLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("Auction", "GetAuctionInfo", {}, function(response)
    LoadingWait:ends()
    LoadingWait:ends()
    if response and response.Status == 0 then
        self:loadData(response)
        self:refreshView()
    end
end)
end

return GuildAuctionLayer
