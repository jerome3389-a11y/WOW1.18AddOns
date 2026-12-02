-- 在文件顶部添加一个全局变量来存储要删除的联系人
local pendingDeleteContact = nil

local function SimpleWhisper_SendWhisper(msg, editBox)
    local _, _, name, message = string.find(msg, "^(%S+)%s+(.+)$")
    if name and message then
        SendChatMessage(message, "WHISPER", nil, name)
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[密语] 已发送给 " .. name .. ":|r " .. message)
        -- 不再在这里记录消息，统一在事件处理里记录，避免重复
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000用法: /w 玩家名 内容|r")
    end
end

SLASH_SIMPLEWHISPER1 = "/w"
SLASH_SIMPLEWHISPER2 = "/whisper"
SlashCmdList["SIMPLEWHISPER"] = SimpleWhisper_SendWhisper

-- 分类存储：SimpleWhisper_Box[sender] = { {msg=..., time=...}, ... }
SimpleWhisper_Box = SimpleWhisper_Box or {}
SimpleWhisper_Unread = SimpleWhisper_Unread or {} -- 未读消息计数

-- 创建密语盒子按钮
local boxButton = CreateFrame("Button", "SimpleWhisperBoxButton", UIParent)
boxButton:SetWidth(32)
boxButton:SetHeight(32)
boxButton:SetText("") -- 不显示文字
boxButton:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 33, 0)
boxButton:SetMovable(true)
boxButton:RegisterForDrag("LeftButton")
boxButton:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then
        boxButton:StartMoving()
    end
end)
boxButton:SetScript("OnDragStop", function(self)
    boxButton:StopMovingOrSizing()
end)

-- 鼠标悬停高亮贴图
if not boxButton.highlight then
    boxButton.highlight = boxButton:CreateTexture(nil, "HIGHLIGHT")
    boxButton.highlight:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-BlinkHilight.blp")
    boxButton.highlight:SetAllPoints(boxButton)
    boxButton.highlight:Hide()
end

boxButton:SetScript("OnEnter", function()
         GameTooltip:SetOwner(boxButton, "ANCHOR_RIGHT")
        GameTooltip:AddLine("按住Shift拖动盒子")
        GameTooltip:AddLine("/swreset 重置位置")
        GameTooltip:Show()
    if boxButton.bg then
        boxButton.bg:SetTexture(0.4, 0.25, 0.08, 1)
    end
    if boxButton.highlight then
        boxButton.highlight:Show()
    end
end)
boxButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
    if boxButton.bg then
        boxButton.bg:SetTexture(0.2, 0.13, 0.05, 0.85)
    end
    if boxButton.highlight then
        boxButton.highlight:Hide()
    end
end)

-- 聊天图标
if not boxButton.icon then
    boxButton.icon = boxButton:CreateTexture(nil, "OVERLAY", nil, 7)
    boxButton.icon:SetTexture("Interface\\AddOns\\SimpleWhisper\\sucai\\Say.blp")
    boxButton.icon:SetAllPoints(boxButton)
end

boxButton:Show()

-- 添加未读消息计数泡泡
if not boxButton.bubbleBg then
    boxButton.bubbleBg = boxButton:CreateTexture(nil, "OVERLAY")
    boxButton.bubbleBg:SetTexture("Interface\\AddOns\\SimpleWhisper\\sucai\\Aura72.tga")
    boxButton.bubbleBg:SetWidth(23)
    boxButton.bubbleBg:SetHeight(23)
    boxButton.bubbleBg:SetVertexColor(1, 0, 0, 1) -- 红色
    boxButton.bubbleBg:SetPoint("BOTTOMRIGHT", boxButton, "TOPRIGHT", 9, -10)
    boxButton.bubbleBg:Hide()
end

boxButton.bubble = boxButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
boxButton.bubble:SetPoint("CENTER", boxButton.bubbleBg, "CENTER", -1, 2)
boxButton.bubble:SetText("")
boxButton.bubble:Hide()

-- 更新未读消息计数显示
local function UpdateUnreadBubble()
    local totalUnread = 0
    for _, count in pairs(SimpleWhisper_Unread) do
        totalUnread = totalUnread + count
    end

    if totalUnread > 0 then
        if boxButton.bubbleBg then
            boxButton.bubbleBg:Show()
        end
        boxButton.bubble:SetText(totalUnread)
        boxButton.bubble:Show()
    else
        if boxButton.bubbleBg then
            boxButton.bubbleBg:Hide()
        end
        boxButton.bubble:Hide()
    end
end

-- 创建密语盒子窗口
local boxFrame = CreateFrame("Frame", "SimpleWhisperBoxFrame", UIParent)
boxFrame:SetBackdrop{
    bgFile = "Interface/Tooltips/UI-Tooltip-Background", -- 黑色半透明背景
    edgeFile = "Interface\\Buttons\\WHITE8x8", -- 纯白线条
    tile = false, edgeSize = 1,
    insets = { left = 0, right = 0, top = 0, bottom = 0 }
}
boxFrame:SetBackdropColor(0, 0, 0, 0.8) -- 黑色半透明
boxFrame:SetBackdropBorderColor(0, 0, 0, 1) -- 黑色线条
boxFrame:SetWidth(180)
boxFrame:SetHeight(280)
boxFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
boxFrame:Hide()

-- 可拖动
boxFrame:SetMovable(true)
boxFrame:EnableMouse(true)
boxFrame:RegisterForDrag("LeftButton")
boxFrame:SetScript("OnDragStart", function()
    boxFrame:StartMoving()
end)
boxFrame:SetScript("OnDragStop", function()
    boxFrame:StopMovingOrSizing()
end)

-- 关闭按钮
if not boxFrame.closeBtn then
    boxFrame.closeBtn = CreateFrame("Button", nil, boxFrame)
    boxFrame.closeBtn:SetWidth(24)
    boxFrame.closeBtn:SetHeight(24)
    boxFrame.closeBtn:SetPoint("TOPRIGHT", boxFrame, "TOPRIGHT", -4, -4)
    boxFrame.closeBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    boxFrame.closeBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    boxFrame.closeBtn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    boxFrame.closeBtn:SetScript("OnClick", function() boxFrame:Hide() end)
end

boxFrame.title = boxFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
boxFrame.title:SetPoint("TOP", 0, -10)
boxFrame.title:SetText("收到的密语")

-- 创建联系人列表框
local contactFrame = CreateFrame("Frame", "SimpleWhisperContactFrame", boxFrame)
contactFrame:SetWidth(180)
contactFrame:SetHeight(200)
contactFrame:SetBackdrop{
    bgFile = "Interface/Tooltips/UI-Tooltip-Background",
    edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 2, right = 2, top = 2, bottom = 2 }
}
contactFrame:SetBackdropColor(0.1,0.1,0.1,0)
--边框透明度设置
contactFrame:SetBackdropBorderColor(0.5, 0.5, 0.5, 0)

-- 创建滚动区域
local contactScroll = CreateFrame("ScrollFrame", "SimpleWhisperContactScroll", boxFrame, "UIPanelScrollFrameTemplate")
contactScroll:SetWidth(155)
contactScroll:SetHeight(200)
contactScroll:SetPoint("TOPLEFT", boxFrame, "TOPLEFT", 0, -40)

-- 让联系人列表成为滚动区域的内容
contactFrame:SetParent(contactScroll)
contactScroll:SetScrollChild(contactFrame)
contactFrame:SetPoint("TOPLEFT", contactScroll, "TOPLEFT", 10, 0)


-- 联系人按钮池
local contactButtons = {}

-- 计算表长度（兼容Lua 5.0）
local function tableLength(t)
    if not t then return 0 end
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count
end

-- 工具函数：标准化名字（去服务器名并转小写）
local function NormalizeName(name)
    if not name then return "" end
    name = string.gsub(name, "%-.*", "") -- 去掉服务器名
    return string.lower(name)
end

