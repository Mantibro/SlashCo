local SLASHER = {}

SLASHER.Name = "Trollge"
SLASHER.Aliases = {
	"Comedy",
}
SLASHER.Class = SlashCo.SlasherClass.Umbra
SLASHER.DangerLevel = SlashCo.DangerLevel.Devastating
SLASHER.IsSelectable = true
SLASHER.Model = "models/slashco/slashers/trollge/trollge.mdl"
SLASHER.GasCanMod = 0
SLASHER.KillDelay = 1.5
SLASHER.ProwlSpeed = 150
SLASHER.ChaseSpeed = 295
SLASHER.Perception = 1.0
SLASHER.Eyesight = 2
SLASHER.KillDistance = 100
SLASHER.ChaseRange = 0
SLASHER.ChaseRadius = 0.0
SLASHER.ChaseDuration = 0.0
SLASHER.ChaseCooldown = 3
SLASHER.JumpscareDuration = 2
SLASHER.ChaseMusic = ""
SLASHER.KillSound = "slashco/slasher/trollge/trollge_kill.mp3"
SLASHER.Description = "Trollge_desc"
SLASHER.ProTip = "Trollge_tip"
SLASHER.SpeedRating = "★★☆☆☆"
SLASHER.EyeRating = "★★☆☆☆"
SLASHER.DiffRating = "★★★★★"
SLASHER.AngerIncrease = 10
SLASHER.AngerPassiveGain = 0.05
SLASHER.AngerChaseGain = 0
-- Only when he's really angry his ambiance should play. This is why we only set it for HighAnger.
SLASHER.HighAngerBackgroundMusic = "slashco/slasher/trollge/trollge_chase.ogg"

function SLASHER.OnBalanceForPlayers(totalSurvivors, additionalSurvivors)
	if additionalSurvivors > 0 then
		SLASHER.ProwlSpeed = 150 + (3 * additionalSurvivors)
		SLASHER.ChaseSpeed = 295 + (0.5 * additionalSurvivors)
	end
end

local function PlayBreathing(slasher)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/trollge/trollge_breathing.mp3",
		identifier = "TrollgeBreath",
		minDistance = 350,
		maxDistance = 700,
		looping = true,
		entity = slasher,
		volume = 1,
		fadeIn = 0,
	})
end

local function StopBreathing(slasher)
	SlashCo.AudioSystem.StopSound("TrollgeBreath", 0.5, slasher)
end

local function StopStage1(slasher)
	SlashCo.AudioSystem.StopSound("TrollgeStage1", 0.5, slasher)
end

local function PlayTransition(slasher)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/trollge/trollge_transition.mp3",
		identifier = "TrollgeTransition",
		minDistance = 15000,
		maxDistance = 20000,
		entity = slasher,
		volume = 1,
		fadeIn = 0,
	})
end

function SLASHER.OnSpawn(slasher)
	PlayBreathing(slasher)

	slasher.TrollgeStage = 0
	slasher.ClawCooldown = 0
	slasher.TrollgeBlood = 0
	slasher.TrollgeDashing = 0
end

function SLASHER.GetSpeed(slasher)
	if slasher:GetNW2Bool("TrollgeStage2") then
		return 450, SLASHER.ChaseSpeed
	elseif slasher:GetNW2Bool("TrollgeStage1") then
		return 280, 150
	end
end

local DASH_SLOW_TICKS = 4
local function stopDash(slasher)
	if not slasher:GetNW2Bool("TrollgeDashFinish") then
		SlashCo.AudioSystem.StopSound("TrollgeScreech", 0.5, slasher)

		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/trollge/trollge_exhaust.mp3",
			identifier = "TrollgeExhaust",
			minDistance = 200,
			maxDistance = 700,
			entity = slasher,
			volume = 1,
			fadeIn = 0,
		})

		slasher.TrollgeDashing = 0
		slasher:SetNW2Bool("TrollgeDashFinish", true)
		
		timer.Simple(1.8, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Bool("TrollgeDashFinishAnim", true)
		end)

		timer.Simple(8, function()
			if not IsValid(slasher) then return end

			slasher.TrollgeDashing = 0
			slasher:Freeze(false)
			slasher:SetNW2Int("TrollgeDashHit", 0)
			slasher:SetNW2Bool("TrollgeDashFinish", false)
			slasher:SetNW2Bool("TrollgeDashing", false)
			slasher:SetNW2Bool("TrollgeDashFinishAnim", false)
			slasher.ClawCooldown = 1.99
		end)
	end
end

