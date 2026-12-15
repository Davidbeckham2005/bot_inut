--[[
    文件名：MoveSoulSelectedLayer.lua
    描述: 移魂选择将
    创建人：yuechunlin
    创建时间：2017.03.31
-- ]]

local function tempHeroSort( l, r )
    if l.HeroModel and r.HeroModel then
        if l.HeroModel.quality ~= r.HeroModel.quality then
            return l.HeroModel.quality > r.HeroModel.quality
        end
    end

    if l.Lv ~= r.Lv then
        return l.Lv > r.Lv
    else
        if l.Step ~= r.Step then
            return l.Step > r.Step
        else
            local lReborn = RebornLvModel.items[l.RebornId or 0] or { rebornNum = 0 }
            local rReborn = RebornLvModel.items[r.RebornId or 0] or { rebornNum = 0 }
            if (lReborn.rebornNum or 0) ~= (rReborn.rebornNum or 0) then
                return (lReborn.rebornNum or 0) > (rReborn.rebornNum or 0)
            else
                return l.HeroModelId > r.HeroModelId
            end
        end
    end
end

local function tempTreasureSort( l, r )
    if l.TreasureModel and r.TreasureModel then
        if l.TreasureModel.quality ~= r.TreasureModel.quality then
            return l.TreasureModel.quality > r.TreasureModel.quality
        end
    end

    if l.Lv ~= r.Lv then
        return l.Lv > r.Lv
    else
        return l.Step > r.Step
    end
end

