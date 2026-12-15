--[[
-- 文件名：TimedSlotLayer.lua
-- 描述：宝库抽奖页面
-- 创建人：杨科
-- 创建时间：2015.05.27
--]]

local Ctrl = require("Common.Ctrl")
local tickCache = require("Common.TimeTickCache")
local CacheData = require("Common.PlayerCacheData")

local TimedSlotLayer = class("TimedSlotLayer", function(params)
    return Ctrl.newNode()
end)

local timeTextColor = cc.c3b(90, 230, 230)

local SlotType = {  -- 宝库类型
    eNormal = 1,    -- 普通
    ePretty = 2,    -- 高级
}

function TimedSlotLayer:ctor(params)
    self.mParams = params

    if params.endDate then
        tickCache:setTick("TimedSlotLayer.EndDate", params.endDate - NetworkResData:getCurrentTime())
    end

    self:setContentSize(params.size)

    self:createUI(params)

    local cache, _, timing = CacheData:get("TimedSlotLayer.GetInfo")
    if not cache or timing > 180 then
        -- 没有缓存或者缓存时间超过3分钟,重新请求网络
        self:requestInfo()
    else
        self:responseInfo(true, cache)
    end
end

function TimedSlotLayer:createUI(params)
    local parent = self
    local parentSize = params.size
    parent:setContentSize(parentSize)

    -- 底部偏移
    local offsetBottom = (parentSize.height / 2 - 280) > 0 and (parentSize.height / 2 - 280) or 0

    -- 充值按钮
    local btnRecharge = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        scale       = 0.9,
        clickAction = function()
            params.rechargeHandler()
        end
    })
    btnRecharge:setPosition(params.size.width - 140, params.size.height - 20)
    self:addChild(btnRecharge, 1)

    -- 问号按钮
    local btnRule = ui.newButton{
        normalImage = "zh_4.png",
        position    = cc.p(params.size.width - 90, params.size.height - 100),
        clickAction = function()
            require("Data.Rule")
            ui.showRole(RuleDescription.eTimeSlot.desInfor)
        end,
    }
    self:addChild(btnRule)

    local rewardPreView = ui.newButton({
        normalImage = "c_50050.png",
        scale       = 0.8,
        position    = cc.p(params.size.width - 190, params.size.height - 95),
        clickAction = function ( ... )
            self:createRewardPreview()
        end
    })
    self:addChild(rewardPreView)

    local offsetY = 30
    local fontSize = 25

    -- 小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 16, parentSize.height-offsetY)
    parent:addChild(timeSpot)

    -- “活动倒计时”
    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = fontSize,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 40, parentSize.height-offsetY)
    parent:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 201, parentSize.height-offsetY)
    parent:addChild(timeSprite)

    -- 结束时间
    self.mEndTimeLabel = ui.newLabel({
        text  = formatTime(0),
        font  = _FONT_PANGWA,
        color = timeTextColor,
        size  = fontSize,
    })
    self.mEndTimeLabel:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(self.mEndTimeLabel)

    -- 小圆点
    local topupSpot = ui.newSprite("jchd_4.png")
    topupSpot:align(display.LEFT_CENTER, 16, parentSize.height - offsetY - 45)
    parent:addChild(topupSpot)

    -- 充值进度
    self.mTipsTimeLabel = ui.newLabel{
        text = string.format(TR("充值%s%s%s元获得{%s}%sx%s  %s当前已充值%s%s/%s"),
            ColorList.green, 0, ColorList.gold,   -- 抽奖卷单价
            "xshd_36.png", ColorList.green, 1,     -- 获得抽奖卷多少个
            ColorList.white, ColorList.green, 0, 0),               -- 充值进度
        color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        size        = fontSize,
        needOutLine = true,
    }
    self.mTipsTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mTipsTimeLabel:align(display.LEFT_CENTER, 40, parentSize.height-offsetY - 45)
    self:addChild(self.mTipsTimeLabel)

    -- 积分排名列表底图
    local leftBgnSprite = cc.Sprite:create("xshd_33.png")
    leftBgnSprite:setPosition(685, 210 + offsetBottom)
    self:addChild(leftBgnSprite)

    local label = ui.newLabel{
        text  = TR("抽奖积分排名"),
        color = ColorList.ccGold,
        font  = _FONT_PANGWA,
        size  = 28,
        x     = 140,
        y     = 375,
        needOutLine = true,
    }
    leftBgnSprite:addChild(label)

    -- 积分排名列表
    self.mRankListView = self:createRankList(cc.size(257, 272))
    self.mRankListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mRankListView:setPosition(685, 218 + offsetBottom)
    self:addChild(self.mRankListView, 1)

    -- 我的积分排名
    self.mMyRankInfoView = self:createMyRankInfoView(cc.size(257, 40))
    self.mMyRankInfoView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mMyRankInfoView:setPosition(685, 50 + offsetBottom)
    self:addChild(self.mMyRankInfoView, 1)

    --
    self.mTabCtrl = self:createSlotTabCtrl()
    self.mTabCtrl:setPosition(5, 7 + offsetBottom)
    self:addChild(self.mTabCtrl)
end

