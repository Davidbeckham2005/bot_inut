--[[
    文件名：TerritoryMapScene.lua
    描述：领地征讨地图界面
    创建人：xiaoxiang
    创建时间：2015.05.19
-- ]]

local TerritoryMapScene = class("TerritoryMapScene", function()
    return ui.newScene("TerritoryMapScene")
end)



local scheduleFuncVec = {}

--玩家的领地信息
local mCrusadeInfo
--好友的领地信息
local mFriendCrusadeInfo



--玩家的领地界面
--好友的领地界面
--领地状态
--[[local territoryState = {
    "";--当前应该挑战的领地
    "";--已经挑战过的领地，未派人巡逻
    "";--已经挑战的领地，已派人巡逻
    "";--可以收获的领地
    "";--未开启的领地
}]]

--[[

    参数 param.isFriend  是否是好友的领地界面

        param.friendID 好友的ID

        param.friendTerritoryData 好友的领地数据


]]

function TerritoryMapScene:ctor(param)
    param = param or {}
    if param.isFriend then
        mFriendCrusadeInfo = param.friendTerritoryData
        self:friendTerritoryInit()
    else
        self:playerTerritoryInit()
    end

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- todo
        elseif "exit" == event then
            -- todo
        elseif "enterTransitionFinish" == event then
            -- todo
            self:enterTransitionFinish()
        elseif "exitTransitionStart" == event then
            -- Todo
            self:exitTransitionStart()
        elseif "cleanup" == event then

        end
    end)


end