function SLASHER.OnTickBehaviour(slasher)
	local stage = slasher.TrollgeStage --Stage
	local ClawCD = math.Clamp(slasher.ClawCooldown or 0, 0, 2) --Claw cooldown
	slasher.ClawCooldown = ClawCD
	local Blood = slasher.TrollgeBlood or 0 --blood
	local Dashing = slasher.TrollgeDashing or 0 --dashing

	local final_eyesight = SLASHER.Eyesight
	local final_perception = SLASHER.Perception

	if math.random(1, 1000) == 1 then
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/trollge/troll_limb" .. math.random(1, 9) .. ".mp3",
			identifier = "TrollgeLimb",
			minDistance = 250,
			maxDistance = 500,
			entity = slasher,
			volume = 1,
			fadeIn = 0,
		})
	end

	if ClawCD > 0 then
		slasher.ClawCooldown = ClawCD - FrameTime()
	end

	if stage == 0 then
		slasher:SetNW2Bool("TrollgeStage1", false)
		slasher:SetNW2Bool("TrollgeStage2", false)
	end

	if stage == 1 then
		slasher:SetNW2Bool("TrollgeStage1", true)
		slasher:SetNW2Bool("TrollgeStage2", false)

		local movement = slasher:GetVelocity():Length()
		final_eyesight = math.Clamp(10 - (movement / 35), 2, 10)
		final_perception = math.Clamp(5 - (movement / 60), 1, 5)
	end

	if stage == 2 then
		slasher:SetNW2Bool("TrollgeStage1", false)
		slasher:SetNW2Bool("TrollgeStage2", true)

		SlashCo.AudioSystem.DisableBackgroundMusic()
		SlashCo.AudioSystem.SetBackgroundMusicVolume(0)
	end

	if not slasher:GetNW2Bool("TrollgeTransition") and not slasher:GetNW2Bool("TrollgeStage1") and SlashCo.CurRound.GameProgress > 4 and stage < 1 then
		slasher:SetNW2Bool("TrollgeTransition", true)
		slasher:SetNW2Bool("TrollgePhase1Swap", true)
		slasher:Freeze(true)
		StopBreathing(slasher)
		PlayTransition(slasher)

		for _, ply in player.Iterator() do
			ply:SetNW2Bool("DisplayTrollgeTransition", true)
		end

		timer.Simple(7, function()
			if not IsValid(slasher) then return end

			--transit
			StopBreathing(slasher)
			slasher.TrollgeStage = 1
			slasher:SetNW2Bool("TrollgeTransition", false)
			slasher:SetNW2Bool("TrollgePhase1Swap", false)
			slasher:Freeze(false)
			SlashCo.AudioSystem.PlaySound({
				soundPath = "slashco/slasher/trollge/trollge_stage1.ogg",
				identifier = "TrollgeStage1",
				minDistance = 550,
				maxDistance = 1100,
				looping = true,
				entity = slasher,
				volume = 0.9,
				fadeIn = 0,
			})

			slasher:SetCanKill(true)

			for _, ply in player.Iterator() do
				ply:SetNW2Bool("DisplayTrollgeTransition", false)
			end
		end)
	end

	if not slasher:GetNW2Bool("TrollgeTransition") and not slasher:GetNW2Bool("TrollgeStage2") and SlashCo.CurRound.GameProgress > (10 - (Blood / 2)) and stage == 1 
		or not slasher:GetNW2Bool("TrollgeTransition") and not slasher:GetNW2Bool("TrollgeStage2") and slasher.TrollgeBlood == 8 and SlashCo.CurRound.DistressBeaconUsed then

		slasher:SetNW2Bool("TrollgeTransition", true)
		slasher:SetNW2Bool("TrollgePhase2Swap", true)
		slasher:Freeze(true)
		StopStage1(slasher)
		PlayTransition(slasher)

		for _, ply in player.Iterator() do
			ply:SetNW2Bool("DisplayTrollgeTransition", true)
		end

		timer.Simple(7, function()
			if not IsValid(slasher) then return end

			--transit
			StopStage1(slasher)
			slasher.TrollgeStage = 2
			slasher:SetNW2Bool("TrollgeTransition", false)
			slasher:SetNW2Bool("TrollgePhase2Swap", false)
			slasher:Freeze(false)
			SlashCo.AudioSystem.PlaySound({
				soundPath = "slashco/slasher/trollge/trollge_stage6.ogg",
				identifier = "TrollgeStage2",
				minDistance = 1100 * SlashCo.MapSize,
				maxDistance = 2200 * SlashCo.MapSize,
				looping = true,
				isMusic = true,
				entity = slasher,
				volume = 0.7,
				fadeIn = 0,
			})

			final_eyesight = 10

			for _, ply in player.Iterator() do
				ply:SetNW2Bool("DisplayTrollgeTransition", false)
			end
		end)
	end

	if slasher:GetNW2Int("TrollgeStage") ~= stage then
		slasher:SetNW2Int("TrollgeStage", stage)
	end

	if slasher:GetNW2Bool("TrollgeDashing") then
		local target = nil

		if not slasher:GetNW2Bool("TrollgeDashFinish") then
			slasher:LagCompensation(true)
			local tr = util.TraceHull({
				start = slasher:EyePos(),
				endpos = slasher:LocalToWorld(Vector(45, 0, 30)),
				maxs = Vector(15, 15, 60),
				mins = Vector(-15, -15, -60),
				filter = slasher,
				ignoreworld = true,
			})
			slasher:LagCompensation(false)

			local target = tr.Entity
			local damage = 50

			if target:IsValid() and (not target:IsPlayer() or target:Team() == TEAM_SURVIVOR) then
				local dmg = DamageInfo()
				dmg:SetDamageType(DMG_SLASH)
				dmg:SetAttacker(slasher)
				dmg:SetInflictor(slasher)
				dmg:SetDamage(damage)
				dmg:SetDamageForce(Vector(1, 1, 1))
				dmg:SetDamagePosition(tr.HitPos)
				target:TakeDamageInfo(dmg)
			end

			SlashCo.BustDoor(slasher, target, 25000)
			slasher:SetVelocity(slasher:GetForward() * 100)

			if Dashing == 0 then
				timer.Simple(6, function()
					if not IsValid(slasher) then return end

					stopDash(slasher)
				end)
			end

			slasher.TrollgeDashing = Dashing + 1

			local DASH_HIT_NONE = 1
			local DASH_HIT_PLAYER = 2
			local DASH_HIT_WALL = 3

			if target:IsValid() and not (target:GetClass() == "prop_ragdoll" or target:IsPlayer()) then
				stopDash(slasher)
				slasher:SetNW2Int("TrollgeDashHit", DASH_HIT_WALL)
			end

			if target:IsValid() and target:IsPlayer() then
				stopDash(slasher)
				slasher:SetNW2Int("TrollgeDashHit", DASH_HIT_PLAYER)

				if target:Team() ~= TEAM_SURVIVOR then return end

				local vPoint = target:GetPos() + Vector(0, 0, 50)
				local bloodfx = EffectData()
				bloodfx:SetOrigin(vPoint)
				util.Effect("BloodImpact", bloodfx)

				SlashCo.AudioSystem.PlaySound({
					soundPath = "slashco/slasher/trollge/trollge_hit.mp3",
					identifier = "TrollgeHit",
					minDistance = 600,
					maxDistance = 800,
					entity = target,
					volume = 1,
					fadeIn = 0,
				})

				if slasher.TrollgeStage == 0 then
					slasher.TrollgeBlood = slasher.TrollgeBlood + 1 + SlashCo.CurRound.OfferingData.Singularity
					slasher:SetNW2Int("TrollgeBlood", slasher.TrollgeBlood)
					SlashCo.AddSlasherAnger(slasher, SLASHER.AngerIncrease)
				end
			end

			local speed = slasher:GetVelocity():Length()
			local slow = (slasher.TrollgeDashing > 50 and speed < 450) or (slasher.TrollgeDashing < 50 and speed < 250)
			slasher.TrollgeDashSlowTicks = slow and ((slasher.TrollgeDashSlowTicks or 0) + 1) or 0

			-- RaphaelIT7: We delay the slow by a few ticks to avoid cases where you may hit a small edge while dashing
			if slasher.TrollgeDashSlowTicks >= DASH_SLOW_TICKS then
				local noHit = slasher.TrollgeDashing > 50
				slasher.TrollgeDashSlowTicks = 0
				stopDash(slasher)
				slasher:SetNW2Int("TrollgeDashHit", noHit and DASH_HIT_NONE or DASH_HIT_WALL)
			end
		end
	end

	local find = ents.FindInSphere(slasher:GetPos(), 60)
	for f = 1, #find do
		local ent = find[f]

		if ent:GetClass() == "sc_balkanboost" and not slasher:GetNW2Bool("TrollgeStage2") and not slasher:GetNW2Bool("TrollgeBalkanSwap") then
			--WHAT HAVE YOU DONE...
			ent:Remove()
			slasher.TrollgeBlood = 8
			slasher:SetNW2Bool("TrollgeTransition", true)
			slasher:SetNW2Bool("TrollgeBalkanSwap", true)
			slasher:Freeze(true)
			StopBreathing(slasher)
			StopStage1(slasher)
	 		PlayTransition(slasher)

			for _, ply in player.Iterator() do
				ply:SetNW2Bool("DisplayTrollgeTransition", true)
			end

			timer.Simple(7, function()
				if not IsValid(slasher) then return end

				--transit
				StopBreathing(slasher)
				StopStage1(slasher)
				slasher.TrollgeStage = 2
				slasher:SetNW2Bool("TrollgeTransition", false)
				slasher:SetNW2Bool("TrollgeBalkanSwap", false)
				slasher:Freeze(false)
				SlashCo.AddSlasherAnger(slasher, 100)
				SlashCo.AudioSystem.PlaySound({
					soundPath = "slashco/slasher/trollge/trollge_stage6.ogg",
					identifier = "TrollgeStage2Balkan",
					minDistance = 1100 * SlashCo.MapSize,
					maxDistance = 2200 * SlashCo.MapSize,
					looping = true,
					isMusic = true,
					entity = slasher,
					volume = 0.7,
					fadeIn = 0,
				})

				final_eyesight = 10
				slasher:SetCanKill(true)

				for _, ply in player.Iterator() do
					ply:SetNW2Bool("DisplayTrollgeTransition", false)
				end
			end)
		end
	end

	slasher:SetEyeSight(final_eyesight)
	slasher:SetPerception(final_perception)
