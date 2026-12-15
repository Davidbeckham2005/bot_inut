--
-- Created by IntelliJ IDEA.
-- User: htwave
-- Date: 16/9/22
-- Time: 上午10:25
-- To change this template use File | Settings | File Templates.
--

--聊天消息冷却时间
local ChatCD = 10
--保存玩家上次发送消息的时间
local LastChatTime = {0,0,0 }
--每条消息最长字数
local MaxChatLen = 20

--当前频道
local curChannel = ChatMng.CHANNEL_TYPE_WORLD


local ChatLayer = class("ChatLayer", function(param)
    return display.newLayer()
end)
function ChatLayer:ctor(param)
    self.mCloseCallback = param and param.closeCallback

    -- 更新玩家信息，玩家数据可能变化
    ChatMng:updatePlayerInfo()

    -- 黑名单列表
    self.mEnemyList = {}

    -- 是否是工会聊天界面
    self.mIsGuildLayer = param and param.guild

    self:requestBlacklist(function ( ... )
        if param and param.mini then
            self:createMiniChatUI()
        elseif param and param.guild then -- 公会界面聊天 传入界面大小pageViewSize
            self:createGuildChatListView(param.pageViewSize or cc.size(130, 100))
        end
    end)
end

function ChatLayer:onExit()

end

function ChatLayer.getMaxChatLen()
    return MaxChatLen
end

function ChatLayer.getChatCD()
    return ChatCD
end

--创建发送功能
function ChatLayer:createSendView()

    local bgSize = self.mBigLayer.mBgSprite:getContentSize()

    --创建输入编辑框
    self.curEditBox = ui.newEditBox({
        image = "lt_8.png",
        size = cc.size(520,60),
        x = bgSize.width * 0.26,
        y = bgSize.height * 0.09,
    })
    self.mBigLayer.mBgSprite:addChild(self.curEditBox)
    self.curEditBox:setPlaceholderFont(_FONT_HELVETICA, 34)
    self.curEditBox:setPlaceHolder(TR("请输入内容,最多20字"))
    self.curEditBox:registerScriptEditBoxHandler(function( event,pSender )
    end)

    self:richTextEditBox(self.curEditBox, 520, 60)
    --不显示背景
    self.curEditBox.imageNormal:setVisible(false)
    self.curEditBox.imageNormal:setCapInsets(cc.rect(20,20,271,176))

    --创建发送按钮
    local sendBt = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(bgSize.width * 0.92, bgSize.height * 0.09),
        text = TR("发送"),
        fontSize = 30,
        needOutLine = true,
        clickAction = function()
            if NetworkResData:getPlayerInfo().IfDisableSendMsg then
                ui.showFlashView({parent = nil, text = TR("你被禁止发送信息"),})
                return
            end

            --模块是否开放
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChat)
            if not isOpen then
                local moduleSubItem = ModuleSubModel.items[ModuleSub.eChat]
                ui.showFlashView({parent = nil, text = TR("聊天") .. moduleSubItem.openLv .. TR("级开启,请努力升级吧!"),})
                return
            end

            if not ChatMng:isConnected() then
                ui.showFlashView({text = TR("网络未连接")})
                return
            end
            --聊天CD
            if NetworkResData:getCurrentTime() - LastChatTime[curChannel] <= ChatCD then
                local timeLeft = ChatCD - (NetworkResData:getCurrentTime() - LastChatTime[curChannel])
                timeLeft = math.ceil(timeLeft)
                ui.showFlashView({text = TR("发送消息过于频繁,请") .. timeLeft .. TR("秒后重试")})
                return
            end

            local sendFunc = function(playerId)
                local  temp,len = self:faceStrUnpack(self.curEditBox:getText())
                if len > 0 and len <= MaxChatLen then
                    LastChatTime[curChannel] = NetworkResData:getCurrentTime()
                    local sendStr = string.gsub(tostring(self.curEditBox:getText() or ""), "[{}]", "")

                    ChatMng:sendMessage(curChannel, sendStr, playerId)
                    --清空editbox
                    self.curEditBox:setRichText("")
                elseif len == 0 then
                    ui.showFlashView({text = TR("消息不能为空")})
                elseif len > MaxChatLen then
                    ui.showFlashView({text = TR("消息超过规定长度")})
                end
            end

            if curChannel == ChatMng.CHANNEL_TYPE_UNION then
                --检测公会ID是否有效
                if not IdIsValid(NetworkResData:getPlayerInfo().GuildId) then
                    ui.showFlashView({text = TR("请创建或加入一个公会")})
                    return
                end
                sendFunc()
            elseif curChannel == ChatMng.CHANNEL_TYPE_PRIVATE then
                if not self.targetPlayerData and self.mNameEditBox:getText():len() == 0 then
                    ui.showFlashView({text = TR("请输入玩家姓名")})
                    return
                elseif not self.targetPlayerData then
                    --根据name查询玩家的playerid
                    local name = self.mNameEditBox:getText()
                    LoadingWait:begin(self)
                    HttpRequest("Player","GetPlayerInfo",{name},function( response )
                        LoadingWait:ends()
                        if response and response.Status == 0 then
                            self.targetPlayerData = {}
                            self.targetPlayerData.From = {}
                            self.targetPlayerData.From.Id = response.Value.PlayerId
                            self.targetPlayerData.From.Name = response.Value.PlayerName
                            local extraMsg = {
                                ap = response.Value.FAP,
                                lv = response.Value.LV,
                                image = response.Value.HeadImageId,
                                vip = response.Value.Vip,
                                quality = response.Value.Quality,
                                PVPInterLv = response.Value.PVPInterLv
                            }
                            self.targetPlayerData.From.ExtraMsg = json.encode(extraMsg)

                            sendFunc(self.targetPlayerData.From.Id)
                        else

                        end
                    end)
                else
                    sendFunc(self.targetPlayerData.From.Id)
                end
            else
                sendFunc()
            end

        end
    })
    self.mBigLayer.mBgSprite:addChild(sendBt, 1)

    --模块是否开放 模块未开放按钮显示为灰色
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChat)
    if not isOpen then
        --设置按钮
        sendBt:setEnabled(false)
        sendBt:loadTextureNormal("c_84.png")
        --修改编辑框提示信息
        local moduleSubItem = ModuleSubModel.items[ModuleSub.eChat]
        self.curEditBox:setPlaceHolder(TR("聊天") .. moduleSubItem.openLv .. TR("级开启,请努力升级吧!"))
    end

    --创建表情加文字按钮
    local quickfaceBt = ui.newButton({
        normalImage = "c_257.png",
        position = cc.p(bgSize.width * 0.775, bgSize.height * 0.083),
        clickAction = function()
            self:showQuickFaceConatiner()
        end
    })
    quickfaceBt:setScale(0.9)
    self.mBigLayer.mBgSprite:addChild(quickfaceBt, 1)

    --创建表情按钮
    local faceBt = ui.newButton({
        normalImage = "lt_6.png",
        position = cc.p(bgSize.width * 0.825, bgSize.height * 0.08),
        clickAction = function()
            self:showFaceContainer()
        end
    })
    self.mBigLayer.mBgSprite:addChild(faceBt, 1)

    --创建发红包按钮
    self.mRedBagBt = ui.newButton({
        normalImage = "lt_12.png",
        position = cc.p(bgSize.width * 0.72, bgSize.height * 0.09),
        clickAction = function()
            self:createRedBagUI()
        end
    })
    self.mBigLayer.mBgSprite:addChild(self.mRedBagBt, 1)
end

