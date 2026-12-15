--[[
    文件名：GrabTenLayer
	描述：夺宝10连抽
	创建人：黄涛（大）
	创建时间：2014.12.30
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()

local GrabTenLayer = class("BatchRewardLayer", function()
    local layer  = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 210),
        bgImage = "c_36.png",
        closeBtnImage = "",
        isCloseOnTouch = true,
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

function GrabTenLayer:ctor(pargams)
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.onCloseCallback = pargams.onClose
    self.treasureDebrisId = pargams.treasureDebris

    local titleImg = cc.Sprite:create("c_72.png")
    titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 575))
    self.mParentLayer:addChild(titleImg)

    local titleBkgImg = cc.Sprite:create("c_20.png")
    titleBkgImg:setPosition(cc.p(130, 8))
    titleImg:addChild(titleBkgImg)

    local lblLayerTitle = ui.newLabel({
        text = TR("抢10次战报"),
        x = 88,
        y = 15,
        font = _FONT_TITLE,
        size = 35,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    titleBkgImg:addChild(lblLayerTitle)

    self.mRewardList = clone(pargams.reward)
    self:createListView()

end
function GrabTenLayer:createListView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction        vertical  horizontal
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(960, 400))
    self.mListView:setPosition(cc.p(78, 45))
    self.mParentLayer:addChild(self.mListView)

    self.mCurrentIndex = 1
    self.mListItemCount = self.mRewardList.ChoiceGameResource and #self.mRewardList.ChoiceGameResource or 0

    local name = TreasureDebrisModel.items[self.treasureDebrisId].name
    self.mResultLabel = ui.newLabel({
        text = self.mRewardList.IsWinLootSuccess == 1 and string.format("{fbfe00}"..TR("寻宝").."{06ff00}%d{fbfe00}"..TR("次")..",{fbfe00}"..TR("第").."{06ff00}%d{fbfe00}"..TR("次寻到").."{00ecff}%s{fbfe00}"..TR("连续寻宝终止!"), self.mListItemCount,self.mListItemCount, name)  or string.format("{fbfe00}"..TR("寻宝").."{06ff00}%d{fbfe00}"..TR("次")..",{e71312}"..TR("没有寻到碎片!"), self.mListItemCount) ,
        x = self.mParentLayer:getContentSize().width * 0.5,
        y = self.mParentLayer:getContentSize().height * 0.75,
        font = _FONT_TITLE,
        size = 34,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mResultLabel:setVisible(false)
    self.mParentLayer:addChild(self.mResultLabel)

    local function onScheduler()
        if  self.mScheduleHandle then
            if (self.mCurrentIndex > self.mListItemCount) then
                self:closeScheduler()
                local lvItem = ccui.Layout:create()
                lvItem:setContentSize(cc.size(960, 90))
                local btnConfirm = ui.newButton({
                    normalImage = "c_7.png",
                    text = TR("确定"),
                    fontSize = 24,
                    position = cc.p(480, 40),
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    clickAction = function()
                        self:onCloseLayer()
----                        self:setVisible(false)
----                        NetworkResData:showUpdateLayer(handler(self, self.onCloseLayer))
--
--                        --升级判断
--                        NetworkResData:showUpdateLayer(function()
--                        --是否开启新手引导的判断
--                            GuideMng:checkModuleJump()
--                        end)

                    end
                })
                lvItem:addChild(btnConfirm)
                self.mListView:pushBackCustomItem(lvItem)
                self.mListView:forceDoLayout()
                self.mListView:jumpToBottom()
                self.mResultLabel:setVisible(true)
                return
            end
            self:refreshListView()
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 0.5, false)
end
function GrabTenLayer:refreshListView()

    self.mListView:removeAllChildren()
    for i = self.mCurrentIndex > 5 and ( self.mCurrentIndex - 4) or 1, self.mCurrentIndex do
        local data = self.mRewardList.BaseGameResource[1]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(960, 172))

        local cellBkg = cc.Sprite:create("c_81.png")
        cellBkg:setPosition(cc.p(480, 70))
        lvItem:addChild(cellBkg)

        local titleBkg = cc.Sprite:create("zy_4.png")
        titleBkg:setPosition(cc.p(330, 165))
        cellBkg:addChild(titleBkg)

        local label = ui.newLabel({
            text = string.format("{fbfe00}"..TR("第%d次寻宝："), i),
            x = 125,
            y = 165,
            font = _FONT_TITLE,
            size = 30,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        cellBkg:addChild(label)

        local choicelabel = ui.newLabel({
            text = "{fbfe00}"..TR("翻牌获得:"),
            x = cellBkg:getContentSize().width * 0.6,
            y = cellBkg:getContentSize().height * 0.5,
            font = _FONT_TITLE,
            size = 30,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        cellBkg:addChild(choicelabel)

        local textReward = string.format("{000000}{%s}%d       {%s}%d       "..TR("耐力").." {e71312}-%d",
            GetPlayerAttrImage(data.PlayerAttr[1].ResourceTypeSub), data.PlayerAttr[1].Num,
            GetPlayerAttrImage(data.PlayerAttr[2].ResourceTypeSub), data.PlayerAttr[2].Num,
            StaConfig.items[1].perUseNum)
        local label = ui.newLabel({
            text = textReward,
            x = 250,
            y = cellBkg:getContentSize().height * 0.5,
            font = _FONT_DEFAULT,
            size = 30,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        cellBkg:addChild(label)

        local tempData = self.mRewardList.ChoiceGameResource[i]

        local cardNode, cardInfor =  createCardNode({resourceTypeSub = tempData.ResourceTypeSub, modelId = tempData.ModelId , num = tempData.Num, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true})
        cardNode:setPosition(cc.p(cellBkg:getContentSize().width * 0.8, cellBkg:getContentSize().height * 0.55))
        cellBkg:addChild(cardNode)

        if not self.mLayer then
            if ResourceSubIsEquip(tempData.ResourceTypeSub) or ResourceSubIsTresureDebris(tempData.ResourceTypeSub) then    -- 装备或者"宝物碎片"
                local quality = GetResourceQuality(tempData.ResourceTypeSub, tempData.ModelId)
                local colorLv = getColorLvByQuality(quality)
                local isShowEffect = true

                local excpetList = {
                    15040301,15040302,15040303,15040401,15040402,15040403,
                    15032301,15032302,15032303,15032401,15032402,15032403
                }

                for i ,v in pairs(excpetList) do
                    if tempData.ModelId == v then
                        isShowEffect = false
                        break
                    end
                end

                if isShowEffect == true and colorLv >= 4 then
                    self.mLayer = require("Grab.ShowEffectLayer").new(colorLv, tempData.ModelId)
                    self:addChild(self.mLayer)
                    self.mLayer:runAction(cc.Sequence:create({cc.DelayTime:create(1.5), cc.CallFunc:create(function()self.mLayer:removeFromParent()end)}))
                end
            end
        end

        self.mListView:pushBackCustomItem(lvItem)
    end
    self.mListView:forceDoLayout()

    if self.mCurrentIndex > 2 then
        self.mListView:getInnerContainer():setPosition(cc.p(0, 10))
    end
    self.mCurrentIndex  = self.mCurrentIndex + 1
end

function GrabTenLayer:onExit()
    self:closeScheduler()
end

function GrabTenLayer:onCloseLayer()
    if self.mRewardList.IsWinLootSuccess == 1 and self.onCloseCallback then
        self.onCloseCallback()
    else
        self:removeFromParent()
    end

end
function GrabTenLayer:closeScheduler()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

return GrabTenLayer