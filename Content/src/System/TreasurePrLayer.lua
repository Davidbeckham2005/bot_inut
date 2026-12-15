--[[
    文件名：TreasurePrLayer.lua
    描述: 宝物羁绊
    创建人：yuechunlin
    创建时间：2017.06.09
-- ]]

local TreasurePrLayer = class("TreasurePrLayer", function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("宝物羁绊"),
        onCloseCallback = function ( ... )
            layer:removeFromParent()
        end
    })
    return layer
end)

--[[
args:
	{  
        ResourceType 学员或者宝物
        pickGoods   = 选择的需要移魂的modelId
        callback    = 回调
    }
]]
function TreasurePrLayer:ctor( args )
    self:loadData()

    self.mListViewSize = cc.size(740, 370)    
    self:createListView()

    self:createTabView()
end

function TreasurePrLayer:loadData( ... )
    -- 学员的宝物羁绊列表
    self.mHeroPrTreasureList = {}

    for heroModelId, v in pairs(HeroPrRelation.items) do
        for _, p in pairs(v) do
            local tempPrModel = PrModel.items[p.PRModelId]
            if math.floor(tempPrModel.typeID / 100) == Resourcetype.eTreasure then
                if not self.mHeroPrTreasureList[heroModelId] then
                    self.mHeroPrTreasureList[heroModelId] = {}
                end

                local tempList = string.split(tempPrModel.member, ",")
                for i, v in ipairs(tempList) do
                    table.insert(self.mHeroPrTreasureList[heroModelId], tonumber(v))
                end
            end
        end
    end
end

function TreasurePrLayer:createTabView( ... )
    local tempList = {}
    local tabItems = {}

    local RaceInfo = {[0] = TR("中立组"),[1] = TR("犬组"),[2] = TR("杀组"),[3] = TR("奈组")}
    for modelId, v in pairs(self.mHeroPrTreasureList) do
        local tempModel = HeroModel.items[modelId]
        if not tempList[tempModel.raceID] then
            tempList[tempModel.raceID] = {}
        end
        table.insert(tempList[tempModel.raceID], {
            HeroModelId  = modelId,
            HeroModel    = tempModel,
            TreasureList = v,
        })
    end

    -- 排序
    for k, v in pairs(tempList) do
        table.sort(v, function ( l, r )
            return l.HeroModel.quality > r.HeroModel.quality
        end)

        table.insert(tabItems, {
            text = RaceInfo[k],
            tag  = k
        })
    end

    -- 排序
    table.sort(tabItems, function ( l, r )
        return l.tag < r.tag
    end)

    local selectedTag = -1
    local function cellOfPage(parent, tag)
        if selectedTag == tag then
            return
        end
        selectedTag = tag

        self:refreshListView(tempList[tag])
    end

    -- 创建tab
    self.tabLayer = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = cc.size(0, 0),
        tabMargin           = 0,
        tabAlign            = 4,
        default             = tabItems[1].tag,
        cellHandler         = cellOfPage,
        tabList             = tabItems,
    })
    self.tabLayer:setPosition(cc.p(30, self.mBgSize.height * 0.03 + 370))
    self.mBgSprite:addChild(self.tabLayer)

    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(740, 7))
    lineSprite:setPosition(cc.p(self.mBgSize.width / 2, 385))
    self.mBgSprite:addChild(lineSprite, 5)
end

function TreasurePrLayer:createListView( ... )
    -- 创建排行榜ListView
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setContentSize(cc.size(0, 0))
    self.mListView:setPosition(cc.p(20, 13))
    self.mBgSprite:addChild(self.mListView)
end

function TreasurePrLayer:refreshListView( data )
    self.mListView:setContentSize(self.mListViewSize)
    self.mCellSize = cc.size(self.mListViewSize.width, 140)

    local function cellForList( cellData, idx )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.mCellSize)
        
        local tempSprite = ui.newScale9Sprite("c_80.png")
        tempSprite:setPreferredSize(self.mCellSize)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.495, self.mCellSize.height / 2))
        tempLayout:addChild(tempSprite)

        local tempCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eHeroRace},
            modelId         = cellData.HeroModelId,
            isTouch         = true,
        })
        tempCard:setPosition(cc.p(70, self.mCellSize.height / 2))
        tempLayout:addChild(tempCard)

        local treasureList = {}
        for i, v in ipairs(cellData.TreasureList) do
            local tempTreasureModel = TreasureModel.items[tonumber(v)]
            if not treasureList[tempTreasureModel.typeID] then
                treasureList[tempTreasureModel.typeID] = {}
            end
            table.insert(treasureList[tempTreasureModel.typeID], tempTreasureModel)
        end

        local tempTreasureInfo = {[1401] = TR("妖笺："), [1402] = TR("御驾：")}
        local tempPoint = {[1401] = cc.p(120, self.mCellSize.height * 0.7), [1402] = cc.p(120, self.mCellSize.height * 0.3)}

        local tempCount = table.nums(treasureList)

        for k, v in pairs(treasureList) do
            table.sort(v, function ( l, r )
                return l.quality > r.quality
            end)

            local tempStr = tempTreasureInfo[k]
            for i, treasureModel in ipairs(v) do
                tempStr = tempStr .. GetColorByQuality(treasureModel.quality, 2) .. treasureModel.name .. " "
            end

            local tempLabel = ui.newLabel({
                text        = tempStr,
                font        = _FONT_PANGWA,
                size        = 20,
                needOutLine = true,
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            tempLabel:setPosition(cc.p(tempPoint[k].x, tempCount == 1 and self.mCellSize.height * 0.5 or tempPoint[k].y))
            tempLayout:addChild(tempLabel)
        end
        return tempLayout
    end

    -- 移除当前所有cell
    self.mListView:removeAllItems()
    for i, v in ipairs(data) do
        local tempLayout = cellForList(v, i)
        if not tolua.isnull(tempLayout) then
            self.mListView:pushBackCustomItem(tempLayout)
        end
    end
    self.mListView:jumpToItem(1, cc.p(0, 0), cc.p(0, 0))
end

return TreasurePrLayer