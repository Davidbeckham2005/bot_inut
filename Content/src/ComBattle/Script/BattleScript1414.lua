local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "gusi",
guider = true,
hero = {
------己方
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[2] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_nailuo_b",
normalId = {1001156},
skillId = {1002156},
scale = 1.5,
name = TR("???"),
},
[3] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_feixingzhiyao",
normalId = {1001125},
skillId = {1002125},
scale = 1,
name = TR("飞行之妖"),
},
[4] = {
cHP = 5000,
mHP = 5000,
cRP = 50,
figureName = "hero_duoluozhiyao",
normalId = {1001118},
skillId = {1002118},
scale = 1,
name = TR("堕落之妖"),
},
},

formation = {
------己方
--[1] = 1115113,
-- [2] = 1,
--[4] = 1115111,
--[6] = 1211112,
-----敌方
[7] = 3,
[8] = 2,
[9] = 4,
[10] = 4,
[12] = 3,
},
action = {
{
ain = {
heroId = 1,
posId = 2,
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
delay = 2.7,
content = TR("又是你！你到底是谁？！"),
type = 1,
pos = 2,
sound = "288.mp3",
sound1= "2881.mp3",
},
},
{
delay = {
time = 2.7,
},
},
{
chat = {
delay = 6.8,
content = TR("哼哼哼……我是谁并不重要。"),
type = 1,
pos = 8,
sound = "289.mp3",
},
},
{
delay = {
time = 6.8,
},
},
{
chat = {
delay = 7.65,
content = TR("重要的是身为直灵的你，到底拥有多大的力量！"),
type = 2,
pos = 8,
sound = "290.mp3",
},
},
{
delay = {
time = 7.65,
},
},
{
chat = {
delay = 3.2,
content = TR("“直灵”？你在说什么？！"),
type = 1,
pos = 2,
sound = "291.mp3",
sound1= "2911.mp3",
},
},
{
delay = {
time = 3.2,
},
},
{
fight = {------------------list02
fromPos = 2,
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
skillId = 1001156,
rage = 25,
affect = {
{
toPos = 2,
hp = -236,
rage = 0,
effect = 3,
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
fromPos = 7,
skillId = 1001125,
rage = 25,
affect = {
{
toPos = 2,
hp = -236,
rage = 25,
effect = 3,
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
fromPos = 9,
skillId = 1001118,
rage = 25,
affect = {
{
toPos = 2,
hp = -236,
rage = 25,
effect = 3,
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
fromPos = 12,
skillId = 1001125,
rage = 25,
affect = {
{
toPos = 2,
hp = -236,
rage = 25,
effect = 3,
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
fromPos = 2,
skillId = "nuji",
rage = 25,
affect = {
{
toPos = 7,
hp = -2236,
rage = 3,
effect = 2,
},
{
toPos = 9,
hp = -2236,
rage = 3,
effect = 2,
},
{
toPos = 12,
hp = -2236,
rage = 3,
effect = 2,
},
},
dead = {7,9,12},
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
skillId = 1002156,
rage = 25,
affect = {
{
toPos = 2,
hp = -236,
rage = 0,
effect = 3,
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
fromPos = 2,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -2123,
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
fromPos = 8,
skillId = 1002156,
rage = 25,
affect = {
{
toPos = 2,
hp = -245,
rage = 0,
effect = 3,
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
fromPos = 2,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -2357,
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
