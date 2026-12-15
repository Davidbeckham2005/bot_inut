--[[
    文件名：StoreScene.lua
	描述：商城主场景页
	创建人：shuaixitao
	创建时间：2014.04.16
-- ]]

require("Config.HeroRecruitModel")
require("Config.GoodsModel")
require("Config.VipBuyLimitModel")
local control = require("Common.Ctrl")

local USER_VIEW_VIP_GIFT_COUNT = 20
local scheduler = cc.Director:getInstance():getScheduler()
local BatchRecruitLayer = require("Store.BatchRecruitLayer")
local CardNode = require("Common.CardNode")

local Tag_VipGift_RedDot = 1011

local PageType = {
    props = 2,
    giftBag = 3,
}

local StoreScene = class("StoreScene", function()
    return ui.newScene("StoreScene")
end)

function StoreScene:ctor(pageType, onCloseCallback)

    self.mAnimate = true
    self.mCurrentPage = 0
    self.mPropsList = {}
    self.mVipGiftList = {}
    self.mPageButtonList = {}

    self:initPagesList()
    --- 父背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "sc_1.jpg",
        title = "",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction=function()
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
    end})
    self:addChild(self.mBkgLayer)
    self.mParentLayer = self.mBkgLayer:getBackgroundSprite()
    --- 创建UI界面
    self:createUI()
end

function StoreScene:initPagesList()
    self.mPageList = {
        {
            type = PageType.props,
            text = TR("道具"),
            pos = cc.p(367, 680)
        }

    }
    local vipBag = {
        type = PageType.giftBag,
        text = TR("会员礼包"),
        pos = cc.p(550, 680)
    }
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
        table.insert(self.mPageList, vipBag)
    end
end


--[[  遮罩动画
parmas.parent   父节点
parmas.maskSprite  蒙版
parmas.lightSprite  刀光
parmas.fromPos      刀光开始位置
parmas.toPos        刀光结束位置
parmas.time         移动时间
parmas.callback     回调函数
parmas.rotation     高光图旋转
]]
local function showChargeMaskEffect(parmas)
    local clippingNode = cc.ClippingNode:create()
    clippingNode:setAlphaThreshold(0.5)
    parmas.parent:addChild(clippingNode)


    local blade1 = cc.Sprite:create(parmas.maskSprite)
    blade1:setPosition(0, 0)
    clippingNode:setStencil(blade1)

    --
    local light1 = cc.Sprite:create(parmas.lightSprite)
    clippingNode:addChild(light1)

    if parmas.rotation then
        light1:setRotation(parmas.rotation)
    end

    local posx, posy = blade1:getPosition()
    local actionArray = {
        cc.CallFunc:create(function() light1:setPosition(parmas.fromPos) end),
        cc.MoveTo:create(parmas.time, parmas.toPos),
        cc.CallFunc:create(function()
            if parmas.callback then parmas.callback() end
        end),
        cc.DelayTime:create(1.3),
    }
    light1:runAction(cc.RepeatForever:create(cc.Sequence:create(actionArray)))

    return clippingNode
end

function StoreScene:createUI()

    local bkgSprite = cc.Sprite:create("sc_31.png")
    bkgSprite:setPosition(cc.p(630, 400))
    self.mParentLayer:addChild(bkgSprite)

    --- 充值按钮(页面全局)
    self.mButtonRecharge = ui.newButton({
        normalImage = "c_77.png",
        text = TR("立即充值"),
        fontSize = 26,
        position = cc.p(864, 680),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 197 then-- 箭头指向“立即充值”按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            game.replaceScene(require("Store.RechargeScene").new(function()
                game.replaceScene(require("Store.StoreScene").new(), "CCtransitionCrossFade", 0.15)
            end
            ))
        end
    })
    self.mParentLayer:addChild(self.mButtonRecharge)

    ui.newEffect({
        parent = self.mButtonRecharge,
        effectName = "effect_ui_baoxiangxingxing",
        animation = "zhong",
        loop = true,
        position = cc.p(75, 21),
        endRelease = true,
    })

    local clip1 = showChargeMaskEffect({
            parent = self.mButtonRecharge,
            maskSprite = "effect_ui_zhezhao.png",
            lightSprite = "effect_ui_baiguang.png",
            rotation = 30,
            fromPos = cc.p(-100, 0),
            toPos = cc.p(100, 0),
            time = 1.7,
            callback = function()
                --self:showStarAnim({star1, star2, star3})
            end
        })
    clip1:setPosition(81, 30)

    --- 创建PageTab按钮
    self:createPagesButton()

    self:createListView()
