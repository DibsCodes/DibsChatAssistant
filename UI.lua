-- The /dca window: pick this character's profile, save the chat into profiles, see what a profile holds.
-- The look follows the game's newer flat panels (and the DibsUI addons): a portrait in the corner,
-- grey and gold buttons, slide switches, gold section headings with a divider.

local _, DCA = ...

local MEDIA = "Interface\\AddOns\\DibsChatAssistant\\Media\\"
local WIDTH, HEIGHT = 560, 680
local PAD = 16
local GOLD = { 0.93, 0.78, 0.26 }
local TOGGLE_ON = { 0.93, 0.74, 0.24 }
local TOGGLE_OFF = { 0.30, 0.30, 0.33 }
local TOGGLE_WIDTH, TOGGLE_HEIGHT = 36, 20
local KNOB_QUAD, KNOB_TRAVEL = 24, 8
local TOGGLE_SLIDE_TIME = 0.12
local NONE_LABEL = "None (leave my chat alone)"

local frame

-- Fonts --------------------------------------------------------------------------------------------

local GOLD_FONTS = {}
for name, base in pairs({
	DibsChatAssistantFontGold = "GameFontNormal",
	DibsChatAssistantFontGoldSmall = "GameFontNormalSmall",
	DibsChatAssistantFontGoldLarge = "GameFontNormalLarge",
}) do
	local font = CreateFont(name)
	font:CopyFontObject(base)
	font:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	GOLD_FONTS[base] = name
end

local function Label(parent, fontObject, text)
	local label = parent:CreateFontString(nil, "OVERLAY", GOLD_FONTS[fontObject] or fontObject)
	label:SetJustifyH("LEFT")
	label:SetText(text or "")
	return label
end

-- Controls -----------------------------------------------------------------------------------------

local function ShowTooltip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title, 1, 1, 1)
	if text then
		GameTooltip:AddLine(text, nil, nil, nil, true)
	end
	GameTooltip:Show()
end

-- The newer grey buttons with gold text. The hover art swaps in for the normal art (a highlight texture
-- would draw over the text, since this art is opaque).
local BUTTON_NORMAL, BUTTON_HOVER = "common-button-tertiary-normal", "common-button-tertiary-hover"

local function CreateButton(parent, text, width, onClick, tooltip)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 26)
	button:SetNormalAtlas(BUTTON_NORMAL)
	button:SetPushedAtlas("common-button-tertiary-pressed")
	button:SetDisabledAtlas("common-button-tertiary-disabled")
	button:SetNormalFontObject(DibsChatAssistantFontGold)
	button:SetHighlightFontObject(GameFontHighlight)
	button:SetDisabledFontObject(GameFontDisable)
	button:SetPushedTextOffset(0, -1)
	button:SetText(text)
	button:SetMotionScriptsWhileDisabled(true)
	button:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		onClick(self)
	end)
	button:SetScript("OnEnter", function(self)
		if self:IsEnabled() then
			self:GetNormalTexture():SetAtlas(BUTTON_HOVER)
		end
		if tooltip then
			ShowTooltip(self, text, tooltip)
		end
	end)
	button:SetScript("OnLeave", function(self)
		self:GetNormalTexture():SetAtlas(BUTTON_NORMAL)
		GameTooltip_Hide()
	end)
	button:HookScript("OnDisable", function(self)
		self:GetNormalTexture():SetAtlas(BUTTON_NORMAL)
	end)
	return button
end
local Button = CreateButton

local function Art(parent, layer, file)
	local texture = parent:CreateTexture(nil, layer)
	texture:SetTexture(MEDIA .. file)
	texture:SetSnapToPixelGrid(false)
	texture:SetTexelSnappingBias(0)
	return texture
end

-- A slide switch: a pill that turns gold with its knob sliding right when on.
local function CreateToggle(parent, onChange)
	local toggle = CreateFrame("Button", nil, parent)
	toggle:SetSize(TOGGLE_WIDTH, TOGGLE_HEIGHT)

	local track = Art(toggle, "BACKGROUND", "ToggleTrack")
	track:SetAllPoints()
	local glow = Art(toggle, "HIGHLIGHT", "ToggleTrack")
	glow:SetAllPoints()
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0.15)
	local knob = Art(toggle, "ARTWORK", "ToggleKnob")
	knob:SetSize(KNOB_QUAD, KNOB_QUAD)

	local position, from, to, elapsed = 0, 0, 0, 0
	local function Draw()
		knob:SetPoint("CENTER", toggle, "CENTER", (position * 2 - 1) * KNOB_TRAVEL, 0)
		track:SetVertexColor(
			TOGGLE_OFF[1] + (TOGGLE_ON[1] - TOGGLE_OFF[1]) * position,
			TOGGLE_OFF[2] + (TOGGLE_ON[2] - TOGGLE_OFF[2]) * position,
			TOGGLE_OFF[3] + (TOGGLE_ON[3] - TOGGLE_OFF[3]) * position)
	end
	local function Slide(self, delta)
		elapsed = elapsed + delta
		local progress = math.min(elapsed / TOGGLE_SLIDE_TIME, 1)
		position = from + (to - from) * (1 - (1 - progress) ^ 2)
		Draw()
		if progress >= 1 then
			self:SetScript("OnUpdate", nil)
		end
	end

	function toggle:SetChecked(checked, animate)
		self.checked = checked and true or false
		to = self.checked and 1 or 0
		if animate then
			from, elapsed = position, 0
			self:SetScript("OnUpdate", Slide)
		else
			self:SetScript("OnUpdate", nil)
			position = to
			Draw()
		end
	end

	toggle:SetScript("OnClick", function(self)
		self:SetChecked(not self.checked, true)
		PlaySound(self.checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
		onChange(self.checked)
	end)
	toggle:SetChecked(false)
	return toggle
end

-- A label with a switch at its right. Clicking anywhere on the row flips it.
local function CreateToggleRow(parent, text, get, set)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(28)
	local label = Label(row, "GameFontHighlight", text)
	label:SetPoint("LEFT")
	local toggle = CreateToggle(row, set)
	toggle:SetPoint("RIGHT")
	row:SetScript("OnClick", function() toggle:Click() end)
	row.Sync = function() toggle:SetChecked(get()) end
	return row
end

-- A gold heading with the game's divider under it.
local function CreateSection(parent, text)
	local section = CreateFrame("Frame", nil, parent)
	section:SetHeight(24)
	local label = Label(section, "GameFontNormal", text)
	label:SetPoint("TOPLEFT", 0, -2)
	local divider = section:CreateTexture(nil, "ARTWORK")
	divider:SetAtlas("Options_HorizontalDivider")
	divider:SetHeight(1)
	divider:SetPoint("BOTTOMLEFT", 0, 2)
	divider:SetPoint("BOTTOMRIGHT", 0, 2)
	return section
end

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

StaticPopupDialogs["DIBSCHATASSISTANT_EDITMODE"] = {
	text = "Your main chat window isn't where your chat profile %s has it.\n\nKeep it here and update the profile, or put it back?",
	button1 = "Update profile",
	button2 = "Put it back",
	button3 = "Not now",
	-- Each button gets its own handler, so Escape (or Not now) just closes it and changes nothing.
	selectCallbackByIndex = true,
	OnButton1 = function(_, data)
		if DCA:UpdateMainPlacement(data.name) then
			DCA:Print(("Saved the main chat window's new place into %s."):format(data.name))
		end
	end,
	OnButton2 = function(_, data)
		local profile = DCA:GetProfile(data.name)
		if profile then
			DCA:FixMainPlacement(profile.windows[1])
			DCA:FireChanged()
		end
	end,
	OnButton3 = function() end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function DCA:ShowEditModePopup(name)
	StaticPopup_Show("DIBSCHATASSISTANT_EDITMODE", name, nil, { name = name })
end

-- The list of windows --------------------------------------------------------------------------------

local CARD_PAD = 10
local CARD_GAP = 6
local LABEL_WIDTH = 62

-- One card: a number badge, the window's name, where it sits, and two label/value lines.
local function CreateCard(parent)
	local card = CreateFrame("Frame", nil, parent)
	local bg = card:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, 0.04)
	local accent = card:CreateTexture(nil, "ARTWORK")
	accent:SetPoint("TOPLEFT")
	accent:SetPoint("BOTTOMLEFT")
	accent:SetWidth(3)
	accent:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.9)
	card.accent = accent

	card.badge = Label(card, "GameFontNormalLarge")
	card.badge:SetPoint("TOPLEFT", CARD_PAD + 2, -CARD_PAD + 1)
	card.badge:SetWidth(22)
	card.badge:SetJustifyH("CENTER")

	card.title = Label(card, "GameFontHighlight")
	card.title:SetPoint("TOPLEFT", CARD_PAD + 30, -CARD_PAD - 1)

	card.where = Label(card, "GameFontDisableSmall")
	card.where:SetPoint("TOPRIGHT", -CARD_PAD, -CARD_PAD - 2)
	card.where:SetJustifyH("RIGHT")

	card.lines = {}
	for i = 1, 2 do
		local key = Label(card, "GameFontNormalSmall")
		key:SetWidth(LABEL_WIDTH)
		local value = Label(card, "GameFontHighlightSmall")
		value:SetWordWrap(true)
		value:SetSpacing(2)
		card.lines[i] = { key = key, value = value }
	end
	return card
end

-- Fills a card and lays it out at this width. Returns its height.
local function FillCard(card, width, badge, title, where, lines, muted)
	card:SetWidth(width)
	card.badge:SetText(badge or "")
	card.title:SetText(title or "")
	card.where:SetText(where or "")
	card.accent:SetColorTexture(muted and 0.4 or GOLD[1], muted and 0.4 or GOLD[2], muted and 0.42 or GOLD[3], 0.9)

	local textLeft = CARD_PAD + 30
	card.title:SetWidth(math.max(40, width - textLeft - CARD_PAD - card.where:GetStringWidth() - 8))
	local y = CARD_PAD + 20
	for i, line in ipairs(card.lines) do
		local entry = lines and lines[i]
		if entry then
			line.key:SetText(entry[1])
			line.value:SetText(entry[2])
			line.value:SetWidth(width - textLeft - LABEL_WIDTH - CARD_PAD)
			line.key:ClearAllPoints()
			line.key:SetPoint("TOPLEFT", textLeft, -y)
			line.value:ClearAllPoints()
			line.value:SetPoint("TOPLEFT", textLeft + LABEL_WIDTH, -y)
			line.key:Show()
			line.value:Show()
			y = y + math.max(line.value:GetStringHeight(), 12) + 4
		else
			line.key:Hide()
			line.value:Hide()
		end
	end
	local height = y + CARD_PAD - 4
	card:SetHeight(height)
	card:Show()
	return height
end

local function LayoutList()
	local list = frame.list
	local width = list.scroll:GetWidth()
	if not width or width < 100 then
		return
	end
	for _, card in ipairs(list.cards) do
		card:Hide()
	end
	list.empty:Hide()
	list.closed:Hide()

	local profile = DCA:GetActiveProfile()
	if not profile then
		list.empty:SetWidth(width - 20)
		list.empty:SetText(#DCA:GetProfileNames() == 0
			and "No profiles yet.\n\nSet your chat windows up the way you like them, then press New."
			or "Pick a profile above to see what it holds.")
		list.empty:Show()
		list.content:SetSize(width, 120)
		return
	end

	local y, used = 0, 0
	local function NextCard()
		used = used + 1
		list.cards[used] = list.cards[used] or CreateCard(list.content)
		local card = list.cards[used]
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", 0, -y)
		return card
	end

	local joined = DCA:DescribeChannels(profile)
	local height = FillCard(NextCard(), width, "#", "Channels you're in", nil,
		{ { "Joined", joined or "|cff808080none|r" } }, true)
	y = y + height + CARD_GAP

	local ids = {}
	for id in pairs(profile.windows or {}) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local window = profile.windows[id]
		local info = DCA:DescribeWindow(id, window)
		local lines
		if info.combatLog then
			lines = { { "Filters", "|cff808080left as they are|r" } }
		else
			lines = {
				{ "Channels", info.channels or "|cff808080none|r" },
				{ "Shows", info.shows or "|cff808080nothing|r" },
			}
		end
		height = FillCard(NextCard(), width, tostring(id), window.name or "?", info.where, lines)
		y = y + height + CARD_GAP
	end

	local closed = {}
	for id = 1, DCA.MAX_WINDOWS do
		if not profile.windows[id] then
			closed[#closed + 1] = tostring(id)
		end
	end
	if #closed > 0 then
		list.closed:SetText("Closed: window " .. table.concat(closed, ", "))
		list.closed:ClearAllPoints()
		list.closed:SetPoint("TOPLEFT", 4, -(y + 2))
		list.closed:Show()
		y = y + 20
	end
	list.content:SetSize(width, y)
end

-- The window ------------------------------------------------------------------------------------

local STATUS_STYLES = {
	match = { icon = "Interface\\RaidFrame\\ReadyCheck-Ready", color = { 0.25, 0.75, 0.35 } },
	differ = { icon = "Interface\\RaidFrame\\ReadyCheck-Waiting", color = { 0.95, 0.65, 0.2 } },
	none = { icon = "Interface\\FriendsFrame\\InformationIcon", color = { 0.5, 0.5, 0.55 } },
}

local function SetStatus(kind, text)
	local style = STATUS_STYLES[kind]
	local status = frame.status
	status.icon:SetTexture(style.icon)
	status.bg:SetColorTexture(style.color[1], style.color[2], style.color[3], 0.14)
	status.edge:SetColorTexture(style.color[1], style.color[2], style.color[3], 0.9)
	status.text:SetText(text)
end

local function Build()
	local template = (DoesTemplateExist and not DoesTemplateExist("PortraitFrameFlatTemplate")) and "ButtonFrameTemplate"
		or "PortraitFrameFlatTemplate"
	frame = CreateFrame("Frame", "DibsChatAssistantFrame", UIParent, template)
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:EnableMouse(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, frame:GetName())

	if frame.SetTitle then
		frame:SetTitle(DCA.title)
	end
	if frame.SetPortraitToAsset then
		frame:SetPortraitToAsset(MEDIA .. "Portrait")
	end
	-- The flat background is atlas pieces; a plain fill underneath keeps it solid if any are missing.
	if frame.Bg then
		local fill = frame.Bg:CreateTexture(nil, "BACKGROUND", nil, -8)
		fill:SetAllPoints()
		local color = PANEL_BACKGROUND_COLOR
		fill:SetColorTexture(color and color.r or 0.07, color and color.g or 0.07, color and color.b or 0.08, 1)
	end
	if not frame.CloseButton then
		CreateFrame("Button", nil, frame, "UIPanelCloseButtonDefaultAnchors")
	end

	-- Header, beside the portrait: whose profile, and the picker.
	local who = Label(frame, "GameFontHighlightLarge")
	who:SetPoint("TOPLEFT", 70, -34)
	frame.who = who
	local whoHint = Label(frame, "GameFontDisableSmall", "Checked each time you log in")
	whoHint:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -3)

	local dropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	dropdown:SetWidth(230)
	dropdown:SetPoint("TOPRIGHT", -PAD, -36)
	dropdown:SetupMenu(function(_, root)
		root:CreateRadio(NONE_LABEL,
			function() return DCA:GetActiveProfileName() == nil end,
			function() DCA:SetActiveProfile(nil) end)
		local names = DCA:GetProfileNames()
		if #names > 0 then
			root:CreateDivider()
		end
		for _, name in ipairs(names) do
			root:CreateRadio(name,
				function() return DCA:GetActiveProfileName() == name end,
				function() DCA:SetActiveProfile(name) end)
		end
	end)
	frame.dropdown = dropdown

	-- Does the chat match? A tinted strip with an icon.
	local status = CreateFrame("Frame", nil, frame)
	status:SetPoint("TOPLEFT", PAD, -76)
	status:SetPoint("TOPRIGHT", -PAD, -76)
	status:SetHeight(36)
	status.bg = status:CreateTexture(nil, "BACKGROUND")
	status.bg:SetAllPoints()
	status.edge = status:CreateTexture(nil, "ARTWORK")
	status.edge:SetPoint("TOPLEFT")
	status.edge:SetPoint("BOTTOMLEFT")
	status.edge:SetWidth(3)
	status.icon = status:CreateTexture(nil, "ARTWORK")
	status.icon:SetSize(18, 18)
	status.icon:SetPoint("LEFT", 12, 0)
	status.text = Label(status, "GameFontHighlight")
	status.text:SetPoint("LEFT", status.icon, "RIGHT", 8, 0)
	status.text:SetPoint("RIGHT", -10, 0)
	status.text:SetWordWrap(true)
	frame.status = status

	-- Profile buttons.
	local function Selected()
		return DCA:GetActiveProfileName()
	end
	local gap = 8
	local buttonWidth = (WIDTH - PAD * 2 - 3 * gap) / 4
	local new = CreateButton(frame, "New", buttonWidth, function()
		StaticPopup_Show("DIBSCHATASSISTANT_NEW", nil, nil, { default = "" })
	end, "Save your chat windows as they are now into a new profile, and use it on this character.")
	new:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -12)
	local save = CreateButton(frame, "Save chat", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_OVERWRITE", name, nil, { name = name })
	end, "Replace the chosen profile with your chat windows as they are now.")
	save:SetPoint("LEFT", new, "RIGHT", gap, 0)
	local rename = CreateButton(frame, "Rename", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_RENAME", name, nil, { name = name, default = name })
	end)
	rename:SetPoint("LEFT", save, "RIGHT", gap, 0)
	local delete = CreateButton(frame, "Delete", buttonWidth, function()
		local name = Selected()
		StaticPopup_Show("DIBSCHATASSISTANT_DELETE", name, nil, { name = name })
	end)
	delete:SetPoint("LEFT", rename, "RIGHT", gap, 0)
	frame.profileButtons = { save, rename, delete }

	-- What the profile holds.
	local windowsHeading = CreateSection(frame, "Windows in this profile")
	windowsHeading:SetPoint("TOPLEFT", new, "BOTTOMLEFT", 0, -16)
	windowsHeading:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)

	local inset = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
	inset:SetPoint("TOPLEFT", windowsHeading, "BOTTOMLEFT", -4, -6)
	inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD + 4, 160)

	local scrollBar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
	scrollBar:SetPoint("TOPRIGHT", -8, -8)
	scrollBar:SetPoint("BOTTOMRIGHT", -8, 8)
	local scroll = CreateFrame("ScrollFrame", nil, inset)
	scroll:SetClipsChildren(true)
	scroll:SetPoint("TOPLEFT", 8, -8)
	scroll:SetPoint("BOTTOMRIGHT", scrollBar, "BOTTOMLEFT", -6, 0)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(1, 1)
	scroll:SetScrollChild(content)
	ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)
	scroll:SetScript("OnSizeChanged", function() LayoutList() end)

	local empty = Label(content, "GameFontDisable")
	empty:SetPoint("TOPLEFT", 10, -16)
	empty:SetJustifyH("CENTER")
	empty:SetWordWrap(true)
	local closed = Label(content, "GameFontDisableSmall")
	frame.list = { scroll = scroll, content = content, cards = {}, empty = empty, closed = closed }

	-- Options.
	local optionsHeading = CreateSection(frame, "Options")
	optionsHeading:SetPoint("TOPLEFT", inset, "BOTTOMLEFT", 4, -10)
	optionsHeading:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)

	local half = (WIDTH - PAD * 2 - 24) / 2
	local onReload = CreateToggleRow(frame, "Also check after /reload",
		function() return DCA.db.options.onReload end,
		function(value) DCA.db.options.onReload = value end)
	onReload:SetWidth(half)
	onReload:SetPoint("TOPLEFT", optionsHeading, "BOTTOMLEFT", 0, -4)
	local announce = CreateToggleRow(frame, "Say when something was fixed",
		function() return DCA.db.options.announce end,
		function(value) DCA.db.options.announce = value end)
	announce:SetWidth(half)
	announce:SetPoint("LEFT", onReload, "RIGHT", 24, 0)
	local minimap = CreateToggleRow(frame, "Show minimap button",
		function() return DCA.db.options.showMinimap end,
		function(value) DCA:SetMinimapButtonShown(value) end)
	minimap:SetWidth(half)
	minimap:SetPoint("TOPLEFT", onReload, "BOTTOMLEFT", 0, -2)
	frame.toggles = { onReload, announce, minimap }

	-- Footer.
	local apply = CreateButton(frame, "Apply now", 150, function()
		DCA:Run(DCA:GetActiveProfile(), "manual")
	end, "Set your chat windows to match the chosen profile now.")
	apply:SetPoint("BOTTOMRIGHT", -PAD, 14)
	frame.apply = apply

	local hint = Label(frame, "GameFontDisableSmall", "/dca opens this window  ·  /dca apply sets your chat now")
	hint:SetPoint("LEFT", frame, "BOTTOMLEFT", PAD, 27)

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

	frame.who:SetText(("Chat profile for %s"):format(UnitName("player") or "this character"))
	frame.dropdown:GenerateMenu()
	for _, button in ipairs(frame.profileButtons) do
		button:SetEnabled(name ~= nil)
	end
	frame.apply:SetEnabled(profile ~= nil)
	for _, toggle in ipairs(frame.toggles) do
		toggle.Sync()
	end

	if not profile then
		SetStatus("none", #self:GetProfileNames() == 0 and "No profiles yet. Set your chat up, then press New."
			or "No profile chosen, so your chat is left alone.")
	else
		local differences = self:CountDifferences(profile)
		if differences == 0 then
			SetStatus("match", "Your chat matches this profile.")
		else
			SetStatus("differ", ("%d %s from this profile. Fixed at your next login, or press Apply now.")
				:format(differences, differences == 1 and "thing differs" or "things differ"))
		end
	end
	LayoutList()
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
	self:CreateMinimapButton()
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
