local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "gusi",
guider = true,
hero = {
[11] = {
cHP = 11000,
mHP = 11000,
cRP = 25,
figureName = "hero_mile",
normalId = {1001010},
skillId = {1002010},
scale = 1.2,
name = TR("弥勒"),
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
figureName = "hero_xuanfeng",
normalId = {1001138},
skillId = {1002138},
scale = 1.5,
name = TR("旋风"),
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
posId = 1,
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
delay = 2.61,
content = TR("束手就擒吧，你没有胜算的！"),
type = 1,
pos = 1,
sound = "414.mp3",
},
},
{
delay = {
time = 2.61,
},
},
{
chat = {
delay = 4.42,
content = TR("不好意思，别看我这个样子，其实我最讨厌打败仗了。"),
type = 1,
pos = 8,
sound = "415.mp3",
},
},
{
delay = {
time = 4.42,
},
},
{
chat = {
delay = 2.4,
content = TR("唔，小心他的右手！"),
type = 1,
pos = 2,
sound = "416.mp3",
sound1= "4161.mp3",
},
},
{
delay = {
time = 2.4,
},
},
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
fromPos = 1,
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
fromPos = 5,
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
skillId = 1001010,
rage = 25,
affect = {
{
toPos = 1,
hp = -1337,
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
time = 0.5,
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
fight = {
fromPos = 1,
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 8,
hp = -1932,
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
fromPos = 5,
skillId = 1001013,
rage = 25,
affect = {
{
toPos = 8,
hp = -1821,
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
fight = {
fromPos = 8,
skillId = 1002010,
rage = 100,
affect = {
{
toPos = 3,
hp = -3337,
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
fight = {
fromPos = 2,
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
fromPos = 3,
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
