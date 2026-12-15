--[[
	文件名：GodDomainDlgChatLayer.lua
	描述：据点内的聊天页面
	创建人：yuechunlin
	创建时间：2017.01.09
--]]
local GodDomainDlgChatLayer = class("GodDomainDlgChatLayer", function(callback)
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("团队聊天.战绩"),
        onCloseCallback = function ( ... )
            if callback then
                callback()
            end
            layer:removeFromParent()
        end
    })
    return layer
end)

-- 初始化函数
--[[
	params: 参数列表
	{
	}
--]]
function GodDomainDlgChatLayer:ctor()
	-- 创建原始界面
	self:initLayer()
end

-- 初始化界面
--[[
	无参数
--]]
function GodDomainDlgChatLayer:initLayer()
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)
    
    -- 添加Tab分页
    local tabItems = {
        [1] = {tag = 1, x = 100, text = TR("团队聊天")},
        [2] = {tag = 2, x = 280, text = TR("战绩")},
    }

    self.tabSize = cc.size(740, 370)

    local curTag = 0
    local function cellOfPages(parent, tag)
        if curTag == tag then
            return
        end

        curTag = tag
        if (tag == 1) then
            self:createChatLayer(parent, self.tabSize)
        elseif (tag == 2) then
            GodDomainHelper:playerViewBattle(function(data)
                if curTag == 2 then
                    GodDomainHelper.reportList = data or {}
                    self:createReportLayer(parent, self.tabSize)
                end
            end)
        end
    end

    local tabLayer = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = self.tabSize,
        tabMargin           = 0,
        tabAlign            = 4,
        default             = 1,
        cellHandler         = cellOfPages,
        tabList             = tabItems,
    })
    tabLayer:setPosition(cc.p(20, self.mBgSize.height * 0.03))
    self.mBgSprite:addChild(tabLayer)
end

-- 创建聊天界面
function GodDomainDlgChatLayer:createChatLayer(parent, parentSize)
    -- 显示列表背景
    local listBgSprite = ui.newScale9Sprite("c_42.png")
    listBgSprite:setContentSize(cc.size(parentSize.width, parentSize.height - 90))
    listBgSprite:setAnchorPoint(cc.p(0.5, 1))
    listBgSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height + 5))
    parent:addChild(listBgSprite)

    -- 添加文字列表
    local listBgSize = cc.size(parentSize.width - 20, parentSize.height - 100)

    self.mchatListView = ccui.ListView:create()
    self.mchatListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mchatListView:setContentSize(listBgSize)
    self.mchatListView:setPosition(10, 5)
    self.mchatListView:setItemsMargin(5)
    self.mchatListView:setBounceEnabled(true)
    listBgSprite:addChild(self.mchatListView)

    -- 辅助函数：添加聊天信息
    local function createChatItem(chatItem)
        local widget = ccui.Widget:create()
        widget:setContentSize(cc.size(listBgSize.width, 0))

        local nameStr = ""
        if not chatItem.name or chatItem.name == TR("系统消息") then
            nameStr = string.format("%s%s%s: ", ColorList.gold, TR("系统消息"), ColorList.white)
        else
            if chatItem.isSelf == true then
                nameStr = string.format(" :%s%s%s", ColorList.green, TR("我"), ColorList.white)
            else
                nameStr = string.format("%s%s%s: ", ColorList.green, chatItem.name, ColorList.white)
            end
        end

        local nameLabel = ui.newLabel({
            text            = nameStr,
            size            = 22,
            font            = _FONT_PANGWA,
            needOutLine     = true,
        })
        widget:addChild(nameLabel)

        -- 创建Label
        local talkLabel = ui.newLabel({
            text            = chatItem.message,
            size            = 22,
            font            = _FONT_PANGWA,
            needOutLine     = true,
            align           = chatItem.isSelf == true and cc.TEXT_ALIGNMENT_RIGHT or cc.TEXT_ALIGNMENT_LEFT,
            valign          = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
            dimensions      = cc.size(listBgSize.width / 1.5, 0),
        })
        widget:addChild(talkLabel)

        local actuallySize = talkLabel:getContentSize()
        if actuallySize.width < listBgSize.width / 1.5 then
            talkLabel:setDimensions(actuallySize.width, 0)
        else
            talkLabel:setDimensions(listBgSize.width / 1.5, 0)
            actuallySize = talkLabel:getContentSize()
        end
        widget:setContentSize(actuallySize)

        if chatItem.isSelf == true then
            nameLabel:setAnchorPoint(cc.p(1, 1))
            nameLabel:setPosition(cc.p(listBgSize.width, actuallySize.height))

            talkLabel:setAnchorPoint(cc.p(1, 1))
            talkLabel:setPosition(cc.p(listBgSize.width - nameLabel:getContentSize().width, actuallySize.height))
        else
            nameLabel:setAnchorPoint(cc.p(0, 1))
            nameLabel:setPosition(cc.p(0, actuallySize.height))

            talkLabel:setAnchorPoint(cc.p(0, 1))
            talkLabel:setPosition(cc.p(nameLabel:getContentSize().width, actuallySize.height))
        end

        return widget
    end

    -- 显示文字框
    self.msgEditBox = ui.newEditBox({
        image       = "c_42.png",
        size        = cc.size(580, 60),
        maxLength   = 150,
        fontSize    = 22,
        fontColor   = ColorList.ccBlack,
        placeHolder = TR("请输入..")
    })
    self.msgEditBox:setPosition(cc.p(listBgSize.width * 0.41, 40))
    parent:addChild(self.msgEditBox)

    --事件处理
    self.msgEditBox:registerScriptEditBoxHandler(function(event, pSender)
        if event == "changed" then
            --超过规定字符提示玩家
            if string.utf8len(self.msgEditBox:getText()) > 50 then
                ui.showFlashView(TR("请输入不超过50个字"))
            end
        end
    end)

    -- 显示发送按钮
    local sendBtn = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("发 送"),
        position    = cc.p(parentSize.width * 0.9, 42),
        clickAction = function()
            local strText = self.msgEditBox:getText()
            if (strText == nil) or (#strText == 0) then
                ui.showFlashView(TR("消息不能为空"))
                return
            end
            GodDomainHelper:chatToAll(strText, function ()
                self.msgEditBox:setText("")
            end)
        end,
    })
    parent:addChild(sendBtn)

    -- 显示之前的聊天记录
    local chatMsgNum = 0
    for i,v in ipairs(GodDomainHelper.chatCache) do
        if v.name and v.name ~= TR("系统消息") then
            self.mchatListView:pushBackCustomItem(createChatItem(v))
            chatMsgNum = chatMsgNum + 1
        end
    end

    performWithDelay(parent, function ()
        self.mchatListView:scrollToBottom(0, false)
    end, 0)

    -- 注册通知事件
    Notification:registerAutoObserver(parent, function ()
        -- 收到聊天消息
        if tolua.isnull(self.mchatListView) then
            return
        end
        
        local allNum = table.nums(GodDomainHelper.chatCache)
        for i = (chatMsgNum + 1), allNum do
            local tempChatInfo = GodDomainHelper.chatCache[i]
            if tempChatInfo.name and tempChatInfo.name ~= TR("系统消息") then
                local tempItem = createChatItem(tempChatInfo)
                if not tolua.isnull(tempItem) then
                    self.mchatListView:pushBackCustomItem(tempItem)
                end
                chatMsgNum = chatMsgNum + 1
            end
        end
        self.mchatListView:scrollToBottom(0, false)
    end, {GodDomainHelper.Events.eGodDomainChatInfo})
end

-- 创建战绩界面
function GodDomainDlgChatLayer:createReportLayer(parent, parentSize)
    -- 辅助函数：快捷添加Label
    local function addLabel(parent, anchor, pos, strText, textSize, textColor)
        local label = ui.newLabel({
            text        = strText, 
            color       = textColor, 
            size        = textSize, 
            x           = pos.x, 
            y           = pos.y,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        label:setAnchorPoint(anchor)
        parent:addChild(label)
    end

    local listBgSprite = ui.newScale9Sprite("c_42.png")
    listBgSprite:setContentSize(cc.size(parentSize.width, parentSize.height))
    listBgSprite:setAnchorPoint(cc.p(0.5, 1))
    listBgSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height + 5))
    parent:addChild(listBgSprite)

    -- 显示标题栏
    addLabel(parent, cc.p(0, 0.5), cc.p(20,   parentSize.height - 25), TR("玩家名字"), 25)
    addLabel(parent, cc.p(0, 0.5), cc.p(160, parentSize.height - 25), TR("区服"), 25)
    addLabel(parent, cc.p(0, 0.5), cc.p(310, parentSize.height - 25), TR("等级"), 25)
    addLabel(parent, cc.p(0, 0.5), cc.p(410, parentSize.height - 25), TR("击败"), 25)
    addLabel(parent, cc.p(0, 0.5), cc.p(510, parentSize.height - 25), TR("占点"), 25)
    addLabel(parent, cc.p(0, 0.5), cc.p(610, parentSize.height - 25), TR("荣誉"), 25)

    -- 根据荣誉值从高到低排序
    local sortTable = clone(GodDomainHelper.reportList)
    table.sort(sortTable, function (a, b)
        return a.Glory > b.Glory
    end)

    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(parentSize.width, parentSize.height - 60))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(0, 15))
    parent:addChild(listView)

    -- 显示战绩列表
    local cellSize = cc.size(parentSize.width, 35)
    for i, item in ipairs(sortTable) do
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)

        local strColor = ColorList.ccRed
        if item.TeamName == GodDomainHelper.myTeamName then
            strColor = ColorList.ccGreen
        end

        addLabel(layout, cc.p(0, 0.5), cc.p(20,  cellSize.height * 0.5), item.Name, 22, strColor)
        addLabel(layout, cc.p(0, 0.5), cc.p(160, cellSize.height * 0.5), "["..item.ServerName.."]", 22, strColor)
        addLabel(layout, cc.p(0, 0.5), cc.p(310, cellSize.height * 0.5), item.Lv, 22, strColor)
        addLabel(layout, cc.p(0, 0.5), cc.p(410, cellSize.height * 0.5), item.KillNum, 22, strColor)
        addLabel(layout, cc.p(0, 0.5), cc.p(510, cellSize.height * 0.5), item.OccupyResNum, 22, strColor)
        addLabel(layout, cc.p(0, 0.5), cc.p(610, cellSize.height * 0.5), item.Glory, 22, strColor)

        listView:pushBackCustomItem(layout)
    end
end

return GodDomainDlgChatLayer