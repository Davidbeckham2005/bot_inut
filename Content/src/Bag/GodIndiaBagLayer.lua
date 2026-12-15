--[[
    文件名: GodIndiaBagLayer.lua
    描述: 神纹背包
    创建人: wangzhi
    创建时间: 2017.9.18
--]]
local Ctrl = require("Common.Ctrl")

-- TabCtrl标签tag
GodIndiaHomeTab = {
    eGodIndiaSmall = 1, -- 神纹
    eGodIndiaBig   = 2, -- 铭刻
}

local GodIndiaHomeTab = GodIndiaHomeTab

local GodIndiaHomeTabInfo = {
    [GodIndiaHomeTab.eGodIndiaSmall] = require("Bag.BagExGodIndiaSmall"),
    [GodIndiaHomeTab.eGodIndiaBig]   = require("Bag.BagExGodIndiaBig"),
}

local cntOfRow  = 4     -- 行
local cntOfCol  = 4     -- 列

local localTableSort = table.sort
local NetworkResData = NetworkResData
local PetHelper      = PetHelper
local ipairs         = ipairs

local GodIndiaBagLayer = class("GodIndiaBagLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        title           = TR("神纹背包"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
      }))
end)

--[[
    params:
    Table param:
    {
        selectTag  : 选中标签页 1:铭刻,2:神纹
    }
--]]
function GodIndiaBagLayer:ctor(params)
    -- 背包列表 用于存放背包数据
    self.mGoodsData = {}
    self.mTabCtrlNewSprite = {}

    -- 参数
    self.mParams   = params or {}
    -- 当前选中页签
    self.mCurTab   = params.selectTag or GodIndiaHomeTab.eGodIndiaSmall

    -- 静态UI
    self:setUI()

    -- tabview
    self.mTabCtrl = self:createTabView(cc.size(460, 503))
    self.mTabCtrl:setPosition(32, 15)
    self.mBgSprite:addChild(self.mTabCtrl)
end

function GodIndiaBagLayer:setUI()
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
end

function GodIndiaBagLayer:createTabView(viewSize)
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

                if self.mCurTab == GodIndiaHomeTab.eGodIndiaSmall then
                    if NetworkResData:newGodindiaSmallListisEmpty() then
                        return
                    end
                elseif self.mCurTab == GodIndiaHomeTab.eGodIndiaBig then
                    if NetworkResData:newGodindiaBigListisEmpty() then
                        return
                    end
                end

                local cardItems = self.mPageView.pageContext[to]
                if cardItems ~= nil then
                    for i = 1, cntOfRow * cntOfCol do
                        local card = cardItems:getCardItem(i)
                        if card and card.data then
                            local data = card.data
                            local type = math.floor(data.ModelId/10000)

                            if type == ResourcetypeSub.eGodIndiaSmall then
                                NetworkResData:clearGodindiaSmallId(data.Id)
                            elseif type == ResourcetypeSub.eGodIndiaBig then
                                NetworkResData:clearGodindiaBigId(data.Id)
                            end
                        end
                        self:refreshNewTagOnTabCtrl()
                    end
                end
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
    for i = 1, table.maxn(GodIndiaHomeTabInfo) do
        local tempData = GodIndiaHomeTabInfo[i] 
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

-- 加载数据
function GodIndiaBagLayer:loadData(tag)
    self.mGoodsData = self.mGoodsData or {}

    local config = {
        [GodIndiaHomeTab.eGodIndiaBig]   = self.loadGodIndiaBigData,
        [GodIndiaHomeTab.eGodIndiaSmall] = self.loadGodIndiaSmallData,
    }

    if tag then
        self.mGoodsData[tag] = (config[tag] and config[tag](self))
    else
        for k in pairs(self.mGoodsData) do
            self.mGoodsData[k] = (config[k] and config[k](self))
        end
    end
end

-- 加载铭刻信息
function GodIndiaBagLayer:loadGodIndiaBigData()
    local list = NetworkResData:getGodindiaBigList()

    localTableSort(list, function(a, b)
        local model1 = GodindiaBigModel.items[a.ModelId]
        local model2 = GodindiaBigModel.items[b.ModelId]

        -- 是否上阵
        local isInteam1 = GodIndiaHelper.isGodIndiaBigEquipped(a.Id)
        local isInteam2 = GodIndiaHelper.isGodIndiaBigEquipped(b.Id)
        if isInteam1 ~= isInteam2 then
            return isInteam1
        end

        -- 品质优先
        if model1.quality ~= model2.quality then
            return model1.quality > model2.quality
        else
            return a.ModelId > b.ModelId
        end
    end)

    return list
end

-- 加载神纹碎片数据
function GodIndiaBagLayer:loadGodIndiaSmallData()
    local list = NetworkResData:getGodindiaSmallList()

    localTableSort(list, function(a, b)
        local model1 = GodindiaSmallModel.items[a.ModelId]
        local model2 = GodindiaSmallModel.items[b.ModelId]

        -- 是否上阵
        local isInteam1 = GodIndiaHelper.isGodIndiaSmallEquipped(a.Id)
        local isInteam2 = GodIndiaHelper.isGodIndiaSmallEquipped(b.Id)
        if isInteam1 ~= isInteam2 then
            return isInteam1
        end

        -- 品质优先
        if model1.quality ~= model2.quality then
            return model1.quality > model2.quality
        else
            return a.ModelId > b.ModelId
        end
    end)

    return list
