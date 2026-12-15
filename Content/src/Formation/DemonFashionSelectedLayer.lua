--[[
    文件名：DemonFashionSelectedLayer.lua
	描述：选择妖化时装
	创建人：yuechunlin
	创建时间：2017.6.16
-- ]]

local DemonFashionSelectedLayer = class("DemonFashionSelectedLayer", function ( ... )
	local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_64.png",
        title           = TR("神将时装"),
    })
    return layer
end)

function DemonFashionSelectedLayer:ctor( hero, callback )
	self.mHero = hero
	self.mCallback = callback

	local tempSprite = ui.newSprite("yaoh_1.png")
	tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2))
	self.mBgSprite:addChild(tempSprite)

    -- 时装列表的显示
    local tempSprite = ui.newScale9Sprite("c_158.png")
    tempSprite:setContentSize(cc.size(self.mBgSize.width * 0.8, 130))
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, 100))
    tempSprite:setOpacity(200)
    self.mBgSprite:addChild(tempSprite)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.75, 120))
    self.mListView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mListView:setPosition(cc.p(self.mBgSize.width / 2, 100))
    self.mBgSprite:addChild(self.mListView)

	self.mViewNode = cc.Node:create()
	self.mBgSprite:addChild(self.mViewNode)

    self.mFashionList = {}
    for _, v in ipairs(NetworkResData:getDemonFashionList(true)) do
        if not self.mFashionList[v.ModelId] then
            self.mFashionList[v.ModelId] = {}
        end
        table.insert(self.mFashionList[v.ModelId], v)
    end

    self:reloadListView()
end

-- 重新加载数据
function DemonFashionSelectedLayer:reloadFashionList( beforeFashion, afterFashion )
    -- 之前的需要添加进来
    if IdIsValid(beforeFashion.FashionId) then
        if not self.mFashionList[beforeFashion.ModelId] then
            self.mFashionList[beforeFashion.ModelId] = {}
        end
        table.insert(self.mFashionList[beforeFashion.ModelId], beforeFashion)
    end

    -- 后面的需要移除
    if IdIsValid(afterFashion.FashionId) then
        local tempList = self.mFashionList[afterFashion.ModelId]
        if tempList then
            for i, v in ipairs(tempList) do
                if v.FashionId == afterFashion.FashionId then
                    table.remove(tempList, i)
                    break
                end
            end
        end
    end
end

-- 是否可以穿戴
function DemonFashionSelectedLayer:canDress( heroID )
	return heroID and heroID == self.mHero.HeroModelId
end

-- 是否自己已经穿戴
function DemonFashionSelectedLayer:hadDressed( demonFashionId )
	return self.mHero.DemonFashion == demonFashionId and IdIsValid(demonFashionId)
end

-- 是否已经被别的学员穿戴
function DemonFashionSelectedLayer:hadDressedByOther( demonFashionId )
    local slotInfos = NetworkResData:getFormationInfo(false).SlotInfos
    for i, v in ipairs(slotInfos) do
        if IdIsValid(v.HeroId) and v.HeroId ~= self.mHero.Id then
            local tempHeroInfo = NetworkResData:getHero(v.HeroId)
            if tempHeroInfo.DemonFashion and tempHeroInfo.DemonFashion == demonFashionId and IdIsValid(demonFashionId) then
                return true, tempHeroInfo.HeroModelId
            end
        end
    end
    return false
end