function ChatLayer:createPrivateChatUI()
    self.mPrivateLayer = ui.newSprite("lt_3.png")
    self.mPrivateLayer:setPosition(cc.p(self.mBigLayer.mBgSprite:getContentSize().width / 2, self.mBigLayer.mBgSprite:getContentSize().height / 2))
    self.mBigLayer.mBgSprite:addChild(self.mPrivateLayer)

    --创建名字输入编辑框
    self.mNameEditBox = ui.newEditBox({
        image = "lt_8.png",
        size = cc.size(220, 60),
        fontColor = ColorList.ccWhite,
        x = 130,
        y = 40,
    })
    self.mPrivateLayer:addChild(self.mNameEditBox)
    self.mNameEditBox:setPlaceholderFont(_FONT_HELVETICA, 34)
    self.mNameEditBox:setPlaceHolder(TR("玩家姓名"))
    self.mNameEditBox:registerScriptEditBoxHandler(function( event,pSender )
        -- body
        if event == "changed" then
            self.targetPlayerData = nil
        end

    end)
    --设置下背景图
    self.mNameEditBox.imageNormal:setVisible(false)
    self.mNameEditBox.imageNormal:setCapInsets(cc.rect(20,20,271,176))
end

local chatTabY = 483

local function miniChatPosition()
    return cc.p(
        (Adapter.SafeLeft or 0) + 10 * Adapter.MinScale,
        (Adapter.SafeBottom or 0) + 20 * Adapter.MinScale
    )
end

local function chatDrawerLayout(size)
    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeBottom = Adapter.SafeBottom or 0
    local safeTop = Adapter.SafeTop or display.height
    local safeCx = Adapter.SafeCx or display.cx
    local safeCy = Adapter.SafeCy or display.cy
    local sx = (safeRight - safeLeft) / math.max(1, size.width)
    local tabTop = chatTabY + math.max(ui.getImageSize("c_9.png").height, ui.getImageSize("c_10.png").height)
    local sy = math.min(display.height / math.max(1, size.height), (safeTop - safeBottom) / math.max(1, tabTop))
    local halfHeight = size.height * sy * 0.5
    local bottom = math.max(safeBottom, math.min(safeCy * 0.9 - halfHeight, safeTop - tabTop * sy))
    return cc.p(safeCx - size.width * sx * 0.5, bottom), sx, sy
end

function ChatLayer:createBigChatUI()
    self.mBigLayer = require("Common.ModalColorLayer").new({
        bgImage = "lt_4.png",
        closeBtnImage = "",
    })
    local bgSize = self.mBigLayer.mBgSprite:getContentSize()
    self:addChild(self.mBigLayer)

    --修改一下关闭按钮的位置
    local closeBtn = ui.newButton({
        normalImage = "lt_9.png",
        clickAction = function()
            if self.mCloseCallback then
                self.mCloseCallback()
            end
            self:transformAni()
        end}
    )

    closeBtn:setPosition(bgSize.width - closeBtn:getContentSize().width * 0.5, bgSize.height * 0.98)
    closeBtn:setLocalZOrder(10)
    self.mBigLayer.mBgSprite:addChild(closeBtn)

    --修改背景的位置 (Safe Area fitted so input clears Home Indicator & tabs clear top)
    local bg = self.mBigLayer.mBgSprite
    local origin, sx, sy = chatDrawerLayout(bgSize)
    bg:setScaleX(sx)
    bg:setScaleY(sy)
    bg:setPosition(origin.x + bgSize.width * sx * 0.5, origin.y + bgSize.height * sy * 0.5)

    --创建大界面的listview
    self.mBigMessageview = ccui.ListView:create()
    self.mBigMessageview:setContentSize(cc.size(bgSize.width * 0.96, bgSize.height * 0.778))
    self.mBigMessageview:setPosition(bgSize.width * 0.02, bgSize.height * 0.19)
    self.mBigMessageview:setItemsMargin(5)
    self.mBigMessageview:setBounceEnabled(true)
    self.mBigMessageview:setLocalZOrder(1)
    self.mBigLayer.mBgSprite:addChild(self.mBigMessageview)

    --创建TableLayer
    local function cellOfPage(parent, idx)
        if idx == 1 then
            curChannel = ChatMng.CHANNEL_TYPE_WORLD
            self:createMessage(ChatMng.CHANNEL_TYPE_WORLD)
        elseif idx == 2 then
            curChannel = ChatMng.CHANNEL_TYPE_PRIVATE
            if not self.mPrivateLayer then
                self:createPrivateChatUI()
            end
            self:createMessage(ChatMng.CHANNEL_TYPE_PRIVATE)
        elseif idx == 3 then
            curChannel = ChatMng.CHANNEL_TYPE_UNION
            self:createMessage(ChatMng.CHANNEL_TYPE_UNION)
        end

        if self.mPrivateLayer then
            self.mPrivateLayer:setVisible((curChannel == ChatMng.CHANNEL_TYPE_PRIVATE))
            self.mRedBagBt:setVisible((curChannel ~= ChatMng.CHANNEL_TYPE_PRIVATE))
            --self.mNameEditBox:setVisible((curChannel == ChatMng.CHANNEL_TYPE_PRIVATE))
            if curChannel == ChatMng.CHANNEL_TYPE_PRIVATE then
                self.curEditBox:setPosition(cc.p(500, 40))
            else
                self.curEditBox:setPosition(cc.p(bgSize.width * 0.26, 40))
            end
        end
    end

    self.mTableLayer = require("Common.TabView").new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  = cc.size(0, 0),
        default = 1,
        isVert = false,
        tabList = {
            { x = 30, y = 0, text = TR("世界")},
            { x = 180, y = 0, text = TR("私聊")},
            { x = 330, y = 0, text = TR("公会")},
        },
        cellHandler = cellOfPage,
        changedHandler = function( )
        end,
        checkChangePageHandler = function ( index )
            if index == 3 and not IdIsValid(NetworkResData:getPlayerInfo().GuildId) then
                ui.showFlashView({parent = nil,text = TR("27级可加入公会,加入公会之后就能和公会的朋友一起聊天啦~")})
                return false
            end
            return true
        end
    })
    self.mTableLayer:setPosition(cc.p(0, chatTabY))
    self.mBigLayer.mBgSprite:addChild(self.mTableLayer)

    --创建发送功能
    self:createSendView()

    --注册新消息
    local function receiveWholeLayerMsg()
        local function addRecDataToView(retData, ctype)
            if curChannel == ChatMng.CHANNEL_TYPE_WORLD then
                local dateLayout = self:createItem(retData)
                if dateLayout then
                    self.mBigMessageview:pushBackCustomItem(dateLayout)
                    self:autoScroll(self.mBigMessageview)
                end
            else
                if curChannel == ctype then
                    local dateLayout = self:createItem(retData)
                    if dateLayout then
                        self.mBigMessageview:pushBackCustomItem(dateLayout)
                        self:autoScroll(self.mBigMessageview)
                    end
                end
            end
        end

        local retData = ChatMng:getLastRecData()
        if retData and not self:isEnemy(retData) then
            local ctype = retData.ChannelType
            if retData.ChannelType == ChatMng.CHANNEL_TYPE_SYSTEM then
                ctype = ChatMng.CHANNEL_TYPE_WORLD
                local okDec, messageInfo = pcall(cjson.decode, retData.Message or "")
                messageInfo = (okDec and type(messageInfo) == "table") and messageInfo or {}
                if messageInfo.Type == ChatMng.System_Tag.SYS or messageInfo.Type == ChatMng.System_Tag.WSB or messageInfo.Type == ChatMng.System_Tag.WRB then
                    ctype = ChatMng.CHANNEL_TYPE_WORLD
                elseif messageInfo.Type == ChatMng.System_Tag.URB or messageInfo.Type == ChatMng.System_Tag.USB then
                    ctype = ChatMng.CHANNEL_TYPE_UNION
                end
            end
            addRecDataToView(retData, ctype)
        end
    end

    Notification:registerAutoObserver(self.mBigLayer.mBgSprite, receiveWholeLayerMsg, {EventsName.eChatNewMsg})
