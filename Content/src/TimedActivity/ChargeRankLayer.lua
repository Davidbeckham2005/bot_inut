--[[
-- 文件名：ChargeRankLayer.lua
-- 描述：好礼回馈模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")


local ChargeRankLayer = class("ChargeRankLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

function ChargeRankLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.mTypeModel = params.id

    if params.id == ModuleSub.eRechargeRanking then
        self.model = {
            name    = TR("充值排名"),
            desc    = TR("当前充值："),
            brief   = string.format(TR("结算前进入%s{FBFE00}(非绑定){FFFFFF}充值排行榜{FBFE00}(每4分钟刷新){FFFFFF}可领取奖励"),
                GetResourceName(ResourcetypeSub.eDiamond)),
            itemFmt = TR("排名第{FBFE00}%s{FFFFFF}可获得{FBFE00}(至少充值%s)"),
            timeout = params.endDate - NetworkResData:getCurrentTime(),
            value   = 0,
            rank    = 0,
            list    = nil,
            request = "GetChargeRankInfo",
        }
    else
        self.model = {
            name    = TR("消费排名"),
            desc    = TR("当前消费："),
            brief   = string.format(TR("结算前进入%s{FBFE00}(非绑定){FFFFFF}消费排行榜{FBFE00}(每4分钟刷新){FFFFFF}可领取奖励"),
                GetResourceName(ResourcetypeSub.eDiamond)),
            itemFmt = TR("排名第{FBFE00}%s{FFFFFF}可获得{FBFE00}(至少消费%s)"),
            timeout = params.endDate - NetworkResData:getCurrentTime(),
            value   = 0,
            rank    = 0,
            list    = nil,
            request = "GetUseDiamondRankInfo",
        }
    end

    self:initUI()

    self:requestSync()
end


function ChargeRankLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)

    local offsetY = 15
    local fontSize = 25

    local line = {
        parentSize.height - offsetY,
        parentSize.height - offsetY - 35,
        parentSize.height - offsetY - 70,
        parentSize.height - offsetY - 105,
    }

    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, parentSize.height-offsetY)
    parent:addChild(timeSpot)

    ----- 小圆点
    local dotPos = {
        cc.p(30, line[1]),
        cc.p(30, line[3]),
        cc.p(355, line[3]),
        cc.p(30, line[4]),
    }
    for i, v in pairs(dotPos) do
        local dot = ui.newSprite("jchd_4.png")
        dot:align(display.LEFT_CENTER, v.x, v.y)
        parent:addChild(dot)
    end

    ----- 黑底
    local bgPos = {
        cc.p(510, line[3]),
        cc.p(185, line[3]),
        cc.p(220, line[4]),
    }
    for i, v in ipairs(bgPos) do
        local bgSprite = ui.newSprite("jchd_5.png")
        bgSprite:align(display.LEFT_CENTER, v.x, v.y)
        parent:addChild(bgSprite)
    end

    -- 文字
    local texts = {
        [1] = {
            text        = TR("活动倒计时："),
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = fontSize,
            color       = ColorList.ccGold,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(54, line[4]),
        },
        [2] = {
            text   = formatTime(self.model.timeout),
            font   = _FONT_PANGWA,
            color  = timeTextColor,
            size   = fontSize,
            anchor = cc.p(0, 0.5),
            pos    = cc.p(225, line[4]),
        },
        [3] = {
            text        = TR("当前排名："),
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = fontSize,
            color       = ColorList.ccGold,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(380, line[3]),
        },
        [4] = {
            text        = self.model.rank,
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = fontSize,
            color       = timeTextColor,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(520, line[3]),
        },
        [5] = {
            text        = self.model.desc,
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = fontSize,
            color       = ColorList.ccGold,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(54, line[3]),
        },
        [6] = {
            text        = self.model.value.. (self.mTypeModel == ModuleSub.eRechargeRanking and TR("元") or ""),
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = fontSize,
            color       = timeTextColor,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(200, line[3]),
        },
        [7] = {
            text        = self.model.brief,
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = 25,
            color       = ColorList.ccWhite,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(54, line[1]),
        },
        [8] = {
            text = TR("奖励通过领奖中心发放"),
            needOutLine = true,
            font        = _FONT_PANGWA,
            size        = 25,
            color       = ColorList.ccWhite,
            anchor      = cc.p(0, 0.5),
            pos         = cc.p(54, line[2]),
        },
    }
    local labels = {}
    for i, v in ipairs(texts) do
        local label = ui.newLabel(v)
        label:setAnchorPoint(v.anchor or cc.p(0.5, 0.5))
        label:setPosition(v.pos or cc.p(0, 0))
        parent:addChild(label)

        labels[i] = label
    end

    labels[7]:setScaleX(.95)

    -- 使用此函数更新结束时间
    self.handler.timeout = function(to)
        labels[2]:setString(formatTime(to))
    end

    -- 使用此函数设置当前充值最大数值
    self.handler.set_value = function(to)
        if self.mTypeModel == ModuleSub.eRechargeRanking then
            labels[6]:setString(to..TR("元"))
        else
            labels[6]:setString(to)
        end
    end

    -- 使用此函数设置当前排名
    self.handler.set_rank = function(to)
        if to < 0 then
            labels[4]:setString(TR("榜外"))
        else
            labels[4]:setString(to)
        end
    end

    -- 充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.params.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(parentSize.width - 100, parentSize.height - offsetY - 100)
    parent:addChild(rechargeBtn)


    -- list背景底图
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    bgFrame:setPreferredSize(cc.size(parentSize.width - 30, parentSize.height - 160))
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(15, 15))
    self:addChild(bgFrame)

    local listview = self:newGiftView(cc.size(parentSize.width - 80, parentSize.height - 164))
    listview:reloadData(self.model.list)
    listview:align(display.LEFT_BOTTOM, 25, 2)
    bgFrame:addChild(listview)

    self.handler.set_list = function(to)
        table.sort(to, function (a, b)
            return a.Num < b.Num
        end)
        listview:reloadData(to)
    end
