--[[
    文件名：GodIndiaSelectLayer.lua
    描述： 神纹选择界面
    创建人：yejiyun
    创建时间：2017.09.18
-- ]]

local Ctrl = require("Common.Ctrl")

local GodIndiaSelectLayer = class("GodIndiaSelectLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = params.godIndiaType == GodIndiaHelper.GodIndiaType.eSmall and TR("神纹选择") or TR("铭刻选择"),
        bgImage = "c_36.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = function()
            if params and params.closeCallback then 
                params.closeCallback(layer)
            else
                layer:removeFromParent()
            end 
        end
    })
    return layer
end)

function GodIndiaSelectLayer:ctor(params)
    self:loadParams(params)
    self:initData()
    self:createUI()
end

--加载参数
function GodIndiaSelectLayer:loadParams(params)
    self.mGodIndiaType = params.godIndiaType
    --已装备数据
    self.mEquippedData = params and params.equippedData or {}
    --已装备回调函数
    self.mEquippedCallback = params and params.equippedCallback
    --未装备数据
    self.mUnEquippedData = params and params.unEquippedData or {}
    --未装备回调函数
    self.mUnEquippedCallback = params and params.unEquippedCallback
end

--初始数据
function GodIndiaSelectLayer:initData()
    --每页条目数
    self.mPerPageItemNum = 6
    --每页一行条目数
    self.mPerPageRowItemNum = 2
    --选择页大小
    self.mSelectPageSize = cc.size(self.mBgSize.width - 180, self.mBgSize.height - 180)

    --根据类型设置数据模型和获得属性函数
    if self.mGodIndiaType == GodIndiaHelper.GodIndiaType.eSmall then 
        self.mResourceTypeSub = ResourcetypeSub.eGodIndiaSmall
        self.mGodIndiaDataModel = GodindiaSmallModel
        self.mGetGodIndiaGetAttrFunc = GodIndiaHelper.getGodIndiaSmallAttr
        self.mCardShowAttrs = {CardShowAttr.eBorder}
        self.mUnEquippedDataSortFunc = function(dataItemA, dataItemB)
            local cfgA = self.mGodIndiaDataModel.items[dataItemA.ModelId]
            local cfgB = self.mGodIndiaDataModel.items[dataItemB.ModelId]
            local itemAQuality = (cfgA and cfgA.quality) or 0
            local itemBQuality = (cfgB and cfgB.quality) or 0
            return itemAQuality > itemBQuality
        end
    else
        self.mResourceTypeSub = ResourcetypeSub.eGodIndiaBig
        self.mGodIndiaDataModel = GodindiaBigModel
        self.mGetGodIndiaGetAttrFunc = GodIndiaHelper.getGodIndiaBigAttr
        self.mCardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel}
        self.mUnEquippedDataSortFunc = function(dataItemA, dataItemB)
            local cfgA = self.mGodIndiaDataModel.items[dataItemA.ModelId]
            local cfgB = self.mGodIndiaDataModel.items[dataItemB.ModelId]
            local itemAQuality = (cfgA and cfgA.quality) or 0
            local itemBQuality = (cfgB and cfgB.quality) or 0
            if itemAQuality ~= itemBQuality then
                return itemAQuality > itemBQuality
            else
                return (dataItemA.Lv or 0) > (dataItemB.Lv or 0)
            end
        end
    end

    --排序可选择的数据
    table.sort(self.mUnEquippedData, self.mUnEquippedDataSortFunc)

    --已选择ID
    self.mSelectedIds = {}
    for _, selectedDataItem in ipairs(self.mEquippedData) do
        self.mSelectedIds[selectedDataItem.Id] = true
    end
    self.mGodIndiaData = self.mEquippedData
    for i, optinalDataItem in ipairs(self.mUnEquippedData) do
        table.insert(self.mGodIndiaData, optinalDataItem)
    end
end

--初始界面
function GodIndiaSelectLayer:createUI()
    if #self.mGodIndiaData < 1 then 
        self.mEmptyHintSprite =  ui.createLabelWithBg{
            bgFilename = "c_136.png",
            labelStr = self.mGodIndiaType == GodIndiaHelper.GodIndiaType.eSmall and TR("暂无可选择的神纹") or TR("暂无可选择的铭刻"),
            fontSize = 32,
            fontName = _FONT_DEFAULT,
            needOutLine = true,
            offsetY = -30,
            offset = 300,
        }
        self.mEmptyHintSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2)
        self.mEmptyHintSprite:setVisible(true)
        self.mBgSprite:addChild(self.mEmptyHintSprite)
    else
        self:createSelectPageView()
    end