local MoveSoulSelectedLayer = class("MoveSoulSelectedLayer", function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("选择移魂"),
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
function MoveSoulSelectedLayer:ctor( args )
    self.mArgs = args or {}

    self.mResourcetype = args.resourceType
    self.mPickGoods = clone(args.pickGoods)
    self.mCallBack = args.callback

    self:createListView()

    -- 选择左边的时候要分组显示
    if self.mPickGoods and IdIsValid(self.mPickGoods.Id) then
        self.mGoodsList = self:loadMoveSoulList()
    else
        self:loadData()
    end

    self.mListViewSize = cc.size(740, 370)
    self:createTabView()
end

function MoveSoulSelectedLayer:loadData( ... )
    -- 整理出玩家有哪些hero可以移魂
    self.mGoodsList = {}

    if self.mResourcetype == Resourcetype.eHero then
        -- 玩家所拥有的人物 (needClone=false + deduplicate clean Lv.1/+0 fodder copies so ListView doesn't freeze)
        local tempList = NetworkResData:getHeroList(false)
        local seenCleanModel = {}
        for i, v in ipairs(tempList) do
            -- 未上阵的
            local ret1,ret2 = NetworkResData:heroInFormation(v.Id)
            if not ret1 and not ret2 then
                -- 橙色将或以上
                local tempHeroModel = HeroModel.items[v.HeroModelId]
                local quality = tempHeroModel and tempHeroModel.quality
                if quality and quality >= 13 then
                    local isClean = (type(checkHeroIsClean) == "function") and checkHeroIsClean(v) or false
                    if not isClean or not seenCleanModel[v.HeroModelId] then
                        if isClean then seenCleanModel[v.HeroModelId] = true end
                        -- 浅拷贝以避免修改全局缓存对象
                        local row = {}
                        for k2, v2 in pairs(v) do row[k2] = v2 end
                        row.HeroModel = tempHeroModel
                        table.insert(self.mGoodsList, row)
                    end
                end
            end
        end
    elseif self.mResourcetype == Resourcetype.eTreasure then
        local tempList = NetworkResData:getUnequipTreasureList(false)
        local seenCleanTr = {}
        for i, v in ipairs(tempList) do
            local tempModel = TreasureModel.items[v.TreasureModelId]
            if tempModel and tempModel.quality >= 10 
                -- 屏蔽经验宝物
                and tempModel.ID ~= 14021304
                and tempModel.ID ~= 14011304 then
                local isClean = ((v.Lv or 0) <= 0) and ((v.Step or 0) == 0)
                if not isClean or not seenCleanTr[v.TreasureModelId] then
                    if isClean then seenCleanTr[v.TreasureModelId] = true end
                    local row = {}
                    for k2, v2 in pairs(v) do row[k2] = v2 end
                    row.TreasureModel = tempModel
                    table.insert(self.mGoodsList, row)
                end
            end
        end
    end
end

function MoveSoulSelectedLayer:loadMoveSoulList( ... )
    local tempList = {}

    if self.mResourcetype == Resourcetype.eHero then
        local moveSoulModel = HeroChangeTranslateRelation.items[self.mPickGoods.HeroModelId]
        if moveSoulModel then
            local canMoveSoulList = string.split(moveSoulModel.changeHeroID, ",")
            for _, modelId in ipairs(canMoveSoulList) do
                local numId = tonumber(modelId)
                local targetHeroModel = numId and HeroModel and HeroModel.items and HeroModel.items[numId]
                if targetHeroModel then
                    local tempV = clone(self.mPickGoods)
                    tempV.HeroModelId = numId
                    tempV.HeroModel = targetHeroModel
                    table.insert(tempList, tempV)
                end
            end
        else
            -- 资质相同可以移魂
            local pickHeroQuality = HeroModel.items[self.mPickGoods.HeroModelId].quality
            for k, v in pairs(HeroModel.items) do
                if v.quality == pickHeroQuality and v.specialType == 0 and self.mPickGoods.HeroModelId ~= v.ID then
                    local tempV = clone(self.mPickGoods)
                    tempV.HeroModelId = v.ID
                    tempV.HeroModel = v
    
                    table.insert(tempList, tempV)
                end
            end
        end
        table.sort(tempList, tempHeroSort)
    elseif self.mResourcetype == Resourcetype.eTreasure then
        local tempTreasureModel = TreasureModel.items[self.mPickGoods.TreasureModelId]

        local pickQuality = tempTreasureModel.quality
        local pickTypeID = tempTreasureModel.typeID
        for k, v in pairs(TreasureModel.items) do
            if v.quality == pickQuality and pickTypeID == v.typeID and self.mPickGoods.TreasureModelId ~= v.ID then
                local tempV = clone(self.mPickGoods)
                tempV.TreasureModelId = v.ID
                tempV.TreasureModel = v

                table.insert(tempList, tempV)
            end 
        end
        table.sort(tempList, tempTreasureSort)
    end

    return tempList
end

function MoveSoulSelectedLayer:createTabView( ... )
    local tempList = {}
    local tabItems = {}

    if self.mResourcetype == Resourcetype.eHero then
        local RaceInfo = {[0] = TR("中立组"),[1] = TR("犬组"),[2] = TR("杀组"),[3] = TR("奈组")}

        for i, v in ipairs(self.mGoodsList) do
            local raceId = v.HeroModel.raceID
            if not tempList[raceId] then
                tempList[raceId] = {}
            end
            table.insert(tempList[raceId], v)
        end

        -- 排序
        for k, v in pairs(tempList) do
            table.sort(v, tempHeroSort)

            table.insert(tabItems, {
                text = RaceInfo[k],
                tag  = k
            })
        end
    elseif self.mResourcetype == Resourcetype.eTreasure then
        local tempTreasureInfo = {[1401] = TR("妖笺"), [1402] = TR("御驾")}

        for i, v in ipairs(self.mGoodsList) do
            local typeID = v.TreasureModel.typeID
            if not tempList[typeID] then
                tempList[typeID] = {}
            end
            table.insert(tempList[typeID], v)
        end

        for k, v in pairs(tempList) do
            table.sort(v, tempTreasureSort)

            table.insert(tabItems, {
                text = tempTreasureInfo[k],
                tag  = k,
            })
        end
    end

    if not next(tabItems) then
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename      = "c_136.png",
            labelStr        = TR("暂无可以选择的"),
            fontSize        = 32,
            fontName        = _FONT_PANGWA,
            needOutLine     = true,
            offsetY         = -30,
            offset          = 300,
        }
        emptyHintSprite:setScale(0.8)
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 280))
        self.mBgSprite:addChild(emptyHintSprite)
        return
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

function MoveSoulSelectedLayer:createListView( ... )
    -- 创建排行榜ListView
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setContentSize(cc.size(0, 0))
    self.mListView:setPosition(cc.p(20, 13))
    self.mBgSprite:addChild(self.mListView)
end

