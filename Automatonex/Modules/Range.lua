
assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_Range = Automaton:NewModule("Range")
Automaton_Range.modulename = "动作条染色"
Automaton_Range.moduledesc = "动作条根据是否可用和距离染色"
Automaton_Range.options = {}

------------------------------
--      Initialization      --
------------------------------

function Automaton_Range:OnInitialize()
	self.db = Automaton:AcquireDBNamespace("Range")
	Automaton:RegisterDefaults("Range", "profile", {
		disabled = false,
	})
	Automaton:SetDisabledAsDefault(self, "Range")
	
	self:RegisterOptions(self.options)
end

function Automaton_Range:OnEnable()
    self:Hook("ActionButton_OnUpdate","ActionButton_OnUpdate")
end

function Automaton_Range:OnDisable()
	self:UnhookAll()
end
function Automaton_Range:ActionButton_OnUpdate(elapsed)
    local btn = this
    -- 原来的节流是坏的：每次做完都把 btn.rangeTimer 重置为 0.2
    --（TOOLTIP_UPDATE_TIME），下一帧减去 elapsed 后又 < 0.2，于是
    -- 每帧、每个按钮都做全套染色工作。改用自己的累加器，0.2 秒做一次：
    -- 图标染色最多延迟 0.2 秒，肉眼无差别；getglobal/IsUsableAction
    -- 也移到节流之后，不到时间直接返回。
    btn.automatonRangeTimer = (btn.automatonRangeTimer or 0) + (elapsed or 0)
    if btn.automatonRangeTimer < 0.2 then return end
    btn.automatonRangeTimer = 0
    local icon = getglobal(btn:GetName() .. "Icon");
    local normal = getglobal(btn:GetName() .. "NormalTexture");
    local hotkey = getglobal(this:GetName().."HotKey");
    local btnId = ActionButton_GetPagedID(this)
    local isUsable = IsUsableAction( btnId);
    
    if (IsActionInRange( btnId) == 0) then
        if not btn.a then
            btn.r, btn.g, btn.b, btn.a =1,0,0,1
        end
        hotkey:SetVertexColor(1, 1, 1);
        icon:SetVertexColor(btn.r, btn.g, btn.b, btn.a)
        normal:SetVertexColor(.6,.6,.6);
    else
        if isUsable then
            icon:SetVertexColor(1, 1, 1)
            normal:SetVertexColor(1,1,1);
        else
            icon:SetVertexColor(0.4, 0.4,0.4)
            normal:SetVertexColor(1,1,1);
        end
    end
end