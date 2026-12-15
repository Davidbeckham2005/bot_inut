--[[
--    文件名：PetMainScene.lua
--    描述：宠物信息展示界面
--    创建人：yuechunlin
--    创建时间：2015-6-15
--]]

--require("Data.Rule")

--全局枚举,对宠物的具体操作
OperationType = {
	eAttribute = 1,  -- 属性
	eUpLv = 2, 		 -- 升级
	eDevour = 3,     -- 吞噬
	eSkill = 4,      -- 技能
}

--[[params {
	slotId = 1, 人物卡槽ID,不传或者<1则表示默认显示宠物背包,0
	petIdx,		默认显示宠物背包第一个宠物信息,1
	operateId,  默认为查看宠物属性,1
}]]

local PetMainScene = class("PetMainScene", function( params )
    return ui.newScene()
end)

function PetMainScene:ctor( params )
	self.mCurSelectIndex = params.slotId or 0  	-- <1 表示显示背包
    self.mCurOprate = params.operateId or OperationType.eAttribute  -- 信息展示,默认显示属性
    self.mCurPetIndex = (params.petIdx and params.petIdx > 0) and params.petIdx or 1
    self.mLastSelectedIdx = params.slotId and params.slotId > 0 and 0 or params.slotId

	self.mHeroInfomation = NetworkResData:getFormationInfo(false)
	self.mPlayerInfo = NetworkResData:getPlayerInfo()

	self.mPetInfo = NetworkResData:getPetList() or {}
    -- self:sortPetInfo()

    -- 保存下当前选中的宠物信息
    self.mCurPetInfo = self.mPetInfo[self.mCurPetIndex]
    self.mCurPetConfigData = self.mCurPetInfo and PetModel.items[self.mCurPetInfo.ModelId] or {}

    -- 保存右边信息展示的UI父节点,属性,升级,吞噬,技能
    self.mOperateInfoUI = {}

    self:createBg()
	self:createLeftHeroCardList()
	self:createBagView()
	self:createPetSliderView()
    self:createOperateButton()

    if self.mCurSelectIndex >= 1 then
        local petId
        if self.mCurSelectIndex == 1 then
            petId = self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] or ""
        else 
            petId = self.mHeroInfomation.SlotInfos[self.mCurSelectIndex - 1].Pet
        end
        self:setPetIdx(self:getPetIdxById(petId))
    end
    self:showOperateInfo(self.mCurOprate)
end

function PetMainScene:onEnter( ... )
	
end

function PetMainScene:onExit( ... )
	
end

function PetMainScene:onEnterTransitionFinish( ... )
    -- sliderTableView 在finish才reload
    if self.mCurSelectIndex >= 1 then
        local curCard = self.mHeroCardSliderView:getItemNode(self.mCurSelectIndex - 1)
        if not tolua.isnull(curCard) then
            curCard:getChildren()[1]:setSelectedImg()
        end
    end
end

function PetMainScene:setPetIdx( petIdx )
    if self.mCurPetIndex == petIdx and self.mLastSelectedIdx == self.mCurSelectIndex then
        return
    end

    self.mCurPetIndex = petIdx
    self.mCurPetInfo = self.mPetInfo[self.mCurPetIndex]
    self.mCurPetConfigData = self.mCurPetInfo and PetModel.items[self.mCurPetInfo.ModelId] or {}

    self:refreshOperateInfo()
end

-- 根据Id 获取Idx
function PetMainScene:getPetIdxById( petId )
    if not IdIsValid(petId) then
        return 0
    end

    for i,v in pairs(self.mPetInfo) do
        if v.Id == petId then
            return i
        end
    end
    return 0
end

-- 根据Id,获取Info
function PetMainScene:getPetInfoById( petId )
    if not IdIsValid(petId) then
        return nil
    end

    for i,v in pairs(self.mPetInfo) do
        if v.Id == petId then
            return v
        end
    end
    return nil
end

-- 是否为出战
function PetMainScene:IsOnLeadHero( Id )
    return self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] == Id
end

-- 是否为庇护
function PetMainScene:IsOnOtherHero( Id )
    local slotInfos = self.mHeroInfomation.SlotInfos
    for i = 1,#slotInfos do
        if (slotInfos[i] and IdIsValid(slotInfos[i].HeroId) and slotInfos[i].Pet == Id) then
            return true
        end
    end
    return false
end

-- 获取对应宠物的卡槽位
function PetMainScene:getSlotIdByPetId( petId )
    if self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] == petId then
        return 0
    end

    for k,v in pairs(self.mHeroInfomation.SlotInfos) do
        if IdIsValid(petId) and petId == v.Pet then
            return k
        end
    end
end

-- 是否还有可以上阵的宠物,或者有更高品级或者星级的宠物更换
function PetMainScene:canOnBattleOrReplace( petId )
    local notOnBattleList = NetworkResData:getbattlePetList(false)

    if not petId or not IdIsValid(petId) then
        return table.nums(notOnBattleList) > 0
    else
        local petConfig = PetModel.items[self:getPetInfoById(petId).ModelId]
        for k,v in pairs(notOnBattleList) do
            local vConfig = PetModel.items[v.ModelId]
            if vConfig.colorLV > petConfig.colorLV then
                return true
            elseif vConfig.colorLV == petConfig.colorLV then
                if vConfig.rare > petConfig.rare then
                    return true
                end
            end
        end
    end 
    return false   
end

-- 对宠物信息排序
function PetMainScene:sortPetInfo( ... )
    -- 品质,星级,modelId
    local function sortByPetInfo( left,right )
        local leftConfig = PetModel.items[left.ModelId]
        local rightConfig = PetModel.items[right.ModelId]

        if leftConfig.rare ~= rightConfig.rare then
            return leftConfig.rare > rightConfig.rare
        else
            if leftConfig.colorLV ~= rightConfig.colorLV then
                return leftConfig.colorLV > rightConfig.colorLV
            else
                if left.Lv ~= right.Lv then
                    return left.Lv > right.Lv
                else
                    return left.ModelId > right.ModelId
                end
            end
        end
    end

    table.sort(self.mPetInfo,function ( left,right )
        if self:IsOnLeadHero(left.Id) ~= self:IsOnLeadHero(right.Id) then
            return self:IsOnLeadHero(left.Id) or false
        elseif self:IsOnOtherHero(left.Id) ~= self:IsOnOtherHero(right.Id) then
            return self:IsOnOtherHero(left.Id) or false
        else
            return sortByPetInfo(left,right)
        end
    end)
end

-- 显示背包或者宠物大卡牌
function PetMainScene:switchBagOrPetCard( ... )
	self.mBagViewRoot:setVisible(self.mCurSelectIndex < 1)
	self.mBagPageView:setTouchEnabled(self.mCurSelectIndex < 1)
	self.mPetSliderViewRoot:setVisible(self.mCurSelectIndex >= 1)
	self.mPetSliderView:setTouchEnabled(self.mCurSelectIndex >= 1)

	if self.mCurSelectIndex >= 1 then
		local lastIndex = self.mPetSliderView:getSelectItemIndex()
		local lastItem = self.mPetSliderView:getItemNode(lastIndex)
		local selectedItem = self.mPetSliderView:getItemNode(self.mCurSelectIndex - 1)
		selectedItem:setVisible(false)

		local offsetX = selectedItem:getPositionX() - lastItem:getPositionX()
	
        local idx = 1
        if self.mCurSelectIndex == 1 then
            idx = self:getPetIdxById(self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] or "")
        else
            idx = self:getPetIdxById(self.mHeroInfomation.SlotInfos[self.mCurSelectIndex - 1].Pet)
        end
        self:setPetIdx(idx)

		if lastIndex == self.mCurSelectIndex - 1 then
			selectedItem:setVisible(true)
			return
        else
            self.mPetSliderView:setSelectItemIndex(self.mCurSelectIndex - 1)
		end

		local cardNode = selectedItem:getChildren()
		local cardSize = cardNode[1]:getContentSize()
		local x,y = cardNode[1]:getPosition()
		cardNode[1]:setPosition(cc.p(math.abs(offsetX) / offsetX * cardSize.width / 2 + x,y))
		selectedItem:setVisible(true)

		local moveTo = cc.MoveTo:create(0.15,cc.p(x,y))
		cardNode[1]:runAction(moveTo)
    else
        self:setPetIdx(1)
	end
end

-- 创建背景
function PetMainScene:createBg( ... )
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_25.jpg",
        title = TR("宠物"),
        showPlayerAttrs = {ResourcetypeSub.ePetEXP,ResourcetypeSub.eGold},
        closeBtnImage = "c_15.png",
        onCloseCallback = function( self )
            game.replaceScene(require("Home.HomeScene").new())
        end,
        isEnterAction = true,
        enterActionFunc = function(self)
        end
    }))
    self.mBgLayer = layer
    self.mNodeRoot = layer.mBgSprite
    self:addChild(layer)
end

