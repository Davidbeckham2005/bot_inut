--[[
    文件名：HeroUpdateScene
	描述：武将的强化和突破
	创建人：黄涛（大）
	创建时间：2014.04.01
-- ]]

require("Config.HeroModel")
require("Config.HeroStepRelation")
require("Common.CommonFunc")

HeroEnhance = {
    eUpdate       = 1, -- 升级
    eBreakthrough = 2, -- 突破
    eRebirth      = 3, -- 转生
    eWarfare      = 4, -- 结界
    eDemon        = 5, -- 妖化
    eShenHong     = 6, -- 升红
}

local HeroupdateSelect = {
    eOne = 1,   -- 强化一次
    eTen = 2,   -- 强化10次
    eMax = 3,   -- Tăng tối đa
}

local HeroUpdateScene = class ("HeroUpdateScene",function()
    return ui.newScene("HeroUpdateScene")
end)

--[[
--参数
    selectType :为选择类型，枚举为:
    HeroEnhance =
    {
        eUpdate       = 1,  -- 升级
        eBreakthrough = 2,  -- 突破
        eRebirth      = 3,  -- 转生
        eWarfare      = 4,  -- 结界
        eDemon        = 5,  -- 妖化
    }

   hero:强化的学员
-- ]]
function HeroUpdateScene:ctor(selectType, hero, returnCallback)
    self.mCurTab = selectType or HeroEnhance.eUpdate
    self.returnCallback = returnCallback

    self:setHeroData(hero)
    self:setUnBatWfSpiritList()

    --base继承
    self.bgLayer = require("Common.CommonBgLayer").new({
        title           = "rw_3.png",
        bgSprite        = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.eHeroExp},
        useBgAsParent   = true,
        returnAction    = function()
            self:closeScene()
        end
    })
    self:addChild(self.bgLayer)

    self.mParentSprite = self.bgLayer:getBackgroundSprite()
    --    大底图
    self.bgSpriteBIg = cc.Sprite:create("rw_6.jpg")
    self.bgSpriteBIg:setPosition(cc.p(CONFIG_SCREEN_WIDTH / 2 , 10))
    self.bgSpriteBIg:setAnchorPoint(cc.p(0.5, 0))
    self.mParentSprite:addChild(self.bgSpriteBIg)

    self:createUi()
end

function HeroUpdateScene:closeScene()
    --- 新手引导逻辑
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
    if eventId == 11864	-- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
            or eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        self:nextStep(eventId, otherGuideId)
    end
    --- 新手引导逻辑结束

    -- 关闭按钮执行不同的操作
    if self.returnCallback then
        self.returnCallback()
    else
        cc.Director:getInstance():popScene()
    end
end

function HeroUpdateScene:createUi()
    --创建突破与强化的节点
    self.node = cc.Node:create()
    self.mParentSprite:addChild(self.node)

    local function cellOfPage(parent, idx)
        if idx == HeroEnhance.eUpdate then
            self:createHeroSlider()
        elseif idx == HeroEnhance.eBreakthrough then
            self:createHeroBreakthrough(self.mHero.Step)
        elseif idx == HeroEnhance.eRebirth then
            self:createRebirth()
        elseif idx == HeroEnhance.eWarfare then
            self:createWarfare()
        elseif idx == HeroEnhance.eDemon then
            self:createDemon()
        end

        if idx == HeroEnhance.eRebirth then
            self.bgSpriteBIg:setTexture("zsx_6.jpg")
        else
            self.bgSpriteBIg:setTexture("rw_6.jpg")
        end

        -- 执行该页面当前的新手引导
        self:executeGuide()
    end

    local function checkChangePageHandler( idx )
        -- body
        if idx == HeroEnhance.eRebirth then
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eReborn)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return false
            end
        elseif idx == HeroEnhance.eDemon then
            local demonLv = self.mHero.DemonLv or 0
            local demonMap = DemonModel and DemonModel.items and (DemonModel.items[self.mHeroTable.valueLv] or DemonModel.items[15])
            local demonCfg = demonMap and (demonMap[demonLv] or demonMap[0])
            local tempNeedStep = demonCfg and demonCfg.needHeroStep or 10
            if (self.mHero.Step or 0) < tempNeedStep then
                ui.showFlashView({parent = self, text = string.format(TR("突破+%d, 开启妖化"), tempNeedStep)})
                return false
            end
        end
        return true
    end

    self.mTabLayer = require("Common.TabView").new({
        normalImage     = "c_10.png",
        selectedImage   = "c_9.png",
        cellSize        = cc.size(0, 0),
        default         = self.mCurTab or HeroEnhance.eBreakthrough,
        isVert          = false,
        tabList         = {
            {x = 50,  y = 0, text = TR("升级")},
            {x = 200, y = 0, text = TR("突破")},
            {x = 350, y = 0, text = TR("转生")},
            {x = 500, y = 0, text = TR("结界")},
            {x = 650, y = 0, text = TR("妖化")},
        },
        cellHandler     = cellOfPage,
        checkChangePageHandler = checkChangePageHandler,
        changedHandler  = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(0, 523))
    self.mParentSprite:addChild(self.mTabLayer)

    -- 设置tab是否可见
    self:setTabItemsIsVisible(true)
end

function HeroUpdateScene:setTabItemsIsVisible( isInit )
    if not isInit then
        for k,v in pairs(self.mTabLayer:getTabs()) do
            if not v:isVisible() then
                self.mTabLayer:setTabVisibled(v:getTag(),true)
            end
        end
    end

    --如果该将不能突破，禁止使用突破
    if not ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, 1) then
        self.mTabLayer:setTabVisibled(HeroEnhance.eBreakthrough, false)
    end

    --如果该将不能强化，禁止使用强化
    if self.mHeroTable.specialType and self.mHeroTable.specialType == 255 then
        self.mTabLayer:setTabVisibled(HeroEnhance.eUpdate, false)
    end

    -- 转生是否开启
    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eReborn)
    if not isOpen then
        self.mTabLayer:setTabVisibled(HeroEnhance.eRebirth, false)
    else
        --该将不能转生,禁止转生
        if getColorLvByQuality(self.mHeroTable.quality) < 5 then
            self.mTabLayer:setTabVisibled(HeroEnhance.eRebirth, false)
        else
            -- 小伙伴不能转生
            local mateInfor = NetworkResData:getFormationInfo(false).MateInfos or {}
            for i, v in pairs(mateInfor) do
                if v.HeroId == self.mHero.Id then
                    self.mTabLayer:setTabVisibled(HeroEnhance.eRebirth, false)
                    break
                end
            end
        end
    end

    -- 战阵是否开启
    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eWarfare)
    if not isOpen then
        self.mTabLayer:setTabVisibled(HeroEnhance.eWarfare, false)
    else
        -- 战阵是否开启
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eWarfare)
        if not isOpen then
            self.mTabLayer:setTabVisibled(HeroEnhance.eWarfare, false)
        else
            -- 是否主角,是否品质>15
            if NetworkResData:getMainSlotInfo().HeroId ~= self.mHero.Id and self.mHeroTable.quality < 15 then
                self.mTabLayer:setTabVisibled(HeroEnhance.eWarfare, false)
            else
                -- 未上阵不显示
                if not self.mCurSlotId then
                    self.mTabLayer:setTabVisibled(HeroEnhance.eWarfare, false)
                end
            end
        end
    end

    -- 妖化是否开启
    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eDemon)
    if not isOpen then
        self.mTabLayer:setTabVisibled(HeroEnhance.eDemon, false)
    else
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDemon)
        if not isOpen then
            self.mTabLayer:setTabVisibled(HeroEnhance.eDemon, false)
        else
            -- 资质15以上可以妖化
            if NetworkResData:getMainSlotInfo().HeroId == self.mHero.Id or self.mHeroTable.quality < 15 then
                self.mTabLayer:setTabVisibled(HeroEnhance.eDemon, false)
            end
        end
    end

    -- 处理tab 上小红点
    self:setTabViewRedDot()
end

function HeroUpdateScene:setHeroData( heroData )
    self.mHero = heroData
    self.mHeroTable = HeroModel.items[self.mHero.HeroModelId]
    self.mCurSlotId = table.foreach(NetworkResData:getFormationInfo().SlotInfos,function ( k,v )
        if v.HeroId == self.mHero.Id then
            return k
        end
    end)
end

-- 每次上下阵,或者战灵升级过后,都更新下未上阵战灵列表
function HeroUpdateScene:setUnBatWfSpiritList( modifyItem,typeID )
    if not modifyItem then
        self.mUnBatSpiritList = {}
        local wfSpiritModel = WarfarespiritModel.items
        local wfSpiritList = NetworkResData:getWarfarespiritInfo()
        for k,v in pairs(wfSpiritList) do
            if not NetworkResData:getWarfarespiritSlot(v.Id) then
                local mid = tonumber(v.ModelId or v.WarfarespiritModelId)
                local spCfg = mid and wfSpiritModel[mid]
                if spCfg and spCfg.typeID and spCfg.typeID ~= 16 then
                    local tId = spCfg.typeID
                    if not self.mUnBatSpiritList[tId] then
                        self.mUnBatSpiritList[tId] = {}
                    end
                    table.insert(self.mUnBatSpiritList[tId],v)
                end
            end
        end
    else
        for k,v in pairs(self.mUnBatSpiritList[typeID] or {}) do
            if v.Id == modifyItem.Id then
                v.Lv = modifyItem.Lv
                return
            end
        end
    end
end

-- 是否可以更换或者上阵
function HeroUpdateScene:isInsertOrReplaceWfSpirit( slotId )
    if not self.mCurSlotId then
        return false
    end

    local wfSpiritModel = WarfarespiritModel.items
    local comBatWfSpiritNum = (self.mHero and self.mHero.WarfareColorLv or 0) - 1
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos

    local slotInfo = slotInfos and slotInfos[self.mCurSlotId]
    local wfSpiritInfo = (slotInfo and slotInfo.Warfarespirit) or {}

    local typeIDList = {}
    for k,v in pairs(wfSpiritInfo) do
        if IdIsValid(v.Id) then
            local spCfg = wfSpiritModel[v.ModelId or v.WarfarespiritModelId]
            if spCfg then
                typeIDList[spCfg.typeID] = 1
            end
        end
    end

    if slotId then
        local ret = {}
        table.insert(ret,wfSpiritInfo[slotId])
        wfSpiritInfo = ret
    end

    if table.nums(wfSpiritInfo) <= 0 then
        return false
    end

    for k,v in pairs(wfSpiritInfo) do
        if not IdIsValid(v.Id) then
            -- 空卡槽,还未镶嵌
            return table.foreach(self.mUnBatSpiritList,function ( j,o )
                if not typeIDList[j] then
                    return true
                end
            end) or false
        else
            local vMid = tonumber(v.ModelId or v.WarfarespiritModelId)
            local vCfg = vMid and wfSpiritModel[vMid]
            local typeID = vCfg and vCfg.typeID
            local curTypeList = typeID and self.mUnBatSpiritList[typeID]

            local canReplace = vCfg and table.foreach(curTypeList or {},function ( j,o )
                local oMid = tonumber(o.ModelId or o.WarfarespiritModelId)
                local oCfg = oMid and wfSpiritModel[oMid]
                if oCfg and oCfg.colorLV > vCfg.colorLV then
                    return true
                end
            end)

            if canReplace then
                return true
            end

            -- 其他类型是否有更好的品级的可以更换
            canReplace = vCfg and table.foreach(self.mUnBatSpiritList,function ( j,o )
                if not typeIDList[j] then
                    local highColorLv = table.foreach(o,function ( m,n )
                        local nMid = tonumber(n.ModelId or n.WarfarespiritModelId)
                        local nCfg = nMid and wfSpiritModel[nMid]
                        if nCfg and vCfg.colorLV < nCfg.colorLV then
                            return true
                        end
                    end)

                    if highColorLv then
                        return true
                    end
                end
            end) or false

            return canReplace
        end
    end

    return false
