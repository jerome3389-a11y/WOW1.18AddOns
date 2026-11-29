assert(Automaton, "Automaton not found!")

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_WorldBuffs = Automaton:NewModule("WorldBuffs")
Automaton_WorldBuffs.modulename = "世界BUFF通告"
Automaton_WorldBuffs.moduledesc = "世界BUFF通告倒计时"
Automaton_WorldBuffs.options = {
    sound = {
        type = 'toggle',
        name = "播放提示音",
        desc = "触发时播放提示音",
        get = function() return Automaton_WorldBuffs.db.profile.sound end,
        set = function(v) Automaton_WorldBuffs.db.profile.sound = v end,
    },
    showbar = {
        type = 'toggle',
        name = "倒计时提醒",
        desc = "屏幕中央闪烁倒计时提醒",
        get = function() return Automaton_WorldBuffs.db.profile.showbar end,
        set = function(v) Automaton_WorldBuffs.db.profile.showbar = v end,
    },
    guild = {
        type = 'toggle',
        name = "公会通告",
        desc = "触发时在公会通告",
        get = function() return Automaton_WorldBuffs.db.profile.guild end,
        set = function(v) Automaton_WorldBuffs.db.profile.guild = v end,
    },
}

------------------------------
--      Initialization      --
------------------------------
local config = {}
local pattern = "^MPWB:(.+):(.+)$"
local icon = [[Interface\Icons\INV_Misc_Head_Dragon_01]]
local timer
local SOUND_PATH = "Interface\\AddOns\\Automatonex\\Sound\\sound1.ogg"  -- 定义音效路径

if GetLocale() == "zhCN" then
    config = {
        Alliance = {
            Onyxia = { name = "玛丁雷少校", yell = "向我们的英雄们致敬", msg = "【联盟】黑龙" },
            Nefarian = { name = "艾法希比元帅", yell = "黑石之王已经被干掉了", msg = "【联盟】奈法" },
        },
        Horde = {
            Onyxia = { name = "伦萨克", yell = "奥妮克希亚已经被斩杀了", msg = "【部落】黑龙" },
            Nefarian = { name = "萨鲁法尔大王", yell = "奈法利安被杀掉了", msg = "【部落】奈法" },
        }
    }
else
    config = {
        Alliance = {
            Onyxia = { name = "Major Mattingly", yell = "history has been made", msg = "【联盟】黑龙" },
            Nefarian = { name = "Field Marshal Afrasiabi", yell = "the Lord of Blackrock is slain", msg = "【联盟】奈法" },
        },
        Horde = {
            Onyxia = { name = "Overlord Runthak", yell = "Onyxia, has been slain", msg = "【部落】黑龙" },
            Nefarian = { name = "High Overlord Saurfang", yell = "NEFARIAN IS SLAIN", msg = "【部落】奈法" },
        }
    }
end

-- 自定义音效播放函数
local function PlayCustomSound()
    if Automaton_WorldBuffs.db.profile.sound then
        -- 使用WoW标准函数播放自定义音效
        PlaySoundFile(SOUND_PATH, "Master")
    end
end

function Automaton_WorldBuffs:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("WorldBuffs")
    Automaton:RegisterDefaults("WorldBuffs", "profile", {
        disabled = false,
        showbar = true,
        sound = true,
        guild = false,
    })
    Automaton:SetDisabledAsDefault(self, "WorldBuffs")
    self:RegisterOptions(self.options)
end

function Automaton_WorldBuffs:OnEnable()
    self:RegisterEvent("CHAT_MSG_MONSTER_YELL")
    self:RegisterEvent("CHAT_MSG_CHANNEL")
end

function Automaton_WorldBuffs:OnDisable()
    self:UnregisterAllEvents()
end

------------------------------
--      Event Handlers      --
------------------------------
-- 只监控自己阵容的NPC喊话
function Automaton_WorldBuffs:CHAT_MSG_MONSTER_YELL()
    if not self.faction then self.faction = UnitFactionGroup("player") end
    for name, info in pairs(config[self.faction]) do
        if arg2 == info.name and strfind(arg1, info.yell) then
            SendChatMessage('MPWB:' .. name .. ":" .. self.faction, 'CHANNEL', nil, GetChannelName("LFT"))
        end
    end