--创建玩家自己的领地界面
function TerritoryMapScene:playerTerritoryInit( ... )
    -- body
    local btnClose = ui.newButton({
        normalImage = "c_15.png",
        position = Adapter.AutoPos(1100, 610),
        clickAction = function()
            mCrusadeInfo = nil
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
            end
        end
    })

    btnClose:setScale(Adapter.MinScale)
    self:addChild(btnClose,1)

    local view = ccui.PageView:create()
    local winSize = cc.Director:getInstance():getWinSizeInPixels()
    view:setContentSize(winSize)
    self:addChild(view)
    view:setCustomScrollThreshold(winSize.width / 7)


    --领地征讨的规则介绍
    self.mHelpButton = ui.newButton({
            normalImage = "zh_4.png",
            clickAction = function()
                --创建帮助页面显示斗舞大会的规则
                local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--                        color4B = cc.c4b(0, 0, 0, 128),
                        bgImage = "c_43.png",
                        closeBtnImage = "c_15.png",
                        onCloseCallback = function(instance)
                            instance:removeFromParent()
                            self:resume()
                            self.cloud_Sprite:resume()
                        end,    
                        }))
                layer:setLocalZOrder(10)
                self:addChild(layer)
                local w,h = layer.mBgSize.width,layer.mBgSize.height
                --设置一下关闭按钮的位置
                layer.mCloseButton:setPosition(w * 0.91,h * 0.88)

                --游戏设置的标题
                local title = ui.createLabelWithBg({
                    bgFilename = "c_20.png",
                    labelStr = TR("规则"),
                    color = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    fontSize = 30,
                    offsetY = 10,
                    offset = 50,
                    needOutLine  = true,
                })
                title:setPosition(w * 0.5,h * 0.82)
                layer.mBgSprite:addChild(title)

                local view = ccui.ScrollView:create()
                view:setPosition(w * 0.1,h * 0.14)
                view:setContentSize(w * 0.8,h * 0.64)
                layer.mBgSprite:addChild(view)


                local text = ui.newLabel({
                    text = TR("")
                        .. TR("1.玩家每占领一个领地就可以上阵一个非神将的人物进行镇守巡逻。\n\n")
                        .. TR("2.领地巡逻每隔一段时间都会获得一次奖励，但是领取需要镇守结束。\n\n")
                        .. TR("3.领地巡逻需要消耗体力,当镇守成功时便会立即获得一定比例的经验。\n\n")
                        .. TR("4.领地有几率着火,着火状态需要好友帮忙灭火,灭火可以获得随机人物碎片,但每天只可以灭火三次。\n\n"),
                    --font = _FONT_LiSHU,
                    size = 30,
                    color = ColorList.ccBlack,
                })
                text:setMaxLineWidth(view:getContentSize().width)
                text:setAnchorPoint(cc.p(0,0))
                text:setPosition(0,0)
                text:setLineHeight(32)

                view:setInnerContainerSize(cc.size(text:getContentSize().width,text:getContentSize().height + 20))
                view:addChild(text)
                view:setBounceEnabled(true)

                --
                self:pause()
                self.cloud_Sprite:pause()

            end
    })
    self.mHelpButton:setPosition(Adapter.AutoPos(70, 570))
    self.mHelpButton:setScale(Adapter.MinScale)
    self:addChild(self.mHelpButton)



    for i = 1,#CrusadeNodeModel.items do

        local mapNodeInfo = CrusadeNodeModel.items[i]

        local layout = ccui.Layout:create()
        local mapSprite


        --创建地图上的节点
        for k,v in pairs(mapNodeInfo) do

            --设置下背景图
            if not mapSprite then
                mapSprite = cc.Sprite:create(v.mapBg .. ".jpg")
                mapSprite:setPosition(winSize.width * 0.5,winSize.height * 0.5)
                mapSprite:setScale(Adapter.MinScale)
                layout:addChild(mapSprite)
                layout:setContentSize(winSize)
                view:addPage(layout)



                -- 添加云层
                local cloud_Sprite = ScrollSprite:create(1, 0, "ldzt_21.png")
                cloud_Sprite:setPosition(1136 * 0.5,880 * 0.5)
                --cloud_Sprite:setAnchorPoint(cc.p(0, 0))
                cloud_Sprite:setScale(10)
                mapSprite:addChild(cloud_Sprite)
                cloud_Sprite:setOpacity(0)

                local fadeIn = cc.FadeIn:create(1)
                cloud_Sprite:runAction(fadeIn)

                self.cloud_Sprite = cloud_Sprite

                --添加鸟的特效
                self:addNiaoEffect(mapSprite)


                cloud_Sprite:getTexture():setAntiAliasTexParameters();

            end



            local posStr = v.pointsXY:split(",")
            local pos = cc.p(tonumber(posStr[1]),tonumber(posStr[2]))
            local nodeBt = ui.newButton({
                    --text = v.nodeName,
                    normalImage = v.nodeMap .. ".png",
                    position = cc.p(pos.x,pos.y);
                    clickAction = function( ... )
                        -- body
                        --self:addChild(require("Territory.TerritoryLayer").new(),2)
                    end
                })
            nodeBt:setAnchorPoint(cc.p(0,1))
            mapSprite:addChild(nodeBt)

            local localPosStr = v.locationXY:split(",")
            local localPos = cc.p(tonumber(localPosStr[1]),tonumber(localPosStr[2]))

            --领地的名字
            local nameLable = ui.createLabelWithBg({
                    bgFilename = "c_12.png",
                    labelStr = v.nodeName,
                    needOutLine = true,
                    fontSize = 30,
                    alignType = cc.TEXT_ALIGNMENT_CENTER,
                })

            mapSprite:addChild(nameLable,1)
            nameLable:setPosition(localPos.x,localPos.y - 170)
            nodeBt.nameLable = nameLable

            self.nodeBtVec = self.nodeBtVec or {}
            self.nodeModelData = self.nodeModelData or {}
            self.nodeBtVec[k] = nodeBt
            self.nodeModelData[k] = v

        end
    end


    --创建查看好友领地的按钮
    local bt = ui.newButton({
            normalImage = "ldzt_10.png",
            clickAction = function( ... )
                -- body
                --game.replaceScene(require("Territory.TerritoryMapScene").new({isFriend = true}), "CCtransitionCrossFade", 0.15)
                
                local layer
                layer = require("Territory.FriendsTerritoryLayer").new({
                    closeCallback = function ( ... )
                        -- body
                        layer:removeFromParent()
                        self:resume()
                        self.cloud_Sprite:resume()
                    end
                })

                self:addChild(layer,2)
                self:pause()
                self.cloud_Sprite:pause()
            end
        })
    bt:setScale(Adapter.MinScale)
    bt:setPosition(Adapter.AutoPos(1050,80))
    self:addChild(bt)



    --获取玩家的领地信息
    --有缓存数据直接使用

    if mCrusadeInfo then
        local cacheData = require("Territory.TerritoryDataHelper").mTerritoryInfo
        if cacheData then
            mCrusadeInfo = cacheData
        end
        self:createOutfireCount()
        self:afterPlayerTerritoryInit()
    else
        self:requestCrusadeInfo()
    end


    --self:createOutfireCount()
