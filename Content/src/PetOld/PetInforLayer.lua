--[[
--    文件名：PetInforLayer.lua
--    描述：宠物信息展示界面
--    创建人：ydl
--    创建时间：2016.6.21
--]]

local PetInforLayer = class("PetInforLayer",function()
	return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_36.png",
        closeBtnImage = "c_15.png",
        title = TR("宠物资讯")
      }))
end)
--[[
-- data:服务器传的完整宠物数据
-- modelId:当没有服务器数据信息时,读取基本的配置表
-- ]]
function PetInforLayer:ctor(petInfor)
    -- 宠物信息
    if petInfor.data and petInfor.data.Id then   -- 服务器传的数据
        self.mPet = petInfor.data
    else                     --读取基本配置表数据
        self.mPet = ConfigFunc:getPlayerInfor(petInfor.modelId, 1)
        self.mPet.ModelId = petInfor.modelId
    end
    local bgSize = self.mBgSprite:getContentSize()

    local cardNode = require("Common.CardNode").new({
        isBigCard = true,
        isTouchEnabled = false,
    })
    local card = cardNode:setCardData(
        {
            isBigCard = true,    -- 是否是大卡显示
            resourceTypeSub = ResourcetypeSub.ePet, -- 资源类型
            modelId = self.mPet.ModelId,  -- 模型Id
            num = nil, -- 资源数量
            cardShowAttrs = {CardShowAttr.eLevel, CardShowAttr.eStep,CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eHeroRace,CardShowAttr.eRebirth, CardShowAttr.eStar}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
            instanceData = self.mPet, -- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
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
    local scrViewWidth, scrViewHeight = bgSize.width * 0.6, bgSize.height * 0.52
    local tempScrView = cc.ScrollView:create(cc.size(scrViewWidth, scrViewHeight))
    tempScrView:setPosition(cc.p(bgSize.width * 0.4, bgSize.height * 0.06));
    tempScrView:setDirection(ccui.ScrollViewDir.vertical)
    self.mBgSprite:addChild(tempScrView)

    local scrollviewNode = ccui.Layout:create()
    tempScrView:addChild(scrollviewNode)
    local parentPosY = 0

    --创建带底板的标题
    local createRightPageTitle = function(title, pos, parent)
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = "c_20.png",
            labelStr = title,
            fontSize = 28,
            color = ColorList.ccWhite,
            alignType = ui.TEXT_ALIGN_CENTER,
            valignType = ui.TEXT_VALIGN_BOTTOM,
            offsetRateY = 0.4,
            needShadow = true,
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
            value = self.mPet.PetFSP,
        },
        {

            name = TR("攻"),
            imageName = "c_22.png",
            value = self.mPet.PetAP
        },
        {
            name = TR("防"),
            imageName = "c_23.png",
            value = self.mPet.PetDEF
        },
        {
            name = TR("血"),
            imageName = "c_24.png",
            value = self.mPet.PetHP
        },
    }
    for index, item in pairs(attrList) do
        local posX = (index - 1)%2 * 170 + bgSize.width * 0.485
        local posY =  bgSize.height * (0.72 + math.floor((index - 1)/2)*( -0.08))

        -- 创建显示属性的背景
        local tempBgSprite = cc.Sprite:create("c_12.png")
        tempBgSprite:setPosition(cc.p(posX,  posY))
        self.mBgSprite:addChild(tempBgSprite)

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
            x = tempSize.width * 0.5,           -- x坐标， 默认为0
            y = tempSize.height / 2,            -- y坐标，默认为0
            dimensions = cc.size(150, 40),      -- 显示区域大小，默认不设置大小
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempBgSprite:addChild(tempLabel)

    end

    --创建四边形
    local formatData = {
            [1]  = {fightattr = Fightattr.ePetAP,value  = self.mPet.PetAPQua},
            [2]  = {fightattr = Fightattr.ePetHP,value  = self.mPet.PetHPQua},
            [3]  = {fightattr = Fightattr.ePetDEF,value = self.mPet.PetDEFQua},
            [4]  = {fightattr = Fightattr.ePetSPD,value = self.mPet.PetFSPQua},
        }
        -- 显示攻击,生命,防御,先手,四边形显示
        local function createDrawNode( parent,pos,scale )
            local bgSprite = ui.newSprite("cw_7.png")
            bgSprite:setPosition(pos)
            bgSprite:setScale(scale)
            parent:addChild(bgSprite)

            local bgSize = bgSprite:getContentSize()
            local attrInfo = {
                [Fightattr.ePetAP]  = cc.p(bgSize.width / 2,bgSize.height),
                [Fightattr.ePetHP]  = cc.p(0,bgSize.height / 2),
                [Fightattr.ePetDEF] = cc.p(bgSize.width / 2,0),
                [Fightattr.ePetSPD] = cc.p(bgSize.width,bgSize.height / 2),
            }
            for i,v in pairs(attrInfo) do
                local tempLabel = ui.newLabel({
                    text = ConfigFunc:getPetAttrName(i),
                    color = ColorList.ccBlack,
                    size = 34,
                })
                tempLabel:setPosition(v)
                bgSprite:addChild(tempLabel,5)
            end

            local longAxias = 220
            local shortAxias = 165
            local centerPos = cc.p(bgSize.width / 2,bgSize.height / 2)
            local attrValuePos = {}
            local compareValue = 1000

            for i,v in ipairs(formatData) do
                local pos = centerPos
                local percent = (v.value / compareValue) < 0.15 and 0.15 or (v.value / compareValue)
                if v.fightattr == Fightattr.ePetAP then
                    pos = cc.p(centerPos.x,centerPos.y + percent * longAxias / 2 + 20)
                elseif v.fightattr == Fightattr.ePetHP then
                    pos = cc.p(centerPos.x - percent * shortAxias / 2,centerPos.y)
                elseif v.fightattr == Fightattr.ePetDEF then
                    pos = cc.p(centerPos.x,centerPos.y - percent * longAxias / 2 - 20)
                elseif v.fightattr == Fightattr.ePetSPD then
                    pos = cc.p(centerPos.x + 20 + percent * shortAxias / 2,centerPos.y)
                end
                table.insert(attrValuePos,pos)

                local valueLabel = ui.newLabel({
                    text = v.value,
                    size = 30,
                    color = ColorList.ccGold,
                    needOutLine = true,
                })
                valueLabel:setPosition(pos)
                bgSprite:addChild(valueLabel,5)
            end

            local rect = cc.DrawNode:create() 
            bgSprite:addChild(rect)
            rect:drawTriangle(attrValuePos[1],attrValuePos[2],attrValuePos[3],cc.c4f(66/255,92/255,94/255,1))
            rect:drawTriangle(attrValuePos[1],attrValuePos[3],attrValuePos[4],cc.c4f(66/255,92/255,94/255,1))
        end

        local parent = ccui.Layout:create()
        self.mBgSprite:addChild(parent)
        
        createDrawNode(parent,cc.p(930,440),0.4)

    --横线
    local lineSprite = cc.Sprite:create("c_19.png")
    lineSprite:setPosition(cc.p(bgSize.width * 0.65, bgSize.height * 0.58))
    self.mBgSprite:addChild(lineSprite)

    --攻击技能
    -- 1,3为主动,4为被动,2为特性
    parentPosY = parentPosY - 20
    createRightPageTitle(TR("攻击技能"), cc.p(300, parentPosY),scrollviewNode )
    parentPosY = parentPosY - 80

    --创建主动技能
    local posiSkilllabel = ui.newLabel({
        text = TR("主动技能"),
        size = 24,
        color = ColorList.ccGold,
        needOutLine = true,
    })
    posiSkilllabel:setPosition(cc.p(60,parentPosY))
    scrollviewNode:addChild(posiSkilllabel)

    --添加一个listView来显示主动技能

    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(self.mBgSize.width * 0.38, 120))
    listView:setPosition(cc.p(120, parentPosY - 70))
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setTouchEnabled(true)
    listView:setBounceEnabled(true)

    scrollviewNode:addChild(listView)

    local activeSkill1 = self.mPet.SkillIds and self.mPet.SkillIds["1"]
    local activeSkill2 = self.mPet.SkillIds and self.mPet.SkillIds["3"]
    self.mAdtiveSkills = {}

