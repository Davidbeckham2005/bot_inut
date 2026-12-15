--[[
-- 文件名：GuildMemberLayer.lua
-- 描述：公会成员模块
-- 创建人：zhangwei
-- 创建时间：2014.10.08
--]]

require("Config.GuildPostModel")
require("Config.HeroModel")

local Ctrl = require("Common.Ctrl")
local Guild = require("Guild.GuildCommonFunc")


local GuildMemberLayer = class("GuildMemberLayer", function()
    return Ctrl.newFrame({
        name= "GuildMemberLayer",
        background= "c_36.png",
    })
end)


--[[
-- @param params = {
-- postId=,
-- player=,
-- list=,
-- callback=,
-- updateHandler = function(event, data) end,
-- }
--]]
function GuildMemberLayer:ctor(params)
    if not params then params = NULL end

    self.params = params

    local player = NetworkResData:getPlayerInfo()
    self.player = player

    self.handler = {
        callback= params.callback
    }

    self.model = {
        guildId = player.GuildId,
        list = params.list,
        post= nil,
        user= nil,
    }

    self:initUI()

    if self.model.guildId ~= EMPTY_ENTITY_ID and not params.list then
        self:requestSync()
    end
end


function GuildMemberLayer:initUI()
    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()

    local model = self.model
    local handler = self.handler
    local fontName = _FONT_PANGWA
    local fontSize = 26


    local title = Guild.newTitleNode(TR("公会成员"))
    title:setPosition(parentSize.width/2, parentSize.height-60)
    parent:addChild(title)


    local titleSize = cc.size(985, 50)
    local titleNode = Ctrl.newNode()
    titleNode:setContentSize(titleSize)
    titleNode:align(display.LEFT_TOP, 65, parentSize.height-120)
    parent:addChild(titleNode)

    local titleLabel = ui.newLabel({
        text= TR("成员"), font= fontName, size= fontSize,
        needOutLine= true,
    })
    titleLabel:align(display.LEFT_BOTTOM, 70, 10)
    titleNode:addChild(titleLabel)

    local postLabel = ui.newLabel({
        text= TR("职位"), font= fontName, size= fontSize,
        needOutLine= true,
    })
    postLabel:align(display.LEFT_BOTTOM, 415, 10)
    titleNode:addChild(postLabel)

    local contributeLabel = ui.newLabel({
        text= TR("贡献"), font= fontName, size= fontSize,
        needOutLine= true,
    })
    contributeLabel:align(display.LEFT_BOTTOM, 535, 10)
    titleNode:addChild(contributeLabel)

    local stateLabel = ui.newLabel({
        text= TR("状态"), font= fontName, size= fontSize,
        needOutLine= true,
    })
    stateLabel:align(display.LEFT_BOTTOM, 670, 10)
    titleNode:addChild(stateLabel)

    local countSprite = ui.newSprite("c_12.png")
    countSprite:align(display.LEFT_BOTTOM, 780, 5)
    titleNode:addChild(countSprite)

    local countLabel = ui.newLabel({
        text = TR("在线成员："), size= 22,
        font = _FONT_PANGWA,
    })
    countLabel:align(display.LEFT_BOTTOM, 5, 8)
    countSprite:addChild(countLabel)

    local countValue = ui.newLabel({
        text= "0 / 0", color= cc.c3b(100, 255, 70), size= 22,
        font = _FONT_PANGWA,
    })
    countValue:align(display.LEFT_BOTTOM, 105, 10)
    countSprite:addChild(countValue)


    local memberView = self:newMemberView()
    memberView:align(display.LEFT_BOTTOM, 84, 40)
    memberView:reloadData(model.list)
    parent:addChild(memberView)

    handler.list = function(to, from)
        local online = 0
        for i, v in ipairs(to) do
            if v["IsActive"] then online = online + 1 end
        end
        countValue:setString(string.format("%d / %d", online, #to))
        memberView:reloadData(to)
    end
end


function GuildMemberLayer:newMemberView()
    local nodeSize = cc.size(963, 435)
    local playerInfo = NetworkResData:getPlayerInfo()

    local function cellHandler(parent, index, model)
        local parentSize = parent:getContentSize()
        local container = ui.newSprite("c_80.png")
        container:setPosition(parentSize.width/2, parentSize.height/2)
        parent:addChild(container)
        parent = container

        local avatar = require("Common.CardNode").new()
        avatar:setHero({
            HeroModelId = model["HeadImageId"]}, 
            {CardShowAttr.eBorder},
            false, nil, model.FashionModelId)
        avatar:setPosition(80, parentSize.height * 0.6)
        parent:addChild(avatar)

        local vipStr = model["Vip"] > 10 and string.format("Siêu VIP%d",model["Vip"] - 10) or string.format("VIP%d",model["Vip"])
        local vipLv = ui.newLabel({
            text        = vipStr,
            size        = 22,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        vipLv:setPosition(cc.p(80, 30))
        parent:addChild(vipLv)

        local nameLabel = ui.newLabel({
            text        = string.format("%d %s",model["Lv"],model["Name"]),
            size        = 26,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        nameLabel:align(display.LEFT_CENTER, 145, parentSize.height * 0.65)
        parent:addChild(nameLabel)

        local fapLabel = ui.newLabel({
            text        = string.format(TR("战力:#00FF00%d"), model["FAP"]), 
            size        = 24,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        fapLabel:align(display.LEFT_CENTER, 145, parentSize.height * 0.35)
        parent:addChild(fapLabel)

        local postCfg = GuildPostModel.items[model["PostId"]]
        local postLabel = ui.newLabel({
            text        = (postCfg and postCfg.name) or TR("Thành Viên"), 
            size        = 24, 
            color       = cc.c3b(10, 165, 165),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        postLabel:align(display.LEFT_CENTER, 400, parentSize.height/2)
        parent:addChild(postLabel)

        local contributeSprite = ui.newSprite("dz_4.png")
        local backSize = contributeSprite:getContentSize()
        contributeSprite:align(display.LEFT_CENTER, 500, parentSize.height/2)
        parent:addChild(contributeSprite)

        local contributeLabel = ui.newLabel({
            text        = model["FundTotal"], 
            size        = 24, 
            color       = cc.c3b(100, 255, 70),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        contributeLabel:setPosition(backSize.width/2, backSize.height/2)
        contributeSprite:addChild(contributeLabel)

        local stateSprite = ui.newSprite("dz_4.png")
        stateSprite:align(display.LEFT_CENTER, 640, parentSize.height/2)
        parent:addChild(stateSprite)

        local isActive = model["IsActive"]
        local stateText, stateColor
        if isActive then
            stateText  = TR("在线")
            stateColor = cc.c3b(100, 255, 70)
        else
            local outtime = model["OutTime"]
            stateText  = TR("离线")..Guild.outtimeFormat(outtime)
            stateColor = cc.c3b(180, 0, 0)
        end

        local stateLabel = ui.newLabel({
            text        = stateText, 
            size        = 20, 
            color       = stateColor,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        stateLabel:setPosition(backSize.width/2, backSize.height/2)
        stateSprite:addChild(stateLabel)

        local actionText
        if self.params.postId then
            if self.params.player and self.params.player["Id"] == model["Id"] then
                actionText = TR("卸任")
            elseif self.params.postId == model["PostId"] or model["Id"] == self.player["PlayerId"] then
                return
            else
                actionText = TR("任命")
            end
        elseif model["Id"] == self.player["PlayerId"] then
            -- 如果是玩家自己，则用框框标记处理
            local tempSprite = ui.newScale9Sprite("jd_3.png")
            tempSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height / 2 + 5))
            tempSprite:setContentSize(cc.size(parentSize.width - 30, parentSize.height - 20))
            parent:addChild(tempSprite)

            if model["PostId"] == Guild.postIds[1] then
                return
            end
            actionText = TR("退会")
        else
            actionText = TR("操作")
        end

        local function clickHandler(sender, event)
            if self.params.postId then
                self:requestAssign(model)
            elseif model["Id"] == self.player["PlayerId"] then
                Ctrl.showMessageBox({
                    text= TR("确认要退出吗？"),
                    callback= function()
                        self:requestQuit()
                    end,
                })
            else
                self:showActionView(model)
            end
        end

        local actionBtn = ui.newButton({
            normalImage= (model["Id"] == self.player["PlayerId"]) and "c_78.png" or "c_76.png",
            text= actionText,
            clickAction= clickHandler,
        })
        actionBtn:setPosition(865, parentSize.height/2)
        parent:addChild(actionBtn)
    end

    local listview = ui.newListView({
        direction   = "vertical",
        viewSize    = nodeSize,
        margin      = -10,
        itemSize    = Ctrl.getImageSize("c_80.png"),
        cellHandler = cellHandler,
    })

    return listview
end


function GuildMemberLayer:showActionView(model)
    local frame = Ctrl.newFrame({
        name= "GuildMemberOPLayer",
        background= "c_43.png",
    })

    local container = frame:getInnerContainer()
    local nodeSize = container:getContentSize()

    local list = {}

    if model["IsFriend"] == 0 then
        table.insert(list, {text= TR("加为好友"), callback= function()
            Ctrl.showMessageBox({
                edit= TR("请求好友"),
                callback= function()
                    self:requestMakeFriend(model, TR("请求好友"))
                end,
            })
        end})
    else
        table.insert(list, {text= TR("联络好友"), callback= function()
            Ctrl.showMessageBox({
                edit= TR("联络好友"),
                callback= function()
                    self:requestSendMessage(model, TR("联络好友"))
                end,
            })
        end})
    end

    table.insert(list, {text= TR("查看阵容"), callback= function()
        Ctrl.showPlayerFormation(model["Id"], model["Lv"])
    end})

    if self.model.post and self.model.post:access(GuildAuth.eMemberOut) and self.model.post["ID"] < model["PostId"] then
        table.insert(list, {text= TR("踢出公会"), callback= function()
            Ctrl.showMessageBox({
                text= TR("确认将玩家踢出公会吗？"),
                callback= function()
                    self:requestKickout(model)
                end,
            })
        end})
    end

    local nodes = {}
    for i, v in ipairs(list) do
        local button = ui.newButton({
            normalImage= "c_7.png",
            text= v.text,
            clickAction= v.callback,
        })
        table.insert(nodes, button)
    end

    local actionNode = Ctrl.linearLayout({nodes= nodes, direction= "vertical", margin= 30})
    actionNode:align(display.CENTER, nodeSize.width/2, nodeSize.height/2)
    container:addChild(actionNode)

    frame:addSelf()
    self._actionView = frame
end


function GuildMemberLayer:requestSync()
    self:newRequest({
        module= "Guild",
        method= "GetGuildMembers",
        callback= self.handleSync,
        context= self,
    })
end


function GuildMemberLayer:handleSync(ok, content)
    if not ok then return end

    local saved = nil
    local model = self.model
    local handler = self.handler

    saved = model.list
    model.list = content["GuildMembersInfo"]
    table.sort(model.list, function(x, y)
        return x["PostId"] < y ["PostId"]
    end)

    for i, v in ipairs(model.list) do
        if v["Id"] == self.player["PlayerId"] then
            model.post = Guild.newPost(v["PostId"])
            break
        end
    end

    handler.list(model.list, saved)
end


-- 任命职务
function GuildMemberLayer:requestAssign(model)
    local method, data

    if self.params.player then
        if self.params.player["Id"] == model["Id"] then
            method = "PostChange"
            self.params.postId = Guild.postIds[4]
            data = {model["Id"], Guild.postIds[4]}
        else
            method = "PostAlter"
            data = {self.params.postId, self.params.player["Id"], model["Id"]}
        end
    else
        method = "PostChange"
        data = {model["Id"], self.params.postId}
    end

    self.model.user = model
    self:newRequest({
        module= "Guild",
        method= method,
        data= data,
        callback= self.handleAssign,
        context= self,
    })
end


function GuildMemberLayer:handleAssign(ok, content)
    if not ok then return end

    local message

    if self.params.player then
        self.params.player["PostId"] = Guild.postIds[4]
        if self.model.user["Id"] == self.params.player["Id"] then
            message = TR("卸任成功")
        end
    end

    if not message then
        message = TR("任命成功")
    end

    self.model.user["PostId"] = self.params.postId

    ui.showFlashView(message)
    self.handler.callback()
    self:removeSelf()
end


-- 结交好友
function GuildMemberLayer:requestMakeFriend(model, message)
    self.model.user = model

    self:newRequest({
        module= "FriendMessage",
        method= "FriendApply",
        data= {model["Id"], message},
        callback= self.handleMakeFriend,
        context= self,
    })
end


function GuildMemberLayer:handleMakeFriend(ok, content)
    if not ok then return end

    --self.model.user["PostId"] = self.model.postId

    ui.showFlashView(TR("发送成功"))
end


function GuildMemberLayer:requestSendMessage(model, message)
    self.model.user = model

    self:newRequest({
        module= "FriendMessage",
        method= "SendFriendMessage",
        data= {model["Id"], message},
        callback= self.handleSendMessage,
        context= self,
    })
end


function GuildMemberLayer:handleSendMessage(ok, content)
    if not ok then return end

    --self.model.user["PostId"] = self.model.postId

    ui.showFlashView(TR("发送成功"))
end


function GuildMemberLayer:requestKickout(model)
    self.model.user = model

    self:newRequest({
        module= "Guild",
        method= "KickOutGuild",
        data= {model["Id"]},
        callback= self.handleKickout,
        context= self,
    })
end


function GuildMemberLayer:handleKickout(ok, content)
    if not ok then return end

    local model = self.model
    local handler = self.handler
    local user = model.user

    for i, v in ipairs(model.list) do
        if v["Id"] == user["Id"] then
            table.remove(model.list, i)
            break
        end
    end

    handler.list(model.list)
    self._actionView:removeSelf()
    ui.showFlashView(TR("成功踢出"))

    if self.params.updateHandler then
        self.params.updateHandler("kickout", user)
    end
end


function GuildMemberLayer:requestQuit()
    self:newRequest({
        module= "Guild",
        method= "ExitGuild",
        callback= self.handleQuit,
        context= self,
    })
end


function GuildMemberLayer:handleQuit(ok, content)
    if not ok then return end

    self.player.GuildId = EMPTY_ENTITY_ID
    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
end


function GuildMemberLayer:newRequest(config)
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


return GuildMemberLayer
