-- Kaguya (Nguyệt Cung Thiên Nữ) — Nộ Kỹ: Nguyệt Cung Kính Phá (gương vạn hoa vỡ tán xạ hàng sau)
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then params.attackCallback(1) end
        return
    end
    local rotY = (params.from > 6) and 180 or nil
    bd.audio_playEffect("effect_s_shenjiuye.mp3")
    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local seq = { cc.DelayTime:create(0.06 * (i - 1)) }
        table.insert(seq, cc.CallFunc:create(function()
            local imp = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_shenjiuye_nc_vfx",
                animation     = "mirror_shatter",
                scale         = bd.MinScale * 1.08,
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
    res = {"effect_shenjiuye_nc_vfx"},
    audio = {"effect_s_shenjiuye.mp3"},
    excute = function(params) skill_func(params) end,
}
