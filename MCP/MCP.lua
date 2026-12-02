-- MCP - Master Control Program (Full Features + Search & Reload for 1.12)
UIPanelWindows["MCP_AddonList"] = { area = "center", pushable = 0, whileDead = 1 };

StaticPopupDialogs["MCP_RELOADUI"] = {
  text = MCP_RELOAD,
  button1 = TEXT(ACCEPT),
  button2 = TEXT(CANCEL),
  OnAccept = function() ReloadUI(); end,
  timeout = 0,
  hideOnEscape = 1
};

local MCP_DBG = false
local MCP_SearchFilter = ""

local function MCP_Debug(msg)
  if MCP_DBG and DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cff88ccff[MCP_DBG]|r " .. tostring(msg))
  end
end

local function MCP_EnsureConfig()
  if type(MCP_Config) ~= "table" then MCP_Config = {} end
  if type(MCP_Config.profiles) ~= "table" then MCP_Config.profiles = {} end
  if not MCP_Config.SelectedProfile then MCP_Config.SelectedProfile = MCP_PROFILE_NON end
end

function MCP_OnVariablesLoaded()
  MCP_EnsureConfig()
  MCP_SelectProfile(MCP_Config.SelectedProfile)
end

function MCP_SelectProfile(profile)
  MCP_EnsureConfig()
  if profile and MCP_Config.profiles[profile] then
    MCP_Config.SelectedProfile = profile;
  else
    MCP_Config.SelectedProfile = MCP_PROFILE_NON;
  end
  if MCP_AddonList_ProfileSelection then
    UIDropDownMenu_SetText(MCP_Config.SelectedProfile, MCP_AddonList_ProfileSelection);
  end
end

function MCP_DeleteDialog()
  MCP_EnsureConfig()
  local profile = MCP_Config.SelectedProfile

  if profile == MCP_PROFILE_NON or not MCP_Config.profiles[profile] then
    StaticPopupDialogs["MCP_DELETEPROFILE"] = {
      text = MCP_DELETE_PROFILE_INVALID,
      button1 = TEXT(OKAY),
      timeout = 2,
      hideOnEscape = 1,
    };
  else
    StaticPopupDialogs["MCP_DELETEPROFILE"] = {
      text = MCP_DELETE_PROFILE_DIALOG .. "|cffffd200" .. profile .. "|r",
      button1 = TEXT(ACCEPT),
      button2 = TEXT(CANCEL),
      timeout = 0,
      hideOnEscape = 1,
      OnAccept = function()
        MCP_DeleteProfile(profile);
        MCP_SelectProfile();
      end,
    };
  end
  StaticPopup_Show("MCP_DELETEPROFILE");
end

function MCP_SaveDialog()
  MCP_EnsureConfig()
  StaticPopupDialogs["MCP_SAVEPROFILE"] = {
    text = MCP_PROFILE_NAME_SAVE,
    button1 = TEXT(ACCEPT),
    button2 = TEXT(CANCEL),
    hasEditBox = 1,
    maxLetters = 32,
    timeout = 0,
    hideOnEscape = 1,
    OnShow = function()
      local text = (MCP_Config.SelectedProfile ~= MCP_PROFILE_NON) and MCP_Config.SelectedProfile or ""
      getglobal(this:GetName() .. "EditBox"):SetText(text);
    end,
    OnAccept = function()
      local profile = getglobal(this:GetParent():GetName() .. "EditBox"):GetText();
      if not profile or profile == "" then return end
      if MCP_Config.profiles[profile] then
        StaticPopupDialogs["MCP_SAVEPROFILE_CONFIRM"] = {
          text = string.format(MCP_SAVE_PROFILE_CONFIRM, "|cffffd200" .. profile .. "|r"),
          button1 = TEXT(ACCEPT),
          button2 = TEXT(CANCEL),
          timeout = 0,
          hideOnEscape = 1,
          OnAccept = function()
            MCP_SaveProfile(profile);
          end,
          OnCancel = function()
            StaticPopup_Show("MCP_SAVEPROFILE");
          end,
        }
        StaticPopup_Show("MCP_SAVEPROFILE_CONFIRM");
      else
        MCP_SaveProfile(profile);
      end
    end,
    EditBoxOnEnterPressed = function()
      StaticPopupDialogs["MCP_SAVEPROFILE"].OnAccept();
      this:GetParent():Hide();
    end,
  };
  StaticPopup_Show("MCP_SAVEPROFILE");
