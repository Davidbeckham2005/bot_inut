--[[
-- 文件名：MonthCardLayer.lua
-- 描述：月卡模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")


local MonthCardLayer = class("MonthCardLayer", function(params)
    return ui.newSprite(params.background)
end)


function MonthCardLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.model = {}

    local config = CardModel.items

    for _, v in pairs(config) do
        self.model[v.ID] = {
            card_id = v.ID,
            card_name = v.name,

            left_time = v.buyAgainLeftTimeMax,
            continue_time = v.continueTime,

            -- 超时日期
            expire_day = 0,

            obtain_state = 0, -- 是否可领取当日奖励
            daily_rewards = AnalysisStrResList(v.dailyReward),

            active_state = 0,
            active_price = config[1].price,
            active_rewards = AnalysisStrResList(v.buyReward),
        }

        self.handler[v.ID] = {}
    end

    self:initUI()
    self:requestSync()
end


function MonthCardLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()

    local titleSprite = ui.newSprite("jchd_55.png")
    titleSprite:setPosition(parentSize.width * 0.635, parentSize.height * 0.87)
    parent:addChild(titleSprite)

    local xPos = {parentSize.width * 0.48, parentSize.width * 0.81}
    local image = {
        [30] = {bg = "jchd_54.png", top = "jchd_51.png"},
        [50] = {bg = "jchd_53.png", top = "jchd_50.png"},
    }

    for i, v in pairs(self.model) do
        local img = image[v.active_price]
        if not img then
            return
        end
        local bgFrame = ui.newSprite(img.bg)
        bgFrame:setPosition(xPos[i], 210)
        parent:addChild(bgFrame)

        local bgSize = bgFrame:getContentSize()

        -- 顶部"立即赠送XX钻石!"
        local topSprite = ui.newSprite(img.top)
        topSprite:setPosition(bgSize.width / 2, bgSize.height + 25)
        bgFrame:addChild(topSprite)

        if v.active_price == 50 then
            local count = v.active_rewards[1].count
            local label = ui.newLabel{
                text        = tostring(count),
                font        = _FONT_PANGWA,
                x           = 178,
                y           = 20,
                color       = ColorList.ccGold,
                size        = 34,
                needOutLine = true,
            }
            label:setScaleX(0.75)
            label:setRotationSkewX(12)
            topSprite:addChild(label)
        end

        local descLabel = ui.newLabel({
            text       = string.format(TR("激活后每日可领取%s{%s}"),
                v.daily_rewards[1].count,
                Ctrl.getItemImage{
                    type = v.daily_rewards[1].resourcetypeSub,
                    id   = v.daily_rewards[1].modelId,
                    size = "icon"
                }),
            color      = ColorList.ccGold,
            size       = 24,
            needShadow = true,
        })
        descLabel:setPosition(bgSize.width / 2, 125)
        bgFrame:addChild(descLabel)

        -- 剩余X天
        local releaveDaysLabel = ui.newLabel{
            text       = "{ffffff}",
            x          = bgSize.width / 2,
            y          = 90,
            needShadow = true,
        }
        bgFrame:addChild(releaveDaysLabel)
        -- releaveDaysLabel:setVisible(false)

        -- 按钮
        local actionBtn = ui.newButton({
            normalImage = "c_77.png",
            text        = TR("立即购买"),
            clickAction = function()
                if v.active_state == 0 then
                    self:requestOrderID(v.card_id)
                elseif v.obtain_state == 1 then
                    self:requestObtain(v.card_id)
                else
                    return ui.showFlashView{parent = self.params.parent, text = TR("当日奖励已领取") }
                end
            end,
        })
        actionBtn:setPosition(bgSize.width / 2, 45)
        bgFrame:addChild(actionBtn)

        self.handler[i].active_state = function()
            if v.active_state == 0 then
                releaveDaysLabel:setVisible(false)
                actionBtn:setTitleText(TR("立即购买"))
            else
                releaveDaysLabel:setString(string.format(TR("剩余%d天"), v.expire_day))
                releaveDaysLabel:setVisible(true)
                actionBtn:setTitleText(TR("领取奖励"))
                if v.obtain_state == 0 then
                    actionBtn:loadTextureNormal("c_84.png")
                    actionBtn:loadTexturePressed("c_84.png")
                else
                    actionBtn:loadTextureNormal("c_77.png")
                    actionBtn:loadTexturePressed("c_77.png")
                end
            end
        end
    end
end


function MonthCardLayer:reloadData(id, content)
    local saved = nil
    local model = self.model[id]
    local handler = self.handler[id]

    local now = NetworkResData:getCurrentTime()

    local expireTime      = content["ExpireTime"]
    local drawTodayReward = content["CanDrawTodayReward"]
    local drawBuyReward   = content["CanDrawBuyReward"]

    if expireTime < now then
        model.obtain_state = 0
        model.active_state = 0
    else
        local day, hours, minutes, seconds = getDateFromSeconds(expireTime - now)
        if hours > 0 or minutes > 1 then day = day + 1 end
        model.expire_day = day
        model.obtain_state = drawTodayReward and 1 or 0
        model.active_state = drawBuyReward and 1 or 0
    end

    handler.active_state()
end


function MonthCardLayer:requestSync()
    self.params.parent:newRequest({
        module   = "CardInfo",
        method   = "GetInfo",
        callback = self.handleSync,
        context  = self,
    })
end


function MonthCardLayer:handleSync(ok, content)
    if not ok then return end
    for _, v in pairs(content) do
        self:reloadData(v.CardId, v)
    end
end


function MonthCardLayer:requestObtain(id)
    self.params.parent:newRequest({
        module   = "CardInfo",
        method   = "DrawDailyReward",
        data     = {id},
        callback = function(ok, content)
            self:handleObtain(ok, content, id)
        end,
    })
end


function MonthCardLayer:handleObtain(ok, content, id)
    if not ok then return end

    -- 设为已领取
    self.model[id].obtain_state = 0

    self.handler[id].active_state()

    Ctrl.showRewardList(content)
end


function MonthCardLayer:requestOrderID(id)
    self.params.parent:newRequest({
        module   = "CardInfo",
        method   = "GenerateOrderID",
        data     = {
            id,
            IPlatform:getInstance():getDeviceMAC(),
            IPlatform:getInstance():getDeviceUUID(),
            IPlatform:getInstance():getDeviceIMEI()
        },
        callback = function(ok, content)
            self:handleOrderID(ok, content, id)
        end,
    })
end

function MonthCardLayer:handleOrderID(ok, content, id)
    if not ok then return end

    local config = self.model[id]

    local serverInfo    = NetworkResData:getServerInfo(true)
    local userLoginInfo = NetworkResData:getUserLoginInfo()
    local playerInfo    = NetworkResData:getPlayerInfo()

    local order = {
        ProductName    = config.card_name,
        ProductID      = content.ProductId,  -- 使用生成的产品ID
        OrderID        = content.OrderId,    -- 使用生成的OrderID
        CurNum         = 0,
        BuyNum         = 1,
        PresentNum     = 300,                   --: 赠送(元宝)数目(int)
        Price          = config.active_price,   --: 价格(元)(int)
        ServerID       = serverInfo.ServerID,   --: 当前服务器ID(int)
        ServerName     = serverInfo.ServerName, --: 当前服务器名称(string)
        PlayerID       = playerInfo.PlayerId,   -- 玩家ID(string)
        PlayerLevel    = playerInfo.Lv,         --: 玩家等级(int)
        PlayerName     = playerInfo.PlayerName, --: 玩家名称(string)
        PlayerVipLevel = playerInfo.Vip,        --: 玩家VIP等级(int)
        ExtData        = userLoginInfo.ExtraData,   -- 登录服务器时返回的额外信息
        NotifyUrl      = serverInfo.ChargeServerUrl,-- 充值回调地址
        UserID         = userLoginInfo.UserID,      -- SDK用户ID
    }

    config.OrderID = content
    IPlatform:getInstance():recharge(json.encode(order), function(result)
        self:onPurchaseFinish(result, id)
    end)
end


function MonthCardLayer:onPurchaseFinish(result, id)
    IPlatform:getInstance():rechargeEnd()

    if result == "Failed" then
        ui.showFlashView(TR("购买失败"))
    else
        ui.showFlashView(TR("购买成功，请在领奖中心领取钻石"))

        local config = self.model[id]

        config.expire_day = config.continue_time
        config.active_state = 1 -- 设为已购买
        config.obtain_state = 1 -- 设为可领取当日奖励
        self.handler[config.card_id].active_state()
    end
end


function MonthCardLayer:requestTest(id)
    dump(id)
    self.params.parent:newRequest({
        module   = "CardInfo",
        method   = "Activity",
        data     = {id},
        callback = function(ok, content)
            self:onPurchaseFinish("ok", id)
        end,
    })
end


return MonthCardLayer
