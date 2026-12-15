-- Tứ Đấu Thần (Thiên Ma Chiến Giáp) — Nộ Kỹ: Thiên Ma Tứ Trảm (chữ thập dung nham bùng nổ x3 ngẫu nhiên)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local rotY = (params.from > 6) and 180 or nil
    bd.audio_playEffect("effect_sidoushen_nuji.mp3")
    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local seq = { cc.DelayTime:create(0.08 * (i - 1)) }
        table.insert(seq, cc.CallFunc:create(function()
            local imp = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_sidoushen_tm_vfx",
                animation     = "cross_slash",
                scale         = bd.MinScale * 1.12,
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
    res = {"effect_sidoushen_tm_vfx"},
    audio = {"effect_sidoushen_nuji.mp3"},
    excute = function(params) skill_func(params) end,
}
