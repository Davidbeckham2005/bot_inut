--[[
    文件名：DisassembleNewScene
	描述：炼化庐
	创建人：黄涛（大）
	创建时间：2014.08.11
-- ]]
require("Data.Rule")
require("Config.QualityModel")


local funcitonTable ={
    eLianhua = 1, --炼化
    eRebirth = 2, --重生
}
local typeTable = {
    eHero           = 1, -- 学员
    eTreasure       = 2, -- 宝物
    eZhenJue        = 3, -- 阵决
    eEquipment      = 4, -- 装备
    ePet            = 5, -- 宠物
    eWarfareArms    = 6, -- 战纹
    eGodIndiaBig    = 7, 
}
--local sortType = {
--    eHigh = 1,--升序排列
--    eLow = 2,--降序排列
--}
--每页显示的行数
local pageRow = 4
local pageColumn = 3

local DisassembleNewScene = class("DisassembleNewScene", function()
    return ui.newScene("DisassembleNewScene")
end)

--[[
--pargrams
  {
   onCloseCallback:回调函数
   selectType(1:武将,2:宝物,3:装备,4:精灵)
   funcTionType(1:炼化,2:重生)
  }
-- ]]

function DisassembleNewScene:ctor(pargrams)
    --创建背景层
    self.commonBgLayer = require("Common.CommonBgLayer").new({
        title = "zh_2.png",
        useBgAsParent = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.eHeroCoin},
        closeBtnImage = "c_15.png",
        returnAction = function()
            if pargrams and pargrams.onCloseCallback then
                pargrams.onCloseCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end,
    })
    self:addChild(self.commonBgLayer)
    self.mParentSprite = self.commonBgLayer:getBackgroundSprite()

    --背景方框
    self.bgSprite = cc.Sprite:create("zh_7.jpg")
    self.bgSprite:setAnchorPoint(cc.p(0.5, 0))
    self.bgSprite:setPosition(cc.p(CONFIG_SCREEN_WIDTH / 2, 10))
    self.mParentSprite:addChild(self.bgSprite)

    --炉子
    self.mStove = cc.Sprite:create("zh_9.png")
    self.mStove:setPosition(cc.p(840,265))
    self.bgSprite:addChild(self.mStove)

    --左边方框
    local leftBgSprite = cc.Sprite:create("zh_1.png")
    leftBgSprite:setPosition(cc.p(327, 17))
    leftBgSprite:setAnchorPoint(cc.p(0.5, 0))
    self.mParentSprite:addChild(leftBgSprite)

    ---------------
    self:getHeroInitData(funcitonTable.eLianhua)
    self:getHeroInitData(funcitonTable.eRebirth)
    self:getEquipmentInitData()
    self:getPetInitData(funcitonTable.eLianhua)
    self:getPetInitData(funcitonTable.eRebirth)
    self:getTreasureInitdata(funcitonTable.eLianhua)
    self:getTreasureInitdata(funcitonTable.eRebirth)
    self:getWarfareArmsData()
    self:getZhenJueData(funcitonTable.eLianhua)
    self:getZhenJueData(funcitonTable.eRebirth)
    self:getGodIndiaBigInitData(funcitonTable.eRebirth)

    self.mNode = cc.Node:create()
    self.mParentSprite:addChild(self.mNode, 5)

    --描述
    local descLabel = ui.newLabel({
        text        = "",
        font        = _FONT_DEFAULT,
        size        = 23,
        color       = ColorList.ccBlack,
    })
    descLabel:setAnchorPoint(cc.p(0, 1))
    descLabel:setPosition(cc.p(700, 565))
    self.mParentSprite:addChild(descLabel)

    local tabList = {
        { x = 0, text = TR("人\n物"), tag = typeTable.eHero},
        { x = 0, text = TR("宝\n物"), tag = typeTable.eTreasure}
    }

    if NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjue) then
        table.insert(tabList, { x = 0, text = TR("妖\n魂"), tag = typeTable.eZhenJue})
    end

    -- 装备
    table.insert(tabList, { x = 0, text = TR("装\n备"), tag = typeTable.eEquipment})

    if NetworkResData:modulePlayerIsOpen(ModuleSub.ePet) then
        table.insert(tabList, { x = 0, text = TR("宠\n物"), tag = typeTable.ePet})
    end

    if NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaBig) then
        table.insert(tabList, { x = 0, text = TR("铭\n刻"), tag = typeTable.eGodIndiaBig})
    end

    for i, v in ipairs(tabList) do
        v.y = 380 - (i - 1) * 115
    end

    local function reloadView( ... )
        -- 装载数据
        self.mCellList = self:getData()

        if self.btnSort then
            self.btnSort:setTitleText(TR("资质降序"))
        end
        self.mSortType = 1

        --切换按钮的时候清空状态
        --移动记录idx
        self.mMoveIndex = 1

        --需要炼化的列表
        self.mSelectList = {}
        self.mIsAutoLianhua = nil
        if self.mLockLayer and not tolua.isnull(self.mLockLayer) then
            self.mLockLayer:removeFromParent()
        end
        self.mLockLayer = nil
        if self.mTransformBtn and not tolua.isnull(self.mTransformBtn) then
            self.mTransformBtn:setTouchEnabled(true)
        end

        --记录剩余位置
        self.mLeftPos = {1,2,3,4 }

        if self.pageView then
            self.pageView:reloadData()
        end
    end

    --炼化和重生选择按钮
    local function cellOfPage(parent, idx)
        if idx == 1 then
            if self.mTypeTabLayer then
                self.mTypeTabLayer:switchPage(1)
                self.mTypeTabLayer:setTabVisibled(1, true)
                self.mTypeTabLayer:setTabVisibled(2, true)
                self.mTypeTabLayer:setTabVisibled(3, true)
                self.mTypeTabLayer:setTabVisibled(4, false)
                self.mTypeTabLayer:setTabVisibled(5, true)
                self.mTypeTabLayer:setTabVisibled(7, false)
            end
            self.mFuncTionType = funcitonTable.eLianhua
            self:createlianhuaUi()
            descLabel:setString(TR("转化后返还所有强化消耗，原物品不保留"))
        elseif idx == 2 then
            if self.mTypeTabLayer then
                self.mTypeTabLayer:switchPage(1)

                self.mTypeTabLayer:setTabVisibled(1, true)
                self.mTypeTabLayer:setTabVisibled(2, true)
                self.mTypeTabLayer:setTabVisibled(3, true)
                self.mTypeTabLayer:setTabVisibled(4, true)
                self.mTypeTabLayer:setTabVisibled(5, false)
                self.mTypeTabLayer:setTabVisibled(7, false)
            end
            self.mFuncTionType =  funcitonTable.eRebirth
            self:createRebirthUi()
            descLabel:setString(TR("重生将保留原物品，且返还所有强化消耗"))
        elseif idx == 3 then
            if self.mTypeTabLayer then
                self.mTypeTabLayer:switchPage(5)

                self.mTypeTabLayer:setTabVisibled(1, false)
                self.mTypeTabLayer:setTabVisibled(2, false)
                self.mTypeTabLayer:setTabVisibled(3, false)
                self.mTypeTabLayer:setTabVisibled(4, false)
                self.mTypeTabLayer:setTabVisibled(5, true)
                self.mTypeTabLayer:setTabVisibled(7, false)
            end
            self.mFuncTionType =  funcitonTable.eRebirth
            self:createNiePanUi()
            descLabel:setString(TR("涅槃将返还所有培养消耗"))
        elseif idx == 4 then
            if self.mTypeTabLayer then
                self.mTypeTabLayer:switchPage(7)

                self.mTypeTabLayer:setTabVisibled(1, false)
                self.mTypeTabLayer:setTabVisibled(2, false)
                self.mTypeTabLayer:setTabVisibled(3, false)
                self.mTypeTabLayer:setTabVisibled(4, false)
                self.mTypeTabLayer:setTabVisibled(5, false)
                self.mTypeTabLayer:setTabVisibled(7, true)
            end
            self.mFuncTionType =  funcitonTable.eRebirth
            self:createChongZhuUi()
            descLabel:setString(TR("重铸将返还所有培养消耗"))
        end
        reloadView()
    end

    -- 如果涅槃页面
    local theFuncTionType = pargrams and pargrams.funcTionType or 1
    if pargrams and pargrams.selectType == 5 and theFuncTionType==2 then
        theFuncTionType = 3
    end
    if pargrams and pargrams.selectType == 7 and theFuncTionType==2 then
        theFuncTionType = 4
    end

    self.mFunctionTabLayer = require("Common.TabView").new({
        normalImage     = "c_10.png",
        selectedImage   = "c_9.png",
        cellSize        = cc.size(0, 0),
        default         = theFuncTionType,
        isVert          = false,
        tabList         = {
            { x = 50,  y = 0, text = TR("转化"), tag = 1},
            { x = 200, y = 0, text = TR("重生"), tag = 2},
            { x = 350, y = 0, text = TR("涅槃"), tag = 3},
            { x = 500, y = 0, text = TR("重铸"), tag = 4},
        },
        cellHandler     = cellOfPage,
        changedHandler  = function()
        end
    })
    self.mFunctionTabLayer:setPosition(cc.p(0, 524))
    self.mParentSprite:addChild(self.mFunctionTabLayer)


    local function cellOfPage2(parent, idx)
        local rebirDescInfo = {
            TR("重生可使人物退回到初始状态，并返还所有培养消耗。"),
            TR("重生可使宝物退回到初始状态，并返还所有培养消耗。"),
            TR("重生可使妖魂退回到初始状态，并返还所有培养消耗。"),
            TR("重生可使装备退回到初始状态，并返还所有培养消耗。"),
        }

        -- 设置当前选中的tab
        self.mSelectType = idx
        
        if (self.mFuncTionType == funcitonTable.eRebirth) and not tolua.isnull(self.mRebirthLabel) then
           self.mRebirthLabel:setString(rebirDescInfo[self.mSelectType] or "")
        end

        reloadView()

        for i = 1, 4 do
            if self.mNode:getChildByTag(i) then
                self.mNode:removeChildByTag(i, true)
            end
        end
    end

    self.mTypeTabLayer = require("Common.TabView").new({
        normalImage     = "c_51.png",
        selectedImage   = "c_52.png",
        cellSize        = cc.size(0, 0),
        default         = pargrams and pargrams.selectType or 1,
        isVert          = false,
        titlePosRateX   = 0.55,
        titlePosRateY   = 0.52,
        tabList         = tabList,
        cellHandler     = cellOfPage2,
        changedHandler  = function()
        end
    })
    self.mTypeTabLayer:setPosition(cc.p(30, 0))
    self.mParentSprite:addChild(self.mTypeTabLayer)

    self:createPageTableView()

    if self.mTypeTabLayer then
        if (pargrams and pargrams.funcTionType == 1) or not pargrams then
            self.mTypeTabLayer:setTabVisibled(4, false)
            self.mTypeTabLayer:setTabVisibled(7, false)
        end

        if (pargrams and pargrams.funcTionType == 2) then
            self.mTypeTabLayer:setTabVisibled(5, false)
            self.mTypeTabLayer:setTabVisibled(7, false)
        end

        if (pargrams and pargrams.funcTionType == 2 and pargrams.selectType == 5) then
            self.mTypeTabLayer:setTabVisibled(1, false)
            self.mTypeTabLayer:setTabVisibled(2, false)
            self.mTypeTabLayer:setTabVisibled(3, false)
            self.mTypeTabLayer:setTabVisibled(4, false)
            self.mTypeTabLayer:setTabVisibled(5, true)
            self.mTypeTabLayer:setTabVisibled(7, false)
        end

        if (pargrams and pargrams.funcTionType == 2 and pargrams.selectType == 7) then
            self.mTypeTabLayer:setTabVisibled(1, false)
            self.mTypeTabLayer:setTabVisibled(2, false)
            self.mTypeTabLayer:setTabVisibled(3, false)
            self.mTypeTabLayer:setTabVisibled(4, false)
            self.mTypeTabLayer:setTabVisibled(5, false)
            self.mTypeTabLayer:setTabVisibled(7, true)
        end
    end

    -- 帮助按钮
    local btnHelp = ui.newButton({
        normalImage = "zh_4.png",
        clickAction = function()
           ui.showRole(RuleDescription.eZhuanhua.desInfor)
        end,
    })
    btnHelp:setPosition(cc.p(630, 465))
    self.mParentSprite:addChild(btnHelp)

    -- 神秘商店按钮
    self.mMysteriousStoreBtn = ui.newButton({
        normalImage = "zh_5.png",
        clickAction = function(val, sender)
        --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 210 then -- 箭头指向神秘商店按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            local select =  self.mSelectType
            local func  = self.mFuncTionType

            --- 新手引导逻辑结束
            local callFunc = function()
                game.replaceScene(require("Disassemble.DisassembleNewScene").new({selectType = select, funcTionType = func}))
            end
            game.replaceScene(require("Store.MysticalStoreScene").new(callFunc))
        end,
    })
    self.mMysteriousStoreBtn:setPosition(cc.p(1050, 465))
    self.mParentSprite:addChild(self.mMysteriousStoreBtn)

    -- 一键放入和排序按钮
    self.mOneKeyAddBtn = ui.newButton({
        text            = TR("一键放入"),
        normalImage     = "c_7.png",
        fontSize        = 28,
        textColor       = ColorList.ccBtnText,
        outlineColor    = ColorList.ccOutline,
        clickAction     = function(val, sender)
        --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 2081 then -- 箭头指向“一键放入”按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            --以下魔幻数字4均为最多选择4个 (Universal Stack aware: 1 row may have Num > 1)
            local rowCount = #self.mCellList
            local limit = self.mFuncTionType == funcitonTable.eRebirth and 1 or 4
            local free = limit - #self.mSelectList
            if rowCount <= 0 or free <= 0 then
                return
            end

            if self.mSelectType == typeTable.eWarfareArms then
                local index = self.mSortType == 1 and 1 or rowCount
                local available = tonumber(self.mCellList[index].Num) or 1
                self:moveCardByNum(index, self.mCardInfo, math.min(available, free))
            else
                local indexList = {}
                local first = self.mSortType == 1 and 1 or rowCount
                for offset = 0, rowCount - 1 do
                    local rowIndex = self.mSortType == 1 and (first + offset) or (first - offset)
                    local available = math.max(1, tonumber(self.mCellList[rowIndex].Num) or 1)
                    local take = math.min(available, free - #indexList)
                    for _ = 1, take do
                        table.insert(indexList, rowIndex)
                    end
                    if #indexList >= free then
                        break
                    end
                end
                self:MoveCard(indexList)
            end
        end
    })
    self.mOneKeyAddBtn:setPosition(cc.p(190, 60))
    self.mParentSprite:addChild(self.mOneKeyAddBtn)


    self.btnSort = ui.newButton({
        text        = TR("资质降序"),
        normalImage = "c_7.png",
        fontSize    = 28,
        clickAction = function(sender, event)
            self:sortByType(self.mSortType)

            if self.mSortType == 0 then
                sender:setTitleText(TR("资质降序"))
                self.mSortType = 1
            else
                sender:setTitleText(TR("资质升序"))
                self.mSortType = 0
            end
            if self.pageView then
                self.pageView:reloadData(nil,true)
            end
        end
    })
    self.btnSort:setPosition(cc.p(440, 60))
    self.mParentSprite:addChild(self.btnSort)

    -- 先纠正当前页面的新手引导步骤
    self:correctGuideEventId()
    -- 执行该页面当前的新手引导
    self:executeGuide()
end

function DisassembleNewScene:onEnterTransitionFinish()
    local effect = ui.newEffect({
        parent      = self.mStove,
        effectName  = "effect_ui_zhujiemian_zhuanhua",
        position    = cc.p(225, 240),
        loop        = true,
        scale       = 2,   -- parent's parent do scale, so this is not need, modify by liaoyuangang
        endRelease  = true,
    })
    effect:setLocalZOrder(-1)
end

-- 切换tab页的时候获取对应的数据
function DisassembleNewScene:getData( ... )
    local ret = {}
    if self.mFuncTionType == funcitonTable.eLianhua then
        if self.mSelectType == typeTable.eHero then
            ret = clone(self.mLianhuaHeroList)
        elseif self.mSelectType == typeTable.eTreasure then
            ret = clone(self.mLianhuaTreasureList)
        elseif self.mSelectType == typeTable.eZhenJue then
            ret = clone(self.mLianhuaZhenJueList)
        elseif self.mSelectType == typeTable.ePet then
            ret = clone(self.mPetList)
        end
    elseif self.mFuncTionType == funcitonTable.eRebirth then
        if self.mSelectType == typeTable.eHero then
            ret = clone(self.mRebirthHeroList)
        elseif self.mSelectType == typeTable.eTreasure then
            ret = clone(self.mRebirthTreasureList)
        elseif self.mSelectType == typeTable.eZhenJue then
            ret = clone(self.mRebirthZhenJueList)
        elseif self.mSelectType == typeTable.eEquipment then
            ret = clone(self.mRebirthEquipmentList)
        elseif self.mSelectType == typeTable.ePet then
            ret = clone(self.mRebirthPetList)
        elseif self.mSelectType == typeTable.eGodIndiaBig then
            ret = clone(self.mRebirthGodIndiaBigList)
        end
    end

    return ret
end

--[[
--初始化学员列表
--参数
  type:选择类型
  local funcitonTable ={
    eLianhua = 1, --炼化
    eRebirth = 2, --重生
    }
-- ]]
function DisassembleNewScene:getHeroInitData(type)
    --学员
    local allHeroList = NetworkResData:getHeroList(false) or {}
    local unBattleHeroList = {}

    for i = 1 , #allHeroList do
        if allHeroList[i] and allHeroList[i].Id and not NetworkResData:heroInFormation(allHeroList[i].Id) then
            table.insert(unBattleHeroList, allHeroList[i])
        end
    end
    require("Config.HeroModel")
    require("Config.HeroRebirthRelation")
    local heroTable = HeroModel.items
    table.sort(unBattleHeroList,function(n1, n2)
        local table1 = heroTable[n1.HeroModelId]
        local table2 = heroTable[n2.HeroModelId]
        if not table1 or not table2 then
            return false
        end
        local a = n1.HeroModelId == 12013054 and 1 or 0
        local b = n2.HeroModelId == 12013054 and 1 or 0
        if a == b then
            if table1.quality == table2.quality then
                return n1.HeroModelId < n2.HeroModelId
            else
                return table1.quality < table2.quality
            end
        else
            return a > b
        end
    end)

    if type == funcitonTable.eLianhua then
        --炼化列表
        self.mLianhuaHeroList = {}
        for i, v in pairs(unBattleHeroList) do
            local heroModelItem = heroTable[v.HeroModelId]

            -- 新规则 蓝色不屏蔽该屏蔽的
            if heroModelItem.quality <= 6 then
                if heroModelItem and heroModelItem.outputResource ~= "" then
                    table.insert(self.mLianhuaHeroList, v)
                end
            else
                if heroModelItem and heroModelItem.outputResource ~= "" and checkHeroIsClean(v) then
                    table.insert(self.mLianhuaHeroList, v)
                end
            end
        end
        --一键炼化列表
        self.mAutoLianHeroList1 = {}
        self.mAutoLianHeroList2 = {}
        for i ,v in pairs(self.mLianhuaHeroList) do
            local heroModelItem = heroTable[v.HeroModelId]
            if QualityModel.items[heroModelItem.quality].colorLV <=2 then
                table.insert(self.mAutoLianHeroList1, v)
            end

            if QualityModel.items[heroModelItem.quality].colorLV <=4 then
                table.insert(self.mAutoLianHeroList2, v)
            end
        end
    elseif type == funcitonTable.eRebirth then
        --重生列表
        self.mRebirthHeroList = {}
        for i ,v in pairs(unBattleHeroList) do
            local heroModelItem = heroTable[v.HeroModelId]

            -- 新规则 蓝色不屏蔽该屏蔽的
            if heroModelItem.quality <= 6 then
                if heroModelItem and heroModelItem.outputResource ~= "" then
                    table.insert(self.mRebirthHeroList, v)
                end
            else
                if QualityModel.items[heroModelItem.quality].colorLV >= 4 and not checkHeroIsClean(v) then
                    table.insert(self.mRebirthHeroList, v)
                end
            end
        end
    end
end

--[[
----初始化装备列表
--装备只有重生
-- ]]
function DisassembleNewScene:getEquipmentInitData()
    require("Config.EquipModel")
    require("Config.EquipRebirthRelation")
    --未上阵的装备列表
    local unbattleEquipmentList = NetworkResData:getUnequipList(true, false)
    local equipmentTable = EquipModel.items

    table.sort(unbattleEquipmentList,function(n1, n2)
        local table1 = equipmentTable[n1.EquipModelId]
        local table2 = equipmentTable[n2.EquipModelId]
        local q1 = (table1 and table1.quality) or 0
        local q2 = (table2 and table2.quality) or 0
        if q1 == q2 then
            return (n1.EquipModelId or 0) < (n2.EquipModelId or 0)
        else
            return q1 < q2
        end
    end)

    --重生列表
    self.mRebirthEquipmentList = {}
    for i, v in pairs(unbattleEquipmentList) do
        if v.Step > 0 or v.Lv > 0 then -- 只能重生进阶过的装备
            table.insert(self.mRebirthEquipmentList, v)
        end
    end

end

--宠物初始化列表
function DisassembleNewScene:getPetInitData(type)
    local unbattlePetList = NetworkResData:getbattlePetList(false, true)
    table.sort(unbattlePetList,function(n1,n2)
        return n1.ModelId < n2.ModelId
    end)

    if type == funcitonTable.eLianhua then
        self.mPetList = {}

        -- 所有非上阵宠物
        for i,v in pairs(unbattlePetList) do
            table.insert(self.mPetList, v)
        end

        --一键炼化列表
        self.mAutoLianPetList1 = {}
        self.mAutoLianPetList2 = {}
        for i ,v in pairs(self.mPetList) do
            local petModelItem = PetModel.items[v.ModelId]
            local qCfg = petModelItem and QualityModel.items[petModelItem.quality]
            if qCfg and qCfg.colorLV <= 2 then
                table.insert(self.mAutoLianPetList1, v)
            end

            if qCfg and qCfg.colorLV <= 4 then
                table.insert(self.mAutoLianPetList2, v)
            end
        end
    end

    if type == funcitonTable.eRebirth then
        self.mRebirthPetList = {}

        -- 所有非上阵 且 蓝色以上
        for i,v in pairs(unbattlePetList) do
            local petModelItem = PetModel.items[v.ModelId]
            local qCfg = petModelItem and QualityModel.items[petModelItem.quality]

            if qCfg and qCfg.colorLV >= 4 then
                table.insert(self.mRebirthPetList, v)
            end
        end
    end
end

--宠物初始化列表
function DisassembleNewScene:getGodIndiaBigInitData(type)
    local unbattleGodIndiaBigList = GodIndiaHelper.getGodIndiaBigUnEquippedList()
    table.sort(unbattleGodIndiaBigList,function(n1,n2)
        return n1.ModelId < n2.ModelId
    end)
    if type == funcitonTable.eRebirth then
        self.mRebirthGodIndiaBigList = {}

        -- 所有非上阵 且 1级以上
        for i, v in pairs(unbattleGodIndiaBigList) do
            if v.Lv > 1 then
                table.insert(self.mRebirthGodIndiaBigList, v)
            end
        end
    end
end

--初始化宝物列表
function DisassembleNewScene:getTreasureInitdata(type)
    require("Config.TreasureModel")
    require("Config.TreasureRebirthRelation")

    --未上阵的宝物列表
    local unBattleTreasureList = NetworkResData:getUnequipTreasureList(true,false) or {}
    local treasureTable = TreasureModel.items

    table.sort(unBattleTreasureList,function(n1, n2)
        local table1 = treasureTable[n1.TreasureModelId]
        local table2 = treasureTable[n2.TreasureModelId]
        local q1 = (table1 and table1.quality) or 0
        local q2 = (table2 and table2.quality) or 0
        if q1 == q2 then
            return (n1.TreasureModelId or 0) < (n2.TreasureModelId or 0)
        else
            return q1 < q2
        end
    end)


    if type == funcitonTable.eLianhua then
        self.mLianhuaTreasureList = {}
        for i, v in pairs(unBattleTreasureList) do
            local treasureTable = treasureTable[v.TreasureModelId]
            if treasureTable.outputResource ~= "" then
                if v.Step == 0 then
                    table.insert(self.mLianhuaTreasureList, v)
                end
            end
        end
    elseif type == funcitonTable.eRebirth then
        self.mRebirthTreasureList = {}
        for i, v in pairs(unBattleTreasureList) do
            local treasureTable = treasureTable[v.TreasureModelId]
            if QualityModel.items[treasureTable.quality].colorLV >= 4 then
                if v.Step > 0 or v.Lv > 0 then
                    table.insert(self.mRebirthTreasureList, v)
                end
            end
        end
    end
end

function DisassembleNewScene:getWarfareArmsData()
    self.mWarfareArmsList = {}
    local goodsModel = GoodsModel.items
    local propsList = NetworkResData:getPropsList(true, false) or {}
    local warfareList = {}
    for i,v in pairs(propsList) do
        if v and v.GoodsModelId and math.floor(v.GoodsModelId / 10000) ==  ResourcetypeSub.eWarfareArms then
            table.insert(self.mWarfareArmsList, v)
        end
    end

    table.sort(self.mWarfareArmsList, function(n1,n2)
        local table1 = GoodsModel.items[n1.GoodsModelId]
        local table2 = GoodsModel.items[n2.GoodsModelId]
        local q1 = (table1 and table1.quality) or 0
        local q2 = (table2 and table2.quality) or 0
        if q1 == q2 then
            return (n1.GoodsModelId or 0) < (n2.GoodsModelId or 0)
        else
            return q1 < q2
        end
    end)

    --一键炼化列表
    self.mAutoLianWarfareList1 = {}
    self.mAutoLianWarfareList2 = {}
    for i ,v in pairs(self.mWarfareArmsList) do
        local goodsModelItem = goodsModel[v.GoodsModelId]
        if QualityModel.items[goodsModelItem.quality].colorLV <= 2 then
            table.insert(self.mAutoLianWarfareList1, v)
        end

        if QualityModel.items[goodsModelItem.quality].colorLV <= 4 then
            table.insert(self.mAutoLianWarfareList2, v)
        end
    end
end

-- 初始化阵决的列表
function DisassembleNewScene:getZhenJueData( type )
    local tempList = NetworkResData:getZhenJueList(true, true)

    table.sort(tempList, function ( l, r )
        local lModel = ZhenjueModel.items[l.ModelId]
        local rModel = ZhenjueModel.items[r.ModelId]
        local q1 = (lModel and lModel.quality) or 0
        local q2 = (rModel and rModel.quality) or 0

        if q1 == q2 then
            return (l.ModelId or 0) < (r.ModelId or 0)
        else
            return q1 < q2
        end
    end)

    --  转化和重生列表
    if type == funcitonTable.eLianhua then
        self.mLianhuaZhenJueList = {}
        for _, v in ipairs(tempList) do
            local isXiLian = false
            for attr, value  in pairs(v.UpAttrData or {}) do
                if value > 0 then
                    isXiLian = true
                    break
                end
            end

            if not isXiLian then
                table.insert(self.mLianhuaZhenJueList, v)
            end
        end

        self.mAutoLianZhenJueList1 = {}
        self.mAutoLianZhenJueList2 = {}
        for i,v in ipairs(self.mLianhuaZhenJueList) do
            local tempQuality = ZhenjueModel.items[v.ModelId].quality
            local tempColorLv = QualityModel.items[tempQuality].colorLV
            if tempColorLv <= 2 then
                table.insert(self.mAutoLianZhenJueList1, v)
            elseif tempColorLv <= 4 then
                table.insert(self.mAutoLianZhenJueList2, v)
            end
        end
    elseif type == funcitonTable.eRebirth then
        self.mRebirthZhenJueList = {}
        for _, v in ipairs(tempList) do
            local canRebirth = false
            for attr, value in pairs(v.UpAttrData or {}) do
                if value > 0 then
                    canRebirth = true
                    break
                end
            end
            
            if canRebirth then
                table.insert(self.mRebirthZhenJueList, v)
            end
        end
    end
end

--[[
--创建pagetableView
-- ]]
function DisassembleNewScene:createPageTableView()
    local createCellView = function(cell, page)
        for i = 1, pageRow  * pageColumn do
            if (page - 1) * pageRow  * pageColumn + i <= #self.mCellList then
                local cellInfor = self.mCellList[(page - 1) * pageRow  * pageColumn + i]
                local modelId = cellInfor.HeroModelId or cellInfor.EquipModelId or cellInfor.TreasureModelId or cellInfor.ModelId or cellInfor.GoodsModelId
                local available = math.max(1, tonumber(cellInfor.Num) or 1)
                local showCount = available > 1 or self.mSelectType == typeTable.eWarfareArms
                local card, cardInfor
                card, cardInfor= createCardNode({
                    resourceTypeSub = math.floor(modelId / 10000),
                    modelId = modelId,
                    num = available,
                    cardShowAttrs = {
                        CardShowAttr.eBorder, 
                        CardShowAttr.eHeroRace, 
                        showCount and CardShowAttr.eNum or CardShowAttr.eLevel, 
                        self.mFuncTionType ==  funcitonTable.eRebirth and CardShowAttr.eStep or nil, 
                        self.mSelectType == typeTable.ePet and CardShowAttr.eLayer,
                        CardShowAttr.eScore,
                        CardShowAttr.eZhenJueType,
                        CardShowAttr.eZhenJueStep,
                    },
                    isTouch = true,
                    instanceData = cellInfor ,
                    callFunc = function(cardNode, data)
                        if cellInfor.GoodsModelId then
                            self:moveCardByNum((page - 1) * pageRow  * pageColumn + i, cardInfor,1)
                        else
                            self:MoveCard({(page - 1) * pageRow  * pageColumn + i})
                        end
                    end,
                    onLongClickCallBack = function() end,
                    onLongOverCallBack = function()
                        local layer = nil
                        if math.floor(modelId / 10000) == ResourcetypeSub.eHero then    -- "学员"
                            layer = require("Hero.HeroInforLayer").new({
                                modelId = modelId, Id = cellInfor.Id
                            })
                        elseif ResourceSubIsEquip(math.floor(modelId / 10000)) then  -- "装备"
                            layer = require("Equipment.EquipmentInfoLayer").new({
                                type= Resourcetype.eEquipment, modelId = modelId, entityId = cellInfor.Id
                            })
                        elseif ResourceSubIsTreasure(math.floor(modelId / 10000)) then  -- 宝物
                            layer = require("Equipment.EquipmentInfoLayer").new({
                                type= Resourcetype.eTreasure , modelId = modelId, entityId = cellInfor.Id
                            })
                        end
                        if layer then
                            cc.Director:getInstance():getRunningScene():addChild(layer, 256)
                        end
                    end,
                    container = self.pageView
                })
                if showCount then
                    card:setCardCount(available)
                    if self.mSelectType == typeTable.eZhenJue and card.mShowAttrControl then
                        local scoreCtrl = card.mShowAttrControl[CardShowAttr.eScore]
                        local numCtrl = card.mShowAttrControl[CardShowAttr.eNum]
                        if scoreCtrl and scoreCtrl.label and not tolua.isnull(scoreCtrl.label)
                            and numCtrl and numCtrl.sprite and not tolua.isnull(numCtrl.sprite) then
                            scoreCtrl.label:setPosition(cc.p(card:getContentSize().width * 0.5, 34))
                        end
                    end
                end
                cell:addChild(card)
                card:setPosition(cc.p(50 + (90 + 27) * ((i-1) % pageRow), 320 - 120 * (math.ceil(i / pageRow) - 1)))

                if self.mSelectType == typeTable.eWarfareArms then

                    if  self.mSortType == 0 and i == 1 then
                        self.mCardInfo = cardInfor
                    elseif self.mSortType == 1 and i == #self.mCellList then
                        self.mCardInfo = cardInfor
                    end
                end

            else
                local cellBg = cc.Sprite:create("c_92.png")
                cellBg:setPosition(cc.p(50 + (cellBg:getContentSize().width + 27) * ((i-1) % pageRow), 320 - 120 * (math.ceil(i / pageRow) - 1)))
                cell:addChild(cellBg)
            end
        end
    end

    --创建pageview
    self.pageView = require("Common.PageView").new{
        pageSize = cc.size(450, 380),
        numberHandler = function()
            return self.mCellList and #self.mCellList >0 and math.ceil(#self.mCellList / pageRow / pageColumn) or 1
            end ,
        cellHandler = createCellView,
        changedHandler = function() end,
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(100, 100)
    self.mParentSprite:addChild(self.pageView)
end

function DisassembleNewScene:createlianhuaUi()
    self.mNode:removeAllChildren()
    --移动记录idx
    self.mMoveIndex = 1
    --需要炼化的列表
    self.mSelectList = {}
    --记录剩余位置
    self.mLeftPos = {1,2,3,4}

    -- 材料卡槽
    self.mPosList = {
        [1] = { x = 700, y = 330 },
        [2] = { x = 860, y = 450 },
        [3] = { x = 1020, y = 330},
        [4] = { x = 860, y = 260 },
    }
    for i = 1, #self.mPosList do
        local btnMaterial = cc.Sprite:create("c_92.png")
        btnMaterial:setPosition(cc.p(self.mPosList[i].x, self.mPosList[i].y))
        self.mNode:addChild(btnMaterial)
        local addImg = cc.Sprite:create("c_58.png")
        addImg:setPosition(cc.p(btnMaterial:getContentSize().width / 2, btnMaterial:getContentSize().height / 2))
        btnMaterial:addChild(addImg)
    end

    ----------------
    -- 炼化和一键转化按钮及描述
    self.mTransformBtn = ui.newButton({
        text        = TR("转 化"),
        normalImage = "c_76.png",
        fontSize    = 28,
        clickAction = function(val, sender)
            if #self.mSelectList <=0 then
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 2082 then-- 箭头指向“转化”按钮
                        -- 跳转到 箭头指向神秘商店按钮
                        GuideMng:setGuideOrdinalByEventId(otherGuideId, 210)
                        self:executeGuide()
                    end
                end
                --- 新手引导逻辑结束
            end
            self:requestLianhua()
        end,
    })
    self.mTransformBtn:setPosition(cc.p(860, 160))
    self.mNode:addChild(self.mTransformBtn)

    local descBg = cc.Sprite:create("zh_6.png")
    descBg:setPosition(cc.p(860, 65))
    self.mNode:addChild(descBg)

    --一键炼化
    local btnTransformAuto1 = ui.newButton({
        normalImage = "zh_8.png",
        clickAction = function(sender, event)
            if #self.mSelectList > 0 then
                ui.showFlashView({text = TR("请先炼化已经选择的材料！")})
                return
            end
            if self.mSelectType == typeTable.eHero then
                self.mAutoLianList = self.mAutoLianHeroList1
            elseif self.mSelectType == typeTable.eEquipment then
                self.mAutoLianList = {}
            elseif self.mSelectType == typeTable.eTreasure  then
                self.mAutoLianList = {}
            elseif self.mSelectType == typeTable.eWarfareArms then
                self.mAutoLianList = self.mAutoLianWarfareList1
            elseif self.mSelectType == typeTable.ePet then
                self.mAutoLianList = self.mAutoLianPetList1
            elseif self.mSelectType == typeTable.eZhenJue then
                --ui.showFlashView({text = TR("暂未开放此功能")})
                self.mAutoLianList = self.mAutoLianZhenJueList1
            end

            if #self.mAutoLianList <= 0 then
                ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("没有可一键炼化的材料！")})
                return
            end

            for i ,v in pairs(self.mAutoLianList) do
                local temp ={}
                temp.index = self.mMoveIndex
                temp.data =  v
                table.insert(self.mSelectList, temp)
            end
            self.mIsAutoLianhua = true
            self:requestLianhua()
        end
    })
    btnTransformAuto1:setPosition(cc.p(670, 65))
    self.mNode:addChild(btnTransformAuto1,1)

    --一键炼化（紫色和紫色一下）
    local btnTransformAuto2 = ui.newButton({
        normalImage = "zh_10.png",
        clickAction = function(sender, event)
            if #self.mSelectList > 0 then
                ui.showFlashView({text = TR("请先炼化已经选择的材料！")})
                return
            end

            if self.mSelectType == typeTable.eHero then
                self.mAutoLianList = self.mAutoLianHeroList2
            elseif self.mSelectType == typeTable.eEquipment then
                self.mAutoLianList = {}
            elseif self.mSelectType == typeTable.eTreasure  then
                self.mAutoLianList = {}
            elseif self.mSelectType == typeTable.eWarfareArms then
                self.mAutoLianList = self.mAutoLianWarfareList2
            elseif self.mSelectType == typeTable.ePet then
                self.mAutoLianList = self.mAutoLianPetList2
            elseif self.mSelectType == typeTable.eZhenJue then
                self.mAutoLianList = self.mAutoLianZhenJueList2
            end
            
            if not self.mAutoLianList or #self.mAutoLianList <= 0 then
                ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("没有可一键炼化的材料！")})
                return
            end

            for i ,v in pairs(self.mAutoLianList) do
                local temp ={}
                temp.index = self.mMoveIndex
                temp.data =  v
                table.insert(self.mSelectList, temp)
            end
            self.mIsAutoLianhua = true
            self:requestLianhua()
        end
    })
    btnTransformAuto2:setPosition(cc.p(900, 65))
    self.mNode:addChild(btnTransformAuto2,1)

    --创建一键炼化的提示语
    local lianhuaLable1 = ui.newLabel({
        text        = TR("绿色及以下") ,
        font        = _FONT_PANGWA,
        color       = ColorList.ccGreen,
        size        = 22,
        needOutLine = true
    })
    lianhuaLable1:setPosition(cc.p(780, 65))
    self.mNode:addChild(lianhuaLable1)

    local lianhuaLable2 = ui.newLabel({
        text        = TR("紫色及以下") ,
        font        = _FONT_PANGWA,
        color       = ColorList.ccPurple,
        size        = 22,
        needOutLine = true
    })
    lianhuaLable2:setPosition(cc.p(1020, 65))
    self.mNode:addChild(lianhuaLable2)
