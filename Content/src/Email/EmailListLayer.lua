--[[
    文件名：EmailListLayer
	描述：  邮件列表
	创建人：yangke (大)
	创建时间：2014.09.15
-- ]]

local Ctrl = require("Common.Ctrl")

-- 邮件分类
EmailTag = {
    eTotal      = 1,     -- 所有邮件
    eBattle     = 2,     -- 战斗..
    eFriends    = 3,     -- 好友..
    eSystem     = 4,     -- 系统..
}

local EmailType = {     -- 服务端对应邮件类型
    [EmailTag.eTotal]   = 0,
    [EmailTag.eBattle]  = 2,
    [EmailTag.eSystem]  = 1,
    [EmailTag.eFriends] = 3,
}
-- 贵宾邮件类型
local SVipType = 4

local EmailListLayer = class("EmailLayer", function()
    return require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title   = TR("邮件"),
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction = true,
        enterActionFunc = function (self)
            if self.onEnterTransitionFinish then
                self:onEnterTransitionFinish()
            end
        end,
    }
end)

--[[
-- [params]:
-- {
--      [selectedTab]           选中页,默认EmailTag.eTotal
--      [cntPerPage]            每页数量,默认10
--      [helper]                EmailHelper
--      [onCloseCallback]       关闭该窗体时通知调用者的回调函数
-- }
-- ]]
function EmailListLayer:ctor(params)
    params = params or {}
    self.mCurTab     = params.selectedTab or EmailTag.eTotal
    self.mCntPerPage = params.cntPerPage or 10
    self.mEmailHelper     = params.helper or require("Email.EmailHelper")
    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数

    -- init empty data
    self.mEmailData = {}

    -- 创建界面
    self:createUI()

    self:runAction(cc.CallFunc:create(function()
        self:requestEmail(self.mCurTab)
    end))
end

function EmailListLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
    end
end

