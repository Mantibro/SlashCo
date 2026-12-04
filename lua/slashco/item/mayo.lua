local ITEM = {}

ITEM.Model = "models/slashco/items/mayonaise.mdl"
ITEM.EntClass = "sc_mayo"
ITEM.Name = "Mayonnaise"
ITEM.Icon = "slashco/ui/icons/items/item_5"
ITEM.Price = 40
ITEM.Description = "Mayo_desc"
ITEM.CamPos = Vector(50,0,20)
ITEM.IsSpawnable = true

function ITEM.OnUsePredicted(ply)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/survivor/eat_mayo.mp3",
		identifier = "MayoUse",
		minDistance = 400,
		maxDistance = 600,
		entity = ply,
		volume = 1,
		fadeIn = 0,
		excludeSendTo = ply,
	})
end

function ITEM.OnUse(ply)
	ITEM.OnUsePredicted(ply)

	SlashCoSlashers.Kingslob.KingslobSuperRage(ply)

	--While the item is stored, a survivor can press R to consume it. It will set their health to 200, regardless of current health.
	local maxHealth = ply:GetMaxHealth()
	local healAmount = 100

	if SlashCo.GetFoodHealMultiplier then
		healAmount = healAmount * SlashCo.GetFoodHealMultiplier(ply)
	end

	if SlashCo.IsActivePerk(ply, "Glutton") then
		ply:SetHealth(math.min(ply:Health() + healAmount, maxHealth))
		return
	else
		ply:SetHealth( 200 )
		return
	end
end

ITEM.ViewModel = {
    model = ITEM.Model,
    pos = Vector(62, 0, -6),
    angle = Angle(45, -70, -120),
    size = Vector(0.45, 0.45, 0.45),
    color = color_white,
    surpresslightning = false,
    material = "",
    skin = 0,
    bodygroup = {}
}
ITEM.WorldModelHolstered = {
    model = ITEM.Model,
    bone = "ValveBiped.Bip01_Pelvis",
    pos = Vector(10, 2, 5),
    angle = Angle(110, -80, 0),
    size = Vector(0.8, 0.8, 0.8),
    color = color_white,
    surpresslightning = false,
    material = "",
    skin = 0,
    bodygroup = {}
}
ITEM.WorldModel = {
    holdtype = "slam",
    model = ITEM.Model,
    bone = "ValveBiped.Bip01_R_Hand",
    pos = Vector(3.5, 4.5, 5),
    angle = Angle(180, -30, 0),
    size = Vector(0.8, 0.8, 0.8),
    color = color_white,
    surpresslightning = false,
    material = "",
    skin = 0,
    bodygroup = {}
}

SlashCo.RegisterItem(ITEM, "Mayonnaise")