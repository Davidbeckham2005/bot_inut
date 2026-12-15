--[[
    文件名：BattleSkillAction
	描述：技能攻击动作的统一入口
	创建人：luoyibo
	创建时间：2015.05.11
-- ]]

local BattleSkillAction = {}

local RAND_FLASH_ZORDER = 11234
--执行技攻动作
--[[
	params:
        effectPos       技能特效播放位置
		data		动作数据
		attackCallback	攻击回调
		finishCallback	完成回调
        yuanchen        单个远程的特殊效果
        firstAttackCallback 第一次伤害回调
	return:
		NULL
]]
function BattleSkillAction:excute(params)
	local node = BattleData:findNodeByPos(params.data.fromPos)

    --造成的伤害比例
    local damageCount = 0
    local totalCount = table.getn(params.data.affect)

    -- 表示第几次打击
    local dmgTimes = 0
    local BattleFigureLabel = require("ComBattle.BattleFigureLabel")
    local showPerHit = BattleFigureLabel.shouldShowPerHit()
    local showTotalBanner = BattleFigureLabel.shouldShowTotalBanner()
    local deferredFlushed = false
    local function flushTotalDamageOnce()
        if not showTotalBanner or deferredFlushed then return end
        deferredFlushed = true
        BattleFigureLabel.showActionTotalSummary(params.data)
    end

    local affect_handle_func = function(affectData, affectValue)
        damageCount = damageCount + affectValue

        if affectData.hp and affectData.hp < 0 then
            require("ComBattle.BattleFigureNode").aida({posId = affectData.toPos , callback = function( ... )
                require("ComBattle.BattleFigureNode").daiji({posId = affectData.toPos})
            end})
        end

        local hpDelta = affectData.hp and affectData.hp * affectValue

        require("ComBattle.BattleFigureNode").changeAction({
            idx = affectData.toPos,
            hp = hpDelta,
            rp = affectData.rage and affectData.rage * affectValue,
            effect = affectData.effect,
            isView = showPerHit,
        })
    end

    local damage_handle_func = function(value, affect)
        value = tonumber(value) or 0
        if params.firstAttackCallback then
            params.firstAttackCallback()
            params.firstAttackCallback = nil
        end
        flushTotalDamageOnce()

        if affect then
            affect_handle_func(affect, value)
        else
            for i ,v in pairs(params.data.affect) do
                affect_handle_func(v, value)
            end
        end

        --达到1时表示伤害计算结束
        if damageCount - totalCount > 0.01 then
            ui.showFlashView(TR("多次伤害结算！"), 3)
        end
        if totalCount - damageCount < 1e-5 then
            if params.yuanchen then
                require("ComBattle.BattleProcess"):onMoveBack({idx = params.data.fromPos , callback = function( ... )
                end})
            end
            if params.attackCallback then
                local cb = params.attackCallback
                params.attackCallback = nil
            cb()
            end
        end
    end

    local movedBack = false
    local function ensureMoveBack()
        if movedBack then return end
        movedBack = true
        if node and not (tolua and tolua.isnull and tolua.isnull(node)) then
            if node.originalScale then
                node:runAction(cc.ScaleTo:create(0.1, node.originalScale))
            end
        end
        require("ComBattle.BattleProcess"):onMoveBack({idx = params.data.fromPos , callback = function( ... )
            require("ComBattle.BattleFigureNode").daiji({posId = params.data.fromPos})
        end})
    end

    if BattleData.battle and BattleData.battle.layer then
    performWithDelay(BattleData.battle.layer, function()
    ensureMoveBack()
    if params.attackCallback then
    local remPerTarget = totalCount > 0 and math.max(0, (totalCount - damageCount) / totalCount) or 0
    if remPerTarget > 1e-5 then
    damage_handle_func(remPerTarget)
    end
    if params.attackCallback then
    local cb = params.attackCallback
    params.attackCallback = nil
    cb()
    end
    end
    end, 6.0 / math.max(1, BattleData.game.speed or 1))
    end

    -- 获得技能配置
    local skill_config = BattleData:getSkillByPos(params.data.fromPos , params.data.skillId) or require("ComBattle.Config.config_yuandi_qianpai_a")
    -- if params.yuanchen then
    --     if skill_config.excute then
    --         skill_config.excute({from = params.data.fromPos, to = params.data.affect, effectPos = params.effectPos, attackCallback = damage_handle_func})
    --     end
    -- else
    	SkeletonAnimation.action({skeleton = node.figure , action = "nuji" , loop = false ,
    	   	completeListener = function(p)
    	   		ensureMoveBack()
    	   		if params.finishCallback then
    	   			params.finishCallback()
    	   		end
    	   	end,
    	   	eventListener = function(p)
                -- 处理打击点
                local value = bd.checkActionType_daji(p.event.stringValue)
                local attack = bd.checkActionType_attack(p.event.stringValue)
                if value and skill_config.explode then
                    dmgTimes = dmgTimes + 1
                    skill_config.explode({from = params.data.fromPos, to = params.data.affect, dmgTimes = dmgTimes, effectPos = clone(params.effectPos), attackCallback = function()
                        damage_handle_func(value)
                    end})
                -- 播放技能特效
                elseif p.event.stringValue == "effect" then
                    if skill_config.excute then
                        skill_config.excute({from = params.data.fromPos, to = params.data.affect, effectPos = params.effectPos, attackCallback = damage_handle_func})
                    end
                elseif p.event.stringValue == "audio" then
                    if skill_config.audiofunc then
                        skill_config.audiofunc()
                    end
                elseif p.event.stringValue == "end" then
                    ensureMoveBack()
                elseif attack then
                    if skill_config.attack and attack <= totalCount then
                        skill_config.attack({idx = attack , from = params.data.fromPos, to = params.data.affect, effectPos = params.effectPos, attackCallback = function(value , affect)
                            damage_handle_func(value , affect)
                            if attack == totalCount then
                                ensureMoveBack()
                            end
                        end})
                    end
                end
    	   	end
    	})
    --end
