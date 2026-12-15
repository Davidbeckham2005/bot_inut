--[[
    文件名：TeamWaitScene
	描述： 组队界面
	创建人：黄涛（大）
	创建时间：2015.02.09
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()
local BattleDataCache = require("Adventure.BattleDataCache")

local TeamWaitScene = class("TeamWaitScene", function()
    return ui.newScene("TeamWaitScene")
end)

--[[
-- pargrams:
   {
    selectType (1:创建队伍 2:快速匹配)
    instanceId :副本Id
    teamInfor :组队数据
    fightInfor:快速匹配存在战斗数据
    fastSkip :快速跳过
   }
-- ]]
function TeamWaitScene:ctor(pargrams)


    self.mSelectType = pargrams.selectType or 1
    self.mTeamInfor = pargrams.teamInfor
    self.mInstanceId = pargrams.instanceId
    self.mFightInfor = pargrams.fightInfor
    self.mFastSkip = pargrams.fastSkip
    dump(self.mFastSkip,"AAAAAAAA")

   BattleDataCache:setTeamData(TeambattleNodeModel.items[self.mInstanceId].chapterModelID - 10)

    --判断自己是否为队长
    self.mIsLeader = false

   for i , v in pairs(pargrams.teamInfor or {}) do
   if type(v) == "table" and v.IsLeader == 1 and v.PlayerId == NetworkResData:getPlayerInfo(false).PlayerId then
           self.mIsLeader = true
       end
   end

    self.mBgLayer = require("Common.CommonBgLayer").new({title = "gh_80.png", bgSprite = "c_25.jpg", closeBtnImage = "",showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},  useBgAsParent = true,
    })
    self:addChild(self.mBgLayer)

    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    self.mSize  = self.mParentSprite:getContentSize()



    --背景底图
    local bgSprite = cc.Sprite:create("gh_58.jpg")
    self.mParentSprite:addChild(bgSprite)
    bgSprite:setPosition(cc.p(self.mSize.width * 0.5, 10))
    bgSprite:setAnchorPoint(cc.p(0.5, 0))


    --创建队伍
    local title = cc.Sprite:create("gh_71.png")
    self.mParentSprite:addChild(title)
    title:setPosition(cc.p(self.mSize.width * 0.5, self.mSize.height * 0.8))

    self.mTitleLable = ui.newLabel({
        text = "",
        size = 32,
        font = _FONT_PANGWA
    })
    self.mTitleLable:setPosition(cc.p(title:getContentSize().width * 0.5, title:getContentSize().height * 0.57))
    self.mTitleLable:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleLable:setColor(ColorList.ccGreen)
    title:addChild(self.mTitleLable)



    --创建队伍信息
    self:createTeamInfor()

    --快速组队
    if pargrams.selectType == 2 then
--        local titleSprite  = cc.Sprite:create("c_11.png")
--        titleSprite:setPosition(cc.p(self.mSize.width * 0.5, self.mSize.height * 0.8))
--        self.mParentSprite:addChild(titleSprite)




--        local titleLable  =  ui.newLabel({
--            text = TeamcopyModel.items[self.mInstanceId + 1].name,
--            size = 28,
--            font = _FONT_PANGWA
--        })
--        titleSprite:addChild(titleLable)
--        titleLable:setPosition(cc.p(titleSprite:getContentSize().width * 0.5, titleSprite:getContentSize().height * 0.5))

        self:createAction1()
    else


        --最低战斗力
        local FAP = ui.newLabel({
            text = string.format(TR("建议最低战斗力:%d"), TeambattleNodeModel.items[self.mInstanceId].proposeFAP),
            size = 24,
            needOutLine = true
        })
        FAP:setPosition(cc.p(self.mSize.width * 0.5, self.mSize.height * 0.06))
        FAP:setColor(cc.c3b(255,0,0))
        self.mParentSprite:addChild(FAP)

    end

   if self.mIsLeader == true then
       self.mFightButton = ui.newButton({
           normalImage   = "c_7.png",
           textColor = ColorList.ccWhite,
           outlineColor = ColorList.ccOutline,
           text = TR("开战"),
           fontSize = 30,
           textColor = ColorList.ccWhite,
           outlineColor = ColorList.ccOutline,
           anchorPoint = cc.p(0.5, 0.5),
           clickAction = function()
               self:requestBeginFight()
           end
       })
       self.mParentSprite:addChild(self.mFightButton)
       self.mFightButton:setPosition(cc.p(self.mSize.width * 0.65, self.mSize.height * 0.15))

       --全服邀请
       local allInvite = ui.newButton({
           normalImage = "c_7.png",
           fontSize = 30,
           text = TR("全服邀请"),
           clickAction = function()
               LoadingWait:begin(self)
               HttpRequest("TeambattleInfo","InviteAll", {self.mInstanceId}, function(event)
                   LoadingWait:ends()
                   if event and event.Status == 0 then
                       ui.showFlashView({parent = self, text = TR("全服邀请成功！")})

                       if self.mSelectType == 2 then
                           if not self.mScheduleHandle then
                               local onScheduler = function()
                                   self:requestTeamInfor()
                               end
                               self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 5, false)
                           end
                       end

                   end
               end)
           end
       })
       self.mParentSprite:addChild(allInvite)
       allInvite:setPosition(cc.p(self.mSize.width * 0.35, self.mSize.height * 0.15))

       if pargrams.selectType == 2 then
           self.mFightButton:setVisible(false)
           allInvite:setVisible(false)
       end





       self.mExitButton = ui.newButton({
           normalImage   = "c_15.png",
           clickAction = function()
               LoadingWait:begin(self)
               HttpRequest("TeambattleInfo","DismissTeam", {nil}, function(event)
                   LoadingWait:ends()
                   if event and event.Status == 0 then
                       game.replaceScene(require("InstanceZones.InstanceNewMainScene").new({selectId = BattleDataCache:getTeamData()}), "CCtransitionCrossFade", 0.15)
                   end
               end)
           end
       })
       self.mParentSprite:addChild(self.mExitButton)
       self.mExitButton:setPosition(cc.p(self.mSize.width * 0.95, self.mSize.height * 0.95))
   else
       self.mCanclebutton = ui.newButton({
           normalImage   = "c_7.png",
           text = TR("退出"),
           fontSize = 30,
           textColor = ColorList.ccWhite,
           outlineColor = ColorList.ccOutline,
           anchorPoint = cc.p(0.5, 0.5),
           clickAction = function()
               LoadingWait:begin(self)
               HttpRequest("TeambattleInfo","ExitTeam", {nil}, function(event)
                   LoadingWait:ends()
                   if event and event.Status == 0 then
                       game.replaceScene(require("InstanceZones.InstanceNewMainScene").new({selectId = BattleDataCache:getTeamData()}), "CCtransitionCrossFade", 0.15)
                   end
               end)
           end
       })
       self.mParentSprite:addChild(self.mCanclebutton)
       self.mCanclebutton:setPosition(cc.p(self.mSize.width * 0.5, self.mSize.height * 0.15))

   end


