local _, enclass = UnitClass("player")
if enclass ~= "HUNTER" then return end
assert(Automaton, "Automaton not found!")



----------------------------------
--      Module Declaration      --
----------------------------------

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
    self:RegisterEvent("SpecialEvents_PlayerBuffGained", "PlayerBuffChange")
    self:RegisterEvent("SpecialEvents_PlayerDebuffGained", "PlayerDebuffGained")
    self:RegisterEvent("SpecialEvents_PlayerBuffLost", "PlayerBuffChange")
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
local function CancelBuff(id)
    if (IsMounted) and UnitIsMounted("player") then return end
    CancelPlayerBuff(id)
end

function Automaton_CancelTiger:PlayerDebuffGained(arg1)
    if arg1 == "眩晕" then
        if self.tigerid then
            CancelBuff(self.tigerid)
        end
    end

end

function Automaton_CancelTiger:PlayerBuffChange(arg1,arg2)
    if arg1 == "猎豹守护" or arg1 == "豹群守护" then
        self.tigerid = arg2
    end
end

function Automaton_CancelTiger:UnitDebuffGained(arg1,arg2)
    if strfind(arg1,"^party") and arg2 == "眩晕" then
        if self.tigerid then
            CancelBuff(self.tigerid)
        end
    end
end