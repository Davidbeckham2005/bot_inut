--[[
    文件名：DemonLayer
	描述：妖化
	创建人：yuechunlin
	创建时间：2017.06.11
--]]

local DemonLayer = class("DemonLayer", function ( ... )
	return cc.Node:create()
end)

function DemonLayer:ctor( heroInfo, updateFunc )
	-- 刷新父界面上的资源数量
	self.mUpdateFunc = updateFunc

	self.mHero = heroInfo or {}
	self.mHero.DemonLv = self.mHero.DemonLv or 0
	self.mHeroModel = HeroModel.items[self.mHero.HeroModelId]
	self.mPlayerInfo = NetworkResData:getPlayerInfo()

    self.mIsMaxDemon = false

    self:loadData()
    self:createUI()

    self:showAttr(true)
    self:refreshView()
end

function DemonLayer:loadData( ... )
    require("Hero.GetHeroAttribute")

    self.mCurrAttr = self.mNextAttr or GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, self.mHero.Step, self.mHero.DemonLv)
    self.mNextAttr = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, self.mHero.Step, self.mHero.DemonLv + 1)

    -- 解锁的buff
    local heroBuffMap = DemonBuffModel and DemonBuffModel.items and DemonBuffModel.items[self.mHero.HeroModelId]
    local tempBuffModel = heroBuffMap and heroBuffMap[(self.mHero.DemonLv or 0) + 1]
    self.mUnLockBuff = tempBuffModel and (ColorList.oranger .. TR("解锁特效技能:") .. ColorList.white .. tempBuffModel.buffDes) or ""

    -- 升级消耗
    self.mCost = {}
    self.mCostEqualModel = {}   --  消耗同名卡
    
    local demonMap = DemonModel and DemonModel.items and (DemonModel.items[self.mHeroModel.valueLv] or DemonModel.items[15])
    local tempDemonModel = demonMap and demonMap[(self.mHero.DemonLv or 0) + 1]
    if not tempDemonModel then
        -- 已达满级
        self.mNextAttr = {}
        self.mIsMaxDemon = true
    else
        self.mCost = AnalysisStrResList(tempDemonModel.useLv)

        -- 获取同名卡列表
        local function getEqualModelList( modelId )
            local heroData = NetworkResData:getHeroList(false)
            -- 未上阵的学员或者小伙伴
            local unbattleHeroList = {}
            for _, j in ipairs(heroData) do
                local inFormation, inPartner = NetworkResData:heroInFormation(j.Id)
                if not inFormation and not inPartner then
                    table.insert(unbattleHeroList, j)
                end
            end
            
            local equalModelList = {}
            for _,o in ipairs(unbattleHeroList) do
                if (o.Id ~= self.mHero.Id) and (o.HeroModelId == modelId) and checkHeroIsClean(o) then
                    table.insert(equalModelList, o)
                end
            end
            return equalModelList
        end

        if tempDemonModel.useNum > 0 then
            self.mCostEqualModel = getEqualModelList(self.mHero.HeroModelId)

            table.insert(self.mCost, {
                    resourcetypeSub = ResourcetypeSub.eHero,
                    modelId         = self.mHero.HeroModelId,
                    count           = tempDemonModel.useNum,
                })
        end
    end
end