end

function HeroUpdateScene:setTabViewRedDot( ... )
    if not self.mCurSlotId then
        -- 未上阵,不处理小红点
        return
    end

    local function dealRedDotVisible(redDotSprite)
        local redDotData = 0
        local activat, level, step = CalcPrefData:slotWarfareStatus(self.mCurSlotId)
        if activat or level or step then
            redDotData = 1
        end

        if (self.mHero and self.mHero.WarfareColorLv or 0) > 0 and self:isInsertOrReplaceWfSpirit() then
            redDotData = 1
        end

        redDotSprite:setVisible(redDotData == 1)
    end

    local tabItems = self.mTabLayer:getTabs()
    for i,v in ipairs(tabItems) do
        if v:getTag() == HeroEnhance.eWarfare and v:isVisible() then
            if not tolua.isnull(v.redDotSprite) then
                v.redDotSprite:removeFromParent()
            end

            local btnSize = v:getContentSize()
            local reddotSprite = ui.createBubble({
                position = cc.p(btnSize.width - 10, btnSize.height - 10)
            })
            v:addChild(reddotSprite)
            v.redDotSprite = reddotSprite
    
            local eventNames = {}
            table.insert(eventNames,EventsName.eWarfareRedPrefix)
            Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
            dealRedDotVisible(reddotSprite)
        end
    end
end

--创建武将
function HeroUpdateScene:createHeroSlider()
    self.node:removeAllChildren()

    -- 强化信息背景图
    self.HeroInforBgSprite = nil
    self.HeroInforBgSprite = cc.Node:create()
    self.HeroInforBgSprite:setPosition(cc.p(470, 10))
    self.HeroInforBgSprite:setContentSize(cc.size(637, 510))
    self.node:addChild(self.HeroInforBgSprite)

    self:createUpdateInfor()

    --判断需要升级的将是否为已经上阵
    local index = 1
    self.mbattleHeroList = { }

    local a,b = NetworkResData:heroInFormation(self.mHero.Id)
    if a == true and b == false then
        -- 阵容卡槽信息: O(6) lookup instead of deep-cloning entire hero inventory
        self.mbattleHeroList = {}
        local formationInfo = NetworkResData:getFormationInfo().SlotInfos or {}
        for i = 2, #formationInfo do
            local v1 = formationInfo[i]
            if v1 and IdIsValid(v1.HeroId) then
                local heroObj = NetworkResData:getHero(v1.HeroId)
                if heroObj then
                    table.insert(self.mbattleHeroList, heroObj)
                end
            end
        end

        for i, v in ipairs(self.mbattleHeroList) do
            if v.Id == self.mHero.Id then
                index = i
                break
            end
        end
        if #self.mbattleHeroList == 0 then
            table.insert(self.mbattleHeroList, self.mHero)
        end
    else
        table.insert(self.mbattleHeroList, self.mHero)
    end

    local createCellView = function(cell, page, model)
        local card = require("Common.CardNode").new({
            isBigCard      = true,
            isTouchEnabled = false,
        })
        local cardInfor = card:setCardData(
            {
                isBigCard       = true,    -- 是否是大卡显示
                resourceTypeSub = ResourcetypeSub.eHero , -- 资源类型
                modelId         = self.mbattleHeroList[page].HeroModelId,  -- 模型Id
                num             = nil, -- 资源数量
                cardShowAttrs   = {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, 
                    CardShowAttr.eHeroRace, CardShowAttr.eStar, CardShowAttr.eRebirth, CardShowAttr.eDemon}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                instanceData    = self.mbattleHeroList[page], -- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
                fashionModelId  = NetworkResData:getPlayerInfo().FashionModelId
            }
        )
        cell:addChild(card)
        card:setPosition(cc.p(cell:getContentSize().width * 0.5, cell:getContentSize().height * 0.5))
        card:setTag(page)
    end

    --创建pageview
    self.pageView = require("Common.PageView").new{
        pageSize      = cc.size(350, 500),
        numberHandler = function()
            return #self.mbattleHeroList
        end ,
        cellHandler   = createCellView,
        changedHandler = function(toIndex, fromIndex)
            self.mEffectInfor = nil
            self.mPageIndex = toIndex
            -- 重新设置HeroInfo
            local targetHero = self.mbattleHeroList and self.mbattleHeroList[toIndex]
            if not targetHero then
                return
            end
            self:setHeroData(targetHero)

            local pageNode = self.pageView and self.pageView:getPage(toIndex)
            self.mCard = pageNode and pageNode:getChildByTag(toIndex) or nil

            self:setTabItemsIsVisible()

            self:refreshUpdateHeroInfor()
        end,
        indicator   = "cursor",
        default     = index
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(50, 0)
    self.node:addChild(self.pageView)
    self:createHeroUpdate()
end

--武将强化界面
function HeroUpdateScene:createHeroUpdate()
    self.mUpButton = { }
    local tableList = {}

    self.mUpdateBtnInfos = {
        {
            button      = nil, -- 缓存按钮对象，用于新手引导
            normalImage = "c_76.png",
            text        = TR("升10次"),
            clickAction = function()
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
                if eventId == 11863 then --	箭头指向“强10次”
                    self:nextStep(eventId, otherGuideId)
                else
                    self:executeGuide()
                end
                --- 新手引导逻辑结束

                self:HeroUpdateButoonClicked(HeroupdateSelect.eTen)
            end,
        },
        {
            button      = nil, -- 缓存按钮对象，用于新手引导
            normalImage = "c_76.png",
            text        = TR("升 级"),
            clickAction = function()
                self:HeroUpdateButoonClicked(HeroupdateSelect.eOne)
            end,
        },
        {
            button      = nil,
            normalImage = "c_76.png",
            text        = "Tăng Tối Đa",
            fontSize    = 21,
            clickAction = function()
                self:HeroUpdateButoonClicked(HeroupdateSelect.eMax)
            end,
        },

    }
    local btnPosX = {610, 785, 960}
    for index, btnInfo in ipairs(self.mUpdateBtnInfos) do -- table.foreach 和 pairs 遍历 table都是随机遍历；要求顺序遍历的地方应该使用 iparis
        btnInfo.position = cc.p(btnPosX[index] or (610 + (index - 1) * 175), 100)

        local tempBtn = ui.newButton(btnInfo)
        tempBtn:setVisible(false)
        self.node:addChild(tempBtn)
        table.insert(self.mUpButton, tempBtn)

        -- 缓存按钮对象，用于新手引导
        btnInfo.button = tempBtn
    end
end

--创建武将强化信息界面
function HeroUpdateScene:createUpdateInfor()
    local size = cc.size(637,510)
    self.mTempInforList = {}

    --标签列表
    local lableInforList = {
        {text = TR("等级:"), pos = cc.p(size.width * 0.15, size.height * 0.85), color = ColorList.ccWhite},
        {text = TR("攻击:"), pos = cc.p(size.width * 0.15, size.height * 0.75), color = ColorList.ccWhite},
        {text = TR("血量:"), pos = cc.p(size.width * 0.15, size.height * 0.65), color = ColorList.ccWhite},
        {text = TR("防御:"), pos = cc.p(size.width * 0.15, size.height * 0.55), color = ColorList.ccWhite},
    }

    for i, v in ipairs(lableInforList) do
        local inforLable = ui.newLabel({
            text        = v.text,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,

        })
        inforLable:setPosition(v.pos)
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setColor(v.color)
        self.HeroInforBgSprite:addChild(inforLable)
    end

    for i = 1, 4 do
        --创建剪头
        local arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(size.width * 0.52, size.height * (0.85 - (i - 1)* 0.1 )))
        arrawSprite:setScale(0.6)
        self.HeroInforBgSprite:addChild(arrawSprite)

        arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(size.width * 0.56, size.height * (0.85 - (i - 1)* 0.1 )))
        arrawSprite:setScale(0.6)
        self.HeroInforBgSprite:addChild(arrawSprite)
    end

    --属性信息
    local tempInfor = {
        {text = "", pos = cc.p(size.width * 0.27, size.height * 0.85), color = cc.c3b(0xF5, 0xC5, 0x35)},
        {text = "", pos = cc.p(size.width * 0.27, size.height * 0.75), color = cc.c3b(0xF5, 0xC5, 0x35)},
        {text = "", pos = cc.p(size.width * 0.27, size.height * 0.65), color = cc.c3b(0xF5, 0xC5, 0x35)},
        {text = "", pos = cc.p(size.width * 0.27, size.height * 0.55), color = cc.c3b(0xF5, 0xC5, 0x35)},
        {text = "", pos = cc.p(size.width * 0.7, size.height * 0.85), color = ColorList.ccGreen},
        {text = "", pos = cc.p(size.width * 0.7, size.height * 0.75), color = ColorList.ccGreen},
        {text = "", pos = cc.p(size.width * 0.7, size.height * 0.65), color = ColorList.ccGreen},
        {text = "", pos = cc.p(size.width * 0.7, size.height * 0.55), color = ColorList.ccGreen},
    }
    for i, v in ipairs(tempInfor) do
        local inforLable = ui.newLabel({
            text        = v.text,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true ,
        })
        inforLable:setPosition(v.pos)
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setColor(v.color)
        self.HeroInforBgSprite:addChild(inforLable)

        table.insert(self.mTempInforList, inforLable)
    end

    self.mUpLvCostLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA ,
        size        = 24,
        needOutLine = true,
    })
    self.mUpLvCostLabel:setPosition(cc.p(size.width * 0.5, size.height * 0.4))
    self.HeroInforBgSprite:addChild(self.mUpLvCostLabel)
end

--强化以后刷新武将信息
function HeroUpdateScene:refreshUpdateHeroInfor(level1)
    local level = level1
    if not level then
        level =  self.mHero.Lv
    end

    --更改卡牌的等级
    if self.mCard and not tolua.isnull(self.mCard) then
        local cardInfor = self.mCard:getAttrControl()
        if cardInfor and cardInfor[CardShowAttr.eLevel] and cardInfor[CardShowAttr.eLevel].label then
            local color = cardInfor[CardShowAttr.eLevel].label:getColor()
            cardInfor[CardShowAttr.eLevel].label:setString(string.format("%d", level))
            cardInfor[CardShowAttr.eLevel].label:setColor(color)
        end
    end


    require("Hero.GetHeroAttribute")
    local currentHeroLvInfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, level, self.mHero.Step, self.mHero.DemonLv)
    local nextHeroLvInfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, level+1, self.mHero.Step, self.mHero.DemonLv)
    --标签列表
    local lableInforList = {
        text = string.format("%d", level),
        text = string.format("%d", currentHeroLvInfor.AP),
        text = string.format("%d", currentHeroLvInfor.HP),
        text = string.format("%d", currentHeroLvInfor.DEF),
        text = string.format("%d", level + 1),
    }
    local lableInforList = {}
    if level + 1 > ConfigFunc:getHeroMaxLv(self.mHero.HeroModelId) then
        lableInforList = {
            string.format("%d", level),
            string.format("%d", currentHeroLvInfor.AP),
            string.format("%d", currentHeroLvInfor.HP),
            string.format("%d", currentHeroLvInfor.DEF),
            string.format("%d", level + 1),
            "?",
            "?",
            "?",
        }
    else
        lableInforList = {
            string.format("%d", level),
            string.format("%d", currentHeroLvInfor.AP),
            string.format("%d", currentHeroLvInfor.HP),
            string.format("%d", currentHeroLvInfor.DEF),
            string.format("%d", level + 1),
            string.format("%d", nextHeroLvInfor.AP),
            string.format("%d", nextHeroLvInfor.HP),
            string.format("%d", nextHeroLvInfor.DEF),
        }
    end

    for i ,v in ipairs(self.mTempInforList) do
        if self.mEffectInfor and lableInforList[i] ~= "?" then
            v:numberChangeEffect(self.mEffectInfor[i], lableInforList[i])
        else
           v:setString(lableInforList[i])
        end
    end

    self.mEffectInfor = clone(lableInforList)

    if level + 1 > ConfigFunc:getHeroMaxLv(self.mHero.HeroModelId) then
        for i, v in pairs(self.mUpButton) do
            v:setVisible(false)
        end
        return
    else
        for i, v in pairs(self.mUpButton) do
            v:setVisible(true)
        end
    end

    local soulCharge = ConfigFunc:getHeroEXPTotal(self.mHero.HeroModelId, level + 1) - ConfigFunc:getHeroEXPTotal(self.mHero.HeroModelId, level)
    local goldCharge = soulCharge * HeroConfig.items[1].LVUpUseGoldR / 10000

    local tempStr = ColorList.white .. TR("消耗:") .. string.format("{%s}%s%d      {%s}%s%d", 
        getDaibiImage(ResourcetypeSub.eGold, 0),
        (GetResourceCount(ResourcetypeSub.eGold, 0) >= soulCharge and ColorList.green or ColorList.red), 
        soulCharge,
        getDaibiImage(ResourcetypeSub.eHeroExp, 0),
        (GetResourceCount(ResourcetypeSub.eHeroExp, 0) >= goldCharge and ColorList.green or ColorList.red), 
        goldCharge)

    self.mUpLvCostLabel:setString(tempStr)

    -- 当前拥有的金币和将魂
    self.bgLayer:refreshPlayerAttrs()
