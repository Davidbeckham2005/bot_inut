--[[
    文件名：NewArtifactLayer
	描述：新的进阶大师
	创建人：黄涛（大）
	创建时间：2015.11.12
-- ]]
local Equip = require("Equipment.EquipmentCommon")
local Ctrl = require("Common.Ctrl")


local NewArtifactLayer = class("EquipmentComposeLayer", function()
    return cc.Node:create()
end)

local equipmentEnum = {
    ResourcetypeSub.eWeapon,    -- "武器"
    ResourcetypeSub.eHelmet,    -- "头部"
    ResourcetypeSub.eClothes,    -- "衣服"
    ResourcetypeSub.eNecklace,    -- "项链"
    ResourcetypeSub.eBook,    -- "妖笺"
    ResourcetypeSub.eHorse,    -- "御驾"
}

function NewArtifactLayer:ctor(pargrams)
    self.mBgSize = pargrams.nodeSize
    self.mParent = pargrams.parent
    self.mSelectIndex = 1
    self.mEntityId = pargrams.entityId


    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            self:onEnterTransitionFinish()
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)

    if pargrams.type then
       if pargrams.type == ResourcetypeSub.eWeapon then
           self.mSelectIndex = 1
       elseif pargrams.type == ResourcetypeSub.eHelmet then
           self.mSelectIndex = 2
       elseif pargrams.type == ResourcetypeSub.eClothes then
           self.mSelectIndex = 3
       elseif pargrams.type == ResourcetypeSub.eNecklace then
           self.mSelectIndex = 4
       elseif pargrams.type == ResourcetypeSub.eBook then
           self.mSelectIndex = 5
       elseif pargrams.type == ResourcetypeSub.eHorse then
           self.mSelectIndex = 6
       end
    end
    self:getInitData()
    self:createUi()
    self:createListView()
end

function NewArtifactLayer:getInitData()
    --获取阵容信息
    self.mPlayerInfor = NetworkResData:getFormationInfo(false)
    --神器进阶信息节点
    self.mNode = cc.Node:create()
    self:addChild(self.mNode,2)

    --装备进阶功能节点
    self.mStepNode = cc.Node:create()
    self:addChild(self.mStepNode,1)

    --
    self:refreshData()

    --神器信息
    self.mArtifactInfor = NetworkResData:getEquipArtifactInfo()
    self.mAddInfor = EquipArtifactRelation.items

    self.mEquipmentPos = {
        cc.p(405,460),
        cc.p(230,370),
        cc.p(230,190),
        cc.p(405,100),
        cc.p(580,190),
        cc.p(580,370),
    }
    self.mNameList = {
        TR("武器"),
        TR("头盔"),
        TR("衣服"),
        TR("项链"),
        TR("妖笺"),
        TR("御驾")
    }
end

function NewArtifactLayer:refreshData()
    self.mSlotlist = Equip.getSlotList()
end

function NewArtifactLayer:createUi()
    local heroNode = ui.newSprite("dz_26.png")
    heroNode:align(display.LEFT_BOTTOM, 15, 15)
    self:addChild(heroNode)

    local equipNode = ui.newScale9Sprite("dz_27.png")
    equipNode:setContentSize(500, 522)
    equipNode:setPosition(cc.p(self.mBgSize.width * 0.37,self.mBgSize.height * 0.51))
    self:addChild(equipNode)

    --中间圈
    local quan = ui.newSprite("jjds_7.png")
    quan:setPosition(cc.p(250,260))
    equipNode:addChild(quan)

    local equipinfo = ui.newScale9Sprite("dz_28.png")
    equipinfo:setContentSize(425, 522)
    equipinfo:setPosition(cc.p(self.mBgSize.width * 0.8,self.mBgSize.height * 0.51))
    self:addChild(equipinfo)
end

function NewArtifactLayer:onEnterTransitionFinish()
    self.mListview:jumpToIndex(self.mSelectIndex)
end

