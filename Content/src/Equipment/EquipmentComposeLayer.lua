--[[
    文件名：EquipmentComposeLayer
	描述：装备合成
	创建人：黄涛（大）
	创建时间：2015.03.23
-- ]]
--每页显示的行数

require("Config.EquipColorRelation")
local pageRow = 4
local pageColumn = 3

local EquipmentComposeLayer = class("EquipmentComposeLayer", function()
    return cc.Node:create()
end)

--[[
--parent:合成界面的父节点
  selectType:  1 装备  2 宝物   3  宝石 4宠物
-- ]]
local selectType = {
    eEquipment = 1,
    eTreasure = 2,
    eGemstone = 3,
    -- ePet  = 4,
}

function EquipmentComposeLayer:ctor(pargrams)
    self.mParent = pargrams.parent

    self.mType = pargrams and pargrams.selectType
    if not self.mType then
        if NetworkResData:getRedDotInfoById(ModuleSub.eEquipCompare) == 1 then
            self.mType = selectType.eEquipment
        elseif NetworkResData:getRedDotInfoById(ModuleSub.eTreasureCompare) == 1 then
            self.mType = selectType.eTreasure
        elseif NetworkResData:getRedDotInfoById(ModuleSub.eGemCompose) == 1 then
            self.mType = selectType.eGemstone
        else
            self.mType = selectType.eEquipment
        end
    end

    self:registerScriptHandler(function(event)
        if "enter" == event then
--            self:onEnterTransitionFinish()
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            self:onEnterTransitionFinish()
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)

    self.mBgSize = pargrams.nodeSize

    self.mCellList = {}

    --选中的装备
    self.mSelectEquipment = {}
    --装备数据
    self.mEquipmentList = {}
    --宝物数据
    self.mTreasureList = {}
    --宝石数据
    self.mGemStoneList = {}
    --宠物数据
    self.mPetList  = {}
end

function EquipmentComposeLayer:resettingData()
    --选中的装备
    self.mSelectEquipment = {}

    if self.mType == selectType.eEquipment then
        self.mResourceType = ResourcetypeSub.eWeapon
        self.mTempTable =  EquipModel.items
        self.mPosList = {
            [1] = { x = 800, y = 430 },
            [2] = { x = 670, y = 330 },
            [3] = { x = 930, y = 330 },
            [4] = { x = 710, y = 200 },
            [5] = { x = 880, y = 200 },
        }
    elseif self.mType == selectType.eTreasure then
        self.mResourceType = ResourcetypeSub.eBook
        self.mTempTable = TreasureModel.items
        self.mPosList = {
            [1] = { x = 800, y = 430 },
            [2] = { x = 670, y = 330 },
            [3] = { x = 930, y = 330 },
            [4] = { x = 710, y = 200 },
            [5] = { x = 880, y = 200 },
        }
    elseif self.mType == selectType.eGemstone then
        self.mResourceType = ResourcetypeSub.eGem
        self.mTempTable = GemModel.items
        self.mPosList = {
            [1] = { x = 670, y = 330 },
            [2] = { x = 930, y = 330 },
            [3] = { x = 710, y = 200 },
            [4] = { x = 880, y = 200 },
        }
    end
    --记录剩余位置
    self.mLeftPos = {}
    for i = 1, #self.mPosList do
        table.insert(self.mLeftPos, i)
    end
    --移除卡牌 魔术5是最多5张卡牌
    for i = 1, 5 do
        if self.mNode:getChildByTag(i) then
            self.mNode:removeChildByTag(i, true)
        end
    end
    self.mSelectColorLv = nil
end

function EquipmentComposeLayer:onEnterTransitionFinish()

    if not self.mNode then
        self.mNode = cc.Node:create()
        self:addChild(self.mNode)
        self:createUI()
        self:createPageView()
    end

    -- 检查该页面当前的新手引导逻辑
    self:executeGuide()
end

function EquipmentComposeLayer:initData()
    dump("AACASCSACASC")
    self:resettingData(self.mType)
    --重新获取数据
    if self.mType == selectType.eEquipment then
        --装备数据
        self.mEquipmentList = {}
        self:initEquipmentData()
        self.mCellList = clone(self.mEquipmentList)
    elseif self.mType == selectType.eTreasure then
        --宝物数据
        self.mTreasureList = {}
        self:initTreasureData()
        self.mCellList = clone(self.mTreasureList)
    elseif self.mType == selectType.eGemstone then
        self.mGemStoneList = {}
        self:initGemstone()
        self.mCellList = clone(self.mGemStoneList)
    -- else
    --     self.mPetList = {}
    --     self:initPet()
    --     self.mCellList = clone(self.mPetList)
    end

    if  self.pageView then
        self.pageView:reloadData(nil, true)
    end
end


function EquipmentComposeLayer:initEquipmentData()
    --未上阵的装备列表
    local unbattleEquipmentList = NetworkResData:getUnequipList(true, false)

    for i ,v in pairs(unbattleEquipmentList) do
        local eqRow = self.mTempTable[v.EquipModelId]
        if eqRow and (eqRow.colorLV or 0) < 8 then    --排除最高等级的装备
            table.insert(self.mEquipmentList, v)
        end
    end

    table.sort(self.mEquipmentList,function(n1, n2)
        local table1 = self.mTempTable[n1.EquipModelId]
        local table2 = self.mTempTable[n2.EquipModelId]
        if table1.quality == table2.quality then
            if n1.Step == n2.Step then
                if n1.Lv == n2.Lv then
                    return n1.EquipModelId < n2.EquipModelId
                else
                    return n1.Lv < n2.Lv
                end
            else
                return n1.Step < n2.Step
            end
        else
            return table1.quality < table2.quality
        end
    end)
end

