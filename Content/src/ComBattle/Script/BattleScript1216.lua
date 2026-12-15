local delaytime = 4
local BattleScript = {
-------------打逆发结罗战斗
map = "langyawangshandong",
guider = true,
hero = {
------己方
[1115111] = {
config = 1216111,
scale = 1,
name = TR("戈薇"),
},
[1115113] = {
config = 1316112,
scale = 1,
name = TR("犬夜叉"),
},
[1211112] = {
config = 1216113,
scale = 1,
name = TR("冥加爷爷"),
},
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[1216121] = {
config = 1216121,
scale = 1,
name = TR("鬼火"),
},
[1216122] = {
config = 1216122,
scale = 1.4,
name = TR("邪见"),
},
[1216124] = {
config = 1216124,
scale = 1,
name = TR("白骨怪"),
},
[2] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_shashengwan",
normalId = {1001042},
skillId = {1002042},
scale = 1.4,
name = TR("杀生丸"),
},

},

formation = {
[1] = 1115113,
[3] = 1,
[4] = 1115111,
[6] = 1211112,
-----
[7] = 1216121,
[8] = 2,
[9] = 1216121,
[10] = 1216124,
[11] = 1216122,
[12] = 1216124,
},
action = {
{
delay = {
time = 1,
},
},
{
chat = {
delay = 6.6,
content = TR("哼，铁碎牙注定是我的。邪见，解决他们。"),
type = 1,
pos = 8,
sound = "200.mp3",
},
},
{
delay = {
time = 6.6,
},
},
{
chat = {
delay = 2.2,
content = TR("交给我吧！杀生丸少爷！"),
type = 1,
pos = 11,
sound = "201.mp3",
},
},
{
delay = {
time = 2.2,
},
},
---------杀生丸离场
{
aout = {
posId = 8,
time = 1,
type = 5,
},
},
{
delay = {
time = 1,
},
},
{
move = {
from = 11,
to = 8,
time = 1.5,
},
},
{
chat = {
delay = 2.6,
content = TR("我邪见是不会给你丢脸的，杀生丸少爷！"),
type = 2,
pos = 8,
sound = "202.mp3",
},
},
{
delay = {
time = 2.6,
},
},
{
chat = {
delay = 1.41,
content = TR("真是个碍事的家伙！"),
type = 2,
pos = 3,
sound = "203.mp3",
sound1= "2031.mp3",
},
},
{
delay = {
time = 1.41,
},
},
--------自动战斗
{
autoBattle = true,
},
},
}
return BattleScript