end


--完成数据请求后的操作
function TerritoryMapScene:afterPlayerTerritoryInit( ... )
    -- body

    for k, v in pairs(self.nodeModelData) do
        --找到节点的info
        local info
        for m,n in pairs(mCrusadeInfo.CrusadeEventInfo) do
            if v.ID == n.NodeId then
                info = n
            end
        end

        --节点状态
        self:crusadeNodeState(self.nodeBtVec[k],v,info)
        --响应函数
        self.nodeBtVec[k].mClickAction = function( ... )
            -- body
            self:crusadeNodeClick(self.nodeBtVec[k],v,info)
        end

        
        --如果有镇守需要显示倒计时且不能领取
        if info and info.EndDate > NetworkResData:getCurrentTime() then
            --显示倒计时
            local posStr = v.locationXY:split(",")
            local pos = cc.p(tonumber(posStr[1]),tonumber(posStr[2] - 200))

            local label = ui.newLabel({
                    text = TR("镇守中"),
                    needShadow = true,
                })
            label:setPosition(pos)
            self.nodeBtVec[k]:getParent():addChild(label)

            local endTimeStamp = info.EndDate
            local nowTimeStamp = NetworkResData:getCurrentTime()
            local timeLeft = endTimeStamp - nowTimeStamp
            table.insert(scheduleFuncVec,function( deltaTime )
                -- body
                if timeLeft - deltaTime <= 0 then
                    label:setString(string.format(TR("")))
                    return
                end

                timeLeft = timeLeft - deltaTime
                label:setString(string.format(TR("镇守中 %s"), formatTime(timeLeft)))
            
            end)

            scheduleFuncVec[#scheduleFuncVec](0)
        end
    end

    --定时刷新整个界面
    local delayAction = cc.Sequence:create(
        cc.DelayTime:create(30),
        cc.CallFunc:create(function( ... )
            -- body
            mCrusadeInfo = nil
            game.replaceScene(require("Territory.TerritoryMapScene").new({}), "CCtransitionCrossFade", 0.15)
        end))
    self:runAction(delayAction)

    delayAction = cc.Sequence:create(
        cc.DelayTime:create(29),
        cc.FadeOut:create(1)
        )
    self.cloud_Sprite:runAction(delayAction)

end


--创建好友的领地界面
function TerritoryMapScene:friendTerritoryInit(  )
    -- body

    --[[local btnClose = ui.newButton({
        normalImage = "c_15.png",
        position = Adapter.AutoPos(1105, 610),
        clickAction = function()
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.15)
            end
        end
    })

    btnClose:setScale(Adapter.MinScale)
    self:addChild(btnClose,1)]]

    local view = ccui.PageView:create()
    local winSize = cc.Director:getInstance():getWinSizeInPixels()
    view:setContentSize(winSize)
    self:addChild(view)
    view:setCustomScrollThreshold(winSize.width / 7)

    for i = 1,#CrusadeNodeModel.items do

        local mapNodeInfo = CrusadeNodeModel.items[i]

        local layout = ccui.Layout:create()
        local mapSprite




        --创建地图上的节点
        for k,v in pairs(mapNodeInfo) do
            --设置下背景图
            if not mapSprite then
                mapSprite = cc.Sprite:create(v.mapBg .. ".jpg")
                mapSprite:setPosition(winSize.width * 0.5,winSize.height * 0.5)
                mapSprite:setScale(Adapter.MinScale)
                layout:addChild(mapSprite)
                layout:setContentSize(winSize)
                view:addPage(layout)


                -- 添加云层
                local cloud_Sprite = ScrollSprite:create(1, 0, "ldzt_21.png")
                cloud_Sprite:setPosition(1136 * 0.5,880 * 0.5)
                --cloud_Sprite:setAnchorPoint(cc.p(0, 0))
                cloud_Sprite:setScale(10)
                mapSprite:addChild(cloud_Sprite)


                --添加鸟的特效
                self:addNiaoEffect(mapSprite)

                cloud_Sprite:getTexture():setAntiAliasTexParameters();
                
            end



            local posStr = v.pointsXY:split(",")
            local pos = cc.p(tonumber(posStr[1]),tonumber(posStr[2]))
            local nodeBt = ui.newButton({
                    --text = v.nodeName,
                    normalImage = v.nodeMap .. ".png",
                    position = cc.p(pos.x,pos.y);
                    clickAction = function( ... )
                        -- body
                        --self:addChild(require("Territory.TerritoryLayer").new(),2)
                    end
                })
            nodeBt:setAnchorPoint(cc.p(0,1))
            mapSprite:addChild(nodeBt)

            local localPosStr = v.locationXY:split(",")
            local localPos = cc.p(tonumber(localPosStr[1]),tonumber(localPosStr[2]))

            --领地的名字
            local nameLable = ui.createLabelWithBg({
                    bgFilename = "c_12.png",
                    labelStr = v.nodeName,
                    needOutLine = true,
                    fontSize = 30,
                    alignType = cc.TEXT_ALIGNMENT_CENTER,
                })
            mapSprite:addChild(nameLable,1)
            nameLable:setPosition(localPos.x,localPos.y - 170)
            nodeBt.nameLable = nameLable

            self.nodeBtVec = self.nodeBtVec or {}
            self.nodeModelData = self.nodeModelData or {}
            self.nodeBtVec[k] = nodeBt
            self.nodeModelData[k] = v

        end
    end





    --创建返回玩家领地的按钮
    local bt = ui.newButton({
            normalImage = "ldzt_11.png",
            clickAction = function( ... )
                -- body
                game.replaceScene(require("Territory.TerritoryMapScene").new({}), "CCtransitionCrossFade", 0.15)
            end
        })
    bt:setScale(Adapter.MinScale)
    bt:setPosition(Adapter.AutoPos(1050,80))
    self:addChild(bt)

    --创建查看好友领地的按钮
    local bt = ui.newButton({
            normalImage = "ldzt_10.png",
            clickAction = function( ... )
                -- body
                --game.replaceScene(require("Territory.TerritoryMapScene").new({isFriend = true}), "CCtransitionCrossFade", 0.15)
                self:addChild(require("Territory.FriendsTerritoryLayer").new(),2)
            end
        })
    bt:setScale(Adapter.MinScale)
    bt:setPosition(Adapter.AutoPos(1050,200))
    self:addChild(bt)



    --好友的领地
    local titleLable = ui.newLabel({
            text = mFriendCrusadeInfo.Name .. TR("的领地"),
            font = _FONT_BUTTON,
            --color = ColorList.ccGreen,
            needOutLine = true,
            size = 30,
            outLineSize = 4;
        })
    titleLable:setScale(Adapter.MinScale)
    titleLable:setPosition(Adapter.AutoPos(60,600))
    titleLable:setAnchorPoint(cc.p(0,0.5))
    self:addChild(titleLable)


    --self:requestFriendCrusadeInfo(friendID)

    self:createOutfireCount()

    self:afterFriendTerritoryInit()



