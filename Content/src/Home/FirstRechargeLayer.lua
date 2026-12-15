--[[
    文件名：FirstRechargeLayer
	描述：  首充
	创建人：yangke (大)
	创建时间：2014.09.25
-- ]]

require("Config.ChargeConfig")
table.sort(ChargeConfig.items, function(a, b)
    return a.num < b.num
end)

local Ctrl = require("Common.Ctrl")

-- 背景图大小
local bgSize = Ctrl.getImageSize("shc_7.jpg")
-- 中心坐标
local middlePos = cc.p(bgSize.width / 2, bgSize.height / 2)
-- 视图范围大小
local containerSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
-- 视图左上角坐标
local leftTopPos = cc.p(middlePos.x - containerSize.width/2, middlePos.y + containerSize.height/2)
-- 视图右下角坐标
local rightBottomPos = cc.p(middlePos.x + containerSize.width/2, middlePos.y - containerSize.height/2)

local FirstRechargeLayer = class("HeroInforLayer", function()
    local layer
    layer = require("Common.ModalColorLayer").new{
        bgImage     = "shc_7.jpg",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction = true,
        enterActionFunc = function ( ... )
            layer:onEnterTransitionFinish()
        end
    }

    return layer
end)

--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function FirstRechargeLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mChargeStatus = {}

    self:baseUI()

    self:runAction(cc.CallFunc:create(function()
        --请求初始化数据
        self:requestInitData()
    end))
end

function FirstRechargeLayer:baseUI()
    self.mLabels = {}
    self.mImages = {}
    self.mUiInfo = {
        [1] = {
            bg        = "shc_7.jpg",
            title     = "shc_9.png",
            diamond   = 8888,
            chargeNum = ChargeConfig.items[1].num,
        },
        [2] = {
            bg        = "shc_6.jpg",
            title     = "shc_8.png",
            diamond   = 22222,
            chargeNum = ChargeConfig.items[2].num
        },
        [3] = {
            bg        = "shc_3.jpg",
            title     = "shc_1.png",
            diamond   = 66666,
            chargeNum = ChargeConfig.items[3].num
        },
    }

    local btnInfo = {
        [1] = {
            normalImage  = "shc_13.png",
            lightedImage = "shc_12.png",
        },
        [2] = {
            normalImage  = "shc_14.png",
            lightedImage = "shc_11.png",
        },
        [3] = {
            normalImage  = "shc_15.png",
            lightedImage = "shc_10.png",
        },
    }

    self.mTabButton = {}
    for i, v in ipairs(btnInfo) do
        self.mTabButton[i] = ui.newButton{
            normalImage  = v.normalImage,
            lightedImage = v.lightedImage,
            position     = cc.p(leftTopPos.x + 70 + (i - 1) * 140, middlePos.y + 255),
            clickAction  = function()
                self:setType(i)
            end,
        }
        self.mBgSprite:addChild(self.mTabButton[i])

        local btnBg = ui.newSprite("shc_16.png")
        btnBg:setPosition(cc.p(42, 40))
        self.mTabButton[i]:addChild(btnBg, -1)
    end

    self.mOpactiyNodeList = {}
    --------------------------------------------
    -- "文字"
    local text = {
        [1] = {
            text   = string.format(TR("充值最高可获{E71312}双倍%s"), GetResourceName(ResourcetypeSub.eDiamond)),
            pos    = cc.p(middlePos.x + 200, middlePos.y + 170),
            size   = 42,
            color  = ColorList.ccGold,
            anchor = cc.p(0.5, 0.5)
        },
        [2] = {
            text  = string.format(TR("充值达到 %s 元即可获得价值"), 8888),
            pos   = cc.p(middlePos.x + 200, middlePos.y + 120),
            color = cc.c3b(0xF5, 0xC5, 0x35),
        },
        [3] = {
            text   = string.format("8888%s", GetResourceName(ResourcetypeSub.eDiamond)),
            pos    = cc.p(middlePos.x + 188, middlePos.y + 70),
            color  = ColorList.ccPurple,
            anchor = cc.p(1, 0.5),
        }
    }
    for k, v in pairs(text) do
        local label = ui.newLabel{
            text         = v.text,
            x            = v.pos.x,
            y            = v.pos.y,
            size         = v.size or 35,
            color        = v.color,
            font         = _FONT_PANGWA,
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
            outlineSize  = 2,
        }
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end

        self.mBgSprite:addChild(label)
        table.insert(self.mOpactiyNodeList, label)
        label:setOpacity(0)

        self.mLabels[k] = label
    end

    -------------------------------------------------
    -- "图"
    local spr = {
        [1] = {
            img = "shc_9.png", -- "半妖首充"
            pos = cc.p(middlePos.x + 200, middlePos.y + 245),
        },
        [2] = {
            opacity = true,
            img     = "shc_2.png", -- "霸气首充大礼包"
            pos     = cc.p(middlePos.x + 310, middlePos.y + 70),
        },
    }
    for k, v in pairs(spr) do
        local sprite = cc.Sprite:create(v.img)
        sprite:setPosition(v.pos)

        if v.opacity then
            table.insert(self.mOpactiyNodeList, sprite)
            sprite:setOpacity(0)
        end
        self.mBgSprite:addChild(sprite)
        self.mImages[k] = sprite
    end

    -- 初始化大小
    self.mImages[1]:setScale(0)
end

local function firstRechargePrice(prices, key)
    local fallback = { [6] = 20000, [30] = 50000, [98] = 100000 }
    return tonumber(prices and (prices[tostring(key)] or prices[key])) or fallback[key] or 0
end

function FirstRechargeLayer:setType(index)
    if self.mChargeNums == nil or not self.mChargeStatus or not self.mBtnGet then
        return
    end
    -- 界面显示
    self:setUI(ChargeConfig.items[index], self.mUiInfo[index], nil, self.mChargeStatus[index])

    -- tab按钮显示
    if self.mHighlightedIndex then
        self.mTabButton[self.mHighlightedIndex]:setHighlighted(false)
    end
    self.mTabButton[index]:setHighlighted(true)
    self.mHighlightedIndex = index

    -- 充值按钮显示
    if self.mChargeStatus[index] == 2 then
        self.mBtnGet:setTitleText("Đã gửi quà")
    elseif self.mChargeStatus[index] == 0 then
        self.mBtnGet:setTitleText(TR("立即充值"))
    elseif self.mChargeStatus[index] == 1 then
        self.mBtnGet:setTitleText(TR("立即领取"))
    end
    self.mBtnGet.effect:setVisible(self.mChargeStatus[index] ~= 2)
end

function FirstRechargeLayer:setUI(model, uiInfo, rechargeInfo, chargeStatus)
    -- 背景图
    local shareTextureCache = cc.Director:getInstance():getTextureCache()
    self.mBgSprite:setTexture(shareTextureCache:addImage(uiInfo.bg))

    -- label
    local curCharge = self.mChargeNums
    local needCharge = firstRechargePrice(self.mTierPricesVnd, tonumber(uiInfo.chargeNum))
    local tempCount = needCharge - curCharge
    if chargeStatus == 2 then
        self.mLabels[2]:setString("Quà đã được gửi vào khu quà")
    elseif tempCount <= 0 then
        self.mLabels[2]:setString("Đã đạt mốc nạp")
    else
        local formatted = tostring(tempCount):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
        self.mLabels[2]:setString(string.format("Nạp thêm %sđ nữa để nhận quà", formatted))
    end
    self.mLabels[3]:setString(string.format("%s%s", uiInfo.diamond, GetResourceName(ResourcetypeSub.eDiamond)))

    -- title
    self.mImages[1]:setTexture(shareTextureCache:addImage(uiInfo.title))

    -------------------------------------------------
    -- 奖励
    if self.mListView then
        self.mListView:removeFromParent()
    end
    self.mListView = self:createRewardsList(model)
    self.mListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mListView:setPosition(middlePos.x + 200, middlePos.y - 82)
    self.mBgSprite:addChild(self.mListView)

    self:doActions()
end

