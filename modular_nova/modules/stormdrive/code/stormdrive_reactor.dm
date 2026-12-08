/*
 * CLASS IV NUCLEAR STORM DRIVE
 *
 * Ported from NSV13 (nsv13/code/modules/power/stormdrive.dm) to NovaSector.
 *
 * HOW 2 Stormdrive?! - A guide for mappers
 *
 * General Checklist:
 *  - 3x3 minimum dedicated room containing one /obj/machinery/atmospherics/components/binary/stormdrive_reactor
 *  - Input pipe (fuel line) on the side the reactor's back faces. Default orientation (WEST) puts the input on the EAST.
 *  - Output pipe (waste line) on the side the reactor faces. Default orientation puts the output on the WEST.
 *  - 10x standard control rods (/obj/item/control_rod) - 5 to install, 5 spares.
 *  - Magnetic constrictors x2 minimum (/obj/machinery/atmospherics/components/binary/magnetic_constrictor)
 *  - Reactor Control Computer (/obj/machinery/computer/stormdrive_reactor_control)
 *  - A particle accelerator pointed at the reactor to kick-start it.
 *  - Optionally, some /obj/effect/landmark/nuclear_waste_spawner around the station. Meltdowns spawn anomalies at them.
 *
 * The Fuel Line (Input)
 * 	Constricted plasma is the standard fuel. Plasma from atmos goes through a couple of magnetic constrictors
 * 	in PARALLEL and then into the fuel line. Every standard atmos gas affects the drive, so consider mixing support.
 *
 * The Waste Line (Output)
 * 	The drive dumps very hot exhaust gas (carbon dioxide by default, see waste_gas) and dumped fuel here.
 * 	If it backs up past [STORMDRIVE_MAX_OUTPUT_PRESSURE] kPa the exhaust goes back into the fuel line and the
 * 	reaction gets unstable, so give the engineers a way to manage pressure.
 *
 * Building one mid-round
 * 	Print a Stormdrive Reactor board (Seegson Storm Drive Machinery node), put it in a machine frame, and add a
 * 	stormdrive reactor core (Cargo), 10 plasteel and 5 cable. It hooks itself up to any layer 3 pipes on its sides.
 * 	It always builds facing WEST; put it in maintenance mode and use a wrench on it to swap the fuel and waste sides.
 *
 * Reactor Control Computer
 * 	Both the console and the reactor start with null IDs. Var edit reactor_id on both to match so they link at
 * 	round start, or link them in game with a multitool (use it on the reactor, then on the console).
 */

/obj/machinery/atmospherics/components/binary/stormdrive_reactor
	name = "class IV nuclear storm drive"
	desc = "This monstrosity is what we got when Nanotrasen engineers decided to inject magnetically constricted plasma into a nuclear reactor. It's able of outputting an ungodly amount of super-heated plasma, radiation, and fire... But god help you if it ever melts down."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive.dmi'
	icon_state = "reactor_off"
	base_icon_state = "reactor"
	pixel_x = -16
	base_pixel_x = -16
	dir = WEST
	density = TRUE
	anchored = TRUE
	layer = OBJ_LAYER
	plane = GAME_PLANE
	use_power = NO_POWER_USE
	idle_power_usage = 0
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF | FREEZE_PROOF
	pipe_flags = PIPING_ONE_PER_TURF | PIPING_DEFAULT_LAYER_ONLY
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND | INTERACT_ATOM_UI_INTERACT
	vent_movement = NONE
	light_color = LIGHT_COLOR_CYAN
	override_naming = TRUE
	obj_flags = CAN_BE_HIT
	circuit = /obj/item/circuitboard/machine/stormdrive_reactor

	/// Moles of fuel and degrees of heat needed to fire the reactor up.
	var/start_threshold = 20
	/// How hot are we? In Celsius.
	var/heat = 0
	/// For control rods. How hot do we want the reactor to get? We'll attempt to cool the reactor to this temperature.
	var/target_heat = 200
	/// How much heat we can drain per tick. Matches up with target_heat.
	var/cooling_power = 10
	/// Modifier to handle gas cooling values.
	var/cooling_power_modifier = 1
	/// Insertion depth of the control rods into the reactor.
	var/control_rod_percent = 0
	/// Aggregate of the integrity of all control rods.
	var/control_rod_integrity = 0
	/// Aggregate effectiveness of all control rods.
	var/control_rod_modifier = 1
	/// Modifier to handle protection of control rods. Lower means less wear.
	var/control_rod_degradation_modifier = 1
	/// Is somebody currently installing or removing a rod?
	var/control_rod_installation = FALSE
	/// The control rods we currently have installed.
	var/list/obj/item/control_rod/control_rods = list()
	var/heat_gain = 5
	/// Are we warning people about a meltdown already? If we are, don't spam them with sounds. Also works for when it's actually exploding.
	var/warning_state = WARNING_STATE_NONE
	/// Moles of fuel mix consumed per tick to keep the reaction going. If you shut this off, the reactor will cool.
	var/reaction_rate = 0
	/// Modifier to handle gas reaction rate values.
	var/reaction_rate_modifier = 1
	var/target_reaction_rate = 0
	var/delta_reaction_rate = 0
	var/input_power = 0
	/// Modifier to handle gas power values.
	var/input_power_modifier = 1
	var/state = REACTOR_STATE_IDLE
	/// Radio used for engineering alerts.
	var/obj/item/radio/radio
	var/radio_key = /obj/item/encryptionkey/headset_eng
	var/engineering_channel = RADIO_CHANNEL_ENGINEERING
	/// Prevents spamming up the radio channels.
	var/can_alert = TRUE
	var/alert_cooldown = 20 SECONDS
	/// For UI tracking. Shows your power output, in watts.
	var/last_power_produced = 0
	/// For UI.
	var/theoretical_maximum_power = 15000000
	/// Modifier to handle gas radiation values.
	var/radiation_modifier = 1
	/// Base state temperature thesholds (Celsius). These move around with reactor_temperature_modifier.
	var/reactor_temperature_nominal = 200
	var/reactor_temperature_hot = 400
	var/reactor_temperature_critical = 650
	var/reactor_temperature_meltdown = 800
	/// Modifier handling temperature thesholds.
	var/reactor_temperature_modifier = 1
	/// Stability of the reaction, 0 to 100.
	var/reactor_stability = 100
	/// Our not so visible (ghost only) stability readout.
	var/obj/effect/countdown/stormdrive/stability
	/// Should match the reactor_id on a reactor control console during initialization for them to link.
	var/reactor_id = null
	/// Some questions should not be asked.
	var/souls_devoured = null
	/// Are we dumping our fuel into the waste line?
	var/dumping_fuel = FALSE
	/// Fuel line composition history for the console graph. Gas ID -> list of percentages.
	var/list/gas_records = list()
	var/gas_records_length = 120
	var/gas_records_interval = 1 SECONDS
	var/gas_records_next_interval = 0
	/// Base power modifier, this gets attacked by a cubic function.
	var/base_power = 67500
	/// Used for slowing the stormdrive processing down to once per second at most.
	var/next_slowprocess = 0
	/// This is the end times for this reactor, we know this because the third error has been made.
	var/reactor_end_times = FALSE
	/// Flag for repairs to stop duplicate actions.
	var/repairing = FALSE
	/// Gas the reactor exhausts into its waste line. NSV13 used nucleium, which NovaSector doesn't have.
	var/datum/gas/waste_gas = /datum/gas/carbon_dioxide
	/// Was the waste line backed up last cycle?
	var/waste_backpressure = FALSE
	/// Sound channel used for the ship-wide alarms.
	var/alert_channel
	/// Percent spread of the per-reactor random gas modifiers.
	var/gas_modifier = 5
	/// Per-reactor random variance of each gas' effect. Gas path -> multiplier.
	var/list/gas_variance = list()
	/// The control rod overlay we're currently showing, see update_rod_overlay().
	var/mutable_appearance/rod_overlay
	/// Was this reactor built (or spawned) during the shift, rather than placed on the map? Used by the station goal.
	var/built_this_shift = FALSE

