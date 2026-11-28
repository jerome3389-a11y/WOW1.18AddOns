assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_StrangerDecline")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
    ["StrangerDecline"] = "i人模式（拒绝邀请）",
    ["Decline invites from strangers."] = "自动拒绝所有陌生人的邀请(非好友，非公会成员都判定为陌生人)",
    
    -- 组队邀请相关
    ["PartyInvites"] = "拒绝陌生人组队邀请",
    ["Decline party invites from strangers."] = "只接受好友和公会成员的组队邀请",
    ["Declining party invite from %s (not friend/guild member)..."] = "i人模式生效中，自动拒绝来自陌生人|cffCCCCCC %s|cffFFFF00 的组队邀请。如想临时与非好友非同公会玩家组队，可点击Roll点旁边的|cffCCCCCC拒|cffFFFF00字临时禁用，或到Automaton工具箱永久禁用。",
    ["Enable auto-decline party invites"] = "启用自动拒绝陌生人组队邀请",
    
    -- 公会邀请相关
    ["GuildInvites"] = "拒绝陌生人公会邀请",
    ["Decline guild invites from strangers."] = "只接受好友的公会入会邀请",
    ["Declining guild invite from %s (not friend)..."] = "i人模式生效中，自动拒绝来自陌生人 %s 的公会邀请",
    ["Canceling petition..."] = "正在取消邀请...",
    ["Enable auto-decline guild invites"] = "启用自动拒绝陌生人公会邀请",
    
    -- 临时启用/禁用相关
    ["ToggleMode"] = "i人模式临时开关",
    ["StrangerDecline disabled"] = "临时禁用i人模式，允许接受所有邀请。",
    ["StrangerDecline enabled"] = "临时启用i人模式，自动拒绝陌生人邀请。",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_StrangerDecline = Automaton:NewModule("StrangerDecline")
Automaton_StrangerDecline.modulename = L["StrangerDecline"]
Automaton_StrangerDecline.moduledesc = L["Decline invites from strangers."]
Automaton_StrangerDecline.options = {
    party = {
        type = "toggle",
        name = L["PartyInvites"],
        desc = L["Enable auto-decline party invites"],
        get = function() return Automaton_StrangerDecline.db.profile.partyEnabled end,
        set = function(v) 
            Automaton_StrangerDecline.db.profile.partyEnabled = v
            if v then
                Automaton_StrangerDecline:RegisterEvent("PARTY_INVITE_REQUEST")
            else
                Automaton_StrangerDecline:UnregisterEvent("PARTY_INVITE_REQUEST")
            end
        end,
    },
    guild = {
        type = "toggle",
        name = L["GuildInvites"],
        desc = L["Enable auto-decline guild invites"],
        get = function() return Automaton_StrangerDecline.db.profile.guildEnabled end,
        set = function(v) 
            Automaton_StrangerDecline.db.profile.guildEnabled = v
            if v then
                Automaton_StrangerDecline:RegisterEvent("GUILD_INVITE_REQUEST")
                Automaton_StrangerDecline:RegisterEvent("PETITION_SHOW")
            else
                Automaton_StrangerDecline:UnregisterEvent("GUILD_INVITE_REQUEST")
                Automaton_StrangerDecline:UnregisterEvent("PETITION_SHOW")
            end
        end,
    },
}

------------------------------
--      Initialization      --
------------------------------

function Automaton_StrangerDecline:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("StrangerDecline")
    Automaton:RegisterDefaults("StrangerDecline", "profile", {
        disabled = true,
        partyEnabled = false,
        guildEnabled = false,
    })
    Automaton:SetDisabledAsDefault(self, "StrangerDecline")
    self:RegisterOptions(self.options)
    
    -- 注册切换命令
    SLASH_ACCEPTSTRANGERS1 = "/接受陌生人邀请"
    SlashCmdList["ACCEPTSTRANGERS"] = function() self:ToggleModule() end
end

function Automaton_StrangerDecline:OnEnable()
    -- 根据设置注册相应事件
    if self.db.profile.partyEnabled then
        self:RegisterEvent("PARTY_INVITE_REQUEST")
    end
    
    if self.db.profile.guildEnabled then
        self:RegisterEvent("GUILD_INVITE_REQUEST")
        self:RegisterEvent("PETITION_SHOW")
    end
end

-- 修改切换功能
function Automaton_StrangerDecline:ToggleModule()
    if self:IsActive() then
        self:ToggleActive(false)
        self:print("|cffFFFF00" .. L["StrangerDecline disabled"] .. "|r")
    else
        self:ToggleActive(true)
        self:print("|cffFFFF00" .. L["StrangerDecline enabled"] .. "|r")
    end
end

function Automaton_StrangerDecline:OnDisable()
    self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------

-- 检查是否是好友的辅助函数
function Automaton_StrangerDecline:IsFriend(name)
    local numFriends = GetNumFriends()
    for i = 1, numFriends do
        local friendName = GetFriendInfo(i)
        if friendName == name then
            return true
        end
    end
    return false
end

-- 修改切换功能
function Automaton_StrangerDecline:ToggleStrangerDecline()
    self.isDisabled = not self.isDisabled
    if self.isDisabled then
        self:print("|cffFFFF00" .. L["StrangerDecline disabled"] .. "|r")
    else
        self:print("|cffFFFF00" .. L["StrangerDecline enabled"] .. "|r")
    end
end

-- 修改处理组队邀请函数
function Automaton_StrangerDecline:PARTY_INVITE_REQUEST()
    -- 如果禁用，直接返回
    if self.isDisabled then
        return
    end
    
    local inviter = arg1
    
    -- 检查是否是好友
    if self:IsFriend(inviter) then
        return -- 是好友，允许邀请
    end
    
    -- 检查是否是公会成员
    local numGuildMembers = GetNumGuildMembers()
    for i = 1, numGuildMembers do
        local guildMemberName = GetGuildRosterInfo(i)
        if guildMemberName == inviter then
            return -- 是公会成员，允许邀请
        end
    end
    
    -- 既不是好友也不是公会成员，拒绝邀请
    DeclineGroup()
    StaticPopup_Hide("PARTY_INVITE")
    C_Timer.After(0.5, function()
        self:print("|cffFFFF00" .. string.format(L["Declining party invite from %s (not friend/guild member)..."], inviter) .. "|r")
    end)
end

-- 修改处理公会邀请函数
function Automaton_StrangerDecline:GUILD_INVITE_REQUEST()
    -- 如果禁用，直接返回
    if self.isDisabled then
        return
    end
    
    local inviter = arg1
    
    -- 检查是否是好友
    if self:IsFriend(inviter) then
        return -- 是好友，允许邀请
    end
    
    -- 不是好友，拒绝邀请
    DeclineGuild()
    StaticPopup_Hide("GUILD_INVITE")
    C_Timer.After(0.5, function()
        self:print("|cffFFFF00" .. string.format(L["Declining guild invite from %s (not friend)..."], inviter) .. "|r")
    end)
end

-- 修改处理公会创建请求函数
function Automaton_StrangerDecline:PETITION_SHOW()
    -- 如果禁用，直接返回
    if self.isDisabled then
        return
    end
    
    ClosePetition()
    C_Timer.After(0.5, function()
        self:print("|cffFFFF00" .. L["Canceling petition..."] .. "|r")
    end)
end