function DemonFashionSelectedLayer:showFashionView( fashionIdList, modelInfo )
	self.mViewNode:removeAllChildren()
	-- 名字背景
    local nameBg = ui.newScale9Sprite("xshd_35.png")
    nameBg:setContentSize(cc.size(300, 40))
    nameBg:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.82))
    nameBg:setOpacity(150)
    self.mViewNode:addChild(nameBg)

    -- 时装名字
    local quality = HeroModel.items[self.mHero.HeroModelId].quality
    local nameLabel = ui.newLabel({
    	text 		= modelInfo.name,
    	color 		= GetColorByQuality(quality, 1, true),
    	font 		= _FONT_PANGWA,
    	needOutLine = true,
    	size 		= 26,
    })
    nameLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.82))
    self.mViewNode:addChild(nameLabel)

    local fashionCnt = #(fashionIdList or {})
    -- 是否已经穿戴
    if fashionCnt == 1 and self:hadDressed(fashionIdList[1].FashionId) then
        local tempLabel = ui.newLabel({
            text        = TR("已穿戴"),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 19,
            color       = ColorList.ccGreen,
        })
        local nameW = nameLabel:getContentSize().width or 0
        local statusW = tempLabel:getContentSize().width or 0
        local gap = 10
        local totalW = nameW + gap + statusW
        if totalW + 40 > 300 then
            nameBg:setContentSize(cc.size(totalW + 40, 40))
        end
        local startX = self.mBgSize.width * 0.5 - totalW * 0.5
        nameLabel:setPosition(cc.p(startX + nameW * 0.5, self.mBgSize.height * 0.82))
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(startX + nameW + gap, self.mBgSize.height * 0.82))
        self.mViewNode:addChild(tempLabel)
    end
    --else
    --    local hadDressed, heroModelId = self:hadDressedByOther(fashionId)
    --    if hadDressed then
    --        local tempHeroModel = HeroModel.items[heroModelId]
    --        local tempLabel = ui.newLabel({
    --            text        = tempHeroModel.name,
    --            font        = _FONT_PANGWA,
    --            needOutLine = true,
    --            size        = 20,
    --            color       = GetColorByQuality(tempHeroModel.quality, 1, true),
    --        })
    --        local tempX = nameLabel:getContentSize().width / 2 + self.mBgSize.width / 2 + 5
    --        tempLabel:setAnchorPoint(cc.p(0, 0.5))
    --        tempLabel:setPosition(cc.p(tempX, self.mBgSize.height * 0.81))
    --        self.mViewNode:addChild(tempLabel)
    --    end
    --end

    local tempFigure = figure.createFigure({
        figureName  = modelInfo.actionPic,
        scale       = 0.9,
    })
    tempFigure:setPosition(cc.p(self.mBgSize.width * 0.5, 180))
    self.mViewNode:addChild(tempFigure)

    -- 时装加成属性
    local tempAttrList = {}
    for _, item in ipairs(splitStrBySep(modelInfo.attrStr, "||")) do
    	local tempAttr = splitStrBySep(item, ",")
    	table.insert(tempAttrList, {
    		attrPoint = tonumber(tempAttr[1]),
    		fightAttr = tonumber(tempAttr[2]),
    		value     = tonumber(tempAttr[3]),
    	})
    end

    local tempLayout = ccui.Layout:create()
    tempLayout:setContentSize(cc.size(280, 330))
    tempLayout:setPosition(cc.p(50, 165))
    tempLayout:setClippingEnabled(true)
    self.mViewNode:addChild(tempLayout, 5)

    local pointStr = {TR("自身"), TR("全体"), TR("犬阵营"), TR("杀阵营"), TR("奈阵营"), TR("前排"), TR("后排")}
    for i, v in ipairs(tempAttrList) do
    	local tempLabel = ui.newLabel({
    		text 		= string.format("%s:%s%s+%s%d", pointStr[v.attrPoint], ColorList.white,
    			FightattrName[v.fightAttr], ColorList.green, v.value),
    		font 		= _FONT_PANGWA,
    		size 		= 20,
    		color 		= cc.c3b(0xF5, 0xC5, 0x35),
    		needOutLine = true,
    	})
    	local tempSize = tempLabel:getContentSize()

    	tempLabel:setAnchorPoint(cc.p(0, 0.5))
    	tempLabel:setPosition(cc.p(-tempSize.width, 300 - i * 40))
    	tempLayout:addChild(tempLabel)

    	tempLabel:runAction(cc.Sequence:create(
    		cc.DelayTime:create(i * 0.1),
    		cc.MoveBy:create(0.15, cc.p(tempSize.width + 10, 0))))
    end

    local tempHeroModel = HeroModel.items[modelInfo.heroID]
    local tempLabel = ui.newLabel({
        text        = string.format(TR("可穿于:%s%s"), GetColorByQuality(tempHeroModel.quality, 2, true), tempHeroModel.name),
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 20,
        align       = cc.TEXT_ALIGNMENT_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(self.mBgSize.width * 0.12, 175))
    self.mViewNode:addChild(tempLabel)

    if fashionCnt > 0 then
        local fenjieBtn = ui.newButton({
            text        = TR("分 解"),
            normalImage = "c_150.png",
            clickAction = function ( ... )
                local modelId = fashionIdList[1].ModelId
                local count   = self:getDressCount(modelId)
                local config  = DemonFashionModel.items[fashionIdList[1].ModelId]
                local reward  = AnalysisStrResList(config.decompose)[1]

                if count <= 1 then
                    ui.showFlashView({parent = nil, text = TR("没有多余的时装,无法分解")})
                    return
                end

                -- 选择售卖的数量
                local layer = require("Formation.DemonFashionCountInputLayer").new{
                    title     = TR("分解时装"),
                    goodsData = fashionIdList[1],
                    maxCount  = math.min(#fashionIdList, count-1),
                    show = {
                        price = reward,
                        intro = {},
                    },
                    callback = function(status, num)
                        if status == 0 and num >= 0 then
                            local delateList = {} -- 删除列表 
                            local delateId   = {} -- id列表
                            for k=1, num do
                                table.insert(delateList, fashionIdList[k])
                                table.insert(delateId, fashionIdList[k].FashionId)
                            end

                            self:requestFashionDecompose(delateId, function ( ... )
                                for k, v in ipairs(delateList) do
                                    self:reloadFashionList({FashionId = EMPTY_ENTITY_ID}, v)
                                end

                                self:reloadListView()
                            end)
                        end
                    end
                }
                self:addChild(layer)
            end
        })
        fenjieBtn:setPosition(cc.p(self.mBgSize.width * 0.72, 195))
        self.mViewNode:addChild(fenjieBtn)

        if fashionCnt == 1 and self:hadDressed(fashionIdList[1].FashionId) then
            local tempBtn = ui.newButton({
                text        = TR("卸 下"),
                normalImage = "c_150.png",
                clickAction = function ( ... )
                    self:requestDressFashion(EMPTY_ENTITY_ID, function ( ... )
                        self:reloadFashionList(fashionIdList[1], {FashionId = EMPTY_ENTITY_ID})
                        self:reloadListView()
                    end)
                end
            })
            tempBtn:setPosition(cc.p(self.mBgSize.width * 0.84, 195))
            self.mViewNode:addChild(tempBtn)
            -- 隐藏分解按钮
            fenjieBtn:setVisible(false)
        elseif self:canDress(modelInfo.heroID) then
    	    local tempBtn = ui.newButton({
    	    	text 		= TR("装 备"),
    	    	normalImage = "c_150.png",
    	    	clickAction = function ( ... )
                    local beforeFashion = {
                        FashionId = self.mHero.DemonFashion,
                        ModelId   = self.mHero.DemonFashionModelId,
                    }

    	    		self:requestDressFashion(fashionIdList[1].FashionId, function ( ... )
    	    			self:reloadFashionList(beforeFashion, fashionIdList[1])
                        self:reloadListView()
    	    		end)
    	    	end
    	    })
    	    tempBtn:setPosition(cc.p(self.mBgSize.width * 0.84, 195))
    	    self.mViewNode:addChild(tempBtn)
        else
            
        end
    end
end

function DemonFashionSelectedLayer:reloadListView( ... )
    -- 移除当前所有的时装
    self.mListView:removeAllItems()
    self.mListView:forceDoLayout()
    self.mListView:jumpToBottom()

    local selectedItem = nil
    local isInit = false
    local cellSize = cc.size(100, 120)

    local function clickAction(item ,fashionIdList, data )
        if selectedItem == item then
            return
        end
        item:setSelected(true)
        
        local _ = selectedItem and selectedItem:setSelected(false)
        selectedItem = item

        self:showFashionView(fashionIdList, data)
    end

    local function cellForListView( data, fashionIdList)
    	local tempLayout = ccui.Layout:create()
    	tempLayout:setContentSize(cellSize)

        local tempCnt = #(fashionIdList or {})

    	local tempCard = createCardNode({
    		resourceTypeSub = ResourcetypeSub.eDemonFashion,
        	modelId 		= data.ID,
        	num 			= tempCnt,
        	cardShowAttrs 	= {CardShowAttr.eName, CardShowAttr.eBorder, (tempCnt > 0 and CardShowAttr.eNum)},
        	isTouch			= true,
        	callFunc        = function ( ... )
                clickAction(tempLayout, fashionIdList, data)
            end
    	})
    	tempCard:setScale(0.9)
    	tempCard:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.6))
    	tempLayout:addChild(tempCard)

    	if tempCnt <= 0 then
    		tempCard:setGray(true)
    	end

        function tempLayout:setSelected( isSelected )
            if isSelected then
                tempCard:setSelectedImg()
            else
                tempCard:removeSelectedImg()
            end
        end

    	if not isInit then
    		clickAction(tempLayout, fashionIdList, data)
    		isInit = true
    	end
    	return tempLayout
    end

    local tempList = {}
    for k, v in pairs(DemonFashionModel.items) do
    	tempList[k] = 1
    end

    -- 如果当前所选学员已经装备了时装，则显示出来
    if self.mHero.DemonFashion and IdIsValid(self.mHero.DemonFashion) then
        local tempModel = DemonFashionModel.items[self.mHero.DemonFashionModelId]
        local tempItem = cellForListView(tempModel, {{
                FashionId = self.mHero.DemonFashion,
                ModelId   = self.mHero.DemonFashionModelId,
            }})
        self.mListView:pushBackCustomItem(tempItem)

        tempList[tempModel.ID] = nil
    end

    -- 先显示当前已经获得的时装
    for modelId, v in pairs(self.mFashionList) do
        if DemonFashionModel.items[modelId] then
            local tempItem = cellForListView(DemonFashionModel.items[modelId], v)
            self.mListView:pushBackCustomItem(tempItem)

            tempList[modelId] = nil
        end
    end

    -- 没有获得的时装
    for k, v in pairs(tempList) do
        local tempItem = cellForListView(DemonFashionModel.items[k], nil)
        self.mListView:pushBackCustomItem(tempItem)
    end
