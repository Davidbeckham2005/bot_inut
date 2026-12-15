--[[
    文件名: PetSelectLayer
	描述: 学员选择页面
	创建人: wangzhi
	创建时间: 2017.03.20
-- ]]

--local sortType = {
--    eSortByLv = 1, --等级排序
--    eSortByStar = 2, --星级排序
--    eSortByStep = 3  --突破次数排序
--}

require("Config.QualityModel")
require("Config.PetModel")

local function checkPetComBat( petInfo )
    return petInfo and next(petInfo) and IdIsValid(petInfo.Id)
end

local PetSelectLayer = class("PetSelectLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        title           = TR("宠物"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        closeBtnImage   = "c_15.png",
    }))
end)

--[[
-- 参数
    slotId :  当前卡槽
    returnCallback: 选中后的回调
--]]
function PetSelectLayer:ctor(slotId, returnCallback)
    self.mReturnCallback = returnCallback

    self.mSlotId    = slotId
    self.mSlotInfos = NetworkResData:getFormationInfo(false).SlotInfos

    -- 当前卡槽的宠物信息
    self.mPetInfo = self.mSlotInfos[self.mSlotId].Pet

    -- 找出上阵的宠物, modelId 作为Key
    self.mComBatPetList = {}

    for i, v in ipairs(self.mSlotInfos) do
        local tempPet = v.Pet
        if checkPetComBat(tempPet) then
            self.mComBatPetList[tempPet.Id] = {
                PetModelId  = tempPet.ModelId,
                HeroId      = v.HeroId,
                HeroModelId = v.HeroModelId,
                SlotId      = i,
            }
        end
    end
    
    local exceptList = {}
    for k, v in pairs(self.mComBatPetList) do
        if v.SlotId ~= self.mSlotId then
            exceptList[v.PetModelId] = v
        end
    end

    self.mPetList = {}
    local cleanStacks = {}
    local tempPetList = NetworkResData:getPetList(false)
    for i, v in ipairs(tempPetList) do
        if not exceptList[v.ModelId] or not next(exceptList[v.ModelId]) or self.mComBatPetList[v.Id] then
            local isInTeam = self.mComBatPetList[v.Id] ~= nil
            local isClean = (not isInTeam)
                and ((v.Lv or 1) <= 1)
                and ((v.Layer or 0) <= 0)
                and ((not v.TalentInfoList) or next(v.TalentInfoList) == nil)
            if isClean and v.ModelId then
                local existing = cleanStacks[v.ModelId]
                if existing then
                    existing.Num = (existing.Num or 1) + 1
                else
                    local copy = {
                        Id = v.Id,
                        ModelId = v.ModelId,
                        Lv = v.Lv or 1,
                        Layer = v.Layer or 0,
                        Num = 1,
                    }
                    cleanStacks[v.ModelId] = copy
                    table.insert(self.mPetList, copy)
                end
            else
                table.insert(self.mPetList, v)
            end
        end
    end

    -- 对可以显示的数据排序, 已经上阵的放在最前面
    table.sort(self.mPetList, function(pet1, pet2)
        local pet1Combat = self.mComBatPetList[pet1.Id]
        local pet2Combat = self.mComBatPetList[pet2.Id]

        if pet1Combat or pet2Combat then
            if checkPetComBat(self.mPetInfo) then
                if pet1.Id == self.mPetInfo.Id then return true end
                if pet2.Id == self.mPetInfo.Id then return false end
            end

            if pet1Combat and pet2Combat then
                return pet1Combat.SlotId < pet2Combat.SlotId
            else
                return pet1Combat and true or false
            end
        end

        local petTable1 = PetModel.items[pet1.ModelId]
        local petTable2 = PetModel.items[pet2.ModelId]
        if not petTable1 or not petTable2 then
            return false
        end
        
        if  petTable1.quality == petTable2.quality then
            if pet1.ModelId == pet2.ModelId then
                return pet1.Lv > pet2.Lv
            else
                return pet1.ModelId > pet2.ModelId
            end
        else
            return petTable1.quality > petTable2.quality
        end
    end)

    --底图
    local bgLayer2 = cc.Sprite:create("c_50.jpg")
    bgLayer2:setPosition(cc.p(568, 10))
    bgLayer2:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(bgLayer2)

    if not next(self.mPetList) then
        local emptyHintSprite = cc.Sprite:create("c_136.png")
        emptyHintSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.5))
        self.mBgSprite:addChild(emptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text        = TR("还没有可选宠物哦！"),
            x           = 435,
            y           = 120,
            font        = _FONT_TITLE,
            size        = 32,
            needOutLine = true,
        })
        emptyHintSprite:addChild(lableNoBossHint)

        local btn = ui.newButton({
            normalImage = "c_7.png",
            text        = TR("前往获取"),
            fontSize    = 26,
            needOutLine = true,
            position    = cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.2),
            clickAction = function()
                print("前往获取")
                game.replaceScene(require("Pet.PetTeamHuntScene").new())
            end
        })
        self.mBgSprite:addChild(btn, 999, 1)
    end

    --  tableview
    self:createTableView()
end

