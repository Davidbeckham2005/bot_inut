-- Guide.TalkView.DefaultConfig.lua
-- Author: 杨科
-- Date: 2016-05-06 10:52:17
--

local config = {
viewSize = cc.size(CONFIG_SCREEN_WIDTH, 472),

zOrder = {
map          = 0,
circleNode   = 1,
weatherNode  = 11,  -- 放在对话框和人物后面
heroNode     = 25,  -- 人物
textNode     = 34,  -- 对话框
textLabel    = 37,  -- 文字
textBtn      = 45,
weatherNode2 = 55,  -- 放在对话框和人物前面
pickBtn      = 125, -- 选择按钮
skipBtn      = 225, -- 跳过按钮
curtainNode  = 235,
},

frontTextNode = {2, 3, 4},
frontTextColor = cc.c3b(0xFF, 0xFF, 0xFF),


textSize = 26,          -- 对话框内字体大小

autoSkipCount = 5,      -- 自动跳过等待时间

pickBtnPosition = {
[2] = {
{"sy_85.png", cc.p(CONFIG_SCREEN_WIDTH / 2, 430)},
{"sy_85.png", cc.p(CONFIG_SCREEN_WIDTH / 2, 430 - 80),},
},
[3] = {
{"sy_85.png", cc.p(CONFIG_SCREEN_WIDTH / 2, 430 + 80),},
{"sy_85.png", cc.p(CONFIG_SCREEN_WIDTH / 2, 430),},
{"sy_85.png", cc.p(CONFIG_SCREEN_WIDTH / 2, 430 - 80),},
},
}
}

return config
