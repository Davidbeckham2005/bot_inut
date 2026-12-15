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
            file = "btgs.jpg",  -- 地图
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
                tag    = "Kagome",   -- 本剧情主将唯一标识
                heroID = 12011005, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Trụ Trì Miếu",   -- 本剧情主将唯一标识
                heroID = 12013056, -- 主角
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
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "May là có ngôi chùa, cuối cùng được nghỉ ngơi rồi.",
            sound     = "279.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Trụ Trì Miếu", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Vừa nãy mọi người gặp phải là 'Nhện Đầu Người', bọn chúng đã tấn công mấy thôn làng.",
            sound     = "280.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Kagome",
            },
            {
                tag    = "Trụ Trì Miếu",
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
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Nhện Đầu Người tấn công thôn?……Chuyện gì vậy, dựa vào cảm giác của ta, gần đây không có mảnh Ngọc Tứ Hồn mới đúng.",
            sound     = "281.mp3",
            sound1    = "2811.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Bởi vậy, nghỉ tí rồi tiếp tục lên đường mới đúng!",
            emotion = "10",
            sound     = "282.mp3",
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
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Như vậy nha……Bây giờ trên đường gặp phải Nhện Đầu Người thì sao! Chúng ta nghỉ chân ở đây đã!",
            sound     = "283.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Chuyện gì, Inuyasha hôm nay không giống với mọi khi.",
            sound     = "284.mp3",
            sound1    = "2841.mp3",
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
                tag    = "Trụ Trì Miếu",
                heroID = 12013056,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Trụ Trì Miếu", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Mọi người yên tâm, cả ngôi chùa đã được ta tạo kết giới, Nhện Đầu Người không thể vào được.",
            sound     = "285.mp3",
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
