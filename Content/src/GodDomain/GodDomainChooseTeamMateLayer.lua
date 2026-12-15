--[[
	文件名: GodDomainChooseTeamMateLayer.lua
	描述: 神域争霸组队邀请他人弹出页
	创建人: yuechunlin
	创建时间: 2016.6.17
--]]

local GodDomainChooseTeamMateLayer = class("GodDomainChooseTeamMateLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("组队邀请"),
    })
end)

function GodDomainChooseTeamMateLayer:ctor(params)
	-- 页面信息 请求网络
	self.mPageInfo = {}

	-- 初始化页面
    self:setUI()
    -- 获取信息
    self:getData()
end

function GodDomainChooseTeamMateLayer:setUI()
	-- 创建背景
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)
end

function GodDomainChooseTeamMateLayer:createListView()
	if not next(self.mPageInfo.FriendPlayer) and not next(self.mPageInfo.GuildPlayer) then
		local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无可组队玩家"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 250))
        self.mBgSprite:addChild(emptyHintSprite)
		return
	end

	-- 创建listView
    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 430))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(listView)

    -- 向listView添加数据
    local choooseList = self:figureChooseList()

    for i, v in ipairs(choooseList) do
        dump(v)

        listView:pushBackCustomItem(self:createCellView(i, v))
    end
end

function GodDomainChooseTeamMateLayer:createCellView(index, data)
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

    -- 标签图片
    local typePic = (data.type == 1 and "syzb_4.png" or "syzb_39.png")
    -- 标签
    local tempSprite = ui.newSprite(typePic)
    tempSprite:setPosition(cc.p(70,110))
    custom_item:addChild(tempSprite)

    -- 名字
    local nameLabel = ui.newLabel({
        text         = string.format("%s", data.Name),
        color        = ColorList.ccGreen,
        needOutLine  = true,
        font         = _FONT_PANGWA,
    })
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    nameLabel:setPosition(cc.p(160, 90))
    custom_item:addChild(nameLabel)

    -- 战斗力
    local fapLabel = ui.newLabel({
        text         = string.format(TR("战斗力: %s%s"), ColorList.green, NumberToBigUnit(data.FAP)),
        needOutLine  = true,
        font         = _FONT_PANGWA,
    })
    fapLabel:setAnchorPoint(cc.p(0, 0.5))
    fapLabel:setPosition(cc.p(160, 50))
    custom_item:addChild(fapLabel)

    local stateString = ""
    if data.State == 1 then
        stateString = TR("#F6D908（队伍中）")
    elseif data.State == 2 then
        stateString = TR("#F6D908（匹配中）")
    elseif data.State == 3 then
        stateString = TR("#F6D908（战场中）")
    end

    local stateLabel = ui.newLabel({
        text         = stateString,
        needOutLine  = true,
        font         = _FONT_PANGWA,
    })
    stateLabel:setPosition(cc.p(500,70))
    custom_item:addChild(stateLabel)

    -- 邀请按钮
    local inviteBtn = ui.newButton({
        normalImage = "c_8.png",
        position    = cc.p(650, 70),
        text        = TR("邀 请"),
        fontSize    = 24,
        clickAction = function (pSender)
			self:invite(data.PlayerId)
        end
    })
    custom_item:addChild(inviteBtn)

    if data.State ~= 0 then
        inviteBtn:setEnabled(false)
    end

    return custom_item
end

-- 构造邀请列表
function GodDomainChooseTeamMateLayer:figureChooseList()
	local choooseList = {}

	for _, v in ipairs(self.mPageInfo.FriendPlayer) do
        local item = clone(v)
        item.type = 1
        table.insert(choooseList, item)
    end
    for _, v in ipairs(self.mPageInfo.GuildPlayer) do
        local isExist = false
        for _, vv in ipairs(choooseList) do
            if v.PlayerId == vv.PlayerId then
                isExist = true
                break
            end
        end
        if not isExist then
            local item = clone(v)
            item.type = 2
            table.insert(choooseList, item)
        end
    end
    table.sort(choooseList, function(a, b)
        return a.FAP > b.FAP
    end)

    table.sort(choooseList, function(a, b)
        return a.State < b.State
    end)

    return choooseList
end

--------------------------------网络相关------------------------------------
function GodDomainChooseTeamMateLayer:getData()
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "GetFriendsOrGuildMembers", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	self.mPageInfo = retVal.Value

        	self:createListView()
        end
    end)
end

function GodDomainChooseTeamMateLayer:invite(PlayerId)
    LoadingWait:begin(self)
    HttpRequest("GodDomainTeam", "InviteFriends", {PlayerId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	ui.showFlashView({text = TR("发送组队邀请成功")})
        end
    end)
end

return GodDomainChooseTeamMateLayer