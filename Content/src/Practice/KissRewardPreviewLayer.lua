--[[
    文件名：KIssRewardPreviewLayer
	描述：校花之吻的奖励预览界面
	创建人：黄涛（大）
	创建时间：2014.06.24
-- ]]
require("Config.VipModel")
require("Config.XhzwRewardRefreshPriceRelation")
require("Config.XhzwRewardModel")

local KissRewardPreviewLayer = class("KissRewardPreviewLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "xyzy_42.jpg",
        closeBtnImage = "c_15.png",
    }))
end)

--[[
--参数
   isOpenRefresh:是否开启刷新
   goodList:物品列表
   integral:当前亲密度
   rewardRefreshCount:当前奖励刷新的次数
   callBack:刷新奖励后刷新钻石
-- ]]
function KissRewardPreviewLayer:ctor(isOpenRefresh, goodList, integral, rewardRefreshCount, callBack)
    self.mCallBack = callBack
    self.integral = integral
    self.mRewardRefreshCount = rewardRefreshCount
    self.isOpenRefresh = isOpenRefresh
    self.mGoodsList = goodList

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            self:enterTransitionFinish()
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)

end
function KissRewardPreviewLayer:enterTransitionFinish()
    --设置标题位置
    --self.mTitleLabel:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height * 0.87))
    --self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
--
    --local mountain = cc.Sprite:create("c_72.png")
    --mountain:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height * 0.9))
    --self.mBgSprite:addChild(mountain)
--
    ----标题
    --local title = cc.Sprite:create("c_20.png")
    --self.mBgSprite:addChild(title)
    --title:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.85))
--
    ----    --粉红色背景图
    ----    local bgSprite2 = cc.Sprite:create("xhzw_5.png")
    ----    self.mBgSprite:addChild(bgSprite2)
    ----    bgSprite2:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height / 2 - 20))
    --奖励物品轮廓曲线
    local line = cc.Sprite:create("xyzy_12.png")
    self.mBgSprite:addChild(line)
    line:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height / 2 + 30))

    --刷新按钮
    self.mRefreshButoon = ui.newButton({
        normalImage = "c_7.png",
        text = TR("刷新"),
        --fontSize = 28,
        scale = 0.9,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("提示"),
                closeBtnImage = "c_15.png",
                leftBtnTitle = TR("取消"),
                rightBtnTitle = TR("确定"),
                content = TR("刷新后，奖励内容会发生改变，是否确定刷新？"),
                rightBtnCallback = function(target,BgSprite,mBgSize)
                    self:requestRefresh()
                    target:removeFromParent()
                end,
                DIYUiCallback = function(target,BgSprite,mBgSize)
                end
            })
            self:addChild(messageBoxLayer)


--            self:requestRefresh()
        end,
        position = cc.p(self.mBgSize.width * 0.35, self.mBgSize.height * 0.07),
    })

    --领取奖励按钮
    local getReward = ui.newButton({
        normalImage   = "c_7.png",
        text = TR("领取奖励"),
        --fontSize = 28,
        scale = 0.9,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:requestGetReward()
        end,
        position = cc.p(self.mBgSize.width * 0.65, self.mBgSize.height * 0.07),
    })
    self.mBgSprite:addChild(getReward)
    self.mBgSprite:addChild(self.mRefreshButoon)

    -- 当前亲密度
    self.mintegralLable = ui.newLabel({
        text = string.format("{00bb00}"..TR("当前愿望值:").."{ffffff}%d", self.integral),
        font = _FONT_PANGWA,
        size = 20,
    })
    self.mintegralLable:setPosition(cc.p(self.mBgSize.width * 0.65, self.mBgSize.height * 0.13))
    self.mBgSprite:addChild(self.mintegralLable)

    --刷新消耗
    self.mRefreshCharge = ui.newLabel({
        text = TR("免费刷新"),
        font = _FONT_PANGWA,
        color = ColorList.ccWhite,
        size = 20,
    })
    self.mRefreshCharge:setPosition(cc.p(self.mBgSize.width * 0.35, self.mBgSize.height * 0.13))
--    self.mRefreshCharge:setColor(cc.c3b(0,0,0))
    self.mBgSprite:addChild(self.mRefreshCharge)

    local tempSprite = ui.newSprite("xyzy_41.png")
    tempSprite:setPosition(cc.p(570,400))
    self.mBgSprite:addChild(tempSprite)

    tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(
            cc.ScaleTo:create(1,0.9),
            cc.ScaleTo:create(1,1)
        )))

    self.mGoodNode = cc.Node:create()
    self.mBgSprite:addChild(self.mGoodNode)

    --当前运行的场景
    self.mCurrentscene = cc.Director:getInstance():getRunningScene()

    self:refreshUi()
    --刷新的道具
    self:refreshInfor()
