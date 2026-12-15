--[[
    文件名：NewWraithUpdateLayer
	描述：新妖灵升级页面
	创建人：liaoyuangang
	创建时间：2015.05.26
-- ]]

local NewWraithUpdateLayer = class("NewWraithUpdateLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("妖灵升级"),
        titleColor = cc.c3b(0xFB, 0xC8, 0x23),
        closeBtnImage = "c_15.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        onCloseCallback = function(self)
            if self.returnCallback then
                self.returnCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
end)

--[[
--参数
   newWraith: 需要升级的新妖灵
   returnCallback: 关闭页面时的回调函数
-- ]]
function NewWraithUpdateLayer:ctor(newWraith, returnCallback)
    self.mNewWraith = newWraith
    self.returnCallback = returnCallback
    
    -- 该新妖灵可以升级的最高等级
    self.mNewWraithMaxLv = 10
    self.mNewWraithMaxExp = 0
    if self.mNewWraith and self.mNewWraith.NewWraithModelId then
        self.mNewWraith.Lv = self.mNewWraith.Lv or 1
        local tempModel = NewWraithModel.items[self.mNewWraith.NewWraithModelId]
        local tempLvRelation = tempModel and NewWraithLvRelation.items[tempModel.quality] or nil
        if tempLvRelation then
            self.mNewWraithMaxLv = #tempLvRelation
            if tempLvRelation[self.mNewWraithMaxLv] then
                self.mNewWraithMaxExp = tempLvRelation[self.mNewWraithMaxLv].totalExp
            end
        end
    end

    -- 重新设置Title的位置
    if self.mTitleLabel then
        self.mTitleLabel:setPositionX(160)
    end

    -- 创建显示内容的背景图
    self.mDataBgSprite = cc.Sprite:create("yl_27.jpg")
    self.mDataBgSprite:setAnchorPoint(cc.p(0, 0))
    self.mDataBgSprite:setPosition(cc.p(82, 43))
    self.mBgSprite:addChild(self.mDataBgSprite)
    -- 内容显示区域的大小
    self.mDataViewSize = ui.getImageSize("yl_27.jpg")

    --- 组织该页面显示数据的内容
    self.mBattleNewWraithList = NetworkResData:getInFormationNewWraith()
    self.mBattleNewWraithList[newWraith.Id] = true

    -- 列表中可以显示的内容
    self.mNewWraithList = {}
    -- 当前选中的新妖灵列表
    self.mCurrSelectList = {}

    -- Todo
    self:refreshViewNewWraithList()

    -- 创建页面的左半部分
    self:createLayerLeft()
    -- 创建页面的右半部分
    self:createLayerRight()
end

-- 获取新妖灵列表的页数
function NewWraithUpdateLayer:totalPageCount(row, col)
    local tempCount = #self.mNewWraithList
    return tempCount > 0 and math.ceil(tempCount / row / col) or 0
end

