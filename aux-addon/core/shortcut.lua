module 'aux.core.shortcut'

local T = require 'T'
local aux = require 'aux'
local info = require 'aux.util.info'

do
    local orig = SetItemRef
    _G.SetItemRef = T.vararg-function(arg)
        if arg[3] ~= 'RightButton' or not aux.index(aux.get_tab(), 'CLICK_LINK') or not strfind(arg[1], '^item:%d+') then
            local tmp = T.list(orig(unpack(arg)))
            -- extend the item-ref tooltip with aux info (moved here from tooltip.lua;
            -- SetItemRef is now hooked in this one place only)
            if not IsShiftKeyDown() and not IsControlKeyDown() then
                local name, _, quality = GetItemInfo(arg[1])
                if name then
                    local color_code = aux.select(4, GetItemQualityColor(quality))
                    local link = color_code ..  '|H' .. arg[1] .. '|h[' .. name .. ']|h' .. FONT_COLOR_CODE_CLOSE
                    require('aux.core.tooltip').extend_tooltip(ItemRefTooltip, link, 1)
                end
            end
            return T.unpack(tmp)
        end
        local item_info = info.item(tonumber(aux.select(3, strfind(arg[1], '^item:(%d+)'))))
        if item_info then
            return aux.get_tab().CLICK_LINK(item_info)
        end
        return orig(unpack(arg))
    end
end

do
    local orig = UseContainerItem
    _G.UseContainerItem = T.vararg-function(arg)
        if aux.modified() or not aux.get_tab() then
            return orig(unpack(arg))
        end
        local item_info = info.container_item(arg[1], arg[2])
        if item_info and aux.get_tab().USE_ITEM then
            aux.get_tab().USE_ITEM(item_info)
        else
            return orig(unpack(arg))
        end
    end
end