-- A28: per-contact caches. lastTimeCache maps a box key to its last
-- message time (the UpdateContactList comparator called getLastTime per
-- comparison, each doing two full pairs counts). sortedMsgsCache maps a
-- normalized sender to the time-descending message list ShowChatFor builds
-- (display takes the first 40; the per-line date parse stays). Both are
-- dropped for a contact when a message arrives for it or its history is
-- deleted.
local lastTimeCache = {}
local sortedMsgsCache = {}

-- 显示联系人聊天记录
local function ShowChatFor(sender)
    if not sender then return end
    local normSender = NormalizeName(sender)
    if SimpleWhisper_Unread and SimpleWhisper_Unread[normSender] then
        SimpleWhisper_Unread[normSender] = 0
        UpdateUnreadBubble()
    end

    local msgs = sortedMsgsCache[normSender]
    if not msgs then
        msgs = {}
        local box = SimpleWhisper_Box and SimpleWhisper_Box[normSender]
        if type(box) == "table" then
            for i = 1, tableLength(box) do
                local v = box[i]
                if v and v.msg and v.msg ~= "" then
                    table.insert(msgs, {
                        time = v.time,
                        from = v.from,
                        msg = v.msg,
                        who = sender
                    })
                end
            end
        end

        -- 按完整时间倒序排序（最新的在前）
        table.sort(msgs, function(a, b)
            return (a.time or "") > (b.time or "")
        end)
        sortedMsgsCache[normSender] = msgs
    end

    -- 只显示最近40条消息
    local maxDisplay = 40
    local lines = {}
    local lastDate = ""
    local displayedCount = 0
    
    for i = 1, tableLength(msgs) do
        if displayedCount >= maxDisplay then break end
        
        local v = msgs[i]
        local dateStr, timeStr = "", ""
        if v.time then
            _, _, dateStr, timeStr = string.find(v.time, "^(%d+%-%d+%-%d+) (%d+:%d+:%d+)$")
        end
        -- 日期变更时插入分隔
        if dateStr and dateStr ~= lastDate then
            table.insert(lines, string.format("|cffaaaaaa—— %s ——|r", dateStr))
            lastDate = dateStr
        end
        local who, color
        if v.from == "me" then
            who = "|cff00ccff我|r"
            color = "|cff80c0ff"
        else
            who = "|cffffcc00"..sender.."|r"
            color = "|cffffff80"
        end
        table.insert(lines, string.format("[%s] %s: %s%s|r", timeStr or "", who, color, v.msg))
        displayedCount = displayedCount + 1
    end

    -- 只显示在GameTooltip
    GameTooltip:SetOwner(contactFrame, "ANCHOR_TOP")
    GameTooltip:SetText(sender.."的聊天记录")
    
    -- 设置工具提示宽度，使其可以显示多列
    GameTooltip:SetMinimumWidth(500)  -- 增加宽度以容纳更多内容
    
    if tableLength(lines) > 0 then
        for i = 1, tableLength(lines) do
            GameTooltip:AddLine(lines[i], 1, 1, 1, true)  -- 最后一个参数true表示允许换行
        end
    else
        GameTooltip:AddLine("无聊天内容", 1, 1, 1, true)
    end
    
    -- 如果消息很多，添加提示
    local totalMessages = tableLength(SimpleWhisper_Box[normSender] or {})
    if totalMessages > maxDisplay then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format("|cff00ff00（显示最近%d条，共%d条）|r", maxDisplay, totalMessages), 0.5, 1, 0.5, true)
    end
    
    GameTooltip:Show()
end

-- 隐藏聊天提示
local function HideChatTooltip()
    GameTooltip:Hide()
end