function FirstRechargeLayer:doActions()
    self.mImages[1]:setScale(0)
    self.mImages[1]:runAction(cc.Sequence:create(
        cc.EaseBackOut:create(cc.ScaleTo:create(0.3, 1))
    ))

    for _, v in pairs(self.mOpactiyNodeList) do
        v:setOpacity(0)
        v:runAction(cc.FadeIn:create(0.4))
    end
end

function FirstRechargeLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        -------------------------------------------------
        --充值按钮
        self.mBtnGet = ui.newButton({
            normalImage = "shc_4.png",
            text        = TR("立即充值"),
            position    = ccp(middlePos.x + 200, middlePos.y - 265),
            fontSize    = 28,
            outlineColor= ColorList.ccOutline,
            clickAction = handler(self, self.onBtnClicked),
        })
        self.mBgSprite:addChild(self.mBtnGet)

        self.mBtnGet.effect = ui.newEffect{
            parent      = self.mBtnGet,
            effectName  = "effect_ui_shouchong",
            position    = cc.p(self.mBtnGet:getContentSize().width * 0.5, self.mBtnGet:getContentSize().height * 0.5),
            loop        = true,
            endRelease  = false,
            endListener = nil
        }

        --首冲按钮
        local scale = self.mBtnGet:getScale()
        self.mBtnGet:setScale(0)
        self.mBtnGet:runAction(cc.EaseBackOut:create(cc.ScaleTo:create(0.3, 1)))

        -------------------------------------------------
        -- 添加樱花效果
        local fromPosY = bgSize.height - (bgSize.height - display.top) / 2
        local quad = cc.ParticleSystemQuad:create("effect_particle_yinghua1.plist")
        quad:setSourcePosition(cc.p(bgSize.width / 2, fromPosY))
        quad:setPosVar(cc.p(bgSize.width / 2, 0))
        quad:setPosition(0, 0)
        quad:setStartSize(24 * Adapter.HeightScale)
        quad:setStartSizeVar(8 * Adapter.HeightScale)
        quad:setEndSize(15 * Adapter.HeightScale)
        quad:setEndSizeVar(0 * Adapter.HeightScale)
        quad:resetSystem()
        self.mBgSprite:addChild(quad)

        local vipPrivilegeBtn = ui.newButton{
            normalImage = "c_77.png",
            text        = TR("会员特权"),
            position    = cc.p(middlePos.x + 460, middlePos.y + 225),
            clickAction = function()
                cc.Director:getInstance():pushScene(require("Store.VipPrivilegeScene").new())
            end,
        }
        self.mBgSprite:addChild(vipPrivilegeBtn)

        self.mOnEnterTransitionFinished = true
    end
end

