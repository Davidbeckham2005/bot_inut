--[[
    文件名：XzyyStoreScene
	描述：血战妖域妖灵商店
	创建人：黄涛（大）
	创建时间：2015.05.25
-- ]]
require("Config.BddWraithShopRelation")

local XzyyStoreScene = class("XzyyStoreScene", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_37.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end
    }))
end)


local yeqian = {
    eRole = 1,
    ePurple = 2,
    eGold = 3,
    eReward = 4,
}
--[[
-- returnCallback:回调函数
-- maxStar:历史最高星
-- storeInfor:商店信息
-- feats:战功
-- ]]
function XzyyStoreScene:ctor(pagrams)
    self.mStart = pagrams.maxStar
    self.mShopInfor = pagrams.storeInfor
    self.mFeats = pagrams.feats
    self.mCallFunc= pagrams.callFunc

    self.mCellList = {}

    self:getInitEquipment()
    self:initData()
    self:requestInfor()
end
function XzyyStoreScene:createUi(star)

    -- 创建列表的背景图
    local tempSprite = cc.Sprite:create("jd_14.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2 - 10 , self.mBgSize.height / 2 - 40))
    self.mBgSprite:addChild(tempSprite)

    self.mBgSize = self.mBgSprite:getContentSize()

    local descLabel = ui.newLabel({
        text        = TR("装备需要进阶到10,并且将装备卸下之后才能兑换哦!"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 20,
    })
    descLabel:setAnchorPoint(cc.p(0,0.5))
    descLabel:setPosition(cc.p(130,480))
    descLabel:setVisible(false)
    self.mBgSprite:addChild(descLabel)

    --tableLayer
    local function cellOfPage(parent, idx)
        self.mCellList = {}

        descLabel:setVisible(idx == yeqian.eRole)
        if idx == 1 then
            self.mIndex = yeqian.eRole
            self.mCellList = clone(self.tabRoleInfo)

            if self.mRefresh then
                self:createItems()
                self.mRefresh = nil
            end
        elseif idx == 2 then
            self.mIndex = yeqian.ePurple
            self.mCellList = clone(self.tabZzInfo)
        elseif idx == 3 then
            self.mIndex = yeqian.eGold
            self.mCellList = clone(self.tabCzInfo)
        elseif idx == 4 then
            self.mIndex = yeqian.eReward
            self.mCellList = clone(self.tabRewardInfo)
        end
        self:createListview(self.mCellList)
        self:createRoleListview()
        
    end
    self.mTabLayer = require("Common.TabView").new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  = cc.size(0, 0),
        default = 1,
        isVert = false,
        tabList = {
            { x = 50, y = 0, text = TR("主角")},
            { x = 200, y = 0, text = TR("紫装")},
            { x = 350, y = 0, text = TR("橙装")},
            { x = 500, y = 0, text = TR("奖励")},
        },
        cellHandler = cellOfPage,
        changedHandler = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(50, 500))
    self.mBgSprite:addChild(self.mTabLayer)


    if self.mIsRed == true then
        if self.mTabLayer then
            self.mTabLayer:setBubbleNumber(4, 0)
        end
    else
        if self.mTabLayer then
            self.mTabLayer:setBubbleNumber(4, -1)
        end
    end

--    --小底图
--    local smallBgSprite = cc.Sprite:create("xzyy_5.jpg")
--    smallBgSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5 , self.mBgSprite:getContentSize().height * 0.45))
--    self.mBgSprite:addChild(smallBgSprite)

    --历史最高星
    local star  = ui.newLabel({
        text = string.format(TR("最高星数:%d"), self.mStart or 0),
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true
    })
    star:setAnchorPoint(cc.p(0,0.5))
    star:setPosition(cc.p(self.mBgSize.width * 0.62 , self.mBgSize.height * 0.825))
    self.mBgSprite:addChild(star)

    --战功
    self.mZhangong  = ui.newLabel({
        text = string.format("{db_1124.png}%d",self.mFeats),
        size = 24,
        font = _FONT_PANGWA,
        needOutLine = true
    })
    self.mZhangong:setPosition(cc.p(self.mBgSize.width * 0.84 , self.mBgSize.height * 0.825))
    self.mBgSprite:addChild(self.mZhangong)


--    self:createListview()

end
function XzyyStoreScene:onEnterTransitionFinish()
--    self:requestInitData()
end

function XzyyStoreScene:initData()
    --分成商店和奖励
    self.tabLzInfo = {}
    self.tabZzInfo = {}
    self.tabCzInfo = {}
    self.tabRewardInfo = {}
    self.mCellList = {}
    self.mIsRed = false
    local shopConfig = clone(BddWraithShopRelation.items)
    for k, v in ipairs(shopConfig) do
        v.TodayBuyCount = 0 --默认没有买过
        v.TotalBuyCount = 0
        if self.mShopInfor and table.nums(self.mShopInfor) > 0 then
            for i,b in ipairs(self.mShopInfor) do  --从服务器返回的数据中查看是否买过和是否达到最大次数限制   并放入基础数据中
            if b.ShopId == v.ID then
                v.TodayBuyCount = b.TodayBuyCount
                v.TotalBuyCount = b.TotalBuyCount
            end
            end
        end
        if v.tabOrder == 1 then
            table.insert(self.tabZzInfo, v)
        elseif v.tabOrder == 2 then
            table.insert(self.tabCzInfo, v)
        else
             if self.mIsRed == false then
                if (self.mFeats >= v.needNum) and
                        (self.mStart >= v.needStarNum) and
                        (v.perMaxNum > 0 and v.perMaxNum > v.TodayBuyCount or v.perMaxNum == 0) and
                        (v.totalMaxNum > 0 and v.totalMaxNum > v.TotalBuyCount or v.totalMaxNum == 0) then
                    self.mIsRed = true
                end
            end
            table.insert(self.tabRewardInfo, v)
        end
    end
    table.sort( self.tabRewardInfo, function (a, b)
        if a.TotalBuyCount ~= b.TotalBuyCount then
            return a.TotalBuyCount < b.TotalBuyCount
        elseif a.needStarNum ~= b.needStarNum then
            return a.needStarNum < b.needStarNum
        end
    end)

    if self.mIndex == yeqian.eRole then
    elseif self.mIndex == yeqian.ePurple then
        self.mCellList = clone(self.tabZzInfo)
    elseif self.mIndex == yeqian.eGold then
        self.mCellList = clone(self.tabCzInfo)
    elseif self.mIndex == yeqian.eReward then
        self.mCellList = clone(self.tabRewardInfo)
    end

    if self.mIsRed == true then
        if self.mTabLayer then
            self.mTabLayer:setBubbleNumber(4, 0)
        end
    else
        if self.mTabLayer then
            self.mTabLayer:setBubbleNumber(4, -1)
        end
    end

    if self.mCallFunc then
        if self.mIsRed == true then
            self.mCallFunc(1,self.mFeats,self.mShopInfor)
        else
            self.mCallFunc(0,self.mFeats,self.mShopInfor)
        end
    end

end

function XzyyStoreScene:initRoleData()
    self.tabRoleInfo = {}

    local tempInfor = clone(BddEquipShopRelation.items)
    for i ,v in ipairs(tempInfor) do
        local isfull = false
        for j,v2 in pairs(self.mEquipmentInfor) do
            if v2.Id == v.ID then
                if (v2.Num or v2.BuyCount or 0) >= (v.totalMaxNum or 0) then
                    isfull = true
                end
                break
            end
        end

        if not isfull then
            table.insert(self.tabRoleInfo, v)
        end
    end
    if self.mIndex == yeqian.eRole then
        self.mCellList = clone(self.tabRoleInfo)
    end

