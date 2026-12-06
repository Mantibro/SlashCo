local SlashCo = SlashCo
local SlashCoItems = SlashCoItems

local function doPrint(ply, text)
	if not text then
		return
	end

	if IsValid(ply) and ply:IsPlayer() then
		ply:ChatPrint(text)
	else
		print(text)
	end
end

local function canExecute(ply)
	return not IsValid(ply) or (ply:IsPlayer() and (ply:IsAdmin() or ply:IsListenServerHost()))
end

concommand.Add("slashco_become_survivor", function(ply, _, args)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	if GameData.IsLobby then
		doPrint(ply, "Cannot assign a player as a survivor while in the lobby.")
		return
	end

	local target = ply
	if args[1] then
		target = nil

		if tonumber(args[1]) then
			target = Player(tonumber(args[1]))

			if not IsValid(target) then
				target = player.GetBySteamID64(args[1])
			end
		end

		if not IsValid(target) then
			target = player.GetBySteamID(args[1])
		end

		if not IsValid(target) then
			local targetSelect, tooMany
			for _, v in player.Iterator() do
				if string.find(v:Nick(), args[1], 1, true) then
					if targetSelect then
						tooMany = true
						break
					end
					targetSelect = v
				end
			end

			if tooMany then
				doPrint(ply, "There's more than one player your arguments apply to.")
				return
			end

			if targetSelect then
				target = targetSelect
			end
		end

		if not IsValid(target) then
			doPrint(ply, "Not a valid target.")
			return
		end
	end

	local id = target:SteamID64()
	for k, v in ipairs(SlashCo.CurRound.SlasherData.AllSlashers) do
		if v.steamid == id then
			table.remove(SlashCo.CurRound.SlasherData.AllSlashers, k)
			break
		end
	end

	local found
	for _, v in ipairs(SlashCo.CurRound.SlasherData.AllSurvivors) do
		if v.steamid == id then
			found = true
			break
		end
	end

	SlashCo.CurRound.Slashers[target:SteamID64()] = nil

	if not found then
		table.insert(SlashCo.CurRound.SlasherData.AllSurvivors, { steamid = id })
	end

	doPrint(ply, "New Survivor successfully assigned.")
	target:SetTeam(TEAM_SURVIVOR)
	target:Spawn()
	SlashCo.BroadcastCurrentRoundData(false)
end, function(cmd)
	--this is for autocomplete

	return {
		cmd .. " [steamid/userid]"
	}
end)

concommand.Add("slashco_become_slasher", function(ply, _, args)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	if GameData.IsLobby then
		doPrint(ply, "Cannot assign a player as a slasher while in the lobby.")
		return
	end

	if not SlashCoSlashers[args[1]] then
		doPrint(ply, "That slasher doesn't exist.")
		return
	end

	local target = ply
	if args[2] then
		target = nil

		if tonumber(args[2]) then
			target = Player(tonumber(args[2]))

			if not IsValid(target) then
				target = player.GetBySteamID64(args[2])
			end
		end

		if not IsValid(target) then
			target = player.GetBySteamID(args[2])
		end

		if not IsValid(target) then
			local targetSelect, tooMany
			for _, v in player.Iterator() do
				if string.find(v:Nick(), args[2], 1, true) then
					if targetSelect then
						tooMany = true
						break
					end
					targetSelect = v
				end
			end
			if tooMany then
				doPrint(ply, "There's more than one player your arguments apply to.")
				return
			end
			if targetSelect then
				target = targetSelect
			end
		end

		if not IsValid(target) then
			doPrint(ply, "Not a valid target.")
			return
		end
	end

	local steamid = target:SteamID64()
	for k, v in ipairs(SlashCo.CurRound.SlasherData.AllSurvivors) do
		if v.steamid == steamid then
			table.remove(SlashCo.CurRound.SlasherData.AllSurvivors, k)
			break
		end
	end

	local found
	for _, v in ipairs(SlashCo.CurRound.SlasherData.AllSlashers) do
		if v.steamid == steamid then
			found = true
			break
		end
	end

	if not found then
		table.insert(SlashCo.CurRound.SlasherData.AllSlashers, { steamid = steamid, slasherID = args[1] })
	end

	SlashCo.SelectSlasher(args[1], target:SteamID64())
	SlashCo.ApplySlasherToPlayer(target)

	timer.Simple(0.25, function()
		if not IsValid(target) then
			return
		end

		if IsValid(ply) then
			doPrint(ply, "New Slasher successfully assigned.")
		end

		SlashCo.DropAllItems(target)
		target:StripWeapons()
		target:SetTeam(TEAM_SLASHER)
		target:Spawn()

		SlashCo.OnSlasherSpawned(target)
		SlashCo.BroadcastCurrentRoundData(false)
	end)
end, function(cmd, args)
	--this is for autocomplete
	local preArg = string.Trim(args)
	args = string.lower(preArg)
	local tbl = table.GetKeys(SlashCoSlashers)

	local tbl1 = {}
	local elem
	for _, v in ipairs(tbl) do
		--find every item that matches what's inputted
		if string.find(string.lower(v), args, 1, true) then
			table.insert(tbl1, cmd .. " " .. v)
			elem = v
		end
	end

	if #tbl1 == 1 and preArg == elem then
		tbl1[1] = tbl1[1] .. " [steamid/userid]"
	end

	return tbl1
end)