end

function StoreScene:createPagesButton()

    for i = 1, table.maxn(self.mPageList) do
        local pageInfo = self.mPageList[i]
        local pButton = ui.newButton({
            normalImage = "c_10.png",
            lightedImage = "c_9.png",
            text = pageInfo.text,
            fontSize = 26,
            position = pageInfo.pos,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            titlePosRateY = 0.45,
            clickAction = function()
                self:setCurrentPage(pageInfo.type)
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 200 then -- 箭头指向VIP页签
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
            end
        })
        pButton.pageType = pageInfo.type
        self.mParentLayer:addChild(pButton)

        if pageInfo.type == PageType.giftBag then
            local tempSprite, tempLabel = ui.createBubble({
                hintStr = "",
                needFlash = true,
            })
            tempSprite:setVisible(false)
            tempSprite:setTag(Tag_VipGift_RedDot)
            tempSprite:setPosition(cc.p(138,55))
            pButton:addChild(tempSprite)
        end
        table.insert(self.mPageButtonList, pButton)

        --- 缓存vip礼包页签按钮，用于新手引导
        if pageInfo.type == PageType.giftBag then
            self.mVipGiftBtn = pButton
        end
    end
end

function StoreScene:onEnterTransitionFinish()
    self:setCurrentPage(PageType.props)
	self:refreshRedDot()
    -- 执行该页面的新手引导
    self:executeGuide()
end

function StoreScene:setCurrentPage(type)
    if self.mCurrentPage == type then
        print("then same page,return")
        for _, button in pairs(self.mPageButtonList) do
            if  button.pageType == type then
                button:setHighlighted(true)
                return
            end
        end
    end

    self.mCurrentPage = type
    for _, button in pairs(self.mPageButtonList) do
        button:setHighlighted(button.pageType == type)
    end
    self.mListView:setTouchEnabled(true)
    self.mListViewOffset = 0
    if  self.mCurrentPage == PageType.props then
        self:requestPropsList()
    elseif self.mCurrentPage == PageType.giftBag then
        self:requestVipGiftList()
    end

end

-----------------------------------------------------
---private
-----------------------------------------------------
function StoreScene:createListView()

    local leftIcon = cc.Sprite:create("c_59.png")
    leftIcon:setPosition(cc.p(267,428))
    self.mParentLayer:addChild(leftIcon,2)

    local rightIcon = cc.Sprite:create("c_29.png")
    rightIcon:setPosition(cc.p(980,428))
    self.mParentLayer:addChild(rightIcon,2)

    self.mListView = ui.newListView({
        direction= "horizontal", --“vertical"
        viewSize= cc.size(690, 480),
        margin= 1,
        itemSize= cc.size(230, 480),
        cellHandler= function(...)
            if self.mCurrentPage == PageType.props then
                self:createPropsItem(...)
            elseif self.mCurrentPage == PageType.giftBag then
                self:createVipGiftBagItem(...)
            end
        end,
    })
    self.mListView:setPosition(cc.p(282, 160))
    self.mParentLayer:addChild(self.mListView, 1)
end

function StoreScene:refreshListView()
    if not self.mListView then
        print("NOT ListView, return ")
        return
    end
    local dataset = nil
    self.mListView:removeAllChildren()
    self.mListView:setTouchEnabled(true)
    if  self.mCurrentPage == PageType.props then
        dataset = control.slice(self.mPropsList, 2)
    elseif self.mCurrentPage == PageType.giftBag then
        dataset = self.mVipGiftList
        if table.maxn(dataset) <= 0 then
            self.mListView:setTouchEnabled(false)
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                text = TR("已经没有会员礼包了"),
                size = 36,
                outlineSize = 3,                  
                needOutLine = true,
                font = _FONT_PANGWA,
            })
            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(self.mListView:getContentSize().width * 0.5,self.mListView:getContentSize().height * 0.5)
            self.mListView:addChild(sprite)
        end
    end
    self.mListView:reloadData(dataset)
    -- if self.mListViewOffset then
    --     self.mListView:getInnerContainer():setPosition(cc.p(self.mListViewOffset, 0))
    -- end
