--[[
	文件名：PartnerCheerLayer.lua
	描述：小伙伴助威
	创建人：yuechunlin
	创建时间：2016.4.06
]]

local TabView = require("Common.TabView")

local TagEnum = {
	eStep = 1,		-- 突破
	eReborn = 2,	-- 转生
}

local curTouchPartner = nil

local PartnerCheerLayer = class("PartnerCheerLayer",function ( params )
	return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_36.png",      
        closeBtnImage = "c_15.png"}))
end)

function PartnerCheerLayer:ctor( params )
	curTouchPartner = nil
	self.mTag = TagEnum.eStep

	--初始化小伙伴信息
	self:initData()
	self:createUI()
end

function PartnerCheerLayer:initData( ... )
	-- body
	self.mData = {}
	local totalStep = 0
	local totalReborn = 0
	for k,v in pairs(NetworkResData:getInFormationHero()) do
	 	local isSlot,isPartner,iSlot = NetworkResData:heroInFormation(k)
	 	if isSlot and isPartner then
	 		-- 橙色以上
	 		if HeroModel.items[v.HeroModelId] and getColorLvByQuality(HeroModel.items[v.HeroModelId].quality) >= 5 then
	 			local data = NetworkResData:getHero(k)
	 			totalStep = totalStep + (data.Step or 0)
	 			local rebornItem = data.RebornId and RebornLvModel.items[data.RebornId]
	 			totalReborn = totalReborn + (rebornItem and rebornItem.rebornNum or 0)
	 			table.insert(self.mData,data)
	 		end
	 	end
	end
	self.mTotalStep = totalStep
	self.mTotalRebornStep = totalReborn
end

function PartnerCheerLayer:createUI( ... )
	local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height

	-- 标题装饰图
	local tempSprite = cc.Sprite:create("c_72.png")
    tempSprite:setPosition(w * 0.5,h * 0.89)
    self.mBgSprite:addChild(tempSprite)
    
    -- 标题背景图
    tempSprite = cc.Sprite:create("c_20.png")
    tempSprite:setPosition(w * 0.5,h * 0.84)
    self.mBgSprite:addChild(tempSprite)
    
    -- 标题
    local tempLab = ui.newLabel({
        text = TR("伙伴助威"),
        x = w * 0.5,
        y = h * 0.86,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        size = 30,
        font = _FONT_BUTTON,
        needOutLine = true,
    })
    self.mBgSprite:addChild(tempLab)

    -- 创建小伙伴显示列表
    self:createPartnerListView()
    self:createCheerAddAttrLabel()

    -- tab按钮
	local tabList = {
		[1] = {
			text = TR("突破"),
			tag = TagEnum.eStep,
		},
		--[2] = {
		--	text = TR("转生"),
		--	tag = TagEnum.eReborn,
		--},
	}

	local tabListNode = TabView.new({
		normalImage = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default = self.mTag,
        tabList = tabList,
        tabMargin = 10,             
        tabPosition = TabView.eTop,
        tabAlign = TabView.eLeft,  
        cellSize = cc.size(0,0), 

		changedHandler = function ( tag,index )
			self:refreshCurPage(tag,index)
		end
	})
	tabListNode:setPosition(cc.p(120,h * 0.7))
	self.mBgSprite:addChild(tabListNode)

	tempSprite = ui.newScale9Sprite("c_19.png")
	tempSprite:setContentSize(cc.size(w * 0.8,7))
	tempSprite:setPosition(cc.p(w * 0.5,h * 0.7))
	self.mBgSprite:addChild(tempSprite,5)

	tempLab = ui.newLabel({
		text = TR("点击伙伴头像可跳转伙伴突破!"),
		color = ColorList.ccBlack,
		size = 24,
	})
	tempLab:setAnchorPoint(cc.p(0,0))
	tempLab:setPosition(cc.p(430,h * 0.7 + 5))
	self.mBgSprite:addChild(tempLab)
end

