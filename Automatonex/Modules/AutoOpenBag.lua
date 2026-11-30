assert(Automaton, "Automaton not found!")



----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_AutoOpenBag = Automaton:NewModule("AutoOpenBag")
Automaton_AutoOpenBag.modulename = "自动打开背包"
Automaton_AutoOpenBag.moduledesc = "交易，邮箱的时候自动打开背包，使用乾坤袋时请禁用"
Automaton_AutoOpenBag.options = {}

------------------------------
--      Initialization      --
------------------------------

function Automaton_AutoOpenBag:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("AutoOpenBag")
	Automaton:RegisterDefaults("AutoOpenBag", "profile", {
		disabled = false,
	})
	Automaton:SetDisabledAsDefault(self, "AutoOpenBag")
	
	self:RegisterOptions(self.options)
end
function Automaton_AutoOpenBag:OnEnable()
    self:RegisterEvent("MAIL_SHOW",'SHOW');
	self:RegisterEvent("MAIL_CLOSED",'CLOSED');
    self:RegisterEvent("TRADE_CLOSED",'CLOSED');
    self:RegisterEvent("TRADE_SHOW",'SHOW');
end

function Automaton_AutoOpenBag:OnDisable()
	self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_AutoOpenBag:CLOSED()
	if IsBagOpen(0) then
		ToggleBag(0);
	end
    if IsAddOnLoaded('SUCC-bag') then
        if   SUCC_bag:IsVisible() then
            ToggleBag(0);
        end
    end
end
function Automaton_AutoOpenBag:SHOW()
	if ( not  IsBagOpen(0) ) then
		ToggleBag(0);
	end
    if IsAddOnLoaded('SUCC-bag') then
        if not SUCC_bag:IsVisible() then
            ToggleBag(0)
        end
    end
end