end


--奖励刷新状态
function KissRewardPreviewLayer:refreshInfor()

    if  self.mRewardRefreshCount == 0 then
        self.mRefreshCharge:setString(TR("免费刷新"))
    else
        if XhzwRewardRefreshPriceRelation.items[self.mRewardRefreshCount] then
            local value = XhzwRewardRefreshPriceRelation.items[self.mRewardRefreshCount].diamond
            self.mRefreshCharge:setString(string.format("{%s}{ffffff}:%d", GetPlayerAttrImage(ResourcetypeSub.eDiamond), value))
        else
            local value = VipModel.items[NetworkResData:getPlayerInfo(false).Vip].XHZWRewardRefreshMaxNum

            if self.mRewardRefreshCount > value then
                self.mRefreshCharge:setString("{ffffff}"..TR("刷新次数达到上限"))
            else
                local diamond = XhzwRewardRefreshPriceRelation.items[XhzwRewardRefreshPriceRelation.items_count].diamond
                self.mRefreshCharge:setString(string.format("{%s}{00bb00}:%d", GetPlayerAttrImage(ResourcetypeSub.eDiamond), diamond))
            end
        end
    end
end

--兑换物品界面
function KissRewardPreviewLayer:refreshUi()

    local positionList = {
        cc.p(390,495),
        cc.p(173,480),
        cc.p(173,205),
        cc.p(390,250),
        cc.p(570,205),
        cc.p(750,250),
        cc.p(965,205),
        cc.p(965,495),
        cc.p(750,495),
        cc.p(570,400),
--        cc.p(285,420),
    }
    self.mGoodNode:removeAllChildren()

    --可领取的物品
    self.mCanGetGood  = {}
    local rewards = {}
    for index, v in ipairs(self.mGoodsList) do
        if v.RewardStatus == 1 then
            table.insert(self.mCanGetGood, v)
        end
        rewards[#rewards + 1] = {slot = tonumber(v.RewardId) or index, index = index, reward = v}
    end
    table.sort(rewards, function(a, b)
        if a.slot == b.slot then
            return a.index < b.index
        end
        return a.slot < b.slot
    end)

    local function renderCard(i, v)
        local goods = type(v.RewardResource) == "string" and splitStrBySep(v.RewardResource, ",") or {}
        local resourceTypeSub, modelId, num = tonumber(goods[1]), tonumber(goods[2]), tonumber(goods[3])
        if not (resourceTypeSub and modelId and num) then
            print("[KissRewardPreview] card", i, "invalid RewardResource", v.RewardResource)
            return
        end
        local goodsCard = createCardNode({resourceTypeSub = resourceTypeSub, modelId = modelId, num = num,cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder}, isTouch = true, nameOutlineColor = ColorList.ccOutline})
        goodsCard:setPosition(positionList[i])
        self.mGoodNode:addChild(goodsCard)

        if i == 10 then
            local special = cc.Sprite:create("xyzy_11.png")
            if special then
                goodsCard:addChild(special)
                special:setPosition(cc.p(goodsCard:getContentSize().width * 0.5, goodsCard:getContentSize().height * 0.5))
            end
        end

        --需要积分
        local intergralLable = ui.newLabel({
            text        = TR("愿望值:"),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 20,
        })
        intergralLable:setPosition(cc.p(positionList[i].x - 15, positionList[i].y - 90))
        self.mGoodNode:addChild(intergralLable)

        local intergral= ui.newLabel({
            text = XhzwRewardModel.items[i].needIntegral,
            font = _FONT_PANGWA,
            size = 22,
            color = ColorList.ccGreen,
            needOutLine = true,
        })
        intergral:setAnchorPoint(cc.p(0,0.5))
        intergral:setPosition(cc.p(positionList[i].x + intergralLable:getContentSize().width / 2 -10, positionList[i].y - 90))
        self.mGoodNode:addChild(intergral)

--
--        -- 名字底图
--        local nameSprite = cc.Sprite:create("xhzw_7.png")
--        self.mGoodNode:addChild(nameSprite)
--        nameSprite:setAnchorPoint(cc.p(0.5, 0))
--        nameSprite:setPosition(cc.p(positionList[i].x, positionList[i].y - 70))

--        --名字
--        local name = CCLabelTTF:create(GetResourceName(goods[1], goods[2]), _FONT_DEFAULT , 18)
--        name:setPosition(cc.p(positionList[i].x, positionList[i].y - 70))
--        name:setAnchorPoint(cc.p(0.5, 0))
--        self.mGoodNode:addChild(name)

