--[[
    文件名: LiQuanInfoLayer.lua
    描述：公会活动选择界面
    创建人：yuechunlin
    创建时间：2017.03.04
-- ]]

local LiQuanInfoLayer = class("LiQuanInfoLayer", function ( ... )
	return require("Common.ModalColorLayer").new({
        	bgImage	= "c_43.png",
        	title 	= TR("详情"),
    	})
end)

function LiQuanInfoLayer:ctor( liQuanInfo, isNotPreview, callback )
	self.mLiQuanInfo = liQuanInfo

	local goodsModel = GoodsDjqModel.items[self.mLiQuanInfo.GoodsModelId]
    --计算开始时间和结束时间
    local beginTime, endTime = getMoneyChargeTime(self.mLiQuanInfo)
    --持续时间
    local lastTime = endTime - NetworkResData:getCurrentTime()
    --永久可用
    local isEverUse = (endTime - beginTime) / 3600 / 24 > 100 and true or false
    local curTime = NetworkResData:getCurrentTime()

    --未到使用开始时间
    if self.mLiQuanInfo.Status == 2 then
        local beginStr = formatTimeFull(beginTime)
        local endStr = formatTimeFull(endTime)
        if isNotPreview == false then
            beginStr = "2000/1/1 0:0"
            endStr = "2020/1/1 0:0"
        end

        --开始时间
        local beginTimeLabel = ui.newLabel({
            text 		= string.format(TR("开始时间:%s%s"), ColorList.green, beginStr),
            color 		= ColorList.ccLabelText,
            size 		= 20,
            font 		= _FONT_PANGWA,
            needOutLine = true,
        })
        beginTimeLabel:align(display.CENTER, self.mBgSize.width / 2, self.mBgSize.height * 0.74)
        self.mBgSprite:addChild(beginTimeLabel)

        --结束时间
        local endTimeLabel = ui.newLabel({
            text 		=  isEverUse and TR("结束时间:永久可用") or string.format(TR("结束时间:%s%s"), ColorList.green, endStr),
            color 		= ColorList.ccLabelText,
            size 		= 20,
            font 		= _FONT_PANGWA,
            needOutLine = true,
        })
        endTimeLabel:align(display.CENTER, self.mBgSize.width / 2, self.mBgSize.height * 0.68)
        self.mBgSprite:addChild(endTimeLabel)

        local config = self.mLiQuanInfo.GoodsVoucherConfig
        local timeLabel = ui.newLabel({
            text        = string.format(TR("有效时间:#00FF00%s小时%s %s可用"), config.ValidTime, ColorList.labelText, config.UseIntraday == 1 and TR("当日") or TR("次日")),
            font        = _FONT_PANGWA,
            color       = ColorList.ccLabelText,
            size        = 20,
            needOutLine = true,
        })
        timeLabel:align(display.CENTER, self.mBgSize.width / 2, self.mBgSize.height * 0.62)
        self.mBgSprite:addChild(timeLabel)

        local str = TR("无需充值即可直接使用")
        local limitCharge = config.UseVoucherLimit or 0
        if limitCharge > 0 then
            str = string.format(TR("当日充值%s%d%s可使用"), "#00FF00", limitCharge, ColorList.labelText)
            if isNotPreview then
                str = str..string.format(TR(",已充值:%s%d"), "#00FF00", self.mLiQuanInfo.ChargeMoney)
            end
        end

        --所需充值金额
        local needChargeLabel = ui.newLabel({
            text 		= str,
            color 		= ColorList.ccLabelText,
            size 		= 20,
            font 		= _FONT_PANGWA,
            needOutLine = true,
        })
        needChargeLabel:align(display.CENTER, self.mBgSize.width / 2, self.mBgSize.height * 0.56)
        self.mBgSprite:addChild(needChargeLabel)

        --使用可获得提示
        local tipLabel = ui.newLabel({
            text 		= goodsModel.intro,
            color 		= ColorList.ccLabelText,
            size 		= 20,
            font 		= _FONT_PANGWA,
            needOutLine = true,
            dimensions 	= cc.size(400, 0)
        })
        tipLabel:align(display.CENTER_TOP, self.mBgSize.width * 0.5, self.mBgSize.height * 0.52)
        self.mBgSprite:addChild(tipLabel)

        --获得物品列表
        posX, posY = tipLabel:getPosition()
        posY = posY - tipLabel:getContentSize().height + self.mBgSize.height * 0.02

        local rewards = GoodsOutputRelation.items[goodsModel.goodsOutputOddsCode]
        local list = ccui.ListView:create()
        list:setBounceEnabled(true)
        list:setTouchEnabled(true)
        list:setContentSize(math.min(#rewards * 120, 240), 150)
        list:setAnchorPoint(cc.p(0.5, 1))
        list:setPosition(self.mBgSize.width / 2, posY)
        list:setDirection(ccui.ListViewDirection.horizontal)

        for k, v in pairs(rewards) do
            local item = ccui.Widget:create()
            item:setContentSize(cc.size(120, 130))

            local node = require("Common.CardNode").new()
            node:setCardData({
                resourceTypeSub = v.outputTypeID,
                modelId         = v.outputModelID,
                num             = v.outputNum,
                cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder},
            })
            node:setPosition(60, 68)
            item:addChild(node)
            list:pushBackCustomItem(item)
        end
        self.mBgSprite:addChild(list)
    elseif self.mLiQuanInfo.Status == 1 then --到了使用时间但需充值
        local lastTimeLabel = ui.newLabel({
            text 		= isEverUse and TR("永久可用") or string.format(TR("过期倒计时:%s%s"), ColorList.green, formatTime(lastTime)),
            color 		= ColorList.ccLabelText,
            size 		= 20,
            align 		= ui.TEXT_ALIGN_CENTER,
            vAlign 		= ui.TEXT_VALIGN_CENTER,
            needOutLine = true,
        })
        lastTimeLabel:align(display.CENTER, self.mBgSize.width / 2, self.mBgSize.height * 0.74)

        if lastTime > 0 and not isEverUse then
            schedule(lastTimeLabel, function()
                if lastTimeLabel then
                    if lastTime <= 0 then
                        lastTimeLabel:setString(TR("使用时间已过期"))
                        lastTimeLabel:stopAllActions()
                    else
                        lastTime = lastTime - 1
                        lastTimeLabel:setString(string.format(TR("过期倒计时:%s%s"), ColorList.green, formatTime(lastTime)))
                    end
                end
            end, 1)
        end
        self.mBgSprite:addChild(lastTimeLabel)

        --还需要充值的额度
        local needChargeLabel = ui.newLabel({
            text 		= "{FFFFFF}",
            color 		= ColorList.ccLabelText,
            size 		= 20,
            align 		= ui.TEXT_ALIGN_CENTER,
            vAlign 		= ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            dimensions 	= cc.size(400, 0)
        })
        needChargeLabel:align(display.CENTER_TOP, self.mBgSize.width / 2, self.mBgSize.height * 0.7)

        if self.mLiQuanInfo.GoodsVoucherConfig.UseVoucherLimit > 0 then
            if self.mLiQuanInfo.GoodsVoucherConfig.UseVoucherLimit > NetworkResData:getTodayChargeMoney() then
                needChargeLabel:setString(string.format(TR("当日充值达到%d可使用，当日还需充值%s%d%s"), self.mLiQuanInfo.GoodsVoucherConfig.UseVoucherLimit, ColorList.green, 
                	self.mLiQuanInfo.GoodsVoucherConfig.UseVoucherLimit - NetworkResData:getTodayChargeMoney(), ColorList.white))
            else
                needChargeLabel:setString(TR("当前充值金额已足够"))
            end
        end
        self.mBgSprite:addChild(needChargeLabel)

        --使用可获得提示
        posX, posY = needChargeLabel:getPosition()
        posY = posY - needChargeLabel:getContentSize().height - self.mBgSize.height * 0.02

        local tipLabel = ui.newLabel({
            text 		= goodsModel.intro,
            color 		= ColorList.ccLabelText,
            size 		= 20,
            align 		= ui.TEXT_ALIGN_CENTER,
            vAlign 		= ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            dimensions 	= cc.size(400, 0)
        })
        tipLabel:align(display.CENTER_TOP, self.mBgSize.width * 0.5, posY)
        self.mBgSprite:addChild(tipLabel)

        --获得物品列表
        posX, posY = tipLabel:getPosition()
        posY = posY - tipLabel:getContentSize().height + self.mBgSize.height * 0.02

        local rewards = GoodsOutputRelation.items[goodsModel.goodsOutputOddsCode]
        local list = ccui.ListView:create()
        list:setBounceEnabled(true)
        list:setTouchEnabled(true)
        list:setContentSize(math.min(#rewards * 120, 240), 150)
        list:setAnchorPoint(cc.p(0.5, 1))
        list:setPosition(self.mBgSize.width / 2, posY)
        list:setDirection(ccui.ListViewDirection.horizontal)

        for k, v in pairs(rewards) do
            local item = ccui.Widget:create()
            item:setContentSize(cc.size(120, 130))

            local node = require("Common.CardNode").new()
            node:setCardData({
                resourceTypeSub = v.outputTypeID,
                modelId         = v.outputModelID,
                num             = v.outputNum,
                cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder},
            })
            node:setPosition(60, 68)
            item:addChild(node)
            list:pushBackCustomItem(item)
        end
        self.mBgSprite:addChild(list)
    end

    if isNotPreview == nil or isNotPreview == true then
        self:createOpreateBtn()
    else
        local tempBtn = ui.newButton({
            normalImage = "c_76.png",
            text        = TR("确 定"),
            scale       = 0.85,
            clickAction = function ( ... )
                self:removeFromParent()
            end
        })
        tempBtn:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.18))
        self.mBgSprite:addChild(tempBtn)
    end
end

function LiQuanInfoLayer:createOpreateBtn( ... )
	local btnInfo = {
		{
			normalImage = "c_76.png",
			text 		= TR("去充值"),
			position 	= cc.p(self.mBgSize.width * 0.3, self.mBgSize.height * 0.18),
			clickAction = function ( ... )
				game.replaceScene(require("Store.RechargeScene").new())
			end
		},
		{
			normalImage = "c_76.png",
			text 		= TR("出售"),
			position 	= cc.p(self.mBgSize.width * 0.7, self.mBgSize.height * 0.18),
			clickAction = function ( ... )
				LoadingWait:begin(self)
                HttpRequest("Goods", "GoodsSell",{self.mLiQuanInfo.Id, self.mLiQuanInfo.GoodsModelId, self.mLiQuanInfo.Num}, function(result)
                    LoadingWait:ends()
                    if result and result.Status == 0 then
                        ui.showFlashView({parent = self, text = TR("出售成功")})
                        
                        if self.mCallBack then
                        	self.mCallBack()
                        end
                    end
                end)
			end
		}
	}

	for i,v in ipairs(btnInfo) do
		local tempBtn = ui.newButton(v)
		self.mBgSprite:addChild(tempBtn)
	end
end

return LiQuanInfoLayer