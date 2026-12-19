include "Agronomist_Interface"

--Utils = ExposedMembers.DLHD.Utils;
-- [修复 CR-06/AG-05] 事件桥由外部框架提供（DLHD/HD 系列）：每次动态获取；
--                    加载时桥尚未就绪的事件先挂起，等 LoadGameViewStateDone / PlayerTurnActivated 补注册；
--                    始终缺失时只告警一次，不中断后续脚本。
GameEvents = ExposedMembers.GameEvents or {};
local _bridgeWarned = false;
local _pendingGameEvents = {};
local function flushPendingGameEvents()
    local ge = ExposedMembers.GameEvents;
    if ge == nil then return end
    GameEvents = ge;
    for i = #_pendingGameEvents, 1, -1 do
        local pending = _pendingGameEvents[i];
        if ge[pending.name] ~= nil and ge[pending.name].Add ~= nil then
            ge[pending.name].Add(pending.fn);
            table.remove(_pendingGameEvents, i);
        end
    end
end
local function addGameEvent(name, fn)
    local ge = ExposedMembers.GameEvents;
    if ge ~= nil and ge[name] ~= nil and ge[name].Add ~= nil then
        GameEvents = ge;
        ge[name].Add(fn);
        return;
    end
    table.insert(_pendingGameEvents, { name = name, fn = fn });
    if not _bridgeWarned then
        _bridgeWarned = true;
        print("[Agronomist] WARNING: ExposedMembers.GameEvents is missing event '" .. tostring(name) .. "'; event-bridge abilities are deferred.");
    end
end
if Events.LoadGameViewStateDone ~= nil then Events.LoadGameViewStateDone.Add(flushPendingGameEvents); end
if Events.PlayerTurnActivated ~= nil then Events.PlayerTurnActivated.Add(flushPendingGameEvents); end
-- [修复 AG-08] GameInfo 条目安全取 Index
local function gpIndex(id)
    local row = GameInfo.GreatPersonIndividuals[id];
    if row == nil then return nil; end
    return row.Index;
end
-- [修复 AG-03/AG-04] 伟人激活时读取玩家属性坐标；坐标可能为 nil（事件桥缺失/未移动），统一判空
local function gpActivationPlot(pPlayer, individualId, unitId)
    if pPlayer == nil then return nil, nil, nil end
    -- [修复 M-02/R2-02] 优先从激活事件的 unitId 实时取伟人当前位置；单位已不在时才考虑历史坐标
    if unitId ~= nil then
        local units = pPlayer:GetUnits();
        local pUnit = units ~= nil and units:FindID(unitId) or nil;
        if pUnit ~= nil then
            local ux, uy = pUnit:GetX(), pUnit:GetY();
            if ux ~= nil and uy ~= nil then
                local pUnitPlot = Map.GetPlot(ux, uy);
                if pUnitPlot ~= nil then return pUnitPlot, ux, uy end
            end
        end
    end
    -- [修复 R4-04] 历史坐标回退前做身份/归属校验：数值有效、地块存在、不属于其他玩家、
    --             且地块上若仍有伟人单位则必须是同一位伟人；任何一项不满足都安全放弃并给出诊断
    local X = pPlayer:GetProperty(individualId .. 'x');
    local Y = pPlayer:GetProperty(individualId .. 'y');
    if type(X) ~= 'number' or type(Y) ~= 'number' then return nil, nil, nil end
    local pPlot = Map.GetPlot(X, Y);
    if pPlot == nil then return nil, nil, nil end
    if pPlot.GetOwner ~= nil then
        local owner = pPlot:GetOwner();
        local myId = nil;
        if pPlayer.GetID ~= nil then myId = pPlayer:GetID(); end
        if owner ~= nil and owner >= 0 and myId ~= nil and owner ~= myId then
            print("[Agronomist] WARNING: recorded activation plot (" .. tostring(X) .. "," .. tostring(Y) .. ") is owned by another player; abort fallback");
            return nil, nil, nil;
        end
    end
    local pUnitOnPlot = nil;
    if pPlot.GetUnit ~= nil then
        local okU, u = pcall(pPlot.GetUnit, pPlot);
        if okU then pUnitOnPlot = u end
    end
    if pUnitOnPlot ~= nil and pUnitOnPlot.GetGreatPerson ~= nil then
        local gp = pUnitOnPlot:GetGreatPerson();
        if gp ~= nil and gp.IsGreatPerson ~= nil and gp:IsGreatPerson() and gp.GetIndividual ~= nil then
            if gp:GetIndividual() ~= individualId then
                print("[Agronomist] WARNING: recorded activation plot (" .. tostring(X) .. "," .. tostring(Y) .. ") is occupied by a different great person; abort fallback");
                return nil, nil, nil;
            end
        end
    end
    print("[Agronomist] WARNING: unit " .. tostring(unitId) .. " not found; using recorded coordinates (" .. tostring(X) .. "," .. tostring(Y) .. ")");
    return pPlot, X, Y
end
local function plotResource(pPlot)
    if pPlot == nil then return nil end
    local resourceType = pPlot:GetResourceType();
    if resourceType == nil or resourceType < 0 then return nil end
    return GameInfo.Resources[resourceType];
end

-- [修复 P0-01/P0-02/P1-02] 种植资源多步操作防护与回滚
--   * _activePlotOps：按地块 (x,y) 的操作中标记，防止回调里的地块改动再次触发 ImprovementAddedToMap 造成同步重入/无限循环
--   * 回滚按“触发前真实状态”恢复：资源 -1、改良 -1（不还原会再次触发本事件的临时特殊改良）、按记录恢复归属（含无主）
local _activePlotOps = {}
local function plotOpKey(iX, iY)
    return tostring(iX) .. ',' .. tostring(iY)
end
local function beginPlotOp(iX, iY)
    local key = plotOpKey(iX, iY)
    if _activePlotOps[key] ~= nil then return false end
    _activePlotOps[key] = true
    return true
end
local function endPlotOp(iX, iY)
    _activePlotOps[plotOpKey(iX, iY)] = nil
end

-- [修复 P0-01/P1-02] 回滚：清除资源、移除特殊改良（恢复为无改良）、按原状态恢复归属；全过程 pcall 保护
local function rollbackAddedResourcePlot(pPlot, origOwnerId, origOwnerCity, iX, iY, tag)
    if pPlot == nil then return end
    local ok, err = pcall(function()
        ResourceBuilder.SetResourceType(pPlot, -1, 0);
        -- 不还原 eImprovement（特殊临时改良）：SetImprovementType 可能再次触发 ImprovementAddedToMap；
        -- 触发前该地块并无此改良，恢复为 -1 才是真实原始状态
        ImprovementBuilder.SetImprovementType(pPlot, -1, NO_PLAYER);
        if origOwnerId ~= nil and origOwnerId >= 0 then
            if origOwnerCity ~= nil then
                WorldBuilder.CityManager():SetPlotOwner(pPlot, origOwnerCity);
            end
        elseif origOwnerId ~= nil and origOwnerId < 0 then
            -- 原为无主地块：明确恢复无主（撤销主流程的 SetPlotOwner(false) 之外的任何归属）
            WorldBuilder.CityManager():SetPlotOwner(pPlot, false);
        end
    end)
    if ok then
        print("[Agronomist] WARNING: " .. tag .. " failed; rolled back resource/improvement/owner on plot (" .. tostring(iX) .. "," .. tostring(iY) .. ")");
    else
        print("[Agronomist] ERROR: " .. tag .. " rollback failed on plot (" .. tostring(iX) .. "," .. tostring(iY) .. "): " .. tostring(err));
    end
end

