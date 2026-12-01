-- MovableFrames - 可移动界面插件
-- 让魔兽世界1.12版本的默认UI界面可以拖拽移动

-- 保存的变量
MovableFramesDB = {}

-- 可移动的界面列表
local MovableFramesList = {
    "PaperDollFrame",      -- 人物界面
    "PetPaperDollFrame",   -- 宠物界面
    "ReputationFrame",     -- 声望界面
    "SkillFrame",          -- 技能界面
    "HonorFrame",          -- 荣誉界面
    "QuestLogFrame",         -- 任务日志
    "SpellBookFrame",        -- 技能书
    "TalentFrame",           -- 天赋界面
    "FriendsFrame",          -- 好友界面
    "MailFrame",             -- 邮箱界面
    "TradeFrame",            -- 交易界面
    "BankFrame",             -- 银行界面
    "MerchantFrame",         -- 商人界面
    "GossipFrame",           -- 对话界面
    "QuestFrame",            -- 任务对话界面
    "TabardFrame",           -- 战袍界面
    "PetitionFrame",         -- 请愿书界面
    "ItemTextFrame",         -- 物品文本界面
    "LootFrame",             -- 拾取界面
    "InspectFrame",          -- 观察界面
    "CraftFrame",            -- 制造界面
    "TradeSkillFrame",       -- 专业技能界面
    "AuctionFrame",          -- 拍卖行界面
    "PetStableFrame",        -- 宠物栏界面
    "DressUpFrame",          -- 试穿界面
    "MacroFrame",            -- 宏界面
    "KeyBindingFrame",       -- 按键绑定界面
    "VideoOptionsFrame",     -- 视频选项界面
    "AudioOptionsFrame",     -- 音频选项界面
    "InterfaceOptionsFrame", -- 界面选项界面
    "ClassTrainerFrame",     -- 职业训练师界面
    "DQuestFrame",           -- DialogUI任务界面 
    "DGossipFrame",          -- DialogUI对话界面
    "LFTFrame",              -- 组队查找器界面
}


-- CharacterFrame的子界面列表（这些界面会遮挡主界面）
local CharacterFrameChildren = {
    PaperDollFrame = true,
    PetPaperDollFrame = true,
    ReputationFrame = true,
    SkillFrame = true,
    HonorFrame = true,
}

-- 恢复保存的位置（CharacterFrame 子界面拖动时存的是 CharacterFrame 的位置，
-- 这里按父框体恢复，否则保存的位置永远用不上；VARIABLES_LOADED 时也要走
-- 这里——保存的变量在 ADDON_LOADED 之后才加载，MakeFrameMovable 里那次
-- 恢复对登录时已存在的界面是空操作）
local function RestoreSavedPosition(frameName)
    local frame = getglobal(frameName)
    if not frame then return end
    local restoreFrame, restoreName = frame, frameName
    if CharacterFrameChildren[frameName] then
        local parentFrame = getglobal("CharacterFrame")
        if parentFrame then
            restoreFrame, restoreName = parentFrame, parentFrame:GetName()
        end
    end
    if MovableFramesDB[restoreName] then
        local data = MovableFramesDB[restoreName]
        if data.point and data.relativePoint and data.xOfs and data.yOfs then
            restoreFrame:ClearAllPoints()
            restoreFrame:SetPoint(data.point, UIParent, data.relativePoint, data.xOfs, data.yOfs)
        end
    end
end

-- 创建移动功能
local function MakeFrameMovable(frameName)
    local frame = getglobal(frameName)
    if not frame then return end

    -- 如果是CharacterFrame的子界面，拖动时实际拖动CharacterFrame
    local parentFrame = nil
    if CharacterFrameChildren[frameName] then
        parentFrame = getglobal("CharacterFrame")
    end

    -- 如果已经可移动，跳过
    if frame.isMovable then return end

    -- 设置为可移动
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame.isMovable = true

    -- 创建拖拽功能
    frame:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" then
            if parentFrame then
                parentFrame:StartMoving()
            else
                this:StartMoving()
            end
        end
    end)

    frame:SetScript("OnMouseUp", function()
        if arg1 == "LeftButton" then
            if parentFrame then
                parentFrame:StopMovingOrSizing()
                -- 保存位置
                local point, relativeTo, relativePoint, xOfs, yOfs = parentFrame:GetPoint()
                if not MovableFramesDB[parentFrame:GetName()] then
                    MovableFramesDB[parentFrame:GetName()] = {}
                end
                MovableFramesDB[parentFrame:GetName()].point = point
                MovableFramesDB[parentFrame:GetName()].relativePoint = relativePoint
                MovableFramesDB[parentFrame:GetName()].xOfs = xOfs
                MovableFramesDB[parentFrame:GetName()].yOfs = yOfs
            else
                this:StopMovingOrSizing()
                -- 保存位置
                local point, relativeTo, relativePoint, xOfs, yOfs = this:GetPoint()
                if not MovableFramesDB[this:GetName()] then
                    MovableFramesDB[this:GetName()] = {}
                end
                MovableFramesDB[this:GetName()].point = point
                MovableFramesDB[this:GetName()].relativePoint = relativePoint
                MovableFramesDB[this:GetName()].xOfs = xOfs
                MovableFramesDB[this:GetName()].yOfs = yOfs
            end
        end
    end)

    -- 恢复保存的位置（见 RestoreSavedPosition）
    RestoreSavedPosition(frameName)