function DemonLayer:createUI( ... )
	--当前妖化等级下卡牌形象卡牌
    self.mCurrCard = require("Common.CardNode").new({
        isBigCard 	   = true,
        isTouchEnabled = false,
    })
    self.mCurrCard:setPosition(cc.p(200, 260))
    self:addChild(self.mCurrCard)

    -- 下一级妖化等级下卡牌
    self.mNextCard = require("Common.CardNode").new({
        isBigCard      = true,
        isTouchEnabled = false,
    })
    self.mNextCard:setPosition(cc.p(936, 260))
    self:addChild(self.mNextCard)

    -- 创建显示学员属性提升的label
    self:createAttrInfo()

    -- 显示解锁的buff
    self.mUnLockBuffLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 22,
        valign      = ui.TEXT_VALIGN_TOP,
        dimensions  = cc.size(370, 0),
    })
    self.mUnLockBuffLabel:setPosition(cc.p(568, 210))
    self:addChild(self.mUnLockBuffLabel)

    -- 妖化的消耗
    self.mCostListView = ccui.ListView:create()
    self.mCostListView:setContentSize(cc.size(365, 120))
    self.mCostListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mCostListView:setBounceEnabled(true)
    self.mCostListView:setAnchorPoint(cc.p(0.5, 0))
    self.mCostListView:setPosition(cc.p(568, 80))
    self.mCostListView:setVisible(not self.mIsMaxDemon)
    self.mCostListView:setScale(0.8)
    self:addChild(self.mCostListView)

    self.mStartDemonBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("开始妖化"),
        clickAction = function ( ... )
            local demonMap = DemonModel and DemonModel.items and (DemonModel.items[self.mHeroModel.valueLv] or DemonModel.items[15])
            local tempModel = demonMap and demonMap[(self.mHero.DemonLv or 0) + 1]
            if tempModel and tempModel.needHeroStep > (self.mHero.Step or 0) then
                ui.showFlashView({text = string.format(TR("突破+%d,才能继续妖化哦"), tempModel.needHeroStep)})
                return
            end
            self:requestDemon()
        end
    })
    self.mStartDemonBtn:setPosition(cc.p(468, 50))
    self:addChild(self.mStartDemonBtn)

    self.mMaxDemonBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("Yêu Hóa Tối Đa"),
        clickAction = function ( ... )
            local demonMap = DemonModel and DemonModel.items and (DemonModel.items[self.mHeroModel.valueLv] or DemonModel.items[15])
            local tempModel = demonMap and demonMap[(self.mHero.DemonLv or 0) + 1]
            if tempModel and tempModel.needHeroStep > (self.mHero.Step or 0) then
                ui.showFlashView({text = string.format(TR("突破+%d,才能继续妖化哦"), tempModel.needHeroStep)})
                return
            end
            self:requestDemonMax()
        end
    })
    self.mMaxDemonBtn:setPosition(cc.p(668, 50))
    self.mMaxDemonBtn:setVisible(not self.mIsMaxDemon)
    self:addChild(self.mMaxDemonBtn)
end

-- 创建妖化属性提升显示
function DemonLayer:createAttrInfo(  )
    local tempY = 470
    -- 创建箭头
    for i = 1, 5 do
        local arrawSprite = ui.newSprite("c_29.png")
        arrawSprite:setPosition(cc.p(595, tempY - (i - 1) * 50))
        arrawSprite:setScale(0.6)
        self:addChild(arrawSprite)

        arrawSprite = ui.newSprite("c_29.png")
        arrawSprite:setPosition(cc.p(615, tempY - (i - 1) * 50))
        arrawSprite:setScale(0.6)
        self:addChild(arrawSprite)
    end

    -- 保存显示属性的Label
    self.mAttrLabels = {}
    self.mAttrLabels.DemonLv = {}
    for _, item in ipairs({
                {key = "curr", x = 515},
                {key = "next", x = 695}}) do

        local tempLabel = ui.newLabel({
            text        = "",
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 25,
            color       = GetColorByQuality(self.mHeroModel.quality, 1, true),
        })
        tempLabel:setPosition(cc.p(item.x, tempY))
        self:addChild(tempLabel)

        self.mAttrLabels.DemonLv[item.key] = tempLabel
    end

    --标签列表
    local tempLabelList = {
        {key = "FSP",text = TR("{c_21.png}先:")},
        {key = "AP", text = TR("{c_22.png}攻:")},
        {key = "DEF",text = TR("{c_23.png}防:")},
        {key = "HP", text = TR("{c_24.png}血:")}
    }

    for idx, v in ipairs(tempLabelList) do
        local inforLable = ui.newLabel({
            text        = v.text,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
        })
        inforLable:setPosition(cc.p(370, tempY - idx * 50))
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        self:addChild(inforLable)

        for _, item in ipairs({
                {key = "curr", x = 515, color = cc.c3b(0xF5, 0xC5, 0x35)},
                {key = "next", x = 695, color = cc.c3b(0x06, 0xff, 0x00)}}) do

            local tempSprite = ui.newScale9Sprite("rw_12.png")
            tempSprite:setPreferredSize(cc.size(120, 30))
            tempSprite:setPosition(cc.p(item.x, tempY - idx * 50))
            self:addChild(tempSprite)

            local tempLabel = ui.newLabel({
                text        = "",
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 25,
                color       = item.color,
            })
            tempLabel:setPosition(cc.p(item.x, tempY - idx * 50))
            self:addChild(tempLabel)

            self.mAttrLabels[v.key] = self.mAttrLabels[v.key] or {}
            self.mAttrLabels[v.key][item.key] = tempLabel
        end
    end
