--[[
    文件名：MessageBoxLayer.lua
	描述：对话框。
	创建人：huangtaos
	创建时间：2014.04.08
-- ]]
require("Config.EquipModel")
require("Config.TreasureDebrisModel")
require("Config.GoodsModel")
require("Config.HeroModel")
require("Config.TreasureModel")

--[[
-- 从ModalColorLayer继承
-- 页面的Title 和 按钮上显示文字，可以传入程序字，也可以传入图片的文件名，里面会更具传入字符串的后面几个字判断是否为图片文件名
-- param传入一个表，其中的字段为
    bgImage: 背景图片文件名
    bgPos:        (可选参数)背景图的位置, 如果为nil，将放在中间位置
    closeBtnImage:(可选参数)右上角关闭按钮图片
    closeBtnPos:  (可选参数)右上角关闭按钮位置，如果没有bgImage或closeBtnImage参数，那么这个参数失效
    title:        (可选参数)标题
    titlePos: (可选参数)标题的位置，如果没有标题参数，则该参数失效)
    isCloseOnTouch = nil,   -- 是否需要触摸屏幕的任何位置关闭layer
    ============= 以上参数交给基类处理了=========================
    content:  (可选参数)显示内容
    leftBtnTitle:   (可选参数)左边按钮Title
    middleBtnTitle: (可选参数)中间按钮Title
    rightBtnTitle:  (可选参数)右边按钮Title

    leftBtnCallback:    (可选参数)左边按钮的回调函数
    middleBtnCallback:  (可选参数)中间按钮的回调函数
    rightBtnCallback:   (可选参数)右边按钮的回调函数
    DIYUiCallback:      (可选参数)调用者DIY页面的回调
--]]

local MessageBoxLayer = class("MessageBoxLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = params.color4B or cc.c4b(0, 0, 0, 180),
        bgImage = params.bgImage,
        bgPos = params.bgPos,
        closeBtnImage = params.closeBtnImage,
        closeBtnPos = params.closeBtnPos,
        title = params.title,
        titlePos = params.titlePos,
        isCloseOnTouch = params.isCloseOnTouch,
        onCloseCallback = params.returnAction
    }))
end)

local BUTTON_POS_Y = 130     -- 底部按钮的Y坐标

--- 构造函数
--[[
-- 从ModalColorLayer继承
-- 页面的Title 和 按钮上显示文字，可以传入程序字，也可以传入图片的文件名，里面会更具传入字符串的后面几个字判断是否为图片文件名
-- param传入一个表，其中的字段为
    bgImage: 背景图片文件名
    bgPos:        (可选参数)背景图的位置, 如果为nil，将放在中间位置
    closeBtnImage:(可选参数)右上角关闭按钮图片
    closeBtnPos:  (可选参数)右上角关闭按钮位置，如果没有bgImage或closeBtnImage参数，那么这个参数失效
    title:        (可选参数)标题
    titlePos: (可选参数)标题的位置，如果没有标题参数，则该参数失效)
    isCloseOnTouch = nil,   -- 是否需要触摸屏幕的任何位置关闭layer
    ============= 以上参数交给基类处理了=========================
    content:  (可选参数)显示内容
    contentPos: (可选参数)显示内容的位置
    leftBtnTitle:   (可选参数)左边按钮Title
    middleBtnTitle: (可选参数)中间按钮Title
    rightBtnTitle:  (可选参数)右边按钮Title
    leftBtnCallback:    (可选参数)左边按钮的回调函数，回调函数的参数列表为：(boxLayer)
    middleBtnCallback:  (可选参数)中间按钮的回调函数，回调函数的参数列表为：(boxLayer)
    rightBtnCallback:   (可选参数)右边按钮的回调函数，回调函数的参数列表为：(boxLayer)
    DIYUiCallback:      (可选参数)调用者DIY页面的回调
--]]
function MessageBoxLayer:ctor(params)

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            -- 执行该页面的新手引导
            self:enterTransitionFinish(params)
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)

    -- 组织底部按钮信息列表
    self.mBbtnInfoList = {}
    if params.leftBtnTitle then -- 左边按钮
        local tempIndex = #self.mBbtnInfoList + 1
        self.mBbtnInfoList[tempIndex] = {}
        if strIsImageFilename(params.leftBtnTitle) then
            self.mBbtnInfoList[tempIndex].titleImage = params.leftBtnTitle
        else
            self.mBbtnInfoList[tempIndex].text = params.leftBtnTitle
            self.mBbtnInfoList[tempIndex].fontSize = 28
        end
        self.mBbtnInfoList[tempIndex].btnCallback = params.leftBtnCallback
    end
    if params.middleBtnTitle then -- 中间按钮
        local tempIndex = #self.mBbtnInfoList + 1
        self.mBbtnInfoList[tempIndex] = {}
        if strIsImageFilename(params.middleBtnTitle) then
            self.mBbtnInfoList[tempIndex].titleImage = params.middleBtnTitle
        else
            self.mBbtnInfoList[tempIndex].text = params.middleBtnTitle
            self.mBbtnInfoList[tempIndex].fontSize = 28
        end
