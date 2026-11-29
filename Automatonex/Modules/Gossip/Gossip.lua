assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_Gossip")
local GossipData = {}
local QuestData = {}

----------------------------------
--      Module Declaration      --
----------------------------------

Automaton_Gossip = Automaton:NewModule("Gossip")
Automaton_Gossip.modulename = L["Gossip"]
Automaton_Gossip.moduledesc = L["Automatically complete quests and skip gossip text"]
Automaton_Gossip.options = {}

------------------------------
--      Initialization      --
------------------------------

function Automaton_Gossip:OnInitialize()
    GossipData = Automaton_Gossip:GetGossipData()
    QuestData = Automaton_Gossip:GetQuestData()

    self:RegisterOptions(self.options)
end

function Automaton_Gossip:OnEnable()
    self:RegisterEvent("GOSSIP_SHOW")
    self:RegisterEvent("QUEST_PROGRESS")
    self:RegisterEvent("QUEST_COMPLETE")
    self:RegisterEvent("QUEST_DETAIL")
end

function Automaton_Gossip:OnDisable()
    self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_Gossip:GOSSIP_SHOW()
    -- 检查是否按下 Shift 或 Ctrl 键
    if not (IsShiftKeyDown() or IsControlKeyDown()) then return end
    
    local g = self:ProcessGossip(GetGossipOptions())

    if table.getn(g) > 1 then
        self:Debug("Too many gossips to pick from, doing nothing.")
        return
    elseif table.getn(g) == 1 then
        local z,_ = GetGossipAvailableQuests()
        local x,_ = GetGossipActiveQuests()
        
        if (x or z) and not (g[1][2] == "gossip") then
            self:Debug("Not AutoGossiping because there's an available or active quest.")
        else
            self:Debug(g[1][1])
            SelectGossipOption(g[1][3])
            return
        end
    end

    if self:CheckQuests(self:ProcessQuests(GetGossipActiveQuests()), SelectGossipActiveQuest) then
        return
    end
    if self:CheckQuests(self:ProcessQuests(GetGossipAvailableQuests()), SelectGossipAvailableQuest) then
        return
    end
end

function Automaton_Gossip:QUEST_DETAIL()
    local q = GetTitleText()
    if QuestData[q] then
        self:Debug("AutoAccepting "..q..".")
        AcceptQuest()
    end
end

function Automaton_Gossip:QUEST_PROGRESS()
    local q = GetTitleText()
    if strfind(q,"Additional Runecloth") then
        q = "Additional Runecloth"
    elseif strfind(q,"更多的符文布") or strfind(q,"额外符文布：") or strfind(q,"额外的符文布：") then
        q = "更多的符文布"
    elseif strfind(q,"The Long Night Is Not Over") then
        q = "The Long Night Is Not Over"
    elseif strfind(q,"长夜将至") then
        q = "长夜将至"
    elseif strfind(q,"Zanza's Potent Potables") then
        q = "Zanza's Potent Potables"
    elseif strfind(q,"赞扎的饮料") then
        q = "赞扎的饮料"
    end
    if QuestData[q] and IsQuestCompletable() then
        self:Debug("AutoCompleting "..q..".")
        CompleteQuest()
    end
end

function Automaton_Gossip:QUEST_COMPLETE()
    local q = GetTitleText()
    if strfind(q,"Additional Runecloth") then
        q = "Additional Runecloth"
    elseif strfind(q,"更多的符文布") or strfind(q,"额外符文布：") or strfind(q,"额外的符文布：") then
        q = "更多的符文布"
    elseif strfind(q,"The Long Night Is Not Over") then
        q = "The Long Night Is Not Over"
    elseif strfind(q,"长夜将至") then
        q = "长夜将至"
    elseif strfind(q,"Zanza's Potent Potables") then
        q = "Zanza's Potent Potables"
    elseif strfind(q,"赞扎的饮料") then
        q = "赞扎的饮料"
    end
    if QuestData[q] then
       local rewardIndex = 0
        if IsShiftKeyDown() then
            rewardIndex = 1
        elseif IsControlKeyDown() then
            rewardIndex = 2
        end
        self:Debug("AutoRewardPicking "..q..", reward index: "..rewardIndex)
        local success, err = pcall(GetQuestReward, rewardIndex)
        if not success then
            self:Debug("Error picking quest reward for "..q..": "..err)
        end
    end
