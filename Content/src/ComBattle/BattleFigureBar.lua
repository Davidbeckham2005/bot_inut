--[[
文件名：BattleFigureBar
描述：人物的血条
创建人：luoyibo
创建时间：2015.05.12
-- ]]

local BattleFigureBar = {}

--最小显示进度。（防止进度条看不见的情况）
local function MinProgress(current , max )
if not max or max <= 0 then return 0 end
local percent = (current or 0) / max * 100
if percent > 100 then
    return 100
elseif percent < 0 then
    return 0
elseif (percent < 7 and percent > 0) then
    return 7
end
return percent
end

--在当前怒气指下，第一层显示多少怒气
local function FirstRageValue( rage , max)
if not max or max <= 0 then return 0 end
if rage > max/2 then
    return 100
else
    return math.max(0, math.min(100, (rage or 0)/max*2*100))
end
end

--在当前怒气指下，第二层显示多少怒气
local function SecondRageValue( rage , max)
if not max or max <= 0 then return 0 end
if rage > max/2 then
    return math.max(0, math.min(100, (rage or 0)/max*2*100 - 100))
else
    return 0
end
end

function BattleFigureBar:setup(node)
    local plant = BattleData.battle.layer.plant

    if not plant.bg or not plant.bar then
        plant.bg = cc.Layer:create()
        plant:addChild(plant.bg , bd.PlantLayerZorder.eBarNode)
        plant.bar = cc.Layer:create()
        plant:addChild(plant.bar , bd.PlantLayerZorder.eBarNode)
    end

    node.progressBar = {}
    node.progressBar.viewState = true
    --生命
    self:createHpBar({node = node , currentHp = node.config.cHP , maxHp = node.config.mHP})
    --怒气
    self:createRageBar({node = node , currentRage = node.config.cRage , maxRage = node.config.mRage})
    --名字
    local nameLabel = self:createNameLabel(node)
    node.progressBar.nameLabel = nameLabel
    nameLabel:setScale(bd.MinScale * node.config.scale)
    BattleData.battle.layer.plant:addChild(node.progressBar.nameLabel , bd.PlantLayerZorder.eNameNode)
    nameLabel:setVisible(BattleData.game.viewName or false)
    --转生
    -- node.zhuansheng = ui.createRebornLevel(node.config.rebirth or 0)
    -- node.zhuansheng:setPosition(cc.p(60 , 200))
    -- node:addChild(node.zhuansheng)
end

local function percentLabel(chp , mhp)
return string.format("%d/%d (%d%%)" , chp , mhp , math.ceil(chp/mhp*100))
end

function BattleFigureBar:setupBoss(node)
    node.bossBar = {}
    node.bossBar.viewState = true

    local offset = 80 *bd.MinScale

    local parent = BattleData.battle.layer.plant

    --底图背景
    local barBgRP = cc.Sprite:create("fb_77.png")
    parent:addChild(barBgRP , bd.PlantLayerZorder.eBossUINode)
    barBgRP:setPosition(cc.p(bd.cx , bd.height - offset))
    node.bossBar.barBg1 = barBgRP
    barBgRP:setScale(bd.MinScale)

    --生命
    local hpBarSprite = cc.Sprite:create("fb_78.png")
    local hpBarFront = cc.ProgressTimer:create(hpBarSprite)
    hpBarFront:setType(cc.PROGRESS_TIMER_TYPE_BAR)
    hpBarFront:setMidpoint(cc.p(0,0))
    hpBarFront:setBarChangeRate(cc.p(1, 0))
    hpBarFront:setPercentage(MinProgress(node.config.cHP , node.config.mHP))
    parent:addChild(hpBarFront , bd.PlantLayerZorder.eBossUINode)
    hpBarFront:setPosition(cc.p(bd.cx , bd.height - offset))
    node.bossBar.hpBarFront = hpBarFront
    hpBarFront:setScale(bd.MinScale)

    --怒气
    local rpBarSprite = cc.Sprite:create("fb_79.png")
    local rpBarBack = cc.ProgressTimer:create(rpBarSprite)
    rpBarBack:setColor(cc.c3b(255,128,0))
    rpBarBack:setType(cc.PROGRESS_TIMER_TYPE_BAR)
    rpBarBack:setMidpoint(cc.p(0,0))
    rpBarBack:setBarChangeRate(cc.p(1, 0))
    rpBarBack:setPercentage(SecondRageValue(node.config.cRage , node.config.mRage))
    parent:addChild(rpBarBack , bd.PlantLayerZorder.eBossUINode)
    rpBarBack:setPosition(cc.p(bd.cx , bd.height - offset))
    node.bossBar.rpBarBack = rpBarBack
    rpBarBack:setScale(bd.MinScale)

    local rpBarSprite = cc.Sprite:create("fb_79.png")
    local rpBarFront = cc.ProgressTimer:create(rpBarSprite)
    rpBarFront:setType(cc.PROGRESS_TIMER_TYPE_BAR)
    rpBarFront:setMidpoint(cc.p(0,0))
    rpBarFront:setBarChangeRate(cc.p(1, 0))
    rpBarFront:setPercentage(FirstRageValue(node.config.cRage , node.config.mRage))
    parent:addChild(rpBarFront , bd.PlantLayerZorder.eBossUINode)
    rpBarFront:setPosition(cc.p(bd.cx , bd.height - offset))
    node.bossBar.rpBarFront = rpBarFront
    rpBarFront:setScale(bd.MinScale)

    --文字
    local label = bd.createLabel({
    text = percentLabel(node.config.cHP , node.config.mHP),
    size = (25),
    x = bd.cx,
    y = bd.height - offset,
    font = _FONT_PANGWA,
    align = cc.TEXT_ALIGNMENT_CENTER,
    valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
    color = cc.c3b(255,255,100),
    needShadow = true,
    --outlineColor = ColorList.ccOutline,
    })
    parent:addChild(label , bd.PlantLayerZorder.eBossUINode)
    label:setScale(bd.MinScale)
    node.bossBar.label = label
