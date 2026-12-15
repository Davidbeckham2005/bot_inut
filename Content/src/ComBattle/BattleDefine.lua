--[[
    文件名：BattleDefine
	描述：战斗场景的通用定义
	创建人：luoyibo
	创建时间：2015.04.24
-- ]]

--[[
    游戏术语定义：
        战斗(battle):一个完整的功能流程(从进入战斗界面到退出战斗界面)称为一场战斗。
        关卡(stage):一场战斗由一个或多个关卡组成。每个关卡拥有独立的NPC和独立的战斗逻辑
        回合(round):敌我双方所有人物出手一次，称为一个回合
        步骤(step):单一的一个人物出手一次，称为一个步骤
        动作(action):一个动作是普攻和技攻中的一种
        普攻(attack):每个人物包含一个普攻动作
        技攻(skill):每个人物包含一个技攻动作

    设计思路：
        1、战斗模块的载体是个layer,即BattleLayer界面。BattleEntry是战斗的入口，也是对外
        的唯一入口。它可以通过参数控制layer的显示方式、传入参数等。

        2、BattleLoadingLayer是战斗的加载界面。根据最新的设计思路（2015.08.17），战斗模块
        只在第一次进入战斗时才加载数据。加载的数据包括通用的骨骼动画资源（如人物怒气效果，加血效果
        等）、当前战斗的人物资源。这些数据加载进内存后，数据的配置部分（数据分配置和图像）会常驻内
        存，为下一次进战斗提速。

        3、在战斗开始后，内存中只有BattleData维持有战斗数据。若其他界面需要数据，都要从BattleData
        中获取。BattleDefine中存储一些战斗中需要的一些常量和函数，在整个游戏生命周期内都存在。
        BattleData中的game、battle、stage都有自己独有的声明周期，在添加新参数时需要注意。

        4、BattleProcess控制游戏的主要逻辑循环。
        |------------>init()
        |               |
        |               |
        |           beforeBattle
        |               |
        |               |
        |   |------>onCoreLoop()<---------onSkillInput()
        |   |           |
        |   |           |
        |   |       onDealAction()
        |   |       |           |
        |   |       |           |
        |   |     attack       skill
        |   |       |           |
        |   |       -------------
        |   |           |
        |   |           |
        |   --------onStepOver()<----------onSkipBattle()
        |               |
        |               |
        ------------onFinishBattle()
                        |
                    callback

        5、战斗的核心逻辑与显示逻辑的数据交换通过BattleData完成。核心逻辑在CSCommon中，只负责
        数据计算。由BattleData中的coreXXXX()函数完成数据的转换。其中，核心逻辑运行于子线程。子线程
        上也是执行lua计算，执行文件为TreadCalc.lua。通过BattleData:coreInitThread同步回主线程。
        这样做的目的是，减少逻辑计算对游戏流畅度的影响。

        6、BattleGuider是剧情的显示逻辑。战斗剧情分为完全手动模式和半自动模式。完全手动模式指战斗
        剧情全部由策划配置，其运行逻辑也全部在BattleGuider中。半自动模式指剧情比较简单，只占用战斗
        的开始阶段和结束阶段，其他部分交由逻辑计算。这部分大多是现在BattleProcess中。
                    initValue()
                        |
                        |
                    process()
                        |
                        |
                |-->onLoop()
                |       |
                |       |
                |     deal()----->normalBattle---
                |       |                       |
                |       |                       |
                ----stepOver()<-----------------|
                        |
                        |
                    finish()

        7、BattleMap、BattleUI、BattleStateAction、BattleFigureBar都是作为独立部分，嵌入主体
        逻辑中。
]]

bd = {}
------------------------------------------
--战斗用适配模式
bd.AutoScaleX = Adapter.AutoScaleX
bd.AutoScaleY = Adapter.AutoScaleY
bd.MinScale = Adapter.MinScale
bd.AutoPos = Adapter.AutoPos
bd.MinPos = Adapter.MinPos
bd.width = display.width
bd.height = display.height
bd.cx = display.cx
bd.cy = display.cy

-- bd.AutoScaleX = 1
-- bd.AutoScaleY = 1
-- bd.MinScale = 1
-- bd.AutoPos = cc.p
-- bd.MinPos = cc.p
-- bd.width = 640
-- bd.height = 1136
-- bd.cx = bd.width/2
-- bd.cy = bd.height/2
------------------------------------------
--最大战斗回合数
bd.BattleRoundMax = 30

--宠物对应的站位，不会在界面显示。
--只是为了方便资源索引
bd.BattleTeamPet = 16
bd.BattleEnemyPet = 17

-- 场景层次排序
bd.BattleLayerZorder = {
    eFarGround = 1,         --远景
    eBackGround = 2,        --背景
    eForeGround = 3,        --近景 (đặt dưới lớp tướng để tướng luôn ở trên cùng lớp ảnh)
    eMaskLayer  = 4,
    eNodeParent = 8,        --人物统一父节点
    eGuiderChat = 9,        --引导对话框
    eUI         = 10,        --UI
    eSkillMask  = 20,       --技能展示界面
    eLoading    = 100,      --加载界面
}

bd.PlantLayerZorder = {
    eHeroNode   = 1 ,       --人物层次
    eBarNode    = 100,      --进度条层
    eNameNode   = 101,
    eFollowNode = 102,      --跟随节点
    eChatNode   = 103,      --两个特殊的对话模式
    eBossUINode = 104,      --bossUI血条
}

bd.FollowNodeZorder = {
    eState      = 1,        --状态文字
    eHurtLabel  = 2,        --伤害文字
    eChat       = 3,        --人物对话
}

--胜利条件
bd.BattleChallengeType = {
    eType0 = 0,     --无
    eType1 = 1,     --敌方全灭
    eType2 = 4,     --x回合内获胜
    eType3 = 2,     --我方总生命高于x%
    eType4 = 3,     --我方存活不少于x人
}

-- 人物站位定义
bd.AdapterVec3D = function(x , y , z)
    return cc.vec3(bd.AutoScaleX * x, bd.AutoScaleY * y, bd.MinScale *z)
end

