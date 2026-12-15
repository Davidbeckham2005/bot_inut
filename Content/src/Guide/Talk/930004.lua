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
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Inuyasha",   -- 本剧情主将唯一标识
                heroID = 12011004, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Yura Tóc Ngược",   -- 本剧情主将唯一标识
                heroID = 12011022, -- 主角
                pos    = DEFINE.right, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
        },
    },
    -- {
    --     -- 黑幕控制
    --     curtain = {
    --         open = true,  -- 打开
    --         time = 0.5,   -- 开幕动作时长
    --     },
    -- },
    -- {
    --     -- 地图滚动
    --     mapMove = {
    --         move = true, -- 开始或者停止滚动
    --         time = 12,   -- 时长（变相控制速度）
    --     },
    -- },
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Umm...!",
            emotion = "4",
            sound     = "160.mp3",
        },
    },
    {
        talk = {
            tag       = "Yura Tóc Ngược", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Haha, ta là bất tử!",
            emotion = "9",
            sound     = "161.mp3",
        },
    },
                 {
                        -- 抖动
                        shake = {
                            type = DEFINE.shake1,
                        }
                    },
    {
        talk = {
            tag       = "Yura Tóc Ngược", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tiếp chiêu nào...!",
            emotion = "10",
            sound     = "162.mp3",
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
                tag    = "Kagome",
                heroID = 12011005,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Kagome",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Là nó!",
            emotion = "8",
            sound = "163.mp3",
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
            tag   = "Yura Tóc Ngược",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Cái gì?!",
            emotion = "8",
            sound = "164.mp3",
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
