--[[
    文件名：Guide.TalkView.Layer.lua
    描述：新手引导对话场景配置
    创建人：大杨科
    创建时间：2015.9.30
-- ]]

require("Guide.TalkView.Init")

local DEFINE = TalkView.DEF

local TalkLayer = class("TalkLayer", function(params)
    return display.newLayer(cc.c4b(0, 0, 0, 255))
end)

local NEED_RECORD_ID = {
    -- [3301] = 35,
}


--[[
params:
{
    map
    pickedCB            -- function(pickedID, cb) 点击选项后回调
    closedCB            -- function(isSkip)  页面关闭后回调
    closeCurtainCB      -- function(isSkip)  闭幕时回调
    canSkip
}
--]]
function TalkLayer:ctor(params)
    -- 上传引导步骤
    params = clone(params)
    table.merge(params, require("Guide.TalkView.DefaultConfig"))
    self.params = params

    if params.canSkip == nil then
        params.canSkip = true
    end

    ui.registerSwallowTouch{node = self}

    -- 未使用的主将
    self.freeHeroNode = {}

    -- 事件监听
    self.action2cb = {}

    -- 初始化界面
    self:createUI(self.params)

    --
    self.tagToHeroID_ = {}

    -- 读取地图数据
    self.actionHead = require("Guide.TalkView.Loader"):load(params.map)

    -- 加载资源
    self:loadResource(self.actionHead)

    if self.btnSkip then
        self.btnSkip:setVisible(true)
    end
end

-- @监听事件
-- event必须为: "<action>_before" / "<action>_after"
--              <action>: 动作名
--              eg: talk_before
function TalkLayer:on(event, cb)
    if type(event) == "string" and cb then
        self.action2cb[event] = cb
    end

    return self
end

-- 播放音效
function TalkLayer:playSound(file)
    self:stopSound()
    if file then
        self.soundID_ = playEffect(file)
    end
end

-- 停止音效
function TalkLayer:stopSound()
    if self.soundID_ then
        stopEffect(self.soundID_)
        self.soundID_ = nil
    end
end

function TalkLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished_ then
        self.mOnEnterTransitionFinished_ = true

        -- 执行第一个动作
        self:doMapAction(self.actionHead)

       if false and require("Adventure.AutoAdventure"):isAutoAdventure() then
           local layer = display.newLayer(cc.c4b(0, 0, 0, 120))

           -- 提示文字
           local label = ui.newLabel{
               text = TR("挂机中，5秒后自动跳过剧情，点击取消"),
               x    = display.cx,
               y    = display.cy,
               size = 28 * Adapter.MinScale,
           }
           label:setAnchorPoint(cc.p(0.5, 0.5))
           layer:addChild(label)

           local cnt = self.params.autoSkipCount
           layer:runAction(cc.RepeatForever:create(
               cc.Sequence:create(
                   cc.CallFunc:create(function()
                       if cnt == 0 then
                           layer:setVisible(false)
                           self:skip()
                       elseif cnt > 0 then
                           label:setString(string.format(TR("挂机中，%s秒后自动跳过剧情，点击取消"), cnt))
                           label:setAnchorPoint(cc.p(0.5, 0.5))
                           label:setPosition(display.cx, display.cy)
                       else -- 小于0
                           label:setString(TR("正在跳过剧情"))
                       end
                       cnt = cnt -1
                   end),
                   cc.DelayTime:create(1)
               )
           ))

           ui.registerSwallowTouch{
               node       = layer,
               endedEvent = function()
                   layer:stopAllActions()
                   layer:removeFromParent(true)
               end,
           }

           self:addChild(layer, 200)
       end
    end
end


local function resolvePortraitFile(heroID, emotion)
    local baseFile = string.format("npcbs_%s.png", tostring(heroID or ""))
    if not emotion or emotion == "" then
        return baseFile
    end
    local emoFile = string.format("npcbs_%s_%s.png", tostring(heroID or ""), tostring(emotion))
    local fu = cc and cc.FileUtils and cc.FileUtils:getInstance()
    if fu and fu.isFileExist then
        if fu:isFileExist(emoFile) then
            return emoFile
        end
        return baseFile
    end
    return emoFile
end

function TalkLayer:loadResource(head_ptr)
    -- Synchronously queue all portraits/maps/audio across the dialogue graph so
    -- emotion swaps (e.g. Sesshomaru / Myoga) never flash blank waiting on per-frame preload.
    local visited = {}
    local function preloadChain(ptr)
        local cur = ptr
        while cur and not visited[cur] do
            visited[cur] = true
            local data = cur.data
            local act = cur.action
            if act == "talk" and data then
                local heroID = self.tagToHeroID_[data.tag]
                if heroID then
                    self:loadPic(resolvePortraitFile(heroID, data.emotion))
                end
                if data.sound then
                    self:loadAudio(data.sound)
                end
                cur = cur.next
            elseif act == "heroIn" and data then
                for _, v in pairs(data) do
                    if type(v) == "table" and v.heroID then
                        self.tagToHeroID_[v.tag] = v.heroID
                        self:loadPic(resolvePortraitFile(v.heroID, v.emotion))
                    end
                end
                cur = cur.next
            elseif act == "pick" and data then
                if data.sound then
                    self:loadAudio(data.sound)
                end
                for i = 1, #data do
                    if type(data[i]) == "table" and data[i].next then
                        preloadChain(data[i].next)
                    end
                end
                cur = nil
            elseif act == "map" and data then
                if data.file then
                    self:loadPic(data.file)
                end
                cur = cur.next
            elseif act == "textBD" and data then
                if data.sound then
                    self:loadAudio(data.sound)
                end
                cur = cur.next
            else
                cur = cur.next
            end
        end
    end
    preloadChain(head_ptr)
end

-- 加载骨骼
function TalkLayer:loadSpine(file)
    print("load " .. file)
    return skeletonCache_insert(file..".skel" , file..".atlas" , 1 , SkeletonFileType.SP_FILETYPE_BINARY)
end

--加载音效文件
function TalkLayer:loadAudio(file)
    print("load " .. file)
    cc.SimpleAudioEngine:getInstance():preloadEffect(file)
end

--加载图片
function TalkLayer:loadPic(file)
    print("load " .. file)
    cc.Director:getInstance():getTextureCache():addImage(file)
end


-- 提前创建一些控件
function TalkLayer:createUI(params)
    local container = ccui.Widget:create()
    self:addChild(container)
    self.container = container

    ------- 左右填充
    local viewSize = self.params.viewSize
    for i = 0, 1 do
        -- local bg = ui.newSprite("c_274.jpg")
        -- bg:setPosition(display.cx + Adapter.MinScale * (viewSize.width / 2 - viewSize.width*i)
        --         , display.cy)
        -- bg:setScale(math.max(Adapter.WidthScale, Adapter.HeightScale))
        -- bg:setAnchorPoint(cc.p(i, 0.5))
        -- bg:setFlippedX(i == 1)
        -- container:addChild(bg)

        -- self["bg" .. tostring(i)] = bg
    end

    ------ 中间视图区域
    -- 大小
    local clippingSize = params.viewSize
    -- baseNode
    local baseNode = ccui.Widget:create()
    baseNode:setContentSize(clippingSize)
    baseNode:setAnchorPoint(cc.p(0.5, 0.5))
    baseNode:setScale(Adapter.MinScale)
    baseNode:setPosition(display.cx, display.cy)
    container:addChild(baseNode)
    self.baseNode = baseNode

    -- 蒙版
    local tempNode = cc.LayerColor:create(cc.c4b(100, 0, 0, 255))
    tempNode:setContentSize(clippingSize)
    self.clippingMapNode = tempNode
    -- 裁剪节点
    local clipping = cc.ClippingNode:create(tempNode)
    clipping:setPosition(0, 0)
    baseNode:addChild(clipping)
    self.clippingNode = clipping

    ---- 容错 ----
    -- 控件层节点
    self.controlWrappers = {}
    local wrapper = ccui.Widget:create()
    wrapper:setScale(baseNode:getScale())
    self:addChild(wrapper)
    wrapper.addChild = function(_, node, zOrder)
        if not tolua.isnull(baseNode) then
            return self:getControllWrapper(zOrder):addChild(node, zOrder)
        else
            dump("woops!")
        end
    end
    -- 保存
    self.wrapperNode = wrapper
    self.clippingSize = clippingSize

    -- 黑幕
    self.curtainNode = self:createCurtain(params)

    -- 文字框
    self.textNode = self:createTextNode(params)

    -- 姓名框
    self.nameNode = self:createNameNode(params)

    -- 打字机效果层级
    local typerNode = ccui.Widget:create()
    typerNode:setContentSize(clippingSize)
    typerNode:setAnchorPoint(cc.p(0.5, 0.5))
    typerNode:setScale(Adapter.MinScale)
    typerNode:setPosition(display.cx, display.cy)
    container:addChild(typerNode, 51) -- 放在 baseNode 之上
    self.typerNode = typerNode

    if self.params.canSkip then
        -- 跳过剧情按钮
        self.btnSkip = ui.newButton{
            -- text        = TR("跳过剧情>>"),
            fontName    = _FONT_PANGWA,
            textColor   = ColorList.ccGold,
            normalImage = "guide_10.png",
            position    = cc.p(clippingSize.width - 100, clippingSize.height - 45),
            clickAction = function()
                self.btnSkip:setVisible(false)
                return self:skip()
            end,
        }
        self.wrapperNode:addChild(self.btnSkip, params.zOrder.skipBtn)
    end
end


function TalkLayer:getControllWrapper(zOrder)
    local gZOrder = math.floor(zOrder / 10)
    local controllWrapper = self.controlWrappers[gZOrder]
    if controllWrapper == nil then
        controllWrapper = ccui.Widget:create()

        if zOrder > 100 then
            self.baseNode:addChild(controllWrapper, gZOrder)
        else
            -- 添加到裁剪节点上
            self.clippingNode:addChild(controllWrapper, gZOrder)
        end

        self.controlWrappers[gZOrder] = controllWrapper
    end

    return controllWrapper
end

-- 创建开场黑幕
function TalkLayer:createCurtain(params)
    local curtainNode = ccui.Widget:create()
    self.wrapperNode:addChild(curtainNode, params.zOrder.curtainNode)

    curtainNode.ifOpen = false

    -- 计算黑幕尺寸
    local width = display.width / Adapter.MinScale
    local height = display.height / Adapter.MinScale

    local function do_createCurtain(ap, x, y)
        local curtain = display.newLayer(cc.c4b(0, 0, 0, 255))
        curtain:setContentSize(cc.size(width, height / 2))
        ui.registerSwallowTouch{
            node = curtain,
            beganEvent = function()
                return (not curtainNode.ifOpen and curtain:getOpacity() > 0)
            end
        }
        curtainNode:addChild(curtain)

        curtain:ignoreAnchorPointForPosition(false)
        curtain:setAnchorPoint(ap)
        curtain:setPosition(x, y)

        return curtain
    end

    -- 高度
    local cy = height / 2
    local curtain1 = do_createCurtain(cc.p(0.5, 0), self.clippingSize.width / 2, self.clippingSize.height / 2)
    local curtain2 = do_createCurtain(cc.p(0.5, 1), self.clippingSize.width / 2, self.clippingSize.height / 2)

    function curtainNode.open(curtainNode, open, callback, delta)
        if curtainNode.ifOpen == open then
            return callback and callback()
        end

        if curtainNode:getOpacity() == 0 then
            return callback and callback()
        end

        curtain1:stopAllActions()
        curtain2:stopAllActions()

        local delta = delta or 0 -- 时长

        local function onend()
            curtainNode.ifOpen = open
            return callback and callback()
        end

        if open then
            -- 开幕（从中间往两边拉开）
            curtain1:runAction(cc.MoveTo:create(delta, cc.p(self.clippingSize.width / 2, self.clippingSize.height / 2 + cy)))
            curtain2:runAction(cc.Sequence:create(
                cc.MoveTo:create(delta, cc.p(self.clippingSize.width / 2, self.clippingSize.height / 2 - cy)),
                cc.CallFunc:create(onend)
            ))
        else
            -- 闭幕（从两边往中间合拢）
            curtain1:runAction(cc.MoveTo:create(delta, cc.p(self.clippingSize.width / 2, self.clippingSize.height / 2)))
            curtain2:runAction(cc.Sequence:create(
                cc.MoveTo:create(delta, cc.p(self.clippingSize.width / 2, self.clippingSize.height / 2)),
                cc.CallFunc:create(onend)
            ))
        end
    end

    function curtainNode.setOpacity(curtainNode, opt)
        curtain1:setOpacity(opt)
        curtain2:setOpacity(opt)
    end

    return curtainNode
end

-- 创建对话框
function TalkLayer:createTextNode(params)
    -- 对话内容底图
    local textBgSprite = ui.newSprite("guide_1.png")
    textBgSprite:setPosition(self.clippingSize.width / 2 - 20, 0)
    textBgSprite:setAnchorPoint(cc.p(0.5, 0))
    self.wrapperNode:addChild(textBgSprite, params.zOrder.textNode)

    -- 对话框大小
    local bgFrameSize = textBgSprite:getContentSize()

    ---- 对话内容
    -- 位置
    local labelPos = cc.p(self.clippingSize.width / 2, bgFrameSize.height - 45)
    -- 左对齐
    local leftAlignLabel = ui.newLabel{
        text       = " ",
        size       = params.textSize,
        color      = params.frontTextColor,
        align      = cc.TEXT_ALIGNMENT_LEFT,
        valign     = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
        dimensions = cc.size(600, 0),
    }
    leftAlignLabel:align(display.CENTER_TOP, labelPos)
    self.wrapperNode:addChild(leftAlignLabel, params.zOrder.textLabel)

    -- 右对齐
    local rightAlignLabel = ui.newLabel{
        text       = " ",
        size       = params.textSize,
        color      = params.frontTextColor,
        align      = cc.TEXT_ALIGNMENT_RIGHT,
        valign     = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
        dimensions = cc.size(600, 0),
    }
    rightAlignLabel:align(display.CENTER_TOP, labelPos)
    self.wrapperNode:addChild(rightAlignLabel, params.zOrder.textLabel)

    -- 设置对话内容
    function textBgSprite:showText(text, largeBD, direction)
        -- if largeBD then
        --     textBgSprite:setContentSize(cc.size(925, 267))
        -- else
        --     textBgSprite:setContentSize(cc.size(925, 180))
        -- end

        -- 判断长度决定使用左对齐还是右对齐的label
        local showRight = (direction == DEFINE.right
                            and string.utf8len(text or "") < 24)

        -- 在右边
        if showRight then
            rightAlignLabel:setString(text or "")
            rightAlignLabel:align(display.CENTER_TOP, labelPos.x, labelPos.y)
        else
            leftAlignLabel:setString(text or "")
            leftAlignLabel:align(display.CENTER_TOP, labelPos.x, labelPos.y)
        end

        rightAlignLabel:setVisible(showRight)
        leftAlignLabel:setVisible(not showRight)
    end

    -- 覆写setVisible
    local _defaultSetVisible = textBgSprite.setVisible
    function textBgSprite.setVisible(_, ...)
        rightAlignLabel:setVisible(...)
        leftAlignLabel:setVisible(...)
        _defaultSetVisible(_, ...)
    end

    textBgSprite:setVisible(false)

    return textBgSprite
end

-- 创建姓名板
function TalkLayer:createNameNode(params)
    -- 姓名板底图
    local nameBgSprite = ui.newSprite("guide_2.png")
    nameBgSprite:setPosition(self.clippingSize.width / 2, 160)
    self.wrapperNode:addChild(nameBgSprite, params.zOrder.textNode)

    -- 框大小
    local bgFrameSize = nameBgSprite:getContentSize()

    local nameLabel = ui.newLabel{
        size  = params.textSize,
        color = ColorList.ccWhite,
        x     = bgFrameSize.width / 2,
        y     = bgFrameSize.height / 2,
    }
    nameBgSprite:addChild(nameLabel)

    local cur_tag

    -- 名字、左右
    function nameBgSprite.showName(nameBgSprite, tag, name, pos)
        if cur_tag == tag or cur_tag == nil then
            if name == nil or name == "" then
                nameBgSprite:setVisible(false)
            else
                nameBgSprite:setVisible(true)
                nameLabel:setString(name)

                nameBgSprite:stopAllActions()
                if pos == DEFINE.left then
                    nameBgSprite:runAction(cc.MoveTo:create(0.1, cc.p(220, 160)))
                elseif pos == DEFINE.right then
                    nameBgSprite:runAction(cc.MoveTo:create(0.1, cc.p(self.clippingSize.width - 220, 160)))
                end
            end
        end
    end

    nameBgSprite:setVisible(false)

    return nameBgSprite
end

-- 跳过剧情
function TalkLayer:skip()
    self.skipping = true

    -- 停止音效
    self:playSound()

    local curPtr = self.curPtr
    local function checkEnd()
        if curPtr then
            if curPtr.action == "pick" then

                dump(string.format("默认选择[%s]", curPtr.data[1].text))

                local pickedID = curPtr.data[1].giftID
                curPtr = curPtr.data[1].next
                -- 选择后调用回调
                if self.params.pickedCB then
                    self.params.pickedCB(pickedID, checkEnd)
                else
                    return checkEnd()
                end
            else
                curPtr = curPtr.next
                return checkEnd()
            end
        elseif not tolua.isnull(self) then
            return self:onActionEnd(true)
        end
    end
    checkEnd()
end

--------------------------------------------------------------------------------
-- 执行地图动作
function TalkLayer:doMapAction(ptr)
    if self.skipping then -- 正在跳过
        return
    end

    if not ptr then
        return self:onActionEnd()
    end

    -- action name
    local act = ptr.action

    -- call before event
    self:beforeAction(act, ptr.data)

    -- do action
    local proc_name = "act_" .. act
    local proc = self[proc_name]
    if proc then
        self.curPtr = ptr
        proc(self, ptr)

        -- call after event
        self:afterAction(act, ptr.data)
    else
        dump(string.format("uninstantiated action %s.", act), "error")
        return self:doMapAction(ptr.next)
    end
end

function TalkLayer:beforeAction(act, data)
    local cb = self.action2cb[act .. "_before"]
    return cb and cb(data)
end

function TalkLayer:afterAction(act, data)
    local cb = self.action2cb[act .. "_after"]
    return cb and cb(data)
end

-- 所有动作结束时调用
function TalkLayer:onActionEnd(isSkip)
    if self.btnSkip then
        self.btnSkip:setVisible(false)
    end

    -- 立即停止音效
    self:playSound()

    -- 闭幕
    self.curtainNode:open(false, function()
        self._typerLabels = {}
        self.heroes = {}

        for k, v in pairs(self.controlWrappers) do
            if k ~= math.floor(self.params.zOrder.curtainNode / 10) then
                v:setVisible(false)
            end
        end

        -- 删除背景
        -- self.bg0:removeFromParent()
        -- self.bg1:removeFromParent()
        -- 删除控件
        self.clippingNode:setVisible(false)
        -- 删除文字
        self.typerNode:setVisible(false)
        -- "删除"黑色底图
        self:setOpacity(0)

        if self.params.closeCurtainCB then -- 闭幕回调
            self.params.closeCurtainCB(isSkip)
        end

        -- 延时0.2
        performWithDelay(self, function()
            -- 开幕(此时应该看到底层的场景)
            self.curtainNode:open(true, function()
                local callback = self.params.closedCB
                local map = tonumber(self.params.map)
                self:removeFromParent()

                -- 上传记录步骤
                if NEED_RECORD_ID[map] then
                end

                local _ = callback and callback(isSkip)
            end, 0.5)
        end, 0.2)
    end, 0.5)
end

-- 切换地图
function TalkLayer:act_map(config)
    local data = config.data
    if not tolua.isnull(self._mapSprite) then
        -- 删除旧地图
        local oldMap = self._mapSprite
        self._mapSprite = nil
        oldMap:runAction(cc.Sequence:create(
            cc.FadeOut:create(0.3),
            cc.CallFunc:create(function()
                oldMap:removeFromParent()
            end)
        ))
    end

    local newMap
    if data.file == "__home__" then
        newMap = require("home.HomeBgLayer"):create()
        newMap:setScale(1 / Adapter.MinScale)
        newMap:ignoreAnchorPointForPosition(false)
        newMap:setAnchorPoint(cc.p(0.5, 0.5))
        newMap:setPosition(self.clippingSize.width / 2, self.clippingSize.height / 2)
        self.clippingNode:addChild(newMap, params.zOrder.map)
    else
        -- 创建新地图
        newMap = ui.newSprite("ui/" .. data.file)
        if not newMap then
            dump("cannot found map file " .. data.file, "error")
        else
            newMap:setAnchorPoint(cc.p(0.5, 0))
            newMap:setPosition(self.clippingSize.width / 2, data.y or 0)
            self.clippingNode:addChild(newMap, self.params.zOrder.map)
        end

        local mapSize = newMap:getContentSize()
        local mapScale = self.clippingSize.width / mapSize.width -- 设置缩放(为了左右显示完整)
        newMap:setScale(mapScale)

        -- 设置透明的为0,不可见
        newMap:setOpacity(0)

        local actions = {
            cc.FadeIn:create(0.1), -- 渐现
        }
        if data.move then -- 移动
            local mapHeight = mapSize.height * mapScale
            if mapHeight > self.clippingSize.height then
                table.insert(actions , cc.MoveBy:create(data.time or 10, cc.p(0, self.clippingSize.height - mapHeight)))
            end
        end

        newMap:runAction(cc.Sequence:create(actions))
    end

    self._mapSprite = newMap

    -- 执行下一个动作
    self:doMapAction(config.next)
end

-- 执行开幕动作
function TalkLayer:act_curtain(config)
    if not config.data.sync then
        self.curtainNode:open(config.data.open, function()
            return self:doMapAction(config.next)
        end, config.data.time or 0.5)
    else
        self.curtainNode:open(config.data.open, nil, config.data.time)
        return self:doMapAction(config.next)
    end
end

-- 执行地图移动
function TalkLayer:act_mapMove(config)
    if not tolua.isnull(self._mapSprite) then
        self._mapSprite:stopAllActions()
        self._mapSprite:setOpacity(255)

        if config.data.move then
            local mapSize = self._mapSprite:getContentSize()
            local mapScale = self._mapSprite:getScale()
            local mapHeight = mapSize.height * mapScale

            if mapHeight > self.clippingSize.height then
                local target = cc.p(self.clippingSize.width / 2, self.clippingSize.height - mapHeight)
                self._mapSprite:runAction(cc.MoveTo:create(config.data.time or 12, target))
            end
        end
    else
        dump("map move before the map created.", "error")
    end
    return self:doMapAction(config.next)
end

-- 切换天气
function TalkLayer:act_weather(config)
    -- local weather = {
    --     [DEFINE.rain]    = handler(self, self.do_act_rain),
    --     [DEFINE.snow]    = handler(self, self.do_act_snow),
    --     [DEFINE.sunny]   = handler(self, self.do_act_sunny),
    --     [DEFINE.firefly] = handler(self, self.do_act_firefly),
    -- }

    -- local proc = weather[config.data.type]
    -- if proc then
    --     if not tolua.isnull(self._weatherNode1) then
    --         local oldWeather = self._weatherNode1
    --         self._weatherNode1 = nil
    --         oldWeather:runAction(cc.Sequence:create(
    --             cc.FadeOut:create(0.5),
    --             cc.CallFunc:create(function()
    --                 oldWeather:removeFromParent()
    --             end)
    --         ))
    --     end
    --     if not tolua.isnull(self._weatherNode2) then
    --         local oldWeather = self._weatherNode2
    --         self._weatherNode2 = nil
    --         oldWeather:runAction(cc.Sequence:create(
    --             cc.FadeOut:create(0.5),
    --             cc.CallFunc:create(function()
    --                 oldWeather:removeFromParent()
    --             end)
    --         ))
    --     end
    --     self._weatherNode1, self._weatherNode2 = proc(config)

    --     self.clippingNode:addChild(self._weatherNode1, params.zOrder.weatherNode)
    --     if self._weatherNode2 then
    --         self.clippingNode:addChild(self._weatherNode2, params.zOrder.weatherNode2)
    --     end
    -- end

    -- 执行下一个动作
    return self:doMapAction(config.next)
end

-- 下雨啦
function TalkLayer:do_act_rain()
    local quad = cc.ParticleSystemQuad:create("effect_ui_particle_rain.plist")
    quad:setTotalParticles(50)
    quad:setEmissionRate(20)

    quad:setSourcePosition(cc.p(self.clippingSize.width / 2, self.clippingSize.height))
    quad:setPosVar(cc.p(self.clippingSize.width / 2, 0))
    quad:setPosition(0, 0)

    -- 起始大小及其用于随机初始化的范围值，终止大小指定与起始大小相同，即在更新时不变化
    quad:setStartSize(22)
    quad:setStartSizeVar(8)
    quad:setEndSize(15)
    quad:setEndSizeVar(0)

    quad:setStartSpin(20)
    quad:setEndSpin(20)

    quad:resetSystem()
    return quad
end

-- 下雪啦
function TalkLayer:do_act_snow()
    local quad = cc.ParticleSystemQuad:create("skill_particle_snow2.plist")
    quad:setTotalParticles(35)

    quad:setSourcePosition(cc.p(self.clippingSize.width / 2, self.clippingSize.height))
    quad:setPosVar(cc.p(self.clippingSize.width / 2, 50))
    quad:setPosition(-self.clippingSize.width / 4, 0)

    -- 设置速度及其用于随机初始化的范围值
    quad:setSpeed(50)
    quad:setSpeedVar(5)

    quad:setAngle(-90)
    quad:setAngleVar(0)

    quad:setRadialAccel(0)
    quad:setRadialAccelVar(10)

    -- 起始大小及其用于随机初始化的范围值，终止大小指定与起始大小相同，即在更新时不变化
    quad:setStartSize(10)
    quad:setStartSizeVar(5)
    quad:setEndSize(15)
    quad:setEndSizeVar(0)

    quad:setStartSpinVar(100)
    quad:setEndSpinVar(20)

    quad:resetSystem()
    return quad
end

-- 出太阳啦
function TalkLayer:do_act_sunny()
    -- 添加太阳
    local sunShineEffect = ui.newEffect{
        effectName = "ui_effect_guangsu",
        animation  = "da",
        position   = cc.p(self.clippingSize.width - 30, self.clippingSize.height - 30),
        loop       = true,
        speed      = 1,
    }

    -- 添加光晕
    local tmp = ui.newEffect{
        parent     = sunShineEffect,
        effectName = "ui_effect_guangsu",
        animation  = "xiao",
        position   = cc.p(80, 180),
        loop       = true,
        speed      = 1,
    }
    tmp:setRotationSkewY(180)

    return sunShineEffect
end

-- 萤火虫
function TalkLayer:do_act_firefly()
    local baseNode1 = cc.Node:create()
    local baseNode2 = cc.Node:create()
    -- 萤火虫
    local function getBezierAction(pos, width, height, timeScale)
        local diffHeight = 500
        local diffx1 = math.random(-width*0.2, diffHeight * 0.2)
        local diffy1 = math.random(-width*0.2, diffHeight * 0.2)

        local diffx2 = math.random(-width*0.2, diffHeight * 0.2)
        local diffy2 = math.random(-width*0.2, diffHeight * 0.2)

        local diffx3 = math.random(-width*0.2, diffHeight * 0.2)
        local diffy3 = math.random(-width*0.2, diffHeight * 0.2)

        local bezierConfig1 = {
            cc.p(width * 0.9 + diffx1 + pos.x, height * 0.4 + diffy1 + pos.y),
            cc.p(width * 0.9 + diffx2 + pos.x, height * 0.8 + diffy2 + pos.y),
            cc.p(width * 0.5 + diffx3 + pos.x, height * 0.8 + diffy3 + pos.y)
        }
        local bezierConfig2 = {
            cc.p(width * 0.1 + diffx1 + pos.x, height * 0.8 + diffy1 + pos.y),
            cc.p(width * 0.1 + diffx2 + pos.x, height * 0.4 + diffy2 + pos.y),
            cc.p(width * 0.5 + diffx3 + pos.x, height * 0.4 + diffy3 + pos.y)
        }
        local bezier1 = cc.BezierTo:create(9 * timeScale, bezierConfig1)
        local bezier2 = cc.BezierTo:create(5 * timeScale, bezierConfig2)
        local bezier = cc.Sequence:create(bezier1, bezier2)

        return bezier
    end

    local bgEffectYingHuoChong1 = ui.newEffect({
        parent     = baseNode2,
        effectName = "effect_ui_yinghuochong",
        loop       = true,
        speed      = 0.5,
        endRelease = true,
    })
    bgEffectYingHuoChong1:runAction(cc.RepeatForever:create(
        getBezierAction(cc.p(0, 8), self.clippingSize.width, 100, 0.9))
    )

    local bgEffectYingHuoChong2 = ui.newEffect({
        parent     = baseNode2,
        effectName = "effect_ui_yinghuochong",
        loop       = true,
        speed      = 0.8,
        endRelease = true,
    })
    bgEffectYingHuoChong2:runAction(cc.RepeatForever:create(
        getBezierAction(cc.p(60, 48), self.clippingSize.width, 140, 1.9))
    )

    performWithDelay(self, function()
        local bgEffectYingHuoChong3 = ui.newEffect({
            parent     = baseNode1,
            effectName = "effect_ui_yinghuochong",
            loop       = true,
            speed      = 0.8,
            scale      = 0.8,
            endRelease = true,
        })
        bgEffectYingHuoChong3:runAction(cc.RepeatForever:create(
            getBezierAction(cc.p(100, 168), self.clippingSize.width, 100, 0.7))
        )
    end, 2)

    performWithDelay(self, function()
        local bgEffectYingHuoChong4 = ui.newEffect({
            parent     = baseNode1,
            effectName = "effect_ui_yinghuochong",
            loop       = true,
            speed      = 0.8,
            scale      = 0.6,
            endRelease = true,
        })
        bgEffectYingHuoChong4:runAction(cc.RepeatForever:create(
            getBezierAction(cc.p(-100, 300), self.clippingSize.width, 100, 1.5))
        )
    end, 1)

    return baseNode1, baseNode2
end

-- 预创建主将
function TalkLayer:act_heroCreate(config)
    for k, heroID in ipairs(config.data) do
        local node = self:createNewHeroNode({
            heroID = heroID,
            tag    = 0,
            origin = true,
        }, cc.p(0, 0))

        self:removeHeroNode(node)
    end

    self:doMapAction(config.next)
end

-- 创建单个主将
function TalkLayer:createNewHeroNode(data, pos, skewY)
    local baseNode = ccui.Widget:create()
    baseNode:setPosition(pos)
    self.wrapperNode:addChild(baseNode, self.params.zOrder.heroNode)

    baseNode.data = data -- 绑定数据

    local activeScale = 1
    local unactiveScale = 0.97

    local activeColor = cc.c3b(255, 255, 255)
    local unactiveColor = cc.c3b(100, 100, 100)

    -- 创建主将默认未激活
    local heroNode
    if data.origin then
        -- 创建原画形象
        local initFile = resolvePortraitFile(data.heroID, data.emotion)
        heroNode = ui.newSprite(initFile)
        if not heroNode then
            dump(string.format("can not found image for heroID:%s", tostring(data.heroID)))
            heroNode = cc.Node:create()
        end
    else
        -- 创建骨骼动画
        heroNode = figure.createFigure{
            heroModelID = data.heroID,
            scale       = 0.7,
            parent      = heroNode,
            shadow      = false,
            needRace    = false,
            needType    = false,
        }
        if heroNode and data.animation then
            SkeletonAnimation.action({skeleton = heroNode, action = data.animation , loop = true})
        end
    end

    heroNode:setAnchorPoint(cc.p(0, 0))
    heroNode:setRotationSkewY(skewY or 0)
    heroNode:setPositionX(skewY == 0 and -260 or 260)
    baseNode:setScale(unactiveScale)
    baseNode:addChild(heroNode)

    -- 姓名底图
    local nameBg = ui.newSprite("guide_2.png")
    nameBg:align(display.CENTER, 0, 150)
    baseNode.nameBg = nameBg
    baseNode:addChild(nameBg)

    -- 姓名
    local nameLabel = ui.newLabel{
        text  = data.name,
        x     = -10,
        y     = 150,
        color = ColorList.ccWhite,
        size  = 24,
    }
    baseNode.nameLabel = nameLabel
    baseNode:addChild(nameLabel)

    heroNode:setColor(unactiveColor)
    nameLabel:setColor(unactiveColor)
    nameBg:setColor(unactiveColor)

    baseNode.heroNode = heroNode -- 绑定主将形象

    -- 设置名字
    function baseNode.setName(baseNode, name)
        if not name or name == "" then
            nameBg:setVisible(false)
            nameLabel:setVisible(false)
        else
            nameBg:setVisible(true)
            nameLabel:setVisible(true)
            nameLabel:setString(name)
        end
    end
    baseNode:setName(data.name)

    -- 情感
    function baseNode.showEmotion(baseNode, type)
        local curData = baseNode.data or data
        if not curData or not curData.origin then
            return
        end
        local texFile = resolvePortraitFile(curData.heroID, type)
        if heroNode and heroNode.setTexture then
            heroNode:setTexture(texFile)
            heroNode:setVisible(true)
            heroNode:setOpacity(255)
        end
    end

    -- 激活/隐藏主将
    function baseNode.active(baseNode, active, callback)
        if baseNode.isActive ~= nil and baseNode.isActive == active then
            return callback and callback(baseNode)
        end
        baseNode.isActive = active

        local actions = {}
        if active then
            -- 激活
            baseNode:setVisible(true)
            baseNode:setOpacity(255)
            baseNode.heroNode:setVisible(true)
            baseNode.heroNode:setOpacity(255)
            baseNode.heroNode:setColor(activeColor)
            baseNode.nameBg:setColor(activeColor)
            baseNode.nameLabel:setColor(activeColor)
            table.insert(actions, cc.ScaleTo:create(0.3, activeScale))
        else
            baseNode.heroNode:setColor(unactiveColor)
            baseNode.nameBg:setColor(unactiveColor)
            baseNode.nameLabel:setColor(unactiveColor)
            table.insert(actions, cc.ScaleTo:create(0.3, unactiveScale))
        end

        if callback then
            table.insert(actions, cc.CallFunc:create(function()
                callback(baseNode)
            end))
        end

        baseNode:stopAllActions()
        baseNode:runAction(cc.Sequence:create(actions))
    end

    return baseNode
end


function TalkLayer:createHeroNode(data, pos, skewY)
    return self:createNewHeroNode(data, pos, skewY)
end

-- "删除"主将 (destroy cleanly so previous speaker portraits never ghost behind new speakers)
function TalkLayer:removeHeroNode(node)
    if not node or (tolua and tolua.isnull and tolua.isnull(node)) then
        return
    end
    if self._activingHeroNode == node then
        self._activingHeroNode = nil
    end
    node:stopAllActions()
    if node.heroNode and not (tolua and tolua.isnull and tolua.isnull(node.heroNode)) then
        node.heroNode:stopAllActions()
        node.heroNode:setVisible(false)
    end
    node:setVisible(false)
    node:setName()
    node:removeFromParent()
end


-- 主将入场
function TalkLayer:act_heroIn(config)
    local heroConfig = {
        [DEFINE.left] = {
            pos   = cc.p(250, 0),
            skewY = 0,
        },
        [DEFINE.right] = {
            pos   = cc.p(self.clippingSize.width - 250, 0),
            skewY = 180,
        },
    }

    local data = config.data

    if not self.heroes then
        self.heroes = {}
    end
    -- 创建主将 (clear any prior occupant of the same tag or same side to prevent portrait ghosting)
    for _, v in ipairs(data) do
        if self.heroes[v.tag] then
            self:removeHeroNode(self.heroes[v.tag])
            self.heroes[v.tag] = nil
        end
        for oldTag, existing in pairs(self.heroes) do
            if existing and existing.data and existing.data.pos == v.pos then
                self:removeHeroNode(existing)
                self.heroes[oldTag] = nil
            end
        end

        local c = heroConfig[v.pos] or heroConfig[DEFINE.left]
        local heroNode = self:createHeroNode(v, c.pos, c.skewY)
        self.heroes[v.tag] = heroNode
    end

    return self:doMapAction(config.next)
end

-- 主将出
function TalkLayer:act_heroOut(config)
    for _, v in ipairs(config.data) do
        local heroNode = self.heroes and self.heroes[v.tag]
        if heroNode then
            self.heroes[v.tag] = nil
            self:removeHeroNode(heroNode)
        end
    end
    return self:doMapAction(config.next)
end

-- 对话
function TalkLayer:act_talk(config)
    local data = config.data

    local cancel = false

    local heroNode = self.heroes[data.tag]
    if heroNode then
        -- 执行动作
        if data.animation and (not heroNode.data.origin) then
            SkeletonAnimation.action({
                skeleton         = heroNode.heroNode,
                action           = data.animation,
                loop             = true,
            })
        end
        self:activeHero(data.tag, true)

        -- 设置对话
        self.textNode:showText(data.text, nil, heroNode.data.pos)

        -- 设置表情
        heroNode:showEmotion(data.emotion)

        -- 点击进行下一步
        local function clicked(sender)
            cancel = true
            self:playSound()
            self:frontTextWrapper(false)

            sender:stopAllActions()
            local function callNext()
                sender:removeFromParent()
                return self:doMapAction(config.next)
            end
            -- 说话后发放奖励
            if config.data.giftID and self.params.pickedCB then
                self.params.pickedCB(config.data.giftID, callNext)
            else
                callNext()
            end
        end

        -- 点击进行下一步
        local btnNext = ui.newButton{
            normalImage = "null.png",
            size        = cc.size(self.params.viewSize.width, self.params.viewSize.height * 2),
            position    = cc.p(self.clippingSize.width / 2, self.clippingSize.height / 2),
            clickAction = clicked,
        }
        btnNext:setColor(cc.c3b(100, 100, 0, 100))
        self.wrapperNode:addChild(btnNext, self.params.zOrder.textBtn)

        -- 尝试将人物、对话框、btnNext提到黑幕前
        self:frontTextWrapper(true)

        if data.sound then
            -- 播放音效
            self:playSound(data.sound)
        end

        -- 延时自动下一句
        local AudioLength = require("Guide.AudioLength")
        local length = data.delay or (data.sound and AudioLength and AudioLength[data.sound])

        if length and length > 0 then
            btnNext:runAction(cc.Sequence:create(
                cc.DelayTime:create(length),
                cc.CallFunc:create(function()
                    clicked(btnNext)
                end)
            ))
        end
    else
        dump(string.format("cannot find hero %s", config.data.tag), "error")
        return self:doMapAction(config.next)
    end

end

-- 激活主将
function TalkLayer:activeHero(tag, active, callback)
    local node = self.heroes[tag]
    if not tolua.isnull(node) then
        if not tolua.isnull(self._activingHeroNode)
             and self._activingHeroNode ~= node and active then
            -- 隐藏旧的,激活新的
            self._activingHeroNode:active(false)
        end

        node:active(active, callback)
        if active then
            self._activingHeroNode = node
        end
    else
        return callback and callback()
    end
end

-- 将人物、姓名板提到黑幕前
function TalkLayer:frontTextWrapper(isFront)
    if self.curtainNode.ifOpen then
        return
    end

    local wrapperLv = self.params.frontTextNode
    if isFront then
        for k, lv in ipairs(wrapperLv) do
            if self.controlWrappers[lv] then
                self.controlWrappers[lv]:setLocalZOrder(30 + lv)
            end
        end
    else
        for k, lv in ipairs(wrapperLv) do
            if self.controlWrappers[lv] then
                self.controlWrappers[lv]:setLocalZOrder(lv)
            end
        end
    end
end

-- 选项
function TalkLayer:act_pick(config)
    local btnPos = self.params.pickBtnPosition[#config.data]

    local btnParent = display.newLayer(cc.c4b(0, 0, 0, 100))
    btnParent:setContentSize(self.params.viewSize.width, self.params.viewSize.height)
    self.wrapperNode:addChild(btnParent, self.params.zOrder.pickBtn)

    -- 文字框内的文字
    if config.data.tips then
        self.textNode:showText(config.data.tips)
    end

    self.pickBtnList_ = {}

    for i, v in ipairs(config.data) do
        local btn = ui.newButton{
            normalImage   = btnPos[i][1],
            position      = btnPos[i][2],
            text          = v.text,
            textColor     = ColorList.ccBlack,
            titlePosRateX = 0.08,
            clickAction   = function()
                self.pickBtnList_[1]:stopAllActions()
                btnParent:removeFromParent()
                local function callNext()
                    return self:doMapAction(v.next)
                end
                -- 选择后调用回调
                if self.params.pickedCB then
                    self.params.pickedCB(v.giftID, callNext)
                else
                    callNext()
                end
            end
        }
        btn.mTitleLabel:setAnchorPoint(cc.p(0, 0.5))
        btnParent:addChild(btn)

        self.pickBtnList_[i] = btn
    end

    if config.data.sound then
        self:playSound(config.data.sound)
    end

    local cnt = 4
    local delay
    delay = function()
        if cnt > 1 then
            cnt = cnt - 1
            self.pickBtnList_[1]:setTitleText(config.data[1].text .. "(" .. tostring(cnt) .. ")")
            performWithDelay(self.pickBtnList_[1], delay, 1)
        else
            self.pickBtnList_[1]:mClickAction()
        end
    end
    delay()

    -- 需要提示玩家选择
    if config.data.effect then
        -- 手指
        local arrow = ui.newSprite("xs_05.png")
        arrow:setAnchorPoint(cc.p(0.05, 1))
        arrow:setPosition(self.pickBtnList_[1]:getPosition())
        btnParent:addChild(arrow)
        arrow:runAction(cc.RepeatForever:create(
            cc.Sequence:create(
                cc.ScaleTo:create(0.3, 1.2),
                cc.ScaleTo:create(0.3, 1)
            )
        ))

        arrow:runAction(cc.RepeatForever:create(
            cc.Sequence:create(
                cc.DelayTime:create(0.6),
                cc.MoveTo:create(0.2, cc.p(self.pickBtnList_[2]:getPosition())),
                cc.DelayTime:create(0.6),
                cc.MoveTo:create(0.2, cc.p(self.pickBtnList_[1]:getPosition()))
            )
        ))
    end
end

-- 执行延时动作
function TalkLayer:act_delay(config)
    performWithDelay(self, function()
        return self:doMapAction(config.next)
    end, config.data.time)
end

-- 激活主将
function TalkLayer:act_active(config)
    local active = true
    if config.data and config.data.active == false then
        active = false
    end

    if config.data.sync then
        -- 异步
        self:activeHero(config.data.tag, active)
        return self:doMapAction(config.next)
    else
        -- 同步
        self:activeHero(config.data.tag, active, function()
            return self:doMapAction(config.next)
        end)
    end
end

-- 抖动
function TalkLayer:act_shake(config)
    if config.data.type == DEFINE.shake1 or config.data.type == DEFINE.shake2 then
        local pos = {
            cc.p(-10 * Adapter.MinScale, -20 * Adapter.MinScale),
            cc.p(8 * Adapter.MinScale, 16 * Adapter.MinScale),
            cc.p(-8 * Adapter.MinScale, -16 * Adapter.MinScale),
            cc.p(6 * Adapter.MinScale, 12 * Adapter.MinScale),
            cc.p(-6 * Adapter.MinScale, -12 * Adapter.MinScale),
            cc.p(4 * Adapter.MinScale, 8 * Adapter.MinScale),
            cc.p(-4 * Adapter.MinScale, -8 * Adapter.MinScale),
            cc.p(0, 0)
        }

        local delta = 0.06
        local actions = {cc.DelayTime:create(0.1)}

        -- 强烈抖动
        if config.data.type == DEFINE.shake2 then
            for i, v in ipairs(pos) do
                pos[i] = cc.p(v.x * 2, v.y * 2)
            end
        end

        -- 创建动作并执行
        for i, v in ipairs(pos) do
            table.insert(actions, cc.MoveTo:create(delta, pos[i]))
        end
        display.getRunningScene():runAction(cc.Sequence:create(actions))
    else
        dump(string.format("undefined shake type %s", config.data.type), "error")
    end

    return self:doMapAction(config.next)
end

-- 打字机动作
function TalkLayer:act_typer(config)
    if not self._typerLabels then
        self._typerLabels = {}
    end

    local function newLabel(data, next)
        -- 显示文字
        local label = self:getTyperLabel(data)
        -- 开始打字效果
        label:typerLabel(data.text, next)
    end

    local function removeLabel(data, next)
        -- 删除文字
        local label = self._typerLabels[data.tag]
        if not tolua.isnull(label) then
            self._typerLabels[data.tag] = nil
            label:runAction(cc.Sequence:create(
                cc.FadeOut:create(0.8),
                cc.CallFunc:create(function()
                    label:removeFromParent()
                    return next and next()
                end)
            ))
        end
    end

    local tag = config.data.tag
    if tag == "__all__" then
        -- 遍历删除所有文字
        for k in pairs(self._typerLabels) do
            removeLabel({tag = k})
        end
        performWithDelay(self, function()
            return self:doMapAction(config.next)
        end, 0.8)
    elseif tag then
        local text = config.data.text
        if text then
            -- 创建新的文字
            newLabel(config.data, function()
                return self:doMapAction(config.next)
            end)
        else
            -- 删除单个文字
            removeLabel(config.data, function()
                return self:doMapAction(config.next)
            end)
        end
    end
end

-- 创建文字
function TalkLayer:getTyperLabel(data)
    local label = self._typerLabels[data.tag]
    if label then
        self._typerLabels[data.tag] = nil
        label:removeFromParent()
    end
    local label = ui.newLabel{
        text       = data.text,
        size       = data.size,
        color      = ColorList.ccWhite,
        x          = self.clippingSize.width / 2,
        y          = data.y or self.clippingSize.height / 2,
        align      = cc.TEXT_ALIGNMENT_LEFT,
        valign     = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
    }
    -- 获取大小后重设位置
    local labelSize = label:getContentSize()
    if labelSize.width > self.clippingSize.width - 100 then
        labelSize.width = self.clippingSize.width
    end
    label:setContentSize(labelSize)
    label:setAnchorPoint(cc.p(0, 1))
    label:setPositionX(self.clippingSize.width / 2 - labelSize.width / 2)

    -- 实现逐字显示效果
    function label.typerLabel(label, text, callback)
        local len = string.utf8len(text)

        local function _set_text(i)
            if i > len then
                return callback and callback()
            end

            local _str = string.utf8sub(text, 0, i)
            label:setString(_str)
            performWithDelay(self, function()
                return _set_text(i + 1)
            end, 0.1)
        end
        _set_text(1)
    end

    self.typerNode:addChild(label)

    self._typerLabels[data.tag] = label
    return label
end

-- 显示/隐藏对话框
function TalkLayer:act_textBD(config)
    self.textNode:setVisible(config.data.show)
    if config.data.text then
        self.textNode:showText(config.data.text)
    end

    if config.data.sound then
        -- self
        self:playSound(config.data.sound)
    end

    return self:doMapAction(config.next)
end

-- 顶上转圈的东西
function TalkLayer:act_topCircle(config)
    if not config.data.show then
        if self._topCircleNode then
            self._topCircleNode:removeAllChildren()
            self._topCircleNode:setContentSize(0, 0)
            self._topCircleNode:setRotation(0)
        end
    else
        -- 创建节点
        if not self._topCircleNode then
            self._topCircleNode = cc.Node:create()
            self.wrapperNode:addChild(self._topCircleNode, self.params.zOrder.circleNode)
        end

        local data = config.data
        local circleNode = self._topCircleNode

        -- 停止之前的动作
        circleNode:stopAllActions()

        -- 圆心
        circleNode:setPosition(data.pos)

        -- 半径
        circleNode:setContentSize(cc.size(data.radius, 1))
        circleNode:setAnchorPoint(cc.p(1, 0.5))

        -- 旋转的图片
        local sp = ui.newSprite(data.file)
        if sp then
            local _ = data.scale and sp:setScale(data.scale)
            circleNode:addChild(sp)
        else
            error("file not found " .. data.file)
        end

        -- 速度和方向
        circleNode:runAction(cc.RepeatForever:create(
            cc.RotateBy:create(1, data.speed)
        ))
    end
    return self:doMapAction(config.next)
end

function TalkLayer:act_color(config)
    if config.data then
        if config.data.type == "blank" then
            self:setOpacity(150)
            self.curtainNode:setOpacity(0)

            local y = self.clippingNode:getPositionY()
            self.clippingNode:setPositionY(y - (display.cy / Adapter.MinScale)
                + (self.params.viewSize.height / 2))
        elseif config.data.type == "black" then
            self.curtainNode:setOpacity(255)
        end
    end

    self:doMapAction(config.next)
end


function TalkLayer:act_animation(config)
    local heroNode = self.heroes[data.tag]
    if heroNode then
        if config.data.animation and (not heroNode.data.origin) then
            SkeletonAnimation.action({
                skeleton = heroNode.heroNode,
                action   = config.data.animation,
                loop     = true,
            })
        end
    end

    self:doMapAction(config.next)
end


function TalkLayer:act_music(config)
    playGameBackgroundMusic(config.data.file)
    self:doMapAction(config.next)
end


return TalkLayer
