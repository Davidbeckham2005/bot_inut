-- Inu Kimi (Nguyệt Thần Hoàng Hậu) — Công Thường: Nguyệt Châu Hồi Sinh (hồi HP đồng đội)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    bd.audio_playEffect("effect_c_huifushengming.mp3")
    for i, af in ipairs(params.to) do
        local atkPos = bd.getBattlePos(af.toPos)
        local seq = {}
        if i > 1 then table.insert(seq, cc.DelayTime:create(0.04 * (i - 1))) end
        table.insert(seq, cc.CallFunc:create(function()
            local eff = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_lingyuexianji_nt_vfx",
                animation     = "orb_heal",
                scale         = bd.MinScale * 1.0,
                position3D    = atkPos,
                eventListener = function(p)
                    if p and p.event and p.event.stringValue == "daji" and params.attackCallback then
                        params.attackCallback(1, af)
                    end
                end,
            })
            if eff then eff:setLocalZOrder(-atkPos.y + 4) end
        end))
        nodeParent:runAction(cc.Sequence:create(seq))
    end
end

return {
    res = {"effect_lingyuexianji_nt_vfx"},
    audio = {"effect_c_huifushengming.mp3"},
    excute = function(params) skill_func(params) end,
}
