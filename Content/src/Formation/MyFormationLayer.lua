--[[
    文件名：MyFormationLayer
	描述：玩家自己的阵容信息
	创建人：liaoyuangang
	创建时间：2014.07.31
-- ]]


local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

-- 判断当前scene 是否为装备页面
local function runningIsEquipmentScene()
    local scene = sharedDirector:getRunningScene()
    if scene and scene.__cname == "EquipmentScene" then
        return scene
    else
        return nil
    end
end

--[[
-- 参数 params 中的各项为：
    {
        formationInfo = {},     -- 阵容信息
        battleSkills = {},      -- 上阵的主角技能
        playerLv = 0,           -- 玩家等级
        defaultViewMate = false, -- 是否默认显示小伙伴
        color4B = nill,         -- 页面遮罩层的透明度
        bgImage = "",           -- 页面背景图
        title = "",             -- 页面Title
        showPlayerAttrs = {},   -- 页面需要显示的玩家属性
        closeBtnImage = "",     -- 关闭按钮的图片
        onCloseCallback: 关闭该窗体时通知调用者的回调函数

        initViewSlot = 1, -- 初始显示的卡槽, 默认为 1
        initViewRightPage = self.RightPageType.eHero, -- 右边部分初始显示的页面， 默认为：PlayerFormationLayer.RightPageType.eHero
    }
--]]
local MyFormationLayer = class("MyFormationLayer", function(params)
    return CCLayerExtend.extend(require("Formation.PlayerFormationLayer").new({
        isMyself = true,        -- 是不是玩家自己
        formationInfo = NetworkResData:getFormationInfo(false), -- 阵容信息
        battleSkills = NetworkResData:getBattleSkillList(),     -- 上阵的主角技能
        playerLv = NetworkResData:getPlayerInfo().Lv,           -- 玩家等级
        defaultViewMate = params.defaultViewMate,
        initViewSlot = params.initViewSlot,
        initViewRightPage = params.initViewRightPage,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                if not tolua.isnull(self) then
                    self:removeFromParent()
                end
            end
        end,
    }))
end)

function MyFormationLayer:ctor(params)
    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    -- 创建布阵按钮
    local embattleBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("布阵"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mSmallHeroBgSize.width / 2, self.mSmallHeroBgSize.height - 40),
        clickAction = function()
            local tempLayer = require("Formation.EmbattleLayer").new({embattleCallBack = function()
                print("布阵界面返回回调函数")
            end})

            tempLayer:setPosition(cc.p(0, 0))
            self:addChild(tempLayer)
            print("点击布阵按钮")
        end,
    })
    self.mSmallHeroListBgSprite:addChild(embattleBtn)
end

--- 调用选择学员列表页面
function MyFormationLayer:choiceHero()
    print("该卡槽学员为空，点击选择学员")
    self:removeModalLayer()
    local idList, modelIdList = self:getSameNameExcept()
    local tempModelId = nil
    if self:slotHaveHero(self.mSelectedIndex) then
        tempModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
    end
    self.mModalLayer = require("Hero.HeroSelectLayer").new(1, idList, modelIdList,
        function(newHeroId)
            local tempHero = NetworkResData:getHero(newHeroId)
            for _, modelId in pairs(modelIdList) do
                if tempHero.HeroModelId == modelId then
                    ui.showFlashView({text = TR("同名人物不能同时上阵"),})
                    return
                end
            end
            self:replaceHeroRequest(nil, newHeroId)
        end,
        tempModelId
    )
    self:addChild(self.mModalLayer)
end

--- 调用选择宠物列表页面
function MyFormationLayer:choicePet()
    self:removeModalLayer()
    self.mModalLayer = require("Pet.PetSelectLayer").new(self.mSelectedIndex, function(newPetId)
        self:replacePetRequest(nil, newPetId)
    end
    )
    self:addChild(self.mModalLayer)
end

--- 调用选择装备列表页面
function MyFormationLayer:choiceEquipment(equipType)
    local tempTreasureModelId = NetworkResData:slotHaveGrabDebris(self.mSelectedIndex, equipType)
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab) and tempTreasureModelId then -- 如果满足抢夺碎片的条件，则跳转到夺宝页面
        if equipType == ResourcetypeSub.eBook then
            sharedDirector:pushScene(require("Grab.GrabTreasureScene").new({
                selectType = 2,
                treasureId = tempTreasureModelId,
                onCloseCallback = function()
                    sharedDirector:popScene()
                    self:refreshOnSelItemChanged()
                end
            }))
        else
            sharedDirector:pushScene(require("Grab.GrabTreasureScene").new({
                selectType = 1,
                treasureId = tempTreasureModelId,
                onCloseCallback = function()
                    sharedDirector:popScene()
                    self:refreshOnSelItemChanged()
                end
            }))
        end
    else
        self.mModalLayer = require("Equipment.ChoiceEquipmentLayer").new({
            choice = "formation",
            includeTypes = {equipType},
            excludeList = {},
            returnCallback = function(selItems)
                print_X(selItems, "selItems")
                self:replaceEquipmentRequest({}, selItems)
            end,
        })
        self:addChild(self.mModalLayer)
    end
end

--- 调用选中新妖灵页面
function MyFormationLayer:choiceNewWraith()
    print("该卡槽妖灵为空，点击选择妖灵")
    self:removeModalLayer()

    self.mModalLayer = require("NewWraith.NewWraithSelectLayer").new(self.mSelectedIndex, self.mSelNewWraithIndex,
        function(newWraithId)
            self:replaceNewWraithRequest(newWraithId)
            self:removeModalLayer()
            self:executeGuide()
        end
    )
    self:addChild(self.mModalLayer)
end

--- 调用选择宝石页面
function MyFormationLayer:choiceGem()
    self:removeModalLayer()

    self.mModalLayer = require("Gem.GemSelectLayer").new(self.mSelectedIndex, self.mSelGemIndex,
        function(gemId)
            self:GemCombatRequest(gemId)
            self:removeModalLayer()
            self:executeGuide()
        end
    )
    self:addChild(self.mModalLayer)
end

--- 创建一键上阵按钮
function MyFormationLayer:createOneKeyReplace()
    -- 如果卡槽上没有人物，则不创建
    if not self:slotHaveHero(self.mSelectedIndex) then
        return
    end

    local oneKeyBtn = ui.newButton({
        normalImage = "c_150.png",
        text = TR("一键\n装备"),
        fontSize = 22,
        textColor = ColorList.ccBtnText,
        fontName = _FONT_BUTTON,
        outlineColor = ColorList.ccOutline,
        outlineSize = 1,
        clickAction = function()
            -- 新手引导逻辑开始
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)  -- 需要进行的非主引导
            if eventId == 7606  then-- 箭头指向“一键装备”按钮
                self:nextStep(eventId)
            else
                local otherGuideId = GuideMng:getOtherGuideId()
                local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 185 then -- 箭头指向“一键装备”按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            -- 新手引导逻辑结束

            if (self:slotHaveHero(self.mSelectedIndex)) then
                local oneKeyItems = CalcPrefData:getOneKeyReplaceEquip(self.mSelectedIndex)
                self:oneKeyReplaceRequest(oneKeyItems)
            else
                print(TR("没有上阵学员"))
            end
        end,
    })
    local tempLabel = oneKeyBtn.mTitleLabel
    self.mOperateBtnList[OperateBtnTag.eEquipOneKey] = oneKeyBtn

    -- 小红点
    local function dealRedDotVisible(redDotSprite)
        local redDotData = 0
        if CalcPrefData:havePreferableEquip(self.mSelectedIndex) then
            redDotData = 1
        end
        redDotSprite:setVisible(redDotData == 1)
    end

    local reddotSprite = ui.createBubble({
        position = cc.p(oneKeyBtn:getContentSize().width * 0.8, oneKeyBtn:getContentSize().height * 0.8)
    })
    oneKeyBtn:addChild(reddotSprite)

    local eventNames = {EventsName.eSlotRedDotPrefix .. tostring(self.mSelectedIndex)}
    Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
    dealRedDotVisible(reddotSprite)

    return oneKeyBtn
end