concommand.Add("slashco_run_curconfig", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end

	SlashCo.StartRound()
end, nil, "Start a normal round with current configs.", FCVAR_PROTECTED)

concommand.Add("slashco_debug_helicopter", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end

	SlashCo.SummonEscapeHelicopter()
end, nil, "Summon the helicopter.", FCVAR_PROTECTED)

concommand.Add("slashco_debug_progress", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then return end

	local GameProgress = tonumber(args[1])

	if not GameProgress then
		print("Usage: slashco_debug_progress <number>")
		return
	end

	SlashCo.CurRound.GameProgress = GameProgress
end, nil, "Set the progress of the game.", FCVAR_PROTECTED)

concommand.Add("slashco_debug_itempicker", function(ply)
	if not IsValid(ply) or not ply:IsPlayer() then
		return
	end

	if not ply:IsAdmin() then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	SlashCo.SendValue(ply, "openItemPicker")
end, nil, "Open the item picker", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_run_survivor", function(ply)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	SlashCo.CurRound.SlasherData.AllSurvivors = {}

	g_SlashCoDebug = true
	timer.Simple(0.5, function()
		for _, k in player.Iterator() do
			k:SetTeam(TEAM_SURVIVOR)
			k:Spawn()

			table.insert(SlashCo.CurRound.SlasherData.AllSurvivors, { steamid = k:SteamID64() })
			doPrint(ply, k:Name() .. " is now a survivor")
		end
	end)

	SlashCo.StartRound(true)
end, nil, "Start a debug round where everyone is a survivor.", FCVAR_CHEAT + FCVAR_PROTECTED)

--//datatest//--

