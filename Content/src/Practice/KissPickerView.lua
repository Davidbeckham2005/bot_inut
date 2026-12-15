--[[
文件名：PickerView
描述：选择器（老虎机）
创建人：黄涛（大）
创建时间：2014.07.10
-- ]]
local scheduler = cc.Director:getInstance():getScheduler()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

local PickerView = class("PickerView", function(params)
return cc.Layer:create()
--    return display.newClippingRegionNode(CCRect(0, 0, params.width, params.height))
end)

--[[
--params 参数:
turnNumList:需要转动的序列号
lastKissCount:转动前红唇数
nextKissCount:转动后的红唇数
position:位置
callback:动作完成后的回调函数
callback2:进度条光束动作
-- ]]
function PickerView:ctor(params)
    --    self.size = params.size
    self.mLastKissCount = params.lastKissCount or 0
    self.mNextKissCount = params.nextKissCount or 0
    self.mCallback = params.callback or nil
    self.mCallback2 = params.callback2 or nil
    self.mCount = 6
    self.mTurnNum = params.turnNumList or nil


    --    self.clippNode = cc.ClippingNode:create(cc.rect(0, 0, 600, 250))
    --    self.mSize = cc.size(98.2, 328)
    --    self.clippNode:setPosition(cc.p(0, 0))
    --    self:addChild(self.clippNode)
    --    local node1 = cc.Node:create()
    local tempNode = ui.newSprite("xyzy_2.png")
    local contentSize = tempNode:getContentSize()


    self.clippNode = cc.ClippingNode:create(tempNode)
    self.mSize = cc.size(118, 330)
    if params.position then
        self.clippNode:setPosition(params.position)
    else
    self.clippNode:setPosition(cc.p(712, 295))
end
self:addChild(self.clippNode)

self.mImageList = {"xyzy_3.png" ,"xyzy_4.png" ,"xyzy_5.png" ,"xyzy_6.png" ,"xyzy_7.png","xyzy_8.png" }

self.nodeList ={}
for i = 1, 6 do
    local node = cc.Node:create()
    self.clippNode:addChild(node)
    table.insert(self.nodeList,node)
    node:setPositionX(-contentSize.width * 0.5 + (i-1)*self.mSize.width)
    node:setPositionY(-contentSize.height * 0.5 - 20)
end

self.spriteList = {}
for j,v in pairs(self.nodeList) do
    local spriteList ={}
    for i = 1 , 4 do
        local sprite
        if i == 2 and j<= self.mLastKissCount then
            sprite = cc.Sprite:create("xyzy_8.png")
            local effect = ui.newEffect({
            parent = sprite,
            effectName = "effect_ui_xunyuzhiyuan",
            animation = "xunhuan",
            position = cc.p(sprite:getContentSize().width / 2 , sprite:getContentSize().height / 2),
            loop = true,
            startListener = function()
        end,
        completeListener = function()
    end,
    endRelease = true,
    })
    effect:setTag(200)
else
local image = self.mImageList[math.random(1,5)]
sprite = cc.Sprite:create(image)
end
sprite:setAnchorPoint(cc.p(0.5, 0))
sprite:setPosition(self.mSize.width * 0.5, self.mSize.height * (i-1) / 3  )
v:addChild(sprite)
table.insert(spriteList, sprite)
end
table.insert(self.spriteList, spriteList)
end
self.mNodePosition = self.nodeList[self.mTurnNum[1]]:getPositionY()

--遮罩
local zhezhaoSprite = cc.Sprite:create("xyzy_2.png")
if params.position then
    zhezhaoSprite:setPosition(params.position)
else
zhezhaoSprite:setPosition(cc.p(712, 295))
end
self:addChild(zhezhaoSprite)

self:registerScriptHandler(function(event)
    if event == "exit" then
        self:removeSchedule()
        self:clearEmptyLayer()
    end
end)
end

function PickerView:clearEmptyLayer()
    if self.mEmptyLayer then
        self.mEmptyLayer:removeFromParent()
        self.mEmptyLayer = nil
    end
end

