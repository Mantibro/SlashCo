local SLASHER = {}

SLASHER.Name = "CovenantRocks"
SLASHER.Class = SlashCo.SlasherClass.Cryptid
SLASHER.DangerLevel = SlashCo.DangerLevel.Moderate
SLASHER.IsSelectable = false
SLASHER.Model = "models/slashco/slashers/covenant/rocks.mdl"
SLASHER.GasCanMod = 0
SLASHER.KillDelay = 3
SLASHER.ProwlSpeed = 200
SLASHER.ChaseSpeed = 297
SLASHER.Perception = 1.0
SLASHER.Eyesight = 3
SLASHER.KillDistance = 137
SLASHER.ChaseRange = 1500
SLASHER.ChaseRadius = 0.7
SLASHER.ChaseDuration = 9.0
SLASHER.ChaseCooldown = 0
SLASHER.JumpscareDuration = 1.5
SLASHER.ChaseMusic = ""
SLASHER.KillSound = ""
SLASHER.Description = ""
SLASHER.ProTip = ""
SLASHER.SpeedRating = "★★★★★"
SLASHER.EyeRating = "★★☆☆☆"
SLASHER.DiffRating = "★★★☆☆"

function SLASHER.OnBalanceForPlayers(totalSurvivors, additionalSurvivors)
	SLASHER.ChaseDuration = 9.0 + (2 * additionalSurvivors)

	if additionalSurvivors > 0 then
		SLASHER.ProwlSpeed = 200 + (3 * additionalSurvivors)
		SLASHER.ChaseSpeed = 297 + (0.5 * additionalSurvivors)
	end
end

function SLASHER.OnSpawn(slasher)
	slasher:SetCanChase(true)
	slasher.ShockCooldown = 0
end

function SLASHER.OnTickBehaviour(slasher)
	local ShockCD = slasher.ShockCooldown or 0 --Shock cooldown

	if ShockCD > 0 then
		slasher.ShockCooldown = ShockCD - FrameTime()
	end

	slasher:SetEyeSight(SLASHER.Eyesight)
	slasher:SetPerception(SLASHER.Perception)
end

function SLASHER.OnPrimaryFire(slasher, target)
	if slasher.ShockCooldown > 0.01 then return end

	slasher.ShockCooldown = 2

	SlashCo.Attack(
		slasher,
		target,
		25, -- damage
		100, -- distance
		1.9, -- cooldown
		"ambient/energy/spark1.wav",
		nil
	)
end

function SLASHER.OnSurvivorAttacked(slasher, target)
	local idx = tostring(math.random(1, 6))
	SlashCo.AudioSystem.PlaySound({
		soundPath = "ambient/energy/spark" .. idx .. ".wav",
		identifier = "CovenantRocksHit",
		minDistance = 400,
		maxDistance = 800,
		entity = target,
		volume = 1,
		fadeIn = 0,
	})

	local vPoint = slasher:GetBonePosition(slasher:LookupBone("Hand.R"))
	local tr = slasher:GetEyeTrace()
	local lightning = EffectData()

	lightning:SetOrigin(tr.HitPos)
	lightning:SetStart(vPoint)
	lightning:SetEntity(target)
	util.Effect("rocks_lightning", lightning)
end

function SLASHER.Animator(ply)
	local chase = ply:GetInSlasherChaseMode()

	if ply:IsOnGround() then
		if not chase then
			ply.CalcIdeal = ACT_HL2MP_WALK
			ply.CalcSeqOverride = ply:LookupSequence("prowl")
		else
			ply.CalcIdeal = ACT_HL2MP_RUN
			ply.CalcSeqOverride = ply:LookupSequence("chase")
		end
	else
		ply.CalcSeqOverride = ply:LookupSequence("float")
	end

	return ply.CalcIdeal, ply.CalcSeqOverride
end

function SLASHER.Footstep(ply)
	local idx = math.random(1, 3)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/slasher/bababooey/babastep_0" .. idx .. ".mp3",
		identifier = "CovenantRocksFootstep" .. idx,
		group = "SlasherFootstep",
		minDistance = 200,
		maxDistance = 500,
		entity = ply,
		volume = 1,
		fadeIn = 0,
		excludeSendTo = ply,
	})

	return true
end

function SLASHER.InitHud(_, hud)
	hud:SetAvatar(Material("slashco/ui/icons/slasher/rocks"))
	hud:SetTitle("CovenantRocks")

	hud:AddControl("LMB", "shock", Material("slashco/ui/icons/slasher/unknown"))
end

local cloakNoticeIcon = Material("slashco/ui/particle/icon_survey")
function SLASHER.DrawHUD(localPly)
	for _, survivor in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
		if not survivor:CanBeSeen() then
			continue
		end

		if survivor:GetMarkedByCloaks() then
			local pos = survivor:WorldSpaceCenter():ToScreen()

			if pos.visible then
				surface.SetDrawColor(255, 255, 255, 60)
				surface.SetMaterial(cloakNoticeIcon)
				surface.DrawTexturedRect(pos.x - ScrW() / 32, pos.y - ScrW() / 32, ScrW() / 16, ScrW() / 16)
			end
		end
	end
end

SlashCo.RegisterSlasher(SLASHER, "CovenantRocks")