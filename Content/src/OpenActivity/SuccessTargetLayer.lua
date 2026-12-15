--[[
--    文件名：SuccessTargetLayer.lua
--    描述：七日大奖UI界面模块
--    创建人：肖湘
--    创建时间：2015-07-28
--]]

--本地数据
local serverInfo

--构建7日大奖的配置数据
local sevenDayInfo -- {[1] = {[1] = }    }

--构建7日奖励之后 成绩奖励的数据
local afterSeventDayInfo -- {[1] = {[1] = }    }

--保存下参数
local localParm

--按钮和背景图的信息
local buttonPairs = {
    {["btImage"] = "7rdj_13.png",["bgImage"] = "7rdj_6.jpg"},
    {["btImage"] = "7rdj_14.png",["bgImage"] = "7rdj_7.jpg"},
    {["btImage"] = "7rdj_15.png",["bgImage"] = "7rdj_8.jpg"},
    {["btImage"] = "7rdj_16.png",["bgImage"] = "7rdj_9.jpg"},
    {["btImage"] = "7rdj_17.png",["bgImage"] = "7rdj_10.jpg"},
    {["btImage"] = "7rdj_18.png",["bgImage"] = "7rdj_11.jpg"},
    {["btImage"] = "7rdj_19.png",["bgImage"] = "7rdj_12.jpg"},
}

--按钮和背景图的信息 ,, 成就奖励背景
local buttonPairs_next = {
    {["btImage"] = "kfhd_12.png",["bgImage"] = "kfhd_11.jpg"},
    {["btImage"] = "kfhd_8.png",["bgImage"] = "kfhd_7.jpg"},
    {["btImage"] = "kfhd_10.png",["bgImage"] = "kfhd_9.jpg"},
    {["btImage"] = "kfhd_6.png",["bgImage"] = "kfhd_5.jpg"},
    {["btImage"] = "kfhd_14.png",["bgImage"] = "kfhd_13.jpg"},
    {["btImage"] = "kfhd_19.png",["bgImage"] = "kfhd_18.jpg"},
}


--分组信息，保存分组内活动ID和按钮图 背景图
local group = {
    {["title"] = TR("活跃达人"),["id"] = {4903,4901,4902,4916},["image"] = buttonPairs[1],},
    {["title"] = TR("修炼达人"),["id"] = {4914,4920,4908,4924,4925},["image"] = buttonPairs[2],},
    {["title"] = TR("挑战达人"),["id"] = {4909,4910,4912,4913,4917},["image"] = buttonPairs[3],},
    {["title"] = TR("培养达人"),["id"] = {4905,4906,4915,4918,4919},["image"] = buttonPairs[4],},
    {["title"] = TR("消费达人"),["id"] = {4921,4922,4904,4911,4923},["image"] = buttonPairs[5],},
}


local SuccessTargetLayer = class("SuccessTargetLayer", function(param)
    return require("Common.ModalColorLayer").new({
        bgImage = "xsrw_1.jpg",
        title = TR(""),
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        needDealMargin = false,
        --showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        onCloseCallback = function(self)
            --关闭按钮执行不同的操作
            if self.onCloseCallback then
                self.onCloseCallback()
            end

            self:removeFromParent()

        end,
        isEnterAction = (not param.doNotAni),
        enterActionFunc = function(self)
            self:requestServer()
        end
    })
end)

--[[
-- 参数
    param 中各项为：
    {
        onCloseCallback: 关闭该页面时通知调用者的回调函数
    }
 ]]
function SuccessTargetLayer:ctor(param)
    self.onCloseCallback = param.onCloseCallback

    localParm = param

    --初始化数据
    sevenDayInfo = nil
    afterSeventDayInfo = nil


    -- body
    --self:requestServer()
    -- body
    --self:changeBgImage("c_27.png")

    if param.doNotAni then
        self:requestServer()
    end

end

-- 添加溜边提示效果
-- params.parent        节点
-- params.pos           位置
local function addLiubianHint(params)
    local node = cc.Node:create()
    node:setPosition(params.pos)
    --node:setAlphaThreshold(0.5)
    -- node:setInverted(true)
    params.parent:addChild(node)

    local scentiSprite = cc.Sprite:create("ui_tishikuang_suduxian_mask.png")
    scentiSprite:setPosition(0, 0)
    --node:setStencil(scentiSprite)

    local heightDv2 = 105 / 2 - 28


    local sprite1 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite1:setAnchorPoint(cc.p(0.5, 0))
    sprite1:setPosition(5, heightDv2)
    node:addChild(sprite1)

    local sprite3 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite3:setAnchorPoint(cc.p(0.5, 0))
    sprite3:setRotation(180)
    sprite3:setPosition(5, -heightDv2)
    node:addChild(sprite3)

    sprite1:setScaleX(0.8)
    sprite3:setScaleX(0.8)

    return node
end


--获取服务器数据
function SuccessTargetLayer:requestServer( ... )

    LoadingWait:begin()
    HttpRequest("SuccessTargetInfo", "GetInfo", {}, function( response )
                -- body
                LoadingWait:ends()
                if response and response.Status == 0 then
                    serverInfo = response.Value

                    --排序 可能会有不存在的tagertID 数组是不连续的
                    local t = {}
                    for k,v in pairs(serverInfo.TargetList) do
                        t[v.TargetId] = v
                    end
                    serverInfo.TargetList = t


                    local curDay
                    for k,v in pairs(SuccessTimeModel.items) do
                        if not v.isSuccess then
                            --超过天数使用最后一天的数据
                            curDay = v.openDay
                            if serverInfo.Day == v.openDay then
                                break
                            end
                        end
                    end

                    --如果可领取奖励中有当天的奖励 替换 serverInfo.FinishTargetCount 和 serverInfo.TotalTargetCount
                    for k,v in pairs(serverInfo.DrawDay) do
                        if v.Day == curDay then
                            serverInfo.FinishTargetCount = v.FinishTargetCount
                            serverInfo.TotalTargetCount = v.TotalTargetCount
                            break
                        end
                    end


                    --处理 DrawNums 为字符串的问题 进行排序
                    --领取的奖励排序
                    for k,v in pairs(serverInfo.TargetList) do
                        --新增可领取的项目总数 不能用DrawNums 计数
                        v.totalDrawNum = 0
                        local str = splitStrBySep(v.DrawNums, ",")
                        v.DrawNums = {}
                        for x,y in pairs(str) do
                            v.DrawNums[tonumber(y)] = tonumber(y)
                            v.totalDrawNum = v.totalDrawNum + 1
                        end
                    end

                    --[[serverInfo.IfDraw = 0
                    serverInfo.Day = 5
                    serverInfo.EndDate = NetworkResData:getCurrentTime() + 10000]]

                     --serverInfo.IfDraw = 1
                     --[[serverInfo.DrawDay[1] = {}
                     serverInfo.DrawDay[1].Day = 1]]

                     self:changeBgImage("c_27.png")

                    if serverInfo.IfDraw == 0 then
                        --未领取创建7日大奖
                        --需要玩家手动领取奖励
                        self:createTimeAchievement()
                    else
                        --已经领取创建成就奖励
                        self:createAchievement()
                    end

                end

            end
    )
end


 --创建右边奖励列表的背景图
function SuccessTargetLayer:changeBgImage(imageStr)
    if self.awardListBg and not tolua.isnull(self.awardListBg) then
        local texture = cc.Director:getInstance():getTextureCache():addImage(imageStr)
        self.awardListBg:setTexture(texture)
    else
        self.awardListBg = cc.Sprite:create(imageStr)
        self.mBgSprite:addChild(self.awardListBg)
        self.awardListBg:setPosition(675,203)
        self.awardListBg:setOpacity(150)
        if serverInfo.IfDraw == 1 then
            self.awardListBg:setContentSize(880,484)
            self.awardListBg:setPosition(675,265)
        else
            self.awardListBg:setContentSize(880,360)
        end
    end
end

--按钮效果函数 左边的的按钮
function SuccessTargetLayer:focusButton(button,focus)
    if not button then
        return
    end


    if focus then
        button:loadTextureNormal("kfhd_29.png")
        button:loadTexturePressed("kfhd_29.png")
    else
        button:loadTextureNormal("kfhd_30.png")
        button:loadTexturePressed("kfhd_30.png")
    end

end



--创建7日大奖UI 限时奖励
function SuccessTargetLayer:createTimeAchievement( ... )
    -- body
    --根据配置文件创建UI

    --创建开服大奖的图标
    local titleSprite = cc.Sprite:create("kfhd_27.png")
    self.mBgSprite:addChild(titleSprite)
    titleSprite:setPosition(600,530)

    --创建黑色背景条
    local blackLine = cc.Sprite:create("kfhd_31.png")
    self.mBgSprite:addChild(blackLine)
    blackLine:setPosition(580,470)

    --显示描述字符串
    local desLabel = ui.newLabel({
            text = TR("完成当天任务,根据进度领取对应钻石"),
            font = _FONT_PANGWA,
            needOutLine  = true,
            color = ColorList.ccGold,
            size = 22,
        })
    desLabel:setAnchorPoint(cc.p(0,0.5))
    desLabel:setPositionY(blackLine:getContentSize().height*0.5)
    blackLine:addChild(desLabel)

    --当前进度
    local curProgressLabel = ui.newLabel({
            text = TR("当前进度:"),
            font = _FONT_PANGWA,
            needOutLine  = true,
            color = ColorList.ccGold,
            size = 22,
        })
    curProgressLabel:setAnchorPoint(cc.p(0,0.5))
    curProgressLabel:setPositionY(blackLine:getContentSize().height*0.5)
    curProgressLabel:setPositionX(690)
    blackLine:addChild(curProgressLabel)

