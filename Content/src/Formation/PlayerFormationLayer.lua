--[[
    文件名：PlayerFormationLayer
	描述：玩家阵容信息，可以作为玩家自己和其他玩家阵容信息的基类
	创建人：liaoyuangang
	创建时间：2014.07.30
-- ]]

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数 params 中的各项为：
    {
        isMyself = false,       -- 是不是玩家自己
        formationInfo = {},     -- 阵容信息
        playerLv = 0,           -- 玩家等级
        defaultViewMate = false, -- 是否默认显示小伙伴
        color4B = nill,         -- 页面遮罩层的透明度
        bgImage = "",           -- 页面背景图
        title = "",             -- 页面Title
        showPlayerAttrs = {},   -- 页面需要显示的玩家属性
        closeBtnImage = "",     -- 关闭按钮的图片
        onCloseCallback = nil,  -- 关闭该窗体时通知调用者的回调函数

        initViewSlot = 1, -- 初始显示的卡槽, 默认为1
        initViewRightPage = self.RightPageType.eHero, -- 右边部分初始显示的页面， 默认为：PlayerFormationLayer.RightPageType.eHero
    }
--]]
local PlayerFormationLayer = class("PlayerFormationLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        color4B = params.color4B or cc.c4b(0, 0, 0, 120),
        bgImage = params.bgImage or "c_25.jpg",
        title = params.title or "dw_1.png", --TR("队伍"),
        showPlayerAttrs = params.showPlayerAttrs or {},
        closeBtnImage = params.closeBtnImage or "c_15.png",
        onCloseCallback = function(self)
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 110  -- 第一次上阵学院后 箭头指向队伍界面上的关闭按钮
                    or eventId == 1242  -- 指头装备界面右上角的关闭按钮，返回节点选择界面
                    or eventId == 7607 then -- 箭头指向“关闭”按钮，返回战斗节点界面
                self:nextStep(eventId)
            else
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 169 -- 上阵装备并强化后 指头指向队伍界面右上角的关闭按钮
                        or eventId == 187 -- 上阵宝物后 箭头指向队伍界面的右上角关闭按钮
                      then
                        self:nextStep(eventId, otherGuideId)
                    end
                end
            end
            --- 新手引导逻辑结束

            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                local scene = sharedDirector:getRunningScene()
                if scene and scene.__cname == "EquipmentScene" then
                    if sharedDirector:getSceneStackCount() > 1 then
                        sharedDirector:popScene()
                    else
                        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
                    end
                else
                    self:removeFromParent()
                end
            end
        end,
        --isEnterAction = true,
        enterActionFunc = function(self)
            -- if (self.mSelectedIndex > 0) then
            --     self:refreshOnSelItemChanged()
            -- else
            --     -- 默认显示在中间的hero
            --     if self.mDefaultViewMate then
            --         self.mSmallSliderView:setSelectItemIndex(self.mFormationInfo.slotCount - 1)
            --     else
            --         self.mSmallSliderView:setSelectItemIndex(self.mInitViewSlot - 1)
            --     end
            -- end
            -- if self.mDefaultViewMate or self.mSelectedIndex > 4 then
            --     self.mSmallSliderView:setContentOffset(cc.p(0, 1000))
            -- end
            --self.enterOK_ = true
            --self:executeGuide()
        end
    }))
end)

local NameFontSize = 24     -- 名称字体大小
local IntroFontSize = 20    -- 描述的字体大小

local slotStarIndexIncr = 10 -- 获取上阵卡槽开启需要点星数量的Index 增量
local mateStarIndexIncr = 20 -- 获取小伙伴卡槽开启需要点星数量的Index 增量

local PrColor = cc.c3b(0x1F, 0x92, 0x00)        -- 羁绊点亮时的颜色
local NotPrColor = cc.c3b(0x58, 0x50, 0x45)     -- 羁绊未点亮的颜色
local CCIntroColor = ColorList.ccBlack          -- 阵容描述文字的颜色
local IntroColor = ColorList.black              -- 阵容描述文字颜色的字符串表达

-- 页面右边部分显示类型
FormationRightPageType = {
    eHero      = 1,          -- 学员
    eEquipment = 2,          -- 装备
    eNewWraith = 3,          -- 妖灵
    eGem       = 4,          -- 宝石
    eZhenjue   = 5,          -- 阵决
}
PlayerFormationLayer.RightPageType = FormationRightPageType

-- 操作按钮的编号
OperateBtnTag = {
    eHeroUpdate         = 1, -- 学员升级
    eHeroBreakthrough   = 2, -- 学员突破
    eHeroReplace        = 3, -- 更换学员
    eEquipEnhance       = 4, -- 装备强化
    eEquipStep          = 5, -- 装备进阶
    eEquipReplace       = 6, -- 更换装备
    eEquipOneKey        = 7, -- 装备一键上阵
    eWraithStep         = 8, -- 妖灵进化
    eWraithWash         = 9, -- 妖灵洗练
    eNewWraithUpdate    = 10, -- 新妖灵升级
    eNewWraithReplace   = 11, -- 新妖灵更换
    eOneKeyEquipLvUp    = 12, -- 装备一键强化
    eFashion            = 13, -- 主角时装
    eGemUpdate          = 14, -- 宝石升级
    eGemReplace         = 15, -- 宝石更换
    eRebirth            = 16, --学员转生
    eGemOneKey          = 17, -- 宝石一键上阵
    eZhenJueRepalce     = 18, -- 更换阵决
    eZhenJueOneKey      = 19, -- 阵决一键上阵
    eZhenJueXiLian      = 20, -- 阵决洗练
    eZhenJueSave        = 21, -- 阵决洗练过后保存
    eZhenJueStepUp      = 22, -- 阵决进阶
    eDemon              = 23, -- 妖化
    eGodIndia           = 24, -- 神纹
}

-- 队伍页面的实例列表
local FormationInstanceList = {}
-- 获取队伍页面实例的个数
function getFormationInstanceCount()
    return #FormationInstanceList
end

-- 销毁最上层 队伍页面实例
function popTopFormationInstance()
    local tempCount = #FormationInstanceList
    if tempCount > 0 then
        local tempObj = FormationInstanceList[tempCount]
        tempObj:removeFromParent(true)
    end
end

-- 队伍页面实例列表中查找是否存在某个对象
local function foundObjInFormationInstance(obj)
    local ret = false
    for _, item in pairs(FormationInstanceList) do
        if item == obj then
            ret = true
            break
        end
    end
    return ret
end

--- 浮点数转化为字符串
local function floatToStr(floatNum)
    if not floatNum then
        return ""
    end

    local precision = 0.000001
    local tempNum = math.floor(floatNum + precision)
    if floatNum > tempNum + precision or floatNum < tempNum - precision then
        return string.format("%.1f", floatNum)
    else
        return string.format("%d", floatNum)
    end
end

---
function PlayerFormationLayer:ctor(params)
    self.mGuideLayer = require("Guide.GuideLayer").new({})
    self.mGuideLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mGuideLayer)

    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    -- 是否时查看玩家自己的整容
    self.mIsMyself = params.isMyself
    self.mSelectedIndex = 0 -- 默认选择的学员
    self.mInitViewSlot = params.initViewSlot or 1 -- 默认选择的学员
    self.mCurrEquipType = ResourcetypeSub.eWeapon -- 默认选中的装备类型
    -- 页面右半部分默认显示页面
    self.mCurrRightPageType = params.initViewRightPage or self.RightPageType.eHero
    -- 只需获取缓存的引用，注意不能随意修改
    self.mFormationInfo = params.formationInfo or {}
    if not self.mIsMyself and not self.mFormationInfo.SlotInfos and type(self.mFormationInfo.Formation) == "table" then
        self.mFormationInfo = self.mFormationInfo.Formation
    end
    self.mFormationInfo.SlotInfos = self.mFormationInfo.SlotInfos or {}
    self.mFormationInfo.MateInfos = self.mFormationInfo.MateInfos or {}
    -- 宠物数据
    -- self.mCombatPet = params.combatPet
    if params.isMyself then
        self.mFormationInfo.PlayerInfo = {}
        self.mFormationInfo.PlayerInfo.Name = NetworkResData:getPlayerInfo().PlayerName
        self.mFormationInfo.PlayerInfo.Lv = params.playerLv or NetworkResData:getPlayerInfo().Lv
        self.mFormationInfo.PlayerInfo.StarId = NetworkResData:getPlayerInfo().StarId
        self.mFormationInfo.PlayerInfo.FashionModelId = NetworkResData:getPlayerInfo().FashionModelId
    elseif not self.mFormationInfo.PlayerInfo then
        self.mFormationInfo.PlayerInfo = {}
        self.mFormationInfo.PlayerInfo.Name = TR("神秘人物")
        self.mFormationInfo.PlayerInfo.Lv = (tonumber(params.playerLv) and tonumber(params.playerLv) > 0) and tonumber(params.playerLv) or 100
        self.mFormationInfo.PlayerInfo.StarId = 0
        self.mFormationInfo.PlayerInfo.FashionModelId = nil
    else
        local pLv = tonumber(self.mFormationInfo.PlayerInfo.Lv) or 0
        local paramLv = tonumber(params.playerLv) or 0
        if pLv <= 0 then
            self.mFormationInfo.PlayerInfo.Lv = (paramLv > 0) and paramLv or 1
        end
    end

    -- 其他玩家信息的时候需特殊处理下
    if not self.mIsMyself then
        local newMateInfos = {}
        for k,v in pairs(self.mFormationInfo.MateInfos) do
            newMateInfos[v.SlotId] = v
        end
        self.mFormationInfo.MateInfos = newMateInfos
    end

    self.mFormationInfo.mateCount = self.mFormationInfo.mateCount or MAX_MATE_SLOT_COUNT -- 小伙伴的最大数
    self.mFormationInfo.slotCount = self.mFormationInfo.slotCount or MAX_HERO_SLOT_COUNT -- 卡槽的总数(包括可以战斗的学员个数和小伙伴入口位置)
    local fallbackPlayerLv = tonumber(self.mFormationInfo.PlayerInfo and self.mFormationInfo.PlayerInfo.Lv) or tonumber(params.playerLv) or 1
    if fallbackPlayerLv <= 0 then fallbackPlayerLv = 1 end
    for index, item in pairs(self.mFormationInfo.SlotInfos) do
        if not item.HeroModelId and item.Hero then
            item.HeroModelId = item.Hero.HeroModelId
            item.HeroId = item.Hero.Id
        end
        if not self.mIsMyself and item.HeroModelId and item.HeroModelId > 0 and IdIsValid(item.HeroId) then
            local slotLv = tonumber(item.Hero and item.Hero.Lv) or tonumber(item.Lv) or 0
            if slotLv <= 0 then
                slotLv = fallbackPlayerLv
            end
            if not item.Hero then
                item.Hero = {
                    Id = item.HeroId,
                    HeroModelId = item.HeroModelId,
                    Lv = slotLv,
                    Step = tonumber(item.Step) or 0,
                }
            elseif (tonumber(item.Hero.Lv) or 0) <= 0 then
                item.Hero.Lv = slotLv
            end
        end
    end
    -- 是否默认显示小伙伴页面
    self.mDefaultViewMate = params.defaultViewMate

    self.mSelNewWraithIndex = 1
    self.mSelGemIndex = 1

    -- 当前是否需要新手引导
    self.mNeedGuide = false
    -- 新手引导用
    self.mOperateBtnList = {}
    self.mSlotEquipCardList = {}    -- 卡槽详细信息页面中 装备卡牌列表

    -- 显示卡槽 战、攻、防、血 属性的控件
    self.mSlotFAPLabel = nil    -- 战
    self.mSlotAPLabel = nil     -- 攻
    self.mSlotDEFLabel = nil    -- 防
    self.mSlotHPLabel = nil     -- 血

    -- 上阵学员头像列表背景大小
    self.mSmallHeroBgSize = ui.getImageSize("c_26.png")
    -- 上阵学员全身像显示区域大小
    local tempSize = ui.getImageSize("c_88.png")
    self.mBigHeroBgSize = cc.size(tempSize.width, self.mSmallHeroBgSize.height + 16)

    -- 卡槽详细信息显示区域大小
    self.mSoltCellSize = ui.getImageSize("c_27.png")

    -- 上阵学员头像列表背景
    self.mSmallHeroListBgSprite = cc.Sprite:create("c_26.png")
    self.mSmallHeroListBgSprite:setPosition(cc.p(self.mSmallHeroBgSize.width / 2 + 5, self.mSmallHeroBgSize.height / 2 + 5))
    self.mBgSprite:addChild(self.mSmallHeroListBgSprite)

    -- 管理显示上阵学员信息控件的node
    self.mSlotNode = cc.Node:create()
    self.mSlotNode:setPosition(cc.p(self.mSmallHeroBgSize.width + 10, 0))
    self.mBgSprite:addChild(self.mSlotNode)

    -- 管理显示小伙伴信息控件的node
    self.mMateNode = cc.Node:create()
    self.mMateNode:setPosition(cc.p(self.mSmallHeroBgSize.width + 10, 0))
    self.mBgSprite:addChild(self.mMateNode)

    -- 创建学员全身像区域
    self:createBigHeroView()
    -- 创建主将小头像列表
    self:createSmallHeroList()
    -- 创建卡槽详细信息区域的控件
    self:createSlotDetailView()

    -- 设置页面的事件处理函数
    self:setNodeEvent()

    -- 把self添加到队伍的实例列表中
    table.insert(FormationInstanceList, self)

    if (self.mSelectedIndex > 0) then
        self:refreshOnSelItemChanged()
    else
        -- 默认显示在中间的hero
        if self.mDefaultViewMate then
            self.mSmallSliderView:setSelectItemIndex(self.mFormationInfo.slotCount - 1)
        else
            self.mSmallSliderView:setSelectItemIndex(self.mInitViewSlot - 1)
        end
    end
    if self.mDefaultViewMate or self.mSelectedIndex > 4 then
        self.mSmallSliderView:setContentOffset(cc.p(0, 1000))
    end
end

function PlayerFormationLayer:setNodeEvent()
    self:registerScriptHandler(function(event)
        if "enter" == event then
            --
            self.enterOK_ = true
            self:executeGuide()
        elseif "exit" == event then
            --
        elseif "enterTransitionFinish" == event then
            if self.mSelectedIndex > 0 then
                self:refreshOnSelItemChanged()
            end
            self:refreshPlayerAttrs()
        elseif "exitTransitionStart" == event then
            -- Todo
        elseif "cleanup" == event then
            for index, item in pairs(FormationInstanceList) do
                if item == self then
                    table.remove(FormationInstanceList, index)
                    break
                end
            end
        end
    end)
end

--- 创建小伙伴显示相关(因为在查看玩家自己和其他玩家的小伙伴信息时，页面相差很大，所以留给子类处理)
function PlayerFormationLayer:createMateLayer()
    -- 学员羁绊的背景大小
    local prBgSize = ui.getImageSize("dw_8.jpg")
    -- 创建学员羁绊的背景
    local prBgSprite = cc.Sprite:create("dw_8.jpg")
    prBgSprite:setPosition(cc.p(prBgSize.width / 2 + 15, prBgSize.height / 2 + 10))
    self.mMateNode:addChild(prBgSprite)
    -- 创建当前显示羁绊对应的Title的label
    self.mPrTitleLabel = ui.newLabel({
        text        = "",                          -- 显示的内容
        font        = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
        size        = 24,                          -- 显示字体的大小,默认为24号字
        color       = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign      = ui.TEXT_VALIGN_TOP,        -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x           = prBgSize.width / 2,             -- x坐标，默认为0
        y           = prBgSize.height - 25,           -- y坐标，默认为0
        dimensions  = cc.size(prBgSize.width, 40),      -- 显示区域大小，默认不设置大小
    })
    self.mPrTitleLabel:setAnchorPoint(cc.p(0.5, 1))
    prBgSprite:addChild(self.mPrTitleLabel)

    -- ====== 创建学员羁绊的SliderTableView ======
    self.mHeroPrInfoList = self:getFormationHeroPrInfos()
    -- sliderTableView cell 的大小
    local itemSize = cc.size(prBgSize.width - 20, prBgSize.height - 65)
    self.mPrSliderView = require("Common.SliderTableView").new({
        width             = itemSize.width,
        height            = itemSize.height,
        isVertical        = true,
        selectIndex       = 0,
        selItemOnMiddle   = true,
        itemCountOfSlider = function(sliderView)
            return #self.mHeroPrInfoList
        end,
        itemSizeOfSlider  = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            if itemNode and itemNode.removeAllChildren then itemNode:removeAllChildren() end
            if index >= #self.mHeroPrInfoList then
                return
            end
            require("Config.HeroModel")
            local tempItem = self.mHeroPrInfoList[index + 1]
            local heroModel = HeroModel.items[tempItem.heroModelId]
            local tempHeroName = heroModel.specialType == 255 and self.mFormationInfo.PlayerInfo.Name or heroModel.name
            -- 创建当前羁绊学员的名字和卡牌
            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = false,
                onClickCallback = function(cardNode, data)
                    -- Todo
                end,})
            tempCard:setPosition(cc.p(itemSize.width * 0.14, itemSize.height / 2))
            tempCard:setHero({Id = "", HeroModelId = tempItem.heroModelId}, {CardShowAttr.eBorder, CardShowAttr.eName},
                false, tempHeroName)
            itemNode:addChild(tempCard)

            local prInfoNode = cc.Node:create()
            itemNode:addChild(prInfoNode)

            -- 创建该学员的羁绊信息
            local prCount = 0
            local prViewHeight = 0
            local prNameX = prBgSize.width * 0.25
            local prNameWidth = 128
            local prIntroX = prNameX + prNameWidth + 8
            local prIntroRight = prBgSize.width * (self.mIsMyself and 0.81 or 0.95)
            local prIntroMaxW = math.max(220, prIntroRight - prIntroX)
            for prIndex, prItem in ipairs(tempItem.heroPrInfo) do
                local havePr = self:slotHavePrMember(tempItem.slotId, prItem)
                local nameColor = havePr and PrColor or NotPrColor
                local introColor = havePr and PrColor or NotPrColor

                if havePr then
                    prCount = prCount + 1
                end
                -- 搭配的名字
                local nameLabel = ui.newLabel({
                    text        = prItem.name,
                    font        = _FONT_DEFAULT,
                    size        = IntroFontSize,
                    color       = nameColor,
                    align       = ui.TEXT_ALIGN_LEFT,
                    valign      = ui.TEXT_VALIGN_TOP,
                    x           = prNameX,
                    y           = -prViewHeight,
                })
                nameLabel:setMaxLineWidth(prNameWidth)
                nameLabel:setAnchorPoint(cc.p(0, 1))
                prInfoNode:addChild(nameLabel)

                -- 搭配的描述
                local introLabel = ui.newLabel({
                    text    = ConfigFunc:getPrIntro({
                        heroId = tempItem.Id,
                        prModelId = prItem.ID,
                        slotId = index + 1,
                        formationInfo = self.mFormationInfo,
                    }),
                    font    = _FONT_DEFAULT,
                    size    = IntroFontSize,
                    color   = introColor,
                    align   = ui.TEXT_ALIGN_LEFT,
                    valign  = ui.TEXT_VALIGN_TOP,
                    x       = prIntroX,
                    y       = -prViewHeight,
                })
                introLabel:setMaxLineWidth(prIntroMaxW)
                introLabel:setAnchorPoint(cc.p(0, 1))
                prInfoNode:addChild(introLabel)

                local nameH = nameLabel:getContentSize().height or 24
                local introH = introLabel:getContentSize().height or 24
                local rowH = math.max(nameH, introH, 24) + 6
                prViewHeight = prViewHeight + rowH
            end
            local maxAvailH = math.max(120, itemSize.height - 12)
            local fitScale = (prViewHeight > maxAvailH and prViewHeight > 0) and (maxAvailH / prViewHeight) or 1.0
            if fitScale < 1.0 then
                prInfoNode:setScaleY(fitScale)
                prInfoNode:setScaleX(math.max(0.85, fitScale))
            end
            local finalH = prViewHeight * fitScale
            prInfoNode:setPosition(cc.p(0, (itemSize.height + finalH) / 2))

            if index == 0 then
                -- 设置当前选中羁绊激活数
                self.mPrTitleLabel:setString(string.format(TR("%s羁绊效果(%d / %d)"),
                    tempHeroName, prCount, #tempItem.heroPrInfo))
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            require("Config.HeroModel")
            -- 设置当前选中羁绊激活数
            local tempItem = self.mHeroPrInfoList[selectIndex + 1]
            local heroModel = HeroModel.items[tempItem.heroModelId]
            local prCount = 0
            local prTopPosY = itemSize.height
            for prIndex, prItem in ipairs(tempItem.heroPrInfo) do
                if self:slotHavePrMember(tempItem.slotId, prItem) then
                    prCount = prCount + 1
                end
             end
            self.mPrTitleLabel:setString(string.format(TR("%s羁绊效果(%d / %d)"),
                heroModel and heroModel.name, prCount, #tempItem.heroPrInfo))
        end,
    })
    self.mPrSliderView:setPosition(cc.p(prBgSize.width / 2, itemSize.height / 2 + 5))
    prBgSprite:addChild(self.mPrSliderView)
    self.mPrSliderView:setSelectItemIndex(0)

    -- ====================创建小伙伴列表==============
    -- 小伙伴列表背景的大小
    local mateListBgSize = ui.getImageSize("dw_7.jpg")
    -- 创建小伙伴列表背景
    local mateListBgSprite = cc.Sprite:create("dw_7.jpg")
    mateListBgSprite:setPosition(cc.p(mateListBgSize.width / 2 + 15, prBgSize.height + mateListBgSize.height / 2 + 10))
    self.mMateNode:addChild(mateListBgSprite)

    if self.mIsMyself then
        -- 创建小伙伴列表的标题
        local tempLabel = ui.newLabel({
            text = string.format(TR("我的小伙伴(已悟道%d次)"), NetworkResData:getPlayerInfo().StarId),
            font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = ColorList.ccWhite,          -- 显示的颜色，默认为 ColorList.ccWhite
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,        -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = mateListBgSize.width / 2,           -- x坐标，默认为0
            y = mateListBgSize.height - 20,         -- y坐标，默认为0
            dimensions = cc.size(mateListBgSize.width, 40),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 1))
        mateListBgSprite:addChild(tempLabel)
    end

    -- 创建小伙伴列表
    local itemSize = cc.size(120, mateListBgSize.height - 50)
    self.mMateSliderView = require("Common.SliderTableView").new({
        width = mateListBgSize.width * (self.mIsMyself and 0.79 or 0.95),
        height = itemSize.height,
        isVertical = false,
        selectIndex = 0,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
            return self.mFormationInfo.mateCount
        end,
        itemSizeOfSlider = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            if itemNode and itemNode.removeAllChildren then itemNode:removeAllChildren() end
            local tempIndex = index  + 1

            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode)
                    if not self.mIsMyself then  -- 其他玩家的阵容信息不能查看小伙伴的详细信息
                        return
                    end
                    if not self:slotIsOpen(tempIndex, true) then -- 卡槽未开启，提示玩家
                        if tempIndex > MAX_MATE_SLOT_COUNT_STAR then
                            if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                                local tempItem = VipSlotRelation.items[tempIndex]
                                local tempLV = tempItem and tempItem.LV or 100
                                -- Vip11~20以及以上显示为SVIP1~10
                                if tempLV >= SUPER_VIP_LEVEL then
                                    ui.showFlashView({parent = self, text = string.format(TR("超级会员%d玩家开启"),
                                        tempLV - SUPER_VIP_LEVEL + 1),})
                                else
                                    ui.showFlashView({parent = self, text = string.format(TR("会员%d玩家开启"), tempLV),})
                                end
                            end
                        else
                            local tempItem = AttrtreeSlotRelation.items[tempIndex + mateStarIndexIncr]
                            local tempCount = tempItem and tempItem.needAttrTreeID or 1000
                            ui.showFlashView({parent = self, text = string.format(TR("悟道%d次后解锁"), tempCount),})
                        end

                        return
                    end
                    if (self:slotHaveHero(tempIndex, true)) then -- 已经装配的小伙伴
                        local tempLayer = require("Formation.MateInfoLayer").new({
                            mateSlotId = tempIndex,         -- 小伙伴卡槽Id
                            onTakeOffCallback = function(tempLayer, mateSlotId) -- 点击卸下小伙伴的回调函数
                                tempLayer:removeFromParent()
                                self:takeOffMate(mateSlotId)
                            end,
                            onReplaceCallback = function(tempLayer, mateSlotId)  -- 点击更换小伙伴的回调函数
                                tempLayer:removeFromParent()
                                self:replaceMate(mateSlotId)
                            end,
                        })
                        tempLayer:setPosition(cc.p(0, 0))
                        self:addChild(tempLayer)
                    else
                        self:replaceMate(tempIndex)
                    end
                end,
            })

            if (self:slotIsOpen(tempIndex, true)) then
                if (self:slotHaveHero(tempIndex, true)) then -- 已经装配的小伙伴
                    tempCard:setHero({
                        Id = self.mFormationInfo.MateInfos[tempIndex].HeroId,
                        HeroModelId = self.mFormationInfo.MateInfos[tempIndex].HeroModelId
                    }, {CardShowAttr.eBorder, CardShowAttr.eName})
                else --该小伙伴位置为空
                    local tempAttrCtrs = tempCard:setEmpty({CardShowAttr.eBorder, CardShowAttr.eName}, "c_92.png", "c_58.png")
                    local tempLabel = tempAttrCtrs[CardShowAttr.eName].label
                    if tempLabel then
                        tempLabel:setString(TR("已开启"))
                        tempLabel:setColor(ColorList.ccGreen)
                    end
                end
            else    -- 未开启
                local tempAttrCtrs = tempCard:setEmpty({CardShowAttr.eBorder, CardShowAttr.eName}, "c_92.png", "c_99.png")
                local tempLabel = tempAttrCtrs[CardShowAttr.eName].label
                if tempLabel then
                    if tempIndex > MAX_MATE_SLOT_COUNT_STAR then
                        if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
                            local tempItem = VipSlotRelation.items[tempIndex]
                            local tempLV = tempItem and tempItem.LV or 100
                            -- Vip11~20以及以上显示为SVIP1~10
                            if tempLV >= SUPER_VIP_LEVEL then
                                tempLabel:setString(string.format(TR("超级会员%d开启"), tempLV - SUPER_VIP_LEVEL + 1))
                            else
                                tempLabel:setString(string.format(TR("会员%d开启"), tempLV))
                            end
                        else
                            tempLabel:setString("")
                        end
                    else
                        local tempItem = AttrtreeSlotRelation.items[tempIndex + mateStarIndexIncr]
                        local tempCount = tempItem and tempItem.needAttrTreeID or 1000
                        tempLabel:setString(string.format(TR("%d次开启"), tempCount))
                    end
                    tempLabel:setColor(ColorList.ccBlack)
                end
            end
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, itemSize.height / 2))
            itemNode:addChild(tempCard)
        end,
        selectItemChanged = function(sliderView, selectIndex)
            -- Todo
        end,
    })
    self.mMateSliderView:setPosition(cc.p(mateListBgSize.width * (self.mIsMyself and 0.42 or 0.5), itemSize.height / 2 + 5))
    mateListBgSprite:addChild(self.mMateSliderView)

    self:refreshMateLayer()

    -- 区别自己与其他玩家界面功能
    if self.mIsMyself then
        -- 跳转到悟道页面按钮
        local tempButton = ui.newButton({
            normalImage = "c_117.png",
            clickAction = function()
                --需要判定开放等级
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        })
        tempButton:setPosition(cc.p(mateListBgSize.width * 0.9, (mateListBgSize.height - 40) / 2))
        mateListBgSprite:addChild(tempButton)

        -- 跳转到助威按钮
        tempButton = ui.newButton({
            normalImage = "c_243.png",
            clickAction = function()
                local layer = require("Formation.PartnerCheerLayer").new()
                self:addChild(layer)
            end
        })
        tempButton:setPosition(cc.p(prBgSize.width * 0.9,prBgSize.height / 2))
        prBgSprite:addChild(tempButton)
    end

    -- ========================== 创建小伙伴功能提示
    tempLabel = ui.newLabel({
        text = TR("小伙伴可为上阵人物点亮羁绊,增加他的属性"),
        font = _FONT_DEFAULT,               -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 24,                          -- 显示字体的大小,默认为24号字
        color = ColorList.ccBlack,          -- 显示的颜色，默认为 ColorList.ccWhite
        align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = ui.TEXT_VALIGN_BOTTOM,        -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = mateListBgSize.width / 2,           -- x坐标，默认为0
        y = prBgSize.height + mateListBgSize.height + 10,         -- y坐标，默认为0
        dimensions = cc.size(mateListBgSize.width, 40),      -- 显示区域大小，默认不设置大小
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0))
    self.mMateNode:addChild(tempLabel)