end

--武将转生
function HeroUpdateScene:createRebirth()
    self.node:removeAllChildren()

    local rebirthLayer = require("Hero.Rebirth.RebirthLayer").new(self.mHero, function ( ... )
        self.bgLayer:refreshPlayerAttrs()
    end)
    self.node:addChild(rebirthLayer)
end

-- 学员妖化
function HeroUpdateScene:createDemon()
    self.node:removeAllChildren()

    local tempDemonLayer = require("Hero.DemonLayer").new(self.mHero, function ( ... )
        self.bgLayer:refreshPlayerAttrs()
    end)
    self.node:addChild(tempDemonLayer)
end

--武将突破界面
--[[
--参数
  step：当前学员的突破等级

-- ]]
function HeroUpdateScene:createHeroBreakthrough(step)
    self.node:removeAllChildren()

    --创建文字提示语
    local breakTishi = ui.newLabel({
        text     = TR("{000000}橙色人物突破{6c0101}+4{000000}需要同名卡"),
        size     = 24,
        fontName = _FONT_DEFAULT,
    })
    breakTishi:setAnchorPoint(cc.p(0, 0.5))
    breakTishi:setPosition(cc.p(680, 550))
    self.node:addChild(breakTishi)

    --    武将突破前信息
    self.mBreakthroughNode1 = self:createBreakthroughHeroInfor(step, false)
    self.mBreakthroughNode1:setPosition(cc.p(200, 230))
    self.node:addChild( self.mBreakthroughNode1)

    --材料底图
    local materialBgSprite = cc.Sprite:create("rw_2.png")
    materialBgSprite:setPosition(cc.p(950, 265))
    self.node:addChild(materialBgSprite)
    --材料底图大小
    local size = materialBgSprite:getContentSize()
    --    材料
    local curStepAttr = ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step)
    local materialList = splitStrBySep(curStepAttr and curStepAttr.stepUpUse or "", "||")
    -- 排除金币的材料列表
    local materialList2  = {}

    --是否满足突破条件  {0：满足条件 1:金币不足 2:材料不足 3:道具不足 }
    self.mCanBreak = 0

    for i,v in pairs(materialList) do
        local material = splitStrBySep(v, ",")
        if tonumber(material[1]) == ResourcetypeSub.eGold then
            --消耗
            local xiaohao = ui.newLabel({
                text = TR("消耗:"),
                size = 26,
                outlineColor = nil,
                outlineSize = 0,
            })
            xiaohao:setPosition(cc.p(size.width * 0.23, size.height * 0.1))
            xiaohao:setAnchorPoint(cc.p(0, 0.5))
            xiaohao:setColor(ColorList.ccBlack)
            materialBgSprite:addChild(xiaohao)
            --金币
            local gold = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGold, false))
            gold:setAnchorPoint(cc.p(0,0.5))
            gold:setPosition(cc.p(size.width * 0.43, size.height * 0.1))
            materialBgSprite:addChild(gold)
            --金币数值
            local goldLable = ui.newLabel({
                text        = tostring(material[3]),
                size        = 26,
                needOutLine = true,
                font        = _FONT_PANGWA,
            })
            goldLable:setPosition(cc.p(size.width * 0.57, size.height * 0.1))
            goldLable:setAnchorPoint(cc.p(0, 0.5))
            materialBgSprite:addChild(goldLable)

            if tonumber(material[3]) > NetworkResData:getPlayerInfo().Gold then
                goldLable:setColor(cc.c3b(255,0,0))
                self.mCanBreak = 1
            else
                goldLable:setColor(ColorList.ccGreen)
            end
        else
            table.insert(materialList2, material)
        end
    end

   --材料实体ID列表（装备，宝物，武将）
    self.mMaterialHeroEntity = {}
    self.mMaterialEquipmentEntity = {}
    self.mMaterialTreasureEntity = {}

    for i = 1, 4 do
        local posXStart = 90
        local posYstart = 410
        if materialList2[i] then
            local material =  materialList2[i]
            local touchFunction = nil
            if tonumber(material[1]) == ResourcetypeSub.eBook or tonumber(material[1]) == ResourcetypeSub.eHorse then
                touchFunction = function()
                    local call = function()
                        local hero = self.mHero

                        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab)
                        if not isOpen then
                            ui.showFlashView({parent = self, text = retInfo.openMessage,})
                            return
                        end

                        local returnCallback = self.returnCallback
                        if tonumber(material[1]) == ResourcetypeSub.eBook then
                            game.replaceScene(require("Grab.GrabTreasureScene").new({ 
                                selectType      = 2, 
                                treasureId      = tonumber(material[2]), 
                                onCloseCallback = function()
                                    game.replaceScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eBreakthrough, hero, returnCallback))
                                end
                            }))
                        else
                            game.replaceScene(require("Grab.GrabTreasureScene").new({ 
                                selectType      = 1, 
                                treasureId      = tonumber(material[2]), 
                                onCloseCallback = function()
                                    game.replaceScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eBreakthrough, hero, returnCallback))
                                end
                            }))
                        end

                    end
                    local equipmentInfoLayer = require("Equipment.EquipmentInfoLayer").new({resourceTypeSub = tonumber(material[1]), modelId = tonumber(material[2]), callback = call})
                    cc.Director:getInstance():getRunningScene():addChild(equipmentInfoLayer)
                end
            elseif tonumber(material[1]) == ResourcetypeSub.eFunctionProps then
                local count = NetworkResData:getGoodsCountByModelId(tonumber(material[2]))

                if count < tonumber(material[3]) then
                    touchFunction = function()
                        self:showSwitch(material)
                    end
                end
            end
            local goodsCard, card = createCardNode({resourceTypeSub = material[1], modelId = material[2], num = material[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eBorder}, isTouch = true, callFunc = touchFunction})
            goodsCard:setPosition(cc.p(posXStart + ( 1 - i % 2) * 130 * 1.1, posYstart - math.modf( i/3 ) * 110))
            materialBgSprite:addChild(goodsCard)

            --获取满足的个数
            local count = 0
            local needCount = tonumber(material[3]) or 0
            local targetModelId = tonumber(material[2])
            if tonumber(material[1]) == ResourcetypeSub.eHero then
                -- O(K) lookup by HeroModelId via assist cache instead of scanning entire hero bag (Universal Stack aware)
                local modelPool = (NetworkResData.mHeroAssistCache and NetworkResData.mHeroAssistCache.modelList and NetworkResData.mHeroAssistCache.modelList[targetModelId])
                    or NetworkResData:getHeroList(false)
                local heroIds = {}

                for j = 1, #modelPool do
                    local hItem = modelPool[j]
                    if hItem and (not self.mHero or hItem.Id ~= self.mHero.Id)
                        and hItem.HeroModelId == targetModelId
                        and not NetworkResData:heroInFormation(hItem.Id)
                        and checkHeroIsClean(hItem) then
                        local stackNum = math.max(1, tonumber(hItem.Num) or 1)
                        count = count + stackNum
                        if self.mCanBreak == 0 then
                            for _ = 1, math.min(needCount - #heroIds, stackNum) do
                                heroIds[#heroIds + 1] = hItem.Id
                            end
                        end
                    end
                end

                if count < needCount and self.mCanBreak == 0 then
                    self.mCanBreak = 2
                end

                if self.mCanBreak == 0 then
                    for _, id in ipairs(heroIds) do
                        self.mMaterialHeroEntity[#self.mMaterialHeroEntity + 1] = id
                    end
                end

            elseif tonumber(material[1]) == ResourcetypeSub.eWeapon or tonumber(material[1]) == ResourcetypeSub.eHelmet or tonumber(material[1]) == ResourcetypeSub.eClothes or tonumber(material[1]) == ResourcetypeSub.eNecklace then
                --满足的装备列表 (needClone=false to avoid deep-cloning 2000+ equips; Universal Stack aware)
                local equipIds = {}
                local unbattleEquipmentList = NetworkResData:getUnequipList(false, false)

                for _, v in pairs(unbattleEquipmentList) do
                    if v.EquipModelId == targetModelId and (v.Lv or 0) == 0 and (v.ExtraCountthen or 0) == 0 then
                        local stackNum = math.max(1, tonumber(v.Num) or 1)
                        count = count + stackNum
                        if self.mCanBreak == 0 then
                            for _ = 1, math.min(needCount - #equipIds, stackNum) do
                                equipIds[#equipIds + 1] = v.Id
                            end
                        end
                    end
                end

                if count < needCount and self.mCanBreak == 0 then
                    self.mCanBreak = 2
                end
                if self.mCanBreak == 0 then
                    for _, id in ipairs(equipIds) do
                        self.mMaterialEquipmentEntity[#self.mMaterialEquipmentEntity + 1] = id
                    end
                end

            elseif tonumber(material[1]) == ResourcetypeSub.eBook or tonumber(material[1]) == ResourcetypeSub.eHorse then
                --未上阵的宝物列表 (needClone=false; Universal Stack aware)
                local unBattleTreasureList = NetworkResData:getUnequipTreasureList(false, false)
                local treasureIds = {}
                for _, v in pairs(unBattleTreasureList) do
                    if (v.Step or 0) == 0 and (v.Lv or 0) == 0 and v.TreasureModelId == targetModelId then
                        local stackNum = math.max(1, tonumber(v.Num) or 1)
                        count = count + stackNum
                        if self.mCanBreak == 0 then
                            for _ = 1, math.min(needCount - #treasureIds, stackNum) do
                                treasureIds[#treasureIds + 1] = v.Id
                            end
                        end
                    end
                end
                if count < needCount and self.mCanBreak == 0 then
                    self.mCanBreak = 2
                end

                if self.mCanBreak == 0 then
                    for _, id in ipairs(treasureIds) do
                        self.mMaterialTreasureEntity[#self.mMaterialTreasureEntity + 1] = id
                    end
                end
            else
                count = NetworkResData:getGoodsCountByModelId(targetModelId)

                if count < needCount and self.mCanBreak == 0 then
                    self.mCanBreak = 2
                end
            end

            card[CardShowAttr.eNum].label:setString(string.format("%.0f/%.0f", count, needCount))

            if count < needCount then
                card[CardShowAttr.eNum].label:setColor(cc.c3b(255, 0, 0))
            end
        else
            local tempCard = require("Common.CardNode").new({isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode)
                    end})
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            tempCard:setPosition(cc.p(posXStart + ( 1 - i % 2) * 130 * 1.1, posYstart - math.modf( i/3 ) * 110 * 1))
            materialBgSprite:addChild(tempCard)
        end
    end

    require("Config.HeroTalRelation")
    if HeroTalRelation.items[self.mHero.HeroModelId] and HeroTalRelation.items[self.mHero.HeroModelId][step + 1] then
        --开启天赋
        local talTable = HeroTalRelation.items[self.mHero.HeroModelId][step + 1]
        require("Config.TalModel")
        local inbornLable = ui.newLabel({
            text        = talTable.TALName,
            size        = 26,
            font        = _FONT_TITLE,
            needOutLine = true
        })
        inbornLable:setPosition(cc.p(100, 210))
        inbornLable:setColor(ColorList.ccWhite)
        materialBgSprite:addChild(inbornLable)

        --需要等级
        local heroStepItem = ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step)
        local needLvLable = ui.newLabel({
            text        = TR("(需要")..heroStepItem.needLV..TR("级)"),
            size        = 24,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        needLvLable:setPosition(cc.p(230, 210))

        if self.mHero.Lv < heroStepItem.needLV then
            needLvLable:setColor(cc.c3b(255,0,0))
        else
            needLvLable:setColor(ColorList.ccGreen)
        end
        materialBgSprite:addChild(needLvLable)
    end

    --开始突破按钮
    self.mBreakThroughBtn = nil
    self.mBreakThroughBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("开始突破"),
        clickAction = function()
            --进阶等级限制的判断
            if not ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step + 1) then
                ui.showFlashView({parent = self, text = TR("人物突破达到上限！")})
                self:executeGuide()
                return
            end

            local curStepAttr = ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step)
            local needLV = (curStepAttr and curStepAttr.needLV) or 0
            if self.mHero.Lv < needLV then
                ui.showFlashView({parent = self, text = string.format(TR("进阶到下一级需要等级%d"), needLV)})
                self:executeGuide()
                return
            end

            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
            if eventId == 1623 then -- 点击“开始突破”按钮
                self:nextStep(eventId, otherGuideId)
            else
                self:executeGuide()
            end
            --- 新手引导逻辑结束
            self:requestHeroStepUp(self.mHero.Id)
        end
    })
    self.mBreakThroughBtn:setPosition(cc.p(size.width * 0.27, size.height * 0.25))
    materialBgSprite:addChild(self.mBreakThroughBtn)

    -- Đột phá tối đa
    self.mBreakThroughMaxBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = "Đột Phá Tối Đa",
        fontSize    = 18,
        clickAction = function()
            if not ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step + 1) then
                ui.showFlashView({parent = self, text = TR("人物突破达到上限！")})
                return
            end
            local curStepAttr = ConfigFunc:getHeroStepAttr(self.mHero.HeroModelId, step)
            local needLV = (curStepAttr and curStepAttr.needLV) or 0
            if self.mHero.Lv < needLV then
                ui.showFlashView({parent = self, text = string.format(TR("进阶到下一级需要等级%d"), needLV)})
                return
            end
            self:requestHeroStepUpMax(self.mHero.Id)
        end
    })
    self.mBreakThroughMaxBtn:setPosition(cc.p(size.width * 0.73, size.height * 0.25))
    materialBgSprite:addChild(self.mBreakThroughMaxBtn)

    -- 当前拥有的金币和将魂
    self.bgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eHeroExp, ResourcetypeSub.eGold})