end

--- 创建物品购买页面
function StoreScene:createPropsItem(parent, i, props, nextcall)
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(cc.size(230, 480))
    lvItem:setPosition(0,0)
    parent:addChild(lvItem)

    for k = 1, table.maxn(props) do
        local tempProps = props[k]
        local goodsModel = GoodsModel.items[tempProps.GoodsModelId]
        tempProps.GoodsModel = goodsModel

        local cardButton = ui.newButton({
            normalImage = "sc_24.png",
            position = cc.p(115, 360 - (k - 1) * 240),
            clickAction = function()
                local vip = self:getNeedVipLv(tempProps.GoodsModelId)
                if vip >= 0 then
                    local palyer = NetworkResData:getPlayerInfo()
                    if palyer.Vip < vip  then
                        self:addChild(require("Store.RechargeHintLayer").new())
                        return
                    end
                end
                if self:isNotReachMaxBuyNum(tempProps.MaxNum, tempProps.Num, 1) == true then
                    self.mCurGoodsId = tempProps.GoodsModelId
                    self.mSelGoodsData = clone(tempProps)
                    self:addChild(require("Store.GoodsPurchaseLayer").new(tempProps, handler(self, self.requestBuyProps)))
                end
                self.mListViewOffset = self.mListView:getInnerContainer():getPositionX()
            end
        })
        lvItem:addChild(cardButton)

        -- 道具名称
        local lblPropsName = ui.newLabel({
            text = goodsModel.name,
            x = 105,
            y = 190,
            font = _FONT_TITLE,
            size = 25,
            color = GetColorByQuality(goodsModel.quality, 1),
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
            needOutLine  = true,
        })
        cardButton:addChild(lblPropsName)

        local propsBkg = cc.Sprite:create("sc_23.png")
        propsBkg:setPosition(cc.p(105, 118))
        cardButton:addChild(propsBkg)

        local cardIcon = CardNode.new({isBigCard = false,isTouchEnabled = false})
        cardIcon:setGoods({GoodsModelId = tempProps.GoodsModelId})
        cardIcon:setPosition(cc.p(84, 80))
        propsBkg:addChild(cardIcon)

        local buyHintStr = ""
        if  tempProps.MaxNum < 0 then
            buyHintStr = TR("无限购")
        else
            buyHintStr = string.format(TR("今日可购:%d"), tempProps.MaxNum - tempProps.Num)
        end
        local maxBuyCountLabel = ui.newLabel({
            text = buyHintStr,
            size = 19,
            color = ColorList.ccBlack
        })
        maxBuyCountLabel:setPosition(cc.p(108, 55))
        cardButton:addChild(maxBuyCountLabel)

        local iconSprite = cc.Sprite:create(GetPlayerAttrImage(tempProps.SellTypeId))
        iconSprite:setPosition(cc.p(90, 20))
        cardButton:addChild(iconSprite)

        local lableBkg = ui.newLabel({
            text = string.format("%d", tempProps.CurrPrice),
            size = 24,
            color = ColorList.ccWhite,-- cc.c3b(0x8d, 0xe4, 0xff),
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
            needShadow  = true,
        })
        lableBkg:setPosition(cc.p(55, 20))
        iconSprite:addChild(lableBkg)
    end
end

--- 创建礼包的预览列表
--[[
-- 参数
    goodsModelId: 礼包的模型Id
    listSize: 列表的显示大小
 ]]
