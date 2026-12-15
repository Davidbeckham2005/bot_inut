--[[
    文件名：TeamInviteLayer
	描述：组队邀请界面
	创建人：黄涛（大）
	创建时间：2016.02.27
-- ]]


local TeamInviteLayer = class("TeamInviteLayer", function()
     return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        bgImage = "c_43.png",
        title = TR("副本邀请"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end
    })
end)

function TeamInviteLayer:ctor(inviteInfo)
    self.mTeamInviteInfor = inviteInfo
    self:createListView()
    self:createItems()

    if not self.mTeamInviteInfor or #self.mTeamInviteInfor == 0 then
        local tishiLable = ui.newLabel({
            text = TR("组队邀请信息已过期"),
            font = _FONT_PANGWA,
            size = 26,
            needShadow = true,
        })
        tishiLable:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5,self.mBgSprite:getContentSize().height * 0.5))
        tishiLable:setColor(ColorList.ccWhite)
        self.mBgSprite:addChild(tishiLable)
    end
end

function TeamInviteLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(460, 360))
    self.mListView:setPosition(cc.p(70, 70))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setTouchEnabled(true)
    self.mListView:setBounceEnabled(true)
    self.mBgSprite:addChild(self.mListView)
end

function TeamInviteLayer:createItems()
    self.mListView:removeAllItems()

    for i, v in ipairs(self.mTeamInviteInfor) do
        
        local cellSize = cc.size(440, 130)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local bgSprite = cc.Sprite:create("zdfb_13.png")
        bgSprite:setPosition(cc.p(220,65))
        cell:addChild(bgSprite)

        local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple, ColorList.ccGold }
        local nameLable  = ui.newLabel({
            text = v.Name,
            font = _FONT_PANGWA,
            size = 24,
            needShadow = true,
        })
        nameLable:setPosition(cc.p(125, 95))
        nameLable:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(nameLable)


        --等级
        local LvLable = ui.newLabel({
            text = TR("等级:"),
            font = _FONT_PANGWA,
            size = 24,
            needShadow = true,
        })
        LvLable:setPosition(cc.p(125, 56))
        LvLable:setColor(ColorList.ccWhite)
        LvLable:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(LvLable)

        local quality = ui.createLabelWithBg(
            {
                bgFilename = "dz_4.png",   -- 背景图片的文件名
                labelStr = string.format("%d", v.Lv),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true,
            }
        )
        quality:setAnchorPoint(cc.p(0, 0.5))
        quality:setPosition(cc.p(200, 56))
        bgSprite:addChild(quality)

        --等级
        local lvLable = ui.newLabel({
            text = TR("战力:"),
            font = _FONT_DEFAULT,
            size = 24,
            needShadow = true,
        })
        lvLable:setPosition(cc.p(125, 17))
        lvLable:setColor(ColorList.ccWhite)
        lvLable:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(lvLable)

        local lv = ui.createLabelWithBg(
            {
                bgFilename = "dz_4.png",   -- 背景图片的文件名
                labelStr =  string.format("%d", v.FAP),       -- 需要显示的字符串
                fontSize = 24,              -- 字体大小(可选参数), 默认为24
                fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
                labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
                color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
                alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
                offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
                needShadow = true,
            }
        )
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(200, 17))
        bgSprite:addChild(lv)

        local card = createCardNode({resourceTypeSub = 1201, modelId = v.HeadImageId, cardShowAttrs = {CardShowAttr.eBorder}, isTouch = true})
        bgSprite:addChild(card)
        card:setPosition(cc.p(62, 56))
        
        --副本名字
        local namelabel = ui.newLabel({
            text = TeambattleNodeModel.items[v.NodeModelId].name,
            font = _FONT_DEFAULT,
            size = 24,
            needShadow = true,
        })
        namelabel:setPosition(cc.p(385, 95))
        namelabel:setColor(ColorList.ccGold)
        bgSprite:addChild(namelabel)

        --加入按钮
        local button = ui.newButton(
            {
                normalImage =  "c_8.png",
                text = v.IsTeambattleHelp and TR("助战") or TR("加入"),
                fontSize = 24,
                position = (cc.p(385, 56)),
                clickAction = function()
                    if v.IsDateOut then
                        ui.showFlashView({parent = self, text = TR("邀请信息已经过期！")})
                        return
                    end
                    self:requestInsertTeam(v.NodeModelId, v.TeamId, i, v.IsTeambattleHelp)
                end,
            }
        )
        bgSprite:addChild(button)

        self.mListView:pushBackCustomItem(cell)
    end
end


--加入组队
function TeamInviteLayer:requestInsertTeam(NodeId, teamId, index,IsTeambattleHelp)
    LoadingWait:begin(self)
    HttpRequest("TeambattleInfo","InterTeam", {NodeId, teamId}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            if IsTeambattleHelp then
                ui.showFlashView({parent = self, text = TR("助战成功！")})
                self.mListView:removeItem(index - 1)
                if not self.mListView:getItem(0) then
                    self:removeFromParent()
                end
            else
                game.replaceScene(require("InstanceZones.TeamWaitScene").new({selectType = 1, teamInfor = event.Value, instanceId = NodeId}), "CCtransitionCrossFade", 0.15)
            end
        else 
            self.mListView:removeItem(index - 1)
            if not self.mListView:getItem(0) then
                self:removeFromParent()
            end
        end
    end)
end

return TeamInviteLayer
