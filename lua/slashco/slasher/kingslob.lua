local SLASHER = {}

SLASHER.Name = "Kingslob"
SLASHER.Aliases = {
	"Kingslob",
	"King Ass Ripper",
}
SLASHER.Class = SlashCo.SlasherClass.Demon
SLASHER.DangerLevel = SlashCo.DangerLevel.Considerable
SLASHER.IsSelectable = true
SLASHER.Model = "models/slashco/slashers/kingslob/kingslob.mdl"
SLASHER.GasCanMod = 0
SLASHER.KillDelay = 8
SLASHER.ProwlSpeed = 125
SLASHER.ChaseSpeed = 305
SLASHER.Perception = 0.8
SLASHER.Eyesight = 3
SLASHER.KillDistance = 130
SLASHER.ChaseRange = 700
SLASHER.ChaseRadius = 0.90
SLASHER.ChaseDuration = 15.0
SLASHER.ChaseCooldown = 3
SLASHER.JumpscareDuration = 3
SLASHER.ChaseMusic = ""
SLASHER.KillSound = "slashco/slasher/kingslob/ks_kill.mp3"
SLASHER.Description = "Kingslob_desc"
SLASHER.ProTip = "Kingslob_tip"
SLASHER.SpeedRating = "★★★★☆"
SLASHER.EyeRating = "★★☆☆☆"
SLASHER.DiffRating = "★★★☆☆"
SLASHER.ItemToSpawn = "Mayonnaise"
SLASHER.PushDamage = 15
SLASHER.AngerPassiveSlob = 0.002

function SLASHER.OnBalanceForPlayers(totalSurvivors, additionalSurvivors)
	SLASHER.ChaseDuration = 15.0 + (1 * additionalSurvivors)

	if additionalSurvivors > 0 then
		SLASHER.ProwlSpeed = 125 + (3 * additionalSurvivors)
		SLASHER.ChaseSpeed = 305 + (0.5 * additionalSurvivors)
		SLASHER.KillDistance = 130 + (1 * additionalSurvivors)
	end
end

function SLASHER.GetSpeed(slasher)
	if slasher:GetNW2Bool("KingslobBoost") then
		return SLASHER.ChaseSpeed + 5
	end

	if SlashCo.GetSlasherAnger(slasher) >= 100 then
		if not slasher:GetInSlasherChaseMode() then
			return SLASHER.ProwlSpeed + 40
		else
			return SLASHER.ChaseSpeed + 5
		end
	end
end

local function KingslobFart(slasher)
	SlashCo.AddSlasherAnger(slasher, -2)
	SlashCo.CreateItem("sc_kingfart", slasher:GetPos(), Angle(0, 0, 0))

	SlashCo.AudioSystem.EmitSound(slasher, "slashco/slasher/kingslob/ks_fart.mp3")
end

local function KingslobIdle(slasher)
	if not IsValid(slasher) or SlashCoSlashers[slasher:GetNW2String("Slasher")] ~= SLASHER then return end

	if not slasher:GetInSlasherChaseMode() then
		local idx = math.random(1, 9)
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/kingslob/ks_idle" .. idx .. ".mp3",
			identifier = "KingslobIdle" .. idx,
			minDistance = 200,
			maxDistance = 1200,
			entity = slasher,
			volume = 1,
		})
	end

	timer.Simple(math.random(30, 60), function()
		KingslobIdle(slasher)
	end)
end

function SLASHER.OnSpawn(slasher)
	timer.Simple(5, function()
		if not IsValid(slasher) then return end
		KingslobIdle(slasher)
	end)

	slasher:SetNW2Float("ActiveItem", 0)
	slasher.StunImmunity = false
	slasher.TempStunImmunity = false
	
	slasher:SetCanKill(true)
	slasher:SetCanChase(false)

	slasher.Pacification = 0
	slasher.PushCooldown = 0
	slasher.FartCooldown = 0

	SlashCo.AudioSystem.EmitSound(slasher, "slashco/slasher/kingslob/ks_intro" .. math.random(1, 2) .. ".mp3")
end

