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
    -- {
    --     -- 打字机
    --     typer = {
    --         tag  = "line1",
    --         text = "日暮戈薇不小心打碎了四魂之玉...",
    --         size = 50,     -- 字体大小
    --         y    = 420,    -- 高度(总高1136)
    --     },
    -- },
    -- {
    --     -- 延时
    --     delay = {
    --         time = 0.5, -- 时长 0.5 秒
    --     },
    -- },
    -- {
    --     -- 延时
    --     delay = {
    --         time = 1.5,   -- 时长 1.5 秒
    --     },
    -- },
    -- {
    --     typer = { -- 删除文字
    --         tag = "__all__", -- 特殊tag,表示所有显示的字体
    --         -- 不传入text，表示删除文字
    --     },
    -- },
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
            text      = "Đáng ghét……Mảnh Tứ Hồn rải rác khắp nơi, nếu bị yêu quái nhặt được thì phiền đó!",
            emotion = "2",
            sound     = "117.mp3",
            sound1    = "1171.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Này! Tên Onmyoji (Pháp Sư) khả nghi kia, sao ngươi lại xuất hiện ở Thôn Kaede?!",
            emotion = "10",
            sound     = "118.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Khả nghi?! … …đồ tai nhọn như ngươi mới đáng ngờ đó!",
            emotion = "3",
            sound     = "119.mp3",
            sound1    = "1191.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ, không khai à, thế đừng trách ta",
            emotion = "2",
            sound     = "120.mp3",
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
                tag    = "Dân làng kỳ lạ",
                heroID = 12013043,
                pos    = DEFINE.right, -- 站右边
            },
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
        talk = {  -- talk 会激活该主将
            tag   = "Dân làng kỳ lạ",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "！！！",
            delay = 1,
        },
    },
    {
        talk = {  -- talk 会激活该主将
            tag   = "Inuyasha",
            -- 对话中用 "?=@" 表示玩家名称
            text  = "Hử?! Chuyện gì xảy ra với dân làng?!",
            emotion = "5",
            sound = "121.mp3",
        },
    },
    {
        delay = {
            time = 0.2,
        },
    },

    -- 结束后自动闭幕
}

return Talk_demo
