--[[
    文件名：YiJiDuoBaoLayer.lua
    描述： 遗迹夺宝界面
    创建人：yejiyun
    创建时间：2016.5.31
-- ]]
require("Data.Rule")
local YiJiDuoBaoLayer = class("YiJiDuoBaoLayer", function(params)
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("遗迹寻宝"),
        closeBtnImage = "c_15.png",
        returnAction = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
            else
                layer:removeFromParent()
            end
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

function YiJiDuoBaoLayer:ctor(params)
    self.mParams = params
	self:createUI()
end

function YiJiDuoBaoLayer:onEnterTransitionFinish()
    --请求消息
    self:requestInfo()
end

--创建界面
function YiJiDuoBaoLayer:createUI()
    --创建背景图
    local sprite = ui.newScale9Sprite("xshd_85.png")
    sprite:setColor(cc.c3b(180, 180, 180))
    sprite:setContentSize(cc.size(960, 472))
    sprite:setAnchorPoint(cc.p(0, 0))
    sprite:setPosition(cc.p(90, 45))
    self.mBgSprite:addChild(sprite)

    --中奖
    self.mWinningLabel = ui.newLabel({
        text = TR("恭喜中奖"),
        size = 23 ,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
    })
    self.mWinningLabel:setVisible(false)
    self.mWinningLabel:setAnchorPoint(cc.p(0.5, 1))
    self.mWinningLabel:setPosition(cc.p(470, self.mBgSize.height - 135))
    self.mBgSprite:addChild(self.mWinningLabel)

    --帮助按钮
    local helpBtn = ui.newButton({
        normalImage = "xshd_86.png",
        position = cc.p(170, 430),
        clickAction = function()
            require("Data.Rule")
            ui.showRole(RuleDescription.eYiYuanDuoBao.desInfor)
        end
    })
    self.mBgSprite:addChild(helpBtn)
    
    --领取按钮
    self.mGetBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("领取"),
        position = cc.p(self.mBgSize.width / 2 - 130, 85),
        clickAction = function()
            if NetworkResData:getCurrentTime() > self.mData.DrawEndTime then 
                ui.showFlashView({text = TR("活动已结束")})
                return 
            end
            if self.mData.YiYuanDrawNums.Status == 0 then 
                ui.showFlashView({text = TR("您没有参加活动,不能领取奖励")})
            elseif self.mData.YiYuanDrawNums.Status == 1 then 
                self:requestGetReward()
            elseif self.mData.YiYuanDrawNums.Status == 2 then 
                ui.showFlashView({text = TR("您已经领取了奖励")})
            end
        end
    })
    self.mBgSprite:addChild(self.mGetBtn)
    self.mGetBtn:setVisible(false)

    --夺宝
    self.mJoinBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("去寻宝"),
        position = cc.p(self.mBgSize.width / 2 - 130, 85),
        clickAction = function()
            if self.mData.Status == 0 then
                if self.mData.GamePoint < self.mData.NeedGamePoint then 
                    local messageBox
                    messageBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("提示"),
                    content = TR("\n\n\n          充值不足是否立即去充值"),
                    leftBtnTitle = TR("去充值"),
                    rightBtnTitle = TR("取消"),
                    leftBtnCallback = function()
                        game.replaceScene(require("Store.RechargeScene").new(function()
                            local scene = require("Home.HomeScene").new()
                            local layer 
                            layer = require("TimedActivity.YiJiDuoBaoLayer").new({
                                isCheck = true,
                                returnCallback = function(layer)
                                    scene:refreshPage()
                                    layer:removeFromParent()
                                end,
                                })
                            scene:addChild(layer, 100)
                            game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
                        end), "CCtransitionCrossFade", 0.3)
                    end,
                    rightBtnCallback = function(target)
                        target:removeFromParent()
                    end,
                    })
                    self:addChild(messageBox)
                else
                    self:requestJoin()
                end
            elseif self.mData.Status == 1 then 
                ui.showFlashView({text = TR("您已经参与了活动")})
            end
        end
    })
    self.mJoinBtn:setVisible(false)
    self.mBgSprite:addChild(self.mJoinBtn)

    --参与人数
    self.mJoinNumLabel = ui.newLabel({
        text = TR("{FFFFFF}"),
        size = 23,
        color = ColorList.ccGold,
    })
    self.mJoinNumLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mJoinNumLabel:setPosition(cc.p(300, 135))
    self.mBgSprite:addChild(self.mJoinNumLabel)

    --倒计时
    self.mLeftTimeLabel = ui.newLabel({
        text = TR("{FFFFFF}"),
        size = 23,
        color = ColorList.ccGold,
    })
    self.mLeftTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mLeftTimeLabel:setPosition(cc.p(700, 145))
    self.mBgSprite:addChild(self.mLeftTimeLabel)

    --充值提示
    self.mCharegTipLabel = ui.newLabel({
        text = TR("{FFFFFF}"),
        size = 21,
        color = ColorList.ccGold,
    })
    self.mCharegTipLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mCharegTipLabel:setPosition(cc.p(530, 110))
    self.mBgSprite:addChild(self.mCharegTipLabel)

    --充值金额
    self.mChargeLabel = ui.newLabel({
        text = TR("{FFFFFF}"),
        size = 21,
        color = ColorList.ccGold,
    })
    self.mChargeLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mChargeLabel:setPosition(cc.p(530, 85))
    self.mBgSprite:addChild(self.mChargeLabel)

    --号码
    self.mNumLabel = ui.newLabel({
        text = TR("{FFFFFF}"),
        size = 21,
        color = ColorList.ccGold,
    })
    self.mNumLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mNumLabel:setPosition(cc.p(530, 60))
    self.mBgSprite:addChild(self.mNumLabel)

    --获奖界面
    --self:createWinnerView()
    --奖励界面
    self:createRewardView()

    --皮卡丘
    local sprite = ui.newSprite("xshd_84.png")
    sprite:setPosition(cc.p(220, 190))
    self.mBgSprite:addChild(sprite)
end

--创建获奖玩家界面
function YiJiDuoBaoLayer:createWinnerView()
	--容器
	local size = cc.size(300, 400)
    local itemSize = cc.size(size.width, 110)
	local widget = ccui.Widget:create()
    widget:setAnchorPoint(cc.p(0, 1))
	widget:setContentSize(size)
	widget:setPosition(cc.p(710, 500))
	--提示
	local tipLabel = ui.newLabel({
        text = TR(""),
        size = 25 ,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_TOP
    })
    tipLabel:setAnchorPoint(cc.p(0.5, 1))
    tipLabel:setPosition(cc.p(size.width / 2, size.height))
    widget:addChild(tipLabel)

    local function cellHandlerFunc(parent, index, model, nextcall)
        --头像
        local headCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId = model.HeadImageId or 0, 
            cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eRank},
            isTouch = false,
            fashionModelId = model.fashionModelId, 
            PVPInterLv = model.pVPInterLv,
        })
        headCard:setAnchorPoint(cc.p(0, 0.5))
        headCard:setPosition(cc.p(25, itemSize.height / 2))
        parent:addChild(headCard)
        --号码
        local numLabel = ui.newLabel({ 
        text = model.ID and string.format(TR("参与号码%d"), model.ID) or TR(""),
        size = 22 ,
        color = ColorList.ccGold,
        })
        numLabel:setAnchorPoint(cc.p(0, 0.5))
        numLabel:setPosition(cc.p(150, itemSize.height - 25))
        parent:addChild(numLabel)
        --玩家名字
        local nameLabel = ui.newLabel({ 
        text = model.Name or TR(""),
        size = 22 ,
        color = ColorList.ccGold,
        })
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        nameLabel:setPosition(cc.p(150, itemSize.height - 55))
        parent:addChild(nameLabel)
        --公会名
        local guildNameLabel = ui.newLabel({ 
        text = model.GuildName or TR(""),
        size = 22 ,
        color = ColorList.ccGold,
        })
        guildNameLabel:setAnchorPoint(cc.p(0, 0.5))
        guildNameLabel:setPosition(cc.p(150, itemSize.height - 85))
        parent:addChild(guildNameLabel) 
    end

    --获奖列表
    local listView = ui.newListView({
        direction= "vertical",
        viewSize = cc.size(size.width, size.height - 107),
        margin = 1,
        itemSize = itemSize,
        itemCount = 0,
        cellHandler= cellHandlerFunc,
    })
    listView:setAnchorPoint(cc.p(0.5, 1))
    listView:setPosition(cc.p(size.width / 2, size.height - 35))
    widget:addChild(listView)

    --更新标题
    function widget:updateTitle(text)
        tipLabel:setString(text)
    end
    --更新获奖列表
    function widget:reloadData(data)
        if #data > 0 then 
            listView:reloadData(data)
        end
    end
    self.mBgSprite:addChild(widget)
    self.mWinnerView = widget
end

