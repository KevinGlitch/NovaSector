/*
 * PARTICLE ACCELERATOR
 *
 * Re-added from NSV13 (old /tg/ code) so the stormdrive can be kick-started.
 * Composed of 7 parts:
 *
 *  3 Particle Emitters
 *  1 Power Box
 *  1 Fuel Chamber
 *  1 End Cap
 *  1 Control computer
 *
 *  Setup map
 *
 *    |EC|
 *  CC|FC|
 *    |PB|
 *  PE|PE|PE
 *
 * Every part needs to be wrenched down, wired (1 cable), and screwed shut, and all of them must face the same way.
 * The easiest way to get one is the particle accelerator flatpack (lathe or Cargo), which lays every part out correctly.
 */

/obj/structure/particle_accelerator
	name = "Particle Accelerator"
	desc = "Part of a Particle Accelerator."
	icon = 'modular_nova/modules/stormdrive/icons/particle_accelerator.dmi'
	icon_state = "none"
	abstract_type = /obj/structure/particle_accelerator
	anchored = FALSE
	density = TRUE
	max_integrity = 500
	armor_type = /datum/armor/structure_particle_accelerator
	/// The control box we're hooked up to.
	var/obj/machinery/particle_accelerator/control_box/master = null
	var/construction_state = PA_CONSTRUCTION_UNSECURED
	/// Base icon state for this part.
	var/reference = null
	var/powered = FALSE
	var/strength = null

/datum/armor/structure_particle_accelerator
	melee = 30
	bullet = 20
	laser = 20
	fire = 90
	acid = 80

/obj/structure/particle_accelerator/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_rotation)

/obj/structure/particle_accelerator/examine(mob/user)
	. = ..()
	switch(construction_state)
		if(PA_CONSTRUCTION_UNSECURED)
			. += span_notice("Looks like it's not attached to the flooring. It can be <b>wrenched</b> down.")
		if(PA_CONSTRUCTION_UNWIRED)
			. += span_notice("It is missing some <b>cables</b>.")
		if(PA_CONSTRUCTION_PANEL_OPEN)
			. += span_notice("The panel is open. It can be <b>screwed</b> shut.")
	if(!anchored)
		. += span_notice("It can be rotated with [EXAMINE_HINT("Alt-Click")]. Every part has to face the direction the particles will fire.")

/obj/structure/particle_accelerator/Destroy()
	construction_state = PA_CONSTRUCTION_UNSECURED
	if(master)
		master.connected_parts -= src
		master.assembled = FALSE
		master = null
	return ..()

/obj/structure/particle_accelerator/wrench_act(mob/living/user, obj/item/tool)
	switch(construction_state)
		if(PA_CONSTRUCTION_UNSECURED)
			if(isinspace())
				return ITEM_INTERACT_BLOCKING
			tool.play_tool_sound(src, 75)
			set_anchored(TRUE)
			user.visible_message(span_notice("[user] secures [src] to the floor."), span_notice("You secure the external bolts."))
			construction_state = PA_CONSTRUCTION_UNWIRED
		if(PA_CONSTRUCTION_UNWIRED)
			tool.play_tool_sound(src, 75)
			set_anchored(FALSE)
			user.visible_message(span_notice("[user] detaches [src] from the floor."), span_notice("You remove the external bolts."))
			construction_state = PA_CONSTRUCTION_UNSECURED
		else
			return NONE
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/structure/particle_accelerator/wirecutter_act(mob/living/user, obj/item/tool)
	if(construction_state != PA_CONSTRUCTION_PANEL_OPEN)
		return NONE
	user.visible_message(span_notice("[user] removes some wires from [src]."), span_notice("You remove some wires."))
	construction_state = PA_CONSTRUCTION_UNWIRED
	new /obj/item/stack/cable_coil(drop_location(), 1)
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/structure/particle_accelerator/screwdriver_act(mob/living/user, obj/item/tool)
	switch(construction_state)
		if(PA_CONSTRUCTION_PANEL_OPEN)
			user.visible_message(span_notice("[user] closes [src]'s access panel."), span_notice("You close the access panel."))
			construction_state = PA_CONSTRUCTION_COMPLETE
		if(PA_CONSTRUCTION_COMPLETE)
			user.visible_message(span_notice("[user] opens [src]'s access panel."), span_notice("You open the access panel."))
			construction_state = PA_CONSTRUCTION_PANEL_OPEN
		else
			return NONE
	tool.play_tool_sound(src, 50)
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/structure/particle_accelerator/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(construction_state != PA_CONSTRUCTION_UNWIRED || !istype(tool, /obj/item/stack/cable_coil))
		return NONE
	var/obj/item/stack/cable_coil/coil = tool
	if(!coil.use(1))
		return ITEM_INTERACT_BLOCKING
	user.visible_message(span_notice("[user] adds wires to [src]."), span_notice("You add some wires."))
	construction_state = PA_CONSTRUCTION_PANEL_OPEN
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/structure/particle_accelerator/proc/construction_changed(mob/living/user)
	user?.changeNext_move(CLICK_CD_MELEE)
	update_state()
	update_appearance()