local function ShowInviteMenu(origName)
  if not SimpleWhisperInviteMenu then
      SimpleWhisperInviteMenu = CreateFrame("Frame", "SimpleWhisperInviteMenu", UIParent, "UIDropDownMenuTemplate")
  end
  local menu = {
      { text = "邀请组队", func = function()
          InviteByName(origName)
          DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00已邀请 " .. origName .. " 组队。|r")
      end },
      { text = "取消", func = function() end }
  }
  -- 初始化菜单
  local function menuInit()
      for i, item in ipairs(menu) do
          local info = {}
          info.text = item.text
          info.func = item.func
          UIDropDownMenu_AddButton(info)
      end
  end
  UIDropDownMenu_Initialize(SimpleWhisperInviteMenu, menuInit, "MENU")
  ToggleDropDownMenu(1, nil, SimpleWhisperInviteMenu, "cursor", 0, 0)
end

-- 更新联系人列表
local function UpdateContactList()
    -- 清理旧按钮
    for _, btn in ipairs(contactButtons) do
        btn:Hide()
        -- 移除旧的个别清除按钮
        if btn.clearBtn then
            btn.clearBtn:Hide()
        end
    end

    local idx = 1
    local senders = {}

    -- 确保变量已初始化
    if SimpleWhisper_Box then
        local playerName = UnitName("player")
        local normMe = NormalizeName(playerName)
        for sender, msgs in pairs(SimpleWhisper_Box) do
            if NormalizeName(sender) ~= normMe then
                table.insert(senders, sender)
            end
        end
        -- 按最近消息时间排序
        table.sort(senders, function(a, b)
            local function getLastTime(sender)
                if lastTimeCache[sender] ~= nil then return lastTimeCache[sender] end
                local box = SimpleWhisper_Box[sender]
                local t = ""
                if type(box) == "table" and tableLength(box) > 0 then
                    local last = box[tableLength(box)]
                    t = (last and last.time) or ""
                end
                lastTimeCache[sender] = t
                return t
            end
            return getLastTime(b) < getLastTime(a)
        end)
    end
    
    for _, sender in ipairs(senders) do
        local normSender = NormalizeName(sender)
        local btn = contactButtons[idx]
        if not btn then
            btn = CreateFrame("Button", nil, contactFrame)
            btn:SetWidth(110)
            btn:SetHeight(18)
            btn:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            --btn往左边偏移一点
            btn:SetPoint("LEFT", contactFrame, "LEFT", -5, 0)
            
            if not btn.text then
                btn.text = btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
                btn.text:SetPoint("LEFT", btn, "LEFT", 5, 0)
                btn.text:SetJustifyH("LEFT")
                btn.text:SetWidth(110)
            end
            
            if not btn.unread then
                btn.unread = btn:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                btn.unread:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                btn.unread:SetTextColor(1, 0.2, 0.2)
            end
            
            -- 添加删除按钮
            if not btn.clearBtn then
                btn.clearBtn = CreateFrame("Button", nil, btn)
                btn.clearBtn:SetWidth(20)
                btn.clearBtn:SetHeight(20)
                btn.clearBtn:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
                btn.clearBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
                btn.clearBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
                btn.clearBtn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
                -- 修改删除按钮的点击事件
