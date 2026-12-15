--[[
    文件名：MoveSoulLayer.lua
    描述: 移魂
    创建人：yuechunlin
    创建时间：2017.03.31
-- ]]

require("Config.HeroChangeTranslateRelation")
require("Config.HeroChangeRelation")
require("Config.TreasureChangeRelation")
require("Config.RebornLvModel")

local function maxNumericKey(t, fallback)
    if type(t) ~= "table" then return fallback end
    local maxK = nil
    for k in pairs(t) do
        if type(k) == "number" and (maxK == nil or k > maxK) then
            maxK = k
        end
    end
    return maxK ~= nil and maxK or fallback
end

local PickIdx = {
    eLeft  = 1,
    eRight = 2,
}

-- 新加了宝物移魂
local PageIdx = {
    eHero     = Resourcetype.eHero,
    eTreasure = Resourcetype.eTreasure,
}

-- 学员信息展示的节点封装
local GoodsView = class("GoodsView", function ( ... )
    return ccui.Widget:create()
end) 

function GoodsView:ctor( resourceType, goodsInfo, tips )
    self.mResourceType = resourceType

    if tips then
        -- 移魂前, 移魂后
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = "ghfb_3.png",
            labelStr    = tips,
            fontSize    = 24,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            alignType   = ui.TEXT_ALIGN_CENTER,
        })
        tempSprite:setPosition(cc.p(0, -50))
        self:addChild(tempSprite)
    end

    -- 宠物名字背景框
    self.mInfoBgSprite = ui.newSprite("c_11.png")
    self.mInfoBgSprite:setPosition(cc.p(0, 350))
    self:addChild(self.mInfoBgSprite)

    -- 人物的基本信息
    self.mGoodsInfoLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 28,
    })
    self.mGoodsInfoLabel:setPosition(cc.p(0, 350))
    self:addChild(self.mGoodsInfoLabel, 5)

    -- 资质
    self.mQualityLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccGold,
    })
    self.mQualityLabel:setPosition(cc.p(100, 280))
    self:addChild(self.mQualityLabel, 5)

    -- 星级
    self.mStarSprites = {}

    self:setView(goodsInfo)
end

function GoodsView:setClickAction( clickAction ) self.mClickAction = clickAction end
function GoodsView:getGoodsInfo( ... ) return self.mGoodsInfo end
function GoodsView:getGoodsModelInfo( ... ) return self.mModelInfo end

function GoodsView:setView( goodsInfo )
    self.mGoodsInfo = goodsInfo

    if self.mResourceType == Resourcetype.eHero then
        self:setHero()
    elseif self.mResourceType == Resourcetype.eTreasure then
        self:setTreasure()
    end
end

function GoodsView:setHero( )
    self.mModelInfo = HeroModel.items[self.mGoodsInfo.HeroModelId]
    self.mIsHadGoods = self.mGoodsInfo.Id and IdIsValid(self.mGoodsInfo.Id)

    if self.mIsHadGoods then
        local tempStr = string.format("%s%d   %s%s%s  +%d", "#FFFFFF", self.mGoodsInfo.Lv
            , GetColorByQuality(self.mModelInfo.quality, 2, true)
            , self.mModelInfo.name
            , ColorList.oranger
            , self.mGoodsInfo.Step)

        self.mGoodsInfoLabel:setString(tempStr)

        tempStr = string.format(TR("资质:%d"), self.mModelInfo.quality)
        self.mQualityLabel:setString(tempStr)

        self.mInfoBgSprite:setVisible(true)
        self:setStarLv(self.mModelInfo)
        self:setHeroRace(self.mModelInfo)
    else
        self.mInfoBgSprite:setVisible(false)
        self.mGoodsInfoLabel:setString("")
        self.mQualityLabel:setString("")

        self:setStarLv()
        self:setHeroRace()
    end

    if not tolua.isnull(self.mSkeleton) then
        self.mSkeleton:removeFromParent()
    end

    self.mSkeleton = figure.createFigure({
        heroModelID = self.mGoodsInfo.HeroModelId,
        parent      = self,
        static      = not self.mIsHadGoods,
        position    = cc.p(0, 20),
        scale       = 0.7,
        buttonAction = function ( ... )
            local _ = self.mClickAction and self.mClickAction(self)
        end
    })
    local _ = not self.mIsHadGoods and self:setSkeletonBlack()
