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

	local actionArray = {}

	local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)
	local atkPos = bd.getBattlePos(col2)
	local baoZOrder = -bd.getBattlePos(col3).y + 1
	atkPos.x = atkPos.x - 20 * bd.MinScale

	local rotation = cc.vec3(0, 180, 0)
    if params.from < 7 then
        rotation = cc.vec3(0, 0, 0)
        atkPos.x = atkPos.x + 40 * bd.MinScale
    end

    local atkEffect = bd.addEffect({
        parent = nodeParent,
        effectName = "effect_laodongjienan_nuji",
        scale = bd.MinScale,
        position3D = atkPos,
		eventListener = function(p)
            local value = bd.checkActionType_daji(p.event.stringValue)
            if value and params.attackCallback then
                params.attackCallback(value)
            end
		end,
    })
    atkEffect:setLocalZOrder(baoZOrder)

    atkEffect:setRotation3D(rotation)

    bd.audio_playEffect("hero_laodongjienan_nuji.mp3")
end


local skill = {
    res = {"effect_laodongjienan_nuji", },
    audio = {"hero_laodongjienan_nuji.mp3"},
    excute = function(params)
    	skill_func(params)
    end,
}

return skill
