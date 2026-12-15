--[[
    文件名：GuildBuildLayer
	描述：  公会建设
	创建人：yangke (大)
	创建时间：2014.10.10
-- ]]

local Ctrl = require("Common.Ctrl")

local LabelTag = {
    eGuildBund  = 1,    -- 公会资金数量
    eMyBund     = 2,    -- 个人贡献数量
    eBuildTimes = 3,    -- 建设次数
}

local GuildBuildLayer = class("GuildBuildLayer", function(params)
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        title           = TR("公会建设"),
        bgSprite        = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        showPlayerAttrs = { ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, },
        useBgAsParent   = true,
        onCloseCallback = params.onCloseCallback,
        returnAction    = function(layer)
            layer:removeFromParent(true)
        end,
    })

    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    return layer
end)

--[[
-- [params]:
-- {
--      [onCloseCallback]           onCloseCallback(self)
-- }
-- ]]
function GuildBuildLayer:ctor(params)
    self:createUI()

    self:refreshData()

    -- 添加一个定时刷新器
    schedule(self, function ( ... )
        if tolua.isnull(self) then return end
        HttpRequest("Guild", "GetGuildInfo", {}, function ( response )
            if tolua.isnull(self) then return end
            if response and response.Status == 0 then
                NetworkResData:updateGuildInfo(response.Value)
                self:refreshData()
            end
        end)
    end, 15)
end

function GuildBuildLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self:refreshData()
    end
end

function GuildBuildLayer:createUI()
    -- 背景框gh_13.jpg
    local sprite = cc.Sprite:create("gh_13.jpg")
    sprite:setPosition(self.mBgSize.width / 2, 15)
    sprite:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(sprite)

    -- 横条背景
    local sprite = cc.Sprite:create("zy_4.png")
    sprite:setAnchorPoint(cc.p(0, 0.5))
    sprite:setPosition(30, self.mBgSize.height - 140)
    self.mBgSprite:addChild(sprite)

    -- 捐献记录按钮
    local btnRecord = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("建设日记"),
        fontSize    = 26,
        scale       = 0.85,
        position    = cc.p(self.mBgSize.width - 200, self.mBgSize.height - 82),
        outlineColor= ColorList.ccOutline,
        clickAction = handler(self, self.onBtnRecordClicked),
    }
    self.mBgSprite:addChild(btnRecord)

    local bundHeight = self.mBgSize.height - 95
    local moneyHeight = self.mBgSize.height - 65
    local levelHeight= self.mBgSize.height - 140

    -- 数值labels
    local labelInfo = {
        [LabelTag.eMyBund] = {   -- 个人贡献数量
            text        = "0",
            size        = 24,
            color       = cc.c3b(0x6C, 0x01, 0x01),
            font        = _FONT_DEFAULT,
            pos         = cc.p(145, bundHeight),
            anchor      = cc.p(0, 0.5),
        },
        [LabelTag.eGuildBund] = {   -- 公会资金数量
            text        = "0",
            size        = 24,
            color       = cc.c3b(0x6C, 0x01, 0x01),
            font        = _FONT_DEFAULT,
            pos         = cc.p(145, moneyHeight),
            anchor      = cc.p(0, 0.5),
        },
        [LabelTag.eBuildTimes] = {   -- 建设次数
            text        = "0/0",
            font        = _FONT_PANGWA,
            size        = 26,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            pos         = cc.p(245, levelHeight),
            anchor      = cc.p(0, 0.5),
            needOutLine = true,
        },
    }
    self.mLabels = {}       -- 保存label

    -- 创建labels
    for k, v in ipairs(labelInfo) do
        v.x = v.pos.x
        v.y = v.pos.y
        v.pos = nil
        local label = ui.newLabel(v)
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end
        self.mBgSprite:addChild(label)

        self.mLabels[k] = label     -- 保存label
    end

    local costLabelsInfo = {
        {   -- "公会资金:"
            text    = TR("公会资金:"),
            size    = 24,
            color   = ColorList.ccBlack,
            pos     = cc.p(145, moneyHeight),
            anchor  = cc.p(1, 0.5),
        },
        {   -- "个人贡献:"
            text    = TR("个人贡献:"),
            size    = 24,
            color   = ColorList.ccBlack,
            pos     = cc.p(145, bundHeight),
            anchor  = cc.p(1, 0.5),
        },
        {   -- "建设次数:"
            text        = TR("建设总次数:"),
            font        = _FONT_PANGWA,
            size        = 26,
            pos         = cc.p(240, levelHeight),
            anchor      = cc.p(1, 0.5),
            needOutLine = true,
        },
    }
    -- 创建labels
    for _, v in ipairs(costLabelsInfo) do
        v.x = v.pos.x
        v.y = v.pos.y
        v.pos = nil
        local label = ui.newLabel(v)
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end
        self.mBgSprite:addChild(label)
    end

    -- 创建列表先试试建设方式
    self.mListView = self:createListView()
    self.mListView:setAnchorPoint(cc.p(0.5, 0))
    self.mListView:setPosition(self.mBgSize.width / 2, 25)
    self.mBgSprite:addChild(self.mListView)
