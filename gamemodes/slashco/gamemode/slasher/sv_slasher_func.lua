local SlashCo = SlashCo

function SlashCo.SelectSlasher(slasherID, steamID64)
	SlashCo.CurRound.Slashers[steamID64] = {}
	SlashCo.CurRound.Slashers[steamID64].SlasherID = slasherID
	SlashCo.CurRound.Slashers[steamID64].GasCanMod = SlashCoSlashers[slasherID].GasCanMod
	SlashCo.PrecacheSlasher(slasherID)
end

function SlashCo.ApplySlasherToPlayer(ply)
	if SlashCo.CurRound.Slashers[ply:SteamID64()] then
		--Set the correct Slasher
		print("[SlashCo] Assigning the correct Slasher to the player.")
		ply:SetNW2String("Slasher", SlashCo.CurRound.Slashers[ply:SteamID64()].SlasherID)
	end
end

-- Used for debugging.
function SlashCo.SpawnPlayerAsSlasher(ply, slasherName)
	local foundSlasherName = nil
	for name, slasherTbl in pairs(SlashCoSlashers) do -- In case we screw up upper/lower case
		if name:lower() == slasherName:lower() then
			foundSlasherName = name
			break
		end

		if slasherTbl.Name:lower() == slasherName:lower() then
			foundSlasherName = slasherTbl.Name
			break
		end
	end

	if not foundSlasherName then
		ErrorNoHaltWithStack("[SlashCo] Tried to set player " .. ply:Name() .. " as an invalid slasher \"" .. slasherName .. "\"")
		return
	end

	if SlashCo.CurRound.GameProgress == -1 then -- We didn't spawn them yet, so just mark them as having the slasher selected.
		SlashCo.SelectSlasher(foundSlasherName, ply:SteamID64())
		return
	end

	SlashCo.AudioSystem.StopSound(nil, 1, ply) -- Stop any sounds that were playing from the player in case we switched from one slasher to another.
	ply:SetNW2String("Slasher", foundSlasherName)
	ply:SetTeam(TEAM_SLASHER)
	ply:Spawn()
	SlashCo.OnSlasherSpawned(ply)
end

function SlashCo.PrepareSlasherForSpawning()
	--[[
		If the Difficulty is Hard, the Slasher immediately spawns with them. On other difficulties the Slasher has a spawn delay.
		(1,2 - 30 seconds), (0 - 60 seconds)
		(The Delay is cancelled once the Survivors have performed any kind of action on a Generator).
		The Slasher will spawn at a spawn powint furthest away from the Survivors.
	]]

	if CLIENT then return end

	if GameData.Gamemode == SlashCo.Gamemode.ESCAPE then
		local delay = (4 - SlashCo.CurRound.Difficulty) * 20
		for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
			local slasherSpawnDelay = slasher:SlasherValue("SpawnDelay", -1)
			if slasherSpawnDelay ~= -1 and delay > slasherSpawnDelay then
				delay = slasherSpawnDelay
			end
		end

		print("[SlashCo] Slasher set to spawn in " .. delay .. " seconds.")

		timer.Simple(delay, function()
			SlashCo.SpawnSlasher()
		end)
	else
		print("[SlashCo] Slasher is set to wait.")
	end
end

