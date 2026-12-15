--[[
    文件名：MateInfoLayer
	描述：小伙伴信息页面，在这个页面有更换和卸下小伙伴的入口
	创建人：liaoyuangang
	创建时间：2014.09.10
-- ]]
require("Config.AttackModel")
require("Config.HeroLvRelation")
require("Config.HeroModel")

--[[
-- 参数 params 中的各项为：
    {
        mateSlotId = 1,             -- 小伙伴卡槽Id

        onTakeOffCallback = nil,    -- 点击卸下小伙伴的回调函数
        onReplaceCallback = nil,    -- 点击更换小伙伴的回调函数
        onCloseCallback = nil,      -- 关闭该窗体时通知调用者的回调函数
    }
--]]
local MateInfoLayer = class("MateInfoLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_37.png",
        title           = TR("小伙伴信息"),
        showPlayerAttrs = {},
        closeBtnImage   = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            end
            self:removeFromParent()
        end,
    }))
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()
local NameFontSize = 26     -- 名称字体大小
local IntroFontSize = 24    -- 描述的字体大小

local PrColor = cc.c3b(0x6C, 0x01, 0x01)        -- 羁绊点亮时的颜色
local NotPrColor = cc.c3b(0x58, 0x50, 0x45)     -- 羁绊未点亮的颜色
local CCIntroColor = ColorList.ccBlack          -- 阵容描述文字的颜色
local IntroColor = ColorList.black              -- 阵容描述文字颜色的字符串表达

function MateInfoLayer:ctor(params)
    self.mMateSlotId = params.mateSlotId
    self.onTakeOffCallback = params.onTakeOffCallback
    self.onReplaceCallback = params.onReplaceCallback
    self.onCloseCallback = params.onCloseCallback

    -- 重新设置基类中控件的位置
    if self.mTitleSprite then
        self.mTitleSprite:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.86))
    end
    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.84))
        self.mBgSprite:addChild(tempSprite)

        self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.86))
        self.mTitleLabel:setColor(ColorList.ccWhite)
    end
    if self.mCloseButton then
        self.mCloseButton:setPosition(cc.p(self.mBgSize.width * 0.92, self.mBgSize.height * 0.9))
    end

    local formationInfo = NetworkResData:getFormationInfo(false)
    self.mMateInfo = (formationInfo and formationInfo.MateInfos and formationInfo.MateInfos[self.mMateSlotId]) or {}
    self.mHeroInfo = (self.mMateInfo.HeroId and NetworkResData:getHero(self.mMateInfo.HeroId)) or nil
    if not self.mHeroInfo then
        self.mHeroInfo = {
            Id = self.mMateInfo.HeroId or EMPTY_ENTITY_ID,
            HeroModelId = tonumber(self.mMateInfo.HeroModelId) or 0,
            Lv = tonumber(self.mMateInfo.Lv) or 1,
            Step = tonumber(self.mMateInfo.Step) or 0,
            DemonLv = tonumber(self.mMateInfo.DemonLv) or 0,
            RebornId = tonumber(self.mMateInfo.RebornId) or 0,
        }
    end

    -- 创建小伙伴卡牌
    local cardNode = require("Common.CardNode").new({isBigCard = true, isTouchEnabled = false,})
    local cardShowAttr = {CardShowAttr.eLevel, CardShowAttr.eStep,
        CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eHeroRace, CardShowAttr.eStar, CardShowAttr.eRebirth}
    if (tonumber(self.mHeroInfo.HeroModelId) or 0) > 0 then
        cardNode:setHero(self.mHeroInfo, cardShowAttr, true)
    end
    cardNode:setPosition(cc.p(self.mBgSize.width * 0.22, self.mBgSize.height * 0.43))
    self.mBgSprite:addChild(cardNode)

    -- 页面右边部分的大小
    self.mRightSize = cc.size(self.mBgSize.width * 0.55, self.mBgSize.height * 0.8)
    -- 管理页面右边部分的node
    local rightNode = cc.Node:create()
    rightNode:setPosition(cc.p(self.mBgSize.width * 0.4, 20))
    self.mBgSprite:addChild(rightNode)

    local heroModel = HeroModel.items[self.mHeroInfo.HeroModelId]  -- 当前学员模型
    -- ========================== 创建 攻、防、血 属性控件 =========================
    require("Hero.GetHeroAttribute")
    local currentHeroLvInfor = heroModel and GetHeroAttribute:getHeroTotalInfor(self.mHeroInfo.Id, self.mHeroInfo.HeroModelId, self.mHeroInfo.Lv, self.mHeroInfo.Step, self.mHeroInfo.DemonLv) or nil
    local attrList = {
        {
            name = TR("先"),
            imageName = "c_21.png",
            value = currentHeroLvInfor and currentHeroLvInfor.FSP or 0,
        },
        {
            name = TR("血"),
            imageName = "c_24.png",
            value = currentHeroLvInfor and currentHeroLvInfor.HP or 0,
        },
        {
            name = TR("攻"),
            imageName = "c_22.png",
            value = currentHeroLvInfor and currentHeroLvInfor.AP or 0,
        },
        {
            name = TR("防"),
            imageName = "c_23.png",
            value = currentHeroLvInfor and currentHeroLvInfor.DEF or 0,
        },
    }
    local tempSize = ui.getImageSize("c_12.png")
    local startPosX = 100
    local startPosY = self.mRightSize.height - tempSize.height / 2 - 10
    for index, item in pairs(attrList) do
        local posX = startPosX + math.mod((index - 1), 2)  * 250
        local posY = startPosY - math.floor((index - 1) / 2) * 40

        -- 创建显示属性的背景
        local tempBgSprite = cc.Sprite:create("c_12.png")
        tempBgSprite:setPosition(cc.p(posX, posY))
        rightNode:addChild(tempBgSprite)

        -- 创建属性的标识和名字
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = item.imageName,   -- 背景图片的文件名
            labelStr = item.name,       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = _FONT_TITLE,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = ColorList.ccWhite,  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 1.05,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true,                  -- 是否需要阴影
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(10, tempSize.height / 2))
        tempBgSprite:addChild(tempSprite)
        -- 值
        tempLabel = ui.newLabel({
            text = tostring(item.value),        -- 显示的内容
            font = _FONT_DEFAULT,                -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 26,                          -- 显示字体的大小,默认为24号字
            color = cc.c3b(0xF5, 0xC5, 0x35),   -- 显示的颜色，默认为 ColorList.ccWhite
            outlineColor = nil,                 -- 描边的颜色，可选设置，不设置表示不需要描边
            outlineSize = 0,                    -- 描边的大小，可选设置，如果 outlineColor 为nil，该参数无效，默认为 1
            align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = tempSize.width * 0.4 + 10,           -- x坐标， 默认为0
            y = tempSize.height / 2,            -- y坐标，默认为0
            dimensions = cc.size(150, 40),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(tempLabel)
    end

    -- 创建 攻、防、血 属性控件与滚动控件的分割线
    local tempSprite = cc.Sprite:create("c_19.png")
    tempSprite:setAnchorPoint(cc.p(0, 0.5))
    tempSprite:setPosition(cc.p(0, self.mRightSize.height - tempSize.height - 60))
    rightNode:addChild(tempSprite)

    -- ========================== 创建滑动部分控件 ScrollView=========================
    local scrViewWidth, scrViewHeight = self.mRightSize.width, self.mRightSize.height - tempSize.height - 140
    local tempScrView = ccui.ScrollView:create()
    tempScrView:setContentSize(cc.size(scrViewWidth, scrViewHeight))
    tempScrView:setPosition(cc.p(0, 70))
    tempScrView:setDirection(ccui.ScrollViewDir.vertical);
    rightNode:addChild(tempScrView)
    -- 滚动页面上显示控件的parent
    local parentNode = cc.Layer:create()
    parentNode:setPosition(cc.p(0, 0))
    tempScrView:addChild(parentNode)
    local parentPosY = 0

    -- 创建标题与分割线
    local function createTitleAndSpace(title, needSpace)
        if needSpace then
            local tempSprite = cc.Sprite:create("c_19.png")
            tempSprite:setAnchorPoint(cc.p(0, 0.5))
            tempSprite:setPosition(cc.p(0, parentPosY))
            parentNode:addChild(tempSprite)
            parentPosY = parentPosY - 20
        end
        if title and title ~= "" then
            local tempLabel = ui.newLabel({
                text = title,
                size = NameFontSize,
                color = CCIntroColor,
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = 0,
                y = parentPosY,
                dimensions = cc.size(150, 40),
            })
            tempLabel:setAnchorPoint(cc.p(0, 1))
            parentNode:addChild(tempLabel)
            parentPosY = parentPosY - 40
        end
    end

    -- ======================== 攻击技能 ======================
    parentPosY = parentPosY - 10
    createTitleAndSpace(TR("攻击技能"), false)

    local function createSkillInfo(skillItem, bgImg)
        if not skillItem then
            return
        end

        -- 显示技能图标和名称
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = bgImg,   -- 背景图片的文件名
            labelStr = skillItem.name,     -- 需要显示的字符串
            fontSize = NameFontSize,     -- 字体大小(可选参数), 默认为24
            fontName = _FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 150,   --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = PrColor,        --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 1.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
        })
        tempSprite:setPosition(cc.p(30, parentPosY))
        tempSprite:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempSprite)
        parentPosY = parentPosY - 40

        tempLabel = ui.newLabel({
            text = skillItem.intro,
            size = IntroFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 75,
            y = parentPosY,
--            dimensions = cc.size(scrViewWidth - 80, 50),
        })
        tempLabel:setMaxLineWidth(scrViewWidth - 110)
        tempLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(tempLabel)

        local tempSize = tempLabel:getDimensions()
        parentPosY = parentPosY - tempLabel:getContentSize().height
    end

    local heroTalModel = HeroTalRelation.items[self.mHeroInfo.HeroModelId] and HeroTalRelation.items[self.mHeroInfo.HeroModelId][self.mHeroInfo.Step] or nil
    local heroTalId = heroTalModel and heroTalModel.TALModelID or nil
    local talItem = heroTalId and TalModel.items[heroTalId] or nil
    -- 普通攻击
    if talItem and talItem.NAID > 0 then
        createSkillInfo(AttackModel.items[talItem.NAID], "c_97.png")
    elseif heroModel and heroModel.NAID then
        createSkillInfo(AttackModel.items[heroModel.NAID], "c_97.png")
    end
    -- 技能攻击
    if talItem and talItem.RAID > 0 then
        createSkillInfo( AttackModel.items[talItem.RAID], "c_98.png")
    elseif heroModel and heroModel.RAID then
        createSkillInfo( AttackModel.items[heroModel.RAID], "c_98.png")
    end
    parentPosY = parentPosY - 15

    -- 技能攻击与羁绊控件之间的分割线
    createTitleAndSpace(TR("羁绊"), true)
    -- 羁绊
    local heroPrInfos = ConfigFunc:getHeroPrInfos(self.mHeroInfo.HeroModelId)
    for prIndex, prItem in ipairs(heroPrInfos) do
        local prNameWidth = 120
        local havePr = NetworkResData:slotHavePrMember(self.mMateSlotId, prItem, true)
        local nameColor = havePr and PrColor or NotPrColor
        local introColor = havePr and PrColor or NotPrColor

        -- 搭配的名称
        local nameLabel = ui.newLabel({
            text = prItem.name,
            size = IntroFontSize,
            color = nameColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 40,
            y = parentPosY,
            dimensions = cc.size(prNameWidth, 40),
        })
        nameLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(nameLabel)

        -- 和搭配的描述
        local introLabel = ui.newLabel({
            text =  ConfigFunc:getPrIntro({
                heroId = self.mHeroInfo.Id,
                prModelId = prItem.ID,
                slotId = self.mMateSlotId,
                isMateSlot = true,
            }),
--            text = prItem.intro,
            size = IntroFontSize,
            color = nameColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 40 + prNameWidth,
            y = parentPosY,
--            dimensions = cc.size(scrViewWidth - prNameWidth - 30, 40),
        })
        introLabel:setAnchorPoint(cc.p(0, 1))
        introLabel:setMaxLineWidth(scrViewWidth - prNameWidth - 50)
        parentNode:addChild(introLabel)
        parentPosY = parentPosY - introLabel:getContentSize().height - 10
    end

    -- ======================= 天赋突破 ============================
    if (heroModel) then
        createTitleAndSpace(TR("天赋突破"), true)

        require("Config.HeroTalRelation")
        local heroTals = DeleteTableKey(HeroTalRelation.items[heroModel.ID])
        if heroTals then
            table.sort(heroTals, function(item1, item2)
                return item1.step < item2.step
            end)
            for index, item in ipairs(heroTals) do
                require("Config.TalModel")
                local prNameWidth = 120
                local isUnlock = self.mHeroInfo.Step >= item.step
                -- 搭配的名称
                local nameLabel = ui.newLabel({
                    text = item.TALName,
                    size = IntroFontSize,
                    color = isUnlock and PrColor or NotPrColor,
                    font = _FONT_DEFAULT,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_TOP,
                    x = 40,
                    y = parentPosY,
                    dimensions = cc.size(prNameWidth, 40),
                })
                nameLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(nameLabel)

                local tempTal = TalModel.items[item.TALModelID]
                -- 描述
                local introLabel = ui.newLabel({
                    text = tempTal.intro,
                    size = IntroFontSize,
                    color = isUnlock and PrColor or NotPrColor,
                    font = _FONT_DEFAULT,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_TOP,
                    x = 40 + prNameWidth,
                    y = parentPosY,
                })
                introLabel:setMaxLineWidth(scrViewWidth - prNameWidth - 90)
                introLabel:setAnchorPoint(cc.p(0, 1))
                parentNode:addChild(introLabel)
                parentPosY = parentPosY - introLabel:getContentSize().height - 10
            end
        else
            parentPosY = parentPosY - 60
        end
    end
    -- ================= 学员小传 ======================
    if (heroModel) then
        createTitleAndSpace(TR("人物简介"), true)

        local introLabel = ui.newLabel({
            text = heroModel.intro,
            size = IntroFontSize,
            color = CCIntroColor,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 40,
            y = parentPosY,
        })
        introLabel:setMaxLineWidth(scrViewWidth - 90)
        introLabel:setAnchorPoint(cc.p(0, 1))
        parentNode:addChild(introLabel, 1)
        parentPosY = parentPosY - introLabel:getContentSize().height - 10
    end

    -- 重新设置parentNode的位置
    local offset = math.abs(parentPosY)
    offset = scrViewHeight > offset  and scrViewHeight or offset
    parentNode:setPosition(cc.p(0, offset))
    tempScrView:setInnerContainerSize(cc.size(scrViewWidth, offset))
    tempScrView:jumpToTop()

    local function GoToStepOrReborn( type )
        -- body
        local parent = self:getParent()
        local data = {
            mateSlotId = self.mMateSlotId,
            onTakeOffCallback = self.onTakeOffCallback,
            onReplaceCallback = self.onReplaceCallback,
            onCloseCallback = self.onCloseCallback,
        }
        local HeroInfo = self.mHeroInfo
        self:removeFromParent()
        local sharedDirector = cc.Director:getInstance()
        sharedDirector:pushScene(require("Hero.HeroUpdateScene").new(type,HeroInfo, function()
            sharedDirector:popScene()
            parent:addChild(require("Formation.MateInfoLayer").new(data))
        end))
    end

    -- ======================== 创建替换和卸下按钮   =======================
    local optBtnInfo = {
        {
            text = TR("更换"),
            clickAction = function()
                if self.onReplaceCallback then
                    self.onReplaceCallback(self, self.mMateSlotId)
                end
            end
        },
        {
            text = TR("卸下"),
            clickAction = function()
                if self.onTakeOffCallback then
                    self.onTakeOffCallback(self, self.mMateSlotId)
                end
            end
        },
        {
            text = TR("突破"),
            clickAction = function()
                GoToStepOrReborn(2)
            end
        },
--        {
--            text = TR("转生"),
--            clickAction = function()
--                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eZhuanSheng)
--                if not isOpen then
--                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
--                    return
--                end
--
--                require("Config.HeroModel")
--                local tempModel = HeroModel.items[self.mMateInfo.HeroModelId]
--                if not tempModel or getColorLvByQuality(tempModel.quality) < 5 then
--                    ui.showFlashView({parent = self, text = TR("橙色和橙色以上人物才能转生"),})
--                    return
--                end
--                GoToStepOrReborn(3)
--            end
--        },
    }
    local startPosX = (self.mRightSize.width - (#optBtnInfo - 1) * 130) / 2 - 20
    for index, item in ipairs(optBtnInfo) do
        item.normalImage = "c_8.png"
        item.fontSize = 20
        item.fontName = _FONT_BUTTON
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.outlineSize = 2
        item.position = cc.p(startPosX + (index - 1) * 130, 35)
        local tempBtn = ui.newButton(item)
        rightNode:addChild(tempBtn)
    end
end

return MateInfoLayer