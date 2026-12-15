--[[
    文件名：BossRewardPreviewLayer.lua
	描述：BOSS战斗积分奖励查看和领取页面
	创建人：shuaixitao
	创建时间：2014.04.11
-- ]]

require("Config.LuckbossValueShopModel")
local CardNode = require("Common.CardNode")

--页面类型对应的按钮数据
local RewardTypeList = {
    [1] = {type = 1, text = TR("每日兑换"), pos = cc.p(130, 330),
            normalImage = "c_10.png", selectImage = "c_9.png"},
    [2] = {type = 2, text = TR("累积兑换"), pos = cc.p(300, 330),
            normalImage = "c_10.png", selectImage = "c_9.png"},
}

local BossRewardPreviewLayer = class("BossRewardPreviewLayer", function(_, callback)
    return require("Common.CommonPopLRLayer").new({
            title = TR("积\n分\n奖\n励"),
            closeCallback = function ( self )
                if callback then 
                    callback()
                end
                self:removeFromParent()
            end
        })


    --local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
    --    bgImage = "c_181.png",
    --    useBgAsParent = true,
    --    title = TR("领取奖励"),
    --    onCloseCallback = function(self)
    --        
    --    end
    --}))
--
    --local function onNodeEvent(event)
    --    if "enter" == event then
    --        if layer.onEnter then
    --            layer:onEnter()
    --        end
    --    elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
    --        layer:onEnterTransitionFinish()
    --    elseif "exit" == event then
    --        if layer.onExit then
    --            layer:onExit()
    --        end
    --    end
    --end
    --layer:registerScriptHandler(onNodeEvent)
    --return layer
end)

function BossRewardPreviewLayer:ctor(aDKP, onCloseCallback)

    self.mCurrDKP = aDKP
    self.mRewardList = {}
    self.mPageType = 0
    self.mParentLayer = self.mBgSprite
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mCloseButton = onCloseCallback
    self.mPageButtonList  = {}
    -- 初始化每日奖励模型数据
    self:initEveryDayReward()
    -- 初始化累积奖励兑换表
    --self:initAccumulateReward()
    -- 创建按钮列表
    --self:createPageButton()

    local lineSprite = cc.Scale9Sprite:create("c_19.png")
    lineSprite:setPreferredSize(cc.size(self.mBgSize.width * 0.9,7))
    lineSprite:setPosition(cc.p(self.mBgSize.width * 0.5, 350))
    self.mParentLayer:addChild(lineSprite)

    self.mExchangeGoods = cc.Sprite:create("db_50026.png")
    self.mExchangeGoods:setPosition(cc.p(600, 375))
    self.mParentLayer:addChild(self.mExchangeGoods)

    self.mLabelExchangeNum = ui.newLabel({
        text = tostring(NetworkResData:getGoodsCountByModelId(16050026)),
        size = 20,
        x = 100,
        y = 20,
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP,
        dimensions = cc.size(100,30)
    })
    self.mExchangeGoods:addChild(self.mLabelExchangeNum)
    self.mExchangeGoods:setVisible(true)

    aDKP = aDKP and aDKP or 0
    self.mLabelCurrentJiFen = ui.newLabel({
        text = TR("当前积分:") .. NumberToBigUnit(aDKP),
        size = 24,
        x = 50,
        y = 380,
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP,
        dimensions = cc.size(220,30)
    })
    self.mLabelCurrentJiFen:setAnchorPoint(cc.p(0,0.5))
    self.mParentLayer:addChild(self.mLabelCurrentJiFen)


    --添加一键领取按钮
    self.oneKeyBt = ui.newButton({
            text = TR("一键领取"),
            normalImage = "c_7.png",
            scale       = 0.9,
            position = cc.p(self.mBgSize.width * 0.8,380),
            clickAction = function( ... )
                -- body
                --检查是否有可以领取的奖励
                local flag = false
                for _, v in pairs(self.mRewardStatusList) do
                    if v.IsDraw == "False" then
                        if self.mCurrDKP >= v.NeedValue then
                            flag = true
                            break
                        end
                    end
                end
                if not flag then
                    ui.showFlashView({parent = self, image = nil, text = TR("没有可以领取的奖励")})
                    return
                end

                --检查下背包
                if not checkBagSpace() then
                    return
                end


                LoadingWait:begin(self)
                self.mRewardBoxId = needValue
                HttpRequest("BossBattle", "OneKeyDrawBox", {}, function( response )
                    -- body
                    LoadingWait:ends()
                    if response.Status == 0 then
                        
                        --ui.showFlashView({parent = self, image = nil, text = TR("一键领取奖励成功")})
                        
                        --需要显示messagebox来显示物品
                        self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                            bgImage = "c_43.png",
                            title = TR("奖励"),
                            closeBtnImage = "c_15.png",
                            middleBtnTitle = TR("确定"),
                            middleBtnCallback = function(target)
                                self.mMessageBoxLayer:removeFromParent()
                                self.mMessageBoxLayer = nil
                            end,

                            DIYUiCallback = function(target, BgSprite, mBgSize)
                            end
                        })
                        self:addChild(self.mMessageBoxLayer)
                        self.mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)


                        for k,v in pairs(self.mRewardStatusList) do
                            if self.mCurrDKP >= v.NeedValue then
                                v.IsDraw = "True"
                            end
                        end
                        
                        self:refreshListView()
                    end
                end)
            end
         
        })
    self.mParentLayer:addChild(self.oneKeyBt)


    self:createListView()
    self:setPage(1)