-- 创建背包显示
function PetMainScene:createBagView( ... )
	local pageViewBgSprite = ui.newScale9Sprite("c_26.png")
	pageViewBgSprite:setContentSize(cc.size(330,571))
	pageViewBgSprite:setAnchorPoint(cc.p(0,0))
	pageViewBgSprite:setPosition(cc.p(140,5))
	pageViewBgSprite:setVisible(self.mCurSelectIndex < 1)
	self.mNodeRoot:addChild(pageViewBgSprite)
	self.mBagViewRoot = pageViewBgSprite

	local defaultRow = 3
	local defaultCol = 4
	local rowDis = 10
	local colDis = 15
	local itemSize = ui.getImageSize("c_1.png")
	local pageSize = cc.size(310,430)
    local lastSelected = nil
    local fisrtCardNode = nil

	local function pageForView( pageNode,pageIndex )
		for r = 1,defaultRow do
			for c = 1,defaultCol do
				local dataIndex = (pageIndex - 1) * defaultRow * defaultCol + (c - 1) * defaultRow + r
                local tempData = self.mPetInfo[dataIndex]
				local itemPos = cc.p(itemSize.width / 2 + itemSize.width * (r - 1) + colDis * (r - 1) + 5,
					pageSize.height - 5 - itemSize.height / 2 - itemSize.height * (c - 1) - rowDis * (c - 1))
				if tempData then
					local petCardNode 
                    petCardNode = createCardNode({
                        isBigCard = false,
						resourceTypeSub = ResourcetypeSub.ePet,
						modelId = tempData.ModelId,
						cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel,CardShowAttr.eStep},
						isTouch = true,
                        instanceData = tempData,
						callFunc = function ( ... )
                            if petCardNode == lastSelected then
                                return
                            end

                            if not tolua.isnull(lastSelected) then
                                lastSelected:removeSelectedImg()
                                lastSelected = petCardNode
                            end

                            petCardNode:setSelectedImg()
							self:setPetIdx(petCardNode:getTag())
						end,
					})
                    petCardNode:setTag(dataIndex)
					petCardNode:setPosition(itemPos)
					pageNode:addChild(petCardNode)

                    if dataIndex == self.mCurPetIndex then 
                        petCardNode:setSelectedImg()
                        lastSelected = petCardNode
                    end

                    -- 保存下第一个card
                    if dataIndex == 1 then
                        fisrtCardNode = petCardNode
                    end

                    local mark
                    if self:IsOnLeadHero(tempData.Id) then
                        mark = "cw_17.png"
                    elseif self:IsOnOtherHero(tempData.Id) then
                        mark = "cw_16.png"
                    end

                    if mark and type(mark) == "string" then
                        local markSprite = ui.newSprite(mark)
                        markSprite:setPosition(cc.p(petCardNode:getContentSize().width * 0.25,petCardNode:getContentSize().height * 0.9))
                        petCardNode:addChild(markSprite,10)
                    end
				else
					local cellBg = cc.Sprite:create("c_92.png")
                	cellBg:setPosition(itemPos)
                	pageNode:addChild(cellBg)
				end
			end
		end
	end

	-- 创建背包的pageView
	self.mBagPageView = require("Common.PageView").new{
        pageSize = pageSize,
        numberHandler = function()
            local pageCount = math.ceil(#self.mPetInfo / (defaultRow * defaultCol))
            return pageCount >= 3 and pageCount or 3
        end ,
        cellHandler = pageForView,
        changedHandler = function() end,
    }
    self.mBagPageView:setAnchorPoint(cc.p(0, 0))
    self.mBagPageView:setPosition(10, 110)
    self.mBagPageView:setTouchEnabled(self.mCurSelectIndex < 1)
    pageViewBgSprite:addChild(self.mBagPageView)

    -- 升级过后,刷新当前cardNode
    self.mBagPageView._refresh_cur_card = function ( data )
        if tolua.isnull(lastSelected) then
            return
        end
        lastSelected:setCardLevel(self.mCurPetInfo.Lv)
        lastSelected:setCardStep(self.mCurPetInfo.InheritNum)
        return lastSelected
    end

    local function defaultSelectedFirst( ... )
        if not tolua.isnull(fisrtCardNode) then
            fisrtCardNode:setSelectedImg()
        end

        if not tolua.isnull(lastSelected) and fisrtCardNode ~= lastSelected then
            lastSelected:removeSelectedImg()
            lastSelected = fisrtCardNode
        end
    end

    local bagBtn = ui.newButton({
        normalImage = "cw_5.png",
        position = cc.p(5 + ui.getImageSize("c_26.png").width / 2,520),
        clickAction = function ( ... )
            if self.mCurSelectIndex <= 0 then
                return
            end
            self.mLastSelectedIdx = self.mCurSelectIndex
            self.mCurSelectIndex = 0
            self:switchBagOrPetCard()
            defaultSelectedFirst()
            self.mHeroCardSliderView:reloadData()
        end
    })
    self.mNodeRoot:addChild(bagBtn,5)

    local getPetBtn = ui.newButton({
    	normalImage = "c_7.png",
    	text = TR("获取")..TR("宠物"),
		position = cc.p(pageViewBgSprite:getContentSize().width / 2, 60),
		clickAction = function ()
            local  function callback()
                require("Pet.PetMainScene")
                local tempParams = {
                    slotId = 0,
                    petIdx = 1,      
                    operateId = OperationType.eAttribute, 
                }
                game.replaceScene(require("Pet.PetMainScene").new(tempParams))
            end 
            game.replaceScene(require("Pet.PetChallengeScene").new({returnCallback = callback}))
		end
    })
    pageViewBgSprite:addChild(getPetBtn)
end

-- 
function PetMainScene:createPetSliderView( ... )
	local petSliderViewRoot = ccui.Layout:create()
	petSliderViewRoot:setContentSize(330,570)
	petSliderViewRoot:setPosition(cc.p(140,5))
	petSliderViewRoot:setVisible(self.mCurSelectIndex >= 1)
	self.mNodeRoot:addChild(petSliderViewRoot)
	self.mPetSliderViewRoot = petSliderViewRoot

	local sliderSize = cc.size(330,500)
	local itemSize = cc.size(330,500)
	self.mPetSliderView = require("Common.SliderTableView").new({
        width = sliderSize.width,
        height = sliderSize.height,
        isVertical = false,
        selectIndex = self.mCurSelectIndex - 1,
        selItemOnMiddle = true,
        itemCountOfSlider = function(sliderView)
            return #self.mHeroInfomation.SlotInfos + 1
        end,
        itemSizeOfSlider = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
        	local tempIndex = index + 1
            local tempSlot = {} 
            if tempIndex == 1 then
                tempSlot.Pet = self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] or ""
            else
                tempSlot = self.mHeroInfomation.SlotInfos[tempIndex - 1]
            end
    
            local tempPetNode = require("Common.CardNode").new({
                isBigCard = true,
                isTouchEnabled = true,
                width = itemSize.width,
                height = itemSize.height * 0.9,
            })
            tempPetNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
            itemNode:addChild(tempPetNode)

            if IdIsValid(tempSlot.Pet)  then --该卡槽有宠物上阵
                tempPetNode:setPet(self.mPetInfo[self:getPetIdxById(tempSlot.Pet)],{CardShowAttr.eBorder, CardShowAttr.eName, 
                    CardShowAttr.eLevel,CardShowAttr.eStar,CardShowAttr.eStep})

                local markSprite = ui.newSprite(tempIndex == 1 and "cw_19.png" or "cw_18.png")
                markSprite:setPosition(cc.p(itemSize.width * 0.85,itemSize.height * 0.8))
                itemNode:addChild(markSprite)      
           	else 
           		-- 创建空卡槽
                tempPetNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                tempPetNode:setEmpty({}, "c_88.png", "dw_12.png")
                tempPetNode:setClickCallback(function ( ... )
                    --if self:slotHasHero(tempIndex) then
                        -- 跳转到上阵界面
                        local layer 
                        layer = require("Pet.PetSelectLayer").new(1,self.mPetInfo,function ( Id )
                                self:requestPetCombat(tempIndex - 1,Id,function ( ... )
                                    layer:removeFromParent()
                                    self:setPetIdx(self:getPetIdxById(Id))
                                    self.mHeroCardSliderView._refresh_red_dot()
                                    self.mPetSliderView:reloadData()
                                    self.mPetSliderView:setSelectItemIndex(index)
                                    self.mBagPageView:reloadData()
                                end)
                            end)
                        self:addChild(layer,5)
                    --else
                    --    ui.showFlashView({parent = self,text = TR("请先上阵人物")})
                    --end
                end)
            end
		end,
        selectItemChanged = function(sliderView, selectIndex)
        	local tempIndex = selectIndex + 1
        	if self.mCurSelectIndex == tempIndex then
        		return
        	end
        	self.mHeroCardSliderView:setSelectItemIndex(selectIndex)
        end,
    })
    self.mPetSliderView:setAnchorPoint(cc.p(0,0))
	self.mPetSliderView:setPosition(cc.p(0,70))
	self.mPetSliderView:setTouchEnabled(self.mCurSelectIndex >= 1)
    petSliderViewRoot:addChild(self.mPetSliderView)

    -- 升级过后需要刷新等级
    self.mPetSliderView._refresh_cur_card = function ( ... )
        if self.mCurSelectIndex < 0 then
            return
        end

        local curCard = self.mPetSliderView:getItemNode(self.mCurSelectIndex - 1)
        if not tolua.isnull(curCard:getChildren()[1]) then
            curCard:getChildren()[1]:setCardLevel(self.mCurPetInfo.Lv)
            curCard:getChildren()[1]:setCardStep(self.mCurPetInfo.InheritNum)
            return curCard:getChildren()[1]
        end
    end	

    local changePetBtn = ui.newButton({
    	normalImage = "c_7.png",
    	text = TR("更换")..TR("宠物"),
    	position = cc.p(165,40),
    	clickAction = function ( ... )
            local curSlotInfo = {}
            if self.mCurSelectIndex == 1 then
                curSlotInfo.Pet = self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1] or ""
            else
                curSlotInfo = self.mHeroInfomation.SlotInfos[self.mCurSelectIndex - 1]
                if not IdIsValid(curSlotInfo.HeroId) then
                    ui.showFlashView({parent = self,text = TR("请先上阵人物哦!")})
                    return
                end
            end

            if not IdIsValid(curSlotInfo.Pet) then
                ui.showFlashView({parent = self,text = TR("请先上阵宠物,再选择更换哦!")})
                return
            end

    		local layer 
            layer = require("Pet.PetSelectLayer").new(1,self.mPetInfo,function ( Id )
                    self:requestPetCombat(self.mCurSelectIndex - 1,Id,function ( ... )
                        layer:removeFromParent()
                        self:setPetIdx(self:getPetIdxById(Id))
                        self.mHeroCardSliderView._refresh_red_dot()
                        self.mPetSliderView:reloadData()
                        self.mPetSliderView:setSelectItemIndex(self.mCurSelectIndex - 1)
                        self.mBagPageView:reloadData()
                    end)
                end,self.mCurPetInfo.Id)
            self:addChild(layer,5)
    	end
    })
    petSliderViewRoot:addChild(changePetBtn)