end

-- 创建ListView显示物品信息
function GodIndiaBagLayer:createGoodsInfoList(size)
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(size)

    return list
end

-- 获取神纹/神纹碎片总数量
function GodIndiaBagLayer:getGoodsTotalCnt(tabTag)
    local totalCnt = 0

    totalCnt = #self.mGoodsData[tabTag]
    if totalCnt < 16 then
        totalCnt = 16
    end

    return totalCnt
end

-- 计算页数
function GodIndiaBagLayer:calcPageCnt(tabTag)
    return math.ceil(self:getGoodsTotalCnt(tabTag) / (cntOfCol * cntOfRow))
end

-- 计算当前页格子数量
function GodIndiaBagLayer:calcNumOfNodeInPage(tabTag, pageIdx)
    local totalCnt = self:getGoodsTotalCnt(tabTag)

    local maxCnt = (cntOfCol * cntOfRow)            -- 单页最大数量
    local cnt = totalCnt - (pageIdx - 1) * maxCnt   -- 总数减去(前面页数*单页数量)得到剩余数量
    if cnt < 0 or pageIdx < 1 then
        return 0
    end
    return cnt > maxCnt and maxCnt or cnt   -- 剩余数量大于maxCnt时返回maxCnt
end

-- 创建page内容
function GodIndiaBagLayer:createPageContext(size, tabTag, pageIdx)
    local pageNode = ccui.Widget:create()
    pageNode:setAnchorPoint(cc.p(0, 0))
    pageNode:setContentSize(size)

    self:do_createPageContext(pageNode, size, tabTag, pageIdx)

    return pageNode
end

-- 创建page内容
function GodIndiaBagLayer:do_createPageContext(pageNode, size, tabTag, pageIdx)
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
                -- 移除new标识并同步清理“新获得”缓存ID
                card.mIsNewSprite:removeFromParent(true)
                card.mIsNewSprite = nil
                if card.data and card.data.Id then
                    if tabTag == GodIndiaHomeTab.eGodIndiaSmall then
                        NetworkResData:clearGodindiaSmallId(card.data.Id)
                    elseif tabTag == GodIndiaHomeTab.eGodIndiaBig then
                        NetworkResData:clearGodindiaBigId(card.data.Id)
                    end
                end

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
function GodIndiaBagLayer:reloadPageViewData()
    self.mPageView.view:reloadData()
    self:setSelectedCursel()
end

-- 选中某件物品
-- 1.setSelectedCursel(tabTag, pageIndex, goodIndex(1-16) )     -- 根据页数和位置选中物品
-- 2.setSelectedCursel(tabTag, entityId, nil)       -- 根据实体ID选中物品
-- 3.2.setSelectedCursel()          -- 选中上一次的位置
function GodIndiaBagLayer:setSelectedCursel(tabTag, entityId, index, needRefresh)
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
            tab = GodIndiaHomeTab.eProps,
            page = 1,
            index = 1,
        }
        return self:setSelectedCursel(self.mLastSelectedInfo.tab, self.mLastSelectedInfo.page, self.mLastSelectedInfo.index)
    elseif index then
        -- index不为空，选中指定页指定位置
        pageIdx = entityId
        goodIndexInPage = index
    else
        --  查找entityId对应物品位置
        for i, v in ipairs(self.mGoodsData[tabTag]) do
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
        tab   = tabTag,
        page  = pageIdx,
        index = goodIndexInPage,
    }

    self.mSetCurselRunning = false
end

-- 刷新TabCtrl按钮上的new标识
function GodIndiaBagLayer:refreshNewTagOnTabCtrl()
    if tolua.isnull(self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaSmall]) then
        self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaSmall] = ui.createNewSprite{
            parent  = self.mTabCtrl,
            pos     = cc.p(30, 550),
        }
    end

    if tolua.isnull(self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaBig]) then
        self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaBig] = ui.createNewSprite{
            parent  = self.mTabCtrl,
            pos     = cc.p(175, 550),
        }
    end

    -- 是否显示标签new标识
    self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaSmall]:setVisible(not NetworkResData:newGodindiaSmallListisEmpty())
    self.mTabCtrlNewSprite[GodIndiaHomeTab.eGodIndiaBig]:setVisible(not NetworkResData:newGodindiaBigListisEmpty())
end

-- 展示物品信息
function GodIndiaBagLayer:showGoodsInfo(tabTag, data)
    if self.mSelectedGoodData == data then
        return
    end
    self.mGoodsInfoList:removeAllChildren(true)
    self.mGoodsInfoList:forceDoLayout()
    self.mSelectedGoodData = data

    if data then
        if GodIndiaHomeTabInfo[tabTag].createInfoFunc then
            local nodes = GodIndiaHomeTabInfo[tabTag].createInfoFunc(self, data)

            for _, node in ipairs(nodes) do
                self.mGoodsInfoList:pushBackCustomItem(node)
            end
        end
    end