bd.BattlePos = {
    [1] = bd.AdapterVec3D(442, 360, -50),
    [2] = bd.AdapterVec3D(400, 267, -20),
    [3] = bd.AdapterVec3D(355, 167, 0),

    [4] = bd.AdapterVec3D(296, 360, -50),
    [5] = bd.AdapterVec3D(232, 267, -20),
    [6] = bd.AdapterVec3D(173, 167, 0),

    [7] = bd.AdapterVec3D(715, 360, -50),
    [8] = bd.AdapterVec3D(746, 267, -20),
    [9] = bd.AdapterVec3D(779, 167, 0),

    [10] = bd.AdapterVec3D(872, 360, -50),
    [11] = bd.AdapterVec3D(913, 267, -20),
    [12] = bd.AdapterVec3D(961, 167, 0),

    [13] = bd.AdapterVec3D(578, 360, -50),
    [14] = bd.AdapterVec3D(573, 267, -20),
    [15] = bd.AdapterVec3D(567, 167, 0),

    [16] = bd.AdapterVec3D(232, 267, -20),
    [17] = bd.AdapterVec3D(913, 267, -20),
}



    -- self.config.BattlePosition = {          --战斗位置
    --     --  3 x 2
    --     [1] = Adapter.AutoPos(442, 360),
    --     [2] = Adapter.AutoPos(400, 267),
    --     [3] = Adapter.AutoPos(355, 167),
    --     [4] = Adapter.AutoPos(296, 360),
    --     [5] = Adapter.AutoPos(232, 267),
    --     [6] = Adapter.AutoPos(173, 167),

    --     [7] = Adapter.AutoPos(715, 360),
    --     [8] = Adapter.AutoPos(746, 267),
    --     [9] = Adapter.AutoPos(779, 167),
    --     [10] = Adapter.AutoPos(872, 360),
    --     [11] = Adapter.AutoPos(913, 267),
    --     [12] = Adapter.AutoPos(961, 167),
    -- }





-- 入场方式
bd.EntryType = {
    eJumpLeft = 1,      --左边跳入
    eJumpRight = 2,     --右边跳入
    eJumpTop = 3,       --上面跳入
    eJumpBottom = 4,    --下面跳入
    eFlash = 5,         -- 闪现
    eJumpForward = 6,   -- 模拟步行入场
    eJumpLocal = 7,     -- 原地跳动
    eBoss = 8,          --万妖之王入场
}

-- 人物朝向定义
bd.BattlePosDefaultSkew = {
    [1] =  true,
    [2] =  true,
    [3] =  true,

    [4] =  true,
    [5] =  true,
    [6] =  true,

    [7] =  true,
    [8] =  true,
    [9] =  true,

    [10] = true,
    [11] = true,
    [12] = true,

    [13] = true,
    [14] = true,
    [15] = true,
}

-- 是否使用多线程计算
bd.ThreadCalc = true

-- 原始播放速度
bd.BattleSpeedOriginal = 1
bd.BattleSpeedTuoguan = 2

-- 原始人物缩放比例
bd.BattleFigureScale = 0.36

-- 人物站位定义类型
bd.StandType = {
    eTeammate   = 1,       --队友
    eEnemy      = 2,       --敌人
}

-- 伤害方式
bd.BattleEffectType = {
    eNormal = 4 ,       --普攻
    eBaoJi = 2,         --暴击
    eGeDang = 3,        --格挡
    eShanBi = 1,        --闪避
    eHealth = 5,        --治疗
    eBaoHealth = 6,     --暴击治疗
}

-- 通过位置id获取坐标
bd.getBattlePos = function(idx)
    return clone(bd.BattlePos[idx] or bd.BattlePos[14])
end

-- 人物状态
bd.BattleHeroState = {
    eNormal = 1,        --正常状态
    eSkill  = 2,        --正在攻击状态
    eDead   = 3,        --死亡状态
}

--------------------------------------------------------------
--判断是否是打击点，如果是则返回伤害比例
--[[
    params:
        value   传入spine配置的打击点（如"daji0.5"）
    return:
        1.如果不是打击点则返回false
        2.如果是打击点则返回伤害比例
]]
bd.checkActionType_daji = function(value)
    local tmp = string.sub(value,1,4)
    if tmp == "daji" then
        tmp = string.sub(value,5,string.len(value))
        if tmp ~= "" then
            return tonumber(tmp)
        else
            return 1
        end
    end
    return false
end

--判断是否是否是多段攻击，返回当前攻击次数
--[[
    params:
        value   传入spine配置的打击点（如"attack1"）
    return:
        1.如果不是打击点则返回false
        2.如果是打击点则返回次数
]]
bd.checkActionType_attack = function(value)
    local tmp = string.sub(value , 1 , 6)
    if tmp == "attack" then
        tmp = string.sub(value, 7 , string.len(value))
        if tmp ~= "" then
            return tonumber(tmp)
        else
            return false
        end
    end
    return false
end

-- 选择攻击目标相关函数
--是否是第一行
local function isFirstCol(id)
    local t1 = {1,4,7,10}
    for i , v in pairs(t1) do
        if v == id then
            return true
        end
    end
    return false
end

--是否是第二行
local function isSecondCol(id)
    local t1 = {2,5,8,11}
    for i , v in pairs(t1) do
        if v == id then
            return true
        end
    end
    return false
end

--是否是第三行
local function isThirdCol(id)
    local t1 = {3,6,9,12}
    for i , v in pairs(t1) do
        if v == id then
            return true
        end
    end
    return false
end

--是否是第一排
local function isFirstRow(id)
    local t1 = {1,2,3,7,8,9}
    for i , v in pairs(t1) do
        if v == id then
            return true
        end
    end
    return false
end

--是否是第二排
local function isSecondRow(id)
    local t2 = {4,5,6,10,11,12}
    for i , v in pairs(t2) do
        if v == id then
            return true
        end
    end
    return false
end

-- 获取对应第一排的位置
local function getFirstRowPos(pos)
    -- local t1 = {1,2,3,7,8,9}
    -- local t2 = {4,5,6,10,11,12}
    if isSecondRow(pos) then
        -- 转成第一排
        pos = pos - 3
    end

    return pos
end

-- 获取对应第二排的位置
local function getSecondRowPos(pos)
    -- local t1 = {1,2,3,7,8,9}
    -- local t2 = {4,5,6,10,11,12}
    if isFirstRow(pos) then
        -- 转成第二排
        pos = pos + 3
    end

    return pos
end

-- 根据攻击者的位置，调整受伤害的顺序
local function reorderByAttacker(atkPos, targetTable)
    -- 查找离攻击站位最近的受击者
    local distance = 10000
    local nearIdx = targetTable[1]

    for k, idx in pairs(targetTable) do
        local tmp = cc.pGetDistance(BattleData:getPosition(idx), atkPos)
        if tmp < distance then
            nearIdx = idx
            distance = tmp
        end
    end

    if isFirstCol(nearIdx) then
        targetTable[1], targetTable[3] = targetTable[3], targetTable[1]
    elseif isSecondCol(nearIdx) then
        targetTable[1], targetTable[2] = targetTable[2], targetTable[1]
    -- elseif isThirdCol(atkPos) then
    end
end


-- 获取横排中间位置
local function getRowPosition(targetPos)
    local col1, col2, col3

    -- 判断是第一排还是第二排
    if isFirstRow(targetPos) then
        if targetPos > 6 then
            col1, col2, col3 = 7, 8, 9
        else
            col1, col2, col3 = 1, 2, 3
        end
    else
        if targetPos > 6 then
            col1, col2, col3 = 10, 11, 12
        else
            col1, col2, col3 = 4, 5, 6
        end
    end

    return col1, col2, col3
