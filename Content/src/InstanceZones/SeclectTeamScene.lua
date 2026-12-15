--[[
    文件名：SeclectTeamScene
	描述：邀请或者查找组队副本
	创建人：黄涛（大）
	创建时间：2015.02.05
-- ]]

--require("Config.TeamcopyModel")

local SeclectTeamScene = class("SeclectTeamScene", function()
    return ui.newScene("SeclectTeamScene")
end)

--[[
-- pargrams:{
--  selectType (1:查找队伍 2:邀请 3:加入副本)
    instanceId (副本Id)
    instanceInfor(副本状态信息)
    playerInfor(邀请好友信息)
    closeCallBack(关闭按钮回调函数)
-- }
-- ]]
function SeclectTeamScene:ctor(pargrams)
    local title ={"gh_81.png", "gh_79.png", "gh_83.png" }

    self.mSelectType = pargrams.selectType or 1
    self.mInstanceId = pargrams.instanceId
    self.mPlayerInfor = pargrams.playerInfor
    self.mInstanceInfor = pargrams.instanceInfor

    self.mBgLayer = require("Common.CommonBgLayer").new({title = title[self.mSelectType], bgSprite = "c_25.jpg", closeBtnImage = "c_15.png",showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},  useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        if pargrams.closeCallBack then
            pargrams.closeCallBack()
        else
            game.replaceScene(require("InstanceZones.InstanceNewMainScene").new(), "CCtransitionCrossFade", 0.15)
        end

    end,
    })
    self:addChild(self.mBgLayer)



    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    local size = self.mParentSprite:getContentSize()


    --背景图
    local bgSprite = cc.Sprite:create("db_7.jpg")
    self.mParentSprite:addChild(bgSprite)
    bgSprite:setPosition(cc.p(size.width * 0.5 ,90))
    bgSprite:setAnchorPoint(cc.p(0.5, 0))

    if self.mSelectType == 2 then
        self:createListView()
    end


    if self.mSelectType == 1 or  self.mSelectType == 2 then
        local pButton = ui.newButton({
            normalImage  = "c_7.png",
            text = self.mSelectType == 1 and TR("创建队伍") or TR("一键邀请"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                if self.mSelectType == 1 then
--                    if
                    self:requestCreateTeamInfor()
                else
                    self:requestOneKey()
                end
            end,
            position = cc.p(size.width * 0.85, 20),
        })
        self.mParentSprite:addChild(pButton)
    end



    --左下角提示语
    if self.mSelectType == 1 then

    elseif self.mSelectType == 2 then
        local tishi = ui.newLabel({
            text = TR("只能邀请在线的好友或同工会成员"),
            font = _FONT_DEFAULT,
            size = 26,
        })
        tishi:setPosition(cc.p(size.width * 0.1, size.height * 0.075))
        tishi:setColor(cc.c3b(0,0,0))
        tishi:setAnchorPoint(cc.p(0, 0.5))
        self.mParentSprite:addChild(tishi)
    else
        --挑战次数
        self.mChallangeCount = ui.newLabel({
            text = string.format(TR("挑战次数:{06ff00}%d/%d"), 0, TeamcopyConfig.items[1].fightNumMax),
            font = _FONT_PANGWA,
            size = 24,
            needOutLine = true
        })
        self.mChallangeCount:setPosition(cc.p(size.width * 0.05, size.height * 0.075))
        self.mChallangeCount:setAnchorPoint(cc.p(0, 0.5))
        self.mParentSprite:addChild(self.mChallangeCount)

        --助攻次数
        self.mHelp = ui.newLabel({
            text = string.format(TR("助攻次数:{06ff00}%d/%d"), 0, TeamcopyConfig.items[1].helpNumMax),
            font = _FONT_PANGWA,
            size = 24,
            needOutLine = true
        })
        self.mHelp:setPosition(cc.p(size.width * 0.3, size.height * 0.075))
        self.mHelp:setAnchorPoint(cc.p(0, 0.5))
        self.mParentSprite:addChild(self.mHelp)

    end

end

function SeclectTeamScene:createListView()

    local size = self.mParentSprite:getContentSize()

    if #self.mPlayerInfor > 6 then
        --下箭头
        local jiantou = cc.Sprite:create("c_35.png")
        jiantou:setPosition(cc.p(size.width * 0.5, size.height * 0.13))
        self.mParentSprite:addChild(jiantou)
    elseif #self.mPlayerInfor == 0 then
        local emptyHintSprite = cc.Sprite:create("c_136.png")
        emptyHintSprite:setPosition(cc.p(size.width * 0.5, size.height * 0.5))
        self.mParentSprite:addChild(emptyHintSprite)

        local lableNoBossHint = ui.newLabel({
            text = (self.mSelectType == 1 and TR("还没有可选队伍哦！")) or (self.mSelectType == 3 and TR("邀请消息已经过期！")) or TR("还没有可选队友哦！"),
            x = 435,
            y = 130,
            font = _FONT_TITLE,
            size = 32,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER
        })
        emptyHintSprite:addChild(lableNoBossHint)
    end




    --ListView

    local listSize = cc.size(size.width * 0.92, size.height * 0.72)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p(size.width * 0.03, size.height * 0.15))
    self.mParentSprite:addChild(self.mListView)

    local cellCount = math.ceil(#self.mPlayerInfor / 2)


    for cellIndex = 1, cellCount do
        local tempLvItem = ccui.Layout:create()
        tempLvItem:setContentSize(cc.size(size.width * 0.4, size.height * 0.26))

        for i = 1,  cellIndex == cellCount and #self.mPlayerInfor % 2 ~= 0 and 1 or 2  do
            local node = self:createItem(self.mPlayerInfor[(cellIndex - 1) * 2 + i])
            tempLvItem:addChild(node)
            node:setPosition(cc.p(50 + (i + 1) % 2 * 500, 20))
        end
        self.mListView:pushBackCustomItem(tempLvItem)
    end
end


function SeclectTeamScene:createItem(temp)

    local itemInfor ={}
    if self.mSelectType == 1 then
        for i , v in pairs(temp.TeamsInfo) do
            if v.IsLeader == 1 then
                itemInfor = v
            end
        end
    else
        itemInfor = temp
    end



    local node = cc.Node:create()

    local bgSize = cc.size(500, 150)

    local heroCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false})
    heroCard:setHero({Id = itemInfor.HeadImageId, HeroModelId = itemInfor.HeadImageId},{CardShowAttr.eBorder})
    heroCard:setPosition(cc.p(bgSize.width * 0.1, bgSize.height * 0.5))
    node:addChild(heroCard)

    --抢夺按钮
    local button = ui.newButton({
        normalImage   = "c_7.png",
        text = self.mSelectType == 2 and TR("邀请") or TR("加入"),
        fontSize = 30,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        anchorPoint = cc.p(0.5, 0.5),
        clickAction = function()
            if self.mSelectType == 1 then
                self:requestEnterTeam(self.mInstanceId + 1, temp.TeamId)
            elseif  self.mSelectType == 2 then
                self:requestInviteFriends(self.mInstanceId, temp.PlayerId)
            elseif  self.mSelectType == 3 then
                if self.mInstanceInfor then
                    if self.mInstanceInfor.FightNum <= 0 and  self.mInstanceInfor.HelpNum then
                        ui.showFlashView({parent = self, text = TR("今天的挑战次数已用完！")})
                        return
                    end
                end

                if itemInfor.IsDateOut and itemInfor.IsDateOut == 1 then
                    ui.showFlashView({parent = self, text = TR("邀请信息已经过期！")})
                end
                self.mInstanceId = itemInfor.TeamcopyModelId - 1
                self:requestEnterTeam(itemInfor.TeamcopyModelId, temp.TeamId)
            end
        end,
        position = cc.p(bgSize.width * 0.75, bgSize.height * 0.45),
    })
    node:addChild(button)


    local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple, ColorList.ccGold }
    local nameLable  = ui.newLabel({
        text = itemInfor.Name,
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    nameLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.75))
    nameLable:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(nameLable)


    --等级
    local LvLable = ui.newLabel({
        text = TR("等级:"),
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    LvLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.5))
    LvLable:setColor(ColorList.ccWhite)
    LvLable:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(LvLable)

    local quality = ui.createLabelWithBg(
        {
            bgFilename = "dz_4.png",   -- 背景图片的文件名
            labelStr = string.format("%d", itemInfor.Lv),       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needShadow = true,
        }
    )
    quality:setAnchorPoint(cc.p(0, 0.5))
    quality:setPosition(cc.p(bgSize.width * 0.35, bgSize.height * 0.5))
    node:addChild(quality)

    --等级
    local lvLable = ui.newLabel({
        text = TR("战力:"),
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    lvLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.3))
    lvLable:setColor(ColorList.ccWhite)
    lvLable:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(lvLable)

    local lv = ui.createLabelWithBg(
        {
            bgFilename = "dz_4.png",   -- 背景图片的文件名
            labelStr =  string.format("%d", itemInfor.FAP),       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needShadow = true,
        }
    )
    lv:setAnchorPoint(cc.p(0, 0.5))
    lv:setPosition(cc.p(bgSize.width * 0.35, bgSize.height * 0.3))
    node:addChild(lv)

    --公会
