--[[
    文件名：GodDomainDlgLookLayer.lua
    描述：飞行器查看页面
    创建人：yuechunlin
    创建时间：2017.01.09
--]]

local GodDomainDlgLookLayer = class("GodDomainDlgLookLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("查看飞行精灵"),
    })
end)

-- 初始化函数
--[[
    params: 参数列表
    {
    }
--]]
function GodDomainDlgLookLayer:ctor(params)
    -- 读取飞行器的属性
    self.ModelId    = params.AeroInfo.ModelId
    self.Guid       = params.AeroInfo.Guid
    self.Name       = params.AeroInfo.Name
    self.BaseInfo   = GoddomainMountModel.items[self.ModelId]

    self.mHeroModelId   = {}     -- 存放hero的modelId
    self.mHeroHp        = {}     -- 存放Hero的Hp
    self.mTotalHeroHp   = {}     -- 满血的Hero的Hp
    self.tableDataList  = {}     -- 战报信息List

    -- 创建原始界面
    self:initLayer()
end

-- 初始化界面
--[[
    无参数
--]]
function GodDomainDlgLookLayer:initLayer()
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)
    
    -- 飞行器名字背景框
    local tempSprite = ui.newSprite("c_11.png")
    tempSprite:setPosition(cc.p(150, 420))
    tempSprite:setScale(0.7)
    self.mBgSprite:addChild(tempSprite)

    -- 添加飞行器名字和等级
    local aeroLv = 1
    for _,v in pairs(GodDomainHelper.playerList) do
        if (v.PlayerId == self.Guid) then
            aeroLv = v.MountModelLevel
            break
        end
    end

    local nameLabel = ui.newLabel({
        text        = string.format("%d %s%s", aeroLv, GetColorByColorLv(self.BaseInfo.colorLv, 2), self.BaseInfo.name), 
        size        = 22,  
        font        = _FONT_PANGWA
    })
    nameLabel:setPosition(cc.p(150, 420))
    self.mBgSprite:addChild(nameLabel)

    local playerNameLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 26,
    })
    playerNameLabel:setPosition(cc.p(150, 225))
    self.mBgSprite:addChild(playerNameLabel, 5)

    local fapLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 28,
    })
    fapLabel:setPosition(cc.p(150, 185))
    self.mBgSprite:addChild(fapLabel, 5)

    -- 显示飞行器
    local aeroSprite = ui.newEffect({
        parent      = self.mBgSprite,
        effectName  = self.BaseInfo.pic,
        scale       = ConfigFunc:getGodDomainMountScale(aeroLv),
        loop        = true,
        endRelease  = false,
    })
    aeroSprite:setPosition(cc.p(150, 300))

    -- 获取人物信息
    GodDomainHelper:playerViewInfo(self.Guid, function (data)
        -- 判断页面是否已经被关闭
        if tolua.isnull(self) then
            return
        end

        -- 所有信息
        self.mPlayerInfo = json.decode(data.Formation)

        -- 每个hero的血量信息
        self.mHpAndRp = data.HpAndRp or {}

        -- 战报
        self.tableDataList = data.FightBrief or {}

        -- 卡槽和hero的对应关系
        self.mHeroAndSlot = cjson.decode(data.SlotFormationInfo)

        -- 战斗力
        fapLabel:setString(string.format("{syzb_20.png}:%s%s", ColorList.gold, NumberToBigUnit(data.Fap)))

        -- 玩家名字，等级
        local playerInfo = self.mPlayerInfo.PlayerInfo
        playerNameLabel:setString(string.format("%d #00FF00%s", playerInfo.Lv, playerInfo.Name))

        -- 刷新Layer
        self:refreshLayer()
    end)
end

