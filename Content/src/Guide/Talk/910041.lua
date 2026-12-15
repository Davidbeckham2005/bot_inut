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
            file = "xg.jpg",  -- 地图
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
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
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
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đây là đâu? Inuyasha...Kagome...Shippo!",
            sound     = "380.mp3",
            sound1    = "3801.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Sứ mệnh của Midoriko, cố gắng tìm Naohi (phần Ánh Sáng) của Ngọc Tứ Hồn……",
            sound     = "381.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Có thể ngươi không tin, ngươi làm theo ý của Midoriko, chính là làm trái với đòi hỏi của Ngọc Tứ Hồn.",
            sound     = "382.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Lại là ngươi! Ngươi đang nói gì vậy!",
            emotion = "2",
            sound     = "383.mp3",
            sound1    = "3831.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "？？？", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Năm đó Midoriko và Banyo cùng hủy diệt, hồn của đôi bên đều nhập vào Ngọc Tứ Hồn.",
            sound     = "384.mp3",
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
            text      = "Là 1 phần của Ngọc Tứ Hồn, ngươi nên cảm nhận thử, giữa thiện và ác bên nào mạnh hơn!",
            sound     = "385.mp3",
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
                tag    = "Magatsuhi",
                heroID = 12013053,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Magatsuhi", -- 谁说话，使用"主将出现"时配置的tag
            text      = "…… ",
            delay     = 1,
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đây là gì?!",
            emotion = "2",
            sound     = "387.mp3",
            sound1    = "3871.mp3",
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
