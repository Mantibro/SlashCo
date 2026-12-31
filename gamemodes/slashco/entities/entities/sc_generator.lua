AddCSLuaFile()

local SlashCo = SlashCo

ENT.Type = "anim"

ENT.ClassName = "sc_generator"
ENT.PrintName = "generator"
ENT.Author = "Octo"
ENT.Contact = ""
ENT.Purpose = "Combustion engine powered generator unit."
ENT.Instructions = ""
ENT.PingType = "GENERATOR"
ENT.PingExpiryTime = -1 -- Permanently pinged

hook.Add("SlashCo:Precache", "SlashCo:PrecacheGenerator", function()
	SlashCo.PrecacheSound("slashco/generator_fill.mp3")
	SlashCo.PrecacheSound("slashco/generator_start.mp3")
	SlashCo.PrecacheSound("slashco/generator_loop.mp3")
	SlashCo.PrecacheSound("slashco/generator_failstart.mp3")
	SlashCo.PrecacheSound("ambient/machines/zap1.mp3")
	SlashCo.PrecacheSound("slashco/battery_insert.mp3")
	SlashCo.PrecacheModel("models/props_c17/light_cagelight01_on.mdl")
end)

local DefaultTimeToFuel = 13

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Running")
	self:NetworkVar("Bool", 1, "Malfunction")
	self:NetworkVar("Bool", 2, "HasBattery")
	self:NetworkVar("Bool", 3, "Fueling")
	self:NetworkVar("Int", 0, "CansRemaining")
	self:NetworkVar("Entity", 0, "Can")
end

function ENT:OnPing(ply)
	if self.WasDiscovered then return end

	self.WasDiscovered = true
	ply:AddRoundPoints("generator") -- give them a reward for finding it as the first person
end

if CLIENT then
	local lightAng = Angle(0, 0, 180)
	local screenAng = Angle(0, 180, 90)
	local screenPos = Vector(-37, 18.8, 45.75)
	function ENT:Draw()
		if GameData.GeneratorLight and not GameData.GeneratorLight:IsValid() then
			GameData.GeneratorLight = nil
		end
		GameData.GeneratorLight = GameData.GeneratorLight or ClientsideModel("models/props_c17/light_cagelight01_on.mdl", RENDERGROUP_OTHER)

		local cacheData = self.cacheData
		if not cacheData then
			local lightPos = self:GetPos()
			local mins, maxs = self:GetModelBounds()
			lightPos[3] = lightPos[3] + (maxs[3] / 1.55)
			
			local ang = self:GetAngles()
			ang:Add(lightAng)

			cacheData = {
				pos = lightPos,
				ang = ang,
				entindex = self:EntIndex(),
				screenPos = self:LocalToWorld(screenPos),
				screenAng = self:LocalToWorldAngles(screenAng),
			}
			self.cacheData = cacheData
		end

		local running = self:GetRunning()
		GameData.GeneratorLight:SetPos(cacheData.pos)
		GameData.GeneratorLight:SetColor4Part(not running and 255 or 0, running and 255 or 0, 0, 255)
		GameData.GeneratorLight:SetAngles(cacheData.ang)
		GameData.GeneratorLight:DrawModel()

		local curTime = CurTime()
		if not self:GetMalfunction() then
			local dlight = DynamicLight(cacheData.entindex)
			if dlight then
				dlight.pos = cacheData.pos
				dlight.r = not running and 255 or 0
				dlight.g = running and 255 or 0
				dlight.b = 0
				dlight.brightness = 5
				dlight.Decay = 1000
				--dlight.nomodel = true -- We don't need that.
				dlight.Size = math.abs(running and 1 or math.sin(curTime)) * 200
				dlight.DieTime = curTime + (running and 60 or 0.1)
			end
		end

		self:DrawModel()

		-- Small fuel UI showing how full a generator is
		local gasPerGen = SlashCo.GetGasCansPerGenerator()
		local remaining = self:GetCansRemaining()
		if remaining < 0 then
			remaining = 0
		end

		cam.Start3D2D(cacheData.screenPos, cacheData.screenAng, 0.05)
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, 100, 190)

			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawOutlinedRect(5, 5, 90, 180, 2)

			local spaceSize = 15
			local xOffset = (180 - spaceSize) / gasPerGen
			local segmentSize = math.max(xOffset / 1.5, xOffset - 5)
			for k=0, ((gasPerGen - 1) - remaining) do
				surface.DrawRect(15, 180 - xOffset - (xOffset * k), 70, segmentSize)
			end
		cam.End3D2D()
	end

	-- RaphaelIT7: The actual gascan rotating we do in ENT:Think isn't predicted so its delayed when pressing use... though thats more of a tiny detail
	function ENT:PredictUse(ply)
		if self:GetMalfunction() or self:GetFueling() or ply:GetPos():Distance(self:GetPos()) > 100 then return end

		local can = self:GetCan()
		if IsValid(can) then
			if IsFirstTimePredicted() then
				SlashCo.StartFuelMeter(can, DefaultTimeToFuel / ply:ItemValue("FuelSpeed", 1) / ply:PerkValue("FuelSpeed", 1))
			end
		elseif ply:ItemValue("IsFuel", false, true) then
			if self:GetCansRemaining() > 0 then
				ply:SetItem("item2", "none")
			end
		elseif ply:ItemValue("IsBattery", false, true) and not self:GetHasBattery() then
			ply:SetItem("item2", "none")
		end
	end

	return