end

function GoodsView:setTreasure( )
    self.mModelInfo = TreasureModel.items[self.mGoodsInfo.TreasureModelId]
    self.mIsHadGoods = self.mGoodsInfo.Id and IdIsValid(self.mGoodsInfo.Id)

    if self.mIsHadGoods then
        local tempStr = string.format("%s%d   %s%s%s  +%d", "#FFFFFF", self.mGoodsInfo.Lv
            , GetColorByQuality(self.mModelInfo.quality, 2)
            , self.mModelInfo.name
            , ColorList.oranger
            , self.mGoodsInfo.Step)

        self.mGoodsInfoLabel:setString(tempStr)

        tempStr = string.format(TR("资质:%d"), self.mModelInfo.quality)
        self.mQualityLabel:setString(tempStr)

        self.mInfoBgSprite:setVisible(true)
    else
        self.mInfoBgSprite:setVisible(false)
        self.mGoodsInfoLabel:setString("")
        self.mQualityLabel:setString("")
    end

    if not tolua.isnull(self.mSkeleton) then
        self.mSkeleton:removeFromParent()
    end

    self.mSkeleton = ui.newSprite(self.mModelInfo.pic .. ".png")
    self.mSkeleton:setAnchorPoint(cc.p(0.5, 0))
    self.mSkeleton:setPosition(cc.p(0, -50))
    self:addChild(self.mSkeleton)

    local tempBtn = ui.newButton({
        normalImage = self.mModelInfo.pic .. ".png",
        clickAction = function ( ... )
            local _ = self.mClickAction and self.mClickAction(self)
        end
    })
    tempBtn:setOpacity(0)
    tempBtn:setAnchorPoint(cc.p(0.5, 0))
    tempBtn:setPosition(cc.p(0, -50))
    self:addChild(tempBtn)

    local _ = not self.mIsHadGoods and self:setSkeletonBlack()
end

function GoodsView:setStarLv( modelInfo )
    for i, v in ipairs(self.mStarSprites) do
        v:setVisible(false)
    end

    if not modelInfo or not next(modelInfo) then
        return
    end

    -- 星级
    local starSize = ui.getImageSize("c_30.png")
    local starLv = getStarLvByQuality(modelInfo.quality)
    for i = #self.mStarSprites + 1, starLv do
        local tempSprite = ui.newSprite("c_30.png")
        tempSprite:setVisible(false)
        self:addChild(tempSprite, 5)
        table.insert(self.mStarSprites, tempSprite)
    end

    local centerPoint = cc.p(0, 10)
    local center = (starLv + 1) / 2
    for i = 1, starLv do
        local tempStar = self.mStarSprites[i]
        local tempPoint = cc.p(centerPoint.x + (i - center) * starSize.width * 1, centerPoint.y)
        tempStar:setPosition(tempPoint)
        tempStar:setScale(0)
        tempStar:setVisible(true)
        tempStar:runAction(cc.Sequence:create(cc.DelayTime:create(i * 0.1), cc.ScaleTo:create(0.1, 1)))
    end
end

