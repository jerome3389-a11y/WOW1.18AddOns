assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_Plates")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
	["Plates"] = "姓名版自动隐藏",
	["Shows name plates in combat."] = "战斗中自动显示姓名版，非战斗中自动隐藏",
} end)



----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_Plates = Automaton:NewModule("Plates")
Automaton_Plates.modulename = L["Plates"]
Automaton_Plates.moduledesc = L["Shows name plates in combat."]
Automaton_Plates.options = {}

------------------------------
--      Initialization      --
------------------------------

function Automaton_Plates:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("Plates")
	Automaton:RegisterDefaults("Plates", "profile", {
		disabled = true,
	})
	Automaton:SetDisabledAsDefault(self, "Plates")

	self:RegisterOptions(self.options)
end

function Automaton_Plates:OnEnable()
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
end

function Automaton_Plates:OnDisable()
	ShowNameplates()
	self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_Plates:PLAYER_REGEN_ENABLED()
	HideNameplates()
end

function Automaton_Plates:PLAYER_REGEN_DISABLED()
	ShowNameplates()
end	