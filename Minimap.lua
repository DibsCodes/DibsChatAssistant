-- The minimap button: click to open the /dca window, drag to move it around the minimap's edge.
-- Shown or hidden with the "Show minimap button" switch (DibsChatAssistantDB.options.showMinimap).

local _, DCA = ...

local ICON = "Interface\\AddOns\\DibsChatAssistant\\Media\\MinimapIcon"
local EDGE_OFFSET = 5 -- how far outside the minimap's edge the button's centre sits

local button

-- Round minimaps put the button on a circle; square ones (some minimap addons) on the square's edge.
local function UpdatePosition()
	local angle = math.rad(DCA.db.options.minimapAngle)
	local x, y = math.cos(angle), math.sin(angle)
	local radius = Minimap:GetWidth() / 2 + EDGE_OFFSET
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local scale = 1 / math.max(math.abs(x), math.abs(y))
		x, y = x * scale, y * scale
	end
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x * radius, y * radius)
end

-- While dragging, the button follows the cursor around the minimap's edge.
local function FollowCursor()
	local centerX, centerY = Minimap:GetCenter()
	local cursorX, cursorY = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	DCA.db.options.minimapAngle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360
	UpdatePosition()
end

function DCA:CreateMinimapButton()
	if button or not Minimap then
		return
	end
	button = CreateFrame("Button", "DibsChatAssistantMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("AnyUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	-- The usual round minimap button: a dark disc with the tracking border's ring over it.
	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetSize(20, 20)
	background:SetPoint("TOPLEFT", 7, -5)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ICON)
	icon:SetSize(20, 20)
	icon:SetPoint("TOPLEFT", 7, -5)

	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")

	button:SetScript("OnClick", function()
		DCA:ToggleUI()
	end)
	button:SetScript("OnDragStart", function(self)
		self:LockHighlight()
		self:SetScript("OnUpdate", FollowCursor)
		GameTooltip:Hide()
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		self:UnlockHighlight()
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(DCA.title)
		local name = DCA:GetActiveProfileName()
		GameTooltip:AddLine(name and ("Chat profile: " .. name) or "No chat profile chosen", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("Click to open", 1, 1, 1)
		GameTooltip:AddLine("Drag to move this button", 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	UpdatePosition()
	button:SetShown(self.db.options.showMinimap)
end

function DCA:SetMinimapButtonShown(shown)
	self.db.options.showMinimap = shown and true or false
	if button then
		button:SetShown(self.db.options.showMinimap)
	end
end
