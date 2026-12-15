--[[
    文件名：HeroBreakInforLayer
	描述：武将突破后的展示界面
	创建人：黄涛（大）
	创建时间：2014.10.24
-- ]]

require("Config.HeroTalRelation")
require("Config.TalModel")
require("Config.HeroModel")

local HeroBreakInforLayer = class("HeroBreakInforLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = params.type == HeroEnhance.eBreakthrough  and "rw_7.png" or "rw_9.png",
        closeBtnImage   = "",
        isCloseOnTouch  = true,
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
end)
--[[
--params
--{
  type:数据的类型 HeroEnhance（{
      eUpdate = 1,--升级
      eBreakthrough = 2,--突破
      eRebirth = 3

  }）
  modelID,模型ID
  oldAttr,老的数据
  newAttr,新数据
  onCloseCallback，回调函数
  contentText :显示的文字 ()
   }
-- ]]
function HeroBreakInforLayer:ctor(params)
    self.onCloseCallback = params.onCloseCallback
    local oldAttr        = params.oldAttr
    local newAttr        = params.newAttr
    local modelID        = params.modelID
    local type           = params.type
    local heroId         = params.Id
    local oldFAP         = params.oldFAP
    local contentText    = params.contentText or ""
    local hero           = params.hero or {}
    
    local isFight        = false
    local newFAP         = 0

    --判断该武将是否为上阵武将
    local a,b = NetworkResData:heroInFormation(heroId)
    if a == true and b == false then
        isFight = true
        --阵容卡槽信息
        local formationInfo = NetworkResData:getFormationInfo().SlotInfos
        for i, v1 in pairs(formationInfo) do
            if v1.HeroId == heroId then
                newFAP = v1.FAP
                break
            end
        end
    end

    local effect = {
        [HeroEnhance.eUpdate] = {
            name      = "effect_ui_renwuqianghua_beijingguang",
            animation = nil,
        },
        [HeroEnhance.eBreakthrough] = {
            name      = "effect_ui_renwutupo_beijingguang",
            animation = "guang",
        },
        [HeroEnhance.eRebirth] = {
            name      = "effect_ui_renwutupo_beijingguang",
            animation = "guang",
        },
        [HeroEnhance.eDemon] = {
            name      = "effect_ui_renwutupo_beijingguang",
            animation = "guang",
        },
        [HeroEnhance.eShenHong] = {
            name      = "effect_ui_renwutupo_beijingguang",
            animation = "guang",
        },
    }

    --发光体
    ui.newEffect({
        parent      = self.mBgSprite,
        effectName  = effect[type].name,
        animation   = effect[type].animation,
        position    = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.69),
        loop        = true,
        endRelease  = true,
    })

    local system = cc.ParticleSystemQuad:create("tupo_start.plist")
    if system then
        system:setPosition(self.mBgSize.width * 0.5, self.mBgSize.height * 0.69)
        self.mBgSprite:addChild(system)
    end

    --武将
    local figureNode = cc.Node:create()
    self.mBgSprite:addChild(figureNode)

    -- 主角时装
    local heroModel = HeroModel.items[modelID]
    local figureName = heroModel.largePic
    -- 判断是不是上阵主角
    if heroId and IdIsValid(heroId) and NetworkResData:getMainSlotInfo().HeroId == heroId then
        local tempFashionModelId = NetworkResData:getPlayerInfo().FashionModelId
        if ModelIdIsValid(tempFashionModelId) then
            local fashionModel = FashionModel.items[tempFashionModelId]
            if fashionModel then
                figureName = fashionModel.actionPic
            end
        end
    end

    -- 神将时装
    if hero and hero.DemonFashionModelId and ModelIdIsValid(hero.DemonFashionModelId) then
        local tempDemonFashionModel = DemonFashionModel.items[hero.DemonFashionModelId]
        if tempDemonFashionModel then
            figureName = tempDemonFashionModel.actionPic
        end
    end

    figureNode.figure = figure.createFigure({
        figureName  = figureName,
        parent      = figureNode,
        position    = cc.p(0, 0),
        scale       = 0.7,
    })
    figureNode:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.45))

    if type == HeroEnhance.eRebirth then
        local contentText = ui.newLabel({
            text        = contentText,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
            color       = ColorList.ccGreen
        })
        contentText:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.1))
        self.mBgSprite:addChild(contentText )

        self:createRebirthInfo(oldAttr, newAttr)
    elseif type == HeroEnhance.eDemon then
        self:createRebirthInfo(oldAttr, newAttr)
    elseif type == HeroEnhance.eShenHong then
        self:createShenHongInfo(hero)
    else
        if isFight == true then
            self:createFightInfor(oldAttr, newAttr, modelID, type, oldFAP, newFAP)
        else
            self:createInfor(oldAttr, newAttr, modelID, type)
        end
    end
