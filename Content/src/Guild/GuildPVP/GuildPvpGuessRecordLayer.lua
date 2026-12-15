--[[
    文件名: GuildPvpGuessRecordLayer.lua
    描述：我的竞猜
    创建人：yuechunlin
    创建时间：2017.04.24
-- ]]

local GuildPvpGuessRecordLayer = class("GuildPvpGuessRecordLayer", function ( ... )
	local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("我的竞猜"),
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

function GuildPvpGuessRecordLayer:ctor( ... )
    local listViewSize = cc.size(self.mBgSize.width * 0.78, 300)
    self.cellSize = cc.size(listViewSize.width, 95)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setContentSize(listViewSize)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.11, self.mBgSize.height * 0.22))
    self.mBgSprite:addChild(self.mListView)

    self.mData = require("Guild.GuildPVP.GuildPvpCacheData")
    self.mData:requestGetBetInfo(function ( ... )
        self:loadListView()
    end)
end

function GuildPvpGuessRecordLayer:loadListView( ... )
    local function cellForListView( data )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.cellSize)

        local tempSprite = ccui.Scale9Sprite:create("c_42.png")
        tempSprite:setContentSize(self.cellSize)
        tempSprite:setPosition(cc.p(self.cellSize.width / 2, self.cellSize.height / 2))
        tempLayout:addChild(tempSprite)

        local roundLabel = ui.newLabel({
            text        = string.format(TR("【%d进%d】"), data.Rank * 2, data.Rank),
            color       = ColorList.ccGold,
            size        = 24,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        roundLabel:setPosition(cc.p(self.cellSize.width * 0.5, self.cellSize.height * 0.8))
        tempLayout:addChild(roundLabel)

        local tempLabel = ui.newLabel({
            text        = string.format(TR("下注公会:%s[%s]"), data.TargetName, data.TargetServerName),
            font        = _FONT_PANGWA,
            color       = ColorList.ccBlack,
            size        = 20,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(5, self.cellSize.height * 0.55))
        tempLayout:addChild(tempLabel)

        local statusStr = ""
        if data.IsOpen == false then
            statusStr = TR("正在比赛中..")
        else
            if data.IsReward == 1 then
                statusStr = TR("#3CBB16竞猜成功")
            elseif data.IsReward == 0 then
                statusStr = TR("#FF0000竞猜失败")
            end
        end
        tempLabel = ui.newLabel({
            text        = statusStr,
            font        = _FONT_PANGWA,
            color       = ColorList.ccBlue,
            size        = 20,
            needOutLine = true,
            outlineColor = cc.c3b(50, 50, 50)
        })
        tempLabel:setAnchorPoint(cc.p(1, 0.5))
        tempLabel:setPosition(cc.p(self.cellSize.width - 5, self.cellSize.height * 0.55))
        tempLayout:addChild(tempLabel)

        local betDiamond = AnalysisStrResList(data.PlayerBetDimonds)[1]
        tempLabel = ui.newLabel({
            text        = string.format(TR("下注金额:{%s}%d"), getDaibiImage(betDiamond.resourcetypeSub, betDiamond.modelId), betDiamond.count),
            font        = _FONT_PANGWA,
            size        = 26,
            color       = ColorList.ccBlack,
        })
        tempLabel:setScale(0.77)
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(5, self.cellSize.height * 0.25))
        tempLayout:addChild(tempLabel)

        --精确到小数点后两位
        local function accuracy(num)
            if num == 0 then
                return 0
            else
                local n = math.floor(num * 100 + 0.5)
                local str = math.floor(n) / 100
                return str
            end     
        end
        if data.IsOpen == true then
            tempLabel = ui.newLabel({
                text        = string.format(TR("赔率:%.2f"), accuracy(data.BetCount)),
                font        = _FONT_PANGWA,
                size        = 20,
                color       = ColorList.ccBlack,
            })
            tempLabel:setAnchorPoint(cc.p(1, 0.5))
            tempLabel:setPosition(cc.p(self.cellSize.width - 5, self.cellSize.height * 0.25))
        tempLayout:addChild(tempLabel)
        end

        return tempLayout
    end

    local tempBetInfo = self.mData:getBetInfo()
    if #tempBetInfo.BattleBetInfo > 0 then
        for i, v in ipairs(tempBetInfo.BattleBetInfo) do
            local tempItem = cellForListView(v)
            if not tolua.isnull(tempItem) then
                self.mListView:pushBackCustomItem(tempItem)
            end
        end
    else
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("你暂时还没有竞猜哦!"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2))
        emptyHintSprite:setScale(0.7)
        self.mBgSprite:addChild(emptyHintSprite)
    end

    local moneyLabel = ui.newLabel({
        text        = string.format(TR("累积获得:{%s}#00FF00%d"), getDaibiImage(ResourcetypeSub.eDiamond, 0),tempBetInfo.TotalMoney),
        size        = 20,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    moneyLabel:setAnchorPoint(cc.p(0, 0.5))
    moneyLabel:setPosition(cc.p(70, 100))
    self.mBgSprite:addChild(moneyLabel)
end

return GuildPvpGuessRecordLayer