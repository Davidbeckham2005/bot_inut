--[[
-- 文件名：TimedExchange.lua
-- 描述：限时招募模块
-- 创建人：zhangwei
-- 创建时间：2014.10.08
--]]


local Ctrl = require("Common.Ctrl")
local CacheData = require("Common.PlayerCacheData")

local TimedExchangeLayer = class("TimedExchangeLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

function TimedExchangeLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.model = {
        bubble= 0, timeout= 0, list= {0, 0, 0, 0}, request= "DrawSingleChargeReward",
    }

    self:initUI()

    local cache, _, timing = CacheData:get("TimedExchangeLayer.GetInfo" .. params.enumId)
    if not cache or timing > 180 then
        self:requestSync()
    else
        self:handleSync(true, cache)
    end
end


function TimedExchangeLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)

    local offsetY = 25
    local fontSize = 25

    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, parentSize.height-offsetY)
    parent:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 54, parentSize.height-offsetY)
    parent:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 215, parentSize.height-offsetY)
    parent:addChild(timeSprite)

    local timeValue = ui.newLabel({
        text  = formatTime(self.model.timeout),
        font  = _FONT_PANGWA,
        color = timeTextColor,
        size  = fontSize,
    })
    timeValue:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(timeValue)

    -- 使用此函数设置活动结束时间
    self.handler.timeout = function(to, from)
        timeValue:setString(formatTime(to))
    end

    -- 充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.params.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(parentSize.width - 120, parentSize.height - offsetY - 10)
    parent:addChild(rechargeBtn)

    -- list背景底图
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    bgFrame:setPreferredSize(cc.size(parentSize.width - 30, parentSize.height - 100))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    -- 创建listView
    local listview = self:newGiftView(cc.size(parentSize.width - 80, parentSize.height - 105))
    listview:align(display.LEFT_BOTTOM, 25, 2)
    bgFrame:addChild(listview)

    self.handler.list = function(to, isExchange)
        local innertContainer = listview:getInnerContainer()
        local x,y = innertContainer:getPosition()

        listview:reloadData(to, true)

        if isExchange then
            performWithDelay(innertContainer,function ( ... )
                innertContainer:setPosition(cc.p(x,y))
            end,0)
        end
    end
end


function TimedExchangeLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 150)

    local function cellHandler(parent, index, model)
        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width-30, 8))
        lineSprite:align(display.CENTER_BOTTOM, listCellSize.width/2, 0)
        parent:addChild(lineSprite)

        local offsetX, offsetY = 12, 20

        local totalNum  = model["GlobalNum"]
        local singleNum = model["PersonalNum"]
        local needLv    = model["NeedLv"]
        local needVip   = model["NeedVIPLv"]

        local isEnabled, limitMessage = true, nil
        local limitlist = {
            {value = totalNum, icon  = "jchd_45.png", text = TR("全服剩余数量:%d"), x = totalNum, y  = 1, tip = TR("全服兑换结束")},
            {value = singleNum, icon = "jchd_45.png", text = TR("个人可购数量:%d"), x = singleNum, y = 1, tip = TR("个人兑换结束")},
        }
        -- Vip11~20以及以上显示为SVIP1~10
        if needVip >= SUPER_VIP_LEVEL then
            table.insert(limitlist,{value= needVip, icon = "jchd_45.png", text= TR("需求会员等级:超级会员%d"), x= self.params.player.Vip, y= needVip - SUPER_VIP_LEVEL + 1, tip= TR("会员等级不足")})
        else
            table.insert(limitlist,{value= needVip, icon = "jchd_45.png", text= TR("需求会员等级:会员%d"), x= self.params.player.Vip, y= needVip, tip= TR("会员等级不足")})
        end
        table.insert(limitlist, {value= needLv, icon = "jchd_45.png", text= TR("需求玩家等级:%d"), x= self.params.player.Lv, y= needLv, tip= TR("玩家等级不足")})

        for i, v in ipairs(limitlist) do
            if v.value and v.value >= 0 then
                local icon = ui.newSprite(v.icon)
                local iconSize = icon:getContentSize()
                icon:setPosition(offsetX, listCellSize.height-offsetY)
                parent:addChild(icon)

                local label = ui.newLabel({
                    text        = string.format(v.text, v.value),
                    color       = ColorList.ccWhite,
                    size        = 18,
                    needOutLine = true,
                    font        = _FONT_PANGWA,
                })
                local labelSize = label:getContentSize()
                label:align(display.LEFT_CENTER, offsetX+10, listCellSize.height-offsetY)
                parent:addChild(label)
                v.label = label

                offsetX = offsetX + iconSize.width + labelSize.width + 10

                if v.x < v.y then
                    isEnabled = false
                    limitMessage = v.tip
                end
            end
        end

        local isEnough, needMessage = true, nil
        local nodelist = {}
        local needCountList = {}

        for i, v in ipairs(model["NeedGameResourceList"]) do
            local card = createCardNode({
                resourceTypeSub = v.ResourceTypeSub, 
                modelId         = v.ModelId, 
                num             = v.Count,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch         = true
            })
            card:setScale(0.9)

            if isEnough then
                if GetResourceCount(v.ResourceTypeSub, v.ModelId) < v.Count then
                    isEnough = false
                    needMessage = string.format(TR("%s 不足"), GetResourceName(v.ResourceTypeSub, v.ModelId))
                end
            end
            
            table.insert(needCountList,{
                need = v.Count,
                have = GetResourceCount(v.ResourceTypeSub, v.ModelId)
            })

            table.insert(nodelist, card)
        end

        local rewardListPointX = 0
        if #nodelist > 3 then
            local needListView = ccui.ListView:create()
            needListView:setDirection(ccui.ScrollViewDir.horizontal)
            needListView:setBounceEnabled(true)
            needListView:setTouchEnabled(true)
            needListView:setPosition(cc.p(15,5))
            needListView:setContentSize(cc.size(300, 140))
            needListView:setPropagateTouchEvents(true)
            parent:addChild(needListView)

            for i,v in ipairs(nodelist) do
                needListView:pushBackCustomItem(v)
            end

            local cursorSprite = ui.newSprite("c_29.png")
            cursorSprite:setPosition(cc.p(350, listCellSize.height / 2))
            parent:addChild(cursorSprite)

            rewardListPointX = 380
        else
            local cursorSprite = ui.newSprite("c_29.png")
            table.insert(nodelist, cursorSprite)
    
            local node = Ctrl.linearLayout({
                nodes       = nodelist, 
                direction   = "horizontal", 
                margin      = 10
            })
            node:align(display.LEFT_CENTER, 35, 75)
            parent:addChild(node)

            rewardListPointX = node:getContentSize().width + 45
        end

        local rewardList = ccui.ListView:create()
        rewardList:setDirection(ccui.ScrollViewDir.horizontal)
        rewardList:setBounceEnabled(true)
        rewardList:setTouchEnabled(true)
        rewardList:setPosition(cc.p(rewardListPointX, 5))
        rewardList:setPropagateTouchEvents(true)
        parent:addChild(rewardList)

        rewardList:setContentSize(cc.size((listCellSize.width - 140) - rewardList:getPositionX(), 140))

        for i, v in ipairs(model["ExchaneGameResourceList"]) do
            local card = createCardNode({
                resourceTypeSub = v.ResourceTypeSub, 
                modelId         = v.ModelId, 
                num             = v.Count,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch         = true
            })
            card:setScale(0.9)

            rewardList:pushBackCustomItem(card)
        end

        local obtainBtn = ui.newButton({
            normalImage = (isEnabled and isEnough) and "c_8.png" or "c_183.png",
            text        = TR("兑换"),
            clickAction = function(sender, event)
                if self.model.timeout > 0 then
                    if not isEnabled then
                        ui.showFlashView(limitMessage)
                    elseif not isEnough then
                        ui.showFlashView(needMessage)
                    else
                        local count = 0
                        local tempData = {
                            Title = TR("选择次数"),
                            BtnInfo = {
                                {key = "cancle"},
                                {
                                    key = "ok",
                                    clickAction = function ( layer,pSender )
                                        self:requestExchange(model.Serial, count)
                                        layer:removeFromParent()
                                    end
                                },
                            },
                            DIYCallback = function ( p,parent,viewSize )
                                local maxCount
                                for i,v in ipairs(needCountList) do
                                    if maxCount then
                                        maxCount = math.min(maxCount, math.floor(v.have / v.need))
                                    else
                                        maxCount = math.floor(v.have / v.need)
                                    end
                                end
                                -- 跟可购买次数作比较
                                maxCount = math.min(math.min(totalNum, singleNum), maxCount)

                                p:showBuyCountView({
                                    desc            = TR("请选择购买的次数"),
                                    maxCount        = maxCount,
                                    getPriceFunc    = function ( diffCount )
                                        if maxCount < diffCount then
                                            ui.showFlashView({text = string.format(TR("当前只能购买%d"),maxCount)})
                                            return false
                                        end
                                        count = diffCount

                                        local str = ""
                                        for i,v in ipairs(model["NeedGameResourceList"]) do
                                            str = str .. string.format("%s%s * %s%d",GetColorByColorLv(GetResourceQuality(v.ResourceTypeSub, v.ModelId), 2), 
                                                GetResourceName(v.ResourceTypeSub, v.ModelId),ColorList.green, v.Count * diffCount)
                                        end
                                        return str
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
        obtainBtn:setPosition(listCellSize.width - 80, listCellSize.height / 2)
        parent:addChild(obtainBtn)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })

    return listview
end

function TimedExchangeLayer:requestSync()
    self.params.parent:newRequest({
        module      = "TimedLimitExchange",
        method      = "GetInfo",
        callback    = self.handleSync,
        data        = {self.params.enumId},
        context     = self,
    })
end


function TimedExchangeLayer:handleSync(ok, content, exchange)
    if not ok then return end
    
    local now = NetworkResData:getCurrentTime()
    local endTime = content["EndTime"]
    local activityList = content["ActivityList"]

    if endTime and now < endTime then
        self.model.timeout = endTime - now
        self.handler.timeout(self.model.timeout)
    end

    self.model.list = activityList
    self.handler.list(self.model.list,exchange)

    CacheData:set("TimedExchangeLayer.GetInfo" .. self.params.enumId, content)
end


function TimedExchangeLayer:requestExchange(id, count)
    self.params.parent:newRequest({
        module      = "TimedLimitExchange",
        method      = "Exchange",
        callback    = self.handleExchange,
        data        = {self.params.enumId, id, count},
        context     = self,
    })
end


function TimedExchangeLayer:handleExchange(ok, content)
    if not ok then return end
    self:handleSync(ok, content,true)

    self.params.updateHandler()
    self.params.bubbleHandler()
    Ctrl.showRewardList(content)
end


function TimedExchangeLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end


return TimedExchangeLayer