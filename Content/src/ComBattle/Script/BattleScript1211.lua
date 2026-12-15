local delaytime = 4
local BattleScript = {
-------------
map = "tingyuan",
guider = true,
hero = {
[1212112] = {
config = 1211112,
scale = 1,
name = TR("冥加爷爷"),
},
[1211121] = {
config = 1211121,
scale = 1,
name = TR("妖气"),
},
[1211122] = {
config = 1211122,
scale = 1,
name = TR("幻妖"),
},
[1] = {
formationId = 1,
scale = 1,
},
},

formation = {
-- [1] = 1212112,
-- [3] = 1,
-- [7] = 1211121,
-- [8] = 1211122,
-- [9] = 1211121,
-- [10] = 1211122,
-- [11] = 1211122,
-- [12] = 1211122,
},
action = {
{
music = {--加载音乐
file = "xiee.mp3",
},
},
{
delay = {
time = 0.2,
},
},
{
ain = {
heroId = 1212112,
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
ain = {
heroId = 1211121,
posId = 7,
time = 0.5,
type = 5,
},
},
{
ain = {
heroId = 1211121,
posId = 9,
time = 0.5,
type = 5,
},
},
{
ain = {
heroId = 1211122,
posId = 8,
time = 0.5,
type = 5,
},
},
-- 				{
-- 	ain = {
-- 		heroId = 1211122,
-- 		posId = 10,
-- 		time = 0.5,
-- 		type = 5,
-- 	},
-- },
{
ain = {
heroId = 1211122,
posId = 11,
time = 0.5,
type = 5,
},
},
-- 				{
-- 	ain = {
-- 		heroId = 1211122,
-- 		posId = 12,
-- 		time = 0.5,
-- 		type = 5,
-- 	},
-- },
{
delay = {
time = 0.8,
},
},
{
chat = {
delay = 3.21,
content = TR("这里是什么地方？怎么到处都是雾气？"),
type = 1,
pos = 3,
sound = "181.mp3",
sound1= "1811.mp3",
},
},
{
delay = {
time = 3.21,
},
},
{
chat = {
delay = 2.06,
content = TR("这是无女制造的环境。"),
type = 1,
pos = 1,
sound = "182.mp3",
},
},
{
delay = {
time = 2.06,
},
},
{
chat = {
delay = 5.07,
content = TR("难道就是那些失去孩子的母亲的怨念产生的妖怪？"),
type = 1,
pos = 3,
sound = "183.mp3",
sound1= "1831.mp3",
},
},
{
delay = {
time = 5.07,
},
},
{
chat = {
delay = 3.89,
content = TR("是呀，我们必须尽快找到犬夜叉少爷才行！"),
type = 1,
pos = 1,
sound = "184.mp3",
},
},
{
delay = {
time = 3.89,
},
},
--------自动战斗
{
autoBattle = true,
},
},
}
return BattleScript