function SlashCo.OnSlasherSpawned(ply)
	-- We setup variables as the first thing to hopefully prevent any issues when in OnSpawn or such it errors.
	ply:SetCanSeePlayers(true) -- Enabled by default

	ply.ChaseActivationCooldown = 0
	ply.KillDelayTick = 0
	ply.AttackDelayTick = 0
	ply.CurrentChaseTick = 0
	
	-- ToDo: Move away from these values, they make the code painful to read and it serves no use to have them like this.
	ply.SlasherValue1 = 0
	ply.SlasherValue2 = 0
	ply.SlasherValue3 = 0
	ply.SlasherValue4 = 0
	ply.SlasherValue5 = 0

	SetGlobal2Int("SlashCo:BalanceSurvivors", GameData.RoundStartSurvivorCount)
	SetGlobal2Int("SlashCo:BalanceSingularity", SlashCo.CurRound.OfferingData.Singularity)
	SlashCo.BalanceSlasher(SlashCoSlashers[ply:GetNW2String("Slasher")])

	ply:SetSlasherAnger(0)

	ply:SlasherFunction("OnSpawn")

	if not SlashCo.NotPerfect and SlashCo.GetGeneratorsNeeded() > 1 then
		ply:SetRoundPoints("slasher_perfect")
	end
	ply.SuccessfulSpawn = true
end


local KILL_DELAY_SPEED = 0.66

--On-Tick Behaviour
hook.Add("Tick", "SlashCo:HandleSlasherAbilities", function()
	local gens = ents.FindByClass("sc_generator")
	if #gens == 0 then return end

	local SO = SlashCo.CurRound.OfferingData.Singularity

	--Calculate the Game Progress Value
	--The Game Progress Value - Amount of fuel poured into the Generator + amount of batteries inserted (0 - 10)

	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		if not slasher.SuccessfulSpawn then
			local succ, err = pcall(SlashCo.OnSlasherSpawned, slasher) -- if succ == false then we had an error in spawning. We also need pcall to be sure.
			if not slasher.SuccessfulSpawn and not succ then
				slasher:SetTeam(TEAM_SPECTATOR)
				print("[SlashCo] Player \"" .. slasher:Name() .. "\" was set to spectator because we were unable to properly spawn them! (Error: \"" .. err .. "\" Slasher:\"" .. slasher:GetNW2String("Slasher", "") .. "\"")
				continue -- Skip the loop.
			end
		end

		local dist = slasher:SlasherValue("ChaseRange", 600) + (SO * 250)
		local inv = -0.2

		--Handle The Chase Functions \/ \/ \/
		--SlashCoSlashers[slasher:GetNW2String("Slasher")].IsChasing = slasher:GetInSlasherChaseMode()
		if slasher:GetCanChase() == false then
			slasher.CurrentChaseTick = 99
		end

		if slasher.ChaseActivationCooldown > 0 then
			slasher.ChaseActivationCooldown = slasher.ChaseActivationCooldown - FrameTime()
		end

		for _, ply in ipairs(slasher:FindPlayersInView(slasher:SlasherValue("Eyesight") * 100, slasher:SlasherValue("ChaseRadius", 0.91) + inv)) do
			ply:SetWasSeenBySlasher(true) -- They were seen.
		end

		if slasher:GetInSlasherChaseMode() then
			slasher.CurrentChaseTick = slasher.CurrentChaseTick + FrameTime()

			--local inv = (1 - SlashCoSlashers[slasher:GetNW2String("Slasher")].ChaseRadius) / 2

			local eyeTrace = slasher:GetEyeTrace()
			local find = ents.FindInCone(slasher:GetPos(), eyeTrace.Normal, dist * 2, slasher:SlasherValue("ChaseRadius", 0.91) + inv)
			local find_p = NULL

			for p = 1, #find do
				if find[p]:IsPlayer() and find[p]:Team() == TEAM_SURVIVOR then
					slasher.CurrentChaseTick = 0
					find_p = find[p]
				end
			end

			if eyeTrace.Entity:IsPlayer() and eyeTrace.Entity:Team() == TEAM_SURVIVOR and slasher:GetPos():Distance(eyeTrace.Entity:GetPos()) < dist * 2 then
				slasher.CurrentChaseTick = 0
				find_p = eyeTrace.Entity
			end

			if IsValid(find_p) and not IsValid(find_p.SurvivorChased) then
				find_p.SurvivorChased = slasher
			end

			if slasher.CurrentChaseTick > slasher:SlasherValue("ChaseDuration", 10) then
				SlashCo.StopChase(slasher)
			end
		end

		--Handle The Chase Functions /\ /\ /\

		--Other Shared Functionality:

		if slasher.KillDelayTick > 0 then
			slasher.KillDelayTick = slasher.KillDelayTick - FrameTime() * KILL_DELAY_SPEED
		end

		if slasher.AttackDelayTick > 0 then
			slasher.AttackDelayTick = slasher.AttackDelayTick - FrameTime() * KILL_DELAY_SPEED
		end

		slasher:SlasherFunction("OnTickBehaviour")
	
		SlashCo.AddFog({
			name = "SlasherFog",
			multiplier = 0.5 + (slasher:GetEyeSight() / 5),
			priority = 0,
			fogType = SlashCo.FogType.PLAYER,
			entity = slasher,
		})
	end

	if engine.TickCount() % math.floor(5 / engine.TickInterval()) ~= 0 then return end
	if SlashCo.CurRound.GameProgress <= -1 then return end

	local genProgs = {}
	for k, v in ipairs(gens) do
		genProgs[k] = v.Progress
	end

	local progress = 0
	local needed = SlashCo.GetGeneratorsNeeded()
	for i = 1, needed do
		local maxProg, progVal = 0
		for k, v in ipairs(genProgs) do
			if maxProg < v then
				maxProg = v
				progVal = k
			end
		end

		if maxProg == 0 then
			break
		end

		progress = progress + maxProg
		table.remove(genProgs, progVal)
	end

	progress = progress * (2 / needed) --scale to needed
	SlashCo.CurRound.GameProgress = math.ceil(progress)
end)

