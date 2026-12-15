--[[
文件名：MarqueeMessageLayer
描述：显示走马灯信息的Layer
创建人：liaoyuangang
创建时间：2014.07.24
-- ]]

require("Config.MarqueeTemplateModel")

local MarqueeMessageLayer = class("MarqueeMessageLayer", function()
return cc.Layer:create()
end)

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

function MarqueeMessageLayer:ctor()
    local tempSize = ui.getImageSize("c_129.png")
    self.mLayerSize = cc.size(display.width, tempSize.height * Adapter.MinScale)

    -- 创建背景
    self.mMessageBgSprite = cc.Sprite:create("c_129.png")
    self.mMessageBgSprite:setPosition(cc.p(self.mLayerSize.width / 2, tempSize.height / 2))
    self.mMessageBgSprite:setScale(Adapter.MinScale)
    self:addChild(self.mMessageBgSprite)
    self.mMessageBgSprite:setOpacity(0)

    -- 裁剪
    self.mClipSize = cc.size(tempSize.width * 0.9,tempSize.height)
    local clipLayout = ccui.Layout:create()
    clipLayout:setContentSize(self.mClipSize)
    clipLayout:setClippingEnabled(true)
    clipLayout:setPosition(cc.p(tempSize.width * 0.05,0))
    self.mMessageBgSprite:addChild(clipLayout)

    -- 创建显示消息的label
    self.mMessageLabel = ui.newLabel({
    text = "{06FF00}Thông báo hệ thống",
    size = 24,
    color = ColorList.ccGold,
    --needShadow = true,
    needOutLine = true,
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_VALIGN_CENTER,
    x = self.mClipSize.width,
    y = self.mClipSize.height / 2,
    })
    self.mMessageLabel:setAnchorPoint(cc.p(0,0.5))
    clipLayout:addChild(self.mMessageLabel)
    self.mMessageLabel:setString("")
    --
    self:setContentSize(self.mLayerSize)
    self:setAnchorPoint(cc.p(0.5, 0.5))
    self:ignoreAnchorPointForPosition(false)

    self:registerScriptHandler(function(event)
    if "enter" == event then
        -- Todo
    elseif "exit" == event then
    -- Todo
elseif "enterTransitionFinish" == event then
self:onEnterTransitionFinish()
elseif "exitTransitionStart" == event then
self:onExitTransitionStart()
end
end)
end

--
function MarqueeMessageLayer:onEnterTransitionFinish()
    -- 执行动画
    self.mMessageBgSprite:runAction(cc.FadeIn:create(0.5))

    local playerInfo = NetworkResData:getPlayerInfo()
    local delayTime = playerInfo and playerInfo.MarqueeInterval or 5
    --local actionList = {
    --    --cc.CallFunc:create(function()
    --    --    local tempStr = self:getMarqueeMsgStr()
    --    --    if not tempStr or tempStr == "" then
    --    --        self.mMessageLabel:setString("")
    --    --        self.mMessageBgSprite:setVisible(false)
    --    --    else
    --    --        self.mMessageLabel:setString(tempStr)
    --    --        self.mMessageLabel:setPosition(cc.p(self.mLayerSize.width / 2, -self.mLayerSize.height * 0.5))
    --    --        self.mMessageBgSprite:setVisible(true)
    --    --    end
    --    --end),
    --    --cc.MoveTo:create(0.8, cc.p(self.mLayerSize.width / 2, self.mLayerSize.height * 0.5)),
    --    --cc.DelayTime:create(delayTime),
    --    --cc.MoveTo:create(0.5, cc.p(self.mLayerSize.width / 2, self.mLayerSize.height * 1.5))
    --}

    local function setMessageStr( ... )
    local tempStr = self:getMarqueeMsgStr()
    if not tempStr or tempStr == "" then
        self.mMessageLabel:setString("")
        self.mMessageBgSprite:setVisible(false)
    else
    self.mMessageLabel:setString(tempStr)
    self.mMessageLabel:setPosition(cc.p(self.mClipSize.width, self.mClipSize.height / 2))
    self.mMessageBgSprite:setVisible(true)
