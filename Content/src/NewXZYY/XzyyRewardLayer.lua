--[[
    文件名：XzyyRewardLayer
	描述：奖励预览
	创建人：黄涛（大）
	创建时间：2015.05.26
-- ]]
require("Config.BddRewardStarsRelation")
local XzyyRewardLayer = class("XzyyRewardLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_64.png",
        closeBtnImage = "c_15.png",
        title = TR("奖励预览")
    }))
end)
--[[
--currentStar:当前星星　
--curentFloor:当前层次
-- ]]
function XzyyRewardLayer:ctor(pargrams)
    self.mCurrentStar = pargrams.currentStar
    self.mCurrentFloor = pargrams.curentFloor + 10

    local bgSize = self.mBgSprite:getContentSize()

    --当前星星
    local starLable  = ui.newLabel({
        text = string.format(TR("{fbfe00}当前:%d{c_30.png}"), self.mCurrentStar),
        size = 25,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    starLable:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.82))
    self.mBgSprite:addChild(starLable)

    --提示语
    local tishi  = ui.newLabel({
        text = string.format(TR("{000000}第{6c0101}%d~%d{000000}关中获得星数达到以下数量时,可获得："),(pargrams.curentFloor -1) * 3 +1,(pargrams.curentFloor -1) * 3 +3),
        size = 23,
        font = _FONT_DEFAULT,
    })
    tishi:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.73))
    self.mBgSprite:addChild(tishi)

    --获得奖励预览配置表
    local rewad = {}
    local rewardTable = BddRewardStarsRelation.items
    for i ,v in ipairs(rewardTable) do
        if v.floorModelID == self.mCurrentFloor then
            table.insert(rewad, v)
        end
    end

    --三根横线
    for i = 1,3 do
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * (0.68 - (i-1) * 0.21)))
        lineSprite:setScaleX(2)
        self.mBgSprite:addChild(lineSprite)

        --达到多少星
        local needStar  = ui.newLabel({
            text = string.format(TR("{fbfe00}达到:%d{c_30.png}"), rewad[i].stars),
            size = 24,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        needStar:setPosition(cc.p(bgSize.width * 0.26, bgSize.height * (0.58 - (i-1) * 0.21)))
        self.mBgSprite:addChild(needStar)

        --奖励的listiew
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(self.mBgSize.width * 0.5, 180))
        tempListView:setPosition(cc.p(self.mBgSize.width * 0.4, bgSize.height * (0.45 - (i-1) * 0.21)))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        self.mBgSprite:addChild(tempListView)

        local cardInfor = splitStrBySep(rewad[i].reward,"||")
        local goodsInfor = {}
        for j,v in pairs(cardInfor) do
            local temp = splitStrBySep(v,",")
            table.insert(goodsInfor,temp)
        end
        for index, item in ipairs(goodsInfor) do

            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = createCardNode({resourceTypeSub = tonumber(item[1]), modelId = tonumber(item[2]),num = tonumber(item[3]),cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true})
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end

        if #goodsInfor < 3 then
            tempListView:setBounceEnabled(false)
        end

    end


end

return XzyyRewardLayer