-- 创建页面左半部分的列表(由于创建该列表可能比较耗时，所以需要延迟调用)
function NewWraithUpdateLayer:createLayerLeft()
    local pageRow, pageColumn = 4, 4 -- 4列4行

    -- 列表的大小
    local tempSize = cc.size(self.mDataViewSize.width * 0.445, self.mDataViewSize.height)
    dump(tempSize, "tempSize:")
    -- 创建列表
    self.mPageView = require("Common.PageView").new{
        pageSize = tempSize,
        pageCount = self:totalPageCount(pageRow, pageColumn),
        cellHandler = function(cell, page)
            local pageCountMax = pageRow * pageColumn
            local totalPage = self:totalPageCount(pageRow, pageColumn) -- 总页数
            local currPageCount = pageCountMax
            if page == totalPage and page > 0 then
                currPageCount = #self.mNewWraithList - pageCountMax * (page - 1)
            end
            for i = 1, currPageCount do
                local tempIndex = i + (page - 1) * pageRow * pageColumn
                local tempNewWraith = self.mNewWraithList[tempIndex]

                local tempRow = math.mod(i - 1, pageRow) --  从 0 开始计数
                local tempCol = math.ceil(i / pageRow) - 1 -- 从 0 开始计数

                local tempCardPos = cc.p(10 + tempRow * 104, tempSize.height - 57 - tempCol * 106)
                -- 创建卡牌
                local selectedSprite  -- 是否选中标识图片对象
                local tempCard = require("Common.CardNode").new({
                    isBigCard = false,
                    isTouchEnabled = true,
                    onClickCallback = function(cardNode, data)
                        -- 判断妖灵是否已达到最高等级
                        if self.mNewWraith.Lv >= self.mNewWraithMaxLv then
                            ui.showFlashView({parent = self, text = TR("该妖灵已达到最高等级")})
                            return
                        end

                        if self.mCurrSelectList[tempNewWraith.Id] then
                            self.mCurrSelectList[tempNewWraith.Id] = nil
                            selectedSprite:setVisible(false)
                        else
                            -- 判读经验是否已超出上限
                            local tempTotalExp = self.mNewWraith.TotalExp
                            for key, item in pairs(self.mCurrSelectList) do
                                tempTotalExp = tempTotalExp + item.TotalExp
                            end
                            if tempTotalExp >= self.mNewWraithMaxExp then
                                ui.showFlashView({parent = self, text = TR("已超出升级需要经验的上限")})
                                return
                            end

                            self.mCurrSelectList[tempNewWraith.Id] = tempNewWraith
                            selectedSprite:setVisible(true)
                        end

                        -- 选中用于升级的新妖灵改变后刷新金币消耗和进度条
                        self:selectedChanged()
                    end,
                })
                tempCard:setAnchorPoint(cc.p(0, 1))
                tempCard:setPosition(tempCardPos)
                cell:addChild(tempCard)
                if ConfigFunc:newWraithHaveNum(tempNewWraith.NewWraithModelId) then
                    tempCard:setNewWraith(tempNewWraith, {CardShowAttr.eBorder, CardShowAttr.eNum})
                else
                    tempCard:setNewWraith(tempNewWraith, {CardShowAttr.eBorder, CardShowAttr.eLevel})
                end

                -- 创建选中标识
                local cardSize = tempCard:getContentSize()
                selectedSprite = cc.Sprite:create("c_47.png")
                selectedSprite:setScale(0.5)
                cell:addChild(selectedSprite)
                selectedSprite:setPosition(cc.p(tempCardPos.x + cardSize.width * 0.8, tempCardPos.y - cardSize.height * 0.8))
                if self.mCurrSelectList[tempNewWraith.Id] then
                    selectedSprite:setVisible(true)
                else
                    selectedSprite:setVisible(false)
                end
            end
        end,
        changedHandler = function(curIndex) end,
    }
    self.mPageView:setPosition(8, 10)
    self.mDataBgSprite:addChild(self.mPageView)
    self.mPageView:setCustomScrollThreshold(50)
end

