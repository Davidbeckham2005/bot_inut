--[[
    文件名：GuildApplyMgrLayer
	描述：  公会 => 人事审批页面
	创建人：yangke (大)
	创建时间：2014.10.08
-- ]]

local Ctrl = require("Common.Ctrl")

--[[
-- [params]:
-- {
--      [closeCallBack]     关闭按钮响应
-- }
-- ]]
local GuildApplyMgrLayer = class("GuildApplyMgrLayer", function(params)
    params = params or {}

    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_64.png",
        title = TR("人事审批"),
        closeBtnImage = "c_15.png",
        onCloseCallback = params.closeCallBack or function(self)
            self:removeFromParent()
        end
    }))

    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    return layer
end)

function GuildApplyMgrLayer:ctor()
    -- UI
    self:createUI()
end

function GuildApplyMgrLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        -- 刷新战力限制
        self:refreshFAPLimit()

        -- request
        self:requestApplyList()
    end
end

-- 创建界面
function GuildApplyMgrLayer:createUI()
    if self.mTitleLabel then
        -- 标题下面的底图
        local titleBgSprite = cc.Sprite:create("c_20.png")
        titleBgSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 60))
        self.mBgSprite:addChild(titleBgSprite)

        self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 50))
        self.mTitleLabel:setColor(ColorList.ccWhite)
    end

    local lineSprite = cc.Sprite:create("c_19.png")
    lineSprite:setScaleX(0.8)
    lineSprite:setPosition(305, self.mBgSize.height - 142)
    self.mBgSprite:addChild(lineSprite)

    -- "免审批"
    local label = ui.newLabel{
        text    = TR("免审批"),
        font    = _FONT_PANGWA,
        size    = 30,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        x       = 120,
        y       = self.mBgSize.height - 115,
    }
    self.mBgSprite:addChild(label)

    -- CheckBox
    self.mCheckBox = ui.newCheckBox{
        normalImage = "c_48.png",
        selectedImage = "c_47.png",
        crossNormal = "c_47.png",
        tapHandler = handler(self, self.onCheckBoxClicked)
    }
    self.mCheckBox:setPosition(195, self.mBgSize.height - 112)
    self.mCheckBox:setScale(0.6)
    self.mBgSprite:addChild(self.mCheckBox)

    -- "加入战力限制:XXX"
    self.mFAPLimitLabel = ui.newLabel {
        text        = "",
        size        = 24,
        --needShadow = true,
        needOutLine = true,
        font        = _FONT_PANGWA,
        x           = 240,
        y           = self.mBgSize.height - 115,
    }
    self.mFAPLimitLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(self.mFAPLimitLabel)

    -- 修改按钮
    local btnModifyFAPLimit = ui.newButton {
        text        = TR("修改"),
        normalImage = "c_8.png",
        scale       = 0.8,
        position    = cc.p(540, self.mBgSize.height - 115),
        clickAction = handler(self, self.onBtnModifyFAPLimitClicked)
    }
    self.mBgSprite:addChild(btnModifyFAPLimit)

    -- 创建申请者列表
    self.mListView = self:createListView()
    self.mListView:setPosition(cc.p(70, 31))
    self.mBgSprite:addChild(self.mListView)

    -- "暂无申请"
    self.mTipLabel = ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("暂无申请"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    self.mTipLabel:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2)
    self.mBgSprite:addChild(self.mTipLabel)
end

-- 创建列表
function GuildApplyMgrLayer:createListView()
    local itemSize = Ctrl.getImageSize("gh_14.png")
    local viewSize = cc.size(itemSize.width, itemSize.height * 3 + 12)

    local list = ccui.ListView:create()
    list:setContentSize(viewSize)
    list:setBounceEnabled(true)
    list:setItemsMargin(2)

    return list
end

