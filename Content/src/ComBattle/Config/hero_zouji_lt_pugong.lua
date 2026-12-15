-- Kanade Hime (Lôi Thần Vũ Cơ) — Công Thường: Lôi Hoa Trảm (hàng sau)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local rotY = (params.from > 6) and 180 or nil
    bd.audio_playEffect("effect_s_zouji.mp3")
    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local seq = {}
        if i > 1 then table.insert(seq, cc.DelayTime:create(0.05 * (i - 1))) end
        table.insert(seq, cc.CallFunc:create(function()
            local eff = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_zouji_lt_vfx",
                animation     = "pugong_orb",
                scale         = bd.MinScale * 0.96,
                position3D    = targetPos,
                rotationY     = rotY,
                eventListener = function(p)
                    if p and p.event and p.event.stringValue == "daji" and params.attackCallback then
                        params.attackCallback(1, af)
                    end
                end,
            })
            if eff then eff:setLocalZOrder(-targetPos.y + 4) end
        end))
        nodeParent:runAction(cc.Sequence:create(seq))
    end
end

return {
    res = {"effect_zouji_lt_vfx"},
    audio = {"effect_s_zouji.mp3"},
    excute = function(params) skill_func(params) end,
}