--- 创建一键强化装备按钮
function MyFormationLayer:createOneKeyEquipLvUp()
    -- 如果卡槽上没有人物，则不创建
    if not self:slotHaveHero(self.mSelectedIndex) then
        return
    end

    local tempBtn = ui.newButton({
        normalImage = "c_150.png",
        text = TR("一键\n强化"),
        fontSize = 22,
        textColor = ColorList.ccBtnText,
        fontName = _FONT_BUTTON,
        outlineColor = ColorList.ccOutline,
        outlineSize = 1,
        clickAction = function()
            -- 新手引导逻辑开始
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)  -- 主引导
            if eventId == 76061  then-- 箭头指向“一键强化”按钮
                self:nextStep(eventId)
            end
            -- 新手引导逻辑结束

            self:oneKeyEquipLvUpRequest()
        end,
    })
    local tempLabel = tempBtn.mTitleLabel
    self.mOperateBtnList[OperateBtnTag.eOneKeyEquipLvUp] = tempBtn

    return tempBtn
end

--- 创建装备属性页的操作按钮（强化、进阶、替换）
function MyFormationLayer:createEquipOptBtn(parent, parentSize, resTypeSub, equipData)
    if not equipData then
        return
    end
    local showExtra = false
    if ResourceSubIsTreasure(resTypeSub) then
        require("Config.TreasureModel")
        local tempModel = TreasureModel.items[equipData.TreasureModelId]
        showExtra = tempModel.maxStep > 0
    else
        require("Config.EquipModel")
        local tempModel = EquipModel.items[equipData.EquipModelId]
        showExtra = tempModel and tempModel.colorLV >= 4
    end

    local function getEquipIndex()
        local ret = 0
        local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
        -- 判断武器
        if tempSlot.Weapon and IdIsValid(tempSlot.Weapon.Id) then
            ret = ret + 1
            if tempSlot.Weapon.Id == equipData.Id then
                return ret
            end
        end
        -- 判断头盔
        if tempSlot.Helmet and IdIsValid(tempSlot.Helmet.Id) then
            ret = ret + 1
            if tempSlot.Helmet.Id == equipData.Id then
                return ret
            end
        end
        -- 项链
        if tempSlot.Necklace and IdIsValid(tempSlot.Necklace.Id) then
            ret = ret + 1
            if tempSlot.Necklace.Id == equipData.Id then
                return ret
            end
        end
        -- 衣服
        if tempSlot.Clothes and IdIsValid(tempSlot.Clothes.Id) then
            ret = ret + 1
            if tempSlot.Clothes.Id == equipData.Id then
                return ret
            end
        end
        -- 妖笺
        if tempSlot.Book and IdIsValid(tempSlot.Book.Id) then
            ret = ret + 1
            if tempSlot.Book.Id == equipData.Id then
                return ret
            end
        end
        return
    end

    local optBtnInfo = {}
    -- 强化
    table.insert(optBtnInfo, {
        text = TR("强化"),
        operateBtnTag = OperateBtnTag.eEquipEnhance,
        clickAction = function()
            -- 判断玩家是否开启装备强化
            local tempModuleId
            if ResourceSubIsTreasure(resTypeSub) then
                tempModuleId = ModuleSub.eTreasureLvUp
            else
                tempModuleId = ModuleSub.eEquipLvUp
            end
            print("tempModuleId", tempModuleId)
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(tempModuleId)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return
            end

            --- 新手引导逻辑开始
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 1234 then -- 箭头指向“强化”按钮
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束

            local scene = sharedDirector:getRunningScene()
            if scene and scene.__cname == "EquipmentScene" then -- 如果当前运行的Scene是装备页面，那么直接关闭队伍页面就可以了
                scene:initEquipData()
                scene:loadEquipView(EquipPageFlag.eEnhancePage, self.mSelectedIndex, getEquipIndex())
                self:removeFromParent()
            else
                sharedDirector:pushScene(require("Equipment.EquipmentScene").new({
                    currLayerFlag = EquipPageFlag.eEnhancePage,
                    slotId = self.mSelectedIndex,
                    entityId = equipData.Id,
                    returnCallback=function(selectSlotIndex)
                        print("selectSlotIndex", selectSlotIndex)
                        sharedDirector:popScene()
                        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                        -- (这里要求关闭装备强化页面时自动回到战斗节点页面中去)
                        if eventId == 116 then -- 箭头指向第2关战斗按钮
                            self.mGuideLayer = nil
                            if self.onCloseCallback then
                                self.onCloseCallback(self)
                            else
                                if not tolua.isnull(self) then
                                    self:removeFromParent()
                                end
                            end
                        else
                            if selectSlotIndex and selectSlotIndex > 0 and selectSlotIndex <= self.mFormationInfo.slotCount then
                                if selectSlotIndex ~= self.mFormationInfo.slotCount and not self:slotIsOpen(selectSlotIndex) then
                                    self:refreshOnSelItemChanged()
                                    self:refreshPlayerAttrs()
                                    return
                                end
                                self.mSmallSliderView:setSelectItemIndex(selectSlotIndex - 1)
                            else
                                self:refreshOnSelItemChanged()
                                self:refreshPlayerAttrs()
                            end
                        end
                    end
                }))
            end
        end
    })
    -- 精炼或洗炼
    if showExtra then
        table.insert(optBtnInfo, {
            text = ResourceSubIsTreasure(resTypeSub) and TR("进阶") or TR("进阶"),
            operateBtnTag = OperateBtnTag.eEquipStep,
            clickAction = function()
                local tempModuleId
                if ResourceSubIsTreasure(resTypeSub) then
                    tempModuleId = ModuleSub.eTreasureStepUp
                else
                    tempModuleId = ModuleSub.eEquipStepUp
                end
                -- 判断玩家是否开启装备洗炼／精炼
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(tempModuleId)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local scene = sharedDirector:getRunningScene()
                if scene and scene.__cname == "EquipmentScene" then -- 如果当前运行的Scene是装备页面，那么直接关闭队伍页面就可以了
                    scene:initEquipData()
                    scene:loadEquipView(EquipPageFlag.eExtraPage, self.mSelectedIndex, getEquipIndex())
                    self:removeFromParent()
                else
                local tempType
                if equipData.EquipModelId then
                    tempType = EquipModel.items[equipData.EquipModelId].typeID
                elseif equipData.TreasureModelId then
                    tempType = TreasureModel.items[equipData.TreasureModelId].typeID
                end
                    sharedDirector:pushScene(require("Equipment.EquipmentScene").new({
                        currLayerFlag = EquipPageFlag.eExtraPage,
                        slotId = self.mSelectedIndex,
                        type = tempType,
                        entityId = equipData.Id,
                        returnCallback=function(selectSlotIndex)
                            sharedDirector:popScene()
                            if selectSlotIndex and selectSlotIndex > 0 and selectSlotIndex <= self.mFormationInfo.slotCount then
                                if selectSlotIndex ~= self.mFormationInfo.slotCount and not self:slotIsOpen(selectSlotIndex) then
                                    self:refreshOnSelItemChanged()
                                    self:refreshPlayerAttrs()
                                    return
                                end
                                self.mSmallSliderView:setSelectItemIndex(selectSlotIndex - 1)
                            else
                                self:refreshOnSelItemChanged()
                                self:refreshPlayerAttrs()
                            end
                        end
                    }))
                end
            end
        })
    end

    -- 神纹是否开启
    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGodIndia)
    if isOpen then
        table.insert(optBtnInfo, {
            text          = TR("神纹"),
            operateBtnTag = OperateBtnTag.eGodIndia,
            clickAction   = function()
                -- 判断玩家是否开启神纹
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndia)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                sharedDirector:pushScene(require("Equipment.EquipmentScene").new({
                    currLayerFlag  = EquipPageFlag.eGodIndiaPage,
                    slotId         = self.mSelectedIndex,
                    entityId       = equipData.Id,
                    returnCallback =function(selectSlotIndex)
                        sharedDirector:popScene()
                        if selectSlotIndex and selectSlotIndex > 0 and selectSlotIndex <= self.mFormationInfo.slotCount then
                            if selectSlotIndex ~= self.mFormationInfo.slotCount and not self:slotIsOpen(selectSlotIndex) then
                                self:refreshOnSelItemChanged()
                                self:refreshPlayerAttrs()
                                return
                            end
                            self.mSmallSliderView:setSelectItemIndex(selectSlotIndex - 1)
                        else
                            self:refreshOnSelItemChanged()
                            self:refreshPlayerAttrs()
                        end
                    end
                }))
            end
        })
    end

    -- 更换
    table.insert(optBtnInfo, {
        text = TR("更换"),
        operateBtnTag = OperateBtnTag.eEquipReplace,
        clickAction = function()
            self:removeModalLayer()
            self.mModalLayer = require("Equipment.ChoiceEquipmentLayer").new({
                choice = "formation",
                slotId = self.mSelectedIndex,
                includeTypes = {resTypeSub},
                excludeList = {},
                returnCallback = function(selItem)
                    self:replaceEquipmentRequest(equipData, selItem)
                end,
            })
            self:addChild(self.mModalLayer)
            print("点击更换按钮")
        end
    })

    local btnStartPosX = parentSize.width / 2 - (#optBtnInfo - 1) / 2 * 160
    for index, item in pairs(optBtnInfo) do
        item.normalImage = "c_8.png"
        item.fontSize = 24
        item.fontName = _FONT_BUTTON
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.outlineSize = 2
        item.position = cc.p(btnStartPosX + (index - 1) * 160, 35)

        local tempBtn = ui.newButton(item)
        parent:addChild(tempBtn)

        if item.operateBtnTag then
            self.mOperateBtnList[item.operateBtnTag] = tempBtn
        end

        -- 小红点
        local slotId = self.mSelectedIndex
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            if item.operateBtnTag == OperateBtnTag.eEquipStep then
                if CalcPrefData:getSlotEquipCanStep(slotId) then
                    redDotData = 1
                end
            end

            if item.operateBtnTag == OperateBtnTag.eGodIndia then
                if CalcPrefData:havePreferableGodIndiaSmall(slotId) then
                    redDotData = 1
                end

                if CalcPrefData:havePreferableGodIndiaBig(slotId) then
                    redDotData = 1
                end
            end

            redDotSprite:setVisible(redDotData == 1)
        end
        local btnSize = ui.getImageSize(item.normalImage)
        local reddotSprite = ui.createBubble({position = cc.p(btnSize.width * 0.5 - 10, btnSize.height * 0.5 - 10)})
        tempBtn:getExtendNode2():addChild(reddotSprite)

        local eventNames = {}
        if item.operateBtTag == OperateBtnTag.eEquipStep then -- 装备进阶
            table.insert(eventNames, EventsName.eSlotRedDotPrefix .. tostring(slotId))
        elseif item.operateBtTag == OperateBtnTag.eGodIndia then -- 神纹
            table.insert(eventNames, EventsName.eSlotRedDotPrefix .. tostring(slotId))
        end
        Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(reddotSprite)
    end

end

--- 创建新妖灵属性页的操作按钮(升级、更换)
function MyFormationLayer:createNewWraithOptBtn(parent, parentSize)
    local optBtnInfo = {}
    -- 升级
    table.insert(optBtnInfo, {
        text = TR("升级"),
        operateBtnTag = OperateBtnTag.eNewWraithUpdate,
        clickAction = function()
            print("点击新妖灵升级按钮")
            self:removeModalLayer()

            local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
            local tempNewWraith = tempSlot.NewWraith and tempSlot.NewWraith[self.mSelNewWraithIndex] or nil
            if not tempNewWraith or not IdIsValid(tempNewWraith.Id) then
                ui.showFlashView({parent = self, text = TR("选中的妖灵卡槽为空")})
                return
            end
            tempNewWraith = NetworkResData:getNewWraith(tempNewWraith.Id)

            local oldAtrrs = self:getShowChangeAttr()
            self.mModalLayer = require("NewWraith.NewWraithUpdateLayer").new(tempNewWraith, function()
                self:refreshOnSelItemChanged()
                self:removeModalLayer()

                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                self:showAttrChangeEffect(tempList)

                -- 刷新Title栏上显示的代币数量
                self:refreshPlayerAttrs()
            end)
            self:addChild(self.mModalLayer)
        end
    })
    -- 更换
    table.insert(optBtnInfo, {
        text = TR("更换"),
        operateBtnTag = OperateBtnTag.eNewWraithReplace,
        clickAction = function()
            print("点击新妖灵更换按钮")
            self:choiceNewWraith()
        end
    })

    local btnStartPosX = parentSize.width / 2 - (#optBtnInfo - 1) / 2 * 250
    for index, item in pairs(optBtnInfo) do
        item.normalImage = "c_7.png"
        item.fontSize = 24
        item.fontName = _FONT_BUTTON
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.outlineSize = 2
        item.position = cc.p(btnStartPosX + (index - 1) * 250, 35)

        local tempBtn = ui.newButton(item)
        parent:addChild(tempBtn)

        if item.operateBtnTag then
            self.mOperateBtnList[item.operateBtnTag] = tempBtn
        end
    end
end

--- 创建宝石页面的操作按钮(更换、升级)
function MyFormationLayer:createGemOptBtn(parent, parentSize)
    local optBtnInfo = {}
    -- 升级
    table.insert(optBtnInfo, {
        normalImage = "c_76.png",
        text = TR("升级"),
        operateBtnTag = OperateBtnTag.eGemUpdate,
        position = cc.p(parentSize.width / 2 - 125,35),
        clickAction = function()
            print("点击宝石升级按钮")
            self:removeModalLayer()

            local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
            local tempGem = tempSlot.Gem and tempSlot.Gem[self.mSelGemIndex]
            if not tempGem or not IdIsValid(tempGem.Id) then
                ui.showFlashView({parent = self, text = TR("选中的妖灵卡槽为空")})
                return
            end
            tempGem = NetworkResData:getGem(tempGem.Id)

            local oldAtrrs = self:getShowChangeAttr()
            self.mModalLayer = require("Gem.GemLevelUpLayer").new({gemData = tempGem, callBack = function()
                self:refreshOnSelItemChanged()
                self:removeModalLayer()

                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                self:showAttrChangeEffect(tempList)
                -- 刷新Title栏上显示的代币数量
                self:refreshPlayerAttrs()
            end})

            self:addChild(self.mModalLayer)
        end
    })
    -- 更换
    table.insert(optBtnInfo, {
        normalImage = "c_76.png",
        text = TR("更换"),
        operateBtnTag = OperateBtnTag.eGemReplace,
        position = cc.p(parentSize.width / 2 + 125,35),
        clickAction = function()
            print("点击宝石更换按钮")
            self:choiceGem()
        end
    })

    -- 宝石一键上阵
    table.insert(optBtnInfo,{
        normalImage = "c_150.png",
        text = TR("一键\n上阵"),
        operateBtnTag = OperateBtnTag.eGemOneKey,
        position = cc.p(parentSize.width * 0.9,445),
        clickAction = function()
            print("点击宝石一键上阵")
            self:oneKeyGemCombatRequest()
        end
    })

    table.insert(optBtnInfo,{
        normalImage = "c_150.png",
        text = TR("Gỡ\nHết"),
        position = cc.p(parentSize.width * 0.9, 340),
        clickAction = function()
            self:oneKeyGemUnloadRequest()
        end
    })

    for index, item in pairs(optBtnInfo) do
        item.fontSize = 24
        item.fontName = _FONT_BUTTON
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.outlineSize = 1

        local tempBtn = ui.newButton(item)
        parent:addChild(tempBtn)

        if item.operateBtnTag then
            self.mOperateBtnList[item.operateBtnTag] = tempBtn
        end
    end    
end

--- 创建学员属性页的操作按钮（升级、突破、更换、时装）
function MyFormationLayer:createHeroOptBtn(parent, parentSize)
    local haveHero = self:slotHaveHero(self.mSelectedIndex)
    if not haveHero then
        return
    end

    local optBtnInfo = {}
    if self.mSelectedIndex == 1 then    -- 主角只能突破
        optBtnInfo = {
            {
                needCheckRedDot = true,
                text = TR("培养"),
                operateBtnTag = OperateBtnTag.eHeroBreakthrough,
                clickAction = function()
                -- 判断玩家是否开启学员突破
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end
                    require("Config.HeroModel")
                    local heroModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
                    local tempModel = HeroModel.items[heroModelId]
                    if not tempModel or getColorLvByQuality(tempModel.quality) < 3 and tempModel.specialType ~= 255 then
                        ui.showFlashView({parent = self, text = TR("白色和绿色武将不能突破"),})
                        return
                    end

                    --- 新手引导逻辑
                    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                    local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
                    if eventId and eventId == 1622 then -- 点击“突破”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                    --- 新手引导逻辑结束
                    local tempId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroId
                    sharedDirector:pushScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eBreakthrough,
                        NetworkResData:getHero(tempId), function()
                            sharedDirector:popScene()
                            if eventId and eventId == 1622 then -- 点击“突破”按钮
                                self.mGuideLayer = nil
                                if self.onCloseCallback then
                                    self.onCloseCallback(self)
                                else
                                    if not tolua.isnull(self) then
                                        self:removeFromParent()
                                    end
                                end
                            else
                                self:refreshPlayerAttrs()
                            end
                        end))
                end
            },
        }
        local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eFashion)
        if isOpen then
            table.insert(optBtnInfo,{
                needCheckRedDot = true,
                text = TR("时装"),
                operateBtnTag = OperateBtnTag.eFashion,
                clickAction = function()
                    -- 判断玩家是否开启学员时装
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eFashion)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end

                    self.mModalLayer = require("Formation.FashionLayer").new({
                        Id = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroId,
                        callback = function()
                            self.mFormationInfo.PlayerInfo.FashionModelId = NetworkResData:getPlayerInfo().FashionModelId
                            -- 刷新页面
                            self.mSmallSliderView:reloadData()
                            self.mBigSliderView:reloadData()
                            self:refreshOnSelItemChanged()
                            self:playSlotHeroEffect()
                        end
                    })
                    self:addChild(self.mModalLayer)
                end
            })
        end
    else -- 其他的可以 升级、突破、更换
        optBtnInfo = {
            {
                text = TR("升级"),
                operateBtnTag = OperateBtnTag.eHeroUpdate,
                clickAction = function()
                -- 判断玩家是否开启强化学员
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroLvUp)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end

                    --- 新手引导逻辑
                    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                    local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
                    if eventId and eventId == 11862  then-- 箭头指向升级按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                    --- 新手引导逻辑结束

                    local tempId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroId
                    sharedDirector:pushScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eUpdate,
                        NetworkResData:getHero(tempId), function()
                            sharedDirector:popScene()
                            if eventId and eventId == 11862 then -- 箭头指向第3关战斗按钮
                                self.mGuideLayer = nil
                                if self.onCloseCallback then
                                    self.onCloseCallback(self)
                                else
                                    if not tolua.isnull(self) then
                                        self:removeFromParent()
                                    end
                                end
                            else
                                self:refreshPlayerAttrs()
                            end
                        end))
                end
            },
            {
                text = TR("培养"),
                operateBtnTag = OperateBtnTag.eHeroBreakthrough,
                clickAction = function()
                -- 判断玩家是否开启学员突破
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end
                    require("Config.HeroModel")
                    local heroModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
                    local tempModel = HeroModel.items[heroModelId]
                    if not tempModel or getColorLvByQuality(tempModel.quality) < 4 then
                        ui.showFlashView({parent = self, text = TR("紫色和紫色以上人物才能突破"),})
                        return
                    end

                    local tempId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroId
                    sharedDirector:pushScene(require("Hero.HeroUpdateScene").new(2,
                        NetworkResData:getHero(tempId), function()
                            sharedDirector:popScene()
                            self:refreshPlayerAttrs()
                        end))
                end
            },
            {
                text = TR("更换"),
                operateBtnTag = OperateBtnTag.eHeroReplace,
                clickAction = function()
                    if (self.mModalLayer) then
                        self:removeChild(self.mModalLayer)
                        self.mModalLayer = nil
                    end

                    local idList, modelIdList = self:getSameNameExcept()
                    local tempModelId = nil
                    if self:slotHaveHero(self.mSelectedIndex) then
                        tempModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
                    end

                    self.mModalLayer = require("Hero.HeroSelectLayer").new(1, idList, modelIdList,
                        function(newHeroId)
                            local tempHero = NetworkResData:getHero(newHeroId)
                            for _, modelId in pairs(modelIdList) do
                                if tempHero.HeroModelId == modelId then
                                    ui.showFlashView({text = TR("同名人物不能同时上阵"),})
                                    return
                                end
                            end
                            self:replaceHeroRequest(nil, newHeroId)
                        end,
                        tempModelId
                    )
                    self:addChild(self.mModalLayer)
                end
            },
        }

        -- 妖化是否开启
        local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eDemon)
        if isOpen then
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eDemon)
            if isOpen then
                -- 资质15以上可以妖化
                local haveHero = self:slotHaveHero(self.mSelectedIndex)
                local heroModelId = haveHero and self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId or 0

                local heroModel = haveHero and HeroModel.items[heroModelId]  -- 当前学员模型
                local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
                local hero = tempSlot and tempSlot.Hero or NetworkResData:getHero(tempSlot and tempSlot.HeroId)

                if haveHero and heroModel and isSuperHero(heroModel.quality) then
                    table.insert(optBtnInfo, {
                        text          = TR("时装"),
                        operateBtnTag = OperateBtnTag.eDemon,
                        clickAction   = function ( ... )
                            local demonList = DemonModel and DemonModel.items and (DemonModel.items[heroModel.valueLv] or DemonModel.items[15])
                            local demonCfg = type(demonList) == "table" and (demonList[1] or demonList[0])
                            local needStep = (demonCfg and demonCfg.needHeroStep) or 0
                            if not hero or (hero.Step or 0) < needStep then
                                ui.showFlashView({text = string.format(TR("突破+%d,开启神将时装"), needStep)})
                                return
                            end

                            local tempLayer = require("Formation.DemonFashionSelectedLayer").new(hero, function ( ... )
                                self.mSmallSliderView:reloadData()
                                self.mBigSliderView:reloadData()
                                self:refreshOnSelItemChanged()
                            end)
                            self:addChild(tempLayer)
                        end
                    })
                end
            end
        end
    end

    local btnStartPosX = parentSize.width / 2 - (#optBtnInfo - 1) / 2 * 160
    for index, item in ipairs(optBtnInfo) do
        item.normalImage = "c_8.png"
        item.fontSize = 24
        item.fontName = _FONT_BUTTON
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.outlineSize = 2
        item.position = cc.p(btnStartPosX + (index - 1) * 160, 35)
        local tempBtn = ui.newButton(item)
        parent:addChild(tempBtn)

        if item.operateBtnTag then
            self.mOperateBtnList[item.operateBtnTag] = tempBtn
        end

        -- 小红点
        local slotId = self.mSelectedIndex
        local function dealRedDotVisible(redDotSprite)
            local redDotData = 0
            if item.operateBtnTag == OperateBtnTag.eHeroBreakthrough then
                if CalcPrefData:slotHeroCanStep(slotId) then
                    redDotData = 1
                end
            elseif item.operateBtnTag == OperateBtnTag.eRebirth then
                local activat, level, step = CalcPrefData:slotWarfareStatus(slotId)
                if activat or level or step then
                    redDotData = 1
                end
            end
            redDotSprite:setVisible(redDotData == 1)
        end
        local btnSize = ui.getImageSize(item.normalImage)
        local reddotSprite = ui.createBubble({position = cc.p(btnSize.width * 0.5 - 10, btnSize.height * 0.5 - 10)})
        tempBtn:getExtendNode2():addChild(reddotSprite)

        local eventNames = {}
        if item.operateBtTag == OperateBtnTag.eHeroBreakthrough then -- 突破按钮
            table.insert(eventNames, EventsName.ePropRedDotPrefix .. "16050001")
            table.insert(eventNames, EventsName.eSlotRedDotPrefix .. tostring(slotId))
        elseif item.operateBtnTag == OperateBtnTag.eRebirth then
            table.insert(eventNames, EventsName.eWarfareRedPrefix)
        end
        Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(reddotSprite)
    end
end

--- 获取该卡槽上需要显示变化的当前属性信息
--[[
-- 返回值
    {
        FAP:    -- 战斗力

        HP:     -- "血量"
        AP:     -- "攻击"
        DEF:    -- "防御"
        SPD:    -- "速度"
        RP:     -- "怒气"
        HIT:    -- "命中"
        DOD:    -- "闪避"
        CRI:    -- "暴击"
        TEN:    -- "抗暴"
        BLO:    -- "格挡"
        BOG:    -- "破击"
        CRID:   -- "必杀"
        TEND:   -- "守护"
        DAM:    -- "伤害值"
        CP:     -- "治疗值"
        BCP:    -- "被治疗值"
        CPR:    -- "治疗率%"
        BCPR:   -- "被治疗率%"
        DAMADD: -- "伤害"
        DAMCUT: -- "减伤"
        DAMADDR:    -- "伤害%"
        DAMCUTR:    -- "减伤%"
    }
 ]]
function MyFormationLayer:getShowChangeAttr()
    local ret = {
        FAP = 0,    -- 战斗力

        HP = 0,     -- "血量"
        AP = 0,     -- "攻击"
        DEF = 0,    -- "防御"
        SPD = 0,    -- "速度"
        RP = 0,     -- "怒气"
        HIT = 0,    -- "命中"
        DOD = 0,    -- "闪避"
        CRI = 0,    -- "暴击"
        TEN = 0,    -- "抗暴"
        BLO = 0,    -- "格挡"
        BOG = 0,    -- "破击"
        CRID = 0,   -- "必杀"
        TEND = 0,   -- "守护"
        DAM = 0,    -- "伤害值"
        CP = 0,     -- "治疗值"
        BCP = 0,    -- "被治疗值"
        CPR = 0,    -- "治疗率%"
        BCPR = 0,   -- "被治疗率%"
        DAMADD = 0, -- "伤害"
        DAMCUT = 0, -- "减伤"
        DAMADDR = 0,    -- "伤害%"
        DAMCUTR = 0,    -- "减伤%"
    }

    local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if tempSlot and tempSlot.Property then
        local property = tempSlot.Property
        for key, value in pairs(ret) do
            if key == "AP" then -- 攻击 AP = AP1 * (APR1 / 10000) + AP2 * (APR2 / 10000 + 1) + APAdd
                ret.AP = property.AP1 * (property.APR1 / 10000) + property.AP2 * (property.APR2 / 10000 + 1) + property.APAdd
                ret.AP = ret.AP + property.APHero * (property.APHeroR / 10000)
            elseif key == "DEF" then -- 防御 DEF = DEF1 * (DEFR1 / 10000 + 1) + DEF2 * (DEFR2 / 10000 + 1) + DEFAdd
                ret.DEF = property.DEF1 * (property.DEFR1 / 10000) + property.DEF2 * (property.DEFR2 / 10000 + 1) + property.DEFAdd
                ret.DEF = ret.DEF + property.DEFHero * (property.DEFHeroR / 10000)
            elseif key == "HP" then -- 血 HP = HP1 * (HPR1 / 10000) + HP2 * (HPR2 / 10000 + 1) + HPAdd
                ret.HP = property.HP1 * (property.HPR1 / 10000) + property.HP2 * (property.HPR2 / 10000 + 1) + property.HPAdd
                ret.HP = ret.HP + property.HPHero * (property.HPHeroR / 10000)
                ret.HP = ret.HP + ret.AP * (property.APToHPHeroR / 10000)
            elseif key == "FAP" then -- 战力
--                ret.FAP = tempSlot.FAP or 0
            else
                local tempValue = property[key]
                ret[key] = tempValue and (tempValue ~= INVALID_NUMBER) and tempValue or 0
            end
        end
    end

    return ret
end

-- 获取因为上阵某学员点亮的羁绊提示列表
--[[
-- 参数：
    heroModelId: 刚上阵的学员Id
-- 返回值的格式为：
    {
        {
            dataStr: 字符串
            color: 颜色
        },
        ...
    }
 ]]
function MyFormationLayer:getHeroOpenPrHintList(heroModelId, retList)
    local ret = retList or {}
    -- 获取某卡槽上的装备
    local function getSlotEquip(slotInfo)
        local ret = {}
        if slotInfo then
            if (slotInfo.Weapon and IdIsValid(slotInfo.Weapon.Id)) then
                ret[slotInfo.Weapon.EquipModelId] = slotInfo.Weapon.Id
            end
            if (slotInfo.Helmet and IdIsValid(slotInfo.Helmet.Id)) then
                ret[slotInfo.Helmet.EquipModelId] = slotInfo.Helmet.Id
            end
            if (slotInfo.Necklace and IdIsValid(slotInfo.Necklace.Id)) then
                ret[slotInfo.Necklace.EquipModelId] = slotInfo.Necklace.Id
            end
            if (slotInfo.Clothes and IdIsValid(slotInfo.Clothes.Id)) then
                ret[slotInfo.Clothes.EquipModelId] = slotInfo.Clothes.Id
            end
        end
        return ret
    end
    -- 获取某卡槽上的宝物
    local function getSlotTreasure(slotInfo)
        local ret = {}
        if slotInfo then
            if (slotInfo.Book and IdIsValid(slotInfo.Book.Id)) then
                ret[slotInfo.Book.TreasureModelId] = slotInfo.Book.Id
            end
            if (slotInfo.Horse and IdIsValid(slotInfo.Horse.Id)) then
                ret[slotInfo.Horse.TreasureModelId] = slotInfo.Horse.Id
            end
        end
        return ret
    end
    -- 获取已上阵的所有学员
    local function getFormationHero()
        local ret = {}
        table.foreach(self.mFormationInfo.SlotInfos, function(i, slotInfo)
            if (IdIsValid(slotInfo.HeroId)) then
                ret[slotInfo.HeroModelId] = slotInfo.HeroId
            end
        end)
        table.foreach(self.mFormationInfo.MateInfos, function(i, mate)
            if (IdIsValid(mate.HeroId)) then
                ret[mate.HeroModelId] = mate.HeroId
            end
        end)
        return ret
    end
    -- 判断是否有羁绊中的所有成员
    local heroList = getFormationHero()
    -- 判断上阵学员是否点亮某羁绊
    local function heroIsOpenPr(slotInfo, prItem)
        if prItem.typeID ~= ResourcetypeSub.eHero then
            return false
        end

        local heroInMember = false
        local prMemberList = ConfigFunc:getPrMember(prItem)
        for _, item in pairs(prMemberList) do
            for _, modelId in pairs(item) do
                if modelId == heroModelId or heroModelId == slotInfo.HeroModelId then
                    heroInMember = true
                    break
                end
            end

            local foundOne = false
            for _, modelId in pairs(item) do
                if heroList[modelId] then
                    foundOne = true
                end
            end
            if not foundOne then
                return false
            end
        end
        return heroInMember
    end
    -- 判断上阵学员当前的卡槽是否点亮了装备羁绊
    local function heroIsOpenEquipPr(slotInfo, prItem)
        if slotInfo.HeroModelId == heroModelId then
            local prMemberList = ConfigFunc:getPrMember(prItem)
            local memberList = prMemberList[1]

            if ResourceSubIsEquip(prItem.typeID) then
                local equipList = getSlotEquip(slotInfo)
                for _, modelId in pairs(memberList) do
                    if equipList[modelId] then
                        return true
                    end
                end
            elseif ResourceSubIsTreasure(prItem.typeID) then
                local treasureList = getSlotTreasure(slotInfo)
                for _, modelId in pairs(memberList) do
                    if treasureList[modelId] then
                        return true
                    end
                end
            end
        end
    end

    for index, slotItem in pairs(self.mFormationInfo.SlotInfos) do
        if slotItem.HeroModelId then
            local prInfoList = ConfigFunc:getHeroPrInfos(slotItem.HeroModelId)
            for i = 1, #prInfoList do
                -- 该学员点亮的学员羁绊 或 该学员点亮的装备羁绊
                if heroIsOpenPr(slotItem, prInfoList[i]) or heroIsOpenEquipPr(slotItem, prInfoList[i]) then
                    local heroName = HeroModel.items[slotItem.HeroModelId].name
                    table.insert(ret, {
                        dataStr = string.format(TR("{FBFE00}%s {06FF00}的 {FBFE00}［%s］{06FF00}已激活"), heroName, prInfoList[i].name),
                        color = ColorList.ccGreen,
                    })
                end
            end
        end
    end

    return ret
end

-- 获取因为上阵某装备点亮的羁绊提示列表
--[[
-- 参数：
    equipModelId：装备模型Id
    equipId:装备实例Id
    retList：
-- 返回值的格式为：
    {
        {
            dataStr: 字符串
            color: 颜色
        },
        ...
    }
 ]]
function MyFormationLayer:getEquipOpenPrHintList(equipModelId, equipId, retList)
    local slotInfo = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if not slotInfo or not slotInfo.HeroModelId then
        return retList or {}
    end

    -- 获取某卡槽上的装备
    local function getSlotEquip(slotInfo)
        local ret = {}
        if slotInfo then
            if (slotInfo.Weapon and IdIsValid(slotInfo.Weapon.Id)) then
                ret[slotInfo.Weapon.EquipModelId] = slotInfo.Weapon.Id
            end
            if (slotInfo.Helmet and IdIsValid(slotInfo.Helmet.Id)) then
                ret[slotInfo.Helmet.EquipModelId] = slotInfo.Helmet.Id
            end
            if (slotInfo.Necklace and IdIsValid(slotInfo.Necklace.Id)) then
                ret[slotInfo.Necklace.EquipModelId] = slotInfo.Necklace.Id
            end
            if (slotInfo.Clothes and IdIsValid(slotInfo.Clothes.Id)) then
                ret[slotInfo.Clothes.EquipModelId] = slotInfo.Clothes.Id
            end
        end
        return ret
    end

    local ret = retList or {}
    local prInfoList = ConfigFunc:getHeroPrInfos(slotInfo.HeroModelId)
    -- 装备激活的羁绊
    for i = 1, #prInfoList do
        if prInfoList[i].typeID ~= ResourcetypeSub.eHero then
            local prMemberList = ConfigFunc:getPrMember(prInfoList[i])
            local memberList = prMemberList[1]
            for _, modelId in pairs(memberList) do
                if modelId == equipModelId then
                    local heroName = HeroModel.items[slotInfo.HeroModelId].name
                    table.insert(ret, {
                        dataStr = string.format(TR("{FBFE00}%s {06FF00}的 {FBFE00}［%s］{06FF00}已激活"), heroName, prInfoList[i].name),
                        color = ColorList.ccGreen,
                    })
                    break
                end
            end
        end
    end

    -- 获取该卡槽上当前装备的套装提示
    local function getSlotEquipGroupHint()
        local equipModel = EquipModel.items[equipModelId]
        if not equipModel or not equipModel.equipGroupID then
            return 0
        end

        local groupModelIds= ConfigFunc:getGroupModelIds(equipModelId, equipId)
        local equipGroupModel = ConfigFunc:getEquipGroupList(equipModel.equipGroupID)
        local equipGrpAct = EquipGroupActiveRelation.items[equipModel.equipGroupID]
        if not equipGrpAct or not equipGroupModel or not groupModelIds or #groupModelIds == 0 then
            return 0
        end
        local groupCount = 0
        local equipList = getSlotEquip(slotInfo)
        for index, item in pairs(groupModelIds) do
            if equipList[item] then
                groupCount = groupCount + 1
            end
        end
        local foundSame = false
        for _, item in pairs(ret) do
            if item.groupCount == groupCount then
                foundSame = true
                break
            end
        end
        if equipGrpAct[groupCount] and not foundSame then
            local valueStrList = {}
            for key, item in pairs(equipGrpAct[groupCount]) do
                local fightAttrEnum = ConfigFunc:getFightAttrEnumByName(key)
                if fightAttrEnum > 0 and type(item) == "number" and item ~= 0 then
                    if ConfigFunc:fightAttrIsPercent(key) then
                        local tempStr = string.format("%s%+d%%", FightattrName[fightAttrEnum], item / 100)
                        table.insert(valueStrList, tempStr)
                    elseif ConfigFunc:fightAttrIsThirdAttr(key) then
                        local tempStr = string.format("%s:%+d%%", FightattrName[fightAttrEnum], item)
                        table.insert(valueStrList, tempStr)
                    else
                        local tempStr = string.format("%s%+d", FightattrName[fightAttrEnum], item)
                        table.insert(valueStrList, tempStr)
                    end
                end
            end

            table.insert(ret, {
                dataStr = string.format(TR("激活{FBFE00}%d{06FF00}套件效果,%s"), groupCount, table.concat(valueStrList, "；")),
                color = ColorList.ccGreen,
                groupCount = groupCount,
            })
        end
    end
    getSlotEquipGroupHint()

    return ret
end

-- 获取属性变化提示内容列表
--[[
-- 参数
    oldAttr：原来的属性
    newAttr：最新的属性
-- 返回值的格式为：
    {
        {
            dataStr: 字符串
            color: 颜色
        },
        ...
    }
 ]]
function MyFormationLayer:getAttrChangeHintList(oldAttr, newAttr, retList)
    if not oldAttr or not newAttr then
        return retList or {}
    end
    local ret = retList or {}
    for key, value in pairs(newAttr) do
        local tempValue = value - (oldAttr[key] or 0)
        if tempValue ~= 0 then
            local tempColor = tempValue < 0 and cc.c3b(0xFF, 0x00, 0x00) or ColorList.ccGreen
            if key == "FAP" then -- 战力
                table.insert(ret, {
                    dataStr = string.format(TR("战力:%+d"), tempValue),
                    color = tempColor,
                })
            else
                local tempName = FightattrName[ConfigFunc:getFightAttrEnumByName(key)]
                local valueStr = getAttrViewStr(key, tempValue)
                table.insert(ret, {
                    dataStr = string.format("%s:%s", tempName, valueStr),
                    color = tempColor,
                })
            end
        end
    end

    return ret
end

--- 显示属性变化效果
--[[
-- 参数
    effectStrList: 需要显示的内容列表，数据格式为：
    {
        {
            dataStr: 字符串
            color: 颜色
        },
        ...
    }
 ]]
function MyFormationLayer:showAttrChangeEffect(effectStrList)
    if not effectStrList then
        return
    end

    local delayTime = 0.3
    for _, value in pairs(effectStrList) do
        local tempColor = (type(value) == "table") and value.color or ColorList.ccGold
        local tempStr = (type(value) == "table") and value.dataStr or value
        ui.showFlashView({
            parent = nil,
            image = "",
            scale = 1,
            text = tempStr,
            textColor = tempColor,
            textSize = 26,
            fontName = _FONT_PANGWA,
            beginPos = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5),
            delayTime = delayTime,
            duration = 1,
            outlineColor = ColorList.ccOutline,
        })
        delayTime = delayTime + 0.5
    end
end

--- 更换小伙伴
function MyFormationLayer:replaceMate(mateSlotIndex)
    if (self.mModalLayer) then
        self:removeChild(self.mModalLayer)
        self.mModalLayer = nil
    end
    local idList, modelIdList = self:getSameNameExcept()
    local tempModelId = nil
    if self:slotHaveHero(mateSlotIndex, true) then
        tempModelId = self.mFormationInfo.MateInfos[mateSlotIndex].HeroModelId
    end
    self.mModalLayer = require("Hero.HeroSelectLayer").new(1, idList, modelIdList,
        function(newHeroId)
            self:replaceMateRequest(mateSlotIndex, nil, newHeroId)
        end,
        tempModelId
    )
    self:addChild(self.mModalLayer)
end

--- 卸下小伙伴
function MyFormationLayer:takeOffMate(mateSlotIndex)
    self:takeOffMateRequest(mateSlotIndex)
end

-- 更换装备数据请求
function MyFormationLayer:replaceEquipmentRequest(oldEquip, newEquip)
    local tmepEquip = newEquip
    if (not IdIsValid(tmepEquip.Id)) then
        print("newEquip is not valid")
        return
    end
    -- 空字符串的卡槽表示不变；EMPTY_ENTITY_ID的卡槽表示卸下；有有效Id的卡槽标上上阵
    local combatId = oldEquip and oldEquip.Id and oldEquip.Id == tmepEquip.Id and EMPTY_ENTITY_ID or tmepEquip.Id
    local tempData   -- {卡槽Id, 武器, 头盔, 衣服, 项链, 兵书, 战马}
    if tmepEquip.typeID == ResourcetypeSub.eWeapon then -- "武器"
        tempData = {self.mSelectedIndex, combatId, "", "", "", "", ""}
    elseif tmepEquip.typeID == ResourcetypeSub.eHelmet then -- "头部"
        tempData = {self.mSelectedIndex, "", combatId, "", "", "", ""}
    elseif tmepEquip.typeID == ResourcetypeSub.eClothes then   -- "衣服"
        tempData = {self.mSelectedIndex, "", "", combatId, "", "", ""}
    elseif tmepEquip.typeID == ResourcetypeSub.eNecklace then  -- "项链"
        tempData = {self.mSelectedIndex, "", "", "", combatId, "", ""}
    elseif tmepEquip.typeID == ResourcetypeSub.eBook then  -- "兵书"
        tempData = {self.mSelectedIndex, "", "", "", "", combatId, ""}
    elseif tmepEquip.typeID == ResourcetypeSub.eHorse then -- "战马"
        tempData = {self.mSelectedIndex, "", "", "", "", "", combatId}
    else
        print("unknown equipment type id:", tmepEquip.typeID)
        return
    end
    --  不改变上阵宠物
    table.insert(tempData, "")

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "OneKeyEquipCombat", tempData,
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 刷新页面
                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                if combatId ~= "" then
                    self:getEquipOpenPrHintList(tmepEquip.EquipModelId or tmepEquip.TreasureModelId, tmepEquip.Id, tempList)
                end
                self:showAttrChangeEffect(tempList)
            end
        end)