end

function ChatLayer:createMiniChatUI()
    self.mMiniLayer = cc.Sprite:create("lt_8.png")
    self.mMiniLayer:setAnchorPoint(cc.p(0,0))
    self.mMiniLayer:setPosition(miniChatPosition())
    self.mMiniLayer:setScale(Adapter.MinScale)

    self:addChild(self.mMiniLayer)

    --右上角的箭头
   local size = self.mMiniLayer:getContentSize()
    local arrow = ui.newButton{
        normalImage = "lt_5.png",
        clickAction = function()
            self:transformAni(true)
        end
    }
    arrow:setPosition(size.width - 10, size.height - 10)
    arrow:setLocalZOrder(10)
    self.mMiniLayer:addChild(arrow)

    --消息list
    self.mMiniListView = ccui.ListView:create()
    self.mMiniListView:setContentSize(cc.size(size.width * 0.98, size.height - 5))
    self.mMiniListView:setPosition(4, 3)
    self.mMiniListView:setItemsMargin(5)
    self.mMiniListView:setBounceEnabled(true)
    self.mMiniLayer:addChild(self.mMiniListView)

    self.mMiniListView:addTouchEventListener(function(sender, event)
        if event == ccui.TouchEventType.ended then
            self:transformAni(true)
        end
    end)

    --插入消息 (chỉ hiện kênh Thế Giới & Hệ Thống ở mini-chat ngoài sảnh, tránh lộ tin Mật/Bang)
    local function isMiniVisibleChannel(msg)
        if not msg then return false end
        local ch = msg.ChannelType
        return ch == ChatMng.CHANNEL_TYPE_WORLD or ch == ChatMng.CHANNEL_TYPE_SYSTEM
    end
    local tempMessage = ChatMng:getTypeChatData(ChatMng.CHANNEL_TYPE_WORLD) or ChatMng:getTypeChatData()
    self.mMiniListView:removeAllItems()

    --世界信息
    for i = 1, #tempMessage do
        if tempMessage[i] and isMiniVisibleChannel(tempMessage[i]) and not self:isEnemy(tempMessage[i]) then
            local item = self:createItem(tempMessage[i], true)
            if item then
                self.mMiniListView:pushBackCustomItem(item)
            end
        end
    end
    self:autoScroll(self.mMiniListView)

    --注册新消息
    local function receiveWholeLayerMsg()
        local function addRecDataToView(retData, ctype)
            local dateLayout = self:createItem(retData, true)
            if dateLayout then
                self.mMiniListView:pushBackCustomItem(dateLayout)
                self:autoScroll(self.mMiniListView)
            end
        end

        local retData = ChatMng:getLastRecData()
        if retData and isMiniVisibleChannel(retData) and not self:isEnemy(retData) then
            addRecDataToView(retData)
        end
    end

    Notification:registerAutoObserver(self.mMiniLayer,receiveWholeLayerMsg, {EventsName.eChatNewMsg})
end

-- 创建工会界面需要的聊天框
function ChatLayer:createGuildChatListView(pageViewSize)
    self:setContentSize(pageViewSize)
    --创建聊天界面的listview
    local guildChatListview = ccui.ListView:create()
    guildChatListview:setContentSize(pageViewSize)
    guildChatListview:setPosition(Adapter.AutoPos(568 - pageViewSize.width * 0.5,5))
    guildChatListview:setItemsMargin(5)
    guildChatListview:setBounceEnabled(true)
    guildChatListview:setScale(Adapter.MinScale)
    self:addChild(guildChatListview)

    local tempMessage = ChatMng:getTypeChatData(ChatMng.CHANNEL_TYPE_UNION)

    --世界信息
    for i = 1, #tempMessage do
        if tempMessage[i] and not self:isEnemy(tempMessage[i]) then
            local item = self:createItem(tempMessage[i])
            if item then
                guildChatListview:pushBackCustomItem(item)
            end
        end
    end
    self:autoScroll(guildChatListview)

    --注册新消息
    local function receiveWholeLayerMsg()
        local function addRecDataToView(retData, ctype)
            local dateLayout = self:createItem(retData)
            if dateLayout then
                guildChatListview:pushBackCustomItem(dateLayout)
                self:autoScroll(guildChatListview)
            end
        end

        local retData = ChatMng:getLastRecData()
        if retData and not self:isEnemy(retData) then
            local ctype = retData.ChannelType
            if ctype == ChatMng.CHANNEL_TYPE_UNION then
                addRecDataToView(retData, ctype)
            end
        end
    end

    Notification:registerAutoObserver(guildChatListview, receiveWholeLayerMsg, {EventsName.eChatNewMsg})
end

--[[
--大界面和小界面的切换
-- ]]
function ChatLayer:transformAni(isShow, endFunc)
    local runningScene = cc.Director:getInstance():getRunningScene()
    if not runningScene or tolua.isnull(runningScene) then
        if isShow then
            if self.mBigLayer then self.mBigLayer:setVisible(true) else self:createBigChatUI() end
        else
            if self.mMiniLayer then self.mMiniLayer:setVisible(true) else self:createMiniChatUI() end
        end
        return
    end
    --用layer截获点击事件
    local layer = cc.LayerColor:create(cc.c4b(0,0,0,0))
    layer:setContentSize(display.size)
    layer:setTouchEnabled(true)
    runningScene:addChild(layer)
    layer:registerScriptTouchHandler(function( event )
        return true
    end)

    local size = ui.getImageSize("lt_4.png")
    local sizeMini = ui.getImageSize("lt_8.png")
    --动画位移
    local positionMini = miniChatPosition()
    local position, drawerScaleX, drawerScaleY = chatDrawerLayout(size)
    local miniScaleX = sizeMini.width * Adapter.MinScale / math.max(1, size.width)
    local miniScaleY = sizeMini.height * Adapter.MinScale / math.max(1, size.height)

    local aniTarget = cc.Sprite:create("lt_4.png")
    aniTarget:setAnchorPoint(cc.p(0,0))
    runningScene:addChild(aniTarget)

    if isShow then
        if self.mMiniLayer then
            self.mMiniLayer:setVisible(false)
        end

        aniTarget:setPosition(positionMini)
        aniTarget:setScaleX(miniScaleX)
        aniTarget:setScaleY(miniScaleY)

        local a1 = cc.MoveTo:create(0.2, position)
        local a2 = cc.ScaleTo:create(0.2, drawerScaleX, drawerScaleY)
        local a3 = cc.CallFunc:create(function( ... )
            if self.mBigLayer then
                self.mBigLayer:setVisible(true)
            else
                self:createBigChatUI()
            end
                aniTarget:removeFromParent()
                layer:removeFromParent()
            end)
        aniTarget:runAction(cc.Sequence:create(a1,a3))
        aniTarget:runAction(a2)
    else
        if self.mBigLayer then
            self.mBigLayer:setVisible(false)
        end
        aniTarget:setPosition(position)
        aniTarget:setScaleX(drawerScaleX)
        aniTarget:setScaleY(drawerScaleY)
        local a1 = cc.MoveTo:create(0.2,positionMini)
        local a2 = cc.ScaleTo:create(0.2, miniScaleX, miniScaleY)
        local a3 = cc.CallFunc:create(function()
            if self.mMiniLayer then
                self.mMiniLayer:setVisible(true)
            else
                self:createMiniChatUI()
            end
            aniTarget:removeFromParent()
            layer:removeFromParent()
        end)
        aniTarget:runAction(cc.Sequence:create(a1,a3))
        aniTarget:runAction(a2)
    end