end


--横排信息
--[[return target1 , target2 , target3表示横排第X位上的对应的人物位置id
        为空表示该位置上没有人。
    pos表示动画显示位置，为横排中心
    col1, col2, col3 表示横排第X位上的对应的人物位置id，不管有没有人
--]]
bd.rowPosition = function(to)
    local target1 , target2 , target3 = nil , nil , nil
    local col1, col2, col3 = nil, nil, nil

    for i , v in pairs(to) do
        if isFirstCol(v.toPos) then
            target1 = v.toPos
        elseif isSecondCol(v.toPos) then
            target2 = v.toPos
        elseif isThirdCol(v.toPos) then
            target3 = v.toPos
        end
    end

    -- 判断是第一排还是第二排
    local target = target1 or target2 or target3

    col1, col2, col3 = getRowPosition(target)

    return target1, target2, target3, col1, col2, col3
end


local function getColPosition(targetPos)
    local row1, row2 = nil, nil

    if isFirstRow(targetPos) then
        row1 = targetPos
        row2 = getSecondRowPos(row1)
    else
        row2 = targetPos
        row1 = getFirstRowPos(row2)
    end

    return row1, row2
end


--行信息
--[[return target1 , target2表示行第X位上的对应的人物位置id
        为空表示该位置上没有人。
    pos表示动画显示位置，为行第一位
    row1, row2 表示横排的位置，不管该位置上有没有人。
--]]
bd.colPosition = function(to)
    local function isItemInTable(item, table)
        for k, v in pairs(table) do
            if v.toPos == item then
                return item
            end
        end

        return nil
    end

    local row1, row2 = getColPosition(to[1].toPos)
    local target1, target2 = isItemInTable(row1, to), isItemInTable(row2, to)

    return target1, target2, row1, row2
end


-- 生成随机偏移位置
--[[
    num, 需要生成随机偏移位置的个数

]]
bd.genRandomDiffPos = function(num, maxOffset)
    maxOffset = maxOffset or 80

    local posArray = {}

    for i=1, num do
        local x = math.random(-1, 1) * maxOffset
        local y = math.random(-1, 1) * maxOffset

        table.insert(posArray, cc.p(x, y))
    end

    return posArray
end

-- 获取全体攻击位置
bd.getAllAttackPos = function(fromPos)
    local posList = {}
    if fromPos > 6 then
        posList = {1, 2, 3, 4, 5, 6}
    else
        posList = {7, 8, 9, 10, 11, 12}
    end

    local delayList = {1, 0, 1, 2, 1, 2}

    local t = {}
    for i, v in pairs(posList) do
        local tmppos = clone(bd.BattlePos[v])

        local diffPos
        diffPos = bd.genRandomDiffPos(1, 30)

        for k, p in pairs(diffPos) do
            if v >=4 and v <= 9 then
                p.y = -math.abs(p.y)
            end

            local posx = tmppos.x + p.x * bd.MinScale
            local posy = tmppos.y + p.y * bd.MinScale

            table.insert(t, {pos = cc.vec3(posx, posy, tmppos.z), target = v, delay = delayList[i]})
        end
    end

    return t
end

-- 通过技能id获得技能实现文件名
bd.getSkillConfigFileName = function(skillId)
    if type(skillId) == "table" then
        skillId = skillId[1]
    end

    -- 如果是编辑器模式下
    if global_curent_hero_config and global_curent_hero_config.heroID then
        local theroid = global_curent_hero_config.heroID

        local heroData = FashionModel.items[theroid] or HeroModel.items[theroid] or DemonFashionModel.items[theroid]

        local ret = ""
        if heroData.NAID == skillId then
            ret = global_curent_hero_config.pugongCode or "attack_empty"
        else
            ret = global_curent_hero_config.nujiCode or "attack_empty"
        end

        if ret == "" then
            ret = "attack_empty"
        end

        return ret
    end

    -- require("ComBattle.BattleVerify")
    -- if Test_SkillRelation[skillId] and Test_SkillRelation[skillId] ~= "" then
    --     return Test_SkillRelation[skillId]
    -- else
    --     return "attack_empty"
    -- end

    local skillConfigName
    if AttackModel.items[skillId] then
        skillConfigName = AttackModel.items[skillId].effectCode
    end

    if skillConfigName and skillConfigName ~= "" and skillConfigName ~= "0" then
        return skillConfigName
    end

    return "attack_empty"
end

-- 通过技能id获得英雄是否为移动攻击
bd.getSkillMoveType = function(skillId)
    if global_curent_hero_config and global_curent_hero_config.heroID then
        local theroid = global_curent_hero_config.heroID

        local heroData = FashionModel.items[theroid] or HeroModel.items[theroid] or DemonFashionModel.items[theroid]

        if heroData.NAID == skillId then
            return global_curent_hero_config.pugongMoveType ~= 0
        else
            return global_curent_hero_config.nujiMoveType ~= 0
        end
    end


    local skillData = AttackModel.items[skillId]
    if skillData and skillData.moveType then
        return skillData.moveType ~= 0
    end

    return true
end

-- 通过技能id获得英雄是否为移动到中场
bd.getSkillMoveToCenter = function(skillId)
    if global_curent_hero_config and global_curent_hero_config.heroID then
        local theroid = global_curent_hero_config.heroID

        local heroData = FashionModel.items[theroid] or HeroModel.items[theroid] or DemonFashionModel.items[theroid]

        if heroData.NAID == skillId then
            return global_curent_hero_config.pugongMoveType == 2
        else
            return global_curent_hero_config.nujiMoveType == 2
        end
    end


    local skillData = AttackModel.items[skillId]
    if skillData and skillData.moveType then
        return skillData.moveType == 2
    end

    return false
end


-- 获取目标角色阵营
bd.getHeroRace = function(heroId)
    if HeroModel.items[heroId] then
        local tmp = HeroModel.items[heroId].raceID
        return tmp
    end
    return 1
    -- return Enums.HeroRace.eZhuzai
end

bd.getMoveOffset = function(skillId)
    if global_curent_hero_config and global_curent_hero_config.heroID then
        local theroid = global_curent_hero_config.heroID
        local heroData = FashionModel.items[theroid] or HeroModel.items[theroid] or DemonFashionModel.items[theroid]

        if heroData.NAID == skillId then
            return global_curent_hero_config.pugongMoveOffset
        else
            return global_curent_hero_config.nujiMoveOffset
        end
    end

    if AttackModel.items[skillId] and AttackModel.items[skillId].moveOffset then
        return AttackModel.items[skillId].moveOffset
    end

    return 0
end


--目标模式类型定义
require("CSCommon.FightEnum")