/// Gases the console tracks, gas path -> UI key.
GLOBAL_LIST_INIT(stormdrive_tracked_gases, list(
	/datum/gas/constricted_plasma = "constricted_plasma",
	/datum/gas/plasma = "plasma",
	/datum/gas/tritium = "tritium",
	/datum/gas/oxygen = "o2",
	/datum/gas/nitrogen = "n2",
	/datum/gas/carbon_dioxide = "co2",
	/datum/gas/water_vapor = "water_vapor",
	/datum/gas/hypernoblium = "nob",
	/datum/gas/nitrous_oxide = "n2o",
	/datum/gas/nitrium = "nitrium",
	/datum/gas/bz = "bz",
	/datum/gas/pluoxium = "pluoxium",
))

///////// REACTOR SUBTYPES ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/syndicate
	radio_key = /obj/item/encryptionkey/syndicate
	engineering_channel = RADIO_CHANNEL_SYNDICATE

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/solgov
	name = "class V ionic storm drive"
	desc = "A highly advanced ionic drive used by SolGov to power their space vessels. Through the application of inverse-ions to the endostorm, more efficient matter to energy conversion is achieved."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_solgov.dmi'
	base_power = 85000 //26% more power than class 4
	theoretical_maximum_power = 20000000

//////// SETUP ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/Initialize(mapload)
	. = ..()
	radio = new(src)
	radio.keyslot = new radio_key
	radio.set_listening(FALSE)
	radio.recalculateChannels()
	stability = new(src)
	stability.start()
	for(var/gas_path in GLOB.stormdrive_tracked_gases)
		gas_records[GLOB.stormdrive_tracked_gases[gas_path]] = list()
	handle_gas_modifiers()
	update_appearance()
	// Mapped reactors get hooked up by SSair at roundstart. Anything spawned or built mid-round has to hook itself up.
	if(!mapload)
		built_this_shift = TRUE
	if(!mapload && SSair.initialized)
		addtimer(CALLBACK(src, PROC_REF(connect_if_needed)), 1)

/// Connects us to any pipes next to us, if we aren't connected to anything yet.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/connect_if_needed()
	if(QDELETED(src) || nodes[1] || nodes[2])
		return
	connect_nodes()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/Destroy()
	stop_alert_sound()
	QDEL_NULL(radio)
	QDEL_NULL(stability)
	QDEL_LIST(control_rods)
	return ..()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone in control_rods)
		control_rods -= gone
		handle_control_rod_efficiency()
		handle_control_rod_integrity()

/// Sets up the minor differences in each instance of the stormdrive.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_gas_modifiers()
	gas_variance = list()
	for(var/gas_path in GLOB.stormdrive_tracked_gases)
		gas_variance[gas_path] = rand(100 - gas_modifier, 100 + gas_modifier) / 100

/// Returns the moles of a gas, multiplied by our per-reactor variance for it.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/varied_moles(datum/gas_mixture/mix, gas_path)
	return (mix.moles[gas_path] || 0) * (gas_variance[gas_path] || 1)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/update_icon_nopipes()
	switch(state)
		if(REACTOR_STATE_MELTDOWN)
			icon_state = "broken"
		if(REACTOR_STATE_REPAIR)
			icon_state = "repair-1"
		if(REACTOR_STATE_REINFORCE)
			icon_state = "reinforce-2"
		if(REACTOR_STATE_REFIT)
			icon_state = "refit-3"
		if(REACTOR_STATE_MAINTENANCE)
			icon_state = "reactor_maintenance" //If we're in maint, don't make it appear hot.
		if(REACTOR_STATE_RUNNING)
			if(heat > reactor_temperature_critical)
				icon_state = "reactor_overheat"
			else if(heat > reactor_temperature_nominal)
				icon_state = "reactor_hot"
			else
				icon_state = "reactor_on"
		else
			icon_state = "reactor_off"

// The control rod overlay is added by hand after every icon update, instead of through update_overlays().
// The atmos component parent calls cut_overlays() on every update, which wipes managed overlays whenever
// they haven't changed since the last update - that made the rods vanish a moment after being moved.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/update_icon(updates = ALL)
	. = ..()
	update_rod_overlay()

/// Removes our old control rod overlay, and adds the right one for the current rod count and insertion depth.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/update_rod_overlay()
	if(rod_overlay)
		cut_overlay(rod_overlay)
		rod_overlay = null
	if(state >= REACTOR_STATE_MELTDOWN)
		return
	if(control_rod_integrity <= 0) //Control rods are destroyed or missing
		return
	var/rod_stage
	switch(round(control_rod_percent)) //move the control rods up and down
		if(-INFINITY to 24)
			rod_stage = 1
		if(25 to 49)
			rod_stage = 2
		if(50 to 74)
			rod_stage = 3
		else
			rod_stage = 4
	rod_overlay = mutable_appearance(icon, "rods_[min(length(control_rods), STORMDRIVE_MAX_CONTROL_RODS)]_[rod_stage]")
	add_overlay(rod_overlay)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/examine(mob/user)
	. = ..()
	switch(state)
		if(REACTOR_STATE_MELTDOWN)
			. += span_notice("The reactor pit is full of plutonium sludge. It needs to be <b>shoveled</b> out.")
		if(REACTOR_STATE_REPAIR)
			. += span_notice("The lining of the reactor pit is severely degraded. It needs to be relined with <b>25 sheets of plasteel</b>.")
		if(REACTOR_STATE_REINFORCE)
			. += span_notice("The lining requires reinforcing and <b>welding</b> in place.")
		if(REACTOR_STATE_REFIT)
			. += span_notice("It is missing a <b>reactor core</b>.")
		if(REACTOR_STATE_MAINTENANCE)
			. += span_notice("Its maintenance lid is open. It has [length(control_rods)]/[STORMDRIVE_MAX_CONTROL_RODS] control rods installed.")
			. += span_notice("Its couplings can be swapped around with a <b>wrench</b>.")
		else
			. += span_notice("It has [length(control_rods)]/[STORMDRIVE_MAX_CONTROL_RODS] control rods installed.")
	if(state == REACTOR_STATE_IDLE)
		. += span_notice("Its core is at <b>[round(heat)]°C</b>. It needs at least [start_threshold]°C and [start_threshold] moles of fuel to start. Fire the particle accelerator at it to heat it up.")
	if(state < REACTOR_STATE_MELTDOWN)
		. += span_notice("The fuel line connects on its <b>[dir2text(REVERSE_DIR(dir))]</b> side ([nodes[1] ? "connected" : "not connected"]), and the waste line on its <b>[dir2text(dir)]</b> side ([nodes[2] ? "connected" : "not connected"]).")

//////// REACTOR INTERACTIONS /////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(repairing)
		return ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/control_rod))
		try_install_rod(user, tool)
		return ITEM_INTERACT_SUCCESS
	if(istype(tool, /obj/item/stack/sheet/plasteel))
		if(state != REACTOR_STATE_REPAIR)
			return NONE
		var/obj/item/stack/sheet/plasteel/sheets = tool
		if(sheets.get_amount() < 25)
			to_chat(user, span_notice("You need at least twenty five sheets of plasteel to reline the reactor pit!"))
			return ITEM_INTERACT_BLOCKING
		to_chat(user, span_notice("You start relining the reactor pit with plasteel..."))
		repairing = TRUE
		if(!do_after(user, 5 SECONDS, target = src) || !sheets.use(25))
			repairing = FALSE
			return ITEM_INTERACT_BLOCKING
		to_chat(user, span_notice("The reactor pit has been relined with plasteel."))
		state = REACTOR_STATE_REINFORCE
		repairing = FALSE
		update_appearance()
		return ITEM_INTERACT_SUCCESS
	if(istype(tool, /obj/item/stormdrive_core))
		if(state != REACTOR_STATE_REFIT)
			return NONE
		to_chat(user, span_notice("You start installing the reactor core..."))
		repairing = TRUE
		if(!do_after(user, 5 SECONDS, target = src))
			repairing = FALSE
			return ITEM_INTERACT_BLOCKING
		to_chat(user, span_notice("The reactor core has been installed."))
		repairing = FALSE
		qdel(tool)
		QDEL_LIST(control_rods)
		warning_state = WARNING_STATE_NONE
		reactor_end_times = FALSE
		deactivate() //Factory Reset Approved
		return ITEM_INTERACT_SUCCESS
	return NONE