end

local function setPercentage(sprite , percent)
if percent < 0 then
    percent = 0
elseif percent > 100 then
    percent = 100
end
sprite:setScaleX(percent/100 * sprite.orig)
sprite:setScaleY(sprite.orig)
end

local function percentAction(sprite , percent , callback)
if percent < 0 then
    percent = 0
elseif percent > 100 then
    percent = 100
end
local oPer = sprite:getScaleX()
local cPer = percent/100 * sprite.orig
sprite:runAction(cc.Sequence:create({
cc.ScaleTo:create(math.abs(cPer - oPer) / bd.MinScale, cPer , sprite:getScaleY()),
cc.CallFunc:create(function( ... )
if callback then
    callback()
end
end)
}))
end

--[[
params:
node
position
return:
NULL
]]
function BattleFigureBar:setPosition(params)
    if not params.node.progressBar then
        return
    end
    local pos = params.node:getPosition3D()
    local fix = params.node.config.scale * bd.MinScale
    pos.x = pos.x + params.position.x
    pos.y = pos.y + params.position.y

    local progressBar = params.node.progressBar

    local posHPBG = clone(pos)
    posHPBG.y = posHPBG.y + 5*fix
    progressBar.hpBg:setPosition3D(posHPBG)

    local posRPBG = clone(pos)
    posRPBG.y = posRPBG.y - 5*fix
    progressBar.rageBg:setPosition3D(posRPBG)

    local posHP = clone(posHPBG)
    posHP.x = posHP.x - progressBar.hpBarFront.len/2 * progressBar.hpBarFront.orig
    progressBar.hpBarFront:setPosition3D(posHP)
    progressBar.hpBarBack:setPosition3D(posHP)

    local posRP = clone(posRPBG)
    posRP.x = posRP.x - progressBar.rageBarFront.len/2 * progressBar.rageBarFront.orig
    progressBar.rageBarFront:setPosition3D(posRP)
    progressBar.rageBarBack:setPosition3D(posRP)

    if BattleData.game.viewName then
        local posName = clone(pos)
        posName.y = posName.y + 30*fix
        progressBar.nameLabel:setPosition3D(posName)
    end
end

--创建血条
--[[
params:
node
currentHp	当前生命
maxHp		最大生命
]]
function BattleFigureBar:createHpBar(params)
    local plant = BattleData.battle.layer.plant
    --背景
    local bgSprite = cc.Sprite:create("zd_1.png")
    bgSprite:setScale(params.node.config.scale * bd.MinScale)
    plant.bg:addChild(bgSprite)
    params.node.progressBar.hpBg = bgSprite

    --生命
    local hpBarFront = cc.Sprite:create("zd_3.png")
    local rect = hpBarFront:getTextureRect()

    hpBarFront.orig = params.node.config.scale * bd.MinScale
    hpBarFront.len = rect.width
    hpBarFront:setAnchorPoint(cc.p(0 , 0.5))
    plant.bar:addChild(hpBarFront , 2)
    setPercentage(hpBarFront , MinProgress(params.currentHp , params.maxHp))
    params.node.progressBar.hpBarFront = hpBarFront

    --生命
    local hpBarBack = cc.Sprite:create("zd_3.png")
    hpBarBack.orig = params.node.config.scale * bd.MinScale
    hpBarBack:setColor(cc.c3b(128,0,128))
    hpBarBack.len = rect.width
    hpBarBack:setAnchorPoint(cc.p(0 , 0.5))
    plant.bar:addChild(hpBarBack , 1)
    setPercentage(hpBarBack , MinProgress(params.currentHp , params.maxHp))
    params.node.progressBar.hpBarBack = hpBarBack

    return node
