--[[
	文件名: GodDomainEndPopLayer.lua
	描述: 神域争霸结束页面
	创建人: wangzhi
	创建时间: 2016.7.6
--]]

local GodDomainEndPopLayer = class("GodDomainEndPopLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("战绩"),
        onCloseCallback = function ( ... )
            GodDomainHelper:clearUpBattleResult()
            game.replaceScene(require("GodDomain.GodDomainStartScene").new())
        end
    })
    return layer
end)

function GodDomainEndPopLayer:ctor(params)
    self.mPageInfo = {}                       -- 页面数据
    self.mWinTeam  = params.pageInfo.WinTeam  -- 胜利队伍名
 
    local teamKey = {GodDomainHelper.teamA, GodDomainHelper.teamB}
    table.sort(teamKey, function ( l, r )
        return l == GodDomainHelper.myTeamName
    end)

    for i,v in ipairs(teamKey) do
        local tempData = {
            members = params.pageInfo and params.pageInfo[v],
            isWin   = (params.pageInfo.WinTeam == v),
            team    = v,
        }

        -- 按照荣誉点排序
        table.sort(tempData.members, function ( l, r )
            return l.Glory > r.Glory
        end)

        table.insert(self.mPageInfo, tempData)
    end

	self:setUI()
end

function GodDomainEndPopLayer:setUI()
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)
    
    -- 确定按钮
    local OkBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("确 定"),
        clickAction = function()
            GodDomainHelper:clearUpBattleResult()
            game.replaceScene(require("GodDomain.GodDomainStartScene").new())
        end
    })
    OkBtn:setPosition(cc.p(self.mBgSize.width * 0.5, 40))
    self.mBgSprite:addChild(OkBtn)
    
    -- 列表
    self:createListView()
end

function GodDomainEndPopLayer:createListView()
	-- 辅助函数：快捷添加Label
    local function addLabel(parent, anchor, pos, strText, textSize, textColor)
        local label = ui.newLabel({
            text            = strText, 
            color           = textColor, 
            size            = textSize, 
            x               = pos.x, 
            y               = pos.y, 
            needOutLine     = true,
            font            = _FONT_PANGWA,
        })
        label:setAnchorPoint(anchor)
        parent:addChild(label)
    end

    -- 显示标题栏
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(70,  self.mBgSize.height - 90), TR("玩家名字"), 25)
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(210, self.mBgSize.height - 90), TR("区服"), 25)
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(360, self.mBgSize.height - 90), TR("等级"), 25)
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(460, self.mBgSize.height - 90), TR("击败"), 25)
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(560, self.mBgSize.height - 90), TR("占点"), 25)
    addLabel(self.mBgSprite, cc.p(0, 0.5), cc.p(660, self.mBgSize.height - 90), TR("荣誉"), 25)

    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 330))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 75))
    self.mBgSprite:addChild(listView)

    -- 显示战绩列表
    local cellSize = cc.size(self.mBgSize.width * 0.95, 35)
    for _,v in ipairs(self.mPageInfo) do
        local teamLayout = ccui.Layout:create()

        local teamLayoutSize = cc.size(cellSize.width, cellSize.height * cc.clampf(#v.members, 2, 5))
        teamLayout:setContentSize(teamLayoutSize)

        local markImage  = (v.isWin == true and "syzb_7.png" or "syzb_6.png")
        local markSprite = ui.newSprite(markImage)
        markSprite:setAnchorPoint(cc.p(0, 1))
        markSprite:setPosition(cc.p(0, teamLayoutSize.height))
        teamLayout:addChild(markSprite)

        local strColor = (v.isWin == true and ColorList.ccGreen or ColorList.ccRed)

        for i, item in ipairs(v.members) do
            local layout = ccui.Layout:create()
            layout:setContentSize(cellSize)
            layout:setAnchorPoint(cc.p(0, 1))
            layout:setPosition(cc.p(0, teamLayoutSize.height - (i - 1) * cellSize.height))

            local actuallyColor = strColor
            if item.Name and item.Name == NetworkResData:getPlayerInfo().PlayerName then
                actuallyColor = ColorList.ccGold
            end
    
            addLabel(layout, cc.p(0, 0.5), cc.p(50,  cellSize.height * 0.5), item.Name, 22, actuallyColor)
            addLabel(layout, cc.p(0, 0.5), cc.p(190, cellSize.height * 0.5), "["..item.ServerName.."]", 22, actuallyColor)
            addLabel(layout, cc.p(0, 0.5), cc.p(340, cellSize.height * 0.5), item.Lv, 22, actuallyColor)
            addLabel(layout, cc.p(0, 0.5), cc.p(440, cellSize.height * 0.5), item.KillNum, 22, actuallyColor)
            addLabel(layout, cc.p(0, 0.5), cc.p(540, cellSize.height * 0.5), item.OccupyResNum, 22, actuallyColor)
            addLabel(layout, cc.p(0, 0.5), cc.p(640, cellSize.height * 0.5), item.Glory, 22, actuallyColor)

            teamLayout:addChild(layout)
        end
        listView:pushBackCustomItem(teamLayout)
    end
end

return GodDomainEndPopLayer