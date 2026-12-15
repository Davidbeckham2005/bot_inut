local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "xuanya",
guider = true,
hero = {
[11] = {
cHP = 4000,
mHP = 4000,
cRP = 100,
figureName = "hero_litao",
normalId = {1001105},
skillId = {1002105},
scale = 1.2,
name = TR("里陶"),
},
[12] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_kuileirenou",
normalId = {1001128},
skillId = {1002128},
scale = 1,
name = TR("陶俑"),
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
-- [1] = 4,
-- [3] = 1,
-- [4] = 3,
-- [6] = 5,
},
action = {
{
music = {
file = "audio/scene_dialog.mp3",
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
heroId = 4,
posId = 3,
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
--------------------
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
-------------------------------
{
chat = {
delay = 6.56,
content = TR("多亏你对桔梗的呼唤，让阿篱心性大乱……"),
type = 1,
pos = 8,
sound = "346.mp3",
},
},
{
delay = {
time = 6.56,
},
},
{
chat = {
delay = 5.02,
content = TR("桔梗的灵魂才能爆发！"),
type = 2,
pos = 8,
sound = "347.mp3",
},
},
{
delay = {
time = 5.02,
},
},
{
chat = {
delay = 2.35,
content = TR("让我先解决掉你这个鬼婆吧！"),
type = 2,
pos = 3,
sound = "348.mp3",
sound1= "3481.mp3",
},
},
{
delay = {
time = 2.35,
},
},
{
fight = {
fromPos = 3,
skillId = "pugong",
rage = 75,
affect = {
{
toPos = 7,
hp = -1625,
rage = 0,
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
fight = {
fromPos = 4,
skillId = 1001030,
rage = 75,
affect = {
{
toPos = 11,
hp = -1245,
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
fromPos = 6,
skillId = 1001013,
rage = 75,
affect = {
{
toPos = 10,
hp = -1312,
rage = 0,
effect = 2,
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
fight = {
fromPos = 1,
skillId = 1001008,
rage = 75,
affect = {
{
toPos = 9,
hp = -1312,
rage = 0,
effect = 2,
},
{
toPos = 12,
hp = -1423,
rage = 0,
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
-------
{
fight = {
fromPos = 8,
skillId = 1002105,
rage = 100,
affect = {
{
toPos = 4,
hp = -1337,
rage = 0,
effect = 4,
},
{
toPos = 6,
hp = -1457,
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
fromPos = 1,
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