end

--创建选择页界面
function GodIndiaSelectLayer:createSelectPageView()
    local pageview = require("Common.PageView").new({
        dataset = Ctrl.slice(self.mGodIndiaData, self.mPerPageItemNum),
        pageSize = self.mSelectPageSize,
        cellHandler = handler(self, self.createSelectPageViewItem),
    })
    pageview:align(display.LEFT_TOP, 90, self.mBgSize.height - 110)
    self.mBgSprite:addChild(pageview)
end

--创建选择页界面条目
function GodIndiaSelectLayer:createSelectPageViewItem(parent, index, pageInfo)
    local items = {}
    for i, pageItemInfo in ipairs(pageInfo) do
        local item = self:createSelectPageItem(pageItemInfo)
        table.insert(items, item)
    end
    local tableLayout = Ctrl.tableLayout({
        nodes = items, 
        col = self.mPerPageRowItemNum, 
        row = 0, 
        spacing = 5, 
        padding = {top = 0, right = 0, bottom = 0, left = 0},
    })
    tableLayout:align(display.CENTER_TOP, self.mSelectPageSize.width / 2, self.mSelectPageSize.height)
    parent:addChild(tableLayout)
end

--创建选择页内条目
function GodIndiaSelectLayer:createSelectPageItem(pageItemInfo)
    local itemSize = cc.size(self.mSelectPageSize.width / 2 - 10, self.mSelectPageSize.height / self.mPerPageItemNum * self.mPerPageRowItemNum)
    local itemNode = Ctrl.newNode()
    itemNode:setContentSize(itemSize)

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(itemSize.width, 4)
    lineSprite:align(display.CENTER_BOTTOM, itemSize.width / 2, 0)
    itemNode:addChild(lineSprite)

    --卡牌
    local cardNode = createCardNode({
        resourceTypeSub = self.mResourceTypeSub,
        instanceData = pageItemInfo, 
        cardShowAttrs = self.mCardShowAttrs,
        isTouch = false,
    })
    cardNode:setPosition(60, itemSize.height / 2)
    itemNode:addChild(cardNode)

    local relativePosX = 115
    local relativePosY = 120
    local relativeSpaceY = 30
    -- 名字标签
    local itemCfg = self.mGodIndiaDataModel and self.mGodIndiaDataModel.items and self.mGodIndiaDataModel.items[pageItemInfo.ModelId]
    local nameLabel = ui.newLabel({
        text = (itemCfg and itemCfg.name) or "",
        font = _FONT_PANGWA,
        needOutLine = true,
        color = GetColorByQuality((itemCfg and itemCfg.quality) or 10, 1)
    })
    nameLabel:align(display.LEFT_CENTER, relativePosX, relativePosY)
    itemNode:addChild(nameLabel)
    relativePosY = relativePosY - relativeSpaceY

    --属性
    local attr = self.mGetGodIndiaGetAttrFunc(pageItemInfo)
    for i , attrItem in ipairs(attr) do
        local atrrItemLabel = ui.newLabel({
            text = string.format("%s:%s%d", FightattrName[attrItem.fightattr], ColorList.green, attrItem.value),
            needOutLine = true,
            anchorPoint = cc.p(0, 0.5)
        })
        atrrItemLabel:setPosition(relativePosX, relativePosY)
        itemNode:addChild(atrrItemLabel)
        relativePosY = relativePosY - relativeSpaceY
    end

    --操作按钮
    local isEquipped = self.mSelectedIds[pageItemInfo.Id] or false
    local operationBtn
    local operationBtn = ui.newButton({
        normalImage = isEquipped and "c_151.png" or "c_7.png",
        text = isEquipped and TR("卸下") or TR("选择"),
        clickAction = function ()
            if isEquipped then 
                if self.mEquippedCallback then 
                    self.mEquippedCallback(self)
                end
            else
                if self.mUnEquippedCallback then 
                    self.mUnEquippedCallback(pageItemInfo, self)
                end
            end
        end,
    })
    operationBtn:setPosition(itemSize.width - 85, itemSize.height / 2)
    itemNode:addChild(operationBtn)

    return itemNode
end

return GodIndiaSelectLayer 