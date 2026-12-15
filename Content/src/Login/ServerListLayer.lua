--[[
文件名：ServerListScene.lua
描述：获取服务器列表页面
创建人：shuaixitao
创建时间：2014.03.21
-- ]]

local ServerListLayer = class("ServerListLayer", function()
local layer =  CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "dl_16.png",
useBgAsParent = true,
closeBtnImage = "c_15.png",
closeBtnPos = cc.p(880, 575)
}))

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

function ServerListLayer:ctor(srvInfoList, historyServerIdList, callback)
    --- 父背景图
    self.mServerInfoList = clone(srvInfoList)
    self.mSelectCallback = callback
    self:updateHistoryList(historyServerIdList)

    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self:createServerListView()
    self:refreshListView()
end

-- 刷新历史服务器信息
function ServerListLayer:updateHistoryList(historyServerIdList)
    -- 组织最近访问的服务器
    self.mHistoryServerList = {}
    if self.mServerInfoList and historyServerIdList then
        for _, serverId in ipairs(historyServerIdList) do
            local tempId = type(serverId) == "string" and tonumber(serverId) or serverId
            for _, serverInfo in pairs(self.mServerInfoList) do
                if serverInfo.ServerID == tempId then
                    table.insert(self.mHistoryServerList, clone(serverInfo))
                    break
                end
            end
        end
    end
end

-- ListView使用实例
function ServerListLayer:createServerListView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction      vertical
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(845, 500))
    self.mListView:setPosition(cc.p(46, 37))
    self.mParentLayer:addChild(self.mListView)
end

function ServerListLayer:refreshListView()
    self.mListView:removeAllChildren()
    if table.maxn(self.mHistoryServerList) > 0 then
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(845, 30))
        local labelHistoryTitle = ui.newLabel({
        text = TR("最近登录的服务器"),
        x = 845 / 2,
        y = 15,
        size = 25,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
        })
        lvItem:addChild(labelHistoryTitle)
        self.mListView:pushBackCustomItem(lvItem)
        local itemCount = math.ceil(table.maxn(self.mHistoryServerList) / 2)
        print("hist count = ", itemCount)
        for i = 1, itemCount do
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(cc.size(845, 79))
            for k = 1, 2 do
                local index = (i-1) * 2 + k
                local server = self.mHistoryServerList[index]
                if server then
                    local bkgName = "dl_10.png"
                    if server.ServerState ~= 1 then
                        bkgName = "dl_31.png"
                    end
                    local lvItemButton = ui.newButton({
                    normalImage = bkgName,
                    text = server.ServerName,
                    fontSize = 24,
                    fontName = _FONT_DEFAULT,
                    position = cc.p(200 + (k-1) * 420, 39.5),
                    textColor = ColorList.ccBlack,
                    needShadow = false,
                    needOutLine = false,
                    clickAction = function()
                    if server.ServerState ~= 1 then
                        local hintStr = server.MaintainMessage
                        if not hintStr or hintStr == "" then
                            hintStr = TR("服务器正在维护, 请稍候再试！")
                        end
                        ui.showFlashView({text = hintStr})
                        return
                    end
                    if self.mSelectCallback then
                        self.mSelectCallback(server)
                    end
                    self:removeFromParent()
                end
                })
                lvItem:addChild(lvItemButton)

                if server.ServerState ~= 1 then
                    local statusImage = cc.Sprite:create("dl_13.png")
                    statusImage:setPosition(cc.p(315, 35))
                    lvItemButton:addChild(statusImage)
                end
                local heat = self:getImageByHeat(server)
                if heat then
                    local heatSprite = cc.Sprite:create(heat)
                    heatSprite:setPosition(cc.p(30, 35))
                    lvItemButton:addChild(heatSprite)
                end

            end
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
end

if table.maxn(self.mServerInfoList) > 0 then
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(cc.size(845, 50))
    --分隔线
    local tempImage = cc.Sprite:create("dl_11.png")
    tempImage:setPosition(cc.p(422.5, 45))
    lvItem:addChild(tempImage)
    self.mListView:pushBackCustomItem(lvItem)

    local labelHistoryTitle = ui.newLabel({
    text = TR("全部服务器列表"),
    x = 845 / 2,
    y = 15,
    size = 25,
    needOutLine = true,
    color = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_ALIGN_CENTER,
    })
    lvItem:addChild(labelHistoryTitle)

    local itemCount = math.ceil(table.maxn(self.mServerInfoList) / 2)
    for i = 1, itemCount do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(845, 79))
        for k = 1, 2 do
            local index = (i-1) * 2 + k
            local server = self.mServerInfoList[index]
            if server then
                local bkgName = "dl_10.png"
                if server.ServerState ~= 1 then
                    bkgName = "dl_31.png"
                end
                local lvItemButton = ui.newButton({
                normalImage = bkgName,
                text = server.ServerName,
                fontSize = 24,
                fontName = _FONT_DEFAULT,
                position = cc.p(200 + (k-1) * 420, 39.5),
                textColor = ColorList.ccBlack,
                needShadow = false,
                needOutLine = false,
                clickAction = function()
                if server.ServerState ~= 1 then
                    local hintStr = server.MaintainMessage
                    if not hintStr or hintStr == "" then
                        hintStr = TR("服务器正在维护, 请稍候再试！")
                    end
                    ui.showFlashView({text = hintStr})
                    return
                end
                if self.mSelectCallback then
                    self.mSelectCallback(server)
                end
                self:removeFromParent()
            end
            })
            lvItem:addChild(lvItemButton)
            if server.ServerState ~= 1 then
                local statusImage = cc.Sprite:create("dl_13.png")
                statusImage:setPosition(cc.p(315, 35))
                lvItemButton:addChild(statusImage)
            end

            local heatImg = self:getImageByHeat(server)
            if heatImg then
                local heatSprite = cc.Sprite:create(heatImg)
                heatSprite:setPosition(cc.p(30, 35))
                lvItemButton:addChild(heatSprite)
            end
        end
    end
    self.mListView:pushBackCustomItem(lvItem)
end
end
end

function ServerListLayer:getImageByHeat(server)
    if server.ServerHeat == 2 then
        return "dl_15.png"
    elseif server.ServerHeat == 3 then
    return "dl_14.png"
end
end

return  ServerListLayer