-- [修复 R4-03/P1-02] 改动地块前记录原归属与原归属城市；目标地块属他人或无法确定归属城市时拒绝改动
local function capturePlotOrigin(pPlot, playerId, tag)
    local origOwnerId = nil;
    local origOwnerCity = nil;
    if pPlot.GetOwner ~= nil then
        origOwnerId = pPlot:GetOwner();
        if origOwnerId ~= nil and origOwnerId >= 0 then
            if origOwnerId ~= playerId then
                print("[Agronomist] WARNING: " .. tag .. " target plot belongs to player " .. tostring(origOwnerId) .. "; skip");
                return false, nil, nil;
            end
            if Cities ~= nil and Cities.GetPlotPurchaseCity ~= nil then
                origOwnerCity = Cities.GetPlotPurchaseCity(pPlot);
            end
            if origOwnerCity == nil then
                -- 有归属却拿不到归属城市：一旦后续失败无法回滚归属，直接拒绝改动
                print("[Agronomist] WARNING: " .. tag .. " cannot resolve owner city for plot; skip");
                return false, nil, nil;
            end
        end
    end
    return true, origOwnerId, origOwnerCity;
end

--王祯推进印刷术进程
local WANG_ZHEN_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_WANG_ZHEN');
local PRINTING_INDEX = GameInfo.Technologies['TECH_PRINTING'] and GameInfo.Technologies['TECH_PRINTING'].Index or nil;
function WangZhenOnGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
	if WANG_ZHEN_INDEX ~= nil and greatPersonIndividualId == WANG_ZHEN_INDEX and PRINTING_INDEX ~= nil then
		local player = Players[unitOwner];
		if player == nil then return end
		local cost = player:GetTechs():GetResearchCost(PRINTING_INDEX);
		local progress = player:GetTechs():GetResearchProgress(PRINTING_INDEX);
		player:GetTechs():SetResearchProgress(PRINTING_INDEX, progress + 0.2 * cost);
	end
end

Events.UnitGreatPersonActivated.Add(WangZhenOnGreatPersonActivated);

--记录伟人坐标
function GreatPersonUnitMoveCompletedLocation( playerId, greatPersonIndividualId, x, y )
    local pPlayer = Players[playerId];
    if (pPlayer ~= nil) then
        pPlayer:SetProperty(greatPersonIndividualId .. 'x', x);
        pPlayer:SetProperty(greatPersonIndividualId .. 'y', y);
    end
end

addGameEvent("GreatPersonUnitMoveCompleteSwitch", GreatPersonUnitMoveCompletedLocation)

