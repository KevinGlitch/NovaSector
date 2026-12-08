// Research and cargo access to the stormdrive and its parts.

/datum/techweb_node/stormdrive_machinery
	display_name = "Seegson Storm Drive Machinery"
	description = "Seegson's latest and greatest (within your budget range) reactor control and plasma constriction designs!"
	prerequisite_nodes = list(/datum/techweb_node/energy_manipulation)
	unlocked_designs = list(
		/datum/design/board/stormdrive_reactor,
		/datum/design/board/stormdrive_reactor_control,
		/datum/design/board/magnetic_constrictor,
		/datum/design/particle_accelerator_flatpack,
		/datum/design/reactor_control_rods,
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_2_POINTS)
	announce_channels = list(RADIO_CHANNEL_ENGINEERING)

/datum/design/reactor_control_rods
	name = "Techfab Manufactured Reactor Control Rod"
	desc = "A Reactor Control Rod manufactured onboard, techfabs lack the resolution to completely solidify the core."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/titanium = SHEET_MATERIAL_AMOUNT * 2)
	build_path = /obj/item/control_rod/inferior
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_ENGINEERING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

/// Also shows up in the Engineering department order console, under "Engine Construction".
/datum/supply_pack/engine/control_rods
	name = "Nanocarbon Reactor Control Rods (x5)"
	desc = "Five nanocarbon reactor control rods for a stormdrive reactor."
	cost = CARGO_CRATE_VALUE * 15
	contains = list(/obj/item/control_rod = 5)
	crate_name = "nanocarbon reactor control rods crate"
	crate_type = /obj/structure/closet/crate/engineering

/datum/supply_pack/engine/superior_control_rods
	name = "Crystalline Nanocarbon Reactor Control Rods (x5)"
	desc = "Five crystalline nanocarbon reactor control rods for a stormdrive reactor. They last twice as long as the standard ones."
	cost = CARGO_CRATE_VALUE * 40
	contains = list(/obj/item/control_rod/superior = 5)
	crate_name = "crystalline nanocarbon reactor control rods crate"
	crate_type = /obj/structure/closet/crate/engineering

/datum/supply_pack/engine/stormdrive_core
	name = "Stormdrive Reactor Core Crate"
	desc = "This crate contains a live reactor core for a class IV nuclear storm drive. Needed to build a new storm drive, or to restore a melted down one."
	cost = CARGO_CRATE_VALUE * 175
	access = ACCESS_CE
	contains = list(/obj/item/stormdrive_core)
	crate_name = "stormdrive reactor core crate"
	crate_type = /obj/structure/closet/crate/secure/radiation
	// Not a free department order: the core is the expensive part of building a stormdrive.
	order_flags = ORDER_DANGEROUS | ORDER_NOT_DEPARTMENTAL

/datum/supply_pack/engine/particle_accelerator
	name = "Particle Accelerator Crate"
	desc = "A supermassive black hole or hyper-powered teslaball are not included. This crate contains a particle accelerator flatpack, used to kick-start a stormdrive. Unpack it with a multitool."
	cost = CARGO_CRATE_VALUE * 15
	access = ACCESS_CE
	contains = list(/obj/item/particle_accelerator_flatpack)
	crate_name = "particle accelerator crate"
	crate_type = /obj/structure/closet/crate/secure/engineering

/datum/supply_pack/engine/magnetic_constrictor
	name = "Magnetic Constrictor Board Crate"
	desc = "Two magnetic constrictor circuit boards, for turning plasma into the constricted plasma a stormdrive runs on."
	cost = CARGO_CRATE_VALUE * 5
	contains = list(/obj/item/circuitboard/machine/magnetic_constrictor = 2)
	crate_name = "magnetic constrictor board crate"
	crate_type = /obj/structure/closet/crate/engineering