end

--创建武将突破卡牌节点
--[[
--参数
   heroStep:突破等级
-- ]]
function HeroUpdateScene:createBreakthroughHeroInfor(heroStep)
    local node = cc.Node:create()
    --获取武将的突破信息
    require("Hero.GetHeroAttribute")
    local stepedHero = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, heroStep, self.mHero.DemonLv)
    local stepedHero2 = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, heroStep + 1, self.mHero.DemonLv)

    if (heroStep + 1) > ConfigFunc:getHeroStepMax(self.mHero.HeroModelId) then
        stepedHero2.FSP = "?"
        stepedHero2.AP = "?"
        stepedHero2.DEF = "?"
        stepedHero2.HP = "?"
    end

    local heroTable = HeroModel.items[self.mHero.HeroModelId]

    local cardNode = require("Common.CardNode").new({
        isBigCard      = true,
        isTouchEnabled = false,
    })
    local card = cardNode:setCardData({
        isBigCard       = true,    -- 是否是大卡显示
        resourceTypeSub = ResourcetypeSub.eHero , -- 资源类型
        modelId         = self.mHero.HeroModelId,  -- 模型Id
        cardShowAttrs   = {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, 
            CardShowAttr.eHeroRace, CardShowAttr.eStar,CardShowAttr.eRebirth, CardShowAttr.eDemon}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
        instanceData    = self.mHero, -- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
        fashionModelId  = NetworkResData:getPlayerInfo().FashionModelId
    })
    node:addChild(cardNode)
    cardNode:setPosition(cc.p(0, 30))
    card[CardShowAttr.eStep].label:setString(string.format("+%d", heroStep))

    --创建4横条
    for i = 1, 4 do
        local line = cc.Sprite:create("rw_12.png")
        line:setScaleX(0.45)
        node:addChild(line)
        line:setPosition(cc.p(285, 160 - (i - 1)* 65))

        local line2 = cc.Sprite:create("rw_12.png")
        line2:setScaleX(0.3)
        node:addChild(line2)
        line2:setPosition(cc.p(500, 160 - (i - 1)* 65))
    end

    --创建5个箭头
    for i = 1, 5 do
        for j = 1,2 do
            local jiantou = cc.Sprite:create("c_29.png")
            jiantou:setPosition(cc.p(400 + (j-1) * 18, 225 - (i - 1)* 65))
            jiantou:setScale(0.6)
            node:addChild(jiantou)
        end
    end

    local attrList = {
        {
            value     = stepedHero.FSP,
            name      = TR("先"),
            imageName = "c_21.png",
        },
        {
            value     = stepedHero.AP,
            name      = TR("攻"),
            imageName = "c_22.png",
        },
        {
            value     = stepedHero.DEF,
            name      = TR("防"),
            imageName = "c_23.png",
        },
        {
            value     = stepedHero.HP,
            name      = TR("血"),
            imageName = "c_24.png",
        }
    }
    for index, item in pairs(attrList) do
        local posX = 200
        local posY = 160 - (index - 1)* 65

        -- 创建属性的标识和名字
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = item.imageName,     -- 背景图片的文件名
            labelStr    = item.name,          -- 需要显示的字符串
            fontSize    = 22,                 -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_TITLE,        -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 80,                 --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = ColorList.ccWhite,  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT, --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 1.03,               --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true,               -- 描边的颜色，可选设置
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(posX, posY))
        node:addChild(tempSprite)

        -- 值
        tempLabel = ui.newLabel({
            text        = item.value,
            font        = _FONT_PANGWA,
            size        = 24,
            color       = cc.c3b(0xF5, 0xC5, 0x35) or cc.c3b(0x06, 0xff, 0x00),
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(posX + 108, posY))
        node:addChild(tempLabel)
    end

    local valueList = {
        string.format(TR("突破+%d"), heroStep),
        string.format(TR("突破+%d"), heroStep+1),
        tostring(stepedHero2.FSP),
        tostring(stepedHero2.AP),
        tostring(stepedHero2.DEF),
        tostring(stepedHero2.HP),
    }
    for i ,v in pairs(valueList) do
        local posX = 450
        local posY = 225 - (i - 2) * 65

        local tempLabel = ui.newLabel({
            text        = v,
            size        = (i <= 2 and 25 or 27),
            color       = (i <= 2 and GetColorByQuality(heroTable.quality, 1, true) or cc.c3b(0x06, 0xff, 0x00)),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(tempLabel)

        if i == 1 then
            tempLabel:setPosition(cc.p(240, 225))
        elseif i == 2 then
            tempLabel:setPosition(cc.p(455, 225))
        else
            tempLabel:setPosition(cc.p(posX, posY))
        end
    end

    --创建解锁天赋
    local tianfu = cc.Sprite:create("rw_11.png")
    tianfu:setAnchorPoint(cc.p(0, 1))
    tianfu:setScale(0.9)
    tianfu:setPosition(cc.p(185, -75))
    node:addChild(tianfu)

    if HeroTalRelation.items[self.mHero.HeroModelId] and HeroTalRelation.items[self.mHero.HeroModelId][heroStep + 1] then
        --开启天赋
        local talTable = HeroTalRelation.items[self.mHero.HeroModelId][heroStep + 1]
        require("Config.TalModel")
        local talName = TalModel.items[talTable.TALModelID].intro
        local inborn = ui.newLabel({
            text        = talName,
            size        = 21,
            needOutLine = true,
            font        = _FONT_PANGWA,
            align       = ui.TEXT_ALIGN_LEFT,
            valign      = ui.TEXT_VALIGN_TOP,
            dimensions = cc.size(395, 0)
        })
        inborn:setAnchorPoint(cc.p(0, 1))
        inborn:setPosition(cc.p(190, -118))
        node:addChild(inborn)
    end
    return node
end

function HeroUpdateScene:HeroUpdateButoonClicked(selecState)
    local playerInfo = NetworkResData:getPlayerInfo()
    local playerLv = playerInfo and tonumber(playerInfo.Lv) or 0
    local curHeroLv = tonumber(self.mHero and self.mHero.Lv) or 1
    local heroMaxLv = tonumber(ConfigFunc:getHeroMaxLv(self.mHero.HeroModelId)) or 999999
    if curHeroLv >= heroMaxLv then
        ui.showFlashView({parent = self, text = "Đã đạt cấp tối đa!"})
        return
    end
    if playerLv > 0 and curHeroLv >= playerLv then
        ui.showFlashView({parent = self, text = "Đã đạt cấp tối đa theo cấp nhân vật!"})
        return
    end

    --判断资源是否足够
    local soulCharge = ConfigFunc:getHeroEXPTotal(self.mHero.HeroModelId, self.mHero.Lv + 1) - ConfigFunc:getHeroEXPTotal(self.mHero.HeroModelId, self.mHero.Lv)
    local goldCharge = soulCharge * HeroConfig.items[1].LVUpUseGoldR / 10000

    if soulCharge > NetworkResData:getPlayerAttr(ResourcetypeSub.eHeroExp) then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDisassemble)
        if not isOpen then
            -- 转化功能未开启
            ui.showFlashView({parent = self, text = TR("魂晶不足！")})
        else
            -- 转化功能已开启
            local Ctrl = require("Common.Ctrl")
            local bgSize = Ctrl.getImageSize("c_43.png")
            local messageBox = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("魂晶不足"),
                content         = TR("{000000}魂晶不足,无法升级。转化不需要的人物可以获得魂晶,立刻前往{8A0604}转化{000000}吗?"),
                closeBtnPos     = cc.p(bgSize.width - 50, bgSize.height - 80),
                middleBtnTitle  = TR("前往"),
                middleBtnCallback = function(target)
                    ShowSubModule{
                        subModuleId = ModuleSub.eDisassemble,
                        callBack = function()
                            -- 刷新金币和魂晶
                            self.bgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eHeroExp, ResourcetypeSub.eGold})
                        end
                    }
                    target:removeFromParent(true)
                end,
            })
            self:addChild(messageBox)
        end
        return
    end
    if goldCharge > NetworkResData:getPlayerAttr(ResourcetypeSub.eGold) then
        showGoldNotEnough()
        return
    end

    if selecState == HeroupdateSelect.eMax then
        self:requestHeroLvUpMax(self.mHero.Id)
        return
    end

    local count = 1
    if selecState == HeroupdateSelect.eOne then
        count = 1
    elseif selecState == HeroupdateSelect.eTen then
        count = 10
    end
    if playerLv > 0 then
        local remain = math.max(0, math.min(heroMaxLv, playerLv) - curHeroLv)
        if remain <= 0 then
            ui.showFlashView({parent = self, text = "Đã đạt cấp tối đa theo cấp nhân vật!"})
            return
        end
        if count > remain then
            count = remain
        end
    end
    self:requestHeroLvUp(self.mHero.Id, count)

