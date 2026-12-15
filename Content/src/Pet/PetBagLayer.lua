--[[
    文件名: PetBagLayer.lua
    描述: 灵宠界面
    创建人: wangzhi
    创建时间:  2016.11.11
--]]

-- TabCtrl标签tag
PetHomeTab = {
    ePet            = 1, -- 宠物
    ePetDebris      = 2, -- 宠物碎片
}

local PetHomeTab = PetHomeTab

local PetHomeTabInfo = {
    [PetHomeTab.ePet]      = require("Bag.BagExPet"),
    [PetHomeTab.ePetDebris]= require("Bag.BagExPetDebris"),
}

-- 右边操作按钮标识
local OptionBtnTag = {
    eFuse     = 1,     -- 合成
    eLvUp     = 2,     -- 升级
    eTal      = 3,     -- 天赋
    eLian     = 4,     -- 炼化
    eTeam     = 5,     -- 前往上阵
}

local cntOfRow  = 4     -- 行
local cntOfCol  = 4     -- 列

local localTableSort = table.sort
local NetworkResData = NetworkResData
local PetHelper      = PetHelper
local ipairs         = ipairs


local PetBagLayer = class("PetBagLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        title           = TR("宠物背包"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
      }))
end)

--[[
    params:
    Table param:
    {
        selectTag  : 选中标签页 1:战宠,2:战宠碎片
        initIdList : 当前选中哪一个头像 实例id
    }
--]]
function PetBagLayer:ctor(params)
    -- 背包列表 用于存放背包数据
    self.mGoodsData = {}

    -- 参数
    self.mParams   = params or {}
    -- 当前选中页签
    self.mCurTab   = params.selectTag or PetHomeTab.ePet

    -- 静态UI
    self:setUI()

    -- tabview
    self.mTabCtrl = self:createTabView(cc.size(460, 503))
    self.mTabCtrl:setPosition(32, 15)
    self.mBgSprite:addChild(self.mTabCtrl)
end

function PetBagLayer:setUI()
    -- 背景图片
    local bgSprite = self.mBgSprite
    self.mBgSize   = bgSprite:getContentSize()

    -- 右边物品信息展示
    self.mGoodsInfoViewSize = cc.size(650, 416)
    self.mGoodsInfoList = self:createGoodsInfoList(self.mGoodsInfoViewSize)
    self.mGoodsInfoViewSize.width = 600
    self.mGoodsInfoList:setAnchorPoint(cc.p(1, 0))
    self.mGoodsInfoList:setPosition(self.mBgSize.width - 40, 90)
    self.mBgSprite:addChild(self.mGoodsInfoList, 1)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png")
    tmpSprite:setAnchorPoint(cc.p(0, 0.5))
    tmpSprite:setPosition(10, 516)
    tmpSprite:setScaleX(1.6)
    self.mBgSprite:addChild(tmpSprite, 1)

    local bgImageInfo = {
        {
            img = "c_85.jpg",
            anchorPoint = cc.p(0.5, 0),
            position = cc.p(self.mBgSize.width / 2, 20),
        },
        {
            img = "bb_2.png",
            anchorPoint = cc.p(1, 0),
            position = cc.p(self.mBgSize.width - 38, 29),
        },
    }
    for _, v in ipairs(bgImageInfo) do
        local bg = cc.Sprite:create(v.img)
        bg:setAnchorPoint(v.anchorPoint or cc.p(0.5, 0.5))
        bg:setPosition(v.position)
        self.mBgSprite:addChild(bg)
    end

    -- 创建底部物品操作按钮
    self:createOptionButtons()
end

