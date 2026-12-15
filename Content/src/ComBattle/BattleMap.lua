--[[
    文件名：BattleMap
	描述：战斗背景地图，及战斗入场动作控制
	创建人：luoyibo
	创建时间：2015.08.17
-- ]]

local BattleMap = {}

--地图id
local BattleMapType = {
    eMap1 = "xiaozhen",                         -- 小镇
    eMap2 = "shenmusenlin",                     -- 神木森林
    eMap3 = "nailuochengbao_caochang",          -- 奈落城堡
    eMap4 = "baitiangusi",                      -- 白天古寺
    eMap5 = "dixiamuxue",                       -- 地下墓穴
    eMap6 = "dixiaxiangrikui",                  -- 地下向日葵
    eMap7 = "fenglin",                          -- 枫林
    eMap8 = "gusi",                             -- 古寺
    eMap9 = "jileniaoxuanya",                   -- 极乐鸟悬崖
    eMap10 = "langyawangshandong",              -- 狼牙王山洞
    eMap11 = "pingyuan",                        -- 平原
    eMap12 = "pocunzhuang",                     -- 破坏村庄
    eMap13 = "senlin_yewan",                    -- 森林（夜晚）
    eMap14 = "shanlin",                         -- 山林
    eMap15 = "shinei",                          -- 室内
    eMap16 = "simiao_daochang_shanmen",         -- 寺庙（道场）
    eMap17 = "wenquan",                         -- 温泉
    eMap18 = "xiagu",                           -- 峡谷
    eMap19 = "xuanya",                          -- 悬崖
    eMap20 = "xuelin",                          -- 雪林
    eMap21 = "dixiazhongrudong",                -- 钟乳洞
    eMap22 = "nongtian",                        -- 农田
    eMap23 = "huahai",                          -- 花海草原
    eMap24 = "douyawangzhimu",                  -- 斗牙王之墓
    eMap25 = "huangtugaopo",                    -- 黄土高坡
    eMap26 = "qiulin",                          -- 雷之丘陵
    eMap27 = "nfjlql",                          -- 逆发结罗
    eMap28 = "shilin",                          -- 石林
    eMap29 = "tingyuan",                        -- 庭院
    eMap30 = "yijie",                           -- 异界
    eMap31 = "yinhualindi",                     -- 樱花林地
    eMap32 = "pubu",                            -- 瀑布
    eMap33 = "jinku",                           -- 血战金库
    eMap34 = "rongyan",                         -- 熔岩
}


-- 背景图片使用HeightScale时，适配坐标
local function HeightPos(posx, posy)
    return cc.p(display.cx - (568 - posx) * Adapter.AutoScaleY, display.cy + (posy - 320) * Adapter.AutoScaleY)
end

-- 萤火虫运动路线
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

--[[
    params.parent
    params.rotationY
    params.pos
]]
local function addSunLightHalo(params)
    local yangguang = ui.newEffect({
        parent = params.parent,
        effectName = "map/ui_effect_guangsu",
        animation = "yangguang",
        position = params.pos,
        loop = true,
        speed = 0.8,
        scale = Adapter.HeightScale,
        rotationY = params.rotationY or false,
        endRelease = true
    })
    yangguang:setLocalZOrder(1)
end

--[[
    直射阳光
    params.parent
    params.rotationY
    params.pos
    params.zorder
]]
local function addSunLightA(params)
    local yangguang = ui.newEffect({
        parent = params.parent,
        effectName = "map/effect_ui_yangguangzhishe",
        animation = "animation",
        position = params.pos,
        loop = true,
        scale = Adapter.HeightScale,
        rotationY = params.rotationY or false,
        endRelease = true
    })
    yangguang:setLocalZOrder(params.zorder or 1)
end

--[[
    阳光斜射
    params.parent
    params.rotationY
    params.pos
    params.zorder
]]
local function addSunLightB(params)
    local yangguang = ui.newEffect({
        parent = params.parent,
        effectName = "map/ui_effect_yangguangxieshe",
        animation = "animation",
        position = params.pos,
        loop = true,
        speed = 0.8,
        scale = Adapter.HeightScale ,
        rotationY = params.rotationY or false,
        endRelease = true
    })
    yangguang:setLocalZOrder(params.zorder or 1)
end


--[[
    下雨效果
    params.parent
    params.pos
    params.zorder
]]
local function addRainEffect(params)
    if params.parent:getParent().isEffectEnable == false then
        return
    end

    local quad = cc.ParticleSystemQuad:create("effect_ui_particle_rain.plist")
    quad:setTotalParticles(30)

    quad:setSourcePosition(params.pos)
    quad:setPosVar(cc.p(display.cx, 0))
    quad:setPosition(0, 0)

    quad:setStartSize(22 * Adapter.MinScale)
    quad:setStartSizeVar(8 * Adapter.MinScale)
    quad:setEndSize(15 * Adapter.MinScale)
    quad:setEndSizeVar(0 * Adapter.MinScale)

    quad:setStartSpin(20)
    quad:setEndSpin(20)

    quad:resetSystem()

    params.parent:addChild(quad, params.zorder or 1)
end

--[[
    下雨水波效果
    params.parent
    params.pos
    params.zorder
]]
local function addRainWaveEffect(params)
    if params.parent:getParent().isEffectEnable == false then
        return
    end

    local function randomPos()
        return cc.p(math.random(0, display.right), math.random(167, 360))
    end
    local function randomWaveEffect(skeleton)
        skeleton:setPosition(randomPos())
        SkeletonAnimation.action({skeleton = skeleton, action = "animation", delay = math.random(1, 10)})
    end

    -- 添加水波
    for i = 1, 10 do
        performWithDelay(params.parent, function()
            local waveEffect = ui.newEffect({
                parent = params.parent,
                effectName = "map/effect_ui_yudi",
                animation = params.animation or "animation",
                position = randomPos(),
                scale = params.scale or Adapter.HeightScale,
                rotationY = params.rotationY or false,
                endRelease = false,
                completeListener = function(p)
                    randomWaveEffect(p.self)
                end
            })

            waveEffect:setLocalZOrder(params.zorder or 1)
        end, i * 0.2)
    end
end



--[[
    下雪效果
    params.parent
    params.pos
    params.zorder
]]
local function addSnowEffect(params)
    if params.parent:getParent().isEffectEnable == false then
        return
    end

    local quad = cc.ParticleSystemQuad:create("skill_particle_snow2.plist")
    quad:setTotalParticles(20)

    quad:setSourcePosition(params.pos)
    quad:setPosVar(cc.p(display.cx, 0))
    quad:setPosition(0, 0)
    quad:setSpeed(70)

    quad:setStartSize(10 * Adapter.MinScale)
    quad:setStartSizeVar(5 * Adapter.MinScale)
    quad:setEndSize(15 * Adapter.MinScale)
    quad:setEndSizeVar(0 * Adapter.MinScale)

    quad:setStartSpin(20)
    quad:setEndSpin(20)

    quad:resetSystem()

    params.parent:addChild(quad, params.zorder or 1)
end