end

-- 是否开启了卡槽
function PetMainScene:slotIsOpen( slotIndex )
    local tempVip = self.mPlayerInfo.Vip
    local tempStarId = self.mPlayerInfo.StarId
    return slotIsOpen(slotIndex, false, tempStarId, tempVip)
end

-- 是否在卡槽上上阵了Hero
function PetMainScene:slotHasHero( slotIndex )
    return self.mHeroInfomation.SlotInfos[slotIndex] and IdIsValid(self.mHeroInfomation.SlotInfos[slotIndex].HeroId)
end

-- 创建左边人物头像列表
function PetMainScene:createLeftHeroCardList(  )
	local listBgSprite = ui.newSprite("c_26.png")
	local sliderSize = listBgSprite:getContentSize()
	listBgSprite:setPosition(cc.p(sliderSize.width / 2 + 5,sliderSize.height / 2 + 5))
	self.mNodeRoot:addChild(listBgSprite)

    -- 保存下小红点
    local redDotSpriteList = {}
	-- 背包按钮大小
	local bagSize = ui.getImageSize("cw_5.png")
	local itemSize = ui.getImageSize("c_1.png")
    self.mHeroCardSliderView = require("Common.SliderTableView").new({
        width = sliderSize.width,
        height = sliderSize.height * 0.97 - bagSize.height * 1.2,
        isVertical = true,
        selectIndex = self.mCurSelectIndex - 1,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
        	-- 不需要小伙伴,但是小伙伴那个卡槽当做0位上阵
            return self.mHeroInfomation.slotCount
        end,
        itemSizeOfSlider = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            local tempIndex = index + 1
            if (itemNode) then
                -- 创建主将小卡
                local tempCard
                tempCard = require("Common.CardNode").new({
                	isBigCard = false, 
                	isTouchEnabled = true,
                    container = self.mHeroCardSliderView,
                    onClickCallback = function(cardNode, data)
                        self.mHeroCardSliderView:setSelectItemIndex(index)
                    end,
                })
                tempCard:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                itemNode:addChild(tempCard)

                if tempIndex == 1 then  -- 0号卡槽
                    tempCard:setEmpty({}, "cw_24.png")
                    if self:canOnBattleOrReplace(self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1]) then
                        local redDotSprite = ui.createBubble({needFlash = true})
                        redDotSprite:setPosition(cc.p(itemSize.width * 0.8,itemSize.height * 0.8))
                        tempCard:addChild(redDotSprite,5)
                        redDotSpriteList[tempIndex] = redDotSprite
                    end
                elseif self:slotIsOpen(tempIndex - 1) then   -- 卡槽已开启
                    if self:slotHasHero(tempIndex - 1) then -- 该卡槽已经装配主将
                        local tempData = self.mHeroInfomation.SlotInfos[tempIndex - 1]
                        -- 创建主将小卡
                        tempCard:setHero({
                        	Id = tempData.HeroId,
                            HeroModelId = tempData.HeroModelId}, 
                            {CardShowAttr.eBorder, 
                            CardShowAttr.eHeroRace, 
                            (isSelected and self.mCurSelectIndex >= 1) and CardShowAttr.eSelected or nil,
                            CardShowAttr.eRank},
                            false, nil, 
                            (tempIndex == 2) and self.mPlayerInfo.FashionModelId)

                        -- 添加小红点
                        if self:canOnBattleOrReplace(tempData.Pet) then
                            local redDotSprite = ui.createBubble({needFlash = true})
                            redDotSprite:setPosition(cc.p(itemSize.width * 0.8,itemSize.height * 0.8))
                            tempCard:addChild(redDotSprite,5)
                            redDotSpriteList[tempIndex] = redDotSprite
                        end
                    else 
                    	-- 创建空卡槽
                        tempCard:setEmpty(isSelected and {CardShowAttr.eSelected} or {}, "c_92.png")
                        local cardSize = tempCard:getContentSize()
                        local tempSprite = ui.createGlitterSprite({
                        	filename = "c_58.png",
                            position = cc.p(cardSize.width / 2, cardSize.height / 2), 
                            parent = tempCard
                        })
                    end
                else -- 卡槽未开启
                    local tempAttrCtrs = tempCard:setEmpty({}, "c_92.png", "c_99.png")
                    tempCard:setNewTouchEnabled(false)
                end
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            local tempIndex = selectIndex + 1
            -- 如果和原来的值相同则直接返回
            if self.mCurSelectIndex == tempIndex then
                return
            end

            sliderView:getItemNode(selectIndex):getChildren()[1]:setSelectedImg()
            self.mLastSelectedIdx = self.mCurSelectIndex
            self.mCurSelectIndex = tempIndex
            self:switchBagOrPetCard()
        end,
    })
	self.mHeroCardSliderView:setPosition(cc.p(sliderSize.width / 2,sliderSize.height / 2  - bagSize.height * 0.5))
    listBgSprite:addChild(self.mHeroCardSliderView)

    -- 上下阵后需要刷新下小红点
    local function refreshRedDot( ... )
        if self:canOnBattleOrReplace(self.mPlayerInfo.CombatPet and self.mPlayerInfo.CombatPet[1]) then
            if tolua.isnull(redDotSpriteList[1]) then 
                local redDotSprite = ui.createBubble({needFlash = true})
                redDotSprite:setPosition(cc.p(itemSize.width * 0.8,itemSize.height * 0.8))
                self.mHeroCardSliderView:getItemNode(0):getChildren()[1]:addChild(redDotSprite,5)
                redDotSpriteList[1] = redDotSprite
            else
                redDotSpriteList[1]:setVisible(true)
            end
        else
            if not tolua.isnull(redDotSpriteList[1]) then
                redDotSpriteList[1]:removeFromParent()
                redDotSpriteList[1] = nil
            end 
        end

        for k,v in pairs(self.mHeroInfomation.SlotInfos) do
            if self:canOnBattleOrReplace(v.Pet) then
                if tolua.isnull(redDotSpriteList[k + 1]) then 
                    local redDotSprite = ui.createBubble({needFlash = true})
                    redDotSprite:setPosition(cc.p(itemSize.width * 0.8,itemSize.height * 0.8))
                    self.mHeroCardSliderView:getItemNode(k):getChildren()[1]:addChild(redDotSprite,5)
                    redDotSpriteList[k + 1] = redDotSprite
                else
                    redDotSpriteList[k + 1]:setVisible(true)
                end
            else
                if not tolua.isnull(redDotSpriteList[k + 1]) then
                    redDotSpriteList[k + 1]:removeFromParent()
                    redDotSpriteList[k + 1] = nil
                end 
            end 
        end
    end

    self.mHeroCardSliderView._refresh_red_dot = refreshRedDot
end

function PetMainScene:createOperateButton( ... )
    local layout = ccui.Layout:create()
    layout:setContentSize(cc.size(640,100))
    layout:setPosition(cc.p(480,5))
    self.mNodeRoot:addChild(layout,5)

    local buttonInfo = {
        [OperationType.eAttribute] = TR("属性"),
        [OperationType.eUpLv] = TR("升级"),
        [OperationType.eDevour] = TR("吞噬"),
        [OperationType.eSkill] = TR("技能"),
    }

    for i,v in ipairs(buttonInfo) do
        local button = ui.newButton({
            normalImage = "c_8.png",
            text = v,
            position = cc.p(i * (640 / 5),50),
            clickAction = function ( pSender )
                if pSender:getTag() == self.mCurOprate then
                    return
                end
                self:showOperateInfo(pSender:getTag())
            end
        })
        button:setTag(i)
        layout:addChild(button)
    end
end

-- 选择了不同的pet时,需要刷新界面显示
function PetMainScene:refreshOperateInfo( ... )
    if self.mOperateInfoUI[self.mCurOprate] and self.mOperateInfoUI[self.mCurOprate].refreshFunc then
        self.mOperateInfoUI[self.mCurOprate].refreshFunc()
    end
end

--  更具对应button展示对应的信息
function PetMainScene:showOperateInfo( operateId )
    local infoCreateFunc = {
        [OperationType.eAttribute] = self.createOperateAttribute,
        [OperationType.eUpLv] = self.createOperateUpLv,
        [OperationType.eDevour] = self.createOperateDevour,
        [OperationType.eSkill] = self.createOperateSkill,
    }

    if tolua.isnull(self.mOperateInfoUI[self.mCurOprate]) then
        local node,func = infoCreateFunc[self.mCurOprate](self,self.mCurOprate)
        if not tolua.isnull(node) then
            self.mOperateInfoUI[self.mCurOprate] = node
            self.mOperateInfoUI[self.mCurOprate].refreshFunc = func
        end

        if self.mCurOprate == operateId then
            return
        end
    else
        self.mOperateInfoUI[self.mCurOprate]:setVisible(false)
        self.mOperateInfoUI[self.mCurOprate]:setTouchEnabled(false)
    end

    if tolua.isnull(self.mOperateInfoUI[operateId]) then
        local node,func = infoCreateFunc[operateId](self,operateId)
        if not tolua.isnull(node) then
            self.mOperateInfoUI[operateId] = node
            self.mOperateInfoUI[operateId].refreshFunc = func
        end
    else
        self.mOperateInfoUI[operateId].refreshFunc()
        self.mOperateInfoUI[operateId]:setVisible(true)
        self.mOperateInfoUI[operateId]:setTouchEnabled(true)
    end
    self.mCurOprate = operateId
end