function PetBagLayer:createTabView(viewSize)
    local selectTag = self.mParams.selectTag == 2 and self.mParams.selectTag or 1

    local function tabCellHandler(parent, idx)
        if not self.mGoodsData[idx] then
            self:loadData(idx)
        end

        self.mCurTab = idx
        local pageSize = cc.size(viewSize.width, viewSize.height - 30)

        -- 保存pageView信息
        self.mPageView = {
            view = nil,
            size = nil,
            pageContext = {}
        }
        local pageView = require("Common.PageView").new{
            pageSize = pageSize,
            pageCount = self:calcPageCnt(idx),
            numberHandler = function()
                return self:calcPageCnt(idx)
            end,
            cellHandler = function(parent, pageIdx)
                self.mPageView.size = cc.size(viewSize.width, viewSize.height - 40)

                -- 创建page页内容(16个格子)
                local pageContext = self:createPageContext(self.mPageView.size, idx, pageIdx)
                parent:addChild(pageContext)

                self.mPageView.pageContext[pageIdx] = pageContext
            end,
            changedHandler = function(to, from)
                self.mPageView.curPage = to
            end,
        }
        pageView:setAnchorPoint(cc.p(0, 0))
        pageView:setPosition(-5, 10)
        parent:addChild(pageView)

        self.mPageView.view = pageView

        self:setSelectedCursel(idx, 1, 1)
    end

    local function tabChangedHandler(toIdx, fromIdx)
    end

    local tabInfo = {}
    for i = 1, table.maxn(PetHomeTabInfo) do
        local tempData = PetHomeTabInfo[i] 
        if tempData then
            table.insert(tabInfo, {tag = i, text = tempData.name})
        end
    end

    local tabCtrl = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = viewSize,
        tabMargin      = 0,
        tabAlign       = 4,             -- 按钮左对齐
        default        = self.mCurTab,  -- 默认选中页
        itemScaleY     = 0.85,
        itemScaleX     = 0.85,
        cellHandler    = tabCellHandler,
        changedHandler = tabChangedHandler,
        tabList        = tabInfo,
    })

    return tabCtrl
end

-- 刷新界面
function PetBagLayer:refreshView()
    self.mSelectedGoodData = nil
    self:loadData(self.mCurTab)
    -- 刷新PageView
    self:reloadPageViewData()
    -- 刷新钻石金币
    self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
end

-- 加载数据
function PetBagLayer:loadData(tag)
    self.mGoodsData = self.mGoodsData or {}

    local config = {
        [PetHomeTab.ePet]       = self.loadPetData,
        [PetHomeTab.ePetDebris] = self.loadPetDebrisData,
    }

    if tag then
        self.mGoodsData[tag] = (config[tag] and config[tag](self))
    else
        for k in pairs(self.mGoodsData) do
            self.mGoodsData[k] = (config[k] and config[k](self))
        end
    end
end

-- 加载宠物信息（O(1)阵位判定 + 合并未上阵同模型白板Lv1宠物）
function PetBagLayer:loadPetData()
    local rawPets = NetworkResData:getPetList(false) or {}
    local inTeamMap = {}
    local slotInfos = NetworkResData:getFormationInfo(false).SlotInfos or {}
    for _, slot in ipairs(slotInfos) do
        if slot.Pet and type(slot.Pet) == "table" and slot.Pet.Id and slot.Pet.Id ~= "" then
            inTeamMap[slot.Pet.Id] = true
        end
    end

    local petList = {}
    local cleanStacks = {}
    for _, pet in ipairs(rawPets) do
        local isInTeam = inTeamMap[pet.Id] == true
        local isClean = (not isInTeam)
            and ((pet.Lv or 1) <= 1)
            and ((pet.Layer or 0) <= 0)
            and ((not pet.TalentInfoList) or next(pet.TalentInfoList) == nil)
        if isClean and pet.ModelId then
            local existing = cleanStacks[pet.ModelId]
            if existing then
                existing.Num = (existing.Num or 1) + 1
            else
                local copy = {
                    Id = pet.Id,
                    ModelId = pet.ModelId,
                    Lv = pet.Lv or 1,
                    Layer = pet.Layer or 0,
                    CanUseTalNum = pet.CanUseTalNum or 0,
                    TotalNum = pet.TotalNum or 0,
                    BuffId = pet.BuffId or 0,
                    TalentInfoList = pet.TalentInfoList or {},
                    Num = 1,
                    _inFormation = false,
                }
                cleanStacks[pet.ModelId] = copy
                table.insert(petList, copy)
            end
        else
            local copy = clone(pet)
            copy.Num = 1
            copy._inFormation = isInTeam
            table.insert(petList, copy)
        end
    end

    localTableSort(petList, function(a, b)
        local isInteam1 = a._inFormation == true
        local isInteam2 = b._inFormation == true
        if isInteam1 ~= isInteam2 then
            return isInteam1
        end

        local model1 = PetModel.items[a.ModelId]
        local model2 = PetModel.items[b.ModelId]
        local q1 = model1 and model1.quality or 0
        local q2 = model2 and model2.quality or 0
        if q1 ~= q2 then
            return q1 > q2
        else
            return (a.ModelId or 0) > (b.ModelId or 0)
        end
    end)

    return petList
