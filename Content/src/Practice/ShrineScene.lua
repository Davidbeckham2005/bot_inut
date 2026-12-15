--[[
    文件名：ShrineScene
	描述：四魂神龛主界面
	创建人：shuaixitao
	创建时间：2014.09.19
--]]
local CardNode = require("Common.CardNode")
local scheduler = cc.Director:getInstance():getScheduler()
--滑动列表信息配置表
local FlowViewConfig = {}

--local LEFT_POINT  = cc.p(227, 320)
--local CENTER_POINT  = cc.p(480, 320)
--local RIGHT_POINT  = cc.p(766, 320)

local GoddessConfig = {
    [1] = {name = TR("幸\n魂"), firstImg = "shsk_3.png", secondImg = "shsk_7"},
    [2] = {name = TR("和\n魂"), firstImg = "shsk_4.png", secondImg = "shsk_8"},
    [3] = {name = TR("奇\n魂"), firstImg = "shsk_5.png", secondImg = "shsk_9"},
}

local BASE_ZORDER = 100
local GODDESS_IMAGE_TAG = 1111
local GODDESS_BKG = 1122

local ShrineScene = class("ShrineScene", function()
    return ui.newScene("ShrineScene")
end)

function ShrineScene:ctor(onCloseback)
    self.mSelectedTag = 1
    self.mSpriteNodeData = {}
    self.mClickEnabled = true
     --初始化参数, by svi
    self.kMajorAxisa = 240  --长轴
    self.kMinorAxisb = 60   --短轴
    self.kCenterPoint = cc.p(568, 340)

    self.kTotalDisplayCardNum = #GoddessConfig
    self.kCenterCardIndex = math.floor(self.kTotalDisplayCardNum / 2)
    self.kStartAngle = 568
    self.kTotalAngle = 2260 -- 弧线的开始角度
    self.kEndAngle = self.kTotalAngle + self.kStartAngle  --弧线的结束角度
    self.kEachSpriteAngleRange = self.kTotalAngle / self.kTotalDisplayCardNum
    self.kAngleOffset = math.floor((self.kTotalDisplayCardNum % 2) * (self.kEachSpriteAngleRange / 2))
    self.mLastTouchPosition = cc.p(0,0)
    self.mCurrentTouchPosition = cc.p(0,0)

    --创建背景层
    self.mBackLayer = require("Common.CommonBgLayer").new({
        bgSprite = "shsk_2.jpg",
        closeBtnImage = "c_15.png",
        returnAction = function()
            if onCloseback then
                onCloseback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end
    })
    self:addChild(self.mBackLayer)

    --  触摸开始事件
    local function onBegan(touch, event)
        local position = touch:getLocation()
        if not self.mIsGoddess or position.y < Adapter.AutoPosY(180) then
            return false
        end
        if position.x < Adapter.AutoPosX(160) or position.x > Adapter.AutoPosX(1136-180) then
            return false
        end
        self.mCurrentTouchPosition = cc.p(position.x, position.y)
        self:unscheduleUpdate()
        self:stopAction()
        return true
    end
    --  触摸移动事件
    local function onMoved(touch, event)
        local position = touch:getLocation()
        self.mLastTouchPosition = self.mCurrentTouchPosition
        self.mCurrentTouchPosition = cc.p(position.x, position.y)
        local diffx = self.mCurrentTouchPosition.x - self.mLastTouchPosition.x
        if (self.kTotalDisplayCardNum <= 4) then
            self:updateSpritePosition(diffx * 3)
        end
    end
    --  触摸结束事件
    local function onEnd(touch, event)
        self:scheduleUpdate()
    end

    local listener = cc.EventListenerTouchOneByOne:create()
    listener:setSwallowTouches(false)
    listener:registerScriptHandler(onBegan, cc.Handler.EVENT_TOUCH_BEGAN)
    listener:registerScriptHandler(onMoved, cc.Handler.EVENT_TOUCH_MOVED)
    listener:registerScriptHandler(onEnd, cc.Handler.EVENT_TOUCH_ENDED)
    local dispatcher = self.mBackLayer:getEventDispatcher()
    dispatcher:addEventListenerWithSceneGraphPriority(listener, self.mBackLayer)

    self.mParentSprite = self

    self.mCurrentTypeId = 2
    self.mGloryDataList = {}

    self.mCurFAP = NetworkResData:getPlayerInfo().FAP

    local titleBkg = cc.Sprite:create("shsk_10.png")
    titleBkg:setScale(Adapter.MinScale)
    titleBkg:setPosition(Adapter.AutoPos(568, 610))
    self.mParentSprite:addChild(titleBkg)

    local titleLabel = ui.newLabel({
        text = TR("灵石等级之和每升{ffffff}10{effd2d}级，荒魂灵石都将与其产生共鸣，耐力上限{ffffff}+1"),
        font = _FONT_TITLE,
        size = 24,
        color = cc.c3b(0xef,0xfd, 0x2d),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    titleLabel:setPosition(cc.p(891/2, 16))
    titleBkg:addChild(titleLabel)

    self:createAttrImproveUI()
    self:createGoddess()
    self:refershPropsData()
    self:createListView()
    self:updateSpritePosition(self.mSelectedTag)
    self:requestSync()

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

function ShrineScene:onEnterTransitionFinish()
    local btnOneKeyUpgrade = ui.newButton({
        normalImage = "c_7.png",
        text = TR("一键升级"),
        fontSize = (24),
        position = Adapter.AutoPos(960, 232),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:requestOneKeyUpgrade()
        end
    })
    btnOneKeyUpgrade:setScale(Adapter.MinScale)
    self:addChild(btnOneKeyUpgrade)

    local btnMaxUpgrade = ui.newButton({
        normalImage = "c_7.png",
        text = "Tăng Tối Đa",
        fontSize = 23,
        position = Adapter.AutoPos(960, 304),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:requestMaxUpgrade()
        end
    })
    btnMaxUpgrade:setScale(Adapter.MinScale)
    self:addChild(btnMaxUpgrade)
end

function ShrineScene:createAttrImproveUI()

    local propertyBg = cc.Sprite:create("shsk_1.png")
    propertyBg:setScale(Adapter.MinScale)
    propertyBg:setPosition(Adapter.AutoPos(120, 500))
    self.mParentSprite:addChild(propertyBg)

    local leftDescLabel = ui.newLabel({
        text = TR("全体属性加成"),
        size = 23,
        color = ColorList.ccBlack,
        --outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        dimensions = cc.size(150, 60),
    })
    leftDescLabel:setPosition(cc.p(120, 168))
    propertyBg:addChild(leftDescLabel)

    self.mAttackLabel = ui.newLabel({
        text = string.format(TR("攻击:{6c0101}+%d"), 0),
        font = _FONT_DEFAULT,
        size = 21,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        dimensions = cc.size(150, 60),
    })
    self.mAttackLabel:setPosition(cc.p(110, 135))
    propertyBg:addChild(self.mAttackLabel)

    self.mHpLabel = ui.newLabel({text = string.format(TR("血量:{6c0101}+%d"), 0),
        font = _FONT_DEFAULT,
        size = 21,
        color = ColorList.ccBlack,
        --outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        dimensions = cc.size(150, 60),
    })
    self.mHpLabel:setPosition(cc.p(110, 105))
    propertyBg:addChild(self.mHpLabel)

    self.mDefLabel = ui.newLabel({
        text = string.format(TR("防御:{6c0101}+%d"), 0),
        font = _FONT_DEFAULT,
        size = 21,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        dimensions = cc.size(150, 60),
    })
    self.mDefLabel:setPosition(cc.p(110, 75))
    propertyBg:addChild(self.mDefLabel)

    self.mExtraSTALabel = ui.newLabel({
        text = string.format(TR("耐力上限:{6c0101}+%d"), 0),
        font = _FONT_DEFAULT,
        size = 21,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        dimensions = cc.size(150, 60),
    })
    self.mExtraSTALabel:setPosition(cc.p(110, 45))
    propertyBg:addChild(self.mExtraSTALabel)
end

function ShrineScene:createGoddess()

    self.mBigStone = cc.Sprite:create("shsk_14.png")
    self.mBigStone:setScale(Adapter.MinScale)
    self.mBigStone:setPosition(Adapter.AutoPos(568, 420))
    self.mParentSprite:addChild(self.mBigStone, BASE_ZORDER)

    --初始化显示图片
    for i = 1, #GoddessConfig do
        local item = GoddessConfig[i]

        local angle = math.floor((i - 1) * self.kEachSpriteAngleRange + self.kStartAngle + self.kAngleOffset) % self.kTotalAngle
        local spritePosition = self:getArcPositionFromRadian(angle / 360.0)
        local zOrder = -math.floor(math.abs((i - 1) - self.kCenterCardIndex))
        local scale = self:getScaleByAngle(angle / 360.0)

        local spriteNode = cc.Node:create()
        local origiScale = spriteNode:getScale()
        spriteNode:setScale(origiScale * scale)
        spriteNode:setTag(i - 1)   --标记当前是第几个精灵
        spriteNode:setAnchorPoint(cc.p(0, 0))
        spriteNode:setPosition(spritePosition)
        self.mParentSprite:addChild(spriteNode, zOrder + BASE_ZORDER)

        local goddessSprite = cc.Sprite:create(item.firstImg)
        goddessSprite:setTag(GODDESS_IMAGE_TAG)
        spriteNode:addChild(goddessSprite)

        local propertyBg = cc.Sprite:create("shsk_13.png")
        propertyBg:setPosition(cc.p(-100, 0))
        spriteNode:addChild(propertyBg)

        local nameLabel = ui.newLabel({
            text = item.name,
            font = _FONT_DEFAULT,
            size = 26,
            color = ColorList.ccWhite,
            needShadow = true,
            align = ui.TEXT_ALIGN_LEFT,
            --dimensions = cc.size(100, 60),
        })
        nameLabel:setPosition(cc.p(12, 85))
        propertyBg:addChild(nameLabel)

        local levelLabel = ui.newLabel({
            text = "12",
            font = _FONT_DEFAULT,
            size = 24,
            color = cc.c3b(0xef,0xfd, 0x2d),
            needShadow = true,
            align = ui.TEXT_ALIGN_LEFT,
        })
        levelLabel:setPosition(cc.p(5, -70))
        spriteNode:addChild(levelLabel)

        local addPropertyLabel = ui.newLabel({
            text = string.format(TR("每级加血量:+%d"), 30),
            font = _FONT_DEFAULT,
            size = 24,
            color = cc.c3b(0xef,0xfd, 0x2d),
            needShadow = true,
            align = ui.TEXT_ALIGN_LEFT,
        })
        addPropertyLabel:setPosition(cc.p(5, -95))
        spriteNode:addChild(addPropertyLabel)

        local shadowSprite = cc.Sprite:create("shsk_6.png")
        shadowSprite:setScale(Adapter.MinScale)
        shadowSprite:setPosition(Adapter.AutoPos(spritePosition.x, spritePosition.y - 120))
        self.mParentSprite:addChild(shadowSprite)

        --记录sprite相关数据
        local data = {
            shadow =  shadowSprite,
            spriteNode = spriteNode,
            angleValue = angle,
            originalScale = origiScale,
            ----控件列表----
            widgets = {
                LvLable = levelLabel,
                NameLabel = aNameLabel,
                PropertyLabel = addPropertyLabel,
                shadow = shadowSprite,
            }
        }
        table.insert(self.mSpriteNodeData, data)
    end
    self.mIsGoddess = true

    self:startAction()
end

-- 创建人物装备的tableview
function ShrineScene:createListView()

    local listViewBkg = cc.Sprite:create("shsk_11.png")
    listViewBkg:setPosition(Adapter.AutoPos(568, 75.5))
    listViewBkg:setScale(Adapter.MinScale)
    self.mParentSprite:addChild(listViewBkg)

    local arrowsLeftSprite = cc.Sprite:create("c_29.png")
    arrowsLeftSprite:setRotation(180)
    arrowsLeftSprite:setPosition(cc.p(50, 65))
    listViewBkg:addChild(arrowsLeftSprite)

    local arrowsRightSprite = cc.Sprite:create("c_29.png")
    arrowsRightSprite:setPosition(cc.p(1136 - 50, 65))
    listViewBkg:addChild(arrowsRightSprite)

    self.mProgressBar = require("Common.ProgressBar").new({
        bgImage = "c_61.png",
        barImage = "c_62.png",
        currValue = 100,
        maxValue= 100,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        --percentView = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    self.mProgressBar:setPosition(cc.p(568, 150))
    listViewBkg:addChild(self.mProgressBar)

    self.mLvUpProbabilityLabel = ui.newLabel({
        text = string.format(TR("直接升级概率:%d%%"), 0),
        font = _FONT_DEFAULT,
        size = 22,
        color = ColorList.ccWhite,
        needShadow = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    self.mLvUpProbabilityLabel:setPosition(cc.p(568, 123))
    listViewBkg:addChild(self.mLvUpProbabilityLabel)

    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(1000, 100))
    self.mListView:setPosition(cc.p(74, 15))
    listViewBkg:addChild(self.mListView)
    self.mListView:setItemsMargin(2.5)
    self:refreshListView()
end

function ShrineScene:refreshListView()
    print("refreshListView Beg")
    if not self.mListView then
        return
    end

    self.mListView:removeAllChildren()
    for i = 1, #self.mDiplomaList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(130, 100))

        local item = self.mDiplomaList[i]
        local itemModel = GoodsModel.items[item.GoodsModelId]
        -- 创建卡牌
        local cardNode = CardNode.new({
            isBigCard = false,
            isTouchEnabled = true,
            onClickCallback = function(cardNode, data)
                self:requestGloryLvUp(item)
            end})
        local items = cardNode:setCardData({
            resourceTypeSub = itemModel.typeID,
            modelId = item.GoodsModelId,
            num = item.Num,
            cardShowAttrs = {
                CardShowAttr.eBorder,
                CardShowAttr.eNum,
            }
        })
        cardNode:setPosition(cc.p(70, 50))
        items[CardShowAttr.eNum].sprite:setPosition(cc.p(58, 69))
        lvItem:addChild(cardNode)

        local addPropertyLabel = ui.newLabel({
            text = string.format(TR("荣誉+%d"), itemModel.outputNum),
            font = _FONT_DEFAULT,
            size = 20,
            color = ColorList.ccWhite,
            needShadow = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        addPropertyLabel:setPosition(cc.p(68, 8))
        lvItem:addChild(addPropertyLabel)

        self.mListView:pushBackCustomItem(lvItem)
    end
end

function ShrineScene:scheduleUpdate()

    local update = function(delta)
        local hasHandled = false
        if not self.mIsGoddess then return end
        for i = 1, #self.mSpriteNodeData do
            if (self.mSpriteNodeData[i].spriteNode:getLocalZOrder() == BASE_ZORDER) then
                hasHandled = true
                if (self.mSpriteNodeData[i].angleValue ~= 1695) then
                    local diffx = 1695 - self.mSpriteNodeData[i].angleValue
                    if (math.abs(diffx) == 1) then
                        self:updateSpritePosition(diffx)
                    else
                        self:updateSpritePosition(diffx / 2)
                    end
                else
                    self:unscheduleUpdate()
                    self:startAction()
                end
                break
            end
        end
        if (hasHandled == false) then
            self:updateSpritePosition(1)
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(update, 0, false)
end

function ShrineScene:unscheduleUpdate()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

-- 灵石上下移动的动作
function ShrineScene:startAction()
    if self.mStarAction  then
        return
    end
    self.mStarAction = true
    for i = 1, #self.mSpriteNodeData do
        local stone = self.mSpriteNodeData[i].spriteNode
        local shadowSprite = self.mSpriteNodeData[i].shadow
        if stone then
            local action = {}
            if stone:getTag() == self.mSelectedTag then
                local x, y = stone:getPosition()
                action = {
                    cc.MoveTo:create(0.5, cc.p(x, y + 20)),
                    cc.MoveTo:create(0.5, cc.p(x, y)),
                }
            else
                local x, y = stone:getPosition()
                action = {
                    cc.MoveTo:create(0.7, cc.p(x, y + 10)),
                    cc.MoveTo:create(0.7, cc.p(x, y)),
                }
            end
            stone:runAction(cc.RepeatForever:create(cc.Sequence:create(action)))
        end
        if shadowSprite then
            local action = {}
            if stone:getTag() == self.mSelectedTag then
                action = {
                    cc.ScaleTo:create(0.5, 0.7),
                    cc.ScaleTo:create(0.5, 1.0),
                }
            else
                action = {
                    cc.ScaleTo:create(0.7, 0.7),
                    cc.ScaleTo:create(0.7, 1.0),
                }
            end
            shadowSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(action)))
        end
    end
end

function ShrineScene:stopAction()
    if self.mStarAction then
        self.mStarAction = false
        for i = 1, #self.mSpriteNodeData do
            local stone = self.mSpriteNodeData[i].spriteNode
            local shadow = self.mSpriteNodeData[i].shadow
            stone:stopAllActions()
            shadow:stopAllActions()
        end
    end
end

function ShrineScene:getArcPositionFromRadian(angle)
    local positionX = self.kCenterPoint.x + self.kMajorAxisa * math.cos(angle)
    local positionY = self.kCenterPoint.y + self.kMinorAxisb * math.sin(angle)
    return Adapter.AutoPos(positionX, positionY)
end

--由度数得到scale
function ShrineScene:getScaleByAngle(angle)
    local scale = -(math.sin(angle))

    if scale > 0.9 then
        return scale * Adapter.MinScale
    end
    return 0.9 * Adapter.MinScale
end

--根据度数得到zorder
function ShrineScene:getZorderByAngle(angle)
    local angleDiff = 0
    if (angle <= self.kStartAngle) then
        angleDiff = (self.kTotalAngle - 1695.0) + angle
    else
        angleDiff = math.abs(1695 - math.floor(angle))
    end
    angleDiff = angleDiff + math.floor(self.kEachSpriteAngleRange / 2)
    local zOrder = -math.abs(math.floor((angleDiff / self.kEachSpriteAngleRange)))

    return zOrder
end

---根据移动的距离更新精灵位置
function ShrineScene:updateSpritePosition(angle)
    for i = 1, #GoddessConfig do
        self.mSpriteNodeData[i].angleValue = self.mSpriteNodeData[i].angleValue + angle
        self.mSpriteNodeData[i].angleValue = math.floor(self.mSpriteNodeData[i].angleValue + self.kTotalAngle) % self.kTotalAngle
        local zOrder = self:getZorderByAngle(self.mSpriteNodeData[i].angleValue)
        local scale = self:getScaleByAngle((self.mSpriteNodeData[i].angleValue) / 360.0)

        ---更新灵石位置和显示层级
        local spritePosition = self:getArcPositionFromRadian((self.mSpriteNodeData[i].angleValue) / 360.0)
        self.mSpriteNodeData[i].spriteNode:setPosition(spritePosition)
        self.mSpriteNodeData[i].spriteNode:setScale(self.mSpriteNodeData[i].originalScale * scale)
        self.mParentSprite:reorderChild(self.mSpriteNodeData[i].spriteNode, zOrder + BASE_ZORDER)

        --- 设置阴影位置和显示层级
        self.mSpriteNodeData[i].shadow:setPosition(cc.p(spritePosition.x, spritePosition.y - 120))
        self.mParentSprite:reorderChild(self.mSpriteNodeData[i].shadow, zOrder + BASE_ZORDER)
        local godnessBkg = self.mSpriteNodeData[i].spriteNode:getChildByTag(GODDESS_BKG)
        if godnessBkg then
            godnessBkg:setVisible(false)
        end

        if (zOrder == 0) then
            self.mSelectIndex = i
            self.mSelectedTag = self.mSpriteNodeData[i].spriteNode:getTag()
            if not godnessBkg then
                local godnessBkg = ui.newEffect({
                    effectName = "effect_sihunshenkangaung",
                    animation = GoddessConfig[self.mSelectedTag + 1].secondImg,
                    loop = true
                })
                godnessBkg:setTag(GODDESS_BKG)
                self.mSpriteNodeData[i].spriteNode:addChild(godnessBkg, -16)
            else
                godnessBkg:setVisible(true)
            end
        end
    end
    if table.maxn(self.mGloryDataList) > 0 then
        local gloryData = self.mGloryDataList[self.mSelectedTag + 1]
        self.mCurrentTypeId = gloryData.TypeId
        self:udpateAttrItems(gloryData)
    end

end

--- 获取对应等级的属性加成
function ShrineScene:getPropertyInfo(typeId)
    require("Config.GloryTypeModel")
    local FlowViewConfig = {
        [1] = {property = TR("每级血量+%d")},
        [2] = {property = TR("每级攻击+%d")},
        [3] = {property = TR("每级防御+%d")},
    }
    local value =  GloryTypeModel.items[typeId].addValue
    return string.format(FlowViewConfig[typeId].property, value)
end

--- 根据当前总经验和当前等级，计算出下一级升级需要的经验和当前等级下剩余的经验
function ShrineScene:calcUpdateLvExp(item)
    require("Config.GloryLvRelation")
    local item1 = GloryLvRelation.items[item.Lv]
    if not  item1  then return 0,0 end
    local exp = item1.EXPTotal

    local item2 =  GloryLvRelation.items[item.Lv + 1]
    if not  item2  then return 0,0 end
    local nextLvExp = item2.EXPTotal

    local surplusExp = item.EXP - exp
    if surplusExp < 0 then surplusExp = 0 end
    return surplusExp, nextLvExp - exp
end


function ShrineScene:refershPropsData()
    local diplomaList = NetworkResData:getPropsByResourceTypeSub(ResourcetypeSub.eDiploma)
    if diplomaList then
        table.sort(diplomaList, function(a, b)
            return GoodsModel.items[a.GoodsModelId].quality < GoodsModel.items[b.GoodsModelId].quality
        end)
    else
        diplomaList = NULL
    end

    self.mDiplomaList = diplomaList
end

--- 更新经验进度条和直接升级的概率, 由用户滚动中间项目触发
function ShrineScene:udpateAttrItems(attrItem)
    local surplusExp, needExp = self:calcUpdateLvExp(attrItem)
    if self.mLvUpProbabilityLabel then
        self.mLvUpProbabilityLabel:setString(string.format(TR("直接升级概率:%d%%"), attrItem.CritOdds / 100))
    end
    if self.mProgressBar then
        self.mProgressBar:setMaxValue(needExp)
        self.mProgressBar:setCurrValue(surplusExp)
    end
end

--- 更新当前各个额外加成的属性值
function ShrineScene:updateLayer()
    require("Config.GloryTypeModel")
    self.mAttackLabel:setString(string.format(TR("攻击:{6c0101}+%d"), self.mExtraAttrInfo[2].AddAttrNum))
    self.mHpLabel:setString(string.format(TR("血量: {6c0101}+%d"), self.mExtraAttrInfo[1].AddAttrNum))
    self.mDefLabel:setString(string.format(TR("防御:{6c0101}+%d"), self.mExtraAttrInfo[3].AddAttrNum))
    self.mExtraSTALabel:setString(string.format(TR("耐力上限:{6c0101}+%d"), self.mExtraAddSTA))

    for i = 1, #self.mSpriteNodeData do
        local gloryData = self.mGloryDataList[i]
        local gloryModel = GloryTypeModel.items[gloryData.TypeId]
        local controls = self.mSpriteNodeData[i].widgets

        controls.LvLable:setString(string.format("%d", gloryData.Lv))
        --controls.NameLabel:setString(gloryModel.name)
        controls.PropertyLabel:setString(self:getPropertyInfo(gloryData.TypeId))
    end

    --- 刷新道具列表数据
    self:refershPropsData()
    if self.mListView then
        self.mListView:removeAllChildren()
    end

    if #self.mDiplomaList == 0 then
        if not self.mBtnGetReward then
            self.mBtnGetReward = ui.newButton({
                normalImage = "c_7.png",
                text = TR("商城"),
                fontSize = (24),
                position = Adapter.AutoPos(420, 50),
                color = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                clickAction = function()
                    game.replaceScene(require("Store.StoreScene").new(), "CCtransitionCrossFade", 0.15)
                end
            })
            self.mBtnGetReward:setScale(Adapter.MinScale)
            self.mParentSprite:addChild(self.mBtnGetReward, 200)
        else
            self.mBtnGetReward:setVisible(true)
        end

        if not self.mBtnArena then
            self.mBtnArena = ui.newButton({
                normalImage = "c_7.png",
                text = TR("去决斗"),
                fontSize = (24),
                position = Adapter.AutoPos(1136 - 420, 50),
                color = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                clickAction = function()
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeArena)
                    if not isOpen then
                        ui.showFlashView({parent = self, text = retInfo.openMessage,})
                        return
                    end

                    game.replaceScene(require("Challenge.ArenaPVP.ArenaHomeScene").new(), "CCtransitionCrossFade", 0)
                end
            })
            self.mBtnArena:setScale(Adapter.MinScale)
            self.mParentSprite:addChild(self.mBtnArena, 200)
        else
            self.mBtnArena:setVisible(true)
        end
    else
        if self.mBtnGetReward then self.mBtnGetReward:setVisible(false) end
        if self.mBtnArena then self.mBtnArena:setVisible(false) end
        self:refreshListView()
    end
end

--- 升级属性后的UI刷新
function ShrineScene:updateGloryData(value)
    --- 更新列表属性
    for _, v in pairs(self.mGloryDataList) do
        if v.TypeId == value.TypeId then
            v.CritOdds = value.CritOdds
            v.Lv = value.Lv
            v.EXP = value.EXP
        end
    end

    --- 更新属性增幅数据"
    for _, v in pairs(value.AddAttrInfo) do
        if v.AddAttrEnumId == Fightattr.eAPADD then       -- 攻击
            self.mExtraAttrInfo[2].AddAttrNum = v.AddAttrNum
        elseif v.AddAttrEnumId == Fightattr.eHPADD then   -- 血量
            self.mExtraAttrInfo[1].AddAttrNum = v.AddAttrNum
        elseif v.AddAttrEnumId == Fightattr.eDEFADD then   -- 防御
            self.mExtraAttrInfo[3].AddAttrNum = v.AddAttrNum
        end
    end

    self.mCurFAP = NetworkResData:getPlayerInfo().FAP
    --- 耐力提升
    self.mExtraAddSTA = value.ExtraSTA
    --- 刷新经验条数据
    self:udpateAttrItems(value)
    --- 刷新界面
    self:updateLayer()
end


function ShrineScene:showAttrChangeEffect(value)
    local tempAttr = {}
    --- 更新属性增幅数据"
    local addCount = 0
    for _, v in pairs(value.AddAttrInfo) do
        if v.AddAttrEnumId == Fightattr.eAPADD then       -- 攻击
            addCount = v.AddAttrNum - self.mExtraAttrInfo[2].AddAttrNum
            table.insert(tempAttr,string.format(TR("攻击+%d"), addCount))
        elseif v.AddAttrEnumId == Fightattr.eHPADD then   -- 血量
            addCount = v.AddAttrNum - self.mExtraAttrInfo[1].AddAttrNum
            table.insert(tempAttr,string.format(TR("血量+%d"), addCount))
        elseif v.AddAttrEnumId == Fightattr.eDEFADD then   -- 防御
            addCount = v.AddAttrNum - self.mExtraAttrInfo[3].AddAttrNum
            table.insert(tempAttr,string.format(TR("防御+%d"), addCount))
        end
    end

    local curFAP = NetworkResData:getPlayerInfo().FAP
    if curFAP - self.mCurFAP > 0 then
        table.insert(tempAttr,string.format(TR("战力+%d"), curFAP - self.mCurFAP))
    end

    for k,v in ipairs(tempAttr) do
        ui.showFlashView({
            parent = self,
            image = "",
            scale = 1,
            text = v,
            textColor = ColorList.ccGreen,
            textSize = 28,
            fontName = _FONT_PANGWA,
            beginPos = cc.p(self.mBackLayer:getContentSize().width * 0.5, self.mBackLayer:getContentSize().height * 0.6),
            delayTime = (k - 1) * 0.8,
            duration = 1.5,
            outlineColor = ColorList.ccOutline,
        })
    end
end

----------------------------------------------------
----网络请求和响应
----------------------------------------------------
function ShrineScene:requestSync()
    self:newRequest({
        module= "Glory",
        method= "GetGloryData",
        callback= self.handleSync,
        context= self,
    })
end


function ShrineScene:handleSync(ok, content)
    if not ok then return end

    self.mGloryDataList = content.GloryInfo
    self.mExtraAttrInfo = content.AddAttrInfo
    self.mExtraAddSTA = content.ExtraSTA

    for _, v in pairs(self.mGloryDataList) do
        if  v.TypeId == self.mCurrentTypeId then
            self:udpateAttrItems(v)
            break
        end
    end

    self:updateLayer()
end


function ShrineScene:requestGloryLvUp(item)
    --[[@参数顺序说明：
        Int32:荣誉神殿类型Id
        Int32:奖状道具模型ID
        Guid:道具实体Id
     ]]
    self:newRequest({
        module= "Glory",
        method= "GloryLvUp",
        data= {self.mCurrentTypeId, item.GoodsModelId, item.Id},
        callback= self.handleGloryLvUp,
        context= self,
    })
end


function ShrineScene:handleGloryLvUp(ok, content)
    if not ok then return end

    self:showAttrChangeEffect(content)

    local tempSTA = content.ExtraSTA - self.mExtraAddSTA  --是否耐力提升(黄涛)
    self:updateGloryData(content)


    local parentNode = self.mSpriteNodeData[self.mSelectIndex].spriteNode
    local effect = ui.newEffect({
        parent =  parentNode,
        effectName = "effect_sihunshenkan",
        animation = "guang",
        position = cc.p(0, 0),
        loop = false,    -- 是否循环显示
        endRelease = true,
        scale = 1.2,
        startListener = function()
            playEffect("sound_sihunshenkan.mp3")
        end,
    })
    effect:setLocalZOrder(-1)

    local effect = ui.newEffect({
        parent =  parentNode,
        effectName = "effect_sihunshenkan",
        animation = "shangsheng",
        position = cc.p(-30, 5),
        loop = false,    -- 是否循环显示
        endRelease = true,
        completeListener = tempSTA > 0 and function()
            ui.showFlashView({
                parent = self,
                image = "",
                scale = 1,
                text = TR("耐力上限+%d",tempSTA),
                textColor = ColorList.ccGreen,
                textSize = 28,
                fontName = _FONT_PANGWA,
                beginPos = cc.p(self.mBackLayer:getContentSize().width * 0.5, self.mBackLayer:getContentSize().height * 0.6),
                delayTime = 0,
                duration = 1.5,
                outlineColor = ColorList.ccOutline,
            })

            ui.newEffect({
                parent =  self.mBigStone,
                effectName = "effect_sihunshenkan",
                animation = "shanguang",
                position = cc.p(self.mBigStone:getContentSize().width * 0.5, self.mBigStone:getContentSize().height * 0.5),
                loop = false,    -- 是否循环显示
                endRelease = true,
                startListener = function()
                    playEffect("sound_sihunshenkan.mp3")
                end,
            })

            local effect = ui.newEffect({
                parent =  self.mBigStone,
                effectName = "effect_sihunshenkan",
                animation = "guang",
                scale = 1.2,
                position = cc.p(self.mBigStone:getContentSize().width * 0.5, self.mBigStone:getContentSize().height * 0.5),
                loop = false,    -- 是否循环显示
                endRelease = true,
            })
            effect:setLocalZOrder(-1)
        end
    })

end


function ShrineScene:requestOneKeyUpgrade()
    self:newRequest({
        module= "Glory",
        method= "GloryLvUpForOneKey",
        data= {self.mCurrentTypeId},
        callback= self.handleOneKeyUpgrade,
        context= self,
    })
end

function ShrineScene:requestMaxUpgrade()
    self:newRequest({
        module= "Glory",
        method= "GloryLvUpForMax",
        data= {self.mCurrentTypeId},
        callback= self.handleOneKeyUpgrade,
        context= self,
    })
end


function ShrineScene:handleOneKeyUpgrade(ok, content)
    if not ok then return end

    self:showAttrChangeEffect(content)
    local tempSTA = content.ExtraSTA - self.mExtraAddSTA  --是否耐力提升(黄涛)
    self:updateGloryData(content)

    local parentNode = self.mSpriteNodeData[self.mSelectIndex].spriteNode
    local effect = ui.newEffect({
        parent =  parentNode,
        effectName = "effect_sihunshenkan",
        animation = "guang",
        position = cc.p(0, 0),
        loop = false,    -- 是否循环显示
        endRelease = true,
        scale = 1.2,
        startListener = function()
            playEffect("sound_sihunshenkan.mp3")
        end,
    })
    effect:setLocalZOrder(-1)

    local effect = ui.newEffect({
        parent =  parentNode,
        effectName = "effect_sihunshenkan",
        animation = "shangsheng",
        position = cc.p(-30, 5),
        loop = false,    -- 是否循环显示
        endRelease = true,
        completeListener = tempSTA > 0 and function()
            ui.showFlashView({
                parent = self,
                image = "",
                scale = 1,
                text = string.format(TR("耐力上限+%d"), tempSTA),
                textColor = ColorList.ccGreen,
                textSize = 28,
                fontName = _FONT_PANGWA,
                beginPos = cc.p(self.mBackLayer:getContentSize().width * 0.5, self.mBackLayer:getContentSize().height * 0.6),
                delayTime = 0,
                duration = 1.5,
                outlineColor = ColorList.ccOutline,
            })

            ui.newEffect({
                parent =  self.mBigStone,
                effectName = "effect_sihunshenkan",
                animation = "shanguang",
                position = cc.p(self.mBigStone:getContentSize().width * 0.5, self.mBigStone:getContentSize().height * 0.5),
                loop = false,    -- 是否循环显示
                startListener = function()
                    playEffect("sound_sihunshenkan.mp3")
                end,
                endRelease = true,
            })

            local effect = ui.newEffect({
                parent =  self.mBigStone,
                effectName = "effect_sihunshenkan",
                animation = "guang",
                scale = 1.2,
                position = cc.p(self.mBigStone:getContentSize().width * 0.5, self.mBigStone:getContentSize().height * 0.5),
                loop = false,    -- 是否循环显示
                endRelease = true,
            })
            effect:setLocalZOrder(-1)
        end
    })
end


function ShrineScene:newRequest(config)
    LoadingWait:begin(self)
    HttpRequest(config.module, config.method, config.data, function(retVal)
        LoadingWait:ends()

        dump(retVal)
        dump(retVal.Value)

        local args = {}
        if config.context then table.insert(args, config.context) end

        if retVal then
            if retVal.Status == 0 then
                table.insert(args, true)
                table.insert(args, retVal.Value)
            else
                table.insert(args, false)
                table.insert(args, retVal.Status)
            end

            config.callback(unpack(args))
        else
            print("[error] no response")
        end
    end)
end



-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function ShrineScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer, 255)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 220 then -- 箭头指向第一个冥魄图标
            createGuideLayer(eventId)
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
function ShrineScene:getGuideCrystalRect(eventId)
    if eventId == 220 then -- 箭头指向第一个冥魄图标
--        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeShrine])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function ShrineScene:getClickRect(eventId)
    if eventId == 220 then -- 箭头指向第一个冥魄图标
--        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeShrine])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function ShrineScene:nextStep(eventId, guideId)
    if eventId == 220 then-- 箭头指向第一个冥魄图标
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return ShrineScene