end

function SLASHER.Move(ply, mv)
	if not ply:GetNW2Bool("TrollgeStage2") then
		if ply.TrollgeMoveSet then
			ply:SetGravity(ply.TrollgeGravity)
			ply:SetHullDuck(ply.TrollgeDuckMin, ply.TrollgeDuckMax)
			ply:SetViewOffsetDucked(ply.TrollgeViewDuck)
			ply.TrollgeMoveSet = nil
		end

		return
	end

	local newVel = Vector() -- DO NOT replace with vector_origin
	local ang = mv:GetMoveAngles()
	local speed = ply:GetRunSpeed()
	local f, r = 0, 0

	-- movement keys

	if mv:KeyDown(IN_JUMP) then
		newVel:Add(vector_up * speed)
	end
	if mv:KeyDown(IN_DUCK) then
		newVel:Add(vector_up * -speed)
	end

	local aF = (ang:Forward() * Vector(1, 1, 0)):GetNormalized()
	if mv:KeyDown(IN_FORWARD) then
		newVel:Add(aF * speed)
		f = f + 1
	end
	if mv:KeyDown(IN_BACK) then
		newVel:Add(aF * -speed)
		f = f - 1
	end

	if mv:KeyDown(IN_MOVERIGHT) then
		newVel:Add(ang:Right() * speed)
		r = r + 1
	end
	if mv:KeyDown(IN_MOVELEFT) then
		newVel:Add(ang:Right() * -speed)
		r = r - 1
	end

	if math.abs(f) + math.abs(r) == 2 then
		newVel:Mul(0.707)
	end

	-- stay close to ground

	local tr = util.TraceLine({
		start = ply:GetPos(),
		endpos = ply:GetPos() - vector_up * 500,
		filter = ply
	})

	if tr.Fraction > 0.5 and newVel.z > 0 then
		newVel.z = 0
	end
	if tr.Fraction > 0.65 then
		newVel.z = newVel.z - speed * (tr.Fraction - 0.65) / 0.35
	end

	-- sprint/walk

	local friction = 0.02
	if mv:KeyDown(IN_SPEED) then
		newVel:Mul(1.5)
		friction = 0.007
	end
	if mv:KeyDown(IN_WALK) then
		newVel:Mul(0.5)
		friction = 0.08
	end

	-- apply

	local vel = mv:GetVelocity() * (1 - friction) + newVel * FrameTime() * friction * 66.666
	mv:SetVelocity(vel)
	ply:SetGroundEntity(NULL)

	if not ply.TrollgeMoveSet then
		ply.TrollgeDuckMin, ply.TrollgeDuckMax = ply:GetHullDuck()
		ply.TrollgeGravity = ply:GetGravity()
		ply.TrollgeViewDuck = ply:GetViewOffsetDucked()

		ply:SetGravity(0.00000000000000001)
		ply:SetHullDuck(ply:GetHull())
		ply:SetViewOffsetDucked(ply:GetViewOffset())
		ply.TrollgeMoveSet = true
	end