/obj/structure/particle_accelerator/atom_deconstruct(disassembled = TRUE)
	new /obj/item/stack/sheet/iron(drop_location(), 5)

/obj/structure/particle_accelerator/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(master?.active)
		master.toggle_power()
		investigate_log("was moved whilst active; it [span_red("powered down")].", INVESTIGATE_ENGINE)

/obj/structure/particle_accelerator/update_icon_state()
	switch(construction_state)
		if(PA_CONSTRUCTION_UNSECURED, PA_CONSTRUCTION_UNWIRED)
			icon_state = "[reference]"
		if(PA_CONSTRUCTION_PANEL_OPEN)
			icon_state = "[reference]w"
		if(PA_CONSTRUCTION_COMPLETE)
			if(powered)
				icon_state = "[reference]p[strength]"
			else
				icon_state = "[reference]c"
	return ..()

/obj/structure/particle_accelerator/proc/update_state()
	master?.update_state()

/obj/structure/particle_accelerator/proc/connect_master(obj/machinery/particle_accelerator/control_box/new_master)
	if(new_master.dir != dir)
		return FALSE
	master = new_master
	return TRUE

///////////
// PARTS //
///////////

/obj/structure/particle_accelerator/end_cap
	name = "Alpha Particle Generation Array"
	desc = "This is where Alpha particles are generated from \[REDACTED\]."
	icon_state = "end_cap"
	reference = "end_cap"

/obj/structure/particle_accelerator/power_box
	name = "Particle Focusing EM Lens"
	desc = "This uses electromagnetic waves to focus the Alpha particles."
	icon_state = "power_box"
	reference = "power_box"

/obj/structure/particle_accelerator/fuel_chamber
	name = "EM Acceleration Chamber"
	desc = "This is where the Alpha particles are accelerated to <b><i>radical speeds</i></b>."
	icon_state = "fuel_chamber"
	reference = "fuel_chamber"

/obj/structure/particle_accelerator/particle_emitter
	name = "EM Containment Grid"
	desc = "This launches the Alpha particles, might not want to stand near this end."
	icon_state = "none"
	abstract_type = /obj/structure/particle_accelerator/particle_emitter
	var/fire_delay = 5 SECONDS
	var/last_shot = 0

/obj/structure/particle_accelerator/particle_emitter/center
	icon_state = "emitter_center"
	reference = "emitter_center"

/obj/structure/particle_accelerator/particle_emitter/left
	icon_state = "emitter_left"
	reference = "emitter_left"

/obj/structure/particle_accelerator/particle_emitter/right
	icon_state = "emitter_right"
	reference = "emitter_right"