end


--好友领地界面数据处理
function TerritoryMapScene:afterFriendTerritoryInit(  )
    -- body

    --找到需要处理的好友的领地信息
    local friendInfo = mFriendCrusadeInfo
    --[[for k,v in pairs(mFriendCrusadeInfo.FriendsFireInfo) do
        if v.PlayerId == friendID then
            info = v
            break
        end
    end]]

    for k, v in pairs(self.nodeModelData) do
        --找到节点的info
        local info
        if friendInfo then
            for m,n in pairs(friendInfo.FriendsFireInfo) do
                if v.ID == n.NodeId then
                    info = n
                end
            end
        end

        --节点状态
        self:friendCrusadeNodeState(self.nodeBtVec[k],v,info)
        --响应函数
        self.nodeBtVec[k].mClickAction = function( ... )
            -- body
            self:friendCrusadeNodeClick(self.nodeBtVec[k],v,info)
        end
    end



end



--创建可以灭火次数的标签
function TerritoryMapScene:createOutfireCount( ... )
    -- body
    local titleLable = ui.newLabel({
            text = TR("可帮好友灭火次数:") .. mCrusadeInfo.CrusadeInfo.OutfireCount .. "/" .. CrusadeModel.items[1].maxNumsDebuffRemove,
            --color = ColorList.ccGreen,
            needOutLine = true,
            size = 25,
            outLineSize = 2;
        })
    titleLable:setScale(Adapter.MinScale)
    titleLable:setPosition(Adapter.AutoPos(568,600))
    self:addChild(titleLable)
    self.titleLable = titleLable

    --计算灭火次数恢复时间
    --local leftTime = mCrusadeInfo.CrusadeInfo.OutfireRecoverDate - NetworkResData:getCurrentTime()

    scheduleFuncVec = {}

    table.insert(scheduleFuncVec,function( deltaTime )
        --[[leftTime = leftTime - deltaTime
        -- body
        if mCrusadeInfo.CrusadeInfo.OutfireCount >= CrusadeModel.items[1].maxNumsDebuffRemove then
            --达到最大值
            leftTime = mCrusadeInfo.CrusadeInfo.OutfireRecoverDate
        else
            if leftTime <= 0 then
               mCrusadeInfo.CrusadeInfo.OutfireCount = mCrusadeInfo.CrusadeInfo.OutfireCount + 1
               leftTime = CrusadeModel.items[1].debuffRemoveRecoverCD
               mCrusadeInfo.CrusadeInfo.OutfireRecoverDate = mCrusadeInfo.CrusadeInfo.OutfireRecoverDate + CrusadeModel.items[1].debuffRemoveRecoverCD
            end

            titleLable:setString(TR("可帮好友灭火次数:") .. mCrusadeInfo.CrusadeInfo.OutfireCount .. "/" .. CrusadeModel.items[1].maxNumsDebuffRemove)
        end]]
        --直接使用缓存数据
        if mCrusadeInfo then
            local cacheData = require("Territory.TerritoryDataHelper").mTerritoryInfo
            mCrusadeInfo = cacheData or mCrusadeInfo
            titleLable:setString(TR("可帮好友灭火次数:") .. mCrusadeInfo.CrusadeInfo.OutfireCount .. "/" .. CrusadeModel.items[1].maxNumsDebuffRemove)
        end
    end)

