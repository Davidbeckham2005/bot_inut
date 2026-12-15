--文件名：SelectTeamHeroLayer
--描述：选择镇守界面
--创建人：黄涛（大）
--创建时间：2016.02.27

local SelectTeamHeroLayer = class("HeroSelectLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_25.jpg",
        title = "rw_3.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        closeBtnImage = "c_15.png",
    }))
end)

function SelectTeamHeroLayer:ctor(pargrams)

    self.mHaveZhenshouList = pargrams.NodeModelID
    self.mReturnCallback = pargrams.returnCallFunc


    --以上阵的人物(包含小伙伴)
    local allHeroList = NetworkResData:getHeroList(true)
    self.mHeroList = {}

    for i,v in ipairs(allHeroList) do
        if HeroModel.items[v.HeroModelId].starNum == 5 and HeroModel.items[v.HeroModelId].specialType ~= 255 then
            local isFind = false
            for j,v2 in pairs(self.mHeroList) do
                if v2.HeroModelId == v.HeroModelId then
                    isFind = true
                end
            end
            if not isFind then
                table.insert(self.mHeroList, v)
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


    if #self.mHeroList == 0 then
        local emptyHintSprite = cc.Sprite:create("c_136.png")
        emptyHintSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.5))
        self.mBgSprite:addChild(emptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text = TR("还没有可选人物哦！"),
            x = 435,
            y = 120,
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

function SelectTeamHeroLayer:createTableView()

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


    -- 返回总页数
end
function SelectTeamHeroLayer:totalPageCount()
    return #self.mHeroList > 0 and math.ceil(#self.mHeroList / 8 ) or 0
end
--- 当前页改变
-- @param curIndex 现在显示的页
--
function SelectTeamHeroLayer:curPageChanged(curIndex)
    print("change the page !")
end
function SelectTeamHeroLayer:createSlideCellView(cell, page)
    local  pageRow = 2
    local  pageColumn = 4
    --当前页数显示的个数
    local   currentPageShowCount = #self.mHeroList - ((page >= 1) and page - 1 or 0) * pageRow * pageColumn

    currentPageShowCount = math.abs(currentPageShowCount) < pageRow *pageColumn and math.abs(currentPageShowCount) or pageRow *pageColumn

    for i = 1, currentPageShowCount do
        local heroInfoIndex = i + (page - 1) * pageRow * pageColumn
        local currentHero = self.mHeroList[heroInfoIndex]
        local heroTable = HeroModel.items[currentHero.HeroModelId]
        --底图
        --        local bgSprite = cc.Sprite:create("smsd_1.png")
        --        bgSprite:setPosition(cc.p(0 + (bgSprite:getContentSize().width + 30) * ((i-1) % pageRow), 460 - (bgSprite:getContentSize().height + 4)  * (math.ceil(i / pageRow) - 1)))
        --        bgSprite:setAnchorPoint(cc.p(0, 0.5))
        --        cell:addChild(bgSprite)

        --        local cellSize = bgSprite:getContentSize()
        --学员头像
        local goodsCard = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, modelId = currentHero.HeroModelId, num = 1, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eHeroRace}, isTouch = true})
        goodsCard:setPosition(cc.p(80 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(goodsCard)



        --名字和进阶等级
        local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple, ColorList.ccOranger }
        if heroTable then
            local nameLable  = ui.newLabel({
                text = string.format("%s+%d",heroTable.name, currentHero.Step),
                font = isNeedDefault(currentHero.HeroModelId) == false and _FONT_PANGWA or _FONT_DEFAULT,
                size = 24,
                needOutLine = true,
            })
            nameLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 510 - 135  * (math.ceil(i / pageRow) - 1)))
            nameLable:setAnchorPoint(cc.p(0, 0.5))
            nameLable:setColor(colorList[QualityModel.items[heroTable.quality].colorLV])
            cell:addChild(nameLable)
        end

        --资质
        local qualityLable = ui.newLabel({
            text = TR("资质:"),
            font = _FONT_DEFAULT,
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
                bgFilename = "dz_4.png",   -- 背景图片的文件名
                labelStr = string.format("%d", heroTable and heroTable.quality or 10),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true, -- 描边的颜色，可选设置
            }
        )
        quality:setAnchorPoint(cc.p(0, 0.5))
        quality:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(quality)

        --等级
        local lvLable = ui.newLabel({
            text = TR("等级:"),
            font = _FONT_DEFAULT,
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
                labelStr = string.format("%d", currentHero.Lv),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true, -- 描边的颜色，可选设置
            }
        )
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(lv)

        local isFind = false
        if self.mHaveZhenshouList then
            for i,v in pairs(self.mHaveZhenshouList) do
                if v == currentHero.HeroModelId then
                    isFind = true
                    break
                end
            end
        end
        --选择按钮
        local button = ui.newButton(
            {
                normalImage = isFind and "c_84.png" or "c_7.png",
                text = isFind and TR("镇守中") or TR("选择"),
                fontSize = 24,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = (cc.p(400 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1))),
                clickAction = function()
                    if IdIsValid(currentHero.Id) then
                        if self.mReturnCallback then
                            self.mReturnCallback(currentHero.HeroModelId)
                        end
                    end
                end,
            }
        )
        cell:addChild(button)
        if isFind then
            button:setTouchEnabled(false)
        end


        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(260 + 540 * ((i-1) % pageRow), 410 - 135  * (math.ceil(i / pageRow) - 1)))
        lineSprite:setScaleX(2)
        cell:addChild(lineSprite)

    end
end

return SelectTeamHeroLayer