end

function GodIndiaBagLayer:createInfoItem(height, hideLine)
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
function GodIndiaBagLayer:isDebrisCanFuse(data)
    local goodsModel = GoodsModel.items[data.GoodsModelId]

    if goodsModel and goodsModel.maxNum <= data.Num then
        return true
    end

    return false
end

-- 创建物品名称
function GodIndiaBagLayer:createNameLabel(name, quality, height, params)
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
function GodIndiaBagLayer:createGoodsItem(tabTag, data, onClickCallback, showAttr)
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled  = onClickCallback ~= nil,
        onClickCallback = onClickCallback,
    })

    local isNew = false -- 是否新获得的物品
    if data then
        if GodIndiaHomeTabInfo[tabTag].createItemFunc then
            if next(data) ~= nil then
                local setCardData, defaultShowAttr, isNewTag = GodIndiaHomeTabInfo[tabTag].createItemFunc(self, data)
                card[setCardData](card, data, showAttr or defaultShowAttr)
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

-- 创建简介信息
function GodIndiaBagLayer:createIntroduceItem(str, hideLine)
    local tmp = self:createInfoItem(120, hideLine)

    local introLabel = ui.newLabel{
        text = "　　" .. str,     -- 简介内容
        size = 24,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        vAlign = ui.TEXT_VALIGN_TOP,
        dimensions = cc.size(tmp:getContentSize().width - 50, 0),
    }
    introLabel:setAnchorPoint(cc.p(0.5, 1))
    local totalHeight = introLabel:getContentSize().height + 35
    local item = self:createInfoItem(totalHeight, hideLine)

    local label = ui.newLabel{
        text = TR("简介:"),
        size = 24,
        color = ColorList.ccBlack,
        x = 15,
        y = totalHeight - 5,
    }
    label:setAnchorPoint(cc.p(0, 1))
    item:addChild(label)

    introLabel:setPosition(tmp:getContentSize().width / 2, totalHeight - 30)
    item:addChild(introLabel)

    item:addChild(tmp)
    tmp:removeFromParent()

    return item
end

-- 创建铭刻属性信息
function GodIndiaBagLayer:createGodIndiaBigAttrItem(info, hideLine)
    local info  = info
    local model = GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[info.ModelId or info.Model] or nil
    local item  = self:createInfoItem(240, hideLine)
    local textList_1, textList_2 = {}, {}
    local initattr, attr = GodIndiaHelper.getGodIndiaBigInitAttr(info), GodIndiaHelper.getGodIndiaBigAttr(info)

    local label = ui.newLabel{
        text  = TR("初始属性:"),
        size  = 24,
        color = ColorList.ccBlack,
        x = 15,
        y = 235,
    }
    label:setAnchorPoint(cc.p(0, 1))
    item:addChild(label)

    for _, item in pairs(initattr) do
        table.insert(textList_1, string.format("%s:{8A0604}%s", FightattrName[tonumber(item.fightattr)], item.value))
    end

    local xPos, xOffset = 100, 230
    local yPos, yOffset = 200, -40
    for i = 1, #textList_1 do
        xPos = ((i - 1)%2)==0 and 100 or 100 + xOffset
        yPos = 200 + math.floor((i - 1)/2) * yOffset

        local label = ui.newLabel{
            text = textList_1[i],
            size = 24,
            color = ColorList.ccBlack,
        }
        label:setAnchorPoint(cc.p(0, 1))
        label:setPosition(xPos, yPos)
        item:addChild(label)
    end

    yPos = yPos - 40
    local label = ui.newLabel{
        text  = TR("当前属性:"),
        size  = 24,
        color = ColorList.ccBlack,
        x = 15,
        y = yPos,
    }
    label:setAnchorPoint(cc.p(0, 1))
    item:addChild(label)

    for _, item in pairs(attr) do
        table.insert(textList_2, string.format("%s:{8A0604}%s", FightattrName[tonumber(item.fightattr)], item.value))
    end

    local tempyPos = yPos - 35
    for i = 1, #textList_2 do
        xPos = ((i - 1)%2)==0 and 100 or 100 + xOffset
        yPos = tempyPos + math.floor((i - 1)/2) * yOffset

        local label = ui.newLabel{
            text = textList_2[i],
            size = 24,
            color = ColorList.ccBlack,
        }
        label:setAnchorPoint(cc.p(0, 1))
        label:setPosition(xPos, yPos)
        item:addChild(label)
    end

    return item
end

-- 创建铭刻天赋信息
function GodIndiaBagLayer:createGodIndiaBigTalItem(info, hideLine)
    local info  = info
    local model = GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[info.ModelId or info.Model] or nil
    local item  = self:createInfoItem(240, hideLine)

    local label = ui.newLabel{
        text  = TR("天赋:"),
        size  = 24,
        color = ColorList.ccBlack,
        x = 15,
        y = 235,
    }
    label:setAnchorPoint(cc.p(0, 1))
    item:addChild(label)

    return item
end 

return GodIndiaBagLayer
