--[[
	文件名：GodDomainTeamLayer.lua
	描述：神域争霸组队界面
	创建人：yuechunlin
	创建时间：2017.01.09
--]]

local LastChatTime

local GodDomainTeamLayer = class("GodDomainTeamLayer", function(params)
    return ccui.Layout:create()
end)

--[[
    params:
    Table params:
    {
        teamInfo: 队伍信息
    }
--]]
function GodDomainTeamLayer:ctor(params)
    -- 队伍信息 请求网络
    self.mTeamInfo = params and params.teamInfo or {}

    -- 头像列表 用于维护头像刷新
    self.mHeaderList = {}

    -- 当前选中队员编号 1-5
    self.mCurrentChooseIndex = 0

    -- 初始化界面
    self:setUI()

    -- 一些按钮在匹配中需要屏蔽
    self.mIsEnable = true
end

function GodDomainTeamLayer:loadTeamInfo( ... )
    if GodDomainHelper.Cache:get("GodDomainState") == 0 then
       self.mCreate = true
       -- 初始状态 创建队伍
       self:creatTeam()
    elseif GodDomainHelper.Cache:get("GodDomainState") == 2 then
       -- 匹配中状态 一些按钮置灰
       self.mIsEnable = false
    end

    -- 获取队伍信息
    if not self.mCreate then
       self:getTeamInfo()
    end

    -- 注册聊天事件响应
    local event_node_1 = cc.Node:create()
    self:addChild(event_node_1)

    Notification:registerAutoObserver(event_node_1, function (node, message)
       local msg = json.decode(message)
       local item = self:popChat(msg)
       if item then
           self.mChatListView:pushBackCustomItem(item)
       end
       self:autoScroll(self.mChatListView)
    end, {EventsName.eGoddoMainChat})

    -- 注册退出界面事件，隐藏输入框
    self:registerScriptHandler(function ( event )
       if "exit" == event and self.mEditBox then
           self.mEditBox:setVisible(false)
       end
    end)
end

function GodDomainTeamLayer:refreshInfo( event )
    if event == EventsName.eGoddoMainMatch then
        self.mIsEnable = false
        -- 获取队伍信息
        self:refreshTeamInfo()
        self:refreshOpreateEnable()
    elseif event == EventsName.eGoddoMainTeam then
        -- 获取队伍信息
        self:getTeamInfo()
    elseif event == GodDomainHelper.Events.eGodDomainCancelTeam then
        self.mIsEnable = true
        -- 获取队伍信息
        self:refreshTeamInfo()
        self:refreshOpreateEnable()
    end
end

function GodDomainTeamLayer:setUI()
    -- 创建背景
    self.bgSprite = ui.newScale9Sprite("c_27.png")
    self.bgSprite:setContentSize(cc.size(560, 535))
    self.bgSprite:setPosition(cc.p(840,290))
    self:addChild(self.bgSprite)

    self.bgSpriteSize = self.bgSprite:getContentSize()

    -- 聊天内置背景
    local tempSprite = ui.newScale9Sprite("c_26.png")
    tempSprite:setContentSize(cc.size(540, 320))
    tempSprite:setPosition(cc.p(280,250))
    self.bgSprite:addChild(tempSprite)

    tempSprite = ui.newScale9Sprite("syzb_1.png")
    tempSprite:setContentSize(cc.size(510, 160))
    tempSprite:setPosition(cc.p(280,240))
    self.bgSprite:addChild(tempSprite)

    tempSprite = ui.newSprite("syzb_8.png")
    tempSprite:setPosition(cc.p(90,460))
    self.bgSprite:addChild(tempSprite)

    -- 创建editbox
    self.mEditBox = ui.newEditBox({
        image       = "syzb_2.png",
        size        = cc.size(368, 44),
        fontSize    = 22,
        fontColor   = ColorList.ccBlack,
        placeHolder = TR("最多可以输入50个字"),
    })
    self.mEditBox:setPosition(cc.p(217, 128))
    self.bgSprite:addChild(self.mEditBox)

    --事件处理
    self.mEditBox:registerScriptEditBoxHandler(function(event, pSender)
        if event == "changed" then
            --超过规定字符提示玩家
            if string.utf8len(self.mEditBox:getText()) > 50 then
                ui.showFlashView(TR("请输入不超过50个字"))
            end
        end
    end)

    -- 发送按钮
    self.mSendBtn = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("发 送"),
        fontSize    = 26,
        scale       = 0.9,
        clickAction = function()
            if string.utf8len(self.mEditBox:getText()) > 50 then
                ui.showFlashView(TR("请输入不超过50个字"))
                return
            end

            if self.mEditBox:getText() == "" then
                ui.showFlashView(TR("消息不能为空"))
                return
            end

            self:sendMsg(self.mEditBox:getText())
        end
    })
    self.mSendBtn:setTag(1)
    self.mSendBtn:setPosition(cc.p(475,128))
    self.bgSprite:addChild(self.mSendBtn)

    if LastChatTime then
        local cha = NetworkResData:getCurrentTime() - LastChatTime

        if cha < 10 then
            self.mSendBtn:setEnabled(false)
            self.mSendBtn:setTitleText(tostring(10 - (cha)))
            -- 创建计时器
            if not self.mSchdule then
                self.mSchdule = schedule(self, self.upTime, 1.0)
            end
        end
    end

    -- 聊天列表
    self.mChatListView = ccui.ListView:create()
    self.mChatListView:setContentSize(cc.size(500, 150))
    self.mChatListView:setPosition(30, 165)
    self.mChatListView:setItemsMargin(5)
    self.mChatListView:setBounceEnabled(true)
    self.bgSprite:addChild(self.mChatListView, 5)