end

function HeroBreakInforLayer:createShenHongInfo(hero)
    local upRedStep = hero and hero.UpRedStep or 0
    local stepCfg   = UpRedModel.items[upRedStep]
    local buffIds   = stepCfg and stepCfg.talID or ""
    local intro     = nil
    if upRedStep >= 7 then
        intro = "Tăng tư chất Nhân Vật Chính lên 18 (Tướng Đỏ)!"
    elseif type(buffIds) == "string" and #buffIds > 0 then
        local buffId = tonumber(string.split(buffIds, ",")[1])
        intro = buffId and TalModel.items[buffId] and TalModel.items[buffId].intro or nil
    end

    if intro and string.len(intro)~=0 then
        local textStr = (upRedStep >= 7) and intro or string.format(TR("激活天赋：%s"), intro)
        local inforLable = ui.newLabel({
            text        = textStr,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
            color       = ColorList.ccWhite
        })
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.3))
        self.mBgSprite:addChild(inforLable)
    end
end

function HeroBreakInforLayer:createRebirthInfo( oldAttr, newAttr )
    local attrInfo = {
        {
            key       = "RebornId",
            formatStr = TR("#00FF00%d#FFFFFF转#00FF00%d#FFFFFF阶"),
            positionY = self.mBgSize.height * 0.3,
        },
        {
            key       = "FAP",
            formatStr = TR("战斗力:#00FF00%d"),
            positionY = self.mBgSize.height * 0.2,
        }
    }
    
    local function createAttrChange( left,right,pointY )
        local pointX = {self.mBgSize.width * 0.3,self.mBgSize.width * 0.7}
        for i,v in ipairs({left, right}) do
            local tempLabel = ui.newLabel({
                text        = v,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 26,
            })
            tempLabel:setPosition(cc.p(pointX[i],pointY))
            self.mBgSprite:addChild(tempLabel)
        end

        local arrowSprite = ui.newSprite("c_29.png")
        arrowSprite:setScaleY(0.8)
        arrowSprite:setPosition(cc.p(self.mBgSize.width * 0.5,pointY))
        self.mBgSprite:addChild(arrowSprite)
    end

    for i,v in ipairs(attrInfo) do
        local left = oldAttr[v.key]
        local right = newAttr[v.key]
        if left and right then
            if v.key == "RebornId" then
                local leftModel = RebornLvModel.items[left]
                local leftStr = string.format(v.formatStr, leftModel.rebornNum, leftModel.step)

                local rightModel = RebornLvModel.items[right]
                local rightStr = string.format(v.formatStr, rightModel.rebornNum, rightModel.step)

                createAttrChange(leftStr, rightStr, v.positionY)
            elseif v.key == "FAP" then
                createAttrChange(string.format(v.formatStr,left), string.format(v.formatStr,right), v.positionY)
            end
        end
    end
end

function HeroBreakInforLayer:createInfor(oldAttr, newAttr, modelID, type)
    local titleList
    if type == HeroEnhance.eUpdate then
        titleList = {TR("强化等级"),TR("攻击"), TR("血量"), TR("防御")}
    elseif  type == HeroEnhance.eBreakthrough then
        titleList = {TR("突破等级"), TR("先手"), TR("攻击"), TR("血量"), TR("防御")}
    end

    for i ,v in pairs(titleList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
            color       = ColorList.ccWhite
        })
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.21, self.mBgSize.height * (0.4 - (i-1) * 0.07)))
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(inforLable)
    end

    --foromList
    local fromList = {}
    table.insert(fromList, oldAttr.Lv)
    if type == HeroEnhance.eBreakthrough then
        table.insert(fromList, oldAttr.FSP)
    end
    table.insert(fromList, oldAttr.AP)
    table.insert(fromList, oldAttr.HP)
    table.insert(fromList, oldAttr.DEF)

    for i ,v in pairs(fromList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
            color       = ColorList.ccWhite
        })
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.4, self.mBgSize.height * (0.4 - (i-1) * 0.07)))
        self.mBgSprite:addChild(inforLable)
    end

    --toList
    local toList = {}
    table.insert(toList, newAttr.Lv)
    if type == HeroEnhance.eBreakthrough then
        table.insert(toList, newAttr.FSP)
    end
    table.insert(toList, newAttr.AP)
    table.insert(toList, newAttr.HP)
    table.insert(toList, newAttr.DEF)

    --刷新的lable
    local lableList = {}
    for i ,v in pairs(fromList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
            color       = ColorList.ccGreen
        })
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.6, self.mBgSize.height * (0.4 - (i-1) * 0.07)))
        self.mBgSprite:addChild(inforLable)

        table.insert(lableList, inforLable)
    end

    for i = 1, #toList do
        --创建剪头
        local arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(self.mBgSize.width * 0.55, self.mBgSize.height * (0.4 - (i - 1)* 0.07 )))
        arrawSprite:setScale(0.6)
        self.mBgSprite:addChild(arrawSprite)

        --创建向上箭头
        local arrawVSprite = cc.Sprite:create("c_91.png")
        arrawVSprite:setPosition(cc.p(self.mBgSize.width * 0.78, self.mBgSize.height * (0.4 - (i - 1)* 0.07 )))
        self.mBgSprite:addChild(arrawVSprite)
    end

    --领悟天赋
    if type == HeroEnhance.eBreakthrough then
        if HeroTalRelation.items[modelID] and HeroTalRelation.items[modelID][newAttr.Lv] then
            if HeroModel.items[modelID] and HeroModel.items[modelID].specialType == 255 then
                local string = TalModel.items[HeroTalRelation.items[modelID][newAttr.Lv].TALModelID].intro
                local inbornLable = ui.newLabel({
                    text        = string,
                    size        = 32,
                    needOutLine = true,
                    font        = _FONT_PANGWA,
                    color       = ColorList.ccPurple,
                })
                inbornLable:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.06))
                self.mBgSprite:addChild(inbornLable)
            end
        end
    end

    local time, duration, stepAccum = 0.0, 0.7, 0.0
    lableList[1]:scheduleUpdateWithPriorityLua(function(delta)
        time = time + delta
        if time >= duration then
            for i ,v in pairs(lableList) do
                v:setString(toList[i])
                if i == #lableList then
                    lableList[1]:unscheduleUpdate()
                end
                v:stopAllActions()
            end
        else
            stepAccum = stepAccum + delta
            if stepAccum < 0.065 then return end
            stepAccum = 0.0
            for i ,v in pairs(lableList) do
                local tween = fromList[i] + (toList[i] - fromList[i]) * (time / duration)
                v:setString(math.ceil(tween))
            end
        end
    end, 0)
end

