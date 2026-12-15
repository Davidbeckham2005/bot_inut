--[[
-- 文件名：InviteFriendLayer.lua
-- 描述：好友邀请模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

local Ctrl = require("Common.Ctrl")


local InviteFriendLayer = class("InviteFriendLayer", function(params)
return ui.newSprite(params.background)
end)


function InviteFriendLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}
    self.nodes = {}
    self.model = {
    diamond= InviteConfig.items[1]["codeRewardDiamond"],
    gold= InviteConfig.items[1]["codeRewardGold"],
    code= "",
    other = nil,
    list= nil,
    }
    self:initUI()
    self:requestSync()
end


function InviteFriendLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()

    -- 奖励说明
    local rewardSprite = ui.newSprite("jchd_10.png")
    rewardSprite:setAnchorPoint(cc.p(0,1))
    rewardSprite:setPosition(cc.p(20, parentSize.height-10))
    parent:addChild(rewardSprite)

    local rewardSpot = ui.newSprite("jchd_4.png")
    local rewardLabel = ui.newLabel({
    text= TR("输入好友邀请码可获得："),
    font= _FONT_PANGWA,
    color= cc.c3b(250, 230, 70),
    needOutLine= true,
    --needShadow= true,
    --outlineColor= ColorList.ccOutline,
    size= 24,
    })
    local rewardValue1 = Ctrl.newCountNode({
    type= ResourcetypeSub.eDiamond,
    value= self.model.diamond,
    font= _FONT_PANGWA,
    color= cc.c3b(250, 230, 70),
    outline= true,
    })
    local rewardValue2 = Ctrl.newCountNode({
    type= ResourcetypeSub.eGold,
    value= self.model.gold,
    font= _FONT_PANGWA,
    color= cc.c3b(250, 230, 70),
    outline= true,
    })

    local rewardNode = Ctrl.linearLayout({
    nodes= {rewardSpot, rewardLabel, rewardValue1, rewardValue2},
    margin= 5, direction= "horizontal",
    })
    rewardNode:align(display.LEFT_BOTTOM, 10, -5)
    rewardSprite:addChild(rewardNode)


    -- 输入框
    local editbox = ui.newEditBox({
    image= "null.png",
    size = cc.size(350, 35),
    fontSize = 24,
    fontColor= ColorList.ccBlack,
    listener = function(event, sender)
    if self.model.other then
        sender:setText(self.model.other)
    end
end,
})
editbox:setAnchorPoint(cc.p(0,0.5))
editbox:setPosition(cc.p(50, parentSize.height-90))
parent:addChild(editbox)

local obtainButton = ui.newButton({
normalImage= self.model.other and "c_134.png" or "c_76.png",
text= TR("领取"),
clickAction= function()
if not self.model.other then
    local code = string.trim(editbox:getText())
    if #code > 0 then
        if string.match(code, "^%d+$") then
            self:requestObtain(tonumber(code))
        else
        ui.showFlashView(TR("邀请码无效"))
    end
else
ui.showFlashView(TR("请输入邀请码"))
end
end
end
})
obtainButton:setPosition(500, parentSize.height-85)
parent:addChild(obtainButton)

self.handler.other = function(other)
if other then
    editbox:setText(other)
    obtainButton:loadTextureNormal("c_134.png")
else
obtainButton:loadTextureNormal("c_76.png")
end
end

-- 我的邀请码
local codeSpot = ui.newSprite("jchd_4.png")
local codeLabel = ui.newLabel({
text= TR("我的邀请码："),
font= _FONT_PANGWA,
color= cc.c3b(250, 230, 70),
needOutLine= true,
--needShadow= true,
--outlineColor= ColorList.ccOutline,
size= 24,
})

local codeSprite = ui.newSprite("jchd_5.png")
local codeValue = ui.newEditBox({
image= "null.png",
size = cc.size(200, 35),
fontSize = 28,
--fontColor= ColorList.ccBlack,
listener = function(event, sender)
sender:setText(self.model.code)
end,
})
--[[local codeValue = ui.newLabel({
text= self.model.code,
font= _FONT_PANGWA,
size= 28,
})--]]
codeValue:setAnchorPoint(cc.p(0,0))
codeValue:setPosition(cc.p(5,0))
codeSprite:addChild(codeValue)
self.handler.code = function(code)
codeValue:setText(code)
end

local codeNode = Ctrl.linearLayout({
nodes= {codeSpot, codeLabel, codeSprite},
margin= 5, direction= "horizontal",
})
codeNode:align(display.LEFT_CENTER, 40, parentSize.height - 230)
parent:addChild(codeNode)

if self.params.parent.vipOpen then
    -- 分享到
    local shareSpot = ui.newSprite("jchd_4.png")
    local shareLabel = ui.newLabel({
    text= TR("分享到："),
    font= _FONT_PANGWA,
    color= cc.c3b(250, 230, 70),
    needOutLine= true,
    size= 24,
    })
    local nodeList = {shareSpot, shareLabel}

    -- 创建分享的渠道 (CN-only WeChat/Weibo hidden on Web)
    local config = {
    [ModuleSub.eDailyShareFaceBook] = {
    id = "Facebook", image = "jchd_59.png",
    },
    }
    -- 检查开放哪些分享功能
    local platform = IPlatform:getInstance()
    local moduleInfo = NetworkResData:getModulesInfo()
    for key, item  in pairs(config) do
        if moduleInfo[key] and moduleInfo[key].IfOpen == 1 and platform:getConfigItem(item.id) == "true" then
            local tempBtn = ui.newButton({
            normalImage= item.image,
            clickAction= function()
            local content = {
            Platform= item.id,
            Title= TR("邀请好友"),
            Url= "https://www.facebook.com/inuyasha.mobile",
            Text= string.format(TR("我正在和犬夜叉、戈薇一起挑战黑暗大妖王奈落！赶紧来一起加入吧，现在来就送铁碎牙！我的邀请码：%s！"), self.model.code),
            }
            Ctrl.shareContent(content)
        end
        })
        tempBtn:setScale(0.4)
        table.insert(nodeList, tempBtn)
    end
end

local shareNode = Ctrl.linearLayout({
nodes= nodeList,
margin= 5, direction= "horizontal",
})
shareNode:align(display.LEFT_CENTER, 500, parentSize.height - 230)
parent:addChild(shareNode)
end

local listview = self:newGiftView()
listview:align(display.LEFT_BOTTOM, 35, 10)
parent:addChild(listview)
self.handler.list = function(list)
listview:reloadData(list)
end
end


function InviteFriendLayer:newGiftView()
    local nodeSize = cc.size(910, 295)
    local cellSize = cc.size(910, 150)

    local function cellHandler(parent, index, model)
    local parentSize = parent:getContentSize()

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(parentSize.width-30, 8))
    lineSprite:align(display.CENTER_BOTTOM, parentSize.width/2, 0)
    parent:addChild(lineSprite)

    -- 标题
    local title1Label = ui.newLabel({
    text= model.RemainCount and TR("邀请一个好友获得") or TR("邀请好友中"),
    font= _FONT_PANGWA, size= 24, color= cc.c3b(255, 212, 95),
    needOutLine= true,
    })
    local title2Label = ui.newLabel({
    text= model.RemainCount and string.format(TR("最多邀请%d次"), 15) or string.format(TR("%d位达到%d级"), model.needNum, model.needLV),
    font= _FONT_PANGWA, size= 24,
    needOutLine= true,
    })
    local titleNode = Ctrl.linearLayout({
    nodes= {title1Label, title2Label},
    direction= "vertical", margin= 5,
    })
    titleNode:align(display.LEFT_CENTER, 40, parentSize.height/2)
    parent:addChild(titleNode)

    -- 奖品
    local nodes = {}
    local rewards = AnalysisStrResList(model["resourceList"])
    for i, v in ipairs(rewards) do
        local itemNode = createCardNode({
        resourceTypeSub = v.resourcetypeSub, modelId = v.modelId, num = v.count,
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
        isTouch = true
        })
        table.insert(nodes, itemNode)
    end

    local itemList = Ctrl.newWidget()
    Ctrl.linearLayout({
    parent= itemList, nodes= nodes, direction= "horizontal", margin= 30,
    })
    itemList:align(display.LEFT_CENTER, model.RemainCount and 360 or 240, parentSize.height/2+15)
    parent:addChild(itemList)

    -- 领取
    local obtainButton = ui.newButton({
    normalImage = (model.RemainCount and model.CanReceiveCount > 0 or model.state == 2) and "c_76.png" or "c_134.png",
    text = (model.state == 3) and TR("已领取") or TR("领取"),
    clickAction= function(sender, event)
    if model.RemainCount then
        if model.CanReceiveCount > 0 then
            self:requestReceiveEvery()
        else
        ui.showFlashView(TR("邀请好友后即可领取"))
    end
else
self:requestReceive(model["ID"])
sender.model = model
self.nodes.obtain = sender
end
end,
})
obtainButton:setPosition(parentSize.width-100, parentSize.height/2)
parent:addChild(obtainButton)

