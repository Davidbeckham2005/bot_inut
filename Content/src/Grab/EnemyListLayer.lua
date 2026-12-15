--[[
文件名：EnemyListLayer
描述： 夺宝仇人列表
创建人：黄涛（大）
创建时间：2014.06.03
-- ]]

local EnemyListLayer = class("EnemyListLayer", function()
return display.newLayer()
end)


function EnemyListLayer:ctor()
    -- 列表中的条目信息
    self.listItemInfo = {}
    for i = 1, 10 do
        table.insert(self.listItemInfo, {
        normalImage = "db_009.png",
        -- text = "夺宝",
        -- fontSize = 34,
        -- textColor = ccc3(255, 0, 0),
        clickAction = function()
        print("按下夺宝按钮")
    end,

    LV = "LV:119",
    pName = "Đối Thủ",
    FAP = TR("战力："..1231241),
    percent = TR("概率极低"),
    })
end
self.mBg = display.newSprite("wj_010.png")

self.mEnemyBg = display.newSprite("db_015.png")
self.mEnemyBg:setScale(Adapter.MinScale)
self.mEnemyBg:setPosition(Adapter.AutoPos(480, 76))
self.mEnemyBg:setAnchorPoint(ccp(0.5, 0))
self:addChild(self.mEnemyBg)

self:createTableview()

end

function EnemyListLayer:createTableview()
    local cellSize = ui.getImageSize("db_009.png")
    -- 设置cell的大小
    local function cellSizeHandler(table, idx)
    return cellSize.height * Adapter.MinScale, (cellSize.width+15) * Adapter.MinScale
end
-- 设置cell的总数
local function cellNumberHandler(table1)
return #self.listItemInfo
end
-- 设置cell上显示的内容
local function cellInTableHandler(table, idx)
print("FormationScene call cellInTableHandler index:", idx)
local cell = table:cellAtIndex(idx)
if cell == nil then
    cell = CCTableViewCell:new()
end
cell:removeAllChildrenWithCleanup()
--
local itemInfo = self.listItemInfo[idx + 1]
itemInfo.scaleX = Adapter.MinScale
itemInfo.scaleY =  Adapter.MinScale
itemInfo.position = Adapter.MinPos(cellSize.width / 2, cellSize.height / 2)
local pButton = ui.newControlButton(itemInfo)
pButton:setEnabled(false)
cell:addChild(pButton)

--等级、名字

local LvLable = CCLabelTTF:create(itemInfo.LV, _FONT_DEFAULT , Adapter.FontSize(18))
LvLable:setPosition(ccp(Adapter.MinPosX(30),Adapter.MinPosY(cellSize.height * 0.93)))
LvLable:setAnchorPoint(ccp(0, 0.5))
cell:addChild(LvLable)

local nameLable = CCLabelTTF:create(itemInfo.pName, _FONT_DEFAULT , Adapter.FontSize(18))
nameLable:setPosition(ccp(Adapter.MinPosX(100),Adapter.MinPosY(cellSize.height * 0.93)))
nameLable:setAnchorPoint(ccp(0, 0.5))
cell:addChild(nameLable)

local FAPLable = CCLabelTTF:create(itemInfo.FAP, _FONT_DEFAULT , Adapter.FontSize(18))
FAPLable:setPosition(ccp(Adapter.MinPosX(cellSize.width / 2),Adapter.MinPosY(cellSize.height * 0.22)))
FAPLable:setAnchorPoint(ccp(0.5, 0.5))
cell:addChild(FAPLable)

local percentLable = CCLabelTTF:create(itemInfo.percent, _FONT_DEFAULT , Adapter.FontSize(18))
percentLable:setPosition(ccp(Adapter.MinPosX(cellSize.width / 2),Adapter.MinPosY(cellSize.height * 0.16)))
percentLable:setAnchorPoint(ccp(0.5, 0.5))
cell:addChild(percentLable)

--抢夺按钮
local button = ui.newControlButton({
normalImage   = "c_007.png",
text = TR("反抢"),
fontSize = Adapter.FontSize(22),
textColor = ccc3(0, 0, 0),
anchorPoint = ccp(0.5, 0.5),
clickAction = function()
print("抢")
end,
position = Adapter.MinPos(cellSize.width / 2, cellSize.height * 0.08),
})
cell:addChild(button)

