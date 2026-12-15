--[[
    文件名：TreasureDebrisLayer
	描述：创建夺宝碎片界面（兵书，战马）
	创建人：黄涛（大）
	创建时间：2014.06.03
-- ]]

require("Config.TreasureDebrisModel")
require("Config.TreasureLvRelation")
require("Config.QualityModel")
require("Config.TreasureModel")
require("Config.PrModel")
require("Config.HeroPrRelation")

local TreasureDebrisLayer = class("TreasureDebrisLayer", function()
    return cc.Layer:create()
end)

--[[
-- pargrams:
        treasureList  宝物列表
        treasureId  指定的宝物(可以为空)

-- ]]
function TreasureDebrisLayer:ctor(pargrams, guideCallback)
    self.mTreasureList     = pargrams.treasureList
    self.mSelectTreasureId = pargrams.treasureId
    self.guideCallback     = guideCallback
    self.bgSize            = cc.size(1105, 513)

    --获取宝物羁绊
    self:getTreasurePro()

    --滑动导航条
    self:createSliderView()

    local oneKeyComposeBtn = ui.newButton({
        normalImage = "dz_43.png",
        position    = cc.p(220, 400),
        clickAction = function ( ... )
            self:requestOneKeyCompose(self.mCurTreasureModelId)
        end
    })
    self:addChild(oneKeyComposeBtn, 5)

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            -- 执行该页面的新手引导
            self:correctGuideEventId()
            self:executeGuide()
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)
end

