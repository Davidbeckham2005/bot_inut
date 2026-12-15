--[[
    文件名：GodIndiaBigLvUpLayer.lua
    描述： 铭刻升级界面
    创建人：yejiyun
    创建时间：2017.09.18
-- ]]

local Ctrl = require("Common.Ctrl")

local GodIndiaBigLvUpLayer = class("GodIndiaBigLvUpLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = TR("铭刻升级"),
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

function GodIndiaBigLvUpLayer:ctor(params)
    self:loadParams(params)
    self:initData()
    self:createUI()
    self:refreshLayer()
end

function GodIndiaBigLvUpLayer:loadParams(params)
    self.mGodIndiaBigInfo = params and params.godIndiaBigInfo
    self.mSlotId = params and params.slotId
end

--初始数据
function GodIndiaBigLvUpLayer:initData()
    --每页条目数
    self.mPerPageItemNum = 12
    --每页一行条目数
    self.mPerPageRowItemNum = 4
    --页大小
    self.mPageSize = cc.size(440, 400)
    --最大等级
    self.mMaxLv = GodindiaBigLvRelation.items_count
    --是否是最大等级
    self.mIsMaxLv = GodIndiaHelper.getGodIndiaBigIsMaxLv(self.mGodIndiaBigInfo)
    --当前最大等级
    self.mCurMaxLv = GodIndiaHelper.getGodIndiaBigCurMaxLv(self.mSlotId)
    --是否已是当前最大等级
    self.mIsCurMaxLv = self.mGodIndiaBigInfo.Lv >= self.mCurMaxLv
    --已选择神纹列表
    self.mSelectedGodIndiaSmallList = {}
    --已选择的经验
    self.mSelectedExp = 0
    self:initGodIndiaSmallList()
end

--初始神纹数据
function GodIndiaBigLvUpLayer:initGodIndiaSmallList()
    self.mGodIndiaSmallList = GodIndiaHelper.getGodIndiaSmallUnEquippedList()
    --根据品质排序可选择的数据
    table.sort(self.mGodIndiaSmallList, function(dataItemA, dataItemB)
        local cfgA = GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[dataItemA.ModelId]
        local cfgB = GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[dataItemB.ModelId]
        local itemAQuality = (cfgA and cfgA.quality) or 0
        local itemBQuality = (cfgB and cfgB.quality) or 0
        return itemAQuality > itemBQuality
    end)
end

--初始界面
function GodIndiaBigLvUpLayer:createUI()
    --花图
    local flowerSprite = cc.Sprite:create("c_72.png")
    flowerSprite:setPosition(self.mBgSize.width / 2, 580)
    self.mBgSprite:addChild(flowerSprite)

    --底图
    local bottomSprite = cc.Sprite:create("yl_33.png")
    self.mBgSprite:addChild(bottomSprite)
    bottomSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 40)

    --铭刻信息界面父节点
    self.mGodIndiaBigInfoViewParentNode = cc.Node:create()
    self.mBgSprite:addChild(self.mGodIndiaBigInfoViewParentNode)

    --升级按钮
    local lvUpBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("升级"),
        position = cc.p(700, 100),
        clickAction = function()
            if self.mIsMaxLv then 
                ui.showFlashView{text = TR("铭刻已满级")}
                return
            end
            if self.mIsCurMaxLv then 
                ui.showFlashView{text = TR("铭刻已达当前最大等级")}
                return
            end
            if table.nums(self.mSelectedGodIndiaSmallList) < 1 then
                ui.showFlashView{text = TR("请选择用于升级的神纹")}
            else
                self:requestLvUp()
            end
        end
    })
    self.mBgSprite:addChild(lvUpBtn)

    -- Thần Văn Tối Đa
    local lvUpMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("Tối Đa"),
        position = cc.p(860, 100),
        clickAction = function()
            if self.mIsMaxLv then
                ui.showFlashView{text = TR("铭刻已满级")}
                return
            end
            if self.mIsCurMaxLv then
                ui.showFlashView{text = TR("铭刻已达当前最大等级")}
                return
            end
            self:requestLvUpMax()
        end
    })
    self.mBgSprite:addChild(lvUpMaxBtn)

    --暂无可选择神纹提示图
    self.mEmptyHintSprite =  ui.createLabelWithBg{
        bgFilename = "c_136.png",
        labelStr = TR("暂无可选择的神纹"),
        fontSize = 32,
        fontName = _FONT_DEFAULT,
        needOutLine = true,
        offsetY = -30,
        offset = 300,
    }
    self.mEmptyHintSprite:setScale(0.7)
    self.mEmptyHintSprite:setPosition(340, self.mBgSize.height / 2)
    self.mBgSprite:addChild(self.mEmptyHintSprite)