end

function DisassembleNewScene:createRebirthUi()
    self.mNode:removeAllChildren()

    -- 材料卡槽
    local btnMaterial = cc.Sprite:create("c_92.png")
    btnMaterial:setPosition(cc.p(860, 320))
    self.mNode:addChild(btnMaterial)

    local addImg = cc.Sprite:create("c_58.png")
    addImg:setPosition(cc.p(btnMaterial:getContentSize().width / 2, btnMaterial:getContentSize().height / 2))
    btnMaterial:addChild(addImg)

    ----------------
    -- 重生需要消耗的金币数量
    ----------------
    -- 钻石
    self.rebirthNeedDiamondLabel = ui.newLabel({
        text = string.format("{%s} 0", GetPlayerAttrImage(ResourcetypeSub.eDiamond)) ,
        font = _FONT_DEFAULT,
        size = 26,
        color = cc.c3b(255, 255, 255),
        needShadow = true
    })
    self.rebirthNeedDiamondLabel:setPosition(cc.p(860, 229))
    self.mNode:addChild(self.rebirthNeedDiamondLabel)

    -- 重生按钮及描述
    self.mBtnRebirth = ui.newButton({
        text = TR("重生"),
        normalImage= "c_7.png",
        fontSize= 28,
--        textColor = ColorList.ccBtnText,
--        outlineColor = ColorList.ccBlack,
        clickAction= function(val, sender)
            self:requestRebirth()
        end
    })
    self.mBtnRebirth:setPosition(cc.p(860, 160))
    self.mNode:addChild(self.mBtnRebirth)

    local descBg = cc.Sprite:create("zh_6.png")
    descBg:setPosition(cc.p(860, 65))
    self.mNode:addChild(descBg)

    local descStr = TR("重生可使人物退回到初始状态，并返还所有培养消耗")
    self.mRebirthLabel = ui.newLabel({text = descStr,
        font = _FONT_DEFAULT,
        size = 20,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        dimensions = cc.size(400, 60),
        needShadow = true
    })
    self.mRebirthLabel:setAnchorPoint(cc.p(0.5, 1))
    self.mRebirthLabel:setPosition(cc.p(860, 89))
    self.mNode:addChild(self.mRebirthLabel)

