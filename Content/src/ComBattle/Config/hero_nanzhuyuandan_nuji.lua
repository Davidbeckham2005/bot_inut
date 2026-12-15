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



	for i, af in ipairs(params.to) do
		table.insert(actionArray, cc.CallFunc:create(function()
			local atkPos = bd.getBattlePos(af.toPos)
			local zorder = -atkPos.y + 1


		    local atkEffect = bd.addEffect({
		        parent = nodeParent,
		        effectName = "effect_yuandanshizhuang_nuji",
		        scale = bd.MinScale,
        		position3D = atkPos,
				eventListener = function(p)
	                local value = bd.checkActionType_daji(p.event.stringValue)
	                if value and params.attackCallback then
	                    params.attackCallback(value, af)

	                end
				end,
		    })
		    
            bd.audio_playEffect("hero_nanzhuyuandan_nuji.mp3")

		    atkEffect:setLocalZOrder(zorder)
		end))

		table.insert(actionArray , cc.DelayTime:create(0.1 * i))
	end

    nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
    res = {"effect_yuandanshizhuang_nuji", },
    audio = {"hero_nanzhuyuandan_nuji.mp3"},
    excute = function(params)
    	skill_func(params)
    end,
}

return skill
