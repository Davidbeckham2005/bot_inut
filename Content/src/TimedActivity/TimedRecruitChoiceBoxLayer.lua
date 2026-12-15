--[[
-- 文件名：TimedRecruitChoiceBoxLayer.lua
-- 描述：限时招募神将礼包选择界面
-- 创建人：杨科
-- 创建时间：2015.07.07
--]]

local Ctrl = require("Common.Ctrl")

require("Config.GoodsModel")
require("Config.GoodsOutputRelation")

local TimedRecruitChoiceBoxLayer = class("TimedRecruitChoiceBoxLayer", function()
    return Ctrl.newFrame({
        name       = "TimedRecruitChoiceBoxLayer",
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
function TimedRecruitChoiceBoxLayer:ctor(params)
    self.data               = params.data
    self.recruit            = params.recruit
    self.mCallBack          = params.callBack
    self.mOkCallback        = params.okCallBack
    self.mOnClaimed         = params.onClaimed

    self.mActivityEnumId = params.activityEnumId or (params.data and params.data.ActivityEnumId) or 81
    pcall(function()
        ui.newEffect({
            parent        = self,
            effectName    = "effect_ui_zhaohuanduiwu_zijiang",
            animation     = "texiao",
            position      = cc.p(display.cx, display.cy),
            loop          = false,    -- 是否循环显示
            endRelease    = true,
            scale         = Adapter.MinScale,
            startListener = function()
                playEffect("sound_chouka2.mp3")
            end,
        })
    end)
    self:runAction(cc.Sequence:create(cc.DelayTime:create(0.45), cc.CallFunc:create(function()
        if not tolua.isnull(self) then
            self:createUI(params)
        end
    end)))
end

function TimedRecruitChoiceBoxLayer:createUI(params)
    self.mBgSprite:setPosition(display.cx, display.cy + 10)

    self.mBgSize = cc.size(display.width / Adapter.MinScale, display.height / Adapter.MinScale)
    self.mBgSprite = cc.Node:create()
    self.mBgSprite:setContentSize(self.mBgSize)
    self.mBgSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.mBgSprite:setPosition(display.cx, display.cy)
    self:addChild(self.mBgSprite)
    self.mBgSprite:setScale(Adapter.MinScale)
    
    self.mTitleSprite = ui.newSprite("xshd_58.png")
    self.mTitleSprite:setVisible(false)
    self.mTitleSprite:setScale(1.5)
    self.mBgSprite:addChild(self.mTitleSprite)

    self.mTitleSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.mTitleSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 + 250)
    self.mTitleSprite:runAction(cc.Sequence:create(cc.ScaleTo:create(0.25,0.9),cc.ScaleTo:create(0.15,1)))

    self.mTipNode = cc.Node:create()
    self.mBgSprite:addChild(self.mTipNode)

    local btnOK = ui.newButton{
        text        = TR("确定"),
        normalImage = "c_7.png",
        position    = cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 250),
        scale       = 0.85,
        clickAction = function()
            if self.mOkCallback then
                self.mOkCallback(self.mSeletedID)
                return
            end

            if not self.mSeletedID then
                return ui.showFlashView{parent = self, text = TR("请选择您喜爱的神将")}
            end
            self:requestDrawGoldHero(self.mSeletedID)
        end,
    }
    self.mBgSprite:addChild(btnOK)

    self.mCardNode = self:createHeroHead(params.outid)
    self.mCardNode:setAnchorPoint(cc.p(0.5, 0.5))
    self.mCardNode:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 140)
    self.mBgSprite:addChild(self.mCardNode)
end

