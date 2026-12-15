--[[
    文件名：HeroListScene
	描述：武将列表
	创建人：黄涛（大）
	创建时间：2014.04.03
-- ]]


require("Config.HeroModel")
require("Config.HeroStepRelation")

local BattleDataCache = require("Adventure.BattleDataCache")
local HeroSelectType = {
    eHeroSelect = 1,--武将选择
    eHeroManySelect = 2,--多项选择
    eHeroUpdate = 3,--武将强化，升级选择

}
local TabItem = {
    kTabSelected = 1,--已上阵
    kTabUnselected = 2,--未上阵
    kTabDebris = 3, --碎片
}
local HeroListScene = class ("HeroListScene",function()
    return ui.newScene("HeroListScene")
end)

--武将强化选择选择界面两个参数，selectIndex:当前选择页面（未上阵，已上阵）
function HeroListScene:ctor(pragrams)
    self.mCurTab = pragrams and pragrams.selectType > 0 and pragrams.selectType <=3 and pragrams.selectType or 1
--    --背景图
--    local bgLayer = require("Common.CommonBgLayer").new({bgSprite = "zr_063.jpg",
--        title = "学员",
--        closeBtnImage = "zr_040.png", returnAction=function()
--            -- 关闭按钮执行不同的操作
--            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
--        end})
--    self:addChild(bgLayer)

    self.mBgLayer = require("Common.CommonBgLayer").new({title = "rw_3.png", bgSprite = "c_25.jpg", closeBtnImage = "c_15.png", showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold}, useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0)
    end,
    })
    self:addChild(self.mBgLayer)

    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    --背景图片
    local bgLayer2 = cc.Sprite:create("rw_5.jpg")
    bgLayer2:setPosition(cc.p(568, 10))
    bgLayer2:setAnchorPoint(cc.p(0.5, 0))
    self.mParentSprite:addChild(bgLayer2)

    --拥有武将的个数
    self.haveHeroLable =  ui.newLabel{
        text = "",
        size = 26,
        color = ColorList.ccWhite,
        needOutLine = true,
        font = _FONT_TITLE
    }
    self.haveHeroLable:setAnchorPoint(cc.p(0,0.5))
    self.haveHeroLable:setPosition(cc.p(540, 550))
    self.mParentSprite:addChild(self.haveHeroLable)
    self:updateHeroCountLabel(0)

    --未上阵的时候，可以扩充
    --选择按钮
    self.mExpandbutton = ui.newButton(
        {
            normalImage = "c_7.png",
            text = TR("扩充"),
            fontSize = 24,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            position = (cc.p(965, 550)),
            clickAction = function()
                local callBack = function()
                    self:updateHeroCountLabel(self.mUnBattleTotalCount or (self.mUnBattleHeroList and #self.mUnBattleHeroList) or 0)
                    -- 当前拥有的金币和将魂
                    if self.mBgLayer then
                        self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eGold})
                    end
                end
                local tempLayer = require("Bag.BagExpandTipLayer").new({bagModelID = 5, successCallback = callBack})
                self:addChild(tempLayer)
            end
        }
    )
    self.mParentSprite:addChild(self.mExpandbutton)

    local layer2Size = self.mParentSprite:getContentSize()
    --左右箭头
    local leftArrow = cc.Sprite:create("c_29.png")
    leftArrow:setRotation(180)
    leftArrow:setPosition(cc.p(20, layer2Size.height * 0.5))
    leftArrow:setAnchorPoint(cc.p(1,0.5))
    self.mParentSprite:addChild(leftArrow,200)

    local rightArrow = cc.Sprite:create("c_29.png")
    rightArrow:setPosition(cc.p(layer2Size.width - 20, layer2Size.height * 0.5))
    rightArrow:setAnchorPoint(cc.p(1,0.5))
    self.mParentSprite:addChild(rightArrow,200)

