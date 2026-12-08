/**
 * Stormdrive station goal
 *
 * CentCom asks the crew to build a stormdrive during the shift and have it running when the shift ends.
 * Joins the random station goal pool automatically, and can also be set from the CentCom station goal computer
 * or by admins.
 */
/datum/station_goal/stormdrive
	name = "Nuclear Storm Drive"
	weight = 1

/datum/station_goal/stormdrive/get_report()
	return list(
		"<blockquote>Seegson has offered us a generous discount on their Class IV Nuclear Storm Drive, and we would like a field test.",
		"We need you to build a storm drive aboard your station and have it running at the end of your shift.",
		"",
		"Reactor, constrictor and particle accelerator designs can be found in your research network.",
		"A discounted construction kit, including a reactor core, is available for shipping via cargo.",
		"Any reactor present on your station before the shift began does not count.",
		"-Nanotrasen Engineering Division</blockquote>",
	).Join("\n")

/datum/station_goal/stormdrive/on_report()
	var/datum/supply_pack/kit = SSshuttle.supply_packs[/datum/supply_pack/engineering/stormdrive_kit]
	kit.order_flags |= ORDER_SPECIAL_ENABLED

/datum/station_goal/stormdrive/check_completion()
	if(..())
		return TRUE
	for(var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/reactor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/binary/stormdrive_reactor))
		if(!reactor.built_this_shift || reactor.state != REACTOR_STATE_RUNNING)
			continue
		var/turf/reactor_turf = get_turf(reactor)
		if(reactor_turf && is_station_level(reactor_turf.z))
			return TRUE
	return FALSE

/// Only orderable once the stormdrive station goal has been given.
/datum/supply_pack/engineering/stormdrive_kit
	name = "Stormdrive Construction Kit"
	desc = "Everything needed to build a Class IV Nuclear Storm Drive, at a Seegson field test discount. \
		Contains a reactor core, the reactor, control console and magnetic constrictor boards, \
		a particle accelerator flatpack, ten control rods and an operating manual."
	cost = CARGO_CRATE_VALUE * 50
	order_flags = ORDER_SPECIAL | ORDER_NOT_DEPARTMENTAL
	access = ACCESS_CE
	access_view = ACCESS_ENGINEERING
	contains = list(
		/obj/item/stormdrive_core,
		/obj/item/circuitboard/machine/stormdrive_reactor,
		/obj/item/circuitboard/computer/stormdrive_reactor_control,
		/obj/item/circuitboard/machine/magnetic_constrictor = 2,
		/obj/item/particle_accelerator_flatpack,
		/obj/item/control_rod = 10,
		/obj/item/book/manual/stormdrive,
	)
	crate_name = "stormdrive construction kit crate"
	crate_type = /obj/structure/closet/crate/secure/engineering