function TimedRecruitChoiceBoxLayer:createHeroHead(outid)
    local outGoodsModel = GoodsModel.items[outid]
    local goodsOutputRelation = GoodsOutputRelation.items[outGoodsModel.goodsOutputOddsCode]
    if HeroModel.items[goodsOutputRelation[1].outputModelID].quality >= 18 then
        self.mTitleSprite:setVisible(true)
    end

    local outputModelIds = {}
    for _, v in pairs(goodsOutputRelation) do
        table.insert(outputModelIds, {
            resourceTypeSub = v.outputTypeID,
            modelId = v.outputModelID,
            num = v.outputNum,
            cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder}
        })
    end

    -- 卡牌占位大小
    local cardSize = cc.size(150, 130)

    local node = cc.Node:create()
    node:setContentSize(cardSize.width * #outputModelIds, cardSize.height)

    local centerPoint = cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 30)
    local offsetX = 200
    local centerScale = 0.65
    local normalScale = 0.5
    local centerIdx = math.floor((#outputModelIds + 1) / 2)

    local function swapIdxToCenter( tempTab,idx )
        local tempV = tempTab[centerIdx]
        tempTab[centerIdx] = tempTab[idx]
        tempTab[idx] = tempV
    end

    local tempTab = clone(outputModelIds)
    swapIdxToCenter(tempTab,1)

    local figureList = {}
    for idx, cardData in ipairs(tempTab) do
        local endPoint = cc.p(centerPoint.x + (idx - centerIdx) * offsetX,centerPoint.y)
        local startPoint = cc.p(0,0)
        local delay = 0
        if idx < centerIdx then -- left
            delay = 0.25
            startPoint = cc.p(-200,endPoint.y)
        elseif idx > centerIdx then -- right
            startPoint = cc.p(self.mBgSize.width + 200,endPoint.y)
            delay = 0.5
        else 
            startPoint = cc.p(centerPoint.x,display.height)
            delay = 0
        end

        local figureNode = figure.createFigure({
            heroModelID = cardData.modelId,
            parent      = self.mBgSprite,
            position    = startPoint,
            scale       = (idx == centerIdx and centerScale or normalScale),
            zorder      = 5,
            buttonAction = function ( ... ) 
                require("Common.Ctrl").showItemInfo({
                    type = ResourcetypeSub.eHero,
                    id   = cardData.modelId,
                })
            end
        })
        table.insert(figureList,{modelId = cardData.modelId,node = figureNode})

        local func
        if idx == centerIdx then
            func = function ( ... )
                local effect = ui.newEffect({
                    parent     = self.mBgSprite,
                    effectName = "effect_ui_xuanzhong",
                    animation  = "hou",
                    position   = centerPoint,
                    loop       = true,
                    scale      = Adapter.MinScale,
                })
                effect:setLocalZOrder(4)

                effect = ui.newEffect({
                    parent     = self.mBgSprite,
                    effectName = "effect_ui_xuanzhong",
                    animation  = "qian",
                    position   = centerPoint,
                    loop       = true,
                    scale      = Adapter.MinScale,
                })
                effect:setLocalZOrder(6)
            end
        end

        local action
        if func then
            action = cc.Sequence:create(
                cc.DelayTime:create(delay),
                cc.EaseExponentialIn:create(cc.MoveTo:create(0.25,endPoint)),
                cc.CallFunc:create(function ( ... )
                    func()
                end))
        else
            action = cc.Sequence:create(
                cc.DelayTime:create(delay),
                cc.EaseExponentialIn:create(cc.MoveTo:create(0.25,endPoint)))
        end
        figureNode:runAction(action)
    end

    local function setCenterFigure( heroModelID )
        for i,v in ipairs(figureList) do
            if v.modelId == heroModelID then
                swapIdxToCenter(figureList,i)
                break
            end
        end
        
        for i,v in ipairs(figureList) do
            if v.modelId == heroModelID then
                v.node:runAction(cc.ScaleTo:create(0.25,centerScale))
                v.node:runAction(cc.MoveTo:create(0.25,centerPoint))
            else
                v.node:runAction(cc.ScaleTo:create(0.25,normalScale))
                v.node:runAction(cc.MoveTo:create(0.25,cc.p(centerPoint.x + (i - centerIdx) * offsetX,centerPoint.y)))
            end
        end
    end

    local curSoundId
    local function playHeroStaySound( ... )
        if self.mSeletedID then
            local staySound = HeroModel.items[self.mSeletedID].staySound
            if staySound ~= "" then
                if curSoundId then
                    stopEffect(curSoundId)
                end
                curSoundId = playEffect(string.format("%s.mp3",staySound))
            end
        end
    end

    -- 光标
    local cursorSprite = ui.newSprite("c_34.png")
    cursorSprite:setPosition(cc.p(0, -9999))
    cursorSprite:setScale(0)
    node:addChild(cursorSprite, 2)

    --- 创建卡牌
    local card = {}
    local xPos = cardSize.width / 2
    local xOffset = cardSize.width

    for idx, cardData in ipairs(outputModelIds) do
        local posX = xPos  -- 闭包问题
        cardData.isTouch = true
        cardData.cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eHeroRace}
        cardData.callFunc = function()
            if self.mSeletedID and self.mSeletedID == cardData.modelId then
                return
            end

            cursorSprite:setPosition(posX, 65)
            setCenterFigure(cardData.modelId)
            self.mSeletedID = cardData.modelId
            playHeroStaySound()
        end

        local cardNode = createCardNode(cardData)
        cardNode:setScale(0)
        table.insert(card, cardNode)

        cardNode:runAction(cc.Sequence:create(
            cc.DelayTime:create(idx * 0.25),
            cc.ScaleTo:create(0.15,1)))

        cardNode:setPosition(xPos, 65)
        xPos = xPos + xOffset
        node:addChild(cardNode)

        if not self.mSeletedID then
            self.mSeletedID = cardData.modelId
            cursorSprite:setPosition(cc.p(posX,65))
            cursorSprite:runAction(cc.Sequence:create(
                cc.DelayTime:create(idx * 0.25),
                cc.ScaleTo:create(0.15,1)))
            playHeroStaySound()
        end
    end
    node.card = card

    return node
end

--------[[网络相关]]-----
--- 请求领取抽到的神将选择包
function TimedRecruitChoiceBoxLayer:requestDrawGoldHero(heroID)
    LoadingWait:begin(self)
    local actId = self.mActivityEnumId or (self.data and self.data.ActivityEnumId) or 81
    HttpRequest("TimedRecruitInfo", "DrawGoldHero", {heroID, actId}, function(result)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if result and result.Status == 0 then
            self:handleDrawGoldHero(true, result.Value, self.mCallBack)
        else
            if self.data then self.data["DrawGoldHero"] = 1 end
            if self.mOnClaimed then pcall(self.mOnClaimed) end
            self:removeFromParent()
        end
    end)
end

function TimedRecruitChoiceBoxLayer:handleDrawGoldHero(ok, content, callBack)
    if not ok then return end
    
    if self.data then
        self.data["DrawGoldHero"] = 1
    end

    local claimedHero = nil
    if type(content) == "table" and type(content.BaseGetGameResourceList) == "table" then
        for _, grp in ipairs(content.BaseGetGameResourceList) do
            if type(grp) == "table" and type(grp.Hero) == "table" and grp.Hero[1] then
                claimedHero = grp.Hero[1]
                break
            end
        end
    end

    local handledInSlot = false
    if self.mOnClaimed then
        local okCb, res = pcall(self.mOnClaimed, claimedHero, content)
        if okCb and res == true then
            handledInSlot = true
        end
    end

    self:removeFromParent()

    if not handledInSlot then
        Ctrl.showRewardList(content, callBack)
    end
end

return TimedRecruitChoiceBoxLayer
