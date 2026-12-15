local delaytime = 4
local BattleScript = {
map = "nfjlql",
guider = true,
-------------打逆发结罗战斗
hero = {
[11] = {
cHP = 22000,
mHP = 22000,
cRP = 50,
figureName = "hero_limaoshiqiu",
normalId = {1001162},
skillId = {1002162},
scale = 2,
name = TR("？？？"),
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
cHP = 6500,
mHP = 6500,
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
figureName = "hero_qibao",
normalId = {1001013},
skillId = {1002013},
scale = 1,
name = TR("七宝"),
},
[5] = {
cHP = 1000,
mHP = 1000,
cRP = 50,
figureName = "hero_baweimen",
normalId = {1001045},
skillId = {1002045},
scale = 1,
name = TR("八卫门"),
},
-- [6] = {
-- 	cHP = 1000,
-- 	mHP = 1000,
-- 	cRP = 50,
-- 	figureName = "hero_baiguguai",
-- 	normalId = {1001148},
-- 	skillId = {1002148},
-- 	scale = 1,
-- 	name = TR("白骨怪"),
-- },
[4] = {------------list01(改成玩家选择形象)
formationId = 1,--主角默认显示在阵容1号位
scale       = 1,
},
},
formation = {
[1] = 1,
[2] = 4,
[3] = 2,
[5] = 3,
},
action = {
{
music = {--加载音乐
file = "zd.mp3",
},
},
{
delay = {
time = 1,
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
delay = {
time = 0.5,
},
},
--------战斗，主角、犬夜叉上场，主角被打到受伤状态
{
fight = {
fromPos = 2,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -2425,
rage = 10,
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
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 8,
hp = -2642,
rage = 10,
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
fromPos = 3,
skillId = 1001008,
rage = 75,
affect = {
{
toPos = 8,
hp = -2549,
rage = 10,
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
fromPos = 5,
skillId = 1001013,
rage = 25,
affect = {
{
toPos = 8,
hp = -2378,
rage = 10,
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
skillId = 1001162,
rage = 25,
affect = {
{
toPos = 1,
hp = -2852,
rage = 0,
effect = 2,
},
{
toPos = 2,
hp = -1152,
rage = 0,
effect = 2,
},
{
toPos = 3,
hp = -1844,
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
fromPos = 2,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 8,
hp = -2325,
rage = 10,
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
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 8,
hp = -2542,
rage = 10,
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
hp = -2511,
rage = 10,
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
skillId = 1002162,
rage = 25,
affect = {
{
toPos = 3,
hp = -2852,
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
skillId = 1002008,
rage = 25,
affect = {
{
toPos = 8,
hp = -3549,
rage = 10,
effect = 2,
},
},
dead = {8},
},
},
{
delay = {
time = 0.5,
},
},
{
ain = {
heroId = 5,
posId = 8,
time = 0.5,
type = 5,
},
},
---------打斗结束
{
chat = {
delay = 2.62,
content = TR("嗯？原来是只狸猫！"),
type = 1,
pos = 2,
sound = "398.mp3",
sound1= "3981.mp3",
},
},
{
delay = {
time = 2.62,
},
},
{
chat = {
delay = 3.14,
content = TR("你这蠢货妖怪，快给我滚开，否则的话——"),
type = 2,
pos = 3,
sound = "399.mp3",
},
},
{
delay = {
time = 3.14,
},
},
{
chat = {
delay = 1.91,
content = TR("我……我要被杀了……"),
type = 1,
pos = 8,
sound = "400.mp3",
},
},
{
delay = {
time = 1.91,
},
},
},
}
return BattleScript