-- 小伙伴突破或者转生,具体加成数据
function PartnerCheerLayer:createCheerAddAttrLabel()
	--[[local leftTotalLab = ui.newLabel({
		text = string.format(TR("当前所有小伙伴累积%s:"),self.mTag == TagEnum.eStep and TR("突破") or TR("转生")),
		color = ColorList.ccBlack,
		size = 22,
	})
	leftTotalLab:setPosition(cc.p(365,105))
	self.mBgSprite:addChild(leftTotalLab)

	local leftTotalValLab = ui.newLabel({
		text = "+"..tostring((self.mTag == TagEnum.eStep) and self.mTotalStep or self.mTotalRebornStep),
		color = ColorList.ccGreen,
		font = _FONT_PANGWA,
		size = 22,
		needOutLine = true,
	})
	leftTotalValLab:setAnchorPoint(cc.p(0,0.5))
	leftTotalValLab:setPosition(cc.p(365 + 5 + leftTotalLab:getContentSize().width / 2, 105))
	self.mBgSprite:addChild(leftTotalValLab)]]

	local tempLab = ui.newLabel({
		text = TR("橙色以上伙伴才能激活伙伴助威"),
		color = ColorList.ccBlack,
		size = 22,
	})
	tempLab:setPosition(cc.p(377,105))
	self.mBgSprite:addChild(tempLab)

	tempLab = ui.newLabel({
		text = TR("伙伴助威加成属性对所有上阵武将生效!"),
		color = ColorList.ccBlack,
		size = 22,
	})
	tempLab:setPosition(cc.p(377,70))
	self.mBgSprite:addChild(tempLab)

	local tempSprite = ui.newScale9Sprite("c_26.png")
	tempSprite:setContentSize(cc.size(390,390))
	tempSprite:setAnchorPoint(cc.p(0,0))
	tempSprite:setPosition(cc.p(650,50))
	self.mBgSprite:addChild(tempSprite)

	local arrow = ui.newSprite("c_35.png")
	arrow:setPosition(cc.p(195,220))
	arrow:setScale(0.8,0.8)
	tempSprite:addChild(arrow)

	arrow = ui.newSprite("c_35.png")
	arrow:setPosition(cc.p(195,190))
	arrow:setScale(0.8,0.9)
	tempSprite:addChild(arrow)

	local labelData = {}
	local posData = {}
	local curAddData = {}
	local nextAdddata = {}

	local function initLabelData( ... )
		-- body
		labelData = {
			[1] = {
				title = TR("当前"),
				total = string.format(TR("伙伴累积%s:"),self.mTag == TagEnum.eStep and TR("突破") or TR("转生")),
				totalVal = (self.mTag == TagEnum.eStep) and self.mTotalStep or self.mTotalRebornStep,
				y = 350,
			},
			[2] = {
				title = TR("下一级"),
				total = string.format(TR("伙伴累积%s:"),self.mTag == TagEnum.eStep and TR("突破") or TR("转生")),
				totalVal = (self.mTag == TagEnum.eStep) and self.mTotalStep + 1 or self.mTotalRebornStep + 1,
				y = 145,
			},
		}
	
		curAddData = (self.mTag == TagEnum.eStep) and HeroStepCheer.items[self.mTotalStep] or HeroRebornCheer.items[self.mTotalRebornStep]
		nextAdddata = (self.mTag == TagEnum.eStep) and HeroStepCheer.items[self.mTotalStep + 1] or HeroRebornCheer.items[self.mTotalRebornStep + 1]
	
		if not curAddData then
			curAddData = {APADD = 0,HPADD = 0,DEFADD = 0,}
		end
		
		if #self.mData <= 0 then
			labelData[2].totalVal = 0
			nextAdddata = {APADD = 0,HPADD = 0,DEFADD = 0,}
		end

		if not nextAdddata then
			nextAdddata = (self.mTag == TagEnum.eStep) and HeroStepCheer.items[HeroStepCheer.items_count] or HeroRebornCheer.items[HeroRebornCheer.items_count]
		end
	
		posData = {
			title = cc.p(195,0),
			total = cc.p(195,-35),
			data = {
				APADD = {title = TR("攻击:"),pos = cc.p(30,-70)}, 
				HPADD = {title = TR("生命:"),pos = cc.p(225,-70)},
				DEFADD = {title = TR("防御:"),pos = cc.p(30,-100)},	
			}
		}
	end

	-- 初始化当前tag需要的label数据
	initLabelData()

	-- 保存下需要根据tag 更新的Lable
	local needUpdateLabl = {}
	for i,v in ipairs(labelData) do
		table.insert(needUpdateLabl,{})
		tempLab = ui.newLabel({
			text = v.title,
			color = ColorList.ccGold,
			size = 26,
			needOutLine = true,
			font = _FONT_PANGWA,
		})
		tempLab:setPosition(cc.p(posData.title.x,v.y + posData.title.y))
		tempSprite:addChild(tempLab)

		local totalLab = ui.newLabel({
			text = v.total,
			color = ColorList.ccBlack,
			size = 24,
		})
		totalLab:setPosition(cc.p(posData.total.x,v.y + posData.total.y))
		tempSprite:addChild(totalLab)
		needUpdateLabl[i]["totalLab"] = totalLab

		local items_count = (self.mTag == TagEnum.eStep) and HeroStepCheer.items_count or HeroRebornCheer.items_count
		if v.totalVal >= items_count then
			v.totalVal = items_count
		end

		local totalValLab = ui.newLabel({
			text = "+"..tostring(v.totalVal),
			size = 24,
			needOutLine = true,
			font = _FONT_PANGWA,
			color = ColorList.ccGreen,
		})
		totalValLab:setAnchorPoint(cc.p(0,0.5))
		totalValLab:setPosition(cc.p(posData.total.x + totalLab:getContentSize().width / 2 + 5,v.y + posData.total.y))
		tempSprite:addChild(totalValLab)

		needUpdateLabl[i]["totalValLab"] = totalValLab

		for k,v1 in pairs(posData.data) do
			tempLab = ui.newLabel({
				text = v1.title,
				color = ColorList.ccBlack,
				size = 22,
			})
			tempLab:setAnchorPoint(cc.p(0,0.5))
			tempLab:setPosition(cc.p(v1.pos.x,v1.pos.y + v.y))
			tempSprite:addChild(tempLab)

			tempLab = ui.newLabel({
				text = "+"..tostring((i == 1) and curAddData[k] or nextAdddata[k]),
				color = ColorList.ccGreen,
				font = _FONT_PANGWA,
				needOutLine = true,
				size = 22,
			})
			tempLab:setAnchorPoint(cc.p(0,0.5))
			tempLab:setPosition(cc.p(v1.pos.x + 60,v1.pos.y + v.y))
			tempSprite:addChild(tempLab)

			needUpdateLabl[i][k] = tempLab
		end
	end

	local function refreshAddValueLabel( tag )
		-- body
		--leftTotalLab:setString(string.format(TR("当前所有小伙伴累积%s:"),self.mTag == TagEnum.eStep and TR("突破") or TR("转生")))
		--leftTotalValLab:setString("+"..tostring((self.mTag == TagEnum.eStep) and self.mTotalStep or self.mTotalRebornStep))

		initLabelData()
		for i,j in ipairs(needUpdateLabl) do
			local items_count = (self.mTag == TagEnum.eStep) and HeroStepCheer.items_count or HeroRebornCheer.items_count
			if labelData[i].totalVal >= items_count then
				labelData[i].totalVal = items_count
			end

			j.totalLab:setString(labelData[i].total)
			j.totalValLab:setString("+"..tostring(labelData[i].totalVal))

			local data = (i == 1) and curAddData or nextAdddata
			for k,v in pairs(data) do
				if j[k] then
					j[k]:setString("+"..tostring(v))
				end
			end
		end
	end
	self._refresh_add_val_label = refreshAddValueLabel