--
--    --上阵主将
--    self.mbattleHeroList = {}
--    --未上阵主将
--    self.mUnBattleHeroList ={} --未上阵主将
--    --    tableview

    self:createTableView()
--
--    --已上阵和未上阵的界面选择按钮
    local function cellOfPage(parent, idx)
        bgLayer2:setVisible(true)
        self.mExpandbutton:setVisible(false)
        self.haveHeroLable:setVisible(false)
        if self.mSliderView then
            self.mSliderView:setVisible(true)
            self.mSliderView:setTouchEnabled(true)
        end
        if self.mDebrisLayer then
            self.mDebrisLayer:removeFromParent()
            self.mDebrisLayer = nil
            self.mInforNode = nil
        end

        if idx == TabItem.kTabSelected then
            self.mCurTab = TabItem.kTabSelected
            if self.mbattleHeroList then
                self.mSliderView:reloadData()
                self.mSliderView:minContainerOffset()
            end
        elseif idx == TabItem.kTabUnselected then
            self.mExpandbutton:setVisible(true)
            self.haveHeroLable:setVisible(true)
            self.mCurTab = TabItem.kTabUnselected
            if self.mUnBattleHeroList then
                self.mSliderView:reloadData()
                self.mSliderView:minContainerOffset()
            end
        elseif idx == TabItem.kTabDebris then
            bgLayer2:setVisible(false)
            if self.mSliderView then
                self.mSliderView:setVisible(false)
                self.mSliderView:setTouchEnabled(false)
            end
            self.mCurTab = TabItem.kTabDebris
            self:createDebris()
        end

    end
    self.mTabLayer = require("Common.TabView").new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  = cc.size(0, 0),
        default= self.mCurTab,
        isVert = false,
        tabList = {
            { x = 50, y = 0, text = TR("已上阵")},
            { x = 200, y = 0, text = TR("未上阵")},
            { x = 350, y = 0, text = TR("人物碎片")},
        },
        cellHandler = cellOfPage,
        changedHandler = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(0, 524))
    self.mParentSprite:addChild(self.mTabLayer)

--    self:createTableView()

    --是否存在新学员
    if NetworkResData:newHeroIdListIsEmpty() == false then
        self.mTabLayer:setNewSprite(2)
    end

    --是否可合成
    if self:checkCanfuse() == true then
        self.mTabLayer:setBubbleNumber(3, 0)
    end


    --请求战斗节点信息数据
    --BattleDataCache:init()
end

function HeroListScene:onEnterTransitionFinish()
    -- 武将列表
    local allHeroList = NetworkResData:getHeroList(false)
    self.mbattleHeroList = {}
    local tempList ={}
    self.mUnBattleHeroList = {}



    for i = 1 , #allHeroList do
        local a, b = NetworkResData:heroInFormation(allHeroList[i].Id)
        if a == true and b == false then
            table.insert(tempList , allHeroList[i])
        else
            table.insert(self.mUnBattleHeroList , allHeroList[i])
        end
    end

    self.mUnBattleHeroList, self.mUnBattleTotalCount = groupCleanHeroes(self.mUnBattleHeroList)

    --阵容卡槽信息
    local formationInfo = NetworkResData:getFormationInfo().SlotInfos
    for i, v1 in pairs(formationInfo) do
        for j ,v2 in pairs(tempList) do
            if v1.HeroId == v2.Id then
                table.insert(self.mbattleHeroList, v2)
                break
            end
        end
    end


    --小伙伴列表
    local tempList = {}
    for i ,v in pairs(NetworkResData:getFormationInfo().MateInfos) do
        tempList[v.HeroId] = clone(v)
    end

    --未上阵的排序
    table.sort(self.mUnBattleHeroList, function(hero1, hero2)
        local temp1 = 10
        local temp2 = 10
        if tempList[hero1.Id] then
            temp1 = tempList[hero1.Id].SlotId
        end

        if tempList[hero2.Id] then
            temp2 = tempList[hero2.Id].SlotId
        end

        local heroTable1 = HeroModel.items[hero1.HeroModelId]
        local heroTable2 = HeroModel.items[hero2.HeroModelId]
        if heroTable1 and heroTable2 then
            if temp1 == temp2 then
                if  heroTable1.quality == heroTable2.quality then
                    if hero1.HeroModelId == hero2.HeroModelId then
                        return hero1.Lv > hero2.Lv
                    else
                        return hero1.HeroModelId > hero2.HeroModelId
                    end
                else
                    return heroTable1.quality > heroTable2.quality
                end
            else
                return temp1 < temp2
            end
        end
    end)

    self:updateHeroCountLabel(self.mUnBattleTotalCount or #self.mUnBattleHeroList)
--    self.mListView:removeAllItems()
--    for i = 1,#self.mbattleHeroList do
--        self.mListView:pushBackCustomItem(self:createCell(self.mbattleHeroList[i]))
--    end
    self.mSliderView:reloadData()
--    if self.mContentOffset then
--        self.tableview:setContentOffset(self.mContentOffset)
--    end

    -- 当前拥有的金币和将魂
    if self.mBgLayer then
        self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eGold})
    end