function GuildApplyMgrLayer:createListItem(info)
    local itemSize = Ctrl.getImageSize("gh_14.png")

    local item = ccui.Widget:create()
    item:setContentSize(itemSize)

    local bgSprite = cc.Sprite:create("gh_14.png")
    bgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
    item:addChild(bgSprite)

    -- 头像
    local card = require("Common.CardNode").new{
        isBigCard = false,
        isTouchEnabled = false,
    }
    info["HeroModelId"] = 12011002
    card:setHero({HeroModelId = info["HeadImageId"], Lv = info["Lv"]}, 
        {CardShowAttr.eBorder,}, false, nil, info.FashionModelId)
    card:setPosition(60, itemSize.height / 2 + 10)
    item:addChild(card)

    local nameHeight = itemSize.height / 2 - 10
    local powerHeight= itemSize.height / 2 + 30
    -- 战力底图
    local sprite = cc.Sprite:create("gh_2.png")
    sprite:setPosition(265, powerHeight)
    item:addChild(sprite)

    -- 姓名底图
    local sprite = cc.Sprite:create("gh_2.png")
    sprite:setPosition(265, nameHeight)
    item:addChild(sprite)

    local labelInfo = {
        {   -- 等级
            text    = string.format("%d", info["Lv"]),
            pos     = cc.p(60, 30),
            font    = _FONT_DEFAULT,
            color   = cc.c3b(230, 230, 160),
            needShadow = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "玩家:"
            text    = TR("玩家:"),
            font    = _FONT_PANGWA,
            pos     = cc.p(115, nameHeight),
            anchor  = cc.p(0, 0.5),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- 姓名
            text    = info["Name"],
            size    = 26,
            pos     = cc.p(180, nameHeight),
            anchor  = cc.p(0, 0.5),
            needShadow = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- "战力:"
            text    = TR("战力:"),
            font    = _FONT_PANGWA,
            pos     = cc.p(115, powerHeight),
            anchor  = cc.p(0, 0.5),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        },
        {   -- 战力
            text    = info["FAP"],
            pos     = cc.p(180, powerHeight),
            font    = _FONT_DEFAULT,
            size    = 28,
            anchor  = cc.p(0, 0.5),
        },
    }
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
        local text
        if info["Vip"] >= SUPER_VIP_LEVEL then
            text = string.format("Siêu VIP%d", info["Vip"] - SUPER_VIP_LEVEL + 1)
        else
            text = string.format("VIP%d", info["Vip"])
        end
        table.insert(labelInfo,
        {   -- Vip等级
            text    = text,
            font    = _FONT_DEFAULT,
            color   = ColorList.ccGold,
            pos     = cc.p(150, nameHeight - 37),
            needShadow = true,
            outlineColor = ColorList.ccOutline,
        })
    end
    for _, v in ipairs(labelInfo) do
        v.x = v.pos.x
        v.y = v.pos.y
        v.pos = nil
        local label = ui.newLabel(v)
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end
        item:addChild(label)
    end

    -- 同意按钮
    local acceptBtn = ui.newButton{
        normalImage = "c_8.png",
        text        = TR("同意"),
        fontSize    = 30,
        position    = cc.p(itemSize.width - 80, itemSize.height / 2  + 30),
        outlineColor= ColorList.ccOutline,
        clickAction = function()
            self:requestAccept(info["PlayerId"], true, item)
        end
    }
    item:addChild(acceptBtn)

    -- 拒绝按钮
    local unacceptBtn = ui.newButton{
        normalImage = "c_8.png",
        text        = TR("拒绝"),
        fontSize    = 30,
        position    = cc.p(itemSize.width - 80, itemSize.height / 2  - 30),
        outlineColor= ColorList.ccOutline,
        clickAction = function()
            self:requestAccept(info["PlayerId"], false, item)
        end
    }
    item:addChild(unacceptBtn)

    return item
end


-- 点击CheckBox
function GuildApplyMgrLayer:onCheckBoxClicked(sender, event)
    local GuildCommon = require("Guild.GuildCommonFunc")
    -- 检查权限
    if not GuildCommon.isHavePowerByJob(5) then
        ui.showFlashView{parent = self, text = TR("权限不足"), }
        sender:setSelectedState(sender:getSelectedState())
        return
    end

    if event == "selected" then
        self:requestAlterAutoApply(true)
    elseif event == "unselected" then
        self:requestAlterAutoApply(false)
    end
end

-- 刷新战力限制
function GuildApplyMgrLayer:refreshFAPLimit()
    local guildInfo = NetworkResData:getGuildInfo(false)

    if guildInfo.GuildInfo.FapLimit > 0 then
        self.mFAPLimitLabel:setString(string.format(TR("加入战力限制:%s"), NumberToBigUnit(guildInfo.GuildInfo.FapLimit)))
    else
        self.mFAPLimitLabel:setString(TR("加入战力无限制"))
    end
end