function SlashCo.Jumpscare(slasher, target)
	if not slasher:GetCanKill() then
		return
	end

	if slasher.KillDelayTick > 0 then
		return
	end

	if not IsValid(target) or not target:IsPlayer() then
		return
	end

	if target:Team() ~= TEAM_SURVIVOR then
		return
	end

	if slasher:GetPos():Distance(target:GetPos()) > slasher:SlasherValue("KillDistance",
			135) and not target:GetSurvivorBeingJumpscared() then
		return
	end

	if slasher:SlasherFunction("CanJumpscare", target) then
		return
	end

	target:SetSurvivorBeingJumpscared(true)
	target:SetSurvivorJumpscare(slasher:SlasherValue("ID", 0))
	target:Freeze(true)

	slasher:SetCanChase(false)
	local killSound = slasher:SlasherValue("KillSound")
	if killSound ~= "" then
		SlashCo.AudioSystem.EmitSound(slasher, killSound)
	end

	slasher:Freeze(true)
	slasher:SetInSlasherJumpscare(true)
	slasher.KillDelayTick = slasher:SlasherValue("KillDelay", 3)

	timer.Simple(slasher:SlasherValue("JumpscareDuration", 1.5), function()
		if IsValid(target) then
			target:SetSurvivorBeingJumpscared(false)
			target:SetSurvivorJumpscare(0)
			SlashCo.AudioSystem.EmitSound(target, "slashco/survivor/effectexpire_breath.mp3")
			target:Freeze(false)

			if IsValid(slasher) then
				target:TakeDamage(99999, slasher, slasher)
			else
				target:Kill()
			end
		end

		if IsValid(slasher) then
			slasher:Freeze(false)
			slasher:SetInSlasherJumpscare(false)
			slasher.CurrentChaseTick = 0
			slasher:SetCanChase(true)
			slasher:SlasherFunction("OnKillPlayer", target)
		end
	end)

	return true
end