end

-- 加载宠物碎片数据
function PetBagLayer:loadPetDebrisData()
    local goodsData = NetworkResData:getGoodsList() or {}
    local rawDebris = goodsData["PetDebris"] or {}
    -- Consolidate duplicate stacks of the same GoodsModelId so total shard count displays accurately
    local byModel = {}
    local petDebrisData = {}
    for _, entry in pairs(rawDebris) do
        if type(entry) == "table" and entry.GoodsModelId then
            local mid = tonumber(entry.GoodsModelId) or entry.GoodsModelId
            local num = tonumber(entry.Num) or 0
            if num > 0 then
                local existing = byModel[mid]
                if existing then
                    existing.Num = (tonumber(existing.Num) or 0) + num
                else
                    local copy = clone(entry)
                    copy.GoodsModelId = mid
                    copy.Num = num
                    byModel[mid] = copy
                    table.insert(petDebrisData, copy)
                end
            end
        end
    end
    localTableSort(petDebrisData, function(a, b)
        -- 是否新获得
        local isNew1 = NetworkResData:goodsInNewGoodsIdList(a.Id)
        local isNew2 = NetworkResData:goodsInNewGoodsIdList(b.Id)

        if isNew1 ~= isNew2 then
            return isNew1
        end

        -- 是否可合成
        local isCanFuse1 = self:isDebrisCanFuse(a)
        local isCanFuse2 = self:isDebrisCanFuse(b)
        if isCanFuse1 ~= isCanFuse2 then
            return isCanFuse1
        end

        local model1 = GoodsModel.items[a.GoodsModelId]
        local model2 = GoodsModel.items[b.GoodsModelId]
        local q1 = model1 and model1.quality or 0
        local q2 = model2 and model2.quality or 0

        if q1 ~= q2 then
            return q1 > q2
        elseif (a.Num or 0) ~= (b.Num or 0) then
            return (a.Num or 0) > (b.Num or 0)
        else
            return (a.GoodsModelId or 0) > (b.GoodsModelId or 0)
        end
    end)

    return petDebrisData
end

-- 创建ListView显示物品信息
function PetBagLayer:createGoodsInfoList(size)
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(size)

    return list
end

-- 获取宠物/宠物碎片总数量
function PetBagLayer:getGoodsTotalCnt(tabTag)
    local totalCnt = 0

    totalCnt = #self.mGoodsData[tabTag]
    if totalCnt < 16 then
        totalCnt = 16
    end

    return totalCnt
end

-- 计算页数
function PetBagLayer:calcPageCnt(tabTag)
    return math.ceil(self:getGoodsTotalCnt(tabTag) / (cntOfCol * cntOfRow))
end

-- 计算当前页格子数量
function PetBagLayer:calcNumOfNodeInPage(tabTag, pageIdx)
    local totalCnt = self:getGoodsTotalCnt(tabTag)

    local maxCnt = (cntOfCol * cntOfRow)            -- 单页最大数量
    local cnt = totalCnt - (pageIdx - 1) * maxCnt   -- 总数减去(前面页数*单页数量)得到剩余数量
    if cnt < 0 or pageIdx < 1 then
        return 0
    end
    return cnt > maxCnt and maxCnt or cnt   -- 剩余数量大于maxCnt时返回maxCnt
