--[[
    文件名：ArtifactScene
	描述：神奇主界面
	创建人：黄涛（大）
	创建时间：2015.08.17
-- ]]
require("Data.Rule")
pcall(require, "Config.EquipArtifactModel")
if not EquipArtifactModel then EquipArtifactModel = { items = {} } end
require("Config.EquipArtifactRelation")
require("Config.EquipModel")
require("Config.EquipStepRelation")
local ArtifactScene = class("ArtifactScene", function()
    return ui.newScene("ArtifactScene")
end)

local equipmentEnum = {
    ResourcetypeSub.eWeapon,    -- "武器"
    ResourcetypeSub.eHelmet,    -- "头部"
    ResourcetypeSub.eClothes,    -- "衣服"
    ResourcetypeSub.eNecklace,    -- "项链"
}
local equipName = {
   TR("武器"),
   TR("头盔"),
   TR("衣服"),
   TR("项链")
}

local shenqiName = {
    "sq_5.png",
    "sq_4.png",
    "sq_7.png",
    "sq_6.png"
}

local SELECT_INDEX

 --[[
 --selectIndex :选中的标签
 --isAction:是否需要播放动画
 -- ]]
function ArtifactScene:ctor(selectIndex)
    SELECT_INDEX = selectIndex
--    isAction = true

    self.mArtifactInfor = NetworkResData:getEquipArtifactInfo()
    dump(self.mArtifactInfor)

    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({title = "", bgSprite = "zhh_46.jpg", closeBtnImage = "c_15.png", showPlayerAttrs = {}, useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        if onCloseCallback then
            onCloseCallback()
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBgLayer)
    self.mArtifactData = EquipArtifactModel.items
    self.mAddInfor = EquipArtifactRelation.items
    --获取阵容信息
    self.mPlayerInfor = NetworkResData:getFormationInfo(false)

    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    self.mBgSize = self.mParentSprite:getContentSize()

    --小背景图
    local bgSprite = cc.Sprite:create("sq_1.png")
    self.mParentSprite:addChild(bgSprite)
    bgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5 - 22))

    --下一级可激活信息
    local tempBgsprite = cc.Scale9Sprite:create("sq_2.png")
    tempBgsprite:setPreferredSize(cc.size(260, 400))
    self.mParentSprite:addChild(tempBgsprite)
    tempBgsprite:setPosition(cc.p(self.mBgSize.width * 0.85, self.mBgSize.height * 0.44))
