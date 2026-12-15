--[[
文件名：InstanceMainScene
描述：组队副本主界面
创建人：黄涛（大）
创建时间：2015.02.02
-- ]]

pcall(require, "Config.TeamcopyConfig")
pcall(require, "Config.TeamcopyModel")
pcall(require, "Config.TeamcopyNodeDropModel")
if not TeamcopyConfig then TeamcopyConfig = { items = {} } end
if not TeamcopyModel then TeamcopyModel = { items = {} } end
if not TeamcopyNodeDropModel then TeamcopyNodeDropModel = { items = {} } end

local InstanceMainScene = class("InstanceMainScene", function()
return ui.newScene("InstanceMainScene")
end)

function InstanceMainScene:ctor()
    self.mBgLayer = require("Common.CommonBgLayer").new({title = "gh_82.png", bgSprite = "c_25.jpg", closeBtnImage = "c_15.png", useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0)
end,
})
self:addChild(self.mBgLayer)

self.mParentSprite = self.mBgLayer:getBackgroundSprite()

self.mIndex = 0

self:createUi()
self:createSliderView()
self:createPageview()




end

function InstanceMainScene:createUi()

    --挑战次数
    self.mChallangeCount = ui.newLabel({
    text = string.format(TR("挑战次数:{06ff00}%d/%d"), 5, TeamcopyConfig.items[1].fightNumMax),
    font = _FONT_PANGWA,
    size = 24,
    needOutLine = true
    })
    self.mChallangeCount:setPosition(cc.p(600, 610))
    self.mParentSprite:addChild(self.mChallangeCount)
    --助攻次数
    self.mHelp = ui.newLabel({
    text = string.format(TR("助攻次数:{06ff00}%d/%d"), 5, TeamcopyConfig.items[1].helpNumMax),
    font = _FONT_PANGWA,
    size = 24,
    needOutLine = true
    })
    self.mHelp:setPosition(cc.p(850, 610))
    self.mParentSprite:addChild(self.mHelp)

    local bgSize = self.mParentSprite:getContentSize()
    --底图

    local bgSprite = cc.Sprite:create("gh_75.jpg")
    bgSprite:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.37))
    self.mParentSprite:addChild(bgSprite)

    --提示语
    local tempLabel = ui.newLabel({
    text = TR("自由组队会获得额外的战力提升"),
    font = _FONT_DEFAULT,
    size = 24,
    })
    tempLabel:setColor(ColorList.ccGold)
    tempLabel:setPosition(cc.p(800, 110))
    self.mParentSprite:addChild(tempLabel)

    --标题
    self.mTitle = ui.newLabel({
    text = "",
    font = _FONT_PANGWA,
    size = 28,
    })
    self.mTitle:setPosition(cc.p(800, 432))
    self.mParentSprite:addChild(self.mTitle)

    --建议战斗力
    self.mSuggest = ui.newLabel({
    text = "12314",
    font = _FONT_PANGWA,
    size = 28,
    })
    self.mSuggest:setColor(ColorList.ccGold)
    self.mSuggest:setPosition(cc.p(240, 395))
    self.mSuggest:setAnchorPoint(cc.p(0, 0.5))
    self.mParentSprite:addChild(self.mSuggest,2)


    --按钮
    local button = {
    {
    --兑换
    normalImage   = "gh_74.png",
    anchorPoint = cc.p(0.5, 0),
    clickAction = function()
    self:addChild(require("InstanceZones.InstanceExchangeLayer").new{
    copyModelId = self.mTeamInfor.TeamcopyModelId,
    })
end,
position = cc.p(1050, 350),

},
{
--快速开始
normalImage   = "c_7.png",
text = TR("快速匹配"),
fontSize = 28,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
anchorPoint = cc.p(0.5, 0),
clickAction = function()
if self.mInstanceId >= self.mIndex + 1 then
    ui.showFlashView({parent = self, text = TR("使用自由组队通关该关卡后才能使用快速匹配！")})
    return
end
if self.mTeamInfor.FightNum <= 0 then
    ui.showFlashView({parent = self, text = TR("挑战次数已用完！")})
    return
end
self:requestQuickFight()
end,
position = cc.p(670, 20),
},
{
--自由组队
normalImage   = "c_7.png",
text = TR("自由组队"),
fontSize = 28,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
anchorPoint = cc.p(0.5, 0),
clickAction = function()
if  self.mTeamInfor.FightNum <= 0 and self.mTeamInfor.HelpNum <=0 then
    ui.showFlashView({parent = self, text = TR("今天的挑战次数已用完！")})
    return
end

game.replaceScene(require("InstanceZones.SeclectTeamScene").new({ instanceId = self.mInstanceId - 1, instanceInfor = self.mTeamInfor, }), "CCtransitionCrossFade", 0.15)
end,
position = cc.p(930, 20),
}

}

table.foreach(button, function(i, var)
local pButton = ui.newButton(var)
self.mParentSprite:addChild(pButton)
if i == 2 then
    self.mQuickButton = pButton
end
end)

end

function InstanceMainScene:createSliderView()

    local sliderW = 950
    local sliderH = 140
    local itemSize = cc.size(120,140)
    local bgSize = self.mParentSprite:getContentSize()

    -- 左箭头
    self.mLeftArrowSprite = cc.Sprite:create("c_29.png")
    self.mLeftArrowSprite:setPosition(cc.p(bgSize.width * 0.05, bgSize.height * 0.82))
    self.mLeftArrowSprite:setRotation(180)
    self.mParentSprite:addChild(self.mLeftArrowSprite)
    -- 右箭头
    self.mRightArrowSprite = cc.Sprite:create("c_29.png")
    self.mRightArrowSprite:setPosition(cc.p(bgSize.width * 0.95, bgSize.height * 0.82))
    self.mParentSprite:addChild(self.mRightArrowSprite)


    self.mTeamcopyModelTable = TeamcopyModel.items


    self.mSliderView = require("Common.SliderTableView").new({width = sliderW,
    height = sliderH,
    isVertical = false,
    selectIndex = self.mMiddleIndex,
    selItemOnMiddle = false,
    itemCountOfSlider = function(sliderView)
    return #self.mTeamcopyModelTable
end,
itemSizeOfSlider = function(sliderView)
return itemSize.width, itemSize.height
end,
sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
if (itemNode) then
    local touchFunction = function( )
    if index  > self.mIndex then
        ui.showFlashView({parent = self, text = TR("需要通过上一关！")})
        return
    end

    if not isSelected then
        self.mSliderView:setSelectItemIndex(index)
    end

end

local cardNode = createCardNode({modelId = self.mTeamcopyModelTable[index + 1].pic, cardShowAttrs = {CardShowAttr.eBorder}, isTouch = true, callFunc = touchFunction, superHeroNeedEffect = false})
cardNode:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2))
itemNode:addChild(cardNode)


if isSelected then
    local selSprite = cc.Sprite:create("gh_73.png")
    selSprite:setPosition(cc.p(itemSize.width / 2, itemSize.height / 2 - 10))
    itemNode:addChild(selSprite)
end


if index < self.mIndex then
    local pass = cc.Sprite:create("gh_72.png")
    itemNode:addChild(pass, 1)
    pass:setPosition(cc.p(itemSize.width * 0.6, itemSize.height * 0.6))
end

if index > self.mIndex then
    local notPass = cc.Sprite:create("gh_78.png")
    itemNode:addChild(notPass, 1)
    notPass:setPosition(cc.p(itemSize.width * 0.5, itemSize.height * 0.5))
    cardNode:setGray(true)
end


end
end,
selectItemChanged = function(sliderView, selectIndex)
-- 如果和原来的值相同，则直接返回
if (self.mMiddleIndex == selectIndex) then
    return
end
self.mMiddleIndex = selectIndex

self.mInstanceId = TeamcopyNodeDropModel.items[self.mMiddleIndex + 1].ID


--数据源
self.mCellData = {}
for i ,v in pairs(TeamcopyNodeDropModel.items) do
    if v.nodeModelID == selectIndex + 1 then
        table.insert(self.mCellData, v)
    end
end
if self.pageView then
    self.pageView:reloadData()
end

self:createInfor(selectIndex + 1)

if self.mInstanceId >= self.mIndex + 1 then
    self.mQuickButton:loadTextureNormal("c_84.png")
    self.mQuickButton:loadTexturePressed("c_84.png")
else
self.mQuickButton:loadTextureNormal("c_7.png")
self.mQuickButton:loadTexturePressed("c_7.png")
end


end,
sliderDidScrollBegin = function(sliderView)
-- Todo
end,
sliderDidScrollEnd = function(sliderView)
-- Todo
end})
self.mSliderView:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.82))
--    self.mSliderView:setSelectItemIndex(0)
self.mParentSprite:addChild(self.mSliderView, 1)

end

--[[
--Id:章节Id
-- ]]
function InstanceMainScene:createInfor(Id)


    -- 副本标题
    self.mTitle:setString(self.mTeamcopyModelTable[Id].name)
    --建议战斗力
    self.mSuggest:setString(self.mTeamcopyModelTable[Id].proposeFAP)
    --人物
    if self.mFigureNode then
        self.mFigureNode:removeAllChildren()
    else
    self.mFigureNode = cc.Node:create()
    self.mParentSprite:addChild(self.mFigureNode)
