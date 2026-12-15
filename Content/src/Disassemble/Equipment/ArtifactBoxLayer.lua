--[[
    文件名：ArtifactBoxLayer
	描述：
	创建人：黄涛（大）
	创建时间：2015.11.25
-- ]]

local ArtifactBoxLayer = class("ArtifactBoxLayer", function()
    return cc.Node:create()
end)
--[[
--pragrams:假称信息
-- ]]
function ArtifactBoxLayer:ctor(pragrams)


    local addInfor = pragrams.currentAdd
    local oldAddInfor = pragrams.nextAdd
    local stringList = {
        TR("武器"),
        TR("头盔"),
        TR("衣服"),
        TR("项链"),
    }
    local bgSprite = ui.newSprite("jjds_8.png")
    bgSprite:setPosition(cc.p(display.cx, display.cy * 0.8))
    bgSprite:setScale(Adapter.MinScale)
    self:addChild(bgSprite)

    local bgSize = bgSprite:getContentSize()

    local tempdata = addInfor and EquipArtifactRelation.items[addInfor.Id]
    if not tempdata then
        return
    end

    local oldTempData = oldAddInfor and EquipArtifactRelation.items[oldAddInfor.Id]
    local jump = false
    if oldTempData then
        if oldTempData.APADD > tempdata.APADD then
            jump = true
        end
    end

    --创建进阶头像
    local headImage = {
        "jjds_6.png",
        "jjds_5.png",
        "jjds_4.png",
        "jjds_3.png",
    }

    local headImage = ui.newSprite(headImage[addInfor.ArtifactModelId])
    bgSprite:addChild(headImage)
    headImage:setPosition(cc.p(bgSize.width * 0.12, bgSize.height * 0.6))

    local dashi =  ui.newLabel({
        text = TR("进阶大师"), size = 28,
        font =_FONT_PANGWA,
        needOutLine = true,
    })
    dashi:setPosition(cc.p(bgSize.width * 0.12,bgSize.height * 0.2))
    bgSprite:addChild(dashi)

    --进阶等级
    local lv =  ui.newLabel({
        text = string.format(TR("已达成进阶等级:{06FF00}%d"),tempdata.Lv), size = 26,
        needOutLine = true,
    })
    lv:setAnchorPoint(cc.p(0, 0.5))
    lv:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.82))
    bgSprite:addChild(lv)

    --提示语
    local tempLable = ui.newLabel({
        size = 26,
        needOutLine = true,
        text = string.format(TR("已穿戴{06FF00}%d件%s{FFFFFF}品级均达到{06FF00}%d"),tempdata.needEquipNum,stringList[addInfor.ArtifactModelId],tempdata.needItemLv),
    })
    tempLable:setAnchorPoint(cc.p(0, 0.5))
    tempLable:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.65))
    bgSprite:addChild(tempLable)

    --激活属性

    --上升或者下降尖头
    local jiantou = ui.newSprite(jump == true and "jjds_9.png" or "jjds_10.png")
    jiantou:setPosition(cc.p(bgSize.width * 0.85,bgSize.height * 0.5))
    bgSprite:addChild(jiantou)

    --属性展示
    local tempList = self:getAddInfor(tempdata,jump)
    for i ,v in ipairs(tempList) do
        local tempLable = ui.newLabel({
            text = v, size = 26,
            needOutLine = true,
        })
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * (0.48 -(i-1) * 0.17 )))
        bgSprite:addChild(tempLable)
    end

    local array = {}
    table.insert(array, cc.Spawn:create({
        cc.MoveBy:create(1.5, cc.p(0, 160)),
        cc.FadeTo:create(1.5, 0),
    }))
    table.insert(array, cc.Hide:create())
    table.insert(array, cc.CallFunc:create(function ()
        self:removeFromParent()
    end))
    self:runAction(cc.Sequence:create(array))


end

function ArtifactBoxLayer:getAddInfor(addInfor,isJump)
    local infoList = {}
    if not addInfor then
        table.insert(infoList, TR("无属性加成"))
        return infoList
    end
    local nexColor = isJump and "{FF0000}" or "{06FF00}"
    if addInfor.APADD and addInfor.APADD >0 then
        local  text = TR("攻击:")..nexColor.."+"..tostring(addInfor.APADD)
        table.insert(infoList,text)
    end

    if addInfor.HPADD and addInfor.HPADD >0 then
        local text = TR("生命:")..nexColor.."+"..tostring(addInfor.HPADD)

        table.insert(infoList,text)
    end
    if addInfor.DEFADD and addInfor.DEFADD > 0 then
        local text = TR("防御:")..nexColor.."+"..tostring(addInfor.DEFADD)
        table.insert(infoList,text)
    end

    return infoList
end

return  ArtifactBoxLayer