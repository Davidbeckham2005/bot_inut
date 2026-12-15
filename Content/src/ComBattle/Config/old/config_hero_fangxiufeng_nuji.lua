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

if params.dmgTimes == 3 then
    bd.audio_playEffect("hero_fangxiufeng_nuji2.mp3")
else
bd.audio_playEffect("hero_fangxiufeng_nuji1.mp3")
end
end


local skill = {
res = { },
audio = {"hero_fangxiufeng_nuji1.mp3", "hero_fangxiufeng_nuji2.mp3"},
explode = function(params)
explode_func(params)
end,
excute = function(params)
skill_func(params)
end,
}

return skill