function SLASHER.OnTickBehaviour(slasher)
	local Pacification = slasher.Pacification or 0
	local PushCD = slasher.PushCooldown or 0
	local FartCD = slasher.FartCooldown or 0

	local final_eyesight = SLASHER.Eyesight
	local final_perception = SLASHER.Perception

	if PushCD > 0 then
		slasher.PushCooldown = PushCD - FrameTime()
		slasher:SlasherHudFunc("SetControlEnabled", "LMB", false)
	else
		if not slasher:GetDemonPacified() then
			slasher:SlasherHudFunc("SetControlEnabled", "LMB", true)
		else
			slasher:SlasherHudFunc("SetControlEnabled", "LMB", false)
		end
	end

	if FartCD > 0 then
		slasher.FartCooldown = FartCD - FrameTime()
		slasher:SlasherHudFunc("SetControlEnabled", "R", false)
	else
		if slasher:GetNW2Bool("KingslobCanFart") then
			if not slasher:GetDemonPacified() then
				slasher:SlasherHudFunc("SetControlEnabled", "R", true)
			else
				slasher:SlasherHudFunc("SetControlEnabled", "R", false)
			end
		else
			slasher:SlasherHudFunc("SetControlEnabled", "R", false)
		end
	end

	if Pacification > 0 then
		slasher.Pacification = Pacification - FrameTime()
	else
		slasher:SetDemonPacified(false)
	end

	if slasher:GetInSlasherChaseMode() or slasher:GetNW2Bool("KingslobMassiveFarting") then
		if math.random(1, 2000) == 1 then
			KingslobFart(slasher)
		end
	end

	for _, beer in ipairs(ents.FindByClass("sc_alcohol")) do
		if beer:GetPos():Distance(slasher:GetPos()) < 100 and not slasher:GetDemonPacified() then
			SlashCo.AddSlasherAnger(slasher, -5)
			SlashCo.StopChase(slasher)
			slasher:SetDemonPacified(true)
			slasher.Pacification = 20

			beer:Remove()
		end
	end

	local anger = SlashCo.GetSlasherAnger(slasher)
	if anger < 30 then
		SLASHER.PushDamage = 15
		slasher:SetCanChase(false)
	else
		SLASHER.PushDamage = 35

		if not slasher:GetDemonPacified() then
			slasher:SetCanChase(true)
		else
			slasher:SetCanChase(false)
		end
	end
	if anger < 50 then
		if slasher:GetNW2Float("ActiveItem") == 9 then
			slasher:SetNW2Bool("KingslobCanFart", true)
		else
			slasher:SetNW2Bool("KingslobCanFart", false)
		end
	else
		slasher:SetNW2Bool("KingslobCanFart", true)
	end
	if anger < 75 then
		slasher:SetNW2Bool("KingslobCanKill", false)
		slasher:SetNW2Bool("KingslobAnger", false)

		SLASHER.ChaseMusic = "slashco/slasher/kingslob/ks_chase.ogg"
	else
		slasher:SetNW2Bool("KingslobAnger", true)
		slasher:SetNW2Bool("KingslobCanKill", true)

		SLASHER.ChaseMusic = "slashco/slasher/kingslob/ks_rage.ogg"
	end
	if anger < 100 then
		SlashCo.AddSlasherAnger(slasher, SLASHER.AngerPassiveSlob)
		slasher:SetNW2Bool("DisableChaseLight", false)
	else
		slasher:SetNW2Bool("DisableChaseLight", true)
		slasher:SlasherHudFunc("SetControlVisible", "F", false)
	end

	if not slasher:GetDemonPacified() then
		slasher:SlasherHudFunc("SetControlEnabled", "F", true)

		if slasher:GetNW2Float("ActiveItem") == 5 then
			final_eyesight = 2
			final_perception = 0.6
		else
			final_eyesight = SLASHER.Eyesight
			final_perception = SLASHER.Perception
		end
	else
		slasher:SlasherHudFunc("SetControlEnabled", "F", false)

		if slasher:GetNW2Float("ActiveItem") == 7 then
			final_eyesight = 6
			final_perception = 2.0
		else
			final_eyesight = 0
			final_perception = 0
		end
	end

	slasher:SetNW2Int("KingslobHunger", math.floor(anger))

	slasher:SetEyeSight(final_eyesight)
	slasher:SetPerception(final_perception)
end

function SLASHER.Move(ply, mv)
	if ply:GetNW2Float("ActiveItem") ~= 8 then
		if ply.KingslobMoveSet then
			ply:SetGravity(ply.KingslobGravity)
			ply.KingslobMoveSet = nil
		end

		return
	end

	if not ply.KingslobMoveSet then
		ply.KingslobGravity = 1.0
		ply:SetGravity(0.3)
		ply.KingslobMoveSet = true
	end
