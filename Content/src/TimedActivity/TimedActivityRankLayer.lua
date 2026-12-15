--[[
-- 文件名：TimedActivityRankLayer.lua
-- 描述：活跃排行榜
-- 创建人：yejiyun
-- 创建时间：2016.07.20
--]]


local Ctrl = require("Common.Ctrl")
require("Data.Rule")

local TimedActivityRankLayer = class("TimedActivityRankLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

function TimedActivityRankLayer:ctor(params)
    self.params = params
    -- update handler
    self.handler = {}
    self.model = {
        des = TR("参加游戏里对应的游戏的模块,就可以获取相应的积分。根据积分进行排名,\n根据排名进行发放奖励。积分每达到%d分,就可以领取一次奖励。"),
        rewardScore = 0,
        ticket = 0,
        point = 0,
        rank = 0,
        lessScore = 0,
        timeout = 0,  
        list = nil,
        request = "GetReward",
    }
    self:initUI()
    self:requestSync()
end

--初始界面
function TimedActivityRankLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)

    local offsetY = 25
    local fontSize = 25
    local posY = parentSize.height - offsetY

    ----小圆点
    --local tipSpot = ui.newSprite("jchd_4.png")
    --tipSpot:align(display.LEFT_CENTER, 30, posY + 12)
    --parent:addChild(tipSpot)

    --提示
    --local desLabel = ui.newLabel({
    --    text        = string.format(self.model.des, self.model.rewardScore),
    --    needOutLine = true,
    --    font        = _FONT_PANGWA,
    --    size        = fontSize - 5,
    --    color       = ColorList.ccWhite,
    --})
    --self.handler.des = function(rewardScore)
    --    desLabel:setString(string.format(self.model.des, rewardScore))
    --end
    --desLabel:align(display.LEFT_CENTER, 54, posY)
    --parent:addChild(desLabel)

    --posY = posY - 2 * offsetY + 13

    --小圆点
    local pointSpot = ui.newSprite("jchd_4.png")
    pointSpot:align(display.LEFT_CENTER, 30, posY)
    parent:addChild(pointSpot)

    --积分
    local pointLabel = ui.newLabel({
        text        = string.format(TR("当前积分: #00FF00%d"), self.model.point),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccWhite,
    })
    pointLabel:align(display.LEFT_CENTER, 54, posY)
    self.handler.point = function(point)
        pointLabel:setString(string.format(TR("当前积分: #00FF00%d"), point))
    end
    parent:addChild(pointLabel)

    --排名
    local rankLabel = ui.newLabel({
        text        = self.model.rank ~= 0 and string.format(TR("当前排名: #00FF00%d"), self.model.rank) or TR("当前排名:暂无排名"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccWhite,
    })
    rankLabel:align(display.LEFT_CENTER, 290, posY)
    self.handler.rank = function(rank)
        rankLabel:setString(rank ~= 0 and string.format(TR("当前排名: #00FF00%d"), rank) or TR("当前排名:暂无排名"))
    end
    parent:addChild(rankLabel)
    posY = posY - offsetY - 10

    --小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, posY)
    parent:addChild(timeSpot)

    -- 活动时间
    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 54, posY)
    parent:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 215, posY)
    parent:addChild(timeSprite)

    --倒计时
    local timeValue = ui.newLabel({
        text  = formatTime(self.model.timeout),
        font  = _FONT_PANGWA,
        color = timeTextColor,
        size  = fontSize,
    })
    timeValue:align(display.LEFT_BOTTOM, 14, 5)
    timeSprite:addChild(timeValue)

    self.handler.timeout = function(time)
        timeValue:setString(formatTime(time))
    end

    --领取按钮
    self.mObtainBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("领取"),
        fontSize = 25,
        size = cc.size(120, 50),
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(520, posY),
        clickAction = function()
            if self.model.ticket == 0 then 
                ui.showFlashView{text = TR("没有可领取的奖励")}
            else
                self:requestObtain()
            end
        end,
    })
    self.handler.obtain = function(ticket)
        self.mObtainBtn:loadTextureNormal(ticket > 0 and "c_7.png" or "c_84.png")
        self.mObtainBtn:loadTexturePressed(ticket > 0 and "c_7.png" or "c_84.png")
    end
    parent:addChild(self.mObtainBtn)

    --抽奖券
    local ticketLable = ui.createLabelWithBg({
        bgFilename = "xshd_90.png",
        labelStr = string.format("%d", self.model.ticket),
        offset = 20,
        alignType = ui.TEXT_ALIGN_RIGHT,
        needShadow = true,
    })
    ticketLable:setPosition(cc.p(620, posY))
    self.handler.ticket = function(ticket)
        ticketLable:setString(string.format("%d", ticket))
    end
    parent:addChild(ticketLable)

    --帮助
    local helpBtn = ui.newButton({
        normalImage = "zh_4.png",
        position = cc.p(750, posY + 15),
        clickAction = function()
            ui.showRole(RuleDescription.eTimedActivityRank.desInfor)
        end
    })
    helpBtn:setScale(0.9)
    parent:addChild(helpBtn)

    -- list背景底图
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    bgFrame:setPreferredSize(cc.size(parentSize.width - 30, parentSize.height - 110))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    --列表
    local listview = self:newGiftView(cc.size(parentSize.width - 80, parentSize.height - 114))
    listview:align(display.LEFT_BOTTOM, 25, 2)
    bgFrame:addChild(listview)

    self.handler.list = function(to)
        listview:reloadData(to)
    end

