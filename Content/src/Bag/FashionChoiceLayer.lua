--[[
-- 文件名：FashionChoiceLayer.lua
-- 描述：限时招募神将礼包选择界面
-- 创建人：杨科
-- 创建时间：2016.01.27
--]]

local Ctrl = require("Common.Ctrl")

require("Config.GoodsModel")
require("Config.GoodsOutputRelation")

local FashionChoiceLayer = class("FashionChoiceLayer", function()
    return Ctrl.newFrame({
        name       = "FashionChoiceLayer",
        background = "zdjs_5.png",
        modalMask  = true,
        closeImage = "",
    })
end)


--[[
params:
{
    outid,
    selectedCallback,
}
--]]
function FashionChoiceLayer:ctor(params)
    self:createUI(params)

    self.mBgSprite:setScale(0.6 * Adapter.MinScale)
    self.mBgSprite:runAction(cc.EaseElasticOut:create(cc.ScaleTo:create(0.5, 1.0 * Adapter.MinScale)))
end

function FashionChoiceLayer:createUI(params)
    self.mBgSprite:setPosition(display.cx, display.cy + 10)

    self.__bgSprite = self.mBgSprite

    self.mBgSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
    self.mBgSprite = cc.Node:create()
    self.mBgSprite:setContentSize(self.mBgSize)
    self.mBgSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.mBgSprite:setPosition(display.cx, display.cy)
    self:addChild(self.mBgSprite)
    self.mBgSprite:setScale(Adapter.MinScale)
    -- Adapter.AbsScale(self.mBgSprite, Adapter.MinScale, Adapter.MinScale)

    -- local effect = ui.newEffect({
    --     parent = self.mBgSprite,
    --     effectName = "effect_ui_zhandoushengli",
    --     animation = "xunzhuan",
    --     position = cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 + 200),
    --     loop = true,
    --     endRelease = false
    -- })

    self.mTitleSprite = ui.newSprite("sz_49.png")
    self.mBgSprite:addChild(self.mTitleSprite)
    self.mTitleSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.mTitleSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 + 180)

    self.mTipNode = cc.Node:create()
    self.mBgSprite:addChild(self.mTipNode)
    local tipLabel = ui.newLabel{
        text       = TR("喜欢哪套时装，"),
        x          = self.mBgSize.width / 2,
        y          = self.mBgSize.height / 2 + 100,
        needShadow = true,
    }
    self.mTipNode:addChild(tipLabel)

    local tipLabel = ui.newLabel{
        text       = TR("就点击选中他的头像，然后点击确定就可以了"),
        x          = self.mBgSize.width / 2,
        y          = self.mBgSize.height / 2 + 70,
        needShadow = true,
    }
    self.mTipNode:addChild(tipLabel)

    local btnOK = ui.newButton{
        text        = TR("确定"),
        normalImage = "c_7.png",
        position    = cc.p(self.mBgSize.width / 2 + 120, self.mBgSize.height / 2 - 220),
        clickAction = function()
            if not self.mSeletedID then
                return ui.showFlashView{parent = self, text = TR("请选择您喜爱的时装")}
            end
            params.selectedCallback(self, self.mSeletedID)
        end,
    }
    self.mBgSprite:addChild(btnOK)

    local btnOK = ui.newButton{
        text        = TR("取消"),
        normalImage = "c_7.png",
        position    = cc.p(self.mBgSize.width / 2 - 120, self.mBgSize.height / 2 - 220),
        clickAction = function()
            params.selectedCallback(self)
        end,
    }
    self.mBgSprite:addChild(btnOK)

    self.mCardNode = self:createHeroHead(params.outid)
    self.mCardNode:setAnchorPoint(cc.p(0.5, 0.5))
    self.mCardNode:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 50)
    self.mBgSprite:addChild(self.mCardNode)
end

