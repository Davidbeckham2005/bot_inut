
--[[
    文件名：FriendScene.lua
	描述：好友系统
	创建人：shuaixitao
	创建时间：2014.04.29
-- ]]

local FriendScene = class("FriendScene", function()
    return ui.newScene("FriendScene")
end)


local FriendSceneTab = {
    eFriend    = 1,     -- 好友列表
    eRecommend = 2,     -- 推荐好友
    eDrawSTA   = 3,     -- 领取耐力
    eEnemy     = 4,     -- 黑名单
}


function FriendScene:ctor(params)
    -- self.mFriendList = {}
    -- self.mSTADataList = {}
    -- self.mRecommendList = {}
    
    self.mCurTab = FriendSceneTab.eFriend
    --- 剩余领取次数
    self.mSTADrawLeftCount = 0

    self:createUI(params)
end

-- 获取人物形象名称
function FriendScene:getFigureName(headImageId, fashionModelId)
    local heroModel = HeroModel.items[headImageId]
    local figureName = heroModel.largePic
    if heroModel.specialType == 255 then  -- 主角
        if fashionModelId and FashionModel.items[fashionModelId] then
            figureName = FashionModel.items[fashionModelId].actionPic
        end
    end
    return figureName
end

function FriendScene:createUI(params)
    --- 好友数量上限（支持无上限等级 > 120）
    local playerInfo = NetworkResData:getPlayerInfo() or {}
    local playerLv = tonumber(playerInfo.Lv) or 1
    local lvCfg = PlayerLvRelation.items[playerLv]
    if not lvCfg then
        local maxLv = table.max and table.max(PlayerLvRelation.items) or 120
        lvCfg = PlayerLvRelation.items[maxLv] or PlayerLvRelation.items[120]
    end
    self.mMaxFriendCount = (lvCfg and lvCfg.friendMax) or 100

    --- 背景图
    local bgLayer = require("Common.CommonBgLayer").new({
        bgSprite        = "c_25.jpg",
        title           = "hy_7.png",
        closeBtnImage   = "c_15.png",
        useBgAsParent   = true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        -- 关闭按钮执行不同的操作
        returnAction    = function()
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    })
    self:addChild(bgLayer)

    self.mParentLayer = bgLayer:getBackgroundSprite()
    self.mParentSize = self.mParentLayer:getContentSize()
    self.mLableDiamondNum =  bgLayer.mPlayerAttrNodes[ResourcetypeSub.eDiamond].label
    self.mLabelGoldNum = bgLayer.mPlayerAttrNodes[ResourcetypeSub.eGold].label

    --- 好友数量信息
    self.mFriendCountLabel = ui.newLabel({
        text   = string.format(TR("好友数量:%d/%d"), 0, self.mMaxFriendCount),
        x      = 800,
        y      = 545,
        font   = _FONT_DEFAULT,
        size   = 24,
        color  = ColorList.ccBlack,
        align  = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(self.mFriendCountLabel)

    self.mBtnBatchSendSTA = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("一键赠送"),
        position    = cc.p(980, 551),
        clickAction = function()
            local canSend = false
            for _, v in pairs(self.mFriendList or {}) do
                if v.CanSendSTA == true then
                    canSend = true
                end
            end
            if canSend == false then
                return ui.showFlashView{parent = self, text = TR("没有可赠送的玩家")}
            end
            self:requestBatchSendSTA()
        end
    })
    self.mParentLayer:addChild(self.mBtnBatchSendSTA, 16)

    --
    self.mTableViewBkg = cc.Sprite:create("hy_6.jpg")
    self.mTableViewBkg:setPosition(cc.p(CONFIG_SCREEN_WIDTH /2, 264))
    self.mParentLayer:addChild(self.mTableViewBkg)

    self.mBkgDrawSat = cc.Sprite:create("c_20.png")
    self.mBkgDrawSat:setPosition(cc.p(CONFIG_SCREEN_WIDTH / 2, 42))
    self.mParentLayer:addChild(self.mBkgDrawSat)

    --- 搜索
    self.mButtonSearchFriend = ui.newButton({
    normalImage = "c_8.png",
    text        = TR("搜索"),
    position    = cc.p(960, 551),
    clickAction = function()
        local name = self.mFindFriendEditBox:getText()
        if name == "" then
            self:requestRecommendFriend(function()
                self.mTabCtrl:reloadPage()
            end)
        else
            self:requestSearchFriend(name, function()
                self.mTabCtrl:reloadPage()
            end)
        end
    end
    })
    self.mButtonSearchFriend:setVisible(false)
    self.mParentLayer:addChild(self.mButtonSearchFriend)

    ---- 剩余领取次数
    self.mDrawCountLabel = ui.newLabel({
        text       = string.format(TR("今日剩余领取次数:%d"), 0),
        x          = 80,
        y          = 12,
        font       = _FONT_DEFAULT,
        size       = 20,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
        color      = ColorList.ccWhite,
        needShadow = true,
    })
    self.mBkgDrawSat:setVisible(false)
    self.mBkgDrawSat:addChild(self.mDrawCountLabel)

    --- 领取
    self.mButtonDrawSAT = ui.newButton({
        normalImage = "c_7.png",
        position    = cc.p(730, 42),
        text        = TR("领取并回赠"),
        clickAction = function()
            self:requestBatchReceiveAndSendSTA(function()
                self:requestSTAList(function()
                    self.mTabCtrl:reloadPage()
                end)
            end)
        end
    })
    self.mButtonDrawSAT:setVisible(false)
    self.mParentLayer:addChild(self.mButtonDrawSAT)

    --- 全部结交
    self.mBtnConsortAll = ui.newButton({
        normalImage = "c_7.png",
        position    = cc.p(400, 45),
        text        = TR("全部结交"),
        clickAction = function()
            self:requestAllMakeFriend()
        end
    })
    self.mBtnConsortAll:setVisible(false)
    self.mParentLayer:addChild(self.mBtnConsortAll)

    --- 换一批
    self.mBtnChangeOther = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("更换一批"),
        position    = cc.p(760, 45),
        clickAction = function()
            self:requestRecommendFriend(function()
                self.mTabCtrl:reloadPage()
                self:refreshView()
            end)
        end
    })
    self.mBtnChangeOther:setVisible(false)
    self.mParentLayer:addChild(self.mBtnChangeOther)

    ------------------------------------------------------
    -- 创建TabView:
    local viewSize = cc.size(1113, 508)

    local function tabCellHandler(parent, tag)
        local function refresh(data, createItemProc)
            self:setCurTab(tag)

            local sliderView = self:createSliderView(data, createItemProc)
            sliderView:setAnchorPoint(cc.p(0, 0))
            sliderView:setPosition(cc.p(2, 60))
            parent:addChild(sliderView)
        end

        if tag == FriendSceneTab.eFriend then
            local func = function ( ... )
                local tempTab = {}
                if NetworkResData:getPlayerInfo().SvipState > 0 then
                    --贵宾 添加客服的显示
                    table.insert(tempTab,{
                        Lv = 60,
                        HeadImageId = 12010006,
                        IsActive = true,
                        FAP = 888888,
                        PlayerId = EMPTY_ENTITY_ID,
                        CanSendSTA = false,
                        Name = "Hỗ trợ viên",
                        FashionModelId = 0,
                        IsQQService = true,
                    })
                    for i,v in ipairs(self.mFriendList) do
                        table.insert(tempTab,v)
                    end
                else
                    tempTab = self.mFriendList
                end
                refresh(tempTab, handler(self, self.createFriendListItem))
            end
            
            if self.mFriendList then
                local _ = func and func()
            else
                self:requestFriendList(function()
                    local _ = func and func()
                end)
            end
        elseif tag == FriendSceneTab.eRecommend then
            if self.mRecommendList then
                refresh(self.mRecommendList, handler(self, self.createRecommendItem))
            else
                self:requestRecommendFriend(function()
                    refresh(self.mRecommendList, handler(self, self.createRecommendItem))
                end)
            end
        elseif tag == FriendSceneTab.eDrawSTA then
            if self.mSTADataList and #self.mSTADataList > 0 then
                refresh(self.mSTADataList, handler(self, self.createDrawSTACell))
            else
                self:requestSTAList(function()
                    refresh(self.mSTADataList, handler(self, self.createDrawSTACell))
                end)
            end
        elseif tag == FriendSceneTab.eEnemy then
            if self.mEnemyList then
                refresh(self.mEnemyList,handler(self,self.createEnemyCell))
            else
                self:requestEnemyList(function ( ... )
                    refresh(self.mEnemyList,handler(self,self.createEnemyCell))
                end)
            end
        end
    end

    local function tabChangedHandler(to, from)
        --self:setCurTab(to)
    end

    self.mTabCtrl = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = viewSize,
        tabAlign       = 4,             -- 按钮左对齐
        default        = self.mCurTab, -- 默认选中页
        cellHandler    = tabCellHandler,
        changedHandler = tabChangedHandler,
        tabList        = {
            [FriendSceneTab.eFriend] = {
                tag = FriendSceneTab.eFriend,
                text = TR("好友列表"),
            },
            [FriendSceneTab.eRecommend] = {
                tag = FriendSceneTab.eRecommend,
                text = TR("推荐好友"),
            },
            [FriendSceneTab.eDrawSTA] = {
                tag = FriendSceneTab.eDrawSTA,
                text = TR("领取耐力"),
            },
            [FriendSceneTab.eEnemy] = {
                tag = FriendSceneTab.eEnemy,
                text = TR("黑名单"),
            }
        },
    })

    self.mTabCtrl:setAnchorPoint(cc.p(0, 0))
    self.mTabCtrl:setPosition(10, 10)
    self.mParentLayer:addChild(self.mTabCtrl)
end

function FriendScene:createSliderView(data, createItemProc)
    local sliderView = require("Common.SliderTableView").new({
        width           = 1113,
        height          = 442,
        isVertical      = false,
        selectIndex     = 1,
        selItemOnMiddle = false,
        itemCountOfSlider = function(sliderView)
            return #data
        end,
        itemSizeOfSlider = function(sliderView)
            return 277, 442
        end,
        sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
            if (itemNode) then
                createItemProc(sliderView, itemNode, data[index + 1])
            end
        end,
        selectItemChanged = function(sliderView, selectIndex)

        end,
    })
    return sliderView
end

function FriendScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self:requestFriendList()
    end
end


function FriendScene:setCurTab(tag)
    self.mCurTab = tag

    local isFriend    = (tag == FriendSceneTab.eFriend)
    local isRecommend = (tag == FriendSceneTab.eRecommend)
    local isDrawSTA   = (tag == FriendSceneTab.eDrawSTA)

    -- 一键赠送只在好友列表页面显示
    self.mBtnBatchSendSTA:setVisible(isFriend)

    -- 领取耐力
    self.mBkgDrawSat:setVisible(isDrawSTA)

    -- (推荐好友列表)
    self.mBtnChangeOther:setVisible(isRecommend)         -- 换一批
    self.mButtonSearchFriend:setVisible(isRecommend)     -- 搜索
    self.mBtnConsortAll:setVisible(isRecommend)          -- 全部结交

    if isRecommend then
        if tolua.isnull(self.mFindFriendEditBox) then
            self.mFindFriendEditBox = ui.newEditBox({
                image    = "hy_1.png",
                size     = cc.size(249, 39),
                x        = 760,
                y        = 545,
                listener = function() end
            })
            self.mFindFriendEditBox:setPlaceHolder(TR("玩家名称"))
            self.mParentLayer:addChild(self.mFindFriendEditBox)
        end
    else
        if not tolua.isnull(self.mFindFriendEditBox) then
            self.mFindFriendEditBox:removeFromParent()
        end
    end

    -- 推荐好友页面不显示数量
    self.mFriendCountLabel:setVisible(not isRecommend)

    self:refreshView()