--    --创建当前的钻石
--    local diamond = ui.newLabel({
--            text = NumberToBigUnit(NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond)),
--            font = _FONT_PANGWA,
--            needOutLine  = true,
--            color = ColorList.ccGreen,
--            size = 18,
--        })
--    diamond:setAnchorPoint(cc.p(0,0.5))
--    diamond:setPosition(desLabel:getContentSize().width + desLabel:getPositionX(),blackLine:getContentSize().height*0.5)
--    blackLine:addChild(diamond)

    self.refreshPlayerInfo = function( ... )
        -- body
--        diamond:setString(NumberToBigUnit(NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond)))
    end

    --显示进度
    local progressStr = ui.newLabel({
                size = 22,
                text = serverInfo.FinishTargetCount .. "/" .. serverInfo.TotalTargetCount,
                outlineColor = ColorList.ccOutline,
                color = ColorList.ccWhite,
                needOutLine  = true,
                font  = _FONT_PANGWA,
            })
    progressStr:setAnchorPoint(cc.p(0,0.5))
    progressStr:setPosition(curProgressLabel:getContentSize().width + curProgressLabel:getPositionX(),blackLine:getContentSize().height*0.5)
    blackLine:addChild(progressStr)


    --显示进度条
    local bar = require("Common.ProgressBar").new({
        bgImage = "c_55.png",
        barImage = "c_56.png",
        currValue = serverInfo.FinishTargetCount,
        maxValue= serverInfo.TotalTargetCount,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        needShadow = true,                  -- 是否需要阴影
        percentView = true,
    })
    bar:setPosition(980,blackLine:getContentSize().height*0.5)
    blackLine:addChild(bar)


    if serverInfo.TotalTargetCount == -1 then
        progressStr:setVisible(false)
        bar:setVisible(false)
    end


    --更新百分比的接口
    self.updateProgress = function( ... )
        -- body
        bar:setCurrValue(serverInfo.FinishTargetCount)
        progressStr:setString(serverInfo.FinishTargetCount .. "/" .. serverInfo.TotalTargetCount)
    end



    bar:setScaleY(0.6)
    bar:setScaleX(0.2)
    bar.mProgressLabel:setScaleX(5)
    bar.mProgressLabel:setScaleY(1.66)


    --设置标题
    --self.mTitleLabel:setString(TR("万钻大奖"))

    --创建左边按钮的listview
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(220,440))
    listView:setPosition(10,5)
    listView:setItemsMargin(0)
    --listView:setBounceEnabled(true)
    self.mBgSprite:addChild(listView)


    if not sevenDayInfo then
        sevenDayInfo = {}
        afterSeventDayInfo = {}
        --构建7日奖励数据
        for k,v in pairs(SuccessTargetRewardRelation.items) do
            for m,n in pairs(v) do
                --m 为该活动出现的天数
                for x,y in pairs(n) do
                    --建立天数表
                    if not sevenDayInfo[y.appearDay] then
                        sevenDayInfo[y.appearDay] = {}
                    end
                    --建立target表
                    if not sevenDayInfo[y.appearDay][y.targetID] then
                        sevenDayInfo[y.appearDay][y.targetID] = {}
                    end
                    --添加数据
                    table.insert(sevenDayInfo[y.appearDay][y.targetID], clone(y))
                    --重新构造数据
                    if not afterSeventDayInfo[y.targetID] then
                        afterSeventDayInfo[y.targetID] = {}
                    end
                    table.insert(afterSeventDayInfo[y.targetID], clone(y))
                end
            end
        end
    end

    --特殊处理,把所有的累积登陆奖励都显示出来
    local targetId
    for i,v in ipairs(SuccessTargetModel.items) do
        if v.modelID == ModuleSub.eSuccessRewardCumulativeLanding then
            targetId = v.targetID
            break
        end
    end

    if targetId then
        local tempV = {}
        for k,v in pairs(SuccessTargetRewardRelation.items[targetId]) do
            for _,j in pairs(v) do
                if j.appearDay <= 7 then
                    table.insert(tempV,j)
                end
            end
        end

        for k,v in pairs(sevenDayInfo) do
            v[targetId] = tempV
        end
    end

    --当前选中按钮
    local curBt
    for k,v in pairs(sevenDayInfo) do
        --只处理有配置属性的天数
        local endDay = 0
        for m,n in pairs(SuccessTimeModel.items) do
            if n.openDay > endDay and not n.isSuccess then
                endDay = n.openDay
            end
        end
        if k > endDay then
            break
        end


        --获取按钮和背景图
        local btPairs = buttonPairs[k % #buttonPairs == 0 and 1 or k % #buttonPairs]

        --创建左边按钮
        local cell = ccui.Widget:create()

        --按钮的小红点
        local reddot = ui.createBubble({
                    hintStr = "",
                    needFlash = true,
                })
        --小红点检测函数
        local reddotCheck = function( ... )
            -- body
            for m,n in pairs(v) do

                --活动是否可领取 7日前
                local function ealyCheck( ... )
                    -- body
                    --配置文件里面有的活动 服务器可能没有 如 targetid = 12
                    if serverInfo.TargetList[m] then
                        if serverInfo.TargetList[m].Sequence > serverInfo.TargetList[m].totalDrawNum then
                            --需要检测当天是否有能领取的项目
                            for x,y in pairs(n) do
                                local reachNum = serverInfo.TargetList[m].ReachedNum
                                --一些特殊的奖励需要用到SequenceInfo
                                -- 索引为字符串
                                if serverInfo.TargetList[m].SequenceInfo[tostring(y.sequence)] then
                                    reachNum = serverInfo.TargetList[m].SequenceInfo[tostring(y.sequence)]
                                end
                                if SuccessTargetModel.items[m].modelID == 4918 then
                                    if reachNum >= 4 and not serverInfo.TargetList[m].DrawNums[y.sequence] then
                                        return true
                                    end
                                else
                                    if reachNum >= y.completeCondition1 and not serverInfo.TargetList[m].DrawNums[y.sequence] then
                                        return true
                                    end
                                end
                            end

                        end
                    end
                    return false
                end

                if ealyCheck()
                    --只显示不超过 serverInfo.Day 天数的小红点
                    and k <= serverInfo.Day
                    then
                    reddot:setVisible(true)
                    return
                end
            end
            reddot:setVisible(false)
        end

        --创建按钮
        local bgButton
        bgButton = ui.newButton({
                    normalImage = "kfhd_30.png",
                    text = TR("第    天"),
                    fontSize = 24,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    clickAction = function( ... )

                        --不能选择可以领取大奖的天数 处理下最后一天
                        if k < serverInfo.Day and k ~= endDay then
                            ui.showFlashView({parent = self,text = TR("该大奖已领取")})
                            return
                        end

                        --只能查看当天的奖励
                        if k > serverInfo.Day then
                            --ui.showFlashView({parent = self,text = TR("第") .. k .. TR("天才能查看奖励")})
                            --弹出奖励提示框
                            local mMessageBoxLayer
                            mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                    bgImage = "c_43.png",
                                    title = TR("第") .. k .. TR("天奖励"),
                                    closeBtnImage = "c_15.png",
                                    middleBtnTitle = TR("确定"),
                                    middleBtnCallback = function(target)
                                       mMessageBoxLayer:removeFromParent()
                                    end,
                                    DIYUiCallback = function(target, BgSprite, mBgSize)
                                        --一张背景图
                                        local bg = cc.Sprite:create("gh_97.png")
                                        BgSprite:addChild(bg)
                                        bg:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.68)
                                        --完成第N天指定任务即可获得
                                        local l1 = ui.newLabel({
                                                text = TR("完成第") .. k .. TR("天指定任务,即可获得:"),
                                                needOutLine = true,
                                            })
                                        BgSprite:addChild(l1)
                                        l1:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.72)
                                        --显示可以获得的钻石
                                        --大奖获得的钻石
                                        local goodlist = splitStrBySep(SuccessTimeModel.items[k].resourceList, "||")
                                        local d = 1000
                                        for k,v in pairs(goodlist) do
                                            local good = splitStrBySep(v, ",")
                                            if tonumber(good[1]) == ResourcetypeSub.eDiamond then
                                                d = good[3]
                                            end
                                        end
                                        local num = self:getImageNumber(d)
                                        BgSprite:addChild(num)
                                        num:setAnchorPoint(cc.p(0.5,0.5))
                                        num:setPosition(mBgSize.width * 0.48,mBgSize.height * 0.66)

                                        --创建钻石石图标
                                        local diamondPic = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eDiamond))
                                        BgSprite:addChild(diamondPic)
                                        diamondPic:setPosition(mBgSize.width * 0.48 + num:getContentSize().width * 0.5,mBgSize.height * 0.66)
                                        diamondPic:setAnchorPoint(0,0.5)

                                        --登陆奖励
                                        local l2 = ui.newLabel({
                                                text = TR("第") .. k .. TR("天登录即可领取以下奖励"),
                                                needOutLine = true,
                                            })
                                        BgSprite:addChild(l2)
                                        l2:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.55)

                                        --找到第K天的登陆奖励
                                        local list
                                        for x,y in pairs(afterSeventDayInfo[3]) do
                                            if y.completeCondition1 == k then
                                                list = y.resourceList
                                                break
                                            end
                                        end

                                        local rewardList = AnalysisStrResList(list)

                                        local node = ccui.ScrollView:create()
                                        node:setContentSize(cc.size(460,150))
                                        node:setBounceEnabled(true)
                                        node:setDirection(ccui.ListViewDirection.horizontal)


                                        local width
                                        --创建物品的详细奖励
                                        CardNode = require("Common.CardNode")
                                        for k,v in pairs(rewardList) do
                                            local tempCard = createCardNode({resourceTypeSub = v.resourcetypeSub, modelId = v.modelId, num = v.count, cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                                            node:addChild(tempCard)

                                            local addX = 55
                                            if #rewardList == 1 then
                                                addX = 210
                                            elseif #rewardList == 2 then
                                                addX = 160
                                             elseif #rewardList == 3 then
                                                addX = 110
                                            end
                                            width = tempCard:getContentSize().width + 25
                                            tempCard:setPosition((k - 1) * width + addX,80)
                                        end
                                        node:setBounceEnabled(false)
                                        node:setInnerContainerSize(cc.size(width * #rewardList,150))
                                        node:setPosition(BgSprite:getContentSize().width * 0.1,BgSprite:getContentSize().height * 0.28)
                                        BgSprite:addChild(node)

                                    end
                                })
                            self:addChild(mMessageBoxLayer)

                            return
                        end

                        -- body
                        --更换背景
                        --self:changeBgImage(btPairs.bgImage)
                        --显示特效
                        self:focusButton(curBt,false)
                        self:focusButton(bgButton,true)
                        if curBt then
                            --curBt:setEnabled(true)
                        end
                        curBt = bgButton
                        --curBt:setEnabled(false)

                        self:createItemBt(v,k)

                        --切换小红点检测函数
                        self.reddotCheck1 = reddotCheck

                    end
                })
        bgButton:setPressedActionEnabled(false)
        bgButton:setPosition(bgButton:getContentSize().width * 0.5 + 10,bgButton:getContentSize().height * 0.5)

        --如果有大奖可以领取加个宝箱的图
        if self:canDrawReward(k) then
            local boxSprite = cc.Node:create()
            boxSprite:addChild(cc.Sprite:create("c_106.png"))
            boxSprite:setPosition(180,20)
            boxSprite:setScale(0.7)
            cell:addChild(boxSprite,1)

            --可以领取的宝箱添加特效
            local boxFlashLight = cc.Sprite:create("zy_30.png")
            local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
            local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
            local sequence = cc.Sequence:create(spawn1, spawn2)
            boxSprite:addChild(boxFlashLight)
            boxFlashLight:runAction(cc.RepeatForever:create(sequence))
            boxSprite:addChild(cc.Sprite:create("c_106.png"))


            --在按钮上添加按钮来增加领取大奖功能
            local clickWidget = ccui.Widget:create()
            clickWidget:setAnchorPoint(cc.p(0,0))
            clickWidget:setContentSize(bgButton:getContentSize())
            cell:addChild(clickWidget,1)
            clickWidget:setTouchEnabled(true)
            clickWidget:addTouchEventListener(function( sender,event )
                -- body
                if event == ccui.TouchEventType.ended then
                    LoadingWait:begin()
                    HttpRequest("SuccessTargetInfo", "DrawTotalReward", {k}, function( response )
                            -- body
                            LoadingWait:ends()
                            if response and response.Status == 0 then
                                local mMessageBoxLayer
                                mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                        bgImage = "c_43.png",
                                        title = TR("奖励"),
                                        closeBtnImage = "c_15.png",
                                        middleBtnTitle = TR("确定"),
                                        middleBtnCallback = function(target)
                                            mMessageBoxLayer:removeFromParent()

                                            --检测玩家是否已经领取完了所有奖励 需要跳转到成就奖励
                                            --检查时间
                                            local timeLeft = serverInfo.EndDate - NetworkResData:getCurrentTime()

                                            if timeLeft <= 0 and #serverInfo.DrawDay == 0 then
                                                --跳转到成就奖励
                                                self:reStart()
                                            end
                                        end,
                                        DIYUiCallback = function(target, BgSprite, mBgSize)
                                        end
                                    })
                                self:addChild(mMessageBoxLayer)
                                mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)
                                --更新界面
                                clickWidget:removeFromParent()
                                boxSprite:removeFromParent()

                                --添加已经领取的标签
                                local tipSprite = cc.Sprite:create("c_231.png")
                                cell:addChild(tipSprite)
                                tipSprite:setLocalZOrder(1)
                                tipSprite:setPosition(180,60)

                                --删除本地数据
                                for k,v in pairs(serverInfo.DrawDay) do
                                    if v.Day == k then
                                        table.remove(serverInfo.DrawDay,k)
                                        break
                                    end
                                end
                                --需要跟新下钻石的数量
                                if self.refreshPlayerInfo then
                                    self.refreshPlayerInfo()
                                end
                            end
                    end)
                end
                return true
            end)
        else
            if k < serverInfo.Day then
                --已经领取的添加个标示
                local tipSprite = cc.Sprite:create("c_231.png")
                cell:addChild(tipSprite)
                tipSprite:setLocalZOrder(1)
                tipSprite:setPosition(180,60)
            end
        end


        --天数要用图片标示
        local dayImage = self:getImageNumber(k)
        bgButton:addChild(dayImage)
        dayImage:setPosition(bgButton:getContentSize().width * 0.5 - 15,bgButton:getContentSize().height * 0.5 - 15)

        cell:addChild(bgButton)
        local s = bgButton:getContentSize()
        s.height = s.height + 4
        cell:setContentSize(s)
        listView:pushBackCustomItem(cell)

        --不能查看的天数加个锁的标记
        if k > serverInfo.Day then
            local imgStr = "c_99.png"
            if k == 3 or k == 7 then
                imgStr = "c_106.png"
            end
            local lockSprite = cc.Sprite:create(imgStr)
            lockSprite:setPosition(180,20)
            lockSprite:setScale(0.7)
            cell:addChild(lockSprite)
        end

        --选中按钮需要个特效
        bgButton.effect = addLiubianHint({pos = cc.p(bgButton:getContentSize().width * 0.5 + 5,bgButton:getContentSize().height * 0.5 + 5),parent = bgButton})
        bgButton.effect:setVisible(false)

        --添加小红点
        bgButton:addChild(reddot)
        reddot:setPosition(bgButton:getContentSize().width * 0.9,bgButton:getContentSize().height * 0.8)
        reddot:setVisible(false)


        --默认选中当天的按钮
        if not curBt and k == serverInfo.Day then
            bgButton.mClickAction()
            if k > 5 then
               --滚动下view
               listView:runAction(cc.CallFunc:create(
                    function ( ... )
                        listView:scrollToBottom(0.5,true)
                    end
                ))
            end
        end

        --超过天数选择最后一天
        if not curBt and k == endDay then
            bgButton.mClickAction()
            if k > 5 then
               --滚动下view
               listView:runAction(cc.CallFunc:create(
                    function ( ... )
                        listView:scrollToBottom(0.5,true)
                    end
                ))
            end
        end

        --检测小红点
        reddotCheck()

    end