btn.clearBtn:SetScript("OnClick", function()
    local senderName = btn.text and btn.text:GetText() or ""
    if senderName ~= "" then
        pendingDeleteContact = senderName  -- 存储到全局变量
        StaticPopup_Show("SIMPLEWHISPER_CONFIRM_CLEAR", senderName)
    end
end)
                -- 添加悬停提示
                btn.clearBtn:SetScript("OnEnter", function()
                    GameTooltip:SetOwner(btn.clearBtn, "ANCHOR_RIGHT")
                    GameTooltip:AddLine("删除此联系人的聊天记录")
                    GameTooltip:Show()
                end)
                btn.clearBtn:SetScript("OnLeave", function()
                    GameTooltip:Hide()
                end)
            end

            contactButtons[idx] = btn
        end
        
        btn.text:SetText(sender)
        
        -- 显示未读计数
        local unread = (SimpleWhisper_Unread and SimpleWhisper_Unread[normSender]) or 0
        if unread > 0 then
            btn.unread:SetText("("..unread..")")
            btn.unread:Show()
            btn.text:SetTextColor(1, 1, 0.5)  -- 高亮未读联系人
        else
            btn.unread:Hide()
            btn.text:SetTextColor(1, 0.82, 0)  -- 普通颜色
        end
        btn.unread:ClearAllPoints()
        btn.unread:SetPoint("LEFT", btn, "LEFT", -10, 0)
        btn:SetPoint("TOPLEFT", contactFrame, "TOPLEFT", 20, -5 - (idx-1)*20)
        btn:Show()
        btn.sender = normSender

        -- 显示删除按钮
        if btn.clearBtn then
            btn.clearBtn:Show()
        end


        btn:SetScript("OnMouseUp", function()
    local origName = btn.text and btn.text:GetText() or ""
    -- 获取点击类型
    local button = arg1 or "LeftButton"
    if button == "RightButton" and origName ~= "" then
        ShowInviteMenu(origName)
    elseif button == "LeftButton" and origName ~= "" then
        if ChatFrameEditBox then
            ChatFrameEditBox:SetText("/w " .. origName .. " ")
            ChatFrameEditBox:Show()
            ChatFrameEditBox:SetFocus()
            ChatFrameEditBox:HighlightText()
        elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox then
            DEFAULT_CHAT_FRAME.editBox:SetText("/w " .. origName .. " ")
            DEFAULT_CHAT_FRAME.editBox:Show()
            DEFAULT_CHAT_FRAME.editBox:SetFocus()
            DEFAULT_CHAT_FRAME.editBox:HighlightText()
        end
    end
end)
        
        btn:SetScript("OnEnter", function()
            ShowChatFor(normSender)
        end)
        btn:SetScript("OnLeave", HideChatTooltip)

        idx = idx + 1
    end
    -- 每个按钮高度约20，最小高度200
    local totalHeight = math.max(200, (idx - 1) * 20)
    contactFrame:SetHeight(totalHeight)
end

-- 打开盒子时刷新联系人列表
boxButton:SetScript("OnClick", function()
    UpdateContactList()
    boxFrame:Show()
end)

-- 处理密语事件
local function SimpleWhisper_OnEvent()
    if event == "CHAT_MSG_WHISPER" then
        local msg = arg1
        local sender = arg2
        -- 统一标准化
        sender = NormalizeName(sender)
        -- 确保变量已初始化
        SimpleWhisper_Box = SimpleWhisper_Box or {}
        SimpleWhisper_Unread = SimpleWhisper_Unread or {}

        if not SimpleWhisper_Box[sender] then
            SimpleWhisper_Box[sender] = {}
        end
        -- 只记录了别人发给你的消息（from=other），没有记录你发给别人的（from=me）
        table.insert(SimpleWhisper_Box[sender], {
            msg = msg,
            time = date("%Y-%m-%d %H:%M:%S"), -- 年月日时分秒
            from = "other",
            to = UnitName("player")
        })

        -- A28: the new message invalidates this contact's caches.
        lastTimeCache[sender] = nil
        sortedMsgsCache[sender] = nil

        -- 新消息播放提示音
        PlaySoundFile("Interface\\AddOns\\SimpleWhisper\\sucai\\Notify.ogg")

        -- 更新未读计数
        SimpleWhisper_Unread[sender] = (SimpleWhisper_Unread[sender] or 0) + 1
        UpdateUnreadBubble()

        if boxFrame:IsShown() then
            UpdateContactList()
        end
    elseif event == "CHAT_MSG_WHISPER_INFORM" then
        local msg = arg1
        local target = arg2
        local normTarget = NormalizeName(target)
        SimpleWhisper_Box = SimpleWhisper_Box or {}
        
        -- 排除自己发给自己的情况
        local playerName = UnitName("player")
        local normMe = NormalizeName(playerName)
        if normTarget ~= normMe then
            -- 确保目标联系人记录存在
            if not SimpleWhisper_Box[normTarget] then
                SimpleWhisper_Box[normTarget] = {}
            end
            
            -- 只记录到目标联系人名下（from=me，to=对方）
            table.insert(SimpleWhisper_Box[normTarget], {
                msg = msg,
                time = date("%Y-%m-%d %H:%M:%S"),
                from = "me",
                to = target
            })

            -- A28: the new message invalidates this contact's caches.
            lastTimeCache[normTarget] = nil
            sortedMsgsCache[normTarget] = nil
            
            -- 如果窗口打开，刷新联系人列表
            if boxFrame:IsShown() then
                UpdateContactList()
            end
        end
    elseif event == "ADDON_LOADED" and arg1 == "SimpleWhisper" then
        -- 确保变量在加载时初始化
        SimpleWhisper_Box = SimpleWhisper_Box or {}
        SimpleWhisper_Unread = SimpleWhisper_Unread or {}
        UpdateUnreadBubble()
    end