-- 创建页面的右半部分
function NewWraithUpdateLayer:createLayerRight()
    local newWraithModel = self.mNewWraith and NewWraithModel.items[self.mNewWraith.NewWraithModelId]
    if not newWraithModel then
        return
    end

    -- 页面右半部分的大小
    local rightSize = cc.size(self.mDataViewSize.width * 0.52, self.mDataViewSize.height)

    local tempLayer = cc.Layer:create()
    tempLayer:setPosition(cc.p(self.mDataViewSize.width - rightSize.width, 0))
    self.mDataBgSprite:addChild(tempLayer)

    -- 创建需要升级的新妖灵
    self.mNewWraithCard = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
        onClickCallback = function(cardNode, data)
            -- Todo
        end,
    })
    self.mNewWraithCard:setAnchorPoint(cc.p(0, 0.5))
    self.mNewWraithCard:setPosition(cc.p(0, rightSize.height - 100))
    tempLayer:addChild(self.mNewWraithCard)
    self.mNewWraithCard:setNewWraith(self.mNewWraith, {CardShowAttr.eBorder})

    -- 创建新妖灵的名称
    local nameLabel = ui.newLabel({
        text = newWraithModel.name,
        size = 24,
        color = GetColorByQuality(newWraithModel.quality, 1),
        font = _FONT_TITLE,
        needOutLine = true,
        outlineSize = 2,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    nameLabel:setPosition(cc.p(120, rightSize.height - 100))
    tempLayer:addChild(nameLabel)

    -- 升级进度提示
    local tempLabel = ui.newLabel({
        text = TR("升级进度"),
        size = 22,
        color = cc.c3b(0xD7, 0xF6, 0xFF),
        font = _FONT_DEFAULT,
        needShadow = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(0, rightSize.height * 0.62))
    tempLayer:addChild(tempLabel)
    -- 显示新妖灵等级
    self.mNewWraithLvLabel = ui.newLabel({
        text = string.format("%d", self.mNewWraith.Lv),
        size = 24,
        color = GetColorByQuality(newWraithModel.quality, 1),
        font = _FONT_TITLE,
        needOutLine = true,
        outlineSize = 2,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    self.mNewWraithLvLabel:setPosition(cc.p(100, rightSize.height * 0.68))
    self.mNewWraithLvLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLayer:addChild(self.mNewWraithLvLabel)
    -- 升级进度条
    self.mExpProgressBar = require("Common.ProgressBar").new({
        bgImage = "yl_39.png",
        barImage = "yl_40.png",
        currValue = 0,
        maxValue= 100,
        barType = ProgressBarType.eHorizontal,
        needLabel = true
    })
    self.mExpProgressBar:setPosition(cc.p(100, rightSize.height * 0.62))
    self.mExpProgressBar:setAnchorPoint(cc.p(0, 0.5))
    tempLayer:addChild(self.mExpProgressBar)

    -- 新妖灵当前等级的属性的背景
    self.mCurrLvBgSprite = cc.Sprite:create("yl_28.png")
    self.mCurrLvBgSprite:setPosition(cc.p(0, rightSize.height * 0.4))
    self.mCurrLvBgSprite:setAnchorPoint(cc.p(0, 0.5))
    tempLayer:addChild(self.mCurrLvBgSprite)
    -- 创建两级属性显示中间的箭头
    local tempSprite = cc.Sprite:create("c_29.png")
    tempSprite:setPosition(cc.p(rightSize.width / 2 - 23, rightSize.height * 0.4))
    tempLayer:addChild(tempSprite)
    tempSprite = cc.Sprite:create("c_29.png")
    tempSprite:setPosition(cc.p(rightSize.width / 2 - 3, rightSize.height * 0.4))
    tempLayer:addChild(tempSprite)

    -- 新妖灵升级到下一级后的属性的背景
    self.mNextLvBgSprite = cc.Sprite:create("yl_28.png")
    self.mNextLvBgSprite:setPosition(cc.p(rightSize.width * 0.55, rightSize.height * 0.4))
    self.mNextLvBgSprite:setAnchorPoint(cc.p(0, 0.5))
    tempLayer:addChild(self.mNextLvBgSprite)
    -- 刷新新妖灵的属性
    self:refreshNewWraithAttr()

    -- 升级需要额外消耗的金币显示
    tempSprite, self.mUseGoldLabel = ui.createLabelWithBg({
        bgFilename = "db_1112.png",
        labelStr = "0",
        fontSize = 24,
        color = ColorList.ccGold,
        fontName = _FONT_PANGWA,
        alignType = ui.TEXT_ALIGN_LEFT,
        offsetRate = 1,
        needOutLine = false,
    })
    tempSprite:setPosition(cc.p(rightSize.width * 0.6, rightSize.height * 0.2))
    tempLayer:addChild(tempSprite)

    -- 一键选择按钮
    self.mOneKeySelectBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("一键选择"),
        fontSize = 24,
        fontName = _FONT_BUTTON,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(rightSize.width * 0.5 - 123, rightSize.height * 0.08),
        clickAction = function()
            -- 判断妖灵是否已达到最高等级
            if self.mNewWraith.Lv >= self.mNewWraithMaxLv then
                ui.showFlashView({parent = self, text = TR("该妖灵已达到最高等级")})
                return
            end

            self:createOnekeyNode()
        end,
    })
    tempLayer:addChild(self.mOneKeySelectBtn)

    -- 升级按钮
    local tempBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("升级"),
        fontSize = 24,
        fontName = _FONT_BUTTON,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(rightSize.width * 0.5 + 98, rightSize.height * 0.08),
        clickAction = function()
            -- 判断妖灵是否已达到最高等级
            if self.mNewWraith.Lv >= self.mNewWraithMaxLv then
                ui.showFlashView({parent = self, text = TR("该妖灵已达到最高等级")})
                return
            end
            -- 判断是否有高品质的妖灵用于原料
            local haveHighQuality = false
            for _, item in pairs(self.mCurrSelectList) do
                local tempModel = NewWraithModel.items[item.NewWraithModelId]
                if tempModel and getColorLvByQuality(tempModel.quality) > 4 then -- 紫色以上的需要提示
                    haveHighQuality = true
                    break
                end
            end
            if haveHighQuality then
                local tempMsgBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("提示"),
                    closeBtnImage = "",
                    content = TR("升级材料中包含高品质的妖灵，确认要升级吗"),
                    leftBtnTitle = TR("取消"),
                    rightBtnTitle = TR("确定"),
                    rightBtnCallback = function(target)
                        target:removeFromParent()
                        self:lvUpRequest()
                    end,
                })
                self:addChild(tempMsgBox)
                return
            end

            self:lvUpRequest()
        end,
    })
    tempLayer:addChild(tempBtn)

    -- 选中用于升级的新妖灵改变后刷新金币消耗和进度条
    self:selectedChanged()