/// Handles somebody trying to slot a control rod into the reactor.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/try_install_rod(mob/living/user, obj/item/control_rod/rod)
	if(control_rod_installation) //check for if someone is already moving rods
		to_chat(user, span_notice("A control rod is already being installed into [src]."))
		return
	if(state >= REACTOR_STATE_MELTDOWN)
		to_chat(user, span_notice("It is definitely too late to add [rod] now."))
		return
	if(length(control_rods) >= STORMDRIVE_MAX_CONTROL_RODS)
		to_chat(user, span_notice("[src] already has [STORMDRIVE_MAX_CONTROL_RODS] control rods installed."))
		return
	switch(state)
		if(REACTOR_STATE_IDLE) //while we could allow this here, may as well do it safely
			to_chat(user, span_warning("[src] is not in maintenance mode! Engage maintenance safety protocols before opening the lid!"))
			return
		if(REACTOR_STATE_MAINTENANCE)
			to_chat(user, span_notice("You begin mounting [rod] to the reactor control coupling..."))
			control_rod_installation = TRUE
			if(!do_after(user, 5 SECONDS, target = src))
				control_rod_installation = FALSE
				return
			control_rod_installation = FALSE
			if(state != REACTOR_STATE_MAINTENANCE) // Recheck in case someone switched it while pushing in rods
				to_chat(user, span_warning("[src] is not in maintenance mode! Engage maintenance safety protocols before opening the lid!"))
				return
			if(length(control_rods) >= STORMDRIVE_MAX_CONTROL_RODS || !user.transferItemToLoc(rod, src))
				return
			to_chat(user, span_notice("You mount [rod] to the reactor control coupling."))
			control_rods += rod
		if(REACTOR_STATE_RUNNING)
			if(tgui_alert(user, "[src] is not in maintenance mode! Manually inserting a control rod into an active nuclear reaction would probably be fatal.", name, list("Continue", "Reconsider")) != "Continue")
				return
			if(!user.Adjacent(src) || state != REACTOR_STATE_RUNNING || control_rod_installation)
				return
			to_chat(user, span_notice("You begin mounting [rod] to the reactor control coupling..."))
			to_chat(user, span_danger("A blue glow envelopes your hands!"))
			control_rod_installation = TRUE
			hot_rod_exposure(user, 1000 * radiation_modifier)
			if(!do_after(user, 5 SECONDS, target = src))
				control_rod_installation = FALSE
				return
			control_rod_installation = FALSE
			if(length(control_rods) >= STORMDRIVE_MAX_CONTROL_RODS || !user.transferItemToLoc(rod, src))
				return
			to_chat(user, span_notice("You mount [rod] to the reactor control coupling."))
			control_rods += rod
			hot_rod_exposure(user, 1000 * radiation_modifier)
		else
			return
	handle_control_rod_efficiency()
	handle_control_rod_integrity()
	update_appearance()

/// What happens when you fiddle with control rods of a running reactor: EMPs, radiation and some scorched hands.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/hot_rod_exposure(mob/living/user, intensity)
	empulse(src, 3, 5)
	SSradiation.irradiate(user)
	stormdrive_radiation_pulse(src, intensity)
	playsound(src, 'sound/items/tools/welder.ogg', 100, TRUE)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/multitool_act(mob/living/user, obj/item/multitool/tool)
	if(!istype(tool))
		return NONE
	tool.set_buffer(src)
	balloon_alert(user, "saved to multitool buffer")
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	return ITEM_INTERACT_SUCCESS

/// Wrenching the reactor in maintenance mode swaps which side is the fuel line and which is the waste line.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/wrench_act(mob/living/user, obj/item/tool)
	if(state != REACTOR_STATE_MAINTENANCE)
		balloon_alert(user, "needs maintenance mode!")
		return ITEM_INTERACT_BLOCKING
	if(!tool.use_tool(src, user, 3 SECONDS, volume = 50))
		return ITEM_INTERACT_BLOCKING
	setDir(dir == WEST ? EAST : WEST)
	set_init_directions()
	reconnect_nodes()
	update_appearance()
	to_chat(user, span_notice("You swap [src]'s couplings around. The fuel line is now to the [dir2text(REVERSE_DIR(dir))], and the waste line to the [dir2text(dir)]."))
	return ITEM_INTERACT_SUCCESS

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/shovel_act(mob/living/user, obj/item/tool)
	if(state != REACTOR_STATE_MELTDOWN || repairing)
		return NONE
	to_chat(user, span_notice("You start cleaning out the reactor pit..."))
	repairing = TRUE
	if(!tool.use_tool(src, user, 5 SECONDS, volume = 50))
		repairing = FALSE
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_warning("Some of the sludge spills on the floor!"))
	var/obj/effect/landmark/nuclear_waste_spawner/weak/sludge_spawner = new(get_turf(src))
	sludge_spawner.fire()
	state = REACTOR_STATE_REPAIR
	repairing = FALSE
	update_appearance()
	return ITEM_INTERACT_SUCCESS

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/welder_act(mob/living/user, obj/item/tool)
	if(state != REACTOR_STATE_REINFORCE || repairing)
		return NONE
	to_chat(user, span_notice("You start reinforcing the reactor shielding..."))
	repairing = TRUE
	if(!tool.use_tool(src, user, 5 SECONDS, volume = 100))
		repairing = FALSE
		return ITEM_INTERACT_BLOCKING
	repairing = FALSE
	to_chat(user, span_notice("The reactor shielding has been reinforced."))
	state = REACTOR_STATE_REFIT
	update_appearance()
	return ITEM_INTERACT_SUCCESS

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit = FALSE, blocked = 0)
	. = ..()
	if(istype(hitting_projectile, /obj/projectile/energy/accelerated_particle))
		var/obj/projectile/energy/accelerated_particle/particle = hitting_projectile
		heat += particle.energy
		try_start()
		return
	if(state != REACTOR_STATE_RUNNING)
		return
	if(!isturf(loc))
		return
	investigate_log("has been hit by [hitting_projectile] fired by [key_name(hitting_projectile.firer)]", INVESTIGATE_ENGINE)
	if(hitting_projectile.armor_flag != BULLET)
		reactor_stability -= hitting_projectile.damage / 15
	else
		reactor_stability -= hitting_projectile.damage / 100 //It is pretty durable

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/blob_act(obj/structure/blob/blob)
	if(state != REACTOR_STATE_RUNNING)
		return
	reactor_stability -= blob.get_integrity() / 10
	blob.take_damage(heat < 400 ? 100 : 1000, BURN)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/attack_alien(mob/living/carbon/alien/adult/user, list/modifiers)
	if(state != REACTOR_STATE_RUNNING)
		return ..()
	reactor_stability -= 1.5
	user.take_bodypart_damage(burn = (heat < 400 ? 20 : 75))

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/interact(mob/user)
	if(state >= REACTOR_STATE_MELTDOWN)
		return
	return ..()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/ui_status(mob/user, datum/ui_state/state)
	if(src.state >= REACTOR_STATE_MELTDOWN)
		return UI_CLOSE
	return ..()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/ui_state(mob/user)
	return GLOB.physical_state

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "StormdriveControlRods", name)
		ui.open()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/ui_data(mob/user)
	var/list/data = list()
	var/list/control_rod_data = list()
	for(var/obj/item/control_rod/rod as anything in control_rods)
		control_rod_data += list(list(
			"name" = rod.name,
			"id" = REF(rod),
			"health" = rod.rod_integrity,
			"max_health" = initial(rod.rod_integrity),
		))
	data["mounted_control_rods"] = control_rod_data
	data["maintenance"] = (state == REACTOR_STATE_MAINTENANCE)
	data["running"] = (state == REACTOR_STATE_RUNNING)
	return data

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user) || !user.Adjacent(src))
		return
	switch(action)
		if("remove_rod")
			var/obj/item/control_rod/rod = locate(params["target"]) in control_rods
			if(rod)
				INVOKE_ASYNC(src, PROC_REF(try_remove_rod), user, rod)
			return TRUE

