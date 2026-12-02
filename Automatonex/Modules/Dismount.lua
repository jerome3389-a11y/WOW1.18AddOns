assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_Dismount")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function()
    return {
        ["Dismount"] = true,
        ["Automatically dismount when casting spells or interacting with flight masters"] = true,
    }
end)

L:RegisterTranslations("zhCN", function()
    return {
        ["Dismount"] = "自动下马（PFUI请禁用）",
        ["Automatically dismount when casting spells or interacting with flight masters"] = "施法或与飞行管理员对话时自动下马",
    }
end)

----------------------------------
--      Module Declaration      --
----------------------------------

Automaton_Dismount = Automaton:NewModule("Dismount")
Automaton_Dismount.modulename = L["Dismount"]
Automaton_Dismount.moduledesc = L["Automatically dismount when casting spells or interacting with flight masters"]
Automaton_Dismount.options = {}

------------------------------
--      Initialization      --
------------------------------

function Automaton_Dismount:OnInitialize()
    self:RegisterOptions(self.options)
end

function Automaton_Dismount:OnEnable()
    self:RegisterEvent("UI_ERROR_MESSAGE")
    self:RegisterEvent("TAXIMAP_OPENED")
end

function Automaton_Dismount:OnDisable()
    self:UnregisterAllEvents()
end

------------------------------
--      Core Logic          --
------------------------------

-- 坐骑/形态检测配置
local config = {
    -- 工具提示速度关键词（支持多语言）
    mountPatterns = {
		-- deDE
		"^Erhöht Tempo um (.+)%%",
		-- enUS
		"^Increases speed by (.+)%%",
		-- esES
		"^Aumenta la velocidad en un (.+)%%",
		-- frFR
		"^Augmente la vitesse de (.+)%%",
		-- ruRU
		"^Скорость увеличена на (.+)%%",
		-- koKR
		"^이동 속도 (.+)%%만큼 증가",
		-- zhCN
		"^速度提高(.+)%%",

		-- turtle-wow
		"speed based on",
		"Slow and steady...",
		"Riding",
		"根据您的骑行技能提高速度。",
		"根据骑术技能提高速度。",
		"又慢又稳......",
    },
    
    -- 触发下马的错误消息列表
    errorMessages = {
        SPELL_FAILED_NOT_MOUNTED,         -- 未上马时尝试下马
        ERR_ATTACK_MOUNTED,               -- 马上攻击
        ERR_TAXIPLAYERALREADYMOUNTED,     -- 马上使用飞行点
        SPELL_FAILED_NOT_SHAPESHIFT,      -- 需要特定形态
        ERR_NOT_WHILE_SHAPESHIFTED,       -- 形态限制
        ERR_TAXIPLAYERSHAPESHIFTED,       -- 形态下使用飞行点
    }
}

-- 创建工具提示扫描器
local scanner = CreateFrame("GameTooltip", "DismountScanner", nil, "GameTooltipTemplate")
scanner:SetOwner(UIParent, "ANCHOR_NONE")

-- 核心下马逻辑
local function SmartDismount(msg)
    -- 未上马且无形态时不可能需要下马，免扫 32 槽；IsMounted 是
    -- SuperWoW 2.0+ 的全局函数，缺失时守卫不触发，走原流程。
    if IsMounted and not IsMounted() then
        local form = GetShapeshiftForm()
        if not form or form == 0 then
            return
        end
    end
    -- 用游戏 API 读当前形态图标（覆盖全部形态，含枭兽/生命之树）
    local formTexture = nil
    local form = GetShapeshiftForm()
    if form and form > 0 then
        formTexture = GetShapeshiftFormInfo(form)
    end
    -- 形态图标小写只算一次；形态检查放提示框扫描之前：形态 buff
    -- 不用扫提示框就能认出来，省掉该槽的整轮提示框扫描（同一槽两种
    -- 路径取消的是同一个 buff，结果相同）。
    local formTextureLower = formTexture and string.lower(formTexture)
    for i = 0, 31 do -- 遍历所有buff栏位
        local texture = GetPlayerBuffTexture(i)

        if texture then
            -- 形态：buff 图标等于当前形态图标即取消
            if formTextureLower and string.lower(texture) == formTextureLower then
                CancelPlayerBuff(i)
                return
            end

            -- 通过工具提示检测坐骑
            scanner:ClearLines()
            scanner:SetPlayerBuff(i)
            local tipText = DismountScannerTextLeft2:GetText()
            -- 匹配速度描述关键词
            for _, pattern in ipairs(config.mountPatterns) do
                if tipText and string.find(tipText, pattern) then
                    CancelPlayerBuff(i)
                    return
                end
            end
        end
    end
end

------------------------------
--      Event Handlers      --
------------------------------

function Automaton_Dismount:UI_ERROR_MESSAGE(msg)
    -- 匹配错误消息
    for _, errorMsg in ipairs(config.errorMessages) do
        if msg == errorMsg then
            SmartDismount(msg)
            return
        end
    end
    
    -- 自动站立功能（原auto-dismount.lua功能）
    if msg == SPELL_FAILED_NOT_STANDING then
        SitOrStand()
    end
end

function Automaton_Dismount:TAXIMAP_OPENED()
    -- 打开飞行点时强制下马
    SmartDismount()
end
