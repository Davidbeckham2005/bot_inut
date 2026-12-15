local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "gusi",
guider = true,
hero = {
[11] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_shiyuanzhanglao",
normalId = {1001163},
skillId = {1002163},
scale = 1.2,
name = TR("寺院长老"),
},
[13] = {
cHP = 6900,
mHP = 6900,
cRP = 100,
figureName = "hero_zhizhutoushouling",
normalId = {1001075},
skillId = {1002075},
scale = 1.7,
name = TR("寺院长老"),
},
[12] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_zhizhutou",
normalId = {1001127},
skillId = {1002127},
scale = 1,
name = TR("蜘蛛头"),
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
[4] = {------------list01(改成玩家选择形象)
formationId = 1,--主角默认显示在阵容1号位
scale       = 1,
},
},
formation = {
-- [8] = 11,
-- [7] = 12,
-- [9] = 12,
-- [10] = 12,
-- [11] = 12,
-- [12] = 12,
[1] = 4,
[3] = 1,
[4] = 3,
[6] = 5,
},
action = {
-- {
-- 	music = {
-- 		file = "audio/scene_dialog.mp3",
-- 	},
-- },
{
ain = {
heroId = 12,
posId = 7,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 11,
posId = 8,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 9,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 10,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 11,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 12,
time = 0.5,
type = 2,
},
},
{
delay = {
time = 1,
},
},
{
chat = {
delay = 4.91,
content = TR("哈哈哈……我的四魂之玉！"),
type = 1,
pos = 8,
sound = "308.mp3",
},
},
{
delay = {
time = 4.91,
},
},
{
chat = {
delay = 2.3,
content = TR("哎呀，它把碎片吞掉了！"),
type = 1,
pos = 6,
sound = "309.mp3",
},
},
{
delay = {
time = 2.3,
},
},
{
chat = {
delay = 10.3,
content = TR("太好了！在这半妖失去妖力的时候，恰好闯进了我的陷阱！"),
type = 1,
pos = 8,
sound = "310.mp3",
},
},
{
delay = {
time = 10.3,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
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
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 7,
duration = 0.05,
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
delay = {
time = 1,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 7,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
chat = {
delay = 3,
content = TR("就让我把你们统统吃掉吧！"),
type = 2,
pos = 8,
sound = "311.mp3",
},
},
{
shake = {
time = 6,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
shake = {
time = 6,
duration = 0.05,
directionX = 100,
directionY = 100,
directionZ = 30,
},
},
{
delay = {
time = 3,
},
},
{
chat = {
delay = 1.47,
content = TR("可恶……！"),
type = 1,
pos = 1,
sound = "312.mp3",
sound1= "3121.mp3",
},
},
{
delay = {
time = 1.47,
},
},
{
fight = {
fromPos = 1,
skillId = "pugong",
rage = 75,
affect = {
{
toPos = 11,
hp = -1625,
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
{
fight = {
fromPos = 3,
skillId = 1001009,
rage = 75,
affect = {
{
toPos = 10,
hp = -1347,
rage = 0,
effect = 2,
},
{
toPos = 12,
hp = -1267,
rage = 0,
effect = 4,
},
},
dead = {10,12},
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
toPos = 7,
hp = -1245,
rage = 0,
effect = 2,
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
fight = {
fromPos = 6,
skillId = 1001013,
rage = 75,
affect = {
{
toPos = 9,
hp = -1312,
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
-------
{
fight = {
fromPos = 8,
skillId = 1002075,
rage = 100,
affect = {
{
toPos = 1,
hp = -1,
rage = 0,
effect = 2,
},
{
toPos = 3,
hp = -1457,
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
ain = {
heroId = 12,
posId = 7,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 9,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 10,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 11,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 12,
posId = 12,
time = 0.5,
type = 2,
},
},
{
delay = {
time = 1,
},
},
{
chat = {
delay = 2.27,
content = TR("阿篱，七宝，你们小心一点！"),
type = 2,
pos = 1,
sound = "313.mp3",
sound1= "3131.mp3",
},
},
{
delay = {
time = 2.27,
},
},
{
chat = {
delay = 8.75,
content = TR("觉悟吧，再强的人也经受不住连绵不断的攻击！"),
type = 2,
pos = 8,
sound = "314.mp3",
},
},
{
delay = {
time = 8.75,
},
},
{
chat = {
delay = 3.84,
content = TR("哼，对付你这种妖怪绰绰有余！"),
type = 2,
pos = 1,
sound = "315.mp3",
sound1= "3151.mp3",
},
},
{
delay = {
time = 3.84,
},
},
{
ain = {
heroId = 2,
posId = 2,
time = 0.3,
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
delay = 1.94,
content = TR("更何况，还有我！"),
type = 1,
pos = 2,
sound = "316.mp3",
},
},
{
delay = {
time = 1.94,
},
},
{
chat = {
delay = 2.9,
content = TR("什么？！你怎么会——"),
type = 2,
pos = 8,
sound = "317.mp3",
},
},
{
delay = {
time = 2.9,
},
},
{
chat = {
delay = 3.87,
content = TR("太阳出来了！犬夜叉的妖力恢复了！"),
type = 2,
pos = 6,
sound = "318.mp3",
},
},
{
delay = {
time = 3.87,
},
},
{
fight = {
fromPos = 3,
skillId = 1002009,
rage = 25,
affect = {
{
toPos = 8,
hp = -1447,
rage = 0,
effect = 4,
},
{
toPos = 7,
hp = -1767,
rage = 0,
effect = 4,
},
{
toPos = 9,
hp = -1877,
rage = 0,
effect = 4,
},
},
dead = {7,9},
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
skillId = 1002030,
rage = 25,
affect = {
{
toPos = 10,
hp = -1632,
rage = 0,
effect = 2,
},
{
toPos = 11,
hp = -1783,
rage = 0,
effect = 4,
},
{
toPos = 12,
hp = -1678,
rage = 0,
effect = 2,
},
},
dead = {10,11,12},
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
skillId = 1002013,
rage = 25,
affect = {
{
toPos = 8,
hp = -1821,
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
skillId = 1002075,
rage = 25,
affect = {
{
toPos = 1,
hp = -1,
rage = 0,
effect = 4,
},
{
toPos = 3,
hp = -1764,
rage = 0,
effect = 4,
},
{
toPos = 2,
hp = -1599,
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
fromPos = 1,
skillId = "nuji",
rage = 25,
affect = {
{
toPos = 8,
hp = -2532,
rage = 3,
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
fight = {
fromPos = 2,
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 8,
hp = -2422,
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
