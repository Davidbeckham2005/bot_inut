

local ShowRedBagLayer = class("HeroBreakInforLayer", function(params)
return display.newLayer(cc.c4b(0,0,0,128))
end)

function ShowRedBagLayer:ctor(isWin)

    self:setContentSize(cc.size(1136, 640))
    self:ignoreAnchorPointForPosition(false)
    self:setAnchorPoint(cc.p(0.5, 0.5))
    self:setPosition(cc.p(display.cx, display.cy))
    self:setScale(Adapter.MinScale)

    ui.registerSwallowTouch({node = self,endedEvent = function()
    self:removeFromParent()
end})


local effect = ui.newEffect({
parent = self,
effectName = "effect_ui_hongbao",
position = cc.p(566, 493),
loop = false,
endRelease = true,
completeListener =  function()
self:createInfor(isWin)
end
})


end

function ShowRedBagLayer:createInfor(isWin)
    local redBag = ui.newSprite("wxhb_21.png")
    redBag:setPosition(cc.p(568, 420))
    self:addChild(redBag)

    --底框
    local dikuang = ui.newSprite("wxhb_19.png")
    dikuang:setPosition(cc.p(568, 200))
    self:addChild(dikuang)

    local tempLabel = ui.newLabel({
    text = isWin and TR("抢到啦") or TR("抢完了"),
    size = 32,
    color = ColorList.ccRed,
    })
    tempLabel:setPosition(cc.p(115, 30))
    dikuang:addChild(tempLabel)

    local text = isWin and TR("恭喜你抢到红包啦，微信兑换码已经发到游戏的邮箱里面。快拿着兑换码到微信公众号去领取微信红包吧!") or TR("好可惜，红包已经被抢完啦。下次一定要眼疾手快哦!")

    local tempLabel = ui.newLabel({
    text = text,
    size = 28,
    color = ColorList.ccGold,
    font = _FONT_DEFAULT,
    dimensions = cc.size(520, 0),
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 1))
    tempLabel:setPosition(cc.p(568, 140))
    self:addChild(tempLabel)

end

return ShowRedBagLayer
