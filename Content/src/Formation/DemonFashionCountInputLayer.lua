--[[
    文件名：DemonFashionCountInputLayer
	描述：  神将时装数量选择
	创建人：wangzhi
	创建时间：2017.07.03
-- ]]

local Ctrl = require("Common.Ctrl")

local DemonFashionCountInputLayer = class("DemonFashionCountInputLayer", function(params)
    return CCLayerExtend.extend(require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = params.title,
    })
end)

--[[
-- <params>:
--  {
--      <title>             标题
--      <goodsData>         物品信息(modelId)
--      <maxCount>          输入的最大值
--      [minCount]          输入最小值，默认1
--      [show]:
--          {
--              price = {   有则显示价格
--                  [type] = resourceTypeSub.eGold,     价格类型   默认使用GoodsModel价格类型
--                  [price] = 1000,                     单价      默认使用GoodsModel价格
--              },
--              intro = {   有则显示介绍
--                  [text] = "介绍内容",        默认使用GoodsModel表内容
--              },
--          }
--      <callback>          func(status, number)    (status == 0)表示点击确定     number:选择的数量
--  }
-- ]]
function DemonFashionCountInputLayer:ctor(params)
    self.mNumber    = params.minCount or 1
    self.mMinNumber = self.mNumber
    self.mMaxNumber = params.maxCount

    params.show = params.show or {}
    self:createUI(params)
end

function DemonFashionCountInputLayer:createUI(params)
    local bgSize = self.mBgSize
    local bgSprite = self.mBgSprite

    -- CardNode、名字
    local goodsItem = self:createGoodsItem(params.goodsData)
    goodsItem:setPosition(70, bgSize.height - 220)
    bgSprite:addChild(goodsItem)

    -- 获取道具信息
    require("Config.DemonFashionModel")
    local goodsModel = DemonFashionModel.items[params.goodsData.ModelId]

    if not goodsModel then      -- 找不到对应道具
        params.callback(-2, -1)
        self:removeFromParent()
    end

    local inputPriceInfo = params.show.price

    local outputModelID = inputPriceInfo.modelId
    local price = inputPriceInfo and inputPriceInfo.count

    -- local priceType = (inputPriceInfo and inputPriceInfo.type) or ( goodsModel and goodsModel.sellTypeID)
    -- local price = (inputPriceInfo and inputPriceInfo.price) or (goodsModel and goodsModel.sellNum)
    self.mPrice = price or 0

    if inputPriceInfo then
        -- 价格
        self.mPriceItem = self:createPriceItem(outputModelID)
        self.mPriceItem:setPosition(cc.p(160, 25))
        goodsItem:addChild(self.mPriceItem)
        self.mPriceItem:setValue(self.mNumber * price)
    end

    -- -- 介绍
    -- if params.show.intro then
    --     local text = params.show.intro.text or goodsModel.intro
    --     local introLabel = ui.newLabel{
    --         text    = text,
    --         size    = 26,
    --         color   = ColorList.ccBlack,
    --         x       = 70,
    --         y       = bgSize.height - 250,
    --         dimensions = cc.size(bgSize.width - 160, 80)
    --     }
    --     introLabel:setAnchorPoint(cc.p(0, 0.5))
    --     bgSprite:addChild(introLabel)
    -- end

    -- 确定按钮
    local btnOK = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("确定"),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        fontSize    = 30,
        position    = cc.p(bgSize.width / 2 + 100, 110),
        clickAction = function()
            params.callback(0, self.mNumber)
            self:removeFromParent()
        end
    }
    bgSprite:addChild(btnOK)

    -- 取消按钮
    local btnCancel = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("取消"),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        fontSize    = 30,
        position    = cc.p(bgSize.width / 2 - 100, 110),
        clickAction = function()
            params.callback(-1, self.mNumber)
            self:removeFromParent()
        end
    }
    bgSprite:addChild(btnCancel)

    -- 数量
    local height = 200
    self.mNumberLabel = ui.newCountEditBox({
        image     = "sc_3.png",
        size      = cc.size(100, 45),
        x         = bgSize.width / 2,
        y         = height,
        fontName  = _FONT_PANGWA,
        fontSize  = 28,
        fontColor = ColorList.ccLabelText,
        value     = self.mNumber,
        minValue  = self.mMinNumber,
        maxValue  = self.mMaxNumber,
        onChange  = function(val)
            self.mNumber = val
            if self.mPriceItem then
                self.mPriceItem:setValue(self.mNumber * self.mPrice)
            end
        end,
    })
    bgSprite:addChild(self.mNumberLabel)

    -- 按钮
    local btnInfo = {
        [1] = {
            text = "+ 1",
            position = cc.p(bgSize.width / 2 + 100, height),
            action = function()
                self:addNumber(1)
            end,
        },
        [2] = {
            text = "- 1",
            position = cc.p(bgSize.width / 2 - 100, height),
            action = function()
                self:addNumber(-1)
            end,
        },
        [3] = {
            text = "+ 10",
            position = cc.p(bgSize.width / 2 + 190, height),
            action = function()
                self:addNumber(10)
            end,
        },
        [4] = {
            text = "- 10",
            position = cc.p(bgSize.width / 2 - 190, height),
            action = function()
                self:addNumber(-10)
            end,
        },
    }
    for _, v in ipairs(btnInfo) do
        local btn = self:createSpecialBtn({
            img         = "dwdh_14.png",
            text        = v.text,
            position    = v.position,
            textColor   = ColorList.ccGold,-- cc.c3b(0xF5, 0xC5, 0x35),
            font        = _FONT_PANGWA,
            fontSize    = 28,
            clickCallBack = v.action,
        })
        btn:setPosition(v.position)
        bgSprite:addChild(btn, 1)
    end