end
end
setMessageStr()

local roundNum = 2
local curRount = 0
local speed = 3
local labelSize = self.mMessageLabel:getContentSize()
self.mMessageLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.CallFunc:create(function ( ... )
local x,y = self.mMessageLabel:getPosition()
if x + labelSize.width - speed < 0 then
    self.mMessageLabel:setPosition(cc.p(self.mClipSize.width,self.mClipSize.height / 2))
    x = self.mClipSize.width

    curRount = curRount + 1
    if curRount > roundNum then
        setMessageStr()
        labelSize = self.mMessageLabel:getContentSize()
        curRount = 0
    end
end
self.mMessageLabel:setPosition(cc.p(x - speed,self.mClipSize.height / 2))
end))))
end

function MarqueeMessageLayer:onExitTransitionStart()
    self.mMessageLabel:stopAllActions()
end

-- 获取滚动消息的字符串格式
--[[
-- 滚动消息的数据格式为：
{
TemplateName:模板名 (运营类型消息模板为: System)
Weight: 权重
AriseNum:显示次数
StarTime: 开始显示时间
EndTime: 结束显示时间
Content :
[
{
ResourceTypeSub : 0
Count : 0
Value : 赵敏
}
{
ResourceTypeSub : 0
Count : 0
Value : 尖子生
}
注: 游戏资源走马灯参数格式
ResourceTypeSub值唯一,
Count无效,
Value:(模型Id,数量|模型Id,数量..)以'|'分割
{
ResourceTypeSub : 1201
Count : 0
Value : 12012003,1|12012004,9
}
]
}
]]
function MarqueeMessageLayer:getMarqueeMsgStr()
    local tempMsg = NetworkResData:getMarqueeMessage(self:getParent())
    if type(tempMsg) ~= "table" then
        return tempMsg
    end

    if tempMsg.TemplateName == "System" then  -- 运营类型消息
        local ret
        if #tempMsg.Content > 0 then
            ret = tempMsg.Content[1].Value
        else
        ret = ""
    end
    return ret
end

local templateItem = MarqueeTemplateModel.items[tempMsg.TemplateName]
local msgTemplate = templateItem and templateItem.templateText
if not msgTemplate or msgTemplate == "" then
    return ""
end

local msgVlaue = {}
for i = 1, #tempMsg.Content do
    local resType = tempMsg.Content[i].ResourceTypeSub
    if not resType or resType == 0 then
        local tempValue = tempMsg.Content[i].Value
        table.insert(msgVlaue, tempValue)
    else
    if resType == ResourcetypeSub.eHero or ResourceSubIsEquip(resType) or ResourceSubIsTreasure(resType) or
        ResourceSubIsGoods(resType, true) or ResourceSubIsTresureDebris(resType) then
        local itemList = splitStrBySep(tempMsg.Content[i].Value, "|")
        local strList = {}
        for index, item in pairs(itemList) do
            local tempList = splitStrBySep(item, ",")
            if #tempList == 2 then
                local tempName = GetResourceName(resType, tonumber(tempList[1]))
                local tempCount = tonumber(tempList[2])
                if tempCount > 1 then
                    table.insert(strList, string.format("%sX%d", tempName, tempCount))
                else
                table.insert(strList, tempName)
            end
        end
    end
    local tempStr = (#strList > 0) and table.concat(strList, ", ") or ""
    table.insert(msgVlaue, tempStr)
else
local tempCount = tempMsg.Content[i].Count
local tempName = ResourcetypeSubName[resType]
table.insert(msgVlaue, string.format("%sX%d", tempName, tempCount))
end
end
end
return DynamicStrFormat(msgTemplate, msgVlaue)
end

return MarqueeMessageLayer

