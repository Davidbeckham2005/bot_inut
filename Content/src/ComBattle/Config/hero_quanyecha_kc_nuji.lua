--
--[[
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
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
    local rotationY = (params.from > 6) and 180 or nil
    local dir = (params.from > 6) and -1 or 1

    -- Tạo 1 dãy Kim Cương Thương Phá liên tục từ vị trí đứng của InuYasha phóng thẳng
    -- xuyên suốt cả cột địch (từ tiền quân row1 xuyên qua hậu quân row2).
    local startX = fromPos.x + dir * 115 * bd.MinScale
    local startY = fromPos.y
    local endX = row2Pos.x + dir * 35 * bd.MinScale
    local endY = row2Pos.y

    local totalWaves = 6
    local dmgWaves = 4 -- Các đợt 3..6 đánh xuyên cột địch, tổng sát thương đúng bằng 1.0 (200% Công theo mô tả)
    local waveWeight = 1 / dmgWaves
    local deliveredDmg = 0

    local actionArray = {}
    for idx = 1, totalWaves do
        local t = (idx - 1) / (totalWaves - 1)
        -- 2 đợt đầu nối từ trước kiếm InuYasha tới đầu cột địch; 4 đợt sau quét liên tục qua row1 -> row2
        local px, py
        if idx == 1 then
            px = startX
            py = startY + (row1Pos.y - startY) * 0.35
        elseif idx == 2 then
            px = startX + (row1Pos.x - startX) * 0.55
            py = startY + (row1Pos.y - startY) * 0.72
        else
            local colT = (idx - 3) / (totalWaves - 3)
            px = row1Pos.x + (endX - row1Pos.x) * colT
            py = row1Pos.y + (endY - row1Pos.y) * colT
        end

        local wavePos = cc.vec3(px, py, (row1Pos.z or 0) * t + (fromPos.z or 0) * (1 - t))
        local waveScale = bd.MinScale * (0.78 + 0.045 * idx)
        local isDamageWave = (idx >= 3)
        local isFinalWave = (idx == totalWaves)

        table.insert(actionArray, cc.CallFunc:create(function()
            local baoZOrder = -py + 2
            local diZOrder = -py - 1

            local baoEffect = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_quanyecha_kc",
                animation     = "bao",
                scale         = waveScale,
                position3D    = wavePos,
                rotationY     = rotationY,
                eventListener = isDamageWave and function(p)
                    local value = bd.checkActionType_daji(p.event.stringValue)
                    if value and params.attackCallback then
                        local chunk = value * waveWeight
                        if isFinalWave and value > 0.5 then
                            -- Khớp tuyệt đối tổng hệ số = 1.0 trên đợt dứt điểm cuối
                            chunk = math.max(0, 1.0 - deliveredDmg)
                        elseif deliveredDmg + chunk > 1.0 then
                            chunk = math.max(0, 1.0 - deliveredDmg)
                        end
                        if chunk > 1e-6 then
                            deliveredDmg = deliveredDmg + chunk
                            params.attackCallback(chunk)
                        end
                    end
                end or nil,
            })
            if baoEffect then
                baoEffect:setLocalZOrder(baoZOrder)
            end

            local diEffect = bd.addEffect({
                parent     = nodeParent,
                effectName = "effect_quanyecha_kc",
                animation  = "dilie",
                rotationY  = rotationY,
                scale      = waveScale * 0.92,
                position3D = wavePos,
            })
            if diEffect then
                diEffect:setLocalZOrder(diZOrder)
            end

            if idx == 1 or idx == 3 or idx == 5 then
                bd.audio_playEffect("effect_s_shenjiuye.mp3")
            end
        end))

        if idx < totalWaves then
            table.insert(actionArray, cc.DelayTime:create(0.065))
        end
    end

    nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_quanyecha_kc", },
audio = {"effect_s_shenjiuye.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