end

-- 创建page内容
function PetBagLayer:createPageContext(size, tabTag, pageIdx)
    local pageNode = ccui.Widget:create()
    pageNode:setAnchorPoint(cc.p(0, 0))
    pageNode:setContentSize(size)

    self:do_createPageContext(pageNode, size, tabTag, pageIdx)

    return pageNode
end

-- 创建page内容
function PetBagLayer:do_createPageContext(pageNode, size, tabTag, pageIdx)
    local cardSize = cc.size(90, 90)

    -- 横向间隔
    local xSpace = (size.width - cardSize.width * cntOfCol) / (cntOfCol + 1)
    local xPos = xSpace + cardSize.width/2 - 5
    -- 纵向间隔
    local ySpace = (size.height - cardSize.height * cntOfRow) / (cntOfRow + 1)
    local yPos = size.height - ySpace - cardSize.height/2

    -- 计算位置
    function pageNode:getItemPos(index)
        local idxFromZero = index - 1
        return cc.p(xPos + (xSpace + cardSize.width) * (idxFromZero % cntOfCol),
            yPos - (xSpace + cardSize.height) * math.floor(idxFromZero/ cntOfRow))
    end

    -- 保存cardnode
    local cardNodes = {}

    local baseIdx = (pageIdx - 1) * cntOfCol * cntOfRow
    local numOfNodeInThisPage = self:calcNumOfNodeInPage(tabTag, pageIdx)
    for i = 1, numOfNodeInThisPage do
        local node = self:createGoodsItem(tabTag, self.mGoodsData[tabTag][baseIdx + i], function(card)
            -- 每个格子点击回调函数
            if not tolua.isnull(card.mIsNewSprite) then
                -- 移除new标识
                card.mIsNewSprite:removeFromParent(true)
                card.mIsNewSprite = nil

                -- 刷新TabCtrl上的new标识
                self:refreshNewTagOnTabCtrl()
            end
            self:setSelectedCursel(tabTag, pageIdx, i) -- 显示选中高亮光标
        end)
        node:setPosition(pageNode:getItemPos(i))
        pageNode:addChild(node)

        -- 记录数据
        node.data = self.mGoodsData[tabTag][baseIdx + i]
        cardNodes[i] = node
    end

    -- 获取cardNode
    function pageNode:getCardItem(index)
        return cardNodes[index]
    end
end

-- 重新加载数据
function PetBagLayer:reloadPageViewData()
    self.mPageView.view:reloadData()
    self:setSelectedCursel()
end

