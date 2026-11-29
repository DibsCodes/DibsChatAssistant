-- Reads the chat windows as they are now.
--
-- A profile looks like:
-- {
--   created, updated = time(),
--   channels = { { num = 1, name = "General" }, { num = 2, name = "Trade" }, ... }, -- channels you had joined
--   windows = {
--     [1] = { name = "General", docked = 1, messages = { "SAY", "GUILD", ... }, channels = { "General", ... } },
--     [4] = { name = "Loot", docked = false, messages = { "LOOT" }, channels = {},
--             point = "BOTTOMRIGHT", x = -0.02, y = 0.1, width = 400, height = 180 },
--   },
-- }
-- A window missing from `windows` is closed. `docked` is the window's place in the tab row, or false
-- when it floats on its own. Position and size are kept only for floating windows (point and offsets
-- in the game's own format, fractions of the screen).

local _, DCA = ...

local function GetWindowInfo(id)
	if FCF_GetChatWindowInfo then
		return FCF_GetChatWindowInfo(id)
	end
	return GetChatWindowInfo(id)
end

function DCA:GetChatFrame(id)
	return _G["ChatFrame" .. id]
end

function DCA:IsWindowOpen(id)
	if FCF_IsChatWindowIndexActive then
		return FCF_IsChatWindowIndexActive(id) and true or false
	end
	local shown = select(7, GetWindowInfo(id))
	local frame = self:GetChatFrame(id)
	return (shown or (frame and frame.isDocked)) and true or false
end

function DCA:IsCombatLog(id)
	local frame = self:GetChatFrame(id)
	if IsCombatLog and frame then
		return IsCombatLog(frame) and true or false
	end
	return id == 2
end

-- Built-in windows (General, Combat Log, Voice) can't be closed the normal way, only hidden.
function DCA:IsBuiltin(id)
	local frame = self:GetChatFrame(id)
	if IsBuiltinChatWindow and frame then
		return IsBuiltinChatWindow(frame) and true or false
	end
	return id <= 2
end

-- Window id -> place in the tab row.
function DCA:GetDockOrder()
	local order = {}
	if GENERAL_CHAT_DOCK and FCFDock_GetChatFrames then
		for index, frame in ipairs(FCFDock_GetChatFrames(GENERAL_CHAT_DOCK)) do
			order[frame:GetID()] = index
		end
	end
	return order
end

function DCA:GetWindowName(id)
	return self:Readable((GetWindowInfo(id)))
end

-- Message groups a window shows ("SAY", "GUILD", "LOOT" ...).
function DCA:GetWindowMessages(id)
	local list = {}
	for _, group in ipairs({ GetChatWindowMessages(id) }) do
		if type(group) == "string" then
			list[#list + 1] = group
		end
	end
	return list
end

-- Numbered channels a window shows, by name ("General", "Trade", "MyChannel" ...).
function DCA:GetWindowChannels(id)
	local list = {}
	local values = { GetChatWindowChannels(id) }
	for i = 1, #values, 2 do
		local name = values[i]
		if type(name) == "string" and name ~= "" then
			list[#list + 1] = name
		end
	end
	return list
end

-- The channels you are in, in number order.
function DCA:GetJoinedChannels()
	local list = {}
	local values = { GetChannelList() }
	for i = 1, #values, 3 do
		local num, name = values[i], values[i + 1]
		if type(num) == "number" and type(name) == "string" then
			list[#list + 1] = { num = num, name = name }
		end
	end
	table.sort(list, function(a, b) return a.num < b.num end)
	return list
end

-- The main window's place, in the same form the game uses for floating windows: the nearest screen
-- corner, offsets as fractions of the screen, and size.
function DCA:GetMainPlacement()
	local frame = ChatFrame1
	local left, bottom, width, height = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
	if not (left and bottom and width and height) then
		return nil
	end
	local screenWidth, screenHeight = GetScreenWidth(), GetScreenHeight()
	local horiz, vert, x, y
	if left + width / 2 > screenWidth / 2 then
		horiz, x = "RIGHT", (left + width - screenWidth) / screenWidth
	else
		horiz, x = "LEFT", left / screenWidth
	end
	if bottom + height / 2 > screenHeight / 2 then
		vert, y = "TOP", (bottom + height - screenHeight) / screenHeight
	else
		vert, y = "BOTTOM", bottom / screenHeight
	end
	return vert .. horiz, x, y, math.floor(width + 0.5), math.floor(height + 0.5)
end

function DCA:Capture()
	local now = time()
	local profile = { created = now, updated = now, windows = {}, channels = self:GetJoinedChannels() }
	local dock = self:GetDockOrder()

	for id = 1, self.MAX_WINDOWS do
		local frame = self:GetChatFrame(id)
		if frame and (id == 1 or self:IsWindowOpen(id)) then
			local window = {
				name = self:GetWindowName(id),
				docked = dock[id] or false,
				messages = self:GetWindowMessages(id),
				channels = self:GetWindowChannels(id),
			}
			if id == 1 then
				window.docked = 1 -- the main window always leads the tab row
				-- Its place and size belong to Edit Mode, so read them off the frame itself.
				local point, x, y, width, height = self:GetMainPlacement()
				if point then
					window.point, window.x, window.y, window.width, window.height = point, x, y, width, height
				end
			end
			if not window.docked then
				local point, x, y = GetChatWindowSavedPosition(id)
				local width, height = GetChatWindowSavedDimensions(id)
				if point then
					window.point, window.x, window.y = point, x, y
				end
				if width and height and width > 0 and height > 0 then
					window.width, window.height = width, height
				end
			end
			profile.windows[id] = window
		end
	end
	return profile
end

-- Text for the window --------------------------------------------------------------------------

local function MessageLabel(group)
	local label = _G[group]
	if type(label) == "string" and label ~= "" and not label:find("%%") then
		return label
	end
	return (group:lower():gsub("_", " "):gsub("^%l", string.upper))
end

local function PointLabel(point)
	local labels = {
		TOPLEFT = "top left", TOPRIGHT = "top right", BOTTOMLEFT = "bottom left", BOTTOMRIGHT = "bottom right",
		TOP = "top", BOTTOM = "bottom", LEFT = "left", RIGHT = "right", CENTER = "middle",
	}
	return labels[point] or (point and point:lower()) or "where you left it"
end

-- What the window lists for one chat window: where it is, its channels, what it shows.
function DCA:DescribeWindow(id, window)
	local where
	if id == 1 and window.width then
		where = ("Main window · %s · %d × %d"):format(PointLabel(window.point), window.width, window.height)
	elseif window.docked then
		where = ("Tab %d"):format(window.docked)
	elseif window.width then
		where = ("Floating · %s · %d × %d"):format(PointLabel(window.point), window.width, window.height)
	else
		where = "Floating"
	end

	if self:IsCombatLog(id) then
		return { where = where, combatLog = true }
	end
	local messages = {}
	for _, group in ipairs(window.messages or {}) do
		messages[#messages + 1] = MessageLabel(group)
	end
	return {
		where = where,
		channels = #(window.channels or {}) > 0 and table.concat(window.channels, ", ") or nil,
		shows = #messages > 0 and table.concat(messages, ", ") or nil,
	}
end

-- The joined channels as "1. General  ·  2. Trade".
function DCA:DescribeChannels(profile)
	local joined = {}
	for _, channel in ipairs(profile.channels or {}) do
		joined[#joined + 1] = ("%d. %s"):format(channel.num, channel.name)
	end
	return #joined > 0 and table.concat(joined, "  ·  ") or nil
end
