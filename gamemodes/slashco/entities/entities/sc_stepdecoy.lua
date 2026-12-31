AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "sc_baseitem"
ENT.PrintName = "StepDecoy"
ENT.ClassName = "sc_stepdecoy"

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "StepDecoyActive")
end

function ENT:PostInitialize()
	if SERVER then
		self:SetStepDecoyActive(false)

		self.steppa = ents.Create("prop_physics")
		self.steppa:SetMoveType(MOVETYPE_NONE)
		self.steppa:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
		self.steppa:SetModel("models/Humans/Group01/male_07.mdl")
		self.steppa:SetPos(self:LocalToWorld(Vector(0, 0, -5)))
		self.steppa:SetAngles(self:GetAngles())
		self.steppa:SetParent(self)
		self.steppa:DrawShadow(false)
		self.steppa:SetRenderMode(RENDERMODE_TRANSCOLOR)
		self.steppa:SetColor(color_transparent)
		self.steppa:SetModelScale(0.0001, 0.0001)
		self.steppa:AddEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)

		timer.Simple(0.1, function()
			if not IsValid(self) or not IsValid(self.steppa) then
				return
			end

			self.steppa:ResetSequence("run_all_panicked")
			self.steppa:SetPoseParameter("move_x", 1)
			self.steppa:SetPlaybackRate(1)
		end)
	end
end

if CLIENT then
	return
end

local offsetVec1 = Vector(0, 0, 20)
local offsetVec2 = Vector(0, 0, -20)
function ENT:Think()
	if self.cyc == nil then
		self.cyc = 0
	end

	if self.cyc > 1 then
		self.cyc = 0
	end
	self.cyc = self.cyc + 0.02

	self.steppa:SetCycle(self.cyc)

	if self:GetStepDecoyActive() then
		local physObj = self:GetPhysicsObject()
		if not physObj:IsAsleep() then
			physObj:Sleep()
			self:SetAngles(Angle(0, self:GetAngles()[2], 0))
		end

		local startPos = self:LocalToWorld(offsetVec1)
		local ground = util.TraceLine({
			start = startPos,
			endpos = self:LocalToWorld(offsetVec2),
			filter = self,
			collisiongroup = COLLISION_GROUP_WORLD,
			mask = MASK_SOLID_BRUSHONLY,
		})

		
		local forward = self:GetForward()
		forward:Mul(3)
		local pos = self:GetPos()
		pos:Add(forward)
		-- Let's reuse forward as a temp vector
		forward:SetUnpacked(pos[1], pos[2], ground.HitPos[3] + 5)
		self:SetPos(forward)

		-- RaphaelIT7: We don't cache Forward above as it may change due to SetPos
		-- We also abuse forward as a temp vector again for math
		local newForward = self:GetForward()
		forward:Set(newForward)
		forward:Mul(6)
		startPos = self:LocalToWorld(offsetVec1)
		local endPos = startPos + forward
		
		local etr = util.TraceLine({
			start = startPos,
			endpos = endPos,
			filter = self,
			collisiongroup = COLLISION_GROUP_WORLD,
			mask = MASK_SOLID_BRUSHONLY,
		})

		if etr.Hit then
			if physObj:IsValid() then
				physObj:Wake()
				
				newForward:Mul(-15)
				newForward:Add(offsetVec1)
				physObj:ApplyForceCenter(newForward)
			end

			self:SetStepDecoyActive(false)
		end
	end

	self:NextThink(CurTime())
	return true
end

function ENT:Use(activator)
	if activator:Team() ~= TEAM_SLASHER then return end

	SlashCo.AudioSystem.EmitSound(self:GetPos(), "physics/body/body_medium_break" .. math.random(2, 4) .. ".wav")
	self:Remove()
end