--
--    --当前信息的底板
--    local inforBg = cc.Scale9Sprite:create("zh_6.png")
--    inforBg:setPreferredSize(cc.size(400, 55))
--    self.mParentSprite:addChild(inforBg,1)
--    inforBg:setPosition(cc.p(self.mBgSize.width * 0.42, self.mBgSize.height * 0.28))
--
--    --当前加成提示语
--    local tempLable =  ui.newLabel({text = TR("当前加成"),
--        font = _FONT_PANGWA,
--        size = 24,
--    })
--    tempLable:setPosition(cc.p(200, 55))
--    tempLable:setColor(ColorList.ccGold)
--    inforBg:addChild(tempLable)
--
--    self.mCurrentAddLabel = ui.newLabel({text = "{ffffff}",
--        font = _FONT_DEFAULT,
--        size = 20,
--    })
--    self.mCurrentAddLabel:setPosition(cc.p(200, 20))
--    inforBg:addChild(self.mCurrentAddLabel)

    --创建神器节点
    self.mNode = cc.Node:create()
    self.mParentSprite:addChild(self.mNode)


    self.mEquipmentPos = {
        {
           position = cc.p(self.mBgSize.width * 0.5 - 290,self.mBgSize.height * 0.5 + 170),
           jianPos = cc.p(self.mBgSize.width * 0.5 - 240,self.mBgSize.height * 0.5 + 120),
           rotation = 40,
           cha = {20,-20}
        } ,
        {
            position = cc.p(self.mBgSize.width * 0.5 - 400,self.mBgSize.height * 0.5 - 20),
            jianPos = cc.p(self.mBgSize.width * 0.5 - 340,self.mBgSize.height * 0.5 - 20),
            rotation = 0,
            cha = {20,0}
        },
        {
            position =cc.p(self.mBgSize.width * 0.5 - 290,self.mBgSize.height * 0.5 - 210),
            jianPos = cc.p(self.mBgSize.width * 0.5 - 240,self.mBgSize.height * 0.5 - 160),
            rotation = - 40,
            cha = {20,20}
        },
        {
            position =cc.p(self.mBgSize.width * 0.5 + 90,self.mBgSize.height * 0.5 - 210),
            jianPos = cc.p(self.mBgSize.width * 0.5 + 40,self.mBgSize.height * 0.5 - 160),
            rotation = -130,
            cha = {-20,20}
        },
        {
            position =cc.p(self.mBgSize.width * 0.5 + 190,self.mBgSize.height * 0.5 - 20),
            jianPos = cc.p(self.mBgSize.width * 0.5 + 130,self.mBgSize.height * 0.5 - 20),
            rotation = 180,
            cha = {-20,0}
        },
        {
            position = cc.p(self.mBgSize.width * 0.5 + 90,self.mBgSize.height * 0.5 + 170),
            jianPos = cc.p(self.mBgSize.width * 0.5 + 40,self.mBgSize.height * 0.5 + 120),
            rotation = 130 ,
            cha = {-20,-20}
        }
    }

    local buttonInfor = {
        {  --神器技能
            normalImage = "c_226.png",
            position = cc.p(self.mBgSize.width * 0.5 - 450,self.mBgSize.height * 0.5 + 160),
            clickAction = function()
                local layer = require("Artifact.ArtifactSkillLayer").new()
                self:addChild(layer)
            end
        },
        { --规则
            normalImage = "zh_4.png",
            position = cc.p(self.mBgSize.width * 0.5 + 450,self.mBgSize.height * 0.5 + 200),
            clickAction = function()
                ui.showRole(RuleDescription.eArtifact.desInfor)
            end
        },
    }
    for _,v in pairs(buttonInfor) do
        local button = ui.newButton(v)
        button:setPosition(v.position)
        self.mParentSprite:addChild(button)
    end

    self:createTableLayer()


end

function ArtifactScene:createTableLayer()
    local function cellOfPage(parent, idx)
         SELECT_INDEX = idx
         self:createItem(idx)
    end

    self.mTabLayer = require("Common.TabView").new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  = cc.size(0, 0),
        default = SELECT_INDEX or 1,
        isVert = false,
        tabList = {
            { x = 50, y = 0, text = TR("武器")},
            { x = 210, y = 0, text = TR("头盔")},
            { x = 370, y = 0, text = TR("衣服")},
            { x = 530, y = 0, text = TR("项链")},
        },
        cellHandler = cellOfPage,
        changedHandler = function()

        end
    })
    self.mTabLayer:setPosition(cc.p(0, 250 + self.mBgSize.height / 2))
    self.mParentSprite:addChild(self.mTabLayer)
end

--创建神器
function ArtifactScene:createItem(index)

    local itemInfor = self.mArtifactData[index]
    local tempData = {}

    for i, v in pairs(self.mAddInfor[index]) do
        table.insert(tempData,v)
    end
    table.sort(tempData, function(n1, n2)
        return n1.needItemLv < n2.needItemLv
    end)

    self.mNode:removeAllChildren()

--    if not self.mArtifactInfor[index] then
--        return
--    end
    --等级
    local lv =  self.mArtifactInfor[index] and self.mArtifactInfor[index].Lv or 0

    --积分
    local nextLvCount = 0

    --神器名字
    local name =  ui.newLabel({text = string.format(TR("%s等级.%d"),itemInfor.name,lv),
        font = _FONT_PANGWA,
        size = 25,
        needOutLine = true
    })
    name:setColor(ColorList.ccGold)
    name:setPosition(cc.p(self.mBgSize.width * 0.42, self.mBgSize.height * 0.76))
    self.mNode:addChild(name)

    --创建神器图片
    local shenqi =  cc.Sprite:create(shenqiName[index])
    self.mNode:addChild(shenqi)
    shenqi:setPosition(cc.p(self.mBgSize.width * 0.4, self.mBgSize.height * 0.5))

    --属性
    local infoList = {}
    if lv > 0 then
        self:getAddInfor(tempData[lv], infoList, true)
    else
        infoList = {TR("无属性加成！")}
    end

    --下一级神器的信息
    local tempLable = ui.newLabel({text = TR("当前激活(上阵全体) "),
        font = _FONT_PANGWA,
        size = 20,
        needOutLine = true
    })
    tempLable:setColor(ColorList.ccGold)
    tempLable:setAnchorPoint(cc.p(0, 0.5))
    tempLable:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.72))
    self.mNode:addChild(tempLable)

    --神器当前加成信息
    for i,v in pairs(infoList) do
        local temp = ui.newLabel({
            text = v,
            size = 18,
            font = _FONT_PANGWA,
            needOutLine = true
        })
        temp:setAnchorPoint(cc.p(0, 0.5))
        temp:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.71 - i * 30))
        self.mNode:addChild(temp)
    end



    local nextInfor = {}
    if lv + 1 <= #tempData then
        self:getAddInfor(tempData[lv + 1], nextInfor)
    else
        nextInfor = {TR("已达到上限！")}
    end

    --下一级神器的信息
    local tempLable = ui.newLabel({text = TR("下级激活 (上阵全体)"),
        font = _FONT_PANGWA,
        size = 20,
        needOutLine = true
    })
    tempLable:setColor(ColorList.ccGold)
    tempLable:setAnchorPoint(cc.p(0, 0.5))
    tempLable:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.5))
    self.mNode:addChild(tempLable)


    for i, v in pairs(nextInfor) do
        local temp = ui.newLabel({
            text = "{585045}"..v,
            size = 18,
            font = _FONT_PANGWA,
            needOutLine = true
        })
        temp:setAnchorPoint(cc.p(0, 0.5))
        temp:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.49 - i * 30))
        self.mNode:addChild(temp)
    end


    --创建(6)装备
    self.mEquipment = NetworkResData:getInFormationEquip(equipmentEnum[index])

    for i = 1, 6 do
        if i > #self.mPlayerInfor.SlotInfos then
            local tempCard = require("Common.CardNode").new({isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode)
                    ui.showFlashView({parent = self, text = TR("请先上阵武将！")})
                end})
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            self.mNode:addChild(tempCard)
            tempCard:setPosition(self.mEquipmentPos[i].position)
        else
            if self.mPlayerInfor.SlotInfos[i].HeroModelId <= 0 then   --卡槽已经开放，未上阵
                local tempCard = require("Common.CardNode").new({isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode)
                        ui.showFlashView({parent = self, text = TR("请先上阵武将！")})
                    end})
                tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
                self.mNode:addChild(tempCard)
                tempCard:setPosition(self.mEquipmentPos[i].position)
            else
                local isFind = false
                for _,v in pairs(self.mEquipment) do
                    if v.slotId == i then
                        isFind = true
                        local equipInfor = NetworkResData:getEquipment(v.Id)
                        local callfunc = function()
                            game.replaceScene(require("Equipment.EquipmentScene").new({
                                currLayerFlag = EquipPageFlag.eExtraPage,
                                slotId = i,
                                entityId = v.Id,
                                returnCallback=function(selectSlotIndex)
                                    game.replaceScene(require("Artifact.ArtifactScene").new(SELECT_INDEX), "CCTransitionShrinkGrow", 0.2);
                                end
                            }))
                        end
                        local tempCard = createCardNode({resourceTypeSub = equipmentEnum[index],  modelId = v.modelId, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eStep}, instanceData = equipInfor,callFunc = callfunc,isTouch = true})
                        self.mNode:addChild(tempCard)
                        tempCard:setPosition(self.mEquipmentPos[i].position)

                        --创建品级
                        local pinji = EquipModel.items[v.modelId].itemLv

                        if EquipStepRelation.items[v.modelId] and EquipStepRelation.items[v.modelId][equipInfor.Step] then
                            pinji = pinji + EquipStepRelation.items[v.modelId][equipInfor.Step].itemLv
                        end

                        local temp = ui.newLabel({
                            text = string.format(TR("品级:%d"), pinji),
                            size = 20,
                            needShadow = true,
                        })
                        tempCard:addChild(temp)
                        temp:setAnchorPoint(cc.p(0.5 ,1))
                        temp:setColor(cc.c3b(6,255,0))
                        temp:setPosition(cc.p(tempCard:getContentSize().width * 0.5, - 10))

                        if lv + 1 <= #tempData then
                            if pinji < tempData[lv + 1].needItemLv then
                                temp:setColor(cc.c3b(255,0,0))
                            else
                                nextLvCount =  nextLvCount + 1

                                local posX = self.mEquipmentPos[i].jianPos.x
                                local posY = self.mEquipmentPos[i].jianPos.y
                                local tempTable = {}
                                for j = 1, 3 do
                                    local jiantou  = cc.Sprite:create("c_29.png")
                                    self.mNode:addChild(jiantou)
                                    jiantou:setPosition(cc.p(posX,posY))

                                    jiantou:setRotation(self.mEquipmentPos[i].rotation)
                                    jiantou:setVisible(false)
                                    posX = posX + self.mEquipmentPos[i].cha[1]
                                    posY = posY + self.mEquipmentPos[i].cha[2]
                                    table.insert(tempTable, jiantou)
                                end
                                tempTable[1]:runAction(cc.RepeatForever:create(cc.Sequence:create(
                                    cc.CallFunc:create(function()
                                        tempTable[1]:setVisible(true)
                                        tempTable[2]:setVisible(false)
                                        tempTable[3]:setVisible(false)
                                    end),
                                    cc.DelayTime:create(0.4),
                                    cc.CallFunc:create(function()
                                        tempTable[1]:setVisible(true)
                                        tempTable[2]:setVisible(true)
                                        tempTable[3]:setVisible(false)
                                    end),
                                    cc.DelayTime:create(0.4),
                                    cc.CallFunc:create(function()
                                        tempTable[1]:setVisible(true)
                                        tempTable[2]:setVisible(true)
                                        tempTable[3]:setVisible(true)
                                    end),
                                    cc.DelayTime:create(0.4)
                                )))
                            end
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
                                        tempData = {i, "", "", "", selItems.Id, "", ""}
                                    end
                                    -- 不上阵宠物
                                    table.insert(tempData, "")

                                    LoadingWait:begin(self)
                                    HttpRequest("Slot", "OneKeyEquipCombat", tempData,
                                        function(retVal)
                                            LoadingWait:ends()
                                            if retVal and retVal.Status == 0 then
                                               self:createItem(index)
                                            end
                                        end)
                                end,
                            })
                            self:addChild(self.mModalLayer)

                        end})
                    tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
                    self.mNode:addChild(tempCard)
                    tempCard:setPosition(self.mEquipmentPos[i].position)
                end

                --创建武将
                local heroCard = createCardNode({resourceTypeSub = ResourcetypeSub.eHero,  modelId = self.mPlayerInfor.SlotInfos[i].HeroModelId, cardShowAttrs = {CardShowAttr.eBorder}})
                self.mNode:addChild(heroCard)
                heroCard:setScale(0.5)
                heroCard:setPosition(cc.p(self.mEquipmentPos[i].position.x + 45,self.mEquipmentPos[i].position.y + 45))
            end
        end
    end


    --激活条件
    local jihuo = ui.newLabel({
        text = TR("激活条件:"),
        size = 20,
        font = _FONT_PANGWA,
        needOutLine = true
    })
    jihuo:setAnchorPoint(cc.p(0, 0.5))
    jihuo:setColor(ColorList.ccGold)
    jihuo:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.28))
    self.mNode:addChild(jihuo)

    local tempStr
    if nextLvCount >= 6 then
        tempStr = "{06ff00} 6/6"
    else
        tempStr = string.format("{ff0000}%d/%d",nextLvCount,6)
    end

    if lv + 1 <= #tempData then
        local tiaojian = ui.newLabel({
            text = string.format(TR("穿戴{06ff00}6{ffffff}件%s品级都达到:") .. "{06ff00}%d      %s", equipName[index], tempData[lv + 1].needItemLv, tempStr),
            font = _FONT_PANGWA,
            size = 18,
            needOutLine = true,
            dimensions = cc.size(220, 40),
        })
        tiaojian:setAnchorPoint(cc.p(0,0))
        tiaojian:setPosition(cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.25))
        self.mNode:addChild(tiaojian)
    end


