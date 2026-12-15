--[[
文件名：PreciousBoxLayer.lua
描述：展示宝箱打开的页
创建人：shuaixitao
创建时间：2015.1.20
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()
require("Config.CallequipConfig")
local MAX_ROW_COUNT = 5
local CardNode = require("Common.CardNode")

local PreciousBoxLayer = class("PreciousBoxLayer", function()
local layer =  CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "",
closeBtnImage = ""
}))
local function onNodeEvent(event)
if "enter" == event then
    if layer.onEnter then
        layer:onEnter()
    end
elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
layer:onEnterTransitionFinish()
elseif "exit" == event then
if layer.onExit then
    layer:onExit()
end
end
end
layer:registerScriptHandler(onNodeEvent)
return layer
end)

function PreciousBoxLayer:ctor(equipList, boxType, coolTime, callback)

    local btnText = TR("再召一次")
    local price =  CallequipConfig.items[1].perPrice
    if boxType == 10 then
        btnText = TR("再召十次")
        price = CallequipConfig.items[1].tenTimesPrice
    elseif boxType == 0 then
    btnText = TR("继续打开")
end

-- 是否打折
local welfare = require("TimedActivity.WelfareData")
local priceSave = welfare:getRecruitEquip()
if priceSave then
    price = price * priceSave / 100
end

self.mBoxType = boxType
self.mCallback = callback
self.mOnClose = onClose
self.mFreeCoolTime = coolTime
self.mShowCount = 1
self.mEquipList = {}

local iconName = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
-- 初始化掉落列表
self:initDropList(equipList)
--- 创建再召按
self.mBtnRecruit = ui.newButton({
normalImage = "c_7.png",
position = Adapter.AutoPos(420, 120),
text = btnText,
fontSize = 22,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
clickAction = function()
if self.mCallback then
    self.mCallback(self.mBoxType)
end
self:removeFromParent()
end
})
self.mBtnRecruit:setScale(Adapter.MinScale)
self:addChild(self.mBtnRecruit)
self.mBtnRecruit:setVisible(false)

self.mLabelDiamond = ui.newLabel({
text         = string.format("{%s}{8de4ff}%d",iconName, price),
x            = Adapter.AutoPosX(410),
y            = Adapter.AutoPosY(72),
font         = _FONT_TITLE,
size         = 20,
color        = ColorList.ccWhite,
needOutLine  = true,
outlineColor = ColorList.ccOutline,
align        = ui.TEXT_ALIGN_CENTER,
valign       = ui.TEXT_ALIGN_CENTER,
})
self:addChild(self.mLabelDiamond)

if self.mBoxType == 1 then
    -- 1次免费召唤剩余时间
    self.mLabelStoneCoolTime = ui.newLabel({
    text = "{fbfe00}{ffffff}",
    x = Adapter.AutoPosX(410),
    y = Adapter.AutoPosY(40),
    font = _FONT_TITLE,
    size = 20,
    color = ColorList.ccWhite,
    needOutLine = true,
    outlineColor = ColorList.ccOutline,
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_ALIGN_CENTER,
    })
    self:addChild(self.mLabelStoneCoolTime)
    self.mLabelStoneCoolTime:setVisible(false)

    local hintStr = ""
    if self.mFreeCoolTime > 0 then
        self.mTimerStart = true
        hintStr = string.format(TR("{fbfe00}%s{ffffff}后免费"), formatTimeEx(self.mFreeCoolTime))
        --self.mLabelStoneCoolTime:setVisible(true)
    else
    self.mLabelDiamond:setString(TR("本次召唤免费"))
end
end

self.mLabelDiamond:setVisible(false)
if self.mLabelStoneCoolTime then
    self.mLabelStoneCoolTime:setVisible(false)
end

--- 创建关闭按钮
self.mBtnClose = ui.newButton({
normalImage = "c_7.png",
position = Adapter.AutoPos(720, 120),
text = TR("确定"),
fontSize = 22,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
clickAction = function()
if self.mOnClose then
    self.mOnClose()
end
self:removeFromParent()
end
})
self.mBtnClose:setScale(Adapter.MinScale)
self:addChild(self.mBtnClose)
self.mBtnClose:setVisible(false)

self:addBoxEffect()
end