end

function DisassembleNewScene:createNiePanUi()
    self.mNode:removeAllChildren()

    -- 材料卡槽
    local btnMaterial = cc.Sprite:create("c_92.png")
    btnMaterial:setPosition(cc.p(860, 320))
    self.mNode:addChild(btnMaterial)

    local addImg = cc.Sprite:create("c_58.png")
    addImg:setPosition(cc.p(btnMaterial:getContentSize().width / 2, btnMaterial:getContentSize().height / 2))
    btnMaterial:addChild(addImg)

    ----------------
    -- 重生需要消耗的金币数量
    ----------------
    -- 钻石
    self.rebirthNeedDiamondLabel = ui.newLabel({
        text = string.format("{%s} 0", GetPlayerAttrImage(ResourcetypeSub.eDiamond)) ,
        font = _FONT_DEFAULT,
        size = 26,
        color = cc.c3b(255, 255, 255),
        needShadow = true
    })
    self.rebirthNeedDiamondLabel:setPosition(cc.p(860, 229))
    self.mNode:addChild(self.rebirthNeedDiamondLabel)

    -- 重生按钮及描述
    self.mBtnRebirth = ui.newButton({
        text = TR("涅槃"),
        normalImage= "c_7.png",
        fontSize= 28,
--        textColor = ColorList.ccBtnText,
--        outlineColor = ColorList.ccBlack,
        clickAction= function(val, sender)
            self:requestRebirth()
        end
    })
    self.mBtnRebirth:setPosition(cc.p(860, 160))
    self.mNode:addChild(self.mBtnRebirth)

    local descBg = cc.Sprite:create("zh_6.png")
    descBg:setPosition(cc.p(860, 65))
    self.mNode:addChild(descBg)

    local descStr = TR("涅槃将返还所有培养消耗")
    self.mRebirthLabel = ui.newLabel({text = descStr,
        font = _FONT_DEFAULT,
        size = 20,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        dimensions = cc.size(400, 60),
        needShadow = true
    })
    self.mRebirthLabel:setAnchorPoint(cc.p(0.5, 1))
    self.mRebirthLabel:setPosition(cc.p(860, 89))
    self.mNode:addChild(self.mRebirthLabel)

