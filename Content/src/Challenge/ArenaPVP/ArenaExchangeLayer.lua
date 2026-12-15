--[[
    文件名：ArenaExchangeLayer
	描述：竞技场兑换页面
	创建人：liaoyuangang
	创建时间：2014.07.14
-- ]]

--- 检测当前玩家是否可以兑换排名兑换中的物品
--[[
-- 参数
    shopInfos：商城兑换信息
    historyMaxRank: 玩家最高排名。
-- 返回值
    排名兑换中有可以兑换的返回 true，否则返回 false
 ]]
function allowRankShop(shopInfos, historyMaxRank, historyMaxStep)
    if shopInfos and historyMaxRank then
        local pvpCoin = NetworkResData:getPlayerAttr(ResourcetypeSub.ePVPCoin)
        local myStep = tonumber(historyMaxStep) or 1
        local myRank = tonumber(historyMaxRank) or 10000
        for _, item in pairs(shopInfos) do
            local sid = item and (item.ShopId or item.Id)
            local configData = sid and PvpShopModel.items[sid]
            if configData and configData.needRank and configData.needRank > 0 then
                local tempAllow = true
                local needStep = tonumber(configData.needStep) or 1
                if myStep < needStep or (myStep == needStep and myRank > configData.needRank) then
                    tempAllow = false
                end

                local buyNum = tonumber(item.BuyNum) or 0
                local buyTotalNum = tonumber(item.BuyTotalNum) or 0
                local needCoin = tonumber(item.NeedPVPCoin or item.Price or configData.needPVPCoin) or 0
                if tempAllow and configData.perMaxNum > 0 and buyNum >= configData.perMaxNum then -- 判断每日兑换次数
                    tempAllow = false
                end
                if tempAllow and configData.totalMaxNum > 0 and buyTotalNum >= configData.totalMaxNum then -- 判断总兑换次数
                    tempAllow = false
                end
                if tempAllow and pvpCoin < needCoin then  -- 判断玩家是否有足够的声望来兑换该物品
                    tempAllow = false
                end
                if tempAllow then
                    return true
                end
            end
        end
    end
    return false
end

