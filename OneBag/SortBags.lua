-- Author: shirsig	修改：班纳, 凡人
local _G, _M = getfenv(0), {}
setfenv(1, setmetatable(_M, {__index=_G}))

CreateFrame('GameTooltip', 'SortBagsTooltip', nil, 'GameTooltipTemplate')

-- A22: tooltip-derived item properties, keyed by the full item link
-- (enchant/suffix included). Static properties never change; charges are
-- the only mutable part, and any charge change fires BAG_UPDATE, which
-- clears the cache. Caveat: two stacks of one charge-item with different
-- charges in a single sort pass share the first stack's value (sort
-- order only, the items themselves are untouched).
SortBags_TooltipInfoCache = {};
local SortBags_CacheFrame = CreateFrame("Frame");
SortBags_CacheFrame:RegisterEvent("BAG_UPDATE");
SortBags_CacheFrame:SetScript("OnEvent", function()
	SortBags_TooltipInfoCache = {};
end);

local CONTAINERS

function _G.Clean_Up(containers, reverse)
	if containers == 'bags' then
		CONTAINERS = {0, 1, 2, 3, 4}
	elseif containers == 'bank' then
		CONTAINERS = {-1, 5, 6, 7, 8, 9, 10}
	else
		error()
	end
	SortBagsRightToLeft = reverse
	Start()
end

local function set(...)
	local t = {}
	for i = 1, arg.n do
		t[arg[i]] = true
	end
	return t
end

local function union(...)
	local t = {}
	for i = 1, arg.n do
		for k in arg[i] do
			t[k] = true
		end
	end
	return t
end

-- 返回类型
-- 1武器,2护甲,3容器,4消耗品,5商品,6弹药,7箭袋,8配方,9材料,10其他
local ITEM_TYPES = {GetAuctionItemClasses()}

-- 特殊物品
local SPECIAL = set(5462, 9173, 17056, 13347, 11511)

-- 道具(如祖尔法拉克之锤)
local KEYS = set(9240, 17191, 13544, 12324, 16309, 12384, 20402)

--工具(如剥皮刀)
local TOOLS = set(6218, 6339, 11130, 11145, 16207, 5060, 7005, 12709, 19727, 5956, 2901, 6219, 10498, 9149, 15846, 6256, 6365, 6366, 6367, 12225, 19022, 19970)

-- 附魔
local ENCHANTING_MATERIALS = set(
	-- 魔尘
	10940, 11083, 11137, 11176, 16204,
	-- 精华
	10938, 10939, 10998, 11082, 11134, 11135, 11174, 11175, 16202, 16203,
	-- 碎片
	10978, 11084, 11138, 11139, 11177, 11178, 14343, 14344,
	-- 连结水晶
	20725
)

-- 草药
local HERBS = set(765, 785, 2447, 2449, 2450, 2452, 2453, 3355, 3356, 3357, 3358, 3369, 3818, 3819, 3820, 3821, 4625, 8153, 8831, 8836, 8838, 8839, 8845, 8846, 13463, 13464, 13465, 13466, 13467, 13468)

-- 种子
local SEEDS = set(17034, 17035, 17036, 17037, 17038)

-- 容器
local CLASSES = {
	-- 箭袋
	{
		containers = {2101, 5439, 7278, 11362, 3573, 3605, 7371, 8217, 2662, 19319, 18714},
		items = set(2512, 2515, 3030, 3464, 9399, 11285, 12654, 18042, 19316),
	},
	-- 弹药包
	{
		containers = {2102, 5441, 7279, 11363, 3574, 3604, 7372, 8218, 2663, 19320},
		items = set(2516, 2519, 3033, 3465, 4960, 5568, 8067, 8068, 8069, 10512, 10513, 11284, 11630, 13377, 15997, 19317),
	},
	-- 灵魂袋
	{
		containers = {22243, 22244, 21340, 21341, 21342},
		items = set(6265),
	},
	-- 附魔包
	{
		containers = {22246, 22248, 22249},
		items = union(
			ENCHANTING_MATERIALS,
			-- 附魔棒
			set(6218, 6339, 11130, 11145, 16207)
		),
	},
	-- 草药袋
	{
		containers = {22250, 22251, 22252},
		items = union(HERBS, SEEDS)
	},
}

local model, itemStacks, itemClasses, itemSortKeys

do
	local f = CreateFrame("Frame", "Clean_UpFrame", UIParent)
	f:Hide()

	local timeout
	local complete = false

	local delay = 0
	local currentIndex = 1
	local sourceIndex = 1
	local sourceCount = 0
	local modelLength = 0

	local waitSrc, waitDst

	local MoveWithDelay, SortWithDelay

	function Start()
		if f:IsShown() then return end
		--print("开始整理")
		Initialize()
		timeout = GetTime() + 7
		currentIndex = 1
		modelLength = getTableLength(model)
		complete = false
		Stack()
		f:Show()
	end

	function getTableLength(t)
		local length = 0
		for _, i in t do
			length = length + 1
		end
		return length
	end

	MoveWithDelay = function(sources, dst)
		if sourceIndex <= sourceCount then
			local src = sources[sourceIndex]
			-- 开始移动物品
			Move(src, dst)
		else
			-- print("MoveWithDelay sort")
			SortWithDelay()  -- 继续下一个排序
		end
	end

        SortWithDelay = function()
            if currentIndex <= modelLength then
                local dst = model[currentIndex]
			currentIndex = currentIndex + 1
                if dst.targetItem and (dst.item ~= dst.targetItem or dst.count < dst.targetCount) then
                    local sources, rank = {}, {}
                    for _, src in model do
                        if src.item == dst.targetItem
                            and src ~= dst
                            and not (dst.item and src.class and src.class ~= itemClasses[dst.item])
                            and not (src.targetItem and src.item == src.targetItem and src.count <= src.targetCount)
                        then
                            rank[src] = abs(src.count - dst.targetCount + (dst.item == dst.targetItem and dst.count or 0))
                            tinsert(sources, src)
                        end
                    end

                    sort(sources, function(a, b) return rank[a] < rank[b] end)
                    sourceCount = getn(sources)
                    
				if sources then
					sourceIndex = 1
					MoveWithDelay(sources, dst)  -- 开始第一个移动
				else
					print("empty sort")
					SortWithDelay()  -- 继续下一个排序
				end
                else
				-- print("else sort")
				SortWithDelay()  -- 继续下一个排序
			end
		else
			complete = true
            end
        end

	f:SetScript('OnUpdate', function()
		if complete then
			--print("结束整理")
			f:Hide()
			return
		end

		local _, _, lag = GetNetStats()
		lag = (lag or 0) / 1000
		if lag >= 0.1 then
			lag = 0.1
		end
		delay = delay - arg1
		if delay <= 0 then
			-- 这个是间隔时间，0.5就是0.5秒，1就是1秒，你想间隔多少秒，就改多少秒
			delay = lag  -- 重置延时
			-- 排序，移动
			SortWithDelay()
		end
	end)
end

do
	local typeKeyCache, subTypeKeyCache, invTypeKeyCache = {}, {}, {}

	local function key(table, value)
		for k, v in table do
			if v == value then
				return k
			end
		end
	end

	function ItemTypeKey(itemClass)
		local cacheKey = itemClass or ""
		local cached = typeKeyCache[cacheKey]
		if cached ~= nil then return cached end
		local result = key(ITEM_TYPES, itemClass) or 0
		typeKeyCache[cacheKey] = result
		return result
	end

	-- 返回物品子类
	function ItemSubTypeKey(itemClass, itemSubClass)
		local cacheKey = (itemClass or "") .. "\001" .. (itemSubClass or "")
		local cached = subTypeKeyCache[cacheKey]
		if cached ~= nil then return cached end
		local result = key({GetAuctionItemSubClasses(ItemTypeKey(itemClass))}, itemSubClass) or 0
		subTypeKeyCache[cacheKey] = result
		return result
	end

	function ItemInvTypeKey(itemClass, itemSubClass, itemSlot)
		local cacheKey = (itemClass or "") .. "\001" .. (itemSubClass or "") .. "\001" .. (itemSlot or "")
		local cached = invTypeKeyCache[cacheKey]
		if cached ~= nil then return cached end
		local result = key({GetAuctionInvTypes(ItemTypeKey(itemClass), ItemSubTypeKey(itemClass, itemSubClass))}, itemSlot) or 0
		invTypeKeyCache[cacheKey] = result
		return result
	end
end

function LT(a, b)
	local i = 1
	while true do
		if a[i] and b[i] and a[i] ~= b[i] then
			return a[i] < b[i]
		elseif not a[i] and b[i] then
			return true
		elseif not b[i] then
			return false
		end
		i = i + 1
	end
end

function Move(src, dst)
    local texture, _, srcLocked = GetContainerItemInfo(src.container, src.position)
    local _, _, dstLocked = GetContainerItemInfo(dst.container, dst.position)
    
	if texture and not srcLocked and not dstLocked then
		ClearCursor()
       	PickupContainerItem(src.container, src.position)
		PickupContainerItem(dst.container, dst.position)

		if src.item == dst.item then
			local count = min(src.count, itemStacks[dst.item] - dst.count)
			src.count = src.count - count
			dst.count = dst.count + count
			if src.count == 0 then
				src.item = nil
			end
		else
			src.item, dst.item = dst.item, src.item
			src.count, dst.count = dst.count, src.count
		end

		return true
    end
