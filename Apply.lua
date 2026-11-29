-- Sets the chat windows to match a profile, and checks them at login.
--
-- DCA:Apply(profile, { dry = true }) changes nothing and only counts what differs.
-- DCA:Apply(profile, { channelsOnly = true }) only redoes window channels and message types, for the
-- later passes after joining channels (joins reach the server a moment later).

local _, DCA = ...

local function Upper(list)
	local set = {}
	for _, value in ipairs(list or {}) do
		set[value:upper()] = value
	end
	return set
end

local function Near(a, b, slack)
	return a and b and math.abs(a - b) <= slack
end

-- Zone channels (General, Trade, LocalDefense ...) are joined by the game as you move around; asking
-- for them by hand outside the right zone would make a new custom channel with that name instead.
local function ServerChannelSet()
	local set = {}
	if EnumerateServerChannels then
		for _, name in ipairs({ EnumerateServerChannels() }) do
			if type(name) == "string" then
				set[name:upper()] = true
			end
		end
	end
	for _, name in ipairs({ "General", "Trade", "LocalDefense", "WorldDefense", "LookingForGroup", "GuildRecruitment", "Services", "NewcomerChat" }) do
		set[name:upper()] = true
	end
	return set
end

function DCA:IsChannelJoined(name)
	local num = GetChannelName(name)
	return type(num) == "number" and num > 0
end

local function CanJoinByHand(name, serverSet)
	if name:find("^Community:") then -- community streams come from the Communities window
		return false
	end
	return not serverSet[name:upper()]
end