-- 奖励预览
function TimedSlotLayer:createRewardPreview( ... )
    local function DIYCallback( bgSprite,bgSize )
        local viewSize = cc.size(bgSize.width * 0.9, bgSize.height * 0.9)
        local cellSize = cc.size(viewSize.width,viewSize.height * 0.33)
        
        local function createRewardNode(v)
            local item = ccui.Widget:create()
            item:setContentSize(cc.size(130,cellSize.height))

            local v = clone(v)
            local card = createCardNode({
                cardShowAttrs   = {
                    CardShowAttr.eBorder,
                    CardShowAttr.eName,
                    CardShowAttr.eLevel,
                    CardShowAttr.eDebris,
                    CardShowAttr.eNum},
                num             = v.count,
                isTouch         = true,
                resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub,
                modelId         = v.modelId,
            })
            card:setPosition(cc.p(65,cellSize.height / 2 + 10))
            item:addChild(card)

            return item
        end

        local function cellHandler(parent, index, model)
            local rewards = AnalysisStrResList(model.ReturnResource)
        
            local icon = ui.newSprite("c_138.png")
            icon:setScale(0.7)
            icon:setPosition(75, cellSize.height / 2 + 10)
            parent:addChild(icon)

            local label = ui.newLabel{
                text        = model.Rank,
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                size        = 35,
                align       = display.CENTER,
                needOutLine = true,
            }
            label:setPosition(cc.p(65,cellSize.height / 2 + 10))
            parent:addChild(label)

            local lineSprite = ui.newSprite("c_19.png")
            lineSprite:setPosition(cellSize.width / 2,3)
            lineSprite:setScale(0.9)
            parent:addChild(lineSprite)
            
            local itemsMarigin = 0
            local list
            if #rewards > 3 then
                -- 奖励
                list = ccui.ListView:create()
                list:setBounceEnabled(true)
                list:setDirection(ccui.ScrollViewDir.horizontal)
            else
                list = cc.Node:create()
                local cnt = 0
                function list:pushBackCustomItem(item)
                    local itemSize = item:getContentSize()
                    item:setPosition(itemSize.width / 2 + (itemSize.width + itemsMarigin) * cnt, cellSize.height / 2)
                    list:addChild(item)
                    cnt = cnt + 1
                end
            end
    
            list:setContentSize(cc.size(420, cellSize.height))
            list:setAnchorPoint(cc.p(0, 0.5))
            list:setPosition(140, cellSize.height / 2)
            parent:addChild(list, 1)
    
            for _, v in ipairs(rewards) do
                local card = createRewardNode(v)
                list:pushBackCustomItem(card)
            end
        end
    
        local listview = ui.newListView({
            direction   = "vertical",
            viewSize    = viewSize,
            itemSize    = cellSize,
            cellHandler = cellHandler,
            margin      = 10,
        })
        local cache = CacheData:get("TimedSlotLayer.GetInfo")
        listview:reloadData(cache and cache["LuckdrawRankreturnConfig"])
        listview:align(display.LEFT_BOTTOM, 50, 10)
    
        -- 置于顶端
        listview:forceDoLayout()
        listview:jumpToTop()
    
        bgSprite:addChild(listview)
    end

    local layer = require("Common.CommonPopLRLayer").new({
        title = "xshd_106.png",
        DIYCallback = DIYCallback,
    })
    cc.Director:getInstance():getRunningScene():addChild(layer)
end

