--[[
	文件名：FairPvpBattleRecordLayer.lua
	描述：万古大会战报
	创建人：yuechunlin
	创建时间：2017.05.17
-- ]]

local FairPvpBattleRecordLayer = class("FairPvpBattleRecordLayer", function ( ... )
	local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_43.png",
        bgSize          = cc.size(482, 515),
        title           = TR("对战记录"),
        onCloseCallback = function ( layer )
            layer:runAction(cc.FadeTo:create(0.1, 0))
            layer:runAction(cc.Sequence:create(cc.ScaleTo:create(0.1, 1.2), cc.RemoveSelf:create()))
        end
    })
    layer.mActuallySize = needScale9List["c_43.png"].originalSize
    layer.mTitleLabel:setPosition(cc.p(layer.mActuallySize.width * 0.5, layer.mBgSize.height * 0.99))
    layer.mCloseButton:setPosition(cc.p(layer.mBgSize.width * 1.1, layer.mBgSize.height * 1.03))
    
    layer:setOpacity(0)
    layer:setScale(1.2)
    layer:setLocalZOrder(10)

    layer:runAction(cc.Spawn:create(cc.ScaleTo:create(0.1, 1.0), cc.FadeTo:create(0.1, 180)))
    return layer
end)

function FairPvpBattleRecordLayer:ctor( ... )
	local listViewSize = cc.size(self.mBgSize.width * 0.95, 435)
    self.cellSize = cc.size(listViewSize.width, 160)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setContentSize(listViewSize)
    self.mListView:setPosition(cc.p((self.mActuallySize.width - listViewSize.width) / 2, self.mBgSize.height * 0.08))
    self.mBgSprite:addChild(self.mListView)

    require("Challenge.FairPVP.FairCacheData"):requestGetReportList(function ( response )
        if not tolua.isnull(self.mEmptyHintSprite) then
            self.mEmptyHintSprite:removeFromParent()
            self.mEmptyHintSprite = nil
        end
        local logs = (response and response.FightLog) or {}
        if #logs > 0 then
            self:loadListView(logs)
        else
            local emptyHintSprite = ui.createLabelWithBg{
                bgFilename  = "c_136.png",
                labelStr    = TR("暂无战报!"),
                fontSize    = 32,
                fontName    = _FONT_PANGWA,
                needOutLine = true,
                offsetY     = -30,
                offset      = 300,
            }
            emptyHintSprite:setPosition(cc.p(self.mBgSize.width * 0.55, self.mBgSize.height / 2))
            emptyHintSprite:setScale(0.7)
            self.mBgSprite:addChild(emptyHintSprite)
            self.mEmptyHintSprite = emptyHintSprite
        end
    end)
end

function FairPvpBattleRecordLayer:loadListView( fightLog )
    local function cellForListView( battleId, data )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.cellSize)

        local tempSprite = ccui.Scale9Sprite:create("c_42.png")
        tempSprite:setContentSize(cc.size(self.cellSize.width, self.cellSize.height))
        tempSprite:setPosition(cc.p(self.cellSize.width / 2, self.cellSize.height / 2))
        tempLayout:addChild(tempSprite)

        local tempXPoints = {self.cellSize.width * 0.17, self.cellSize.width * 0.63}
        for i, v in ipairs(data) do
            local tempCard = require("Common.CardNode").new()
            tempCard:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.7))
            tempCard:setScale(0.9)
            tempCard:setHero({HeroModelId = v.Info.HeroModelId}, {CardShowAttr.eBorder}, false, nil, v.Info.FashionModelId, v.Info.PvpInterLv)
            tempLayout:addChild(tempCard)

            local tempLabel = ui.newLabel({
                text        = v.Info.Name,
                color       = GetColorByQuality(GetResourceQuality(ResourcetypeSub.eHero, v.Info.HeroModelId), 1, true),
                font        = _FONT_PANGWA,
                size        = 18,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.38))
            tempLayout:addChild(tempLabel, 5)

            tempLabel = ui.newLabel({
                text        = v.Info.ServerName,
                font        = _FONT_PANGWA,
                size        = 18,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.24))
            tempLayout:addChild(tempLabel, 5)

            local tempColor = v.GetScore > 0 and ColorList.green or ColorList.red
            tempLabel = ui.newLabel({
                text        = string.format(TR("积分:%s%d"), tempColor, v.GetScore),
                font        = _FONT_PANGWA,
                size        = 18,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.1))
            tempLayout:addChild(tempLabel, 5)

            if v.IsWin == 1 then
                local winSprite = ui.newSprite("kfpw2_9.png")
                winSprite:setPosition(cc.p(tempXPoints[i] - 40, self.cellSize.height * 0.86))
                tempLayout:addChild(winSprite)
            end
        end

        local vsSprite = ui.newSprite("ggzj_2.png")
        vsSprite:setPosition(cc.p(self.cellSize.width * 0.4, self.cellSize.height * 0.5))
        tempLayout:addChild(vsSprite, 5)

        local tempCheckBtn = ui.newButton({
            normalImage = "c_8.png",
            scale       = 0.8,
            text        = TR("查 看"),
            clickAction = function ( ... )
                require("Challenge.FairPVP.FairCacheData"):requestGetFightInfo(battleId, function ( response )
                    local FairPvpSceneCls = require("Challenge.FairPVP.FairPvpScene")
                    FairPvpSceneCls.startBattle(nil, response, data[2] and data[2].Info or {})
                end)
            end
        })
        tempCheckBtn:setPosition(cc.p(self.cellSize.width - 60, self.cellSize.height * 0.5))
        tempLayout:addChild(tempCheckBtn)

        return tempLayout
    end

    local tempPlayerInfo = NetworkResData:getPlayerInfo()
    local selfInfo = {
        Name            = tempPlayerInfo.PlayerName,
        HeroModelId     = tempPlayerInfo.HeadImageId,
        FashionModelId  = tempPlayerInfo.FashionModelId,
        ServerName      = NetworkResData:getServerInfo().ServerName,
        PvpInterLv      = tempPlayerInfo.PVPInterLv,
    }

    for k, v in ipairs(fightLog) do
        local tempData = {
            {
                Info     = selfInfo,
                IsWin    = v.FightResult,
                GetScore = v.ChangeScore,
            },
            {
                Info     = {
                    Name            = v.TargetName,
                    HeroModelId     = v.TargetHeadImageId,
                    FashionModelId  = v.TargetFashionModelId,
                    ServerName      = v.TargetZone,
                    PvpInterLv      = v.TargetPVPInterLv,
                },
                IsWin    = v.FightResult * -1,
                GetScore = -1 * v.ChangeScore,
            }
        }
        local tempItem = cellForListView(v.Id, tempData)
        if not tolua.isnull(tempItem) then
             self.mListView:pushBackCustomItem(tempItem)
        end
    end
end

return FairPvpBattleRecordLayer