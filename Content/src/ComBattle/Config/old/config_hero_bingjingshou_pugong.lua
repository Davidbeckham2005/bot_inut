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

bd.audio_playEffect("hero_bingjingshou_pugong.mp3")
end


local skill = {
res = { },
audio = {"hero_bingjingshou_pugong.mp3"},
explode = function(params)
explode_func(params)
end,
excute = function(params)
skill_func(params)
end,
}

return skill