concommand.Add("slashco_debug_datatest_makedummy", function(ply)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	if cookie.GetString("slashco_table_basedata") == nil and not sql.TableExists("slashco_table_survivordata") and not sql.TableExists("slashco_table_slasherdata") then
		--Create the database table

		local diff = SlashCo.LobbyData.SelectedDifficulty
		local offer = SlashCo.LobbyData.Offering
		local survivorgasmod = SlashCo.LobbyData.SurvivorGasMod
		local slasher1id = "Abomignat"

		sql.Query("CREATE TABLE slashco_table_survivordata(SteamID TEXT, Item TEXT, Item2 TEXT);")
		sql.Query("CREATE TABLE slashco_table_slasherdata(SteamID TEXT, SlasherID TEXT);")

		sql.Query("INSERT INTO slashco_table_slasherdata( SteamID, SlasherID ) VALUES( 76561198070087838, " .. sql.SQLStr(slasher1id) .. " );")
		sql.Query("INSERT INTO slashco_table_survivordata( SteamID, Item, Item2 ) VALUES( 90071996842377216, " .. sql.SQLStr("none") .. ", " .. sql.SQLStr("none") .. " );")

		local slasherTable = SlashCo.GetSlasherTable(slasher1id)
		cookie.Set("slashco_table_basedata", util.TableToJSON({
			Difficulty = diff,
			SlasherDanger = SlashCo.DangerLevel.Unknown,
			SlasherClass = SlashCo.DangerLevel.Unknown,
			SlasherID = 0,
			Offering = offer,
			SurviorGasMod = survivorgasmod,
		}))
		doPrint(ply, "Dummy Database made.")
	else
		doPrint(ply, "Database already exists.")
		local baseTable = (cookie.GetString("slashco_table_basedata") ~= nil) and "present" or "nil"
		local survivorTable = sql.TableExists("slashco_table_survivordata") and "present" or "nil"
		local slasherTable = sql.TableExists("slashco_table_slasherdata") and "present" or "nil"
		doPrint(ply, "base table: " .. baseTable)
		doPrint(ply, "survivor table: " .. survivorTable)
		doPrint(ply, "slasher table: " .. slasherTable)
	end

	doPrint(ply, sql.LastError())
end, nil, "Make a bare-minimum data table to be able to run a round.", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_datatest_read", function(ply)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	doPrint(ply, "basedata: ")
	PrintTable(util.JSONToTable(cookie.GetString("slashco_table_basedata", "")) or {})
	doPrint(ply, "survivordata: ")
	PrintTable(sql.Query("SELECT * FROM slashco_table_survivordata;") or "nil")
	doPrint(ply, "slasherdata: ")
	PrintTable(sql.Query("SELECT * FROM slashco_table_slasherdata;") or "nil")
end, nil, "Read out the current data table.", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_datatest_error", function(ply, _, _)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	doPrint(ply, sql.LastError())
end, nil, "Print the latest data error.", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_datatest_delete", function(ply, _, _)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	SlashCo.ClearDatabase()
end, nil, "Delete the current data table.", FCVAR_CHEAT + FCVAR_PROTECTED)

--//items//--

concommand.Add("slashco_give_item", function(ply, _, args)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	if not IsValid(ply) or ply:Team() ~= TEAM_SURVIVOR then
		doPrint(ply, "Only survivors can have items")
		return
	end

	if SlashCoItems[args[1]] then
		SlashCo.ChangeSurvivorItem(ply, "item", args[1])
	else
		SlashCo.ChangeSurvivorItem(ply, "item", "none")
	end
end, function(cmd, args)
	--this is for autocomplete
	args = string.lower(string.Trim(args))
	local tbl = table.GetKeys(SlashCoItems)
	table.insert(tbl, "none")

	local tbl1 = {}
	for _, v in ipairs(tbl) do
		--find every item that matches what's inputted
		if string.find(string.lower(v), args, 1, true) then
			table.insert(tbl1, cmd .. " " .. v)
		end
	end
	return tbl1
end, nil, "Give yourself an item", FCVAR_CHEAT)

concommand.Add("slashco_give_points", function(ply, _, args)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	local target = ply
	if args[1] then
		target = nil

		if tonumber(args[1]) then
			target = Player(tonumber(args[1]))

			if not IsValid(target) then
				target = player.GetBySteamID64(args[1])
			end
		end

		if not IsValid(target) then
			target = player.GetBySteamID(args[1])
		end

		if not IsValid(target) then
			local targetSelect, tooMany
			for _, v in player.Iterator() do
				if string.find(v:Nick(), args[1], 1, true) then
					if targetSelect then
						tooMany = true
						break
					end
					targetSelect = v
				end
			end
			if tooMany then
				doPrint(ply, "There's more than one player your arguments apply to.")
				return
			end
			if targetSelect then
				target = targetSelect
			end
		end

		if not IsValid(target) then
			doPrint(ply, "Not a valid target.")
			return
		end
	end

	local steamid = target:SteamID64()
	local name = target:Nick()
	local number = tonumber(args[2]) or 0

	SlashCoDatabase.UpdateStats(steamid, "Points", number)
	doPrint(ply, "Player " .. name .. " received " .. number.. " points")
end, nil, "Give a player more points", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_printents", function(ply, _, args)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	local prefix = args[1] or "sc_"
	local prefLength = string.len(prefix)

	local genCount, gasCanCount, batteryCount, otherCount = 0, 0, 0, 0
	local cansNeeded, batsNeeded = 0, 0
	for k, v in ents.Iterator() do
		local class = v:GetClass()
		if string.Left(class, prefLength) ~= prefix then
			continue
		end

		if class == "sc_generator" then
			genCount = genCount + 1
			cansNeeded = cansNeeded + (v.CansRemaining or SlashCo.GetGasCansPerGenerator())
			if not v:GetHasBattery() then
				batsNeeded = batsNeeded + 1
			end
		elseif class == "sc_gascan" then
			gasCanCount = gasCanCount + 1
		elseif class == "sc_battery" then
			batteryCount = batteryCount + 1
		else
			otherCount = otherCount + 1
		end

		local x, y, z = v:GetPos():Unpack()
		x = math.Round(x, 3)
		y = math.Round(y, 3)
		z = math.Round(z, 3)

		local space = string.rep(" ", 16 - string.len(class))

		doPrint(ply, string.format("%s%s\t%s %s %s\t%s", class, space, x, y, z, v:GetName()))
	end

	if prefix == "sc_" then
		local totalCount = genCount + gasCanCount + batteryCount + otherCount
		doPrint(ply, string.format("total: %s, gens: %s, cans: %s, bats: %s, other: %s", totalCount, genCount, gasCanCount, batteryCount, otherCount))
		doPrint(ply, string.format("cans needed: %s, bats needed: %s", cansNeeded, batsNeeded))
	else
		doPrint(ply, string.format("total: %s", otherCount))
	end
end, nil, "Print all slashco ents on the map", FCVAR_CHEAT + FCVAR_PROTECTED)

concommand.Add("slashco_debug_printbats", function(ply)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use debug commands!")
		return
	end

	local batSpawns = ents.FindByClass("info_sc_battery")
	if table.IsEmpty(batSpawns) then
		doPrint(ply, "No battery spawns on the map")
		return
	end

	local count = 0

	for k, v in ipairs(batSpawns) do
		count = count + 1

		local x, y, z = v:GetPos():Unpack()
		x = math.Round(x, 3)
		y = math.Round(y, 3)
		z = math.Round(z, 3)
		doPrint(ply, string.format("battery spawn #%s: %s %s %s %s", k, x, y, z, v:GetName()))

		local gens = v.Generators
		if not gens then
			doPrint(ply, "no associated generators")
			continue
		end

		for k1, v1 in ipairs(gens) do
			local x1, y1, z1 = v1:GetPos():Unpack()
			x1 = math.Round(x1, 3)
			y1 = math.Round(y1, 3)
			z1 = math.Round(z1, 3)
			doPrint(ply, string.format("\tgen #%s: %s %s %s %s", k1, x1, y1, z1, v1:GetName()))
		end
	end

	doPrint(ply, string.format("total: %s", count))
end, nil, "Print all battery spawns and their associated generators", FCVAR_CHEAT + FCVAR_PROTECTED)

-- NOTE: This could be abused.
-- ToDo: Verify that its accurate enouth to not be abused. Maybe add a distance limit
concommand.Add("slashco_unstuck", function(ply, _, args)
	if not ply:IsStuck() then
		ply:ChatPrint("Your not stuck.")
		return
	end

	ply:ChatPrint("Look at a free spot and wait 3 seconds")
	timer.Simple(3, function()
		if not IsValid(ply) then return end

		local pos = ply:GetEyeTrace().HitPos
		local tr = util.TraceEntityHull({
			start = pos,
			endpos = pos,
			filter = ply,
		}, ply)

		if not tr.Hit then
			ply:SetPos(tr.HitPos)
		end
	end)
end)

timer.Create("SlashCo:CheckStuck", 5, 0, function()
	for _, ply in player.Iterator() do
		if not ply:IsStuck() then continue end
		if ply.IsImpervious and not ply:IsStuck(true) then continue end
		if SlashCo.State != SlashCo.States.IN_GAME then continue end

		ply._STUCKCOUNT = (ply._STUCKCOUNT or 0) + 1
		if ply._STUCKCOUNT >= 3 then
			ply:ChatPrint("If your stuck, run the \"slashco_unstuck\" console command and look at a free spot")
			ply._STUCKCOUNT = 0
		end
	end
end)

concommand.Add("slashco_debug_lobbybot", function(ply)
	if not canExecute(ply) then return end

	if GameData.LobbyBot and GameData.LobbyBot:IsValid() then
		GameData.LobbyBot:Kick("Bye")
	end

	timer.Simple(0, function()
		GameData.LobbyBot = player.CreateNextBot("Bot")

		timer.Simple(0, function()
			if not GameData.LobbyBot or not GameData.LobbyBot:IsValid() then return end

			hook.Run("PlayerButtonDown", GameData.LobbyBot, SlashCo.GetDefaultKey("TOGGLE_SPECTATOR"))
		end)
	end)
end)

concommand.Add("slashco_debug_lobbybot_readysurvivor", function(ply)
	if not canExecute(ply) then return end
	if not GameData.LobbyBot or not GameData.LobbyBot:IsValid() then return end

	hook.Run("PlayerButtonDown", GameData.LobbyBot, SlashCo.GetDefaultKey("READY_SURVIVOR"))
end)

concommand.Add("slashco_debug_lobbybot_readyslasher", function(ply)
	if not canExecute(ply) then return end
	if not GameData.LobbyBot or not GameData.LobbyBot:IsValid() then return end

	hook.Run("PlayerButtonDown", GameData.LobbyBot, SlashCo.GetDefaultKey("READY_SLASHER"))
end)

-- RaphaelIT7: The bot does not enter automatically with g_SlashCoDebug set!
concommand.Add("slashco_debug_lobbybot_enterhelicopter", function(ply)
	if not canExecute(ply) then return end
	if not GameData.LobbyBot or not GameData.LobbyBot:IsValid() then return end

	if not IsValid(SlashCo.Helicopter) then return end
	if GameData.LobbyBot:InVehicle() then return end

	SlashCo.Helicopter:Use(GameData.LobbyBot, GameData.LobbyBot)
end)

hook.Add("StartCommand", "LobbyBot", function(ply, cmd)
	if ply != GameData.LobbyBot then return end

	cmd:ClearMovement() 
	cmd:ClearButtons()

	if ply:Team() == TEAM_SURVIVOR then
		if not ply._REACHED_ELEVATOR then
			ply._REACHED_ELEVATOR = CurTime()
			local elevator = ents.FindByClass("func_movelinear")[1]
			if not IsValid(elevator) then return end

			ply:SetPos(elevator:GetPos() + Vector(0, 0, 10))
		end

		if (CurTime() - (ply._REACHED_ELEVATOR or 0)) > 30 and not g_SlashCoDebug then
			if not IsValid(SlashCo.Helicopter) then return end
			if ply:InVehicle() then return end -- RaphaelIT7: Holy shit, since I had forgotten this, the bot spammed entered... 7000+ helicoper seats got created

			SlashCo.Helicopter:Use(ply, ply)
		end
	end
end)

