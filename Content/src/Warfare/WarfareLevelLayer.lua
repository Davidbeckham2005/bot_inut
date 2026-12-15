--[[
	文件名:WarfareLevelLayer
	描述：战灵升级界面
	创建人:ydl
	创建日期:2016.8.25

]]

local MAX_FODDER_IDS = 256
local WarfareLevelLayer = class("WarfareLevelLayer",function (param)
	local layer 
	layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
		title = TR("结界升级"),
        bgImage = "c_36.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
        	if layer.mCallBack then
        		layer.mCallBack()
        	end
            layer:removeFromParent()
        end,
    }))
	return layer
end)
--param 参数战灵实例ID
--初始化
function WarfareLevelLayer:ctor(param)
	 --当前要升级的战灵实例Id
   	self.mWarfareId = param and param.Id
   	self.mCallBack = param.callback

   	 --名字文本
    self.mNameLabel = nil
    --升级前的等级
    self.mUpdateBeforeLv = nil
    --升级后的等级
    self.mUpdateLaterLv = nil
    --升级前的攻击力
    self.mUpdateBeforeAttr = nil
    --升级后的攻击力
    self.mUpdateLaterAttr = nil
    --进度条
    self.mProgerssBar = nil
    --创建升级按钮
    self.mUpdateBtn = nil
    --pageView
    self.mPageView = nil
    --数据
    self.mData = {}

    --添加测试数据
    -- self:addTest(25020101,10)
    --初始的时候加载数据
   	self:LoadData()
   	--创建UI
   	self:createUI()
end

