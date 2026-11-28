-- 确保兼容无 XML 定义时的隐藏 Tooltip（仅在武器附魔或无 SuperWoW 降级时使用）
local scanTip = IsBuffActiveTooltip or CreateFrame("GameTooltip", "IsBuffActiveTooltip", nil, "GameTooltipTemplate")

function IsBuffActive(buffname, unit)
    if not buffname then return nil end
    unit = unit or "player"

    local lowerUnit = string.lower(unit)

    -- 1. 主手 / 副手武器临时附魔检测（磨刀石、毒药、风怒等）
    if lowerUnit == "mainhand" or lowerUnit == "offhand" then
        local slotName = (lowerUnit == "mainhand") and "MainHandSlot" or "SecondaryHandSlot"
        local slotId = GetInventorySlotInfo(slotName)
        if not slotId then return false end

        scanTip:SetOwner(UIParent, "ANCHOR_NONE")
        scanTip:ClearLines()
        scanTip:SetInventoryItem("player", slotId)

        for i = 1, scanTip:NumLines() do
            local line = getglobal("IsBuffActiveTooltipTextLeft" .. i)
            local text = line and line:GetText()
            if text and string.find(text, buffname, 1, true) then
                return true
            end
        end
        return false
    end

    -- 2. 【SuperWoW 引擎】：零 Tooltip 开销，内存直读法术 ID 与精确名称
    if SpellInfo then
        local isNum = (type(buffname) == "number")

        -- 扫描 Buff（第 3 返回值为 spellID）
        local i = 1
        while true do
            local tex, _, spellID = UnitBuff(unit, i)
            if not tex then break end
            if spellID then
                if isNum and spellID == buffname then
                    return true, i
                elseif not isNum then
                    local name = SpellInfo(spellID)
                    if name and string.find(name, buffname, 1, true) then
                        return true, i
                    end
                end
            end
            i = i + 1
        end

        -- 扫描 Debuff（第 4 返回值为 spellID）
        i = 1
        while true do
            local tex, _, _, spellID = UnitDebuff(unit, i)
            if not tex then break end
            if spellID then
                if isNum and spellID == buffname then
                    return true, i
                elseif not isNum then
                    local name = SpellInfo(spellID)
                    if name and string.find(name, buffname, 1, true) then
                        return true, i
                    end
                end
            end
            i = i + 1
        end

        return nil
    end

    -- 3. 【兼容降级引擎】：无 SuperWoW 时自动回退原生 Tooltip 扫描
    scanTip:SetOwner(UIParent, "ANCHOR_NONE")

    local i = 1
    while UnitBuff(unit, i) do
        scanTip:ClearLines()
        scanTip:SetUnitBuff(unit, i)
        local text = IsBuffActiveTooltipTextLeft1 and IsBuffActiveTooltipTextLeft1:GetText()
        if text and string.find(text, buffname, 1, true) then
            return true, i
        end
        i = i + 1
    end

    i = 1
    while UnitDebuff(unit, i) do
        scanTip:ClearLines()
        scanTip:SetUnitDebuff(unit, i)
        local text = IsBuffActiveTooltipTextLeft1 and IsBuffActiveTooltipTextLeft1:GetText()
        if text and string.find(text, buffname, 1, true) then
            return true, i
        end
        i = i + 1
    end

    return nil
end