/////// STORMDRIVE ANOMALIES ///////
// Spawned by an unstable stormdrive, and by meltdowns at /obj/effect/landmark/nuclear_waste_spawner locations.

/// Spawns a random stormdrive anomaly at the given location. 40% surge, 40% sheer, 20% squall.
/proc/spawn_stormdrive_anomaly(atom/location)
	var/turf/spawn_turf = get_turf(location)
	if(!spawn_turf)
		return
	var/anomaly_type
	switch(rand(1, 10))
		if(1 to 4)
			anomaly_type = /obj/effect/anomaly/stormdrive/surge
		if(5 to 8)
			anomaly_type = /obj/effect/anomaly/stormdrive/sheer
		else
			anomaly_type = /obj/effect/anomaly/stormdrive/squall
	return new anomaly_type(spawn_turf, rand(200 SECONDS, 500 SECONDS))

/obj/effect/anomaly/stormdrive
	name = "\improper Stormdrive Anomaly - PARENT"
	desc = "A mysterious anomaly, unknown in origin."
	icon = 'modular_nova/modules/stormdrive/icons/stormdrive_anomalies.dmi'
	abstract_type = /obj/effect/anomaly/stormdrive
	/// How far off the frequency readout on analyzers is.
	var/freq_shift = null
	/// How far off the code readout on analyzers is.
	var/code_shift = null

/obj/effect/anomaly/stormdrive/Initialize(mapload, new_lifespan, drops_core = TRUE)
	. = ..()
	freq_shift = rand(1, 10) / 10
	code_shift = rand(1, 10)
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/effect/anomaly/stormdrive/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	return

/// Not going to make this easy. Analyzers only get a fuzzy reading on stormdrive anomalies.
/obj/effect/anomaly/stormdrive/analyzer_act(mob/living/user, obj/item/analyzer/tool)
	if(isnull(anomaly_core))
		return ..()
	var/mem_address = rand(10000, 99999)
	if(prob(50))
		var/freq_1 = format_frequency(anomaly_core.frequency - freq_shift)
		var/freq_2 = format_frequency(anomaly_core.frequency + freq_shift)
		to_chat(user, span_notice("Analyzing... ERROR: Unable to #%##freq0x000[mem_address] [freq_1] - [freq_2]."))
	else
		var/code_1 = anomaly_core.code - code_shift
		var/code_2 = anomaly_core.code + code_shift
		to_chat(user, span_notice("Analyzing... ERROR: Unable to dete cod//^##e0x000[mem_address] [code_1] - [code_2]."))
	return ITEM_INTERACT_SUCCESS

/// Storm sheer: radiation and plasma.
/obj/effect/anomaly/stormdrive/sheer
	name = "storm sheer anomaly"
	icon_state = "sheer"

/obj/effect/anomaly/stormdrive/sheer/anomalyEffect(seconds_per_tick)
	..()
	if(prob(90))
		stormdrive_radiation_pulse(src, 100)
		return
	stormdrive_radiation_pulse(src, 500)
	var/turf/open/our_turf = get_turf(src)
	if(!istype(our_turf) || !our_turf.air)
		return
	var/datum/gas_mixture/env = our_turf.return_air()
	var/temperature = env.temperature + 25 //Not super spicy
	atmos_spawn_air("[GAS_PLASMA]=15;[TURF_TEMPERATURE(temperature)]")

/obj/effect/anomaly/stormdrive/sheer/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	stormdrive_radiation_pulse(src, 500)

/obj/effect/anomaly/stormdrive/sheer/Bump(atom/bumped_atom)
	. = ..()
	stormdrive_radiation_pulse(src, 500)

/obj/effect/anomaly/stormdrive/sheer/Bumped(atom/movable/bumped_atom)
	. = ..()
	stormdrive_radiation_pulse(src, 500)

/obj/effect/anomaly/stormdrive/sheer/detonate()
	stormdrive_radiation_pulse(src, 5000)
	atmos_spawn_air("[GAS_O2]=125;[GAS_PLASMA]=50;[GAS_CO2]=50;[TURF_TEMPERATURE(5000)]")
	explosion(src, light_impact_range = 1, flash_range = 18)
	new /obj/effect/particle_effect/sparks(loc)

/// Storm surge: EMPs and shocks.
/obj/effect/anomaly/stormdrive/surge
	name = "storm surge anomaly"
	icon_state = "surge"
	/// Can we shock somebody right now?
	var/canshock = FALSE
	/// How much damage our shocks do.
	var/shockdamage = 20

/obj/effect/anomaly/stormdrive/surge/anomalyEffect(seconds_per_tick)
	..()
	canshock = TRUE
	if(prob(90))
		empulse(src, 0, 3)
		for(var/mob/living/victim in range(0, src))
			mob_shock(victim)
	else
		empulse(src, 1, 5)
		explosion(src, flash_range = 10)
		for(var/mob/living/victim in range(2, src))
			mob_shock(victim)

/obj/effect/anomaly/stormdrive/surge/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	mob_shock(arrived)

/obj/effect/anomaly/stormdrive/surge/Bump(atom/bumped_atom)
	. = ..()
	mob_shock(bumped_atom)

/obj/effect/anomaly/stormdrive/surge/Bumped(atom/movable/bumped_atom)
	. = ..()
	mob_shock(bumped_atom)