end

function SLASHER.OnKillPlayer(slasher, target)
	if SlashCo.GetSlasherAnger(slasher) < 100 then
		if slasher:GetNW2Bool("KingslobAnger") then
			SlashCo.AddSlasherAnger(slasher, 5)
		else
			SlashCo.AddSlasherAnger(slasher, 10)
		end
	end
end

function SLASHER.OnPrimaryFire(slasher, target)
	if slasher:GetDemonPacified() then return end
	if slasher:GetNW2Bool("KingslobStunned") then return end
	if slasher:GetPos():Distance(target:GetPos()) >= SLASHER.KillDistance then return end

	if not slasher:GetNW2Bool("KingslobCanKill") then
		if slasher.PushCooldown > 0.01 then return end
		if not IsValid(target) then return end

		slasher.PushCooldown = 2.5
		slasher:SetNW2Bool("KingslobPush", true)

		slasher:LagCompensation(true)
		local target = slasher:TraceHullAttack(slasher:EyePos(), slasher:LocalToWorld(Vector(50, 0, 50)),
			Vector(-35, -45, -60), Vector(35, 45, 60), SLASHER.PushDamage, DMG_SLASH, 5, false)
		slasher:LagCompensation(false)

		SlashCo.AudioSystem.EmitSound(slasher, "slashco/slasher/cardguy/cardguy_slap.mp3")

		slasher:SlamDoor(target)

		if target:IsPlayer() and target:Team() == TEAM_SURVIVOR then
			target:SetVelocity((slasher:GetForward() * 500) + Vector(0, 0, 300))
			SlashCo.AddSlasherAnger(slasher, 1)
		end

		timer.Simple(0.9, function()
			if not IsValid(slasher) then return end

			slasher:SetNW2Bool("KingslobPush", false)
		end)

		return
	end

	SlashCo.Jumpscare(slasher, target)
end

function SLASHER.OnSecondaryFire(slasher)
	if slasher:GetDemonPacified() then return end
	if slasher:GetNW2Bool("KingslobStunned") then return end

	SlashCo.StartChaseMode(slasher)
end

function SLASHER.OnMainAbilityFire(slasher)
	if slasher:GetDemonPacified() then return end
	if slasher:GetNW2Bool("KingslobStunned") then return end
	if slasher:GetInSlasherChaseMode() then return end
	if slasher.FartCooldown > 0.01 then return end

	if slasher:GetNW2Float("ActiveItem") == 9 then
		KingslobFart(slasher)
		slasher.FartCooldown = 5
		slasher:SetVelocity((slasher:GetForward() * 250) + Vector(0, 0, 300))
		return
	end
	if not slasher:GetNW2Bool("KingslobCanFart") then return end

	KingslobFart(slasher)

	if SlashCo.GetSlasherAnger(slasher) < 100 then
		slasher.FartCooldown = 30
	else
		slasher.FartCooldown = 15
	end
end

local itemEatList = {
	["sc_crazyburger"] = true,
	["sc_mayo"] = true,
	["sc_cocacola"] = true,
	["sc_soda"] = true,
	["sc_jellocup"] = true,
	["sc_costcopizza"] = true,
	["sc_cookie"] = true,
	["sc_orange"] = true,
	["sc_milkjug"] = true,
	["sc_labmeat"] = true,
	["sc_hotdog"] = true
}