function PickerView:begainMove()
    if not self.mTurnNum or #self.mTurnNum == 0 then
        if self.mCallback then
            self.mCallback()
        end
        return
    end
    self:clearEmptyLayer()
    self.mEmptyLayer = require("Common.EmptyLayer").new()
    display.getRunningScene():addChild(self.mEmptyLayer)
    self.time = 1
    self.turnCount = 0
    self.top = false
    self.positionY = {}
    for i = 1, self.mCount do
        local positionY = self.mNodePosition
        table.insert(self.positionY, positionY)
    end
    for i = 1, #self.mTurnNum do
        if self.spriteList[self.mTurnNum[i]][2]:getChildByTag(200) then
            self.spriteList[self.mTurnNum[i]][2]:getChildByTag(200):removeFromParent()
        end
    end
    self.mIdx = 1
    self:addSchedule()

end
-- 添加计时器
function PickerView:addSchedule()
    if type(rawget(self, "scheduleHandle")) ~= "number" then
        rawset(self, "scheduleHandle", scheduler:scheduleScriptFunc(handler(self, self.scheduleCallback3), 1/60, false))
    end
end

-- 删除计时器
function PickerView:removeSchedule()
    local handle = rawget(self, "scheduleHandle")
    if type(handle) == "number" then
        scheduler:unscheduleScriptEntry(handle)
        rawset(self, "scheduleHandle", nil)
    end
end

-- 计时器回调函数
function PickerView:scheduleCallback(dt)

    for i = 1, #self.mTurnNum do
        --当物品划出可视界面的时候，改变整个节点的位置，并且设置物品的纹理
        if math.abs(self.nodeList[self.mTurnNum[i]]:getPositionY() - self.mNodePosition) >=math.floor(self.mSize.height / 3) then
            local texture = self.spriteList[self.mTurnNum[i]][1]:getTexture()
            self.spriteList[self.mTurnNum[i]][1]:setTexture(self.spriteList[self.mTurnNum[i]][2]:getTexture())
            self.spriteList[self.mTurnNum[i]][2]:setTexture(self.spriteList[self.mTurnNum[i]][3]:getTexture())
            self.spriteList[self.mTurnNum[i]][3]:setTexture(self.spriteList[self.mTurnNum[i]][4]:getTexture())
            self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,6)]))
            self.positionY[self.mTurnNum[i]] = self.mNodePosition
            self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])


            if self.turnCount == 22 then
                if i<=self.mNextKissCount then
                    self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage("xyzy_8.png"))
                end

            elseif self.turnCount == 23 then
            self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,6)]))
        end

        if i == #self.mTurnNum then
            self.turnCount = self.turnCount + 1
        end

        if self.turnCount >= 25 then
            self:removeSchedule()
            self:clearEmptyLayer()

            if self.mCallback then
                self.mCallback()
            end
        end
    else
    self.positionY[self.mTurnNum[i]] = self.positionY[self.mTurnNum[i]] - self.time
    self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])
end
end

if self.top == true then
    self.time = self.time * 0.99
else
if self.time >= 30 then
    self.top =true
else
self.time = self.time * 1.1
end
end

end

--[[
--
-- ]]
function PickerView:scheduleCallback2(dt)
    for i = 1, #self.mTurnNum do
        --当物品划出可视界面的时候，改变整个节点的位置，并且设置物品的纹理
        if math.abs(self.nodeList[self.mTurnNum[i]]:getPositionY() - self.mNodePosition) >=math.floor(self.mSize.height / 3) then
            local texture = self.spriteList[self.mTurnNum[i]][1]:getTexture()
            self.spriteList[self.mTurnNum[i]][1]:setTexture(self.spriteList[self.mTurnNum[i]][2]:getTexture())
            self.spriteList[self.mTurnNum[i]][2]:setTexture(self.spriteList[self.mTurnNum[i]][3]:getTexture())
            self.spriteList[self.mTurnNum[i]][3]:setTexture(self.spriteList[self.mTurnNum[i]][4]:getTexture())
            self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,6)]))
            self.positionY[self.mTurnNum[i]] = self.mNodePosition
            self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])


            if self.turnCount == 22  then
                if i<=self.mNextKissCount then
                    self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage("xyzy_8.png"))
                end

            elseif self.turnCount == 23 then
            self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,6)]))

        end

        if i == #self.mTurnNum then
            self.turnCount = self.turnCount + 1
        end

        if self.turnCount >= 25 and i ==#self.mTurnNum then
            self:removeSchedule()
            self:clearEmptyLayer()
            if self.mCallback then
                self.mCallback()
            end
        end
    else
    self.positionY[self.mTurnNum[i]] = self.positionY[self.mTurnNum[i]] - self.time
    self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])