end

-- 创建ListView显示3中建设方式
function GuildBuildLayer:createListView()
    local listSize = Ctrl.getImageSize("gh_13.jpg")
    listSize.width = listSize.width - 100
    listSize.height = listSize.height - 20

    local list = ccui.ListView:create()
    list:setDirection(ccui.ScrollViewDir.horizontal)
    list:setContentSize(listSize)

    local itemSize = cc.size(listSize.width / 3, listSize.height)

    -- 建设方式配置数据
    local buildModel = {}
    require("Config.GuildBuildtypeModel")
    for _, v in pairs(GuildBuildtypeModel.items) do
        table.insert(buildModel, v)
    end
    table.sort(buildModel, function(a, b)
        return a.ID < b.ID
    end)

    for _, v in ipairs(buildModel) do
        local item = self:createListItem(itemSize, v)
        list:pushBackCustomItem(item)
    end

    return list
end

-- 创建ListItem
function GuildBuildLayer:createListItem(itemSize, info)
    local item = ccui.Widget:create()
    item:setContentSize(itemSize)

    -- 方框图片大小
    local bgSize = Ctrl.getImageSize("gh_16.png")
    -- 方框图
    local bgSprite = cc.Sprite:create("gh_16.png")
    bgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
    item:addChild(bgSprite)

    local buildImage = {
        [34004001] = "gh_92.png",
        [34004002] = "sc_7.png",
        [34004003] = "sc_8.png",
    }
    -- 图片
    local sprite = cc.Sprite:create(buildImage[info.ID])
    sprite:setPosition(bgSize.width / 2 - 5, bgSize.height - 120)
    bgSprite:addChild(sprite)

    -- 公会资金+N
    local guildFundLabel = ui.newLabel{
        text    = TR("公会资金") .. string.format("#6C0101+%s", info.outputGuildFund),
        color   = ColorList.ccBlack,
        x       = bgSize.width / 2,
        y       = 220,
    }
    bgSprite:addChild(guildFundLabel)

    -- 个人贡献+N
    local myBundLabel = ui.newLabel{
        text    = TR("个人贡献") .. string.format("#6C0101+%s", info.outputContribution),
        color   = ColorList.ccBlack,
        x       = bgSize.width / 2,
        y       = 190,
    }
    bgSprite:addChild(myBundLabel)

    local addScoreLabel = ui.newLabel({
        text    = TR("公会积分").. string.format("#6C0101+%s", info.buildNum),
        color   = ColorList.ccBlack,
        x       = bgSize.width / 2,
        y       = 160,
    })
    bgSprite:addChild(addScoreLabel)
    
    -- 产出资源
    local outresource = AnalysisStrResList(info.outputResource)
    for i, v in ipairs(outresource) do
        local name = GetResourceName(v.resourcetypeSub, v.modelId)
        local text = string.format("%s{6C0101}*%s", name, v.count)
        local label = ui.newLabel{
            text    = text,
            color   = ColorList.ccBlack,
            x       = bgSize.width / 2,
            y       = 160 - i * 30,
        }
        bgSprite:addChild(label)
    end

    -- 建设方式名字
    local nameLabel = ui.newLabel{
        text        = info.name,
        font        = _FONT_PANGWA,
        size        = 17,
        color       = cc.c3b(0x6C, 0x01, 0x01),
        x           = bgSize.width - 63,
        y           = bgSize.height - 122,
        dimensions  = cc.size(30, 60)
    }
    bgSprite:addChild(nameLabel)

    -- 消耗
    local resource = AnalysisStrResList(info.useResource)
    local node = Ctrl.newCountNode{
        type            = resource[1].resourcetypeSub,
        id              = resource[1].modelId,
        value           = resource[1].count,
        font            = _FONT_PANGWA,
        size            = 26,
        needOutLine     = true,
        outlineColor    = ColorList.ccOutline,
    }
    node:setPosition(itemSize.width / 2, 20)
    item:addChild(node)

    local playerGuildInfo = NetworkResData:getGuildInfo(true).PlayerGuildInfo

    -- 建设按钮
    local btnBuild = ui.newButton{
        normalImage     = "c_76.png",
        text            = playerGuildInfo.IfCanBuildTime ~= 1 and TR("已建设") or TR("建 设"),
        fontSize        = 28,
        scale           = 0.85,
        position        = cc.p(bgSize.width / 2, 80),
        outlineColor    = ColorList.ccOutline,
        clickAction     = function()
            self:onBtnBuildClicked(info)
        end
    }
    bgSprite:addChild(btnBuild)

    return item
end

-- 刷新界面上数据
function GuildBuildLayer:refreshData()
    -- 个人贡献
    self:setMyBund(NetworkResData:getPlayerAttr(ResourcetypeSub.eContribution))

    local guildInfo = NetworkResData:getGuildInfo(true)

    -- 公会资金
    self:setGuildBund(guildInfo.GuildInfo["GuildFund"])

    -- 建设次数
    self:setBuildTimes(guildInfo.GuildInfo["GuildBuildCount"], guildInfo.GuildInfo["MemberCount"])

    self.mBuildNum = guildInfo.GuildInfo["BuildNum"]
    self.mReceiveRecord = guildInfo.PlayerGuildInfo["BuildReward"]

    -- 如果已经创建了,则只需要刷新就可以了
    if not tolua.isnull(self.mBoxNode) then
        self.mBoxNode.refreshAllBoxStatus()
    else
        -- 公会建设宝箱
        self:createBoxReward()
    end
    
    self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
end

-- 宝箱奖励
function GuildBuildLayer:createBoxReward( buildNum, buildReward )
    local rewardsItems = {}
    for k,v in pairs(GuildBuildRewardRelation.items) do
        table.insert(rewardsItems,v)
    end

    table.sort(rewardsItems, function(a, b)
        return a.buildNum < b.buildNum
    end)

    -- 以次数为索引
    local rewardModelIndexByScore = GuildBuildRewardRelation.items

    local function getBoxImageByStatus(score, status)
        status = status or 0

        local idx = table.foreach(rewardsItems, function ( k,v )
            if v.buildNum == score then
                return k
            end
        end)
        
        local tempImage = {
            {"c_258.png", "c_259.png"}, 
            {"c_260.png", "c_261.png"}, 
            {"c_262.png", "c_263.png"}
        }

        local tempData = tempImage[idx] or tempImage[#tempImage]
        return tempData[status] or tempData[1]
    end

    -- 绿色底图
    local baseNode = ui.newSprite("xy_11.png")
    baseNode:setAnchorPoint(cc.p(0, 0.5))
    baseNode:setPosition(cc.p(400, self.mBgSize.height - 80))
    baseNode:setScale(0.8)
    self.mBgSprite:addChild(baseNode)

    -- 保存下宝箱的节点
    self.mBoxNode = baseNode

    -- 宝箱点击响应
    local boxClickAction = function( btn )
        local score = btn:getTag()
        local function showRewardsInfo( rewards,remindStr )
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("奖励"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(rewards,remindStr)
        end

        if self.mBuildNum < score then
            showRewardsInfo(rewardModelIndexByScore[score].reward, TR("你需要完成更多的挑战才能领取奖励!"))
            return
        end

        local hadRecive = table.foreach(self.mReceiveRecord, function ( k,v )
            if v == score then
                return true
            end 
        end)

        if hadRecive then
            showRewardsInfo(rewardModelIndexByScore[score].reward, TR("你今天已经领取了奖励了!"))
        else
            LoadingWait:begin(self)
            HttpRequest("Guild", "BuildReward", {score}, function( response )
                LoadingWait:ends()
                if response.Status == 0 then
                    baseNode.setBoxStatus(score, 2)
                    showRewardsInfo(response.Value.BaseGetGameResourceList, TR("恭喜你获得了以下奖励"))
                    
                    table.insert(self.mReceiveRecord, score)
                end
            end)
        end
    end

    local boxWidth = 80
    local barWidth = Ctrl.getImageSize("xy_11.png").width
    local boxCnt = GuildBuildRewardRelation.items_count     -- 宝箱数量
    local boxBtns = {}                                      -- 保存宝箱按钮

    if boxCnt > 0 then
        local xPos, xOffset = 0, barWidth / (boxCnt - 1)
        for _, v in ipairs(rewardsItems) do
            -- 创建宝箱
            local boxBtn = ui.newButton{
                normalImage = getBoxImageByStatus(v.buildNum, 0),
                position    = cc.p(xPos, 25),
                clickAction = boxClickAction,
            }
            boxBtn:setTag(v.buildNum)
            baseNode:addChild(boxBtn, 1)

            boxBtns[v.buildNum] = boxBtn  -- 以积分为键值保存宝箱按钮
            boxBtn.status = 0

            -- 积分描述
            local label = ui.newLabel{
                text    = string.format(TR("%d/%d分"), self.mBuildNum, v.buildNum),
                font    = _FONT_PANGWA,
                size    = 26,
                color   = ColorList.ccGold,
                x       = xPos,
                y       = -8,
                needOutLine = true,
            }
            baseNode:addChild(label, 1)
            boxBtn.label = label

            xPos = xPos + xOffset
        end
    end

    -- 设置宝箱状态(0:不可领取  1:可领取   2:已领取)
    function baseNode.setBoxStatus(score, status)
        local btn = boxBtns[score]
        if tolua.isnull(btn) then
            return
        end

        btn.label:setString(string.format(TR("%d/%d分"), self.mBuildNum, rewardModelIndexByScore[score].buildNum))
        btn.status = status

        -- 加载宝箱状态对应图片(关闭/打开)
        btn:loadTextureNormal(getBoxImageByStatus(score, status))
        btn:loadTexturePressed(getBoxImageByStatus(score, status))

        btn:stopAllActions()

        if status == 1 then -- 可领取
            if tolua.isnull(btn.flash) then -- 可领取发光
                btn.flash = ui.newEffect({
                    parent     = baseNode,
                    effectName = "effect_ui_meirihuodong",
                    position   = cc.p(btn:getPositionX() - 1, 15),
                    loop       = true,
                })
                btn.flash:setAnchorPoint(cc.p(0.5, 0.5))
            end

            -- 宝箱晃动actions
            local digress = 5
            local rotateLeft = cc.RotateTo:create(0.1, -digress)
            local rotateRight = cc.RotateTo:create(0.1, digress)

            local act = cc.Sequence:create(
                rotateLeft,
                rotateRight,
                rotateLeft,
                rotateRight,
                rotateLeft,
                cc.RotateTo:create(0.05, 0),
                cc.DelayTime:create(1.2))

            btn:runAction(cc.RepeatForever:create(act))
        else
            if not tolua.isnull(btn.flash) then
                btn.flash:removeFromParent()
                btn.flash = nil
            end
        end
    end

    -- 获得宝箱状态
    function baseNode.getBoxStatus(_, score)
        return boxBtns[score] and boxBtns[score].status
    end

    function baseNode.refreshAllBoxStatus(  )
        for k,v in pairs(rewardModelIndexByScore) do
            if self.mBuildNum < k then
                baseNode.setBoxStatus(k, 0)
            else
                local hadRecive = table.foreach(self.mReceiveRecord or {}, function ( j, o )
                    if o == k then
                        return true
                    end
                end)
    
                if not hadRecive then
                    baseNode.setBoxStatus(k, 1)
                else
                    baseNode.setBoxStatus(k, 2)
                end
            end
        end 
    end

    -- 设置下宝箱的状态
    baseNode.refreshAllBoxStatus()
end

-- 设置公会资金数量
function GuildBuildLayer:setGuildBund(count)
    self.mLabels[LabelTag.eGuildBund]:setString(tostring(count))
end

-- 设置个人贡献数量
function GuildBuildLayer:setMyBund(count)
    self.mLabels[LabelTag.eMyBund]:setString(tostring(count))
end

-- 设置建设次数
function GuildBuildLayer:setBuildTimes(alreadyBuild, max)
    self.mLabels[LabelTag.eBuildTimes]:setString(string.format("%s/%s", alreadyBuild, max))
end

-- 显示建设记录
function GuildBuildLayer:showBuildRecord(logs)
    table.sort(logs, function(a, b)
        return a.Id > b.Id
    end)

    local layer = require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("建设日记"),
        DIYUiCallback = function(layer, bgSprite, bgSize)
            -- 创建记录项
            if #logs == 0 then
                tipLabel =  ui.createLabelWithBg{
                    bgFilename  = "c_136.png",
                    labelStr    = TR("暂无日志"),
                    fontSize    = 40,
                    fontName    = _FONT_PANGWA,
                    needOutLine = true,
                    offsetY     = -30,
                    offset      = 300,
                }
                tipLabel:setScale(0.7)
                tipLabel:setPosition(bgSize.width / 2, bgSize.height / 2)
                bgSprite:addChild(tipLabel)
            else
                -- 创建listview
                local list = ccui.ListView:create()
                list:setBounceEnabled(true)
                list:setContentSize(cc.size(bgSize.width - 110, bgSize.height - 200))
                list:setPosition(cc.p(55, 75))
                bgSprite:addChild(list)

                -- 创建记录项
                require("Config.GuildBuildtypeModel")
                for _, v in ipairs(logs) do
                    local model = GuildBuildtypeModel.items[v["BuildType"]]
                    if model then
                        local itemSize = cc.size(bgSize.width - 110, 60)
                        local item = ccui.Widget:create()

                        -- 创建Label
                        local text = string.format(TR("    ◆%s使用{127206}%s%s,增加公会资金 {%s}%s"),
                            v["PlayerName"], model.name, ColorList.black,
                            "db_4003.png", model.outputGuildFund)
                        
                        local label = ui.newLabel{
                            text        = text,
                            size        = 24,
                            align       = ui.TEXT_ALIGN_LEFT,
                            valign      = ui.TEXT_VALIGN_TOP,
                            color       = ColorList.ccBlack,
                            dimensions  = cc.size(itemSize.width - 10, 0),
                        }

                        local tmpSize = label:getContentSize()
                        itemSize.height = tmpSize.height + 10
                        item:setContentSize(itemSize)

                        label:setAnchorPoint(cc.p(0, 0))
                        item:addChild(label)

                        -- item加入listview中
                        list:pushBackCustomItem(item)
                    end
                end
            end
        end
    }
    self:addChild(layer)
end

--[[-- * * * * * 事件 * * * * * --]]--

-- 点击建设按钮
function GuildBuildLayer:onBtnBuildClicked(info)
    local playerGuildInfo = NetworkResData:getGuildInfo(true).PlayerGuildInfo
    if playerGuildInfo.IfCanBuildTime ~= 1 then
        return ui.showFlashView{parent = self, text = TR("今日已建设")}
    end

    local resource = AnalysisStrResList(info.useResource)

    if Ctrl.isItemEnough(resource[1]) then
        self:requestBuild(info.ID)
    end
end

-- 点击捐献记录按钮
function GuildBuildLayer:onBtnRecordClicked()
    self:requestRecord()
end

--[[-- * * * * * 网络 * * * * * --]]--

-- 请求进行公会建设
function GuildBuildLayer:requestBuild(type)
    LoadingWait:begin()
    HttpRequest("Guild", "GuildBuild", {type}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            -- 显示奖励
            local layer = require("Common.MessageBoxLayer").new({
                bgImage        = "c_43.png",
                title          = TR("奖励"),
                middleBtnTitle = TR("确定"),
            })
            layer:showGetGameResoureList(res.Value["BaseGetGameResourceList"])
            self:getParent():addChild(layer)

            -- 设置为已建设
            NetworkResData:updateGuildInfo({
                PlayerGuildInfo = {
                    IfCanBuildTime = 0,
                },
                GuildInfo = {
                    RandNum = res.Value.RandNum,
                    BuildNum = res.Value.BuildNum
                }
            })

            --- 刷新界面 ---
            self:refreshData()

            local x, y = self.mListView:getPosition()
            local anchor = self.mListView:getAnchorPoint()

            -- 重新创建ListView
            local listView = self:createListView()
            listView:setAnchorPoint(anchor)
            listView:setPosition(x, y)
            self.mBgSprite:addChild(listView)

            -- 删除旧的ListView
            self.mListView:removeFromParent(true)
            self.mListView = listView
        end
    end)
end

-- 请求捐献记录
function GuildBuildLayer:requestRecord()
    LoadingWait:begin(self)
    HttpRequest("Guild", "GetGuildBuildLog", nil, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            self:showBuildRecord(res.Value["GlobalGuildBuildingLog"] or {})
        end
    end)
end

return GuildBuildLayer