--[[
    filename: BagExPet.lua
    description: 背包->宠物相关
    date: 2017.3.16

    author: wangzhi
-- ]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = TR("宠物")
myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
    local enableBtns

    -- 以上阵与为上阵
    local inFormation = data._inFormation
    if inFormation == nil then
        inFormation = PetHelper.isPetInTeam(data.Id)
    end
    if inFormation then
        enableBtns = {OptionBtnTag.eLvUp, OptionBtnTag.eTal}
    else
        enableBtns = {OptionBtnTag.eLian, OptionBtnTag.eTeam}
    end

    return enableBtns
end

-- 创建cardnode
myConfig.createItemFunc = function (self, data)
    local showAttr = {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eLayer}
    local inFormation = data._inFormation
    if inFormation == nil then
        inFormation = PetHelper.isPetInTeam(data.Id)
    end
    if inFormation then table.insert(showAttr, CardShowAttr.eBattle) end
    if (tonumber(data.Num) or 1) > 1 then table.insert(showAttr, CardShowAttr.eNum) end
    
    return "setPet", showAttr, isNew, inFormation
end

myConfig.createInfoFunc = function (self, data)
    local info    = data or {}
    local config  = info.ModelId and PetModel.items[info.ModelId]
    local itemTable = {}

    if not data or not config then
        return itemTable
    end
    local petAttr = info and PetHelper.getPetAttrs({petInfo=info}) or
                        PetHelper.getPetBaseAttrs(info.ModelId)

    -- 创建Title显示部分。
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

    -------------------------------------------------------------------------------------------
    -- 基本信息  CardNode、名字、基本简介
    local introLabel = ui.newLabel{
        text    = config.intro,
        size    = 25,
        color   = ColorList.ccBlack,
        x       = 120,
        y       = 70,
        dimensions = cc.size(self.mGoodsInfoViewSize.width - 130, 0)
    }
    introLabel:setAnchorPoint(cc.p(0, 1))

    local itemHeight = introLabel:getContentSize().height + 50
    if itemHeight < 120 then
        itemHeight = 120
    end
    local baseInfoItem = self:createInfoItem(itemHeight)
    introLabel:setPosition(120, itemHeight - 50)
    baseInfoItem:addChild(introLabel)
    table.insert(itemTable, baseInfoItem)

    -- 图片
    local cardNode = self:createGoodsItem(PetHomeTab.ePet, info, nil, {CardShowAttr.eBorder})
    cardNode:setPosition(60, itemHeight - 60)
    baseInfoItem:addChild(cardNode)

    -- 名字
    baseInfoItem:addChild(self:createNameLabel(config.name, config.quality, itemHeight - 30))

    -------------------------------------------------------------------------------------------
    -- 基本属性
    local itemHeight   = 120
    local baseInfoItem = self:createInfoItem(itemHeight)

    createRightPageTitle(TR("基本属性"), cc.p(300, itemHeight - 30), baseInfoItem)
    table.insert(itemTable, baseInfoItem)

    local tempSize  = ui.getImageSize("c_12.png")
    local attrList  = {
        {
            name = TR("攻"),
            imageName = "c_22.png",
            value = petAttr[Fightattr.eAP]
        },
        {
            name = TR("防"),
            imageName = "c_23.png",
            value = petAttr[Fightattr.eDEF]
        },
        {
            name = TR("血"),
            imageName = "c_24.png",
            value = petAttr[Fightattr.eHP]
        },
    }

    for index, item in pairs(attrList) do
        local posX = (index - 1)%3 * 180 + 110
        local posY = itemHeight*0.3

        -- 创建显示属性的背景
        local tempBgSprite = cc.Sprite:create("c_12.png")
        tempBgSprite:setPosition(cc.p(posX,  posY))
        baseInfoItem:addChild(tempBgSprite)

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
            needOutLine = true, -- 描边的颜色，可选设置
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(0, tempSize.height / 2))
        tempBgSprite:addChild(tempSprite)

        -- 值
        tempLabel = ui.newLabel({
            text = item.value,                          -- 显示的内容
            font = _FONT_DEFAULT,                -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 26,                          -- 显示字体的大小,默认为24号字
            color = cc.c3b(0xF5, 0xC5, 0x35),   -- 显示的颜色，默认为 ColorList.ccWhite
            align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = tempSize.width * 0.4,           -- x坐标， 默认为0
            y = tempSize.height / 2,            -- y坐标，默认为0
            dimensions = cc.size(150, 40),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(tempLabel)
    end
    -------------------------------------------------------------------------------------------
    -- 技能属性
    local itemHeight   = 200
    local baseInfoItem = self:createInfoItem(itemHeight)

    -- 标题
    createRightPageTitle(TR("技能属性"), cc.p(300, itemHeight - 30), baseInfoItem)
    table.insert(itemTable, baseInfoItem)

    -- 技能面板
    local skillNode = cc.Node:create()
    baseInfoItem:addChild(skillNode)
    
    -- 技能图标
    local skillIcon = PetHelper.createPetSkillIcon(config.ID)
    skillNode:addChild(skillIcon)

    -- 技能名字
    local skillNameLabel = ui.newLabel({
        text        = config.skillName,
        color       = ColorList.ccPurple,
        size        = 28,
        anchorPoint = cc.p(0, 0.5),
    })
    skillNode:addChild(skillNameLabel)

    -- 第几回合释放
    local skillOrdLabel
    if info then 
        local petSkillOrd = PetHelper.getPetskillOrd(info.Id)
        if petSkillOrd ~= 0 then
            skillOrdLabel = ui.newLabel({
                text        = string.format(TR("[第%d回合后释放]"), petSkillOrd),
                size        = 22,
                color       = ColorList.ccRed,
                anchorPoint = cc.p(0, 0.5)
                })
            skillNode:addChild(skillOrdLabel)
        end
    end

    -- 非实例时赋值buffId
    local buffId
    if not info then
        local relation = PetExtraBuffRelation.items[config.ID]
        if relation and relation[0] then
            buffId = relation[0].buffIDs
        end
    end

    -- 技能介绍
    local skillIntroLabel = ui.newLabel({
        text        = info and PetHelper.getPetSkillDes(info) or PetHelper.getPetSkillDes({ModelId=config.ID, BuffId=buffId}),
        color       = ColorList.ccBlack,
        anchorPoint = cc.p(0, 0.5),
        dimensions  = cc.size(390, 0)
    })
    skillNode:addChild(skillIntroLabel)

    -- 设置面板大小
    local nodeSize = cc.size(620, skillNameLabel:getContentSize().height
        + skillIntroLabel:getContentSize().height)
    skillNode:setContentSize(nodeSize)

    -- 设置位置
    skillIcon:setPosition(cc.p(nodeSize.width*0.15, nodeSize.height*0.5))
    skillNameLabel:setPosition(cc.p(nodeSize.width*0.25, nodeSize.height))
    if skillOrdLabel then skillOrdLabel:setPosition(cc.p(nodeSize.width*0.52, nodeSize.height)) end
    skillIntroLabel:setPosition(cc.p(nodeSize.width*0.25, nodeSize.height*0.4))

    -- 设置位置
    skillNode:setAnchorPoint(cc.p(0.5, 1))
    skillNode:setPosition(cc.p(320, itemHeight*0.6))

    return itemTable
end

return myConfig