--马库斯·加维乌斯·阿皮基乌斯
local MARCUS_GAVIUS_APICIUS_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_MARCUS_GAVIUS_APICIUS');
function MarcusGaviusApiciusActivated(unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if MARCUS_GAVIUS_APICIUS_INDEX ~= nil and greatPersonIndividualId == MARCUS_GAVIUS_APICIUS_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or Resource == nil then return end
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType)
                    and ((tRow.ImprovementType == 'IMPROVEMENT_FARM')
                        or (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION')
                        or (tRow.ImprovementType == 'IMPROVEMENT_PASTURE')
                        or (tRow.ImprovementType == 'IMPROVEMENT_CAMP')) then
                    pPlayer:AttachModifierByID('MARCUS_GAVIUS_APICIUS_' .. Resource.ResourceType .. '_YIELD');
                end
            end
        end
    end
end

Events.UnitGreatPersonActivated.Add(MarcusGaviusApiciusActivated);

--陆羽种资源
local LU_YU_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_LU_YU');
--标记资源类型
function LuYuUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if LU_YU_INDEX ~= nil and greatPersonIndividualId == LU_YU_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or pPlot == nil or Resource == nil then return end
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION') then
                    pPlayer:SetProperty('LUYU_RECORDED_RESOURCE',  Resource.Index);
                    Game.AddWorldViewText(0, Locale.Lookup("LOC_LUYU_RESOURCE_RECORDED"), X, Y);
                    pPlayer:AttachModifierByID('PLAYER_CAN_BUILD_PLANTATION_RESOURCE');
                    pPlayer:AttachModifierByID('LU_YU_IMPROVED_' .. Resource.ResourceType .. '_YIELD');
                end
            end
        end
    end
end

Events.UnitGreatPersonActivated.Add(LuYuUnitGreatPersonActivated);

--种植资源
local function doPlantationResourceAddedToMap(iX, iY, eImprovement, playerId)
    -- [修复 AG-01/AG-02/AG-06] 先完成全部校验与恢复链检查，再改动地块，避免半完成状态
    local pPlayer = Players[playerId];
    if pPlayer == nil then return end
    local impInfo = GameInfo.Improvements[eImprovement];
    if impInfo == nil or impInfo.ImprovementType ~= 'IMPROVEMENT_PLANTATION_RESOURCE' then return end
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return end
    if pPlot:GetResourceType() ~= -1 then return end
    local resourceId = pPlayer:GetProperty('LUYU_RECORDED_RESOURCE');
    if resourceId == nil then return end
    local bridge = ExposedMembers.PlantationResource;
    if bridge == nil or bridge.ResetPlantationResourcePlot == nil then
        print("[Agronomist] WARNING: PlantationResource bridge missing; skip PlantationResourceAddedToMap");
        return
    end
    -- [修复 R4-03] 记录原状态并校验归属，再执行多步修改
    local bOk, origOwnerId, origOwnerCity = capturePlotOrigin(pPlot, playerId, "PlantationResourceAddedToMap");
    if not bOk then return end
    ImprovementBuilder.SetImprovementType(pPlot, -1, NO_PLAYER);
    ResourceBuilder.SetResourceType(pPlot, resourceId, 1);
    WorldBuilder.CityManager():SetPlotOwner( pPlot, false );
    -- [修复 R4-03] 恢复链显式返回 false 视为失败：回滚已做的三步修改并记录日志
    if bridge.ResetPlantationResourcePlot(iX, iY, playerId) == false then
        rollbackAddedResourcePlot(pPlot, origOwnerId, origOwnerCity, iX, iY, "PlantationResourceAddedToMap");
    end
end

function PlantationResourceAddedToMap(iX, iY, eImprovement, playerId)
    -- [修复 P0-01] 同地块操作中/回滚触发的重入事件直接忽略；pcall 保证标记一定被清理
    if not beginPlotOp(iX, iY) then
        print("[Agronomist] WARNING: PlantationResourceAddedToMap re-entered on plot (" .. tostring(iX) .. "," .. tostring(iY) .. "); skip");
        return;
    end
    local ok, err = pcall(doPlantationResourceAddedToMap, iX, iY, eImprovement, playerId);
    endPlotOp(iX, iY);
    if not ok then
        print("[Agronomist] ERROR: PlantationResourceAddedToMap failed on plot (" .. tostring(iX) .. "," .. tostring(iY) .. "): " .. tostring(err));
    end
end

Events.ImprovementAddedToMap.Add(PlantationResourceAddedToMap)

function PlantationResourceGetGoldtoReset(PlayerID, kParameters)
    local pPlayer = Players[PlayerID];
    if pPlayer == nil or kParameters == nil or kParameters.Gold == nil then return end
    pPlayer:GetTreasury():ChangeGoldBalance(kParameters.Gold);
end

addGameEvent("PlantationResourceGetGoldtoReset", PlantationResourceGetGoldtoReset)

function PlantationResourceResetOwner(PlayerID,params)
    -- [修复 P0-02] 归属恢复在单一 Gameplay 操作内完成并校验结果；本流程不再单独改动金币（净变化 0，避免退款/扣款两步不一致）
    local pPlayer = Players[PlayerID];
    if pPlayer == nil then print("[Agronomist] ERROR: PlantationResourceResetOwner invalid player " .. tostring(PlayerID)); return end
    if params == nil or type(params.X) ~= 'number' or type(params.Y) ~= 'number' or params.CityID == nil then
        print("[Agronomist] ERROR: PlantationResourceResetOwner invalid params");
        return;
    end
    local pPlot = Map.GetPlot(params.X, params.Y);
    if pPlot == nil then print("[Agronomist] ERROR: PlantationResourceResetOwner plot missing"); return end
    local cities = pPlayer:GetCities();
    local pCity = cities ~= nil and cities:FindID(params.CityID) or nil;
    if pCity == nil then print("[Agronomist] ERROR: PlantationResourceResetOwner city missing"); return end
    if pCity.GetOwner ~= nil and pCity:GetOwner() ~= PlayerID then
        print("[Agronomist] ERROR: PlantationResourceResetOwner city does not belong to player; abort");
        return;
    end
    WorldBuilder.CityManager():SetPlotOwner(pPlot, pCity);
    if pPlot.GetOwner ~= nil then
        local actualOwner = pPlot:GetOwner();
        if actualOwner == nil or actualOwner < 0 or actualOwner ~= PlayerID then
            print("[Agronomist] ERROR: PlantationResourceResetOwner failed to restore ownership (owner=" .. tostring(actualOwner) .. ")");
        end
    end
end

addGameEvent("PlantationResourceResetOwner", PlantationResourceResetOwner)

-- --陈振龙种资源
local CHEN_ZHENLONG_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_CHEN_ZHENLONG');
--标记资源类型
function ChenZhenlongUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if CHEN_ZHENLONG_INDEX ~= nil and greatPersonIndividualId == CHEN_ZHENLONG_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or pPlot == nil or Resource == nil then return end
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY' or Resource.ResourceClassType == 'RESOURCECLASS_BONUS') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_FARM') then
                    pPlayer:SetProperty('CHEN_ZHENLONG_RECORDED_RESOURCE',  Resource.Index);
                    Game.AddWorldViewText(0, Locale.Lookup("LOC_CHEN_ZHENLONG_RESOURCE_RECORDED"), X, Y);
                    pPlayer:AttachModifierByID('PLAYER_CAN_BUILD_FARM_RESOURCE');
                    pPlayer:AttachModifierByID('CHEN_ZHENLONG_IMPROVED_' .. Resource.ResourceType .. '_YIELD');
                end
            end
        end
    end
end

Events.UnitGreatPersonActivated.Add(ChenZhenlongUnitGreatPersonActivated);

--种植资源
local function doFarmResourceAddedToMap(iX, iY, eImprovement, playerId)
    -- [修复 AG-01/AG-02/AG-06] 先完成全部校验与恢复链检查，再改动地块，避免半完成状态
    local pPlayer = Players[playerId];
    if pPlayer == nil then return end
    local impInfo = GameInfo.Improvements[eImprovement];
    if impInfo == nil or impInfo.ImprovementType ~= 'IMPROVEMENT_FARM_RESOURCE' then return end
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return end
    if pPlot:GetResourceType() ~= -1 then return end
    local resourceId = pPlayer:GetProperty('CHEN_ZHENLONG_RECORDED_RESOURCE');
    if resourceId == nil then return end
    local bridge = ExposedMembers.PlantationResource;
    if bridge == nil or bridge.ResetFarmResourcePlot == nil then
        print("[Agronomist] WARNING: PlantationResource bridge missing; skip FarmResourceAddedToMap");
        return
    end
    -- [修复 R4-03] 记录原状态并校验归属，再执行多步修改
    local bOk, origOwnerId, origOwnerCity = capturePlotOrigin(pPlot, playerId, "FarmResourceAddedToMap");
    if not bOk then return end
    ImprovementBuilder.SetImprovementType(pPlot, -1, NO_PLAYER);
    ResourceBuilder.SetResourceType(pPlot, resourceId, 1);
    WorldBuilder.CityManager():SetPlotOwner( pPlot, false );
    -- [修复 R4-03] 恢复链显式返回 false 视为失败：回滚已做的三步修改并记录日志
    if bridge.ResetFarmResourcePlot(iX, iY, playerId) == false then
        rollbackAddedResourcePlot(pPlot, origOwnerId, origOwnerCity, iX, iY, "FarmResourceAddedToMap");
    end
end