end

function ENT:DoSpark()
	local effect = EffectData()
	effect:SetOrigin(self:GetPos())
	util.Effect("StunstickImpact", effect)

	local rng = math.random(1, 9)
	if rng == 4 then rng = 5 end
	SlashCo.AudioSystem.PlaySound({
		soundPath = "ambient/energy/zap" .. rng .. ".wav",
		identifier = "CustardMachineSpark" .. rng,
		minDistance = 250,
		maxDistance = 800,
		entity = self,
		volume = 1,
	})
end

function ENT:Initialize()
	self:SetModel(SlashCo.GeneratorModel)
	self:SetSolid(SOLID_VPHYSICS)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_NONE)
	self:GetPhysicsObject():EnableMotion(false)
	self:SetUseType(SIMPLE_USE)
	self.Progress = 0

	self.CansRemaining = SlashCo.GetGasCansPerGenerator()
	self:SetCansRemaining(self.CansRemaining)
end

function ENT:ChangeCanProgress(amount)
	local gasPerGen = SlashCo.GetGasCansPerGenerator()
	self.CansRemaining = math.Clamp((self.CansRemaining or gasPerGen) - amount, 0, gasPerGen)
	self:SetCansRemaining(self.CansRemaining)
	self.Progress = math.Clamp((gasPerGen - self.CansRemaining) * (4 / gasPerGen), 0, 4) + (self:GetHasBattery() and 1 or 0)

	if self.CansRemaining == 0 then
		for _, v in ipairs(team.GetPlayers(TEAM_SLASHER)) do
			v:RemoveRoundPointsKey("slasher_perfect")
		end

		SlashCo.NotPerfect = true
	end

	return self.CansRemaining == 0
end

function ENT:SendData(ply)
	net.Start("SlashCo:GasPourProgress")
		net.WriteUInt(self.TimeToFuel or DefaultTimeToFuel, 8)
		net.WriteUInt(self.FuelingCan:EntIndex(), MAX_EDICT_BITS) -- NOTE: We require this since we might send this net message before the Entity was networked, so we need to accout for that.
		net.WriteBool(self:GetFueling())
		net.WriteFloat(self.TimeUntilFueled)
	net.Send(ply)
end

