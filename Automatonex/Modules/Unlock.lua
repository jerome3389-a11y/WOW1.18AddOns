assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_Unlock")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function() return {
    ["Unlock"] = "自动开锁",
    ["Automatically handle lockpicking for rogues"] = "为盗贼自动处理开锁功能",
    ["Right-Click Unlock"] = "右键开锁",
    ["Right-click locked items in bags to unlock"] = "右键点击背包中的锁定物品进行开锁",
} end)

L:RegisterTranslations("zhCN", function() return {
    ["Unlock"] = "自动开锁",
    ["Automatically handle lockpicking for rogues"] = "为盗贼自动处理开锁功能",
    ["Right-Click Unlock"] = "右键开锁",
    ["Right-click locked items in bags to unlock"] = "右键点击背包中的锁定物品进行开锁",
} end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_Unlock = Automaton:NewModule("Unlock")
Automaton_Unlock.modulename = L["Unlock"]
Automaton_Unlock.moduledesc = L["Automatically handle lockpicking for rogues"]
Automaton_Unlock.options = {
    rightClick = {
        type = 'toggle',
        name = L["Right-Click Unlock"],
        desc = L["Right-click locked items in bags to unlock"],
        get = function() return Automaton_Unlock.db.profile.rightClick end,
        set = function(v) Automaton_Unlock.db.profile.rightClick = v end,
    }
}

------------------------------
--      Initialization      --
------------------------------

-- 辅助函数：获取开锁技能的槽位信息（兼容多版本和多语言）
local function GetLockpickingSpellSlot()
    -- GetSpellInfo 是 !MyLib 的垫片 (name, rank, icon)，不是 SuperWoW 的 SpellInfo(id)；
    -- 没加载 !MyLib 时它是 nil，直接调会报错。
    if not GetSpellInfo then
        print("[自动开锁] GetSpellInfo 不可用（!MyLib 未加载）")
        return nil, nil
    end
    -- 1. 多语言技能名适配（只用名字匹配；第 3 个返回值是图标不是技能 ID）
    local spellName = GetSpellInfo("开锁")  -- 中文技能名
    if not spellName then
        spellName = GetSpellInfo("Pick Lock")  -- 英文技能名
    end
    
    -- 验证技能是否存在
    if not spellName then
        print("[自动开锁] 未找到开锁技能（可能未学习或技能名不匹配）")
        return nil, nil
    end
    
    -- 2. 扩大法术书遍历范围（覆盖更多标签页）
    for tab = 1, 8 do  -- 从1-4扩展到1-8，兼容更多技能布局
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        -- 过滤无效的标签页数据
        if offset and numSpells and offset >= 0 and numSpells > 0 then
            for i = offset + 1, offset + numSpells do
                -- 名称匹配（GetSpellInfo 第 3 个返回值是图标不是 ID，不能用来比对）
                local bookSpellName = GetSpellName(i, "spell")
                if bookSpellName and bookSpellName == spellName then
                    return i, "spell", spellName
                end
            end
        end
    end
    
    print("[自动开锁] 法术书中未找到开锁技能（技能名："..spellName.."）")
    return nil, nil
end

-- 新增：调试命令注册函数
local function RegisterDebugCommands()
    -- 创建一个全局函数供调试调用（仅用于测试）
    _G["Automaton_Unlock_DebugCheck"] = function()
        local slot, book = GetLockpickingSpellSlot()
        if slot then
            print("[自动开锁调试] 技能位置获取成功：槽位="..slot..", 类型="..book)
            print("[自动开锁调试] 尝试施放开锁技能...")
            CastSpell(slot, book)
        else
            print("[自动开锁调试] 无法获取技能位置")
        end
    end
    -- 提示用户如何使用调试命令
    print("[自动开锁] 调试命令已注册，输入 /run Automaton_Unlock_DebugCheck() 测试技能获取")
end

function Automaton_Unlock:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("Unlock")
    Automaton:RegisterDefaults("Unlock", "profile", {
        disabled = false,
        rightClick = true
    })
    Automaton:SetDisabledAsDefault(self, "Unlock")
    self:RegisterOptions(self.options)
    
    -- 缓存开锁技能信息（含技能名，供右键时一次校验用）
    self.spellId, self.spellBook, self.spellName = GetLockpickingSpellSlot()
    
    -- 获取玩家职业信息
    local classLocale, classEn = UnitClass("player")
    self.playerClass = {
        locale = classLocale,
        en = classEn
    }
    
    -- 注册调试命令（仅在盗贼职业时）
    if (self.playerClass.en == "ROGUE") or (self.playerClass.locale == "盗贼") then
        RegisterDebugCommands()
    end
end

function Automaton_Unlock:OnEnable()
    local isRogue = (self.playerClass.en == "ROGUE") or (self.playerClass.locale == "盗贼")
    if isRogue then
        self:Hook("ContainerFrameItemButton_OnClick", "OnBagItemClick")
    end
end

function Automaton_Unlock:OnDisable()
    self:UnhookAll()
    if _G["LockpickingFrame"] then
        _G["LockpickingFrame"]:Hide()
    end
end

------------------------------
--      Helper Functions      --
------------------------------

function Automaton_Unlock:OnBagItemClick(button, ignoreShift)
    local isRogue = (self.playerClass.en == "ROGUE") or (self.playerClass.locale == "盗贼")
    if button == "RightButton" and self.db.profile.rightClick and isRogue then
        -- 缓存的槽位仍是开锁技能时直接用（一次 GetSpellName 校验）；
        -- 只有失效（未学/法术书变了）时才全扫法术书。原来每次右键都全扫。
        if not (self.spellId and self.spellName and GetSpellName(self.spellId, "spell") == self.spellName) then
            self.spellId, self.spellBook, self.spellName = GetLockpickingSpellSlot()
        end
        
        local bag, slot = this:GetParent():GetID(), this:GetID()
        Automaton.gratuity:SetBagItem(bag, slot)
        
        -- 模糊匹配锁定状态（兼容"已锁"、"锁定"等描述）
        local lockText = Automaton.gratuity:GetLine(2) or ""
        if self.spellId and string.find(lockText, "锁") and not BankFrame:IsVisible() then
            CastSpell(self.spellId, self.spellBook)
            PickupContainerItem(bag, slot)
            return
        end
    end
    
    -- 执行原始点击处理
    self.hooks.ContainerFrameItemButton_OnClick(button, ignoreShift)
end