end

-- 刷新属性的变化
function DemonLayer:showAttr( needAction )
    for attrkey, v in pairs(self.mAttrLabels) do
        local tempValue = {curr = self.mCurrAttr[attrkey], next = self.mNextAttr[attrkey]}
        for key, tempLabel in pairs(v) do
            if tempValue[key] then
                if needAction then
                    local fromNum = tonumber(tempLabel:getString()) or 0
                    if tempValue[key] > fromNum then 
                        tempLabel:numberChangeEffect(fromNum, tempValue[key])
                    end
                else
                    tempLabel:setString(tempValue[key])
                end
            else
                tempLabel:setString("?")
            end
        end
    end
    -- 等级
    self.mAttrLabels.DemonLv["curr"]:setString(TR("妖化:") .. tostring(self.mHero.DemonLv))
    if self.mIsMaxDemon then
        self.mAttrLabels.DemonLv["next"]:setString("MAX")
    else
        self.mAttrLabels.DemonLv["next"]:setString(TR("妖化:") .. tostring(self.mHero.DemonLv + 1))
    end
end

-- 刷新界面显示
function DemonLayer:refreshView(  )
    local cellSize = cc.size(120, 120)
    local function cellForCostView( item )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)

        local costCard = createCardNode({
            resourceTypeSub = item.resourcetypeSub,
            modelId         = item.modelId,
            num             = item.count,
            cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eName},
            isTouch         = item.resourcetypeSub ~= ResourcetypeSub.eHero and true or false,
        })
        costCard:setPosition(cc.p(cellSize.width / 2,cellSize.height * 0.62))
        layout:addChild(costCard)

        local hadCount = 0
        if item.modelId == self.mHero.HeroModelId then
            for _, h in ipairs(self.mCostEqualModel or {}) do
                hadCount = hadCount + math.max(1, tonumber(h.Num) or 1)
            end
        else
            hadCount = GetResourceCount(item.resourcetypeSub, item.modelId)
        end

        local numBg,numLabel = ui.createLabelWithBg({
            bgFilename  = "c_49.png",    
            labelStr    = string.format("%s/%s",NumberToBigUnit(hadCount), NumberToBigUnit(item.count)),
            fontSize    = 18,
            color       = item.count > hadCount and ColorList.ccRed or ColorList.ccGreen,
            fontName    = _FONT_PANGWA,      
            alignType   = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,
        })
        numBg:setPosition(cc.p(costCard:getContentSize().width / 2,10))
        costCard:addChild(numBg)

        return layout
    end

    -- 显示大卡
    self.mCurrCard:setCardData({
        isBigCard       = true,
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId         = self.mHero.HeroModelId,
        cardShowAttrs   = {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality,CardShowAttr.eName, CardShowAttr.eBorder, 
            CardShowAttr.eHeroRace, CardShowAttr.eStar,CardShowAttr.eRebirth, CardShowAttr.eDemon},
        instanceData    = self.mHero,
        fashionModelId  = self.mPlayerInfo.FashionModelId
    })

    -- 如果已经妖化到最大的等级，则取消右边的显示
    if not self.mIsMaxDemon then
        local tempData = clone(self.mHero)
        tempData.DemonLv = tempData.DemonLv + 1
    
        self.mNextCard:setCardData({
            isBigCard       = true,
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId         = self.mHero.HeroModelId,
            cardShowAttrs   = {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality,CardShowAttr.eName, CardShowAttr.eBorder, 
                CardShowAttr.eHeroRace, CardShowAttr.eStar,CardShowAttr.eRebirth, CardShowAttr.eDemon},
            instanceData    = tempData,
            fashionModelId  = self.mPlayerInfo.FashionModelId
        })
    else
        self.mNextCard:setVisible(false)
    end

    -- 妖化的消耗显示
    self.mCostListView:removeAllItems()
    self.mCostListView:setVisible(not self.mIsMaxDemon)
    self.mCostListView:setContentSize(cc.size(math.min(#self.mCost, 3.5) * cellSize.width, cellSize.height))

    for _, v in ipairs(self.mCost) do
        local tempItem = cellForCostView(v)
        self.mCostListView:pushBackCustomItem(tempItem)
    end

    -- 解锁的buff
    self.mUnLockBuffLabel:setString(self.mUnLockBuff)

    -- 是否到最大妖化等级
    self.mStartDemonBtn:setVisible(not self.mIsMaxDemon)
    if self.mMaxDemonBtn then
        self.mMaxDemonBtn:setVisible(not self.mIsMaxDemon)
    end
end

-- 如果上阵获取战力,未上阵只组装rebornId
function DemonLayer:getHeroAttr(  )
    local heroAttr = {}
    if NetworkResData:heroInFormation(self.mHero.Id) then
        for i,v in ipairs(NetworkResData:getFormationInfo().SlotInfos) do
            if v.HeroId == self.mHero.Id then
                heroAttr.FAP = v.Property.FAP
                break
            end
        end
    end
    return heroAttr
end

function DemonLayer:onDemonLvUpSuccess(retVal, oldAttr)
    self.mHero.Id = retVal.Value.HeroId
    self.mHero.DemonLv = retVal.Value.DemonLv

    NetworkResData:modifyHeroItem(self.mHero)
    -- Universal Stack: HttpClient already applied Avatar.HeroInfo (Num decrement / Num<=0 delete)

    local _ = self.mUpdateFunc and self.mUpdateFunc()

    --播放音效
    playEffect("sound_rw_tupo.mp3")

    self:loadData()

    self:refreshView()

    local breakLayer
    breakLayer = require("Hero.HeroBreakInforLayer").new({
        type            = HeroEnhance.eDemon,
        Id              = self.mHero.Id,
        modelID         = self.mHero.HeroModelId,
        hero            = self.mHero,
        oldAttr         = oldAttr,
        newAttr         = self:getHeroAttr(),
        onCloseCallback = function( infoLayer )
            breakLayer:removeFromParent()
            self:showAttr(true)
        end
    })
    display.getRunningScene():addChild(breakLayer)
end

-- 请求妖化
function DemonLayer:requestDemon(  )
    if self.mIsMaxDemon or self.mRequesting then
        return
    end

    local tempIdList = {}
    for _, v in ipairs(self.mCost) do
        if v.modelId == self.mHero.HeroModelId then
            local totalDups = 0
            for _, h in ipairs(self.mCostEqualModel or {}) do
                totalDups = totalDups + math.max(1, tonumber(h.Num) or 1)
            end
            if v.count > totalDups then
                ui.showFlashView({text = string.format(TR("同名卡%s不足"), self.mHeroModel.name)})
                return
            else
                local remaining = tonumber(v.count) or 0
                for _, h in ipairs(self.mCostEqualModel or {}) do
                    local take = math.min(remaining, math.max(1, tonumber(h.Num) or 1))
                    for _ = 1, take do
                        table.insert(tempIdList, h.Id)
                    end
                    remaining = remaining - take
                    if remaining <= 0 then
                        break
                    end
                end
            end
        else
            if GetResourceCount(v.resourcetypeSub, v.modelId) < v.count then
                showGoodsNotEnough(v.resourcetypeSub, v.modelId)
                return
            end
        end
    end

    -- 没有妖化前的属性
    local oldAttr = self:getHeroAttr()

    self.mRequesting = true
    LoadingWait:begin(self)
    HttpRequest("Demon", "DemonLvUp", {self.mHero.Id, cjson.encode(tempIdList)}, function(retVal)
        self.mRequesting = false
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onDemonLvUpSuccess(retVal, oldAttr)
        end
    end)
end

-- 请求一键妖化最大
function DemonLayer:requestDemonMax()
    if self.mIsMaxDemon or self.mRequesting then
        return
    end
    local oldAttr = self:getHeroAttr()
    self.mRequesting = true
    LoadingWait:begin(self)
    HttpRequest("Demon", "DemonLvUpMax", {self.mHero.Id}, function(retVal)
        self.mRequesting = false
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:onDemonLvUpSuccess(retVal, oldAttr)
        end
    end)
end

return DemonLayer