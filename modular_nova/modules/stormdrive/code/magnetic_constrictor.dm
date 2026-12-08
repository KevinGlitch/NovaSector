////// Magnetic Constrictors //////

/obj/machinery/atmospherics/components/binary/magnetic_constrictor
	name = "magnetic constrictor"
	desc = "A large magnet which is capable of pressurizing plasma into a more energetic state. It is able to self-regulate its plasma input valve, as long as plasma is supplied to it."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_parts.dmi'
	icon_state = "constrictor"
	density = TRUE
	layer = OBJ_LAYER
	plane = GAME_PLANE
	circuit = /obj/item/circuitboard/machine/magnetic_constrictor
	pipe_flags = PIPING_ONE_PER_TURF
	use_power = IDLE_POWER_USE
	active_power_usage = BASE_MACHINE_ACTIVE_CONSUMPTION * 0.2
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND | INTERACT_ATOM_UI_INTERACT
	interaction_flags_machine = INTERACT_MACHINE_ALLOW_SILICON | INTERACT_MACHINE_OPEN_SILICON
	vent_movement = NONE
	override_naming = TRUE
	obj_flags = CAN_BE_HIT
	/// Moles of plasma constricted per atmos tick.
	var/constriction_rate = 0
	/// Pressure (kPa) after which we stop pushing constricted plasma out.
	var/max_output_pressure = 0

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/on_construction(mob/user, obj_color, set_layer)
	var/obj/item/circuitboard/machine/magnetic_constrictor/board = circuit
	if(istype(board))
		set_layer = board.pipe_layer
	return ..(user, obj_color, set_layer)

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/RefreshParts()
	. = ..()
	var/capacitor_rating = 0
	for(var/datum/stock_part/capacitor/capacitor in component_parts)
		capacitor_rating += capacitor.tier
	constriction_rate = 0.9 + (0.1 * capacitor_rating)
	var/servo_rating = 0
	for(var/datum/stock_part/servo/servo in component_parts)
		servo_rating += servo.tier
	max_output_pressure = 100 + (100 * servo_rating)

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/examine(mob/user)
	. = ..()
	. += span_notice("It is turned [on ? "on" : "off"]. Click it to toggle it.")
	if(in_range(user, src) || isobserver(user))
		. += span_notice("It constricts up to <b>[constriction_rate]</b> moles of plasma per cycle, and stops at an output pressure of <b>[max_output_pressure] kPa</b>.")
	if(panel_open)
		. += span_notice("The maintenance panel is open. It can be rotated with a <b>wrench</b> or pried apart with a <b>crowbar</b>.")

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/interact(mob/user)
	if(panel_open)
		balloon_alert(user, "close the panel!")
		return
	set_on(!on)
	update_use_power(on ? ACTIVE_POWER_USE : IDLE_POWER_USE)
	balloon_alert(user, "turned [on ? "on" : "off"]")
	investigate_log("was turned [on ? "on" : "off"] by [key_name(user)]", INVESTIGATE_ATMOS)
	update_appearance()

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/process_atmos()
	if(!on || !is_operational)
		return
	var/datum/gas_mixture/air1 = airs[1]
	var/datum/gas_mixture/air2 = airs[2]
	if(air2.return_pressure() >= max_output_pressure)
		return
	var/plasma_moles = air1.moles[/datum/gas/plasma] || 0
	if(plasma_moles <= 0)
		return
	var/transfer_moles = min(constriction_rate, plasma_moles)

	var/datum/gas_mixture/constricted = air1.remove_specific(/datum/gas/plasma, transfer_moles)
	if(!constricted)
		return
	constricted.convert_gas(/datum/gas/plasma, /datum/gas/constricted_plasma, constricted.moles[/datum/gas/plasma] || 0)

	if(obj_flags & EMAGGED) //Something's not right...
		var/turf/open/our_turf = get_turf(src)
		if(istype(our_turf) && our_turf.air)
			var/datum/gas_mixture/leak = constricted.remove_specific(/datum/gas/constricted_plasma, 0.1)
			if(leak)
				our_turf.assume_air(leak)

	air2.merge(constricted)
	update_parents()

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/screwdriver_act(mob/living/user, obj/item/tool)
	if(on)
		balloon_alert(user, "turn it off first!")
		return ITEM_INTERACT_BLOCKING
	. = default_deconstruction_screwdriver(user, tool)
	update_appearance()

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/crowbar_act(mob/living/user, obj/item/tool)
	return crowbar_deconstruction_act(user, tool)

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/wrench_act(mob/living/user, obj/item/tool)
	return default_change_direction_wrench(user, tool)

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/update_icon_nopipes()
	if(panel_open)
		icon_state = "constrictor_screw"
	else if(on && is_operational)
		icon_state = "constrictor_active"
	else
		icon_state = "constrictor"

/obj/machinery/atmospherics/components/binary/magnetic_constrictor/emag_act(mob/user, obj/item/card/emag/emag_card)
	if(obj_flags & EMAGGED)
		return FALSE
	obj_flags |= EMAGGED
	balloon_alert(user, "hydraulics overloaded")
	audible_message(span_warning("[src] makes a mechanical sound."))
	visible_message(span_warning("Some bolts fall off [src]!"))
	log_combat(user, src, "emagged")
	return TRUE

/obj/item/circuitboard/machine/magnetic_constrictor
	name = "Magnetic Constrictor"
	greyscale_colors = CIRCUIT_COLOR_ENGINEERING
	build_path = /obj/machinery/atmospherics/components/binary/magnetic_constrictor
	needs_anchored = TRUE
	req_components = list(
		/datum/stock_part/capacitor = 1,
		/datum/stock_part/servo = 1,
	)
	/// Piping layer the constrictor will be built on.
	var/pipe_layer = PIPING_LAYER_DEFAULT

/obj/item/circuitboard/machine/magnetic_constrictor/multitool_act(mob/living/user, obj/item/multitool/tool)
	. = ..()
	pipe_layer = (pipe_layer >= PIPING_LAYER_MAX) ? PIPING_LAYER_MIN : (pipe_layer + 1)
	to_chat(user, span_notice("You change the circuitboard to layer [pipe_layer]."))
	return ITEM_INTERACT_SUCCESS

/obj/item/circuitboard/machine/magnetic_constrictor/examine(mob/user)
	. = ..()
	. += span_notice("It is set to layer [pipe_layer].")

/datum/design/board/magnetic_constrictor
	name = "Magnetic Constrictor Board"
	desc = "The circuit board for a Magnetic Constrictor."
	build_path = /obj/item/circuitboard/machine/magnetic_constrictor
	category = list(
		RND_CATEGORY_MACHINE + RND_SUBCATEGORY_MACHINE_ENGINEERING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING
