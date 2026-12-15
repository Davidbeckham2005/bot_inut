--[[
-- 文件名：ExtraActivityLayer.lua
-- 描述：精彩活动主页面
-- 创建人：zhangwei
-- 创建时间：2014.09.16
--]]

local Ctrl = require("Common.Ctrl")


local ExtraActivityScene = class("ExtraActivityScene", function(params)
    return Ctrl.newFrame({
        name= "ExtraActivityScene",
        title= TR("精彩活动"),
        attrs= {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    })
end)


local ExtraActivityList = {
    [ModuleSub.eExtraActivityDinner] = {
        id= ModuleSub.eExtraActivityDinner,
        name= TR("体力便当"), module= "DinnerLayer", image= "jchd_31.png", background= "jchd_18.jpg",
    },
    [ModuleSub.eLuckySymbol] = {
        id = ModuleSub.eLuckySymbol,
        name = TR("招财猫"), module= "LuckyCatLayer", image= "jchd_49.png", background= "zc_1.jpg",
    },
    [ModuleSub.eExtraActivityVIPWelfare] = {
        id= ModuleSub.eExtraActivityVIPWelfare,
        name= TR("会员福利"), module= "VipWelfareLayer", image= "jchd_29.png", background= "jchd_8.jpg",
    },
    [ModuleSub.eExtraActivityGrowPlan] = {
        id= ModuleSub.eExtraActivityGrowPlan,
        name= TR("成长计划"), module= "LevelPlanLayer", image= "jchd_28.png", background= "jchd_24.jpg",
    },
    [ModuleSub.eExtraActivityDailyShare] = {
        id= ModuleSub.eExtraActivityDailyShare,
        name= TR("每日分享"), module= "DailyShareLayer", image= "jchd_25.png", background= "jchd_17.jpg",
    },
    [ModuleSub.eExtraActivityCDK] = {
        id = ModuleSub.eExtraActivityCDK,
        name = TR("礼品兑换"), module = "CDKExchangeLayer", image = "jchd_27.png", background = "jchd_58.jpg"
    },
    [ModuleSub.eExtraActivityInviteFriend] = {
        id= ModuleSub.eExtraActivityInviteFriend,
        name= TR("好友邀请"), module= "InviteFriendLayer", image= "jchd_26.png", background= "jchd_12.jpg",
    },
    [ModuleSub.eExtraActivityDayDayFund] = {
        id= ModuleSub.eExtraActivityDayDayFund,
        name= TR("天天基金"), module= "CoinFundLayer", image= "kfhd_23.png", background= "kfhd_22jpg.jpg",
    },
    [ModuleSub.eMonthSign] = {
        id = ModuleSub.eMonthSign,
        name = TR("月签到"), module= "MonthlySignLayer", image= "jchd_50.png", background= "jchd_51.jpg",
    },
    [ModuleSub.eStartworkReward] = {
        id = ModuleSub.eStartworkReward,
        name = TR("开工大奖"), module= "StartworkRewardLayer", image= "jchd_50.png", background= "jchd_60.jpg",
    },
}


local savedActivityIndex = 1


--[[
-- @param params = {
-- moduleId= ModuleSub.eLuckySymbol  :默认选中项(优先级比index高)
-- index= 1,
-- onCloseCallback
-- }
--]]
function ExtraActivityScene:ctor(params)
    if not params then params = NULL end

    self._params = params
    self._bubbles = nil
    self._dataset = nil

    local open, info = NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP)
    self.vipOpen = open

    -- 初始界面
    self:initUI()
    self:handleSync(true)
end


function ExtraActivityScene:onEnterTransitionFinish()
    -- "timer"
    self:setTimeEvent(true)
end

function ExtraActivityScene:onExitTransitionStart()
    self:setTimeEvent(false)
end

function ExtraActivityScene:onClose()
    if self._params.onCloseCallback then
        self._params.onCloseCallback(self)
    else
        self:removeSelf()
    end
end

function ExtraActivityScene:initUI()
    local parent = self:getInnerContainer()
    local itemSize = cc.size(148, 104)
    local listSize = cc.size(144, 552)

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
        local background = ui.newSprite(model.image)
        background:setTextureRect(cc.rect(0, 0, 140, 104))
        background:align(display.LEFT_BOTTOM, 0, 0)
        container:addChild(background, 0, 1024)

        -- 标题
        local titleLabel = ui.newLabel({
            text        = model.name,
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
        })
        titleLabel:setPosition(nodeSize.width/2, nodeSize.height/2)
        container:addChild(titleLabel)

        -- 小红点
        local bubble = Ctrl.newBubble()
        bubble:loadValue(model.id)
        bubble:setPosition(nodeSize.width-25, nodeSize.height-16)
        container:addChild(bubble)

        self._bubbles[index] = bubble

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

    listview:align(display.LEFT_BOTTOM, 20, 12)
    --listview:reloadData(self._dataset, nil)
    parent:addChild(listview, 1)
    self._listview = listview
end