end

--创建怒气条
--[[
params:
currentRage	当前怒气
maxRage		最大怒气
]]
function BattleFigureBar:createRageBar(params)
    local plant = BattleData.battle.layer.plant
    --背景
    local bgSprite = cc.Sprite:create("zd_1.png")
    bgSprite:setScale(params.node.config.scale * bd.MinScale)
    plant.bg:addChild(bgSprite)
    params.node.progressBar.rageBg = bgSprite

    --第一层怒气
    local rageBarFront = cc.Sprite:create("zd_2.png")
    local rect = rageBarFront:getTextureRect()

    rageBarFront.orig = params.node.config.scale * bd.MinScale
    rageBarFront.len = rect.width
    rageBarFront:setAnchorPoint(cc.p(0 , 0.5))
    setPercentage(rageBarFront , FirstRageValue(params.currentRage , params.maxRage))
    params.node.progressBar.rageBarFront = rageBarFront
    plant.bar:addChild(rageBarFront)

    --第二层怒气
    local rageBarBack = cc.Sprite:create("zd_2.png")
    rageBarBack.orig = params.node.config.scale * bd.MinScale
    rageBarBack:setColor(cc.c3b(255,128,0))
    rageBarBack.len = rect.width
    rageBarBack:setAnchorPoint(cc.p(0 , 0.5))
    setPercentage(rageBarBack , SecondRageValue(params.currentRage , params.maxRage))
    params.node.progressBar.rageBarBack = rageBarBack
    plant.bar:addChild(rageBarBack)

    return node
end

--显示名字
function BattleFigureBar:createNameLabel(node)
    local name = node.config.name
    if not name or name == "" then
        name = bd.getHeroNodeName(node)
    end

    if name then
        --突破次数
        if node.config.tupo and node.config.tupo ~= 0 then
            name = name.."+"..node.config.tupo
        end

        if not node.config.quality and node.config.heroId then
            node.config.quality = bd.getBaseQuality(node.config.heroId)
        end

        local retColor = GetColorByQuality(node.config.quality , 1 , true)

        local tempLabel = bd.createLabel({
        text = name,
        size = 22,
        color = retColor,
        font = _FONT_PANGWA,
        --needShadow = true,
        outlineSize = 2,
        outlineColor = cc.c3b(0x41, 0x27, 0x0F),
        align = cc.TEXT_ALIGNMENT_CENTER,
        valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
        x = 0,
        y = 0,
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))

        -- local node = cc.Node:create()
        -- local bgSprite = cc.Sprite:create("c_148.png")
        -- node:addChild(bgSprite)

        -- node:addChild(tempLabel)
        return tempLabel
    else
    return cc.Node:create()
end
end

--生命增减动画
--[[
params:
node
delta               生命变化值
return:
NULL
]]
function BattleFigureBar:hpAction(params)
    if not params.delta or not params.node or type(params.delta) ~= "number" then
        return
    end

    local progressBar = params.node.config.isBoss and params.node.bossBar or params.node.progressBar

    --暂停原本动作
    if progressBar.hpBarFront then
        progressBar.hpBarFront:stopAllActions()
    end
    if progressBar.hpBarBack then
        progressBar.hpBarBack:stopAllActions()
    end
    --获取父节点，即当前人物
    local parent = params.node

    --计算进度条值
    local cPer = MinProgress(parent.config.cHP , parent.config.mHP)
    --第一层设置为新值
    setPercentage(progressBar.hpBarFront , cPer)
    --第二层播放渐变动画
    percentAction(progressBar.hpBarBack , cPer)
end

--怒气增减动画
--[[
params:
node
delta               怒气变化值
return:
NULL
]]
function BattleFigureBar:rageAction(params)
    if not params.delta or not params.node then
        return
    end

    local progressBar = params.node.config.isBoss and params.node.bossBar or params.node.progressBar

    --暂停原本动作
    if progressBar.rageBarFront then
        progressBar.rageBarFront:stopAllActions()
    end
    if progressBar.rageBarBack then
        progressBar.rageBarBack:stopAllActions()
    end
    --获取父节点，即当前人物
    local parent = params.node

    local cPer_front = FirstRageValue(parent.config.cRage , parent.config.mRage)
    local cPer_back = SecondRageValue(parent.config.cRage , parent.config.mRage)

    if params.delta > 0 then
        percentAction(progressBar.rageBarFront , cPer_front , function( ... )
        percentAction(progressBar.rageBarBack , cPer_back , function( ... )
        setPercentage(progressBar.rageBarFront , cPer_front)
        setPercentage(progressBar.rageBarBack , cPer_back)
    end)
end)
else
percentAction(progressBar.rageBarBack , cPer_back , function( ... )
percentAction(progressBar.rageBarFront , cPer_front , function( ... )
setPercentage(progressBar.rageBarFront , cPer_front)
setPercentage(progressBar.rageBarBack , cPer_back)
end)
end)
end
end

--[[
params:
node
delta               怒气变化值
return:
NULL
]]
function BattleFigureBar:rageBossAction(params)
    if not params.delta then
        return
    end

    local progressBar = params.node.config.isBoss and params.node.bossBar or params.node.progressBar
    --暂停原本动作
    if progressBar.rpBarFront then
        progressBar.rpBarFront:stopAllActions()
    end
    if progressBar.rpBarBack then
        progressBar.rpBarBack:stopAllActions()
    end
    --获取父节点，即当前人物
    local parent = params.node

    local oPer_front = progressBar.rpBarFront:getPercentage()
    local oPer_back = progressBar.rpBarBack:getPercentage()
    local cPer_front = FirstRageValue(parent.config.cRage , parent.config.mRage)
    local cPer_back = SecondRageValue(parent.config.cRage , parent.config.mRage)

    if params.delta > 0 then
        progressBar.rpBarFront:runAction(cc.Sequence:create({
        cc.ProgressFromTo:create(math.abs(cPer_front - oPer_front)/100, oPer_front , cPer_front),
        cc.CallFunc:create(function()
        progressBar.rpBarBack:runAction(cc.Sequence:create({
        cc.ProgressFromTo:create(math.abs(oPer_back - cPer_back)/100, oPer_back , cPer_back),
        cc.CallFunc:create(function()
        progressBar.rpBarFront:setPercentage(cPer_front)
        progressBar.rpBarBack:setPercentage(cPer_back)
    end)
    }))
end)
}))
else
progressBar.rpBarBack:runAction(cc.Sequence:create({
cc.ProgressFromTo:create(math.abs(oPer_back - cPer_back)/100, oPer_back , cPer_back),
cc.CallFunc:create(function()
progressBar.rpBarFront:runAction(cc.Sequence:create({
cc.ProgressFromTo:create(math.abs(cPer_front - oPer_front)/100, oPer_front , cPer_front),
cc.CallFunc:create(function()
progressBar.rpBarFront:setPercentage(cPer_front)
progressBar.rpBarBack:setPercentage(cPer_back)
end)
}))
end)
}))
end
end

--[[
params:
node
delta               生命变化值
return:
NULL
]]
function BattleFigureBar:hpBossAction(params)
    if not params.delta or not params.node then
        return
    end

    local progressBar = params.node.config.isBoss and params.node.bossBar or params.node.progressBar

    --暂停原本动作
    if progressBar.hpBarFront then
        progressBar.hpBarFront:stopAllActions()
    end
    --获取父节点，即当前人物
    local parent = params.node

    --计算进度条值
    local oPer = progressBar.hpBarFront:getPercentage()
    local cPer = parent.config.cHP / parent.config.mHP * 100
    --第一层设置为新值
    --progressBar.hpBarFront:setPercentage(cPer)
    --第二层播放渐变动画
    progressBar.hpBarFront:runAction(
    --从0-100一共需要1秒，这里通过比例计算时间
    cc.ProgressFromTo:create(math.abs(cPer - oPer)/100, oPer , cPer))

    --更新文字
    progressBar.label:setString(percentLabel(parent.config.cHP , parent.config.mHP))
end

--是否显示生命和怒气条
--[[
params:
node
value
return:
NULL
]]
function BattleFigureBar:viewBar(params)
    if params.node.progressBar and (params.node.progressBar.viewState ~= params.value) then
        params.node.progressBar.viewState = params.value
        local node = params.node.progressBar
        node.hpBg:setVisible(params.value)
        node.hpBarFront:setVisible(params.value)
        node.hpBarBack:setVisible(params.value)
        node.rageBg:setVisible(params.value)
        node.rageBarFront:setVisible(params.value)
        node.rageBarBack:setVisible(params.value)
        node.nameLabel:setVisible(params.value and BattleData.game.viewName)
    elseif params.node.bossBar and (params.node.bossBar.viewState ~= params.value) then
    params.node.bossBar.viewState = params.value
    local node = params.node.bossBar
    node.label:setVisible(params.value)
    node.hpBarFront:setVisible(params.value)
    node.barBg1:setVisible(params.value)
    node.rpBarFront:setVisible(params.value)
    node.rpBarBack:setVisible(params.value)
end
end

return BattleFigureBar
