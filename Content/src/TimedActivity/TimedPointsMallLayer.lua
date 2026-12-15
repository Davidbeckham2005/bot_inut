--[[
-- 文件名：TimedPointsMallLayer.lua
-- 描述：限时活动积分商城界面
-- 创建人：yejiyun
-- 创建时间：2016.05.19
--]]

local Ctrl = require("Common.Ctrl")

local timeTextColor = cc.c3b(90, 230, 230)

local TimedPointsMallLayer = class("TimedPointsMallLayer", function(params)
    return Ctrl.newNode()
end)

function TimedPointsMallLayer:ctor(params)
    self.params = params
    -- update handler
    self.handler = {}
    self.model = {
        desc    = TR("拥有积分:"), 
        bubble  = 0, 
        timeout = 0, 
        value   = 0, 
        list    = nil, 
        request = "BuyGoods",
    }
    self:initUI()
    self:requestSync()
end

function TimedPointsMallLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)

    local offsetY = 10
    local fontSize = 25

    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY)
    parent:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 54, parentSize.height - offsetY)
    parent:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 215, parentSize.height - offsetY)
    parent:addChild(timeSprite)

    local timeValue = ui.newLabel({
        text  = formatTime(self.model.timeout),
        font  = _FONT_PANGWA,
        color = timeTextColor,
        size  = fontSize,
    })
    timeValue:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(timeValue)

    self.handler.timeout = function(to, from)
        timeValue:setString(formatTime(to))
    end

    -- 小圆点
    local topupSpot = ui.newSprite("jchd_4.png")
    topupSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY - 35)
    parent:addChild(topupSpot)

    -- 拥有积分
    local topupLabel = ui.newLabel({
        text        = self.model.desc,
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })

    topupLabel:align(display.LEFT_CENTER, 54, parentSize.height - offsetY - 35)
    parent:addChild(topupLabel)

    -- 黑色底图
    local topupSprite = ui.newSprite("jchd_5.png")
    topupSprite:align(display.LEFT_CENTER, 215, parentSize.height - offsetY - 35)
    parent:addChild(topupSprite)

    --积分数
    local topupValue = ui.newLabel{
        text        = self.model.value,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = timeTextColor,
        needOutLine = true,
    }
    topupValue:align(display.LEFT_BOTTOM, 14, 3)
    topupSprite:addChild(topupValue)
    self.handler.value = function(value)
        topupValue:setString(value)
    end

    -- 提示小圆点
    local tipSpot = ui.newSprite("jchd_4.png")
    tipSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY - 70)
    parent:addChild(tipSpot)

    -- 提示
    local TipLabel = ui.newLabel({
        text        = TR("活动期间每充值1元获得1积分,活动结束后拥有积分清零"),
        needOutLine = true,
        size        = 22,
        color       = ColorList.ccWhite,
        font        = _FONT_PANGWA,
    })

    TipLabel:align(display.LEFT_CENTER, 54, parentSize.height - offsetY - 70)
    parent:addChild(TipLabel)

    -- 充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.params.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(parentSize.width - 120, parentSize.height - offsetY - 25)
    parent:addChild(rechargeBtn)


    -- list背景底图
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    bgFrame:setPreferredSize(cc.size(parentSize.width - 30, parentSize.height - 130))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    local listview = self:newGiftView(cc.size(parentSize.width - 70, parentSize.height - 134))
    listview:reloadData(self.model.list)
    listview:align(display.LEFT_BOTTOM, 25, 2)
    bgFrame:addChild(listview)


    self.handler.list = function(to)
        listview:reloadData(to)
    end
end

function TimedPointsMallLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 120)

    --创建一个商城物品项目
    local function createShopGoodsItem(data, itemSize)
        --容器
        local widget = ccui.Widget:create()
        widget:setContentSize(itemSize)

        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_40.png")
        lineSprite:setContentSize(cc.size(itemSize.width, 4))
        lineSprite:align(display.CENTER_BOTTOM, itemSize.width / 2, 0)
        widget:addChild(lineSprite)

        local pointStrList = string.split(data.Reward, ",")

        --物品
        local goodsCard= createCardNode({
            resourceTypeSub = tonumber(pointStrList[1]),
            modelId         = tonumber(pointStrList[2]),
            num             = tonumber(pointStrList[3]),
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum},
            isTouch         = true,
        })
        goodsCard:setPosition(cc.p(50, itemSize.height / 2))
        widget:addChild(goodsCard)
        --有折扣
        if data.Discount < 1 then 
            --折扣背景
            local discountSprite = ui.newSprite("c_236.png")
            discountSprite:setScale(0.8)
            discountSprite:align(display.LEFT_CENTER, 35, 80)
            goodsCard:addChild(discountSprite)
            --折扣数
            local discountLabel = ui.newLabel({
                text        = string.format(TR("%d折"), math.floor(data.Discount * 10)),
                size        = 23,
                color       = ColorList.ccWhite,
                needOutLine = true,
            })
            discountLabel:setRotation(45)
            discountLabel:setPosition(cc.p(discountSprite:getContentSize().width / 2 ,discountSprite:getContentSize().height / 2 - 3))
            discountSprite:addChild(discountLabel)
        end

        local quality = GetResourceQuality(tonumber(pointStrList[1]), tonumber(pointStrList[2]))
        --物品名称
        local nameLabel = ui.newLabel({
            text        = GetResourceName(tonumber(pointStrList[1]), tonumber(pointStrList[2])),
            size        = 23,
            color       = quality and GetColorByQuality(quality, 1) or ColorList.ccGreen,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        nameLabel:align(display.LEFT_CENTER, 100, 85)
        widget:addChild(nameLabel)

        --积分名称
        local pointDesLabel = ui.newLabel({
            text        = TR("积分:"),
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        pointDesLabel:align(display.LEFT_CENTER, 100, 35)
        widget:addChild(pointDesLabel)

        --积分背景图
        local topupSprite = ui.newSprite("jchd_5.png")
        topupSprite:setContentSize(cc.size(120, 30))
        topupSprite:setPosition(cc.p(195, 35))
        topupSprite:setScale(0.65)
        widget:addChild(topupSprite)

        --积分值
        local pointValueLabel = ui.newLabel({
            text        = tostring(data.NeedScore),
            size        = 24,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
        })
        pointValueLabel:setPosition(cc.p(205, 35))
        widget:addChild(pointValueLabel)

        --购买次数
        local limitTimeLabel = ui.newLabel({
            text        = string.format(TR("限购%d次"),data.Num),
            size        = 21,
            color       = ColorList.ccBlack,
        })
        limitTimeLabel:setAnchorPoint(cc.p(1,0.5))
        limitTimeLabel:setPosition(cc.p(itemSize.width - 5, 90))
        widget:addChild(limitTimeLabel)

        -- 购买按钮
        local buyButton = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("购买"),
            clickAction = function(sender, event)
                if self.model.timeout > 0 then
                    if data.Num <= 0 then 
                        ui.showFlashView(TR("已达最大购买次数"))
                    elseif self.model.value < data.NeedScore then
                         ui.showFlashView(TR("积分不足"))
                    else
                        local count = 0
                        local tempData = {
                            Title = TR("选择次数"),
                            BtnInfo = {
                                {key = "cancle"},
                                {
                                    key = "ok",
                                    clickAction = function ( layer,pSender )
                                        self:requestBuy(data.id,count)
                                        layer:removeFromParent()
                                    end
                                },
                            },
                            DIYCallback = function ( p,parent,viewSize )
                                p:showBuyCountView({
                                    desc            = TR("请选择购买的次数"),
                                    maxCount        = data.Num,
                                    getPriceFunc    = function ( diffCount )
                                        local totalNeed = data.NeedScore * diffCount
                                        if self.model.value < totalNeed then
                                            ui.showFlashView({text = string.format(TR("当前积分只能购买%d"),math.floor(self.model.value / data.NeedScore))})
                                            return false
                                        end
                                        count = diffCount
                                        return string.format(TR("消耗积分:%d"),totalNeed)
                                    end
                                })
                            end 
                        }
                    
                        --创建购买界面
                        local layer = require("Common.CommonPopLayer").new(tempData)
                        layer:setLocalZOrder(10)
                        cc.Director:getInstance():getRunningScene():addChild(layer)
                    end
                else
                    ui.showFlashView(TR("活动已过期"))
                end
            end,
        })
        buyButton:setPosition(cc.p(320, 45))
        widget:addChild(buyButton)
        return widget
    end

    local function cellHandler(parent, index, model)
        --第一个
        if model[1] then 
            model[1].id = (index - 1) * 2 + 1
            local goodsItem = createShopGoodsItem(model[1],cc.size(listCellSize.width / 2, listCellSize.height))
            goodsItem:setPosition(cc.p(listCellSize.width / 4, listCellSize.height / 2))
            parent:addChild(goodsItem)
        end
        --第二个
        if model[2] then 
            model[2].id = (index - 1) * 2 + 2
            local goodsItem = createShopGoodsItem(model[2], cc.size(listCellSize.width / 2, listCellSize.height))
            goodsItem:setPosition(cc.p(listCellSize.width / 4 * 3 + 5, listCellSize.height / 2))
            parent:addChild(goodsItem)
        end
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })
    return listview
end

--重新设置物品列表数据
function TimedPointsMallLayer:resetListData(data)
    local tempListData = {}
    local dataItem 
    for i, v in ipairs(data) do
        if (i - 1) % 2 == 0 then 
            dataItem = {}
            table.insert(tempListData, dataItem)
            table.insert(dataItem, v)
        else
            table.insert(dataItem, v)
        end
    end 
    self.model.list = tempListData
end


function TimedPointsMallLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end

--根据服务器的数据更新界面数据
function TimedPointsMallLayer:reloadData(content)
    local now = NetworkResData:getCurrentTime()
    local singleTime = content["EndDate"]

    if singleTime and now < singleTime then
        self.model.timeout = singleTime - now
        self.handler.timeout(self.model.timeout)
    end

    self.model.value = content["Score"]
    self.model.list = content["GoodsInfo"]
    self:resetListData(self.model.list)
    self.handler.value(self.model.value)
    self.handler.list(self.model.list)
end

function TimedPointsMallLayer:requestSync()
    self.params.parent:newRequest({
        module      = "TimedChargeScore",
        method      = "GetRewardList",
        callback    = self.handleSync,
        data        = {self.params.enumId},
        context     = self,
    })
end

function TimedPointsMallLayer:handleSync(ok, content)
    if not ok then return end
    self:reloadData(content)
end

--请求购买
function TimedPointsMallLayer:requestBuy(id, count)
    self.params.parent:newRequest({
        module      = "TimedChargeScore",
        method      = self.model.request,
        data        = {self.params.enumId, id, count},
        callback    = self.handleBuy,
        context     = self,
    })
end

--购买回复
function TimedPointsMallLayer:handleBuy(ok, content)
    if not ok then return end
    self:reloadData(content)
    self.params.updateHandler()
    Ctrl.showRewardList(content)

end

return TimedPointsMallLayer
