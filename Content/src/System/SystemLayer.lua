--[[
    文件名：System.SystemLayer.lua
    描述：系统设置界面
    创建人：xiaoxiang
    创建时间：2014.9.18
-- ]]


local SystemLayer = class("SystemLayer", function()
    return require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        title = TR("系统设置"),
        bgImage = "c_64.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            --关闭按钮执行不同的操作
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction = true
    })
end)

local PositionArrange = {}
function PositionArrange:create(startPos,stepX,stepY,disX,disY,isLeadByY)
    local instance = {}
    for k,v in pairs(self) do
       instance[k] = v
    end
    instance.startPos,instance.stepX,instance.stepY = startPos,stepX,stepY
    instance.disX,instance.disY = disX,disY
    instance.isLeadByY = isLeadByY
    instance.curPos = cc.p(startPos.x,startPos.y)
    return instance
end
function PositionArrange:arrange(parameters)
    if not self.isStart then
        self.isStart = true
        return self.curPos
    end
    self.curPos.x = self.isLeadByY and self.curPos.x or self.curPos.x + self.stepX
    self.curPos.y = self.isLeadByY and self.curPos.y + self.stepY or self.curPos.y
    self.curPos.y = math.abs(self.curPos.x - self.startPos.x) > self.disX and self.curPos.y + self.stepY or self.curPos.y
    self.curPos.x = math.abs(self.curPos.y - self.startPos.y) > self.disY and self.curPos.x + self.stepX or self.curPos.x
    self.curPos.x = math.abs(self.curPos.x - self.startPos.x) > self.disX and self.startPos.x or self.curPos.x
    self.curPos.y = math.abs(self.curPos.y - self.startPos.y) > self.disY and self.startPos.y or self.curPos.y
    return self.curPos
end

function SystemLayer:getPositionArrange()
    return PositionArrange
end