function SlashCo.Attack(slasher, target, damage, condition)
	if slasher.AttackDelayTick > 0 then return end

	slasher.AttackDelayTick = slasher:SlasherValue("AttackDelay")

	local attackSound = slasher:SlasherValue("AttackSound")
	if attackSound ~= "" then
		SlashCo.AudioSystem.EmitSound(slasher, attackSound)
	end

	local forward = slasher:SlasherValue("AttackDistance", 135)

	slasher:LagCompensation(true)
	local tr = util.TraceHull({
		start = slasher:EyePos(),
		endpos = slasher:LocalToWorld(Vector(forward, 0, 30)),
		maxs = Vector(forward, 0, 30),
		mins = Vector(-forward, -0, -30),
		filter = slasher,
		ignoreworld = true,
	})
	slasher:LagCompensation(false)

	target = tr.Entity

	if target:IsValid() and (not target:IsPlayer() or
		(target:Team() == TEAM_SURVIVOR and not target:GetSurvivorBeingJumpscared() and (condition or condition == nil))) then

		local dmg = DamageInfo()
		dmg:SetDamageType(DMG_SLASH)
		dmg:SetAttacker(slasher)
		dmg:SetInflictor(slasher)
		dmg:SetDamage(damage)
		dmg:SetDamageForce(Vector(1, 1, 1)) -- required or else warnings are spammed
		dmg:SetDamagePosition(tr.HitPos) -- required or else warnings are spammed
		target:TakeDamageInfo(dmg)
	end

	if target:IsValid() and target:IsPlayer() and target:Team() == TEAM_SURVIVOR and (condition or condition == nil) then
		if damage >= target:Health() then
			slasher:SlasherFunction("OnKillPlayer", target)
		end

		slasher:SlasherFunction("OnSurvivorAttacked", target)
	end
end

function SlashCo.StopChase(slasher)
	slasher:SetInSlasherChaseMode(false)
	SlashCo.AudioSystem.StopSound("ChaseMusic", 5, slasher)
	slasher.ChaseActivationCooldown = slasher:SlasherValue("ChaseCooldown", 3)

	timer.Remove("SlashCoEndChase_" .. slasher:UserID())

	timer.Simple(0.25, function()
		if not IsValid(slasher) then
			return
		end
		SlashCo.AudioSystem.StopSound("ChaseMusic", 5, slasher)
	end)

	for _, ply in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
		if ply.SurvivorChased == slasher then
			ply.SurvivorChased = NULL
		end
	end

	local anyChasing = false
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		if slasher:GetInSlasherChaseMode() then
			anyChasing = true
			break
		end
	end

	if not anyChasing then
		SlashCo.RemoveFog("SlasherChase")
	end
end

function SlashCo.StartChaseMode(slasher, forceChase)
	if not forceChase then
		if (slasher.ChaseActivationCooldown or 0) > 0 then return end

		if not slasher:GetCanChase() then return end

		slasher:LagCompensation(true)
		local trace = slasher:GetEyeTrace()
		slasher:LagCompensation(false)

		local target
		local isFound = false
		local dist = slasher:SlasherValue("ChaseRange", 1000)
		if trace.Entity:IsPlayer() and trace.Entity:Team() == TEAM_SURVIVOR
				and slasher:GetPos():Distance(trace.Entity:GetPos()) < dist then

			target = trace.Entity
			isFound = true
		end

		if not isFound then
			local found = ents.FindInCone(slasher:GetPos(), trace.Normal, dist, slasher:SlasherValue("ChaseRadius", 0.91))
			for _, ent in ipairs(found) do
				if ent:IsPlayer() and ent:Team() == TEAM_SURVIVOR then
					target = ent
					break
				end
			end

			if not IsValid(target) then return end
			local tr = util.TraceLine({
				start = slasher:EyePos(),
				endpos = target:WorldSpaceCenter(),
				filter = slasher
			})

			if tr.Entity ~= target then return end
			if slasher:GetPos():Distance(target:GetPos()) >= dist then return end
		end
	end

	-- Even if you use forceChase, you should never start a chase while being in a case!
	if slasher:GetInSlasherChaseMode() then
		SlashCo.StopChase(slasher)
		return
	end

	local duration = slasher:SlasherValue("ChaseDuration", 10) * 10 + 45
	local curSlasher = slasher:GetNW2String("Slasher")
	timer.Create("SlashCoEndChase_" .. slasher:UserID(), duration, 1, function()
		if not IsValid(slasher) or slasher:GetNW2String("Slasher") ~= curSlasher then return end

		SlashCo.StopChase(slasher)
	end)

	slasher:SetInSlasherChaseMode(true)
	slasher.CurrentChaseTick = 0
	slasher.ChaseActivationCooldown = slasher:SlasherValue("ChaseCooldown", 3)
	SlashCo.AudioSystem.PlaySound({
		soundPath = slasher:SlasherValue("ChaseMusic"),
		identifier = "ChaseMusic",
		minDistance = 1000 * SlashCo.MapSize,
		maxDistance = 3000 * SlashCo.MapSize,
		looping = true,
		entity = slasher,
		volume = 0.7,
		fadeIn = 0,
	})

	SlashCo.AddFog({
		name = "SlasherChase",
		fogType = SlashCo.FogType.GLOBAL,
		priority = 0,
		worldColorScaleR = 1.25,
		worldColorScaleG = 0.7,
		worldColorScaleB = 0.7,
	})
end

function SlashCo.BustDoor(slasher, target, force, callback, noRecursive)
	if not IsValid(target) then
		if callback then
			callback(false)
		end
		return
	end

	local doors = {}
	local name = target:GetName()
	for _, ent in ipairs(ents.FindInSphere(target:WorldSpaceCenter(), 100)) do
		if ent:GetName() == name and SlashCo.IsValidDoor(ent) then
			table.insert(doors, ent)
		end
	end

	if #doors == 0 then
		if callback then
			callback(false)
		end
		return
	end

	for _, door in ipairs(doors) do
		door:Fire("Open")
	end

	timer.Simple(0.05, function()
		if not IsValid(slasher) then
			if callback then
				callback(false)
			end
			return
		end

		local props = {}
		for _, door in ipairs(doors) do
			if not IsValid(door) then continue end

			local prop = ents.Create("sc_broken_door")
			local model = door:GetModel()
			prop:SetModel(model)
			prop:SetMoveType(MOVETYPE_NONE)
			--prop:SetCollisionGroup( COLLISION_GROUP_PASSABLE_DOOR )
			prop:SetPos(door:GetPos() + slasher:GetForward() * 6 + Vector(0, 0, 1))
			prop:SetAngles(door:GetAngles())
			prop:Spawn()
			prop:Activate()
			prop:PhysicsInit(SOLID_VPHYSICS)
			prop:SetSkin(door:GetSkin())
			local phys = prop:GetPhysicsObject()
			if phys:IsValid() then
				phys:Wake()
				phys:ApplyForceCenter(isvector(force) and force or (slasher:GetForward() * force))
			end

			local doorPhys = door:GetPhysicsObject()
			local surf = IsValid(doorPhys) and doorPhys:GetMaterial() or nil
			if surf then
				if surf.name == "wood" then
					SlashCo.AudioSystem.EmitSound(door:GetPos(), "physics/wood/wood_crate_break" .. math.random(1, 5) .. ".wav")
				elseif surf.name == "metal" then
					SlashCo.AudioSystem.EmitSound(door:GetPos(), "physics/metal/metal_box_break" .. math.random(1, 2) .. ".wav")
				end
			end

			door:Remove()

			table.insert(props, prop)
		end

		if callback then
			callback(true, props)
		end
	end)
end

-- RaphaelIT7: This is intentionally server only to avoid desync!
function SlashCo.AddSlasherAnger(slasher, anger)
	slasher:SetSlasherAnger(math.Clamp(SlashCo.GetSlasherAnger(slasher) + anger, 0, 100))
end