end

function HeroListScene:onExitTransitionStart()
    NetworkResData:clearNewHeroId()
    if self.mTabLayer then
        self.mTabLayer:moveNewSprite()
    end
end


--创建tablebiew
function HeroListScene:createTableView()
    self.mSliderView = require("Common.SliderTableView").new({width = 1096,
        height = 500,
        isVertical = false,
        selectIndex = self.mMiddleIndex,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
            local count = 0
            if self.mCurTab == TabItem.kTabSelected then
                count = self.mbattleHeroList and #self.mbattleHeroList or 0
            elseif self.mCurTab == TabItem.kTabUnselected then
                count = self.mUnBattleHeroList and #self.mUnBattleHeroList or 0
            elseif self.mCurTab == TabItem.kTabDebris then
                count = 0
            end

            return count
        end,
        itemSizeOfSlider = function(sliderView)
            return 400,500
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            if (itemNode) then
                local hero ={}
                if self.mCurTab == TabItem.kTabSelected then
                    hero = self.mbattleHeroList[index + 1]
                elseif self.mCurTab == TabItem.kTabUnselected then
                    hero = self.mUnBattleHeroList[index + 1]
                elseif self.mCurTab == TabItem.kTabDebris then

                end
                local node = self:createCell(hero)
                itemNode:addChild(node)
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            self.mMiddleIndex = selectIndex

        end,
        sliderDidScrollBegin = function(sliderView)
        -- Todo
        end,
        sliderDidScrollEnd = function(sliderView)
        -- Todo
        end})
    self.mSliderView:setPosition(cc.p(20, 20))
    self.mSliderView:setAnchorPoint(cc.p(0,0))
    self.mSliderView:setSelectItemIndex(0)
    self.mParentSprite:addChild(self.mSliderView, 100)


end

function HeroListScene:updateHeroCountLabel(usedCount)
    if tolua.isnull(self.haveHeroLable) then
        return
    end
    local bagHero = NetworkResData:getAllBagInfo()[BagType.eHero]
    local totalSize = bagHero and bagHero.Size or 0
    if totalSize >= 999999 then
        self.haveHeroLable:setString(string.format("Số lượng Tướng: %d/Vô hạn", usedCount or 0))
    else
        self.haveHeroLable:setString(string.format(TR("人物数量:%d/%d"), usedCount or 0, totalSize))
    end
end