end

function FriendScene:refreshView()
    -- 小红点
    self:refreshRedDot()

    -- 剩余领取次数
    self.mDrawCountLabel:setString(string.format(TR("今日剩余领取次数:%d"), self.mSTADrawLeftCount))
    -- 一键领取
    self.mButtonDrawSAT:setVisible(self.mCurTab == FriendSceneTab.eDrawSTA
        and self.mSTADataList and table.maxn(self.mSTADataList) > 0 or false)

    -- 全部结交
    self.mBtnConsortAll:setVisible(self.mCurTab == FriendSceneTab.eRecommend
        and self.mRecommendList and table.maxn(self.mRecommendList) > 0 or false)

    -- 好友数量
    self.mFriendCountLabel:setString(string.format(TR("好友数量:%d/%d"), table.maxn(self.mFriendList or {}), self.mMaxFriendCount))
end

function FriendScene:refreshRedDot()
    if not self.mTabCtrl then
        return
    end

    local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eFriendRewardSTA)
    local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eFriendRewardSTA)
    isDotVisible= isOpen and (tempCount == -1 or tempCount > 0)
    self.mTabCtrl:setBubbleNumber(FriendSceneTab.eDrawSTA, isDotVisible and 0 or -1)
end

-- 创建好友列表内容
function FriendScene:createFriendListItem(sliderview, parent, data)
    if not data then
        return
    end

    local lvItem = ccui.Widget:create()
    lvItem:setContentSize(parent:getContentSize())
    parent:addChild(lvItem)

    local friend = data
    local heroNode = cc.Node:create()
    heroNode.figure = figure.createFigure({
        figureName = self:getFigureName(friend.HeadImageId, friend.FashionModelId),
        parent      = heroNode,
        scale       = 0.6,
        position    = cc.p(0, 0),
    })
    heroNode:setPosition(277/2, 60)
    heroNode:setLocalZOrder(0)
    lvItem:addChild(heroNode)

    --- 学员等级和名字
    local lblStudentLv = ui.newLabel({
        text       = string.format("%d %s", friend.Lv, friend.Name),
        x          = 150,
        y          = 375,
        size       = 26,
        needShadow = true,
        color      = ColorList.ccWhite,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER
    })
    lvItem:addChild(lblStudentLv)

    ---- 玩家战斗力
    local lblFriendFAP = ui.newLabel({
        text       = string.format(TR("战斗力: %d"), friend.FAP),
        x          = 150,
        y          = 340,
        font       = _FONT_DEFAULT,
        size       = 24,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
        needShadow = true,
        color      = ColorList.ccGold,
    })
    lvItem:addChild(lblFriendFAP)

    if data.IsQQService then
        local btnContact = ui.newButton({
            normalImage = "c_8.png",
            position    = cc.p(155, 27),
            text        = TR("会员贵宾"),
            clickAction = function()
                self:addChild(require("Friend.VipEmailLayer").new())
            end
        })
        lvItem:addChild(btnContact)
        return
    end

    --- 交流
    local btnContact = ui.newButton({
        normalImage = "c_8.png",
        position    = cc.p(215, 27),
        text        = TR("交流"),
        clickAction = function()
            self:addChild(require("Friend.ContactLayer").new(self, friend, function()
                -- 请求删除
                self:requestRemoveFriend(friend.PlayerId, function()
                    for i, v in ipairs(self.mFriendList) do
                        if v == data then
                            table.remove(self.mFriendList, i)
                            break
                        end
                    end
                    self:refreshView()
                    -- 删除后回调
                    sliderview:reloadData()
                end)
            end))
        end
    })
    lvItem:addChild(btnContact)

    local btnImage = "c_8.png"
    local btnText = ""
    if friend.CanSendSTA == false then
        btnImage = "c_8.png"
        btnText = TR("已赠送")
    end

    --- 赠送耐力
    local btnSendSTA
    btnSendSTA = ui.newButton({
        normalImage = btnImage,
        position    = cc.p(95, 27),
        text        = btnText,
        clickAction = function()
            if friend.CanSendSTA == false then
                return
            end
            self:requeseSendSTAProps(friend.PlayerId, function()
                friend.CanSendSTA = false
                btnSendSTA:setTitleText(TR("已赠送"))

                if btnSendSTA.sendSTATitle then
                    btnSendSTA.sendSTATitle:removeFromParent()
                    btnSendSTA.sendSTATitle = nil
                end
            end)
        end
    })
    lvItem:addChild(btnSendSTA)

    if friend.CanSendSTA == true then
        local sendSTATitle =  cc.Node:create()
        btnSendSTA:addChild(sendSTATitle)
        btnSendSTA.sendSTATitle = sendSTATitle

        local lblDonate = ui.newLabel({
            text         = TR("送"),
            x            = 30,
            y            = 32,
            font         = _FONT_DEFAULT,
            size         = 20,
            needOutLine  = true,
            color        = ColorList.ccGold,
            outlineColor = ColorList.ccOutline,
            align        = ui.TEXT_ALIGN_LEFT,
            valign       = ui.TEXT_ALIGN_CENTER
        })
        sendSTATitle:addChild(lblDonate)

        local iconSTA = cc.Sprite:create("dj_30008.png")
        iconSTA:setPosition(cc.p(70, 32))
        iconSTA:setScale(iconSTA:getScale() * 0.68)
        sendSTATitle:addChild(iconSTA)
    end
end

--- 创建 推荐好友 列表
function FriendScene:createRecommendItem(sliderView, parent, data)
    local lvItem = ccui.Widget:create()
    lvItem:setContentSize(parent:getContentSize())
    parent:addChild(lvItem)

    local friend = data
    local heroNode = cc.Node:create()
    heroNode.figure = figure.createFigure({
        figureName = self:getFigureName(friend.HeadImageId, friend.FashionModelId),
        parent      = heroNode,
        position    = cc.p(0, 0),
        scale       = 0.6,
    })

    heroNode:setPosition(277/2, 60)
    lvItem:addChild(heroNode)

    --- 玩家等级和名称
    local lblStudentLv = ui.newLabel({
        text       = string.format("%d %s" , friend.Lv, friend.Name),
        x          = 155,
        y          = 375,
        size       = 26,
        needShadow = true,
        color      = ColorList.ccWhite,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblStudentLv)

    ---- 玩家战斗力
    local lblFriendFAP = ui.newLabel({
        text       = string.format(TR("战斗力: %d"), friend.FAP),
        x          = 155,
        y          = 340,
        size       = 24,
        needShadow = true,
        color      = ColorList.ccGold,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblFriendFAP)

    local consortIcon = cc.Sprite:create("hy_2.png")
    consortIcon:setPosition(cc.p(245, 260))
    lvItem:addChild(consortIcon)
    --- 结交
    local btnConsort = ui.newButton({
        normalImage  = "hy_3.png",
        position     = cc.p(46.5, 56.5),
        clickAction  = function()
            self:addChild(require("Friend.FriendMsgLayer").new(friend, handler(self, self.requestMakeFriend)))
        end
    })
    consortIcon:addChild(btnConsort)
end

--- 创建 领取耐力Cell
function FriendScene:createDrawSTACell(sliderView, parent, data)
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(parent:getContentSize())
    parent:addChild(lvItem)

    local friend = data
    local heroNode = cc.Node:create()
    heroNode.figure = figure.createFigure({
        figureName = self:getFigureName(friend.HeadImageId, friend.FashionModelId),
        parent      = heroNode,
        position    = cc.p(0, 0),
        scale       = 0.6,
    })
    heroNode:setPosition(277/2, 70)
    heroNode:setZOrder(0)
    lvItem:addChild(heroNode)

    --- 玩家等级
    local lblStudentLv = ui.newLabel({
        text       = string.format("%d %s", friend.Lv, friend.PlayerName),
        x          = 150,
        y          = 375,
        size       = 26,
        needShadow = true,
        color      = ColorList.ccWhite,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblStudentLv)

    ---- 玩家战斗力
    local lblFriendFAP = ui.newLabel({
        text       = string.format(TR("战力: %d"), friend.FAP),
        x          = 150,
        y          = 340,
        font       = _FONT_DEFAULT,
        size       = 24,
        color      = ColorList.ccGold,
        needShadow = true,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblFriendFAP)

    --- 领取
    local drawSTABtn = ui.newButton({
        normalImage  = "c_8.png",
        position     = cc.p(150, 27),
        text         = TR("领取"),
        fontSize     = 24,
        textColor    = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction  = function()
            self:requestDrawSTA(friend.PlayerId, function()
                -- 领取后删除数据
                for i, v in ipairs(self.mSTADataList) do
                    if v == data then
                        table.remove(self.mSTADataList, i)
                        break
                    end
                end
                self:refreshView()
                sliderView:reloadData()
            end)
        end
    })
    lvItem:addChild(drawSTABtn)
end

function FriendScene:createEnemyCell( sliderView, parent, data )
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(parent:getContentSize())
    parent:addChild(lvItem)

    local friend = data
    local heroNode = cc.Node:create()
    heroNode.figure = figure.createFigure({
        figureName = self:getFigureName(friend.HeadImageId, friend.FashionModelId),
        parent      = heroNode,
        position    = cc.p(0, 0),
        scale       = 0.6,
    })
    heroNode:setPosition(277/2, 70)
    heroNode:setZOrder(0)
    lvItem:addChild(heroNode)

    --- 玩家等级
    local lblStudentLv = ui.newLabel({
        text       = string.format("%d %s", friend.Lv, friend.Name),
        x          = 150,
        y          = 375,
        size       = 26,
        needShadow = true,
        color      = ColorList.ccWhite,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblStudentLv)

    ---- 玩家战斗力
    local lblFriendFAP = ui.newLabel({
        text       = string.format(TR("战力: %d"), friend.FAP),
        x          = 150,
        y          = 340,
        font       = _FONT_DEFAULT,
        size       = 24,
        color      = ColorList.ccGold,
        needShadow = true,
        align      = ui.TEXT_ALIGN_CENTER,
        valign     = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(lblFriendFAP)

    local deleteEnemyBtn = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("恢复"),
        clickAction = function ( ... )
            self:requestDeleteEnemy(friend.PlayerId, function()
                -- 领取后删除数据
                for i, v in ipairs(self.mEnemyList) do
                    if v.PlayerId == friend.PlayerId then
                        table.remove(self.mEnemyList, i)
                        break
                    end
                end
                self:refreshView()
                sliderView:reloadData()
            end)
        end
    })
    deleteEnemyBtn:setPosition(cc.p(150, 27))
    lvItem:addChild(deleteEnemyBtn)
end


----------------当耐力足够的时候弹出跳转框-------------黄涛

function FriendScene:createSTABox()
        local tempLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            closeBtnImage = "c_15.png",
            title = TR("提示"),
            middleBtnTitle = TR("关闭"),
            DIYUiCallback = function(target,BgSprite,mBgSize)  -- DIY 函数
            --- 玩家等级
                local lblStudentLv = ui.newLabel({
                    text = TR("你的耐力值已达到上限了，\n让我们先去使用了再来领取吧"),
                    size = 24,
                    color = ColorList.ccBlack,
                    align = ui.TEXT_ALIGN_CENTER,
                    valign = ui.TEXT_ALIGN_CENTER
                })
                lblStudentLv:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.65))
                BgSprite:addChild(lblStudentLv)

                local buttonInfor = {
                    {
                        normalImage   = "c_110.png",
                        position = cc.p(mBgSize.width * 0.25, mBgSize.height * 0.45),
                        clickAction = function()
                            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeArena)
                            if not isOpen then
                                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                                return
                            end
                            game.replaceScene(require("Challenge.ArenaPVP.ArenaHomeScene").new(), "CCtransitionCrossFade", 0.0)
                        end
                    },
                    {
                        normalImage   = "c_108.png",
                        position = cc.p(mBgSize.width * 0.5, mBgSize.height * 0.45),
                        clickAction = function()
                            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab)
                            if not isOpen then
                                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                                return
                            end
                            game.replaceScene(require("Grab.GrabTreasureScene").new(), "CCtransitionCrossFade", 0.0);
                        end
                    },
                    {
                        normalImage   = "c_120.png",
                        position = cc.p(mBgSize.width * 0.75, mBgSize.height * 0.45),
                        clickAction = function()
                            print("按下斗武大会按钮")
                            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeWrestle)
                            if not isOpen then
                                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                                return
                            end
                            require("Challenge.WrestlePVP.WrestleRaceScene"):popup()
                        end
                    }
                }
                for i, var in ipairs(buttonInfor) do
                    local pButton = ui.newButton(var)
                    BgSprite:addChild(pButton)
                end

            end
        })
        cc.Director:getInstance():getRunningScene():addChild(tempLayer)