-- 创建右边信息展示的背景图
function PetMainScene:createOperateUIBg( operateId )
    local bgSize = cc.size(640,570)
    local bgPosition = cc.p(480,5)
    if operateId == OperationType.eAttribute then
        bgSize.height = 520
    else
        bgSize.height = 470
        bgPosition.y = 105
    end

    local layout = ccui.Layout:create()
    layout:setContentSize(bgSize)
    layout:setBackGroundImage("c_27.png")
    layout:setBackGroundImageScale9Enabled(true)
    layout:setBackGroundImageCapInsets(needScale9List["c_27.png"].capRect)
    layout:setPosition(bgPosition)
    layout:setTouchEnabled(true)
    self.mNodeRoot:addChild(layout)

    return layout
end

function PetMainScene:createOperateAttribute(operateId)
    -- 背景图
    local layout = self:createOperateUIBg(operateId)
    -- 创建基本属性展示
    local function createBaseAttrUI( ... )
        -- 基础属性父节点
        local parent = ccui.Layout:create()
        layout:addChild(parent)

         -- 宠物信息
        if not self.mCurPetInfo then
            return parent
        end

        local formatData = {
            [1]  = {fightattr = Fightattr.ePetAP,value  = self.mCurPetInfo.PetAP,valueQua = self.mCurPetInfo.PetAPQua},
            [2]  = {fightattr = Fightattr.ePetHP,value  = self.mCurPetInfo.PetHP,valueQua = self.mCurPetInfo.PetHPQua},
            [3]  = {fightattr = Fightattr.ePetDEF,value = self.mCurPetInfo.PetDEF,valueQua = self.mCurPetInfo.PetDEFQua},
            [4]  = {fightattr = Fightattr.ePetSPD,value = self.mCurPetInfo.PetFSP,valueQua = self.mCurPetInfo.PetFSPQua},
        }
        -- 显示攻击,生命,防御,先手,四边形显示
        local function createDrawNode( parent,pos,scale )
            local bgSprite = ui.newSprite("cw_7.png")
            bgSprite:setPosition(pos)
            bgSprite:setScale(scale)
            parent:addChild(bgSprite)

            local bgSize = bgSprite:getContentSize()
            local attrInfo = {
                [Fightattr.ePetAP]  = cc.p(bgSize.width / 2,bgSize.height),
                [Fightattr.ePetHP]  = cc.p(0,bgSize.height / 2),
                [Fightattr.ePetDEF] = cc.p(bgSize.width / 2,0),
                [Fightattr.ePetSPD] = cc.p(bgSize.width,bgSize.height / 2),
            }
            for i,v in pairs(attrInfo) do
                local tempLabel = ui.newLabel({
                    text = ConfigFunc:getPetAttrName(i),
                    color = ColorList.ccBlack,
                    size = 26,
                })
                tempLabel:setPosition(v)
                bgSprite:addChild(tempLabel,5)
            end

            local longAxias = 220
            local shortAxias = 165
            local centerPos = cc.p(bgSize.width / 2,bgSize.height / 2)
            local attrValuePos = {}
            local compareValue = 1000

            for i,v in ipairs(formatData) do
                local pos = centerPos
                local percent = (v.valueQua / compareValue) < 0.15 and 0.15 or (v.valueQua / compareValue)
                if v.fightattr == Fightattr.ePetAP then
                    pos = cc.p(centerPos.x,centerPos.y + percent * longAxias / 2)
                elseif v.fightattr == Fightattr.ePetHP then
                    pos = cc.p(centerPos.x - percent * shortAxias / 2,centerPos.y)
                elseif v.fightattr == Fightattr.ePetDEF then
                    pos = cc.p(centerPos.x,centerPos.y - percent * longAxias / 2)
                elseif v.fightattr == Fightattr.ePetSPD then
                    pos = cc.p(centerPos.x + percent * shortAxias / 2,centerPos.y)
                end
                table.insert(attrValuePos,pos)

                local valueLabel = ui.newLabel({
                    text = v.valueQua,
                    size = 18,
                    color = ColorList.ccGold,
                    needOutLine = true,
                })
                valueLabel:setPosition(pos)
                bgSprite:addChild(valueLabel,5)
            end

            local rect = cc.DrawNode:create() 
            bgSprite:addChild(rect)
            rect:drawTriangle(attrValuePos[1],attrValuePos[2],attrValuePos[3],cc.c4f(66/255,92/255,94/255,1))
            rect:drawTriangle(attrValuePos[1],attrValuePos[3],attrValuePos[4],cc.c4f(66/255,92/255,94/255,1))
        end

        -- 显示基本属性文本
        local function createAttrLabel( parent,offset )
            local LabInfo = {
                petGrow             = cc.p(0,65),
                score               = cc.p(135,65),
                [Fightattr.ePetAP]  = cc.p(0,35),
                [Fightattr.ePetHP]  = cc.p(0,5),
                [Fightattr.ePetDEF] = cc.p(135,35),
                [Fightattr.ePetSPD] = cc.p(135,5),
                -- 创建函数
                createFunc = function ( name,pos,value )
                    local tempLabel = ui.newLabel({
                        text = name,
                        color = ColorList.ccBlack,
                        --needOutLine = true,
                        size = 20,
                    })
                    tempLabel:setPosition(pos)
                    tempLabel:setAnchorPoint(cc.p(0,0.5))
                    parent:addChild(tempLabel)
    
                    local valueLabel = ui.newLabel({
                        text = value,
                        needOutLine = true,
                        color = ColorList.ccGreen,
                        size = 20,
                        font = _FONT_PANGWA,
                    })
                    valueLabel:setAnchorPoint(cc.p(0,0.5))
                    valueLabel:setPosition(cc.p(pos.x + tempLabel:getContentSize().width + 5,pos.y))
                    parent:addChild(valueLabel)
                end,
            }

            -- 成长
            LabInfo.createFunc(TR("成长:"),cc.pAdd(LabInfo.petGrow,offset),self.mCurPetConfigData.petGrow)
            -- 评分
            LabInfo.createFunc(TR("评分:"),cc.pAdd(LabInfo.score,offset),self.mCurPetInfo.Score)
            -- 四个属性
            for i,v in ipairs(formatData) do
                LabInfo.createFunc(ConfigFunc:getPetAttrName(v.fightattr,true),cc.pAdd(LabInfo[v.fightattr],offset),v.value)
            end
        end

        createAttrLabel(parent,self.mCurSelectIndex < 1 and cc.p(55,165) or cc.p(35,380))
        createDrawNode(parent,self.mCurSelectIndex < 1 and cc.p(165,375) or cc.p(460,330),self.mCurSelectIndex < 1 and 0.8 or 1)

        -- 当前显示为背包的话,基本属性需要显示大卡牌
        if self.mCurSelectIndex < 1 then
            local tempPetNode = require("Common.CardNode").new({
                isBigCard = true,
                isTouchEnabled = true,
                width = 330,
                height = 450,
            })
            tempPetNode:setScale(0.8)
            tempPetNode:setPosition(cc.p(500,310))
            parent:addChild(tempPetNode)

            tempPetNode:setPet(self.mCurPetInfo,{CardShowAttr.eBorder, CardShowAttr.eName,
                CardShowAttr.eLevel,CardShowAttr.eStar,CardShowAttr.eStep})    
        end

        if self.mCurSelectIndex >= 1 then
            -- 横线
            local lineSprite = ui.newSprite("c_19.png")
            lineSprite:setScale(0.4)
            lineSprite:setPosition(cc.p(150,340))
            parent:addChild(lineSprite,5)
        end

        local petDesLabel = ui.newLabel({
            text = self.mCurPetConfigData.petDes,
            color = ColorList.ccBlack,
            size = self.mCurSelectIndex < 1 and 18 or 22,
            valign = ui.TEXT_VALIGN_TOP,
            dimensions = cc.size(280,0),
        })
        petDesLabel:setAnchorPoint(cc.p(0,1))
        petDesLabel:setPosition(cc.p(35,self.mCurSelectIndex < 1 and 150 or 220))
        parent:addChild(petDesLabel)
        return parent
    end

    -- 创建技能属性展示
    local function createSkillAttrUI( ... )
        local parent = ccui.Layout:create()
        layout:addChild(parent)

        -- 主动技能,被动技能
        for i,v in ipairs({
                [1] = {name = TR("主动技能"),y = 480},
                [2] = {name = TR("被动技能"),y = 250}
            }) do
            local bgSprite = ui.newSprite("c_20.png")
            bgSprite:setPosition(cc.p(120,v.y))
            parent:addChild(bgSprite)

            local tempLabel = ui.newLabel({
                text = v.name,
                size = 24,
                needOutLine = true,
                font = _FONT_PANGWA,
            })
            tempLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2,bgSprite:getContentSize().height / 1.5))
            bgSprite:addChild(tempLabel)
        end

        local changeSkillSortDesLab = ui.newLabel({
            text = TR("拖动技能可以交换技能释放顺序"),
            color = ColorList.ccBlack,
            size = 18,
        })
        changeSkillSortDesLab:setAnchorPoint(cc.p(0,0.5))
        changeSkillSortDesLab:setPosition(cc.p(220,480))
        parent:addChild(changeSkillSortDesLab)

        local lineSprite = ui.newSprite("c_19.png")
        lineSprite:setScale(1.0,0.6)
        lineSprite:setPosition(cc.p(330,300))
        parent:addChild(lineSprite,5)

        local activeSkillIcon = {}
        local activeStartPosition = cc.p(80,400)
        local iconDis = 120

        -- 宠物信息
        if not self.mCurPetInfo then
            return parent
        end

        -- 交换两个skill的顺序
        local function swapSkillSort( curIdx,nextIdx )
            local callback = function ( ... )
                activeSkillIcon[curIdx]:setTag(nextIdx)
                activeSkillIcon[nextIdx]:setTag(curIdx)

                table.sort(activeSkillIcon,function ( left,right )
                    return left:getTag() < right:getTag()
                end)

                activeSkillIcon[nextIdx]:setOpacity(0)
                for i = curIdx,curIdx < nextIdx and nextIdx - 1 or nextIdx + 1,curIdx < nextIdx and 1 or -1 do
                    activeSkillIcon[i]:runAction(cc.MoveTo:create(0.25,cc.p(activeStartPosition.x + (i - 1) * iconDis,activeStartPosition.y)))
                end

                activeSkillIcon[nextIdx]:setPosition(cc.p(activeStartPosition.x + (nextIdx - 1) * iconDis,activeStartPosition.y))
                activeSkillIcon[nextIdx]:runAction(cc.Sequence:create(cc.DelayTime:create(0.1),cc.FadeIn:create(0.15)))
            end
            
            local activeSkills = ConfigFunc:mergeAndSortActiveSkill(self.mCurPetInfo.SkillIds)
            activeSkills[curIdx].SkillIndex = nextIdx
            activeSkills[nextIdx].SkillIndex = curIdx

            table.sort(activeSkills,function ( left,right )
                return left.SkillIndex < right.SkillIndex
            end)

            local skillIdList = {}
            for i,v in ipairs(activeSkills) do
                table.insert(skillIdList,v.SkillId)
            end

            self:requestSortSkill(self.mCurPetInfo.Id,skillIdList,callback)
        end

        local pSenderPos = cc.p(0,0)
        local function moveSkillChangeSort( pSender,event )
            local start = pSender:getTouchBeganPosition() 
            if event == ccui.TouchEventType.began then
                pSender:setLocalZOrder(10)
                pSenderPos.x,pSenderPos.y = pSender:getPosition()
            elseif event == ccui.TouchEventType.moved then
                -- 最左边不能向左边移动,最右边不能向最右边移动
                -- 移动到最左边或者最右边不能移动
                local changePositionX = pSenderPos.x + pSender:getTouchMovePosition().x - start.x
                if pSender:getTag() == 1 and pSender:getTouchMovePosition().x - start.x < 0 then
                    return 
                elseif pSender:getTag() == #activeSkillIcon and pSender:getTouchMovePosition().x - start.x > 0 then
                    return
                elseif pSender:getTag() ~= 1 and changePositionX <= activeSkillIcon[1]:getPositionX() then
                    changePositionX = activeSkillIcon[1]:getPositionX()
                    return
                elseif pSender:getTag() ~= #activeSkillIcon and changePositionX >= activeSkillIcon[#activeSkillIcon]:getPositionX() then
                    changePositionX = activeSkillIcon[#activeSkillIcon]:getPositionX()
                    return
                end
                pSender:setPositionX(changePositionX)
            elseif event == ccui.TouchEventType.canceled or event == ccui.TouchEventType.ended then
                -- 交叉一半
                local function halfRectIntersection( v )
                    local pSenderSize = pSender:getContentSize()
                    pSenderPos.x,pSenderPos.y = pSender:getPosition()
                    local pSenderRect = cc.rect(pSenderPos.x - pSenderSize.width / 2,pSenderPos.y - pSenderSize.height / 2,
                        pSenderSize.width,pSenderSize.height)

                    local vSize = v:getContentSize()
                    local vX,vY = v:getPosition()
                    local vRect = cc.rect(vX - vSize.width / 2,vY - vSize.height / 2,vSize.width,vSize.height)

                    -- 判断相交区域是否大于一半
                    local intersection = cc.rectIntersection(pSenderRect,vRect)
                    if intersection.width * intersection.height >= vSize.width * vSize.height / 2 then
                        print("相交一半")
                        return true
                    end
                    return false
                end

                -- 两个中间
                local function indexBetweenBeforeAndNext( v )
                    local vIndex = v:getTag()
                    --if vIndex == 1 or vIndex == #activeSkillIcon then
                        --return false
                    --end

                    local nextV = activeSkillIcon[vIndex + 1]
                    if tolua.isnull(nextV) then
                        return false
                    end

                    if v:getPositionX() < pSender:getPositionX() and pSender:getPositionX() < nextV:getPositionX() then
                        print("两个中间")
                        return true
                    end
                    return false   
                end

                -- 重置ZOrder
                pSender:setLocalZOrder(1)
                local isSwap = false
                for k,v in pairs(activeSkillIcon) do
                    if v ~= pSender and halfRectIntersection(v) then
                        swapSkillSort(pSender:getTag(),v:getTag())
                        isSwap = true
                        return
                    end
                end

                for k,v in pairs(activeSkillIcon) do
                    if v ~= pSender and indexBetweenBeforeAndNext(v) then
                        swapSkillSort(pSender:getTag(),v:getTag())
                        isSwap = true
                        return
                    end
                end

                if not isSwap then
                    pSender:runAction(cc.MoveTo:create(0.15,cc.p(activeStartPosition.x + (pSender:getTag() - 1) * iconDis,activeStartPosition.y)))
                end
            end
        end

        -- 1,3为主动,4为被动,2为特性
        -- 找出技能中所有主动技能并且排序
        local activeSkills = ConfigFunc:mergeAndSortActiveSkill(self.mCurPetInfo.SkillIds)
        for i = 1,self.mCurPetConfigData.actSkillMax do
            local skillIcon
            if activeSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = activeSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    moveCallback = moveSkillChangeSort,
                })
                table.insert(activeSkillIcon,skillIcon)
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(activeStartPosition.x + (i - 1) * iconDis,activeStartPosition.y))
            parent:addChild(skillIcon)
        end

        local unActiveStartPos = cc.p(80,180)
        local unActiveSkills = self.mCurPetInfo.SkillIds["4"] or {}
        for i = 1,self.mCurPetConfigData.pasSkillMax do
            local skillIcon
            if unActiveSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = unActiveSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    isBattle = self:IsOnLeadHero(self.mCurPetInfo.Id),
                    isProtect = self:IsOnOtherHero(self.mCurPetInfo.Id)
                })
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(unActiveStartPos.x + (i - 1) * iconDis,unActiveStartPos.y))
            parent:addChild(skillIcon)
        end
        return parent
    end

    local viewType = {eBaseView = 1,eSkillView = 2}
    local curSelectedIdx = viewType.eBaseView
    local attrView = {
        [viewType.eBaseView] = {func = createBaseAttrUI,view = nil},
        [viewType.eSkillView] = {func = createSkillAttrUI,view = nil},
    }
    -- 创建基础,技能属性的Tab按钮
    local function createTabView( ... )
        local TabView = require("Common.TabView")
        local tabListNode = TabView.new({
            normalImage = "c_10.png",
            selectedImage = "c_9.png",
            disabledImage = "c_10.png",
            default = viewType.eBaseView,
            tabList = {{text = TR("基础属性")},{text = TR("技能属性")}},
            tabMargin = 10,             
            tabPosition = TabView.eTop,
            tabAlign = TabView.eLeft,  
            cellSize = cc.size(0,0), 
            changedHandler = function ( tag,index )
                if tolua.isnull(attrView[tag].view) then
                    attrView[tag].view = attrView[tag].func()
                else
                    attrView[tag].view:setVisible(true)
                    attrView[tag].view:setTouchEnabled(true)
                end

                for i,v in ipairs(attrView) do
                    if i ~= tag and not tolua.isnull(v.view) then
                        v.view:setVisible(false)
                        v.view:setTouchEnabled(false)
                    end
                end
                curSelectedIdx = tag
            end
        })
        tabListNode:setPosition(cc.p(10,520))
        layout:addChild(tabListNode)

        -- 横线
        local lineSprite = ui.newScale9Sprite("c_19.png")
        lineSprite:setContentSize(cc.size(640,7))
        lineSprite:setPosition(cc.p(320,519))
        layout:addChild(lineSprite,5)

        -- 规则按钮
        local ruleBtn = ui.newButton({
            normalImage = "zh_4.png",
            clickAction = function ()
                require("Data.Rule")
                ui.showRole(RuleDescription.ePet.desInfor)
            end
        })
        ruleBtn:setScale(0.9)
        ruleBtn:setPosition(cc.p(360,550))
        layout:addChild(ruleBtn)
    end

    -- 选中另外一个宠物,重新创建
    local function refreshPetInfo( ... )
        for i,v in ipairs(attrView) do
            if not tolua.isnull(v.view) then
                v.view:removeFromParent()
                v.view = nil
            end
        end
        attrView[curSelectedIdx].view = attrView[curSelectedIdx].func()
    end

    createTabView()

    return layout,refreshPetInfo
