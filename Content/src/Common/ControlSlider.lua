--[[
--    文件名：Common.ControlSlider
--    描述：滑动控制块
--    创建人：饶建华
--    创建时间：2014-04-18 11:29
--]]

local ControlSlider = class("ControlSlider", function()
return cc.Layer:create()
end)

--滑动控制块配置表
local ControlSliderConfig = {}

--默认图片信息配置表
ControlSliderConfig.defaultImage = {
containerImage = "temp_system_008.png",
bgImage = "temp_system_008_0.png",
progressImage = "temp_bar_count_slider.png",
thumbImage = "temp_system_006.png",
}


--- 创建滑动控制块
-- @param params
--[[
-- params.min 最小值(正整数)(可选;默认0)
-- params.max 最大值(正整数)(可选;默认min+10)
-- params.callback 回调[回调参数(value)](可选)
-- params.anchor 锚点(可选)
-- params.posX x坐标(可选)
-- params.posY y坐标(可选)
-- params.curValue 当前滑动控制块值(可选)
-- params.containerImage 容器图片(可选)
-- params.bgImage 背景图(可选)
-- params.progressImage 进度条图(可选)
-- params.thumbImage 中间可托动的滑块图(可选)
--]]
--
function ControlSlider:ctor(params)
    --加载容器图
    self.mContainer = cc.Sprite:create((params and params.containerImage) or ControlSliderConfig.defaultImage.containerImage)
    --获取容器图宽高属性
    local nodeSize = self.mContainer:getContentSize()
    --创建滑动条
    self.mSlidebar = cc.ControlSlider:create((params and params.bgImage) or ControlSliderConfig.defaultImage.bgImage,
    (params and params.progressImage) or ControlSliderConfig.defaultImage.progressImage,
    (params and params.thumbImage) or ControlSliderConfig.defaultImage.thumbImage)
    --设置最小最大值
    self.min = (params and params.min) or 0
    self.min = math.floor(self.min)
    self.max = (params and params.max) or (self.min + 10)
    self.max = math.floor(self.max)
    if self.max <= self.min then
        self.max = self.min + 10
    end
    self.mSlidebar:setMinimumValue(self.min)
    self.mSlidebar:setMaximumValue(self.max + 1)

    --当值被修改的时候回调该函数
    local function valueChanged(_, _)
    --获取当前值
    --注意这里的self是否释放(因为下面将self加入了容器结点，所以self还可以正常使用)
    local value = self:getValue()
    --调用回调
    if params and params.callback then
        params.callback(value)
    end
end

--添加值改变事件处理函数
self.mSlidebar:addHandleOfControlEvent(valueChanged, cc.ControlEventValueChanged)

self.mSlidebar:setAnchorPoint(cc.p(0.5, 0.5))
self.mSlidebar:setPosition(nodeSize.width / 2, nodeSize.height / 2)
self.mContainer:addChild(self.mSlidebar)
if params and params.anchor then
    self.mContainer:setAnchorPoint(params.anchor)
end

if params and params.posX and params.posY then
    self.mContainer:setPosition(cc.p(params.posX, params.posY))
end

if params and params.curValue then
    self:setValue(params.curValue) --设置当前值
end

self:addChild(self.mContainer) --添加到本结点
end

--- 获取滑块值
-- 返回滑块值
function ControlSlider:getValue()
    local value = math.floor(self.mSlidebar:getValue()) --取整
    if value > self.max then
        value = self.max
    end
    return value --返回整数
end

--- 设置滑块值(四舍五入的整数值)
-- @param value 需要设定的值
--
function ControlSlider:setValue(value)
    value = math.floor(value + 0.5)
    if value < self.min then
        value = self.min
    end
    if value > self.max then
        value = self.max
    end
    self.mSlidebar:setValue(value)
end


return ControlSlider
