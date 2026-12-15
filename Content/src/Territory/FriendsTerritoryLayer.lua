--[[
-- 文件名：FriendsTerritoryLayer.lua
-- 描述：好友领地选择界面
-- 创建人：杨科
-- 创建时间：2015.05.19
--]]

local Ctrl = require("Common.Ctrl")

local FriendsTerritoryLayer = class("FriendsTerritoryLayer", function(params)
params = params or {}
params.title = params.title or TR("好友领地")
return require("Territory.HeroListBaseLayer").new(params)
end)


--[[
params:
{
[data]: 好友灭火信息
{
PlayerId:玩家Id
Name:玩家名称
Lv:玩家等级
HeadImageId:头像Id
OutTime:离线时间
FriendsFireInfo:玩家领地状态
[
NodeId:着火节点
IsFire:是否着火
Reward:灭火奖励
]
}
}
--]]
function FriendsTerritoryLayer:ctor(params)
    self.mData = params and params.data
end

function FriendsTerritoryLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        if self.mData then
            self:setData(ret.Value.FriendsFireInfo)
            self.mPageView:reloadData()
        else
        -- 请求数据
        self:requestFriendsTerritoryInfo()
    end
end
end

local function offlineTimeFormat(time)
local oneMinute = 60
local oneHour = 60 * oneMinute
local oneDay = 24 * oneHour
local oneMonth = 30 * oneDay

local text

if time < oneMinute then
    text = ""
elseif time < oneHour then
text = string.format(TR("%s分钟"), math.floor(time / oneMinute))
elseif time < oneDay then
text = string.format(TR("%s小时"), math.floor(time / oneHour))
elseif time < oneMonth then
text = string.format(TR("%s天"), math.floor(time / oneDay))
else
text = string.format(TR("%s月"), math.floor(time / oneMonth))
end

return text
end

function FriendsTerritoryLayer:createItemContext(node, friendData, frameBatchNode)
    local itemSize = node:getContentSize()
    local nodePos = cc.p(node:getPosition())

    -- 头像
    local card = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = false,
    })
    card:setPosition(80, itemSize.height / 2)
    node:addChild(card)

    card:setHero({
    HeroModelId = friendData.HeadImageId,
    }, {CardShowAttr.eBorder,})

    local heroNameLabel = ui.newLabel{
    text        = string.format("%s  lv%s", friendData.Name, friendData.Lv),
    font        = _FONT_DEFAULT,
    color       = ColorList.ccBlue,
    needShadow  = true,
    size        = 28,
    x           = 135,
    y           = itemSize.height / 2 + 45,
    }
    heroNameLabel:setAnchorPoint(cc.p(0, 1))
    node:addChild(heroNameLabel)

    -- "拥有领地:"
    local height1 = itemSize.height / 2 + 45 - 50
    local tmpLabel = ui.newLabel({
    text        = TR("拥有领地:"),
    font        = _FONT_PANGWA,
    size        = 24,
    x           = 135,
    y           = height1,
    needOutLine = true,
    })
    tmpLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(tmpLabel)


    --计算玩家拥有领地的数量
    local count = 0
    for k,v in pairs(CrusadeNodeModel.items) do
        for x,y in pairs(v) do
            if y.ID < friendData.TowerCount then
                count = count + 1
            end
        end
    end

    -- 拥有数量
    local haveCntLabel = ui.newLabel{
    text        = count,
    size        = 24,
    font        = _FONT_PANGWA,
    color       = cc.c3b(0xf5,0xc5,0x35),
    x           = 260,
    y           = height1 - 2,
    needOutLine = true,
    }
    haveCntLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(haveCntLabel)

    local fireCount = 0
    for _, v in ipairs(friendData.FriendsFireInfo) do
        if v.IsFire > 0 then
            fireCount = fireCount + 1
        end
    end

    if fireCount > 0 then
        local fireFlag = cc.Sprite:create("ldzt_1.png")
        fireFlag:setPosition(15, 22)
        card:addChild(fireFlag)

        -- "着火领地:"
        local height2 = itemSize.height / 2 + 45 - 80
        local tmpLabel = ui.newLabel({
        text        = TR("着火领地:"),
        font        = _FONT_PANGWA,
        size        = 24,
        x           = 135,
        y           = height2,
        needOutLine = true,
        })
        tmpLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(tmpLabel)

        -- 着火数量
        local fireCntLabel = ui.newLabel{
        text        = tostring(fireCount),
        size        = 24,
        font        = _FONT_PANGWA,
        color       = cc.c3b(0xf5,0xc5,0x35),
        x           = 260,
        y           = height2 - 2,
        needOutLine = true,
        }
        fireCntLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(fireCntLabel)
    end

    local btn = ui.newButton{
    text        = fireCount > 0 and TR("去灭火") or TR("进入领地"),
    normalImage = fireCount > 0 and "c_151.png" or "c_7.png",
    position    = cc.p(400, 50),
    clickAction = function ()
    -- Todo:进入好友领地
    game.replaceScene(require("Territory.TerritoryMapScene").new
    {
    isFriend = true,
    friendTerritoryData = friendData,
    })
end
}
node:addChild(btn)

-- 离线时长
if friendData.OutTime and friendData.OutTime > 60 then
    local offlineTimeLabel = ui.newLabel{
    text       = TR("离线") .. offlineTimeFormat(friendData.OutTime),
    size       = 22,
    font       = _FONT_DEFAULT,
    x          = 360,
    y          = itemSize.height / 2 + 15,
    needShadow = true,
    }
    offlineTimeLabel:setAnchorPoint(cc.p(0, 0))
    node:addChild(offlineTimeLabel)
end
end


--[[--------------- 网络 ---------------]]--
-- 请求所有好友领地简要信息
function FriendsTerritoryLayer:requestFriendsTerritoryInfo()
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "FriendsInfo", nil, handler(self, self.responseFriendsTerritoryInfo))
end

--
function FriendsTerritoryLayer:responseFriendsTerritoryInfo(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        dump(ret)
        self:setData(ret.Value.FriendsFireInfo)
        self.mPageView:reloadData()
    end
end

return FriendsTerritoryLayer
