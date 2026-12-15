--[[
    文件名：GuildApplyLayer
	描述：  公会申请/公会排行页面
	创建人：yangke (大)
	创建时间：2014.10.08
-- ]]

local Ctrl = require("Common.Ctrl")
local TimeTick = require("Common.TimeTickCache")
local scheduler = cc.Director:getInstance():getScheduler()

local rankFunction = "GetGuildRankListForWeek"
local rankValue = "GuildRankInfoForWeek"

--[[
-- [rankOnly]:      为true时显示公会排行
-- ]]
local GuildApplyLayer = class("GuildApplyLayer", function(rankOnly)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title = rankOnly == true and TR("公会排行") or TR("公会申请"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end,
        isEnterAction = true,
        enterActionFunc = function (self)
            if self.onEnterTransitionFinish then
                self:onEnterTransitionFinish()
            end
        end
    })
end)

function GuildApplyLayer:ctor(rankOnly)
    Ctrl.setNodeEventEnabled(self, true)

    self.mIsRankOnly = rankOnly
    self.mItemBgImage = "c_81.png"

    -- init
    self.mListData = {}     -- 保存每页数据
    self.mApplyList = {}    -- 保存已请求列表
    self.mApplyiedNum = 0   -- 已申请的公会数量
    self.mCDTimeCount = -1

    self.mIgnoreFullGuild = false -- 屏蔽满员公会

    if rankOnly == true then
        self.requestPageContext = self.requestGuildRankList
    else
        self.requestPageContext = self.requestGuildList
    end

    -- UI
    self:createUI()
end

function GuildApplyLayer:onExit()
    Ctrl.setNodeEventEnabled(self, false)
    self:killTimer()
end

function GuildApplyLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        if not self.mIsRankOnly then
            local cdTime = TimeTick:getTick("GuildApplyLayer.mCDTimeCount")
            if cdTime > 0 then
                self.mCDTimeCount = cdTime
                self.mCDTimeLabel:setString(formatTimeEx(self.mCDTimeCount))
                self:setTimer()
            end
        end

        -- request
        self.mCurrentPageIdx = 0
        self:requestPageContext(0)

        -- 执行该页面当前的新手引导
        self:executeGuide()
    end
end