end

function PetMainScene:createOperateUpLv( operateId )
    local layout = self:createOperateUIBg(operateId)
    
    -- 最大升级等级
    local petUpLvMax = PetLvRelation.items_count

    -- 当前,下一级
    for i,v in ipairs({
            [1] = {name = TR("当前"),pos = cc.p(160,420)},
            [2] = {name = TR("下一级"),pos = cc.p(440,420)}
        }) do
        local bgSprite = ui.newSprite("c_20.png")
        bgSprite:setPosition(v.pos)
        bgSprite:setScale(0.7,1.3)
        layout:addChild(bgSprite)

        local tempLabel = ui.newLabel({
            text = v.name,
            size = 24,
            font = _FONT_PANGWA,
            color = ColorList.ccWhite,
        })
        tempLabel:setPosition(v.pos)
        layout:addChild(tempLabel)
    end

    -- 当前宠物信息,以及配置信息
    local formatData = { 
        [1] = {fightattr = Fightattr.ePetAP,value  = self.mCurPetInfo and self.mCurPetInfo.PetAPQua or 0},
        [2] = {fightattr = Fightattr.ePetHP,value  = self.mCurPetInfo and self.mCurPetInfo.PetHPQua or 0},
        [3] = {fightattr = Fightattr.ePetDEF,value = self.mCurPetInfo and self.mCurPetInfo.PetDEFQua or 0},
        [4] = {fightattr = Fightattr.ePetSPD,value = self.mCurPetInfo and self.mCurPetInfo.PetFSPQua or 0},
    }

    -- 保存下属性label
    local labelList = {}
    local visible = (self.mCurPetInfo ~= nil)
    for i,v in ipairs({
            [1] = {pos = cc.p(120,350),lv = self.mCurPetInfo and self.mCurPetInfo.Lv or 0},
            [2] = {pos = cc.p(405,350),lv = self.mCurPetInfo and self.mCurPetInfo.Lv + 1 or 0}
        }) do
        -- 等级
        table.insert(labelList,i,{})
        local tempLabel = ui.newLabel({
            text = TR("等级:"),
            color = ColorList.ccBlack,
            size = 22,
        })
        tempLabel:setAnchorPoint(cc.p(0,1))
        tempLabel:setPosition(cc.p(v.pos.x,v.pos.y + 35))
        layout:addChild(tempLabel)

        local arrowSprite = ui.newSprite("c_29.png")
        arrowSprite:setPosition(cc.p(300,v.pos.y + 20))
        arrowSprite:setScale(0.5)
        layout:addChild(arrowSprite)

        local valueLabel = ui.newLabel({
            text = v.lv < petUpLvMax and v.lv or TR("已到最高级"),
            color = ColorList.ccGreen,
            size = 22,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        valueLabel:setVisible(visible)
        valueLabel:setAnchorPoint(cc.p(0,1))
        valueLabel:setPosition(cc.p(v.pos.x + tempLabel:getContentSize().width + 10,v.pos.y + 35))
        layout:addChild(valueLabel)
        table.insert(labelList[i],valueLabel)

        for k,o in ipairs(formatData) do
            local dynamicY = v.pos.y - (k - 1) * 35
            tempLabel = ui.newLabel({
                text = ConfigFunc:getPetAttrName(o.fightattr,true),
                color = ColorList.ccBlack,
                size = 22,
            })
            tempLabel:setAnchorPoint(cc.p(0,1))
            tempLabel:setPosition(cc.p(v.pos.x,dynamicY))
            layout:addChild(tempLabel)

            arrowSprite = ui.newSprite("c_29.png")
            arrowSprite:setPosition(cc.p(300,dynamicY - 15))
            arrowSprite:setScale(0.5)
            layout:addChild(arrowSprite)

            local calcValue = visible and ConfigFunc:calcPetAttrValue(self.mCurPetConfigData.petGrow,o.fightattr,o.value,v.lv) or 0
            valueLabel = ui.newLabel({
                text = v.lv < petUpLvMax and calcValue or TR("已到最高"),
                color = ColorList.ccGreen,
                size = 22,
                font = _FONT_PANGWA,
                needOutLine = true,
            })
            valueLabel:setVisible(visible)
            valueLabel:setAnchorPoint(cc.p(0,1))
            valueLabel:setPosition(cc.p(v.pos.x + tempLabel:getContentSize().width + 10,dynamicY))
            layout:addChild(valueLabel)
            table.insert(labelList[i],o.fightattr,valueLabel)
        end
    end

     -- 横线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(600,4))
    lineSprite:setPosition(cc.p(330,200))
    layout:addChild(lineSprite,5) 

    -- 升级的消耗
    local upLvCostLayout = ccui.Layout:create()
    layout:addChild(upLvCostLayout)

    local function createUpLvCost( parent )
        if not self.mCurPetInfo then
            return
        end

        local costLabel = ui.newLabel({
            text = TR("消耗:"),
            size = 24,
            color = ColorList.ccBlack,
        })
        costLabel:setAnchorPoint(cc.p(1,0.5))
        costLabel:setPosition(cc.p(210,135))
        upLvCostLayout:addChild(costLabel)

        local rewardListView = ccui.ListView:create()
        rewardListView:setDirection(ccui.ScrollViewDir.horizontal)
        rewardListView:setBounceEnabled(true)
        rewardListView:setContentSize(cc.size(320,70))
        rewardListView:setPosition(cc.p(220,100))
        upLvCostLayout:addChild(rewardListView)

        local upLvCost = AnalysisStrResList(PetLvRelation.items[self.mCurPetInfo.Lv + 1] and PetLvRelation.items[self.mCurPetInfo.Lv + 1][self.mCurPetConfigData.colorLV].use or {})
        for k,v in pairs(upLvCost) do
            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled = false,
            })
        
            local ret = tempCard:setCardData({
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            tempCard:setScale(0.8)
            rewardListView:pushBackCustomItem(tempCard)

            if not tolua.isnull(ret[CardShowAttr.eNum].label) then
                if v.count > NetworkResData:getPlayerAttr(v.resourcetypeSub) then
                    ret[CardShowAttr.eNum].label:setColor(ColorList.ccRed)
                end
            end
        end
    end
    createUpLvCost(upLvCostLayout)

    local function refreshUpLvInfo( ... )
        if not self.mCurPetInfo then
            for k,v in pairs(labelList) do
                for i,o in pairs(v) do
                    o:setVisible(false)
                end
            end

            if not tolua.isnull(upLvCostLayout) then
                upLvCostLayout:removeAllChildren()
            end
            return
        end
        
        formatData = { 
            [1] = {fightattr = Fightattr.ePetAP,value  = self.mCurPetInfo and self.mCurPetInfo.PetAPQua or 0},
            [2] = {fightattr = Fightattr.ePetHP,value  = self.mCurPetInfo and self.mCurPetInfo.PetHPQua or 0},
            [3] = {fightattr = Fightattr.ePetDEF,value = self.mCurPetInfo and self.mCurPetInfo.PetDEFQua or 0},
            [4] = {fightattr = Fightattr.ePetSPD,value = self.mCurPetInfo and self.mCurPetInfo.PetFSPQua or 0},
        }

        dump(labelList,"XXXXXXXX")
        for i,v in ipairs({[1] = self.mCurPetInfo.Lv,[2] = self.mCurPetInfo.Lv + 1}) do
            labelList[i][1]:setString(tostring(v < petUpLvMax and v or TR("已到最高级")))
            labelList[i][1]:setVisible(true)
            for k,o in pairs(formatData) do
                local attrValue = ConfigFunc:calcPetAttrValue(self.mCurPetConfigData.petGrow,o.fightattr,o.value,v)
                labelList[i][o.fightattr]:setString(tostring(v < petUpLvMax and attrValue or TR("已到最高")))
                labelList[i][o.fightattr]:setVisible(true)
            end
        end

        if not tolua.isnull(upLvCostLayout) then
            upLvCostLayout:removeAllChildren()
            createUpLvCost(upLvCostLayout)
        end
    end

    local function showUpLvEffect( ... )
        formatData = { 
            [1] = {fightattr = Fightattr.ePetAP,value  = self.mCurPetInfo.PetAPQua},
            [2] = {fightattr = Fightattr.ePetHP,value  = self.mCurPetInfo.PetHPQua},
            [3] = {fightattr = Fightattr.ePetDEF,value = self.mCurPetInfo.PetDEFQua},
            [4] = {fightattr = Fightattr.ePetSPD,value = self.mCurPetInfo.PetFSPQua},
        }

        for i,v in pairs({[1] = self.mCurPetInfo.Lv,[2] = self.mCurPetInfo.Lv + 1}) do
            if v > petUpLvMax then
                labelList[i][1]:setString(TR("已到最高级"))
            else
                local curNum = tonumber(labelList[i][1]:getString())
                if curNum ~= v then
                    labelList[i][1]:numberChangeEffect(curNum,v)
                else
                    labelList[i][1]:setString(tostring(v))
                end
            end

            for k,o in pairs(formatData) do
                local attrValue = ConfigFunc:calcPetAttrValue(self.mCurPetConfigData.petGrow,o.fightattr,o.value,v)
                if v > petUpLvMax then
                    labelList[i][o.fightattr]:setString("Đã đạt tối đa")
                else
                    local curNum = tonumber(labelList[i][o.fightattr]:getString())
                    if curNum ~= attrValue then
                        labelList[i][o.fightattr]:numberChangeEffect(curNum,attrValue)
                    else
                        labelList[i][o.fightattr]:setString(tostring(attrValue))
                    end
                end
            end
        end

        if not tolua.isnull(upLvCostLayout) then
            upLvCostLayout:removeAllChildren()
            createUpLvCost(upLvCostLayout)
        end
    end

    -- 升级按钮
    for k,v in pairs({
            [1] = {x = 440,img = "cw_20.png"},
            [10] = {x = 170,img = "cw_21.png"}
        }) do
        local button = ui.newButton({
            normalImage = v.img,
            scale = 0.9,
            clickAction = function ( ... )
                --k 代表次数
                if not self.mCurPetInfo then
                    ui.showFlashView({parent = self,text = TR("当前没有可以升级的宠物哦")})
                    return
                end
                self:requestUpLv(self.mCurPetInfo.Id,k,function ( ... )
                    self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})
                    if self.mCurSelectIndex <= 0 then
                        -- 小卡的时候添加特效
                        self.mBagPageView._refresh_cur_card()
                        showUpLvEffect()
                        if self:IsOnLeadHero(self.mCurPetInfo.Id) or self:IsOnOtherHero(self.mCurPetInfo.Id) then
                            self.mPetSliderView:reloadData()
                        end
                    else
                        local curBigCard = self.mPetSliderView._refresh_cur_card()
                        if tolua.isnull(curBigCard) then
                            showUpLvEffect()
                            return
                        end

                        self.mBagPageView:reloadData()
                        -- 大卡的时候添加特效
                        ui.newEffect({
                            parent = curBigCard,
                            effectName = "effect_ui_renwuqianghua",
                            position = cc.p(curBigCard:getContentSize().width * 0.5, 30),
                            loop = false,
                            startListener = function()
                            end,
                
                            completeListener = function()
                                showUpLvEffect()
                            end,
                            endRelease = true,
                        })
                    end
                end)
            end
        })
        button:setPosition(cc.p(v.x,50))
        layout:addChild(button)
    end

    return layout,refreshUpLvInfo