function HeroListScene:createCell(hero)
    local cellSize = cc.size(350, 480)
    local cell = ccui.Layout:create()
    cell:setContentSize(cellSize)

    local currentHero = hero
    local rawHero = (NetworkResData.getHero and NetworkResData:getHero(currentHero.Id)) or currentHero
    -- 当前武将模型表
    local heroTable = HeroModel.items[currentHero.HeroModelId]
    --武将
    local figureNode = cc.Node:create()
    cell:addChild(figureNode)

    figureNode.figure = figure.createFigure({
        heroModelID = currentHero.HeroModelId,
        parent =  figureNode,
        position = cc.p(0, 0),
        scale = 0.7,
        buttonAction = function()
            local tempLayer = require("Hero.HeroInforLayer").new(rawHero)
            self:addChild(tempLayer)
        end,
    })
    figureNode:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.18))

    --判断该武将是否为新的武将
    local isNewHero = (currentHero._hasNew ~= nil) and currentHero._hasNew or NetworkResData:heroInNewHeroIdList(currentHero.Id)
    if isNewHero == true and self.mCurTab == TabItem.kTabUnselected then
        local newSprite = ui.createNewSprite({parent = cell})
        newSprite:setPosition(cc.p(cellSize.width * 0.15, cellSize.height * 0.77))
    end


    local nameColor = {"FFFFFF", "06FF00", "00ECFF", "F100FF", "FF7A00" }
    require("Config.QualityModel")
    local color = nameColor[QualityModel.items[heroTable.quality] and QualityModel.items[heroTable.quality].colorLV or 1]

    local name

    if heroTable.specialType and heroTable.specialType == 255 then
        name = NetworkResData:getPlayerInfo(false).PlayerName
    else
        name = heroTable.name
    end

    --等级，名字和进阶数
    local stackCount = tonumber(currentHero._stackCount or currentHero.Num) or 1
    local stackSuffix = stackCount > 1 and string.format(" (x%d)", stackCount) or ""
    local tempLable =ui.newLabel{
        text = string.format("{ffffff,%s}%d {%s,%s}%s {%s,%s}+%d%s",_FONT_DEFAULT,currentHero.Lv,color, isNeedDefault(currentHero.HeroModelId) == false and  _FONT_PANGWA or _FONT_DEFAULT, name,color,_FONT_DEFAULT, currentHero.Step, stackSuffix),
        size = 24,
        needShadow = true,

    }

    tempLable:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.95))
    cell:addChild(tempLable)

    if heroTable then
        if QualityModel.items[heroTable.quality] then
            local startCount = QualityModel.items[heroTable.quality].starLV or 1
            for i = 1, startCount do
                local startLavle = cc.Sprite:create("c_30.png")
                startLavle:setPosition(cc.p((cellSize.width / 2  - math.ceil((QualityModel.items[heroTable.quality].starLV or 1) - 1) * 20) + (i - 1) * 40, cellSize.height * 0.89))
                cell:addChild(startLavle)
            end
        end
    end

    --资质
    if heroTable then
        local qualityLable = ui.newLabel{
            text = string.format(TR("资质：%d"), heroTable.quality),
            size = 26,
            needShadow = true,
        }
        qualityLable:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.82))
        qualityLable:setColor(ColorList.ccWhite)
        cell:addChild(qualityLable)
    end


    local enhanceButton = ui.newButton({
        normalImage = "c_8.png",
        text = TR("升级"),
        fontSize = 30,
        textColor = ColorList.ccWhite,
        clickAction = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroLvUp)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return
            end
            cc.Director:getInstance():pushScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eUpdate, rawHero))
        end
    })
    enhanceButton:setPosition(cc.p(cellSize.width * 0.28, cellSize.height * 0.07))
    cell:addChild(enhanceButton)

    local breakthroughButton = ui.newButton({
        normalImage = "c_8.png",
        text = TR("突破"),
        fontSize = 30,
        textColor = ColorList.ccWhite,
        clickAction = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return
            end
            cc.Director:getInstance():pushScene(require("Hero.HeroUpdateScene").new(HeroEnhance.eBreakthrough, rawHero))
        end
    })
    breakthroughButton:setPosition(cc.p(cellSize.width * 0.72, cellSize.height * 0.07))
    cell:addChild(breakthroughButton)

    --当该主将不能突破的时候不显示突破按钮
    if  not HeroStepRelation.items[currentHero.HeroModelId] or not HeroStepRelation.items[currentHero.HeroModelId][1] then
        breakthroughButton:setVisible(false)
        enhanceButton:setPositionX(cellSize.width * 0.5)
    end
    --主角的时候不显示强化按钮
    if heroTable.specialType and heroTable.specialType == 255 then
        enhanceButton:setVisible(false)
        breakthroughButton:setPositionX(cellSize.width * 0.5)
    end

    return cell