function ENT:Touch(otherEnt)
	local class = otherEnt:GetClass()
	local gasPerGen = SlashCo.GetGasCansPerGenerator()
	if not self.MakingItem and not self.FuelingCan and class == "sc_gascan"
			and (self.CansRemaining or gasPerGen) > 0 then

		self:MakeGasCan(otherEnt:GetModel())
		otherEnt:Remove()
	elseif not self.MakingItem and not self:GetHasBattery() and class == "sc_battery"
			and otherEnt:GetPos():Distance(self:LocalToWorld(Vector(-33.59, 13.2, 53.7))) < 26 then

		self:MakeBattery(otherEnt:GetModel())
		otherEnt:Remove()
	end

	self:CheckProgress(true)
end

function ENT:MakeBattery(model)
	self.MakingItem = nil

	-- RaphaelIT7: No need to re-create the battery
	if IsValid(self.Battery) then return end

	if IsValid(self.SpawnedAt) then
		self.SpawnedAt:TriggerOutput("OnBattery", self)
	end

	-- RaphaelIT7: If no model is given we just find a valid battery, though I do wonder if any workshop addons add their own batteries...
	if not model then
		local _, tbl = SlashCo.FindItemWithField("IsBattery", true)
		if tbl then
			model = tbl.Model
		end
	end

	local battery = ents.Create("prop_physics")
	self:SetHasBattery(IsValid(battery))
	self.Progress = self.Progress + 1
	self:CheckProgress()

	battery:SetModel(model)
	battery:SetMoveType(MOVETYPE_NONE)
	battery:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
	battery:SetPos(self:LocalToWorld(Vector(-33.59, 13.2, 53.7)))
	battery:SetAngles(self:LocalToWorldAngles(Angle(0, 90, 0)))
	battery:SetParent(self)
	SlashCo.AudioSystem.EmitSound(battery, "ambient/machines/zap1.wav", 125, 0.5)
	SlashCo.AudioSystem.EmitSound(battery, "slashco/battery_insert.mp3", 125)
	battery:AddEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)
	self.Battery = battery

	SlashCo.SpawnSlasher()
end

function ENT:MakeGasCan(model)
	self.MakingItem = nil

	if IsValid(self.SpawnedAt) then
		self.SpawnedAt:TriggerOutput("OnInsertFuel", self)
	end

	local gasCan = ents.Create("prop_physics")
	self.FuelingCan = gasCan
	self:SetCan(gasCan)

	gasCan:SetModel(model)
	gasCan:SetMoveType(MOVETYPE_NONE)
	gasCan:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
	gasCan:SetPos(self:LocalToWorld(Vector(-52.65, 33.475, 51.035)))
	gasCan:SetAngles(self:LocalToWorldAngles(Angle(0, 0, 25)))
	gasCan:SetParent(self)
	gasCan:AddEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)

	SlashCo.SpawnSlasher()
end

function ENT:CheckProgress(dontFailStart)
	local gasPerGen = SlashCo.GetGasCansPerGenerator()
	if (self.CansRemaining or gasPerGen) <= 0 and self:GetHasBattery() and not self:GetRunning() then
		if IsValid(self.SpawnedAt) then
			self.SpawnedAt:TriggerOutput("OnComplete", self.CurrentPourer)
		end

		self.Progress = 5
		self:SetRunning(true)
		SlashCo.AudioSystem.PlaySound({ -- Let everyone hear that a generator was started
			soundPath = "slashco/generator_start.mp3",
			identifier = "GeneratorStart",
			group = "Generator",
			minDistance = 1500,
			maxDistance = 10000,
			entity = self,
			volume = 1,
			fadeIn = 0,
		})

		self:SetNW2Bool("GeneratorNoise", true)

		timer.Simple(6.4, function()
			SlashCo.UpdateObjective("generator", SlashCo.ObjStatus.PROGRESS, 1)
			SlashCo.SendObjectives()

			if not IsValid(self) then return end

			self:SetNW2Bool("GeneratorNoise", false)
			SlashCo.AudioSystem.PlaySound({ -- Let everyone hear that a generator was started
				soundPath = "slashco/generator_loop.mp3",
				identifier = "GeneratorLoop",
				group = "Generator",
				minDistance = 250,
				maxDistance = 750,
				entity = self,
				volume = 1,
				fadeIn = 0,
				looping = true,
			})
		end)
	elseif not dontFailStart and self:GetHasBattery() and (self.CansRemaining or gasPerGen) > 0 then
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/generator_failstart.mp3",
			identifier = "GeneratorFailedStart",
			group = "Generator",
			minDistance = 500,
			maxDistance = 1500,
			entity = self,
			volume = 1,
			fadeIn = 0,
		})

		self:SetNW2Bool("GeneratorNoise", true)
		timer.Simple(5, function()
			if not IsValid(self) then return end
			self:SetNW2Bool("GeneratorNoise", false)
		end)
	end