end

--奖励列表
function TimedActivityRankLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 170)

    local function cellHandler(parent, index, model)
        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width - 30, 8))
        lineSprite:align(display.CENTER_BOTTOM, listCellSize.width / 2, 0)
        parent:addChild(lineSprite)

        -- 标题
        local titleLabel = ui.newLabel({
            text        = string.format(TR("{%s}排名第{FBFE00}%d{FFFFFF}可获得{FBFE00}(积分至少达到%d){FFFFFF}"), "jchd_45.png", index, self.model.lessScore),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        titleLabel:align(display.LEFT_CENTER, 5, listCellSize.height - 25)
        parent:addChild(titleLabel)

        -- 奖品
        local nodeSize = cc.size(listCellSize.width - 345, 140)
        local cellSize = cc.size(110, 130)
        local dataset = AnalysisStrResList(model["RewardList"])

        local function cellHandler(parent, index, model)
            local container = createCardNode({
                resourceTypeSub = model.resourcetypeSub, 
                modelId = model.modelId, 
                num = model.count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch = true
            })
            container:setScale(0.9)
            container:setPosition(65, 75)
            parent:addChild(container)
        end

        local lvBgSprite = ui.newSprite("c_60.png")
        lvBgSprite:setPosition(cc.p(70,listCellSize.height * 0.4))
        lvBgSprite:setScale(0.7)
        parent:addChild(lvBgSprite)

        local lvLabel = ui.newLabel({
            text        = tostring(index),
            color       = ColorList.ccGold,
            font        = _FONT_PANGWA,
            size        = 40,
            needOutLine = true,
        })
        lvLabel:setPosition(cc.p(60,listCellSize.height * 0.4))
        parent:addChild(lvLabel)

        local listview = ui.newListView({
            direction   = "horizontal",
            viewSize    = nodeSize,
            itemSize    = cellSize,
            cellHandler = cellHandler,
        })
        listview:setPropagateTouchEvents(true)
        listview:reloadData(dataset)
        listview:align(display.LEFT_CENTER, 130, listCellSize.height / 2 - 20)
        parent:addChild(listview) 

        --玩家名字
        local nameLabel = ui.newLabel({
            text        = model.PlayerName or TR(""),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        nameLabel:align(display.LEFT_CENTER, 520, listCellSize.height / 2 )
        parent:addChild(nameLabel)

        --积分
        local pointLabel = ui.newLabel({
            text        = model.Score and string.format(TR("积分: #00FF00%d"), model.Score) or TR(""),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        pointLabel:align(display.LEFT_CENTER, 520, listCellSize.height / 2  - 30 )
        parent:addChild(pointLabel)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })
    return listview
end


function TimedActivityRankLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end

--请求信息
function TimedActivityRankLayer:requestSync()
    self.params.parent:newRequest({
        module   = "TimedScoreRank",
        method   = "GetInfo",
        data     = {self.params.enumId},
        callback = self.handleSync,
        context  = self,
    })
end

--信息回复
function TimedActivityRankLayer:handleSync(ok, content)
    if not ok then return end
    local now = NetworkResData:getCurrentTime()
    local endTime = content["EndDate"]

    if endTime and now < endTime then
        self.model.timeout = endTime - now
        self.handler.timeout(self.model.timeout)
    end

    self.model.rewardScore = content["RewardScore"] or 0
    self.model.ticket = content["CanRewardCount"] or 0
    self.model.lessScore = content["LessScore"] or 0
    self.model.rank = content["Rank"] or 0
    self.model.point = content["Score"] or 0
    self.model.list = content["RankList"] or {}

    self.handler.ticket(self.model.ticket)
    --self.handler.des(self.model.rewardScore)
    self.handler.obtain(self.model.ticket)
    self.handler.rank(self.model.rank)
    self.handler.point(self.model.point)
    self.handler.list(self.model.list)
end

--请求领取
function TimedActivityRankLayer:requestObtain()
    self.params.parent:newRequest({
        module   = "TimedScoreRank",
        method   = self.model.request,
        data     = {self.params.enumId},
        callback = self.handleObtain,
        context  = self,
    })
end

--领取回复
function TimedActivityRankLayer:handleObtain(ok, content)
    if not ok then return end
    self.params.updateHandler()
    Ctrl.showRewardList(content)
    self:requestSync()
end

return TimedActivityRankLayer
