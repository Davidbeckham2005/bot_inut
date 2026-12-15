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
            file = "yj.jpg",  -- 地图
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
                tag    = "Naraku",   -- 本剧情主将唯一标识
                heroID = 12012052, -- 主角
                name   = "Naraku",
                pos    = DEFINE.right, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Bà Kaede",   --剧情主将唯一标识
                heroID = 12011012, -- 主角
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
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Naraku, ngươi quả nhiên là Nhện Quỷ?",
            emotion = "9",
            sound     = "487.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Naraku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "“Nhện Quỷ”? Cái tên đáng nhớ……",
            sound     = "488.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Naraku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Lũ yêu quái sớm đã bị Nhện Quỷ ăn thịt……Yêu quái hợp thể, tạo ra ta……",
            sound     = "489.mp3",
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
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Inuyasha",
                heroID = 12011004,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tại sao ngươi lại muốn ta và Kikyo tàn sát lẫn nhau?",
            emotion = "2",
            sound     = "490.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Naraku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ngọc Tứ Hồn chỉ đẹp khi bị bị nhiễm bẩn……",
            sound     = "491.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Nhân Vật Chính",
                heroID = 0,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ, chiến nào!",
            emotion = "2",
            sound     = "492.mp3",
            sound1    = "4921.mp3",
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