--[[
-- 参数 params 中各个字段为：
    {
        shopInfos: 商城兑换信息
        onCloseCallback: 关闭该窗体时通知调用者的回调函数
    }
--]]
local ArenaExchangeLayer = class("ArenaExchangeLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_37.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()

-- 页面右边部分显示类型
ArenaExchangePageType = {
    eNoneRank = 1,      -- 没有最高排名限制的兑换页面
    eRank = 2,          -- 有最高排名限制的兑换页面
}

--[[
-- 参数 params 中各个字段为：
    {
        shopInfos: 商城兑换信息
        historyMaxRank: 玩家最高排名。
        onCloseCallback: 关闭该窗体时通知调用者的回调函数
    }
--]]
function ArenaExchangeLayer:ctor(params)
    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mHistoryMaxStep = params.historyMaxStep or 1 --
    self.mHistoryMaxRank = params.historyMaxRank or 10000 --
    self.mCurrPageType = ArenaExchangePageType.eNoneRank
    self.mRankShopInfo = {}
    self.mNoneRankShopInfo = {}
    if params.shopInfos then
        for index = 1, #params.shopInfos do  -- 拆分兑换的记录
            local tempItem = params.shopInfos[index]
            local configData = PvpShopModel.items[tempItem.ShopId]
            if configData then
                if configData.needRank and configData.needRank > 0 then
                    if not tempItem.NeedStep or tempItem.NeedStep == 0 or tempItem.NeedStep <= self.mHistoryMaxStep then
                        if not tempItem.TotalMaxNum or tempItem.TotalMaxNum == 0 or tempItem.BuyTotalNum < tempItem.TotalMaxNum then
                            table.insert(self.mRankShopInfo, tempItem)
                        end
                    end
                else
                    table.insert(self.mNoneRankShopInfo, tempItem)
                end
            end
        end
    end

    -- 显示玩家当前拥有声望标题
    local pvpCoinImg = GetPlayerAttrImage(ResourcetypeSub.ePVPCoin)
    local pvpCoin = NetworkResData:getPlayerAttr(ResourcetypeSub.ePVPCoin)
    self.mCurrPVPCoin = ui.newLabel({
        text = string.format(TR("{FFFFFF,%s}当前声望：{%s}{FFFFFF,%s}%d"), _FONT_TITLE, pvpCoinImg, _FONT_DEFAULT, pvpCoin),
        size = 24,
        color = ColorList.ccGold,
        needShadow = true,                  -- 是否需要阴影
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mBgSize.width * 0.48,
        y = self.mBgSize.height - 100,
    })
    self.mCurrPVPCoin:setAnchorPoint(cc.p(0.5, 0.5))
    self.mBgSprite:addChild(self.mCurrPVPCoin)

    -- 显示最高排名
    local tempLabel = ui.newLabel({
        text = string.format(TR("最高排名：%d"), self.mHistoryMaxRank),
        font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 24,                          -- 显示字体的大小,默认为24号字
        color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,                 -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = self.mBgSize.width * 0.63,       -- x坐标， 默认为0
        y = self.mBgSize.height - 105,      -- y坐标，默认为0
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(tempLabel)

    -- 兑换列表的背景
    self.mListBgSize = ui.getImageSize("jd_14.png")
    -- 兑换列表Cell的大小
    self.mCellSize = ui.getImageSize("jd_5.png")
    --
    self:createTabView()
    -- 兑换列表
    self:createListView()
end

-- 创建导航控件
function ArenaExchangeLayer:createTabView()
    -- 创建导航控件
    local tabViewSize = cc.size(self.mListBgSize.width - 20, self.mListBgSize.height - 3)
    local TabView = require("Common.TabView")
    self.mTempTabView = TabView.new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default= 1,
        tabList= {{text = TR("奖励兑换"), tag = ArenaExchangePageType.eNoneRank},
            {text = TR("排名兑换"), tag = ArenaExchangePageType.eRank}},    -- 需要显示tab 按钮的列表
        tabMargin = 10,              -- tab 按钮间的间隙
        tabPosition = TabView.eTop, -- tab 按钮相对于cell的位置
        tabAlign = TabView.eLeft,  -- tab 按钮相对于cell的排列方式
        cellSize = tabViewSize, -- cell 显示区域大小
        cellHandler= function(parent, index)    -- 属性cell页面的回调
            self.mCurrPageType = index
            if self.mListView then
                self:refreshList()
            end
        end,
        changedHandler= function(toIndex, fromIndex) -- 切换页面的回调
        -- Todo
        end,
    })
    self.mTempTabView:setPosition(cc.p((self.mBgSize.width - self.mListBgSize.width) / 2 , 60))
    self.mBgSprite:addChild(self.mTempTabView)

    if allowRankShop(self.mRankShopInfo, self.mHistoryMaxRank, self.mHistoryMaxStep) then
        self.mTempTabView:setBubbleNumber(ArenaExchangePageType.eRank, 0)
    end
end

-- 列表的tableview
function ArenaExchangeLayer:createListView()
    -- 创建列表的背景图
    local tempSprite = cc.Sprite:create("jd_14.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2 - 10, self.mListBgSize.height / 2 + 60))
    self.mBgSprite:addChild(tempSprite)

    -- 空列表的提示
    self.mEmptySprite =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("已兑换完毕"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    self.mEmptySprite:setPosition(cc.p(self.mBgSize.width / 2 - 10, self.mListBgSize.height / 2 + 60))
    self.mBgSprite:addChild(self.mEmptySprite)
    self.mEmptySprite:setVisible(false)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(10)
    self.mListView:setContentSize(cc.size(self.mListBgSize.width - 20, self.mListBgSize.height))
    self.mListView:setPosition(cc.p(10, 0))
    tempSprite:addChild(self.mListView)
    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function ArenaExchangeLayer:refreshList()
    self.mListView:removeAllItems()
    local cellCount = 0
    if self.mCurrPageType == ArenaExchangePageType.eNoneRank then
        cellCount = #self.mNoneRankShopInfo
    elseif self.mCurrPageType == ArenaExchangePageType.eRank then
        cellCount = #self.mRankShopInfo
    end

    for index = 1, cellCount do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index)
    end
    self.mEmptySprite:setVisible(cellCount == 0)
end

-- 刷新列表中的一条记录
function ArenaExchangeLayer:refreshListItem(index)
    if index < 1 then
        return
    end
    local player = NetworkResData:getPlayerInfo()
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    -- cell的背景图
    local cellBgSprite = cc.Sprite:create("jd_5.png")
    cellBgSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(cellBgSprite)

    -- 当前cell需要显示的数据
    local tempData
    if self.mCurrPageType == ArenaExchangePageType.eNoneRank then
        tempData = self.mNoneRankShopInfo[index]
    elseif self.mCurrPageType == ArenaExchangePageType.eRank then
        tempData = self.mRankShopInfo[index]
    end
    if tempData then
        require("Config.PvpShopModel")
        local sid = tempData.ShopId or tempData.Id
        local configData = sid and PvpShopModel.items[sid]
        local typeId = tempData.TypeId or tempData.ResourceTypeSub or (configData and configData.typeID) or 1605
        local needCoin = tonumber(tempData.NeedPVPCoin or tempData.Price or (configData and configData.needPVPCoin)) or 0
        local buyNum = tonumber(tempData.BuyNum) or 0
        local buyTotalNum = tonumber(tempData.BuyTotalNum) or 0
        -- 可兑换卡牌的名字
        local cardQuality = GetResourceQuality(typeId, tempData.ModelId)
        local tempLabel = ui.newLabel({
            text = GetResourceName(typeId, tempData.ModelId),
            font = _FONT_TITLE,
            size = 24,
            color = GetColorByQuality(cardQuality, 1),
--            needShadow = true,                  -- 是否需要阴影
            needOutLine = true,                  -- 是否需要描边
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mCellSize.width / 2,
            y = self.mCellSize.height * 0.9,
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
        lvItem:addChild(tempLabel)
        -- 兑换的卡牌
        local tempCard, cardAtts = createCardNode({
            resourceTypeSub = typeId, -- 资源类型
            modelId = tempData.ModelId,  -- 模型Id
            num = tempData.Num, -- 资源数量
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eDebris},
            isTouch = true, --是否可点击
        })
        -- local tempStarNode = cardAtts[CardShowAttr.eStar] and cardAtts[CardShowAttr.eStar].node
        -- if tempStarNode then
        --     local tempSize = tempCard:getContentSize()
        --     tempStarNode:setPosition(cc.p(tempSize.width / 2, -20))
        -- end

        tempCard:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height * 0.7))
        lvItem:addChild(tempCard)

        -- 需要的声望
        local pvpCoinImg = GetPlayerAttrImage(ResourcetypeSub.ePVPCoin)
        tempLabel = ui.newLabel({
            text = string.format("{%s}{FFFFFF,%s}%d", pvpCoinImg, _FONT_DEFAULT, needCoin),
            size = 22,
            color = ColorList.ccWhite,
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mCellSize.width / 2,
            y = self.mCellSize.height * 0.5,
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
        lvItem:addChild(tempLabel)

        -- 兑换记录对应的配置信息
        require("Config.PvpShopModel")
        local configData = PvpShopModel.items[tempData.ShopId]
        local allow, hint = false, string.format("Không tìm thấy mục ShopId %d trong cấu hình", tempData.ShopId)
        if configData then
            local tempLabeList = {}

            -- 每日可兑换的次数
            if configData.perMaxNum > 0 then
                local tempCount = configData.perMaxNum - tempData.BuyNum
                tempLabel = ui.newLabel({
                    text = string.format(TR("每日兑换:{6C0101}%d/%d"), tempCount, configData.perMaxNum),
                    size = 22,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_VALIGN_CENTER,
                })
                tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                lvItem:addChild(tempLabel)
                table.insert(tempLabeList, tempLabel)
            end

            -- 总限购次数
            if configData.totalMaxNum > 0 then
                local tempCount = configData.totalMaxNum - tempData.BuyTotalNum
                tempLabel = ui.newLabel({
                    text = string.format(TR("总次数:{6C0101}%d/%d"), tempCount, configData.totalMaxNum),
                    size = 22,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_VALIGN_CENTER,
                })
                tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                lvItem:addChild(tempLabel)
                table.insert(tempLabeList, tempLabel)
            end
            -- 玩家阶数限制
            if configData.needStep > 0 then
                tempLabel = ui.newLabel({
                    text = string.format(TR("决斗场阶数:{6C0101}%d"), configData.needStep),
                    size = 22,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_VALIGN_CENTER,
                })
                tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                lvItem:addChild(tempLabel)
                table.insert(tempLabeList, tempLabel)
            end

            -- 玩家最高排名限制
            if configData.needRank and configData.needRank > 0 then
                tempLabel = ui.newLabel({
                    text = string.format(TR("需要最高排名:{6C0101}%d"), configData.needRank),
                    size = 22,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_VALIGN_CENTER,
                })
                tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                lvItem:addChild(tempLabel)
                table.insert(tempLabeList, tempLabel)
            end

            local tempStartPosY = self.mCellSize.height * (#tempLabeList > 2 and 0.4 or 0.36)
            for i, tempLabel in pairs(tempLabeList) do
                tempLabel:setPosition(cc.p(self.mCellSize.width / 2, tempStartPosY - (i - 1) * 30))
            end

            local playerInfo = NetworkResData:getPlayerInfo()
            local function checkAllowExheange()
                local ret, hint = true, ""
                if configData.perMaxNum > 0 and tempData.BuyNum >= configData.perMaxNum then
                    return false, TR("今日兑换次数已用完，明日再来")
                end

                if configData.totalMaxNum > 0 and tempData.BuyTotalNum >= configData.totalMaxNum then
                    return false, TR("您已兑换了该物品。")
                end

                if configData.needStep > 1 and self.mHistoryMaxStep < configData.needStep then
                    return false, string.format(TR("%d阶即以上决斗场可以兑换该物品"), configData.needStep)
                end

                if self.mHistoryMaxStep == configData.needStep then
                    if configData.needRank and configData.needRank > 0 and self.mHistoryMaxRank > configData.needRank then
                        return false, string.format(TR("最高排名达到%d名后可以兑换该物品"), configData.needRank)
                    end
                end

                if  NetworkResData:getPlayerAttr(ResourcetypeSub.ePVPCoin) < needCoin then
                    return false, TR("声望不足")
                end

                return true, ""
            end
            allow, hint = checkAllowExheange()
        end

        -- 兑换按钮
        local tempBtn = ui.newButton({
            normalImage = allow and "c_7.png" or "c_84.png",
            text = TR("兑换"),
            fontSize = 25,
            textColor = ColorList.ccBtnText, -- allow and ColorList.ccBtnText or cc.c3b(0xA8, 0xA8, 0xA8),
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(self.mCellSize.width / 2, self.mCellSize.height * 0.13),
            clickAction = function()
                if not allow then
                    ui.showFlashView({parent = self, text = hint,})
                    return
                end

                local curBuyNum = tempData.BuyNum or 0
                local curBuyTotal = tempData.BuyTotalNum or 0
                local canBuyCnt_1 = (needCoin > 0) and math.floor(NetworkResData:getPlayerAttr(ResourcetypeSub.ePVPCoin) / needCoin) or 99
                local canBuyCnt_2 = (configData.perMaxNum > 0) and (configData.perMaxNum - curBuyNum) or 99
                if configData.totalMaxNum > 0 then
                    canBuyCnt_2 = math.min(configData.totalMaxNum - curBuyTotal, canBuyCnt_2)
                end
                local canBuyCnt = math.min(canBuyCnt_1, canBuyCnt_2)
                if canBuyCnt < 1 then
                    ui.showFlashView({parent = self, text = TR("已达到兑换上限或声望不足")})
                    return
                end

                if canBuyCnt >= 5 then
                    local layer = require("Bag.GoodsCountInputLayer").new{
                        title       = TR("兑换数量"),
                        goodsData   = {GoodsModelId = tempData.ModelId},
                        maxCount    = canBuyCnt,
                        show        = {
                            price = {type = ResourcetypeSub.ePVPCoin, price = needCoin},
                            intro = {},
                        },
                        callback    = function(status, num)
                            if status == 0 then
                                self:PVPShopBuyRequest(sid, num)
                            end
                        end
                    }
                    self:addChild(layer)
                else
                    self:PVPShopBuyRequest(sid, 1)
                end
            end,
        })
        lvItem:addChild(tempBtn)
    end
end

function ArenaExchangeLayer:PVPShopBuyRequest(shopId, num)
    LoadingWait:begin(self)    --
    HttpRequest("PVPShop", "PVPShopBuy", {shopId, num}, -- {ShopId = shopId, Num = num}
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                local tempList
                if self.mCurrPageType == ArenaExchangePageType.eNoneRank then
                    tempList = self.mNoneRankShopInfo
                elseif self.mCurrPageType == ArenaExchangePageType.eRank then
                    tempList = self.mRankShopInfo
                end
                for index, item in pairs(tempList) do
                    if item.ShopId == shopId then
                        item.BuyNum = item.BuyNum + num
                        item.BuyTotalNum = item.BuyTotalNum + num
                        self:refreshListItem(index)
                        break
                    end
                end
                if allowRankShop(self.mRankShopInfo, self.mHistoryMaxRank, self.mHistoryMaxStep) then
                    self.mTempTabView:setBubbleNumber(ArenaExchangePageType.eRank, 0)
                else
                    self.mTempTabView:setBubbleNumber(ArenaExchangePageType.eRank, -1)
                end

                ui.showFlashView({parent = self, text = TR("兑换成功"),})
            end

            local pvpCoinImg = GetPlayerAttrImage(ResourcetypeSub.ePVPCoin)
            local pvpCoin = NetworkResData:getPlayerAttr(ResourcetypeSub.ePVPCoin)
            self.mCurrPVPCoin:setString(string.format(TR("{FFFFFF,%s}当前声望：{%s}{FFFFFF,%s}%d"),
                _FONT_TITLE, pvpCoinImg, _FONT_HELVETICA, pvpCoin))
        end)
end

return ArenaExchangeLayer