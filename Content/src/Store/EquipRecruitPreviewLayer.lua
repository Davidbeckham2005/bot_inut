--[[
文件名：EquipRecruitPreviewLayer.lua
描述：召唤装备预览页
创建人：shuaixitao
创建时间：2015.1.22
-- ]]
require("Config.CallequipOutoddsBRelation")
--- cell显示的卡数量
local ROW_COUNT = 6

local EquipRecruitPreviewLayer = class("EquipRecruitPreviewLayer", function()
local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "c_36.png",
title = TR("召唤预览"),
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

function EquipRecruitPreviewLayer:ctor()
    self.mCurrentList = CallequipOutoddsBRelation.items
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()

    local titleImg = cc.Sprite:create("c_20.png")
    titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 540))
    self.mParentLayer:addChild(titleImg)

    local lineSprite = cc.Sprite:create("c_38.png")
    lineSprite:setPosition(cc.p(540, 470))
    self.mParentLayer:addChild(lineSprite)

    self:createListView()
end

function EquipRecruitPreviewLayer:onEnterTransitionFinish()
    self:refreshListView()
end

-- 创建TableView
function EquipRecruitPreviewLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(938, 394))
    self.mListView:setPosition(cc.p(96, 70))
    self.mParentLayer:addChild(self.mListView)
end

function EquipRecruitPreviewLayer:refreshListView()
    if not self.mListView then
        return
    end
    self.mListView:removeAllChildren()
    for i = 1, math.ceil(table.maxn(self.mCurrentList) / ROW_COUNT) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(938, 120))
        for k = 1, ROW_COUNT do
            local idx = ROW_COUNT * (i - 1) + k
            local data = self.mCurrentList[idx]
            if data then
                local v = {
                num = 1,
                cardShowAttrs = {
                CardShowAttr.eBorder,
                CardShowAttr.eName,
                },
                isTouch = false,
                modelId = data.modelID,
                resourceTypeSub = data.typeID
                }
                local card, cardData = createCardNode(v)
                card:setPosition(cc.p(95 + ((k - 1)* 145), 75))
                if self.mCurrentList == self.mTreasureDebrisList then
                    cardData[CardShowAttr.eName].label:setString(data.name)
                end
                lvItem:addChild(card)
            end
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
end

return EquipRecruitPreviewLayer
