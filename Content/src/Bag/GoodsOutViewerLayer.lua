--[[
    文件名：GoodsOutViewerLayer
	描述： 查看物品出处
	创建人：yangke (大)
	创建时间：2014.09.10
-- ]]

local Ctrl = require("Common.Ctrl")

local GoodsOutViewerLayer = class("GoodsOutViewerLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = params.title or TR("碎片获得途径"),
    })
end)


--[[
-- <params>:
--  {
--      <goodsData>     物品信息(GoodsModelId, Num)
--      [title]         标题
--      <chapterList>   章节列表
--      <battleInfo>    战役信息
--      fromScene      源场景或者Layer
--  }
-- ]]
function GoodsOutViewerLayer:ctor(params)
    self.mChapterList = params.chapterList
    self.mBattleInfo = params.battleInfo
    self.mFromScene = params.fromScene
    self:createUI({
        data = params.goodsData,
        chapters = params.chapterList,
        battleInfo = params.battleInfo,
    })
end

function GoodsOutViewerLayer:createUI(params)
    local bgSprite = self.mBgSprite
    local bgSize = self.mBgSize
    -- CardNode、名字、简介
    local goodsItem = self:createGoodsItem(params.data)
    goodsItem:setPosition(60, bgSize.height - 230)
    bgSprite:addChild(goodsItem)

    require("Config.GoodsModel")

    local goodsModel = GoodsModel.items[params.data.GoodsModelId]

    local tmpLabel = ui.newLabel{
        text = TR("获得途径"),
        size = 25,
        color = ColorList.ccBlack,
        x = bgSize.width / 2,
        y = bgSize.height - 250,
    }
    bgSprite:addChild(tmpLabel)

    local lineSprite = cc.Sprite:create("c_40.png")
    lineSprite:setScaleX(1.8)
    lineSprite:setPosition(bgSize.width / 2, bgSize.height - 265)
    bgSprite:addChild(lineSprite)


    local dropNodes = self:getDropNodes(params.data, params.battleInfo, params.chapterList)
    if not dropNodes then
        -- 特殊处理的碎片
        local special = require("Bag.SpecialGoodsOut")

        -- 部分将和装备特殊处理
        if special[goodsModel.ID] then
            local listView = self:createSpecialGoodsOutList(special[goodsModel.ID])
            listView:setPosition(55, 62)
            bgSprite:addChild(listView)
            -- 13的将特殊处理
        elseif goodsModel.typeID == ResourcetypeSub.eHeroDebris and goodsModel.quality >= 13 then
            local special = {
                [1] = {
                    module  = ModuleSub.eMysteryShop,
                    name    = TR("神秘商店(概率获得)"),
                },
                [2] = {
                    module  = ModuleSub.eHeroRecruit,
                    name    = TR("召唤(概率获得)"),
                },
            }

            local listView = self:createSpecialGoodsOutList(special)
            listView:setPosition(55, 62)
            bgSprite:addChild(listView)
        else
            local tipLabel = ui.newLabel{
                text = TR("暂不开放副本掉落"),
                font = _FONT_PANGWA,
                size = 30,
                color = ColorList.ccLabelText,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                x = bgSize.width / 2,
                y = 200,
            }
            bgSprite:addChild(tipLabel)
        end
    else
        local listView = self:createListView(cc.size(480, 230))
        listView:setPosition(55, 62)
        bgSprite:addChild(listView)
        listView:reloadData(dropNodes)
    end
end