end

-----------------网络请求和响应--------------
--- 获取玩家好友列表
function FriendScene:requestFriendList(callback)
    LoadingWait:begin(self)
    HttpRequest("Friend", "GetFriendList", nil, function(response)
        self:responseFriendList(response, callback)
    end)
end

function FriendScene:responseFriendList(response, callback)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mFriendList = response.Value

        local function tryRefreshView()
            if not self.mOnEnterTransitionFinished then
                self:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.1),
                    cc.CallFunc:create(tryRefreshView)
                ))
            else
                local _ = callback and callback()
            end
        end

        tryRefreshView()
    end
end

--- 赠送耐力接口
function FriendScene:requeseSendSTAProps(playerID, callback)
    LoadingWait:begin(self)
    HttpRequest("FriendMessage", "SendFriendSTA", {playerID}, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            ui.showFlashView({parent = self, text = TR("赠送好友耐力成功")})
            local _ = callback and callback()
        end
    end)
end

--- 获取推荐好友列表
function FriendScene:requestRecommendFriend(callback)
    --[[@参数顺序说明:
    --   Int32:需要获取推荐好友的数量
     ]]
    LoadingWait:begin(self)
    HttpRequest("Friend", "GetRecommendFriendList", {10}, function(ret)
        self:responseRecommendFriend(ret, callback)
    end)
