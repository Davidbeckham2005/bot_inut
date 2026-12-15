--[[
-- 文件名：LevelPlanLayer.lua
-- 描述：成长计划模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


require("Config.LvPlanConfig")
require("Config.LvPlanRewardModel")
local Ctrl = require("Common.Ctrl")


local LevelPlanLayer = class("LevelPlanLayer", function(params)
    return ui.newSprite(params.background)
end)


--[[
--]]
function LevelPlanLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}

    self.model = {
        vip = LvPlanConfig.items[1].needVIPLV,
        total = 4888, list= nil,
    }
    self:initUI()
    self:requestSync()
end


function LevelPlanLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()


    local topupBtn = ui.newButton({
        text= TR("立即充值"),
        normalImage= "c_77.png",
        clickAction= function()
            self.params.rechargeHandler()
        end,
    })
    topupBtn:setPosition(830, parentSize.height-120)
    parent:addChild(topupBtn)

    -- 总收益
    local totalSpot = ui.newSprite("jchd_4.png")

    local totalLabel = ui.newLabel({
        text= TR("购买成长计划最高返还："),
        --needShadow= true,
        needOutLine= true,
        --outlineColor= ColorList.ccOutline,
        font= _FONT_PANGWA,
        size= 24,
    })

    local totalSprite = ui.newSprite("jchd_5.png")
    local totalValue = Ctrl.newCountNode({
        type= ResourcetypeSub.eDiamond,
        value= self.model.total,
        color= cc.c3b(90, 200, 210),
        font= _FONT_PANGWA,
    })
    totalValue:align(display.LEFT_BOTTOM, 10, 0)
    totalSprite:addChild(totalValue)
    self.handler.total = function(to, from)
        totalValue:setValue(to)
    end

    local totalNode = Ctrl.linearLayout({
        nodes= {totalSpot, totalLabel, totalSprite},
        margin= 5, direction= "horizontal",
    })
    totalNode:align(display.LEFT_CENTER, 40, parentSize.height-120)
    parent:addChild(totalNode)


    if self.params.parent.vipOpen then
        -- vip 限制
        local vipSpot = ui.newSprite("jchd_4.png")

        local vipValue = ui.newLabel({
            text= string.format(TR("会员%d"), self.model.vip),
            --needShadow= true,
            needOutLine= true,
            --outlineColor= ColorList.ccOutline,
            font= _FONT_PANGWA,
            color= cc.c3b(250, 250, 80),
            size= 24,
        })
        self.handler.vip = function(to, from)
            if to >= SUPER_VIP_LEVEL then
                vipValue:setString(string.format(TR("超级会员%d"), to - SUPER_VIP_LEVEL + 1))
            else
                vipValue:setString(string.format(TR("会员%d"), to))
            end
        end
        self.handler.vip(self.model.vip)

        local vipLabel = ui.newLabel({
            text= TR("以上玩家可以购买，花费相应钻石获取更多钻石奖励！"),
            --needShadow= true,
            needOutLine= true,
            --outlineColor= ColorList.ccOutline,
            font= _FONT_PANGWA,
            color= cc.c3b(250, 250, 80),
            size= 24,
        })

        local vipNode = Ctrl.linearLayout({
            nodes= {vipSpot, vipValue, vipLabel},
            margin= 5, direction= "horizontal",
        })
        vipNode:align(display.LEFT_CENTER, 80, parentSize.height-180)
        parent:addChild(vipNode)
    end

    local listview = self:newPlanView()
    listview:align(display.LEFT_BOTTOM, 25, 10)
    listview:reloadData(self.model.list)
    parent:addChild(listview)
    self.handler.list = function(to, from)
        listview:reloadData(to)
    end
end


function LevelPlanLayer:newPlanView()
    local nodeSize = cc.size(920, 334)
    local cellSize = cc.size(920, 150)

    local function cellHandler(parent, index, model)
        local parentSize = parent:getContentSize()

        -- 分割线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(parentSize.width-30, 8))
        lineSprite:align(display.CENTER_BOTTOM, parentSize.width/2, 0)
        parent:addChild(lineSprite)

        -- 标题
        local spotSprite = ui.newSprite("jchd_6.png")
        local spotSize = spotSprite:getContentSize()
        spotSprite:setPosition(100, parentSize.height/2)
        parent:addChild(spotSprite)

        local levelLabel = ui.newLabel({
            text= string.format(TR("%d级"), model.LV),
            font= _FONT_PANGWA,
            color= ColorList.ccGreen,
            needOutLine = true,
            size= 28,
        })
        levelLabel:setPosition(spotSize.width * 0.6, spotSize.height-35)
        spotSprite:addChild(levelLabel)

        local nameLabel = ui.newLabel({
            text= TR("成长基金"),
            font= _FONT_PANGWA,
            color= ColorList.ccGreen,
            needOutLine = true,
            --needShadow= true,
            --outlineColor= ColorList.ccOutline,
            size= 28,
        })
        nameLabel:setPosition(spotSize.width * 0.6, 35)
        spotSprite:addChild(nameLabel)


        local fromSprite = ui.newSprite("jchd_34.png")
        fromSprite:setPosition(270, 75)
        parent:addChild(fromSprite)

        local fromLabel = ui.newLabel({
            text= "x"..model.needDiamond,
            size= 24,
            color= cc.c3b(90, 200, 210),
            needOutLine= true,
            font= _FONT_PANGWA,
        })
        fromLabel:align(display.LEFT_CENTER, 330, 75)
        parent:addChild(fromLabel)

        local cursorSprite = ui.newSprite("c_29.png")
        cursorSprite:setPosition(470, 75)
        parent:addChild(cursorSprite)

        local toSprite = ui.newSprite("jchd_35.png")
        toSprite:setPosition(580, 75)
        parent:addChild(toSprite)

        local toLabel = ui.newLabel({
            text= "x"..model.diamond,
            size= 24,
            color= cc.c3b(90, 200, 210),
            needOutLine= true,
            font= _FONT_PANGWA,
        })
        toLabel:align(display.LEFT_CENTER, 640, 75)
        parent:addChild(toLabel)

        -- 领取
        local obtainButton = ui.newButton({
            normalImage= model.state == 1 and "c_76.png" or "c_134.png",
            text= model.state == 2 and TR("已购买") or TR("购买"),
            clickAction= function(sender, event)
                if self.params.player.Vip < self.model.vip then
                    self.parent:addChild(require("Store.RechargeHintLayer").new({
                        title = TR("会员等级不足")
                    }))
                elseif self.params.player.Lv < model.LV then
                    ui.showFlashView(TR("等级不足"))
                elseif model.state == 2 then
                    ui.showFlashView(TR("已经购买"))
                else
                    self:requestObtain(model["LV"])
                    self.handler.obtain = function()
                        model["state"] = 2
                        sender:setTitleText(TR("已购买"))
                        sender:loadTextureNormal("c_134.png")
                    end
                end
            end,
        })
        obtainButton:setPosition(parentSize.width-100, parentSize.height/2)
        parent:addChild(obtainButton)
    end

    local listview = ui.newListView({
        direction= "vertical",
        viewSize= nodeSize,
        itemSize= cellSize,
        cellHandler= cellHandler,
    })

    return listview