--[[
--创建环形残片
-- ]]
function TreasureDebrisLayer:createFragmentNode(self, target, treasureDebris)
    if self:getChildByTag(1) then
        self:removeChildByTag(1, true)
    end
    local node = cc.Node:create()
    self:addChild(node, 1, 1)

    --碎片表
    local treasureDebrisModel = TreasureDebrisModel.items[treasureDebris[1].TreasureDebrisModelId]
    --碎片对应的宝物表
    local treasureModel = TreasureModel.items[treasureDebrisModel.treasureModelID]
    self.mCurTreasureModelId = treasureModel and treasureModel.ID or treasureDebrisModel.treasureModelID
    local newTreasureDebris = {}

    local count = #treasureModel.debrisModelIds  --环形残片个数
    local originX = 885 --圆中心坐标
    local originY = 320
    local r = 140 --圆半径
    local rad = 360/count --平均角度

    --创建不固定个数的圆环残片
    --碎片大底框

    --能否合成
    self.canCompose = true

    for i = 1, count do
    local v = treasureModel.debrisModelIds[i]

        local tempData = {}
        tempData.TreasureDebrisModelId = v
        tempData.Num = 0
        tempData.Id = v

        for _,v2 in pairs(treasureDebris) do
            if v == v2.TreasureDebrisModelId then
                tempData = v2
                break
            end
        end
        newTreasureDebris[i] = tempData
    end

    local count = #treasureModel.debrisModelIds  --环形残片个数

    -- 缺少碎片卡牌对象列表
    self.mLackDebrisCardList = {}

    -- 碎片卡牌对象列表
    self.mDebrisCardList ={}

    --能否合成
    self.canCompose = true
    for i = 1, count do

        local x = math.sin(math.rad(i * rad)) * r + originX
        local y = math.cos(math.rad(i * rad)) * r + originY

        --当前碎片modelID
        local debrisID = (newTreasureDebris[i] and newTreasureDebris[i].TreasureDebrisModelId) or treasureModel.debrisModelIds[i]

        --创建card
        local cardNode = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = true,
            onClickCallback = function()
                if newTreasureDebris[i] and newTreasureDebris[i].Num > 0 then
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        closeBtnImage = "c_15.png",
                        title = TR("碎片信息"),
                        DIYUiCallback = function(target,BgSprite,mBgSize)
                            local cardNode = require("Common.CardNode").new({
                                isBigCard = false,
                                isTouchEnabled = false})
                            cardNode:setTreasureDebris({entityID = debrisID, TreasureDebrisModelId = debrisID},{CardShowAttr.eBorder, CardShowAttr.eName})
                            cardNode:setPosition(cc.p( mBgSize.width * 0.5, mBgSize.height * 0.69 ))
                            BgSprite:addChild(cardNode)
                            local teasureDebirsTable = TreasureDebrisModel.items[debrisID]
                            --说明1
                            local text = teasureDebirsTable.intro

                            --描述
                            local intro = ui.newLabel({
                                text        = text,
                                size        = 24,
                                align       = ui.TEXT_ALIGN_LEFT,
                                valign      = ui.TEXT_VALIGN_CENTER,
                                dimensions  = cc.size(400, 90),
                            })
                            intro:setAnchorPoint(cc.p(0, 1))
                            intro:setPosition(cc.p(mBgSize.width * 0.16, mBgSize.height * 0.5))
                            intro:setColor(ColorList.ccBlack)
                            BgSprite:addChild(intro)

                            --拥有数量
                            --说明2
                            local tempLabel2 = ui.newLabel({
                                text        = TR("集齐所有碎片可合成宝物"),
                                size        = 24,
                                needOutLine = true
                            })
                            tempLabel2:setPosition(cc.p(mBgSize.width / 2 , mBgSize.height * 0.24 ))
                            tempLabel2:setColor(ColorList.ccGreen)
                            BgSprite:addChild(tempLabel2)
                            --拥有数量
                            local haveCount = ui.newLabel({
                                text        = string.format(TR("当前拥有数量:%s"), newTreasureDebris[i].Num),
                                size        = 24,
                                needOutLine = true
                            })
                            haveCount:setPosition(cc.p(mBgSize.width / 2 , mBgSize.height * 0.16 ))
                            haveCount:setColor(ColorList.ccGreen)
                            BgSprite:addChild(haveCount)
                        end,
                    })
                    cc.Director:getInstance():getRunningScene():addChild(messageBox)
                else
                    --- 新手引导逻辑
                    local otherGuideId = GuideMng:getOtherGuideId()
                    if otherGuideId then
                        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                        if eventId == 1781 then -- 箭头指向碎片信息框的确定按钮
                            self.mDebrisInfsoLayer = nil
                            self:nextStep(eventId, otherGuideId)
                        end
                    end
                    local callFunc =function()
                        local type = TreasureModel.items[treasureModel.ID].typeID
                        local selectType = 1
                        if tonumber(type) == ResourcetypeSub.eBook then
                            selectType = 2
                        else
                            selectType = 1
                        end
                        game.replaceScene(require("Grab.GrabTreasureScene").new({treasureId = treasureModel.ID, selectType = selectType}), "CCtransitionCrossFade", 0.0);
                    end
                    --- 新手引导逻辑结束
                    game.replaceScene(require("Grab.GrabListScene").new(treasureModel.ID, debrisID, self:getParent():getParent():getParent():getParent():getTime(), callFunc), "CCtransitionCrossFade", 0)
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 178 then -- 箭头指向宝物界面右上方的关闭按钮
                        self.mDebrisInfsoLayer = messageBox
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
            end
        })

        if newTreasureDebris[i] and newTreasureDebris[i].Num > 0 then
          local data = cardNode:setTreasureDebris({entityID = newTreasureDebris[i].Id, TreasureDebrisModelId = newTreasureDebris[i].TreasureDebrisModelId, Num = newTreasureDebris[i].Num},{CardShowAttr.eNum, CardShowAttr.eBorder})
          table.insert(self.mDebrisCardList, cardNode)
        else
            self.canCompose = false
            local data = cardNode:setTreasureDebris({entityID = newTreasureDebris[i].Id, TreasureDebrisModelId = newTreasureDebris[i].TreasureDebrisModelId, Num = 0},{CardShowAttr.eNum, CardShowAttr.eBorder})
            cardNode:setOpacity(80)

            ui.createGlitterSprite({
                filename = "c_58.png",
                parent   = node,
                position = cc.p(x,y),
                zorder   = 5,
            })
            table.insert(self.mLackDebrisCardList, cardNode)
        end
        cardNode:setPosition(cc.p(x, y))
        node:addChild(cardNode)
    end