function GoodsView:setHeroRace( modelInfo )
    if not modelInfo or not next(modelInfo) then
        if not tolua.isnull(self.mHeroRaceBg) then
            self.mHeroRaceBg:setVisible(false)
        end
        return
    end

    local RaceInfo = {
        [0] = {
            [0] = { -- 中立
                raceName = TR("中"),
                color    = cc.c3b(0xFF, 0x2F, 0x25),
                image    = "c_239.png",
            },
            [255] = { -- 主角
                image    = "c_225.png"
            }
        },
        [1] = { -- 犬
            raceName = TR("犬"),
            color    = cc.c3b(0xFF, 0x2F, 0x25),
            image    = "c_239.png",
        },
        [2] = { -- 杀
            raceName = TR("杀"),
            color    = cc.c3b(0xB3, 0xFF, 0x99),
            image    = "c_241.png",
        },
        [3] = { -- 奈
            raceName = TR("奈"),
            color    = cc.c3b(0xF9, 0x9E, 0xFF),
            image    = "c_240.png",
        }
    }

    local tempRaceInfo = RaceInfo[modelInfo.raceID] or RaceInfo[0][0]
    if modelInfo.raceID == 0 and tempRaceInfo then
        tempRaceInfo = tempRaceInfo[modelInfo.specialType] or RaceInfo[0][0]
    end

    local raceBgStr = tempRaceInfo.image
    if isSuperHero(modelInfo.quality) then
        raceBgStr = "c_237.png"
    elseif isFierceHero(modelInfo.quality) then
        raceBgStr = "c_238.png"
    end

    -- 阵营名字背景
    if tolua.isnull(self.mHeroRaceBg) then
        self.mHeroRaceBg = ui.newSprite(raceBgStr)
        self.mHeroRaceBg:setPosition(cc.p(-120, 220))
        self:addChild(self.mHeroRaceBg, 5)
    else
        self.mHeroRaceBg:setTexture(raceBgStr)
        self.mHeroRaceBg:setVisible(true)
    end
    
    -- 阵营名字
    if tolua.isnull(self.mHeroRaceLabel) then
        self.mHeroRaceLabel = ui.newLabel({
            text        = tempRaceInfo.raceName,
            font        = _FONT_PANGWA,
            needOutLine = true,
            color       = tempRaceInfo.color,
        })
        self.mHeroRaceBg:addChild(self.mHeroRaceLabel)
    else
        if tempRaceInfo.raceName then
            self.mHeroRaceLabel:setString(tempRaceInfo.raceName)
        else
            self.mHeroRaceLabel:setString("")
        end
    end
    local raceBgSize = self.mHeroRaceBg:getContentSize()
    self.mHeroRaceLabel:setPosition(cc.p(raceBgSize.width * 0.5, raceBgSize.height * 0.72 - 8))
end

function GoodsView:setClickEffect( isShow )
    if isShow then
        if tolua.isnull(self.mClickEffect) then
            self.mClickEffect = ui.newButton({
                normalImage = "c_58.png",
                position    = cc.p(0, 150),
                scale       = 1.5,
                clickAction = function()
                    local _ = self.mClickAction and self.mClickAction(self)
                end,
            })
            self.mClickEffect:setOpacity(180)
            self:addChild(self.mClickEffect, 8)
        
            -- 执行动画
            local array = {
                cc.Spawn:create({cc.ScaleTo:create(1, 1.8), cc.FadeIn:create(1)}),
                cc.Spawn:create({cc.ScaleTo:create(1, 1.4), cc.FadeTo:create(1, 160)}),
            }
            self.mClickEffect:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
        end
    else
        if not tolua.isnull(self.mClickEffect) then
            self.mClickEffect:removeFromParent()
        end
    end
end