end


--获取玩家领地征讨的信息
function TerritoryMapScene:requestCrusadeInfo( ... )
    -- body
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "GetInfo", {}, function(response)
        LoadingWait:ends()
        if response.Status == 0 then
            mCrusadeInfo = response.Value

            self:createOutfireCount()

            self:afterPlayerTerritoryInit()

            --dump(mCrusadeInfo)
        end



    end)
end

--获取好友的征讨信息
function TerritoryMapScene:requestFriendCrusadeInfo(friendID)
    -- body
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "FriendsInfo", {}, function(response)
        LoadingWait:ends()

        if response.Status == 0 then
            mFriendCrusadeInfo = response.Value

            --dump(mFriendCrusadeInfo)

            self:createOutfireCount()

            self:afterFriendTerritoryInit(friendID)
        end


    end)
end

--计时
function TerritoryMapScene:enterTransitionFinish( ... )
    local lastTimeTick = os.time()
    -- body
    self.id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function( ... )
        -- body
        local deltaTime = os.time() - lastTimeTick
        lastTimeTick = os.time()

        for k,v in pairs(scheduleFuncVec) do
            v(deltaTime)
        end

        --print(#scheduleFuncVec)
    end,1,false)
end
function TerritoryMapScene:exitTransitionStart( ... )
    -- body
    scheduleFuncVec = {}
    cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.id)
end


