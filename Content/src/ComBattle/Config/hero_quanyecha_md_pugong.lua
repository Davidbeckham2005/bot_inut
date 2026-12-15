--
--[[
InuYasha Minh Đạo Tàn Nguyệt Phá — Đánh thường tầm xa tại chỗ (moveType = 0):
Đứng tại chỗ vung Thiết Toái Nha Đen phóng lưỡi liềm Minh Đạo nhỏ theo đường thẳng xuyên hàng dọc địch.
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
]]
local function launch_meido_slash(params, isExplodeMode)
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
    local startX = fromPos.x + dir * 88 * bd.MinScale
    local startY = fromPos.y + 12 * bd.MinScale
    local startZ = fromPos.z or 0
    local travelTime = 0.16
    local callbackFired = false

    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local endX = targetPos.x
        local endY = targetPos.y + 12 * bd.MinScale
        local endZ = targetPos.z or 0
        local delay = (i - 1) * 0.05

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

        table.insert(seq, cc.CallFunc:create(function()
            local proj = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_quanyecha_md_crescent",
                animation  = "pugong_fly",
                scale      = bd.MinScale * 0.92,
                position3D = cc.vec3(startX, startY, startZ),
                rotationY  = rotY,
                rotationZ  = angleDeg * 0.4,
            })
            if proj then
                proj:setLocalZOrder(-math.min(startY, endY) + 5)
                proj:runAction(cc.Sequence:create(
                    cc.MoveTo:create(travelTime, cc.vec3(endX, endY, endZ)),
                    cc.FadeOut:create(0.06),
                    cc.RemoveSelf:create()
                ))
            end

            if i == 1 then
                bd.audio_playEffect("effect_c_dongwu.mp3")
            end
        end))

        table.insert(seq, cc.DelayTime:create(travelTime))
        table.insert(seq, cc.CallFunc:create(function()
            local hitFx = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_quanyecha_md_crescent",
                animation     = "impact",
                scale         = bd.MinScale * 0.78,
                position3D    = targetPos,
                rotationY     = rotY,
                eventListener = (not isExplodeMode) and function(p)
                    local value = bd.checkActionType_daji(p and p.event and p.event.stringValue or "")
                    if value and params.attackCallback then
                        params.attackCallback(value, af)
                    end
                end or nil,
            })
            if hitFx then
                hitFx:setLocalZOrder(-targetPos.y + 3)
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
    res = {"effect_quanyecha_md_crescent", },
    audio = {"effect_c_dongwu.mp3"},
    explode = function(params)
        launch_meido_slash(params, true)
    end,
    excute = function(params)
        launch_meido_slash(params, false)
    end,
}

return skill
