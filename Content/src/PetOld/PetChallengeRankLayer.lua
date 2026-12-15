--[[
    文件名：PetChallengeRankLayer.lua
    描述： 封印之洞排行榜界面
    创建人：yejiyun
    创建时间：2016.6.20
-- ]]

--面板类型
local rankTabType =
{
	ePersonalRank = 1, --个人排名
	eGuildRank = 2, --公会排名
	ePersonalReward = 3, --个人奖励
	eGuildReward = 4 , --公会奖励
}


--面板信息
local rankTabInfo = {
    [rankTabType.ePersonalRank] = {name = TR("个人排名")},
    [rankTabType.eGuildRank] = {name = TR("公会排名")},
    [rankTabType.ePersonalReward] = {name = TR("个人奖励")},
    [rankTabType.eGuildReward]= {name = TR("公会奖励")},
}

local PetChallengeRankLayer = class("PetChallengeRankLayer", function(params)
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("排行榜"),    
        closeBtnImage = "c_15.png",
        returnAction = function()
            layer:removeFromParent()
        end
    })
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

function PetChallengeRankLayer:ctor(params)
	self.mCurrTab = rankTabType.ePersonalRank
    --个人奖励
    self.mPersonalRewardData = {}
    local keyTable = {}
    for i, v in pairs(PetoutRankperRewardRelation.items) do
        keyTable[#keyTable + 1] = i
    end
    table.sort(keyTable, function(a, b)
       return a < b
    end)
    for i, v in ipairs(keyTable) do 
        self.mPersonalRewardData[#self.mPersonalRewardData + 1] = PetoutRankperRewardRelation.items[v]
    end
     --公会奖励
    self.mGuildRewardData = {}
    keyTable = {}
    for i, v in pairs(PetoutRankguildRewardRelation.items) do
        keyTable[#keyTable + 1] = i
    end
    table.sort(keyTable, function(a, b)
       return a < b
    end)
    for i, v in ipairs(keyTable) do 
        self.mGuildRewardData[#self.mGuildRewardData + 1] = PetoutRankguildRewardRelation.items[v]
    end
	self:createUI()
    self:refreshView()
end

function PetChallengeRankLayer:onExit()

end

function PetChallengeRankLayer:onEnterTransitionFinish()
	self:requestInfo()
end

--加载数据
function PetChallengeRankLayer:loadData(data)
    --个人排名
    self.mPersonalRankData = data.PetOutPlayerRankList 
    --公会排名
    self.mGuildERankData = data.PetOutGuildRankList
end


--创建界面
function PetChallengeRankLayer:createUI()
    self.mButtons = {}
    --4个按键
    for i, v in ipairs(rankTabInfo) do
       local button = ui.newButton({
        normalImage = "xshd_2.png",
        text        = v.name,
        fontSize = 50,
        clickAction = function(sender, event)
            if i == self.mCurrTab then return end
            self.mCurrTab = i 
            self:refreshView()
        end,
        })
        button:setScale(0.8)
        button:setAnchorPoint(cc.p(0, 1))
        button:setPosition(cc.p(120, 460 - (i - 1) * 100))
        button:setPressedActionEnabled(false)
        self.mButtons[#self.mButtons + 1] = button
        self.mBgSprite:addChild(button)
    end
    --提示
    local tipLabel = ui.newLabel({
            text        = TR("每天23:30更新排行榜,周一展示上周结算排行,个人积分达到20才能领取公会奖励"),
            size        = 22,
            color       = ColorList.ccBlack,
        })
    tipLabel:align(display.CENTER, self.mBgSize.width / 2 , 500)
    self.mBgSprite:addChild(tipLabel)
    --列表背景
    local listViewBg = ui.newScale9Sprite("xshd_3.png")
    listViewBg:setContentSize(cc.size(700, 430))
    listViewBg:setAnchorPoint(cc.p(0, 0))
    listViewBg:setPosition(cc.p(333, 50))
    self.mBgSprite:addChild(listViewBg)
    --创建排行榜列表
    self.mRankListView = self:createRankListView(cc.size(650, 390))
    self.mRankListView:setAnchorPoint(cc.p(0, 0))
    self.mRankListView:setPosition(cc.p(25, 20))
    listViewBg:addChild(self.mRankListView)
end

--创建排行榜面板
function PetChallengeRankLayer:createRankListView(listSize)
    local listCellSize = cc.size(listSize.width, 125)
    local bgNames = {"xshd_55.png", "xshd_54.png", "xshd_53.png", "xshd_52.png"}
    local rankBg = { }
    --创建背景
    local function createBgSprite(rank, size)
        local bgName
        if rank <= 3 then 
            bgName = bgNames[rank]
        else
            bgName = bgNames[4]
        end
        local bgSprite = ui.newScale9Sprite(bgName)
        bgSprite:setContentSize(size)
        bgSprite:setPosition(cc.p(size.width / 2, size.height / 2))
        return bgSprite
    end
    --创建排名信息
    local function createRank1(rank, pos)
        local bgSprite = ui.newSprite("c_60.png")
        bgSprite:setScale(0.75)
        local colorTable = {ColorList.ccGold, ColorList.ccPink, ColorList.ccOranger, ColorList.ccWhite}
        local color
        if rank <= 3 then 
            color = colorTable[rank]
        else
            color = colorTable[4]
        end
        --排名
        local rankLabel = ui.newLabel({
            text        = string.format("%d", rank),
            size        = 70,
            color       = color,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        rankLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2 * 0.75, bgSprite:getContentSize().height / 2 * 0.75 + 15))
        bgSprite:addChild(rankLabel)
        bgSprite:setPosition(pos)
        return bgSprite
    end
    --创建排名信息
    local function createRank2(rankMin, rankMax, pos)
        local bgSprite = ui.newSprite("c_60.png")
        bgSprite:setScale(0.75)
        local colorTable = {ColorList.ccGold, ColorList.ccPink, ColorList.ccOranger, ColorList.ccWhite}
        local color
        if rankMin <= 3 then 
            color = colorTable[rankMin]
        else
            color = colorTable[4]
        end
        --排名
        local rankLabel = ui.newLabel({
            text        = (rankMin == rankMax and string.format("%d", rankMin)) or string.format("%d-%d", rankMin, rankMax),
            size        = rankMin == rankMax and 70 or 45,
            color       = color,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        rankLabel:setPosition(cc.p(bgSprite:getContentSize().width / 2 * 0.75, bgSprite:getContentSize().height / 2 * 0.75 + 15))
        bgSprite:addChild(rankLabel)
        bgSprite:setPosition(pos)
        return bgSprite
    end
    --个人排名
    local function cellHandlerPersonRank(parent, index, model)
        --背景图片
        local bgSprite = createBgSprite(model.Rank, parent:getContentSize())
        parent:addChild(bgSprite)
        local rankWidget = createRank1(model.Rank, cc.p(100, parent:getContentSize().height / 2))
        parent:addChild(rankWidget)
        --头像
        local headCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId = model.HeadImageId,
            cardShowAttrs = {CardShowAttr.eBorder},
            fashionModelId = model.FashionModelId,
            PVPInterLv = model.PVPInterLv,
        })
        headCard:setAnchorPoint(cc.p(0, 0.5))
        headCard:setPosition(cc.p(200, parent:getContentSize().height / 2 + 5))
        parent:addChild(headCard)
        --名字
        local nameLabel = ui.newLabel({
            text        = model.Name,
            size        = 22,
            color       = ColorList.ccBlack,
        })
        nameLabel:align(display.LEFT_CENTER, 360, 95)
        parent:addChild(nameLabel)
        --所在区
        local regionLabel = ui.newLabel({
            text        = string.format(TR("所在区:%s"),model.ServerName),
            size        = 22,
            color       = ColorList.ccBlack,
        })
        regionLabel:align(display.LEFT_CENTER, 360, 65)
        parent:addChild(regionLabel)
        --积分
        local pointLabel = ui.newLabel({
            text        = string.format(TR("积分:%d"), model.Score),
            size        = 22,
            color       = ColorList.ccBlack
        })
        pointLabel:align(display.LEFT_CENTER, 360, 35)
        parent:addChild(pointLabel)
    end 
    --公会排名
    local function cellHandlerGuildRank(parent, index, model)
        --背景
        local bgSprite = createBgSprite(model.Rank, parent:getContentSize())
        parent:addChild(bgSprite)
        local rankWidget = createRank1(model.Rank, cc.p(100, parent:getContentSize().height / 2))
        parent:addChild(rankWidget)
        --公会名字
        local guildNameLabel = ui.newLabel({
            text        = string.format(TR("公会名称:%s"), model.GuildName),
            size        = 22,
            color       = ColorList.ccBlack,
        })
        guildNameLabel:align(display.LEFT_CENTER, 200, 95)
        parent:addChild(guildNameLabel)
        --所在区
        local regionLabel = ui.newLabel({
            text        = string.format(TR("所在区:%s"),model.ServerName),
            size        = 22,
            color       = ColorList.ccBlack,
        })
        regionLabel:align(display.LEFT_CENTER, 200, 65)
        parent:addChild(regionLabel)
        --积分
        local pointLabel = ui.newLabel({
            text        = string.format(TR("积分:%d"), model.Score),
            size        = 22,
            color       = ColorList.ccBlack
        })
        pointLabel:align(display.LEFT_CENTER, 200, 35)
        parent:addChild(pointLabel)
       
    end 
    --个人奖励
    local function cellHandlerPersonReward(parent, index, model)
        local tempModel
        for i, v in pairs(model) do
            tempModel = v 
            break
        end 
        --背景
        local bgSprite = createBgSprite(tempModel.rankMin, parent:getContentSize())
        parent:addChild(bgSprite)
        --排名
        local rankWidget = createRank2(tempModel.rankMin, tempModel.rankMax, cc.p(100, parent:getContentSize().height / 2))
        parent:addChild(rankWidget)
        --奖励
        local  strRes = AnalysisStrResList(tempModel.reward)
        for i, v in ipairs(strRes) do
            local rewardCard = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                isTouch = true,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum,},
            })
            rewardCard:setAnchorPoint(cc.p(0, 0.5))
            rewardCard:setPosition(cc.p(200 + (i - 1) * 120 , parent:getContentSize().height / 2 + 5))
            parent:addChild(rewardCard)
        end 
    end 
    --公会奖励
    local function cellHandlerGuildReward(parent, index, model)
        local tempModel
        for i, v in pairs(model) do
            tempModel = v 
            break
        end 
        --背景
        local bgSprite = createBgSprite(tempModel.rankMin, parent:getContentSize())
        parent:addChild(bgSprite)
        --排名
        local rankWidget = createRank2(tempModel.rankMin, tempModel.rankMax, cc.p(100, parent:getContentSize().height / 2))
        parent:addChild(rankWidget)
        --奖励
        local strRes = AnalysisStrResList(tempModel.reward)
        for i, v in ipairs(strRes) do
            local rewardCard = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId = v.modelId,
                num = v.count,
                isTouch = true,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum,},
            })
            rewardCard:setAnchorPoint(cc.p(0, 0.5))
            rewardCard:setPosition(cc.p(200 + (i - 1) * 120 , parent:getContentSize().height / 2 + 5))
            parent:addChild(rewardCard)
        end   
    end 

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = listSize,
        itemSize    = listCellSize,
        cellHandler = function(parent, index, model)
            if self.mCurrTab == rankTabType.ePersonalRank  then 
                cellHandlerPersonRank(parent, index, model)
            elseif self.mCurrTab == rankTabType.eGuildRank then 
                cellHandlerGuildRank(parent, index, model)
            elseif self.mCurrTab == rankTabType.ePersonalReward then 
                cellHandlerPersonReward(parent, index, model)
            else 
                cellHandlerGuildReward(parent, index, model)
            end     
        end ,
    })
    return listview
end

--刷新界面
function PetChallengeRankLayer:refreshView()
    local datas = {self.mPersonalRankData, self.mGuildERankData, self.mPersonalRewardData, self.mGuildRewardData}
    self.mRankListView:reloadData(datas[self.mCurrTab] or {})
    for i, v in ipairs(self.mButtons) do
        if i == self.mCurrTab then 
            v:loadTextureNormal("xshd_1.png")
            v:loadTexturePressed("xshd_1.png")
        else
            v:loadTextureNormal("xshd_2.png")
            v:loadTexturePressed("xshd_2.png")
        end
    end
end

--请求数据
function PetChallengeRankLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "GetPetOutRankList", {}, function(result)
        LoadingWait:ends()
        self:responseInfo(result)
    end)

end

--请求数据回复
function PetChallengeRankLayer:responseInfo(result)
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()
    end
end

return PetChallengeRankLayer
