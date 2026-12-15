--[[
	文件名:lianHunDaShiUpdateBoxLayer
	描述:炼体大师升级提示界面
	作者:ydl
	时间：2016.5.6 	
]]

local lianHunDaShiUpdateBoxLayer = class("lianHunDaShiUpdateBoxLayer",function ()
	   return cc.Node:create()
end)

--[[
 
	参数:param
	params.currentAdd 炼体当前的等级
    params.lastAdd 炼体上一个等级

]]

function lianHunDaShiUpdateBoxLayer:ctor(params)

    self.mLianhudashi = LiantiDashiRelation.items

    local jump = false
    if params.currentAdd < params.lastAdd then
        jump = true
    end

    --添加background
	local bgSprite = ui.newSprite("jjds_8.png")
    bgSprite:setPosition(cc.p(display.cx, display.cy * 0.8))
    bgSprite:setScale(Adapter.MinScale)
    self:addChild(bgSprite)

    local bgSize = bgSprite:getContentSize()
    --创建升级图片
    local headImage = ui.newSprite("lhds_15.png")
    bgSprite:addChild(headImage)
    headImage:setPosition(cc.p(bgSize.width * 0.12, bgSize.height * 0.5))


    if params.currentAdd == 0 then
        --提示语
        local tempLable = ui.newLabel({
            size = 26,
            needOutLine = true,
            text = TR("炼体大师等级变为0级了。"),
        })
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.65))
        bgSprite:addChild(tempLable)

        --提示语
        local tempLable = ui.newLabel({
            size = 26,
            needOutLine = true,
            text = TR("需要上阵6人炼体等级都达到要求"),
        })
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.46))
        bgSprite:addChild(tempLable)
    else
        --炼体等级
        local lv =  ui.newLabel({
            text = string.format(TR("已达成炼体大师等级:{06FF00}%d级"),params.currentAdd), size = 26,
            needOutLine = true,
        })
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.82))
        bgSprite:addChild(lv)

        --提示语
        local tempLable = ui.newLabel({
            size = 26,
            needOutLine = true,
            text = string.format(TR("已上阵{06FF00}6人,炼体等级均达到{06FF00}%d级"),self.mLianhudashi[params.currentAdd].needLiantiLv),
        })
        tempLable:setAnchorPoint(cc.p(0, 0.5))
        tempLable:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.65))
        bgSprite:addChild(tempLable)

        local gongJiJiaCheng =  ui.newLabel({
            size = 26,
            needOutLine = true,
            text = string.format(TR("攻击加成:+%.1f%%"),self.mLianhudashi[params.currentAdd].DAMADDR / 100),
        })
        gongJiJiaCheng:setAnchorPoint(cc.p(0, 0.5))
        gongJiJiaCheng:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.47))
        bgSprite:addChild(gongJiJiaCheng)

        local shangHaiJianMian=  ui.newLabel({
            size = 26,
            needOutLine = true,
            text = string.format(TR("伤害减免:+%.1f%%"),self.mLianhudashi[params.currentAdd].DAMCUTR / 100),
        })
        shangHaiJianMian:setAnchorPoint(cc.p(0, 0.5))
        shangHaiJianMian:setPosition(cc.p(bgSize.width * 0.25,bgSize.height * 0.31))
        bgSprite:addChild(shangHaiJianMian)
    end

    
    --上升或者下降尖头
    local jiantou = ui.newSprite(jump == true and "jjds_9.png" or "jjds_10.png")
    jiantou:setPosition(cc.p(bgSize.width * 0.85,bgSize.height * 0.5))
    bgSprite:addChild(jiantou)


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

return lianHunDaShiUpdateBoxLayer