-- targetEnum 目标枚举类型
-- fromPos 攻击者id
-- toPos 目标位置id
-- 返回为nil, 表示不移动
-- isNormal 是否是普通攻击
bd.getAttackMovePos = function(skillId , fromPos, affect, isNormal)
    local atkItem = AttackModel and AttackModel.items and AttackModel.items[skillId]
    local targetEnum = atkItem and atkItem.targetEnum or FightEnum_Target.eOne
    local targetNum = atkItem and atkItem.targetNum or 1
    local toPos = (affect and affect[1] and affect[1].toPos) or ((fromPos and fromPos > 6) and 2 or 8)
    local movePos = clone(bd.BattlePos[toPos] or bd.BattlePos[14])
    local effectPos = clone(bd.BattlePos[toPos] or bd.BattlePos[14])
    local node = BattleData:findNodeByPos(fromPos)
    local moveCenter = bd.getSkillMoveToCenter(skillId)


    local offsetFix = bd.getMoveOffset(skillId)

    -- 判断偏移位置
    local diffPos = (toPos > 6) and bd.MinPos(-120 - offsetFix, -1) or bd.MinPos(120 + offsetFix, -1)

    -- 原地
    if targetEnum == FightEnum_Target.eNone then
        -- 这种情况不应该出现
        movePos = cc.vec3(0, 0, 0)
    -- 横排
    elseif targetEnum == FightEnum_Target.eRowFront or targetEnum == FightEnum_Target.eRowBack then
        local col1, col2, col3 = getRowPosition(toPos)

        effectPos = clone(bd.BattlePos[col2])
        movePos = clone(bd.BattlePos[14])

        if node and node.config and node.config.figure == "hero_gangya" then
            movePos = {x = movePos.x + diffPos.x, y = movePos.y + diffPos.y, z = movePos.z}
        end
    -- 竖排
    elseif targetEnum == FightEnum_Target.eOneColumn then
        local row1, row2 = getColPosition(toPos)

        effectPos = clone(bd.BattlePos[row1])
        movePos = clone(bd.BattlePos[row1])

        movePos = {x = movePos.x + diffPos.x, y = movePos.y + diffPos.y, z = movePos.z}
    -- 随机
    elseif targetEnum == FightEnum_Target.eRandom and targetNum > 1 then
        movePos = clone(bd.BattlePos[14])

        if fromPos > 6 then
            effectPos = cc.pMidpoint(clone(bd.BattlePos[2]), clone(bd.BattlePos[5]))
        else
            effectPos = cc.pMidpoint(clone(bd.BattlePos[8]), clone(bd.BattlePos[11]))
        end
    -- 全体
    elseif targetEnum == FightEnum_Target.eAll then
        movePos = clone(bd.BattlePos[14])

        if fromPos > 6 then
            effectPos = cc.pMidpoint(clone(bd.BattlePos[2]), clone(bd.BattlePos[5]))
        else
            effectPos = cc.pMidpoint(clone(bd.BattlePos[8]), clone(bd.BattlePos[11]))
        end
    -- 多个伤害
    elseif table.getn(affect) > 1 then
        movePos = clone(bd.BattlePos[14])
    -- 其他所有视为单体
    else
        movePos = {x = movePos.x + diffPos.x, y = movePos.y + diffPos.y, z = movePos.z}

    end

    if moveCenter == true then
        movePos = clone(bd.BattlePos[14])
    end

    return movePos, effectPos
end


