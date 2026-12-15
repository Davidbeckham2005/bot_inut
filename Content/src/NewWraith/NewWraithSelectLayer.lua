--[[
文件名：NewWraithSelectLayer
描述：新妖灵选择页面
创建人：liaoyuangang
创建时间：2015.05.25
-- ]]

require("Config.QualityModel")
pcall(require, "Config.NewWraithModel")
if not NewWraithModel then NewWraithModel = { items = {} } end

local NewWraithSelectLayer = class("NewWraithSelectLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "c_25.jpg",
title = TR("妖灵"),
titleColor = cc.c3b(0xFB, 0xC8, 0x23),
showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
closeBtnImage = "c_15.png",
}))
end)

--[[
-- 参数
heroSlotId: 当前人物卡槽Id
newWraithSlotId: 当前新妖灵卡槽Id
returnCallback: 返回事件回调, 返回选中的新妖灵
--]]
function NewWraithSelectLayer:ctor(heroSlotId, newWraithSlotId, returnCallback)
    self.mHeroSlotId = heroSlotId or 1
    self.mNewWraithSlotId = newWraithSlotId or 1
    self.mReturnCallback = returnCallback

    --- 组织该页面显示数据的内容
    local tempFormation = NetworkResData:getFormationInfo() -- 不能修改该对象，否则会影响公共缓存数据
    -- 已上阵新妖灵列表
    self.mBattleNewWraithList = {}
    -- 该卡槽不能上阵的新妖灵类型列表
    self.mLimitTypeList = {}
    local tempCurrNewWraith = nil
    for slotIndex, slotItem in pairs(tempFormation.SlotInfos) do
        local tempHeroInfo = {}
        tempHeroInfo.Id = slotItem.HeroId
        tempHeroInfo.HeroModelId = slotItem.HeroModelId
        for newWraithSlotIndex, newWraith in pairs(slotItem.NewWraith or {}) do
            if IdIsValid(newWraith.Id) then
                self.mBattleNewWraithList[newWraith.Id] = tempHeroInfo
                if slotIndex == self.mHeroSlotId then
                    if newWraithSlotIndex ~= self.mNewWraithSlotId then
                        local tempModel = NewWraithModel.items[newWraith.NewWraithModelId]
                        self.mLimitTypeList[tempModel.wraithType] = true
                    else
                    tempCurrNewWraith = newWraith
                end
            end
        end
    end
end

-- 组织列表中可以显示的内容
self.mNewWraithList = NetworkResData:getNewWraithList(true)  -- 获取的是列表的拷贝，所以修改该对象不会影响缓存数据
for index = #self.mNewWraithList, 1, -1 do
    local tempItem = self.mNewWraithList[index]
    local tempModel = NewWraithModel.items[tempItem.NewWraithModelId]
    if ConfigFunc:newWraithIsEXPWraith(tempItem.NewWraithModelId) or tempCurrNewWraith and tempCurrNewWraith.Id == tempItem.Id then -- 经验类型
        table.remove(self.mNewWraithList, index)
    end
end
-- 排序显示列表
table.sort(self.mNewWraithList, function(item1, item2)  -- 目前只按品质排序，可能根据策划需要修改该函数
local model1 = NewWraithModel.items[item1.NewWraithModelId]
local model2 = NewWraithModel.items[item2.NewWraithModelId]

-- 判断是否可以上阵
local limit1 = self.mLimitTypeList[model1.wraithType]
local limit2 = self.mLimitTypeList[model2.wraithType]
if limit1 ~= limit2 then
    if limit1 then
        return false
    end
    if limit2 then
        return true
    end
end
-- 判断是否已上阵
local battle1 = self.mBattleNewWraithList[item1.Id]
local battle2 = self.mBattleNewWraithList[item2.Id]
if not battle1 and battle2 then
    return false
elseif battle1 and not battle2 then
return true
end

-- 判断品质
local quality1 = NewWraithModel.items[item1.NewWraithModelId].quality
local quality2 = NewWraithModel.items[item2.NewWraithModelId].quality
if quality1 ~= quality2 then
    return quality1 > quality2
end

-- 判断等级
return item1.Lv > item2.Lv
end)

