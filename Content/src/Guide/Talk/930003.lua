--[[
    文件名：Guide.Talk.demo.lua
    描述：新手引导对话场景配置demo
    创建人：杨科
    创建时间：2016.05.11
-- ]]
local DEFINE = TalkView.DEF

local Talk_demo = {
    {
        color = {
            type = "blank",
        },
    },
    -- {
    --     -- 切换天气
    --     weather = {
    --         type = DEFINE.snow,
    --     },
    -- },
    {
        -- 主将出现(可多个)
        heroIn = {
           {
                tag    = "Bà Kaede",
                heroID = 12011012,
                pos    = DEFINE.right, -- 站右边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Kagome",   -- 本剧情主将唯一标识
                heroID = 12011005, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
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
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tên...tên này.. đúng là mạnh thật…",
            emotion = "10",
            sound     = "111.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Kagome",
            },
        },
    },
      {
        -- 主将出现(可多个)
        heroIn = {
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
        },
    },
    {
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Giỡn sao? Nát bét rồi vẫn còn cử động! Có lẽ do Ngọc Tứ Hồn",
            emotion = "2",
            sound     = "112.mp3",
            sound1    = "1121.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Nhân Vật Chính",
            },
            {
                tag    = "Bà Kaede",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Kagome",
                heroID = 12011005,
                pos    = DEFINE.left, -- 站右边
            },
            {
                tag    = "Bà Kaede",
                heroID = 12011012,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Bà Kaede",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Nếu không lấy Ngọc Tứ Hồn ra, yêu quái sẽ tái sinh!",
            sound = "113.mp3",
        },
    },
    {
        delay = {
            time = 0.3,
        },
    },
    {
        topCircle = {
            show = true,
            file = "ui/c_254.png",
            radius = 0,
            speed = 10,
            pos = cc.p(630+200, 320),
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Kagome",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "A thấy rồi, đằng kia!",
            sound = "114.mp3",
        },
    },
    {
        delay = {
            time = 1,
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Bà Kaede",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Chỉ có cô mới có tư cách sở hữu Ngọc Tứ Hồn ……Vì cô rất giống với Kikyo.",
            sound = "115.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Bà Kaede",
            },
        },
    },
    {
        heroIn = {
            {
                tag    = "Inuyasha",
                heroID = 12011004,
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
        talk = {  -- talk 会激活该主将
            tag   = "Inuyasha",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Cẩn thận!",
            emotion = "2",
            sound = "116.mp3",
        },
    },
    {
        delay = {
            time = 0.8,
        },
    },

    -- 结束后自动闭幕
}

return Talk_demo