end

-- ITEM_SPELL_CHARGES_P1 是固定格式串，充能匹配模式只算一次（原来每件物品都算两次 gsub）
local chargesPattern = '^' .. gsub(gsub(ITEM_SPELL_CHARGES_P1, '%%d', '(%%d+)'), '%%%d+%$d', '(%%d+)') .. '$'
local tooltipTextLines = {}

function TooltipInfo(container, position, link)
	local cached = link and SortBags_TooltipInfoCache[link];
	if (cached) then
		return cached[1], cached[2], cached[3], cached[4], cached[5], cached[6];
	end

	SortBagsTooltip:SetOwner(UIParent, 'ANCHOR_NONE')
	SortBagsTooltip:ClearLines()

	if container == BANK_CONTAINER then
		SortBagsTooltip:SetInventoryItem('player', BankButtonIDToInvSlotID(position))
	else
		SortBagsTooltip:SetBagItem(container, position)
	end

	local charges, usable, soulbound, quest, conjured, mount
	for i = 1, SortBagsTooltip:NumLines() do
		local textLine = tooltipTextLines[i] or getglobal('SortBagsTooltipTextLeft' .. i)
		tooltipTextLines[i] = textLine
		local text = textLine:GetText() or ""

		local _, _, chargeString = strfind(text, chargesPattern)
		if chargeString then
			charges = tonumber(chargeString)
		elseif strfind(text, '^' .. ITEM_SPELL_TRIGGER_ONUSE) then
			usable = true
		elseif text == ITEM_SOULBOUND then
			soulbound = true
		elseif text == ITEM_BIND_QUEST then
			quest = true
		elseif text == ITEM_CONJURED then
			conjured = true
		elseif strfind(text, "需要骑术") then
			mount = true			
		end
	end

	local result = { charges or 1, usable, soulbound, quest, conjured, mount };
	if (link) then SortBags_TooltipInfoCache[link] = result; end
	return result[1], result[2], result[3], result[4], result[5], result[6];
end

function Sort()
	local complete = true

	for _, dst in model do
		if dst.targetItem and (dst.item ~= dst.targetItem or dst.count < dst.targetCount) then
			complete = false

			local sources, rank = {}, {}

			for _, src in model do
				if src.item == dst.targetItem
					and src ~= dst
					and not (dst.item and src.class and src.class ~= itemClasses[dst.item])
					and not (src.targetItem and src.item == src.targetItem and src.count <= src.targetCount)
				then
					rank[src] = abs(src.count - dst.targetCount + (dst.item == dst.targetItem and dst.count or 0))
					tinsert(sources, src)
				end
			end

			sort(sources, function(a, b) return rank[a] < rank[b] end)

			for _, src in sources do
				if Move(src, dst) then
					break
				end
			end
		end
	end

	return complete
end

function Stack()
	for _, src in model do
		if src.item and src.count < itemStacks[src.item] and src.item ~= src.targetItem then
			for _, dst in model do
				if dst ~= src and dst.item and dst.item == src.item and dst.count < itemStacks[dst.item] and dst.item ~= dst.targetItem then
					Move(src, dst)
				end
			end
		end
	end
end

do
	local counts

	local function insert(t, v)
		tinsert(t, v)
	end

	local function assign(slot, item)
		if counts[item] > 0 then
			local count
			if SortBagsRightToLeft and mod(counts[item], itemStacks[item]) ~= 0 then
				count = mod(counts[item], itemStacks[item])
			else
				count = min(counts[item], itemStacks[item])
			end
			slot.targetItem = item
			slot.targetCount = count
			counts[item] = counts[item] - count
			return true
		end
	end

	function Initialize()
		model, counts, itemStacks, itemClasses, itemSortKeys = {}, {}, {}, {}, {}

		for _, container in CONTAINERS do
			local class = ContainerClass(container)
			for position = 1, GetContainerNumSlots(container) do
				local slot = {container=container, position=position, class=class}
				local item = Item(container, position)
				if item then
					local _, count = GetContainerItemInfo(container, position)
					slot.item = item
					slot.count = count
					counts[item] = (counts[item] or 0) + count
				end
				insert(model, slot)
			end
		end

		-- 倒序时逐个前插是 O(n^2)；先顺序追加再一次反转，最终顺序与原来完全一致
		if not SortBagsRightToLeft then
			local n = getn(model)
			for i = 1, floor(n / 2) do
				model[i], model[n - i + 1] = model[n - i + 1], model[i]
			end
		end

		local free = {}
		for item, count in counts do
			local stacks = ceil(count / itemStacks[item])
			free[item] = stacks
			if itemClasses[item] then
				free[itemClasses[item]] = (free[itemClasses[item]] or 0) + stacks
			end
		end
		for _, slot in model do
			if slot.class and free[slot.class] then
				free[slot.class] = free[slot.class] - 1
			end
		end

		local items = {}
		for item in counts do
			tinsert(items, item)
		end
		sort(items, function(a, b) return LT(itemSortKeys[a], itemSortKeys[b]) end)

		for _, slot in model do
			if slot.class then
				for _, item in items do
					if itemClasses[item] == slot.class and assign(slot, item) then
						break
					end
				end
			else
				for _, item in items do
					if (not itemClasses[item] or free[itemClasses[item]] > 0) and assign(slot, item) then
						if itemClasses[item] then
							free[itemClasses[item]] = free[itemClasses[item]] - 1
						end
						break
					end
				end
			end
		end
	end