-- 创建普通宝库和高级宝库
function TimedSlotLayer:createSlotTabCtrl()
    local node = cc.Node:create()
    local viewSize = ui.getImageSize("xshd_34.png")
    node:setContentSize(viewSize)

    local bgnSprite = cc.Sprite:create("xshd_34.png")
    bgnSprite:setPosition(viewSize.width / 2, viewSize.height / 2)
    node:addChild(bgnSprite)

    -- 普通宝库老虎机
    node.mNormalSlotView = self:createSlotMachine({})
    node.mNormalSlotView:setScale(0.85)
    node.mNormalSlotView:setPosition(18, 25)
    node:addChild(node.mNormalSlotView)

    -- 高级宝库老虎机
    node.mPrettySlotView = self:createSlotMachine({})
    node.mPrettySlotView:setScale(0.85)
    node.mPrettySlotView:setPosition(18, 25)
    node:addChild(node.mPrettySlotView)

    -- 显示翻倍系数
    local label0 = ui.newLabel{
        text  = "{FFFFFF}",
        color = ColorList.ccWhite,
        x     = viewSize.width / 2,
        font  = _FONT_PANGWA,
        y     = 250,
        needOutLine = true,
    }
    node:addChild(label0)

    -- 显示抽奖消耗
    local label1 = ui.newLabel{
        text  = "{FFFFFF}",
        color = ColorList.ccBlack,
        x     = 180,
        y     = 150,
    }
    label1:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(label1)

    -- 显示获得积分
    local label2 = ui.newLabel{
        text  = "{FFFFFF}",
        color = ColorList.ccBlack,
        x     = 180,
        y     = 125,
    }
    label2:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(label2)

    -- 普通宝库抽奖消耗
    local curTab = SlotType.eNormal

    -- 抽奖配置(消耗道具以及数量)
    local _config = {}

    -- 抽一次按钮
    local running = false
    local btnOnce = ui.newButton{
        text        = TR("抽奖"),
        normalImage = "c_8.png",
        position    = cc.p(195, 195),
        clickAction = function()
            if not checkBagSpace() then
                return
            end
            if curTab == SlotType.eNormal then
                if _config[SlotType.eNormal] then
                    if NetworkResData:getGoodsCountByModelId(_config[SlotType.eNormal].useId) < _config[SlotType.eNormal].num then
                        ui.showFlashView{parent = self.mParams.parent, text = TR("道具不足")}
                        return
                    end
                end
                self:requestDraw(SlotType.eNormal, 1)
            elseif curTab == SlotType.ePretty then
                if _config[SlotType.ePretty] then
                    if NetworkResData:getGoodsCountByModelId(_config[SlotType.ePretty].useId) < _config[SlotType.ePretty].num then
                        ui.showFlashView{parent = self.mParams.parent, text = TR("道具不足")}
                        return
                    end
                end
                self:requestDraw(SlotType.ePretty, 1)
            end
        end,
    }
    node:addChild(btnOnce)

    -- 十连抽按钮
    local btnTen = ui.newButton{
        text        = TR("十连抽"),
        normalImage = "c_8.png",
        position    = cc.p(340, 195),
        clickAction = function()
            if not checkBagSpace() then
                return
            end
            if curTab == SlotType.eNormal then
                if _config[SlotType.eNormal] then
                    if NetworkResData:getGoodsCountByModelId(_config[SlotType.eNormal].useId) < (_config[SlotType.eNormal].num * 10) then
                        ui.showFlashView{parent = self.mParams.parent, text = TR("道具不足")}
                        return
                    end
                end
                self:requestDraw(SlotType.eNormal, 10)
            elseif curTab == SlotType.ePretty then
                if _config[SlotType.ePretty] then
                    if NetworkResData:getGoodsCountByModelId(_config[SlotType.ePretty].useId) < (_config[SlotType.ePretty].num * 10) then
                        ui.showFlashView{parent = self.mParams.parent, text = TR("道具不足")}
                        return
                    end
                end
                self:requestDraw(SlotType.ePretty, 10)
            end
        end,
    }
    node:addChild(btnTen)

    local function cellHandler(parent, idx)

    end

    -- 当前加倍系数
    local _info = {}
    local function cellChangedHandler(toIdx, fromIdx)
        curTab = toIdx
        if toIdx == SlotType.eNormal then       -- 普通
            if _config[SlotType.eNormal] then
                label1:setString(string.format(TR("每次消耗:{8A0604}{%s}x%s"), _config[SlotType.eNormal].icon, _config[SlotType.eNormal].num))
                label2:setString(string.format(TR("获得积分:{8A0604}%s"), _config[SlotType.eNormal].num))
            end
            if _info[SlotType.eNormal] and _info[SlotType.eNormal] > 1 then
                label0:setVisible(true)
                label0:setString(string.format(TR("现在抽奖必出%s倍奖励"), _info[SlotType.eNormal]))
            else
                label0:setVisible(false)
            end
            node.mNormalSlotView:setVisible(true)
            node.mPrettySlotView:setVisible(false)
        elseif toIdx == SlotType.ePretty then   -- 高级
            if _config[SlotType.ePretty] then
                label1:setString(string.format(TR("每次消耗:{8A0604}{%s}x%s"), _config[SlotType.ePretty].icon, _config[SlotType.ePretty].num))
                label2:setString(string.format(TR("获得积分:{8A0604}%s"), _config[SlotType.ePretty].num))
            end
            if _info[SlotType.ePretty] and _info[SlotType.ePretty] > 1 then
                label0:setVisible(true)
                label0:setString(string.format(TR("现在抽奖必出%s倍奖励"), _info[SlotType.ePretty]))
            else
                label0:setVisible(false)
            end
            node.mNormalSlotView:setVisible(false)
            node.mPrettySlotView:setVisible(true)
        end
    end

    local tabCtrl = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = viewSize,
        tabAlign       = 4,            -- 按钮左对齐
        default        = curTab,-- 默认选中页
        cellHandler    = cellHandler,
        changedHandler = cellChangedHandler,
        tabList        = {
            [1] = {
                tag = SlotType.eNormal,
                text = TR("普通宝库"),
            },
            [2] = {
                tag = SlotType.ePretty,
                text = TR("高级宝库")
            },
        },
    })

    node:addChild(tabCtrl)

    -- LuckdrawConfig:
    -- ExchangeQuota:兑换额度
    -- ExchangeResource:兑换获得资源
    -- OrdinaryUseResource:普通单次抽奖消耗
    -- SeniorUseResource:高级单次抽奖消耗
    function node.setConfig(node, config)
        local OrdinaryUseResource = AnalysisStrResList(config.OrdinaryUseResource)[1]
        local SeniorUseResource = AnalysisStrResList(config.SeniorUseResource)[1]
        _config = {
            [SlotType.eNormal] = {
                icon  = "xshd_36.png",
                num   = OrdinaryUseResource.count,
                useId = OrdinaryUseResource.modelId,
            },
            [SlotType.ePretty] = {
                icon  = "xshd_36.png",
                num   = SeniorUseResource.count,
                useId = SeniorUseResource.modelId,
            },
        }
        if tabCtrl then
            cellChangedHandler(curTab, curTab)
        end
    end

    -- 设置当前信息:加倍系数等
    --[[
        Integral:玩家当前累计积分
        RechargeNum:玩家当前累计充值数量
        OrdinaryPlusRatio:当前普通加倍系数
        SeniorPlusRatio:当前高级加倍系数
        Rank:自己排名
        Ratio:自己返回钻石比例
    --]]
    function node.setInfo(node, info)
        _info = {
            [SlotType.eNormal] = info.OrdinaryPlusRatio,
            [SlotType.ePretty] = info.SeniorPlusRatio,
        }
        if tabCtrl then
            cellChangedHandler(curTab, curTab)
        end
    end

    return node
end

