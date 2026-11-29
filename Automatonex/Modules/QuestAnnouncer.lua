assert(Automaton, "Automaton not found!")

local QuestAnnouncer = Automaton:NewModule("QuestAnnouncer")
QuestAnnouncer.modulename = "任务进度通告"
QuestAnnouncer.moduledesc = "任务进度小队通告"
QuestAnnouncer.options = {
    soloAnnounce = {
        type = "toggle",
        name = "单人时也通报",
        desc = "即使没有小队成员，也发送任务进度通报",
        get = function() return QuestAnnouncer.db.profile.soloAnnounce end,
        set = function(v) QuestAnnouncer.db.profile.soloAnnounce = v end,
    }
}

function QuestAnnouncer:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("QuestAnnouncer")
    Automaton:RegisterDefaults("QuestAnnouncer", "profile", {
        disabled = false,
        soloAnnounce = false, -- 默认关闭单人通报
    })
    Automaton:SetDisabledAsDefault(self, "QuestAnnouncer")
    self:RegisterOptions(self.options)
end

function QuestAnnouncer:OnEnable()
    self:Hook(UIErrorsFrame,"AddMessage")
end

function QuestAnnouncer:OnDisable()
    self:UnhookAll()
end


function FromatQuestsMsg(message)
    local strUnitname, strItemName, iNumItems, iNumNeeded
    local outstr = message
    -- 两个任务进度格式串都含 "%d/%d"：消息里没有 "/" 就不可能匹配，
    -- 先用一次纯文本查找挡掉绝大多数非任务错误消息，省掉两次 Deformat。
    if not string.find(message, "/", 1, true) then
        return message
    end
    -- 先试怪物击杀进度（游戏全局格式串，不分语言），不匹配再试物品收集进度
    strUnitname, iNumItems, iNumNeeded = Automaton.Deformat:Deformat(message, QUEST_MONSTERS_KILLED)
    if not strUnitname then
        strItemName, iNumItems, iNumNeeded = Automaton.Deformat:Deformat(message, QUEST_OBJECTS_FOUND)
    end

    if strUnitname or strItemName then
        local cnname = strItemName or strUnitname
        local lootcolor = "|cff00FFFF" 
        local stillneeded = iNumNeeded - iNumItems
        local result = ""
        
        -- 完成状态提示
        if stillneeded < 1 then
            result = "|cffFFFF00 已完成|r"
        end

        -- 构建输出字符串
        outstr = "|cffFFFF00任务进度：|r|cffffffff" .. cnname .. "|r " .. lootcolor .. iNumItems .. "/" ..
                iNumNeeded .. "|r" .. result
        
        -- 发送消息条件：有小队成员 或 开启了单人通报选项
        local hasParty = GetNumPartyMembers() > 0
        local soloAnnounce = QuestAnnouncer.db.profile.soloAnnounce
        if (hasParty or soloAnnounce) and outstr then        
            SendChatMessage(outstr, hasParty and "PARTY" or "SAY")
        end
        return outstr
    end
    return message
end

function QuestAnnouncer:AddMessage(f,message,a1,a2,a3,a4)
    message = FromatQuestsMsg(message)
    self.hooks[UIErrorsFrame].AddMessage(f,message,a1,a2,a3,a4)
end