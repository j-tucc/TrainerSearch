-- TrainerSearch: a search box for Blizzard's trainer window (Blizzard_TrainerUI) on WoW: Forever.
--
-- The box sits in a strip at the top of the list; the list moves down to make room. Blizzard's
-- ClassTrainerFrame_Update rebuilds the list (a tree data provider) and re-anchors the list on every
-- TRAINER_UPDATE, so a post-hook on it re-applies both the strip and the filter each time.
--
-- Filtering removes non-matching rows from the data provider that Update just built. Blizzard numbers
-- the rows (displayIndex) before the hook runs, so its displayIndex <-> skillIndex maps stay valid for
-- the rows that remain. The rank-up button above the list (displayIndex 0) is never filtered.
--
-- Nothing here is protected: trainer purchases are plain API calls (Leatrix Plus and WhatsTraining
-- call BuyTrainerService from addon code too).

local STRIP_HEIGHT = 24 -- how far the list moves down to make room for the box
local LIST_TOP = -5     -- Blizzard's own gap between the inset and the list

local box, emptyText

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

-- Returns how many skills are left in the list.
local function FilterList(words)
	local dataProvider = ClassTrainerFrame.ScrollBox:GetDataProvider()
	if not dataProvider then
		return 0
	end

	local skipInvalidation = true
	local shown = 0
	local root = dataProvider:GetRootNode()
	local topNodes = root:GetNodes()

	for i = #topNodes, 1, -1 do
		local node = topNodes[i]
		local data = node:GetData()

		if data.categoryInfo then
			local children = node:GetNodes()
			for j = #children, 1, -1 do
				if ServiceMatches(children[j]:GetData().skillIndex, words) then
					shown = shown + 1
				else
					node:Remove(children[j], skipInvalidation)
				end
			end

			if node:GetSize() == 0 then
				root:Remove(node, skipInvalidation)
			elseif node:IsCollapsed() then
				-- Matches inside a collapsed category would otherwise look like no matches.
				node:SetCollapsed(false, false, skipInvalidation)
			end
		elseif data.skillIndex then
			if ServiceMatches(data.skillIndex, words) then
				shown = shown + 1
			else
				root:Remove(node, skipInvalidation)
			end
		end
	end

	dataProvider:Invalidate()
	return shown
end

-- Blizzard anchors the list to the bottom inset when a rank-up button (Journeyman, Expert...) is shown
-- above it, and to the main inset otherwise.
local function PlaceSearchBox()
	local frame = ClassTrainerFrame
	local hasStepButton = frame.bottomInset:IsShown()
	local host = hasStepButton and frame.bottomInset or frame.Inset
	local listHeight = CLASS_TRAINER_SCROLL_HEIGHT
	if hasStepButton then
		listHeight = CLASS_TRAINER_SCROLL_HEIGHT - CLASS_TRAINER_SKILL_HEIGHT - 5
	end

	frame.ScrollBox:ClearAllPoints()
	frame.ScrollBox:SetPoint("TOPLEFT", host, "TOPLEFT", 5, LIST_TOP - STRIP_HEIGHT)
	frame.ScrollBox:SetHeight(listHeight - STRIP_HEIGHT)

	box:ClearAllPoints()
	box:SetPoint("TOPLEFT", host, "TOPLEFT", 12, LIST_TOP)
	box:SetPoint("TOPRIGHT", host, "TOPRIGHT", -8, LIST_TOP)
end

local function OnTrainerUpdate()
	PlaceSearchBox()

	local words = GetSearchWords()
	if words then
		emptyText:SetShown(FilterList(words) == 0)
	else
		emptyText:Hide()
	end
end

local function ScrollToSelection()
	local selected = ClassTrainerFrame.selectedService
	if not selected or selected == 0 then
		return
	end

	ClassTrainerFrame.ScrollBox:ScrollToElementDataByPredicate(function(elementData)
		elementData = elementData and (elementData.data or elementData)
		return elementData and elementData.displayIndex == selected
	end, ScrollBoxConstants.AlignNearest)
end

-- After the search changes, keep the selected skill if it's still listed. Otherwise select the first
-- listed skill you can train, so the Train button never acts on a hidden row.
local function UpdateSelection()
	local frame = ClassTrainerFrame
	local dataProvider = frame.ScrollBox:GetDataProvider()
	if not dataProvider then
		return
	end

	local selected = frame.selectedService
	if selected == 0 then
		return -- the rank-up button above the list is always shown
	end

	if not GetSearchWords() then
		if selected then
			ScrollToSelection()
		else
			ClassTrainer_SelectNearestLearnableSkill()
		end
		return
	end

	if selected and dataProvider:ContainsByPredicate(function(node)
		return node.data.displayIndex == selected
	end, TreeDataProviderConstants.IncludeCollapsed) then
		ScrollToSelection()
		return
	end

	for _, node in dataProvider:EnumerateEntireRange() do
		local data = node.data
		if data.skillIndex and Readable((select(2, GetTrainerServiceInfo(data.skillIndex)))) == "available" then
			ClassTrainer_SetSelection(data.displayIndex)
			ScrollToSelection()
			return
		end
	end

	if selected then
		ClassTrainer_SetSelection(nil)
		ClassTrainerFrame_SetTrainButtonEnabled(false)
	end
end

local function OnSearchChanged()
	if not ClassTrainerFrame:IsShown() then
		return
	end

	local retainScrollPosition = false
	ClassTrainerFrame_Update(retainScrollPosition) -- OnTrainerUpdate filters inside this call
	UpdateSelection()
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

	emptyText = box:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	emptyText:SetPoint("TOP", ClassTrainerFrame.ScrollBox, "TOP", 0, -24)
	emptyText:SetText("No matching skills")
	emptyText:Hide()

	hooksecurefunc("ClassTrainerFrame_Update", OnTrainerUpdate)

	if ClassTrainerFrame:IsShown() then
		OnTrainerUpdate()
	end
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_TrainerUI", Setup)