end

-- 创建一键选择弹出按钮
function NewWraithUpdateLayer:createOnekeyNode()
    local tempLayer = cc.Layer:create()
    self:addChild(tempLayer, 255)

    -- 为 tempLayer 添加触摸事件
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function(touch, event) return true end, cc.Handler.EVENT_TOUCH_BEGAN)
    tempListener:registerScriptHandler(function(touch, event) self:removeChild(tempLayer) end, cc.Handler.EVENT_TOUCH_ENDED)
    local eventDispatcher = tempLayer:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, tempLayer)

    local currModel = self.mNewWraith and NewWraithModel.items[self.mNewWraith.NewWraithModelId]
    local currColorLv = currModel and getColorLvByQuality(currModel.quality) or 1

    -- 创建一键选择筛选条件按钮
    local btnInfos= {}
    table.insert(btnInfos, 1, {
        normalImage = "yl_31.png",
        text = TR("绿色及以下"),
        fontSize = 24,
        fontName = _FONT_BUTTON,
        textColor = cc.c3b(0x64, 0xCF, 0x24),
        needOutLine = true,
        outlineSize = 2,
        clickAction = function()
            self:removeChild(tempLayer)
            self:onekeySelect(2)
        end
    })
    table.insert(btnInfos, 1, {
        normalImage = "yl_32.png",
        text = TR("蓝色及以下"),
        fontSize = 24,
        fontName = _FONT_BUTTON,
        textColor = cc.c3b(0x59, 0x6E, 0xEC),
        needOutLine = true,
        outlineSize = 2,
        clickAction = function()
            self:removeChild(tempLayer)
            self:onekeySelect(3)
        end
    })
    table.insert(btnInfos, 1, {
        normalImage = "yl_30.png",
        text = TR("紫色及以下"),
        fontSize = 24,
        fontName = _FONT_BUTTON,
        textColor = cc.c3b(0xBB, 0x37, 0xF0),
        needOutLine = true,
        outlineSize = 2,
        clickAction = function()
            self:removeChild(tempLayer)
            self:onekeySelect(4)
        end
    })

    local startPos = self.mOneKeySelectBtn:getParent():convertToWorldSpace(cc.p(self.mOneKeySelectBtn:getPosition()))
    for index, item in ipairs(btnInfos) do
        item.scale = Adapter.MinScale
        local tempBtn = ui.newButton(item)
        tempLayer:addChild(tempBtn)
        tempBtn:setPosition(cc.p(startPos.x, startPos.y + index * 50 * Adapter.MinScale))
    end
