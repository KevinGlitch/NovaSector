// Plutonium sludge left behind by a stormdrive meltdown, and the landmarks that decide where it lands.

/obj/effect/decal/nuclear_waste
	name = "plutonium sludge"
	desc = "A writhing pool of heavily irradiated, spent reactor fuel. You probably shouldn't step through this..."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_parts.dmi'
	icon_state = "nuclearwaste"
	alpha = 150
	light_color = LIGHT_COLOR_CYAN
	color = "#ff9eff"

/obj/effect/decal/nuclear_waste/Initialize(mapload)
	. = ..()
	set_light(3)
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/effect/decal/nuclear_waste/ex_act(severity, target)
	if(severity < EXPLODE_DEVASTATE)
		return FALSE
	qdel(src)
	return TRUE

/obj/effect/decal/nuclear_waste/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	if(!isliving(arrived))
		return
	var/mob/living/walker = arrived
	playsound(loc, 'sound/effects/footstep/gib_step.ogg', HAS_TRAIT(walker, TRAIT_LIGHT_STEP) ? 20 : 50, TRUE)
	radiation_pulse(src, max_range = 1, threshold = RAD_LIGHT_INSULATION, chance = 50)

/obj/effect/decal/nuclear_waste/shovel_act(mob/living/user, obj/item/tool)
	// The careful clearing of sludge should not give off as much radiation as casually running through it.
	radiation_pulse(src, max_range = 1, threshold = RAD_LIGHT_INSULATION, chance = 20)
	to_chat(user, span_notice("You start to clear [src]..."))
	if(!tool.use_tool(src, user, 5 SECONDS, volume = 100))
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("You clear [src]."))
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/// The one that actually keeps irradiating its surroundings, so every bit of sludge doesn't have to process.
/obj/effect/decal/nuclear_waste/epicenter
	name = "dense nuclear sludge"

/obj/effect/decal/nuclear_waste/epicenter/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/radioactive_emitter, \
		cooldown_time = 3 SECONDS, \
		range = 3, \
		threshold = RAD_MEDIUM_INSULATION, \
	)

#define PLUTONIUM_SLUDGE_RANGE 5
#define PLUTONIUM_SLUDGE_RANGE_STRONG 10
#define PLUTONIUM_SLUDGE_RANGE_WEAK 3
#define PLUTONIUM_SLUDGE_CHANCE 35

/// Map these around the ship/station. When a stormdrive melts down, every spawner on the same z-level stack spews sludge.
/obj/effect/landmark/nuclear_waste_spawner
	name = "nuclear waste spawner"
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_landmarks.dmi'
	icon_state = "nuclear"
	/// Tile radius to spawn goop in.
	var/range = PLUTONIUM_SLUDGE_RANGE
	/// Whether or not the center turf should get a (radioactive) epicenter puddle.
	var/center_sludge = TRUE
	/// Objects that sludge won't spawn on top of.
	var/static/list/avoid_objs = typecacheof(list(
		/obj/structure/stairs,
		/obj/structure/ladder,
		/obj/effect/decal/nuclear_waste,
		/obj/structure/girder,
		/obj/structure/grille,
		/obj/machinery/gateway,
		/obj/machinery/gravity_generator,
	))

/obj/effect/landmark/nuclear_waste_spawner/proc/fire()
	playsound(loc, 'sound/effects/footstep/gib_step.ogg', 100)
	if(center_sludge)
		place_sludge(get_turf(src), TRUE)
	for(var/turf/open/floor in orange(range, get_turf(src)))
		place_sludge(floor, FALSE)
	qdel(src)

/// Tries to place plutonium sludge on `floor`. Returns TRUE if the turf has been processed, FALSE otherwise.
/obj/effect/landmark/nuclear_waste_spawner/proc/place_sludge(turf/open/floor, epicenter = FALSE)
	if(!istype(floor))
		return FALSE
	if(epicenter)
		for(var/obj/effect/decal/nuclear_waste/waste in floor) //Replace nuclear waste with the stronger version
			qdel(waste)
		new /obj/effect/decal/nuclear_waste/epicenter(floor)
		return TRUE
	if(!prob(PLUTONIUM_SLUDGE_CHANCE)) //Scatter the sludge, don't smear it everywhere
		return TRUE
	for(var/obj/thing in floor)
		if(avoid_objs[thing.type])
			return TRUE
		if(istype(thing, /obj/structure/window))
			var/obj/structure/window/window = thing
			if(window.fulltile)
				return TRUE
	new /obj/effect/decal/nuclear_waste(floor)
	return TRUE

/obj/effect/landmark/nuclear_waste_spawner/strong
	icon_state = "nuclear_strong"
	range = PLUTONIUM_SLUDGE_RANGE_STRONG

/obj/effect/landmark/nuclear_waste_spawner/weak
	icon_state = "nuclear_weak"
	range = PLUTONIUM_SLUDGE_RANGE_WEAK
	center_sludge = FALSE

#undef PLUTONIUM_SLUDGE_RANGE
#undef PLUTONIUM_SLUDGE_RANGE_STRONG
#undef PLUTONIUM_SLUDGE_RANGE_WEAK
#undef PLUTONIUM_SLUDGE_CHANCE
