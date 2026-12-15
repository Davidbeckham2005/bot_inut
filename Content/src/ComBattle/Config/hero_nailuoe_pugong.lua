-- 近战单体攻击实现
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
	params.attackCallback(1)

	local tmpShake = {0, -35, 0, 1}

    bd.shakeTimes({node = cc.Camera:getDefaultCamera(),
        time = 3,
        direction = cc.vec3(rotationY and -tonumber(tmpShake[1]) or tonumber(tmpShake[1]), rotationX and -tonumber(tmpShake[2]) or tonumber(tmpShake[2]), tonumber(tmpShake[3])),
        duration = 0.1
    })
end


-- 爆炸效果实现
--[[
	params:
		from 			人物节点
		to 				攻击的对象
		effectPos 		攻击目标位置
		attackCallback  伤害结算函数
	return:
		NULL
]]
local function explode_func(params)
	params.attackCallback()

	local tmpShake = {0, -35, 0, 1}

    bd.shakeTimes({node = BattleData.battle.layer,
        time = 3,
        direction = cc.vec3(rotationY and -tonumber(tmpShake[1]) or tonumber(tmpShake[1]), rotationX and -tonumber(tmpShake[2]) or tonumber(tmpShake[2]), tonumber(tmpShake[3])),
        duration = 0.1
    })

    if params.dmgTimes == 1 then
    	bd.audio_playEffect("hero_nailuoyaohuadaidao_pugong1.mp3")
    else
    	bd.audio_playEffect("hero_nailuoyaohuadaidao_pugong2.mp3")
    end
end


local skill = {
    res = {},
    audio = {"hero_nailuoyaohuadaidao_pugong1.mp3", "hero_nailuoyaohuadaidao_pugong2.mp3"},
    explode = function(params)
    	explode_func(params)
    end,
    excute = function(params)
    	skill_func(params)
    end,
}

return skill