end

--创建成就奖励UI
function SuccessTargetLayer:createAchievement( ... )

    --设置标题
    --self.mTitleLabel:setString(TR("成就奖励"))

    -- body
    -- body
    --根据配置文件创建UI

    --创建左边按钮的listview
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(220,450))
    listView:setPosition(10,35)
    listView:setItemsMargin(0)
    --listView:setBounceEnabled(true)
    self.mBgSprite:addChild(listView)

    --创建标题kfhd_17.png
    local titileSprite = cc.Sprite:create("kfhd_17.png")
    self.mBgSprite:addChild(titileSprite)
    titileSprite:setPosition(100,550)

    if not sevenDayInfo then
        sevenDayInfo = {}
        afterSeventDayInfo = {}
        --构建7日奖励数据
        for k,v in pairs(SuccessTargetRewardRelation.items) do
            for m,n in pairs(v) do
                --m 为该活动出现的天数
                for x,y in pairs(n) do
                    --建立天数表
                    if not sevenDayInfo[y.appearDay] then
                        sevenDayInfo[y.appearDay] = {}
                    end
                    --建立target表
                    if not sevenDayInfo[y.appearDay][y.targetID] then
                        sevenDayInfo[y.appearDay][y.targetID] = {}
                    end
                    --添加数据
                    table.insert(sevenDayInfo[y.appearDay][y.targetID], clone(y))
                    --重新构造数据
                    if not afterSeventDayInfo[y.targetID] then
                        afterSeventDayInfo[y.targetID] = {}
                    end
                    table.insert(afterSeventDayInfo[y.targetID], clone(y))
                end
            end
        end
    end

    --7日大奖中未完成活动需要加入成就奖励


    --当前选中按钮
    local curBt
    --根据分组来创建按钮
    for k,v in pairs(group) do
        --获取按钮和背景图
        local btPairs = buttonPairs_next[k % #buttonPairs_next == 0 and 1 or k % #buttonPairs_next]

        --创建左边按钮
        local cell = ccui.Widget:create()


        --按钮的小红点
        local reddot = ui.createBubble({
                    hintStr = "",
                    needFlash = true,
                })
        --小红点检测函数
        local reddotCheck = function( ... )

            for x,y in pairs(v.id) do
                --找到ID 的 targetID
                for m,n in pairs(SuccessTargetModel.items) do
                    if n.modelID == y then
                        --配置文件里面有的活动 服务器可能没有
                        if serverInfo.TargetList[n.targetID] then
                            if serverInfo.TargetList[n.targetID].Sequence > serverInfo.TargetList[n.targetID].totalDrawNum
                                then
                                reddot:setVisible(true)
                                return
                            end
                            break
                        end
                    end
                end
            end

            reddot:setVisible(false)
        end



        --创建按钮
        local bgButton
        bgButton = ui.newButton({
                    normalImage = "kfhd_30.png",
                    text = v.title,
                    fontSize = 24,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    clickAction = function( ... )

                        -- body
                        --更换背景
                        --self:changeBgImage(btPairs.bgImage)
                        --显示特效
                        self:focusButton(curBt,false)
                        self:focusButton(bgButton,true)
                        if curBt then
                            --curBt:setEnabled(true)
                        end
                        curBt = bgButton
                        --curBt:setEnabled(false)

                        --找到需要的奖励活动
                        local info = {}
                        for x,y in pairs(v.id) do
                            --找到ID 的 targetID
                            local _id
                            for m,n in pairs(SuccessTargetModel.items) do
                                if n.modelID == y then
                                    _id = n.targetID
                                end
                                if _id then
                                    info[_id] = afterSeventDayInfo[_id]
                                    _id = nil
                                end
                            end
                        end
                        --需要 v.id 来排序
                        self:createItemBt(info,nil,v.id)

                        --切换小红点检测函数
                        self.reddotCheck1 = reddotCheck

                    end
                })
        --bgButton:setPressedActionEnabled(false)
        bgButton:setPosition(bgButton:getContentSize().width * 0.5 + 10,bgButton:getContentSize().height * 0.5)

        cell:addChild(bgButton)
        local s = bgButton:getContentSize()
        s.height = s.height + 4
        cell:setContentSize(s)
        listView:pushBackCustomItem(cell)

        --选中按钮需要个特效
        bgButton.effect = addLiubianHint({pos = cc.p(bgButton:getContentSize().width * 0.5 + 5,bgButton:getContentSize().height * 0.5 + 5),parent = bgButton})
        bgButton.effect:setVisible(false)

        --添加小红点
        bgButton:addChild(reddot)
        reddot:setPosition(bgButton:getContentSize().width * 0.9,bgButton:getContentSize().height * 0.7)
        reddot:setVisible(false)


        --默认选中第一个选项
        if not curBt then
           bgButton.mClickAction()
        end

        --检测小红点
        reddotCheck()

    end

end

--创建右边上面的按钮列表 7日大奖的上部按钮
function SuccessTargetLayer:createItemBt( btInfo,day,idVec )
    -- body

    if not self.showNodeView or tolua.isnull(self.showNodeView) then
       self.showNodeView = cc.Node:create()
       self.mBgSprite:addChild(self.showNodeView)
    else
       self.showNodeView:removeAllChildren()
       --清理下显示奖励列表的数据
       self.awardShowNode = nil
    end

    local function focusButton(button,isFocus)
        if not button then
            return
        end
        if isFocus then
            button:getExtendNode():stopAllActions()
            button:getRendererClicked():setVisible(true)
            button:getRendererClicked():setScale(1.1)
            button:setHighlighted(true)
            --button:setEnabled(false)
        else
            button:setHighlighted(false)
            --button:setEnabled(true)
        end
   end


    --可能会超出显示范围,需要创建listView
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(840,60))
    listView:setPosition(260,380)

    --成就奖励的位置不同
    if serverInfo.IfDraw == 1 then
        listView:setPosition(260,503)
    end


    --已经创建的模块
    local modelIDVec = {}

    --listView:setItemsMargin(10)
    listView:setLocalZOrder(1)
    listView:setDirection(ccui.ListViewDirection.horizontal)
    self.showNodeView:addChild(listView)
    local curBt
    --cellVec用来排序
    local cellVec = {}
    for k,v in pairs(btInfo) do

        --相同模块ID的进行合并
        if modelIDVec[SuccessTargetModel.items[v[1].targetID].modelID] then


        else
            --创建按钮
            modelIDVec[SuccessTargetModel.items[v[1].targetID].modelID] = true
            --按钮的小红点检测 targetID {}
            local targetIDVec = {}
            table.insert(targetIDVec,v[1].targetID)
            for x,y in pairs(btInfo) do
                if SuccessTargetModel.items[y[1].targetID].modelID == SuccessTargetModel.items[v[1].targetID].modelID then
                    --加入需要检测该taegetID的小红点
                    table.insert(targetIDVec,y[1].targetID)
                end
            end

            local cell = ccui.Widget:create()
            --创建按钮
            local bgButton

             --按钮的小红点
            local reddot = ui.createBubble({
                        hintStr = "",
                        needFlash = true,
                    })
            --小红点检测函数
            local reddotCheck = function( ... )
                --需要检测的小红点为数组
                for x,y in pairs(targetIDVec) do
                    -- body
                    if serverInfo.IfDraw == 1 then
                        --成就奖励检测小红点
                        --配置文件里面有的活动 服务器可能没有
                        if serverInfo.TargetList[y] then
                            if serverInfo.TargetList[y].Sequence > serverInfo.TargetList[y].totalDrawNum
                                then
                                reddot:setVisible(true)
                                return
                            end
                        end
                    else

                        --活动是否可领取 7日前
                        local function ealyCheck( ... )
                            -- body
                            local tID = y
                            --配置文件里面有的活动 服务器可能没有
                            if serverInfo.TargetList[tID] then
                                if serverInfo.TargetList[tID].Sequence > serverInfo.TargetList[tID].totalDrawNum then
                                    --需要检测当天是否有能领取的项目
                                    for m,n in pairs(v) do
                                        local reachNum = serverInfo.TargetList[tID].ReachedNum
                                        --一些特殊的奖励需要用到SequenceInfo
                                        -- 索引为字符串
                                        if serverInfo.TargetList[tID].SequenceInfo[tostring(n.sequence)] then
                                            reachNum = serverInfo.TargetList[tID].SequenceInfo[tostring(n.sequence)]
                                        end

                                        --装备进阶特殊处理下
                                        if SuccessTargetModel.items[tID].modelID == 4918 then
                                            if reachNum >= 4 and not serverInfo.TargetList[tID].DrawNums[n.sequence] then
                                                return true
                                            end
                                        else
                                            if reachNum >= n.completeCondition1 and not serverInfo.TargetList[tID].DrawNums[n.sequence] then
                                                return true
                                            end
                                        end

                                    end

                                end
                            end
                            return false
                        end


                        --前七天检测小红点
                        --七日活动需要检测 可能完成多余的活动 Sequence 要小于 7日前的活动
                        if ealyCheck()
                            then
                            reddot:setVisible(true)
                            return
                        end
                    end

                    reddot:setVisible(false)
                end
            end

            local btText = SuccessTargetModel.items[v[1].targetID].name
            --7日大奖中 每日登陆需要显示成每日福利
            if serverInfo.IfDraw == 0 and SuccessTargetModel.items[v[1].targetID].modelID == 4903 then
                btText = TR("累计登录")
            end

            bgButton = ui.newButton({
                normalImage = "c_10.png",
                lightedImage = "c_9.png",
                text = btText,
                fontSize = 26,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                titlePosRateY = 0.45,
                clickAction = function()
                    focusButton(curBt,false)
                    curBt = bgButton
                    focusButton(curBt,true)

                    --创建详细的奖励列表
                    local lastListView = self:createAwardList(v)
                    --添加btinfo中所有模块相同的项目
                    for x,y in pairs(btInfo) do
                        if SuccessTargetModel.items[y[1].targetID].modelID == SuccessTargetModel.items[v[1].targetID].modelID then
                            if y[1].targetID ~= v[1].targetID then
                                self:createAwardList(y,lastListView)
                            end
                        end
                    end

                    --切换小红点检测函数
                    self.reddotCheck2 = reddotCheck

                    --7日大奖里面 累计登陆里面需要添加限时特购项目
                    --if serverInfo.IfDraw == 0 and SuccessTargetModel.items[v[1].targetID].modelID == 4903 then
                    --    -- --  只显示当天的限时特购
                    --    if day and SuccessPurchaseModel.items[day] and day == serverInfo.Day then
                    --        --找到限购数据
                    --        local purchaseData = SuccessPurchaseModel.items[day]
--
                    --        --获取限时特购的服务器数据
                    --        if not serverInfo.ActivityList then
                    --            serverInfo.ActivityList = {}
                    --        end
--
                    --        if not serverInfo.ActivityList[day] then
                    --            LoadingWait:begin()
                    --            HttpRequest("SuccessTargetInfo", "GetExchangeInfo", {day}, function( response )
                    --                    -- body
                    --                    LoadingWait:ends()
                    --                    if response and response.Status == 0 then
                    --                        serverInfo.ActivityList = response.Value.ActivityList
                    --                        --创建限时特购的列表
                    --                        self:createEverydayPurchase(purchaseData,lastListView)
                    --                    end
                    --                end
                    --                )
--
                    --        else
                    --            --创建限时特购的列表
                    --            self:createEverydayPurchase(purchaseData,lastListView)
                    --        end
--
                    --    end
                    --end
                end
            })
            local w,h = bgButton:getContentSize().width,bgButton:getContentSize().height
            bgButton:setPosition(w * 0.55,h * 0.5 - 3)
            cell:addChild(bgButton)
            cell:setContentSize(cc.size(w * 1.1,h))

            --根据idVec 来进行排序 服务器未返回数据的活动直接不创建
            if serverInfo.TargetList[v[1].targetID] then
                if idVec then
                    for x,y in pairs(idVec) do
                        if y == SuccessTargetModel.items[v[1].targetID].modelID then
                            cellVec[x] = cell
                            if x == 1 then
                                curBt = bgButton
                            end
                            break
                        end
                    end
                else
                    --累计登陆需要放在第一个
                    if SuccessTargetModel.items[v[1].targetID].modelID == 4903 then
                        table.insert(cellVec , 1, cell )
                        curBt = nil
                    else
                        table.insert(cellVec , cell )
                    end
                end
            end

            --添加小红点
            bgButton:addChild(reddot)
            reddot:setPosition(bgButton:getContentSize().width * 0.9,bgButton:getContentSize().height * 0.7)
            reddot:setVisible(false)

            --默认选中第一个选项 或者累计登陆
            if not curBt or SuccessTargetModel.items[v[1].targetID].modelID == 4903 then
                curBt = bgButton
                --bgButton.mClickAction()
            end

            --检测小红点
            reddotCheck()
        end

    end

    --插入排序后的按钮
    for x,y in pairs(cellVec) do
        listView:pushBackCustomItem(y)
    end

    --选中当前项
    curBt.mClickAction()

    --在7日大奖中需要创建限时特购

    -- --  只显示当天的限时特购
    if serverInfo.IfDraw == 0 then
        if day and SuccessPurchaseModel.items[day] and day == serverInfo.Day then
            --找到限购数据
            local purchaseData = SuccessPurchaseModel.items[day]
            if purchaseData then
                local cell = ccui.Widget:create()
                --创建按钮
                local bgButton
                bgButton = ui.newButton({
                    normalImage = "c_10.png",
                    lightedImage = "c_9.png",
                    text = TR("限时特购"),
                    fontSize = 26,
                    textColor = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    titlePosRateY = 0.45,
                    clickAction = function()
                        focusButton(curBt,false)
                        curBt = bgButton
                        focusButton(curBt,true)
    
                        --获取限时特购的服务器数据
                        if not serverInfo.ActivityList then
                            serverInfo.ActivityList = {}
                        end
    
                        if not serverInfo.ActivityList[day] then
                            LoadingWait:begin()
                            HttpRequest("SuccessTargetInfo", "GetExchangeInfo", {day}, function( response )
                                    -- body
                                    LoadingWait:ends()
                                    if response and response.Status == 0 then
                                        serverInfo.ActivityList = response.Value.ActivityList
                                        --创建限时特购的列表
                                        self:createEverydayPurchase(purchaseData)
                                    end
                                end
                                )
    
                        else
                            --创建限时特购的列表
                            self:createEverydayPurchase(purchaseData)
                        end
    
                    end
                })
                local w,h = bgButton:getContentSize().width,bgButton:getContentSize().height
                bgButton:setPosition(w * 0.55,h * 0.5 - 3)
                cell:addChild(bgButton)
                cell:setContentSize(cc.size(w * 1.1,h))
                listView:pushBackCustomItem(cell)
    
            end
        end
    end