end
function XzyyStoreScene:createRoleListview()

    if not self.mListView then
        self.mListView = ccui.ListView:create()
        self.mListView:setDirection(ccui.ScrollViewDir.vertical)
        self.mListView:setBounceEnabled(true)
        self.mListView:setContentSize(cc.size(self.mBgSize.width, self.mBgSize.height * 0.62))
        self.mListView:setPosition(cc.p(self.mBgSize.width * 0.1, self.mBgSize.height * 0.10))
        self.mListView:setTouchEnabled(true)
        self.mBgSprite:addChild(self.mListView)
        self:createItems()
    else
        self.mListView:setVisible(self.mIndex == yeqian.eRole)
    end
end

--获取未上阵的装备
function XzyyStoreScene:getInitEquipment()
    self.mUnequipList = NetworkResData:getUnequipList(true, false)
end

function XzyyStoreScene:createItems()
    if self.mListView then
        self.mListView:removeAllItems()
    end

    for i , v in pairs(self.mCellList) do
        local cellSize = cc.size(880, 160)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local bgSprite = ccui.Scale9Sprite:create("c_80.png")
        bgSprite:setPreferredSize(cc.size(860,150))
        cell:addChild(bgSprite)
        bgSprite:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.48))

        local view = ccui.ListView:create()
        view:setContentSize(cc.size(580,150))
        view:setDirection(ccui.ScrollViewDir.horizontal)
        view:setTouchEnabled(true)
        view:setBounceEnabled(true)
        view:setAnchorPoint(cc.p(0, 0))
        view:setPosition(cc.p(40, 0))
        cell:addChild(view)

        --
        local function addItemToView(itemNode)
            local tempSize = cc.size(itemNode:getContentSize().width + 25, 150)
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(tempSize)
            view:pushBackCustomItem(lvItem)

            lvItem:addChild(itemNode)
            itemNode:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.6))
        end

        local useData = AnalysisStrResList(v.useEquip)
        local equipment = {}
        local totalEquipCount = 0
        local needEquipCount = (#useData > 0 and (tonumber(useData[1].count) or 1)) or 0
        if #useData > 0 then
            for _, v2 in pairs(self.mUnequipList) do
                if v2.EquipModelId == useData[1].modelId and v2.Step == v.equipStepNum then
                    table.insert(equipment, v2)
                    totalEquipCount = totalEquipCount + math.max(1, tonumber(v2.Num) or 1)
                end
            end

            -- 兑换需要的装备
            local tempCard, cardAttr = createCardNode({resourceTypeSub = useData[1].resourcetypeSub,
                modelId = useData[1].modelId,
                num = useData[1].count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eStep}, isTouch = true})
            local tempLabel = cardAttr[CardShowAttr.eNum] and cardAttr[CardShowAttr.eNum].label
            tempLabel:setString(string.format("%.0f/%.0f", totalEquipCount, needEquipCount))
            --
            tempLabel = cardAttr[CardShowAttr.eStep] and cardAttr[CardShowAttr.eStep].label
            tempLabel:setString(v.equipStepNum)

            addItemToView(tempCard)
        end
        --

        -- 兑换需要消耗的战功
        local tempCard, cardAttr = createCardNode({resourceTypeSub = ResourcetypeSub.eMerit,
            num = 10,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}})
        local tempLabel = cardAttr[CardShowAttr.eNum] and cardAttr[CardShowAttr.eNum].label
        tempLabel:setString(string.format("%d/%d",self.mFeats, v.needNum))
        addItemToView(tempCard)

        -- 兑换的箭头图标
        local tempSprite = ui.newSprite("c_35.png")
        tempSprite:setRotation(-90)
        addItemToView(tempSprite)

        -- 兑换可得到的物品
        local outputData = AnalysisStrResList(v.outResource)
        for _, item in pairs(outputData) do
            local tempCard = createCardNode({resourceTypeSub = item.resourcetypeSub,
                modelId = item.modelId,
                num = item.count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}, isTouch = true})
            addItemToView(tempCard)
        end

        --兑换
        local button = ui.newButton({
            normalImage = "c_7.png",
            text = TR("兑换"),
            clickAction = function()
                if needEquipCount > 0 and totalEquipCount < needEquipCount then
                    ui.showFlashView({text = TR("兑换条件不足！")})
                    return
                end

                if  self.mFeats < v.needNum then
                    ui.showFlashView({text = TR("战功不足！")})
                    return
                end
                local IdList = {}
                local remaining = needEquipCount
                for _, v2 in ipairs(equipment) do
                    if remaining <= 0 then break end
                    local take = math.min(remaining, math.max(1, tonumber(v2.Num) or 1))
                    for _ = 1, take do
                        table.insert(IdList, v2.Id)
                    end
                    remaining = remaining - take
                end

                HttpRequest("BddInfo","EquipShopExchange", {v.ID, IdList}, function(event)
                    if event and event.Status == 0 then
                        self.mEquipmentInfor = event.Value.EquipShopInfo
                        self.mFeats = event.Value.Feats
                        self.mZhangong:setString(string.format("Chiến Công hiện có:{db_1124.png}%d",event.Value.Feats))

                        -- Universal Stack: HttpClient already applied Avatar.EquipInfo (Num decrement / Num<=0 delete)
                        self:getInitEquipment()

                        self:initRoleData()
                        self:createItems()

                        if self.mCallFunc then
                            if self.mIsRed == true then
                                self.mCallFunc(1, self.mFeats, self.mShopInfor)
                            else
                                self.mCallFunc(0, self.mFeats, self.mShopInfor)
                            end
                        end


                        ShowRewardGoods(event.Value.BaseGetGameResourceList)
                    end

                end)

            end
        })
        cell:addChild(button)
        button:setPosition(cc.p(720, 80))
        if self.mListView then
            self.mListView:pushBackCustomItem(cell)
        end
        
    end