end

-- 更换学员数据请求
function MyFormationLayer:replaceHeroRequest(oldHero, newHeroId)
    if (not IdIsValid(newHeroId)) then
        print("newHeroId is not Valid")
        return
    end

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "HeroCombat", {self.mSelectedIndex, newHeroId},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                self:removeModalLayer()

                -- 刷新页面
                self.mSmallSliderView:reloadData()
                self.mBigSliderView:reloadData()
                self:refreshOnSelItemChanged()
                self:playSlotHeroEffect()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                local heroModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
                self:getHeroOpenPrHintList(heroModelId, tempList)
                self:showAttrChangeEffect(tempList)
                NetworkResData:computeDashiInfo()
            end
        end)
end

-- 更换宠物数据请求
function MyFormationLayer:replacePetRequest(oldPet, newPetId)
    --if (not IdIsValid(newPetId)) then
    --    print("newPetId is not Valid")
    --    return
    --end

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)    --
    HttpRequest("Pet", "PetCombat", {self.mSelectedIndex, newPetId},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                self:removeModalLayer()

                -- 刷新页面
                self.mSmallSliderView:reloadData()
                self.mBigSliderView:reloadData()
                self:refreshOnSelItemChanged()
                self:playSlotHeroEffect()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                local heroModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
                --self:getHeroOpenPrHintList(heroModelId, tempList)
                self:showAttrChangeEffect(tempList)
                NetworkResData:computeDashiInfo()
            end
        end)