end

--创建详细的奖励列表 ,, 建立新列表  或 合并 lastListView
function SuccessTargetLayer:createAwardList(awardInfo,lastListView)
    --创建奖励的显示节点
    if self.awardShowNode and not tolua.isnull(self.awardShowNode) and not lastListView then
        self.awardShowNode:removeAllChildren()
    elseif not self.awardShowNode or tolua.isnull(self.awardShowNode) then
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end

    --创建奖励列表的listView
    local contentSize = cc.size(850,200)
    local listView
    if lastListView then
        listView = lastListView
    else
        listView = ccui.ListView:create()
        listView:setContentSize(cc.size(contentSize.width, 345 ))
        listView:setPosition(250,30)
        listView:setBounceEnabled(true)
        self.awardShowNode:addChild(listView)
        --成就奖励的位置不同
        if serverInfo.IfDraw == 1 then
            local contentSize = cc.size(850,150)
            listView:setContentSize(cc.size(contentSize.width + 5, 470))
            listView:setPosition(250,30)
        end

        --动态创建的函数列表
        listView.addUIFuncVec = {}
    end


    --找到该targetId 奖励的状态 服务器数据 awardInfo
    local targetInfo = serverInfo.TargetList[awardInfo[1].targetID]
    if not targetInfo then
        targetInfo = { Sequence = 0, ReachedNum = 0, DrawNums = {}, SequenceInfo = {}, totalDrawNum = 0 }
    end


    --排序
    table.sort(awardInfo, function( a,b )
        -- body
        return a.sequence < b.sequence
    end )

    --创建奖励数据
    for i = 1,#awardInfo do
        local v = awardInfo[i]
        local k = i

        local cell = ccui.Widget:create()
        cell:setContentSize(contentSize)
        local bgSprite = cc.Sprite:create("c_27.png")
        cell:addChild(bgSprite)
        bgSprite:setContentSize(contentSize)
        bgSprite:setAnchorPoint(cc.p(0,0))

        --创建完成进度背景图
        local progressSprite = cc.Sprite:create("c_60.png")
        local progressSprite1 = cc.Sprite:create("kfhd_26.png")
        progressSprite1:setPosition(contentSize.width * 0.13,contentSize.height * 0.5)
        cell:addChild(progressSprite)
        cell:addChild(progressSprite1)
        progressSprite:setScale(0.7,0.7)
        progressSprite:setPosition(contentSize.width * 0.15,contentSize.height * 0.5)



        --创建界面UI的函数
        local function uiFunc( ... )

            --创建可以获得的奖励
            local goodlist =  splitStrBySep(v.resourceList, "||")
            local xOrigin, yOrigin, xStep = contentSize.width * 0.27, contentSize.height * 0.45, 120
            if #goodlist > 4 then
                    --奖励需要放在listview里面
                    local goodListView = ccui.ListView:create()
                    goodListView:setContentSize(cc.size(480,120))
                    goodListView:setPosition(180,15)
                    goodListView:setItemsMargin(0)
                    goodListView:setDirection(ccui.ScrollViewDir.horizontal)
                    --goodListView:setBounceEnabled(true)
                    cell:addChild(goodListView)
                    for k,v in pairs(goodlist) do
                        local good = splitStrBySep(v, ",")
                        local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                        local cell1 = ccui.Widget:create()
                        cell1:setContentSize(cc.size(card:getContentSize().width * 1.32,card:getContentSize().height * 1.4))
                        card:setPositionX(card:getContentSize().width * 0.66)
                        card:setPositionY(card:getContentSize().height * 0.85)
                        cell1:addChild(card)
                        goodListView:pushBackCustomItem(cell1)
                    end
            else
                for k,v in pairs(goodlist) do
                    local good = splitStrBySep(v, ",")
                    local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                    cell:addChild(card)

                    card:setPosition(xOrigin, yOrigin)
                    xOrigin = xOrigin + xStep
                end
            end

            --创建左边奖励的条件描述
            --处理下换行符与策划约定为LB
            local conditionStr = string.format(SuccessTargetModel.items[v.targetID].reachedIntroFormat,v.completeCondition1,v.completeCondition2)

            --精英猛将活动需要特殊处理下
            if SuccessTargetModel.items[v.targetID].modelID == 4913 then
                conditionStr = SuccessTargetModel.items[v.targetID].reachedIntroFormat
                --找到该精英关卡的名字
                local name = ElitebattleNodeModel.items[v.completeCondition1 + 10].name
                conditionStr = string.format(conditionStr, name)
            end


            --伙伴成群活动描述需要特殊处理下
            --[[if SuccessTargetModel.items[v.targetID].modelID == 4907 then
                conditionStr = SuccessTargetModel.items[v.targetID].reachedIntroFormat
                --NeedReachedNum 大于6 的需要处理成小伙伴
                if v.completeCondition1 > 6 then
                    conditionStr = TR("上阵") .. (v.completeCondition1 - 6) .. TR("个小伙伴")
                else
                    conditionStr = TR("第") .. v.completeCondition1 .. TR("个人物上阵")
                end
            end]]




            --处理下换行符与策划约定为LB
            conditionStr = string.gsub(conditionStr,"LB","\n")


            --创建描述字符串
            local conditionLabel = ui.newLabel({
                size = 20,
                 text = conditionStr,
                 x = contentSize.width * 0.08,
                 y = contentSize.height * 0.82,
                 outlineColor = ColorList.ccOutline,
                 outlineSize = 2,
                 color = ColorList.ccWhite,
                 font = _FONT_BUTTON,
                 --dimensions = cc.size(180,0),
                 align = cc.TEXT_ALIGNMENT_CENTER,
                 needOutLine  = true,
            })
            --conditionLabel:setMaxLineWidth(210)
            cell:addChild(conditionLabel)
            conditionLabel:setAnchorPoint(cc.p(0,0.5))

            --"{7rdj_20.png}" ..
            --描述前面的绿点
            local greenp = cc.Sprite:create("c_69.png")
            greenp:setAnchorPoint(cc.p(1,0.5))
            cell:addChild(greenp)
            greenp:setPosition(contentSize.width * 0.07,contentSize.height * 0.8)


            --一些特殊的奖励需要用到SequenceInfo
            -- 索引为字符串
            if targetInfo.SequenceInfo[tostring(v.sequence)] then
                targetInfo.ReachedNum = targetInfo.SequenceInfo[tostring(v.sequence)]
            end


            --能否领取该奖励
            local function drawAble( ... )
                --  特殊情况
                if targetInfo.SequenceInfo[tostring(v.sequence)] then
                    --装备进阶活动需要特殊处理下
                    if SuccessTargetModel.items[v.targetID].modelID == 4918 then
                        return targetInfo.ReachedNum >= 4
                    else
                        return targetInfo.ReachedNum >= v.completeCondition1
                    end
                else
                    return targetInfo.Sequence >= v.sequence
                end
            end

            --进度的字符串
            --能领取的显示绿色不能的红色
            local c = not drawAble() and "{e71312}" or ColorList.green



            local progressStr = c .. targetInfo.ReachedNum .."/" .. v.completeCondition1

            --精英猛将活动需要特殊处理下
            if SuccessTargetModel.items[v.targetID].modelID == 4913 then
                local count = not drawAble() and 0 or 1
                progressStr = c .. count .."/" .. "1"
            end

            --装备进阶活动需要特殊处理下
            if SuccessTargetModel.items[v.targetID].modelID == 4918 then
                local count = not drawAble() and 0 or 1
                progressStr = c .. targetInfo.ReachedNum .."/" .. "4"
            end


            if SuccessTargetModel.items[v.targetID].modelID == 4907 then
                 --小伙伴
                if v.completeCondition1 > 6 then
                    local reachedNum = targetInfo.ReachedNum - 6
                    reachedNum = reachedNum < 0 and 0 or reachedNum
                    progressStr = c .. reachedNum .."/" .. (v.completeCondition1 - 6)
                else
                    local count = not drawAble() and 0 or 1
                    progressStr = c .. count .."/" .. "1"
                end
            end



            local progressStrLabel = ui.newLabel({
                size = 24,
                text = progressStr,
                x = contentSize.width * 0.13,
                y = contentSize.height * 0.2,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                color = ColorList.ccWhite,
                font = _FONT_BUTTON,
                needOutLine  = true,
            })

            cell:addChild(progressStrLabel)


            local btStr = TR("领取")
            local btImage = "c_7.png"
            local btClickAaction = function( ... )

                --在7日大奖中 不能领取天数以后的奖励 能查看第二天的奖励
                if serverInfo.IfDraw == 0 then
                    if v.appearDay > serverInfo.Day then
                        ui.showFlashView({parent = self,text = TR("第") .. v.appearDay .. TR("天才能领取奖励")})
                        return
                    end
                end

                --检查背包
                if not checkBagSpace({expantCallback = function()
                    --需要跟新下钻石的数量
                    if self.refreshPlayerInfo then
                        self.refreshPlayerInfo()
                    end
                end}) then
                    return
                end

                -- body
                --领取奖励
                LoadingWait:begin()
                HttpRequest("SuccessTargetInfo", "DrawReward", {v.targetID,v.sequence}, function( response )
                        -- body
                        LoadingWait:ends()
                        if response and response.Status == 0 then
                            --ui.showFlashView({parent = self,text = TR("恭喜成功领取奖励")})
                            --删除项目
                            listView:removeItem(listView:getIndex(cell))
                            --修改本地数据
                            targetInfo.DrawNums[v.sequence] = v.sequence
                            targetInfo.totalDrawNum = targetInfo.totalDrawNum + 1

                            ShowRewardGoods(response.Value.BaseGetGameResourceList)

                            --小红点检测
                            if self.reddotCheck1 then
                                self.reddotCheck1()
                            end
                            if self.reddotCheck2 then
                                self.reddotCheck2()
                            end

                            --更新界面
                            serverInfo.FinishTargetCount = serverInfo.FinishTargetCount + 1
                            if self.updateProgress then
                                self.updateProgress()
                            end


                            --需要跟新下钻石的数量
                            if self.refreshPlayerInfo then
                                self.refreshPlayerInfo()
                            end

                            --如果完成了全部的奖励直接重启把大奖刷出来
                            if serverInfo.FinishTargetCount == serverInfo.TotalTargetCount then
                                self:reStart()
                            end

                        end
                end)
            end


            --获取跳转模块的ID
            local jumpModuleID = SuccessTargetModel.items[v.targetID].jumpModuleID

            if not drawAble() and jumpModuleID ~= 0 then
                --不能领取可以前往
                btStr = TR("前往")
                btImage = "c_151.png"
                btClickAaction = function( ... )
                    -- body
                    --召唤学员特殊处理下
                    if jumpModuleID == 3800 then
                         game.replaceScene(require("Store.RecruitScene").new(), "CCtransitionCrossFade", 0.0);
                    else
                        --直接删除界面
                        self:removeFromParent()
                        ShowSubModule({
                               subModuleId = jumpModuleID,
                               callBack = function()
                                    --self:removeFromParent()
                               end
                        })

                    end
                end
            end
            if not drawAble() and jumpModuleID == 0 then
                --不能领取不能前往
                btImage = "c_84.png"
                btClickAaction = function( ... )
                    ui.showFlashView({parent = self,text = TR("不能领取该奖励")})
                end
            end


            --领取按钮
            local tempButton
            tempButton = ui.newButton({
                normalImage = btImage,
                text = btStr,
                fontSize = 24,
                textColor = ColorList.ccWhite, -- getBtnTitleColor(),
                outlineColor = ColorList.ccOutline or nil,
                position = cc.p(contentSize.width - 110, contentSize.height * 0.5),
                clickAction = function()
                    btClickAaction()
                end,
            })
            cell:addChild(tempButton)

        end -- uifunc end


         --能否领取该奖励
        local function drawAble( ... )
            --  特殊情况
            if targetInfo.SequenceInfo[tostring(v.sequence)] then
                --装备进阶活动需要特殊处理下
                if SuccessTargetModel.items[v.targetID].modelID == 4918 then
                    return targetInfo.SequenceInfo[tostring(v.sequence)] >= 4
                else
                    return targetInfo.SequenceInfo[tostring(v.sequence)] >= v.completeCondition1
                end
            else
                return targetInfo.Sequence >= v.sequence
            end
        end

        --已经领取的不显示
        if not targetInfo.DrawNums[v.sequence] and drawAble() and listView then
            uiFunc()
             --可以领取的排列在前面
            listView:insertCustomItem(cell,0)

            --插入UI函数
            table.insert(listView.addUIFuncVec,1,uiFunc)

        elseif not targetInfo.DrawNums[v.sequence] then
            uiFunc()
            listView:pushBackCustomItem(cell)

            --插入UI函数
            table.insert(listView.addUIFuncVec,uiFunc)
        end


    end

    --没有可以领取的进行提示
    --listView:removeAllItems()
    if #listView:getItems() == 0 then
        --ui.showFlashView({parent = self,text = TR("没有可以领取的奖励")})
        local function noneTip( parent )
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                    text = TR("没有可以领取的奖励"),
                    size = 40,
                    outlineSize = 3,
                    needOutLine = true,
                    font = _FONT_PANGWA,
                })
            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
            parent:addChild(sprite)
            sprite:setScale(0.8)

            parent.noneTipSprite = sprite
        end

        noneTip(listView)
    else
        --删除提示 可能活合并进新的项目
        if listView.noneTipSprite and not tolua.isnull(listView.noneTipSprite) then
            listView.noneTipSprite:removeFromParent()
            listView.noneTipSprite = nil
        end
    end


