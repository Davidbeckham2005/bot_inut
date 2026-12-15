--[[
    文件名：DrawBoxRewardLayer.lua
    描述：领取战役节点宝箱页面
    创建人：shuaixitao
    创建时间：2015.10.14
-- ]]
local BattleDataCache

local DrawBoxRewardLayer = class("DrawBoxRewardLayer", function()
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        useBgAsParent = true,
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

function DrawBoxRewardLayer:ctor(params)
    self.mChpaterId = params.ChapterId
    self.mBoxInfoList = params.boxList
    self.mCallback = params.callback
    self.mIsNigthmare = params.isNightmare
    if self.mIsNigthmare then
        self.mBattleDataCache = require("Adventure.NightmareDataCache")
    else
        self.mBattleDataCache = require("Adventure.BattleDataCache")
    end
    self:setUi()
end

function DrawBoxRewardLayer:setUi()

    self.mBgSprite = ui.newSprite("c_43.png")
    self.mBgSprite:setPosition(cc.p(display.cx, display.cy))
    self.mBgSprite:setScale(Adapter.MinScale)
    self:addChild(self.mBgSprite)
    self.mBgSize = self.mBgSprite:getContentSize()

    local lblTitle = ui.newLabel({
        text = TR("领取奖励"),
        size = 28,
        font = _FONT_TITLE,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    lblTitle:setPosition(cc.p(self.mBgSize.width/2, self.mBgSize.height * 0.94))
    self.mBgSprite:addChild(lblTitle)

    -- 关闭
    local btnClose = ui.newButton({
        normalImage = "c_15.png",
        position = cc.p(self.mBgSize.width, self.mBgSize.height),
        clickAction = function()
            self:removeFromParent()
        end
    })
    btnClose:setAnchorPoint(cc.p(0.5,0.5))
    self.mBgSprite:addChild(btnClose)
    self.mCloseButton = btnClose  --  保存为成员变量是为了在按钮手机上点击返回键时退出改页面

    local btnDraw = ui.newButton({
        normalImage = "c_8.png",
        text = TR("领 取"),
        position = cc.p(self.mBgSize.width / 2, 38),
        scale = 0.85,
        clickAction = function()
            self:requestDrawBoxReward()
        end
    })
    self.mBgSprite:addChild(btnDraw)

    self:createBoxListView()
end

function DrawBoxRewardLayer:createBoxListView()

    local lvSize = cc.size(self.mBgSize.width, self.mBgSize.height - 130)
    self.mBoxListView = ccui.ListView:create()
    self.mBoxListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mBoxListView:setBounceEnabled(true)
    self.mBoxListView:setContentSize(lvSize)
    self.mBoxListView:setPosition(cc.p(0, 70))
    self.mBgSprite:addChild(self.mBoxListView)
    self:refreshBoxListView()
end

function DrawBoxRewardLayer:refreshBoxListView()
    if not self.mBoxListView  then 
        return 
    end
    self.mBoxListView:removeAllChildren()

    for i = 1, table.maxn(self.mBoxInfoList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(460, 150))
        local boxInfo = self.mBoxInfoList[i]

        if boxInfo.index and boxInfo.needStar then
            -- -- 需要星数
            local starIcon = cc.Sprite:create("star_sm1.png") 
            starIcon:setPosition(cc.p(200, 130))
            lvItem:addChild(starIcon)

            local lblNeedStar = ui.newLabel({
                text = tostring(boxInfo.needStar),
                size = 22,
                x = -55,
                y = 7,
                color = cc.c3b(0,0,0),
                dimensions = cc.size(50, 0),
                align = ui.TEXT_ALIGN_RIGHT
            })
            lblNeedStar:setAnchorPoint(cc.p(1,0.5))
            starIcon:addChild(lblNeedStar)

            local lblRewardType = ui.newLabel({
                text = TR("宝箱奖励"),
                size = 22,
                x = 68,
                y = 7,
                color = cc.c3b(0,0,0)
            })
            lblRewardType:setAnchorPoint(cc.p(0,0.5))
            starIcon:addChild(lblRewardType)
        else
             local lblRewardType = ui.newLabel({
                text = TR("冒险关卡宝箱"),
                size = 22,
                x = 240,
                y = 130,
                color = cc.c3b(0,0,0)
            })
            lvItem:addChild(lblRewardType)
        end
        -- 创建奖励道具预览
        local listView = self:createRewardListView(boxInfo)
        listView:setAnchorPoint(cc.p(0.5, 0))
        listView:setPosition(cc.p(240,0))
        lvItem:addChild(listView)
        self.mBoxListView:pushBackCustomItem(lvItem)
    end
end

function DrawBoxRewardLayer:createRewardListView(boxInfo)

    local rewardList = {}

    local lvSize = cc.size(460, 110)
    local listview = ccui.ListView:create()
    listview:setDirection(ccui.ScrollViewDir.horizontal)
    listview:setBounceEnabled(true)
    listview:setContentSize(lvSize)

    if not boxInfo.type then 
        return 
    end

    if boxInfo.type == 1 then 
        local outputResource = self.mIsNigthmare and NightmareChapterBoxRelation.items[boxInfo.boxId].outputResource or BattleChapterBoxRelation.items[boxInfo.boxId].outputResource
        rewardList = AnalysisStrResList(outputResource)
    elseif boxInfo.type == 2 then 
        local outputResource = BattleRoadBoxRelation.items[boxInfo.boxId].outputResource
        rewardList = AnalysisStrResList(outputResource)
    end

    for i = 1, table.maxn(rewardList) do
        local data = rewardList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(460/4,180))
        -- 显示道具头像
        local v = {
            num = data.count,
            isTouch = false,
            modelId = data.modelId,
            resourceTypeSub = data.resourcetypeSub
        }
        v.cardShowAttrs = {
            CardShowAttr.eBorder,
            CardShowAttr.eName,
            CardShowAttr.eNum
        }
        local propHead = createCardNode(v)
        propHead:setPosition(cc.p(460/4/2, 100))
        propHead:setScale(0.9)
        lvItem:addChild(propHead)
        listview:pushBackCustomItem(lvItem)
    end

    return listview
end

function DrawBoxRewardLayer:requestDrawBoxReward()
    local list = {}
    local starboxList = {}
    local roadBoxList = {}
    for i = 1, table.maxn(self.mBoxInfoList) do
        local info = self.mBoxInfoList[i]
        if info.type == 1 then
            table.insert(starboxList, info.boxId)
        elseif info.type == 2 then 
            table.insert(roadBoxList, info.boxId)
        end
    end
    if #starboxList > 0 then
        list["1"] = starboxList
    end
    if #roadBoxList > 0 then
        list["2"] = roadBoxList
    end


    LoadingWait:begin(self)
    HttpRequest(self.mIsNigthmare and "Nightmare" or "Battle", "OneKeyDrawBoxs", {self.mChpaterId, self.mIsNigthmare and starboxList or list},
        function(response)
            LoadingWait:ends()
            if tolua.isnull(self) then return end
            if response and response.Status == 0 and response.Value then
                self.mBattleDataCache:updateChapterInfo(response.Value.Chapter)
                local _ = self.mCallback and self.mCallback()
                ShowRewardGoods(response.Value.BaseGetGameResourceList)
                if not tolua.isnull(self) then
                    self:removeFromParent()
                end
            end
        end
    )
end

return DrawBoxRewardLayer
