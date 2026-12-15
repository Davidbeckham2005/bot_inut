--[[
    文件名：HeroInforLayer
	描述：武将描述信息界面
	创建人：黄涛（大）
	创建时间：2014.04.28
-- ]]

require("Config.HeroTalRelation")
require("Config.AttackModel")
require("Config.TalModel")
require("Config.HeroLvRelation")
require("Config.HeroModel")


require("Hero.GetHeroAttribute")
local BattleDataCache = require("Adventure.BattleDataCache")
local HeroInforLayer = class("HeroInforLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_36.png",
        closeBtnImage = "c_15.png",
        title         = TR("人物信息")
    }))
end)

--self.mBgSprite为背景图片
--[[
--heroInfor:武将信息
 {
  Id:实例ID
  modelId:模型ID
  lv:等级(默认为1)
  step:进阶次数(默认为0)
  data{}:自定义数据
 }
 注:如果Id存在，则modelId,lv,step参数失效
-- ]]
function HeroInforLayer:ctor(heroInfor)
    self.mHero = {}
    if heroInfor.data then
        self.mHero = heroInfor.data
    elseif heroInfor.Id then
        local heroList = NetworkResData:getHeroList(true, true)
        local hero = heroList[heroInfor.Id]
        local heroData = GetHeroAttribute:getHeroTotalInfor(hero.Id, hero.HeroModelId, hero.Lv, hero.Step, hero.DemonLv)
        self.mHero.AP = heroData.AP
        self.mHero.DEF = heroData.DEF
        self.mHero.HP = heroData.HP
        self.mHero.FSP        =  heroData.FSP
        self.mHero.HeroModelId = hero.HeroModelId
        self.mHero.Id          = hero.Id
        self.mHero.Lv          = hero.Lv
        self.mHero.Step        = hero.Step
    else
        local level = (heroInfor.lv and heroInfor.lv > 0) and heroInfor.lv or 1
        local baseHero = ConfigFunc:getHeroLvAttr(heroInfor.modelId, level)
        self.mHero.AP          = baseHero.AP or 0
        self.mHero.DEF         = baseHero.DEF or 0
        self.mHero.HP          = baseHero.HP or 0
        self.mHero.HeroModelId = heroInfor.modelId
        self.mHero.Id          = heroInfor.modelId
        self.mHero.Lv          = level
        self.mHero.Step        = (heroInfor.step and heroInfor.step >= 0) and heroInfor.step or 0
        self.mHero.FSP         =  HeroModel.items[heroInfor.modelId].FSP
    end
    local heroModel = HeroModel.items[self.mHero.HeroModelId]  -- 学员的模型信息
    local bgSize = self.mBgSprite:getContentSize()

    local cardNode = require("Common.CardNode").new({
        isBigCard = true,
        isTouchEnabled = false,
    })
    local card = cardNode:setCardData(
        {
            isBigCard       = true,    -- 是否是大卡显示
            resourceTypeSub = ResourcetypeSub.eHero , -- 资源类型
            modelId         = self.mHero.HeroModelId,  -- 模型Id
            num             = nil, -- 资源数量
            cardShowAttrs   = {CardShowAttr.eLevel, CardShowAttr.eStep, CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, 
                CardShowAttr.eHeroRace,CardShowAttr.eRebirth, CardShowAttr.eStar, CardShowAttr.eDemon}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
            instanceData    = self.mHero, -- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
        }
    )
    self.mBgSprite:addChild(cardNode)
    cardNode:setPosition(cc.p(bgSize.width * 0.23, bgSize.height * 0.43))

    --标题
    local title = cc.Sprite:create("c_20.png")
    self.mBgSprite:addChild(title)
    title:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.85))

    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height * 0.9))
    self.mBgSprite:addChild(mountain)

    --创建滚动页面
    local scrViewWidth, scrViewHeight = bgSize.width * 0.6, bgSize.height * 0.61
    local tempScrView = cc.ScrollView:create(cc.size(scrViewWidth, scrViewHeight))
    tempScrView:setPosition(cc.p(bgSize.width * 0.4, bgSize.height * 0.06));
    tempScrView:setDirection(ccui.ScrollViewDir.vertical)
    self.mBgSprite:addChild(tempScrView)

    local scrollviewNode = cc.Node:create()
    tempScrView:addChild(scrollviewNode)
    local parentPosY = 0

    --创建带底板的标题
    local createRightPageTitle = function(title, pos, parent)
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = "c_20.png",
            labelStr    = title,
            fontSize    = 28,
            color       = ColorList.ccWhite,
            alignType   = ui.TEXT_ALIGN_CENTER,
            valignType  = ui.TEXT_VALIGN_BOTTOM,
            offsetRateY = 0.4,
            needOutLine = true,
        })
        tempSprite:setPosition(pos)
        parent:addChild(tempSprite)
        tempSprite:setAnchorPoint(cc.p(0.5, 1))
        return tempSprite, tempLabel
    end

    local tempSize = ui.getImageSize("c_12.png")
    local attrList = {
        {
            name = TR("先"),
            imageName = "c_21.png",
            value = self.mHero.FSP,
        },
        {

            name = TR("攻"),
            imageName = "c_22.png",
            value = self.mHero.AP
        },
        {
            name = TR("防"),
            imageName = "c_23.png",
            value = self.mHero.DEF
        },
        {
            name = TR("血"),
            imageName = "c_24.png",
            value = self.mHero.HP
        },
    }
    for index, item in pairs(attrList) do
        local posX = (index - 1)%2 * 300 + bgSize.width * 0.485
        local posY =  bgSize.height * (0.78 + math.floor((index - 1)/2)*( -0.06))

        -- 创建显示属性的背景
        local tempBgSprite = cc.Sprite:create("c_12.png")
        tempBgSprite:setPosition(cc.p(posX,  posY))
        self.mBgSprite:addChild(tempBgSprite)

        -- 创建属性的标识和名字
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = item.imageName,   -- 背景图片的文件名
            labelStr    = item.name,       -- 需要显示的字符串
            fontSize    = 24,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_TITLE,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = ColorList.ccWhite,  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 1.05,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true, -- 描边的颜色，可选设置
        })
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(0, tempSize.height / 2))
        tempBgSprite:addChild(tempSprite)

        -- 值
        tempLabel = ui.newLabel({
            text        = item.value,                          -- 显示的内容
            font        = _FONT_PANGWA,                -- 显示的字体, 默认为 _FONT_DEFAULT
            size        = 26,                          -- 显示字体的大小,默认为24号字
            color       = cc.c3b(0xF5, 0xC5, 0x35),   -- 显示的颜色，默认为 ColorList.ccWhite
            align       = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign      = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x           = tempSize.width * 0.4,           -- x坐标， 默认为0
            y           = tempSize.height / 2,            -- y坐标，默认为0
            needOutLine = true,
            dimensions  = cc.size(150, 40),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(tempLabel)

    end

    --横线
    local lineSprite = cc.Sprite:create("c_19.png")
    lineSprite:setPosition(cc.p(bgSize.width * 0.68 +2, bgSize.height * 0.68))
    self.mBgSprite:addChild(lineSprite)

    --攻击技能
    parentPosY = parentPosY - 20
    createRightPageTitle(TR("攻击技能"), cc.p(300, parentPosY),scrollviewNode )
    parentPosY = parentPosY - 20

    local function createSkillInfo(skillItem, bgImg)
        if not skillItem then
            return
        end
        -- 显示技能图标和名称
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = bgImg,   -- 背景图片的文件名
            labelStr = skillItem.name,     -- 需要显示的字符串
            fontSize = 24,     -- 字体大小(可选参数), 默认为24
            fontName = _FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 150,   --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0x6C, 0x01, 0x01) ,        --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 1.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
        })
        tempSprite:setPosition(cc.p(10, parentPosY))
        tempSprite:setAnchorPoint(cc.p(0, 1))
        scrollviewNode:addChild(tempSprite)
        parentPosY = parentPosY - 40

        tempLabel = ui.newLabel({
            text = skillItem.intro,
            size = 24,
            color = ColorList.ccBlack,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 55,
            y = parentPosY,
--            dimensions = cc.size(470, 60),
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tempLabel:setMaxLineWidth(500)
        scrollviewNode:addChild(tempLabel)

        local tempSize = tempLabel:getContentSize()
        parentPosY = parentPosY - tempSize.height
    end

    local heroTalModel = HeroTalRelation.items[self.mHero.HeroModelId] and HeroTalRelation.items[self.mHero.HeroModelId][self.mHero.Step] or nil
    local heroTalId = heroTalModel and heroTalModel.TALModelID or nil

    local talItem = heroTalId and TalModel.items[heroTalId] or nil
    -- 普通攻击
    if talItem and talItem.NAID > 0 then
        createSkillInfo(AttackModel.items[talItem.NAID], "c_97.png")
    else
        createSkillInfo(AttackModel.items[heroModel.NAID], "c_97.png")
    end
    -- 技能攻击
    if talItem and talItem.RAID > 0 then
        createSkillInfo( AttackModel.items[talItem.RAID], "c_98.png")
    else
        createSkillInfo( AttackModel.items[heroModel.RAID], "c_98.png")
    end

    parentPosY = parentPosY - 30

    --掉落
    if QualityModel.items[heroModel.quality] and QualityModel.items[heroModel.quality].colorLV > 3 and heroModel.specialType ~= 255 then
        local button = ui.newButton({
            normalImage = "c_150.png",
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            text = TR("获取\n途径"),
            fontSize = 22,
            clickAction = function()
                if heroModel.debrisModelIds and heroModel.debrisModelIds[1] then
                    local function cacheOK()
                        local layer = require("Bag.GoodsOutViewerLayer").new{
                            goodsData = {GoodsModelId = heroModel.debrisModelIds[1], Num = 0},
                            chapterList = self.mChapterList,
                            title = TR("获取途径"),
                            battleInfo = self.mBattleInfo,}
                        self:addChild(layer)
                    end
                    self:requestBattleInfo(cacheOK)
                end

            end
        })
        button:setPosition(cc.p(550, parentPosY))

        scrollviewNode:addChild(button,1)
    end

    -- 羁绊搭配
    local prInfoList = ConfigFunc:getHeroPrInfos(self.mHero.HeroModelId)
    if prInfoList and #prInfoList > 0 then
        --横线
        local lineSprite = cc.Sprite:create("c_19.png")
        lineSprite:setPosition(cc.p(300, parentPosY))
        scrollviewNode:addChild(lineSprite)
        parentPosY = parentPosY - 50
        --羁绊标题
        createRightPageTitle(TR("羁绊搭配"), cc.p(300, parentPosY),scrollviewNode)
        parentPosY = parentPosY - 40

        -- 获取该学员当前是否已上阵以及所在的卡槽
        local isInFormation, isMate, slotIndex = NetworkResData:heroInFormation(self.mHero.Id)
        for index = 1, #prInfoList do
            local prNameWidth = 120

            local havePr = isInFormation and NetworkResData:slotHavePrMember(slotIndex, prInfoList[index], isMate) or false
            -- 搭配的名称
            local nameLabel = ui.newLabel({
                text = prInfoList[index].name,
                size = 24,
                color = havePr and cc.c3b(0x6C, 0x01, 0x01) or cc.c3b(0x58, 0x50, 0x45),
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = 20,
                y = parentPosY,
                dimensions = cc.size(prNameWidth, 40),
            })
            nameLabel:setAnchorPoint(cc.p(0, 1))
            scrollviewNode:addChild(nameLabel)

            -- 和搭配的描述
            local introLabel = ui.newLabel({
                text = ConfigFunc:getPrIntro({
                    heroId = self.mHero.Id,
                    prModelId = prInfoList[index].ID,
                    slotId = slotIndex,
                    isMateSlot = isMate,
                }),
                size = 24,
                color = havePr and cc.c3b(0x6C, 0x01, 0x01) or cc.c3b(0x58, 0x50, 0x45),
                font = _FONT_DEFAULT,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP,
                x = prNameWidth + 25,
                y = parentPosY,
            })
            introLabel:setMaxLineWidth(430)
            introLabel:setAnchorPoint(cc.p(0, 1))
            scrollviewNode:addChild(introLabel)

            parentPosY = parentPosY - introLabel:getContentSize().height - 10
        end

        parentPosY = parentPosY - 20
    end


--    local a, describInfor = GetHeroAttribute:getHeroBasePRInfor(self.mHero.Id, self.mHero.HeroModelId, true)
--    if describInfor then
--        --横线
--        local lineSprite = cc.Sprite:create("c_19.png")
--        lineSprite:setPosition(cc.p(300, parentPosY))
--        scrollviewNode:addChild(lineSprite)
--        parentPosY = parentPosY - 50
--
--        --羁绊标题
--        createRightPageTitle(TR("羁绊搭配"), cc.p(300, parentPosY),scrollviewNode)
--        parentPosY = parentPosY - 40
--
--       for i, v in pairs(describInfor) do
--            --羁绊名字
--            local nameLable = ui.newLabel({
--                text = v.title or "",
--                font = _FONT_DEFAULT,
--                size = 24,
--                color = cc.c3b(0x58, 0x50, 0x45),
--            })
--            nameLable:setAnchorPoint(cc.p(0, 1))
--            nameLable:setPosition(cc.p(30, parentPosY))
--            scrollviewNode:addChild(nameLable)
--            --羁绊描述
--            local describLable = ui.newLabel({
--                text = string.format("%s",v.describe or "") ,
--                font = _FONT_DEFAULT,
--                size = 24,
--                color = cc.c3b(0x58, 0x50, 0x45),
--                align = ui.TEXT_ALIGN_LEFT,
--                valign = ui.TEXT_VALIGN_TOP ,
--
--            })
--            describLable:setPosition(cc.p(140, parentPosY))
--            describLable:setAnchorPoint(cc.p(0, 1))
--            describLable:setMaxLineWidth(430)
--
--            scrollviewNode:addChild(describLable)
--            if v.isPR == true then
--                nameLable:setColor(cc.c3b(0x6C, 0x01, 0x01))
--                describLable:setColor(cc.c3b(0x6C, 0x01, 0x01))
--            end
--            local tempSize = describLable:getContentSize()
--            parentPosY = parentPosY - tempSize.height - 10
--       end
--       parentPosY = parentPosY - 20
--    end

    local heroTals = DeleteTableKey(HeroTalRelation.items[self.mHero.HeroModelId])
    if heroTals then
        --横线
        local lineSprite = cc.Sprite:create("c_19.png")
        lineSprite:setPosition(cc.p(300, parentPosY))
        scrollviewNode:addChild(lineSprite)
        parentPosY = parentPosY - 30

        --天赋标题
        createRightPageTitle(TR("天赋突破"), cc.p(300, parentPosY),scrollviewNode )
        parentPosY = parentPosY - 40

        table.sort(heroTals, function(n1,n2)
            return n1.step < n2.step
        end)

        for index, v in ipairs(heroTals) do
            --天赋名字
            local nameLable = ui.newLabel({
                text = v.TALName,
                font = _FONT_DEFAULT,
                size = 24,
                color = cc.c3b(0x58, 0x50, 0x45),
            })
            nameLable:setAnchorPoint(cc.p(0, 1))
            nameLable:setPosition(cc.p(14, parentPosY))
            scrollviewNode:addChild(nameLable)

            local tempTal = TalModel.items[v.TALModelID]
            --天赋描述
            local describLable = ui.newLabel({
                text = tempTal and tempTal.intro or "" ,
                font = _FONT_DEFAULT,
                size = 24,
                color = cc.c3b(0x58, 0x50, 0x45),
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_TOP ,
            })
            describLable:setMaxLineWidth(415)
            describLable:setPosition(cc.p(158, parentPosY))
            describLable:setAnchorPoint(cc.p(0, 1))
            scrollviewNode:addChild(describLable)

            local tempSize = describLable:getContentSize()
            parentPosY = parentPosY - tempSize.height - 10

            if self.mHero.Step >= v.step then
                nameLable:setColor(cc.c3b(0x6C, 0x01, 0x01) )
                describLable:setColor(cc.c3b(0x6C, 0x01, 0x01) )
            end
        end
    end



    --人物简介
    if heroModel and heroModel.intro then

        --横线
        local lineSprite = cc.Sprite:create("c_19.png")
        lineSprite:setPosition(cc.p(300, parentPosY))
        scrollviewNode:addChild(lineSprite)
        parentPosY = parentPosY - 30

        --人物简介标题
        createRightPageTitle(TR("人物简介"), cc.p(300, parentPosY),scrollviewNode )
        parentPosY = parentPosY - 40
        --人物描述
        local describLable = ui.newLabel({
            text = heroModel.intro ,
            font = _FONT_DEFAULT,
            size = 24,
            color = ColorList.ccBlack,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP ,

        })
        describLable:setPosition(cc.p(20, parentPosY))
        describLable:setAnchorPoint(cc.p(0, 1))
        describLable:setMaxLineWidth(530)

        scrollviewNode:addChild(describLable)

        local tempSize = describLable:getContentSize()
        parentPosY = parentPosY - tempSize.height - 30

    end

    tempScrView:setContentSize(cc.size(scrViewWidth, - parentPosY ));
    scrollviewNode:setPosition(cc.p(0, - parentPosY))
    tempScrView:setContentOffset(cc.p(0, scrViewHeight + parentPosY ))


end
function HeroInforLayer:requestBattleInfo(callBack)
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

function HeroInforLayer:responseBattleData(result, callBack)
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


return HeroInforLayer