--创建神器列表
function NewArtifactLayer:createListView()
    local lstViewImageList = {
        "jjds_6.png",
        "jjds_5.png",
        "jjds_4.png",
        "jjds_3.png",
        "jjds_1.png",
        "jjds_2.png",
    }

    local cellHandler = function(parent, index)
        local cellSize = cc.size(parent:getContentSize().width, parent:getContentSize().height)
        local sprite = cc.Sprite:create(lstViewImageList[index])
        sprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))
        parent:addChild(sprite)

        --添加选中框
        if index == 1 then
            self.mSelectSprite = ui.newSprite("c_34.png")
            self.mSelectSprite:setPosition(cellSize.width * 0.5, cellSize.height * 0.5)
            parent:addChild(self.mSelectSprite)
        end

        -- 小红点逻辑
        do
            local function dealRedDotVisible(redDotSprite)
                local redDotData = 0
                if CalcPrefData:getArtifactEquipCanStep(equipmentEnum[index]) then
                    redDotData = 1
                end
                redDotSprite:setVisible(redDotData == 1)
            end
            local tempSprite = ui.createBubble({position = cc.p(cellSize.width * 0.8, cellSize.height * 0.8)})
            parent:addChild(tempSprite)
            Notification:registerAutoObserver(tempSprite, dealRedDotVisible, EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
            dealRedDotVisible(tempSprite)
        end
    end

    local tapHandler = function(listview, event, index,noClear)
        self.mSelectSprite:retain()
        self.mSelectSprite:removeFromParent()
        listview:getItem(index - 1):addChild(self.mSelectSprite)
        if not noClear then
            self.mEntityId = nil
        end
        self.mSelectIndex = index
        self:createEquipment(index)
        self.mParent._shenqiId = index
    end

    self.mListview = ui.newListView({
        direction   = "vertical",
        viewSize    = cc.size(135, 500),
        itemSize    = cc.size(135, 105),
        itemCount   = #lstViewImageList,
        cellHandler = cellHandler,
        tapHandler  = tapHandler,
        reverse     = false
    })
    self.mListview:setPosition(cc.p(15, 25))
    self.mListview:reloadData()
    self:addChild(self.mListview)
    tapHandler(self.mListview,nil,self.mSelectIndex,true)
end

function NewArtifactLayer:createEquipment(index,noShenqi)
    if self.mNode then
        self.mNode:removeAllChildren()
        self.mSelectSprite2 = nil
    end

    local tempData = {}    --当前加成信息
    local currentArtifactId = self.mArtifactInfor[index] and self.mArtifactInfor[index].Id or 0
    tempData = self.mAddInfor[currentArtifactId]

    local nextTempData = {} --下一级加成信息
    local nextArtifactID = 111
    if tempData then
        if tempData.needEquipNum == 6 then
            if tempData.Lv == 9 then
                nextArtifactID = index * 1000 + 101
            elseif tempData.Lv < 9 then
                nextArtifactID =  currentArtifactId + 5
            elseif tempData.Lv > 10 then
                nextArtifactID =  currentArtifactId + 5
            end
        else
            nextArtifactID = currentArtifactId + 1
        end
    end

    nextTempData = self.mAddInfor[nextArtifactID]

    self:createShenqiInfor(tempData, nextTempData, index,noShenqi)

    local equipmentInfor  = NetworkResData:getInFormationEquip(equipmentEnum[index])

    local Tempcount = 0
    for i = 1, 6 do
        if i > #self.mPlayerInfor.SlotInfos then
            --卡槽未开放的情况
            local tempCard = require("Common.CardNode").new({isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode)
                    ui.showFlashView({parent = self, text = TR("卡槽未解锁！")})
                end})
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            self.mNode:addChild(tempCard)
            tempCard:setPosition(self.mEquipmentPos[i])
        else
            if self.mPlayerInfor.SlotInfos[i].HeroModelId <= 0 then   --卡槽已经开放，未上阵
                local tempCard = require("Common.CardNode").new({isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode)
                        ui.showFlashView({parent = self, text = TR("请先上阵武将！")})
                    end})
                tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
                self.mNode:addChild(tempCard)
                tempCard:setPosition(self.mEquipmentPos[i])
            else
                local isFind = false
                for _,v in pairs(equipmentInfor) do
                    if v.slotId == i then
                        isFind = true
                        local equipInfor
                        local tempCard
                        if equipmentEnum[index] ~= ResourcetypeSub.eBook and equipmentEnum[index] ~=  ResourcetypeSub.eHorse then
                            equipInfor = NetworkResData:getEquipment(v.Id)
                        else
                            equipInfor = NetworkResData:getTreasure(v.Id)
                        end
                        local callfunc = function()
                            self:jinjieNode(index,v)
                            self.mEntityId = v.Id
                            self.mCard = tempCard
                            if not self.mSelectSprite2  then
                                self.mSelectSprite2 = ui.newSprite("c_34.png")
                                self.mSelectSprite2:setPosition(tempCard:getContentSize().width * 0.5, tempCard:getContentSize().height * 0.5)
                                tempCard:addChild(self.mSelectSprite2)
                            else
                                self.mSelectSprite2:retain()
                                self.mSelectSprite2:removeFromParent()
                                tempCard:addChild(self.mSelectSprite2)
                            end
                        end
                        tempCard = createCardNode({resourceTypeSub = equipmentEnum[index],  modelId = v.modelId, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eStep, CardShowAttr.eLevel}, instanceData = equipInfor,callFunc = callfunc,isTouch = true})
                        self.mNode:addChild(tempCard)
                        tempCard:setPosition(self.mEquipmentPos[i])

                        --创建品级

                        if equipmentEnum[index] ~= ResourcetypeSub.eBook and equipmentEnum[index] ~=  ResourcetypeSub.eHorse then

                            local pinji = EquipModel.items[v.modelId].itemLv

                            if EquipStepRelation.items[v.modelId] and EquipStepRelation.items[v.modelId][equipInfor.Step] then
                                pinji = pinji + EquipStepRelation.items[v.modelId][equipInfor.Step].itemLv
                            end

                            local temp = ui.newLabel({
                                text = string.format(TR("%d"), pinji),
                                size = 20,
                                needShadow = true,
                                font = _FONT_PANGWA,
                            })
                            tempCard:addChild(temp)
                            temp:setAnchorPoint(cc.p(0.5 ,1))
                            if tempData and pinji >= tempData.needItemLv then
                                temp:setColor(cc.c3b(6,255,0))
                            else
                                temp:setColor(cc.c3b(255,0,0))
                            end
                            temp:setPosition(cc.p(tempCard:getContentSize().width * 0.5, - 10))

                            -- 该装备头像的小红点
                            do
                                local function dealRedDotVisible(redDotSprite)
                                    local redDotData = 0

                                    if CalcPrefData:getArtifactEquipCanStep(equipmentEnum[index], i) and
                                            CalcPrefData:isMinItemLvEquip(equipmentEnum[index], i) then
                                        redDotData = 1
                                    end
                                    redDotSprite:setVisible(redDotData == 1)
                                end
                                local tempSize = tempCard:getContentSize()
                                local tempSprite = ui.createBubble({position = cc.p(tempSize.width * 0.8, tempSize.height * 0.8)})
                                tempCard:addChild(tempSprite)

                                local eventNames = {EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation)}
                                Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
                                dealRedDotVisible(tempSprite)
                            end
                        end
                        Tempcount = Tempcount + 1
                        if self.mEntityId then
                            if self.mEntityId == v.Id then
                                callfunc()
                            end
                        elseif (index == 5 or index == 6) and Tempcount == 1 then
                            callfunc()
                        end

                        break
                    end
                end


                if isFind == false then  --上了武将,未上阵装备

                    local tempCard = require("Common.CardNode").new({isBigCard = false,
                        isTouchEnabled = true,
                        onClickCallback = function(cardNode)
                            self.mModalLayer = require("Equipment.ChoiceEquipmentLayer").new({
                                choice = "formation",
                                includeTypes = {equipmentEnum[index]},
                                excludeList = {},
                                returnCallback = function(selItems)
                                    local tempData   -- {卡槽Id, 武器, 头盔, 衣服, 项链, 兵书, 战马}
                                    if equipmentEnum[index] == ResourcetypeSub.eWeapon then -- "武器"
                                        tempData = {i, selItems.Id, "", "", "", "", ""}
                                    elseif equipmentEnum[index] == ResourcetypeSub.eHelmet then -- "头部"
                                        tempData = {i, "", selItems.Id, "", "", "", ""}
                                    elseif equipmentEnum[index] == ResourcetypeSub.eClothes then   -- "衣服"
                                        tempData = {i, "", "", selItems.Id, "", "", ""}
                                    elseif equipmentEnum[index] == ResourcetypeSub.eNecklace then  -- "项链"
                                        tempData = {i, "", "", "", selItems.Id, "", "" }
                                    elseif equipmentEnum[index] == ResourcetypeSub.eBook then  -- "兵书"
                                        tempData = {i, "", "", "", "", selItems.Id, ""}
                                    elseif equipmentEnum[index] == ResourcetypeSub.eHorse then -- "战马"
                                        tempData = {i, "", "", "", "", "", selItems.Id}
                                    end
                                    -- 不上阵宠物
                                    table.insert(tempData, "")

                                    LoadingWait:begin(self)
                                    HttpRequest("Slot", "OneKeyEquipCombat", tempData,
                                        function(retVal)
                                            LoadingWait:ends()
                                            if retVal and retVal.Status == 0 then
                                                self:refreshData()
                                                self:createEquipment(index)
                                                self.mParent._iSrefreshData = true
                                            end
                                        end)
                                end,
                            })
                            self.mParent:addChild(self.mModalLayer)

                        end})
                    tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
                    self.mNode:addChild(tempCard)
                    tempCard:setPosition(self.mEquipmentPos[i])
                end

                --创建武将
                local heroCard = createCardNode({resourceTypeSub = ResourcetypeSub.eHero,  modelId = self.mPlayerInfor.SlotInfos[i].HeroModelId, cardShowAttrs = {CardShowAttr.eBorder}})
                self.mNode:addChild(heroCard)
                heroCard:setAnchorPoint(cc.p(0,0))
                heroCard:setScale(0.4)
                heroCard:setPosition(cc.p(self.mEquipmentPos[i].x - 45,self.mEquipmentPos[i].y - 45))
            end
        end
    end
end

--[[
--神器属性加成
  currentAddInfor:当前加成信息
  nextADDInfor:下一级加成信息
-- ]]
function NewArtifactLayer:createShenqiInfor(currentAddInfor,nextADDInfor,index,noShenqi)

    if self.mStepNode and not noShenqi then
        self.mStepNode:removeAllChildren()
    end

    if index == 5 or index == 6 then
        return
    end

    local callfunc = function()
        if self.mStepNode and not noShenqi then
            self.mStepNode:removeAllChildren()
        end

        --当前神器加成信息
        if not noShenqi then
            local currentList =  self:getAddInfor(currentAddInfor,true)
            if currentAddInfor then
                local tempString = string.format(TR("已达到进阶等级: {00FF00}%d"),currentAddInfor.Lv)
                table.insert(currentList,1, tempString)
                local tempString = string.format(TR("已穿戴{00FF00}%d件%s{FFFFFF}品阶达到: {00FF00}%d"),currentAddInfor.needEquipNum,self.mNameList[index],currentAddInfor.needItemLv)
                table.insert(currentList,2, tempString)
            end

            for i ,v in pairs(currentList) do
                local temp = ui.newLabel({
                    text = v,
                    size = 24,
                    needOutLine = true,
                })
                self.mStepNode:addChild(temp)
                temp:setAnchorPoint(cc.p(0 ,0.5))
                temp:setPosition(cc.p(700, 520 - i * 35))
            end
            --下一级神器加成信息
            local nextList = self:getAddInfor(nextADDInfor)
            if nextADDInfor then
                local tempString = string.format(TR("下一进阶等级: {FBFE00}%d"),nextADDInfor.Lv)
                table.insert(nextList,1, tempString)
                local tempString = string.format(TR("穿戴{00FF00}%d件%s{FFFFFF}品阶达到: {FF0000}%d"),nextADDInfor.needEquipNum,self.mNameList[index],nextADDInfor.needItemLv)
                table.insert(nextList,2, tempString)
            end

            for i ,v in pairs(nextList) do
                local temp = ui.newLabel({
                    text = v,
                    size = 24,
                    needOutLine = true,
                })
                self.mStepNode:addChild(temp)
                temp:setAnchorPoint(cc.p(0 ,0.5))
                temp:setPosition(cc.p(700, 280 - i * 35))
            end
        end
    end
    if not self.mEntityId then
        callfunc()
    end


    --下一级神器增加加成信息

    --中间信息底板
    local button = ui.newButton({
        normalImage = "",
        size = cc.size(200,150),
        clickAction = function()
            self.mEntityId = nil
            callfunc()
        end
        })
    self.mNode:addChild(button)
    button:setPosition(cc.p(400,280))
