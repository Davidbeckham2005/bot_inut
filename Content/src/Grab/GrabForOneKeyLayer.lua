--[[
    文件名：GrabForOneKeyLayer
	描述： 一键抢夺
	创建人：黄涛（大）
	创建时间：2015.06.11
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()

local GrabForOneKeyLayer = class("BatchRewardLayer", function()
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage      = "c_36.png",
        closeBtnImage = "",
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

function GrabForOneKeyLayer:ctor(pargams)
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.onCloseCallback = pargams.onClose


    self.mGrabInfor = {}
    local temp = pargams.reward.LastTreasureModelId
    for i = pargams.reward.TotalLootCount,1,-1 do
        for j,v2 in pairs(pargams.reward.LootInfo) do
            if tonumber(j) == i then
                temp = v2
                break
            end
        end
        table.insert(self.mGrabInfor,1,temp)
    end

    for i, v in pairs(self.mGrabInfor) do
        if not self.mTreasureDebrisId then
            self.mTreasureDebrisId = v
        end

        if v < self.mTreasureDebrisId then
            self.mTreasureDebrisId = v
        end
    end

    local titleImg = cc.Sprite:create("c_72.png")
    titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 575))
    self.mParentLayer:addChild(titleImg)

    local titleBkgImg = cc.Sprite:create("c_20.png")
    titleBkgImg:setPosition(cc.p(130, 8))
    titleImg:addChild(titleBkgImg)

    local lblLayerTitle = ui.newLabel({
        text        = TR("一键寻宝战报"),
        x           = 88,
        y           = 15,
        font        = _FONT_TITLE,
        size        = 35,
        color       = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER,
    })
    titleBkgImg:addChild(lblLayerTitle)

    self.mRewardList = clone(pargams.reward)
    self:createListView()

end
function GrabForOneKeyLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(960, 450))
    self.mListView:setPosition(cc.p(80, 55))
    self.mParentLayer:addChild(self.mListView)

    local tempLabel = ui.newLabel({
        text        = TR("点击任意位置结束"),
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccBlue,
    })
    tempLabel:setScale(0.9)
    tempLabel:setPosition(cc.p(200, 50))
    self.mParentLayer:addChild(tempLabel)

    tempLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(
                cc.ScaleTo:create(1,1.1),
                cc.ScaleTo:create(1,1)
            )))

    self.mCurrentIndex = 1
    self.mListItemCount = self.mRewardList.ChoiceGameResource and #self.mRewardList.ChoiceGameResource or 0

    local function onScheduler()
        if self.mScheduleHandle then
            if (self.mCurrentIndex > self.mListItemCount) then
                self:closeScheduler()

                local lvItem = ccui.Layout:create()
                lvItem:setContentSize(cc.size(960, 90))

                local btnConfirm = ui.newButton({
                    normalImage     = "c_7.png",
                    text            = TR("确定"),
                    fontSize        = 24,
                    position        = cc.p(480, 40),
                    textColor       = ColorList.ccWhite,
                    outlineColor    = ColorList.ccOutline,
                    clickAction     = function()
                        self:onCloseLayer()
                    end
                })
                lvItem:addChild(btnConfirm)

                if not tolua.isnull(tempLabel) then
                    tempLabel:removeFromParent()
                end

                self.mListView:pushBackCustomItem(lvItem)
                self.mListView:forceDoLayout()
                self.mListView:jumpToBottom()
                return
            end
            self:refreshListView()
        end
    end
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 0.5, false)

    local eventLayout = ccui.Layout:create()
    eventLayout:setContentSize(display.size)
    eventLayout:setTouchEnabled(true)
    self:addChild(eventLayout)

    eventLayout:addTouchEventListener(function ( pSender, eventType )
        if eventType == ccui.TouchEventType.ended then
            self.mCurrentIndex = self.mListItemCount

            onScheduler()
            
            eventLayout:removeFromParent()
        end
    end)
end

function GrabForOneKeyLayer:refreshListView()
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

        local resout = ui.newLabel({
            text = TR("{ff0000}失败"),
            x = 300,
            y = 165,
            font = _FONT_TITLE,
            size = 30,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
        })
        cellBkg:addChild(resout)

        --创建碎片名字
        local name = TreasureDebrisModel.items[self.mGrabInfor[i]].name

        local nameLabel = ui.newLabel({
            text = name,
            x = 450,
            y = 165,
            font = _FONT_TITLE,
            size = 30,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
        })
        cellBkg:addChild(nameLabel)

        for j ,v in pairs(self.mRewardList.LootInfo) do
            if tonumber(j) == i then
                resout:setString(TR("{06ff00}成功"))
                break
            end
        end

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
            text    = textReward,
            x       = 250,
            y       = cellBkg:getContentSize().height * 0.5,
            font    = _FONT_DEFAULT,
            size    = 30,
            align   = ui.TEXT_ALIGN_LEFT,
            valign  = ui.TEXT_ALIGN_CENTER,
        })
        cellBkg:addChild(label)

        local tempData = self.mRewardList.ChoiceGameResource[i]

        local cardNode, cardInfor =  createCardNode({
            resourceTypeSub = tempData.ResourceTypeSub, 
            modelId         = tempData.ModelId , 
            num             = tempData.Num, 
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},
            isTouch         = true
        })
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

                    self.mLayer:runAction(cc.Sequence:create({
                        cc.DelayTime:create(1.5), 
                        cc.CallFunc:create(function()
                            self.mLayer:removeFromParent()
                        end)
                    }))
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

function GrabForOneKeyLayer:onExit()
    self:closeScheduler()
end

function GrabForOneKeyLayer:onCloseLayer()
    if self.onCloseCallback then
        self.onCloseCallback(self)
    else
        self:removeFromParent()
    end
end

function GrabForOneKeyLayer:closeScheduler()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

return GrabForOneKeyLayer