end

function HeroUpdateScene:createWarfare( ... )
    if not self.mHero or not self.mHeroTable then
        return
    end
    -- 当前角色的影子信息,方便访问
    local wfInfo = {
        ModelId = self.mHeroTable.warfareID,
        WfDes = self.mHeroTable.warfareDes,
        Lv = self.mHero.WarfareLv or 0,
        ColorLv = self.mHero.WarfareColorLv or 0,
    }
    -- 影子配置信息
    local wfModel = wfInfo.ModelId and WarfareModel.items[wfInfo.ModelId]
    local wfLvRelation = wfInfo.ModelId and WarfareLvRelation.items[wfInfo.ModelId]
    if not wfModel or not wfLvRelation then
        self.node:removeAllChildren()
        return
    end

    self.node:removeAllChildren()

    local leftLayer = ccui.Layout:create()
    leftLayer:setContentSize(cc.size(530, 510))
    leftLayer:setPosition(cc.p(20,15))
    self.node:addChild(leftLayer,5)

    local bgSprite = ui.newSprite("jj_17.png")
    bgSprite:setPosition(cc.p(285,270))
    self.node:addChild(bgSprite)

    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(480,7))
    lineSprite:setPosition(cc.p(550,255))
    lineSprite:setRotation(90)
    self.node:addChild(lineSprite,5)

    local rightLayer = ccui.Layout:create()
    rightLayer:setContentSize(cc.size(560,510))
    rightLayer:setPosition(555,15)
    self.node:addChild(rightLayer)

    local function createLeftUI( ... )
        -- 移除所有节点
        leftLayer:removeAllChildren()

        local skeletonSprite = figure.createFigure({
            figureName = self.mHeroTable.largePic,
            parent = leftLayer,
            position = cc.p(265, 120),
            scale = 0.8,
            static = true,   
            shadow = false
        })
        --skeletonSprite:setGLProgram(createOrGetShader());

        local _,color = colorLV2Text(wfInfo.ColorLv >= 1 and wfInfo.ColorLv or 1)
        local wfNameLabel = ui.newLabel({
            text = string.format("%d {%s}%s",wfInfo.Lv,color,wfModel.name),
            size = 24,
            color = ColorList.ccWhite,
            needOutLine = true,
        })
        wfNameLabel:setAnchorPoint(cc.p(0,0.5))
        wfNameLabel:setPosition(cc.p(10,470))
        leftLayer:addChild(wfNameLabel)

        for i = 1,wfInfo.ColorLv - 1 do
            local starSprite = ui.newSprite("c_30.png")
            starSprite:setPosition(cc.p(20 + (i - 1) * 27,440))
            starSprite:setScale(0.7)
            leftLayer:addChild(starSprite)
        end

        local comBatWfSpiritNum = wfInfo.ColorLv - 1
        local wfSpiritInfo = table.foreach(NetworkResData:getFormationInfo().SlotInfos or {},function ( k,v )
            if self.mHero.Id == v.HeroId then
                return v.Warfarespirit
            end
        end) or {}

        -- 获取可以镶嵌的战灵的list
        local function getSpiritSelectList( repalceID )
            local wfSpiritModel = WarfarespiritModel.items

            local typeIDList = {}
            for k,v in pairs(wfSpiritInfo) do
                if not repalceID or (repalceID and repalceID ~= v.Id) then
                    if IdIsValid(v.Id) then
                        local mid = tonumber(v.ModelId or v.WarfarespiritModelId)
                        local spCfg = mid and wfSpiritModel[mid]
                        if spCfg then
                            table.insert(typeIDList, spCfg.typeID)
                        end
                    end
                end
            end

            local ret = {}
            for k,v in pairs(NetworkResData:getWarfarespiritInfo()) do
                local mid = tonumber(v.ModelId or v.WarfarespiritModelId)
                local spCfg = mid and wfSpiritModel[mid]
                local cannotInsert = not spCfg or spCfg.typeID == 16 or table.foreach(typeIDList,function ( i,o )
                    if o == spCfg.typeID then
                        return true
                    end
                end)

                if not cannotInsert then
                    table.insert(ret,v)
                end
            end

            table.sort(ret,function ( left,right )
                local leftSlot = NetworkResData:getWarfarespiritSlot(left.Id)
                local rigthSlot = NetworkResData:getWarfarespiritSlot(right.Id)

                local leftMid = tonumber(left.ModelId or left.WarfarespiritModelId)
                local rightMid = tonumber(right.ModelId or right.WarfarespiritModelId)
                local leftConfig = (leftMid and wfSpiritModel[leftMid]) or {colorLV = 0}
                local rightConfig = (rightMid and wfSpiritModel[rightMid]) or {colorLV = 0}
                if leftSlot or rigthSlot then
                    if leftSlot and rigthSlot then
                        return leftSlot < rigthSlot
                    else
                        return leftSlot and true or false
                    end
                elseif (leftConfig.colorLV or 0) ~= (rightConfig.colorLV or 0) then
                    return (leftConfig.colorLV or 0) > (rightConfig.colorLV or 0)
                else
                    return (left.Lv or 0) > (right.Lv or 0)
                end
            end)

            return ret
        end

        -- 上下阵
        local function requestWfSpiritComBatOrUnBat( MethodName,data,callBack )
            LoadingWait:begin(self)
            HttpRequest("WarfarespiritSlot", MethodName,data,function(retVal)
                LoadingWait:ends()
                if retVal and retVal.Status == 0 then
                    if callBack then
                        callBack(retVal)
                    end
                end
            end)
        end

        local warFareStonePos = {
            [1] = cc.p(268,435),
            [2] = cc.p(422,334),
            [3] = cc.p(422,197),
            [4] = cc.p(268,85),
            [5] = cc.p(109,197),
            [6] = cc.p(109,334),
        }

        for k,v in pairs(warFareStonePos) do
            local tempData = wfSpiritInfo and wfSpiritInfo[k]

            local borderSprite = ui.newSprite("c_1.png")
            borderSprite:setPosition(v)
            leftLayer:addChild(borderSprite)

            local bgSize = borderSprite:getContentSize()

            if not wfSpiritInfo or k > comBatWfSpiritNum or not tempData then
                --没有上阵不能镶嵌,没有开钱当前镶嵌槽
                local lockSprite = ui.newButton({
                    normalImage = "c_99.png",
                    clickAction = function ( ... )
                        ui.showFlashView({text = TR("你需要让结界进阶,才能镶嵌更多的灵珠"),parent = self})
                    end
                })
                lockSprite:setPosition(cc.p(bgSize.width / 2,bgSize.height / 2))
                borderSprite:addChild(lockSprite)
            else
                if IdIsValid(tempData.Id) then
                    local wfSpiritCardNode = createCardNode({
                        resourceTypeSub = ResourcetypeSub.eWarfareSpirit,
                        modelId = tempData.ModelId,
                        num = 0,
                        cardShowAttrs = {},
                        isTouch = true,
                        callFunc = function ( ... )
                            local replaceCallback = function ( ... )
                                local layer = require("Warfare.WarfareSpiritSelectLayer").new({
                                    curId = tempData.Id,
                                    spiritList = getSpiritSelectList(tempData.Id),
                                    callback = function ( Id,isReplace )
                                        local methodName = isReplace and "SpiritSlotCombat" or "SpiritSlotUnCombat"
                                        requestWfSpiritComBatOrUnBat(methodName,{self.mHero.Id,k,Id},function ( ... )
                                            self:setUnBatWfSpiritList()
                                            leftLayer.createFunc()
                                        end)
                                    end
                                })
                                self:addChild(layer)
                            end

                            
                            local layer = require("Warfare.WarfareSpiritInfoLayer").new({
                                data = tempData,
                                replaceCallback = replaceCallback,
                                upLvCallback = function ( ... )
                                    self:setUnBatWfSpiritList()
                                    leftLayer.createFunc()
                                end,
                            })
                            self:addChild(layer)
                        end
                    })
                    wfSpiritCardNode:setPosition(cc.p(bgSize.width / 2,bgSize.height / 2))
                    borderSprite:addChild(wfSpiritCardNode)

                    local tempSprite, tempLabel = ui.createLabelWithBg({
                        bgFilename = "c_49.png",
                        labelStr = string.format("%d",tempData.Lv),
                        fontSize = 20,
                        color = ColorList.ccWhite,
                        alignType = ui.TEXT_ALIGN_CENTER,
                    })
                    tempSprite:setAnchorPoint(cc.p(0.5, 0))
                    tempSprite:setPosition(cc.p(wfSpiritCardNode:getContentSize().width / 2, 0))
                    wfSpiritCardNode:addChild(tempSprite)

                    if self:isInsertOrReplaceWfSpirit(k) then
                        local reddotSprite = ui.createBubble()
                        reddotSprite:setPosition(cc.p(wfSpiritCardNode:getContentSize().width - 20,wfSpiritCardNode:getContentSize().height - 20))
                        reddotSprite:setScale(0.8)
                        wfSpiritCardNode:addChild(reddotSprite)
                    end
                else
                    local comBatSpiritBtn = ui.newButton({
                        normalImage = "c_58.png",
                        clickAction = function ( ... )
                            local layer = require("Warfare.WarfareSpiritSelectLayer").new({
                                spiritList = getSpiritSelectList(),
                                callback = function ( Id )
                                    requestWfSpiritComBatOrUnBat("SpiritSlotCombat",{self.mHero.Id,k,Id},function ( ... )
                                        self:setUnBatWfSpiritList()
                                        leftLayer.createFunc()
                                    end)
                                end
                            })
                            self:addChild(layer)
                        end
                    })
                    comBatSpiritBtn:setPosition(cc.p(bgSize.width / 2,bgSize.height / 2))
                    borderSprite:addChild(comBatSpiritBtn)

                    if self:isInsertOrReplaceWfSpirit(k) then
                        local reddotSprite = ui.createBubble()
                        reddotSprite:setPosition(cc.p(42,42))
                        reddotSprite:setScale(0.8)
                        comBatSpiritBtn:addChild(reddotSprite)
                    end
                end
            end
        end

        local autoEquipSpiritBtn = ui.newButton({
            normalImage = "c_8.png",
            text = "Tự Động T.Bị",
            fontSize = 18,
            clickAction = function ()
                if comBatWfSpiritNum <= 0 then
                    ui.showFlashView({text = "Cần tiến cấp Kết Giới (Phẩm >= 2) mới mở ô Linh Châu!", parent = self})
                    return
                end
                requestWfSpiritComBatOrUnBat("OneKeyCombat", {self.mHero.Id}, function(retVal)
                    self:setUnBatWfSpiritList()
                    leftLayer.createFunc()
                    if self.bgLayer and self.bgLayer.refreshPlayerAttrs then
                        self.bgLayer:refreshPlayerAttrs()
                    end
                    local eqCnt = tonumber(retVal and retVal.Value and retVal.Value.EquippedCount) or 0
                    ui.showFlashView({
                        text = string.format("Đã tự động trang bị %d Linh Châu Kết Giới!", eqCnt),
                        parent = self,
                    })
                end)
            end
        })
        autoEquipSpiritBtn:setPosition(cc.p(110, 60))
        leftLayer:addChild(autoEquipSpiritBtn)

        local warfareSkillBtn = ui.newButton({
            normalImage = "c_7.png",
            text = TR("结界技能"),
            fontSize = 18,
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            clickAction = function ( ... )
                local layer = require("Warfare.WarfareInfoLayer").new({
                    heroModelId = self.mHero.HeroModelId,
                })
                self:addChild(layer)
            end
        })
        warfareSkillBtn:setPosition(cc.p(430, 60))
        leftLayer:addChild(warfareSkillBtn)
    end
    leftLayer.createFunc = createLeftUI
    createLeftUI()

    -- 创建标题描述
    local function createTitleDesc( titleStr,position,parent )
        local tempSprite = ui.newScale9Sprite("c_12.png")
        tempSprite:setContentSize(cc.size(400,40))
        tempSprite:setPosition(position)
        parent:addChild(tempSprite)

        local tempLabel = ui.newLabel({
            text = titleStr,
            color = cc.c3b(252,153,252),
            needOutLine = true,
            font = _FONT_PANGWA,
            size = 26,
        })
        tempLabel:setPosition(position)
        parent:addChild(tempLabel)
    end

    -- 显示一条属性提升的记录
    local function createOneUpRecord( name,attr,curVal,nextVal,position,parent )
        local function formatAttrValue( attr,value )
            local attrName = table.foreach(Fightattr,function ( k,v )
                if v == attr then
                    return k
                end
            end) or ""
                    
            if ConfigFunc:fightAttrIsPercent(attrName) then
                return string.format("%0.2f%%",value / 1000)
            else
                return tostring(value)
            end
        end

        local tempSprite = ui.newScale9Sprite("c_12.png")
        tempSprite:setContentSize(cc.size(225,38))
        tempSprite:setAnchorPoint(cc.p(0,0.5))
        tempSprite:setPosition(position)
        parent:addChild(tempSprite)

        local tempLabel = ui.newLabel({
            text = string.format("%s: %s",name,formatAttrValue(attr,curVal)),
            size = 24,
            color = ColorList.ccGold,
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(10 + position.x,position.y))
        parent:addChild(tempLabel)

        tempSprite = ui.newSprite("c_29.png")
        tempSprite:setScale(0.6)
        tempSprite:setPosition(cc.p(position.x + 240,position.y))
        parent:addChild(tempSprite)

        tempSprite = ui.newSprite("c_29.png")
        tempSprite:setScale(0.6)
        tempSprite:setPosition(cc.p(position.x + 260,position.y))
        parent:addChild(tempSprite)

        tempSprite = ui.newSprite("c_12.png")
        tempSprite:setAnchorPoint(cc.p(0,0.5))
        --tempSprite:setScale(0.8,1.0)
        tempSprite:setPosition(cc.p(position.x + 280,position.y))
        parent:addChild(tempSprite)

        tempLabel = ui.newLabel({
            text = formatAttrValue(attr,nextVal),
            size = 24,
            color = (curVal ~= nextVal and ColorList.ccGreen or ColorList.ccGold),
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(position.x + 295,position.y))
        parent:addChild(tempLabel)
    end

    local function createCostAndOpreateBtn( costStr,btnStr,callBack,parent,maxCallBack )
        local cost = AnalysisStrResList(costStr)
        for i,v in ipairs(cost) do
            if v.resourcetypeSub == ResourcetypeSub.eGold then
                local color = ColorList.white
                if v.count > NetworkResData:getPlayerInfo().Gold then
                    color = ColorList.red
                end

                local goldCost = ui.newLabel({
                    text = string.format(TR("消耗{%s}:%s%d"),getDaibiImage(v.resourcetypeSub),color,v.count),
                    size = 20,
                    color = ColorList.ccWhite,
                    font = _FONT_PANGWA,
                    needOutLine = true,
                })
                goldCost:setPosition(cc.p(maxCallBack and 390 or 400,100))
                parent:addChild(goldCost)

                table.remove(cost,i)
                break
            end
        end

        local costListView = ccui.ListView:create()
        costListView:setDirection(ccui.ScrollViewDir.horizontal)
        costListView:setBounceEnabled(true)
        costListView:setContentSize(cc.size(maxCallBack and 195 or 200,100))
        costListView:setPosition(cc.p(maxCallBack and 25 or 40, 10))
        costListView:setItemsMargin(5)
        parent:addChild(costListView)

        for i,v in ipairs(cost) do
            local propCost = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                cardShowAttrs = {CardShowAttr.eBorder},
                isTouch = true,
            })

            local havePropNum = NetworkResData:getGoodsCountByModelId(v.modelId)
            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename = "c_49.png",
                labelStr = string.format("%d/%d",havePropNum,v.count),
                fontSize = v.count and (v.count > 1000) and 18 or 20,
                color = v.count <= havePropNum and ColorList.ccWhite or ColorList.ccRed,
                alignType = ui.TEXT_ALIGN_CENTER,
            })
            tempSprite:setAnchorPoint(cc.p(0.5, 0))
            tempSprite:setPosition(cc.p(propCost:getContentSize().width / 2, 0))
            propCost:addChild(tempSprite)

            costListView:pushBackCustomItem(propCost)

            if v.resourcetypeSub == ResourcetypeSub.eWarfareArms then
                propCost:setClickCallback(function ( ... )
                    self:addChild(require("Warfare.WarfareArmsInfoLayer").new({modelId = v.modelId}))
                end)
            end
        end

        local opreateBtn = ui.newButton({
            normalImage = "c_8.png",
            text = btnStr,
            clickAction = function ( ... )
                if callBack then
                    callBack()
                end
            end
        })
        opreateBtn:setPosition(cc.p(maxCallBack and 310 or 400,40))
        parent:addChild(opreateBtn)

        local activat, level, step = CalcPrefData:slotWarfareStatus(self.mCurSlotId)
        if activat or level or step then
            local reddotSprite = ui.createBubble()
            reddotSprite:setPosition(cc.p(opreateBtn:getContentSize().width - 10,opreateBtn:getContentSize().height - 10))
            reddotSprite:setScale(0.8)
            opreateBtn:addChild(reddotSprite)
        end

        if maxCallBack then
            local maxBtn = ui.newButton({
                normalImage = "c_8.png",
                text = "C.Hóa Tối Đa",
                fontSize = 18,
                clickAction = function ( ... )
                    maxCallBack()
                end
            })
            maxBtn:setPosition(cc.p(470,40))
            parent:addChild(maxBtn)
        end
    end

    -- 网络请求
    local function requestWarfaceOpreate( MethodName,func )
        if not self.mHero or not self.mHero.Id then
            return
        end
        LoadingWait:begin(self)
        HttpRequest("Warfare", MethodName,{self.mHero.Id},function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                local newHero = retVal.Value and retVal.Value.Hero
                if type(newHero) == "table" and newHero.Id then
                    -- Giữ lại các trường phụ (Demon/Reborn) nếu server không gửi lại
                    for k, v in pairs(self.mHero or {}) do
                        if newHero[k] == nil then
                            newHero[k] = v
                        end
                    end
                    NetworkResData:modifyHeroItem(newHero)
                    self.mHero = newHero
                end
                wfInfo.ColorLv = (self.mHero and self.mHero.WarfareColorLv) or wfInfo.ColorLv or 0
                wfInfo.Lv = (self.mHero and self.mHero.WarfareLv) or wfInfo.Lv or 0
                if func then
                    local okRun, errRun = pcall(func, retVal)
                    if not okRun then
                        print("[HeroUpdateScene] Warfare refresh error:", errRun)
                    end
                end
            end
        end)
    end

    local function requestWarfareMax()
        requestWarfaceOpreate("LvUpMax", function(retVal)
            local stepsDone = tonumber(retVal and retVal.Value and retVal.Value.StepsDone) or 0
            if stepsDone <= 0 then
                local reason = retVal and retVal.Value and retVal.Value.Reason
                if reason == "max" then
                    ui.showFlashView({parent = self, text = TR("已达最高品级")})
                elseif type(reason) == "string" and reason ~= "" then
                    ui.showFlashView({parent = self, text = reason})
                else
                    ui.showFlashView({parent = self, text = TR("材料不足")})
                end
                return
            end
            leftLayer.createFunc()
            rightLayer.createFunc()
            createEffect()
            if self.bgLayer and self.bgLayer.refreshPlayerAttrs then
                self.bgLayer:refreshPlayerAttrs()
            end
            ui.showFlashView({
                parent = self,
                text = string.format("Cường hóa Kết Giới tối đa +%d bậc (Phẩm %d - Cấp %d)!", stepsDone, wfInfo.ColorLv or 0, wfInfo.Lv or 0)
            })
        end)
    end

    local function createEffect( ... )
        ui.newEffect({
            parent = leftLayer,
            effectName = "effect_ui_renwutupo",
            animation = "bao",
            scale = 0.6,
            position = cc.p(leftLayer:getContentSize().width / 2, 120),
            loop = false,
            endRelease = true,
            startListener = function()
            end,
            completeListener = function()
            end,
        })
    end

    -- 激活
    local function createActive( ... )
        createTitleDesc(TR("结界激活"),cc.p(280,460),rightLayer)

        local function createSkillInfo(skillIntro,position)
            -- 显示技能图标和名称
            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename = "c_97.png",   
                labelStr = TR("普攻"),     
                fontSize = 24,     
                fontName = _FONT_DEFAULT,     
                labelWidth = 150,   
                color = cc.c3b(0x11, 0x11, 0x11),       
                alignType = ui.TEXT_ALIGN_LEFT,
                offsetRate = 1.1, 
            })
            tempSprite:setPosition(cc.p(60,position.y))
            tempSprite:setAnchorPoint(cc.p(0, 1))
            rightLayer:addChild(tempSprite)
            position.y = position.y - 50

            tempLabel = ui.newLabel({
                text = skillIntro,
                size = 22,
                color = cc.c3b(0x11, 0x11, 0x11),
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                dimensions = cc.size(420,0),
            })
            tempLabel:setPosition(cc.p(position.x,position.y))
            tempLabel:setAnchorPoint(cc.p(0.5, 1))
            rightLayer:addChild(tempLabel)

            return tempLabel:getContentSize().height + 50
        end

        -- 是否主角
        local posY = 430
        if self.mHero.Id == NetworkResData:getMainSlotInfo().HeroId then
            local tempLabel = ui.newLabel({
                text = TR("激活后你的普攻获得攻击特效:"),
                color = ColorList.ccGreen,
                size = 24,
            })
            tempLabel:setAnchorPoint(cc.p(0,1))
            tempLabel:setPosition(cc.p(70,430))
            rightLayer:addChild(tempLabel)
            posY = posY - tempLabel:getContentSize().height - 10
        else
            local height = createSkillInfo(AttackModel.items[self.mHeroTable.NAID].intro,cc.p(280,posY))
            posY = posY - height - 10

            local tempSprite = ui.newSprite("c_29.png")
            tempSprite:setPosition(cc.p(280,posY - tempSprite:getContentSize().width / 2))
            tempSprite:setRotation(90)
            tempSprite:setScale(0.7)
            rightLayer:addChild(tempSprite)
            posY = posY - tempSprite:getContentSize().width 
        end
        createSkillInfo(wfInfo.WfDes,cc.p(280,posY))

        createCostAndOpreateBtn(wfLvRelation[wfModel.colorLV][0].LVUpUse,TR("激活"),function ( ... )
            requestWarfaceOpreate("OpenWarfare",function ( ... )
                leftLayer.createFunc()
                rightLayer.createFunc()
                createEffect()
            end)
        end,rightLayer,requestWarfareMax)
    end

    -- 升级
    local function createUpLv( ... )
        createTitleDesc(TR("结界属性升级"),cc.p(280,460),rightLayer)

        local curColorLvData = wfLvRelation[wfInfo.ColorLv]
        local curData = curColorLvData[wfInfo.Lv]
        local nextData = curColorLvData[wfInfo.Lv + 1]
        local curAttrData = AnalysisStrAttrList(curData.warfareAttr)
        local nexAttrtData = AnalysisStrAttrList(nextData.warfareAttr)

        if table.nums(nexAttrtData) <= 0 then
            for k,v in pairs(curAttrData) do
                table.insert(nexAttrtData,{fightattr = v.fightattr,value = "?"})
            end
        end

        createOneUpRecord(TR("等级"),0,wfInfo.Lv,wfInfo.Lv + 1,cc.p(40,400),rightLayer)
        for i,v in ipairs(nexAttrtData) do
            local curV = table.foreach(curAttrData,function ( k,j )
                if j.fightattr == v.fightattr then
                    return j.value 
                end
            end) or 0
            createOneUpRecord(FightattrName[v.fightattr],v.fightattr,curV,v.value,cc.p(40,350 - (i - 1) * 50),rightLayer)
        end

        local tempLabel = ui.newLabel({
            text = string.format(TR("结界达到%d级可进行进阶,进阶可开启结界灵珠镶嵌"),table.maxn(curColorLvData)),
            color = ColorList.ccWhite,
            size = 22,
            needOutLine = true,
            dimensions = cc.size(530,0),
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(280,150))
        rightLayer:addChild(tempLabel)

        createCostAndOpreateBtn(nextData.LVUpUse,TR("升级"),function ( ... )
            requestWarfaceOpreate("LvUp",function ( ... )
                leftLayer.createFunc()
                rightLayer.createFunc()
                createEffect()
            end)
        end,rightLayer,requestWarfareMax)
    end

    -- 进阶
    local function createUpStep( ... )
        createTitleDesc(TR("结界属性进阶"),cc.p(280,460),rightLayer)

        local curColorMaxLv = table.maxn(wfLvRelation[wfInfo.ColorLv])

        local curData = wfLvRelation[wfInfo.ColorLv][curColorMaxLv]
        local nextData = wfLvRelation[wfInfo.ColorLv + 1] and wfLvRelation[wfInfo.ColorLv + 1][0] or {}
        local curAttrData = AnalysisStrAttrList(curData.warfareAttr)
        local nexAttrtData = AnalysisStrAttrList(nextData.warfareAttr)

        local nextColorLv = (wfInfo.ColorLv + 1 >= table.maxn(wfLvRelation) and table.maxn(wfLvRelation) or wfInfo.ColorLv + 1)

        if table.nums(nexAttrtData) <= 0 then
            nexAttrtData = curAttrData
        end

        createOneUpRecord(TR("品级"),0,wfInfo.ColorLv,nextColorLv,cc.p(40,400),rightLayer)
        for i,v in ipairs(nexAttrtData) do
            local curV = table.foreach(curAttrData,function ( k,j )
                if j.fightattr == v.fightattr then
                    return j.value 
                end
            end) or 0
            createOneUpRecord(FightattrName[v.fightattr],v.fightattr,curV,v.value,cc.p(40,350 - (i - 1) * 50),rightLayer)
        end

        local tempLabel = ui.newLabel({
            text = TR("进阶阶数越高,可以镶嵌更多的灵珠"),
            color = ColorList.ccWhite,
            size = 22,
            needOutLine = true,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(280,140))
        rightLayer:addChild(tempLabel)

        local nextColorTbl = wfLvRelation[wfInfo.ColorLv + 1]
        if nextColorTbl and nextColorTbl[0] and nextColorTbl[0].LVUpUse then
            createCostAndOpreateBtn(nextColorTbl[0].LVUpUse,TR("进阶"),function ( ... )
                requestWarfaceOpreate("ColorLvUp",function ( ... )
                    leftLayer.createFunc()
                    rightLayer.createFunc()
                    createEffect()
                end)
            end,rightLayer,requestWarfareMax)
        else
            local maxLabel = ui.newLabel({
                text = TR("已达最高品级"),
                color = ColorList.ccGreen,
                size = 26,
                font = _FONT_PANGWA,
                needOutLine = true,
            })
            maxLabel:setPosition(cc.p(280, 60))
            rightLayer:addChild(maxLabel)
        end
    end

    local function createRightUI( ... )
        -- 移除所有节点
        rightLayer:removeAllChildren()

        if wfInfo.ColorLv <= 0 then
            createActive()
        else
            local curColorTbl = wfLvRelation[wfInfo.ColorLv]
            -- 需要进阶
            if not curColorTbl or table.maxn(curColorTbl) <= wfInfo.Lv then 
                createUpStep()
            else
                createUpLv()
            end
        end
    end
    rightLayer.createFunc = createRightUI
    createRightUI()
end
--[[
--根据物品信息作出相应跳转
 material[1] = type
 material[2] = modelId
 material[3] = num
-- ]]
function HeroUpdateScene:showSwitch(material)
    local hero = self.mHero
    local returnCallback = self.returnCallback
    local returnCall = function()
        game.replaceScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eBreakthrough, hero, returnCallback))
    end
    local tempList
    if tonumber(material[2]) == 16050001 then  --突破石
    tempList = {
            {png = "c_111.png",func = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eMysteryShop)
                if not isOpen then
                    ui.showFlashView({text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Store.MysticalStoreScene").new(returnCall))
            end }   --神秘商店
        }
    elseif tonumber(material[2]) == 16050090 then --直灵之心
        tempList = {
            {png = "c_182.png",func = function()
                print("按下寻玉")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeExplore)
                if not isOpen then
                    ui.showFlashView({text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Practice.XunYuScene").new({onCloseCallback = returnCall}))
            end },   --寻玉
            {png = "c_120.png",func = function()
                print("按下斗武大会按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeWrestle)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                require("Challenge.WrestlePVP.WrestleRaceScene"):popup(returnCall)
            end },   -- 斗武大会
        }
    elseif tonumber(material[1]) == ResourcetypeSub.eHeroExp then
        tempList = {
            {png = "c_118.png",func = function()
                game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eElite,nil,nil,nil,returnCall))
            end },   -- 精英关卡
            {png = "c_112.png",func = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDisassemble)
                if not isOpen then
                    ui.showFlashView({text = retInfo.openMessage,})
                    return
                end
                --- 新手引导逻辑结束
                game.replaceScene(require("Disassemble.DisassembleNewScene").new({onCloseCallback = returnCall}))
            end }    -- 转化
        }
    end

    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("材料不足"),
        middleBtnTitle = TR("确定"),
        DIYUiCallback = function(target, BgSprite, mBgSize)
            local tempLabel = ui.newLabel({
                text = TR("可通过下列地方获取"),
                font = _FONT_PANGWA,
                size = 28,
                color = ColorList.ccBlack,
            })
            BgSprite:addChild(tempLabel)

            tempLabel:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.7))

            for i , v in pairs(tempList) do
                local button = ui.newButton({
                    normalImage = v.png,
                    clickAction = v.func
                })
                button:setPosition(cc.p(mBgSize.width * 0.5  - math.ceil(#tempList - 1) * 100 + (i - 1) * 200, mBgSize.height  * 0.48))
                BgSprite:addChild(button)
            end

        end})
    cc.Director:getInstance():getRunningScene():addChild(messageBox, 255)
end

--[[
--强化网络函数
-- ]]
function HeroUpdateScene:requestHeroLvUp(heroId, count)
    LoadingWait:begin(self)
    HttpRequest("Hero","HeroLvUp", {heroId, count}, handler(self, self.responseHeroLvUp))
end

function HeroUpdateScene:requestHeroLvUpMax(heroId)
    LoadingWait:begin(self)
    HttpRequest("Hero","HeroLvUpMax", {heroId}, handler(self, self.responseHeroLvUp))
end

function HeroUpdateScene:responseHeroLvUp(event)
    LoadingWait:ends()
    if event and event.Status == 0 and type(event.Value) == "table" then
        local updatedHero = event.Value
        if updatedHero.LevelsGained ~= nil and updatedHero.LevelsGained <= 0 then
            if updatedHero.Reason == "no_gold" then
                showGoldNotEnough()
            elseif updatedHero.Reason == "no_exp" then
                ui.showFlashView({parent = self, text = TR("魂晶不足！")})
            elseif updatedHero.Reason == "player_lv" then
                ui.showFlashView({parent = self, text = "Đã đạt cấp tối đa theo cấp nhân vật!"})
            else
                ui.showFlashView({parent = self, text = "Đã đạt cấp tối đa!"})
            end
            return
        end
        local gainedLv = updatedHero.LevelsGained
        if type(self.mHero) == "table" then
            for k, v in pairs(self.mHero) do
                if updatedHero[k] == nil then
                    updatedHero[k] = v
                end
            end
        end
        NetworkResData:modifyHeroItem(updatedHero)
        self.mHero = updatedHero
        --播放音效
        playEffect("sound_rw_shengji.mp3")
        if gainedLv and gainedLv > 0 then
            ui.showFlashView({parent = self, text = string.format("Tăng tối đa +%d cấp!", gainedLv)})
        end

        local effect = ui.newEffect({
            parent = self.pageView,
            effectName = "effect_ui_renwuqianghua",
            position = cc.p(self.pageView:getContentSize().width * 0.5, 30),
            loop = false,
            startListener = function()
                if not tolua.isnull(self) and not tolua.isnull(self.pageView) then
                    self.pageView:setTouchEnabled(false)
                end
            end,
            completeListener = function()
                if tolua.isnull(self) then return end
                if not tolua.isnull(self.pageView) then
                    self.pageView:setTouchEnabled(true)
                end
                --修改缓存
                self:refreshUpdateHeroInfor(updatedHero.Lv)
                if self.mbattleHeroList and self.mPageIndex and self.mbattleHeroList[self.mPageIndex] then
                    self.mbattleHeroList[self.mPageIndex].Lv = updatedHero.Lv
                end
            end,
            endRelease = true,
        })
        if effect then
            effect:setLocalZOrder(1)
        end
    end
end

--- 显示属性变化效果
function HeroUpdateScene:showAttrChangeEffect(oldAttr, newAttr)
    if not oldAttr or not newAttr then
        return
    end

    local tempAttr = {}
    tempAttr[TR("等级")] = newAttr.Lv - oldAttr.Lv
    tempAttr[TR("血量")] = newAttr.HP - oldAttr.HP
    tempAttr[TR("攻击")] = newAttr.AP - oldAttr.AP
    tempAttr[TR("防御")] = newAttr.DEF - oldAttr.DEF

    local delayTime = 0.3
    for name, value in pairs(tempAttr) do
        if value ~= 0 then
            local tempColor = value < 0 and cc.c3b(0xFF, 0x00, 0x00) or ColorList.ccGreen
            local tempStr = string.format("%s:%+d", name, value)
            ui.showFlashView({
                parent = self.mUpdateCardNode,
                image = "",
                scale = 1,
                text = tempStr,
                textColor = tempColor,
                textSize = 26,
                fontName = _FONT_PANGWA,
                beginPos = cc.p(self.HeroInforBgSprite:getContentSize().width * 0.5, self.HeroInforBgSprite:getContentSize().height * 0.5),
                delayTime = delayTime,
                duration = 1,
                needOutLine = true,
            })
            delayTime = delayTime + 0.4
        end
    end
end
--[[
--突破网络函数
-- ]]
function HeroUpdateScene:requestHeroStepUp(heroId)
    if self.mCanBreak == 1 then
        showGoldNotEnough()
        return
    elseif self.mCanBreak == 2 then
        ui.showFlashView({parent = self, text = TR("突破材料不足！")})
        return
    end

    local materialEntity = {}
    for i ,v in pairs(self.mMaterialHeroEntity) do
        table.insert(materialEntity, v)
    end
    for i ,v in pairs(self.mMaterialEquipmentEntity) do
        table.insert(materialEntity, v)
    end
    for i ,v in pairs(self.mMaterialTreasureEntity) do
        table.insert(materialEntity, v)
    end

    self.mOldFAP = 0

    --阵容卡槽信息
    local formationInfo = NetworkResData:getFormationInfo().SlotInfos
    for i, v1 in pairs(formationInfo) do
        if v1.HeroId == self.mHero.Id then
            self.mOldFAP = v1.FAP
            break
        end
    end

    LoadingWait:begin(self)
    HttpRequest("Hero","HeroStepUp", {heroId, materialEntity}, handler(self, self.responseHeroStepUp))
end

function HeroUpdateScene:requestHeroStepUpMax(heroId)
    if self.mCanBreak == 1 then
        showGoldNotEnough()
        return
    elseif self.mCanBreak == 2 then
        ui.showFlashView({parent = self, text = TR("突破材料不足！")})
        return
    end

    self.mOldFAP = 0
    local formationInfo = NetworkResData:getFormationInfo().SlotInfos
    for i, v1 in pairs(formationInfo) do
        if v1.HeroId == self.mHero.Id then
            self.mOldFAP = v1.FAP
            break
        end
    end

    if self.mBreakThroughBtn and not tolua.isnull(self.mBreakThroughBtn) then
        self.mBreakThroughBtn:setTouchEnabled(false)
    end
    if self.mBreakThroughMaxBtn and not tolua.isnull(self.mBreakThroughMaxBtn) then
        self.mBreakThroughMaxBtn:setTouchEnabled(false)
    end

    LoadingWait:begin(self)
    HttpRequest("Hero", "HeroStepUpMax", {heroId}, handler(self, self.responseHeroStepUpMax))
end

function HeroUpdateScene:responseHeroStepUpMax(event)
    LoadingWait:ends()
    local function restoreStepBtns()
        if self.mBreakThroughBtn and not tolua.isnull(self.mBreakThroughBtn) then
            self.mBreakThroughBtn:setTouchEnabled(true)
        end
        if self.mBreakThroughMaxBtn and not tolua.isnull(self.mBreakThroughMaxBtn) then
            self.mBreakThroughMaxBtn:setTouchEnabled(true)
        end
    end

    if not event or event.Status ~= 0 or type(event.Value) ~= "table" then
        restoreStepBtns()
        return
    end

    local updatedHero = event.Value
    local stepsDone = tonumber(updatedHero.StepsDone) or 0
    if stepsDone <= 0 then
        restoreStepBtns()
        if updatedHero.Reason == "no_gold" then
            showGoldNotEnough()
        elseif updatedHero.Reason == "need_lv" and updatedHero.NeedLv then
            ui.showFlashView({parent = self, text = string.format(TR("进阶到下一级需要等级%d"), updatedHero.NeedLv)})
        elseif updatedHero.Reason == "max" then
            ui.showFlashView({parent = self, text = TR("人物突破达到上限！")})
        else
            ui.showFlashView({parent = self, text = TR("突破材料不足！")})
        end
        return
    end

    -- Xóa đúng danh sách tướng/trang bị/bảo vật server đã tiêu hao
    if type(updatedHero.ConsumedHeroIds) == "table" and #updatedHero.ConsumedHeroIds > 0 then
        local delList = {}
        for _, id in ipairs(updatedHero.ConsumedHeroIds) do
            table.insert(delList, { Id = id })
        end
        NetworkResData:deleteHeroItems(delList)
    end
    if type(updatedHero.ConsumedEquipIds) == "table" and #updatedHero.ConsumedEquipIds > 0 then
        local delList = {}
        for _, id in ipairs(updatedHero.ConsumedEquipIds) do
            table.insert(delList, { Id = id })
        end
        NetworkResData:deleteEquipItems(delList)
    end
    if type(updatedHero.ConsumedTreasureIds) == "table" and #updatedHero.ConsumedTreasureIds > 0 then
        local delList = {}
        for _, id in ipairs(updatedHero.ConsumedTreasureIds) do
            table.insert(delList, { Id = id })
        end
        NetworkResData:deleteTreasureItems(delList)
    end

    local oldStep = tonumber(updatedHero.OldStep) or math.max(0, (updatedHero.Step or 1) - stepsDone)
    if type(self.mHero) == "table" then
        for k, v in pairs(self.mHero) do
            if updatedHero[k] == nil then
                updatedHero[k] = v
            end
        end
    end

    NetworkResData:modifyHeroItem(updatedHero)
    if self.mbattleHeroList and self.mPageIndex and self.mbattleHeroList[self.mPageIndex] then
        self.mbattleHeroList[self.mPageIndex].Step = updatedHero.Step
    end

    playEffect("sound_rw_tupo.mp3")
    ui.showFlashView({parent = self, text = string.format("Đột phá tối đa +%d bậc!", stepsDone)})

    local callFucCalled = false
    local callFuc = function()
        if callFucCalled or tolua.isnull(self) then return end
        callFucCalled = true
        restoreStepBtns()
        self.mHero = updatedHero
        self:createHeroBreakthrough(updatedHero.Step)

        local lastHeroLvInfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, oldStep, self.mHero.DemonLv)
        lastHeroLvInfor.Lv = oldStep

        local currentHeroLvinfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, self.mHero.Step, self.mHero.DemonLv)
        currentHeroLvinfor.Lv = updatedHero.Step

        local breakLayer
        breakLayer = require("Hero.HeroBreakInforLayer").new({
            type            = HeroEnhance.eBreakthrough,
            oldAttr         = lastHeroLvInfor,
            newAttr         = currentHeroLvinfor,
            modelID         = updatedHero.HeroModelId,
            hero            = updatedHero,
            Id              = updatedHero.Id,
            oldFAP          = self.mOldFAP,
            onCloseCallback = function()
                if breakLayer and not tolua.isnull(breakLayer) then
                    breakLayer:removeFromParent()
                end
            end
        })
        local runningScene = cc.Director:getInstance():getRunningScene()
        if runningScene and breakLayer then
            runningScene:addChild(breakLayer, 255)
        end
    end

    ui.newEffect({
        parent          = self.mBreakthroughNode1,
        effectName      = "effect_ui_renwutupo",
        animation       = "bao",
        position        = cc.p(self.mBreakthroughNode1:getContentSize().width * 0.5, -170),
        loop            = false,
        endRelease      = true,
        completeListener = callFuc,
        endListener     = callFuc,
    })