return cell
end

local enemyBgSize = self.mEnemyBg:getContentSize()
-- TableView
self.tableview = CCTableView:create(CCSize(Adapter.AutoScaleX * (enemyBgSize.width - 20), cellSize.height))
self.tableview:setPosition(Adapter.AutoPos(-2, 56))
self.tableview:setVerticalFillOrder(kCCTableViewFillTopDown)
self.tableview:setDirection(kCCScrollViewDirectionHorizontal)
self:addChild(self.tableview)

-- 设置TableView回调
self.tableview:registerScriptHandler(cellSizeHandler, CCTableView.kTableCellSizeForIndex)
self.tableview:registerScriptHandler(cellNumberHandler, CCTableView.kNumberOfCellsInTableView)
self.tableview:registerScriptHandler(cellInTableHandler, CCTableView.kTableCellSizeAtIndex)
self.tableview:reloadData()

local bgSize = self.mBg:getContentSize()
local originX = 0
local originY = 0
local spriteList = {
{
filePath    = "db_008.png",
anchorPoint = ccp(0, 0.5),
scaleX      = Adapter.MinScale,
scaleY      = Adapter.MinScale,
postion     = ccp(originX + bgSize.width * 0.06, originY + bgSize.height * 0.02),
},
{
filePath    = "db_008.png",
anchorPoint = ccp(0, 0.5),
scaleX      = Adapter.MinScale,
scaleY      = Adapter.MinScale,
postion     = ccp(originX + bgSize.width * 0.3, originY + bgSize.height * 0.02),
},
{
filePath    = "c_002.png",
anchorPoint = ccp(0, 0.5),
scaleX      = Adapter.MinScale,
scaleY      = Adapter.MinScale,
postion     = ccp(originX + bgSize.width * 0.54, originY + bgSize.height * 0.85),
},
{
filePath    = "c_002.png",
anchorPoint = ccp(0, 0.5),
scaleX      = Adapter.MinScale,
scaleY      = Adapter.MinScale,
postion     = ccp(originX + bgSize.width * 0.72, originY + bgSize.height * 0.85),
},
}
for i, var in ipairs(spriteList) do
local sprite = CCSprite:create(var.filePath)
sprite:setScaleX(var.scaleX)
sprite:setScaleY(var.scaleY)
sprite:setPosition(var.postion)
sprite:setAnchorPoint(var.anchorPoint)
self:addChild(sprite)
end

--耐力STA
self.STATTF  = CCLabelTTF:create(TR("耐力："..1320), _FONT_DEFAULT , Adapter.FontSize(20))
self.STATTF:setPosition(ccp(originX + bgSize.width * 0.08,originY + bgSize.height * 0.02))
self.STATTF:setAnchorPoint(ccp(0, 0.5))
self:addChild(self.STATTF)
--消耗
self.usedTTF  = CCLabelTTF:create(TR("寻宝消耗："..120), _FONT_DEFAULT , Adapter.FontSize(20))
self.usedTTF:setPosition(ccp(originX + bgSize.width * 0.32,originY + bgSize.height * 0.02))
self.usedTTF:setAnchorPoint(ccp(0, 0.5))
self:addChild(self.usedTTF)
--银币Silver
self.sliverTTF  = CCLabelTTF:create("2325", _FONT_DEFAULT , Adapter.FontSize(20))
self.sliverTTF:setPosition(ccp(originX + bgSize.width * 0.58,originY + bgSize.height * 0.85))
self.sliverTTF:setAnchorPoint(ccp(0, 0.5))
self:addChild(self.sliverTTF)
--铜币Copper
self.copperTTF  = CCLabelTTF:create("34634", _FONT_DEFAULT , Adapter.FontSize(20))
self.copperTTF:setPosition(ccp(originX + bgSize.width * 0.76,originY + bgSize.height * 0.85))
self.copperTTF:setAnchorPoint(ccp(0, 0.5))
self:addChild(self.copperTTF)

end

return EnemyListLayer