--创建奖励列表
function YiJiDuoBaoLayer:createRewardView()
	--容器
	local size = cc.size(620, 300)
	local widget = ccui.Widget:create()
    widget:setAnchorPoint(cc.p(0, 1))
	widget:setContentSize(size)
	widget:setPosition(cc.p(self.mBgSize.width / 2 - size.width / 2, 490))

    --最终大奖容器
    local winningSize = cc.size(size.width, 150)
    local winingWidget = ccui.Widget:create()
    winingWidget:setAnchorPoint(cc.p(0.5, 1))
    winingWidget:setContentSize(winningSize)
    winingWidget:setPosition(cc.p(winningSize.width / 2, size.height))
    widget:addChild(winingWidget)

    --背景
    local bgSprite = ui.newScale9Sprite("xshd_87.png")
    bgSprite:setContentSize(winningSize)
    bgSprite:setPosition(cc.p(winningSize.width / 2, winningSize.height / 2))
    winingWidget:addChild(bgSprite)

	--最终大奖
	local winningRewardLabel = ui.newLabel({
        text = TR("本期大奖"),
        size = 25 ,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
    })
    winningRewardLabel:setAnchorPoint(cc.p(0.5, 1))
    winningRewardLabel:setPosition(cc.p(winningSize.width / 2, winningSize.height - 10))
    winingWidget:addChild(winningRewardLabel)

    local function cellHandlerFunc(parent, index, model, nextcall)
         local goodsCard = createCardNode({
            resourceTypeSub = model.ResourceTypeSub, 
            modelId = model.ModelId,
            num = model.Count,
            isTouch = true,
            cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eNum}
          })
         goodsCard:setPosition(cc.p(parent:getContentSize().width / 2 , parent:getContentSize().height / 2))
         parent:addChild(goodsCard)
    end

    --大奖列表
    local winningRewardListView = ui.newListView({
        direction = "horizontal",
        viewSize = cc.size(winningSize.width - 20, 110),
        margin = 1,
        itemSize = cc.size(110, 110),
        itemCount = 0,
        cellHandler = cellHandlerFunc,
    })
    winningRewardListView:setAnchorPoint(cc.p(0.5, 1))
    winningRewardListView:setPosition(cc.p(winningSize.width / 2, winningSize.height - 40))
    winingWidget:addChild(winningRewardListView)


    --参与奖容器
    local joinSize = cc.size(size.width, 155)
    local joinWidget = ccui.Widget:create()
    joinWidget:setAnchorPoint(cc.p(0.5, 1))
    joinWidget:setContentSize(joinSize)
    joinWidget:setPosition(cc.p(size.width / 2, size.height - winningSize.height - 10))
    widget:addChild(joinWidget)

    --背景
    local bgSprite = ui.newScale9Sprite("xshd_87.png")
    bgSprite:setContentSize(joinSize)
    bgSprite:setPosition(cc.p(joinSize.width / 2, joinSize.height / 2))
    joinWidget:addChild(bgSprite)

    --参与
    local joinRewardLabel = ui.newLabel({
        text = TR("参与奖"),
        size = 25 ,
        color = ColorList.ccGold,
        align = ui.TEXT_ALIGN_CENTER,
    })
    joinRewardLabel:setAnchorPoint(cc.p(0.5, 1))
    joinRewardLabel:setPosition(cc.p(joinSize.width / 2, joinSize.height - 10))
    joinWidget:addChild(joinRewardLabel)

    -- 参与奖列表
    local joinRewardListView = ui.newListView({
        direction = "horizontal",
        viewSize = cc.size(joinSize.width - 20, 110),
        margin = 1,
        itemSize = cc.size(110, 110),
        itemCount = 0,
        cellHandler = cellHandlerFunc,
    })
    joinRewardListView:setAnchorPoint(cc.p(0.5, 1))
    joinRewardListView:setPosition(cc.p(joinSize.width / 2, joinSize.height - 40))
    joinWidget:addChild(joinRewardListView)

    --更新界面
    function widget:update(data)
        winningRewardListView:setContentSize(cc.size(math.min(#data.ResourceList * 110, size.width - 60), 110))
        winningRewardListView:reloadData(data.ResourceList)
        joinRewardListView:reloadData(data.CResourceList)
        joinRewardListView:setContentSize(cc.size(math.min(#data.CResourceList * 110, size.width - 60), 110))
    end
    self.mBgSprite:addChild(widget)
    self.mRewardView = widget
    self.mRewardView:setVisible(false)
end

--刷新界面
function YiJiDuoBaoLayer:refreshView()
    local value = self.mData
    self.mRewardView:setVisible(true)
    if value.JoinNum ~= 0 then 
        self.mNumLabel:setString(string.format(TR("您的参与号码{FFFFFF}:%d"), value.JoinNum))
    end
    self.mJoinBtn:loadTextureNormal(value.Status == 1 and "c_84.png" or "c_7.png")
    self.mJoinBtn:loadTexturePressed(value.Status == 1 and "c_84.png" or "c_7.png")
    self.mJoinBtn:setTitleText(value.Status == 1 and TR("已参加") or TR("去寻宝"))
    self.mGetBtn:loadTextureNormal(value.YiYuanDrawNums.Status == 1 and "c_7.png" or "c_84.png")
    self.mGetBtn:loadTexturePressed(value.YiYuanDrawNums.Status == 1 and "c_7.png" or "c_84.png")
    self.mGetBtn:setTitleText((value.YiYuanDrawNums.Status == 2 and TR("已领取")) or (value.YiYuanDrawNums.Status == 0 and TR("不能领取")) or TR("领取"))
    self.mWinningLabel:setVisible(value.Status == 2 and true or false)
    self.mRewardView:update(value.YiYuanDrawNums)
    --self.mWinnerView:reloadData(value.WinPlayers)
    self.mJoinNumLabel:setString(string.format(TR("当前参与人数:{FFFFFF} %d/%d"), value.Num, value.FakeMin))
    self.mCharegTipLabel:setString(string.format(TR("活动期间内充值#FFFFFF%d#FFF54F元即可参与该活动"), value.NeedGamePoint))
    self.mChargeLabel:setString(string.format(TR("已充值{FFFFFF}%d/%d#FFF54F元"), value.GamePoint, value.NeedGamePoint))
    self.mLeftTimeLabel:stopAllActions()

    local curTime = NetworkResData:getCurrentTime()
    if curTime < value.EndTime then 
        self.mJoinBtn:setVisible(true)
        self.mGetBtn:setVisible(false)
        --self.mWinnerView:updateTitle(TR("上期大奖得主"))
        self.mLeftTimeLabel:setString(string.format(TR("参与活动倒计时: {FFFFFF}%s"), formatTime(value.EndTime - NetworkResData:getCurrentTime())))
        schedule(self.mLeftTimeLabel, function()
            if self.mLeftTimeLabel then 
                local lastTime = value.EndTime - NetworkResData:getCurrentTime()
                if lastTime <= 0 then
                    self.mLeftTimeLabel:stopAllActions()
                    self.mLeftTimeLabel:setString(TR("参与活动时间已结束"))
                    --再次请求数据
                    self.mLeftTimeLabel:runAction(cc.Sequence:create({cc.DelayTime:create(2), cc.CallFunc:create(function()
                        self:requestInfo()
                    end)}))
                else
                    self.mLeftTimeLabel:setString(string.format(TR("参与活动倒计时: {FFFFFF}%s"), formatTime(math.round(lastTime))))
                end
            end
        end, 1)
    elseif curTime < value.DrawEndTime then 
        self.mJoinBtn:setVisible(false)
        self.mGetBtn:setVisible(true)
        --self.mWinnerView:updateTitle(TR("本期大奖得主"))
        self.mLeftTimeLabel:setString(string.format(TR("领取奖励倒计时: {FFFFFF}%s"), formatTime(value.DrawEndTime - NetworkResData:getCurrentTime())))
        schedule(self.mLeftTimeLabel, function()
            if self.mLeftTimeLabel then 
                local lastTime  = value.DrawEndTime - NetworkResData:getCurrentTime()
                if lastTime <= 0 then 
                   self.mLeftTimeLabel:stopAllActions()
                   self.mLeftTimeLabel:setString(TR("领取奖励时间已结束"))
                else
                    self.mLeftTimeLabel:setString(string.format(TR("领取奖励倒计时: {FFFFFF}%s"), formatTime(math.round(lastTime))))
                end
            end
        end, 1)
    else
        --self.mWinnerView:updateTitle(TR("本期大奖得主"))
        self.mLeftTimeLabel:setString(TR("活动已结束"))
    end
end

--请求参与
function YiJiDuoBaoLayer:requestJoin()
    LoadingWait:begin(self)
    HttpRequest("YiYuan", "Join", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then 
            if self.mData.Status == 0 then 
                self.mData.JoinNum = response.Value.JoinNum
                ui.showFlashView({text = TR("成功参与活动")})
                self.mData.Status = 1 --已参与
                self:refreshView()
            end
        end
    end)
end  

--加载数据
function YiJiDuoBaoLayer:loadData(response)
    self.mData = response.Value
end

--数据请求
function YiJiDuoBaoLayer:requestInfo()
    LoadingWait:begin(self)
  	HttpRequest("YiYuan", "GetInfo", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self:loadData(response)
            self:refreshView()
            if self.mParams.isCheck then --充值后自动参与活动
                if self.mData.Status == 0 and self.mData.GamePoint >= self.mData.NeedGamePoint then 
                    self:requestJoin()    
                end
            end
        end
    end)
end  

--获取奖励请求
function YiJiDuoBaoLayer:requestGetReward()
    LoadingWait:begin(self)
    HttpRequest("YiYuan", "DrawReward", {self.mData.ID}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then 
            self.mData.YiYuanDrawNums.Status = 2 
            response.Value.BaseGetGameResourceList = response.Value.BaseGetGameResourceList or {{}}
            if table.nums(response.Value.BaseGetGameResourceList[1] or {}) > 0 then
                ShowRewardGoods(response.Value.BaseGetGameResourceList)
            end
            self:refreshView()
        end
    end)	
end  

return YiJiDuoBaoLayer
