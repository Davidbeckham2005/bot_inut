--[[
    文件名：ModalColorLayer
	描述：可设置背景色的模态layer
	创建人：liaoyuangang
	创建时间：2014.03.20
-- ]]

--[[
-- 从ModalColorLayer继承
-- params传入一个表，其中的字段为
{
    color4B = nil,          -- 带透明度的颜色值
    bgImage = "",           -- 背景图片文件名
    bgSize  = cc.size()     -- 背景图片大小,可以默认为图片大小
    bgPos = nil,            -- 背景图的位置, 如果为nil，将放在中间位置
    needDealMargin = false  -- 是否需要处理黑边
    useBgAsParent           -- 是否设背景为父节点
    bgScaleX = nil,         -- X方向的缩放，如果为nil，将使用 minscale
    bgScaleY = nil,         -- Y方向的缩放，如果为nil，将使用 mincale
    title = nil,            -- 标题(可以是程序字，也可以是图片字的文件名)
    titlePos = nil,         -- 标题的位置
    titleColor = nil,       -- 标题的颜色
    closeBtnImage = nil,    -- 关闭按钮图片文件名
    closeBtnPos = nil,      -- 关闭按钮位置
    showPlayerAttrs = nil,  -- 需要显示的玩家属性列表，格式为：{ResourcetypeSub1, ResourcetypeSub2, ...}
    isCloseOnTouch = nil,   -- 是否需要触摸屏幕的任何位置关闭layer
    -- ====== 回到函数 =====
    onCloseCallback = nil,  -- 关闭页面的回到函数, 如果为nil，则只是把layer从parent中移除
    enterAction = nil,     -- 弹窗动作回调函数
}

-- 子类可以访问的对象
     self.mBgSize： 背景图片的大小
     self.mBgSprite： 背景对象
     self.mTitleSprite：图片形式的Title
     self.mTitleLabel： 程序字形式的Title
     self.mCloseButton：关闭按钮
     self.mPlayerAttrNodes： 显示玩家属性的控件列表，格式为：
     {
        [ResourcetypeSub] = {
            sprite = nil,
            label = nil,
        }
        ....
     }
--]]
local ModalColorLayer = class("ModalColorLayer", function(params)
    if not params then params = {} end
    return require("Common.CommonBgLayer").new({
        color4B = params.color4B or cc.c4b(0, 0, 0, 180), --cc.c4b(0x27, 0x2F, 0x42, 125),
        bgSprite = params.bgImage,
        bgSize  = params.bgSize,
        needDealMargin = params.needDealMargin or false,
        useBgAsParent = params.useBgAsParent or params.bgScaleX == params.bgScaleY,
        bgScaleX = params.bgScaleX,
        bgScaleY = params.bgScaleY,
        title = params.title,
        titlePos = params.titlePos,
        titleColor = params.titleColor,
        closeBtnImage = params.closeBtnImage,
        closeBtnPos = params.closeBtnPos,
        showPlayerAttrs = params.showPlayerAttrs,
        returnAction = params.onCloseCallback or function(self)
            self:removeFromParent()
        end,
        isEnterAction = params.isEnterAction,
        enterActionFunc = params.enterActionFunc
    })
end)


-- 构造函数
function ModalColorLayer:ctor(params)
    self.mIsCloseOnTouch = params.isCloseOnTouch
    self.onCloseCallback = params.onCloseCallback
    local function touchBegin(touch, event)
        return self:isVisible()
    end
    local function touchMoved(touch, event)
        -- Todo
    end
    local function touchEnd(touch, event)
        if self.mIsCloseOnTouch then
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    end

    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(touchBegin, cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(touchMoved, cc.Handler.EVENT_TOUCH_MOVED )
    tempListener:registerScriptHandler(touchEnd, cc.Handler.EVENT_TOUCH_ENDED )

    local eventDispatcher = self:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)
end
--- 获取背景图片对象
function ModalColorLayer:getBackgroundSprite()
    return self.mBgSprite
end

return ModalColorLayer