end



function LevelPlanLayer:requestSync()
    self.params.parent:newRequest({
        module= "LvPlan",
        method= "GetLvPlanInfo",
        callback= self.handleSync,
        context= self,
    })
end


-- 处理同步数据
function LevelPlanLayer:handleSync(ok, content)
    if not ok then return end

    local saved = nil
    local model = self.model
    local handler = self.handler

    local canlist = content["CanRewardLvList"]
    local outlist = content["RewardLvList"]

    local list = {}
    local needDiamond, totalDiamond = 0, 0
    for i, v in pairs(LvPlanRewardModel.items) do
        local item = copyTable(v)
        needDiamond = needDiamond + item.needDiamond
        totalDiamond = totalDiamond + item.diamond
        item.state = 0

        for j, w in ipairs(canlist) do
            if item.LV == w then
                item.state = 1
                table.remove(canlist, j)
                break
            end
        end

        for j, w in ipairs(outlist) do
            if item.LV == w then
                item.state = 2
                table.remove(outlist, j)
                break
            end
        end

        if item.state ~= 2 then table.insert(list, item) end
    end

    table.sort(list, function(_a, _b)
        return _a.LV < _b.LV
    end)

    if not Ctrl.isEqual(model.total, totalDiamond) then
        saved = model.total
        model.total = totalDiamond
        handler.total(model.total, saved)
    end

    if not Ctrl.isEqual(model.list, list) then
        saved = model.list
        model.list = list
        handler.list(model.list, saved)
    end

    self.params.bubbleHandler()
end


-- 购买
function LevelPlanLayer:requestBuy()
    self.params.parent:newRequest({
        module= "LvPlan",
        method= "OpenLvPlan",
        callback= self.handleBuy,
        context= self,
    })
end


function LevelPlanLayer:handleBuy(ok, content)
    if not ok then return end

    -- 更新数据
    self.model.open = 1

    self.handler.list()
    self.params.updateHandler()
    ui.showFlashView(TR("购买成功"))
end


-- 领取奖励
function LevelPlanLayer:requestObtain(level)
    self.params.parent:newRequest({
        module= "LvPlan",
        method= "ReceiveLvPlan",
        data= {level},
        callback= self.handleObtain,
        context= self,
    })
end


function LevelPlanLayer:handleObtain(ok, content)
    if not ok then return end

    self.handler.obtain()
    self.params.updateHandler()
    self.params.bubbleHandler()
    --ui.showFlashView(TR("购买成功"))
    Ctrl.showRewardList(content)
end


return LevelPlanLayer