end
--[[
--获取上阵橙色武将的宝物羁绊
-- ]]
function TreasureDebrisLayer:getTreasurePro()
    require("Config.HeroPrRelation")
    require("Config.PrModel")

    --以上阵的人物(包含小伙伴)
    local allHeroList = NetworkResData:getHeroList(true)
    self.mHeroListNotFriend = {} --不包含小伙伴的列表

    for i = 1 , #allHeroList do
        local a, b = NetworkResData:heroInFormation(allHeroList[i].Id)
        if a == true and b == false then
            local Hero = HeroModel.items[allHeroList[i].HeroModelId]
            if Hero.specialType == 255 or QualityModel.items[Hero.quality].colorLV >= 5 then
                table.insert(self.mHeroListNotFriend , allHeroList[i])
            end
        end
    end

    self.mTreaProList = {}

    for i, v1 in pairs(self.mHeroListNotFriend) do
        local heroPrTable = HeroPrRelation.items[v1.HeroModelId] or {}
        for j ,v2 in pairs(heroPrTable) do
            local  PRType = PrModel.items[v2.PRModelId].typeID
            if  PRType == ResourcetypeSub.eBook or PRType == ResourcetypeSub.eHorse then
                local tableMemberIdList = splitStrBySep(PrModel.items[v2.PRModelId].member, ",")
                for k, v3 in pairs(tableMemberIdList) do
                    local temp = splitStrBySep(v3, "|")
                    for l, v4 in pairs(temp) do
                        table.insert(self.mTreaProList, v4)
                    end
                end
            end
        end
    end

    --获取已上阵的宝物列表
    --拥有的宝物列表
    local treasureList = NetworkResData:getTreasureList(false, false)
    --上阵的宝物列表
    local book = NetworkResData:getInFormationEquip(ResourcetypeSub.eBook)
    local horse =  NetworkResData:getInFormationEquip(ResourcetypeSub.eHorse)

    --书
    for i, v in pairs(book) do
        local index = 0
        for j,v2 in pairs(self.mTreaProList) do
            if tonumber(v2) == tonumber(v.modelId) then
                index = j
                break
            end
        end
        table.remove(self.mTreaProList, index)
    end

    --马
    for i ,v in pairs(horse) do
        local index = 0
        for j,v2 in pairs(self.mTreaProList) do
            if tonumber(v2) == tonumber(v.modelId) then
                index = j
                break
            end
        end
        table.remove(self.mTreaProList, index)
    end
end

