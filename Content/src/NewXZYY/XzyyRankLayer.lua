--[[
    文件名：XzyyRankLayer
	描述：
	创建人：黄涛（大）
	创建时间：2015.05.20
-- ]]
local XzyyRankLayer = class("XzyyRankLayer", function()
    return require("Common.CommonPopLRLayer").new({
            title = TR("排\n名")
        })
end)

function XzyyRankLayer:ctor(data,currentStar)
    self.mRankInfor = data
    local bgSize = self.mBgSprite:getContentSize()

    --排行榜最下面的黑框
    local heikuang = cc.Sprite:create("xzyy_6.png")
    heikuang:setPosition(cc.p(bgSize.width * 0.5,bgSize.height * 0.1))
    self.mBgSprite:addChild(heikuang)

    --星星
    local haveStar = ui.newLabel({
        text = string.format("{c_30.png}%d",currentStar),
        font = _FONT_PANGWA,
        size = 26,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
    })
    self.mBgSprite:addChild(haveStar)
    haveStar:setPosition(cc.p(bgSize.width * 0.75,bgSize.height * 0.1))

    --自己的排名

    local myPlayerId = NetworkResData:getPlayerInfo(false).PlayerId
    local rank = 0
    for i ,v in ipairs(self.mRankInfor) do
         if v.PlayerId == myPlayerId then
             rank = i
             break
         end
    end

    local str

    if rank == 0 then
        str = string.format("{ff0000}" .. TR("未上榜") .. "    {ffffff}%s", NetworkResData:getPlayerInfo(false).PlayerName)
    else
        str = string.format("{fbfe00}" .. TR("第%d名") .. "    {ffffff}%s", rank, NetworkResData:getPlayerInfo(false).PlayerName)
    end

    local myRankLable =  ui.newLabel({
        text = str,
        font = _FONT_PANGWA,
        size = 26,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
    })
    self.mBgSprite:addChild(myRankLable)
    myRankLable:setPosition(cc.p(bgSize.width * 0.45,bgSize.height * 0.1))


    --奖励
    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(bgSize.width * 0.9,bgSize.height * 0.8))
    tempListView:setPosition(cc.p(bgSize.width * 0.07, bgSize.height * 0.15))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)
    self.mBgSprite:addChild(tempListView)


    for i , v in ipairs(self.mRankInfor) do
        local cellSize = cc.size(bgSize.width * 0.9, bgSize.height * 0.3)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        --local imageName = (i == 1 and "jd_9.png") or (i == 2 and "jd_10.png") or (i == 3 and "jd_11.png") or "c_80.png"
        --local bgSprite = cc.Sprite:create(imageName)
        --cell:addChild(bgSprite)
        --bgSprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))

        -- 排名
        local tempSprite = cc.Sprite:create("c_60.png")
        tempSprite:setScale(0.5)
        tempSprite:setPosition(cc.p(cellSize.width * 0.07, cellSize.height / 2))
        cell:addChild(tempSprite)

        local lineSprite = ui.newSprite("c_19.png")
        lineSprite:setPosition(cc.p(cellSize.width / 2,5))
        lineSprite:setScale(0.8)
        cell:addChild(lineSprite)

        --排名
        if i <  4 then
            local rankImage = {"dwdh_3.png","dwdh_4.png","dwdh_5.png" }
            local rank = cc.Sprite:create(rankImage[i])
            cell:addChild(rank)
            rank:setPosition(cc.p(cellSize.width * 0.06, cellSize.height * 0.5))
        else
            local labelAtlasRank = ui.newLabel({
                text = tostring(i),
                font = _FONT_BUTTON,
                size = 30,
                color = cc.c3b(245,197,53),
                outlineColor = ColorList.ccOutline,
                needOutLine = true,
            })
            cell:addChild(labelAtlasRank)
            labelAtlasRank:setPosition(cc.p(cellSize.width * 0.06, cellSize.height * 0.5))
        end

        --头像
        local heroHead = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, modelId = tonumber(v.HeadImageId), cardShowAttrs = { CardShowAttr.eBorder}})
        heroHead:setPosition(cc.p(cellSize.width * 0.2, cellSize.height * 0.5))
        heroHead:setScale(0.8)
        cell:addChild(heroHead)

        --等级
        local lv = ui.newLabel({
            text = string.format("%d",v.Lv),
            font = _FONT_PANGWA,
            size = 20,
            needOutLine = true,
        })
        cell:addChild(lv)
        lv:setPosition(cc.p(cellSize.width * 0.2, cellSize.height * 0.15))

        --名字
        local name = ui.newLabel({
            text = v.Name,
            font = _FONT_PANGWA,
            size = 22,
            needOutLine = true
        })
        cell:addChild(name)
        name:setAnchorPoint(cc.p(0,0.5))
        name:setPosition(cc.p(cellSize.width * 0.27, cellSize.height * 0.65))

        --战力
        local atk = ui.newLabel({
            text = string.format("{fbfe00}" .. TR("战力:%s"), NumberToBigUnit(v.FAP)),
            font = _FONT_PANGWA,
            size = 22,
            needOutLine = true
        })
        cell:addChild(atk)
        atk:setAnchorPoint(cc.p(0,0.5))
        atk:setPosition(cc.p(cellSize.width * 0.27, cellSize.height * 0.35))

        --星星
        local star = ui.newLabel({
            text = string.format("{c_30.png}%d",v.WeekStarCount),
            font = _FONT_PANGWA,
            size = 22,
            needOutLine = true,
        })
        cell:addChild(star)
        star:setAnchorPoint(cc.p(0,0.5))
        star:setPosition(cc.p(cellSize.width * 0.55, cellSize.height * 0.5))
--
        --按钮
        local buttonInfor = {
            {
                --占领
                normalImage   = "c_8.png",
                text = TR("阵容"),
                fontSize = 24,
                textColor = ColorList.ccBtnText,
                outlineColor = ColorList.ccOutline,
                clickAction = function()
                    LoadingWait:begin(self)    --
                    HttpRequest("Slot", "SlotFormations", {v.PlayerId},
                        function(event)
                            LoadingWait:ends()
                            if event and event.Status == 0 then
                                local tempLayer = require("Formation.PlayerFormationLayer").new({
                                    isMyself = false,        -- 是不是玩家自己
                                    formationInfo = event.Value, -- 阵容信息
                                    battleSkills = event.SkillInfos,     -- 上阵的主角技能
                                    combatPet = event.Value.CombatPet,
                                    playerLv = event.Value.PlayerInfo.Lv,           -- 玩家等级
                                })
                                cc.Director:getInstance():getRunningScene():addChild(tempLayer, 256)
                                tempLayer:setPosition(cc.p(0, 0))
                            end
                        end)
                end,
                position = cc.p(cellSize.width *  0.85, cellSize.height * 0.5),
            },
        }

        table.foreach(buttonInfor, function(i, var)
            local pButton = ui.newButton(var)
            cell:addChild(pButton)
        end)
     tempListView:pushBackCustomItem(cell)
    end
end

return XzyyRankLayer