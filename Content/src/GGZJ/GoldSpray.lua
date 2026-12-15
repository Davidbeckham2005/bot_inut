--[[
文件名：GoldSpray
描述：  金币喷涌特效
创建人：yangke (大)
创建时间：2015.03.26
-- ]]

local GoldSpray = class("GoldSpray", function(params)
return cc.ParticleSystemQuad:create()
end)

--[[
-- params:
--  {
--      imageFile = "c_150.png",
--      duration = 2.5,   -- 发射时长, -1表示一直发射
--  }
]]--
function GoldSpray:ctor(params)
    -- 设置为重力加速模式。
    self:setEmitterMode(kCCParticleModeGravity)

    -- 设置重力加速度值。
    self:setGravity(cc.p(0, -1000))

    -- 设置速度及其用于随机初始化的范围值。
    self:setSpeed(680)
    self:setSpeedVar(180)

    -- 设置半径变化值及其用于随机初始化的范围值。
    self:setRadialAccel(0)
    self:setRadialAccelVar(0)

    self:setTangentialAccel(0)
    self:setTangentialAccelVar(0)

    -- 设置起始角度及其用于随机初始化的范围值。
    self:setAngle(90)
    self:setAngleVar(45)

    self:setStartSpin(0)
    self:setStartSpinVar(360)
    self:setEndSpin(0)
    self:setEndSpinVar(360)

    -- 粒子的生命值及其用于随机初始化的范围值。
    self:setLife(3.0)
    self:setLifeVar(0.5)

    self:setStartColor(cc.c4b(255, 255, 255, 255))
    self:setStartColorVar(cc.c4b(0, 0, 0, 0))
    self:setEndColor(cc.c4b(255, 255, 255, 255))
    self:setEndColorVar(cc.c4b(0, 0, 0, 0))

    -- 起始大小及其用于随机初始化的范围值，终止大小指定与起始大小相同，即在更新时不变化。
    self:setStartSize(50)
    self:setStartSizeVar(0)
    self:setEndSize(-1)
    self:setEndSizeVar(0)

    -- 不使用加亮模式。
    self:setBlendAdditive(false)

    -- 发射器的发射速率。
    self:setEmissionRate(30)

    -- 设置发射时间
    self:setDuration(params and params.duration or 2.5)
    -- self:setTotalParticles(100)

    if params and params.imageFile then
        local shareTextureCache = cc.Director:getInstance():getTextureCache()
        self:setTexture(shareTextureCache:addImage(params.imageFile))
    end

    self:resetSystem()
end

return GoldSpray
