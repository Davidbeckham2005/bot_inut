--[[
    文件名：XzyyPrepareFightLayer
	描述：战斗准备页面
	创建人：黄涛（大）
	创建时间：2015.05.26
-- ]]
--require("Config.BddPointModel")
--require("Config.BDDNodeMode")
require("Config.BddPointModel")
require("Config.BddNodeModel")
BattleDataCache = require("Adventure.BattleDataCache")
local XzyyPrepareFightLayer = class("XzyyPrepareFightLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_181.png",
        closeBtnImage = "c_15.png",
        title = TR("挑战准备")
    }))
end)
--[[
--NodeId
--isPassed:是否第一次
-- ]]
function XzyyPrepareFightLayer:ctor(NodeId,isPassed)
    local nodeInfor = {}
    local nodeTable =  BddPointModel.items
    for i ,v in pairs(nodeTable) do
        if v.nodeModelID ==  NodeId then
            table.insert(nodeInfor,v)
        end
    end

    table.sort(nodeInfor,function(n1,n2)
        return n1.ID <  n2.ID
    end)
    local bgSize = self.mBgSprite:getContentSize()
    --节点名字
    local nodeName = ui.newLabel({
        text = string.format(TR("{f5c535}第%d关  %s"), NodeId % 10, BddNodeModel.items[NodeId].name),
        size = 29,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    nodeName:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.8))
    self.mBgSprite:addChild(nodeName)
    --通关条件
    local condition = ui.newLabel({
        text = TR("{6c0101}通关条件:")..BddClearanceModel.items[BddNodeModel.items[NodeId].clearanceID].description,
        size = 24,
        font = _FONT_DEFAULT,
    })
    condition:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.72))
    self.mBgSprite:addChild(condition)

    --布阵按钮
    local button = ui.newButton({
        --妖灵商店
        normalImage   = "jd_17.png",
        clickAction = function()
            local tempLayer = require("Formation.EmbattleLayer").new({embattleCallBack = function()
                print("布阵界面返回回调函数")
            end})
            self:addChild(tempLayer)
        end,
    })
    button:setPosition(cc.p(bgSize.width * 0.85, bgSize.height * 0.75))
    self.mBgSprite:addChild(button)

    local imgList = {"xzyy_18.png","xzyy_19.png","xzyy_20.png"}

    --三根横线
    for i = 1,3 do
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * (0.65 - (i-1) * 0.21)))
        lineSprite:setScaleX(3)
        self.mBgSprite:addChild(lineSprite)

        local nandu = cc.Sprite:create(imgList[i])
        nandu:setPosition(cc.p(bgSize.width * 0.11, bgSize.height * (0.55 - (i-1) * 0.21)))
        self.mBgSprite:addChild(nandu)

        --两个黑框
        for j = 1,2 do
            local heikuang = cc.Sprite:create("dz_4.png")
            heikuang:setPosition(cc.p(bgSize.width * (0.22 + (j-1)* 0.16), bgSize.height * (0.54 - (i-1) * 0.21)))
            self.mBgSprite:addChild(heikuang)
        end

        --星数
        local star = ui.newLabel({
            text = string.format(TR("{06ff00}星数:{ffffff}%d{c_30.png}"), i),
            size = 23,
            font = _FONT_DEFAULT,
        })
        star:setPosition(cc.p(bgSize.width * 0.23, bgSize.height * (0.555 - (i-1) * 0.21)))
        self.mBgSprite:addChild(star)


        --战功
        local zhangong = ui.newLabel({
            text = string.format(TR("{06ff00}战功:{ffffff}%d{db_1124.png}"),nodeInfor[i].drop),
            size = 23,
            font = _FONT_DEFAULT,
        })
        zhangong:setPosition(cc.p(bgSize.width * 0.4, bgSize.height * (0.555 - (i-1) * 0.21)))
        self.mBgSprite:addChild(zhangong)


        --推荐战斗力
        local zhangong = ui.newLabel({
            text = string.format(TR("{fbfe00}推荐战力:%s"), nodeInfor[i].proposeFAP),
            size = 24,
            font = _FONT_PANGWA,
            needOutLine = true
        })
        zhangong:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * (0.55 - (i-1) * 0.21)))
        zhangong:setAnchorPoint(cc.p(0,0.5))
        self.mBgSprite:addChild(zhangong)

        --挑战
        local tiaozhan = ui.newButton({
            --挑战
            text  = TR("挑战"),
            normalImage = "c_8.png",
            clickAction = function()
                self:requestFight(NodeId,i,isPassed)
            end,
        })
        tiaozhan:setPosition(cc.p(bgSize.width * 0.9, bgSize.height * (0.55 - (i-1) * 0.21)))
        self.mBgSprite:addChild(tiaozhan)

        if i== 3 and isPassed == false then
            local shoutong = cc.Sprite:create("xzyy_21.png")
            tiaozhan:addChild(shoutong)
            shoutong:setPosition(cc.p(tiaozhan:getContentSize().width * 0.8,tiaozhan:getContentSize().height * 0.9))
        end
    end

end
--function XzyyPrepareFightLayer:NumberToBigUnit(num)
--    if num >= 10000 then
--        return string.format(TR("%d万"), math.floor(num / 10000))
--    else
--        return tostring(num)
--    end
--end

function XzyyPrepareFightLayer:requestFight(NodeId,difficulty,isPassed)
    self.mFightNodeId = NodeId
    self.mFightNandu = difficulty
    self.mIsPassed = isPassed
    LoadingWait:begin(self)
    HttpRequest("BddInfo","GetFightInfo", {NodeId,difficulty}, handler(self, self.responseFight))
end

function XzyyPrepareFightLayer:responseFight(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        BattleDataCache:setXZYYData({NodeId = self.mFightNodeId,Nandu = self.mFightNandu})
        local display = getBattleDisplayInfo(BattleType.eXZYY, self.mIsPassed)
        require("ComBattle.BattleEntry"):startBattle({
            data = event.Value.FightInfo,
            --chat = nil,
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            mapId = "rongyan",
            --display = getBattleDisplayInfo(BattleType.eXZYY, self.mIsPassed),
            --message = event.Value.FightInfo.Says or nil,
            callback = function(result, layer)
                local scene = cc.Director:getInstance():getRunningScene()
                if scene then
                    local callback = BattleDataCache:getCallback()
                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eXZYY, callback), 255)
                end
            end})
    end
end
return XzyyPrepareFightLayer