--    --播放特效
--    if self.mArtifactInfor[tostring(itemInfor.artifactID)].isAction then
--        self:runAction(cc.Sequence:create( cc.DelayTime:create(0.2),
--            cc.CallFunc:create(function()
--                self.mArtifactInfor[tostring(itemInfor.artifactID)].isAction = nil
--                ui.newEffect({
--                    parent = self.mParentSprite,
--                    effectName = "effect_ui_shenqi",
--                    --            animation = "xishou" ,
--                    position = cc.p(self.mBgSize.width * 0.4, self.mBgSize.height * 0.5),
--                    loop = false,
--                })
--            end)))
--    end

end


function ArtifactScene:getAddInfor(addInfor, infoList,isColor)
    local color =  isColor and "{06ff00}"or ""
    if addInfor.APR and addInfor.APR >0 then
        local  tempStr
        if addInfor.APR % 100 ==  0 then
            tempStr = TR("{ffffff}攻击:")..color.."+%d%s"
        else
            tempStr = TR("{ffffff}攻击:")..color.."+%.1f%s"
        end
        local text = string.format(tempStr, addInfor.APR / 100, "%")

        table.insert(infoList,text)
    end

    if addInfor.HPR and addInfor.HPR >0 then
        local  tempStr
        if addInfor.HPR % 100 ==  0 then
            tempStr = TR("{ffffff}生命:")..color.."+%d%s"
        else
            tempStr = TR("{ffffff}生命:")..color.."+%.1f%s"
        end
        local text = string.format(tempStr, addInfor.HPR / 100, "%")
        table.insert(infoList,text)
    end
    if addInfor.DEFR and addInfor.DEFR > 0 then
        local  tempStr
        if addInfor.DEFR % 100 == 0 then
            tempStr = TR("{ffffff}防御:")..color.."+%d%s"
        else
            tempStr = TR("{ffffff}防御:")..color.."+%.1f%s"
        end
        local text = string.format(tempStr, addInfor.DEFR / 100, "%")
        table.insert(infoList,text)
    end
    if addInfor.HIT and addInfor.HIT >0 then
        local text = string.format(TR("{ffffff}命中:")..color.."+%.1f%s", addInfor.HIT, "%")
        table.insert(infoList,text)
    end
    if addInfor.DOD and addInfor.DOD >0 then
        local text = string.format(TR("{ffffff}闪避:")..color.."+%.1f%s", addInfor.DOD, "%")
        table.insert(infoList,text)
    end
    if addInfor.CRI and addInfor.CRI >0 then
        local text = string.format(TR("{ffffff}暴击:")..color.."+%.1f%s", addInfor.CRI, "%")
        table.insert(infoList,text)
    end
    if addInfor.TEN and addInfor.TEN >0 then
        local text = string.format(TR("{ffffff}韧性:")..color.."+%.1f%s", addInfor.TEN, "%")
        table.insert(infoList,text)
    end
    if addInfor.BLO and addInfor.BLO >0 then
        local text = string.format(TR("{ffffff}格挡:")..color.."+%.1f%s", addInfor.BLO, "%")
        table.insert(infoList,text)
    end
    if addInfor.BOG and addInfor.BOG >0 then
        local text = string.format(TR("{ffffff}破击:")..color.."+%.1f%s", addInfor.BOG, "%")
        table.insert(infoList,text)
    end
    if addInfor.CRID and addInfor.CRID >0 then
        local text = string.format(TR("{ffffff}必杀:")..color.."+%.1f%s", addInfor.CRID, "%")
        table.insert(infoList,text)
    end
    if addInfor.TEND and addInfor.TEND >0 then
        local text = string.format(TR("{ffffff}守护:")..color.."+%.1f%s", addInfor.TEND, "%")
        table.insert(infoList,text)
    end

end


return ArtifactScene

