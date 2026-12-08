//////// Reactor Control Computer ////////

/obj/machinery/computer/stormdrive_reactor_control
	name = "Seegson model RBMK reactor control console"
	desc = "A state of the art terminal which is linked to a nuclear storm drive reactor. It has several buttons labelled 'AZ' on the keyboard."
	icon_screen = null // Drawn from our own icon file in update_overlays()
	icon_keyboard = "tech_key"
	circuit = /obj/item/circuitboard/computer/stormdrive_reactor_control
	req_access = list(ACCESS_ENGINE_EQUIP)
	light_color = LIGHT_COLOR_CYAN
	/// Our parent reactor.
	var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/reactor
	/// Mappers: set this to the same value as a reactor's reactor_id to link them at roundstart.
	var/reactor_id = null
	/// Icon file holding our screen.
	var/screen_icon = 'modular_nova/modules/stormdrive/icons/stormdrive_console.dmi'
	/// Icon state of our screen.
	var/screen_state = "reactor_control"

/obj/machinery/computer/stormdrive_reactor_control/Initialize(mapload)
	. = ..()
	if(mapload)
		new /obj/item/book/manual/stormdrive(get_turf(src))

/obj/machinery/computer/stormdrive_reactor_control/post_machine_initialize()
	. = ..()
	if(isnull(reactor_id)) //If mappers set an ID
		return
	for(var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/binary/stormdrive_reactor))
		if(candidate.reactor_id == reactor_id)
			set_reactor(candidate)
			break

/obj/machinery/computer/stormdrive_reactor_control/Destroy()
	set_reactor(null)
	return ..()

/obj/machinery/computer/stormdrive_reactor_control/update_overlays()
	. = ..()
	if(machine_stat & (BROKEN|NOPOWER))
		return
	. += mutable_appearance(screen_icon, screen_state)
	. += emissive_appearance(screen_icon, screen_state, src)

/// Links us to a reactor (or unlinks us, if passed null).
/obj/machinery/computer/stormdrive_reactor_control/proc/set_reactor(obj/machinery/atmospherics/components/binary/stormdrive_reactor/new_reactor)
	if(reactor)
		UnregisterSignal(reactor, COMSIG_QDELETING)
	reactor = new_reactor
	if(reactor)
		RegisterSignal(reactor, COMSIG_QDELETING, PROC_REF(on_reactor_deleted))

/obj/machinery/computer/stormdrive_reactor_control/proc/on_reactor_deleted(datum/source)
	SIGNAL_HANDLER
	set_reactor(null)

/obj/machinery/computer/stormdrive_reactor_control/multitool_act(mob/living/user, obj/item/multitool/tool)
	if(!istype(tool))
		return NONE
	if(!istype(tool.buffer, /obj/machinery/atmospherics/components/binary/stormdrive_reactor))
		balloon_alert(user, "no reactor in buffer!")
		return ITEM_INTERACT_BLOCKING
	set_reactor(tool.buffer)
	tool.set_buffer(null)
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	balloon_alert(user, "reactor linked")
	return ITEM_INTERACT_SUCCESS

/// Plays an error noise and tells the user why we won't open.
/obj/machinery/computer/stormdrive_reactor_control/proc/deny(mob/user, message)
	playsound(src, 'sound/machines/terminal/terminal_error.ogg', 50, TRUE)
	to_chat(user, span_warning(message))

/obj/machinery/computer/stormdrive_reactor_control/ui_interact(mob/user, datum/tgui/ui)
	if(!isobserver(user) && !allowed(user))
		deny(user, "Access denied.")
		return
	if(!reactor)
		deny(user, "Unable to detect linked reactor.")
		return
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "StormdriveConsole", name)
		ui.open()

