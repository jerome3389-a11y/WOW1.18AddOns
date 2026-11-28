assert(Automaton, "Automaton not found!")



----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_ErrClear = Automaton:NewModule("ErrClear")
Automaton_ErrClear.modulename = "错误信息屏蔽"
Automaton_ErrClear.moduledesc = "屏蔽一些错误信息例如：物品还没准备好，距离太远"
Automaton_ErrClear.options = {}

------------------------------
--      Initialization      --
------------------------------
local errlist = {
    ERR_ITEM_COOLDOWN,
    ERR_ABILITY_COOLDOWN,
    ERR_SPELL_COOLDOWN,
    ERR_POTION_COOLDOWN,
    "不能在移动中",
    "你还不能那么做",
    "怒气不足",
    SPELL_FAILED_MOVING,
    ERR_NOEMOTEWHILERUNNING,
    ERR_USE_TOO_FAR,
    ERR_UNIT_NOT_FOUND,
    ERR_VENDOR_TOO_FAR,
    ERR_SPELL_OUT_OF_RANGE,
    ERR_OUT_OF_ENERGY,
    ERR_GENERIC_NO_TARGET,
    SPELL_FAILED_NO_COMBO_POINTS,
    ERR_INVALID_ATTACK_TARGET,
    ERR_NO_ATTACK_TARGET,
    SPELL_FAILED_BAD_TARGETS,
    "未知",
    SPELL_FAILED_INTERRUPTED,
    SPELL_FAILED_SPELL_IN_PROGRESS,
    ERR_UNIT_NOT_FOUND,
    ERR_SPELL_FAILED_ANOTHER_IN_PROGRESS,
    SPELL_FAILED_TOO_CLOSE,
    ERR_BADATTACKPOS,
    ERR_OUT_OF_MANA,
}
function Automaton_ErrClear:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("ErrClear")
	Automaton:RegisterDefaults("ErrClear", "profile", {
		disabled = false,
	})
	Automaton:SetDisabledAsDefault(self, "ErrClear")
	
	self:RegisterOptions(self.options)
end

function Automaton_ErrClear:OnEnable()
	self:Hook(UIErrorsFrame,"AddMessage")
	--self:RegisterEvent("UI_ERROR_MESSAGE")
end

function Automaton_ErrClear:OnDisable()
	self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------
function Automaton_ErrClear:AddMessage(f,message,a1,a2,a3,a4)
		for _,v in pairs(errlist) do
        if strfind(message,v)  then
            return
        end
    end
	self.hooks[UIErrorsFrame].AddMessage(f,message,a1,a2,a3,a4)
end