--为按钮添加节点状态效果，玩家的领地 modelData 模型数据 nodeInfo 服务器获取的节点信息
function TerritoryMapScene:crusadeNodeState( bt,modelData,nodeInfo)
    -- body


    local localPosStr = modelData.locationXY:split(",")
    local localPos = cc.p(tonumber(localPosStr[1]),tonumber(localPosStr[2]))


    --当前需要挑战的
    if modelData.ID == mCrusadeInfo.CrusadeInfo.TowerCount then
        local effect = ui.newEffect({
            parent = parentNode,
            effectName = "effect_ui_zhanyijiaochadao",
            position = cc.p(localPos.x,localPos.y - 50),
            loop = true,
            endRelease = false,
        })

        bt:getParent():addChild(effect)

    --没人巡逻
    elseif modelData.ID < mCrusadeInfo.CrusadeInfo.TowerCount and not nodeInfo then
        local effect = cc.Sprite:create("ldzt_7.png")
        effect:setPosition(cc.p(localPos.x,localPos.y - 120))
        effect:setScale(0.7)
        bt:getParent():addChild(effect)
    --未开启
    elseif modelData.ID > mCrusadeInfo.CrusadeInfo.TowerCount then
        bt:getRendererNormal():getSprite():setGray(true)
        bt:getRendererClicked():getSprite():setGray(true)

        local effect = cc.Sprite:create("c_99.png")
        bt:getParent():addChild(effect)
        effect:setPosition(cc.p(localPos.x,localPos.y - 120))


    --有人巡逻
    elseif  modelData.ID < mCrusadeInfo.CrusadeInfo.TowerCount and nodeInfo then
        --着火 有奖励
        --取事件列表中时间最大的那个
        table.sort( nodeInfo.EventInfo,function( a,b )
            -- body
            return a.Crdate < b.Crdate
        end )

        --取时间最大的事件
        local event = nodeInfo.EventInfo[#nodeInfo.EventInfo]


        --是否有奖励领取
        --巡逻结束时间小于服务器时间可以领取奖励
        if nodeInfo.EndDate < NetworkResData:getCurrentTime() then
            local effect = ui.createLabelWithBg({
                    bgFilename = "ldzt_9.png",
                    labelStr = TR("可领取"),
                    needOutLine = true,
                    color = ColorList.ccGold,
                    alignType = cc.TEXT_ALIGNMENT_CENTER,
                    offsetY = -40,
                    offset = 0,
                    fontSize = 24,
                })
            effect:setPosition(cc.p(localPos.x + 80,localPos.y - 80))
            bt:getParent():addChild(effect)


            local a1 = cc.ScaleTo:create(0.2,1.2)
            local a2 = cc.ScaleTo:create(0.2,1.0)
            local a3 = cc.RepeatForever:create(cc.Sequence:create(a1,a2,cc.DelayTime:create(1)))
            effect:runAction(a3)


        elseif event.IsFire == 1 then
            local p = bt:getParent()
            local node = cc.Node:create()
            node:setPosition(cc.p(localPos.x + 80,localPos.y - 80))
            p:addChild(node)
            --着火的特效
            --需要自行添加数量
            for i = 1,3 do
                local fireEffect = ui.newEffect({
                    parent = node,
                    effectName = "effect_ui_miehuo",
                    position = cc.p(math.random(75) - 150,math.random(75) - 75),
                    loop = true,
                    endRelease = false
                })
                fireEffect:setScale((math.random(10)  + 10) / 10)
            end

            for i = 1,3 do
                local fireEffect = ui.newEffect({
                    parent = node,
                    effectName = "effect_ui_miehuo",
                    position = cc.p(math.random(75) - 75,math.random(75) - 40),
                    loop = true,
                    endRelease = false
                })
                fireEffect:setScale((math.random(10)  + 10) / 10)
            end


            --着火
            local effect = ui.createLabelWithBg({
                    bgFilename = "ldzt_8.png",
                    labelStr = TR("着火啦!"),
                    needOutLine = true,
                    color = ColorList.ccRed,
                    alignType = cc.TEXT_ALIGNMENT_CENTER,
                    offsetY = -15,
                    offset = 10,
                    fontSize = 20,
                })

            node:addChild(effect)


            bt.effect = node


            local a1 = cc.ScaleTo:create(0.2,1.2)
            local a2 = cc.ScaleTo:create(0.2,1.0)
            local a3 = cc.RepeatForever:create(cc.Sequence:create(a1,a2,cc.DelayTime:create(1)))
            effect:runAction(a3)


        end



    end

end

--为按钮添加节点状态效果，好友的领地
function TerritoryMapScene:friendCrusadeNodeState( bt,modelData,nodeInfo )
    -- body

    local localPosStr = modelData.locationXY:split(",")
    local localPos = cc.p(tonumber(localPosStr[1]),tonumber(localPosStr[2]))


    --着火的
    if nodeInfo and nodeInfo.IsFire == 1 then

        local p = bt:getParent()
        local node = cc.Node:create()
        node:setPosition(cc.p(localPos.x + 80,localPos.y - 80))
        p:addChild(node)
        --着火的特效
        --需要自行添加数量
        for i = 1,3 do
            local fireEffect = ui.newEffect({
                parent = node,
                effectName = "effect_ui_miehuo",
                position = cc.p(math.random(75) - 150,math.random(75) - 75),
                loop = true,
                endRelease = false
            })
            fireEffect:setScale((math.random(10)  + 10) / 10)
        end

        for i = 1,3 do
            local fireEffect = ui.newEffect({
                parent = node,
                effectName = "effect_ui_miehuo",
                position = cc.p(math.random(75) - 75,math.random(75) - 40),
                loop = true,
                endRelease = false
            })
            fireEffect:setScale((math.random(10)  + 10) / 10)
        end


        --着火
        local effect = ui.createLabelWithBg({
                bgFilename = "ldzt_8.png",
                labelStr = TR("着火啦!"),
                needOutLine = true,
                color = ColorList.ccRed,
                alignType = cc.TEXT_ALIGNMENT_CENTER,
                offsetY = -15,
                offset = 10,
                fontSize = 20,
            })

        node:addChild(effect)


        bt.effect = node


        local a1 = cc.ScaleTo:create(0.2,1.2)
        local a2 = cc.ScaleTo:create(0.2,1.0)
        local a3 = cc.RepeatForever:create(cc.Sequence:create(a1,a2,cc.DelayTime:create(1)))
        effect:runAction(a3)


    elseif modelData.ID >= mFriendCrusadeInfo.TowerCount then

        bt:getRendererNormal():getSprite():setGray(true)
        bt:getRendererClicked():getSprite():setGray(true)

        local effect = cc.Sprite:create("c_99.png")
        bt:getParent():addChild(effect)
        effect:setPosition(cc.p(localPos.x,localPos.y - 120))


    end

end

--节点按钮点击响应,玩家的领地
function TerritoryMapScene:crusadeNodeClick( bt,modelData,nodeInfo )
    -- body
    --已开启的

    if modelData.ID <= mCrusadeInfo.CrusadeInfo.TowerCount then
        game.replaceScene(require("Territory.TerritoryScene").new({
            territoryInfo = mCrusadeInfo,
            viewNodeID = modelData.ID,
            closeCallback = function( ... )
                -- body
                game.replaceScene(require("Territory.TerritoryMapScene").new({}), "CCtransitionCrossFade", 0.15)
            end
        }))



    --未开启的
    elseif modelData.ID > mCrusadeInfo.CrusadeInfo.TowerCount then
        ui.showFlashView({parent = self.mParentLayer, text = TR("领地未解锁!")})

    end


end

--节点按钮点击响应,好友的领地
function TerritoryMapScene:friendCrusadeNodeClick( bt,modelData,nodeInfo )
    -- body
    --着火的
    if nodeInfo and nodeInfo.IsFire == 1 then

        --检查玩家的灭火次数
        if mCrusadeInfo.CrusadeInfo.OutfireCount < 1 then
            ui.showFlashView({parent = self,text = TR("灭火次次数不足!")})
            return
        end

        --检查下背包
        if not checkBagSpace() then
            return
        end

        --帮助好友灭火
        LoadingWait:begin(self)
        HttpRequest("CrusadeInfo", "FriendFireOut", {mFriendCrusadeInfo.PlayerId,nodeInfo.NodeId}, function(response)
            LoadingWait:ends()
            if response.Status == 0 then
                if response.Value.IsSuccess == "True" then
                    --灭火成功,显示灭火获得奖励
                    --需要显示messagebox来显示物品
                    local mMessageBoxLayer
                    mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                        bgImage = "ldzt_20.png",
                        --title = TR("灭火成功"),
                        closeBtnImage = "c_15.png",
                        --[[middleBtnTitle = TR("确定"),
                        middleBtnCallback = function(target)
                            mMessageBoxLayer:removeFromParent()

                        end,]]

                        DIYUiCallback = function(target, BgSprite, mBgSize)
                            target.mCloseButton:setVisible(false)
                            local layer = cc.Layer:create()
                            target:addChild(layer)
                            layer:setTouchEnabled(true)
                            layer:registerScriptTouchHandler(function( event )
                                if event == "ended" then
                                    mMessageBoxLayer:removeFromParent()
                                end
                                return true
                            end)

                            target.mBgSize.width = target.mBgSize.width * 1.2
                            target.mBgSize.height = target.mBgSize.height * 0.8
                        end
                    })
                    self:addChild(mMessageBoxLayer)
                    mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, "", nil)

                    --本地的灭火次数减去
                    mCrusadeInfo.CrusadeInfo.OutfireCount = mCrusadeInfo.CrusadeInfo.OutfireCount - 1
                else
                    --灭火失败，可能是其他玩家把火灭了
                    ui.showFlashView({parent = self,text = TR("来慢了哟,该领地火已被其他玩家灭掉")})
                end

                bt.effect:removeFromParent()
                nodeInfo.IsFire = 0

                --及时刷新灭火次数
                if mCrusadeInfo and self.titleLable then
                    local cacheData = require("Territory.TerritoryDataHelper").mTerritoryInfo
                    mCrusadeInfo = cacheData or mCrusadeInfo
                    self.titleLable:setString(TR("可帮好友灭火次数:") .. mCrusadeInfo.CrusadeInfo.OutfireCount .. "/" .. CrusadeModel.items[1].maxNumsDebuffRemove)
                end


            end


        end)

    end