--    if activeSkill1 == nil and activeSkill2 then
--        for k,v in pairs(activeSkill2) do
--            table.insert(self.mAdtiveSkills,v)
--        end
--    elseif activeSkill1 ~= nil and activeSkill2 == nil then
--        for k,v in pairs(activeSkill1) do
--            table.insert(self.mAdtiveSkills,v)
--        end
--    elseif activeSkill1 ~= nil and activeSkill2 ~= nil then
--        for k,v in pairs(activeSkill1) do
--            table.insert(self.mAdtiveSkills,v)
--        end
--        for k,v in pairs(activeSkill2) do
--            table.insert(self.mAdtiveSkills,v)
--        end
--    end
    for k,v in pairs(activeSkill1 or {}) do
        table.insert(self.mAdtiveSkills,v)
    end
    for k,v in pairs(activeSkill2 or {}) do
        table.insert(self.mAdtiveSkills,v)
    end

    for i = 1, PetModel.items[self.mPet.ModelId].actSkillMax do
        local cellSize = cc.size(110, 120)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local skillIcon
        if i <= #self.mAdtiveSkills then
            skillIcon = createPetSkillIcon({
                petModelId = self.mPet.ModelId,
                skillId = self.mAdtiveSkills[i].SkillId,
                needName = true,
                size = 20,
                isTouch = true,
            })
        else
            skillIcon  = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                end,
            })
            skillIcon:setEmpty({},"c_1.png", "c_99.png")
        end
        skillIcon:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.61))
        cell:addChild(skillIcon)
        listView:pushBackCustomItem(cell)
    end

    parentPosY = parentPosY - 60

    local lineSprite1 = cc.Sprite:create("c_19.png")
    lineSprite1:setScaleY(0.5)
    lineSprite1:setPosition(cc.p(250, parentPosY - 15))
    scrollviewNode:addChild(lineSprite1)

    parentPosY = parentPosY - 80

     local negaSkilllabel = ui.newLabel({
        text = TR("被动技能"),
        size = 24,
        color = ColorList.ccGold,
        needOutLine = true,
    })
    negaSkilllabel:setPosition(cc.p(60,parentPosY))
    scrollviewNode:addChild(negaSkilllabel)

    --创建被动技能listView

    local listView1 = ccui.ListView:create()
    listView1:setContentSize(cc.size(self.mBgSize.width * 0.38, 120))
    listView1:setPosition(cc.p(120, parentPosY - 70))
    listView1:setDirection(ccui.ScrollViewDir.horizontal)
    listView1:setTouchEnabled(true)
    listView1:setBounceEnabled(true)

    scrollviewNode:addChild(listView1)

    local negativeSkills = self.mPet.SkillIds and self.mPet.SkillIds["4"] or {}

    for i = 1, PetModel.items[self.mPet.ModelId].pasSkillMax do
        local cellSize = cc.size(110, 120)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local skillIcon
        if i <= #negativeSkills then
            skillIcon = createPetSkillIcon({
                petModelId = self.mPet.ModelId,
                skillId = negativeSkills[i].SkillId,
                needName = true,
                size = 20,
                isTouch = true,
            })
        else
            skillIcon  = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    ui.showFlashView({parent = self, text = TR("宠物还可学习更多的技能，出战时释放更多技能提升你的胜率")})
                end,
            })
            skillIcon:setEmpty({},"c_1.png", "c_99.png")
        end
        skillIcon:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.61))
        cell:addChild(skillIcon)
        listView1:pushBackCustomItem(cell)
    end

    parentPosY = parentPosY - 60
    local lineSprite2 = cc.Sprite:create("c_19.png")
    lineSprite2:setScaleY(0.5)
    lineSprite2:setPosition(cc.p(250, parentPosY - 15))
    scrollviewNode:addChild(lineSprite2)

    parentPosY = parentPosY - 30

    local tempetDec = ui.newLabel({
        text = TR("简介"),
        size = 24,
        color = ColorList.ccGold,
        needOutLine = true,
    })
    tempetDec:setPosition(cc.p(40,parentPosY))
    tempetDec:setAnchorPoint(cc.p(0.5, 1))
    scrollviewNode:addChild(tempetDec)

    local petDec = ui.newLabel({
        text =string.format(TR("%s"),PetModel.items[self.mPet.ModelId].petDes),
        size = 22,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP ,
    })
    petDec:setAnchorPoint(cc.p(0,1))
    petDec:setPosition(cc.p(120, parentPosY))
    petDec:setMaxLineWidth(450)

    scrollviewNode:addChild(petDec)

    parentPosY = parentPosY - petDec:getContentSize().height - 30

    tempScrView:setContentSize(cc.size(scrViewWidth, - parentPosY ));
    scrollviewNode:setPosition(cc.p(0, - parentPosY))
    tempScrView:setContentOffset(cc.p(0, scrViewHeight + parentPosY ))

end

return PetInforLayer