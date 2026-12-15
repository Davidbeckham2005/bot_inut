--[[
    文件名：GodIndiaBigInfoLayer.lua
    描述： 铭刻信息界面
    创建人：yejiyun
    创建时间：2017.09.18
-- ]]

local GodIndiaBigInfoLayer = class("GodIndiaBigInfoLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = TR("铭刻详情"),
        bgImage = "c_139.png",     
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

function GodIndiaBigInfoLayer:ctor(params)
    self:loadParams(params)
    self:initData()
    self:createUI()
    self:refreshInfoView()
end

--加载参数
function GodIndiaBigInfoLayer:loadParams(params)
    self.mGodIndiaBigInfo = params and params.godIndiaBigInfo
    self.mParent = params and params.parent
    self.mSlotId = params and params.slotId
end

--初始数据
function GodIndiaBigInfoLayer:initData()
    --是否是最大等级
    self.mIsMaxLv = GodIndiaHelper.getGodIndiaBigIsMaxLv(self.mGodIndiaBigInfo)
    --已解锁天赋ID
    self.mUnlockedTalIds = {}
    if self.mGodIndiaBigInfo and self.mGodIndiaBigInfo.TalIDStr and self.mGodIndiaBigInfo.TalIDStr ~= "" then
        self.mUnlockedTalIds = string.split(self.mGodIndiaBigInfo.TalIDStr, ",")
    end
end

--初始界面
function GodIndiaBigInfoLayer:createUI()
    --信息界面父节点
    self.mInfoViewParatNode = cc.Node:create()
    self.mBgSprite:addChild(self.mInfoViewParatNode)

    --升级按钮
    local btnSpaceX = 220
    local btnPosY = 70
    local lvUpBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("升级"),
        position = cc.p(self.mBgSize.width / 2 - btnSpaceX, btnPosY),
        clickAction = function()
            local lvUpLayer = require("Equipment.GodIndiaBigLvUpLayer").new({
                godIndiaBigInfo = self.mGodIndiaBigInfo,
                slotId = self.mSlotId,
                closeCallback = function(layer)
                    if layer and layer.removeFromParent then
                        layer:removeFromParent()
                    end
                    pcall(function()
                        self:resetInitData()
                        self:refreshInfoView()
                    end)
                end,
            })
            self:addChild(lvUpLayer)
        end
    })
    self.mBgSprite:addChild(lvUpBtn)

    --天赋重置按钮
    local talRestBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("天赋重置"),
        position = cc.p(self.mBgSize.width / 2, btnPosY),
        clickAction = function()
            local talResetLayer = require("Equipment.GodIndiaBigTalResetLayer").new({
                godIndiaBigInfo = self.mGodIndiaBigInfo,
                slotId = self.mSlotId,
                closeCallback = function(layer)
                    layer:removeFromParent()
                    self:resetInitData()
                    self:refreshInfoView()
                end,
            })
            self:addChild(talResetLayer)
        end
    })
    self.mBgSprite:addChild(talRestBtn)

    --更换按钮
    local replaceBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("更换"),
        position = cc.p(self.mBgSize.width / 2 + btnSpaceX, btnPosY),
        clickAction = function()
            local unEquippedData = GodIndiaHelper.getGodIndiaBigUnEquippedList()
            local equippedData = {}
            table.insert(equippedData, clone(self.mGodIndiaBigInfo))
            local selectLayer = require("Equipment.GodIndiaSelectLayer").new({
                godIndiaType = GodIndiaHelper.GodIndiaType.eBig,
                equippedData = equippedData,
                equippedCallback = function (layer)
                    self.mParent:requestEquipGodIndiaBig(self.mSlotId, EMPTY_ENTITY_ID, function ()
                        layer:removeFromParent()
                        self:removeFromParent()
                    end)
                end,
                unEquippedData = unEquippedData,
                unEquippedCallback = function (godIndiaBigInfo, layer)
                    self.mParent:requestEquipGodIndiaBig(self.mSlotId, godIndiaBigInfo.Id, function ()
                        layer:removeFromParent()
                        self.mGodIndiaBigInfo = godIndiaBigInfo
                        self:resetInitData()
                        self:refreshInfoView()
                    end)
                end
            })
            self:addChild(selectLayer)
        end
    })
    self.mBgSprite:addChild(replaceBtn)
end

--重设初始数据
function GodIndiaBigInfoLayer:resetInitData()
    --是否是最大等级
    self.mIsMaxLv = GodIndiaHelper.getGodIndiaBigIsMaxLv(self.mGodIndiaBigInfo)
    --已解锁天赋ID
    self.mUnlockedTalIds = {}
    if self.mGodIndiaBigInfo and self.mGodIndiaBigInfo.TalIDStr and self.mGodIndiaBigInfo.TalIDStr ~= "" then
        self.mUnlockedTalIds = string.split(self.mGodIndiaBigInfo.TalIDStr, ",")
    end
end