function HeroBreakInforLayer:createFightInfor(oldAttr, newAttr, modelID, type, oldFAP, newFAP)
    local titleList = {TR("战斗力")}
    for i ,v in pairs(titleList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 26,
            needOutLine = true,
            color       = ColorList.ccWhite
        })
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.21, self.mBgSize.height * (0.35 - (i-1) * 0.07)))
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(inforLable)
    end
    --foromList
    local fromList = {}
    table.insert(fromList, oldFAP)

    for i ,v in pairs(fromList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
            color       = ColorList.ccWhite
        })
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.4, self.mBgSize.height * (0.35 - (i-1) * 0.07)))
        self.mBgSprite:addChild(inforLable)
    end
    --toList
    local toList = {}
    table.insert(toList, newFAP)

    --刷新的lable
    local lableList = {}
    for i ,v in pairs(fromList) do
        local inforLable = ui.newLabel({
            text        = v,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
            color       = ColorList.ccGreen
        })
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setPosition(cc.p(self.mBgSize.width * 0.6, self.mBgSize.height * (0.35 - (i-1) * 0.07)))
        self.mBgSprite:addChild(inforLable)

        table.insert(lableList, inforLable)
    end

    for i = 1, #toList do
        --创建剪头
        local arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(self.mBgSize.width * 0.55, self.mBgSize.height * (0.35 - (i - 1)* 0.07 )))
        arrawSprite:setScale(0.6)
        self.mBgSprite:addChild(arrawSprite)

        --创建向上箭头
        local arrawVSprite = cc.Sprite:create("c_91.png")
        arrawVSprite:setPosition(cc.p(self.mBgSize.width * 0.78, self.mBgSize.height * (0.35 - (i - 1)* 0.07 )))
        self.mBgSprite:addChild(arrawVSprite)
    end

    --领悟天赋
    local tempHeroModel = HeroModel.items[modelID]
    local tempHeroTalModel = HeroTalRelation.items[modelID]
    tempHeroTalModel = tempHeroTalModel and tempHeroTalModel[newAttr.Lv]
    if tempHeroModel and tempHeroTalModel then
        -- 领悟天赋的提示文字
        local tempStr = TalModel.items[tempHeroTalModel.TALModelID].intro
        local inbornLable = ui.newLabel({
            text        = tempStr,
            size        = 30,
            needOutLine = true,
            color       = ColorList.ccPurple,
            font        = _FONT_TITLE
        })
        inbornLable:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.25))
        self.mBgSprite:addChild(inbornLable)

        -- 妖化已开启的提示文字
        if tempHeroModel.quality >= 15 then
            local tempDemonModel = DemonModel and DemonModel.items and DemonModel.items[tempHeroModel.valueLv]
            if tempDemonModel and tempDemonModel[0] and tempDemonModel[0].needHeroStep == newAttr.Lv then
                local canDemonLabel = ui.newLabel({
                    text        = TR("妖化已开启!"),
                    font        = _FONT_PANGWA,
                    needOutLine = true,
                    color       = ColorList.ccGreen,
                    size        = 28,
                })
                canDemonLabel:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.15))
                self.mBgSprite:addChild(canDemonLabel)
            end
        end
    end

    local time, duration, stepAccum = 0.0, 0.7, 0.0
    lableList[1]:scheduleUpdateWithPriorityLua(function(delta)
        if tolua.isnull(lableList[1]) then return end
        time = time + delta
        if time >= duration then
            for i ,v in pairs(lableList) do
                if not tolua.isnull(v) then
                    v:setString(toList[i])
                    v:stopAllActions()
                end
                if i == #lableList and not tolua.isnull(lableList[1]) then
                    lableList[1]:unscheduleUpdate()
                end
            end
        else
            stepAccum = stepAccum + delta
            if stepAccum < 0.065 then return end
            stepAccum = 0.0
            for i ,v in pairs(lableList) do
                if not tolua.isnull(v) then
                    local tween = fromList[i] + (toList[i] - fromList[i]) * (time / duration)
                    v:setString(math.ceil(tween))
                end
            end
        end
    end, 0)
end

return HeroBreakInforLayer