/obj/structure/particle_accelerator/particle_emitter/proc/set_delay(delay)
	if(delay < 0)
		return FALSE
	fire_delay = delay
	return TRUE

/obj/structure/particle_accelerator/particle_emitter/proc/emit_particle(strength = 0)
	if((last_shot + fire_delay) > world.time)
		return FALSE
	last_shot = world.time
	var/particle_type
	switch(strength)
		if(0)
			particle_type = /obj/projectile/energy/accelerated_particle/weak
		if(1)
			particle_type = /obj/projectile/energy/accelerated_particle
		if(2)
			particle_type = /obj/projectile/energy/accelerated_particle/strong
		else
			particle_type = /obj/projectile/energy/accelerated_particle/powerful
	var/obj/projectile/energy/accelerated_particle/particle = new particle_type(get_turf(src))
	particle.firer = src
	particle.fired_from = src
	particle.fire(dir2angle(dir))
	return TRUE

//////////////////
// CONTROL BOX //
//////////////////

/obj/machinery/particle_accelerator/control_box
	name = "Particle Accelerator Control Console"
	desc = "This controls the density of the particles."
	icon = 'modular_nova/modules/stormdrive/icons/particle_accelerator.dmi'
	icon_state = "control_box"
	anchored = FALSE
	density = TRUE
	use_power = NO_POWER_USE
	idle_power_usage = 500
	active_power_usage = 10000
	dir = NORTH
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND | INTERACT_ATOM_UI_INTERACT
	var/strength_upper_limit = 2
	var/interface_control = TRUE
	var/list/obj/structure/particle_accelerator/connected_parts = list()
	var/assembled = FALSE
	var/construction_state = PA_CONSTRUCTION_UNSECURED
	var/active = FALSE
	var/strength = 0

/obj/machinery/particle_accelerator/control_box/Initialize(mapload)
	. = ..()
	set_wires(new /datum/wires/particle_accelerator/control_box(src))

/obj/machinery/particle_accelerator/control_box/Destroy()
	if(active)
		toggle_power()
	for(var/obj/structure/particle_accelerator/part as anything in connected_parts)
		part.master = null
	connected_parts.Cut()
	return ..()

