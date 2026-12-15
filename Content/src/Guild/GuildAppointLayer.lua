--[[
-- 文件名：GuildAppointLayer.lua
-- 描述：公会任免模块
-- 创建人：zhangwei
-- 创建时间：2014.10.08
--]]

require("Config.GuildConfig")
require("Config.HeroModel")

local Ctrl = require("Common.Ctrl")
local Guild = require("Guild.GuildCommonFunc")


local GuildAppointLayer = class("GuildAppointLayer", function()
    return Ctrl.newFrame({
        name= "GuildAppointLayer",
        background= "c_36.png",
    })
end)


function GuildAppointLayer:ctor(params)

    local config = GuildConfig.items[1]

    local guild = NetworkResData:getGuildInfo()["GuildInfo"]

    local player = NetworkResData:getPlayerInfo()
    self.player = player

    self.handler = {}
    self.model = {
        levelLimit= config.dismissGuildLVMax,
        impeachTime= config.impeachOfflineTimeMin * 60 * 60,
        impeachDiamond= config.impeachUseDiamond,

        guildLevel = guild.Lv,
        guildId = player.GuildId,
        post = nil,
        list = nil,
        vice = nil,
        user = nil,
        outtime = 0,
    }

    self:initUI()

    self:requestSync()
end


function GuildAppointLayer:initUI()
    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()


    local backSprite = ui.newSprite("gh_39.jpg")
    local backSize = backSprite:getContentSize()
    backSprite:align(display.CENTER_BOTTOM, parentSize.width/2-8, 30)
    parent:addChild(backSprite)


    local titleNode = Guild.newTitleNode(TR("职位任免"))
    titleNode:setPosition(parentSize.width/2, parentSize.height-60)
    parent:addChild(titleNode)



    local gridSprite = ui.newSprite("gh_28.png")
    gridSprite:setPosition(backSize.width/2, backSize.height/2)
    backSprite:addChild(gridSprite)

    local list = {
        {id= 1, icon= "gh_21.png", post= "gh_25.png", player= "", x= 480, y= 380, offset= 90},
        {id= 2, icon= "gh_22.png", post= "gh_26.png", player= "", x= 245, y= 255, offset= 80},
        {id= 2, icon= "gh_22.png", post= "gh_26.png", player= "", x= 740, y= 255, offset= 80},
        {id= 3, icon= "gh_23.png", post= "gh_27.png", player= "", x= 125, y= 125, offset= 70},
        {id= 3, icon= "gh_23.png", post= "gh_27.png", player= "", x= 370, y= 125, offset= 70},
        {id= 3, icon= "gh_23.png", post= "gh_27.png", player= "", x= 610, y= 125, offset= 70},
        {id= 3, icon= "gh_23.png", post= "gh_27.png", player= "", x= 855, y= 125, offset= 70},
    }

    local function clickHandler(i, v)
        local postId = Guild.postIds[v.id]
        local player = self.nodes[i].player
        if self.model.post:access(GuildAuth.ePostChange) then
            local layer = require("Guild.GuildMemberLayer").new({
                postId= postId,
                player= player,
                list= self.model.list,
                callback= function()
                    self:handleSync(true, {GuildMembersInfo= self.model.list})
                end,
            })
            layer:addSelf()
        end
    end

    local nodes = {}

    for i, v in ipairs(list) do
        local iconBtn = ui.newButton({
            normalImage= v.icon,
            clickAction= function()
                clickHandler(i, v)
            end,
        })
        iconBtn:setEnabled(v.id > 1)
        iconBtn:setPosition(v.x, v.y)
        backSprite:addChild(iconBtn)

        local postSprite = ui.newSprite(v.post)
        postSprite:setPosition(v.x+v.offset, v.y)
        backSprite:addChild(postSprite)

        local nameButton = ui.newButton({
            normalImage= "gh_24.png",
            text= v.player,
            clickAction= function()
                clickHandler(i, v)
            end,
        })
        nameButton:setEnabled(v.id > 1)
        nameButton:setTag(v.id)
        nameButton:setPosition(v.x, v.y-v.offset)
        backSprite:addChild(nameButton)

        table.insert(nodes, nameButton)
    end
    self.nodes = nodes


    self.handler.post = function(post)
        if self._authAction then self._authAction:removeFromParent() end
        local authAction = self:newAuthAction(post:index())
        authAction:align(display.TOP_RIGHT, 970, 480)
        backSprite:addChild(authAction)
        self._authAction = authAction
    end
end