end

-- 创建图片、名字
function DemonFashionCountInputLayer:createGoodsItem(goods)
    local item = ccui.Widget:create()

    require("Config.DemonFashionModel")
    require("Config.HeroModel")
    local goodsModel = DemonFashionModel.items[goods.ModelId]
    local heroModel  = HeroModel.items[goodsModel.heroID]

    -- 图标
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    card:setDemonFashion(goods, {CardShowAttr.eBorder})
    card:setAnchorPoint(cc.p(0.5, 0.5))
    card:setPosition(50, 50)
    item:addChild(card)

    -- 名字
    local nameLabel = ui.newLabel{
        text = goodsModel.name,
        size = 25,
        font = _FONT_PANGWA,
        color = GetColorByQuality(heroModel.quality, 1, true),
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        x = 110,
        y = 80,
    }
    nameLabel:setAnchorPoint(cc.p(0, 1))
    item:addChild(nameLabel)

    return item
end

-- 创建价格显示
function DemonFashionCountInputLayer:createPriceItem(outputModelID)
    -- 获取价格类型对应图标或名字
    local goodsModel = GoodsModel.items[outputModelID]
    local colorLv    = getColorLvByQuality(goodsModel.quality)
    local nameStr    = goodsModel.name

    local priceNode, card

    if goodsModel then
        priceNode = ui.newLabel({
            text    = string.format(TR("分解产出：")),
            color   = ColorList.ccBlack,
            size    = 23,
            align   = ui.TEXT_ALIGN_LEFT,
        })

        -- 图标
        card = require("Common.CardNode").new({
            isBigCard      = false,
            isTouchEnabled = false,
        })
        card:setGoods({GoodsModelId = goodsModel.ID, Num = 11}, {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName})
        card:setAnchorPoint(cc.p(0.5, 1))
        card:setPosition(55, -20)
        priceNode:addChild(card)
    end

    function priceNode:setValue(value)
        card:setGoods({GoodsModelId = goodsModel.ID, Num = value}, {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName})
    end

    return priceNode
end

-- 创建可长按按钮
function DemonFashionCountInputLayer:createSpecialBtn(params)
    local tmpsize = Ctrl.getImageSize(params.img)

    local btn = cc.Control:create()
    local size = params.size or tmpsize
    local clickCallBack = params.clickCallBack

    -- 设置按钮大小
    btn:setContentSize(size)
    btn:ignoreAnchorPointForPosition(false)
    btn:setAnchorPoint(cc.p(0.5, 0.5))

    -- 按钮图片
    local imgSprite = cc.Sprite:create(params.img)
    imgSprite:setPosition(size.width / 2, size.height / 2)
    btn:addChild(imgSprite)

    if params.text then
        local label = ui.newLabel{
            text    = params.text,
            color   = params.textColor or ColorList.ccBtnText,
            font    = params.font or _FONT_BUTTON,
            size    = params.fontSize or 25,
            --needShadow = true,
            needOutLine = true,
            outlineColor= params.outlineColor,
            outlineSize = params.outlineSize or 1,
            x       = size.width / 2,
            y       = size.height / 2,
        }
        btn:addChild(label)
    end

    -- 按钮大小
    local rctBtn = cc.rect(0, 0, size.width, size.height)
    local function containsPoint(pt)
        return  pt.x >= 0
                and pt.y >= 0
                and size.width >= pt.x
                and size.height >= pt.y
    end

    local isTouchInBtn = false
    local touchInsideTime, lastClickTime = 0, 0

    local function touchBegin(sender, eventType)
        local pt = btn:convertToNodeSpace(sender:getLocation())
        isTouchInBtn = containsPoint(pt)

        if isTouchInBtn == true then
            btn:setScale(1.1)
            playEffect("sound_dianji.mp3")
        end

        return true
    end

    local function touchMoved(sender, eventType)
        local pt = btn:convertToNodeSpace(sender:getLocation())

        if isTouchInBtn and containsPoint(pt) then
            btn:setScale(1.1)
        else
            isTouchInBtn = false
            btn:setScale(1)
        end

        return true
    end

    local function touchEnd(sender, eventType)
        local pt = btn:convertToNodeSpace(sender:getLocation())

        if isTouchInBtn  and containsPoint(pt) then
            -- 点击回调
            local _ = clickCallBack and clickCallBack(btn)
        end
        isTouchInBtn = false
        touchInsideTime, lastClickTime = 0, 0
        btn:setScale(1)

        return true
    end

    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(false)
    tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED )
    tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED )

    local eventDispatcher = btn:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)

    local function onUpdate(time)
        if isTouchInBtn then
            touchInsideTime = touchInsideTime + time
            if touchInsideTime >= 0.6 and touchInsideTime - lastClickTime >= 0.05 then
                -- 长按时每0.05秒触发一次点击
                lastClickTime = touchInsideTime

                -- 点击回调
                local _ = clickCallBack and clickCallBack(btn)
            end
        end
    end
    btn:scheduleUpdateWithPriorityLua(onUpdate, 0)

    return btn
end

function DemonFashionCountInputLayer:addNumber(addon)
    self.mNumber = self.mNumber + addon

    if self.mNumber < self.mMinNumber then
        self.mNumber = self.mMinNumber
    end

    if self.mNumber > self.mMaxNumber then
        self.mNumber = self.mMaxNumber
    end

    self.mNumberLabel:setString(tostring(self.mNumber))
    if self.mPriceItem then
        self.mPriceItem:setValue(self.mNumber * self.mPrice)
    end
end

return DemonFashionCountInputLayer