-- 选中某件物品
-- 1.setSelectedCursel(tabTag, pageIndex, goodIndex(1-16) )     -- 根据页数和位置选中物品
-- 2.setSelectedCursel(tabTag, entityId, nil)       -- 根据实体ID选中物品
-- 3.2.setSelectedCursel()          -- 选中上一次的位置
function PetBagLayer:setSelectedCursel(tabTag, entityId, index, needRefresh)
    if self.mSetCurselRunning ~= true then
        self.mSetCurselRunning = true
    else
        return
    end

    tabTag = tabTag or self.mCurTab

    if not tolua.isnull(self.mSelectSprite) then
        -- 删除旧的选中框
        self.mSelectSprite:removeFromParent(true)
    end

    if tabTag ~= self.mCurTab then
        self.mCurTab = tabTag
        self.mTabCtrl:switchPage(tabTag)
    elseif needRefresh == true then
        self:reloadPageViewData()
    end

    local pageIdx, goodIndexInPage = 1, 1
    if not entityId and not index then
        -- 选中上次的位置
        self.mSetCurselRunning = false
        self.mLastSelectedInfo = self.mLastSelectedInfo or {
            tab = self.mCurTab or PetHomeTab.ePet,
            page = 1,
            index = 1,
        }
        return self:setSelectedCursel(self.mLastSelectedInfo.tab or self.mCurTab or PetHomeTab.ePet, self.mLastSelectedInfo.page or 1, self.mLastSelectedInfo.index or 1)
    elseif index then
        -- index不为空，选中指定页指定位置
        pageIdx = entityId
        goodIndexInPage = index
    else
        --  查找entityId对应物品位置
        for i, v in ipairs(self.mGoodsData[tabTag] or {}) do
            if v.Id == entityId then
                pageIdx = math.ceil(i / (cntOfRow * cntOfCol))
                goodIndexInPage = i % (cntOfRow * cntOfCol)
                if goodIndexInPage == 0 then
                    goodIndexInPage = 16
                end
                break
            end
        end
    end

    -- 切换到指定页
    self.mPageView.view:scrollToPage(pageIdx, false)

    local cardItem = self.mPageView.pageContext[pageIdx]

    -- 装备碎片页可能没有cardItem
    if cardItem ~= nil then
        local card = cardItem:getCardItem(goodIndexInPage)
        if not tolua.isnull(card) then
            -- 创建新的选中框
            self.mSelectSprite = cc.Sprite:create("c_34.png")
            self.mSelectSprite:setPosition(cc.p(card:getContentSize().width / 2, card:getContentSize().height / 2 ))
            card:addChild(self.mSelectSprite)
        end
    end
    local baseIdx = (pageIdx - 1) * cntOfCol * cntOfRow
    self:showGoodsInfo(tabTag, self.mGoodsData[tabTag][baseIdx + goodIndexInPage])    -- clickAction

    -- 保存信息
    self.mLastSelectedInfo = {
        tab = tabTag,
        page = pageIdx,
        index = goodIndexInPage,
    }

    self.mSetCurselRunning = false
end

-- 展示物品信息
function PetBagLayer:showGoodsInfo(tabTag, data)
    if self.mSelectedGoodData == data then
        return
    end
    self.mGoodsInfoList:removeAllChildren(true)
    self.mGoodsInfoList:forceDoLayout()
    self.mSelectedGoodData = data

    if data then
        if PetHomeTabInfo[tabTag].createInfoFunc then
            local nodes = PetHomeTabInfo[tabTag].createInfoFunc(self, data)

            for _, node in ipairs(nodes) do
                self.mGoodsInfoList:pushBackCustomItem(node)
            end
        end
    end

    self:refreshOptionButtons(tabTag, data)
end

-- 创建操作按钮
function PetBagLayer:createOptionButtons()
    self.mOptionButtons = {}

    local btnInfo = {
        [OptionBtnTag.eFuse] = {
            text = TR("合成"),
            clickAction = handler(self, self.onBtnFuseClicked)
        },
        [OptionBtnTag.eLvUp] = {
            text = TR("升级"),
            clickAction = handler(self, self.onBtnLvUpClicked),
        },
        [OptionBtnTag.eTal] = {
            text = TR("天赋"),
            clickAction = handler(self, self.onBtnTalClicked),
        },
        [OptionBtnTag.eLian] = {
            text = TR("炼化"),
            clickAction = handler(self, self.onBtnLianClicked),
        },
        [OptionBtnTag.eTeam] = {
            text = TR("前往上阵"),
            clickAction = handler(self, self.onBtnTeamClicked),
        },
    }

    for i, v in ipairs(btnInfo) do
        v.normalImage   = "c_7.png"
        v.textColor     = ColorList.ccWhite
        v.outlineColor  = ColorList.ccOutline

        self.mOptionButtons[i] = ui.newButton(v)
        self.mOptionButtons[i]:setVisible(false)
        self.mBgSprite:addChild(self.mOptionButtons[i])
    end
end

