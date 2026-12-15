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

	local diffx = -30 * bd.MinScale
	if params.from > 7 then
		diffx = -diffx
	end


	for i, af in ipairs(params.to) do
		table.insert(actionArray, cc.CallFunc:create(function()
			local atkPos = bd.getBattlePos(af.toPos)
			local zorder = -atkPos.y + 1
			atkPos.x = atkPos.x + diffx

		    local atkEffect = bd.addEffect({
		        parent = nodeParent,
		        effectName = "effect_yuandanshizhuangnv_pugong",
		        scale = bd.MinScale,
        		position3D = atkPos,
				eventListener = function(p)
	                local value = bd.checkActionType_daji(p.event.stringValue)
	                if value and params.attackCallback then
	                    params.attackCallback(value, af)

	                end
				end,
		    })
		    
            if i == 1 then
            	bd.audio_playEffect("effect_c_gongjian.mp3")
            end

            if params.from > 7 then
            	atkEffect:setRotation3D(cc.vec3(0, 180, 0))
            end

		    atkEffect:setLocalZOrder(zorder)
		end))

		table.insert(actionArray , cc.DelayTime:create(0.1 * i))
	end

    nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
    res = {"effect_yuandanshizhuangnv_pugong", },
    audio = {"effect_c_gongjian.mp3"},
    excute = function(params)
    	skill_func(params)
    end,
}

return skill
