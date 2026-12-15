--[[
文件名：NewListView
描述：
创建人：黄涛（大）
创建时间：2016.02.25
-- ]]
local NewListView = class("newListView", function()
return cc.Layer:create()
end)


function NewListView:ctor(parmas)
    self.config = {}
    self.config._totalItemNum = parmas.totalItemNum
    self.config._itemContentCallback = parmas.itemContentCallback
    self.config.eachItemWidth = parmas.itemWidth
    self.config._unlockItemNum = parmas.unlockItemNum
    self.config._currentIndex = parmas.currentIndex
    self.config._alignCallback = parmas.alignCallback
    self._curPosition = 0
    self.config.posZ = 100


    self._itemNodes = {}
    self:createUi()
end

function NewListView:createUi()

    self._curPosition = (2 - self.config._currentIndex) * self.config.eachItemWidth

    for i = 1, self.config._totalItemNum do
        local itemNode = cc.Node:create()
        self:addChild(itemNode)
        local posx, posy, posz = self:getItemPosition(i)
        itemNode:setPosition3D(cc.vec3(posx, posy, posz))


        -- 记录node
        self._itemNodes[i] = itemNode

        if i > (self.config._currentIndex + 2) or i <  (self.config._currentIndex - 2)then
            self._itemNodes[i]:setVisible(false)
        end
        self.config._itemContentCallback(itemNode, i)
    end

    self.config._alignCallback(self.config._currentIndex,self._itemNodes[self.config._currentIndex])
end

-- 设置当前位置偏移量
function NewListView:setRadiansOffset(position)

    self._curPosition = self._curPosition - position

    self:updateAllItemPosition()
end


function NewListView:getItemPosition(index)

    local posx = (index - 1) * self.config.eachItemWidth + self._curPosition

    local posy = 0

    local juli =  math.abs(posx - self.config.eachItemWidth)
    local posz = self.config.posZ - 150 * juli / self.config.eachItemWidth

    return posx, posy, posz
end

function NewListView:updateAllItemPosition()
    for i = 1, self.config._totalItemNum do
        local posx, posy, posz = self:getItemPosition(i)
        local itemNode = self._itemNodes[i]
        itemNode:setPosition3D(cc.vec3(posx, posy, posz))

    end
end

function NewListView:moveToPreviousItem()

    local newItemIndex = self:getPreviousItemIndex( self.config._currentIndex)

    -- action
    self:moveToIndexItem(newItemIndex, true)
end

function NewListView:moveToNextItem()

    local newItemIndex = self:getNextItemIndex(self.config._currentIndex)


    -- action
    self:moveToIndexItem(newItemIndex, true)
end


function NewListView:getPreviousItemIndex(index)
    index = index - 1

    if index < 1 then index = 1 end

        return index
    end



    function NewListView:getNextItemIndex(index)
        index = index + 1

        if index >= self.config._totalItemNum then index = self.config._totalItemNum end

            return index
        end

        function NewListView:moveToIndexItem(index, withAnimation)


            local currentPosition = self:getItemPosition(index)


            local diffPosi = self.config.eachItemWidth - currentPosition



            diffPosi = (diffPosi) / 15

            if withAnimation == false or diffPosi == 0 then
                self:updateAllItemPosition()
                return
            end

            local diffTime = 0.2 / 15 --动画时间
            local actionArray = {}

            local function udpateItemOffset()
            self._curPosition = self._curPosition + diffPosi
            self:updateAllItemPosition()
        end

        for i = 1, 15 do
            table.insert(actionArray, cc.DelayTime:create(diffTime))
            table.insert(actionArray, cc.CallFunc:create(udpateItemOffset))
        end
        table.insert(actionArray, cc.CallFunc:create(function()
        self.config._currentIndex = index
        for i = self.config._currentIndex - 2,self.config._currentIndex + 2 do
            if self._itemNodes[i] then
                self._itemNodes[i]:setVisible(true)
            end
        end
        if self._itemNodes[self.config._currentIndex - 3] then
            self._itemNodes[self.config._currentIndex - 3]:setVisible(false)
        end
        if self._itemNodes[self.config._currentIndex + 3] then
            self._itemNodes[self.config._currentIndex + 3]:setVisible(false)
        end

        self.config._alignCallback(self.config._currentIndex,self._itemNodes[self.config._currentIndex])
    end))

    self:runAction(cc.Sequence:create(actionArray))

end


function NewListView:alignTheLayer()

    self:moveToIndexItem(self.config._currentIndex, true)
end

function NewListView:refreshItem(Index)
    local index = Index or self.config._currentIndex
    self._itemNodes[index]:removeAllChildren()
    self.config._itemContentCallback(self._itemNodes[index], index)
    self.config._alignCallback(self.config._currentIndex,self._itemNodes[self.config._currentIndex])
end


return NewListView
