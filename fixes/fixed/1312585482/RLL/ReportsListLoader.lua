-- [修复 BRS-03] GlobalParameters 可能尚未加载版本号（RLL SQL 失败时），判空兜底
local rllMajor:string = (GlobalParameters ~= nil and GlobalParameters.RLL_VERSION_MAJOR) and tostring(GlobalParameters.RLL_VERSION_MAJOR) or "?";
local rllMinor:string = (GlobalParameters ~= nil and GlobalParameters.RLL_VERSION_MINOR) and tostring(GlobalParameters.RLL_VERSION_MINOR) or "?";
print("Loading ReportsListLoader.lua from ReportsList Loader "..rllMajor.."."..rllMinor);
-- ===========================================================================
-- ReportsList Loader
-- Author: Infixo
-- 2019-03-30: Created
-- I hereby grant the permission to use RLL in other Civ6 mods provided no changes are made to the code.
-- ===========================================================================

include("ReportsList");

local bIsRiseAndFall:boolean    = Modding.IsModActive("1B28771A-C749-434B-9053-D1380C553DE9"); -- Rise & Fall
local bIsGatheringStorm:boolean = Modding.IsModActive("4873eb62-8ccc-4574-b784-dda455e74e68"); -- Gathering Storm

local m_ReportButtonIM:table = InstanceManager:new("ReportButtonInstance", "Button");

function LateInitialize()	
	m_ReportButtonIM:ResetInstances();
	-- filter out reports
	local tReports:table = {};
	for report in GameInfo.RLLReports() do
		local bAdd:boolean = true;
		if report.RequiresXP1 and not (bIsRiseAndFall or bIsGatheringStorm) then bAdd = false; end
		if report.RequiresXP2 and not bIsGatheringStorm                     then bAdd = false; end
		if report.GameCapability ~= nil and not HasCapability(report.GameCapability) then bAdd = false; end
		if bAdd then table.insert(tReports, report); end
	end
	-- sort and add
	table.sort(tReports, function (a,b) return a.SortOrder < b.SortOrder; end);
	for _,report in ipairs(tReports) do
		-- [修复 BRS-02] LuaEvents 事件 / Controls 控件缺失时跳过并记录，避免点击报告时 nil 调用
		local ev = LuaEvents[report.LuaEvent];
		local ctrl = Controls[report.StackID];
		if ev ~= nil and ctrl ~= nil then
			AddReport(report.ButtonLabel, function() Close(); ev(); end, ctrl);
		else
			print("BRS: ReportsListLoader WARNING missing LuaEvent/Control for "..tostring(report.ReportType).." lua="..tostring(report.LuaEvent).." stack="..tostring(report.StackID));
		end
	end
end

print("OK loaded ReportsListLoader.lua from ReportsList Loader");