/obj/machinery/particle_accelerator/control_box/multitool_act(mob/living/user, obj/item/tool)
	if(construction_state != PA_CONSTRUCTION_PANEL_OPEN)
		return NONE
	wires.interact(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/particle_accelerator/control_box/proc/update_state()
	if(construction_state < PA_CONSTRUCTION_COMPLETE)
		update_use_power(NO_POWER_USE)
		assembled = FALSE
		active = FALSE
		for(var/obj/structure/particle_accelerator/part as anything in connected_parts)
			part.strength = null
			part.powered = FALSE
			part.update_appearance()
		connected_parts.Cut()
		SStgui.update_uis(src)
		return
	if(!part_scan())
		update_use_power(IDLE_POWER_USE)
		active = FALSE
		connected_parts.Cut()
		SStgui.update_uis(src)

/obj/machinery/particle_accelerator/control_box/update_icon_state()
	if(active)
		icon_state = "control_boxp1"
	else if(use_power)
		icon_state = assembled ? "control_boxp" : "ucontrol_boxp"
	else
		switch(construction_state)
			if(PA_CONSTRUCTION_UNSECURED, PA_CONSTRUCTION_UNWIRED)
				icon_state = "control_box"
			if(PA_CONSTRUCTION_PANEL_OPEN)
				icon_state = "control_boxw"
			else
				icon_state = "control_boxc"
	return ..()

/obj/machinery/particle_accelerator/control_box/proc/strength_change()
	for(var/obj/structure/particle_accelerator/part as anything in connected_parts)
		part.strength = strength
		part.update_appearance()

/obj/machinery/particle_accelerator/control_box/proc/add_strength(mob/user)
	if(!assembled || strength >= strength_upper_limit)
		return
	strength++
	strength_change()
	message_admins("PA Control Computer increased to [strength] by [user ? ADMIN_LOOKUPFLW(user) : "outside forces"] in [ADMIN_VERBOSEJMP(src)]")
	investigate_log("increased to [strength] by [user ? key_name(user) : "outside forces"] at [AREACOORD(src)]", INVESTIGATE_ENGINE)

/obj/machinery/particle_accelerator/control_box/proc/remove_strength(mob/user)
	if(!assembled || strength <= 0)
		return
	strength--
	strength_change()
	message_admins("PA Control Computer decreased to [strength] by [user ? ADMIN_LOOKUPFLW(user) : "outside forces"] in [ADMIN_VERBOSEJMP(src)]")
	investigate_log("decreased to [strength] by [user ? key_name(user) : "outside forces"] at [AREACOORD(src)]", INVESTIGATE_ENGINE)

/obj/machinery/particle_accelerator/control_box/power_change()
	. = ..()
	if(machine_stat & NOPOWER)
		if(active)
			toggle_power()
		update_use_power(NO_POWER_USE)
	else if(!machine_stat && construction_state == PA_CONSTRUCTION_COMPLETE)
		update_use_power(IDLE_POWER_USE)

/obj/machinery/particle_accelerator/control_box/process(seconds_per_tick)
	if(!active)
		return
	if(length(connected_parts) < 6) //a part is missing!
		investigate_log("lost a connected part; It powered down.", INVESTIGATE_ENGINE)
		toggle_power()
		update_appearance()
		return
	for(var/obj/structure/particle_accelerator/particle_emitter/emitter in connected_parts) //emit some particles
		emitter.emit_particle(strength)

/obj/machinery/particle_accelerator/control_box/proc/part_scan()
	var/ldir = turn(dir, -90)
	var/rdir = turn(dir, 90)
	var/odir = turn(dir, 180)
	var/turf/scan_turf = loc

	assembled = FALSE
	critical_machine = FALSE

	var/obj/structure/particle_accelerator/fuel_chamber/chamber = locate() in orange(1, src)
	if(!chamber)
		return FALSE

	setDir(chamber.dir)
	connected_parts.Cut()

	scan_turf = get_step(scan_turf, rdir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/fuel_chamber))
		return FALSE
	scan_turf = get_step(scan_turf, odir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/end_cap))
		return FALSE
	scan_turf = get_step(scan_turf, dir)
	scan_turf = get_step(scan_turf, dir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/power_box))
		return FALSE
	scan_turf = get_step(scan_turf, dir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/particle_emitter/center))
		return FALSE
	scan_turf = get_step(scan_turf, ldir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/particle_emitter/left))
		return FALSE
	scan_turf = get_step(scan_turf, rdir)
	scan_turf = get_step(scan_turf, rdir)
	if(!check_part(scan_turf, /obj/structure/particle_accelerator/particle_emitter/right))
		return FALSE

	assembled = TRUE
	critical_machine = TRUE //Only counts if the PA is actually assembled.
	return TRUE

/obj/machinery/particle_accelerator/control_box/proc/check_part(turf/scan_turf, part_type)
	var/obj/structure/particle_accelerator/part = locate(/obj/structure/particle_accelerator) in scan_turf
	if(istype(part, part_type) && (part.construction_state == PA_CONSTRUCTION_COMPLETE))
		if(part.connect_master(src))
			connected_parts += part
			return TRUE
	return FALSE

/obj/machinery/particle_accelerator/control_box/proc/toggle_power(mob/user)
	active = !active
	investigate_log("turned [active ? "ON" : "OFF"] by [user ? key_name(user) : "outside forces"] at [AREACOORD(src)]", INVESTIGATE_ENGINE)
	message_admins("PA Control Computer turned [active ? "ON" : "OFF"] by [user ? ADMIN_LOOKUPFLW(user) : "outside forces"] in [ADMIN_VERBOSEJMP(src)]")
	if(active)
		update_use_power(ACTIVE_POWER_USE)
		for(var/obj/structure/particle_accelerator/part as anything in connected_parts)
			part.strength = strength
			part.powered = TRUE
			part.update_appearance()
	else
		update_use_power(IDLE_POWER_USE)
		for(var/obj/structure/particle_accelerator/part as anything in connected_parts)
			part.strength = null
			part.powered = FALSE
			part.update_appearance()
	update_appearance()
	return TRUE

