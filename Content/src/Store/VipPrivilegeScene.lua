--[[
    文件名：VipPrivilegeScene
	描述：vip特权预览
	创建人：liaoyuangang
	创建时间：2015.07.24
-- ]]

local VipPrivilegeScene = class("VipPrivilegeScene", function()
    return ui.newScene("VipPrivilegeScene")
end)

--[[
params:
{
    closeCallback : 关闭响应
}
--]]
function VipPrivilegeScene:ctor(params)
    params = params or {}
    params.closeCallback = params.closeCallback or function()
            cc.Director:getInstance():popScene()
        end

    --- 父背景图
    local tempLayer = require("Common.CommonBgLayer").new({
        bgSprite      = "sc_52.jpg",
        closeBtnImage = "c_15.png",
        returnAction  = params.closeCallback
    })
    self:addChild(tempLayer)
    self.mBgSprite = tempLayer:getBackgroundSprite()
    self.mBgSize = tempLayer.mBgSize

    -- 创建遮罩
    --local tempLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 50))
    --tempLayer:setContentSize(self.mBgSize)
    --self.mBgSprite:addChild(tempLayer)

    -- 创建左箭头
    local leftSprite = cc.Sprite:create("c_59.png")
    leftSprite:setPosition(cc.p(30, self.mBgSize.height * 0.48))
    self.mBgSprite:addChild(leftSprite, 2)

    -- 创建右箭头
    local rightSprite = cc.Sprite:create("c_29.png")
    rightSprite:setPosition(cc.p(self.mBgSize.width - 30, self.mBgSize.height * 0.48))
    self.mBgSprite:addChild(rightSprite, 2)

    self:createVipInfoList()
end

function VipPrivilegeScene:onEnterTransitionFinish()

    -- Todo
end

-- 创建显示内容的列表
function VipPrivilegeScene:createVipInfoList()
    self.mListViewSize = cc.size(1060, 640)
    local playerInfo = NetworkResData:getPlayerInfo()
    self.mVipInfoView = require("Common.SliderTableView").new({
        width = self.mListViewSize.width,
        height = self.mListViewSize.height,
        isVertical = false,
        selectIndex = math.min(playerInfo and playerInfo.Vip + 1 or 1, VipLvIntroRelation.items_count - 1),
        selItemOnMiddle = true,
        itemCountOfSlider = function(sliderView)
            require("Config.VipLvIntroRelation")
            return VipLvIntroRelation.items_count
        end,
        itemSizeOfSlider = function(sliderView)
            return self.mListViewSize.width, self.mListViewSize.height
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            -- 创建Vip特权描述(页面的左边部分)
            self:createVipPrivilegeIntro(itemNode, index)
            -- 创建Vip福利信息(页面右上部分)
            self:createVipWelfareInfo(itemNode, index)
            -- 创建Vip福利信息(页面右下部分)
            self:createVipDayReward(itemNode, index)
        end,
        selectItemChanged = function(sliderView, selectIndex)
            -- Todo
        end
    })
    self.mVipInfoView:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5))
    self.mBgSprite:addChild(self.mVipInfoView)

    -- 创建Vip进度信息(页面的左上部分)
    self:createVipProgressInfo(self.mVipInfoView, index)

    self.mVipInfoView:reloadData()
end

-- 创建Vip进度信息(页面的左上部分)
--[[
-- 参数
    itemNode: 该函数中创建控件的父控件
    index: 当前需要显示VIP信息的等级
 ]]
function VipPrivilegeScene:createVipProgressInfo(itemNode, itemIndex)
    local playerInfo = NetworkResData:getPlayerInfo()

    -- VIP进度信息的背景
    local titleImage = playerInfo.Vip >= SUPER_VIP_LEVEL and "sc_61.png" or "sc_33.png"
    local offsetX = playerInfo.Vip >= SUPER_VIP_LEVEL and 25 or 0
    local tempSize = ui.getImageSize(titleImage)
    local tempSprite = cc.Sprite:create(titleImage)
    tempSprite:setPosition(cc.p(tempSize.width / 2 + 30, self.mListViewSize.height - tempSize.height / 2 - 70))
    itemNode:addChild(tempSprite)

    -- Vip11~20以及以上显示为SVIP1~10
    local vipLv = (playerInfo.Vip >= SUPER_VIP_LEVEL) and (playerInfo.Vip - SUPER_VIP_LEVEL + 1) or playerInfo.Vip
    -- 玩家当前的Vip等级
    local vipLvLabel = ui.newLabel({
        text        = tostring(vipLv),
        x           = tempSize.width * 0.37 + offsetX,
        y           = tempSize.height * 0.5,
        font        = _FONT_TITLE,
        size        = 36,
        color       = cc.c3b(0xfb, 0xfe, 0x00),
        needOutLine = true,
    })
    tempSprite:addChild(vipLvLabel)

    -- 玩家VIP等级升到下一级的进度
    local curExp, maxExp = self:calcUpdataVipExp()
    local tempProg = require("Common.ProgressBar").new({
        bgImage      = "sc_11.png",
        barImage     = "sc_12.png",
        showVnd      = true,
        contentSize  = cc.size(280 - offsetX, 22),
        currValue    = curExp,  -- 当前进度
        maxValue     = maxExp, -- 最大值
        barType      = ProgressBarType.eHorizontal, -- 进度条类型，水平进度／垂直进度条，取值为ProgressBarType的枚举值。
        needLabel    = true,   -- 是否需要文字显示进度
        needHideBg   = false, -- 是否需要隐藏背景
        color        = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline
    })
    tempProg:setPosition(cc.p(tempSize.width * 0.65 + offsetX, tempSize.height * 0.5))
    tempSprite:addChild(tempProg)
