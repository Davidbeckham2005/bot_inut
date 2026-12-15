--[[
    文件名：RechargeScene.lua
	描述：充值主页面
	创建人：shuaixitao
	创建时间：2014.07.16
-- ]]

require("Config.VipModel")
require("Config.GoodsOutputRelation")

local scheduler = cc.Director:getInstance():getScheduler()
local CardNode = require("Common.CardNode")
local calcUpdataVipLvExp
local calcReachVIPExp

local RechargeScene = class("RechargeScene", function()
    return ui.newScene("RechargeScene")
end)

local MODELID_VIP0 = 16010001

local function addVipExpTag()
end

function RechargeScene:initRechargeList()
    self.mRechargeList = {
        {type = 1, icon = "sc_7.png", value = "cz_32.png"},
        {type = 2, icon = "sc_8.png", value = "cz_33.png"},
        {type = 3, icon = "sc_9.png", value = "cz_34.png"},
        {type = 4, icon = "sc_9.png", value = "cz_35.png"},
        {type = 5, icon = "sc_9.png", value = "cz_36.png"},
        {type = 6, icon = "sc_9.png", value = "cz_37.png"},
        {type = 7, icon = "sc_9.png", value = "cz_38.png"},
        {type = 8, icon = "sc_9.png", value = "cz_39.png"},
        {type = 9, icon = "sc_9.png", value = "cz_40.png"},
    }
end

--[[
-- 参数
    callback: 关闭页面是通知调用者的回调函数
    defaultModuleSub: 页面左边部分默认显示页签的模块Id
 ]]
function RechargeScene:ctor(callback, defaultModuleSub)
    self.mDefaultModuleSub = defaultModuleSub

    self.mChargeTotalInfo = nil -- 玩家限时活动累计充值信息
    self.mChargeSingleInfo = nil -- 玩家限时活动单笔充值信息
    self.mChargeDaysInfo = nil -- 玩家限时活动累计充值天数信息
    self.mMonthCardInfo = nil -- 月卡购买信息

    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.mChargeInfoList = {}
    --- 因为有VIP0,所以最高VIP等级需要 -1
    self.mMaxVip = VipModel.items_count - 1

    self.mPlayerVipLv = NetworkResData:getPlayerInfo().Vip
    self.mCurSelVipLv = self.mPlayerVipLv + 1

    --- 父背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "sc_1.jpg",
        --title = "sc_17.png",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction=function()
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 199 then -- 箭头指向充值界面右上角的关闭按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束
            if callback then
                callback()
            else
                --关闭按钮执行不作同的操
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end})
    self:addChild(self.mBkgLayer)
    self.mParentLayer = self.mBkgLayer:getBackgroundSprite()

    self:initRechargeList()

    local titleSprite = cc.Sprite:create("sc_27.png")
    titleSprite:setPosition(cc.p(550, 715))
    self.mParentLayer:addChild(titleSprite)

    -- Nút mở nhanh trang Web Nạp VietQR (tiện lưu ảnh QR trên iOS/Android)
    local webNapBtn = ui.newButton({
        normalImage  = "c_8.png",
        text         = "Web Nạp QR",
        fontSize     = 20,
        textColor    = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        position     = cc.p(915, 715),
        clickAction  = function()
            local url = "https://inuyasha.onrender.com/nap.html"
            if self.mChargeInfoList and self.mChargeInfoList[1] and self.mChargeInfoList[1].WebTopupUrl and self.mChargeInfoList[1].WebTopupUrl ~= "" then
                url = self.mChargeInfoList[1].WebTopupUrl
            end
            local ok = false
            if cc.Application and cc.Application.getInstance then
                local app = cc.Application:getInstance()
                if app and type(app.openURL) == "function" then
                    ok = pcall(app.openURL, app, url)
                end
            end
            ui.showFlashView({ parent = self, text = ok and "Đang mở trang Web Nạp VietQR..." or ("Web Nạp: " .. url) })
        end,
    })
    webNapBtn:setScale(0.82)
    self.mParentLayer:addChild(webNapBtn, 5)
    --- 创建页面左边部分
    self:createLeftView()
    --- 创建页面右边部分
    self:createRightView()
end

function RechargeScene:onEnterTransitionFinish()
    self:requestGetChargeList()
    self.mRechargeLogList = LocalData:readRechargeLog()
    print("the recharge log list:", table.maxn(self.mRechargeLogList))
    if self.mRechargeLogList and table.maxn(self.mRechargeLogList) > 0 then
        self.mRetryLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                closeBtnImage = "c_15.png",
                content = TR("当前设备上有已经付款但处理失败的订单\n是否继续处理(无需付费)?"),
                title = TR("提 示"),
                leftBtnTitle = TR("取消"),
                rightBtnTitle = TR("确定"),
                leftBtnCallback = function()
                    self.mRetryLayer:removeFromParent()
                    self.mRetryLayer = nil
                end,
                rightBtnCallback = function()
                    self:retryRequestRecharege()
                    self.mRetryLayer:removeFromParent()
                    self.mRetryLayer = nil
                end
            })
        self:addChild(self.mRetryLayer)
    end

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