/obj/machinery/particle_accelerator/control_box/examine(mob/user)
	. = ..()
	switch(construction_state)
		if(PA_CONSTRUCTION_UNSECURED)
			. += span_notice("Looks like it's not attached to the flooring. It can be <b>wrenched</b> down.")
		if(PA_CONSTRUCTION_UNWIRED)
			. += span_notice("It is missing some <b>cables</b>.")
		if(PA_CONSTRUCTION_PANEL_OPEN)
			. += span_notice("The panel is open. It can be <b>screwed</b> shut, or its wiring accessed with a <b>multitool</b>.")

/obj/machinery/particle_accelerator/control_box/wrench_act(mob/living/user, obj/item/tool)
	switch(construction_state)
		if(PA_CONSTRUCTION_UNSECURED)
			if(isinspace())
				return ITEM_INTERACT_BLOCKING
			tool.play_tool_sound(src, 75)
			set_anchored(TRUE)
			user.visible_message(span_notice("[user] secures [src] to the floor."), span_notice("You secure the external bolts."))
			construction_state = PA_CONSTRUCTION_UNWIRED
		if(PA_CONSTRUCTION_UNWIRED)
			tool.play_tool_sound(src, 75)
			set_anchored(FALSE)
			user.visible_message(span_notice("[user] detaches [src] from the floor."), span_notice("You remove the external bolts."))
			construction_state = PA_CONSTRUCTION_UNSECURED
		else
			return NONE
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/particle_accelerator/control_box/wirecutter_act(mob/living/user, obj/item/tool)
	if(construction_state != PA_CONSTRUCTION_PANEL_OPEN)
		return NONE
	user.visible_message(span_notice("[user] removes some wires from [src]."), span_notice("You remove some wires."))
	construction_state = PA_CONSTRUCTION_UNWIRED
	new /obj/item/stack/cable_coil(drop_location(), 1)
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/particle_accelerator/control_box/screwdriver_act(mob/living/user, obj/item/tool)
	switch(construction_state)
		if(PA_CONSTRUCTION_PANEL_OPEN)
			user.visible_message(span_notice("[user] closes [src]'s access panel."), span_notice("You close the access panel."))
			construction_state = PA_CONSTRUCTION_COMPLETE
		if(PA_CONSTRUCTION_COMPLETE)
			user.visible_message(span_notice("[user] opens [src]'s access panel."), span_notice("You open the access panel."))
			construction_state = PA_CONSTRUCTION_PANEL_OPEN
		else
			return NONE
	tool.play_tool_sound(src, 50)
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/particle_accelerator/control_box/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(construction_state != PA_CONSTRUCTION_UNWIRED || !istype(tool, /obj/item/stack/cable_coil))
		return NONE
	var/obj/item/stack/cable_coil/coil = tool
	if(!coil.use(1))
		return ITEM_INTERACT_BLOCKING
	user.visible_message(span_notice("[user] adds wires to [src]."), span_notice("You add some wires."))
	construction_state = PA_CONSTRUCTION_PANEL_OPEN
	construction_changed(user)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/particle_accelerator/control_box/proc/construction_changed(mob/living/user)
	user?.changeNext_move(CLICK_CD_MELEE)
	if(construction_state == PA_CONSTRUCTION_COMPLETE && !(machine_stat & NOPOWER))
		update_use_power(IDLE_POWER_USE)
	update_state()
	update_appearance()
	SStgui.update_uis(src)

