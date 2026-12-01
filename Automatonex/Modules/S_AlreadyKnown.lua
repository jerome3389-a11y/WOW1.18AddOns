local COLOR = { r = 0.1, g = 1.0, b = 0.1 }

local tooltip = CreateFrame('GameTooltip')
tooltip:SetOwner(WorldFrame, 'ANCHOR_NONE')

local Automaton_AlreadyKnown = Automaton:NewModule("AlreadyKnown")
Automaton_AlreadyKnown.modulename = "已学物品标记"
Automaton_AlreadyKnown.moduledesc = "在拍卖行和商人界面标记已学物品和任务物品"
Automaton_AlreadyKnown.options = {}

local IsAlreadyKnown, IsQuest, CheckItemFlags
do
    local lines = {}
    for i = 1, 40 do
        lines[i] = tooltip:CreateFontString()
        tooltip:AddFontStrings(lines[i], tooltip:CreateFontString())
    end

    -- 一次提示框扫描同时判断“已学”和“任务物品”：原来商人页每件物品
    -- 建两次提示框（IsAlreadyKnown + IsQuest 各一次），结果完全相同。
    function CheckItemFlags(itemLink)
        if (not itemLink) then return false, false end

        tooltip:ClearLines()
        local item = gsub(itemLink, ".*(item:%d+:%d+:%d+:%d+).*", "%1", 1)
        tooltip:SetHyperlink(item)
        local known, quest = false, false
        for i = 1, tooltip:NumLines() do
            local text = lines[i]:GetText()
            if (text == ITEM_SPELL_KNOWN) then
                known = true
            elseif (text == ITEM_BIND_QUEST) then
                quest = true
            end
            if known and quest then break end
        end
        return known, quest
    end

    function IsAlreadyKnown(itemLink)
        local known = CheckItemFlags(itemLink)
        return known or nil
    end

    function IsQuest(itemLink)
        local _, quest = CheckItemFlags(itemLink)
        return quest or nil
    end
end

function Automaton_AlreadyKnown:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("AlreadyKnown")
    Automaton:RegisterDefaults("AlreadyKnown", "profile", {
        disabled = false,
    })
    Automaton:SetDisabledAsDefault(self, "AlreadyKnown")
    self:RegisterOptions(self.options)
end

function Automaton_AlreadyKnown:OnEnable()
    -- hooksecurefunc 只是 !MyLib 的垫片，不是 Blizzard 1.12 的 API；没加载 !MyLib 时静默跳过
    if not hooksecurefunc then return end
    -- 拍卖行钩子
    hooksecurefunc("AuctionFrame_LoadUI", function()
        if AuctionFrameBrowse_Update then
            hooksecurefunc("AuctionFrameBrowse_Update", function()
                local numItems = GetNumAuctionItems('list')
                local offset = FauxScrollFrame_GetOffset(BrowseScrollFrame)

                for i = 1, NUM_BROWSE_TO_DISPLAY do
                    local index = offset + i
                    if (index > numItems) then return end

                    local texture = _G['BrowseButton' .. i .. 'ItemIconTexture']
                    if (texture and texture:IsShown()) then
                        local _, _, _, _, canUse = GetAuctionItemInfo('list', index)
                        if (canUse and IsAlreadyKnown(GetAuctionItemLink('list', index))) then
                            texture:SetVertexColor(COLOR.r, COLOR.g, COLOR.b)
                        else
                            -- 按钮会被复用：未识别时把顶点色重置回白色，避免残留绿色
                            texture:SetVertexColor(1, 1, 1)
                        end
                    end
                end
            end)
        end
    end)

    -- 商人钩子
    hooksecurefunc("MerchantFrame_Update", function()
        local numItems = GetMerchantNumItems()

        for i = 1, MERCHANT_ITEMS_PER_PAGE do
            local index = (MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE + i
            if (index > numItems) then return end

            local merchantButton = _G['MerchantItem' .. i]
            local itemButton = _G['MerchantItem' .. i .. 'ItemButton']
            if (itemButton and itemButton:IsShown()) then
                local _, _, _, _, numAvailable, isUsable = GetMerchantItemInfo(index)
                local itemLink = GetMerchantItemLink(index)
                local known, quest = false, false
                if isUsable then
                    known, quest = CheckItemFlags(itemLink)
                end
                if (known) then
                    local r, g, b = COLOR.r, COLOR.g, COLOR.b
                    if (numAvailable == 0) then
                        r, g, b = r * 0.5, g * 0.5, b * 0.5
                    end
                    SetItemButtonNameFrameVertexColor(merchantButton, r, g, b)
                    SetItemButtonSlotVertexColor(merchantButton, r, g, b)
                    SetItemButtonTextureVertexColor(itemButton, r, g, b)
                    SetItemButtonNormalTextureVertexColor(itemButton, r, g, b)
                end
                if (quest) then
                    SetItemButtonNameFrameVertexColor(merchantButton, 1, 1, 0)
                    SetItemButtonSlotVertexColor(merchantButton, 1, 1, 0)
                    SetItemButtonTextureVertexColor(itemButton, 1, 1, 0)
                    SetItemButtonNormalTextureVertexColor(itemButton, 1, 1, 0)
                end
                if (isUsable and not known and not quest) then
                    -- 按钮会被复用：未识别时把顶点色重置回白色，避免残留绿色/黄色；
                    -- 不可用的物品暴雪已涂成红色（每帧重涂），这里绝不能盖成白色。
                    SetItemButtonNameFrameVertexColor(merchantButton, 1, 1, 1)
                    SetItemButtonSlotVertexColor(merchantButton, 1, 1, 1)
                    SetItemButtonTextureVertexColor(itemButton, 1, 1, 1)
                    SetItemButtonNormalTextureVertexColor(itemButton, 1, 1, 1)
                end
            end
        end
    end)
end

function Automaton_AlreadyKnown:OnDisable()
    -- 可以在这里添加禁用时的清理逻辑
end