end

function SLASHER.OnPrimaryFire(slasher, target)
	if slasher.TrollgeStage ~= 0 then
		SlashCo.Jumpscare(slasher, target)
		return
	end

	if slasher.ClawCooldown > 0.01 then return end
	if slasher:GetNW2Bool("TrollgeTransition") then return end
	if slasher:GetNW2Bool("TrollgeDashing") then return end
	if slasher:GetNW2Bool("TrollgeDashFinish") then return end

	slasher.ClawCooldown = slasher.ClawCooldown + 0.5
	slasher:SetNW2Bool("TrollgeSlashing", false)
	timer.Remove("TrollgeSlashDecay")

	timer.Simple(0.3, function()
		if not IsValid(slasher) then return end

		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/trollge/trollge_swing.mp3",
			identifier = "TrollgeSwing",
			minDistance = 600,
			maxDistance = 800,
			entity = slasher,
			volume = 1,
			fadeIn = 0,
		})

		if SERVER then
			slasher:LagCompensation(true)
			local tr = util.TraceHull({
				start = slasher:EyePos(),
				endpos = slasher:LocalToWorld(Vector(45, 0, 0)),
				maxs = Vector(30, 30, 60),
				mins = Vector(-30, -30, -60),
				filter = slasher,
				ignoreworld = true,
			})
			slasher:LagCompensation(false)

			local target = tr.Entity
			local damage = 10

			if target:IsValid() and (not target:IsPlayer() or target:Team() == TEAM_SURVIVOR) then
				local dmg = DamageInfo()
				dmg:SetDamageType(DMG_SLASH)
				dmg:SetAttacker(slasher)
				dmg:SetInflictor(slasher)
				dmg:SetDamage(damage)
				dmg:SetDamageForce(Vector(1, 1, 1))
				dmg:SetDamagePosition(tr.HitPos)
				target:TakeDamageInfo(dmg)
			end

			if IsValid(target) and target:IsPlayer() then
				if target:Team() ~= TEAM_SURVIVOR then return end

				local vPoint = target:GetPos() + Vector(0, 0, 50)
				local bloodfx = EffectData()
				bloodfx:SetOrigin(vPoint)
				util.Effect("BloodImpact", bloodfx)

				SlashCo.AudioSystem.PlaySound({
					soundPath = "slashco/slasher/trollge/trollge_hit.mp3",
					identifier = "TrollgeHit1",
					minDistance = 600,
					maxDistance = 800,
					entity = target,
					volume = 1,
					fadeIn = 0,
				})

				if slasher.TrollgeStage == 0 then
					slasher.TrollgeBlood = slasher.TrollgeBlood + 1 + SlashCo.CurRound.OfferingData.Singularity
					slasher:SetNW2Int("TrollgeBlood", slasher.TrollgeBlood)
					SlashCo.AddSlasherAnger(slasher, SLASHER.AngerIncrease)
				end
			end
		end
	end)

	timer.Simple(0.1, function()
		if not IsValid(slasher) then return end

		slasher:SetNW2Bool("TrollgeSlashing", true)

		timer.Create("TrollgeSlashDecay", 0.6, 1, function()
			if not IsValid(slasher) then return end

			slasher:SetNW2Bool("TrollgeSlashing", false)
		end)
	end)