function EquipmentComposeLayer:initTreasureData()
    require("Config.TreasureModel")
    --未上阵的宝物列表
    local unBattleTreasureList = NetworkResData:getUnequipTreasureList(true,false)
    for i , v in pairs(unBattleTreasureList) do
         local trRow = self.mTempTable[v.TreasureModelId]
         local color = trRow and getColorLvByQuality(trRow.quality) or 0
         if color == 4  and v.TreasureModelId ~= 14020803 and v.TreasureModelId ~= 14010803 then --紫色
             table.insert(self.mTreasureList, v)
         end
    end

    table.sort(self.mTreasureList,function(n1, n2)
        local table1 = self.mTempTable[n1.TreasureModelId]
        local table2 = self.mTempTable[n2.TreasureModelId]
        if table1.quality == table2.quality then
            if n1.Step == n2.Step then
                if n1.Lv == n2.Lv then
                    return n1.TreasureModelId < n2.TreasureModelId
                else
                    return n1.Lv < n2.Lv
                end
            else
                return n1.Step < n2.Step
            end
        else
            return table1.quality < table2.quality
        end
    end)
end

function EquipmentComposeLayer:initGemstone()
    local unattleGemList = NetworkResData:getGemList({unbattle = true})
    local  gemList = {}

    --计算最高等级的宝石
    local type = 0
    for i,v in pairs(self.mTempTable) do
        if v.gemType > type then
            type = v.gemType
        end
    end
    local maxLv = math.floor(GemModel.items_count / type)

    --排除最高级的宝石
    for i ,v in pairs(unattleGemList) do
        if v.Lv ~= maxLv then
            table.insert(gemList, v)
        end
    end

    table.sort(gemList,function(n1,n2)
        if n1.Lv == n2.Lv then
            return n1.ModelId < n2.ModelId
        else
            return n1.Lv < n2.Lv
        end
    end)

    self.mGemStoneList = gemList
end

-- function EquipmentComposeLayer:initPet()
--     local unattlePetList = NetworkResData:getbattlePetList()
--     local petList = {}
--     --排除最高级的
--     for i,v in pairs(unattlePetList) do
--         if self.mTempTable[v.ModelId].colorLV < 7 then    --排除最高级的
--             if v.InheritNum == 0 then    --排除吞噬过的
--                table.insert(petList,v)
--             end
--         end
--     end
--     --排序
--     table.sort(petList,function(n1,n2)
--         if self.mTempTable[n1.ModelId].colorLV == self.mTempTable[n2.ModelId].colorLV then
--             return n1.ModelId < n2.ModelId
--         else
--             return self.mTempTable[n1.ModelId].colorLV < self.mTempTable[n2.ModelId].colorLV
--         end
--     end)

--     self.mPetList = petList
-- end

