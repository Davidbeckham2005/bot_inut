--[[
    文件名: GuildPvpGuessLayer.lua
    描述：下注竞猜
    创建人：yuechunlin
    创建时间：2017.04.21
-- ]]

local GuildPvpGuessLayer = class("GuildPvpGuessLayer", function ( ... )
	local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("下注竞猜"),
        onCloseCallback = function ( layer )
            layer:runAction(cc.FadeTo:create(0.1, 0))
            layer:runAction(cc.Sequence:create(cc.ScaleTo:create(0.1, 1.2), cc.RemoveSelf:create()))
        end
    })
    layer:setOpacity(0)
    layer:setScale(1.2)
    layer:setLocalZOrder(10)

    layer:runAction(cc.Spawn:create(cc.ScaleTo:create(0.1, 1.0), cc.FadeTo:create(0.1, 180)))
    return layer
end)

--[[
    guildInfo = {}, idx 为1, 2
]]

function GuildPvpGuessLayer:ctor( args )
    self.mGuildInfo = args.guildInfo
    self.mCallback = args.callback
    self.mCurRound = require("Guild.GuildPVP.GuildPvpCacheData"):getCurrFightRound()

    -- 下注需要处理下当前阶段来从表中查找下注的配置
    local tempTable = {}
    local tempRound = require("Guild.GuildPVP.GuildPvpCacheData").Round
    for _, v in pairs(tempRound) do
        table.insert(tempTable, v)
    end
    table.sort(tempTable, function ( l, r )
        return l > r
    end)

    local tempIdx = table.foreach(tempTable, function ( i, v )
        if v == self.mCurRound then
            return i
        end
    end)

    -- 竞猜的配置
    self.mGuessConfig = GuildWarfareBettingRelation.items[tempIdx]
    -- 竞猜最大下注钻石
    self.mMaxBetDiamonds = AnalysisStrResList(self.mGuessConfig.playerBetDimonds)[1].count
    -- default start and perAdd
    self.mBetDiamonds = self.mMaxBetDiamonds --cc.clampf(50, 0, self.mMaxBetDiamonds)
    self.mPerDiff = 50

    self:createUI()
end

function GuildPvpGuessLayer:createUI( ... )
    local sprite = ui.newScale9Sprite("c_42.png")
    sprite:setPreferredSize(cc.size(self.mBgSize.width * 0.77, 200))
    sprite:setPosition(cc.p(self.mBgSize.width * 0.5, 320))
    self.mBgSprite:addChild(sprite)

    local VSSprite = ui.newSprite("ggzj_2.png")
    VSSprite:setPosition(cc.p(self.mBgSize.width * 0.5,self.mBgSize.height * 0.55))
    self.mBgSprite:addChild(VSSprite,5)

    local tempLabel = ui.newLabel({
        text    = TR("下注金额:"),
        color   = ColorList.ccBlack,
        size    = 24,
    })
    tempLabel:setPosition(cc.p(170, 175))
    self.mBgSprite:addChild(tempLabel)

    local moneyBgSprite = ui.newScale9Sprite("sc_3.png")
    moneyBgSprite:setPreferredSize(cc.size(105, 40))
    moneyBgSprite:setPosition(cc.p(self.mBgSize.width / 2, 175))
    self.mBgSprite:addChild(moneyBgSprite)

    local moneyLabel = ui.newLabel({
        text        = string.format("{%s}%d", getDaibiImage(ResourcetypeSub.eDiamond, 0), self.mBetDiamonds),
        color       = ColorList.ccWhite,
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    moneyLabel:setPosition(cc.p(self.mBgSize.width / 2, 175))
    self.mBgSprite:addChild(moneyLabel,5)

    local curSelected = 1
    local tempCheckBoxList = {}
    local function selectGuessPlayer( pSender, eventType )
        local selected = (eventType == ccui.CheckBoxEventType.selected)
        local other = (pSender:getTag() == 1 and 2 or 1)
        curSelected = selected and pSender:getTag() or other

        moneyLabel:setString(string.format("{%s}%d", getDaibiImage(ResourcetypeSub.eDiamond, 0), self.mBetDiamonds))

        if not tolua.isnull(tempCheckBoxList[other]) then
           tempCheckBoxList[other]:setSelected(not selected)
        end
    end

    local tempPoint = {
        cc.p(self.mBgSize.width * 0.3, self.mBgSize.height * 0.7),
        cc.p(self.mBgSize.width * 0.7, self.mBgSize.height * 0.7),
    }
    for i, v in ipairs(self.mGuildInfo) do
        local tempLabel = ui.newLabel({
            text        = TR("公会:") .. v.GuildName,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 20,
        })
        tempLabel:setPosition(cc.p(tempPoint[i].x, tempPoint[i].y))
        self.mBgSprite:addChild(tempLabel, 5)

        tempLabel = ui.newLabel({
            text        = TR("会长:") .. v.LeaderName,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 20,
        })
        tempLabel:setPosition(cc.p(tempPoint[i].x, tempPoint[i].y - 35))
        self.mBgSprite:addChild(tempLabel, 5)

        tempLabel = ui.newLabel({
            text        = v.Zone,
            size        = 20,
            needOutLine = true,
            color       = ColorList.ccWhite,
            font        = _FONT_PANGWA,
        })
        tempLabel:setPosition(cc.p(tempPoint[i].x, tempPoint[i].y - 70))
        self.mBgSprite:addChild(tempLabel, 5)

        local checkBox = ccui.CheckBox:create()
        checkBox:loadTextureBackGround("c_48.png")
        checkBox:loadTextureBackGroundSelected("c_48.png")
        checkBox:loadTextureFrontCross("c_47.png")
        checkBox:setPosition(cc.p(tempPoint[i].x, tempPoint[i].y - 125))
        checkBox:setScale(0.6)
        checkBox:setTag(i)
        self.mBgSprite:addChild(checkBox)

        checkBox:addEventListener(selectGuessPlayer)
        tempCheckBoxList[i] = checkBox

        if i == curSelected then
            checkBox:setSelected(true)
        end
    end

    local uploadButton = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("提 交"),
        position    = cc.p(self.mBgSize.width * 0.5,110),
        clickAction = function()
            if self.mBetDiamonds > NetworkResData:getPlayerInfo().Diamond then
                ShowBuyDiamondHint()
                return
            end

            ui.showFlashView({text = TR("下注竞猜成功")})
            local _ = self.mCallback and self.mCallback(self.mGuildInfo[curSelected])
            self:removeFromParent()
        end
    })
    self.mBgSprite:addChild(uploadButton)
end

return GuildPvpGuessLayer