-- Channels you were in when the profile was saved, that you are not in now and can join by hand.
-- (A window can also list channels you aren't in, such as Trade outside a city; those are left be.)
function DCA:GetMissingChannels(profile)
	local missing, seen = {}, {}
	local serverSet = ServerChannelSet()
	for _, channel in ipairs(profile.channels or {}) do
		local name = channel.name
		if type(name) == "string" and not seen[name:upper()] then
			seen[name:upper()] = true
			if not self:IsChannelJoined(name) and CanJoinByHand(name, serverSet) then
				missing[#missing + 1] = name
			end
		end
	end
	return missing
end

-- Opening, closing and docking ------------------------------------------------------------------

local function ShowWindow(frame, id)
	SetChatWindowShown(id, true)
	if FCF_CheckShowChatFrame then
		FCF_CheckShowChatFrame(frame)
		FCF_CheckShowChatFrame(_G[frame:GetName() .. "Tab"])
	else
		frame:Show()
		_G[frame:GetName() .. "Tab"]:Show()
	end
end

local function CloseWindow(self, frame, id)
	if self:IsBuiltin(id) then
		-- The combat log and voice windows are hidden rather than closed, as the game does.
		if frame.isDocked then
			FCF_UnDockFrame(frame)
		end
		frame:Hide()
		_G[frame:GetName() .. "Tab"]:Hide()
		SetChatWindowShown(id, false)
	else
		FCF_Close(frame)
	end
end

-- Puts the docked windows in the profile's tab order, ChatFrame1 first.
local function FixDock(self, profile, dry)
	local wanted = {}
	for id, window in pairs(profile.windows) do
		if window.docked and id ~= 1 then
			wanted[#wanted + 1] = { id = id, place = window.docked }
		end
	end
	table.sort(wanted, function(a, b)
		if a.place ~= b.place then
			return a.place < b.place
		end
		return a.id < b.id
	end)

	local current = {}
	for _, frame in ipairs(FCFDock_GetChatFrames(GENERAL_CHAT_DOCK)) do
		if frame:GetID() ~= 1 then
			current[#current + 1] = frame:GetID()
		end
	end

	local same = #current == #wanted
	for i = 1, #wanted do
		if not same or current[i] ~= wanted[i].id then
			same = false
			break
		end
	end
	if same then
		return 0
	end
	if dry then
		return 1
	end

	local selected = FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
	for _, id in ipairs(current) do
		FCF_UnDockFrame(self:GetChatFrame(id))
	end
	for index, entry in ipairs(wanted) do
		local frame = self:GetChatFrame(entry.id)
		ShowWindow(frame, entry.id)
		FCF_DockFrame(frame, index + 1, false)
	end
	if selected and selected.isDocked then
		FCFDock_SelectWindow(GENERAL_CHAT_DOCK, selected)
	else
		FCFDock_SelectWindow(GENERAL_CHAT_DOCK, ChatFrame1)
	end
	FCF_DockUpdate()
	return 1
end

local function FixPosition(frame, id, window, force, dry)
	if not window.point then
		return 0
	end
	local point, x, y = GetChatWindowSavedPosition(id)
	local width, height = GetChatWindowSavedDimensions(id)
	local samePlace = point == window.point and Near(x, window.x, 0.001) and Near(y, window.y, 0.001)
	local sameSize = not window.width or (Near(width, window.width, 1) and Near(height, window.height, 1))
	if samePlace and sameSize and not force then
		return 0
	end
	if dry then
		return 1
	end
	SetChatWindowSavedPosition(id, window.point, window.x, window.y)
	if window.width then
		SetChatWindowSavedDimensions(id, window.width, window.height)
	end
	FCF_RestorePositionAndDimensions(frame)
	return (samePlace and sameSize) and 0 or 1
end

-- The main window. Edit Mode places it from your layout; this moves the frame only and leaves the
-- layout alone. Edit Mode's own SetPoint and ClearAllPoints are skipped (the *Base originals are used)
-- so that its manager isn't touched from addon code.
function DCA:FixMainPlacement(window, dry)
	if not (window and window.point and window.width) then
		return 0
	end
	if EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive and EditModeManagerFrame:IsEditModeActive() then
		return 0
	end
	local point, x, y, width, height = self:GetMainPlacement()
	if point == window.point and Near(x, window.x, 0.001) and Near(y, window.y, 0.001)
		and Near(width, window.width, 1) and Near(height, window.height, 1) then
		return 0
	end
	if dry then
		return 1
	end
	local frame = ChatFrame1
	local clear = frame.ClearAllPointsBase or frame.ClearAllPoints
	local setPoint = frame.SetPointBase or frame.SetPoint
	clear(frame)
	setPoint(frame, window.point, UIParent, window.point, window.x * GetScreenWidth(), window.y * GetScreenHeight())
	frame:SetSize(window.width, window.height)
	if FCF_DockUpdate then
		FCF_DockUpdate()
	end
	return 1
end

-- What a window listens to -----------------------------------------------------------------------

-- Returns the number of changes, and whether a channel could not be added yet (not joined yet).
local function FixListening(self, frame, id, window, dry, pending)
	if self:IsCombatLog(id) then
		return 0, false
	end
	local changes, waiting = 0, false

	local have = Upper(self:GetWindowMessages(id))
	local want = Upper(window.messages)
	for key, group in pairs(have) do
		if not want[key] then
			changes = changes + 1
			if not dry then
				frame:RemoveMessageGroup(group)
			end
		end
	end
	for key, group in pairs(want) do
		if not have[key] then
			changes = changes + 1
			if not dry then
				frame:AddMessageGroup(group)
			end
		end
	end

	have = Upper(self:GetWindowChannels(id))
	want = Upper(window.channels)
	for key, name in pairs(have) do
		if not want[key] then
			changes = changes + 1
			if not dry then
				frame:RemoveChannel(name)
			end
		end
	end
	for key, name in pairs(want) do
		if not have[key] then
			if pending[key] then
				waiting = true -- being joined; added on a later pass
			else
				changes = changes + 1
				if not dry and not frame:AddChannel(name) then
					waiting = true
				end
			end
		end
	end
	return changes, waiting
end

-- The whole pass ----------------------------------------------------------------------------------

-- Returns the number of changes made (or, with dry, needed) and whether a later pass is needed.
function DCA:Apply(profile, opts)
	opts = opts or {}
	local dry = opts.dry
	if not profile or type(profile.windows) ~= "table" then
		return 0, false
	end
	local changes, waiting = 0, false

	-- 1. Join channels you are missing, in their old number order.
	local missing = self:GetMissingChannels(profile)
	local pending = {}
	for _, name in ipairs(missing) do
		pending[name:upper()] = true
	end
	if #missing > 0 then
		waiting = true
		if not opts.channelsOnly then
			changes = changes + #missing
		end
		if not dry and not opts.channelsOnly then
			for _, name in ipairs(missing) do
				JoinPermanentChannel(name, nil, DEFAULT_CHAT_FRAME:GetID())
			end
		end
	end

	-- 2. Open, close and rename windows.
	local touched = {}
	if not opts.channelsOnly then
		for id = 1, self.MAX_WINDOWS do
			local frame = self:GetChatFrame(id)
			local window = profile.windows[id]
			if frame and id ~= 1 then
				local open = self:IsWindowOpen(id)
				if window and not open then
					changes = changes + 1
					touched[id] = true
					if not dry then
						FCF_SetWindowName(frame, window.name)
						if not self:IsBuiltin(id) then
							-- Start empty, as a new window does; step 3 fills it in.
							frame:RemoveAllMessageGroups()
							frame:RemoveAllChannels()
							frame:ReceiveAllPrivateMessages()
						end
						ShowWindow(frame, id)
						if not window.docked then
							FCF_SetTabPosition(frame, 0)
						end
					end
				elseif not window and open then
					changes = changes + 1
					if not dry then
						CloseWindow(self, frame, id)
					end
				end
			end
			if frame and window and window.name and self:GetWindowName(id) ~= window.name then
				if not touched[id] then
					changes = changes + 1
				end
				if not dry then
					FCF_SetWindowName(frame, window.name)
				end
			end
		end

		-- Tab order, the main window's place and size, then floating windows' place and size.
		changes = changes + FixDock(self, profile, dry)
		changes = changes + self:FixMainPlacement(profile.windows[1], dry)
		for id, window in pairs(profile.windows) do
			local frame = self:GetChatFrame(id)
			if frame and not window.docked then
				if frame.isDocked then
					changes = changes + 1
					if not dry then
						FCF_UnDockFrame(frame)
						ShowWindow(frame, id)
						FCF_SetTabPosition(frame, 0)
					end
					touched[id] = true
				end
				changes = changes + FixPosition(frame, id, window, touched[id], dry)
			end
		end
	end

	-- 3. Channels and message types in each open window.
	for id, window in pairs(profile.windows) do
		local frame = self:GetChatFrame(id)
		if frame and (dry or self:IsWindowOpen(id) or touched[id]) then
			local count, wait = FixListening(self, frame, id, window, dry, pending)
			changes = changes + count
			waiting = waiting or wait
		end
	end

	return changes, waiting
end

-- Running it ------------------------------------------------------------------------------------

local LATER_PASSES = { 3, 8 } -- seconds after the first pass, for channels joined in the meantime

-- Applies the profile now, or after combat. `why` is "login", "reload" or "manual".
function DCA:Run(profile, why)
	profile = profile or self:GetActiveProfile()
	if not profile then
		return
	end
	if InCombatLockdown() then
		self.pendingRun = why
		self.events:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	local changes, waiting = self:Apply(profile)
	local total = changes
	self.runToken = (self.runToken or 0) + 1
	local token = self.runToken

	local function Report()
		if why == "manual" then
			self:Print(total > 0 and ("Chat set to %s (%d %s)."):format(self:GetActiveProfileName() or "the profile", total, total == 1 and "change" or "changes")
				or "Your chat already matches this profile.")
		elseif total > 0 and self.db.options.announce then
			self:Print(("Fixed your chat to match %s (%d %s)."):format(self:GetActiveProfileName() or "your profile", total, total == 1 and "change" or "changes"))
		end
		self:FireChanged()
	end

	if not waiting then
		Report()
		return
	end
	-- Channels just joined (or still arriving after login) can only be added to windows a moment later.
	local function Pass(index)
		if token ~= self.runToken then
			return
		end
		if InCombatLockdown() then
			C_Timer.After(2, function() Pass(index) end)
			return
		end
		local count, stillWaiting = self:Apply(profile, { channelsOnly = true })
		total = total + count
		if stillWaiting and LATER_PASSES[index + 1] then
			C_Timer.After(LATER_PASSES[index + 1] - LATER_PASSES[index], function() Pass(index + 1) end)
		else
			if stillWaiting then
				local missing = self:GetMissingChannels(profile)
				if #missing > 0 then
					self:Print("Couldn't join: " .. table.concat(missing, ", ") .. ".")
				end
			end
			Report()
		end
	end
	C_Timer.After(LATER_PASSES[1], function() Pass(1) end)
end

-- How many things differ between the chat now and a profile.
function DCA:CountDifferences(profile)
	return (self:Apply(profile, { dry = true }))
end

function DCA:PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi)
	local why = isInitialLogin and "login" or (isReloadingUi and "reload")
	if not why or (why == "reload" and not self.db.options.onReload) then
		return
	end
	if not self:GetActiveProfile() then
		return
	end
	-- Give the game a moment to finish setting up chat and joining the zone channels.
	self.loginTime = GetTime()
	C_Timer.After(3, function()
		self:Run(nil, why)
	end)
end

-- Edit Mode can load its layout after the login pass and put the main window back where the layout has
-- it, so for a short while after login, put it where the profile has it again.
function DCA:EDIT_MODE_LAYOUTS_UPDATED()
	if not self.loginTime or GetTime() - self.loginTime > 20 then
		return
	end
	C_Timer.After(0.5, function()
		local profile = self:GetActiveProfile()
		if profile and not InCombatLockdown() then
			self:FixMainPlacement(profile.windows[1])
		end
	end)
end

function DCA:PLAYER_REGEN_ENABLED()
	self.events:UnregisterEvent("PLAYER_REGEN_ENABLED")
	local why = self.pendingRun
	self.pendingRun = nil
	if why then
		self:Run(nil, why)
	end
end

-- After Edit Mode closes, ask what to do if the main window no longer sits where the profile has it.
-- The check waits a moment, so Edit Mode has finished putting its frames in place.
function DCA:OnEditModeExit()
	C_Timer.After(0.5, function()
		local profile = self:GetActiveProfile()
		local window = profile and profile.windows and profile.windows[1]
		if not (window and window.point) or InCombatLockdown() then
			return
		end
		if self:FixMainPlacement(window, true) > 0 and self.ShowEditModePopup then
			self:ShowEditModePopup(self:GetActiveProfileName())
		end
	end)
end

if EventRegistry and EventRegistry.RegisterCallback then
	EventRegistry:RegisterCallback("EditMode.Exit", function() DCA:OnEditModeExit() end, DCA)
end

DCA.events:RegisterEvent("PLAYER_ENTERING_WORLD")
DCA.events:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