end

function PetMainScene:createOperateDevour( operateId )
    local layout = self:createOperateUIBg(operateId)

    for i,v in ipairs({
            [1] = {name = TR("主动技能"),y = 430},
            [2] = {name = TR("被动技能"),y = 250}
        }) do
        local bgSprite = ui.newSprite("c_20.png")
        bgSprite:setPosition(cc.p(120,v.y))
        layout:addChild(bgSprite)

        local tempLabel = ui.newLabel({
            text = v.name,
            size = 24,
            needOutLine = true,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2,bgSprite:getContentSize().height / 1.5))
        bgSprite:addChild(tempLabel)
    end

    local lineSprite = ui.newSprite("c_19.png")
    lineSprite:setScale(1.0,0.6)
    lineSprite:setPosition(cc.p(330,270))
    layout:addChild(lineSprite,5)

    -- 放置技能
    local skillLayout = ccui.Layout:create()
    layout:addChild(skillLayout)

    local function createSkillList( ... )
        if not self.mCurPetInfo then 
            return
        end

        -- 1,3为主动,4为被动,2为特性
        -- 找出技能中所有主动技能并且排序
        local activeStartPosition = cc.p(80,360)
        local iconDis = 120
        local activeSkills = ConfigFunc:mergeAndSortActiveSkill(self.mCurPetInfo.SkillIds)
        for i = 1,self.mCurPetConfigData.actSkillMax do
            local skillIcon
            if activeSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = activeSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    --moveCallback = moveSkillChangeSort,
                })
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(activeStartPosition.x + (i -1) * iconDis,activeStartPosition.y))
            skillLayout:addChild(skillIcon)
        end
    
        local unActiveStartPos = cc.p(80,180)
        local unActiveSkills = self.mCurPetInfo.SkillIds["4"] or {}
        for i = 1,self.mCurPetConfigData.pasSkillMax do
            local skillIcon
            if unActiveSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = unActiveSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    isBattle = self:IsOnLeadHero(self.mCurPetInfo.Id),
                    isProtect = self:IsOnOtherHero(self.mCurPetInfo.Id),
                })
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(unActiveStartPos.x + (i - 1) * iconDis,unActiveStartPos.y))
            skillLayout:addChild(skillIcon)
        end
    end
    createSkillList()

    -- 当前选中的学员
    local curSelectedPetCardNode
    local curSelectedPetId

    local function refreshDevour( ... )
        skillLayout:removeAllChildren()
        createSkillList()

        if not tolua.isnull(curSelectedPetCardNode) then
            curSelectedPetCardNode:removeFromParent()
        end
        curSelectedPetCardNode = nil
        curSelectedPetId = nil
    end
    
    local pushPetLabel = ui.newLabel({
        text = TR("放入")..TR("灵宠"),
        color = ColorList.ccGold,
        font = _FONT_PANGWA,
        size = 24,
        needOutLine = true,
        dimensions = cc.size(60,0),
    })
    pushPetLabel:setPosition(cc.p(250,50))
    layout:addChild(pushPetLabel,5)
    
    local pushPetButton = ui.newButton({
        normalImage = "c_2.png",
        scale = 0.8,
        clickAction = function ( pSender )
            --筛选可以吞噬的宠物
            if not self.mCurPetInfo then
                ui.showFlashView({parent = self,text = TR("当前没有宠物哦!")})
                return 
            end

            local petList = {}
            for k,v in pairs(NetworkResData:getbattlePetList(false)) do
                if v.Id ~= self.mCurPetInfo.Id and v.InheritNum <= 0 then
                    if self.mCurPetConfigData.colorLV == PetModel.items[v.ModelId].colorLV then
                        table.insert(petList,clone(v))
                    end
                end
            end

            local layer 
            layer = require("Pet.PetSelectLayer").new(2,petList,function ( Id )
                local petInfo = self.mPetInfo[self:getPetIdxById(Id)]
                if not tolua.isnull(curSelectedPetCardNode) then
                    curSelectedPetCardNode:removeFromParent()
                end

                curSelectedPetCardNode = createCardNode({
                    isBigCard = false,
                    resourceTypeSub = ResourcetypeSub.ePet,
                    modelId = petInfo.ModelId,
                    cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel},
                    isTouch = false,
                    instanceData = petInfo,
                })
                curSelectedPetCardNode:setScale(0.85)
                curSelectedPetCardNode:setPosition(cc.p(250,50))
                layout:addChild(curSelectedPetCardNode,10)

                curSelectedPetId = Id

                layer:removeFromParent()
            end)
            self:addChild(layer,5)
        end,
    })
    pushPetButton:setPosition(cc.p(250,50))
    layout:addChild(pushPetButton)

    local surePushButton = ui.newButton({
        normalImage = "cw_22.png",
        scale = 0.9,
        clickAction = function ( pSender )
            if not self.mCurPetInfo or not curSelectedPetId then
                ui.showFlashView({parent = self,text = TR("当前没有宠物哦!")})
                return
            end

            self:requestDevourPet(self.mCurPetInfo.Id,curSelectedPetId,function ( ... )
                -- 刷新代币数量
                self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})
                
                pSender:setTouchEnabled(false)

                ui.newEffect({
                    parent = self,
                    effectName = "effect_ui_jinglianjinjie",
                    animation = "texiao" ,
                    position = curSelectedPetCardNode:getWorldPosition(),
                    loop = false,
                    completeListener = function()
                        if self.mCurSelectIndex <= 0 then
                            refreshDevour()
                            pSender:setTouchEnabled(true)

                            if self:IsOnLeadHero(self.mCurPetInfo.Id) or self:IsOnOtherHero(self.mCurPetInfo.Id) then
                                self.mHeroCardSliderView:reloadData()
                            end
                        else
                            -- 大卡的时候添加一个特效
                            local curBigCard = self.mPetSliderView._refresh_cur_card()
                            ui.newEffect({
                                parent = curBigCard,
                                effectName = "effect_ui_renwuqianghua",
                                position = cc.p(curBigCard:getContentSize().width * 0.5, 30),
                                loop = false,
                                startListener = function()
                                end,
                                completeListener = function()
                                    refreshDevour()
                                    pSender:setTouchEnabled(true)
                                end,
                                endRelease = true,
                            })
                        end
                    end,
                    startListener = function()
                    end,
                    endRelease = true,
                })
            end)
        end
    })
    surePushButton:setPosition(cc.p(370,50))
    layout:addChild(surePushButton)

    return layout,refreshDevour