-- 根据选中物品属性显示操作按钮
function PetBagLayer:refreshOptionButtons(tabTag, data)
    for _, btn in ipairs(self.mOptionButtons) do
        btn:setVisible(false)
    end

    if not data then
        return
    end

    -- 获取显示哪些按钮
    local enableBtns = PetHomeTabInfo[tabTag].getOptBtnFunc(self, data, OptionBtnTag)

    -- 摆放按钮
    local btnSize = cc.size(163, 60)
    local midPosX, btnSpace = 795, 30
    local xPos = midPosX + btnSize.width/2 - ((#enableBtns) * (btnSize.width + btnSpace) - btnSpace)/2
    for _, v in ipairs(enableBtns) do
        self.mOptionButtons[v]:setPosition(xPos, 65)
        self.mOptionButtons[v]:setVisible(true)
        xPos = xPos + (btnSize.width + btnSpace)
    end
end

function PetBagLayer:createInfoItem(height, hideLine)
    local item = ccui.Widget:create()
    item:setContentSize(cc.size(self.mGoodsInfoViewSize.width, height))

    --[[
        self.mGoodsInfoViewSize.width宽度增加了50，现在listView比bb_2.png底图宽,
        这样可以使人物形象的骨骼动画可以超出底图范围显示
        为了不一一调整位置,这里增加一个baseNode放在cc.p(50, 0)
        覆写item:addChilde，使字节点添加在baseNode上
    ]]
    local baseNode = ccui.Widget:create()
    baseNode:setPosition(50, 0)
    baseNode:setAnchorPoint(0, 0)
    baseNode:setContentSize(cc.size(self.mGoodsInfoViewSize.width - 50, height))
    item:addChild(baseNode)

    local __addChild = item.addChild

    function item:addChild(...)
        baseNode:addChild(...)
    end

    if not hideLine then
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setScaleX(2.5)
        lineSprite:setPosition(self.mGoodsInfoViewSize.width / 2, 1)
        item:addChild(lineSprite)
    end

    return item
end

-- 判断碎片是否可合成
function PetBagLayer:isDebrisCanFuse(data)
    if not data or not data.GoodsModelId then
        return false
    end
    local mid = tonumber(data.GoodsModelId) or data.GoodsModelId
    local goodsModel = GoodsModel.items[mid]
    if not goodsModel or not goodsModel.maxNum then
        return false
    end
    local totalNum = math.max(
        tonumber(data.Num) or 0,
        tonumber(NetworkResData:getGoodsCountByModelId(mid)) or 0
    )
    return totalNum >= goodsModel.maxNum
end

-- 创建物品名称
function PetBagLayer:createNameLabel(name, quality, height, params)
    local default = {
        text         = name,
        size         = 27,
        font         = _FONT_PANGWA,
        color        = GetColorByQuality(quality, 1),
        x            = 120,
        y            = height or 90,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    }
    for k, v in pairs(params or {}) do
        default[k] = v
    end

    local nameLabel = ui.newLabel(default)
    nameLabel:setAnchorPoint(cc.p(0, 0.5))

    return nameLabel
end

-- 创建物品节点
function PetBagLayer:createGoodsItem(tabTag, data, onClickCallback, showAttr)
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled  = onClickCallback ~= nil,
        onClickCallback = onClickCallback,
    })

    local isNew = false -- 是否新获得的物品
    if data then
        if PetHomeTabInfo[tabTag].createItemFunc then
            local paramData = {}
            local modelId = data.GoodsModelId or data.ModelId
            local typeId  = math.floor(modelId/10000)

            -- 如果是宠物碎片
            if typeId == ResourcetypeSub.ePetDebris then
                paramData.modelId = modelId
                paramData.num     = data.Num
                paramData.Crdate  = data.Crdate
                paramData.Id      = data.Id
            elseif typeId == ResourcetypeSub.ePet then
                paramData = data
            end

            if next(paramData) ~= nil then
                local setCardData, defaultShowAttr, isNewTag = PetHomeTabInfo[tabTag].createItemFunc(self, data)
                card[setCardData](card, paramData, showAttr or defaultShowAttr)
                isNew = isNewTag

                -- 是否需要创建new标识
                if isNew then
                    card.mIsNewSprite = ui.createNewSprite{ pos = cc.p(15, 80), }
                    card:addChild(card.mIsNewSprite, 1)
                end
            end
        end
    else
        -- 创建空格子
        card:setEmpty({}, "c_92.png")
    end

    card:setAnchorPoint(cc.p(0.5, 0.5))
    return card
end

----------------------------------------------------------------------------------------
-- 点击合成
function PetBagLayer:onBtnFuseClicked()
    local data   = self.mSelectedGoodData
    if not data or not data.GoodsModelId then
        return
    end
    local mid    = tonumber(data.GoodsModelId) or data.GoodsModelId
    local config = GoodsModel.items[mid]
    if not config then
        return
    end

    if not self:isDebrisCanFuse(data) then 
        ui.showFlashView({text = string.format(TR("需要%d个%s"), config.maxNum, config.name)})  
        return 
    end

    -- Fuse 1 pet (config.maxNum shards) per click so excess shards can be kept for Pet Talent upgrades
    local fuseCount = math.max(1, tonumber(config.maxNum) or tonumber(data.Num) or 1)
    LoadingWait:begin(self)
    HttpRequest("Goods", "GoodsUse",
        {data.Id, mid, fuseCount},
        function(result)
            LoadingWait:ends()
            if result and result.Status == 0 then
                self:loadData()      -- 加载数据(因为可能使用道具开出其他装备/人物等,所以重新加载所有数据)
                self:refreshView()   -- 刷新界面
                self:setSelectedCursel(self.mCurTab, 1, 1, false)

                result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{} }
                -- 删除体力和耐力
                for _, v in ipairs(result.Value.BaseGetGameResourceList or {}) do
                    if v.PlayerAttr then
                        local function remove()
                            for k, attr in pairs(v.PlayerAttr) do
                                if attr.ResourceTypeSub == ResourcetypeSub.eVIT
                                    or attr.ResourceTypeSub == ResourcetypeSub.eSTA then

                                    table.remove(v.PlayerAttr, k)
                                    return true
                                end
                            end
                            return false
                        end

                        while remove() == true do

                        end

                        if table.nums(v.PlayerAttr) == 0 then
                            v.PlayerAttr = nil
                        end
                    end
                end

                if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
                    -- 显示
                    local messageBoxLayer = require("Common.MessageBoxLayer").new({
                        bgImage         = "c_43.png",
                        closeBtnImage   = "c_15.png",
                        title           = title or TR("奖励"),
                        middleBtnTitle  = TR("确定"),
                    })
                    self:addChild(messageBoxLayer)

                    messageBoxLayer:showGetGameResoureList(result.Value.BaseGetGameResourceList)
                else
                    ui.showFlashView{parent = self, text = TR("使用成功")}
                end
            end
        end)
end

-- 点击升级
function PetBagLayer:onBtnLvUpClicked()
    local data = self.mSelectedGoodData

    local layer = require("Pet.PetTrainLayer").new({
        petId   = data.Id, 
        callBack= handler(self, self.refreshView)
        })
    cc.Director:getInstance():getRunningScene():addChild(layer)
end

-- 点击天赋
function PetBagLayer:onBtnTalClicked()
    local data = self.mSelectedGoodData

    local layer = require("Pet.PetTrainLayer").new({
        petId    = data.Id,
        callBack = handler(self, self.refreshView),
        selectTag=2})
    cc.Director:getInstance():getRunningScene():addChild(layer)
end

-- 点击炼化
function PetBagLayer:onBtnLianClicked()
    local data = self.mSelectedGoodData

    local scene = require("Disassemble.DisassembleNewScene").new({
        selectType      = 5,
        funcTionType    = 1,
        onCloseCallback = function()
            local scene = require("Pet.PetTeamHuntScene").new({})
            local layer = require("Pet.PetBagLayer").new({})

            game.replaceScene(scene)
            scene:addChild(layer)
        end,
    })
    game.replaceScene(scene)
end

-- 点击前往上阵
function PetBagLayer:onBtnTeamClicked()
    local data = self.mSelectedGoodData

    local layer 
    layer = require("Formation.MyFormationLayer").new({
        isMyself = true,
        onCloseCallback = function()
            if layer then layer:removeFromParent() end
            self:reloadPageViewData()
        end
        })
    self:addChild(layer)
end

return PetBagLayer
