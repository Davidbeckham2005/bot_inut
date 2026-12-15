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
            file = "ym.mp3",
        },
    },
    {
        -- 切换地图
        map = {
            file = "sm.jpg",  -- 地图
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
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Shippo",   -- 本剧情主将唯一标识
                heroID = 12011009, -- 主角
                pos    = DEFINE.right, -- 站左边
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
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Này……Sao gần đây ngươi có nhiều tâm sự vậy……Lại gặp ác mộng à?",
            emotion = "2",
            sound     = "390.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Có lẽ……đây chỉ là ác mộng.",
            sound     = "391.mp3",
            sound1    = "3911.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Shippo",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Inuyasha",
                heroID = 12011004,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hơ, FA quá lâu đâm ra như vậy đó……",
            emotion = "10",
            sound     = "392.mp3",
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
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đến lúc này người vẫn được tính là FA?",
            emotion = "3",
            sound     = "393.mp3",
            sound1    = "3931.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Nhân Vật Chính",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Shippo",
                heroID = 12011009,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Nói thật đi Inuyasha, quan hệ của ngươi và Kagome tiến triển đến đâu rồi?",
            sound     = "394.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ… Nhóc con…",
            emotion = "5",
            sound     = "395.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
            },
            {
                tag    = "Shippo",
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
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ơ? Tiếng gì vậy?",
            emotion = "10",
            sound     = "396.mp3",
        },
    },
        {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "？？？",
                heroID = 12013055,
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
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Các ngươi! Đừng hòng rời khỏi đây!",
            sound     = "397.mp3",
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