function FarmResourceAddedToMap(iX, iY, eImprovement, playerId)
    -- [修复 P0-01] 同地块操作中/回滚触发的重入事件直接忽略；pcall 保证标记一定被清理
    if not beginPlotOp(iX, iY) then
        print("[Agronomist] WARNING: FarmResourceAddedToMap re-entered on plot (" .. tostring(iX) .. "," .. tostring(iY) .. "); skip");
        return;
    end
    local ok, err = pcall(doFarmResourceAddedToMap, iX, iY, eImprovement, playerId);
    endPlotOp(iX, iY);
    if not ok then
        print("[Agronomist] ERROR: FarmResourceAddedToMap failed on plot (" .. tostring(iX) .. "," .. tostring(iY) .. "): " .. tostring(err));
    end
end

Events.ImprovementAddedToMap.Add(FarmResourceAddedToMap)

function FarmResourceGetGoldtoReset(PlayerID, kParameters)
    local pPlayer = Players[PlayerID];
    if pPlayer == nil or kParameters == nil or kParameters.Gold == nil then return end
    pPlayer:GetTreasury():ChangeGoldBalance(kParameters.Gold);
end

addGameEvent("FarmResourceGetGoldtoReset", FarmResourceGetGoldtoReset)

function FarmResourceResetOwner(PlayerID,params)
    -- [修复 P0-02] 同 PlantationResourceResetOwner：单一权威操作完成归属恢复并校验结果
    local pPlayer = Players[PlayerID];
    if pPlayer == nil then print("[Agronomist] ERROR: FarmResourceResetOwner invalid player " .. tostring(PlayerID)); return end
    if params == nil or type(params.X) ~= 'number' or type(params.Y) ~= 'number' or params.CityID == nil then
        print("[Agronomist] ERROR: FarmResourceResetOwner invalid params");
        return;
    end
    local pPlot = Map.GetPlot(params.X, params.Y);
    if pPlot == nil then print("[Agronomist] ERROR: FarmResourceResetOwner plot missing"); return end
    local cities = pPlayer:GetCities();
    local pCity = cities ~= nil and cities:FindID(params.CityID) or nil;
    if pCity == nil then print("[Agronomist] ERROR: FarmResourceResetOwner city missing"); return end
    if pCity.GetOwner ~= nil and pCity:GetOwner() ~= PlayerID then
        print("[Agronomist] ERROR: FarmResourceResetOwner city does not belong to player; abort");
        return;
    end
    WorldBuilder.CityManager():SetPlotOwner(pPlot, pCity);
    if pPlot.GetOwner ~= nil then
        local actualOwner = pPlot:GetOwner();
        if actualOwner == nil or actualOwner < 0 or actualOwner ~= PlayerID then
            print("[Agronomist] ERROR: FarmResourceResetOwner failed to restore ownership (owner=" .. tostring(actualOwner) .. ")");
        end
    end
end

addGameEvent("FarmResourceResetOwner", FarmResourceResetOwner)

--伟人提供科技值
function GreatPersonProvideScience( unitOwner, amount, X, Y )
    local pPlayer = Players[unitOwner];
    if pPlayer == nil or amount == nil then return end
    pPlayer:GetTechs():ChangeCurrentResearchProgress(amount);
    if X ~= nil and Y ~= nil then
        Game.AddWorldViewText(0, "+" .. amount .. " [ICON_SCIENCE]", X, Y);
    end
end

addGameEvent("GreatPersonProvideScience", GreatPersonProvideScience)

--路易·巴斯德
local LOUIS_PASTEUR_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_LOUIS_PASTEUR');
function LouisPasteurUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if LOUIS_PASTEUR_INDEX ~= nil and greatPersonIndividualId == LOUIS_PASTEUR_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        if pPlayer == nil or pPlot == nil then return end
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        if pCity == nil then return end
        local Pop = pCity:GetPopulation();
        local amount = Pop * GlobalParameters.C_LOUIS_PASTEUR_MULTIPLIER;
        pPlayer:GetTechs():ChangeCurrentResearchProgress(amount);
        if X ~= nil and Y ~= nil then
            Game.AddWorldViewText(0, "+" .. amount .. " [ICON_SCIENCE]", X, Y);
        end
    end
end

Events.UnitGreatPersonActivated.Add(LouisPasteurUnitGreatPersonActivated);
