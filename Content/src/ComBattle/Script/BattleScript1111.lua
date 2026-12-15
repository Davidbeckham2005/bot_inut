local delaytime = 0.5
local BattleScript = {
map = "nongtian",
guider = true,
hero = {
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
[1111113] = {
config = 1111113,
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
---------
[1111121] = {
config = 1111121,
scale = 1,
name = TR("被控制的女村民"),
},
},
formation = {
[9] = 1111121,
[10] = 1111121,
[12] = 1111121,
},
action = {
{
delay = {
time = 0.2,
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
heroId = 1111113,
posId = 1,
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
delay = 3.8,
content = TR("嗯？看起来好像全部是村里的女孩子。"),
type = 1,
pos = 1,
sound = "122.mp3",
},
},
{
delay = {
time = 3.8,
},
},
{
chat = {
delay = 1.41,
content = TR("他们身上的妖气好浓烈！"),
type = 1,
pos = 3,
sound = "123.mp3",
sound1= "1231.mp3",
},
},
{
delay = {
time = 1.41,
},
},
{
autoBattle = true,
},
},
}
return BattleScript