--构造函数
--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function SystemLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数

    local w,h = self.mBgSize.width,self.mBgSize.height
    --设置一下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.92,h * 0.95)
    --系统设置的标题
    --[[local title = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr = TR("系统设置"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 30,
        offsetY = 10,
        offset = 20,
        needOutLine  = true,
    })
    title:setPosition(w * 0.5,h * 0.91)
    self.mBgSprite:addChild(title)]]

    --账号切换和游戏社区需要通过IPlatform 的借口 sdkModuleOpt 来获取是否需要
    local canLogout = IPlatform:getInstance():getConfigItem("CanLogout")--切换账号
    local gameForum = IPlatform:getInstance():getConfigItem("GameForum")--社区论坛
    local feedback = IPlatform:getInstance():getConfigItem("UserFeedback")--反馈
    local userCenter = IPlatform:getInstance():getConfigItem("UserCenter")--用户中心
    local OfficialWebsite = IPlatform:getInstance():getConfigItem("OfficialWebsite")--台湾黑桃渠道官网
    local FanZone = IPlatform:getInstance():getConfigItem("FanZone")--台湾黑桃渠道粉丝圈
    --如果字符串为空处理成默认值
    canLogout = canLogout:len() == 0 and "true" or canLogout
    gameForum = gameForum:len() == 0 and "false" or gameForum
    feedback = feedback:len() == 0 and "false" or feedback
    userCenter = userCenter:len() == 0 and "false" or userCenter

    local btnInfoList = {
        {
            normalImage = "xt_1.png",
            title = TR("游戏设置"),
            clickAction = function(parameters)
                self:addChild(require("System.SettingLayer").new())
            end,
        },
        {
            normalImage = "xt_2.png",
            title = TR("账号切换"),
            clickAction = function(parameters)
                if canLogout == "true" then
                    self:addChild(require("System.AccountSwitchLayer").new())
                else
                    ui.showFlashView({text = TR("功能未开启")})
                end
            end,
        },
        {
            normalImage = "xt_3.png",
            title = TR("攻略帮助"),
            clickAction = function(parameters)
                self:addChild(require("System.Strategy").new())
            end,
        },
        {
            normalImage = "xt_4.png",
            title = TR("游戏图鉴"),
            clickAction = function(parameters)
                self:addChild(require("System.IllustratedHandbookLayer").new())
            end,
        },
        {
            normalImage = "xt_5.png",
            title = TR("游戏公告"),
            clickAction = function(parameters)
                self:addChild(require("System.AnnouncementLayer").new())
            end,
        },
        {
             -- 好友
            normalImage = "xt_16.png",
            title = TR("好友"),
            muduleId = ModuleSub.eFriend,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eFriend)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Friend.FriendScene").new(), "CCTransitionShrinkGrow", 0.2);
                print("按下好友按钮")
            end,
        },
        {
            normalImage = "xt_15.png",
            title = TR("邮件"),
            muduleId = ModuleSub.eEmail,
            clickAction = function(parameters)
                print("按下邮件按钮")
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEmail)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                local email = require("Email.EmailHelper").new()
                local tempLayer
                tempLayer = email:showEmail({parent = self, onCloseCallback = function()
                    tempLayer:removeFromParent()
                    self:refreshRedDot()
                end})
            end,
        },
        {
            normalImage = "xt_20_movesoul.png",
            title       = TR("移魂"),
            muduleId    = ModuleSub.eHeroChange,
            clickAction = function(parameters)
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroChange)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local scene = cc.Director:getInstance():getRunningScene()
                local tempLayer = require("System.MoveSoulLayer").new()
                if scene and tempLayer then
                    scene:addChild(tempLayer, 20)
                end
                self:removeFromParent()
            end,
        },
    }
    if gameForum == "true" then
        table.insert(btnInfoList, {
            normalImage = "xt_6.png",
            title = TR("游戏社区"),
            clickAction = function(parameters)
                if gameForum == "true" then
                    --跳转到游戏社区
                    IPlatform:getInstance():sdkModuleOpt("GameForum")
                else
                    ui.showFlashView({text = TR("功能未开启")})
                end
            end,
        })
    end

    if userCenter == "true" then
        table.insert(btnInfoList, {
            normalImage = "xt_13.png",
            title = TR("用户中心"),
            clickAction = function(parameters)
                if userCenter == "true" then
                    --用户中心
                    IPlatform:getInstance():sdkModuleOpt("UserCenter")
                else
                    ui.showFlashView({text = TR("功能未开启")})
                end
            end,
        })
    end

    --创建scrollview
    local view = ccui.ScrollView:create()
    local size = clone(self.mBgSize)
    size.width = size.width * 0.8
    size.height = size.height * 0.81
    view:setContentSize(size)
    size.height = math.ceil(#btnInfoList / 3) * size.height / 3
    view:setInnerContainerSize(size)
    view:setPosition(65,38)
    self.mBgSprite:addChild(view)

    view:setBounceEnabled(true)

    local startPosX = size.width * 0.19
    local startPosY = size.height - 80
    for index, btnInfo in pairs(btnInfoList) do
        local posX = startPosX + ((index - 1) % 3) * 170
        local posY = startPosY - math.floor((index - 1) / 3) * 170

        -- 创建按钮
        local tempBtn = ui.newButton({
            normalImage = btnInfo.normalImage,
            position = cc.p(posX, posY),
            clickAction = btnInfo.clickAction,
        })
        view:addChild(tempBtn)

        -- 创建label
        local tempLabel = ui.newLabel({
            text = btnInfo.title,
            size = 24,
            color = ColorList.ccBlack,
            font = _FONT_BUTTON,
        })
        tempLabel:setPosition(cc.p(posX, posY - 65))
        view:addChild(tempLabel)

        if btnInfo.muduleId then
            local btnSize = ui.getImageSize(btnInfo.normalImage)
            -- 创建弹泡泡控件
            self:createRedDot(btnInfo.muduleId, tempBtn:getExtendNode2(), cc.p(btnSize.width/2 - 10, btnSize.height/2 - 10))
        end
    end
end

-- 创建小红点函数
function SystemLayer:createRedDot(muduleId, parent, pos)
    -- 创建弹泡泡控件
    local tempCount = NetworkResData:getRedDotInfoById(muduleId)
    local tempSprite = ui.createBubble({
        hintStr = (tempCount == 1 or tempCount == 0) and "" or tostring(math.abs(tempCount)),
        needFlash = true,
    })
    tempSprite:setVisible(tempCount ~= nil and tempCount ~= 0)
    tempSprite:setPosition(pos)
    parent:addChild(tempSprite)
    --
    if not self.mBubbleList then
        self.mBubbleList = {}
    end
    self.mBubbleList[muduleId] = {}
    self.mBubbleList[muduleId].sprite = tempSprite
    
end

-- 刷新小红点函数
function SystemLayer:refreshRedDot()
    -- 刷新小红点提示
    for index, item in pairs(self.mBubbleList) do
        local isOpen = NetworkResData:modulePlayerIsOpen(index)
        local tempCount = NetworkResData:getRedDotInfoById(index)
        if tempCount == 1 then
            -- 不确定数量的提示
            item.sprite:setVisible(isOpen)
            
        elseif tempCount < 0 then
            -- 有确定数量的提示
            item.sprite:setVisible(isOpen)
            
        else
            -- 不需要提示
            item.sprite:setVisible(false)
        end
    end
end

--[[
-- @function 问题反馈对话框
--]]
function SystemLayer:showFeedbackView()
    local Ctrl = require("Common.Ctrl")

    local frame = Ctrl.newFrame({
        name= "FeedbackLayer",
        background= "c_43.png",
        modalMask= true,
        title = TR("问题反馈"),
    })

    local parent = frame:getInnerContainer()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)


    --[[local titleLabel = ui.newLabel({
        text= TR("问题反馈"),
        font= _FONT_PANGWA,
        size= 30,
        needOutLine= true,
    })
    titleLabel:setPosition(nodeSize.width/2, nodeSize.height-30)
    container:addChild(titleLabel)--]]


    local cellSize = cc.size(470, 260)

    local function cellHandler(parent, index)
        local container = parent
        local nodeSize = container:getContentSize()

        if index == 1 then
            local backSize = cc.size(420, 200)
            local background = ui.newScale9Sprite("c_54.png")
            background:setContentSize(backSize)
            background:setPosition(nodeSize.width/2, 160)
            container:addChild(background)

            local editbox = ui.newEditBox({
                image = "null.png",
                multiLines = true,
                size = cc.size(backSize.width, backSize.height-10),
                fontSize = 20,
                listener = function(event, sender) end,
            })
            editbox:setPlaceHolder(TR("请输入详细的问题描述"))
            editbox:setPosition(backSize.width/2, backSize.height/2)
            background:addChild(editbox)

            local confirmBtn = ui.newButton({
                normalImage= "c_7.png",
                text= TR("提交"),
                clickAction= function()
                    local text = string.trim(editbox:getText())
                    if #text > 0 then
                        Ctrl.newRequest({
                            module= "Feedback",
                            method= "Send",
                            data= {text},
                            callback= function(ok, content)
                                if not ok then return end
                                ui.showFlashView(TR("提交成功"))
                                editbox:setText("")
                                container.dataset = false
                            end,
                        })
                    end
                end,
            })
            confirmBtn:setPosition(nodeSize.width/2, 30)
            container:addChild(confirmBtn)
        elseif index == 2 then
            local scrollview = ui.newScrollView({
                direction = "vertical",
                viewSize = cc.size(nodeSize.width-20, nodeSize.height-10),
            })
            scrollview:align(display.LEFT_BOTTOM, 10, 5)
            container:addChild(scrollview)

            local function loadData(dataset)
                local nodes = {}

                local function formatDate(time)
                    local date = os.date("*t", time)
                    return string.format(
                    "%02d:%02d:%02d, %d-%02d-%02d",
                    date.hour, date.min, date.sec, date.month, date.day, date.year
                    )
                end

                for i, v in ipairs(dataset) do
                    local player = Ctrl.newLiteral({
                        text= string.format(TR("%s {000000 %s}提问："), v.PlayerName, _FONT_DEFAULT),
                        font= _FONT_PANGWA,
                        size= 24,
                        color= cc.c3b(160, 85, 70),
                    })

                    local question = ui.newLabel({
                        text= v.Question,
                        size= 22,
                        color= ColorList.ccBlack,
                        dimensions= cc.size(460, 0),
                    })

                    local manager = Ctrl.newLiteral({
                        text= string.format(TR("%s {000000 %s}回复："), v.HandlerName, _FONT_DEFAULT),
                        font= _FONT_PANGWA,
                        size= 24,
                        color= cc.c3b(180, 20, 100),
                    })

                    local answer = ui.newLabel({
                        text= v.Answer,
                        size= 22,
                        color= ColorList.ccBlack,
                        dimensions= cc.size(460, 0),
                    })

                    local node = Ctrl.linearLayout({
                        nodes= {player, question, manager, answer},
                        direction= "vertical", align= display.LEFT_CENTER
                    })
                    table.insert(nodes, node)
                end

                local innerNode = Ctrl.linearLayout({
                    parent= Ctrl.newWidget(),
                    nodes= Ctrl.reverse(nodes),
                    direction= "vertical", margin= 30, align= display.LEFT_CENTER,
                })
                local innerSize = innerNode:getContentSize()

                scrollview:addChild(innerNode)
                scrollview:setInnerContainerSize(cc.size(nodeSize.width, innerSize.height))
            end

            local dataset = container.dataset
            if not dataset then
                Ctrl.newRequest({
                    module= "Feedback",
                    method= "GetHistoryInfo",
                    callback= function(ok, content)
                        if not ok then return end
                        loadData(content)
                        container.dataset = content
                    end,
                })
            else
                loadData(dataset)
            end
        end
    end

    local tabview = require("Common.TabView").new({
        tabList= {
            {text= TR("输入问题"), x= 20, y= cellSize.height},
            {text= TR("查看问题"), x= 180, y= cellSize.height},
        },
        cellSize = cellSize,
        cellHandler = cellHandler,
    })
    tabview:align(display.LEFT_BOTTOM, 0, 30)
    container:addChild(tabview)

    local lineSprite = ui.newScale9Sprite("c_38.png")
    local originalSize = lineSprite:getContentSize()
    lineSprite:setCapInsets(cc.rect(1, 0, originalSize.width-2, originalSize.height))
    lineSprite:setContentSize(cc.size(cellSize.width, 7))
    lineSprite:align(display.LEFT_BOTTOM, 0, cellSize.height-3)
    tabview:addChild(lineSprite)

    frame:addSelf(nil, DefaultZOrder.eMsgBox, 10086)
end


return SystemLayer