function GuildApplyLayer:createUI()
    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 100)
    self.mBgSprite:addChild(tmpSprite)

    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    -- 创建列表
    self.mListView = self:createGuildList()
    self.mListView:setAnchorPoint(cc.p(0.5, 0))
    self.mListView:setPosition(self.mBgSize.width / 2, 45)
    self.mBgSprite:addChild(self.mListView)

    self.mEmptyTip =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("暂无公会\n创建属于您的公会吧"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    self.mEmptyTip:setPosition(self.mBgSize.width / 2, 250)
    self.mEmptyTip:setVisible(false)
    self.mBgSprite:addChild(self.mEmptyTip)

    if not self.mIsRankOnly then
        require("Config.GuildConfig")
        -- 提示
        local text = string.format(TR("只能同时申请{6c0101}%d%s个公会"),
            GuildConfig.items[1].applyNumMax, ColorList.black)
        local tipLabel = ui.newLabel{
            text    = text,
            x       = self.mBgSize.width / 2,
            y       = self.mBgSize.height - 140,
            size    = 26,
            color   = ColorList.ccBlack,
        }
        self.mBgSprite:addChild(tipLabel)

        -- 箭头
        self.mArrowSprite = cc.Sprite:create("c_35.png")
        self.mArrowSprite:setPosition(self.mBgSize.width / 2, 100)
        local moveDown = cc.MoveBy:create(0.4, cc.p(0, -10))
        local moveUp = cc.MoveBy:create(0.4, cc.p(0, 10))
        self.mArrowSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(moveDown, moveUp)))
        self.mBgSprite:addChild(self.mArrowSprite)

        -- 创建按钮
        local btnCreate = ui.newButton{
            normalImage = "gh_90.png",
            position    = cc.p(300, self.mBgSize.height - 200),
            fontSize    = 30,
            outlineColor= ColorList.ccOutline,
            outlineSize = 1,
            clickAction = function()
                if self.mCDTimeCount > 0 then
                    -- 冷却中
                    return ui.showFlashView{parent = self, text = TR("冷却中")}
                end
                local layer = require("Guild.GuildCreateLayer").new(self)
                self:getParent():addChild(layer)
                self:setVisible(false)
            end,
        }
        self.mBgSprite:addChild(btnCreate)

        -- 编辑框
        local editBox = ui.newEditBox{
            image   = "gh_91.png",
            size    = Ctrl.getImageSize("gh_91.png"),
            x       = self.mBgSize.width / 2,
            y       = self.mBgSize.height - 200,
            listener= function(event, editbox)
                if event == "began" then
                    -- 开始输入
                elseif event == "changed" then
                    -- 输入框内容发生变化
                    local _text = editbox:getText()
                    local _trimed = string.trim(_text)
                    if _trimed ~= _text then
                        editbox:setText(_trimed)
                    end
                elseif event == "ended" then
                    -- 输入结束
                elseif event == "return" then
                    -- 从输入框返回
                end
            end,
        }
        editBox:setFontColor(ColorList.ccBlack)
        editBox:setAnchorPoint(cc.p(0.5, 0.5))
        editBox:setPlaceHolder(TR("请输入公会名称"))
        self.mBgSprite:addChild(editBox)

        -- 搜索按钮
        local btnSearch = ui.newButton{
            text        = TR("查找"),
            normalImage = "c_7.png",
            position    = cc.p(900, self.mBgSize.height - 215),
            fontSize    = 30,
            outlineColor= ColorList.ccOutline,
            outlineSize = 1,
            clickAction = function()
                local text = editBox:getText()
                self.mListData = {}     -- 清空数据
                self.mCurrentPageIdx = 0
                if string.len(text) > 0 then
                    self.requestPageContext = self.requestQueryGuild
                    self:requestQueryGuild(0, text)
                else
                    self.requestPageContext = self.requestGuildList
                    self:requestGuildList(0)
                end
            end,
        }
        self.mBgSprite:addChild(btnSearch)

        self.mCDTimeLabel = ui.newLabel{
            text    = "",
            font    = _FONT_DEFAULT,
            size    = 25,
            x       = self.mBgSize.width - 150,
            y       = self.mBgSize.height - 140,
            color   = cc.c3b(0xE7, 0x13, 0x12),
        }
        self.mBgSprite:addChild(self.mCDTimeLabel)

        --
        local checkbox = Ctrl.newToggleButton({
            selected   = false,
            tapHandler = function(sender, event)
                self.mListData = {}  -- 清空数据
                self.mIgnoreFullGuild = (event == "selected")
                self.requestPageContext = self.requestPageContext
                self:requestGuildList(0, event == "selected")
            end,
        })
        checkbox:setScale(0.8)
        checkbox:setPosition(840, self.mBgSize.height - 150)
        self.mBgSprite:addChild(checkbox)

        local tmpLabel = ui.newLabel{
            text  = TR("屏蔽满员公会"),
            color = ColorList.ccBlack,
            x     = 870,
            y     = self.mBgSize.height - 150,
        }
        tmpLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(tmpLabel)
    end
end

-- 创建列表
function GuildApplyLayer:createGuildList()
    local size = Ctrl.getImageSize(self.mItemBgImage)

    -- 如果是“公会排行”则listview要更高一些
    local apend = (self.mIsRankOnly == true) and 105 or -15
    local listSize = cc.size(size.width, size.height * 2 + apend)

    local list = ccui.ListView:create()
    list:setContentSize(listSize)
    list:setBounceEnabled(true)

    return list
end

