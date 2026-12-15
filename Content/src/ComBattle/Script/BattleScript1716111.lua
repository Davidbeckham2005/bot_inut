local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "gusi",
guider = true,
hero = {
[11] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_duoluozhiyao",
normalId = {1001118},
skillId = {1002118},
scale = 1,
name = TR("妖怪"),
},
[12] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_kunyao",
normalId = {1001122},
skillId = {1002122},
scale = 1,
name = TR("妖怪"),
},
[13] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_xuanfeng",
normalId = {1001138},
skillId = {1002138},
scale = 1.2,
name = TR("旋风"),
},
[14] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_zuimengsheng",
normalId = {1001095},
skillId = {1002095},
scale = 1,
name = TR("最猛胜"),
},
[1] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_gewei",
normalId = {1001009},
skillId = {1002009},
scale = 1,
name = TR("戈薇"),
},
[2] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_quanyecha",
normalId = {1001008},
skillId = {1002008},
scale = 1,
name = TR("犬夜叉"),
},
[3] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_mile",
normalId = {1001010},
skillId = {1002010},
scale = 1,
name = TR("弥勒"),
},
[5] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_qibao",
normalId = {1001013},
skillId = {1002013},
scale = 1,
name = TR("七宝"),
},
[6] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_fengnaonao",
normalId = {1001032},
skillId = {1001032},
scale = 1,
name = TR("枫姥姥"),
},
[4] = {------------list01(改成玩家选择形象)
formationId = 1,--主角默认显示在阵容1号位
scale       = 1,
},
},
formation = {
[8] = 11,
[7] = 12,
[9] = 12,
[10] = 11,
-- [11] = 12,
[12] = 11,
-- [1] = 4,
-- [3] = 1,
-- [4] = 3,
-- [6] = 5,
},
action = {
{
message = {
messageId = 910023,
},
},
{
music = {
file = "audio/xiee.mp3",
},
},
{
ain = {
heroId = 4,
posId = 2,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 1,
posId = 4,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 2,
posId = 3,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 5,
posId = 6,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 3,
posId = 1,
time = 0.5,
type = 1,
},
},
{
delay = {
time = 1,
},
},
-- {
-- 	chat = {
-- 		delay = 3.19,
-- 		content = TR("束手就擒吧，你没有胜算的！"),
-- 		type = 1,
-- 		pos = 1,
-- 		sound = "audio/guide/p_0001.mp3",
-- 	},
-- },
-- {
-- 	delay = {
-- 		time = 3,
-- 	},
-- },
-- {
-- 	chat = {
-- 		delay = 3.19,
-- 		content = TR("不好意思，别看我这个样子，其实我最讨厌打败仗了。"),
-- 		type = 1,
-- 		pos = 8,
-- 		sound = "audio/guide/p_0001.mp3",
-- 	},
-- },
-- {
-- 	delay = {
-- 		time = 3,
-- 	},
-- },
-- {
-- 	chat = {
-- 		delay = 3,
-- 		content = TR("唔，小心他的右手！"),
-- 		type = 1,
-- 		pos = 2,
-- 		sound = "audio/guide/p_0001.mp3",
-- 	},
-- },
-- {
-- 	delay = {
-- 		time = 3,
-- 	},
-- },
{
fight = {
fromPos = 2,
skillId = "pugong",
rage = 75,
affect = {
{
toPos = 12,
hp = -1625,
rage = 0,
effect = 4,
},
},
dead = {12},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 3,
skillId = 1001008,
rage = 75,
affect = {
{
toPos = 10,
hp = -1347,
rage = 0,
effect = 4,
},
{
toPos = 7,
hp = -1267,
rage = 0,
effect = 4,
},
},
dead = {10,7},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 4,
skillId = 1001009,
rage = 75,
affect = {
{
toPos = 9,
hp = -1245,
rage = 0,
effect = 4,
},
{
toPos = 8,
hp = -1178,
rage = 0,
effect = 4,
},
},
dead = {8,9},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 6,
skillId = 1001013,
rage = 75,
affect = {
{
toPos = 11,
hp = -1312,
rage = 0,
effect = 4,
},
},
dead = {11},
},
},
{
delay = {
time = 1,
},
},
{
chat = {
delay = 3.19,
content = TR("只有使用风穴了！"),
type = 2,
pos = 1,
sound = "107.mp3",
},
},
{
delay = {
time = 3,
},
},
{
ain = {
heroId = 13,
posId = 13,
time = 0.5,
type = 5,
},
},
{
ain = {
heroId = 13,
posId = 14,
time = 0.5,
type = 5,
},
},
{
ain = {
heroId = 13,
posId = 15,
time = 0.5,
type = 5,
},
},
{
delay = {
time = 1,
},
},
{
message = {
messageId = 930008111,
},
},
------------------------------------------
{
ain = {
heroId = 14,
posId = 7,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 14,
posId = 8,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 14,
posId = 9,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 14,
posId = 10,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 14,
posId = 11,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 14,
posId = 12,
time = 0.5,
type = 2,
},
},
{
chat = {
delay = 2,
content = TR("弥勒！小心！！"),
type = 2,
pos = 2,
sound = "audio/guide/p_0001.mp3",
},
},
{
delay = {
time = 2,
},
},
--------------------------------------------------------
{
fight = {
fromPos = 10,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 14,
hp = -2932,
rage = 0,
effect = 2,
},
},
dead = {14},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 11,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 13,
hp = -2675,
rage = 0,
effect = 2,
},
},
dead = {13},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 12,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 15,
hp = -2778,
rage = 0,
effect = 2,
},
},
dead = {15},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 7,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 1,
hp = -2778,
rage = 0,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 8,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 1,
hp = -2558,
rage = 0,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {
fromPos = 9,
skillId = 1001095,
rage = 25,
affect = {
{
toPos = 1,
hp = -2756,
rage = 0,
effect = 2,
},
},
dead = {1},
},
},
-----------------------------------------
{
delay = {
time = 1.5,
},
},
},
}
return BattleScript
