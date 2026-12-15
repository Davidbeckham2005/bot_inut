--[[
-- 文件名：GuildSlaveScene.lua
-- 描述：雇佣兵页面
-- 创建人：zhangwei
-- 创建时间：2014.09.16
--]]

require("Config.GuildShareRelation")
require("Config.HeroModel")

local Ctrl = require("Common.Ctrl")


local GuildSlaveScene = class("GuildSlaveScene", function()
    return Ctrl.newFrame({
        name= "GuildSlaveScene",
        title= TR("公会佣兵"),
        attrs= {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    })
end)


function GuildSlaveScene:ctor(params)
    local dataset = {}
    local herolist = NetworkResData:getHeroList()
    local player = NetworkResData:getPlayerInfo()

    local slotlist = NetworkResData:getFormationInfo().SlotInfos
    for slot, hero in ipairs(slotlist) do
        local entityId = hero["HeroId"]
        if entityId ~= EMPTY_ENTITY_ID then
            for _, v in ipairs(herolist) do
                if v["Id"] == entityId then
                    local item = copyTable(v)
                    item.Slot = slot
                    item.FAP = hero["Property"]["FAP"]
                    item.PlayerName = player["PlayerName"]
                    item.Name = Ctrl.getItemName({type= ResourcetypeSub.eHero, id= item.HeroModelId})
                    table.insert(dataset, item)
                    break
                end
            end
        end
    end

    self.nodes = {}
    self.handler = {}
    local defaultShareHero = nil
    for _, v in ipairs(dataset) do
        if not Ctrl.isPlayerModel(v.HeroModelId) then
            defaultShareHero = v
            break
        end
    end
    self.model = {
        -- 阵容列表
        slotlist = dataset,
        -- 共享列表
        slavelist = {},
        -- 共享学员
        shareHero = defaultShareHero,
        -- 共享学员的位置
        shareSlot = nil,
        --
        shareInterval = 0,
        shareGold = 0,
        shareTime = 0,
        startTime = 0,
        nowTime = 0,
        -- tab
        tabindex = 1,
    }

    self:initUI()
end


function GuildSlaveScene:onEnterTransitionFinish()
    self:setTimeEvent(true)
    self:requestSync()
end

function GuildSlaveScene:onExitTransitionStart()
    self:setTimeEvent(false)
end

function GuildSlaveScene:onClose()
    game.replaceScene(require("Guild.GuildHomeScene").new(), "CCtransitionCrossFade", 0.3)
end


function GuildSlaveScene:initUI()
    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()
    local cellSize = cc.size(1105, 513)


    local descLabel = ui.newLabel({
        text= TR("只有上阵战将才能共享成为佣兵，主角不能共享"),
        size= 26, color= ColorList.ccBlack,
    })
    descLabel:align(display.LEFT_BOTTOM, 410, 530)
    parent:addChild(descLabel)

    local backSprite = ui.newSprite("c_85.jpg")
    local backSize = backSprite:getContentSize()
    backSprite:setScaleX(cellSize.width/backSize.width)
    backSprite:setScaleY(cellSize.height/backSize.height)
    backSprite:align(display.LEFT_BOTTOM, 16, 10)
    parent:addChild(backSprite)

    local function cellHandler(parent, index)
        local handlers = {self.newOwnedSlave, self.newGuildSlave}
        local parentSize = parent:getContentSize()
        handlers[index](self, parent, parentSize)
        self.model.tabindex = index
    end

    local TabView = require("Common.TabView")
    local tabview = TabView.new({
        default= currLayer,
        tabList= {
            {text= TR("我的佣兵"), x= 20, y= cellSize.height},
            {text= TR("公会佣兵"), x= 180, y= cellSize.height},
        },
        cellSize = cellSize,
        cellHandler = cellHandler,
        changedHandler= function(index)
            if index == 1 then
                descLabel:setString(TR("只有上阵战将才能共享成为佣兵，主角不能共享"))
            else
                descLabel:setString(TR("公会佣兵可在勇闯金库的活动里面招募"))
            end
        end,
    })

    tabview:align(display.LEFT_BOTTOM, 16, 10)
    parent:addChild(tabview)
end


function GuildSlaveScene:newGuildSlave(container, nodeSize)
    local lineSprite = ui.newSprite("c_38.png")
    lineSprite:align(display.LEFT_TOP, 10, nodeSize.height+1)
    container:addChild(lineSprite, 1)

    local backSize = cc.size(1084, 500)
    local background = Ctrl.newNode()
    background:setContentSize(backSize)
    background:align(display.CENTER, nodeSize.width/2, nodeSize.height/2)
    container:addChild(background)


    local emptySprite = ui.newSprite("c_136.png")
    local emptyLabel = ui.newLabel({
        text        = TR("暂无任何信息"),
        font        = _FONT_PANGWA,
        size        = 28,
        needOutLine = true,
    })
    emptyLabel:setPosition(350, 100)

    --emptySprite:setVisible(false)
    emptySprite:addChild(emptyLabel)
    emptySprite:setPosition(nodeSize.width/2, nodeSize.height/2)
    container:addChild(emptySprite)



    local function cellHandler(parent, index, model)
        local nodes= {}

        for i, v in ipairs(model) do
            local slave = self:newSlaveItem(v)
            table.insert(nodes, slave)
        end

        local container = Ctrl.newWidget()
        Ctrl.linearLayout({parent= container, nodes= nodes, direction= "horizontal", margin= 20})
        container:align(display.LEFT_BOTTOM, 0, 0)
        parent:addChild(container)
    end

    local viewSize = cc.size(1075, 500)
    local cellSize = cc.size(1075, 143)

    local listview = ui.newListView({
        direction= "vertical",
        viewSize= viewSize,
        margin= 4,
        itemSize= cellSize,
        cellHandler= cellHandler,
    })
    listview:align(display.LEFT_BOTTOM, 5, 0)
    background:addChild(listview)

    self.handler.slavelist = function(to)
        if not to then return end
        emptySprite:setVisible(#to < 1)
        listview:reloadData(Ctrl.slice(to, 3))
    end

    self.handler.slavelist(self.model.slavelist)
end


function GuildSlaveScene:newOwnedSlave(container, nodeSize)
    local lineSprite = ui.newSprite("c_38.png")
    lineSprite:align(display.LEFT_TOP, 10, nodeSize.height+1)
    container:addChild(lineSprite, 1)


    local leftSize = cc.size(623, 494)
    local leftSprite = Ctrl.newNode()
    leftSprite:setContentSize(leftSize)
    leftSprite:align(display.LEFT_BOTTOM, 10, 10)
    container:addChild(leftSprite)

    local titleLabel = ui.newLabel({
        text        = TR("佣兵列表"),
        size        = 28,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    titleLabel:setPosition(leftSize.width/2, leftSize.height-30)
    leftSprite:addChild(titleLabel)

    local heroNodes = {}
    local slotNode = Ctrl.newWidget()

    -- 当前选中项
    local selectedSprite = ui.newSprite("gh_56.png")
    slotNode:addChild(selectedSprite)
    --selectedSprite:setVisible(false)

    local function clickHandler(sender)
        local model = sender.model
        if not self.model.shareSlot then
            self.model.shareHero = model
            self.handler.shareHero(model)
            local x, y = sender:getPosition()
            selectedSprite:align(display.CENTER, x, y)
        else
            ui.showFlashView(TR("每日仅能共享一个佣兵"))
        end
    end

    for i, v in ipairs(self.model.slotlist) do
        local slave = self:newSlaveItem(v, clickHandler)
        slave:setOpacity(0)
        table.insert(heroNodes, slave)
    end

    Ctrl.tableLayout({
        parent= slotNode,
        nodes= heroNodes, col= 2, row= 0,
        padding= {top= 0, right= 0, bottom= 10, left= 15},
    })
    slotNode:align(display.CENTER_TOP, leftSize.width/2, leftSize.height-55)
    leftSprite:addChild(slotNode)


    selectedSprite:setVisible(false)
    Ctrl.foreach(
    Ctrl.slice(heroNodes, 2),
    function(key, value, nextcall)
        local callback = Ctrl.wait("event", #value, nextcall)

        for i, v in ipairs(value) do
            local x, y = v:getPosition()
            v:setPosition(cc.p(x, y+80))
            v:runAction(cc.Sequence:create({
                cc.Spawn:create({cc.MoveTo:create(0.3, cc.p(x, y)), cc.FadeIn:create(0.3)}),
                cc.CallFunc:create(callback)
            }))
        end
    end,
    function()
        if self.model.shareHero and self.model.shareHero.Slot then
            local targetNode = nil
            for _, node in ipairs(heroNodes) do
                if node.model and node.model.Slot == self.model.shareHero.Slot then
                    targetNode = node
                    break
                end
            end
            if targetNode and not tolua.isnull(selectedSprite) then
                selectedSprite:setPosition(targetNode:getPosition())
                selectedSprite:setVisible(true)
            end
        end
    end)



    local rightSprite = ui.newSprite("gh_9.png")
    local rightSize = rightSprite:getContentSize()
    rightSprite:align(display.RIGHT_BOTTOM, nodeSize.width-5, 2)
    container:addChild(rightSprite)

    local timeLabel = ui.newLabel({
        text= string.format(TR("共享时间：%s"),
        formatTime(self.model.shareTime)),
        size= 24,
        color= ColorList.ccBlack,
    })
    timeLabel:setVisible(self.model.shareTime > 0)
    timeLabel:align(display.LEFT_CENTER, 105, rightSize.height-36)
    rightSprite:addChild(timeLabel)


    local slaveLabel = ui.newLabel({
        text= TR("每分钟收入："),
        size= 24, color= ColorList.ccBlack,
    })
    slaveLabel:align(display.RIGHT_CENTER, rightSize.width/2, rightSize.height-70)
    rightSprite:addChild(slaveLabel)

    local slaveValue = Ctrl.newCountNode({
        type= ResourcetypeSub.eGold,
        value= self.model.shareGold,
        color= ColorList.ccBlack, size= 26,
    })
    slaveValue:align(display.LEFT_CENTER, rightSize.width/2, rightSize.height-70)
    rightSprite:addChild(slaveValue)

    local function updateIncome()
        local model = self.model

        local interval = model.shareInterval or 0
        local gold = model.shareGold or 0
        local time = model.shareTime or 0

        local income = 0

        if interval < 1 or time < 1 then
            income = gold
        else
            income = math.floor(time / interval) * gold
        end

        slaveValue:setValue(income, false)
    end
    self.handler.shareGold = updateIncome
    self.handler.shareInterval = updateIncome
    self.handler.shareTime = function(time)
        timeLabel:setVisible(time > 0)
        timeLabel:setString(string.format(TR("共享时间：%s"), formatTime(time)))
        updateIncome()
    end


    local figureNode = self:newFigureNode(self.model.shareHero and self.model.shareHero.HeroModelId)
    if self.model.shareHero then
        figureNode:setHero(self.model.shareHero)
    end
    figureNode:align(display.CENTER, rightSize.width/2, 270)
    rightSprite:addChild(figureNode)

    local confirmBtn = ui.newButton({
        normalImage= "c_7.png",
        text= TR("确定"),
        clickAction= function()
            if not self.model.shareHero then
                ui.showFlashView(TR("请先选择要共享的战将"))
                return
            end
            self:requestShare(self.model.shareHero.Slot)
        end,
    })
    confirmBtn:setPosition(rightSize.width/2, 50)
    confirmBtn:setVisible(self.model.shareHero ~= nil)
    rightSprite:addChild(confirmBtn)

    self.handler.shareHero = function(hero)
        if not hero then return end

        local fap = hero.FAP or 0
        local list = GuildShareRelation.items
        local model, income = nil, 0

        for i, v in ipairs(list) do
            if fap >= v["FAPMin"] and fap < v["FAPMax"] then
                model = v
            end
        end

        if model then
            self.model.shareInterval = model["validIncomeInterval"]
            self.model.shareGold = model["validIncomeOnceGold"]
        else
            self.model.shareInterval = 0
            self.model.shareGold = 0
        end
        if self.handler.shareTime then
            self.handler.shareTime(0)
        end

        if not tolua.isnull(figureNode) then
            figureNode:setHero(hero)
        end
    end

    self.handler.shareSlot = function(to)
        if to and self.model.shareHero then
            local modelId = self.model.shareHero.HeroModelId
            if not tolua.isnull(slaveLabel) then
                slaveLabel:setString(TR("佣兵收入："))
            end
            if not tolua.isnull(confirmBtn) then
                confirmBtn:setVisible(false)
            end
            for i, v in ipairs(heroNodes) do
                if not tolua.isnull(v) and v.model then
                    if v.model.HeroModelId == modelId then
                        v.selectedSprite:setVisible(true)
                        if not tolua.isnull(selectedSprite) then
                            selectedSprite:setPosition(v:getPosition())
                        end
                    else
                        v.selectedSprite:setVisible(false)
                    end
                end
            end
            self:onTimer(0)
        else
            slaveLabel:setString(TR("每分钟收入："))
            confirmBtn:setVisible(true)
        end
    end
    self.handler.shareSlot(self.model.shareSlot)
end


function GuildSlaveScene:newSlaveItem(model, callback)
    local container, avatarNode, offset
    local backSize = Ctrl.getImageSize("dz_4.png")


    if not callback then
        -- guild
        container = ui.newImageView("gh_11.png")
        avatarNode = require("Common.CardNode").new()
        offset = 20

        -- 从属
        local ownLabel = ui.newLabel({
            text        = TR("所属:"),
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
            outlineSize = 1,
        })
        ownLabel:setPosition(150, 30+offset)
        container:addChild(ownLabel)

        local ownSprite = ui.newSprite("dz_4.png")
        ownSprite:align(display.LEFT_CENTER, 180, 30+offset)
        container:addChild(ownSprite)

        local ownValue = ui.newLabel({
            text       = model["PlayerName"],
            size       = 22,
            needShadow = true,
        })
        ownValue:align(display.CENTER, backSize.width/2, backSize.height/2)
        ownSprite:addChild(ownValue)
    else
        local isPlayer = Ctrl.isPlayerModel(model.HeroModelId)
        local function clickHandler()
            if not container.isPlayer then
                callback(container)
            end
        end
        -- owned
        --container = ui.newImageView("gh_7.png")
        container = ui.newButton({
            normalImage= "gh_7.png",
            clickAction= clickHandler,
        })
        container:setPressedActionEnabled(false)
        container.isPlayer = isPlayer

        if isPlayer then
            local dimColor = cc.c3b(155, 255, 255)
            container:getRendererNormal():setColor(dimColor)
            container:getRendererClicked():setColor(dimColor)
            model.Step = 0
        end

        avatarNode = require("Common.CardNode").new({
            isTouchEnabled= true,
            onClickCallback= clickHandler,
        })

        offset = 0

        -- 等级
        local levelLabel = ui.newLabel({
            text        = TR("等级:"),
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
            outlineSize = 1,
        })
        levelLabel:setPosition(150, 30+offset)
        container:addChild(levelLabel)

        local levelSprite = ui.newSprite("dz_4.png")
        levelSprite:setCascadeOpacityEnabled(true)
        levelSprite:align(display.LEFT_CENTER, 180, 30+offset)
        container:addChild(levelSprite)

        local levelValue = ui.newLabel({
            text       = model["Lv"],
            size       = 22,
            color      = cc.c3b(255, 255, 120),
            needShadow = true,
        })
        levelValue:align(display.LEFT_CENTER, 20, backSize.height/2)
        levelSprite:addChild(levelValue)

        local selectedSprite = ui.newSprite("gh_55.png")
        selectedSprite:setVisible(false)
        selectedSprite:align(display.LEFT_TOP, 0, 120)
        container:addChild(selectedSprite, 7)
        container.selectedSprite = selectedSprite
        container.model = model
    end


    avatarNode:setHero({HeroModelId= model["HeroModelId"]}, {CardShowAttr.eBorder})
    avatarNode:setPosition(60, 60+offset)
    container:addChild(avatarNode)


    local nameLabel = Ctrl.newNameLabel(model, {font = callback and _FONT_DEFAULT or _FONT_PANGWA})
    nameLabel:align(display.LEFT_CENTER, 125, 90+offset)
    container:addChild(nameLabel)

    -- 品级
    local battleLabel = ui.newLabel({
        text        = TR("战力:"),
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
        outlineSize = 1,
    })
    battleLabel:setPosition(150, 60+offset)
    container:addChild(battleLabel)

    local battleSprite = ui.newSprite("dz_4.png")
    battleSprite:setCascadeOpacityEnabled(true)
    battleSprite:align(display.LEFT_CENTER, 180, 60+offset)
    container:addChild(battleSprite)

    local battleValue = ui.newLabel({
        text       = model["FAP"],
        size       = 22,
        needShadow = true,
    })
    battleValue:align(display.LEFT_CENTER, 20, backSize.height/2)
    battleSprite:addChild(battleValue)

    container:setCascadeOpacityEnabled(true)

    return container
end


function GuildSlaveScene:newFigureNode(heroModelId)
    local nodeSize = cc.size(325, 350)
    local container = Ctrl.newNode()
    container:setContentSize(nodeSize)


    local nameSprite = ui.newSprite("gh_10.png")
    local nameSize = nameSprite:getContentSize()
    nameSprite:align(display.CENTER_BOTTOM, nodeSize.width/2, 0)
    container:addChild(nameSprite)

    local nameLabel = ui.newLabel({
        font       = isNeedDefault(heroModelId) and _FONT_DEFAULT or _FONT_PANGWA,
        size       = 26,
        needShadow = true,
    })
    nameLabel:align(display.CENTER_BOTTOM, nameSize.width/2, 0)
    nameSprite:addChild(nameLabel)
    container._name = nameLabel


    function container:setHero(model)
        if self._figure then
            self._figure:removeFromParent()
            self._figure = nil
        end
        if not model then return end

        local modelId = model["HeroModelId"]
        local nodeSize = self:getContentSize()

        local figureNode = figure.createFigure({
            heroModelID= modelId,
            scale= 0.7,
            clickAction= function(event, x, y, contains, cardNode)
                if event == "ended" then
                    Ctrl.showItemInfo({
                        type= ResourcetypeSub.eHero, id= modelId,
                    })
                end
            end,
        })

        if figureNode then
            figureNode:setPosition(nodeSize.width/2, 40)
            self:addChild(figureNode)
            self._figure = figureNode

            local item = {type= ResourcetypeSub.eHero, id= modelId}
            local itemName = Ctrl.getItemName(item)
            local itemQuality = Ctrl.getItemQuality(item)
            local qualityColor = GetColorByQuality(itemQuality,1,true)

            self._name:setString(itemName)
            self._name:setColor(qualityColor)
        end
    end

    return container
end


function GuildSlaveScene:onTimer(delta)
    local model = self.model
    local handler = self.handler

    if model.startTime > 0 and model.tabindex == 1 then
        local nowTime = NetworkResData:getCurrentTime()
        model.shareTime = nowTime - model.startTime
        handler.shareTime(model.shareTime)
    end
end


function GuildSlaveScene:requestSync()
    self:newRequest({
        module= "Guild",
        method= "GetGuildShare",
        callback= self.handleSync,
        context= self,
    })
end


function GuildSlaveScene:handleSync(ok, content)
    if not ok then return end

    local model = self.model
    local handler = self.handler

    local shareHero = nil
    local shareTime = content["ShareTime"]
    local shareId = content["ShareId"]
    local shareInfo = content["GuildShareInfo"] or {}

    for i, v in ipairs(shareInfo) do
        v["Name"] = Ctrl.getItemName({type= ResourcetypeSub.eHero, id= v.HeroModelId})
        if shareId and shareId ~= "" and v["ShareId"] == shareId then
            shareHero = v
            for idx, slotItem in ipairs(model.slotlist) do
                if slotItem["HeroModelId"] == shareHero["HeroModelId"] then
                    shareHero["Slot"] = slotItem.Slot or idx
                    break
                end
            end
        end
    end

    -- 战力排序
    table.sort(shareInfo, function(_a, _b)
        return (_a.FAP or 0) > (_b.FAP or 0)
    end)
    model.slavelist = shareInfo
    if handler.slavelist then
        handler.slavelist(model.slavelist)
    end

    if shareId and shareId ~= "" and shareHero then
        model.startTime = shareTime
        model.shareSlot = shareId
        model.shareHero = shareHero
        handler.shareSlot(model.shareSlot)
        handler.shareHero(model.shareHero)
    end
end


function GuildSlaveScene:requestShare(slot)
    self:newRequest({
        module= "Guild",
        method= "GuildShare",
        data= {slot},
        callback= self.handleShare,
        context= self,
    })
end


function GuildSlaveScene:handleShare(ok, content)
    if not ok then return end

    local model = self.model
    local handler = self.handler

    local nowTime = NetworkResData:getCurrentTime()
    model.startTime = nowTime

    if model.shareHero then
        model.shareSlot = model.shareHero.Slot
        handler.shareSlot(model.shareSlot)
        model.slavelist = model.slavelist or {}
        table.insert(model.slavelist, model.shareHero)
        -- 战力排序
        table.sort(model.slavelist, function(_a, _b)
            return (_a.FAP or 0) > (_b.FAP or 0)
        end)
        if handler.slavelist then
            handler.slavelist(model.slavelist)
        end
    end

    ui.showFlashView(TR("共享成功"))

    -- 更新数据
    local GuildInfo = {
        PlayerGuildInfo = {
            IfCanShare = 0,
        },
    }
    NetworkResData:updateGuildInfo(GuildInfo)
end


function GuildSlaveScene:newRequest(config)
    LoadingWait:begin(self)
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


return GuildSlaveScene