end

--- 刷新小伙伴页面
function PlayerFormationLayer:refreshMateLayer()
    -- 刷新羁绊列表
    self.mHeroPrInfoList = self:getFormationHeroPrInfos()
    self.mPrSliderView:reloadData()

    -- 刷新小伙伴列表
    self.mMateSliderView:reloadData()
end

-- 获取主将小头像列表中每个item的大小
function PlayerFormationLayer:getSmallHeroListItemSize()
    local tempSize = ui.getImageSize("c_1.png")
    tempSize.width = self.mSmallHeroBgSize.width
    tempSize.height = tempSize.height + 2

    return tempSize
end

-- 播放切换选择卡槽位置时人物待机的音效
function PlayerFormationLayer:playSlotHeroEffect()
    if self.mNeedGuide then -- 如果当前有新手引导，则不播放
        return
    end
    if self.mHeroEffectSprite then
        self.mHeroEffectSprite:setVisible(false)
    end
    if self.mHeroSoundId then
        stopEffect(self.mHeroSoundId)
        self.mHeroSoundId = nil
    end

    -- 当前选中卡槽已开启并且已上阵学员
    if self:slotIsOpen(self.mSelectedIndex) and self:slotHaveHero(self.mSelectedIndex) then
        local staySound, chatText
        local fashionModelId = self.mFormationInfo.PlayerInfo.FashionModelId
        if self.mSelectedIndex == 1 and fashionModelId then
            local tempModel = FashionModel.items[fashionModelId]
            staySound = tempModel and tempModel.staySound
            chatText = tempModel and tempModel.chatText
        else
            local tempModelId = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId
            local tempModel = HeroModel.items[tempModelId]
            staySound = tempModel and tempModel.staySound
            chatText = tempModel and tempModel.chatText
        end

        -- 播放待机音效
        if staySound and staySound ~= "" then
            local tempStr = string.format("%s.mp3", staySound)
            self.mHeroSoundId = playEffect(tempStr)
        end

        -- 显示音效对应都文字和文字背景
        if chatText and chatText ~= "" then
            if not self.mHeroEffectSprite then
                self.mHeroEffectSprite = cc.Sprite:create("dw_15.png")
                self.mHeroEffectSprite:setAnchorPoint(cc.p(1, 1))
                self.mHeroEffectSprite:setPosition(cc.p(
                    self.mBigHeroBgSize.width - 8,
                    math.min(self.mBigHeroBgSize.height * 0.88, self.mSoltCellSize.height - 8)
                ))
                self.mSlotNode:addChild(self.mHeroEffectSprite)
            end
            if not self.mHeroEffectLabel then
                local tempSize = ui.getImageSize("dw_15.png")
                self.mHeroEffectLabel = ui.newLabel({
                    text = "",
                    font = _FONT_DEFAULT,
                    size = 18,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_CENTER,
                    dimensions = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
                })
                self.mHeroEffectLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
                self.mHeroEffectSprite:addChild(self.mHeroEffectLabel)
            end

            self.mHeroEffectLabel:setString("    " .. chatText)
            self.mHeroEffectSprite:stopAllActions()
            self.mHeroEffectSprite:setOpacity(255)
            self.mHeroEffectSprite:setScale(0.1)
            local array = {
                cc.Show:create(),
                cc.ScaleTo:create(0.2, 1.2),
                cc.ScaleTo:create(0.1, 0.8),
                cc.ScaleTo:create(0.1, 1),
                cc.DelayTime:create(2),
                cc.FadeOut:create(0.5),
                cc.Hide:create(),
            }
            self.mHeroEffectSprite:runAction(cc.Sequence:create(array))
        end
    end
end

-- 跳转到百灵悟道的提示
function PlayerFormationLayer:jumpToLightenStarHint()
    --需要判定开放等级
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
    if not isOpen then
        ui.showFlashView({parent = self, text = retInfo.openMessage})
        return
    end
    local currStarId = self.mFormationInfo.PlayerInfo.StarId
    local nextStarId
    for index = 4, MAX_HERO_SLOT_COUNT - 1 do
        local tempItem = AttrtreeSlotRelation.items[index + slotStarIndexIncr]
        nextStarId = tempItem and tempItem.needAttrTreeID or 1000
        if nextStarId > currStarId then
            break
        end
    end

    local tempStr = string.format(TR("下一人物站位开启需要白灵悟道次数达到{e71312}%d{000000}次，您已悟道{e71312}%d{000000}次，是否需要前往？"), nextStarId, currStarId)
    local tempMsgBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        title = TR("提示"),
        closeBtnImage = "",
        leftBtnTitle = TR("取消"),
        rightBtnTitle = TR("前往悟道"),
        rightBtnCallback = function(target)
            game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
        end,
        DIYUiCallback = function(target, msgBoxBgSprite, msgBoxBgSize)
            local tempLabel = ui.newLabel{
                text = tempStr,
                size = 26,
                outlineColor = nil,
                color = ColorList.ccBlack,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
            }
            tempLabel:setMaxLineWidth(msgBoxBgSize.width * 0.7)
            tempLabel:setPosition(cc.p(msgBoxBgSize.width / 2, msgBoxBgSize.height * 0.65))
            msgBoxBgSprite:addChild(tempLabel)
        end
    })
    self:addChild(tempMsgBox)
end

--- 创建主将小头像列表函数
function PlayerFormationLayer:createSmallHeroList()
    -- 布阵按钮的显示高度
    local embattleHeight = self.mIsMyself and 70 or 30

    -- 创建主将头像SliderTableView列表
    local itemSize = self:getSmallHeroListItemSize()
    local listHeight = self.mSmallHeroBgSize.height - embattleHeight - 10
    self.mSmallSliderView = require("Common.SliderTableView").new({
        width = self.mSmallHeroBgSize.width,
        height = listHeight,
        isVertical = true,
        selectIndex = self.mSelectedIndex - 1,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
            return self.mFormationInfo.slotCount
        end,
        itemSizeOfSlider = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            local tempIndex = index + 1
            if (itemNode) then
                if itemNode.removeAllChildren then itemNode:removeAllChildren() end
                -- 创建主将小卡
                local tempCard = require("Common.CardNode").new({
                    isBigCard       = false, 
                    isTouchEnabled  = true,
                    container       = self.mSmallSliderView,
                    onClickCallback = function(cardNode, data)
                    -- 如果不是小伙伴卡槽，并且没有开放，那么不需要修改 self.mSelectedIndex
                        if tempIndex ~= self.mFormationInfo.slotCount and not self:slotIsOpen(tempIndex) then
                            if not self.mIsMyself then
                                require("Config.AttrtreeSlotRelation")
                                local tempItem = AttrtreeSlotRelation.items[tempIndex + slotStarIndexIncr]
                                local tempCount = tempItem and tempItem.needAttrTreeID or 1000
                                ui.showFlashView({parent = self, text = string.format(TR("悟道%d次开启"), tempCount),})
                            else
                                -- 跳转到百灵悟道页面的提示
                                self:jumpToLightenStarHint()
                            end
                            return
                        end
                        --- 新手引导逻辑
                        if tempIndex == 2 then  -- 第二个卡槽上是上阵武将
                            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                            if eventId == 1071 then -- 箭头指向2号位的选项框
                                if self:slotHaveHero(2) then
                                    -- Ô 2 đã có tướng sẵn -> bỏ qua bước 109 (chọn tướng) sang luôn 110 (đóng)
                                    GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, 110)
                                    self:executeGuide()
                                else
                                    self:nextStep(eventId)
                                end
                            end
                        elseif tempIndex == 3 then -- 第三个卡槽上是上阵武将
                            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                            --if eventId == 1331 then-- 箭头指向三号位的选项框
                            if eventId == 1091 then-- 箭头指向3号位的选项框（1331）
                                self:nextStep(eventId)
                            end
                        elseif tempIndex == 4 or tempIndex == 5 or tempIndex == 6 then -- 第四个卡槽上是上阵武将
                            local otherGuideId = GuideMng:getOtherGuideId()
                            if otherGuideId then
                                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                                if eventId == 1903 then -- 箭头指向尚未上阵角色的四号位
                                    self:nextStep(eventId, otherGuideId)
                                end
                            end
                        end
                        --- 新手引导逻辑结束

                        self.mSmallSliderView:setSelectItemIndex(index)

                        -- 如果是空卡槽，则直接调转到人物选择页面
                        if self.mIsMyself and not self:slotHaveHero(tempIndex) and tempIndex ~= self.mFormationInfo.slotCount then
                            self:choiceHero()
                        end
                    end,})
                tempCard:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                itemNode:addChild(tempCard)

                if (tempIndex == self.mFormationInfo.slotCount) then -- 小伙伴
                    tempCard:setEmpty(isSelected and {CardShowAttr.eSelected} or {}, "dw_6.png")
                elseif (self:slotIsOpen(tempIndex)) then   -- 卡槽已开启
                    if (self:slotHaveHero(tempIndex)) then -- 该卡槽已经装配主将
                        -- 创建主将小卡
                        --时装
                        local fashionModelId = (tempIndex == 1) and self.mFormationInfo.PlayerInfo.FashionModelId
                        --跨服排位
                        local rank = 0
                        if tempIndex == 1 then
                            if self.mIsMyself then
                                rank = NetworkResData:getPlayerInfo().PVPInterLv
                            else
                                rank = self.mFormationInfo.PlayerInfo.PVPInterLv
                            end
                        end
                        local tempSlotInfo = self.mFormationInfo.SlotInfos[tempIndex]
                        local tempModelId = tempSlotInfo.HeroModelId
                        local tempHero = {HeroModelId = tempModelId}
                        if self.mIsMyself then
                            tempHero = NetworkResData:getHero(tempSlotInfo.HeroId) or tempHero
                        else
                            tempHero = tempSlotInfo.Hero or {
                                Id = tempSlotInfo.HeroId,
                                HeroModelId = tempModelId,
                                Lv = (tonumber(tempSlotInfo.Lv) and tonumber(tempSlotInfo.Lv) > 0) and tonumber(tempSlotInfo.Lv)
                                    or (self.mFormationInfo.PlayerInfo and tonumber(self.mFormationInfo.PlayerInfo.Lv)) or 1,
                                Step = tonumber(tempSlotInfo.Step) or 0,
                            }
                        end
                        tempCard:setHero(tempHero, {CardShowAttr.eBorder,
                                CardShowAttr.eHeroRace,
                                isSelected and CardShowAttr.eSelected,
                                CardShowAttr.eRank
                            },
                            false, nil, fashionModelId, rank)
                        
                        -- 如果是玩家自己的阵容，需要判断是否显示小红点和可更换标识
                        if self.mIsMyself then
                            local cardSize = tempCard:getContentSize()

                            -- 检测是否有更好的或与其他上阵人物有羁绊搭配的人物可以上阵
                            if NetworkResData:haveBetterHero(tempModelId) then
                                local tempSprite = ui.createGlitterSprite({filename = "c_152.png",
                                    position = cc.p(25, cardSize.height - 10), parent = tempCard})
                            end

                            -- 宠物是不是可以进阶
                            if CalcPrefData:slotPetCanStep(tempIndex) then
                                local tempSprite = ui.createBubble({position = cc.p(cardSize.width * 0.8, cardSize.height * 0.8)})
                                tempCard:addChild(tempSprite, 1, 101)
                            end

                            -- 小红点
                            local function dealRedDotVisible(redDotSprite)
                                local redDotData = 0
                                if CalcPrefData:slotHeroCanStep(tempIndex) or
                                        CalcPrefData:havePreferableEquip(tempIndex) or
                                        CalcPrefData:havePrefNewWraith(tempIndex) or
                                        CalcPrefData:havePreferableGem(tempIndex) or
                                        CalcPrefData:havePreferableZhenJue(tempIndex) or
                                        checkSlotIsHasCanStepUpZhenJue(tempIndex) or 
                                        CalcPrefData:havePreferableGodIndiaSmall(tempIndex) or
                                        CalcPrefData:havePreferableGodIndiaBig(tempIndex) then
                                    redDotData = 1
                                end

                                -- 如果已经有宠物小红点了
                                if not tolua.isnull(tempCard:getChildByTag(101)) then
                                    redDotData = 0
                                end

                                redDotSprite:setVisible(redDotData == 1)
                            end
                            local reddotSprite = ui.createBubble({position = cc.p(cardSize.width * 0.8, cardSize.height * 0.8)})
                            tempCard:addChild(reddotSprite)
                            local eventNames = {EventsName.ePropRedDotPrefix .. "16050001", EventsName.eSlotRedDotPrefix .. tostring(tempIndex)}
                            Notification:registerAutoObserver(reddotSprite, dealRedDotVisible, eventNames)
                            dealRedDotVisible(reddotSprite)
                        end
                    else -- 创建空卡槽
                        tempCard:setEmpty(isSelected and {CardShowAttr.eSelected} or {}, "c_92.png")
                        if self.mIsMyself then
                            local cardSize = tempCard:getContentSize()
                            local tempSprite = ui.createGlitterSprite({filename = "c_58.png",
                                position = cc.p(cardSize.width / 2, cardSize.height / 2), parent = tempCard})
                        end
                    end
                else -- 卡槽未开启
                    local tempAttrCtrs = tempCard:setEmpty({CardShowAttr.eName}, "c_92.png", "c_99.png")
                    local tempItem = AttrtreeSlotRelation.items[tempIndex + slotStarIndexIncr]
                    local tempCount = tempItem and tempItem.needAttrTreeID or 1000
                    local tempStr = string.format(TR("悟道%d次开启"), tempCount)
                    local tempLabel = tempAttrCtrs[CardShowAttr.eName].label
                    if tempLabel then
                        tempLabel:setString(tempStr)
                        local tempSize = tempCard:getContentSize()
                        tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.65))
                        tempLabel:setMaxLineWidth(90)
                    end
                end
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            local tempIndex = selectIndex + 1
            -- 如果和原来的值相同则直接返回
            if self.mSelectedIndex == tempIndex then
                return
            end
            if self.mFormationInfo.slotCount ~= tempIndex then -- 不是小伙伴
                if not self:slotIsOpen(tempIndex) then
                    self.mSmallSliderView:setSelectItemIndex(self.mSelectedIndex - 1)
                    return
                end
            end

            self.mSelectedIndex = tempIndex
            self.mBigSliderView:setSelectItemIndex(selectIndex, true)
            -- 刷新页面数据
            self:refreshOnSelItemChanged()

            self:playSlotHeroEffect()
        end,
    })

    self.mSmallSliderView:setPosition(cc.p(self.mSmallHeroBgSize.width / 2, (self.mSmallHeroBgSize.height - embattleHeight) /2 + 5))
    self.mSmallHeroListBgSprite:addChild(self.mSmallSliderView)
end