-- 创建界面
function EmailListLayer:createUI()
    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 100)
    self.mBgSprite:addChild(tmpSprite)

    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    -- 创建TabCtrl
    local tabCtrlSize = cc.size(self.mBgSize.width - 160, self.mBgSize.height - 230)
    self.mTabCtrl = self:createTabView(tabCtrlSize)
    self.mTabCtrl:setPosition(90, 45)
    self.mBgSprite:addChild(self.mTabCtrl)

    self.mEmptyTip =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("无此类邮件"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    self.mEmptyTip:setPosition(self.mBgSize.width / 2, 250)
    self.mBgSprite:addChild(self.mEmptyTip)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png")
    tmpSprite:setScaleX(1.6)
    tmpSprite:setAnchorPoint(cc.p(0, 0.5))
    tmpSprite:setPosition(75, tabCtrlSize.height + 45)
    self.mBgSprite:addChild(tmpSprite)

    self:refreshRedDot()
end

-- 创建TabCtrl
function EmailListLayer:createTabView(viewSize)
    -- 向listView中添加数据
    local function loadEmail(listView, tag)

        local function do_loadEmail()
            self.mEmptyTip:setVisible(#self.mEmailData[tag].data == 0)
            for i, v in ipairs(self.mEmailData[tag].data) do
                local item = self:createEmailItem(cc.size(viewSize.height, 125), v, tag)
                listView:pushBackCustomItem(item)
            end
        end

        self.mDoLoadEmail = do_loadEmail
        if not self.mEmailData[tag] then
            -- 从未初始化，则初始化并请求数据
            self.mEmailData[tag] = {
                data = {},
                ends = false,
            }

            if self.mOnEnterTransitionFinished == true then
                self:requestEmail(tag)
            end
        else
            -- 否则直接加载数据
            do_loadEmail()
        end
    end

    -- TabCtrl回调
    local function tabCellHandler(parent, tag)
        -- local pageSize = cc.size(viewSize.width - 10, viewSize.height)

        local listView = self:createListView(viewSize)
        parent:addChild(listView)

        loadEmail(listView, tag)
    end

    local function tabChangedHandler(toIdx, fromIdx)
        self.mCurTab = toIdx
    end

    local tabCtrl = require("Common.TabView").new{
        selectedImage   = "c_9.png",
        normalImage     = "c_10.png",
        cellSize        = viewSize,
        tabAlign        = 4,            -- 按钮左对齐
        default         = self.mCurrTab,-- 默认选中页
        cellHandler     = tabCellHandler,
        changedHandler  = tabChangedHandler,
        tabList = {
            [1] = {
                text = TR("全部"),
                tag  = EmailTag.eTotal,
            },
            [2] = {
                text = TR("战斗"),
                tag  = EmailTag.eBattle,
            },
            [3] = {
                text = TR("好友"),
                tag  = EmailTag.eFriends,
            },
            [4] = {
                text = TR("系统"),
                tag  = EmailTag.eSystem,
            },
        },
    }

    return tabCtrl
end

-- 创建ListView显示邮件
function EmailListLayer:createListView(size)
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(size)

    return list
end

--[[
--  {
--      HeroModelId     主角模型Id (仅玩家邮件为有效值,其他邮件为0),
--      SendPlayerId    发件人玩家Id,
--      SendPlayerName  发件玩家名,
--      Subject         邮件主题,
--      Content         邮件内容,
--      Type            邮件类型,
--      SendTime        发件时间,
--      SubModuleId     子模块,
--      SendPlayerLv    发件玩家等级, (好友申请邮件使用)
--      SendPlayerFAP   发件玩家战斗力, (好友申请邮件使用)
--      StartTime       开始时间,
--      EndTime         结束时间
--  }
-- ]]
-- 创建邮件item
function EmailListLayer:createEmailItem(itemSize, emailData, tabTag)
    local item = ccui.Widget:create()
    item:setContentSize(itemSize)

    local size = Ctrl.getImageSize("yj_1.png")
    local bgSprite = cc.Sprite:create("yj_1.png")
    bgSprite:setAnchorPoint(cc.p(0, 0))
    bgSprite:setPosition(0, 0)
    item:addChild(bgSprite)

    -- 根据邮件类型创建头像
    local head
    if emailData.HeadImageId and emailData.HeadImageId > 0 then
        --[[
            {
                HeroModelId:主角模型Id (仅玩家邮件为有效值,其他邮件为0),
                SendPlayerId:发件人玩家Id,
                SendPlayerName:发件玩家名,
                Type:消息类型:1好友申请;2好友留言
                Content:邮件内容,
                SendTime:发件时间
            }
        -- ]]
        -- 好友类邮件
        head = require("Common.CardNode").new{
            isBigCard = false,
            isTouchEnabled = false,
        }
        head:setHero({ HeroModelId = emailData.HeadImageId, Id = emailData.SendPlayerId, }, 
            {CardShowAttr.eBorder,}, false, nil, emailData.FashionModelId)
        -- SendPlayerId:发件人玩家Id,
        -- SendPlayerName:发件玩家名,
        -- SendPlayerLv    发件玩家等级, (好友申请邮件使用)
        -- SendPlayerFAP   发件玩家战斗力, (好友申请邮件使用)
    elseif emailData.Type == self:getEmailType(EmailTag.eBattle) then
        -- 战斗类型邮件
        head = cc.Sprite:create("yj_2.png")
    elseif emailData.Type == self:getEmailType(EmailTag.eSystem) then
        -- 系统类邮件
        head = cc.Sprite:create("yj_2.png")
    elseif emailData.Type == SVipType then
        head = ui.newSprite("c_50041.png")
    else
        head = cc.Sprite:create("yj_2.png")
    end
    head:setPosition(60, 60)
    bgSprite:addChild(head)

    -- 邮件显示的时候特殊处理 
    if tabTag == EmailTag.eFriends then
        if emailData.SendPlayerLv then
            -- 玩家等级
            local lvLabel = ui.newLabel{
                text    = TR("等级.") .. emailData.SendPlayerLv,
                color   = ColorList.ccBlack,
                size    = 25,
                x       = 350,
                y       = size.height - 10,
            }
            lvLabel:setAnchorPoint(cc.p(0, 1))
            bgSprite:addChild(lvLabel)
        end
        if emailData.SendPlayerFAP then
            -- 玩家战力
            local FAPLabel = ui.newLabel{
                text    = TR("战力:") .. emailData.SendPlayerFAP,
                color   = ColorList.ccBlack,
                size    = 25,
                x       = 450,
                y       = size.height - 10,
            }
            FAPLabel:setAnchorPoint(cc.p(0, 1))
            bgSprite:addChild(FAPLabel)
        end
    end

    local titleText = emailData.SendPlayerName or TR("犬夜叉运营团队")
    local senderLabel = ui.newLabel{
        text    = titleText,
        color   = ColorList.ccBlack,
        size    = 28,
        x       = 150,
        y       = size.height - 10,
    }
    senderLabel:setAnchorPoint(cc.p(0, 1))
    bgSprite:addChild(senderLabel)

    local subjectText = emailData.Subject
    if not subjectLabel then
        subjectText = string.format(TR("来自%s的留言"),titleText)
    end

    if emailData.Type == self:getEmailType(EmailTag.eBattle) then
        if emailData.SubModuleId and emailData.SubModuleId == ModuleSub.eGodDomain then
            subjectText = emailData.Subject
        else
            subjectText = emailData.Content
        end   
    end

    -- 邮件主题
    local subjectLabel = ui.newLabel{
        text    = subjectText,
        color   = ColorList.ccBlack,
        size    = 25,
        x       = 150,
        y       = size.height - 50,
        dimensions = cc.size(size.width - 150 - 260, 0)
    }
    subjectLabel:setAnchorPoint(cc.p(0, 1))
    bgSprite:addChild(subjectLabel)

    -- 创建按钮
    local buttons = self:getOptionButtons(emailData, tabTag)
    if #buttons > 0 then
        local xOffset = buttons[1]:getContentSize().width + 10
        local xPos = size.width - (#buttons * xOffset) + xOffset / 2 - 10
        for i, v in ipairs(buttons) do
            v:setPosition(xPos, size.height / 2)
            bgSprite:addChild(v)

            xPos = xPos + xOffset
        end
    end
    return item
end

-- 根据邮件类型创建操作按钮
function EmailListLayer:getOptionButtons(emailData, tag)
    local optionBtns = {}
    local newOptionButton = function(text, clickAction)
        local btn = ui.newButton{
            normalImage = "c_8.png",
            text        = text,
            color       = ColorList.ccWhite,
            outlineColor= ColorList.ccOutline,
            clickAction = clickAction
        }
        table.insert(optionBtns, btn)
    end

    if tag == EmailTag.eFriends then
        --[[
            {
                HeroModelId:主角模型Id (仅玩家邮件为有效值,其他邮件为0),
                SendPlayerId:发件人玩家Id,
                SendPlayerName:发件玩家名,
                Type:消息类型:1好友申请;2好友留言
                Content:邮件内容,
                SendTime:发件时间
            }
        -- ]]
        if emailData.Type == 1 then
            local function deleteFriendReply()
                if not tolua.isnull(optionBtns[1]) then
                    optionBtns[1]:getParent():removeFromParent(true)
                end
                for k, v in ipairs(self.mEmailData[tag].data) do
                    if v.SendPlayerId == emailData.SendPlayerId and
                            v.SendTime == emailData.SendTime then
                        -- 删除已处理的好友请求并重新加载界面
                        table.remove(self.mEmailData[tag].data, k)
                        self.mTabCtrl:reloadPage()
                        break
                    end
                end
            end

            local function parese_error_code(status)
                local text
                if status == -12 then  -- 客户端数据错误
                    text = TR("已过期的请求")
                elseif status == -3006 then -- "不能添加自己为好友"
                elseif status == -3008 then -- "不能重复添加好友"
                elseif status == -3009 then -- "好友添加失败"
                elseif status == -3012 then -- "对方的好友数量已达到最大限制"
                elseif status == -3013 then -- "目标玩家不存在"
                end

                if text then
                    ui.showFlashView{parent = self, text = TR("已同意"), }
                end
            end

            -- "同意"
            newOptionButton(TR("同意"), function()
                self:requestFriendApplyReponse(emailData.SendPlayerId, true, function(status)
                    if status == 0 then
                        ui.showFlashView{parent = self, text = TR("已同意"), }
                    else
                        parese_error_code(status)
                    end
                    deleteFriendReply()
                end)
            end)

            -- "拒绝"
            newOptionButton(TR("拒绝"), function()
                self:requestFriendApplyReponse(emailData.SendPlayerId, false, function(status)
                    if status == 0 then
                        ui.showFlashView{parent = self, text = TR("已拒绝"), }
                    else
                        parese_error_code(status)
                    end
                    deleteFriendReply()
                end)
            end)
        else
            newOptionButton(TR("详情"), function()
                -- 显示邮件详细内容
                self.mEmailHelper:showEmailDetails(emailData)
            end)
            -- "回复"
            newOptionButton(TR("回复"), function()
                self.mEmailHelper:textToPlayer(emailData.SendPlayerId)
            end)
        end
    elseif emailData.Type == self:getEmailType(EmailTag.eSystem) then
        local moduleName = {
            [ModuleSub.eBattleBoss]     = {
                text = TR("加好友"),
                action = function()
                    local function apply(playerId, message)
                        -- 请求函数
                        LoadingWait:begin(self)
                        HttpRequest("FriendMessage","FriendApply",{playerId, message}, function(ret)
                            -- 请求响应函数
                            LoadingWait:ends()
                            if ret and ret.Status == 0 then
                                ui.showFlashView{parent = self, text = TR("请求信息已成功发送")}
                            end
                        end)
                    end
                    local info = {
                        PlayerId    = emailData.SendPlayerId,
                    }
                    -- 显示请求消息页面
                    self:addChild(require("Friend.FriendMsgLayer").new(info, apply))
                end
            },
        }
        if emailData.SubModuleId == ModuleSub.eBattleBoss and emailData.IsFriend == 0 then
            newOptionButton(moduleName[emailData.SubModuleId].text, moduleName[emailData.SubModuleId].action)
        else
            newOptionButton(TR("详情"), function()
                -- 显示邮件详细内容
                self.mEmailHelper:showEmailDetails(emailData)
            end)

            if tag == EmailTag.eSystem then
                newOptionButton("Xóa", function()
                    self:requestDeleteSystemEmail({emailData.Id},function (  )
                        for i,v in ipairs(self.mEmailData[tag].data) do
                            if v.Id == emailData.Id then
                                table.remove(self.mEmailData[tag].data,i)
                                break
                            end
                        end
                        self.mTabCtrl:reloadPage()
                    end)
                end)
            end
        end
    elseif emailData.Type == self:getEmailType(EmailTag.eBattle) then
        if emailData.SubModuleId > 0 then
            local moduleName = {
                [ModuleSub.eChallengeGrab]  = {
                    text    = TR("去寻宝"),
                    action  = function()
                        ShowSubModule{
                            subModuleId = ModuleSub.eChallengeGrab
                        }
                    end
                },
                [ModuleSub.eChallengeArena] = {
                    text    = TR("去决斗"),
                    action  = function()
                        ShowSubModule{
                            subModuleId = ModuleSub.eChallengeArena
                        }
                    end
                },
                [ModuleSub.eGodDomain] = {
                    text    = TR("详 情"),
                    action  = function ( ... )
                        self.mEmailHelper:showEmailDetails(emailData)
                    end
                },
            }

            if moduleName[emailData.SubModuleId] then
                newOptionButton(moduleName[emailData.SubModuleId].text, moduleName[emailData.SubModuleId].action)
            end
        end
    elseif emailData.Type == SVipType then
        newOptionButton(TR("详情"), function()
                -- 显示邮件详细内容
            self.mEmailHelper:showEmailDetails(emailData)
        end)
    end

    return optionBtns
end

-- 获取Tab页对应的邮件Type
function EmailListLayer:getEmailType(tabTag)
    return EmailType[tabTag]
end

-- 刷新小红点
function EmailListLayer:refreshRedDot(tag)
    local dotBinding = {
        [EmailTag.eSystem]  = ModuleSub.eEmailSystem,
        [EmailTag.eFriends] = ModuleSub.eEmailFriend,
        [EmailTag.eBattle]  = ModuleSub.eEmailBattle,
    }

    local function refreshDotOnTag(tag)
        local cnt = NetworkResData:getRedDotInfoById(dotBinding[tag])
        if cnt == 1 then
            cnt = 0         -- 不确定数量，只显示红点
        elseif cnt < 0 then
            cnt = -cnt      -- 其绝对值表示数量
        else
            cnt = -1        -- 不显示
        end

        if not tolua.isnull(self.mTabCtrl) then
            self.mTabCtrl:setBubbleNumber(tag, cnt)
        end
    end

    if tag then
        refreshDotOnTag(tag)
    else
        table.foreach(dotBinding, function(k, _)
            refreshDotOnTag(k)
        end)
    end
end

--[[ 网络 ]]--

-- 请求邮件
--[[
-- PlayerEmail:GetEmailsByPage
-- Type:邮件类型 (全部:0,系统:1,战斗:2),
-- PageIndex:当前请求邮件页数,从0开始 (每点一次'更多邮件'增加1),
-- PageSize:每页显示数据条数 (如:默认10条)
-- ]]
function EmailListLayer:requestEmail(tabTag)
    local email = self.mEmailData[tabTag]

    local callBack = self.mDoLoadEmail
    if email.ends == true then
        return callBack and callBack()
    end

    local page = #email.data / self.mCntPerPage

    LoadingWait:begin(self)

    local function responseEmail(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            local function tryRefreshView()
                if not self.mOnEnterTransitionFinished then
                    self:runAction(cc.Sequence:create(
                        cc.DelayTime:create(0.1),
                        cc.CallFunc:create(tryRefreshView)
                    ))
                else
                    local newEmails = result.Value

                    -- 刷新小红点
                    self:refreshRedDot(tabTag)

                    -- 判断是否还有邮件
                    self.mEmailData[tabTag].ends = (#newEmails < self.mCntPerPage)

                    -- 保存新数据
                    for _, v in ipairs(newEmails) do
                        table.insert(self.mEmailData[tabTag].data, v)
                    end
                    
                    -- 全部邮件排序,贵宾邮件优先级最高
                    table.sort(self.mEmailData[EmailTag.eTotal].data or {},function ( l,r )
                        if l.Type == 4 or r.Type == 4 then
                            if l.Type ~= r.Type then
                                return l.Type == 4
                            else
                                return l.SendTime < r.SendTime
                            end
                        else
                            if l.Type ~= r.Type then
                                return l.Type < r.Type
                            else
                                return l.SendTime < r.SendTime
                            end
                        end
                    end)
                    local _ = callBack and callBack()
                end
            end
            tryRefreshView()
        end
    end

    if tabTag == EmailTag.eFriends then
        -- 请求好友申请和留言
        HttpRequest(
            "FriendMessage",
            "GetFriendMessageByPage",
            {page, self.mCntPerPage},
            responseEmail
        )
    else
        HttpRequest(
            "PlayerEmail",
            "GetEmailsByPage",
            {self:getEmailType(tabTag), page, self.mCntPerPage},
            responseEmail
        )
    end
end

-- 同意/拒绝好友申请
function EmailListLayer:requestFriendApplyReponse(PlayerId, isAgree, callBack)
    LoadingWait:begin(self)

    HttpRequest(
        "Friend",
        "FriendApplyResponse",
        {PlayerId, isAgree == true},
        function(result)
            LoadingWait:ends()
            if result then
                local _ = callBack and callBack(result.Status)
            end
        end
    )
end

--删除系统邮件
function EmailListLayer:requestDeleteSystemEmail( id,callBack )
    LoadingWait:begin(self)

    HttpRequest(
        "PlayerEmail",
        "DeleteEmail",
        {id},
        function(result)
            LoadingWait:ends()
            if result.Status == 0 then
                local _ = callBack and callBack(result.Value)
            end
        end
    )
end

return EmailListLayer