/obj/effect/anomaly/stormdrive/surge/proc/mob_shock(mob/living/victim)
	if(!canshock || !istype(victim))
		return
	canshock = FALSE
	if(iscarbon(victim))
		victim.electrocute_act(shockdamage, name, flags = SHOCK_NOGLOVES)
		return
	victim.adjust_fire_loss(shockdamage)
	victim.visible_message(span_danger("[victim] was shocked by \the [name]!"), \
		span_userdanger("You feel a powerful shock coursing through your body!"), \
		span_hear("You hear a heavy electrical crack."))

/obj/effect/anomaly/stormdrive/surge/detonate()
	canshock = TRUE
	for(var/mob/living/victim in orange(5, src))
		canshock = TRUE
		mob_shock(victim)
	empulse(src, 5, 10)
	explosion(src, light_impact_range = 1, flash_range = 18)
	do_sparks(10, FALSE, src)

/// Storm squall: gravity and brute force.
/obj/effect/anomaly/stormdrive/squall
	name = "storm squall anomaly"
	icon_state = "squall"
	alpha = 65 //Not exactly easy to see

/obj/effect/anomaly/stormdrive/squall/anomalyEffect(seconds_per_tick)
	var/direction = pick(GLOB.alldirs)
	for(var/i in 1 to rand(2, 4)) //Appears to hop around, but actually passes through mobs
		step(src, direction)

	if(prob(90))
		var/turf/open/our_turf = get_turf(src)
		if(!istype(our_turf) || !our_turf.air)
			return
		var/datum/gas_mixture/env = our_turf.return_air()
		atmos_spawn_air("[GAS_O2]=5;[GAS_N2]=15;[TURF_TEMPERATURE(env.temperature)]") //Add a little extra oxygenated air
		return

	for(var/atom/movable/thing in orange(4, src)) //throw everything away
		if(isliving(thing))
			var/mob/living/victim = thing
			victim.Paralyze(2 SECONDS)
			victim.adjust_dizzy(5 SECONDS)
			victim.apply_damage(10)
			victim.throw_at(get_edge_target_turf(victim, get_dir(src, get_step_away(victim, src))), 4, 2)
			continue
		if(!QDELETED(thing) && isobj(thing) && !thing.anchored)
			thing.throw_at(get_edge_target_turf(thing, get_dir(src, get_step_away(thing, src))), 4, 2)

/obj/effect/anomaly/stormdrive/squall/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	polarise(arrived)

/obj/effect/anomaly/stormdrive/squall/Bump(atom/bumped_atom)
	. = ..()
	polarise(bumped_atom)

/obj/effect/anomaly/stormdrive/squall/Bumped(atom/movable/bumped_atom)
	. = ..()
	polarise(bumped_atom)

/obj/effect/anomaly/stormdrive/squall/proc/polarise(mob/living/victim)
	if(!istype(victim))
		return
	victim.adjust_dizzy(10 SECONDS)
	victim.adjust_jitter(5 SECONDS)
	victim.adjust_disgust(20)
	victim.visible_message(span_danger("The space around [victim] begins to shimmer!"), \
		span_userdanger("Your head swims as space appears to bend around you!"), \
		span_hear("You feel space shift slightly in your vicinity."))
	addtimer(CALLBACK(src, PROC_REF(equalise), victim), 5 SECONDS)

/obj/effect/anomaly/stormdrive/squall/proc/equalise(mob/living/victim)
	if(QDELETED(victim))
		return
	var/list/throwlist = orange(6, victim)
	for(var/obj/thing in throwlist)
		if(!QDELETED(thing) && !thing.anchored)
			thing.throw_at(victim, 6, 3)
	for(var/mob/living/bystander in throwlist)
		if(!bystander.mob_negates_gravity())
			bystander.throw_at(victim, 6, 3)

	if(!iscarbon(victim))
		victim.apply_damage(20)
		return
	var/mob/living/carbon/carbon_victim = victim
	var/list/parts = list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
	for(var/attempt in 1 to 2)
		var/obj/item/bodypart/affecting = carbon_victim.get_bodypart(pick_n_take(parts))
		if(affecting)
			affecting.dismember(BRUTE)
			return
	carbon_victim.apply_damage(20) //Probably already dying

/obj/effect/anomaly/stormdrive/squall/detonate()
	for(var/atom/movable/thing in orange(6, src))
		if(QDELETED(thing))
			continue
		if(isliving(thing))
			var/mob/living/victim = thing
			victim.Paralyze(4 SECONDS)
			victim.adjust_dizzy(10 SECONDS)
			victim.apply_damage(20)
			victim.throw_at(get_edge_target_turf(victim, get_dir(src, get_step_away(victim, src))), 6, 5)
		else if(isobj(thing) && !thing.anchored)
			thing.throw_at(get_edge_target_turf(thing, get_dir(src, get_step_away(thing, src))), 6, 5)

	var/turf/open/our_turf = get_turf(src)
	if(!istype(our_turf) || !our_turf.air)
		return
	var/datum/gas_mixture/env = our_turf.return_air()
	atmos_spawn_air("[GAS_O2]=200;[GAS_N2]=200;[TURF_TEMPERATURE(env.temperature)]") //Hope there is nothing flammable in here