end

function GodDomainTeamLayer:upTime()
    if LastChatTime then
        local cha = NetworkResData:getCurrentTime() - LastChatTime

        if cha < 10 then
            self.mSendBtn:setEnabled(false)
            self.mSendBtn:setTitleText(tostring(10 - (cha)))
            self.mSendBtn:setTag(0)
        else
            if GodDomainHelper.Cache:get("GodDomainState") == 0 then
                self.mSendBtn:setEnabled(false)
            else
                self.mSendBtn:setEnabled(true)
            end
            
            self.mSendBtn:setTitleText(TR("发 送"))
            self.mSendBtn:setTag(1)

            if self.mSchdule then
                self:stopAction(self.mSchdule)
                self.mSchdule = nil
            end
        end
    end
end

-- 刷新队伍信息
function GodDomainTeamLayer:refreshTeamInfo()
    local teamViewSize = cc.size(540,120)
    local cellSize     = cc.size(120,teamViewSize.height)

    for i = 1, GoddomainConfig.items[1].signUpMaxNum do
        if self.mHeaderList[i] then
            self.mHeaderList[i]:removeFromParent()
            self.mHeaderList[i] = nil
        end

        -- 队员的头像
        local headPoint = cc.p(200 + (i - 1) * 120, 460)

        -- 队员的信息
        local members = self.mTeamInfo and (self.mTeamInfo.TeamMember or self.mTeamInfo.Members)
        local info = members and members[i]
        if info then
            -- 玩家头像
            self.mHeaderList[i] = createCardNode({
                resourceTypeSub = ResourcetypeSub.eHero,
                modelId         = info.HeadImageId,
                cardShowAttrs   = {CardShowAttr.eBorder},
                fashionModelId  = info.FashionModelId,
                PVPInterLv      = info.PVPInterLv,
                isTouch         = true,
                callFunc        = function()
                    -- 刷新选中人物
                    self:reloadChoosePlayer(i)
                end
            })
            self.mHeaderList[i]:setPosition(headPoint)
            self.bgSprite:addChild(self.mHeaderList[i])
        else
            local canInvite = false
            if self.mTeamInfo.LeaderId == NetworkResData:getPlayerInfo().PlayerId and self.mIsEnable then
                canInvite = true
            end

            -- 空头像
            self.mHeaderList[i] = require("Common.CardNode").new({
                isBigCard       = false,
                isTouchEnabled  = true,
                onClickCallback = function ( ... )
                    local layer = require("GodDomain.GodDomainChooseTeamMateLayer").new()
                    cc.Director:getInstance():getRunningScene():addChild(layer,10)
                end
            })
            self.mHeaderList[i]:setEmpty({CardShowAttr.eBorder}, "c_1.png")
            self.mHeaderList[i]:setPosition(headPoint)
            self.bgSprite:addChild(self.mHeaderList[i])
            self.mHeaderList[i]:setEnabled(canInvite)

            if GodDomainHelper.Cache:get("GodDomainState") == 1 and canInvite then
                local tempSize = self.mHeaderList[i]:getContentSize()
    
                local addSprite = ui.createGlitterSprite({
                    filename = "c_58.png",
                    parent   = self.mHeaderList[i],
                    position = cc.p(tempSize.width / 2, tempSize.height / 2),
                })
            end
        end
    end