function GuildAppointLayer:newAuthAction(index)
    local nodeSize = cc.size(150, 150)
    local container = Ctrl.newNode()
    container:setContentSize(nodeSize)
    if index == 1 then
        local assignBtn = ui.newButton({
            normalImage= "c_76.png",
            text= TR("转让"),
            clickAction= function(sender, event)
                if #self.model.vice > 0 then
                    self:showAssignBox({
                        list = self.model.vice,
                        callback= function(user)
                            self:requestTransfer(user)
                        end
                    })
                else
                    ui.showFlashView(TR("只能转让给副会长"))
                end
            end,
        })
        assignBtn:setPosition(nodeSize.width/2, 110)
        container:addChild(assignBtn)

        local disbandBtn = ui.newButton({
            normalImage= "c_76.png",
            text= TR("解散"),
            clickAction= function(sender, event)
                if self.model.guildLevel > self.model.levelLimit then
                    ui.showFlashView(string.format(TR("大于%d的公会不能解散"), self.model.levelLimit))
                else
                    Ctrl.showMessageBox({
                        text= TR("确定要解散公会吗？"),
                        callback= function()
                            self:requestDisband()
                        end,
                    })
                end
            end,
        })
        disbandBtn:setPosition(nodeSize.width/2, 40)
        container:addChild(disbandBtn)
    else
        local recallBtn = ui.newButton({
            normalImage= "c_76.png",
            text= TR("罢免"),
            clickAction= function(sender, event)
                if self.model.outtime > self.model.impeachTime then
                    Ctrl.showMessageBox({
                        text= TR("确定要罢免会长吗？"),
                        callback= function()
                            self:requestImpeach()
                        end,
                    })
                else
                    ui.showFlashView(TR("会长一直都在"))
                end
            end,
        })
        recallBtn:setPosition(nodeSize.width/2, 110)
        container:addChild(recallBtn)


        local timeLabel = ui.newLabel({
            text = TR("会长离线时间：在线"), 
            size = 22,
        })
        timeLabel:setAnchorPoint(cc.p(1, 0.5))
        timeLabel:setPosition(nodeSize.width - 5, 70)
        container:addChild(timeLabel)

        self.handler.outtime = function(to, from)
            local outtime = Guild.outtimeFormat(self.model.outtime)
            if not outtime or #outtime == 0 then outtime = TR("在线") end
            timeLabel:setString(TR("会长离线时间：")..outtime)
        end

        local day = 24 * 60 * 60
        local count = self.model.impeachTime / day
        local descLabel = ui.newLabel({
            text    = string.format(TR("会长%d天不在线可罢免"), count), 
            size    = 22, 
            color   = cc.c3b(255, 0, 35),
        })
        descLabel:setAnchorPoint(cc.p(1, 0.5))
        descLabel:setPosition(nodeSize.width - 5, 40)
        container:addChild(descLabel)
    end

    return container
end


function GuildAppointLayer:showAssignBox(params)
    local frame = Ctrl.newFrame({
        name= "MessageBoxLayer",
        background= "c_43.png",
        title = TR("转让会长"),
    })

    local parent = frame:getInnerContainer()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)


    --[[local titleLabel = ui.newLabel({
        text= TR("转让会长"),
        font= _FONT_PANGWA,
        size= 30,
        needOutLine= true,
        --needShadow= true,
        --outlineColor= ColorList.ccOutline,
    })
    titleLabel:setPosition(nodeSize.width/2, nodeSize.height-30)
    container:addChild(titleLabel)--]]



    local message = ui.newLabel({
        text= TR("会长只能转让给副会长，转让之后就不能后悔了，想清楚哦亲～！"),
        font= _FONT_PANGWA,
        size= 22,
        color= ColorList.ccBlack,
        dimensions= cc.size(420, 50),
    })
    message:setPosition(nodeSize.width/2, nodeSize.height-40)
    container:addChild(message)


    local backSize = cc.size(450, 180)
    local background = ui.newScale9Sprite("c_54.png")
    background:setContentSize(backSize)
    background:setPosition(nodeSize.width/2, 200)
    container:addChild(background)


    local descText = ui.newLabel({
        text= TR("请选择你想要转让的副会长"),
        font= _FONT_PANGWA,
        needShadow= true,
        size= 20,
        color= cc.c3b(250, 250, 130),
    })
    descText:setPosition(backSize.width/2, backSize.height-20)
    background:addChild(descText)


    local nodes = {}
    local selectUser = params.list[1]
    local selectSprite = ui.newSprite("c_34.png")

    for i, v in ipairs(params.list) do
        local avatar = require("Common.CardNode").new({
            isTouchEnabled= true,
            onClickCallback= function(sender, event)
                local x, y = sender:getParent():getPosition()
                selectSprite:stopAllActions()
                selectSprite:runAction(cc.MoveTo:create(0.2, cc.p(x, y+18)))
                selectUser = v
            end
        })
        avatar:setHero({HeroModelId= v["HeadImageId"]}, 
            {CardShowAttr.eBorder}, false, nil, v.FashionModelId)

        local nameLabel = ui.newLabel({
            text= v["Name"], font= _FONT_PANGWA, size= 26,
            needShadow= true,
            --outlineColor= ColorList.ccOutline,
        })

        table.insert(nodes, Ctrl.linearLayout({nodes= {avatar, nameLabel}, direction= "vertical", margin= 5}))
    end

    local viceNode = Ctrl.linearLayout({nodes= nodes, direction= "horizontal", margin= 100})
    viceNode:align(display.CENTER, backSize.width/2, backSize.height/2-15)
    background:addChild(viceNode)

    local x, y = nodes[1]:getPosition()
    selectSprite:setPosition(x, y+18)
    viceNode:addChild(selectSprite)


    local confirmBtn = ui.newButton({
        normalImage= "c_7.png",
        text= TR("确定"),
        clickAction= function()
            params.callback(selectUser)
            frame:removeSelf()
        end,
    })
    confirmBtn:setPosition(nodeSize.width/2, 60)
    container:addChild(confirmBtn)

    frame:addSelf()
