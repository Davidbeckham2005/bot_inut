local delaytime = 4
local BattleScript = {
-------------打逆发结罗战斗
map = "langyawangshandong",
guider = true,
hero = {
------己方
[11] = {
cHP = 15000,
mHP = 15000,
cRP = 50,
figureName = "hero_quanyecha",
normalId = {1001008},
skillId = {1002008},
scale = 1,
name = TR("犬夜叉"),
},
[12] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_mingjiayeye",
normalId = {1001030},
skillId = {1002030},
scale = 1,
name = TR("冥加爷爷"),
},
[13] = {
cHP = 8000,
mHP = 8000,
cRP = 50,
figureName = "hero_gewei",
normalId = {1001009},
skillId = {1002009},
scale = 1,
name = TR("戈薇"),
},
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[21] = {
cHP = 20000,
mHP = 20000,
cRP = 50,
figureName = "hero_shashengwan",
normalId = {1001016},
skillId = {1002016},
scale = 1.4,
name = TR("杀生丸"),
},
[22] = {
cHP = 15000,
mHP = 15000,
cRP = 50,
figureName = "hero_yaoquan",
normalId = {1001154},
skillId = {1002154},
scale = 1.5,
name = TR("妖犬"),
},
[23] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_ziheiyaoqi",
normalId = {1001139},
skillId = {1002139},
scale = 1.2,
name = TR("妖气"),
},

},
formation = {
[2] = 11,
[6] = 1,
[4] = 12,
-----
[10] = 23,
[8] = 21,
[12] = 23,
-- [10] = 1216124,
-- [11] = 1216122,
-- [12] = 1216124,
},
action = {
{
message = {
messageId = 930005,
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
skillId = 1001016,
rage = 25,
affect = {
{
toPos = 2,
hp = -1625,
rage = 25,
effect = 4,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 12,
skillId = 1001139,
rage = 25,
affect = {
{
toPos = 2,
hp = -125,
rage = 7,
effect = 4,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 10,
skillId = 1001139,
rage = 25,
affect = {
{
toPos = 2,
hp = -166,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
-----己方出手
{
fight = {
fromPos = 2,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -5666,
rage = 5,
effect = 4,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 6,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 12,
hp = -775,
rage = 5,
effect = 2,
},
},
dead = {12},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 4,
skillId = 1001030,
rage = 25,
affect = {
{
toPos = 10,
hp = -509,
rage = 5,
effect = 4,
},
},
dead = {10},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 2,
skillId = 1002008,
rage = -100,
affect = {
{
toPos = 8,
hp = -13509,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
chat = {
delay = 2.6,
content = TR("苟延残喘的弱者们，一切都到此为止了！"),
type = 2,
pos = 8,
sound = "208.mp3",
},
},
{
delay = {
time = 2.6,
},
},
{
ain = {
heroId = 13,
posId = 5,
time = 0.5,
type = 1,
},
},
{
delay = {
time = 0.3,
},
},
{
chat = {
delay = 2.9,
content = TR("犬夜叉，快把铁碎牙拿去！"),
type = 1,
pos = 5,
sound = "209.mp3",
},
},
{
delay = {
time = 2.9,
},
},
{
chat = {
delay = 7.42,
content = TR("哼，你到底能不能发挥出铁碎牙的威力……先让我看看吧！"),
type = 1,
pos = 8,
sound = "210.mp3",
},
},
{
delay = {
time = 7.42,
},
},
---------杀生丸离场
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
aout = {
posId = 8,
time = 0.001,
type = 2,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
ain = {
heroId = 22,
posId = 8,
time = 0.001,
type = 2,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
shake = {
time = 10,
duration = 0.08,
directionX = 40,
directionY = 40,
directionZ = 10,
},
},
{
delay = {
time = 1,
},
},
-------变形结束
{
fight = {
fromPos = 8,
skillId = 1002154,
rage = -0,
affect = {
{
toPos = 2,
hp = -3245,
rage = 25,
effect = 2,
},
{
toPos = 4,
hp = -2277,
rage = 25,
effect = 2,
},
{
toPos = 5,
hp = -3234,
rage = 25,
effect = 2,
},
{
toPos = 6,
hp = -1,
rage = 25,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
chat = {
delay = 1.45,
content = TR("变成妖怪了！"),
type = 1,
pos = 5,
sound = "211.mp3",
},
},
{
delay = {
time = 1.45,
},
},
{
chat = {
delay = 2.2,
content = TR("这家伙露出原形了！"),
type = 1,
pos = 4,
sound = "212.mp3",
},
},
{
delay = {
time = 2.2,
},
},
{
chat = {
delay = 0.8,
content = TR("来战吧！"),
type = 2,
pos = 6,
sound = "213.mp3",
sound1= "2131.mp3",
},
},
{
delay = {
time = 0.8,
},
},
{
fight = {
fromPos = 2,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 8,
hp = -1452,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 6,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -675,
rage = 5,
effect = 4,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 4,
skillId = 1001030,
rage = 25,
affect = {
{
toPos = 8,
hp = -623,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 5,
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 8,
hp = -509,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 8,
skillId = 1002154,
rage = -100,
affect = {
{
toPos = 2,
hp = -3491,
rage = 0,
effect = 2,
},
{
toPos = 4,
hp = -2277,
rage = 0,
effect = 2,
},
{
toPos = 5,
hp = -3491,
rage = 0,
effect = 2,
},
{
toPos = 6,
hp = -1,
rage = 0,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
-- {
-- 	fight = {
-- 		fromPos = 2,
-- 		skillId = 1001008,
-- 		rage = 25,
-- 		affect = {
-- 			{
-- 				toPos = 8,
-- 				hp = -2452,
-- 				rage = 5,
-- 				effect = 4,
-- 			},
-- 		},
-- 		dead = {},
-- 	},
-- },
-- 				{
-- 	delay = {
-- 		time = 0.3,
-- 	},
-- },
{
fight = {
fromPos = 6,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -2275,
rage = 5,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 2,
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 8,
hp = -2452,
rage = 5,
effect = 4,
},
},
dead = {8},
},
},
{
delay = {
time = 0.3,
},
},
-- {
-- 	fight = {
-- 		fromPos = 4,
-- 		skillId = 1001030,
-- 		rage = 25,
-- 		affect = {
-- 			{
-- 				toPos = 8,
-- 				hp = -2623,
-- 				rage = 5,
-- 				effect = 2,
-- 			},
-- 		},
-- 		dead = {},
-- 	},
-- },
-- 				{
-- 	delay = {
-- 		time = 0.3,
-- 	},
-- },
-- {
-- 	fight = {
-- 		fromPos = 5,
-- 		skillId = 1002009,
-- 		rage = 25,
-- 		affect = {
-- 			{
-- 				toPos = 8,
-- 				hp = -3509,
-- 				rage = 5,
-- 				effect = 2,
-- 			},
-- 		},
-- 		dead = {8},
-- 	},
-- },
{
delay = {
time = 1,
},
},
},
}
return BattleScript