/obj/machinery/particle_accelerator/control_box/blob_act(obj/structure/blob/blob)
	if(prob(50))
		qdel(src)

/obj/machinery/particle_accelerator/control_box/interact(mob/user)
	if(construction_state == PA_CONSTRUCTION_PANEL_OPEN)
		wires.interact(user)
		return
	return ..()

/obj/machinery/particle_accelerator/control_box/proc/is_interactive(mob/user)
	if(!interface_control)
		to_chat(user, span_alert("ERROR: Request timed out. Check wire contacts."))
		return FALSE
	if(construction_state != PA_CONSTRUCTION_COMPLETE)
		return FALSE
	return TRUE

/obj/machinery/particle_accelerator/control_box/ui_status(mob/user, datum/ui_state/state)
	if(is_interactive(user))
		return ..()
	return UI_CLOSE

/obj/machinery/particle_accelerator/control_box/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ParticleAccelerator", name)
		ui.open()

/obj/machinery/particle_accelerator/control_box/ui_data(mob/user)
	var/list/data = list()
	data["assembled"] = assembled
	data["power"] = active
	data["strength"] = strength
	return data

/obj/machinery/particle_accelerator/control_box/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("power")
			if(wires.is_cut(WIRE_POWER))
				return
			toggle_power(user)
			. = TRUE
		if("scan")
			part_scan()
			. = TRUE
		if("add_strength")
			if(wires.is_cut(WIRE_STRENGTH))
				return
			add_strength(user)
			. = TRUE
		if("remove_strength")
			if(wires.is_cut(WIRE_STRENGTH))
				return
			remove_strength(user)
			. = TRUE
	if(.)
		update_appearance()

///////////
// WIRES //
///////////

/datum/wires/particle_accelerator/control_box
	holder_type = /obj/machinery/particle_accelerator/control_box
	proper_name = "Particle Accelerator"

/datum/wires/particle_accelerator/control_box/New(atom/holder)
	wires = list(
		WIRE_POWER,
		WIRE_STRENGTH,
		WIRE_LIMIT,
		WIRE_INTERFACE,
	)
	add_duds(2)
	return ..()

/datum/wires/particle_accelerator/control_box/interactable(mob/user)
	. = ..()
	if(!.)
		return FALSE
	var/obj/machinery/particle_accelerator/control_box/control_box = holder
	return control_box.construction_state == PA_CONSTRUCTION_PANEL_OPEN

/datum/wires/particle_accelerator/control_box/on_pulse(wire, mob/living/user)
	var/obj/machinery/particle_accelerator/control_box/control_box = holder
	switch(wire)
		if(WIRE_POWER)
			control_box.toggle_power(user)
		if(WIRE_STRENGTH)
			control_box.add_strength(user)
		if(WIRE_INTERFACE)
			control_box.interface_control = !control_box.interface_control
		if(WIRE_LIMIT)
			control_box.visible_message(span_notice("[icon2html(control_box, viewers(holder))]<b>[control_box]</b> makes a large whirring noise."))

/datum/wires/particle_accelerator/control_box/on_cut(wire, mend = FALSE, mob/living/source = null)
	var/obj/machinery/particle_accelerator/control_box/control_box = holder
	switch(wire)
		if(WIRE_POWER)
			if(control_box.active == !mend)
				control_box.toggle_power(source)
		if(WIRE_STRENGTH)
			for(var/i in 1 to 2)
				control_box.remove_strength(source)
		if(WIRE_INTERFACE)
			if(!mend)
				control_box.interface_control = FALSE
		if(WIRE_LIMIT)
			control_box.strength_upper_limit = (mend ? 2 : 3)
			if(control_box.strength_upper_limit < control_box.strength)
				control_box.remove_strength(source)

/datum/wires/particle_accelerator/control_box/emp_pulse() // to prevent singulo from pulsing wires
	return

//////////////
// FLATPACK //
//////////////

/**
 * Lays out an entire particle accelerator in the right shape, facing the direction you pick.
 *
 * The flatpack's own tile becomes the back of the accelerator (the end cap). The machine is 3 wide and 4 long,
 * and extends forward from there, in the direction the particles will fire. Shown here firing south:
 *
 *       |EC|      <- the flatpack's tile
 *     CC|FC|
 *       |PB|
 *     PE|PE|PE    <- particles fire out of this end
 *
 * The parts arrive loose. Each one still needs wrenching, 1 cable, and a screwdriver.
 */
/obj/item/particle_accelerator_flatpack
	name = "particle accelerator flatpack"
	desc = "A heavy box holding every part of a particle accelerator. Put it on the floor where the back of the accelerator should go, then use a multitool on it to unpack it."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "flatpack"
	density = TRUE
	w_class = WEIGHT_CLASS_HUGE
	throw_range = 2
	item_flags = SLOWS_WHILE_IN_HAND | IMMUTABLE_SLOW
	slowdown = 2.5
	drag_slowdown = 3.5

/obj/item/particle_accelerator_flatpack/examine(mob/user)
	. = ..()
	. += span_notice("Use a <b>multitool</b> on it while it's on the floor, and pick the direction the particles should fire.")
	. += span_notice("This tile becomes the <b>back</b> of the accelerator. It needs a clear area <b>3 tiles wide and 4 tiles long</b>, stretching away from here in the firing direction.")
	. += span_notice("The control console ends up on the right-hand side, when standing behind the accelerator looking in the firing direction.")

/obj/item/particle_accelerator_flatpack/multitool_act(mob/living/user, obj/item/tool)
	if(!isturf(loc))
		balloon_alert(user, "put it on the floor!")
		return ITEM_INTERACT_BLOCKING
	var/static/list/directions = list("North" = NORTH, "East" = EAST, "South" = SOUTH, "West" = WEST)
	var/choice = tgui_input_list(user, "Which way should the particles fire? This tile becomes the back of the accelerator, and it builds forward from here in that direction.", "Particle Accelerator", directions)
	if(!choice || QDELETED(src) || !isturf(loc) || !user.can_perform_action(src))
		return ITEM_INTERACT_BLOCKING
	var/fire_dir = directions[choice]
	var/list/layout = get_layout(fire_dir)
	if(!layout)
		balloon_alert(user, "not enough room!")
		to_chat(user, span_warning("The accelerator needs a clear area 3 tiles wide and 4 tiles long, starting at [src] and going [LOWER_TEXT(choice)]."))
		return ITEM_INTERACT_BLOCKING
	balloon_alert_to_viewers("unpacking...")
	if(!do_after(user, 5 SECONDS, target = src))
		return ITEM_INTERACT_BLOCKING
	layout = get_layout(fire_dir) // Recheck, things might have moved in the way.
	if(!layout)
		balloon_alert(user, "not enough room!")
		return ITEM_INTERACT_BLOCKING
	for(var/turf/part_turf as anything in layout)
		var/part_type = layout[part_turf]
		var/atom/movable/part = new part_type(part_turf)
		part.setDir(fire_dir)
		new /obj/effect/temp_visual/mook_dust(part_turf)
	playsound(src, 'sound/machines/terminal/terminal_eject.ogg', 70, TRUE)
	visible_message(span_notice("[src] unfolds into a particle accelerator, firing [LOWER_TEXT(choice)]."))
	to_chat(user, span_notice("Now <b>wrench</b> down every part, add <b>1 cable</b> to each, and close them with a <b>screwdriver</b>. Then use the control console."))
	user.log_message("unpacked a particle accelerator facing [LOWER_TEXT(choice)].", LOG_GAME)
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/**
 * Works out where every part goes for a given firing direction.
 * Returns a list of turf -> part type, or null if any of those turfs are blocked.
 * This mirrors /obj/machinery/particle_accelerator/control_box/proc/part_scan().
 */