end

function Automaton_Gossip:ProcessGossip(...)
    local gossips = {}
    for i = 1, table.getn(arg), 2 do
        local title, type = arg[i], arg[i+1]
        if GossipData[type] then
            if table.getn(GossipData[type]) == 0 then
                tinsert(gossips, {title, type, (i+1)/2})
            else
                for k,v in GossipData[type] do
                    if v == title then
                        tinsert(gossips, {title, type, (i+1)/2})
                    end
                end
            end
        end
    end
    return gossips
end

function Automaton_Gossip:ProcessQuests(...)
    local quests = {}
    local faction = UnitFactionGroup("player")
    for i = 1, table.getn(arg), 3 do
        local title, level = arg[i], arg[i+1]
        if strfind(title,"Additional Runecloth") then
            title = "Additional Runecloth"
        elseif strfind(title,"更多的符文布") then
            title = "更多的符文布"
        elseif strfind(title,"The Long Night Is Not Over") then
            title = "The Long Night Is Not Over"
        elseif strfind(title,"长夜将至") then
            title = "长夜将至"
        elseif strfind(title,"Zanza's Potent Potables") then
            title = "Zanza's Potent Potables"
        elseif strfind(title,"赞扎的饮料") then
            title = "赞扎的饮料"
        end
        if QuestData[title] then
            local good = true
            if QuestData[title][faction] then
                for k, v in pairs(QuestData[title][faction]) do
                    if tonumber(self:SearchBagsForQuantity(k)) < v then
                        good = false
                        break
                    end
                end
            end
            if QuestData[title].items then
                for k, v in QuestData[title].items do
                    if tonumber(self:SearchBagsForQuantity(k)) < v then
                        good = false
                        break
                    end
                end
            end
            if good then
                tinsert(quests, {title, level, (i+2)/3})
            end
        end
    end
    return quests
end

function Automaton_Gossip:CheckQuests(quests, func)
    if table.getn(quests) > 1 then
        local quest, priority = nil, 0
        for k,v in pairs(quests) do
            self:Debug(k,v)
            if QuestData[v[1]].priority and QuestData[v[1]].priority > priority then
                priority = QuestData[v[1]].priority
                quest = k
            end
            if not quest then 
                quest = 1
            end
        end
        self:Debug("AutoActiveQuest: "..quests[quest][1])
        func(quests[quest][3])
        return true
    elseif table.getn(quests) == 1 then
        self:Debug("AutoActiveQuest: "..quests[1][1])
        func(quests[1][3])
        return true
    end
    return false
end

function Automaton_Gossip:SearchBagsForQuantity(itemname)
    -- fast path: resolve the name to an item ID once, then count by ID
    local _, itemLink = GetItemInfo(itemname)
    if (itemLink) then
        local _, _, itemId = string.find(itemLink, "item:(%d+)")
        if (itemId) then
            return GetItemCount(tonumber(itemId))
        end
    end
    local quantity = 0
    for bag = 0, 4 do
        if GetContainerNumSlots(bag) > 0 then
            for slot = 0, GetContainerNumSlots(bag) do
                -- 同一格子原来调两次 GetContainerItemLink：一次取一次用。
                local bagItemLink = GetContainerItemLink(bag, slot)
                if bagItemLink then
                    local _,_,link = string.find(bagItemLink, "(item:%d+:%d+:%d+:%d+)")
                    local item = GetItemInfo(link)
                    if item == itemname then
                        local _,q = GetContainerItemInfo(bag, slot)
                        quantity = quantity + q
                    end
                end
            end
        end
    end
    return quantity
end
