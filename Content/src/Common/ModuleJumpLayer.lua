--[[
文件名：ModuleJumpLayer
描述：模块跳转页面(当升级时提示用户模块开启并跳转)
创建人：liaoyuangang
创建时间：2014.10.15
-- ]]

require("Config.GuideEventModel")

local ModuleJumpLayer = class("ModuleJumpLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
bgImage = "c_43.png",
title = TR("新功能开启"),
closeBtnImage = "",
}))
end)

local JumpInfoList = {
[101] = {pic = "sy_41.png", plistFile = "homeNaviBtn.plist", intro = TR("") }, -- 升到2级，触发新功能开启提示，跳转到大厅
[11860] = {pic = "c_119.png", intro = TR("【人物升级】开启")}, -- 升到5级，触发新功能开启提示，跳转到节点选择界面
[162] = {pic = "c_140.png", intro = TR("【人物突破】开启。")}, -- 升到8级，触发新功能开启提示，跳转到节点选择界面
[174] = {pic = "c_108.png", intro = TR("寻宝已开启，快去看看吧！") }, -- 升到10级，夺宝开启，触发新功能开启提示，跳转到大厅
[1901] = {pic = "sy_41.png", plistFile = "homeNaviBtn.plist", intro = TR("队伍中的第三个卡槽开启，快去看看吧！") }, -- 升到12级，队伍的第四个卡槽开启，触发新功能开启提示，跳转到大厅
[191] = {pic = "c_107.png", intro = TR("每日签到已开启，快去看看吧！") }, -- 升到13级，每日签到开启，触发新功能开启提示，跳转到大厅
[202] = {pic = "c_110.png", intro = TR("决斗已开启，快去看看吧！") }, -- 升到14级，决斗开启，触发新功能开启提示，跳转到大厅
[207] = {pic = "c_112.png", intro = TR("转化已开启，快去看看吧！") }, -- 升到15级，转化模块开启，触发新功能开启提示，跳到大厅
[212] = {pic = "c_118.png", intro = TR("精英战役已开启，快去看看吧！") }, -- 升到17级，精英战役开启，触发新功能开启提示，跳到大厅
[217] = {pic = "c_127.png", intro = TR("四魂神龛已开启，快去看看吧！") }, -- 升到18级，四魂神龛开启，触发新功能开启提示，跳到大厅
[221] = {pic = "c_117.png", intro = TR("白灵悟道已开启，快去看看吧！") }, -- 升到22级，白灵悟道开启
[225] = {pic = "c_116.png", intro = TR("每日任务已开启，快去看看吧！") }, -- 升到26级，每日任务开启
[228] = {pic = "c_115.png", intro = TR("公会已开启，快去看看吧！") }, -- 升到24级，公会开启
[231] = {pic = "c_114.png", intro = TR("勇闯金库已开启，快去看看吧！") }, -- 升到28级，勇闯金库开启
[235] = {pic = "c_121.png", intro = TR("【许愿】已开启，快去看看吧！")}, -- 升到32级，寻玉之愿开启
[241] = {pic = "c_120.png", intro = TR("【斗武大会】开启。") },
[7500] = {pic = "c_155.png", intro = TR("【神装秘库】开启")},  -- 升到30级，抽装备系统开启
[1631] = {pic = "c_182.png", intro = TR("【寻玉】开启。")},  -- 【寻玉】开启。
[261] = {pic = "c_187.png", intro = TR("【领地征讨】开启。")},  -- 【领地征讨】开启。
[1641] = {pic = "c_192.png", intro = TR("【挂机】开启。")},  -- 【挂机】开启。
[271] = {pic = "c_50045.png", intro = TR("【限时赏金】开启。")},
[281] = {pic = "c_193.png", intro = TR("【神秘宝藏】开启。")}, -- 【神秘宝藏】开启。
[311] = {pic = "c_198.png", intro = TR("【妖灵】开启。")}, -- 35级【妖灵】开启。
[301] = {pic = "c_197.png", intro = TR("【宝物合成】开启。")}, -- 31级【宝物合成】开启。
[311] = {pic = "c_188.png", intro = TR("【神兵地穴】开启。")}, -- 24级
[321] = {pic = "c_218.png", intro = TR("【七日大奖】开启。")}, -- 11级【七日大奖】开启。
[341] = {pic = "sy_125.png", intro = TR("【宠物】开启。")}, -- 11级【七日大奖】开启。
}

function ModuleJumpLayer:jumpToBattleNodeScene()
    -- 如果不是在指定模块升级的情况，需要跳转到战斗关卡页面
    local battleCache = require("Adventure.BattleDataCache")
    local function jumpScene()
    local battleInfo = battleCache:readBattleInfo()
    local chapterInfo = battleCache:readChapter(battleInfo.MaxChapterId)
    require("Config.BattleChapterModel")
    chapterInfo.ModelData = clone(BattleChapterModel.items[chapterInfo.ChapterModelId])
    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal, chapterInfo, battleInfo), "CCtransitionCrossFade", 0.1)
end

local isInited = battleCache:init()
if not isInited then
    LoadingWait:begin()
    HttpRequest("Battle", "GetBattleInfo", {1, 1}, function(response)
    LoadingWait:ends()
    if response.Status == 0 then
        --- 缓存数据
        battleCache:init() --- 缓存信息初始化
        battleCache:writeBattleInfo(response.Value.BattleInfo)
        battleCache:writeChapterList(response.Value.ChapterList)

        -- 跳转页面
        jumpScene()
    else
    self:removeFromParent()
    return
end
end)
else
-- 跳转页面
jumpScene()
end
end