/// Handles somebody trying to pull a control rod out of the reactor.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/try_remove_rod(mob/living/user, obj/item/control_rod/rod)
	if(control_rod_installation)
		to_chat(user, span_notice("A control rod is already being removed from [src]."))
		return
	if(!length(control_rods))
		to_chat(user, span_notice("[src] has no control rods mounted."))
		return
	switch(state)
		if(REACTOR_STATE_IDLE)
			to_chat(user, span_warning("[src] is not in maintenance mode! Engage maintenance safety protocols before opening the lid!"))
		if(REACTOR_STATE_MAINTENANCE)
			to_chat(user, span_notice("You begin removing a control rod from [src]..."))
			control_rod_installation = TRUE
			if(!do_after(user, 5 SECONDS, target = src))
				control_rod_installation = FALSE
				return
			control_rod_installation = FALSE
			if(state != REACTOR_STATE_MAINTENANCE) // Recheck in case someone switched it while pulling out rods
				to_chat(user, span_warning("[src] is not in maintenance mode! Engage maintenance safety protocols before opening the lid!"))
				return
			if(!(rod in control_rods))
				return
			to_chat(user, span_notice("You remove the control rod from [src]."))
			rod.forceMove(drop_location())
			user.put_in_hands(rod)
		if(REACTOR_STATE_RUNNING)
			if(tgui_alert(user, "[src] is not in maintenance mode! Manually removing a control rod from an active nuclear reaction would probably be fatal.", name, list("Continue", "Reconsider")) != "Continue")
				return
			if(!user.Adjacent(src) || state != REACTOR_STATE_RUNNING || control_rod_installation || !(rod in control_rods))
				return
			var/obj/item/bodypart/affecting = user.get_active_hand()
			if(!istype(affecting)) // Non-carbons return FALSE here
				affecting = null
			if(!has_heat_protection(user))
				if(affecting?.receive_damage(burn = 75)) // 75 burn damage should disable the body part
					to_chat(user, span_userdanger("The control rod melts through your hand!"))
					playsound(src, 'sound/effects/phasein.ogg', 100, TRUE)
					if(prob(25))
						var/obj/item/bodypart/arm = user.get_bodypart(IS_RIGHT_INDEX(user.active_hand_index) ? BODY_ZONE_R_ARM : BODY_ZONE_L_ARM)
						arm?.dismember(BURN)
					user.update_damage_overlays()
				return
			to_chat(user, span_notice("You begin removing a control rod from [src]..."))
			to_chat(user, span_danger("A blue glow envelopes your hands!"))
			control_rod_installation = TRUE
			affecting?.receive_damage(burn = 20) // partially damage the hand
			hot_rod_exposure(user, (heat * 2) * radiation_modifier)
			if(!do_after(user, 5 SECONDS, target = src))
				control_rod_installation = FALSE
				return
			control_rod_installation = FALSE
			if(!(rod in control_rods))
				return
			to_chat(user, span_notice("You remove the control rod from [src]."))
			rod.forceMove(drop_location())
			user.put_in_hands(rod)
			affecting?.receive_damage(burn = 20) //damage it even more
			hot_rod_exposure(user, (heat * 2) * radiation_modifier)
	update_appearance()

/// Returns TRUE if the user's hands can survive grabbing something as hot as the reactor core.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/has_heat_protection(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_RESISTHEAT) || HAS_TRAIT(user, TRAIT_RESISTHEATHANDS))
		return TRUE
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/human_user = user
	var/obj/item/clothing/gloves/gloves = human_user.gloves
	if(istype(gloves) && gloves.max_heat_protection_temperature)
		return gloves.max_heat_protection_temperature > (heat + T0C)
	return FALSE

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/Bumped(atom/movable/bumped_atom)
	. = ..()
	if(!iscarbon(bumped_atom))
		return
	var/mob/living/carbon/victim = bumped_atom
	if(!victim.has_status_effect(/datum/status_effect/incapacitating/knockdown)) //check to see if they are valid prey
		return
	if(state != REACTOR_STATE_RUNNING)
		return
	switch(reactor_stability)
		if(50 to INFINITY) //Concussions for the Concussiondrive
			var/obj/item/bodypart/head = victim.get_bodypart(BODY_ZONE_HEAD)
			var/obj/item/worn_hat = ishuman(victim) ? astype(victim, /mob/living/carbon/human).head : null
			if(head?.receive_damage(brute = 5) && !istype(worn_hat, /obj/item/clothing/head/helmet))
				victim.adjust_organ_loss(ORGAN_SLOT_BRAIN, 5, 60)
			victim.visible_message(span_warning("[victim] bonks [victim.p_their()] head on the outer casing of [src]!"), span_warning("You bonk your head on the outer casing of [src]!"))
			playsound(src, 'sound/effects/bang.ogg', 100, TRUE)
		if(25 to 50) //Flesh for the Fleshdrive
			for(var/zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
				var/obj/item/bodypart/leg = victim.get_bodypart(zone)
				if(!leg)
					continue
				victim.visible_message(span_danger("A blue glow envelops [victim]'s leg!"), span_userdanger("A blue glow envelops your leg!"))
				leg.dismember(BURN)
				playsound(src, 'sound/effects/phasein.ogg', 100, TRUE)
				add_input_gas(/datum/gas/plasma, 25)
				return
		else //Souls for the Souldrive
			victim.visible_message(span_danger("Blue particles surround [victim]'s body!"), span_userdanger("Blue particles surround your body!"))
			playsound(src, 'sound/effects/phasein.ogg', 100, TRUE)
			handle_souldrive()
			add_input_gas(/datum/gas/plasma, 100)
			victim.gib(DROP_ALL_REMAINS)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_souldrive()
	var/json_file = file("data/npc_saves/Stormdrive.json")
	if(!fexists(json_file))
		return
	var/list/json = json_decode(file2text(json_file))
	souls_devoured = json["souls_devoured"]
	souls_devoured++
	json["souls_devoured"] = souls_devoured
	fdel(json_file)
	WRITE_FILE(json_file, json_encode(json))

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/relaymove(mob/living/user, direction)
	if(user.incapacitated)
		return
	if(prob(40))
		audible_message(span_danger("CLANG, clang!"))
	Shake(duration = 0.5 SECONDS)
	playsound(src, 'sound/effects/clang.ogg', 45, TRUE)

/// Adds gas straight into the fuel line.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/add_input_gas(gas_path, amount)
	var/datum/gas_mixture/fuel_line = airs[1]
	fuel_line.assert_gas(gas_path)
	fuel_line.moles[gas_path] += amount
	update_parents()

//////// MAINTENANCE & STARTUP ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/engage_maintenance()
	if(state != REACTOR_STATE_IDLE)
		return FALSE
	deactivate()
	state = REACTOR_STATE_MAINTENANCE
	update_appearance()
	return TRUE

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/disengage_maintenance()
	if(state != REACTOR_STATE_MAINTENANCE)
		return FALSE
	state = REACTOR_STATE_IDLE
	update_appearance()
	return TRUE

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/deactivate()
	if(state == REACTOR_STATE_RUNNING)
		send_alert("Fission reaction terminated. Reactor now off-line.")
	if(state != REACTOR_STATE_IDLE) //protect our warmup
		heat = 0
	last_power_produced = 0 //Update UI to show that it's not making power now
	reaction_rate = 0
	reactor_stability = 0
	if(state != REACTOR_STATE_MAINTENANCE)
		state = REACTOR_STATE_IDLE //Force reactor restart.
	set_light(0)
	update_appearance()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/try_start()
	if(state == REACTOR_STATE_RUNNING || state >= REACTOR_STATE_MELTDOWN || state == REACTOR_STATE_MAINTENANCE)
		return FALSE
	flick("reactor_starting", src)
	var/datum/gas_mixture/fuel_line = airs[1]
	var/fuel_check = (fuel_line.moles[/datum/gas/plasma] || 0) * STORMDRIVE_LOW_ROR + \
					(fuel_line.moles[/datum/gas/constricted_plasma] || 0) * STORMDRIVE_NORMAL_ROR + \
					(fuel_line.moles[/datum/gas/carbon_dioxide] || 0) * STORMDRIVE_HINDER_ROR + \
					(fuel_line.moles[/datum/gas/water_vapor] || 0) * STORMDRIVE_HINDER_ROR + \
					(fuel_line.moles[/datum/gas/tritium] || 0) * STORMDRIVE_HIGH_ROR + \
					(fuel_line.moles[/datum/gas/hypernoblium] || 0) * STORMDRIVE_REALLY_HINDER_ROR

	if(fuel_check < start_threshold || heat < start_threshold) //Checking equivalent of 20 moles of fuel and is hot enough
		return FALSE
	heat = start_threshold + 10 //Avoids it getting heated up to 10000 by the PA, then turning it on, then getting insta meltdown.
	visible_message(span_danger("[src] starts to glow an ominous blue!"))
	state = REACTOR_STATE_RUNNING
	reactor_stability = 100
	set_light(5)
	playsound(loc, pick('modular_nova/modules/stormdrive/sound/startup.ogg', 'modular_nova/modules/stormdrive/sound/startup2.ogg'), 100)
	send_alert("Fission reaction initiated. Reactor now on-line.", override = TRUE)
	investigate_log("was started at [AREACOORD(src)].", INVESTIGATE_ENGINE)
	if(reaction_rate <= 0)
		reaction_rate = 5
	update_appearance()
	SSblackbox.record_feedback("tally", "engine_stats", 1, "started")
	SSblackbox.record_feedback("tally", "engine_stats", 1, "stormdrive")
	return TRUE

/// Admin only command to instantly start a reactor. Call it with View Variables.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/lazy_startup()
	if(!length(control_rods))
		for(var/i in 1 to STORMDRIVE_MAX_CONTROL_RODS) //install control rods
			control_rods += new /obj/item/control_rod(src)
		handle_control_rod_efficiency()
		handle_control_rod_integrity()
	heat = start_threshold + 10
	var/datum/gas_mixture/fuel_line = airs[1]
	fuel_line.assert_gases(/datum/gas/constricted_plasma, /datum/gas/oxygen, /datum/gas/nitrogen)
	fuel_line.moles[/datum/gas/constricted_plasma] += 1000
	fuel_line.moles[/datum/gas/oxygen] += 500
	fuel_line.moles[/datum/gas/nitrogen] += 500
	update_parents()
	try_start()

/// Admin command to add a specified amount of chosen gas to the drive. Call it with View Variables.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/juice_up(datum/gas/juice, quantity)
	if(!ispath(juice, /datum/gas))
		return
	add_input_gas(juice, quantity)

//////// REACTOR PROCESSING ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/process(seconds_per_tick)
	if(next_slowprocess < world.time)
		slowprocess()
		next_slowprocess = world.time + 1 SECONDS //we don't need to process more than once a second

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/slowprocess()
	if(state >= REACTOR_STATE_REPAIR)
		return

	if(state == REACTOR_STATE_MELTDOWN)
		stormdrive_radiation_pulse(src, 1000 * radiation_modifier)
		return

	if(reactor_end_times)
		handle_reactor_destabilization()

	if(dumping_fuel)
		dump_fuel()

	if(state != REACTOR_STATE_RUNNING || heat <= start_threshold)
		if(state == REACTOR_STATE_RUNNING || heat || reaction_rate || last_power_produced)
			deactivate()
		return

	var/datum/gas_mixture/fuel_line = airs[1]
	var/total_moles = fuel_line.total_moles()
	var/fuel_moles = (fuel_line.moles[/datum/gas/plasma] || 0) + (fuel_line.moles[/datum/gas/constricted_plasma] || 0) + (fuel_line.moles[/datum/gas/tritium] || 0)
	var/fuel_check = total_moles <= 0 ? 0 : (fuel_moles / total_moles) * 100
	reaction_rate = max(reaction_rate, 0.1)

	if(total_moles >= reaction_rate && fuel_check >= 12.5) //1:8 ratio
		var/datum/gas_mixture/reaction_chamber_gases = fuel_line.remove(reaction_rate)
		calculate_gas_effects(reaction_chamber_gases)
		heat_gain = initial(heat_gain) + reaction_rate
		update_parents()

		if(total_moles > ((reaction_rate * 12) + 20)) //Overpressurized input
			reactor_stability -= 0.51 //Enough to counter below

		if(fuel_check >= 25) //1:4 fuel ratio
			if(reactor_stability < 100)
				reactor_stability += 0.5
		else
			reactor_stability -= 0.01 //Unideal ratio leads to destabilization
	else
		reactor_stability--
		heat_gain = -5 //No fuel to react, so the reaction slowly dies off.

	if(waste_backpressure) //Exhaust has been backing up into the fuel line
		reactor_stability -= 0.25

	input_power = ((heat / 150) ** 3) * input_power_modifier //Higher temperature = more power. Crank the temperature up, stop being so scared.
	last_power_produced = max(0, base_power * input_power)

	handle_reaction_rate()
	handle_heat()
	handle_temperature_reinforcement()
	handle_waste_production()
	handle_gas_records()
	handle_reactor_stability()
	handle_temperature_state()
	stormdrive_radiation_pulse(src, heat * radiation_modifier)
	ambient_temp_bleed()

	if(last_power_produced > 3000000) //3MW
		handle_overload()

	var/turf/our_turf = get_turf(src)
	var/obj/structure/cable/cable = our_turf?.get_cable_node()
	cable?.add_avail(power_to_energy(last_power_produced))

/**
 * Works out what the gases in this cycle's reaction chamber do to the reactor.
 *
 * Gas mapping from NSV13:
 * - Steam is Water Vapor.
 * - Nitryl and Stimulum were merged into Nitrium, so Nitrium gets the effects of both.
 * - Nucleium doesn't exist, so it has no effects here (and it isn't produced either, see waste_gas).
 * - Carbon dioxide also slows the running reaction, and BZ lowers radiation instead of raising it,
 *   to match how the NSV13 wiki documented them (the NSV13 code didn't).
 */
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/calculate_gas_effects(datum/gas_mixture/chamber)
	var/plasma = varied_moles(chamber, /datum/gas/plasma)
	var/constricted_plasma = varied_moles(chamber, /datum/gas/constricted_plasma)
	var/tritium = varied_moles(chamber, /datum/gas/tritium)
	var/oxygen = varied_moles(chamber, /datum/gas/oxygen)
	var/nitrogen = varied_moles(chamber, /datum/gas/nitrogen)
	var/carbon_dioxide = varied_moles(chamber, /datum/gas/carbon_dioxide)
	var/water_vapor = varied_moles(chamber, /datum/gas/water_vapor)
	var/hypernoblium = varied_moles(chamber, /datum/gas/hypernoblium)
	var/nitrous_oxide = varied_moles(chamber, /datum/gas/nitrous_oxide)
	var/nitrium = varied_moles(chamber, /datum/gas/nitrium)
	var/bz = varied_moles(chamber, /datum/gas/bz)
	var/pluoxium = varied_moles(chamber, /datum/gas/pluoxium)

	//calculate the actual fuel mix
	var/chamber_ror_total = plasma * STORMDRIVE_LOW_ROR + \
							constricted_plasma * STORMDRIVE_NORMAL_ROR + \
							tritium * STORMDRIVE_HIGH_ROR + \
							nitrogen * STORMDRIVE_HINDER_ROR + \
							carbon_dioxide * STORMDRIVE_HINDER_ROR + \
							water_vapor * STORMDRIVE_HINDER_ROR + \
							hypernoblium * STORMDRIVE_REALLY_HINDER_ROR
	reaction_rate_modifier = chamber_ror_total / reaction_rate

	var/chamber_ipm_total = reaction_rate + tritium * STORMDRIVE_HIGH_IPM + \
							oxygen * STORMDRIVE_HIGH_IPM + \
							pluoxium * STORMDRIVE_HIGH_IPM + \
							nitrium * STORMDRIVE_VERY_HIGH_IPM - \
							plasma * STORMDRIVE_MEDIOCRE_IPM - \
							carbon_dioxide * STORMDRIVE_LOW_IPM - \
							hypernoblium * STORMDRIVE_LOW_IPM
	input_power_modifier = chamber_ipm_total / reaction_rate

	var/chamber_cooling_total = reaction_rate + hypernoblium * STORMDRIVE_VERY_HIGH_COOLING + \
							nitrium * STORMDRIVE_HIGH_COOLING + \
							nitrogen * STORMDRIVE_HIGH_COOLING + \
							carbon_dioxide * STORMDRIVE_HIGH_COOLING - \
							tritium * STORMDRIVE_LOW_COOLING - \
							nitrium * STORMDRIVE_LOW_COOLING
	cooling_power_modifier = chamber_cooling_total / reaction_rate

	var/chamber_radiation_total = reaction_rate + tritium * STORMDRIVE_VERY_HIGH_RADIATION + \
							plasma * STORMDRIVE_HIGH_RADIATION - \
							bz * STORMDRIVE_LOW_RADIATION - \
							nitrium * STORMDRIVE_LOW_RADIATION - \
							nitrium * STORMDRIVE_LOW_RADIATION
	radiation_modifier = max(0, chamber_radiation_total / reaction_rate)

	var/chamber_reinforcement_total = reaction_rate + pluoxium * STORMDRIVE_VERY_HIGH_REINFORCEMENT + \
							tritium * STORMDRIVE_HIGH_REINFORCEMENT + \
							nitrous_oxide * STORMDRIVE_HIGH_REINFORCEMENT - \
							nitrium * STORMDRIVE_LOW_REINFORCEMENT - \
							bz * STORMDRIVE_LOW_REINFORCEMENT
	reactor_temperature_modifier = max(0.1, chamber_reinforcement_total / reaction_rate)

	// Rod wear is a mole weighted average: ordinary gas wears rods at 1x, protective gases at their protection factor.
	var/protective_moles = nitrous_oxide + hypernoblium + pluoxium
	var/chamber_degradation_total = max(0, reaction_rate - protective_moles) + \
							nitrous_oxide * STORMDRIVE_HIGH_DEG_PROTECTION + \
							hypernoblium * STORMDRIVE_VERY_HIGH_DEG_PROTECTION + \
							pluoxium * STORMDRIVE_HIGH_DEG_PROTECTION
	control_rod_degradation_modifier = clamp(chamber_degradation_total / reaction_rate, 0.1, 1)

//////// PROCESSING PROCS ////////

/// Vents fuel line gas into the waste line, if the console asked us to.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/dump_fuel()
	var/datum/gas_mixture/fuel_line = airs[1]
	var/datum/gas_mixture/waste_line = airs[2]
	if(waste_line.return_pressure() >= STORMDRIVE_MAX_OUTPUT_PRESSURE)
		send_alert("Error: Dump pressure line exceeds pump pressure capacities. Process aborted.")
		dumping_fuel = FALSE
		return
	var/moles = fuel_line.total_moles()
	if(moles <= 0)
		return
	var/datum/gas_mixture/buffer = fuel_line.remove(min(25, moles))
	waste_line.merge(buffer)
	if(state == REACTOR_STATE_RUNNING)
		waste_line.temperature = heat + T0C //Gets spicy
	update_parents()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/ambient_temp_bleed()
	var/turf/open/our_turf = get_turf(src)
	if(!istype(our_turf) || !our_turf.air)
		return
	var/datum/gas_mixture/env = our_turf.return_air()
	var/heat_kelvin = heat + T0C
	if(env.temperature > heat_kelvin)
		return
	env.temperature += (heat_kelvin - env.temperature) / 2
	our_turf.air_update_turf(FALSE, FALSE)

/// Wears down the control rods, and returns TRUE if they're still capable of cooling the reactor.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/can_cool()
	for(var/obj/item/control_rod/rod as anything in control_rods)
		if(rod.rod_integrity <= 0 && !istype(rod, /obj/item/control_rod/irradiated)) //swap out any failed rods
			replace_with_depleted_rod(rod)
			continue
		if(prob(80 * control_rod_degradation_modifier))
			rod.rod_integrity -= ((input_power / 75000) * control_rod_degradation_modifier) * control_rod_percent //control rod decay occurs here
	handle_control_rod_efficiency()
	handle_control_rod_integrity()
	if(control_rod_integrity <= 0)
		control_rod_integrity = 0
		if(state == REACTOR_STATE_RUNNING)
			send_alert("DANGER: Primary control rods have failed!")
		return FALSE
	if(control_rod_integrity <= 35 && warning_state <= WARNING_STATE_NONE) //If there isn't a more important thing to notify them about, engineers should be told that their rods are failing.
		if(state == REACTOR_STATE_RUNNING)
			send_alert("WARNING: Reactor control rods failing at [round(control_rod_integrity)]% integrity, intervention required to avoid possible meltdown.")
	return TRUE

/// Swaps a spent rod for a depleted (and radioactive) one.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/replace_with_depleted_rod(obj/item/control_rod/rod)
	control_rods -= rod
	qdel(rod)
	control_rods += new /obj/item/control_rod/irradiated(src)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_control_rod_efficiency()
	if(!length(control_rods))
		control_rod_modifier = 1
		return
	var/control_rod_effectiveness_total = 0
	for(var/obj/item/control_rod/rod as anything in control_rods)
		control_rod_effectiveness_total += rod.rod_effectiveness
	control_rod_modifier = control_rod_effectiveness_total / length(control_rods)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_control_rod_integrity()
	if(!length(control_rods))
		control_rod_integrity = 0
		return
	var/control_rod_integrity_total = 0
	for(var/obj/item/control_rod/rod as anything in control_rods)
		control_rod_integrity_total += max(rod.rod_integrity, 0)
	control_rod_integrity = control_rod_integrity_total / length(control_rods)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_heat()
	heat += heat_gain
	target_heat = (-1) + 2 ** (0.1 * ((100 - control_rod_percent) * control_rod_modifier)) //Let there be math
	if(heat > target_heat + ((cooling_power * cooling_power_modifier) - heat_gain)) //If it's hotter than the desired temperature, + our cooling power, we need to cool it off.
		if(can_cool() && control_rod_percent > 0)
			heat -= cooling_power * cooling_power_modifier

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_reaction_rate()
	target_reaction_rate = (0.5 + (1e-03 * ((100 - control_rod_percent) * control_rod_modifier) ** 2) * reaction_rate_modifier) + 1e-05 * (heat ** 2) //let the train derail!
	delta_reaction_rate = target_reaction_rate - reaction_rate
	reaction_rate += delta_reaction_rate / 2

/// Pushes hot exhaust into the waste line. If the waste line is capped, it backs up into the fuel line instead.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_waste_production()
	waste_backpressure = FALSE
	if(heat <= initial(reactor_temperature_hot))
		return
	var/datum/gas_mixture/fuel_line = airs[1]
	var/datum/gas_mixture/waste_line = airs[2]
	var/heat_kelvin = heat + T0C
	if(waste_line.return_pressure() >= STORMDRIVE_MAX_OUTPUT_PRESSURE) //if pressure capped, the exhaust backs up into the drive
		var/fuel_amount = (fuel_line.moles[/datum/gas/plasma] || 0) + (fuel_line.moles[/datum/gas/constricted_plasma] || 0) + (fuel_line.moles[/datum/gas/tritium] || 0)
		var/backed_up = max(0, ((fuel_amount / reaction_rate) / 10) * input_power_modifier)
		if(backed_up)
			fuel_line.assert_gas(waste_gas)
			fuel_line.moles[waste_gas] += backed_up
			fuel_line.temperature = heat_kelvin
		waste_backpressure = TRUE
		send_alert("WARNING: Waste line over-pressurized. Reactor exhaust is backing up into the fuel line.")
	else
		var/produced = max(0, (reaction_rate / 10) * input_power_modifier)
		if(produced)
			waste_line.assert_gas(waste_gas)
			waste_line.moles[waste_gas] += produced
			waste_line.temperature = heat_kelvin
	update_parents()

/// Adjusts temperature thresholds based on the reinforcement modifier.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_temperature_reinforcement()
	reactor_temperature_nominal += ((initial(reactor_temperature_nominal) * reactor_temperature_modifier) - reactor_temperature_nominal) / 2
	reactor_temperature_hot += ((initial(reactor_temperature_hot) * reactor_temperature_modifier) - reactor_temperature_hot) / 2
	reactor_temperature_critical += ((initial(reactor_temperature_critical) * reactor_temperature_modifier) - reactor_temperature_critical) / 2
	reactor_temperature_meltdown += ((initial(reactor_temperature_meltdown) * reactor_temperature_modifier) - reactor_temperature_meltdown) / 2

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_gas_records()
	if(world.time < gas_records_next_interval)
		return
	gas_records_next_interval = world.time + gas_records_interval
	var/datum/gas_mixture/fuel_line = airs[1]
	var/total_moles = fuel_line.total_moles()
	for(var/gas_path in GLOB.stormdrive_tracked_gases)
		var/list/record = gas_records[GLOB.stormdrive_tracked_gases[gas_path]]
		record += total_moles > 0 ? ((fuel_line.moles[gas_path] || 0) / total_moles) * 100 : 0
		if(length(record) > gas_records_length)
			record.Cut(1, 2)

/// Handles all the light, warning and meltdown side effects of our current temperature.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_temperature_state()
	if(state != REACTOR_STATE_RUNNING)
		return
	check_meltdown_warning()
	var/illumination = max(2, heat / 100)
	if(heat > reactor_temperature_critical)
		set_light(illumination, l_color = LIGHT_COLOR_INTENSE_RED)
	else
		set_light(illumination, l_color = LIGHT_COLOR_CYAN)
	if(heat > reactor_temperature_meltdown)
		start_meltdown() //Epsilon or Death
	update_appearance()

//////// STABILITY PROCS ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_reactor_stability()
	reactor_stability = clamp(reactor_stability, 0, 100)

	if(prob((100 - reactor_stability) / 3)) //Localized gravity event as a warning
		grav_pull()
		playsound(loc, 'sound/effects/empulse.ogg', 100)
		for(var/mob/living/shaken in orange((heat / 40) + 5, src))
			shake_camera(shaken, 2, 1)

	if(reactor_stability < 75)
		if(prob((100 - reactor_stability) / 4)) //Destabilize the balance a little
			if(prob(50))
				heat += reaction_rate * rand(5, 8)
			else
				reaction_rate += reaction_rate / rand(3, 5)

	if(reactor_stability < 15)
		if(prob(1))
			spawn_stormdrive_anomaly(pick(RANGE_TURFS(3, src)))
			reactor_stability += 15 //Spike that stab back up
			playsound(loc, 'sound/effects/empulse.ogg', 100)

	switch(reactor_stability) //Entropy nudge
		if(0 to 1)
			heat += 1
		if(1 to 15)
			heat += 0.5
		if(15 to 30)
			heat += 0.1
		if(30 to 75)
			heat += 0.01

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/grav_pull()
	var/pull_range = heat / 40
	for(var/obj/thing in orange(pull_range, src))
		if(!thing.anchored)
			step_towards(thing, src)
	for(var/mob/living/victim in orange(pull_range, src))
		if(!victim.mob_negates_gravity())
			step_towards(victim, src)
			victim.Knockdown(4 SECONDS)

//////// OTHER PROCS ////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/send_alert(message, override = FALSE)
	if(!message)
		return
	if(!can_alert && !override) //We have an override to ignore continuous alerts like control rod reports in favour of screaming that the reactor is about to go nuclear.
		return
	can_alert = FALSE
	if(!radio)
		radio = new(src)
		radio.keyslot = new radio_key
		radio.set_listening(FALSE)
		radio.recalculateChannels()
	radio.talk_into(src, message, engineering_channel)
	addtimer(VARSET_CALLBACK(src, can_alert, TRUE), alert_cooldown)

/// Plays an alarm to every player on our z-level (or the whole station, if we're on the station).
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/relay_alert_sound(sound_file, loop = FALSE)
	var/turf/our_turf = get_turf(src)
	if(!our_turf)
		return
	if(!alert_channel)
		alert_channel = SSsounds.reserve_sound_channel_for_datum(src)
	var/sound/alarm = sound(sound_file, repeat = loop, wait = FALSE, channel = alert_channel, volume = 70)
	for(var/mob/listener as anything in GLOB.player_list)
		var/turf/listener_turf = get_turf(listener)
		if(!listener_turf || !is_valid_z_level(our_turf, listener_turf))
			continue
		SEND_SOUND(listener, alarm)

/// Stops any alarm we're currently playing.
/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/stop_alert_sound()
	if(!alert_channel)
		return
	var/sound/silence = sound(null, repeat = FALSE, wait = FALSE, channel = alert_channel)
	for(var/mob/listener as anything in GLOB.player_list)
		SEND_SOUND(listener, silence)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/check_meltdown_warning()
	if(warning_state >= WARNING_STATE_OVERHEAT)
		if(warning_state == WARNING_STATE_OVERHEAT && heat <= reactor_temperature_critical) //This implies that we've now stopped melting down.
			stop_alert_sound()
			warning_state = WARNING_STATE_NONE
			send_alert("Nuclear meltdown averted. Manual reactor inspection is strongly advised.", override = TRUE)
		return FALSE
	if(heat >= reactor_temperature_critical)
		send_alert("DANGER: Reactor core overheating. Nuclear meltdown imminent.", override = TRUE)
		warning_state = WARNING_STATE_OVERHEAT
		relay_alert_sound('modular_nova/modules/stormdrive/sound/core_overheating.ogg', loop = TRUE)
		investigate_log("is overheating at [AREACOORD(src)].", INVESTIGATE_ENGINE)
		return TRUE

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_overload()
	switch(last_power_produced)
		if(3000000 to 5000000) //3MW to 5MW
			if(prob(0.1))
				flicker_lights_in_range(8, 25)
		if(5000000 to 8000000) //5MW to 8MW
			if(prob(0.1))
				flicker_lights_in_range(25, 25)
			if(prob(1))
				flicker_lights_in_range(8, 25)
		if(8000000 to 12000000) //8MW to 12MW
			if(prob(0.1))
				flicker_lights_on_z(25)
			if(prob(1))
				break_lights_in_range(12, 3)
			if(prob(0.02))
				overload_zap(5, 25, 50, 1 MEGA JOULES, 5, 10)
		if(12000000 to INFINITY) //12MW+
			if(prob(1))
				flicker_lights_on_z(50)
			if(prob(5))
				break_lights_in_range(12, 5)
			if(prob(0.2))
				overload_zap(8, 25, 75, 2 MEGA JOULES, 10, 20)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/flicker_lights_in_range(range, chance)
	for(var/obj/machinery/light/light in orange(range, src))
		if(prob(chance))
			light.flicker()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/flicker_lights_on_z(chance)
	var/turf/our_turf = get_turf(src)
	for(var/obj/machinery/light/light as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/light))
		var/turf/light_turf = get_turf(light)
		if(light_turf && is_valid_z_level(our_turf, light_turf) && prob(chance))
			light.flicker()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/break_lights_in_range(range, amount)
	var/list/light_candidates = list()
	for(var/obj/machinery/light/light in orange(range, src))
		light_candidates += light
	for(var/i in 1 to amount)
		if(!length(light_candidates))
			break
		var/obj/machinery/light/unlucky = pick_n_take(light_candidates)
		var/fate = rand(1, 100)
		if(fate <= 25)
			unlucky.burn_out()
		else if(fate <= 35)
			unlucky.break_light_tube()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/overload_zap(rod_range, rod_damage_min, rod_damage_max, zap_power, stability_loss_min, stability_loss_max)
	for(var/obj/machinery/power/energy_accumulator/grounding_rod/rod in orange(rod_range, src))
		rod.take_damage(rand(rod_damage_min, rod_damage_max))
	tesla_zap(src, rod_range, zap_power, 1 KILO JOULES, ZAP_MOB_DAMAGE | ZAP_OBJ_DAMAGE | ZAP_MOB_STUN)
	reactor_stability -= rand(stability_loss_min, stability_loss_max)

////////MELTDOWN////////

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/start_meltdown()
	if(warning_state >= WARNING_STATE_MELTDOWN)
		return
	for(var/obj/item/control_rod/rod as anything in control_rods) //Burn through the control rods if we haven't already.
		replace_with_depleted_rod(rod)
	handle_control_rod_efficiency()
	handle_control_rod_integrity()
	send_alert("ERROR IN MODULE FISSREAC0 AT ADDRESS 0x12DF. CONTROL RODS HAVE FAILED. IMMEDIATE INTERVENTION REQUIRED.", override = TRUE)
	warning_state = WARNING_STATE_MELTDOWN
	addtimer(CALLBACK(src, PROC_REF(meltdown)), 18 SECONDS)
	relay_alert_sound('modular_nova/modules/stormdrive/sound/meltdown.ogg')
	reactor_end_times = TRUE
	message_admins("[src] has begun melting down at [ADMIN_VERBOSEJMP(src)].")
	investigate_log("has begun melting down at [AREACOORD(src)].", INVESTIGATE_ENGINE)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/handle_reactor_destabilization()
	if(!prob(40))
		return
	for(var/obj/structure/window/window in orange(6, src))
		window.take_damage(rand(50, 200))
	for(var/mob/living/shaken in orange(12, src))
		shake_camera(shaken, 2, 1)
	for(var/mob/living/knocked in orange(5, src))
		knocked.Knockdown(2 SECONDS)

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/meltdown()
	if(heat < reactor_temperature_meltdown)
		warning_state = WARNING_STATE_NONE
		reactor_end_times = FALSE
		stop_alert_sound()
		send_alert("Meltdown averted. Core temperature below critical threshold.", override = TRUE)
		return
	state = REACTOR_STATE_MELTDOWN
	relay_alert_sound('modular_nova/modules/stormdrive/sound/explode.ogg')
	flick("meltdown", src)
	set_light(0)
	message_admins("[src] has melted down at [ADMIN_VERBOSEJMP(src)].")
	investigate_log("has melted down at [AREACOORD(src)].", INVESTIGATE_ENGINE)
	do_meltdown_effects()
	addtimer(CALLBACK(src, PROC_REF(finish_meltdown)), 1 SECONDS)
	SSblackbox.record_feedback("tally", "engine_stats", 1, "failed")
	SSblackbox.record_feedback("tally", "engine_stats", 1, "stormdrive")

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/finish_meltdown()
	reactor_end_times = FALSE //We don't need this anymore
	update_appearance()