end

function SLASHER.OnMainAbilityFire(slasher)
	if slasher.TrollgeStage == 2 then return end
	if slasher:GetNW2Bool("TrollgeDashing") then return end
	if slasher.ClawCooldown > 0.01 then return end

	slasher:SetNW2Bool("TrollgeDashing", true)

	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/trollge/trollge_screech.mp3",
		identifier = "TrollgeScreech",
		minDistance = 400,
		maxDistance = 1200,
		entity = slasher,
		volume = 1,
		fadeIn = 0,
		doppler = 1,
	})

	slasher:Freeze(true)
	slasher.ClawCooldown = 3
	slasher.TrollgeDashing = 0
	slasher.TrollgeDashSlowTicks = 0
	slasher:SetVelocity(slasher:GetForward() * 1000)
end

function SLASHER.ChaseLight(slasher)
	if slasher:GetNW2Bool("TrollgeStage2") then
		return 255, 0, 0, 5, 2500
	end
end

function SLASHER.Thirdperson(ply)
	return ply:GetNW2Bool("TrollgeDashing") or ply:GetNW2Bool("TrollgeDashFinish") or ply:GetNW2Bool("TrollgeStun") or ply:GetNW2Bool("TrollgeTransition")
end

function SLASHER.OnHitByPocketSand(slasher, ply, additionalRage) -- additionalRage is used by OnHitByBeerKeg
	StopBreathing(slasher)
	slasher:SetNW2Bool("TrollgeStun", true)
	slasher:Freeze(true)

	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/trollge/troll_blind_" .. math.random(1, 2) .. ".mp3",
		identifier = "TrollgeBlinded",
		minDistance = 2000,
		maxDistance = 5000,
		entity = slasher,
		volume = 1,
		fadeIn = 0,
	})

	SlashCo.AddSlasherAnger(slasher, 5 + (additionalRage or 0)) -- We did not like that
	timer.Simple(9, function()
		if not IsValid(slasher) then return end

		if slasher.TrollgeStage == 0 then
			PlayBreathing(slasher)
		end

		slasher:Freeze(false)
		slasher:SetNW2Bool("TrollgeStun", false)
	end)