--    local inforBgSprite = ui.newScale9Sprite("sq_2.png")
--    inforBgSprite:setContentSize(200,150)
--    inforBgSprite:setPosition(cc.p(400,280))
--    self.mNode:addChild(inforBgSprite)

    if nextADDInfor then
        local tempdata ={}
        tempdata.APADD =  nextADDInfor.APADD - (currentAddInfor and currentAddInfor.APADD or 0)
        tempdata.HPADD =  nextADDInfor.HPADD - (currentAddInfor and currentAddInfor.HPADD or 0)
        tempdata.DEFADD =  nextADDInfor.DEFADD - (currentAddInfor and currentAddInfor.DEFADD or 0)

        local tempNextList = self:getAddInfor(tempdata)
        local tempString = string.format(TR("{FBFE00}%d件达成:%d"),nextADDInfor.needEquipNum,nextADDInfor.needItemLv)
        table.insert(tempNextList,1,tempString)

        for i ,v in pairs(tempNextList) do
            local temp = ui.newLabel({
                text = v,
                size = 24,
                needShadow = true,
                font = _FONT_PANGWA,
            })
            self.mNode:addChild(temp)
            temp:setAnchorPoint(cc.p(0 ,0.5))
            temp:setPosition(cc.p(320, 365 - i * 35))
        end
    end