end

-- 刷新左边列表中的显示数据
function NewWraithUpdateLayer:refreshViewNewWraithList()
    self.mNewWraithList = {}
    self.mCurrSelectList = {}
    local tempList = NetworkResData:getNewWraithList()
    for _, item in pairs(tempList) do
        if not self.mBattleNewWraithList[item.Id] then
            table.insert(self.mNewWraithList, clone(item))
        end
    end
    -- 排序显示列表
    table.sort(self.mNewWraithList, function(item1, item2)  -- 目前只按品质排序，可能根据策划需要修改该函数
        local quality1 = NewWraithModel.items[item1.NewWraithModelId].quality
        local quality2 = NewWraithModel.items[item2.NewWraithModelId].quality

        return quality1 < quality2
    end)

end

-- 刷新新妖灵当前等级和下一等级属性显示
--[[
-- 参数
    nextLv：下一等级，如果为nil，则默认为: 当前等级 ＋ 1
 ]]
function NewWraithUpdateLayer:refreshNewWraithAttr(nextLv)
    -- 属性背景的大小
    local tempSize = ui.getImageSize("yl_28.png")

    local function createOneLv(lv, parent)
        parent:removeAllChildren()

        local tempList = {}
        table.insert(tempList, string.format("{D7F6FF}%s: {06FF00}+%d",  TR("等级"), lv))
        local attrInfoList = ConfigFunc:getNewWraithAttrInfo(self.mNewWraith.NewWraithModelId, lv)
        for _, item in pairs(attrInfoList) do
            table.insert(tempList, string.format("{D7F6FF}%s: {06FF00}%s", item.name, item.value))
        end
        local tempCount =  #tempList
        local tempPosStartY = tempCount > 2 and (tempSize.height - 30) or (tempSize.height - 38)
        local tempSpace = tempCount > 2 and 30 or 46
        for index = 1, tempCount do
            local tempLabel = ui.newLabel({
                text = tempList[index],
                size = 22,
                color = ColorList.ccWhite,
                font = _FONT_DEFAULT,
                needShadow = true,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_CENTER,
            })
            parent:addChild(tempLabel)
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            tempLabel:setPosition(cc.p(tempSize.width * 0.15, tempPosStartY - (index - 1) * tempSpace))
        end
    end

    -- 当前等级的属性
    createOneLv(self.mNewWraith.Lv, self.mCurrLvBgSprite)
    -- 下一等级的属性
    local tempLv = math.max(self.mNewWraith.Lv, math.min(nextLv or (self.mNewWraith.Lv + 1), self.mNewWraithMaxLv))
    createOneLv(tempLv, self.mNextLvBgSprite)
end