function MoveSoulSelectedLayer:refreshListView( data )
    self.mListView:setContentSize(self.mListViewSize)
    self.mCellSize = cc.size(self.mListViewSize.width, 140)

    local function cellForHeroList( cellData, idx )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.mCellSize)
        
        local tempSprite = ui.newScale9Sprite("c_80.png")
        tempSprite:setPreferredSize(self.mCellSize)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.495, self.mCellSize.height / 2))
        tempLayout:addChild(tempSprite)

        local tempCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eHeroRace},
            instanceData    = cellData,
            isTouch         = true,
        })
        tempCard:setPosition(cc.p(70, self.mCellSize.height / 2))
        tempLayout:addChild(tempCard)

        local tempLabel = ui.newLabel({
            text        = cellData.HeroModel.name,
            color       = GetColorByQuality(cellData.HeroModel.quality, 1, true),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 26,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.65))
        tempLayout:addChild(tempLabel)

        local lvStr = string.format(TR("等级: %s%d"), "#FFFFFF" , cellData.Lv or 1)
        local stepStr = string.format(TR("突破: %s+%d"), "#FFFFFF", cellData.Step or 0)
        local rebornInfo = RebornLvModel.items[cellData.RebornId or 0] or { rebornNum = 0, step = 0 }
        local rebornStr = string.format(TR("转生: %s%d转%d阶"), "#FFFFFF", rebornInfo.rebornNum or 0, rebornInfo.step or 0)

        tempLabel = ui.newLabel({
            text        = lvStr.. ColorList.gold .. "  " .. stepStr .. ColorList.gold .. "  " .. rebornStr,
            font        = _FONT_PANGWA,
            needOutLine = true,
            color       = ColorList.ccGold,
            size        = 26,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.35))
        tempLayout:addChild(tempLabel)

        local selectedBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("选 择"),
            clickAction = function ( ... )
                if cellData and (tonumber(cellData.DemonFashionModelId) or 0) ~= 0 then
                    ui.showFlashView({parent = nil, text = TR("穿戴时装，无法移魂")})
                else
                    if self.mCallBack then
                        self.mCallBack(cellData)
                    end
                    self:removeFromParent()
                end
            end
        })
        selectedBtn:setPosition(cc.p(self.mCellSize.width - 100, self.mCellSize.height / 2))
        tempLayout:addChild(selectedBtn)

        return tempLayout
    end

    local function cellForTreasureList( cellData, idx )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.mCellSize)
        
        local tempSprite = ui.newScale9Sprite("c_80.png")
        tempSprite:setPreferredSize(self.mCellSize)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.495, self.mCellSize.height / 2))
        tempLayout:addChild(tempSprite)

        local tempCard = createCardNode({
            resourceTypeSub = cellData.TreasureModel.typeID,
            cardShowAttrs   = {CardShowAttr.eBorder},
            instanceData    = cellData,
            isTouch         = true,
        })
        tempCard:setPosition(cc.p(70, self.mCellSize.height / 2))
        tempLayout:addChild(tempCard)

        local tempLabel = ui.newLabel({
            text        = cellData.TreasureModel.name,
            color       = GetColorByQuality(cellData.TreasureModel.quality, 1),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 26,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.65))
        tempLayout:addChild(tempLabel)

        local lvStr = string.format(TR("等级: %s%d"), "#FFFFFF" , cellData.Lv)
        local stepStr = string.format(TR("突破: %s+%d"), "#FFFFFF", cellData.Step)
        
        tempLabel = ui.newLabel({
            text        = lvStr.. ColorList.gold .. "  " .. stepStr,
            font        = _FONT_PANGWA,
            needOutLine = true,
            color       = ColorList.ccGold,
            size        = 26,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.35))
        tempLayout:addChild(tempLabel)

        local selectedBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("选 择"),
            clickAction = function ( ... )
                local _ = self.mCallBack and self.mCallBack(cellData)
                self:removeFromParent()
            end
        })
        selectedBtn:setPosition(cc.p(self.mCellSize.width - 100, self.mCellSize.height / 2))
        tempLayout:addChild(selectedBtn)

        return tempLayout
    end

    local tempFunc = (self.mResourcetype == Resourcetype.eHero and cellForHeroList or cellForTreasureList)
    -- 移除当前所有cell，增量分帧创建避免大量角色时卡死
    self.mListView:stopAllActions()
    self.mListView:removeAllItems()
    local total = data and #data or 0
    local batchSize = 12
    local curIdx = 1
    local function pushBatch()
        if tolua.isnull(self) or tolua.isnull(self.mListView) then return end
        local limit = math.min(total, curIdx + batchSize - 1)
        for i = curIdx, limit do
            local tempLayout = tempFunc(data[i], i)
            if not tolua.isnull(tempLayout) then
                self.mListView:pushBackCustomItem(tempLayout)
            end
        end
        curIdx = limit + 1
        if curIdx <= total then
            self.mListView:runAction(cc.Sequence:create({
                cc.DelayTime:create(0.016),
                cc.CallFunc:create(pushBatch)
            }))
        end
    end
    if total > 0 then
        pushBatch()
        self.mListView:jumpToTop()
    end
end

return MoveSoulSelectedLayer