end

function TerritoryMapScene:addNiaoEffect(parent)
    local randPoint = {
        [1] = { cc.p(-100, math.random(0, display.top)),
                cc.p(display.cx, math.random(0, display.top)),
                cc.p(math.random(display.cx, display.cx + display.width), math.random(0, display.top)),
                cc.p(math.random(display.cx + display.width, display.width * 2 + 100), math.random(0, display.top)),
                6},
        [2] = { cc.p(math.random(0, display.cx), display.top),
                cc.p(math.random(display.cx, display.width), -100),
                cc.p(math.random(display.width, display.width + display.cx), -100),
                cc.p(math.random(display.width, display.width*2), display.top),
                6},
        [3] = { cc.p(math.random(0, display.cx), display.top),
                cc.p(math.random(display.cx, display.width), -100),
                cc.p(math.random(display.width, display.width + display.cx), -100),
                cc.p(math.random(display.width + display.cx, display.width*2), display.top),
                6},
        [4] = {
                cc.p(math.random(display.width + display.cx, display.width*2), display.top),
                cc.p(math.random(display.width, display.width + display.cx), -100),
                cc.p(math.random(display.cx, display.width), -100),
                cc.p(math.random(0, display.cx), display.top),
                6},
        [5] = {
                cc.p(math.random(display.width + display.cx, display.width*2), display.top),
                cc.p(math.random(display.cx, display.width), -100),
                cc.p(math.random(display.width, display.width + display.cx), -100),
                cc.p(math.random(0, display.cx), display.top),
                6},
        [6] = {
                cc.p(math.random(display.cx + display.width, display.width * 2 + 100), math.random(0, display.top)),
                cc.p(math.random(display.cx, display.cx + display.width), math.random(0, display.top)),
                cc.p(display.cx, math.random(0, display.top)),
                cc.p(-100, math.random(0, display.top)),
                6},
    }

    -- 添加飞鸟动画
    local niaoNode = cc.Node:create()
    local pos =  cc.p(0,0)
    if display.width < 1136 then
        pos.x = (1136 - display.width) * 0.5
    end
    if display.height < 880 then
        pos.y = (880 - display.height) * 0.5
    end
    niaoNode:setPosition(pos)
    parent:addChild(niaoNode)

    local niaoEffect = ui.newEffect({
        parent = niaoNode,
        effectName = "map/effect_ui_niao",
        position = cc.p(0, 0),
        loop = true,
        scale = Adapter.HeightScale,
        loop = true
    })

    local function getRandomPos()
        local r = math.random(1, 6)
        randPoint[r][5] = math.random(8, 15)

      
        randPoint[r][1].x = randPoint[r][1].x + pos.x
        randPoint[r][2].x = randPoint[r][2].x + pos.x 
        randPoint[r][3].x = randPoint[r][3].x + pos.x
        randPoint[r][4].x = randPoint[r][4].x + pos.x

        randPoint[r][1].y = randPoint[r][1].y + pos.y
        randPoint[r][2].y = randPoint[r][2].y + pos.y
        randPoint[r][3].y = randPoint[r][3].y + pos.y
        randPoint[r][4].y = randPoint[r][4].y + pos.y



        return randPoint[r]
    end

    BattleTrack = require("ComBattle.BattleTrack")
    local function callback()
        local rdm = getRandomPos()
        BattleTrack:bezierMove({node = niaoNode, cp1 = rdm[1], cp2 = rdm[2], cp3 = rdm[3], cp4 = rdm[4], time = rdm[5], callback = callback})
    end

    local rdm = getRandomPos()
    BattleTrack:bezierMove({node = niaoNode, cp1 = rdm[1], cp2 = rdm[2], cp3 = rdm[3], cp4 = rdm[4], time = rdm[5], callback = callback})
end


return TerritoryMapScene