function GoodsView:setSkeletonBlack( ... )
    -- 学员是骨骼动画，宝物是图片，需要分别处理shader
    local GlProgramName = (self.mResourceType == Resourcetype.eHero and "Mqkk_Black_MVP" or "Mqkk_Black_NOMVP")
    local ModifyStr = (self.mResourceType == Resourcetype.eHero and "CC_MVPMatrix" or "CC_PMatrix")

    local function createOrGetShader( )
        local glProCache = cc.GLProgramCache:getInstance()

        if not glProCache:getGLProgram(GlProgramName) then
            local vertStr = string.format("attribute vec4 a_position;\
                attribute vec2 a_texCoord;\
                attribute vec4 a_color;\
                \n#ifdef GL_ES\n\
                varying lowp vec4 v_fragmentColor;\
                varying mediump vec2 v_texCoord;\
                \n#else\n\
                varying vec4 v_fragmentColor;\
                varying vec2 v_texCoord;\
                \n#endif\n\
                void main()\
                {\
                    gl_Position = %s * a_position;\
                    v_fragmentColor = a_color;\
                    v_texCoord = a_texCoord;\
                }", ModifyStr)

            local fragStr = "\n#ifdef GL_ES\n\
                precision lowp float;\
                \n#endif\n\
                varying vec4 v_fragmentColor;\
                varying vec2 v_texCoord;\
                void main()\
                {\
                    vec4 v_orColor = v_fragmentColor * texture2D(CC_Texture0, v_texCoord);\n\
                    gl_FragColor = vec4(0, 0, 0, v_orColor.a);\n\
                }"

            local glProgram = cc.GLProgram:createWithByteArrays(vertStr, fragStr)
            glProgram:link()
            glProgram:updateUniforms()
            glProCache:addGLProgram(glProgram,GlProgramName)
            return glProgram
        end
        return glProCache:getGLProgram(GlProgramName)
    end
    local ok = pcall(function()
        local prog = createOrGetShader()
        if prog and self.mSkeleton and self.mSkeleton.setGLProgram then
            self.mSkeleton:setGLProgram(prog)
        end
    end)
    if not ok and self.mSkeleton and self.mSkeleton.setColor then
        self.mSkeleton:setColor(cc.c3b(45, 45, 45))
    end
end

-- 移魂成功后的展示
local MoveSoulSuccessLayer = class("MoveSoulSuccessLayer", function ( ... )
    return require("Common.ModalColorLayer").new({
        bgImage = "zdjs_5.png",
    })
end)

function MoveSoulSuccessLayer:ctor( resourceType, goodsInfo )
    ui.newEffect({
        parent      = self.mBgSprite,
        effectName  = "effect_ui_zhandoushengli",
        animation   = "xunzhuan",
        position    = cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.5),
        loop        = true,
        endRelease  = false
    })

    local tempSprite = ui.newSprite("yh_2.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.75))
    tempSprite:setScale(2)
    self.mBgSprite:addChild(tempSprite)

    tempSprite:runAction(cc.ScaleTo:create(0.15, 1))

    if resourceType == Resourcetype.eHero then
        figure.createFigure({
            heroModelID = goodsInfo.HeroModelId,
            parent      = self.mBgSprite,
            position    = cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.3),
            scale       = 0.8,
        })
    elseif resourceType == Resourcetype.eTreasure then
        local picStr = TreasureModel.items[goodsInfo.TreasureModelId].pic .. ".png"
        local tempTreasureSprite = ui.newSprite(picStr)
        tempTreasureSprite:setAnchorPoint(cc.p(0.5, 0))
        tempTreasureSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.3))
        self.mBgSprite:addChild(tempTreasureSprite)
    end
end

local MoveSoulLayer = class("MoveSoulLayer", function ( ... )
	-- 创建背景
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        needDealMargin  = true,
        title 			= TR("移魂"),
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            layer:removeFromParent()
        end
    })
    return layer
end)

