local function PrintMsg(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(message or "error")
    end
end

local function LoadDefaults(currentVersion)
    local ver = currentVersion or (OmniCC and OmniCC.version) or (GetAddOnMetadata and GetAddOnMetadata("!OmniCC", "Version")) or ""
    OmniCC = {
        min = 3,
        font = STANDARD_TEXT_FONT,
        size = 20,
        vlong = { r = 0.8, g = 0.8, b = 0.9, s = 0.6 },
        long = { r = 0.8, g = 0.8, b = 0.9, s = 0.8 },
        medium = { r = 1, g = 1, b = 0.4, s = 1 },
        short = { r = 1, g = 0.2, b = 0.2, s = 1.3 },
        shine = 1,
        shineScale = 3.2,
        hideModel = nil,
        version = ver,
    }
    PrintMsg("OmniCC: 默认设置已加载")
end

local function LoadVariables()
    local version = GetAddOnMetadata and GetAddOnMetadata("!OmniCC", "Version") or ""

    if not (OmniCC and OmniCC.version) then
        LoadDefaults(version)
    elseif OmniCC.version ~= version and version ~= "" then
        OmniCC.version = version
        PrintMsg("OmniCC: 已更新至 v" .. OmniCC.version)
    end

    if not OmniCCFont then
        CreateFont("OmniCCFont")
        if not OmniCCFont:SetFont(OmniCC.font or STANDARD_TEXT_FONT, OmniCC.size or 20) then
            PrintMsg("OmniCC: 保存的字体无效，已恢复默认字体")
            OmniCC.font = STANDARD_TEXT_FONT
            if not OmniCCFont:SetFont(OmniCC.font, OmniCC.size or 20) then
                OmniCC.font = "Fonts\\FRIZQT__.TTF"
            end
        end
    end
end

local function PrintCommands()
    PrintMsg("OmniCC 命令:")
    PrintMsg("/omnicc size <数值> - 设置字体大小 (默认 20)")
    PrintMsg("/omnicc min <数值> - 低于该秒数的冷却不显示数字 (默认 3)")
    PrintMsg("/omnicc model - 切换是否隐藏原版冷却阴影遮罩")
    PrintMsg("/omnicc shine - 切换冷却结束闪光")
    PrintMsg("/omnicc shinescale <数值> - 设置闪光大小 (默认 3.2)")
    PrintMsg("/omnicc color <vlong|long|medium|short> <红> <绿> <蓝> - 设置颜色 (0~1)")
    PrintMsg("/omnicc scale <vlong|long|medium|short> <数值> - 设置缩放比例")
    PrintMsg("/omnicc reset - 恢复默认设置")
end

SlashCmdList["OmniCCCOMMAND"] = function(msg)
    if not msg or msg == "" or msg == "help" or msg == "?" then
        PrintCommands()
        return
    end

    local args = {}
    for word in string.gfind(msg, "[^%s]+") do
        table.insert(args, word)
    end

    local cmd = string.lower(args[1] or "")
    if cmd == "size" then
        local val = tonumber(args[2])
        if val and val > 0 then
            OmniCC.size = val
            PrintMsg("OmniCC: 字体大小已设为 " .. val)
        else
            PrintMsg("OmniCC: 无效的字体大小")
        end
    elseif cmd == "font" and args[2] then
        if OmniCCFont and OmniCCFont:SetFont(args[2], OmniCC.size or 20) then
            OmniCC.font = args[2]
            PrintMsg("OmniCC: 字体已设为 " .. OmniCC.font)
        else
            PrintMsg("OmniCC: 字体无效，保持原设置")
        end
    elseif cmd == "min" then
        local val = tonumber(args[2])
        if val then
            OmniCC.min = val
            PrintMsg("OmniCC: 最小显示阈值设为 " .. val .. "s")
        end
    elseif cmd == "model" then
        OmniCC.hideModel = (not OmniCC.hideModel) and 1 or nil
        PrintMsg("OmniCC: " .. (OmniCC.hideModel and "已隐藏原版冷却遮罩" or "已显示原版冷却遮罩"))
    elseif cmd == "color" then
        local idx = string.lower(args[2] or "")
        local r, g, b = tonumber(args[3]), tonumber(args[4]), tonumber(args[5])
        if (idx == "vlong" or idx == "long" or idx == "medium" or idx == "short") and r and g and b then
            OmniCC[idx].r, OmniCC[idx].g, OmniCC[idx].b = r, g, b
            PrintMsg("OmniCC: 已更新 " .. idx .. " 颜色")
        end
    elseif cmd == "scale" then
        local idx = string.lower(args[2] or "")
        local s = tonumber(args[3])
        if (idx == "vlong" or idx == "long" or idx == "medium" or idx == "short") and s and s > 0 then
            OmniCC[idx].s = s
            PrintMsg("OmniCC: 已更新 " .. idx .. " 缩放为 " .. s)
        end
    elseif cmd == "shine" then
        OmniCC.shine = (not OmniCC.shine) and 1 or nil
        PrintMsg("OmniCC: " .. (OmniCC.shine and "已开启冷却结束闪光" or "已关闭冷却结束闪光"))
    elseif cmd == "shinescale" then
        local val = tonumber(args[2])
        if val and val > 0 then
            OmniCC.shineScale = val
            PrintMsg("OmniCC: 闪光大小设为 " .. val)
        end
    elseif cmd == "reset" then
        LoadDefaults()
    end
end
SLASH_OmniCCCOMMAND1 = "/omnicc"

local OmniCCMain = CreateFrame("Frame", "OmniCCMain")
OmniCCMain:RegisterEvent("ADDON_LOADED")
OmniCCMain:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == "!OmniCC" then
        this:UnregisterEvent("ADDON_LOADED")
        LoadVariables()
    end
end)