end

function GodIndiaBigLvUpLayer:onLvUpSuccess(oldAtrrs, result, consumedSmallIds)
    self.mGodIndiaBigInfo.Lv = result.Value.GodindiaBig.Lv
    self.mGodIndiaBigInfo.TalIDStr = result.Value.GodindiaBig.TalIDStr
    self.mGodIndiaBigInfo.Exp = result.Value.GodindiaBig.Exp

    local deleteGodindiaSmallList = {}
    for _, godIndiaSmallId in ipairs(consumedSmallIds or {}) do
        table.insert(deleteGodindiaSmallList, {Id = godIndiaSmallId})
    end
    if #deleteGodindiaSmallList > 0 then
        NetworkResData:deleteGodindiaSmall(deleteGodindiaSmallList)
    end

    NetworkResData:modifyGodindiaBigOfSlotItem(self.mSlotId, self.mGodIndiaBigInfo)
    NetworkResData:modifyGodindiaBig(self.mGodIndiaBigInfo)

    self:restInitData()
    self:refreshLayer()

    local attrChangeHintList = getAttrChangeHintList(oldAtrrs, getAttrOfSlotItem(self.mSlotId))
    showAttrChangeEffect(attrChangeHintList)
end

--请求升级铭刻
function GodIndiaBigLvUpLayer:requestLvUp()
    local oldAtrrs = getAttrOfSlotItem(self.mSlotId)

    local selectedGodIndiaSmallIds = {}
    for i, godIndiaSmallItem in pairs(self.mSelectedGodIndiaSmallList) do
        table.insert(selectedGodIndiaSmallIds, godIndiaSmallItem.Id)
    end
    LoadingWait:begin(self)
    HttpRequest("GodindiaBig", "LvUp", {self.mGodIndiaBigInfo.Id, selectedGodIndiaSmallIds}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:onLvUpSuccess(oldAtrrs, result, selectedGodIndiaSmallIds)
        end
    end) 
end

-- Thần Văn Tối Đa
function GodIndiaBigLvUpLayer:requestLvUpMax()
    local oldAtrrs = getAttrOfSlotItem(self.mSlotId)
    LoadingWait:begin(self)
    HttpRequest("GodindiaBig", "LvUpMax", {self.mGodIndiaBigInfo.Id, self.mCurMaxLv}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:onLvUpSuccess(oldAtrrs, result, result.Value and result.Value.ConsumedSmallIds or {})
        end
    end)
end

--初始数据
function GodIndiaBigLvUpLayer:restInitData()
    --是否是最大等级
    self.mIsMaxLv = GodIndiaHelper.getGodIndiaBigIsMaxLv(self.mGodIndiaBigInfo)
    --是否已是当前最大等级
    self.mIsCurMaxLv = self.mGodIndiaBigInfo.Lv >= self.mCurMaxLv
    --已选择神纹列表
    self.mSelectedGodIndiaSmallList = {}
    --已选择的经验
    self.mSelectedExp = 0
    self:initGodIndiaSmallList()
end

