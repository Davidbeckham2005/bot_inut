--[[
-- 文件名：Ctrl.lua
-- 描述：存放文件
-- 创建人：zhangwei
-- 创建时间：2014.09.02
--]]


local Ctrl = {}


-- 给cocos2dx节点添加公共方法
local CCNodeExtend = {
    align = function(self, anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end,

    onEnter = function(self)
    end,

    onEnterTransitionFinish = function(self)
    end,

    onExitTransitionStart = function(self)
    end,

    onExit = function(self)
    end,

    onCleanup = function(self)
    end,

    addSelf = function(self, parent, zorder, tagOrName)
        local scene = parent or cc.Director:getInstance():getRunningScene()
        if tagOrName then
            scene:addChild(self, zorder, tagOrName)
        elseif order then
            scene:addChild(self, zorder)
        else
            scene:addChild(self)
        end
    end,

    removeSelf = function(self, cleanup)
        if not tolua.isnull(self) then
            if cleanup ~= false then cleanup = true end
            self:removeFromParentAndCleanup(cleanup)
        end
    end,
}

function Ctrl.NodeExtend(target)
    local t = tolua.getpeer(target)
    if not t then
        t = {}
        tolua.setpeer(target, t)
    end
    setmetatable(t, {__index = CCNodeExtend})
    return target
end



-- 为 table 增加事件支持
local MQEventExtend = {
    on = function(self, name, callback, context)
        local events = self._events[name]
        if not events then
            events = {}
            self._events[name] = events
        end
        table.insert(events, {callback, context})
    end,

    off = function(self, name, callback, context)
        if name then
            local v, events = nil, self._events[name]
            if events then
                for i=#events, 1, -1 do
                    v = events[i]
                    if callback == v[1] and context == v[2] then
                        table.remove(events, i)
                    end
                end
            end
        else
            self.__events = {}
        end
    end,

    trigger = function(self, name, ...)
        local args = {...}
        local events = self._events[name]
        local allEvents = self._events["all"]

        if events and #events > 0 then
            self:_triggerEvents(events, args)
        end

        if allEvents and #allEvents > 0 then
            table.insert(args, 1, name)
            self:_triggerEvents(allEvents, args)
        end
    end,

    _triggerEvents = function(self, events, args)
        local n, a1, a2, a3 = #args, args[1], args[2], args[3]
        if n < 4 then
            for _, v in ipairs(events) do
                if v[2] then
                    v[1](v[2], a1, a2, a3)
                else
                    v[1](a1, a2, a3)
                end
            end
        else
            for _, v in ipairs(events) do
                if v[2] then
                    v[1](v[2], args)
                else
                    v[1](args)
                end
            end
        end
    end,
}

function Ctrl.EventExtend(target)
    target._events = {}
    return setmetatable(target, {__index = MQEventExtend})
end



--[[
-- @function 获取道具类型和ID
--]]
local function doGetItemInfo(params)
    local itemType = params.type or params.resourcetypeSub or params.resourceTypeSub or params.ResourceTypeSub
    local itemId = params.id or params.modelId or params.ModelId

    if not itemType or not itemId then
        if params.HeroModelId then
            itemType = ResourcetypeSub.eHero
            itemId = params.HeroModelId
        elseif params.StarSignModelId then
            itemType = ResourcetypeSub.eStarSign
            itemId = params.StarSignModelId
        elseif params.TreasureModelId then
            itemType = Resourcetype.eTreasure
            itemId = params.TreasureModelId
        elseif params.EquipModelId then
            itemType = Resourcetype.eEquipment
            itemId = params.EquipModelId
        end
    end

    return itemType, itemId
end


--[[
-- @function 判断某道具是否充足
-- @param params = {
-- type= , resourcetypeSub= "",
-- id= , modelId= ,
-- value= , / count= ,
-- notice= true,
-- }
-- @param notice= true/false,
--]]
function Ctrl.isItemEnough(params, notice)
    local itemType, itemId = doGetItemInfo(params)
    local itemValue = Ctrl.getItemCount(params)
    local needValue = params.value or params.count

    local notice = params.notice or notice
    notice = notice ~= false

    local enough = true
    if needValue > itemValue then
        if notice then
            if params.type == ResourcetypeSub.eGold then
                showGoldNotEnough()
            else
                local itemName = Ctrl.getItemName(params)
                ui.showFlashView(string.format(TR("%s不足"), itemName))
            end
        end
        enough = false
    end

    return enough
end


--[[
-- @function 判断是否是男女主角的三个模型
--]]
function Ctrl.isPlayerModel(modelId)
    local isPlayer = false
    local model = HeroModel.items[modelId]
    if model then isPlayer = model.specialType == 255 end
    return isPlayer
end


-- 是否是神将
function Ctrl.isHeroTale(modelId)
    local ret = false
    local talelist = {12011002, 12011003, 12011004, 12012003, 12012004, 12012005, 12013003, 12013004, 12013005}
    for _, v in ipairs(talelist) do
        if v == modelId then
            ret = true
            break
        end
    end
    return ret
end


--[[
-- @function 获取道具名称
-- @param params = {
-- type, id
-- }
--]]
function Ctrl.getItemName(params)
    local itemType, itemId = doGetItemInfo(params)

    if itemType == ResourcetypeSub.eHero and Ctrl.isPlayerModel(itemId) then
        return NetworkResData:getPlayerInfo().PlayerName
    else
        return GetResourceName(itemType, itemId)
    end
end


--[[
-- @function 获取道具资质
--]]
function Ctrl.getItemQuality(params)
    local itemType, itemId = doGetItemInfo(params)
    if itemType == ResourcetypeSub.eHero and Ctrl.isPlayerModel(itemId) then
        local formInfo = NetworkResData:getFormationInfo()
        local mainSlot = formInfo and formInfo.SlotInfos and formInfo.SlotInfos[1]
        if mainSlot and mainSlot.HeroModelId and mainSlot.HeroModelId ~= 0 then
            itemId = mainSlot.HeroModelId
        end
    end
    return GetResourceQuality(itemType, itemId)
end


--[[
-- @function 获取资质颜色
--]]
function Ctrl.getQualityColor(quality, isHex)
    return GetColorByQuality(quality, isHex and 2 or 1)
end

--- 获取物品类型和模型Id的数量
--[[
-- 参数，params 中各项为：
    resourcetypeSub: 资源类型
    modelId: 资源模型Id
-- 返回值：
    资源的数量
]]
function Ctrl.getItemCount(params)
    local itemType, itemId = doGetItemInfo(params)
    local itemCount = 0

    if ResourceSubIsGoods(itemType, true) then -- 道具（包括装备碎片和学员碎片）
        itemCount = NetworkResData:getGoodsCountByModelId(itemId)
    elseif ResourceSubIsTreasure(itemType) then -- 宝物
        itemCount = NetworkResData:getTreasureCountByModelId(itemId)
    elseif ResourceSubIsEquip(itemType) then -- 装备
        itemCount =  NetworkResData:getEquipCountByModelId(itemId)
    elseif itemType == ResourcetypeSub.eHero then -- 学员
        itemCount = NetworkResData:getHeroCountByModelId(itemId)
    elseif ResourceSubIsTresureDebris(itemType) then    -- "宝物碎片"
        itemCount = NetworkResData:getTreasureDebrisCountByModelId(itemId)
    elseif itemType == ResourcetypeSub.eStarSign then    -- 星宿
        -- Todo
    else
        itemCount = NetworkResData:getPlayerAttr(itemType)
    end

    return itemCount
end


--[[
-- @function 获取某道具的图片
-- @param params = {
-- type, id, size= "icon"/"small"/"big",
-- }
-- @param size = "icon"/"small"/"big"
--]]
function Ctrl.getItemImage(params, size)
    local itemType, itemId = doGetItemInfo(params)
    local imageSize = params.size or size or "small"
    local itemImage

    if imageSize == "icon" then
        if itemType > 1700 then
            --
        elseif itemType > 1600 then
            -- 道具
            --[[local iconlist = {
                [16050021] = "db_50021.png", -- 进阶石
                [16050006] = "db_50006.png", -- 洗灵石
            }--]]
            itemImage = string.format("db_%s.png", string.sub(tostring(itemId), 4))
        elseif itemType > 1500 then
            -- 碎片
        elseif itemType > 1400 then
            -- 宝物
        elseif itemType > 1300 then
            -- 装备
        elseif itemType > 1200 then
            -- 学员
        elseif itemType > 1100 then
            -- 玩家
            itemImage = GetPlayerAttrImage(itemType, false)
        end
    elseif imageSize == "small" then
        if itemType > 1700 then
            --
        elseif itemType > 1600 then
            -- 道具
            require("Config.GoodsModel")
            local item = GoodsModel.items[itemId]
            if item then
                itemImage = item.pic..".png"
            end
        elseif itemType > 1500 then
            -- 碎片
        elseif itemType > 1400 then
            -- 宝物
        elseif itemType > 1300 then
            -- 装备
        elseif itemType > 1200 then
            -- 学员
            require("Config.HeroModel")
            local item = HeroModel.items[itemId]
            if item then
                itemImage = item.smallPic..".png"
            end
        elseif itemType > 1100 then
            -- 玩家
            itemImage = GetPlayerAttrImage(itemType, true)
        end
    elseif imageSize == "big" then
    end

    return itemImage
end


--[[
-- @function 支持显示 装备，学员，道具的信息
-- @param params = {
-- type=,
-- id=,
-- entityId=,
-- }
--]]
function Ctrl.showItemInfo(params)
    local itemType, itemId = doGetItemInfo(params)
    local entityId = params.entityId

    local layer
    dump(itemType)

    if itemType == ResourcetypeSub.eHero or itemType == ResourcetypeSub.eHeroDebris then
        if itemType == ResourcetypeSub.eHeroDebris then
            require("Config.GoodsModel")
            local heroDebris = GoodsModel.items[itemId]
            itemId = heroDebris.outputModelID
        end
        -- 英雄属性显示界面
        layer = require("Hero.HeroInforLayer").new({
            modelId = itemId,
        })
    elseif itemType == ResourcetypeSub.eWeapon or
        itemType == ResourcetypeSub.eHelmet or
        itemType == ResourcetypeSub.eClothes or
        itemType == ResourcetypeSub.eNecklace or
        itemType == ResourcetypeSub.eEquipmentDebris or
        itemType == ResourcetypeSub.eBookDebris or
        itemType == ResourcetypeSub.eHorseDebris or
        itemType == ResourcetypeSub.eBook or
        itemType == ResourcetypeSub.eHorse or
        itemType == Resourcetype.eEquipment or
        itemType == Resourcetype.eTreasure then
        --itemType == Resourcetype.eDebris then
        -- 装备属性显示界面
        layer = require("Equipment.EquipmentInfoLayer").new({
            type= itemType,
            modelId = itemId,
            entityId= entityId,
        })
    elseif itemType == ResourcetypeSub.eBoxFixed or
            itemType == ResourcetypeSub.eBoxOdds or
            itemType == ResourcetypeSub.eBoxAttrCoin or
            itemType == ResourcetypeSub.eDiploma or
            itemType == ResourcetypeSub.eFunctionProps or
            itemType == Resourcetype.eProps or
            itemType == ResourcetypeSub.eBoxChoice or
            itemType == ResourcetypeSub.ePropsDebris then
            -- 道具信息
            ShowGoodsInfo(itemId)
    else
        print("item:", itemType, itemId, entityId)
    end

    if layer then
        cc.Director:getInstance():getRunningScene():addChild(layer)
    end
end


--[[
-- @function
-- @param params = {
-- parent=,
-- rule=,
-- title=,
-- }
--]]
function Ctrl.showRuleView(params)
    local frame = Ctrl.newFrame({
        name= "GuildMemberOPLayer",
        background= "c_43.png",
        title = params.title,
    })

    local parent = frame:getInnerContainer()
    parent:setScale(Adapter.MinScale)
    parent:runAction(cc.EaseElasticOut:create(cc.ScaleTo:create(0.5, 1.0)))

    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)


    local viewSize = cc.size(460, 361)
    local scrollview = ui.newScrollView({
        direction= "vertical", viewSize = viewSize,
    })
    scrollview:align(display.LEFT_BOTTOM, 10, 5)
    container:addChild(scrollview)


    local offsetY = 40
    local descLabel = ui.newLabel({
        text = params.rule,
        size = 30,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP ,
        dimensions = cc.size(viewSize.width-20, 0),
    })
    local descSize = descLabel:getContentSize()
    descLabel:align(display.LEFT_TOP, 10, math.max(descSize.height+offsetY, viewSize.height))
    scrollview:setInnerContainerSize(cc.size(descSize.width, descSize.height+offsetY))
    scrollview:addChild(descLabel)


    frame:addSelf(params.parent)

    return frame
end


--[[
-- @function 奖励的掉落弹框
-- @param content 网络返回的数据
--]]
function Ctrl.showRewardList(content, callback, closeCallback, data, activityID)
    local rewards = content.BaseGetGameResourceList
    if not rewards then return end

    local size = #rewards
    if size < 1 then return end

    local layer

    if #rewards == 1 and rewards[1]["Hero"] and callback then
        local type = 3
        if #rewards[1]["Hero"] > 1 then
            type = 30
        end
        layer = require("Store.RecruitResultLayer").new(rewards, type, callback, closeCallback, nil, data, activityID)
    else
        layer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("提示"),
            middleBtnTitle = TR("确定"),
        })
        layer:showGetGameResoureList(rewards)
    end

    display.getRunningScene():addChild(layer)

    return layer
end


--[[
-- @function 跳转到地图
-- @param params = {
-- chapterId= 0,
-- nodeId= 0,
-- callback= function() end,
-- jump="push"/"replace",
-- }
--]]
function Ctrl.jumpToBattle(params, chapterId, nodeId, callback)
    local function jumpCallback(chapterList, battleInfo)
        local chapter
        local jump, callback = params.jump, params.callback
        local chapterId, nodeId = params.chapterId, params.nodeId

        for _, v  in ipairs(chapterList) do
            if v.ChapterModelId == chapterId then
                chapter = v
                break
            end
        end

        if chapter then
            chapter.ModelData = BattleChapterModel.items[chapterId]
            local scene = require("Adventure.AdventureScene").new(BattleType.eNormal, chapter, battleInfo, nil, function()
                if jump == "push" then cc.Director:getInstance():popScene() end
                return callback and callback()
            end)
            scene:setNodeId(nodeId)
            if jump == "push" then
                cc.Director:getInstance():pushScene(scene)
            elseif jump == "replace" then
                game.replaceScene(scene, "CCtransitionCrossFade", 0.15)
            end
        else
            ui.showFlashView(TR("章节未开放"))
        end
    end

    local BattleDataCache = require("Adventure.BattleDataCache")
    local inited = BattleDataCache:init()
    if inited then
        local charpterList = BattleDataCache:readChapterList()
        if charpterList then
            jumpCallback(charpterList, BattleDataCache:readBattleInfo())
        end
    else
        Ctrl.newRequest({
            module = "Battle",
            method = "GetBattleInfo",
            data = {1, 1},
            callback = function(ok, content)
                if not ok then return end
                BattleDataCache:writeBattleInfo(content.BattleInfo)
                BattleDataCache:writeChapterList(content.ChapterList)
                jumpCallback(content.ChapterList, content.BattleInfo)
            end,
        })
    end
end


--[[
-- @function 显示玩家阵容
--]]
function Ctrl.showPlayerFormation(playerId, playerLv)
    LoadingWait:begin()
    HttpRequest("Slot", "SlotFormations", {playerId},
    function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            local layer = require("Formation.PlayerFormationLayer").new({
                isMyself = false,
                formationInfo = retVal.Value,
                battleSkills = retVal.SkillInfos,
                combatPet = retVal.Value.CombatPet,
                playerLv = playerLv,
            })
            cc.Director:getInstance():getRunningScene():addChild(layer)
        end
    end)
end


--[[
-- @function 分享内容
-- @param content = {
-- Platform= "Wechat"/"WechatMoments"/"QZone"/"Facebook"/"SinaWeibo"/"TencentWeibo",
-- Title= "",
-- Text= "",
-- ImagePath= "",
-- Url= "",
-- Description= "",
-- SiteUrl= "",
-- MusicUrl= "",
-- }
--
-- 分享成功
-- @callback = function()
--]]
function Ctrl.shareContent(content, callback)

    Ctrl.showMessageBox({
        title= content.Title,
        text= content.Text,
        node= content.Node,
        callback= function()
            local function shareCallback(data)
                local content = cjson.decode(data)
                local result = content["result"]
                local message = content["message"]

                LoadingWait:ends()

                if result == "success" then
                    ui.showFlashView(TR("分享成功"))
                    return callback and callback()
                elseif message then
                    local code = message
                    -- shareSDK
                    if code == -103 then
                        ui.showFlashView(TR("尚未授权"))
                    elseif code == -105 then
                        ui.showFlashView(TR("平台尚未集成"))
                    elseif code == 10016 then
                        ui.showFlashView(TR("分享内容为空"))
                    elseif code == 10024 then
                        ui.showFlashView(TR("分享太频繁"))
                    elseif code == 20019 then
                        ui.showFlashView(TR("分享内容重复"))
                    elseif code == -22003 then
                        ui.showFlashView(TR("尚未安装微信客户端"))
                    elseif code == -22006 then
                        ui.showFlashView(TR("尚未设置微信的URL Scheme"))
                    elseif code == -6004 then
                        ui.showFlashView(TR("尚未安装QQ客户端"))
                    end
                elseif result == "error" then
                    ui.showFlashView(TR("分享失败"))
                end
            end

            if not content.ImagePath then
                local tempPartnerID = IPlatform:getInstance():getConfigItem("PartnerID")
                if tempPartnerID == "1121" then -- 台湾黑桃
                    content.ImagePath = "http://pic.infinite.tw/1.0/images/game/inuyasha/fb_share_app.jpg"
                else
                    content.ImagePath = cc.FileUtils:getInstance():fullPathForFilename("150.jpg")
                end
            end

            LoadingWait:begin()
            IPlatform:getInstance():share(json.encode(content), shareCallback)
        end
    })
end


--[[
-- @function 屏幕截图
--]]
function Ctrl.screenshot(callback)
    local filename = "moqikaka_screenshoot.jpg"
    cc.utils:captureScreen(callback, filename)
    --[[
    local director = cc.Director:getInstance()
    local size = director:getVisibleSize()
    local scene = director:getRunningScene()

    local maxWidth, scale = 960, 1.0

    local savedScale = scene:getScale()
    local savedAnchor = scene:getAnchorPoint()

    if size.width > maxWidth then scale = maxWidth / size.width end

    -- Texture2D::PixelFormat::RGBA8888
    local render = cc.RenderTexture:create(size.width * scale, size.height * scale, 1)

    render["begin"](render)
    scene:setScale(scale)
    scene:setAnchorPoint(cc.p(0, 0))
    scene:visit()
    render["end"](render)

    -- Image::Format::JPG
    render:saveToFile(filename, 0)

    scene:setScale(savedScale)
    scene:setAnchorPoint(savedAnchor)

    return cc.FileUtils:fullPathForFilename(filename)
    --]]
end


--[[
-- @param params = {
-- minValue = 0,
-- maxValue = 999,
-- callback = function(value),
-- }
--]]
function Ctrl.showCountBox(params)
    if not params then params = NULL end

    local frame = Ctrl.newFrame({
        name= "MessageCountLayer",
        background= "c_43.png",
        title= params.title or TR("提示"),
    })

    local parent = frame:getInnerContainer()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)

    if params.node then
        params.node:align(display.CENTER, nodeSize.width/2, nodeSize.height-100)
        container:addChild(params.node)
    end

    local numSize = cc.size(100, 60)
    local minValue = params.minValue or 0
    local maxValue = params.maxValue or 999
    local goodsNumLabel
    goodsNumLabel = ui.newCountEditBox({
        image     = "c_158.png",
        size      = numSize,
        x         = 240,
        y         = 150,
        fontName  = _FONT_DEFAULT,
        fontSize  = 30,
        fontColor = ColorList.ccWhite,
        value     = minValue,
        minValue  = minValue,
        maxValue  = maxValue,
        onChange  = function(val)
            goodsNumLabel.value = val
        end,
    })
    goodsNumLabel.value = minValue
    container:addChild(goodsNumLabel)

    local ButtonTypeList = {
        {type = 1, text = "+1", pos = cc.p(336, 150)},
        {type = 2, text = "+10", pos = cc.p(425, 150)},
        {type = 3, text = "-1", pos = cc.p(137, 150)},
        {type = 4, text = "-10", pos = cc.p(50, 150)},
    }

    local function clickHandler(sender, event)
        local delta = 0
        if sender.type == 1 then
            delta = 1
        elseif sender.type == 2 then
            delta = 10
        elseif sender.type == 3 then
            delta = -1
        elseif sender.type == 4 then
            delta = -10
        end
        local minValue = params.minValue or 0
        local maxValue = params.maxValue or 999
        local value = goodsNumLabel.value + delta
        if value < minValue then
            value = minValue
        elseif value > maxValue then
            value = maxValue
        end
        goodsNumLabel:setString(value)
        goodsNumLabel.value = value
    end

    for i, v in ipairs(ButtonTypeList) do
        local buttonNum = ui.newButton({
            normalImage = "bb_4.png",
            text = v.text,
            fontSize = 22,
            fontName = _FONT_DEFAULT,
            --size = cc.size(78, 50),
            position = v.pos,
            textColor = ColorList.ccWhite,
            clickAction = clickHandler,
        })
        buttonNum.type = v.type
        container:addChild(buttonNum)
    end

    local confirmBtn = ui.newButton({
        normalImage= "c_7.png",
        text= TR("确定"),
        clickAction= function()
            return params.callback and params.callback(goodsNumLabel.value)
        end,
    })
    confirmBtn:setPosition(nodeSize.width/2, 60)
    container:addChild(confirmBtn)

    frame:addSelf()
    return frame
end


--[[
-- @function 显示提示信息
-- @param params = {
-- edit= "",
-- text= "",
-- title= "",
-- callback= function,
-- }
--]]
function Ctrl.showMessageBox(params)
    local frame = Ctrl.newFrame({
        name= "MessageBoxLayer",
        background= "c_43.png",
        title = params.title or TR("提示"),
    })

    local parent = frame:getInnerContainer()
    local container = Ctrl.newNode()
    local nodeSize = cc.size(470, 370)
    container:setContentSize(nodeSize)
    container:setPosition(50, 70)
    parent:addChild(container)

    local bgSize = Ctrl.getImageSize("c_43.png")

    local background = ui.newSprite("c_54.png")
    background:setPreferredSize(cc.size(420, 210))
    local backSize = background:getContentSize()
    background:setPosition(nodeSize.width/2, nodeSize.height/2+30)
    container:addChild(background)

    if params.node then
        background:setPosition(nodeSize.width/2, nodeSize.height/2)
        params.node:align(display.CENTER, nodeSize.width/2, nodeSize.height-40)
        container:addChild(params.node)
    end

    if params.edit then
        local editbox = ui.newEditBox({
            image = "null.png",
            multiLines = true,
            size = cc.size(420, 210),
            fontSize = 20,
            listener = function(event, sender) end,
        })
        editbox:setText(params.edit)
        editbox:setPosition(backSize.width/2, backSize.height/2)
        background:addChild(editbox)
        frame._editbox = editbox
    elseif params.text then
        local message = ui.newLabel({
            text= params.text,
            font= _FONT_PANGWA,
            size= 24,
            color= ColorList.ccBlack,
            dimensions= cc.size(backSize.width-20, backSize.height),
        })
        message:setPosition(backSize.width/2, backSize.height/2)
        background:addChild(message)
        frame._label = message
    end


    local confirmBtn = ui.newButton({
        normalImage= "c_7.png",
        text= TR("确定"),
        clickAction= function()
            if frame._editbox then
                local text = string.trim(frame._editbox:getText())
                if #text > 0 then
                    params.callback(text)
                    frame:removeSelf()
                end
            else
                params.callback()
                frame:removeSelf()
            end
        end,
    })
    confirmBtn:setPosition(nodeSize.width/2+100, 40)
    container:addChild(confirmBtn)


    local cancelBtn = ui.newButton({
        normalImage= "c_7.png",
        text= TR("取消"),
        clickAction= function()
            frame:removeSelf()
        end
    })
    cancelBtn:setPosition(nodeSize.width/2-100, 40)
    container:addChild(cancelBtn)


    frame:addSelf()
    return frame
end


--[[
-- @function 屏蔽全屏触摸
--]]
function Ctrl.blockTouch(flag)
    local scene = cc.Director:getInstance():getRunningScene()

    if flag and (not scene.__blockLayer) then
        local layer = cc.Layer:create()

        local function touchHandler()
            return true
        end

        local listener = cc.EventListenerTouchOneByOne:create()
        listener:setSwallowTouches(true)
        listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_BEGAN )
        listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_MOVED )
        listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_ENDED )

        layer:getEventDispatcher():addEventListenerWithSceneGraphPriority(listener, layer)

        scene:addChild(layer, 7, 10010)
        scene.__blockLayer = layer
    elseif scene.__blockLayer then
        scene.__blockLayer:removeFromParent()
        scene.__blockLayer = nil
    end
end


--[[
-- @function 图片变成灰色
--]]
function Ctrl.grayNode(node, flag)
    local cache = cc.GLProgramCache:getInstance()
    local name, shader = nil, nil

    if flag then
        name = "MQ_ShaderPositionTextureGray"
        shader = cache:getGLProgram(name)

        if not shader then
            shader = cc.GLProgram:createWithByteArrays(
            -- vertex shader
            [[
            attribute vec4 a_position;
            attribute vec2 a_texCoord;
            attribute vec4 a_color;

            varying vec4 v_fragmentColor;
            varying vec2 v_texCoord;

            void main()
            {
                gl_Position = CC_PMatrix * a_position;
                v_fragmentColor = a_color;
                v_texCoord = a_texCoord;
            }
            ]],
            -- fragment shader
            [[
            varying vec2 v_texCoord;
            varying vec4 v_fragmentColor;

            void main()
            {
                vec4 v_orColor = v_fragmentColor * texture2D(CC_Texture0, v_texCoord);
                float gray = dot(v_orColor.rgb, vec3(0.299, 0.587, 0.114));
                gl_FragColor = vec4(gray, gray, gray, v_orColor.a);
            }
            ]]
            )
            cache:addGLProgram(shader, name)
        end
    else
        name = "ShaderPositionTextureColor_noMVP"
        shader = cache:getGLProgram(name)
    end

    -- 不用调用
    --shader:bindAttribLocation(cc.ATTRIBUTE_NAME_POSITION, cc.VERTEX_ATTRIB_POSITION)
    --shader:bindAttribLocation(cc.ATTRIBUTE_NAME_COLOR, cc.VERTEX_ATTRIB_COLOR)
    --shader:bindAttribLocation(cc.ATTRIBUTE_NAME_TEX_COORD, cc.VERTEX_ATTRIB_TEX_COORDS)

    -- 不用调用
    --shader:link()
    --shader:updateUniforms()

    local errno = gl.getError()
    if errno ~= 0 then print("gl error:", errno) end

    local list = {}

    if tolua.type(node) == "ccui.Button" then
        -- cocos2dx 3.3 release，而起需要修改 UIButton.cpp
        local render

        render = node:getProtectedChildByTag(1)
        if render then table.insert(list, render:getSprite()) end

        render = node:getProtectedChildByTag(2)
        if render then table.insert(list, render:getSprite()) end

        render = node:getProtectedChildByTag(3)
        if render then table.insert(list, render:getSprite()) end

        -- cocos2dx 3.3 rc
        --if node:getRendererNormal() then table.insert(list, node:getRendererNormal():getSprite()) end
        --if node:getRendererClicked() then table.insert(list, node:getRendererClicked():getSprite()) end
        --if node:getRender(2) then table.insert(list, node:getRender(2):getSprite()) end
    else
        table.insert(list, node)
    end

    for i, v in ipairs(list) do
        -- 这里设置 shader
        v:setGLProgram(shader)
        -- 这里调用了才起效果
        v:getGLProgram()
    end
end


--[[
-- @param params = {
-- text= "",
-- font= _FONT_DEFAULT,
-- size= 22,
-- color= cc.c3b(),
-- dimensions= cc.size(0, 0),
-- digit= {font= _FONT_DEFAULT, color= cc.c3b(), size= 22},
-- }
--]]
function Ctrl.newDigit(params)
    if not params then params = NULL end

    local function splitLiteral(text, pattern)
        local index, size = 1, #text
        local first, last, find = 1, 1, nil

        local typelist = {}
        local textlist = {}

        while index < size do
            index = first
            first, last, find = string.find(text, "([%x%d%.+-/]+)", index)
            if first then
                if first > index then
                    table.insert(textlist, string.sub(text, index, first-1))
                    table.insert(typelist, false)
                end
                table.insert(textlist, find)
                table.insert(typelist, true)
                first = last + 1
            elseif index <= size then
                table.insert(textlist, string.sub(text, index, size))
                table.insert(typelist, false)
                index = size
            end
        end

        return textlist, typelist
    end

    if type(params.text) == "string" and not params.dimensions then
        local textlist, typelist = splitLiteral(params.text)
        local labellist = {}

        local digit = params.digit
        if not digit.size then digit.size = params.size end
        if not digit.color then digit.size = params.color end
        params.digit = nil

        for i, v in ipairs(textlist) do
            if typelist[i] then
                digit.text = v
                table.insert(labellist, ui.newLabel(digit))
            else
                params.text = v
                table.insert(labellist, ui.newLabel(params))
            end
        end
        return Ctrl.linearLayout({nodes= labellist, direction= "horizontal"})
    else
        return ui.newLabel(params)
    end
end



--[[
-- @function 富文本
--]]
function Ctrl.newLiteral(params)
    local function string2color(text)
        local r = tonumber(string.sub(text, 1, 2), 16)
        local g = tonumber(string.sub(text, 3, 4), 16)
        local b = tonumber(string.sub(text, 5, 6), 16)
        return cc.c3b(r, g, b)
    end

    local function splitLiteral(text, pattern)
        local index, size = 1, #text
        local first, last= 1, 1
        local textlist = {}

        while index < size do
            index = first
            first, last = string.find(text, pattern, index)
            if first then
                if first > index then
                    table.insert(textlist, string.sub(text, index, first-1))
                end
                table.insert(textlist, string.sub(text, first, last))
                first = last + 1
            elseif index <= size then
                table.insert(textlist, string.sub(text, index, size))
                index = size
            end
        end

        return textlist
    end

    local nodes = {}
    local colorPattern = "{%x+}"
    local textlist = splitLiteral(params.text, colorPattern)
    if #textlist < 2 then return ui.newLabel(params) end

    for i, v in ipairs(textlist) do
        if string.byte(v, 1) == 123 then
            -- {000000 fontname.ttf 22}
            -- lua pattern have capture but not alternation
            local strColor, strFont, strSize = string.match(v, "{(%x+)}")
            params.color = string2color(strColor)
            --if strFont and #strFont > 0 then params.font = strFont end
            --if strSize and #strSize > 0 then params.size = tonumber(strSize) end
        else
            params.text = v
            table.insert(nodes, ui.newLabel(params))
        end
    end

    return Ctrl.linearLayout({nodes= nodes, direction= "horizontal"})
end



--[[
-- @function 节点拖拽
--]]
function Ctrl.drag(node)
    local container = ccui.Layout:create()
    container:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
    container:setBackGroundColor(Ctrl.randomColor())

    -- node info
    local ignore = node:isIgnoreAnchorPointForPosition()
    local anchor = node:getAnchorPoint()
    local size = node:getContentSize()
    local x, y = node:getPosition()
    local zoder = node:getZOrder()
    local parent = node:getParent()

    -- place container
    node:retain()
    node:removeFromParent()
    if node.setTouchEnabled then node:setTouchEnabled(false) end
    if ignore then
        node:setPosition(0, 0)
        container:setAnchorPoint(cc.p(0, 0))
    else
        node:setPosition(size.width * anchor.x, size.height * anchor.y)
        container:setAnchorPoint(anchor)
    end
    container:addChild(node)
    node:release()
    container.node = node

    container:setZOrder(zoder)
    container:setContentSize(size)
    container:setPosition(x, y)
    parent:addChild(container)
    container.x = x
    container.y = y

    -- coords label
    local sprite = ccui.ImageView:create("dz_4.png")
    local spriteSize = sprite:getContentSize()
    sprite:setAnchorPoint(anchor)
    sprite:setPosition(size.width * anchor.x, size.height * anchor.y)
    container:addChild(sprite)

    local label = ccui.Text:create(string.format("(%d, %d)", x, y), "Arial", 20)
    label:setPosition(spriteSize.width/2, spriteSize.height/2)
    sprite:addChild(label)
    container.label = label

    -- keyboard
    --[[
    local listener = cc.EventListenerKeyboard:create()
    listener.onKeyPressed = function(code, event)
        print("pressed:", code, event)
    end
    listener.onKeyReleased = function(code, event)
        print("released:", code, event)
    end
    container:getEventDispatcher():addEventListenerWithSceneGraphPriority(listener, container)
    --]]

    -- touch handler
    local function touchhandler(sender, event)
        local began = sender:getTouchBeganPosition()
        if event == ccui.TouchEventType.began then
        elseif event == ccui.TouchEventType.moved then
            local moved = sender:getTouchMovePosition()
            local x = sender.x + (moved.x - began.x)
            local y = sender.y + (moved.y - began.y)
            sender:setPosition(x, y)
            sender.label:setString(string.format("(%d, %d)", x, y))
        elseif event == ccui.TouchEventType.ended then
            local ended = sender:getTouchEndPosition()
            local x = sender.x + (ended.x - began.x)
            local y = sender.y + (ended.y - began.y)
            sender:setPosition(x, y)
            sender.label:setString(string.format("(%d, %d)", x, y))
            sender.x = x
            sender.y = y
        elseif event == ccui.TouchEventType.canceled then
        end
    end
    container:setTouchEnabled(true)
    container:addTouchEventListener(touchhandler)
end


--[[
function Ctrl.plist()
    local texture = cc.Director:getInstance():getTextureCache():addImage("vips.png")
    cc.SpriteFrameCache:sharedSpriteFrameCache():addSpriteFramesWithFile("vips.plist", texture)

    local batchNode = cc.SpriteBatchNode:createWithTexture(texture)

    local filelist = {
        "jchd_20.png",
        "jchd_26.png",
        "jchd_27.png",
        "jchd_28.png",
        "jchd_29.png",
        "jchd_30.png",
        "jchd_21.png",
        "jchd_22.png",
        "jchd_23.png",
        "jchd_24.png",
        "jchd_25.png",
    }

    local x, y = 45, 400
    for i, v in ipairs(filelist) do
        local vipSprite = cc.Sprite:createWithSpriteFrameName(v)
        vipSprite:setPosition(x, y)
        batchNode:addChild(vipSprite)
        x = x + 85
    end

    return batchNode
end
--]]



local function doNewLayer(params)
    local layer

    --[[if params.background == "c_43.png" then
        params.closePosition= cc.p(530, 500)
    elseif params.background == "c_36.png" then
        params.closePosition= cc.p(1050, 580)
    end--]]

    local config = {
        color4B= params.color4B or cc.c4b(0, 0, 0, params.modalMask == false and 0 or 180),
        useBgAsParent = true,
        needDealMargin = false,
        title = params.title,
        titlePos = params.titlePosition,
        closeBtnPos = params.closePosition,
        closeBtnImage= params.closeImage,
        bgSprite = params.background,
        showPlayerAttrs = params.showPlayerAttrs,
        isEnterAction = params.enterAction,
        returnAction = function()
            layer:onClose()
        end,
    }
    if params.closeable == false then config.closeBtnImage = false end

    layer = require("Common.CommonBgLayer").new(config)
    layer.__container = layer:getBackgroundSprite()

    if params.blockTouch ~= false then
        local function blockHandler(touch, event) return true end
        local dispatcher = layer:getEventDispatcher()
        local listener = cc.EventListenerTouchOneByOne:create()
        listener:setSwallowTouches(true)
        listener:registerScriptHandler(blockHandler, cc.Handler.EVENT_TOUCH_BEGAN)
        listener:registerScriptHandler(blockHandler, cc.Handler.EVENT_TOUCH_MOVED)
        listener:registerScriptHandler(blockHandler, cc.Handler.EVENT_TOUCH_ENDED)
        dispatcher:addEventListenerWithSceneGraphPriority(listener, layer)
    end

    return Ctrl.NodeExtend(layer)
end


local function doNewScene(params)
    local scene = Ctrl.NodeExtend(ui.newScene(params.name))

    local config = {
        useBgAsParent = true,
        title = params.title,
        titlePos = params.titlePosition,
        closeBtnImage= params.closeImage,
        closeBtnPos = params.closePosition,
        bgSprite = params.background,
        showPlayerAttrs = params.showPlayerAttrs,
        isEnterAction = params.enterAction,
        returnAction = function()
            scene:onClose()
        end,
    }
    if params.closeable == false then config.closeBtnImage = false end

    local commonLayer = require("Common.CommonBgLayer").new(config)
    scene.mCloseButton = commonLayer.mCloseButton
    scene:addChild(commonLayer)
    scene.__bgLayer = commonLayer
    scene.__container = commonLayer:getBackgroundSprite()

    function scene:addSelf(parent, order, tag)
        game.replaceScene(self, "CCtransitionCrossFade", 0.3)
    end

    function scene:removeSelf()
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
    end

    scene.refreshPlayerAttrs = function()
        commonLayer:refreshPlayerAttrs()
    end

    return scene
end


--[[
-- @function 创建公共 layer 或者 scene
-- @param params = {
-- type= "layer"/"scene",
-- name= "",
-- title= "",
-- titlePosition = ""
-- background= "",
-- closeImage= "",
-- closePosition= "",
-- attrs= {{}, {}, {}},
-- closeable = true/false,
-- modalMask = true/false,
-- enterAction = true/false,
-- }
--]]
function Ctrl.newFrame(params)
    if not params then params = NULL end

    if not params.type and params.name then
        local name = string.lower(params.name)

        if Ctrl.endsWith(name, "layer") then
            params.type = "layer"
        elseif Ctrl.endsWith(name, "scene") then
            params.type = "scene"
        end
    end

    if params.attrs then
        params.showPlayerAttrs = params.attrs
    end

    local frame
    if params.type == "layer" then
        frame = doNewLayer(params)
    elseif params.type == "scene" then
        frame = doNewScene(params)
    end

    frame.__size = frame.__container:getContentSize()
    frame.__attrs = nil
    frame.__tid = nil

    -- 内部容器
    function frame:getInnerContainer()
        return self.__container
    end

    -- 标题
    function frame:setTitle(title)
        local x, y = 30, self.__size.height-10
        local extension = string.match(title, "%.([^%.]+)$")
        if extension then
            if self.mTitleSprite then
                self.mTitleSprite:setTexture(title)
            else
                local titleSprite = ui.newSprite(title)
                titleSprite:align(display.LEFT_TOP, x, y)
                self.__container:addChild(titleSprite, 1)
                self.mTitleSprite = titleSprite
            end
        else
            if self.mTitleLabel then
                self.mTitleLabel:setString(title)
            else
                local titleLabel = ui.newLabel({
                    text = title,
                    font = _FONT_TITLE,
                    size = 30,
                    color = ColorList.ccGold,
                    needOutLine = true,
                })
                titleLabel:align(display.LEFT_TOP, x, y)
                self.__container:addChild(titleLabel, 1)
                self.mTitleLabel = titleLabel
            end
        end
    end

    -- 加载玩家属性
    function frame:loadPlayerAttrs(config)
        print("loadPlayerAttrs")
        frame:refreshPlayerAttrs()
    end

    function frame:setTimeEvent(flag)
        local scheduler = cc.Director:getInstance():getScheduler()
        if flag and not self.__tid then
            self.__tid = scheduler:scheduleScriptFunc(function(delta)
                if not self.onTimer then
                    dump("unknow error")
                    return
                end
                self:onTimer(delta)
            end, 1, false)
        elseif self.__tid then
            scheduler:unscheduleScriptEntry(self.__tid)
            self.__tid = nil
        end
    end

    function frame:onTimer(delta)
    end

    function frame:onClose()
        self:removeSelf()
    end

    if params.attrs then frame:loadPlayerAttrs(params.attrs) end

    return frame
end

-- 延迟一帧调用某函数
local next_tick_tid = nil
local next_tick_list = nil
function Ctrl.nextTick(callback)
    if not next_tick_list then
        next_tick_list = {callback }
    else
        table.insert(next_tick_list, callback)
    end
    if not next_tick_tid then
        local scheduler = cc.Director:getInstance():getScheduler()
        next_tick_tid = scheduler:scheduleScriptFunc(function(delta)
            if #next_tick_list > 0 then
                local tempCallback = next_tick_list[1]
                table.remove(next_tick_list, 1)  -- 一定要先把该条目从表里删除，然后再执行该回调，否则如果该回调里异常后就永远都不能执行下一个回调了
                tempCallback()
            end

            if #next_tick_list == 0 then
                local tempSchedule = next_tick_tid
                next_tick_tid = nil  -- 先设置为nil的好处在于避免unscheduleScriptEntry过程中该函数又被调用了，如果出现这种情况就会报错。
                scheduler:unscheduleScriptEntry(tempSchedule)
            end
        end, 0, false)
    end
end


--[[
-- @function 设置节点是否响应事件
-- @param node 节点
-- @param enabled 布尔值
-- @param handler 可选参数
--]]
function Ctrl.setNodeEventEnabled(node, enabled, handler)
    if enabled then
        if not handler then
            handler = function(event)
                local keylist = {
                    enter = "onEnter",
                    exit = "onExit",
                    enterTransitionFinish = "onEnterTransitionFinish",
                    exitTransitionStart = "onExitTransitionStart",
                    cleanup = "onCleanup",
                }
                local method = node[keylist[event]]
                if method then method(node) end
            end
        end
        ScriptHandlerMgr:getInstance():registerScriptHandler(node, handler, 0)
    else
        ScriptHandlerMgr:getInstance():unregisterScriptHandler(node, 0)
    end
    return node
end


--[[
-- @function 画线
--
-- @param params = {
-- from= {x=, y=},
-- to= {x=, y=},
-- color= cc.c4b(),
-- width= 5,
-- }
--
-- @return line
--
--]]
function Ctrl.newLine(params)
    local red = cc.c4b(250, 10, 30, 255)
    --local yellow = ccc4(240, 220, 20, 255)
    local from, to = params.from, params.to
    local color = params.color or red
    local width = params.width or 5

    local point = cc.p(0, 0)
    local size = cc.size(0, 0)
    local line = cc.LayerColor:create(color)

    if from.x == to.x then
        local z = math.abs(from.y - to.y)
        size.width, size.height = width, z
    elseif from.y == to.y then
        local z = math.abs(from.x - to.x)
        size.width, size.height = z, width
    else
        local x, y, z, angle = 0, 0, 0, 0
        x = from.x-to.x
        y = from.y-to.y
        z = math.sqrt(x*x+y*y)
        size.width, size.height = z, width

        angle = math.asin(y / z) / math.pi * 180
        line:setRotation(angle)
    end

    point.x, point.y = (from.x + to.x)/2, (from.y + to.y)/2
    line:ignoreAnchorPointForPosition(false)
    line:setAnchorPoint(display.ANCHOR_POINTS[display.CENTER])
    line:setPosition(point)
    line:setContentSize(size)

    return line
end


--[[
-- @function 获取图片大小
-- @param image path
-- @return cc.size()
--]]
function Ctrl.getImageSize(image)
    return ui.getImageSize(image)
end


--[[
-- @function 创建游戏金币，钻石等计数节点
--
-- @param params = {
-- type=, id=,
-- value=,
-- size=,
-- color=,
-- font=,
-- outlineColor=,
-- player= true/false,
-- carry = 99999
-- }
--
-- return node
--]]
function Ctrl.newCountNode(params, player)
    -- 货币格式化
    local carry = params.carry or 99999
    local function formatNumber(num)
        return NumberToBigUnit(num)
    end

    local item = {
        type    = params.type or params.resourcetypeSub,
        id      = params.id or params.modelId,
        value   = params.value or params.count,
        player  = params.player or player,
        sprite  = false,
        label   = false,
    }

    if item.player then item.value = Ctrl.getItemCount(item) end

    -- 图标
    item.sprite = ui.newSprite(Ctrl.getItemImage(item, "icon"))

    -- 钻石特效
    if item.type == ResourcetypeSub.eDiamond then
        ui.newEffect({
            parent      = item.sprite,
            effectName  = "effect_ui_zuanshisanguang",
            loop        = true,
            position    = cc.p(20, 20),
            endRelease  = false,
        })
    end

    local config = {
        text         = NumberToBigUnit(item.value),
        font         = params.font,
        size         = params.size or 24,
        color        = params.color,
        needOutLine  = params.needOutLine,
        outlineColor = params.outlineColor,
    }
    if params.outline then config.needOutLine = true end
    if params.shadow then config.needShadow = true end

    -- 数值
    item.label = ui.newLabel(config)

    local container = Ctrl.linearLayout({
        nodes= {item.sprite, item.label}, direction= "horizontal", align= display.LEFT_CENTER,
    })

    -- load player value
    function container:loadValue(fx)
        local value = Ctrl.getItemCount(item)
        self:setValue(value, fx)
    end

    -- set value
    function container:setValue(value, fx)
        if item.player then value = Ctrl.getItemCount(item) end

        if value ~= item.value then
            if fx ~= false then
                local time, duration = 0.0, 1.0
                local from, to = item.value, value
                item.label:scheduleUpdateWithPriorityLua(function(delta)
                    time = time + delta
                    if time > duration then
                        item.label:setString(NumberToBigUnit(to))
                        item.label:unscheduleUpdate()
                        item.value = to
                    else
                        local tween = from + (to - from) * (time / duration)
                        tween = math.floor(tween)
                        item.label:setString(NumberToBigUnit(tween))
                    end
                end, 0)
            else
                item.label:setString(NumberToBigUnit(value))
                item.value = value
            end
        end
    end

    -- get value
    function container:getValue()
        return item.value
    end

    -- change color
    function container:setColor(color)
        item.label:setColor(color)
    end

    return container
end


--[[
-- @function 统一创建道具的名称
-- @param model
-- @return Label
--]]
function Ctrl.newNameLabel(model, params)
    local format
    local plusKey, plusValue
    local itemType, itemId
    local itemName = model.name
    local itemQuality = model.quality

    if model.HeroModelId then
        itemType = ResourcetypeSub.eHero
        itemId = model.HeroModelId
        itemName = model.name
        plusKey = "Step"
        format = "+%d"
    elseif model.TreasureModelId then
        itemType = Resourcetype.eTreasure
        itemId = model.TreasureModelId
        itemName = model.name
        plusKey = "Step"
        format = "+%d"
    elseif model.EquipModelId then
        itemType = Resourcetype.eEquipment
        itemId = model.EquipModelId
        itemName = model.name
        plusKey = "Step"
        format = "+%d"
    end

    if plusKey then plusValue = model[plusKey] end
    if not itemName then itemName = Ctrl.getItemName({type= itemType, id= itemId}) end
    if not itemQuality then itemQuality = Ctrl.getItemQuality({type= itemType, id= itemId}) end

    local qualityColor = GetColorByQuality(itemQuality, 1,model.HeroModelId and true or false)
    local fontName = _FONT_PANGWA
    if params and params.font then
        fontName = params.font
    else
        if itemType == ResourcetypeSub.eHero and isNeedDefault(itemId) then
            fontName = _FONT_DEFAULT
        end
    end

    local nameLabel = ui.newLabel({
        text        = itemName,
        font        = _FONT_PANGWA,
        size        = 24,
        color       = qualityColor,
        needOutLine = true,
    })

    if plusValue then
        local plusLabel = ui.newLabel({
            text        = string.format(format, plusValue),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
            color       = qualityColor,
        })
        plusLabel:setVisible(plusValue > 0)

        local container = Ctrl.linearLayout({
            nodes= {nameLabel, plusLabel}, margin= 5, direction= "horizontal", align= display.LEFT_CENTER,
        })

        container.name = nameLabel
        container.plus = plusLabel
        container.key = plusKey
        container.value = plusValue
        container.format = format

        function container:setValue(value, preview)
            local label = self.plus
            if preview then
                local duration = 0.6
                local from, to = self.value, value
                if from == to then return end
                local blinkAction = cc.RepeatForever:create(cc.Sequence:create({
                    cc.FadeTo:create(duration, 80),
                    cc.CallFunc:create(function()
                        label:setString(string.format(self.format, to))
                    end),
                    cc.FadeTo:create(duration, 255), cc.FadeTo:create(duration, 80),
                    cc.CallFunc:create(function()
                        label:setString(string.format(self.format, from))
                    end),
                    cc.FadeTo:create(duration, 255),
                }))

                label:setVisible(true)
                label:stopAllActions()
                label:runAction(blinkAction)
            else
                label:stopAllActions()
                label:setString(string.format(self.format, value))
                label:setVisible(value > 0)
                self.value = value
            end
        end

        container:setCascadeOpacityEnabled(true)
        return container
    else
        return nameLabel
    end
end


--[[
-- @function 创建资质对应的星星
-- @param quality
-- @return node
--]]
function Ctrl.newStarNode(quality)
    require("Config.QualityModel")
    local level = QualityModel.items[quality].starLV
    local container = Ctrl.newNode()

    -- local scale = level > 4 and 0.7 or 0.8
    -- container:setScale(scale)

    local margin = 2
    local starSize = Ctrl.getImageSize("c_30.png")
    local nodeSize = cc.size( (starSize.width+margin) * level, starSize.height)
    container:setContentSize(nodeSize)

    local starNode
    local x, y = starSize.width/2, starSize.height/2
    for i = 1, level do
        starNode = ui.newSprite("c_30.png")
        starNode:setPosition(x, y)
        container:addChild(starNode)
        x = x + starSize.width
    end

    container:setScale(0.6)
    container:setAnchorPoint(display.ANCHOR_POINTS[display.CENTER])
    return container
end


--[[
-- @function 创建复选按钮
-- @param params = {
-- selected = true/false,
-- normalImage, selectedImage,
-- tapHandler= function(sender, event) -> boolean,
-- }
--]]
function Ctrl.newToggleButton(params)
    if not params then params = NULL end

    local bundle = {
        selected= params.selected,
        normalImage= params.normalImage or "c_48.png",
        selectedImage= params.selectedImage or "c_47.png",
        tapHandler= params.tapHandler,
    }

    bundle.button = ui.newButton({
        normalImage= bundle.normalImage,
        selectedImage= bundle.selectedImage,
        clickAction= function(sender, event)
            if bundle.selected then
                bundle.button:setSelectedState(false)
                event = "canceled"
            else
                bundle.button:setSelectedState(true)
                event = "selected"
            end

            if bundle.tapHandler then
                bundle.tapHandler(sender, event)
            end
        end,
    })

    function bundle.button:setSelectedState(flag)
        bundle.selected = flag
        if bundle.selected then
            self:loadTextureNormal(bundle.selectedImage)
            self:loadTexturePressed(bundle.selectedImage)
        else
            self:loadTextureNormal(bundle.normalImage)
            self:loadTexturePressed(bundle.selectedImage)
        end
    end

    function bundle.button:getSelectedState()
        return bundle.selected
    end

    return bundle.button
end


--[[
-- @function 小红点，小于0隐藏，等于0显示，大于0加上数字
--]]
function Ctrl.newBubble()
    local bubbleValue = -1
    local container = ui.newSprite("c_31.png")
    local nodeSize = container:getContentSize()

    local label = ui.newLabel({
        text= bubbleValue,
        size= 20,
    })
    label:setPosition(nodeSize.width/2, nodeSize.height/2)
    container:addChild(label)

    container:setVisible(bubbleValue >= 0)
    container._value = bubbleValue

    function container:setValue(value)
        value = value or self._value
        label:setString(value)
        label:setVisible(value > 0)
        self:setVisible(value >= 0)
        self._value = value
    end

    function container:getValue()
        return self._value
    end

    function container:loadValue(module)
        local value = NetworkResData:getRedDotInfoById(module)
        if value == 0 then
            value = -1
        elseif value > 0 then
            value = 0
        else
            value = math.abs(value)
        end
        self:setValue(value)
    end

    return container
end


-- random color
function Ctrl.randomColor(alpha)
    local r, g, b, a = math.random(0, 255), math.random(0, 255), math.random(0, 255), 180

    if type(alpha) == "number" then a = alpha end

    if alpha then
        return cc.c4b(r, g, b, a)
    else
        return cc.c3b(r, g, b)
    end
end


--[[
-- debug node
--]]
function Ctrl.newNode(debug)
    local node

    if debug then
        node = cc.LayerColor:create(Ctrl.randomColor(true))
        node:ignoreAnchorPointForPosition(false)
    else
        node = cc.Node:create()
    end

    node:setAnchorPoint(display.ANCHOR_POINTS[display.LEFT_BOTTOM])

    function node:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return node
end


function Ctrl.newWidget(params)
    local widget = ccui.Widget:create()

    function widget:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return widget
end


--[[
-- @function 请求网络
--]]
function Ctrl.newRequest(config)
    local scene = cc.Director:getInstance():getRunningScene()
    LoadingWait:begin(scene)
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


-- [[
-- @function 等待多个事件触发 或者 等待时间
--
-- @param key = "event" or "time"
-- @param value = eventCount or timeDelay
-- @param callback = 响应函数
--
-- ]]
function Ctrl.wait(key, value, callback)
    if key == "event" then
        local i = 0
        if type(value) == "function" then
            callback = value
            value = 1
        end
        return function()
            i = i + 1
            if i == value then return callback and callback() end
        end
    elseif key == "time" then
        local node = cc.Director:getInstance():getRunningScene()
        node:runAction(cc.Sequence:create({
            cc.DelayTime:create(value),
            cc.CallFunc:create(callback),
        }))
    else
        return callback and callback()
    end
end


--[[
-- @function：水平或垂直排布节点
--
-- @param bundle ={
-- nodes = {}, 节点集合
-- margin= 0, 间隔宽度
-- direction= "horizontal"/"vertical", 排布方向
-- align= display.CENTER， 节点锚点
-- parent= node,  父节点
-- layout= false/true,  只布局
-- }
--
-- @return node 布局好后的父节点
--
--]]
function Ctrl.linearLayout(bundle)
    local layout = bundle.layout
    local parent, nodes = bundle.parent, bundle.nodes
    local align, margin, direction = bundle.align, bundle.margin, bundle.direction

    local container
    if parent then
        container = parent
    else
        container = Ctrl.newNode(bundle.debug)
        container:setAnchorPoint(display.ANCHOR_POINTS[display.CENTER])
    end
    if type(nodes) ~= "table" or #nodes < 1 then return container end

    if not direction then direction = "horizontal" end
    if not align then align = display.CENTER end
    if not margin then margin = 0 end

    local offset, maxsz = -margin, cc.size(0, 0)
    local anchor = display.ANCHOR_POINTS[align]

    local sizes, len = {}, #nodes
    local node, size, scaleX, scaleY

    for i=1, len do
        node = nodes[i]
        size = node:getContentSize()
        scaleX, scaleY = node:getScaleX(), node:getScaleY()
        size.width = size.width * scaleX
        size.height= size.height* scaleY
        if size.width > maxsz.width then maxsz.width = size.width end
        if size.height > maxsz.height then maxsz.height = size.height end
        table.insert(sizes, size)
    end

    for i=1, len do
        if direction == "horizontal" then
            node, size = nodes[i], sizes[i]
            offset = offset + size.width + margin
            node:setPosition(offset - size.width * (1 - anchor.x), maxsz.height * anchor.y)
        elseif direction == "vertical" then
            node, size = nodes[len-i+1], sizes[len-i+1]
            offset = offset + size.height + margin
            node:setPosition(maxsz.width * anchor.x, offset - size.height * (1 - anchor.y))
        end
        node:setAnchorPoint(anchor)
        if not layout then container:addChild(node) end
    end

    if direction == "horizontal" then
        maxsz.width = offset
    elseif direction == "vertical" then
        maxsz.height = offset
    end

    container:setContentSize(maxsz)
    return container
end


--[[
-- @function 均分数组
-- @param array = table
-- @param size = chunk size
-- @param filter = function(i, v)
-- @return {{}, {}, {}, ...}
--]]
function Ctrl.slice(array, size, filter)
    local list, chunk = {}, {}

    for i, v in ipairs(array) do
        if not filter or filter(i, v) then
            table.insert(chunk, v)
        end
        if #chunk == size then
            table.insert(list, chunk)
            chunk = {}
        end
    end

    if #chunk > 0 then
        table.insert(list, chunk)
    end

    return list
end


--[[
-- @function 反序
--]]
function Ctrl.reverse(array)
    local reversed = {}
    local count = #array

    for i, v in ipairs(array) do
        reversed[count + 1 - i] = v
    end

    return reversed
end


--[[
-- @function 字符串前缀
--]]
function Ctrl.startsWith(text, starts)
    return string.sub(text, 1, string.len(starts)) == starts
end

--[[
-- @function 字符串后缀
--]]
function Ctrl.endsWith(text, ends)
    return ends == '' or string.sub(text, -string.len(ends)) == ends
end


--[[
-- @function 数组分配大小
--]]
local function doResize(array, size, value)
    local old, limit = #array, 0

    local call
    if old > size then
        limit = old - size
        call = table.remove
        value = nil
    else
        limit = size - old
        call = table.insert
        if not value then value = false end
    end

    for i=1, limit do
        call(array, value)
    end

    return array
end


--[[
-- 新建数组
--]]
function Ctrl.array(size, value)
    local array = {}
    if not value then value = false end

    if size and size > 0 then
        for i=1, size do
            table.insert(array, value)
        end
    end

    return array
end


--[[
-- @function: 表格布局
--
-- row=行, col=列
--
-- @param params = {
-- parent= node,
-- nodes= {},
-- row= 0, col= 0, 行列数量
-- padding= {left= 0, top= 0, right= 0, bottom= 0}, 表格中的空位大小
-- spacing= 0, 表格间的间隙
-- align= display.CENTER,
-- layout= false/true
-- }
--
-- @return node
--
--]]
function Ctrl.tableLayout(params)
    local row, col = params.row or 0, params.col or 0
    local nodes, sizes = copyTable(params.nodes), {}
    local align = params.align or display.CENTER
    local padding = params.padding or {left= 0, top= 0, right= 0, bottom= 0}
    local spacing = params.spacing or 0


    -- 确定行数或者列数
    local length = #nodes
    if row < 1 and col > 0 then
        row = math.ceil(length / col)
    elseif col < 1 and row > 0 then
        col = math.ceil(length / row)
    end
    length = row * col
    doResize(nodes, length)

    -- 确定每行每列的最大宽度和高度
    local CCSIZE = cc.size
    local node, size = nil, nil
    local rr, heights = 0, Ctrl.array(row, 0)
    local cc, widths = 0, Ctrl.array(col, 0)

    for i, v in ipairs(nodes) do
        rr = math.ceil(i / col)
        cc = (i - 1) % col + 1
        if v then
            size = v:getContentSize()
            heights[rr] = math.max(heights[rr], size.height)
            widths[cc] = math.max(widths[cc], size.width )
        else
            size = false
        end
        table.insert(sizes, size)
    end

    -- 单个节点大小
    local itemWidth = (#nodes > 0) and math.max(unpack(widths)) or 0
    local itemHeight = (#nodes > 0) and math.max(unpack(heights)) or 0

    -- 单个空格大小
    local cellWidth = itemWidth + padding.left + padding.right
    local cellHeight= itemHeight+ padding.top + padding.bottom
    local minSize = {width= 0, height= 0}
    -- 确定容器的最小大小
    minSize.width = (cellWidth + spacing) * col + spacing
    minSize.height= (cellHeight+ spacing) * row + spacing

    local nodeSize = params.size
    local container = params.parent

    -- 容器初始大小
    if not nodeSize then
        if container then
            nodeSize = container:getContentSize()
        else
            nodeSize = CCSIZE(0, 0)
        end
    end

    -- 容器
    if params.layout then
        container = nil
    elseif not container then
        container = Ctrl.newNode(params.debug)
    elseif params.debug then
        local mask = Ctrl.newNode(true)
        container:addChild(mask)
        container = mask
    end

    -- 设置容器大小
    if nodeSize.width > minSize.width then
        cellWidth = (nodeSize.width - (col + 1) * spacing) / col
        itemWidth = cellWidth - (padding.left + padding.right)
    else
        nodeSize.width = minSize.width
    end

    if nodeSize.height > minSize.height then
        cellHeight = (nodeSize.height - (row + 1) * spacing) / row
        itemHeight = cellHeight - (padding.top + padding.bottom)
    else
        nodeSize.height = minSize.height
    end
    if container then container:setContentSize(nodeSize) end


    -- 布置节点
    local anchor = display.ANCHOR_POINTS[align]
    local offx, offy = itemWidth * anchor.x, itemHeight * anchor.y
    local x, y, node = -cellWidth, -cellHeight, nil

    for i = length, 1, -1 do
        if (x + 0.001) < 0 then
            x = (col - 1) * (cellWidth + spacing) + spacing
            y = y + cellHeight + spacing
        end
        node = nodes[i]
        if node then
            node:setAnchorPoint(anchor)
            node:setPosition(x + offx + padding.left, y + offy + padding.bottom)
            if container then container:addChild(node) end
        end
        x = x - cellWidth - spacing
    end
    return container
end

local function predGreater(x, y)
    return x > y
end

local function predLess(x, y)
    return x < y
end

-- [[
-- @function 异步依次遍历数组
--
-- @param params = {
-- dataset= {}, 数据源
-- callback= function(i, v, nextcall), 遍历调用的函数
-- complete= function(), 遍历结束回调
-- reverse= false/true, 反向遍历
-- }
--
-- ]]
function Ctrl.foreach(dataset, callback, complete, reverse)
    local index, limit, delta, pred = 1, #dataset, 1, predGreater

    if reverse then
        local temp = limit
        limit = index
        index = temp
        delta = -1
        pred = predLess
    end

    local function loop()
        if pred(index, limit) then
            return complete and complete()
        else
            local k, v = index, dataset[index]
            index = index + delta
            return callback(k, v, loop)
        end
    end

    loop()
end


--[[
-- @function 顺序插入列表
--]]
function Ctrl.sortInsert(list, value, compare)
    local size = #list
    if size > 0 then
        local from, index, to = 1, 0, size
        if not compare then
            compare = predLess
        end
        while true do
            index = math.floor((to-from+1)/2)+from
            if compare(value, list[index]) then
                to = index-1
            else
                from = index+1
            end

            if from > to then
                table.insert(list, from, value)
                break
            end
        end
    else
        table.insert(list, value)
    end
end


-- Internal recursive comparison function for `isEqual`.
local function eq(a, b, aStack, bStack)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end

    local size, result = 0, true

    -- Assume equality for cyclic structures.
    for length = #aStack, 1, -1 do
        if aStack[length] == a then return bStack[length] == b end
    end

    -- Add the first object to the stack of traversed objects.
    table.insert(aStack, a)
    table.insert(bStack, b)

    -- Deep compare objects.
    for i, v in pairs(a) do
        size = size + 1
        result = not not b[i] and eq(a[i], b[i], aStack, bStack)
        if not result then break end
    end

    -- Ensure that both objects contain the same number of properties.
    if result then
        for i, v in pairs(b) do
            if size == 0 then
                result = false
                break
            end
            size = size - 1
        end
    end

    return result
end


-- [[
-- @function 判断是否相等，主要是判断 table
--
-- @param a
-- @param b
--
-- @return bool
-- ]]
function Ctrl.isEqual(a, b)
    return eq(a, b, {}, {})
end


return Ctrl
