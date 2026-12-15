--[[
    文件名：RebirthDashiLayer
	描述：  转生大师
	创建人：黄涛
	创建时间：2014.09.25
-- ]]


local RebirthDashiLayer = class("HeroInforLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_64.png",
        closeBtnImage = "c_15.png",
--        title = "zsx_20.png"
    }))
end)

--self.mBgSprite为背景图片

function RebirthDashiLayer:ctor()
    self.mBgSize = self.mBgSprite:getContentSize()
    local title = cc.Sprite:create("zsx_20.png")
    self.mBgSprite:addChild(title)
    title:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.92))


    local formation = NetworkResData:getFormationInfo(true).SlotInfos

    self.mCurrentLv = NetworkResData:getRebornLv()

    for i, v in ipairs(formation) do
        local heroStep = 0

        local hero = NetworkResData:getHero(v.HeroId)
        if hero then
            if hero.RebornId and RebornLvModel.items[hero.RebornId] then
                heroStep = RebornLvModel.items[hero.RebornId].rebornNum or 0
            end

            local bgCell = ui.newScale9Sprite("c_82.png")
            bgCell:setContentSize(cc.size(250, 100))
            bgCell:setPosition(cc.p(195 + (i + 1) % 2 * 265, 500 - math.floor((i - 1) / 2) * 105))
            self.mBgSprite:addChild(bgCell)


            local cradNode = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, modelId = v.HeroModelId, cardShowAttrs = {CardShowAttr.eBorder}})
            cradNode:setPosition(cc.p(50, 50))
            bgCell:addChild(cradNode)

            --创建名字
            local heroModel = HeroModel.items[v.HeroModelId]
            local nameText = heroModel.name
            if heroModel.specialType == 255 then
                nameText = NetworkResData:getPlayerInfo(false).PlayerName
            end

            local nameLabel = ui.newLabel({
                text = nameText,
                font = _FONT_PANGWA,
                color = GetColorByQuality(heroModel.quality, 1,true),
                size = 24,
            })
            nameLabel:setAnchorPoint(cc.p(0, 0.5))
            nameLabel:setPosition(cc.p(105, 75))
            bgCell:addChild(nameLabel)

            --进度条
            local progress = require("Common.ProgressBar").new({
                barImage = "c_62.png",
                bgImage = "c_61.png",
                currValue = heroStep,
                maxValue = self.mCurrentLv == 9 and self.mCurrentLv or (self.mCurrentLv + 1),
                barType = ProgressBarType.eHorizontal,
                color = ColorList.ccWhite,
                needLabel = false
            })
            progress:setScaleY(0.8)
            progress:setScaleX(0.15)
            progress:setAnchorPoint(cc.p(0, 0.5))
            progress:setPosition(cc.p(105, 40))
            bgCell:addChild(progress)

            local nameLabel = ui.newLabel({
                text = string.format("%d/%d", heroStep, self.mCurrentLv == 9 and self.mCurrentLv or (self.mCurrentLv + 1)),
                size = 26,
                font = _FONT_PANGWA,
            })
            nameLabel:setPosition(cc.p(180, 40))
            bgCell:addChild(nameLabel)
        end
    end

    self:createInfo()
end

function RebirthDashiLayer:createInfo()
    local infoBg = ui.newScale9Sprite("zsx_22.png")
    infoBg:setContentSize(cc.size(520, 190))
    infoBg:setPosition(cc.p(self.mBgSize.width * 0.5, 50))
    infoBg:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(infoBg)

    --标题
    local title = ui.newSprite("zsx_21.png")
    title:setPosition(cc.p(240, 180))
    infoBg:addChild(title)

    --当前转生等级
    local currentLvLabel = ui.newLabel({
        text = self.mCurrentLv,
        size = 28,
        font = _FONT_PANGWA,
        color = ColorList.ccGold
    })
    currentLvLabel:setPosition(cc.p(102, 13))
    title:addChild(currentLvLabel)


    local tempLabel = ui.newLabel({
        text = TR("当前等级"),
        size = 28,
        font = _FONT_PANGWA,
        color = ColorList.ccGold
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(10, 150))
    infoBg:addChild(tempLabel)


    local tempInfo = NetworkResData:getRebornAttr()
    dump(tempInfo)
    local value = {
        {
            value = tempInfo.AP,
            text = TR("攻击")
        },
        {
            value = tempInfo.DEF,
            text = TR("防御")
        },
        {
            value = tempInfo.HP,
            text = TR("生命")
        }
    }
    for i = 1,3 do
        local tempLabel = ui.newLabel({
            text = string.format(TR("%s羁绊: {06ff00}+%d"), value[i].text, value[i].value * 100).."%",
            size = 21,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(10, 120 - (i - 1) * 30))
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        infoBg:addChild(tempLabel)
    end

    if self.mCurrentLv < 9 then

        local tempLabel = ui.newLabel({
            text = TR("下一等级"),
            size = 28,
            font = _FONT_PANGWA,
            color = ColorList.ccGold
        })
        tempLabel:setPosition(cc.p(360, 150))
        infoBg:addChild(tempLabel)

        local tempLabel = ui.newLabel({
            text = string.format(TR("6人激活{06ff00}%d{ffffff}转"), self.mCurrentLv + 1),
            size = 24,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(360, 120))
        infoBg:addChild(tempLabel)


        --下一级属性
        local type = RebornLvActiveModel.items[self.mCurrentLv + 1].PRType
        local tempName
        local tempValue = 0
        if type == "APR" then
            tempName = TR("攻击")
            tempValue = value[1].value
        elseif type == "DEFR" then
            tempName = TR("防御")
            tempValue = value[2].value
        elseif type == "HPR" then
            tempName = TR("生命")
            tempValue = value[3].value
        end
        tempValue = (tempValue + RebornLvActiveModel.items[self.mCurrentLv + 1].PRRatio) * 100

        local tempLabel = ui.newLabel({
            text = string.format(TR("全体人物%s羁绊属性:{06ff00}+%d"), tempName, tempValue).."%",
            size = 23,
            font = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(360, 90))
        infoBg:addChild(tempLabel)

    end


    --属性加成对全员有效
    local tempLabel = ui.newLabel(
        {
            text = TR("属性加成对全员有效"),
            size = 28,
            font = _FONT_PANGWA,
            color = ColorList.ccGold
        }
    )
    tempLabel:setPosition(cc.p(240, 25))
    infoBg:addChild(tempLabel)

end

return RebirthDashiLayer
