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
            file = "nfjl.jpg",  -- 地图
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
                tag    = "Yura Tóc Ngược",   -- 本剧情主将唯一标识
                heroID = 12011022, -- 主角
                pos    = DEFINE.right, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
        },
    },
    {
        -- 打字机
        typer = {
            tag  = "line1",
            text = "Mọi người đi theo sợi tóc phát sáng……",
            size = 35,     -- 字体大小
            y    = 350,    -- 高度(总高1136)
        },
    },
    {
        -- 延时
        delay = {
            time = 1.5,   -- 时长 1.5 秒
        },
    },
    {
        typer = { -- 删除文字
            tag = "__all__", -- 特殊tag,表示所有显示的字体
            -- 不传入text，表示删除文字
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
            text      = "Quả cầu tóc……Đây là xào huyệt của Yura sao?",
            emotion = "8",
            sound     = "148.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Yura Tóc Ngược", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Xem ta bắt được con mồi đẹp chưa. Ngươi là Inuyasha sao?",
            sound     = "149.mp3",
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
            text      = "Ngươi chính là tên Yura gì đó ư!",
            emotion = "2",
            sound     = "150.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Yura Tóc Ngược", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Giới quỷ chúng ta đang bàn về ngươi, tên Bán Yêu InuYasha, hiện tại bị một ả pháp sư vừa tái sinh thu nhận làm thuộc hạ, theo ả tìm Ngọc Tứ Hồn.",
            sound     = "151.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Dám nói ta là thủ hạ của ả ngốc này! Giỡn mặt à!",
            emotion = "10",
            sound     = "152.mp3",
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
            tag       = "Yura Tóc Ngược", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Còn ngươi nữa, một Onmyoji (Pháp Sư) kém cỏi, dám làm cho Ngọc Tứ Hồn vỡ thành nhiều mảnh, đúng là ngốc.",
            sound     = "153.mp3",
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
            tag   = "Nhân Vật Chính",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Hừ!",
            emotion = "3",
            sound = "154.mp3",
            sound1    = "1541.mp3",
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Yura Tóc Ngược",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Hừ, phải giết sạch các ngươi trước, sau đó mới thong thả thu thập mấy mảnh Ngọc Tứ Hồn!",
            emotion = "9",
            sound = "155.mp3",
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