end

-- 创建Vip特权描述(页面的左边部分)
--[[
-- 参数
    itemNode: 该函数中创建控件的父控件
    index: 当前需要显示VIP信息的等级
 ]]
function VipPrivilegeScene:createVipPrivilegeIntro(itemNode, itemIndex)
    -- 显示VIP特权信息的背景
    local tempSize = ui.getImageSize("sc_34.png")
    local tempSprite = cc.Sprite:create("sc_34.png")
    tempSprite:setPosition(cc.p(self.mListViewSize.width - tempSize.width / 2 - 10, self.mListViewSize.height - tempSize.height / 2 - 60))
    itemNode:addChild(tempSprite)

    --
    local vipIntroItem = VipLvIntroRelation.items[itemIndex]
    if not vipIntroItem then
        return
    end

    -- VIP特权的标题
    local fmt = (vipIntroItem[1].LV >= SUPER_VIP_LEVEL) and TR("超级会员%d 特权") or TR("会员%d 特权")
    local vipLv = (vipIntroItem[1].LV >= SUPER_VIP_LEVEL) and (vipIntroItem[1].LV - SUPER_VIP_LEVEL + 1) or vipIntroItem[1].LV
    local vipLvLabel = ui.newLabel({
        text = string.format(fmt, #vipIntroItem > 0 and vipLv or 0),
        x = tempSize.width * 0.5,
        y = tempSize.height,
        font = _FONT_TITLE,
        size = 36,
        color = cc.c3b(0xfb, 0xfe, 0x00),
        needOutLine = true,
    })
    tempSprite:addChild(vipLvLabel)

    -- VIP特权内容列表
    local tempListView = ccui.ListView:create()
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setBounceEnabled(true)
    tempListView:setContentSize(cc.size(tempSize.width - 30, tempSize.height - 40))
    tempListView:setPosition(cc.p(15, 5))
    tempSprite:addChild(tempListView)

    local lvItem = ccui.Layout:create()
    tempListView:pushBackCustomItem(lvItem)

    local tatalHeight = 0
    for index = #vipIntroItem, 1, -1 do
        local tempLabel = ui.newLabel({
            text = vipIntroItem[index].intro,
            font = _FONT_DEFAULT,
            size = 20,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
            color = ColorList.ccBlack,
        })
        tempLabel:setMaxLineWidth(tempSize.width - 30)
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tatalHeight = tatalHeight + tempLabel:getContentSize().height + 10
        tempLabel:setPosition(cc.p(0, tatalHeight))
        lvItem:addChild(tempLabel)
    end
    lvItem:setContentSize(cc.size(tempSize.width - 30, tatalHeight))
tempListView:forceDoLayout()
tempListView:jumpToTop()
end

-- 创建Vip福利信息(页面右上部分)
--[[
-- 参数
    itemNode: 该函数中创建控件的父控件
    index: 当前需要显示VIP信息的等级
 ]]
function VipPrivilegeScene:createVipWelfareInfo(itemNode, itemIndex)
    -- 创建VIP福利标题
    local tempImage = (itemIndex >= SUPER_VIP_LEVEL) and "sc_62.png" or "sc_35.png"
    local tempSize = ui.getImageSize(tempImage)

    -- Vip11~20以及以上显示为SVIP1~10
    local vipLv = (itemIndex >= SUPER_VIP_LEVEL) and (itemIndex - SUPER_VIP_LEVEL + 1) or itemIndex

    local tempLabel = ui.newLabel({
        text = tostring(vipLv),
        x = self.mListViewSize.width * 0.27,
        y = self.mListViewSize.height * 0.7,
        font = _FONT_TITLE,
        size = 35,
        color = ColorList.ccGold,
        needOutLine = true,
    })
    itemNode:addChild(tempLabel)

    local tempSprite = cc.Sprite:create(tempImage)
    tempSprite:setPosition(cc.p(self.mListViewSize.width * 0.25, self.mListViewSize.height * 0.7))
    tempSprite:setAnchorPoint(cc.p(1, 0.5))
    itemNode:addChild(tempSprite)

    tempSprite = cc.Sprite:create("sc_52.png")
    tempSprite:setPosition(cc.p(self.mListViewSize.width * 0.3, self.mListViewSize.height * 0.7))
    tempSprite:setAnchorPoint(cc.p(0, 0.5))
    itemNode:addChild(tempSprite)

    -- 创建VIP福利的详细条目
    require("Config.VipBuyLimitModel")
    local tempHighVipItem = HighVipLvIntroRelation.items[itemIndex]
    if not tempHighVipItem then
        return
    end
    local startPosX, startPosY = self.mListViewSize.width * 0.03, self.mListViewSize.height * 0.6
    local infoSize = ui.getImageSize("sc_36.png")
    for index = 1, #tempHighVipItem do
        local tempPosX, tempPosY
        if #tempHighVipItem < 3 then
            if #tempHighVipItem < 2 then
                tempPosX = self.mListViewSize.width * 0.03 + infoSize.width + 10
            else
                tempPosX = startPosX + (index - 1) * (infoSize.width + 20) + infoSize.width * 0.5
            end
            tempPosY = startPosY - infoSize.height
        else
            tempPosX = startPosX + ((index - 1) % 2) * (infoSize.width + 20) + infoSize.width * 0.5
            tempPosY = startPosY - math.floor((index - 1) / 2) * (infoSize.height + 5) - infoSize.height * 0.5
        end

        local tempItem = tempHighVipItem[index]
        local infoSprite = cc.Sprite:create(tempItem.pic .. ".png")
        infoSprite:setPosition(cc.p(tempPosX, tempPosY))
        itemNode:addChild(infoSprite)

        -- 该福利的描述
        local infoLabel = ui.newLabel({
            text = tempItem.intro,
            x = 20,
            y = 20,
            font = _FONT_DEFAULT,
            size = 20,
            color = ColorList.ccWhite,
            needShadow = true,
        })
        infoLabel:setAnchorPoint(cc.p(0, 0.5))
        infoSprite:addChild(infoLabel)
    end
end

-- 创建每日领取信息(页面右下部分)
function VipPrivilegeScene:createVipDayReward(itemNode, itemIndex)
    -- 创建VIP每日领取标题
    --local vipLvLabel = ui.newLabel({
    --    text = TR("每日领取"),
    --    x = self.mListViewSize.width * 0.5,
    --    y = self.mListViewSize.height * 0.25,
    --    font = _FONT_TITLE,
    --    size = 36,
    --    color = cc.c3b(0xfb, 0xfe, 0x00),
    --    needOutLine = true,
    --})
    --itemNode:addChild(vipLvLabel)

    -- 创建VIP福利的详细条目
    require("Config.VipWelfareModel")
    local tempItem = VipWelfareModel.items[itemIndex]
    if not tempItem then
        return
    end
    local resourceList = AnalysisStrResList(tempItem.resourceList)
    if #resourceList < 1 then
        return
    end

    local cardSize = ui.getImageSize("c_1.png")
    local startPosX = (1136 - #resourceList * (cardSize.width + 40) - 40) / 2
    local startPosY = self.mListViewSize.height * 0.01
    for index = 1, #resourceList do
        local tempPosX, tempPosY
        --if #resourceList < 5 then
            --if #resourceList < 3 then
            --    tempPosX = startPosX + (index - 1) * (cardSize.width + 40) + cardSize.width * 0.5 + 140
            --else
                tempPosX = startPosX + (index - 1) * (cardSize.width + 40) + cardSize.width * 0.5
                tempPosY = startPosY + cardSize.height - 20
            --end
            --tempPosY = startPosY - cardSize.height
        --else
        --    tempPosX = startPosX + ((index - 1) % 4) * (cardSize.width + 40) + cardSize.width * 0.5
        --    tempPosY = startPosY - math.floor((index - 1) / 4) * (cardSize.height + 30) - cardSize.height * 0.5
        --end

        local tempItem = resourceList[index]
        local tempCard = createCardNode({
            resourceTypeSub = tempItem.resourcetypeSub, -- 资源类型
            modelId = tempItem.modelId,  -- 模型Id
            num = tempItem.count, -- 资源数量
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
            isTouch = true, --是否可点击
            target = self, --该界面弹出的父节点
        })
        tempCard:setPosition(cc.p(tempPosX, tempPosY))
        itemNode:addChild(tempCard)
    end
end

function VipPrivilegeScene:calcUpdataVipExp()

    local player = NetworkResData:getPlayerInfo()
    local item2 = VipModel.items[(player and player.Vip or 0) + 1]
    local totalEXP = 0
    if VipModel.items[(player and player.Vip or 0) + 1] then
        totalEXP  = VipModel.items[(player and player.Vip or 0) + 1].expTotal
    else
        totalEXP  = VipModel.items[player.Vip].expTotal
    end
    return player.VipEXP, totalEXP

end

return VipPrivilegeScene
