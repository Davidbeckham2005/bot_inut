local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "qiulin",
guider = true,
hero = {
------己方
[1115113] = {
cHP = 25000,
mHP = 25000,
cRP = 50,
figureName = "hero_quanyecha",
normalId = {1001008},
skillId = {1002008},
scale = 1,
name = TR("犬夜叉"),
},
[1211112] = {
cHP = 25000,
mHP = 25000,
cRP = 50,
figureName = "hero_mingjiayeye",
normalId = {1001030},
skillId = {1002030},
scale = 1.2,
name = TR("冥加爷爷"),
},
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[1318125] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_mantian",
normalId = {1001046},
skillId = {1002046},
scale = 1.2,
name = TR("满天"),
},
[1318225] = {
cHP = 6300,
mHP = 6300,
cRP = 50,
figureName = "hero_feitian",
normalId = {1001047},
skillId = {1002047},
scale = 1.5,
name = TR("飞天"),
},
[1318126] = {
cHP = 300,
mHP = 300,
cRP = 50,
figureName = "hero_leiyao",
normalId = {1001141},
skillId = {1002141},
scale = 1,
name = TR("雷兽"),
},
},
formation = {
------己方
-- [1] = 1115113,
-- [3] = 1,
--[4] = 1115111,
--[6] = 1211112,
-----敌方
[8] = 1318125,
[7] = 1318126,
[9] = 1318126,
[10] = 1318126,
[12] = 1318126,
},
action = {
{
delay = {
time = 0.2,
},
},
{
ain = {
heroId = 1115113,
posId = 1,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 1,
posId = 3,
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
-- 		delay = 5.62,
-- 		content = TR("哈哈，这个女人一点反应都没有，就跟死掉了一样。"),
-- 		type = 2,
-- 		pos = 8,
-- 		sound = "256.mp3",
-- 	},
-- },
-- {
-- 	delay = {
-- 		time = 5.62,
-- 	},
-- },
{
chat = {
delay = 1.13,
content = TR("可恶，放开她！"),
type = 2,
pos = 1,
sound = "257.mp3",
},
},
{
delay = {
time = 1.13,
},
},
{
fight = {------------------list02
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -1236,
rage = 0,
effect = 4,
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
fight = {------------------list02
fromPos = 3,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 10,
hp = -2236,
rage = 3,
effect = 4,
},
},
dead = {10},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {------------------list02
fromPos = 8,
skillId = 1001046,
rage = 25,
affect = {
{
toPos = 1,
hp = -1236,
rage = 0,
effect = 4,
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
fight = {------------------list02
fromPos = 1,
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 9,
hp = -3236,
rage = 3,
effect = 2,
},
{
toPos = 12,
hp = -3236,
rage = 3,
effect = 4,
},
},
dead = {9,12},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {------------------list02
fromPos = 3,
skillId = "nuji",
rage = 25,
affect = {
{
toPos = 7,
hp = -3436,
rage = 3,
effect = 2,
},
{
toPos = 8,
hp = -3546,
rage = 3,
effect = 4,
},
},
dead = {7},
},
},
{
delay = {
time = 0.5,
},
},
{
fight = {------------------list02
fromPos = 8,
skillId = 1002046,
rage = 25,
affect = {
{
toPos = 3,
hp = -1236,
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
fight = {------------------list02
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -1236,
rage = 0,
effect = 2,
},
},
dead = {8},
},
},
{
delay = {
time = 1,
},
},
{
ain = {
heroId = 1318225,
posId = 8,
time = 1,
type = 2,
},
},
{
message = {
messageId = 930006,
},
},
{
delay = {
time = 0.5,
},
},
{
chat = {
delay = 3.16,
content = TR("哼，那个女人跟那个小鬼都死了吧！"),
type = 2,
pos = 8,
sound = "2631.mp3",
},
},
{
delay = {
time = 3.16,
},
},
{
chat = {
delay = 3.7,
content = TR("让你也尝尝失去最爱之人的滋味！"),
type = 2,
pos = 8,
sound = "2632.mp3",
},
},
{
delay = {
time = 3.7,
},
},
{
chat = {
delay = 2.2,
content = TR("可恶……我饶不了你！"),
type = 2,
pos = 1,
sound = "2633.mp3",
},
},
{
delay = {
time = 2.2,
},
},
{
fight = {------------------list02
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -1543,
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
fight = {------------------list02
fromPos = 3,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -1346,
rage = 0,
effect = 4,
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
fight = {------------------list02
fromPos = 8,
skillId = 1001047,
rage = 25,
affect = {
{
toPos = 1,
hp = -1423,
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
fight = {------------------list02
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -1323,
rage = 0,
effect = 4,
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
fight = {------------------list02
fromPos = 3,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -1466,
rage = 0,
effect = 4,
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
fight = {------------------list02
fromPos = 8,
skillId = 1002047,
rage = 25,
affect = {
{
toPos = 1,
hp = -2423,
rage = 3,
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
fight = {------------------list02
fromPos = 1,
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 8,
hp = -5323,
rage = 3,
effect = 2,
},
},
dead = {8},
},
},
{
delay = {
time = 1.5,
},
},
},
}
return BattleScript
