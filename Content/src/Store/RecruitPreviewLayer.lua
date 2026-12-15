--[[
    文件名：RecruitPreviewLayer.lua
	描述：招募预览页
	创建人：shuaixitao
	创建时间：2014.05.7
-- ]]

--- cell显示的卡数量
local ROW_COUNT = 6
--- 招募类型枚举
local RecruitEnum = {
    normal = 1,
    good = 2,
    excellent = 3
}
local CardNode = require("Common.CardNode")

local RecruitPreviewLayer = class("RecruitPreviewLayer", function()
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("购买预览"),
    }))

    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    return layer
end)

function RecruitPreviewLayer:ctor(recruitType)
    self.mPageTabButtonList = {}
    self.mRecruitType = recruitType
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()

    local titleImg = cc.Sprite:create("c_20.png")
    titleImg:setPosition(cc.p(self.mParentSize.width * 0.5, 540))
    self.mParentLayer:addChild(titleImg)

    --- 劣等生按钮
    local badHeroBtn = ui.newButton({
        normalImage = "c_10.png",
        lightedImage = "c_9.png",
        text = TR("梦境购买"),
        fontSize = (25),
        position = cc.p(200, 479),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:setCurrentPage(RecruitEnum.normal)
        end
    })
    badHeroBtn.type = RecruitEnum.normal
    self.mParentLayer:addChild(badHeroBtn)
    table.insert(self.mPageTabButtonList,badHeroBtn)

    --- 优等生按钮
    local goodHeroBtn = ui.newButton({
        normalImage = "c_10.png",
        lightedImage = "c_9.png",
        text = TR("宿命购买"),
        fontSize = (25),
        position = cc.p(360, 479),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction =  function()
            self:setCurrentPage(RecruitEnum.good)
        end
    })
    goodHeroBtn.type = RecruitEnum.good
    self.mParentLayer:addChild(goodHeroBtn)
    table.insert(self.mPageTabButtonList,goodHeroBtn)

    --- 尖子生按钮
    local excellentHeroBtn = ui.newButton({
        normalImage = "c_10.png",
        lightedImage = "c_9.png",
        text = TR("灵魂购买"),
        fontSize = (25),
        position = cc.p(520, 479),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction =  function()
            self:setCurrentPage(RecruitEnum.excellent)
        end
    })
    excellentHeroBtn.type = RecruitEnum.excellent
    self.mParentLayer:addChild(excellentHeroBtn)
    table.insert(self.mPageTabButtonList,excellentHeroBtn)

    local lineSprite = cc.Sprite:create("c_38.png")
    lineSprite:setPosition(cc.p(540, 450))
    self.mParentLayer:addChild(lineSprite)

    self.mLabelExplain = ui.newLabel({
        text = TR("使用 {445599}梦境购买{000000} 可随机赠送以下人物"),
        x = 795,
        y = 470,
        --font = _FONT_DEFAULT,
        size = 24,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mLabelExplain)

    self:initHeroData()
    self:createListView()

end

function RecruitPreviewLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
	   self:setCurrentPage(self.mRecruitType)

       self.mOnEnterTransitionFinished = true
    end
end

function RecruitPreviewLayer:setCurrentPage(type)
    if type == RecruitEnum.normal then
        self.mLabelExplain:setString(TR("使用{445599}梦境购买{000000}可随机赠送以下人物"))
        if not self.mBadHeroView then
            self.mBadHeroView = self:createListView()
            self:refreshListView(self.mBadHeroView, self.mBadHeroList)
        end
    elseif type == RecruitEnum.good then
        self.mLabelExplain:setString(TR("使用{bb33ff}宿命购买{000000}可随机赠送以下人物"))
        if not self.mGoodHeroView then
            self.mGoodHeroView = self:createListView()
            self:refreshListView(self.mGoodHeroView, self.mGoodHeroList)
        end
    elseif type == RecruitEnum.excellent then
        self.mLabelExplain:setString(TR("使用{FF8800}灵魂购买{000000}可随机赠送以下人物"))
        if not self.mTalentHeroView then
            self.mTalentHeroView = self:createListView()
            self:refreshListView(self.mTalentHeroView, self.mTalentHeroList)
        end
    end

    local _ = self.mBadHeroView and self.mBadHeroView:setVisible(type == RecruitEnum.normal)
    local _ = self.mGoodHeroView and self.mGoodHeroView:setVisible(type == RecruitEnum.good)
    local _ = self.mTalentHeroView and self.mTalentHeroView:setVisible(type == RecruitEnum.excellent)

    for _, button in pairs(self.mPageTabButtonList) do
        button:setHighlighted(button.type == type)
    end
end

function RecruitPreviewLayer:initHeroData()
    -- 整理一种购买类型的数据
    local function dealOneType(retHeroList, heroModelIds)
        local tempList = string.split(heroModelIds, ",")
        for _, modelIdStr in pairs(tempList) do
            local tempModel = HeroModel.items[tonumber(modelIdStr)]
            if tempModel then
                retHeroList[tempModel.raceID] = retHeroList[tempModel.raceID] or {}
                table.insert(retHeroList[tempModel.raceID], tempModel)
            end
        end
        for i = 1, 3 do
            if retHeroList[i] then
                table.sort(retHeroList[i], function(a, b) return a.quality > b.quality end)
            end
        end
    end

    -- 梦境购买
    self.mBadHeroList = {}
    dealOneType(self.mBadHeroList, HeroRecruitModel.items[1].outShowAll)
    -- 宿命购买
    self.mGoodHeroList = {}
    dealOneType(self.mGoodHeroList, HeroRecruitModel.items[2].outShowAll)
    -- 灵魂购买
    self.mTalentHeroList = {}
    dealOneType(self.mTalentHeroList, HeroRecruitModel.items[3].outShowAll)
end

-- 创建TableView
function RecruitPreviewLayer:createListView()
    local list = ccui.ListView:create()
    -- set list view ex direction    vertical   horizontal
    list:setDirection(ccui.ScrollViewDir.vertical)
    list:setBounceEnabled(true)
    list:setContentSize(cc.size(938, 394))
    list:setPosition(cc.p(96, 45))
    self.mParentLayer:addChild(list)

    return list
end

function RecruitPreviewLayer:refreshListView(listView, heroDataList)
    listView:removeAllChildren()

    local groupName = {
        [1] = TR("犬夜叉组:"),
        [2] = TR("杀生丸组:"),
        [3] = TR("奈落组:"),
    }

    for raceID = 1, 3 do
        local groupItem = ccui.Widget:create()
        local itemSize = cc.size(938, 70)
        groupItem:setContentSize(itemSize)

        local bgSprite = ui.newSprite("xt_7.png")
        bgSprite:setPosition(30, 30)
        bgSprite:setAnchorPoint(cc.p(0, 0.5))
        groupItem:addChild(bgSprite)

        local nameLabel = ui.newLabel{
            text        = groupName[raceID],
            font        = _FONT_PANGWA,
            needOutLine = true,
            outlineSize = 1,
            x           = 55,
            y           = 30,
        }
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        groupItem:addChild(nameLabel)
        listView:pushBackCustomItem(groupItem)

        dump(heroDataList)
        for i = 1, math.ceil(table.maxn(heroDataList[raceID]) / ROW_COUNT) do
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(cc.size(938, 120))

            for k = 1, ROW_COUNT do
                local idx = ROW_COUNT * (i - 1) + k
                local data = heroDataList[raceID][idx]

                if data then
                    local outlineColor = nil
                    local quality = data.quality
                    local tempModel = QualityModel.items[quality]
                    if tempModel.colorLV == 1 then
                        outlineColor = ColorList.ccOutline
                    end
                    local heroCard = CardNode.new({
                        isBigCard        = false,
                        isTouchEnabled   = true,
                        nameOutlineColor = outlineColor,
                        onClickCallback  = function()
                            self:addChild(require("Hero.HeroInforLayer").new({modelId = data.ID}))
                        end,})
                    heroCard:setPosition(cc.p(95 + ((k - 1)* 145), 75))
                    heroCard:setHero({HeroModelId = data.ID}, {CardShowAttr.eBorder, CardShowAttr.eName,CardShowAttr.eHeroRace})
                    lvItem:addChild(heroCard)
                end
            end
            listView:pushBackCustomItem(lvItem)
        end
    end
    print("refreshListView end")
end

return RecruitPreviewLayer