--    --list元素需要动态生成
--    --获得contaner
--    local container = listView:getInnerContainer()
--    local curY
--    listView:addScrollViewEventListener(function(widget,event)
--        if event >= ccui.ScrollviewEventType.scrolling then
--            --初始化
--            local n
--            if not curY then
--                curY = -container:getContentSize().height
--                n = math.ceil(listView:getContentSize().height / contentSize.height)
--                if n  > 0 then
--                    curY = curY + contentSize.height * (n - 1)
--                end
--            else
--                n = math.floor((container:getPositionY() - curY) / contentSize.height)
--                if n > 0 then
--                    curY = curY + contentSize.height * n
--                end
--            end
--
--            for i = 1,n do
--                if listView.addUIFuncVec[1] then
--                    listView.addUIFuncVec[1]()
--                    table.remove(listView.addUIFuncVec,1)
--                end
--            end
--        end
--    end)


    return listView

end


--7日大奖结束重启该页面
function SuccessTargetLayer:reStart( ... )

    --[[local messageBox = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("提示"),
                --closeBtnImage = "c_15.png",
                middleBtnTitle = TR("确定"),
                middleBtnCallback = function(target)
                    -- body
                    local parent = self:getParent()
                    self:removeFromParent()
                    parent:addChild(require("OpenActivity.SuccessTargetLayer"):new({callBack = self.callBack}))
                end,

                DIYUiCallback = function(target, BgSprite, mBgSize)
                    local tipLabe = ui.newLabel({
                         text = TR("七日大奖活动结束"),
                         x = mBgSize.width * 0.5,
                         y = mBgSize.height * 0.55,
                         --font = _FONT_BUTTON,
                         align = cc.TEXT_ALIGNMENT_CENTER,
                         color = ColorList.ccBlack,
                         size = 30,
                    })
                    BgSprite:addChild(tipLabe)

                    target.mCloseButton:setVisible(false)

                end
        })
    self:addChild(messageBox)]]

    local parent = self:getParent()
    self:removeFromParent()
    localParm.doNotAni = true
    parent:addChild(require("OpenActivity.SuccessTargetLayer").new(localParm))