--[[
--创建合成的成品，以及其信息，合成按钮
--index为宝物碎片列表self.mTreasureList的索引，从0开始
-- ]]
function TreasureDebrisLayer:createProductNode(index)
    --碎片表
    local treasureDebris = TreasureDebrisModel.items[self.mTreasureList[index + 1][1].TreasureDebrisModelId]

    --宝物表
    local treasure = clone(TreasureModel.items[treasureDebris.treasureModelID])

    --宝物登等级表
    if TreasureLvRelation.items[treasure.ID] and TreasureLvRelation.items[treasure.ID][0] then
        local treasureLvTable = TreasureLvRelation.items[treasure.ID][0]
        treasure.APR = treasureLvTable.APR
        treasure.HPR = treasureLvTable.HPR
        treasure.AP = treasureLvTable.AP
        treasure.HP = treasureLvTable.HP
    end

    if self:getChildByTag(2) then
        self:removeChildByTag(2, true)
    end

    local node = cc.Node:create()
    self:addChild(node, 1, 2)

    --名字
    local name = ui.newLabel({
        text        = treasure.name,
        size        = 30,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    name:setPosition(cc.p(self.bgSize.width * 0.36, self.bgSize.height * 1.0))
    node:addChild(name)

    --资质
    local tempModel = QualityModel.items[treasure.quality]
    name:setColor(GetColorByQuality(treasure.quality, 1))
    
    local animation
    if tempModel.colorLV == 2 then
        animation = "lv"
    elseif tempModel.colorLV == 3 then
        animation = "lan"
    elseif tempModel.colorLV == 1 then
        animation = "lv"
    else
        animation = "zi"
    end

    --发光体
    ui.newEffect({
        parent = node,
        effectName = "effect_ui_duobaoyujia_xuanzhuan",
        animation = animation ,
        position = cc.p(self.bgSize.width * 0.36, self.bgSize.height * 0.6),
        loop = true,
        endRelease = true,
    })

    local goodsCard = require("Common.CardNode").new({
        isBigCard       = true,
        isTouchEnabled  = true,
        onClickCallback = function()
            local layer = require("Equipment.EquipmentInfoLayer").new({
                type= Resourcetype.eTreasure, modelId = treasure.ID
            })
            cc.Director:getInstance():getRunningScene():addChild(layer)
        end
    })
    goodsCard:setTreasure({Id = treasure.ID, TreasureModelId = treasure.ID},{})
    goodsCard:setPosition(cc.p(self.bgSize.width * 0.36, self.bgSize.height * 0.6))
    goodsCard:setAnchorPoint(cc.p(0.5, 0.5))
    node:addChild(goodsCard)

    --属性地板
    local diban = cc.Sprite:create("db_5.png")
    diban:setPosition(cc.p(self.bgSize.width * 0.36, self.bgSize.height * 0.2))
    node:addChild(diban)

    diban = cc.Sprite:create("db_5.png")
    diban:setPosition(cc.p(self.bgSize.width * 0.36, self.bgSize.height * 0.14))
    node:addChild(diban)

    --属性
    local infoList = {}
    if treasure.HP and treasure.HP >0 then
        local text = string.format(TR("生命:").."{06ff00}+%d", treasure.HP)
        table.insert(infoList,text)
    end
    if treasure.AP and treasure.AP >0 then
        local text = string.format(TR("攻击:").."{06ff00}+%d", treasure.AP)
        table.insert(infoList,text)
    end
    if treasure.DEF and treasure.DEF >0 then
        local text = string.format(TR("防御:").."{06ff00}+%d", treasure.DEF)
        table.insert(infoList,text)
    end
    if treasure.APR and treasure.APR >0 then
        local text = string.format(TR("攻击加成:").."{06ff00}+%d%s", treasure.APR / 100, "%")
        table.insert(infoList,text)
    end
    if treasure.HPR and treasure.HPR >0 then
        local text = string.format(TR("生命加成:").."{06ff00}+%d%s", treasure.HPR / 100, "%")
        table.insert(infoList,text)
    end
    if treasure.HIT and treasure.HIT >0 then
        local text = string.format(TR("命中:").."{06ff00}+%d", treasure.HIT)
        table.insert(infoList,text)
    end
    if treasure.DOD and treasure.DOD >0 then
        local text = string.format(TR("闪避:").."{06ff00}+%d", treasure.DOD)
        table.insert(infoList,text)
    end
    if treasure.CRI and treasure.CRI >0 then
        local text = string.format(TR("暴击:").."{06ff00}+%d", treasure.CRI)
        table.insert(infoList,text)
    end
    if treasure.TEN and treasure.TEN >0 then
        local text = string.format(TR("韧性:").."{06ff00}+%d", treasure.TEN)
        table.insert(infoList,text)
    end
    if treasure.BLO and treasure.BLO >0 then
        local text = string.format(TR("格挡:").."{06ff00}+%d", treasure.BLO)
        table.insert(infoList,text)
    end
    if treasure.BOG and treasure.BOG >0 then
        local text = string.format(TR("破击:").."{06ff00}+%d", treasure.BOG)
        table.insert(infoList,text)
    end
    if treasure.CRID and treasure.CRID >0 then
        local text = string.format(TR("必杀:").."{06ff00}+%d", treasure.CRID)
        table.insert(infoList,text)
    end
    if treasure.TEND and treasure.TEND >0 then
        local text = string.format(TR("守护:").."{06ff00}+%d", treasure.TEND)
        table.insert(infoList,text)
    end

    for i ,v in pairs(infoList) do
        local labelTTF = ui.newLabel({
            text        = v,
            size        = 24,
            font        = _FONT_PANGWA,
            x           = i % 2 > 0 and self.bgSize.width * 0.2 or self.bgSize.width * 0.38,
            y           = (self.bgSize.height * 0.2 - self.bgSize.height * 0.05 * math.floor( (i - 1) / 2 )) ,
            align       = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,
        })
        labelTTF:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(labelTTF)
    end

    --合成按钮
    self.mComposeBtn = ui.newButton({
        normalImage   = "c_76.png",
        text          = TR("合 成"),
        fontSize      = 26,
        scale         = 0.9,
        textColor     = ColorList.ccWhite,
        outlineColor  = ColorList.ccOutline,
        clickAction  = function()
            self:requestCompose(treasure.ID)
        end,
        position = cc.p(self.bgSize.width * 0.8, self.bgSize.height * 0.17),
    })
    node:addChild(self.mComposeBtn)

    --一键抢夺按钮
    local oneKeyButton = ui.newButton({
        normalImage   = "db_10.png",
        text = TR("一键\n寻宝"),
        fontSize = 28,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            require("Config.StaConfig")
             local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyChallengeGrab)
             if not isOpen then
                 ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = retInfo.openMessage})
                 return
             end
             if StaConfig.items[1].perUseNum > NetworkResData:getPlayerInfo().STA then
                 showStaOrVitNotEnough(ResourcetypeSub.eSTA)
                 return
             end

             --背包是否已满的判断
             if checkBagSpace() == false then
                 return
             end

            self:requestForOneKey(treasure.ID)
        end,
        position = cc.p(self.bgSize.width * 0.805, self.bgSize.height * 0.64),
    })
    node:addChild(oneKeyButton)