end

--[[
--根据服务哦数据创建一条消息item
-- ]]
function ChatLayer:createItem(data, miniLayer)
    -- 处理没有数据的情况
    if next(data) == nil then
        return nil
    end

    local bgSize
    if miniLayer then
        bgSize = self.mMiniLayer:getContentSize()
    elseif self.mBigLayer then
        bgSize = self.mBigLayer.mBgSprite:getContentSize()
    else
        bgSize = cc.size(550, 100)
    end

    local widget = ccui.Widget:create()
    --消息头
    local messageName      -- 消息头,比如名字
    local nameLable        -- 消息头label
    local messageContent   --消息本身内容
    local imageScale = not miniLayer and 0.5 or 0.3
    local needHBListener  -- 是否需要红包点击事件

    if data.ChannelType == ChatMng.CHANNEL_TYPE_SYSTEM then
        local okDec, messageInfo = pcall(cjson.decode, data.Message or "")
        messageInfo = (okDec and type(messageInfo) == "table") and messageInfo or { Message = tostring(data.Message or "") }
        imageScale = not miniLayer and 1 or 0.3
        messageContent = messageInfo.Message or ""

        if messageInfo.Type == ChatMng.System_Tag.SYS then
            messageName = TR("{ff6600}系统通知") .. ":"
        elseif messageInfo.Type == ChatMng.System_Tag.WSB or messageInfo.Type == ChatMng.System_Tag.USB then
            needHBListener = true
            if messageInfo.Type == ChatMng.System_Tag.WSB then
                messageName = GetColorByQuality(messageInfo.Quality, 2)..TR("(世界)")..messageInfo.Name
            else
                messageName = TR("{06ff00}(公会)")..GetColorByQuality(messageInfo.Quality, 2)..messageInfo.Name
            end
            -- 玩家是不是最强王者
            if messageInfo.PVPInterLv and messageInfo.PVPInterLv == 100  then
                messageName = "{lt_14.png}".." {lt_13.png}"..messageName .."{lt_15.png}" .. " "
            end

            --玩家是否是vip
            if messageInfo.Vip > 0 and messageInfo.Vip < SUPER_VIP_LEVEL then
                messageName = messageName .. "{fbfe00}VIP" .. messageInfo.Vip
            elseif messageInfo.Vip > 0 and messageInfo.Vip >= SUPER_VIP_LEVEL then
                messageName = messageName .. "{lt_10.png}" .. "{fbfe00}" .. (messageInfo.Vip - SUPER_VIP_LEVEL + 1)
            end
        end
    else
        local channelColor
        local nameTile
        if data.ChannelType == ChatMng.CHANNEL_TYPE_UNION then
            channelColor = "{06ff00}"
            nameTile = TR("(公会)")
        elseif data.ChannelType == ChatMng.CHANNEL_TYPE_PRIVATE then
            channelColor = "{ff8ff6}"
            nameTile = TR("(私聊)")
        elseif data.ChannelType == ChatMng.CHANNEL_TYPE_WORLD then
            nameTile = TR("(世界)")
        end

        --从data中找到玩家资质显示为颜色
        local okInfo, info = pcall(cjson.decode, (data.From and data.From.ExtraMsg) or "")
        info = (okInfo and type(info) == "table") and info or {}
        local safeFromName = string.gsub(tostring((data.From and data.From.Name) or ""), "[{}]", "")
        messageName = (nameTile or "") .. safeFromName
        if data.ChannelType == ChatMng.CHANNEL_TYPE_PRIVATE and info.name == (NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) then
            messageName = "-> "..messageName
        end
        messageName = (channelColor or GetColorByQuality(info.quality or 1, 2)) .. messageName

        local nameLable
        -- 玩家是不是最强王者
        if info and info.PVPInterLv and (info.PVPInterLv == 8 or info.PVPInterLv == 100) then
            messageName = "{lt_14.png}".." {lt_13.png}"..messageName .."{lt_15.png}" .. " "
        end
        --玩家是否是vip
        local infoVip = tonumber(info.vip) or 0
        if infoVip > 0 and infoVip < SUPER_VIP_LEVEL then
            messageName = messageName .. "{fbfe00}VIP" .. infoVip
        elseif infoVip > 0 and infoVip >= SUPER_VIP_LEVEL then
            messageName = messageName .. "{lt_10.png}" .. "{fbfe00}" .. (infoVip - SUPER_VIP_LEVEL + 1)
        end

        messageContent = string.gsub(tostring(data.Message or ""), "[{}]", "")
    end

    --创建名字
    if messageName then
        nameLable = ui.newLabel({
            size = 25,
            text = messageName .. ":",
            needOutLine = true,
        })
        nameLable:setAnchorPoint(cc.p(0, 0.5))
        widget:addChild(nameLable)
    end

    --消息本身内容
    local talkLabel = ui.newLabel({
        size = 25,
        text = self:faceStrUnpack(messageContent),
        needOutLine = true,
        color = ColorList.ccWhite,
    })
    widget:addChild(talkLabel)

    talkLabel:setAnchorPoint(cc.p(0, 0.5))
    if talkLabel.setLineBreakWithoutSpace then
        talkLabel:setMaxLineWidth(bgSize.width * 0.96 - (nameLable and nameLable:getContentSize().width or 0))
        talkLabel:setLineBreakWithoutSpace(true)
    else
        talkLabel:setMaxLineWidth(bgSize.width * 0.96 - (nameLable and nameLable:getContentSize().width or 0))
        talkLabel.richNode:setImageElementScale(imageScale or 0.5)
    end

    if nameLable and nameLable:getContentSize().width > bgSize.width * 0.7 then
        talkLabel:setMaxLineWidth(nameLable:getContentSize().width * 0.96 )
        talkLabel.richNode:setImageElementScale(imageScale or 0.5)
        talkLabel:setPositionX(0)
        talkLabel:setPositionY(talkLabel:getContentSize().height / 2)
        nameLable:setPositionY(talkLabel:getContentSize().height + nameLable:getContentSize().height / 2)
        widget:setContentSize(cc.size(bgSize.width * 0.8,talkLabel:getContentSize().height + nameLable:getContentSize().height))
    else
        talkLabel:setPositionX(nameLable and nameLable:getContentSize().width or 0)
        talkLabel:setPositionY(talkLabel:getContentSize().height / 2)
        if nameLable then
            nameLable:setPositionY(talkLabel:getContentSize().height / 2)
        end
        widget:setContentSize(cc.size(bgSize.width * 0.8, talkLabel:getContentSize().height))
    end

    if not tolua.isnull(nameLable) then
        --名字需要处理成按钮,在名字上面添加widget处理点击事件
        local clickWidget = ccui.Widget:create()
        clickWidget:setAnchorPoint(cc.p(0,0.5))
        clickWidget:setContentSize(nameLable:getContentSize())
        widget:addChild(clickWidget)

        clickWidget:setPosition(nameLable:getPosition())
        clickWidget:setTouchEnabled(true)
        clickWidget:addTouchEventListener(function( sender,event )
            -- body
            if event == ccui.TouchEventType.ended
                    or event == ccui.TouchEventType.canceled
            then
                --显示该玩家的信息
                local beganPos = sender:getTouchBeganPosition()
                local endedPos = sender:getTouchEndPosition()
                if math.abs(endedPos.y - beganPos.y) + math.abs(endedPos.x - beganPos.x) < Adapter.MinScale * 20 then
                    --不是玩家自己
                    if data.From and data.From.Id ~= NetworkResData:getPlayerInfo().PlayerId then
                        self:createPlayerInfo(data)
                    end
                end
            end
        end)
    end

    --红包消息,添加点击事件
    if needHBListener then
        --当前红包是否已领取
        local draw = data.draw
        local drawOver = data.drawOver
        if draw then
            --显示个已领取的标签
            local node = talkLabel.richNode:getImageElementRender(0)
            local image = cc.Sprite:create("c_231.png")
            image:setPositionY(node:getContentSize().height * 0.5 / imageScale)
            image:setPositionX(node:getContentSize().width * 0.35 / imageScale)
            node:addChild(image)
        end
        if drawOver then
            --显示个被抢完的标签
            local node = talkLabel.richNode:getImageElementRender(0)
            local image = cc.Sprite:create("c_234.png")
            image:setPositionY(node:getContentSize().height * 0.5 / imageScale)
            image:setPositionX(node:getContentSize().width * 0.35 / imageScale)
            node:addChild(image)
        end

        --抢红包的widget
        local redBagWidget
        redBagWidget = ccui.Widget:create()
        redBagWidget:setAnchorPoint(cc.p(0,0.5))
        redBagWidget:setContentSize(talkLabel:getContentSize())
        widget:addChild(redBagWidget)

        local okRb, messageInfo = pcall(cjson.decode, data.Message or "")
        local messageInfo = (okRb and type(messageInfo) == "table") and messageInfo or {}

        redBagWidget:setPosition(talkLabel:getPosition())
        redBagWidget:setTouchEnabled(true)
        redBagWidget:addTouchEventListener(function( sender,event )
                -- body
                if event == ccui.TouchEventType.ended or event == ccui.TouchEventType.canceled then
                    --如果已领取
                    if draw then
                        ui.showFlashView({parent = nil, text = TR("已领取过该红包,快去抢其他的红包吧")})
                        return
                    end
                    --如果红包被抢完
                    if drawOver then
                        ui.showFlashView({parent = nil, text = TR("该红包已被抢空,快去抢其他的红包吧")})
                        return
                    end
                    --不是玩家自己
                    if messageInfo.Name ~= NetworkResData:getPlayerInfo().Name then
                        --领取红包
                        LoadingWait:begin()
                        HttpRequest("RedBag", "ReceiveRedBag", {messageInfo.RedBagId},function(response)
                            LoadingWait:ends()
                            if response.Value and response.Status == 0 then
                                --成功抢到红包
                                local mMessageBoxLayer
                                mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                    bgImage = "c_43.png",
                                    title = TR("红包"),
                                    middleBtnTitle = TR("确定"),
                                    middleBtnCallback = function(target)
                                        mMessageBoxLayer:removeFromParent()
                                    end,
                                    DIYUiCallback = function(target, BgSprite, mBgSize)
                                    end
                                })
                                self:addChild(mMessageBoxLayer)
                                mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)

                                --显示个已领取的标签
                                local node = talkLabel.richNode:getImageElementRender(0)
                                local image = cc.Sprite:create("c_231.png")
                                image:setPositionY(node:getContentSize().height * 0.5)
                                image:setPositionX(node:getContentSize().width * 0.35)
                                node:addChild(image)

                                draw = true

                                data.draw = true

                            else
                                --红包以被抢完
                                if response.Status == -7103 then
                                    drawOver = true

                                    data.drawOver = true

                                    --显示个被抢完的标签
                                    local node = talkLabel.richNode:getImageElementRender(0)
                                    local image = cc.Sprite:create("c_234.png")
                                    image:setPositionY(node:getContentSize().height * 0.5)
                                    image:setPositionX(node:getContentSize().width * 0.35)
                                    node:addChild(image)
                                end
                            end
                        end)
                    else
                        ui.showFlashView({parent = nil, text = TR("不能领取自己的红包")})
                    end
                end
            end)
    end

    return widget