end

function ENT:Use(activator)
	if activator:Team() ~= TEAM_SURVIVOR or activator:GetPos():Distance(self:GetPos()) > 100 then
		return
	end

	if self:GetMalfunction() then
		activator:ChatText("Generator_Blocked")
		self:DoSpark()
		return
	end

	if IsValid(self.FuelingCan) then
		if self:GetFueling() then
			--if the can is already being poured, don't override them
			return
		end

		--shift TimeToFuel and TimeUntilFueled
		local oldTimeToFuel = self.TimeToFuel or DefaultTimeToFuel
		self.TimeToFuel = DefaultTimeToFuel / activator:ItemValue("FuelSpeed", 1) / activator:PerkValue("FuelSpeed", 1)
		if self.FuelProgress then
			self.FuelProgress = self.FuelProgress * (self.TimeToFuel / oldTimeToFuel)
		end

		self:SetFueling(true)
		self.CurrentPourer = activator
		self.TimeUntilFueled = CurTime() + (self.FuelProgress or self.TimeToFuel)
		self:SendData(activator)
		SlashCo.AudioSystem.PlaySound({
			soundPath = "slashco/generator_fill.mp3",
			identifier = "GeneratorFill",
			soundLevel = 75,
			entity = self,
			volume = 1,
			fadeIn = 0,
		})
	elseif not self.MakingItem then
		self:SlasherHint()
		local gasPerGen = SlashCo.GetGasCansPerGenerator()
		if activator:ItemValue("IsFuel", false, true) then
			if self.FuelingCan or (self.CansRemaining or gasPerGen) <= 0 then
				SlashCo.SendValue(activator, "cantFuel")
				return
			end

			self.MakingItem = true
			self.ItemModel = activator:ItemValue("Model", false, true)
			timer.Simple(0.25, function()
				self:MakeGasCan(self.ItemModel)
				if IsValid(activator) then
					self:Use(activator, activator) -- Hopefully allow them to instantly pour into the generator instead of having to release and press USE again.
				end
			end)

			activator:SecondaryItemFunction("OnFuel", self)
			SlashCo.RemoveItem(activator, true)
		elseif activator:ItemValue("IsBattery", false, true) then
			if self:GetHasBattery() then
				SlashCo.SendValue(activator, "cantPower")
				return
			end

			self.MakingItem = true
			self.ItemModel = activator:ItemValue("Model", false, true)
			timer.Simple(0.25, function()
				self:MakeBattery(self.ItemModel)
			end)

			activator:SecondaryItemFunction("OnBattery", self)
			SlashCo.RemoveItem(activator, true)
		end
	end
end

function ENT:SlasherHint()
	for _, v in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		local timerName = self:GetCreationID() .. "_slasherHint_" .. v:UserID()
		timer.Create(timerName, 15, 0, function()
			if not IsValid(self) or not IsValid(v) then
				timer.Remove(timerName)
				return
			end

			SlashCo.SendValue(v, "genHint", self)
		end)
	end
end