function ModuleJumpLayer:ctor(closeCallback)
    self.closeCallback = closeCallback

    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if eventId ~= 101 then
        local otherGuideId = GuideMng:getOtherGuideId()
        if otherGuideId and otherGuideId ~= 0 then
            eventId = GuideMng:getGuideEventID(otherGuideId)
        else
        local _, _, _eventID = GuideMng:getAppendGuideInfo()
        eventId = _eventID
    end
end
local jumpInfo = JumpInfoList[eventId]

-- 新开启模块的图片标识
if jumpInfo and jumpInfo.plistFile and jumpInfo.plistFile ~= "" then
    cc.SpriteFrameCache:getInstance():addSpriteFrames(jumpInfo.plistFile)
    local tempSprite = cc.Sprite:createWithSpriteFrameName(jumpInfo.pic)
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.65))
    self.mBgSprite:addChild(tempSprite)
else
local tempSprite = cc.Sprite:create(jumpInfo and jumpInfo.pic or "sy_54.png")
tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.65))
self.mBgSprite:addChild(tempSprite)
end

local tempStr = GuideEventModel.items[eventId] and GuideEventModel.items[eventId].dialogList
if not tempStr or tempStr == "" then
    tempStr = jumpInfo and jumpInfo.intro or TR("没有找到对应模块信息")
end
-- 提示信息
local tempLabel = ui.newLabel({
text = tempStr,
font = _FONT_DEFAULT,
size = 24,
color = ColorList.ccBlack,
outlineColor = nil,
outlineSize = 0,
align = ui.TEXT_ALIGN_CENTER,
valign = ui.TEXT_VALIGN_CENTER,
x = self.mBgSize.width / 2,
y = self.mBgSize.height * 0.45,
dimensions = cc.size(self.mBgSize.width * 0.7, 80),      -- 显示区域大小，默认不设置大小
})
tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
self.mBgSprite:addChild(tempLabel)

-- 立即前往 按钮
self.mJumpBtn = ui.newButton({
normalImage = "c_7.png",
lightedImage = "c_7.png",
position = cc.p(self.mBgSize.width / 2, 120),
text = jumpInfo and TR("立即前往") or TR("关闭"),
fontSize = 24,
textColor = ColorList.ccWhite,
outlineColor = ColorList.ccOutline,
outlineSize = 2,
clickAction = function()
--- 新手引导逻辑
local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
if eventId == 101 then
    GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
elseif otherGuideId then
eventId = GuideMng:getGuideEventID(otherGuideId)
if eventId == 11860  -- 升到5级，触发新功能开启提示，跳转到节点选择界面
    or eventId == 162  -- 升到8级，触发新功能开启提示，跳转到节点选择界面
    or eventId == 221  -- 升到22级，鸣动之釜开启
    or eventId == 1641  -- 挂机开启
    or eventId == 271
    then
    GuideMng:addGuideOrdinal(otherGuideId)
    if self.closeCallback and eventId ~= 1641 and eventId ~= 271 then -- 挂机通过replacesScene跳到最新章节
        self.closeCallback()
        self:removeFromParent()
    else
    self:jumpToBattleNodeScene()
end
elseif eventId == 174 -- 升到10级，触发新功能开启提示，跳转到大厅
or eventId == 1901 -- 升到12级，队伍的第四个卡槽开启，触发新功能开启提示，跳转到大厅
or eventId == 191 -- 升到13级，触发新功能开启提示，跳转到大厅
or eventId == 202 -- 升到14级，触发新功能开启提示，跳转到大厅
or eventId == 207 -- 升到15级，触发新功能开启提示，跳到大厅
or eventId == 212 -- 升到17级，触发新功能开启提示，跳到大厅
or eventId == 217 -- 升到18级，触发新功能开启提示，跳到大厅
or eventId == 225 -- 升到26级，每日任务开启
or eventId == 228 -- 升到24级，公会开启
or eventId == 231 -- 升到28级，勇闯金库开启
or eventId == 235  -- 升到32级，寻玉之愿开启
or eventId == 241  -- 升到30级，斗武大会开启
or eventId == 7500 -- 升到30级，抽装备系统开启
or eventId == 1631 -- 【寻玉】开启。
or eventId == 311 -- 【血战妖域】开启。
or eventId == 261 -- 【领地征讨】开启。
or eventId == 281 -- 【神秘宝藏】开启。
or eventId == 311 -- 35级【妖灵】开启。
or eventId == 301 -- 宝物合成 开启
or eventId == 321 -- 七日大奖 开启
or eventId == 331 -- 30级【神器】开启。
or eventId == 341
then
GuideMng:addGuideOrdinal(otherGuideId)
game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
else
if self.closeCallback then
    self.closeCallback()
end

self:removeFromParent()
end
else
local guideID, ordinal, eventID = GuideMng:getAppendGuideInfo()
if eventID == 341 then
    GuideMng:addGuideOrdinal(guideID)
end

if self.closeCallback then
    self.closeCallback()
end

self:removeFromParent()
end
--- 新手引导逻辑结束
end,
})
self.mBgSprite:addChild(self.mJumpBtn)

-- 播放提示音
self:playGuideSound()
end

-- 播放提示音
function ModuleJumpLayer:playGuideSound()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId) or nil
    local tempEvent = eventId and GuideEventModel.items[eventId] or nil
    if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto and tempEvent.sound and tempEvent.sound ~= "" then
        playEffect(tempEvent.sound..".mp3")
    end
end

return ModuleJumpLayer
