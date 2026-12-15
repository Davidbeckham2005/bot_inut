-- Kagome (Phá Ma Thần Tiễn) — Công Thường: Linh Tiễn Tứ Hồn (bắn lên trời rồi giáng xuống hàng trước)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local fromPos = bd.getBattlePos(params.from)
    local dir = (params.from > 6) and -1 or 1
    local rotY = (params.from > 6) and 180 or nil
    local bowX = fromPos.x + dir * 42 * bd.MinScale
    local bowY = fromPos.y + 98 * bd.MinScale
    local bowZ = fromPos.z or 0

    local bowSeal = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_gewei_pm_vfx",
        animation  = "charge",
        scale      = bd.MinScale * 0.72,
        position3D = cc.vec3(bowX, bowY, bowZ),
        rotationY  = rotY,
        rotationZ  = -60,
    })
    if bowSeal then bowSeal:setLocalZOrder(-fromPos.y + 6) end

    local skyShot = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_gewei_pm_vfx",
        animation  = "arrow_pugong",
        scale      = bd.MinScale * 0.85,
        position3D = cc.vec3(bowX, bowY, bowZ),
        rotationY  = rotY,
        rotationZ  = -66,
    })
    if skyShot then
        skyShot:setLocalZOrder(-fromPos.y + 7)
        skyShot:runAction(cc.Sequence:create(
            cc.MoveTo:create(0.14, cc.vec3(bowX + dir * 150 * bd.MinScale, bowY + 420 * bd.MinScale, bowZ)),
            cc.FadeOut:create(0.04),
            cc.RemoveSelf:create()
        ))
    end
    bd.audio_playEffect("effect_c_gongjian.mp3")

    local dropTime = 0.15
    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local endX = targetPos.x
        local endY = targetPos.y + 38 * bd.MinScale
        local endZ = targetPos.z or bowZ
        local skyX = endX - dir * 125 * bd.MinScale
        local skyY = endY + 400 * bd.MinScale
        local dx = math.abs(endX - skyX)
        local dy = endY - skyY
        local downAngleDeg = -math.deg(math.atan2(dy, dx > 1 and dx or 1))

        local seq = { cc.DelayTime:create(0.12 + (i - 1) * 0.06) }
        table.insert(seq, cc.CallFunc:create(function()
            local arrow = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_gewei_pm_vfx",
                animation  = "arrow_pugong",
                scale      = bd.MinScale * 0.90,
                position3D = cc.vec3(skyX, skyY, endZ),
                rotationY  = rotY,
                rotationZ  = downAngleDeg,
            })
            if arrow then
                arrow:setLocalZOrder(-targetPos.y + 7)
                arrow:runAction(cc.Sequence:create(
                    cc.MoveTo:create(dropTime, cc.vec3(endX, endY, endZ)),
                    cc.FadeOut:create(0.04),
                    cc.RemoveSelf:create()
                ))
            end
        end))
        table.insert(seq, cc.DelayTime:create(dropTime))
        table.insert(seq, cc.CallFunc:create(function()
            local imp = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_gewei_pm_vfx",
                animation     = "impact",
                scale         = bd.MinScale * 0.88,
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
    audio = {"effect_c_gongjian.mp3"},
    excute = function(params) skill_func(params) end,
}