end

--[[
--滑动导航条
-- ]]
function TreasureDebrisLayer:createSliderView()
    --背景
    local itemSize = cc.size(100, 100)
    local sliderW = itemSize.width
    local sliderH = 5 * itemSize.height
    
    self.mSliderView = require("Common.SliderTableView").new({width = sliderW,
        height = sliderH,
        isVertical = true,
        selectIndex = self.mMiddleIndex,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
            return #self.mTreasureList
        end,
        itemSizeOfSlider = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            if (itemNode) then
                if itemNode.removeAllChildren then itemNode:removeAllChildren() end
                local cardNode = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function( )
                        if not isSelected then
                            self.mSliderView:setSelectItemIndex(index)
                        end

                    end
                })
                local treasureDebris = TreasureDebrisModel.items[self.mTreasureList[index + 1][1].TreasureDebrisModelId]
                local treasure = TreasureModel.items[treasureDebris.treasureModelID]
                cardNode:setTreasure({id = treasure.ID, TreasureModelId = treasure.ID})
                cardNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                itemNode:addChild(cardNode)

                if isSelected then
                    local selSprite = cc.Sprite:create("c_34.png")
                    selSprite:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                    itemNode:addChild(selSprite)
                end


                local isFind = false
                for i, v in pairs(self.mTreaProList) do
                    if treasure.ID == tonumber(v) then
                        isFind = true
                        break
                    end
                end

                if isFind == true then
                    local canLight = cc.Sprite:create("c_159.png")
                    canLight:setPosition(cc.p(itemSize.width * 0.7, itemSize.height * 0.8))
                    itemNode:addChild(canLight)
                end

                --小红点
                local compose = #self.mTreasureList[index + 1] == #treasure.debrisModelIds and true or false
                if compose == true then
                    for i,v in pairs(self.mTreasureList[index + 1]) do
                        if v.Num == 0 then
                            compose = false
                            break
                        end
                    end
                end

                if compose == true then
                    if not itemNode:getChildByTag(101) then
                        local tempSprite = ui.createBubble({
                            hintStr = "",
                            needFlash = true,
                        })
                        tempSprite:setPosition(cc.p(itemSize.width * 0.1, itemSize.height * 0.8))
                        tempSprite:setTag(101)
                        itemNode:addChild(tempSprite)
                    else
                        itemNode:getChildByTag(101):setVisible(true)
                    end
                else
                    if itemNode:getChildByTag(101) then
                        itemNode:getChildByTag(101):setVisible(false)
                    end
                end

            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            -- 如果和原来的值相同，则直接返回
            if (self.mMiddleIndex == selectIndex) then
                return
            end
            self.mMiddleIndex = selectIndex
            self:createProductNode(selectIndex)
            self:createFragmentNode(self, self, self.mTreasureList[selectIndex+1])
        end,
        sliderDidScrollBegin = function(sliderView)
        -- Todo
        end,
        sliderDidScrollEnd = function(sliderView)
        -- Todo
        end})
    self.mSliderView:setPosition(cc.p(self.bgSize.width * 0.08, 535 - sliderH / 2))
    self:addChild(self.mSliderView)
    if self.mSelectTreasureId then
        local temp = 0
        for i , v in pairs(self.mTreasureList) do
            local treasureDebris = TreasureDebrisModel.items[v[1].TreasureDebrisModelId]
            if treasureDebris.treasureModelID == self.mSelectTreasureId then
                temp = i - 1
            end
        end
        self.mSliderView:setSelectItemIndex(temp)
    else
        self.mSliderView:setSelectItemIndex(0)
    end