end

-- 更换小伙伴的数据请求
function MyFormationLayer:replaceMateRequest(mateSoltId, oldHero, newHeroId)
    if (not IdIsValid(newHeroId)) then
        print("newHero is not Valid")
        return
    end

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "MateinfoCombat", {mateSoltId, newHeroId}, -- SlotId = mateSoltId, HeroId = newHeroId
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                self:removeModalLayer()

                -- 更新小伙伴卡槽信息
                if retVal.Value and retVal.Value.MateInfo then
                    for index, item in pairs(retVal.Value.MateInfo) do
                        NetworkResData:updateMateSlotInfo(item, item.SlotId or mateSoltId)
                    end
                else
                    local tempHero = NetworkResData:getHero(newHeroId)
                    NetworkResData:updateMateSlotInfo({HeroId = newHeroId,
                        HeroModelId = tempHero.HeroModelId, SlotId = mateSoltId}, mateSoltId)
                end

                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                local heroModelId = self.mFormationInfo.MateInfos[mateSoltId].HeroModelId
                self:getHeroOpenPrHintList(heroModelId, tempList)
                self:showAttrChangeEffect(tempList)
            end
        end)
end

-- 卸下小伙伴的数据请求
function MyFormationLayer:takeOffMateRequest(mateSlotIndex)
    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "MateinfoCombat", {mateSlotIndex, EMPTY_ENTITY_ID}, -- SlotId = mateSlotIndex, HeroId = ""
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 更新小伙伴卡槽信息
                if retVal.Value and retVal.Value.MateInfo then
                    for index, item in pairs(retVal.Value.MateInfo) do
                        NetworkResData:updateMateSlotInfo(item, item.SlotId or mateSlotIndex)
                    end
                else
                    NetworkResData:updateMateSlotInfo({HeroId = EMPTY_ENTITY_ID,
                        HeroModelId = 0, SlotId = self.mCurrMateSlotIndex }, mateSlotIndex)
                end
            end
            -- 刷新页面
            self:refreshOnSelItemChanged()
            --
            local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
            self:showAttrChangeEffect(tempList)
        end)