end

function TeamWaitScene:onExitTransitionStart()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

function TeamWaitScene:onEnterTransitionFinish()
    if self.mSelectType == 1 then
        self:requestTeamInfor()

        if not self.mScheduleHandle then
            local onScheduler = function()
                self:requestTeamInfor()
            end
            self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 5, false)
        end
    end
end

function TeamWaitScene:createTeamInfor(isKIck)

    if self.mTeamNode then
        self.mTeamNode:removeAllChildren()
    else
        self.mTeamNode = cc.Node:create()
        self.mParentSprite:addChild(self.mTeamNode)
    end

    --此处魔幻数字3代表最多3个人组队
    self.mBlackHeroList ={}
    local temp = self.mSelectType == 1 and #self.mTeamInfor or 1
    if isKIck then
        temp = #self.mTeamInfor
    end
    for i = 1, 3  do
        if i <= temp then
            local node = self:createHeroNode(self.mTeamInfor[i])
            self.mTeamNode:addChild(node)
            node:setPosition(cc.p(90+ (i-1) * 380, 70))
        else
            local balchHero  = cc.Sprite:create("gh_76.png")
            self.mTeamNode:addChild(balchHero)
            balchHero:setPosition(cc.p(175 + (i-1)*380, 260))

            table.insert(self.mBlackHeroList, balchHero)

            if self.mIsLeader == true then
                local kuang = cc.Sprite:create("hy_2.png")
                kuang:setPosition(cc.p(220, 255))
                balchHero:addChild(kuang)

                local button = ui.newButton({
                    normalImage   = "gh_70.png",
                    clickAction = function()
                        self:requestFriendAndGuildInfor(self.mInstanceId)
                    end
                })
                kuang:addChild(button)
                button:setPosition(cc.p(kuang:getContentSize().width * 0.5, kuang:getContentSize().height * 0.6))
            end
        end
    end