end

--用 chat richtext代替editbox的label
function ChatLayer:richTextEditBox( editBox,editBoxWidth,editBoxHeight )

    editBoxWidth = editBoxWidth - 5
    editBoxHeight = editBoxHeight - 5

    local function rebuildRichText( edit )
        -- body
        if edit:getInactiveLabel() then
            performWithDelay(edit,function()
                if editBox.richText then
                    editBox.richText:removeFromParent()
                end

                edit:getInactiveLabel():setVisible(false)
                --创建richtext
                local text = self:faceStrUnpack(edit:getText())
                local textLabel = ui.newLabel({
                    text = text,
                    font = _FONT_HELVETICA,
                    valign = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
                    size = edit:getInactiveLabel():getSystemFontSize(),
                })
                edit.richText = textLabel
                textLabel:setAnchorPoint(cc.p(0,1))
                if textLabel.setLineBreakWithoutSpace then
                    textLabel:setDimensions(editBoxWidth,editBoxHeight)
                    --textLabel:setMaxLineWidth(editBoxWidth)
                    textLabel:setLineBreakWithoutSpace(true)
                else
                    textLabel:setMaxLineWidth(editBoxWidth)
                    textLabel.richNode:setImageElementScale(0.26 * edit:getInactiveLabel():getSystemFontSize() / 26)
                end
                local layout = ccui.Layout:create()
                layout:setContentSize(cc.size(editBoxWidth,editBoxHeight))
                layout:setClippingEnabled(true)
                edit:addChild(layout)
                layout:addChild(textLabel)
                textLabel:setPositionY(editBoxHeight)
                textLabel:setPositionX(5)
            end, 0.0001)
        end
    end

    -- body
    --事件处理
    editBox:registerScriptEditBoxHandler(function( event,pSender )
        if event == "ended" then
            rebuildRichText(editBox)
        elseif event == "began" then
            if editBox:getInactiveLabel() then
                if editBox.richText then
                    editBox.richText:removeFromParent()
                    editBox.richText = nil
                end
            end
        end
    end)

    editBox.setRichText = function( instance,text )
        -- body
        instance:setText(text)
        if editBox:getInactiveLabel() then
            editBox:getInactiveLabel():setVisible(false)
        end
        rebuildRichText(editBox)
    end
end

