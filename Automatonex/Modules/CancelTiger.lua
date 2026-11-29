local _, enclass = UnitClass("player")
if enclass ~= "HUNTER" then return end
assert(Automaton, "Automaton not found!")



----------------------------------
--      Module Declaration      --
----------------------------------

-- 本地化法术名（Babble-Spell-2.2；zhCN：猎豹守护/豹群守护/眩晕）。
-- Babble 不在时回退到硬编码中文名（与旧行为一致）。
local BS = AceLibrary:HasInstance("Babble-Spell-2.2") and AceLibrary("Babble-Spell-2.2")
local cheetahName = BS and BS["Aspect of the Cheetah"] or "猎豹守护"
local packName = BS and BS["Aspect of the Pack"] or "豹群守护"
local dazedName = BS and BS["Dazed"] or "眩晕"

local Automaton_CancelTiger = Automaton:NewModule("CancelTiger")
Automaton_CancelTiger.modulename = "猎人关猎豹守护"
Automaton_CancelTiger.moduledesc = "当开启猎豹或者豹群守护后。如果自己或队友或队友的宠物受到攻击后自动取消守护"
Automaton_CancelTiger.options = {
    checkparty = {
        type = 'toggle',
        name = "检测队友和队友宠物",
        desc = "当队友和队友宠物受到攻击时同样取消守护",
        get = function() return Automaton_CancelTiger.db.profile.checkparty end,
        set = function(v) Automaton_CancelTiger.db.profile.checkparty = v end,
    },
}

------------------------------
--      Initialization      --
------------------------------

function Automaton_CancelTiger:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("CancelTiger")
    Automaton:RegisterDefaults("CancelTiger", "profile", {
        disabled = false,
        checkparty = true,
    })
    Automaton:SetDisabledAsDefault(self, "CancelTiger")

    self:RegisterOptions(self.options)
end

function Automaton_CancelTiger:OnEnable()
    self:RegisterEvent("SpecialEvents_PlayerDebuffGained", "PlayerDebuffGained")
    if self.db.profile.checkparty then
        self:RegisterEvent("SpecialEvents_UnitDebuffGained","UnitDebuffGained")
    end
end

function Automaton_CancelTiger:OnDisable()
    self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------
-- 取消当前猎豹/豹群守护：现取现用，不用缓存的序号（buff 增减会使序号移位）。
-- IsBuffActive 返回 (true, i)，i 即当前序号；无 IsBuffActive 时按名扫 buff 槽。
local function CancelTigerBuff()
    if (IsMounted) and UnitIsMounted("player") then return end
    if IsBuffActive then
        local ok, idx = IsBuffActive(cheetahName, "player")
        if ok and idx then CancelPlayerBuff(idx) return end
        local ok2, idx2 = IsBuffActive(packName, "player")
        if ok2 and idx2 then CancelPlayerBuff(idx2) return end
        return
    end
    for i = 0, 31 do
        local name = GetPlayerBuffName(i)
        if name and (name == cheetahName or name == packName) then
            CancelPlayerBuff(i)
            return
        end
    end
end

function Automaton_CancelTiger:PlayerDebuffGained(arg1)
    if arg1 == dazedName then
        CancelTigerBuff()
    end
end

function Automaton_CancelTiger:UnitDebuffGained(arg1,arg2)
    if strfind(arg1,"^party") and arg2 == dazedName then
        CancelTigerBuff()
    end
end