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
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Myoga",   -- 本剧情主将唯一标识
                heroID = 12011010, -- 主角
                pos    = DEFINE.right, -- 站左边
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
    --         text = "阿篱和犬夜叉离开枫之村前去寻找四魂之玉",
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
    --     -- 打字机
    --     typer = {
    --         tag  = "line2",
    --         text = "一个又小又蠢的家伙似乎找上了你...",
    --         size = 44,
    --         y    = 320,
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
            text      = "Kagome và Inuyasha, sáng sớm đã đi tìm Ngọc Tứ Hồn, bỏ ta lại 1 mình……",
            sound     = "173.mp3",
            sound1    = "1731.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hử? Có bọ chét?! Chết đi!",
            emotion = "3",
            sound     = "174.mp3",
            sound1    = "1741.mp3",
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
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "……Lại……Lại bị đập bẹp……",
            emotion = "4",
            sound     = "175.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ơ?……Ngươi là ai?",
            sound     = "176.mp3",
            sound1    = "1761.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cuối cùng tìm được ngươi rồi, ta là Myoga tùy tùng của cha Inuyasha……Inuyasha hiện đang gặp nguy hiểm.",
            emotion = "8",
            sound     = "177.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Nguy hiểm? Họ giờ đang ở đâu?",
            emotion = "2",
            sound     = "178.mp3",
            sound1    = "1781.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Sesshomaru đã bắt Inuyasha, hãy mau đến cứu thiếu gia!",
            emotion = "8",
            sound     = "179.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ừ, mảnh Ngọc Tứ Hồn không thể rơi vào tay của yêu quái",
            emotion = "2",
            sound     = "180.mp3",
            sound1    = "1801.mp3",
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
