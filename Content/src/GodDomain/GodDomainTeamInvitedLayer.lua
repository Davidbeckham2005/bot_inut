--[[
文件名: GodDomainTeamInvitedLayer.lua
描述: 界域争霸查看邀请列表
创建人: yuechunlin
创建时间: 2017.01.09
-- ]]

local GodDomainTeamInvitedLayer = class("GodDomainTeamInvitedLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("查看邀请"),
    })
end)

--初始化页面
function GodDomainTeamInvitedLayer:ctor(params)
	-- 邀请列表
	self.mTeamList = params.InviteInfo or {}

	-- 界面
    self:setUI()
end

function GodDomainTeamInvitedLayer:setUI()
	-- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    -- 创建listView
    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 430))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(listView)

    for i, v in ipairs(self.mTeamList) do
        listView:pushBackCustomItem(self:createCellView(i, v))
    end
end

function GodDomainTeamInvitedLayer:createCellView(index, data)
    -- 创建layout
    local custom_item = ccui.Layout:create()
    
    local cellSize = cc.size(self.mBgSize.width * 0.95, 140)
    custom_item:setContentSize(cellSize)

    local bgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    local bgIdx = index % 3 == 0 and 3 or index % 3

    local cellBgSprite = ui.newScale9Sprite(bgList[bgIdx])
    cellBgSprite:setPreferredSize(cellSize)
    cellBgSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
    custom_item:addChild(cellBgSprite)

    -- 头像
    local headSprite = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        cardShowAttrs   = {CardShowAttr.eBorder},
        modelId         = data.HeadImageId,
        fashionModelId  = data.FashionModelId,
        PVPInterLv      = data.PVPInterLv,
        callFunc        = function()
            showPlayerTeam(data.PlayerId)
        end
    })
    headSprite:setAnchorPoint(cc.p(0.5, 0.5))
    headSprite:setPosition(cc.p(100, 70))
    custom_item:addChild(headSprite)

    -- 名字
    local lvLabel = ui.newLabel({
        text         = string.format("%s", data.Name),
        color        = ColorList.ccGreen,
        font         = _FONT_PANGWA,
        needOutLine  = true,
    })
    lvLabel:setPosition(cc.p(160, 90))
    lvLabel:setAnchorPoint(cc.p(0, 0.5))
    custom_item:addChild(lvLabel)

    -- 战斗力
    local fapLabel = ui.newLabel({
        text        = string.format(TR("战斗力: %s%s"), ColorList.green, NumberToBigUnit(data.Fap)),
        color       = ColorList.ccWhite,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    fapLabel:setPosition(cc.p(160, 50))
    fapLabel:setAnchorPoint(cc.p(0, 0.5))
    custom_item:addChild(fapLabel)

    -- 加入队伍按钮
    local tempBtn = ui.newButton({
        normalImage = "c_8.png",
        position    = cc.p(650, 70),
        text        = TR("加 入"),
        fontSize    = 24,
        clickAction = function ()
            self:enterTeam(data.TeamId)
        end
    })
    custom_item:addChild(tempBtn)

    -- 标签图片
    local typePic = (data.Relation == 1 and "syzb_39.png" or "syzb_4.png")
    local tempSprite = ui.newSprite(typePic)
    tempSprite:setPosition(cc.p(70, 110))
    custom_item:addChild(tempSprite)

    return custom_item
end

---------------------------------网络相关------------------------------------
function GodDomainTeamInvitedLayer:enterTeam(teamId)
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "EnterTeam", {teamId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            -- 跳转至队伍
        	game.replaceScene(require("GodDomain.GodDomainStartScene").new())
        end
    end)
end

return GodDomainTeamInvitedLayer