end
function FriendScene:responseRecommendFriend(ret, callback)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        self.mRecommendList = ret.Value or {}

        local _ = callback and callback()
    end
end

--- 获取可取耐力列表
function FriendScene:requestSTAList(callback)
    LoadingWait:begin(self)
    HttpRequest("FriendMessage", "GetFriendSTAMessages", {}, function(ret)
        self:responseDrawSTAFromFriend(ret, callback)
    end)
end
function FriendScene:responseDrawSTAFromFriend(response, callback)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mSTADataList = response.Value.STAData or {}
        self.mSTADrawLeftCount = response.Value.STADrawLeftCount or 0

        local _ = callback and callback()
    end
end

--- 按玩家昵称搜索
function FriendScene:requestSearchFriend(name, callback)
    --[[@参数顺序说明:
    --   String:玩家名称
     ]]
    LoadingWait:begin(self)
    HttpRequest("Friend","PlayerSearch", {name}, function(ret)
        self:responseSearchFriend(ret, callback)
    end)
end

function FriendScene:responseSearchFriend(response, callback)
    self.mFindFriendEditBox:setText("")

    LoadingWait:ends()
    if response and response.Status == 0 then
        if table.maxn(response.Value) == 0 then
            ui.showFlashView({parent = self, text = TR("没有找到该玩家")})
            return
        end
        self.mRecommendList = response.Value

        local _ = callback and callback()
    end