function StoreScene:createGiftPreviewList(goodsModelId, listSize)
    if not goodsModelId or not listSize then
        return
    end
    local tempList = GoodsOutputRelation.items[goodsModelId]
    if not tempList or #tempList == 0 then
        return
    end

    local tempListView = ccui.ListView:create()
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setBounceEnabled(true)
    tempListView:setContentSize(listSize)

    local tempCellSize = cc.size(listSize.width, 30)
    -- 创建列表中的条目
    for index = 1, #tempList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(tempCellSize)
        tempListView:pushBackCustomItem(lvItem)

        -- 创建产出物品的卡牌
        local tempCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = false,
        })
        local tempItem = tempList[index]
        tempCard:setCardData({
            modelId = tempItem.outputModelID,
            resourceTypeSub = tempItem.outputTypeID,
            num = tempItem.outputNum,
            cardShowAttrs = {CardShowAttr.eBorder }
        })
        tempCard:setScale(0.3)
        tempCard:setPosition(cc.p(25, tempCellSize.height / 2))
        lvItem:addChild(tempCard)

        -- 创建产出物品的名称和数量
        local tempLabel = ui.newLabel({
            text = GetResourceName(tempItem.outputTypeID, tempItem.outputModelID) .. " X " .. tostring(tempItem.outputNum),
            font = _FONT_DEFAULT,
            size = 20,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
            color = ColorList.ccPurple,
            -- needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(45, tempCellSize.height / 2))
        lvItem:addChild(tempLabel)
    end

    return tempListView
end

--- 创建VIP礼包
function StoreScene:createVipGiftBagItem(parent, i, giftData, nextcall)
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(cc.size(230, 460))
    lvItem:setPosition(0,0)
    parent:addChild(lvItem)

    local palyer = NetworkResData:getPlayerInfo()
    local goodsModel = GoodsModel.items[giftData.GoodsModelId]
    giftData.GoodsModel = goodsModel

    -- cell的背景图
    local tempBgSprite = cc.Sprite:create("sc_28.png")
    tempBgSprite:setCascadeOpacityEnabled(true)
    tempBgSprite:setPosition(cc.p(115, 240))
    lvItem:addChild(tempBgSprite)

    -- 礼包的名称
    local lblPropsName = ui.newLabel({
        text = goodsModel.name,
        x = 105,
        y = 420,
        font = _FONT_TITLE,
        size = 26,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
        color = GetColorByQuality(goodsModel.quality, 1),
        outlineColor = ColorList.ccOutline,
        needOutLine  = true,
    })
    tempBgSprite:addChild(lblPropsName)

    -- 创建礼包卡牌
    local giftCard = CardNode.new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback = function()
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 201 then -- 箭头指向VIP1的礼包图标
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束
            local vip = self:getNeedVipLv(giftData.GoodsModelId)
            self:addChild(require("Store.VipGiftPreviewLayer").new(vip, giftData.GoodsModelId))
        end
    })
    giftCard:setCardData({
        isBigCard = false, resourceTypeSub = goodsModel.typeID,modelId = goodsModel.ID,
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum}
    })
    giftCard:setScale(1.2)
    giftCard:setPosition(cc.p(115, 350))
    lvItem:addChild(giftCard)
    --- 缓存查看礼包信息按钮， 用于新手引导
    giftData.giftPreviewBtn = giftCard

    -- 创建礼包中包含的物品列表
    local tempListView = self:createGiftPreviewList(goodsModel.ID, cc.size(200, 90))
    if tempListView then
        tempListView:setPosition(cc.p(20, 175))
        lvItem:addChild(tempListView)
    end

    -- "立即购买" 或 “已经购买” 按钮
    local btnImage = "c_84.png"
    local buyEnabled = true
    local btnText = TR("立即购买")
    local txtColor = ColorList.ccWhite
    local txtOutline = ColorList.ccOutline
    if giftData.MaxNum > 0 and giftData.MaxNum - giftData.Num == 0 then
        btnText = TR("已经购买")
        btnImage = "c_7.png"
        buyEnabled = false
        txtColor = cc.c3b(0xA8, 0xA8, 0xA8)
        txtOutline = nil
    end
    local vip = self:getNeedVipLv(giftData.GoodsModelId)
    if buyEnabled and palyer.Vip >= vip then
        btnImage = "c_7.png"
    end
    local btnBuyProps = ui.newButton({
        normalImage = btnImage,
        position = cc.p(115, 50),
        text = btnText,
        fontSize = 24,
        textColor = txtColor,
        outlineColor =txtOutline,
        clickAction = function()
            if buyEnabled == false then
                return
            end
            local palyer = NetworkResData:getPlayerInfo()
            local vip = self:getNeedVipLv(giftData.GoodsModelId)
            if vip >= 0 then
                local fmt1, curVip, targetVip
                if palyer.Vip >= SUPER_VIP_LEVEL then
                    fmt1 = TR("当前是超级会员%d,")
                    curVip = palyer.Vip - SUPER_VIP_LEVEL + 1
                else
                    fmt1 = TR("当前是会员%d,")
                    curVip = palyer.Vip
                end

                if vip >= SUPER_VIP_LEVEL then
                    fmt2 = TR("需要超级会员%d才能购买")
                    targetVip = vip - SUPER_VIP_LEVEL + 1
                else
                    fmt2 = TR("需要会员%d才能购买")
                    targetVip = vip
                end
                if palyer.Vip < vip  then
                    ui.showFlashView({
                        parent = self, image = nil,
                        text = string.format(fmt1 .. fmt2, curVip, targetVip)
                    })
                    return
                end
            end
            local res = self:isResourceEnough(giftData.SellTypeId, giftData.CurrPrice)
            if res == false then
                return
            end
            self.mBuyVipGiftId = giftData.GoodsModelId
            self:requestBuyVipGift(giftData.GoodsModelId)
            --self.mListViewOffset = self.mListView:getInnerContainer():getPositionX()
        end
    })
    btnBuyProps:setTouchEnabled(buyEnabled)
    lvItem:addChild(btnBuyProps)

    -- 显示原价的Label
    local lblInitPrice = ui.newLabel({
        text = string.format(TR("{43fef1}原价:{%s}{000000}%d"),GetPlayerAttrImage(giftData.SellTypeId), giftData.InitPrice),
        size = 25,
        color = ColorList.ccWhite,
        --outlineColor = ColorList.ccOutline,
        --needShadow  = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    lblInitPrice:setPosition(cc.p(105, 125))
    tempBgSprite:addChild(lblInitPrice)
    -- 原价上的横线
    local tempImage = cc.Sprite:create("sc_13.png")
    tempImage:setPosition(cc.p(5,0))
    lblInitPrice:addChild(tempImage)

    -- 显示现价的Lable
    local lblCurPrice = ui.newLabel({
        text = string.format(TR("{f9ef2b}现价:{%s}{f9ef2b}%d"),GetPlayerAttrImage(giftData.SellTypeId), giftData.CurrPrice),
        size = 25,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needShadow  = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    lblCurPrice:setPosition(cc.p(105, 90))
    tempBgSprite:addChild(lblCurPrice)
end


function StoreScene:runOpenAction(container, nextcall)
    local x, y = container:getPosition()
    container:setCascadeOpacityEnabled(true)
    container:setOpacity(0)
    container:setPosition(x-400, y)
    container:runAction(cc.Sequence:create({
        cc.Spawn:create({
            cc.MoveTo:create(0.06, cc.p(x+10, y)),
            cc.FadeTo:create(0.06, 255),
            cc.Sequence:create({cc.DelayTime:create(0.03), cc.CallFunc:create(nextcall)}),
        }),
        cc.MoveTo:create(0.04, cc.p(x, y)),
    }))
end


function StoreScene:getHeroRecruitConsumeByType(type)
    for k,v in pairs(HeroRecruitModel.items) do
        if k == type then
            local retsList = AnalysisStrResList(v.recruitUse)
            return  retsList[1]
        end
    end
end

function StoreScene:updateLayer()
    --- 刷新Layer信息
    print("updateLayer")
    self:refreshListView()
    self.mBkgLayer:refreshPlayerAttrs()
end

function StoreScene:getNeedVipLv(goodsId)
    local needVip = -1
    local vipList = {}
    for _, typeList in pairs(VipBuyLimitModel.items) do
        for _, resList in pairs(typeList) do
            local goods = resList[goodsId]
            if goods then
                table.insert(vipList, goods)
            end
        end
    end
    if table.maxn(vipList) > 0 then
        table.sort(vipList, function(a, b) return a.LV < b.LV end)
        needVip = vipList[1].LV
    end

    return needVip
end

function StoreScene:updateVipGiftList()
    dump("updateVipGiftList")
    for i  = 1, table.maxn(self.mVipGiftList) do 
        if self.mVipGiftList[i].GoodsModelId == self.mBuyVipGiftId then
            table.remove(self.mVipGiftList, i)
            return
        end
    end
end

function StoreScene:updatePropsList(props)
    for _, v in pairs(self.mPropsList) do
        if v.GoodsModelId == props.GoodsModelId then
            v.Num = props.Num
            v.CurrPrice = props.CurrPrice
            break
        end
    end
end

function StoreScene:isResourceEnough(sellTypeId, currPrice, count)
    local number = count or 1

    local player = NetworkResData:getPlayerInfo()
    if sellTypeId == ResourcetypeSub.eDiamond then
        if  (currPrice * number) > player.Diamond then
            self:addChild(require("Store.RechargeHintLayer").new())
            return false
        end
    elseif sellTypeId == ResourcetypeSub.eGold then
        if  (currPrice * number) > player.Gold then
            showGoldNotEnough()
            return false
        end
    end
    return true
end

function StoreScene:isNotReachMaxBuyNum(maxNum, curNum, count)
    --- maxNum < 0 ,表达没有购买限制
    if  maxNum < 0 then return true end
    if curNum + count > maxNum then
        ui.showFlashView({
            parent = self, image = nil,
            text = TR("今天购买数量已经达到上限，请明日再来！")
        })
        return false
    end
    return true
end

function StoreScene:refreshRedDot()
    print("refreshRedDot")
    for _, v in pairs(self.mPageButtonList) do
        local redDot = v:getChildByTag(Tag_VipGift_RedDot)
        if redDot then
            local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eStoreGiftBag)
            local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eStoreGiftBag)
            local isDotVisible = isOpen and (tempCount == -1 or tempCount > 0)
            redDot:setVisible(isDotVisible)
            break
        end
    end
end

-- 根据当前VIP等级过滤礼包
function StoreScene:showVipGifFilter(vipGiftList)
    local function getVipGiftLv(modelId)
        for k, v in pairs(VipModel.items) do
            if v.vipGoodsModelID == modelId then
                return v.LV
            end
        end
    end

    local viewVipGiftList = {}
    local vipLv = NetworkResData:getPlayerInfo().Vip

    for i = 1, table.maxn(vipGiftList) do
        local item = vipGiftList[i]
        item.Lv = getVipGiftLv(item.GoodsModelId)
        if item.Lv <= (vipLv + USER_VIEW_VIP_GIFT_COUNT) then
            if item.Num == 0 then
                table.insert(viewVipGiftList, item)
            end
        end
    end
    return viewVipGiftList
end

 -----------------------------------------------------
 ---网络请求和响应
 -----------------------------------------------------
 --- 请求道具礼包列表
 function StoreScene:requestPropsList()
     LoadingWait:begin(self)
     HttpRequest("ShopGoods", "ShopGoodsList",{}, handler(self, self.responsePropsList))
 end
 function StoreScene:responsePropsList(response)
    LoadingWait:ends()
     if response.Status == 0 then
         self.mPropsList = clone(response.Value)
         self:refreshListView()
     end
 end

---购买道具请求
 function StoreScene:requestBuyProps(count)
     --[[@参数顺序说明:
     --   Int32: 物品模型Id
          Int32:购买数量
      ]]
     local res = self:isResourceEnough(self.mSelGoodsData.SellTypeId, self.mSelGoodsData.CurrPrice, count)
     if res == true then
         if self:isNotReachMaxBuyNum(self.mSelGoodsData.MaxNum, self.mSelGoodsData.Num, count) == true then
            LoadingWait:begin(self)
            self.mBuyGoodsCount = count
            HttpRequest("ShopGoods", "BuyGoods",{self.mCurGoodsId, count}, handler(self, self.responseBuyProps))
         end
     end
 end
function StoreScene:responseBuyProps(response)
    LoadingWait:ends()
    if response.Status == 0 then
        --self.mTableViewOffset = self.mTableView:getContentOffset()
        local goodsModel = GoodsModel.items[response.Value.GoodsModelId]
        local hintStr = string.format(TR("成功购买%d 个 %s"), self.mBuyGoodsCount, goodsModel.name)
        ui.showFlashView({parent = self, image = nil, text = hintStr})
        self:updatePropsList(response.Value)
        self.mBkgLayer:refreshPlayerAttrs()
        self:refreshListView()
    end
end

--- 请求VIP礼包列表
function StoreScene:requestVipGiftList()
    LoadingWait:begin(self)
    HttpRequest("ShopGift", "ShopGiftList",{}, handler(self, self.responseVipGiftList))
end
function StoreScene:responseVipGiftList(response)
    LoadingWait:ends()
    if response.Status == 0 then
        self.mVipGiftList = self:showVipGifFilter(response.Value)
        self:refreshListView()
    end
end

--- 请求购买VIP礼包
function StoreScene:requestBuyVipGift(goodsId)
    --[[@参数顺序说明:
    --   Int32: 礼包模型Id
         Int32:购买数量
     ]]
    LoadingWait:begin(self)
    HttpRequest("ShopGift", "BuyGift",{goodsId, 1}, handler(self, self.responseBuyVipGift))
end
function StoreScene:responseBuyVipGift(response)
    if response.Status == 0 then
        self:updateVipGiftList()
        self:refreshListView()
        self:requestGoodsUse(response.Value.BuyGiftRecord)
        self:refreshRedDot()
    else
        LoadingWait:ends()
    end
end

function StoreScene:requestGoodsUse(giftRecord)
    --[[@参数顺序说明:
        Guid: 道具类模型Id
        Int32: 道具实体Id
        Int32: 使用数量
     ]]
    local goods = NetworkResData:getGoodsItemByModelId(giftRecord.GoodsModelId)
    if goods[1] then
        HttpRequest("Goods", "GoodsUse", {goods[1].Id, goods[1].GoodsModelId, goods[1].Num}, 
            handler(self, self.responseGoodsUse))
    else
        LoadingWait:ends()
    end
end

function StoreScene:responseGoodsUse(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("礼包奖励"),
            --closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
            DIYUiCallback = function(target,BgSprite, mBgSize)

            end
        })
        messageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList)
        self:addChild(messageBoxLayer)
        self.mBkgLayer:refreshPlayerAttrs()
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function StoreScene:correctGuideEventId()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        local newEventId = eventId
        if eventId == 198 -- 无箭头提示
                or eventId == 199   -- 箭头指向充值界面右上角的关闭按钮
                or eventId == 200   -- 箭头指向VIP页签
                or eventId == 201 then -- 箭头指向VIP1的礼包图标
            if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                newEventId = 200
            else
                local guideMaxOrdinal = #GuideRelation.items[otherGuideId]
                GuideMng:setGuideOrdinal(otherGuideId, guideMaxOrdinal + 1)
                return
            end
        end
        if newEventId ~= eventId then
            GuideMng:setGuideOrdinalByEventId(otherGuideId, newEventId)
        end
    end