end

MCP_VERSION = "";
MCP_LINEHEIGHT = 16;
local MCP_MAXADDONS = 20;
local MCP_BLIZZARD_ADDONS = {
  "Blizzard_AuctionUI",
  "Blizzard_BattlefieldMinimap",
  "Blizzard_BindingUI",
  "Blizzard_CombatText",
  "Blizzard_CraftUI",
  "Blizzard_GMSurveyUI",
  "Blizzard_InspectUI",
  "Blizzard_MacroUI",
  "Blizzard_RaidUI",
  "Blizzard_TalentUI",
  "Blizzard_TradeSkillUI",
  "Blizzard_TrainerUI",
};

function MCP_OnLoad()
  MCP_EnsureConfig()
  this:RegisterEvent("VARIABLES_LOADED")

  SlashCmdList["MCPSLASHCMD"] = MCP_SlashHandler;
  SLASH_MCPSLASHCMD1 = "/mcp";

  if DEFAULT_CHAT_FRAME and MCP_WELCOME_MSG then
    DEFAULT_CHAT_FRAME:AddMessage(string.format(MCP_WELCOME_MSG, SLASH_MCPSLASHCMD1))
  end
end

function MCP_SlashHandler(msg)
  msg = string.lower(msg or "")
  if msg == "debug" or msg == "dbg" then
    MCP_DBG = not MCP_DBG;
    MCP_Debug("Debug mode: " .. tostring(MCP_DBG))
  elseif msg == "reload" or msg == "rl" then
    ReloadUI()
  else
    ShowUIPanel(MCP_AddonList);
  end
end

function MCP_Search_OnTextChanged(text)
  MCP_SearchFilter = string.lower(text or "")
  if MCP_AddonList_ScrollFrame then
    FauxScrollFrame_SetOffset(MCP_AddonList_ScrollFrame, 0)
    if MCP_AddonList_ScrollFrameScrollBar then
      MCP_AddonList_ScrollFrameScrollBar:SetValue(0)
    end
  end
  MCP_AddonList_OnShow()
end

function MCP_AddonList_Enable(index, enabled)
  if enabled then
    EnableAddOn(index)
  else
    DisableAddOn(index)
  end
  MCP_AddonList_OnShow();
end

function MCP_AddonList_LoadNow(index)
  local ok, err = pcall(UIParentLoadAddOn, index)
  if not ok then
    MCP_Debug("LoadNow failed for " .. tostring(index) .. ": " .. tostring(err))
  end
  MCP_AddonList_OnShow();
end

-- A31: haystack cache. The {ref, hay} list (numbered non-blizzard addons
-- first, then MCP_BLIZZARD_ADDONS, display order preserved) only changes
-- when the addon count changes, so it is rebuilt when GetNumAddOns()
-- changes. The per-row enabled/loaded state is still read live in
-- MCP_AddonList_OnShow via GetAddOnInfo(entry.ref).
local MCP_Haystack = nil
local MCP_HaystackCount = nil
local function MCP_BuildHaystack()
  local n = GetNumAddOns()
  if MCP_Haystack and MCP_HaystackCount == n then return MCP_Haystack end
  local haystack = {}
  local blizzardSet = {}
  for _, bName in ipairs(MCP_BLIZZARD_ADDONS) do
    blizzardSet[bName] = true
  end
  for i = 1, n do
    local name, title = GetAddOnInfo(i)
    if name and not blizzardSet[name] then
      table.insert(haystack, { ref = i, hay = string.lower((title or "") .. " " .. name) })
    end
  end
  for _, bName in ipairs(MCP_BLIZZARD_ADDONS) do
    local name, title = GetAddOnInfo(bName)
    if name then
      table.insert(haystack, { ref = bName, hay = string.lower((title or "") .. " " .. name) })
    end
  end
  MCP_Haystack = haystack
  MCP_HaystackCount = n
  return haystack
end

local function MCP_GetFilteredAddons()
  local list = {}
  for _, entry in ipairs(MCP_BuildHaystack()) do
    if MCP_SearchFilter == "" or string.find(entry.hay, MCP_SearchFilter, 1, true) then
      table.insert(list, { ref = entry.ref })
    end
  end
  return list
end

function MCP_AddonList_OnShow()
  if not MCP_AddonList_ScrollFrame then return end

  local function setSecurity(obj, idx)
    if not obj then return end
    local width, height, iconWidth = 64, 16, 16;
    local increment = iconWidth / width;
    local left = (idx - 1) * increment;
    local right = idx * increment;
    obj:SetTexCoord(left, right, 0, 1);
  end

  local filtered = MCP_GetFilteredAddons()
  local numAddons = table.getn(filtered)

  FauxScrollFrame_Update(MCP_AddonList_ScrollFrame, numAddons, MCP_MAXADDONS, MCP_LINEHEIGHT, nil, nil, nil);
  local offset = FauxScrollFrame_GetOffset(MCP_AddonList_ScrollFrame);

  for i = 1, MCP_MAXADDONS do
    local obj = getglobal("MCP_AddonListEntry" .. i);
    local addonIdx = offset + i;
    if (addonIdx > numAddons) then
      obj:Hide();
      obj.addon = nil;
    else
      obj:Show();
      local titleText = getglobal("MCP_AddonListEntry" .. i .. "Title");
      local status = getglobal("MCP_AddonListEntry" .. i .. "Status");
      local checkbox = getglobal("MCP_AddonListEntry" .. i .. "Enabled");
      local securityIcon = getglobal("MCP_AddonListEntry" .. i .. "SecurityIcon");
      local loadnow = getglobal("MCP_AddonListEntry" .. i .. "LoadNow");

      local entryInfo = filtered[addonIdx]
      local name, title, notes, enabled, loadable, reason, security = GetAddOnInfo(entryInfo.ref);
      obj.addon = entryInfo.ref

      local loaded = IsAddOnLoaded(name);
      local ondemand = IsAddOnLoadOnDemand(name);

      if (loadable) then
        titleText:SetTextColor(1, 0.78, 0);
      elseif (enabled and reason ~= "DEP_DISABLED") then
        titleText:SetTextColor(1, 0.1, 0.1);
      else
        titleText:SetTextColor(0.5, 0.5, 0.5);
      end

      if (title and title ~= "") then
        titleText:SetText(title);
      else
        titleText:SetText(name);
      end

      if (title == MCP_TITLE_TOC) then
        checkbox:Hide();
      else
        checkbox:Show();
        checkbox:SetChecked(enabled);
      end

      if securityIcon then
        if (security == "SECURE") then
          setSecurity(securityIcon, 1);
        elseif (security == "INSECURE") then
          setSecurity(securityIcon, 2);
        elseif (security == "BANNED") then
          setSecurity(securityIcon, 3);
        end
      end

      if (reason) then
        status:SetText(TEXT(getglobal("ADDON_" .. reason)));
      elseif (loaded) then
        status:SetText(TEXT(MCP_ADDON_LOADED));
      elseif (ondemand) then
        status:SetText(TEXT(MCP_LOADED_ON_DEMAND));
      else
        status:SetText("");
      end

      if (not loaded and enabled and ondemand) then
        loadnow:Show();
      else
        loadnow:Hide();
      end
    end
  end
end

function MCP_SaveProfile(profile)
  if not profile or profile == "" or profile == MCP_PROFILE_NON then return end
  MCP_EnsureConfig()

  local numAddons = GetNumAddOns();
  MCP_Config.profiles[profile] = {};

  for i = 1, numAddons do
    local name, _, _, enabled = GetAddOnInfo(i);
    if name then
      MCP_Config.profiles[profile][name] = (name == "MCP" or enabled) and true or false;
    end
  end

  for _, v in ipairs(MCP_BLIZZARD_ADDONS) do
    local name, _, _, enabled = GetAddOnInfo(v);
    if name then
      MCP_Config.profiles[profile][name] = enabled and true or false;
    end
  end

  StaticPopupDialogs["MCP_PROFILESAVED"] = {
    text = MCP_PROFILE_SAVED .. "|cffffd200" .. profile .. "|r",
    button1 = TEXT(OKAY),
    timeout = 2,
    hideOnEscape = 1
  };
  StaticPopup_Show("MCP_PROFILESAVED");

  MCP_SelectProfile(profile);
