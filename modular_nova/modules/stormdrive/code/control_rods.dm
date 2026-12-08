// Stormdrive control rods and the replacement reactor core.

/obj/item/control_rod
	name = "\improper Nanocarbon Reactor Control Rod"
	desc = "A standard nanocarbon reactor control rod for a nuclear storm drive."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_items.dmi'
	icon_state = "normal"
	w_class = WEIGHT_CLASS_BULKY
	/// Current health of the rod. Rods wear out while they're inserted into a running reactor.
	var/rod_integrity = 100
	/// How good this rod is at moderating the reaction.
	var/rod_effectiveness = 1

/obj/item/control_rod/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/two_handed, require_twohands = TRUE)

/obj/item/control_rod/examine(mob/user)
	. = ..()
	. += span_notice("Its integrity gauge reads <b>[round(rod_integrity)]%</b>.")

/obj/item/control_rod/inferior
	name = "\improper Techfab Manufactured Reactor Control Rod"
	desc = "A reactor control rod manufactured onboard. Techfabs lack the resolution to completely solidify the core."
	icon_state = "inferior"
	rod_integrity = 80
	rod_effectiveness = 0.8

/obj/item/control_rod/superior
	name = "\improper Crystalline Nanocarbon Reactor Control Rod"
	desc = "A superior nanocarbon reactor control rod, yielding a longer lifetime."
	icon_state = "superior"
	rod_integrity = 200

/obj/item/control_rod/plasma
	name = "\improper Nanocarbon Sheathed Plasma Reactor Control Rod"
	desc = "A nanocarbon sheet surrounds the plasma core of this reactor control rod. It doesn't moderate anything - it does the opposite."
	icon_state = "plasma"
	rod_effectiveness = -0.5

/obj/item/control_rod/irradiated
	name = "\improper Depleted Reactor Control Rod"
	desc = "A reactor control rod saturated with radioactive particles. It is no longer effective."
	icon_state = "irradiated"
	rod_integrity = 0
	rod_effectiveness = 0

/obj/item/control_rod/irradiated/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/radioactive_emitter, \
		cooldown_time = 5 SECONDS, \
		range = 2, \
		threshold = RAD_MEDIUM_INSULATION, \
		examine_text = span_warning("It's glowing faintly. Probably not something you want to hold for long."), \
	)

/obj/item/stormdrive_core
	name = "\improper Class IV Nuclear Storm Drive Reactor Core"
	desc = "A live reactor core for a class IV nuclear storm drive, packaged and ready for transport by heavy-duty lifting equipment."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_items.dmi'
	icon_state = "stormdrive_core"
	w_class = WEIGHT_CLASS_GIGANTIC

/obj/item/stormdrive_core/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/two_handed, require_twohands = TRUE)