end

function GodDomainTeamLayer:reloadChoosePlayer(index)
    if self.mCurrentChooseIndex == index then 
        return 
    end

    self.mCurrentChooseIndex = index

    -- 选中玩家信息
    local playerInfo = self.mTeamInfo.TeamMember[index]
    if self.mChooseHeader then
        self.mChooseHeader:removeFromParent()
        self.mChooseHeader = nil
    end

    if not playerInfo then
        if self.mChooseDesLabel then 
            self.mChooseDesLabel:removeFromParent()
            self.mChooseDesLabel = nil
        end

        if self.mFAPLabel then 
            self.mFAPLabel:removeFromParent()
            self.mFAPLabel = nil
        end
        return
    end

    -- 玩家头像
    self.mChooseHeader = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId         = playerInfo.HeadImageId,
        cardShowAttrs   = {CardShowAttr.eBorder},
        fashionModelId  = playerInfo.FashionModelId,
        PVPInterLv      = playerInfo.PVPInterLv,
    })
    self.mChooseHeader:setScale(0.8)
    self.mChooseHeader:setPosition(cc.p(70, 364))
    self.bgSprite:addChild(self.mChooseHeader)

    -- 等级名字战斗力
    if not self.mChooseDesLabel then
        self.mChooseDesLabel = ui.newLabel({
            text        = string.format(TR("#F5F5F5%s  #8EF20D%s"), playerInfo.Lv, playerInfo.Name),
            size        = 22,
            needOutLine = true,
            x           = 120,
            y           = 380,
            font        = _FONT_PANGWA,
        })
        self.mChooseDesLabel:setAnchorPoint(cc.p(0, 0.5))
        self.bgSprite:addChild(self.mChooseDesLabel)
    else
        self.mChooseDesLabel:setString(string.format(TR("#F5F5F5%s  #8EF20D%s"), playerInfo.Lv, playerInfo.Name))
    end

    if not self.mFAPLabel then
        self.mFAPLabel = ui.newLabel({
            text        = string.format(TR("战斗力:#F6D908%s"), NumberToBigUnit(playerInfo.FAP)),
            size        = 22,
            needOutLine = true,
            x           = 120,
            y           = 348,
            font        = _FONT_PANGWA,
        })
        self.mFAPLabel:setAnchorPoint(cc.p(0, 0.5))
        self.bgSprite:addChild(self.mFAPLabel)
    else
        self.mFAPLabel:setString(string.format(TR("战斗力:#F6D908%s"), NumberToBigUnit(playerInfo.FAP)))
    end

    -- 踢出按钮
    if not self.mKickOutTeamBtn then
        self.mKickOutTeamBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("踢 出"),
            fontSize    = 26,
            scale       = 0.8,
            position    = cc.p(470, 364),
            clickAction = function()
            end
        })
        self.mKickOutTeamBtn:setVisible(false)
        self.bgSprite:addChild(self.mKickOutTeamBtn)
    end

    -- 退出组队按钮
    if not self.mExitTeamBtn then
        self.mExitTeamBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("退 出"),
            fontSize    = 26,
            scale       = 0.8,
            position    = cc.p(470, 364),
            clickAction = function()
                self:exitTeam()
            end
        })
        self.mExitTeamBtn:setVisible(false)
        self.bgSprite:addChild(self.mExitTeamBtn)
    end

    -- 解散组队按钮
    if not self.mDismissTeamBtn then
        self.mDismissTeamBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("解 散"),
            fontSize    = 26,
            scale       = 0.8,
            position    = cc.p(470, 364),
            clickAction = function()
                self:dismissTeam()
            end
        })
        self.mDismissTeamBtn:setVisible(false)
        self.bgSprite:addChild(self.mDismissTeamBtn)
    end

    local selfUserId = NetworkResData:getPlayerInfo().PlayerId

    -- 如果自己是队长 且选中不是自己
    if self.mTeamInfo.LeaderId == selfUserId and playerInfo.PlayerId ~= selfUserId then
        -- 显示踢出按钮
        self.mKickOutTeamBtn:setClickAction(function()
            self:kickOutPlayer(playerInfo.PlayerId)
        end)
        self.mKickOutTeamBtn:setVisible(true)
    else
        self.mKickOutTeamBtn:setVisible(false)
    end

    -- 如果选中自己
    if playerInfo.PlayerId == selfUserId then
        if self.mTeamInfo.LeaderId == selfUserId then
            self.mExitTeamBtn:setVisible(false)
            self.mDismissTeamBtn:setVisible(true)
        else
            self.mDismissTeamBtn:setVisible(false)
            self.mExitTeamBtn:setVisible(true)
        end
    else
        self.mDismissTeamBtn:setVisible(false)
        self.mExitTeamBtn:setVisible(false)
    end