-- 创建翻页列表
self:createPageView()

-- 如果没有可选择的新妖灵，创建提示语
if #self.mNewWraithList == 0 then
    local emptyHintSprite = cc.Sprite:create("c_136.png")
    emptyHintSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5))
    self.mBgSprite:addChild(emptyHintSprite)

    local lableNoBossHint = ui.newLabel({
    text = TR("还没有可选择的妖灵哦！"),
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

-- 执行新手引导
self:executeGuide()
end

--
function NewWraithSelectLayer:createPageView()
    --- 创建列表背景图
    local tempSprite = cc.Sprite:create("c_50.jpg")
    tempSprite:setAnchorPoint(cc.p(0.5, 0))
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, 10))
    self.mBgSprite:addChild(tempSprite)

    -- 列表背景的大小
    local tempSize = ui.getImageSize("c_50.jpg")

    self.mPageView = require("Common.PageView").new{
    pageSize = cc.size(tempSize.width - 50, tempSize.height - 20),
    pageCount = self:totalPageCount(),
    cellHandler = handler(self, self.createCellView),
    changedHandler = handler(self, self.curPageChanged),
    }
    self.mPageView:setPosition(tempSize.width / 2, tempSize.height / 2)
    self.mPageView:setAnchorPoint(cc.p(0.5, 0.5))
    tempSprite:addChild(self.mPageView)
    self.mPageView:setCustomScrollThreshold(50)
end

-- 获取pageView 显示的页数
function NewWraithSelectLayer:totalPageCount()
    local tempCount = #self.mNewWraithList
    return tempCount > 0 and math.ceil(tempCount / 8 ) or 0
end

--- 当前页改变
-- @param curIndex 现在显示的页
--
function NewWraithSelectLayer:curPageChanged(curIndex)
    print("change the page !")
end