--    local colorList = {ColorList.ccWhite, ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple}
    if itemInfor.Guild and itemInfor.Guild ~="" and  self.mSelectType == 1 then
        local tempLable = ui.newLabel({
            text = TR("公会:")..itemInfor.Guild,
            font = _FONT_DEFAULT,
            size = 22,
            needShadow  = true ,
        })
        tempLable:setColor(ColorList.ccGold)
        tempLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.11))
        tempLable:setAnchorPoint(ccp(0, 0.5))
        node:addChild(tempLable)
    end

    if itemInfor.PlayerType and self.mSelectType == 2 then
        local tempLable = ui.newLabel({
            text = "",
            font = _FONT_DEFAULT,
            size = 22,
            needShadow  = true ,
        })
        tempLable:setColor(ColorList.ccGold)
        tempLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.11))
        tempLable:setAnchorPoint(ccp(0, 0.5))
        node:addChild(tempLable)

        if itemInfor.PlayerType == 0 then
            tempLable:setString(TR("同公会"))
        else
            tempLable:setString(TR("好友"))
        end
    end

    if itemInfor.TeamcopyModelId and self.mSelectType == 3 then
        local table = TeamcopyModel.items[itemInfor.TeamcopyModelId]

        local tempLable = ui.newLabel({
            text = TR("副本:")..table.name,
            font = _FONT_DEFAULT,
            size = 22,
            needShadow  = true ,
        })
        tempLable:setColor(ColorList.ccOranger)
        tempLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.11))
        tempLable:setAnchorPoint(ccp(0, 0.5))
        node:addChild(tempLable)

    end


    --横线
    local lineSprite = cc.Sprite:create("c_40.png")
    lineSprite:setPosition(cc.p(bgSize.width * 0.45, - bgSize.height * 0.05))
    lineSprite:setScaleX(2)
    node:addChild(lineSprite)

    return node