end

function GodDomainTeamLayer:refreshOpreateEnable( ... )
    -- 按钮是否可以点击
    if self.mKickOutTeamBtn then self.mKickOutTeamBtn:setEnabled(self.mIsEnable) end
    if self.mExitTeamBtn    then self.mExitTeamBtn:setEnabled(self.mIsEnable)    end
    if self.mDismissTeamBtn then self.mDismissTeamBtn:setEnabled(self.mIsEnable) end
    
    -- 当没有队伍的时候需要屏蔽掉所有按钮
    if GodDomainHelper.Cache:get("GodDomainState") == 0 then
        if self.mKickOutTeamBtn then self.mKickOutTeamBtn:setVisible(false) end
        if self.mExitTeamBtn    then self.mExitTeamBtn:setVisible(false) end
        if self.mDismissTeamBtn then self.mDismissTeamBtn:setVisible(false) end
    end

    -- 当没有组队的时候,显示组队按钮
    if GodDomainHelper.Cache:get("GodDomainState") == 0 then
        if not self.mCreateTeamBtn then
            self.mCreateTeamBtn = ui.newButton({
                normalImage = "c_8.png",
                scale       = 0.9,
                text        = TR("组 队"),
                clickAction = function ( ... )
                    self:creatTeam()
                end
            })
            self.mCreateTeamBtn:setPosition(cc.p(460, 460))
            self.bgSprite:addChild(self.mCreateTeamBtn)
        end
    else
        if self.mCreateTeamBtn then
            self.mCreateTeamBtn:removeFromParent()
            self.mCreateTeamBtn = nil
        end
    end

    -- 只要在队伍中都可以发送消息
    if not IdIsValid(self.mTeamInfo.LeaderId) then
        self.mSendBtn:setEnabled(false)
    else
        -- 发消息冷却时间到
        if self.mSendBtn:getTag() == 1 then
            self.mSendBtn:setEnabled(true)
        end
    end
end

-- 取消队伍或者离开队伍的时候
function GodDomainTeamLayer:cancleTeam( ... )
    self:clearCaChe()

    -- 清除当前已保存的队伍信息
    self.mTeamInfo.TeamMember = {}
    self.mTeamInfo.LeaderId = EMPTY_ENTITY_ID
    self.mTeamInfo.ChatText = {}
    self.mInit = false

    -- 刷新队伍信息
    self:refreshTeamInfo()
    -- 刷新选中人物
    self:reloadChoosePlayer(0)
    -- 清空队伍的聊天消息
    self.mChatListView:removeAllItems()

    -- 按钮是否可以点击
    self.mIsEnable = false

    -- 刷新按钮的状态
    self:refreshOpreateEnable()
end

function GodDomainTeamLayer:popChat(info)
    local cellSize = cc.size(500, 0)

    local widget = ccui.Widget:create()
    widget:setContentSize(cc.size(cellSize.width, 0))

    local nameStr, talkStr  = "", ""
    local isSelf            = false

    -- 玩家的名字
    local senderInfo = info.From
    if not senderInfo and info.PlayerId then
        senderInfo = { Id = info.PlayerId, Name = info.Name or "" }
    end
    if not senderInfo then
        nameStr     = string.format("%s%s%s: ", ColorList.gold, TR("系统消息"), ColorList.white)
    else
        isSelf = senderInfo.Id == NetworkResData:getPlayerInfo().PlayerId
        if isSelf then
            nameStr = string.format(" :%s%s%s", ColorList.green, TR("我"), ColorList.white)
        else
            nameStr = string.format("%s%s%s: ", ColorList.green, senderInfo.Name or "", ColorList.white)
        end
    end

    -- 聊天内容
    talkStr = info.Message or info.Msg or ""

    -- 玩家姓名
    local nameLabel = ui.newLabel({
        text            = nameStr,
        size            = 22,
        font            = _FONT_PANGWA,
        needOutLine     = true,
    })
    widget:addChild(nameLabel)

    -- 聊天内容
    local talkLabel = ui.newLabel({
        text            = talkStr,
        color           = ColorList.ccWhite,
        size            = 22,
        needOutLine     = true,
        font            = _FONT_PANGWA,
        align           = cc.TEXT_ALIGNMENT_LEFT,
        valign          = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
    })
    widget:addChild(talkLabel)

    local maxW = cellSize.width / 1.5
    local rawSize = talkLabel:getContentSize()
    if rawSize.width > maxW then
        talkLabel:setDimensions(maxW, 0)
    else
        talkLabel:setDimensions(rawSize.width, 0)
    end
    local actuallySize = talkLabel:getContentSize()
    actuallySize.height = math.max(actuallySize.height, nameLabel:getContentSize().height, 26)
    widget:setContentSize(cc.size(cellSize.width, actuallySize.height))

    if isSelf == true then
        nameLabel:setAnchorPoint(cc.p(1, 1))
        nameLabel:setPosition(cc.p(cellSize.width, actuallySize.height))

        talkLabel:setAnchorPoint(cc.p(1, 1))
        talkLabel:setPosition(cc.p(cellSize.width - nameLabel:getContentSize().width, actuallySize.height))
    else
        nameLabel:setAnchorPoint(cc.p(0, 1))
        nameLabel:setPosition(cc.p(0, actuallySize.height))

        talkLabel:setAnchorPoint(cc.p(0, 1))
        talkLabel:setPosition(cc.p(nameLabel:getContentSize().width, actuallySize.height))
    end

    return widget