end

function TeamWaitScene:createHeroNode(itemInfor)

    local node = cc.Node:create()
if type(itemInfor) ~= "table" then
return node
end

    --人物模型
    local figureNode = cc.Node:create()
    node:addChild(figureNode)

    local heroModel = HeroModel.items[itemInfor.HeadImageId] or HeroModel.items[itemInfor.HeroModelId] or HeroModel.items[12010001]
    local figureName = heroModel and heroModel.largePic or "hero_quanyeacha"
    if heroModel and heroModel.specialType == 255 then  -- 主角
        local fashionModelId = itemInfor.FashionModelId
        if fashionModelId and FashionModel.items[fashionModelId] then
            figureName = FashionModel.items[fashionModelId].actionPic
        end
    end
    
    figureNode.figure = figure.createFigure({
        --heroModelID = itemInfor.HeadImageId,
        figureName  = figureName,
        parent      = figureNode,
        position    = cc.p(0, 0),
        scale       = 0.7,
    })
    figureNode:setPosition(cc.p(100, 70))


    --是否为队长
    if itemInfor.IsLeader == 1 then

        local tempSprite = ui.createLabelWithBg({
            bgFilename = "gh_57.png",
            labelStr = TR("队长"),
            fontSize = 28,
            color = ColorList.ccGold,
            offset = 50,
            needOutLine = true,
        })

        tempSprite:setPosition(cc.p(50, 420))
        node:addChild(tempSprite)

        self.mTitleLable:setString(string.format("+%d%s", tonumber(itemInfor.FightAdd) or 0,"%"))
    elseif self.mIsLeader == true then
        local kuang = cc.Sprite:create("hy_2.png")
        kuang:setPosition(cc.p(220, 320))
        node:addChild(kuang)

        local button =  ui.newButton({
            normalImage = "gh_59.png",
            clickAction = function()
                LoadingWait:begin(self)
                HttpRequest("TeambattleInfo","KickOutTeam", {itemInfor.PlayerId}, function(event)
                    LoadingWait:ends()
                    if event and event.Status == 0 then
                        self.mTeamInfor = event.Value
                        self:createTeamInfor(true)
                    end
                end)
            end
        })
        kuang:addChild(button)
        button:setPosition(cc.p(kuang:getContentSize().width * 0.5, kuang:getContentSize().height * 0.6))
    end

    --等级
    local lv =  ui.newLabel({
        text = string.format("%d", tonumber(itemInfor.Lv) or 1),
        size = 22,
        needOutLine = true
    })
    node:addChild(lv)
    lv:setPosition(cc.p(50, 390))

    --名字
    local name =  ui.newLabel({
        text = tostring(itemInfor.Name or ""),
        size = 22,
        font = _FONT_PANGWA,
        needOutLine = true
    })
    node:addChild(name)
    name:setAnchorPoint(cc.p(0, 0.5))
    name:setPosition(cc.p(90, 390))

    --战斗力
    local FAP =  ui.newLabel({
        text = string.format(TR("战力:{fbfe00}%d"), tonumber(itemInfor.FAP) or 0),
        size = 22,
        needOutLine = true
    })
    node:addChild(FAP)
    FAP:setPosition(cc.p(100, 360))


    return node

