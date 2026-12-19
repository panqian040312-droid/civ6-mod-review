-- CivilopediaPage_AgriculturalDistrict
-- Author: Ophidy
-- DateCreated: 12/24/2024 3:21:38 PM
--------------------------------------------------------------
print('CivilopediaPage_AgriculturalDistrict Load')

PageLayouts["AlcoholInfo" ] = function(page)
	local sectionId = page.SectionId;
	local pageId = page.PageId;
	
	SetPageHeader(page.Title);
	SetPageSubHeader(page.Subtitle);


	-- Generate right column first
	local UniquePortrait = IconManager:FindIconAtlas("ICON_"..pageId, 256);
	if UniquePortrait then
		AddPortrait("ICON_"..pageId);
	else
		AddPortrait("ICON_RESOURCE_C_ALCOHOL_GENERAL");
	end
	
	local unique_to = {};
	AddRightColumnStatBox("LOC_UI_PEDIA_UNIQUE_TO", 
		function(s)
			s:AddSeparator();

			local civType = pageId:gsub("RESOURCE_C_ALCOHOL_","");
			local civ = GameInfo.Civilizations[civType];
			
			if civ then
				table.insert(unique_to, {"ICON_" .. civ.CivilizationType, civ.Name, civ.CivilizationType});
			end

			if(#unique_to > 0) then
				s:AddHeader("LOC_UI_PEDIA_UNIQUE_TO");
				for _, icon in ipairs(unique_to) do
					s:AddIconLabel(icon, icon[2]);
				end
				s:AddSeparator();
			end
		end
	);
	
	-- Generate history
	local chapters = GetPageChapters(page.PageLayoutId);
	for i, chapter in ipairs(chapters) do
		local chapterId = chapter.ChapterId;
		local chapter_header ="LOC_PEDIA_PAGE_CHAPTER_HISTORY_TITLE";
		local chapter_body = "LOC_"..pageId.."_HISTORY";

		if Locale.Lookup(chapter_body) ~= chapter_body then
			AddChapter(chapter_header, chapter_body);
		end
	end
end