end

-- 辅助函数 滚动聊天列表
function GodDomainTeamLayer:autoScroll(view)
    --超过最大显示条数需要删除
    if #view:getItems() > ChatMng.MaxInfoCount then
        view:removeItem(0)
    end
    view:scrollToBottom(0,false)
end

function GodDomainTeamLayer:clearCaChe()
    GodDomainHelper.Cache:set("GodDomainState", 0)
    GodDomainHelper.Cache:set("GodDomainLeaderId", EMPTY_ENTITY_ID)
end

-----------------网络相关------------------------
-- 创建队伍
function GodDomainTeamLayer:creatTeam()
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "CreateTeam", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mTeamInfo = retVal.Value.TeamInfo

            -- 修改缓存
            GodDomainHelper.Cache:set("GodDomainLeaderId", self.mTeamInfo.LeaderId)
            GodDomainHelper.Cache:set("GodDomainState", 1)

            self.mIsEnable = true

            -- 刷新队伍信息
            self:refreshTeamInfo()

            -- 设置选中人物 默认选中第一个
            self:reloadChoosePlayer(1)

            -- 设置按钮的状态
            self:refreshOpreateEnable()
        end
    end)
end

-- 获取队伍信息
function GodDomainTeamLayer:getTeamInfo() 
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "GetMyTeamInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mTeamInfo = retVal.Value.TeamInfo
            -- 修改缓存
            GodDomainHelper.Cache:set("GodDomainLeaderId", self.mTeamInfo.LeaderId)

            -- 刷新队伍信息
            self:refreshTeamInfo()
            -- 设置选中人物 默认选中第一个
            self:reloadChoosePlayer(1)
            -- 按钮的状态
            self:refreshOpreateEnable()

            -- 聊天记录
            if not self.mInit then
                for k, v in ipairs(retVal.Value.TeamInfo.ChatText) do
                    local msg = json.decode(v)
                    local item = self:popChat(msg)

                    if item then
                        self.mChatListView:pushBackCustomItem(item)
                    end
                    self:autoScroll(self.mChatListView)
                end
                self.mInit = true
            end
        else
            self:cancleTeam()
        end
    end)
end

-- 踢出对应玩家
function GodDomainTeamLayer:kickOutPlayer(playerId)
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "KickOutTeam", {playerId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            ui.showFlashView({text = TR("踢出成功")})
        end
    end)
end

-- 退出组队
function GodDomainTeamLayer:exitTeam()
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "ExitTeam", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            ui.showFlashView({text = TR("退出组队")})
            self:cancleTeam()
        end
    end)
end

-- 解散组队
function GodDomainTeamLayer:dismissTeam()
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "DismissTeam", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            ui.showFlashView({text = TR("解散组队")})
            self:cancleTeam()
        end
    end)
end

-- 发送信息
function GodDomainTeamLayer:sendMsg(msg)
    self.mSendBtn:setEnabled(false)

    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "Chat", {msg}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mEditBox:setText("")
            --记录该次发送消息的时间
            LastChatTime = NetworkResData:getCurrentTime()

            -- 创建计时器
            if not self.mSchdule then
                self.mSchdule = schedule(self, self.upTime, 1.0)
            end
        end
    end)
end

return GodDomainTeamLayer