end

function ContainerClass(container)
	if container ~= 0 and container ~= BANK_CONTAINER then
		local name = GetBagName(container)
		if name then		
			for class, info in CLASSES do
				for _, itemID in info.containers do
					if name == GetItemInfo(itemID) then
						return class
					end
				end	
			end
		end
	end
end

function Item(container, position)
	local link = GetContainerItemLink(container, position)
	if link then
		local _, _, itemID, enchantID, suffixID, uniqueID = strfind(link, 'item:(%d+):(%d*):(%d*):(%d*)')
		itemID = tonumber(itemID)
		local _, _, quality, _, type, subType, stack, invType = GetItemInfo(itemID)
		if not quality then return end
		local charges, usable, soulbound, quest, conjured, mount = TooltipInfo(container, position, link)

		local sortKey = {}

		-- 炉石
		if itemID == 6948 then
			tinsert(sortKey, 1)

		-- 坐骑
		elseif mount then
			tinsert(sortKey, 2)

		-- 特殊物品
		elseif SPECIAL[itemID] then
			tinsert(sortKey, 3)

		-- 道具(如祖尔法拉克之锤)
		elseif KEYS[itemID] then
			tinsert(sortKey, 4)

		-- 工具(如剥皮刀)
		elseif TOOLS[itemID] then
			tinsert(sortKey, 5)

		-- 灵魂石
		elseif itemID == 6265 then
			tinsert(sortKey, 14)

		-- 魔法制造的物品
		elseif conjured then
			tinsert(sortKey, 15)

		-- 灵魂绑定物品
		elseif soulbound then
			tinsert(sortKey, 6)

		-- 材料
		elseif type == ITEM_TYPES[9] then
			tinsert(sortKey, 7)

		-- 任务物品
		elseif quest then
			tinsert(sortKey, 9)

		-- 消耗品
		elseif usable and type ~= ITEM_TYPES[1] and type ~= ITEM_TYPES[2] and type ~= ITEM_TYPES[8] or type == ITEM_TYPES[4] then
			tinsert(sortKey, 8)

		-- 附魔物品
		elseif ENCHANTING_MATERIALS[itemID] then
			tinsert(sortKey, 11)

		-- 草药
		elseif HERBS[itemID] then
			tinsert(sortKey, 12)

		-- 蓝色、紫色等高质量物品
		elseif quality > 1 then
			tinsert(sortKey, 10)

		-- 白色物品
		elseif quality == 1 then
			tinsert(sortKey, 13)

		-- 灰色物品
		elseif quality == 0 then
			tinsert(sortKey, 14)
		end
		
		tinsert(sortKey, ItemTypeKey(type))
		tinsert(sortKey, ItemInvTypeKey(type, subType, invType))
		tinsert(sortKey, ItemSubTypeKey(type, subType))
		tinsert(sortKey, -quality)
		tinsert(sortKey, itemID)
		tinsert(sortKey, (SortBagsRightToLeft and 1 or -1) * charges)
		tinsert(sortKey, suffixID)
		tinsert(sortKey, enchantID)
		tinsert(sortKey, uniqueID)

		local key = format('%s:%s:%s:%s:%s:%s', itemID, enchantID, suffixID, uniqueID, charges, (soulbound and 1 or 0))

		itemStacks[key] = stack
		itemSortKeys[key] = sortKey

		for class, info in CLASSES do
			if info.items[itemID] then
				itemClasses[key] = class
				break
			end
		end

		return key
	end
end