end

-- 一键上阵的数据请求
function MyFormationLayer:oneKeyReplaceRequest(oneKeyItems)
    if not oneKeyItems then
        print("onKeyItems is nil, so return")
        return
    end

    local tempData = {
        self.mSelectedIndex,
        oneKeyItems.Weapon and oneKeyItems.Weapon.Id or "",
        oneKeyItems.Helmet and oneKeyItems.Helmet.Id or "",
        oneKeyItems.Clothes and oneKeyItems.Clothes.Id or "",
        oneKeyItems.Necklace and oneKeyItems.Necklace.Id or "",
        oneKeyItems.Book and oneKeyItems.Book.Id or "",
        oneKeyItems.Horse and oneKeyItems.Horse.Id or "",
        "" -- 不改变战宠
    }

    local oldSlotEquip = NetworkResData:getFormationEquipModel(self.mSelectedIndex)
    local oldSlotTrease = NetworkResData:getFormationTreasureModel(self.mSelectedIndex)

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "OneKeyEquipCombat", tempData,
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 刷新页面
                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                -- 添加达成的羁绊提示
                if oneKeyItems.Weapon and oneKeyItems.Weapon.Id and not oldSlotEquip[oneKeyItems.Weapon.EquipModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Weapon.EquipModelId, oneKeyItems.Weapon.Id, tempList)
                end
                if oneKeyItems.Helmet and oneKeyItems.Helmet.Id and not oldSlotEquip[oneKeyItems.Helmet.EquipModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Helmet.EquipModelId, oneKeyItems.Helmet.Id, tempList)
                end
                if oneKeyItems.Clothes and oneKeyItems.Clothes.Id and not oldSlotEquip[oneKeyItems.Clothes.EquipModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Clothes.EquipModelId, oneKeyItems.Clothes.Id, tempList)
                end
                if oneKeyItems.Necklace and oneKeyItems.Necklace.Id and not oldSlotEquip[oneKeyItems.Necklace.EquipModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Necklace.EquipModelId, oneKeyItems.Necklace.Id, tempList)
                end
                if oneKeyItems.Book and oneKeyItems.Book.Id and not oldSlotTrease[oneKeyItems.Book.TreasureModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Book.TreasureModelId, oneKeyItems.Book.Id, tempList)
                end
                if oneKeyItems.Horse and oneKeyItems.Horse.Id and not oldSlotTrease[oneKeyItems.Horse.TreasureModelId] then
                    self:getEquipOpenPrHintList(oneKeyItems.Horse.TreasureModelId, oneKeyItems.Horse.Id, tempList)
                end
                self:showAttrChangeEffect(tempList)
            end
        end)