end

function TeamWaitScene:createAction1()

    --匹配开始
    self:createPipei()


    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end

    self.mParentSprite:runAction(cc.Sequence:create(
    cc.DelayTime:create(1),
    cc.CallFunc:create(
        function()
            self.mBlackHeroList[1]:removeFromParent()
            self.mBlackHeroList[1]=nil
            local node = self:createHeroNode(self.mTeamInfor[2])
            self.mTeamNode:addChild(node)
            node:setPosition(cc.p(470, 70))
        end
    ),
    cc.DelayTime:create(1),
    cc.CallFunc:create(
        function()
            self.mBlackHeroList[2]:removeFromParent()
            self.mBlackHeroList[2] = nil
             local node = self:createHeroNode(self.mTeamInfor[3])
                self.mTeamNode:addChild(node)
             node:setPosition(cc.p(850, 70))
        end
    ),
    cc.CallFunc:create(
        function()
            self.mTempLabel:setString(TR("匹配完成！"))
            self.mTempLabel:removeFromParent()
            self.mFightButton:setVisible(true)
        end
    ),
    cc.DelayTime:create(0.5),
    cc.CallFunc:create(
        function()
--            self.mTempLabel:removeFromParent()
--            --开始战斗
--            if self.mFightInfor then
--                dump(self.mFightInfor)
--                require("ComBattle.BattleEntry"):startBattle({
--                    data = self.mFightInfor,
--                    sceneViewType = BattleSceneViewType.eReplaceScene,
--                    type = BattleViewType.eTeam,
--                    display = getBattleDisplayInfo(BattleType.eTeam),
----                    map = {TeambattleNodeModel.items[self.mInstanceId].fightBgPic,TeambattleNodeModel.items[self.mInstanceId].fightBgPic,TeambattleNodeModel.items[self.mInstanceId].fightBgPic},
--                    bgMusic = BattleBGMuisc.eFirst,
--                    fastSkip = true,
--                    callback = function(result)
--                        dump(result)
----                        LoadingWait:begin(cc.Director:getInstance():getRunningScene())
----                        HttpRequest("TeamcopyInfo","ReceiveHistoryReward", {nil}, function(event)
----                            LoadingWait:ends()
----                            if event and event.Status == 0 then
----                                local params = clone(event.Value)
----                                params.closeCallBack = function(layer)
----                                    game.replaceScene(require("InstanceZones.InstanceNewMainScene").new(), "CCtransitionCrossFade", 0.15)
----                                end
----                                local winHintLayer = require("InstanceZones.InstanceWinHintLayer").new(params)
----                                cc.Director:getInstance():getRunningScene():addChild(winHintLayer, DefaultZOrder.eMsgBox)
----                            end
----
----                        end)
--                    end})
--            end
        end
        )

    ))

end

function TeamWaitScene:createAction2()

    --匹配开始
    self:createPipei()

    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end

    self.mParentSprite:runAction(cc.Sequence:create(
    cc.DelayTime:create(1),
    cc.CallFunc:create(function()
        self.mBlackHeroList[1]:removeFromParent()
        self.mBlackHeroList[1] = nil
        local node = self:createHeroNode(self.mTeamInfor[3])
        self.mParentSprite:addChild(node)
        node:setPosition(cc.p(850, 70))
    end),
    cc.CallFunc:create(
        function()
           self.mTempLabel:setString(TR("匹配完成！"))
        end
    ),
    cc.DelayTime:create(0.5),
    cc.CallFunc:create(function()
        self.mTempLabel:removeFromParent()
        --开始战斗
        if self.mFightInfor then
            local display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip)
            require("ComBattle.BattleEntry"):startBattle({
                data = self.mFightInfor,
                skip = display.skip,
                tuoguan = display.tuoguan,
                skill = display.skill,
                --display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip),
                mapId = TeambattleNodeModel.items[self.mInstanceId].fightBgPic,
                --fastSkip = self.mFastSkip,
                callback = function(result)
                end})
        end
    end)
    ))

