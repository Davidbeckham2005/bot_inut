--[[
文件名：BattleEntry
描述：战斗入口
创建人：luoyibo
创建时间：2015.05.06
-- ]]

require("ComBattle.Config.hero_config")

local BattleEntry = {}

BattleTuoguanState = {
eLast = nil,        --上次的状态
eJiasu = 1,         --仅加速
eJiasuTuoguan = 2,  --加速托管
eNormal = 3,        --正常速度
}

--开始战斗
--[[
params:
data 				战斗数据（普通战斗和完全剧情战斗都是通过这里传入）
callback 			战斗回调(@layer当前战斗界面，@result胜利失败，@data战斗数据 , @skipCallback跳过后的回调函数)
----------------以上必需，以下可选---------------------
guider              引导数据（半剧情战斗通过这里传入，和data并存）
tuoguan{
display         是否显示托管按钮(bool)
state           当前托管状态(bool)
BattleTuoguanState
func            托管功能能否执行的条件函数（返回TRUE则执行托管）
}
skip{
display         是否显示跳过按钮(bool)
func            跳过功能能否执行的条件函数（返回TRUE则执行托管）@1传入当前回合数
tips            跳过完成条件的提示
}
skill{
state           能否手动使用技能(bool)
}
mapId               地图id
beforeBattleFunc    战斗前的剧情引导 function(@1 当前layer @2 完成回调)
forceSkip           第一场战斗的强制跳过功能
zhizunmizang        至尊密藏特殊功能
return:
NULL
]]
function BattleEntry:startBattle(params)
    if not params.data then
        error("------未传入战斗数据！！！------")
        return
    end

    --备份传入数据，避免在新手引导时影响配置
    params.data = clone(params.data)

    if params.data.guider and params.guider then
        error("剧情引导关卡中，不能同时存在对话引导！")
        return
    end

    -- require("ComBattle.BattleVerify")
    -- for m , n in pairs(params.data.FightObjs) do
    --     for k, v in pairs(n.Heros) do
    --         if v.LargePic then
    --             v.LargePic = Test_getFixedHeroLargePic(v.LargePic)
    --         end
    --     end
    -- end

    --params.data = require("ComBattle.Script.BattleScript1115")
    --params.guider = require("ComBattle.Script.BattleScript111")

    if params.forceSkip then
        playGameBackgroundMusic("music_battle_first.mp3")
    else
    local randList = {
    "music_battle_first.mp3",
    "music_battle_common.mp3",
    "music_battle_boss.mp3"
    }
    playGameBackgroundMusic(randList[math.random(1,#randList)])
end

--托管状态
if not params.tuoguan then
    params.tuoguan = {
    display = true,
    }
else
params.tuoguan.display = (params.tuoguan.display == nil) and true or params.tuoguan.display
end
if (params.tuoguan.state == true) or (params.tuoguan.state == false) then
    error("----托管状态值已经变更，请查看BattleEntry修改！----")
end

--是否跳过
if not params.skip then
    params.skip = {
    display = true,
    }
else
params.skip.display = (params.skip.display == nil) and true or params.skip.display
end

--是否能用技能
if not params.skill then
    params.skill = {
    state = true,
    }
end

local layer = require("ComBattle.BattleLayer").new(params)
local scene = cc.Scene:create()
scene:addChild(layer)
game.replaceScene(scene)

return params
end

return BattleEntry