--[[
	We could remove this one since all of the sounds are .ogg but we can just keep it because why not.
	There are also ambient_high sounds but we use thoes instead for when a player gets chased.
]]
local lowAmbientTracks = {
	"slashco/ambienttrack/ambient_low1.ogg",
	"slashco/ambienttrack/ambient_low2.ogg",
	"slashco/ambienttrack/ambient_low3.ogg",
	"slashco/ambienttrack/ambient_low4.ogg",
	"slashco/ambienttrack/ambient_low5.ogg",
}
local midAmbientTracks = {
	"slashco/ambienttrack/ambient_mid1.mp3",
	"slashco/ambienttrack/ambient_mid2.mp3",
	"slashco/ambienttrack/ambient_mid3.ogg",
	"slashco/ambienttrack/ambient_mid4.ogg",
	"slashco/ambienttrack/ambient_mid5.ogg",
}
GameData.MapAmbientTrack = "sound/slashco/maps/" .. GameData.Map .. ".mp3"
GameData.HasMapAmbientTrack = file.Exists(GameData.MapAmbientTrack, "GAME")
timer.Create("SlashCo:SlasherAnger", 1, 0, function()
	if GameData.IsLobby or SlashCo.State ~= SlashCo.States.IN_GAME then return end

	local hasCustomBackgroundMusic = false
	local backgroundMusic = nil -- change the file later.
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		slasher:SlasherFunction("OnAngerTick")
		hook.Run("SlashCo:OnAngerTick", slasher)

		if slasher:SlasherValue("CustomBackgroundMusic", false) then
			hasCustomBackgroundMusic = true -- One of the slashers has custom background music, so we shouldn't interfere with it.
		end

		local anger = SlashCo.GetSlasherAnger(slasher)
		if anger > 75 then
			backgroundMusic = slasher:SlasherValue("HighAngerBackgroundMusic", backgroundMusic)
		elseif anger > 50 then
			backgroundMusic = slasher:SlasherValue("MediumAngerBackgroundMusic", backgroundMusic)
		elseif anger > 25 then
			backgroundMusic = slasher:SlasherValue("LowAngerBackgroundMusic", backgroundMusic)
		end
	end

	if hasCustomBackgroundMusic then return end
	if GameData.HelicopterMusic then return end

	local highestAnger = SlashCo.GetHighestSlasherAnger()
	if (not backgroundMusic or backgroundMusic == "") and SlashCo.AudioSystem.ShouldPlayBackgroundMusic() then
		GameData.AmbientID = GameData.AmbientID or math.random(1, 5)

		if highestAnger < 75 then
			backgroundMusic = lowAmbientTracks[GameData.AmbientID]
		else
			backgroundMusic = midAmbientTracks[GameData.AmbientID]
		end

		if GameData.HasMapAmbientTrack then
			backgroundMusic = GameData.MapAmbientTrack
		end

		--SlashCo.AudioSystem.DisableBackgroundMusic()
		--return
	end

	if not SlashCo.AudioSystem.ShouldPlayBackgroundMusic() or backgroundMusic != SlashCo.AudioSystem.GetBackgroundMusic() then
		SlashCo.AudioSystem.SetBackgroundMusic(backgroundMusic, SlashCo.GetGlobalSlasherAnger() / 100)
		SlashCo.AudioSystem.EnableBackgroundMusic()
	else
		SlashCo.AudioSystem.SetBackgroundMusicVolume(SlashCo.GetGlobalSlasherAnger() / 100)
	end
end)

hook.Add("SlashCo:PlayerDeath", "SlashCo:RunSlasherPlayerDeath", function(victim)
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		slasher:SlasherFunction("OnPlayerDeath", victim)
	end
end)

hook.Add("SlashCo:OnBeerKegExplode", "SlashCo:RunSlasherFunction", function(beerkeg)
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		slasher:SlasherFunction("OnBeerKegExplode", beerkeg)
	end
end)