function EquipmentComposeLayer:createUI()
    --左边方框
    local leftBgSprite = cc.Sprite:create("dz_31.png")
    leftBgSprite:setPosition(cc.p(295, 50))
    leftBgSprite:setAnchorPoint(cc.p(0.5, 0))
    self.mNode:addChild(leftBgSprite)

    --按钮
    self.mButtonInfo = {
        oneKeyInput = {
            --一键放入
            normalImage   = "c_7.png",
            text = TR("一键放入"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                -- 新手引导逻辑开始
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 7602 then    -- 箭头指向“一键放入”按钮。
                    self:nextStep(eventId)
                end
                -- 新手引导逻辑结束

                self:oneKeyInput()
            end,
            position = cc.p(self.mBgSize.width * 0.26, self.mBgSize.height * 0.11),
        },
        compose = {
            --合成
            normalImage   = "c_7.png",
            text = TR("合成"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                self:requestCompose()
            end,
            position = cc.p(self.mBgSize.width * 0.73, self.mBgSize.height * 0.14),
        },
        oneKeyCompose = {
            --一键合成
            normalImage = "dz_43.png",
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                self:requestOneKeyCompose()
            end,
            position = cc.p(self.mBgSize.width * 0.93, self.mBgSize.height * 0.06),
        },
        disassemble = {
            --重生
            normalImage   = "dz_34.png",
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDisassemble)
                if not isOpen then
                    ui.showFlashView(retInfo.openMessage)
                    return
                end

                cc.Director:getInstance():pushScene(require("Disassemble.DisassembleNewScene").new({
                    selectType = 3,
                    funcTionType = 2,
                    onCloseCallback = function()
                        cc.Director:getInstance():popScene()
                    end
                }))
            end,
            position = cc.p(self.mBgSize.width * 0.95, self.mBgSize.height * 0.9),
        },
        formation = {
            --队伍
            normalImage   = "dz_32.png",
            clickAction = function()
                -- 新手引导逻辑开始
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 7605 then -- 箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
                    self:nextStep(eventId)
                end
                -- 新手引导逻辑结束

                require("Formation.MyFormationLayer")
                if getFormationInstanceCount() > 0 then
                    popTopFormationInstance()
                end

                local tempParams = {
                    isMyself = true,
                    initViewRightPage = FormationRightPageType.eEquipment
                }
                local preferEquip = NetworkResData:havePreferableEquip()
                if preferEquip then
                    tempParams.initViewSlot = preferEquip.slotId
--                    tempParams.initViewRightPage = FormationRightPageType.eEquipment
                end

                local layer = require("Formation.MyFormationLayer").new(tempParams)
                display.getRunningScene():addChild(layer)
            end,
            position = cc.p(self.mBgSize.width * 0.95, self.mBgSize.height * 0.7),
        }
    }
    for key, item in pairs(self.mButtonInfo) do
        local pButton = ui.newButton(item)
        item.button = pButton
        self.mNode:addChild(pButton)

        -- 小红点逻辑
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            if key == "oneKeyInput" then
                if self.mType == selectType.eEquipment then
                    redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eEquipCompare)
                elseif self.mType == selectType.eTreasure then
                    redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eTreasureCompare)
                elseif self.mType == selectType.eGemstone then
                    redDotData = NetworkResData:getRedDotInfoById(ModuleSub.eGemCompose)
                -- else
                --     redDotData = NetworkResData:getRedDotInfoById(ModuleSub.ePet)
                end
            elseif key == "formation" then
                if CalcPrefData:havePreferableEquip() then
                    redDotData = 1
                end
            end
            redDotSprite:setVisible(redDotData == 1)
        end
        local btnSize = ui.getImageSize(item.normalImage)
        local tempSprite = ui.createBubble({position = cc.p(btnSize.width * 0.4, btnSize.height * 0.4)})
        pButton:getExtendNode2():addChild(tempSprite)

        local eventNames = {}
        if key == "oneKeyInput" then
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eEquipCompare))
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eTreasureCompare))
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eGemCompose))
            -- table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.ePetCompare))
            table.insert(eventNames, "eComposePageChange")
        elseif key == "formation" then
            table.insert(eventNames, EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
        end
        Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(tempSprite)
    end

    -- 材料卡槽
    self.mPosList = {
        [1] = { x = 800, y = 430 },
        [2] = { x = 670, y = 330 },
        [3] = { x = 930, y = 330 },
        [4] = { x = 710, y = 200 },
        [5] = { x = 880, y = 200 },
    }
    for i = 1, #self.mPosList do
        local btnMaterial = cc.Sprite:create("c_92.png")
        btnMaterial:setPosition(cc.p(self.mPosList[i].x, self.mPosList[i].y))
        self.mNode:addChild(btnMaterial)
        local addImg = cc.Sprite:create("c_58.png")
        addImg:setPosition(cc.p(btnMaterial:getContentSize().width / 2, btnMaterial:getContentSize().height / 2))
        btnMaterial:addChild(addImg)
    end


    --消耗的金币　
    self.mConposeGoldLabel = ui.newLabel({
        text = string.format(TR("花费") .. "  {%s} 0", GetPlayerAttrImage(ResourcetypeSub.eGold)) ,
        font = _FONT_DEFAULT,
        size = 26,
        color = cc.c3b(255, 255, 255),
        needShadow = true
    })
    self.mConposeGoldLabel:setPosition(cc.p(800, 40))
    self.mNode:addChild(self.mConposeGoldLabel)


    local tishiLabe1 =  ui.newLabel({
        text = "" ,
        font = _FONT_DEFAULT,
        size = 22,
        color = ColorList.ccWhite,
        needShadow = true
    })
    tishiLabe1:setPosition(cc.p(550, 530))
    tishiLabe1:setAnchorPoint(cc.p(0, 0.5))
    self.mNode:addChild(tishiLabe1)


    local tishiLabe2 = ui.newLabel({
        text = "" ,
        font = _FONT_DEFAULT,
        size = 22,
        color = ColorList.ccWhite,
        needShadow = true
    })
    tishiLabe2:setPosition(cc.p(550, 500))
    tishiLabe2:setAnchorPoint(cc.p(0, 0.5))
    self.mNode:addChild(tishiLabe2)

    --装备的时候创建克隆器道具图标
    self.mEquipDoubleCompose = createCardNode({
        resourceTypeSub = ResourcetypeSub.eFunctionProps,
        cardShowAttrs = {CardShowAttr.eBorder},
        modelId = 16050020,
        isBigCard = false,
        isTouchEnabled = true,
    })
    self.mEquipDoubleCompose:setPosition(cc.p(800,315))
    self.mNode:addChild(self.mEquipDoubleCompose)

    --宝物的时候创建精华石
    local stone = createCardNode({resourceTypeSub = ResourcetypeSub.eFunctionProps, modelId = 16050020 ,cardShowAttrs = {CardShowAttr.eBorder}})
    stone:setPosition(cc.p(800,315))
    self.mNode:addChild(stone)

    --宝石的时候创建宝石图标
    self.mBtnStone = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
    })
    self.mBtnStone:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
    self.mBtnStone:setPosition(cc.p(800,430))
    self.mNode:addChild(self.mBtnStone)

    --tablelayer
    local function cellOfPage(parent, idx)
        if idx == 1 then
            tishiLabe1:setString(TR("5个同品质装备可合成1个更高品质装备"))
            tishiLabe2:setString(TR("5个同部位装备可合成一个该部位更高品质装备"))
            stone:setVisible(false)
            self.mBtnStone:setVisible(false)
            self.mEquipDoubleCompose:setVisible(false)
            self.mType = selectType.eEquipment
            self:resettingData()
            if #self.mEquipmentList == 0 then
                self:initEquipmentData()
            end
            self.mCellList = clone(self.mEquipmentList)

        elseif idx == 2 then
            tishiLabe1:setString(TR("5个紫色宝物合成一个精华石"))
            tishiLabe2:setString(TR("已进阶宝物需要重生才可用于合成"))
            stone:setVisible(true)
            self.mBtnStone:setVisible(false)
            self.mEquipDoubleCompose:setVisible(false)
            self.mType = selectType.eTreasure
            self:resettingData()
            if #self.mTreasureList == 0 then
                self:initTreasureData()
            end
            self.mCellList = clone(self.mTreasureList)

            -------- 新手引导 --------
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 303 then -- 宝物合成 -> 指向宝物按钮
                    self:nextStep(eventId)
                end
            end
            -------------------------
        elseif idx == 3 then
            tishiLabe1:setString(TR("相同部位相同等级4个灵石可合成一个高级灵石"))
            tishiLabe2:setString(TR("使用双生灵石合成可获得2个高级灵石"))
            self.mBtnStone:setVisible(true)
            stone:setVisible(false)
            self.mEquipDoubleCompose:setVisible(false)
            self.mBtnStone:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            self.mType = selectType.eGemstone


            self:resettingData()
            if #self.mGemStoneList == 0 then
                self:initGemstone()
            end
            self.mCellList = clone(self.mGemStoneList)
        -- elseif idx == 4 then
        --     tishiLabe1:setString(TR("五个同星级同名的宠物，可合成一个更高星级的同名宠物"))
        --     tishiLabe2:setString(TR(""))
        --     self.mBtnStone:setVisible(false)
        --     stone:setVisible(false)
        --     self.mEquipDoubleCompose:setVisible(false)
        --     self.mType = selectType.ePet


        --     self:resettingData()
        --     if #self.mPetList == 0 then
        --         self:initPet()
        --     end
        --     self.mCellList = clone(self.mPetList)
        end
        if  self.pageView then
            self.pageView:reloadData(nil, true)
        end

        -- 通知一键放入按钮小红点刷新
        Notification:postNotification("eComposePageChange")
    end

    local tabList = {
            { x = 0, y = 400, text = TR("装\n备")},
            { x = 0, y = 270, text = TR("宝\n物")},
        }
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eGem) and NetworkResData:moduleIsOpenInServer(ModuleSub.eGem) then
        table.insert(tabList, { x = 0, y = 130, text = TR("灵\n石")})
    end

    -- if NetworkResData:modulePlayerIsOpen(ModuleSub.ePet) and NetworkResData:moduleIsOpenInServer(ModuleSub.ePet) then
    --     table.insert(tabList, { x = 0, y = 0, text = TR("宠\n物")})
    -- end

    self.mTabLayer = require("Common.TabView").new({
        normalImage = "c_51.png",
        selectedImage = "c_52.png",
        cellSize  = cc.size(0, 0),
        default = self.mType or 1,
        isVert = false,
        titlePosRateX = 0.55,
        titlePosRateY = 0.52,
        tabList = tabList,
        cellHandler = cellOfPage,
        changedHandler = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(0, 0))
    self.mNode:addChild(self.mTabLayer)

end

function EquipmentComposeLayer:refreshComposeProp( type,id )
    -- body
    if type == selectType.eEquipment then
        local propID = EquipColorRelation.items[id].doubleEquipSpell or 0
        if propID ~= 0 then
            local propData = NetworkResData:getGoodsItemByModelId(propID)
            if propData[1] and propData[1].Num <= 0 or not propData[1] then
                self.mEquipDoubleCompose:setGray(true)
            else
                self.mEquipDoubleCompose:setGray(false)
            end
            self.mEquipDoubleCompose:setGoods({GoodsModelId = propID})
            self.mEquipDoubleCompose:setVisible(true)
        else
            print("no double prop")
            self.mEquipDoubleCompose:setVisible(false)
        end
    elseif type == selectType.eTreasure then
    
    elseif type == selectType.eGemstone then
        --[[id = id + 1
        local propID = AnalysisStrResList(GemModel.items[id].syntheticDoubleUse)[1].modelId
        if propID then
            local propData = NetworkResData:getGoodsItemByModelId(propID)
            if propData[1] and propData[1].Num <= 0 or not propData[1] then
                self.mBtnStone:setGray(true)
            else
                self.mBtnStone:setGray(false)
            end
            self.mBtnStone:setGoods({GoodsModelId = propID})
        else
            print("no double prop")
            self.mBtnStone:setVisible(false)
        end]]
    end
end

function EquipmentComposeLayer:createPageView()
    local createCellView = function(cell, page)

        for i = 1, pageRow  * pageColumn do
            if (page - 1) * pageRow  * pageColumn + i <= #self.mCellList then
                local cellInfor = self.mCellList[(page - 1) * pageRow  * pageColumn + i]
                local card, cardInfor = createCardNode({
                    resourceTypeSub = self.mResourceType,
                    modelId = cellInfor.EquipModelId or cellInfor.TreasureModelId or cellInfor.ModelId,
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eStep},
                    isTouch = true,
                    instanceData = cellInfor ,
                    callFunc = function(cardNode, data)
                        if cellInfor.Step and cellInfor.Step > 0 then
                            local tempParent = getNodeRootParent(self)
                            local messageBox = require("Common.MessageBoxLayer").new({
                                bgImage = "c_43.png",
                                closeBtnImage = "c_15.png",
                                title = TR("提示"),
                                middleBtnTitle = TR("去重生"),
                                content = TR("该装备已进阶，必须先重生才能合成"),
                                middleBtnCallback =function(target)
                                    cc.Director:getInstance():pushScene(require("Disassemble.DisassembleNewScene").new({selectType = 3, funcTionType = 2, onCloseCallback = function() cc.Director:getInstance():popScene()end}))
                                    target:removeFromParent()
                                end
                            })
                            tempParent:addChild(messageBox,100)
                            return
                        end
                        if self.mSelectColorLv then
                            local colorLV
                            if self.mType == selectType.eEquipment then
                                colorLV = self.mTempTable[cellInfor.EquipModelId].colorLV
                            elseif self.mType == selectType.eTreasure then
                                colorLV = getColorLvByQuality(self.mTempTable[cellInfor.TreasureModelId].quality)
                            elseif self.mType == selectType.eGemstone then
                                colorLV =  self.mTempTable[cellInfor.ModelId].ID
                            else
                                colorLV =  cellInfor.ModelId
                            end

                            if colorLV ~= self.mSelectColorLv then
                                return
                            end
                        end
                        self:moveCard({(page - 1) * pageRow  * pageColumn + i})
                    end,
                    container = self.pageView
                })
                local available = math.max(1, tonumber(cellInfor.Num) or 1)
                if available > 1 then
                    card:setCardCount(available)
                end
                cell:addChild(card)
                card:setPosition(cc.p(50 + (90 + 27) * ((i-1) % pageRow), 320 - 115 * (math.ceil(i / pageRow) - 1)))

                if cellInfor.Step and cellInfor.Step > 0 then
                    card:setOpacity(80)
                    local tempLabel = ui.newLabel({
                        text = TR("需重生"),
                        size = 19,
                        color = ColorList.ccRed,
                        font =  _FONT_TITLE,
                        needOutLine = true,
                        align = ui.TEXT_ALIGN_CENTER,
                        valign = ui.TEXT_VALIGN_CENTER,
                    })
                    cell:addChild(tempLabel)
                    tempLabel:setPosition(cc.p(75 + (90 + 27) * ((i-1) % pageRow), 350 - 115 * (math.ceil(i / pageRow) - 1)))
                    tempLabel:setRotation(30)


                    local array = {
                        cc.Spawn:create({
                            cc.ScaleTo:create(1, 1.2),
                            cc.FadeTo:create(1, 255)
                        }),
                        cc.Spawn:create({
                            cc.ScaleTo:create(1, 1),
                            cc.FadeTo:create(1, 100)
                        }),
                    }
                    tempLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                end

                if self.mSelectColorLv then
                    local colorLV
                    if self.mType == selectType.eEquipment then
                        colorLV = self.mTempTable[cellInfor.EquipModelId].colorLV
                    elseif self.mType == selectType.eTreasure then
                        colorLV = getColorLvByQuality(self.mTempTable[cellInfor.TreasureModelId].quality)
                    elseif self.mType == selectType.eGemstone then
                        colorLV =  self.mTempTable[cellInfor.ModelId].ID
                    else
                        colorLV =  cellInfor.ModelId
                    end

                    if colorLV ~= self.mSelectColorLv then
                        card:setOpacity(80)
                    end
                end
            else
                local cellBg = cc.Sprite:create("c_92.png")
                cellBg:setPosition(cc.p(50 + (cellBg:getContentSize().width + 27) * ((i-1) % pageRow), 320 - 115 * (math.ceil(i / pageRow) - 1)))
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
    self.pageView:setPosition(65, 130)
    self.mNode:addChild(self.pageView)
