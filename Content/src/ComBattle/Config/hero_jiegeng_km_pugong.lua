--
--[[
Kikyo Hồng Hạc Tân Niên — Đánh thường (Phụng Hỏa Tiễn):
Tụ vòng kết giới nhỏ trước cung -> phóng Phụng Hỏa Tiễn đỏ-vàng kim bay thẳng tới mục tiêu -> nổ hoa thanh tẩy.
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
]]
local function launch_phoenix_arrow(params, isExplodeMode)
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
    local bowX = fromPos.x + dir * 70 * bd.MinScale
    local bowY = fromPos.y + 56 * bd.MinScale
    local bowZ = fromPos.z or 0
    local travelTime = 0.17
    local callbackFired = false

    local sealFx = bd.addEffect({
        parent     = nodeParent,
        effectName = "effect_jiegeng_km_arrow",
        animation  = "charge",
        scale      = bd.MinScale * 0.78,
        position3D = cc.vec3(bowX, bowY, bowZ),
        rotationY  = rotY,
    })
    if sealFx then
        sealFx:setLocalZOrder(-fromPos.y + 4)
    end

    for i, af in ipairs(params.to) do
        local targetPos = bd.getBattlePos(af.toPos)
        local endX = targetPos.x
        local endY = targetPos.y + 54 * bd.MinScale
        local endZ = targetPos.z or bowZ
        local delay = (i - 1) * 0.05

        local dx = endX - bowX
        local dy = endY - bowY
        local angleDeg = -math.deg(math.atan2(dy, math.abs(dx) > 1 and math.abs(dx) or 1))
        if dir < 0 then
            angleDeg = -angleDeg
        end

        local seq = {}
        if delay > 0 then
            table.insert(seq, cc.DelayTime:create(delay))
        end

        table.insert(seq, cc.CallFunc:create(function()
            local arrow = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_jiegeng_km_arrow",
                animation  = "arrow_pugong",
                scale      = bd.MinScale * 0.86,
                position3D = cc.vec3(bowX, bowY, bowZ),
                rotationY  = rotY,
                rotationZ  = angleDeg,
            })
            if arrow then
                arrow:setLocalZOrder(-math.min(fromPos.y, targetPos.y) + 5)
                arrow:runAction(cc.Sequence:create(
                    cc.MoveTo:create(travelTime, cc.vec3(endX, endY, endZ)),
                    cc.FadeOut:create(0.05),
                    cc.RemoveSelf:create()
                ))
            end
            if i == 1 then
                bd.audio_playEffect("effect_c_gongjian.mp3")
            end
        end))

        table.insert(seq, cc.DelayTime:create(travelTime))
        table.insert(seq, cc.CallFunc:create(function()
            local hitFx = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_jiegeng_km_arrow",
                animation     = "impact",
                scale         = bd.MinScale * 0.78,
                position3D    = targetPos,
                rotationY     = rotY,
                eventListener = (not isExplodeMode) and function(p)
                    local val = bd.checkActionType_daji(p and p.event and p.event.stringValue or "")
                    if val and params.attackCallback then
                        params.attackCallback(val, af)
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
    res = {"effect_jiegeng_km_arrow", },
    audio = {"effect_c_gongjian.mp3"},
    explode = function(params)
        launch_phoenix_arrow(params, true)
    end,
    excute = function(params)
        launch_phoenix_arrow(params, false)
    end,
}

return skill