end

-- 提醒框架
local caution = CreateFrame("Frame", "AutomatonWorldBuffsCaution", UIParent)
caution.string = caution:CreateFontString("AutomatonWorldBuffsText", "BACKGROUND")
caution.string:SetPoint("CENTER", UIParent, "CENTER", 0, 260)
caution.string:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
caution.string:SetDrawLayer("ARTWORK")
caution.string:SetTextHeight(20)
caution:Hide()

-- 渐变效果变量
local isFadingOut = true

-- 计时器变量
local countdownTime = 0
local countdownActive = false
-- 倒计时文本前缀与上次显示的秒数：OnUpdate 原来每帧 GetText +
-- string.match 重拼前缀再 SetText，秒数没变时全是浪费，跳过。
local countdownPrefix = ""
local countdownLastSecond = nil

-- 渐变动画和倒计时逻辑
caution:SetScript("OnUpdate", function()
    if not caution:IsShown() then return end
    if not this.elapsed then this.elapsed = 0 end
    
    -- 处理颜色渐变
    if isFadingOut then
        this.elapsed = this.elapsed + arg1
    else
        this.elapsed = this.elapsed - arg1
    end
    if this.elapsed >= 1 then
        this.elapsed = 1
        isFadingOut = false
    elseif this.elapsed <= 0 then
        isFadingOut = true
        this.elapsed = 0
    end
    
    -- 处理倒计时
    if countdownActive then
        countdownTime = countdownTime - arg1
        if countdownTime <= 0 then  -- 修正倒计时结束条件（原10秒改为0秒更合理）
            countdownActive = false
            caution:Hide()
        end
        -- 更新倒计时文本（秒数没变时跳过 SetText；渐变色仍每帧设置，那是动画）
        local second = math.floor(countdownTime)
        if second ~= countdownLastSecond then
            countdownLastSecond = second
            caution.string:SetText(countdownPrefix .. "，还有" .. second .. "秒")
        end
    end
    
    caution.string:SetTextColor(this.elapsed, 1, 0, this.elapsed)
end)

function Automaton_WorldBuffs:CHAT_MSG_CHANNEL()
    if not self.faction then self.faction = UnitFactionGroup("player") end
    if string.lower(arg9) == "lft" then
        local _, _, name, faction = strfind(arg1, pattern)
        if name and faction and faction == self.faction then
            if timer and timer - GetTime() > 0 then return end
            timer = GetTime() + 2
            if self.db.profile.showbar then
                -- 设置倒计时并显示
                countdownTime = 18
                countdownActive = true
                local buffMsg = config[faction][name] and config[faction][name].msg or name
                countdownPrefix = "注意！" .. buffMsg .. " Buff倒计时"
                countdownLastSecond = math.floor(countdownTime)
                caution.string:SetText(countdownPrefix .. "，还有" .. countdownLastSecond .. "秒")
                caution:Show()
            end
            if self.db.profile.sound then
                PlayCustomSound()  -- 使用统一的音效播放函数
            end
            if self.db.profile.guild then
                local buffMsg = config[faction][name] and config[faction][name].msg or name
                SendChatMessage("注意！" .. buffMsg .. " Buff倒计时，还有18秒", "GUILD")
            end
        end
    end
end

-- 测试命令
SLASH_TESTWORLDBUFF1 = "/wbtest"
SlashCmdList["TESTWORLDBUFF"] = function(msg)
    local faction = UnitFactionGroup("player")
    local dragonType = msg and msg ~= "" and msg or "Onyxia"
    
    if config[faction] and config[faction][dragonType] then
        -- 设置倒计时并显示
        countdownTime = 18
        countdownActive = true
        local buffMsg = config[faction][dragonType].msg
        countdownPrefix = "注意！" .. buffMsg .. " Buff倒计时"
        countdownLastSecond = math.floor(countdownTime)
        caution.string:SetText(countdownPrefix .. "，还有" .. countdownLastSecond .. "秒")
        caution:Show()
        
        PlayCustomSound()  -- 测试命令也使用统一音效函数
        print("测试世界BUFF: " .. buffMsg)  -- 替换mprint为标准print
    else
        print("无效的龙头类型，请使用 Onyxia 或 Nefarian")  -- 替换mprint为标准print
    end
end