/obj/machinery/atmospherics/components/binary/stormdrive_reactor/proc/do_meltdown_effects()
	explosion(src, devastation_range = 0, heavy_impact_range = 0, light_impact_range = 10, flash_range = 20, adminlog = TRUE, ignorecap = TRUE, explosion_cause = src)
	empulse(src, 25, 50)
	stormdrive_radiation_pulse(src, 10000)
	atmos_spawn_air("[GAS_O2]=750;[GAS_PLASMA]=200;[initial(waste_gas.id)]=100;[TURF_TEMPERATURE(5000)]")

	var/turf/our_turf = get_turf(src)
	for(var/mob/living/victim as anything in GLOB.alive_mob_list)
		var/turf/victim_turf = get_turf(victim)
		if(!victim_turf || !is_valid_z_level(our_turf, victim_turf))
			continue
		shake_camera(victim, 3, 2)
		if(!victim.mob_negates_gravity())
			victim.Knockdown(5 SECONDS)
			to_chat(victim, span_danger("You feel a wave of energy wash over you!"))

	for(var/obj/effect/landmark/nuclear_waste_spawner/spawner in GLOB.landmarks_list)
		var/turf/epicenter = get_turf(spawner)
		if(!epicenter || !is_valid_z_level(our_turf, epicenter))
			continue
		if(spawner.range < 10) //small spawner
			empulse(epicenter, 5, 15)
			stormdrive_radiation_pulse(epicenter, 100)
			if(prob(50))
				spawn_stormdrive_anomaly(epicenter)
		else //larger spawner
			empulse(epicenter, 10, 25)
			stormdrive_radiation_pulse(epicenter, 500)
			spawn_stormdrive_anomaly(epicenter)