end

function DisassembleNewScene:createChongZhuUi()
    self.mNode:removeAllChildren()

    -- 材料卡槽
    local btnMaterial = cc.Sprite:create("c_92.png")
    btnMaterial:setPosition(cc.p(860, 320))
    self.mNode:addChild(btnMaterial)

    local addImg = cc.Sprite:create("c_58.png")
    addImg:setPosition(cc.p(btnMaterial:getContentSize().width / 2, btnMaterial:getContentSize().height / 2))
    btnMaterial:addChild(addImg)

    ----------------
    -- 重生需要消耗的金币数量
    ----------------
    -- 钻石
    self.rebirthNeedDiamondLabel = ui.newLabel({
        text = string.format("{%s} 0", GetPlayerAttrImage(ResourcetypeSub.eDiamond)) ,
        font = _FONT_DEFAULT,
        size = 26,
        color = cc.c3b(255, 255, 255),
        needShadow = true
    })
    self.rebirthNeedDiamondLabel:setPosition(cc.p(860, 229))
    self.mNode:addChild(self.rebirthNeedDiamondLabel)

    -- 重生按钮及描述
    self.mBtnRebirth = ui.newButton({
        text = TR("重铸"),
        normalImage= "c_7.png",
        fontSize= 28,
--        textColor = ColorList.ccBtnText,
--        outlineColor = ColorList.ccBlack,
        clickAction= function(val, sender)
            self:requestRebirth()
        end
    })
    self.mBtnRebirth:setPosition(cc.p(860, 160))
    self.mNode:addChild(self.mBtnRebirth)

    local descBg = cc.Sprite:create("zh_6.png")
    descBg:setPosition(cc.p(860, 65))
    self.mNode:addChild(descBg)

    local descStr = TR("重铸将返还所有培养消耗")
    self.mRebirthLabel = ui.newLabel({text = descStr,
        font = _FONT_DEFAULT,
        size = 20,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        dimensions = cc.size(400, 60),
        needShadow = true
    })
    self.mRebirthLabel:setAnchorPoint(cc.p(0.5, 1))
    self.mRebirthLabel:setPosition(cc.p(860, 89))
    self.mNode:addChild(self.mRebirthLabel)
end


function DisassembleNewScene:MoveCard(index)
    if (self.mFuncTionType == funcitonTable.eLianhua and #self.mSelectList >= 4) or (self.mFuncTionType ==  funcitonTable.eRebirth and #self.mSelectList > 0) then
        ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("转化炉已满，请立刻转化吧~~")})
        return
    end

    if not index or (type(index) == "table" and #index == 0) or #self.mCellList == 0 then
        return
    end

    self.mIsAutoLianhua = nil

    --当是重生的时候要显示消耗
    if self.mFuncTionType == funcitonTable.eRebirth then
        local xiaohao = 0
        if self.mSelectType == typeTable.eHero then
            local rbTbl = HeroRebirthRelation.items[HeroModel.items[self.mCellList[index[1]].HeroModelId].quality] or {}
            local rbRow1 = rbTbl[self.mCellList[index[1]].Step] or rbTbl[table.max(rbTbl) or 20]
            xiaohao = rbRow1 and rbRow1.useDiamond or 0
            local step = self.mCellList[index[1]].RebornId and RebornLvModel.items[self.mCellList[index[1]].RebornId].rebornNum or 0
            local rbRow2 = rbTbl[step] or rbTbl[table.max(rbTbl) or 20]
            xiaohao = xiaohao + (rbRow2 and rbRow2.useDiamond or 0)
        elseif self.mSelectType == typeTable.eEquipment then
            xiaohao = EquipRebirthRelation.items[EquipModel.items[self.mCellList[index[1]].EquipModelId].quality][self.mCellList[index[1]].Step].useDiamond
        elseif self.mSelectType == typeTable.eZhenJue then
            xiaohao = ZhenjueRebirthRelation.items[ZhenjueModel.items[self.mCellList[index[1]].ModelId].colorLV].useDiamond
        elseif self.mSelectType == typeTable.eTreasure then
            xiaohao = TreasureRebirthRelation.items[TreasureModel.items[self.mCellList[index[1]].TreasureModelId].quality][self.mCellList[index[1]].Step].useDiamond
        elseif self.mSelectType == typeTable.ePet then
            local cellInfor    = self.mCellList[index[1]]
            local petModel     = cellInfor and PetModel.items[cellInfor.ModelId]
            --计算已点天赋对应消耗
            local treeNum      = (cellInfor and cellInfor.TotalNum or 0) - (cellInfor and cellInfor.CanUseTalNum or 0)
            local quiltyConfig = petModel and PetRebirthRelation.items[petModel.quality]
            local keysTab      = {}

            for k,v in pairs(quiltyConfig or {}) do
                table.insert(keysTab, k)
            end

            table.sort(keysTab, function(a, b)
                return a < b
                end)

            local useTreeNum = 0
            for _,v in ipairs(keysTab) do
                if v > treeNum then
                    break
                end
                useTreeNum = v
            end

            diamond = (useTreeNum == 0 or not quiltyConfig or not quiltyConfig[useTreeNum]) and 0 or quiltyConfig[useTreeNum].useDiamond
            temp    = i
            xiaohao = diamond
        elseif self.mSelectType == typeTable.eGodIndiaBig then
            local cellInfor = self.mCellList[index[1]]
            local model     = GodindiaBigModel.items[cellInfor.ModelId]
            local talList   = splitStrBySep(cellInfor.TalIDStr, ",")
            local quality   = model.quality
            xiaohao = GodindiaRebirthRelation.items[quality][#talList].useDiamond
        end

        if self.rebirthNeedDiamondLabel then
            self.rebirthNeedDiamondLabel:setString(string.format("{%s} %d", GetPlayerAttrImage(ResourcetypeSub.eDiamond),xiaohao))
        end

        self.mRebirthCharge = xiaohao
    end

    local takenByIndex, touchedIndices = {}, {}
    for i = 1, #index do
        local rowIndex = index[i]
        local source = self.mCellList[rowIndex]
        if source then
        local selected = clone(source)
        selected.Num = 1
        if not takenByIndex[rowIndex] then
            touchedIndices[#touchedIndices + 1] = rowIndex
            takenByIndex[rowIndex] = 0
        end
        takenByIndex[rowIndex] = takenByIndex[rowIndex] + 1

        local positionX, positionY = 50 + (90 + 27) * (((rowIndex - 1) % 12) % pageRow), 320 - 120 * (math.ceil(((rowIndex - 1) % 12 + 1) / pageRow) - 1)
        local a,b = self.pageView:getPosition()
        local currentPosition = cc.p(positionX + a, positionY + b)
        local modelId = selected.HeroModelId or selected.EquipModelId or selected.TreasureModelId or selected.ModelId

        local card = createCardNode({
            resourceTypeSub = math.floor(modelId / 10000),
            modelId = modelId,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eHeroRace, self.mFuncTionType ==  funcitonTable.eRebirth and CardShowAttr.eLevel or CardShowAttr.eLevel,self.mFuncTionType ==  funcitonTable.eRebirth and CardShowAttr.eStep or nil},
            isTouch = true,
            instanceData = selected,
            callFunc = function(cardNode, data)
                        cardNode:setNewTouchEnabled(false)

                        local moveAction = cc.MoveTo:create(0.5, cc.p(270 , 245))
                        local scaleAction = cc.ScaleBy:create(0.5, 0.1, 0.1)
                        local spawn = cc.Spawn:create(moveAction, scaleAction)

                        self.mMoveIndex = self.mMoveIndex - 1
                        local temp = {}
                        local idx = 0
                        for i ,v in pairs(self.mSelectList) do
                            if v.index ==  cardNode:getTag() then
                                temp = v
                                idx = i
                                break
                            end
                        end
                        local restored = false
                        if temp.data and temp.data.Id then
                            for _, row in ipairs(self.mCellList) do
                                if row.Id == temp.data.Id then
                                    row.Num = math.max(1, tonumber(row.Num) or 1) + 1
                                    restored = true
                                    break
                                end
                            end
                        end
                        if not restored and temp.data then
                            table.insert(self.mCellList, temp.data)
                            local sort = self.mSortType == 0 and 1 or 0
                            self:sortByType(sort)
                        end
                        if idx > 0 then
                            table.remove(self.mSelectList, idx)
                        end
                        table.insert(self.mLeftPos, cardNode:getTag())
                        self.pageView:reloadData(nil, true)

                        local actionArray = {}
                        table.insert(actionArray, spawn)
                        table.insert(actionArray, cc.CallFunc:create(function()
                            cardNode:removeFromParent()
                        end))
                        cardNode:runAction(cc.Sequence:create(actionArray))

                        --重生的时候移除钻石消耗
                        if self.mFuncTionType == funcitonTable.eRebirth then

                            if self.rebirthNeedDiamondLabel then
                                self.rebirthNeedDiamondLabel:setString(string.format("{%s} 0",GetPlayerAttrImage(ResourcetypeSub.eDiamond)))
                            end

                            self.mRebirthCharge = 0
                        end
            end

        })
        self.mNode:addChild(card, 1)
        card:setTag(self.mLeftPos[1])
        card:setPosition(currentPosition)
        local point = self.mFuncTionType == funcitonTable.eRebirth and cc.p(860, 320) or cc.p(self.mPosList[self.mLeftPos[1]].x , self.mPosList[self.mLeftPos[1]].y)
        local actionArray = {}
        local moveAction = cc.MoveTo:create(0.5, point)
        table.insert(actionArray,moveAction)
        table.insert(actionArray,cc.CallFunc:create(function()
            card:setNewTouchEnabled(true)
        end))
        card:setNewTouchEnabled(false)

        local temp ={}
        temp.index = self.mLeftPos[1]
        temp.data = selected
        table.insert(self.mSelectList, temp)
        table.remove(self.mLeftPos, 1)
        self.mMoveIndex = self.mMoveIndex + 1
        card:runAction(cc.Sequence:create(actionArray))
        end
    end

    if #touchedIndices > 0 then
        table.sort(touchedIndices, function(a, b) return a > b end)
        for _, rowIndex in ipairs(touchedIndices) do
            local row = self.mCellList[rowIndex]
            if row then
                local remaining = math.max(1, tonumber(row.Num) or 1) - (takenByIndex[rowIndex] or 1)
                if remaining > 0 then
                    row.Num = remaining
                else
                    table.remove(self.mCellList, rowIndex)
                end
            end
        end
        self.pageView:reloadData(nil, true)
    end

end

function DisassembleNewScene:moveCardByNum(index,cardInfor,count)
    if (self.mFuncTionType == funcitonTable.eLianhua and #self.mSelectList >= 4) or (self.mFuncTionType ==  funcitonTable.eRebirth and #self.mSelectList > 0) then
        ui.showFlashView({text = TR("转化炉已满，请立刻转化吧~~")})
        return
    end
    if not index or (type(index) == "table" and #index == 0) or #self.mCellList == 0 then
        return
    end
    self.mIsAutoLianhua = nil

    local positionX, positionY = 50 + (90 + 27) * (((index - 1) % 12) % pageRow), 320 - 120 * (math.ceil(((index - 1) % 12 + 1) / pageRow) - 1)
    local a,b = self.pageView:getPosition()
    local currentPosition = cc.p(positionX + a, positionY + b)
    local modelId = self.mCellList[index].GoodsModelId
    for m = 1, count do
        local card ,cardIn = createCardNode({
            resourceTypeSub = math.floor(modelId / 10000),
            modelId = modelId,
            num = 1,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum},
            isTouch = true,
            instanceData = self.mCellList[index],
            callFunc = function(cardNode, data)
--               local tempindex = self.mSortType == 0 and (#self.mCellList - index + 1) or index
                cardNode:setNewTouchEnabled(false)

                local moveAction = cc.MoveTo:create(0.5, cc.p(270 , 245))
                local scaleAction = cc.ScaleBy:create(0.5, 0.1, 0.1)
                local spawn = cc.Spawn:create(moveAction, scaleAction)

                self.mMoveIndex = self.mMoveIndex - 1
                local temp = {}
                local idx = 0
                for i ,v in pairs(self.mSelectList) do
                    if v.index ==  cardNode:getTag() then
                        temp = v
                        idx = i
                        break
                    end
                end
                table.remove(self.mSelectList, idx)
                table.insert(self.mLeftPos, cardNode:getTag())

                local isFind = false
                local tempIndex = 0
                for i,v in pairs(self.mCellList) do
                    if v.Id == temp.data.Id then
                        isFind = true
                        tempIndex = i
                        break
                    end
                end
                if isFind then
                    self.mCellList[tempIndex].Num = self.mCellList[tempIndex].Num + 1
                    self.pageView:reloadData(nil, true)
                else
                    table.insert(self.mCellList, temp.data)

                    local sort = self.mSortType == 0 and 1 or 0
                    self:sortByType(sort)
                    self.pageView:reloadData(nil, true)
                end

                local actionArray = {}
                table.insert(actionArray, spawn)
                table.insert(actionArray, cc.CallFunc:create(function()
                    cardNode:removeFromParent()
                end))
                cardNode:runAction(cc.Sequence:create(actionArray))

            end

        })
        cardIn[CardShowAttr.eNum].label:setString(1)
        self.mNode:addChild(card, 1)
        card:setTag(self.mLeftPos[1])
        card:setPosition(currentPosition)
        local point = cc.p(self.mPosList[self.mLeftPos[1]].x , self.mPosList[self.mLeftPos[1]].y)
        local actionArray = {}
        local moveAction = cc.MoveTo:create(0.5, point)
        table.insert(actionArray,moveAction)
        table.insert(actionArray,cc.CallFunc:create(function()
            card:setNewTouchEnabled(true)
        end))
        card:setNewTouchEnabled(false)


        local temp ={}
        temp.index = self.mLeftPos[1]
        temp.data =  self.mCellList[index]

        table.insert(self.mSelectList, temp)
        table.remove(self.mLeftPos, 1)
        self.mMoveIndex = self.mMoveIndex + 1

        if self.mCellList[index].Num == 1 then
            table.remove(self.mCellList, index < #self.mCellList and index or #self.mCellList)
        else
            self.mCellList[index].Num = self.mCellList[index].Num - 1
        end
        self.pageView:reloadData(nil, true)

        card:runAction(cc.Sequence:create(actionArray))
    end

end

function DisassembleNewScene:sortByType(type)
    table.sort(self.mCellList,function(n1, n2)
        local table1 = {}
        local table2 = {}
        local modelId1 = 0
        local modelId2 = 0
        if self.mSelectType == typeTable.eHero then
            table1 = HeroModel.items[n1.HeroModelId]
            table2 = HeroModel.items[n2.HeroModelId]
            modelId1 = n1.HeroModelId
            modelId2 = n2.HeroModelId
        elseif self.mSelectType == typeTable.eEquipment then
            table1 = EquipModel.items[n1.EquipModelId]
            table2 = EquipModel.items[n2.EquipModelId]
            modelId1 = n1.EquipModelId
            modelId2 = n2.EquipModelId
        elseif self.mSelectType == typeTable.eTreasure  then
            table1 = TreasureModel.items[n1.TreasureModelId]
            table2 = TreasureModel.items[n2.TreasureModelId]
            modelId1 = n1.TreasureModelId
            modelId2 = n2.TreasureModelId
        elseif self.mSelectType == typeTable.eZhenJue then
            table1 = ZhenjueModel.items[n1.ModelId]
            table2 = ZhenjueModel.items[n2.ModelId]
            modelId1 = n1.ModelId
            modelId2 = n2.ModelId
        elseif self.mSelectType == typeTable.eWarfareArms then
            table1 = GoodsModel.items[n1.GoodsModelId]
            table2 = GoodsModel.items[n2.GoodsModelId]
            modelId1 = n1.GoodsModelId
            modelId2 = n2.GoodsModelId
        elseif self.mSelectType == typeTable.ePet then
            modelId1 = n1.ModelId
            modelId2 = n2.ModelId
            table1.quality = 1
            table2.quality = 1
        elseif self.mSelectType == typeTable.eGodIndiaBig then
            modelId1 = n1.ModelId
            modelId2 = n2.ModelId
            table1 = GodindiaBigModel.items[modelId1]
            table2 = GodindiaBigModel.items[modelId2]
        end

        local q1 = (table1 and table1.quality) or 0
        local q2 = (table2 and table2.quality) or 0
        if q1 == q2 then
            if type == 1 then
                return (modelId1 or 0) > (modelId2 or 0)
            else
                return (modelId1 or 0) < (modelId2 or 0)
            end
        else
            if type == 1 then
                return q1 > q2
            else
                return q1 < q2
            end
        end
    end)
end

function DisassembleNewScene:getTypeByModelID(modeleID)
    if modeleID > 1000000 then
        return math.floor(modeleID / 10000)
    else
        return math.floor(modeleID / 100)
    end

end

function DisassembleNewScene:requestLianhua()
    if #self.mSelectList <=0 then
        ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("请选择转化材料！")})
        return
    end

    self.mTempHeroList = {}
    self.mTempEquipmentList = {}
    self.mTempTreasreList = {}
    self.mWarfareSpiritIdList = {}
    self.mTempZhenJueList = {}
    self.mTempPetList = {}

    local warfareCount = {}
    local warfare = {}
    local heroIdList = {}
    local equipmentIdList = {}
    local treasureIdList = {}
    local zhenJueIdList = {}
    local petIdList = {}

    for i ,v in pairs(self.mSelectList) do
        local qty = self.mIsAutoLianhua and math.max(1, tonumber(v.data.Num) or 1) or 1
        local idEntry = qty > 1 and { Id = v.data.Id, Num = qty } or v.data.Id
        if v.data.HeroModelId then
            table.insert(heroIdList, idEntry)
            table.insert(self.mTempHeroList, v.data)
        elseif v.data.EquipModelId then
            table.insert(equipmentIdList, idEntry)
            table.insert(self.mTempEquipmentList, v.data)
        elseif v.data.TreasureModelId then
            table.insert(treasureIdList, idEntry)
            table.insert(self.mTempTreasreList, v.data)
        elseif v.data.GoodsModelId then
            if self.mIsAutoLianhua then
                if not warfare[v.data.Id] then
                    warfare[v.data.Id] = {}
                    warfare[v.data.Id].count = v.data.Num
                else
                    warfare[v.data.Id].count = warfare[v.data.Id].count + v.data.Num
                end
            else
                if not warfare[v.data.Id] then
                    warfare[v.data.Id] = {}
                    warfare[v.data.Id].count = 0
                end
                warfare[v.data.Id].count = warfare[v.data.Id].count + 1
            end
        elseif v.data.ModelId then
            if v.data.Layer then -- 宠物才有该字段
                table.insert(petIdList, idEntry)
                table.insert(self.mTempPetList, v.data)
            else
                table.insert(zhenJueIdList, idEntry)
                table.insert(self.mTempZhenJueList, v.data)
            end
        end
    end

    for i, v in pairs(warfare) do
        table.insert(self.mWarfareSpiritIdList, i)
        table.insert(warfareCount, v.count)
    end

    --紫色资质的物品做出提示
    local havewaring = false
    --名字
    local nameList = {}
    for i,v in pairs(self.mTempHeroList) do
        local hm = HeroModel and HeroModel.items and HeroModel.items[v.HeroModelId]
        local qm = hm and QualityModel and QualityModel.items and QualityModel.items[hm.quality]
        if qm and (tonumber(qm.colorLV) or 0) > 4 then
            havewaring = true
            table.insert(nameList, hm.name or "")
        end
    end
    for i,v in pairs(self.mTempEquipmentList) do
        local em = EquipModel and EquipModel.items and EquipModel.items[v.EquipModelId]
        local qm = em and QualityModel and QualityModel.items and QualityModel.items[em.quality]
        if qm and (tonumber(qm.colorLV) or 0) > 4 then
            havewaring = true
            table.insert(nameList, em.name or "")
        end
    end
    for i,v in pairs(self.mTempTreasreList) do
        local tm = TreasureModel and TreasureModel.items and TreasureModel.items[v.TreasureModelId]
        local qm = tm and QualityModel and QualityModel.items and QualityModel.items[tm.quality]
        if qm and (tonumber(qm.colorLV) or 0) > 4 then
            havewaring = true
            table.insert(nameList, tm.name or "")
        end
    end
    for i,v in pairs(self.mTempZhenJueList) do
        local zm = ZhenjueModel and ZhenjueModel.items and ZhenjueModel.items[v.ModelId]
        if zm and (tonumber(zm.colorLV) or 0) > 4 then
            havewaring = true
            table.insert(nameList, zm.name or "")
        end
    end
    for i,v in pairs(self.mTempPetList) do
        local pm = PetModel and PetModel.items and PetModel.items[v.ModelId]
        if pm and (tonumber(pm.valueLv) or 0) > 4 then
            havewaring = true
            table.insert(nameList, pm.name or "")
        end
    end


    local function dispatchRefineRequests()
        local sent = false
        if #self.mTempHeroList > 0 then
            sent = true
            HttpRequest("Hero", "HeroRefine", {heroIdList}, handler(self, self.responseLianHua))
        end
        if #self.mTempEquipmentList > 0 then
            sent = true
            HttpRequest("Equip", "EquipRefine", {equipmentIdList}, handler(self, self.responseLianHua))
        end
        if #self.mTempTreasreList > 0 then
            sent = true
            HttpRequest("Treasure", "TreasureRefine", {treasureIdList}, handler(self, self.responseLianHua))
        end
        if #self.mTempZhenJueList > 0 then
            sent = true
            HttpRequest("Zhenjue", "ZhenjueRefine", {zhenJueIdList}, handler(self, self.responseLianHua))
        end
        if self.mWarfareSpiritIdList[1] and #self.mWarfareSpiritIdList[1] > 0 then
            sent = true
            HttpRequest("Warfarespirit", "DecomposeWarfarcerest", {self.mWarfareSpiritIdList, warfareCount}, handler(self, self.responseLianHua))
        end
        if #self.mTempPetList > 0 then
            sent = true
            HttpRequest("Pet", "PetRefine", {petIdList}, handler(self, self.responseLianHua))
        end
        if sent then
            LoadingWait:begin(self)
        else
            if self.mIsAutoLianhua then
                self.mSelectList = {}
            end
            self.mIsAutoLianhua = nil
        end
    end

    if havewaring == true then
        --你要转化的是紫色装备（宝物）"xxxx"，紫色装备（宝物）属性强大，确定要转化吗
        local string
        local name = ""
        for i ,v in pairs(nameList) do
            name = i <# nameList and name..v.."," or name..v
        end

        if #self.mTempHeroList > 0 then
            string = TR("你要转化的是5星人物").."{ff7a00}“"
            string = string..name.."”{000000}，"..TR("可用于同名人物的突破，确定要转化吗？")
        elseif #self.mTempEquipmentList > 0 then
            string = TR("你要转化的是橙色装备").."{ff7a00}“"
            string = string..name.."”{000000}，"..TR("可用于同名装备的升阶，确定要转化吗？")
        elseif #self.mTempTreasreList > 0 then
            string = TR("你要转化的是宝物").."{ff7a00}“"
            string = string..name.."”{000000}，"..TR("宝物属性强大，确定要转化吗？")
        elseif #self.mTempZhenJueList > 0 then
            string = TR("你要转化的是妖魂").."{ff7a00}“"
            string = string..name.."”{000000}，"..TR("妖魂属性强大，确定要转化吗？")
        elseif #self.mTempPetList > 0 then
            string = TR("你要转化的是宠物").."{ff7a00}“"
            string = string..name.."”{000000}，"..TR("宠物属性强大，确定要转化吗？")
        end

        local messageBox = require("Common.MessageBoxLayer").new({
            --        title = "cj_003.png"
            bgImage = "c_43.png",
            closeBtnImage = "",
            title = TR("提示"),
            leftBtnTitle = TR("取消"),
            rightBtnTitle = TR("确定"),
            content = string,
            leftBtnCallback = function(target)
                if self.mIsAutoLianhua then
                    self.mSelectList = {}
                    self.mIsAutoLianhua = nil
                end
                if target and not tolua.isnull(target) then
                    target:removeFromParent(true)
                end
            end,
            rightBtnCallback = function(target)
                dispatchRefineRequests()
                if target and not tolua.isnull(target) then
                    target:removeFromParent(true)
                end
            end
        })
        cc.Director:getInstance():getRunningScene():addChild(messageBox)
        return
    end

    dispatchRefineRequests()
end

function DisassembleNewScene:responseLianHua(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        -- Universal Stack: HttpClient already merged Avatar delta (Num decrement / Num<=0 delete).
        -- Never blindly delete rows by Id here, or surviving stacks (e.g. Num 100 -> 99) vanish from UI!
        if #self.mTempHeroList > 0 then
            self:getHeroInitData(funcitonTable.eLianhua)
            self:getHeroInitData(funcitonTable.eRebirth)
        end

        if #self.mTempEquipmentList > 0 then
            self:getEquipmentInitData()
        end

        if #self.mTempTreasreList > 0 then
            self:getTreasureInitdata(funcitonTable.eLianhua)
            self:getTreasureInitdata(funcitonTable.eRebirth)
        end

        if #self.mWarfareSpiritIdList > 0 then
            self:getWarfareArmsData()
        end

        if #self.mTempZhenJueList > 0 then
            self:getZhenJueData(funcitonTable.eLianhua)
            self:getZhenJueData(funcitonTable.eRebirth)
        end

        if #self.mTempPetList > 0 then
            self:getPetInitData(funcitonTable.eLianhua)
            self:getPetInitData(funcitonTable.eRebirth)
        end

        --播放音效
        playEffect("sound_chongsheng.mp3")

        local callFunc = function()

            if self.mTransformBtn then
                self.mTransformBtn:setTouchEnabled(true)
            end

            if self.mLockLayer then
                self.mLockLayer:removeFromParent()
                self.mLockLayer = nil
            end

        --刷新钻石等数据
            self.commonBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eHeroCoin, ResourcetypeSub.eGold})
            --奖励列表
            self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("转化成功"),
                closeBtnImage = "c_15.png",
                middleBtnTitle = TR("确定"),
                middleBtnCallback = function(target)
                    --- 新手引导逻辑
                    local otherGuideId = GuideMng:getOtherGuideId()
                    if otherGuideId then
                        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                        if eventId == 2083 then -- 箭头指向转化成功界面的转化按钮
                            self:nextStep(eventId, otherGuideId)
                        end
                    end
                    --- 新手引导逻辑结束

                    self.mMessageBoxLayer:removeFromParent()
                    self.mMessageBoxLayer = nil
                end,

                DIYUiCallback = function(target,BgSprite,mBgSize)
                end
            })
            self:addChild(self.mMessageBoxLayer)
            self.mMessageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList, TR("转化成功，获得以下奖励"))

            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 2082 then -- 箭头指向“转化”按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            --移除卡牌 魔术4是最多4张卡牌
            for i = 1, 4 do
                if self.mNode:getChildByTag(i) then
                    self.mNode:removeChildByTag(i, true)
                end
            end
            self.mCellList = self:getData()
            self:sortByType(self.mSortType == 0 and 1 or 0)
            if self.pageView then
                self.pageView:reloadData(nil, true)
            end

            --清空充值当前数据
            --移动记录idx
            self.mMoveIndex = 1
            --需要炼化的列表
            self.mSelectList = {}
            --记录剩余位置
            self.mLeftPos = {1,2,3,4}
        end

        local positionList ={}

        for i ,v in pairs({1,2,3,4}) do
            local isfind = false
            for j, v2 in pairs(self.mLeftPos) do
                if v==v2 then
                    isfind = true
                    break
                end
            end
            if isfind == false then
                table.insert(positionList, v)
            end
        end

        local callFuncRan = false
        local function safeCallFunc()
            if callFuncRan then return end
            callFuncRan = true
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:setVisible(true)
            end
            callFunc()
        end

        if not self.mIsAutoLianhua and #positionList > 0 then
            if self.mTransformBtn and not tolua.isnull(self.mTransformBtn) then
                self.mTransformBtn:setTouchEnabled(false)
            end
            if self.mLockLayer and not tolua.isnull(self.mLockLayer) then
                self.mLockLayer:removeFromParent()
            end
            self.mLockLayer = require("Common.ModalColorLayer").new({
                bgImage = "",
                color4B = cc.c4b(0, 0, 0, 0),
                closeBtnImage = ""
            })
            self:addChild(self.mLockLayer)
            if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
                self.mGuideLayer:setVisible(false)
            end

            for i, v in ipairs(positionList) do
               local effect = ui.newEffect({
                   parent = self.mNode,
                   effectName = "effect_ui_zhuanhua",
                   position = cc.p(self.mPosList[v].x , self.mPosList[v].y),
                   loop = false,
                   completeListener = function()
                       if i == #positionList then
                           safeCallFunc()
                       end
                   end,
                   endRelease = true,
                })
               if effect and not tolua.isnull(effect) then
                   effect:setLocalZOrder(1)
               end
            end
            -- Safety fallback so mLockLayer / mTransformBtn can NEVER deadlock if Spine effect fails to complete
            self:runAction(cc.Sequence:create({
                cc.DelayTime:create(1.8),
                cc.CallFunc:create(function()
                    if not tolua.isnull(self) then
                        safeCallFunc()
                    end
                end)
            }))
        else
            safeCallFunc()
        end
    else
        if self.mIsAutoLianhua then 
            self.mSelectList = {}
        end
    end

    --移除一键炼化标识
    self.mIsAutoLianhua = nil

end

function DisassembleNewScene:requestRebirth()
    if #self.mSelectList <=0 then
        ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("请选择转化材料！")})
        return
    end

    self.mTempHeroList = {}
    self.mTempEquipmentList = {}
    self.mTempTreasreList = {}
    self.mTempPetList = {}
    self.mTempZhenJueList = {}
    self.mTeamGodIndiaBigList = {}

    local idList = 0
    for i ,v in pairs(self.mSelectList) do
        idList = v.data.Id
        if v.data.HeroModelId then
            table.insert(self.mTempHeroList, v.data)
        elseif v.data.EquipModelId then
            table.insert(self.mTempEquipmentList, v.data)
        elseif v.data.TreasureModelId then
            table.insert(self.mTempTreasreList, v.data)
        elseif math.floor(v.data.ModelId / 10000) == ResourcetypeSub.ePet then
            table.insert(self.mTempPetList, v.data)
        elseif math.floor(v.data.ModelId / 10000) == ResourcetypeSub.eNewZhenJue then
            table.insert(self.mTempZhenJueList, v.data)
        elseif math.floor(v.data.ModelId / 10000) == ResourcetypeSub.eGodIndiaBig then
            table.insert(self.mTeamGodIndiaBigList, v.data)
        end
    end

    --钻石是否足够的判断
    if self.mRebirthCharge then
        if self.mRebirthCharge > NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) then
            --todo
            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("钻石不足！")})
            return
        end
    end

    LoadingWait:begin(self)
    if #self.mTempHeroList >0 then
        HttpRequest("Hero", "HeroRebirth", {idList}, handler(self, self.responseRebirth))
    elseif #self.mTempEquipmentList > 0 then
        HttpRequest("Equip", "EquipRebirth", {idList}, handler(self, self.responseRebirth))
    elseif #self.mTempTreasreList > 0 then
        HttpRequest("Treasure", "TreasureRebirth", {idList}, handler(self, self.responseRebirth))
    elseif #self.mTempPetList > 0 then
        HttpRequest("Pet", "PetRebirth", {idList}, handler(self, self.responseRebirth))
    elseif #self.mTempZhenJueList > 0 then
        HttpRequest("Zhenjue", "ZhenjueRebirth", {idList}, handler(self, self.responseRebirth))
    elseif #self.mTeamGodIndiaBigList > 0 then
        HttpRequest("GodindiaBig", "Rebirth", {idList}, handler(self, self.responseRebirth))
    end
end

function DisassembleNewScene:responseRebirth(event)
    dump(event, "event")
    LoadingWait:ends()
    if event and event.Status == 0 then
        --修改缓存
        if event.Value.HeroInfo then
            NetworkResData:modifyHeroItem(event.Value.HeroInfo)
            --重新获取学员数据
            self:getHeroInitData(funcitonTable.eLianhua)
            self:getHeroInitData(funcitonTable.eRebirth)
        end
        if event.Value.EquipInfo then
            NetworkResData:modifyEquipItem(event.Value.EquipInfo)
            --重新获取装备数据
            self:getEquipmentInitData()
        end
        if event.Value.TreasureInfo then
            NetworkResData:modifyTreasureItem(event.Value.TreasureInfo)
            --重新获取宝物数据
            self:getTreasureInitdata(funcitonTable.eLianhua)
            self:getTreasureInitdata(funcitonTable.eRebirth)
        end

        if event.Value.PetInfo then
            -- Universal Stack: HttpClient already merged Avatar.ModPet/AddPet/DelPet; never delete Pet here
            self:getPetInitData(funcitonTable.eLianhua)
            self:getPetInitData(funcitonTable.eRebirth)
        end

        if event.Value.ZhenjueInfo then
            NetworkResData:modifyZhenJueInfo(event.Value.ZhenjueInfo)
            -- 重新获取阵决的信息
            self:getZhenJueData(funcitonTable.eLianhua)
            self:getZhenJueData(funcitonTable.eRebirth)
        end

        if event.Value.GodindiaBig then
            NetworkResData:modifyGodindiaBig(event.Value.GodindiaBig)
            self:getGodIndiaBigInitData(funcitonTable.eRebirth)
        end

        --清空数据
        self.mSelectList = {}
        self.mLeftPos = {1,2,3,4}

        --播放音效
        playEffect("sound_chongsheng.mp3")

        local callFunc = function()
            if self.mBtnRebirth then
                self.mBtnRebirth:setTouchEnabled(true)
            end

            if self.mLockLayer then
                self.mLockLayer:removeFromParent()
                self.mLockLayer = nil
            end
            --刷新钻石等数据
            self.commonBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eHeroCoin, ResourcetypeSub.eGold})
            --奖励列表
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("重生成功"),
                closeBtnImage = "c_15.png",
                middleBtnTitle = TR("确定"),
                DIYUiCallback = function(target,BgSprite,mBgSize)
                end
            })
            self:addChild(messageBoxLayer)
            local temp  = {}
            temp.HeroInfo = event.Value.HeroInfo
            temp.EquipInfo = event.Value.EquipInfo
            temp.TreasureInfo = event.Value.TreasureInfo
            temp.Pet = event.Value.PetInfo
            temp.Zhenjue = event.Value.ZhenjueInfo
            messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList, TR("重生成功，获得以下奖励"),temp)

            --移除卡牌 魔术4是最多4张卡牌
            for i = 1, 4 do
                if self.mNode:getChildByTag(i) then
                    self.mNode:removeChildByTag(i, true)
                end
            end
            self.mCellList = self:getData()
            self:sortByType(self.mSortType == 0 and 1 or 0)
            if self.pageView then
                self.pageView:reloadData(nil, true)
            end
        end

        local callFuncRan = false
        local function safeRebirthCallFunc()
            if callFuncRan then return end
            callFuncRan = true
            callFunc()
        end

        if self.mBtnRebirth and not tolua.isnull(self.mBtnRebirth) then
            self.mBtnRebirth:setTouchEnabled(false)
        end
        if self.mLockLayer and not tolua.isnull(self.mLockLayer) then
            self.mLockLayer:removeFromParent()
        end
        self.mLockLayer = require("Common.ModalColorLayer").new({
            bgImage = "",
            color4B = cc.c4b(0, 0, 0, 0),
            closeBtnImage = ""
        })
        self:addChild(self.mLockLayer)

        local effect = ui.newEffect({
            parent = self.mNode,
            effectName = "effect_ui_zhuanhua",
            position = cc.p(860, 320),
            loop = false,
            completeListener = safeRebirthCallFunc,
            endRelease = true,
        })
        if effect and not tolua.isnull(effect) then
            effect:setLocalZOrder(1)
        end
        self:runAction(cc.Sequence:create({
            cc.DelayTime:create(1.8),
            cc.CallFunc:create(function()
                if not tolua.isnull(self) then
                    safeRebirthCallFunc()
                end
            end)
        }))
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function DisassembleNewScene:correctGuideEventId()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        local newEventId = eventId

        if eventId == 2082 then -- 箭头指向“转化”按钮
            newEventId = 2081
        elseif eventId == 2083 -- 箭头指向转化成功界面的确定按钮
                or eventId == 209 then -- 进入炼化页，无箭头提示
            newEventId = 210
        end
        if newEventId ~= eventId then
            GuideMng:setGuideOrdinalByEventId(otherGuideId, newEventId)
        end
    end