end

-- 装备一键强化的数据请求
function MyFormationLayer:oneKeyEquipLvUpRequest()
    local slotInfo = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if not slotInfo or not IdIsValid(slotInfo.HeroId) then
        return
    end

    require("Config.EquipModel")
    require("Config.EquipLvUpuseRelation")

    -- 构造参数列表
    local playerInfo = NetworkResData:getPlayerInfo()
    local maxEquipLv = (playerInfo and playerInfo.Lv or 1) * 2
    local paramsAttay, isAllTop, enoughGold = {}, true, false
    for _, typeName in pairs({"Weapon", "Helmet", "Clothes", "Necklace"}) do
        local tempEquip = slotInfo[typeName]
        if tempEquip and IdIsValid(tempEquip.Id) then
            table.insert(paramsAttay, tempEquip.Id)
            if (tempEquip.Lv or 0) < maxEquipLv then
                isAllTop = false

                -- 判断金币是否够升一级 (nil-safe when Lv > 240 in unlimited level mode)
                local equipModel = EquipModel.items[tempEquip.EquipModelId]
                local lvUpUseItem = equipModel and EquipLvUpuseRelation.items[equipModel.colorLV]
                local costRow = lvUpUseItem and lvUpUseItem[tempEquip.Lv]
                local cost = (costRow and costRow.lvUpUseNum) or 0
                if NetworkResData:getPlayerAttr(ResourcetypeSub.eGold) >= cost then
                    enoughGold = true
                end
            end
        end
    end
    if isAllTop or #paramsAttay == 0 then
        ui.showFlashView({parent = self, text = TR("没有装备可以继续升级"),})
        return
    end

    -- 判断金币是否足够
    if not enoughGold then
        showGoldNotEnough()
        return
    end

    local requestedSlot = self.mSelectedIndex
    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Equip", "OneKeyEquipLvUp", {paramsAttay},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 播放强化成功的音效
                playEffect("sound_zb_qianghua.mp3")

                -- 刷新装备等级
                local equipsInfo = type(retVal.Value) == "table" and retVal.Value.EquipsInfo
                if type(equipsInfo) == "table" then
                    for _, item in pairs(equipsInfo) do
                        NetworkResData:modifyEquipItem(item)
                    end
                end

                -- 刷新页面
                self:refreshOnSelItemChanged()
                -- 刷新标题栏中属性
                self:refreshPlayerAttrs()

                -- 播放属性变化特效
                if self.mSelectedIndex == requestedSlot then
                    local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                    self:showAttrChangeEffect(tempList)
                end
            end
        end)
