--
--[[
Sesshomaru Bộc Toái Nha — Nộ kỹ (Original Multi-Layer Bakusaiga Cataclysm):
1. Rút Bộc Toái Nha giơ cao chém dọc xuống -> quét sóng kiếm xanh ngọc & mạng sét ăn mòn ngang toàn bộ hàng trước ("sweep").
2. Giáng trụ tia sét xanh lá từ trời xuống từng mục tiêu hàng trước, kết hợp vòng quang cầu Bộc Toái Nha và vụ nổ ăn mòn dây chuyền ("animation": daji0.4 + daji0.3 + daji0.3 = 1.0).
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

    -- Layer 1: Giant front-row sweeping Bakusaiga emerald wave + sprawling corrosive lightning web
    local _, _, _, col1, col2, col3 = bd.rowPosition(params.to)
    local rowCenter = bd.getBattlePos(col2 or params.to[1].toPos)
    if rowCenter then
        local sweepZOrder = -(bd.getBattlePos(col3 or col2 or params.to[1].toPos).y) + 2
        local sweepFx = bd.addEffect({
            parent     = nodeParent,
            effectName = "effect_shashengwan_btn_cataclysm",
            animation  = "sweep",
            scale      = bd.MinScale,
            position3D = rowCenter,
        })
        if sweepFx then
            sweepFx:setLocalZOrder(sweepZOrder)
        end
    end

    -- Layer 2: Cascading sky-to-ground Bakusaiga lightning pillars + plasma rings + corrosive chain-bursts per target
    local actionArray = {}
    for i, af in ipairs(params.to) do
        table.insert(actionArray, cc.CallFunc:create(function()
            local atkPos = bd.getBattlePos(af.toPos)
            local zorder = -atkPos.y + 3

            local atkEffect = bd.addEffect({
                parent        = nodeParent,
                effectName    = "effect_shashengwan_btn_cataclysm",
                animation     = "animation",
                scale         = bd.MinScale,
                position3D    = atkPos,
                eventListener = function(p)
                    local evStr = p and p.event and p.event.stringValue or ""
                    local value = bd.checkActionType_daji(evStr)
                    if value and params.attackCallback then
                        params.attackCallback(value, af)
                    end
                end,
            })
            if atkEffect then
                atkEffect:setLocalZOrder(zorder)
            end
        end))

        if i < #params.to then
            table.insert(actionArray, cc.DelayTime:create(0.08))
        end
    end

    bd.audio_playEffect("effect_s_shashengwan.mp3")
    bd.audio_playEffect("effect_s_zouji.mp3")
    nodeParent:runAction(cc.Sequence:create(actionArray))
end

local skill = {
    res = {"effect_shashengwan_btn_cataclysm", },
    audio = {"effect_s_shashengwan.mp3", "effect_s_zouji.mp3"},
    excute = function(params)
        skill_func(params)
    end,
}

return skill
