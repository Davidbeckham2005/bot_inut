--[[
    文件名：Guide.Talk.demo.lua
    描述：新手引导对话场景配置demo
    创建人：杨科
    创建时间：2016.05.11
-- ]]
local DEFINE = TalkView.DEF

local Talk_demo = {
    {
        -- 切换地图
        map = {
            file = "sdsl.jpg",  -- 地图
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
                tag    = "Inuyasha",   -- 本剧情主将唯一标识
                heroID = 12011004, -- 主角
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cuối cùng tìm được tiểu hồ ly rồi.",
            emotion = "2",
            sound     = "239.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Các ngươi hãy nghe cho rõ...",
            emotion = "2",
            sound     = "240.mp3",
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
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Này, sao ngươi lại đánh ta?!",
            emotion = "4",
            sound     = "241.mp3",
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
            text      = "Tốt quá, may là mảnh Ngọc Tứ Hồn vẫn còn.",
            sound     = "242.mp3",
            sound1    = "2421.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hai người ồn đủ chưa, Kagome đã bị Manten bắt đi rồi, chúng ta mau đi cứu cô ấy nào!",
            emotion = "2",
            sound     = "243.mp3",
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
                tag    = "Inuyasha",
                heroID = 12011004,
                pos    = DEFINE.left, -- 站右边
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cái gì?! Gừ, chúng ta mau đuổi theo nào!",
            emotion = "2",
            sound     = "244.mp3",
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
