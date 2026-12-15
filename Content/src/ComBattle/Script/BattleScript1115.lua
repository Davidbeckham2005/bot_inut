local delaytime = 4
local BattleScript = {
map = "nfjlql",
guider = true,
-------------打逆发结罗战斗
hero = {
[11] = {
cHP = 25000,
mHP = 25000,
cRP = 50,
figureName = "hero_nifajieluo",
normalId = {1001042},
skillId = {1002042},
scale = 1.4,
name = TR("逆发结罗"),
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
figureName = "hero_fengnaonao",
normalId = {1001032},
skillId = {1001032},
scale = 1,
name = TR("枫姥姥"),
},
[5] = {
cHP = 1000,
mHP = 1000,
cRP = 50,
figureName = "hero_beikongzhidecunminnv",
normalId = {1001130},
skillId = {1002130},
scale = 1,
name = TR("被控制的村民"),
},
[6] = {
cHP = 1000,
mHP = 1000,
cRP = 50,
figureName = "hero_baiguguai",
normalId = {1001148},
skillId = {1002148},
scale = 1,
name = TR("白骨怪"),
},
[4] = {------------list01(改成玩家选择形象)
formationId = 1,--主角默认显示在阵容1号位
scale       = 1,
},
},
formation = {
[8] = 11,
[7] = 5,
[9] = 5,
[11] = 5,
[10] = 6,
[12] = 6,
-- [1] = 2,
-- [3] = 4,
-- [6] = 1,
-- [4] = 3,
},
action = {
{
delay = {
time = 0.2,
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
heroId = 1,
posId = 6,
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
delay = {
time = 1,
},
},
{
chat = {
delay = 3.45,
content = TR("想要解决掉我？我要让你后悔出现在我面前！"),
type = 2,
pos = 1,
sound = "156.mp3",
},
},
{
delay = {
time = 3.45,
},
},
{
chat = {
delay = 1.96,
content = TR("不要太自信了！!"),
type = 1,
pos = 8,
sound = "157.mp3",
},
},
{
delay = {
time = 1.96,
},
},
--------战斗，主角、犬夜叉上场，主角被打到受伤状态
{
fight = {
fromPos = 3,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 7,
hp = -2825,
rage = 10,
effect = 4,
},
},
dead = {7},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 9,
hp = -2959,
rage = 10,
effect = 2,
},
{
toPos = 12,
hp = -3259,
rage = 10,
effect = 4,
},
},
dead = {9,12},
},
},
-- {
-- 	delay = {
-- 		time = 0.8,
-- 	},
-- },
-- {
-- 	fight = {
-- 		fromPos = 4,
-- 		skillId = 1001032,
-- 		rage = 25,
-- 		affect = {
-- 			{
-- 				toPos = 8,
-- 				hp = -3237,
-- 				rage = 10,
-- 				effect = 3,
-- 			},
-- 		},
-- 		dead = {},
-- 	},
-- },
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 6,
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 11,
hp = -3549,
rage = 10,
effect = 2,
},
{
toPos = 10,
hp = -3211,
rage = 10,
effect = 4,
},
},
dead = {11,10},
},
},
{
delay = {
time = 0.3,
},
},
-------------------------------------------
{
fight = {
fromPos = 8,
skillId = 1001042,
rage = 25,
affect = {
{
toPos = 6,
hp = -1852,
rage = 0,
effect = 4,
},
},
dead = {},
},
},
{
ain = {
heroId = 6,
posId = 7,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 6,
posId = 9,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 6,
posId = 10,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 6,
posId = 11,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 6,
posId = 12,
time = 0.5,
type = 2,
},
},
{
delay = {
time = 0.3,
},
},
--------------------------------------------
{
fight = {
fromPos = 3,
skillId = "pugong",
rage = 25,
affect = {
{
toPos = 7,
hp = -2825,
rage = 10,
effect = 4,
},
},
dead = {7},
},
},
{
delay = {
time = 0.3,
},
},
{
fight = {
fromPos = 1,
skillId = 1001008,
rage = 25,
affect = {
{
toPos = 9,
hp = -3087,
rage = 10,
effect = 2,
},
{
toPos = 12,
hp = -3233,
rage = 10,
effect = 2,
},
},
dead = {9,12},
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
skillId = 1001009,
rage = 25,
affect = {
{
toPos = 11,
hp = -3521,
rage = 10,
effect = 2,
},
{
toPos = 10,
hp = -3761,
rage = 10,
effect = 4,
},
{
toPos = 12,
hp = -3231,
rage = 10,
effect = 4,
},
},
dead = {11,10,12},
},
},
{
delay = {
time = 0.3,
},
},

--------------------------------------
{
fight = {
fromPos = 8,
skillId = 1001042,
rage = 25,
affect = {
{
toPos = 1,
hp = -2852,
rage = 0,
effect = 2,
},
{
toPos = 3,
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
time = 1,
},
},
---------打斗结束
{
chat = {
delay = 1.96,
content = TR("好、好顽固……！"),
type = 1,
pos = 3,
sound = "158.mp3",
sound1= "1581.mp3",
},
},
{
delay = {
time = 1.96,
},
},
{
chat = {
delay = 1.93,
content = TR("犬夜叉，小心！"),
type = 2,
pos = 6,
sound = "159.mp3",
},
},
{
delay = {
time = 1.93,
},
},
----------逆发结罗攻击犬夜叉，犬夜叉被打成受伤状态
{
fight = {
fromPos = 8,
skillId = 1002042,
rage = -115,
affect = {
{
toPos = 1,
hp = -3844,
rage = 0,
effect = 2,
},
},
dead = {},
},
},
{
delay = {
time = 1,
},
},
{
message = {
messageId = 930004,
},
},
},
}
return BattleScript