/obj/item/particle_accelerator_flatpack/proc/get_layout(fire_dir)
	var/left_dir = turn(fire_dir, -90)
	var/right_dir = turn(fire_dir, 90)
	var/turf/end_cap = get_turf(src)
	var/turf/fuel_chamber = get_step(end_cap, fire_dir)
	var/turf/power_box = get_step(fuel_chamber, fire_dir)
	var/turf/center_emitter = get_step(power_box, fire_dir)
	var/list/layout = list()
	layout[end_cap] = /obj/structure/particle_accelerator/end_cap
	layout[fuel_chamber] = /obj/structure/particle_accelerator/fuel_chamber
	layout[get_step(fuel_chamber, left_dir)] = /obj/machinery/particle_accelerator/control_box
	layout[power_box] = /obj/structure/particle_accelerator/power_box
	layout[center_emitter] = /obj/structure/particle_accelerator/particle_emitter/center
	layout[get_step(center_emitter, left_dir)] = /obj/structure/particle_accelerator/particle_emitter/left
	layout[get_step(center_emitter, right_dir)] = /obj/structure/particle_accelerator/particle_emitter/right
	for(var/turf/part_turf as anything in layout)
		if(isnull(part_turf) || !isopenturf(part_turf) || isspaceturf(part_turf))
			return null
		if(part_turf.is_blocked_turf(exclude_mobs = TRUE, source_atom = src))
			return null
		if(locate(/obj/structure/particle_accelerator) in part_turf)
			return null
		if(locate(/obj/machinery/particle_accelerator) in part_turf)
			return null
	if(length(layout) != 7) // A null turf would collapse into one key
		return null
	return layout

/datum/design/particle_accelerator_flatpack
	name = "Particle Accelerator Flatpack"
	desc = "Every part of a particle accelerator, packed up. Unpack it with a multitool to lay the accelerator out in the right shape."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 15,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 5,
		/datum/material/gold = SHEET_MATERIAL_AMOUNT * 2,
		/datum/material/uranium = SHEET_MATERIAL_AMOUNT * 2,
	)
	construction_time = 10 SECONDS
	build_path = /obj/item/particle_accelerator_flatpack
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_ENGINEERING,
	)
	departmental_flags = DEPARTMENT_BITFLAG_ENGINEERING

///////////////
// PARTICLES //
///////////////

/obj/projectile/energy/accelerated_particle
	name = "Accelerated Particles"
	icon = 'modular_nova/modules/stormdrive/icons/particle_accelerator.dmi'
	icon_state = "particle"
	range = 10
	speed = 1
	damage = 0
	damage_type = TOX
	armor_flag = ENERGY
	// Hits (and keeps going through) mobs and machines, like the stormdrive. Phases through everything else.
	// LETPASSCLICKS has to be kept out of the phasing flags: all machinery has it in pass_flags_self,
	// and phasing is checked before piercing, so with it in there particles ghosted straight through the reactor.
	projectile_piercing = PASSMOB | PASSMACHINE | LETPASSCLICKS
	projectile_phasing = (ALL & ~(PASSMOB | PASSBLOB | PASSMACHINE | LETPASSCLICKS))
	suppressed = SUPPRESSED_VERY //we don't want every machine that gets hit to spam chat
	hitsound = null
	/// How much heat this particle dumps into a stormdrive.
	var/energy = 10

/obj/projectile/energy/accelerated_particle/singularity_pull(atom/singularity, current_size)
	return

/obj/projectile/energy/accelerated_particle/on_hit(atom/target, blocked = 0, pierce_hit)
	if(ishuman(target))
		SSradiation.irradiate(target)
	return ..()

/obj/projectile/energy/accelerated_particle/weak
	range = 8
	energy = 5

/obj/projectile/energy/accelerated_particle/strong
	range = 15
	energy = 15

/obj/projectile/energy/accelerated_particle/powerful
	range = 20
	energy = 50