end


--创建限时特购的详细内容
function SuccessTargetLayer:createEverydayPurchase(purchaseData,lastListView)
    --创建奖励的显示节点
    if self.awardShowNode then
        self.awardShowNode:removeAllChildren()
    else
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end

    --[[local contentSize = cc.size(850,180)
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(contentSize.width, 345 ))
    listView:setPosition(250,30)
    listView:setBounceEnabled(true)
    self.awardShowNode:addChild(listView)]]

    local listView = lastListView
    if not listView then
        listView = ccui.ListView:create()
        listView:setContentSize(cc.size(850, 345 ))
        listView:setPosition(250,30)
        listView:setBounceEnabled(true)
        self.awardShowNode:addChild(listView)
    end

    local contentSize = cc.size(850,180)

    --如果有提示需要删除掉
    if listView.noneTipSprite then
        listView.noneTipSprite:removeFromParent()
    end

    --创建列表
    for k,v in pairs(purchaseData) do
        local cell = ccui.Widget:create()
        cell:setContentSize(contentSize)

        local bgSprite = cc.Sprite:create("c_27.png")
        cell:addChild(bgSprite)
        bgSprite:setContentSize(contentSize)
        bgSprite:setAnchorPoint(cc.p(0,0))

        listView:pushBackCustomItem(cell)

        --找到该限购的服务器数据
        local serverData
        --serverInfo.ActivityList[v.day]
        for m,n in pairs(serverInfo.ActivityList[v.day]) do
            if n.Sequence == v.sequence then
                serverData = n
            end
        end
        if not serverData then
            break
        end

        local updatePurchaseLabel


        if 1 then
            --创建兑换使用的所需资源
            local goodlist =  splitStrBySep(v.needresourceList , "||")
            local xOrigin, yOrigin, xStep = contentSize.width * 0.1, contentSize.height * 0.45, 130
            if #goodlist > 2 then
                    --奖励需要放在listview里面
                    local goodListView = ccui.ListView:create()
                    goodListView:setContentSize(cc.size(266,120))
                    goodListView:setPosition(230,15)
                    goodListView:setItemsMargin(0)
                    goodListView:setDirection(ccui.ScrollViewDir.horizontal)
                    --goodListView:setBounceEnabled(true)
                    cell:addChild(goodListView)
                    for k,v in pairs(goodlist) do
                        local good = splitStrBySep(v, ",")
                        local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                        local cell1 = ccui.Widget:create()
                        cell1:setContentSize(cc.size(card:getContentSize().width * 1.32,card:getContentSize().height * 1.4))
                        card:setPositionX(card:getContentSize().width * 0.66)
                        card:setPositionY(card:getContentSize().height * 0.85)
                        cell1:addChild(card)
                        goodListView:pushBackCustomItem(cell1)
                    end
            else
                for k,v in pairs(goodlist) do
                    local good = splitStrBySep(v, ",")
                    local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                    cell:addChild(card)
                    card:setPosition(xOrigin, yOrigin)
                    xOrigin = xOrigin + xStep
                end
            end
        end

        --奖励之间的箭头
        local arrowSprite = cc.Sprite:create("c_29.png")
        cell:addChild(arrowSprite)
        arrowSprite:setPosition(contentSize.width * 0.33, contentSize.height * 0.45)


        if 1 then
            --创建可以兑换到的资源
            local goodlist =  splitStrBySep(v.resourceList , "||")
            local xOrigin, yOrigin, xStep = contentSize.width * 0.47, contentSize.height * 0.45, 130
            if #goodlist > 2 then
                    --奖励需要放在listview里面
                    local goodListView = ccui.ListView:create()
                    goodListView:setContentSize(cc.size(266,120))
                    goodListView:setPosition(230,15)
                    goodListView:setItemsMargin(0)
                    goodListView:setDirection(ccui.ScrollViewDir.horizontal)
                    --goodListView:setBounceEnabled(true)
                    cell:addChild(goodListView)
                    for k,v in pairs(goodlist) do
                        local good = splitStrBySep(v, ",")
                        local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                        local cell1 = ccui.Widget:create()
                        cell1:setContentSize(cc.size(card:getContentSize().width * 1.32,card:getContentSize().height * 1.4))
                        card:setPositionX(card:getContentSize().width * 0.66)
                        card:setPositionY(card:getContentSize().height * 0.85)
                        cell1:addChild(card)
                        goodListView:pushBackCustomItem(cell1)
                    end
            else
                for k,v in pairs(goodlist) do
                    local good = splitStrBySep(v, ",")
                    local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                    cell:addChild(card)
                    card:setPosition(xOrigin, yOrigin)
                    xOrigin = xOrigin + xStep
                end
            end
        end

        --能否领取
        local drawAble = not (v.serverMax - serverData.GlobalNum <= 0 or v.singleMax - serverData.PersonalNum <= 0)

        --创建兑换按钮
        --领取按钮
        local tempButton
        tempButton = ui.newButton({
            normalImage = drawAble and "c_8.png" or "c_183.png",
            text = TR("兑换"),
            fontSize = 24,
            textColor = ColorList.ccWhite, -- getBtnTitleColor(),
            outlineColor = ColorList.ccOutline or nil,
            position = cc.p(contentSize.width - 130, contentSize.height * 0.45),
            clickAction = function()

                --兑换次数

                if v.serverMax - serverData.GlobalNum <= 0 or v.singleMax - serverData.PersonalNum <= 0 then
                    ui.showFlashView({parent = self,text = TR("兑换次数不足")})
                    return
                end


                --领取奖励
                LoadingWait:begin()
                HttpRequest("SuccessTargetInfo", "Exchange", {v.day,v.sequence}, function( response )
                        -- body
                        LoadingWait:ends()
                        if response and response.Status == 0 then
                            local mMessageBoxLayer
                            mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                    bgImage = "c_43.png",
                                    title = TR("奖励"),
                                    closeBtnImage = "c_15.png",
                                    middleBtnTitle = TR("确定"),
                                    middleBtnCallback = function(target)
                                        mMessageBoxLayer:removeFromParent()
                                    end,
                                    DIYUiCallback = function(target, BgSprite, mBgSize)
                                    end
                                })
                            self:addChild(mMessageBoxLayer)
                            mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)

                            --更新界面
                            serverData.GlobalNum = serverData.GlobalNum + 1
                            serverData.PersonalNum = serverData.PersonalNum + 1
                            updatePurchaseLabel()
                        elseif response and response.Status == -6003 then
                            --全服数量兑换不足
                            serverData.GlobalNum = v.serverMax

                            updatePurchaseLabel()
                        elseif response and response.Status == -5004 then
                            self:addChild(require("Store.RechargeHintLayer").new())
                        elseif response and response.Status == -1105 then
                            self:addChild(require("Store.RechargeHintLayer").new())
                        end
                        --需要跟新下钻石的数量
                        if self.refreshPlayerInfo then
                            self.refreshPlayerInfo()
                        end
                end)
            end,
        })
        cell:addChild(tempButton)

        dump(v)

        --创建全服可兑换数量
        local titleLabel1 = ui.newLabel({
            text        = TR("{c_69.png}全服可兑换数量:") .. v.serverMax - serverData.GlobalNum,
            color       = ColorList.ccWhite,
            needOutLine = true,
            size        = 20,
        })
        titleLabel1:setPosition(contentSize.width * 0.02, contentSize.height * 0.8)
        titleLabel1:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(titleLabel1)

        if v.serverMax >= 10000000 then
            titleLabel1:setString(TR("{c_69.png}全服可兑换数量:") .. TR("无限制"))
        else
            titleLabel1:setString(TR("{c_69.png}全服可兑换数量:") .. v.serverMax - serverData.GlobalNum)
        end

         --创建个人可兑换数量
        local titleLabel2 = ui.newLabel({
                text = TR("{c_69.png}个人可兑换数量:") .. v.singleMax - serverData.PersonalNum,
                color = ColorList.ccWhite,
                needOutLine = true,
                size = 20,
            })
        titleLabel2:setPosition(contentSize.width * 0.37, contentSize.height * 0.8)
        titleLabel2:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(titleLabel2)

        --领取完成更新界面
        updatePurchaseLabel = function()
            if v.serverMax >= 10000000 then
                titleLabel1:setString(TR("{c_69.png}全服可兑换数量:") .. TR("无限制"))
            else
                titleLabel1:setString(TR("{c_69.png}全服可兑换数量:") .. v.serverMax - serverData.GlobalNum)
            end
            titleLabel2:setString(TR("{c_69.png}个人可兑换数量:") .. v.singleMax - serverData.PersonalNum)

            --更新按钮
            drawAble = not (v.serverMax - serverData.GlobalNum <= 0 or v.singleMax - serverData.PersonalNum <= 0)
            tempButton:loadTextureNormal(drawAble and "c_8.png" or "c_183.png")
            tempButton:loadTexturePressed(drawAble and "c_8.png" or "c_183.png")
        end


        --需要VIP等级
        --换算svip
        local vipStr = ""
        if v.needVipLv >= 0 and v.needVipLv < SUPER_VIP_LEVEL then
            vipStr = "vip" .. v.needVipLv
        elseif v.needVipLv > 0 and v.needVipLv >= SUPER_VIP_LEVEL then
            vipStr = "{lt_10.png}" .. (v.needVipLv - SUPER_VIP_LEVEL + 1)
        end

        local titleLabel3 = ui.newLabel({
                text = TR("{c_69.png}需要会员等级:") .. vipStr,
                color = ColorList.ccWhite,
                needOutLine = true,
                size = 20,
            })
        titleLabel3:setPosition(contentSize.width * 0.7, contentSize.height * 0.8)
        titleLabel3:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(titleLabel3)
    end