end

function HeroUpdateScene:responseHeroStepUp(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        -- Universal Stack: HttpClient already applied Avatar deltas (Num decrement / Num<=0 delete).
        -- Never blindly delete Hero/Equip/Treasure fodder rows by Id here!

        -- Preserve hero metadata fields if server omitted them
        local updatedHero = event.Value
        if type(updatedHero) == "table" and type(self.mHero) == "table" then
            for k, v in pairs(self.mHero) do
                if updatedHero[k] == nil then
                    updatedHero[k] = v
                end
            end
        end

        --修改缓存
        NetworkResData:modifyHeroItem(updatedHero)

        if not tolua.isnull(self) then
            self.mHero = updatedHero
            self:createHeroBreakthrough(updatedHero.Step)
        end

        --播放音效
        playEffect("sound_rw_tupo.mp3")

        local callFucCalled = false
        local callFuc = function ()
            if callFucCalled or tolua.isnull(self) then return end
            callFucCalled = true
            if self.mBreakThroughBtn and not tolua.isnull(self.mBreakThroughBtn) then
                self.mBreakThroughBtn:setTouchEnabled(true)
            end
            self.mHero = updatedHero

            local lastHeroLvInfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, self.mHero.Step - 1, self.mHero.DemonLv)
            lastHeroLvInfor.Lv = updatedHero.Step - 1

            local currentHeroLvinfor = GetHeroAttribute:getHeroTotalInfor(self.mHero.Id, self.mHero.HeroModelId, self.mHero.Lv, self.mHero.Step, self.mHero.DemonLv)
            currentHeroLvinfor.Lv = updatedHero.Step

            --弹出武将进阶详细信息展示界面
            local breakLayer
            breakLayer = require("Hero.HeroBreakInforLayer").new({
                type            = HeroEnhance.eBreakthrough,
                oldAttr         = lastHeroLvInfor,
                newAttr         = currentHeroLvinfor,
                modelID         = updatedHero.HeroModelId,
                hero            = updatedHero,
                Id              = updatedHero.Id,
                oldFAP          = self.mOldFAP,
                onCloseCallback = function(infoLayer)
                    if breakLayer and not tolua.isnull(breakLayer) then
                        breakLayer:removeFromParent()
                    end
                    -- 新手引导逻辑, 特效结束时重新显示新手引导遮罩
                    if not tolua.isnull(self) and self.mGuideLayer then
                        self:closeScene()
                    end
                end
            })
            local runningScene = cc.Director:getInstance():getRunningScene()
            if runningScene and breakLayer then
                runningScene:addChild(breakLayer, 255)
            end
        end

        ui.newEffect({
            parent          = self.mBreakthroughNode1,
            effectName      = "effect_ui_renwutupo",
            animation       = "bao",
            position        = cc.p(self.mBreakthroughNode1:getContentSize().width * 0.5, -170),
            loop            = false,
            endRelease      = true,
            startListener   = function()
                if self.mBreakThroughBtn and not tolua.isnull(self.mBreakThroughBtn) then
                    self.mBreakThroughBtn:setTouchEnabled(false)
                end
            end,
            completeListener = function()
                callFuc()
            end,
        })
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function HeroUpdateScene:executeGuide()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
    if eventId == 11863 --	箭头指向“强10次”
            or eventId == 11864	-- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
            or eventId == 1623 -- 点击“开始突破”按钮
            or eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                getHintPosCb = handler(self, self.getHintPosCb),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                getHintPosCb = handler(self, self.getHintPosCb),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer, 512)
        end
        return
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function HeroUpdateScene:getGuideCrystalRect(eventId)
    if eventId == 11863 then --	箭头指向“强10次”
        return getControlWorldSpaceRect(self.mUpdateBtnInfos[1].button)
    elseif eventId == 11864 then -- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    elseif eventId == 1623 then -- 点击“开始突破”按钮
        return getControlWorldSpaceRect(self.mBreakThroughBtn)
    elseif eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function HeroUpdateScene:getClickRect(eventId)
    if eventId == 11863 then --	箭头指向“强10次”
        return getControlWorldSpaceRect(self.mUpdateBtnInfos[1].button)
    elseif eventId == 11864 then -- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    elseif eventId == 1623 then -- 点击“开始突破”按钮
        return getControlWorldSpaceRect(self.mBreakThroughBtn)
    elseif eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取提示信息的显示位置和是否需要水平翻转提示精灵
--[[
-- 返回值，如果返回nil，表示需要 GuideLayer 模块计算显示位置
    第一个：提示信息的显示位置，为cc.p(x, y)类型
    第二个：返回是否需要翻转提示精灵，为 true 表示需要，否则不需要
 ]]
function HeroUpdateScene:getHintPosCb(eventId)
    if eventId == 11863 then --	箭头指向“强10次”
        return Adapter.AutoPos(600, 300), true
    elseif eventId == 11864 then -- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
        -- Todo
    elseif eventId == 1623 then -- 点击“开始突破”按钮
        return Adapter.AutoPos(880, 314), true
    elseif eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        -- Todo
    end

    return
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function HeroUpdateScene:nextStep(eventId, guideId)
    if eventId == 11863 --	箭头指向“强10次”
            or eventId == 11864	-- 箭头指向升级界面上的关闭按钮，回到节点选择界面（中间略过了一步）
            or eventId == 1623 -- 点击“开始突破”按钮
            or eventId == 1624 then -- 箭头指向突破界面的关闭按钮
        GuideMng:addGuideOrdinal(guideId)
        self:executeGuide()
    end
end

return HeroUpdateScene
