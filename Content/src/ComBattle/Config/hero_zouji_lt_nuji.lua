-- Kanade Hime (Lôi Thần Vũ Cơ) — Nộ Kỹ: Lôi Thần Anh Đào (bão sét + cánh hoa anh đào toàn thể)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local fromPos = bd.getBattlePos(params.from)
    local dir = (params.from > 6) and -1 or 1
    local rotY = (params.from > 6) and 180 or nil

    local sweep = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_zouji_lt_vfx",
        animation  = "sakura_sweep",
        scale      = bd.MinScale * 1.15,
        position3D = cc.vec3(fromPos.x + dir * 130 * bd.MinScale, fromPos.y + 65 * bd.MinScale, fromPos.z or 0),
        rotationY  = rotY,
    })
    if sweep then sweep:setLocalZOrder(-fromPos.y + 6) end
    bd.audio_playEffect("effect_s_zouji.mp3")

    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local seq = { cc.DelayTime:create(0.08 + (i - 1) * 0.05) }
        table.insert(seq, cc.CallFunc:create(function()
            local imp = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_zouji_lt_vfx",
                animation     = "storm_bolt",
                scale         = bd.MinScale * 1.05,
                position3D    = targetPos,
                rotationY     = rotY,
                eventListener = function(p)
                    local evStr = (p and p.event and p.event.stringValue) or ""
                    local val = bd.checkActionType_daji(evStr)
                    if not val and (evStr == "daji_1" or evStr == "daji_2") then
                        val = 0.5
                    end
                    if val and params.attackCallback then
                        params.attackCallback(val, af)
                    end
                end,
            })
            if imp then imp:setLocalZOrder(-targetPos.y + 5) end
        end))
        nodeParent:runAction(cc.Sequence:create(seq))
    end
end

return {
    res = {"effect_zouji_lt_vfx"},
    audio = {"effect_s_zouji.mp3"},
    excute = function(params) skill_func(params) end,
}