end


--7日大奖时间判定 时间结束直接弹出领取奖励
function SuccessTargetLayer:timeCheck(time)
    -- body
    if time <= 0 and not self.timeCheckFlag then
        self.timeCheckFlag = true
        --弹出提示框
        --播放音效
        --playEffect("sound_rw_shengji.mp3")

        local layer = cc.LayerColor:create(cc.c4b(0,0,0,180))
        layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
        layer:setTouchEnabled(true)
        layer:registerScriptTouchHandler(function( ... )
            return true
        end)


        --有一个背景图
        local bgSprite = cc.Sprite:create("rw_7.png")
        bgSprite:setPosition(display.cx,display.cy)
        bgSprite:setScale(Adapter.MinScale)
        local bgW,bgH = bgSprite:getContentSize().width,bgSprite:getContentSize().height
        layer:addChild(bgSprite)
        self:addChild(layer)

        local effect = ui.newEffect({
                parent = bgSprite,
                effectName = "effect_ui_renwutupo_beijingguang",
                position = cc.p(bgW * 0.5,bgH * 0.6),
                loop = true,
                endRelease = true,
                animation = "guang",
                endListener = function( ... )

                end
            })


        --添加图标
        local icon = cc.Sprite:create("7rdj_21.png")
        icon:setPosition(bgW * 0.5,bgH * 0.6)
        bgSprite:addChild(icon)

        local goodlist =  splitStrBySep(SuccessTimeModel.items[1].resourceList, "||")
        --只处理第一个奖励物品
        local good = splitStrBySep(goodlist[1], ",")
        local curNum = math.ceil(serverInfo.FinishTargetCount / serverInfo.TotalTargetCount * tonumber(good[3]))
        local curNumP = math.ceil(serverInfo.FinishTargetCount / serverInfo.TotalTargetCount * 100)

        --描述字
        local tip = ui.newLabel({
                text = TR("开服大奖时间已到\n恭喜你完成奖励进度{06ff00}") .. curNumP .. "%" .. TR("\n{ffffff}可领取{db_1111.png}{06ff00}") .. curNum,
                needOutLine = true,
                size = 32,
                align = ui.TEXT_ALIGN_CENTER,
            })
        bgSprite:addChild(tip)
        tip:setPosition(bgW * 0.5,bgH * 0.45)
        tip:setMaxLineWidth(600)


        --领取按钮
        local drawBt = ui.newButton({
                normalImage = "c_7.png",
                text = TR("领取"),
                clickAction = function( ... )
                    --领取奖励
                    LoadingWait:begin()
                    HttpRequest("SuccessTargetInfo", "DrawTotalReward", {}, function( response )
                            -- body
                            LoadingWait:ends()
                            if response and response.Status == 0 then
                                ui.showFlashView({parent = self,text = TR("恭喜成功领取奖励")})

                                layer:removeFromParent()
                                --跳转到成就奖励
                                self:reStart()
                            end
                    end)

                end
            })
        bgSprite:addChild(drawBt)
        drawBt:setPosition(bgW * 0.5,bgH * 0.15)

        --如果玩家可以领取的的数量为0 直接领取跳转到成就奖励
        if curNum <= 0 then
            layer:removeFromParent()
            LoadingWait:begin()
            HttpRequest("SuccessTargetInfo", "DrawTotalReward", {}, function( response )
                    -- body
                    LoadingWait:ends()
                    if response and response.Status == 0 then
                        --跳转到成就奖励
                        self:reStart()
                    end
            end)
        end

    end