function PetSelectLayer:createTableView()
    self.pageView = require("Common.PageView").new{
        pageSize = cc.size(1050, 550),
        pageCount = self:totalPageCount(),
        cellHandler = handler(self, self.createSlideCellView),
        changedHandler = handler(self, self.curPageChanged),
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(40, 20)
    self.mBgSprite:addChild(self.pageView)
    self.pageView:setCustomScrollThreshold(50)
end
function PetSelectLayer:totalPageCount()
    return #self.mPetList > 0 and math.ceil(#self.mPetList / 8 ) or 0
end
--- 当前页改变
-- @param curIndex 现在显示的页
--
function PetSelectLayer:curPageChanged(curIndex)
    dump("change the page !")
end

function PetSelectLayer:createSlideCellView(cell, page)
    local  pageRow = 2
    local  pageColumn = 4
    --当前页数显示的个数
    local   currentPageShowCount = #self.mPetList - ((page >= 1) and page - 1 or 0) * pageRow * pageColumn

    currentPageShowCount = math.abs(currentPageShowCount) < pageRow *pageColumn and math.abs(currentPageShowCount) or pageRow *pageColumn

    for i = 1, currentPageShowCount do
        local petInfoIndex = i + (page - 1) * pageRow * pageColumn
        local currentPet = self.mPetList[petInfoIndex]
        local petTable = PetModel.items[currentPet.ModelId]

        -- 学员头像
        local showAttrs = {CardShowAttr.eBorder, CardShowAttr.ePetRace}
        if (tonumber(currentPet.Num) or 1) > 1 then
            table.insert(showAttrs, CardShowAttr.eNum)
        end
        local goodsCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.ePet, 
            modelId         = currentPet.ModelId, 
            instanceData    = currentPet,
            cardShowAttrs   = showAttrs, 
            isTouch         = true
        })
        goodsCard:setPosition(cc.p(80 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(goodsCard)

        -- 名字和天赋层数
        if petTable then
            local colorLV = QualityModel.items[petTable.quality].colorLV
            local nameLable  = ui.newLabel({
                text        = string.format("%s+%d", petTable.name, currentPet.Layer or 0),
                font        = isNeedDefault(currentPet.ModelId) == false and _FONT_PANGWA or _FONT_DEFAULT,
                size        = 24,
                needOutLine = true,
            })
            nameLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 510 - 135  * (math.ceil(i / pageRow) - 1)))
            nameLable:setAnchorPoint(cc.p(0, 0.5))
            nameLable:setColor(GetColorByColorLv(colorLV, 1))
            cell:addChild(nameLable)
        end

        -- 资质
        local qualityLable = ui.newLabel({
            text        = TR("资质:"),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true
        })
        qualityLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        qualityLable:setColor(ColorList.ccWhite)
        qualityLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(qualityLable)

        local quality = ui.createLabelWithBg({
            bgFilename  = "dz_4.png",   -- 背景图片的文件名
            labelStr    = string.format("%d", petTable and petTable.quality or 10),       -- 需要显示的字符串
            fontSize    = 24,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_PANGWA,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true, -- 描边的颜色，可选设置
        })
        quality:setAnchorPoint(cc.p(0, 0.5))
        quality:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(quality)

        --等级
        local lvLable = ui.newLabel({
            text        = TR("等级:"),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine  = true,
        })
        lvLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        lvLable:setColor(ColorList.ccWhite)
        lvLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(lvLable)

        local lv = ui.createLabelWithBg({
            bgFilename  = "dz_4.png",   -- 背景图片的文件名
            labelStr    = string.format("%d", currentPet.Lv or 1),       -- 需要显示的字符串
            fontSize    = 24,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true, -- 描边的颜色，可选设置
        })
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(lv)

        local combatPetInfo = self.mComBatPetList[currentPet.Id]
        if combatPetInfo and next(combatPetInfo) then
            local isSelf = false
            if self.mPetInfo and next(self.mPetInfo) and IdIsValid(self.mPetInfo.Id) and self.mPetInfo.Id == currentPet.Id then
                isSelf = true
            end

            --选择按钮
            local button = ui.newButton({
                normalImage     = isSelf and "c_78.png" or "c_8.png",
                text            = isSelf and TR("卸 下") or TR("更 换"),
                position        = (cc.p(400 + 540 * ((i - 1) % pageRow), 460 - 135  * (math.ceil(i / pageRow) - 1))),
                clickAction     = function()
                    if isSelf then
                        local _ = self.mReturnCallback and self.mReturnCallback(EMPTY_ENTITY_ID)
                    elseif IdIsValid(currentPet.Id) then
                        local _ = self.mReturnCallback and self.mReturnCallback(currentPet.Id)
                    end
                end,
            })
            cell:addChild(button)

            local tempHeroModel = HeroModel.items[combatPetInfo.HeroModelId]
            if tempHeroModel then
                local tempLabel = ui.newLabel({
                    text        = string.format(TR("%s#FFFFFF装备"), tempHeroModel.name),
                    color       = GetColorByQuality(tempHeroModel.quality, 1, true),
                    font        = _FONT_PANGWA,
                    size        = 22,
                    needOutLine = true,
                })
                tempLabel:setPosition(cc.p(400 + 540 * ((i-1) % pageRow), 500 - 135  * (math.ceil(i / pageRow) - 1)))
                cell:addChild(tempLabel)
            end
        else
            --选择按钮
            local button = ui.newButton({
                normalImage     = "c_8.png",
                text            = TR("上 阵"),
                position        = (cc.p(400 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1))),
                clickAction     = function()
                    if IdIsValid(currentPet.Id) then
                        if self.mReturnCallback then
                            self.mReturnCallback(currentPet.Id)
                        end
                    end
                end,
            })
            cell:addChild(button)
        end

        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(260 + 540 * ((i-1) % pageRow), 410 - 135  * (math.ceil(i / pageRow) - 1)))
        lineSprite:setScaleX(2)
        cell:addChild(lineSprite)
    end
end

return PetSelectLayer