end

function SeclectTeamScene:onEnterTransitionFinish()
    --当查找组队的时候，请求组队副本数据
    if self.mSelectType == 1 then
        self:requestSelectTeamInfor()
    elseif self.mSelectType == 3 then --获取邀请信息
        self:requestInviteInfo()
    end
end


--获取组队信息
function SeclectTeamScene:requestSelectTeamInfor()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","GetTeamsInfo", {self.mInstanceId + 1}, handler(self, self.responseSelectTeamInfor))
end

function SeclectTeamScene:responseSelectTeamInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        dump(event)
        self.mPlayerInfor = event.Value
        self:createListView()
    end

end

--创建队伍

function SeclectTeamScene:requestCreateTeamInfor()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","CreatTeams", {self.mInstanceId + 1}, handler(self, self.responseCreateTeamInfor))
end

function SeclectTeamScene:responseCreateTeamInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        game.replaceScene(require("InstanceZones.TeamWaitScene").new({teamInfor  = event.Value, instanceId = self.mInstanceId, instanceInfor = self.mInstanceInfor}), "CCtransitionCrossFade", 0.15)
    end
end

--邀请组队

--[[
--instanceId :副本Id
--Playerd :玩家Id
-- ]]

function SeclectTeamScene:requestInviteFriends(instanceId,Playerd)
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","InviteFriends", {instanceId,Playerd}, handler(self, self.responseInviteFriends))
end

function SeclectTeamScene:responseInviteFriends(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        ui.showFlashView({parent = self, text = TR("邀请成功！")})
    end
end


--一键邀请
function SeclectTeamScene:requestOneKey()
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","InviteFriendsForOneKey", {self.mInstanceId}, handler(self, self.responseOneKey))
end

function SeclectTeamScene:responseOneKey(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        ui.showFlashView({parent = self, text = TR("一键邀请成功！")})
    end
end

--加入队伍
--[[
--instanceId:副本Id
--teamId:队伍Id
-- ]]
function SeclectTeamScene:requestEnterTeam(instanceId, teamId)
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","InterTeam", {instanceId, teamId}, handler(self, self.responseEnterTeam))
end



function SeclectTeamScene:responseEnterTeam(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 1, teamInfor = event.Value, instanceId = self.mInstanceId, instanceInfor = self.mInstanceInfor}), "CCtransitionCrossFade", 0.15)
    end
end


--获取自己的邀请信息

function SeclectTeamScene:requestInviteInfo()
    LoadingWait:begin(self)
    HttpRequest("TeamcopyInfo","GetInviteInfo", {nil}, handler(self, self.responseInviteInfo))
end

function SeclectTeamScene:responseInviteInfo(event)
    LoadingWait:ends()
    if event and event.Status then
        if event.Value.TeamcopyInfo then
--            self.mInstanceId = event.Value.TeamcopyInfo.TeamcopyModelId
            self.mInstanceInfor = event.Value.TeamcopyInfo
            self.mChallangeCount:setString(string.format(TR("挑战次数:{06ff00}%d/%d"), event.Value.TeamcopyInfo.FightNum, TeamcopyConfig.items[1].fightNumMax))
            self.mHelp:setString(string.format(TR("助攻次数:{06ff00}%d/%d"), event.Value.TeamcopyInfo.HelpNum, TeamcopyConfig.items[1].helpNumMax))
        end

        if event.Value.InviteInfo then
            self.mPlayerInfor = event.Value.InviteInfo
            self:createListView()

        end

    end
end

return  SeclectTeamScene