--- 创建主将大卡列表
function PlayerFormationLayer:createBigHeroView()
    -- 宠物有没有开启
    local isPetOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.ePet)
    local isPetOpenInServer = NetworkResData:moduleIsOpenInServer(ModuleSub.ePet)

    -- 显示上阵学员全身像显示区域的node
    local heroInfoNode = cc.Node:create()
    heroInfoNode:setPosition(cc.p(0, 5))
    self.mSlotNode:addChild(heroInfoNode)

    -- 学员像的显示大小
    local itemSize = ui.getImageSize("c_88.png")
    itemSize.height = itemSize.height + 80

    -- 创建未加载数据时的背景
    local bigSliderBgSprite = cc.Sprite:create("c_88.png")
    bigSliderBgSprite:setPosition(cc.p(self.mBigHeroBgSize.width / 2, self.mBigHeroBgSize.height - itemSize.height / 2))
    heroInfoNode:addChild(bigSliderBgSprite)

    -- 创建学员全身像SliderTableView列表
    self.mBigSliderView = require("Common.SliderTableView").new({
        width               = itemSize.width,
        height              = itemSize.height,
        isVertical          = false,
        selectIndex         = self.mSelectedIndex - 1,
        selItemOnMiddle     = true,
        disableOutsideClick = true,
        needInertia         = false,
        preloadItems        = false,
        itemCountOfSlider   = function(sliderView)
            return self.mFormationInfo.slotCount
        end,
        itemSizeOfSlider    = function(sliderView)
            return itemSize.width, itemSize.height
        end,
        sliderItemAtIndex   = function(sliderView, itemNode, index, isSelected)
            local tempIndex = index + 1
            if not itemNode or tempIndex == self.mFormationInfo.slotCount then  -- 小伙伴
                return
            end

            local tempHero = {Id = 0, HeroModelId = -1}
            if self:slotIsOpen(tempIndex) then
                if self:slotHaveHero(tempIndex) then   -- 卡槽有学员则显示学员的造型
                    local tempSlot = self.mFormationInfo.SlotInfos[tempIndex]
                    local tempHeroNode = require("Common.CardNode").new({
                        isBigCard      = true,
                        isTouchEnabled = true,
                    })
                    tempHeroNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                    itemNode:addChild(tempHeroNode)

                    local tempList = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality, 
                    CardShowAttr.eHeroRace, CardShowAttr.eStar, CardShowAttr.eRebirth, CardShowAttr.eDemon}   --

                    local cardAttrControl = {}

                    if self.mIsMyself then
                        local tempHero = NetworkResData:getHero(self.mFormationInfo.SlotInfos[tempIndex].HeroId)
                        if not tempHero and tempSlot and tempSlot.HeroModelId and tempSlot.HeroModelId > 0 then
                            tempHero = tempSlot.Hero or {
                                Id = tempSlot.HeroId,
                                HeroModelId = tempSlot.HeroModelId,
                                Lv = (tempIndex == 1 and self.mFormationInfo.PlayerInfo and self.mFormationInfo.PlayerInfo.Lv) or 1,
                                Step = 0,
                            }
                        end
                        if tempIndex == 1 then  -- 主角卡槽
                            local tempInfo = self.mFormationInfo.PlayerInfo
                            cardAttrControl = tempHeroNode:setHero(tempHero, tempList, true, tempInfo.Name, tempInfo.FashionModelId)
                        else
                            cardAttrControl = tempHeroNode:setHero(tempHero, tempList)
                        end
                    else
                        local pLv = (self.mFormationInfo.PlayerInfo and tonumber(self.mFormationInfo.PlayerInfo.Lv)) or 1
                        if pLv <= 0 then pLv = 1 end
                        local rawHero = tempSlot.Hero
                        local resolvedLv = (rawHero and tonumber(rawHero.Lv)) or tonumber(tempSlot.Lv) or 0
                        if resolvedLv <= 0 then resolvedLv = pLv end
                        local displayHero = rawHero or {
                            Id = tempSlot.HeroId,
                            HeroModelId = tempSlot.HeroModelId,
                            Lv = resolvedLv,
                            Step = tonumber(tempSlot.Step) or 0,
                        }
                        if (tonumber(displayHero.Lv) or 0) <= 0 then
                            displayHero.Lv = resolvedLv
                        end
                        if tempIndex == 1 then  -- 主角卡槽
                            local tempInfo = self.mFormationInfo.PlayerInfo
                            cardAttrControl = tempHeroNode:setHero(displayHero, tempList,
                                true, tempInfo.Name, tempInfo.FashionModelId)
                        else
                            cardAttrControl = tempHeroNode:setHero(displayHero, tempList)
                        end
                    end
                    local cardSize = tempHeroNode:getContentSize()
                    if cardAttrControl then
                        -- 重新设置资质的显示位置
                        local tempLabel = cardAttrControl[CardShowAttr.eQuality] and cardAttrControl[CardShowAttr.eQuality].label or nil
                        if tempLabel then
                            tempLabel:setPosition(cc.p(cardSize.width * 0.5, cardSize.height * 0.9))
                        end
                    end

                    if isPetOpen and isPetOpenInServer then
                        local card = require("Common.CardNode").new({
                            isBigCard       = false, 
                            isTouchEnabled  = true
                        })
                        card:setPosition(cc.p(cardSize.width * 0.2, cardSize.height * 0.3))
                        tempHeroNode:addChild(card, 100)

                        -- 创建宠物
                        if tempSlot.Pet and next(tempSlot.Pet)~=nil then
                            card.setPet(card, tempSlot.Pet, {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eLayer})

                            card:setClickCallback(function()
                                local layer = require("Pet.PetDetailViewLayer").new({
                                    Id            = self.mIsMyself and tempSlot.Pet.Id,    -- 自己传id
                                    petInfo       = (not self.mIsMyself) and tempSlot.Pet, -- 他人传详情
                                    needUpBtn     = self.mIsMyself,
                                    needTalentBtn = self.mIsMyself,
                                    needSkillBtn  = self.mIsMyself,
                                    needRepBtn    = self.mIsMyself,
                                    RepFunc       = handler(self, self.choicePet),
                                    closeCallback = function()
                                        if self.mIsMyself then
                                            self.mBigSliderView:reloadData()
                                            self:refreshOnSelItemChanged()
                                        end
                                    end
                                })
                                self:addChild(layer)
                            end)

                            if self.mIsMyself then
                                -- 宠物是不是可以进阶 小红点
                                if CalcPrefData:slotPetCanStep(tempIndex) then
                                    local tempSprite = ui.createBubble({position = cc.p(card:getContentSize().width * 0.8, card:getContentSize().height * 0.8)})
                                    card:addChild(tempSprite)
                                end
                            end
                        elseif self.mIsMyself then
                            card:setEmpty({}, "c_92.png")
                            local scardSize  = card:getContentSize()
                            local tempSprite = ui.createGlitterSprite({filename = "c_58.png",
                                position = cc.p(scardSize.width / 2, scardSize.height / 2), parent = card})
                        
                            card:setClickCallback(function()
                                -- 宠物选择列表
                                self:choicePet()
                                end)
                        end
                    end
                elseif self.mIsMyself then   -- 创建空卡槽
                    local tempHeroNode = require("Common.CardNode").new({
                        isBigCard = true,
                        isTouchEnabled = true,
                        onClickCallback = function(cardNode, data)
                            --- 新手引导逻辑
                            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                            if eventId == 108  -- 箭头指向一号位的“点击上阵”区域
                                    or eventId == 134 then-- 箭头指向二号位的“点击上阵”区域
                                self:nextStep(eventId)
                            end
                            --- 新手引导逻辑结束

                            self:choiceHero()
                        end
                    })
                    tempHeroNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
                    itemNode:addChild(tempHeroNode)
                    tempHeroNode:setEmpty({}, "c_88.png", "dw_12.png")
                end
            end

            if bigSliderBgSprite then
                heroInfoNode:removeChild(bigSliderBgSprite)
                bigSliderBgSprite = nil
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)
            local tempIndex = selectIndex + 1
            -- 如果和原来的值相同则直接返回
            if (self.mSelectedIndex == tempIndex) then
                return
            end
            if self.mFormationInfo.slotCount ~= tempIndex then -- 不是小伙伴
                if not self:slotIsOpen(tempIndex) then
                    self.mBigSliderView:setSelectItemIndex(self.mSelectedIndex - 1)
                    return
                end
            end

            self.mSelectedIndex = tempIndex
            self.mSmallSliderView:setSelectItemIndex(selectIndex)
            -- 刷新页面数据
            self:refreshOnSelItemChanged()

            self:playSlotHeroEffect()
        end
    })
    self.mBigSliderView:setPosition(cc.p(self.mBigHeroBgSize.width / 2, self.mBigHeroBgSize.height - itemSize.height / 2))
    heroInfoNode:addChild(self.mBigSliderView)

    -- 显示战力值
    self.mFAPLabel = ui.newLabel({
        text        = string.format(TR("战力:%d"), 0),
        font        = _FONT_TITLE,
        size        = 24,
        color       = ColorList.ccGold,
        needOutLine = true,
        outlineColor = cc.c3b(150, 0, 0),
        outlineSize = 2,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_VALIGN_CENTER,
        x           = self.mBigHeroBgSize.width * 0.5,
        y           = self.mBigHeroBgSize.height * 0.28,
    })
    heroInfoNode:addChild(self.mFAPLabel)

    -- 创建战、攻、防、血属性
    local slotAttrType = {
        eFAP = 1,   -- 战
        eAP = 2,    -- 攻
        eDEF = 3,   -- 防
        eHP = 4,    -- 血
    }
    local tempSize = ui.getImageSize("c_12.png")
    local attrList = {
        {
            type = slotAttrType.eFAP,
            name = TR("先"),
            imageName = "c_21.png",
        },
        {
            type = slotAttrType.eAP,
            name = TR("攻"),
            imageName = "c_22.png",
        },
        {
            type = slotAttrType.eDEF,
            name = TR("防"),
            imageName = "c_23.png",
        },
        {
            type = slotAttrType.eHP,
            name = TR("血"),
            imageName = "c_24.png",
        }
    }
    for index, item in pairs(attrList) do
        local posX = ((index - 1) % 2) * self.mBigHeroBgSize.width * 0.5 + tempSize.width * 0.5
        local tempCount = math.floor((#attrList - index) / 2)
        local posY = (tempCount + 1) * (tempSize.height + 8) - 20

        -- 创建显示属性的背景
        local tempBgSprite = cc.Sprite:create("c_12.png")
        tempBgSprite:setPosition(cc.p(posX, posY))
        heroInfoNode:addChild(tempBgSprite)

        -- 创建属性的标识和名字
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = item.imageName,   -- 背景图片的文件名
            labelStr    = item.name,       -- 需要显示的字符串
            fontSize    = 18,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_PANGWA,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 58,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = ColorList.ccWhite,  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 0.88,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true,                  -- 是否需要阴影
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(0, tempSize.height / 2))
        tempBgSprite:addChild(tempSprite)

        -- 值
        tempLabel = ui.newLabel({
            text        = "",                          -- 显示的内容
            font        = _FONT_PANGWA,                -- 显示的字体, 默认为 _FONT_DEFAULT
            needOutLine = true,
            size        = 17,                          -- 显示字体的大小,默认为24号字
            color       = cc.c3b(0xF5, 0xC5, 0x35),   -- 显示的颜色，默认为 ColorList.ccWhite
            align       = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign      = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x           = 76,           -- x坐标， 默认为0
            y           = tempSize.height / 2,            -- y坐标，默认为0
            dimensions  = cc.size(90, 34),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(tempLabel)

        if item.type == slotAttrType.eFAP then
            self.mSlotFAPLabel = tempLabel
        elseif item.type == slotAttrType.eAP then
            self.mSlotAPLabel = tempLabel
        elseif item.type == slotAttrType.eDEF then
            self.mSlotDEFLabel = tempLabel
        elseif item.type == slotAttrType.eHP then
            self.mSlotHPLabel = tempLabel
        end
    end
end

--- 刷新tab 导航按钮的小红点
function PlayerFormationLayer:refreshTabButtonBubble()
    if self.mDetailView and self.mIsMyself and self.mSelectedIndex < self.mFormationInfo.slotCount then
        local slotId = self.mSelectedIndex
        -- 人物页签
        if CalcPrefData:slotHeroCanStep(slotId) then
            self.mDetailView:setBubbleNumber(self.RightPageType.eHero, 0)
        else
            self.mDetailView:setBubbleNumber(self.RightPageType.eHero, -1)
        end
        -- 装备页签
        if CalcPrefData:havePreferableEquip(slotId) 
            or CalcPrefData:getSlotEquipCanStep(slotId) 
            or CalcPrefData:havePreferableGodIndiaSmall(slotId) 
            or CalcPrefData:havePreferableGodIndiaBig(slotId) then
            self.mDetailView:setBubbleNumber(self.RightPageType.eEquipment, 0)
        else
            self.mDetailView:setBubbleNumber(self.RightPageType.eEquipment, -1)
        end

        -- 新妖灵页签
        if CalcPrefData:havePrefNewWraith(slotId) then
            self.mDetailView:setBubbleNumber(self.RightPageType.eNewWraith, 0)
        else
            self.mDetailView:setBubbleNumber(self.RightPageType.eNewWraith, -1)
        end

        -- 宝石标签
        if CalcPrefData:havePreferableGem(slotId) then
            self.mDetailView:setBubbleNumber(self.RightPageType.eGem, 0)
        else
            self.mDetailView:setBubbleNumber(self.RightPageType.eGem, -1)
        end

        -- 阵决标签
        if CalcPrefData:havePreferableZhenJue(slotId) or checkSlotIsHasCanStepUpZhenJue(slotId) then
            self.mDetailView:setBubbleNumber(self.RightPageType.eZhenjue, 0)
        else
            self.mDetailView:setBubbleNumber(self.RightPageType.eZhenjue, -1)
        end
    end
end

--- 创建卡槽详细信息区域的控件
function PlayerFormationLayer:createSlotDetailView()
    -- 卡槽详细数据的背景
    self.mDetaiBgSprite = cc.Sprite:create("c_27.png")
    self.mDetaiBgSprite:setAnchorPoint(cc.p(0, 0))
    self.mDetaiBgSprite:setPosition(cc.p(self.mBigHeroBgSize.width + 10, 0))
    self.mSlotNode:addChild(self.mDetaiBgSprite)

    --
    local tabList = {{text = TR("人物"), tag = self.RightPageType.eHero, x = self.mSoltCellSize.width * 0.02, y = self.mSoltCellSize.height},
            {text = TR("装备"), tag = self.RightPageType.eEquipment, x = self.mSoltCellSize.width * 0.27, y = self.mSoltCellSize.height}}

    if NetworkResData:modulePlayerIsOpen(ModuleSub.eGem) then
        if NetworkResData:moduleIsOpenInServer(ModuleSub.eGem) then
            table.insert(tabList, {
                text = TR("灵石"), 
                tag  = self.RightPageType.eGem, 
                x    = self.mSoltCellSize.width * 0.52, 
                y    = self.mSoltCellSize.height})
        end
    end

    if NetworkResData:moduleIsOpenInServer(ModuleSub.eZhenjue) then
        local isOpen,ret = NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjue)
        if isOpen then
            table.insert(tabList, {
                text = TR("妖魂"), 
                tag  = self.RightPageType.eZhenjue, 
                x    = self.mSoltCellSize.width * 0.77, 
                y    = self.mSoltCellSize.height})
        end
    end

    --if NetworkResData:modulePlayerIsOpen(ModuleSub.eLianti) and self.mIsMyself then
    --    --炼体
    --    table.insert(tabList, {text = TR("炼体"), tag = ModuleSub.eLianti, x = self.mSoltCellSize.width * 0.77, y = self.mSoltCellSize.height})
    --end

    local TabView = require("Common.TabView")
    self.mDetailView = TabView.new({
        normalImage     = "c_10.png",
        selectedImage   = "c_9.png",
        disabledImage   = "c_10.png",
        default         = self.mCurrRightPageType,
        tabList         = tabList,    -- 需要显示tab 按钮的列表
        tabMargin       = 5,              -- tab 按钮间的间隙
        tabPosition     = TabView.eTop, -- tab 按钮相对于cell的位置
        tabAlign        = TabView.eCenter,  -- tab 按钮相对于cell的排列方式
        cellSize        = self.mSoltCellSize,         -- cell 显示区域大小
        cellHandler     = function(parent, index)    -- 属性cell页面的回调
            if self.mSelectedIndex == 0 then
                return
            end

            if index == self.RightPageType.eHero then
                self.mDetaiBgSprite:setVisible(true)
                self:createSlotHero(parent)
            elseif index == self.RightPageType.eEquipment then
                self.mDetaiBgSprite:setVisible(true)
                self:createSlotEquip(parent)

                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then --- 新手引导逻辑 非主引导
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 165  -- 箭头指向“装备”页签
                            or eventId == 184 then -- 箭头指向“装备”页签
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束
            elseif index == self.RightPageType.eNewWraith then
                self.mDetaiBgSprite:setVisible(false)
                self:createSlotNewWraith(parent)
            elseif index == self.RightPageType.eGem then
                --宝石界面
                self.mDetaiBgSprite:setVisible(false)
                self:createSlotGem(parent)
            elseif index == self.RightPageType.eZhenjue then
                -- 阵决
                self.mDetaiBgSprite:setVisible(true)
                self:createZhenjue(parent)
            elseif index == ModuleSub.eLianti then                --创建炼体
                self.mDetaiBgSprite:setVisible(true)
                self:createAwaken(parent)
            end
        end,
        checkChangePageHandler = function(index)
            if self.mActionCreateEnd == false then
                return false
            end

            if index == self.RightPageType.eEquipment then
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquip)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return false
                end
            end

            return true
        end,
        changedHandler= function(toIndex, fromIndex) -- 切换页面的回调
            -- Todo
        end,
    })
    self.mDetailView:setPosition(cc.p(self.mBigHeroBgSize.width + 10, 5))
    self.mSlotNode:addChild(self.mDetailView)

    -- 创建 tabView中tab btn 与 cell之间的分割线
    local tempSprite = ui.newScale9Sprite("c_19.png")
    tempSprite:setContentSize(cc.size(self.mSoltCellSize.width, 7))
    tempSprite:setPosition(cc.p(self.mBigHeroBgSize.width + self.mSoltCellSize.width / 2 + 10, 5 + self.mSoltCellSize.height))
    self.mSlotNode:addChild(tempSprite)
end

--- 获取详细区域页面切换按钮控件
function PlayerFormationLayer:getDetailViewChangePageBtn(rightPageType)
    if not self.mDetailView then
        return
    end

    local btnList = self.mDetailView:getTabs()
    for _, tempBtn in pairs(btnList) do
        if tempBtn:getTag() == rightPageType then
            return tempBtn
        end
    end
end

-- 创建右半页面中Title显示部分。
local function createRightPageTitle(title, pos, parent)
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr = title,
        fontSize = 28,
        color = cc.c3b(0xFF, 0xFF, 0xFF),
        alignType = ui.TEXT_ALIGN_CENTER,
        valignType = ui.TEXT_VALIGN_BOTTOM,
        offsetRateY = 0.4,
        needOutLine = true,
    })
    tempSprite:setPosition(pos)
    parent:addChild(tempSprite)
    tempSprite:setAnchorPoint(cc.p(0.5, 1))
    return tempSprite, tempLabel
end

-- 创建暂无信息显示
local function createNoneInfoLabel(labelSize, pos, parent)
    local tempLabel = ui.newLabel({
        text = TR("暂无信息"),
        size = IntroFontSize,
        color = CCIntroColor,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP,
        x = pos.x,
        y = pos.y,
        dimensions = labelSize,
    })
    tempLabel:setAnchorPoint(cc.p(0, 1))
    parent:addChild(tempLabel)
end


--- 创建卡槽学员信息页面
function PlayerFormationLayer:createSlotHero(parent)
    if not parent then
        return
    end

    self.mActionCreateEnd = false
    parent:stopAllActions()
    parent:removeAllChildren()

    -- 创建分割线
    local function createSplitLine(pos, lineParent)
        if not pos or pos.y > -50 then
            return false
        end

        local lineSprite = cc.Sprite:create("c_19.png")
        lineSprite:setPosition(pos)
        lineParent:addChild(lineSprite)

        return true
    end

    local tempSize = cc.size( self.mSoltCellSize.width * 0.9,  self.mSoltCellSize.height * 0.9)

    -- 学员创建操作按钮
    self:createHeroOptBtn(parent, self.mSoltCellSize)
    local scrollPosY = 20
    if self.mIsMyself then
        tempSize.height = tempSize.height - 64
        scrollPosY = scrollPosY + 64
    end

    -- 创建显示信息的 ScrollView
    local tempScrView = ccui.ScrollView:create()
    tempScrView:setClippingEnabled(true)
    tempScrView:setContentSize(tempSize)
    tempScrView:setPosition(cc.p((self.mSoltCellSize.width - tempSize.width) / 2, scrollPosY));
    tempScrView:setDirection(ccui.ScrollViewDir.vertical);
    parent:addChild(tempScrView)

    -- 滚动页面上显示控件的parent
    local parentNode = ccui.Layout:create()
    parentNode:setPosition(cc.p(0, 0))
    tempScrView:addChild(parentNode)

    parent:runAction(cc.Sequence:create(cc.DelayTime:create(0.1), cc.CallFunc:create(function()
        local _ok, _err = pcall(function()
        if not foundObjInFormationInstance(self) then
            return
        end

        local haveHero = self:slotHaveHero(self.mSelectedIndex)
        local heroModelId = haveHero and self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroModelId or 0
        require("Config.HeroModel")
        local heroModel = haveHero and HeroModel.items[heroModelId]  -- 当前学员模型
        local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
        local hero = tempSlot and tempSlot.Hero or NetworkResData:getHero(tempSlot and tempSlot.HeroId)

        local parentPosY = 0
        local titleBgSize = ui.getImageSize("c_20.png") -- 标题背景的大小
        -- ===================== 攻击技能 ========================\
        local heroModel = haveHero and HeroModel.items[heroModelId]  -- 当前学员模型
        if heroModel then
            createRightPageTitle(TR("攻击技能"), cc.p(tempSize.width / 2, parentPosY), parentNode)
            parentPosY = parentPosY - titleBgSize.height

            -- 是主角,自己
            if self.mIsMyself and self.mSelectedIndex == 1 then
                -- 显示按钮
                local tempBtn = ui.newButton({
                    normalImage = "c_50029.png",
                    position = cc.p(tempSize.width - 60, parentPosY - 30 ),
                    clickAction = function ( ... )
                        self:addChild(require("Formation.StrongFormLayer").new())
                    end,
                })
                tempBtn:setScale(0.8)
                parentNode:addChild(tempBtn)
            end

            -- 添加妖化的特效,能够妖化的学员才显示妖化特效
            local function _demonBuffStr(h)
                local raw = h and h.DemonBuff
                if type(raw) == "table" then
                    local parts = {}
                    for _, v in ipairs(raw) do
                        if v ~= nil and tostring(v) ~= "" then
                            table.insert(parts, tostring(v))
                        end
                    end
                    return table.concat(parts, ",")
                end
                return type(raw) == "string" and raw or ""
            end
            if self.mIsMyself and self.mSelectedIndex > 1 and heroModel.quality >= 15 then
                local tempDemonModel = DemonModel and DemonModel.items and (DemonModel.items[heroModel.valueLv] or DemonModel.items[15])
                if tempDemonModel then
                    -- 显示按钮
                    local tempBtn = ui.newButton({
                        normalImage = "c_150.png",
                        text        = TR("妖化\n特效"),
                        fontSize    = 22,
                        position    = cc.p(tempSize.width * 0.93, parentPosY - 10),
                        clickAction = function ( ... )
                            local needStep = (tempDemonModel[0] and tempDemonModel[0].needHeroStep) or 10
                            if needStep > (hero.Step or 0) then
                                ui.showFlashView({text = string.format(TR("突破+%d,开启妖化特效"), needStep)})
                                return
                            end

                            local tempLayer = require("Formation.DemonBuffSelectedLayer").new(hero, function ( buffIdList )
                                LoadingWait:begin()
                                HttpRequest("Demon", "SelectBuff", {hero.Id, buffIdList}, function ( retVal )
                                    LoadingWait:ends()
                                    if retVal and retVal.Status == 0 then
                                        local newBuffIds = (retVal.Value and retVal.Value.BuffIds) or ""
                                        hero.DemonBuff = newBuffIds
                                        if tempSlot and tempSlot.Hero then
                                            tempSlot.Hero.DemonBuff = newBuffIds
                                        end
                                        NetworkResData:modifyHeroItem(hero)
                                        self:createSlotHero(parent)
                                    end
                                end)
                            end)
                            self:addChild(tempLayer)
                        end,
                    })
                    parentNode:addChild(tempBtn)

                    -- 获取当前妖化等级总共可以选择多少个buff
                    local maxBuffCnt = 0
                    local demonLv = math.min(20, math.max(0, tonumber(hero and hero.DemonLv) or 0))
                    local demonBuffList = hero and DemonBuffModel and DemonBuffModel.items and DemonBuffModel.items[hero.HeroModelId]
                    if demonBuffList then
                        for k, v in pairs(demonBuffList) do
                            if demonLv >= k then
                                maxBuffCnt = maxBuffCnt + 1
                            end
                        end
                    end
                    local demonStepCfg = tempDemonModel[demonLv] or tempDemonModel[20]
                    local selectableMax = demonStepCfg and demonStepCfg.selectableBuffNum or 0
                    maxBuffCnt = math.min(maxBuffCnt, selectableMax)

                    local curBuffStr = _demonBuffStr(hero)
                    local curBuffCnt = curBuffStr ~= "" and #splitStrBySep(curBuffStr, ",") or 0
                    if maxBuffCnt > curBuffCnt then
                        -- 判断是否需要添加小红点
                        local tempBtnSize = tempBtn:getContentSize()
                        local tempRedDotSprite = ui.createBubble({
                            position = cc.p(tempBtnSize.width - 10, tempBtnSize.height - 10)
                        })
                        tempBtn:addChild(tempRedDotSprite)
                    end
                end
            end

            local function createSkillInfo(skillItem, bgImg)
                if not skillItem then
                    return
                end

                -- 显示技能图标和名称
                local tempSprite, tempLabel = ui.createLabelWithBg({
                    bgFilename  = bgImg,   -- 背景图片的文件名
                    labelStr    = skillItem.name,     -- 需要显示的字符串
                    fontSize    = NameFontSize,     -- 字体大小(可选参数), 默认为24
                    fontName    = _FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                    labelWidth  = 300,   --  显示label的宽度(可选参数)，默认为背景图的宽度
                    color       = cc.c3b(0x11, 0x11, 0x11),        --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                    alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                    offsetRate  = 1.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                })
                tempSprite:setPosition(cc.p(10, parentPosY))
                tempSprite:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(tempSprite)
                parentPosY = parentPosY - 40

                tempLabel = ui.newLabel({
                    text    = skillItem.intro,
                    size    = IntroFontSize,
                    color   = cc.c3b(0x11, 0x11, 0x11),
                    font    = _FONT_DEFAULT,
                    align   = ui.TEXT_ALIGN_LEFT,
                    valign  = ui.TEXT_VALIGN_TOP,
                    x       = 55,
                    y       = parentPosY,
                })
                tempLabel:setMaxLineWidth(tempSize.width * 0.88)
                tempLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(tempLabel)

                local tempSize = tempLabel:getContentSize()
                parentPosY = parentPosY - tempSize.height
            end

            local NAID, RAID
            local heroStep = (hero and tonumber(hero.Step)) or 0
            local heroWfColorLv = (hero and tonumber(hero.WarfareColorLv)) or 0
            -- 判断主角是否穿戴时装
            local fashionModelId = self.mFormationInfo.PlayerInfo.FashionModelId
            local fashionModel = (self.mSelectedIndex == 1 and ModelIdIsValid(fashionModelId) and FashionModel and FashionModel.items) and FashionModel.items[fashionModelId] or nil
            if fashionModel then
                NAID, RAID = fashionModel.NAID, fashionModel.RAID
            else
                if hero and hero.DemonFashionModelId and ModelIdIsValid(hero.DemonFashionModelId) then
                    local tempDemonFashionModel = DemonFashionModel and DemonFashionModel.items and DemonFashionModel.items[hero.DemonFashionModelId]
                    if tempDemonFashionModel then
                        NAID = tempDemonFashionModel.NAID
                        RAID = tempDemonFashionModel.RAID
                    end
                end

                --  如果学员没有穿戴时装
                if not NAID or not RAID then
                    local heroTalModel = HeroTalRelation.items[heroModelId] and HeroTalRelation.items[heroModelId][heroStep]
                    local heroTalId = heroTalModel and heroTalModel.TALModelID
                    local talItem = heroTalId and TalModel.items[heroTalId]
        
                    NAID = talItem and (talItem.NAID > 0) and talItem.NAID or heroModel.NAID
                    RAID = talItem and (talItem.RAID > 0) and talItem.RAID or heroModel.RAID
                end
            end

            -- 普通攻击
            if self.mSelectedIndex == 1 or heroWfColorLv <= 0 then
                createSkillInfo(AttackModel.items[NAID], "c_97.png")
            elseif self.mSelectedIndex ~= 1 and heroWfColorLv > 0 then
                local wfModel = WarfareModel.items[heroModel.warfareID]
                if wfModel then
                    local _,color = colorLV2Text(heroWfColorLv)
                    local skillName = string.format("%s({%s}%s%s)",TR("攻击"), color, wfModel.name, ColorList.black)
                    createSkillInfo({name = skillName, intro = heroModel.warfareDes}, "c_97.png")
                else
                    createSkillInfo(AttackModel.items[NAID], "c_97.png")
                end
            end

            -- 技能攻击
            createSkillInfo(AttackModel.items[RAID], "c_98.png")

            if self.mSelectedIndex == 1 and heroWfColorLv > 0 then
                createSkillInfo({name = TR("攻击特效"), intro = heroModel.warfareDes}, "c_97.png")
            end

            -- 非主角才有妖化特效
            local heroDemonBuffStr = _demonBuffStr(hero)
            if self.mSelectedIndex > 1 and hero and heroDemonBuffStr ~= "" then
                local tempHeroBuff = DemonBuffModel and DemonBuffModel.items and DemonBuffModel.items[hero.HeroModelId]
                if tempHeroBuff then
                    local function getBuffInfo( buffId )
                        for k, v in pairs(tempHeroBuff) do
                            if buffId == v.buffID then
                                return v
                            end
                        end
                    end

                    local tempStr = ""
                    for i, v in ipairs(splitStrBySep(heroDemonBuffStr, ",")) do
                        local bInfo = getBuffInfo(tonumber(v))
                        if bInfo and bInfo.buffDes then
                            tempStr = tempStr .. bInfo.buffDes .. "   "
                        end
                    end

                    if tempStr ~= "" then
                        createSkillInfo({name = TR("妖化特效"), intro = tempStr}, "c_50058.png")
                    end
                end
            end
            parentPosY = parentPosY - 15
        end
        titleBgSize.height = titleBgSize.height + 15
        -- =================== 属性详情  ======================
        if heroModel then
            if createSplitLine(cc.p(tempSize.width / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 30
            end

            -- 创建羁绊搭配的标题
            createRightPageTitle(TR("属性详情"), cc.p(tempSize.width / 2, parentPosY), parentNode)
            parentPosY = parentPosY - titleBgSize.height

            local propertyInfo = (tempSlot and tempSlot.Property) or {} -- 属性详情
            local propertyList = {
                {name=TR("攻击"), str="AP"}, {name=TR("防御"), str="DEF"},
                {name=TR("血量"), str="HP"}, {name=nil, str=""},-- 空白填充 排版需要
                {name=TR("先手值"), str="FSP"}, {name=TR("怒气"), str="RP"},
                {name=TR("暴击"), str="CRI"}, {name=TR("抗暴"), str="TEN"},
                {name=TR("命中"), str="HIT"}, {name=TR("闪避"), str="DOD"},
                {name=TR("格挡"), str="BLO"}, {name=TR("必杀"), str="CRId"},
                {name=TR("破击"), str="BOG"}, {name=TR("守护"), str="TEND"},
                {name=TR("伤害加成"), str="DAMADD"}, {name=TR("伤害减免"), str="DAMCUT"},
                {name=TR("伤害加成"), str="DAMADDR"}, {name=TR("伤害减免"), str="DAMCUTR"},
                {name=TR("治疗加成"), str="CP"}, {name=TR("被治疗加成"), str="BCP"},
                {name=TR("治疗加成"), str="CPR"}, {name=TR("被治疗加成"), str="BCPR"},
            }
            for k, property in ipairs(propertyList) do
                local posx = (k-1)%2 * 235 + 24
                local rawVal = propertyInfo[property.str]
                if rawVal == nil and tempSlot and property.str ~= "" then
                    rawVal = tempSlot[property.str]
                end
                local str = tostring(rawVal or 0)

                if property.str == "DAMADDR" or
                    property.str == "DAMCUTR" or
                    property.str == "CPR" or
                    property.str == "BCPR" then
                    str = tostring((tonumber(rawVal) or 0)/100).."%"
                end

                -- 攻 AP
                if property.str == "AP" then
                    if propertyInfo.AP1 then
                        local APValue = (propertyInfo.AP1 or 0) * ((propertyInfo.APR1 or 0) / 10000) + (propertyInfo.AP2 or 0) * ((propertyInfo.APR2 or 0) / 10000 + 1) + (propertyInfo.APAdd or 0)
                        APValue = APValue + (propertyInfo.APHero or 0) * ((propertyInfo.APHeroR or 0) / 10000)
                        str = string.format("%d", APValue)
                    else
                        str = string.format("%d", (tempSlot and tempSlot.AP) or (hero and hero.AP) or 0)
                    end
                end

                -- 防御 DEF
                if property.str == "DEF" then
                    if propertyInfo.DEF1 then
                        local DEFValue = (propertyInfo.DEF1 or 0) * ((propertyInfo.DEFR1 or 0) / 10000) + (propertyInfo.DEF2 or 0) * ((propertyInfo.DEFR2 or 0) / 10000 + 1) + (propertyInfo.DEFAdd or 0)
                        DEFValue = DEFValue + (propertyInfo.APHero or 0) * ((propertyInfo.APHeroR or 0) / 10000)
                        str = string.format("%d", DEFValue)
                    else
                        str = string.format("%d", (tempSlot and tempSlot.DEF) or (hero and hero.DEF) or 0)
                    end
                end

                -- 血 HP
                if property.str == "HP" then
                    if propertyInfo.HP1 then
                        local APValue = (propertyInfo.AP1 or 0) * ((propertyInfo.APR1 or 0) / 10000) + (propertyInfo.AP2 or 0) * ((propertyInfo.APR2 or 0) / 10000 + 1) + (propertyInfo.APAdd or 0)
                        APValue = APValue + (propertyInfo.APHero or 0) * ((propertyInfo.APHeroR or 0) / 10000)
                        local HPValue = (propertyInfo.HP1 or 0) * ((propertyInfo.HPR1 or 0) / 10000) + (propertyInfo.HP2 or 0) * ((propertyInfo.HPR2 or 0) / 10000 + 1) + (propertyInfo.HPAdd or 0)
                        HPValue = HPValue + (propertyInfo.HPHero or 0) * ((propertyInfo.HPHeroR or 0) / 10000)
                        HPValue = HPValue + APValue * ((propertyInfo.APToHPHeroR or 0) / 10000)
                        str = string.format("%d", HPValue)
                    else
                        str = string.format("%d", (tempSlot and tempSlot.HP) or (hero and hero.HP) or 0)
                    end
                end

                local propertyLabel = ui.newLabel({
                    text       = property.name and string.format("{000000}%s:{1F9200}%s", property.name, str) or "",
                    size       = 19,
                    font       = _FONT_DEFAULT,
                    x          = posx,
                    y          = parentPosY,
                })
                propertyLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(propertyLabel)

                parentPosY = parentPosY - (k-1)%2*30
            end

            parentPosY = parentPosY - 20
        end

        -- =================== 羁绊搭配  ======================
        if haveHero then
            if createSplitLine(cc.p(tempSize.width / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 30
            end
            local prInfoList = ConfigFunc:getHeroPrInfos(heroModelId)

            local tempBeginPosY = parentPosY
            -- 羁绊详情按钮的点击事件
            local function prBtnClickAction()
                local tempLayer = require("Formation.HeroPrDetailsLayer").new({
                    heroModelId = heroModelId,
                    slotId = self.mSelectedIndex,
                })
                self:addChild(tempLayer)
            end
            -- 创建羁绊详情按钮
            if self.mIsMyself and self.mSelectedIndex > 1 then
                -- 显示按钮
                local tempBtn = ui.newButton({
                    normalImage = "c_150.png",
                    text        = TR("羁绊\n详情"),
                    fontSize    = 22,
                    position    = cc.p(tempSize.width * 0.93, parentPosY - 20),
                    clickAction = prBtnClickAction,
                })
                parentNode:addChild(tempBtn)
                local tempLabel = tempBtn.mTitleLabel
            end

            -- 创建羁绊搭配的标题
            createRightPageTitle(TR("羁绊搭配"), cc.p(tempSize.width / 2, parentPosY), parentNode)
            parentPosY = parentPosY - titleBgSize.height

            if #prInfoList > 0 then
                for index = 1, #prInfoList do
                    local prNameWidth = 120
                    local havePr = self:slotHavePrMember(self.mSelectedIndex, prInfoList[index])

                    -- 搭配的名称
                    local nameLabel = ui.newLabel({
                        text       = prInfoList[index].name,
                        size       = IntroFontSize,
                        color      = havePr and PrColor or NotPrColor,
                        font       = _FONT_DEFAULT,
                        align      = ui.TEXT_ALIGN_LEFT,
                        valign     = ui.TEXT_VALIGN_TOP,
                        x          = 10,
                        y          = parentPosY,
                        dimensions = cc.size(prNameWidth, 40),
                    })
                    nameLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(nameLabel)

                    -- 和搭配的描述
                    local introLabel = ui.newLabel({
                        text = ConfigFunc:getPrIntro({
                            heroId = tempSlot.HeroId,
                            prModelId = prInfoList[index].ID,
                            slotId = self.mSelectedIndex,
                            formationInfo = self.mFormationInfo,
                        }),
                        size    = IntroFontSize,
                        color   = havePr and PrColor or NotPrColor,
                        font    = _FONT_DEFAULT,
                        align   = ui.TEXT_ALIGN_LEFT,
                        valign  = ui.TEXT_VALIGN_TOP,
                        x       = prNameWidth + 5,
                        y       = parentPosY,
                        --                    dimensions = cc.size(tempSize.width - prNameWidth - 20, 40),
                    })
                    introLabel:setMaxLineWidth(tempSize.width - prNameWidth - 20)
                    introLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(introLabel)

                    parentPosY = parentPosY - introLabel:getContentSize().height - 10
                end
                parentPosY = parentPosY - 20
            else
                createNoneInfoLabel(cc.size(tempSize.width * 0.95, 80), cc.p(10, parentPosY - 10), parentNode)
                parentPosY = parentPosY - 60
            end

            -- 隐藏的羁绊搭配点击按钮
            if self.mIsMyself and self.mSelectedIndex > 1 then
                local tempBtnHeight = tempBeginPosY - parentPosY
                local tempBtn = ui.newButton({
                    normalImage = "c_7.png",
                    size        = cc.size(tempSize.width, tempBtnHeight),
                    position    = cc.p(tempSize.width * 0.5, parentPosY + tempBtnHeight / 2),
                    clickAction = prBtnClickAction,
                })
                parentNode:addChild(tempBtn)
                tempBtn:setOpacity(0)
            end
        end
        -- ======================= 天赋突破 ============================
        if (heroModel) then
            if createSplitLine(cc.p(tempSize.width / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 30
            end
            createRightPageTitle(TR("天赋突破"), cc.p(tempSize.width / 2, parentPosY), parentNode)
            parentPosY = parentPosY - titleBgSize.height
            local heroTals = DeleteTableKey(HeroTalRelation.items[heroModelId])
            if heroTals then
                table.sort(heroTals, function(item1, item2)
                    return item1.step < item2.step
                end)
                for index, item in ipairs(heroTals) do
                    local prNameWidth = 120
                    local isUnlock = ((hero and tonumber(hero.Step)) or 0) >= item.step
                    -- 搭配的名称
                    local nameLabel = ui.newLabel({
                        text = item.TALName,
                        size = IntroFontSize,
                        color = isUnlock and PrColor or NotPrColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_TOP,
                        x = 10,
                        y = parentPosY,
                        dimensions = cc.size(prNameWidth, 40),
                    })
                    nameLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(nameLabel)

                    -- 描述
                    local tempTal = TalModel.items[item.TALModelID]
                    local introLabel = ui.newLabel({
                        text = (tempTal and tempTal.intro) or "",
                        size = IntroFontSize,
                        color = isUnlock and PrColor or NotPrColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_TOP,
                        x = prNameWidth,
                        y = parentPosY,
                        --                    dimensions = cc.size(tempSize.width - prNameWidth, 40),
                    })
                    introLabel:setMaxLineWidth(tempSize.width - prNameWidth - 20)
                    introLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(introLabel)
                    parentPosY = parentPosY - introLabel:getContentSize().height - 10
                    --                parentPosY = parentPosY - 40
                end
                parentPosY = parentPosY - 20
            else
                createNoneInfoLabel(cc.size(tempSize.width * 0.95, 80), cc.p(10, parentPosY - 10), parentNode)
                parentPosY = parentPosY - 60
            end
        end
        -- ================= 学员小传 ======================
        if (heroModel) then
            if createSplitLine(cc.p(tempSize.width / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 30
            end
            createRightPageTitle(TR("人物简介"), cc.p(tempSize.width / 2, parentPosY), parentNode)
            parentPosY = parentPosY - titleBgSize.height
            local introLabel = ui.newLabel({
                text = heroModel.intro,
                size = IntroFontSize,
                color = CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = 10,
                y = parentPosY,
                dimensions = cc.size(tempSize.width * 0.95, 140),
            })
            introLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(introLabel, 1)
            parentPosY = parentPosY - 140
        end

        -- 重新设置parentNode的位置
        parentPosY = parentPosY - 30
        local offset = math.abs(parentPosY)
        parentNode:setPosition(cc.p(0, offset - 15))
        --
        tempScrView:setInnerContainerSize(cc.size(tempSize.width, offset))
        tempScrView:jumpToTop()
        end)
        if not _ok then
            print("[PlayerFormationLayer:createSlotHero] error:", _err)
        end
        self.mActionCreateEnd = true
        end)))
end

--- 创建卡槽装备信息页面
function PlayerFormationLayer:createSlotEquip(parent)
    if parent and parent.removeAllChildren then parent:removeAllChildren() end
    -- 创建卡槽装备列表与装备详细信息的分割线
    local lineSprite = cc.Sprite:create("c_19.png")
    lineSprite:setPosition(cc.p(self.mSoltCellSize.width / 2, self.mSoltCellSize.height * 0.75))
    parent:addChild(lineSprite)

    -- 创建显示装备属性的node
    local equipAttrNode = cc.Node:create()
    equipAttrNode:setPosition(cc.p(0, 0))
    parent:addChild(equipAttrNode)

    -- 创建装备列表
    local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    local equipInfos = {
        {   -- 武器
            resType = ResourcetypeSub.eWeapon,
            equip = tempSlot and tempSlot.Weapon,
            emptyHint = TR("武器"),
        },
        {    -- 头盔
            resType = ResourcetypeSub.eHelmet,
            equip = tempSlot and tempSlot.Helmet,
            emptyHint = TR("头盔"),
        },
        {   -- 项链
            resType = ResourcetypeSub.eNecklace,
            equip = tempSlot and tempSlot.Necklace,
            emptyHint = TR("项链"),
        },
        {   -- 衣服
            resType = ResourcetypeSub.eClothes,
            equip = tempSlot and tempSlot.Clothes,
            emptyHint = TR("衣服"),
        },
        {   -- 兵书
            resType = ResourcetypeSub.eBook,
            equip = tempSlot and tempSlot.Book,
            emptyHint = TR("妖笺"),
        },
        {   -- 坐骑
            resType = ResourcetypeSub.eHorse,
            equip = tempSlot and tempSlot.Horse,
            emptyHint = TR("御驾"),
        },
    }
    local mateStartPosX = self.mSoltCellSize.width * 0.12
    local matePosY = self.mSoltCellSize.height - 70
    local referableEquip = NetworkResData:havePreferableEquip(self.mSelectedIndex)
    for index, item in pairs(equipInfos) do
        local tempPosX = mateStartPosX + (index - 1) * 100

        local tempCard
        tempCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = true,
            onClickCallback = function(cardNode, data)
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)

                self.mCurrEquipType = item.resType
                if self:slotHaveEquip(self.mSelectedIndex, item.resType) then  -- 该卡槽有该类型装备
                    -- 刷新页面
                    self:refreshOnSelItemChanged()

                    --- 新手引导逻辑
                    if eventId == 1232 then  -- 箭头指向武器装备位
                        eventId = 1234  -- 箭头指向“强化”按钮
                        GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, eventId)
                        self:executeGuide()
                    elseif eventId == 1238 then -- 箭头指向头部装备位
                        eventId = 1242
                        GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, eventId)
                        self:executeGuide()
                    else
                        local tempTreasureModelId = NetworkResData:slotHaveGrabDebris(self.mSelectedIndex, item.resType)
                        if NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab) and tempTreasureModelId then
                            self:choiceEquipment(item.resType)
                        end
                    end
                    --- 新手引导逻辑结束
                elseif self:slotHaveHero(self.mSelectedIndex) then
                    --- 新手引导逻辑
                    if eventId == 1232   -- 箭头指向武器装备位
                            or eventId == 1238 then -- 箭头指向头部装备位
                        self:nextStep(eventId)
                    end
                    --- 新手引导逻辑结束
                    self:choiceEquipment(item.resType)
                end
            end,})

        if self:slotHaveEquip(self.mSelectedIndex, item.resType) then  -- 该卡槽有该类型装备
            local cardShowAttr = {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eStep } -- , CardShowAttr.eQuality
            if self.mCurrEquipType == item.resType then
                table.insert(cardShowAttr, CardShowAttr.eSelected)
            end
            if ResourceSubIsEquip(item.resType) then
                local tempEquip = self.mIsMyself and NetworkResData:getEquipment(item.equip.Id) or item.equip
                tempCard:setEquipment(tempEquip, cardShowAttr)
            elseif ResourceSubIsTreasure(item.resType) then
                local tempTreasure = self.mIsMyself and NetworkResData:getTreasure(item.equip.Id) or item.equip
                tempCard:setTreasure(tempTreasure, cardShowAttr)
            end

            local cardSize = tempCard:getContentSize()
            local havePrDebris = false
            if self.mIsMyself and (item.resType == ResourcetypeSub.eBook or item.resType == ResourcetypeSub.eHorse) then
                if NetworkResData:slotHaveGrabDebris(self.mSelectedIndex, item.resType) and
                        NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab) then
                    havePrDebris = true
                    local tempSprite = cc.Sprite:create("c_173.png")
                    tempSprite:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2))
                    tempCard:addChild(tempSprite, 200)
                    tempSprite:setOpacity(100)
                    -- 执行动画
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
                    tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                end
            end

            -- 有更优的装备可以上阵
            if self.mIsMyself and not havePrDebris and referableEquip and referableEquip[item.resType] then
                local tempSprite = cc.Sprite:create("c_152.png")
                tempSprite:setPosition(cc.p(25, cardSize.height - 10))
                tempCard:addChild(tempSprite, 200)
                tempSprite:setOpacity(100)
                -- 执行动画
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
                tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
            end
        else
            local cardShowAttr = (self.mCurrEquipType == item.resType) and {CardShowAttr.eSelected} or {}
            local cardAttrs = tempCard:setEmpty(cardShowAttr, "c_92.png")
            local cardSize = tempCard:getContentSize()
            -- 显示该装备的类型
            local tempLabel = ui.newLabel({
                text = item.emptyHint,
                size = 24,
                color = ColorList.ccWhite,
                font = _FONT_PANGWA,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_BOTTOM,
                x = cardSize.width / 2,
                y = 5,
                dimensions = cc.size(100, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0))
            tempCard:addChild(tempLabel)

            local havePrDebris = false
            if self.mIsMyself and (item.resType == ResourcetypeSub.eBook or item.resType == ResourcetypeSub.eHorse) then
                if NetworkResData:slotHaveGrabDebris(self.mSelectedIndex, item.resType) and
                        NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab) then
                    havePrDebris = true
                    local tempSprite = cc.Sprite:create("c_159.png")
                    tempSprite:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2))
                    tempCard:addChild(tempSprite, 200)
                    tempSprite:setOpacity(100)
                    -- 执行动画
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
                    tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                end
            end

            if self.mIsMyself and not havePrDebris and referableEquip and referableEquip[item.resType] then
                local tempSprite = cc.Sprite:create("c_58.png")
                tempSprite:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2))
                tempCard:addChild(tempSprite)
                tempSprite:setOpacity(100)
                -- 执行动画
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
                tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
            end
        end
        tempCard:setPosition(cc.p(tempPosX, matePosY))
        parent:addChild(tempCard)

        self.mSlotEquipCardList[item.resType] = tempCard
    end
    self:createEquipAttr(equipAttrNode, self.mCurrEquipType)
end

--- 创建当前选中装备的信息
function PlayerFormationLayer:createEquipAttr(parent, equipType)
    if not parent then
        return
    end
    self.mActionCreateEnd = false

    print("PlayerFormationLayer:createEquipAttr")
    self.mCurrEquipType = equipType or self.mCurrEquipType or ResourcetypeSub.eHelmet
    local tempBgSize = cc.size(self.mSoltCellSize.width * 0.9, self.mSoltCellSize.height * 0.7)
    parent:stopAllActions()
    parent:removeAllChildren()

    -- 创建分割线
    local function createSplitLine(pos, lineParent)
        if not pos or pos.y > -50 then
            return false
        end

        local lineSprite = cc.Scale9Sprite:create("c_40.png")
        lineSprite:setContentSize(cc.size(self.mSoltCellSize.width * 0.9, 4))
        lineSprite:setPosition(pos)
        lineParent:addChild(lineSprite)
        return true
    end

    local equipTitleFontSize = 24

    local showEquip = nil -- 记录当前需要显示的装备
    local showTreasure = nil -- 记录当前需要显示的宝物
    local showSlot = nil    -- 当前显示的卡槽
    if (self:slotHaveHero(self.mSelectedIndex)) then
        showSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
        if (self.mCurrEquipType == ResourcetypeSub.eHelmet) then
            if (showSlot.Helmet and IdIsValid(showSlot.Helmet.Id)) then
                showEquip = clone(showSlot.Helmet)
            end
        elseif (self.mCurrEquipType == ResourcetypeSub.eWeapon) then
            if (showSlot.Weapon and IdIsValid(showSlot.Weapon.Id)) then
                showEquip = clone(showSlot.Weapon)
            end
        elseif (self.mCurrEquipType == ResourcetypeSub.eNecklace) then
            if (showSlot.Necklace and IdIsValid(showSlot.Necklace.Id)) then
                showEquip = clone(showSlot.Necklace)
            end
        elseif (self.mCurrEquipType == ResourcetypeSub.eClothes) then
            if (showSlot.Clothes and IdIsValid(showSlot.Clothes.Id)) then
                showEquip = clone(showSlot.Clothes)
            end
        elseif (self.mCurrEquipType == ResourcetypeSub.eBook) then
            if (showSlot.Book and IdIsValid(showSlot.Book.Id)) then
                showTreasure = clone(showSlot.Book)
            end
        elseif (self.mCurrEquipType == ResourcetypeSub.eHorse) then
            if (showSlot.Horse and IdIsValid(showSlot.Horse.Id)) then
                showTreasure = clone(showSlot.Horse)
            end
        end
    end
    -- 创建显示信息的 ScrollView
    local scrViewWidth, scrViewHeight = self.mSoltCellSize.width - 30, self.mSoltCellSize.height * 0.7
    local scrollPosY = 20
    if self.mIsMyself then
        scrViewHeight = scrViewHeight - 50
        scrollPosY = scrollPosY + 50
    end
    local tempScrView = ccui.ScrollView:create()
    tempScrView:setContentSize(cc.size(scrViewWidth, scrViewHeight))
    tempScrView:setPosition(cc.p(15, scrollPosY))
    tempScrView:setDirection(ccui.ScrollViewDir.vertical);
    parent:addChild(tempScrView)

    -- 滚动页面上显示控件的parent
    local parentNode = cc.Layer:create()
    parentNode:setPosition(cc.p(0, 0))
    tempScrView:addChild(parentNode)

    local playerInfo = self.mFormationInfo.PlayerInfo or NetworkResData:getPlayerInfo()

    local parentPosY = 0
    local attrStartPosX = 70
    local titleStartPosX = 40

    if  self.mIsMyself then
        -- 创建一键装备按钮
        local tempBtn = self:createOneKeyReplace()
        if tempBtn then
            tempBtn:setPosition(cc.p(scrViewWidth - 50, parentPosY - 40))
            parentNode:addChild(tempBtn)
        end

        -- 创建一键强化装备
        tempBtn = self:createOneKeyEquipLvUp()
        if tempBtn then
            tempBtn:setPosition(cc.p(scrViewWidth - 50, parentPosY - 170))
            parentNode:addChild(tempBtn)
        end
    end
    -- 创建该页面的操作按钮
    if  self.mIsMyself then
        self:createEquipOptBtn(parent, self.mSoltCellSize, self.mCurrEquipType, showTreasure or showEquip)
    end

    -- 获取该卡槽上装备模型id列表
    local function getSlotEquipIds()
        showSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
        local ret = {}
        if (showSlot.Helmet and IdIsValid(showSlot.Helmet.Id)) then
            ret[showSlot.Helmet.EquipModelId] = showSlot.Helmet.Id
        end
        if (showSlot.Weapon and IdIsValid(showSlot.Weapon.Id)) then
            ret[showSlot.Weapon.EquipModelId] = showSlot.Weapon.Id
        end
        if (showSlot.Necklace and IdIsValid(showSlot.Necklace.Id)) then
            ret[showSlot.Necklace.EquipModelId] = showSlot.Necklace.Id
        end
        if (showSlot.Clothes and IdIsValid(showSlot.Clothes.Id)) then
            ret[showSlot.Clothes.EquipModelId] = showSlot.Clothes.Id
        end
        if (showSlot.Book and IdIsValid(showSlot.Book.Id)) then
            ret[showSlot.Book.TreasureModelId] = showSlot.Book.Id
        end
        if (showSlot.Horse and IdIsValid(showSlot.Horse.Id)) then
            ret[showSlot.Horse.TreasureModelId] = showSlot.Horse.Id
        end

        return ret
    end

    -- 创建显示装备属性, 返回显示高度
    local function createShowEquip(infoList, begPosX, begPosY, color)
        local tempWidth = 150
        for index, item in pairs(infoList) do
            local tempStr = color and string.format("%s:%s", item.name, item.value) or
                    string.format("%s:{1F9200}%s", item.name, item.value)
            local tempLabel =  ui.newLabel({
                text = tempStr,
                size = IntroFontSize,
                color = color or CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_CENTER,
                x = begPosX + math.mod(index - 1, 3) * tempWidth,
                y = begPosY - math.floor((index - 1) / 3) * 30,
                -- dimensions = cc.size(tempWidth, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
        end
        return  math.ceil(#infoList / 3) * 30
    end

    -- 创建装备
    local function createEquipLayer()
        require("Config.EquipModel")
        local tempModel = EquipModel.items[showEquip.EquipModelId]
        local colorLv = getColorLvByQuality(tempModel and tempModel.quality or 1)
        -- ========================= 装备卡牌、名称、星级、基本属性 ==========================
        -- 卡牌
        local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false, })
        parentNode:addChild(tempCard)
        local cardAttrControl = tempCard:setEquipment({Id = showEquip.Id,
            EquipModelId = showEquip.EquipModelId, type = equipType},
            {CardShowAttr.eBorder, CardShowAttr.eStar}) -- , CardShowAttr.eStar

        local cardSize = tempCard:getContentSize()

        tempCard:setPosition(cc.p(60, parentPosY - cardSize.height / 2 - 10))

        -- 名称
        local tempName = tempModel and (tempModel.equipGroupID > 0 and (TR("[套装]") .. tempModel.name) or tempModel.name) or ""
        local nameLabel = ui.newLabel({
            text = tempName,
            size = 24,
            color = GetColorByQuality(tempModel and tempModel.quality or 1, 1),
            font = _FONT_PANGWA,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            x = attrStartPosX + 70,
            y = parentPosY - 10,
        })
        nameLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(nameLabel)

        -- 星级
        local tempNode = cardAttrControl[CardShowAttr.eStar] and cardAttrControl[CardShowAttr.eStar].node or nil
        if tempNode then
            tempNode:setPosition(nameLabel:getContentSize().width + attrStartPosX + 120, 70)
        end

        -- 基本属性
        local baseAtrrs = {
            --{name = TR("资质"), value = string.format("%d", tempModel and tempModel.quality or 1)},
            {name = TR("等级"), value = string.format("%d / %d", showEquip.Lv, playerInfo.Lv * 2)},
            {name = TR("品级"), value = ConfigFunc:getEquipItemLv(showEquip.EquipModelId, showEquip.Step),},
        }
        createShowEquip(baseAtrrs, attrStartPosX + 70, parentPosY - 45)
        parentPosY = parentPosY - 40
        baseAtrrs = {}
        local tempAP = tempModel and (tempModel.AP + tempModel.APUP * showEquip.Lv) or 0
        if tempAP > 0 then
            table.insert(baseAtrrs, {name = TR("攻击"), value = tonumber(tempAP)})
        end
        local tempDEF = tempModel and (tempModel.DEF + tempModel.DEFUP * showEquip.Lv) or 0
        if tempDEF > 0 then
            table.insert(baseAtrrs, {name = TR("防御"), value = tonumber(tempDEF)})
        end
        local tempHP = tempModel and (tempModel.HP + tempModel.HPUP * showEquip.Lv) or 0
        if tempHP > 0 then
            table.insert(baseAtrrs, {name = TR("血量"), value = tonumber(tempHP)})
        end
        if tempModel then -- 三级属性
            -- "命中", "闪避", "暴击", "抗暴", "格挡", "破击", "必杀", "守护"
            local attrNameList = {"HIT", "DOD", "CRI", "TEN", "BLO", "BOG", "CRID", "TEND" }
            for _, item in ipairs(attrNameList) do
                if tempModel[item] and tempModel[item] > 0 then
                    local tempName = FightattrName[ConfigFunc:getFightAttrEnumByName(item)]
                    table.insert(baseAtrrs, {name = tempName, value = string.format("+%s%%", floatToStr(tempModel[item]))})
                end
            end
        end

        local tempHeight = createShowEquip(baseAtrrs, attrStartPosX + 70, parentPosY - 45)
        parentPosY = parentPosY - tempHeight - 50

        -- 分割线
        if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
            parentPosY = parentPosY - 10
        end
        -- ====================== 与主角搭配属性 ======================
        local tempList = {}
        if tempModel.APRHero > 0 then
            table.insert(tempList, {name = TR("攻击"), value = string.format("+%s%%", floatToStr(tempModel.APRHero / 100))})
        end
        if tempModel.DEFRHero > 0 then
            table.insert(tempList, {name = TR("防御"), value = string.format("+%s%%", floatToStr(tempModel.DEFRHero / 100))})
        end
        if tempModel.HPRHero > 0 then
            table.insert(tempList, {name = TR("血量"), value = string.format("+%s%%", floatToStr(tempModel.HPRHero / 100))})
        end
        if #tempList > 0 then
            local tempLabel = ui.newLabel({
                text = TR("与主角搭配"),
                size = equipTitleFontSize,
                color = CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = titleStartPosX,
                y = parentPosY - 10,
                dimensions = cc.size(150, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
            parentPosY = parentPosY - 40

            local tempHeight = createShowEquip(tempList, attrStartPosX, parentPosY, (self.mSelectedIndex ~= 1) and NotPrColor or nil)
            parentPosY = parentPosY - tempHeight

            -- 分割线
            if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 10
            end
        end

        -- ====================== 进阶属性 ======================
        local tempList = ConfigFunc:getEquipStepViewItem(showEquip.EquipModelId, showEquip.Step)
        if #tempList > 0 then
            local tempLabel = ui.newLabel({
                text = TR("进阶属性"),
                size = equipTitleFontSize,
                color = CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = titleStartPosX,
                y = parentPosY - 10,
                dimensions = cc.size(150, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
            parentPosY = parentPosY - 40

            local tempHeight = createShowEquip(tempList, attrStartPosX, parentPosY)
            parentPosY = parentPosY - tempHeight

            -- 分割线
            if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 10
            end
        end

        -- ==================== 套装属性 ===========================
        if colorLv >= 1 then
            local tempSlotEquipIds = getSlotEquipIds()
            local groupModelIds= ConfigFunc:getGroupModelIds(tempModel and tempModel.ID, showEquip.Id, tempSlotEquipIds)
            if #groupModelIds > 0 then
                local tempLabel = ui.newLabel({
                    text = TR("套装属性"),
                    size = equipTitleFontSize,
                    color = CCIntroColor,
                    font = _FONT_DEFAULT,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_TOP,
                    x = titleStartPosX,
                    y = parentPosY - 10,
                    dimensions = cc.size(150, 40),
                })
                tempLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(tempLabel)
                parentPosY = parentPosY - 40

                -- 当前卡槽上拥有的装备
                local tempSlotEqups = self:getSlotEquip()
                local haveGroupCount = 0
                for index, item in pairs(groupModelIds) do
                    local nameColor = PrColor
                    if not tempSlotEqups[item] then
                        nameColor = ccc3(0x4E, 0x4E, 0x4E)
                    else
                        haveGroupCount = haveGroupCount + 1
                    end
                    require("Config.EquipModel")
                    local tempName = EquipModel.items[item].name
                    local tempLabel = ui.newLabel({
                        text = tempName,
                        size = IntroFontSize,
                        color = nameColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_CENTER,
                        x = attrStartPosX + math.mod(index - 1, 2) * 150,
                        y = parentPosY - 20 - math.floor((index - 1) / 2) * 40,
                        dimensions = cc.size(150, 40),
                    })
                    tempLabel:setAnchorPoint(cc.p(0, 0.5))
                    parentNode:addChild(tempLabel)
                end
                parentPosY = parentPosY - math.ceil(#groupModelIds / 2 ) * 45
                -- 拥有套装个数，属性加成描述
                local tempGroupViewList = ConfigFunc:getEquipGroupIntro(tempModel and tempModel.equipGroupID or 0, "   ")
                for _, item in ipairs(tempGroupViewList) do
                    -- 名称
                    local nameLabel = ui.newLabel({
                        text = string.format(TR("装备%d件"), item.needNum),
                        size = IntroFontSize,
                        color = haveGroupCount < item.needNum and NotPrColor or PrColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_TOP,
                        x = attrStartPosX,
                        y = parentPosY,
                        dimensions = cc.size(150, 40),
                    })
                    nameLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(nameLabel)

                    -- 描述
                    if #item.introList > 3 then -- 超过3个属性需要换行
                        table.insert(item.introList, 4, "\n")
                    end
                    local introLabel = ui.newLabel({
                        text = table.concat(item.introList, ""),
                        size = IntroFontSize,
                        color = haveGroupCount < item.needNum and NotPrColor or PrColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_TOP,
                        x = attrStartPosX + 150,
                        y = parentPosY,
                    })
                    introLabel:setMaxLineWidth(scrViewWidth * 0.7)
                    introLabel:setAnchorPoint(cc.p(0, 1))
                    parentNode:addChild(introLabel)

                    parentPosY = parentPosY - introLabel:getContentSize().height - 10
                end

                -- 分割线
                if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
                    parentPosY = parentPosY - 10
                end
            end
        end
        -- ========================== 装备介绍 ============================
        local tempLabel = ui.newLabel({
            text = TR("装备简介"),
            size = equipTitleFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = titleStartPosX,
            y = parentPosY - 10,
            dimensions = cc.size(150, 40),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)
        parentPosY = parentPosY - 40
        --
        local tempStr = tempModel and tempModel.intro or ""
        tempLabel = ui.newLabel({
            text = tempStr, -- string.format("        %s", tempStr),
            size = IntroFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = attrStartPosX,
            y = parentPosY - 5,
            dimensions = cc.size(scrViewWidth * 0.78, 140),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)
        parentPosY = parentPosY - 150
    end

    -- 创建宝物
    local function createTreasureLayer()

        local tempModel = TreasureModel.items[showTreasure.TreasureModelId]
        local tempLvModel = ConfigFunc:getTreasureLvItem(showTreasure.TreasureModelId, showTreasure.Lv)
        -- ========================= 宝物 卡牌、名称、星级、基本属性 ==========================
        -- 卡牌
        local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false, })
        parentNode:addChild(tempCard)
        local cardAttrControl = tempCard:setTreasure({Id = showTreasure.Id,
            TreasureModelId = showTreasure.TreasureModelId},
            {CardShowAttr.eBorder, CardShowAttr.eStar})
        local cardSize = tempCard:getContentSize()
        tempCard:setPosition(cc.p(60, parentPosY - cardSize.height / 2 - 10))
        -- 星级
        local tempNode = cardAttrControl[CardShowAttr.eStar] and cardAttrControl[CardShowAttr.eStar].node or nil
        if tempNode then
            tempNode:setPosition(350, 70)
        end
        -- 名称
        local nameLabel = ui.newLabel({
            text = tempModel and tempModel.name or TR("未知"),
            size = 24,
            color = GetColorByQuality(tempModel and tempModel.quality or 1, 1),
            font = _FONT_PANGWA,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            x = attrStartPosX + 70,
            y = parentPosY - 10,
            dimensions = cc.size(200, 40),
        })
        nameLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(nameLabel)
        -- 基本属性
        local baseAtrrs = {
            {name = TR("资质"), value = string.format("%d", tempModel and tempModel.quality or 1)},
            {name = TR("等级"), value = string.format("%d / %d", showTreasure.Lv, tempModel.maxLV)},
        }
        createShowEquip(baseAtrrs, attrStartPosX + 70, parentPosY - 45)
        parentPosY = parentPosY - 40
        baseAtrrs =  ConfigFunc:getTreasureBaseViewItem(showTreasure.TreasureModelId, showTreasure.Lv)
        createShowEquip(baseAtrrs, attrStartPosX + 70, parentPosY - 45)
        parentPosY = parentPosY - 40 - math.ceil(#baseAtrrs / 3) * 35

        -- 分割线
        if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
            parentPosY = parentPosY - 10
        end
        -- ====================== 精炼属性 =========================
        if tempModel and tempModel.maxStep > 0 then
            local tempLabel = ui.newLabel({
                text        = TR("进阶属性"),
                size        = equipTitleFontSize,
                color       = CCIntroColor,
                font        = _FONT_DEFAULT,
                align       = ui.TEXT_ALIGN_LEFT,
                valign      = ui.TEXT_VALIGN_TOP,
                x           = titleStartPosX,
                y           = parentPosY - 10,
                dimensions  = cc.size(150, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
            parentPosY = parentPosY - 40

            local stepScale = 0.9 -- 显示宝物进阶的图缩放比例
            local stepSize = ui.getImageSize("dz_8.png")
            stepSize.width = stepSize.width * stepScale
            stepSize.height = stepSize.height * stepScale

            local rowCnt = math.ceil(tempModel.maxStep / 10)
            local step = 1
            for row = 1, rowCnt do
                if row <= 2 then
                    for col = 1, math.min(tempModel.maxStep - (row - 1) * 10, 10) do
                        local tempX = attrStartPosX + stepSize.width / 2 + (col - 1) * (stepSize.width + 10)
                        local tempY = parentPosY - stepSize.height / 2 - (row - 1) * (stepSize.height + 10)

                        -- step背景
                        local stepBgSprite = cc.Sprite:create("dz_8.png")
                        stepBgSprite:setPosition(cc.p(tempX, tempY))
                        parentNode:addChild(stepBgSprite)
                        stepBgSprite:setScale(stepScale)
        
                        -- step
                        if (showTreasure.Step >= step) then
                            local stepSprite = cc.Sprite:create("db_50020.png")
                            stepSprite:setPosition(cc.p(tempX, tempY))
                            parentNode:addChild(stepSprite)

                            stepSprite:setScale(stepScale)
                        end
                        step = step + 1
                    end
                else
                    -- 20级以后重叠在上面显示
                    for col = 1, math.min(tempModel.maxStep - (row - 1) * 10, 10) do
                        local tempX = attrStartPosX + stepSize.width / 2 + (col - 1) * (stepSize.width + 10)
                        local tempY = parentPosY - stepSize.height / 2 - (row - 3) * (stepSize.height + 10)
        
                        -- step
                        if (showTreasure.Step >= step) then
                            local stepSprite = cc.Sprite:create("db_50116.png")
                            stepSprite:setPosition(cc.p(tempX, tempY))
                            parentNode:addChild(stepSprite)

                            stepSprite:setScale(stepScale)
                        end
                        step = step + 1
                    end
                end
            end

            if rowCnt <= 2 then
                parentPosY = parentPosY - stepSize.height * rowCnt - (rowCnt - 1) * 10 - 5
            else
                parentPosY = parentPosY - stepSize.height * 2 - (2 - 1) * 10 - 5
            end

            local tempList = ConfigFunc:getTreasureStepViewItem(showTreasure.TreasureModelId, showTreasure.Step)

            local tempHeight = createShowEquip(tempList, attrStartPosX, parentPosY)
            parentPosY = parentPosY - tempHeight
            -- 分割线
            if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 10
            end
        end
        -- ==========================  解锁属性  =======================
        local tempLabel = ui.newLabel({
            text        = TR("解锁属性"),
            size        = equipTitleFontSize,
            color       = CCIntroColor,
            font        = _FONT_DEFAULT,
            align       = ui.TEXT_ALIGN_LEFT,
            valign      = ui.TEXT_VALIGN_TOP,
            x           = titleStartPosX,
            y           = parentPosY - 10,
            dimensions  = cc.size(150, 40),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)
        parentPosY = parentPosY - 40

        local tempActiveAttr = ConfigFunc:getTreasureLvActiveItem(showTreasure.TreasureModelId, showTreasure.Lv)
        if #tempActiveAttr > 0 then
            for index, itemV in pairs(tempActiveAttr) do
                local isUnlock = showTreasure.Lv >= itemV.needLV
                local tempFormatStr = isUnlock and "{000000}%s:{6C0101}%s" or "{585045}%s:%s"
                local tempList = ConfigFunc:getTreasureLvActiveViewItem(itemV)

                local tempAttr = ""
                for i, item in pairs(tempList) do
                    local tempStr = string.format(tempFormatStr, item.name, item.value)
                    tempAttr = tempAttr .. tempStr
                end

                local lockHint = isUnlock and TR("{000000}(已解锁)") or string.format(TR("{585045}(%d级解锁)"), itemV.needLV)

                local tempLabel = ui.newLabel({
                    text = string.format("%s %s", tempAttr, lockHint),
                    size = IntroFontSize,
                    font = _FONT_DEFAULT,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_CENTER,
                    x = attrStartPosX,
                    y = parentPosY,
                    dimensions = cc.size(scrViewWidth * 0.8, 40),
                })
                tempLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(tempLabel)

                parentPosY = parentPosY - 35
            end
            parentPosY = parentPosY
        end
        -- 分割线
        if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
            parentPosY = parentPosY - 10
        end
        -- =========================== 宝物羁绊 ======================
        if tempModel.prHeroModelIds and #tempModel.prHeroModelIds > 0 then
            local tempLabel = ui.newLabel({
                text = TR("宝物羁绊"),
                size = equipTitleFontSize,
                color = CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = titleStartPosX,
                y = parentPosY - 10,
                dimensions = cc.size(150, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
            parentPosY = parentPosY - 40

            local tempCount = 0
            local mainHeroModelId = NetworkResData:getMainSlotInfo().HeroModelId
            for index, item in pairs(tempModel.prHeroModelIds) do
                require("Config.HeroModel")
                local tempHeroModel = HeroModel.items[item]
                if tempHeroModel and (tempHeroModel.ID == mainHeroModelId  or tempHeroModel.specialType ~= 255) then
                    local haveHero = NetworkResData:findHeroByModelId(item)
                    local tempLabel = ui.newLabel({
                        text = (tempHeroModel.ID == mainHeroModelId) and self.mFormationInfo.PlayerInfo.Name or tempHeroModel.name,
                        size = IntroFontSize,
                        color = haveHero and GetColorByQuality(tempHeroModel.quality, 1) or NotPrColor,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_LEFT,
                        valign = ui.TEXT_VALIGN_CENTER,
                        x = attrStartPosX + math.mod(tempCount, 4) * 130,
                        y = parentPosY - 20 - math.floor(tempCount / 4) * 35,
                        dimensions = cc.size(150, 40),
                    })
                    tempLabel:setAnchorPoint(cc.p(0, 0.5))
                    tempCount = tempCount + 1
                    parentNode:addChild(tempLabel)
                end
            end
            parentPosY = parentPosY - math.ceil(tempCount / 4) * 35

            -- 分割线
            if createSplitLine(cc.p(scrViewWidth / 2, parentPosY), parentNode) then
                parentPosY = parentPosY - 10
            end
        end
        -- =========================== 宝物简介 ======================
        local tempLabel = ui.newLabel({
            text = TR("宝物简介"),
            size = equipTitleFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = titleStartPosX,
            y = parentPosY - 10,
            dimensions = cc.size(150, 40),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)
        parentPosY = parentPosY - 40

        local tempStr = tempModel and tempModel.intro or ""
        tempLabel = ui.newLabel({
            text = tempStr, -- string.format("        %s", tempStr),
            size = IntroFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = attrStartPosX,
            y = parentPosY - 5,
            dimensions = cc.size(scrViewWidth * 0.78, 140),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)
        parentPosY = parentPosY - 150
    end

    parent:runAction(cc.Sequence:create(cc.DelayTime:create(0.1), cc.CallFunc:create(function()
        local _ok, _err = pcall(function()
        if not foundObjInFormationInstance(self) then
            return
        end

        if showEquip then
            createEquipLayer()
        elseif showTreasure then
            createTreasureLayer()
        end
        -- 重新设置parentNode的位置
        local offset = math.abs(parentPosY)
        offset = scrViewHeight > offset  and scrViewHeight or offset
        parentNode:setPosition(cc.p(0, offset))
        tempScrView:setInnerContainerSize(cc.size(scrViewWidth, offset))
        tempScrView:jumpToTop()
        end)
        if not _ok then print("[PlayerFormationLayer:createSlotEquip] error:", _err) end
        self.mActionCreateEnd = true
    end)))
end

--- 根据属性类型获取属性值用于显示的字符串
--[[
-- 参数
    attrType: 属性的内容, 可以是 枚举 Fightattr 中的值，也可以是属性名称
    attrValue: 属性值
-- 返回值
    返回属性值用于显示的字符串
 ]]
function PlayerFormationLayer:getViewAttrByAttrType(attrType, attrView)
    if not attrType or not attrView then
        return ""
    end
    local tempType = math.floor((type(attrType) == "string") and (Fightattr["e"..attrType] / 100) or (attrType / 100))
    print("tempType:", tempType)
    if tempType == 2 then -- 二级属性
        return tostring(attrView)
    elseif tempType == 3 then -- 三级属性
        return string.format("%s%%", attrView)
    elseif tempType == 4 then -- 四级属性
        local typeName
        if type(attrType) == "string" then
            typeName = attrType
        else
            for key, value in pairs(Fightattr) do
                if value == attrType then
                    typeName = key
                    break
                end
            end
        end
        if ConfigFunc:fightAttrIsPercent(typeName) then
            return string.format("%+d%%", attrView / 100)
        else
            return tostring(attrView)
        end
    end
end

--- 创建卡槽新妖灵信息页面
function PlayerFormationLayer:createSlotNewWraith(parent)
    local newWraithLayerBgSize = ui.getImageSize("yl_26.jpg")
    -- 滚动页面的背景
    local newWraithLayerBgSprite = cc.Sprite:create("yl_26.jpg")
    newWraithLayerBgSprite:setAnchorPoint(cc.p(0, 0))
    newWraithLayerBgSprite:setPosition(cc.p(0, 3))
    parent:addChild(newWraithLayerBgSprite)

    local haveHero = self:slotHaveHero(self.mSelectedIndex)
    if not haveHero then  -- 如果该卡槽上没有人物，那么就不用显示妖灵了吧
        print("PlayerFormationLayer:createSlotNewWraith this slot not have hero:", self.mSelectedIndex)
        return
    end

    local function createNewWraithLayer()
        -- 属性背景的大小
        local attrBgSize = ui.getImageSize("yl_29.png")
        -- 创建显示属性的背景
        local attrBgSprite = cc.Sprite:create("yl_29.png")
        attrBgSprite:setPosition(cc.p(newWraithLayerBgSize.width / 2, newWraithLayerBgSize.height / 2))
        newWraithLayerBgSprite:addChild(attrBgSprite)

        -- 创建新妖灵的属性显示
        local function createNewWraithAttr(newWraith)
            attrBgSprite:removeAllChildren()
            attrBgSprite:setVisible(false)
            if not newWraith or not newWraith.NewWraithModelId then
                return
            end
            local tempModel = NewWraithModel and NewWraithModel.items and NewWraithModel.items[newWraith.NewWraithModelId] or nil
            if not tempModel then
                return
            end

            -- 创建新妖灵的名称
            local tempLabel = ui.newLabel({
                text = tempModel.name,
                size = NameFontSize,
                color = GetColorByQuality(tempModel.quality, 1),
                font = _FONT_TITLE,
                needOutLine = true,
                outlineSize = 2,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
                x = attrBgSize.width / 2,
                y = attrBgSize.height - 25,
            })
            attrBgSprite:addChild(tempLabel)

            -- 创建属性
            local tempList = {}
            table.insert(tempList, string.format("{B5D2FB}%s: {FDFFFD}+%d",  TR("等级"), newWraith.Lv))
            local attrInfoList = ConfigFunc:getNewWraithAttrInfo(newWraith.NewWraithModelId, newWraith.Lv)
            for _, item in pairs(attrInfoList) do
                table.insert(tempList, string.format("{B5D2FB}%s: {FDFFFD}%s", item.name, item.value))
            end
            local tempCount = #tempList
            attrBgSprite:setVisible(tempCount > 0)
            local tempPosStartY = tempCount > 2 and (attrBgSize.height - 55) or (attrBgSize.height - 70)
            for index = 1, tempCount do
                local tempLabel = ui.newLabel({
                    text = tempList[index],
                    size = IntroFontSize,
                    color = PrColor,
                    font = _FONT_DEFAULT,
                    needShadow = true,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_CENTER,
                })
                attrBgSprite:addChild(tempLabel)
                tempLabel:setAnchorPoint(cc.p(0, 0.5))
                tempLabel:setPosition(cc.p(attrBgSize.width * 0.25, tempPosStartY - (index - 1) * 30))
            end
        end

        -- 确定上阵新妖灵的卡牌坐标
        local centerPosX, centerPosY, tempRadius = newWraithLayerBgSize.width / 2 - 3, newWraithLayerBgSize.height / 2 + 15, 195   -- 中心X坐标，中心Y坐标，半径
        local tempList = {
            {pos = cc.p(centerPosX, centerPosY + tempRadius * 0.9)},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(25)), centerPosY + tempRadius * math.sin(math.rad(25)))},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(-25)), centerPosY + tempRadius * math.sin(math.rad(-25)))},
            {pos = cc.p(centerPosX, centerPosY - tempRadius * 0.84)},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(205)), centerPosY + tempRadius * math.sin(math.rad(205)))},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(155)), centerPosY + tempRadius * math.sin(math.rad(155)))},
        }
        -- 选中新妖灵图片
        local selNewWraithSprite = cc.Sprite:create("c_34.png")
        selNewWraithSprite:setPosition(tempList[1].pos)
        newWraithLayerBgSprite:addChild(selNewWraithSprite, 255)

        -- 创建上阵新妖灵卡牌
        local tempPlayer = self.mIsMyself and NetworkResData:getPlayerInfo() or (self.mFormationInfo.PlayerInfo or NetworkResData:getPlayerInfo())
        local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]

        -- 保存空的妖灵卡牌节点
        self.mNewWraithEmptyCardNodesForGuide = {}

        for index, item in pairs(tempList) do
            local tempOpenLv = NetworkResData:getNewWraithSlotOpenLv(index)
            local isEmpty = not tempSlot.NewWraith or not tempSlot.NewWraith[index] or not IdIsValid(tempSlot.NewWraith[index].Id)
            local tempOpen = (tonumber(tempPlayer.Lv) or 0) >= tempOpenLv or (not self.mIsMyself and not isEmpty)

            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    if not tempOpen then
                        ui.showFlashView({parent = self, text = string.format(TR("%d级开启该卡槽"), tempOpenLv),})
                        return
                    end
                    self.mSelNewWraithIndex = index
                    selNewWraithSprite:setPosition(tempList[self.mSelNewWraithIndex].pos)
                    createNewWraithAttr(tempSlot.NewWraith[index])

                    if isEmpty and self.mIsMyself then
                        --- 新手引导逻辑
                        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                        local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
                        if eventId and eventId == 315 then -- 妖灵引导->点击空的妖灵位置上阵
                            self:nextStep(eventId, otherGuideId)
                        end
                        --- 新手引导逻辑结束

                        self:choiceNewWraith()
                    end
                end,
            })

            tempCard:setPosition(item.pos)
            newWraithLayerBgSprite:addChild(tempCard)
            if not tempOpen then -- 未开启
                local tempAttrCtrs = tempCard:setEmpty({CardShowAttr.eName}, "c_92.png", "c_99.png")
                local tempLabel = tempAttrCtrs[CardShowAttr.eName].label
                if tempLabel then
                    tempLabel:setString(string.format(TR("%d级开启"), tempOpenLv))
                    local tempSize = tempCard:getContentSize()
                    tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.3))
                    tempLabel:setMaxLineWidth(90)
                    tempLabel:setColor(cc.c3b(0xFF, 0x4B, 0x16))
                end
            else
                if isEmpty then
                    table.insert(self.mNewWraithEmptyCardNodesForGuide, tempCard)

                    tempCard:setEmpty({}, "c_92.png")
                    if self.mIsMyself then
                        local cardSize = tempCard:getContentSize()
                        local tempSprite = cc.Sprite:create("c_58.png")
                        tempSprite:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2))
                        tempCard:addChild(tempSprite)
                        tempSprite:setOpacity(100)
                        -- 执行动画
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
                        tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                    end
                else
                    tempCard:setNewWraith(tempSlot.NewWraith[index], {CardShowAttr.eBorder, CardShowAttr.eLevel})
                end
            end
        end

        -- 当前选中的新妖灵
        if not self.mSelNewWraithIndex then
            self.mSelNewWraithIndex = 1
        end
        selNewWraithSprite:setPosition(tempList[self.mSelNewWraithIndex].pos)
        if tempSlot.NewWraith and tempSlot.NewWraith[self.mSelNewWraithIndex] and IdIsValid(tempSlot.NewWraith[self.mSelNewWraithIndex].Id) then
            createNewWraithAttr(tempSlot.NewWraith[self.mSelNewWraithIndex])
        else
            createNewWraithAttr()
        end
    end

    self.mActionCreateEnd = false
    parent:runAction(cc.Sequence:create(cc.DelayTime:create(0.1), cc.CallFunc:create(function()
        local _ok, _err = pcall(function()
        if not foundObjInFormationInstance(self) then
            return
        end

        createNewWraithLayer()
        end)
        if not _ok then print("[PlayerFormationLayer:createSlotNewWraith] error:", _err) end
        self.mActionCreateEnd = true
    end)))

    -- 创建妖灵进化按钮
    if  self.mIsMyself then
        self:createNewWraithOptBtn(parent, newWraithLayerBgSize)
    end
end

--- 创建卡槽宝石信息页面
function PlayerFormationLayer:createSlotGem(parent)
    local gemLayerBgSize = ui.getImageSize("yl_26.jpg")
    -- 滚动页面的背景
    local gemLayerBgSprite = cc.Sprite:create("yl_26.jpg")
    gemLayerBgSprite:setAnchorPoint(cc.p(0, 0))
    gemLayerBgSprite:setPosition(cc.p(0, 3))
    parent:addChild(gemLayerBgSprite)

    local haveHero = self:slotHaveHero(self.mSelectedIndex)
    if not haveHero then  -- 如果该卡槽上没有人物，那么就不用显示妖灵了吧
        return
    end

    local function createGemLayer()
        -- 属性背景的大小
        local attrBgSize = ui.getImageSize("yl_32.png")
        -- 创建显示属性的背景
        local attrBgSprite = cc.Sprite:create("yl_32.png")
        attrBgSprite:setPosition(cc.p(gemLayerBgSize.width / 2, gemLayerBgSize.height / 2))
        gemLayerBgSprite:addChild(attrBgSprite)

        -- 创建新妖灵的属性显示
        local function createGemAttr(gem)
            attrBgSprite:removeAllChildren()
            attrBgSprite:setVisible(false)
            if not gem or not gem.ModelId then
                return
            end
            local tempModel = GemModel.items[gem.ModelId]

            -- 创建新妖灵的名称
            local tempLabel = ui.newLabel({
                text        = tempModel.name,
                size        = NameFontSize,
                color       = GetColorByQuality(tempModel.quality, 1),
                font        = _FONT_TITLE,
                needOutLine = true,
                align       = ui.TEXT_ALIGN_CENTER,
                valign      = ui.TEXT_VALIGN_CENTER,
                x           = attrBgSize.width / 2,
                y           = attrBgSize.height - 25,
            })
            attrBgSprite:addChild(tempLabel)

            -- 创建属性
            local tempList = {}
            local attrInfoList = AnalysisStrAttrList(tempModel.attrStr)
            for _, item in pairs(attrInfoList) do
                table.insert(tempList, string.format("{B5D2FB}%s: {FDFFFD}%+d", FightattrName[item.fightattr], item.value))
            end
            local tempCount = #tempList
            attrBgSprite:setVisible(tempCount > 0)
            local tempPosStartY = tempCount > 2 and (attrBgSize.height - 55) or (attrBgSize.height - 70)
            for index = 1, tempCount do
                local tempLabel = ui.newLabel({
                    text        = tempList[index],
                    size        = IntroFontSize,
                    color       = PrColor,
                    font        = _FONT_PANGWA,
                    needOutLine = true,
                    align       = ui.TEXT_ALIGN_LEFT,
                    valign      = ui.TEXT_VALIGN_CENTER,
                })
                attrBgSprite:addChild(tempLabel)
                tempLabel:setAnchorPoint(cc.p(0, 0.5))
                tempLabel:setPosition(cc.p(attrBgSize.width * 0.25, tempPosStartY - (index - 1) * 30))
            end
        end

        -- 确定上阵新妖灵的卡牌坐标
        local centerPosX, centerPosY, tempRadius = gemLayerBgSize.width / 2 - 3, gemLayerBgSize.height / 2 + 15, 195   -- 中心X坐标，中心Y坐标，半径
        local tempList = {
            {pos = cc.p(centerPosX, centerPosY + tempRadius * 0.9), limitImg = "yl_40.png"},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(25)), centerPosY + tempRadius * math.sin(math.rad(25))), limitImg = "yl_39.png"},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(-25)), centerPosY + tempRadius * math.sin(math.rad(-25))), limitImg = "yl_41.png"},
            {pos = cc.p(centerPosX, centerPosY - tempRadius * 0.84), limitImg = "yl_36.png"},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(205)), centerPosY + tempRadius * math.sin(math.rad(205))), limitImg = "yl_37.png"},
            {pos = cc.p(centerPosX + tempRadius * math.cos(math.rad(155)), centerPosY + tempRadius * math.sin(math.rad(155))), limitImg = "yl_38.png"},
        }
        -- 选中新妖灵图片
        local selGemSprite = cc.Sprite:create("c_34.png")
        selGemSprite:setPosition(tempList[1].pos)
        gemLayerBgSprite:addChild(selGemSprite, 255)

        -- 创建上阵新妖灵卡牌
        local tempPlayer = self.mIsMyself and NetworkResData:getPlayerInfo() or (self.mFormationInfo.PlayerInfo or NetworkResData:getPlayerInfo())
        local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]

        -- 保存空的妖灵卡牌节点
        self.mGemEmptyCardNodesForGuide = {}

        for index, item in pairs(tempList) do
            local tempOpenLv = NetworkResData:getGemSlotOpenLv(index)
            local isEmpty = not tempSlot.Gem or not tempSlot.Gem[index] or not IdIsValid(tempSlot.Gem[index].Id)
            local tempOpen = (tonumber(tempPlayer.Lv) or 0) >= tempOpenLv or (not self.mIsMyself and not isEmpty)

            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    if not tempOpen then
                        ui.showFlashView({parent = self, text = string.format(TR("%d级开启该卡槽"), tempOpenLv),})
                        return
                    end
                    self.mSelGemIndex = index
                    selGemSprite:setPosition(tempList[self.mSelGemIndex].pos)
                    createGemAttr(tempSlot.Gem and tempSlot.Gem[index])

                    if isEmpty and self.mIsMyself then
                        self:choiceGem()
                    end
                end,
            })

            tempCard:setPosition(item.pos)
            gemLayerBgSprite:addChild(tempCard)
            if not tempOpen then -- 未开启
                local tempAttrCtrs = tempCard:setEmpty({CardShowAttr.eName}, "c_92.png", "c_99.png")
                local tempLabel = tempAttrCtrs[CardShowAttr.eName].label
                if tempLabel then
                    tempLabel:setString(string.format(TR("%d级开启"), tempOpenLv))
                    local tempSize = tempCard:getContentSize()
                    tempLabel:setPosition(cc.p(tempSize.width / 2, tempSize.height * 0.3))
                    tempLabel:setMaxLineWidth(90)
                    tempLabel:setColor(cc.c3b(0xFF, 0x4B, 0x16))
                end
            else
                local cardSize = tempCard:getContentSize()
                if isEmpty then
                    table.insert(self.mGemEmptyCardNodesForGuide, tempCard)
                    tempCard:setEmpty({}, "c_92.png", item.limitImg)

                    cardSize = tempCard:getContentSize()
                    if self.mIsMyself then
                        local tempSprite = cc.Sprite:create("c_58.png")
                        tempSprite:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2))
                        tempCard:addChild(tempSprite)

                        -- 如果拥有该卡槽上的宝石并且没有上阵，则需要动画显示
                        if NetworkResData:haveUnbattleGem(index) then
                            tempSprite:setOpacity(100)
                            -- 执行动画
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
                            tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
                        end
                    end
                else
                    tempCard:setGem(tempSlot.Gem[index], {CardShowAttr.eBorder, CardShowAttr.eLevel})
                end

                if self.mIsMyself then
                    if CalcPrefData:havePreferableGem(self.mSelectedIndex,index) then
                        local redDotSprite = ui.createBubble({position = cc.p(cardSize.width * 0.8, cardSize.height * 0.8)})
                        tempCard:addChild(redDotSprite)
                    elseif not isEmpty and NetworkResData:gemIsUpLevel(tempSlot.Gem[index].ModelId) then
                        local canUpLvSprite = ui.newSprite("c_50049.png")
                        canUpLvSprite:setPosition(cc.p(cardSize.width * 0.85,cardSize.height * 0.75))
                        tempCard:addChild(canUpLvSprite,5)

                        canUpLvSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(
                            cc.ScaleTo:create(1,1.1),
                            cc.ScaleTo:create(1,0.9))))
                    end
                end
            end
        end

        -- 当前选中的新妖灵
        if not self.mSelGemIndex then
            self.mSelGemIndex = 1
        end
        selGemSprite:setPosition(tempList[self.mSelGemIndex].pos)
        if tempSlot.Gem and tempSlot.Gem[self.mSelGemIndex] and IdIsValid(tempSlot.Gem[self.mSelGemIndex].Id) then
            createGemAttr(tempSlot.Gem[self.mSelGemIndex])
        else
            createGemAttr()
        end
    end

    self.mActionCreateEnd = false
    parent:runAction(cc.Sequence:create(cc.DelayTime:create(0.1), cc.CallFunc:create(function()
        local _ok, _err = pcall(function()
        if not foundObjInFormationInstance(self) then
            return
        end

        createGemLayer()
        end)
        if not _ok then print("[PlayerFormationLayer:createSlotGem] error:", _err) end
        self.mActionCreateEnd = true
    end)))

    -- 创建妖灵进化按钮
    if  self.mIsMyself then
        self:createGemOptBtn(parent, gemLayerBgSize)
    end
end

-- 创建阵决信息界面
function PlayerFormationLayer:createZhenjue( parent )
    -- 如果该卡槽上没有人物，那么就不用显示妖灵了吧
    local haveHero = self:slotHaveHero(self.mSelectedIndex)
    if not haveHero then
        return
    end
 
    -- 当前hero的卡槽信息
    local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    local tempHeroModel = HeroModel.items[tempSlot.HeroModelId]
    local zhenJueInfo = tempSlot.Zhenjue or {}

    -- 当前选中的阵决信息
    self.mSelectedZhenJueIdx = self.mSelectedZhenJueIdx or 1

    local curZhenJue = zhenJueInfo[self.mSelectedZhenJueIdx] or {}
    local curZhenJueModel = ZhenjueModel.items[curZhenJue.ModelId]

    local function updateZhenJueInfo( ... )
        tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
        tempHeroModel = HeroModel.items[tempSlot.HeroModelId]
        zhenJueInfo = tempSlot.Zhenjue or {}
    
        -- 当前选中的阵决信息
        curZhenJue = zhenJueInfo[self.mSelectedZhenJueIdx] or {}
        curZhenJueModel = ZhenjueModel.items[curZhenJue.ModelId]
    end

    local function setCurZhenJue( selectedIdx )
        self.mSelectedZhenJueIdx = selectedIdx

        curZhenJue = zhenJueInfo[selectedIdx] or {}
        curZhenJueModel = ZhenjueModel.items[curZhenJue.ModelId]
    end

    -- 一键上阵
    local function requestOneKeyComBatZhenJue( slotInfo, callback )
        LoadingWait:begin()
        HttpRequest("Slot", "OneKeyZhenjueCombat", {self.mSelectedIndex, slotInfo}, function ( response )
            LoadingWait:ends()
            if response.Status == 0 then
                if callback then
                    callback()
                end
            end
        end)
    end

    local function comBatZhenJue( slotId )
        --定死了每个卡槽上阵的阵决类型
        local layer
        layer = require("Formation.ZhenJueSelectedLayer").new(self.mSelectedIndex, slotId, function ( id )
            layer:removeFromParent()

            local tempTable = {
                [tostring(slotId)] = id }

            -- 请求上阵
            local oldAtrrs = self:getShowChangeAttr()
            requestOneKeyComBatZhenJue(json.encode(tempTable), function ( ... )
                self.mSelectedZhenJueIdx = slotId
                -- 刷新页面
                self:refreshOnSelItemChanged()
                --
                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                self:showAttrChangeEffect(tempList)
            end)
        end)
        self:addChild(layer)
    end

    --  创建属性的进度条
    local function createProgress( attrInfo )
        local tempInfo = table.foreach(ZhenjueScoreRelation.items, function ( k, v )
            if tonumber(attrInfo.fightattr) == v.typeNum then
                return v
            end
        end)

        local bgSprite = ui.newSprite("yaohun_13.png")
        local bgSize = bgSprite:getContentSize()

        local progress = ccui.LoadingBar:create(tempInfo.pic..".png")
        progress:setRotation(-90)
        progress:setPosition(cc.p(bgSize.width / 2, 5 + bgSize.height / 2))
        progress:setPercent(100 * attrInfo.value / attrInfo.maxValue)
        bgSprite:addChild(progress)

        local tempLabel = ui.newLabel({
            text        = string.format("%d/%d", attrInfo.value, attrInfo.maxValue),
            font        = _FONT_PANGWA,
            size        = 22,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(bgSize.width / 2, bgSize.height / 2))
        bgSprite:addChild(tempLabel, 5)

        local shadeSprite = ui.newSprite("yaohun_12.png")
        shadeSprite:setPosition(cc.p(bgSize.width / 2, bgSize.height / 2))
        bgSprite:addChild(shadeSprite)

        local nameSprite = ui.newSprite(tempInfo.namePic..".png")
        nameSprite:setPosition(cc.p(bgSize.width / 2, 10))
        bgSprite:addChild(nameSprite)

        -- 保存下进度条
        bgSprite.progress = progress
        return bgSprite
    end

    -- 洗练和阵决下方展示的父节点
    local showLayout = ccui.Layout:create()
    parent:addChild(showLayout)

    local createZhenJueInfo
    local createXiLianInfo

    -- 显示阵决的信息
    createZhenJueInfo = function ( info )
        showLayout:removeAllChildren()
        -- 面板属性
        local infoBgSprite = ui.newScale9Sprite("c_42.png")
        infoBgSprite:setContentSize(cc.size(self.mSoltCellSize.width * 0.95, 230))
        infoBgSprite:setPosition(cc.p(self.mSoltCellSize.width / 2, 115))
        showLayout:addChild(infoBgSprite)

        -- 创建一个属性数值文本显示
        local function createAttrValView( attrInfo )
            local attrBgSprite = ui.newScale9Sprite("c_20.png")
            attrBgSprite:setContentSize(cc.size(180, 26))
            local tempLabel = ui.newLabel({
                text        = string.format("%s:%s%d", FightattrName[attrInfo.fightattr], "#FFFFFF", attrInfo.value),
                color       = ColorList.ccGold,
                size        = 20,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(90, 13))
            attrBgSprite:addChild(tempLabel)

            return attrBgSprite
        end

        -- 阵决操作按钮
        local function createZhenJueOpreateBtn( ... )
            local btnInfos = {
                {
                    normalImage = "c_76.png",
                    text        = TR("一键上阵"),
                    tag         = OperateBtnTag.eZhenJueOneKey,
                    clickAction = function ( ... )
                        local _, oneKeyList = CalcPrefData:getOneKeyReplaceZhenJue( self.mSelectedIndex )
                        if not next(oneKeyList) then
                            ui.showFlashView({text = TR("当前没有可一键上阵的妖魂哦!")})
                        else
                            -- 请求上阵
                            local oldAtrrs = self:getShowChangeAttr()
                            requestOneKeyComBatZhenJue(json.encode(oneKeyList), function ( ... )
                                self.mSelectedZhenJueIdx = 1
                                -- 刷新页面
                                self:refreshOnSelItemChanged()
                                --
                                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                                self:showAttrChangeEffect(tempList)
                            end)
                        end
                    end
                },
                {
                    normalImage = "c_76.png",
                    text        = TR("更换"),
                    tag         = OperateBtnTag.eZhenJueRepalce,
                    clickAction = function ( ... )
                        comBatZhenJue(self.mSelectedZhenJueIdx)
                    end
                },
                {
                    normalImage = "c_76.png",
                    text        = TR("洗练"),
                    tag         = OperateBtnTag.eZhenJueXiLian,
                    clickAction = function ( ... )
                        if not info or not next(info) then
                            ui.showFlashView({text = TR("你还没有装备妖魂哦!")})
                            return
                        end

                        if not next(info.UpAttrData) then
                            ui.showFlashView({text = TR("当前妖魂不能洗练哦!")})
                            return
                        end

                        LoadingWait:begin()
                        HttpRequest("ZhenjueExtra", "GetExtraInfo", {curZhenJue.Id}, function ( response )
                            LoadingWait:ends()
                            if response.Status == 0 then
                                createXiLianInfo(curZhenJue, response.Value)
                                NetworkResData:modifyZhenJueInfo(response.Value.Zhenjue)
                            end
                        end)
                    end
                },
                {
                    normalImage = "c_76.png",
                    text        = TR("进阶"),
                    tag         = OperateBtnTag.eZhenJueStepUp,
                    clickAction = function ()
                        if not info or not next(info) then
                            ui.showFlashView({text = TR("你还没有装备妖魂哦!")})
                            return
                        end
                        if not ZhenjueStepRelation.items[info.ModelId] then 
                            ui.showFlashView({text = TR("该妖魂不能进阶!")})
                            return
                        end
                        local layer = require("Formation.ZhenJueStepUpLayer").new({
                           zhenJueInfo = clone(info),
                           slotId = self.mSelectedIndex,
                           callback = function ()
                                self:refreshOnSelItemChanged()
                                self:refreshPlayerAttrs()
                           end
                        })
                        self:addChild(layer)
                    end
                },
            }
    
            for i, v in ipairs(btnInfos) do
                local tempBtn = ui.newButton(v)
                tempBtn:setPosition(cc.p(110 + (i - 1) * 140, 40))
                showLayout:addChild(tempBtn, 5)

                if v.tag then
                    self.mOperateBtnList[v.tag] = tempBtn
                end
            end

            if CalcPrefData:havePreferableZhenJue(self.mSelectedIndex, self.mSelectedZhenJueIdx) then
                local tempBtn = self.mOperateBtnList[OperateBtnTag.eZhenJueRepalce]
                --添加小红点
                local redDotSprite = ui.createBubble({
                    position = cc.p(tempBtn:getContentSize().width * 0.9, tempBtn:getContentSize().height * 0.8)
                })
                tempBtn:addChild(redDotSprite, 50)
            end

            if CalcPrefData:havePreferableZhenJue(self.mSelectedIndex) then
                local tempBtn = self.mOperateBtnList[OperateBtnTag.eZhenJueOneKey]
                --添加小红点
                local redDotSprite = ui.createBubble({
                    position = cc.p(tempBtn:getContentSize().width * 0.9, tempBtn:getContentSize().height * 0.8)
                })
                tempBtn:addChild(redDotSprite, 50)
            end
            if info and next(info) and checkZhenJueIsCanStepUp(info) then
                local tempBtn = self.mOperateBtnList[OperateBtnTag.eZhenJueStepUp]
                --添加小红点
                local redDotSprite = ui.createBubble({
                    position = cc.p(tempBtn:getContentSize().width * 0.9, tempBtn:getContentSize().height * 0.8)
                })
                tempBtn:addChild(redDotSprite, 50)
            end
        end

        if self.mIsMyself then
            createZhenJueOpreateBtn()
        end

        --  如果是空卡槽，则直接返回
        if not info or not next(info) then
            local tempLabel = ui.newLabel({
                text        = TR("还未装备妖魂,勇闯金库可以获得妖魂哦!"),
                color       = ColorList.ccBlack,
                size        = 22,
                font        = _FONT_PANGWA,
            })
            tempLabel:setPosition(cc.p(self.mSoltCellSize.width * 0.475, self.mSoltCellSize.height * 0.35))
            infoBgSprite:addChild(tempLabel)
            return
        end

        -- 属性的进度条
        local xiLianAttrs = calcZhenJueXiLianAttr(info, curZhenJueModel, true)
        for i,v in ipairs(xiLianAttrs) do
            if v.maxValue then
                local progressNode = createProgress(v)
                progressNode:setPosition(cc.p(85 + (i - 1) * 155, self.mSoltCellSize.height * 0.62))
                showLayout:addChild(progressNode)
            end
        end

        -- 阵决卡槽
        local zhenJueCard = require("Common.CardNode").new({
            isBigCard      = false,
            isTouchEnabled = false,
        })
        zhenJueCard:setZhenJue(info, {CardShowAttr.eBorder, CardShowAttr.eScore, CardShowAttr.eZhenJueType, CardShowAttr.eZhenJueStep})
        zhenJueCard:setPosition(cc.p(70, 160))
        infoBgSprite:addChild(zhenJueCard)

        local nameLabel = ui.newLabel({
            text        = curZhenJueModel.name,
            color       = GetColorByColorLv(curZhenJueModel.colorLV, 1),
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
        })
        nameLabel:setPosition(cc.p(70, 95))
        infoBgSprite:addChild(nameLabel)

        local startPoint = cc.p(230, 180)
        local totalAttrs = calcZhenJueTotalAttr(info, curZhenJueModel)
        for i, v in ipairs(totalAttrs) do
            local attrView = createAttrValView(v)
            local x = startPoint.x + (((i % 2) == 0) and 230 or 0)
            attrView:setPosition(cc.p(x, startPoint.y))
            infoBgSprite:addChild(attrView)

            if i % 2 == 0 then
                startPoint.y = startPoint.y - 40
            end
        end

        local talDescStr = ""
        if not curZhenJueModel or (curZhenJueModel.talModelID or 0) == 0 then
            talDescStr = TR("橙色和橙色以上妖魂会携带妖魂技能")
        else
            local talRow = TalModel and TalModel.items and TalModel.items[curZhenJueModel.talModelID]
            talDescStr = (talRow and talRow.intro) or ""
        end

        local talDescLabel = ui.newLabel({
            text        = talDescStr,
            size        = 20,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        talDescLabel:setAnchorPoint(cc.p(0, 0.5))
        talDescLabel:setPosition(cc.p(150, 100))
        infoBgSprite:addChild(talDescLabel)
    end
    
    -- 消耗类型
    local costType = {1, 2, 3}
    local curCostType = 1

    -- 创建洗练次数的显示
    local xiLianTimes = {1, 10, 20}
    local curXiLianTimes = 1            -- 当前洗练次数

    createXiLianInfo = function ( info, xiLianInfo )
        showLayout:removeAllChildren()

        if not next(info) then 
            return
        end
        -- 创建洗练的消耗
        local costView = ccui.Layout:create()
        showLayout:addChild(costView, 5)

        local curCostList = {}
        local function createXiLianCostView( xiLianTimes )
            local costInfo = {
                [1] = {
                    name     = TR("金币消耗"),
                    point    = cc.p(50, 165),
                    getPrice = function ( times )
                        local costStr
                        for i = 1, times do
                            local key = math.min(xiLianInfo.ExtraNum + i, ZhenjueUpattruse1Relation.items_count)
                            if not costStr then
                                costStr = ZhenjueUpattruse1Relation.items[key].upAttrUse1
                            else
                                costStr = costStr.."||"..ZhenjueUpattruse1Relation.items[key].upAttrUse1
                            end
                        end

                        local totalCost = AnalysisStrResList(costStr)
                        local ret = {}
                        for i,v in ipairs(totalCost) do
                            local isFound = false
                            for _, item in ipairs(ret) do
                                if item.modelId == v.modelId then
                                    item.count = item.count + v.count
                                    isFound = true
                                end
                            end

                            if not isFound then
                                table.insert(ret, v)
                            end
                        end
                        return ret
                    end
                },
                [2] = {
                    name     = TR("钻石消耗"),
                    point    = cc.p(50, 125),
                    getPrice = function ( times )
                        local costList = AnalysisStrResList(ZhenjueConfig.items[1].upAttrUse2)
                        for i,v in ipairs(costList) do
                            v.count = v.count * times
                        end
                        return costList
                    end
                },
                [3] = {
                    name     = TR("免费洗练"),
                    point    = cc.p(50, 85),
                    getPrice = function ( times )
                        local costList = AnalysisStrResList(ZhenjueConfig.items[1].upAttrUse3)
                        for i,v in ipairs(costList) do
                            v.count = v.count * times
                        end
                        return costList
                    end                
                }
            }

            -- 默认金币
            curCostList = costInfo[curCostType].getPrice(xiLianTimes)

            local costSelectedBtnList = {}
            for i,v in ipairs(costInfo) do
                local tempBtn = ui.newButton({
                    normalImage = (i == curCostType and "yaohun_10.png" or "yaohun_11.png"),
                    clickAction = function ( pSender )
                        curCostType = i
                        curCostList = v.getPrice(xiLianTimes)

                        for _, p in ipairs(costSelectedBtnList) do
                            local texture = p:getTag() == i and "yaohun_10.png" or "yaohun_11.png"
                            p:loadTextures(texture, texture)
                        end
                    end
                })
                tempBtn:setTag(i)
                tempBtn:setPosition(cc.p(50, v.point.y))
                costView:addChild(tempBtn)

                table.insert(costSelectedBtnList, tempBtn)

                local priceStr = v.name
                for _, o in ipairs(v.getPrice(xiLianTimes)) do
                    local haveCount = GetResourceCount(o.resourcetypeSub, o.modelId)
                    local color = (haveCount > o.count and ColorList.green or ColorList.red)
                    local daiBiImage = getDaibiImage(o.resourcetypeSub, o.modelId)
                    if not CheckFileExist(daiBiImage) then
                        daiBiImage = "db_1113.png"
                    end

                    local tempStr = string.format("{%s}%s%s/%s", daiBiImage, color, NumberToBigUnit(o.count), NumberToBigUnit(haveCount))
                    priceStr = priceStr .. "  " .. tempStr
                end

                local tempLabel = ui.newLabel({
                    text        = priceStr,
                    font        = _FONT_PANGWA,
                    size        = 20,
                    needOutLine = true,
                })
                tempLabel:setAnchorPoint(cc.p(0, 0.5))
                tempLabel:setPosition(cc.p(75, v.point.y))
                costView:addChild(tempLabel)
            end
        end

        local xiLianAttrs = calcZhenJueXiLianAttr(info, curZhenJueModel, true)
        local progressList = {}
        for i,v in ipairs(xiLianAttrs) do
            if v.maxValue then
                local progressNode = createProgress(v)
                progressNode:setPosition(cc.p(85 + (i - 1) * 155, self.mSoltCellSize.height * 0.62))
                showLayout:addChild(progressNode)

                -- 保存下，处理临时属性的改变
                progressList[v.fightattr] = progressNode
            end
        end

        for k,v in pairs(xiLianInfo.Zhenjue.TempUpAttrData) do
            local tempProgress = progressList[tonumber(k)]
            if tempProgress then
                local bgSprite = ui.newSprite("c_49.png")
                bgSprite:setPosition(cc.p(tempProgress:getContentSize().width / 2, - 12))
                tempProgress:addChild(bgSprite)

                -- 背景大小
                local bgSize = bgSprite:getContentSize()
                local color = ColorList.ccGreen
                if v == 0 then
                    color = ColorList.ccGold
                elseif v < 0 then
                    color = ColorList.ccRed
                end

                local markFile = "yaohun_23.png"
                if v == 0 then
                    markFile = "yaohun_25.png"
                elseif v < 0 then
                    markFile = "yaohun_24.png"
                end

                local tempLabel = ui.newLabel({
                    text        = v,
                    color       = color,
                    font        = _FONT_PANGWA,
                    size        = 18,
                    needOutLine = true,
                })
                tempLabel:setPosition(cc.p(bgSize.width * 0.35, bgSize.height / 2))
                bgSprite:addChild(tempLabel)

                local markSprite = ui.newSprite(markFile)
                markSprite:setPosition(cc.p(bgSize.width * 0.75, bgSize.height / 2))
                bgSprite:addChild(markSprite)

                markSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.ScaleTo:create(0.7,0.9),
                    cc.ScaleTo:create(0.7,1))))
            end
        end

        -- 洗练的消耗显示
        local costBgSprite = ui.newScale9Sprite("c_42.png")
        costBgSprite:setContentSize(cc.size(self.mSoltCellSize.width * 0.95, 230))
        costBgSprite:setPosition(cc.p(self.mSoltCellSize.width / 2, 115))
        showLayout:addChild(costBgSprite)

        local xiLianBtnList = {}
        for i,v in ipairs(xiLianTimes) do
            local tempBtn = ui.newButton({
                normalImage = (v == curXiLianTimes and "yaohun_10.png" or "yaohun_11.png"),
                clickAction = function ( pSender )
                    if v > 1 then
                        local moduleId = ModuleSub.eZhenjueExtra
                        if v == 10 then
                            moduleId = ModuleSub.eZhenjueTenExtra
                        elseif v == 20 then
                            moduleId = ModuleSub.eZhenjueTwentyExtra
                        end

                        local isOpen, ret = NetworkResData:modulePlayerIsOpen(moduleId)
                        if not isOpen then
                            ui.showFlashView({text = ret.openMessage})
                            return
                        end
                    end

                    curXiLianTimes = v
                    for _,p in ipairs(xiLianBtnList) do
                        local texture = (p:getTag() == curXiLianTimes and "yaohun_10.png" or "yaohun_11.png")
                        p:loadTextures(texture, texture)
                    end
                    costView:removeAllChildren()
                    createXiLianCostView(curXiLianTimes)
                end
            })
            tempBtn:setTag(v)
            tempBtn:setPosition(cc.p(50 + (i - 1) * 200, self.mSoltCellSize.height * 0.4))
            showLayout:addChild(tempBtn)

            local tempLabel = ui.newLabel({
                text        = string.format(TR("洗练%d次"), v),
                color       = ColorList.ccBlack,
                size        = 22,
                font        = _FONT_PANGWA,
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            tempLabel:setPosition(cc.p(45, 21))
            tempBtn:addChild(tempLabel)

            table.insert(xiLianBtnList, tempBtn)
        end

        createXiLianCostView(curXiLianTimes)

        -- 洗练操作按钮
        local function createXiLianOpreateBtn( ... )
            local btnInfos = {
                {
                    normalImage = "c_76.png",
                    text        = TR("洗练"),
                    clickAction = function ( ... )
                        for i, v in ipairs(curCostList) do
                            if GetResourceCount(v.resourcetypeSub, v.modelId) < v.count then
                                ui.showFlashView({text = string.format(TR("%s不足"), GetResourceName(v.resourcetypeSub, v.modelId))})
                                return
                            end
                        end

                        local isOpen,ret = NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjueExtra)
                        if not isOpen then
                            ui.showFlashView({text = ret.openMessage})
                            return
                        end

                        LoadingWait:begin()
                        HttpRequest("ZhenjueExtra", "Extra", {curZhenJue.Id, curCostType, curXiLianTimes}, function ( response )
                            LoadingWait:ends()
                            if response and response.Status == 0 then
                                updateZhenJueInfo()
                                createXiLianInfo(curZhenJue, response.Value)
                                NetworkResData:modifyZhenJueInfo(response.Value.Zhenjue)
                                self:refreshPlayerAttrs()
                            end
                        end)
                    end
                },
                {
                    normalImage = "c_76.png",
                    text        = TR("替换"),
                    clickAction = function ( ... )
                        if not next(xiLianInfo.Zhenjue.TempUpAttrData) then
                            ui.showFlashView({text = TR("你还没有洗练，不能替换哦～")})
                            return
                        end

                        LoadingWait:begin()
                        local oldAtrrs = self:getShowChangeAttr()
                        HttpRequest("ZhenjueExtra", "Save", {curZhenJue.Id}, function ( response )
                            LoadingWait:ends()
                            if response and response.Status == 0 then
                                updateZhenJueInfo()
                                createXiLianInfo(curZhenJue, response.Value)
                                NetworkResData:modifyZhenJueInfo(response.Value.Zhenjue)
                                    
                                self:refreshSlotAttr()

                                local tempList = self:getAttrChangeHintList(oldAtrrs, self:getShowChangeAttr())
                                self:showAttrChangeEffect(tempList)
                            end
                        end)
                    end
                },
                {
                    normalImage = "c_76.png",
                    text        = TR("返回"),
                    clickAction = function ( ... )
                        createZhenJueInfo(curZhenJue)
                    end
                }
            }
    
            for i,v in ipairs(btnInfos) do
                local tempBtn = ui.newButton(v)
                tempBtn:setPosition(cc.p(130 + (i - 1) * 190, 40))
                showLayout:addChild(tempBtn, 5)
            end
        end

        if self.mIsMyself then
            createXiLianOpreateBtn()
        end
    end

    local zhenJueCount, tips
    if tempHeroModel.specialType == 255 then
        zhenJueCount, tips = tempHeroModel.zhenjueSlotMax, {[4] = TR("资质15\n开启"), [5] = TR("资质18\n开启"), [6] = TR("资质18\n开启")}
    elseif isSuperHero(tempHeroModel.quality) then
        zhenJueCount, tips = tempHeroModel.zhenjueSlotMax, {}
    elseif isFierceHero(tempHeroModel.quality) then
        zhenJueCount, tips = tempHeroModel.zhenjueSlotMax, {[5] = TR("神将\n开放"), [6] = TR("神将\n开放")}
    else
        zhenJueCount, tips = tempHeroModel.zhenjueSlotMax, {[4] = TR("猛将\n开放"), [5] = TR("神将\n开放"), [6] = TR("神将\n开放")}
    end

    -- 卡牌坐标起始点
    local startPoint = cc.p(10, self.mSoltCellSize.height * 0.85)
    local maxZhenJueCount = 6
    local curSelectedCard = nil

    for i = 1, maxZhenJueCount do
        -- 创建卡牌
        local tempCard = require("Common.CardNode").new({
            isBigCard      = false,
            isTouchEnabled = true,
        })
        tempCard:setAnchorPoint(cc.p(0, 0.5))
        tempCard:setPosition(cc.p(startPoint.x + (i - 1) * 105, startPoint.y))
        parent:addChild(tempCard)

        if i <= zhenJueCount then
            local tempData = zhenJueInfo[i]
            if tempData and IdIsValid(tempData.Id) then
                tempCard:setZhenJue(tempData, {CardShowAttr.eBorder, CardShowAttr.eZhenJueType, CardShowAttr.eZhenJueStep})--CardShowAttr.eScore,
                tempCard:setClickCallback(function ( ... )
                    if self.mSelectedZhenJueIdx == i then
                        return 
                    end

                    -- 选中标志
                    if not tolua.isnull(curSelectedCard) then
                        curSelectedCard:removeSelectedImg()
                    end
                    tempCard:setSelectedImg()
                    curSelectedCard = tempCard

                    setCurZhenJue(i)
                    createZhenJueInfo(curZhenJue)
                end)
            else
                tempCard:setEmpty({}, "c_1.png")
                if self.mIsMyself then
                    local typeName = {[1] = TR("防御"), [2] = TR("攻击"), [3] = TR("平衡")}
                    local tempLabel = ui.newLabel({
                        text        = typeName[getZhenJueTypeBySlot(i)],
                        font        = _FONT_PANGWA,
                        align       = cc.TEXT_ALIGNMENT_CENTER,
                        size        = 30,
                        needOutLine = true,
                    })
                    tempLabel:setOpacity(50)
                    tempLabel:setPosition(cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 2))
                    tempCard:addChild(tempLabel)

                    ui.createGlitterSprite({
                        parent      = tempCard,
                        filename    = "c_58.png",
                        position    = cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 2),
                    })

                    tempCard:setClickCallback(function ( ... )
                        comBatZhenJue(i)
                    end)
                end
            end

            if i == self.mSelectedZhenJueIdx then
                curSelectedCard = tempCard
                tempCard:setSelectedImg()
            end

            if self.mIsMyself then
                if CalcPrefData:havePreferableZhenJue(self.mSelectedIndex, i) or (tempData and next(tempData) and checkZhenJueIsCanStepUp(tempData)) then
                    --添加小红点
                    local redDotSprite = ui.createBubble({
                        position = cc.p(tempCard:getContentSize().width * 0.8, tempCard:getContentSize().height * 0.8)
                    })
                    tempCard:addChild(redDotSprite, 50)
                end
            end
        else
            tempCard:setEmpty({}, "c_1.png")
            if self.mIsMyself then
                tempCard:setClickCallback(function ( ... )
                    
                end)
            end

            local remindLabel = ui.newLabel({
                text        = tips[i] or "",
                font        = _FONT_PANGWA,
                size        = 20,
                needOutLine = true,
            })
            remindLabel:setPosition(cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 2))
            tempCard:addChild(remindLabel)
        end
    end

    -- 创建当前的阵决信息
    createZhenJueInfo(curZhenJue)
end

--创建炼体界面
function PlayerFormationLayer:createAwaken(parent)
    self.mFireeffect = nil
    --创建蓝色底图
    local blueSp = cc.Sprite:create("lhds_4.png")
    blueSp:setPosition(cc.p(320, 340))
    parent:addChild(blueSp)

    local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex].HeroId
    local currentHero = NetworkResData:getHero(tempSlot)
    if not currentHero then
        return
    end

    --提示语
     local tishiLabel = ui.newLabel({
                    text = "{6cff00}",
                    size = 24,
                    font = _FONT_DEFAULT,
                    needOutLine = true,
                })
    tishiLabel:setPosition(cc.p(320, 470))
    parent:addChild(tishiLabel)

    local tempImageList = {
        {
            image = "lhds_1.png",
            position = {
                cc.p(100, 121), cc.p(0, 48), cc.p(110, 3), cc.p(240, 82), cc.p(350, 16)
            }
        },
        {
            image = "lhds_2.png",
            position = {
                cc.p(34, 132),cc.p(3, 5), cc.p(145,94),cc.p(367, 124), cc.p(220, 11)
            }
        },
        {
            image = "lhds_3.png",
            position = {
                cc.p(3, 124), cc.p(136, 5), cc.p(187, 135), cc.p(366, 81), cc.p(273, 10)
            }
        },
    }
    local imageList = {
        barImage = {"lhds_10.png","lhds_6.png","lhds_8.png","lhds_12.png","lhds_14.png",},
        bgImage = {"lhds_9.png","lhds_5.png","lhds_7.png","lhds_11.png","lhds_13.png",}
    }
    local attrList = {"HPADD","APADD","DEFADD","DAMADD","DAMCUT"} -- 血攻防伤免
    local aimationlist = {"cheng","hong","huang","zi","lan","bao","guangtiao"}

    local temp = tempImageList[math.random(1,3)]
    local line = cc.Sprite:create(temp.image)
    line:setPosition(cc.p(240, 106))
    blueSp:addChild(line)

    self:createLianti(blueSp)

    local progressBarList = {}
    for i = 1, 5 do
         local progressBar = require("Common.ProgressBar").new({
            barImage = imageList.barImage[i],
            bgImage = imageList.bgImage[i],
            currValue = 100,
            maxValue=  100,
            barType = ProgressBarType.eVertical,
            needLabel = false
        })
        progressBar:setPosition(temp.position[i])
        line:addChild(progressBar)
        table.insert(progressBarList, progressBar)
    end
    --当前等级
    local currentLvLabel = ui.newLabel({
        text = "",
        size = 25,
        font = _FONT_DEFAULT,
        color = ColorList.ccGold,
        needOutLine = true,
    })
    currentLvLabel:setPosition(cc.p(88, 205))
    parent:addChild(currentLvLabel)

    local currentAttr = ui.newLabel({
                    text = "{fbfe00}",
                    size = 23,
                    font = _FONT_DEFAULT,
                    needOutLine = true,
                })
    currentAttr:setPosition(cc.p(88, 170))
    parent:addChild(currentAttr)


    --箭头
    local jiantou = cc.Sprite:create("c_59.png")
    parent:addChild(jiantou)
    jiantou:setRotation(180)
    jiantou:setPosition(cc.p(240, 190))

    --下一级的属性
    local nextLvLabel = ui.newLabel({
                    text = TR(""),
                    size = 25,
                    color = ColorList.ccGold,
                    font = _FONT_DEFAULT,
                    needOutLine = true,
                })
    nextLvLabel:setPosition(cc.p(380, 205))
    parent:addChild(nextLvLabel)


    local nextAttr = ui.newLabel({
                    text = "{fbfe00}",
                    size = 23,
                    font = _FONT_DEFAULT,
                    needOutLine = true,
                })
    nextAttr:setPosition(cc.p(380, 170))
    parent:addChild(nextAttr)

    --材料列表
    local materialCardList = {}

    local refrehFunc = function(noAction, isNewNode)
        local currentLv = currentHero.LiantiLv
        local currentLayer = currentHero.LianTiNodeId    --（正在点星的节点）

        --提示语
        --local gailv = currentHero.LvUpExp > 0 and (currentHero.LianTiNodeExp / currentHero.LvUpExp  * 100) or 0
        --local tempGaiLv = { oddsMin = 0, des = TR("极低概率") }
        --for i,v in pairs(LiantiOddsDesRelation.items) do
        --    if gailv > v.oddsMin and tempGaiLv.oddsMin < v.oddsMin then
        --        tempGaiLv = v
        --    end
        --end
        tishiLabel:setString(TR("灵力每日 {6cff00}24:00 {ffffff}清零"))
        --5个属性进度条
        for i,v in pairs(progressBarList) do
            local curV = 0
            local maxV = 0
            if i < currentHero.LianTiNodeId then
                curV = v:getMaxValue()
                maxV = v:getMaxValue()
            elseif i > currentHero.LianTiNodeId then
                curV = 0
                maxV = 100
            else
                curV = currentHero.LianTiNodeExp
                maxV = currentHero.LvUpExp

                --正在燃烧的动画
                local createFire = function()
                    self.mFireeffect = ui.newEffect({
                        parent = v,
                        effectName = "effect_ui_lianti",
                        animation = aimationlist[i],
                        position = cc.p(30, 30),
                        scale = 0.8,
                        loop = true,
                        startListener = function()
                        end,
                        completeListener = function()
                        end
                    })
                    self.mFireeffect:setLocalZOrder(-1)
                end
                if not self.mFireeffect then
                    createFire()
                else
                    if isNewNode then
                        self.mFireeffect:removeFromParent()
                        self.mFireeffect = nil
                        createFire()
                    end
                end
            end
            v:setMaxValue(maxV)
            v:setCurrValue(curV,noAction)
        end
        --属性lable
        local curLiantiRow = LiantiLvRelation.items[currentLv] or LiantiLvRelation.items[table.maxn(LiantiLvRelation.items)]
        local attrKey = attrList[currentLayer]
        currentAttr:setString(LiantiModel.items[currentLayer].fightattrName..": {fbfe00}+".. tostring(curLiantiRow and curLiantiRow[attrKey] or 0))

        local nextString
        if not LiantiLvRelation.items[currentLv + 1] then
            nextString = TR("炼体等级已满！")
        else
            nextString = LiantiModel.items[currentLayer].fightattrName..": {fbfe00}+".. LiantiLvRelation.items[currentLv + 1][attrList[currentLayer]]
        end
        nextAttr:setString(nextString)
        --当前等级
        currentLvLabel:setString(tostring(currentLv))
        nextLvLabel:setString(tostring(currentLv + 1))
        --刷新金币钻石
        self:refreshPlayerAttrs()
    end
    refrehFunc(true)

    --经验增加的飘窗
    local piaochuang = function(par, position, value)
        if value == 0 then
            return
        end
        local tempLabel = ui.newLabel({
            text = "+ "..tostring(value),
            size = 23,
            font = _FONT_DEFAULT,
            needOutLine = true,
            color = ColorList.ccGreen
        })
        tempLabel:setPosition(position)
        par:addChild(tempLabel)

        local actionArray = {}
        table.insert(actionArray, cc.Spawn:create({
            cc.MoveBy:create(1.5, cc.p(0, 60)),
            cc.FadeTo:create(1.5, 0),
        }))
        tempLabel:runAction(cc.Sequence:create(actionArray))
    end


    --可以点击的材料
    local index = 1
    local leijiExp = 0
    local expList = {}  --长按的时候获取的经验列表
    local tempTable = {}
    for i,v in pairs(LiantiLiantishiexpRelation.items) do
        table.insert(tempTable, v)
    end
    table.sort(tempTable,function(n1,n2)
        return n1.goodsModelId < n2.goodsModelId
    end)

    for i,v in ipairs(tempTable) do
        local card,cardInfo
        --金币消耗
        local xiaohaoTemple = splitStrBySep(v.useConsume,",")

        local responseFunc = function(event)
            LoadingWait:ends()
            if event and event.Status == 0 then
                expList = {}
                local templeExp = 0
                local tempNode = currentHero.LianTiNodeId
                local heroValue = event.Value.LiantiInfo

                local refreshDataAndUi = function()
                    currentHero.Id = heroValue.HeroId
                    local isUp = (currentHero.LiantiLv < heroValue.LiantiLv)
                    currentHero.LiantiLv = heroValue.LiantiLv
                    currentHero.LvUpExp = heroValue.LvUpExp
                    currentHero.LianTiNodeExp = heroValue.LianTiNodeExp
                    currentHero.LianTiNodeId = heroValue.LianTiNodeId
                    NetworkResData:modifyHeroItem(currentHero)
                    refrehFunc(nil, tempNode ~= heroValue.LianTiNodeId)
                    --刷新材料的个数
                    cardInfo[CardShowAttr.eNum].label:setString(NetworkResData:getGoodsCountByModelId(v.goodsModelId))
                end
                if currentHero.LianTiNodeId == heroValue.LianTiNodeId then
                    piaochuang(card,cc.p(50,70), heroValue.LianTiNodeExp - currentHero.LianTiNodeExp)
                    refreshDataAndUi()
                else
                    if currentHero.LiantiLv == heroValue.LiantiLv then
                        progressBarList[currentHero.LianTiNodeId]:runAction(cc.Sequence:create(cc.DelayTime:create(0.01), cc.CallFunc:create(function()
                            local effect = ui.newEffect({
                                parent = progressBarList[currentHero.LianTiNodeId],
                                effectName = "effect_ui_lianti",
                                animation = aimationlist[6],
                                position = cc.p(30, 30),
                                loop = false,
                                startListener = function()
                                    refreshDataAndUi()
                                end,
                                completeListener = function()
                                end
                            })
                        end)))
                    else
                        for j,v2 in pairs(progressBarList) do
                            v2:runAction(cc.Sequence:create(cc.DelayTime:create(0.01), cc.CallFunc:create(function()
                                local effect = ui.newEffect({
                                    parent = v2,
                                    effectName = "effect_ui_lianti",
                                    animation = aimationlist[6],
                                    position = cc.p(30, 30),
                                    loop = false,
                                    startListener = function()
                                        refreshDataAndUi()
                                    end,
                                    completeListener = function()
                                    end
                                })
                            end)))
                        end
                    end
                    piaochuang(card,cc.p(50,70), currentHero.LvUpExp - currentHero.LianTiNodeExp)
                end
            end
        end

        card,cardInfo = createCardNode({resourceTypeSub = 1605,  modelId = v.goodsModelId, num = NetworkResData:getGoodsCountByModelId(v.goodsModelId), cardShowAttrs = {CardShowAttr.eNum,CardShowAttr.eBorder},isTouch = true, callFunc = function ( ... )
            if NetworkResData:getGoodsCountByModelId(v.goodsModelId) == 0 then
                local shopTable = ShopGoodsModel.items
                local isCanBuy = false
                for j,v2 in pairs(ShopGoodsModel.items) do
                    if v2.goodsModelID == v.goodsModelId then
                        isCanBuy = true
                        break
                    end
                end
                if isCanBuy then
                    self:addChild(require("Formation.LianTiGoodsPurchaseLayer").new(cardInfo, self,v.goodsModelId))
                else
                    ui.showFlashView{text = TR("该道具不能购买!") }
                end
            else
                if NetworkResData:getPlayerAttr(tonumber(xiaohaoTemple[1])) < tonumber(xiaohaoTemple[3]) then
                    showGoldNotEnough()
                    return
                end
                LoadingWait:begin(self)
                HttpRequest("Lianti","Lianti", {tempSlot, v.goodsModelId}, responseFunc)
            end
        end,
        onLongClickCallBack = function ( ... )
            local exp = math.random(v.expMin, v.expMax)
            if #expList < NetworkResData:getGoodsCountByModelId(v.goodsModelId) then
                leijiExp = exp + leijiExp
                table.insert(expList, exp)
            else
                card:stopTimer()
                return
            end
            if exp + currentHero.LianTiNodeExp > currentHero.LvUpExp then
                card:stopTimer()
            else
                currentHero.LianTiNodeExp = currentHero.LianTiNodeExp + exp
                refrehFunc()
                cardInfo[CardShowAttr.eNum].label:setString(NetworkResData:getGoodsCountByModelId(v.goodsModelId) - #expList)
                piaochuang(card, cc.p(50,70), exp)
            end
        end,
        onLongOverCallBack = function()
            if #expList > 0 then
                HttpRequest("Lianti","OneKeyLianti", {currentHero.Id, v.goodsModelId , expList, md5Content(table.concat(expList, "").. IPlatform:getInstance():getConfigItem("LoginKey"))}, responseFunc)
            end
        end
        })

        parent:addChild(card)
        card:setPosition(cc.p(90 + (i - 1) * 150, 100))
        materialCardList[v.goodsModelId] = cardInfo

        local xiaohao = ui.createLabelWithBg({
            bgFilename = getDaibiImage(tonumber(xiaohaoTemple[1])),
            labelStr = xiaohaoTemple[3],
            fontName = _FONT_DEFAULT,
            fontSize = 24,
            color = ColorList.ccGold,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate = 1.1,
            needShadow = true
        })
        xiaohao:setPosition(cc.p(20, -20))
        card:addChild(xiaohao)

    end
    --一键升级
    local oneKeyBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("一键五级"),
        position = cc.p(555, 200),
        clickAction = function()
            LoadingWait:begin(self)
            HttpRequest("Lianti","OneKeyFiveLvLianti", {tempSlot},function(event)
                LoadingWait:ends()
                if event and event.Status == 0 then
                    local heroValue = event.Value.LiantiInfo
                    currentHero.Id = heroValue.HeroId
                    local isUp = (currentHero.LiantiLv < heroValue.LiantiLv)
                    currentHero.LiantiLv = heroValue.LiantiLv
                    currentHero.LvUpExp = heroValue.LvUpExp
                    currentHero.LianTiNodeExp = heroValue.LianTiNodeExp
                    currentHero.LianTiNodeId = heroValue.LianTiNodeId
                    NetworkResData:modifyHeroItem(currentHero)
                    refrehFunc(nil, true)

                    --刷新材料的个数
                    for i,v in pairs(materialCardList) do
                        v[CardShowAttr.eNum].label:setString(NetworkResData:getGoodsCountByModelId(i))
                    end
                end
            end)
        end
    })
    parent:addChild(oneKeyBtn)

end

--- 导航列表中选中记录改变时刷新页面
function PlayerFormationLayer:refreshOnSelItemChanged()
    local isMatePage = false
    if (self.mSelectedIndex == self.mFormationInfo.slotCount) then -- 小伙伴
        isMatePage = true
        self.mSlotNode:setVisible(false)
        self.mSlotNode:setPosition(cc.p(1000, 1000))  -- 把显示卡槽相关的控件移动到显示区域以外去。
        self.mMateNode:setVisible(true)
        self.mMateNode:setPosition(cc.p(self.mSmallHeroBgSize.width + 10, 0))

        if self.mMateNode:getChildrenCount() == 0 then  -- 如果改Node上没有子控件，表示还没有创建小伙伴相关的内容
            self:createMateLayer()
        else -- 表示只需要刷新小伙伴信息
            self:refreshMateLayer()
        end
    else
        self.mSlotNode:setVisible(true)
        self.mSlotNode:setPosition(cc.p(self.mSmallHeroBgSize.width + 10, 0))
        self.mMateNode:setVisible(false)
        self.mMateNode:setPosition(cc.p(1000, 1000))  -- 把显示小伙伴相关的控件移到显示区域以外去。

        -- 刷新当前选中卡槽的 战、攻、防、血 属性
        self:refreshSlotAttr()
        -- 刷新卡槽详细信息
        self.mDetailView:reloadPage()
    end
    -- 设置标题
    if self.mTitleLabel then
        self.mTitleLabel:setString(isMatePage and TR("小伙伴") or TR("队伍"))
    end

    -- 刷新tab导航按钮的小红点
    self:refreshTabButtonBubble()
    -- 执行该页面当前的新手引导
    self:executeGuide()
end

--- 刷新当前选中卡槽的 先手、攻、防、血 属性
function PlayerFormationLayer:refreshSlotAttr()
    local haveHero = self:slotHaveHero(self.mSelectedIndex)
    local tempSlot = haveHero and self.mFormationInfo.SlotInfos[self.mSelectedIndex] or nil

    local tempFAP = tempSlot and tempSlot.Property and tempSlot.Property.FAP or 0
    self.mFAPLabel:setString(string.format(TR("战力:%s"), NumberToBigUnit(tempFAP)))

    local property = tempSlot and tempSlot.Property or nil
    if property then
        -- 先手值
        self.mSlotFAPLabel:setString(string.formatNumberThousands(property.FSP))

        -- 攻 AP = AP1 * (APR1 / 10000) + AP2 * (APR2 / 10000 + 1) + APAdd
        local APValue = property.AP1 * (property.APR1 / 10000) + property.AP2 * (property.APR2 / 10000 + 1) + property.APAdd
        APValue = APValue + property.APHero * (property.APHeroR / 10000)
        self.mSlotAPLabel:setString(string.formatNumberThousands(APValue))

        -- 防御 DEF = DEF1 * (DEFR1 / 10000) + DEF2 * (DEFR2 / 10000 + 1) + DEFAdd
        local DEFValue = property.DEF1 * (property.DEFR1 / 10000) + property.DEF2 * (property.DEFR2 / 10000 + 1) + property.DEFAdd
        DEFValue = DEFValue + property.DEFHero * (property.DEFHeroR / 10000)
        self.mSlotDEFLabel:setString(string.formatNumberThousands(DEFValue))

        -- 血 HP = HP1 * (HPR1 / 10000) + HP2 * (HPR2 / 10000 + 1) + HPAdd
        local HPValue = property.HP1 * (property.HPR1 / 10000) + property.HP2 * (property.HPR2 / 10000 + 1) + property.HPAdd
        HPValue = HPValue + property.HPHero * (property.HPHeroR / 10000)
        HPValue = HPValue + APValue * (property.APToHPHeroR / 10000)
        self.mSlotHPLabel:setString(string.formatNumberThousands(HPValue))

    else
        self.mSlotFAPLabel:setString("") -- 战
        self.mSlotAPLabel:setString("")  -- 攻
        self.mSlotDEFLabel:setString("") -- 防
        self.mSlotHPLabel:setString("")  -- 血
    end
end

-- 获取当前卡槽上的装备
function PlayerFormationLayer:getSlotEquip(needTreasure)
    local equipInfos = {}
    local tempSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if tempSlot then
        if tempSlot.Helmet and tempSlot.Helmet.EquipModelId then
            equipInfos[tempSlot.Helmet.EquipModelId] = tempSlot.Helmet
        end
        if tempSlot.Weapon and tempSlot.Weapon.EquipModelId then
            equipInfos[tempSlot.Weapon.EquipModelId] = tempSlot.Weapon
        end
        if tempSlot.Necklace and tempSlot.Necklace.EquipModelId then
            equipInfos[tempSlot.Necklace.EquipModelId] = tempSlot.Necklace
        end
        if tempSlot.Clothes and tempSlot.Clothes.EquipModelId then
            equipInfos[tempSlot.Clothes.EquipModelId] = tempSlot.Clothes
        end
        -- 宝物
        if needTreasure then
            if tempSlot.Book and tempSlot.Book.TreasureModelId then
                equipInfos[tempSlot.Book.TreasureModelId] = tempSlot.Book
            end
            if tempSlot.Horse and tempSlot.Horse.TreasureModelId then
                equipInfos[tempSlot.Horse.TreasureModelId] = tempSlot.Horse
            end
        end
    end
    return equipInfos
end

-- 删除在本页面打开的模态layer
function PlayerFormationLayer:removeModalLayer()
    if (self.mModalLayer) then
        self:removeChild(self.mModalLayer)
        self.mModalLayer = nil
    end
end

function PlayerFormationLayer:slotHavePrMember(slotId, prModelItem, isMateSlot)
    if not prModelItem then
        return false
    end

    local function getSlotEquip()
        local ret = {}
        local tempSlotId = (type(slotId) == "number") and slotId or tonumber(slotId)
        if (self.mFormationInfo.SlotInfos[tempSlotId]) then
            local slotInfo = self.mFormationInfo.SlotInfos[tempSlotId]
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
    local function getSlotTreasure()
        local ret = {}
        local tempSlotId = (type(slotId) == "number") and slotId or tonumber(slotId)
        if (self.mFormationInfo.SlotInfos[tempSlotId]) then
            local slotInfo = self.mFormationInfo.SlotInfos[tempSlotId]
            if (slotInfo.Book and IdIsValid(slotInfo.Book.Id)) then
                ret[slotInfo.Book.TreasureModelId] = slotInfo.Book.Id
            end
            if (slotInfo.Horse and IdIsValid(slotInfo.Horse.Id)) then
                ret[slotInfo.Horse.TreasureModelId] = slotInfo.Horse.Id
            end
        end
        return ret
    end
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

    local equipList = not isMateSlot and getSlotEquip() or {}  -- 卡槽上的装备
    local treasureList = not isMateSlot and getSlotTreasure() or {} -- 卡槽上的宝物
    local heroList = getFormationHero() -- 已上阵的学员

    local function listHaveOne(srcList, findList)
        local ret = false
        for _, item in pairs(findList) do
            if srcList[item] then
                ret = true
                break
            end
        end
        return ret
    end

    if (prModelItem.typeID == ResourcetypeSub.eHero) then     -- 学员搭配是用“,”分隔的一组模型id
        local prMemberList = ConfigFunc:getPrMember(prModelItem)
        for _, item in pairs(prMemberList) do
            if not listHaveOne(heroList, item) then
                return false
            end
        end
    else    -- 装备和宝物，只有一个装备或宝物的模型Id
        local prMemberList = ConfigFunc:getPrMember(prModelItem)
        if ResourceSubIsEquip(prModelItem.typeID) then
            if not listHaveOne(equipList, prMemberList[1]) then
                return false
            end
        elseif ResourceSubIsTreasure(prModelItem.typeID) then
            if not listHaveOne(treasureList, prMemberList[1]) then
                return false
            end
        else
            return false
        end
    end
    return true
end

--- 学员卡槽位是否已开启
function PlayerFormationLayer:slotIsOpen(slotIndex, isMateIndex)
    if not self.mIsMyself and self:slotHaveHero(slotIndex, isMateIndex) then
        return true
    end
    local tempVip = self.mFormationInfo.PlayerInfo.Vip or 0
    if self.mIsMyself then
        tempVip = NetworkResData:getPlayerInfo().Vip
    end
    
    local tempStarId = self.mFormationInfo.PlayerInfo.StarId
    return slotIsOpen(slotIndex, isMateIndex, tempStarId, tempVip)
end

--- 学员卡槽位是否已装配学员
function PlayerFormationLayer:slotHaveHero(soltIndex, isMateIndex)
    if isMateIndex then
        return self.mFormationInfo.MateInfos[soltIndex] and IdIsValid(self.mFormationInfo.MateInfos[soltIndex].HeroId)
    else
        return self.mFormationInfo.SlotInfos[soltIndex] and IdIsValid(self.mFormationInfo.SlotInfos[soltIndex].HeroId)
    end
end

--- 卡槽上是否已有装备
function PlayerFormationLayer:slotHaveEquip(soltIndex, equipType)
    if not self:slotHaveHero(soltIndex) or not equipType then
        return false
    end

    local showSlot = self.mFormationInfo.SlotInfos[self.mSelectedIndex]
    if (equipType == ResourcetypeSub.eHelmet) then
        return showSlot.Helmet and IdIsValid(showSlot.Helmet.Id) or false
    elseif (equipType == ResourcetypeSub.eWeapon) then
        return showSlot.Weapon and IdIsValid(showSlot.Weapon.Id) or false
    elseif (equipType == ResourcetypeSub.eNecklace) then
        return showSlot.Necklace and IdIsValid(showSlot.Necklace.Id) or false
    elseif (equipType == ResourcetypeSub.eClothes) then
        return showSlot.Clothes and IdIsValid(showSlot.Clothes.Id) or false
    elseif (equipType == ResourcetypeSub.eBook) then
        return showSlot.Book and IdIsValid(showSlot.Book.Id) or false
    elseif (equipType == ResourcetypeSub.eHorse) then
        return showSlot.Horse and IdIsValid(showSlot.Horse.Id) or false
    end

    return false
end

-- 获取 上阵主将 的羁绊信息列表
function PlayerFormationLayer:getFormationHeroPrInfos()
    local ret = {}
    for index, item in pairs(self.mFormationInfo.SlotInfos) do
        if (item.HeroModelId and item.HeroModelId > 0 and IdIsValid(item.HeroId)) then
            local tempIndex = #ret + 1
            ret[tempIndex] = {}
            ret[tempIndex].slotId = item.SlotId or index
            ret[tempIndex].isMate = false
            ret[tempIndex].heroModelId = item.HeroModelId
            ret[tempIndex].heroPrInfo = ConfigFunc:getHeroPrInfos(item.HeroModelId)
        end
    end
    return ret, #ret
end

--- ================  子类可以实现的函数 =========================
--- 调用选择学员列表页面
function PlayerFormationLayer:choiceHero()
    -- Todo，子类实现该函数
end

--- 调用选择宠物列表页面
function PlayerFormationLayer:choicePet()
    -- Todo，子类实现该函数
end

--- 调用选择装备列表页面
function PlayerFormationLayer:choiceEquipment(equipType)
    -- Todo，子类实现该函数
end

--- 调用选中新妖灵页面
function PlayerFormationLayer:choiceNewWraith()
    -- Todo，子类实现该函数
end

--- 创建一键上阵按钮
function PlayerFormationLayer:createOneKeyReplace()
    -- todo 由子类处理该函数
end

--- 创建一键强化装备按钮
function PlayerFormationLayer:createOneKeyEquipLvUp()
    -- todo 由子类处理该函数
end

--- 点击主角技能的处理函数
function PlayerFormationLayer:dealMainHeroSkillClick(skillIndex)
    -- todo 由子类处理该函数
end

--- 创建装备属性页的操作按钮（替换、强化、洗炼）
function PlayerFormationLayer:createEquipOptBtn(parent, parentSize, resTypeSub, equipData)
    -- todo 由子类处理该函数
end

--- 创建新妖灵进化和升级按钮
function PlayerFormationLayer:createNewWraithOptBtn(parent, parentSize)
    -- Todo 由子类处理该函数
end

--- 创建宝石页面的操作按钮(更换、升级)
function PlayerFormationLayer:createGemOptBtn(parent, parentSize)
    -- Todo 由子类处理该函数
end

--- 创建学员属性页的操作按钮（强化、突破）
function PlayerFormationLayer:createHeroOptBtn(parent, parentSize)
    -- todo 由子类处理该函数
    print("PlayerFormationLayer:createHeroOptBtn")
end

--- 创建更换学员按钮
function PlayerFormationLayer:createHeroReplaceBtn()
    -- todo 由子类处理该函数
end

--- 更换小伙伴
function PlayerFormationLayer:replaceMate(mateSlotIndex)
    -- todo 由子类处理该函数
end

--- 卸下小伙伴
function PlayerFormationLayer:takeOffMate(mateSlotIndex)
    -- todo 由子类处理该函数
end

--- 炼体
function  PlayerFormationLayer:createLianti( ... )
    -- 由子类处理该函数
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function PlayerFormationLayer:executeGuide()
    if not self.enterOK_ then
        return
    end
    local function createGuideLayer(eventId)
        if not tolua.isnull(self.mGuideLayer) then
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
            self:addChild(self.mGuideLayer)
        end
    end
    self.mNeedGuide = true
    self.mSmallSliderView:setTouchEnabled(false)
    self.mBigSliderView:setTouchEnabled(false)
    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if eventId == 1071 -- 箭头指向2号位的选项框
            or eventId == 1091 -- 箭头指向3号位的选项框（1331）
            or eventId == 110 -- 箭头指向队伍界面上的关闭按钮
            or eventId == 1232 -- 箭头指向武器装备位
            or eventId == 1234  -- 箭头指向“强化”按钮
            or eventId == 1238  -- 箭头指向头部装备位
            or eventId == 1242  -- 指头装备界面右上角的关闭按钮，返回节点选择界面
            or eventId == 7606  -- 箭头指向“一键装备”按钮
            or eventId == 76061 -- 剪头指向一键强化
            or eventId == 7607 then -- 箭头指向“关闭”按钮，返回战斗节点界面

        -- 先把选择的位置确保在第一个位置
        if eventId == 1232 -- 箭头指向武器装备位
                or eventId == 1238 then -- 箭头指向头部装备位
            self.mBigSliderView:setSelectItemIndex(0)
        end
        createGuideLayer(eventId)
        return
    elseif otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
        -- 人物升级
        if eventId == 11862 -- 箭头指向升级按钮
                -- 人物突破
                or eventId == 1622 -- 点击“突破”按钮
                -- 第四号位开启
                or eventId == 1903 -- 箭头指向尚未上阵角色的四号位
                -- 夺宝
                or eventId == 184 -- 箭头指向“装备”页签
                or eventId == 185 -- 箭头指向“一键装备”按钮
                or eventId == 187 -- 箭头指向队伍界面的右上角关闭按钮
                then

            if eventId == 11862 then -- 箭头指向升级按钮
                if self.mSelectedIndex ~= 2 then
                    self.mBigSliderView:setSelectItemIndex(1) -- 确保当前选择的学员是第二个
                end
                if self.mCurrRightPageType ~= self.RightPageType.eHero then -- 确保右边当前选择的是学员页签
                    self.mCurrRightPageType = self.RightPageType.eHero
                    self.mDetailView:switchPage(self.mCurrRightPageType)
                end
            elseif eventId == 1622 then-- 点击“突破”按钮
                if self.mSelectedIndex ~= 1 then
                    self.mBigSliderView:setSelectItemIndex(0) -- 确保当前选择的学员是第一个
                end
                if self.mCurrRightPageType ~= self.RightPageType.eHero then -- 确保右边当前选择的是学员页签
                    self.mCurrRightPageType = self.RightPageType.eHero
                    self.mDetailView:switchPage(self.mCurrRightPageType)
                end
            end
            createGuideLayer(eventId)
            return
        end
    end
    self.mSmallSliderView:setTouchEnabled(true)
    self.mBigSliderView:setTouchEnabled(true)
    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
    self.mNeedGuide = false
end

-- 获取人物头像列表中某卡槽的显示区域
function PlayerFormationLayer:getSmallHeroSlotRect(slotId)
    local tempRect = getControlWorldSpaceRect(self.mSmallSliderView:getItemNode(slotId - 1))
    local tempSize = self:getSmallHeroListItemSize()
    tempRect.width = tempSize.width * Adapter.MinScale
    tempRect.height = tempSize.height * Adapter.MinScale
    return tempRect
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function PlayerFormationLayer:getGuideCrystalRect(eventId)
    if eventId == 1071 then -- 箭头指向2号位的选项框
        return self:getSmallHeroSlotRect(2)
    elseif eventId == 1091 then -- 箭头指向3号位的选项框（1331）
        return self:getSmallHeroSlotRect(3)
    elseif eventId == 110 then -- 箭头指向队伍界面上的关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 1232 then -- 箭头指向武器装备位
        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eWeapon])  -- 武器卡槽
    elseif eventId == 1234 then  -- 箭头指向“强化”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipEnhance])
    elseif eventId == 1238 then  -- 箭头指向头部装备位
        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eHelmet])  -- 头盔卡槽
    elseif eventId == 1242 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 7606  then-- 箭头指向“一键装备”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipOneKey])
    elseif eventId == 76061 then
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eOneKeyEquipLvUp])
    elseif eventId == 7607 then -- 箭头指向“关闭”按钮，返回战斗节点界面
        return getControlWorldSpaceRect(self.mCloseButton)

    --- 非主引导步骤
    elseif eventId == 11862 then -- 箭头指向升级按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eHeroUpdate])  -- self.mDetailView
    elseif eventId == 1622 then -- 点击“突破”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eHeroBreakthrough]) -- -- self.mDetailView
    elseif eventId == 1903 then -- 箭头指向尚未上阵角色的四号位
        if not self:slotHaveHero(4) then
            return self:getSmallHeroSlotRect(4)
        elseif not self:slotHaveHero(5) then
            return self:getSmallHeroSlotRect(5)
        elseif not self:slotHaveHero(6) then
            return self:getSmallHeroSlotRect(6)
        end
    elseif eventId == 184 then -- 箭头指向“装备”页签
        return getControlWorldSpaceRect(self:getDetailViewChangePageBtn(self.RightPageType.eEquipment))
    elseif eventId == 185 then -- 箭头指向“一键装备”按钮
--        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eHorse])  -- 宝物卡槽
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipOneKey])
    elseif eventId == 187 then -- 箭头指向队伍界面的右上角关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function PlayerFormationLayer:getClickRect(eventId)
    if eventId == 1071 then -- 箭头指向2号位的选项框
        return self:getSmallHeroSlotRect(2)
    elseif eventId == 1091 then -- 箭头指向3号位的选项框（1331）
        return self:getSmallHeroSlotRect(3)
    elseif eventId == 110 then -- 箭头指向队伍界面上的关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 1232 then -- 箭头指向武器装备位
        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eWeapon])  -- 武器卡槽
    elseif eventId == 1234 then  -- 箭头指向“强化”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipEnhance])
    elseif eventId == 1238 then  -- 箭头指向头部装备位
        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eHelmet])  -- 头盔卡槽
    elseif eventId == 1242 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 7606  then-- 箭头指向“一键装备”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipOneKey])
    elseif eventId == 76061 then
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eOneKeyEquipLvUp])
    elseif eventId == 7607 then -- 箭头指向“关闭”按钮，返回战斗节点界面
        return getControlWorldSpaceRect(self.mCloseButton)

        --- 非主引导步骤
    elseif eventId == 11862 then -- 箭头指向升级按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eHeroUpdate])
    elseif eventId == 1622 then -- 点击“突破”按钮
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eHeroBreakthrough])
    elseif eventId == 1903 then -- 箭头指向尚未上阵角色的四号位
        if not self:slotHaveHero(4) then
            return self:getSmallHeroSlotRect(4)
        elseif not self:slotHaveHero(5) then
            return self:getSmallHeroSlotRect(5)
        elseif not self:slotHaveHero(6) then
            return self:getSmallHeroSlotRect(6)
        end
    elseif eventId == 184 then -- 箭头指向“装备”页签
        return getControlWorldSpaceRect(self:getDetailViewChangePageBtn(self.RightPageType.eEquipment))
    elseif eventId == 185 then -- 箭头指向“一键装备”按钮
--        return getControlWorldSpaceRect(self.mSlotEquipCardList[ResourcetypeSub.eHorse]) -- 御驾卡槽
        return getControlWorldSpaceRect(self.mOperateBtnList[OperateBtnTag.eEquipOneKey])
    elseif eventId == 187 then -- 箭头指向队伍界面的右上角关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function PlayerFormationLayer:nextStep(eventId, guideId)
    print("PlayerFormationLayer:nextStep eventId, guideId:", eventId, guideId)
    if eventId == 11862  -- 箭头指向升级按钮
            or eventId == 1622  -- 点击“突破”按钮
            -- 装备第三个人物
            or eventId == 1903 -- 箭头指向尚未上阵角色的四号位
            -- 夺宝
            or eventId == 184 -- 箭头指向“装备”页签
            or eventId == 185 -- 箭头指向“一键装备”按钮
            or eventId == 187 -- 箭头指向队伍界面的右上角关闭按钮
            then
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end
    self:executeGuide()
end

return PlayerFormationLayer
