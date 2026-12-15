--[[
文件名：OpenNewFunctionEffect
描述： 按钮飞动开启新功能
创建人：黄涛（大）
创建时间：2015.07.23
-- ]]

local OpenNewFunctionEffect = class("OpenNewFunctionEffect", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "",
--        color4B = cc.c4b(0, 0, 0, 0),
closeBtnImage = ""
}
))

end)
--[[
--homeScene:scene
--btnParent:按钮添加到的父节点
--cacheTextureList
--btnList:需要移动的btn
--muduleId:开放的某个具体功能
{
ModuleSub.ePracticeExplore
ModuleSub.eDaliyTask
ModuleSub.eGuild
ModuleSub.eSuccessReward
ModuleSub.eArtifact
}
--callBack:回调函数
-- ]]
local speed = 0.5
function OpenNewFunctionEffect:ctor(homeScene, btnParent, cacheTextureList,btnList,muduleId,callBack)
    local position ={}
    local posXStart = display.width - 5 * Adapter.AutoScaleX
    -- muduleId = ModuleSub.eDaliyTask
    local actionFunc --移动
    local effectFunc = function(func)
    local effect = ui.newEffect({
    parent = self,
    effectName = "effect_ui_tubiaokaiqi",
    position = cc.p(display.width * 0.5, display.height * 0.5),
    loop = false,    -- 是否循环显示
    endRelease = true,
    startListener = func,
    })
end

if muduleId == ModuleSub.ePracticeExplore then   --寻玉
    local tempSprite = cc.Sprite:createWithSpriteFrameName("sy_90.png")
    tempSprite:setScale(Adapter.MinScale)
    local callFuc = function()
    local tempBtn = ui.newButton({
    normalImage = "sy_90.png",
    scale = Adapter.MinScale,
    muduleId = ModuleSub.ePracticeExplore,
    textureResType = ccui.TextureResType.plistType,
    texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
    clickAction = function()
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
        if eventId == 1632 then-- 箭头指向大厅的“寻玉”按钮
            homeScene:nextStep(eventId, otherGuideId)
        end
    end
    game.replaceScene(require("Practice.XunYuScene").new(), "CCtransitionCrossFade", 0.15)
end,

})
btnParent:addChild(tempBtn)
tempBtn:setPosition(cc.p(position.x, position.y))
homeScene.mModuleButtonList[muduleId] =tempBtn
end

