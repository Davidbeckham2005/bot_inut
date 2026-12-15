--[[
	文件名:PetSelectLayer.lua
	描述:宠物选择界面
	创建人:ydl
	时间:2016.6.21
]]

local PetSelectLayer = class("PetSelectLayer",function( ... )
	return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_25.jpg",
        title = TR("宠物"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        closeBtnImage = "c_15.png",
    }))
end)

--[[
-- 参数
    viewType            显示类型,1为上阵,2为吞噬
    petList             需要显示的列表数据
    returnCallback      返回事件回调, 返回选中的学员
    currentPetId      当前选中的宠物
--]]

function PetSelectLayer:ctor(viewType,petList,returnCallback,currentPetId)
    self.mViewType = viewType
    self.mReturnCallback = returnCallback
    self.mPetList = clone(petList)
    self.mPetId = currentPetId

    local formationPet = NetworkResData:getFormationPet()

    for i,v in pairs(self.mPetList) do
        for _,v2 in pairs(formationPet) do
            if v.Id == v2.Id then
                v.HeroId = v2.HeroId
                break
            end
        end
    end

    --底图
    local bgLayer2 = cc.Sprite:create("c_50.jpg")
    bgLayer2:setPosition(cc.p(568, 10))
    bgLayer2:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(bgLayer2)

    --  tableview
    self:createTableView()

    if #self.mPetList== 0 then
        local emptyHintSprite = cc.Sprite:create("c_136.png")
        emptyHintSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.5))
        self.mBgSprite:addChild(emptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text = TR("还没有可选宠物哦！"),
            x = 435,
            y = 130,
            font = _FONT_TITLE,
            size = 32,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER
        })
        emptyHintSprite:addChild(lableNoBossHint)
    end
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
    print("change the page !")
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
    
        --学员头像
        local goodsCard = createCardNode({resourceTypeSub = ResourcetypeSub.ePet, modelId = currentPet.ModelId, instanceData = currentPet, cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eStar}, isTouch = true})
        goodsCard:setPosition(cc.p(70 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(goodsCard)

        --名字和进阶等级
        local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple, ColorList.ccOranger }
        if petTable then
            local nameLable  = ui.newLabel({
                text = string.format("%s+%d",petTable.name,currentPet.InheritNum),
                font = _FONT_TITLE,
                size = 24,
                needOutLine = true,
                color =  ColorList.ccBlue
            })
            nameLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 510 - 135  * (math.ceil(i / pageRow) - 1)))
            nameLable:setAnchorPoint(cc.p(0, 0.5))
            cell:addChild(nameLable)
        end

        --资质
        local qualityLable = ui.newLabel({
            text = TR("稀有度:"),
            font = _FONT_TITLE,
            size = 24,
            outlineColor = ColorList.ccOutline,
            needShadow = true
        })
        qualityLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        qualityLable:setColor(ColorList.ccWhite)
        qualityLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(qualityLable)

        local quality = ui.createLabelWithBg(
            {
                bgFilename = "dz_4.png",    -- 背景图片的文件名
                labelStr = string.format("%d", PetModel.items[currentPet.ModelId].rare),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true, -- 描边的颜色，可选设置
            }
        )
        quality:setAnchorPoint(cc.p(0, 0.5))
        quality:setPosition(cc.p(220 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(quality)

        --等级
        local lvLable = ui.newLabel({
            text = TR("等级:"),
            font = _FONT_TITLE,
            size = 24,
            needShadow = true,
        })
        lvLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        lvLable:setColor(ColorList.ccWhite)
        lvLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(lvLable)

        local lv = ui.createLabelWithBg(
            {
                bgFilename = "dz_4.png",   -- 背景图片的文件名
                labelStr = string.format("%d",currentPet.Lv),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true, -- 描边的颜色，可选设置
            }
        )
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(220 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(lv)
        
        --选择按钮
        local button = ui.newButton(
            {
                normalImage = "c_7.png",
                text = self.mViewType == 1 and TR("上阵") or TR("放入"),
                fontSize = 24,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = (cc.p(415 + 540 * ((i-1) % pageRow), 470 - 135  * (math.ceil(i / pageRow) - 1))),
                clickAction = function()
                    if IdIsValid(currentPet.Id) then
                        if self.mReturnCallback then
                            self.mReturnCallback((self.mPetId and (currentPet.Id == self.mPetId)) and "0" or currentPet.Id)
                        end
                    end
                end,
            }
        )
        cell:addChild(button)

        --所上阵的人物
        if currentPet.HeroId  then

            local heroLabel = ui.newLabel{
                text = "{000000}",
                size = 23,
            }
            heroLabel:setPosition(cc.p(415 + 540 * ((i-1) % pageRow), 430 - 135  * (math.ceil(i / pageRow) - 1)))
            cell:addChild(heroLabel)


            if currentPet.HeroId == 0 then
                heroLabel:setString(TR("{000000}上阵灵宠"))
            else
                local currentHero = NetworkResData:getHero(currentPet.HeroId)
                heroLabel:setString(TR("{000000}装备于")..ConfigFunc:getHeroName(currentHero.HeroModelId, currentHero.Step))
            end

            if self.mPetId and (self.mPetId == currentPet.Id) then
                button:setTitleText(TR("卸载"))
            end
        end

        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(260 + 540 * ((i-1) % pageRow), 410 - 135  * (math.ceil(i / pageRow) - 1)))
        lineSprite:setScaleX(2)
        cell:addChild(lineSprite)

    end
end

function PetSelectLayer:AddPetRequest(modelId,count)
    LoadingWait:begin(self)
    HttpRequest("Pet", "TestAdd", {modelId, count}, 
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
               dump("+++++++++++++ add success!!!!!!!!!!")
            end
        end)
end


return PetSelectLayer