-- 创建列表内申请项
function GuildApplyLayer:createApplyItem(info, repeated)
    local size = Ctrl.getImageSize(self.mItemBgImage)
    local item = ccui.Widget:create()
    item:setContentSize(size)

    local bgSprite = cc.Sprite:create(self.mItemBgImage)
    bgSprite:setPosition(size.width / 2, size.height / 2)
    item:addChild(bgSprite)

    local heightOfName = size.height - 75

    local offsetX = (self.mIsRankOnly == true) and 50 or 0

    -- 会长名底图
    local sprite = cc.Sprite:create("gh_2.png")
    sprite:setAnchorPoint(cc.p(0, 0.5))
    sprite:setPosition(210 + offsetX, heightOfName)
    item:addChild(sprite)

    -- 等级底图
    local sprite = cc.Sprite:create("dz_4.png")
    sprite:setAnchorPoint(cc.p(0, 0.5))
    sprite:setPosition(470 + offsetX, heightOfName)
    item:addChild(sprite)

    -- 会员数底图
    local sprite = cc.Sprite:create("dz_4.png")
    sprite:setAnchorPoint(cc.p(0, 0.5))
    sprite:setPosition(650 + offsetX, heightOfName)
    item:addChild(sprite)

    -- 排名底图
    local sprite = cc.Sprite:create("c_60.png")
    sprite:setPosition(cc.p(90 + offsetX, size.height / 2))
    sprite:setScale(0.8)
    item:addChild(sprite)

    require("Config.GuildLvRelation")

    local DeclarationStr = info["Declaration"]
    local len = string.utf8len(DeclarationStr)
    if len > 30 then
        DeclarationStr = string.utf8sub(DeclarationStr,1,30)
        DeclarationStr = DeclarationStr .."..."
    end
    
    local labelInfo = {
        {   -- 公会名
            text    = info["Name"],
            size    = 29,
            pos     = cc.p(size.width / 2, size.height - 35),
            color   = ColorList.ccGold,
            font         = _FONT_PANGWA,
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "总贡献"/"周贡献"
            text    = (self.mIsRankOnly == true) and TR("周资金:") or TR("总资金:"),
            size    = 24,
            pos     = cc.p(size.width / 2 + 200, size.height - 35),
            anchor  = cc.p(1, 0.5),
            color   = ColorList.ccBlack,
        },
        {   -- 贡献值
            text    = (self.mIsRankOnly == true) and info["GuildFundWeek"] or info["GuildFundTotal"],
            size    = 24,
            pos     = cc.p(size.width / 2 + 205, size.height - 35),
            anchor  = cc.p(0, 0.5),
            color   = ColorList.ccBlack,
        },
        {   -- "会长:"
            text    = TR("会长:"),
            pos     = cc.p(offsetX + 180, heightOfName),
            font    = _FONT_PANGWA,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "等级:"
            text    = TR("等级:"),
            pos     = cc.p(offsetX + 440, heightOfName),
            font    = _FONT_PANGWA,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "会员:"
            text    = TR("会员:"),
            pos     = cc.p(offsetX + 620, heightOfName),
            font    = _FONT_PANGWA,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "公会宣言:"
            text    = TR("公会宣言:"),
            pos     = cc.p(offsetX + 205, size.height - 100),
            font    = _FONT_PANGWA,
            anchor  = cc.p(0.5, 1),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- 公会宣言内容
            text    = DeclarationStr,--info["Declaration"],
            size    = 24,
            pos     = cc.p(offsetX + 265, size.height - 100),
            color   = ColorList.ccBlack,
            anchor  = cc.p(0, 1),
            valign  = ui.TEXT_VALIGN_TOP,
            -- 公会排行时 dimensions更宽一些
            dimensions= cc.size(480, 70),
        },
        {   -- 会长名
            text    = info["LeaderName"],
            pos     = cc.p(offsetX + 220, heightOfName),
            color   = ColorList.ccGold,
            anchor  = cc.p(0, 0.5),
        },
        {   -- 等级
            text    = info["Lv"],
            pos     = cc.p(offsetX + 480, heightOfName),
            color   = ColorList.ccGold,
            font    = _FONT_DEFAULT,
            anchor  = cc.p(0, 0.5),
        },
        {
            -- 成员数量
            text    = string.format("%s/%s", info["MemberCount"] or 0, (GuildLvRelation.items[info["Lv"]] or GuildLvRelation.items[#GuildLvRelation.items]).memberNumMax),
            pos     = cc.p(offsetX + 660, heightOfName),
            color   = ColorList.ccGold,
            font    = _FONT_DEFAULT,
            anchor  = cc.p(0, 0.5)
        },
        {   -- "排名"
            text    = TR("排名"),
            pos     = cc.p(offsetX + 75, size.height / 2 + 2),
            font    = _FONT_PANGWA,
            size    = 32,
            color   = ColorList.ccGold,
            anchor  = cc.p(0.5, 0),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- 排名
            text    = info["RandNum"],
            pos     = cc.p(offsetX + 75, size.height / 2 - 2),
            font    = _FONT_PANGWA,
            size    = 34,
            color   = ColorList.ccGold,
            anchor  = cc.p(0.5, 1),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
    }

    local labels = {}
    for i, v in ipairs(labelInfo) do
        v.x = v.pos.x
        v.y = v.pos.y
        v.pos = nil
        local label = ui.newLabel(v)
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end
        item:addChild(label)

        labels[i] = label
    end

    -- 是否免审批
    if info["IsAutoApply"] == 1 then
        -- 免审图案
        local sprite = cc.Sprite:create("gh_33.png")
        sprite:setPosition(size.width - 85, size.height - 45)
        item:addChild(sprite)
    end

    if not self.mIsRankOnly then
        -- 申请按钮
        local btnApply = ui.newButton{
            normalImage = repeated == true and "c_79.png" or "c_8.png",
            text        = repeated == true and TR("取消")
                        or (info["IsAutoApply"] == 1 and TR("加入") or TR("申请")),
            position    = cc.p(size.width - 85, size.height / 2),
            outlineColor= ColorList.ccOutline,
            clickAction = function()
                require("Config.GuildConfig")
                if repeated == true then
                    self:requestCancelApply(info.Id)
                else
                    if self.mCDTimeCount > 0 then
                        -- 冷却中
                        return ui.showFlashView{parent = self, text = TR("冷却中"),}
                    elseif self.mApplyiedNum >= GuildConfig.items[1].applyNumMax then
                        return ui.showFlashView{parent = self, text = TR("申请数量已到上限"),}
                    elseif info.FapLimit > 0 then
                        if NetworkResData:getPlayerInfo().FAP < info.FapLimit then
                            return ui.showFlashView{parent = self, text = string.format(TR("申请该公会要求战力达到:%s"), info.FapLimit) }
                        end
                    end
                    self:requestApplyGuild(info.Id)
                end
            end
        }
        bgSprite:addChild(btnApply)
    end
    return item
end

-- 创建列表内按钮项
-- isNext true:下一页 否则上一页
function GuildApplyLayer:createBtnItem(isNext)
    local size = Ctrl.getImageSize(self.mItemBgImage)

    local item = ccui.Widget:create()
    item:setContentSize(cc.size(size.width, 80))

    -- 按钮
    local btn = ui.newButton{
        normalImage = "gh_38.png",
        position    = cc.p(size.width / 2, 40),
        size        = cc.size(size.width - 200, 80),
        outlineColor= ColorList.ccOutline,
        clickAction = function()
            self:requestPageContext(self.mCurrentPageIdx + (isNext == true and 1 or -1))
        end
    }
    item:addChild(btn)

    local btnSize = cc.size(size.width - 200, 80)

    -- "下一页"/"上一页"
    local label = ui.newLabel{
        text    = (isNext == true and TR("下一页") or TR("上一页")),
        font    = _FONT_PANGWA,
        size    = 24,
        x       = btnSize.width / 2 + (isNext == true and -20 or 20),
        y       = btnSize.height / 2,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    }
    btn:addChild(label)

    -- >>符号 <<符号
    local sprite = cc.Sprite:create(isNext == true and "c_29.png" or "c_59.png")
    sprite:setScale(0.5)
    sprite:setPosition(btnSize.width / 2 + ((isNext == true) and 40 or -40), btnSize.height / 2)
    btn:addChild(sprite)

    local sprite = cc.Sprite:create(isNext == true and "c_29.png" or "c_59.png")
    sprite:setScale(0.5)
    sprite:setPosition(btnSize.width / 2 + ((isNext == true) and 60 or -60), btnSize.height / 2)
    btn:addChild(sprite)

    return item
end

-- SetTimer
function GuildApplyLayer:setTimer()
    if not self.mCDTimerHandler then
        -- 创建Timer
        self.mCDTimerHandler = scheduler:scheduleScriptFunc(function()
            self.mCDTimeCount = self.mCDTimeCount - 1   -- 计数减一

            if not tolua.isnull(self.mCDTimeLabel) then
                if self.mCDTimeCount > 0 then
                    self.mCDTimeLabel:setString(formatTimeEx(self.mCDTimeCount))
                else
                    self:killTimer()
                    self.mCDTimeLabel:setString("")
                end
            end
        end, 1.0, false)
    end
end

-- KillTimer
function GuildApplyLayer:killTimer()
    if self.mCDTimerHandler then
        scheduler:unscheduleScriptEntry(self.mCDTimerHandler)
        self.mCDTimerHandler = nil
    end
end

--[[-- * * * * * 网络 * * * * * --]]--

-- 请求可申请列表
function GuildApplyLayer:requestGuildList(pageIndex)
    if not self.mListData[pageIndex] then
        LoadingWait:begin(self)
        HttpRequest("Guild", "GetApplyGuildInfo", {pageIndex, self.mIgnoreFullGuild}, function(result)
            self:responseGuildList(pageIndex, result, true)
        end)
    else
        self:responseGuildList(pageIndex, self.mListData[pageIndex])
    end
end

-- 请求可申请列表
function GuildApplyLayer:requestGuildListNotFull(pageIndex)
    if not self.mListData[pageIndex] then
        LoadingWait:begin(self)
        HttpRequest("Guild", "GetApplyGuildInfoForNotFull", {pageIndex}, function(result)
            self:responseGuildList(pageIndex, result, true)
        end)
    else
        self:responseGuildList(pageIndex, self.mListData[pageIndex])
    end
end

-- 响应列表
function GuildApplyLayer:responseGuildList(idx, result, refreshApplyList)
    LoadingWait:ends()

    if result and result.Status == 0 then
        -- 保存数据
        self.mCurrentPageIdx = idx
        self.mListData[idx] = result

        if result.Value["PlayerGuildInfo"] then
            self.mCDTimeCount = 0
            -- 加入公会冷却时间
            local cdTime = result.Value["PlayerGuildInfo"]["ReJoinGuildCDTime"] - NetworkResData:getCurrentTime()
            if cdTime > 0 then
                self.mCDTimeCount = cdTime
                self:setTimer()

                TimeTick:setTick("GuildApplyLayer.mCDTimeCount", self.mCDTimeCount)
            end
        end

        -- 清空listview
        self.mListView:removeAllChildren(true)

        if refreshApplyList == true then
            -- 已申请的公会
            self.mApplyList = result.Value["ApplyGuildListInfo"] or {}
        end
        -- 已申请公会数量
        self.mApplyiedNum = table.nums(self.mApplyList)

        local appliedList = {}
        -- 是否第一页
        if idx > 0 then
            local item = self:createBtnItem(false)
            self.mListView:pushBackCustomItem(item)
            --GuildCancelApply
            for _, applied in ipairs(self.mApplyList) do
                appliedList[applied.Id] = 1
            end
        else
            -- 第一页
            for _, applied in ipairs(self.mApplyList) do
                appliedList[applied.Id] = 1

                local item = self:createApplyItem(applied, true)
                self.mListView:pushBackCustomItem(item)
            end

        end


        if #result.Value["GuildListInfo"] == 0 and idx == 0 then
            self.mEmptyTip:setVisible(true)
        else
            self.mEmptyTip:setVisible(false)
        end

        for _, v in ipairs(result.Value["GuildListInfo"]) do
            -- 检查是否已经申请该公会
            local repeated = (appliedList[v.Id] == 1)
            if not repeated or idx > 0 then
                local item = self:createApplyItem(v, repeated)
                self.mListView:pushBackCustomItem(item)
            end
        end

        -- 是否显示向下滚动的箭头
        self.mArrowSprite:setVisible(#result.Value["GuildListInfo"] > 2)

        -- 是否创建下一页按钮
        if result.Value["TotalPage"] > (idx + 1) then
            local item = self:createBtnItem(true)
            self.mListView:pushBackCustomItem(item)
        end

        --self.mListView:forceDoLayout()
        self.mListView:jumpToPercentVertical(0)

        -- 第一项留空
        if idx == 0 then
            local item = self.mListView:getItem(0)
            if item then
                local itemSize = item:getContentSize()
                itemSize.height = itemSize.height + 10
                item:setContentSize(itemSize)
            end
        end
    elseif result and result.Status == -3404 then
        local handle
        handle = scheduler:scheduleScriptFunc(function()
            game.replaceScene(require("Guild.GuildHomeScene").new(), "CCtransitionCrossFade", 0.3)
            scheduler:unscheduleScriptEntry(handle)
        end, 0.6, false)
    end
end

-- 请求取消申请
function GuildApplyLayer:requestCancelApply(id)
    LoadingWait:begin(self)
    HttpRequest("Guild", "GuildCancelApply", {id}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            for _, applied in ipairs(self.mApplyList) do
                if applied.Id == id then
                    table.remove(self.mApplyList, _)
                    break
                end
            end
            self:responseGuildList(self.mCurrentPageIdx, self.mListData[self.mCurrentPageIdx])
        end
    end)
end

-- 请求申请加入公会
function GuildApplyLayer:requestApplyGuild(id)
    LoadingWait:begin(self)
    HttpRequest("Guild", "GuildApply", {id}, handler(self, self.responseApplyGuild))
end

-- 响应 申请加入公会
function GuildApplyLayer:responseApplyGuild(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        if result.Value["GuildInfo"] then
            -- 已加入公会
            ui.showFlashView{parent = self, text = TR("申请成功,已加入公会"), }

            -- 更新玩家数据里的公会Id
            NetworkResData:getPlayerInfo().GuildId = result.Value["GuildInfo"]["Id"]

            game.replaceRootScene(require("Guild.GuildHomeScene").new())
        elseif result.Value["ApplyGuildListInfo"] then
            -- 等待批准
            ui.showFlashView{parent = self, text = TR("申请成功,请等待管理员审批"), }
            -- 更新数据
            self.mApplyList = result.Value["ApplyGuildListInfo"]
            -- 重载界面
            self:responseGuildList(self.mCurrentPageIdx, self.mListData[self.mCurrentPageIdx])
        end
    end
end

-- 请求公会排名列表
function GuildApplyLayer:requestGuildRankList(idx)
    if not self.mListData[idx] then
        LoadingWait:begin(self)
        HttpRequest("Guild", rankFunction, {idx}, function(res)
            self:responseGuildRankList(idx, res)
        end)
    else
        self:responseGuildRankList(idx, self.mListData[idx])
    end
end

-- 响应公会排名列表
function GuildApplyLayer:responseGuildRankList(idx, res)
    LoadingWait:ends()
    if res and res.Status == 0 then
        -- 保存数据
        self.mCurrentPageIdx = idx
        self.mListData[idx] = res
        -- 清空listview
        self.mListView:removeAllChildren(true)

        -- 是否第一页
        if idx > 0 then
            local item = self:createBtnItem(false)
            self.mListView:pushBackCustomItem(item)
        end

        if res.Value[rankValue] then
            local baseRandNum = 0
            if idx > 0 then
                baseRandNum = (#self.mListData[0].Value[rankValue]) * idx
            end
            for i, v in ipairs(res.Value[rankValue]) do
                v.RandNum = baseRandNum + i

                local item = self:createApplyItem(v)
                self.mListView:pushBackCustomItem(item)
            end
        end

        -- 是否创建下一页按钮
        if res.Value["TotalPage"] > (idx + 1) then
            local item = self:createBtnItem(true)
            self.mListView:pushBackCustomItem(item)
        end

        --self.mListView:forceDoLayout()
        self.mListView:jumpToPercentVertical(0)

        -- 第一项留空
        if idx == 0 then
            local item = self.mListView:getItem(0)
            if item then
                local itemSize = item:getContentSize()
                itemSize.height = itemSize.height + 10
                item:setContentSize(itemSize)
            end
        end
    end
end

-- 查询公会
function GuildApplyLayer:requestQueryGuild(idx, nameStr)
    self.mLastSearchString = nameStr or self.mLastSearchString
    if not self.mListData[idx] then
        LoadingWait:begin(self)
        HttpRequest("Guild", "GuildQuery", {self.mLastSearchString, idx}, function(res)
            LoadingWait:ends()
            if res and res.Status == 0 then
                self:responseGuildList(idx, res, true)
            end
        end)
    else
        self:responseGuildList(idx, self.mListData[idx])
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function GuildApplyLayer:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 230 then-- 进入公会申请页面 无箭头提示
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GuildApplyLayer:getGuideCrystalRect(eventId)
    if eventId == 230 then-- 进入公会申请页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GuildApplyLayer:getClickRect(eventId)
    if eventId == 230 then-- 进入公会申请页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GuildApplyLayer:nextStep(eventId, guideId)
    if eventId == 230 then-- 进入公会申请页面 无箭头提示
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return GuildApplyLayer