end

--- 执行该页面当前的引导步骤
function DisassembleNewScene:executeGuide()
    local function createGuideLayer(parent, eventId)
        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end

        self.mGuideLayer = require("Guide.GuideLayer").new({
            eventID = eventId,
            getCrystalRectCb = handler(self, self.getGuideCrystalRect),
            getClickRectCb = handler(self, self.getClickRect),
            nextStepCb = handler(self, self.nextStep),
        })
        self.mGuideLayer:setPosition(cc.p(0, 0))
        parent:addChild(self.mGuideLayer)
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 2081 -- 箭头指向“一键放入”按钮
                or eventId == 2082 -- 箭头指向“转化”按钮
                or eventId == 2083 -- 箭头指向转化成功界面的确定按钮
                or eventId == 209 -- 进入炼化页，无箭头提示
                or eventId == 210 then -- 箭头指向神秘商店按钮
            if eventId == 2083 then -- 箭头指向转化成功界面的确定按钮
                if self.mMessageBoxLayer then
                    createGuideLayer(self.mMessageBoxLayer, eventId)
                    return
                end
            else
                createGuideLayer(self, eventId)
                return
            end
            return
        end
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
function DisassembleNewScene:getGuideCrystalRect(eventId)
    if eventId == 2081 then -- 箭头指向“一键放入”按钮
        return getControlWorldSpaceRect(self.mOneKeyAddBtn)
    elseif eventId == 2082 then -- 箭头指向“转化”按钮
        return getControlWorldSpaceRect(self.mTransformBtn)
    elseif eventId == 2083 then -- 箭头指向转化成功界面的转化按钮
        local tempList = self.mMessageBoxLayer.mBbtnInfoList
        local tempCount = tempList and #tempList or 0
        if tempCount > 0 then
            return getControlWorldSpaceRect(tempList[#tempList].button)
        end
    elseif eventId == 209 then -- 进入炼化页，无箭头提示
        -- Todo
    elseif eventId == 210 then -- 箭头指向神秘商店按钮
        return getControlWorldSpaceRect(self.mMysteriousStoreBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function DisassembleNewScene:getClickRect(eventId)
    if eventId == 2081 then -- 箭头指向“一键放入”按钮
        return getControlWorldSpaceRect(self.mOneKeyAddBtn)
    elseif eventId == 2082 then -- 箭头指向“转化”按钮
        return getControlWorldSpaceRect(self.mTransformBtn)
    elseif eventId == 2083 then -- 箭头指向转化成功界面的转化按钮
        local tempList = self.mMessageBoxLayer.mBbtnInfoList
        local tempCount = tempList and #tempList or 0
        if tempCount > 0 then
            return getControlWorldSpaceRect(tempList[#tempList].button)
        end
    elseif eventId == 209 then -- 进入炼化页，无箭头提示
        -- Todo
    elseif eventId == 210 then -- 箭头指向神秘商店按钮
        return getControlWorldSpaceRect(self.mMysteriousStoreBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function DisassembleNewScene:nextStep(eventId, guideId)
    if eventId == 2081 -- 箭头指向“一键放入”按钮
            or eventId == 2082 -- 箭头指向“转化”按钮
            or eventId == 2083 -- 箭头指向转化成功界面的转化按钮
            or eventId == 209 -- 进入炼化页，无箭头提示
            or eventId == 210 then -- 箭头指向神秘商店按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return DisassembleNewScene