--解析表情字符为 {bq_1.png} 格式
function ChatLayer:faceStrUnpack( str )
    --转换后的字符长度
    local len = 0

    local function splitStrBySep(srcStr, separator)
        local ret, sepArray = {}, {}
        if not srcStr or not separator then
            return ret
        end
        while string.len(srcStr) > 0 do
            local i, j = string.find(srcStr, separator)
            if (not i) then
                ret[#ret + 1] = srcStr
                break
            end
            if (i >= 1) then
                ret[#ret + 1] = string.sub(srcStr, 1, i - 1)
                table.insert(sepArray, string.sub(srcStr, i, j))
            end
            if (string.len(srcStr) <= j) then
                srcStr = ""
            else
                srcStr = string.sub(srcStr, j + 1, string.len(srcStr))
            end
        end
        return ret, sepArray
    end

    local textList, faceList = splitStrBySep(str, "@%d+ ?")
    local function faceStrFormat( faceStr ,sLen)
        local number = faceStr:sub(faceStr:find("%d+"))
        if tonumber(number) > 40 and tonumber(number) <= 40 + QuickchatModel.items_count then
            sLen = sLen  + 1
            return string.format(" {kjlt_%d.png}",tonumber(number) - 40)
        elseif tonumber(number) > 40 + QuickchatModel.items_count then
            sLen = sLen + faceStr:utf8len()
            return faceStr
        else
            sLen = sLen  + 1
            return " {bq_" .. number .. ".png}"
        end
    end

    local result = ""
    for k,v in pairs(textList) do
        result = result .. v
        len = len + v:utf8len()
        if faceList[k] then
            result = result .. faceStrFormat(faceList[k],len)
        end
    end
    if not faceList then
        faceList = {}
    end
    return result,len + #faceList
end

function ChatLayer:createMessage(messageType)
    local tempMessage = ChatMng:getTypeChatData(messageType)
    self.mBigMessageview:removeAllItems()

    --世界信息
    for i = 1, #tempMessage do
        if tempMessage[i] and not self:isEnemy(tempMessage[i]) then
            local item = self:createItem(tempMessage[i])
            if item then
                self.mBigMessageview:pushBackCustomItem(item)
            end
        end
    end
    self:autoScroll(self.mBigMessageview)
end

function ChatLayer:autoScroll( view )
    --超过最大显示条数需要删除
    if #view:getItems() > ChatMng.MaxInfoCount then
        view:removeItem(0)
        local h = view:getItem(#view:getItems() - 1):getContentSize().height
        local y = view:getInnerContainer():getPositionY() - h
        view:getInnerContainer():setPositionY(y)
    end

    --performWithDelay(view,function( ... )
    --    local posY = view:getInnerContainer():getPositionY()
    --    if posY < 0 then
    --        local time = 0.001 * math.abs(posY)
    --        time = time > 0.2 and 0.2 or time
    --        view:scrollToBottom(time, false)
    --    end
    --end,0.0001)
    view:scrollToBottom(0, false)
end

--创建玩家发红包界面
function ChatLayer:createRedBagUI()
    -- body
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("发红包"),
    })

    self:addChild(layer)

    local w,h = layer.mBgSize.width,layer.mBgSize.height

--    local curRedBagCount = RedBagConfig.items[1].numMin
    local curRedBagCount = 10
    local curPerRedBagFund = RedBagConfig.items[1].coinMin
    local updateFunc

    local titileLabel = ui.newLabel({
        text = TR("每充值200钻石就可获得10钻石的红包"),
        fontSize = 20,
        color = ColorList.ccBlack
    })
    layer.mBgSprite:addChild(titileLabel)
    titileLabel:setPosition(w * 0.5,h * 0.7)

--    --红包数量
--    local redBagCountLabel = ui.newLabel({
--        text = TR("红包数量:"),
--        color = ColorList.ccBlack,
--    })
--    layer.mBgSprite:addChild(redBagCountLabel)
--    redBagCountLabel:setPosition(w * 0.4,h * 0.65)
--    redBagCountLabel:setAnchorPoint(cc.p(1,0.5))

--    local addBt1 = ui.newButton({
--        normalImage = "bb_4.png",
--        text = "+",
--        clickAction = function( ... )
--            -- body
--            --增加红包数
--            curRedBagCount = curRedBagCount + 1 <= RedBagConfig.items[1].numMax and curRedBagCount + 1 or curRedBagCount
--            updateFunc()
--        end
--    })
--    layer.mBgSprite:addChild(addBt1)
--    addBt1:setPosition(w * 0.81,h * 0.65)
    local addBt2 = ui.newButton({
        normalImage = "bb_4.png",
        text = "+",
        clickAction = function( ... )
            -- body
            --增加每个红包的资金数
            curPerRedBagFund = curPerRedBagFund + 100 <= RedBagConfig.items[1].coinMax and curPerRedBagFund + 100 or curPerRedBagFund
            updateFunc()
        end
    })
    layer.mBgSprite:addChild(addBt2)
    addBt2:setPosition(w * 0.78,h * 0.6)
--    local subBt1 = ui.newButton({
--        normalImage = "bb_4.png",
--        text = "-",
--        clickAction = function( ... )
--            -- body
--            --减少红包数
--            curRedBagCount = curRedBagCount - 1 >= RedBagConfig.items[1].numMin and curRedBagCount - 1 or curRedBagCount
--            updateFunc()
--        end
--    })
--    layer.mBgSprite:addChild(subBt1)
--    subBt1:setPosition(w * 0.48,h * 0.65)
    local subBt2 = ui.newButton({
        normalImage = "bb_4.png",
        text = "-",
        clickAction = function( ... )
            -- body
            --减少每个红包的资金数
            curPerRedBagFund = curPerRedBagFund - 100 >= RedBagConfig.items[1].coinMin and curPerRedBagFund - 100 or curPerRedBagFund
            updateFunc()
        end
    })
    layer.mBgSprite:addChild(subBt2)
    subBt2:setPosition(w * 0.45,h * 0.6)

--    local num1 = ui.newEditBox({
--        image = "sc_3.png",
--        size = cc.Sprite:create("sc_3.png"):getContentSize(),
--        labelAlignment = ui.TEXT_ALIGN_CENTER,
--    })
--    layer.mBgSprite:addChild(num1)
--    num1:setPosition(w * 0.64,h * 0.65)
--    num1:registerScriptEditBoxHandler(function( event,pSender )
--        -- body
--        if event == "ended" then
--            --输入有效性检测
--            local str = num1:getText()
--            --如果输入了数字以外的字符
--            if str:find("[^%d]") then
--                --还原输入字符
--                num1:setText(tostring(curRedBagCount))
--                ui.showFlashView({parent = nil, image = nil, text = TR("请输入") .. RedBagConfig.items[1].numMin .. "~" .. RedBagConfig.items[1].numMax .. TR("的数字")})
--            else
--                --数字有效性检测
--                local num = tonumber(str)
--                if num >= RedBagConfig.items[1].numMin and num <= RedBagConfig.items[1].numMax then
--                    curRedBagCount = tonumber(str)
--                    --更新界面
--                    updateFunc()
--                else
--                    --不是有效的输入还原
--                    num1:setText(tostring(curRedBagCount))
--                    ui.showFlashView({parent = nil, image = nil, text = TR("请输入") .. RedBagConfig.items[1].numMin .. "~" .. RedBagConfig.items[1].numMax .. TR("的数字")})
--                end
--            end
--        end
--    end)

    local num2 = ui.newEditBox({
        image = "sc_3.png",
        size = cc.Sprite:create("sc_3.png"):getContentSize(),
        labelAlignment = ui.TEXT_ALIGN_CENTER,
    })
    layer.mBgSprite:addChild(num2)
    num2:setPosition(w * 0.63,h * 0.6)
    num2:registerScriptEditBoxHandler(function( event,pSender )
        -- body
        -- body
        if event == "ended" then
            --输入有效性检测
            local str = num2:getText()
            --如果输入了数字以外的字符
            if str:find("[^%d]") then
                --还原输入字符
                num2:setText(tostring(curPerRedBagFund))
                ui.showFlashView({parent = nil, image = nil, text = TR("请输入") .. RedBagConfig.items[1].coinMin .. "~" .. RedBagConfig.items[1].coinMax .. TR("的数字")})
            else
                --数字有效性检测
                local num = tonumber(str)
                if num >= RedBagConfig.items[1].coinMin and num <= RedBagConfig.items[1].coinMax then
                    curPerRedBagFund = tonumber(str)
                    --更新界面
                    updateFunc()
                else
                    --不是有效的输入还原
                    num2:setText(tostring(curPerRedBagFund))
                    ui.showFlashView({parent = nil, image = nil, text = TR("请输入") .. RedBagConfig.items[1].coinMin .. "~" .. RedBagConfig.items[1].coinMax .. TR("的数字")})
                end
            end
        end
    end)

    --单个红包金额
    local perRedBagLabel = ui.newLabel({
        text = TR("红包金额:"),
        color = ColorList.ccBlack,
    })
    layer.mBgSprite:addChild(perRedBagLabel)
    perRedBagLabel:setPosition(w * 0.37,h * 0.6)
    perRedBagLabel:setAnchorPoint(cc.p(1,0.5))

    --当前发红包需要的红包点券
    local totalLabel = ui.newLabel({
        text = TR("当前发红包需:") .. ColorList.green .. "0" .. ColorList.white .. TR("红包点券"),
        color = ColorList.ccBlack,
    })
    layer.mBgSprite:addChild(totalLabel)
    totalLabel:setPosition(w * 0.42,h * 0.5)

    --当前玩家拥有的红包点券
    local curLabel = ui.newLabel({
        text = TR("拥有:") .. ColorList.green .. "0{" .. GetPlayerAttrImage(ResourcetypeSub.eDiamond) .. "}" .. ColorList.white .. TR("红包点券"),
        color = ColorList.ccBlack,
    })
    layer.mBgSprite:addChild(curLabel)
    curLabel:setPosition(w * 0.38,h * 0.39)

    --创建立即充值按钮
    local rechargeBt = ui.newButton({
        normalImage = "c_77.png",
        text = TR("立即充值"),
        clickAction = function( ... )
            -- body
            game.replaceScene(require("Store.RechargeScene").new())
        end
    })
    layer.mBgSprite:addChild(rechargeBt)
    rechargeBt:setPosition(w * 0.3,h * 0.25)

    --创建确定按钮
    local confirmBt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确定"),
        clickAction = function( ... )
            -- body
            --计算玩家是否有足够红包资金
            local need = curPerRedBagFund
            if NetworkResData:getPlayerInfo().RedBagFund < need then
                ui.showFlashView({parent = nil, image = nil, text = TR("红包点券不足")})
            else
                --发红包
                --没有公会
                if curChannel == ChatMng.CHANNEL_TYPE_UNION and NetworkResData:getPlayerInfo().GuildName:len() == 0 then
                    ui.showFlashView({parent = self, image = nil, text = TR("请创建或加入一个公会")})
                    return
                end

                --等级限制照聊天
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChat)
                if not isOpen then
                    ui.showFlashView({parent = nil, text = retInfo.openMessage,})
                    return
                end

                --未连接到聊天服务器不能发送红包
                -- 网络是否连接
                if not ChatMng:isConnected() then
                    ui.showFlashView({text = TR("网络未连接")})
                    return
                end

                --冷却时间照聊天
                if NetworkResData:getCurrentTime() - LastChatTime[curChannel] <= ChatCD then
                    local timeLeft = ChatCD - (NetworkResData:getCurrentTime() - LastChatTime[curChannel])
                    timeLeft = math.ceil(timeLeft)
                    ui.showFlashView({parent = self, image = nil, text = TR("发送消息过于频繁,请") .. timeLeft .. TR("秒后重试")})
                    return
                end


                LoadingWait:begin()
                HttpRequest("RedBag", "SendRedBag", {curChannel, curPerRedBagFund,curRedBagCount},function(response)
                    LoadingWait:ends()
                    if response.Value and response.Status == 0 then
                        layer:removeFromParent()

                        --记录冷却时间
                        LastChatTime[curChannel] = NetworkResData:getCurrentTime()
                    else
                        --
                    end
                end)
            end
        end
    })
    layer.mBgSprite:addChild(confirmBt)
    confirmBt:setPosition(w * 0.7,h * 0.25)

    --更新界面的函数
    updateFunc = function( ... )