end

-- 辅助函数 根据模型id获取时装总数
function DemonFashionSelectedLayer:getDressCount(modelId)
    local list     = NetworkResData:getDemonFashionList(true)
    local heroList = NetworkResData:getHeroList(true)
    local count    = 0

    -- 时装列表存在+1
    for k, v in ipairs(list) do
        if v.ModelId == modelId then
            count = count + 1
        end
    end

    -- 英雄列表存在+1
    for k, v in ipairs(heroList) do
        if v.DemonFashionModelId == modelId then
            count = count + 1
        end
    end

    return count
end

-- 装备神将时装
function DemonFashionSelectedLayer:requestDressFashion( fashionId, callback )
	LoadingWait:begin()
	HttpRequest("Demon", "Fashion", {self.mHero.Id, fashionId}, function(retVal)
		LoadingWait:ends()
		if retVal and retVal.Status == 0 then
			self.mHero.DemonFashion = retVal.Value.FashionId
            -- 获取modelId
            if IdIsValid(retVal.Value.FashionId) then
                self.mHero.DemonFashionModelId = NetworkResData:getDemonFashionModelId(retVal.Value.FashionId)
            else
                self.mHero.DemonFashionModelId = 0
            end

			NetworkResData:modifyHeroItem(self.mHero)

			local _ = self.mCallback and self.mCallback()
			local _ = callback and callback()
		end
	end)
end

-- 分解神将时装
function DemonFashionSelectedLayer:requestFashionDecompose( delateIdList, callback )
    LoadingWait:begin()
    HttpRequest("Demon", "FashionDecompose", {delateIdList}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if table.nums(retVal.Value.BaseGetGameResourceList[1] or {}) > 0 then
                ShowRewardGoods(retVal.Value.BaseGetGameResourceList)

                NetworkResData:deleteDemonFashion(delateIdList)

                local _ = callback and callback()
            end
        end
    end)
end

return DemonFashionSelectedLayer