-- 创建一个老虎机
function TimedSlotLayer:createSlotMachine(rewards)
    local slot = require("TimedActivity.SlotMachine").new({
        width = 6,
        height = 4,
        margin = 10,
    })

    local slotView = cc.Node:create()

    local total = slot:get_total() --奖励数量

    -- 光标
    local cursorSprite = cc.Sprite:create("c_34.png")
    cursorSprite:setPosition(slot:get_cur_pos())
    slotView:addChild(cursorSprite, 1)

    --[[-- * * * * * * * * * * * * * * * * * * * * * * * --]]--

    --
    function slotView:setRewards(rewards)
        rewards = rewards or {}
        if slotView._rewardCards then
            for _, oldCard in ipairs(slotView._rewardCards) do
                if oldCard and not tolua.isnull(oldCard) then
                    oldCard:removeFromParent()
                end
            end
        end
        slotView._rewardCards = {}
        for i = 1, total do -- 创建奖励节点
            local v = rewards[i]
            local isDoubleSlot = (v ~= nil) and (v.IsDouble == 1 or v.IsDouble == true)
            local card = require("Common.CardNode").new({
                isBigCard       = false,
                isTouchEnabled  = (v ~= nil) and (not isDoubleSlot),
                onClickCallback = function()
                    if not v then
                        return
                    end
                    
                    Ctrl.showItemInfo({
                        type = AnalysisStrResList(v.OutResource)[1].resourcetypeSub,
                        id = AnalysisStrResList(v.OutResource)[1].modelId,
                    })
                end,
            })

            -- 绑定数据
            card.__data = v

            if v and (v.IsDouble == 0 or v.IsDouble == false or v.IsDouble == nil) then
                local resource = AnalysisStrResList(v.OutResource)[1]
                if resource then
                    resource.num = resource.count
                    resource.cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum,}
                    card:setCardData(resource)
                end
            elseif v and (v.IsDouble == 1 or v.IsDouble == true) then
                -- xshd_32.png  x2
                -- xshd_31.png  x3
                card:setEmpty({}, "c_1.png")
                local img
                local pos
                if v.Ratio == 2 then
                    img = "xshd_32.png"
                    pos = cc.p(45, 45)
                elseif v.Ratio == 3 then
                    img = "xshd_31.png"
                    pos = cc.p(39, 47)
                else
                    card:addChild(ui.newLabel{
                        text        = TR("下一次\n奖品x") .. tostring(v.Ratio),
                        color       = ColorList.ccGold,
                        size        = 20,
                        x           = 45,
                        y           = 45,
                        font        = _FONT_PANGWA,
                        needOutLine = true,
                    })
                end

                if img then
                    local tipSprite = cc.Sprite:create(img)
                    tipSprite:setPosition(pos)
                    card:addChild(tipSprite)
                end
            elseif not v then
                card:setEmpty({}, "c_1.png")
                card:addChild(ui.newLabel{
                    text        = TR("再来\n一次"),
                    color       = Ctrl.randomColor(),
                    x           = 45,
                    y           = 45,
                    font        = _FONT_PANGWA,
                    needOutLine = true,
                })
            end

            card:setPosition(slot:get_cur_pos(i))
            slotView:addChild(card)
            table.insert(slotView._rewardCards, card)
        end
    end
    slotView:setRewards(rewards)

    -- 设置光标位置
    function slotView:setCursor(cursor)
        slot:set_cursor(cursor)
        cursorSprite:setPosition(slot:get_cur_pos())
    end

    -- 获取光标位置
    function slotView:getCursor(cursor)
        return slot:get_cursor()
    end

    -- 获取奖励数量
    function slotView:getTotal()
        return total
    end

    -- 闪烁光标
    function slotView:blinkCursor(callback)
        playEffect("sound_hint.mp3")
        return cursorSprite:runAction(cc.Sequence:create(
            cc.Blink:create(0.7, 5),
            cc.CallFunc:create(function()
                local _ = callback and callback(slotView)
            end)))
    end

    -- 在给定位置闪烁光标(十连抽使用)
    function slotView:blinkTheseCursors(cursors, callback)
        for _, i in ipairs(cursors) do
            local pos = slot:get_cur_pos(cursors[i])
            if pos then
                cursorSprite:setVisible(false)
                -- 光标
                local cs = cc.Sprite:create("c_34.png")
                cs:setPosition(pos)
                slotView:addChild(cs, 1)

                -- 闪烁光标
                local actions = {cc.Blink:create(0.7, 5)}

                if _ == #cursors then
                    -- 最后一个播放音效
                    playEffect("sound_hint.mp3")
                    -- 添加callback
                    table.insert(actions, cc.CallFunc:create(function()
                        cursorSprite:setVisible(true)
                        local _ = callback and callback(slotView)
                    end))
                end

                -- 销毁自身
                table.insert(actions, cc.CallFunc:create(function()
                    cs:removeFromParent(true)
                end))

                cs:runAction(cc.Sequence:create(unpack(actions)))
            end
        end
    end

    --[[-- * * * * * * * * * * * * * * * * * * * * * * * --]]--

    local motionModel = require("TimedActivity.MovingModel").new{}
    local math_floor = math.floor
    local stop_at_cursor = 0
    local check_cursor = 0
    local stopped_callback = nil

    local function onUpdate(delta)
        motionModel:time_passed(delta)
        local moved_distance = motionModel:get_distance()
        if moved_distance >= 1 then
            --[[
                根据移动距离(moved_distance, 通常为1.xxxx)移动光标
            --]]
            local cursor = slot:get_cursor()
            local move = math_floor(moved_distance)
            local new_cursor = ((move + cursor - 1) % total) + 1
            playEffect("sound_nuji_ok.mp3")
            slotView:setCursor(new_cursor)

            -- 剩余距离
            reset_distance = moved_distance - move

            -- 设置
            motionModel:set_distance(reset_distance)
        end

        --[[
            见下方@speed_to_zero
        --]]
        if check_cursor ~= 0 then
            if moved_distance < 1 then
                playEffect("sound_nuji_ok.mp3")
            end
            slotView:setCursor(check_cursor)
            check_cursor = 0
            if stopped_callback then
                stopped_callback()
                stopped_callback = nil
            end
        end

        if stop_at_cursor ~= 0 then
            local _stop_at = stop_at_cursor
            stop_at_cursor = 0

            local function speed_to_zero()
                local cursor = slot:get_cursor()
                local _s = motionModel:get_distance()
                --[[
                    如果speed_to_zero在callback中回调,此时motionModel:time_passed(delta)还未返回
                    onUpdate中还未计算光标移动,所以考虑这段距离
                ]]
                local will_move = math_floor(_s)
                local new_cursor = ((will_move + cursor - 1) % total) + 1
                local S = slot:get_distance({start = new_cursor, stop = _stop_at})

                -- 如果速度较快,增大距离
                if S / motionModel:get_speed() < 1.5 then
                    S = S + total
                end

                -- 计算减速速
                local a = motionModel:try_stop_at(S - (_s - will_move), 0)
                print("减速阶段2")
                print(string.format("cursor:%s S:%s get_distance:%s", new_cursor, S - (_s - will_move), motionModel:get_distance()))
                motionModel:ajust_speed(0, a, function()
                    --[[
                        这里可能最后一步未还未移动
                        所以放到onUpdate里去检查
                    --]]
                    check_cursor = _stop_at
                    print("speed zero.")
                end)
            end

            -- 速度较快时进行阶段1减速
            if motionModel:get_speed() > 10 then
                -- 花2.1秒减速50%
                local a = (-0.50 * motionModel:get_speed()) / (2.1)
                print("减速阶段1")
                motionModel:ajust_speed(0.5 * motionModel:get_speed(), a, speed_to_zero)
            else
                speed_to_zero()
            end
        end -- End of 'if stop_at_cursor ~= 0'
    end -- End of 'function onUpdate'

    -- 开始滚动光标
    function slotView:start(callback)
        local vMax = 17.0 + (math.random(0, 400) / 100) -- 最大速度
        local a1   = 2.0 + (math.random(0, 100) / 100)  -- 区间1慢速度
        local a2   = 7.50 + (math.random(0, 200) / 100) -- 区间2快速度

        cursorSprite:scheduleUpdateWithPriorityLua(onUpdate, 1)
        print("加速阶段1")
        motionModel:ajust_speed(a1 / a2 * vMax, a1, function()
            print("加速阶段2")
            motionModel:ajust_speed(vMax, a2, callback)
        end)
    end

    -- 将光标减速停止在cursor位置
    function slotView:stop_at(cursor, callback)
        stop_at_cursor = cursor
        stopped_callback = function()
            stop_at_cursor = 0
            cursorSprite:unscheduleUpdate()
            cursorSprite:runAction(cc.Sequence:create(
                cc.DelayTime:create(0.5),
                cc.CallFunc:create(function()
                    slotView:blinkCursor(callback)
                end))
            )
        end
    end

    -- 立即停止滚动
    function slotView:shutdown()
        cursorSprite:unscheduleUpdate()
        motionModel:set_distance(0)
        motionModel:set_speed(0)
    end


    --[[-- * * * * * * * * * * * * * * ** * * * * * * * --]]--
    local function calc_S(V1, V2, a)
        return (V2*V2 - V1*V1) / (2*a)
    end

    local function calc_T(S, V0, a)   -- 距离,初速度,加速度
        --[[
            Vt*Vt - V0*V0 = 2*a*s
            Vt = V0 + a*T
         => T = ( sqrt(2as - V0*V0) - V0 ) / a
        --]]
        return (math.sqrt(2*a*S + (V0 * V0)) - V0) / a
    end

    -- 光标加速滚动、然后减速停止在idx位置,停止后调用callback
    function slotView:processToCusor(idx, callback)
        --[[
        v |    __________vMax
          |   /|        |\
          |  / |        | \
          | /| |        | |\
          |/ | |        | | \
        0 +------------------>
                            time
        --]]
        local vMax = 22.0 + (math.random(0, 300) / 100)  -- 最大速度
        local a1   = 1.50 + (math.random(0, 100) / 100)  -- 区间1(慢加速)
        local a2   = 7.50 + (math.random(0, 200) / 100)  -- 区间2(快加速)
        local a3   = 0
        local a4   = -7.0 - (math.random(0, 200) / 100) -- 区间4(快减速)
        local a5   = -0.5 - (math.random(0, 300) / 100) -- 区间5(慢减速)

        local speed1 = 0.3 * vMax -- 区间1、2速度交界
        local speed2 = 0.2 * vMax -- 区间4、5速度交界

        -- 各区间运动距离
        local S1 = math.floor(calc_S(0, speed1, a1))
        local S2 = math.floor(calc_S(speed1, vMax, a2))
        local S4 = math.floor(calc_S(vMax, speed2, a4))
        local S5 = math.floor(calc_S(speed2, 0, a5))
        local S3 = total * math.random(2, 4) - ((S1 + S2 + S4 + S5) % total) + slot:get_distance({stop = idx})

        local deltaTime = {}
        local distance1 = S1
        local distance2 = distance1 + S2
        local distance3 = distance2 + S3
        local distance4 = distance3 + S4
        local distance5 = distance4 + S5

        -- 计算区间内运动每个节点所花时间
        for i = 1, distance5 do
            local delta_t
            if i <= distance1 then
                delta_t = calc_T(i, 0, a1)
            elseif i<= distance2 then
                local distance = (i - distance1)
                delta_t = deltaTime[distance1] + calc_T(distance, speed1, a2)
            elseif i <= distance3 then
                local distance = (i - distance2)
                delta_t = deltaTime[distance2] + (distance / vMax)
            elseif i <=  distance4 then
                local distance = (i - distance3)
                delta_t = deltaTime[distance3] + calc_T(distance, vMax, a4)
            else
                local distance = (i - distance4)
                delta_t = deltaTime[distance4] + calc_T(distance, speed2, a5)
            end
            print(i, delta_t - (deltaTime[i - 1] or 0))
            table.insert(deltaTime, delta_t)
        end

        print(string.format("%s  %s  %s  %s  %s", distance1, distance2, distance3, distance4, distance5))
        print(string.format("total=%s  mod=%s  #%s ", distance5, distance5 % 16, #deltaTime))
        slotView:do_processToCusor(deltaTime, distance5, callback)
    end

    function slotView:do_processToCusor(deltaTime, totalMove, callback)
        local time_pass = 0
        local idx = 1
        local cursor = slot:get_cursor()
        cursorSprite:scheduleUpdateWithPriorityLua(function(delta)
            time_pass = time_pass + delta
            if time_pass < deltaTime[idx] then
                return
            else
                for i = idx, totalMove do
                    if time_pass >= deltaTime[i] then
                        if (not deltaTime[i + 1]) -- 最后一步
                            or time_pass <= deltaTime[i + 1]then
                            slotView:setCursor(((i + cursor - 1) % total) + 1)
                        end

                        idx = i + 1
                        if idx > totalMove then
                            cursorSprite:unscheduleUpdate()
                            cursorSprite:runAction(cc.Sequence:create(
                                cc.DelayTime:create(0.5),
                                cc.CallFunc:create(function()
                                    slotView:blinkCursor(callback)
                                end)))
                        end
                    end
                end
            end
        end, 0)
    end

    return slotView
end

-- 创建排名列表
function TimedSlotLayer:createRankList(viewSize)
    local node = cc.Node:create()
    node:setContentSize(viewSize)

    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(viewSize)
    list:setAnchorPoint(cc.p(0.5, 0.5))
    list:setPosition(viewSize.width / 2, viewSize.height / 2 )
    list:setItemsMargin(5)
    node:addChild(list)

    local emptyTip =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("暂无信息"),
        fontSize    = 50,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    emptyTip:setAnchorPoint(cc.p(0.5, 0.5))
    emptyTip:setPosition(viewSize.width / 2, viewSize.height / 2 )
    emptyTip:setScale(0.5)
    node:addChild(emptyTip)
    -- emptyTip:setVisible(false)

    -- config:返钻配置(LuckdrawRankreturnConfig)
    local RankreturnConfig = {}
    function node.setRankRetrunConfig(node, config)
        -- 测试数据
        RankreturnConfig = {}
        -- 按排名索引配置
        table.foreach(config, function(_, v)
            RankreturnConfig[v.Rank] = AnalysisStrResList(v.ReturnResource)
        end)
    end

    -- info:排名信息(RankList)
    --
    function node.refreshInfo(node, info)
        list:removeAllChildren(true)

        if not info or #info == 0 then
            emptyTip:setVisible(true)
            return
        end
        emptyTip:setVisible(false)

        -- 排序
        table.sort(info, function(a, b)
            return a.Rank < b.Rank
        end)

        list:removeAllChildren(true)
        for i, v in ipairs(info) do
            -- 是否有奖励
            if RankreturnConfig[v.Rank] then
                local item = ccui.Widget:create()
                item:setContentSize(cc.size(viewSize.width, 30))

                local labels = {
                    { -- 排名
                        text       = tostring(v.Rank) .. ".",
                        x          = 1,
                        y          = 30,
                        color      = ColorList.ccGold,
                        needOutLine = true,
                        anchor     = cc.p(0, 1),
                    },
                    { -- 名字
                        text       = v.Name,
                        x          = 25,
                        y          = 30,
                        color      = ColorList.ccWhite,
                        needOutLine = true,
                        anchor     = cc.p(0, 1),
                    },
                    { -- 积分
                        text       = tostring(v.Integral),
                        x          = 160,
                        y          = 30,
                        color      = ColorList.ccWhite,
                        needOutLine = true,
                        anchor     = cc.p(0, 1),
                    }
                }

                --local tempConfig = RankreturnConfig[v.Rank]
                --if next(tempConfig) then
                --    table.insert(labels,{
                --        text       = string.format("奖励   %s:%s%d",GetResourceName(tempConfig[1].resourcetypeSub,tempConfig[1].modelId),
                --            ColorList.green,tempConfig[1].count),
                --        x          = viewSize.width * 0.5,
                --        y          = 0,
                --        color      = ColorList.ccWhite,
                --        needOutLine = true,
                --        anchor     = cc.p(0.5, 0),
                --    })
                --end

                for _, v in ipairs(labels) do
                    v.size = 20
                    local label = ui.newLabel(v)
                    if v.anchor then
                        label:setAnchorPoint(v.anchor)
                    end
                    item:addChild(label)
                end

                list:pushBackCustomItem(item)
            end
        end
    end

    node:refreshInfo()
    return node
end

-- 创建我的排名信息
function TimedSlotLayer:createMyRankInfoView(viewSize)
    local node = cc.Node:create()
    node:setContentSize(cc.size(viewSize.width, 30))

    --[[
        Integral:玩家当前累计积分
        RechargeNum:玩家当前累计充值数量
        OrdinaryPlusRatio:当前普通加倍系数
        SeniorPlusRatio:当前高级加倍系数
        Rank:自己排名
        Ratio:自己返回钻石比例
    --]]
    function node:setRankInfo(info)
        node:removeAllChildren(true)

        

        local labels = {
            { -- 排名
                text        = ( (info.Rank > 0) and tostring(info.Rank) .. "." )or "",
                x           = 2,
                y           = 30,
                color       = ColorList.ccGold,
                needOutLine = true,
                font        = _FONT_PANGWA,
                anchor      = cc.p(0, 1),
            },
            {-- 积分
                text        = TR("我的积分:") .. tostring(info.Integral),
                x           = 30,
                y           = 30,
                font        = _FONT_PANGWA,
                color       = ColorList.ccGold,
                needOutLine = true,
                anchor      = cc.p(0, 1),
            }
        }

        --local tempReward = AnalysisStrResList(info.ReturnResource)
        --if next(tempReward) then
        --    table.insert(labels,{
        --        text        = string.format("奖励   %s:%s%d",GetResourceName(tempReward[1].resourcetypeSub,tempReward[1].modelId),
        --                    ColorList.green,tempReward[1].count),
        --        x           = viewSize.width * 0.5,
        --        y           = 0,
        --        font        = _FONT_PANGWA,
        --        color       = ColorList.ccWhite,
        --        needOutLine = true,
        --        anchor      = cc.p(0.5, 0),
        --    })
        --end

        for _, v in ipairs(labels) do
            v.size = 20
            local label = ui.newLabel(v)
            if v.anchor then
                label:setAnchorPoint(v.anchor)
            end
            node:addChild(label)
        end
    end

    return node
end

-- 使用网络数据刷新界面
function TimedSlotLayer:refreshAllInfo(content)
    local cache = CacheData:get("TimedSlotLayer.GetInfo")

    if not cache then
        cache = {}
    end

    -- 刷新奖券数量
    if self.mTicketCountNode then
        self.mTicketCountNode:loadValue()
    end

    -- EndDate:获得结束时间
    if content["EndDate"] then
        cache["EndDate"] = content["EndDate"]

        local serverTime = NetworkResData:getCurrentTime()

        -- 保存结束时间
        tickCache:setTick("TimedSlotLayer.EndDate", tonumber(content["EndDate"]) - serverTime)
    end

    --[[
        LuckdrawConfig:限时活动宝库抽奖配置
        {
            ExchangeQuota:兑换额度
            ExchangeResource:兑换获得资源
            OrdinaryUseResource:普通单次抽奖消耗
            SeniorUseResource:高级单次抽奖消耗
        }
    --]]
    if content["LuckdrawConfig"] then
        cache["LuckdrawConfig"] = content["LuckdrawConfig"]

        self.mTabCtrl:setConfig(content["LuckdrawConfig"])
    end

    --[[
        LuckdrawRankreturnConfig:限时活动宝库排名返钻配置
        [
            {
                Rank:排名
                Ratio:返回钻石比例
            }
        ]
    --]]
    if content["LuckdrawRankreturnConfig"] then
        cache["LuckdrawRankreturnConfig"] = content["LuckdrawRankreturnConfig"]

        self.mRankListView:setRankRetrunConfig(content["LuckdrawRankreturnConfig"])
    end

    --[[
        RankList:玩家宝库抽奖信息
        [
            {
                Name:玩家名称
                Integral:积分
                Rank:排名
            }
        ]
    --]]
    if content["RankList"] then
        cache["RankList"] = content["RankList"]

        self.mRankListView:refreshInfo(content["RankList"])
    end

    --[[
        LuckdrawRewardConfig:限时活动宝库抽奖奖励配置
        [
            {
                Type:宝库类型(1普通宝库,2高级宝库)
                OrderId:奖励序列
                IsDouble:是否是加倍产出
                Ratio:加倍系数
                OutResource:产出资源
            }
        ]
    --]]
    if content["LuckdrawRewardConfig"] then
        cache["LuckdrawRewardConfig"] = content["LuckdrawRewardConfig"]

        local normalRewards = {}
        local prettyRewards = {}
        for _, v in ipairs(content["LuckdrawRewardConfig"]) do
            if v.Type == SlotType.eNormal then
                normalRewards[v.OrderId] = v
            else
                prettyRewards[v.OrderId] = v
            end
        end
        self.mTabCtrl.mNormalSlotView:setRewards(normalRewards)
        self.mTabCtrl.mPrettySlotView:setRewards(prettyRewards)
    end

    --[[
        TimedLuckdrawInfo:玩家宝库抽奖信息
        {
            Integral:玩家当前累计积分
            RechargeNum:玩家当前累计充值数量
            OrdinaryPlusRatio:当前普通加倍系数
            SeniorPlusRatio:当前高级加倍系数
            Rank:自己排名
            Ratio:自己返回钻石比例
        }
        LuckdrawConfig:限时活动宝库抽奖配置
        {
            ExchangeQuota:兑换额度
            ExchangeResource:兑换获得资源
            OrdinaryUseResource:普通单次抽奖消耗
            SeniorUseResource:高级单次抽奖消耗
        }
    --]]
    if content["TimedLuckdrawInfo"] then
        cache["TimedLuckdrawInfo"] = content["TimedLuckdrawInfo"]

        self.mMyRankInfoView:setRankInfo(content["TimedLuckdrawInfo"])
        if content["LuckdrawConfig"] then
            cache["LuckdrawConfig"] = content["LuckdrawConfig"]

            local outResource = AnalysisStrResList(content["LuckdrawConfig"]["ExchangeResource"])[1]

            local icon = Ctrl.getItemImage({
                type = outResource.resourcetypeSub,
                id   = outResource.modelId,
                size = "icon",
            })

            local price = content["LuckdrawConfig"]["ExchangeQuota"]
            local priceLabel = (tonumber(price) == 6) and "20k (6đ)" or tostring(price)
            self.mTipsTimeLabel:setString(string.format("Nạp %s%s%s nhận {%s}%sx%s  %sĐã nạp %s%s/%s",
                ColorList.green, priceLabel, ColorList.gold,   -- 抽奖卷单价
                icon or "xshd_36.png", ColorList.green, outResource.count,     -- 获得抽奖卷多少个
                ColorList.gold, ColorList.green, content["TimedLuckdrawInfo"]["RechargeNum"], price)) -- 充值进度
            self.mTipsTimeLabel:setAnchorPoint(cc.p(0, 0.5))

            -- 根据配置创建奖券数量显示
            if not self.mTicketCountNode then
                -- 拥有抽奖券数量
                self.mTicketCountNode = Ctrl.newCountNode{
                    type   = outResource.resourcetypeSub,
                    id     = outResource.modelId,
                    font   = _FONT_PANGWA,
                    outline= true,
                    player = true,
                }
                self.mTicketCountNode:setPosition(cc.p(360, 410))
                self.mTicketCountNode:setAnchorPoint(cc.p(0, 0.5))
                self.mTabCtrl:addChild(self.mTicketCountNode)
            else
                self.mTicketCountNode:loadValue()
            end
        end

        -- 刷新翻倍数量
        self.mTabCtrl:setInfo(content["TimedLuckdrawInfo"])
    end

    -- 刷新金币、钻石数量
    self.mParams.updateHandler()
    -- 刷新小红点
    self.mParams.bubbleHandler()

    CacheData:set("TimedSlotLayer.GetInfo", cache)
end

function TimedSlotLayer:onTimer()
    local tick = tickCache:getTick("TimedSlotLayer.EndDate")
    if tick ~= -1 and self.mEndTimeLabel then
        if tick > 0 then
            self.mEndTimeLabel:setString(formatTime(tick))
        elseif tick == 0 then
            self.mEndTimeLabel:setString(TR("已结束"))
        end
    end
end

--[[--   网络   --]]--
-- 请求活动信息
function TimedSlotLayer:requestInfo()
    self.mParams.parent:newRequest({
        module   = "TimedLuckdrawInfo",
        method   = "GetInfo",
        callback = self.responseInfo,
        context  = self,
    })
end

function TimedSlotLayer:responseInfo(ok, content)
    if not ok then return end

    self:refreshAllInfo(content)
end

-- 检查ret.Value是否有BaseGetGameResourceList且是否有奖励
function TimedSlotLayer:tryShowRewards(retValue)
    -- 是否有奖励
    local hasRwards = false
    for _, v in pairs(retValue.BaseGetGameResourceList or {}) do
        if table.nums(v) > 0 then
            hasRwards = true
            break
        end
    end

    -- 展示奖励
    if hasRwards then
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage         = "c_43.png",
            closeBtnImage   = "c_15.png",
            title           = TR("奖励"),
            middleBtnTitle  = TR("确定"),
        })
        self.mParams.parent:addChild(messageBoxLayer)

        messageBoxLayer:showGetGameResoureList(retValue.BaseGetGameResourceList)
    end