end

function XzyyStoreScene:createListview()

    if  not self.mSliderView then
        self.mSliderView = require("Common.SliderTableView").new({width = self.mBgSize.width * 0.82,
            height = self.mBgSize.height * 0.75,
            isVertical = false,
            selectIndex = self.mMiddleIndex,
            selItemOnMiddle = false,
            itemCountOfSlider = function(sliderView)
                local tempCount = 0
                if self.mIndex == yeqian.eBlue then
                    tempCount = #self.tabLzInfo
                elseif self.mIndex == yeqian.ePurple then
                    tempCount = #self.tabZzInfo
                elseif self.mIndex == yeqian.eGold then
                    tempCount = #self.tabCzInfo
                elseif self.mIndex == yeqian.eReward then
                    tempCount = #self.tabRewardInfo
                end

                return tempCount
            end,
            itemSizeOfSlider = function(sliderView)
                return self.mBgSize.width * 0.21, self.mBgSize.height * 0.75
            end,
            sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
                if self.mIndex == yeqian.eRole then
                    return
                end
               local index = index +1
               local tempList = self.mCellList
                if (itemNode) then
                    local cellSize = cc.size(self.mBgSize.width * 0.21, self.mBgSize.height * 0.75)

                    local cellBgSprite = cc.Sprite:create("jd_5.png")
                    cellBgSprite:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2))
                    itemNode:addChild(cellBgSprite)

                    --创建宝物
                    local tempReward = splitStrBySep(tempList[index].outResource, ",")
                    local card = createCardNode({resourceTypeSub = tempReward[1], modelId = tempReward[2], num = tempReward[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eBorder, CardShowAttr.eName}, isTouch = true})
                    itemNode:addChild(card)
                    card:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.78))

                    --兑换需要的功勋

                    local zhangong  = ui.newLabel({
                        text = string.format("{db_1124.png}: %d",tempList[index].needNum),
                        size = 23,
                        font = _FONT_PANGWA,
                        needOutLine = true
                    })
                    zhangong:setPosition(cc.p(cellSize.width * 0.5 , cellSize.height * 0.55))
                    itemNode:addChild(zhangong)

                    --需要星星达到
                    local needStar  = ui.newLabel({
                        text = string.format(TR("{000000}最高星数: {6c0101}%d"),tempList[index].needStarNum),
                        size = 23,
                    })
                    needStar:setPosition(cc.p(cellSize.width * 0.5 , cellSize.height * 0.32))
                    itemNode:addChild(needStar)

                    --次数限制
                    local buyNumLabelT
                    local buyNumLabelA

                    --购买按钮
                    local buyBtn
                    buyBtn = ui.newButton({
                        normalImage = "c_7.png",
                        text = TR("购买"),
                        clickAction= function()
                        --                 self:requestBuy(tempList[i].ID)
                            LoadingWait:begin(self)
                            HttpRequest("BddInfo","BuyShop", {tempList[index].ID}, function(event)
                                LoadingWait:ends()
                                if event and event.Status == 0 then
                                    self.mShopInfor = event.Value.BuyShopInfo
                                    self.mFeats = event.Value.Feats
                                    self.mZhangong:setString(string.format("{db_1124.png}%d",event.Value.Feats))
                                    self:initRoleData()
                                    self:initData()
                                    self.mRefresh = true

                                    self.mSliderView:reloadData()
                                    ui.showFlashView({parent = self, text = TR("购买成功！")})
                                end

                            end)
                        end,
                    })
                    buyBtn:setPosition(cc.p(cellSize.width * 0.5 , cellSize.height * 0.2))
                    itemNode:addChild(buyBtn)

                    if tempList[index].perMaxNum > 0 then
                        buyNumLabelT = ui.newLabel({
                            text = string.format(TR("{000000}今日限购: {6c0101}%d/%d"),tempList[index].TodayBuyCount, tempList[index].perMaxNum),
                            size = 23,
                        })
                        itemNode:addChild(buyNumLabelT)
                        buyNumLabelT:setPosition(cc.p(cellSize.width * 0.5 , cellSize.height * 0.45))

                        if tempList[index].TodayBuyCount >= tempList[index].perMaxNum then --达到次数限制不能点击购买
                            buyBtn:setEnabled(false)
                            buyBtn:loadTextures("c_84.png", "c_84.png")
                        end
                    elseif tempList[index].totalMaxNum >0 then
                        buyNumLabelA = ui.newLabel({
                            text = string.format(TR("{000000}总限购: {6c0101}%d/%d"),tempList[index].TotalBuyCount, tempList[index].totalMaxNum),
                            size = 23,
                        })
                        itemNode:addChild(buyNumLabelA)
                        buyNumLabelA:setPosition(cc.p(cellSize.width * 0.5 , cellSize.height * 0.45))

                        if tempList[index].TotalBuyCount >= tempList[index].totalMaxNum then --达到次数限制不能点击购买
                            buyBtn:setEnabled(false)
                            buyBtn:loadTextures("c_84.png", "c_84.png")
                        end
                    end

                    if tempList[index].needStarNum > self.mStart or tempList[index].needNum > self.mFeats then
                        buyBtn:setEnabled(false)
                        buyBtn:loadTextures("c_84.png", "c_84.png")
                    end
                end
            end,
            selectItemChanged = function(sliderView, selectIndex)
            -- 如果和原来的值相同，则直接返回
                if (self.mMiddleIndex == selectIndex) then
                    return
                end
                self.mMiddleIndex = selectIndex
            end,
            sliderDidScrollBegin = function(sliderView)
            -- Todo
            end,
            sliderDidScrollEnd = function(sliderView)
            -- Todo
            end})
        self.mSliderView:setPosition(cc.p(self.mBgSize.width * 0.49, self.mBgSize.height * 0.43))
        self.mBgSprite:addChild(self.mSliderView)
    else
        self.mSliderView:setVisible(self.mIndex ~= yeqian.eRole)
        if self.mIndex ~= yeqian.eRole then
            self.mSliderView:reloadData()
        end
    end

end

function  XzyyStoreScene:requestInfor()
    HttpRequest("BddInfo","EquipShopInfo", {}, handler(self, self.responseInfor))
end
function  XzyyStoreScene:responseInfor(event)
    if event and event.Status == 0 then
        self.mEquipmentInfor = event.Value.EquipShopInfo
        self:initRoleData()
        self:createUi()
    end
end

return XzyyStoreScene
