-- Enhanced Standalone Cooldown Count for WoW 1.12

local function GetFormattedTime(secs)
    if secs >= 86400 then
        return math.floor(secs / 86400 + 0.5) .. "d", math.mod(secs, 86400)
    elseif secs >= 3600 then
        return math.floor(secs / 3600 + 0.5) .. "h", math.mod(secs, 3600)
    elseif secs >= 60 then
        return math.floor(secs / 60 + 0.5) .. "m", math.mod(secs, 60)
    elseif secs >= 5.5 then
        return math.floor(secs + 0.5), secs - math.floor(secs)
    end
    return math.floor(secs + 0.5), secs - math.floor(secs)
end

local function FindButtonIcon(parent)
    if not parent then return nil end
    local name = parent:GetName()
    if name then
        return getglobal(name .. "Icon")
            or getglobal(name .. "IconTexture")
            or getglobal(name .. "_Icon")
            or getglobal(name .. "NormalTexture")
    end
    return parent.icon
end

local function Text_OnUpdate()
    local frame = this
    if not frame or not frame.text then return end

    if frame.icon and not frame.icon:IsVisible() then
        frame:Hide()
        return
    end

    if frame.timeToNextUpdate <= 0 then
        local remain = frame.duration - (GetTime() - frame.start)
        if remain > 0.25 and (not frame.icon or frame.icon:IsVisible()) then
            local label, nextStep = GetFormattedTime(remain)
            frame.text:SetText(label)
            if remain <= 5 then
                frame.text:SetTextColor(1, 0.25, 0.25)
            else
                frame.text:SetTextColor(1, 0.9, 0.2)
            end
            frame.timeToNextUpdate = (nextStep and nextStep > 0.05) and nextStep or 0.1
        else
            frame:Hide()
        end
    else
        frame.timeToNextUpdate = frame.timeToNextUpdate - (arg1 or 0)
    end
end

local function CreateCooldownCount(cooldown)
    local parent = cooldown:GetParent()
    if not parent then return nil end

    local textFrame = CreateFrame("Frame", nil, parent)
    cooldown.textFrame = textFrame

    textFrame:SetAllPoints(parent)
    textFrame:SetFrameLevel(cooldown:GetFrameLevel() + 2)

    local fs = textFrame:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, 20, "OUTLINE")
    fs:SetTextColor(1, 0.9, 0.2)
    fs:SetPoint("CENTER", textFrame, "CENTER", 0, 1)
    textFrame.text = fs

    textFrame.icon = FindButtonIcon(parent)
    textFrame:SetScript("OnUpdate", Text_OnUpdate)
    textFrame:Hide()

    return textFrame
end

local oCooldownFrame_SetTimer = CooldownFrame_SetTimer
CooldownFrame_SetTimer = function(cooldownFrame, start, duration, enable)
    if oCooldownFrame_SetTimer then
        oCooldownFrame_SetTimer(cooldownFrame, start, duration, enable)
    end

    if not cooldownFrame then return end

    if start and start > 0 and duration and duration > 3 and enable and enable > 0 then
        local countFrame = cooldownFrame.textFrame or CreateCooldownCount(cooldownFrame)
        if countFrame then
            countFrame.start = start
            countFrame.duration = duration
            countFrame.timeToNextUpdate = 0
            countFrame:Show()
        end
    elseif cooldownFrame.textFrame then
        cooldownFrame.textFrame:Hide()
    end
end