--目标位置
local expBgSize = ui.getImageSize("sy_44.png")
local btnSize = ui.getImageSize("sy_90.png", ccui.TextureResType.plistType, cacheTextureList.naviBtnImg.plistFileDay)
local refBtn3 = (type(btnList) == "table" and (btnList[3] or btnList[#btnList])) or nil
position.x = (refBtn3 and not tolua.isnull(refBtn3)) and refBtn3:getPositionX() or (display.width * 0.5)
position.y = (expBgSize.height + btnSize.height / 2) * Adapter.MinScale

self:addChild(tempSprite)
tempSprite:setVisible(false)
tempSprite:setPosition(cc.p(display.width * 0.5,display.height * 0.5))

actionFunc = function()
tempSprite:runAction(cc.Sequence:create(
cc.DelayTime:create(0.5),
cc.CallFunc:create(function()
tempSprite:setVisible(true)
end),
cc.DelayTime:create(0.5),
cc.Spawn:create(
cc.MoveTo:create(speed, cc.p(position.x,position.y)),
cc.CallFunc:create(function()
--移动主界面下边按钮
for i,v in pairs(btnList) do
    if i > 2 then
        v:runAction(cc.MoveBy:create(speed, cc.p(-(tempSprite:getContentSize().width) * Adapter.MinScale,0)))
    end
end
end)
),
cc.CallFunc:create(function()
callFuc()
end),
cc.CallFunc:create(function()
if callBack then
    callBack()
end
end)

))
end
elseif muduleId == ModuleSub.eDaliyTask then   --每日任务
local tempSprite = cc.Sprite:createWithSpriteFrameName("sy_33.png")
tempSprite:setScale(Adapter.MinScale)
local callFuc = function()
local tempBtn = ui.newButton({
normalImage = "sy_33.png",
scale = Adapter.MinScale,
muduleId = ModuleSub.eDaliyTask,
textureResType = ccui.TextureResType.plistType,
texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
clickAction = function()

--- 新手引导逻辑
local otherGuideId = GuideMng:getOtherGuideId()
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    if eventId == 226 then -- 箭头指向大厅的“每日任务”按钮
        homeScene:nextStep(eventId, otherGuideId)
    end
end
--- 新手引导逻辑结束
homeScene:removeModalLayer()
homeScene.mModalLayer = require("Task.DailyTasksLayer").new({onCloseCallback = function()
homeScene:removeModalLayer()
homeScene:refreshPage()

-- 纠正跟该页面相关的引导步骤
homeScene:correctGuideEventId()
homeScene:executeGuide()
end})
homeScene:addChild(homeScene.mModalLayer)
end,
})

btnParent:addChild(tempBtn)
tempBtn:setPosition(cc.p(position.x,position.y))
homeScene.mModuleButtonList[muduleId] =tempBtn
end

--目标位置
local btnSize = ui.getImageSize("sy_33.png", ccui.TextureResType.plistType, cacheTextureList.naviBtnImg.plistFileDay)
position.x = display.width - (btnSize.width / 2 + 5) * Adapter.AutoScaleX
position.y = display.height - 5 * Adapter.AutoScaleY - (btnSize.height / 2 ) * Adapter.MinScale

tempSprite:setVisible(false)
self:addChild(tempSprite)
tempSprite:setPosition(cc.p(display.width * 0.5,display.height * 0.5))

actionFunc = function()
tempSprite:runAction(cc.Sequence:create(
cc.DelayTime:create(0.5),
cc.CallFunc:create(function()
tempSprite:setVisible(true)
end),
cc.DelayTime:create(0.5),
cc.Spawn:create(
cc.MoveTo:create(speed, cc.p(position.x,position.y)),
cc.CallFunc:create(function()
for i,v in pairs(btnList) do
    v:runAction(cc.MoveBy:create(speed, cc.p(0, -(tempSprite:getContentSize().height + 5) * Adapter.MinScale)))
end
end)
),
cc.CallFunc:create(function()
callFuc()
end),
cc.CallFunc:create(function()
if callBack then
    callBack()
end
end)

))
end
elseif muduleId == ModuleSub.eSuccessReward then   --七日活动
local tempSprite = cc.Sprite:createWithSpriteFrameName("sy_94.png")
tempSprite:setScale(Adapter.MinScale)
local callFuc = function()
local tempBtn = ui.newButton({
normalImage = "sy_94.png",
scale = Adapter.MinScale,
muduleId = ModuleSub.eSuccessReward,  -- 开服礼包
textureResType = ccui.TextureResType.plistType,
texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
clickAction = function()
-------------- 新手引导 --------------
local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)

if eventId and eventId == 322 then
    homeScene:nextStep(eventId)
end

--------------------------------------
homeScene:addChild(require("OpenActivity.SuccessTargetLayer"):new({callBack = function( ... )
homeScene:refreshPage()
end}))
end,
})

btnParent:addChild(tempBtn)
tempBtn:setPosition(cc.p(position.x,position.y))
homeScene.mModuleButtonList[muduleId] =tempBtn
end
local refBtn2 = (type(btnList) == "table" and (btnList[2] or btnList[#btnList])) or nil
if refBtn2 and not tolua.isnull(refBtn2) then
    position.x, position.y = refBtn2:getPosition()
else
    position.x, position.y = display.width * 0.5, display.height * 0.5
end
position.x = position.x  - (tempSprite:getContentSize().width + 5) * Adapter.MinScale

self:addChild(tempSprite)
tempSprite:setPosition(cc.p(display.width * 0.5,display.height * 0.5))
tempSprite:setVisible(false)

actionFunc = function()
tempSprite:runAction(cc.Sequence:create(
cc.DelayTime:create(0.5),
cc.CallFunc:create(function()
tempSprite:setVisible(true)
end),
cc.DelayTime:create(0.5),
cc.Spawn:create(
cc.MoveTo:create(speed, cc.p(position.x, position.y)),
cc.CallFunc:create(function()
for i,v in pairs(btnList) do
    if i > 2 and i < 6 then
        v:runAction(cc.MoveBy:create(speed, cc.p(- (tempSprite:getContentSize().width + 5) * Adapter.MinScale, 0)))
    elseif i == 6 then
    local tempSize = ui.getImageSize("sy_33.png", ccui.TextureResType.plistType, "homeNaviBtn.plist")
    v:runAction(cc.MoveBy:create(speed, cc.p(0, - tempSize.height * 0.95 * Adapter.MinScale)))
elseif i > 6 then
v:runAction(cc.MoveBy:create(speed, cc.p((tempSprite:getContentSize().width + 5) * Adapter.MinScale, 0)))
end
end
end)
),
cc.CallFunc:create(function()
callFuc()
end),
cc.CallFunc:create(function()
if callBack then
    callBack()
end
end)

))
end
elseif muduleId == ModuleSub.eArtifact then --神器
local tempSprite = cc.Sprite:createWithSpriteFrameName("sy_105.png")
tempSprite:setScale(Adapter.MinScale)
local callFuc = function()
local tempBtn = ui.newButton({
normalImage = "sy_105.png",
scale = Adapter.MinScale,
muduleId = ModuleSub.eArtifact,
textureResType = ccui.TextureResType.plistType,
texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
clickAction = function()
-----------新手引导----------
local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
local eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)

if eventId and eventId == 332 then
    -- 神器引导->指向神器按钮
    homeScene:nextStep(eventId)
end
----------------------------

game.replaceScene(require("Artifact.ArtifactScene").new(), "CCTransitionShrinkGrow", 0.2)
end,
})
btnParent:addChild(tempBtn)
tempBtn:setPosition(cc.p(position.x, position.y))
homeScene.mModuleButtonList[muduleId] =tempBtn
end

--目标位置
local expBgSize = ui.getImageSize("sy_44.png")
local btnSize = ui.getImageSize("sy_105.png", ccui.TextureResType.plistType, cacheTextureList.naviBtnImg.plistFileDay)
local refBtn3b = (type(btnList) == "table" and (btnList[3] or btnList[#btnList])) or nil
local baseX3b = (refBtn3b and not tolua.isnull(refBtn3b)) and refBtn3b:getPositionX() or (display.width * 0.5)
position.x = baseX3b - (tempSprite:getContentSize().width + 10) * Adapter.MinScale
position.y = (expBgSize.height + btnSize.height / 2) * Adapter.MinScale

self:addChild(tempSprite)
tempSprite:setVisible(false)
tempSprite:setPosition(cc.p(display.width * 0.5,display.height * 0.5))

actionFunc = function()
tempSprite:runAction(cc.Sequence:create(
cc.DelayTime:create(0.5),
cc.CallFunc:create(function()
tempSprite:setVisible(true)
end),
cc.DelayTime:create(0.5),
cc.Spawn:create(
cc.MoveTo:create(speed, cc.p(position.x,position.y)),
cc.CallFunc:create(function()
--移动主界面下边按钮
for i,v in pairs(btnList) do
    if i > 3 then
        v:runAction(cc.MoveBy:create(speed, cc.p(-(tempSprite:getContentSize().width) * Adapter.MinScale,0)))
    end
end
end)
),
cc.CallFunc:create(function()
callFuc()
end),
cc.CallFunc:create(function()
if callBack then
    callBack()
end
end)

))
end
elseif muduleId == ModuleSub.eGuild then      --工会
local tempSprite = cc.Sprite:createWithSpriteFrameName("sy_26.png")
tempSprite:setScale(Adapter.MinScale)
local callFuc = function()
local tempBtn = ui.newButton({
normalImage = "sy_26.png",
muduleId = ModuleSub.eGuild,
scale = Adapter.MinScale,
textureResType = ccui.TextureResType.plistType,
texturePlist = cacheTextureList.naviBtnImg.plistFileDay,
clickAction = function()

--- 新手引导逻辑
local otherGuideId = GuideMng:getOtherGuideId()
if otherGuideId then
    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    if eventId == 229 then-- 箭头指向大厅的“公会”按钮
        homeScene:nextStep(eventId, otherGuideId)
    end
end
--- 新手引导逻辑结束

-- 显示申请页面
local function applyGuild()
homeScene:addChild(require("Guild.GuildApplyLayer").new())
end

-- 进入公会主界面
local function enterGuildHome()
game.replaceScene(require("Guild.GuildHomeScene").new(), "CCTransitionShrinkGrow", 0.2)
end

-- IsEnterGuild:(1:加入公会 2:自己退出公会 3:被踢出公会 4:公会解散)
if not NetworkResData:getGuildInfo().IsEnterGuild then  -- 是否加入公会状态未改变
    if NetworkResData:getPlayerInfo().GuildId == EMPTY_ENTITY_ID then
        applyGuild()
    else
    enterGuildHome()
end
elseif NetworkResData:getGuildInfo().IsEnterGuild == 1 then
-- 初次加入公会(可能PlayerInfo.GuildId为空)
enterGuildHome()
elseif NetworkResData:getGuildInfo().IsEnterGuild == 2 then
-- 清除公会缓存数据(包括IsEnterGuild)
NetworkResData:clearGuildInfo()
NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID
applyGuild()
elseif NetworkResData:getGuildInfo().IsEnterGuild == 3 then
-- 清除公会Id
NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID
-- 提示被踢出公会 然后显示公会申请页面
local layer = require("Common.MessageBoxLayer").new{
title   = TR("提示"),
bgImage = "c_43.png",
closeBtnImage = "",
content = TR("您被管理员移出公会"),
middleBtnTitle = TR("诅咒TA"),
middleBtnCallback = function(box)
-- 清除公会缓存数据(包括IsEnterGuild)
NetworkResData:clearGuildInfo()
applyGuild()

box:removeFromParent(true)
end,
}
homeScene:addChild(layer)
elseif NetworkResData:getGuildInfo().IsEnterGuild == 4 then
-- 清除公会Id
NetworkResData:getPlayerInfo().GuildId = EMPTY_ENTITY_ID

local GuildFunc = require("Guild.GuildCommonFunc")
-- 如果自己是会长不提示
if GuildFunc.isHavePowerByJob(1) == true then
    NetworkResData:clearGuildInfo()
    applyGuild()
else
local function btnOKClicked(box)
-- 清除公会缓存数据(包括IsEnterGuild)
NetworkResData:clearGuildInfo()
applyGuild()

box:removeFromParent(true)
end

-- 会长名字
local leaderName = NetworkResData:getGuildInfo().GuildInfo.LeaderName
-- 提示公会解散 然后显示公会申请页面
local layer = require("Common.MessageBoxLayer").new{
title   = TR("提示"),
bgImage = "c_43.png",
closeBtnImage = "",
rightBtnTitle = TR("诅咒TA"),
rightBtnCallback = btnOKClicked,
leftBtnTitle = TR("确定"),
leftBtnCallback = btnOKClicked,
DIYUiCallback = function ( layer, bgSprite, bgSize )
local lineSprite = cc.Sprite:create("rw_10.png")
lineSprite:setPosition(bgSize.width / 2, 305)
bgSprite:addChild(lineSprite)

local sprite = cc.Sprite:create("bb_5.png")
sprite:setPosition(bgSize.width / 2, 120)
sprite:setScaleX(5.0)
sprite:setScaleY(3.7)
sprite:setAnchorPoint(cc.p(0.5, 0))
bgSprite:addChild(sprite)

local content = string.format(TR("%s会长%s %s %s解散了你所在的公会，请大家自谋出路吧~"),
ColorList.white, ColorList.pink, leaderName or " ", ColorList.white)
local tempLabel = ui.newLabel{
text = content,
size = 24,
outlineColor = nil,
color = ColorList.ccBlack,
align = ui.TEXT_ALIGN_LEFT,
valign = ui.TEXT_VALIGN_TOP ,
dimensions = cc.size(bgSize.width * 0.7, bgSize.height)
}
tempLabel:setAnchorPoint(cc.p(0, 1))
tempLabel:setPosition(70, 280)
bgSprite:addChild(tempLabel)
end
}
homeScene:addChild(layer)
end
else    -- 公会有时点击无反应
-- 清除公会缓存数据(包括IsEnterGuild)
NetworkResData:clearGuildInfo()
enterGuildHome()
end
end,
})
btnParent:addChild(tempBtn)
tempBtn:setPosition(cc.p(position.x,position.y))
homeScene.mModuleButtonList[muduleId] =tempBtn
end

local expBgSize = ui.getImageSize("sy_44.png")
local btnSize = ui.getImageSize("sy_26.png", ccui.TextureResType.plistType, cacheTextureList.naviBtnImg.plistFileDay)
local refBtn4 = (type(btnList) == "table" and (btnList[4] or btnList[#btnList])) or nil
position.x = (refBtn4 and not tolua.isnull(refBtn4)) and refBtn4:getPositionX() or (display.width * 0.5)
position.y = (expBgSize.height + btnSize.height / 2) * Adapter.MinScale

self:addChild(tempSprite)
tempSprite:setPosition(cc.p(display.width * 0.5,display.height * 0.5))
tempSprite:setVisible(false)

actionFunc = function()
tempSprite:runAction(cc.Sequence:create(
cc.DelayTime:create(0.5),
cc.CallFunc:create(function()
tempSprite:setVisible(true)
end),
cc.DelayTime:create(0.5),
cc.Spawn:create(
cc.MoveTo:create(speed, cc.p(position.x,position.y)),
cc.CallFunc:create(function()
for i,v in pairs(btnList) do
    if i > 3 then
        v:runAction(cc.MoveBy:create(speed, cc.p(-(tempSprite:getContentSize().width +5) * Adapter.MinScale,0)))
    end
end
end)
),
cc.CallFunc:create(function()
callFuc()
end),
cc.CallFunc:create(function()
if callBack then
    callBack()
end
end)
))
end

end
self:runAction(cc.Sequence:create( cc.DelayTime:create(0.2),
cc.CallFunc:create(function()
effectFunc(actionFunc)
end)))

end

return OpenNewFunctionEffect