end
SLASHER.OnHitByBeerKeg = function(slasher) SLASHER.OnHitByPocketSand(slasher, nil, 10) end -- When hit by a BeerKeg we in total add +15 anger.
SLASHER.OnHitByTeslaCoil = function(slasher) SLASHER.OnHitByPocketSand(slasher, nil, 10) end

function SLASHER.Animator(ply)
	local trollge_stage1 = ply:GetNW2Bool("TrollgeStage1")
	local trollge_stage2 = ply:GetNW2Bool("TrollgeStage2")
	local trollge_slashing = ply:GetNW2Bool("TrollgeSlashing")
	local trollge_dashing = ply:GetNW2Bool("TrollgeDashing")
	local trollge_dashend = ply:GetNW2Bool("TrollgeDashFinish")
	local trollge_swap1 = ply:GetNW2Bool("TrollgePhase1Swap")
	local trollge_swap2 = ply:GetNW2Bool("TrollgePhase2Swap")
	local trollge_swap_balkan = ply:GetNW2Bool("TrollgeBalkanSwap")
	local trollge_stun = ply:GetNW2Bool("TrollgeStun")
	local trollge_kill = ply:GetInSlasherJumpscare()

	if not trollge_slashing and not trollge_swap1 and not trollge_swap2 and not trollge_swap_balkan and not trollge_kill and not trollge_dashend and not ply.anim_special then
		ply.anim_antispam = false
	end

	ply:SetPoseParameter("body_pitch", -ply:EyeAngles().pitch)
	ply:SetPoseParameter("body_yaw", -(math.AngleDifference(ply:EyeAngles().y, select(2, ply:GetBonePosition(0)).y) + 90))
	ply:SetPoseParameter("move_x", ply:GetVelocity():Length() / 100)

	if not trollge_stage1 and not trollge_stage2 then
		if ply:IsOnGround() then
			ply.CalcIdeal = ACT_HL2MP_WALK
			ply.CalcSeqOverride = ply:LookupSequence("phase0_walk")
		else
			ply.CalcSeqOverride = ply:LookupSequence("phase0_airwalk")
		end

		if ply:GetVelocity():Length() < 30 then
			ply.CalcIdeal = ACT_IDLE
			ply.CalcSeqOverride = ply:LookupSequence("phase0_idle")
		end

		if trollge_slashing and (not ply.anim_antispam) then
			local r = math.random(1, 2)
			local SlashAnim = ""
			if r == 1 then
				SlashAnim = "phase0_attack_left"
			else
				SlashAnim = "phase0_attack_right"
			end

			ply:AddVCDSequenceToGestureSlot(1, ply:LookupSequence(SlashAnim), 0, true)
			ply.anim_antispam = true
		end
	elseif trollge_stage2 then
		ply.CalcSeqOverride = ply:LookupSequence("phase2_fly")

		if ply:GetVelocity():Length() < 30 then
			ply.CalcIdeal = ACT_IDLE
			ply.CalcSeqOverride = ply:LookupSequence("phase2_idle")
		end

		if trollge_kill then
			ply.CalcSeqOverride = ply:LookupSequence("phase2_kill")

			if not ply.anim_antispam then
				ply:SetCycle(0)
				ply.anim_antispam = true
			end
		end
	else
		if ply:IsOnGround() then
			if ply:IsSprinting() then
				ply.CalcIdeal = ACT_HL2MP_RUN
				ply.CalcSeqOverride = ply:LookupSequence("phase1_run")
			else
				ply.CalcIdeal = ACT_HL2MP_WALK
				ply.CalcSeqOverride = ply:LookupSequence("phase1_walk")
			end
		else
			ply.CalcSeqOverride = ply:LookupSequence("phase1_airwalk")
		end

		if ply:GetVelocity():Length() < 30 then
			ply.CalcIdeal = ACT_IDLE

			if not ply.anim_special then
				ply.CalcSeqOverride = ply:LookupSequence("phase1_idle")

				if math.random(1, 500) == 1 then
					ply.anim_special = true
				end
			else
				ply.CalcSeqOverride = ply:LookupSequence("phase1_idle_special")

				timer.Simple(7.5, function()
					if not IsValid(ply) then return end
					if not ply.anim_special then return end

					ply.anim_special = false
				end)

				if not ply.anim_antispam then
					ply:SetCycle(0)
					ply.anim_antispam = true
				end
			end
		else
			ply.anim_special = false
		end

		if trollge_kill then
			ply.CalcSeqOverride = ply:LookupSequence("phase1_kill")

			if not ply.anim_antispam then
				ply:SetCycle(0)
				ply.anim_antispam = true
			end
		end
	end

	if trollge_swap1 then
		ply.CalcSeqOverride = ply:LookupSequence("phase_swap_1")

		if not ply.anim_antispam then
			ply:SetCycle(0)
			ply.anim_antispam = true
		end
	end

	if trollge_swap2 then
		ply.CalcSeqOverride = ply:LookupSequence("phase_swap_2")

		if not ply.anim_antispam then
			ply:SetCycle(0)
			ply.anim_antispam = true
		end
	end

	if trollge_swap_balkan then
		ply.CalcSeqOverride = ply:LookupSequence("phase_swap_balkan")

		if not ply.anim_antispam then
			ply:SetCycle(0)
			ply.anim_antispam = true
		end
	end

	if trollge_dashing and not trollge_dashend then
		ply.CalcSeqOverride = ply:LookupSequence("dash_all_loop")
	end

	local trollge_dash_hit = ply:GetNW2Int("TrollgeDashHit")
	local trollge_dashend_loop = ply:GetNW2Bool("TrollgeDashFinishAnim")

	if trollge_dashend then
		if trollge_dash_hit == 1 and not trollge_dashend_loop then -- hit nothing
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_hitair")
		elseif trollge_dashend_loop then
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_loop_stun")
		end

		if trollge_dash_hit == 2 and not trollge_dashend_loop then -- hit player
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_hit")
		elseif trollge_dashend_loop then
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_loop_hit")
		end

		if trollge_dash_hit == 3 and not trollge_dashend_loop then -- hit wall
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_hitwall")
		elseif trollge_dashend_loop then
			ply.CalcSeqOverride = ply:LookupSequence("dash_all_loop_stun")
		end

		if not ply.anim_antispam then
			ply:SetCycle(0)
			ply.anim_antispam = true
		end
	end

	if trollge_stun then
		ply.CalcSeqOverride = ply:LookupSequence("stun_generic")
	end

	return ply.CalcIdeal, ply.CalcSeqOverride
