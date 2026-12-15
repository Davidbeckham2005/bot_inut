local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "gusi",
guider = true,
hero = {
[11] = {
cHP = 50000,
mHP = 50000,
cRP = 100,
figureName = "hero_jiegeng",
normalId = {1001007},
skillId = {1002007},
scale = 1.2,
name = TR("桔梗"),
},
[13] = {
cHP = 6900,
mHP = 6900,
cRP = 100,
figureName = "hero_yulingjiegeng",
normalId = {1001155},
skillId = {1002155},
scale = 2,
name = TR("桔梗"),
},
[12] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_guihuo",
normalId = {1001140},
skillId = {1002140},
scale = 1,
name = TR("鬼火"),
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
figureName = "hero_mingjiayeye",
normalId = {1001030},
skillId = {1002030},
scale = 1,
name = TR("冥加"),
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
[10] = 12,
-- [11] = 12,
[12] = 12,
-- [1] = 4,
-- [3] = 1,
-- [4] = 3,
-- [6] = 5,
},
action = {
-- {
-- 	music = {
-- 		file = "audio/scene_dialog.mp3",
-- 	},
-- },
{
ain = {
heroId = 4,
posId = 3,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 2,
posId = 1,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 3,
posId = 4,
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
heroId = 6,
posId = 5,
time = 0.5,
type = 1,
},
},
{
delay = {
time = 1,
},
},
{
chat = {
delay = 14.2,
content = TR("把姐姐的身体毁掉吧，反正她也只是被制造出来的妖物……"),
type = 1,
pos = 5,
sound = "360.mp3",
},
},
{
delay = {
time = 14.2,
},
},
{
chat = {
delay = 4.86,
content = TR("让我姐姐桔梗的灵魂彻底解脱吧！"),
type = 1,
pos = 5,
sound = "361.mp3",
},
},
{
delay = {
time = 4.86,
},
},
{
shake = {
time = 5,
duration = 0.04,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
chat = {
delay = 4.8,
content = TR("只要我的怨念没有消除，犬夜叉就只有死路一条！"),
type = 1,
pos = 8,
sound = "362.mp3",
},
},
{
delay = {
time = 4.8,
},
},
-- {
-- 	aout = {
-- 		posId = 8,
-- 		time = 0.001,
-- 		type = 5,
-- 	},
-- },
-- {
-- 	ain = {
-- 		heroId = 13,
-- 		posId = 8,
-- 		time = 0.001,
-- 		type = 5,
-- 	},
-- },
-- {
-- 	delay = {
-- 		time = 1,
-- 	},
-- },
-- {
--     shake = {
--         time = 5,
--         duration = 0.04,
--         directionX = 100,
--         directionY = 100,
--         directionZ = 30,
--     },
-- },
-- {
-- 	chat = {
-- 		delay = 3.19,
-- 		content = TR("就让我把你们统统吃掉吧！"),
-- 		type = 2,
-- 		pos = 8,
-- 		sound = "audio/guide/p_0001.mp3",
-- 	},
-- },
-- {
--           shake = {
--               time = 5,
--               duration = 0.04,
--               directionX = 100,
--               directionY = 100,
--               directionZ = 30,
--           },
--       },
--       {
--           shake = {
--               time = 5,
--               duration = 0.04,
--               directionX = 100,
--               directionY = 100,
--               directionZ = 30,
--           },
--       },
-- {
-- 	delay = {
-- 		time = 3,
-- 	},
-- },
-- {
-- 	chat = {
-- 		delay = 3.19,
-- 		content = TR("可恶……！"),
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
{
fight = {
fromPos = 3,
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
fromPos = 1,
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
skillId = 1001030,
rage = 75,
affect = {
{
toPos = 9,
hp = -1245,
rage = 0,
effect = 4,
},
},
dead = {9},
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
time = 0.5,
},
},
-------
{
fight = {
fromPos = 8,
skillId = 1002007,
rage = 100,
affect = {
{
toPos = 1,
hp = -1337,
rage = 0,
effect = 2,
},
{
toPos = 4,
hp = -1457,
rage = 0,
effect = 2,
},
{
toPos = 6,
hp = -1267,
rage = 0,
effect = 2,
},
},
dead = {},
},
},
-----------
{
delay = {
time = 1,
},
},
{
message = {
messageId = 930007,
},
},
{
delay = {
time = 0.2,
},
},
{
chat = {
delay = 3.53,
content = TR("怎、怎么回事？！不要——！"),
type = 2,
pos = 8,
sound = "366.mp3",
},
},
{
delay = {
time = 3.53,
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
aout = {
posId = 8,
time = 0.001,
type = 5,
},
},
{
shake = {
time = 6,
duration = 0.04,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 6,
duration = 0.04,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
ain = {
heroId = 13,
posId = 8,
time = 0.001,
type = 5,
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
-- {
--          shake = {
--              time = 5,
--              duration = 0.04,
--              directionX = 100,
--              directionY = 100,
--              directionZ = 30,
--          },
--      },
--      		 {
--          shake = {
--              time = 5,
--              duration = 0.04,
--              directionX = 100,
--              directionY = 100,
--              directionZ = 30,
--          },
--      },
------------------------------------------
{
chat = {
delay = 4.55,
content = TR("是阿篱在唤回她的灵魂！"),
type = 2,
pos = 5,
sound = "367.mp3",
},
},
{
delay = {
time = 4.55,
},
},
{
chat = {
delay = 2,
content = TR("趁着这个机会击败桔梗吧！"),
type = 2,
pos = 3,
sound = "368.mp3",
sound1= "3681.mp3",
},
},
{
delay = {
time = 2,
},
},
----------------------------------
{
fight = {
fromPos = 8,
skillId = 1002155,
rage = 25,
affect = {
{
toPos = 1,
hp = -1657,
rage = 0,
effect = 2,
},
{
toPos = 3,
hp = -1,
rage = 0,
effect = 2,
},
{
toPos = 4,
hp = -1599,
rage = 0,
effect = 2,
},
{
toPos = 5,
hp = -1622,
rage = 0,
effect = 2,
},
{
toPos = 6,
hp = -1597,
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
fromPos = 4,
skillId = 1001030,
rage = 25,
affect = {
{
toPos = 8,
hp = -2632,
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
fromPos = 6,
skillId = 1001013,
rage = 25,
affect = {
{
toPos = 8,
hp = -2321,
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
fromPos = 3,
skillId = "nuji",
rage = 25,
affect = {
{
toPos = 8,
hp = -2532,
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
fight = {
fromPos = 1,
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 8,
hp = -2622,
rage = 3,
effect = 2,
},
},
dead = {8},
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
