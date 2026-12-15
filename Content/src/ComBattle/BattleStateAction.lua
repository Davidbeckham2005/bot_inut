--[[
文件名：BattleStateAction
描述：buff动作的统一入口
创建人：luoyibo
创建时间：2015.05.11
-- ]]

local BattleStateAction = {}


--显示用buff类型
local DisplayBuffType = {
eHP = 1,    --生命(暂无)
eSPD = 2,   --速度(暂无)
eHIT = 3,   --命中
eDOD = 4,   --闪避
eCRI = 5,   --暴击
eTEN = 6,   --韧性
eBLO = 7,   --格挡
eBOG = 8,   --破击
eCRID = 9,  --必杀(暂无)
eTEND = 10,  --守护(暂无)

eDAMADD = 11,--伤害
eDAMCUT = 12,--免伤
eAP = 100,    --攻击
eDEF = 101,   --防御
eRP = 102,    --怒气
eBanAct = 103,--晕眩
eBanRA = 104, --沉默
eBanNA = 105, --麻痹(暂无)
eBanRP = 106, --封怒(暂无)
eBanHP = 107, --封血(暂无)
eShield = 108,--护盾(暂无)
eHPDOT = 109, --中毒
eHPHOT = 110, --持续恢复(暂无)
eCLR = 111,   --清除负面效果
eUDEAD = 112, --受致命伤不死
eDEADHURT = 113,--死亡造成伤害
eDEADHEAL = 114,--死亡加血
eMianYi = 115,--免疫眩晕沉默
}

--沉默
function BattleStateAction:checkSilence(node)
    if node.stateList[DisplayBuffType.eBanRA] then
        return true
    end
    return false
end

--晕眩
function BattleStateAction:checkStun(node)
    if node.stateList[DisplayBuffType.eBanAct] then
        return true
    end
    return false
end

function BattleStateAction:convertToDisplayType(state)
    if (state == Fightattr.eHP) or (state == Fightattr.eHPR) or (state == Fightattr.eHPADD) then
        --生命
        return DisplayBuffType.eHP
    elseif (state == Fightattr.eAP) or (state == Fightattr.eAPR) or (state == Fightattr.eAPADD) then
    --攻击
    return DisplayBuffType.eAP
elseif (state == Fightattr.eDEF) or (state == Fightattr.eDEFR) or (state == Fightattr.eDEFADD) then
--防御
return DisplayBuffType.eDEF
elseif state == Fightattr.eSPD then
--速度
return DisplayBuffType.eSPD
elseif state == Fightattr.eRP then
--怒气
return DisplayBuffType.eRP
elseif state == Fightattr.eHIT then
--命中
return DisplayBuffType.eHIT
elseif state == Fightattr.eDOD then
--闪避
return DisplayBuffType.eDOD
elseif state == Fightattr.eCRI then
--暴击
return DisplayBuffType.eCRI
elseif state == Fightattr.eTEN then
--韧性
return DisplayBuffType.eTEN
elseif state == Fightattr.eBLO then
--格挡
return DisplayBuffType.eBLO
elseif state == Fightattr.eBOG then
--破击
return DisplayBuffType.eBOG
elseif state == Fightattr.eCRID then
--必杀
return DisplayBuffType.eCRID
elseif state == Fightattr.eTEND then
--守护
return DisplayBuffType.eTEND
elseif (state == Fightattr.eDAMADD) or (state == Fightattr.eDAMADDR) then
--伤害
return DisplayBuffType.eDAMADD
elseif (state == Fightattr.eDAMCUT) or (state == Fightattr.eDAMCUTR) then
--免伤
return DisplayBuffType.eDAMCUT
elseif state == Fightattr.eBanAct then
--晕眩
return DisplayBuffType.eBanAct
elseif state == Fightattr.eBanRA then
--沉默
return DisplayBuffType.eBanRA
elseif state == Fightattr.eBanNA then
--麻痹
return DisplayBuffType.eBanNA
elseif state == Fightattr.eBanRP then
--封怒
return DisplayBuffType.eBanRP
elseif state == Fightattr.eBanHP then
--封血
return DisplayBuffType.eBanHP
elseif state == Fightattr.eShield then
--护盾
return DisplayBuffType.eShield
elseif state == Fightattr.eHPDOT then
--中毒
return DisplayBuffType.eHPDOT
elseif state == Fightattr.eHPHOT then
--持续恢复
return DisplayBuffType.eHPHOT
else
return nil
end
end