-- 创建页面的左半部分
function RechargeScene:createLeftView()
    local defaultIndex = 1

    local leftTabType = {  -- 页面左边部分页签的类型
        eVip = 1, -- Vip页签
        eRechargeTotal = 2, -- 累计充值
        eSingleRecharge = 3, -- 单笔充值
        eChargeDays = 4, -- 天数累计
        eMonthCard30 = 5, -- 30月卡
        eMonthCard50 = 6, -- 大月卡
        eLuckDraw = 7, -- 宝库抽奖
    }

    -- 页面左半部分页签信息
    self.mLeftTabInfoList = {}
    -- 判断是否开启VIP模块
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
        table.insert(self.mLeftTabInfoList, {moduleID = ModuleSub.eVIP, Name = "VIP", Type = leftTabType.eVip})

        if self.mDefaultModuleSub == ModuleSub.eVIP then
            defaultIndex = #self.mLeftTabInfoList
        end
    end

    -- 是否有30元月卡
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eMonthCard30) then
        table.insert(self.mLeftTabInfoList, {moduleID = ModuleSub.eMonthCard30, Name = "Thẻ Thường", Type = leftTabType.eMonthCard30})
        if self.mDefaultModuleSub == ModuleSub.eMonthCard30 then
            defaultIndex = #self.mLeftTabInfoList
        end
    end
    -- 是否有30元月卡
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eMonthCard50) then
        table.insert(self.mLeftTabInfoList, {moduleID = ModuleSub.eMonthCard50, Name = "Thẻ Chí Tôn", Type = leftTabType.eMonthCard50})
        if self.mDefaultModuleSub == ModuleSub.eMonthCard50 then
            defaultIndex = #self.mLeftTabInfoList
        end
    end

    ---- 获取限时活动相关的条目
    --local activityInfo = NetworkResData:getTimedActivityOpenInfo(true)
    ---- 是否有累计充值
    --if activityInfo[ModuleSub.eTimedChargeTotal] then
    --    for _, item in pairs(activityInfo[ModuleSub.eTimedChargeTotal]) do
    --        table.insert(self.mLeftTabInfoList, {Name = item.Name, Type = leftTabType.eRechargeTotal, ActivityId = item.ActivityId})
    --    end
    --    if self.mDefaultModuleSub == ModuleSub.eTimedChargeTotal then
    --        defaultIndex = #self.mLeftTabInfoList
    --    end
    --end
    ---- 是否有单笔充值
    --if activityInfo[ModuleSub.eTimedChargeSingle] then
    --    for _, item in pairs(activityInfo[ModuleSub.eTimedChargeSingle]) do
    --        table.insert(self.mLeftTabInfoList, {Name = item.Name, Type = leftTabType.eSingleRecharge, ActivityId = item.ActivityId})
    --    end
    --    if self.mDefaultModuleSub == ModuleSub.eTimedChargeSingle then
    --        defaultIndex = #self.mLeftTabInfoList
    --    end
    --end
    ---- 是否有天数累计
    --if activityInfo[ModuleSub.eChargeDays] then
    --    for _, item in pairs(activityInfo[ModuleSub.eChargeDays]) do
    --        table.insert(self.mLeftTabInfoList, {Name = item.Name, Type = leftTabType.eChargeDays, ActivityId = item.ActivityId})
    --    end
    --    if self.mDefaultModuleSub == ModuleSub.eChargeDays then
    --        defaultIndex = #self.mLeftTabInfoList
    --    end
    --end
   --
    ---- 宝库抽奖
    --if activityInfo[ModuleSub.eTimedLuckDraw] then
    --    for _, item in pairs(activityInfo[ModuleSub.eTimedLuckDraw]) do
    --        table.insert(self.mLeftTabInfoList, {Name = item.Name, Type = leftTabType.eLuckDraw, ActivityId = item.ActivityId})
    --    end
    --    if self.mDefaultModuleSub == ModuleSub.eTimedLuckDraw then
    --        defaultIndex = #self.mLeftTabInfoList
    --    end
    --end

    local viewInfoList = {}
    for index, item in ipairs(self.mLeftTabInfoList) do
        table.insert(viewInfoList, {text = item.Name, tag = index})
    end

    if #viewInfoList == 0 then  -- 如果没有需要显示的页签，则显示一张背景图即可
        local niceImage = cc.Sprite:create("sc_18.jpg")
        niceImage:setPosition(cc.p(290, 404))
        self.mParentLayer:addChild(niceImage)
        return
    end

    local tempSize = ui.getImageSize("sc_29.png")
    local TabView = require("Common.TabView")
    self.mLeftTabLayer = TabView.new({
        normalImage = "sc_65.png",
        selectedImage = "sc_66.png",
        disabledImage = "sc_65.png",
        cellSize  = ui.getImageSize("sc_29.png"),
        default = defaultIndex,
        isVert = false,
        tabMargin = 10,
        tabPosition = TabView.eLeft, -- tab 按钮相对于cell的位置
        tabAlign = TabView.eTop,  -- tab 按钮相对于cell的排列方式
        tabList = viewInfoList,
        titlePosRateY = 0.52,
        titlePosRateX = 0.55,
        cellHandler = function(parent, index)
            local tempBgSprite = cc.Sprite:create("sc_29.png")
            tempBgSprite:setPosition(cc.p(tempSize.width / 2, tempSize.height / 2))
            parent:addChild(tempBgSprite)

            local tempItem = self.mLeftTabInfoList[index]
            if tempItem.Type == leftTabType.eVip then -- Vip
                self:createLeftVip(tempBgSprite, tempSize)
            elseif tempItem.Type == leftTabType.eRechargeTotal then -- 累计充值
                self:createLeftRechargeTotal(tempBgSprite, tempSize, tempItem.ActivityId)
            elseif tempItem.Type == leftTabType.eSingleRecharge then -- 单笔充值
                self:createLeftSingleRecharge(tempBgSprite, tempSize, tempItem.ActivityId)
            elseif tempItem.Type == leftTabType.eChargeDays then -- 天数累计
                self:createLeftChargeDays(tempBgSprite, tempSize, tempItem.ActivityId)
            elseif tempItem.Type == leftTabType.eMonthCard30 then -- 30月卡
                self:createLeftMonthCard(tempBgSprite, tempSize, 1)
            elseif tempItem.Type == leftTabType.eMonthCard50 then -- 50月卡
                self:createLeftMonthCard(tempBgSprite, tempSize, 2)
            elseif tempItem.Type == leftTabType.eLuckDraw then  -- 宝库抽奖
                self:createLeftLuckDraw(tempBgSprite, tempSize, tempItem.ActivityId)
            end
        end,
        changedHandler = function(toIndex, fromIndex)
            -- todo
        end
    })
    self.mLeftTabLayer:setAnchorPoint(cc.p(0.5, 0.5))
    self.mLeftTabLayer:setPosition(cc.p(320, 390))
    self.mParentLayer:addChild(self.mLeftTabLayer)
    --创建按钮小红点
    for i, btn in ipairs(self.mLeftTabLayer:getTabs()) do 
        local tag = btn:getTag()
        local btnSize = btn:getContentSize()
        local tempItem = self.mLeftTabInfoList[tag]
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            redDotData = NetworkResData:getRedDotInfoById(tempItem.moduleID)
            redDotSprite:setVisible(redDotData == 1)
        end
        local tempSprite = ui.createBubble({position = cc.p(btnSize.width * 0.9, btnSize.height * 0.9)})
        btn:addChild(tempSprite)

        local eventNames = {EventsName.eNewTimedActivity, EventsName.eRedDotPrefix .. tostring(tempItem.moduleID)}
        Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(tempSprite)
    end
end

-- 创建页面右边部分
function RechargeScene:createRightView()
    self.mRechargeView = ccui.ListView:create()
    -- set list view ex direction
    self.mRechargeView:setDirection(ccui.ScrollViewDir.vertical)
    self.mRechargeView:setBounceEnabled(true)
    self.mRechargeView:setContentSize(cc.size(500, 532))
    self.mRechargeView:setPosition(cc.p(630, 125))
    self.mParentLayer:addChild(self.mRechargeView)
end