--刷新图层
function GodIndiaBigLvUpLayer:refreshLayer()
    if self.mGodIndiaSmallPageView then 
        self.mGodIndiaSmallPageView:removeFromParent()
        self.mGodIndiaSmallPageView = nil
    end 
    if #self.mGodIndiaSmallList < 1 then 
        self.mEmptyHintSprite:setVisible(true)
    else
        self.mEmptyHintSprite:setVisible(false)
        self:createGodIndiaSmallPageView()
    end
    self:refreshGodIndiaBigInfoView()
end

--创建神纹页界面
function GodIndiaBigLvUpLayer:createGodIndiaSmallPageView()
    self.mGodIndiaSmallPageView = require("Common.PageView").new({
        dataset = Ctrl.slice(self.mGodIndiaSmallList, self.mPerPageItemNum),
        pageSize = self.mPageSize,
        cellHandler = handler(self, self.createGodIndiaSmallPageViewItem),
    })
    self.mGodIndiaSmallPageView:align(display.LEFT_TOP, 110, self.mBgSize.height - 140)
    self.mBgSprite:addChild(self.mGodIndiaSmallPageView)
end

--创建神纹页条目
function GodIndiaBigLvUpLayer:createGodIndiaSmallPageViewItem(parent, index, pageInfo)
    local itemSize = cc.size(self.mPageSize.width / self.mPerPageRowItemNum, self.mPageSize.height / self.mPerPageItemNum * self.mPerPageRowItemNum)
    local items = {}
    for i, pageItemInfo in ipairs(pageInfo) do
        local item = self:createGodIndiaSmallPageItem(pageItemInfo, itemSize)
        table.insert(items, item)
    end
    local tableLayout = Ctrl.tableLayout({
        nodes = items, 
        col = self.mPerPageRowItemNum, 
        row = 0, 
        spacing = 0, 
        padding = {top = 0, right = 0, bottom = 0, left = 0},
    })
    tableLayout:align(display.CENTER_TOP, self.mPageSize.width / 2, self.mPageSize.height)
    parent:addChild(tableLayout)
end

--创建神纹页内条目
function GodIndiaBigLvUpLayer:createGodIndiaSmallPageItem(pageItemInfo, itemSize)
    local itemNode = cc.Node:create()
    itemNode:setContentSize(itemSize)

    local isSelected = false
    local selectedSprite = ui.newSprite("c_34.png")
    selectedSprite:setVisible(isSelected)
    selectedSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
    itemNode:addChild(selectedSprite)

    local cardNode 
    cardNode = createCardNode({
        resourceTypeSub = ResourcetypeSub.eGodIndiaSmall,
        modelId = pageItemInfo.ModelId, 
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = true,
        callFunc = function ()
            isSelected = not isSelected
            selectedSprite:setVisible(isSelected)
            local smCfg = GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[pageItemInfo.ModelId]
            local smExp = (smCfg and smCfg.exp) or 0
            if isSelected then 
                self.mSelectedGodIndiaSmallList[pageItemInfo.Id] = pageItemInfo 
                self.mSelectedExp = self.mSelectedExp + smExp
            else
                self.mSelectedGodIndiaSmallList[pageItemInfo.Id] = nil
                self.mSelectedExp = self.mSelectedExp - smExp
            end
            self.mGodIndiaBigInfoViewParentNode.refresh()
        end
    })
    cardNode:setSwallowTouches(false)
    cardNode:setPosition(itemSize.width / 2, itemSize.height / 2)
    itemNode:addChild(cardNode)

    return itemNode
end