--执行buff动作
--[[
params:
data        动作数据
callback    动作完成回调
return:
NULL
]]
function BattleStateAction:excute(params)
    -- params.data = {
    --     {
    --         buffState = FightRetData_BuffState.eBuffStateStart,
    --         changeValue = -25,
    --         changeType = 409,
    --         fromPos = 5,
    --         id = 2001044,
    --         posId = 8,
    --         --buffFlag = FightRetData_BuffFlag.eBuffFlagReborn
    --     }
    -- }
    if params.data and #params.data > 0 then
        --dump(params.data)

        local callbackCount = #params.data
        for i , v in pairs(params.data) do
            if (v.posId == bd.BattleTeamPet) or (v.posId == bd.BattleEnemyPet) then
                callbackCount = callbackCount - 1
                if callbackCount == 0 and params.callback then
                    params.callback()
                end
            else
            if v.buffState == FightRetData_BuffState.eBuffStateStart then
                --buff开始
                self:startState({state = v , callback = function( ... )
                self:dealHPRP(v , function( ... )
                callbackCount = callbackCount - 1
                if callbackCount == 0 then
                    params.callback()
                end
            end)
        end})
    elseif v.buffState == FightRetData_BuffState.eBuffStateEnd then
    --buff结束
    self:removeState({state = v , callback = function( ... )
    self:dealHPRP(v , function( ... )
    callbackCount = callbackCount - 1
    if callbackCount == 0 then
        params.callback()
    end
end)
end})
elseif v.buffState == FightRetData_BuffState.eBuffStateChangeAttr then
--显示数值变化
self:valueState({state = v , callback = function( ... )
self:dealHPRP(v , function( ... )
callbackCount = callbackCount - 1
if callbackCount == 0 then
    params.callback()
end
end)
end})
else
self:dealHPRP(v , function( ... )
callbackCount = callbackCount - 1
if callbackCount == 0 then
    params.callback()
end
end)
end
end
end
else
if params.callback then
    params.callback()
end
end
end

--处理生命、怒气引起的进度条变化
function BattleStateAction:dealHPRP(data , callback)
    --改变数值
    if data.changeType and data.changeValue then
        if data.changeType == FightEnum_FightAttr.hp or data.changeType == FightEnum_FightAttr.dam then--生命
            --回血效果
            self:buff_health({posId = data.posId , changeValue = data.changeValue , callback = callback})
            local BattleFigureLabel = require("ComBattle.BattleFigureLabel")
            if type(BattleFigureLabel.recordStandaloneBuffChange) == "function" then
                BattleFigureLabel.recordStandaloneBuffChange(data)
            end
            --进度条变化
            require("ComBattle.BattleFigureNode").changeAction({
            idx = data.posId,
            hp = data.changeValue,
            rp = nil,
            })
            if data.buffFlag == FightRetData_BuffFlag.eBuffFlagOtherCampAddHurt then
                --死亡造成伤害有受击效果
                require("ComBattle.BattleFigureNode").aida({posId = data.posId , callback = function( ... )
                require("ComBattle.BattleFigureNode").daiji({posId = data.posId})
            end})
        end
        return
    elseif data.changeType == FightEnum_FightAttr.rp then--怒气
    --增减怒气
    self:buff_nuqi({posId = data.posId , changeValue = data.changeValue , callback = callback})
    --进度条变化
    require("ComBattle.BattleFigureNode").changeAction({
    idx = data.posId,
    rp = data.changeValue,
    })
    return
end
end

callback()
end

--开始状态
--[[
params:
state       buff数据
callback    完成回调
return:
NULL
]]
function BattleStateAction:startState(params)
    local dType = self:convertToDisplayType(params.state.changeType)
    --将持续buff加入列表
    if dType == DisplayBuffType.eAP
        or dType == DisplayBuffType.eDEF then
        --攻击--防御
        if params.state.changeFlag and params.state.changeFlag > 0 then
            self:addStateList({
            id = params.state.id,
            dType = dType,
            posId = params.state.posId,
            callback = params.callback
            })
            --同时显示文字
            self:buff_label(params.state)
        else
        if params.callback then
            params.callback()
        end
    end
