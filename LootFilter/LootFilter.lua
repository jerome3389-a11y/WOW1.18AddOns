LootFilter = {}
DQB = DQB or {}

LotFilter_Options = LotFilter_Options or {
    ["自动丢弃开关"] = false,
    ["自动丢灰装"]   = false,
}

local slashCmdLoaded = false
local lookupCache = {} -- 哈希缓存表，避免高频遍历数组和正则匹配
local LotFilter_GreyCache = {} -- A34: itemID -> true/false，只存 GetItemInfo 返回了品质的结果

-- 同步 DQB 数组到哈希缓存表（O(1) 极速查询）
local function RebuildCache()
    lookupCache = {}
    for _, v in ipairs(DQB) do
        lookupCache[v] = true
    end
end

LootFilter.setTitle = function()
    if LootFilterFrameTitleText then
        LootFilterFrameTitleText:SetText("拾取过滤 (强化版)")
    end
    table.insert(UISpecialFrames, "LootFilterOptions")
end

LootFilter.getNamesDelete = function()
    local result = ""
    for i = 1, table.getn(DQB) do
        result = result .. DQB[i] .. "\n"
    end
    this:SetText(result)
end

function LotFilter_Say(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cFFFF8000[自动丢弃] |cFFFFFFFF" .. tostring(text))
end

-- 提取标准键值："物品名|物品ID"
function getItemLink(itemlink)
    if type(itemlink) ~= "string" then return nil end
    local _, _, itemID, _, _, _, name = string.find(itemlink, "|Hitem:(%d+):(%d+):(%d+):(%d+)|h%[(.-)%]|h")
    if not itemID then return nil end
    return tostring(name or "") .. "|" .. tostring(tonumber(itemID))
end

-- 判断物品是否命中丢弃规则（黑名单列表 或 灰色品质）
function itemIsInList(itemLink)
    if not itemLink then return false end
    local key = getItemLink(itemLink)
    if key and lookupCache[key] then
        return true
    end

    -- SuperWoW / 1.12 原生 GetItemInfo 品质检测（0 = 灰色粗糙物品）
    if LotFilter_Options["自动丢灰装"] then
        local _, _, itemID = string.find(itemLink, "item:(%d+)")
        if itemID then
            -- A34: 品质是物品 ID 的固有属性，永不过期；GetItemInfo 返回
            -- nil（客户端物品库未缓存）时不存，避免把真灰装永久漏判。
            local id = tonumber(itemID)
            local isGrey = LotFilter_GreyCache[id]
            if isGrey == nil then
                local _, _, quality = GetItemInfo(id)
                if quality ~= nil then
                    isGrey = (quality == 0)
                    LotFilter_GreyCache[id] = isGrey
                end
            end
            if isGrey then
                return true
            end
        end
    end

    return false
end

-- 核心清理函数：扫描背包并销毁命中物品
function LoTF()
    -- 安全保护：如果玩家鼠标正抓着物品，绝不执行丢弃，防止误删鼠标物品
    if CursorHasItem() then return end

    for bag = 0, 4 do
        local numSlots = GetContainerNumSlots(bag)
        if numSlots and numSlots > 0 then
            for slot = 1, numSlots do
                local _, _, locked = GetContainerItemInfo(bag, slot)
                if not locked then
                    local itemlink = GetContainerItemLink(bag, slot)
                    if itemlink and itemIsInList(itemlink) then
                        PickupContainerItem(bag, slot)
                        if CursorHasItem() then
                            DeleteCursorItem()
                            LotFilter_Say("|cFF00FF00" .. itemlink .. "|cFFFFFFFF --- 已销毁")
                        end
                    end
                end
            end
        end
    end
end

-- 添加物品（兼容原版背包第一格(0,1)操作，也支持直接传入物品链接）
function LotFilter_AddItem(directLink)
    if type(directLink) == "string" and string.find(directLink, "|Hitem:") then
        local key = getItemLink(directLink)
        if not key then return end
        if lookupCache[key] then
            LotFilter_Say("|cFF00FF00" .. directLink .. "|cFFFFFFFF 已存在于列表.")
        else
            table.insert(DQB, key)
            lookupCache[key] = true
            LotFilter_Say("添加 |cFF00FF00" .. directLink .. "|cFFFFFFFF 到列表.")
        end
        return
    end

    -- 兼容原版 UI 按钮逻辑（读取背包 0,1 格）
    if CursorHasItem() then
        PickupContainerItem(0, 1)
        LotFilter_Say("请再次点击，进行下一步加入列表")
    else
        local itemlink = GetContainerItemLink(0, 1)
        if itemlink then
            local key = getItemLink(itemlink)
            if key and lookupCache[key] then
                LotFilter_Say("|cFF00FF00" .. itemlink .. "|cFFFFFFFF 已存在于列表.")
            elseif key then
                table.insert(DQB, key)
                lookupCache[key] = true
                LotFilter_Say("添加 |cFF00FF00" .. itemlink .. "|cFFFFFFFF 到列表.")
            end
        else
            LotFilter_Say("背包第一格为空，请放入物品或输入 /lootfilter add [物品链接]")
        end
    end
end

function LotFilter_remove(directLink)
    if type(directLink) == "string" and string.find(directLink, "|Hitem:") then
        itemListremove(directLink)
        return
    end

    if CursorHasItem() then
        PickupContainerItem(0, 1)
        LotFilter_Say("请再次点击，进行下一步从列表移除")
    else
        local itemlink = GetContainerItemLink(0, 1)
        if itemlink then
            itemListremove(itemlink)
        end
    end
end

function itemListremove(itemLink)
    local targetKey = getItemLink(itemLink)
    if not targetKey then return end
    for i = table.getn(DQB), 1, -1 do
        if DQB[i] == targetKey then
            table.remove(DQB, i)
            lookupCache[targetKey] = nil
            LotFilter_Say("从列表移除 |cFF00FF00" .. itemLink .. "|cFFFFFFFF .")
        end
    end
end

function LotFilter_ClearDeletionList()
    DQB = {}
    lookupCache = {}
    LotFilter_Say("过滤列表已清空.")
end

function LotFilter_ToggleStatus()
    LotFilter_Options["自动丢弃开关"] = not LotFilter_Options["自动丢弃开关"]
    if LotFilter_Options["自动丢弃开关"] then
        LotFilter_Say("自动丢弃开关: |cFF00FF00已开启|r")
        LoTF() -- 开启瞬间立即清理一次当前背包
    else
        LotFilter_Say("自动丢弃开关: |cFFFF0000已关闭|r")
    end
    updateUi()
end

function updateUi()
    if not btnStatus then return end
    if LotFilter_Options["自动丢弃开关"] then
        btnStatus:SetText("自动--已开")
    else
        btnStatus:SetText("自动--已关")
    end
end

-- 增强斜杠命令：支持直接 Shift+点击 物品链接添加/删除，以及一键灰装开关
SLASH_LOOTFILTER1 = "/lootfilter"
SLASH_LOOTFILTER2 = "/lf"

local function HandleSlashCmd(msg)
    msg = msg or ""
    if msg == "" then
        if LootFilterOptions then LootFilterOptions:Show() end
    elseif string.find(msg, "^add%s+") then
        local link = string.gsub(msg, "^add%s+", "")
        LotFilter_AddItem(link)
    elseif string.find(msg, "^del%s+") then
        local link = string.gsub(msg, "^del%s+", "")
        LotFilter_remove(link)
    elseif msg == "gray" then
        LotFilter_Options["自动丢灰装"] = not LotFilter_Options["自动丢灰装"]
        LotFilter_Say("自动丢弃灰色品质垃圾: " .. (LotFilter_Options["自动丢灰装"] and "|cFF00FF00已开启|r" or "|cFFFF0000已关闭|r"))
        if LotFilter_Options["自动丢灰装"] and LotFilter_Options["自动丢弃开关"] then
            LoTF()
        end
    elseif msg == "run" then
        LoTF()
    else
        LotFilter_Say("命令说明: /lf 打开界面 | /lf add [物品链接] 添加 | /lf del [物品链接] 移除 | /lf gray 切换自动丢灰装 | /lf run 立即清理")
    end
end

function LotFilter_OnEvent(frame, event)
    if event == "ADDON_LOADED" and not slashCmdLoaded then
        slashCmdLoaded = true
        RebuildCache()
        if LootFilterFrame then
            LootFilterFrame:RegisterForDrag("LeftButton")
        end
        SlashCmdList["LOOTFILTER"] = HandleSlashCmd
        updateUi()
        LotFilter_Say("强化版已加载! 输入 /lf 打开界面或查看命令.")

    -- 拾取窗口打开瞬间：如果开启了自动丢弃，优先把拾取列表里的黑名单垃圾捡进包并秒删，防止尸体被垃圾占满
    elseif event == "LOOT_OPENED" and LotFilter_Options["自动丢弃开关"] then
        local numLoot = GetNumLootItems()
        for slot = 1, numLoot do
            if LootSlotIsItem(slot) then
                local link = GetLootSlotLink(slot)
                if link and itemIsInList(link) then
                    LootSlot(slot)
                end
            end
        end
        LoTF()

    elseif event == "LOOT_CLOSED" and LotFilter_Options["自动丢弃开关"] then
        LoTF()

    end
end

function LotFilter_Popup(question, onAccept)
    StaticPopupDialogs["LotFilter_QUESTION"] = {
        text = question,
        button1 = YES,
        button2 = NO,
        OnAccept = onAccept,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
        showAlert = 1
    }
    StaticPopup_Show("LotFilter_QUESTION")
end

LootFilter.OnLoad = function()
    this:RegisterEvent("ADDON_LOADED")
    this:RegisterEvent("LOOT_OPENED")
    this:RegisterEvent("LOOT_CLOSED")
end