end

-- 请求抽奖
function TimedSlotLayer:requestDraw(type, count)
    local tick = tickCache:getTick("TimedSlotLayer.EndDate")
    if tick == 0 then
        ui.showFlashView{parent = self.mParams.parent, text = TR("活动已结束")}
        return
    end

    if count > 1 then
        return self:requestDrawTen(type, count)
    end

    -- 是否达到最大滚动速度
    local speed_ok = false
    local function _speed_ok()
        speed_ok = true
    end

    local slotView
    if type == SlotType.eNormal then
        slotView = self.mTabCtrl.mNormalSlotView
    else
        slotView = self.mTabCtrl.mPrettySlotView
    end

    -- 屏蔽点击
    Ctrl.blockTouch(true)
    -- 开始滚动
    slotView:start(_speed_ok)

    HttpRequest("TimedLuckdrawInfo", "Luckdraw", {type, count}, function(ret)
        if ret and ret.Status == 0 then
            local function refreshAndShowRewards()
                if ret.Value then
                    -- 显示奖励
                    self:tryShowRewards(ret.Value)
                    -- 刷新信息
                    self:refreshAllInfo(ret.Value)
                end
            end

            -- 尝试停止滚动
            local function stop_slotview()
                if speed_ok == false then
                    -- 速度未达到最多,等待
                    self:runAction(cc.Sequence:create(
                        cc.DelayTime:create(0.2),
                        cc.CallFunc:create(function()
                                stop_slotview()
                            end)
                        ))
                elseif ret.Value and ret.Value["OrderId"] then
                    slotView:stop_at(tonumber(ret.Value["OrderId"][1]), function()
                        Ctrl.blockTouch(false)
                        refreshAndShowRewards()
                    end)
                else
                    Ctrl.blockTouch(false)
                    refreshAndShowRewards()
                    ui.showFlashView{parent = self, text = TR("获取奖励失败")}
                    slotView:shutdown()
                end
            end
            -- 尝试停止滚动
            stop_slotview()
        else
            Ctrl.blockTouch(false)
            slotView:shutdown()
        end
    end)
