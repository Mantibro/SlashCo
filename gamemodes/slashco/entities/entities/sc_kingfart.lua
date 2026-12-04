AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "sc_baseitem"
ENT.PrintName = "KingslobFart"
ENT.ClassName = "sc_kingfart"

function ENT:Initialize()
	self:SetModel("models/alyx_emptool_prop.mdl")
	self:SetMaterial("models/effects/vol_light001")
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_NONE)
	self:DrawShadow(false)

	if SERVER then
		SafeRemoveEntityDelayed(self, 15)
	end
end

function ENT:Think()
	local fartPos = self:GetPos()

	for _, survivor in ipairs(team.GetPlayers(TEAM_SURVIVOR)) do
		if survivor:GetPos():Distance(fartPos) > 200 then continue end

		survivor:AddEffect("Slowness", 1)

		if not timer.Exists("FartAreaDMG") then
			timer.Create("FartAreaDMG", 1.0, 1, function()
				if SERVER then
					survivor:TakeDamage(5, self, self)
				end
				timer.Remove("FartAreaDMG")
			end)
		end
	end
end

if CLIENT then
	function ENT:Initialize()
		local pos = self:GetPos()
		self.Emitter = ParticleEmitter( pos , false )
	end

	function ENT:OnRemove()
		if self.Emitter and self.Emitter:IsValid() then
			self.Emitter:Finish()
		end
	end

	function ENT:Draw()
		self:DrawModel()
		if not self.Emitter or not self.Emitter:IsValid() then return end

		local particle = self.Emitter:Add( "particle/smokesprites_000"..math.random(1,9), self:GetPos() )

		if (particle) then
			particle:SetVelocity(self:GetForward() * -65)
			particle:SetDieTime(2)
			particle:SetStartAlpha(65)
			particle:SetEndAlpha(0)
			particle:SetStartSize(100)
			particle:SetEndSize(100)
			particle:SetRoll(math.Rand(0, 360))
			particle:SetRollDelta(math.Rand(-1, 1))
			particle:SetColor(10, 70, 30)
			particle:SetAirResistance(250)
			particle:SetGravity(VectorRand():GetNormalized()*math.random(45, 111)+Vector(0,math.random(55,155),math.random(45, 55)))
			particle:SetCollide(false)
		end
	end

	function ENT:IsTranslucent() return true end
end