end

--[[
--碎片合成网络请求
-- ]]
function TreasureDebrisLayer:requestCompose( treasureModelId )
    if self.canCompose then
        LoadingWait:begin()
        HttpRequest("TreasureDebris","TreasureDebrisCompose", {treasureModelId}, handler(self, self.responseCompose))
    else
        ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("碎片不足！")})
    end
end

function TreasureDebrisLayer:requestOneKeyCompose( treasureModelId )
    local targetModelId = treasureModelId or self.mCurTreasureModelId
    if self.canCompose then
        LoadingWait:begin()
        HttpRequest("TreasureDebris", "TreasureDebrisComposeOneKey", {targetModelId}, function ( response )
            LoadingWait:ends()
            if response.Status == 0 then
                self:getParent():getParent():getParent():getParent():refreshUi()
                ShowRewardGoods(response.Value.BaseGetGameResourceList)
            end
        end)
    else
        ui.showFlashView({text = TR("碎片不足！")})
    end
end

function TreasureDebrisLayer:responseCompose(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        if event.Value.IsTreasureDebrisNotEnough and event.Value.IsTreasureDebrisNotEnough == 0 then
            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("宝物碎片被寻宝！")})
            self:getParent():getParent():getParent():getParent():refreshUi()
            return
        end

        local callFunc = function()
            if self.mComposeBtn then
                self.mComposeBtn:setTouchEnabled(true)
            end
            if self.mLockLayer then
                self.mLockLayer:removeFromParent()
                self.mLockLayer = nil
            end

            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 180 then -- 箭头指向合成按钮。
                    self:nextStep(eventId, otherGuideId)
                    if self.guideCallback then
                        self.guideCallback()
                    end
                end
            end

            --- 新手引导逻辑结束
            local layer = require("Equipment.EquipmentInfoLayer").new({
                type= Resourcetype.eTreasure,
                modelId = event.Value.BaseGetGameResourceList[1].Treasure[1].TreasureModelId,
                entityId = event.Value.BaseGetGameResourceList[1].Treasure[1].Id,
                guideCallback = function()
                    self:correctGuideEventId()
                    self:executeGuide()
                end
            })
            cc.Director:getInstance():getRunningScene():addChild(layer)
            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("宝物合成成功！")})
            self:getParent():getParent():getParent():getParent():refreshUi()
        end

        for i,v in pairs(self.mDebrisCardList) do
            ui.newEffect({
                parent = v,
                effectName = "effect_ui_duobaoyujia",
                animation = "xishou" ,
                position = cc.p(v:getContentSize().width * 0.5, v:getContentSize().height * 0.5),
                loop = false,
                completeListener = i==#self.mDebrisCardList and function()
                    for j ,v2 in pairs(self.mDebrisCardList) do
                        local system = cc.ParticleSystemQuad:create("duobao.plist")
                        system:setPosition(v2:getPosition())
                        self:addChild(system,2)

                        local actionArray = {}
                        table.insert(actionArray, cc.MoveTo:create(0.3, cc.p(885, 320)))
                        table.insert(actionArray, cc.CallFunc:create(function()
                            if j ==#self.mDebrisCardList then
                               local effect =  ui.newEffect({
                                    parent = self,
                                    effectName = "effect_ui_duobaoyujia",
                                    animation = "bao" ,
                                    position = cc.p(885, 320),
                                    loop = false,
                                    startListener = function()
                                        -- 新手引导逻辑, 特效开始时不显示新手引导遮罩
                                        if self.mGuideLayer then
                                            self.mGuideLayer:setVisible(false)
                                        end
                                    end,
                                    completeListener = function()
                                        -- 新手引导逻辑, 特效结束时重新显示新手引导遮罩
                                        if self.mGuideLayer then
                                            self.mGuideLayer:setVisible(true)
                                        end
                                        callFunc()
                                    end,
                                    endRelease = true,
                                })
                               effect:setLocalZOrder(1)
                            end
                        end))
                        table.insert(actionArray, cc.CallFunc:create(function()
                            system:setVisible(false)
                        end))
                        system:runAction(cc.Sequence:create(actionArray))
                    end
                end or nil,
                startListener = function()
                    playEffect("sound_bw_hecheng.mp3")
                    if self.mComposeBtn then
                        self.mComposeBtn:setTouchEnabled(false)
                    end
                    if i == 1 then
                        self.mLockLayer = require("Common.ModalColorLayer").new({
                            bgImage = "",
                            color4B = cc.c4b(0, 0, 0, 0),
                            closeBtnImage = ""
                        })
                        self:addChild(self.mLockLayer)
                    end
                end,
                endRelease = true,
            })
        end
    end