end

-- 小伙伴的显示列表
function PartnerCheerLayer:createPartnerListView( ... )
	-- 创建ListView
	local listViewSize = cc.size(505,300)

	self.mPartnerListView = ccui.ListView:create()
    self.mPartnerListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mPartnerListView:setBounceEnabled(true)
    self.mPartnerListView:setContentSize(listViewSize)
    self.mPartnerListView:setPosition(cc.p(125, 130))
    self.mBgSprite:addChild(self.mPartnerListView)

    local curVal = 0
	local maxVal = 0
    local function initProgressPercent( data )
    	if (self.mTag == TagEnum.eStep ) then
    		curVal = data.Step or 0
--			heroItem.stepUpClassID * 1000 + heroStep
    		local heroCfg = HeroModel and HeroModel.items and HeroModel.items[data.HeroModelId]
    		local stepTbl = heroCfg and HeroStepRelation and HeroStepRelation.items
    			and HeroStepRelation.items[heroCfg.stepUpClassID * 1000 + curVal]
    		maxVal = stepTbl and math.max(1, table.nums(stepTbl) - 1) or 10
    	else
    		local rbRow = data.RebornId and RebornLvModel and RebornLvModel.items and RebornLvModel.items[data.RebornId]
    		curVal = (rbRow and rbRow.rebornNum) or 0
    		if HeroRebornRelation and HeroRebornRelation.items and HeroRebornRelation.items[data.HeroModelId] then
    			maxVal = math.max(1, table.nums(HeroRebornRelation.items[data.HeroModelId]) - 1)
    		else
    			local maxRb = 0
    			for _, item in pairs((RebornLvModel and RebornLvModel.items) or {}) do
    				if type(item) == "table" and tonumber(item.rebornNum) and item.rebornNum > maxRb then
    					maxRb = item.rebornNum
    				end
    			end
    			maxVal = math.max(1, maxRb)
    		end
    	end
    end

    -- 保存下每个cell的进度条
	local progressList = {}
	local function cellForListView ( index,dataLeft,dataRight )
		local cellSize = cc.size(listViewSize.width,listViewSize.height / 3)
		local cellRoot = ccui.Widget:create()
		cellRoot:setAnchorPoint(cc.p(0.5,0.5))
		cellRoot:setContentSize(cellSize)

		local cellData = {
			[1] = {
				Step = dataLeft.Step,
				RebornStep = (dataLeft.RebornId and RebornLvModel.items[dataLeft.RebornId] and RebornLvModel.items[dataLeft.RebornId].rebornNum) or 0,
				HeroId = dataLeft.Id,
				HeroModelId = dataLeft.HeroModelId,
				pos = cc.p(0,cellSize.height / 2),
			},
		}
		if dataRight then 
			table.insert(cellData,{
				Step = dataRight.Step,
				RebornStep = (dataRight.RebornId and RebornLvModel.items[dataRight.RebornId] and RebornLvModel.items[dataRight.RebornId].rebornNum) or 0,
				HeroId = dataRight.Id,
				HeroModelId = dataRight.HeroModelId,
				pos = cc.p(5 + (listViewSize.width - 5) / 2,cellSize.height / 2),
			})
		end

		for i,v in ipairs(cellData) do
			initProgressPercent(v)

			local layout = ccui.Layout:create()
			layout:setContentSize(cc.size((listViewSize.width - 5) / 2,cellSize.height - 5))
			layout:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
			layout:setBackGroundColor(cc.c3b(167,201,203))
			layout:setAnchorPoint(cc.p(0,0.5))
			layout:setPosition(cc.p(v.pos.x,v.pos.y))
			layout:setTouchEnabled(true)
			layout:setTag(index - 1 + i)
			cellRoot:addChild(layout)

			layout:addTouchEventListener(function ( pSender,event )
				self:handlerTouchPartner(pSender,event)
			end)

			local cardNode = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = false,
            })
            cardNode:setHero({Id = v.HeroId,HeroModelId = v.HeroModelId}, {CardShowAttr.eBorder})
            cardNode:setPosition(cc.p(50,(cellSize.height - 5) * 0.5))
            cardNode:setScale(0.9)
            layout:addChild(cardNode)

            local partnerNameLab = ui.newLabel({
            	text = HeroModel.items[v.HeroModelId].name,
            	size = 24,
            	color = cc.c3b(0,233,244),
            	needOutLine = true,
            })
            partnerNameLab:setAnchorPoint(cc.p(0,0.5))
            partnerNameLab:setPosition(cc.p(100,cellSize.height * 0.7))
            layout:addChild(partnerNameLab)

            local progress = require("Common.ProgressBar").new({
            	barImage    = "xyzy_17.png",
                bgImage     = "xyzy_16.png",
                currValue   = curVal,  
                maxValue    = maxVal,
                barType     = ProgressBarType.eHorizontal,
                needLabel   = false,
                font = _FONT_PANGWA,
                size = 45,
                color = ColorList.ccWhite,
            })
            progress:setPosition(cc.p(170,20))
            progress:setScale(0.25,0.35)
            layout:addChild(progress)

            local progressLab = ui.newLabel({
            		text = string.format("%d/%d",curVal,maxVal),
            		font = _FONT_PANGWA,
            		size = 18,
            	})
            progressLab:setPosition(cc.p(170,22))
            layout:addChild(progressLab)

            table.insert(progressList,{[1] = progress,[2] = progressLab})
		end
		return cellRoot
	end

	-- 仅仅只需要刷新进度显示
	local function refreshListView( tag )
		for i,v in ipairs(progressList) do
			initProgressPercent(self.mData[i])

			v[1]:setMaxValue(maxVal)
			v[1]:setCurrValue(curVal)
			v[2]:setString(string.format("%d/%d",curVal,maxVal))
		end
	end
	self.mPartnerListView._refresh_list_view = refreshListView

	if(#self.mData <= 0) then
		local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无小伙伴"),
            fontSize    = 32,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setScale(0.6)
        emptyHintSprite:setPosition(listViewSize.width / 2, listViewSize.height / 2)
        self.mPartnerListView:addChild(emptyHintSprite)
        self.mPartnerListView:setTouchEnabled(false)
	end

	local i = 1
	while(self.mData[i]) do
		local cell = cellForListView(i,self.mData[i],self.mData[i + 1])
		self.mPartnerListView:pushBackCustomItem(cell)
		i = i + 2
	end
end

function PartnerCheerLayer:refreshCurPage( tag,index )
	-- 刷新list 中进度条
	if self.mTag ~= tag then
		self.mTag = tag
		self.mPartnerListView._refresh_list_view(tag)
		self._refresh_add_val_label(tag)
	end
end

function PartnerCheerLayer:handlerTouchPartner( pSender,event )
	-- body
	if event ~= ccui.TouchEventType.ended then
		return
	end

	if not tolua.isnull(curTouchPartner) then
		curTouchPartner:setBackGroundColor(cc.c3b(167,201,203))
	end
	pSender:setBackGroundColor(cc.c3b(224,209,155))
	curTouchPartner = pSender

	if self.mTag == TagEnum.eReborn then
		local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eZhuanSheng)
    	if not isOpen then
    	    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    	    return
    	end
    end

	--跳转到突破界面 self.mData[pSender:getTag()].HeroModelId
	local sharedDirector = cc.Director:getInstance()
	sharedDirector:pushScene(require("Hero.HeroUpdateScene").new(self.mTag == TagEnum.eStep and 2 or 3,
		NetworkResData:getHero(self.mData[pSender:getTag()].Id), function()
			sharedDirector:popScene()
			self:initData()
			self.mPartnerListView._refresh_list_view(self.mTag)
			self._refresh_add_val_label(self.mTag)
		end))
end

return PartnerCheerLayer