end


--创建万钻大奖提示界面

--jumpFunc 跳转到万钻大奖的函数

function SuccessTargetLayer:createHintLayer( jumpFunc )
    -- body
    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("开服大奖"),
        DIYUiCallback = function(target, BgSprite, mBgSize)

            local w,h = mBgSize.width,mBgSize.height

            LoadingWait:begin()
            HttpRequest("SuccessTargetInfo", "GetInfo", {}, function( response )
                -- body
                LoadingWait:ends()
                if tolua.isnull(BgSprite) then
                    return
                end
                if response and response.Status == 0 then
                    serverInfo = response.Value

                    if serverInfo.TotalTargetCount <= 0 then
                       serverInfo.TotalTargetCount = 1
                    end

                    --获取奖励数量 当前天数的
                    local goodlist
                    local curDay
                    for k,v in pairs(SuccessTimeModel.items) do
                        if not v.isSuccess then
                            --超过天数使用最后一天的数据
                            goodlist =  splitStrBySep(v.resourceList, "||")
                            curDay = v.openDay
                            if serverInfo.Day == v.openDay then
                                break
                            end
                        end
                    end
                    --只处理第一个奖励物品
                    local good = splitStrBySep(goodlist[1], ",")

                    local titleLabel = ui.newLabel({
                            text = TR("第") .. curDay .. TR("天开服大奖"),
                            color = ColorList.ccBlack,
                        })
                    titleLabel:setPosition(w * 0.5,h * 0.74)
                    BgSprite:addChild(titleLabel)

                    --如果可领取奖励中有当天的奖励 替换 serverInfo.FinishTargetCount 和 serverInfo.TotalTargetCount
                    for k,v in pairs(serverInfo.DrawDay) do
                        if v.Day == curDay then
                            serverInfo.FinishTargetCount = v.FinishTargetCount
                            serverInfo.TotalTargetCount = v.TotalTargetCount
                            break
                        end
                    end

                    --显示当前的全部的奖励
                    local tempCard = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                    tempCard:setPosition(w * 0.5,h * 0.62)
                    BgSprite:addChild(tempCard)


                    --当前进度条
                    local b = require("Common.ProgressBar").new({
                        bgImage = "c_55.png",
                        barImage = "c_56.png",
                        currValue = serverInfo.FinishTargetCount,
                        maxValue= serverInfo.TotalTargetCount,
                        barType = ProgressBarType.eHorizontal,
                        needLabel = true,
                        needShadow = true,                  -- 是否需要阴影
                    })
                    b:setPosition(w * 0.5,h * 0.45)
                    b:setScaleY(0.9)
                    b:setScaleX(0.45)
                    b.mProgressLabel:setScaleX(2.22)
                    b.mProgressLabel:setScaleY(1.11)
                    BgSprite:addChild(b)

                    --计算当前可领取的
                    local curNum = math.ceil(serverInfo.FinishTargetCount / serverInfo.TotalTargetCount * tonumber(good[3]))
                    local curNumP = math.ceil(serverInfo.FinishTargetCount / serverInfo.TotalTargetCount * 100)
                    --当前可领
                    local curReward = ui.newLabel({
                         text = TR("当前可获得:") .. "{6c0101}" .. curNum .. "{db_1111.png}",
                         x = w * 0.5,
                         y = h * 0.35,
                         align = cc.TEXT_ALIGNMENT_CENTER,
                         color = ColorList.ccBlack,
                         size = 24,
                    })
                    BgSprite:addChild(curReward)


                    --进入活动按钮
                    local takeBt = ui.newButton({
                            normalImage = "c_7.png",
                            text = TR("进入活动"),
                            clickAction = function( ... )

                                target:removeFromParent()

                                if jumpFunc then
                                    jumpFunc()
                                end
                            end
                        })
                    takeBt:setPosition(w * 0.5,h * 0.22)
                    BgSprite:addChild(takeBt)

                end
            end)
        end
    })
    return messageBox
end

--获取数字图片
function SuccessTargetLayer:getImageNumber(num)
    -- 1 2 3 4 --- 0
    -- 299 31
    local width = cc.Sprite:create("kfhd_28.png"):getContentSize().width / 10
    local s = CCLabelAtlas:create(tostring(num), "kfhd_28.png",width, 31, 0x30)
    return s
end

--查询该天使是否能领取大奖
function SuccessTargetLayer:canDrawReward( day )
    -- body
    for k,v in pairs(serverInfo.DrawDay) do
        if v.Day == day then
            return true
        end
    end
end

return SuccessTargetLayer