function MoveSoulLayer:ctor( ... )
    -- 保存移魂的显示节点
    self.mGoodsView = {}

    -- 当前选中的标记页
    self.mSelectedIdx = 0

    -- 标签页切换处理
    local function cellForPage( parent, tag )
        if tag == self.mSelectedIdx then
            return
        end
        self.mSelectedIdx = tag

        self:setBtn()
        self:createGoodsView()
        self:setGoodsViewEvent()
        local _ = self.mCostLabel and self.mCostLabel:setString("")
    end

    -- 背景图 (thêm TRƯỚC tab và nút để không che mất touch!)
    local tempSprite = ui.newScale9Sprite("c_50.jpg")
    tempSprite:setPreferredSize(cc.size(1100, 510))
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.42))
    self.mBgSprite:addChild(tempSprite, 0)

    -- 标签页
    local tempItem = {
        {tag = PageIdx.eHero,     text = "Tướng"},
        {tag = PageIdx.eTreasure, text = TR("宝物")},
    }
    local tempTabView = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = cc.size(0, 0),
        tabMargin           = 0,
        tabAlign            = 4,
        default             = PageIdx.eHero,
        tabList             = tempItem,
        cellHandler         = cellForPage,
    })
    tempTabView:setPosition(cc.p(30, self.mBgSize.height * 0.81))
    self.mBgSprite:addChild(tempTabView, 10)

    -- 规则按钮
    local tempRuleBtn = ui.newButton({
        normalImage = "zh_4.png",
        position    = cc.p(self.mBgSize.width - 95, self.mBgSize.height * 0.75),
        clickAction = function ( ... )
            require("Data.Rule")
            ui.showRole(RuleDescription.eMoveSoul[self.mSelectedIdx])
        end
    })
    self.mBgSprite:addChild(tempRuleBtn, 10)

    -- 开始移魂
    local tempStartMoveSoulBtn = ui.newButton({
        normalImage = "c_76.png",
        position    = cc.p(self.mBgSize.width / 2, 90),
        text        = TR("开始移魂"),
        clickAction = function ( ... )
            -- 左右两边是否都已经选择了
            for i, v in ipairs(self.mGoodsView) do
                local tempInfo = v:getGoodsInfo()
                if not tempInfo.Id or not IdIsValid(tempInfo.Id) then
                    ui.showFlashView({text = string.format(TR("请先选择你要移魂的%s!"), 
                        self.mSelectedIdx == PageIdx.eHero and "Tướng" or TR("宝物"))})
                    return
                end
            end

            -- 判断移魂的消耗是否足够
            if not self.mMoveSoulCost then
                self:setMoveSoulCost()
            end
            for i, v in ipairs(self.mMoveSoulCost or {}) do
                if v.count > GetResourceCount(v.resourcetypeSub, v.modelId) then
                    if v.resourcetypeSub == ResourcetypeSub.eDiamond then
                        ShowBuyDiamondHint()
                    else
                        ui.showFlashView({text = string.format(TR("%s不足"), GetResourceName(v.resourcetypeSub, v.modelId))})
                    end
                    return
                end
            end

            -- 请求移魂
            local tempLGoodsInfo = self.mGoodsView[PickIdx.eLeft]:getGoodsInfo()
            local tempRGoodsInfo = self.mGoodsView[PickIdx.eRight]:getGoodsInfo()
            local tempModelId = tempRGoodsInfo.HeroModelId or tempRGoodsInfo.TreasureModelId

            self:requestMoveSoul(tempLGoodsInfo.Id, tempModelId, function ( response )
                if response and response.Value then
                    local layer = MoveSoulSuccessLayer.new(self.mSelectedIdx, response.Value)
                    self:addChild(layer)
                end

                self:reSetSelectedGoods()
                self:refreshPlayerAttrs()
            end)
        end
    })
    self.mBgSprite:addChild(tempStartMoveSoulBtn, 10)
end

