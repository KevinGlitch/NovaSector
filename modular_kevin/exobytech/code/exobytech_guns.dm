// Exobytech guns. Kevin's own module, no NovaSector files changed.

/obj/item/gun/ballistic/automatic/sol_smg/exobytech
	name = "\improper Exobytech XB-9 Submachine Gun"
	desc = "A compact submachine gun imported from Exobytech. Takes standard Sol pistol magazines."
	lore_blurb = "Write your Exobytech lore here."

/obj/item/gun/ballistic/automatic/sol_smg/exobytech/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, "It has <b>Exobytech</b> stamped onto it.")