end

function SLASHER.CanSeeFlashlights(ply)
	return false
end

local avatarTable = {
	default = Material("slashco/ui/icons/slasher/trollge"),
	stage1 = Material("slashco/ui/icons/slasher/trollge_s1"),
	stage2 = Material("slashco/ui/icons/slasher/trollge_s2")
}

local killTable = {
	default = Material("slashco/ui/icons/slasher/unknown"),
	["d/"] = Material("slashco/ui/icons/slasher/kill_disabled"),
	claw = Material("slashco/ui/icons/slasher/trollge_a1")
}

local dashTable = {
	default = Material("slashco/ui/icons/slasher/trollge"),
	["d/"] = Material("slashco/ui/icons/slasher/kill_disabled"),
}

function SLASHER.InitHud(_, hud)
	hud:SetAvatarTable(avatarTable)
	hud:SetTitle("Trollge")

	hud:AddControl("R", "dash", dashTable)
	hud:AddControl("LMB", "claw", killTable)
	hud:TieControl("R", "TrollgeDashing", true, true)

	hud:AddMeter("blood", 8, "", nil, true)
	hud:TieMeterInt("blood", "TrollgeBlood")

	hud.prevStage = -1
	function hud.AlsoThink()
		local stage = GameData.LocalPlayer:GetNW2Int("TrollgeStage")
		if stage ~= hud.prevStage then
			if stage == 0 then
				hud:SetControlVisible("R", true)
				hud:SetControlText("LMB", "claw")
				hud:SetMeterVisible("blood", true)
				hud:SetAvatar("default")
			else
				if stage == 1 then
					hud:SetControlVisible("R", true)
				else
					hud:SetControlVisible("R", false)
				end

				hud:SetMeterVisible("blood", false)
				hud:SetControlText("LMB", "kill survivor")
				hud:SetAvatar(stage == 1 and "stage1" or "stage2")
			end

			hud.prevStage = stage
		end
	end
end