end

function MCP_LoadProfile()
  MCP_EnsureConfig()
  if not this or not this.value or not MCP_Config.profiles[this.value] then
    MCP_SelectProfile(MCP_PROFILE_NON);
    return;
  end

  MCP_Config.SelectedProfile = this.value
  local profileTable = MCP_Config.profiles[MCP_Config.SelectedProfile]

  for addonName, isEnabled in pairs(profileTable) do
    if addonName == "MCP" or isEnabled then
      EnableAddOn(addonName);
    else
      DisableAddOn(addonName);
    end
  end

  MCP_SelectProfile(MCP_Config.SelectedProfile);
  MCP_AddonList_OnShow()
  StaticPopup_Show("MCP_RELOADUI")
end

function MCP_DeleteProfile(profile)
  MCP_EnsureConfig()
  local buttontext;

  if profile == MCP_PROFILE_NON then
    buttontext = MCP_NO_PROFILE_DELETED;
  else
    buttontext = MCP_PROFILE_DELETED .. "|cffffd200" .. profile .. "|r";
    MCP_Config.profiles[profile] = nil;
  end

  StaticPopupDialogs["MCP_PROFILEDELETED"] = {
    text = buttontext,
    button1 = TEXT(OKAY),
    timeout = 2,
    hideOnEscape = 1
  };
  StaticPopup_Show("MCP_PROFILEDELETED");
end

function MCP_ResetProfiles(param)
  MCP_EnsureConfig()
  UIDropDownMenu_Initialize(this, MCP_InitializeProfiles);
  UIDropDownMenu_SetWidth(180, this);
  MCP_SelectProfile(MCP_Config.SelectedProfile)
end

function MCP_InitializeProfiles()
  MCP_EnsureConfig()
  local info;
  for profile in pairs(MCP_Config.profiles) do
    info = {
      ["text"] = profile,
      ["value"] = profile,
      ["func"] = MCP_LoadProfile,
    };
    UIDropDownMenu_AddButton(info);
  end
end

function MCP_EnableAll()
  local numAddons = GetNumAddOns();
  for i = 1, numAddons do
    local name, _, _, enabled = GetAddOnInfo(i);
    if name and not enabled then
      EnableAddOn(name);
    end
  end
  MCP_AddonList_OnShow()
end

function MCP_DisableAll()
  local numAddons = GetNumAddOns();
  for i = 1, numAddons do
    local name, _, _, enabled = GetAddOnInfo(i);
    if name and enabled and name ~= "MCP" then
      DisableAddOn(name);
    end
  end
  MCP_AddonList_OnShow()
end

local function chsize(char)
  if not char then
    return 0
  elseif char >= 240 then
    return 4
  elseif char >= 224 then
    return 3
  elseif char >= 192 then
    return 2
  else
    return 1
  end
end

function MCP_TooltipShow(index)
  if not index then return end
  local name, title, notes = GetAddOnInfo(index);
  local maxLettersPerLine = 50
  local maxLines = 20

  GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT");
  GameTooltip:AddLine((title and title ~= "") and title or name);

  if notes and notes ~= "" then
    local i, l = 1, string.len(notes);
    local line, nchar, nline = "", 0, 0;
    while i <= l do
      local c = string.sub(notes, i, i)
      local s = chsize(string.byte(c))
      if (s > 1 or c == " ") and nchar >= maxLettersPerLine then
        GameTooltip:AddLine(line);
        nline = nline + 1
        line = ""
        nchar = 0
        if nline == maxLines and i <= l then
          GameTooltip:AddLine("...")
          break
        end
      end
      line = line .. string.sub(notes, i, i + s - 1)
      nchar = nchar + s
      i = i + s
    end
    if i > l and line ~= "" then
      GameTooltip:AddLine(line);
    end
  else
    GameTooltip:AddLine(MCP_NO_NOTES);
  end
  GameTooltip:Show();
end