end


function GuildAppointLayer:requestSync()
    self:newRequest({
        module= "Guild",
        method= "GetGuildMembers",
        callback= self.handleSync,
        context= self,
    })
end


function GuildAppointLayer:handleSync(ok, content)
    if not ok then return end


    local model = self.model
    local handler = self.handler

    local list = content["GuildMembersInfo"]
    table.sort(list, function(x, y)
        return x["PostId"] < y ["PostId"]
    end)

    model.vice = {}
    for i, v in ipairs(list) do
        if v["PostId"] == Guild.postIds[1] then
            model.outtime = v["OutTime"]
        elseif v["PostId"] == Guild.postIds[2] then
            table.insert(model.vice, v)
        end

        if v["Id"] == self.player["PlayerId"] then
            model.post = Guild.newPost(v["PostId"])
            handler.post(model.post)
        end

        if i > 8 then
            if not model.post then
                model.post = Guild.newPost(Guild.postIds[4])
                handler.post(model.post)
            end
            break
        end
    end

    if handler.outtime then handler.outtime(model.outtime) end

    local k, size = 1, #list
    local postId, player, isEmpty
    for i, v in ipairs(self.nodes) do
        isEmpty = true
        postId = Guild.postIds[v:getTag()]

        for i=k, size do
            player = list[i]
            if postId == player["PostId"] then
                v:setTitleText(player["Name"])
                v.player = player
                k = i + 1
                isEmpty = false
                break
            end
        end

        if isEmpty then
            v:setTitleText(TR(""))
            v.player = nil
        end
    end

    model.list = list
end


function GuildAppointLayer:requestTransfer(model)
    self.model.user = model

    self:newRequest({
        module= "Guild",
        method= "PostAssignment",
        data= {model["Id"]},
        callback= self.handleTransfer,
        context= self,
    })
end


function GuildAppointLayer:handleTransfer(ok, content)
    if not ok then return end

    self.model.user["PostId"] = Guild.postIds[1]
    self.model.list[1]["PostId"] = Guild.postIds[4]
    table.sort(self.model.list, function(x, y)
        return x["PostId"] < y ["PostId"]
    end)

    self:handleSync(true, {GuildMembersInfo= self.model.list})
    ui.showFlashView(TR("转让成功"))
end


function GuildAppointLayer:requestDisband()
    self:newRequest({
        module= "Guild",
        method= "DismissGuild",
        callback= self.handleDisband,
        context= self,
    })
end


function GuildAppointLayer:handleDisband(ok, content)
    if not ok then return end

    self.player.GuildId = EMPTY_ENTITY_ID
    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
end



function GuildAppointLayer:requestImpeach()
    self:newRequest({
        module= "Guild",
        method= "GuildImpeach",
        callback= self.handleImpeach,
        context= self,
    })
end


function GuildAppointLayer:handleImpeach(ok, content)
    if not ok then return end
    for i,v in pairs(self.model.list or {}) do
        if v.Id == NetworkResData:getPlayerInfo(false).PlayerId then
            v["PostId"] = Guild.postIds[1]
            break
        end
    end
    self.model.list[1]["PostId"] = Guild.postIds[4]
    table.sort(self.model.list, function(x, y)
        return x["PostId"] < y ["PostId"]
    end)
    self.handler.outtime = nil
    self:handleSync(true, {GuildMembersInfo = self.model.list})

    ui.showFlashView(TR("罢免成功"))
end



function GuildAppointLayer:newRequest(config)
    LoadingWait:begin()
    HttpRequest(config.module, config.method, config.data, function(retVal)
        LoadingWait:ends()

        local args = {}
        if config.context then table.insert(args, config.context) end

        if retVal then
            if retVal.Status == 0 then
                table.insert(args, true)
                table.insert(args, retVal.Value)
            else
                table.insert(args, false)
                table.insert(args, retVal.Status)
            end

            config.callback(unpack(args))
        else
            print("[error] no response")
        end
    end)
end


return GuildAppointLayer
