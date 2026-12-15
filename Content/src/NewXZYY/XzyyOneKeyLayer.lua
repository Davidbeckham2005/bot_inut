--[[
    文件名：XzyyOneKeyLayer
	描述：一键三星
	创建人：黄涛（大）
	创建时间：2015.05.27
-- ]]
local scheduler = cc.Director:getInstance():getScheduler()

local OneKeyType = {
    eThreeStar = 1,     -- 三星
    ePassLevel = 2,     -- 通关
}

local XzyyOneKeyLayer = class("XzyyOneKeyLayer", function(pargams)
    local layer  = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 210),
        bgImage         = "c_64.png",
        closeBtnImage   = "",
        title           = TR("奖励"),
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

function XzyyOneKeyLayer:ctor(pargams)
    self.onCloseCallback = pargams.callBack
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mFloor = pargams.currentFloor
    self.mType = pargams.type

    self.mRewardList = clone(pargams.baseGetGameResourceList)
    self.mBoxRewadList = clone(pargams.boxGetGameResourceList)
    self.mBgSize = self.mParentLayer:getContentSize()
    self:createListView()
end

function XzyyOneKeyLayer:createListView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction        vertical  horizontal
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.9, self.mBgSize.height * 0.78))
    self.mListView:setPosition(cc.p(20, 45))
    self.mParentLayer:addChild(self.mListView)

    self.mCurrentIndex = 1
    self.mListItemCount = #self.mRewardList

    local function onScheduler()
        if  self.mScheduleHandle then
            if (self.mCurrentIndex > self.mListItemCount) then
                self:closeScheduler()
                local lvItem = ccui.Layout:create()
                lvItem:setContentSize(cc.size(self.mBgSize.width * 0.9, self.mBgSize.height * 0.5))

                local cellSize = lvItem:getContentSize()

                --横线
                local lineSprite = cc.Sprite:create("c_40.png")
                lineSprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.9))
                lineSprite:setScaleX(2)
                lvItem:addChild(lineSprite)


                local label = ui.newLabel({
                    text = TR("{fbfe00}宝箱奖励"),
                    font = _FONT_TITLE,
                    size = 28,
                    needOutLine = true,
                })
                label:setPosition(cc.p(cellSize.width * 0.15, cellSize.height * 0.78))
                label:setAnchorPoint(cc.p(0, 0.5))
                lvItem:addChild(label)

                local label = ui.newLabel({
                    text = string.format(TR("恭喜你，共获得了{ff7a00}%d星"), #self.mRewardList * 3),
                    font = _FONT_DEFAULT,
                    size = 24,
                    needOutLine = true,
                })
                label:setPosition(cc.p(cellSize.width * 0.4, cellSize.height * 0.78))
                label:setAnchorPoint(cc.p(0, 0.5))
                lvItem:addChild(label)


                --奖励的listiew
                local tempListView = ccui.ListView:create()
                tempListView:setContentSize(cc.size(cellSize.width * 0.7, 180))
                tempListView:setPosition(cc.p(cellSize.width * 0.15, cellSize.height * 0.26))
                tempListView:setDirection(ccui.ScrollViewDir.horizontal)
                tempListView:setTouchEnabled(true)
                tempListView:setBounceEnabled(true)
                lvItem:addChild(tempListView)
                local goodsInfor = {}

                --只处理了属性和道具情况，如若出现其余情况，@策划
                for i ,v in pairs(self.mBoxRewadList) do
                    if v.PlayerAttr then
                        for j,v2 in pairs(v.PlayerAttr) do
                            table.insert(goodsInfor,v2)
                        end
                    end
                    if v.Goods then
                        for j,v2 in pairs(v.Goods) do
                            table.insert(goodsInfor,v2)
                        end
                    end
                end

                for index, item in ipairs(goodsInfor) do

                    local cellSize = cc.size(120, 180)
                    local cell = ccui.Layout:create()
                    cell:setContentSize(cellSize)

                    local tempCard = createCardNode({resourceTypeSub = tonumber(item.ResourceTypeSub), modelId = tonumber(item.GoodsModelId or 0),num = tonumber(item.Num),cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true})
                    local tempSize = tempCard:getContentSize()
                    tempCard:setPosition(cc.p(tempSize.width / 2, 90))
                    cell:addChild(tempCard)
                    tempListView:pushBackCustomItem(cell)
                end

                if #goodsInfor < 3 then
                    tempListView:setBounceEnabled(false)
                end


                local btnConfirm = ui.newButton({
                    normalImage = "c_7.png",
                    text = TR("确定"),
                    fontSize = 24,
                    position = cc.p(self.mBgSize.width * 0.45, 40),
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        self:onCloseLayer()
                    end
                })
                lvItem:addChild(btnConfirm)
                self.mListView:pushBackCustomItem(lvItem)
                self.mListView:forceDoLayout()
                self.mListView:jumpToBottom()
                return
            end
            self:refreshListView()
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 0.5, false)
end

function XzyyOneKeyLayer:refreshListView()
    self.mListView:removeAllChildren()

    for i = 1, self.mCurrentIndex do
        local data = self.mRewardList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(self.mBgSize.width * 0.9, self.mBgSize.height * 0.2))
        local cellSize = lvItem:getContentSize()

        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.8))
        lineSprite:setScaleX(2)
        lvItem:addChild(lineSprite)

        local labelStr = ""
        if self.mType == OneKeyType.eThreeStar then
            local hardStr = {
                TR("#00FF00简单"), TR("#C94C01普通"), TR("#FF0000困难")}

            labelStr = string.format("{fbfe00}"..TR("第%d关").."%s", self.mFloor, hardStr[i])
        else
            labelStr = string.format("{fbfe00}"..TR("第%d关")..TR("#FF0000困难"), self.mFloor + i - 1)
        end

        local label = ui.newLabel({
            text        = labelStr,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
        })
        label:setPosition(cc.p(cellSize.width * 0.15, cellSize.height * 0.36))
        label:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(label)

        local zhangong = ui.newLabel({
            text = string.format(TR("获得战功:{db_1124.png}%d"), data.PlayerAttr[1].Num),
            font = _FONT_DEFAULT,
            size = 25,
            needOutLine= true,
        })
        zhangong:setPosition(cc.p(cellSize.width * 0.4, cellSize.height * 0.36))
        zhangong:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(zhangong)

        self.mListView:pushBackCustomItem(lvItem)
    end
    self.mListView:forceDoLayout()

    if self.mCurrentIndex > 2 then
        self.mListView:getInnerContainer():setPosition(cc.p(0, 10))
    end
    self.mCurrentIndex  = self.mCurrentIndex + 1
end

function XzyyOneKeyLayer:onExit()
    self:closeScheduler()
end

function XzyyOneKeyLayer:onCloseLayer()
    if self.onCloseCallback then
        self.onCloseCallback()
        self:removeFromParent()
    else
        self:removeFromParent()
    end
end

function XzyyOneKeyLayer:closeScheduler()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

return XzyyOneKeyLayer