-- 创建图片、名字、简介
function GoodsOutViewerLayer:createGoodsItem(goods)
    local item = ccui.Widget:create()

    require("Config.GoodsModel")
    local goodsModel = GoodsModel.items[goods.GoodsModelId]

    -- 图标
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    card:setGoods(goods, {CardShowAttr.eBorder, CardShowAttr.eDebris})
    card:setAnchorPoint(cc.p(0.5, 0.5))
    card:setPosition(50, 50)
    item:addChild(card)

    -- 数量
    local cntText = string.format("%s/%s", goods.Num, goodsModel.maxNum)
    local cntLabel = ui.newLabel{
        text = cntText,
        font = _FONT_DEFAULT,
        color = ColorList.ccGreen,
        size = 23,
        x = 92,
        y = 8,
    }
    cntLabel:setAnchorPoint(cc.p(1, 0))
    item:addChild(cntLabel)

    -- 名字
    local nameFont = _FONT_PANGWA
    -- 草薙剑特殊处理
    if 12013003 == goods.GoodsModelId then
        nameFont = nil
    end
    local nameLabel = ui.newLabel{
        text = goodsModel.name,
        size = 25,
        font = nameFont,
        color = GetColorByQuality(goodsModel.quality, 1),
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        x = 110,
        y = 80,
    }
    nameLabel:setAnchorPoint(cc.p(0, 1))
    item:addChild(nameLabel)

    -- 介绍
    local introLabel = ui.newLabel{
        text = goodsModel.intro,
        size = 24,
        color = ColorList.ccBlack,
        x = 110,
        y = 15,
    }
    introLabel:setAnchorPoint(cc.p(0, 0))
    item:addChild(introLabel)

    return item
end