--[[
    灯笼光
    params.parent
    params.rotationY
    params.pos
    params.zorder
    params.animation
    params.scale
]]
local function addDengLongGuang(params)
    local yangguang = ui.newEffect({
        parent = params.parent,
        effectName = "map/changjing_denglongguang",
        animation = params.animation or "animation",
        position = params.pos,
        loop = true,
        scale = params.scale or Adapter.HeightScale,
        rotationY = params.rotationY or false,
        endRelease = true
    })
    yangguang:setLocalZOrder(params.zorder or 1)
end

local BattleConfigMap = {
    -- 战斗场景之小镇
    [BattleMapType.eMap1] = {
        files = {"map/ui_effect_guangsu", "map/changjing_xiaozheng_yuanjing.jpg" , "map/changjing_xiaozheng_zhongjing.png" , "map/changjing_xiaozheng.png" , "map/changjing_xiaozheng_yun.png"},
        farground = function(layer)
            -- 最上方漂浮的云层
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_xiaozheng_yun.png")
            cloud_Sprite:setScale(Adapter.HeightScale)
            cloud_Sprite:setPosition(HeightPos(620, 640))
            cloud_Sprite:setAnchorPoint(cc.p(0 , 1))
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_xiaozheng_yuanjing.jpg", nil}
        end,
        background = function(layer)
            return "map/changjing_xiaozheng_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightHalo({parent = layer, pos = HeightPos(1100, 600), rotationY = true})

            return "map/changjing_xiaozheng", "shuye"
        end,
    },
    -- 神木森林
    [BattleMapType.eMap2] = {
        files = {"map/ui_effect_guangsu", "map/changjing_shenmu_yuanjing.jpg" , "map/changjing_shenmu_zhongjing.png" , "map/changjing_shenmu_jinjing.png" , "map/changjing_shenmu_yun.png"},
        farground = function(layer)
            -- 最上方漂浮的云层
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_shenmu_yun.png")
            cloud_Sprite:setScale(Adapter.HeightScale)
            cloud_Sprite:setPosition(HeightPos(0, 640))
            cloud_Sprite:setAnchorPoint(cc.p(0 , 1))
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_shenmu_yuanjing.jpg", nil}
        end,
        background = function(layer)

            return "map/changjing_shenmu_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightHalo({parent = layer, pos = HeightPos(30, 600)})

            return "map/changjing_shenmu_jinjing", "yezi"
        end,
    },
    -- 奈落城堡
    [BattleMapType.eMap3] = {
        files = {"map/changjing_nailuo_zhongjing.jpg", "map/changjing_nailuo_jinjing.png", "map/changjing_nailuo_light.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            -- 闪光效果
            local flashSprite1 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite1:setPosition(HeightPos(80, 435))
            flashSprite1:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite1, 1)

            local flashSprite2 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite2:setPosition(HeightPos(294, 437))
            flashSprite2:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite2, 1)

            local flashSprite3 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite3:setPosition(HeightPos(476, 490))
            flashSprite3:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite3, 1)

            local flashSprite4 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite4:setPosition(HeightPos(681, 490))
            flashSprite4:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite4, 1)

            local flashSprite5 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite5:setPosition(HeightPos(862, 435))
            flashSprite5:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite5, 1)

            local flashSprite6 = cc.Sprite:create("map/changjing_nailuo_light.png")
            flashSprite6:setPosition(HeightPos(1076, 435))
            flashSprite6:setScale(Adapter.HeightScale)
            layer:addChild(flashSprite6, 1)


            bd.blinkEffect({node = flashSprite1})
            bd.blinkEffect({node = flashSprite2})
            bd.blinkEffect({node = flashSprite3})
            bd.blinkEffect({node = flashSprite4})
            bd.blinkEffect({node = flashSprite5})
            bd.blinkEffect({node = flashSprite6})

            return "map/changjing_nailuo_zhongjing.jpg"
        end,
        foreground = function(layer)
            local jinjing_sprite = cc.Sprite:create("map/changjing_nailuo_jinjing.png")
            jinjing_sprite:setPosition(cc.p(display.cx, 0))
            jinjing_sprite:setAnchorPoint(cc.p(0.5, 0))
            jinjing_sprite:setScale(Adapter.HeightScale)
            layer:addChild(jinjing_sprite)

            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return nil
        end,
    },
    -- 白天古寺
    [BattleMapType.eMap4] = {
        files = {"map/effect_ui_yangguangzhishe", "map/changjing_baitiangushi_zhongjing.jpg"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_baitiangushi_zhongjing.jpg"
        end,
        foreground = function(layer)
            addSunLightA({parent = layer, pos = HeightPos(568, 320)})

            return nil
        end,
    },
    -- 地下墓穴
    [BattleMapType.eMap5] = {
        files = {"map/changjing_dixiamuxue_houjing.jpg", "map/changjing_dixiamuxue_tielian.png", "map/changjing_dixiamuxue_zisehuoyan.png", "map/changjing_dixiamuxue_qianjing.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            local tieLianSprite = cc.Sprite:create("map/changjing_dixiamuxue_tielian.png")
            tieLianSprite:setPosition(HeightPos(568, 525))
            tieLianSprite:setScale(Adapter.HeightScale)
            layer:addChild(tieLianSprite)
            tieLianSprite:setLocalZOrder(2)

            local guanghuan1 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_dixiamuxue_zisehuoyan",
                animation = "gunagmang",
                position = HeightPos(175, 482),
                loop = true,
                scale = Adapter.HeightScale,
                endRelease = true
            })
            guanghuan1:setLocalZOrder(2)


            local huoyan1 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_dixiamuxue_zisehuoyan",
                animation = "huoyan",
                position = HeightPos(175, 482),
                loop = true,
                scale = Adapter.HeightScale,
                endRelease = true
            })
            huoyan1:setLocalZOrder(1)


            local guanghuan2 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_dixiamuxue_zisehuoyan",
                animation = "gunagmang",
                position = HeightPos(960, 482),
                loop = true,
                scale = Adapter.HeightScale,
                endRelease = true
            })
            guanghuan2:setLocalZOrder(2)


            local huoyan2 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_dixiamuxue_zisehuoyan",
                animation = "huoyan",
                position = HeightPos(960, 482),
                loop = true,
                scale = Adapter.HeightScale,
                endRelease = true
            })
            huoyan2:setLocalZOrder(1)

            return "map/changjing_dixiamuxue_houjing.jpg"
        end,
        foreground = function(layer)
            local jinjing_sprite = cc.Sprite:create("map/changjing_dixiamuxue_qianjing.png")
            jinjing_sprite:setPosition(cc.p(display.cx, 0))
            jinjing_sprite:setAnchorPoint(cc.p(0.5, 0))
            jinjing_sprite:setScale(Adapter.HeightScale)
            layer:addChild(jinjing_sprite)
            return nil
        end,
    },
    -- 地下向日葵
    [BattleMapType.eMap6] = {
        files = {"map/ui_effect_guangsu", "map/changjing_dixiaxiangrikui_yun.png", "map/changjing_dixiaxiangrikui_ditu.png", "map/changjing_dixiaxiangrikui_tian.png", "map/changjing_dixiaxiangrikui_jinjing.png"},
        farground = function(layer)
            local skySprite = cc.Sprite:create("map/changjing_dixiaxiangrikui_tian.png")
            skySprite:setPosition(HeightPos(568, 640))
            skySprite:setAnchorPoint(cc.p(0.5, 1))
            skySprite:setScale(Adapter.HeightScale)
            layer:addChild(skySprite, 1)

            -- 最上方漂浮的云层
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_dixiaxiangrikui_yun.png")
            cloud_Sprite:setScale(Adapter.HeightScale)
            cloud_Sprite:setPosition(HeightPos(0, 640))
            cloud_Sprite:setAnchorPoint(cc.p(0 , 1))
            layer:addChild(cloud_Sprite, 1)

            return {nil, nil}
        end,
        background = function(layer)

            return "map/changjing_dixiaxiangrikui_ditu.png"
        end,
        foreground = function(layer)
            addSunLightHalo({parent = layer, pos = HeightPos(30, 600)})
            return "map/changjing_dixiaxiangrikui_jinjing"
        end,
    },
    -- 枫林
    [BattleMapType.eMap7] = {
        files = {"map/changjing_fenglin_ditu.png", "map/changjing_fenglin_tian.png", "map/changjing_fenglin_yun.png", "map/changjing_fenglin_qianjing.png"},
        farground = function(layer)
            local skySprite = cc.Sprite:create("map/changjing_fenglin_tian.png")
            skySprite:setPosition(HeightPos(396, 608))
            skySprite:setScale(Adapter.HeightScale)
            layer:addChild(skySprite, 1)

            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_fenglin_yun.png")
            cloud_Sprite:setPosition(HeightPos(384, 616))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_fenglin_ditu.png"
        end,
        foreground = function(layer)
            addSunLightB({parent = layer, pos = HeightPos(550, 420), rotationY = true})

            return "map/changjing_fenglin_qianjing", "qianjing"
        end,
    },
    -- 古寺
    [BattleMapType.eMap8] = {
        files = {"map/changjing_gushi_zhongjing.png", "map/changjing_gushi_yun.png", "map/changjing_gushi_yuanjing.png", "map/changjing_gushi_jinjing.png", "map/changjing_gushi_yinhuochong1.png", "map/changjing_gushi_yinhuochong2.png", "map/changjing_yinghuochong.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_gushi_yun.png")
            cloud_Sprite:setPosition(HeightPos(572, 572))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_gushi_yuanjing.png", nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_gushi_zhongjing.png"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            local yinhuochong1 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_yinghuochong",
                animation = "yinghuochong1",
                position = HeightPos(568, 0),
                loop = true,
                speed = 0.4,
                scale = Adapter.HeightScale,
                endRelease = true
            })

            local yinhuochong2 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_yinghuochong",
                animation = "yinghuochong2",
                position = HeightPos(568, 0),
                loop = true,
                speed = 0.8,
                scale = Adapter.HeightScale,
                endRelease = true
            })

            local yinhuochong3 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_yinghuochong",
                animation = "yinghuochong3",
                position = HeightPos(568, 0),
                loop = true,
                speed = 1,
                scale = Adapter.HeightScale,
                endRelease = true
            })

            local yinhuochong4 = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_yinghuochong",
                animation = "yinghuochong4",
                position = HeightPos(568, 0),
                loop = true,
                speed = 1,
                scale = Adapter.HeightScale,
                endRelease = true
            })

            local yinhuochong5 = cc.Sprite:create("map/changjing_gushi_yinhuochong1.png")
            yinhuochong5:setScale(Adapter.HeightScale)
            layer:addChild(yinhuochong5, 1)

            local yinhuochong6 = cc.Sprite:create("map/changjing_gushi_yinhuochong2.png")
            yinhuochong6:setScale(Adapter.HeightScale)
            layer:addChild(yinhuochong6, 1)

            yinhuochong1:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(200, 8), display.width, 160 * Adapter.WidthScale, 0.9)))
            yinhuochong2:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(20, 8), display.width, 160 * Adapter.WidthScale, 1.9)))
            yinhuochong3:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(600, 68), display.width, 100 * Adapter.WidthScale, 2)))
            yinhuochong4:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(900, 50), display.width, 100 * Adapter.WidthScale, 2)))
            yinhuochong5:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(10, 60), display.width, 100 * Adapter.WidthScale, 1)))
            yinhuochong6:runAction(cc.RepeatForever:create(getBezierAction(HeightPos(300, 30), display.width, 100 * Adapter.WidthScale, 3)))
            return nil
        end,
    },
    -- 极乐鸟悬崖
    [BattleMapType.eMap9] = {
        files = {"map/changjing_jileniao_yuanjing.png", "map/changjing_jileniao_cloud2.png", "map/changjing_jileniao_cloud.png", "map/changjing_jileniao_yuanjing2.png", "map/changjing_jileniao_dengguang.png", "map/changjing_jileniao_qianjing.png", "map/changjing_jileniao_zhongjing.png"},
        farground = function(layer)
            local yuanjing = cc.Sprite:create("map/changjing_jileniao_yuanjing.png")
            yuanjing:setPosition(HeightPos(704, 511))
            yuanjing:setScale(Adapter.HeightScale)
            layer:addChild(yuanjing, 1)

            local cloud2 = cc.Sprite:create("map/changjing_jileniao_cloud2.png")
            cloud2:setPosition(HeightPos(849, 473))
            cloud2:setScale(Adapter.HeightScale)
            layer:addChild(cloud2, 1)
            bd.blinkEffect({node = cloud2, time1 = 3, time2 = 4})

            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_jileniao_cloud.png")
            cloud_Sprite:setPosition(HeightPos(568, 443))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            local yuanjing2 = cc.Sprite:create("map/changjing_jileniao_yuanjing2.png")
            yuanjing2:setPosition(HeightPos(699, 479))
            yuanjing2:setScale(Adapter.HeightScale)
            layer:addChild(yuanjing2, 1)


            return {nil, nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            local dengguang = cc.Sprite:create("map/changjing_jileniao_dengguang.png")
            dengguang:setPosition(HeightPos(365, 490))
            dengguang:setScale(Adapter.HeightScale)
            layer:addChild(dengguang, 1)

            bd.blinkEffect({node = dengguang})

            return "map/changjing_jileniao_zhongjing.png"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            local jinjing_sprite = cc.Sprite:create("map/changjing_jileniao_qianjing.png")
            jinjing_sprite:setPosition(cc.p(display.cx, 0))
            jinjing_sprite:setAnchorPoint(cc.p(0.5, 0))
            jinjing_sprite:setScale(Adapter.HeightScale)
            layer:addChild(jinjing_sprite)
            return nil
        end,
    },
    -- 狼牙王山洞
    [BattleMapType.eMap10] = {
        files = {"map/effect_ui_yangguangzhishe", "map/changjing_langyawang_zhongjing.jpg"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_langyawang_zhongjing.jpg"
        end,
        foreground = function(layer)
            addSunLightA({parent = layer, pos = HeightPos(568, 320)})

            return nil
        end,
    },
    -- 平原
    [BattleMapType.eMap11] = {
        files = {"map/ui_effect_guangsu", "map/changjing_pingyuan_jinjing_yunceng.png", "map/changjing_pingyuan_jinjing_yuanshan.png", "map/changjing_pingyuan_jinjing_tiankong.png", "map/changjing_pingyuan_jinjing.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_pingyuan_jinjing_yunceng.png")
            cloud_Sprite:setPosition(cc.p(display.cx, display.top))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            local skySprite = cc.Sprite:create("map/changjing_pingyuan_jinjing_yuanshan.png")
            skySprite:setPosition(HeightPos(568, 456))
            skySprite:setScale(Adapter.HeightScale)
            layer:addChild(skySprite, 1)

            return {"map/changjing_pingyuan_jinjing_tiankong.png", nil}
        end,
        background = function(layer)

            return "map/changjing_pingyuan_zhongjing.png"
        end,
        foreground = function(layer)
            local jinjing_sprite = cc.Sprite:create("map/pingyang_qingjing_cao.png")
            jinjing_sprite:setPosition(cc.p(display.cx, 0))
            jinjing_sprite:setAnchorPoint(cc.p(0.5, 0))
            jinjing_sprite:setScale(Adapter.HeightScale)
            layer:addChild(jinjing_sprite)

            addSunLightHalo({parent = layer, pos = HeightPos(30, 600)})

            return "map/changjing_pingyuan_jinjing"
        end,
    },
    -- 破坏村庄
    [BattleMapType.eMap12] = {
        files = {"map/changjing_beicuihuidecunzhuang_houjing_yunceng.png", "map/changjing_beicuihuidecunzhuang_houjing.png", "map/changjing_beicuihuidecunzhuang_zhongjing.png", "map/changjing_beicuihuidecunzhuang_qianjing.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_beicuihuidecunzhuang_houjing_yunceng.png")
            cloud_Sprite:setPosition(cc.p(display.cx, display.top))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_beicuihuidecunzhuang_houjing.png", nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_beicuihuidecunzhuang_zhongjing.png"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return "map/changjing_beicuihuidecunzhuang_qianjing", "qianjing"
        end,
    },
    -- 森林（夜晚）
    [BattleMapType.eMap13] = {
        files = {"map/changjing_senlinyewan_diceng.png", "map/changjing_senlinyewan_qianjing.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_senlinyewan_diceng.png"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return "map/changjing_senlinyewan_qianjing", "qianjing"
        end,
    },
    -- 山林
    [BattleMapType.eMap14] = {
        files = {"map/ui_effect_yangguangxieshe", "map/changjing_sanling_tiankong_01.png", "map/changjing_sanling_tiankong_02.png", "map/changjing_sanling_zhongjing.png", "map/changjing_sanling_jinjing.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_sanling_tiankong_02.png")
            cloud_Sprite:setPosition(cc.p(655, 608))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 0.5))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_sanling_tiankong_01.png", nil}
        end,
        background = function(layer)
            return "map/changjing_sanling_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightB({parent = layer, pos = HeightPos(665, 400)})

            return "map/changjing_sanling_jinjing"
        end,
    },
    -- 室内
    [BattleMapType.eMap15] = {
        files = {"map/effect_ui_yangguangzhishe", "map/changjing_denglongguang","map/changjing_shineiwuguan_zhongjing.jpg", "map/changjing_shineiwuguan_qianjing.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_shineiwuguan_zhongjing.jpg"
        end,
        foreground = function(layer)
            addSunLightA({parent = layer, pos = HeightPos(568, 320), zorder = 0})

            -- 灯笼光
            addDengLongGuang({parent = layer, pos = HeightPos(183, 536), zorder = 0, animation = "dadenglongguang", scale = Adapter.HeightScale * 0.8})
            addDengLongGuang({parent = layer, pos = HeightPos(958, 536), zorder = 0, animation = "dadenglongguang", scale = Adapter.HeightScale * 0.8})
            return "map/changjing_shineiwuguan_qianjing", "qianjing"
        end,
    },
    -- 寺庙（道场）
    [BattleMapType.eMap16] = {
        files = {"map/changjing_shimiao_yuanjing.png", "map/changjing_shimiao_yun2.png", "map/changjing_shimiao_zhongjing.png", "map/changjing_shimiao_yuanshan.png", "map/changjing_shimiao_yun1.png"},
        farground = function(layer)
            local skySprite = cc.Sprite:create("map/changjing_shimiao_yuanshan.png")
            skySprite:setPosition(HeightPos(660, 491))
            skySprite:setScale(Adapter.HeightScale)
            layer:addChild(skySprite, 1)

            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_shimiao_yun1.png")
            cloud_Sprite:setPosition(HeightPos(630, 596))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_shimiao_yuanjing.png", nil}
        end,
        background = function(layer)
            local moveAction
            moveAction = function(s)
                local ry = math.random(-90, 90)
                s:setPosition(-300, 420 + ry)

                local a = {
                    cc.MoveTo:create(10, cc.p(display.width + 200, 420 + ry)),
                    cc.CallFunc:create(function ()
                        moveAction(s)
                    end)
                }

                s:runAction(cc.Sequence:create(a))
            end

            local yunSprite = cc.Sprite:create("map/changjing_shimiao_yun2.png")
            layer:addChild(yunSprite, 1)
            moveAction(yunSprite)

            return "map/changjing_shimiao_zhongjing.png"
        end,
        foreground = function(layer)
            return nil
        end,
    },
    -- 温泉
    [BattleMapType.eMap17] = {
        files = {"map/changjing_wenquan_zhongjing.png", "map/changjing_wenquan_yuanjing.png", "map/changjing_wenquan_yun.png", "map/changjing_effect_qi.png", "map/changjing_effect_maopao.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_wenquan_yun.png")
            cloud_Sprite:setPosition(HeightPos(568, 640))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_wenquan_yuanjing.png", nil}
        end,
        background = function(layer)
            local function completeListenerFunc(p)
                local delayTime = math.random(1, 5)
                performWithDelay(layer, function()
                    SkeletonAnimation.action({skeleton = p.self , action = "animation", loop = false})
                end, delayTime)
            end
            local function addPaoPaoEffect(pos, scaleRatio)
                local maopao = ui.newEffect({
                    parent = layer,
                    effectName = "map/changjing_effect_maopao",
                    position = pos,
                    loop = false,
                    scale = Adapter.HeightScale * scaleRatio,
                    endRelease = false,
                    completeListener = completeListenerFunc
                })

                maopao:setLocalZOrder(1)
            end

            addPaoPaoEffect(HeightPos(193, 470), 1)
            addPaoPaoEffect(HeightPos(460, 525), 0.41)
            addPaoPaoEffect(HeightPos(543, 461), 1)
            addPaoPaoEffect(HeightPos(543, 461), 1)
            addPaoPaoEffect(HeightPos(660, 455), 0.8)
            addPaoPaoEffect(HeightPos(803, 505), 1)
            addPaoPaoEffect(HeightPos(953, 497), 0.4)
            addPaoPaoEffect(HeightPos(1075, 515),0.71)

            -- 雾气效果
            local wuqiNode = bd.addRandomCloudEffect({
                parent = layer,
                spriteList = {"map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png", "map/changjing_effect_qi.png"},
                offsetMinY = 450,
                offsetMaxY = 480,
                minSpeed = 100,
            })
            wuqiNode:setLocalZOrder(1)

            return "map/changjing_wenquan_zhongjing.png"
        end,
        foreground = function(layer)
            addSnowEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return nil
        end,
    },
    -- 峡谷
    [BattleMapType.eMap18] = {
        files = {"map/changjing_xiagu_zhongjing.jpg"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_xiagu_zhongjing.jpg"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return nil
        end,
    },
    -- 悬崖
    [BattleMapType.eMap19] = {
        files = {"map/changjing_xuanya_jinjiang_yun.png", "map/changjing_xuanya_jinjiang_dimian.png", "map/changjing_xuanya_jinjiang_shan.png", "map/changjing_xuanya_jinjiang_wu.png", "map/changjing_xuanya_jinjiang_yuanshan.jpg", "map/changjing_xuanya_jinjiang.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_xuanya_jinjiang_yun.png")
            cloud_Sprite:setPosition(HeightPos(568, 600))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            local shanSprite = cc.Sprite:create("map/changjing_xuanya_jinjiang_shan.png")
            shanSprite:setPosition(HeightPos(568, 430))
            shanSprite:setScale(Adapter.HeightScale)
            layer:addChild(shanSprite, 1)

            local cloud_Sprite2 = ScrollSprite:create(12, 0, "map/changjing_xuanya_jinjiang_wu.png")
            cloud_Sprite2:setPosition(HeightPos(568, 487))
            cloud_Sprite2:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite2, 1)

            return {"map/changjing_xuanya_jinjiang_yuanshan.jpg", nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_xuanya_jinjiang_dimian.png"
        end,
        foreground = function(layer)
            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return "map/changjing_xuanya_jinjiang"
        end,
    },
    -- 雪林
    [BattleMapType.eMap20] = {
        files = {"map/changjing_xuelin_zhongjing.png", "map/changjing_xueling_jinjing.png", "map/changjing_xueling_qianjing.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_xuelin_zhongjing.png"
        end,
        foreground = function(layer)
            local shanSprite = cc.Sprite:create("map/changjing_xueling_qianjing.png")
            shanSprite:setPosition(HeightPos(display.cx, display.top))
            shanSprite:setAnchorPoint(cc.p(0.5, 1))
            shanSprite:setScale(Adapter.HeightScale)
            layer:addChild(shanSprite, 1)

            addSnowEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return "map/changjing_xueling_jinjing"
        end,
    },
    -- 钟乳洞
    [BattleMapType.eMap21] = {
        files = {"map/ui_effect_yangguangxieshe", "map/changjing_zhongrudong_zhongjing.jpg", "map/changjing_zhongrudong_qianjing.png", "map/changjing_effect_dishui.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_zhongrudong_zhongjing.jpg"
        end,
        foreground = function(layer)
            addSunLightB({parent = layer, pos = HeightPos(650, 420), rotationY = true})

            local qianJingSprite = cc.Sprite:create("map/changjing_zhongrudong_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            local function completeListenerFunc(p)
                local delayTime = math.random(0.1, 2)
                performWithDelay(layer, function()
                    SkeletonAnimation.action({skeleton = p.self , action = "animation", loop = false})
                end, delayTime)
            end
            local function addShuidiEffect(pos)
                local maopao = ui.newEffect({
                    parent = qianJingSprite,
                    effectName = "map/changjing_effect_dishui",
                    position = pos,
                    loop = false,
                    scale = Adapter.HeightScale,
                    endRelease = false,
                    completeListener = completeListenerFunc
                })

                maopao:setLocalZOrder(1)
            end

            addShuidiEffect(cc.p(571, -5))

            return nil
        end,
    },
    -- 农田
    [BattleMapType.eMap22] = {
        files = {"map/ui_effect_guangsu", "map/changjing_nongtian_houjing_tiankong.png", "map/changjing_nongtian_houjing_tiankong_yunceng01.png", "map/changjing_nongtian_houjing_tiankong_yunceng02.png", "map/changjing_nongtian_zhongjing.png", "map/changjing_nongtian_jinjing"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_nongtian_houjing_tiankong_yunceng01.png")
            cloud_Sprite:setPosition(HeightPos(568, 562))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_nongtian_houjing_tiankong.png", nil}
        end,
        background = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_nongtian_houjing_tiankong_yunceng02.png")
            cloud_Sprite:setPosition(HeightPos(568, 555))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return "map/changjing_nongtian_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightHalo({parent = layer, pos = HeightPos(30, 600)})

            return "map/changjing_nongtian_jinjing"
        end,
    },
    -- 花海草原
    [BattleMapType.eMap23] = {
        files = {"map/ui_effect_guangsu", "map/changjing_huahaicaoyuan_huojing_tiankong.png", "map/changjing_huahaicaoyuan_houjing_yunceng.png", "map/changjing_huahaicaoyuan_zhongjing.png", "map/chanjing_huahaicaoyuan_qianjing"},
        farground = function(layer)
            local yuanJingSprite = cc.Sprite:create("map/changjing_huahaicaoyuan_huojing_tiankong.png")
            yuanJingSprite:setPosition(display.cx, display.top)
            yuanJingSprite:setAnchorPoint(cc.p(0.5, 1))
            yuanJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(yuanJingSprite, 1)

            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_huahaicaoyuan_houjing_yunceng.png")
            cloud_Sprite:setPosition(HeightPos(568, 579))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {nil, nil}
        end,
        background = function(layer)

            return "map/changjing_huahaicaoyuan_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightHalo({parent = layer, pos = HeightPos(30, 600)})

            return "map/chanjing_huahaicaoyuan_qianjing", "qianjing"
        end,
    },
    -- 斗牙王之墓
    [BattleMapType.eMap24] = {
        files = {"map/changjing_douyawangzhimu_yuanjing_yun.png", "map/changjing_douyawangzhimu_yuanjing_shan.png", "map/changjing_douyawangzhimu_zhongjing_zhuti_01.png", "map/changjing_douyawangzhimu_yuanjing_tian.png", "map/changjing_douyawangzhimu_zhongjing_dimian.png", "map/changjing_douyawangzhimu_qianjing_01.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_douyawangzhimu_yuanjing_yun.png")
            cloud_Sprite:setPosition(display.cx, display.top)
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            local yuanJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_yuanjing_shan.png")
            yuanJingSprite:setPosition(display.cx, display.top)
            yuanJingSprite:setAnchorPoint(cc.p(0.5, 1))
            yuanJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(yuanJingSprite, 1)

            -- 主体
            local yuanJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_zhongjing_zhuti_01.png")
            yuanJingSprite:setPosition(HeightPos(0, 640))
            yuanJingSprite:setAnchorPoint(cc.p(0, 1))
            yuanJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(yuanJingSprite, 1)

            return {"map/changjing_douyawangzhimu_yuanjing_tian.png", nil}
        end,
        background = function(layer)
            return "map/changjing_douyawangzhimu_zhongjing_dimian.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_qianjing_01.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            return nil
        end,
    },
    -- 黄土高坡
    [BattleMapType.eMap25] = {
        files = {"map/changjing_douyawangzhimu_yuanjing_yun.png", "map/changjing_douyawangzhimu_yuanjing_shan.png", "map/changjing_douyawangzhimu_zhongjing_zhuti_02.png", "map/changjing_douyawangzhimu_yuanjing_tian.png", "map/changjing_douyawangzhimu_zhongjing_dimian.png", "map/changjing_douyawangzhimu_qianjing_02.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_douyawangzhimu_yuanjing_yun.png")
            cloud_Sprite:setPosition(display.cx, display.top)
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            local yuanJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_yuanjing_shan.png")
            yuanJingSprite:setPosition(display.cx, display.top)
            yuanJingSprite:setAnchorPoint(cc.p(0.5, 1))
            yuanJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(yuanJingSprite, 1)

            -- 主体
            local yuanJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_zhongjing_zhuti_02.png")
            yuanJingSprite:setPosition(HeightPos(0, 640))
            yuanJingSprite:setAnchorPoint(cc.p(0, 1))
            yuanJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(yuanJingSprite, 1)

            return {"map/changjing_douyawangzhimu_yuanjing_tian.png", nil}
        end,
        background = function(layer)
            return "map/changjing_douyawangzhimu_zhongjing_dimian.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_douyawangzhimu_qianjing_02.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            return nil
        end,
    },
    -- 雷之丘陵
    [BattleMapType.eMap26] = {
        files = {"map/changjing_leizhiqiuling_houjing_tiankong.png", "map/changjing_leizhiqiuling_houjing_yunceng.png", "map/changjing_leizhiqiuling_zhongjing.png", "map/changjing_leizhiqiuling_qianjing.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_leizhiqiuling_houjing_yunceng.png")
            cloud_Sprite:setPosition(HeightPos(568, 579))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_leizhiqiuling_houjing_tiankong.png", nil}
        end,
        background = function(layer)
            addRainWaveEffect({parent = layer})

            return "map/changjing_leizhiqiuling_zhongjing.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_leizhiqiuling_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})

            return nil
        end,
    },
    -- 逆发结罗
    [BattleMapType.eMap27] = {
        files = {"map/changjing_leizhiqiuling_houjing_tiankong.png", "map/changjing_leizhiqiuling_houjing_yunceng.png", "map/changjing_leizhiqiuling_zhongjing_guang.png", "map/changjing_leizhiqiuling_zhongjing.png", "map/changjing_leizhiqiuling_qianjing.png", "map/changjing_leizhiqiuling_zhongjing_nifajieluo.png", "map/changjing_leizhiqiuling_qianjing_gutou.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_leizhiqiuling_houjing_yunceng.png")
            cloud_Sprite:setPosition(HeightPos(568, 579))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_leizhiqiuling_houjing_tiankong.png", nil}
        end,
        background = function(layer)
            local shuJingSprite = cc.Sprite:create("map/changjing_leizhiqiuling_zhongjing_nifajieluo.png")
            shuJingSprite:setPosition(display.cx, display.top)
            shuJingSprite:setAnchorPoint(cc.p(0.5, 1))
            shuJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(shuJingSprite, 1)

            local hongguangSprite = cc.Sprite:create("map/changjing_leizhiqiuling_zhongjing_guang.png")
            hongguangSprite:setPosition(display.cx, display.top)
            hongguangSprite:setAnchorPoint(cc.p(0.5, 1))
            hongguangSprite:setScale(Adapter.HeightScale)
            layer:addChild(hongguangSprite, 1)

            bd.blinkEffect({node = hongguangSprite})

            addRainWaveEffect({parent = layer})

            return "map/changjing_leizhiqiuling_zhongjing.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_leizhiqiuling_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            local qianJingGutouSprite = cc.Sprite:create("map/changjing_leizhiqiuling_qianjing_gutou.png")
            qianJingGutouSprite:setPosition(HeightPos(584, 0))
            qianJingGutouSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingGutouSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingGutouSprite, 1)

            bd.blinkEffect({node = qianJingGutouSprite})

            addRainEffect({parent = layer, pos = cc.p(display.cx, display.top)})
            return nil
        end,
    },
    -- 石林
    [BattleMapType.eMap28] = {
        files = {"map/changjing_shilin_houjing_tiankong.png", "map/changjing_shilin_qianjing.png", "map/changjing_shilin_zhongjing_yunceng.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_shilin_zhongjing_yunceng.png")
            cloud_Sprite:setPosition(HeightPos(561, 571))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_shilin_houjing_tiankong.png", nil}
        end,
        background = function(layer)
            return "map/changjing_shilin_qianjing.png"
        end,
        foreground = function(layer)
            return nil
        end,
    },
    -- 庭院
    [BattleMapType.eMap29] = {
        files = {"map/ui_effect_yangguangxieshe", "map/changjing_tingyuan_zhongjing.png", "map/changjing_tingyuan_houjing_yun.png", "map/changjing_tingyuan_houjing.png", "map/changjing_tingyuan_zhongjing_wuqi.png", "map/changjing_tingyuan_qianjing.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_tingyuan_houjing_yun.png")
            cloud_Sprite:setPosition(HeightPos(543, 530))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_tingyuan_houjing.png", nil}
        end,
        background = function(layer)
            local cloud_Sprite = ScrollSprite:create(32, 0, "map/changjing_tingyuan_zhongjing_wuqi.png")
            cloud_Sprite:setPosition(HeightPos(568, 370))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return "map/changjing_tingyuan_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightB({parent = layer, pos = HeightPos(630, 320), rotationY = false})

            local qianJingSprite = cc.Sprite:create("map/changjing_tingyuan_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            return nil
        end,
    },
    -- 异界
    [BattleMapType.eMap30] = {
        files = {"map/changjing_yijie_houjing_xingxing.png", "map/changjing_yijie_houjing_xuanwo.png", "map/changjing_yijie_houjing.png", "map/changjing_yijie_zhongjing.png", "map/changjing_yijie_qianjing.png"},
        farground = function(layer)
            local shanSprite = cc.Sprite:create("map/changjing_yijie_houjing_xingxing.png")
            shanSprite:setPosition(HeightPos(568, 571))
            shanSprite:setScale(Adapter.HeightScale)
            layer:addChild(shanSprite, 1)
            shanSprite:runAction(cc.RepeatForever:create(cc.RotateBy:create(0.3, 1)))

            local shanSprite2 = cc.Sprite:create("map/changjing_yijie_houjing_xuanwo.png")
            shanSprite2:setPosition(HeightPos(568, 571))
            shanSprite2:setScale(Adapter.HeightScale)
            layer:addChild(shanSprite2, 1)
            shanSprite2:runAction(cc.RepeatForever:create(cc.RotateBy:create(0.3, 1)))

            return {"map/changjing_yijie_houjing.png", nil}
        end,
        background = function(layer)
            return "map/changjing_yijie_zhongjing.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_yijie_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            return nil
        end,
    },
    -- 樱花林地
    [BattleMapType.eMap31] = {
        files = {"map/ui_effect_yangguangxieshe", "map/changjing_yinghua_qianjing.png" },
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_yinghua_yun2.png")
            cloud_Sprite:setPosition(cc.p(display.cx, display.top))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_yinghua_yun1.png", nil}
        end,
        background = function(layer)
            return "map/changjing_yinghua_bg.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_yinghua_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)

            addSunLightB({parent = layer, pos = HeightPos(650, 320)})

            return nil
        end,
    },
    -- 瀑布
    [BattleMapType.eMap32] = {
        files = {"map/ui_effect_yangguangxieshe", "map/changjing_pubu_zhongjing.png", "map/changjing_pubu_yuanjing_yun.png", "map/changjing_pubu_yuanjing_tiankong.png", "map/changjing_effect_pubu.png"},
        farground = function(layer)
            local cloud_Sprite = ScrollSprite:create(12, 0, "map/changjing_pubu_yuanjing_yun.png")
            cloud_Sprite:setPosition(HeightPos(480, 640))
            cloud_Sprite:setAnchorPoint(cc.p(0.5, 1))
            cloud_Sprite:setScale(Adapter.HeightScale)
            layer:addChild(cloud_Sprite, 1)

            return {"map/changjing_pubu_yuanjing_tiankong.png", nil}
        end,
        background = function(layer)
            local pubuEffect = ui.newEffect({
                parent = layer,
                effectName = "map/changjing_effect_pubu",
                position = HeightPos(497, 525),
                loop = true,
                scale = Adapter.HeightScale,
                endRelease = true
            })
            pubuEffect:setLocalZOrder(1)

            return "map/changjing_pubu_zhongjing.png"
        end,
        foreground = function(layer)
            addSunLightB({parent = layer, pos = HeightPos(805, 400)})

            return nil
        end,
    },
    -- 血战金库
    [BattleMapType.eMap33] = {
        files = {"map/changjing_xuezhanjinku_houjing.png", "map/changjing_xuezhanjinku_qianjing.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            return "map/changjing_xuezhanjinku_houjing.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_xuezhanjinku_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)
            return nil
        end,
    },
    -- 熔岩
    [BattleMapType.eMap34] = {
        files = {"map/changjing_rongyan_zhongjing.png", "map/changjing_rongyan_qianjing.png", "map/changjing_rongyan_zhongjing_yanjing.png", "map/changjing_rongyan_houjing_yan.png"},
        farground = function(layer)
            return {nil, nil}
        end,
        background = function(layer)
            local yanSprite = cc.Sprite:create("map/changjing_rongyan_houjing_yan.png")
            yanSprite:setPosition(HeightPos(402, 603))
            yanSprite:setScale(Adapter.HeightScale)
            layer:addChild(yanSprite, 1)

            --
            local quad = cc.ParticleSystemQuad:create("effect_ui_zhangjie_smoke.plist")
            quad:setPosition(HeightPos(390, 606))

            layer:addChild(quad, 1)


            local yanjiang = cc.Sprite:create("map/changjing_rongyan_zhongjing_yanjing.png")
            yanjiang:setPosition(HeightPos(583, 509))
            yanjiang:setScale(Adapter.HeightScale)
            layer:addChild(yanjiang, 1)

            bd.blinkEffect({node = yanjiang, minOpacity = 210, maxOpacity = 255})

            return "map/changjing_rongyan_zhongjing.png"
        end,
        foreground = function(layer)
            local qianJingSprite = cc.Sprite:create("map/changjing_rongyan_qianjing.png")
            qianJingSprite:setPosition(display.cx, 0)
            qianJingSprite:setAnchorPoint(cc.p(0.5, 0))
            qianJingSprite:setScale(Adapter.HeightScale)
            layer:addChild(qianJingSprite, 1)
            return nil
        end,
    },
}

function BattleMap:createMap(time , callback)
    local mapId = nil
    if BattleData.battle.params.mapId then
      mapId = BattleData.battle.params.mapId
    elseif BattleData.battle.params.guider then
      mapId = BattleData.battle.params.guider.map
    elseif BattleData.battle.params.data then
      mapId = BattleData.battle.params.data.map
    end

    if not mapId then
        local randNum = math.random(1, table.nums(BattleMapType))
        for i , v in pairs(BattleMapType) do
            randNum = randNum - 1
            if 0 == randNum then
                mapId = v
            end
        end
    end

    if mapId == BattleMapType.eMap24 or
        mapId == BattleMapType.eMap10 or
        mapId == BattleMapType.eMap27 or
        mapId == BattleMapType.eMap1 then
        mapId = BattleMapType.eMap15
    end

    local function fadeOutNode(node)
        if not node or tolua.isnull(node) then return end
        node:stopAllActions()
        for i , v in pairs(node:getChildren()) do
            if v and not tolua.isnull(v) then
                v:stopAllActions()
                if v.stopSystem then
                    pcall(function() v:stopSystem() end)
                end
                v:runAction(cc.Sequence:create({
                    cc.FadeOut:create(time or 0.5),
                }))
            end
        end
        BattleData.battle.layer:runAction(cc.Sequence:create({
            cc.DelayTime:create(time or 0.5),
            cc.CallFunc:create(function( ... )
                if node and not tolua.isnull(node) then
                    node:removeFromParent()
                end
            end)
        }))
    end

    if time and callback then
        if BattleData.battle.layer.farground then
            fadeOutNode(BattleData.battle.layer.farground)
        end
        if BattleData.battle.layer.background then
            fadeOutNode(BattleData.battle.layer.background)
        end
        if BattleData.battle.layer.foreground then
            fadeOutNode(BattleData.battle.layer.foreground)
        end
    end

    --远景
    BattleData.battle.layer.farground = self:farground(mapId)
    --背景
    BattleData.battle.layer.background = self:background(mapId)
    --近景
    BattleData.battle.layer.foreground = self:foreground(mapId)

    local function fadeInNode(node)
        for i , v in pairs(node:getChildren()) do
            v:setOpacity(0)
            v:runAction(cc.Sequence:create({
                cc.FadeIn:create(time or 0.5),
            }))
        end
    end

    if time and callback then
        fadeInNode(BattleData.battle.layer.farground)
        fadeInNode(BattleData.battle.layer.background)
        fadeInNode(BattleData.battle.layer.foreground)

        BattleData.battle.layer:runAction(cc.Sequence:create({
            cc.DelayTime:create(time or 0.5),
            cc.CallFunc:create(callback)
        }))
    end
end


-- 宽屏(>16:9，如20:9手机或宽屏桌面窗口)横向拉满显示区域，消除战斗地图左右黑边
local function fitWideLayerToDisplay(layer)
    if not layer then return end
    local hScale = tonumber(Adapter and Adapter.HeightScale) or 1
    local wScale = tonumber(Adapter and Adapter.WidthScale) or 1
    if hScale > 0 and wScale > hScale then
        local ratioX = wScale / hScale
        layer:setScaleX(ratioX)
        layer:setPositionX(display.cx * (1 - ratioX))
    end
end

--远景
function BattleMap:farground(mapId)
    local farground = cc.Node:create()
    BattleData.battle.layer:addChild(farground , bd.BattleLayerZorder.eFarGround)
    --farground:setScale(bd.AutoScaleX)

    local map = BattleConfigMap[mapId]
    if (map and map.farground) then
        local fargoundFiles = map.farground(farground)

        -- 远景背景
        if fargoundFiles[1] ~= nil then
            local farBgSprite = cc.Sprite:create(fargoundFiles[1])
            farBgSprite:setPosition(cc.p(display.cx, display.top))
            farBgSprite:setAnchorPoint(cc.p(0.5, 1))
            farBgSprite:setScale(Adapter.HeightScale)
            farground:addChild(farBgSprite)
        end
    end
    fitWideLayerToDisplay(farground)
    return farground
end

--背景
function BattleMap:background(mapId)
    local backgroud = cc.Node:create()
    BattleData.battle.layer:addChild(backgroud , bd.BattleLayerZorder.eBackGround)
    --backgroud:setScale(bd.AutoScaleX)

    local map = BattleConfigMap[mapId]
    if (map and map.background) then
        local backgroundImage = map.background(backgroud)

        -- 地图背景
        local map_sprite = cc.Sprite:create(backgroundImage)
        map_sprite:setPosition(cc.p(display.cx, 0))
        map_sprite:setAnchorPoint(cc.p(0.5, 0))
        map_sprite:setScale(Adapter.HeightScale)
        backgroud:addChild(map_sprite)
    end
    fitWideLayerToDisplay(backgroud)
    return backgroud
end

--近景
function BattleMap:foreground(mapId)
    local foreground = cc.Node:create()
    BattleData.battle.layer:addChild(foreground , bd.BattleLayerZorder.eForeGround)
    --foreground:setScale(bd.AutoScaleX)

    local map = BattleConfigMap[mapId]
    if (map and map.foreground) then
        local foregroundAniFile, aniName = map.foreground(foreground)

        if foregroundAniFile ~= nil then
            local effect =  SkeletonAnimation.create({file = foregroundAniFile , parent = foreground ,
                                             position = cc.p(display.cx, 0) , scale = Adapter.HeightScale})

            SkeletonAnimation.action({skeleton = effect , action = aniName or "animation", loop = true})
        end
    end
    fitWideLayerToDisplay(foreground)
    return foreground
end

--人物第一次入场动作
--[[
	params:
		callback
	return:
		NULL
]]
function BattleMap:HeroMoveAction_firstStage(params)
	local teammates = {}
	local enemies = {}
	for i , v in pairs(BattleData.stage.nodeList or {}) do
		v:setPosition(cc.p(2000*bd.AutoScaleX , 2000 * bd.AutoScaleY))
		if v.config and v.config.standType == bd.StandType.eTeammate then
			table.insert(teammates, v)
		elseif v.config and v.config.standType == bd.StandType.eEnemy then
			table.insert(enemies, v)
		end
	end

	local finished = false
	local function finishOnce()
		if finished then return end
		finished = true
		for _, v in pairs(BattleData.stage.nodeList or {}) do
			if v and not (tolua and tolua.isnull and tolua.isnull(v)) and v.config and bd.BattlePos and bd.BattlePos[v.config.idx] then
				local px = v:getPositionX()
				if px > bd.width + 500 or px < -500 then
					v:setNodeVisible(true)
					v:setPosition3D(bd.getBattlePos(v.config.idx))
				end
			end
		end
		if params and params.callback then
			params.callback()
		end
	end

	local total = #teammates + #enemies
	if total == 0 then
		finishOnce()
		return
	end

	local spd = math.max(1, tonumber(BattleData.game.speed) or 1)
	local function onOneDone()
		total = total - 1
		if total <= 0 then
			finishOnce()
		end
	end

	BattleData.battle.layer:runAction(cc.Sequence:create({
		cc.CallFunc:create(function( ... )
			for _, v in ipairs(teammates) do
				require("ComBattle.BattleFigureEntry").exec[bd.EntryType.eJumpLeft]({
		            isOut = false,
		            node = v,
		            time = 0.5 / spd,
		            callback = onOneDone,
				})
			end
		end),
		cc.DelayTime:create(1),
		cc.CallFunc:create(function( ... )
			for _, v in ipairs(enemies) do
	    		require("ComBattle.BattleFigureEntry").exec[bd.EntryType.eJumpRight]({
		            isOut = false,
		            node = v,
		            time = 0.5 / spd,
		            callback = onOneDone,
				})
			end
		end),
	}))

	performWithDelay(BattleData.battle.layer, finishOnce, 2.2)
end

--人物第二关（及以后关卡）的入场动作
--[[
	params:
		callback
	return:
		NULL
]]
function BattleMap:HeroMoveAction_secondStage(params)
	local enemies = {}
	for i , v in pairs(BattleData.stage.nodeList or {}) do
		if v.config and v.config.standType == bd.StandType.eEnemy then
			table.insert(enemies, v)
		end
	end

	local finished = false
	local function finishOnce()
		if finished then return end
		finished = true
		if params and params.callback then
			params.callback()
		end
	end

	local idx = #enemies
	if idx == 0 then
		finishOnce()
		return
	end

	local spd = math.max(1, tonumber(BattleData.game.speed) or 1)
	for _, v in ipairs(enemies) do
		require("ComBattle.BattleFigureEntry").exec[bd.EntryType.eJumpRight]({
            isOut = false,
            node = v,
            time = 0.5 / spd,
            callback = function( ... )
            	idx = idx - 1
            	if idx <= 0 then
            		finishOnce()
            	end
            end
		})
	end

	performWithDelay(BattleData.battle.layer, finishOnce, 1.5)
end

--敌人已入场 我方人物入场动作
--[[
	params:
		callback
	return:
		NULL
]]
function BattleMap:HeroMoveAction_thirdStage(params)
	local teammates = {}
	for i , v in pairs(BattleData.stage.nodeList or {}) do
		if v.config and v.config.standType == bd.StandType.eTeammate then
			v:setPosition(cc.p(2000*bd.AutoScaleX , 2000 * bd.AutoScaleY))
			table.insert(teammates, v)
		end
	end

	local finished = false
	local function finishOnce()
		if finished then return end
		finished = true
		if params and params.callback then
			params.callback()
		end
	end

	local total = #teammates
	if total == 0 then
		finishOnce()
		return
	end

	local spd = math.max(1, tonumber(BattleData.game.speed) or 1)
	BattleData.battle.layer:runAction(cc.Sequence:create({
		cc.CallFunc:create(function( ... )
			for _, v in ipairs(teammates) do
				require("ComBattle.BattleFigureEntry").exec[bd.EntryType.eJumpLeft]({
		            isOut = false,
		            node = v,
		            time = 0.5 / spd,
		            callback = function( ... )
		            	total = total - 1
		            	if total <= 0 then
		            		finishOnce()
		            	end
		            end
				})
			end
		end)
	}))

	performWithDelay(BattleData.battle.layer, finishOnce, 1.5)
end

return BattleMap