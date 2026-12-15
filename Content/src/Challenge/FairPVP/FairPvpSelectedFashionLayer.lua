--[[
	文件名：FairPvpSelectedFashionLayer.lua
	描述：万古大会选择时装界面
	创建人：yuechunlin
	创建时间：2017.05.17
-- ]]

local FairPvpSelectedFashionLayer = class("FairPvpSelectedFashionLayer", function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("选择时装"),
        onCloseCallback = function ( ... )
            layer:removeFromParent()
        end
    })
    return layer
end)

function FairPvpSelectedFashionLayer:ctor( callback )
	self.mCallBack = callback

	self.mMainHeroModelId = NetworkResData:getMainSlotInfo().HeroModelId
	self.mModelId = require("Challenge.FairPVP.FairCacheData"):getModelIdBySlotId(1)

	self:createListView()
	self:refreshListView()
end

function FairPvpSelectedFashionLayer:createListView( ... )
	self.mListViewSize = cc.size(740, 435)

    -- 创建排行榜ListView
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setContentSize(cc.size(0, 0))
    self.mListView:setPosition(cc.p(20, 13))
    self.mBgSprite:addChild(self.mListView)
end

function FairPvpSelectedFashionLayer:refreshListView( )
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
            cardShowAttrs   = {CardShowAttr.eBorder},
            modelId 		= self.mMainHeroModelId,
            fashionModelId  = cellData.FashionModelId,
            isTouch         = true,
        })
        tempCard:setPosition(cc.p(70, self.mCellSize.height / 2))
        tempLayout:addChild(tempCard)

        local tempModel = FashionModel.items[cellData.FashionModelId]
        local tempLabel = ui.newLabel({
        	text 		= tempModel.name,
        	color 		= GetColorByColorLv(tempModel.colorLV, 1),
        	font 		= _FONT_PANGWA,
        	needOutLine = true,
        	size 		= 26,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.7))
        tempLayout:addChild(tempLabel)

        tempLabel = ui.newLabel({
        	text 		= tempModel.description,
 			color 		= ColorList.ccLabelText,
        	font 		= _FONT_PANGWA,
        	needOutLine = true,
        	dimensions  = cc.size(400, 0)
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(140, self.mCellSize.height * 0.35))
        tempLayout:addChild(tempLabel)

        local selectedBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("选 择"),
            clickAction = function ( ... )
                local _ = self.mCallBack and self.mCallBack(cellData.FashionModelId)
                self:removeFromParent()
            end
        })
        selectedBtn:setPosition(cc.p(self.mCellSize.width - 100, self.mCellSize.height / 2))
        tempLayout:addChild(selectedBtn)

        return tempLayout
    end

    local fashionList = NetworkResData:getHeroFashionList()
    for i, v in ipairs(fashionList) do
    	if self.mModelId ~= v.FashionModelId then
        	local tempLayout = cellForList(v, i)
        	if not tolua.isnull(tempLayout) then
        	    self.mListView:pushBackCustomItem(tempLayout)
        	end
        end
    end
end

return FairPvpSelectedFashionLayer