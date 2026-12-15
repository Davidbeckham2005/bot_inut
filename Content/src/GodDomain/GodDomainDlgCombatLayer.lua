--[[
	文件名：GodDomainDlgCombatLayer.lua
	描述：法器更换对话框
	创建人：yuechunlin
	创建时间：2017.01.10
--]]
local GodDomainDlgCombatLayer = class("GodDomainDlgCombatLayer", function(params)
	return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("更换飞行精灵"),
    })
end)

-- 初始化函数
--[[
	params: 参数列表
	{
	}
--]]
function GodDomainDlgCombatLayer:ctor(params)
    -- 读取参数
    self.callback = params.callback
    self.mountInfoList = {}
    
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    -- 创建原始界面
	self:initLayer()
end

-- 初始化界面
--[[
	无参数
--]]
function GodDomainDlgCombatLayer:initLayer()
    -- 显示法器cell
    local currPlaneModelId = GodDomainHelper:getMountModelId()
    local currPlaneLv = GodDomainHelper:getMountLv()

    local function createCell(index, item)
        if (item == nil) then
            return
        end

        local custom_item = ccui.Layout:create()
    
        local cellSize = cc.size(self.mBgSize.width * 0.95, 140)
        custom_item:setContentSize(cellSize)
    
        local bgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
        local bgIdx = index % 3 == 0 and 3 or index % 3
    
        local cellBgSprite = ui.newScale9Sprite(bgList[bgIdx])
        cellBgSprite:setPreferredSize(cellSize)
        cellBgSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
        custom_item:addChild(cellBgSprite)

        local function addCellLabel(strText, textColor, pos, anchor)
            local label = ui.newLabel({
                text        = strText, 
                size        = 25, 
                color       = textColor, 
                x           = pos.x, 
                y           = pos.y,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            label:setAnchorPoint(anchor or cc.p(0, 0.5))
            custom_item:addChild(label)
        end
        
        -- 显示头像
        local headerEffect = ui.newEffect({
            parent      = custom_item,
            effectName  = item.pic,
            scale       = 0.6,
            loop        = true,
            endRelease  = false,
        })
        headerEffect:setPosition(cc.p(150, cellSize.height / 2))

        if (item.isHave == false) then
            addCellLabel(TR("未拥有"), ColorList.ccRed, cc.p(150, 5), cc.p(0.5, 0))
        end

        -- 显示名字
        local qualityColor = GetColorByColorLv(item.colorLv, 1)
        addCellLabel(item.name, qualityColor, cc.p(300, cellSize.height * 0.75))
                
        -- 显示速度加成
        local nSpeedPro = (tonumber(item.speedPro) - 1) * 100
        local itemSpeed = GodDomainHelper:calcMountSpeed(item.Id, GodDomainHelper:getMountLv()) * 10

        addCellLabel(string.format(TR("速度加成: %s%.0f%%"), ColorList.green, nSpeedPro), ColorList.ccWhite, cc.p(300, cellSize.height * 0.5))
        addCellLabel(string.format(TR("飞行速度: %s%.0f")  , ColorList.green, itemSpeed), ColorList.ccWhite, cc.p(300, cellSize.height * 0.25))

        -- 显示按钮
        local button = ui.newButton({
            normalImage = "c_8.png",
            text        = (item.isHave == true) and TR("更 换") or TR("获 取"),
            fontSize    = 24,
            position    = cc.p(cellSize.width - 90, cellSize.height * 0.5),
            clickAction = function ()
                if (item.isHave == true) then
                    -- 更换
                    if (self.callback ~= nil) then
                        self.callback(item.Id)
                    end
                    self:removeFromParent()
                else
                    local timedMountInfo = NetworkResData:getTimeActivityItem(ModuleSub.eTimedMountExchange)
                    if not timedMountInfo or not next(timedMountInfo) then
                        ui.showFlashView(TR("限时飞行精灵兑换没开启!"))
                    else
                        game.replaceScene(require("TimedActivity.TimedActivityScene").new({moduleID = ModuleSub.eTimedMountExchange}))
                    end
                end
            end
        })
        button:setEnabled(currPlaneModelId ~= item.Id)
        custom_item:addChild(button)

        return custom_item
    end

    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 430))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(listView)

    local function reloadData( ... )
        for i,v in ipairs(self.mountInfoList) do
            local tempItem = createCell(i, v)
            if not tolua.isnull(tempItem) then
                listView:pushBackCustomItem(tempItem)
            end
        end
    end

    -- 读取法器列表
    GodDomainHelper:getMountList(function (data)
        --处理列表
        self.mountInfoList = {}
        for _,v in pairs(GoddomainMountModel.items) do
            if (currPlaneModelId ~= v.Id) then
                local tmpV = clone(v)
                tmpV.isHave = GodDomainHelper:isHaveOneMount(v.Id)
                table.insert(self.mountInfoList, tmpV)
            end
        end

        table.sort(self.mountInfoList, function (a, b)
                if (a.isHave ~= b.isHave) then
                    return a.isHave
                end
                return a.speedPro > b.speedPro
            end)
        reloadData()
    end)
end

return GodDomainDlgCombatLayer