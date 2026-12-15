--[[
    文件名：LuckyCatLayer
    描述：招财符
    创建人：黄涛（大）
    创建时间：2014.06.18
-- ]]

require("Config.VipModel")
require("Config.ZcsfUseRelation")
require("Config.ZcsfTypeModel")

local LuckyCatLayer = class("LuckyCatLayer", function(params)
    return ui.newSprite(params.background)
end)

function LuckyCatLayer:ctor(params)
    self.mParams = params

    self.Bgsprite = self

    self:createUi()

    self:requestInitData()
end

function LuckyCatLayer:createUi()

    local bgSize = self.Bgsprite:getContentSize()

    --招财猫
    local animation = cc.Animation:create()
    for i = 15, 17 do
        local name = string.format("zc_%d.png", i)
        animation:addSpriteFrameWithFile(name)
    end
    animation:addSpriteFrameWithFile("zc_16.png")
    animation:addSpriteFrameWithFile("zc_15.png")
    animation:setDelayPerUnit(1.2 / 5.0)
    --    animation:setRestoreOriginalFrame(true)

    local action = cc.Animate:create(animation)
    local sprite3 = cc.Sprite:create("zc_15.png")

    self.Bgsprite:addChild(sprite3)
    sprite3:setPosition(cc.p(bgSize.width / 2 - 20, bgSize.height / 2 + 110))
    sprite3:runAction(cc.RepeatForever:create(action))

    --保底收益框
    local baodi = cc.Sprite:create("zc_14.png")
    baodi:setPosition(130, bgSize.height - 80)
    self:addChild(baodi)

    --保底收益文字
    local baodiLable = ui.newLabel({
        text = TR("保底收益"),                          -- 显示的内容
        size = 26,
        color = ColorList.ccBlack
    })
    baodiLable:setPosition(cc.p(baodi:getContentSize().width / 2, baodi:getContentSize().height * 0.75 - 4))
    baodi:addChild(baodiLable )

    --保底收益金币
    local baodiGold = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGold, false))
    baodiGold:setPosition(cc.p(baodi:getContentSize().width * 0.3, baodi:getContentSize().height * 0.35))
    baodi:addChild(baodiGold )

    --可得到的金币
    self.mGetGold = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 32,
        needOutLine = true,
    })
    self.mGetGold:setPosition(cc.p(baodi:getContentSize().width * 0.4, baodi:getContentSize().height * 0.35))
    self.mGetGold:setAnchorPoint(cc.p(0, 0.5))
    baodi:addChild(self.mGetGold)

    --失效时间底图
    local timeBg = cc.Sprite:create("zc_12.png")
    self.Bgsprite:addChild(timeBg)
    timeBg:setPosition(cc.p(bgSize.width / 2 + 40, bgSize.height / 2))

    --失效时间lable
    self.mLostLable = ui.newLabel({
        text        = "",
        size        = 24,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    self.mLostLable:setPosition(cc.p(bgSize.width / 2 + 30, bgSize.height / 2 + 5))
    self.mLostLable:setAnchorPoint(cc.p(1, 0.5))
    self.Bgsprite:addChild(self.mLostLable)

    self.mLostText = ui.newLabel({
        text        = "{fbfb00}"..TR("后加成失效"),
        size        = 24,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    self.mLostText:setPosition(cc.p(bgSize.width / 2 + 100, bgSize.height / 2 + 5))
    self.Bgsprite:addChild(self.mLostText)

    self.norImage = {"zc_2.png", "zc_3.png", "zc_4.png", "zc_5.png","zc_6.png"}
    -- self.disImage = {"zc_7.png", "zc_8.png", "zc_9.png", "zc_10.png","zc_11.png"}
    local position = {
        cc.p(bgSize.width / 2 - 350 , bgSize.height / 2 + 100),
        cc.p(bgSize.width / 2 - 290 , bgSize.height / 2 - 30),
        cc.p(bgSize.width / 2, bgSize.height / 2 - 90 ),
        cc.p(bgSize.width / 2 + 300 , bgSize.height / 2 - 20 ),
        cc.p(bgSize.width / 2 + 380 , bgSize.height / 2 + 120)
    }

    self.foodList = {}

    local typeTable = ZcsfTypeModel.items

    local chineseCount = {TR("一"), TR("二"), TR("三"), TR("四"), TR("五"), TR("六")}
    for i = 1, 5 do
        local tempLabel = ui.newLabel({
            text        = string.format(TR("%s档奖励概率:%.1f%%"), chineseCount[i + 1], ZcsfTypeModel.items[i].upOdds / 100),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 20,
        })
        tempLabel:setAnchorPoint(cc.p(1, 0.5))
        tempLabel:setPosition(cc.p(bgSize.width - 30, 180 - (i - 1) * 30))
        self.Bgsprite:addChild(tempLabel)
    end

    --5种收益加成
    for i = 1, 5 do
        --鱼
        local symbolSprite = cc.Sprite:create(self.norImage[i])
        symbolSprite:setPosition(position[i])
        table.insert(self.foodList, symbolSprite)
        self.Bgsprite:addChild(symbolSprite)

        local blackKuang = cc.Sprite:create("zc_13.png")
        self.Bgsprite:addChild(blackKuang)
        blackKuang:setPosition(cc.p(position[i].x + 15, position[i].y - 50))

        local value = (tonumber(ZcsfTypeModel.items[i + 1].rawGold) or 1300) * (tonumber(NetworkResData:getPlayerInfo(false).Lv) or 1)
        local lable = ui.newLabel({
            text        = string.format("{db_1112.png}{fbfe00}%.0f", value),
            size        = 26,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        lable:setPosition(cc.p(position[i].x, position[i].y - 45))
        lable:setAnchorPoint(cc.p(0.5, 0.5))
        self.Bgsprite:addChild(lable)
    end
    --剩余招募次数
    self.mLeftCount = ui.newLabel({
        text        = string.format(TR("剩余次数").."{ffffff}"),
        size        = 22,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    self.mLeftCount:setPosition(cc.p(bgSize.width / 2 + 90, bgSize.height / 2 - 240))
    self.mLeftCount:setAnchorPoint(cc.p(0, 0.5))
    self.mLeftCount:setColor(ColorList.ccWhite)
    self.Bgsprite:addChild(self.mLeftCount)

    --招财按钮
    local luckButoon = ui.newButton({
        normalImage  = "c_7.png",
        text         = TR("招财进宝"),
        clickAction  = function()
            if GetResourceCount(self.mCostInfo.resourcetypeSub, self.mCostInfo.modelId) < self.mCostInfo.count then
                self:requestBuyProp(self.mCostInfo.modelId)
                return
            end
            self:requestLucky()
        end,
        position = cc.p(bgSize.width / 2, bgSize.height / 2 - 230),
    })
    self.Bgsprite:addChild(luckButoon)

    --每次招财消耗的道具数量
    self.mCostInfo = AnalysisStrResList(ZcsfUseRelation.items[1].use)[1]
    self.mTakeDiamond = ui.newLabel({
        text        = "",
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    self.mTakeDiamond:setPosition(cc.p(bgSize.width / 2, bgSize.height / 2 - 185))
    self.mTakeDiamond:setAnchorPoint(cc.p(0.5, 0.5))
    self.Bgsprite:addChild(self.mTakeDiamond)
end

function LuckyCatLayer:getZcCost( ... )
    local ret = {}
    if self.currentZcNum >= ZcsfUseRelation.items_count then
        ret = AnalysisStrResList(ZcsfUseRelation.items[ZcsfUseRelation.items_count].use)[1]
    else
        ret = AnalysisStrResList(ZcsfUseRelation.items[self.currentZcNum + 1].use)[1]
    end
    return ret
end

function LuckyCatLayer:refreshLable()
    --拥有的钻石和金币
    self.mParams.updateHandler()

    --剩余招募次数 (an toàn với VIP cao hơn max trong VipModel)
    local curVip = tonumber(NetworkResData:getPlayerInfo().Vip) or 0
    local vipCfg = VipModel.items[curVip] or VipModel.items[table.maxn(VipModel.items)] or { ZCSFMaxNum = 30 }
    local leftCount = math.max(0, (tonumber(vipCfg.ZCSFMaxNum) or 30) - (tonumber(self.currentZcNum) or 0))
    self.mLeftCount:setString(string.format(TR("剩余次数：").."{ffffff}%d", leftCount))

    local tempCostInfo = self:getZcCost()
    self.mTakeDiamond:setString(string.format(TR("消耗{%s}%d/%d"), getDaibiImage(tempCostInfo.resourcetypeSub, tempCostInfo.modelId),
            tempCostInfo.count, GetResourceCount(tempCostInfo.resourcetypeSub, tempCostInfo.modelId)))

    local minGold = (tonumber(ZcsfTypeModel.items[1].rawGold) or 1300) * (tonumber(NetworkResData:getPlayerInfo(false).Lv) or 1)
    local minGoldStr = string.format("%.0f", minGold)
    if type(FormatLargeNumbersWithDots) == "function" then
        minGoldStr = FormatLargeNumbersWithDots(minGoldStr)
    end
    self.mGetGold:setString(minGoldStr)
    self.mLostLable:setVisible(true)
    self.mLostText:setVisible(true)

    --计时器
    self:scheduleUpdateWithPriorityLua(function()
        local serverTime = NetworkResData:getCurrentTime()
        local time = self.missTime - serverTime
        if time <= 0 then
            self.mLostLable:setVisible(false)
            self.mLostText:setVisible(false)
            for i, v in pairs(self.foodList) do
                if v:getChildByTag(200) then
                    v:getChildByTag(200):removeFromParent()
                end
            end
            self:unscheduleUpdate()
        else
            local h,m,s = getDateFromSeconds(time, true)
            self.mLostLable:setString(string.format("%02d:%02d:%02d", h, m, s))
        end
    end, 1)


    -- 修改食物点亮的状态
    for i , v in pairs(self.foodList) do
        if self.symbolCount > 0 and i == self.symbolCount then
            if not v:getChildByTag(200) then
                local effect = ui.newEffect({
                    parent = v,
                    effectName = "effect_ui_zhaocaimao",
                    position = cc.p(v:getContentSize().width / 2 , v:getContentSize().height / 2),
                    loop = true,
                    startListener = function()
                    end,
                    completeListener = function()
                    end,
                    endRelease = true,
                })
                effect:setLocalZOrder(-1)
                effect:setTag(200)
            end
        else
            if v:getChildByTag(200) then
                v:getChildByTag(200):removeFromParent()
            end
        end
    end
end

--获取招财的初试数据
function LuckyCatLayer:requestInitData()
    LoadingWait:begin(self)
    HttpRequest("Zcsf","ZcsfInfo", nil, handler(self, self.responseInitData))
end

function LuckyCatLayer:responseInitData(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        --消失的时间戳
        self.missTime = event.Value.LoseEffTime
        --当前已经招财次数
        self.currentZcNum = event.Value.ZcNum
        --神符的个数
        self.symbolCount = event.Value.ActiveSF - 1

        self:refreshLable()
    end
end

--招财按钮的网络请求
function LuckyCatLayer:requestLucky()
    local curVip = tonumber(NetworkResData:getPlayerInfo().Vip) or 0
    local vipCfg = VipModel.items[curVip] or VipModel.items[table.maxn(VipModel.items)] or { ZCSFMaxNum = 30 }
    if (tonumber(vipCfg.ZCSFMaxNum) or 30) - (tonumber(self.currentZcNum) or 0) <= 0 then
        ui.showFlashView({parent = self.mParams.parent, text = TR("剩余次数不足！")})
        return
    end
    
    local tempCostInfo = self:getZcCost()
    if GetResourceCount(tempCostInfo.resourcetypeSub, tempCostInfo.modelId) < tempCostInfo.count then
        if tempCostInfo.resourcetypeSub == ResourcetypeSub.eDiamond then
            ShowBuyDiamondHint()
        else
            ui.showFlashView({text = string.format(TR("%s不足，快去商店购买吧！"), 
                    GetResourceName(tempCostInfo.resourcetypeSub, tempCostInfo.modelId))})
        end
        return
    end

    LoadingWait:begin(self)
    HttpRequest("Zcsf","ZC", {self.mCurTab}, handler(self, self.responseLucky))
end

function LuckyCatLayer:responseLucky(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        --消失的时间戳
        self.missTime = event.Value.ZcsfInfo.LoseEffTime
        --当前已经招财次数
        self.currentZcNum = event.Value.ZcsfInfo.ZcNum
        --神符的个数
        self.symbolCount = event.Value.ZcsfInfo.ActiveSF - 1
        self:refreshLable()

        local gainedGold = tonumber(event.Value and event.Value.GoldInfo and event.Value.GoldInfo.Gold) or 0
        ui.showFlashView({parent = self.mParams.parent, text = string.format(TR("恭喜你获得%s金币"), string.format("%.0f", gainedGold))})
    end
end

function LuckyCatLayer:requestBuyProp( propId )
    LoadingWait:begin(self)
    HttpRequest("ShopGoods", "GetShopGoodsInfo", { propId }, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            local propInfo = response.Value and response.Value[1]
            if not propInfo then
                ui.showFlashView{text = TR("Không thể tải thông tin vật phẩm")}
                return
            end
            local dynamicPrice = propInfo.DynamicPrice
            if type(dynamicPrice) ~= "table" or #dynamicPrice == 0 then
                local unitPrice = tonumber(propInfo.CurrPrice) or tonumber(propInfo.InitPrice) or 20
                dynamicPrice = { { Num = 1, NewPrice = unitPrice, OldPrice = unitPrice } }
            end
            local maxIdx = #dynamicPrice
            local buyCnt = (tonumber(propInfo.MaxNum) or 99) - (tonumber(propInfo.Num) or 0)

            local totalPrice = 0
            local count = 0
            local tempData = {
                Title = TR("道具不足,请购买"),
                BtnInfo = {
                    {key = "cancle"},
                    {
                        key = "ok",
                        clickAction = function ( layer, pSender )
                            if GetResourceCount(ResourcetypeSub.eDiamond, 0) >= totalPrice then
                                LoadingWait:begin(self)
                                HttpRequest("ShopGoods", "BuyGoods", {propId, count}, function(response)
                                LoadingWait:ends()
                                    if response and response.Status == 0 then
                                        ui.showFlashView{text = TR("购买成功")}
                                        self.mParams.updateHandler()

                                        local tempCostInfo = self:getZcCost()
                                        self.mTakeDiamond:setString(string.format(TR("消耗{%s}%d/%d"), getDaibiImage(tempCostInfo.resourcetypeSub, tempCostInfo.modelId),
                                        tempCostInfo.count, GetResourceCount(tempCostInfo.resourcetypeSub, tempCostInfo.modelId)))
                                    end
                                end)
                                layer:removeFromParent()
                            else
                                layer:removeFromParent()
                                ShowBuyDiamondHint()
                            end
                        end
                    },
                },
                DIYCallback = function ( p,parent,viewSize )
                    p:showBuyCountView({
                        desc            = TR("请选择购买的数量"),
                        maxCount        = (buyCnt < 0 and 99 or buyCnt),
                        getPriceFunc    = function ( diffVal )
                            count = diffVal
                            totalPrice = 0
        
                            if propInfo.Num >= maxIdx then
                                totalPrice = count * dynamicPrice[maxIdx].NewPrice
                            else
                                local start = propInfo.Num
                                for i = 1, count do
                                    if start + i >= maxIdx then
                                        totalPrice = totalPrice + dynamicPrice[maxIdx].NewPrice
                                    else
                                        totalPrice = totalPrice + dynamicPrice[start + i].NewPrice
                                    end
                                end
                            end
        
                            return {{
                                    resourceTypeSub = ResourcetypeSub.eDiamond,
                                    modelId         = 0,
                                    num             = totalPrice,
                                }}
                        end
                    })
                end 
            }
            --创建购买界面
            local layer = require("Common.CommonPopLayer").new(tempData)
            self.mParams.parent:addChild(layer, 20)
        end
    end)
end

return LuckyCatLayer