end

function TeamWaitScene:createPipei()
    --按钮不显示

     if self.mFightButton then
         self.mFightButton:setVisible(false)
     end
     if self.mExitButton then
         self.mExitButton:setVisible(false)
     end
     if self.mCanclebutton then
         self.mCanclebutton:setVisible(false)
     end
     if self.mBlackHeroList then
         for i ,v in pairs(self.mBlackHeroList) do
             if v then
                 v:removeAllChildren()
             end
         end
     end



    local stringlist ={
        TR("{00ecff}匹配中"),
        TR("{00ecff}匹配中."),
        TR("{00ecff}匹配中.."),
        TR("{00ecff}匹配中..."),
        TR("{00ecff}匹配中...."),
    }

    self.mTempLabel = ui.newLabel({
        text = TR("{00ecff}匹配中"),
        size = 32,
        needOutLine = true,
        font = _FONT_PANGWA
    })
    self.mTempLabel:setPosition(cc.p(self.mSize.width * 0.43, self.mSize.height * 0.12))
    self.mTempLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mParentSprite:addChild(self.mTempLabel)

    local tempNumber = 0
    self.mTempLabel:scheduleUpdateWithPriorityLua(function()
        tempNumber = tempNumber + 1
        local temp = math.floor(tempNumber / 10)%5 + 1
        self.mTempLabel:setString(stringlist[temp])
    end, 1)
end

--[[
--请求好友和工会信息
-- ]]
function TeamWaitScene:requestFriendAndGuildInfor(Id)
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","GetFriendsOrGuildMembers", {Id}, handler(self, self.responseFriendAndGuildInfor))
end

function TeamWaitScene:responseFriendAndGuildInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
       local temp ={}
       if event.Value.GuildPlayer then
           for i ,v in pairs(event.Value.GuildPlayer) do
               local temp2 = v
               temp2.PlayerType = 0
               table.insert(temp, temp2)
           end
       end
       if event.Value.FriendPlayer then
           for i ,v in pairs(event.Value.FriendPlayer) do
               local temp2 = v
               temp2.PlayerType = 1
               table.insert(temp, temp2)
           end
       end
       cc.Director:getInstance():pushScene(require("InstanceZones.SeclectTeamScene").new({instanceId = self.mInstanceId , selectType = 2, playerInfor = temp, closeCallBack = function()
           self.mSelectType = 1
           cc.Director:getInstance():popScene()
        end}))
    end

end

function TeamWaitScene:requestTeamInfor()
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","GetMyTeamInfo", {nil}, handler(self, self.responseTeamInfor))
end