function ExtraActivityScene:setIndex(index)
    local activity = self._dataset[index]
    if not activity then return end
    if self._index == index then return end

    if self._node then
        self._node:removeFromParent()
        self._node = nil
    end
    self:setHighlightedIndex(self._listview, index)

    local parent = self:getInnerContainer()

    local node = require(string.format("ExtraActivity.%s", activity.module)).new(activity)
    node:align(display.LEFT_BOTTOM, 150, 5)
    parent:addChild(node)

    self._index = index
    self._node = node

    savedActivityIndex = index
end


-- 添加溜边提示效果
function ExtraActivityScene:newLiubian()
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


function ExtraActivityScene:setHighlightedIndex(listview, index)
    local function changeState(listview, index, selected)
        local cell = listview:getItem(index-1)
        local node = cell:getChildren()[1]
        local selectedSprite = node:getChildByTag(1024)

        local rect
        if selected then
            rect = cc.rect(0, 0, 148, 104)
            local effect = self:newLiubian()
            effect:setPosition(rect.width/2+5, rect.height/2+5)
            selectedSprite:addChild(effect, 0, 1024)
        else
            rect = cc.rect(0, 0, 140, 104)
            selectedSprite:removeChildByTag(1024)
        end
        selectedSprite:setTextureRect(rect)
    end

    local cursor = listview._cursor
    if cursor then changeState(listview, cursor, false) end
    changeState(listview, index, true)
    listview._cursor = index
end


function ExtraActivityScene:onTimer(delta)
    if self._node and self._node.onTimer then
        self._node:onTimer(delta)
    end
end


function ExtraActivityScene:handleSync(ok, content)
    local dataset = {}
    local openlist = {}

    -- vip 显示控制
    if not self.vipOpen then
        ExtraActivityList[ModuleSub.eExtraActivityVIPWelfare] = nil -- VIP福利
        ExtraActivityList[ModuleSub.eExtraActivityDailyShare] = nil -- 每日分享
        ExtraActivityList[ModuleSub.eMonthSign] = nil -- 月签到
    end

    if IPlatform:getInstance():getConfigItem("PartnerID") == "7" or IPlatform:getInstance():getConfigItem("PartnerID") == "8" then
        ExtraActivityList[ModuleSub.eExtraActivityDailyShare] = nil --
    end

    local moduleInfo = NetworkResData:getModulesInfo(true)
    dump(moduleInfo, "moduleInfo")
    for i, v in pairs(ExtraActivityList) do
        local module = moduleInfo[i]
        local open, info = NetworkResData:modulePlayerIsOpen(i)
        if module and module.IfOpen == 1 and open then
            table.insert(openlist, module)
        end
    end

    -- 模块排序
    table.sort(openlist, function(_a, _b)
        local firstRed = NetworkResData:getRedDotInfoById(_a.SubModuleId)
        local secondRed = NetworkResData:getRedDotInfoById(_b.SubModuleId)
        if firstRed ~= secondRed then   -- 把有小红点的排在前面
            return firstRed > secondRed
        end
        return _a.OrderNum < _b.OrderNum
    end)

    local player = NetworkResData:getPlayerInfo()

    local function updateHandler()
        self:loadPlayerAttrs()
    end

    local function bubbleHandler()
        local index = self._index
        local activity = self._dataset[index]
        self._bubbles[index]:loadValue(activity.id)
    end

    local function rechargeHandler()
        game.replaceScene(require("Store.RechargeScene").new(function()
            game.replaceScene(require("ExtraActivity.ExtraActivityScene").new({
                index = savedActivityIndex,
            }), "CCtransitionCrossFade", 0.3)
        end), "CCtransitionCrossFade", 0.3)
    end

    local function vipPrivilegeHandler()
        game.replaceScene(require("Store.VipPrivilegeScene").new{
            closeCallback = function()
                game.replaceScene(require("ExtraActivity.ExtraActivityScene").new({
                    index = savedActivityIndex,
                }), "CCtransitionCrossFade", 0.3)
            end
        }, "CCtransitionCrossFade", 0.3)
    end

    for _, v in ipairs(openlist) do
        if ExtraActivityList[v.SubModuleId] then
            local item = copyTable(ExtraActivityList[v.SubModuleId])
            item.parent = self
            item.player = player
            item.updateHandler = updateHandler
            item.bubbleHandler = bubbleHandler
            item.rechargeHandler = rechargeHandler
            item.vipPrivilegeHandler = vipPrivilegeHandler
            table.insert(dataset, item)
        end
    end

    self._bubbles = {}
    self._dataset = dataset
    self._listview:reloadData(dataset)

    if self._params.moduleId then
        for i, v in ipairs(self._dataset) do
            if v.id == self._params.moduleId then
                self:setIndex(i)
                return  -- 找到了对应对模块Id
            end
        end
    end

    if self._params.index then
        self:setIndex(self._params.index)
    else
        self:setIndex(1)
    end
end


function ExtraActivityScene:newRequest(config)
    LoadingWait:begin(self)
    HttpRequest(config.module, config.method, config.data, function(retVal)
        LoadingWait:ends()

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


return ExtraActivityScene