end

function BossRewardPreviewLayer:createPageButton()
    for i = 1, table.maxn(RewardTypeList) do
        local tmpData = RewardTypeList[i]
        local pButton = ui.newButton({
            normalImage = tmpData.normalImage,
            lightedImage = tmpData.selectImage,
            text = tmpData.text,
            position = tmpData.pos,
            clickAction = function()
                self:setPage(tmpData.type)
            end
        })
        pButton.type = tmpData.type
        self.mParentLayer:addChild(pButton)
        table.insert(self.mPageButtonList, pButton)
    end
end

function BossRewardPreviewLayer:onEnterTransitionFinish()
    self:setPage(1)
end

function BossRewardPreviewLayer:setPage(pageType)
    if self.mPageType == pageType then
        dump("当前页面")
        for _, button in pairs(self.mPageButtonList) do
            if button.type == self.mPageType then
                button:setHighlighted(true)
            end
        end
        return
    end

    self.mPageType = pageType
    for _, button in pairs(self.mPageButtonList) do
        button:setHighlighted(button.type == self.mPageType)
    end
    if self.mListView then 
        self.mListView:removeAllChildren()
    end
    if self.mPageType == 1 then
        if self.mEmptyHintSprite then
            local bool = self:isNoDrawReward()
            self.mEmptyHintSprite:setVisible(bool)
        end
        self.mLabelCurrentJiFen:setVisible(true)
        self.mExchangeGoods:setVisible(false)
        self:requestBoxRewardList()
        self.oneKeyBt:setVisible(true)
    elseif self.mPageType == 2 then
        if self.mEmptyHintSprite then
            self.mEmptyHintSprite:setVisible(false)
        end
        self.mLabelCurrentJiFen:setVisible(false)
        self.mExchangeGoods:setVisible(true)
        self:requestAccumulateInfo()
        self.oneKeyBt:setVisible(false)
    end
end

function BossRewardPreviewLayer:refreshListView()
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()
    
    if self.mPageType == 1 then
        -- 每日兑换奖励
        self:createEverydayReward()
    elseif self.mPageType == 2 then
        -- 累积兑换奖励
        self:createAccumulateReward()
    end
end