end

function TreasureDebrisLayer:refreshScroview(treasureList)
    local modelID = math.floor(self.mTreasureList[self.mMiddleIndex + 1][1].TreasureDebrisModelId / 100)
    local selectIndex = 0
    self.mTreasureList = treasureList

    for i , v in pairs(self.mTreasureList) do
        for j ,v2 in pairs(v) do
            if modelID == math.floor(v2.TreasureDebrisModelId /100) then
                selectIndex = i - 1
                break
            end
        end
    end

    self.mSliderView:reloadData()
    self.mSliderView:setSelectItemIndex(selectIndex)
    self.mMiddleIndex = selectIndex
    --self.mSliderView:setSelectItemIndex(1)
    --if self.mMiddleIndex >= #self.mTreasureList then
    --    self.mSliderView:setSelectItemIndex(#self.mTreasureList - 1)
    --    self.mMiddleIndex = #self.mTreasureList - 1
    --end
    self:createProductNode(self.mMiddleIndex)
    self:createFragmentNode(self, self, self.mTreasureList[self.mMiddleIndex+1])

    -- 执行该页面当前的新手引导
    self:correctGuideEventId()
    self:executeGuide()
end

function TreasureDebrisLayer:requestForOneKey(treasureModelId)
    LoadingWait:begin(cc.Director:getInstance():getRunningScene())
    HttpRequest("TreasureLoot","TreasureLootForOneKey", {treasureModelId}, handler(self, self.responseForKey))
end

function TreasureDebrisLayer:responseForKey(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        local tenlayer = require("Grab.GrabForOneKeyLayer").new({
            reward  = event.Value, 
            onClose = function(target)
                target:removeFromParent()
                self:getParent():getParent():getParent():getParent():refreshUi()
            end
        })
        cc.Director:getInstance():getRunningScene():addChild(tenlayer)

        --升级判断
        NetworkResData:showUpdateLayer(function()
        --是否开启新手引导的判断
            if not GuideMng:checkModuleJump() then
                TimedTask:checkForNotice()
            end
        end)

    end

end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function TreasureDebrisLayer:correctGuideEventId()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        local newEventId = eventId

        if eventId == 178 -- 箭头指向空缺的碎片格子
                or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
                or eventId == 179 -- 箭头指向第一个对手后方的“抢夺”按钮。
                or eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
                or eventId == 1792 -- 箭头指向翻牌界面中的确定按钮
                or eventId == 180 then-- 箭头指向合成按钮
            local treasureCount = #NetworkResData:getTreasureList()
            if treasureCount > 0 then -- 说明已合成了宝物
                newEventId = 183
            else
                if self.canCompose then -- 可以合成
                    if eventId == 178 -- 箭头指向空缺的碎片格子
                            or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
                            or eventId == 179 then-- 箭头指向第一个对手后方的“抢夺”按钮。
                        newEventId = 180
                    end
                else
                    if eventId == 1791-- 箭头指向翻牌界面中的第一张牌
                            or eventId == 1792 -- 箭头指向翻牌界面中的确定按钮
                            or eventId == 180 then-- 箭头指向合成按钮
                        newEventId = 178
                    end
                end
            end
        end

        if newEventId ~= eventId then
            GuideMng:setGuideOrdinalByEventId(otherGuideId, newEventId)
        end
    end
end

--- 执行该页面当前的引导步骤
function TreasureDebrisLayer:executeGuide()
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
        if eventId == 178 -- 箭头指向空缺的碎片格子
                or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
                or eventId == 180 then -- 箭头指向合成按钮。
            if eventId == 1781 and self.mDebrisInfsoLayer then
                createGuideLayer(self.mDebrisInfsoLayer, eventId)
            else
                local tempParent = getNodeRootParent(self)
                createGuideLayer(tempParent, eventId)
            end
            return
        elseif eventId == 181 then   -- 箭头指向宝物界面右上方的关闭按钮
            -- 通知父页面刷新新手引导
            local rootParent = getNodeRootParent(self)
            if rootParent then
                rootParent:executeGuide()
            end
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
function TreasureDebrisLayer:getGuideCrystalRect(eventId)
    if eventId == 178 then -- 箭头指向空缺的碎片格子
        if self.mLackDebrisCardList and #self.mLackDebrisCardList > 0 then
            return getControlWorldSpaceRect(self.mLackDebrisCardList[1])
        end
    elseif eventId == 1781 then-- 箭头指向碎片信息框的确定按钮
        return getControlWorldSpaceRect(self.mGrabButton)
    elseif eventId == 180 then -- 箭头指向合成按钮。
        return getControlWorldSpaceRect(self.mComposeBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function TreasureDebrisLayer:getClickRect(eventId)
    if eventId == 178 then -- 箭头指向空缺的碎片格子
        if self.mLackDebrisCardList and #self.mLackDebrisCardList > 0 then
            return getControlWorldSpaceRect(self.mLackDebrisCardList[1])
        end
    elseif eventId == 1781 then-- 箭头指向碎片信息框的确定按钮
        return getControlWorldSpaceRect(self.mGrabButton)
    elseif eventId == 180 then -- 箭头指向合成按钮。
        return getControlWorldSpaceRect(self.mComposeBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function TreasureDebrisLayer:nextStep(eventId, guideId)
    if eventId == 178 -- 箭头指向空缺的碎片格子
            or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
            or eventId == 180 then-- 箭头指向合成按钮。
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
    if eventId == 1781 then -- -- 箭头指向碎片信息框的确定按钮
        local tempParent = getNodeRootParent(self)
        -- 新手引导遮罩对象(防止在新手引导过程中玩家操作过快中断引导)
        self.mGuideLayer = require("Guide.GuideLayer").new()
        self.mGuideLayer:setPosition(cc.p(0, 0))
        tempParent:addChild(self.mGuideLayer)
    end
end

return TreasureDebrisLayer