local bannedslashers = CreateConVar("slashco_bannedslashers", "", FCVAR_ARCHIVE, "A list with all banned slashers separated using ;")
function SlashCo.GetBannedSlashers(reverseOnly)
	local banned = bannedslashers:GetString()
	if banned == "" then
		return {}
	end

	local results = string.Split(banned, ";")
	for id, slasherName in ipairs(results) do -- Add additional entries so you can do things like: if result[SlasherName] then [code] end
		if reverseOnly then
			results[slasherName] = true
			results[id] = nil
		else
			results[slasherName] = id -- We set the ID as value so that you can call table.remove(result, result[SlasherName]) to quickly remove a entry
		end
	end

	return results
end

-- Tries to find the slasher by the slasherID, allowing you to use the slasher name, the registered name, or even the ID number that a slasher uses.
local function SlasherIDToSlasher(slasherID)
	local slasher = SlashCoSlashers[slasherID]
	if not slasher then
		slasherID = string.lower(tostring(slasherID))
		for slasherName, slasherTbl in pairs(SlashCoSlashers) do
			if string.lower(slasherTbl.Name) == slasherID or tostring(slasherTbl.ID) == slasherID then
				slasher = slasherTbl
				break
			end
		end

		if not slasher then
			return nil
		end
	end

	return slasher, slasher.Name
end

function SlashCo.IsSlasherBanned(slasherID)
	local slasher, slasherID = SlasherIDToSlasher(slasherID)
	if not slasher then
		return false
	end

	local banned = SlashCo.GetBannedSlashers()
	return banned[slasherID] ~= nil
end

function SlashCo.BanSlasher(slasherID)
	local slasher, slasherID = SlasherIDToSlasher(slasherID)
	if not slasher then
		return false
	end

	local banned = SlashCo.GetBannedSlashers()
	if banned[slasherID] then
		return true
	end

	table.insert(banned, slasherID)
	bannedslashers:SetString(table.concat(banned, ";"))
	return true
end

function SlashCo.UnbanSlasher(slasherID)
	local slasher, slasherID = SlasherIDToSlasher(slasherID)
	if not slasher then
		return false
	end

	local banned = SlashCo.GetBannedSlashers()
	if not banned[slasherID] then
		return true
	end

	table.remove(banned, banned[slasherID])
	bannedslashers:SetString(table.concat(banned, ";"))
	return true
end

concommand.Add("slashco_banslasher", function(ply, _, _, argStr)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use this command!")
		return
	end

	if SlashCo.BanSlasher(argStr) then
		doPrint(ply, "Successfully banned slasher \"" .. argStr .. "\"")
	else
		doPrint(ply, "Failed to ban slasher \"" .. argStr .. "\", you probably wrote the name wrong")
	end
end)

concommand.Add("slashco_unbanslasher", function(ply, _, _, argStr)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use this command!")
		return
	end

	if SlashCo.UnbanSlasher(argStr) then
		doPrint(ply, "Successfully unbanned slasher \"" .. argStr .. "\"")
	else
		doPrint(ply, "Failed to unban slasher \"" .. argStr .. "\", you probably wrote the name wrong")
	end
end)

concommand.Add("slashco_announcement", function(ply, _, _, argStr)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use this command!")
		return
	end

	SlashCo.BroadcastAnnouncement(argStr)
end)

concommand.Add("slashco_debug_changemap", function(ply)
	if not canExecute(ply) then
		doPrint(ply, "Only admins can use this command!")
		return
	end

	if not g_SlashCoDebug then
		doPrint(ply, "g_SlashCoDebug is not set!")
		return
	end

	if not GameData.ChangeMap then
		doPrint(ply, "There is no map change to proceed with!")
		return
	end

	-- RaphaelIT7:
	-- We store SysTime so that we do not enable g_SlashCoDebug when we restart GMod
	-- It would be really annoying if on the next day when wanting to play g_SlashCoDebug just turns on
	cookie.Set("slashco_debug", SysTime())
	RunConsoleCommand("changelevel", GameData.ChangeMap)
end)