-- 每日兑换奖励
function BossRewardPreviewLayer:createEverydayReward()
  
    --- 是否设置没有积分奖励的信息
    local bool = self:isNoDrawReward()
    if bool then 
        self.mEmptyHintSprite = cc.Sprite:create("c_136.png")
        self.mEmptyHintSprite:setPosition(cc.p(1136 / 2, 320))
        self:addChild(self.mEmptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text = TR("妖王积分奖励已经领完！"),
            x = 435,
            y = 130,
            font = _FONT_TITLE,
            size = 32,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER
        })
        self.mEmptyHintSprite:addChild(lableNoBossHint)
        return 
    end
    local cellSize = cc.size(self.mBgSize.width * 0.9, 147)

    for i = 1, table.maxn(self.mRewardList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cellSize)

        local data = self.mRewardList[i]
        local rewardStatus = self:getBoxRewardStatus(data.needValue)
        if rewardStatus ~= "True" then

            --local cellBkg = cc.Sprite:create("zy_32.png")
            --cellBkg:setPosition(cc.p(761/2, 73.5))
            --lvItem:addChild(cellBkg)

            local lineSprite = ui.newSprite("c_19.png")
            lineSprite:setPosition(cc.p(cellSize.width * 0.5,5))
            lineSprite:setScale(0.9)
            lvItem:addChild(lineSprite)

            local tempDkpSprite = cc.Sprite:create("c_60.png")
            tempDkpSprite:setPosition(cc.p(cellSize.width * 0.1, cellSize.height / 2))
            tempDkpSprite:setScale(0.7)
            lvItem:addChild(tempDkpSprite)

            local lblScoreTitle = ui.newLabel({
                text = TR("积分达到"),
                size = 30,
                x = 65,
                y = 85,
                font = _FONT_TITLE,
                color = cc.c3b(0xfb,0xfe,0x00),
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            tempDkpSprite:addChild(lblScoreTitle)

            local _fontColor = ColorList.ccGreen
            if self.mCurrDKP  < data.needValue then
                _fontColor = cc.c3b(0xf8,0x30,0x1b)
            end

            local lblScore = ui.newLabel({
                text = tostring(data.needValue),
                size = 30,
                x = 65,
                y = 40,
                font = _FONT_TITLE,
                color = _fontColor,--cc.c3b(0xfb,0xfe,0x00),
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            tempDkpSprite:addChild(lblScore)

            for i = 1, table.maxn(data.rewards) do
                local reward = data.rewards[i]
                if reward.typeID ~= ResourcetypeSub.eEXP then
                    local tempCard = CardNode.new({
                        isBigCard = false,
                        isTouchEnabled = false,
                        onClickCallback = function(cardNode, data) end
                    })
                    tempCard:setCardData({modelId = reward.modelID, num = reward.num, resourceTypeSub = reward.typeID,
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}})
                    tempCard:setPosition(cc.p(170 + (i-1) * 115, 90))
                    lvItem:addChild(tempCard)
                end
            end

            local btnImage = "c_84.png"
            local btnText =  TR("积分不足")
            if self.mCurrDKP >= data.needValue then
                btnImage = "c_7.png"
                btnText = TR("领取")
            end
            --- 领取按钮
            local button = ui.newButton({
                normalImage = btnImage,
                text = btnText,
                fontSize = 24,
                scale   = 0.9,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = cc.p(cellSize.width * 0.8, cellSize.height * 0.5),
                clickAction = function()
                    if self.mCurrDKP < data.needValue then
                        ui.showFlashView({parent = self, image = nil, text = TR("积分不足，无法领取")})
                        return
                    end
                    self:requestDrawBox(data.needValue)
                end
            })
            button:setTouchEnabled(rewardStatus == "False")
            lvItem:addChild(button)

            self.mListView:pushBackCustomItem(lvItem)
        end
    end
    self.mListView:forceDoLayout()
    self.mListView:jumpToTop()

end 

-- 累积兑换奖励
function BossRewardPreviewLayer:createAccumulateReward()
    
    local cellSize = cc.size(761, 147)
    local cellCount = math.ceil(table.maxn(self.mAccumulateList) / 2)

    for i = 1, cellCount do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cellSize)

        for k = 1, 2 do
            local cellBkg = cc.Scale9Sprite:create("c_40.png")
            cellBkg:setPreferredSize(cc.size(370,4))
            cellBkg:setPosition(cc.p(200 + (k - 1) * 370, 0))
            lvItem:addChild(cellBkg)

            local index = 2 * (i - 1) + k
            if index <= table.maxn(self.mAccumulateList) then
                local data = self.mAccumulateList[index]
                local params = {
                    resourceTypeSub = data.exchangeGoods.resourcetypeSub,
                    modelId = data.exchangeGoods.modelId,
                    num = data.exchangeGoods.count, 
                    cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                    isTouch = false
                 }
                local goodsCard, card = createCardNode(params)
                goodsCard:setPosition(cc.p(70 + (k - 1) * 380, 75))
                lvItem:addChild(goodsCard)
                local lblName = card[CardShowAttr.eName].label
                lblName:setVerticalAlignment(ui.TEXT_VALIGN_CENTER)
                lblName:setHorizontalAlignment (ui.TEXT_ALIGN_LEFT)
                lblName:setDimensions(180,30)
                lblName:setPosition(cc.p(188, 90))
                lblName:setSystemFontSize(22)

                local icon = GoodsModel.items[data.exchangeNeed.modelId].pic
                local needGoods = cc.Sprite:create(string.format("db_%d.png", icon))
                needGoods:setPosition(cc.p(140 + (k - 1) * 380, 70))
                lvItem:addChild(needGoods)

                local lblNeedGoodsCount = ui.newLabel({
                    text = tostring(data.exchangeNeed.count),
                    size = 20,
                    x = 222 + (k - 1) * 380,
                    y = 70,
                    color =  ColorList.ccBlack, -- ColorList. --cc.c3b(0xfb,0xfe,0x00),
                    --needOutLine = true,
                    --outlineColor = ColorList.ccOutline,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_CENTER,
                    dimensions = cc.size(120,25)
                })
                lvItem:addChild(lblNeedGoodsCount)

                local count = self:getExchangeLimitCount(data.ID)
                local lblLimit = ui.newLabel({
                    text = string.format(TR("今日可购:%d"), count),
                    size = 18,
                    x = 185 + (k - 1) * 380,
                    y = 35,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_TOP,
                    dimensions = cc.size(120,25) 
                })
                lvItem:addChild(lblLimit)

                --- 领取按钮
                local button = ui.newButton({
                    normalImage = "c_8.png",
                    text = TR("兑换"),
                    fontSize = 26,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    position = cc.p(330 + (k - 1) * 355, 80),
                    clickAction = function()
                        local tokenCount = NetworkResData:getGoodsCountByModelId(data.exchangeNeed.modelId)
                        if tokenCount < data.exchangeNeed.count then 
                            ui.showFlashView({parent = self, image = nil, text = TR("数量不足，无法兑换")})
                            return
                        end
                        if count == 0 then 
                            ui.showFlashView({parent = self, image = nil, text = TR("今日兑换次数已用完")})
                            return
                        end
                        self:requestExchangeGoods(data.ID)
                    end
                })
                lvItem:addChild(button)
            end
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
end 

--- 创建宝箱卡牌奖励的列表
function BossRewardPreviewLayer:createListView()
    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.9, 340))
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.07, 10))
    self.mParentLayer:addChild(self.mListView)

end

function BossRewardPreviewLayer:initEveryDayReward()
    local tempList = {}
    for i = 1, LuckbossValueShopModel.items_count  do
        local data = LuckbossValueShopModel.items[i]
        if not tempList[data.needValue] then
            tempList[data.needValue] = {
                needValue = data.needValue,
                rewards = {}
            }
        end
        table.insert(tempList[data.needValue].rewards, data)
    end
    for _, v in pairs(tempList) do
        table.insert(self.mRewardList, v)
    end
    table.sort(self.mRewardList, function(a, b) return a.needValue < b.needValue end)
end


function BossRewardPreviewLayer:initAccumulateReward()
    self.mAccumulateList = {}
    for i = 1, LuckbossValueExchangeModel.items_count do
        local reward = {}
        local data = LuckbossValueExchangeModel.items[i]
        reward.ID = data.ID
        reward.exchangeGoods = AnalysisStrResList(data.exchangeGoods)[1]
        reward.exchangeNeed = AnalysisStrResList(data.exchangeNeed)[1]
        table.insert( self.mAccumulateList, reward)
    end
    dump(self.mAccumulateList)  
end

function BossRewardPreviewLayer:getBoxRewardStatus(value)
    for _, v in pairs(self.mRewardStatusList) do
        if v.NeedValue == value then
            return v.IsDraw
        end
    end
    return "False"