end

self.mFigureNode.figure = figure.createFigure({
heroModelID = tonumber(self.mTeamcopyModelTable[Id].pic),
parent =  self.mFigureNode,
position = cc.p(0, 0),
scale = 0.8,
})
--    local tempSize = self.mFigureNode.figure:getContentSize()
self.mFigureNode:setPosition(cc.p(250, 50))


end

function InstanceMainScene:createPageview()

    --tableview
    local pageRow = 4
    local pageColumn = 2
    local createCellView = function(cell, page)
    if self.mCellData then
        for i = 1, pageRow  * pageColumn do
            if (page - 1) * pageRow  * pageColumn + i <= #self.mCellData then
                local heroDebris = self.mCellData[(page - 1) * pageRow  * pageColumn + i]

                local card = createCardNode({modelId = heroDebris.modelID, cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}, isTouch = true})
                card:setPosition(cc.p(50 + (card:getContentSize().width + 25) * ((i-1) % pageRow), 200 - 125 * (math.ceil(i / pageRow) - 1)))
                cell:addChild(card)
            end
        end
    end
end

--创建pageview
self.pageView = require("Common.PageView").new{
pageSize = cc.size(450, 300),
numberHandler =  function()
return self.mCellData and math.ceil(#self.mCellData / 8) or 0
end,
cellHandler = createCellView,
changedHandler = function()
end,
indicator = "cursor",
}
self.pageView:setAnchorPoint(cc.p(0, 0))
self.pageView:setPosition(500, 140)
self.pageView:setCustomScrollThreshold(50)
self.mParentSprite:addChild(self.pageView)

--战斗力底图
local fightLabel = cc.Sprite:create("gh_77.png")
fightLabel:setPosition(cc.p(100, 400))
fightLabel:setAnchorPoint(cc.p(0,0.5))
self.mParentSprite:addChild(fightLabel,1)


--副本掉落文字
local goodLabel = ui.newLabel({
text = TR("副本掉落:"),
font = _FONT_DEFAULT,
size = 22,
})
goodLabel:setAnchorPoint(cc.p(0, 0.5))
goodLabel:setPosition(cc.p(450, 370))
self.mParentSprite:addChild(goodLabel)

end

function InstanceMainScene:refreshinfor()
    self.mChallangeCount:setString(string.format(TR("挑战次数:{06ff00}%d/%d"), self.mTeamInfor.FightNum, TeamcopyConfig.items[1].fightNumMax))
    self.mHelp:setString(string.format(TR("助攻次数:{06ff00}%d/%d"), self.mTeamInfor.HelpNum, TeamcopyConfig.items[1].helpNumMax))
    self.mIndex = self.mTeamInfor.TeamcopyModelId
    self.mSliderView:reloadData()
    self.mSliderView:setSelectItemIndex(self.mTeamInfor.TeamcopyModelId)
end

function InstanceMainScene:onEnterTransitionFinish()
    --请求副本状态数据
    self:requestInstanceInfor()
end

function InstanceMainScene:requestInstanceInfor()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","GetTeamcopyInfo", {nil}, handler(self, self.responseInstanceInfor))
end

function InstanceMainScene:responseInstanceInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        if  event.Value.TeamcopyInfo then
            self.mTeamInfor = event.Value.TeamcopyInfo
            self:refreshinfor()

            if event.Value.TeamcopyInfo.IsReward == 1 then
                self:requestReward()
                return
            end
        end

        if event.Value.TeamsInfo then
            game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 1, teamInfor = event.Value.TeamsInfo, instanceId = event.Value.TeamsInfo[1].TeamcopyModelId - 1}), "CCtransitionCrossFade", 0.15)

        end

    end

end

--快速匹配
function InstanceMainScene:requestQuickFight()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","FightForMatch", {self.mInstanceId}, handler(self, self.responseQuickFight))
end

function InstanceMainScene:responseQuickFight(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        if event.Value and event.Value.FightInfo and event.Value.TeamsInfo then
            game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 2, teamInfor = event.Value.TeamsInfo, fightInfor = event.Value.FightInfo, instanceId = self.mInstanceId}), "CCtransitionCrossFade", 0.15)
        end
    end
end

--获取历史奖励信息
function InstanceMainScene:requestReward()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","ReceiveHistoryReward", {}, handler(self, self.responseReward))
end

function InstanceMainScene:responseReward(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        local winHintLayer = require("InstanceZones.InstanceWinHintLayer").new(event.Value)
        self:addChild(winHintLayer)
    end

end

return InstanceMainScene