end

--- 执行该页面当前的引导步骤
function StoreScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    self.mListView:setTouchEnabled(false)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 196 -- 进入商城页面 无箭头提示
                or eventId == 197 -- 箭头指向“立即充值”按钮
                or eventId == 200 -- 箭头指向VIP页签
                or eventId == 201 then -- 箭头指向VIP1的礼包图标
            createGuideLayer(eventId)
            return
        end
    end

    self.mListView:setTouchEnabled(true)
    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function StoreScene:getGuideCrystalRect(eventId)
    if eventId == 196 then-- 进入商城页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 197 then -- 箭头指向“立即充值”按钮
        return getControlWorldSpaceRect(self.mButtonRecharge)
    elseif eventId == 200 then -- 箭头指向VIP页签
        return getControlWorldSpaceRect(self.mVipGiftBtn)
    elseif eventId == 201 then -- 箭头指向VIP1的礼包图标
        if #self.mVipGiftList > 0 then
            return getControlWorldSpaceRect(self.mVipGiftList[1].giftPreviewBtn)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function StoreScene:getClickRect(eventId)
    if eventId == 196 then-- 进入商城页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 197 then -- 箭头指向“立即充值”按钮
        return getControlWorldSpaceRect(self.mButtonRecharge)
    elseif eventId == 200 then -- 箭头指向VIP页签
        return getControlWorldSpaceRect(self.mVipGiftBtn)
    elseif eventId == 201 then -- 箭头指向VIP1的礼包图标
        if #self.mVipGiftList > 0 then
            return getControlWorldSpaceRect(self.mVipGiftList[1].giftPreviewBtn)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function StoreScene:nextStep(eventId, guideId)
    if eventId == 196 -- 进入商城页面 无箭头提示
            or eventId == 197 -- 箭头指向“立即充值”按钮
            or eventId == 200 -- 箭头指向VIP页签
            or eventId == 201 then -- 箭头指向VIP1的礼包图标
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return StoreScene
