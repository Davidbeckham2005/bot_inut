--
--[[
InuYasha Minh Đạo Tàn Nguyệt Phá — Nộ kỹ hàng dọc:
Phóng chuỗi 3 lưỡi liềm Minh Đạo (lõi đen tinh vân, viền sáng tím-trắng) bay thẳng theo một đường thẳng
từ Thiết Toái Nha Đen xuyên qua toàn bộ hàng dọc địch (mục tiêu trước -> mục tiêu sau), gây nổ khe nứt không gian.
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
]]
local function skill_func(params)
    local nodeParent = BattleData.battle.layer.plant
    if not nodeParent or not params.to or #params.to == 0 then
        if params.attackCallback then
            params.attackCallback(1)
        end
        return
    end

    local fromPos = bd.getBattlePos(params.from)
    local target1, target2, row1, row2 = bd.colPosition(params.to)
    local row1Pos = bd.getBattlePos(row1)
    local row2Pos = bd.getBattlePos(row2)
    local dir = (params.from > 6) and -1 or 1
    local rotY = (params.from > 6) and 180 or nil

    -- Đường thẳng chuẩn xuyên qua hàng dọc địch (từ trước kiếm InuYasha -> tiền quân -> hậu quân -> xuyên qua sau)
    local startX = fromPos.x + dir * 85 * bd.MinScale
    local startY = row1Pos.y
    local endX = row2Pos.x + dir * 135 * bd.MinScale
    local endY = row2Pos.y + (row2Pos.y - row1Pos.y) * 0.35
    local startZ = fromPos.z or 0
    local endZ = row2Pos.z or startZ

    local dx = endX - startX
    local dy = endY - startY
    local angleDeg = -math.deg(math.atan2(dy, math.abs(dx) > 1 and math.abs(dx) or 1))
    if dir < 0 then
        angleDeg = -angleDeg
    end

    local waveWeights = {0.35, 0.35, 0.30}
    local waveScales  = {0.86, 1.00, 1.16}
    local travelTime  = 0.32
    local hitDelay    = 0.13
    local delivered   = 0

    local actionArray = {}
    for wIdx = 1, #waveWeights do
        local weight = waveWeights[wIdx]
        local sc = bd.MinScale * waveScales[wIdx]
        local isFinal = (wIdx == #waveWeights)

        table.insert(actionArray, cc.CallFunc:create(function()
            -- 1. Phóng lưỡi liềm Minh Đạo bay thẳng 1 đường xuyên hàng dọc!
            local crescent = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_quanyecha_md_crescent",
                animation  = "fly",
                scale      = sc,
                position3D = cc.vec3(startX, startY, startZ),
                rotationY  = rotY,
                rotationZ  = angleDeg * 0.45,
            })
            if crescent then
                crescent:setLocalZOrder(-math.min(row1Pos.y, row2Pos.y) + 6)
                crescent:runAction(cc.Sequence:create(
                    cc.MoveTo:create(travelTime, cc.vec3(endX, endY, endZ)),
                    cc.FadeOut:create(0.08),
                    cc.RemoveSelf:create()
                ))
            end

            if wIdx == 1 then
                bd.audio_playEffect("effect_s_shashengwan.mp3")
            else
                bd.audio_playEffect("effect_c_dongwu.mp3")
            end

            -- 2. Khi lưỡi liềm quét tới hàng dọc -> nổ khe nứt Minh Đạo trên từng mục tiêu & cộng dồn sát thương đúng 1.0!
            local impactSeq = { cc.DelayTime:create(hitDelay) }
            table.insert(impactSeq, cc.CallFunc:create(function()
                local triggered = false
                for tIdx, af in ipairs(params.to) do
                    local tPos = bd.getBattlePos(af.toPos)
                    local imp = bd.addEffect({
                        parent        = nodeParent,
                        effectName    = "effect_quanyecha_md_crescent",
                        animation     = "impact",
                        scale         = bd.MinScale * (0.88 + 0.08 * wIdx),
                        position3D    = tPos,
                        rotationY     = rotY,
                        eventListener = (tIdx == 1) and function(p)
                            local val = bd.checkActionType_daji(p and p.event and p.event.stringValue or "")
                            if val and (not triggered) and params.attackCallback then
                                triggered = true
                                local chunk = isFinal and math.max(0, 1.0 - delivered) or weight
                                if delivered + chunk > 1.0 then
                                    chunk = math.max(0, 1.0 - delivered)
                                end
                                if chunk > 1e-6 then
                                    delivered = delivered + chunk
                                    params.attackCallback(chunk)
                                end
                            end
                        end or nil,
                    })
                    if imp then
                        imp:setLocalZOrder(-tPos.y + 4)
                    end
                end
            end))
            nodeParent:runAction(cc.Sequence:create(impactSeq))
        end))

        if wIdx < #waveWeights then
            table.insert(actionArray, cc.DelayTime:create(0.12))
        end
    end

    nodeParent:runAction(cc.Sequence:create(actionArray))
end

local skill = {
    res = {"effect_quanyecha_md_crescent", },
    audio = {"effect_s_shashengwan.mp3", "effect_c_dongwu.mp3"},
    excute = function(params)
        skill_func(params)
    end,
}

return skill
