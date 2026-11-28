local function GetFormattedTime(secs)
    if not OmniCC then
        return tostring(math.floor(secs + 0.5)), 1, 1, 0.9, 0.2, secs - math.floor(secs)
    end
    if secs > 86400 then
        return math.ceil(secs / 86400) .. "d", OmniCC.vlong.s, OmniCC.vlong.r, OmniCC.vlong.g, OmniCC.vlong.b, math.mod(secs, 86400)
    elseif secs > 3600 then
        return math.ceil(secs / 3600) .. "h", OmniCC.vlong.s, OmniCC.vlong.r, OmniCC.vlong.g, OmniCC.vlong.b, math.mod(secs, 3600)
    elseif secs > 60 then
        return math.ceil(secs / 60) .. "m", OmniCC.long.s, OmniCC.long.r, OmniCC.long.g, OmniCC.long.b, math.mod(secs, 60)
    elseif secs >= 5.5 then
        return math.floor(secs + 0.5), OmniCC.medium.s, OmniCC.medium.r, OmniCC.medium.g, OmniCC.medium.b, secs - math.floor(secs)
    end
    return math.floor(secs + 0.5), OmniCC.short.s, OmniCC.short.r, OmniCC.short.g, OmniCC.short.b, secs - math.floor(secs)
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

local function CreateCooldownCount(cooldown)
    local parent = cooldown and cooldown:GetParent()
    if not parent then return nil end
    local icon = FindButtonIcon(parent)
    if not icon then return nil end

    local textFrame = CreateFrame("Frame", nil, parent)
    textFrame:SetAllPoints(parent)
    textFrame:SetFrameLevel(cooldown:GetFrameLevel() + 2)
    cooldown.textFrame = textFrame

    local fs = textFrame:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("CENTER", textFrame, "CENTER", 0, 1)
    textFrame.text = fs
    textFrame.icon = icon
    textFrame.lastLabel = nil
    textFrame.lastSize = nil
    textFrame:SetAlpha(parent:GetAlpha() or 1)
    textFrame:Hide()

    textFrame:SetScript("OnUpdate", OmniCC_OnUpdate)
    return textFrame
end

local function Shine_Update()
    local frame = this
    local shine = frame and frame.shine
    if not shine then return end

    local alpha = shine:GetAlpha() * 0.94
    if alpha < 0.08 then
        frame:Hide()
        return
    end

    local scale = (OmniCC and OmniCC.shineScale) or 3.2
    shine:SetAlpha(alpha)
    shine:SetHeight(alpha * frame:GetHeight() * scale)
    shine:SetWidth(alpha * frame:GetWidth() * scale)
end

local function CreateShineFrame(parent)
    local shineFrame = CreateFrame("Frame", nil, parent)
    shineFrame:SetAllPoints(parent)

    local shine = shineFrame:CreateTexture(nil, "OVERLAY")
    shine:SetTexture("Interface\\Cooldown\\star4")
    shine:SetPoint("CENTER", shineFrame, "CENTER")
    shine:SetBlendMode("ADD")
    shineFrame.shine = shine

    shineFrame:Hide()
    shineFrame:SetScript("OnUpdate", Shine_Update)
    shineFrame:SetAlpha(parent:GetAlpha() or 1)
    return shineFrame
end

local function StartToShine(textFrame)
    if not OmniCC or not OmniCC.shine then return end
    local parent = textFrame:GetParent()
    if not parent then return end

    local shineFrame = textFrame.shine or CreateShineFrame(parent)
    local scale = OmniCC.shineScale or 3.2
    shineFrame.shine:SetAlpha(parent:GetAlpha() or 1)
    shineFrame.shine:SetHeight(shineFrame:GetHeight() * scale)
    shineFrame.shine:SetWidth(shineFrame:GetWidth() * scale)
    shineFrame:Show()
end

function OmniCC_OnUpdate()
    local frame = this
    if not frame or not frame.text then return end

    if frame.icon and not frame.icon:IsVisible() then
        frame:Hide()
        return
    end

    if frame.timeToNextUpdate <= 0 then
        local remain = frame.duration - (GetTime() - frame.start)
        if remain > 0.25 and (not frame.icon or frame.icon:IsVisible()) then
            local label, scale, r, g, b, nextStep = GetFormattedTime(remain)
            local fontPath = (OmniCC and OmniCC.font) or STANDARD_TEXT_FONT
            local fontSize = ((OmniCC and OmniCC.size) or 20) * (scale or 1)

            if label ~= frame.lastLabel or fontSize ~= frame.lastSize then
                frame.text:SetFont(fontPath, fontSize, "OUTLINE")
                frame.text:SetText(label)
                frame.text:SetTextColor(r or 1, g or 1, b or 0.4)
                frame.lastLabel = label
                frame.lastSize = fontSize
            end
            frame.timeToNextUpdate = (nextStep and nextStep > 0.05) and nextStep or 0.1
        else
            if frame.icon and frame.icon:IsVisible() then
                StartToShine(frame)
            end
            frame:Hide()
        end
    else
        frame.timeToNextUpdate = frame.timeToNextUpdate - (arg1 or 0)
    end
end

local oCooldownFrame_SetTimer = CooldownFrame_SetTimer
CooldownFrame_SetTimer = function(cooldownFrame, start, duration, enable)
    if not cooldownFrame then return end

    if not (OmniCC and OmniCC.hideModel) then
        if oCooldownFrame_SetTimer then
            oCooldownFrame_SetTimer(cooldownFrame, start, duration, enable)
        end
    else
        cooldownFrame:Hide()
    end

    local minDur = (OmniCC and OmniCC.min) or 3
    if start and start > 0 and duration and duration > minDur and enable and enable > 0 then
        local countFrame = cooldownFrame.textFrame or CreateCooldownCount(cooldownFrame)
        if countFrame then
            countFrame.start = start
            countFrame.duration = duration
            countFrame.lastLabel = nil
            countFrame.lastSize = nil
            countFrame.timeToNextUpdate = 0
            countFrame:Show()
        end
    elseif cooldownFrame.textFrame then
        cooldownFrame.textFrame:Hide()
    end
end