elseif dType == DisplayBuffType.eBanAct
or dType == DisplayBuffType.eBanRA
or dType == DisplayBuffType.eHPDOT
or dType == DisplayBuffType.eBanNA
or dType == DisplayBuffType.eShield then
--晕眩--沉默--中毒--麻痹--护盾
self:addStateList({
id = params.state.id,
dType = dType,
posId = params.state.posId,
callback = params.callback
})
--同时显示文字
self:buff_label(params.state)
elseif dType == DisplayBuffType.eDAMADD then
--伤害加成
self:buff_shanghai({posId = params.state.posId , callback = params.callback})
--同时显示文字
self:buff_label(params.state)
elseif dType == DisplayBuffType.eDAMCUT then
--免伤只显示文字
self:buff_label(params.state)
if params.callback then
    params.callback()
end
else
if params.callback then
    params.callback()
end
end
end

--移除状态
--[[
params:
state       buff数据
callback    完成回调
return:
NULL
]]
function BattleStateAction:removeState(params)
    --释放持续的效果
    self:removeStateList(params.state)

    local dType = self:convertToDisplayType(params.state.changeType)
    if dType == DisplayBuffType.eBanAct then
        --判断是否有晕眩状态
    elseif dType == DisplayBuffType.eBanRA then
    --判断是否有沉默状态
elseif dType == DisplayBuffType.eBanNA then
--麻痹
end

if params.callback then
    params.callback()
end
end

--数值变化
--[[
params:
state       buff数据
callback    完成回调
return:
NULL
]]
function BattleStateAction:valueState(params)
    local node = BattleData:findNodeByPos(params.state.posId)
    local dType = self:convertToDisplayType(params.state.changeType)
    --检查这个buff是否是持续性的
    local findInList = false
    if node.stateList and node.stateList[dType] then
        for i , v in pairs(node.stateList[dType].addList) do
            if v.id == params.state.id then
                findInList = true
                break
            end
        end
        for i , v in pairs(node.stateList[dType].removeList) do
            if v.id == params.state.id then
                findInList = true
                break
            end
        end
    end
    if not findInList then
        if dType == DisplayBuffType.eDAMCUT then
            --免伤
        elseif dType == DisplayBuffType.eDAMADD then
        --伤害加成
    end
    --显示文字
    self:buff_label(params.state)
end

if params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagReborn then
    --重生(受致命伤不死)
    self:buff_busi({posId = params.state.posId , callback = params.callback})
elseif params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagDeBuff then
--清除负面效果
self:buff_allClear({posId = params.state.posId , callback = params.callback})
elseif params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagOtherCampAddHurt then
--死亡造成伤害
self:buff_deadHurt({posId = params.state.posId , callback = params.callback})
elseif params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagSelfCampAddBlood then
--死亡回血
self:buff_deadHealth({posId = params.state.posId , callback = params.callback})
elseif params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagImmuneBanRA or
params.state.buffFlag == FightRetData_BuffFlag.eBuffFlagImmuneBanAct then
--免疫沉默
self:buff_label({Special = DisplayBuffType.eMianYi , posId = params.state.posId})
if params.callback then
    params.callback()
end
else
if params.callback then
    params.callback()
end
end
end