end
end


self.time = self.time<=30 and self.time * 1.1 or 30


end

function PickerView:scheduleCallback3(dt)
    for i = self.mIdx, #self.mTurnNum do
        --当物品划出可视界面的时候，改变整个节点的位置，并且设置物品的纹理
        if math.abs(self.nodeList[self.mTurnNum[i]]:getPositionY() - self.mNodePosition) >=math.floor(self.mSize.height / 3) then
            local texture = self.spriteList[self.mTurnNum[i]][1]:getTexture()
            self.spriteList[self.mTurnNum[i]][1]:setTexture(self.spriteList[self.mTurnNum[i]][2]:getTexture())
            self.spriteList[self.mTurnNum[i]][2]:setTexture(self.spriteList[self.mTurnNum[i]][3]:getTexture())
            self.spriteList[self.mTurnNum[i]][3]:setTexture(self.spriteList[self.mTurnNum[i]][4]:getTexture())
            self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,6)]))
            self.positionY[self.mTurnNum[i]] = self.mNodePosition
            self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])



            --设置显示红唇
            if self.turnCount == 3 + i*2  then
                if i <= self.mNextKissCount then
                    self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage("xyzy_8.png"))

                    local effect = ui.newEffect({
                    parent = self.spriteList[self.mTurnNum[i]][2],
                    effectName = "effect_ui_xunyuzhiyuan",
                    animation = "xunhuan",
                    position = cc.p(self.spriteList[self.mTurnNum[i]][2]:getContentSize().width / 2 , self.spriteList[self.mTurnNum[i]][4]:getContentSize().height / 2),
                    loop = true,
                    startListener = function()
                end,
                completeListener = function()
            end,
            endRelease = true,
            })
            effect:setTag(200)

        else
        self.spriteList[self.mTurnNum[i]][4]:setTexture(shareTextureCache:addImage(self.mImageList[math.random(1,5)]))
    end
end

--转动到一定次数的时候停止该列转动
if self.turnCount == 5 + i*2 then
    self.mIdx = self.mIdx + 1
end

--转动计数器加1
if i == #self.mTurnNum then
    self.turnCount = self.turnCount + 1
end

--达到条件的时候移除定时器
if self.mIdx > #self.mTurnNum then
    self:removeSchedule()
    --当红唇已满的时候播放特效
    if self.mTurnNum[#self.mTurnNum] == 6 and self.mNextKissCount >= #self.mTurnNum then
        local count = 1
        local array = {}
        for i = 1, 6 do
            table.insert(array, cc.CallFunc:create(function()
            local effect = ui.newEffect({
            parent = self.spriteList[i][2],
            effectName = "effect_ui_xunyuzhiyuan",
            animation = "gaung",
            position = cc.p(self.spriteList[i][2]:getContentSize().width / 2 , self.spriteList[i][2]:getContentSize().height / 2),
            loop = false,
            startListener = function()
            --播放音效
            playEffect("sound_xunyuzhiyuan.mp3")
        end,
        completeListener = function()
    end,
    endRelease = true,
    })
end))
table.insert(array, cc.DelayTime:create(0.1))

if i==6 then
    table.insert(array, cc.CallFunc:create(function()
    if self.mCallback2 then
        self.mCallback2()
    end
end))
table.insert(array, cc.CallFunc:create(function()
self:clearEmptyLayer()

if self.mCallback then
    self.mCallback()
end
end))
end
end
self:runAction(cc.Sequence:create(array))
else
self:clearEmptyLayer()

if self.mCallback then
    self.mCallback()
end
end
end

else
self.positionY[self.mTurnNum[i]] = self.positionY[self.mTurnNum[i]] - self.time
self.nodeList[self.mTurnNum[i]]:setPositionY(self.positionY[self.mTurnNum[i]])
end
end
self.time = self.time<=30 and self.time * 1.1 or 30


end
--[[
--设置旋转序列
-- ]]
function PickerView:setTurnList(list)
    self.mTurnNum = list

end

--[[
--设置转动后红唇的个数
-- ]]
function PickerView:setNextKissCount(count)
    self.mNextKissCount = count
end

--[[
--修改回调函数
-- ]]
function PickerView:setCallBack(callback)
    self.mCallback = callback
end

return PickerView