/obj/machinery/computer/stormdrive_reactor_control/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !reactor)
		return
	var/mob/user = ui.user
	if(!allowed(user))
		deny(user, "Access denied.")
		return
	switch(action)
		if("control_rod_percent")
			var/adjust = text2num(params["adjust"])
			if(isnull(adjust))
				return
			reactor.control_rod_percent = clamp(adjust, 0, 100)
			. = TRUE
		if("rods_1")
			reactor.control_rod_percent = 0
			message_admins("[key_name_admin(user)] has fully raised the control rods of [reactor] [ADMIN_VERBOSEJMP(reactor)]")
			reactor.investigate_log("had its control rods fully raised by [key_name(user)].", INVESTIGATE_ENGINE)
			. = TRUE
		if("rods_2")
			reactor.control_rod_percent = 5
			. = TRUE
		if("rods_3")
			reactor.control_rod_percent = 16
			. = TRUE
		if("rods_4")
			reactor.control_rod_percent = 33.6
			. = TRUE
		if("rods_5")
			reactor.control_rod_percent = 100
			to_chat(user, span_danger("SCRAM protocols engaged. Attempting reactor shutdown!"))
			reactor.investigate_log("was SCRAMed by [key_name(user)].", INVESTIGATE_ENGINE)
			. = TRUE
		if("maintenance")
			if(reactor.state == REACTOR_STATE_MAINTENANCE)
				reactor.disengage_maintenance()
				to_chat(user, span_danger("Maintenance protocols disengaged."))
			else if(reactor.state == REACTOR_STATE_IDLE)
				reactor.engage_maintenance()
				to_chat(user, span_danger("Maintenance protocols engaged."))
			else
				to_chat(user, span_danger("DANGER! Maintenance protocols cannot be initiated while the reactor is active."))
			. = TRUE
		if("pipe")
			reactor.dumping_fuel = !reactor.dumping_fuel
			reactor.investigate_log("had fuel dumping turned [reactor.dumping_fuel ? "on" : "off"] by [key_name(user)].", INVESTIGATE_ENGINE)
			. = TRUE
	if(.)
		reactor.update_appearance()

/obj/machinery/computer/stormdrive_reactor_control/ui_data(mob/user)
	var/list/data = stormdrive_ui_data(reactor, include_composition = TRUE)
	data["pipe_open"] = reactor?.dumping_fuel || FALSE
	data["reactor_maintenance"] = reactor?.state == REACTOR_STATE_MAINTENANCE
	data["gas_records"] = reactor ? reactor.gas_records : list()
	return data

/**
 * Builds the reactor stats shared between the control console and the NTOS monitor program.
 */
/proc/stormdrive_ui_data(obj/machinery/atmospherics/components/binary/stormdrive_reactor/reactor, include_composition = FALSE)
	var/list/data = list()
	data["linked"] = !!reactor
	data["heat"] = reactor ? reactor.heat : 0
	data["rod_integrity"] = reactor ? reactor.control_rod_integrity : 0
	data["control_rod_percent"] = reactor ? reactor.control_rod_percent : 0
	data["last_power_produced"] = reactor ? reactor.last_power_produced : 0
	data["theoretical_maximum_power"] = reactor ? reactor.theoretical_maximum_power : 1
	data["reaction_rate"] = reactor ? reactor.reaction_rate : 0
	data["reactor_hot"] = reactor ? reactor.reactor_temperature_hot : 400
	data["reactor_critical"] = reactor ? reactor.reactor_temperature_critical : 650
	data["reactor_meltdown"] = reactor ? reactor.reactor_temperature_meltdown : 800
	data["reactor_stability"] = reactor ? reactor.reactor_stability : 0
	data["running"] = reactor?.state == REACTOR_STATE_RUNNING
	data["waste_backpressure"] = reactor ? reactor.waste_backpressure : FALSE
	if(reactor?.state == REACTOR_STATE_RUNNING)
		data["mole_threshold_very_high"] = (reactor.reaction_rate * 18) + 20
		data["mole_threshold_high"] = (reactor.reaction_rate * 12) + 20
	else
		data["mole_threshold_very_high"] = 120 //Just need to avoid that inital orange
		data["mole_threshold_high"] = 80

	var/datum/gas_mixture/fuel_line = reactor ? reactor.airs[1] : null
	data["total_moles"] = fuel_line ? fuel_line.total_moles() : 0
	if(!include_composition)
		return data
	data["fuel_mix"] = fuel_line ? (fuel_line.moles[/datum/gas/plasma] || 0) + (fuel_line.moles[/datum/gas/constricted_plasma] || 0) + (fuel_line.moles[/datum/gas/tritium] || 0) : 0
	var/list/composition = list()
	for(var/gas_path in GLOB.stormdrive_tracked_gases)
		composition[GLOB.stormdrive_tracked_gases[gas_path]] = fuel_line ? (fuel_line.moles[gas_path] || 0) : 0
	data["composition"] = composition
	return data

/obj/item/circuitboard/computer/stormdrive_reactor_control
	name = "Stormdrive Reactor Control Console"
	greyscale_colors = CIRCUIT_COLOR_ENGINEERING
	build_path = /obj/machinery/computer/stormdrive_reactor_control

/datum/design/board/stormdrive_reactor_control
	name = "Stormdrive Reactor Control Console Board"
	desc = "Allows for the construction of circuit boards used to build a new stormdrive reactor control console."
	build_path = /obj/item/circuitboard/computer/stormdrive_reactor_control
	category = list(
		RND_CATEGORY_COMPUTER + RND_SUBCATEGORY_COMPUTER_ENGINEERING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING
