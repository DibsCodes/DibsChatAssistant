-- Dibs Chat Assistant: saved variables, profiles and shared helpers.
--
-- DibsChatAssistantDB (account):
--   profiles[name] = profile (see Snapshot.lua for its shape)
--   options = { onReload, announce, showMinimap, minimapAngle }
-- DibsChatAssistantCharDB (character):
--   profile = name of the profile this character uses, or nil for none

local ADDON_NAME, DCA = ...
_G.DibsChatAssistant = DCA

DCA.version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"
DCA.title = "Dibs Chat Assistant"

-- Highest chat window number the game keeps settings for (whisper pop-outs go above it and are skipped).
DCA.MAX_WINDOWS = (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows)
	or NUM_CHAT_WINDOWS or 10

local DEFAULT_OPTIONS = {
	onReload = false, -- also check after /reload, not only at login
	announce = true,  -- print a line in chat when something was changed
	showMinimap = true, -- the minimap button
	minimapAngle = 190, -- its place: degrees anticlockwise from 3 o'clock (left, clear of DibsUI's at 225)
}

function DCA:Print(message)
	DEFAULT_CHAT_FRAME:AddMessage("|cff4fc3f7Dibs Chat Assistant|r: " .. tostring(message))
end

-- Values the game may hand back as secret (Forever, inside instances) can't be stored or compared.
function DCA:Readable(value)
	if issecretvalue and issecretvalue(value) then
		return nil
	end
	return value
end

local function InitDB()
	if type(DibsChatAssistantDB) ~= "table" then
		DibsChatAssistantDB = {}
	end
	local db = DibsChatAssistantDB
	db.dbVersion = db.dbVersion or 1
	db.profiles = type(db.profiles) == "table" and db.profiles or {}
	db.options = type(db.options) == "table" and db.options or {}
	for key, value in pairs(DEFAULT_OPTIONS) do
		if db.options[key] == nil then
			db.options[key] = value
		end
	end

	if type(DibsChatAssistantCharDB) ~= "table" then
		DibsChatAssistantCharDB = {}
	end
	local char = DibsChatAssistantCharDB
	if char.profile and not db.profiles[char.profile] then
		char.profile = nil
	end

	DCA.db, DCA.char = db, char
end

-- Profiles ------------------------------------------------------------------------------------

function DCA:GetProfileNames()
	local names = {}
	for name in pairs(self.db.profiles) do
		names[#names + 1] = name
	end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	return names
end

function DCA:GetProfile(name)
	return name and self.db.profiles[name]
end

function DCA:GetActiveProfileName()
	return self.char.profile
end

function DCA:GetActiveProfile()
	return self:GetProfile(self.char.profile)
end

function DCA:SetActiveProfile(name)
	if name and not self.db.profiles[name] then
		return
	end
	self.char.profile = name
	self:FireChanged()
end

local function CleanName(name)
	name = name and strtrim(name) or ""
	if name == "" then
		return nil
	end
	return name
end

-- Saves the chat as it is now under a new name and selects it for this character.
function DCA:CreateProfile(name)
	name = CleanName(name)
	if not name then
		return false, "Type a name for the profile."
	end
	if self.db.profiles[name] then
		return false, ("There is already a profile called %s."):format(name)
	end
	self.db.profiles[name] = self:Capture()
	self.char.profile = name
	self:FireChanged()
	return true
end

-- Overwrites a profile with the chat as it is now.
function DCA:UpdateProfile(name)
	if not self.db.profiles[name] then
		return false
	end
	local fresh = self:Capture()
	fresh.created = self.db.profiles[name].created or fresh.created
	self.db.profiles[name] = fresh
	self:FireChanged()
	return true
end

-- Overwrites only the main window's place and size in a profile with where it is now.
function DCA:UpdateMainPlacement(name)
	local profile = self.db.profiles[name]
	local window = profile and profile.windows and profile.windows[1]
	if not window then
		return false
	end
	local point, x, y, width, height = self:GetMainPlacement()
	if not point then
		return false
	end
	window.point, window.x, window.y, window.width, window.height = point, x, y, width, height
	profile.updated = time()
	self:FireChanged()
	return true
end

function DCA:RenameProfile(oldName, newName)
	newName = CleanName(newName)
	if not newName then
		return false, "Type a name for the profile."
	end
	if not self.db.profiles[oldName] then
		return false
	end
	if newName == oldName then
		return true
	end
	if self.db.profiles[newName] then
		return false, ("There is already a profile called %s."):format(newName)
	end
	self.db.profiles[newName] = self.db.profiles[oldName]
	self.db.profiles[oldName] = nil
	-- Only this character's choice can be fixed now; others notice the missing name at their next login.
	if self.char.profile == oldName then
		self.char.profile = newName
	end
	self:FireChanged()
	return true
end

function DCA:DeleteProfile(name)
	if not self.db.profiles[name] then
		return
	end
	self.db.profiles[name] = nil
	if self.char.profile == name then
		self.char.profile = nil
	end
	self:FireChanged()
end

-- Something the window shows changed.
function DCA:FireChanged()
	if self.RefreshUI then
		self:RefreshUI()
	end
end

-- Startup ------------------------------------------------------------------------------------

local events = CreateFrame("Frame")
DCA.events = events
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == ADDON_NAME then
			InitDB()
			events:UnregisterEvent("ADDON_LOADED")
			if DCA.OnLoaded then
				DCA:OnLoaded()
			end
		end
	elseif DCA[event] then
		DCA[event](DCA, ...)
	end
end)