end

--[[
--一键放入
-- ]]
function EquipmentComposeLayer:oneKeyInput()
    local colorList ={
    }
    if self.mType == selectType.eEquipment then
        for i, v in pairs(self.mCellList) do
            local colorLv = self.mTempTable[v.EquipModelId].colorLV
            if not colorList[colorLv] then
                local temp = {}
                table.insert(temp,v)
                colorList[colorLv] = temp
            else
                table.insert(colorList[colorLv], v)
            end
        end
    elseif self.mType == selectType.eTreasure then
        for i, v in pairs(self.mCellList) do
            local colorLv = getColorLvByQuality(self.mTempTable[v.TreasureModelId].quality)
            if not colorList[colorLv] then
                local temp = {}
                table.insert(temp,v)
                colorList[colorLv] = temp
            else
                table.insert(colorList[colorLv], v)
            end
        end
    elseif self.mType == selectType.eGemstone then
        for i, v in pairs(self.mCellList) do
            local colorLv = self.mTempTable[v.ModelId].ID
            if not colorList[colorLv] then
                local temp = {}
                table.insert(temp,v)
                colorList[colorLv] = temp
            else
                table.insert(colorList[colorLv], v)
            end
        end
    else
        for i, v in pairs(self.mCellList) do
            local colorLv = v.ModelId
            if not colorList[colorLv] then
                local temp = {}
                table.insert(temp,v)
                colorList[colorLv] = temp
            else
                table.insert(colorList[colorLv], v)
            end
        end
    end

    local freeSlots = #self.mPosList - #self.mSelectEquipment
    if freeSlots <= 0 then
        return
    end

    local function sumColorUnits(rows)
        local total = 0
        for _, row in ipairs(rows or {}) do
            total = total + math.max(1, tonumber(row.Num) or 1)
        end
        return total
    end

    if not self.mSelectColorLv then
        for i, v in pairs(colorList) do
            if sumColorUnits(v) >= freeSlots then
                if self.mSelectColorLv then 
                    if self.mSelectColorLv > i then
                    self.mSelectColorLv = i
                    end 
                else
                    self.mSelectColorLv = i 
                end
            end
        end
    end

    if not self.mSelectColorLv then
        local temp = 0
        for i, v in pairs(colorList) do
            local units = sumColorUnits(v)
            if units > temp and temp <= #self.mPosList then
                temp = units
                self.mSelectColorLv = i
            end
        end
    end

    local tempList = {}
    local function pushRowUnits(rowIdx, row)
        local avail = math.max(1, tonumber(row.Num) or 1)
        local take = math.min(avail, freeSlots - #tempList)
        for _ = 1, take do
            table.insert(tempList, rowIdx)
        end
    end

    if self.mType == selectType.eEquipment then
        for i ,v in ipairs(self.mCellList) do
            local colorLv = self.mTempTable[v.EquipModelId].colorLV
            if colorLv == self.mSelectColorLv and #tempList < freeSlots then
                pushRowUnits(i, v)
            end
        end
    elseif self.mType == selectType.eTreasure then
        for i ,v in ipairs(self.mCellList) do
            local colorLv = getColorLvByQuality(self.mTempTable[v.TreasureModelId].quality)
            if colorLv == self.mSelectColorLv and #tempList < freeSlots then
                pushRowUnits(i, v)
            end
        end
    elseif self.mType == selectType.eGemstone then
        for i ,v in ipairs(self.mCellList) do
            local colorLv = self.mTempTable[v.ModelId].ID
            if colorLv == self.mSelectColorLv and #tempList < freeSlots then
                pushRowUnits(i, v)
            end
        end
    else
        for i ,v in ipairs(self.mCellList) do
            local colorLv = v.ModelId
            if colorLv == self.mSelectColorLv and #tempList < freeSlots then
                pushRowUnits(i, v)
            end
        end
    end

    self:moveCard(tempList)
end

function EquipmentComposeLayer:moveCard(index)
    if #index == 0  then
        return
    end

    if #self.mSelectEquipment >= #self.mPosList then
        ui.showFlashView(TR("材料已满，请合成装备！"))
        return
    end


    if not self.mSelectColorLv then
        local colorLv
        if self.mType == selectType.eEquipment then
            colorLv = self.mTempTable[self.mCellList[index[1]].EquipModelId].colorLV
        elseif self.mType == selectType.eTreasure then
            colorLv = getColorLvByQuality(self.mTempTable[self.mCellList[index[1]].TreasureModelId].quality)
        elseif self.mType == selectType.eGemstone then
            colorLv = self.mTempTable[self.mCellList[index[1]].ModelId].ID
        else
            colorLv = self.mCellList[index[1]].ModelId
        end

        self.mSelectColorLv = colorLv
    end

    if self.mType == selectType.eEquipment then
        self.mConposeGoldLabel:setString(string.format(TR("花费") .. "  {%s} %d", GetPlayerAttrImage(ResourcetypeSub.eGold), EquipColorRelation.items[self.mSelectColorLv].colorUpUseNum or 0))
    elseif  self.mType == selectType.eTreasure then
        self.mConposeGoldLabel:setString(string.format(TR("花费") .. "  {%s} %d", GetPlayerAttrImage(ResourcetypeSub.eGold), TreasureColorModel.items[1].needGold or 0))
    elseif self.mType == selectType.eGemstone then
        local tempDta = {}
        local temp = splitStrBySep(self.mTempTable[self.mCellList[index[1]].ModelId + 1].syntheticUse, "||")
        for i,v in pairs(temp) do
           local temp = splitStrBySep(v,",")
           table.insert(tempDta,temp)
        end
        self.mConposeGoldLabel:setString(string.format(TR("花费") .. "  {%s} %s", GetPlayerAttrImage(tonumber(tempDta[1][1])), tempDta[1][3]))

        local material = splitStrBySep(self.mTempTable[self.mCellList[index[1]].ModelId + 1].syntheticDoubleUse, ",")
        local haveGood = NetworkResData:getGoodsCountByModelId(tonumber(material[2]))
        if haveGood > 0 then
            self.mBtnStone:setCardData({resourceTypeSub = tonumber(material[1]),modelId = tonumber(material[2]),num = haveGood,cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel},isTouch = true})
        else
            self.mBtnStone:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
        end
    else
        self.mConposeGoldLabel:setString(string.format(TR("花费") .. "  {%s} %s", GetPlayerAttrImage(ResourcetypeSub.eGold), 0))
    end


    local takenByIndex, touchedIndices = {}, {}
    for i = 1, #index do
        if #self.mLeftPos <= 0 then
            break
        end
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
        local card = createCardNode({
            resourceTypeSub = self.mResourceType,
            modelId = selected.EquipModelId or selected.TreasureModelId or selected.ModelId,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eStep},
            isTouch = true,
            instanceData = selected,
            callFunc = function(cardNode, data)
                cardNode:setNewTouchEnabled(false)
                local moveAction = cc.MoveTo:create(0.5, cc.p(270 , 245))
                local scaleAction = cc.ScaleBy:create(0.5, 0.1, 0.1)
                local spawn = cc.Spawn:create(moveAction, scaleAction)

                local temp = {}
                local idx = 0
                for i ,v in pairs(self.mSelectEquipment) do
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
                end
                if idx > 0 then
                    table.remove(self.mSelectEquipment, idx)
                end
                table.insert(self.mLeftPos, cardNode:getTag())


                if not restored then
                if self.mType == selectType.eEquipment then
                    table.sort(self.mCellList, function(n1,n2)
                        local table1 = self.mTempTable[n1.EquipModelId]
                        local table2 = self.mTempTable[n2.EquipModelId]
                        if table1.quality == table2.quality then
                            if n1.Step == n2.Step then
                                if n1.Lv == n2.Lv then
                                    return n1.EquipModelId < n2.EquipModelId
                                else
                                    return n1.Lv < n2.Lv
                                end
                            else
                                return n1.Step < n2.Step
                            end
                        else
                            return table1.quality < table2.quality
                        end
                    end)
                elseif self.mType == selectType.eTreasure then
                    local treasureTable = TreasureModel.items
                    table.sort(self.mCellList,function(n1, n2)
                        local table1 = self.mTempTable[n1.TreasureModelId]
                        local table2 = self.mTempTable[n2.TreasureModelId]
                        if table1.quality == table2.quality then
                            if n1.Step == n2.Step then
                                if n1.Lv == n2.Lv then
                                    return n1.TreasureModelId < n2.TreasureModelId
                                else
                                    return n1.Lv < n2.Lv
                                end
                            else
                                return n1.Step < n2.Step
                            end
                        else
                            return table1.quality < table2.quality
                        end
                    end)
                elseif self.mType == selectType.eGemstone then
                    table.sort(self.mCellList,function(n1,n2)
                        if n1.Lv == n2.Lv then
                            return n1.ModelId < n2.ModelId
                        else
                            return n1.Lv < n2.Lv
                        end
                    end)
                else
                    table.sort(self.mCellList,function(n1,n2)
                        if self.mTempTable[n1.ModelId].colorLV == self.mTempTable[n2.ModelId].colorLV then
                            return n1.ModelId < n2.ModelId
                        else
                            return self.mTempTable[n1.ModelId].colorLV < self.mTempTable[n2.ModelId].colorLV
                        end
                    end)
                end
                end

                if #self.mSelectEquipment == 0 then
                    self.mSelectColorLv = nil
                    self.mEquipDoubleCompose:setVisible(false)
                    self.mBtnStone:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
                    self.mConposeGoldLabel:setString(string.format(TR("花费") .. "  {%s} %d", GetPlayerAttrImage(ResourcetypeSub.eGold), 0))
                end

                self.pageView:reloadData(nil, true)

                local actionArray = {}
                table.insert(actionArray, spawn)
                table.insert(actionArray, cc.CallFunc:create(function()
                    cardNode:removeFromParent()
                    cardNode = nil
                end))
                cardNode:runAction(cc.Sequence:create(actionArray))
            end

        })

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
        temp.data = selected
        table.insert(self.mSelectEquipment, temp)
        table.remove(self.mLeftPos, 1)

        if #self.mSelectEquipment <= 1 then
        --只在第一次选择某种物品进行合成时，刷新对应道具信息
            self:refreshComposeProp(self.mType,self.mSelectColorLv)
        end

        card:runAction(cc.Sequence:create(actionArray))

        if temp.data.Step and temp.data.Step > 0 then
            local tempLabel = ui.newLabel({
                text = TR("需重生"),
                size = 19,
                color = ColorList.ccRed,
                font =  _FONT_TITLE,
                needOutLine = true,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
            })
            card:addChild(tempLabel)
            tempLabel:setPosition(card:getContentSize().width * 0.8, card:getContentSize().height * 0.8)
            tempLabel:setRotation(30)

            local array = {
                cc.Spawn:create({
                    cc.ScaleTo:create(1, 1.2),
                    cc.FadeTo:create(1, 255)
                }),
                cc.Spawn:create({
                    cc.ScaleTo:create(1, 1),
                    cc.FadeTo:create(1, 100)
                }),
            }
            tempLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
        end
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

