-- TrainerSearch: a search box for Blizzard's trainer window (Blizzard_TrainerUI) on WoW: Forever.
--
-- Typing dims every skill that doesn't match, so the matches stand out. Nothing is hidden, moved or
-- selected for you, and that's deliberate.
--
-- On Forever, BuyTrainerService only works from Blizzard's own untainted code (the Train button). If
-- addon code has written to the trainer's list, its selection or its scroll state, or has made
-- Blizzard's trainer code run on its behalf (calling ClassTrainerFrame_Update, scrolling the list,
-- resizing it), the next Train click fails with ADDON_ACTION_FORBIDDEN and nothing is learned.
-- Version 0.1 filtered the list and broke training exactly that way.
--
-- So this addon only ever:
--   * reads trainer data (GetTrainerServiceInfo and the rows' element data),
--   * sets the alpha of Blizzard's row buttons (no Lua runs when alpha changes),
--   * places its own search box.
-- It never calls Blizzard's trainer functions, writes to their tables, or moves or resizes their
-- frames. Its hooks are hooksecurefunc post-hooks, which leave Blizzard's code untainted. Keep it
-- that way.

local DIM_ALPHA = 0.3 -- rows that don't match the search
local NO_MATCH_COLOR = { 1, 0.35, 0.35 } -- search text when nothing matches

local box

local function GetSearchWords()
	local text = box and strtrim(box:GetText() or "") or ""
	if text == "" then
		return nil
	end

	local words = {}
	for word in text:lower():gmatch("%S+") do
		words[#words + 1] = word
	end
	return words
end

-- Forever can hand back secret values, which can't be compared or searched. Treat them as unknown.
local function Readable(value)
	if value == nil or (issecretvalue and issecretvalue(value)) then
		return nil
	end
	return value
end

-- Every word must appear in the skill's name, rank text or category, in any order.
local function ServiceMatches(skillIndex, words)
	local name, _, _, _, subText, category = GetTrainerServiceInfo(skillIndex)
	local haystack = strjoin(" ", Readable(name) or "", Readable(subText) or "", Readable(category) or ""):lower()
	for _, word in ipairs(words) do
		if not haystack:find(word, 1, true) then
			return false
		end
	end
	return true
end

-- Blizzard hands rows either a tree node or the node's data table.
local function DataOf(elementData)
	return elementData and (elementData.data or elementData)
end

local function DimService(button, elementData, words)
	local data = DataOf(elementData)
	local matches = not words or not (data and data.skillIndex) or ServiceMatches(data.skillIndex, words)
	button:SetAlpha(matches and 1 or DIM_ALPHA)
end

-- A category header stays bright if any skill in it matches, even while it's collapsed.
local function DimCategory(button, node, words)
	local matches = not words
	if not matches and node and node.GetNodes then
		for _, child in ipairs(node:GetNodes()) do
			local data = DataOf(child)
			if data and data.skillIndex and ServiceMatches(data.skillIndex, words) then
				matches = true
				break
			end
		end
	end
	button:SetAlpha(matches and 1 or DIM_ALPHA)
end

-- Red search text when no skill in the trainer's list matches.
local function UpdateTextColor(words)
	local found = not words
	if words then
		for skillIndex = 1, GetNumTrainerServices() do
			if ServiceMatches(skillIndex, words) then
				found = true
				break
			end
		end
	end
	if found then
		box:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	else
		box:SetTextColor(unpack(NO_MATCH_COLOR))
	end
end

-- Re-dims the rows on screen. Rows scrolled into view later are dimmed by the init hooks below.
local function OnSearchChanged()
	local words = GetSearchWords()
	local frame = ClassTrainerFrame

	for _, button in frame.ScrollBox:EnumerateFrames() do
		local elementData = button.GetElementData and button:GetElementData()
		local data = DataOf(elementData)
		if data and data.categoryInfo then
			DimCategory(button, elementData, words)
		else
			DimService(button, elementData, words)
		end
	end

	-- The rank-up button (Journeyman, Expert...) above a profession list.
	local stepButton = frame.skillStepButton
	if stepButton and stepButton:IsShown() then
		local stepIndex = GetTrainerServiceStepIndex()
		DimService(stepButton, stepIndex and { skillIndex = stepIndex }, words)
	end

	if frame:IsShown() then
		UpdateTextColor(words)
	end
end

-- The box goes in the strip above the list, left of the filter button. Profession trainers show their
-- rank bar there, so at those it goes in the bottom bar, between the money and the Train button.
local function PlaceSearchBox()
	local frame = ClassTrainerFrame
	box:ClearAllPoints()
	if ClassTrainerStatusBar and ClassTrainerStatusBar:IsShown() then
		box:SetPoint("BOTTOMLEFT", ClassTrainerFrameMoneyBg, "BOTTOMRIGHT", 8, 10)
		box:SetPoint("BOTTOMRIGHT", ClassTrainerTrainButton, "BOTTOMLEFT", -8, 1)
	else
		box:SetPoint("TOPLEFT", frame, "TOPLEFT", 70, -36)
		box:SetPoint("TOPRIGHT", frame.FilterDropdown, "TOPLEFT", -10, -1)
	end
end

local function OnTrainerUpdate()
	PlaceSearchBox()
	UpdateTextColor(GetSearchWords())
end

local function Setup()
	if box then
		return
	end

	box = CreateFrame("EditBox", "TrainerSearchBox", ClassTrainerFrame, "SearchBoxTemplate")
	box:SetHeight(20)
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	box.Instructions:SetText("Search skills")

	box:HookScript("OnTextChanged", OnSearchChanged)

	-- Start every trainer visit with an empty search.
	box:HookScript("OnHide", function(self)
		self:ClearFocus()
		self:SetText("")
	end)

	hooksecurefunc("ClassTrainerFrame_Update", OnTrainerUpdate)
	hooksecurefunc("ClassTrainerFrame_InitServiceButton", function(button, elementData)
		DimService(button, elementData, GetSearchWords())
	end)
	hooksecurefunc("ClassTrainerFrame_InitCategoryButton", function(button, node)
		DimCategory(button, node, GetSearchWords())
	end)

	PlaceSearchBox()
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_TrainerUI", Setup)
