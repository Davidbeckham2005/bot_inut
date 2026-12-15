--[[
文件名：Gem.GemSelectLayer.lua
描述：宝石上阵界面
创建人：xiaoxiang
创建时间：2016.1.25
-- ]]

--[[HttpRequest("Player", "Test_AddResource", {"2000,20001001,100"},
function()

end
)]]

local GemSelectLayer = class("GemSelectLayer", function()
local self
self = require("Common.ModalColorLayer").new({
color4B = cc.c4b(0, 0, 0, 120),
title = TR("灵石更换"),
bgImage = "c_36.png",
closeBtnImage = "c_15.png",
onCloseCallback = function()
--关闭按钮执行不同的操作
self:removeFromParent()
end
})
return self
end)

--[[

参数 slotID    更换的 宝石 slot id
gemLimit  替换的宝石的 limit
callBack  界面被关闭时的回调函数
]]

function GemSelectLayer:ctor(slotID,gemLimit,callBack)
    require("Config.GemModel")
    self.callBack = callBack

    self.slotID = slotID
    --
    local tempSprite = cc.Sprite:create("c_20.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.85))
    self.mBgSprite:addChild(tempSprite)

    --
    tempSprite = cc.Sprite:create("c_72.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.88))
    self.mBgSprite:addChild(tempSprite)

    --获取玩家 当前 slot id 可以上阵的宝石
    local gemList = clone(NetworkResData:getGemList({gemLimit = gemLimit}))

    --查找宝石的上阵信息
    self:gemSlotInfo(gemList)

    --按等级排序
    table.sort( gemList, function( a,b )
    -- body
    if a.heroModelID and not b.heroModelID then
        return true
    elseif not a.heroModelID and b.heroModelID then
    return false
end
    return (a.Lv or 0) > (b.Lv or 0)
end )

--每页显示6个宝石
local list6 = {}
for k,v in pairs(gemList) do
    --忽略掉这个卡槽上的灵石
    if v.slotID ~= self.slotID then
        if not list6[#list6] then
            list6[#list6 + 1] = {}
        elseif #list6[#list6] >= 6 then
        list6[#list6 + 1] = {}
    end
    table.insert(list6[#list6],v)
end
end

local view = require("Common.PageView").new({
dataset= list6,
pageSize = cc.size(960,440),
cellHandler = function( parent, index, list )
-- body
parent:addChild(self:createPage(list6[index]))
end,
})

view:setPosition(90,60)
self.mBgSprite:addChild(view)

--没有可用的宝石显示提示
if #list6 == 0 then
    local function noneTip( parent )
    local slotTypeNames = {
        [1] = "Đá Bạo Kích",
        [2] = "Đá Né",
        [3] = "Đá Đỡ",
        [4] = "Đá Công",
        [5] = "Đá Thủ",
        [6] = "Đá HP",
    }
    local otherGems = NetworkResData:getGemList({unbattle = true}) or {}
    local otherCount = #otherGems
    local tipText = TR("没有可装备的灵石")
    local tipSize = 40
    if otherCount > 0 and slotTypeNames[gemLimit] then
        tipText = string.format("Ô này cần %s\n(Kho có %d đá loại khác,\nhãy chọn ô khác hoặc Trang Bị Nhanh)", slotTypeNames[gemLimit], otherCount)
        tipSize = 24
    end
    local sprite = cc.Sprite:create("c_136.png")
    local label = ui.newLabel({
    text = tipText,
    size = tipSize,
    outlineSize = 3,
    needOutLine = true,
    font = _FONT_PANGWA,
    dimensions = cc.size(520, 0),
    align = ui.TEXT_ALIGN_CENTER,
    })
    label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
    sprite:addChild(label)
    sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
    parent:addChild(sprite)
    --sprite:setScale(0.8)

    parent.noneTipSprite = sprite
end

noneTip(self.mBgSprite)
end

end

--创建一页6个宝石的详细信息宝石
function GemSelectLayer:createPage( gemInfo )
    -- body

    local layout = ccui.Layout:create()
    layout:setContentSize(cc.size(950,500))

    local posVec = {
    cc.p(60,370),cc.p(540,370),
    cc.p(60,230),cc.p(540,230),
    cc.p(60,80),cc.p(540,80),
    }

    for k,v in pairs(gemInfo) do
        local item = self:createGemItem(v)
        item:setPosition(posVec[k])
        layout:addChild(item)

        --前4个需要加分割线
        if k <= 4 then
            local line = cc.Sprite:create("c_40.png")
            layout:addChild(line)
            line:setScaleX(1.9)
            line:setPosition(posVec[k].x + 180,posVec[k].y - 70)
        end
    end

    return layout
end

--创建一个宝石的详细信息
function GemSelectLayer:createGemItem( gemInfo )
    -- body

    local item = cc.Node:create()
    --创建cardnode
    local cardNode = createCardNode({resourceTypeSub = ResourcetypeSub.eGem,
    modelId = gemInfo.ModelId,
    cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eLevel,},
    instanceData = gemInfo,
    })
    item:addChild(cardNode)

    --找到宝石的详细属性
    local info = GemModel.items[gemInfo.ModelId]
    if not info then
        return item
    end


    local function createAttrItem( attr,addNum )
    local node = cc.Node:create()
    -- body
    --找到属性的描述
    local attrName = FightattrName[tonumber(attr)] .. ":"
    local attrNameLabel = ui.newLabel({
    text = attrName,
    font = _FONT_BUTTON,
    size = 20,
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    outlineSize = 2,
    needOutLine = true,
    })
    attrNameLabel:setAnchorPoint(cc.p(0,0.5))
    node:addChild(attrNameLabel)

    --数值的背景图
    local bgSprite = cc.Sprite:create("dz_4.png")
    node:addChild(bgSprite)
    bgSprite:setAnchorPoint(cc.p(0,0.5))
    bgSprite:setPositionX(attrNameLabel:getContentSize().width)


    --创建数值
    local attrNumLable = ui.newLabel({
    text = addNum,
    font = _FONT_BUTTON,
    size = 20,
    color = ColorList.ccWhite,

    })
    attrNumLable:setAnchorPoint(cc.p(0,0.5))
    attrNumLable:setPosition(15,bgSprite:getContentSize().height * 0.5)
    bgSprite:addChild(attrNumLable)


    return node
end

--找到宝石增加的属性
local addAttr = {}
local addAttrStr = info.attrStr:split(",")
--找到名字
local name = info.name

--创建名字
local nameLable = ui.newLabel({
text = name,
x = 50,
y = 40,
font = _FONT_BUTTON,
size = 24,
color = ColorList.ccGold,--GetColorByQuality(info.quality, 1),
outlineColor = ColorList.ccOutline,
outlineSize = 2,
needOutLine = true,
})
nameLable:setAnchorPoint(cc.p(0,0.5))
item:addChild(nameLable)

local posY = 0

--增加三个属性的宝石 调整下界面
if #addAttrStr == 3 then
    posY = posY + 10
    nameLable:setPositionY(nameLable:getPositionY() + 10)
end



for k,v in pairs(addAttrStr) do
    local addInfo = v:split("|")
    local attrItem = createAttrItem(addInfo[1],addInfo[2])
    attrItem:setPosition(50,posY)
    posY = posY - 30
    item:addChild(attrItem)
end

--创建确定替换按钮
local confirmBt = ui.newButton({
normalImage = "c_7.png",
text = TR("确定"),
fontSize = 25,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
outlineSize = 2,
clickAction = function()
self.callBack(gemInfo.Id)
end
})
item:addChild(confirmBt)
confirmBt:setPosition(320,0)

--如果该钻石有上阵信息
local heroID,slotID = gemInfo.heroModelID,gemInfo.slotID
if heroID and HeroModel.items[heroID] then
    --找到英雄的名字
    local heroName = HeroModel.items[heroID].name
    --创建装备于
    local heroLable = ui.newLabel({
    text = heroName .. ColorList.white .. TR("装备"),
    font = _FONT_BUTTON,
    needOutLine = true,
    font = _FONT_PANGWA,
    color = ColorList.ccPurple,
    })
    item:addChild(heroLable)
    heroLable:setPosition(320,40)
end


return item
end

--找到宝石的slot信息  如果有使用者的信息 则返回信息
function GemSelectLayer:findGemSlotInfo( gemID )
    -- body
    local fomationInfo = NetworkResData:getFormationInfo(false)
    for k,v in pairs((fomationInfo and fomationInfo.SlotInfos) or {}) do
        for x,y in pairs(v.Gem or {}) do
            if y.Id then
                if y.Id == gemID then
                    return v.HeroModelId,v.SlotId
                end
            end
        end
    end

end

--查找宝石的上阵信息 在表中添加  heroModelID 和  slotID
function GemSelectLayer:gemSlotInfo( gemList )
    -- body
    for k,v in pairs(gemList) do
        local heroModelID,slotid = self:findGemSlotInfo(v.Id)
        if heroModelID then
            v.heroModelID = heroModelID
            v.slotID = slotid
        end
    end
end


return GemSelectLayer