--        -- body
--        num1:setText(curRedBagCount)
        num2:setText(curPerRedBagFund)
        local need = curPerRedBagFund
        totalLabel:setString(TR("当前发红包需:") .. ColorList.green .. need .. ColorList.white .. TR("红包点券"))
        local cur = NetworkResData:getPlayerInfo().RedBagFund
        curLabel:setString(TR("拥有:") .. ColorList.green .. cur .."{" .. GetPlayerAttrImage(ResourcetypeSub.eDiamond) .. "}" .. ColorList.white .. TR("红包点券"))
    end
    updateFunc()
end

function ChatLayer:showQuickFaceConatiner( ... )
    local bgSize = self.mBigLayer.mBgSprite:getContentSize()
    -- body
    local layer = cc.LayerColor:create(cc.c4b(0,0,0,0))
    layer:setContentSize(cc.size(bgSize.width * Adapter.MinScale, bgSize.height * Adapter.MinScale))
    layer:setTouchEnabled(true)
    layer:setPositionX((cc.Director:getInstance():getWinSize().width - bgSize.width * Adapter.MinScale) * 0.5)
    layer:setPositionY((cc.Director:getInstance():getWinSize().height - bgSize.height * Adapter.MinScale) * 0.5)
    layer:registerScriptTouchHandler(function( event )
        if event == "ended" then
            layer:removeFromParent()
        end
        return true
    end)
    self:addChild(layer)

    self.faceContainer = layer

    local bgSprite = cc.Sprite:create("lt_7.png")
    bgSprite:setPosition(bgSize.width * 0.57 * Adapter.MinScale, bgSize.height * 0.33 * Adapter.MinScale)
    bgSprite:setScale(Adapter.MinScale)
    layer:addChild(bgSprite)

    local listSize = cc.size(555, 215)
    local cellSize = cc.size(listSize.width / 2, 60)

    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(listSize)
    tempListView:setPosition(cc.p(11,25))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setTouchEnabled(true)
    bgSprite:addChild(tempListView)

    for i,v in ipairs(QuickchatModel.items) do
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)
        layout:setTouchEnabled(true)

        layout:addTouchEventListener(function ( pSender,eventType )
            if eventType == ccui.TouchEventType.ended then
                self:updateEditBox(i + 40)

                --把文字也设置进去
                self.curEditBox:setRichText(self.curEditBox:getText() .. v.text)

                layer:removeFromParent()
            end
        end)

        local tempSprite = ui.newSprite(v.pic..".png")
        tempSprite:setAnchorPoint(cc.p(0,0.5))
        tempSprite:setPosition(cc.p(0,cellSize.height / 2))
        tempSprite:setScale(0.4)
        layout:addChild(tempSprite)

        local tempLabel = ui.newLabel({
            text        = v.text,
            size        = 18,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(tempSprite:getContentSize().width * 0.4 + 5,cellSize.height / 2))
        layout:addChild(tempLabel)

        --重新设置下宽度。来适配点击区域
        local width = tempSprite:getContentSize().width * 0.4 + tempLabel:getContentSize().width
        layout:setContentSize(cc.size(width, cellSize.height))

        tempListView:pushBackCustomItem(layout)
    end
end

function ChatLayer:showFaceContainer()
    local bgSize = self.mBigLayer.mBgSprite:getContentSize()
    -- body
    local layer = cc.LayerColor:create(cc.c4b(0,0,0,0))
    layer:setContentSize(cc.size(bgSize.width * Adapter.MinScale, bgSize.height * Adapter.MinScale))
    layer:setTouchEnabled(true)
    layer:setPositionX((cc.Director:getInstance():getWinSize().width - bgSize.width * Adapter.MinScale) * 0.5)
    layer:setPositionY((cc.Director:getInstance():getWinSize().height - bgSize.height * Adapter.MinScale) * 0.5)
    layer:registerScriptTouchHandler(function( event )
        if event == "ended" then
            layer:removeFromParent()
        end
        return true
    end)
    self:addChild(layer)

    self.faceContainer = layer

    local bgSprite = cc.Sprite:create("lt_7.png")
    bgSprite:setPosition(bgSize.width * 0.61 * Adapter.MinScale, bgSize.height * 0.33 * Adapter.MinScale)
    bgSprite:setScale(Adapter.MinScale)
    layer:addChild(bgSprite)

    --表情图片为 bq_1 - 40.png
    local w,h = bgSprite:getContentSize().width,bgSprite:getContentSize().height

    --一个40个 4排 一排10个
    local PositionArrange = require("System.SystemLayer"):getPositionArrange()
    local arrange = PositionArrange:create(cc.p(w * 0.074,h * 0.85),55,-55,500,500)
    for i = 1,40 do
        local faceImage = "bq_" .. i .. ".png"
        local faceBt = ui.newButton({
            normalImage = faceImage,
            position = arrange:arrange(),
            clickAction = function( ... )
                -- body
                self:updateEditBox(i)

                --点击就删除表情界面
                layer:removeFromParent()
            end
        })
        faceBt:setScale(0.43)
        bgSprite:addChild(faceBt)
    end
end

--表情字符处理  @bq1 一号表情
--处理editbox中显示字符
function ChatLayer:updateEditBox( faceIndex )
    -- body
    self.curEditBox:setRichText(self.curEditBox:getText() .. "@" .. faceIndex .. " ")
end


--创建玩家信息的界面
function ChatLayer:createPlayerInfo( data )
    -- body
    local okExt, info = pcall(cjson.decode, (data.From and data.From.ExtraMsg) or "")
    info = (okExt and type(info) == "table") and info or {}

    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png"}))
    self:addChild(layer)
    local w,h = layer.mBgSize.width,layer.mBgSize.height
    --设置一下关闭按钮的位置
    layer.mCloseButton:setPosition(w * 0.91,h * 0.88)
    --创建玩家的头像
    local heroIcon = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
        onClickCallback = function(cardNode, data)
        end
    })
    heroIcon:setPosition(cc.p(w * 0.25, h * 0.6))
    heroIcon:setHero({HeroModelId = info.image},{CardShowAttr.eBorder})
    layer.mBgSprite:addChild(heroIcon)
    --创建2个背景
    local panel1,panel2 = cc.Sprite:create("c_63.png"),cc.Sprite:create("c_63.png")
    panel1:setPosition(w * 0.65,h * 0.6)
    panel2:setPosition(w * 0.65,h * 0.5)
    layer.mBgSprite:addChild(panel1)
    layer.mBgSprite:addChild(panel2)
    --创建玩家的名字
    --如果玩家是vip需要显示
    local name = data.From.Name
    if info.vip > 0 and info.vip < SUPER_VIP_LEVEL then
        name = name .. "{fbfe00}VIP" .. info.vip
    elseif info.vip > 0 and info.vip >= SUPER_VIP_LEVEL then
        name = name .. " {lt_10.png}" .. "{fbfe00,UTMCAFETA.ttf}" .. (info.vip - SUPER_VIP_LEVEL + 1)
    end
    local nameLable = ui.newLabel({
        text = name,
        x = w * 0.6,
        y = h * 0.7,
        font = _FONT_BUTTON,
        size = 26,
        color = ColorList.ccWhite,
        needOutLine = true,
    })
    layer.mBgSprite:addChild(nameLable)
    --战力
    local label1 = ui.newLabel({
        text = TR("战力:"),
        x = w * 0.45,
        y = h * 0.6,
        font = _FONT_BUTTON,
        size = 24,
        color = ColorList.ccWhite,
        needOutLine = true,
    })
    layer.mBgSprite:addChild(label1)
    --战斗力数值
    local label1Value = ui.newLabel({
        text        = info.ap,
        x           = w * 0.55,
        y           = h * 0.6,
        size        = 24,
        color       = ColorList.ccWhite,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    label1Value:setAnchorPoint(cc.p(0,0.5))
    layer.mBgSprite:addChild(label1Value)
    --等级
    local label2 = ui.newLabel({
        text = TR("等级:"),
        x = w * 0.45,
        y = h * 0.5,
        font = _FONT_BUTTON,
        size = 24,
        color = ColorList.ccWhite,
        needOutLine = true,
    })
    layer.mBgSprite:addChild(label2)
    --等级数值
    local label2Value = ui.newLabel({
        text = TR("等级.")..info.lv,
        x = w * 0.55,
        y = h * 0.5,
        size = 24,
        color = cc.c3b(245,197,53),
        needOutLine = true,
    })
    label2Value:setAnchorPoint(cc.p(0,0.5))
    layer.mBgSprite:addChild(label2Value)


    local isFriend = false
    --是好友显示留言 不是好友显示加好友
    local btText = isFriend and TR("留言") or TR("加为好友")

    local btPos = {cc.p(w * 0.3,h * 0.22),cc.p(w * 0.3,h * 0.38),cc.p(w * 0.7,h * 0.22),cc.p(w * 0.7,h * 0.38)}
    --创建4个按钮
    local btStr = {TR("查看阵容"),btText,TR("黑名单")}
    if not self.mIsGuildLayer then
        table.insert(btStr,TR("私聊"))
    end

    local btFunc = {
        function( ... )
            -- body
            --- 查看其他玩家的阵容
            layer:removeFromParent()
            LoadingWait:begin(self)    --
            HttpRequest("Slot", "SlotFormations", {data.From.Id},
                function(event)
                    LoadingWait:ends()
                    if event and event.Status == 0 then
                        local tempLayer = require("Formation.PlayerFormationLayer").new({
                            isMyself = false,        -- 是不是玩家自己
                            formationInfo = event.Value, -- 阵容信息
                            battleSkills = event.SkillInfos,     -- 上阵的主角技能
                            combatPet = event.Value.CombatPet,
                            playerLv = event.Value.PlayerInfo.Lv,           -- 玩家等级
                        })
                        cc.Director:getInstance():getRunningScene():addChild(tempLayer, 256)
                        tempLayer:setPosition(cc.p(0, 0))
                    end
                end)
        end,
        function( ... )
            -- body
            layer:removeFromParent()
            if isFriend then
                --留言
                self:sendMessage(data.From.Id,data.From.Name)
            else
                --加好友
                local friend = {}
                friend.PlayerId = data.From.Id
                self:addChild(require("Friend.FriendMsgLayer").new(friend, function( friendId, message )
                    -- body
                    LoadingWait:begin(self)
                    HttpRequest("FriendMessage","FriendApply",{friendId, message},function( response )
                        -- body
                        LoadingWait:ends()
                        if response and response.Status == 0 then
                            ui.showFlashView({parent = self, image = nil, text = TR("请求信息已成功发送")})
                        end
                    end)
                end))
            end
        end,
        function ( ... )
            layer:removeFromParent()
            LoadingWait:begin(self)
            HttpRequest("Enemy","AddEnemy",{data.From.Id, ""},function( response )
                -- body
                LoadingWait:ends()
                if response and response.Status == 0 then
                    dump(response.Value)
                    -- 添加新的黑名单到黑名单列表
                    table.insert(self.mEnemyList,response.Value)

                    ui.showFlashView({parent = self, text = TR("添加黑名单成功!")})
                end
            end)
        end,
        function( ... )
            layer:removeFromParent()
            self.targetPlayerData = data
            self.mTableLayer:switchPage(2)
            self.mNameEditBox:setText(info.name)
            self.targetPlayerID = nil
        end,
    }

    for k,v in pairs(btStr) do
        local bt = ui.newButton({
            normalImage = "c_7.png",
            text = v,
            fontSize = 26,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            position = btPos[k],
            clickAction = btFunc[k],
        })
        layer.mBgSprite:addChild(bt)
    end
end

-- 是否为黑名单
function ChatLayer:isEnemy( message )
    if not message then
        return false
    end

    -- 系统消息不屏蔽
    if message.ChannelType ~= ChatMng.CHANNEL_TYPE_SYSTEM then
        local playerId = message.From.Id
        for i,v in ipairs(self.mEnemyList) do
            if v.PlayerId == playerId then
                return true
            end
        end
    end
    return false
end

-- 请求黑名单列表
function ChatLayer:requestBlacklist( callback )
    LoadingWait:begin(self)
    HttpRequest("Enemy","GetEnemyList",{},function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mEnemyList = response.Value

            if callback then
                callback()
            end
        end
    end)
end

return ChatLayer