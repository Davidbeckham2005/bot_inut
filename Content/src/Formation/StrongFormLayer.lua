--[[
	文件名：StrongFormLayer.lua
	描述：阵容推荐
	创建人：yuechunlin
	创建时间：2016.9.21
]]

local StrongFormLayer = class("StrongFormLayer",function ( ... )
	return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title = TR("阵容推荐"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end,
        isEnterAction = true,
        enterActionFunc = function (self)
        end
    })
end)

function StrongFormLayer:ctor( ... )
    --蓝条上面的山
    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(self.mBgSize.width * 0.5,self.mBgSize.height * 0.89)
    self.mBgSprite:addChild(mountain)

    --标题的背景图
    local titleBgSprite = cc.Sprite:create("c_20.png")
    titleBgSprite:setPosition(self.mBgSize.width * 0.5,self.mBgSize.height * 0.84)
    self.mBgSprite:addChild(titleBgSprite)

	self.mData = StrongFormModel.items

	self:createListView()
	self:createTabView()
end

function StrongFormLayer:createListView( ... )
	--local tempSprite = ui.newScale9Sprite("c_42.png")
	--tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.82,390))
	--tempSprite:setPosition(cc.p(self.mBgSize.width / 2,255))
	--self.mBgSprite:addChild(tempSprite)
--
	--tempSprite = ui.newScale9Sprite("c_54.png")
	--tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.65,370))
	--tempSprite:setPosition(cc.p(self.mBgSize.width * 0.57,255))
	--self.mBgSprite:addChild(tempSprite)

	self.mListViewSize = cc.size(self.mBgSize.width * 0.8,360)
	self.mCellSize = cc.size(self.mBgSize.width * 0.8,150)

	self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(self.mListViewSize)
    self.mListView:setPosition(cc.p((self.mBgSize.width - self.mListViewSize.width) / 2, 75))
    self.mBgSprite:addChild(self.mListView)

end

function StrongFormLayer:refreshListView( tag )
	local function cellForListView( data,isTouchEnabled )
		local layout = ccui.Layout:create()
		layout:setBackGroundImage("c_80.png")
		layout:setBackGroundImageScale9Enabled(true)
		layout:setContentSize(self.mCellSize)

		local raceBgSprite = ui.newSprite("c_60.png")
		raceBgSprite:setPosition(cc.p(100,self.mCellSize.height / 2))
		raceBgSprite:setScale(0.8)
		layout:addChild(raceBgSprite)

		local raceLabel = ui.newLabel({
			text = data.name,
			color = ColorList.ccGold,
			size = 24,
			font = _FONT_PANGWA,
			needOutLine = true,
		})
		raceLabel:setPosition(cc.p(85,self.mCellSize.height / 2))
		layout:addChild(raceLabel)

		local startX = 235
		local distanceX = 150

		local heroList = string.split(data.heroModelIDList,",")
		for i,v in ipairs(heroList) do
			local heroCardNode = createCardNode({
				resourceTypeSub = ResourcetypeSub.eHero,
                modelId = tonumber(v),
                cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eName},
                isTouch = true,
			})
			heroCardNode:setPosition(cc.p(startX + (i - 1) * distanceX,self.mCellSize.height * 0.6))
			heroCardNode:setPropagateTouchEvents(isTouchEnabled)
			layout:addChild(heroCardNode)
		end

		return layout
	end

	self.mListView:removeAllItems()
	self.mListView:getInnerContainer():setContentSize(self.mListViewSize)
	self.mListView:getInnerContainer():setPosition(cc.p(0,0))

	local isTouchEnabled = table.maxn(self.mData[tag]) > 2
	self.mListView:setTouchEnabled(isTouchEnabled)

	for i,v in ipairs(self.mData[tag] or {}) do
		local item = cellForListView(v,isTouchEnabled)
		if not tolua.isnull(item) then
			self.mListView:pushBackCustomItem(item)
		end
	end
end

function StrongFormLayer:createTabView( ... )
	local RaceInfo = {
		[1] = TR("犬夜叉"),
		[2] = TR("杀生丸"),
		[3] = TR("奈落"),
	}

	local tabInfo = {}
	for k,v in pairs(self.mData) do
		table.insert(tabInfo,{text = RaceInfo[k]..TR("组"),tag = k})
	end

	table.sort(tabInfo,function ( left,right )
		return left.tag < right.tag
	end)

	local TabView = require("Common.TabView")
	local tabViewNode = TabView.new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default = 1,
        tabList = tabInfo,
        tabMargin = 5,
        tabPosition = TabView.eTop,
        tabAlign = TabView.eLeft,
        cellSize = cc.size(0,0),
        cellHandler = function(parent, index)
        	self:refreshListView(index) 
    	end
    })
    tabViewNode:setPosition(cc.p(120,450))
    self.mBgSprite:addChild(tabViewNode)

    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(self.mBgSize.width * 0.8,8))
    lineSprite:setPosition(cc.p(self.mBgSize.width / 2,449))
    self.mBgSprite:addChild(lineSprite)
end

return StrongFormLayer