----------------
-- Enhance default tooltip to show characters on same realm/faction and the status for learning the recipe/skill
----------------
-- 1.12 rewrite (2026-11-29): the old hook read a numeric recipe subclass from
-- GetItemInfo returns 11/12 and used LE_ITEM_CLASS_RECIPE, neither of which
-- exists in 1.12 (GetItemInfo returns 10 values, class/subclass are localised
-- strings). This version does not use item class/subclass at all: an item is a
-- recipe iff MTSL's own data maps it to a skill (GetSkillForProfessionByItemId),
-- which is locale-independent. The hook runs on tooltip OnShow via a hidden
-- child frame (same pattern as S_ItemTip), so it works for every tooltip source
-- without replacing any GameTooltip method.

-- Cache: item id -> { skill = <skill>, profession = <name> } or false (not a recipe).
-- Only the item->skill mapping is cached (static data); learned status is always
-- read live from the saved player data.
local MTSL_TOOLTIP_SKILL_CACHE = {}
local MTSL_TOOLTIP_SKILL_CACHE_COUNT = 0
local MTSL_TOOLTIP_SKILL_CACHE_MAX = 500

local function MTSL_TooltipFindSkill(itemId)
    local cached = MTSL_TOOLTIP_SKILL_CACHE[itemId]
    if cached ~= nil then
        if cached == false then return nil, nil end
        return cached.skill, cached.profession
    end
    local skill, profession = nil, nil
    for profession_name, _ in pairs(MTSL_DATA["professions"]) do
        skill = MTSL_LOGIC_SKILL:GetSkillForProfessionByItemId(itemId, profession_name)
        if skill ~= nil then
            profession = profession_name
            break
        end
    end
    if MTSL_TOOLTIP_SKILL_CACHE_COUNT >= MTSL_TOOLTIP_SKILL_CACHE_MAX then
        MTSL_TOOLTIP_SKILL_CACHE = {}
        MTSL_TOOLTIP_SKILL_CACHE_COUNT = 0
    end
    if skill ~= nil then
        MTSL_TOOLTIP_SKILL_CACHE[itemId] = { skill = skill, profession = profession }
    else
        MTSL_TOOLTIP_SKILL_CACHE[itemId] = false
    end
    MTSL_TOOLTIP_SKILL_CACHE_COUNT = MTSL_TOOLTIP_SKILL_CACHE_COUNT + 1
    return skill, profession
end

local function MTSL_TooltipEnhance(tooltip)
    -- Guards: addon must be loaded, enhancement enabled, current player known
    if not MTSLUI_EVENT_HANDLER or not MTSLUI_EVENT_HANDLER:IsAddonLoaded() then return end
    if not MTSLUI_SAVED_VARIABLES or not MTSLUI_SAVED_VARIABLES:GetEnhancedTooltipActive() then return end
    if not MTSL_CURRENT_PLAYER or not MTSL_CURRENT_PLAYER.NAME or not MTSL_CURRENT_PLAYER.REALM then return end
    if not tooltip then return end

    local _, itemLink = tooltip:GetItem()
    if not itemLink then return end
    local _, _, itemIdStr = string.find(itemLink, "item:(%d+)")
    local itemId = itemIdStr and tonumber(itemIdStr) or nil
    if not itemId then return end

    local skill, profession_name = MTSL_TooltipFindSkill(itemId)
    if not skill or not profession_name then return end

    -- Characters on this realm that have the profession (faction filter from options)
    local show_any_faction = MTSLUI_SAVED_VARIABLES:GetEnhancedTooltipFaction() == "any"
    local others
    if show_any_faction then
        others = MTSL_LOGIC_PLAYER_NPC:GetOtherPlayersOnCurrentRealmLearnedProfession(profession_name)
    else
        others = MTSL_LOGIC_PLAYER_NPC:GetOtherPlayersOnCurrentRealmSameFactionLearnedProfession(profession_name)
    end

    -- Candidate list: current player first (if he has the profession), then others (already name-sorted)
    local candidates = {}
    if MTSL_LOGIC_PLAYER_NPC:HasLearnedProfession(MTSL_CURRENT_PLAYER.NAME, MTSL_CURRENT_PLAYER.REALM, profession_name) then
        table.insert(candidates, MTSL_CURRENT_PLAYER.NAME)
    end
    for _, player in pairs(others or {}) do
        if player.NAME then table.insert(candidates, player.NAME) end
    end
    if MTSL_TOOLS:CountItemsInArray(candidates) <= 0 then return end

    local known, unknown = {}, {}
    for _, name in pairs(candidates) do
        if MTSL_LOGIC_PLAYER_NPC:HasLearnedSkillForProfession(name, MTSL_CURRENT_PLAYER.REALM, profession_name, skill.id) then
            table.insert(known, name)
        else
            table.insert(unknown, name)
        end
    end

    local show_known = MTSLUI_SAVED_VARIABLES:GetEnhancedTooltipShowKnown()
    local added = false
    if show_known and MTSL_TOOLS:CountItemsInArray(known) > 0 then
        if not added then tooltip:AddLine(" ", 0, 0, 0, 0) added = true end
        tooltip:AddLine("MTSL " .. MTSLUI_TOOLS:GetLocalisedLabel("known by") .. ": " .. table.concat(known, ", "), 0.12, 1.0, 0.0)
    end
    if MTSL_TOOLS:CountItemsInArray(unknown) > 0 then
        if not added then tooltip:AddLine(" ", 0, 0, 0, 0) added = true end
        tooltip:AddLine("MTSL " .. MTSLUI_TOOLS:GetLocalisedLabel("not known by") .. ": " .. table.concat(unknown, ", "), 1.0, 0.65, 0.0)
    end
    if added then tooltip:Show() end
end

-- Hook GameTooltip (bags, bank, merchant, loot, trade, craft) and ItemRefTooltip
-- (chat links) via hidden child frames; OnShow fires after the tooltip content
-- is set, so AddLine appends to the finished tooltip. Nothing is replaced.
local MTSL_TooltipHookFrame = CreateFrame("Frame", "MTSL_TooltipHookFrame", GameTooltip)
MTSL_TooltipHookFrame:SetScript("OnShow", function()
    MTSL_TooltipEnhance(this:GetParent())
end)
if ItemRefTooltip then
    local MTSL_ItemRefTooltipHookFrame = CreateFrame("Frame", "MTSL_ItemRefTooltipHookFrame", ItemRefTooltip)
    MTSL_ItemRefTooltipHookFrame:SetScript("OnShow", function()
        MTSL_TooltipEnhance(this:GetParent())
    end)
end
