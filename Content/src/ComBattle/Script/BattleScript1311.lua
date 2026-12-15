local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "pocunzhuang",
guider = true,
hero = {
------己方
[1115111] = {
config = 1311111,
scale = 1,
name = TR("戈薇"),
},
[1115113] = {
config = 1311112,
scale = 1,
name = TR("犬夜叉"),
},
[1211112] = {
config = 1311113,
scale = 1,
name = TR("冥加爷爷"),
},
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[3] = {
config = 1311122,
scale = 2.5,
name = TR("???"),
},
[2] = {
cHP = 50000,
mHP = 50000,
cRP = 50,
figureName = "hero_qibao",
normalId = {1001042},
skillId = {1002042},
scale = 1.2,
name = TR("七宝"),
},
},

formation = {
[1] = 1115113,
[3] = 1,
[4] = 1115111,
[6] = 1211112,
-----
-- [8] = 3,
},
action = {
{
ain = {
heroId = 3,
posId = 8,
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
delay = 7,
content = TR("快给我，不然杀了你们！"),
type = 2,
pos = 8,
sound = "221.mp3",
},
},
{
delay = {
time = 7,
},
},
{
chat = {
delay = 1.54,
content = TR("好奇怪的东西……"),
type = 2,
pos = 4,
sound = "222.mp3",
},
},
{
delay = {
time = 1.54,
},
},
{
autoBattle = true,
},
---------七宝挂了
{
ain = {
heroId = 2,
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
chat = {
delay = 1.8,
content = TR("好痛……"),
type = 2,
pos = 8,
sound = "223.mp3",
},
},
{
delay = {
time = 1.8,
},
},
},
}
return BattleScript