end


function ChargeRankLayer:newGiftView(listSize)
    local listCellSize = cc.size(listSize.width, 160)

    local function cellHandler(parent, index, data)
        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(listCellSize.width-30, 8))
        lineSprite:align(display.CENTER_BOTTOM, listCellSize.width/2, 0)
        parent:addChild(lineSprite)

        -- 小圆点
        local dotSprite = ui.newSprite("jchd_45.png")
        dotSprite:align(display.CENTER, 15, 135)
        parent:addChild(dotSprite)

        -- 玩家名
        local name = TR("（空缺）")
        local color = ColorList.ccWhite
        if data.PlayerName and data.PlayerName ~= "" then
            name = data.PlayerName
            color = ColorList.ccGold

            -- 玩家充值数量
            if data.PlayerNum and data.PlayerNum > 0 then
                local chargeNumLabel = ui.newLabel({
                    text        = data.PlayerNum,
                    font        = _FONT_PANGWA,
                    size        = 26,
                    color       = timeTextColor,
                    needOutLine = true,
                })
                chargeNumLabel:align(display.LEFT_CENTER, listSize.width - 200, 50)
                parent:addChild(chargeNumLabel)
            end
        end
        local playerNameLabel = ui.newLabel({
            text        = name,
            font        = _FONT_DEFAULT,
            size        = 26,
            color       = color,
            needOutLine = true,
            outlineSize = 1,
        })
        playerNameLabel:align(display.LEFT_CENTER, listSize.width - 200, 95)
        parent:addChild(playerNameLabel)

        -- 标题
        local titleLabel = ui.newLabel({
            text        = string.format(self.model.itemFmt, data.Num, data.NeedMinNum),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        titleLabel:align(display.LEFT_CENTER, 35, 135)
        parent:addChild(titleLabel)

        -------------------- 奖品 --------------------
        local nodeSize = cc.size(listCellSize.width - 260, 140)
        local cellSize = cc.size(110, 140)
        local dataset = AnalysisStrResList(data["ResourceList"])

        local function cellHandler(parent, index, data)
            local container = createCardNode({
                resourceTypeSub = data.resourcetypeSub, modelId = data.modelId, num = data.count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch = true,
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
        listview:align(display.LEFT_CENTER, 30, listCellSize.height/2 - 10)
        parent:addChild(listview)
        ----------------------------------------
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = cellHandler,
    })

    return listview
end


function ChargeRankLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
        self.model.timeout = 0
    end

    self.handler.timeout(self.model.timeout)
end


function ChargeRankLayer:requestSync()
    self.params.parent:newRequest({
        module   = "TimedInfo",
        method   = self.model.request,
        -- data     = {self.params.enumId},
        callback = self.handleSync,
        context  = self,
    })
end


function ChargeRankLayer:handleSync(ok, content)
    if not ok then return end

    dump(content, content)
    local now = NetworkResData:getCurrentTime()

    -- 当前排名和充值数量
    self.model.rank = content["SelfIndex"] or content["SelfRank"]
    self.model.value = content["Num"]

    -- 奖励
    self.model.list = content["Rewards"] or {}

    self.handler.set_value(self.model.value)
    self.handler.set_rank(self.model.rank)
    self.handler.set_list(self.model.list)
end

return ChargeRankLayer
