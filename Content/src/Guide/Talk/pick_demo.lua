local demo = {
{
talk = {
tag    = "Nhân Vật Chính",
text   = "Phần này của luồng hướng dẫn nằm trong tệp khác (Guide/Talk/pick_demo.lua)。Cũng có thể cấu hình chung trong cùng một tệp",
sound  = "p_0032.mp3",
sound1 = "p_0032m.mp3",
},
},
{
pick = {
tips = "Chức năng pick cho phép thiết lập 2~3 lựa chọn",
{ -- 选项1
text = "1",
next = {
{
talk = {
tag = "Nhân Vật Chính",
text = "Dùng tệp con để tránh lồng quá nhiều cấp nhé",
},
},
},
},
{ -- 选项2
text = "2",
next = {
{
textBD = {
show = true,
text = "Lựa chọn 2",
},
},
{
delay = {
time = 1,
},
},
},
},
{ -- 选项3
text = "3",
next = {
{
talk = {
tag = "Nhân Vật Chính",
text = "Lựa chọn 3",
},
},
},
},
}, -- end of pick
},
}

-- 返回 demo.lua

return demo
