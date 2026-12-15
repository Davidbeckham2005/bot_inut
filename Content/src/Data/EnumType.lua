--[[
    文件名：EnumType
	描述：公共枚举类型定义
	创建人：liaoyuangang
	创建时间：2014.04.09
-- ]]

-- 卡牌类型
CardType = {
    eBigHero = 1,       -- 主将大卡
    eSmallHero = 2,     -- 主将小卡(头像)
    eBigProps = 3,      -- 道具大卡
    eSmallProps = 4,    -- 道具小卡
}

-- 星宿的状态
StarSignStatus = {
    eNotAcquire = 0,    -- 未获取的星宿
    eAcquired = 1,      -- 已获取的星宿
    eAll = 2,           -- 所有星宿
}

-- 学员阵营Id枚举
HeroRaceID = {
    eMianHero = 0,  -- 主角
    eWeiGuo = 1,    -- 魏国(人)(犬)
    eShuGuo = 2,    -- 蜀国（神）(杀)
    eWuGuo = 3,     -- 吴国（妖）(奈)
    eQunXiong = 4,  -- 群雄
}

-- 学员攻防辅Id枚举
HeroOffAndDefType = {
    eAttack = 1, -- 攻将
    eDefense = 2, -- 防将
    eAssist = 3, -- 辅将
}

-- 跳转页面的方式
--scene加载方式
JumpPageType = {
    eReplaceScene = 1,  -- 替换当前Scene的方式
    ePushScene = 2,     -- Push页面的方式
    eReplaceAsRootScene = 3, -- 替换为Root Scene
}

-- 背包类型枚举
BagType = {
    eProps           = 1,
    eHeroDebris      = 2,
    eEquipmentDebris = 3,
    eEquip           = 4,
    eHero            = 5,
    eGem             = 6,
    eZhenJue         = 7,
    eZhenJueDebris   = 8,
--    eStarSign = 6,
--    eWraithFood = 7,
--    eNewWraith = 8,
--    eGem = 9,
--    ePet = 10,
--    eWarfareArms = 11,
--    eWarfareSpirit = 12,
}

-- 战斗类型
BattleType = {
    eNormal         = 1,    -- 普通战役
    eElite          = 2,    -- 精英战役
    eBoss           = 3,    -- 妖王来袭（又叫Boss来袭）
    eGrab           = 4,    -- 夺宝
    eArena          = 5,    -- 决斗
    eWrestle        = 6,    -- 斗武大会
    eGGZJ           = 7,    -- 勇闯金库 (又叫格斗大会)
    eTeam           = 8,    -- 组队副本
    eTower          = 9,    -- 妖灵塔
    eXZYY           = 10,   -- 血战妖域
    eXSBZ           = 11,   -- 神秘宝藏
    eCrossServer    = 12,   -- 跨服战
    eCheckBattle    = 13,   -- 跨服战2期查看战斗
    eGuildBoss      = 14,   -- 公会Boss
    eNightmare      = 15,   -- 噩梦副本
    ePetBattle      = 16,   -- 宠物封印之洞
    eGodDomain      = 17,   -- 神域争霸战斗
    eGuildFB        = 18,   -- 公会副本
    eFairPvp        = 19,   -- 万古大会
    eUncharted      = 20,   -- 秘境匹配
    eUnchartedTerritory = 21, -- 秘境领地
}

-- 战斗关卡对白的类型
BattleNodeDlgType = {
    eClickNode = 0,     -- 点击关卡节点后的对话
    eFirstBefore = 1,    -- 第1场开始前的对白
    eFirstAfter = 2,     -- 第1场结束后的对白
    eSecondBefore = 3,   -- 第2场开始前的对白
    eSecondAfter = 4,    -- 第2场结束后的对白
    eThirdBefore = 5,    -- 第3场开始前的对白
    eThirdAfter = 6,     -- 第3场结束后的对白
}

-- 锻造:
-- 显示Layer的标记枚举
EquipPageFlag = {
    eComposePage = 1,    -- 合成     (default)
    eEnhancePage = 2,    -- 强化
    eExtraPage   = 3,    -- 进阶
    eGodWeaponPage   = 4,    -- 神器
    eGodIndiaPage   = 5,    -- 神纹
}

-- 宝石限定类型
GemLimitType = {
    eBaoJi = 1,  -- 暴击
    eShanBi = 2, -- 闪避
    eGeDang = 3, -- 格挡
    eGongJi = 4, -- 攻击
    eFangYu = 5, -- 防御
    eXueLiang = 6, -- 血量
}

FightResultType = 
{
    eWin = 1,
    eLose = -1,
    eDraw = 0, 
}

--玩家昵称最大字符数
PlayerNameMaxNum = 6