--[[
-- 文件名：TimedChargeGiftLayer.lua
-- 描述：限时单笔充值选择奖励界面
-- 创建人：yejiyun
-- 创建时间：2016.08.03
--]]

local Ctrl = require("Common.Ctrl")

local TimedChargeGiftLayer = class("TimedChargeGiftLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

function TimedChargeGiftLayer:ctor(params)
    self.params = params
    -- update handler
    self.handler = {}
    self.model = {
        bubble = 0, 
        timeout = 0, 
        list = nil, 
        idMapList = nil, 
    }
    self:initUI()
    self:requestSync()
end

--初始界面
function TimedChargeGiftLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(size)
    local posY = parentSize.height
    local fontSize = 25
    --充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.params.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(cc.p(parentSize.width - 100, parentSize.height - 85))
    parent:addChild(rechargeBtn)
    --圆点
    local tipSpot = ui.newSprite("jchd_4.png")
    tipSpot:setAnchorPoint(cc.p(0, 1))
    tipSpot:setPosition(30, posY)
    parent:addChild(tipSpot)
     -- 提示
    local tipLabel = ui.newLabel({
        text        = TR("单笔充值指定金额,就可在对应3个奖励里面任选其一领取。继续充值对应金额,就可在剩余2个奖励任选其一,充3次对应金额,就可领取全部3个奖励。每天重置,第二天可继续充值领取。"),
        size        = fontSize - 4,
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccWhite,
        dimensions = cc.size(parentSize.width - 60, 0),
        valign = ui.TEXT_VALIGN_TOP,
    })
    tipLabel:setAnchorPoint(cc.p(0, 1))
    tipLabel:setPosition(cc.p(60, posY))
    parent:addChild(tipLabel)
    posY = posY - tipLabel:getContentSize().height - 19
     --圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:setAnchorPoint(cc.p(0, 0.5))
    timeSpot:setPosition(30, posY)
    parent:addChild(timeSpot)
    --倒计时文本
    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    timeLabel:setAnchorPoint(cc.p(0, 0.5))
    timeLabel:setPosition(cc.p(60, posY))
    parent:addChild(timeLabel)
    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 230, posY)
    parent:addChild(timeSprite)
    --倒计时
    local timeValue = ui.newLabel({
        text  = formatTime(self.model.timeout),
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = timeTextColor,
        size  = fontSize,
    })
    timeValue:setAnchorPoint(cc.p(0, 0.5))
    timeValue:setPosition(cc.p(14, 18))
    timeSprite:addChild(timeValue)
    self.handler.timeout = function()
        timeValue:setString(formatTime(self.model.timeout))
    end
    --创建好礼界面
    self.mListview = ccui.ListView:create()
    self.mListview:setContentSize(cc.size(parentSize.width - 15, parentSize.height - 130))
    self.mListview:setDirection(ccui.ListViewDirection.vertical)
    self.mListview:setBounceEnabled(true)
    self.mListview:setAnchorPoint(0, 0)
    self.mListview:setPosition(cc.p(15, 15))
    parent:addChild(self.mListview)
    self.handler.list = function()
        self.mListview:removeAllChildren()
        self:refreshListView(self.model.list)
    end
end