-- 创建页面左边部分的Vip页签
function RechargeScene:createLeftVip(parent, parentSize)
    local bgSprite = ui.newSprite("sc_30.png")
    bgSprite:setPosition(cc.p(parentSize.width / 2,parentSize.height - 100))
    parent:addChild(bgSprite)

    local text
    if self.mPlayerVipLv >= SUPER_VIP_LEVEL then
        text = string.format(TR("当前会员等级: %s超级会员%d"),ColorList.gold,self.mPlayerVipLv - SUPER_VIP_LEVEL + 1)
    else
        text = string.format(TR("当前会员等级: %s会员%d"),ColorList.gold,self.mPlayerVipLv)
    end
    self.mCurVipLvLabel = ui.newLabel({
        text = text,
        x = parentSize.width * 0.5,
        y = parentSize.height - 45,
        font = _FONT_TITLE,
        size = 24,
        align = ui.TEXT_ALIGN_CNETER,
        valign = ui.TEXT_ALIGN_CENTER,
        --color = cc.c3b(0xfb, 0xfe, 0x00),
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    parent:addChild(self.mCurVipLvLabel)

    self.mTargetVipLvLabel = ui.newLabel({
        text = "",
        x = parentSize.width * 0.5,
        y = parentSize.height - 80,
        font = _FONT_TITLE,
        size = 22,
        align = ui.TEXT_ALIGN_CNETER,
        valign = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    parent:addChild(self.mTargetVipLvLabel)

    local lineSprite = ui.newSprite("c_19.png")
    lineSprite:setScale(0.6)
    lineSprite:setPosition(cc.p(parentSize.width / 2,parentSize.height - 110))
    parent:addChild(lineSprite)

    --- 计算经验值
    self.mVipExpProg = require("Common.ProgressBar").new({
        bgImage = "sc_11.png",
        barImage = "sc_12.png",
        showVnd = true,
        currValue = 0,  -- 当前进度
        maxValue = 100, -- 最大值
        barType = ProgressBarType.eHorizontal, -- 进度条类型，水平进度／垂直进度条，取值为ProgressBarType的枚举值。
        needLabel = true,   -- 是否需要文字显示进度
        font = _FONT_PANGWA,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    self.mVipExpProg:setPosition(cc.p(parentSize.width * 0.5, parentSize.height - 145))
    self.mVipExpProg.mProgressTimer:setScale(1)
    parent:addChild(self.mVipExpProg)

    --- 查看等级特权描述的按钮
    local tempBtn = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(parentSize.width * 0.5, 45),
        text = TR("会员特权"),
        fontSize = 22,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            cc.Director:getInstance():pushScene(require("Store.VipPrivilegeScene").new())
--            self:addChild(require("Store.VipPrivilegeLayer").new(self.mPlayerVipLv))
        end
    })
    parent:addChild(tempBtn)

    local vipGiftBkg = cc.Sprite:create("sc_25.png")
    vipGiftBkg:setPosition(cc.p(parentSize.width * 0.5, parentSize.height * 0.63))
    parent:addChild(vipGiftBkg)

    self.mVipLvGiftLabel = ui.newLabel({
        text = string.format(TR("{fbfe00}会员%d {ffffff}尊享礼包"), 0),
        x = 88,
        y = 13,
        font = _FONT_TITLE,
        size = 20,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    vipGiftBkg:addChild(self.mVipLvGiftLabel)

    --- 创建VIP特权描述信息的view
    local tempSliderView = require("Common.SliderTableView").new({
        width = 360,
        height = 245,
        isVertical = false,
        selectIndex = self.mCurSelVipLv,
        selItemOnMiddle = true,
        disableOutsideClick = false,
        itemCountOfSlider = function()
            return VipModel.items_count
        end,
        itemSizeOfSlider = function()
            return 360, 125
        end,
        sliderItemAtIndex = function(pSender, itemNode, itemIndex, isSelected)
            local propsList = GoodsOutputRelation.items[MODELID_VIP0 + itemIndex] or {}
            for i = 1, table.maxn(propsList) do
                local item = propsList[i]
                --创建卡牌
                local tempCard = CardNode.new({
                    isBigCard = false,
                    isTouchEnabled = false,
                    onClickCallback = function(cardNode, data) end})
                local cardInfo = tempCard:setCardData({modelId = item.outputModelID, resourceTypeSub = item.outputTypeID, num = item.outputNum,
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName}})
                local x = 55 + ((i - 1) % 3) * 110
                local y = 140 - (math.ceil(i / 3) - 1) * 120
                tempCard:setPosition(cc.p(x, y))
                itemNode:addChild(tempCard)
            end
        end,
        selectItemChanged = function(sender, index)
            self.mCurSelVipLv = index
            if self.mCurSelVipLv >= self.mMaxVip then
                self.mCurSelVipLv = self.mMaxVip
            end
            self:updateLayer()
        end
    })
    tempSliderView:setPosition(cc.p(parentSize.width * 0.5, parentSize.height * 0.36))
    parent:addChild(tempSliderView)
    tempSliderView:setSelectItemIndex(self.mCurSelVipLv)
    tempSliderView:setTouchEnabled(false)
end

-- 创建页面左面部分累计充值页签
function RechargeScene:createLeftRechargeTotal(parent, parentSize, activityId)
    local tempTotalInfo = self.mChargeTotalInfo and self.mChargeTotalInfo[activityId]
    if not tempTotalInfo then
        self:requestChargeTotalInfo(activityId)
        return
    end

    -- 活动倒计时（活动倒计时）
    local tempLabel = ui.newLabel({
        text = TR("{7rdj_20.png}活动倒计时："),
        x = 25,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(tempLabel)

    -- 倒计时
    local timeOutSprite = cc.Sprite:create("sc_25.png")
    timeOutSprite:setAnchorPoint(cc.p(0, 0.5))
    timeOutSprite:setPosition(cc.p(parentSize.width * 0.43, parentSize.height - 60))
    parent:addChild(timeOutSprite)

    local timeOutLabel = ui.newLabel({
        text = TR("0天 00:00:00"),
        x = parentSize.width * 0.43,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccBlue,
        needOutLine = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    timeOutLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(timeOutLabel)

    -- 活动奖励进度提示（累计充值）
    local tempLabel = ui.newLabel({
        text = TR("累计充值"),
        x = 25,
        y = parentSize.height - 100,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(tempLabel)
    -- 活动奖励进度
    local tempProg = require("Common.ProgressBar").new({
        bgImage = "sc_11.png",
        barImage = "sc_12.png",
        showVnd = true,
        currValue = 0,  -- 当前进度
        maxValue = 100, -- 最大值
        barType = ProgressBarType.eHorizontal, -- 进度条类型，水平进度／垂直进度条，取值为ProgressBarType的枚举值。
        needLabel = true,   -- 是否需要文字显示进度
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    tempProg:setScale(0.8)
    tempProg:setPosition(cc.p(parentSize.width * 0.65, parentSize.height - 100))
    parent:addChild(tempProg)

    -- 创建左箭头
    local leftSprite = cc.Sprite:create("c_59.png")
    leftSprite:setPosition(cc.p(15, parentSize.height * 0.45))
    parent:addChild(leftSprite, 2)

    -- 创建右箭头
    local rightSprite = cc.Sprite:create("c_29.png")
    rightSprite:setPosition(cc.p(parentSize.width - 15, parentSize.height * 0.45))
    parent:addChild(rightSprite, 2)

    if tempTotalInfo.ChargeTotalDrawNums and #tempTotalInfo.ChargeTotalDrawNums > 0 then
        -- 设置倒计时
        local array = {
            cc.DelayTime:create(0.5),
            cc.CallFunc:create(function()
                local tempTime = tempTotalInfo.HLHKTotalRecharge - NetworkResData:getCurrentTime()
                local tempStr = formatTime(tempTime)
                timeOutLabel:setString(tempStr)
            end)
        }
        timeOutSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
        -- 设置领取奖励的默认进度
        tempProg:setMaxValue(RechargeTierIdToVnd(tempTotalInfo.ChargeTotalDrawNums[1].Id))
        tempProg:setCurrValue(tempTotalInfo.ChargeTotalReward or 0)

        -- 创建奖励列表
        local sliderSize = cc.size(parentSize.width * 0.9, parentSize.height * 0.7)
        local tempSliderView = require("Common.SliderTableView").new({
            width = sliderSize.width,
            height = sliderSize.height,
            isVertical = false,
            selectIndex = 0,
            selItemOnMiddle = true,
            disableOutsideClick = false,
            itemCountOfSlider = function()
                return #tempTotalInfo.ChargeTotalDrawNums or 0
            end,
            itemSizeOfSlider = function()
                return sliderSize.width, sliderSize.height
            end,
            sliderItemAtIndex = function(pSender, itemNode, itemIndex, isSelected)
                local tempItem = tempTotalInfo.ChargeTotalDrawNums[itemIndex + 1]
                local resourceList = tempItem.ResourceList

                local itemCount = #resourceList
                for index, item in ipairs(resourceList) do
                    local tempPosX, tempPosY
                    if itemCount < 5 then
                        tempPosX = sliderSize.width / 2 - ((itemCount + 1) / 2 - index) * 97
                        tempPosY = sliderSize.height * 0.57
                    else
                        tempPosX = 55 + ((index - 1) % 4) * 97
                        tempPosY = sliderSize.height - 80 - math.floor((index - 1) / 4) * 130
                    end
                    --创建卡牌
                    local tempCard = createCardNode({
                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                        modelId = item.ModelId,  -- 模型Id
                        num = item.Count, -- 资源数量
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                        isTouch = true, --是否可点击
                        target = self, --该界面弹出的父节点
                    })
                    tempCard:setScale(0.9)
                    tempCard:setPosition(cc.p(tempPosX, tempPosY))
                    itemNode:addChild(tempCard)
                end

                -- 领取按钮
                local tempBtn = ui.newButton({
                    normalImage = (tempItem.Status == 1) and "c_7.png" or "c_84.png",
                    position = cc.p(sliderSize.width * 0.5, 40),
                    text = (tempItem.Status ~= 2) and TR("领取") or TR("已领取"),
                    fontSize = 22,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        if tempItem.Status ~= 1 then
                            if tempItem.Status == 0 then  -- 不可领取
                                ui.showFlashView({parent = self, text = string.format("Tích nạp đủ %s để nhận quà.", FormatRechargeVnd(RechargeTierIdToVnd(tempItem.Id))),})
                            elseif tempItem.Status == 2 then  -- 以领取
                                ui.showFlashView({parent = self, text = TR("该奖励已领取"),})
                            end

                            return
                        end
                        self:requestDrawChargeTotalReward(activityId, tempItem.Id)
                    end
                })
                itemNode:addChild(tempBtn)
            end,
            selectItemChanged = function(sender, index)
                local tempItem = tempTotalInfo.ChargeTotalDrawNums[index + 1]
                if tempItem then
                    tempProg:setMaxValue(RechargeTierIdToVnd(tempItem.Id))
                    tempProg:setCurrValue(tempTotalInfo.ChargeTotalReward or 0)
                end
            end
        })
        tempSliderView:setPosition(cc.p(parentSize.width * 0.5, parentSize.height * 0.4))
        parent:addChild(tempSliderView)
    end
end

-- 创建页面左边部分单笔充值页签
function RechargeScene:createLeftSingleRecharge(parent, parentSize, activityId)
    local tempSingleInfo = self.mChargeSingleInfo and self.mChargeSingleInfo[activityId]
    if not tempSingleInfo then
        self:requestChargeSingleInfo(activityId)
        return
    end
    --
    local tempSprite = cc.Sprite:create("sc_53.png")
    tempSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height * 0.67))
    parent:addChild(tempSprite)

    -- 活动倒计时（活动倒计时）
    local tempLabel = ui.newLabel({
        text = TR("{7rdj_20.png}活动倒计时："),
        x = 25,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(tempLabel)

    -- 倒计时
    local timeOutSprite = cc.Sprite:create("sc_25.png")
    timeOutSprite:setAnchorPoint(cc.p(0, 0.5))
    timeOutSprite:setPosition(cc.p(parentSize.width * 0.43, parentSize.height - 60))
    parent:addChild(timeOutSprite)
    --
    local timeOutLabel = ui.newLabel({
        text = TR("0天 00:00:00"),
        x = parentSize.width * 0.43,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccBlue,
        needOutLine = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    timeOutLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(timeOutLabel)

    -- 活动提示
    local maxSingleLabel = ui.newLabel({
        text = string.format("Nạp một lần {FBFE00}%s{FFFFFF} để nhận quà", FormatRechargeVnd(100000)),
        x = parentSize.width / 2,
        y = parentSize.height * 0.45,
        font = _FONT_DEFAULT,
        size = 22,
        color = ColorList.ccWhite,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    parent:addChild(maxSingleLabel)

    -- 单笔充值只会有一档，如果一个活动存在多档的情况,这里做了容错
    if tempSingleInfo.ChargeSingleDrawNums and #tempSingleInfo.ChargeSingleDrawNums > 0 then
        -- 设置倒计时
        local array = {
            cc.DelayTime:create(0.5),
            cc.CallFunc:create(function()
                local tempTime = tempSingleInfo.HLHKSingleRecharge - NetworkResData:getCurrentTime()
                local tempStr = formatTime(tempTime)
                timeOutLabel:setString(tempStr)
            end)
        }
        timeOutSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))

        -- 设置领取奖励的需要的钻石
        local tempItem = tempSingleInfo.ChargeSingleDrawNums[1]
        if tempItem then
            maxSingleLabel:setString(string.format("Nạp một lần {FBFE00}%s{FFFFFF} để nhận quà",
                FormatRechargeVnd(RechargeTierIdToVnd(tempItem.Id))))
        end

        -- 创建奖励列表
        local sliderSize = cc.size(parentSize.width * 0.9, parentSize.height * 0.4)
        local tempSliderView = require("Common.SliderTableView").new({
            width = sliderSize.width,
            height = sliderSize.height,
            isVertical = false,
            selectIndex = 0,
            selItemOnMiddle = true,
            disableOutsideClick = false,
            itemCountOfSlider = function()
                return #tempSingleInfo.ChargeSingleDrawNums or 0
            end,
            itemSizeOfSlider = function()
                return sliderSize.width, sliderSize.height
            end,
            sliderItemAtIndex = function(pSender, itemNode, itemIndex, isSelected)
                local tempItem = tempSingleInfo.ChargeSingleDrawNums[itemIndex + 1]
                local resourceList = tempItem.ResourceList

                local itemCount = #resourceList
                for index, item in ipairs(resourceList) do
                    local tempPosX, tempPosY
                    if itemCount < 5 then
                        tempPosX = sliderSize.width / 2 - ((itemCount + 1) / 2 - index) * 97
                        tempPosY = sliderSize.height * 0.7
                    else
                        tempPosX = 55 + ((index - 1) % 4) * 97
                        tempPosY = sliderSize.height - 50 - math.floor((index - 1) / 4) * 130
                    end
                    --创建卡牌
                    local tempCard = createCardNode({
                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                        modelId = item.ModelId,  -- 模型Id
                        num = item.Count, -- 资源数量
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                        isTouch = true, --是否可点击
                        target = self, --该界面弹出的父节点
                    })
                    tempCard:setScale(0.9)
                    tempCard:setPosition(cc.p(tempPosX, tempPosY))
                    itemNode:addChild(tempCard)
                end

                -- 领取按钮
                local tempBtn = ui.newButton({
                    normalImage = (tempItem.Status == 1) and "c_7.png" or "c_84.png",
                    position = cc.p(sliderSize.width * 0.5, 35),
                    text = (tempItem.Status ~= 2) and TR("领取") or TR("已领取"),
                    fontSize = 22,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        if tempItem.Status ~= 1 then
                            if tempItem.Status == 0 then  -- 不可领取
                                ui.showFlashView({parent = self, text = string.format("Nạp một lần %s để nhận quà.", FormatRechargeVnd(RechargeTierIdToVnd(tempItem.Id))),})
                            elseif tempItem.Status == 2 then  -- 以领取
                                ui.showFlashView({parent = self, text = TR("该奖励已领取"),})
                            end

                            return
                        end
                        self:requestDrawSingleChargeReward(activityId, tempItem.Id)
                    end
                })
                itemNode:addChild(tempBtn)
            end,
            selectItemChanged = function(sender, index)
                local tempItem = tempSingleInfo.ChargeSingleDrawNums[index + 1]
                if tempItem then
                    maxSingleLabel:setString(string.format("Nạp một lần {FBFE00}%s{FFFFFF} để nhận quà",
                        FormatRechargeVnd(RechargeTierIdToVnd(tempItem.Id))))
                end
            end
        })
        tempSliderView:setPosition(cc.p(parentSize.width * 0.5, parentSize.height * 0.2))
        parent:addChild(tempSliderView)
        if #tempSingleInfo.ChargeSingleDrawNums == 1 then -- 如果只有一条就不让其滑动
            tempSliderView:setTouchEnabled(false)
        end
    end
end

-- 创建页面左边部分天数累计页签
function RechargeScene:createLeftChargeDays(parent, parentSize, activityId)
    local tempDaysInfo = self.mChargeDaysInfo and self.mChargeDaysInfo[activityId]

    for i, v in pairs(tempDaysInfo or {}) do
        if v.ActivityId == activityId then
            tempDaysInfo = v
            break
        end
    end
    if not tempDaysInfo then
        self:requestChargeDaysInfo(activityId)
        return
    end

    --
    local tempSprite = cc.Sprite:create("sc_55.png")
    tempSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height * 0.67))
    parent:addChild(tempSprite)

    -- 活动倒计时（活动倒计时）
    local tempLabel = ui.newLabel({
        text = TR("{7rdj_20.png}活动倒计时："),
        x = 25,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(tempLabel)

    -- 倒计时
    local timeOutSprite = cc.Sprite:create("sc_25.png")
    timeOutSprite:setAnchorPoint(cc.p(0, 0.5))
    timeOutSprite:setPosition(cc.p(parentSize.width * 0.43, parentSize.height - 60))
    parent:addChild(timeOutSprite)
    --
    local timeOutLabel = ui.newLabel({
        text = TR("0天 00:00:00"),
        x = parentSize.width * 0.43,
        y = parentSize.height - 60,
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccBlue,
        needOutLine = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    timeOutLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(timeOutLabel)

    -- 提示信息
    local chargeDaysHintLabel = ui.newLabel({
        text = TR("累积充值达到一定天数，就可领取对应天数奖励"),
        x = parentSize.width / 2,
        y = parentSize.height * 0.45,
        font = _FONT_DEFAULT,
        size = 22,
        color = ColorList.ccWhite,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    chargeDaysHintLabel:setMaxLineWidth(parentSize.width * 0.8)
    parent:addChild(chargeDaysHintLabel)

    dump(tempDaysInfo)
    if tempDaysInfo.ChargeDaysDrawNums and #tempDaysInfo.ChargeDaysDrawNums > 0 then
        -- 设置倒计时
        local array = {
            cc.DelayTime:create(0.5),
            cc.CallFunc:create(function()
                local tempTime = tempDaysInfo.ChargeDaysEndTime - NetworkResData:getCurrentTime()
                local tempStr = formatTime(tempTime)
                timeOutLabel:setString(tempStr)
            end)
        }
        timeOutSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))

        -- 获取默认显示的条目的Index
        local function getDefaultViewIndex()
            for index, item in ipairs(tempDaysInfo.ChargeDaysDrawNums) do
                if item.Status == 0 or item.Status == 1 then  -- 0:不能领取,1:能够领取,2:已经领取
                    return index
                end
            end
            return 1
        end

        local defaultViewIndex = getDefaultViewIndex()
        local tempItem = tempDaysInfo.ChargeDaysDrawNums[defaultViewIndex]

        -- 创建奖励列表
        local sliderSize = cc.size(parentSize.width * 0.9, parentSize.height * 0.4)
        local tempSliderView = require("Common.SliderTableView").new({
            width = sliderSize.width,
            height = sliderSize.height,
            isVertical = false,
            selectIndex = defaultViewIndex - 1,
            selItemOnMiddle = true,
            disableOutsideClick = false,
            itemCountOfSlider = function()
                return #tempDaysInfo.ChargeDaysDrawNums
            end,
            itemSizeOfSlider = function()
                return sliderSize.width, sliderSize.height
            end,
            sliderItemAtIndex = function(pSender, itemNode, itemIndex, isSelected)
                local tempItem = tempDaysInfo.ChargeDaysDrawNums[itemIndex + 1]
                local resourceList = tempItem.ResourceList

                local tempPosX, tempPosY = 50, sliderSize.height * 0.7
                -- 当前可以领取奖励第的天数或者当前可以充值的天数
                local tempSprite = cc.Sprite:create("c_60.png")
                tempSprite:setScale(0.5)
                tempSprite:setPosition(cc.p(tempPosX, tempPosY))
                itemNode:addChild(tempSprite)
                --
                local tempLabel = ui.newLabel({
                    text = string.format(TR("第%d天"), tempItem.Id),
                    font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
                    size = 24,                          -- 显示字体的大小,默认为24号字
                    color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
                    needOutLine = true,                  -- 是否需要描边
                    align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                    x = tempPosX - 10,                             -- x坐标， 默认为0
                    y = tempPosY,                       -- y坐标，默认为0
                })
                itemNode:addChild(tempLabel)

                local itemCount = #resourceList
                for index, item in ipairs(resourceList) do
                    local tempPosX, tempPosY
                    tempPosX = 130 + ((index - 1) % 3) * 97
                    if itemCount < 4 then
                        tempPosY = sliderSize.height * 0.7
                    else
                        tempPosY = sliderSize.height - 50 - math.floor((index - 1) / 3) * 130
                    end
                    --创建卡牌
                    local tempCard = createCardNode({
                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                        modelId = item.ModelId,  -- 模型Id
                        num = item.Count, -- 资源数量
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                        isTouch = true, --是否可点击
                        target = self, --该界面弹出的父节点
                    })
                    tempCard:setScale(0.9)
                    tempCard:setPosition(cc.p(tempPosX, tempPosY))
                    itemNode:addChild(tempCard)
                end

                -- 领取按钮
                local tempBtn = ui.newButton({
                    normalImage = (tempItem.Status == 1) and "c_7.png" or "c_84.png",
                    position = cc.p(sliderSize.width * 0.5, 35),
                    text = (tempItem.Status ~= 2) and TR("领取") or TR("已领取"),
                    fontSize = 22,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        if tempItem.Status ~= 1 then
                            if tempItem.Status == 0 then  -- 不可领取
                                ui.showFlashView({parent = self, text = string.format(TR("累计充值{FBFE00}%d天{FFFFFF}可领取该奖励"), tempItem.NeedValue),})
                            elseif tempItem.Status == 2 then  -- 以领取
                                ui.showFlashView({parent = self, text = TR("该奖励已领取"),})
                            end

                            return
                        end
                        self:requestDrawChargeDaysReward(activityId, tempItem.Id)
                    end
                })
                itemNode:addChild(tempBtn)
            end,
            selectItemChanged = function(sender, index)
                -- Todo
            end
        })
        tempSliderView:setPosition(cc.p(parentSize.width * 0.5, parentSize.height * 0.2))
        parent:addChild(tempSliderView)
        if #tempDaysInfo.ChargeDaysDrawNums == 1 then -- 如果只有一条就不让其滑动
            tempSliderView:setTouchEnabled(false)
        end
    end
end

-- 创建页面左边部分月卡页签
function RechargeScene:createLeftMonthCard(parent, parentSize , index)
    if not self.mMonthCardInfo then
        self:requestMonthCardInfo()
        return
    end
    --月卡信息
    local monthCardInfo = self.mMonthCardInfo[index]
    --月卡模型
    local cardModel = CardModel and CardModel.items and CardModel.items[index]
    if not cardModel then
        return
    end
    --当前时间
    local currTime = NetworkResData:getCurrentTime()
    --是否已购买
    local isBuyed = monthCardInfo and monthCardInfo.ExpireTime and monthCardInfo.ExpireTime > currTime or false
    --创建抖动动作
    local function createShakeAction()
        local rotateLeft = cc.RotateTo:create(0.1, -15)
        local rotateRight= cc.RotateTo:create(0.1, 15)
        local shakeAction = cc.Sequence:create(
            rotateLeft, 
            rotateRight, 
            rotateLeft, 
            rotateRight,rotateLeft,
            cc.RotateTo:create(0.05, 0),
            cc.DelayTime:create(0.5)
        )
       return shakeAction
    end

    --描述背景图
    local desBgSprite = ui.newSprite("sc_70.png")
    desBgSprite:setAnchorPoint(cc.p(0.5, 1))
    desBgSprite:setPosition(parentSize.width / 2, 490)
    parent:addChild(desBgSprite)
    --月卡标题（越南语）
    local cardTitles = { "Thẻ Tháng Thường", "Thẻ Tháng Chí Tôn" }
    local valueLabel = ui.newLabel({
        text        = cardTitles[index] or "Thẻ Tháng",
        font        = _FONT_PANGWA,
        size        = 28,
        color       = ColorList.ccGold,
        needOutLine = true,
    })
    valueLabel:setPosition(195, 240)
    desBgSprite:addChild(valueLabel)
    --描述文本
    local desTextList = 
    {   
        { 
            "Nhận ngay " .. ColorList.gold .. "3.000" .. ColorList.white .. " Kim Cương",
            "Vàng nhận được " .. ColorList.gold .. "+25%",
            "Mỗi ngày nhận " .. ColorList.gold .. "Rương Nhỏ",
            "Nhận " .. ColorList.gold .. "6" .. ColorList.white .. " ngày liền: mở " .. ColorList.gold .. "Rương Lớn"
        },
        {
            "Nhận ngay " .. ColorList.gold .. "6.000" .. ColorList.white .. " Kim Cương",
            "EXP nhận được " .. ColorList.gold .. "+10%",
            "Mỗi ngày nhận " .. ColorList.gold .. "Rương Nhỏ",
            "Nhận " .. ColorList.gold .. "6" .. ColorList.white .. " ngày liền: mở " .. ColorList.gold .. "Rương Lớn"
        }
    }
    --描述标签
    local startPosY = 195
    for i, desText in ipairs(desTextList[index]) do
        local desTextLabel =  ui.newLabel({
            text = desText,
            size = 18,
            needOutLine = true,
            dimensions = cc.size(255, 0),
            font = _FONT_TITLE,
            valign = ui.TEXT_VALIGN_TOP,
        })
        desTextLabel:setAnchorPoint(cc.p(0, 1))
        desTextLabel:setPosition(cc.p(135, startPosY))
        startPosY = startPosY - desTextLabel:getContentSize().height - 5
        desBgSprite:addChild(desTextLabel)
    end
    --可领取月卡小宝箱提示（越南语）
    local getTipLabel = ui.newLabel({
        text        = "Rương Nhỏ Mỗi Ngày",
        font        = _FONT_PANGWA,
        size        = 20,
        color       = ColorList.ccGold,
        needOutLine = true,
    })
    getTipLabel:setPosition(cc.p(115, 30))
    desBgSprite:addChild(getTipLabel)
    --小宝箱按钮
    local smallBoxBtn = ui.newButton({
        normalImage = "sc_71.png",
        position = cc.p(240, 35),
        scale = 0.8,
        clickAction = function()
            if not isBuyed or not monthCardInfo.CanDrawTodayReward then
                local layer = require("Common.MessageBoxLayer").new({
                    bgImage         = "c_43.png",
                    title           = TR("宝箱奖励"),
                    middleBtnTitle  = TR("确定"),
                })
                layer:showGetGameResoureList(cardModel.dailyReward, TR("你还不能领取奖励哦"))
                self:addChild(layer)
            else
                self:requestDrawDailyReward(cardModel.ID)
            end
        end
    })
    if isBuyed and monthCardInfo.CanDrawTodayReward then 
        smallBoxBtn:runAction(cc.RepeatForever:create(createShakeAction()))
        --小红点
        local smallBoxBtnSize = smallBoxBtn:getContentSize()
        local redDot = ui.createBubble({
            hintStr = "",
            needFlash = true,
        })
        redDot:setPosition(cc.p(smallBoxBtnSize.width * 0.9, smallBoxBtnSize.height * 0.9))
        smallBoxBtn:addChild(redDot)
    end
    desBgSprite:addChild(smallBoxBtn)

    --可领取月卡大宝箱提示（越南语）
    local getTip2Label = ui.newLabel({
        text        = "Rương Lớn Thẻ Tháng",
        font        = _FONT_PANGWA,
        size        = 22,
        color       = ColorList.ccGold,
        needOutLine = true,
    })
    getTip2Label:setPosition(cc.p(185, 150))
    parent:addChild(getTip2Label)

    --大宝箱按钮
    local bigBoxBtn = ui.newButton({
        normalImage = "sc_71.png",
        position = cc.p(330, 150),
        clickAction = function()
            if not isBuyed or not monthCardInfo.CanDrawWeekReward then
                local layer = require("Common.MessageBoxLayer").new({
                    bgImage         = "c_43.png",
                    title           = TR("宝箱奖励"),
                    middleBtnTitle  = TR("确定"),
                })
                layer:showGetGameResoureList(cardModel.weekReward, TR("你还不能领取奖励哦"))
                self:addChild(layer)
            else
                self:requestDrawWeeklyReward(cardModel.ID)
            end
        end
    })
    if isBuyed and monthCardInfo.CanDrawWeekReward then
        bigBoxBtn:runAction(cc.RepeatForever:create(createShakeAction()))
        local bigBoxBtnSize = bigBoxBtn:getContentSize()
        --小红点
        local redDot = ui.createBubble({
            hintStr = "",
            needFlash = true,
        })
        redDot:setPosition(cc.p(bigBoxBtnSize.width * 0.9, bigBoxBtnSize.height * 0.9))
        bigBoxBtn:addChild(redDot)
    end
    parent:addChild(bigBoxBtn)

    --连续领取天数
    if isBuyed then 
        local contiReceiveDaysLabel = ui.newLabel({
            text = string.format(TR("连续领取%s%d%s天"), ColorList.green, monthCardInfo.ContinuousReceiveDays, ColorList.white),
            x = parentSize.width / 2,
            y = 115,
            needOutLine = true,
            font = _FONT_TITLE,
            size = 20,
            color = ColorList.ccWhite,
            align = ui.TEXT_ALIGN_CENTER,
        })
        parent:addChild(contiReceiveDaysLabel)
    end

    --购买按钮
    local buyBtn = ui.newButton({
        normalImage = "c_77.png",
        position = cc.p(parentSize.width / 2 - 30, 65),
        text = isBuyed and "Gia Hạn" or TR("购买"),
        fontSize = 22,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            if NetworkResData:moduleIsOpenInServer(ModuleSub.eCharge) == false then
                ui.showFlashView({parent = self, text = TR("暂未开放充值")})
                return
            end

            self:openVietQRCheckout({
                CardId      = cardModel.ID,
                IsMonthCard = true,
                ChargePoint = cardModel.price,
            })
        end
    })
    parent:addChild(buyBtn)
    if not isBuyed then
        addVipExpTag(parent, cardModel.price, parentSize.width / 2 - 30, 20, 0.5)
    end

    -- 月卡剩余天数
    if isBuyed then 
        local leftDays = math.ceil((monthCardInfo.ExpireTime - currTime) / 86400)
        local leftDaysLabel = ui.newLabel({
            text = string.format(TR("剩余%d天"), leftDays),
            x = parentSize.width / 2 + 60,
            y = 65,
            needOutLine = true,
            font = _FONT_TITLE,
            size = 20,
            color = ColorList.ccWhite,
            align = ui.TEXT_ALIGN_LEFT,
            anchorPoint = cc.p(0, 0.5),
        })
        parent:addChild(leftDaysLabel)
    end

    -- 如果可以领取激活奖励直接领了
    if isBuyed and monthCardInfo.CanDrawBuyReward then
        self:requestDrawBuyReward(cardModel.ID)
    end

    --测试购买按钮
    local debugModel = tonumber(IPlatform:getInstance():getConfigItem("Debug"))
    if CCApplication:getInstance():getTargetPlatform() == kTargetAndroid then
        local godModel = tonumber(IPlatform:getInstance():getConfigItem("GodModel"))
        if godModel and godModel > 0 then
            debugModel = 1
        else
            debugModel = 0
        end
    end

    if debugModel and debugModel > 0 then
        -- 模拟充值月卡按钮
        local testBuyBtn = ui.newButton({
            normalImage = "c_7.png",
            position = cc.p(100, 500),
            text = TR("测试购买"),
            fontSize = 22,
            clickAction = function()
                if tempMonthCard then
                    ui.showFlashView({parent = self, text = TR("已购买该月卡")})
                    return
                end
                self:requestMonthCardActivity(cardModel.ID)
            end
        })
        parent:addChild(testBuyBtn)
    end
    
end

-- 创建页面左边部分宝库抽奖页签
function RechargeScene:createLeftLuckDraw(parent, parentSize, activityId)
    -- 宝库抽奖背景图
    local tempSprite = cc.Sprite:create("sc_60.png")
    tempSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height / 2))
    parent:addChild(tempSprite)

    -- 跳转到宝库抽奖页面的按钮
    local tempBtn = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(parentSize.width * 0.5, parentSize.height * 0.42),
        text = TR("前往抽奖"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            game.replaceRootScene(require("TimedActivity.TimedActivityScene").new({moduleID = ModuleSub.eTimedLuckDraw, index = activityId}),"CCTransitionShrinkGrow", 0.2 )
        end
    })
    parent:addChild(tempBtn)
end

---------------------------------------------
calcUpdataVipLvExp = function()
    local player = NetworkResData:getPlayerInfo()
    local nextVipLv = player.Vip + 1
    local item = VipModel.items[nextVipLv]
    if not item then
        return 0,0
    end
    return player.VipEXP, item.expTotal
end

--- 计算达到level等级VIP需要的经验数
calcReachVIPExp = function(level)
    local player = NetworkResData:getPlayerInfo()
    -- 达到level需要的VIP经验数
    local item = VipModel.items[level]
    if item then
        return math.max(item.expTotal - player.VipEXP, 0)
    end
    return 0
end

--- 刷新右边充值产品列表
function RechargeScene:refreshRechargeView()
    if not self.mRechargeView then
        return
    end

    dump("refreshRechargeView", table.maxn(self.mChargeInfoList))
    self.mRechargeView:removeAllChildren()
    for i = 1, table.maxn(self.mChargeInfoList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(500, 532 / 4))

        local info = self.mChargeInfoList[i]
        local index = math.min(#self.mRechargeList, i)
        local data = self.mRechargeList[index]
        
        local cellBkg = cc.Sprite:create("sc_5.png")
        cellBkg:setPosition(cc.p(250, 70))
        lvItem:addChild(cellBkg)

        local iconSprite = cc.Sprite:create(data.icon)
        iconSprite:setPosition(cc.p(67, 68))
        cellBkg:addChild(iconSprite)

        local priceText
        if info.PriceVnd and tonumber(info.PriceVnd) and tonumber(info.PriceVnd) > 0 then
            local s = tostring(math.floor(tonumber(info.PriceVnd)))
            while true do
                local nextS, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1.%2")
                s = nextS
                if k == 0 then break end
            end
            priceText = "Giá: " .. s .. " đ"
        else
            priceText = string.format(TR("仅售:%s%d"), getCurrencyUnit(), info.ChargePoint)
        end
        local priceLabel = ui.newLabel({
            text = priceText,
            font = _FONT_TITLE,
            size = 22,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            dimensions = cc.size(210, 32)
        })
        priceLabel:setPosition(cc.p(224, 45))
        cellBkg:addChild(priceLabel)
        addVipExpTag(cellBkg, info.ChargePoint, 119, 17, 0)

        local lableValue = ui.newLabel({
            text = string.format(TR("%d送%d"), info.GamePoint, info.GiveGamePoint),
            size = 23,
            color = cc.c3b(0xE8, 0xFF, 0x2C),
            font = _FONT_TITLE,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            x = 241,
            y = 105,
            dimensions = cc.size(250, 90),
        })
        lableValue:setAnchorPoint(cc.p(0.5, 1))
        cellBkg:addChild(lableValue)

        local btnImage = "c_8.png"
        if NetworkResData:moduleIsOpenInServer(ModuleSub.eCharge) == false then
            btnImage = "c_84.png"
        end
        local rechargeButton = ui.newButton({
            normalImage = btnImage,
            position = cc.p(402, 63),
            text = TR("购买"),
            fontSize = 24,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            clickAction = function()
                if NetworkResData:moduleIsOpenInServer(ModuleSub.eCharge) == false then
                    ui.showFlashView({parent = self, image = nil, text = TR("暂未开放充值")})
                    return
                end
                self:openVietQRCheckout({
                    ProductId   = info.ProductId,
                    ChargePoint = info.ChargePoint,
                    IsMonthCard = false,
                })
            end
        })
        cellBkg:addChild(rechargeButton)
        if info.IsFirst and NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
            local icon = ""
            if info.Ratio == 2 then
                icon = "sc_16.png"
            elseif info.Ratio == 3 then
                icon = "sc_19.png"
            end
            if icon ~= "" then
                local iconSprite = cc.Sprite:create(icon)
                iconSprite:setPosition(cc.p(422,99))
                cellBkg:addChild(iconSprite)
            end
        end

        self.mRechargeView:pushBackCustomItem(lvItem)
    end
end

function RechargeScene:updateLayer()
    self.mPlayerVipLv = NetworkResData:getPlayerInfo().Vip

    local text = ""
    if self.mPlayerVipLv == self.mMaxVip then
        text = TR("您已经达到最高会员等级了！！")
    else
        local selVipLv = self.mCurSelVipLv ~= 0 and self.mCurSelVipLv or 1
        local needVipExp = calcReachVIPExp(selVipLv)
        if needVipExp > 0 then
            local formattedExp = FormatRechargeVnd(needVipExp)
            -- Vip11~20以及以上显示为SVIP1~10
            if selVipLv >= SUPER_VIP_LEVEL then
                text = string.format("Cần nạp thêm {06ff00}%s{ffffff} để lên {fbfe00}SVIP %d",
                    formattedExp, selVipLv - SUPER_VIP_LEVEL + 1)
            else
                text = string.format("Cần nạp thêm {06ff00}%s{ffffff} để lên {fbfe00}VIP %d",
                    formattedExp, selVipLv)
            end
        end
    end
    self.mTargetVipLvLabel:setString(text)
    -- Vip11~20以及以上显示为SVIP1~10
    if self.mCurSelVipLv >= SUPER_VIP_LEVEL then
        self.mVipLvGiftLabel:setString(string.format(TR("{fbfe00}超级会员%d 尊享礼包"), self.mCurSelVipLv - SUPER_VIP_LEVEL + 1))
    else
        self.mVipLvGiftLabel:setString(string.format(TR("{fbfe00}会员%d 尊享礼包"), self.mCurSelVipLv))
    end
    -- Vip11~20以及以上显示为SVIP1~10
    local txtVipinfo
    if self.mPlayerVipLv >= SUPER_VIP_LEVEL then
        txtVipinfo = string.format(TR("当前会员等级: %s超级会员%d"),ColorList.gold, self.mPlayerVipLv - SUPER_VIP_LEVEL + 1)
    else
        txtVipinfo = string.format(TR("当前会员等级: %s会员%d"),ColorList.gold, self.mPlayerVipLv)
    end
    self.mCurVipLvLabel:setString(txtVipinfo)

    local curExp, maxExp
    if self.mPlayerVipLv < self.mMaxVip then
        curExp, maxExp = calcUpdataVipLvExp()
    else
        curExp = NetworkResData:getPlayerInfo().VipEXP
        maxExp = VipModel.items[self.mMaxVip].expTotal
    end
    --- 计算经验值
    self.mVipExpProg:setMaxValue(maxExp)
    self.mVipExpProg:setCurrValue(curExp)
end

--- AppStore 或 第三方平台 充值完成后SDK的回调
function RechargeScene:onPurchaseFinish(result, productInfo)
    IPlatform:getInstance():rechargeEnd()
    if result == "Failed" then
        print("recharge failed")
        return
    end

    ---针对AppSrore充值的处理，需要通知我们的充值服务器，充值已经成功
    local partnerID = IPlatform:getInstance():getConfigItem("PartnerID")
    if partnerID == "101" then
        local url = NetworkResData:getServerInfo().ChargeServerUrl
        local cacheData = {
            RechargeUrl = url,
            GameAlias = "QYC",
            ProductID = productInfo.ProductId,
            OrderID = productInfo.OrderID,
            Receipt = result,
            OfficialOrTest = NetworkResData:getServerInfo().OfficialOrTest
        }
        LocalData:saveRechargeLog(cacheData)
        local base64 = CommunicationDataEncodeClass:new()
        base64:SetKey("")
        -- 对输入内容进行一次BASE64编码
        local base64ReceiptData = base64:EncryptDataAndBase64(result, string.len(result))
        local postData = string.format("GameAlias=%s&ProductID=%s&OrderID=%s&ReceiptData=%s&OfficialOrTest=%d",
                "QYC", productInfo.ProductId, productInfo.OrderID, base64ReceiptData, NetworkResData:getServerInfo().OfficialOrTest)
        self:requestRecharege(url, postData)
        return
   end

   -- 非AppStore渠道延迟刷新列表，无需通知我们的充值服务器，直接延迟刷新就可以了
   self:delayRefreshList()
   dump("onPurchaseFinish end")
end

-- 延迟刷新列表
-- @notUseLoadingLayer 是否显示loading界面，默认显示
function RechargeScene:delayRefreshList(notUseLoadingLayer)
    print("delayRefreshList")
    if self.mScheduleHandle then
        return
    end
    if not notUseLoadingLayer then
        LoadingWait:begin(self)
    end
    -- SDK处理完成回调后延迟4秒刷新充值列表
    self.mScheduleHandle = scheduler:scheduleScriptFunc(function()
        if self.mScheduleHandle then
            scheduler:unscheduleScriptEntry(self.mScheduleHandle)
            self.mScheduleHandle = nil

            self.mChargeTotalInfo = nil -- 充值成功后需要重新获取该信息
            self.mChargeSingleInfo = nil -- 充值成功后需要重新获取该信息
            self.mChargeDaysInfo = nil -- 充值成功后需要重新获取该信息
            self.monthCardInfo = nil  --充值成功后需要重新获取该信息

            self:requestGetChargeList(notUseLoadingLayer)
        end
    end, 5.0, false)
end

--- =============================== 服务器请求和响应 ============================

--- Mở popup thanh toán VietQR tự động trực tiếp trong game
function RechargeScene:openVietQRCheckout(reqInfo)
    LoadingWait:begin(self)
    HttpRequest("PlayerCharge", "CreateVietQROrder", {
        ProductId   = reqInfo.ProductId or "",
        CardId      = reqInfo.CardId or 0,
        ChargePoint = reqInfo.ChargePoint or 0,
        IsMonthCard = reqInfo.IsMonthCard == true,
    }, function(response)
        LoadingWait:ends()
        if not response or response.Status ~= 0 or type(response.Value) ~= "table" then
            local msg = (response and (response.Message or response.Msg)) or "Không thể tạo đơn VietQR, vui lòng thử lại!"
            ui.showFlashView({ parent = self, text = tostring(msg) })
            return
        end
        local qrLayer = require("Store.VietQRPayLayer").new({
            order = response.Value,
            onSuccess = function()
                self:requestGetChargeList(true)
                if reqInfo.IsMonthCard then
                    self:requestMonthCardInfo()
                end
            end,
        })
        self:addChild(qrLayer, 200)
    end)
end

--- 获取充值产品列表的服务器请求
function RechargeScene:requestGetChargeList(notUseLoadingLayer)
    if not notUseLoadingLayer then
        LoadingWait:begin(self)
    end
    HttpRequest("PlayerCharge", "GetChargeList", {}, function(response)
        LoadingWait:ends()
        if response.Status == 0 then
            self.mChargeInfoList = response.Value
            self:refreshRechargeView()
            self.mPlayerVipLv = NetworkResData:getPlayerInfo().Vip
            self.mBkgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond})

            -- 刷新页面左边部分
            self.mLeftTabLayer:reloadPage()
        end
    end)
end

--- 请求充值订单ID(请求订单成功后调用AppStore或第三方的充值平台)
--[[
-- 参数
    moduleName: 获取订单信息的模块名
    methodName: 获取订单信息的方法名
    productInfo: 充值档位信息, 如果该信息中 ProductId 为nil，则需要在获取订单信息的接口中返回 ProductId 信息
 ]]
function RechargeScene:requestGenerateOrderID(moduleName, methodName, productInfo)
    LoadingWait:begin(self)
    local product = {
        productInfo.ProductId or productInfo.monthCardId,
        IPlatform:getInstance():getDeviceMAC(),
        IPlatform:getInstance():getDeviceUUID(),
        IPlatform:getInstance():getDeviceIMEI()
    }
    HttpRequest(moduleName, methodName, product, function(response)
        LoadingWait:ends()
        if response.Status == 0 then
            local info = {}
            local serverInfo = NetworkResData:getServerInfo(true)
            local userLoginInfo = NetworkResData:getUserLoginInfo()
            local isMothCard = productInfo.ProductId == nil

            info.MothCard = isMothCard and 1 or 0   -- 是否是月卡
            info.ProductName = TR("钻石")                                    --: 购买产品名称(钻宝、晶石)
            info.ProductID = productInfo.ProductId or response.Value.ProductId     --: 充值档位ID(string)
            info.OrderID = isMothCard and response.Value.OrderId or response.Value --: 订单ID(string)
            info.CurNum = self.mPlayerInfo.Diamond or 0 		            --: 当前(钻宝)数目(int)
            info.BuyNum = productInfo.GamePoint or 1		            --: 购买(钻宝)数目(int)
            info.PresentNum = productInfo.GiveGamePoint or 0	            --: 赠送(钻宝)数目(int)
            info.Price = isMothCard and productInfo.Price or productInfo.ChargePoint or 0	--: 价格(钻)(int)
            info.ServerID = serverInfo.ServerID or 0                  --: 当前服务器ID(int)
            info.ServerName = serverInfo.ServerName or ""	                --: 当前服务器名称(string)
            info.PlayerID = self.mPlayerInfo.PlayerId 	            -- 玩家ID(string)
            info.PlayerLevel = self.mPlayerInfo.Lv  	            --: 玩家等级(int)
            info.PlayerName = self.mPlayerInfo.PlayerName  	        --: 玩家名称(string)
            info.PlayerVipLevel = self.mPlayerInfo.Vip              --: 玩家VIP等级(int)
            info.UserID = userLoginInfo.UserID                      --: SDK用户ID
            info.ExtData = userLoginInfo.ExtraData or ""                 -- 登录服务器时返回的额外信息
            info.NotifyUrl = serverInfo.ChargeServerUrl or ""		    -- 充值回调地址

            local value = json.encode(info)
            dump(value)
            IPlatform:getInstance():recharge(value, function(result)
                local tempInfo = clone(productInfo)
                if isMothCard then
                    productInfo.ProductId = response.ProductId
                end
                tempInfo.OrderID = isMothCard and response.Value.OrderId or response.Value
                self:onPurchaseFinish(result, tempInfo)
            end)
        end
    end)
end

--- 苹果官方充值平台充值成功返回后通知我们的充值服务器
function RechargeScene:requestRecharege(url, postData, productInfo)
    print("requestRecharege, url = ", url)
    LoadingWait:begin(self)
    local xhr = cc.XMLHttpRequest:new()
    xhr.responseType = cc.XMLHTTPREQUEST_RESPONSE_JSON
    local function onResponse(event)
        LoadingWait:ends()
        if event == "SUCCESS" and xhr.status == 200 then
            local res = cjson.decode(xhr.response)
            if res.Code == 0 then
                LocalData:clearRechargeLog(productInfo.OrderID)
                self:delayRefreshList()
                return
            end
            if res.Code == -1 then
                ui.showFlashView({parent = self, image = nil, text = TR("充值服务器未开启")})
            end
        end
    end
    xhr:open("POST", url)
    xhr:registerScriptHandler(onResponse)
    xhr:send(postData)
end

--- 苹果官方充值平台充值成功后没有通知我们的充值服务器的订单需要重新通知
function RechargeScene:retryRequestRecharege()
    print("retryRequestRecharege")
    local base64 = CommunicationDataEncodeClass:new()
    base64:SetKey("")
    self.mCurrentIndex = 1
    LoadingWait:begin(self)
    for i = 1, table.maxn(self.mRechargeLogList) do
        local value = self.mRechargeLogList[i]
        local base64ReceiptData = base64:EncryptDataAndBase64(value.Receipt, string.len(value.Receipt))
        local postData = string.format("GameAlias=%s&ProductID=%s&OrderID=%s&ReceiptData=%s&OfficialOrTest=%d",
            "QYC", value.ProductID, value.OrderID, base64ReceiptData, value.OfficialOrTest)
        local xhr = cc.XMLHttpRequest:new()
        xhr.responseType = cc.XMLHTTPREQUEST_RESPONSE_JSON
        local function onResponses(event)
            if event == "SUCCESS" and xhr.status == 200 then
                dump(xhr.response)
                local res = cjson.decode(xhr.response)
                if res.Code == 0 then
                    print("clear log = ", value.OrderID)
                    LocalData:clearRechargeLog(value.OrderID)
                end
            end
            if self.mCurrentIndex > table.maxn(self.mRechargeLogList) then
                self:delayRefreshList(true)
            end
        end
        xhr:open("POST", value.RechargeUrl)
        xhr:registerScriptHandler(onResponses)
        print("post, ", value.RechargeUrl)
        xhr:send(postData)
        self.mCurrentIndex = self.mCurrentIndex  + 1
    end
end

--- 获取玩家限时活动累积充值信息
function RechargeScene:requestChargeTotalInfo(activityId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "GetChargeTotalInfo", {activityId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value then
            return
        end

        if not self.mChargeTotalInfo then
            self.mChargeTotalInfo = {}
        end
        self.mChargeTotalInfo[activityId] = response.Value
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取累积充值礼包
function RechargeScene:requestDrawChargeTotalReward(activityId, rewardId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "DrawChargeTotalReward", {activityId, rewardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        -- 更新累计充值信息列表中该条目的信息
        local tempDrawNums = self.mChargeTotalInfo and self.mChargeTotalInfo[activityId] and self.mChargeTotalInfo[activityId].ChargeTotalDrawNums
        for index, item in pairs(tempDrawNums or {}) do
            if item.Id == rewardId then
                item.Status = 2  -- 标记为已经领取
                break
            end
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 获取玩家限时活动单笔充值信息
function RechargeScene:requestChargeSingleInfo(activityId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "GetChargeSingleInfo", {activityId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value then
            return
        end

        if not self.mChargeSingleInfo then
            self.mChargeSingleInfo = {}
        end
        self.mChargeSingleInfo[activityId] = response.Value
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取单次充值奖励
function RechargeScene:requestDrawSingleChargeReward(activityId, rewardId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "DrawSingleChargeReward", {activityId, rewardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        -- 更新单笔充值信息列表中该条目的信息
        local tempDrawNums = self.mChargeSingleInfo and self.mChargeSingleInfo[activityId] and self.mChargeSingleInfo[activityId].ChargeSingleDrawNums
        for index, item in pairs(tempDrawNums or {}) do
            if item.Id == rewardId then
                item.Status = 2  -- 标记为已经领取
                break
            end
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 获取玩家累积充值天数信息
function RechargeScene:requestChargeDaysInfo(activityId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "GetChargeDaysInfo", {activityId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value then
            return
        end

        if not self.mChargeDaysInfo then
            self.mChargeDaysInfo = {}
        end

        self.mChargeDaysInfo[activityId] = response.Value
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取累积充值天数奖励
function RechargeScene:requestDrawChargeDaysReward(activityId, rewardId)
    LoadingWait:begin(self)
    HttpRequest("TimedInfo", "DrawChargeDaysReward", {activityId, rewardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        local tempDrawNums = nil
        for i, v in pairs(self.mChargeDaysInfo[activityId] or {}) do
            if v.ActivityId == activityId then
                tempDrawNums = v
                break
            end
        end
        for index,item in pairs(tempDrawNums and tempDrawNums.ChargeDaysDrawNums or {}) do
            if item.Id == rewardId then
                item.Status = 2  -- 标记为已经领取
                break
            end
        end
        
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 获取月卡信息
function RechargeScene:requestMonthCardInfo()
    LoadingWait:begin(self)
    HttpRequest("CardInfo", "GetInfo", {}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value then
            return
        end
        self.mMonthCardInfo = {}
        for _, item in pairs(response.Value.CardInfo or response.Value) do
            if type(item) == "table" and item.CardId ~= nil then
                self.mMonthCardInfo[item.CardId] = item
            end
        end
        local maxExpire = 0
        for _, item in pairs(self.mMonthCardInfo) do
            local exp = tonumber(item.ExpireTime) or 0
            if exp > maxExpire then
                maxExpire = exp
            end
        end
        local now = tonumber(NetworkResData:getCurrentTime()) or 0
        local days = maxExpire > now and math.ceil((maxExpire - now) / 86400) or 0
        NetworkResData:updateAvatar({MonthCardExpireTime = days})
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取月卡每日奖励
function RechargeScene:requestDrawDailyReward(monthCardId)
    LoadingWait:begin(self)
    HttpRequest("CardInfo", "DrawDailyReward", {monthCardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        self.mMonthCardInfo = {}
        for _, item in pairs(response.Value.CardInfo or {}) do
            self.mMonthCardInfo[item.CardId] = item
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取月卡周奖励
function RechargeScene:requestDrawWeeklyReward(monthCardId)
    LoadingWait:begin(self)
    HttpRequest("CardInfo", "DrawWeeklyReward", {monthCardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        self.mMonthCardInfo = {}
        for _, item in pairs(response.Value.CardInfo or {}) do
            self.mMonthCardInfo[item.CardId] = item
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 领取月卡激活奖励
function RechargeScene:requestDrawBuyReward(monthCardId)
    LoadingWait:begin(self)
    HttpRequest("CardInfo", "DrawBuyReward", {monthCardId}, function(response)
        LoadingWait:ends()
        if response.Status ~= 0 or not response.Value or not response.Value.BaseGetGameResourceList then
            return
        end
        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
        })
        self:addChild(messageBox)
        messageBox:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        -- 刷新页面Title上的属性
        self.mBkgLayer:refreshPlayerAttrs()

        self.mMonthCardInfo = {}
        for _, item in pairs(response.Value.CardInfo or {}) do
            self.mMonthCardInfo[item.CardId] = item
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

--- 模拟充值月卡
function RechargeScene:requestMonthCardActivity(monthCardId)
    LoadingWait:begin(self)
    HttpRequest("CardInfo", "Activity", {monthCardId}, function(response)
        LoadingWait:ends()

        if response.Status ~= 0 or not response.Value then
            return
        end

        self.mMonthCardInfo = {}
        for _, item in pairs(response.Value) do
            self.mMonthCardInfo[item.CardId] = item
        end
        -- 刷新页面左边部分
        self.mLeftTabLayer:reloadPage()
    end)
end

function RechargeScene:requestTestRecharge(chargePoint)
    LoadingWait:begin()
     HttpRequest("PlayerCharge", "ConfirmOrder", {chargePoint}, function(response)
        LoadingWait:ends()
        if response.Status == 0 then 
            ui.showFlashView({text = "Nạp thành công"})
        end
    end)
end

--- =============================== 新手引导相关逻辑 ============================

--- 执行该页面当前的引导步骤
function RechargeScene:executeGuide()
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

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 198 -- 进入充值页面 无箭头提示
                or eventId == 199 then -- 箭头指向充值界面右上角的关闭按钮
            createGuideLayer(eventId)
            return
        end
    end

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
function RechargeScene:getGuideCrystalRect(eventId)
    if eventId == 198 then -- 进入充值页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 199 then -- 箭头指向充值界面右上角的关闭按钮
        return getControlWorldSpaceRect(self.mBkgLayer.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function RechargeScene:getClickRect(eventId)
    if eventId == 198 then -- 进入充值页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 199 then -- 箭头指向充值界面右上角的关闭按钮
        return getControlWorldSpaceRect(self.mBkgLayer.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function RechargeScene:nextStep(eventId, guideId)
    if eventId == 198 -- 进入充值页面 无箭头提示
            or eventId == 199 then -- 箭头指向充值界面右上角的关闭按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return RechargeScene
