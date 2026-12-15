--[[
文件名：ProgressBar
描述：进度条
创建人：liaoyuangang
创建时间：2014.03.19
-- ]]

-- 进度条类型枚举
ProgressBarType = {
eVertical = 1,   -- 垂直进度条
eHorizontal = 2, -- 水平进度条
}

local ProgressBar = class("ProgressBar", function()
return cc.Layer:create()
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
{
bgImage = "",   -- 背景图片
barImage = "",  -- 进度图片
currValue = 1,  -- 当前进度
maxValue = 100, -- 最大值
contentSize = null, -- 进度条的大小，默认为背景图或进度图片大小
barType = ProgressBarType.eHorizontal, -- 进度条类型，水平进度／垂直进度条，取值为ProgressBarType的枚举值。
needLabel = true,   -- 是否需要文字显示进度
needHideBg = false, -- 是否需要隐藏背景
percentView = true  -- 以百分比方式显示(needLabel == true有效)
font = _FONT_NUMBER, -- 文本的数字
size = 20, -- 文本的大小
color = ColorList.ccWhite, 文本颜色
needShadow = false,  -- 是否需要阴影, 默认为false
needOutline = false,   -- 是否需要描边, 默认为false
}
--]]
function ProgressBar:ctor(params)
    self.mCurrValue = params.currValue or 0
    self.mMaxValue = params.maxValue or 100
    self.mBarType = params.barType or ProgressBarType.eHorizontal

    -- 设置进度条的大小
    if params.contentSize then
        self.mSize = params.contentSize
    elseif params.bgImage then
    self.mSize = ui.getImageSize(params.bgImage)
elseif params.barImage then
self.mSize = ui.getImageSize(params.barImage)
else
self.mSize = cc.size(100, 20)   -- 如果没有背景图片时的默认大小，暂时也没有多大用处。
end
self:setContentSize(self.mSize)
self:setAnchorPoint(cc.p(0.5, 0.5))
self:ignoreAnchorPointForPosition(false)

-- 创建进度条背景 并设置进度条的大小
if (params.bgImage) then
    self.mBgSprite = cc.Scale9Sprite:create(params.bgImage)
    self.mBgSprite:setContentSize(self.mSize)
    self.mBgSprite:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2))
    self:addChild(self.mBgSprite)
end

-- 创建进度bar
if (params.barImage) then
    local barImgSize = ui.getImageSize(params.barImage)
    local barScaleX = self.mSize.width / barImgSize.width
    local barScaleY = self.mSize.height / barImgSize.height

    local tempSprite = cc.Sprite:create(params.barImage)
    self.mProgressTimer = cc.ProgressTimer:create(tempSprite)
    self.mProgressTimer:setType(cc.PROGRESS_TIMER_TYPE_BAR)
    if (self.mBarType == ProgressBarType.eHorizontal) then
        self.mProgressTimer:setMidpoint(cc.p(0, 0))
        self.mProgressTimer:setBarChangeRate(cc.p(1, 0))
    else
    self.mProgressTimer:setMidpoint(cc.p(0, 0))
    self.mProgressTimer:setBarChangeRate(cc.p(0, 1))
end
self.mProgressTimer:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2))
self.mProgressTimer:setScaleX(barScaleX)
self.mProgressTimer:setScaleY(barScaleY)
self:addChild(self.mProgressTimer)
end

-- 创建显示进度的label
if (params.needLabel) then
    self.mPercentView = params.percentView
    self.mShowVnd = params.showVnd
    local progStr = self:getProgressStr()
    self.mProgressLabel = ui.newLabel({
    text = progStr,
    font = params.font or _FONT_DEFAULT,
    size = params.size or 20,
    color = params.color or ColorList.ccGold,
    needShadow = params.needShadow,  -- 是否需要阴影,
    needOutline = params.needOutline, --
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_VALIGN_CENTER,
    x = self.mSize.width / 2,
    y = self.mSize.height / 2,
    --            dimensions = self.mSize,
    })
    self:addChild(self.mProgressLabel)
