--[[
	文件名:SkillSelectLayer.lua
	描述:宠物选择界面
	创建人:ydl
	时间:2016.6.21
]]

local SkillSelectLayer = class("SkillSelectLayer",function( ... )
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_25.jpg",
        title = TR("技能选择"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        closeBtnImage = "c_15.png",
    }))
end)



function SkillSelectLayer:ctor(petId, returnCallback)

    self.mReturnCallback = returnCallback
    self.mPetModelId = petId
    self.mSkillList = {}

    local skillList = NetworkResData:getPropsList(true, false)
    local goodsModel = GoodsModel.items
    for _,v in pairs(skillList) do
        if goodsModel[v.GoodsModelId].typeID == ResourcetypeSub.ePetBook then
            table.insert(self.mSkillList, v)
        end
    end
    table.sort(self.mSkillList,function(n1,n2)
        if goodsModel[n1.GoodsModelId].quality == goodsModel[n2.GoodsModelId].quality then
            return n1.GoodsModelId < n2.GoodsModelId
        else
            return goodsModel[n1.GoodsModelId].quality > goodsModel[n2.GoodsModelId].quality
        end
    end)
    --底图
    local bgLayer2 = cc.Sprite:create("c_50.jpg")
    bgLayer2:setPosition(cc.p(568, 10))
    bgLayer2:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(bgLayer2)

    --  tableview
    self:createTableView()

    if #self.mSkillList== 0 then
        local emptyHintSprite = cc.Sprite:create("c_136.png")
        emptyHintSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.5))
        self.mBgSprite:addChild(emptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text = TR("当前没有兽决哦！"),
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

function SkillSelectLayer:createTableView()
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

function SkillSelectLayer:totalPageCount()
    return #self.mSkillList > 0 and math.ceil(#self.mSkillList / 8 ) or 0
end
--- 当前页改变
-- @param curIndex 现在显示的页
--
function SkillSelectLayer:curPageChanged(curIndex)
    print("change the page !")
end
function SkillSelectLayer:createSlideCellView(cell, page)
    local  pageRow = 2
    local  pageColumn = 4
    --当前页数显示的个数
    local  currentPageShowCount = #self.mSkillList - ((page >= 1) and page - 1 or 0) * pageRow * pageColumn

    currentPageShowCount = math.abs(currentPageShowCount) < pageRow *pageColumn and math.abs(currentPageShowCount) or pageRow *pageColumn

    for i = 1, currentPageShowCount do
        local petInfoIndex = i + (page - 1) * pageRow * pageColumn
        local currentSkill = self.mSkillList[petInfoIndex]


        local goodsModel = createPetSkillIcon({
            petModelId = self.mPetModelId, 
            skillId = GoodsModel.items[currentSkill.GoodsModelId].outputModelID,
            isTouch = true,
            desStr = GoodsModel.items[currentSkill.GoodsModelId].intro,
        })
        goodsModel:setPosition(cc.p(80 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(goodsModel)

        --名字
        local nameLable = ui.newLabel({
            text = GoodsModel.items[currentSkill.GoodsModelId].name,
            font = _FONT_TITLE,
            size = 26,
            outlineColor = ColorList.ccOutline,
            needOutLine = true
        })
        nameLable:setPosition(cc.p(165 + 540 * ((i-1) % pageRow), 510 - 135  * (math.ceil(i / pageRow) - 1)))
        nameLable:setColor(GetColorByQuality(GoodsModel.items[currentSkill.GoodsModelId].quality, 1))
        nameLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(nameLable)

        --品质
        local qualityLable = ui.newLabel({
            text = TR("品质:"),
            font = _FONT_TITLE,
            size = 24,
            outlineColor = ColorList.ccOutline,
            needShadow = true
        })
        qualityLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 465 - 135  * (math.ceil(i / pageRow) - 1)))
        qualityLable:setColor(ColorList.ccWhite)
        qualityLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(qualityLable)

        local quality = ui.createLabelWithBg(
            {
                bgFilename = "dz_4.png",    -- 背景图片的文件名
                labelStr = string.format("%d", GoodsModel.items[currentSkill.GoodsModelId].quality),       -- 需要显示的字符串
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
        quality:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 465 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(quality)


        --选择按钮
        local button = ui.newButton(
            {
                normalImage = "c_8.png",
                text = TR("学习"),
                fontSize = 24,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                position = (cc.p(400 + 540 * ((i-1) % pageRow), 470 - 135  * (math.ceil(i / pageRow) - 1))),
                clickAction = function()
                    if self.mReturnCallback then
                        self.mReturnCallback(currentSkill.Id, currentSkill.GoodsModelId)
                    end
                end,
            }
        )
        cell:addChild(button)

        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(260 + 540 * ((i-1) % pageRow), 410 - 135  * (math.ceil(i / pageRow) - 1)))
        lineSprite:setScaleX(2)
        cell:addChild(lineSprite)

    end
end

return SkillSelectLayer