--加入持续状态列表
--[[
params:
dType   技能效果类型
id      技能唯一id
posId   人物节点
callback 完成回调
return:
NULL
]]
function BattleStateAction:addStateList(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end
    if not node.stateList then
        node.stateList = {}
    end
    if node.stateList[params.dType] then
        --已删除的buff(删除比触发先执行)
        local findFlag = false
        for i , v in pairs(node.stateList[params.dType].removeList) do
            if v.id == params.id then
                table.remove(node.stateList[params.dType].removeList , i)
                findFlag = true
                break
            end
        end

        if not findFlag then
            table.insert(node.stateList[params.dType].addList , params)
        end

        --清理效果资源
        self:clearStateDisplay({posId = params.posId , dType = params.dType})

        node:refreshTouchEnable()

        if params.callback then
            params.callback()
        end
    else
    local displayNode = nil
    local oldShader = nil
    if params.dType == DisplayBuffType.eAP then
        --攻击
        displayNode = self:buff_gongji({posId = params.posId})
    elseif params.dType == DisplayBuffType.eDEF then
    --防御
    displayNode = self:buff_fangyu({posId = params.posId})
elseif params.dType == DisplayBuffType.eBanAct then
--晕眩
displayNode = self:buff_yunxuan({posId = params.posId})
elseif params.dType == DisplayBuffType.eBanRA then
--沉默
displayNode = self:buff_chenmo({posId = params.posId})
elseif params.dType == DisplayBuffType.eHPDOT then
--中毒
displayNode = self:buff_zhongdu({posId = params.posId})
elseif params.dType == DisplayBuffType.eBanNA then
--麻痹
oldShader = self:buff_mabi({posId = params.posId})
elseif params.dType == DisplayBuffType.eShield then
--护盾
displayNode = self:buff_wudi({posId = params.posId})
end

node.stateList[params.dType] = {
node = displayNode,
addList = {params},
removeList = {},
oldShader = oldShader,
}
node:refreshTouchEnable()
if params.callback then
    params.callback()
end
end
end

--从列表移除
--[[
params:
type    技能效果类型
id      技能唯一id
posId   人物节点
return:
NULL
]]
function BattleStateAction:removeStateList(params)
    local node = BattleData:findNodeByPos(params.posId)
    local dType = self:convertToDisplayType(params.changeType)
    --有些附加buff 本身没有效果，但是在人死亡时会反馈结束buff。类型为0
    if dType and node then
        if not node.stateList then
            node.stateList = {}
        end
        if node.stateList[dType] then
            local findFlag = false
            for i , v in pairs(node.stateList[dType].addList) do
                if v.id == params.id then
                    table.remove(node.stateList[dType].addList , i)
                    findFlag = true
                end
            end

            if not findFlag then
                table.insert(node.stateList[dType].removeList , params)
            end

            --清理效果资源
            self:clearStateDisplay({posId = params.posId , dType = dType})
        else
        node.stateList[dType] = {
        node = nil,
        addList = {},
        removeList = {params},
        }
    end
end

--刷新技能状态
if node then
    node:refreshTouchEnable()
end
end

--[[
params:
posId
dType
return:
NULL
]]
function BattleStateAction:clearStateDisplay(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node or not node.stateList then return end

    if node.stateList[params.dType] then
        if #node.stateList[params.dType].removeList == 0 and
            #node.stateList[params.dType].addList == 0 then

            local disp = node.stateList[params.dType].node
            if disp and not tolua.isnull(disp) then
                disp:removeFromParent()
            end
        local shader = node.stateList[params.dType].oldShader
        if shader and node.figure and not tolua.isnull(node.figure) then
            -- 这里设置 shader
            node.figure:setGLProgram(shader)
            -- 这里调用了才起效果
            node.figure:getGLProgram()
        end
        node.stateList[params.dType] = nil
    end
end
end

------------------------------------------------------------

function BattleStateAction:buff_label(state)
    local dType = self:convertToDisplayType(state.changeType)
    local labelFile = nil
    if dType == DisplayBuffType.eHIT then
        --命中
        if state.changeFlag then
            if state.changeFlag > 0 then
                labelFile = "zdtxt_4.png"
            elseif state.changeFlag < 0 then
            labelFile = "zdtxt_9.png"
        end
    elseif state.changeValue then
    if state.changeValue > 0 then
        labelFile = "zdtxt_4.png"
    elseif state.changeValue < 0 then
    labelFile = "zdtxt_9.png"
end
end
elseif dType == DisplayBuffType.eDOD then
--闪避
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_5.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_10.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_5.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_10.png"
end
end
elseif dType == DisplayBuffType.eCRI then
--暴击
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_7.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_12.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_7.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_12.png"
end
end
elseif dType == DisplayBuffType.eTEN then
--韧性
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_26.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_27.png"
end
elseif state.changeValue  then
if state.changeValue > 0 then
    labelFile = "zdtxt_26.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_27.png"
end
end
elseif dType == DisplayBuffType.eBLO then
--格挡
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_6.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_11.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_6.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_11.png"
end
end
elseif dType == DisplayBuffType.eBOG then
--破击
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_24.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_25.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_24.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_25.png"
end
end
elseif dType == DisplayBuffType.eDAMADD then
--伤害
if state.changeFlag and state.changeFlag > 0 then
    labelFile = "zdtxt_28.png"
elseif state.changeValue and state.changeValue > 0 then
labelFile = "zdtxt_28.png"
end
elseif dType == DisplayBuffType.eDAMCUT then
--免伤
if state.changeFlag and state.changeFlag > 0 then
    labelFile = "zdtxt_22.png"
elseif state.changeValue and state.changeValue > 0 then
labelFile = "zdtxt_22.png"
end
elseif dType == DisplayBuffType.eAP then
--攻击
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_3.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_8.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_3.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_8.png"
end
end
elseif dType == DisplayBuffType.eDEF then
--防御
if state.changeFlag then
    if state.changeFlag > 0 then
        labelFile = "zdtxt_20.png"
    elseif state.changeFlag < 0 then
    labelFile = "zdtxt_21.png"
end
elseif state.changeValue then
if state.changeValue > 0 then
    labelFile = "zdtxt_20.png"
elseif state.changeValue < 0 then
labelFile = "zdtxt_21.png"
end
end
elseif dType == DisplayBuffType.eRP then
--减怒气
if state.changeFlag and state.changeFlag < 0 then
    labelFile = "zdtxt_23.png"
elseif state.changeValue and state.changeValue < 0 then
labelFile = "zdtxt_23.png"
end
elseif dType == DisplayBuffType.eHPDOT then
--中毒
labelFile = "zdtxt_30.png"
elseif dType == DisplayBuffType.eBanAct then
--眩晕
labelFile = "zdtxt_31.png"
elseif dType == DisplayBuffType.eBanRA then
--沉默
labelFile = "zdtxt_29.png"
elseif dType == DisplayBuffType.eBanNA then
--麻痹
labelFile = "zdtxt_32.png"
end

if not labelFile and state.Special then
    if state.Special == DisplayBuffType.eMianYi then
        --免疫沉默
        labelFile = "zdtxt_15.png"
    end
end

if labelFile then
    local node = BattleData:findNodeByPos(state.posId)
    if not node or not node.followNode or tolua.isnull(node.followNode) then
        return
    end

    local sprite = cc.Sprite:create(labelFile)
    sprite:setVisible(node.followNode.visible)
    node.followNode:addChild(sprite , bd.FollowNodeZorder.eState)

    sprite:setScale(bd.MinScale)
    sprite:setPosition(cc.p(0 , 170* bd.MinScale))
    local array = {
    cc.DelayTime:create(0.7),
    cc.FadeOut:create(0.4),
    cc.CallFunc:create(function()
    sprite:removeFromParent()
end)
}
sprite:runAction(cc.Sequence:create(array))
sprite:runAction(cc.MoveBy:create(1.0 , cc.p(0 , 60 * bd.MinScale)))
end
end

----------------------------------------------------------------
--增减怒气
--[[
params:
posId
changeValue
callback
return:
NULL
]]
function BattleStateAction:buff_nuqi(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end
    if params.changeValue and params.changeValue > 0 then
        local effect = bd.addEffect({
        effectName = "effect_buff_zengjianuqi" ,
        --position = cc.p(0, 50) ,
        parent = node,
        scale = 2,
        endRelease = true,
        endListener = function( ... )
        if params.callback then
            params.callback()
        end
    end
    })
elseif params.changeValue and params.changeValue <= 0 then
--减怒气文字显示
if params.callback then
    params.callback()
end
else
if params.callback then
    params.callback()
end
end
end

--回血
--[[
params:
posId
changeValue
callback
return:
NULL
]]
function BattleStateAction:buff_health(params)
    --只有加血才显示
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end
    if params.changeValue and params.changeValue > 0 then
        local effect = bd.addEffect({
        effectName = "effect_buff_huifushengming" ,
        position = cc.p(0, 0) ,
        parent = node,
        scale = 1,
        endRelease = true,
        endListener = function( ... )
        -- if params.callback then
        --     params.callback()
        -- end
    end
    })
else
-- if params.callback then
--     params.callback()
-- end
end

if params.callback then
    params.callback()
end
end

--晕眩
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_yunxuan(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node or not node.followNode or not node.config then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_xuanyun" ,
    scale = 0.8 * bd.MinScale * node.config.scale,
    endRelease = false,
    loop = true,
    parent = node.followNode ,
    zorder = bd.FollowNodeZorder.eState
    })

    effect:setVisible(node.followNode.visible)

    local height = require("ComBattle.BattleFigureNode").getHeadHeight({node = node})
    effect:setPosition(cc.p(0 , height + 50*bd.MinScale * node.config.scale))

    performWithDelay(BattleData.battle.layer, function ( ... )
    if params.callback then
        params.callback()
    end
end, 0.5)

return effect
end

--沉默
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_chenmo(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node or not node.followNode or not node.config then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_chenmo" ,
    scale = 0.85 * bd.MinScale * node.config.scale ,
    endRelease = false,
    loop = true,
    parent = node.followNode ,
    zorder = bd.FollowNodeZorder.eState
    })

    effect:setVisible(node.followNode.visible)

    if not node.config.isBoss then
        local height = require("ComBattle.BattleFigureNode").getHeadHeight({node = node})
        effect:setPosition(cc.p(0 , height - 30*bd.MinScale * node.config.scale))
    else
    effect:setPosition(cc.p(0 , 130*bd.MinScale * node.config.scale))
end

performWithDelay(BattleData.battle.layer, function ( ... )
if params.callback then
    params.callback()
end
end, 0.5)

return effect
end

--中毒
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_zhongdu(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_zhongdu" ,
    scale = 1,
    endRelease = false,
    position = cc.p(0, -20),
    loop = true,
    parent = node,
    })

    performWithDelay(BattleData.battle.layer, function ( ... )
    if params.callback then
        params.callback()
    end
end, 0.5)