end

-- 十连抽
function TimedSlotLayer:requestDrawTen(type, count)
    local function response(ok, content)
        if not ok then return end

        -- 屏蔽点击
        Ctrl.blockTouch(true)

        local function refreshAndShowRewards()
            if content then
                -- 显示奖励
                self:tryShowRewards(content)
                -- 刷新信息
                self:refreshAllInfo(content)
            end
        end

        -- 数据正确、返回光标,闪烁后显示奖励
        if content and content["OrderId"] then
            local slotView
            if type == SlotType.eNormal then
                slotView = self.mTabCtrl.mNormalSlotView
            else
                slotView = self.mTabCtrl.mPrettySlotView
            end

            slotView:blinkTheseCursors(content["OrderId"], function()
                -- 恢复点击
                Ctrl.blockTouch(false)
                -- 显示奖励并刷新信息
                refreshAndShowRewards()
            end)
        else
            -- 恢复点击
            Ctrl.blockTouch(false)
            -- 没有返回光标,尝试直接显示奖励
            refreshAndShowRewards()
        end
    end

    self.mParams.parent:newRequest({
        module   = "TimedLuckdrawInfo",
        method   = "Luckdraw",
        data     = {type, count},
        callback = response,
        -- context  = nil,
    })
end

return TimedSlotLayer