--刷新信息
function GodIndiaBigInfoLayer:refreshInfoView()
    self.mInfoViewParatNode:removeAllChildren()

    --名称标签
    local bigCfg = self.mGodIndiaBigInfo and GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[self.mGodIndiaBigInfo.ModelId]
    local nameLabel = ui.newLabel({
        text = (bigCfg and bigCfg.name) or TR("古代铭刻"),
        needOutLine = true,
        color = GetColorByQuality((bigCfg and bigCfg.quality) or 15, 1),
        align = ui.TEXT_ALIGN_CENTER,
    })
    nameLabel:setPosition(self.mBgSize.width / 2, 525)
    self.mInfoViewParatNode:addChild(nameLabel)

    --等级标签
    local lvLabelPosX, lvLabelPosY = nameLabel:getPosition()
    lvLabelPosX = lvLabelPosX + nameLabel:getContentSize().width / 2 + 20

    local lvLabel = ui.newLabel({
        text = string.format(TR("等级: %s%d/%d"), ColorList.gold, self.mGodIndiaBigInfo.Lv, GodIndiaHelper.getGodIndiaBigCurMaxLv(self.mSlotId)),
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5),
    })
    lvLabel:setPosition(lvLabelPosX, lvLabelPosY)
    self.mInfoViewParatNode:addChild(lvLabel)

    --卡牌
    local cardNode = createCardNode({
        resourceTypeSub = ResourcetypeSub.eGodIndiaBig,
        instanceData = self.mGodIndiaBigInfo, 
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel},
        isTouch = false,
    })
    cardNode:setPosition(self.mBgSize.width / 2, 460)
    self.mInfoViewParatNode:addChild(cardNode)

    --经验进度条
    local curValue, maxValue = GodIndiaHelper.getGodIndiaBigExpProgressBarCurAndMaxValue(self.mGodIndiaBigInfo)
    local expProgressBar = require("Common.ProgressBar").new({
        bgImage = "xyzy_16.png",
        barImage = "xyzy_17.png",
        contentSize = cc.size(200, 20),
        currValue = curValue,
        maxValue = maxValue,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    expProgressBar:setPosition(self.mBgSize.width / 2, 395)
    self.mInfoViewParatNode:addChild(expProgressBar)

    --当前等级属性
    local curLvAttr = GodIndiaHelper.getGodIndiaBigAttr(self.mGodIndiaBigInfo)
    local attrItemBeginPosY = 360
    local attrItemLabelSpaceY = 30
    local attrItemLabelPosX = 360
    for i , attrItem in ipairs(curLvAttr) do
        local atrrItemLabel = ui.newLabel({
            text = string.format("%s:%d", FightattrName[attrItem.fightattr], attrItem.value),
            needOutLine = true,
            anchorPoint = cc.p(1, 0.5),
            align = ui.TEXT_ALIGN_RIGHT,
        })
        atrrItemLabel:setPosition(attrItemLabelPosX, attrItemBeginPosY - (i - 1) * attrItemLabelSpaceY)
        self.mInfoViewParatNode:addChild(atrrItemLabel)
    end

    --箭头
    local arrowPos = cc.p(self.mBgSize.width / 2, 330)
    local arrowSprite = ui.newSprite("c_29.png")
    arrowSprite:setPosition(arrowPos)
    self.mInfoViewParatNode:addChild(arrowSprite)

    attrItemLabelPosX = 480
    if not self.mIsMaxLv then 
        --下一级属性
        local nextLvAttr = GodIndiaHelper.getGodIndiaBigNextLvAttr(self.mGodIndiaBigInfo)
        for i , attrItem in ipairs(nextLvAttr) do
            local atrrItemLabel = ui.newLabel({
                text = string.format("%s:%s%d", FightattrName[attrItem.fightattr], ColorList.green, attrItem.value),
                needOutLine = true,
                anchorPoint = cc.p(0, 0.5)
            })
            atrrItemLabel:setPosition(attrItemLabelPosX, attrItemBeginPosY - (i - 1) * attrItemLabelSpaceY)
            self.mInfoViewParatNode:addChild(atrrItemLabel)
        end
    else
        --已满级提示标签
        local fullLvTipLabel = ui.newLabel({
            text = TR("已满级"),
            needOutLine = true,
            anchorPoint = cc.p(0, 0.5),
            color = ColorList.ccGreen,
            size = 28,
        })
        fullLvTipLabel:setPosition(attrItemLabelPosX, arrowPos.y)
        self.mInfoViewParatNode:addChild(fullLvTipLabel)
    end

    --天赋字标签
    local talWordLabel = ui.newLabel({
        text = TR("天赋"),
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER, 
    })
    talWordLabel:setPosition(self.mBgSize.width / 2, 275)
    self.mInfoViewParatNode:addChild(talWordLabel)

    --天赋解锁
    local talTextInfo = {}
    for i, talItem in ipairs(GodindiaBigTalnumRelation.items) do 
        if self.mGodIndiaBigInfo.Lv >= talItem.needLv then 
            local tid = tonumber(self.mUnlockedTalIds[i])
            local talCfg = tid and TalModel and TalModel.items and TalModel.items[tid]
            local talInfo = talCfg and talCfg.intro or ""
            table.insert(talTextInfo, string.format(TR("天赋%d:%s%s"), i, ColorList.green, talInfo))
        else
            table.insert(talTextInfo, string.format(TR("%s%d级%s解锁天赋"), ColorList.red, talItem.needLv, ColorList.white))
        end
    end

    local listView = ccui.ListView:create()
    listView:setBounceEnabled(true)
    listView:setContentSize(cc.size(500, 150))
    listView:setAnchorPoint(cc.p(0.5, 0))
    listView:setPosition(cc.p(self.mBgSize.width / 2, 110))
    self.mInfoViewParatNode:addChild(listView)

    for k, text in ipairs(talTextInfo) do
        local length = string.len(text)
        local width  = 580
        local height = length >= 70 and 60 or 30

        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(width, height))

        --天赋文本标签
        local talTextLabel = ui.newLabel({
            text        = text,
            needOutLine = true,
            size        = 22,
            align       = length >= 70 and ui.TEXT_ALIGN_LEFT or ui.TEXT_ALIGN_CENTER,
            dimensions  = cc.size(width, 0)
        })
        talTextLabel:setPosition(width / 2, height / 2)
        lvItem:addChild(talTextLabel)

        listView:pushBackCustomItem(lvItem)
    end
end

return GodIndiaBigInfoLayer 