function MoveSoulLayer:getRandomGoods( count, exceptList )
    local ret = {}

    local randomList = {}
    if self.mSelectedIdx == PageIdx.eHero then
        for k, v in pairs(HeroChangeTranslateRelation.items) do
            table.insert(randomList, k)
        end
    elseif self.mSelectedIdx == PageIdx.eTreasure then
        randomList = {14012001,14022002,14022001,14012002,14011622,14021622,14011621,14021621,14011620,
            14011619,14011618,14011617,14011616,14011615,14021620,14021619,14021618,14021617,14021616,14021615}
    end

    -- 随机count个不同的神将ModelId出来
    local randomIdx = {}
    local tempCount = 0
    repeat
        local tempIdx = math.random(1, #randomList)

        local isValid = true
        for i, v in ipairs(exceptList or {}) do
            if v == randomList[tempIdx] then
                isValid = false
                break
            end
        end

        if not randomIdx[tempIdx] and isValid then
            tempCount = tempCount + 1
            randomIdx[tempIdx] = tempCount

            table.insert(ret, randomList[tempIdx])
        end
    until(tempCount >= count)

    return ret
end

function MoveSoulLayer:createEmptyGoodsInfo( modelId )
    local ret = {}
    if self.mSelectedIdx == PageIdx.eHero then
        ret = {HeroModelId = modelId}
    elseif self.mSelectedIdx == PageIdx.eTreasure then
        ret = {TreasureModelId = modelId}
    end
    return ret
end

function MoveSoulLayer:createGoodsView( ... )
    for _, tempItem in pairs(self.mGoodsView) do
        tempItem:removeFromParent()
    end

    local randomList = self:getRandomGoods(2)
    local tempInfo = {
        {TR("移魂前"), cc.p(self.mBgSize.width * 0.3, 120)},
        {TR("移魂后"), cc.p(self.mBgSize.width * 0.7, 120)}
    }

    -- 根据随机出来的创建人物
    for i, v in ipairs(randomList) do
        local tempGoodsView = GoodsView.new(self.mSelectedIdx, self:createEmptyGoodsInfo(v), tempInfo[i][1])
        tempGoodsView:setPosition(tempInfo[i][2])
        self.mBgSprite:addChild(tempGoodsView, 5)

        -- 保存下人物节点
        self.mGoodsView[i] = tempGoodsView
    end
end

function MoveSoulLayer:setGoodsViewEvent( ... )
    local function checkSelectedHero( heroInfo )
        return heroInfo and heroInfo.Id and IdIsValid(heroInfo.Id)
    end

    local function clickAction( idx, goodsView )
        if idx == PickIdx.eRight and not checkSelectedHero(self.mGoodsView[PickIdx.eLeft]:getGoodsInfo()) then
            ui.showFlashView({text = string.format(TR("请先选择你要移魂的%s!"), 
                        self.mSelectedIdx == PageIdx.eHero and "Tướng" or TR("宝物"))})
            return
        end

        local layer = require("System.MoveSoulSelectedLayer").new({
            resourceType = self.mSelectedIdx,
            pickGoods    = (idx ~= PickIdx.eLeft and self.mGoodsView[PickIdx.eLeft]:getGoodsInfo()),
            callback     = function ( pickInfo )
                if IdIsValid(pickInfo.Id) then
                    goodsView:setView(pickInfo)
                    goodsView:setClickEffect(false)

                    if idx == PickIdx.eLeft then
                        -- 创建移魂消耗
                        self:setMoveSoulCost()

                        -- 如果更换左边,则右边需要重新加载
                        if checkSelectedHero(self.mGoodsView[PickIdx.eRight]:getGoodsInfo()) then
                            local randomList = self:getRandomGoods(1, {pickInfo.HeroModelId or pickInfo.TreasureModelId})
                            local modelId = randomList and randomList[1]
                            if modelId then
                                self.mGoodsView[PickIdx.eRight]:setView(self:createEmptyGoodsInfo(modelId))
                                self.mGoodsView[PickIdx.eRight]:setClickEffect(true)
                            end
                        end
                    end
                end
            end
        })
        self:addChild(layer)
    end

    for idx, v in ipairs(self.mGoodsView) do
        v:setClickEffect(true)        
        v:setClickAction(function ( goodsView )
            local _ = clickAction and clickAction(idx, goodsView)
        end)
    end
end

function MoveSoulLayer:setBtn( ... )
    local tempBtnInfo = {
        [PageIdx.eHero] = {
            normalImage = "c_50029.png",
            position    = cc.p(95, self.mBgSize.height * 0.73),
            clickAction = function ( ... )
                local tempLayer = require("Formation.StrongFormLayer").new()
                self:addChild(tempLayer)
            end
        },
        [PageIdx.eTreasure] = {
            normalImage = "c_76.png",
            text        = "Duyên B.Vật",
            fontSize    = 18,
            scale       = 0.72,
            position    = cc.p(110, self.mBgSize.height * 0.73),
            clickAction = function ( ... )
                local tempLayer = require("System.TreasurePrLayer").new()
                self:addChild(tempLayer)
            end
        },
    }

    if not tolua.isnull(self.mBtn) then
        self.mBtn:removeFromParent()
    end

    self.mBtn = ui.newButton(tempBtnInfo[self.mSelectedIdx])
    self.mBgSprite:addChild(self.mBtn, 5)
end

-- 重置选择了移魂的学员
function MoveSoulLayer:reSetSelectedGoods( ... )
    local randomList = self:getRandomGoods(2)

    for i, v in ipairs(self.mGoodsView) do
        v:setView(self:createEmptyGoodsInfo(randomList[i]))
        v:setClickEffect(true)
    end

    local _ = self.mCostLabel and self.mCostLabel:setString("")
    self.mMoveSoulCost = {}
end

-- 显示移魂的消耗
function MoveSoulLayer:setMoveSoulCost( ... )
    local tempGoodsView = self.mGoodsView[PickIdx.eLeft]
    local goodsInfo = tempGoodsView:getGoodsInfo()
    local modelInfo = tempGoodsView:getGoodsModelInfo() or {}

    local tempStr = ""
    if self.mSelectedIdx == PageIdx.eHero then
        local rebornRow = goodsInfo.RebornId and RebornLvModel and RebornLvModel.items and RebornLvModel.items[goodsInfo.RebornId]
        local rebornCount = (rebornRow and rebornRow.rebornNum) or 0
        local qTbl = HeroChangeRelation and HeroChangeRelation.items and (HeroChangeRelation.items[modelInfo.quality] or HeroChangeRelation.items[18] or HeroChangeRelation.items[13])
        if qTbl then
            local stepKey = tonumber(goodsInfo.Step) or 0
            local maxStepKey = maxNumericKey(qTbl, 20)
            local sTbl = qTbl[stepKey] or qTbl[math.min(stepKey, maxStepKey)] or qTbl[maxStepKey] or qTbl[0]
            if sTbl then
                local maxRebornKey = maxNumericKey(sTbl, 9)
                local rRow = sTbl[rebornCount] or sTbl[math.min(rebornCount, maxRebornKey)] or sTbl[maxRebornKey] or sTbl[0]
                tempStr = (rRow and rRow.use) or "1111,0,600"
            end
        end
        if tempStr == "" then
            tempStr = "1111,0,6000"
        end
    elseif self.mSelectedIdx == PageIdx.eTreasure then
        local qTbl = TreasureChangeRelation and TreasureChangeRelation.items and (TreasureChangeRelation.items[modelInfo.quality] or TreasureChangeRelation.items[11])
        if qTbl then
            local stepKey = tonumber(goodsInfo.Step) or 0
            local maxStepKey = maxNumericKey(qTbl, 20)
            local tRow = qTbl[stepKey] or qTbl[math.min(stepKey, maxStepKey)] or qTbl[maxStepKey] or qTbl[0]
            tempStr = (tRow and tRow.use) or "1111,0,300"
        end
        if tempStr == "" then
            tempStr = "1111,0,300"
        end
    end

    self.mMoveSoulCost = AnalysisStrResList(tempStr)

    if not self.mCostLabel or tolua.isnull(self.mCostLabel) then
        self.mCostLabel = ui.newLabel({
            text        = "",
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        self.mCostLabel:setPosition(cc.p(self.mBgSize.width / 2, 34))
        self.mBgSprite:addChild(self.mCostLabel, 10)
    end

    tempStr = TR("消耗:") .. ColorList.green
    for i, v in ipairs(self.mMoveSoulCost) do
        tempStr = tempStr .. string.format("{%s}%d", getDaibiImage(v.resourcetypeSub, v.modelId), v.count)
    end
    self.mCostLabel:setString(tempStr)
end

-- 网络请求
function MoveSoulLayer:requestMoveSoul( l_Id, r_ModelId, callback )
    local function requestCallBack( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            if self.mSelectedIdx == PageIdx.eHero then
                NetworkResData:modifyHeroItem(response.Value)
            elseif self.mSelectedIdx == PageIdx.eTreasure then
                NetworkResData:modifyTreasureItem(response.Value)
            end
            local _ = callback and callback(response)
        end
    end

    LoadingWait:begin(self)
    if self.mSelectedIdx == PageIdx.eHero then
        HttpRequest("Hero", "HeroChangeModelId", {l_Id, r_ModelId}, requestCallBack)
    elseif self.mSelectedIdx == PageIdx.eTreasure then
        HttpRequest("Treasure", "TreasureChangeModelId", {l_Id, r_ModelId}, requestCallBack)
    end
end

return MoveSoulLayer