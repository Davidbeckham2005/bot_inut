--[[
-- 文件名：TimedUseTotal.lua
-- 描述：好礼回馈模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")


local UseTotalLayer = class("UseTotalLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

function UseTotalLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}

    self.model = {
        name= TR("累计消费"), desc= TR("当前已消费："), bubble= 0, timeout= 0, value= 0, list= nil, request= "DrawUseTotalReward",
    }

    self:initUI()
    self:requestSync()
end


function UseTotalLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)

    local offsetY = 30
    local fontSize = 25

    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, parentSize.height-offsetY)
    parent:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        color       = ColorList.ccGold,
        size        = fontSize,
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
    topupSpot:align(display.LEFT_CENTER, 30, parentSize.height - offsetY - 45)
    parent:addChild(topupSpot)

    -- "当前已消费"
    local topupLabel = ui.newLabel({
        text        = self.model.desc,
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    topupLabel:align(display.LEFT_CENTER, 54, parentSize.height-offsetY - 45)
    parent:addChild(topupLabel)

    -- 黑色底图
    local topupSprite = ui.newSprite("jchd_5.png")
    topupSprite:align(display.LEFT_CENTER, 250, parentSize.height - offsetY - 45)
    parent:addChild(topupSprite)

    local topupValue = Ctrl.newCountNode({
        type  = ResourcetypeSub.eDiamond,
        value = self.model.value,
        color = timeTextColor,
        font  = _FONT_PANGWA,
        size  = fontSize,
    })
    topupValue:align(display.LEFT_BOTTOM, 10, -2)
    topupSprite:addChild(topupValue)

    -- 使用此函数设置已经消费数量
    self.handler.value = function(to, from)
        topupValue:setValue(to, false)
    end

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

    -- 创建listView
    local listview = self:newGiftView(cc.size(parentSize.width - 80, parentSize.height - 134))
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


function UseTotalLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 120)

    local function cellHandler(parent, index, model)
        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width-30, 8))
        lineSprite:align(display.CENTER_BOTTOM, listCellSize.width/2, 0)
        parent:addChild(lineSprite)

        local tabData = self.model

        -- 标题
        local title1Label = ui.newLabel({
            text        = tabData.name,
            font        = _FONT_PANGWA,
            size        = 24,
            color       = cc.c3b(255, 212, 95),
            needOutLine = true,
        })
        title1Label:align(display.LEFT_CENTER, 5, 75)
        parent:addChild(title1Label)

        -- 消费进度
        local progressLabel = ui.newLabel({
            text        = string.format("%d/%d", tabData.value, model["Id"]),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = model["Status"] == 0 and cc.c3b(250, 0, 0) or cc.c3b(0, 200, 60),
            needOutLine = true,
        })
        progressLabel:align(display.LEFT_CENTER, 5, 40)
        parent:addChild(progressLabel)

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
        listview:align(display.LEFT_CENTER, 175, listCellSize.height/2 + 10)
        parent:addChild(listview)


        -- 领取
        local obtainButton = ui.newButton({
            normalImage= model["Status"] == 1 and "c_8.png" or "c_183.png",
            text= model["Status"] == 2 and TR("已领取") or TR("领取"),
            clickAction= function(sender, event)
                if self.model.timeout > 0 then
                    local status = model["Status"]
                    if status == 0 then
                        ui.showFlashView(TR("不能领取"))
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
        obtainButton:setPosition(listCellSize.width-70, listCellSize.height/2)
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


function UseTotalLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end

--列表数据排序,顺序为可领取,不能领取,已领取
function UseTotalLayer:sortListData()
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

function UseTotalLayer:requestSync()
    self.params.parent:newRequest({
        module= "TimedInfo",
        method= "GetUseTotalInfo",
        callback= self.handleSync,
        context= self,
    })
end


function UseTotalLayer:handleSync(ok, content)
    if not ok then return end
    --dump(content, "UseTotalLayer")

    local now = NetworkResData:getCurrentTime()
    local singleTime = content["HLHKUse"]

    -- 单笔充值
    if singleTime and now < singleTime then
        self.model.timeout = singleTime - now
        self.handler.timeout(self.model.timeout)
    end

    self.model.value = content["UseTotalReward"]
    self.model.list = content["UseTotalDrawNums"]
    --排序
    self:sortListData()

    -- 气泡
    local bubble = 0
    for i, v in ipairs(self.model.list) do
        if v["Status"] == 1 then bubble = bubble + 1 end
    end
    self.model.bubble = bubble


    self.handler.value(self.model.value)
    self.handler.list(self.model.list)
end


function UseTotalLayer:requestObtain(model)
    self.params.parent:newRequest({
        module= "TimedInfo",
        method= self.model.request,
        data= {model.Id},
        callback= function(context, ok, content)
            if not ok then return end
                self.params.updateHandler()
                Ctrl.showRewardList(content)
                self.model.bubble = self.model.bubble - 1
                self.params.bubbleHandler()
                model.Status = 2  --改为已领取状态
                self:sortListData()
                self.handler.list(self.model.list)
            end,
        context= self,
    })
end

return UseTotalLayer