end

--技能准备特效
--[[
    params:
        posId   位置
        callback 完成回调
    return:
        NULL
]]
function BattleSkillAction:skillFlash(params)
    --技能特效
    local node = BattleData:findNodeByPos(params.posId)

    bd.audio_playEffect("effect_c_nujichufa.mp3" , false)

    -- 根据品质判断使用的效果
    local effectName = "effect_buff_tongyinujichufa"
    local aniName = "guangshu"
    local effectScale = 1.23 --* bd.AutoScaleX


    -- if params.qualityLv == 5 then
    --     effectName = "effect_ui_chufajingjian"
    --     aniName = "animation"
    --     effectScale = 1 * bd.MinScale
    -- elseif params.qualityLv == 4 then
    --     effectName = "effect_buff_tongyinujichufa_03"
    --     aniName = "animation"
    --     effectScale = 1 * bd.MinScale
    -- end

    --闪光特效
    local flashDone = false
    local function fireFlashCb()
    if flashDone then return end
    flashDone = true
    if params.callback then
    params.callback()
    end
    end
    local effect = bd.addEffect({
        parent = node ,
        effectName = effectName ,
        animation = aniName,
        completeListener = function(p)
        fireFlashCb()
        end,
        eventListener = function(p)
            if (p.event.name == "herosound") then
                -- if (params.sound and not params.isEnemy) or (BattleData.config.params.type == BattleViewType.eGuider) then
                --     playEffect(params.sound)
                -- end
                fireFlashCb()

            end
        end,
        position = cc.p(0, 50),
        endRelease = true,
        scale = effectScale,
        speed = 0.6,
    })

    --背景框
    local effect = bd.addEffect({
        parent = BattleData.battle.layer.uiLayer ,
        effectName = "effect_buff_tongyinujichufa" ,
        position = cc.p(bd.cx , bd.cy),
        animation = "biankuang",
        endRelease = true,
    })
    effect:setScaleX(bd.AutoScaleX)
    effect:setScaleY(bd.AutoScaleY)
end

--手动使用技能前置效果
--[[
	params:
		posId,		当前选择的技能
		callback,	回调
        requestId,  回调id
        data,       战斗数据
	return:
		NULL
]]
function BattleSkillAction:onInputSkillFlash(params)
	--初始化缓存效果
	if not BattleData.stage.skillIndex then
        BattleData.stage.skillIndex = {}
    end
    --插入列表
    table.insert(BattleData.stage.skillIndex , {
        posId = params.posId,
        requestId = params.requestId,
        data = params.data,
        animFinish = false,
    })

    --黑色遮罩层
    self:maskLayerAddView(params.posId)

    --准备特效
    self:skillFlash({posId = params.posId , callback = function( ... )
        local nextStep = true
        for i , v in pairs(BattleData.stage.skillIndex) do
            if v.posId == params.posId then
                v.animFinish = true
                -- self:maskLayerDeleteView(params.posId)
            end
            if v.animFinish == false then
                nextStep = false
            end
        end

        if nextStep then
            if params.callback then
                params.callback()
            end
        end
    end})
end

--人物放技能前的准备动画，在技能展示之前
--[[
    params:
        posId   位置id
        callback 完成回调
        view    是否显示准备阶段
    return:
        NULL
]]
function BattleSkillAction:onAutoSkillFlash(params)
    if params.view then
        --黑色遮罩层
        self:maskLayerAddView(params.posId)
        --准备特效
        self:skillFlash({posId = params.posId , callback = function( ... )
            -- self:maskLayerDeleteView(params.posId)
            if params.callback then
                params.callback()
            end
        end})
    else
        if params.callback then
            params.callback()
        end
    end
end

--添加技能遮罩层
function BattleSkillAction:maskLayerAddView(idx)
    --黑色遮罩层
    local layer = BattleData.battle.layer
    if not layer.maskLayer then
        local maskLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 0))
        maskLayer:setContentSize(cc.size(bd.width , bd.height))
        maskLayer:setOpacity(0)
        layer:addChild(maskLayer , bd.BattleLayerZorder.eMaskLayer)
        layer.maskLayer = maskLayer

        maskLayer:runAction(cc.Sequence:create({
            cc.FadeTo:create(0.5 / BattleData.game.speed , 170),
        }))
    end
    if not BattleData.stage.maskLayerList then
        BattleData.stage.maskLayerList = {}
    end
    table.insert(BattleData.stage.maskLayerList , idx)
end

--去除技能遮罩层
function BattleSkillAction:maskLayerDeleteView(idx)
    if not BattleData.stage.maskLayerList then
        BattleData.stage.maskLayerList = {}
    end
    for i , v in pairs(BattleData.stage.maskLayerList) do
        if v == idx then
            table.remove(BattleData.stage.maskLayerList , i)
            break
        end
    end
    if #BattleData.stage.maskLayerList == 0 then
        local layer = BattleData.battle.layer
        if layer and layer.maskLayer then
            layer.maskLayer:stopAllActions()
            layer.maskLayer:removeAllChildren()

            local tmp = layer.maskLayer
            tmp:runAction(cc.Sequence:create({
                cc.FadeTo:create(0.5 / BattleData.game.speed , 0),
                cc.CallFunc:create(function( ... )
                    tmp:removeFromParent()
                end)
            }))
            --当前已标记为结束，动作执行完成再真正释放
            layer.maskLayer = nil
        end
    end
end

--技能展示中，随机出现闪光点
local function randomFlash(layer)
    --加载资源（避免重复加载 plist）
    if not cc.SpriteFrameCache:getInstance():getSpriteFrame("xingxing_01.png") then
        cc.SpriteFrameCache:getInstance():addSpriteFrames("effect_ui_skill_display.plist" , "effect_ui_skill_display.png")
    end


    local tableFile = {
        "xingxing_01.png",
        "xingxing_02.png",
        "xingxing_03.png",
        "xingxing_04.png",
        "xingxing_05.png",
    }

    local animFrames = {}
    for i , v in pairs(tableFile) do
        local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame(v)
        table.insert(animFrames , frame)
    end

    local pos = {
        cc.p(300*bd.AutoScaleX , 200*bd.AutoScaleY),
        cc.p(500*bd.AutoScaleX , 600*bd.AutoScaleY),
        cc.p(220*bd.AutoScaleX , 440*bd.AutoScaleY),
        cc.p(200*bd.AutoScaleX , 900*bd.AutoScaleY),
        cc.p(400*bd.AutoScaleX , 500*bd.AutoScaleY),
        cc.p(450*bd.AutoScaleX , 700*bd.AutoScaleY),
    }

    local actionList = {}
    for i = 1 , 6 do
        table.insert(actionList , cc.CallFunc:create(function( ... )
            local animation = cc.Animation:createWithSpriteFrames(animFrames, 0.08)
            local sprite = cc.Sprite:createWithSpriteFrameName("xingxing_01.png")
            if layer and sprite then
                layer:addChild(sprite , 100)
                sprite:runAction(cc.Sequence:create({
                    cc.Animate:create(animation),
                    cc.CallFunc:create(function( ... )
                        sprite:removeFromParent()
                        for p , q in pairs(layer.spriteTable) do
                            if q == sprite then
                                table.remove(layer.spriteTable , p)
                                break
                            end
                        end
                    end)
                }))
                sprite:setPosition(pos[(math.random(i , 100) % 6) + 1])
                sprite:setScale(math.random(5,10)/7 * bd.MinScale)
                if not layer.spriteTable then
                    layer.spriteTable = {}
                end
                table.insert(layer.spriteTable , sprite)
            end
        end))
        table.insert(actionList , cc.DelayTime:create(math.random(1,5)/100))
    end

    local action = cc.Sequence:create(actionList)
    action:setTag(RAND_FLASH_ZORDER)
    layer:runAction(action)
end

--环绕运动
--params.reorder        重排序函数
--params.center         中心点（函数）
--params.node           运动节点
--params.time           环绕一周时间
--params.width          椭圆宽度
--params.height         椭圆高度
--params.startTime      开始时间（用于确定起始位置）
--params.callback
local function ellipse( params )
    if not params.node or type(params.center) ~= "function" then
        return
    end

    --返回X坐标
    local function tuoyuanXat(a, t )
        --参数方程
        return -a*math.cos(2*math.pi*t)+a
    end

    --返回Y坐标
    local function tuoyuanYat(b, t )
        --参数方程
        return b*math.sin(2*math.pi*t)
    end

    params.node.ellipseTime = params.startTime or 0
    local function onUpdate( time )
        if not params.node or tolua.isnull(params.node) then
            return
        end
        params.node.ellipseTime = params.node.ellipseTime + time
        if (params.node.ellipseTime >= params.time) then
            params.node.ellipseTime = 0
        else
            local center_x ,center_y  = params.center()

            local x = tuoyuanXat(params.width, params.node.ellipseTime/params.time)
            local y = tuoyuanYat(params.height , params.node.ellipseTime/params.time)
            if (params.reorder) then
                params.reorder(x , y)
            end
            params.node:setPosition(cc.p(center_x - params.width + x ,center_y + y))
        end
        if params.callback then
            if not params.callback(time) then
                params.node:unscheduleUpdate()
            end
        end
    end
    params.node:scheduleUpdateWithPriorityLua(onUpdate, 0)
end

local function circle(node , idx , totalNum, callback)
    local time = 0.4 / BattleData.game.speed

    local function unitTime(t)
        while t > time do
            t = t - time
        end
        while t < 0 do
            t = t + time
        end
        return t
    end

    local total = 0
    ellipse({
        center = function()
            return 0 , bd.cy - 600*bd.AutoScaleY
        end ,
        node = node ,
        time = time ,
        width = 150*bd.AutoScaleX ,
        height = 200*bd.AutoScaleY ,
        startTime = unitTime((idx-1)/totalNum * time + 0),
        callback = function(delta)
            total = total + delta
            if total >= time * 1 then
                if callback then
                    callback()
                end
                return false
            end
            return true
        end
    })
end

--统一的技能展示背景
local function skillFeature_bg_appear(layer)
    layer.display_bg = bd.addEffect({
        effectName = "effect_zitiqieping",
        animation = "disedonghua",
        loop = false,
        parent = layer,
        scale = bd.AutoScaleY,
        --zorder = 2,
        endRelease = false,
        position = cc.p(bd.cx ,bd.cy),
    })
end

local function skillFeature_bg_disappear(layer)
    if layer and not (tolua and tolua.isnull and tolua.isnull(layer)) and
       layer.display_bg and not (tolua and tolua.isnull and tolua.isnull(layer.display_bg)) then
        layer.display_bg:removeFromParent()
        layer.display_bg = nil
    end
end


local function single_node(params)
    local displayNode = cc.Node:create()
local backFired = false
local function fireBackCb()
if backFired then return end
backFired = true
if params.callback then
params.callback()
end
end

    local backNode = bd.addEffect({
        effectName = "effect_zitiqieping",
        animation = "chendi",
        loop = false,
        parent = displayNode,
        scale = bd.MinScale,
        --zorder = 2,
        endRelease = false,
        --position = cc.p(bd.cx ,bd.cy),
        completeListener = function(p)
        fireBackCb()
        end,
        eventListener = function(p)
            if p.event.stringValue == "daji" then
                fireBackCb()
            end
        end,
    })

    -- 遮罩层
    local maskNode = nil
    local clippingNode = cc.ClippingNode:create()
    if _G.__INU_NATIVE_CPP__ and cc.DrawNode and type(cc.DrawNode.create) == "function" then
        -- On Axmol 2.x Native, Spine21Node uses its own ProgramState without ClippingNode's alpha-test discard,
        -- so a Spine stencil writes its full rectangular quad into the stencil buffer. Use exact geometric
        -- DrawNode triangles matching `effect_zitiqieping.skel`'s `zhezhao` + `zhezhao2` bones/keyframes instead.
        maskNode = cc.Node:create()
        maskNode:setScale(bd.MinScale)
        maskNode:setRotation(-10)
        local spd = math.max(1, BattleData.game.speed or 1)
        local function makeSlashWedge(delayT, angleDeg, scaleVal, startX, startY, hitX, hitY, driftX, driftY, endX, endY)
            local dn = cc.DrawNode:create()
            local p1, p2, p3 = cc.p(-275, 0), cc.p(275, -50), cc.p(275, 50)
            local verts = { p1, p2, p3 }
            local drawn = false
            if type(dn.drawTriangle) == "function" then
                drawn = pcall(dn.drawTriangle, dn, p1, p2, p3, cc.c4f(1, 1, 1, 1))
            end
            if not drawn and type(dn.drawSolidPoly) == "function" then
                drawn = pcall(dn.drawSolidPoly, dn, verts, 3, cc.c4f(1, 1, 1, 1))
            end
            if not drawn and type(dn.drawPolygon) == "function" then
                pcall(dn.drawPolygon, dn, verts, 3, cc.c4f(1, 1, 1, 1), 0, cc.c4f(1, 1, 1, 1))
            end
            dn:setVisible(false)
            dn:setRotation(-angleDeg)
            dn:setScale(scaleVal)
            dn:setPosition(startX, startY)
            dn:runAction(cc.Sequence:create({
                cc.DelayTime:create(delayT / spd),
                cc.Show:create(),
                cc.MoveTo:create(0.16 / spd, cc.p(hitX, hitY)),
                cc.MoveTo:create(1.60 / spd, cc.p(driftX, driftY)),
                cc.MoveTo:create(0.24 / spd, cc.p(endX, endY)),
                cc.Hide:create(),
            }))
            return dn
        end
        maskNode:addChild(makeSlashWedge(0.40, 20.75, 2.75, 873, 432, 237, 189, 195, 173, 873, 432))
        maskNode:addChild(makeSlashWedge(0.47, 12.34, 2.90, 1079, 256, 253, 75, 179, 64, 1079, 256))
        maskNode:setTag(90001)
        clippingNode:setStencil(maskNode)
        clippingNode:setRotation(10)
        clippingNode:setAlphaThreshold(1.0)
    else
        maskNode = bd.addEffect({
            effectName = "effect_zitiqieping",
            animation = "zhezhao",
            loop = false,
            --parent = layer,
            scale = bd.MinScale,
            --zorder = 2,
            endRelease = false,
            --position = cc.p(bd.cx ,bd.cy + 130*bd.MinScale),
            rotationZ = -10,
        })
        maskNode:setTag(90001)
        clippingNode:setStencil(maskNode)
        clippingNode:setRotation(10)
        clippingNode:setAlphaThreshold(0.1)
    end
    --clippingNode:setPosition(0* bd.AutoScaleX, 0* bd.AutoScaleY)
    displayNode:addChild(clippingNode)

    local back = bd.addEffect({
        effectName = "effect_zitiqieping",
        animation = "zhezhaobeijing",
        loop = false,
        parent = clippingNode,
        scale = bd.MinScale,
        --zorder = 2,
        endRelease = false,
        --position = cc.p(bd.cx ,bd.cy),
    })

    params.textScale = params.textScale or 1
    local pos = cc.p(800* (params.textScale - 1) * bd.AutoScaleX ,
        170* (params.textScale - 1) *  bd.AutoScaleY)

    local guang = bd.addEffect({
        effectName = "effect_zitiqieping",
        animation = "guangsu",
        loop = false,
        parent = displayNode,
        scale = bd.MinScale * params.textScale,
        --zorder = 2,
        endRelease = false,
        position = pos,
        rotationZ = -5,
    })

    local textNode = bd.addEffect({
        effectName = "effect_zitiqieping_ziti"..(params.posId%6)+1,
        animation = params.left and "ziti2" or "ziti",
        loop = false,
        parent = displayNode,
        scale = bd.MinScale * params.textScale,
        --zorder = 2,
        endRelease = false,
        position = pos,
        rotationZ = -5,
        -- completeListener = function(p)
        --     if params.callback then
        --         params.callback()
        --     end
        -- end,
        singleton = false,
    })
    local node = BattleData:findNodeByPos(params.posId)
    local textFile = bd.getSkillNamePic(node.config.skillId)
    if textFile then
        textNode:setAttachmentTexture("ziti" , "ui/"..textFile..".png")
    end

    return displayNode
end

--多个人物一起展示
local function skillFeature_multi(list , callback)
    -- 屏蔽层
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 0))
    layer:setContentSize(cc.size(bd.width , bd.height))
    BattleData.battle.layer:addChild(layer , bd.BattleLayerZorder.eSkillMask)

    --背景
    skillFeature_bg_appear(layer)
    -- 屏蔽点击事件
    local listenner = ui.registerSwallowTouch({node = layer})
---------------------------------------------------------
    local refreshPosAndScale = function(size , i , skillNode)
        --更新人物位置
        if size == 2 then
            if i == 1 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(850*bd.AutoScaleX , 200*bd.AutoScaleY))
                skillNode:setRotation(25)
            elseif i == 2 then
                skillNode:setScale(0.8)
                skillNode:setPosition(cc.p(850*bd.AutoScaleX , 500*bd.AutoScaleY))
                skillNode:setRotation(0)
            end
        elseif size == 3 then
            if i == 1 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(1000*bd.AutoScaleX , 300*bd.AutoScaleY))
                skillNode:setRotation(5)
            elseif i == 2 then
                skillNode:setScale(0.9)
                skillNode:setPosition(cc.p(120*bd.AutoScaleX , 550*bd.AutoScaleY))
                skillNode:setRotation(220)
            elseif i == 3 then
                skillNode:setScale(0.9)
                skillNode:setPosition(cc.p(120*bd.AutoScaleX , 150*bd.AutoScaleY))
                skillNode:setRotation(180)
            end
        elseif size == 4 then
            if i == 1 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(1000*bd.AutoScaleX , 560*bd.AutoScaleY))
                skillNode:setRotation(-10)
            elseif i == 2 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(1010*bd.AutoScaleX , 130*bd.AutoScaleY))
                skillNode:setRotation(30)
            elseif i == 3 then
                skillNode:setScale(0.9)
                skillNode:setPosition(cc.p(-20*bd.AutoScaleX , 680*bd.AutoScaleY))
                skillNode:setRotation(230)
            elseif i == 4 then
                skillNode:setScale(0.9)
                skillNode:setPosition(cc.p(-50*bd.AutoScaleX , 50*bd.AutoScaleY))
                skillNode:setRotation(160)
            end
        elseif size == 5 then
            if i == 1 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(950*bd.AutoScaleX , 620*bd.AutoScaleY))
                skillNode:setRotation(-18)
            elseif i == 2 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(1010*bd.AutoScaleX , 330*bd.AutoScaleY))
                skillNode:setRotation(10)
            elseif i == 3 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(950*bd.AutoScaleX , 30*bd.AutoScaleY))
                skillNode:setRotation(38)
            elseif i == 4 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(0*bd.AutoScaleX , 670*bd.AutoScaleY))
                skillNode:setRotation(230)
            elseif i == 5 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(0*bd.AutoScaleX , -50*bd.AutoScaleY))
                skillNode:setRotation(150)
            end
        elseif size == 6 then
            if i == 1 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(950*bd.AutoScaleX , 620*bd.AutoScaleY))
                skillNode:setRotation(-18)
            elseif i == 2 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(1010*bd.AutoScaleX , 330*bd.AutoScaleY))
                skillNode:setRotation(10)
            elseif i == 3 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(950*bd.AutoScaleX , 30*bd.AutoScaleY))
                skillNode:setRotation(38)
            elseif i == 4 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(0*bd.AutoScaleX , 670*bd.AutoScaleY))
                skillNode:setRotation(230)
            elseif i == 5 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(-100*bd.AutoScaleX , 320*bd.AutoScaleY))
                skillNode:setRotation(190)
            elseif i == 6 then
                skillNode:setScale(1)
                skillNode:setPosition(cc.p(0*bd.AutoScaleX , -50*bd.AutoScaleY))
                skillNode:setRotation(150)
            end
        end
    end
    local flipList = {
        [2] = {
            [1] = {
                flip = true,
                scale = 1,
            },
            [2] = {
                flip = true,
                scale = 1,
            }
        },
        [3] = {
            [1] = {
                flip = true,
                scale = 0.8,
            },
            [2] = {
                flip = false,
                scale = 0.8,
            },
            [3] = {
                flip = false,
                scale = 0.8,
            },
        },
        [4] = {
            [1] = {
                flip = true,
                scale = 0.7,
            },
            [2] = {
                flip = true,
                scale = 0.7,
            },
            [3] = {
                flip = false,
                scale = 0.6,
            },
            [4] = {
                flip = false,
                scale = 0.6,
            },
        },
        [5] = {
            [1] = {
                flip = true,
                scale = 0.7,
            },
            [2] = {
                flip = true,
                scale = 0.7,
            },
            [3] = {
                flip = true,
                scale = 0.7,
            },
            [4] = {
                flip = false,
                scale = 0.6,
            },
            [5] = {
                flip = false,
                scale = 0.6,
            },
        },
        [6] = {
            [1] = {
                flip = true,
                scale = 0.7,
            },
            [2] = {
                flip = true,
                scale = 0.7,
            },
            [3] = {
                flip = true,
                scale = 0.7,
            },
            [4] = {
                flip = false,
                scale = 0.7,
            },
            [5] = {
                flip = false,
                scale = 0.7,
            },
            [6] = {
                flip = false,
                scale = 0.7,
            },
        },
    }
    --替代人物列表
    local tmpList = {}
    local total = #list
    local actionArray = {}
    local first = true
    for i , v in pairs(list) do
        table.insert(actionArray , cc.CallFunc:create(function( ... )
            local skillNode = single_node({
                posId = v.fromPos ,
                left = not flipList[#list][i].flip,
                textScale = flipList[#list][i].scale,
                callback = function( ... )
                    if first then
                        first = false
                        callback()
                    end
                    total = total - 1
                    if total == 0 then
                        --设置解开屏蔽
                        if listenner and not (tolua and tolua.isnull and tolua.isnull(listenner)) then
                            listenner:setSwallowTouches(false)
                        end

                        --背景消失
                        skillFeature_bg_disappear(layer)

                        if layer and not (tolua and tolua.isnull and tolua.isnull(layer)) then
                            layer:removeFromParent()
                        end
                    end
                end
            })
            layer:addChild(skillNode)
            refreshPosAndScale(#list , i , skillNode)
            table.insert(tmpList , skillNode)
        end))
        table.insert(actionArray , cc.DelayTime:create(0.05/BattleData.game.speed))
    end
    layer:runAction(cc.Sequence:create(actionArray))
end

--单人特写
local function skillFeature_single(posId , callback)
    local node = BattleData:findNodeByPos(posId)
    --屏蔽层
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 0))
    layer:setContentSize(cc.size(bd.width , bd.height))
    BattleData.battle.layer:addChild(layer , bd.BattleLayerZorder.eSkillMask)
    -- 屏蔽点击事件
    local listenner = ui.registerSwallowTouch({node = layer})
    --背景
    skillFeature_bg_appear(layer)

    local node = single_node({
        posId = posId ,
        callback = function( ... )
            --设置解开屏蔽
            if listenner and not (tolua and tolua.isnull and tolua.isnull(listenner)) then
                listenner:setSwallowTouches(false)
            end

            --背景消失
            skillFeature_bg_disappear(layer)

            if layer and not (tolua and tolua.isnull and tolua.isnull(layer)) then
                layer:removeFromParent()
            end

            callback()
        end
    })
    node:setPosition(cc.p(bd.cx , bd.cy))
    layer:addChild(node)


    -- if not cc.FileUtils:getInstance():isFileExist(node.config.figure .. ".event") then
    --     tmpHeroNode:clearEvent()
    --     local defaultEventPath = cc.FileUtils:getInstance():fullPathForFilename("hero_default" .. ".event")
    --     tmpHeroNode:loadEvent(defaultEventPath)
    -- end

    -- SkeletonAnimation.update({skeleton = tmpHeroNode, skin = bd.changeSkin()})
    -- tmpHeroNode:runAction(cc.Sequence:create({
    --     cc.DelayTime:create(0.2 / BattleData.game.speed),
    --     cc.EaseExponentialOut:create(cc.MoveTo:create(0.3 / BattleData.game.speed,cc.p(bd.cx ,200 * bd.AutoScaleY))),
    --     cc.CallFunc:create(function( ... )
    --         randomFlash(layer)
    --         --怒技动作
    --         local moveBack = false
    --         SkeletonAnimation.action({
    --             skeleton = tmpHeroNode ,
    --             action = "nuji" ,
    --             eventListener = function(p)
    --                 -- 播放技能特效
    --                 local value = bd.checkActionType_daji(p.event.stringValue)
    --                 if moveBack == false and (p.event.stringValue == "effect" or value) then
    --                     moveBack = false
    --                     tmpHeroNode:runAction(cc.ScaleTo:create(0.3 / BattleData.game.speed , node.figure:getScale() * node:getScale()))
    --                     tmpHeroNode:runAction(cc.Sequence:create({
    --                         cc.MoveTo:create(0.3 / BattleData.game.speed , bd.BattlePos[node.config.idx]),
    --                         cc.CallFunc:create(function( ... )
    --                             node:setNodeVisible(true)
    --                             layer:removeFromParent()
    --                         end)
    --                     }))
    --                     if layer.spriteTable then
    --                         for i , v in pairs(layer.spriteTable) do
    --                             v:runAction(cc.FadeOut:create(0.3 / BattleData.game.speed))
    --                         end
    --                     end
    --                     layer:stopActionByTag(RAND_FLASH_ZORDER)

    --                     layer:runAction(cc.FadeOut:create(0.3 / BattleData.game.speed))

    --                     --设置解开屏蔽
    --                     listenner:setSwallowTouches(false)

    --                     if callback then
    --                         callback()
    --                     end

    --                     --背景消失
    --                     skillFeature_bg_disappear(layer)
    --                 end
    --             end,
    --         })
    --     end)
    -- }))
end

--技能展示
--[[
    params:
        dataList     当前同时释放技能的数据列表
        callback
    return:
        NULL
]]
function BattleSkillAction:skillFeature(params)
    if not params or not params.dataList or #params.dataList == 0 then
        if params and params.callback then
            params.callback()
        end
        return
    end
    if #params.dataList == 1 then
        --远程单体
        skillFeature_single(params.dataList[1].fromPos , params.callback)
    else
        --多个混合
        skillFeature_multi(params.dataList , params.callback)
    end

    -- 播放技能音效
    for i, d in ipairs(params.dataList) do
        local node = BattleData:findNodeByPos(d.fromPos)
        if node and node.config then
            local sSound = bd.getSkillSoundByHeroId(node.config.heroId)
            bd.audio_playEffect(sSound)
        end
    end
end


--战宠技能展示
--[[
    params:
        data
        callback
    return:
        NULL
]]
function BattleSkillAction:onPetSkillAction(params)
    --屏蔽层
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 0))
    layer:setContentSize(cc.size(bd.width , bd.height))
    BattleData.battle.layer:addChild(layer , bd.BattleLayerZorder.eSkillMask)
    -- self:maskLayerAddView(params.data.action.fromPos)
    -- 屏蔽点击事件
    local listenner = ui.registerSwallowTouch({node = layer})

    --self:petShowOn(params)
    local petOut = function()
        layer:setOpacity(220)
        --skillFeature_bg_appear(layer)
        bd.audio_playEffect("effect_c_nujichufa.mp3" , false)

        local name = bd.getPetModelName(params.data.action.modelID)
        --local toXY = params.data.action.fromPos == bd.BattleTeamPet
        --            and cc.p(1136 / 4 * bd.AutoScaleX, bd.cy)
        --            or cc.p(1136 / 4 * 3 * bd.AutoScaleX, bd.cy)
        local toXY = cc.p(bd.cx , bd.cy)
        local petNode = cc.Node:create()
        petNode:setScale(bd.MinScale * 0.1)
        petNode:setPosition(toXY)
        layer:addChild(petNode)
        petNode:setLocalZOrder(10)

        local tmpHeroNode = cc.Sprite:create(name)
        tmpHeroNode:setScale(2)
        petNode:addChild(tmpHeroNode , 111)

        local petFrontEffect = bd.addEffect({
            effectName = bd.getPetFrontEffect(params.data.action.modelID),
            --animation  = "renwusshenshang",
            loop       = true,
            parent     = petNode,
            endRelease = false,
            scale      = 4,
            position   = cc.p(0, 0),
            zoder      = 112,
            displayOnScene = false,
        })

        petNode:runAction(cc.Sequence:create({
            cc.EaseExponentialOut:create(cc.ScaleTo:create(0.7 / BattleData.game.speed, 0.4 * bd.MinScale)),
            cc.DelayTime:create(1 / BattleData.game.speed),
            cc.CallFunc:create(function( ... )
                --randomFlash(layer)
                --怒技动作
                -- SkeletonAnimation.action({
                --     skeleton = tmpHeroNode ,
                --     action = "nuji" ,
                --     eventListener = function(p)
                --         -- 播放技能特效
                --         if p.event.stringValue == "effect" then
                            --skillFeature_bg_disappear(layer)

                            bd.audio_playEffect("audio/sound_yaowanglaixi.mp3")
                            petNode:runAction(cc.Sequence:create({
                                cc.ScaleTo:create(0.3 / BattleData.game.speed, 0.05 * bd.MinScale),
                                cc.FadeOut:create(0.3 / BattleData.game.speed),
                                cc.CallFunc:create(function( ... )
                                    layer:removeFromParent()
                                    self:petexcute(params)
                                end)
                            }))
                            if layer.spriteTable then
                                for i , v in pairs(layer.spriteTable) do
                                    v:runAction(cc.FadeOut:create(0.3 / BattleData.game.speed))
                                end
                            end
                            layer:stopActionByTag(RAND_FLASH_ZORDER)

                            layer:runAction(cc.FadeOut:create(0.3 / BattleData.game.speed))

                            --设置解开屏蔽
                            listenner:setSwallowTouches(false)
                --         end
                --     end,
                -- })
            end)
        }))
    end
    layer:runAction(cc.Sequence:create(
        cc.DelayTime:create(1 / BattleData.game.speed),
        cc.CallFunc:create(petOut)
    ))
end

--[[
    params:
        data
        callback
    return:
        NULL
]]
function BattleSkillAction:petexcute(params)
    params.data.action.affect = {}

    for i , v in pairs(params.data.action.stateList) do
        v.toPos = v.posId
        v.fromPos = params.data.action.heroSlotID
        table.insert(params.data.action.affect, v)
    end

    --造成的伤害比例
    local damageCount = 0
    local totalCount = table.getn(params.data.action.affect)
    local BattleFigureLabel = require("ComBattle.BattleFigureLabel")
    local showPerHit = BattleFigureLabel.shouldShowPerHit()
    local showTotalBanner = BattleFigureLabel.shouldShowTotalBanner()
    local deferredFlushed = false
    local function flushTotalDamageOnce()
        if not showTotalBanner or deferredFlushed then return end
        deferredFlushed = true
        BattleFigureLabel.showActionTotalSummary(params.data and params.data.action)
    end

    local affect_handle_func = function(affectData, affectValue)
        damageCount = damageCount + affectValue
        if affectData.changeType and affectData.changeValue then
            if affectData.changeType == FightEnum_FightAttr.hp
                or affectData.changeType == FightEnum_FightAttr.dam then--生命
                local hpDelta = affectData.changeValue * affectValue
                --进度条变化
                require("ComBattle.BattleFigureNode").changeAction({
                    idx = affectData.toPos,
                    hp = hpDelta,
                    isView = showPerHit,
                })

                if affectData.changeValue < 0 then
                    require("ComBattle.BattleFigureNode").aida({posId = affectData.toPos , callback = function( ... )
                        require("ComBattle.BattleFigureNode").daiji({posId = affectData.toPos})
                    end})
                end
                return
            elseif affectData.changeType == FightEnum_FightAttr.rp then--怒气
                --进度条变化
                require("ComBattle.BattleFigureNode").changeAction({
                    idx = affectData.toPos,
                    rp = affectData.changeValue * affectValue,
                })
                return
            end
        end
    end

    local damage_handle_func = function(value, affect)
        flushTotalDamageOnce()
        if affect then
            affect_handle_func(affect, value)
        else
            for i ,v in pairs(params.data.action.affect) do
                affect_handle_func(v, value)
            end
        end

        --达到1时表示伤害计算结束
        if math.abs(totalCount - damageCount) < 1e-8 then
            if params.callback then
                params.callback()
            end
        end
    end

    local effectPos = bd.getPetEffectPos(params.data.action.buffID, params.data.action.affect)
    local skillName = bd.getPetSkillEffect(tonumber(params.data.action.modelID))
    if skillName then
        if (not BattleData.game.effectConfig) or (not BattleData.game.effectConfig[skillName]) then
            BattleData:loadEffectRes(skillName)
        end
        local skill_config = BattleData.game.effectConfig and BattleData.game.effectConfig[skillName]
        if skill_config and skill_config.excute then
            skill_config.excute({
                from           = params.data.action.heroSlotID,
                to             = params.data.action.affect,
                effectPos      = effectPos ,
                attackCallback = damage_handle_func,
            })
        else
            dump("找不到对应的战宠技能配置" , skillName)
            if params.callback then
                params.callback()
            end
        end
    else
        dump("找不到对应的战宠技能id" , skillName)
        if params.callback then
            params.callback()
        end
    end
end



function BattleSkillAction:petShowOn(params)
    local heroPos = params.data.action.heroSlotID
    local heroNode = BattleData:findNodeByPos(heroPos)
    local nodeParent = BattleData.battle.layer.plant
    if not bd.BattlePos[heroPos] or not nodeParent or tolua.isnull(nodeParent) then
        return
    end
    local fromXY = clone(bd.BattlePos[heroPos])
    fromXY.x = fromXY.x - 25 * bd.MinScale
    fromXY.y = fromXY.y + 150 * bd.MinScale

    local zorder = 2
    if heroNode then
        zorder = heroNode:getLocalZOrder() + 1
    end

    local rotation = {
        [1]  = {45, 0.6},
        [2]  = {0, 0.6},
        [3]  = {-45, 0.6},
        [4]  = {35, 1},
        [5]  = {0, 1},
        [6]  = {-35, 1},
        [7]  = {140, 0.6},
        [8]  = {180, 0.6},
        [9]  = {-140, 0.6},
        [10] = {160, 1},
        [11] = {180, 1},
        [12] = {-160, 1},
    }
    local rotCfg = rotation[heroPos] or {0, 1}

    bd.addEffect({
        effectName = "effect_ui_chongwuqieping",
        animation  = "chongwujiaoxia",
        loop       = false,
        parent     = nodeParent,
        scale      = bd.MinScale,
        zorder     = zorder,
        speed      = 0.8,
        endRelease = true,
        position3D = fromXY,
        displayOnScene = false,
        completeListener = function()
            if tolua.isnull(nodeParent) then return end
            local node = cc.Node:create()
            node:setPosition3D(fromXY)
            nodeParent:addChild(node, zorder)
            node:setRotation(rotCfg[1])

            -- 光束
            local guangsu = bd.addEffect({
                effectName = "effect_ui_chongwuqieping",
                animation  = "guangsu",
                loop       = false,
                speed      = 0.8,
                parent     = node,
                scale      = bd.MinScale * rotCfg[2],
                endRelease = true,
                position   = cc.p(-15*Adapter.MinScale, 0),
                displayOnScene = false,
            })
            if guangsu then
                guangsu:setAnchorPoint(cc.p(0, 0))
            end
        end,
    })
end

return BattleSkillAction
