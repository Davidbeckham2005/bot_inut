local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "shenmusenlin",
guider = true,
hero = {
[11] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_nifajieluo",
normalId = {1001042},
skillId = {1002042},
scale = 1.4,
name = TR("逆发结罗"),
},
[13] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_buzha",
normalId = {1001074},
skillId = {1002074},
scale = 1,
name = TR("布吒"),
},
[14] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_chuyun",
normalId = {1001101},
skillId = {1002101},
scale = 1,
name = TR("出云"),
},
[12] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_beikongzhidecunminnv",
normalId = {1001130},
skillId = {1002130},
scale = 1,
name = TR("被控制的女村民"),
},
[15] = {
cHP = 500,
mHP = 500,
cRP = 50,
figureName = "hero_beikongzhidecunminnan",
normalId = {1001129},
skillId = {1002129},
scale = 1,
name = TR("被控制的男村民"),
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
--[8] = 11,
--[1] = 2,
-- [2] = 4,
--[6] = 1,
--[4] = 3,
-- [8] = 11,
-- [10] = 12,
-- [12] = 12,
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
posId = 2,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 13,
posId = 4,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 14,
posId = 6,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 15,
posId = 7,
time = 0.5,
type = 2,
},
},
{
ain = {
heroId = 15,
posId = 9,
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
{
chat = {
delay = 2.64,
content = TR("呵呵呵，看来该做个了结了！"),
type = 1,
pos = 8,
sound = "136.mp3",
},
},
{
delay = {
time = 2.64,
},
},
{
chat = {
delay = 2.46,
content = TR("觉悟吧，你这个操纵头发的妖魔!"),
type = 2,
pos = 2,
sound = "137.mp3",
sound1= "1371.mp3",
},
},
{
delay = {
time = 2.46,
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
hp = -1625,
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
-------
{
fight = {
fromPos = 8,
skillId = 1001042,
rage = 25,
affect = {
{
toPos = 2,
hp = -127,
rage = 0,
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
skillId = 1001130,
rage = 25,
affect = {
{
toPos = 2,
hp = -11,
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
skillId = 1001130,
rage = 25,
affect = {
{
toPos = 2,
hp = -15,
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
fromPos = 2,
skillId = "nuji",
rage = -125,
affect = {
{
toPos = 8,
hp = -1625,
rage = 0,
effect = 4,
},
{
toPos = 10,
hp = -589,
rage = 0,
effect = 2,
},
{
toPos = 12,
hp = -733,
rage = 0,
effect = 2,
},
},
dead = {10,12},
},
},
{
fight = {
fromPos = 4,
skillId = 1001074,
rage = 25,
affect = {
{
toPos = 7,
hp = -15,
rage = 25,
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
fromPos = 6,
skillId = 1001101,
rage = 25,
affect = {
{
toPos = 9,
hp = -15,
rage = 25,
effect = 4,
},
},
dead = {9},
},
},
{
delay = {
time = 0.3,
},
},
---------打斗结束
{
delay = {
time = 1,
},
},
{
chat = {
delay = 7.42,
content = TR("这么顽强的家伙，真有趣。不过四魂之玉碎片是我的了。"),
type = 1,
pos = 8,
sound = "138.mp3",
},
},
{
delay = {
time = 7.42,
},
},
{
chat = {
delay = 5.38,
content = TR("还有那个半妖的银色头发，我也一定要拿到！"),
type = 1,
pos = 8,
sound = "139.mp3",
},
},
{
delay = {
time = 5.38,
},
},
{
aout = {
posId = 8,
time = 0.8,
type = 2,
},
},
{
delay = {
time = 0.5,
},
},
{
move = {
from = 2,
to = 8,
time = 1,
},
},
-- {
-- 	delay = {
-- 		time = 0.5,
-- 	},
-- },
{
chat = {
delay = 0.81,
content = TR("等等！"),
type = 2,
pos = 8,
sound = "140.mp3",
sound1= "1401.mp3",
},
},
{
delay = {
time = 0.81,
},
},
},
}
return BattleScript