--刷新列表
function TimedChargeGiftLayer:refreshListView(model)
    local size = self.mListview:getContentSize()
    local itemSize = cc.size(410, 140)
    --创建一个好礼
    local function createGiftItem(size, model)
        --容器
        local widget = ccui.Widget:create()
        widget:setContentSize(size)
        --背景
        local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
        bgFrame:setPreferredSize(cc.size(size.width - 10, size.height))
        bgFrame:setAnchorPoint(cc.p(0.5, 1))
        bgFrame:setPosition(cc.p(size.width / 2, size.height))
        widget:addChild(bgFrame)
        --标签
        local tabSprite = ui.newSprite("xshd_92.png")
        tabSprite:setLocalZOrder(1)
        tabSprite:setAnchorPoint(cc.p(0, 1))
        tabSprite:setPosition(0, size.height)
        --充值数 (hiển thị mệnh giá VND khớp bảng giá mới thay vì "Quà %d KC")
        local cpToVndLabel = { [6] = "20k", [30] = "50k", [98] = "100k", [198] = "200k", [328] = "500k", [648] = "1Tr" }
        local tierVnd = cpToVndLabel[tonumber(model.ChargeMoney)]
        local chargeMoneyLable = ui.newLabel{
            text = tierVnd and ("Quà " .. tierVnd) or string.format(TR("%d元好礼"), model.ChargeMoney),
            size = 17,
            color = ColorList.ccWhite,
            font = _FONT_DEFAULT,
        }
        chargeMoneyLable:setPosition(cc.p(30, 58))
        chargeMoneyLable:setRotation(- 45) 
        tabSprite:addChild(chargeMoneyLable)
        widget:addChild(tabSprite)
        --创建一个奖励
        local function createItem(size, model, isLastOne)
            --容器
            local widget = ccui.Widget:create()
            widget:setContentSize(size)

            if not isLastOne then 
                --分割线
                local lineSprite = ui.newScale9Sprite("c_40.png")
                lineSprite:setContentSize(cc.size(size.width - 50, 4))
                lineSprite:align(display.CENTER_BOTTOM, itemSize.width / 2, 0)
                widget:addChild(lineSprite)
            end

            local function cellHandler(parent, index, model)
                local goodsCard = createCardNode({
                    resourceTypeSub = model.ResourceTypeSub,
                    modelId         = model.ModelId,
                    num             = model.Count,
                    cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName,},
                    isTouch         = true,
                })
                goodsCard:setPosition(cc.p(parent:getContentSize().width / 2, parent:getContentSize().height / 2 + 10))
                parent:addChild(goodsCard)
            end 

            --物品列表
            local listview = ui.newListView({
                direction   = "horizontal",
                viewSize    = cc.size(240, 150),
                itemSize    = cc.size(120, 150),
                cellHandler = cellHandler,
            })
            listview:setAnchorPoint(cc.p(0, 0.5))
            listview:setPosition(cc.p(20, size.height / 2))
            listview:reloadData(model.BaseGameResource or {})
            widget:addChild(listview)

            if self.model.idMapList[model.Id].ChargeGiftInfo.CanReceiveCount <= 0 and model.CanReceive == 3 then
                --购买按钮
                local buyButton = ui.newButton({
                    normalImage = "c_78.png",
                    text        = TR("去充值"),
                    clickAction = function(sender, event)
                        self.params.rechargeHandler()
                    end,
                })
                buyButton:setPosition(cc.p(320, size.height / 2)) 
                widget:addChild(buyButton)
            else
                --购买按钮
                local buyButton = ui.newButton({
                    normalImage = model.CanReceive == 2 and "c_8.png" or "c_183.png",
                    text        = model.CanReceive == 2 and TR("领取") or TR("已领取"),
                    clickAction = function(sender, event)
                        if self.model.timeout > 0 then
                            if model.CanReceive == 1 then
                                ui.showFlashView(TR("已经领取过了"))
                            elseif self.model.idMapList[model.Id].ChargeGiftInfo.CanReceiveCount <= 0 then  
                                ui.showFlashView(TR("不能领取"))
                            else
                                if model.CanReceive == 3 then
                                    ui.showFlashView(TR("不能领取"))
                                elseif model.CanReceive == 2 then   --可以领取
                                    self:requestGet(model.Id)
                                end
                            end
                        else
                            ui.showFlashView(TR("活动已过期"))
                        end
                    end,
                })
                buyButton:setPosition(cc.p(320, size.height / 2)) 
                widget:addChild(buyButton)
            end
            return widget
        end

        for i = 1, #model.ChargeGiftRelInfo do 
            local item = createItem(itemSize, model.ChargeGiftRelInfo[i], i == #model.ChargeGiftRelInfo and true or false)
            item:setAnchorPoint(cc.p(0.5, 1))
            item:setPosition(size.width / 2, size.height - (i - 1) * itemSize.height)
            widget:addChild(item)
        end
        return widget
    end

    --创建一行2个好礼
    local function createOneLineGiftItems(index)
        --容器
        local widget = ccui.Widget:create()
        local item1Height = 0
        local item2Height = 0
        local giftItem1 = nil
        local giftItem2 = nil
        local maxHeight = 0
        --第一个
        if model[index] then 
            item1Height = #model[index].ChargeGiftRelInfo * itemSize.height + 5
            giftItem1 = createGiftItem(cc.size(size.width / 2, item1Height), model[index])
            giftItem1:setAnchorPoint(cc.p(0.5, 1))
            widget:addChild(giftItem1)
        end
        --第二个
        if model[index + 1] then 
            item2Height = #model[index + 1].ChargeGiftRelInfo * itemSize.height + 5
            giftItem2 = createGiftItem(cc.size(size.width / 2, item2Height), model[index + 1])
            giftItem2:setAnchorPoint(cc.p(0.5, 1))
            widget:addChild(giftItem2)
        end
        maxHeight = math.max(item1Height, item2Height)
        if giftItem1 then 
            giftItem1:setPosition(cc.p(size.width / 4, maxHeight))
        end
        if giftItem2 then 
            giftItem2:setPosition(cc.p(size.width / 4 * 3, maxHeight))
        end
        widget:setContentSize(cc.size(size.width, maxHeight))
        return widget
    end
    for i = 1, math.ceil(#model / 2) do 
        self.mListview:pushBackCustomItem(createOneLineGiftItems((i - 1) * 2 + 1))
    end
end

--定时器
function TimedChargeGiftLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end

--根据服务器的数据更新界面数据
function TimedChargeGiftLayer:loadData(content)
    local now = NetworkResData:getCurrentTime()
    local singleTime = content["EndDate"]

    if singleTime and now < singleTime then
        self.model.timeout = singleTime - now
        self.handler.timeout(self.model.timeout)
    end
    self.model.list = content["ChargeGiftInfo"]
    self.model.idMapList = {} --根据ID获得列表数据
    for i, v in pairs(self.model.list) do 
        for k, j in pairs(v.ChargeGiftRelInfo) do
            self.model.idMapList[j.Id] = {}
            self.model.idMapList[j.Id].ChargeGiftRelInfo = j
            self.model.idMapList[j.Id].ChargeGiftInfo = v
        end
    end
    self.handler.list()
end

--请求信息
function TimedChargeGiftLayer:requestSync()
    self.params.parent:newRequest({
        module = "TimedChargeGift",
        method = "GetChargeGiftInfo",
        callback = self.handleSync,
        data = {self.params.enumId},
        context = self,
    })
end

--信息回复
function TimedChargeGiftLayer:handleSync(ok, content)
    if not ok then return end
    self:loadData(content)
end

--请求领取
function TimedChargeGiftLayer:requestGet(id)
    self.params.parent:newRequest({
        module = "TimedChargeGift",
        method = "ReceiveChargeGift",
        data = {id},
        callback = function(context, ok, content) 
                    self:handleGet(ok, content, id)
                end,
        context = self,
    })
end

--购买回复
function TimedChargeGiftLayer:handleGet(ok, content, id)
    if not ok then return end
    self.params.updateHandler()
    Ctrl.showRewardList(content)
    local entry = self.model.idMapList[id]
    if entry and entry.ChargeGiftRelInfo and entry.ChargeGiftInfo then
        entry.ChargeGiftRelInfo.CanReceive = 1 --改变状态
        entry.ChargeGiftInfo.CanReceiveCount = math.max(0, (entry.ChargeGiftInfo.CanReceiveCount or 1) - 1)
        if entry.ChargeGiftInfo.CanReceiveCount <= 0 and type(entry.ChargeGiftInfo.ChargeGiftRelInfo) == "table" then
            for _, rel in ipairs(entry.ChargeGiftInfo.ChargeGiftRelInfo) do
                if rel.CanReceive == 2 then
                    rel.CanReceive = 3
                end
            end
        end
    end
    self.handler.list()
end

return TimedChargeGiftLayer
