--[[
文件名：figure
描述：人物对象
创建人：hanye
创建时间：2014.04.03
-- ]]

figure = {}

--创建人物形象
--params.heroModelID 	主将id
--params.figureName 	形象名称（和主将id二选一）
--params.parent 		父节点
--params.position 		坐标
--params.scale 			缩放
--params.zorder 		排序
--params.static 		静态图
--params.clickAction 	触发响应事件(参数@event 触发事件(begin moved ended)
-- 									@x @y 坐标
--									@contains 是否在范围内(仅ended阶段有效)
--                                  @parentNode 父结点)
--params.buttonAction 	按钮事件（通ContrlButton的clickAction）
--params.shadow 		是否有阴影
function figure.createFigure(params)
    require("ComBattle.SkeletonAnimation")
    --创建形象
    local function parseFileName(file)
    local pos = string.find(file,"<")
    if pos then
        return string.sub(file,1 , pos-1)
    end
    return file
end
local node = nil


if params.heroModelID then
    local filename = ConfigFunc:getHeroLargePic(params.heroModelID)
    if filename == "" then
        filename = "hero_quanyecha"
    end

    node = SkeletonAnimation.create({file = parseFileName(filename) , parent = params.parent ,
    position = params.position , scale = params.scale , zorder = params.zorder})
    node.filename = filename
elseif params.figureName then
node = SkeletonAnimation.create({file = parseFileName(params.figureName), parent = params.parent ,
position = params.position , scale = params.scale , zorder = params.zorder})
node.filename = params.figureName
end

-- 设置皮肤
SkeletonAnimation.update({skeleton = node, skin = "skin_01"})

if not node then
    dump(params.figureName)
    dump("------ERROR:创建节点失败，找不到对应的文件-------")
    return nil
end

if node and not params.static then
    SkeletonAnimation.action({skeleton = node, action = "daiji" , loop = true})
end

--是否可以点击
if(params.clickAction) then
--获取包围盒
local function getBoundingBoxInNodeSpace(node)
return node:getBoundingBox()
end
-- 截获点击事件.
local touchLayer = cc.Layer:create()

local listenner = cc.EventListenerTouchOneByOne:create()
listenner:setSwallowTouches(true)

listenner:registerScriptHandler(function(touch, event)
local x, y = touch:getLocation()
local rect = getBoundingBoxInNodeSpace(node)
local point = node:convertToNodeSpace(cc.p(x,y))
if (cc.rectContainsPoint(rect, point)) then
    params.clickAction("begin" ,x ,y ,nil, params.parent)
    return true
end
return false
end,cc.Handler.EVENT_TOUCH_BEGAN )
listenner:registerScriptHandler(function(touch, event)
local x, y = touch:getLocation()
params.clickAction("moved" , x , y, nil, params.parent, touch)
end,cc.Handler.EVENT_TOUCH_MOVED )
listenner:registerScriptHandler(function(touch, event)
local x, y = touch:getLocation()
local rect = getBoundingBoxInNodeSpace(node)
local point = node:convertToNodeSpace(cc.p(x,y))
if (cc.rectContainsPoint(rect, point)) then
    params.clickAction("ended" , x , y , true, params.parent)
else
params.clickAction("ended" , x , y , false, params.parent)
end
end,cc.Handler.EVENT_TOUCH_ENDED )

local eventDispatcher = touchLayer:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(listenner, touchLayer)

touchLayer:setTouchEnabled(true)
node:addChild(touchLayer)

node.setTouch = function(target , value)
touchLayer:setTouchEnabled(value)
end
end

params.scale = params.scale or 1
--按钮响应事件
if (params.buttonAction) then
    local pButton = ui.newButton({
    normalImage = "null.png",
    clickAction = params.buttonAction,
    })
    node:addChild(pButton)
    performWithDelay(pButton , function(time)
    local rect = node:getBoundingBox()
    pButton:setScale9Enabled(true)
    pButton:setContentSize(cc.size(rect.width, rect.height))
    pButton:setPosition(cc.p(rect.x + rect.width/2 ,rect.y + rect.height/2))
end , 0)
node.button = pButton
end

--分割字符串
local function lua_string_split(str, split_char)
local sub_str_tab = {};
while (true) do
    local pos = string.find(str, split_char);
    if (not pos) then
        sub_str_tab[#sub_str_tab + 1] = str;
        break;
    end
    local sub_str = string.sub(str, 1, pos - 1);
    sub_str_tab[#sub_str_tab + 1] = sub_str;
    str = string.sub(str, pos + 1, #str);
end

return sub_str_tab;
end

--阴影显示
if params.shadow == nil then
    params.shadow = true
end
if params.shadow then
    if node.filename ~= "hero_wanyaozhiwang" then
        local shadow = cc.Sprite:create("c_67.png")
        shadow:setPosition(cc.p(0,10))
        node:addChild(shadow , -1)
    end
end
return node
end
