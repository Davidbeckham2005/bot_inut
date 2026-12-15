--[[
    文件名：GoodsCountInputLayer
	描述：  物品使用数量选择
	创建人：yangke (大)
	创建时间：2014.09.10
-- ]]

local Ctrl = require("Common.Ctrl")

local GoodsCountInputLayer = class("GoodsCountInputLayer", function(params)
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
function GoodsCountInputLayer:ctor(params)
    self.mNumber = params.minCount or 1
    self.mMinNumber = self.mNumber
    self.mMaxNumber = params.maxCount

    params.show = params.show or {}
    self:createUI(params)
end

function GoodsCountInputLayer:createUI(params)
    local bgSize = self.mBgSize
    local bgSprite = self.mBgSprite

    -- CardNode、名字
    local goodsItem = self:createGoodsItem(params.goodsData)
    goodsItem:setPosition(70, bgSize.height - 220)
    bgSprite:addChild(goodsItem)

    -- 获取道具信息
    require("Config.GoodsModel")
    local goodsModel = GoodsModel.items[params.goodsData.GoodsModelId]

    if not goodsModel then      -- 找不到对应道具
        params.callback(-2, -1)
        self:removeFromParent()
    end

    local inputPriceInfo = params.show.price

    local priceType = (inputPriceInfo and inputPriceInfo.type) or ( goodsModel and goodsModel.sellTypeID)
    local price = (inputPriceInfo and inputPriceInfo.price) or (goodsModel and goodsModel.sellNum)
    self.mPrice = price or 0

    if inputPriceInfo then
        -- 价格
        self.mPriceItem = self:createPriceItem(priceType)
        self.mPriceItem:setPosition(cc.p(120, 25))
        goodsItem:addChild(self.mPriceItem)
        self.mPriceItem:setValue(self.mNumber * price)
    end


    -- 介绍
    if params.show.intro then
        local text = params.show.intro.text or goodsModel.intro
        local introLabel = ui.newLabel{
            text    = text,
            size    = 26,
            color   = ColorList.ccBlack,
            x       = 70,
            y       = bgSize.height - 250,
            dimensions = cc.size(bgSize.width - 160, 80)
        }
        introLabel:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(introLabel)
    end

    -- 确定按钮
    local btnOK = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("确定"),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        fontSize    = 30,
        position    = cc.p(bgSize.width / 2 + 100, 110),
        clickAction = function()
            self:editBoxTextToNumber()
            if self.mNumber then 
                if self.mNumber > self.mMaxNumber then 
                    ui.showFlashView{text = TR("道具数量不足")}
                    return
                end
                if self.mNumber < self.mMinNumber then
                    ui.showFlashView{text = string.format(TR("道具数量至少为%d"), self.mMinNumber)}
                    return                 
                end
                params.callback(0, self.mNumber)
                self:removeFromParent()
            else
                ui.showFlashView{text = TR("请输入数字")}
            end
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

local function formatExactCount(n)
    local v = tonumber(n) or 0
    if v < 0 then v = 0 end
    return string.format("%.0f", math.floor(v))
end

    -- 数量输入框
    local height = 200
    self.mNumEditBox = ui.newCountEditBox({
        image     = "sc_3.png",
        size      = cc.size(160, 45),
        x         = bgSize.width / 2,
        y         = height,
        fontName  = _FONT_PANGWA,
        fontSize  = 24,
        fontColor = ColorList.ccLabelText,
        value     = self.mNumber,
        minValue  = self.mMinNumber,
        maxValue  = self.mMaxNumber,
        onChange  = function(val)
            self.mNumber = val
            if self.mPriceItem then
                self.mPriceItem:setValue(formatExactCount(self.mNumber * self.mPrice))
            end
        end,
    })
    bgSprite:addChild(self.mNumEditBox)

    -- 按钮
    local btnInfo = {
        [1] = {
            text = "+ 10",
            position = cc.p(bgSize.width / 2 + 125, height),
            action = function()
                self:editBoxTextToNumber()   
                if self.mNumber then
                    self:addNumber(10)
                else
                    ui.showFlashView{text = TR("请输入数字")}
                end
            end,
        },
        [2] = {
            text = "- 10",
            position = cc.p(bgSize.width / 2 - 125, height),
            action = function()
                self:editBoxTextToNumber()
                if self.mNumber then
                    self:addNumber(-10)
                else
                    ui.showFlashView{text = TR("请输入数字")}
                end
            end,
        },
        [3] = {
            text = TR("最大"),
            position = cc.p(bgSize.width / 2 + 215, height),
            action = function()
                self:editBoxTextToNumber()   
                if self.mNumber then 
                    self:addNumber(self.mMaxNumber - self.mNumber)
                else
                    self.mNumber = self.mMaxNumber 
                    self.mNumEditBox:setText(formatExactCount(self.mNumber))
                end
            end,
        },
        [4] = {
            text = TR("最小"),
            position = cc.p(bgSize.width / 2 - 215, height),
            action = function()
                self:editBoxTextToNumber()   
                if self.mNumber then 
                    self:addNumber(self.mMinNumber - self.mNumber)
                else
                    self.mNumber = self.mMinNumber 
                    self.mNumEditBox:setText(formatExactCount(self.mNumber))
                end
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
function GoodsCountInputLayer:createGoodsItem(goods)
    local item = ccui.Widget:create()

    require("Config.GoodsModel")
    local goodsModel = GoodsModel.items[goods.GoodsModelId]

    -- 图标
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    card:setGoods(goods, {CardShowAttr.eBorder, CardShowAttr.eDebris})
    card:setAnchorPoint(cc.p(0.5, 0.5))
    card:setPosition(50, 50)
    item:addChild(card)

    -- 名字
    local nameLabel = ui.newLabel{
        text = goodsModel.name,
        size = 25,
        font = _FONT_PANGWA,
        color = GetColorByQuality(goodsModel.quality, 1),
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
function GoodsCountInputLayer:createPriceItem(priceType)
    -- 获取价格类型对应图标或名字
    local imgStr = GetPlayerAttrImage(priceType)
    local nameStr = ResourcetypeSubName[priceType]
    dump(priceType)

    local priceNode, priceLabel
    if (strIsImageFilename(imgStr)) then
        priceNode, priceLabel = ui.createLabelWithBg({
            bgFilename= imgStr,
            labelStr  = "0",
            fontSize  = 25,
            color     = ColorList.ccBlack,
            fontName  = _FONT_DEFAULT,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate= 1,
        })
    elseif (nameStr ~= "") then
        priceNode = ui.newLabel({
            text    = nameStr,
            color   = ColorList.ccBlack,
            size    = 23,
            align   = ui.TEXT_ALIGN_LEFT,
        })
        priceLabel = ui.newLabel{
            text    = "0",
            color   = ColorList.ccBlack,
            size    = 25,
            font    = _FONT_DEFAULT,
            align   = ui.TEXT_ALIGN_LEFT,
            x       = priceNode:getContentSize().width,
            y       = 0,
        }
        priceLabel:setAnchorPoint(cc.p(0, 0))
        priceNode:addChild(priceLabel)
    end

    function priceNode:setValue(value)
        local n = tonumber(value)
        if n then
            priceLabel:setString(string.formatNumberThousands(n))
        else
            priceLabel:setString(tostring(value))
        end
    end

    return priceNode
end

-- 创建可长按按钮
function GoodsCountInputLayer:createSpecialBtn(params)
    local tmpsize = Ctrl.getImageSize(params.img)

    local btn = (cc.Control and cc.Control.create and cc.Control:create()) or cc.Node:create()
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

    local function touchCancel(sender, eventType)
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
    tempListener:registerScriptHandler(touchCancel, cc.Handler.EVENT_TOUCH_CANCELLED )

    local eventDispatcher = btn:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, btn)

    local function onUpdate(time)
        if tolua.isnull(btn) or tolua.isnull(self) then
            isTouchInBtn = false
            return
        end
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
    btn:registerScriptHandler(function(ev)
        if ev == "exit" or ev == "cleanup" then
            isTouchInBtn = false
            if btn.unscheduleUpdate then
                pcall(btn.unscheduleUpdate, btn)
            end
        end
    end)

    return btn
end

function GoodsCountInputLayer:addNumber(addon)
    self.mNumber = self.mNumber + addon

    if self.mNumber < self.mMinNumber then
        self.mNumber = self.mMinNumber
    end

    if self.mNumber > self.mMaxNumber then
        self.mNumber = self.mMaxNumber
    end

    self.mNumEditBox:setText(string.format("%.0f", math.floor(self.mNumber)))
    if self.mPriceItem then
        self.mPriceItem:setValue(string.format("%.0f", math.floor(self.mNumber * self.mPrice)))
    end
end

function GoodsCountInputLayer:editBoxTextToNumber()
    local raw = (self.mNumEditBox and self.mNumEditBox.getText) and self.mNumEditBox:getText() or ""
    local digits = string.gsub(tostring(raw), "%D", "")
    local parsed = tonumber(digits)
    if not parsed and self.mNumEditBox and type(self.mNumEditBox.getValue) == "function" then
        parsed = tonumber(self.mNumEditBox:getValue())
    end
    self.mNumber = parsed or self.mNumber
end

return GoodsCountInputLayer