function FirstRechargeLayer:createRewardsList(model)
    local rewards = AnalysisStrResList(model.rewardResouceList)

    local list = cc.Node:create()
    list:setCascadeOpacityEnabled(true)

    local cardNodes = {}

    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    local res = card:setEmpty({CardShowAttr.eName}, "c_5.png", "shc_5.png")
    res[CardShowAttr.eName].label:setString(TR("钻石翻倍"))
    res[CardShowAttr.eName].label:setColor(ColorList.ccOranger)
    ui.newEffect({
        parent     = card,
        effectName = "effect_ui_dapeikuang_tishi",
        position   = cc.p(45, 45),
        loop       = true,
        endRelease = true,
    })

    cardNodes[1] = card

    -- 不显示数量的道具
    local donotShowNum = {
        [13011320] = 1,
        [13031320] = 1,
        [16030006] = 1,
        [16030008] = 1,
    }

    for _, v in ipairs(rewards) do
        -- 卡牌
        v.num = v.num or v.count
        v.cardShowAttrs = {
            CardShowAttr.eBorder,
            CardShowAttr.eName,
        }
        if not donotShowNum[v.modelId] then
            table.insert(v.cardShowAttrs, CardShowAttr.eNum)
        end
        v.isTouch = true
        v.resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub
        local card = createCardNode(v)
        table.insert(cardNodes, card)

        -- 装备 “飞来骨” 显示特效
        if v.modelId == 13010423 then
            ui.newEffect({
                parent     = card,
                effectName = "effect_ui_dapeikuang_tishi",
                position   = cc.p(45, 45),
                loop       = true,
                endRelease = true,
            })
        end
    end

    local colCount = (#cardNodes > 8) and 5 or 4
    if colCount == 5 then
        for _, cn in ipairs(cardNodes) do
            cn:setScale(0.84)
        end
    end
    Ctrl.tableLayout({
        parent  = list,
        nodes   = cardNodes,
        col     = colCount,
        row     = 0,
        padding = colCount == 5 and {top= 0, right= 0, bottom= 28, left= 20} or {top= 0, right= 0, bottom= 35, left= 35},
    })

    --奖励列表
    for i, v in pairs(cardNodes) do
        local x, y = v:getPosition()
        v:setOpacity(0)
        if i <= colCount then
            v:setPosition(cc.p(-150, y))
        else
            v:setPosition(cc.p(1100, y))
        end
        v:runAction(cc.Spawn:create{
            cc.EaseBackOut:create(cc.MoveTo:create(0.7, cc.p(x, y))),
            cc.FadeIn:create(0.3),
        })
    end

    return list
end

-- 点击按钮
function FirstRechargeLayer:onBtnClicked()
    if self.mChargeStatus[self.mHighlightedIndex] == 2 then    -- "已领取"
        ui.showFlashView{parent = self, text = TR("无法重复领取")}
    elseif self.mChargeStatus[self.mHighlightedIndex] == 0 then    -- "立即充值"
        local director = cc.Director:getInstance()
        local scene = require("Store.RechargeScene").new(function()
                director:popScene()
                self:requestInitData()
            end)
        director:pushScene(scene)
    elseif self.mChargeStatus[self.mHighlightedIndex] == 1 then
        if checkBagSpace() == true then
            -- 请求领取奖励
            LoadingWait:begin(self)
            HttpRequest("PlayerCharge", "DrawChargeBox", {ChargeConfig.items[self.mHighlightedIndex].num}, handler(self, self.responseGetReward))
        end
    end
end

function FirstRechargeLayer:responseGetReward(resutl)
    LoadingWait:ends()
    if resutl and resutl.Status == 0 then
        local bgSize = Ctrl.getImageSize("c_43.png")
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage         = "c_43.png",
            closeBtnImage   = "c_15.png",
            title           = TR("首充奖励"),
            middleBtnTitle  = TR("确定"),
        })
        self:addChild(messageBoxLayer)
        messageBoxLayer:showGetGameResoureList(resutl.Value.BaseGetGameResourceList)

        -- 设置为已领取
        self.mChargeStatus[self.mHighlightedIndex] = 2
        self:setType(self.mHighlightedIndex)
    end
end
--[[
--请求玩家是否已经领取首充奖励
-- ]]
function FirstRechargeLayer:requestInitData()
    LoadingWait:begin(self:getParent())
    HttpRequest("PlayerCharge", "ChargeInfo", nil, handler(self, self.responseInitData))
end

function FirstRechargeLayer:responseInitData(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        local function tryRefreshView()
            if not self.mOnEnterTransitionFinished then
                self:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.1),
                    cc.CallFunc:create(tryRefreshView)
                ))
            else
                local tempList = {}
                for _, num in pairs(result.Value.DrawNums or {}) do -- 再遍历已领取的条目，状态标记为2
                    tempList[tonumber(num)] = 2
                end

                self.mChargeStatus = {}
                local viewIndex
                for i, item in ipairs(ChargeConfig.items) do
                    local key = tonumber(item.num)
                    local needCharge = firstRechargePrice(self.mTierPricesVnd, key)
                    local tempState = tempList[key] or (self.mChargeNums < needCharge and 0 or 1)
                    self.mChargeStatus[i] = tempState
                    if tempState ~= 2 and not viewIndex then
                        viewIndex = i
                    end
                end
                self:setType(viewIndex or 1)
            end
        end
        self.mChargeNums = tonumber(result.Value.PaidVnd) or 0
        self.mTierPricesVnd = result.Value.TierPricesVnd
        tryRefreshView()
    end
end
return FirstRechargeLayer
