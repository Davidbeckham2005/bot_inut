--[[
-- 文件名：TimedAccumDays.lua
-- 描述：限时活动累计天数界面
-- 创建人：xiaoxiang
-- 创建时间：2015.03.25
--]]


local Ctrl = require("Common.Ctrl")

local timeTextColor = cc.c3b(90, 230, 230)

local TimedAccumDaysLayer = class("TimedAccumDaysLayer", function(params)
    return Ctrl.newNode()
end)


function TimedAccumDaysLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.model = {
        name = TR("天数累计"),
        desc = TR("连续充值天数："), 
        bubble = 0, 
        timeout = 0, 
        value = 0, 
        list = nil, 
        request = "DrawChargeDaysReward",
    }

    self:initUI()
    self:requestSync()
end


function TimedAccumDaysLayer:initUI()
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

    self.handler.timeout = function(to, from)
        timeValue:setString(formatTime(to))
    end

    -- 小圆点
    local topupSpot = ui.newSprite("jchd_4.png")
    topupSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY - 35)
    parent:addChild(topupSpot)

    -- "累计充值天数"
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
    topupSprite:align(display.LEFT_CENTER, 250, parentSize.height - offsetY - 35)
    parent:addChild(topupSprite)

    -- 天数
    local topupValue = ui.newLabel{
        text        = self.model.value .. TR("天"),
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = timeTextColor,
        needOutLine = true,
    }
    topupValue:align(display.LEFT_BOTTOM, 14, 3)
    topupSprite:addChild(topupValue)
    self.handler.value = function(to, from)
        topupValue:setString(to .. TR("天"))
    end

    -- 规则描述
    local descSpot = ui.newSprite("jchd_4.png")
    descSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY - 70)
    parent:addChild(descSpot)

    -- "累计充值天数"
    local descLabel = ui.newLabel({
        text        = TR("已充值:"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    descLabel:align(display.LEFT_CENTER, 54, parentSize.height - offsetY - 70)
    parent:addChild(descLabel)

    descLabel = ui.newLabel({
        text        = TR(""),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    descLabel:align(display.LEFT_CENTER, 160, parentSize.height - offsetY - 70)
    parent:addChild(descLabel)

    self.mDescLab = descLabel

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
    bgFrame:setPreferredSize(cc.size(parentSize.width - 30, parentSize.height - 135))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    local listview = self:newGiftView(cc.size(parentSize.width - 80, parentSize.height - 140))
    listview:reloadData(self.model.list)
    listview:align(display.LEFT_BOTTOM, 25, 2)
    bgFrame:addChild(listview)


    self.handler.list = function(to)
        local index = 1
        for i, v in ipairs(to) do
            if v["Status"] == 1 then
                index = i
                break
            end
        end
        listview:reloadData(to)
        listview:jumpToIndex(index)
    end
end


function TimedAccumDaysLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 120)

    local function cellHandler(parent, index, model)
        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width - 30, 8))
        lineSprite:align(display.CENTER_BOTTOM, listCellSize.width / 2, 0)
        parent:addChild(lineSprite)

        local tabData = self.model

        -- 标题
        local title1Label = ui.newLabel({
            text        = TR("累计充值天数"),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = cc.c3b(255, 212, 95),
            needOutLine = true,
        })
        title1Label:align(display.LEFT_CENTER, 0, listCellSize.height - 20)
        parent:addChild(title1Label)


        local bgImage = ui.newSprite("zd_12.png")
        bgImage:align(display.LEFT_CENTER, 50, 50)
        bgImage:setScale(0.8)
        parent:addChild(bgImage)

        local numText = ui.newLabel({
            text        = tostring(model["NeedValue"] or model["Id"] or ""),
            font        = _FONT_PANGWA,
            color       = cc.c3b(200, 0, 0),
            needOutLine = true,
            size        = 30,
        })
        numText:align(display.CENTER, 80, 50)
        parent:addChild(numText)


        -- 奖品
        local nodeSize = cc.size(listCellSize.width - 305, 140)
        local cellSize = cc.size(110, 140)
        local dataset = model["ResourceList"]

        local function cellHandler(parent, index, model)
            local container = createCardNode({
                resourceTypeSub = model.ResourceTypeSub, modelId =model.ModelId, num = model.Count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch = true
            })
            container:setScale(0.9)
            container:setPosition(65, 75)
            parent:addChild(container)
        end


        local listview = ui.newListView({
            direction   = "horizontal",
            viewSize    = nodeSize,
            itemSize    = cellSize,
            cellHandler = cellHandler,
        })
        listview:reloadData(dataset)
        listview:setTouchEnabled(#dataset > 4)
        listview:align(display.LEFT_CENTER, 180, listCellSize.height/2+10)
        parent:addChild(listview)


        -- 领取
        local obtainButton = ui.newButton({
            normalImage = (model["Status"] == 1 and "c_8.png") or (model["Status"] == 0 and "c_78.png") or "c_183.png",
            text        = (model["Status"] == 1 and TR("领取")) or (model["Status"] == 0 and TR("充值")) or TR("已领取"),
            size = cc.size(103, 54),
            clickAction= function(sender, event)
                if self.model.timeout > 0 then
                    local status = model["Status"]
                    if status == 0 then
                        self.params.rechargeHandler()
                    elseif status == 1 then
                        if not checkBagSpace() then return end
                        self:requestObtain(model)
                    elseif status == 2 then
                        ui.showFlashView(TR("已经领取"))
                    end
                else
                    ui.showFlashView(TR("活动已过期"))
                end
            end,
        })
        obtainButton.title1Label = title1Label
        obtainButton:setPosition(listCellSize.width - 70, listCellSize.height / 2)
        parent:addChild(obtainButton)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })

    return listview
end

function TimedAccumDaysLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end

--列表数据排序,顺序为可领取,需充值,已领取
function TimedAccumDaysLayer:sortListData()
    table.sort(self.model.list, function(a, b)
        if a.Status ~= b.Status then 
            if a.Status == 1 then 
                return true
            elseif a.Status == 0 and b.Status == 2 then 
                return true
            end
            return false
        end
        return a.Id < b.Id
    end)
end


function TimedAccumDaysLayer:requestSync()
    self.params.parent:newRequest({
        module = "TimedInfo",
        method = "GetChargeDaysInfo",
        callback = self.handleSync,
        data = {self.params.enumId},
        context = self,
    })
end


function TimedAccumDaysLayer:handleSync(ok, content)
    if not ok or type(content) ~= "table" then return end
    for i,v in ipairs(content) do
        if type(v) == "table" and v.ActivityId == self.params.enumId then
            content = v
            break
        end
    end
    if not content["ChargeDaysDrawNums"] and type(content[1]) == "table" then
        content = content[1]
    end

    local now = NetworkResData:getCurrentTime()
    local singleTime = content["ChargeDaysEndTime"]

    if singleTime and now < singleTime then
        self.model.timeout = singleTime - now
        self.handler.timeout(self.model.timeout)
    end

    self.model.value = content["ChargeDaysTotal"] or content["ChargeDays"] or 0
    self.model.list = content["ChargeDaysDrawNums"] or {}
    --排序
    self:sortListData()

    local dailyNum = tonumber(content.DailyNum) or 0
    local needNum = tonumber(content.NeedNum) or 0
    local str = string.format("%d", dailyNum)
    if needNum > 0 then
        str = str..string.format(TR("/%d 每日充值%d元,即可领取"), needNum, needNum)
    else
         str = str..TR("充值任意金额即可")
    end
    self.mDescLab:setString(str)

    -- 气泡
    local bubble = 0
    for i, v in ipairs(self.model.list) do
        if v["Status"] == 1 then bubble = bubble + 1 end
    end
    self.model.bubble = bubble


    self.handler.value(self.model.value)
    self.handler.list(self.model.list)
end


function TimedAccumDaysLayer:requestObtain(model)
    self.params.parent:newRequest({
        module = "TimedInfo",
        method = self.model.request,
        data = {self.params.enumId, model.Id},
        callback = function (context, ok, content)
            if not ok then return end
                self.params.updateHandler()
                Ctrl.showRewardList(content)
                self.model.bubble = self.model.bubble - 1
                self.params.bubbleHandler()
                model.Status = 2  --改为已领取状态
                self:sortListData()
                self.handler.list(self.model.list)
            end,
        context = self,
    })
end

return TimedAccumDaysLayer
