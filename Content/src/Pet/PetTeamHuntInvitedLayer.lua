--[[
文件名: PetTeamHuntInvitedLayer.lua
描述: 狩猎邀请页面
创建人: yuechunlin
创建时间: 2017.03.20
-- ]]

local PetTeamHuntInvitedLayer = class("PetTeamHuntInvitedLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("组队邀请"),
    })
end)

--初始化页面
function PetTeamHuntInvitedLayer:ctor(params)
    -- 创建背景
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    local tempInfo = {
        {
            normalImage = "c_76.png",
            text        = TR("一键邀请"),
            position    = cc.p(self.mBgSize.width * 0.3, 45),
            clickAction = function ( ... )
                LoadingWait:begin()
                HttpRequest("TeamhuntInfo", "InviteFriendsForOneKey", {}, function( retVal )
                    LoadingWait:ends()
                    if retVal and retVal.Status == 0 then
                        ui.showFlashView({text = TR("发送组队邀请成功")})
                    end
                    self:removeFromParent()
                end)
            end
        },
        {
            normalImage = "c_76.png",
            text        = TR("全服邀请"),
            position    = cc.p(self.mBgSize.width * 0.7, 45),
            clickAction = function ( ... )
                LoadingWait:begin()
                HttpRequest("TeamhuntInfo", "InviteAll", {}, function( retVal )
                    LoadingWait:ends()
                    if retVal and retVal.Status == 0 then
                        ui.showFlashView({text = TR("发送组队邀请成功")})
                    end
                    self:removeFromParent()
                end)
            end
        }
    }
    for i,v in ipairs(tempInfo) do
        local tempBtn = ui.newButton(v)
        self.mBgSprite:addChild(tempBtn)
    end

    self:getFriendsOrGuildMembers()
end

function PetTeamHuntInvitedLayer:createListView(data)
    -- 创建listView
    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 370))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 80))
    self.mBgSprite:addChild(listView)

    -- 向listView添加数据
    local choooseList = {}
    for _, v in ipairs(data.FriendPlayer) do
        local item = clone(v)
        item.type = 1
        table.insert(choooseList, item)
    end

    for _, v in ipairs(data.GuildPlayer) do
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

    if not next(choooseList) then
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
    else
        for i, v in ipairs(choooseList) do
            listView:pushBackCustomItem(self:createHeadView(i, v))
        end
    end
end

function PetTeamHuntInvitedLayer:createHeadView(index, data)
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

    -- 邀请按钮
    local inviteBtn = ui.newButton({
        normalImage = "c_8.png",
        position    = cc.p(650, 70),
        text        = TR("邀 请"),
        fontSize    = 24,
        clickAction = function (pSender)
            self:inviteFriends(data.PlayerId)
        end
    })
    custom_item:addChild(inviteBtn)

    return custom_item
end

--------------------------网络相关---------------------------------------
function PetTeamHuntInvitedLayer:getFriendsOrGuildMembers()
    LoadingWait:begin()
    HttpRequest("TeamhuntInfo", "GetFriendsOrGuildMembers", {}, function( retVal )
        if retVal and retVal.Status == 0 then
            self:createListView(retVal.Value)
        end
        LoadingWait:ends()
    end)
end

function PetTeamHuntInvitedLayer:inviteFriends(uuid)
    LoadingWait:begin()
    HttpRequest("TeamhuntInfo", "InviteFriends", {uuid}, function( retVal )
        if retVal and retVal.Status == 0 then
            ui.showFlashView({text = TR("发送组队邀请成功")})
        end
        LoadingWait:ends()
    end)
end

return PetTeamHuntInvitedLayer