--[[
-- 文件名：DailyShareLayer.lua
-- 描述：每日分享模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.ShareConfig")
local Ctrl = require("Common.Ctrl")


local DailyShareLayer = class("DailyShareLayer", function(params)
return ui.newSprite(params.background)
end)


function DailyShareLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.model = {
    first= ShareConfig.items[1]["firstRewardDiamond"], each= ShareConfig.items[1]["dailyRewardBaseGold"],
    }

    self:initUI()
end

function DailyShareLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()

    -- 每日分享
    local spotSprite = ui.newSprite("jchd_4.png")
    spotSprite:align(display.LEFT_CENTER, 400, 270)
    parent:addChild(spotSprite)

    local titleLabel = ui.newLabel({
    text= TR("每日分享获得"),
    needOutLine= true,
    --needShadow= true,
    --outlineColor= ColorList.ccOutline,
    color= cc.c3b(247, 243, 93),
    font= _FONT_PANGWA,
    size= 26,
    })
    titleLabel:align(display.LEFT_CENTER, 430, 270)
    parent:addChild(titleLabel)


    -- 第一次
    local firstLabel = ui.newLabel({
    text= TR("第一次分享获得："),
    needOutLine= true,
    --needShadow= true,
    --outlineColor= ColorList.ccOutline,
    font= _FONT_PANGWA,
    size= 24,
    })
    firstLabel:align(display.LEFT_CENTER, 75, 210)
    parent:addChild(firstLabel)

    local firstSprite = ui.newSprite("jchd_5.png")
    firstSprite:align(display.LEFT_CENTER, 280, 210)
    parent:addChild(firstSprite)

    local firstValue = Ctrl.newCountNode({
    type= ResourcetypeSub.eDiamond,
    value= self.model.first,
    color= cc.c3b(90, 200, 210),
    font= _FONT_PANGWA,
    })
    firstValue:align(display.LEFT_BOTTOM, 10, 0)
    firstSprite:addChild(firstValue)


    -- 每次
    local eachLabel = ui.newLabel({
    text= TR("每日分享可额外获得："),
    needOutLine= true,
    --needShadow= true,
    --outlineColor= ColorList.ccOutline,
    font= _FONT_PANGWA,
    size= 24,
    })
    eachLabel:align(display.LEFT_CENTER, 500, 210)
    parent:addChild(eachLabel)

    local eachSprite = ui.newSprite("jchd_5.png")
    eachSprite:align(display.LEFT_CENTER, 760, 210)
    parent:addChild(eachSprite)

    local eachValue = Ctrl.newCountNode({
    type= ResourcetypeSub.eGold,
    value= self.model.each,
    color= cc.c3b(90, 200, 210),
    font= _FONT_PANGWA,
    })
    eachValue:align(display.LEFT_BOTTOM, 10, 0)
    eachSprite:addChild(eachValue)


    -- 分享列表
    local listview = self:newShareView()
    listview:align(display.LEFT_BOTTOM, 95, 40)
    parent:addChild(listview)
end


function DailyShareLayer:newShareView()
    local nodeSize = cc.size(615, 130)
    local cellSize = cc.size(120, 130)

    local config = {
    -- CN-only WeChat/Weibo share channels hidden on Web
    [ModuleSub.eDailyShareFaceBook] = {
    id = "Facebook", image = "jchd_59.png",
    },
    }

    local dataset = {}
    -- 检查开放哪些分享功能
    local platform = IPlatform:getInstance()
    local moduleInfo = NetworkResData:getModulesInfo()
    for k, v in pairs(config) do
        if moduleInfo[k] and moduleInfo[k].IfOpen == 1 and platform:getConfigItem(v.id) == "true" then
            v.moduleID = k
            table.insert(dataset, v)
        end
    end

    local function cellHandler(parent, index, model)
    local button = ui.newButton({
    normalImage= model.image,
    clickAction= function()
    local descLabel = ui.newLabel({
    text        = TR("首次分享可额外获得："),
    font        = _FONT_PANGWA,
    size        = 24,
    color       = cc.c3b(200, 65, 35),
    needOutLine = true,
    })

    local countNode = Ctrl.newCountNode({
    type    = ResourcetypeSub.eDiamond,
    value   = 100,
    size    = 24,
    color   = cc.c3b(90, 200, 210),
    font    = _FONT_PANGWA,
    outline = true,
    })

    local container = Ctrl.linearLayout({nodes= {descLabel, countNode}, margin= 5, direction= "horizontal"})

    local content = {
    Platform = model.id,
    Title    = TR("每日分享"),
    Url      = "https://www.facebook.com/inuyasha.mobile",
    Text     = TR("我正在和犬夜叉、戈薇一起挑战黑暗大妖王奈落！赶紧来一起加入吧，现在来就送铁碎牙！"),
    Node     = container,
    }

    Ctrl.shareContent(content, function()
    self:requestShareReward(model.moduleID)
end)
end
})
button:setPosition(60, 65)
parent:addChild(button)
end

local listview = ui.newListView({
direction   = "horizontal",
viewSize    = nodeSize,
margin      = 50,
dataset     = dataset,
itemSize    = cellSize,
cellHandler = cellHandler,
})

listview:reloadData()
return listview
end


-- 分享奖励
function DailyShareLayer:requestShareReward(moduleID)
    self.params.parent:newRequest({
    module= "ShareInvite",
    method= "GetShareReward",
    data = {moduleID},
    callback= self.handleShareReward,
    context= self,
    })
end


function DailyShareLayer:handleShareReward(ok, content)
    if not ok then return end

        Ctrl.showRewardList(content)
        self.params.bubbleHandler()
    end

    return DailyShareLayer