--        local lablelist = {TR("已领取"),TR("未领取"),TR("不能领取")}
        --领取标识
        local tagLable =  CCLabelTTF:create("", _FONT_DEFAULT , 18)
        tagLable:setPosition(cc.p(positionList[i].x, positionList[i].y + 70))
        tagLable:setAnchorPoint(cc.p(0.5, 0))
        self.mGoodNode:addChild(tagLable)

        if v.RewardStatus == 1 then
            local canGet = cc.Sprite:create("xyzy_38.png") or ui.newLabel({
                text = TR("可领取"),
                font = _FONT_DEFAULT,
                size = 18,
            })
            goodsCard:addChild(canGet,100)
            canGet:setPosition(cc.p(goodsCard:getContentSize().width * 0.7, goodsCard:getContentSize().height * 0.93))
        elseif v.RewardStatus == 2 then
            local getSprite = cc.Sprite:create("dwdh_6.png")
            local badgePosition = cc.p(goodsCard:getContentSize().width * 0.23, goodsCard:getContentSize().height * 0.93)
            local lingqu =  ui.newLabel({
                text = "{ffffff}"..TR("已领取"),
                font = _FONT_DEFAULT,
                needShadow = true,
                size = 24,
            })
            lingqu:setRotation(-25)
            if getSprite then
                goodsCard:addChild(getSprite,100)
                getSprite:setPosition(badgePosition)
                lingqu:setPosition(cc.p(getSprite:getContentSize().width * 0.5, getSprite:getContentSize().height * 0.45))
                getSprite:addChild(lingqu)
            else
                lingqu:setPosition(badgePosition)
                goodsCard:addChild(lingqu,100)
            end

        elseif v.RewardStatus == 3 then
--            tagLable:setString(lablelist[3])
        end
    end

    local function cardTraceback(err)
        if debug and debug.traceback then
            return debug.traceback(tostring(err), 2)
        end
        return tostring(err)
    end

    for _, entry in ipairs(rewards) do
        local i = entry.slot
        if positionList[i] and XhzwRewardModel.items[i] then
            local ok, err = xpcall(function()
                renderCard(i, entry.reward)
            end, cardTraceback)
            if not ok then
                print("[KissRewardPreview] card", i, err)
            end
        end
    end

    --刷新当前积分
    self.mintegralLable:setString(string.format("{00bb00}"..TR("当前愿望值:").."{ffffff}%d", self.integral))

    self:refreshInfor()

end
--请求刷新网络函数
function KissRewardPreviewLayer:requestRefresh()


--    --VIP刷新上限次数
    local type = 0
    if self.mRewardRefreshCount == 0 then
        type = 1
    else
        type = 3
    end
    LoadingWait:begin(self)
    HttpRequest("Xhzw","RefreshXhzwRewardList", {type}, handler(self, self.responseRefresh))

end

--奖励刷新网络函数
function KissRewardPreviewLayer:responseRefresh(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mGoodsList = event.Value.XhzwRewardInfo
        self.mRewardRefreshCount = event.Value.RewardRefreshCount
        self:refreshUi()
        if self.mCallBack then
            self.mCallBack(self.mRewardRefreshCount, event.Value.XhzwRewardInfo)
        end
    end

end


--领取奖励网络函数


function KissRewardPreviewLayer:requestGetReward()
    if #self.mCanGetGood <=0 then
        ui.showFlashView({parent = self, text = TR("没有奖励可领取！")})
        return
    end

    if checkBagSpace() == false then
        return
    end

    LoadingWait:begin(self)
    HttpRequest("Xhzw","ReceiveRewardForOneKey", nil, handler(self, self.reponseGetReward))

end

function KissRewardPreviewLayer:reponseGetReward(event)
    LoadingWait:ends()
    if event and event.Status == 0 then

        self.mGoodsList = event.Value.XhzwRewardInfo
        self.integral = event.Value.Integral

        self:refreshUi()

        local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("奖励"),
            closeBtnImage = "c_15.png",
            middleBtnTitle = TR("确定"),
            DIYUiCallback = function(target,BgSprite,mBgSize)
            end
        })
        self:addChild(messageBoxLayer)
        messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList)

        --刷新主界面的小红点
        self.mCurrentscene:changeRedWaring(event.Value.Integral, event.Value.XhzwRewardInfo)


        --刷新钻石
        if self.mCallBack then
            self.mCallBack()
        end
    end

end

return KissRewardPreviewLayer
