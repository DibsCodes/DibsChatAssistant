-- The /dca window: pick this character's profile, save the chat into profiles, see what a profile holds.

local _, DCA = ...

local WIDTH, HEIGHT = 500, 580
local PAD = 16
local frame

-- Popups ----------------------------------------------------------------------------------------

local function PopupEditBox(popup)
	return (popup.GetEditBox and popup:GetEditBox()) or popup.editBox or popup.EditBox
end

local function NameDialog(text, button, onAccept)
	return {
		text = text,
		button1 = button,
		button2 = CANCEL,
		hasEditBox = true,
		maxLetters = 40,
		OnShow = function(self, data)
			local box = PopupEditBox(self)
			box:SetText(data and data.default or "")
			box:HighlightText()
			box:SetFocus()
		end,
		OnAccept = function(self, data)
			onAccept(strtrim(PopupEditBox(self):GetText() or ""), data)
		end,
		EditBoxOnEnterPressed = function(self, data)
			local popup = self:GetParent()
			onAccept(strtrim(self:GetText() or ""), data)
			popup:Hide()
		end,
		EditBoxOnEscapePressed = function(self)
			self:GetParent():Hide()
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
end

local function Report(ok, message)
	if not ok and message then
		DCA:Print(message)
	end
end

StaticPopupDialogs["DIBSCHATASSISTANT_NEW"] = NameDialog(
	"Name the new profile.\nIt saves your chat windows as they are right now.", OKAY,
	function(name) Report(DCA:CreateProfile(name)) end)

StaticPopupDialogs["DIBSCHATASSISTANT_RENAME"] = NameDialog("Rename the profile %s to:", OKAY,
	function(name, data) Report(DCA:RenameProfile(data.name, name)) end)

StaticPopupDialogs["DIBSCHATASSISTANT_DELETE"] = {
	text = "Delete the profile %s?\nCharacters using it will stop having their chat checked.",
	button1 = DELETE,
	button2 = CANCEL,
	OnAccept = function(_, data) DCA:DeleteProfile(data.name) end,
	timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true, preferredIndex = 3,
}

StaticPopupDialogs["DIBSCHATASSISTANT_OVERWRITE"] = {
	text = "Save your chat windows as they are now into %s?\nThis replaces what the profile held.",
	button1 = SAVE,
	button2 = CANCEL,
	OnAccept = function(_, data)
		DCA:UpdateProfile(data.name)
		DCA:Print(("Saved your chat into %s."):format(data.name))
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- Building blocks ---------------------------------------------------------------------------------

local function Button(parent, text, width, onClick, tooltip)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 24)
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	if tooltip then
		button:SetMotionScriptsWhileDisabled(true)
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(text, 1, 1, 1)
			GameTooltip:AddLine(tooltip, nil, nil, nil, true)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", GameTooltip_Hide)
	end
	return button
end

local function Check(parent, text, get, set)
	local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	check:SetSize(26, 26)
	local label = check.text or check.Text
	if not label then
		label = check:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		label:SetPoint("LEFT", check, "RIGHT", 2, 1)
	end
	label:SetFontObject("GameFontHighlight")
	label:SetText(text)
	check:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	check.Sync = function() check:SetChecked(get()) end
	return check
end

local function CharacterName()
	return UnitName("player") or "this character"
end

-- The window ------------------------------------------------------------------------------------

local function Build()
	frame = CreateFrame("Frame", "DibsChatAssistantFrame", UIParent, "BasicFrameTemplateWithInset")
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, frame:GetName())

	local title = frame.TitleText
	if not title then
		title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		title:SetPoint("TOP", 0, -5)
	end
	title:SetText(DCA.title)
	local titleIcon = frame:CreateTexture(nil, "OVERLAY")
	titleIcon:SetSize(16, 16)
	titleIcon:SetPoint("RIGHT", title, "LEFT", -4, 0)
	titleIcon:SetTexture("Interface\\AddOns\\DibsChatAssistant\\Media\\AddonIcon")

	-- Which profile this character uses.
	local label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	label:SetPoint("TOPLEFT", PAD, -36)
	frame.profileLabel = label

	local dropdown
	if DoesTemplateExist and DoesTemplateExist("WowStyle1DropdownTemplate") then
		dropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
		dropdown:SetWidth(240)
		dropdown:SetupMenu(function(_, root)
			root:CreateRadio("None (leave my chat alone)",
				function() return DCA:GetActiveProfileName() == nil end,
				function() DCA:SetActiveProfile(nil) end)
			for _, name in ipairs(DCA:GetProfileNames()) do
				root:CreateRadio(name,
					function() return DCA:GetActiveProfileName() == name end,
					function() DCA:SetActiveProfile(name) end)
			end
		end)
	else
		-- Fallback for clients without the newer dropdown: a button that opens the same menu.
		dropdown = Button(frame, "", 240, function(self)
			MenuUtil.CreateContextMenu(self, function(_, root)
				root:CreateButton("None (leave my chat alone)", function() DCA:SetActiveProfile(nil) end)
				for _, name in ipairs(DCA:GetProfileNames()) do
					root:CreateButton(name, function() DCA:SetActiveProfile(name) end)
				end
			end)
		end)
		dropdown.GenerateMenu = function(self)
			self:SetText(DCA:GetActiveProfileName() or "None (leave my chat alone)")
		end
	end
	dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -2, -6)
	frame.dropdown = dropdown

	-- Profile buttons.
	local function Selected()
		return DCA:GetActiveProfileName()
	end
	local buttonWidth = (WIDTH - PAD * 2 - 3 * 6) / 4
	local new = Button(frame, "New", buttonWidth, function()
		StaticPopup_Show("DIBSCHATASSISTANT_NEW", nil, nil, { default = "" })
	end, "Save your chat windows as they are now into a new profile, and use it on this character.")
	new:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 2, -10)

	local save = Button(frame, "Save chat", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_OVERWRITE", name, nil, { name = name })
	end, "Replace the chosen profile with your chat windows as they are now.")
	save:SetPoint("LEFT", new, "RIGHT", 6, 0)

	local rename = Button(frame, "Rename", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_RENAME", name, nil, { name = name, default = name })
	end)
	rename:SetPoint("LEFT", save, "RIGHT", 6, 0)

	local delete = Button(frame, "Delete", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_DELETE", name, nil, { name = name })
	end)
	delete:SetPoint("LEFT", rename, "RIGHT", 6, 0)
	frame.profileButtons = { save, rename, delete }

	-- Does the chat match?
	local status = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	status:SetPoint("TOPLEFT", new, "BOTTOMLEFT", 0, -12)
	status:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)
	status:SetJustifyH("LEFT")
	status:SetWordWrap(true)
	frame.status = status

	-- What the profile holds.
	local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	box:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -8)
	box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 108)
	box:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	box:SetBackdropColor(0, 0, 0, 0.45)
	box:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.9)

	local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 8, -8)
	scroll:SetPoint("BOTTOMRIGHT", -28, 8)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(1, 1)
	scroll:SetScrollChild(child)
	local text = child:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT")
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetSpacing(2)
	scroll:SetScript("OnSizeChanged", function(self, width)
		child:SetWidth(width)
		text:SetWidth(width)
	end)
	frame.preview, frame.previewChild, frame.previewScroll = text, child, scroll

	-- Options.
	local onReload = Check(frame, "Also check after /reload",
		function() return DCA.db.options.onReload end,
		function(value) DCA.db.options.onReload = value end)
	onReload:SetPoint("BOTTOMLEFT", PAD - 4, 70)

	local announce = Check(frame, "Say in chat when something was fixed",
		function() return DCA.db.options.announce end,
		function(value) DCA.db.options.announce = value end)
	announce:SetPoint("TOPLEFT", onReload, "BOTTOMLEFT", 0, 2)
	frame.checks = { onReload, announce }

	local apply = Button(frame, "Apply now", 140, function()
		DCA:Run(DCA:GetActiveProfile(), "manual")
	end, "Set your chat windows to match the chosen profile now.")
	apply:SetPoint("BOTTOMRIGHT", -PAD, 16)
	frame.apply = apply

	local hint = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("BOTTOMLEFT", PAD, 22)
	hint:SetPoint("RIGHT", apply, "LEFT", -10, 0)
	hint:SetJustifyH("LEFT")
	hint:SetText("Your chat is checked each time you log in.")

	frame:SetScript("OnShow", function() DCA:RefreshUI() end)
	-- Chat changes made in the game's own menus show up while the window is open.
	frame:SetScript("OnEvent", function()
		if frame:IsShown() then
			C_Timer.After(0.2, function() DCA:RefreshUI() end)
		end
	end)
	frame:RegisterEvent("UPDATE_CHAT_WINDOWS")
	frame:RegisterEvent("UPDATE_FLOATING_CHAT_WINDOWS")
	frame:RegisterEvent("CHANNEL_UI_UPDATE")
end

function DCA:RefreshUI()
	if not frame or not frame:IsShown() then
		return
	end
	local name = self:GetActiveProfileName()
	local profile = self:GetActiveProfile()

	frame.profileLabel:SetText(("Chat profile for %s:"):format(CharacterName()))
	frame.dropdown:GenerateMenu()
	for _, button in ipairs(frame.profileButtons) do
		button:SetEnabled(name ~= nil)
	end
	frame.apply:SetEnabled(profile ~= nil)
	for _, check in ipairs(frame.checks) do
		check.Sync()
	end

	if not profile then
		local count = #self:GetProfileNames()
		frame.status:SetText(count == 0
			and "No profiles yet. Set your chat windows up the way you like, then press New."
			or "No profile chosen, so your chat is left alone. Pick one above.")
		frame.preview:SetText("|cff9d9d9dChoose a profile to see what it holds.|r")
	else
		local differences = self:CountDifferences(profile)
		if differences == 0 then
			frame.status:SetText("|cff66dd66Your chat matches this profile.|r")
		else
			frame.status:SetText(("|cffffaa33%d %s from this profile.|r It will be fixed at your next login, or press Apply now.")
				:format(differences, differences == 1 and "thing differs" or "things differ"))
		end
		frame.preview:SetText(self:Describe(profile))
	end
	frame.previewChild:SetHeight(frame.preview:GetStringHeight() + 8)
end

function DCA:ToggleUI()
	if not frame then
		Build()
	end
	frame:SetShown(not frame:IsShown())
end

-- Options > AddOns page -------------------------------------------------------------------------

local ICON = "Interface\\AddOns\\DibsChatAssistant\\Media\\AddonIcon"

local function RegisterSettingsPage()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
		return
	end
	local page = CreateFrame("Frame")
	page:Hide()

	local icon = page:CreateTexture(nil, "ARTWORK")
	icon:SetSize(64, 64)
	icon:SetPoint("TOPLEFT", 16, -16)
	icon:SetTexture(ICON)

	local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
	title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -6)
	title:SetText(DCA.title)

	local version = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
	version:SetText("Version " .. tostring(DCA.version))

	local about = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	about:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -16)
	about:SetPoint("RIGHT", page, "RIGHT", -16, 0)
	about:SetJustifyH("LEFT")
	about:SetText("Save your chat windows, and the channels each one shows, as profiles. Pick a profile for a"
		.. " character and its chat is checked and set back each time you log in.\n\nType /dca to open the window.")

	local open = Button(page, "Open Dibs Chat Assistant", 220, function()
		if SettingsPanel and SettingsPanel:IsShown() then
			HideUIPanel(SettingsPanel)
		end
		if not (frame and frame:IsShown()) then
			DCA:ToggleUI()
		end
	end)
	open:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -16)

	local category = Settings.RegisterCanvasLayoutCategory(page, DCA.title)
	Settings.RegisterAddOnCategory(category)
	DCA.settingsCategory = category
end

function DCA:OnLoaded()
	RegisterSettingsPage()
end

-- Slash commands --------------------------------------------------------------------------------

SLASH_DIBSCHATASSISTANT1 = "/dca"
SlashCmdList.DIBSCHATASSISTANT = function(message)
	local command = strtrim(message or ""):lower()
	if command == "apply" then
		if DCA:GetActiveProfile() then
			DCA:Run(nil, "manual")
		else
			DCA:Print("This character has no profile chosen. Type /dca to pick one.")
		end
	elseif command == "help" then
		DCA:Print("/dca opens the window. /dca apply sets your chat to this character's profile now.")
	else
		DCA:ToggleUI()
	end
end
