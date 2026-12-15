--[[
文件名：HeroBreakInforLayer
描述：登陆前公告
创建人：黄涛（大）
创建时间：2014.10.24
-- ]]

local id
local NewAnnouncementLayer = class("HeroBreakInforLayer", function(params)
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "gg_8.png",
closeBtnImage = "",
isCloseOnTouch = true,
onCloseCallback = function(self)
IPlatform:getInstance():closeWebView(id)
self:removeFromParent()
end
}))
end)

function NewAnnouncementLayer:ctor(content)

    local glview = cc.Director:getInstance():getOpenGLView()
    local visibleSize = glview:getFrameSize()
    -- 计算缩放比例
    local scaleX = visibleSize.width / 1136
    local scaleY = visibleSize.height / 640
    local minScale = ((scaleX>scaleY) and scaleY) or scaleX

    local x,y,w,h
    local size = cc.Director:getInstance():getWinSize()

    w = 460 * minScale
    h = 310 * minScale
    x = (568 - 180) * minScale
    y = visibleSize.height / 2 - 130 * minScale



    -- --位置有一点偏移
    -- x = x - bgSize.width * 0.12 * Adapter.MinScale
    -- y = y - bgSize.height * 0.06 * Adapter.MinScale

    local firstContent = (type(content) == "table" and type(content[1]) == "table" and content[1].Content) or ""
    if firstContent ~= "" then
        id = IPlatform:getInstance():openWebView(x, y, w, h, firstContent)
    end


    --点击任意位置关闭
    local tempLabel = ui.newLabel({
    text = TR("点击任意位置关闭..."),
    size = 24,
    font = _FONT_DEFAULT,
    })
    tempLabel:setPosition(cc.p(548, 40))
    self.mBgSprite:addChild(tempLabel)
end

return NewAnnouncementLayer

