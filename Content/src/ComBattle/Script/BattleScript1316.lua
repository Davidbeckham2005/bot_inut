local delaytime = 0.5
local BattleScript = {
-------------打逆发结罗战斗
map = "dixiamuxue",
guider = true,
hero = {
------己方
[1115111] = {
config = 1316111,
scale = 1,
name = TR("七宝"),
},
[1115113] = {
config = 1316112,
scale = 1,
name = TR("犬夜叉"),
},
[1211112] = {
config = 1316113,
scale = 1,
name = TR("冥加爷爷"),
},
[1] = {
formationId = 1,
scale = 1,
},
-------对方
[1316122] = {
config = 1316122,
scale = 1,
name = TR("满天"),
},
[1316124] = {
config = 1316124,
scale = 1,
name = TR("黑暗妖兽"),
},
[1316121] = {
config = 1316121,
scale = 1,
name = TR("雷妖"),
},
},

formation = {
------己方
-- [1] = 1115113,
-- [3] = 1,
-- [4] = 1115111,
-- [6] = 1211112,
-----敌方
[7] = 1316124,
[8] = 1316122,
[9] = 1316124,
[10] = 1316121,
[11] = 1316121,
[12] = 1316121,
},
action = {
{
delay = {
time = 0.2,
},
},
{
ain = {
heroId = 1115113,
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
heroId = 1115111,
posId = 4,
time = 0.5,
type = 1,
},
},
{
ain = {
heroId = 1211112,
posId = 6,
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
delay = 1.41,
content = TR("够了，你这秃头的家伙！"),
type = 2,
pos = 1,
sound = "248.mp3",
},
},
{
delay = {
time = 1.41,
},
},
{
chat = {
delay = 4.31,
content = TR("唔……！我最恨别人说我是秃头了！"),
type = 2,
pos = 8,
sound = "249.mp3",
},
},
{
delay = {
time = 4.31,
},
},
{
autoBattle = true,
},
---------七宝挂了
},
}
return BattleScript