end

function BossRewardPreviewLayer:updateRewardStatus()
    for _, v in pairs(self.mRewardStatusList) do
        if v.NeedValue == self.mRewardBoxId then
            v.IsDraw = "True" -- 已经领取
            return
        end
    end
end

--- 是否没有可以领取的积分奖励
function BossRewardPreviewLayer:isNoDrawReward()

    if self.mRewardStatusList then
        for _, v in pairs(self.mRewardStatusList) do
            if v.IsDraw == "False" then
                return false
            end
        end
    end
    return true
end

function BossRewardPreviewLayer:getExchangeLimitCount(id)

    for i = 1, table.maxn(self.mAccumulateInfo) do 
        if self.mAccumulateInfo[i].Id == id then
            return self.mAccumulateInfo[i].CurCount
        end
    end

    return 0
end

----------------------------------网络请求部分---------------------------------------
function BossRewardPreviewLayer:requestDrawBox(needValue)
    LoadingWait:begin(self)
    self.mRewardBoxId = needValue
    HttpRequest("BossBattle", "DrawBox", {needValue}, handler(self, self.responseDrawBox))
end

function BossRewardPreviewLayer:responseDrawBox(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, image = nil, text = TR("领取奖励成功")})
        self:updateRewardStatus()
        self:refreshListView()
    end
end

function BossRewardPreviewLayer:requestBoxRewardList()
    LoadingWait:begin(self)
    HttpRequest("BossBattle","BoxList",{},handler(self, self.responseBoxRewardList))
end

function BossRewardPreviewLayer:responseBoxRewardList(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self.mRewardStatusList = clone(response.Value)
        self:refreshListView()
    end
end

function BossRewardPreviewLayer:requestExchangeGoods(id)
    LoadingWait:begin(self)
    HttpRequest("BossBattle","Exchange",{id},handler(self, self.responseExchangeGoods))
end

function BossRewardPreviewLayer:responseExchangeGoods(response)
    LoadingWait:ends(self)
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self.mAccumulateInfo = response.Value.ExchangeInfo
        self.mLabelExchangeNum:setString(tostring(NetworkResData:getGoodsCountByModelId(16050026)))
        ui.showFlashView({parent = self, image = nil, text = TR("兑换成功")})
        self:refreshListView()
    end
end

function BossRewardPreviewLayer:requestAccumulateInfo()
    LoadingWait:begin(self)
    HttpRequest("BossBattle","ExchangeInfo",{},handler(self, self.responseAccumulateInfo))
end

function BossRewardPreviewLayer:responseAccumulateInfo(response)
    LoadingWait:ends(self)
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self.mAccumulateInfo = response.Value
        self:refreshListView()
    end
end

return BossRewardPreviewLayer