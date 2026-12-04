local ITEM = {}

ITEM.Model = "models/props_junk/garbage_milkcarton001a.mdl"
ITEM.Name = "MilkJug"
ITEM.EntClass = "sc_milkjug"
ITEM.Icon = "slashco/ui/icons/items/item_3"
ITEM.Price = 10
ITEM.Description = "MilkJug_desc"
ITEM.CamPos = Vector(60,0,10)
ITEM.IsSpawnable = true
ITEM.UseEffect = "Speed"

function ITEM.OnUsePredicted(ply)
	SlashCo.AudioSystem.PlaySound({
		soundPath = "slashco/survivor/drink_milk.mp3",
		identifier = "MilkUse",
		minDistance = 400,
		maxDistance = 600,
		entity = ply,
		volume = 1,
		fadeIn = 0,
		excludeSendTo = ply,
	})
end

function ITEM.OnUse(ply)
	--While the item is stored, a survivor can press R to consume it. It will set their sprint speed to 400 for 15 seconds.
	ITEM.OnUsePredicted(ply)

	SlashCoSlashers.Thirsty.ThirstyRage(ply)
	SlashCoSlashers.Kingslob.KingslobRage(ply)

	ply:AddEffect(ITEM.UseEffect, SlashCo.GetConsumableEffectDuration(ply, 15))
end

ITEM.ViewModel = {
	model = ITEM.Model,
	pos = Vector(64, 0, -6),
	angle = Angle(45, -70, -120),
	size = Vector(0.5, 0.5, 0.5),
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
	size = Vector(1, 1, 1),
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
	pos = Vector(1, 4.5, 1),
	angle = Angle(180, -20, -25),
	size = Vector(1, 1, 1),
	color = color_white,
	surpresslightning = false,
	material = "",
	skin = 0,
	bodygroup = {}
}

SlashCo.RegisterItem(ITEM, "MilkJug")