-- 特殊物品处理
function GoodsOutViewerLayer:createSpecialGoodsOutList(special)
    local listView = self:createListView(cc.size(480, 230))

    for _, v in ipairs(special) do
        local item = ccui.Widget:create()
        item:setContentSize(cc.size(480, 100))

        local label = ui.newLabel{
            text    = v.name,
            color   = ColorList.ccBlack,
            size    = 26,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        label:setPosition(50, 50)
        item:addChild(label)

        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(v.module)
        local btn = ui.newButton{
            normalImage = "c_8.png",
            text        = isOpen and TR("前往") or TR("未开放"),
            clickAction = function()
                if not isOpen then
                    return ui.showFlashView({parent = self, text = retInfo.openMessage,})
                else
                    -- 跳转
                    local function moduleOpenning()
                        local scene = ShowSubModule({
                            subModuleId = v.module,
                            createOnly = true,
                            callBack = function()
                                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
                            end
                        })
                        game.replaceRootScene(scene, "CCtransitionCrossFade", 0.3)
                    end

                    if v.module == ModuleSub.eTimedRecruit then
                        -- 请求信息，判断限时招募是否开放
                        local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
                        if activityInfo[ModuleSub.eTimedRecruit] and #activityInfo[ModuleSub.eTimedRecruit] > 0 then
                            moduleOpenning()
                        else
                            ui.showFlashView{parent = self, text = TR("暂无活动")}
                        end
                    else
                        moduleOpenning()
                    end
                end
            end
        }
        btn:setPosition(350, 50)
        item:addChild(btn)

        listView:pushBackCustomItem(item)
    end

    return listView
end

-- 查找掉落节点
function GoodsOutViewerLayer:getDropNodes(data, battleInfo, charpterList)
    -- 查找有掉落的战役
    local dropBattleNode = {}

    local indexBattleNodeModel = {}

    require("Config.BattleNodeModel")
    for _, v in pairs(BattleNodeModel.items) do
        table.insert(indexBattleNodeModel, clone(v))
    end
    table.sort(indexBattleNodeModel, function(a, b)
        return a.ID < b.ID
    end)

    require("Config.BattleChapterModel")
    require("Config.BattleNodeDropRelation")
    for i, v in ipairs(BattleNodeDropRelation.items) do
        if v.modelID == data.GoodsModelId then
            -- 本关卡会掉落此物品
            local info = {}
            info.nodeID = v.nodeModelID                                 -- 关卡ID
            info.nodeName = BattleNodeModel.items[info.nodeID].name     -- 关卡名

            info.chapterID = BattleNodeModel.items[v.nodeModelID].chapterModelID    -- 章节ID
            info.needLv = BattleChapterModel.items[info.chapterID].needLV           -- 开放等级
            info.chapterName = BattleChapterModel.items[info.chapterID].name        -- 章节名

            if battleInfo.MaxNodeId < info.nodeID then
                -- 尚未开启
                -- 查找上一个节点
                for idx, v in ipairs(indexBattleNodeModel) do
                    if v.ID == info.nodeID then
                        info.frontNodeID = indexBattleNodeModel[idx - 1].ID
                        info.frontNodeName = indexBattleNodeModel[idx - 1].name
                        break
                    end
                end
            end

            table.insert(dropBattleNode, info)
        end
    end

    if #dropBattleNode < 1 then
        return nil
    end

    return dropBattleNode
end

-- 创建掉落列表
function GoodsOutViewerLayer:createListView(size)
    local list = ccui.ListView:create()
    list:setContentSize(size)
    list:setAnchorPoint(cc.p(0, 0))
    list:setBounceEnabled(true)

    local function cellHandler(idx, data)
        local item = ccui.Widget:create()
        item:setContentSize(cc.size(size.width, 100))

        local yOffset = 5
        if data.frontNodeName then
            yOffset = 25

            -- 开放提示
            local tipLabel = ui.newLabel{
                text = string.format(TR("需要达到%s%d%s级并且通关%s%s"),
                    "{8A0604}", data.needLv, ColorList.black,
                    "{0A65B9}", data.frontNodeName),
                color = ColorList.ccBlack,
                size = 22,
                x = 20,
                y = 45,
            }
            tipLabel:setAnchorPoint(cc.p(0, 1))
            item:addChild(tipLabel)
        end

        -- 章节名
        local chapterNameLabel = ui.newLabel{
            text = data.chapterName,
            size = 24,
            font = _FONT_PANGWA,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            x = 20,
            y = 50 + yOffset,
        }
        chapterNameLabel:setAnchorPoint(cc.p(0, 0.5))
        item:addChild(chapterNameLabel)

        -- 关卡名
        local nodeNameLabel = ui.newLabel{
            text = data.nodeName,
            size = 20,
            color = ColorList.ccBlack,
            x = 200,
            y = 50 + yOffset,
        }
        nodeNameLabel:setAnchorPoint(cc.p(0, 0.5))
        item:addChild(nodeNameLabel)

        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setScaleX(1.8)
        lineSprite:setPosition(size.width / 2, 1)
        item:addChild(lineSprite)

        -- 按钮
        local btnText = TR("前往")
        if data.frontNodeName then
            btnText = TR("未开放")
        end
        local btn = ui.newButton{
            text = btnText,
            normalImage = "c_8.png",
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            position = cc.p(size.width - 65, 60),
            clickAction = function()
               print("跳转到对应章节")
               local getChapterInfo = function(chapterId)
                    for _, v  in pairs(self.mChapterList) do
                        if v.ChapterModelId == chapterId then
                            return v
                        end
                    end
               end
               local chapter = getChapterInfo(data.chapterID)
               if chapter then
                   local func = nil
                   require("Config.BattleChapterModel")
                   chapter.ModelData = clone(BattleChapterModel.items[data.chapterID])
                   if self.mFromScene == "HeroListScene" then
                        func = function()
                            game.replaceScene(require("Hero.HeroListScene").new({selectType = 3}), "CCtransitionCrossFade",0.15)
                        end
                    elseif self.mFromScene == "BagScene" then
                        func = function()
                            game.replaceScene(require("Bag.BagScene").new({selectedTab = BagSceneTab.eHeroDebris}), "CCtransitionCrossFade",0.15)
                        end
                    end

                    local scene = require("Adventure.AdventureScene").new(BattleType.eNormal, self.mBattleInfo, chapter, data.nodeID, func)
                    game.replaceScene(scene, "CCtransitionCrossFade",0.15)
               end

            end
        }
        btn:setEnabled(data.frontNodeName == nil)
        item:addChild(btn)

        return item
    end

    function list:reloadData(dataSrc)
        list:removeAllChildren(true)

        for i, v in ipairs(dataSrc) do
            local item = cellHandler(i, v)
            list:pushBackCustomItem(item)
        end
    end

    return list
end

return GoodsOutViewerLayer