if model.RemainCount then
    obtainButton:setPosition(parentSize.width - 120, parentSize.height * 0.65)
    local tempLabel = ui.newLabel({
    text= string.format(TR("剩余领取次数：%d"), model.RemainCount),
    font= _FONT_DEFAULT,
    size= 24,
    needOutLine = true,
    --                needShadow= true,
    })
    tempLabel:setPosition(parentSize.width - 120, parentSize.height * 0.3)
    parent:addChild(tempLabel)
end
end

local listview = ui.newListView({
direction= "vertical",
viewSize= nodeSize,
itemSize= cellSize,
cellHandler= cellHandler,
})

listview:reloadData()
return listview
end


function InviteFriendLayer:requestSync()
    self.params.parent:newRequest({
    module= "ShareInvite",
    method= "GetInviteInfo",
    callback= self.handleSync,
    context= self,
    })
end


function InviteFriendLayer:handleSync(ok, content)
    if not ok then return end
        content = content["InviteInfo"]

        local model = self.model
        local handler = self.handler

        model.code = content["InviteId"]
        handler.code(model.code)

        local dataset = clone(InviteConditionRewardModel.items)
        local receivedList = content["ReceivedList"]
        local notReceiveList = content["NotReceiveList"]

        for _, v in ipairs(dataset) do
            for _, w in ipairs(receivedList) do
                if v.ID == w then
                    -- 已领取
                    v.state = 3
                end
            end

            if not v.state then
                for _, w in ipairs(notReceiveList) do
                    if v.ID == w then
                        -- 可领取
                        v.state = 2
                    end
                end

                if not v.state then
                    -- 不能领取
                    v.state = 1
                end
            end
        end

        if content.RemainCount and content.RemainCount > 0 then -- 如果邀请好友次数大于0 则在开始位置还需要显示一条特殊记录
            table.insert(dataset, 1, {
            RemainCount = content.RemainCount,         -- 剩余次数（总次数 － 已领取的次数）
            CanReceiveCount = content.CanReceiveCount, -- 可领取的次数
            resourceList = InviteConfig.items[1].everyReward
            })
        end

        model.list = dataset
        handler.list(model.list)

        self.mRewardList = dataset
    end

    function InviteFriendLayer:requestReceive(id)
        self.params.parent:newRequest({
        module= "ShareInvite",
        method= "ReceiveReward",
        data = {id},
        callback= self.handleReceive,
        context= self,
        })
    end

    function InviteFriendLayer:handleReceive(ok, content)
        if not ok then return end

            local button = self.nodes.obtain

            button:setTitleText(TR("已领取"))
            button:loadTextureNormal("c_134.png")
            button.model.state = 3

            self.params.updateHandler()
            self.params.bubbleHandler()
            Ctrl.showRewardList(content)
        end

        function InviteFriendLayer:requestReceiveEvery()
            self.params.parent:newRequest({
            module= "ShareInvite",
            method= "ReceiveEvery",
            data = {},
            callback= self.handleReceiveEvery,
            context= self,
            })
        end

        function InviteFriendLayer:handleReceiveEvery(ok, content)
            if not ok then return end

                for index, item in pairs(self.mRewardList) do
                    if item.RemainCount then
                        item.RemainCount = item.RemainCount - 1
                        item.CanReceiveCount = item.CanReceiveCount - 1
                        if item.RemainCount <= 0 then
                            table.remove(self.mRewardList, index)
                        end

                        break
                    end
                end
                self.handler.list(self.mRewardList)

                self.params.updateHandler()
                self.params.bubbleHandler()
                Ctrl.showRewardList(content)
            end

            function InviteFriendLayer:requestObtain(code)
                self.params.parent:newRequest({
                module= "ShareInvite",
                method= "AddInvite",
                data = {code},
                callback= self.handleObtain,
                context= self,
                })
            end


            function InviteFriendLayer:handleObtain(ok, content)
                if not ok then return end
                    dump(content, "obtain")

                    self.params.updateHandler()
                    self.params.bubbleHandler()
                    Ctrl.showRewardList(content)
                end


                return InviteFriendLayer