end

-- 重置界面位置
local function ResetFramePosition(frameName)
    local frame = getglobal(frameName)
    if not frame then return end
    
    -- 清除保存的位置数据
    MovableFramesDB[frameName] = nil
    
    -- 重置到默认位置
    frame:ClearAllPoints()
    
    -- 根据不同界面设置默认位置
    if frameName == "QuestLogFrame" then
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    elseif frameName == "SpellBookFrame" then
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    else
        -- 默认居中
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- 斜杠命令处理
local function SlashCommandHandler(msg)
    local command = string.lower(msg or "")
    
    if command == "reset" or command == "重置" then
        -- 重置所有界面位置
        for _, frameName in ipairs(MovableFramesList) do
            ResetFramePosition(frameName)
        end
        DEFAULT_CHAT_FRAME:AddMessage("MovableFrames: 所有界面位置已重置")
    elseif command == "help" or command == "帮助" or command == "" then
        DEFAULT_CHAT_FRAME:AddMessage("MovableFrames 可移动界面插件:")
        DEFAULT_CHAT_FRAME:AddMessage("/mf reset - 重置所有界面位置")
        DEFAULT_CHAT_FRAME:AddMessage("/mf help - 显示帮助信息")
        DEFAULT_CHAT_FRAME:AddMessage("直接用鼠标左键拖拽界面即可移动")
    else
        DEFAULT_CHAT_FRAME:AddMessage("MovableFrames: 未知命令 '" .. command .. "'")
    end
end

-- 注册斜杠命令
SLASH_MOVABLEFRAMES1 = "/movableframes"
SLASH_MOVABLEFRAMES2 = "/mf"
SlashCmdList["MOVABLEFRAMES"] = SlashCommandHandler

-- 主要初始化函数
local function InitializeMovableFrames()
    -- 初始化保存的变量
    if not MovableFramesDB then
        MovableFramesDB = {}
    end
    
    -- 让所有指定的界面变为可移动
    for _, frameName in ipairs(MovableFramesList) do
        MakeFrameMovable(frameName)
    end
    
    DEFAULT_CHAT_FRAME:AddMessage("MovableFrames 已加载 - 输入 /mf help 查看帮助")
end

-- 前置声明：ADDON_LOADED 事件处理里要调它，定义在后面
local DelayedInitialization

-- 事件处理
local MovableFramesEventFrame = CreateFrame("Frame")
MovableFramesEventFrame:RegisterEvent("ADDON_LOADED")
MovableFramesEventFrame:RegisterEvent("VARIABLES_LOADED")

MovableFramesEventFrame:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == "MovableFrames" then
        InitializeMovableFrames()
    elseif event == "ADDON_LOADED" then
        -- 按需加载的界面（天赋/观察/拍卖行等）在首次打开时才出现，
        -- 2 秒定时器可能早停掉，这里靠 ADDON_LOADED 事件补做。
        DelayedInitialization()
    elseif event == "VARIABLES_LOADED" then
        -- 在变量加载后重新应用位置（子界面按父框体恢复，见 RestoreSavedPosition）
        for _, frameName in ipairs(MovableFramesList) do
            RestoreSavedPosition(frameName)
        end
    end
end)

-- 延迟初始化某些界面（因为它们可能在插件加载时还不存在）
DelayedInitialization = function()
    local madeMovable = 0
    for _, frameName in ipairs(MovableFramesList) do
        local frame = getglobal(frameName)
        if frame and not frame.isMovable then
            MakeFrameMovable(frameName)
            madeMovable = madeMovable + 1
        end
    end
    return madeMovable
end

-- 创建一个定时器来处理延迟初始化
local delayTimer = 0
local delayFrame = CreateFrame("Frame")
delayFrame:SetScript("OnUpdate", function()
    delayTimer = delayTimer + arg1
    if delayTimer >= 2 then -- 2秒后执行
        delayTimer = 0
        -- 一轮没有新界面可移动时停掉计时器，不再每 2 秒空转
        if DelayedInitialization() == 0 then
            delayFrame:SetScript("OnUpdate", nil)
        end
    end
end)