end

self:doProgress(self.mCurrValue, 0)
local function onNodeEvent(event)
if event == "enter" then
    self:doProgress(self.mCurrValue, 0)
end
end
self:registerScriptHandler(onNodeEvent)
end

function ProgressBar:getProgressStr()
    local currVal = tonumber(self.mCurrValue) or 0
    local maxVal = tonumber(self.mMaxValue) or 0
    if self.mShowVnd then
        return FormatRechargeVnd(currVal) .. " / " .. FormatRechargeVnd(maxVal)
    end
    if self.mPercentView == true then
        local percent = maxVal > 0 and math.ceil(currVal / maxVal * 100) or 0
        return string.format("%d%%", percent)
    end
    local currStr, maxStr
    if (currVal >= 100000 or maxVal >= 100000) and type(NumberToBigUnit) == "function" then
        currStr = NumberToBigUnit(currVal)
        maxStr = NumberToBigUnit(maxVal)
    elseif (currVal >= 10000 or maxVal >= 10000) and type(string.formatNumberThousands) == "function" then
        currStr = string.formatNumberThousands(currVal)
        maxStr = string.formatNumberThousands(maxVal)
    else
        currStr = string.format("%.0f", math.floor(currVal))
        maxStr = string.format("%.0f", math.floor(maxVal))
    end
    return currStr .. " / " .. maxStr
end

--[[
-- 设置进度值
-- currValue: 当前进度
-- duration: 进度效果的持续时间
--]]
function ProgressBar:doProgress(currValue, duration)
    local fromProg = 0;
    -- 计算进度条的起始位置和终止位置
    local toProg = 0;
    if self.mMaxValue > 0 then
        fromProg = (self.mCurrValue / self.mMaxValue) * 100
        toProg = (currValue / self.mMaxValue) * 100
    end
    toProg = math.min(100, toProg);
    if toProg < fromProg
        then fromProg = 0
    end
    self.mCurrValue = math.max(0, currValue)

    local function updateLabel()
        if self.mProgressLabel then
            self.mProgressLabel:setString(self:getProgressStr())
        end
    end

    if not self.mProgressTimer then return end
    -- The shim queues actions for a host tick. Apply instant updates here.
    if duration <= 0 then
        self.mProgressTimer:stopAllActions()
        self.mProgressTimer:setPercentage(toProg)
        updateLabel()
    else
        self.mProgressTimer:stopAllActions()
        updateLabel()
        self.mProgressTimer:runAction(cc.Sequence:create({
            cc.ProgressFromTo:create(duration, fromProg, toProg),
            cc.CallFunc:create(updateLabel),
        }))
    end
end

--[[
-- 获取进度条的当前进度值
-- 返回 mCurrValue
]]
function ProgressBar:getCurrValue()
    return self.mCurrValue
end

--[[
-- 设置进度值
-- currValue: 需要设置的当前进度
]]
function ProgressBar:setCurrValue(currValue,noAction)
    self:doProgress(currValue, noAction and 0 or 0.3)
end

--[[
-- 设置最大进度值
-- currMaxValue: 需要设置最大进度值
]]
function ProgressBar:setMaxValue(currMaxValue)
    self.mMaxValue = currMaxValue
    if not tolua.isnull(self.mProgressLabel) then
        local progStr = self:getProgressStr()
        self.mProgressLabel:setString(progStr)
    end
end
--[[
-- 获取进度条的最大值
-- 返回 mMaxValue
]]
function ProgressBar:getMaxValue()
    return self.mMaxValue
end

--function ProgressBar:setAnchorPoint(point)
--    if self.mBgSprite then
--        self.mBgSprite:setAnchorPoint(point)
--    end
--    if self.mProgressTimer then
--        self.mProgressTimer:setAnchorPoint(point)
--    end
--    if self.mProgressLabel then
--        self.mProgressLabel:setAnchorPoint(point)
--    end
--end

return ProgressBar
