--[[
    filename: BagExHero
    description: 背包->人物相关
    date: 2015.07.23

    author: 杨科
    email:  h3rvgo@gmail.com
-- ]]

local Ctrl = require("Common.Ctrl")
require("Hero.GetHeroAttribute")

local soundID = 0


local colorRedWine = "{8A0604}"  -- 属性显示的红色
local PrColor = cc.c3b(0x1F, 0x92, 0x00)        -- 羁绊点亮时的颜色
local NotPrColor = cc.c3b(0x58, 0x50, 0x45)     -- 羁绊未点亮的颜色

-- 创建[人物]需要展示的信息
local function createHeroInfoNodes(self, data)
    dump("创建人物信息")
    stopEffect(soundID)

    local itemTable = {}

    local heroModel = HeroModel.items[data.HeroModelId]
    if not heroModel then
        return itemTable
    end

    local inFormation, inPartner, slotIndex = NetworkResData:heroInFormation(data.Id)

    -- item宽度
    local itemWidth = self.mGoodsInfoViewSize.width

    -----------------------------------------------------------
    -- 基本信息节点
    local heroData = GetHeroAttribute:getHeroTotalInfor(data.Id, data.HeroModelId, data.Lv, data.Step, data.DemonLv)
    local attrs = {
        {name = "FSP", value = heroData.FSP},
        {name = Fightattr.eAP, value = heroData.AP},
        {name = Fightattr.eDEF, value = heroData.DEF},
        {name = Fightattr.eHP, value = heroData.HP},
    }
    local labelNodes = self:createAttrNodes(attrs, false)
    local stackCount = tonumber(data._stackCount or data.Num) or 1
    if stackCount > 1 then
        local cntLabel = ui.newLabel{
            text = string.format("Số lượng:%s%s", colorRedWine, tostring(stackCount)),
            size = 24,
            color = ColorList.ccBlack,
        }
        cntLabel:setAnchorPoint(cc.p(0, 1))
        table.insert(labelNodes, cntLabel)
    end

    -- 计算需要的高度
    local itemHeight = 120
    if table.nums(labelNodes) > 4 then
        itemHeight = 120 + 26 * math.ceil((table.nums(labelNodes) - 4) / 2)
    end

    -- 创建item
    local baseInfoItem = self:createInfoItem(itemHeight)
    table.insert(itemTable, baseInfoItem)

    -- 排布位置
    local xPos, xOffset = 150, 200
    local yPos, yOffset = itemHeight - 60, -26
    for i = 1, #labelNodes do
        labelNodes[i]:setPosition(xPos + ((i - 1)%2) * xOffset, yPos + math.floor((i - 1)/2) * yOffset)
        baseInfoItem:addChild(labelNodes[i])
    end

    -- 名称底图
    local nameBgFrame = ui.newSprite("c_11.png")
    nameBgFrame:setPosition(itemWidth / 2, itemHeight - 30)
    baseInfoItem:addChild(nameBgFrame)

    local name = string.format("%s%s%s+%s",
        data.Lv,            -- 等级
        GetColorByQuality(heroModel.quality, 2,true), -- 品质颜色
        heroModel.name,     -- 名字
        data.Step)          -- 突破等级
    local nameLabel = ui.newLabel{
        text = name,
        font = isNeedDefault(data.HeroModelId) and _FONT_DEFAULT or _FONT_PANGWA,
        size = 25,
        x    = itemWidth / 2,
        y    = itemHeight - 32,
    }
    baseInfoItem:addChild(nameLabel)

    -- 小伙伴标识
    if inFormation and inPartner then
        local partnerTag = ui.newSprite("c_194.png")
        partnerTag:setPosition(itemWidth / 2 + 130, itemHeight - 20)
        baseInfoItem:addChild(partnerTag)
    end

    -----------------------------------------------------------
    -- 主角形象节点
    local itemHeight = 300
    local heroViewItem = self:createInfoItem(itemHeight)
    table.insert(itemTable, heroViewItem)

    -- 骨骼动画
    local heroAni = cc.Node:create()
    heroViewItem:addChild(heroAni, 10)

    local figureNode = figure.createFigure({
        heroModelID = data.HeroModelId,
        parent      = heroAni,
        position    = cc.p(150, 40),
        scale       = 0.7,
    })


    -- -- 获取阵营相关的信息
    -- local raceInfo = {
    --     { -- 犬
    --         image = "c_202.png",
    --         raceName = TR("犬"),
    --         raceNameColor = cc.c3b(0xFF, 0x2F, 0x25),
    --     },
    --     { -- 杀
    --         image = "c_215.png",
    --         raceName = TR("杀"),
    --         raceNameColor = cc.c3b(0xB3, 0xFF, 0x99),
    --     },
    --     { -- 奈
    --         image = "c_201.png",
    --         raceName = TR("奈"),
    --         raceNameColor = cc.c3b(0xF9, 0x9E, 0xFF),
    --     },
    -- }
    -- if raceInfo[heroModel.raceID] then
    --     local tempBgImg
    --     local nameOffset, typeOffset = cc.p(0, 0), cc.p(0, 0)

    --     local tempColorLv = getColorLvByQuality(heroModel.quality)
    --     if tempColorLv >= 5 then
    --         if SuperHeroList[heroModel.ID] then
    --             tempBgImg = "c_200.png"
    --         else
    --             tempBgImg = "c_199.png"
    --         end
    --         nameOffset = cc.p(3, -11)
    --         typeOffset = cc.p(3, -9)
    --     else
    --         tempBgImg = raceInfo[heroModel.raceID].image
    --     end

    --     if tempBgImg and tempBgImg ~= "" then
    --         local tempBgSize = ui.getImageSize(tempBgImg)
    --         local tempBgSprite = ui.newSprite(tempBgImg)
    --         tempBgSprite:setPosition(30, 200)
    --         heroViewItem:addChild(tempBgSprite, 17)

    --         -- 阵营的名称
    --         local tempLabel = ui.newLabel({
    --             text        = raceInfo[heroModel.raceID].raceName,
    --             size        = 26,
    --             color       = raceInfo[heroModel.raceID].raceNameColor,
    --             font        = _FONT_TITLE,
    --             needOutLine = true,
    --             align       = ui.TEXT_ALIGN_CENTER,
    --             valign      = ui.TEXT_VALIGN_CENTER,
    --             x           = tempBgSize.width * 0.5 + nameOffset.x,
    --             y           = tempBgSize.height * 0.72 + nameOffset.y,
    --         })
    --         tempBgSprite:addChild(tempLabel)

    --         -- 学员攻防辅信息
    --         local offAndDefImage = {
    --             "c_207.png",
    --             "c_205.png",
    --             "c_206.png"
    --         }
    --         -- 学员攻防辅类型
    --         if offAndDefImage[heroModel.offAndDefType] then
    --             local tempSprite = ui.newSprite(offAndDefImage[heroModel.offAndDefType])
    --             tempSprite:setPosition(cc.p(tempBgSize.width * 0.5 + typeOffset.x, tempBgSize.height * 0.42 + typeOffset.y))
    --             tempBgSprite:addChild(tempSprite)
    --         end
    --     end
    -- end

    -- 音效
    if heroModel.staySound and heroModel.staySound ~= "" then
        local mp3file = string.format("%s.mp3", heroModel.staySound)
        soundID = playEffect(mp3file) or 0
    end

    -- 显示音效对应的文字和文字背景
    if heroModel.chatText and heroModel.chatText ~= "" then
        -- 气泡框
        local talkingBgSprite = cc.Sprite:create("dw_15.png")
        talkingBgSprite:setAnchorPoint(cc.p(0, 0))
        talkingBgSprite:setPosition(210, 230)
        heroAni:addChild(talkingBgSprite, 16)

        -- 内容
        local tempSize = ui.getImageSize("dw_15.png")
        local chatLabel = ui.newLabel({
            text       = "",
            font       = _FONT_DEFAULT,
            size       = 18,
            color      = ColorList.ccBlack,
            align      = ui.TEXT_ALIGN_LEFT,
            valign     = ui.TEXT_VALIGN_CENTER,
            dimensions = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
        })
        chatLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
        chatLabel:setString("    " .. heroModel.chatText)
        talkingBgSprite:addChild(chatLabel)

        talkingBgSprite:stopAllActions()
        talkingBgSprite:setOpacity(255)
        talkingBgSprite:setScale(0)
        local array = {
            cc.Show:create(),
            cc.ScaleTo:create(0.2, 1.2),
            cc.ScaleTo:create(0.1, 0.8),
            cc.ScaleTo:create(0.1, 1),
            cc.DelayTime:create(1),
            cc.FadeOut:create(0.5),
            cc.CallFunc:create(function()
                heroAni:setLocalZOrder(0)
                talkingBgSprite:removeFromParent()
            end)
        }
        talkingBgSprite:runAction(cc.Sequence:create(array))
    end

    ------------------------------------------------------------------------
    -- 技能
    local function createSkillInfo(skillItem, bgImg)
        local baseNode = ccui.Layout:create()

        -- 技能说明
        local skillIntroLabel = ui.newLabel({
            text   = skillItem.intro,
            color  = cc.c3b(0x11, 0x11, 0x11),
            font   = _FONT_DEFAULT,
            --align  = ui.TEXT_ALIGN_LEFT,
            --valign = ui.TEXT_VALIGN_CENTER,
            --dimensions = cc.size(itemWidth / 2 - 20 - 55,0)
        })
        skillIntroLabel:setAnchorPoint(cc.p(0,1))
        skillIntroLabel:setMaxLineWidth(itemWidth / 2 - 20 - 55)

        -- 获取技能说明大小
        local tempSize = skillIntroLabel:getContentSize()

        skillIntroLabel:setPosition(60, tempSize.height + 5)
        baseNode:addChild(skillIntroLabel)

        -- 显示技能图标和名称
        local skillIcon,skillname = ui.createLabelWithBg({
            bgFilename = bgImg,                     -- 背景图片的文件名
            labelStr   = skillItem.name,            -- 需要显示的字符串
            fontName   = _FONT_DEFAULT,             -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 150,                       --  显示label的宽度(可选参数)，默认为背景图的宽度
            color      = cc.c3b(0x8A, 0x06, 0x04),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType  = ui.TEXT_ALIGN_LEFT,        --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 1.1,                       --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
        })
        -- 设置技能图标位置
        --skillIcon:setAnchorPoint(cc.p(0, 0))

        local tempHeight = skillIcon:getContentSize().height

        skillIcon:setPosition(10, tempSize.height + 8 + tempHeight / 2)
        baseNode:addChild(skillIcon)

        -- 设置节点大小
        baseNode:setContentSize(cc.size(itemWidth / 2, tempSize.height + tempHeight + 8))

        ---- 设置技能说明位置
        --if not string.find(skillItem.intro, "{") then
        --    skillIntroLabel:setAnchorPoint(cc.p(0.5, 1))
        --else
        --    skillIntroLabel:setAnchorPoint(cc.p(0.5, 0.5)) -- WTF ??? 富文本锚点怎么跑偏了
        --end
        
        return baseNode
    end


    local skillNodes = {}

    local heroTalModel = HeroTalRelation.items[heroModel.HeroModelId] and HeroTalRelation.items[heroModel.HeroModelId][data.Step]
    local heroTalId = heroTalModel and heroTalModel.TALModelID
    local talItem = heroTalId and TalModel.items[heroTalId]

    local posY = itemHeight - 10
    -- 普通攻击
    local normalAttackID = (talItem and talItem.NAID > 0) and talItem.NAID or heroModel.NAID
    if AttackModel.items[normalAttackID] then
        local node = createSkillInfo(AttackModel.items[normalAttackID], "c_97.png")
        node:setPosition(cc.p(itemWidth / 2,posY - node:getContentSize().height))
        heroViewItem:addChild(node)

        posY = posY - node:getContentSize().height - 5
        --table.insert(skillNodes, node)
    end

    -- 技能攻击
    local skillAttackID = (talItem and talItem.RAID > 0) and talItem.RAID or heroModel.RAID
    if AttackModel.items[skillAttackID] then
        local node = createSkillInfo(AttackModel.items[skillAttackID], "c_98.png")
        node:setPosition(cc.p(itemWidth / 2,posY - node:getContentSize().height))
        heroViewItem:addChild(node)

        posY = posY - node:getContentSize().height - 5
        --table.insert(skillNodes, node)
    end

    --local node = Ctrl.linearLayout({
    --    nodes     = skillNodes,
    --    direction = "vertical",
    --})
    --node:setAnchorPoint(cc.p(0, 1))
    --node:setPosition(itemWidth / 2, itemHeight - 30)
    --heroViewItem:addChild(node)

    -----------------------------------------------------------
    -- 羁绊搭配
    local prInfoList = ConfigFunc:getHeroPrInfos(data.HeroModelId)
    if prInfoList and #prInfoList > 0 then
        local itemHeight = 0   -- item高度根据label高度计算

        local prNodes = {}
        local prNameWidth = 120
        for index, v in ipairs(prInfoList) do
            local havePr = inFormation and NetworkResData:slotHavePrMember(slotIndex, v, inPartner) or false

            local baseNode = cc.Node:create()
            table.insert(prNodes, baseNode)

            -- 搭配的名称
            local nameLabel = ui.newLabel({
                text       = v.name,
                color      = havePr and PrColor or NotPrColor,
                font       = _FONT_DEFAULT,
                align      = ui.TEXT_ALIGN_LEFT,
                valign     = ui.TEXT_VALIGN_TOP,
                dimensions = cc.size(prNameWidth, 40),
            })
            nameLabel:setAnchorPoint(cc.p(0, 1))
            baseNode:addChild(nameLabel)

            -- 和搭配的描述
            local introLabel = ui.newLabel({
                text    = ConfigFunc:getPrIntro({
                    heroId = data.Id,
                    prModelId  = v.ID,
                    slotId     = slotIndex,
                    isMateSlot = inPartner,
                }),
                color   = havePr and PrColor or NotPrColor,
                font    = _FONT_DEFAULT,
                align   = ui.TEXT_ALIGN_LEFT,
            })
            introLabel:setMaxLineWidth(itemWidth - prNameWidth - 10 - 40)
            introLabel:setAnchorPoint(cc.p(0, 1))
            baseNode:addChild(introLabel)

            -- 获取introLabel高度计算节点高度
            introHeight = introLabel:getContentSize().height
            local nodeHeight = (introHeight > 35 and (introHeight + 5) or 35)
            baseNode:setContentSize(itemWidth, nodeHeight)
            baseNode:setPosition(0, 0)

            -- 重设位置
            nameLabel:setPosition(40, 0)
            introLabel:setPosition(prNameWidth + 40, 0)

            itemHeight = itemHeight + nodeHeight
        end

        itemHeight = itemHeight + 40
        local prInfoItem = self:createInfoItem(itemHeight)
        table.insert(itemTable, prInfoItem)

        local label = ui.newLabel{
            text  = TR("羁绊搭配:"),
            size  = 24,
            color = ColorList.ccBlack,
            x     = 15,
            y     = itemHeight - 5,
        }
        label:setAnchorPoint(cc.p(0, 1))
        prInfoItem:addChild(label)

        local yPos = itemHeight - 40
        for _, v in ipairs(prNodes) do
            v:setPositionY(yPos)
            prInfoItem:addChild(v)
            yPos = yPos - v:getContentSize().height
        end
    end

    -----------------------------------------------------------
    -- 天赋突破
    local heroTals = DeleteTableKey(HeroTalRelation.items[data.HeroModelId])
    if heroTals then
        table.sort(heroTals, function(item1, item2)
            return item1.step < item2.step
        end)

        local itemHeight = 0

        local talNodes = {}
        local talNameWidth = 120
        for index, v in ipairs(heroTals) do
            local isUnlock = data.Step >= v.step

            local baseNode = cc.Node:create()
            table.insert(talNodes, baseNode)

            -- 搭配的名称
            local nameLabel = ui.newLabel({
                text       = v.TALName,
                color      = isUnlock and PrColor or NotPrColor,
                font       = _FONT_DEFAULT,
                align      = ui.TEXT_ALIGN_LEFT,
                valign     = ui.TEXT_VALIGN_TOP,
                dimensions = cc.size(talNameWidth, 40),
            })
            nameLabel:setAnchorPoint(cc.p(0, 1))
            baseNode:addChild(nameLabel)

            local tempTal = TalModel.items[v.TALModelID]
            -- 描述
            local introLabel = ui.newLabel({
                text   = tempTal.intro,
                color  = isUnlock and PrColor or NotPrColor,
                font   = _FONT_DEFAULT,
                align  = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
            })
            introLabel:setMaxLineWidth(itemWidth - talNameWidth - 10 - 40)
            introLabel:setAnchorPoint(cc.p(0, 1))
            baseNode:addChild(introLabel)

            -- 获取introLabel高度计算节点高度
            introHeight = introLabel:getContentSize().height
            local nodeHeight = (introHeight > 35 and (introHeight + 5) or 35)
            baseNode:setContentSize(itemWidth, nodeHeight)
            baseNode:setPosition(0, 0)

            -- 重设位置
            nameLabel:setPosition(40, 0)
            introLabel:setPosition(talNameWidth + 40, 0)

            itemHeight = itemHeight + nodeHeight
        end

        itemHeight = itemHeight + 40
        local talInfoItem = self:createInfoItem(itemHeight)
        table.insert(itemTable, talInfoItem)

        local label = ui.newLabel{
            text  = TR("天赋突破:"),
            size  = 24,
            color = ColorList.ccBlack,
            x     = 15,
            y     = itemHeight - 5,
        }
        label:setAnchorPoint(cc.p(0, 1))
        talInfoItem:addChild(label)

        local yPos = itemHeight - 40
        for _, v in ipairs(talNodes) do
            v:setPositionY(yPos)
            talInfoItem:addChild(v)
            yPos = yPos - v:getContentSize().height
        end
    end

    -----------------------------------------------------------
    -- 简介
    local introduceItem = self:createIntroduceItem(heroModel.intro, true)
    table.insert(itemTable, introduceItem)

    return itemTable
end


-- 创建cardnode
local function createItem(self, data)
    local stackCount = tonumber(data._stackCount or data.Num) or 1
    local showAttr = stackCount > 1
        and {CardShowAttr.eBorder, CardShowAttr.eNum}
        or {CardShowAttr.eBorder, CardShowAttr.eLevel}
    local isNew = (data._hasNew ~= nil) and data._hasNew or NetworkResData:heroInNewHeroIdList(data.Id)
    local inFormation, inPartner = NetworkResData:heroInFormation(data.Id)
    return "setHero", showAttr, isNew, (inFormation and inPartner)
end


-- 获得操作按钮
local function getOptButtons(self, data, OptionBtnTag)
    local enableBtns = {}

    if not Ctrl.isPlayerModel(data.HeroModelId) then
        table.insert(enableBtns, OptionBtnTag.eHeroLvUp)
    end

    if ConfigFunc:getHeroStepAttr(data.HeroModelId, 1) then
        table.insert(enableBtns, OptionBtnTag.eHeroBreakup)
    end

    return enableBtns
end


return {
    name           = BagModel.items[BagType.eHero].name,
    bagType        = BagType.eHero,
    createInfoFunc = createHeroInfoNodes,
    createItemFunc = createItem,
    getOptBtnFunc  = getOptButtons,
}