end

function NewArtifactLayer:getAddInfor(addInfor,isGreen)
    local infoList = {}
    if not addInfor then
        table.insert(infoList, TR("无属性加成"))
        return infoList
    end
    local nexColor = isGreen and "{00FF00}" or "{FBFE00}"
    local preColor = isGreen and "{FFFFFF}" or "{FFFFFF}"
    if addInfor.APADD and addInfor.APADD >0 then
        local  text = preColor..TR("攻击:")..nexColor.."+"..tostring(addInfor.APADD)
        table.insert(infoList,text)
    end

    if addInfor.HPADD and addInfor.HPADD >0 then
        local text = preColor..TR("生命:")..nexColor.."+"..tostring(addInfor.HPADD)

        table.insert(infoList,text)
    end
    if addInfor.DEFADD and addInfor.DEFADD > 0 then
        local text = preColor..TR("防御:")..nexColor.."+"..tostring(addInfor.DEFADD)
        table.insert(infoList,text)
    end
    return infoList
end

--[[
--index:神器tag
--modelId
--soltId:卡槽Id
--]]
function NewArtifactLayer:jinjieNode(index,soltInfor)
   if self.mStepNode then
       self.mStepNode:removeAllChildren()
   end

   if not index or not soltInfor then
       return
   end

   local tempObj = {}
   local tempData = self.mSlotlist[soltInfor.slotId].dataset
   local isFound = false

   for i ,v in pairs(self.mSlotlist) do
        if isFound then 
            break
        end
       if v.dataset then
            for _, datasetItem in pairs(v.dataset) do
                if datasetItem.Id == soltInfor.Id then 
                    tempObj = datasetItem
                    isFound = true
                    break
                end
            end
       end
   end

   if equipmentEnum[index] ==  ResourcetypeSub.eBook or  equipmentEnum[index] ==  ResourcetypeSub.eHorse then
       local layer = require("Equipment.Module.TreasureExtraLayer").new({parent =self.mParent,data =  tempObj,slotId = soltInfor.slotId})
       self.mStepNode:addChild(layer)
       self.mParent._subview = layer
       return
   else
       local layer = require("Equipment.Module.EquipmentExtraLayer").new({parent =self.mParent,data =  tempObj,slotId = soltInfor.slotId, callFunc = function()
           ui.newEffect({
               parent = self.mCard,
               effectName = "effect_ui_duobaoyujia",
               animation = "xishou" ,
               position = cc.p(self.mCard:getContentSize().width * 0.5, self.mCard:getContentSize().height * 0.5),
               loop = false,
               completeListener = function()
                       local system = cc.ParticleSystemQuad:create("duobao.plist")
                       system:setPosition(self.mCard:getPosition())
                       self:addChild(system,5)

                       local actionArray = {}
                       table.insert(actionArray, cc.MoveTo:create(0.3, cc.p(400, 280)))
                       table.insert(actionArray, cc.CallFunc:create(function()
                           local effect =  ui.newEffect({
                               parent = self,
                               effectName = "effect_ui_duobaoyujia",
                               animation = "bao" ,
                               position = cc.p(400, 280),
                               loop = false,
                               endRelease = true,
                           })
                           effect:setLocalZOrder(5)
                       end))
                       table.insert(actionArray, cc.CallFunc:create(function()
                           system:setVisible(false)
                       end))
                       system:runAction(cc.Sequence:create(actionArray))
               end,
               startListener = function()
               end,
               endRelease = true,
           })
       end})
       self.mStepNode:addChild(layer)
       self.mParent._subview = layer
       return
   end

end

--创建神器信息1
function NewArtifactLayer:createArtifactInfor()
end

return NewArtifactLayer