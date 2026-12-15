--[[
文件名：WarfareSpiritSelectLayer .lua
描述：选择战灵
创建人：yuechunlin
创建时间：2016.08.23
-- ]]

local WarfareSpiritSelectLayer = class("WarfareSpiritSelectLayer ", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "c_64.png",
closeBtnImage = "c_15.png",
title = TR("选择灵珠")
}))
end)

function WarfareSpiritSelectLayer:ctor(pargrams)
    self.mCurSpiritId = pargrams.curId or EMPTY_ENTITY_ID
    self.mSpiritList = pargrams.spiritList or {}
    self.mCallback = pargrams.callback
    self.mIsHoldComBatSpirit = false

    self.mSize = self.mBgSprite:getContentSize()

    local checkBox = ccui.CheckBox:create()
    checkBox:loadTextureBackGround("c_48.png")
    checkBox:loadTextureBackGroundSelected("c_48.png")
    checkBox:loadTextureFrontCross("c_47.png")
    checkBox:setPosition(cc.p(100,515))
    checkBox:setScale(0.8)
    self.mBgSprite:addChild(checkBox)
    checkBox:addEventListener(function ( pSender,eventType )
    self.mIsHoldComBatSpirit = (eventType == ccui.CheckBoxEventType.selected and true or false)
    self._reload_listview_data()
end)

local desLabel = ui.newLabel({
text = TR("隐藏已镶嵌的灵珠"),
color = ColorList.ccBlack,
size = 24,
})
desLabel:setAnchorPoint(cc.p(0,0.5))
desLabel:setPosition(cc.p(130,515))
self.mBgSprite:addChild(desLabel)

self:createList()
end

function WarfareSpiritSelectLayer:createList()
    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(520,440))
    tempListView:setPosition(cc.p(68, 40))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)
    self.mBgSprite:addChild(tempListView)

    local formationInfo = NetworkResData:getFormationInfo().SlotInfos

    local function cellForListView( data,config )
    local layout = ccui.Layout:create()
    layout:setBackGroundImage("c_42.png")
    layout:setBackGroundImageScale9Enabled(true)
    layout:setContentSize(cc.size(520,100))

    local cardNode = createCardNode({
    resourceTypeSub = ResourcetypeSub.eWarfareSpirit,
    modelId = data.ModelId,
    num = 0,
    cardShowAttrs = {CardShowAttr.eBorder},
    isTouch = true,
    })
    cardNode:setScale(0.8)
    cardNode:setPosition(cc.p(50,50))
    layout:addChild(cardNode)

    local _,color = colorLV2Text(config.colorLV)
    local nameLabel = ui.newLabel({
    text = string.format("{%s}%s",color,config.name),
    size = 24,
    needOutLine = true,
    })
    nameLabel:setAnchorPoint(cc.p(0,0.5))
    nameLabel:setPosition(cc.p(120,70))
    layout:addChild(nameLabel)

    local initAttr = AnalysisStrAttrList(config.initialAttr)
    local addAttr = AnalysisStrAttrList(config.addAttr)
    -- 计算当前等级一共增加了多少属性值
    local attrValue = initAttr[1].value + data.Lv * addAttr[1].value
    local attrLabel = ui.newLabel({
    text = string.format("%s:%d",FightattrName[initAttr[1].fightattr],attrValue),
    color = ColorList.ccBlack,
    size = 22,
    })
    attrLabel:setAnchorPoint(cc.p(0,0.5))
    attrLabel:setPosition(cc.p(120,30))
    layout:addChild(attrLabel)

    local HeroModelId = table.foreach(formationInfo,function ( k,v )
    return table.foreach(v.Warfarespirit,function ( j,o )
    if o.Id == data.Id then
        return v.HeroModelId
    end
end)
end)

if IdIsValid(HeroModelId) then
    local heroConfig = HeroModel.items[HeroModelId]
    local heroNameLabel = ui.newLabel({
    text = string.format("%s%s%s",heroConfig.name,ColorList.green,TR("装备")),
    color = GetColorByColorLv(heroConfig.quality,1,true),
    size = 20,
    needOutLine = true,
    })
    heroNameLabel:setPosition(cc.p(400,75))
    layout:addChild(heroNameLabel)

    if self.mIsHoldComBatSpirit then
        return
    end
end

local selectBtn = ui.newButton({
normalImage = "c_8.png",
text = (self.mCurSpiritId == data.Id) and TR("卸载") or TR("选择"),
clickAction = function ( ... )
if self.mCallback then
    self.mCallback(data.Id,self.mCurSpiritId ~= data.Id)
end
self:removeFromParent()
end
})
selectBtn:setScale(0.8)
selectBtn:setPosition(cc.p(400,35))
layout:addChild(selectBtn)
return layout
end

local emptyHintSprite
local function reloadData( ... )
tempListView:removeAllItems()
local visibleCount = 0
for k,v in pairs(self.mSpiritList) do
    local mid = tonumber(v.ModelId or v.WarfarespiritModelId)
    local config = mid and WarfarespiritModel.items[mid]
    if config then
        v.ModelId = mid
        local item = cellForListView(v,config)
        if not tolua.isnull(item) then
            tempListView:pushBackCustomItem(item)
            visibleCount = visibleCount + 1
        end
    end
end

if visibleCount <= 0 then
    local totalOwned = #(NetworkResData:getWarfarespiritInfo() or {})
    local hintText = totalOwned > 0
        and TR("Không còn Linh Châu khác loại để khảm!\nMỗi tướng chỉ khảm tối đa 1 viên mỗi loại thuộc tính.\nPhân giải Cuộn Kết Giới để tìm thêm loại khác.")
        or TR("Chưa có Linh Châu để chọn, phân giải Cuộn Kết Giới có thể nhận Linh Châu!")
    if tolua.isnull(emptyHintSprite) then
        emptyHintSprite = ui.newLabel({
            text = hintText,
            size = 22,
            color = ColorList.ccWhite,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
            dimensions = cc.size(470, 0),
        })
        local bgSz = self.mBgSize or self.mSize
        emptyHintSprite:setPosition(cc.p(bgSz.width / 2, 300))
        self.mBgSprite:addChild(emptyHintSprite)
    elseif emptyHintSprite.setString then
        emptyHintSprite:setString(hintText)
    end
else
    if not tolua.isnull(emptyHintSprite) then
        emptyHintSprite:removeFromParent()
        emptyHintSprite = nil
    end
end
end
self._reload_listview_data = reloadData
self._reload_listview_data()
end

return WarfareSpiritSelectLayer

