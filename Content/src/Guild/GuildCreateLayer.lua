--[[
    文件名：GuildCreateLayer
	描述：  创建公会页面
	创建人：yangke (大)
	创建时间：2014.10.08
-- ]]

local Ctrl = require("Common.Ctrl")

local GuildCreateLayer = class("GuildCreateLayer", function(applyLayer)
    local layer = CCLayerExtend.extend(require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("创建公会"),
        leftBtnTitle    = TR("取消"),
        rightBtnTitle   = TR("确定"),
        leftBtnCallback = function(target)
            if not tolua.isnull(applyLayer) then
                applyLayer:setVisible(true)
            end
            target:removeFromParent(true)
        end,
        rightBtnCallback = function(target)
            target:onOkBtnClicked()
        end,
        returnAction = function (self)
            -- 销毁申请列表页面
            if not tolua.isnull(self.mApplyLayer) then
                self.mApplyLayer:removeFromParent(true)
                self.mApplyLayer = nil
                self:removeFromParent(true)
            end
        end
    })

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

function GuildCreateLayer:ctor(applyLayer)
    self.mApplyLayer = applyLayer

    local sprite = cc.Sprite:create("gh_3.jpg")
    sprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 + 30)
    self.mBgSprite:addChild(sprite)

    -- 文字
    local label = ui.newLabel{
        text    = TR("创建公会需要:"),
        color   = ColorList.ccGold,
        size    = 26,
        x       = 160,
        y       = 370,
        needShadow = true,
    }
    self.mBgSprite:addChild(label)

    require("Config.ModuleSubModel")
    if ModuleSubModel.items[ModuleSub.eGuild] then
        local text = string.format("%s/%s", NetworkResData:getPlayerInfo().Lv, ModuleSubModel.items[ModuleSub.eGuild].openLv)
        local label = ui.newLabel{
            text    = TR("等级:") .. text,
            font    = _FONT_PANGWA,
            size    = 24,
            x       = 90,
            y       = 320,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(label)
    end

    -- 显示需要资源数量
    require("Config.GuildConfig")
    local resource = AnalysisStrResList(GuildConfig.items[1].createGuildUseResource)
    for i, v in ipairs(resource) do
        local node = Ctrl.newCountNode{
            type = v.resourcetypeSub,
            id   = v.modelId,
            value= v.count,
            font = _FONT_PANGWA,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        }
        node:setPosition(190 + i * 130, 320)
        self.mBgSprite:addChild(node)
    end

    -- 编辑框
    self.mEditBox = ui.newEditBox{
        image   = "c_71.png",
        size    = Ctrl.getImageSize("c_71.png"),
        x       = self.mBgSize.width / 2,
        y       = self.mBgSize.height / 2 - 50,
        listener= handler(self, self.onEdit),
    }
    self.mEditBox:setFontColor(ColorList.ccBlack)
    self.mEditBox:setAnchorPoint(cc.p(0.5, 0))
    self.mEditBox:setPlaceHolder(TR("请输入公会名称"))
    self.mBgSprite:addChild(self.mEditBox)
end

function GuildCreateLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
    end
end

function GuildCreateLayer:onEdit(event, editbox)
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
end

function GuildCreateLayer:onOkBtnClicked()
    require("Config.PlayerConfig")

    local name = self.mEditBox:getText()
    if string.asciilen(name) > PlayerConfig.items[1].playerNameMaxLength then
        ui.showFlashView{
            parent = self,
            text = string.format(TR("最多输入%d个字符"), PlayerConfig.items[1].playerNameMaxLength),
        }
    elseif string.asciilen(name) < PlayerConfig.items[1].playerNameMinLength then
        ui.showFlashView{
            parent = self,
            text = string.format(TR("至少输入%d个字符"), PlayerConfig.items[1].playerNameMinLength),
        }
    else
        require("Config.GuildConfig")
        local resource = AnalysisStrResList(GuildConfig.items[1].createGuildUseResource)
        for _, v in ipairs(resource) do
            if not Ctrl.isItemEnough(v) then
                return
            end
        end
        self:requestCreateGuild(name)
    end
end

--[[-- 网络 --]]--

-- 请求创建
function GuildCreateLayer:requestCreateGuild(name)
    LoadingWait:begin(self)
    HttpRequest("Guild", "CreateGuild", {name, TR("游戏中不再孤单无助，兄弟一起共同进退")}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            ui.showFlashView{ text = TR("创建公会成功"), }

            -- 销毁申请列表页面
            if not tolua.isnull(self.mApplyLayer) then
                self.mApplyLayer:removeFromParent(true)
            end

            -- 更新玩家数据里的公会Id
            NetworkResData:getPlayerInfo().GuildId = result.Value["GuildInfo"]["Id"]

            game.replaceScene(require("Guild.GuildHomeScene").new(), "CCTransitionShrinkGrow", 0.2)
        end
    end)
end

return GuildCreateLayer