-- 创建每页的内容
function NewWraithSelectLayer:createCellView(cell, page)
    local pageRow, pageColumn = 2, 4 -- 2列4行
    local pageCountMax = pageRow * pageColumn

    local totalPage = self:totalPageCount() -- 总页数
    local currPageCount = pageCountMax
    if page == totalPage and page > 0 then
        currPageCount = #self.mNewWraithList - pageCountMax * (page - 1)
    end

    for i = 1, currPageCount do
        local tempIndex = i + (page - 1) * pageRow * pageColumn
        local currNewWraith = self.mNewWraithList[tempIndex]
        local tempModel = NewWraithModel.items[currNewWraith.NewWraithModelId]
        if tempModel then
            local tempRow = math.mod(i - 1, pageRow) --  从 0 开始计数
            local tempCol = math.ceil(i / pageRow) - 1 -- 从 0 开始计数

            -- 创建新妖灵的的cardnode
            local tempCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = true,
            onClickCallback = function(cardNode, data)
            local tempLayer = require("NewWraith.NewWraithInfoLayer").new(currNewWraith)
            self:addChild(tempLayer)
        end,
        })
        tempCard:setPosition(cc.p(80 + 540 * tempRow, 480 - 135 * tempCol))
        cell:addChild(tempCard)
        tempCard:setNewWraith(currNewWraith, {CardShowAttr.eBorder, CardShowAttr.eLevel})

        -- 显示新妖灵的名称
        local nameLabel = ui.newLabel({
        text = tempModel.name,
        size = 24,
        color = GetColorByQuality(tempModel.quality, 1),
        font = _FONT_TITLE,
        needOutLine = true,
        outlineSize = 2,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        })
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        nameLabel:setPosition(cc.p(135 + 540 * tempRow, 510 - 135 * tempCol))
        cell:addChild(nameLabel)

        -- 新妖灵的属性
        local attrInfoList = ConfigFunc:getNewWraithAttrInfo(currNewWraith.NewWraithModelId, currNewWraith.Lv)
        local tempCount = #attrInfoList
        local startPosY = tempCount > 1 and 475 or 460
        for index = 1, tempCount do
            local tempPosY = startPosY - 135 * tempCol - (index - 1) * 35
            -- 属性的名称
            local tempNameLabel = ui.newLabel({
            text = attrInfoList[index].name,
            font = _FONT_DEFAULT,
            color = ColorList.ccWhite,
            size = 24,
            needShadow = true
            })
            tempNameLabel:setPosition(cc.p(135 + 540 * tempRow, tempPosY))
            tempNameLabel:setAnchorPoint(cc.p(0, 0.5))
            cell:addChild(tempNameLabel)
            -- 属性的值
            local tempValueLabel = ui.createLabelWithBg({
            bgFilename = "dz_4.png",   -- 背景图片的文件名
            labelStr = attrInfoList[index].value,       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needShadow = true, -- 描边的颜色，可选设置
            })
            tempValueLabel:setAnchorPoint(cc.p(0, 0.5))
            tempValueLabel:setPosition(cc.p(200 + 540 * tempRow, tempPosY))
            cell:addChild(tempValueLabel)
        end

        -- 选择按钮
        local selectBtn = ui.newButton({
        normalImage = self.mLimitTypeList[tempModel.wraithType] and "c_84.png" or "c_7.png",
        text = TR("上阵"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        position = (cc.p(400 + 540 * tempRow, 480 - 135  * tempCol)),
        clickAction = function()
        -- 判断新妖灵的实例Id是否是有效Id
        if not IdIsValid(currNewWraith.Id) then
            return
        end

        -- 判断当前人物卡槽上是否已有相同类型的新妖灵
        if self.mLimitTypeList[tempModel.wraithType] then
            ui.showFlashView({parent = self, text = TR("该人物卡槽上已有该类型的妖灵")})
            return
        end

        -- 通过条件判断，可以调用回调函数了
        if self.mReturnCallback then
            self.mReturnCallback(currNewWraith.Id)
        end
    end,
    })
    cell:addChild(selectBtn)

    -- 第一页第一个妖灵
    if page == 1 and i == 1 then
        self.mSelectBtnForGuide = selectBtn
    end

    -- 判断是否已装备于其他人物卡槽
    local tempHero = self.mBattleNewWraithList[currNewWraith.Id]
    local heroModel = tempHero and HeroModel.items[tempHero.HeroModelId]
    if heroModel then
        local tempLabel = ui.newLabel({
        text = string.format(TR("已装备于%s"), heroModel.name),
        font = _FONT_DEFAULT,
        color = ColorList.ccBlack,
        size = 24,
        })
        tempLabel:setPosition(cc.p(400 + 540 * tempRow, 430 - 135  * tempCol))
        cell:addChild(tempLabel)
    end

    --横线
    local lineSprite = cc.Sprite:create("c_40.png")
    lineSprite:setPosition(cc.p(260 + 540 * tempRow, 410 - 135  * tempCol))
    lineSprite:setScaleX(2)
    cell:addChild(lineSprite)
end
end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function NewWraithSelectLayer:executeGuide()
    local function createGuideLayer(eventId)
    print("createGuideLayer eventId:", eventId)
    if self.mGuideLayer then
        self.mGuideLayer:setGuideInfo({
        eventID          = eventId,
        getCrystalRectCb = handler(self, self.getGuideCrystalRect),
        getClickRectCb   = handler(self, self.getClickRect),
        nextStepCb       = handler(self, self.nextStep),
        })
    else
    self.mGuideLayer = require("Guide.GuideLayer").new({
    eventID          = eventId,
    getCrystalRectCb = handler(self, self.getGuideCrystalRect),
    getClickRectCb   = handler(self, self.getClickRect),
    nextStepCb       = handler(self, self.nextStep),
    })
    self.mGuideLayer:setPosition(cc.p(0, 0))
    self:addChild(self.mGuideLayer)
end
end

if self.mGuideLayer then
    self.mGuideLayer:removeFromParent()
    self.mGuideLayer = nil
end
end

--- 获取引导的透明区域
--[[
-- 参数：
eventId：事件ID
]]
function NewWraithSelectLayer:getGuideCrystalRect(eventId)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function NewWraithSelectLayer:getClickRect(eventId)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function NewWraithSelectLayer:nextStep(eventId, guideId)
    self:executeGuide()
end

return NewWraithSelectLayer
