-- Naraku (Tứ Hồn Hắc Ám) — Công Thường: Tứ Hồn Hắc Trảo (hàng trước)
local function explode_func(params)
    if params.attackCallback then
        params.attackCallback(1)
    end
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        return
    end
    local rotY = (params.from > 6) and 180 or nil
    if (params.dmgTimes or 1) == 1 then
        bd.audio_playEffect("effect_s_nailuo.mp3")
        for _, af in ipairs(params.to) do
            local targetPos = bd.getBattlePos(af.toPos)
            local eff = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_nailuo_th_vfx",
                animation  = "pugong",
                scale      = bd.MinScale * 0.95,
                position3D = targetPos,
                rotationY  = rotY,
            })
            if eff then eff:setLocalZOrder(-targetPos.y + 4) end
        end
    end
end

local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local rotY = (params.from > 6) and 180 or nil
    bd.audio_playEffect("effect_s_nailuo.mp3")
    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local seq = {}
        if i > 1 then table.insert(seq, cc.DelayTime:create(0.05 * (i - 1))) end
        table.insert(seq, cc.CallFunc:create(function()
            local eff = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_nailuo_th_vfx",
                animation     = "pugong",
                scale         = bd.MinScale * 0.95,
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
    res = {"effect_nailuo_th_vfx"},
    audio = {"effect_s_nailuo.mp3"},
    explode = function(params) explode_func(params) end,
    excute = function(params) skill_func(params) end,
}