-- 选中用于升级的妖灵发生改变（属性金币消耗、升级进度）
function NewWraithUpdateLayer:selectedChanged()
    -- 计算选中条目可以增加的经验
    local addExp, addBaseExp = 0, 0
    for _, item in pairs(self.mCurrSelectList) do
        addExp = addExp + item.TotalExp
        --
        local tempModel = NewWraithModel.items[item.NewWraithModelId]
        if tempModel then
            addBaseExp = addBaseExp + tempModel.baseExp
        end
    end

    -- 计算金币消耗
    local useGold = math.ceil(NewWraithConfig.items[1].LVUpUseGoldR * addBaseExp / 10000)
    self.mUseGoldLabel:setString(tostring(useGold))

    -- 设置进度条
    self.mExpProgressBar.mProgressTimer:stopAllActions()
    self.mExpProgressBar.mProgressTimer:setOpacity(255)
    self.mNewWraithLvLabel:stopAllActions()
    self.mNewWraithLvLabel:setOpacity(255)
    if self.mNewWraith.Lv < self.mNewWraithMaxLv then
        self.mNewWraithLvLabel:setString(string.format("%d", self.mNewWraith.Lv))
    else
        self.mNewWraithLvLabel:setString(string.format(TR("%d(已满级)"), self.mNewWraith.Lv))
    end

    local tempModel = NewWraithModel.items[self.mNewWraith.NewWraithModelId]
    local tempLvRelation = NewWraithLvRelation.items[tempModel.quality]
    if tempLvRelation then
        -- 计算可以达到的等级
        local tempNextLv = self.mNewWraith.Lv
        for _, item in pairs(tempLvRelation) do
            if item.totalExp <= (self.mNewWraith.TotalExp + addExp) then
                tempNextLv = math.max(item.LV, tempNextLv)
            end
        end
        -- 如果可以升级了，则需要显示动画效果
        if tempNextLv > self.mNewWraith.Lv then
            self.mNewWraithLvLabel:runAction(cc.RepeatForever:create(cc.Sequence:create({
                cc.CallFunc:create(function()
                    if tempNextLv < self.mNewWraithMaxLv then
                        self.mNewWraithLvLabel:setString(string.format("%d", tempNextLv))
                    else
                        self.mNewWraithLvLabel:setString(string.format(TR("%d (可满级)"), tempNextLv))
                    end

                end),
                cc.FadeTo:create(0.5, 255),
                cc.DelayTime:create(0.5),
                cc.CallFunc:create(function()
                    self.mNewWraithLvLabel:setString(string.format("%d", self.mNewWraith.Lv))
                end),
                cc.FadeTo:create(0.5, 80),
                cc.DelayTime:create(0.5),
            })))
            self.mExpProgressBar.mProgressTimer:runAction(cc.RepeatForever:create(cc.Sequence:create({
                cc.FadeTo:create(0.5, 80), cc.FadeTo:create(0.5, 255)
            })))
            -- 刷新升级到下一等级的属性
            self:refreshNewWraithAttr(tempNextLv)
        else
            -- 刷新升级到下一等级的属性
            self:refreshNewWraithAttr()
        end

        -- 设置进度
        if tempNextLv < self.mNewWraithMaxLv then
            local tempExp = tempLvRelation[tempNextLv] and tempLvRelation[tempNextLv].totalExp or 0
            local nextExp = tempLvRelation[tempNextLv + 1] and tempLvRelation[tempNextLv + 1].totalExp or 0
            local tempValue = self.mNewWraith.TotalExp + addExp - tempExp
            print("nextExp, tempExp, tempValue, self.mNewWraith.TotalExp, addExp: ", nextExp, tempExp, tempValue, self.mNewWraith.TotalExp, addExp)
            self.mExpProgressBar:setMaxValue(nextExp - tempExp)
            self.mExpProgressBar:doProgress(tempValue, 0.6)
        else  -- 满级了
            local tempExp = tempLvRelation[self.mNewWraithMaxLv - 1] and tempLvRelation[self.mNewWraithMaxLv - 1].totalExp or 0
            local nextExp = tempLvRelation[self.mNewWraithMaxLv] and tempLvRelation[self.mNewWraithMaxLv].totalExp or 0
            self.mExpProgressBar:setMaxValue(nextExp - tempExp)
            self.mExpProgressBar:doProgress(nextExp - tempExp, 0.6)
        end
    end
end

-- 一键选择
function NewWraithUpdateLayer:onekeySelect(maxColorLv)
    local haveChange = false

    --
    local tempTotalExp = self.mNewWraith.TotalExp

    local currModel = self.mNewWraith and NewWraithModel.items[self.mNewWraith.NewWraithModelId]
    local currColorLv = currModel and getColorLvByQuality(currModel.quality) or 1
    -- 从原来已选择列表去掉不符合一键选择条件的条目
    for key, item in pairs(self.mCurrSelectList) do
        local tempModel = NewWraithModel.items[item.NewWraithModelId]
        local tempColorLv = getColorLvByQuality(tempModel.quality)
        if tempColorLv > maxColorLv or tempColorLv > currColorLv then  -- 只好有一个不符合要求则清空列表
            haveChange = true
            tempTotalExp = self.mNewWraith.TotalExp
            self.mCurrSelectList = {}
            break
        else
            tempTotalExp = tempTotalExp + item.TotalExp
        end
    end

    -- 从新妖灵列表中选择符合条件的条目
    for _, item in pairs(self.mNewWraithList) do
        if tempTotalExp >= self.mNewWraithMaxExp then -- 经验已超出
            break
        end

        local tempModel = NewWraithModel.items[item.NewWraithModelId]
        local tempColorLv = getColorLvByQuality(tempModel.quality)
        -- 选择 <= 需要升级妖灵品质相 并且 <= maxColorLv 的妖灵
        if tempColorLv <= maxColorLv then  -- 去掉 小于等于当前妖灵品质的判断 tempColorLv <= currColorLv and
            if not self.mCurrSelectList[item.Id] then
                haveChange = true
                self.mCurrSelectList[item.Id] = item
                tempTotalExp = tempTotalExp + item.TotalExp
            end
        end
    end

    if haveChange then -- 如果选择妖灵有变化，则需要刷新左边列表、金币消耗、新妖灵升级经验进度
        -- 重新加载左边妖灵列表
        local currPageIndex = self.mPageView:getCurPageIndex()
        self.mPageView:reloadData()
        self.mPageView:scrollToPage(currPageIndex)

        -- 刷新金币消耗、新妖灵升级经验进度
        self:selectedChanged()
    end
end

-- 播放升级成功后的特效
--[[
-- 参数
    beforeNewWraith：升级前的新妖灵数据
    afterNewWraith： 升级后的新妖灵数据
 ]]
function NewWraithUpdateLayer:playLvUpEffect(beforeNewWraith, afterNewWraith)
    playEffect("sound_zb_jinjie.mp3")
    local tempPos = cc.p(self.mNewWraithCard:getPosition())
    tempPos.x = tempPos.x + self.mNewWraithCard:getContentSize().width / 2
    ui.newEffect({
        parent = self.mNewWraithCard:getParent(),
        effectName = "effect_ui_baowuqianghua",
        animation = "bao",
        position = tempPos,
        endRelease = true,
        endListener = function()
            -- 刷新左边列表中的显示数据
            self:refreshViewNewWraithList()
            -- 刷新新妖灵当前等级和下一等级属性显示
            self:refreshNewWraithAttr()
            -- 重新加载左边妖灵列表
            self.mPageView:reloadData(self:totalPageCount(4, 4))
            -- 刷新金币消耗、新妖灵升级经验进度
            self:selectedChanged()
        end,
    })
end

-- 新妖灵升级数据请求
function NewWraithUpdateLayer:lvUpRequest()
    LoadingWait:begin(self)
    -- 需要消耗的新妖灵Id列表
    local useIdList = {}
    for _, item in pairs(self.mCurrSelectList or {}) do
        table.insert(useIdList, item.Id)
    end
    local oldData = self.mNewWraith
    HttpRequest("NewWraith", "LvUp", {self.mNewWraith.Id, useIdList},
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                -- 从缓存数据中删除已消耗的
                NetworkResData:deleteNewWraithItems(self.mCurrSelectList)
                self.mCurrSelectList = {}
                -- 把修改后数据更新到缓存数据中去
                self.mNewWraith = retVal.Value
                NetworkResData:modifyNewWraithItem(self.mNewWraith)

                -- 播放升级成功的特效
                self:playLvUpEffect()
            end
        end)
end

return NewWraithUpdateLayer