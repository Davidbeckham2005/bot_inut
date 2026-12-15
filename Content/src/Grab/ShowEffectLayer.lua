--[[
文件名：ShowEffectLayer
描述:翻拍得到好的东西特殊展示
创建人：黄涛（大）
创建时间：2015.03.17
-- ]]
local ShowEffectLayer = class("HeroBreakInforLayer", function(colorLv,goodsModelId)
local pic = colorLv == 4 and "rw_9.png" or "rw_7.png"

return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
bgImage = pic,
closeBtnImage = "",
onCloseCallback = function(self)
end
}))
end)
--[[
--colorLv:颜色登记
goodsModelId:物品模型Id
-- ]]
function ShowEffectLayer:ctor(colorLv,goodsModelId)


    --发光体
    ui.newEffect({
    parent = self.mBgSprite,
    effectName = colorLv == 4 and "effect_ui_renwuqianghua_beijingguang" or "effect_ui_renwutupo_beijingguang",
    animation = colorLv == 5 and "guang" or nil,
    position = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.69),
    loop = true,
    endRelease = true,
    })

    local system = cc.ParticleSystemQuad:create("tupo_start.plist")
    system:setPosition(self.mBgSize.width * 0.5, self.mBgSize.height * 0.69)
    self.mBgSprite:addChild(system)



    local cardNode, cardInfor = createCardNode({nil, modelId = goodsModelId, num = 1, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true, target = self})
    cardNode:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.67))
    self.mBgSprite:addChild(cardNode)

    local resourceTypeSub = math.floor(goodsModelId / 10000)

    if ResourceSubIsTresureDebris(resourceTypeSub) then
        require("Config.TreasureDebrisModel")
        require("Config.TreasureModel")

        self:getTreasurePro()

        local treasureDebris = TreasureDebrisModel.items[goodsModelId]
        local treasure = TreasureModel.items[treasureDebris.treasureModelID]

        local isFind = false
        for i, v in pairs(self.mTreaProList) do
            if treasure.ID == tonumber(v) then
                isFind = true
                break
            end
        end

        if isFind == true then
            local canLight = cc.Sprite:create("c_159.png")
            canLight:setPosition(cc.p(cardNode:getContentSize().width * 0.85, cardNode:getContentSize().height * 0.95))
            cardNode:addChild(canLight)
        end
    end

    local inforLable = ui.newLabel({
    text = TR("恭喜你获得"),
    font = _FONT_PANGWA,
    size = 24,
    needOutLine = true,
    color = ColorList.ccGold
    })
    inforLable:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.45))
    self.mBgSprite:addChild(inforLable)

    local tempLable = ui.newLabel({
    text = TR("稀有物品"),
    font = _FONT_PANGWA,
    size = 40,
    needOutLine = true,
    color = ColorList.ccGold
    })
    tempLable:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.37))
    self.mBgSprite:addChild(tempLable)

end
function ShowEffectLayer:getTreasurePro()
    require("Config.HeroPrRelation")
    require("Config.PrModel")
    --以上阵的人物(包含小伙伴)
    local allHeroList = NetworkResData:getHeroList(true)
    self.mHeroListNotFriend = {} --不包含小伙伴的列表

    for i = 1 , #allHeroList do
        local a, b = NetworkResData:heroInFormation(allHeroList[i].Id)
        if a == true and b == false then
            local Hero = HeroModel.items[allHeroList[i].HeroModelId]
            if Hero.specialType == 255 or QualityModel.items[Hero.quality].colorLV >= 5 then
                table.insert(self.mHeroListNotFriend , allHeroList[i])
            end
        end
    end

    self.mTreaProList = {}

    for i, v1 in pairs(self.mHeroListNotFriend) do
        local heroPrTable = HeroPrRelation.items[v1.HeroModelId] or {}
        for j ,v2 in pairs(heroPrTable) do
            local  PRType = PrModel.items[v2.PRModelId].typeID
            if  PRType == ResourcetypeSub.eBook or PRType == ResourcetypeSub.eHorse then
                local tableMemberIdList = splitStrBySep(PrModel.items[v2.PRModelId].member, ",")
                for k, v3 in pairs(tableMemberIdList) do
                    table.insert(self.mTreaProList, v3)
                end
            end
        end
    end

end
return ShowEffectLayer
