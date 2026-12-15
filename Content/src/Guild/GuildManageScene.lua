--[[
    文件名：GuildManageScene
	描述： 工会管理
	创建人：黄涛（大）
	创建时间：2014.10.11
-- ]]

local Ctrl = require("Common.Ctrl")
local GuildCommon = require("Guild.GuildCommonFunc")

local GuildManageScene = class("GuildManageScene", function()
    return ui.newScene("GuildManageScene")
end)

function GuildManageScene:ctor(onCloseCallback)
    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({title = "", bgSprite = "gh_33.jpg", closeBtnImage = "c_15.png", showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold}, useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        if onCloseCallback then
            onCloseCallback()
        else
            game.replaceScene(require("Guild.GuildHomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBgLayer)

    self.Bgsprite = self.mBgLayer:getBackgroundSprite()
    local bgSize = self.Bgsprite:getContentSize()

    --小红点列表
    self.mRedList ={}


    local btnInfo = {
        {   -- 建筑升级
            img     = "gh_34.png",
            text = TR("建\n筑\n升\n级"),
            position = cc.p(bgSize.width / 2 - 400 , bgSize.height / 2 - 80),
            action  = function()
                self:addChild(require("Guild.GuildBuildingLvUpLayer").new({closeCallBack = function(target)
                    self:refreshRed()
                    target:removeFromParent()
                end}))
            end,
        },
        {   -- 职位任免
            img     = "gh_35.png",
            text = TR("职\n位\n任\n免"),
            position = cc.p(bgSize.width / 2 - 150 , bgSize.height / 2 - 30 ),
            action  = function()
                self:addChild(require("Guild.GuildAppointLayer").new())
            end,
        },
        {   -- 人事审批
            img     = "gh_36.png",
            text = TR("人\n事\n审\n批"),
            position = cc.p(bgSize.width / 2 + 150  , bgSize.height / 2 - 30 ),
            action  = function()
                local GuildCommon = require("Guild.GuildCommonFunc")
                if not GuildCommon.isHavePowerByJob(4) then
                    return ui.showFlashView({parent = self, text = TR("权限不足")})
                end
                self:addChild(require("Guild.GuildApplyMgrLayer").new({closeCallBack = function(target)
                    self:refreshRed()
                    target:removeFromParent()
                end}))
            end,
        },
        {   -- 暂未开放
            img     = "gh_37.png",
            text = TR("对\n外\n宣\n言"),
            position = cc.p(bgSize.width / 2 + 400 , bgSize.height / 2 - 80),
            action  = function()
                local context = NetworkResData:getGuildInfo().GuildInfo["Declaration"]
                self:createNoticeModifyLayer(TR("公会宣言"), context)
            end
        }
    }

    for i ,v in pairs(btnInfo) do
        local btn = ui.newButton{
            normalImage   = v.img,
            position= v.position ,
            clickAction = v.action,
        }
        self.Bgsprite:addChild(btn)

        local bgSprite = cc.Sprite:create("tz_1.png")
        btn:addChild(bgSprite)
        bgSprite:setPositionY(btn:getContentSize().height * 0.5)

        local lable = ui.newLabel({
            text = v.text,
            font = _FONT_PANGWA,
            size = 30,
            color = ColorList.ccWhite
        })
        bgSprite:addChild(lable)
        lable:setPosition(cc.p(bgSprite:getContentSize().width * 0.5, bgSprite:getContentSize().height))
        lable:setAnchorPoint(cc.p(0.5,1))

        local red = ui.createBubble({
            needFlash = true
        })
        bgSprite:addChild(red)
        red:setPosition(cc.p(bgSprite:getContentSize().width, bgSprite:getContentSize().height))

        table.insert(self.mRedList, red)
    end

    --刷新小红点
    self:refreshRed()
end

function GuildManageScene:refreshRed()
    --获取工会信息
    local guildInfor = NetworkResData:getGuildInfo(false)
    --小红点信息
    local redInfor = guildInfor.GlobalGuildRedInfo
    local RedInforlist ={}

    -- 先检查权限
    local isBuildingLv = GuildCommon.isHavePowerByJob(2) and redInfor.BuildingLv or 0
    local isApplyList  = GuildCommon.isHavePowerByJob(4) and redInfor.ApplyList or 0

    table.insert(RedInforlist, isBuildingLv)
--    table.insert(RedInforlist,redInfor.PostLack or 0)
    --根据策划要求，职任免不在显示气泡
    table.insert(RedInforlist, 0)
    table.insert(RedInforlist, isApplyList)

    for i,v in pairs(self.mRedList) do
        if RedInforlist[i] and RedInforlist[i] == 1 then
            self.mRedList[i]:setVisible(true)
        else
            self.mRedList[i]:setVisible(false)
        end
    end
end

function GuildManageScene:createNoticeModifyLayer(title, context)
    local layer = require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = title,
        middleBtnTitle    = GuildCommon.isHavePowerByJob(7) and TR("编辑") or TR("确定"),
        middleBtnCallback = function(layer)
            -- 判断权限
            if not GuildCommon.isHavePowerByJob(7) then
                layer:removeFromParent(true)
            else
                local text = layer.mEditBox:getText()
                if string.asciilen(text) > 100 then
                    return ui.showFlashView{parent = self, text = TR("最多输入50字") }
                end
                self:requestModifyDeclaration(text)
            end
        end,
        DIYUiCallback = function(layer, bgSprite, bgSize)
            if GuildCommon.isHavePowerByJob(7) then
                local function onEdit(event, editbox)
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
                -- 创建编辑框
                local size = cc.size(bgSize.width - 130, bgSize.height - 300)
                layer.mEditBox = ui.newEditBox{
                    image   = "c_54.png",
                    size    = size,
                    x       = bgSize.width / 2,
                    y       = 170,
                    fontSize = 24,
                    multiLines = true,
                    listener= onEdit,
                }
                layer.mEditBox:setAnchorPoint(cc.p(0.5, 0))
                layer.mEditBox:setText(context or "")
                bgSprite:addChild(layer.mEditBox)
            else
                local size = cc.size(bgSize.width - 130, bgSize.height - 300)
                local textSize = cc.size(size.width - 6, size.height - 6)

                local sprite = cc.Scale9Sprite:create("c_54.png")
                sprite:setPreferredSize(size)
                sprite:setAnchorPoint(cc.p(0.5, 0))
                sprite:setPosition(bgSize.width / 2, 170)
                bgSprite:addChild(sprite)

                local label = ui.newLabel{
                    text    = context or "",
                    size    = 24,
                    align   = ui.TEXT_ALIGN_LEFT,
                    valign  = ui.TEXT_VALIGN_TOP,
                    x       = bgSize.width / 2,
                    y       = 170,
                    dimensions = size,
                }
                label:setAnchorPoint(cc.p(0.5, 0))
                bgSprite:addChild(label)
            end
        end
    }

    self.mNoticeModifyLayer = layer

    self:addChild(layer)
end
-- 请求修改宣言
function GuildManageScene:requestModifyDeclaration(context)
    LoadingWait:begin(self)

    HttpRequest("Guild", "UpdateDeclaration", {context}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            ui.showFlashView{ parent = self, text = TR("宣言已修改"), }

            if not tolua.isnull(self.mNoticeModifyLayer) then
                self.mNoticeModifyLayer:removeFromParent(true)
            end
        end
    end)
end

return GuildManageScene
