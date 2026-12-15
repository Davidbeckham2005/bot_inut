--[[
	文件名：FairPvpSelectedHeroLayer.lua
	描述：万古大会选择学员界面
	创建人：yuechunlin
	创建时间：2017.05.17
-- ]]

local FairPvpSelectedHeroLayer = class("FairPvpSelectedHeroLayer", function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("选择学员"),
        onCloseCallback = function ( ... )
            layer:removeFromParent()
        end
    })
    return layer
end)

function FairPvpSelectedHeroLayer:ctor( slotId, callback )
	self.mSlotId = slotId
	self.mCallBack = callback

	self:loadData()
	self:createListView()
	self:createTabView()
end

function FairPvpSelectedHeroLayer:loadData( ... )
	local formation = require("Challenge.FairPVP.FairCacheData"):getFormation()
	-- 当前选择的位置的学员的ModelId
	self.mModelId = formation[string.format("Formation%d", self.mSlotId)]

	local excludeList = {}
	for slotId = 1, 6 do
		local key = string.format("Formation%d", slotId)
		local tempModelId = formation[key]
		if ModelIdIsValid(tempModelId) and self.mSlotId ~= slotId then
			excludeList[tempModelId] = slotId
		end
	end

	local modelIdList = require("Challenge.FairPVP.FairCacheData"):getModelList() or {}
	-- 可以上阵的学员列表
	self.mHeroList = {}
	for _, v in ipairs(modelIdList) do
		local hModel = HeroModel.items[v]
		local hInfo = FairpvpHeroNpc.items[v]
		if not excludeList[v] and hModel and hInfo then
			table.insert(self.mHeroList, {
				HeroModelId = v,
				HeroModel   = hModel,
				HeroInfo    = hInfo,
			})
		end
	end
end

function FairPvpSelectedHeroLayer:createTabView( ... )
    local RaceInfo = {
        [0] = TR("中立组"),
        [1] = TR("犬组"),
        [2] = TR("杀组"),
        [3] = TR("奈组")
    }

    local tempHeroList = {}
    for i, v in ipairs(self.mHeroList) do
        local raceId = v.HeroModel.raceID
        if not tempHeroList[raceId] then
            tempHeroList[raceId] = {}
        end
        
        if v.HeroModel.specialType ~= 255 then
            table.insert(tempHeroList[raceId], v)
        end
    end

    -- 排序
    for k, v in pairs(tempHeroList) do
        table.sort(v, function ( l, r )
        	return l.HeroModel.quality > r.HeroModel.quality
        end)
    end

    local tabItems = {}
    for k, v in pairs(tempHeroList) do
        table.insert(tabItems, {
            text = RaceInfo[k],
            tag  = k
        })
    end

    if not next(tabItems) then
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无可以选择的人物"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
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

    local function cellOfPage(parent, tag)
        self:refreshListView(tempHeroList[tag])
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

function FairPvpSelectedHeroLayer:createListView( ... )
	self.mListViewSize = cc.size(740, 370)

    -- 创建排行榜ListView
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setContentSize(cc.size(0, 0))
    self.mListView:setPosition(cc.p(20, 13))
    self.mBgSprite:addChild(self.mListView)
end

function FairPvpSelectedHeroLayer:refreshListView( data )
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
            modelId 		= cellData.HeroModelId,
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

        local lvStr = string.format(TR("等级: %s%d"), "#FFFFFF" , cellData.HeroInfo.Lv)
        local stepStr = string.format(TR("突破: %s+%d"), "#FFFFFF", cellData.HeroInfo.step)
        local rebornStr = string.format(TR("转生: %s%d转"), "#FFFFFF", cellData.HeroInfo.rebornStep)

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

        if cellData.HeroModelId == self.mModelId then
            local selectedBtn = ui.newButton({
                normalImage = "c_78.png",
                text        = TR("卸 下"),
                clickAction = function ( ... )
                    local _ = self.mCallBack and self.mCallBack(0)
                    self:removeFromParent()
                end
            })
            selectedBtn:setPosition(cc.p(self.mCellSize.width - 100, self.mCellSize.height / 2))
            tempLayout:addChild(selectedBtn)
        else
            local selectedBtn = ui.newButton({
                normalImage = "c_8.png",
                text        = TR("选 择"),
                clickAction = function ( ... )
                    local _ = self.mCallBack and self.mCallBack(cellData.HeroModelId)
                    self:removeFromParent()
                end
            })
            selectedBtn:setPosition(cc.p(self.mCellSize.width - 100, self.mCellSize.height / 2))
            tempLayout:addChild(selectedBtn)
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

return FairPvpSelectedHeroLayer