return effect
end

--增加伤害
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_shanghai(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_jiagongjiafang" ,
    scale = 1.5,
    endRelease = true,
    animation = "gong",
    loop = false,
    parent = node,
    endListener = function( ... )
    if params.callback then
        params.callback()
    end
end
})
end

-- 免伤
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_wudi(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    parent = node ,
    effectName = "effect_buff_wudi" ,
    scale = 1.5,
    endRelease = false,
    position = cc.p(0, 120),
    loop = true,
    })

    performWithDelay(BattleData.battle.layer, function ( ... )
    if params.callback then
        params.callback()
    end
end, 0.5)

return effect
end

--死亡回血
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_deadHealth(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    parent = node ,
    effectName = "effect_buff_tongyichufa" ,
    scale = 1,
    endRelease = true,
    endListener = function( ... )
    if params.callback then
        params.callback()
    end
end
})
end

--死亡伤害
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_deadHurt(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_siwang" ,
    scale = 1.5,
    endRelease = true,
    parent = node,
    endListener = function( ... )
    if params.callback then
        params.callback()
    end
end,
position = cc.p(0 , 100)
})
end

--清除所有负面效果
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_allClear(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local effect = bd.addEffect({
    effectName = "effect_buff_qingchufumianzhuangtai" ,
    scale = 1,
    endRelease = true,
    parent = node ,
    endListener = function( ... )
    if params.callback then
        params.callback()
    end
end,
})
end

--不死
--[[
params:
posId
callback
return:
NULL
]]
function BattleStateAction:buff_busi(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node then
        if params.callback then
            params.callback()
        end
        return
    end

    local node = bd.addEffect({
    effectName = "effect_buff_busi" ,
    scale = 1.5,
    endRelease = true,
    parent = node ,
    endListener = function( ... )
    if params.callback then
        params.callback()
    end
end,
speed = 0.7,
position = cc.p(0,100)
})
end


--增加防御
function BattleStateAction:buff_fangyu(params)
    if params.callback then
        params.callback()
    end
end

--增加攻击
function BattleStateAction:buff_gongji(params)
    if params.callback then
        params.callback()
    end
end

--麻痹
function BattleStateAction:buff_mabi(params)
    local node = BattleData:findNodeByPos(params.posId)
    if not node or not node.figure or tolua.isnull(node.figure) then
        if params.callback then
            params.callback()
        end
        return
    end

    local oldShader = node.figure:getGLProgram()

    local cache = cc.GLProgramCache:getInstance()
    local name = "MQ_ShaderPositionTextureGray"
    local shader = cache:getGLProgram(name)

    if not shader then
        shader = cc.GLProgram:createWithByteArrays(
        -- vertex shader
        [[
        attribute vec4 a_position;
        attribute vec2 a_texCoord;
        attribute vec4 a_color;

        varying vec4 v_fragmentColor;
        varying vec2 v_texCoord;

        void main()
        {
        gl_Position = CC_MVPMatrix * a_position;
        v_fragmentColor = a_color;
        v_texCoord = a_texCoord;
        }
        ]],
        -- fragment shader
        [[
        varying vec2 v_texCoord;
        varying vec4 v_fragmentColor;

        void main()
        {
        vec4 v_orColor = v_fragmentColor * texture2D(CC_Texture0, v_texCoord);
        float gray = dot(v_orColor.rgb, vec3(0.299, 0.587, 0.114));
        gl_FragColor = vec4(gray, gray, gray, v_orColor.a);
        }
        ]]
        )
        cache:addGLProgram(shader, name)
    end

    -- 这里设置 shader
    node.figure:setGLProgram(shader)
    -- 这里调用了才起效果
    node.figure:getGLProgram()

    if params.callback then
        params.callback()
    end

    return oldShader
end

return BattleStateAction