--分割字符串
local function lua_string_split(str, split_char)
    local sub_str_tab = {};
    while (true) do
        local pos = string.find(str, split_char);
        if (not pos) then
            sub_str_tab[#sub_str_tab + 1] = str;
            break;
        end
        local sub_str = string.sub(str, 1, pos - 1);
        sub_str_tab[#sub_str_tab + 1] = sub_str;
        str = string.sub(str, pos + 1, #str);
    end

    return sub_str_tab;
end

--限次抖动
--params.node      节点
--params.direction 方向(point)
--params.time      抖动次数
--params.duration  抖动间隔
bd.shakeTimes = function (params)
    if not params or not params.node or (tolua and tolua.isnull and tolua.isnull(params.node)) then
        return
    end
    if (params.node.shakeNodePos) then
        if params.node.ptr_action then
            params.node:stopAction(params.node.ptr_action)
            params.node.ptr_action = nil
        end
        params.node:setPosition(params.node.shakeNodePos)
    else
        params.node.shakeNodePos = params.node:getPosition3D()
    end

    local array = {}
    local weekFactor = 1 / (params.time + 2)

    for i = 0 , params.time do
        local toPos = cc.vec3(  ( params.node.shakeNodePos.x + 0.5 * params.direction.x * (1 - weekFactor * i) ) ,
                                ( params.node.shakeNodePos.y + 0.5 * params.direction.y * (1 - weekFactor * i) ) ,
                                ( params.node.shakeNodePos.z + 0.5 * params.direction.z * (1 - weekFactor * i) ) )
        table.insert(array , cc.MoveTo:create(params.duration, toPos))
        table.insert(array , cc.CallFunc:create(function()
            params.node:setPosition(params.node.shakeNodePos)
        end))
    end
    table.insert(array , cc.CallFunc:create(function()
        params.node:setPosition3D(params.node.shakeNodePos)
        params.node.shakeNodePos = nil
    end))
    local action = cc.Sequence:create(array)
    params.node.ptr_action = action
    params.node:runAction(action)
end


-- 全屏特效
bd.screenEffect = function(aniName)
    local flashEffect = bd.addEffect({
        effectName = aniName,
        position = cc.p(bd.cx, bd.cy) ,
        parent = BattleData.battle.layer,
        endRelease = true,
        displayOnScene = false,
        scale = Adapter.WidthScale,
    })
    flashEffect:setLocalZOrder(bd.BattleLayerZorder.eLoading)
end


-- 闪屏效果
bd.flashScreen = function(aniName)
    local flashEffect = bd.addEffect({
        effectName = "effect_shanping",
        animation = aniName,
        position = cc.p(bd.cx, bd.cy) ,
        parent = BattleData.battle.layer,
        endRelease = true,
        displayOnScene = false,
        scale = Adapter.WidthScale,
    })
    flashEffect:setLocalZOrder(bd.BattleLayerZorder.eLoading)
end


-- 处理抖动效果
-- p spine事件回调参数
bd.handleShakeEvent = function(p)
    if (p.event.name == "shake") then
        local layer = BattleData.battle.layer

        if (p.event.stringValue == "flash") then
            local aniIndex = p.event.intValue
            local aniTable = {
                [0] = "hei_bai",
                [1] = "bai_kong",
                [2] = "baiping",
                [3] = "zi_kong",
                [4] = "hei_kong",
                [5] = "heiping",
                [6] = "hong_kong",
                [7] = "hongping",
                [8] = "cheng_kong",
                [9] = "danlan_kong",
                [10] = "danlv_kong",
                [11] = "huang_kong",
                [12] = "juhong_kong",
                [13] = "lan_kong",
                [14] = "lv_kong",
                [15] = "meihong_kong",
            }

            local flashEffect = bd.addEffect({
                effectName = "effect_shanping",
                animation = aniTable[aniIndex],
                position = cc.p(bd.cx, bd.cy) ,
                parent = layer,
                endRelease = true,
                scale = bd.AutoScaleX,
            })
            flashEffect:setLocalZOrder(100)
        else
            local tmp = lua_string_split(p.event.stringValue , ",")
            local tmp = lua_string_split(p.event.stringValue , ",")
            if #(tmp) == 4 then
                --方向抖动
                local rotationY = (p.self:getRotationSkewX() == 180) and true or false
                local rotationX = (p.self:getRotationSkewY() == 180) and true or false

                bd.shakeTimes({node = cc.Camera:getDefaultCamera(),
                    time = tmp[4],
                    direction = cc.vec3(rotationY and -tonumber(tmp[1]) or tonumber(tmp[1]), rotationX and -tonumber(tmp[2]) or tonumber(tmp[2]), tonumber(tmp[3])),
                    duration = 0.1
                })
            end
        end
    end
end


--播放特效
--[[
    params:
        parent         父节点(可选)
        effectName     动画效果
        position       坐标（可选）
        position3D     3d坐标（可选）
        scale          缩放（可选）
        loop           是否循环（可选）
        animation      动作名（可选）
        speed          播放速度（可选）
        skin           皮肤（可选）
        startListener  动作开始回调（可选）
        endListener    动作结束回调（可选）
        completeListener 动作完成回调（可选）
        eventListener  事件回调（可选）
        endRelease     结束时释放（可选,默认为true）
        zorder         排序（可选）
        rotationX      x轴翻转（可选）
        rotationY      y轴翻转（可选）
        rotationZ      z轴翻转（可选）
        singleton       是否是实例（无缓存的）
    return:
        effect         SkeletonAnimation对象
--]]
bd.addEffect = function(params)
    require("ComBattle.SkeletonAnimation")
    if not params.effectName then
        error("------ERROR--------")
        return
    end
    if params.endRelease == nil then
        params.endRelease = true
    end
    --循环
    params.loop = params.loop or false
    --缩放
    params.scale = (params.scale or 1)
    --动作名
    params.animation = params.animation or "animation"

    local effect =  SkeletonAnimation.create({
        file = params.effectName ,
        parent = params.parent ,
        position = params.position ,
        position3D = params.position3D,
        zorder = params.zorder,
        scale = params.scale,
        singleton = params.singleton,
    })

    -- 加载外部事件
    if cc.FileUtils:getInstance():isFileExist(params.effectName .. ".event") and effect:eventLoaded() == false then
        effect:clearEvent()

        local eventPath = cc.FileUtils:getInstance():fullPathForFilename(params.effectName .. ".event")
        effect:loadEvent(eventPath)
    end

    local startListener = nil
    local endListener = nil
    local completeListener = nil
    local eventListener = nil
    if params.startListener then
        startListener = function(p)
            p.self = effect
            params.startListener(p)
        end
    end

    local function deferNativeBattleCb(fn)
        if _G.__INU_NATIVE_CPP__ then
            local sched = cc.Director:getInstance():getScheduler()
            local h = nil
            h = sched:scheduleScriptFunc(function()
                if h then
                    sched:unscheduleScriptEntry(h)
                    h = nil
                end
                fn()
            end, 0, false)
        else
            fn()
        end
    end

    endListener = function(p)
        local evCopy = p
        deferNativeBattleCb(function()
            if params.endListener then
                if type(evCopy) == "table" then evCopy.self = effect end
                params.endListener(evCopy)
            end
            if params.endRelease and effect and not (tolua and tolua.isnull and tolua.isnull(effect)) then
                effect:removeFromParent()
            end
        end)
    end

    if params.completeListener then
        completeListener = function(p)
            local evCopy = p
            deferNativeBattleCb(function()
                if type(evCopy) == "table" then evCopy.self = effect end
                params.completeListener(evCopy)
            end)
        end
    end
    if params.eventListener then
        eventListener = function(p)
            local evCopy = p
            deferNativeBattleCb(function()
                if type(evCopy) == "table" then evCopy.self = effect end
                bd.handleShakeEvent(evCopy)
                params.eventListener(evCopy)
            end)
        end
    end
    SkeletonAnimation.action({skeleton = effect , action = params.animation , loop = params.loop,
        startListener = startListener,
        endListener = endListener,
        completeListener = completeListener,
        eventListener = eventListener,
    })

    params.speed = params.speed or 1
    SkeletonAnimation.update({skeleton = effect , speed = params.speed * (BattleData.game.speed or 1)})

    if (params.skin) then
        SkeletonAnimation.update({skeleton = effect , skin = params.skin})
    end

    local rotationX = 0
    if (params.rotationX) then
        rotationX = params.rotationX
    end

    local rotationY = 0
    if (params.rotationY) then
        rotationY = 180
    end

    local rotationZ = 0
    if (params.rotationZ) then
        rotationZ = params.rotationZ
    end

    effect:setRotation3D({x = rotationX, y = rotationY ,z = rotationZ})

    return effect
end


-- 调整飞行子弹的选择角度
bd.ajustTileRotation = function(fromBattleIdx, fromPos, toPos, atkEffect)
    -- 查找magic_weapon节点
    local node = BattleData:findNodeByPos(fromBattleIdx)

    atkEffect:setVisible(false)
    performWithDelay(BattleData.battle.layer, function ( ... )
        if atkEffect and not tolua.isnull(atkEffect) then
            atkEffect:setVisible(true)
        end
    end, 0)

    if node ~= nil and node.figure ~= nil then
        local weaponNode = node.figure:getBindingNode("root_weapon" , 0)

        if weaponNode ~= nil then
            local worldPos = weaponNode:convertToWorldSpace(cc.p(0, 0))
            local tileFromPos = cc.vec3(worldPos.x, worldPos.y, fromPos.z)
            atkEffect:setPosition3D(tileFromPos)

            -- 设置初始旋转角度
            local camera = cc.Camera:getDefaultCamera()
            local pointA = camera:project(tileFromPos)
            local pointB = camera:project(toPos)

            local diffX = (pointA.x or 0) - (pointB.x or 0)
            local diffY = (pointA.y or 0) - (pointB.y or 0)
            local dist = math.sqrt(diffY * diffY + diffX * diffX)
            local nRot = (dist > 1e-6) and (math.acos(math.max(-1, math.min(1, diffX / dist))) * 180 / 3.1415926 - 90) or 0

            if fromBattleIdx > 6 then
                nRot = -nRot
                nRot = nRot + 180
            end

            atkEffect:setRotation(nRot)


            local followAction = mq.TrackAction2:create(3, weaponNode)
            atkEffect:runAction(followAction)
        end
    end

end



-- 子弹飞行
--[[
    params:
        tileObj     子弹节点
        to          目标位置
        time        时间
        acce        加速度
        zorder      攻击目标的zorder
        callback    回调
    return:
        NULL
]]
bd.projectTileAtk = function(params)
    local fromPos = params.tileObj:getPosition3D()

    params.time = params.time or 0.2 / bd.BattleSpeedOriginal
    params.acce = params.acce or true

    if params.tileObj then
        params.tileObj:stopAllActions()
    end

    local controlPt1 = {x = fromPos.x, y = fromPos.y, z = fromPos.z}
    local controlPt2 = {x = params.to.x, y = params.to.y, z = params.to.z}


    local bezier = {
        controlPt1,
        controlPt2,
        params.to,
    }


    local bezierMove
    bezierMove = mq.BezierAction:create(params.time, bezier)

    if params.acce then
        bezierMove = cc.EaseIn:create(bezierMove, 1.8)
    end

    local action = {
        bezierMove,
        cc.CallFunc:create(function()
            if params.callback then
                params.callback()
            end

            if params.zorder then
                params.tileObj:setLocalZOrder(params.zorder)
            end
        end)
    }

    params.tileObj:runAction( cc.Sequence:create(action) )
end



-- 子弹飞行
--[[
    params:
        tileObj     子弹节点
        to          目标位置
        time        时间
        acce        加速度
        zorder      攻击目标的zorder
        callback    回调
    return:
        NULL
]]
bd.projectTileAtk2 = function(params)
    local fromPos = params.tileObj:getPosition3D()

    params.time = params.time or 0.2 / bd.BattleSpeedOriginal
    params.acce = params.acce or true

    if params.tileObj then
        params.tileObj:stopAllActions()
    end

    local bezierMove = cc.MoveTo:create(params.time, params.to)

    if params.acce then
        bezierMove = cc.EaseIn:create(bezierMove, 1.8)
    end

    local action = {
        bezierMove,
        cc.CallFunc:create(function()
            if params.callback then
                params.callback()
            end

            if params.zorder then
                params.tileObj:setLocalZOrder(params.zorder)
            end
        end)
    }

    params.tileObj:runAction( cc.Sequence:create(action) )
end


-- 子弹飞行
--[[
    params:
        tileObj     子弹节点
        to          目标位置
        time        时间
        acce        加速度
        zorder      攻击目标的zorder
        callback    回调
    return:
        NULL
]]
bd.projectTileAtk3 = function(params)
    local fromPos = params.tileObj:getPosition3D()

    params.time = params.time or 0.2 / bd.BattleSpeedOriginal
    params.acce = params.acce or true

    if params.tileObj then
        params.tileObj:stopAllActions()
    end

    local distance = math.abs(fromPos.x - params.to.x)
    local controlPt1 = {x = fromPos.x, y = fromPos.y, z = fromPos.z}
    local controlPt2 = {x = (fromPos.x + params.to.x) / 2, y = params.to.y + distance / 3, z = params.to.z}


    local bezier = {
        controlPt1,
        controlPt2,
        params.to,
    }


    local bezierMove
    bezierMove = mq.BezierAction:create(params.time, bezier)

    if params.acce then
        bezierMove = cc.EaseIn:create(bezierMove, 1.8)
    end

    local action = {
        bezierMove,
        cc.CallFunc:create(function()
            if params.callback then
                params.callback()
            end

            if params.zorder then
                params.tileObj:setLocalZOrder(params.zorder)
            end
        end)
    }

    params.tileObj:runAction( cc.Sequence:create(action) )
end


--加入列表，并去除重复
bd.addListSingle = function(list , value)
    local find = false
    for m , n in pairs(list) do
        if n == value then
            find = true
            break
        end
    end
    if not find then
        table.insert(list , value)
    end
end

--通过形象反查heroid
bd.getHeroIdByFigure = function(figure)
    -- 普通怪
    if "hero_baiyuan" == figure then
        return 12010513
    -- elseif "hero_zhixiang" == figure then
    --     return 12010132
    -- elseif "hero_xuexian" == figure then
    --     return 12010133
    -- elseif "hero_luotian" == figure then
    --     return 12010517    -- 天罗
    end


    for i , v in pairs(FashionModel.items) do
        if v.actionPic == figure then
            return v.ID
        end
    end

    for i , v in pairs(HeroModel.items) do
        if v.largePic == figure then
            return v.ID
        end
    end
    return 0
end

--通过heroId获取图片
bd.getFigureByHeroId = function(heroId)
    if HeroModel.items[heroId] then
        return HeroModel.items[heroId].largePic
    end
    ui.showFlashView({text = TR("获取形象失败！heroId:%d",heroId) , duration = 5})
    return "hero_yaolaoduxian"
end

--通过heroId获取小头像
bd.getSmallByHeroId = function(node)
    local heroId = node.config.heroId
    if tupo and heroId then
        if HeroStepImageRelation.items[heroId] and HeroStepImageRelation.items[heroId].step <= tupo then
            if Utility.isFileExist(HeroStepImageRelation.items[heroId].smallPic..".png") then
                return HeroStepImageRelation.items[heroId].smallPic
            end
        end
    end

    if node.config.DemonFashionId and node.config.DemonFashionId ~= 0 then
        return DemonFashionModel.items[node.config.DemonFashionId].headerPic
    end

    if HeroModel.items[heroId] then
        if HeroModel.items[heroId].specialType == 255 then
            local player = NetworkResData:getPlayerInfo()
            local fashionID = player.FashionModelId or 0

            if fashionID ~= 0 and FashionModel.items[fashionID] then
                if cc.FileUtils:getInstance():isFileExist(FashionModel.items[fashionID].headerPic..".png") then
                    print(FashionModel.items[fashionID].headerPic)
                    return FashionModel.items[fashionID].headerPic
                end
            end
        end


        if cc.FileUtils:getInstance():isFileExist(HeroModel.items[heroId].smallPic..".png") then
            return HeroModel.items[heroId].smallPic
        end
    elseif FashionModel.items[heroId] then
        if cc.FileUtils:getInstance():isFileExist(FashionModel.items[heroId].headerPic..".png") then
            return FashionModel.items[heroId].headerPic
        end
    elseif DemonFashionModel.items[heroId] then
        if cc.FileUtils:getInstance():isFileExist(DemonFashionModel.items[heroId].headerPic..".png") then
            return DemonFashionModel.items[heroId].headerPic
        end
    end

    ui.showFlashView({text = TR("获取头像失败！heroId:%d",heroId) , duration = 5})
    return "xy_s_1043"
end

--通过heroId获取技能音效
bd.getSkillSoundByHeroId = function(heroId)
    if HeroModel.items[heroId] then
        if HeroModel.items[heroId].specialType == 255 then
            local player = NetworkResData:getPlayerInfo()
            local fashionID = player.FashionModelId or 0

            if fashionID ~= 0 and FashionModel.items[fashionID] then
                return FashionModel.items[fashionID].skillSound .. ".mp3"
            end
        end

        return HeroModel.items[heroId].skillSound .. ".mp3"
    end
end

--获取玩家名字
bd.getPlayerName = function( ... )
    if NetworkResData then
        return NetworkResData:getPlayerInfo().PlayerName
    end
    return "testName"
end

--获取对应角色的名字
bd.getHeroNodeName = function(node)
    local name = nil
    local heroModel = HeroModel.items[node.config.heroId]
    if heroModel then
        if Player and heroModel.specialType == Enums.HeroType.eMianHero and node.config.standType == bd.StandType.eTeammate then
            name = bd.getPlayerName()
        else
            name = HeroModel.items[node.config.heroId].name
        end
    end

    if FashionModel.items[node.config.heroId] then
        name = FashionModel.items[node.config.heroId].name
    elseif DemonFashionModel.items[node.config.heroId] then
        name = DemonFashionModel.items[node.config.heroId].name
    end

    if not name then
        ui.showFlashView({text = TR("获取角色名失败！heroId:%d",node.config.heroId) , duration = 5})
        return "notFound"
    end
    return name
end

--获取基础品质
bd.getBaseQuality = function(heroId)
    if HeroModel.items[heroId] then
        return HeroModel.items[heroId].quality
    end
end

--获取普攻id
bd.getNAIDByHeroId = function(heroId)
    if FashionModel.items[heroId] then
        return FashionModel.items[heroId].NAID
    end

    if HeroModel.items[heroId] then
        return HeroModel.items[heroId].NAID
    end

    if DemonFashionModel.items[heroId] then
        return DemonFashionModel.items[heroId].NAID
    end
end

--获取技能id
bd.getRAIDByHeroId = function(heroId)
    if FashionModel.items[heroId] then
        return FashionModel.items[heroId].RAID
    end

    if HeroModel.items[heroId] then
        return HeroModel.items[heroId].RAID
    end

    if DemonFashionModel.items[heroId] then
        return DemonFashionModel.items[heroId].RAID
    end
end

--获取玩家性别(男：true 女：false)
bd.getPlayerSex = function( ... )
    if NetworkResData then
        return NetworkResData:getPlayerInfo().Gender == 0
    end
end

--获取玩家阵容中对应插槽的人物数据
bd.getFormationSlot = function(slotId)
    local formInfo = NetworkResData and NetworkResData:getFormationInfo()
    local slot = formInfo and formInfo.SlotInfos and formInfo.SlotInfos[slotId]
    if slot then
        return {
            HeroModelId = slot.HeroModelId,
            Property = slot.Property,
        }
    end
end

--获取角色对应的死亡动画
bd.getHeroDeadId = function(heroId)
    if HeroModel.items[heroId] then
        return HeroModel.items[heroId].deathEffectID
    end
end

--转换服务器端传回的中文名字
-- Backend always sends plain UTF-8 NpcName (never Base64); running DecryptDataWithBase64
-- on 4/8/12-char ASCII player names like "Penn" corrupts them into invalid UTF-8 bytes
-- and makes the enemy main hero's name vanish above their HP bar in battle.
bd.convertNameFromServer = function(nodeList)
    if type(nodeList) ~= "table" then
        return
    end
    for _, v in pairs(nodeList) do
        if type(v) == "table" and type(v.heros) == "table" then
            for _, q in pairs(v.heros) do
                if type(q) == "table" and type(q.displayName) == "string" then
                    q.displayName = q.displayName
                end
            end
        end
    end
end

bd.getBattleRoundMax = function( ... )
    local fightobjs = BattleData and BattleData.battle and BattleData.battle.params and BattleData.battle.params.data and BattleData.battle.params.data.FightObjs
    if not fightobjs or not next(fightobjs) then
        return bd.BattleRoundMax
    end

    local stageObj = fightobjs[BattleData.battle.stageIdx]
    local r = stageObj and stageObj.CombatRounds
    if (type(r) == "number") and (r == -1 or r > 0) then
        return r
    else
        return bd.BattleRoundMax
    end
end

bd.formatRoundText = function(curRound, maxRound)
    local cur = tonumber(curRound) or 1
    local maxR = tonumber(maxRound) or bd.BattleRoundMax
    if maxR == -1 then
        return string.format("%d/Vô Hạn Hiệp", cur)
    end
    return string.format("%d/%d Hiệp", cur, maxR)
end

bd.audio_playMusic = function( ... )
    return playGameBackgroundMusic(...)
end

bd.audio_playEffect = function( ... )
    return playEffect( ... )
end

bd.audio_stopEffect = function( ... )
    stopEffect(...)
end

--通过托管标志转换状态值
bd.convertTuoguanState = function(state)
    if (state == BattleTuoguanState.eJiasuTuoguan) then
        return true
    end
    return false
end


--换皮肤
bd.changeSkin = function( ... )
    return "skin_01"
    --return nil
end

-- targetEnum 目标枚举类型
bd.getPetEffectPos = function(buffID, affect)
    local buffItem = BuffModel and BuffModel.items and BuffModel.items[tonumber(buffID)]
    local targetEnum = buffItem and buffItem.targetEnum or FightEnum_Target.eOne
    local targetNum = buffItem and buffItem.targetNum or 1

    local toPos = (affect and affect[1] and affect[1].toPos) or 8
    local effectPos = clone(bd.BattlePos[toPos] or bd.BattlePos[14])


    -- 原地
    if targetEnum == FightEnum_Target.eRowFront or targetEnum == FightEnum_Target.eRowBack then
        local col1, col2, col3 = getRowPosition(toPos)

        effectPos = clone(bd.BattlePos[col2])
    -- 竖排
    elseif targetEnum == FightEnum_Target.eOneColumn then
        local row1, row2 = getColPosition(toPos)

        effectPos = clone(bd.BattlePos[row1])
    -- 随机
    elseif targetEnum == FightEnum_Target.eRandom and targetNum > 1 then
        if toPos < 6 then
            effectPos = cc.pMidpoint(clone(bd.BattlePos[2]), clone(bd.BattlePos[5]))
        else
            effectPos = cc.pMidpoint(clone(bd.BattlePos[8]), clone(bd.BattlePos[11]))
        end
    -- 全体
    elseif targetEnum == FightEnum_Target.eAll then
        if toPos < 6 then
            effectPos = cc.pMidpoint(clone(bd.BattlePos[2]), clone(bd.BattlePos[5]))
        else
            effectPos = cc.pMidpoint(clone(bd.BattlePos[8]), clone(bd.BattlePos[11]))
        end
    end

    return effectPos
end

--获取宠物技能对应的技能效果
bd.getPetSkillEffect = function(skillId)
    if PetSkillModel and PetSkillModel.items[skillId] then
        return PetSkillModel.items[skillId].effectPic
    end
    return "common_yuandisuiji_b"
end

-- 闪烁效果
-- params.node
-- params.minOpacity
-- params.maxOpacity
-- params.time1
-- params.time2
bd.blinkEffect = function(params)
    local minOpacity = params.minOpacity or 0
    local maxmaxOpacity = params.maxOpacity or 255
    local time1 = params.time1 or 1.5
    local time2 = params.time2 or 1

    params.node:runAction(cc.RepeatForever:create(
        cc.Sequence:create({
            cc.FadeTo:create(time1, minOpacity),
            cc.FadeTo:create(time2, maxmaxOpacity),
        })
    ))
end

--随机云层移动效果
-- params.parent
--params.spriteList              table, sprite列表
--params.offsetMinY             显示的Y轴范围min, 默认为0
--params.offsetMaxY             显示的Y轴范围max, 默认为display.y
--params.minSpeed               最低移动速度
bd.addRandomCloudEffect = function(params)
    math.randomseed(os.time())

    --
    local clippingNode = cc.ClippingNode:create()
    params.parent:addChild(clippingNode)

    local scentiNode = cc.LayerColor:create(cc.c4b(100, 100, 100, 100))
    scentiNode:setContentSize(cc.rect(0, 0, display.width, display.height))
    clippingNode:addChild(scentiNode)

    clippingNode:setStencil(scentiNode)

    local minOffsetY = params.offsetMinY or 0
    local maxOffsetY = params.offsetMaxY or display.top
    local minSpeed = params.minSpeed or 0
    local direction = 1

    local function randomMove(sprite)
        local fromPosX, destPosX, posY
        local moveSpeed = math.random(5, 20) + minSpeed

        posY = math.random(minOffsetY, maxOffsetY)
        destPosX = (direction == -1) and -200 or display.right + 200

        if sprite.isInit == false then
            fromPosX = (sprite.index / #params.spriteList * display.right) + math.random(1, 100)
            sprite.isInit = true
        else
            fromPosX = (direction == 1) and -200 or display.right + 200
        end

        sprite:setPosition(cc.p(fromPosX, posY))

        local moveTime = math.abs(fromPosX - destPosX) / moveSpeed
        local actionArray = {
            cc.MoveTo:create(moveTime, cc.p(destPosX, posY)),
            cc.CallFunc:create(function()
                randomMove(sprite)
            end)
        }

        local rndRotate = math.random(1, 5)
        sprite:runAction(cc.RepeatForever:create(cc.RotateBy:create(0.1, rndRotate)))
        sprite:runAction(cc.RepeatForever:create(cc.Sequence:create({
            cc.ScaleTo:create(0.51, 1.1),
            cc.ScaleTo:create(0.51, 1),
        })))
        sprite:runAction(cc.Sequence:create(actionArray))
    end

    for k, fileName in pairs(params.spriteList) do
        local tmpSprite = cc.Sprite:create(fileName)
        tmpSprite.isInit = false
        tmpSprite.index = k
        clippingNode:addChild(tmpSprite)

        randomMove(tmpSprite)
    end

    return clippingNode
end

bd.getSkillNamePic = function(skillId)
    if type(skillId) == "table" then
        skillId = skillId[1]
    end
    if AttackModel.items[skillId] then
        return AttackModel.items[skillId].attackPic
    end
end

bd.createLabel = function(params)
    local nLabel = cc.Label:createWithTTF(params.text , params.font or _FONT_PANGWA , params.size or 20)
    if params.x or params.y then
        nLabel:setPosition(params.x or 0 , params.y or 0)
    end

    if params.outlineColor then
        if _G.__INU_NATIVE_CPP__ then
            local oc = params.outlineColor
            local d = math.max(1, math.min(3, tonumber(params.outlineSize) or 2))
            local fontName = params.font or _FONT_PANGWA
            local fontSize = params.size or 20
            local c4 = cc.c4b(oc.r or 0, oc.g or 0, oc.b or 0, oc.a or 255)
            local offsets = { {-d, 0}, {d, 0}, {0, -d}, {0, d} }
            local strokeLabels = {}
            for _, off in ipairs(offsets) do
                local okS, sLbl = pcall(cc.Label.createWithTTF, cc.Label, params.text or "", fontName, fontSize)
                if okS and sLbl then
                    if type(sLbl.setTextColor) == "function" then
                        pcall(sLbl.setTextColor, sLbl, c4)
                    else
                        pcall(sLbl.setColor, sLbl, cc.c3b(oc.r or 0, oc.g or 0, oc.b or 0))
                    end
                    sLbl:setAnchorPoint(cc.p(0, 0))
                    sLbl:setPosition(off[1], off[2])
                    nLabel:addChild(sLbl, -1)
                    strokeLabels[#strokeLabels + 1] = sLbl
                end
            end
            if #strokeLabels > 0 and type(nLabel.setString) == "function" then
                local origSetStr = nLabel.setString
                nLabel.setString = function(self, txt)
                    origSetStr(self, txt)
                    for _, sLbl in ipairs(strokeLabels) do
                        if not tolua.isnull(sLbl) then
                            pcall(sLbl.setString, sLbl, txt)
                        end
                    end
                end
            elseif type(nLabel.enableShadow) == "function" then
                pcall(nLabel.enableShadow, nLabel, c4, cc.size(1.5, -1.5), 0)
            end
        else
            nLabel:enableOutline(params.outlineColor, params.outlineSize or 2)
        end
    end

    if params.color then
        nLabel:setColor(params.color)
    end

    if params.anchorPoint then
        nLabel:setAnchorPoint(params.anchorPoint)
    end

    if params.align then
        nLabel:setAlignment(params.align)
    end

    if params.valign then
        nLabel:setVerticalAlignment(params.valign)
    end

    if params.dimensions then
        nLabel:setDimensions(params.dimensions.width , params.dimensions.height)
    end

    return nLabel
end


--获取战宠模型
bd.getPetModelName = function(petModelId)
    if PetModel and PetModel.items[petModelId] then
        return PetModel.items[petModelId].pic
    end
end

--获取战宠模型
bd.getPetFrontEffect = function(petModelId)
    if PetModel and PetModel.items[petModelId] then
        return PetModel.items[petModelId].frontSkillEffectPic
    end
end

--获取战宠技能对应的技能效果
bd.getPetSkillEffect = function(petModelId)
    if PetModel and PetModel.items[petModelId] then
        return PetModel.items[petModelId].skillEffectPic
    end
    return "common_yuandisuiji_b"
end