end

--- 联络玩家(向好友发消息)
function FriendScene:requestSendMessage(playerId)
    --[[@参数顺序说明:
    --   SGuid:接收留言玩家的PlayerId
         String:留言
     ]]
    LoadingWait:begin(self)
    HttpRequest("FriendMessage","SendFriendMessage",{playerId, "Xin chào!"},handler(self, self.responseSendMessage))
end

function FriendScene:responseSendMessage(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, text = TR("消息发送成功")})
    end
end

--- 删除好友
function FriendScene:requestRemoveFriend(id, callback)
    --[[@参数顺序说明:
   --   Guid:被删除玩家的PlayerId
    ]]
    LoadingWait:begin(self)
    HttpRequest("Friend", "DeleteFriend", {id}, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            ui.showFlashView({parent = self, text = TR("删除好友成功")})
            local _ = callback and callback()
        end
    end)
end

--- 结交好友
function FriendScene:requestMakeFriend(friendId, message)
    --[[@参数顺序说明:
   --   Guid:玩家的PlayerId
        String:留言
    ]]
    LoadingWait:begin(self)
    HttpRequest("FriendMessage","FriendApply",{friendId, message},handler(self, self.responseMakeFriend))
end
function FriendScene:responseMakeFriend(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, text = TR("请求信息已成功发送")})
    end
