--[[
	文件名: GDM_SelectedChipLayer.lua
	描述: 选择飞行精灵的技能选择界面
	创建人: yuechunlin
	创建时间: 2017.4.12
--]]

local GDM_SelectedChipLayer = class("GDM_SelectedChipLayer", function ( selectedInfo, callback, needColorBg )
	return require("Common.ModalColorLayer").new({
		color4B       = needColorBg and cc.c4b(0, 0, 0, 128) or cc.c4b(0, 0, 0, 0),
        bgImage 	  = "c_43.png",
        closeBtnImage = "c_15.png",
        title 		  = TR("选择技能"),
        titleColor    = cc.c3b(246, 217, 8),
    })
end)

function GDM_SelectedChipLayer:ctor( selectedInfo, callback, needColorBg )
	self.mCurrSelectedInfo = selectedInfo
	self.mCallBack = callback

	self.mSlotInfo = GodDomainHelper:getMountChipSlotInfo()

	local stoneTypeList = {}
    -- 这种类型的不让镶嵌
    stoneTypeList[0] = 1
	for i, v in ipairs(self.mSlotInfo) do
        if v.ChipId and IdIsValid(v.ChipId) then--and (not selectedInfo or not next(selectedInfo) or v.ChipId ~= selectedInfo.ChipId) then
		  	local tempModel = GoddomainChipModel.items[v.ChipModelId]
		  	stoneTypeList[tempModel.stoneType] = 1
        end
	end

	self.mChipList = {}
	local tempList = NetworkResData:getChipInfo(true, true)
	for i, v in ipairs(tempList) do
		local tempModel = GoddomainChipModel.items[v.ChipModelId]
		if not stoneTypeList[tempModel.stoneType] then
			table.insert(self.mChipList, v)
		end
	end

    if self.mCurrSelectedInfo and self.mCurrSelectedInfo.ChipId and IdIsValid(self.mCurrSelectedInfo.ChipId) then
        local tempData = clone(NetworkResData:getChipInfoById(self.mCurrSelectedInfo.ChipId))
        table.insert(self.mChipList, tempData)
    end

	table.sort(self.mChipList, function ( l, r )
        if self.mCurrSelectedInfo and self.mCurrSelectedInfo.ChipId and IdIsValid(self.mCurrSelectedInfo.ChipId) then
            if l.ChipId == self.mCurrSelectedInfo.ChipId or r.ChipId == self.mCurrSelectedInfo.ChipId then
                return l.ChipId == self.mCurrSelectedInfo.ChipId
            end
        end

		local lModel = GoddomainChipModel.items[l.ChipModelId]
		local rModel = GoddomainChipModel.items[r.ChipModelId]

		if lModel.quality == rModel.quality then
			return l.Lv > r.Lv
		else
			return lModel.quality > rModel.quality
		end
	end)
	self:loadListView()
end

function GDM_SelectedChipLayer:loadListView( ... )
	local listViewSize = cc.size(self.mBgSize.width * 0.8, self.mBgSize.height * 0.63)
    local cellSize = cc.size(listViewSize.width, 100)

    local tempListView = ccui.ListView:create()
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setBounceEnabled(true)
    tempListView:setItemsMargin(5)
    tempListView:setContentSize(listViewSize)
    tempListView:setPosition(cc.p(self.mBgSize.width * 0.1, self.mBgSize.height * 0.14))
    self.mBgSprite:addChild(tempListView)

    local function cellForListView( data )
    	local tempLayout = ccui.Layout:create()
    	tempLayout:setContentSize(cellSize)

    	local tempCard = createCardNode({
			resourceTypeSub = ResourcetypeSub.eChip,
            modelId 		= data.ChipModelId,
            cardShowAttrs 	= {CardShowAttr.eBorder, CardShowAttr.eChipType},
            isTouch 	  	= true,
        })
        tempCard:setPosition(cc.p(60, cellSize.height / 2))
        tempLayout:addChild(tempCard)

        local tempModel = GoddomainChipModel.items[data.ChipModelId]
        local tempLabel = ui.newLabel({
        	text 		= string.format("%s%s" .. TR("(%d级)"), tempModel.name, ColorList.white, data.Lv),
        	font 		= _FONT_PANGWA,
        	color 		= GetColorByQuality(tempModel.quality, 1),
        	outlineColor = cc.c3b(100, 100, 100),
        	needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(110, cellSize.height * 0.75))
        tempLayout:addChild(tempLabel)

        tempLabel = ui.newLabel({
        	text 		= tempModel.intro,
        	font 		= _FONT_PANGWA,
        	needOutLine = true,
        	size 		= 18,
        	color 		= ColorList.ccLabelText,
        	outlineColor = ColorList.ccGray,
        	dimensions  = cc.size(230, 0)
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(110, cellSize.height * 0.35))
        tempLayout:addChild(tempLabel)

        if self.mCurrSelectedInfo and self.mCurrSelectedInfo.ChipId and self.mCurrSelectedInfo.ChipId == data.ChipId then
        	local tempBtn = ui.newButton({
        		normalImage = "c_78.png",
        		text		= TR("卸 下"),
        		scale 		= 0.85,
        		clickAction = function ( ... )
        			local _ = self.mCallBack and self.mCallBack(EMPTY_ENTITY_ID)
        			self:removeFromParent()
        		end
        	})
        	tempBtn:setPosition(cc.p(cellSize.width - 60, cellSize.height / 2))
        	tempLayout:addChild(tempBtn)
        else
        	local tempBtn = ui.newButton({
        		normalImage = "c_8.png",
        		text		= TR("更 换"),
        		scale 		= 0.85,
        		clickAction = function ( ... )
        			local _ = self.mCallBack and self.mCallBack(data.ChipId)
        			self:removeFromParent()
        		end
        	})
        	tempBtn:setPosition(cc.p(cellSize.width - 60, cellSize.height / 2))
        	tempLayout:addChild(tempBtn)
        end
    	return tempLayout
    end

    if not next(self.mChipList) then
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无可以选择的技能"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setScale(0.8)
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 300))
        self.mBgSprite:addChild(emptyHintSprite)
    else
        for i, v in ipairs(self.mChipList) do
        	local tempItem = cellForListView(v)
        	if not tolua.isnull(tempItem) then
        		tempListView:pushBackCustomItem(tempItem)
        	end
        end
    end
end

return GDM_SelectedChipLayer