end

-- 一键上阵宝石的数据请求
function MyFormationLayer:oneKeyGemCombatRequest( ... )
    local slotInfo = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if not IdIsValid(slotInfo.HeroId) then
        return
    end

    if table.nums(NetworkResData:getGemList({unbattle = true, noClone = true})) <= 0 then
        ui.showFlashView({parent = self,text = TR("你当前没有灵石可以上阵了!")})
        return
    end

    if CalcPrefData and CalcPrefData.setPreferableGemNotReady then
        CalcPrefData:setPreferableGemNotReady(self.mSelectedIndex)
    end
    if not CalcPrefData:havePreferableGem(self.mSelectedIndex) then
        ui.showFlashView({parent = self,text = TR("你当前的上阵灵石都是最优的了!")})
        return
    end

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "GemOneKeyCombat", {self.mSelectedIndex},function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 刷新页面
            self:refreshOnSelItemChanged()
            --
            local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
            self:showAttrChangeEffect(tempList)
        end
    end)
end

function MyFormationLayer:oneKeyGemUnloadRequest()
    local slotInfo = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    local hasGem = false
    for _, g in pairs(slotInfo.Gem or {}) do
        if IdIsValid(g.Id) then
            hasGem = true
            break
        end
    end
    if not hasGem then
        ui.showFlashView({parent = self, text = TR("Chưa có đá nào đang trang bị!")})
        return
    end

    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "GemOneKeyUnload", {self.mSelectedIndex},function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:refreshOnSelItemChanged()
            local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
            self:showAttrChangeEffect(tempList)
        end
    end)
end

-- 更换新妖灵的数据请求
function MyFormationLayer:replaceNewWraithRequest(newWarithId)
    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "NewWraithCombat", {self.mSelectedIndex, self.mSelNewWraithIndex, newWarithId}, 
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 刷新页面
                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                self:showAttrChangeEffect(tempList)
            end
        end)
end

-- 宝石上阵的数据请求
function MyFormationLayer:GemCombatRequest(gemId)
    local oldAtrrs = self:getShowChangeAttr()
    LoadingWait:begin(self)
    HttpRequest("Slot", "GemCombat", {self.mSelectedIndex, self.mSelGemIndex, gemId},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 刷新页面
                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                self:showAttrChangeEffect(tempList)
            end
        end)
end

-- 获取选择学员的排除列表
-- 返回排除的实例Id列表和模型Id列表
function MyFormationLayer:getSelHeroExcept()
    local retIdList, retModelIdList = {}, {}

    -- 当前卡槽
    local currSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    local tempList = NetworkResData:getFormationHeroModel()
    for index, item in pairs(tempList) do
        if not (currSlot and currSlot.HeroId and currSlot.HeroModelId == index) then
            table.insert(retModelIdList, index)
        end
    end

    tempList = NetworkResData:getInFormationHero()
    for index, item in pairs(tempList) do
        table.insert(retIdList, index)
    end

    return retIdList, retModelIdList
end

-- 获取选择宠物的排除列表
-- 返回排除的实例Id列表和模型Id列表
function MyFormationLayer:getSelPetExcept()
    local retIdList, retModelIdList = {}, {}

    -- 当前卡槽
    local slotInfo = self.mFormationInfo.SlotInfos
    
    for k, v in pairs(slotInfo) do
        if v.Pet and next(v.Pet)~=nil then
            if PetHelper.isPetInTeam(v.Pet.Id) then
                table.insert(retIdList, v.Pet.Id)
                table.insert(retModelIdList, v.Pet.ModelId)
            end
        end
    end

    return retIdList, retModelIdList
end

-- 返回排除同名人物信息实体ID和模型ID
function MyFormationLayer:getSameNameExcept()
    local retIdList, retModelIdList = {}, {}
    local tempList = NetworkResData:getFormationHeroModel()
    for index, item in pairs(tempList) do
        table.insert(retModelIdList, index)
    end
    tempList = NetworkResData:getInFormationHero()
    for index, item in pairs(tempList) do
        table.insert(retIdList, index)
    end

    return retIdList, retModelIdList
end

function MyFormationLayer:createLianti(parent)
    print("创建炼体界面")

        --炼魂大师
    local lianhunBtn = ui.newButton({
        normalImage = "lhds_15.png",
        position = cc.p(543, 166),
        clickAction = function()
            local tempLayer = require("Hero.LianHunDaShiLayer").new({
            })
            self:addChild(tempLayer)
        end
    })
    parent:addChild(lianhunBtn)
    --属性预览
    local attrBtn = ui.newButton({
        normalImage = "lhds_16.png",
        position = cc.p(543, 50),
        clickAction = function()
            local messageBox = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                closeBtnImage = "c_15.png",
                title = TR("总加成"),
                color4B = cc.c4b(0, 0, 0, 120),
                DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
                local hero = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
                --创建头像
                local playerHead = require("Common.CardNode").new({
                    isBigCard = false, 
                    isTouchEnabled = true, 
                    onClickCallback = function()
                    end,
                })
                playerHead:setHero({HeroModelId = hero.HeroModelId or 0}, {}, false, nil, nil)
                playerHead:setPosition(cc.p(msgBoxBgSize.width / 2, msgBoxBgSize.height * 0.65))
                msgBoxBgSprite:addChild(playerHead,1)
                --初始化头像边框
                local iconBg = cc.Sprite:create("c_3.png")
                iconBg:setPosition(cc.p(msgBoxBgSize.width / 2, msgBoxBgSize.height * 0.65))
                msgBoxBgSprite:addChild(iconBg)
                --显示体脉等级
                local titleLabel = ui.newLabel{
                    text = TR("当前人物体脉等级:"),
                    size = 28,
                    color = ColorList.ccBlack,
                }
                titleLabel:setPosition(cc.p(msgBoxBgSize.width / 2 - 50, msgBoxBgSize.height * 0.5))
                msgBoxBgSprite:addChild(titleLabel)
                local heroInfo = NetworkResData:getHero(hero.HeroId)
                -- dump(heroInfo)
                local lvlabel = ui.newLabel{
                    text = string.format(TR("等级.%s"),heroInfo.LiantiLv),
                    size = 26,
                    color = ColorList.ccGreen,
                    needShadow = true,
                    font = _FONT_TITLE,
                    needOutLine = true,
                }
                lvlabel:setAnchorPoint(0, 0.5)
                lvlabel:setPosition(cc.p(msgBoxBgSize.width / 2 + 90, msgBoxBgSize.height * 0.5))
                msgBoxBgSprite:addChild(lvlabel)
                local tempText = {TR("血量:"),TR("防御:"),TR("攻击:"),TR("伤害:"),TR("免伤:")}
                local tempDec = nil
                local info = LiantiLvRelation.items[heroInfo.LiantiLv] or LiantiLvRelation.items[table.maxn(LiantiLvRelation.items)]
                local labelPos = {
                    cc.p(msgBoxBgSize.width / 4 - 50, msgBoxBgSize.height * 0.4),
                    cc.p(msgBoxBgSize.width / 2 + 50, msgBoxBgSize.height * 0.4),
                    cc.p(msgBoxBgSize.width / 4 - 50, msgBoxBgSize.height * 0.32),
                    cc.p(msgBoxBgSize.width / 2 + 50, msgBoxBgSize.height * 0.32),
                    cc.p(msgBoxBgSize.width / 4 - 50, msgBoxBgSize.height * 0.24),
                }
                if info then
                    local shuXinDec = {
                        info.HPADD,
                        info.DEFADD,
                        info.APADD,
                        info.DAMADD,
                        info.DAMCUT,
                    }
                    for i=1,#tempText do
                        local showLabel = ui.newLabel{
                            text = string.format("%s{127206}+%s",tempText[i],shuXinDec[i]),
                            size = 26,
                            color = ColorList.ccBlack,
                        }
                        showLabel:setAnchorPoint(cc.p(0, 0.5))
                        showLabel:setPosition(labelPos[i])
                        msgBoxBgSprite:addChild(showLabel)
                    end
                end
                     
            end,
            })
            self:addChild(messageBox)
        end
    })
    parent:addChild(attrBtn)
end


return MyFormationLayer