function ENT:SlasherObserve()
	local observed
	local gasPerGen = SlashCo.GetGasCansPerGenerator()
	for _, v in ipairs(team.GetPlayers(TEAM_SLASHER)) do
		if v:GetEyeTrace().Entity == self and (not v.GenCooldown or CurTime() - v.GenCooldown > 3) then
			timer.Remove(self:GetCreationID() .. "_slasherHint_" .. v:UserID())
			SlashCo.SendValue(v, "genProg", self, self:GetHasBattery(), self.CansRemaining or gasPerGen)
			v.GenCooldown = CurTime()

			observed = true
		end
	end

	if observed and IsValid(self.SpawnedAt) then
		self.SpawnedAt:TriggerOutput("OnSlasherObserved", self.CurrentPourer)
	end
end

function ENT:Think()
	self:SlasherObserve()

	if not self:GetFueling() then
		return
	end

	if not IsValid(self.CurrentPourer) or not IsValid(self.FuelingCan) then
		self:SetFueling(false)
		SlashCo.AudioSystem.StopSound("GeneratorFill", 0.2, self)
		return
	end

	if self.CurrentPourer:GetPos():Distance(self:GetPos()) > 100 or not self.CurrentPourer:KeyDown(IN_USE) then
		self:SetFueling(false)

		self.FuelProgress = self.TimeUntilFueled - CurTime()
		self:SendData(self.CurrentPourer)
		self.TimeUntilFueled = nil
		self.CurrentPourer = nil
		SlashCo.AudioSystem.StopSound("GeneratorFill", 0.2, self)
		return
	end

	local timeToFuel = self.TimeToFuel or DefaultTimeToFuel
	local fuelprog = math.Clamp(timeToFuel - (self.TimeUntilFueled - CurTime()), 0, timeToFuel) / timeToFuel
	self.FuelingCan:SetAngles(self:LocalToWorldAngles(Angle(0, 0, 25 + fuelprog * 40)))
	self.FuelingCan:SetPos(self:LocalToWorld(Vector(-52.65, 33.475, 51.035 + fuelprog * 10)))

	if CurTime() >= self.TimeUntilFueled then
		if SlashCo.CurRound.OfferingData.CurrentOffering == SCInfo.Offering.Nightmare then
			self.CurrentPourer:AddRoundPoints("working", 5 + (team.NumPlayers(TEAM_SLASHER) * 15))
		else
			self.CurrentPourer:AddRoundPoints("working")
		end

		if IsValid(self.SpawnedAt) then
			self.SpawnedAt:TriggerOutput("OnFueled", self.CurrentPourer)
		end

		self:SetFueling(false)
		self.FuelProgress = nil
		self.TimeToFuel = nil
		self:SendData(self.CurrentPourer)
		self.TimeUntilFueled = nil
		self.CurrentPourer = nil
		SlashCo.AudioSystem.StopSound("GeneratorFill", 0.2, self)
		self:ChangeCanProgress(1)

		--//discard gas can//--

		self.FuelingCan:PhysicsInit(SOLID_VPHYSICS)
		self.FuelingCan:SetMoveType(MOVETYPE_VPHYSICS)
		self.FuelingCan:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR)
		self.FuelingCan:SetParent(nil)

		local FuelingCanPhysics = self.FuelingCan:GetPhysicsObject()
		if IsValid(self.FuelingCan:GetPhysicsObject()) then
			FuelingCanPhysics:SetVelocity(Vector(math.random(-200, 200), math.random(-200, 200), 200))
			FuelingCanPhysics:SetAngleVelocity(VectorRand(-1000, 1000))
		end

		local CanToRemove = self.FuelingCan
		timer.Simple(5, function()
			if IsValid(CanToRemove) then
				CanToRemove:Remove()
			end
		end)

		self:CheckProgress()
		self.FuelingCan = nil
		self:SetCan(NULL)
	end

	self:NextThink(CurTime()) -- Set the next think to run as soon as possible, i.e. the next frame.
	return true -- Apply NextThink call
end

function ENT:UpdateTransmitState()
	return TRANSMIT_ALWAYS
end