function WarfareLevelLayer:createUI()
	local bgSize = self.mBgSprite:getContentSize()
	--添加背景图
	local bgSprite = cc.Sprite:create("yl_33.png")
    self.mBgSprite:addChild(bgSprite)
    bgSprite:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.5 - 38))

    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height * 0.9))
    self.mBgSprite:addChild(mountain)

    --创建控件的容器
    self.mContainer = ccui.Widget:create()
	self.mContainer:setAnchorPoint(cc.p(0, 0))
	self.mContainer:setPosition(cc.p(0, 0))
	self.mBgSprite:addChild(self.mContainer)

    --创建名字
	self.mNameLabel = ui.newLabel{
		text = TR("暂无"),
		size = 26,
        font = _FONT_TITLE,
        needOutLine = true,
	}
	self.mNameLabel:setPosition(cc.p(810,475))
	self.mBgSprite:addChild(self.mNameLabel)

	--中间箭头
    local jiantou = cc.Sprite:create("c_35.png")
    jiantou:setRotation(-90)
     jiantou:setPosition(cc.p(bgSize.width * 0.7, 200))
    self.mBgSprite:addChild(jiantou)

    -- 获取modelID
	local function getModelId(  )
		if self.mTotalWarfares and #self.mTotalWarfares >= 0 then
			for i,v in ipairs(self.mTotalWarfares) do
				if v.Id == self.mWarfareId then
					return v.ModelId
				end
			end
		end
	end
	if getModelId() then
		local attrName = FightattrName[tonumber(AnalysisStrAttrList(WarfarespiritModel.items[getModelId()].initialAttr)[1].fightattr)]
		local labelInfo = {
			[1] = { txt = TR("升级前"),fontColor = ColorList.ccPurple,pos = cc.p(669,250),},
			[2] = { txt = string.format(TR("等级\n%s"),attrName),fontColor = ColorList.ccLabelText,pos = cc.p(624,180),},
			[3] = { txt = TR("升级后"),fontColor = ColorList.ccPurple,pos = cc.p(925,250),},
			[4] = { txt = string.format(TR("等级\n%s"),attrName),fontColor = ColorList.ccLabelText,pos = cc.p(880,180),},
		}
		if labelInfo then
			for i = 1,#labelInfo do
				local label = ui.newLabel{
					text = labelInfo[i].txt,
					size = 22,
					color = labelInfo[i].fontColor,
				}
				label:setPosition(labelInfo[i].pos)
				if i == 2 or i == 4 then
					label:setAnchorPoint(cc.p(0.5,0))
					label:setMaxLineWidth(100)
				end
				self.mBgSprite:addChild(label)
			end
		end
	end
   

	--升级前的等级
	self.mUpdateBeforeLv = ui.newLabel{
		text = TR("0"),
		size = 22,
		color = ColorList.ccOranger,
	}
	self.mUpdateBeforeLv:setAnchorPoint(cc.p(0.5,0))
	self.mUpdateBeforeLv:setPosition(cc.p(685,205))
	self.mBgSprite:addChild(self.mUpdateBeforeLv)

	--升级前的攻击力
	self.mUpdateBeforeAttr = ui.newLabel{
		text = TR("+0"),
		size = 22,
		color = ColorList.ccOranger,
	}
	self.mUpdateBeforeAttr:setAnchorPoint(cc.p(0.5,0))
	self.mUpdateBeforeAttr:setPosition(cc.p(695,180))
	self.mBgSprite:addChild(self.mUpdateBeforeAttr)

	--升级后的等级
	self.mUpdateLaterLv = ui.newLabel{
		text = TR("0"),
		size = 22,
		color = ColorList.ccGreen,
	}
	self.mUpdateLaterLv:setAnchorPoint(cc.p(0.5,0))
	self.mUpdateLaterLv:setPosition(cc.p(950,205))
	self.mBgSprite:addChild(self.mUpdateLaterLv)

	--升级后的攻击力
	self.mUpdateLaterAttr = ui.newLabel{
		text = TR("+0"),
		size = 22,
		color = ColorList.ccGreen,
	}
	self.mUpdateLaterAttr:setAnchorPoint(cc.p(0.5,0))
	self.mUpdateLaterAttr:setPosition(cc.p(960,180))
	self.mBgSprite:addChild(self.mUpdateLaterAttr)

	--创建进度条
	self.mProgerssBar = require("Common.ProgressBar").new({
		barImage    = "c_62.png",
		bgImage     = "c_61.png",
		currValue   = 0,
		maxValue    = 0,
		barType     = ProgressBarType.eHorizontal,
		needLabel   = true,
        color = ColorList.ccWhite,
        size = 26,
	})
	self.mProgerssBar:setScaleX(0.45)
	self.mProgerssBar:setPosition(cc.p(815,100))
	self.mBgSprite:addChild(self.mProgerssBar)

    --创建升级的按钮
    self.mUpdateBtn = ui.newButton{
		normalImage = "c_7.png",
        text = TR("升级"),
        position = cc.p(235, 100),
        clickAction = nil,
	}
	self.mBgSprite:addChild(self.mUpdateBtn)

    -- Nút Up Tối Đa Linh Châu Kết Giới
    self.mUpdateMaxBtn = ui.newButton{
        normalImage = "c_7.png",
        text = TR("Up Tối Đa"),
        position = cc.p(435, 100),
        clickAction = function()
            self:WarfarelvUpMax(self.mWarfareId)
        end,
    }
    self.mBgSprite:addChild(self.mUpdateMaxBtn)

	self:refreshInfoUI()

	self:createPageView()
end

--创建空物体边框
function WarfareLevelLayer:createEmptyGoods(parent,pos)
	local huiBgSprite = cc.Sprite:create("c_92.png")
	huiBgSprite:setPosition(pos)
	parent:addChild(huiBgSprite)
end