--        self.mBbtnInfoList[tempIndex].scaleX = 0.8
--        self.mBbtnInfoList[tempIndex].scaleY = 0.8
        self.mBbtnInfoList[tempIndex].btnCallback = params.middleBtnCallback
    end
    if params.rightBtnTitle then -- 右边按钮
        local tempIndex = #self.mBbtnInfoList + 1
        self.mBbtnInfoList[tempIndex] = {}
        if strIsImageFilename(params.rightBtnTitle) then
            self.mBbtnInfoList[tempIndex].titleImage = params.rightBtnTitle
        else
            self.mBbtnInfoList[tempIndex].text = params.rightBtnTitle
            self.mBbtnInfoList[tempIndex].fontSize = 28
        end
        self.mBbtnInfoList[tempIndex].btnCallback = params.rightBtnCallback
    end
    -- 创建底部按钮
    local btnSize = ui.getImageSize("c_76.png")
    local btnStartPosX = self.mBgSize.width / 2 - (#self.mBbtnInfoList - 1) / 2 * btnSize.width
    for index, item in pairs(self.mBbtnInfoList) do
        item.normalImage = "c_7.png"
        item.lightedImage = "c_7.png"
        item.textColor = ColorList.ccWhite
        item.outlineColor = ColorList.ccOutline
        item.clickAction = function(eventName, btnObj)
            if item.btnCallback then
                item.btnCallback(self)
            elseif index == 1 then
                self:removeFromParent()
            end
        end
--        item.position = cc.p(btnStartPosX + (index - 1) * (btnSize.width + 20), BUTTON_POS_Y)
        item.position = cc.p((self.mBgSize.width / 2 - math.ceil(#self.mBbtnInfoList - 1) * 110) + (index - 1) * 220, BUTTON_POS_Y)
        local tempBtn = ui.newButton(item)
        self.mBgSprite:addChild(tempBtn)

        item.button = tempBtn
    end

    -- 创建显示内容
    if (params.content) then
        -- 显示内容的高度＝ 背景图的高度 - Title的高度 - 底部按钮显示区域的高度
        local topHeight = params.title and params.title ~= "" and 60 or 30
        local bottomHeight = (#self.mBbtnInfoList > 0) and (BUTTON_POS_Y + btnSize.height / 2 + 10) or 10
        local tempHeight = self.mBgSize.height - topHeight - bottomHeight

        local tempLabel = ui.newLabel{
            text = params.content,
            size = 24,
            outlineColor = nil,
            color = ColorList.ccBlack,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP ,
            dimensions = cc.size(self.mBgSize.width * 0.7, 0)
        }
        if params.contentPos then
            tempLabel:setPosition(params.contentPos)
        else
            tempLabel:setPosition(cc.p(self.mBgSize.width / 2, bottomHeight + tempHeight / 2))
        end
        self.mBgSprite:addChild(tempLabel)

        self.mMsgLabel = tempLabel
    end

    -- 让用户DIY自己的部分
    if (params.DIYUiCallback) then
        params.DIYUiCallback(self, self.mBgSprite, self.mBgSize)
    end

end

function MessageBoxLayer:enterTransitionFinish(params)
    if params.EnterTransitionFinish then
        params.EnterTransitionFinish(self, self.mBgSprite, self.mBgSize)
    end
end

--[[
--参数
--BaseGetResource = { -- 基础掉落
        {
            PlayerAttr = {  -- 玩家属性(钻石、金币、贡献...)，该函数中不解析这段数据，因为在Avarar数据中已处理
                {
                    ResourceTypeSub:资源类型
                    Num:数量
                },
                ...
            },
            Goods  = {  -- 道具、学员碎片、装备碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                {
                    ResourceTypeSub:资源类型
                    GoodsModelId:道具模型Id
                    Num:数量
                    ...
                },
                ...
            },
            TreasureDebris = { -- 宝物碎片，该函数中不解析这段数据，因为在Avarar数据中已处理
                {
                    ResourceTypeSub:资源类型
                    TreasureDebrisModelId: 宝物碎片模型Id
                    Num: 数量
                },
                ...
            },
            Hero = {   -- 学员，该函数要解析的数据
                {
                    Id:1,
                    HeroModelId:1,
                    Lv:1,
                    Step:1,
                    HP:1,
                    AP:1,
                    DEF:1
                },
                ...
            },
            Equip = { -- 装备，该函数要解析的数据
                {
                    Id: 实体Id
                    EquipModelId: 模型Id
                    Lv: 强化等级
                    Gold: 强化消耗金币
                    ExtraCount: 成功洗练次数
                    APExtra: 生命洗练
                    HPExtra: 攻击洗练
                    DEFExtra: 防御洗练
                    DAMADDExtra: 伤害加成洗练
                    DAMCUTExtra: 伤害减免洗练
                },
                ...
            },
            Treasure = { -- 宝物，该函数要解析的数据
                {
                    Id: 实体Id
                    TreasureModelId: 模型Id
                    Lv: 强化等级(LV)
                    Step: 精炼等级(Step)
                    EXP: 强化积累经验
                },
                ...
            }
            ...
        },
    },
--contentText:显示的文字
--extraResource:额外显示的物品
--onAnimationEnd:动画结束执行函数
--(（碎片，玩家属性，道具）合并了数量)
-- ]]
function MessageBoxLayer:showGetGameResoureList(baseGetResource, contentText, extraResource, onAnimationEnd)
    local goodCardInforlist = analysisGameResoureList(baseGetResource, extraResource)

    -- 展示奖励列表
    local tempCount = #goodCardInforlist
    if tempCount < 5 then
        local starPosY = self.mBgSize.height * 0.5
        local startPosX = self.mBgSize.width / 2 - (tempCount - 1) / 2 * 120
        for index, item in pairs(goodCardInforlist) do
            local tempRow = math.floor((index - 1) / 4)-- 所在行
            local tempCol = math.mod(index - 1, 4)-- 所在列
            local tempPosX = startPosX + tempCol * 120
            local tempPosY = starPosY - tempRow * 120

            local tempCard = createCardNode(goodCardInforlist[index])
            tempCard:setPosition(cc.p(tempPosX, tempPosY))
            self.mBgSprite:addChild(tempCard)
        end
    else
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(self.mBgSize.width * 0.8, 180))
        tempListView:setPosition(cc.p(self.mBgSize.width * 0.097, self.mBgSize.height * 0.3))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        self.mBgSprite:addChild(tempListView)

        local maxDisplayCards = math.min(#goodCardInforlist, 40)
        for index = 1, maxDisplayCards do
            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = createCardNode(goodCardInforlist[index])
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end
    end

    local lableText = ui.newLabel{
        text = contentText or TR("恭喜你获得以下奖励:"),
        size = 24,
        outlineColor = nil,
        color = ColorList.ccBlack
    }
    lableText:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.68))
    self.mBgSprite:addChild(lableText)

    --获取物品需要添加动画效果
    local scale = self.mBgSprite:getScale()
    self.mBgSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.1, 1.1 * scale),
        cc.ScaleTo:create(0.1, 1 * scale),
        cc.CallFunc:create(function( ... )
        -- body
            if onAnimationEnd then
                onAnimationEnd()
            end
        end)))
end

return MessageBoxLayer