--合成
function EquipmentComposeLayer:requestCompose()
    local equipmentList = {}
    for i ,v in pairs(self.mSelectEquipment) do
        table.insert(equipmentList, v.data)
    end

    --材料是否足够
    if #self.mSelectEquipment < #self.mPosList then
        ui.showFlashView(TR("材料不足！"))

        -- 新手引导逻辑开始
        -- 如果材料不足并且处于新手引导中，那么直接跳过这一步
        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
        if eventId == 7604 then	-- 箭头指向弹出的确认框中的“确定”按钮
            GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
            eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            self:nextStep(eventId)
        end
        -- 新手引导逻辑结束

        return
    end
    local isStep = false
    local isFindPro = false
    local euiipmentTable = EquipModel.items
    --判断等级
    for i,v in pairs(self.mSelectEquipment) do

        if v.data.Step and v.data.Step > 0 then
            isStep = true
        end
        if self.mType == selectType.eEquipment then
            if euiipmentTable[v.data.EquipModelId].ifLead == 1 then
                isFindPro =  true
            end
        end
    end

    --主角羁绊装备
    if isFindPro == true then
        local tempParent = getNodeRootParent(self)
        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            closeBtnImage = "c_15.png",
            title = TR("提示"),
            leftBtnTitle = TR("确定"),
            rightBtnTitle = TR("取消"),
            content = TR("材料中包含主角羁绊装备,是否继续?"),
            leftBtnCallback =function(target)
                if isStep then
                    target:removeFromParent()
                    local tempParent = getNodeRootParent(self)
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        closeBtnImage = "c_15.png",
                        title = TR("提示"),
                        middleBtnTitle = TR("重生"),
                        content = TR("材料中包含已进阶的装备，请将该装备重生后再用于合成材料。"),
                        middleBtnCallback =function(target)
                            cc.Director:getInstance():pushScene(require("Disassemble.DisassembleNewScene").new({
                                selectType = self.mType == selectType.eEquipment and 3 or 2,
                                funcTionType = 2,
                                onCloseCallback = function()
                                    cc.Director:getInstance():popScene()
                                end
                            }))
                            target:removeFromParent()
                        end
                    })
                    tempParent:addChild(messageBox, 100)
                    return
                end

                self.mParent:requestEquipCompose(self.mType == selectType.eEquipment and 1 or 2,equipmentList, handler(self, self.responseCompose))
                target:removeFromParent()
            end ,
            rightBtnCallback =  function(target)
                target:removeFromParent()
            end
        })
        tempParent:addChild(messageBox, 100)
        return
    end

    -- 提示玩家先去重生进阶的装备
    if isStep then
        local tempParent = getNodeRootParent(self)
        local messageBox = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            closeBtnImage = "c_15.png",
            title = TR("提示"),
            middleBtnTitle = TR("重生"),
            content = TR("材料中包含已进阶的装备，请将该装备重生后再用于合成材料。"),
            middleBtnCallback =function(target)
                cc.Director:getInstance():pushScene(require("Disassemble.DisassembleNewScene").new({
                    selectType = self.mType == selectType.eEquipment and 3 or 2,
                    funcTionType = 2,
                    onCloseCallback = function()
                        cc.Director:getInstance():popScene()
                    end
                }))
                target:removeFromParent()
            end
        })
        tempParent:addChild(messageBox, 100)
        return
    end
    self.mParent:requestEquipCompose(self.mType, equipmentList, handler(self, self.responseCompose))
