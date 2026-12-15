--[[
-- 文件名：TimedActivityScene.lua
-- 描述：限时活动主页面
-- 创建人：zhangwei
-- 创建时间：2014.09.16
--]]

local Ctrl = require("Common.Ctrl")


local TimedActivityScene = class("TimedActivityScene", function(params)
    return Ctrl.newFrame({
        name       = "TimedActivityScene",
        background = "xshd_37.jpg",
        attrs      = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    })
end)

local TimedActivityList = {
    [ModuleSub.eTimedChargeSingle] = {
        id= ModuleSub.eTimedChargeSingle,
        name= TR("单笔充值"), module= "TimedChargeSingle", image= "xshd_39.png", title= "xshd_15.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedChargeTotal] = {
        id= ModuleSub.eTimedChargeTotal,
        name= TR("累积充值"), module= "TimedChargeTotal", image= "xshd_39.png", title= "xshd_14.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedUseTotal] = {
        id= ModuleSub.eTimedUseTotal,
        name= TR("累积消费"), module= "TimedUseTotal", image= "xshd_40.png", title= "xshd_10.png", background= "xshd_37.jpg",
    },
    --[ModuleSub.eTimedRecruit] = {
    --    id= ModuleSub.eTimedRecruit,
    --    name= TR("限时招摹"), module= "TimedRecruitLayer", image= nil, title= "xshd_12.png", background= "xshd_104.jpg",
    --},
    [ModuleSub.eTimedMoneyTree] = {
        id   = ModuleSub.eTimedMoneyTree,
        name = TR("摇钱树"),module = "TimedMoneyTreeLayer",image = "xshd_41.png",title = "",background = "xshd_111.jpg",
    },
    [ModuleSub.eTimedExchange] = {
        id= ModuleSub.eTimedExchange,
        name= TR("限时兑换"), module= "TimedExchange", image= "xshd_42.png", title= "xshd_11.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eChargeDays] = {
        id= ModuleSub.eChargeDays,
        name= TR("天数累计"), module= "TimedAccumDays", image= "xshd_39.png", title= "xshd_13.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimeDoubleDiamond] = {
        id= ModuleSub.eTimeDoubleDiamond,
        name= TR("充值翻倍"), module= "TimedDoubleDiamond", image= "xshd_39.png", title= "xshd_16.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedLuckDraw] = {
        id= ModuleSub.eTimedLuckDraw,
        name = TR("宝库抽奖"), module= "TimedSlotLayer", image = "xshd_43.png", title= "", background= "xshd_28.jpg",
    }, 
    [ModuleSub.eTimedMountExchange] = {
        id   = ModuleSub.eTimedMountExchange,
        name = TR("限时飞行精灵"), module= "TimedMountExchangeLayer", image = "xshd_42.png", title= "", background= "xshd_37.jpg",
    },
    --[[[ModuleSub.eTimedWelfareMaxJJC] = {
        id= ModuleSub.eTimedWelfareMaxJJC,
        name = TR("福利多多-竞技场"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_22.png", background= "xshd_37.jpg",
    },
    ]]
    --[[[ModuleSub.eTimedWelfareMaxDWDH] = {
        id= ModuleSub.eTimedWelfareMaxDWDH,
        name = TR("福利多多-斗武大会"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_22.png", background= "xshd_37.jpg",
    },
    ]]
    --[[[ModuleSub.eTimedWelfareMaxYCJK] = {
        id= ModuleSub.eTimedWelfareMaxYCJK,
        name = TR("福利多多-勇闯金库"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_22.png", background= "xshd_37.jpg",
    },
    ]]
    [ModuleSub.eTimedWelfareMaxEquip] = {
        id= ModuleSub.eTimedWelfareMaxEquip,
        name = TR("福利多多-装备召唤打折"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_21.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedWelfareMaxHero] = {
        id= ModuleSub.eTimedWelfareMaxHero,
        name = TR("福利多多-主将召唤打折"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_21.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedWelfareEquipCompareCrid] = {
        id= ModuleSub.eTimedWelfareEquipCompareCrid,
        name = TR("福利多多-装备合成暴击"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_19.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedWelfareEquipCallCrid] = {
        id= ModuleSub.eTimedWelfareEquipCallCrid,
        name = TR("福利多多-装备召唤暴击"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_19.png", background= "xshd_37.jpg",
    },
    --[[
    [ModuleSub.eTimedWelfareMaxBDD] = {
        id= ModuleSub.eTimedWelfareMaxBDD,
        name = TR("福利多多-血战妖域战功翻倍"), module= "TimedWelfare", image = "xshd_42.png", title= "xshd_19.png", background= "xshd_37.jpg",
    },
    ]]
    [ModuleSub.eTimedWishingTree] = {
        id= ModuleSub.eTimedWishingTree,
        name = TR("许愿树"), module= "TimedPrayTree", image = "xshd_41.png", title= "xshd_24.png", background= "xshd_37.jpg",
    },
    [ModuleSub.eTimedMagic] = {
        id = ModuleSub.eTimedMagic,
        name = TR("限时神兵"), module= "TimedRecruitEquipLayer", image = "xshd_38.png", title= "xshd_30.png", background= "xshd_28.jpg",
    },
    [ModuleSub.eTimedSmashingEggs] = {
        id = ModuleSub.eTimedSmashingEggs,
        name = TR("砸金蛋"), module= "TimedSmashEggLayer", image = "xshd_38.png", title= "xshd_30.png", background= "xshd_28.jpg",
    },
    [ModuleSub.eRechargeRanking] = {
        id         = ModuleSub.eRechargeRanking,
        name       = TR("充值排行"),
        module     = "ChargeRankLayer",
        image      = "xshd_38.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
    [ModuleSub.eConsumptionRanking] = {
        id         = ModuleSub.eConsumptionRanking,
        name       = TR("消费排行"),
        module     = "ChargeRankLayer",
        image      = "xshd_38.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
    [ModuleSub.eTimedDaylogin] = {
        id         = ModuleSub.eTimedDaylogin,
        name       = TR("累计登录"),
        module     = "TimedAccumulatedLoginLayer",
        image      = "xshd_39.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
    [ModuleSub.eTimedPointsMall] = {
        id         = ModuleSub.eTimedPointsMall,
        name       = TR("积分商城"),
        module     = "TimedPointsMallLayer",
        image      = "xshd_39.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
    [ModuleSub.eActiveRanking] = {
        id         = ModuleSub.eActiveRanking,
        name       = TR("活跃排行榜"),
        module     = "TimedActivityRankLayer",
        image      = "xshd_39.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
    [ModuleSub.eTimedChargeGift] = {
        id         = ModuleSub.eTimedChargeGift,
        name       = TR("充值好礼"),
        module     = "TimedChargeGiftLayer",
        image      = "xshd_39.png",
        title      = "xshd_30.png",
        background = "xshd_37.jpg",
    },
}

local bgSize = Ctrl.getImageSize("gh_47.jpg")
-- 中心坐标
local middlePos = cc.p(bgSize.width / 2, bgSize.height / 2)
-- 视图范围大小
local containerSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
-- 视图左上角坐标
local leftTopPos = cc.p(middlePos.x - containerSize.width/2, middlePos.y + containerSize.height/2)
-- 视图右下角坐标
local rightBottomPos = cc.p(middlePos.x + containerSize.width/2, middlePos.y - containerSize.height/2)
-- 顶部标题大小
local titleBgSize = cc.size(containerSize.width, 60)
-- 左边按钮大小
local itemSize = cc.size(285, 121)
-- 左边listview大小
local listSize = cc.size(285, containerSize.height - titleBgSize.height - 30)

local savedActivityIndex = 1

--[[
-- @param params = {
-- moduleID , -- 默认选中项,优先级比index高
-- index= 1,
-- }
--]]
function TimedActivityScene:ctor(params)
    Ctrl.blockTouch(true)

    if not params then params = NULL end

    self._params = params
    self._dataset = nil
    self.data = {}

    local open, info = NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP)
    self.vipOpen = open

    -- 初始界面
    self:initUI()
end


function TimedActivityScene:onEnterTransitionFinish()
    -- "timer"
    self:setTimeEvent(true)

    if not self.mOnEnterTransitionFinished then
        -- 限时活动
        self:loadData()

        self.mOnEnterTransitionFinished = true
        Ctrl.blockTouch(false)
    else
        self:setIndex(savedActivityIndex)
    end
end

function TimedActivityScene:onExitTransitionStart()
    self:setTimeEvent(false)
end

function TimedActivityScene:onExit()
    local CacheData = require("Common.PlayerCacheData")

    CacheData:set("TimedPrayTree", nil)
    CacheData:set("TimedSlotLayer.GetInfo", nil)
end

function TimedActivityScene:initUI()
    local container = cc.Node:create()
    container:setContentSize(containerSize)
    container:setPosition(leftTopPos.x, rightBottomPos.y)
    self.mContainer = container
    self:getInnerContainer():addChild(container)

    local parent = container

    -- 顶部标题
    local titleBgFrame = ui.newSprite("xshd_35.png")
    local tmpSize= ui.getImageSize("xshd_35.png")
    titleBgFrame:setScaleX(titleBgSize.width / tmpSize.width)
    titleBgFrame:setScaleY(titleBgSize.height / tmpSize.height)
    titleBgFrame:setAnchorPoint(cc.p(0.5, 0.5))

    local titleBgPosY = leftTopPos.y - titleBgSize.height / 2 - 5
    titleBgFrame:setPosition(middlePos.x, titleBgPosY)
    self:getInnerContainer():addChild(titleBgFrame, 0)

    -- 标题文字
    local titleLabel = ui.newLabel{
        x     = containerSize.width * 0.45,
        y     = titleBgPosY,
        font  = _FONT_PANGWA,
        size  = 30,
        needOutLine = true,
        color = ColorList.ccGold,
    }
    self:getInnerContainer():addChild(titleLabel, 1)
    self.mTitleLabel = titleLabel

    -- 调整顶部数字位置
    for _, v in pairs(self.__bgLayer.mPlayerAttrNodes) do
        v.sprite:setPositionY(titleBgPosY)
    end


    local function tapHandler(listview, event, index)
        self:setIndex(index)
    end

    local function cellHandler(parent, index, model, nextcall)
        local parentSize = parent:getContentSize()

        local nodeSize = parentSize
        local container = Ctrl.newWidget()
        container:setContentSize(nodeSize)
        container:align(display.RIGHT_CENTER, parentSize.width, parentSize.height/2)
        parent:addChild(container)

        -- 背景
        local background = ui.newSprite("xshd_2.png")
        background:align(display.LEFT_BOTTOM, 0, 0)
        container:addChild(background, 0, 1024)

        -- 图标
        local  icon
        if model.image and model.image ~= "" then
            icon = cc.Sprite:create(model.image)
            icon:setPosition(45, nodeSize.height / 2)
            container:addChild(icon)
        end

        -- 标题
        local dimensions = cc.size(nodeSize.width - 10, 0)
        if icon then
            dimensions = cc.size(nodeSize.width - (45+icon:getContentSize().width/2) - 5, 0)
        end
        local titleLabel = ui.newLabel({
            text        = model.name,
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
            dimensions  = dimensions,
        })
        titleLabel:align(display.LEFT_CENTER, 30, 80)
        titleLabel:setAnchorPoint(cc.p(0, 0.5))
        if icon then
            titleLabel:setPosition(45 + icon:getContentSize().width / 2, nodeSize.height / 2)
        else
            titleLabel:setPosition(5, nodeSize.height / 2)
        end

        container:addChild(titleLabel)

        if nextcall then
            container:setSkewY(8)
            container:setScaleX(0.8)
            container:runAction(cc.Spawn:create({
                cc.SkewTo:create(0.2, 0, 0),
                cc.ScaleTo:create(0.2, 1, 1),
                cc.Sequence:create({
                    cc.DelayTime:create(0.1),
                    cc.CallFunc:create(nextcall),
                }),
            }))
        end

        if model.id then
            -- 添加按钮的小红点的逻辑
            do
                local function dealRedDotVisible(redDotSprite)
                    local redDotData = 0
                    redDotData = NetworkResData:getRedDotInfoById(model.id)
                    redDotSprite:setVisible(redDotData == 1)
                end
                local tempSprite = ui.createBubble({position = cc.p(nodeSize.width - 25, nodeSize.height - 16)})
                container:addChild(tempSprite)

                local eventNames = {EventsName.eNewTimedActivity, EventsName.eRedDotPrefix .. tostring(model.id)}
                Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
                dealRedDotVisible(tempSprite)
            end

            -- 添加按钮的"New"标识的逻辑
            do
                local function dealNewVisible(newSprite)
                    local redDotData = 0
                    redDotData = NetworkResData:getRedDotInfoById(model.id)

                    newSprite:setVisible(redDotData == 0 and NetworkResData:timedActivityIsNew(model.id))
                end
                local tempSprite = ui.createNewSprite({pos = cc.p(nodeSize.width - 25, nodeSize.height - 16)})
                container:addChild(tempSprite)
                Notification:registerAutoObserver(tempSprite, dealNewVisible, EventsName.eNewTimedActivity)
                dealNewVisible(tempSprite)
            end
        end

        if model.effect then
            ui.newEffect({
                parent = background,
                effectName = model.effect,
                scale = 0.92,
                loop = true,
                animation= "animation",
                position = cc.p(74, 62),
            })
        end
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        margin      = 4,
        itemSize    = itemSize,
        cellHandler = cellHandler,
        tapHandler  = tapHandler,
    })

    listview:align(display.LEFT_BOTTOM, 20, 0)
    parent:addChild(listview, 1)
    self._listview = listview
end


function TimedActivityScene:setIndex(index)
    local activity = self._dataset[index]
    if not activity then
        -- 点击的item没有变化,只接返回
        return
    end

    local isOpen, ret = NetworkResData:modulePlayerIsOpen(activity.id)
    if not isOpen then
        ui.showFlashView({text = ret.openMessage})
        return
    end

    if self._index == index then
        return
    end

    -- 移除旧的node
    if self._node then
        self._node:removeFromParent()
        self._node = nil
    end
    self:setHighlightedIndex(self._listview, index)

    self._index = index

    local bgNode = self:getInnerContainer()
    bgNode:setTexture(cc.TextureCache:getInstance():addImage(activity.background))
    bgNode:setContentSize(bgSize)

    -- 设置标题
    self.mTitleLabel:setString(activity.name)

    local node = require(string.format("TimedActivity.%s", activity.module)).new(activity)
    node:align(display.LEFT_BOTTOM, 10 + listSize.width + 10, 0)
    self.mContainer:addChild(node)

    self._node = node

    -- 保存当前选中项
    savedActivityIndex = index

    NetworkResData:deleteNewActivity(activity.id)
end

-- 添加溜边提示效果
function TimedActivityScene:newLiubian()
    local node = cc.Node:create()

    local scentiSprite = cc.Sprite:create("ui_tishikuang_suduxian_mask.png")
    scentiSprite:setPosition(0, 0)

    local heightDv2 = 105 / 2 - 28

    local sprite1 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite1:setAnchorPoint(cc.p(0.5, 0))
    sprite1:setPosition(0, heightDv2)
    node:addChild(sprite1)

    local sprite3 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite3:setAnchorPoint(cc.p(0.5, 0))
    sprite3:setRotation(180)
    sprite3:setPosition(0, -heightDv2)
    node:addChild(sprite3)

    return node
end


function TimedActivityScene:setHighlightedIndex(listview, index)
    local function changeState(listview, index, selected)
        local cell = listview:getItem(index-1)
        local node = cell:getChildren()[1]
        local selectedSprite = node:getChildByTag(1024)

        if selected then
            selectedSprite:setTexture("xshd_1.png")
        else
            selectedSprite:setTexture("xshd_2.png")
        end
    end

    local cursor = listview._cursor
    if cursor then changeState(listview, cursor, false) end
    changeState(listview, index, true)
    listview._cursor = index
end


function TimedActivityScene:onTimer(delta)
    if self._node and self._node.onTimer then
        self._node:onTimer(delta)
    end
end


function TimedActivityScene:loadData()
    local dataset = {}

    -- 右边部分大小
    local size = cc.size(containerSize.width - listSize.width - self._listview:getPositionX() - 5,
                         listSize.height)

    -- 玩家数据
    local player = NetworkResData:getPlayerInfo()

    local function updateHandler()
        self:loadPlayerAttrs()
    end

    local function bubbleHandler()
        local index = self._index
        local activity = self._dataset[index]
    end

    local function rechargeHandler()
        game.replaceScene(require("Store.RechargeScene").new(function()
            game.replaceScene(require("TimedActivity.TimedActivityScene").new({
                index= savedActivityIndex,
            }), "CCtransitionCrossFade", 0.3)
        end), "CCtransitionCrossFade", 0.3)
    end

    -- 获取活动信息
    local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
    
    local idx = 1
    for moduleID, v in pairs(TimedActivityList) do
        if activityInfo[moduleID] then
            for i, info in ipairs(activityInfo[moduleID]) do
                local activity = copyTable(v)

                if moduleID == ModuleSub.eTimedRecruit then
                    if info.ExtraInfo and info.ExtraInfo.ActivityEnumId then
                        require("Config.GoodsModel")
                        local config = TimedRecruitModel and TimedRecruitModel.items and TimedRecruitModel.items[info.ExtraInfo.ActivityEnumId]
                        if config then
                            local model = GoodsModel and GoodsModel.items and GoodsModel.items[config.goldHeroModelID]
                            if model then
                                activity.image = string.format("dj_%s.png", model.pic)
                            end
                        end
                    end
                end

                activity.id        = moduleID
                activity.enumId    = info.ActivityId
                activity.name      = info.Name
                activity.extraInfo = info.ExtraInfo
                activity.endDate   = info.EndDate
                activity.order     = tonumber(info.Xssx) or idx

                activity.size            = size
                activity.parent          = self
                activity.player          = player
                activity.updateHandler   = updateHandler
                activity.bubbleHandler   = bubbleHandler
                activity.rechargeHandler = rechargeHandler
                activity.index           = idx
                idx = idx + 1

                table.insert(dataset, activity)
            end
        end
    end

    table.sort(dataset, function(a, b)
        return (tonumber(a.order) or 999) < (tonumber(b.order) or 999)
    end)

    self._dataset = dataset
    self._listview:reloadData(dataset)

    function self:setSelectedModuel(moduleID)
        for i, v in ipairs(dataset) do
            if moduleID == v.id then
                return self:setIndex(i)
            end
        end
    end

    if self._params.moduleID then
        self:setSelectedModuel(self._params.moduleID)
    else
        self:setIndex(self._params.index or 1)   -- 多setIndex一次可将左边选中按钮放在中间
    end
end


function TimedActivityScene:newRequest(config)
    LoadingWait:begin(self)
    HttpRequest(config.module, config.method, config.data, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if config.context and tolua.isnull(config.context) then return end
        local args = {}
        if config.context then table.insert(args, config.context) end

        if retVal then
            if retVal.Status == 0 then
                table.insert(args, true)
                table.insert(args, retVal.Value)
            else
                table.insert(args, false)
                table.insert(args, retVal.Status)
            end

            config.callback(unpack(args))
        else
            print("[error] no response")
        end
    end)
end


return TimedActivityScene