/obj/effect/countdown/stormdrive
	name = "stormdrive stability"
	text_size = 1
	color = "#00aeff"

/obj/effect/countdown/stormdrive/get_value()
	var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/reactor = attached_to
	if(!istype(reactor))
		return
	return "<div align='center' valign='middle' style='position:relative; top:0px; left:0px'>[round(reactor.reactor_stability, 1)]%</div>"

/**
 * Converts NSV13's old radiation "intensity" numbers into a modern radiation pulse.
 * Bigger numbers reach further and punch through more shielding.
 */
/proc/stormdrive_radiation_pulse(atom/source, intensity)
	if(!source || intensity < 50)
		return
	var/range = clamp(round(sqrt(intensity) / 5), 1, 20)
	var/threshold
	var/chance = DEFAULT_RADIATION_CHANCE
	switch(intensity)
		if(-INFINITY to 500)
			threshold = RAD_LIGHT_INSULATION
		if(500 to 2000)
			threshold = RAD_MEDIUM_INSULATION
		if(2000 to 5000)
			threshold = RAD_HEAVY_INSULATION
			chance = DEFAULT_RADIATION_CHANCE * 2
		else
			threshold = RAD_EXTREME_INSULATION
			chance = DEFAULT_RADIATION_CHANCE * 4
	radiation_pulse(source, max_range = range, threshold = threshold, chance = chance)

/obj/item/circuitboard/machine/stormdrive_reactor
	name = "Stormdrive Reactor"
	greyscale_colors = CIRCUIT_COLOR_ENGINEERING
	build_path = /obj/machinery/atmospherics/components/binary/stormdrive_reactor
	needs_anchored = TRUE
	req_components = list(
		/obj/item/stormdrive_core = 1,
		/obj/item/stack/sheet/plasteel = 10,
		/obj/item/stack/cable_coil = 5,
	)

/datum/design/board/stormdrive_reactor
	name = "Stormdrive Reactor Board"
	desc = "The circuit board for a class IV nuclear storm drive. Requires a reactor core, available from Cargo."
	build_path = /obj/item/circuitboard/machine/stormdrive_reactor
	category = list(
		RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_ENGINEERING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING
