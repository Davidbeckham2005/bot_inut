--[[
    文件名：BattleGuider
	描述：战斗模块的新手引导及剧情关卡
	创建人：luoyibo
	创建时间：2015.05.25
-- ]]

--[[
    人物：
        --通过大图直接创建
        [0] = {
            cHP = 2000,当前生命
            mHP = 2000,最大生命
            cRP = 50,当前怒气值
            figureName = "hero_biqiushou",形象
            normalId = {1001001},普攻id
            skillId = {1002001},技能id
            scale = 1,大小（可缺省）
            name = "洛璃",（可缺省）
            quality = 13,品质（可缺省）
        },
        --通过配置的npc
        [0] = {
            config = 1516126,
            scale = 1,（可缺省）
            name = "墨岭",（可缺省）
            quality = 6,（可缺省）
        },
        --通过我方上阵人物
        [0] = {
            formationId = 1,我方阵容1号位
            scale = 1,（可缺省）
            quality = 6,（可缺省）
        },
    切换地图
        map = {
            mapId = "地图名",
            time = 1,切换时长
        }
    位置：
        formation = {
            [1] = 1,1号位站人物id为1的人物
            [2] = 4,
        }
    移动：
        move = {
            from = 1,(位置id)
            to = 2,(位置id)
        }
    出现：
        ain = {
            heroId = 1,(人物id)
            posId = 2,(位置id)
            time = 1,时长
            type = 1,移动类型bd.EntryType
        }
    消失：
        aout = {
            posId = 3,(位置id)
            time = 1,时长
            type = 1,移动类型bd.EntryType
        }
    对话：
        chat = {
            type = 1,(底框样式)ChatPicType
            delay = 1,(持续时间)
            pos = 1,(显示位置ChatPositionType
            content = "213",(内容)
            content1 = "213",(内容)
            sound = "",(音效)男主。不分男女主的，放在sound。
            sound1 = "",女主
        }
    消息：
        message = {
            messageId = 1,(特殊对话id)
        }
    延迟：
        delay = {
            time = 1,(延迟时间)
        }
    战斗：
        fight = {
            fromPos = 1,(出手的位置)
            skillId = 123,(使用的技能id)
            rage = -50,
            affect = {
                {
                    toPos = 1,(受击位置)
                    hp = -200,(生命变化)
                    rage = 23,(怒气变化)
                    effect = 2,(攻击方式，暴击，普通，格挡，闪避)
                }
            }
            dead = {
                1,2,4(死亡位置)
            },
        },
    主动使用技能：
        skill = {
            pos = {2,3},
            skillguide = 1,
            content = "怒气满时，点击头像，即可施放人物技能！",
            sound = "9801.mp3",
        },
    自动战斗：
        autoBattle = true
    自定义特殊效果：
        effect = {
            file = "",(技能名称)
            animation = "",(动画名称)
            pos = 1,(位置)
            loop = true，(是否循环)
            affect = {
                {
                    toPos = 1,(受击位置)
                    hp = -200,(生命变化)
                    rage = 23,(怒气变化)
                    effect = 2,(攻击方式，暴击，普通，格挡，闪避)
                }
            }
            dead = {
                1,2,4(死亡位置)
            },
        }
    切换背景音乐：
        music = {
            file = "adsf.mp3",(音乐名称)
        }
    标准战斗：
        normalBattle = true
    下一关：
        next = true
    屏幕抖动：
        shake = {
            time = 1 次数,
            directionX = 1 幅度X
            directionY = 1 幅度Y
            directionZ = 1 幅度Z
            duration = 1 间隔时间
        }
    播放音效：
        sound = {
            file = "",(特效音)
        }
    引导对话框：
        guiderChat = {
            content = "",    内容
            sound = "",      音效
        }
    镜头动作：
        camera = {
            time = 1,运动时长
            scale = 1,放大比例
            posId = 1,目标位置
            offsetX = 1,x偏移量
            offsetY = 1,y偏移量
            delay = 1,延迟时间
        }
    受伤动作：
        hurt = {
            pos = {1,2,3}
        }
    清除循环特效
        clearEffect = true
]]

local ChatPicType = {
    eType1 = 1,--圆
    eType2 = 2,--尖
}

local ChatPositionType = {
    eLeft = -1,     --左侧
    eRight = 0,     --右侧
    ePos1 = 1,
    ePos2 = 2,
    ePos3 = 3,
    ePos4 = 4,
    ePos5 = 5,
    ePos6 = 6,
    ePos7 = 7,
    ePos8 = 8,
    ePos9 = 9,
    ePos10 = 10,
    ePos11 = 11,
    ePos12 = 12,
    ePos13 = 13,
    ePos14 = 14,
    ePos15 = 15,
    ePosHero = 16,  --主角
}

local BattleGuider = {}

--[[
    params:
        posId   位置
        heroId  人物id
    return:
        node
]]
function BattleGuider:createDisplayNode(params)
    --确定形象
    local figureName = nil
    local chp = nil
    local mhp = nil
    local crage = nil
    local normalId = nil
    local skillId = nil
    local heroId = nil
    local property = nil
    local name = nil
    local mainHero = nil

    local data = BattleData.battle.params.guider or BattleData.battle.params.data
    if not data.hero[params.heroId] then
        ui.showFlashView({text = TR("人物id不正确！") , duration = 3})
        return
    end
    if data.hero[params.heroId].figureName then
        figureName = data.hero[params.heroId].figureName
        chp = data.hero[params.heroId].cHP
        mhp = data.hero[params.heroId].mHP
        crage = data.hero[params.heroId].cRP
        normalId = data.hero[params.heroId].normalId
        skillId = data.hero[params.heroId].skillId
        name = data.hero[params.heroId].name
    elseif data.hero[params.heroId].posId then
        local slotId = data.hero[params.heroId].posId

        --获取玩家阵容
        local slot = bd.getFormationSlot(slotId)
        if not slot then
            ui.showFlashView({text = TR("玩家对应位置上没有人物！")..slotId , duration = 3})
        end

        heroId = slot.HeroModelId
        figureName = bd.getFigureByHeroId(slot.HeroModelId)
        chp = data.hero[params.heroId].cHP
        mhp = data.hero[params.heroId].mHP
        crage = data.hero[params.heroId].cRP
        normalId = data.hero[params.heroId].normalId
        skillId = data.hero[params.heroId].skillId
        name = data.hero[params.heroId].name
    elseif data.hero[params.heroId].config then
        --根据配置读取
        require("Config.BattleNodeGuidenpcRelation")
        local npc = BattleNodeGuidenpcRelation.items[data.hero[params.heroId].config]
        if not npc or npc.heroModelID == 0 then
            ui.showFlashView({text = TR("目标npc不存在！")..params.heroId , duration = 3})
        end

        heroId = npc.heroModelID
        figureName = bd.getFigureByHeroId(npc.heroModelID)
        chp = npc.HP
        mhp = npc.HP
        crage = npc.RP
        normalId = bd.getNAIDByHeroId(npc.heroModelID)
        skillId = bd.getRAIDByHeroId(npc.heroModelID)
        property = npc
        name = data.hero[params.heroId].name
    elseif data.hero[params.heroId].formationId then
        --获取玩家真实数据
        local slotId = data.hero[params.heroId].formationId
        --获取玩家阵容
        local slot = bd.getFormationSlot(slotId)
        if not slot then
            ui.showFlashView({text = TR("玩家对应位置上没有人物！")..slotId , duration = 3})
        end

        if slotId == 1 then
            name = bd.getPlayerName()
        end

        mainHero = true

        heroId = slot.HeroModelId
        figureName = bd.getFigureByHeroId(slot.HeroModelId)
        property = slot.Property
        chp = slot.Property.HP
        mhp = slot.Property.HP
        crage = slot.Property.RP
        normalId = {bd.getNAIDByHeroId(slot.HeroModelId)}
        skillId = {bd.getRAIDByHeroId(slot.HeroModelId)}
    end

    --创建人物
    local node = BattleData:createNode({
        idx = params.posId ,
        figure = figureName,
        cHP = chp,
        mHP = mhp,
        cRage = crage,
        normalId = normalId,
        skillId = skillId,
        mRage = 200,
        scale = data.hero[params.heroId].scale or 1,
        heroId = heroId,
        property = property,
        name = name,
        quality = data.hero[params.heroId].quality,
        progressBar = data.hero[params.heroId].progressBar,
    })
    BattleData.battle.layer.plant:addChild(node)

    --设置主角标示
    node.config.guider_hero = mainHero
    return node
end

function BattleGuider:initValue()
    --需要初始化的人物列表
    local heroFile = {}
    local heroIdList = {}
    for i , v in pairs(BattleData.battle.params.data.hero) do
        if v.figureName then
            --直接加载人物
            bd.addListSingle(heroFile , v.figureName)
            bd.addListSingle(heroIdList , bd.getHeroIdByFigure(v.figureName))
        elseif v.config then
            --根据配置读取
            require("Config.BattleNodeGuidenpcRelation")
            local npc = BattleNodeGuidenpcRelation.items[v.config]
            if not npc or npc.heroModelID == 0 then
                ui.showFlashView({text = TR("目标npc不存在！") , duration = 3})
            end

            local figureName = bd.getFigureByHeroId(npc.heroModelID)
            bd.addListSingle(heroFile , figureName)

            bd.addListSingle(heroIdList , npc.heroModelID)
        elseif v.posId then
            --通过上阵人物
            local slot = bd.getFormationSlot(v.posId)
            if not slot then
                ui.showFlashView({text = TR("玩家对应位置上没有人物！") , duration = 3})
            end

            local figureName = bd.getFigureByHeroId(slot.HeroModelId)
            bd.addListSingle(heroFile , figureName)

            bd.addListSingle(heroIdList , slot.HeroModelId)
        elseif v.formationId then
            --通过上阵人物
            local slot = bd.getFormationSlot(v.formationId)
            if not slot then
                ui.showFlashView({text = TR("玩家对应位置上没有人物！") , duration = 3})
            end

            local figureName = bd.getFigureByHeroId(slot.HeroModelId)
            bd.addListSingle(heroFile , figureName)

            bd.addListSingle(heroIdList , slot.HeroModelId)
        end
    end
    --dump(heroFile)

    --需要初始化的普攻列表
    local skillFile = {}
    for i , v in pairs(BattleData.battle.params.data.hero) do
        if v.figureName or v.posId then
            for p , q in pairs(v.normalId) do
                bd.addListSingle(skillFile , q)
            end
            for p , q in pairs(v.skillId) do
                bd.addListSingle(skillFile , q)
            end
        elseif v.config then
            --根据配置读取
            require("Config.BattleNodeGuidenpcRelation")
            local npc = BattleNodeGuidenpcRelation.items[v.config]
            if not npc then
                ui.showFlashView({text = TR("目标npc不存在！") , duration = 3})
            end

            local normalId = bd.getNAIDByHeroId(npc.heroModelID)
            bd.addListSingle(skillFile , normalId)

            local skillId = bd.getRAIDByHeroId(npc.heroModelID)
            bd.addListSingle(skillFile , skillId)
        elseif v.formationId then
            --获取玩家阵容
            local slot = bd.getFormationSlot(v.formationId)
            if not slot then
                ui.showFlashView({text = TR("玩家对应位置上没有人物！") , duration = 3})
            end

            local normalId = bd.getNAIDByHeroId(slot.HeroModelId)
            bd.addListSingle(skillFile , normalId)

            local skillId = bd.getRAIDByHeroId(slot.HeroModelId)
            bd.addListSingle(skillFile , skillId)
        end
    end
    --dump(skillFile)

    return heroFile , skillFile , heroIdList
end

function BattleGuider:loadRes(spineList , audioList, picList)
    if BattleData.battle.params.data.map then
        --bd.addListSingle(picList , BattleData.battle.params.data.map)
    end
    for i , v in pairs(BattleData.battle.params.data.action) do
        if v.chat then
            if v.chat.sound then
                bd.addListSingle(audioList , v.chat.sound)
            end
            if v.chat.sound1 then
                bd.addListSingle(audioList , v.chat.sound1)
            end
            if v.chat.type == ChatPicType.eType1 then
                bd.addListSingle(picList , "c_252.png")
            elseif v.chat.type == ChatPicType.eType2 then
                bd.addListSingle(picList , "c_253.png")
            end
        elseif v.effect then
            if v.effect.file then
                bd.addListSingle(spineList , v.effect.file)
            end
        elseif v.music then
            if v.music.file then
                --bd.addListSingle(audioList , v.music.file)
            end
        elseif v.sound then
            if v.sound.file then
                bd.addListSingle(audioList , v.sound.file)
            end
        elseif v.guiderChat then
            if v.guiderChat.sound then
                bd.addListSingle(audioList , v.guiderChat.sound)
            end
        elseif v.map then
            if v.map.mapId then
                --bd.addListSingle(picList , v.map.mapId)
            end
        end
    end
end

function BattleGuider:convertGuiderFormation( ... )
    local data = nil
    if BattleData.battle.params.data.guider then
        data = BattleData.battle.params.data
    elseif BattleData.battle.params.guider then
        data = BattleData.battle.params.guider
    end

    for i ,v in pairs(data.formation) do
        self:createDisplayNode({posId = i , heroId = v})
    end
end

function BattleGuider:process()
    if BattleData.game.speed == nil then
        BattleData.game.speed = bd.BattleSpeedOriginal
    end
    BattleData:updateSpeed()
    BattleData.battle.guider_step = 1

    if BattleData.stage.nodeList then
        for i , v in pairs(BattleData.stage.nodeList) do
            v.config.enableTouch = false
        end
    end

    self:onLoop()
end

function BattleGuider:onLoop( ... )
    BattleData.battle.guider_step = BattleData.battle.guider_step or 1
    local data = BattleData.battle.params.guider or BattleData.battle.params.data
    if data.action and data.action[BattleData.battle.guider_step] then
        self:deal(data.action[BattleData.battle.guider_step])
    end
end

function BattleGuider:stepOver( ... )
    BattleData.battle.guider_step = BattleData.battle.guider_step or 1
    BattleData.battle.guider_step = BattleData.battle.guider_step + 1
    local data = BattleData.battle.params.guider or BattleData.battle.params.data
    if data.action[BattleData.battle.guider_step] then
        self:onLoop()
    else
        self:finish(true)
    end
end

function BattleGuider:finish(result)
    --ui.showFlashView({parent = BattleData.battle.layer , text = TR("剧情结束") , duration = 3})

    if BattleData.battle.params.data.guider then
        --清理缓存
        -- if IPlatform:getInstance():isLowMemory() then
        --     cc.Director:getInstance():purgeCachedData()
        -- end

        if BattleData.battle.params.callback then
            BattleData.battle.params.callback({
                layer = BattleData.battle.layer ,
                result = result ,
                data = nil,
            })
        end
    elseif BattleData.battle.params.guider then
        --这种不会再这里执行
    end
end

function BattleGuider:deal(data)
    dump(data)
    if BattleData.stage.nodeList then
        for i , v in pairs(BattleData.stage.nodeList) do
            v:refreshTouchEnable()
        end
    end

    local callback = function( ... )
        self:stepOver()
    end
    if data.move then
        if BattleData:findNodeByPos(data.move.to) then
            ui.showFlashView({text = TR("目标位置已存在人物！") , duration = 3})
            return
        end

        local node = BattleData:findNodeByPos(data.move.from)
        if node then
            BattleData:setNodeByPos(data.move.to , node)
            BattleData:setNodeByPos(data.move.from , nil)
            node:runAction(cc.Sequence:create({
                mq.TrackAction:create(data.move.time , bd.BattlePos[data.move.to]),
                --cc.CallFunc:create(callback)
            }))
            if callback then
                callback()
            end
        else
            ui.showFlashView({text = TR("目标不存在") , duration = 3})
        end
    elseif data.fight then
        self:actionFight({data = data.fight , callback = callback})
    elseif data.chat then
        self:actionChat({data = data.chat , callback = callback})
    elseif data.message then
        self:actionMessage({data = data.message , callback = callback})
    elseif data.delay then
        self:actionDelayTime({data = data.delay.time , callback = callback})
    elseif data.ain then
        if BattleData:findNodeByPos(data.ain.posId) then
            ui.showFlashView({text = TR("当前位置已存在人物") , duration = 3})
            callback()
            return
        end

        local node = self:createDisplayNode({posId = data.ain.posId , heroId = data.ain.heroId})
        BattleData.battle.layer:displayFigure(node)
        node.config.enableTouch = false

        require("ComBattle.BattleFigureEntry").exec[data.ain.type]({
            isOut = false,
            node = node,
            time = data.ain.time,
        })

        callback()
    elseif data.aout then
        local node = BattleData:findNodeByPos(data.aout.posId)
        if node then
            require("ComBattle.BattleFigureEntry").exec[data.aout.type]({
                isOut = true,
                node = node,
                time = data.aout.time,
                callback = function( ... )
                    node:removeFromParent()
                end
            })
            --数据置空
            BattleData:setNodeByPos(data.aout.posId , nil)

            callback()
        else
            ui.showFlashView({text = TR("目标位置上没有人物！") , duration = 3})
        end
    elseif data.effect then
        if data.effect.file == "effect_ui_bianshen" then
            --GuideMgr:saveGuideStep(GuideMgr.RecordFirst, 20, nil, true)
        end
        local effect = bd.addEffect({
            effectName = data.effect.file,
            animation = data.effect.animation,
            loop = data.effect.loop,
            parent = BattleData.battle.layer.plant,
            scale = (data.effect.scale or 1) * bd.MinScale,
            position = bd.getBattlePos(data.effect.pos),
            zorder = 100,
            completeListener = function(trackIndex, loopCount)
                if data.effect.file == "effect_ui_bianshen" then
                    --GuideMgr:saveGuideStep(GuideMgr.RecordFirst, 30, nil, true)
                end
                if data.effect.affect then
                    for i , v in pairs(data.effect.affect) do
                        local node = BattleData:findNodeByPos(v.toPos)
                        if not node then
                            ui.showFlashView({text = TR("目标位置上没有人物！") , duration = 3})
                        end

                        require("ComBattle.BattleFigureNode").changeAction({
                            idx = v.toPos,
                            hp = v.hp,
                            rp = v.rage,
                            effect = v.effect
                        })
                        if v.hp < 0 then
                            require("ComBattle.BattleFigureNode").aida({posId = node.config.idx , callback = function( ... )
                                require("ComBattle.BattleFigureNode").daiji({posId = node.config.idx})
                            end})
                        end
                    end
                end
                if data.effect.dead then
                    for i , v in pairs(data.effect.dead) do
                        local tmpNode = BattleData:findNodeByPos(v)
                        require("ComBattle.BattleFigureNode").dead({posId = v , callback = function( ... )
                            tmpNode:removeFromParent()
                        end})
                        BattleData:setNodeByPos(v , nil)
                    end
                end
            end,
        })
        if data.effect.loop then
            BattleData.battle.layer.guider_effectList = BattleData.battle.layer.guider_effectList or {}
            table.insert(BattleData.battle.layer.guider_effectList , effect)
        end
        if callback then
            callback()
        end
    elseif data.clearEffect then
        if BattleData.battle.layer.guider_effectList then
            for i , v in pairs(BattleData.battle.layer.guider_effectList) do
                v:removeFromParent()
            end
        end
        if callback then
            callback()
        end
    elseif data.autoBattle then
        self:autoBattle(callback)
    elseif data.skill then
        self:actionSkill({data = data.skill , callback = callback})
    elseif data.music then
        --切换背景音乐
        bd.audio_playMusic(data.music.file , true)
        callback()
    elseif data.sound then
        --播放音效
        bd.audio_playEffect(data.sound.file)
        callback()
    elseif data.normalBattle then
        self:normalBattle(callback)
    elseif data.next then
        BattleData.battle.layer:guider_start(callback)
    elseif data.shake then
        bd.shakeTimes({node = cc.Camera:getDefaultCamera(),
            time = data.shake.time,
            direction = cc.vec3(data.shake.directionX , data.shake.directionY , data.shake.directionZ),
            duration = data.shake.duration,
        })

        callback()
    elseif data.map then
        BattleData.battle.params.mapId = data.map.mapId
        require("ComBattle.BattleMap"):createMap(data.map.time , callback)
    elseif data.camera then
        self:cameraAction({data = data.camera , callback = callback})
    elseif data.hurt then
        self:hurtAction({data = data.hurt , callback = callback})
    elseif data.animationFinish then
        self:animationFinish({callback = callback})
    end
end

--[[
    params:
        data
        callback
    return:
        NULL
]]
function BattleGuider:actionChat(params)
    --对话根节点
    local chat = cc.Node:create()
    local chatDelay = tonumber(params.data and params.data.delay) or 2.0
    chat:runAction(cc.Sequence:create({
        cc.DelayTime:create(chatDelay),
        cc.CallFunc:create(function( ... )
            if chat and not (tolua and tolua.isnull and tolua.isnull(chat)) then
                chat:removeFromParent()
            end
            chat = nil
        end)
    }))

    if NetworkResData:moduleIsOpenInServer(ModuleSub.eDubbing) then 
        if params.data.sound and not params.data.sound1 then
            chat.soundId = bd.audio_playEffect(params.data.sound)
        elseif params.data.sound1 and not params.data.sound then
            chat.soundId = bd.audio_playEffect(params.data.sound1)
        elseif params.data.sound and params.data.sound1 then
            chat.soundId = bd.audio_playEffect(bd.getPlayerSex() and params.data.sound or params.data.sound1)
        end
    end

    local chatContent = nil
    if params.data.content and not params.data.content1 then
        chatContent = params.data.content
    elseif params.data.content1 and not params.data.content then
        chatContent = params.data.content1
    else
        chatContent = (bd.getPlayerSex() and params.data.content or params.data.content1)
    end

    ui.registerSwallowTouch({
        node = chat ,
        swallowTouch = true,
        beganEvent = function(touch, event)
            if not chat or (tolua and tolua.isnull and tolua.isnull(chat)) then
                return false
            end
            if chat.soundId then
                bd.audio_stopEffect(chat.soundId)
                chat.soundId = nil
            end
            local curChat = chat
            chat = nil
            curChat:stopAllActions()
            curChat:removeFromParent()
            local dNode = BattleData.battle and BattleData.battle.layer and BattleData.battle.layer.delayNode
            if dNode and not (tolua and tolua.isnull and tolua.isnull(dNode)) then
                local callback = dNode.callback
                dNode.callback = nil
                BattleData.battle.layer.delayNode = nil
                dNode:stopAllActions()
                dNode:removeFromParent()
                if callback then
                    callback()
                end
            end
            return true
        end
    })

    local offScale = 1.5
    if params.data.type == ChatPicType.eType1 then
        local bg = cc.Sprite:create("c_252.png")
        chat:addChild(bg)
        chat.bg = bg
        if (params.data.pos == ChatPositionType.eRight) or
            (params.data.pos == ChatPositionType.ePos7) or
            (params.data.pos == ChatPositionType.ePos8) or
            (params.data.pos == ChatPositionType.ePos9) or
            (params.data.pos == ChatPositionType.ePos10) or
            (params.data.pos == ChatPositionType.ePos11) or
            (params.data.pos == ChatPositionType.ePos12) then
            bg:setRotationSkewY(180)
        end
        --文字
        local label = bd.createLabel({
            text = chatContent,
            size = (19 * offScale),
            x = 0,
            y = 15,
            font = _FONT_PANGWA,
            align = cc.TEXT_ALIGNMENT_LEFT,
            valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
            color = cc.c3b(0,0,0),
            --needShadow = true,
            --outlineColor = cc.c3b(0, 0, 0),
            dimensions = cc.size(190 * offScale,0)
        })
        label:setScale(1/offScale)
        chat:addChild(label)
    elseif params.data.type == ChatPicType.eType2 then
        local bg = cc.Sprite:create("c_253.png")
        chat:addChild(bg)
        chat.bg = bg
        if (params.data.pos == ChatPositionType.eLeft) or
            (params.data.pos == ChatPositionType.ePos1) or
            (params.data.pos == ChatPositionType.ePos2) or
            (params.data.pos == ChatPositionType.ePos3) or
            (params.data.pos == ChatPositionType.ePos4) or
            (params.data.pos == ChatPositionType.ePos5) or
            (params.data.pos == ChatPositionType.ePos6) or
            (params.data.pos == ChatPositionType.ePos13) or
            (params.data.pos == ChatPositionType.ePos14) or
            (params.data.pos == ChatPositionType.ePos15) then
            bg:setRotationSkewY(180)
        end
        --文字
        local label = bd.createLabel({
            text = chatContent,
            size = (19 * offScale),
            x = 0,
            y = 0,
            font = _FONT_PANGWA,
            align = cc.TEXT_ALIGNMENT_LEFT,
            valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
            color = cc.c3b(0,0,0),
            --needShadow = true,
            --outlineColor = cc.c3b(0, 0, 0),
            dimensions = cc.size(180 * offScale,0)
        })
        label:setScale(1/offScale)
        chat:addChild(label)
    end

    local addNodeChatLabel = function(posId , node , chat)
        local fix = nil
        local p = nil
        if (posId == ChatPositionType.ePos1) or
            (posId == ChatPositionType.ePos2) or
            (posId == ChatPositionType.ePos3) or
            (posId == ChatPositionType.ePos4) or
            (posId == ChatPositionType.ePos5) or
            (posId == ChatPositionType.ePos6) or
            (posId == ChatPositionType.ePos13) or
            (posId == ChatPositionType.ePos14) or
            (posId == ChatPositionType.ePos15) then
            --偏右
            fix = cc.p(120 * bd.MinScale, 50 * bd.MinScale)
            p = cc.p(0 , 100 *bd.MinScale * node.config.scale)
        else
            --偏左
            fix = cc.p(-100 * bd.MinScale, 50 * bd.MinScale)
            p = cc.p(0 , 100 *bd.MinScale * node.config.scale)
        end

        node.followNode:addChild(chat , bd.FollowNodeZorder.eChat)
        chat:setVisible(node.followNode.visible ~= false)
        chat:setScale(bd.MinScale * 0.2)
        chat:setPosition(cc.p(p.x , p.y))
        chat:runAction(cc.ScaleTo:create(0.2, bd.MinScale))
        chat:runAction(cc.Sequence:create({
            cc.MoveBy:create(0.2, cc.p(fix.x , fix.y)),
        }))
    end

    --设置位置
    if params.data.pos == ChatPositionType.eLeft then
        local fix = cc.p(-100 * bd.MinScale , 0)
        --左侧
        chat:setScale(bd.MinScale * 0.2)
        chat:setPosition(cc.p(120*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        BattleData.battle.layer.plant:addChild(chat , bd.PlantLayerZorder.eChatNode)
        if params.data.type == ChatPicType.eType4 then
            chat:setPosition(cc.p(200*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        elseif params.data.type == ChatPicType.eType3 then
            chat:setPosition(cc.p(150*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        end
        chat:runAction(cc.ScaleTo:create(0.2, bd.MinScale))
        chat:runAction(cc.Sequence:create({
            cc.MoveBy:create(0.2, cc.p(- fix.x , fix.y)),
        }))
    elseif params.data.pos == ChatPositionType.eRight then
        --右侧
        local fix = cc.p(100 * bd.MinScale , 0)

        chat:setScale(bd.MinScale * 0.2)
        chat:setPosition(cc.p(bd.width - 120*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        BattleData.battle.layer.plant:addChild(chat , bd.PlantLayerZorder.eChatNode)
        if params.data.type == ChatPicType.eType4 then
            chat:setPosition(cc.p(bd.width - 200*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        elseif params.data.type == ChatPicType.eType3 then
            chat:setPosition(cc.p(bd.width - 150*bd.MinScale + fix.x , bd.cy + 100 *bd.MinScale))
        end
        chat:runAction(cc.ScaleTo:create(0.2, bd.MinScale))
        chat:runAction(cc.Sequence:create({
            cc.MoveBy:create(0.2, cc.p(- fix.x , fix.y)),
        }))
    elseif params.data.pos == ChatPositionType.ePosHero then
        --玩家的主角
        local fix = cc.p(0 , -100 * bd.MinScale)

        local slot = bd.getFormationSlot(1)
        if slot then
            for i , v in pairs(BattleData.stage.nodeList) do
                --模型id和主角相同
                if v.config.heroId == slot.HeroModelId then
                    addNodeChatLabel(i , v , chat)
                    break
                end
            end
        end
    else
        --对应位置
        local node = BattleData:findNodeByPos(params.data.pos)
        if node then
            addNodeChatLabel(params.data.pos , node , chat)
        else
            ui.showFlashView({text = TR("目标位置上没有人物！") , duration = 3})
            if params.callback then
                params.callback()
            end
            return
        end
    end

    if params.callback then
        params.callback()
    end
end

--[[
    params:
        data
        callback
        viewSkill
        yuanchen    远程特殊处理
        view        释放显示准备阶段
    return:
        NULL
]]
function BattleGuider:actionFight(params)
    if params.view == nil then
        params.view = true
    end

    local BattleProcess = require("ComBattle.BattleProcess")
    local node = BattleData:findNodeByPos(params.data.fromPos)
    if not node then
        ui.showFlashView({parent = BattleData.battle.layer , text = TR("攻击者不存在") , duration = 3})
        return
    end

    local fightData = clone(params.data)
    --根据技能id判断是技能还是普攻
    local value = 0
    if params.data.skillId == "pugong" then
        fightData.skillId = (type(node.config.normalId) == "table") and node.config.normalId[1] or node.config.normalId
        value = 1
    elseif params.data.skillId == "nuji" then
        fightData.skillId = (type(node.config.skillId) == "table") and node.config.skillId[1] or node.config.skillId
        value = 2
    else
        if type(node.config.normalId) == "table" then
            for i , v in pairs(node.config.normalId) do
                if v == params.data.skillId then
                    value = 1
                end
            end
        else
            if params.data.skillId == node.config.normalId then
                value = 1
            end
        end

        if type(node.config.skillId) == "table" then
            for i , v in pairs(node.config.skillId) do
                if v == params.data.skillId then
                    value = 2
                end
            end
        else
            if params.data.skillId == node.config.skillId then
                value = 2
            end
        end
    end

    --更新伤害效果
    for i , v in pairs(params.data.affect) do
        if v.effect == 0 then
            --暴击
            v.effect = bd.BattleEffectType.eBaoJi
        elseif v.effect == 1 then
            --闪避
            v.effect = bd.BattleEffectType.eShanBi
        elseif v.effect == 2 then
            --格挡
            v.effect = bd.BattleEffectType.eGeDang
        elseif v.effect == 3 then
            --普通
            v.effect = bd.BattleEffectType.eNormal
        end
    end

    if value == 1 then
        require("ComBattle.BattleFigureNode").changeAction({
            idx = node.config.idx,
            hp = params.data.hp,
            rp = params.data.rage,
        })
        BattleProcess:onMoveTo({data = fightData, callback = function( effectPos )
            require("ComBattle.BattleAttackAction"):excute({
                effectPos = effectPos,
                data = fightData,
                attackCallback = function( ... )
                    if params.data.dead then
                        for i , v in pairs(params.data.dead) do
                            local tmpNode = BattleData:findNodeByPos(v)
                            require("ComBattle.BattleFigureNode").dead({posId = v , callback = function( ... )
                                tmpNode:removeFromParent()
                            end})
                        end
                    end
                    if params.data.dead then
                        for i , v in pairs(params.data.dead) do
                            BattleData:setNodeByPos(v , nil)
                        end
                    end
                    if not params.data.finishNow and params.callback then
                        --关闭背景
                        require("ComBattle.BattleSkillAction"):maskLayerDeleteView(params.data.fromPos)
                        params.callback()
                    end
                end,
                finishCallback = function( ... )
                    --必须在回调前，不然有可能打断动作
                    --require("ComBattle.BattleFigureNode").daiji({posId = params.data.fromPos})
                end
            })
        end})
    elseif value == 2 then
        require("ComBattle.BattleFigureNode").changeAction({
            idx = node.config.idx,
            hp = params.data.hp,
            rp = params.data.rage,
        })
        require("ComBattle.BattleSkillAction"):onAutoSkillFlash({posId = params.data.fromPos, view = params.view, callback = function()
            BattleProcess:onMoveTo({data = fightData, callback = function( effectPos )
                require("ComBattle.BattleSkillAction"):excute({
                    effectPos = effectPos,
                    data = fightData,
                    yuanchen = params.yuanchen,
                    attackCallback = function( ... )
                        if params.data.dead then
                            for i , v in pairs(params.data.dead) do
                                local tmpNode = BattleData:findNodeByPos(v)
                                require("ComBattle.BattleFigureNode").dead({posId = v , callback = function( ... )
                                    if tmpNode and not (tolua and tolua.isnull and tolua.isnull(tmpNode)) then
                                        tmpNode:removeFromParent()
                                    end
                                end})
                            end
                        end
                        if params.data.dead then
                            for i , v in pairs(params.data.dead) do
                                BattleData:setNodeByPos(v , nil)
                            end
                        end
                        --关闭背景
                        require("ComBattle.BattleSkillAction"):maskLayerDeleteView(params.data.fromPos)
                        if not params.data.finishNow and params.callback then
                            params.callback()
                        end
                    end,
                    finishCallback = function( ... )
                        --必须在回调前，不然有可能打断动作
                        --require("ComBattle.BattleFigureNode").daiji({posId = params.data.fromPos})
                    end
                })
            end})
        end})
    else
        ui.showFlashView({text = TR("请检查当前技能是否在人物中配置！") , duration = 3})
    end

    if params.data.finishNow and params.callback then
        params.callback()
    end
end

function BattleGuider:autoBattle(callback)
    local figurePic = {}
    --开始转化格式
    require("CSCommon.ServerInterface")

    require("CSCommon.NewObject")
    local Hero = require("CSCommon.Hero")
    local mHeros = newObject(Hero, 12)
    --将我方队员加入列表
    for i = 1 , 12 do
        local v = BattleData:findNodeByPos(i)
        if v and v.config.property then
            mHeros[i]:setHP(v.config.cHP or 0)
            mHeros[i]:setHPTotal(v.config.property.HP or 0)
            mHeros[i]:setAP(v.config.property.AP or 0)
            mHeros[i]:setDEF(v.config.property.DEF or 0)
            mHeros[i]:setRP(v.config.cRage or 0)

            mHeros[i]:setHIT((v.config.property.HIT or 0)/100)
            mHeros[i]:setDOD((v.config.property.DOD or 0)/100)
            mHeros[i]:setCRI((v.config.property.CRI or 0)/100)
            mHeros[i]:setTEN((v.config.property.TEN or 0)/100)
            mHeros[i]:setBLO((v.config.property.BLO or 0)/100)
            mHeros[i]:setBOG((v.config.property.BOG or 0)/100)
            mHeros[i]:setCRID((v.config.property.CRID or 0)/100)
            mHeros[i]:setTEND((v.config.property.TEND or 0)/100)

            figurePic[i] = v.config.figure

            mHeros[i]:setHeroID( v.config.heroId )
            if type(v.config.skillId) == "table" then
                mHeros[i]:setRAID( v.config.skillId[1])
                v.config.skillId = v.config.skillId[1]
            else
                mHeros[i]:setRAID( v.config.skillId)
            end
            if type(v.config.normalId) == "table" then
                mHeros[i]:setNAID(v.config.normalId[1])
                v.config.normalId = v.config.normalId[1]
            else
                mHeros[i]:setNAID(v.config.normalId)
            end

            local buffList = self:getHeroBuffList({heroId = v.config.property.heroModelID , step = v.config.property.step or 0})
            --主角不死
            if v.config.guider_hero then
                if buffList then
                    buffList = buffList..",10000000"
                else
                    buffList = "10000000"
                end
            end
            mHeros[i].talBuffList = buffList

            mHeros[i].mCurrentFightAttributes.dam = v.config.property.DAM or 0 --伤害值
            --mHeros[i].mCurrentFightAttributes.apr = v.config.property.APR/10000 --攻击加成%
            --mHeros[i].mCurrentFightAttributes.hpr = v.config.property.HPR/10000 --生命加成%
            --mHeros[i].mCurrentFightAttributes.defr = v.config.property.DEFR/10000 --防御加成%
            mHeros[i].mCurrentFightAttributes.cp = v.config.property.CP or 0 --治疗值
            mHeros[i].mCurrentFightAttributes.bcp = v.config.property.BCP or 0 --被治疗值
            mHeros[i].mCurrentFightAttributes.cpr = (v.config.property.CPR or 0)/10000 --治疗率%
            mHeros[i].mCurrentFightAttributes.bcpr = (v.config.property.BCPR or 0)/10000 --被治疗率%
            mHeros[i].mCurrentFightAttributes.damadd = v.config.property.DAMADD or 0 --伤害加成
            mHeros[i].mCurrentFightAttributes.damcut = v.config.property.DAMCUT or 0 --伤害减免
            mHeros[i].mCurrentFightAttributes.damaddr = (v.config.property.DAMADDR or 0)/10000 --伤害加成%
            mHeros[i].mCurrentFightAttributes.damcutr = (v.config.property.DAMCUTR or 0)/10000 --伤害减免%
        else
            mHeros[i] = nil
        end
    end

    local teamData = {
        friendsData = { --友方数据
            fsp = 1, --先攻值
            fap = 1, --战力值
        },
        enemyData = { --敌方数据
            fsp = 1, --先攻值
            fap = 1, --战力值
        },
    }

    BattleData.battle.data = {
        [1] = {
            heros = mHeros ,
            randNums = math.random(1,10000) ,
            figurePic = figurePic ,
            teamData = teamData ,
            isPvP = false,
        }
    }

    --初始化逻辑
    require("ComBattle.BattleProcess"):init({
        data = BattleData:getCurrentStage(),
        callback = function( ... )
            --更新速度
            BattleData:updateSpeed()
            --初始化按键
            BattleData.battle.layer:initTouchLayer()
            --创建UI
            BattleData.battle.layer:createUI()
            --开始逻辑循环
            require("ComBattle.BattleProcess"):onCoreLoop()

            BattleData.battle.guider_BattleCallback = function()
                if BattleData.stage.BattleFinishValue.value then
                    callback()
                else
                    self:finish(false)
                end
            end
        end
    })
end

function BattleGuider:normalBattle(callback)
    --更新速度
    BattleData:updateSpeed()
    --创建UI
    BattleData.battle.layer:createUI()
    require("ComBattle.BattleProcess"):onCoreLoop()

    for i , v in pairs(BattleData.stage.nodeList) do
        v:refreshTouchEnable()
    end

    BattleData.battle.guider_BattleCallback = callback
end

--获取buff信息
--[[
    params:
        heroId  模型id
        step    进阶数
    return:
        NULL
]]
function BattleGuider:getHeroBuffList(params)
    require("Config.HeroTalRelation")
    require("Config.TalModel")
    local value = HeroTalRelation.items[params.heroId]
    if value and value[params.step] then
        return TalModel.items[value[params.step].TALModelID].buffList
    end
    return nil
end

--[[
    params:
        data        时长
        callback    回调
    return:
        NULL
]]
function BattleGuider:actionDelayTime(params)
    local dNode = BattleData.battle.layer.delayNode
    if not dNode or (tolua and tolua.isnull and tolua.isnull(dNode)) then
        dNode = cc.Layer:create()
        BattleData.battle.layer:addChild(dNode)
        BattleData.battle.layer.delayNode = dNode
    else
        dNode:stopAllActions()
    end

    dNode.callback = params.callback

    dNode:runAction(cc.Sequence:create({
        cc.DelayTime:create(tonumber(params.data) or 0),
        cc.CallFunc:create(function( ... )
            local cur = BattleData.battle and BattleData.battle.layer and BattleData.battle.layer.delayNode
            if not cur or cur ~= dNode then
                return
            end
            local callback = cur.callback
            cur.callback = nil
            BattleData.battle.layer.delayNode = nil
            if not (tolua and tolua.isnull and tolua.isnull(cur)) then
                cur:removeFromParent()
            end
            if callback then
                callback()
            end
        end)
    }))
end

function BattleGuider:guiderChatAction(content , sound)
    if sound then
        --播放音效
        bd.audio_playEffect(sound)
    end

    --遮罩层
    local maskLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 128))
    maskLayer:setContentSize(cc.size(bd.width , bd.height))
    BattleData.battle.layer:addChild(maskLayer , bd.BattleLayerZorder.eGuiderChat)

    if content then
        -- 云母
        local girlEffect = bd.addEffect{
            parent     = maskLayer,
            effectName = "ui_yunmuzhengmian",
            position   = cc.p(bd.cx + 150 * bd.MinScale, bd.cy - 200 * bd.MinScale),
            loop       = true,
            scale  = bd.MinScale,
        }

        --底层图
        local spriteBg = cc.Sprite:create("guide_3.png")
        maskLayer:addChild(spriteBg)
        spriteBg:setScale(bd.MinScale)
        spriteBg:setPosition(cc.p(bd.cx - 50 * bd.MinScale , bd.cy - 0 * bd.MinScale))

        -- 指引文字
        local contentLabel = bd.createLabel{
            text = content,
            font = _FONT_PANGWA,
            size = 25,
            color = ColorList.ccBlack,
            align = cc.TEXT_ALIGNMENT_LEFT,
            valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
            dimensions = cc.size(250, 0)
        }
        maskLayer:addChild(contentLabel)
        contentLabel:setPosition(cc.p(bd.cx - 50 * bd.MinScale , bd.cy - 0 * bd.MinScale))
        contentLabel:setScale(bd.MinScale)
    end
    return maskLayer
end

function BattleGuider:cameraAction(params)
    local scene = BattleData.battle.layer
    --缩放
    scene:runAction(cc.EaseSineOut:create(cc.ScaleTo:create(params.data.time , params.data.scale)))

    params.data.offsetX = params.data.offsetX or 0
    params.data.offsetY = params.data.offsetY or 0

    local function moveRandom(pos)
        --随机移动
        local tmpRandAcion = {}
        for i = 1 , 10 do
            table.insert(tmpRandAcion , cc.EaseSineInOut:create(cc.MoveTo:create(2 ,
                cc.p(pos.x + math.random(-10,10) * bd.AutoScaleX , pos.y + math.random(-10,10)* bd.AutoScaleY))))
        end

        if scene.rand_action then
            scene:stopAction(scene.rand_action)
        end
        scene.rand_action = cc.RepeatForever:create(cc.Sequence:create(tmpRandAcion))
        scene:runAction(scene.rand_action)
    end

    --位移
    if params.data.posId then
        local nodePos = cc.p(bd.BattlePos[params.data.posId].x , bd.BattlePos[params.data.posId].y)
        nodePos.y = nodePos.y + 150 *bd.MinScale
        if params.data.offsetY then
            nodePos.y = nodePos.y + params.data.offsetY * bd.AutoScaleY
        end
        if params.data.offsetX then
            nodePos.x = nodePos.x + params.data.offsetX * bd.AutoScaleX
        end

        local scale = params.data.scale
        --根据屏幕缩放比例决定的最大移动范围
        local rectView = {x = 0 , y = 0 ,
            width = math.abs((1 - scale)*bd.width/2),
            height = math.abs((1 - scale)*bd.height/2)
        }

        --计算释放在范围内
        local function convertToWorld(pos)
            local offset = cc.p(bd.cx , bd.cy)
            return cc.p( (offset.x - pos.x)*scale , (offset.y - pos.y)*scale)
        end

        local containsPoint = function(target , point)
            if (point.x >= (target.x - target.width) and point.x <= (target.x + target.width)
                and point.y >= (target.y - target.height) and point.y <= (target.y + target.height)) then
                return true
            end
            return false
        end

        local pos = convertToWorld(nodePos)
        if not containsPoint(rectView , pos) then
            if pos.x > rectView.x + rectView.width then
                pos.x = rectView.x + rectView.width
            elseif pos.x < rectView.x - rectView.width then
                pos.x = rectView.x - rectView.width
            end
            if pos.y > rectView.y + rectView.height then
                pos.y = rectView.y + rectView.height
            elseif pos.y < rectView.y - rectView.height then
                pos.y = rectView.y - rectView.height
            end
        end

        scene:runAction(cc.Sequence:create({
            cc.EaseSineOut:create(cc.MoveTo:create(params.data.time , cc.p(pos.x , pos.y))),
            --[[cc.CallFunc:create(function( ... )
                moveRandom(pos)
            end),--]]
        }))
    elseif not params.data.posId and params.data.offsetX and params.data.offsetY then

        local pos = cc.p(params.data.offsetX * bd.AutoScaleX , params.data.offsetY * bd.AutoScaleY)
        scene:runAction(cc.Sequence:create({
            cc.EaseSineOut:create(cc.MoveTo:create(params.data.time , pos)),
            --[[cc.CallFunc:create(function( ... )
                if pos.x == 0 and pos.y == 0 then
                else
                    moveRandom(pos)
                end
            end),--]]
        }))
    end

    --延迟
    self:actionDelayTime({data = params.data.delay , callback = params.callback})
end

--[[
    params:
        data
        callback
    return:
        NULL
]]
function BattleGuider:actionMessage(params)
    local skipFlag = true
    if BattleData.battle.params.forceSkip then
        skipFlag = false
    end
    local layer = require("Guide.TalkView.Layer").new{
        map      = tostring(params.data.messageId),
        closedCB = function(isSkip)
            BattleData.battle.guider_messageLayer = nil
            if params.callback then
                params.callback()
            end
        end,
        canSkip = skipFlag,
    }
    if BattleData.battle.guider_messageLayer then
        BattleData.battle.guider_messageLayer:removeFromParent()
    end
    BattleData.battle.guider_messageLayer = layer
    BattleData.battle.layer:addChild(layer , 126)
end

--[[
    params:
        data
        callback
    return:
        NULL
]]
function BattleGuider:hurtAction(params)
    for i , v in pairs(params.data.pos) do
        require("ComBattle.BattleFigureNode").hurt({posId = v})
    end
    if params.callback then
        params.callback()
    end
end

function BattleGuider:animationFinish( params )
    local node1 = BattleData:findNodeByPos(1)
    local node2 = BattleData:findNodeByPos(3)
    local node3 = BattleData:findNodeByPos(11)
    node1:runAction(cc.MoveTo:create(0.5, bd.getBattlePos(14)))
    node2:runAction(cc.MoveTo:create(0.5, bd.getBattlePos(14)))
    node3:runAction(cc.MoveTo:create(0.5, bd.getBattlePos(14)))
    local mask = cc.LayerColor:create(cc.c4b(255,255,255,0))
    mask:setContentSize(cc.size(bd.width , bd.height))
    BattleData.battle.layer:addChild(mask , 127)
    mask:runAction(cc.Sequence:create({
        cc.FadeIn:create(0.5),
        cc.CallFunc:create(function( ... )
            if params.callback then
                params.callback()
            end
        end)
    }))
end


function BattleGuider:actionSkill(params)
    --面板
    local vtable = self:guiderChatAction(params.data.content , params.data.sound)

    --ui界面
    BattleData.battle.layer:createUI()

    --创建头像
    local count = table.nums(params.data.pos)
    for i , v in pairs(params.data.pos) do
        require("ComBattle.BattleControl"):fullRage(v , function( ... )
            count = count - 1
            if count == 0 then
                --箭头动画
                self:skillGuiderAction({data = params.data})
            end
        end)
    end

    local parentLayer = BattleData.battle.layer
    --如果触摸层存在，则释放
    if parentLayer.touchLayer then
        parentLayer.touchLayer:removeFromParent()
    end

    -- 创建新的触摸层
    local touchLayer = cc.Layer:create()
    touchLayer:setTouchEnabled(true)
    parentLayer:addChild(touchLayer)
    parentLayer.touchLayer = touchLayer

    local touchList = {}
    local function addTouchList(id)
        if not touchList[id] then
            local parentLayer = BattleData.battle.layer
            local tmp = parentLayer.viewHeaderList[id]
            if tmp then
                SkeletonAnimation.action({skeleton = tmp.anim , action = "chufa" , loop = false})
            end
        end
        touchList[id] = true
    end

    local function testTouchNode(pos)
        local parentLayer = BattleData.battle.layer
        if parentLayer.viewHeaderList then
            for i , v in pairs(parentLayer.viewHeaderList) do
                if v.header then
                    local rect = v.header:getBoundingBox()
                    if cc.rectContainsPoint(rect , v:convertToNodeSpace(pos)) then
                        local find = false
                        if BattleData.stage.skillIndex then
                            for p , q in pairs(BattleData.stage.skillIndex) do
                                if q.posId == i then
                                    find = true
                                    break
                                end
                            end
                        end
                        if not find then
                            addTouchList(i)
                            v.header:setColor(cc.c3b(255,0,0))
                            if v.figuresprite then
                                v.figuresprite:removeFromParent()
                                v.figuresprite = nil
                            end
                        end
                    end
                end
            end
        end
    end

    -- 添加拖尾效果
    -- 创建拖尾效果
    local motionstreak = cc.MotionStreak:create(0.25, 3, 6, cc.c3b(253, 211, 100), "resManual/motion_streak.jpg")
    BattleData.battle.layer.uiLayer:addChild(motionstreak)
    motionstreak:setLocalZOrder(1)

    --注册触摸事件
    ui.registerSwallowTouch({
        node = touchLayer ,
        allowTouch = true,
        beganEvent = function(touch, event)
            local pos = touch:getLocation()

            motionstreak:reset()
            motionstreak:setVisible(true)

            testTouchNode(pos)
            return true
        end,
        movedEvent = function(touch, event)
            local pos = touch:getLocation()

            if pos.y < 140 * bd.MinScale then
                motionstreak:setPosition(pos)
            end

            testTouchNode(pos)
        end,
        endedEvent = function(touch, event)
            motionstreak:setVisible(false)

            local finish = true
            for i , v in pairs(params.data.pos) do
                local find = false
                for p , q in pairs(touchList) do
                    if p == v then
                        find = true
                        break
                    end
                end
                if not find then
                    finish = false
                    break
                end
            end
            if finish then
                if params.data.skillguide == 1 then
                    --GuideMgr:saveGuideStep(GuideMgr.RecordID, 9, nil, true)
                elseif params.data.skillguide == 2 then
                    --GuideMgr:saveGuideStep(GuideMgr.RecordID, 11, nil, true)
                end

                vtable:removeFromParent()
                if motionstreak and not tolua.isnull(motionstreak) then
                    motionstreak:removeFromParent()
                end
                touchList = {}
                if BattleData.battle.layer.uiLayer.spriteFigure then
                    BattleData.battle.layer.uiLayer.spriteFigure:removeFromParent()
                    BattleData.battle.layer.uiLayer.spriteFigure = nil
                end
                local tmpActionList = {}
                --获取数据
                BattleData.battle.guider_step = BattleData.battle.guider_step or 1
                for p , q in pairs(params.data.pos) do
                    require("ComBattle.BattleControl"):normalRage(q)
                    --获取下一步数据
                    BattleData.battle.guider_step = BattleData.battle.guider_step + 1
                    local action = BattleData.battle.params.data.action[BattleData.battle.guider_step]
                    if action.fight then
                        table.insert(tmpActionList , action.fight)
                    else
                        --ui.showFlashView({parent = BattleData.battle.layer , text = TR("攻击动作与技能配置个数不匹配") , duration = 3})
                    end
                end

                require("ComBattle.BattleSkillAction"):skillFeature({dataList = tmpActionList , callback = function( ... )
                    local tmpSkillCount = #tmpActionList
                    for m , n in pairs(tmpActionList) do
                        --技能效果
                        self:actionFight({data = n , view = false , callback = function( ... )
                            tmpSkillCount = tmpSkillCount - 1
                            if tmpSkillCount == 0 then
                                --全部完成后回调
                                if params.callback then
                                    params.callback()
                                end
                            end
                        end})
                    end
                    BattleData.stage.skillIndex = {}
                end})
            end
        end,
    })
end

--技能引导的手指
function BattleGuider:skillGuiderAction(params)
    local parentLayer = BattleData.battle.layer
    if params.data.skillguide == 1 then
        --GuideMgr:saveGuideStep(GuideMgr.RecordID, 7, nil, true)

        for i , v in pairs(params.data.pos) do
            if parentLayer.viewHeaderList and parentLayer.viewHeaderList[v].header then
                local pos = require("ComBattle.BattleControl"):getPositionByList(v)
                -- 手指
                local spriteFigure = bd.addEffect({
                    parent = BattleData.battle.layer.uiLayer,
                    effectName = "effect_ui_dianjitishi",
                    animation = "shouzhi",
                    scale = bd.MinScale,
                    loop = true,    -- 是否循环显示
                    endRelease = false,
                    position = pos,
                })

                spriteFigure:runAction(cc.RepeatForever:create(cc.Sequence:create({
                    cc.ScaleTo:create(0.5 , 1.2*bd.MinScale),
                    cc.ScaleTo:create(0.5 , 1 * bd.MinScale),
                })))
                parentLayer.viewHeaderList[v].figuresprite = spriteFigure
            end
        end
    elseif params.data.skillguide == 2 then
        --GuideMgr:saveGuideStep(GuideMgr.RecordID, 10, nil, true)

        local min = nil
        local max = nil
        for i , v in pairs(params.data.pos) do
            if not min then
                min = v
            else
                min = min < v and min or v
            end
            if not max then
                max = v
            else
                max = max > v and max or v
            end
        end
        local leftpos = require("ComBattle.BattleControl"):getPositionByList(min)
        local rightpos = require("ComBattle.BattleControl"):getPositionByList(max)
        -- 手指
        local spriteFigure = bd.addEffect({
            parent = BattleData.battle.layer.uiLayer,
            effectName = "effect_ui_dianjitishi",
            animation = "shouzhi",
            scale = bd.MinScale,
            loop = true,    -- 是否循环显示
            endRelease = false,
            position = leftpos,
        })
        spriteFigure:setAnchorPoint(cc.p(0 , 1))

        spriteFigure:runAction(cc.RepeatForever:create(cc.Sequence:create({
            cc.ScaleTo:create(0.5 , 1.2*bd.MinScale),
            cc.ScaleTo:create(0.5 , 1 * bd.MinScale),
        })))

        spriteFigure:runAction(cc.RepeatForever:create(cc.Sequence:create({
            cc.DelayTime:create(0.1),
            cc.MoveTo:create(1 , rightpos),
            cc.DelayTime:create(0.1),
            cc.CallFunc:create(function( ... )
                spriteFigure:setPosition(leftpos)
            end),
        })))
        BattleData.battle.layer.uiLayer.spriteFigure = spriteFigure
    end
end

return BattleGuider
