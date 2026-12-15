--[[
    文件名：RechargeHintLayer.lua
	描述：充值提示页面
	创建人：shuaixitao
	创建时间：2014.05.15
-- ]]

require("Config.VipModel")
require("Config.BagModel")
require("Config.ChargeConfig")
require("Config.GoodsOutputRelation")

local CardNode = require("Common.CardNode")

local calcReachVIPExp = function(level)
    local player = NetworkResData:getPlayerInfo()
    -- 达到level需要的VIP经验数
    local item = VipModel.items[level]
    return item.expTotal - player.VipEXP
end

local RechargeHintLayer = class("RechargeHintLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("钻石不足")
    }))
end)

function RechargeHintLayer:ctor(params)
    local playerInfo = NetworkResData:getPlayerInfo()
    self.mCurrentVip = playerInfo.Vip
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()

    -- Vip11~20以及以上显示为SVIP1~10
    local text
    if self.mCurrentVip >= SUPER_VIP_LEVEL then
        text = string.format(TR("您当前的会员等级是:超级会员%d"), self.mCurrentVip - SUPER_VIP_LEVEL + 1)
    else
        text = string.format(TR("您当前的会员等级是:会员%d"), self.mCurrentVip)
    end
    local lblVipLevel = ui.newLabel({
        text = text,
        size = 28,
        x = self.mParentSize.width * 0.5,
        y = self.mParentSize.height * 0.7,
        font = _FONT_DEFAULT,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(lblVipLevel)

    local textInfo = TR("您已经到达最高超级会员等级了！")
    if playerInfo.VipEXP == 0 then
        textInfo = string.format(TR("充值任意金额获得霸气大礼包"))
    else
        if self.mCurrentVip < VipModel.items_count - 1 then
            local vipExp = calcReachVIPExp(self.mCurrentVip + 1)
            local expStr = FormatRechargeVnd(math.max(0, vipExp))

            -- Vip11~20以及以上显示为SVIP1~10
            if self.mCurrentVip + 1 >= SUPER_VIP_LEVEL then
                textInfo = string.format("Cần nạp thêm %s để lên SVIP %d",
                    expStr, self.mCurrentVip + 1 - SUPER_VIP_LEVEL + 1)
            else
                textInfo = string.format("Cần nạp thêm %s để lên VIP %d", expStr, self.mCurrentVip + 1)
            end
        end
    end
    local lblRechargeInfo = ui.newLabel({
        text = textInfo,
        size = 28,
        x = self.mParentSize.width * 0.5,
        y = self.mParentSize.height * 0.6,
        font = _FONT_DEFAULT,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(lblRechargeInfo)

    --- 充值按钮
    self.mButtonRecharge= ui.newButton({
        normalImage = "c_7.png",
        text = TR("充 值"),
        fontSize = 24,
        position = cc.p(self.mParentSize.width / 2, self.mParentSize.height * 0.22),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:removeFromParent()
            cc.Director:getInstance():pushScene(require("Store.RechargeScene").new(function()
                cc.Director:getInstance():popScene()
            end))
        end
    })
    self.mParentLayer:addChild(self.mButtonRecharge)

    if playerInfo.VipEXP == 0 then
        self.mVipPropsList = {}
        local rewards = AnalysisStrResList(ChargeConfig.items[1].firstChargeRewardResouceList)
        for _, v in pairs(rewards) do
            local item = {
                outputNum = v.count,
                outputModelID = v.modelId,
                outputTypeID = v.resourcetypeSub
            }
            table.insert(self.mVipPropsList, item)
        end
    else
        local vipGiftModel = ShopVipGiftModel.items[self.mCurrentVip + 1]
        if vipGiftModel then
            self.mVipPropsList = GoodsOutputRelation.items[vipGiftModel.goodsModelID] or {}
        else
            self.mVipPropsList = {
                [1] = {
                    outputTypeID = ResourcetypeSub.eDiamond,
                    outputModelID = 0,
                },
            }
        end
    end

    self:createRecruitPage()
end

function RechargeHintLayer:createRecruitPage()
    local tempCount = table.maxn(self.mVipPropsList)
    local cellSize = cc.size(tempCount > 4 and 440 or tempCount * 105, 150) 

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cellSize)
    self.mListView:setPosition(cc.p((self.mParentSize.width - cellSize.width) / 2, 170))
    self.mParentLayer:addChild(self.mListView)

    for i = 1, table.maxn(self.mVipPropsList) do
        local data = self.mVipPropsList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(105, 135))
        local card = CardNode.new({isBigCard = false, isTouchEnabled = false})
        card:setCardData({modelId = data.outputModelID, resourceTypeSub = data.outputTypeID, num = data.outputNum,
            cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder}})
        card:setPosition(cc.p(55, 65))
        lvItem:addChild(card)

        self.mListView:pushBackCustomItem(lvItem)
    end
end

return RechargeHintLayer