end

function EquipmentComposeLayer:responseCompose(content)

    local callFunc = function()
        if self.mLockLayer then
            self.mLockLayer:removeFromParent()
            self.mLockLayer = nil
        end
        --重置数据
        self:initData()
        self.mBtnStone:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
        self.mEquipDoubleCompose:setVisible(false)

        local tempParent = getNodeRootParent(self)
        self.mEquipInfoLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("合成成功"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function(target)
                self.mEquipInfoLayer = nil
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 7604 then    -- 箭头指向弹出的确认框中的“确定”按钮
                    self:nextStep(eventId)
                end
                target:removeFromParent()
            end,

            DIYUiCallback = function(target,BgSprite,mBgSize)
                local tempCount = #target.mBbtnInfoList
                if tempCount > 0 then
                    self.mEquipInfoOkBtn = target.mBbtnInfoList[tempCount].button
                else
                    self.mEquipInfoOkBtn = target.mCloseButton
                end
            end
        })
        tempParent:addChild(self.mEquipInfoLayer)
        self.mEquipInfoLayer:showGetGameResoureList(content.BaseGetGameResourceList, self.mType == selectType.eEquipment and TR("合成成功,获得以下装备及强化返还") or (self.mType == selectType.eTreasure and TR("合成成功，获得以下材料及强化返还") or TR("合成成功")))

        -- 新手引导逻辑开始
        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
        if eventId == 7603 then    -- 箭头指向“合成”按钮
            self:nextStep(eventId)
        end
        -- 新手引导逻辑结束
    end

    for i = 1, #self.mPosList do     --5个装备才能合成
        local effect = ui.newEffect({
            parent = self,
            effectName = "effect_ui_zhuangbeihecheng",
            animation = "xishou" ,
            position = self.mPosList[i],
            loop = false,
            completeListener = i==#self.mPosList and function()
                for j = 1 ,#self.mPosList do
                    local system = cc.ParticleSystemQuad:create("duobao.plist")
                    system:setPosition(self.mPosList[j])
                    self.mNode:addChild(system, 2)

                    local actionArray = {}
                    table.insert(actionArray, cc.MoveTo:create(0.3, cc.p(800, 315)))
                    table.insert(actionArray, cc.CallFunc:create(function()
                        if j == #self.mPosList then
                            local effect = ui.newEffect({
                                parent = self,
                                effectName = "effect_ui_zhuangbeihecheng",
                                animation = "bao" ,
                                position = cc.p(800, 315),
                                loop = false,
                                startListener = function()
                                end,
                                completeListener = function()
                                    callFunc()
                                end,
                                endRelease = true,
                            })
                            effect:setLocalZOrder(2)
                        end
                        system:removeFromParent()
                    end))
                    system:runAction(cc.Sequence:create(actionArray))
                end
            end or nil,
            startListener = function()
                if i == 1 then
                    self.mLockLayer = require("Common.ModalColorLayer").new({
                        bgImage = "",
                        color4B = cc.c4b(0, 0, 0, 0),
                        closeBtnImage = ""
                    })
                    self:addChild(self.mLockLayer)
                   playEffect("sound_bw_hecheng.mp3")
                end
            end,
            endRelease = true,
        })
        effect:setLocalZOrder(2)
    end