-- 刷新界面
function GodDomainDlgLookLayer:refreshLayer()
    -- 获取hero的ModelId
    local slotInfos = self.mPlayerInfo.SlotInfos
    if slotInfos then
        for i,v in ipairs(slotInfos) do
            if v.Hero then
                if v.Hero.Id and v.Hero.Id ~= EMPTY_ENTITY_ID then
                    v.Hero.slotId = v.SlotId
                    table.insert(self.mHeroModelId, v.Hero)
                end
            end
        end
    end

    -- 获取hero的血量
    if self.mHpAndRp and type(self.mHeroAndSlot) == "table" then
        for a, b in ipairs(self.mHeroModelId) do
            for i, v in ipairs(self.mHpAndRp) do
                if (b.slotId == self.mHeroAndSlot[1] and v.PosId == 1) 
                    or (b.slotId == self.mHeroAndSlot[2] and v.PosId == 2) 
                    or (b.slotId == self.mHeroAndSlot[3] and v.PosId == 3) 
                    or (b.slotId == self.mHeroAndSlot[4] and v.PosId == 4) 
                    or (b.slotId == self.mHeroAndSlot[5] and v.PosId == 5) 
                    or (b.slotId == self.mHeroAndSlot[6] and v.PosId == 6) then

                    table.insert(self.mHeroHp, v.HP)
                    table.insert(self.mTotalHeroHp, v.TotalHp)
                end
            end
        end
    end 

    local playerInfo = (self.mPlayerInfo and self.mPlayerInfo.PlayerInfo) or {}
    -- 显示6个人物头像
    local heroCount = math.min(#self.mHeroModelId, 6)
    if heroCount > 0 then
        local headerPosList = {cc.p(370, 390), cc.p(510, 390), cc.p(650, 390)}
        if heroCount > 3 then
            headerPosList = {cc.p(370, 390), cc.p(510, 390), cc.p(650, 390), cc.p(370, 250), cc.p(510, 250), cc.p(650, 250)}
        end

        for i = 1, heroCount do
            local heroItem = self.mHeroModelId[i]
            local headerPos = headerPosList[i]
            if heroItem and headerPos then
            local headerNode = createCardNode({
                resourceTypeSub = ResourcetypeSub.eHero,
                modelId         = heroItem.HeroModelId,
                cardShowAttrs   = {CardShowAttr.eBorder},
                fashionModelId  = playerInfo.FashionModelId or 0,
                PVPInterLv      = playerInfo.PVPInterLv,
                isTouch         = true,
                callFunc        = function()

                end
            })
            headerNode:setAnchorPoint(0.5, 0.5)
            headerNode:setPosition(headerPos)
            self.mBgSprite:addChild(headerNode)

            local progressBar = require("Common.ProgressBar").new({
                barImage    = "xyzy_17.png",
                bgImage     = "xyzy_16.png",
                currValue   = self.mHeroHp[i] or 1,
                maxValue    = self.mTotalHeroHp[i] or 1,
                barType     = ProgressBarType.eHorizontal,
                font        = _FONT_PANGWA,
                size        = 32,
                color       = ColorList.ccWhite,
            })
            progressBar:setPosition(cc.p(headerPos.x, headerPos.y - 60))
            progressBar:setScale(0.2,0.4)
            self.mBgSprite:addChild(progressBar)

            local lab = TR("满血")
            if self.mHeroHp[i] and self.mTotalHeroHp[i] then
                lab = string.format("%s/%s",NumberToBigUnit(self.mHeroHp[i]), NumberToBigUnit(self.mTotalHeroHp[i]))
            end

            local progressLab = ui.newLabel({
                text        = lab,
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            progressLab:setPosition(cc.p(headerPos.x, headerPos.y - 60))
            self.mBgSprite:addChild(progressLab)
            end
        end
    end

    local recordBgSprite = ui.newScale9Sprite("c_42.png")
    recordBgSprite:setContentSize(cc.size(self.mBgSize.width - 40, 150))
    recordBgSprite:setPosition(cc.p(self.mBgSize.width / 2, 90))
    self.mBgSprite:addChild(recordBgSprite)

    local listSize = cc.size(self.mBgSize.width - 40, 140)
    local cellSize = cc.size(listSize.width, 40)

    -- 显示战报列表
    if #self.tableDataList > 0 then
        local listView = ccui.ListView:create()
        listView:setDirection(ccui.ScrollViewDir.vertical)
        listView:setContentSize(listSize)
        listView:setGravity(ccui.ListViewGravity.centerVertical)
        listView:setBounceEnabled(true)
        listView:setItemsMargin(2)
        listView:setPosition(cc.p(20, 20))
        self.mBgSprite:addChild(listView)

        local function cellForListView( currItem )
            local itemNode = ccui.Layout:create()
            itemNode:setContentSize(cellSize)

            local aName = currItem.AttackName or ""
            local dName = currItem.TargetName or ""
            local statusStr = currItem.IsWin
                and string.format("#00FF00%s #FFFFFF%s", aName, TR("chiến thắng"))
                or string.format("#FF0000%s #FFFFFF%s #00FF00%s", aName, TR("thất bại trước"), dName)

            local formatStr = TR("#00FF00%s#FFFFFF对#00FF00%s#FFFFFF发起了挑战,%s")
            local reportLabel = ui.newLabel({
                text        = string.format(formatStr, aName, dName, statusStr),
                size        = 25,
                x           = 20,
                y           = cellSize.height * 0.5,
                font        = _FONT_PANGWA,
                needOutLine = true,
                align       = cc.TEXT_ALIGNMENT_LEFT,
                valign      = cc.TEXT_ALIGNMENT_CENTER,
            })
            reportLabel:setAnchorPoint(cc.p(0, 0.5))
            itemNode:addChild(reportLabel)

            return itemNode
        end

        for i,v in ipairs(self.tableDataList) do
            local tempItem = cellForListView(v)
            if not tolua.isnull(tempItem) then
                listView:pushBackCustomItem(tempItem)
            end
        end
    else
        local notLabel = ui.newLabel({
            text        = TR("暂无战报信息~"),
            size        = 30,
            font        = _FONT_PANGWA,
            needOutLine = true,
            x           = self.mBgSize.width * 0.5,
            y           = self.mBgSize.height * 0.18,
        })
        notLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mBgSprite:addChild(notLabel)
    end
end

return GodDomainDlgLookLayer