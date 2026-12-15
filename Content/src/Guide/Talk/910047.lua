--[[
    文件名：Guide.Talk.demo.lua
    描述：新手引导对话场景配置demo
    创建人：杨科
    创建时间：2016.05.11
-- ]]
local DEFINE = TalkView.DEF

local Talk_demo = {
        {
        music = {
            file = "xiee.mp3",
        },
    },
    {
        -- 切换地图
        map = {
            file = "nlcc.jpg",  -- 地图
            move = true,              -- 创建后是否移动
        },
    },
    {
        -- 切换天气
        weather = {
            type = DEFINE.snow,
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            { -- 因为支持多个，所以这里多一层括号
                tag    = "？？？",   -- 本剧情主将唯一标识
                heroID = 12012052, -- 主角
                name   = "？？？",
                pos    = DEFINE.right, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Sesshomaru",   --剧情主将唯一标识
                heroID = 12012005, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
        },
    },
    {
        -- 黑幕控制
        curtain = {
            open = true,  -- 打开
            time = 0.5,   -- 开幕动作时长
        },
    },
    {
        -- 地图滚动
        mapMove = {
            move = true, -- 开始或者停止滚动
            time = 12,   -- 时长（变相控制速度）
        },
    },
    {
        -- 显示对话框面板(默认不显示，需要在talk前调用一次)
        textBD = {
            show = true,
            -- text = "xxx",  -- 如果加上text会将文字显示在面板上
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Sesshomaru, gã này đã khảm mảnh Ngọc Tứ Hồn vào tay, có thể lấy được Thiết Toái Nha.",
            sound     = "424.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Còn một ổ, có thể giúp ích được cho ngươi……",
            sound     = "425.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ, ngươi vừa nói, ngươi cũng là kẻ thù của Inuyasha.",
            sound     = "426.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Nói như vậy ngươi muốn lợi dụng ta để diệt Inuyasha, đúng không?",
            sound     = "427.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Chuẩn.",
            sound     = "428.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "？？？",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Jaken",
                heroID = 12012006,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
                            {
                        -- 抖动
                        shake = {
                            type = DEFINE.shake1,
                        }
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tên này quá xấc xược rồi!",
            emotion = "5",
            sound     = "429.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Thật thú vị, cánh tay này ta giữ nha.",
            sound     = "430.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ……? Thiếu gia Sesshomaru?",
            emotion = "8",
            sound     = "431.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Jaken",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Naraku",
                heroID = 12012052,
                name   = "Naraku",
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Vậy hãy cho ta biết tên ngươi nào.",
            sound     = "432.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Naraku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ta là Naraku.",
            sound     = "433.mp3",
        },
    },
    {
        delay = {
            time = 0.5,
        },
    },
    -- 结束后自动闭幕
}

return Talk_demo