end

function PetMainScene:createOperateSkill( operateId ) 
    local layout = self:createOperateUIBg(operateId)

    for i,v in ipairs({
            [1] = {name = TR("主动技能"),y = 430},
            [2] = {name = TR("被动技能"),y = 250}
        }) do
        local bgSprite = ui.newSprite("c_20.png")
        bgSprite:setPosition(cc.p(120,v.y))
        layout:addChild(bgSprite)

        local tempLabel = ui.newLabel({
            text = v.name,
            size = 24,
            needOutLine = true,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2,bgSprite:getContentSize().height / 1.5))
        bgSprite:addChild(tempLabel)
    end

    local lineSprite = ui.newSprite("c_19.png")
    lineSprite:setScale(1.0,0.6)
    lineSprite:setPosition(cc.p(330,270))
    layout:addChild(lineSprite,5)

    local studyDescLabel = ui.newLabel({
        text = TR("技能学习如果出现替换,取消替换也会消耗掉技能书。"),
        color = ColorList.ccBlack,
        size = 18,
        dimensions = cc.size(210,75),
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEST_VALIGN_CENTER,
    })
    studyDescLabel:setPosition(cc.p(525,50))
    layout:addChild(studyDescLabel)

    -- 放置技能
    local skillLayout = ccui.Layout:create()
    layout:addChild(skillLayout)

    local function createSkillList( ... )
        if not self.mCurPetInfo then 
            return
        end
        -- 1,3为主动,4为被动,2为特性
        -- 找出技能中所有主动技能并且排序
        local activeStartPosition = cc.p(80,360)
        local iconDis = 120
        local activeSkills = ConfigFunc:mergeAndSortActiveSkill(self.mCurPetInfo.SkillIds)
        for i = 1,self.mCurPetConfigData.actSkillMax do
            local skillIcon
            if activeSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = activeSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    --moveCallback = moveSkillChangeSort,
                })
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(activeStartPosition.x + (i - 1) * iconDis,activeStartPosition.y))
            skillLayout:addChild(skillIcon)
        end
    
        local unActiveStartPos = cc.p(80,180)
        local unActiveSkills = self.mCurPetInfo.SkillIds["4"] or {}
        for i = 1,self.mCurPetConfigData.pasSkillMax do
            local skillIcon 
            if unActiveSkills[i] then
                skillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = unActiveSkills[i].SkillId,
                    needName = true,
                    size = 20,
                    isTouch = true,
                    isBattle = self:IsOnLeadHero(self.mCurPetInfo.Id),
                    isProtect = self:IsOnOtherHero(self.mCurPetInfo.Id)
                })
            else
                skillIcon  = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                    end,
                })
                skillIcon:setEmpty({},"c_1.png", "c_99.png")
            end
            skillIcon:setTag(i)
            skillIcon:setPosition(cc.p(unActiveStartPos.x + (i - 1) * iconDis,unActiveStartPos.y))
            skillLayout:addChild(skillIcon)
        end
    end
    createSkillList()

    -- 当前选中学习的图标
    local curStudySkillIcon
    local curStudySkillId

    local function refreshSkill( ... )
        skillLayout:removeAllChildren()
        createSkillList()

        if not tolua.isnull(curStudySkillIcon) then
            curStudySkillIcon:removeFromParent()
        end

        curStudySkillIcon = nil
        curStudySkillId = nil
    end

    local pushSkillButton = ui.newButton({
        normalImage = "c_2.png",
        scale = 0.8,
        clickAction = function ( pSender )
            if not self.mCurPetInfo then
                ui.showFlashView({parent = self,text = TR("当前没有宠物哦!")})
                return
            end

            local layer 
            layer = require("Pet.SkillSelectLayer").new(self.mCurPetInfo.ModelId,function ( Id,modelId )
                if not tolua.isnull(curStudySkillIcon) then
                    curStudySkillIcon:removeFromParent()
                end

                curStudySkillId = Id
                curStudySkillIcon = createPetSkillIcon({
                    petModelId = self.mCurPetInfo.ModelId,
                    skillId = GoodsModel.items[modelId].outputModelID,
                    isTouch = false,
                })
                curStudySkillIcon:setScale(0.85)
                curStudySkillIcon:setPosition(cc.p(250,50))
                layout:addChild(curStudySkillIcon,10)

                layer:removeFromParent()
            end)
            self:addChild(layer)
        end,
    })
    pushSkillButton:setPosition(cc.p(250,50))
    layout:addChild(pushSkillButton)

    local pushSkillLabel = ui.newLabel({
        text = TR("放入")..TR("兽决"),
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
        font = _FONT_PANGWA,
        size = 24,
        needOutLine = true,
        dimensions = cc.size(60,0),
    })
    pushSkillLabel:setPosition(cc.p(250,50))
    layout:addChild(pushSkillLabel,5)

    local surePushButton = ui.newButton({
        normalImage = "cw_23.png",
        scale = 0.9,
        clickAction = function ( pSender )
            if not self.mCurPetInfo or not curStudySkillId then
                ui.showFlashView({parent = self,text = TR("当前没有兽决哦!")})
                return
            end

            self:requestStudySkill(self.mCurPetInfo.Id,curStudySkillId,function ( ... )
                pSender:setTouchEnabled(false)
                ui.newEffect({
                    parent = self,
                    effectName = "effect_ui_jinglianjinjie",
                    animation = "texiao" ,
                    position = curStudySkillIcon:getWorldPosition(),
                    loop = false,
                    completeListener = function()
                        refreshSkill()
                        pSender:setTouchEnabled(true)
                    end,
                    startListener = function()
                    end,
                    endRelease = true,
                })
            end)
        end
    })
    surePushButton:setPosition(cc.p(370,50))
    layout:addChild(surePushButton)

    return layout,refreshSkill
