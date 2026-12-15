-- Kagome (Phá Ma Thần Tiễn) — Nộ Kỹ: Phá Ma Thần Tiễn (bắn lên trời -> mưa Thần Tiễn Tứ Hồn giáng xuống hàng trước)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local fromPos = bd.getBattlePos(params.from)
    local dir = (params.from > 6) and -1 or 1
    local rotY = (params.from > 6) and 180 or nil
    local bowX = fromPos.x + dir * 44 * bd.MinScale
    local bowY = fromPos.y + 102 * bd.MinScale
    local bowZ = fromPos.z or 0

    local bowSeal = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_gewei_pm_vfx",
        animation  = "charge",
        scale      = bd.MinScale * 0.95,
        position3D = cc.vec3(bowX, bowY, bowZ),
        rotationY  = rotY,
        rotationZ  = -62,
    })
    if bowSeal then bowSeal:setLocalZOrder(-fromPos.y + 6) end

    local skyShot = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_gewei_pm_vfx",
        animation  = "arrow_sky",
        scale      = bd.MinScale * 0.90,
        position3D = cc.vec3(bowX, bowY, bowZ),
        rotationY  = rotY,
        rotationZ  = -68,
    })
    if skyShot then
        skyShot:setLocalZOrder(-fromPos.y + 7)
        skyShot:runAction(cc.Sequence:create(
            cc.MoveTo:create(0.16, cc.vec3(bowX + dir * 165 * bd.MinScale, bowY + 460 * bd.MinScale, bowZ)),
            cc.FadeOut:create(0.05),
            cc.RemoveSelf:create()
        ))
    end

    bd.audio_playEffect("effect_s_gewei.mp3")
    bd.audio_playEffect("effect_c_gongjian.mp3")

    local dropTime = 0.17
    local rainStartDelay = 0.14
    local subArrows = {
        { ox = -18, oy = 22, delay = 0.00, sc = 1.02 },
        { ox =  22, oy = 48, delay = 0.04, sc = 0.85 },
        { ox = -40, oy = 62, delay = 0.07, sc = 0.78 },
    }

    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local endX = targetPos.x
        local endY = targetPos.y + 42 * bd.MinScale
        local endZ = targetPos.z or bowZ
        local skyX = endX - dir * 135 * bd.MinScale
        local skyY = endY + 440 * bd.MinScale
        local targetDelay = rainStartDelay + (i - 1) * 0.09
        local dx = math.abs(endX - skyX)
        local dy = endY - skyY
        local downAngleDeg = -math.deg(math.atan2(dy, dx > 1 and dx or 1))

        local seq = { cc.DelayTime:create(targetDelay) }
        table.insert(seq, cc.CallFunc:create(function()
            local skySeal = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_gewei_pm_vfx",
                animation  = "charge",
                scale      = bd.MinScale * 0.85,
                position3D = cc.vec3(skyX, skyY - 25 * bd.MinScale, endZ),
                rotationY  = rotY,
                rotationZ  = downAngleDeg,
            })
            if skySeal then skySeal:setLocalZOrder(-targetPos.y + 5) end

            for _, sa in ipairs(subArrows) do
                local aSeq = {}
                if sa.delay > 0 then table.insert(aSeq, cc.DelayTime:create(sa.delay)) end
                table.insert(aSeq, cc.CallFunc:create(function()
                    local sx = skyX + dir * sa.ox * bd.MinScale
                    local sy = skyY + sa.oy * bd.MinScale
                    local tx = endX + dir * (sa.ox * 0.35) * bd.MinScale
                    local ty = endY + (sa.oy * 0.15) * bd.MinScale
                    local arrow = bd.addEffect({
                        parent     = nodeParent,
                        effectName = "effect_gewei_pm_vfx",
                        animation  = "arrow_sky",
                        scale      = bd.MinScale * sa.sc,
                        position3D = cc.vec3(sx, sy, endZ),
                        rotationY  = rotY,
                        rotationZ  = downAngleDeg,
                    })
                    if arrow then
                        arrow:setLocalZOrder(-targetPos.y + 7)
                        arrow:runAction(cc.Sequence:create(
                            cc.MoveTo:create(dropTime, cc.vec3(tx, ty, endZ)),
                            cc.FadeOut:create(0.05),
                            cc.RemoveSelf:create()
                        ))
                    end
                end))
                nodeParent:runAction(cc.Sequence:create(aSeq))
            end
            bd.audio_playEffect("effect_c_gongjian.mp3")
        end))
        table.insert(seq, cc.DelayTime:create(dropTime))
        table.insert(seq, cc.CallFunc:create(function()
            local imp = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_gewei_pm_vfx",
                animation     = "impact",
                scale         = bd.MinScale * 1.08,
                position3D    = targetPos,
                rotationY     = rotY,
                eventListener = function(p)
                    if p and p.event and p.event.stringValue == "daji" and params.attackCallback then
                        params.attackCallback(1, af)
                    end
                end,
            })
            if imp then imp:setLocalZOrder(-targetPos.y + 4) end
        end))
        nodeParent:runAction(cc.Sequence:create(seq))
    end
end

return {
    res = {"effect_gewei_pm_vfx"},
    audio = {"effect_s_gewei.mp3", "effect_c_gongjian.mp3"},
    excute = function(params) skill_func(params) end,
}