end

-- 一键合成
function EquipmentComposeLayer:requestOneKeyCompose()
    self.mParent:requestOneKeyCompose(self.mType, handler(self, self.responseOneKeyCompose))
end

function EquipmentComposeLayer:responseOneKeyCompose()
    self:initData()
end
-- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function EquipmentComposeLayer:correctGuideEventId()
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local newEventId = eventId
    -- Todo

    if newEventId ~= eventId then
        GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, newEventId)
    end
end

--- 执行该页面当前的引导步骤
function EquipmentComposeLayer:executeGuide()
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

    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    print("EquipmentComposeLayer:executeGuide eventId:", eventId)
    if eventId == 7602	        -- 箭头指向“一键放入”按钮。
            or eventId == 7603	-- 箭头指向“合成”按钮
            or eventId == 7604	-- 箭头指向弹出的确认框中的“确定”按钮
            or eventId == 7605 then -- 箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
        if eventId == 7604 and self.mEquipInfoLayer then
            createGuideLayer(self.mEquipInfoLayer, eventId)
        else
            local tempParent = getNodeRootParent(self)
            createGuideLayer(tempParent, eventId)
        end
        return
    elseif otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 303 then -- 宝物合成 -> 指向宝物页签
            local tempParent = getNodeRootParent(self)
            createGuideLayer(tempParent, eventId)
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
function EquipmentComposeLayer:getGuideCrystalRect(eventId)
    if eventId == 7602 then    -- 箭头指向“一键放入”按钮。
        return getControlWorldSpaceRect(self.mButtonInfo.oneKeyInput.button)
    elseif eventId == 7603 then	-- 箭头指向“合成”按钮
        return getControlWorldSpaceRect(self.mButtonInfo.compose.button)
    elseif eventId == 7604 then	-- 箭头指向弹出的确认框中的“确定”按钮
        return getControlWorldSpaceRect(self.mEquipInfoOkBtn)
    elseif eventId == 7605 then -- 箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
        return getControlWorldSpaceRect(self.mButtonInfo.formation.button)
    elseif eventId == 303 then -- 宝物合成->指向宝物页签
        if not self.mTabLayer then
            return
        end

        local btnList = self.mTabLayer:getTabs()
        for _, tempBtn in pairs(btnList) do
            if tempBtn:getTag() == 2 then
                return getControlWorldSpaceRect(tempBtn)
            end
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentComposeLayer:getClickRect(eventId)
    if eventId == 7602 then    -- 箭头指向“一键放入”按钮。
        return getControlWorldSpaceRect(self.mButtonInfo.oneKeyInput.button)
    elseif eventId == 7603 then	-- 箭头指向“合成”按钮
        return getControlWorldSpaceRect(self.mButtonInfo.compose.button)
    elseif eventId == 7604 then	-- 箭头指向弹出的确认框中的“确定”按钮
        return getControlWorldSpaceRect(self.mEquipInfoOkBtn)
    elseif eventId == 7605 then -- 箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
        return getControlWorldSpaceRect(self.mButtonInfo.formation.button)
    elseif eventId == 303 then -- 宝物合成->指向宝物页签
        if not self.mTabLayer then
            return
        end

        local btnList = self.mTabLayer:getTabs()
        for _, tempBtn in pairs(btnList) do
            if tempBtn:getTag() == 2 then
                return getControlWorldSpaceRect(tempBtn)
            end
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function EquipmentComposeLayer:nextStep(eventId, guideId)
    if eventId == 303 then -- 宝物合成 -> 点击宝物
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        if otherGuideId then
            local curEventId = GuideMng:getGuideEventID(otherGuideId)
            if eventId == curEventId then
                GuideMng:addGuideOrdinal(otherGuideId)
            end
        end
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end
    self:executeGuide()
end

return EquipmentComposeLayer