function SLASHER.OnSpecialAbilityFire(slasher, target)
	if slasher:GetNW2Bool("KingslobStunned") then return end
	if SlashCo.GetSlasherAnger(slasher) >= 100 then return end
	if not IsValid(target) then return end
	if slasher:GetPos():Distance(target:GetPos()) >= SLASHER.KillDistance then return end

	local class = target:GetClass()
	if not itemEatList[class] then return end

	if slasher:GetDemonPacified() == true or slasher:GetNW2Float("ActiveItem") ~= 0 then
		slasher:ChatText("kingslob_effect_active")
		return
	end

	local idx = math.random(1, 5)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/kingslob/ks_eat" .. idx .. ".mp3",
		identifier = "KingslobEating" .. idx,
		minDistance = 500,
		maxDistance = 800,
		entity = slasher,
		volume = 1,
	})

	local class = target:GetClass()
	if class == "sc_crazyburger" then
		SlashCo.AddSlasherAnger(slasher, -15)
		slasher:SetDemonPacified(true)
		slasher.Pacification = math.random(15, 20)

		slasher:SetNW2Float("ActiveItem", 1)

		slasher:SetNW2Bool("KingslobMassiveFarting", true)
		timer.Simple(120, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Bool("KingslobMassiveFarting", false)
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_mayo" then
		SlashCo.AddSlasherAnger(slasher, 5)
		slasher:SetDemonPacified(true)
		slasher.Pacification = 25
		slasher:SetSkin(1)

		timer.Simple(25, function()
			if not IsValid(slasher) then return end

			slasher:SetNW2Float("ActiveItem", 2)
			slasher:SetNW2Bool("KingslobBoost", true)

			timer.Simple(30, function()
				slasher:SetNW2Bool("KingslobBoost", false)
				slasher:SetNW2Float("ActiveItem", 0)
				slasher:SetSkin(0)
			end)
		end)
	elseif class == "sc_cocacola" then
		slasher:Freeze(true)
		target:Explode()

		timer.Simple(8, function()
			if not IsValid(slasher) then return end
			slasher:Freeze(false)
			SlashCo.AddSlasherAnger(slasher, 10)
		end)
	elseif class == "sc_soda" then
		SlashCo.AddSlasherAnger(slasher, 5)
		slasher:SetDemonPacified(true)
		slasher.Pacification = 10

		slasher:SetVisible(false)
		slasher:DrawShadow(false)
		slasher:SetNW2Float("ActiveItem", 6)

		timer.Simple(10, function()
			if not IsValid(slasher) then return end

			slasher:SetVisible(true)
			slasher:DrawShadow(true)
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_jellocup" then
		SlashCo.AddSlasherAnger(slasher, -10)
		slasher:SetDemonPacified(true)
		slasher.Pacification = math.random(15, 20)
		slasher.StunImmunity = true

		slasher:SetNW2Float("ActiveItem", 3)

		timer.Simple(65, function()
			if not IsValid(slasher) then return end
			slasher.StunImmunity = false
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_costcopizza" then
		SlashCo.AddSlasherAnger(slasher, -15)
		slasher:SetDemonPacified(true)
		slasher.Pacification = math.random(20, 25)

		slasher.TempStunImmunity = true
		slasher:SetNW2Float("ActiveItem", 4)
		timer.Simple(120, function()
			if not IsValid(slasher) then return end
			if slasher:GetNW2Float("ActiveItem") ~= 4 then return end

			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_cookie" then
		SlashCo.AddSlasherAnger(slasher, -10)
		slasher:SetDemonPacified(true)
		slasher.Pacification = 10

		slasher:SetNW2Float("ActiveItem", 5)
		timer.Simple(20, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_orange" then
		SlashCo.AddSlasherAnger(slasher, -5)
		slasher:SetDemonPacified(true)
		slasher.Pacification = 5

		slasher:SetNW2Float("ActiveItem", 8)
		timer.Simple(20, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_milkjug" then
		SlashCo.AddSlasherAnger(slasher, 5)
		slasher:SetDemonPacified(true)
		slasher.Pacification = 10
	elseif class == "sc_labmeat" then
		SlashCo.AddSlasherAnger(slasher, -10)
		slasher:SetDemonPacified(true)

		local meatTime = math.random(15, 20)
		slasher.Pacification = meatTime
		slasher:SetNW2Float("ActiveItem", 7)

		timer.Simple(meatTime, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Float("ActiveItem", 0)
		end)
	elseif class == "sc_hotdog" then
		SlashCo.AddSlasherAnger(slasher, -15)
		slasher:SetDemonPacified(true)

		local dogTime = math.random(25, 30)
		slasher.Pacification = dogTime

		timer.Simple(dogTime, function()
			if not IsValid(slasher) then return end
			slasher:SetNW2Float("ActiveItem", 9)

			timer.Simple(30, function()
				slasher:SetNW2Float("ActiveItem", 0)
			end)
		end)
	end

	if IsValid(target) then target:Remove() end
end

function SLASHER.OnItemSpawn()
	SlashCo.CreateItem("sc_alcohol", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_cocacola", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_soda", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_jellocup", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_costcopizza", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_cookie", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_orange", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_milkjug", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_labmeat", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_hotdog", SlashCo.RandomPosLocator(), angle_zero)
	SlashCo.CreateItem("sc_crazyburger", SlashCo.RandomPosLocator(), angle_zero)
end

function SLASHER.OnHitByPocketSand(slasher, ply)
	if slasher.TempStunImmunity then
		slasher.TempStunImmunity = false
		slasher:SetNW2Float("ActiveItem", 0)
		return
	end

	local idx = math.random(1, 8)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/kingslob/ks_stun" .. idx .. ".mp3",
		identifier = "KingslobStunned" .. idx,
		minDistance = 500,
		maxDistance = 800,
		entity = slasher,
		volume = 1,
	})

	SlashCo.StopChase(slasher)

	slasher:SetNW2Bool("KingslobStunned", true)
	slasher:Freeze(true)

	timer.Simple(10, function()
		if not IsValid(slasher) then return end

		local idx2 = math.random(1, 5)
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/slasher/kingslob/ks_stun_end" .. idx2 .. ".mp3",
			identifier = "KingslobStunnedEnd" .. idx2,
			minDistance = 500,
			maxDistance = 800,
			entity = slasher,
			volume = 1,
		})

		slasher:SetNW2Bool("KingslobStunned", false)
		slasher:Freeze(false)
	end)
end
SLASHER.OnHitByBeerKeg = SLASHER.OnHitByPocketSand
SLASHER.OnHitByTeslaCoil = SLASHER.OnHitByPocketSand
SLASHER.OnHitByCocaCola = SLASHER.OnHitByPocketSand
SLASHER.OnHitByOrange = SLASHER.OnHitByPocketSand

function SLASHER.Thirdperson(ply)
	return ply:GetNW2Bool("KingslobStunned")
end

function SLASHER.Animator(ply)
	local chase = ply:GetInSlasherChaseMode() or ply:GetNW2Bool("KingslobBoost")
	local chase_anger = ply:GetNW2Bool("KingslobAnger")
	local push = ply:GetNW2Bool("KingslobPush")
	local stunned = ply:GetNW2Bool("KingslobStunned")

	if not push and not stunned then
		ply.anim_antispam = false
	end

	if ply:IsOnGround() then
		if not chase then
			ply.CalcIdeal = ACT_HL2MP_WALK
			ply.CalcSeqOverride = ply:LookupSequence("prowl")
		else
			if not chase_anger then
				ply.CalcIdeal = ACT_HL2MP_RUN
				ply.CalcSeqOverride = ply:LookupSequence("chase_1")
			else
				ply.CalcIdeal = ACT_HL2MP_RUN
				ply.CalcSeqOverride = ply:LookupSequence("chase_2")
			end
		end
	else
		ply.CalcSeqOverride = ply:LookupSequence("fall")
	end

	ply:SetPoseParameter("move_x", ply:GetVelocity():Length() / 100)
	if ply:GetVelocity():Length() < 30 then
		ply.CalcIdeal = ACT_IDLE
		ply.CalcSeqOverride = ply:LookupSequence("idle")
	end

	if push and (not ply.anim_antispam) then
		ply:AddVCDSequenceToGestureSlot(1, ply:LookupSequence("swing"), 0, true)
		ply.anim_antispam = true
	end

	if stunned then
		ply.CalcSeqOverride = ply:LookupSequence("stun")

		if not ply.anim_antispam then
			ply:SetCycle(0)
			ply.anim_antispam = true
		end
	end

	return ply.CalcIdeal, ply.CalcSeqOverride
end

function SLASHER.Footstep(ply)
	if not ply:GetDemonPacified() == true then
		if ply:GetInSlasherChaseMode() then
			local idx = math.random(1, 4)
			SlashCo.AudioSystem.PlaySound({
				soundPath = "slashco/slasher/hotdogman/hdm_step" .. idx .. ".mp3",
				identifier = "KingslobFootstep" .. idx,
				group = "SlasherFootstep",
				minDistance = 200,
				maxDistance = 400,
				entity = ply,
				volume = 1,
				excludeSendTo = ply,
			})
			return true
		end

		if ply.KingStepTick == nil or ply.KingStepTick > 1 then
			ply.KingStepTick = 0
		end

		if ply.KingStepTick == 0 then
			local idx = math.random(1, 4)
			SlashCo.AudioSystem.PlaySound({
				soundPath = "slashco/slasher/hotdogman/hdm_step" .. idx .. ".mp3",
				identifier = "KingslobFootstep" .. idx,
				group = "SlasherFootstep",
				minDistance = 200,
				maxDistance = 400,
				entity = ply,
				volume = 1,
				excludeSendTo = ply,
			})
		end

		ply.KingStepTick = ply.KingStepTick + 1
	end

	return true
end

function SLASHER.PreDrawHalos()
	SlashCo.DrawHalo(SlashCo.FindByClass("sc_mayo"), nil, 2, false)

	local plyWithItem = {}
	for _, v in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
		if v:HasItem("Mayonnaise") then
			table.insert(plyWithItem, v)
		end
	end
	SlashCo.DrawHalo(plyWithItem, nil, 2, false)

	if GameData.LocalPlayer:GetNW2Float("ActiveItem") == 5 then
		SlashCo.DrawHalo(SlashCo.FindByClass("sc_gascan"), "green")
	elseif GameData.LocalPlayer:GetNW2Float("ActiveItem") == 7 then
		SlashCo.DrawHalo(team.GetPlayers(TEAM_SURVIVOR), "blue")
	end
end

function SLASHER.KingslobRage(ply)
	local pos = ply:GetPos()
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		if SlashCoSlashers[slasher:GetNW2String("Slasher")] ~= SLASHER then continue end
		if slasher:GetPos():Distance(pos) > 1500 then continue end

		SlashCo.AddSlasherAnger(slasher, 30)

		for _, ply1 in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
			ply1:SetNW2Bool("KingslobFuck", true)
		end

		timer.Simple(4, function()
			for _, ply1 in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
				ply1:SetNW2Bool("KingslobFuck", false)
			end
		end)
	end
end

function SLASHER.KingslobSuperRage(ply)
	local pos = ply:GetPos()
	for _, slasher in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		if SlashCoSlashers[slasher:GetNW2String("Slasher")] ~= SLASHER then continue end
		if slasher:GetPos():Distance(pos) > 1500 then continue end

		SlashCo.AddSlasherAnger(slasher, 50)

		for _, ply1 in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
			ply1:SetNW2Bool("KingslobMegaFuck", true)
		end

		timer.Simple(4, function()
			for _, ply1 in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
				ply1:SetNW2Bool("KingslobMegaFuck", false)
			end
		end)
	end
end

function SLASHER.InitHud(_, hud)
	hud:SetTitle("Kingslob")
	hud:SetAvatar(Material("slashco/ui/icons/slasher/kingslob"))

	hud:ChaseAndKill()
	hud:TieControlText("LMB", "KingslobCanKill", "kill survivor", "push", true)
	hud:AddControl("R", "fart", Material("slashco/ui/icons/slasher/kingslob_shit"))
	hud:TieControlVisible("R", "InSlasherChaseMode", true)
	hud:AddControl("F", "eat", Material("slashco/ui/icons/slasher/kingslob_eat"))

	hud:AddMeter("hunger", 100, "", nil, true)
	hud:TieMeterInt("hunger", "KingslobHunger")

	hud:SetCrosshairEnabled(true)
	hud:SetCrosshairAlpha(255)
	hud:SetCrosshairSpin(0)
	hud:SetCrosshairTighten(0)
	hud:SetCrosshairProngs(6)
end

local item_material = {
	[0] = Material("slashco_hud_ext_icons/icons/items/unknown"),
	[1] = Material("slashco_hud_ext_icons/icons/items/burger"),
	[2] = Material("slashco_hud_ext_icons/icons/items/mayonnaise"),
	[3] = Material("slashco_hud_ext_icons/icons/items/jellocup"),
	[4] = Material("slashco_hud_ext_icons/icons/items/costcopizza"),
	[5] = Material("slashco_hud_ext_icons/icons/items/cookie"),
	[6] = Material("slashco_hud_ext_icons/icons/items/soda"),
	[7] = Material("slashco_hud_ext_icons/icons/items/labmeat"),
	[8] = Material("slashco_hud_ext_icons/icons/items/orange"),
	[9] = Material("slashco_hud_ext_icons/icons/items/hotdog")
}

local usableItems = {
	["sc_alcohol"] = true,
	["sc_cocacola"] = true,
	["sc_costcopizza"] = true,
	["sc_crazyburger"] = true,
	["sc_jellocup"] = true,
	["sc_mayo"] = true,
	["sc_soda"] = true,
	["sc_cookie"] = true,
	["sc_milkjug"] = true,
	["sc_orange"] = true,
	["sc_labmeat"] = true,
	["sc_hotdog"] = true
}

function SLASHER.DrawHUD(localPly)
	local screenW, screenH = ScrW(), ScrH()
	local iconsize = screenW / 40
	local yaxis_cards = screenH - iconsize * 2.4
	local item_active = item_material[localPly:GetNW2Float("ActiveItem")]

	surface.SetDrawColor(255, 255, 255, 255)
	if item_active then
		surface.SetMaterial(item_active)
		surface.DrawTexturedRect(iconsize * 5.35, yaxis_cards + iconsize * 0, iconsize * 2.3, iconsize * 2.3)
	end

	local entity = localPly:GetEyeTrace().Entity
	local class = IsValid(entity) and entity:GetClass()
	if usableItems[class] then
		draw.SimpleText("EAT", "ItemFontTip", ScrW() / 2, ScrH() / 2, Color(255, 0, 0, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

if CLIENT then
	hook.Add("SlashCo:DrawHUD", SLASHER.Name .. "_Jumpscare", function()
		if GameData.LocalPlayer:GetSurvivorJumpscare() == SLASHER.ID then
			if GameData.LocalPlayer.king_f == nil then
				GameData.LocalPlayer.king_f = 0
			end
			GameData.LocalPlayer.king_f = GameData.LocalPlayer.king_f + (FrameTime() * 20)
			if GameData.LocalPlayer.king_f > 49 then
				GameData.LocalPlayer.king_f = 49
			end

			local Overlay = Material("slashco/ui/overlays/jumpscare_kingslob")
			Overlay:SetInt("$frame", math.floor(GameData.LocalPlayer.king_f))

			surface.SetDrawColor(255, 255, 255, 255)
			surface.SetMaterial(Overlay)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		else
			GameData.LocalPlayer.king_f = nil
		end

		if GameData.LocalPlayer:GetNW2Bool("KingslobFuck") then
			local Overlay = Material("slashco/ui/overlays/kingslob_fuck1")

			surface.SetDrawColor(70, 70, 70, 5)
			surface.SetMaterial(Overlay)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())

			if g_kingslobSound == nil then
				SlashCo.AudioSystem.PlaySound({soundPath = "slashco/slasher/kingslob/ks_killed" .. math.random(1, 2) .. ".mp3", fadeIn = 0})
				SlashCo.AudioSystem.PlaySound({soundPath = "slashco/slasher/kingslob/ks_anger_first.mp3", fadeIn = 0})
				g_kingslobSound = true
			end
		end
		if GameData.LocalPlayer:GetNW2Bool("KingslobMegaFuck") then
			local Overlay = Material("slashco/ui/overlays/kingslob_fuck2")

			surface.SetDrawColor(70, 70, 70, 5)
			surface.SetMaterial(Overlay)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())

			if g_kingslobSound == nil then
				SlashCo.AudioSystem.PlaySound({soundPath = "slashco/slasher/kingslob/ks_killed" .. math.random(1, 2) .. ".mp3", fadeIn = 0})
				SlashCo.AudioSystem.PlaySound({soundPath = "slashco/slasher/kingslob/ks_anger_high.mp3", fadeIn = 0})
				g_kingslobSound = true
			end
		end
	end)

	hook.Add("Tick", "KingslobLight", function()
		for _, v in ipairs(team.GetPlayers(TEAM_SLASHER)) do
			if v == GameData.LocalPlayer then continue end

			if v:GetNW2Bool("KingslobAnger") and v:GetInSlasherChaseMode() then
				local tlight = DynamicLight(MAX_EDICT + v:EntIndex())
				if tlight then
					tlight.pos = v:LocalToWorld(Vector(0, 0, 20))
					tlight.r = 70
					tlight.g = 40
					tlight.b = 10
					tlight.brightness = 4
					local size = 250
					tlight.Decay = size * 4
					tlight.Size = size
					tlight.DieTime = CurTime() + 1
				end
			end
		end
	end)
end

SlashCo.RegisterSlasher(SLASHER, "Kingslob")