--创建pageView
function WarfareLevelLayer:createPageView()
	local goodIndex = 1
	local lastSelectedItem = nil
	local firsteNode = nil
	local function createSlideCellView(cell, page)
		local  pageRow = 3
	    local  pageColumn = 4
	    local   currentPageShowCount = #self.mData.mWarfareList - ((page >= 1) and page - 1 or 0) * pageRow * pageColumn
	    currentPageShowCount = math.abs(currentPageShowCount) < pageRow *pageColumn and math.abs(currentPageShowCount) or pageRow *pageColumn
	    for i = 1,currentPageShowCount do
	    	local index = i + (page - 1) * pageRow * pageColumn
	    	if next(self.mData.mGoodsList) then
	    		local currentWarfare = self.mData.mGoodsList[index]
		    	if currentWarfare then
		    		local stackNum = math.max(1, tonumber(currentWarfare.Num) or 1)
		    		local goodsCard
		    		local function refreshSelection()
		    			local selected = (self.mSelectStateList and self.mSelectStateList[index]) or 0
		    			if selected > 0 then
		    				goodsCard:setSelectedImg()
		    			else
		    				goodsCard:removeSelectedImg()
		    			end
		    			if stackNum > 1 then
		    				local label = goodsCard:setCardCount(stackNum)
		    				if label and selected > 0 then
		    					label:setString(NumberToBigUnit(selected) .. "/" .. NumberToBigUnit(stackNum))
		    				end
		    			end
		    		end
		    		goodsCard = createCardNode({
		    			resourceTypeSub = ResourcetypeSub.eWarfareSpirit, 
		    			modelId = currentWarfare.ModelId, 
		    			cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel}, 
		    			isTouch = true,
		    			callFunc = function ( ... )
		    				if self.mSelectStateList then
		    					local oldQty = self.mSelectStateList[index] or 0
		    					local newQty = 0
		    					if oldQty < stackNum and (self.mSelectedFodderUnits or 0) < MAX_FODDER_IDS then
		    						newQty = oldQty + 1
		    					elseif oldQty == 0 then
		    						ui.showFlashView({parent = self, text = TR("已达到单次材料选择上限")})
		    						return
		    					end
		    					self.mSelectStateList[index] = newQty
		    					self.mSelectedFodderUnits = (self.mSelectedFodderUnits or 0) + (newQty - oldQty)
		    					refreshSelection()
		    				end
		    				self:refreshInfoUI()
		    			end,
		    		})
		    		goodsCard:setCardLevel(currentWarfare.Lv)
		    		refreshSelection()
		        	goodsCard:setPosition(cc.p(48 + 115 * ((i-1) % pageColumn),275 - 105  * (math.ceil(i / pageColumn) - 1)))
		        	cell:addChild(goodsCard)
		        else
		        	self:createEmptyGoods(cell,cc.p(48 + 115 * ((i-1) % pageColumn),275 - 105  * (math.ceil(i / pageColumn) - 1)))
		    	end
		    else
		    	self:createEmptyGoods(cell,cc.p(48 + 115 * ((i-1) % pageColumn),275 - 105  * (math.ceil(i / pageColumn) - 1)))
	    	end
		end
	end

	--添加一个pageView
    self.mPageView = require("Common.PageView").new{
     	default = 1,
        pageSize = cc.size(440, 500),
        --pageCount = #self.mData.mWarfareList > 0 and math.ceil(#self.mData.mWarfareList / 12 ) or 0,
        numberHandler = function ( ...)
        	return math.ceil(#self.mData.mWarfareList / 12 )
        end,
        cellHandler = createSlideCellView,
        changedHandler = function () 
        end,
    }
    self.mPageView:setAnchorPoint(cc.p(0, 0))
    self.mPageView:setPosition(110, 130)
    self.mBgSprite:addChild(self.mPageView)
    self.mPageView:setCustomScrollThreshold(50)
end
--刷新升级界面
function WarfareLevelLayer:refreshInfoUI()
	self.mContainer:removeAllChildren()
	if self.mTotalWarfares and #self.mTotalWarfares >= 0 then
		for i,v in ipairs(self.mTotalWarfares) do
			if v.Id == self.mWarfareId then
				local vModelId = tonumber(v.ModelId or v.WarfarespiritModelId)
				if not vModelId or not WarfarespiritModel.items[vModelId] then return end
				--创建卡片
				local card = createCardNode({
					resourceTypeSub = ResourcetypeSub.eWarfareSpirit, 
					modelId = vModelId, 
					cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel}, 
					isTouch = true,
				})
				card:setCardLevel(tonumber(v.Lv) or 0)
				card:setPosition(cc.p(800,390))
				self.mContainer:addChild(card)
				if self.mNameLabel then
					self.mNameLabel:setString(string.format(TR("%s"),WarfarespiritModel.items[vModelId].name))
				end
				local vExp = tonumber(v.Exp or v.EXP) or 0
				local colorLv = WarfarespiritModel.items[vModelId].colorLV
				local lvItems = WarfarespiritLvRelation.items[colorLv]
				local lv = tonumber(v.Lv) or 0
				if lvItems then
					if lv + 1 <= #lvItems then
						if self.mUpdateBeforeLv then
							self.mUpdateBeforeLv:setString(string.format(TR("%d"),lvItems[lv] and lvItems[lv].LV or lv))
						end
						if self.mUpdateLaterLv then
							if self:getCurrentExp() > 0 and vExp + self:getCurrentExp() >= lvItems[lv + 1].EXPTotal then
								--dump(self:getCurrentLv(vExp,vModelId,self:getCurrentExp()))
								self.mUpdateLaterLv:setString(string.format(TR("%d"),self:getCurrentLv(vExp,vModelId,self:getCurrentExp())))
							else
								self.mUpdateLaterLv:setString(string.format(TR("%d"),lvItems[lv + 1].LV))
							end
						end
						if self.mProgerssBar then
							self.mProgerssBar:setMaxValue(lvItems[lv + 1].EXPTotal)
							if self:getCurrentExp() > 0 then
								self.mProgerssBar:setCurrValue(vExp + self:getCurrentExp(),false)
							else
								self.mProgerssBar:setCurrValue(vExp,false)
							end
						end
						local callfunc = function ()
							self:updateWarfare(v.Id,self:getIdList())
						end
						if self.mUpdateBtn then
							self.mUpdateBtn:setClickAction(callfunc)
						end	
					elseif lv >= #lvItems then
						if self.mUpdateBeforeLv then
							self.mUpdateBeforeLv:setString(string.format(TR("%d"),lvItems[#lvItems].LV))
						end
						if self.mUpdateLaterLv then
							self.mUpdateLaterLv:setString(TR("已满级"))
						end
						if self.mProgerssBar then
							self.mProgerssBar:setMaxValue(lvItems[#lvItems].EXPTotal)
							if self:getCurrentExp() > 0 then
								self.mProgerssBar:setCurrValue(vExp + self:getCurrentExp(),false)
							else
								self.mProgerssBar:setCurrValue(lvItems[#lvItems].EXPTotal,false)
							end
							
						end
						local callfunc = function ()
							self:updateWarfare(v.Id,self:getIdList())
						end
						if self.mUpdateBtn then
							self.mUpdateBtn:setClickAction(callfunc)
						end
					end
				end
				if WarfarespiritModel.items[vModelId] then
					if AnalysisStrAttrList(WarfarespiritModel.items[vModelId].initialAttr)[1] then
						if self.mUpdateBeforeAttr then
							self.mUpdateBeforeAttr:setString(string.format(TR("+%d"),AnalysisStrAttrList(WarfarespiritModel.items[vModelId].initialAttr)[1].value+ AnalysisStrAttrList(WarfarespiritModel.items[vModelId].addAttr)[1].value * (lv)))
						end
						if lv >= #lvItems then
							if self.mUpdateLaterAttr then
								self.mUpdateLaterAttr:setString(TR(""))
							end
						else
							if self.mUpdateLaterAttr then
								if self:getCurrentExp() > 0 and vExp + self:getCurrentExp() >= lvItems[lv + 1].EXPTotal then
									local changeLV = self:getCurrentLv(vExp,vModelId,self:getCurrentExp())
									self.mUpdateLaterAttr:setString(string.format(TR("+%d"),AnalysisStrAttrList(WarfarespiritModel.items[vModelId].initialAttr)[1].value+ AnalysisStrAttrList(WarfarespiritModel.items[vModelId].addAttr)[1].value * (changeLV)))
								else
									self.mUpdateLaterAttr:setString(string.format(TR("+%d"),AnalysisStrAttrList(WarfarespiritModel.items[vModelId].initialAttr)[1].value+ AnalysisStrAttrList(WarfarespiritModel.items[vModelId].addAttr)[1].value * (lv + 1)))
								end
							end
						end
					end
				end
				break
			end
		end
	end
	--当材料为空时
	if self.mData and self.mData.mGoodsList then
		if not next(self.mData.mGoodsList) then
			local callfunc = function ()
				ui.showFlashView{parent = self, text = TR("缺少物品,无法升级"),}
			end
			if self.mUpdateBtn then
				self.mUpdateBtn:setClickAction(callfunc)
			end
		end 
	end	
end



--升级战灵
function WarfareLevelLayer:updateWarfare(id,list)
	if not list or #list == 0 then
		ui.showFlashView{parent = self, text = TR("尚未选择任何战灵,无法升级"),}
		return
	end
	self:WarfarelvUp(id,list)
end

--点击战灵获得当前的经验
function WarfareLevelLayer:getCurrentExp()
	local currentExp = 0
	if self.mData and self.mData.mGoodsList then
		for i,v in ipairs(self.mData.mGoodsList) do
			local qty = (self.mSelectStateList and self.mSelectStateList[i]) or 0
			if qty > 0 then
				local fMid = tonumber(v.ModelId or v.WarfarespiritModelId)
				local fExp = tonumber(v.Exp or v.EXP) or 0
				local baseExp = math.max(1, tonumber(fMid and WarfarespiritModel.items[fMid] and WarfarespiritModel.items[fMid].EXP) or 200)
				currentExp = currentExp + math.max(fExp, baseExp) * qty
			end
		end
	end
	return currentExp
end

--返回选中升级的等级
function WarfareLevelLayer:getCurrentLv(_currentExp,modelId,exp)
	local colorLv1 = WarfarespiritModel.items[modelId].colorLV
	local lvItems1 = clone(WarfarespiritLvRelation.items[colorLv1])
	if lvItems1 then
		local currentExp = _currentExp
		-- dump("--------currentExp -------")
		-- dump(currentExp)
		-- dump("------ add  exp -------")
		-- dump(exp)
		local templist = {}
		for i,v in ipairs(lvItems1) do
			table.insert(templist,v)
		end
		table.sort(templist,function(a,b)
			return a.LV < b.LV
		end)
		-- dump(templist)
		if #templist > 0 then
			for i,v in ipairs(templist) do
				if v.LV + 1 <= #templist then
					if currentExp + exp < templist[v.LV + 1].EXPTotal then
						dump(v.LV)
						return v.LV
					elseif currentExp + exp == templist[v.LV + 1].EXPTotal then
						return v.LV + 1
					elseif currentExp + exp >= templist[#templist].EXPTotal then
						return #templist
					end
				end
			end
		end
	end		
end

--获得消耗战灵的Id列表
function WarfareLevelLayer:getIdList()
	local idlist = {}
	if self.mData and self.mData.mGoodsList then
		for i,v in ipairs(self.mData.mGoodsList) do
			local qty = (self.mSelectStateList and self.mSelectStateList[i]) or 0
			for _ = 1, qty do
				table.insert(idlist, v.Id)
			end
		end
	end
	return idlist
end

--添加升级特效
function WarfareLevelLayer:addLvUpEffect()
	if self.mTotalWarfares then
		for i,v in ipairs(self.mTotalWarfares) do
			if v.Id == self.mWarfareId then
				local vMid = tonumber(v.ModelId or v.WarfarespiritModelId)
				local vCfg = vMid and WarfarespiritModel.items[vMid]
				if not vCfg then break end
				local colorLv = vCfg.colorLV
				local lvItems = WarfarespiritLvRelation.items[colorLv]
				local vLv = tonumber(v.Lv) or 0
				local vExp = tonumber(v.Exp or v.EXP) or 0
				if lvItems and vLv + 1 <= #lvItems then
					if vExp + self:getCurrentExp() >= lvItems[vLv + 1].EXPTotal then
						playEffect("sound_zb_jinjie.mp3")
				        ui.newEffect({
				            parent = self.mBgSprite,
				            scale = 0.5,
				            effectName = "effect_ui_jinglianjinjie",
				            animation= "texiao",
				            position = cc.p(800,390),
				            endRelease = true,
				        })
					end
				elseif lvItems and vLv >= #lvItems then
					return
				end
				break
			end
		end
	end
end


function WarfareLevelLayer:LoadData()
	if self.mData then
		--初始默认的战灵列表
		self.mData.mWarfareList = {}
		--排除要升级和上阵的战灵
		self.mData.mGoodsList = {}
		--状态列表
    	self.mSelectStateList = {}
		self.mSelectedFodderUnits = 0
		--总的战灵列表
		self.mTotalWarfares = NetworkResData:getWarfarespiritInfo(true)
		-- dump(self.mTotalWarfares)
		--下面首先要排除传升级的战灵
		if self.mTotalWarfares then
			for i,v in ipairs(self.mTotalWarfares) do
				if v.Id ~= self.mWarfareId and not NetworkResData:getWarfarespiritSlot(v.Id) then
					table.insert(self.mData.mGoodsList,v)
				end
			end
		end
		if self.mData.mGoodsList and #self.mData.mGoodsList >= 0 then
			--初始的时候将选中列表全部置为0
			if #self.mData.mGoodsList > 0 then
				for i=1,#self.mData.mGoodsList do
					table.insert(self.mSelectStateList,0)
				end
			end
			
			
			if #self.mData.mGoodsList < 36 then
				for i=1,36 do
					table.insert(self.mData.mWarfareList,i)
				end
			else
				self.mData.mWarfareList = self.mData.mGoodsList 
			end

			--初始加载背包的时候要对其战灵材料的等级进行一个排序
			table.sort(self.mData.mGoodsList,function(a,b)
				return a.Lv > b.Lv
			end)
		end
		if self.mPageView then
			self.mPageView:reloadData(nil,true)
		end
	end
end

--------------------请求网络---------------------
--添加战灵测试的时候使用
function WarfareLevelLayer:addTest(modelId,num)
	LoadingWait:begin(self)
    HttpRequest("Warfarespirit", "AddSpiritTest", {modelId,num}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	-- dump("添加战灵成功")
        	-- dump(retVal.Value)
        end
    end)
end
function WarfareLevelLayer:onSpiritLvUpSuccess(id, retVal)
	local val = retVal.Value or {}
	val.Id = id
	local mid = tonumber(val.ModelId or val.WarfarespiritModelId)
	if not mid and self.mTotalWarfares then
		for _, oldItem in ipairs(self.mTotalWarfares) do
			if oldItem.Id == id then
				mid = tonumber(oldItem.ModelId or oldItem.WarfarespiritModelId)
				break
			end
		end
	end
	if mid then
		val.ModelId = mid
		val.WarfarespiritModelId = mid
	end
	local expVal = tonumber(val.Exp or val.EXP) or 0
	val.Exp = expVal
	val.EXP = expVal
	NetworkResData:modifyWarfarespirits(val)
	-- Universal Stack: HttpClient already merged Avatar.WarfarespiritInfo (partial decrement / Num<=0 delete)
	self:addLvUpEffect()
	self:LoadData()
	self:refreshInfoUI()
end

--升级战灵
function WarfareLevelLayer:WarfarelvUp(id,list)
	LoadingWait:begin(self)
    HttpRequest("Warfarespirit", "SpiritLvUp", {id,list}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onSpiritLvUpSuccess(id, retVal)
        end
    end)
end

-- Up tối đa Linh Châu Kết Giới
function WarfareLevelLayer:WarfarelvUpMax(id)
	LoadingWait:begin(self)
    HttpRequest("Warfarespirit", "SpiritLvUpMax", {id}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onSpiritLvUpSuccess(id, retVal)
            ui.showFlashView({parent = self, text = string.format("Đã nâng Linh Châu lên Lv.%d!", tonumber(retVal.Value and retVal.Value.Lv) or 0)})
        end
    end)
end

return WarfareLevelLayer