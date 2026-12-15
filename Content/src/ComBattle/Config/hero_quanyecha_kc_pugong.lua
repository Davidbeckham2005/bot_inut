--
--[[
InuYasha Kim Cương Thương Phá — Đánh thường tầm xa tại chỗ (moveType = 0):
Đứng tại chỗ vung Thiết Toái Nha Kim Cương phóng mũi kim cương xuyên thẳng tới cột địch,
sát thương giữ nguyên 100% như đòn cận chiến (0.4 + 0.6 = 1.0 theo event daji của hero_quanyecha_kc).
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
]]

local function launch_diamond_volley(params, isExplodeMode)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then
            params.attackCallback()
        end
        return
    end

    local fromPos = bd.getBattlePos(params.from)
    local dir = (params.from > 6) and -1 or 1
    local rotY = (params.from > 6) and 180 or nil
    local isSecondSlash = (params.dmgTimes == 2)
    local startX = fromPos.x + dir * 95 * bd.MinScale
    local startY = fromPos.y + 62 * bd.MinScale
    local startZ = fromPos.z or 0
    local travelTime = 0.14
    local callbackFired = false

    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local endX = targetPos.x
        local endY = targetPos.y + 52 * bd.MinScale
        local endZ = targetPos.z or 0
        local delay = (i - 1) * 0.055

        local dx = endX - startX
        local dy = endY - startY
        local angleDeg = -math.deg(math.atan2(dy, math.abs(dx) > 1 and math.abs(dx) or 1))
        if dir < 0 then
            angleDeg = -angleDeg
        end

        local seq = {}
        if delay > 0 then
            table.insert(seq, cc.DelayTime:create(delay))
        end

        -- 1. Phóng luồng mảnh kim cương bay từ vị trí đứng của InuYasha tới từng mục tiêu trên cột
        table.insert(seq, cc.CallFunc:create(function()
            local proj = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_quanyecha_kc",
                animation  = "bao",
                scale      = bd.MinScale * (isSecondSlash and 0.62 or 0.56),
                position3D = cc.vec3(startX, startY - 35 * bd.MinScale, startZ),
                rotationY  = rotY,
                rotationZ  = angleDeg * 0.35,
            })
            if proj then
                proj:setLocalZOrder(-math.min(startY, endY) + 4)
                proj:runAction(cc.Sequence:create(
                    cc.MoveTo:create(travelTime, cc.vec3(endX, endY - 35 * bd.MinScale, endZ)),
                    cc.FadeOut:create(0.08),
                    cc.RemoveSelf:create()
                ))
            end

            if i == 1 then
                bd.audio_playEffect("effect_c_dongwu.mp3")
            end
        end))

        -- 2. Chạm mục tiêu -> nổ hiệu ứng chém kim cương & tính sát thương chính xác
        table.insert(seq, cc.DelayTime:create(travelTime))
        table.insert(seq, cc.CallFunc:create(function()
            local impactPos = cc.vec3(endX, endY, endZ)
            local hitEffect = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_quanyecha_kc_pugong",
                scale      = bd.MinScale * 0.92,
                position3D = impactPos,
                rotationY  = rotY,
                rotationZ  = isSecondSlash and 180 or 0,
                eventListener = (not isExplodeMode) and function(p)
                    local value = bd.checkActionType_daji(p.event.stringValue)
                    if value and params.attackCallback then
                        params.attackCallback(value, af)
                    end
                end or nil,
            })
            if hitEffect then
                hitEffect:setLocalZOrder(-targetPos.y + 2)
            end

            if isExplodeMode and (not callbackFired) and params.attackCallback then
                callbackFired = true
                params.attackCallback()
            end
        end))

        nodeParent:runAction(cc.Sequence:create(seq))
    end
end

local skill = {
    res = {"effect_quanyecha_kc", "effect_quanyecha_kc_pugong"},
    audio = {"effect_c_dongwu.mp3"},
    explode = function(params)
        launch_diamond_volley(params, true)
    end,
    excute = function(params)
        launch_diamond_volley(params, false)
    end,
}

return skill