end

--- 批量结交好友申请
function FriendScene:requestAllMakeFriend()
    --[[@参数顺序说明:
  --   Guid[]: [...] (申请好友的PlayerId数组)
   ]]
    LoadingWait:begin(self)
    local friendList = {}
    for i = 1, table.maxn(self.mRecommendList) do
        table.insert(friendList, self.mRecommendList[i].PlayerId)
    end
    HttpRequest("FriendMessage","BatchFriendApply", {friendList}, handler(self, self.responseAllMakeFriend))
end
function FriendScene:responseAllMakeFriend(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, text = TR("请求信息已成功发送")})
    end
end

--- 领取单个好友赠送的耐力丹
function FriendScene:requestDrawSTA(playerId, callback)
    if NetworkResData:getPlayerInfo(false).STA >= NetworkResData:getPlayerInfo(false).STAMaxNum then
        self:createSTABox()
        return
    end
    --[[@参数顺序说明:
  --   Guid:好友玩家的PlayerId
   ]]
    LoadingWait:begin(self)
    HttpRequest("FriendMessage", "ReceiveFriendSTA", {playerId}, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            ui.showFlashView({parent = self, image = nil, text = TR("领取耐力成功")})
            local _ = callback and callback()
        end
    end)
end

--- 批量领取耐力并回赠耐力
function FriendScene:requestBatchReceiveAndSendSTA(callback)
    if NetworkResData:getPlayerInfo(false).STA >= NetworkResData:getPlayerInfo(false).STAMaxNum then
        self:createSTABox()
        return
    end

    LoadingWait:begin(self)
    HttpRequest("FriendMessage", "BatchReceiveAndSendSTA", {}, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            ui.showFlashView({parent = self, text = TR("领取耐力成功")})
            self.mSTADataList = {}
            local _ = callback and callback()
        end
    end)
end


function FriendScene:requestBatchSendSTA()
    LoadingWait:begin(self)
    HttpRequest("FriendMessage","BatchSendFriendSTA", {}, handler(self, self.responseBatchSendSTA))
end

function FriendScene:responseBatchSendSTA(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, image = nil, text = TR("一键赠送成功")})
        for _, v in pairs(self.mFriendList) do
            v.CanSendSTA = false
        end
        self.mTabCtrl:reloadPage()
    end
end

-- 获取黑名单
function FriendScene:requestEnemyList( callback )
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

-- 把某个玩家从黑名单移除
function FriendScene:requestDeleteEnemy( playerId,callback )
    LoadingWait:begin(self)
    HttpRequest("Enemy","DeleteEnemy",{playerId},function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            if callback then
                callback()
            end
        end
    end)
end

return FriendScene
