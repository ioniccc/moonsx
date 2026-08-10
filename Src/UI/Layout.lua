-- VBox 垂直布局器：替代手算 y 坐标的绝对定位。
-- local box = UI.VBox(page, { x=16, y=-12, gap=8 }) 后 box:Add(widget[, height]) 依次排布。
moonsx.UI = moonsx.UI or {}
local UI = moonsx.UI

function UI.VBox(parent, opts)
    opts = opts or {}
    local box = {
        _parent = parent,
        _x = opts.x or 0,
        _cursor = opts.y or 0,
        _gap = opts.gap or 8,
    }

    -- 按声明高度排布；height 缺省取控件 GetHeight，再缺省 30
    function box:Add(widget, height)
        height = height or (widget.GetHeight and widget:GetHeight()) or 30
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", self._parent, "TOPLEFT", self._x, self._cursor)
        self._cursor = self._cursor - height - self._gap
        return widget
    end

    -- 额外留白
    function box:Gap(pixels)
        self._cursor = self._cursor - (pixels or self._gap)
    end

    -- 当前游标（供测试与特殊定位）
    function box:Cursor()
        return self._cursor
    end

    return box
end