end

function HeroListScene:createDebris()
    self.mDebrisLayer = cc.Node:create()
    self.mParentSprite:addChild(self.mDebrisLayer,200)
    local selSprite

    --获取武将碎片背包数据
    local bagData = NetworkResData:getAllBagInfo()[2]
    --获取学员碎片列表
    local heroDebirsList = NetworkResData:getGoodsList(false).HeroDebris
    table.sort(heroDebirsList, function(debirs1, debirs2)
        local table1 = GoodsModel.items[debirs1.GoodsModelId]
        local table2 = GoodsModel.items[debirs2.GoodsModelId]
        local canFuse1 = debirs1.Num / table1.maxNum >= 1 and 1 or 0
        local canFuse2 = debirs2.Num / table2.maxNum >= 1 and 1 or 0

        if  canFuse1 == canFuse2 then
            if debirs1.Num == debirs2.Num then
                return table1.quality > table2.quality
            else
                return debirs1.Num > debirs2.Num
            end
        else
            return  canFuse1 > canFuse2
        end
--         local a = debirs1.maxNum

    end)

    --背景图片
    local bgImageInfo = {
         { -- 背景框框
            img = "rw_6.jpg",
            anchorPoint = cc.p(0, 0),
            position = cc.p(13, 10),
        },
        { -- 右边框框
            img = "c_27.png",
            anchorPoint = cc.p(1, 0),
            position = cc.p(self.mParentSprite:getContentSize().width - 20, 10),
        },
    }
    for _, v in pairs(bgImageInfo) do
        local bg = cc.Sprite:create(v.img)
        bg:setAnchorPoint(v.anchorPoint or cc.p(0.5, 0.5))
        bg:setPosition(v.position)
        self.mDebrisLayer:addChild(bg)
    end

    self.debrisInfor = function(debris,heroCard)
        if heroCard then
            if selSprite then
                selSprite:removeFromParent()
            end
            selSprite = cc.Sprite:create("c_34.png")
            selSprite:setPosition(cc.p(heroCard:getContentSize().width/2, heroCard:getContentSize().height/2))
            heroCard:addChild(selSprite)
        end

        if self.mInforNode then
            self.mInforNode:removeAllChildren()
        else
            self.mInforNode = cc.Node:create()
            self.mDebrisLayer:addChild(self.mInforNode)
        end
        if not debris then
            return
        end
        local goodsCard, card = createCardNode({resourceTypeSub = ResourcetypeSub.eHeroDebris, modelId = debris.GoodsModelId, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eDebris}, isTouch = true})
        goodsCard:setPosition(cc.p(550, 450))
        self.mInforNode:addChild(goodsCard)
        require("Config.GoodsModel")
        local debrisTable = GoodsModel.items[debris.GoodsModelId]

        if not debrisTable then
            return
        end
        -- 名字
        local nameLabel = ui.newLabel{
            text = debrisTable.name,
            size = 30,
            color = GetColorByQuality(debrisTable.quality, 1,true),
            needOutLine = true,
            font = _FONT_PANGWA,
            x = 640,
            y = 470,
        }
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mInforNode:addChild(nameLabel)

        -- 资质
        local nameLabel = ui.newLabel{
            text = string.format(TR("资质：%d"), debrisTable.quality),
            size = 26,
            color = GetColorByQuality(debrisTable.quality, 1,true),
            needShadow = true,
            x = 640,
            y = 420,
        }
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mInforNode:addChild(nameLabel)
        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(800, 380))
        lineSprite:setScaleX(2.5)
        self.mInforNode:addChild(lineSprite)

        --简介
        local tempLabel = ui.newLabel({
            text = debrisTable.intro,
            font = _FONT_DEFAULT,
            size = 26,
            color = ColorList.ccBlack,
            outlineColor = nil,
            outlineSize = 0,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP ,
            dimensions = cc.size(420, 120)
        })
        tempLabel:setPosition(cc.p(600,320))
        tempLabel:setAnchorPoint(cc.p(0, 1))
        self.mInforNode:addChild(tempLabel)


        local tempLabel = ui.newLabel{
            text = string.format(TR("%d个人物碎片可以合成一个人物"), debrisTable.maxNum),
            size = 26,
            color = ColorList.ccBlack,
            outlineColor = nil,
            x = 600,
            y = 200,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mInforNode:addChild(tempLabel)
        -- 拥有
        local havelabel = ui.newLabel{
            text = string.format(TR("当前拥有:%d／%d"), debris.Num, debrisTable.maxNum),
            size = 26,
            color = ColorList.ccBlack,
            outlineColor = nil,
            x = 660,
            y = 160,
        }
        havelabel:setAnchorPoint(cc.p(0, 0.5))
        self.mInforNode:addChild(havelabel)

        --合成和查看掉落
        --选择按钮
        local button = ui.newButton(
            {
                normalImage = "c_7.png",
                text = debris.Num < debrisTable.maxNum and TR("合成") or TR("可合成"),
                fontSize = 24,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = (cc.p(650, 100)),
                clickAction = function()
                    local good = heroDebirsList[self.selectIndex]
                    LoadingWait:begin(self)
                    HttpRequest("Goods","GoodsUse", {good.Id, good.GoodsModelId, debrisTable.maxNum}, function(event)
                        LoadingWait:ends()
                        if event and event.Status == 0 then
                            table.insert(self.mUnBattleHeroList,event.Value.BaseGetGameResourceList[1].Hero[1])
                            self.selectIndex = 1
                            self.pageView:reloadData()
                            self.debrisInfor(heroDebirsList[1])

                            --是否可合成
                            if self:checkCanfuse() == true then
                                self.mTabLayer:setBubbleNumber(3, 0)
                            else
                                self.mTabLayer:setBubbleNumber(3, -1)
                            end

                            local HeroInforLayer = require("Hero.HeroInforLayer").new({modelId = event.Value.BaseGetGameResourceList[1].Hero[1].HeroModelId, entityId = event.Value.BaseGetGameResourceList[1].Hero[1].HeroModelIdId})
                            cc.Director:getInstance():getRunningScene():addChild(HeroInforLayer)

                            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("碎片合成成功！")})
                        end
                    end)
                end,
            }
        )
        self.mInforNode:addChild(button)

        --选择按钮
        local button = ui.newButton(
            {
                normalImage = "c_7.png",
                text = TR("查看掉落"),
                fontSize = 24,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = (cc.p(920, 100)),
                clickAction = function()
--                    local tempLayer = require("Bag.GoodsOutViewerLayerr").new({goodsData = heroDebirsList[self.selectIndex], chapterList = self.mChapterList, battleInfo = self.mBattleInfo})
--                    self:addChild(tempLayer)
                    local function cacheOK()
                        local layer = require("Bag.GoodsOutViewerLayer").new{
                            goodsData = heroDebirsList[self.selectIndex],
                            chapterList = self.mChapterList,
                            battleInfo = self.mBattleInfo,
                            fromScene = "HeroListScene"}
                        self:addChild(layer)
                    end
                    self:requestBattleInfo(cacheOK)
                end,
            }
        )
        self.mInforNode:addChild(button)
    end

    if #heroDebirsList > 0 then
        self.debrisInfor(heroDebirsList[1])
        self.selectIndex = 1
    end

    local pageRow = 4
    local pageColumn = 4
    local createCellView = function(cell, page)
        for i = 1, pageRow  * pageColumn do
            if (page - 1) * pageRow  * pageColumn + i <= #heroDebirsList then

                local heroDebris = heroDebirsList[(page - 1) * pageRow  * pageColumn + i]
                local touchFunction = function(heroCard)
                    self.debrisInfor(heroDebris, heroCard)
                    self.selectIndex = (page - 1) * pageRow  * pageColumn + i
                end
                local goodsCard, card = createCardNode({resourceTypeSub = ResourcetypeSub.eHeroDebris, modelId = heroDebris.GoodsModelId, num = heroDebris.Num, cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eBorder, CardShowAttr.eDebris, heroDebris.Num >= GoodsModel.items[heroDebris.GoodsModelId].maxNum and CardShowAttr.eSynthetic or nil}, isTouch = true, callFunc = touchFunction, container = self.pageView})
                goodsCard:setPosition(cc.p(50 + (90 +20) * ((i-1) % pageRow), 410 - 115 * (math.ceil(i / pageColumn) - 1)))
                cell:addChild(goodsCard)

                if self.selectIndex == (page - 1) * pageRow * pageColumn + i then
                    selSprite = cc.Sprite:create("c_34.png")
                    selSprite:setPosition(cc.p(goodsCard:getContentSize().width/2, goodsCard:getContentSize().height/2))
                    goodsCard:addChild(selSprite)
                end
            elseif (page - 1) * pageRow  * pageColumn + i <= bagData.Size then
                local cellBg = cc.Sprite:create("c_92.png")
                cellBg:setPosition(cc.p(50 + (cellBg:getContentSize().width +20) * ((i-1) % pageRow), 410 - 115 * (math.ceil(i / pageColumn) - 1)))
                cell:addChild(cellBg)
            end
        end
    end

    --创建pageview
    self.pageView = require("Common.PageView").new{
        pageSize = cc.size(440, 490),
        numberHandler =  function()
            return #heroDebirsList > bagData.Size and math.ceil((#heroDebirsList) / pageColumn / pageRow) or math.ceil(bagData.Size / pageColumn / pageRow)
        end,
        cellHandler = createCellView,
        changedHandler = function() end,
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(25, 20)
    self.pageView:setCustomScrollThreshold(50)
    self.mDebrisLayer:addChild(self.pageView)

end

function HeroListScene:checkCanfuse()

    for i, v in pairs(NetworkResData:getGoodsList(false).HeroDebris) do
        if v.Num >= GoodsModel.items[v.GoodsModelId].maxNum then
            return true
        end
    end
    return false
end

function HeroListScene:requestBattleInfo(callBack)
    local inited = BattleDataCache:init()
    if inited then
        local charpterList = BattleDataCache:readChapterList()
        if charpterList then
            self.mChapterList = clone(charpterList)
            self.mBattleInfo = BattleDataCache:readBattleInfo()

            -- 调用callBack函数
            return callBack and callBack()
        end
    end
    LoadingWait:begin(self)
    HttpRequest("Battle", "GetBattleInfo", {1, 1}, function(result)
        self:responseBattleData(result, callBack)
    end)
end

function HeroListScene:responseBattleData(result, callBack)
    LoadingWait:ends()
    if result and result.Status == 0 then
        -- 缓存数据
        BattleDataCache:writeBattleInfo(result.Value.BattleInfo)
        BattleDataCache:writeChapterList(result.Value.ChapterList)

        self.mBattleInfo = clone(result.Value.BattleInfo)
        self.mChapterList = clone(result.Value.ChapterList)

        -- 调用callBac函数
        return callBack and callBack()
    end
end


return HeroListScene