function SLASHER.Visibility(slasher, ply)
	ply = ply or slasher -- This was done to allow this function to be called using ply:SlasherFunction("Visibility", ply)

	local eyeAng = ply:EyeAngles()
	local lAng = math.sqrt(eyeAng.p^2 + eyeAng.y^2 + eyeAng.r^2)
	ply.MonitorLook = ply.MonitorLook or lAng
	ply.LookSpeed = math.max(math.abs(ply.MonitorLook - lAng) * 5, 30) - 30
	ply.MonitorLook = SlashCo.Dampen(8, ply.MonitorLook, lAng)

	local lPos = (ply:GetPos() - ply:EyePos()):Length()
	ply.MonitorPos = ply.MonitorPos or lPos
	ply.PosSpeed = math.abs(ply.MonitorPos - lPos) * 5
	ply.MonitorPos = SlashCo.Dampen(10, ply.MonitorPos, lPos)

	return ply.LookSpeed + ply:GetVelocity():Length() + ply.PosSpeed
end

function SLASHER.ClientSideEffect()
	for _, ply in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
		if not ply:CanBeSeen() then
			ply.MonitorLook = nil
			ply.MonitorPos = nil
			continue
		end
		if ply:GetPos():Distance(GameData.LocalPlayer:GetPos()) >= 1000 then
			ply.MonitorLook = nil
			ply.MonitorPos = nil
			ply:SetColor(color_transparent)
			ply:SetRenderMode(RENDERMODE_TRANSCOLOR)
			continue
		end

		ply:SetMaterial("lights/white")
		ply:SetColor(Color(255, 255, 255, SLASHER.Visibility(nil, ply)))
		ply:SetRenderMode(RENDERMODE_TRANSCOLOR)
	end
end

function SLASHER.Footstep(ply)
	if not ply:GetNW2Bool("TrollgeStage2") then
		local idx = math.random(1, 5)
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/trollge/troll_step" .. idx .. ".mp3",
			identifier = "TrollgeFootstep" .. idx,
			group = "SlasherFootstep",
			minDistance = 150,
			maxDistance = 500,
			entity = ply,
			volume = 1,
			fadeIn = 0,
			excludeSendTo = ply,
		})
	end

	return true
end

if CLIENT then
	local eyeball = Material("slashco/ui/particle/eyeball.png")
	local drawIcon

	timer.Create("TrollgeDetect", 0.5, 0, function()
		if not IsValid(GameData.LocalPlayer) or not GameData.LocalPlayer.Team or GameData.LocalPlayer:Team() ~= TEAM_SURVIVOR then
			drawIcon = false
			return
		end

		drawIcon = false
		for _, s in ipairs(team.GetPlayers(TEAM_SLASHER)) do
			if s:GetNW2String("Slasher") ~= "Trollge" or not s:CanBeSeen() then
				continue
			end

			if s:GetPos():Distance(GameData.LocalPlayer:GetPos()) >= 1000 then
				continue
			end

			local tr = util.TraceLine({
				start = s:EyePos(),
				endpos = GameData.LocalPlayer:WorldSpaceCenter(),
				filter = s
			})

			if tr.Entity ~= GameData.LocalPlayer then
				continue
			end

			drawIcon = true
			break
		end
	end)

	hook.Add("SlashCo:DrawHUD", SLASHER.Name .. "_Jumpscare", function()
		if drawIcon and GameData.LocalPlayer:CanBeSeen() then
			surface.SetMaterial(eyeball)
			surface.SetDrawColor(255, 255, 255, SLASHER.Visibility(GameData.LocalPlayer))
			surface.DrawTexturedRect(ScrW() / 2 - ScrW() / 32, ScrH() / 2 - ScrW() / 32, ScrW() / 16, ScrW() / 16)
		end

		if GameData.LocalPlayer:GetSurvivorJumpscare() == SLASHER.ID then
			if GameData.LocalPlayer.troll_f == nil then
				GameData.LocalPlayer.troll_f = 0
			end
			GameData.LocalPlayer.troll_f = GameData.LocalPlayer.troll_f + (FrameTime() * 30)
			if GameData.LocalPlayer.troll_f > 86 then
				return
			end

			local Overlay = Material("slashco/ui/overlays/jumpscare_trollge")
			Overlay:SetInt("$frame", math.floor(GameData.LocalPlayer.troll_f))

			surface.SetDrawColor(255, 255, 255, 255)
			surface.SetMaterial(Overlay)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		else
			GameData.LocalPlayer.troll_f = nil
		end

		if GameData.LocalPlayer:GetNW2Bool("DisplayTrollgeTransition") then
			local Overlay = Material("slashco/ui/overlays/trollge_overlays")
			Overlay:SetInt("$frame", 0)

			surface.SetDrawColor(255, 255, 255, 60)
			surface.SetMaterial(Overlay)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		end
	end)
end

SlashCo.RegisterSlasher(SLASHER, "Trollge")