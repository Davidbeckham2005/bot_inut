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
                tag    = "Kagome",   -- 本剧情主将唯一标识
                heroID = 12011005, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Hiten",   -- 本剧情主将唯一标识
                heroID = 12012015, -- 主角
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
                        -- 抖动
                        shake = {
                            type = DEFINE.shake1,
                        }
                    },
    {
        -- 说话
        talk = {
            tag       = "Hiten", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Manten!!....Đáng ghét!",
            emotion = "2",
            sound     = "258.mp3",
        },
    },
    {
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Sao?! Hắn đang ăn thịt em trai sao?",
            emotion = "10",
            sound     = "259.mp3",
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
            {
                tag    = "Nhân Vật Chính",
                heroID = 0,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hắn đã hấp thụ mảnh Ngọc Tứ Hồn của Manten! Cẩn thận!",
            emotion = "2",
            sound     = "260.mp3",
            sound1    = "2601.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Hiten", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Các ngươi...Tuyệt không thể tha thứ!",
            emotion = "2",
            sound     = "261.mp3",
        },
    },
    {
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cẩn thận Lôi Kích của hắn!",
            emotion = "2",
            sound     = "2611.mp3",
            sound1    = "26111.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Nhân Vật Chính",
            },
            {
                tag    = "Hiten",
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
            {
                tag    = "Kagome",
                heroID = 12011005,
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
            tag   = "Kagome",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Ah!",
            emotion = "9",
            sound = "262.mp3",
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
            text  = "Kagome! Shippo!",
            emotion = "2",
            sound = "263.mp3",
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