end

-- 注册事件
local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_WHISPER")
f:RegisterEvent("CHAT_MSG_WHISPER_INFORM") -- 新增：注册自己发出的密语事件
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", SimpleWhisper_OnEvent)

-- 创建清除确认对话框
StaticPopupDialogs["SIMPLEWHISPER_CONFIRM_CLEAR"] = {
    text = "确定要清除与 %s 的聊天记录吗？",
    button1 = "确定", 
    button2 = "取消",
    OnAccept = function()
        -- 直接使用全局变量
        local targetName = pendingDeleteContact
        if not targetName or targetName == "" then
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[SimpleWhisper] 错误：未指定要删除的联系人。|r")
            return
        end
        
        local found = false
        local normTarget = NormalizeName(targetName)
        
        -- 删除聊天记录
        for k in pairs(SimpleWhisper_Box) do
            if NormalizeName(k) == normTarget then
                SimpleWhisper_Box[k] = nil
                -- A28: the deleted contact's caches go with its history.
                lastTimeCache[k] = nil
                sortedMsgsCache[NormalizeName(k)] = nil
                found = true
                break
            end
        end
        
        -- 删除未读计数
        for k in pairs(SimpleWhisper_Unread) do
            if NormalizeName(k) == normTarget then
                SimpleWhisper_Unread[k] = nil
                break
            end
        end
        
        -- 清空全局变量
        pendingDeleteContact = nil
        
        -- 更新界面
        UpdateContactList()
        HideChatTooltip()
        UpdateUnreadBubble()
        
        if found then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[SimpleWhisper] 已清除与 " .. targetName .. " 的聊天记录。|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[SimpleWhisper] 未找到 " .. targetName .. " 的聊天记录。|r")
        end
    end,
    OnCancel = function()
        -- 取消时也清空全局变量
        pendingDeleteContact = nil
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true
}

-- 创建清除全部内容的弹窗
StaticPopupDialogs["SIMPLEWHISPER_CONFIRM_CLEAR_ALL"] = {
    text = "确定要清除所有聊天记录吗？",
    button1 = "确定",
    button2 = "取消",
    OnAccept = function()
        SimpleWhisper_Box = {}
        SimpleWhisper_Unread = {}
        UpdateContactList()
        HideChatTooltip()
        UpdateUnreadBubble()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true
}

-- 在盒子窗口添加“清除所有”按钮
if not boxFrame.clearAllBtn then
    boxFrame.clearAllBtn = CreateFrame("Button", nil, boxFrame, "UIPanelButtonTemplate")
    boxFrame.clearAllBtn:SetWidth(80)
    boxFrame.clearAllBtn:SetHeight(22)
    boxFrame.clearAllBtn:SetText("清除所有")
    boxFrame.clearAllBtn:SetPoint("BOTTOM", boxFrame, "BOTTOM", 0, 10)
    boxFrame.clearAllBtn:SetScript("OnClick", function()
        StaticPopup_Show("SIMPLEWHISPER_CONFIRM_CLEAR_ALL")
    end)
end

-- 初始化未读气泡
UpdateUnreadBubble()

SLASH_SIMPLEWHISHPRESET1 = "/swreset"
SlashCmdList["SIMPLEWHISHPRESET"] = function()
    boxButton:ClearAllPoints()
    boxButton:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 33, 0)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[SimpleWhisper] 密语盒子已复位。|r")
end