function PreciousBoxLayer:initDropList(list)

    if self.mBoxType ~= 0 then
        for i = 1, table.maxn(list) do --次数循环
            local baseGetResource = list[i]
            for key, v1 in pairs(baseGetResource) do
                if key == "Equip" then
                    for j = 1, table.maxn(v1) do
                        local tempData = {}
                        tempData.num = 1
                        tempData.isTouch = true
                        tempData.instanceData = v1[j]
                        tempData.resourceTypeSub = ResourcetypeSub.eWeapon
                        tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                        --- 整理出需要闪光特效的卡牌(橙装)
                        if tempData.instanceData then
                            local equip = EquipModel.items[tempData.instanceData.EquipModelId]
                            if equip and equip.quality >= 13 then
                                tempData.needEffect = true
                            end
                        end
                        table.insert(self.mEquipList, tempData)
                    end
                end
                if key == "Goods" then
                    for j = 1, table.maxn(v1) do
                        local tempData = {}
                        tempData.isTouch = true
                        tempData.num = v1[j].Num
                        tempData.modelId = v1[j].GoodsModelId
                        tempData.resourceTypeSub = v1[j].ResourceTypeSub
                        tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                        table.insert(self.mEquipList, tempData)
                    end
                end
            end
        end
    else
    for i = 1, table.maxn(list) do
        local resList = list[i]
        for k, v in pairs(resList) do
            if k == "TreasureDebris" then
                for j = 1, table.maxn(v) do
                    table.insert(self.mEquipList, {
                    typeID = v[j].ResourceTypeSub,
                    num = v[j].Num,
                    modelId = v[j].TreasureDebrisModelId,
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                    })
                end
            end
        end
    end
end
end

function PreciousBoxLayer:addBoxEffect()
    self.actionComplete = function()
    if self.mShowCount > table.maxn(self.mEquipList) then
        self.mBtnClose:setVisible(true)
        self.mBtnRecruit:setVisible(true)
        self.mLabelDiamond:setVisible(true)
        if self.mLabelStoneCoolTime then
            --self.mLabelStoneCoolTime:setVisible(true)
        end
        self.mShowEffectComplete = true
        return
    end
    local props = self.mEquipList[self.mShowCount]
    local card = createCardNode(props)
    card:setPosition(Adapter.AutoPos(710, 415))
    card:setScale(0.1 * Adapter.MinScale)
    self:addChild(card)

    local endX = ((self.mShowCount - 1) % 5)
    local endY = math.ceil(self.mShowCount / 5)
    local endPos = Adapter.AutoPos(endX * 135 + 300, 560 + (endY * -135))
    if table.maxn(self.mEquipList) == 1 then
        endPos = Adapter.AutoPos(568, 360)
    end
    local scaleTo = cc.ScaleTo:create(0.3, Adapter.MinScale * 1.0)
    local moveTo = cc.MoveTo:create(0.3, endPos)
    local action = cc.Sequence:create(cc.Spawn:create(moveTo, scaleTo), cc.CallFunc:create(function()
    if props.needEffect then
        local guang = ui.newEffect({
        parent = card,
        effectName = "effect_ui_bao",
        animation = "guang",
        position = cc.p(45, 45),
        loop = true,
        endRelease = false,
        startListener = function()
        ui.newEffect({
        parent = card,
        effectName = "effect_ui_bao",
        animation = "bao",
        position = cc.p(45, 45),
        loop = false,
        endRelease = false,
        })
    end
    })
    guang:setLocalZOrder(-1)
end
self.mShowCount = self.mShowCount + 1
self.actionComplete()
end))
card:runAction(action)
end

self.actionComplete()
end


function PreciousBoxLayer:onEnter()
    --[[
    if self.mBoxType == 10 or self.mScheduleHandle then
        return
    end
    local onScheduler = function()

    if self.mFreeCoolTime > 0 then
        self.mFreeCoolTime = self.mFreeCoolTime - 1
    end

    if self.mLabelStoneCoolTime and self.mShowEffectComplete then
        self.mLabelStoneCoolTime:setVisible(self.mFreeCoolTime > 0)
        if self.mFreeCoolTime > 0 then
            text = string.format("{fbfe00}%s{ffffff}后免费",formatTimeEx(self.mFreeCoolTime))
            self.mLabelStoneCoolTime:setString(text)
            local iconName = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
            self.mLabelDiamond:setString(string.format("{%s}{8de4ff}%d",iconName, CallequipConfig.items[1].perPrice))
        else
        if self.mIsGetEquipInfo then
            self.mLabelDiamond:setString(TR("本次铸造免费"))
        end
    end
end
end
self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 1.0, false)
--]]
end

function PreciousBoxLayer:onExit()
    --if self.mScheduleHandle then
    --    scheduler:unscheduleScriptEntry(self.mScheduleHandle)
    --    self.mScheduleHandle = nil
    --end
end

return PreciousBoxLayer