--刷新铭刻信息界面
function GodIndiaBigLvUpLayer:refreshGodIndiaBigInfoView()
    local parentNode = self.mGodIndiaBigInfoViewParentNode
    parentNode:removeAllChildren()

    local relativePosX = 760
    --铭刻名称标签
    local bigCfg = self.mGodIndiaBigInfo and GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[self.mGodIndiaBigInfo.ModelId]
    local nameLabel = ui.newLabel({
        text = (bigCfg and bigCfg.name) or TR("古代铭刻"),
        needOutLine = true,
        color = GetColorByQuality((bigCfg and bigCfg.quality) or 15, 1),
        align = ui.TEXT_ALIGN_CENTER,
    })
    nameLabel:setPosition(relativePosX, 460)
    parentNode:addChild(nameLabel)

    --铭刻卡牌
    local cardNode = createCardNode({
        resourceTypeSub = ResourcetypeSub.eGodIndiaBig,
        instanceData = self.mGodIndiaBigInfo , 
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel}, 
        isTouch = false,
    })
    cardNode:setPosition(relativePosX, 390)
    parentNode:addChild(cardNode)

    --等级标签
    local lvLabelPosX, lvLabelPosY = nameLabel:getPosition()
    lvLabelPosX = lvLabelPosX + nameLabel:getContentSize().width / 2 + 20

    local lvLabel = ui.newLabel({
        text = string.format(TR("等级: %s%d/%d"), ColorList.gold, self.mGodIndiaBigInfo.Lv, GodIndiaHelper.getGodIndiaBigCurMaxLv(self.mSlotId)),
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5),
    })
    lvLabel:setPosition(lvLabelPosX, lvLabelPosY)
    parentNode:addChild(lvLabel)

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
    expProgressBar:setPosition(relativePosX, 320)
    parentNode:addChild(expProgressBar)

    --可升至多少级标签
    local riseToLvLabel = ui.newLabel({
        text = "",
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5),
    })
    riseToLvLabel:setPosition(860, 320)
    parentNode:addChild(riseToLvLabel)

    --当前等级属性
    local curLvAttr = GodIndiaHelper.getGodIndiaBigAttr(self.mGodIndiaBigInfo)
    local attrItemBeginPosY = 255
    local attrItemLabelSpaceY = 30
    local attrItemLabelPosX = 730
    for i , attrItem in ipairs(curLvAttr) do
        local atrrItemLabel = ui.newLabel({
            text = string.format("%s:%d", FightattrName[attrItem.fightattr], attrItem.value),
            needOutLine = true,
            anchorPoint = cc.p(1, 0.5),
            align = ui.TEXT_ALIGN_RIGHT,
        })
        atrrItemLabel:setPosition(attrItemLabelPosX, attrItemBeginPosY - (i - 1) * attrItemLabelSpaceY)
        parentNode:addChild(atrrItemLabel)
    end

    --箭头
    local arrowPos = cc.p(785, 220)
    local arrowSprite = ui.newSprite("c_29.png")
    arrowSprite:setPosition(arrowPos)
    parentNode:addChild(arrowSprite)

    attrItemLabelPosX = 840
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
            parentNode:addChild(atrrItemLabel)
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
        parentNode:addChild(fullLvTipLabel)
    end

    --刷新函数
    parentNode.refresh = function ()
        local totalExp = self.mSelectedExp + self.mGodIndiaBigInfo.Exp
        local riseToLv = GodIndiaHelper.getGodIndiaBigLvByExp(self.mGodIndiaBigInfo.ModelId, totalExp)
        local tempGodIndiaBigInfo = clone(self.mGodIndiaBigInfo)
        tempGodIndiaBigInfo.Lv = riseToLv
        tempGodIndiaBigInfo.Exp = totalExp
        local curValue, maxValue = GodIndiaHelper.getGodIndiaBigExpProgressBarCurAndMaxValue(tempGodIndiaBigInfo)
        expProgressBar:setCurrValue(curValue)
        expProgressBar:setMaxValue(maxValue)
        if self.mSelectedExp <= 0 or riseToLv == self.mGodIndiaBigInfo.Lv or self.mIsCurMaxLv then 
            riseToLvLabel:setString("")
            riseToLvLabel:setVisible(false)
        else
            local lv = math.min(riseToLv, self.mCurMaxLv)
            riseToLvLabel:setString(string.format(TR("可升至%s%d%s级"), ColorList.green, lv, ColorList.white))
            riseToLvLabel:setVisible(true)
        end
    end
end

return GodIndiaBigLvUpLayer 