function TeamWaitScene:responseTeamInfor(event)
    LoadingWait:ends()
    if tolua.isnull(self) then
        return
    end
    if event and event.Status == 0 then
        if event.Value.IsInTeam and event.Value.IsInTeam == 0 then
            ui.showFlashView({parent = self, text = TR("你已经被踢出队伍！"), callback = function()
                game.replaceScene(require("InstanceZones.InstanceNewMainScene").new(), "CCtransitionCrossFade", 0.15)
            end})

            return
        end
        local index = #self.mTeamInfor
        if event.Value.TeamsInfo then
            if #self.mTeamInfor ~= #event.Value.TeamsInfo then
                self.mTeamInfor = event.Value.TeamsInfo
                if not event.Value.FightInfo then
                    self:createTeamInfor()
                end
            end
        end

        if event.Value.FightInfo then
            self.mFightInfor = event.Value.FightInfo
            if index == 1 then
                self:createAction1()
            elseif index == 2 then
                self:createAction2()
            elseif index == 3 then

                if self.mScheduleHandle then
                    scheduler:unscheduleScriptEntry(self.mScheduleHandle)
                    self.mScheduleHandle = nil
                end
                BattleDataCache:setTeamData(TeambattleNodeModel.items[self.mInstanceId].chapterModelID - 10)
                local display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip)
                display.skip.display = self.mFastSkip
                require("ComBattle.BattleEntry"):startBattle({
                    data = event.Value.FightInfo,
                    --display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip),
                    skip = display.skip,
                    tuoguan = display.tuoguan,
                    skill = display.skill,
                    --map = ConfigFunc:getBattleNodeBgList(),
                    mapId = TeambattleNodeModel.items[self.mInstanceId].fightBgPic,
                    --fastSkip = self.mFastSkip,
                    callback = function(result)
                        local params = clone(event.Value)
                        params.IsWinFight = event.Value.FightInfo.IsWinFight
                        params.TeamInfo = event.Value.FightInfo.TeamInfo
                        params.closeCallBack = function(layer)
                            game.replaceScene(require("InstanceZones.InstanceNewMainScene").new({selectId = BattleDataCache:getTeamData()}), "CCtransitionCrossFade", 0.15)
                        end

                        local winHintLayer = require("InstanceZones.InstanceWinHintLayer").new(params)
                        cc.Director:getInstance():getRunningScene():addChild(winHintLayer, DefaultZOrder.eMsgBox)
                    end})
            end
        end
    end

end


function TeamWaitScene:requestBeginFight()
  if not self.mTeamInfor or #self.mTeamInfor < 3 then
     ui.showFlashView({text = TR("满3人才能开战")})
     return
  end
  LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","Fight", {nil}, handler(self, self.responseBeginFight))
end

function TeamWaitScene:responseBeginFight(event)
  LoadingWait:ends()
    if event and event.Status == 0 then

        local temp = #self.mTeamInfor
        if event.Value.TeamsInfo then
            self.mTeamInfor = event.Value.TeamsInfo
        end

        if event.Value.FightInfo then
            self.mFightInfor = event.Value.FightInfo
        end
        if temp == 1 then
            self:createAction1()
        elseif temp == 2 then
            self:createAction2()
        elseif temp == 3 then

            if self.mScheduleHandle then
                scheduler:unscheduleScriptEntry(self.mScheduleHandle)
                self.mScheduleHandle = nil
            end

            local display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip)
            display.skip.display = self.mFastSkip
            require("ComBattle.BattleEntry"):startBattle({
                data = event.Value.FightInfo,
                --display = getBattleDisplayInfo(BattleType.eTeam, self.mFastSkip),
                skip = display.skip,
                tuoguan = display.tuoguan,
                skill = display.skill,
                --map = ConfigFunc:getBattleNodeBgList(),
                --fastSkip = self.mFastSkip,
                mapId = TeambattleNodeModel.items[self.mInstanceId].fightBgPic,
                callback = function(result)
                    local params = clone(event.Value)
                    params.IsWinFight = event.Value.FightInfo.IsWinFight
                    params.TeamInfo = event.Value.FightInfo.TeamInfo
                    params.closeCallBack = function(layer)
                        game.replaceScene(require("InstanceZones.InstanceNewMainScene").new({selectId = BattleDataCache:getTeamData()}), "CCtransitionCrossFade", 0.15)
                    end

                    local winHintLayer = require("InstanceZones.InstanceWinHintLayer").new(params)
                    cc.Director:getInstance():getRunningScene():addChild(winHintLayer, DefaultZOrder.eMsgBox)
                end})
        end
    elseif event and event.Status == -7121 then
        ui.showFlashView({text = TR("有玩家退出了队伍")})
    end

end

return TeamWaitScene