function FashionChoiceLayer:createHeroHead(outid)
    print(outid)
    local outGoodsModel = GoodsModel.items[outid]
    local goodsOutputRelation = GoodsOutputRelation.items[outGoodsModel.goodsOutputOddsCode]
    local outputModelIds = {}
    for _, v in pairs(goodsOutputRelation) do
        table.insert(outputModelIds, {resourceTypeSub = v.outputTypeID,
                                      modelId = v.outputModelID,
                                      num = v.outputNum,
                                      cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder}
                                    })
    end

    -- 卡牌占位大小
    local cardSize = cc.size(150, 130)

    local node = cc.Node:create()
    node:setContentSize(cardSize.width * #outputModelIds, cardSize.height)

    -- 光标
    local cursorSprite = ui.newSprite("c_34.png")
    cursorSprite:setPosition(0, -99999999)
    node:addChild(cursorSprite, 2)

    --- 创建卡牌
    local card = {}
    local xPos = cardSize.width / 2
    local xOffset = cardSize.width
    for idx, cardData in ipairs(outputModelIds) do
        cardData.isTouch = true

        local posX = xPos  -- 闭包问题
        cardData.callFunc = function()
            cursorSprite:setPosition(posX, 65)
            self:setSelected(cardData)
        end
        local cardNode = createCardNode(cardData)
        table.insert(card, cardNode)

        cardNode:setPosition(xPos, 65)
        xPos = xPos + xOffset
        node:addChild(cardNode)
    end
    node.card = card

    return node
end

function FashionChoiceLayer:setSelected(cardData)
    if self.mTipNode then
        self.mTipNode:removeFromParent()
        self.mTipNode = nil
    end
    if self.mSeletedID and self.mSeletedID == cardData.modelId then
        return
    end

    local delta = 0.4

    -- 第一次选择
    if not self.mSeletedID then
        self.mCardNode:runAction(cc.MoveBy:create(delta, cc.p(0, -50)))
        self.mTitleSprite:runAction(cc.MoveBy:create(delta, cc.p(0, 50)))
    end

    if self.mHeroAni then
        local heroAni = self.mHeroAni
        self.mHeroAni = nil

        if heroAni._heroSoundId then
            stopEffect(heroAni._heroSoundId)
        end
        heroAni:runAction(cc.Sequence:create(
            cc.JumpTo:create(delta, cc.p(self.mBgSize.width + 200, self.mBgSize.height / 2 - 30), 160, 1),
            cc.CallFunc:create(function()
                heroAni:removeFromParent()
            end)
        ))
    end

    local heroAni = cc.Node:create()
    heroAni:setPosition(-200, self.mBgSize.height / 2)
    self.mBgSprite:addChild(heroAni)

    local card = require("Common.CardNode").new({
        isBigCard      = true,
        isTouchEnabled = false,
    })
    card:setScale(0.7)
    card:setPosition(0, 90)
    card:setHeroFashion({HeroFashionModelId = cardData.modelId, Num = 1},{})
    heroAni:addChild(card)

    require("Config.HeroModel")
    local tempModel = HeroModel.items[cardData.modelId]
    if tempModel then
        if tempModel.staySound and tempModel.staySound ~= "" then
            local tempStr = string.format("%s.mp3", tempModel.staySound)
            heroAni._heroSoundId = playEffect(tempStr)
        end
        -- 显示音效对应的文字和文字背景
        if tempModel.chatText and tempModel.chatText ~= "" then
            -- 气泡框
            heroAni._talkingBgSprite = cc.Sprite:create("dw_15.png")
            heroAni._talkingBgSprite:setAnchorPoint(cc.p(0, 0))
            heroAni._talkingBgSprite:setScale(1.5)
            heroAni._talkingBgSprite:setPosition(80, 150)
            heroAni:addChild(heroAni._talkingBgSprite, 16)

            -- 内容
            local tempSize = ui.getImageSize("dw_15.png")
            heroAni._talkingLabel = ui.newLabel({
                text       = "",
                font       = _FONT_DEFAULT,
                size       = 18,
                color      = ColorList.ccBlack,
                align      = ui.TEXT_ALIGN_LEFT,
                valign     = ui.TEXT_VALIGN_CENTER,
                dimensions = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
            })
            heroAni._talkingLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
            heroAni._talkingLabel:setString("    " .. tempModel.chatText)
            heroAni._talkingBgSprite:addChild(heroAni._talkingLabel)

            heroAni._talkingBgSprite:stopAllActions()
            heroAni._talkingBgSprite:setOpacity(255)
            heroAni._talkingBgSprite:setScale(0.1)
            local array = {
                cc.Show:create(),
                cc.ScaleTo:create(0.2, 1.2),
                cc.ScaleTo:create(0.1, 0.8),
                cc.ScaleTo:create(0.1, 1),
                cc.DelayTime:create(2),
                cc.FadeOut:create(0.5),
                cc.Hide:create(),
            }
            heroAni._talkingBgSprite:runAction(cc.Sequence:create(array))
        end
    end

    heroAni:runAction(cc.JumpTo:create(delta, cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 30), 160, 1))
    self.mHeroAni = heroAni

    self.mSeletedID = cardData.modelId
end

return FashionChoiceLayer