-- 点击修改战力限制
function GuildApplyMgrLayer:onBtnModifyFAPLimitClicked()
    local bgSize = Ctrl.getImageSize("c_43.png")

    local layer = require("Common.MessageBoxLayer").new{
        bgImage          = "c_43.png",
        closeBtnImage    = "c_15.png",
        closeBtnPos      = cc.p(bgSize.width - 50, bgSize.height - 80),
        title            = TR("战力限制"),
        leftBtnTitle     = TR("取消"),
        rightBtnTitle    = TR("确定"),
        rightBtnCallback = function(layer)
            local text = layer.mEditBox:getText()
            if text == "" then
                text = "0"
            end
            local fap = tonumber(text)
            self:requestModifyFAPLimit(fap, function()
                layer:removeFromParent()
            end)
        end,
        DIYUiCallback   = function(layer, bgSprite, bgSize)
            local guildInfo = NetworkResData:getGuildInfo(false)

            local tipLabel = ui.newLabel{
                text  = string.format(TR("当前加入战力限制:{8A0604}%s"), guildInfo.GuildInfo.FapLimit),
                color = ColorList.ccBlack,
                x     = bgSize.width / 2,
                y     = bgSize.height - 175,
                size  = 25,
            }
            bgSprite:addChild(tipLabel)

            local currentText = ""
            local function onEdit(event, editbox)
                if event == "began" then
                    -- 开始输入
                elseif event == "changed" then
                    
                elseif event == "ended" then
                    
                elseif event == "return" then
                    -- 输入框内容发生变化
                    local _text = editbox:getText()
                    local _trimed = string.trim(_text)
                    if _trimed ~= _text then
                        editbox:setText(_trimed)
                    end
                    if string.match(_trimed, "^%d*$") then
                        currentText = _trimed
                        editbox:setText(_trimed)
                    else
                        ui.showFlashView{parent = self, text = TR("请输入数字")}
                        editbox:setText(currentText)
                    end
                end
            end

            -- 创建编辑框
            local size = cc.size(bgSize.width - 130, bgSize.height - 400)
            layer.mEditBox = ui.newEditBox{
                image      = "c_54.png",
                size       = size,
                x          = bgSize.width / 2,
                y          = 170,
                fontSize   = 24,
                multiLines = true,
                listener   = onEdit,
            }
            layer.mEditBox:setAnchorPoint(cc.p(0.5, 0))

            local guildInfo = NetworkResData:getGuildInfo(false)
            if guildInfo.GuildInfo.FapLimit > 0 then
                layer.mEditBox:setText(tostring(guildInfo.GuildInfo.FapLimit))
            else
                layer.mEditBox:setText("")
            end
            layer.mEditBox:setPlaceHolder(TR("请输入限制战力，零或空表示无限制"))
            bgSprite:addChild(layer.mEditBox)
        end
    }

    self:addChild(layer)
end


--[[-- * * * * * 网络 * * * * * --]]--

-- 请求申请者列表
function GuildApplyMgrLayer:requestApplyList()
    LoadingWait:begin(self)
    HttpRequest("Guild", "GetApplyList", nil, handler(self, self.responseApplyList))
end

-- 响应申请者列表
function GuildApplyMgrLayer:responseApplyList(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        self.mCheckBox:setSelectedState(result.Value["IsAutoApply"] == 1)

        result.Value["ApplyListInfo"] = result.Value["ApplyListInfo"] or {}

        -- 排序(早申请排名后)
        table.sort(result.Value["ApplyListInfo"], function(a, b)
            return (tonumber(a["Crdate"]) or 0) > (tonumber(b["Crdate"]) or 0)
        end)

        -- 是否显示 "暂无申请"
        self.mTipLabel:setVisible(#result.Value["ApplyListInfo"] < 1)

        for _, v in ipairs(result.Value["ApplyListInfo"]) do
            local item = self:createListItem(v)
            self.mListView:pushBackCustomItem(item)
        end
    end
end

-- 修改免审核状态
function GuildApplyMgrLayer:requestAlterAutoApply(isAuto)
    LoadingWait:begin(self)
    HttpRequest("Guild",
        "AlterAutoApply",
        {isAuto == true and 1 or 0},
        function(res)
            LoadingWait:ends()
            if res and res.Status == 0 then
                local autoVal = type(res.Value) == "table" and res.Value.IsAutoApply or res.Value
                self.mCheckBox:setSelectedState(tonumber(autoVal) == 1)
            end
        end)
end

-- 同意/拒绝入会请求
function GuildApplyMgrLayer:requestAccept(id, isAccept, item)
    LoadingWait:begin(self)
    HttpRequest("Guild",
        "ManageApply",
        {id, isAccept == true and 1 or 0},
        function(res)
            LoadingWait:ends()
            if res and (res.Status == 0 or res.Status == -3409) then
                item:removeFromParent(true)
            end
        end)
end

-- 修改战力限制
function GuildApplyMgrLayer:requestModifyFAPLimit(fap, callback)
    LoadingWait:begin(self)
    HttpRequest("Guild",
        "AlterFapLimit",
        {fap},
        function(res)
            LoadingWait:ends()
            if res and res.Status == 0 then
                local guildInfo = NetworkResData:getGuildInfo(false)
                local limitVal = type(res.Value) == "table" and res.Value.FapLimit or res.Value
                guildInfo.GuildInfo.FapLimit = tonumber(limitVal) or 0

                self:refreshFAPLimit()
                local _ = callback and callback()
            end
        end)
end

return GuildApplyMgrLayer