end

function PetMainScene:createSureReplaceSkill( fromSkillId,toSkillId,callback )
    local layer 
    layer = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        title = TR("提示"),
        leftBtnTitle = TR("确定"),
        rightBtnTitle = TR("取消"),
        closeBtnImage = "",
        leftBtnCallback = function ( ... )
            layer:removeFromParent()
            if callback then
                callback(true)
            end
        end,
        rightBtnCallback = function ( ... )
            layer:removeFromParent()
            if callback then
                callback(false)
            end
        end
    })
    self:addChild(layer)

    local curSkillIcon = createPetSkillIcon({
        petModelId = self.mCurPetInfo.ModelId,
        skillId = fromSkillId,
        needName = true,
        size = 20,
        isTouch = true,
    })
    curSkillIcon:setPosition(cc.p(layer.mBgSize.width * 0.3,layer.mBgSize.height * 0.65))
    layer.mBgSprite:addChild(curSkillIcon)

    local arrowSprite = ui.newSprite("c_29.png")
    arrowSprite:setPosition(cc.p(layer.mBgSize.width * 0.5,layer.mBgSize.height * 0.65))
    arrowSprite:setScale(0.8)
    layer.mBgSprite:addChild(arrowSprite)

    local toSkillIcon = createPetSkillIcon({
        petModelId = self.mCurPetInfo.ModelId,
        skillId = toSkillId,
        needName = true,
        size = 20,
        isTouch = true,
    })
    toSkillIcon:setPosition(cc.p(layer.mBgSize.width * 0.7,layer.mBgSize.height * 0.65))
    layer.mBgSprite:addChild(toSkillIcon)

    local desLabel = ui.newLabel({
        text = string.format(TR("你的技能{06FF00}%s{000000}将被替换成{06FF00}%s{000000},点击确认即替换,取消则不替换,技能书都会被消耗的哦!"),
            PetSkillModel.items[fromSkillId].name,PetSkillModel.items[toSkillId].name),
        color = ColorList.ccBlack,
        size = 22,
        valign = ui.TEXT_VALIGN_TOP,
        dimensions = cc.size(430,0),
    })
    desLabel:setPosition(cc.p(layer.mBgSize.width * 0.5,layer.mBgSize.height * 0.45))
    layer.mBgSprite:addChild(desLabel)
end

--- 网络请求 ---
-- 宠物上阵
function PetMainScene:requestPetCombat( slotId,petId,callback )
    -- 更换宠物有卸载和上阵两个步骤,需要这样处理下
    local function startRequest(slotId,petId,callback)
        LoadingWait:begin(self)
        HttpRequest("Slot", "PetCombat", {slotId,petId}, function( retVal )
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                if callback then
                    callback()
                end
            end
        end)
    end

    local CombatRequest = function ( ... )
        startRequest(slotId,petId,function ( ... )
            self:sortPetInfo()
            if callback then
                callback()
            end
        end)            
    end

    if not IdIsValid(petId) then
        -- 卸载宠物
        startRequest(slotId,EMPTY_ENTITY_ID,function ( ... )
            self:sortPetInfo()
            if callback then
                callback()
            end
        end)
    elseif self:IsOnLeadHero(petId) or self:IsOnOtherHero(petId) then
        -- 要上阵的宠物已经在阵容中了,需要卸载了,再上阵
        startRequest(self:getSlotIdByPetId(petId),EMPTY_ENTITY_ID,function ( ... )
            -- 如果当前要上阵的卡槽已经有宠物了,需要卸载
            if slotId == 0 and self.mPlayerInfo.CombatPet and IdIsValid(self.mPlayerInfo.CombatPet[1]) then
                startRequest(slotId,EMPTY_ENTITY_ID,function ( ... )
                    CombatRequest()
                end)
            elseif self.mHeroInfomation.SlotInfos[slotId] and IdIsValid(self.mHeroInfomation.SlotInfos[slotId].Pet) then
                startRequest(slotId,EMPTY_ENTITY_ID,function ( ... )
                    CombatRequest()
                end)
            else
                CombatRequest()
            end
        end)
    else
        CombatRequest()
    end 
end

-- 宠物升级
function PetMainScene:requestUpLv( petId,times,callback )
    LoadingWait:begin(self)
    HttpRequest("Pet", "PetLvUp", {petId,times}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            NetworkResData:modifyPetItem(retVal.Value)
            -- 重新设置引用
            self.mCurPetInfo = self.mPetInfo[self.mCurPetIndex]

            if callback then
                callback()
            end
        end
    end)
end

-- 更换主动技能顺序
function PetMainScene:requestSortSkill( petId,sort,callback )
    LoadingWait:begin(self)
    HttpRequest("Pet", "OrderPetSkill", {petId,sort}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 需要修改缓存数据
            local curPetInfo = clone(self.mPetInfo[self.mCurPetIndex])
            for i,v in ipairs(sort) do
                for k,o in pairs(curPetInfo.SkillIds) do
                    for j,t in pairs(o) do
                        if t.SkillId == v then
                            t.SkillIndex = i
                        end
                    end
                    table.sort(o,function ( left,right )
                        return left.SkillIndex < right.SkillIndex
                    end)
                end
            end
            NetworkResData:modifyPetItem(curPetInfo)
            if callback then
                callback()
            end
        end
    end)
end

-- 吞噬
function PetMainScene:requestDevourPet( petId,devourPetId,callback )
    LoadingWait:begin(self)
    HttpRequest("Pet", "PetInherit", {petId,devourPetId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 修改吞噬宠物过后的宠物信息
            NetworkResData:modifyPetItem(retVal.Value)
            -- 把被吞噬的宠物从列表中删除
            local devourPetInfo = {}
            table.insert(devourPetInfo,clone(self.mPetInfo[self:getPetIdxById(devourPetId)]))
            NetworkResData:deletePetItems(devourPetInfo)

            -- 重新排序
            self:sortPetInfo()
            self.mBagPageView:reloadData()

            -- 重新设置引用
            self.mCurPetInfo = self.mPetInfo[self:getPetIdxById(petId)]

            if callback then
                callback()
            end
        end
    end)
end

-- 学习兽决
function PetMainScene:requestStudySkill( petId,id,callback)
    LoadingWait:begin(self)
    HttpRequest("Pet", "LearnPetBook", {petId,id}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            local function studyCallback( retVal )
                NetworkResData:modifyPetItem(retVal.Value.PetInfo)
                -- 重新设置引用
                self.mCurPetInfo = self.mPetInfo[self.mCurPetIndex]
                if callback then
                    callback()
                end
            end

            -- 替换技能
            if IdIsValid(retVal.Value.ExchangeSkillId) then
                self:createSureReplaceSkill(retVal.Value.ExchangeSkillId,retVal.Value.GetedSkillId,function ( result )
                    self:requestCommitStudySkill(petId,result and 1 or 0,function ( retVal )
                        studyCallback(retVal)
                    end)
                end)
            else
                studyCallback(retVal)
            end
        end
    end)
end

-- 提交学习技能
function PetMainScene:requestCommitStudySkill( petId,ret,callback )
    LoadingWait:begin(self)
    HttpRequest("Pet", "CommitLearnPetBook", {petId,ret}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if callback then
                callback(retVal)
            end
        end
    end)
end

-- 测试添加宠物
function PetMainScene:requestAddPet( petModelId,count )
    LoadingWait:begin(self)
    HttpRequest("Pet", "TestAdd", {petModelId,count}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            ui.showFlashView({parent = self,text = TR("添加宠物成功")})
        end
    end)
end

-- 测试添加兽币和兽魂
function PetMainScene:requestAddPetRes( resourcetypeSub,count )
    LoadingWait:begin(self)
    HttpRequest("Pet", "TestAddPetGameResource", {resourcetypeSub,count}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            
        end
    end)
end

return PetMainScene