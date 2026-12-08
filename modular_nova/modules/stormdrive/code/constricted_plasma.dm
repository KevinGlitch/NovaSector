// Constricted plasma: plasma that has been magnetically constricted into a more energetic state.
// It is the standard fuel of the stormdrive. Made by the magnetic constrictor.
//
// NOTE: Adding a gas requires GAS_TYPE_COUNT in code/__DEFINES/atmospherics/atmos_core.dm to be bumped by one.
// That is the only way to add a gas without meta_gas_list() asserting at roundstart.

/datum/gas/constricted_plasma
	id = GAS_CONSTRICTED_PLASMA
	specific_heat = 250
	name = "Constricted Plasma"
	gas_overlay = "plasma"
	moles_visible = MOLES_GAS_VISIBLE
	rarity = 40
	// Not exportable on purpose: constrictors make it 1:1 from plasma, so selling it would just be a plasma price exploit.
	cargo_flags = GAS_DANGEROUS
	desc = "Plasma that has been magnetically constricted into a highly energetic state. The fuel nuclear storm drives run off of. Burns just like regular plasma."
	primary_color = "#aa18c7"

/// Register the canister so it shows up in the canister relabel menu. Done at runtime so we don't have to edit the global list.
/datum/controller/subsystem/air/Initialize()
	. = ..()
	GLOB.gas_id_to_canister[GAS_CONSTRICTED_PLASMA] = /obj/machinery/portable_atmospherics/canister/constricted_plasma

/obj/machinery/portable_atmospherics/canister/constricted_plasma
	name = "\improper Constricted plasma canister"
	desc = "Highly volatile plasma which has been magnetically constricted. The fuel which nuclear storm drives run off of."
	gas_type = /datum/gas/constricted_plasma
	// Borrow the plasma canister's map preview, the runtime sprite comes from the greyscale config.
	icon_state = "/obj/machinery/portable_atmospherics/canister/plasma"
	post_init_icon_state = ""
	greyscale_config = /datum/greyscale_config/canister/hazard
	greyscale_colors = "#aa18c7#000000"

/obj/machinery/atmospherics/components/trinary/filter/atmos/constricted_plasma
	name = "constricted plasma filter"
	filter_type = list(/datum/gas/constricted_plasma)

/obj/machinery/atmospherics/components/trinary/filter/atmos/flipped/constricted_plasma
	name = "constricted plasma filter"
	filter_type = list(/datum/gas/constricted_plasma)

/**
 * Constricted plasma combustion
 *
 * Behaves exactly like a plasma fire, just consuming constricted plasma instead.
 */
/datum/gas_reaction/standard/constricted_plasmafire
	priority_group = PRIORITY_FIRE
	name = "Constricted Plasma Combustion"
	id = "constricted_plasmafire"
	expands_hotspot = TRUE
	desc = "Combustion of Oxygen and Constricted Plasma. Produces Carbon Dioxide and Water Vapor, \
		and potentially even Tritium if the mixture is rich enough in Constricted Plasma."

/datum/gas_reaction/standard/constricted_plasmafire/init_reqs()
	requirements = list(
		/datum/gas/constricted_plasma = MINIMUM_MOLE_COUNT,
		/datum/gas/oxygen = MINIMUM_MOLE_COUNT,
		"MIN_TEMP" = PLASMA_MINIMUM_BURN_TEMPERATURE,
	)

/datum/gas_reaction/standard/constricted_plasmafire/init_factors()
	factor = list(
		/datum/gas/oxygen = "Oxygen consumption is determined by the temperature, ranging from [OXYGEN_BURN_RATIO_BASE] moles per mole of constricted plasma consumed at [PLASMA_MINIMUM_BURN_TEMPERATURE]K to [OXYGEN_BURN_RATIO_BASE-1] moles per mole of constricted plasma consumed at [PLASMA_UPPER_TEMPERATURE]K. Higher oxygen concentration up to [PLASMA_OXYGEN_FULLBURN] times the constricted plasma increases the speed of consumption.",
		/datum/gas/constricted_plasma = "Burns exactly like plasma, scaling with the difference between the temperature and [PLASMA_MINIMUM_BURN_TEMPERATURE]K.",
		/datum/gas/tritium = "Tritium is formed at 1 mole per mole of constricted plasma consumed if there are at least [SUPER_SATURATION_THRESHOLD] times more oxygen than constricted plasma.",
		/datum/gas/water_vapor = "Water vapor is formed at 0.25 moles per mole of constricted plasma consumed if tritium isn't being formed.",
		/datum/gas/carbon_dioxide = "Carbon dioxide is formed at 0.75 moles per mole of constricted plasma consumed if tritium isn't being formed.",
		"Temperature" = "Minimum temperature of [PLASMA_MINIMUM_BURN_TEMPERATURE] kelvin to occur",
		"Energy" = "[FIRE_PLASMA_ENERGY_RELEASED] joules of energy is released per mol of constricted plasma consumed",
	)

/datum/gas_reaction/standard/constricted_plasmafire/react(datum/gas_mixture/air, datum/holder)
	. = NO_REACTION
	var/temperature = air.temperature
	var/temperature_scale = 0
	if(temperature > PLASMA_UPPER_TEMPERATURE)
		temperature_scale = 1
	else
		temperature_scale = (temperature - PLASMA_MINIMUM_BURN_TEMPERATURE) / (PLASMA_UPPER_TEMPERATURE - PLASMA_MINIMUM_BURN_TEMPERATURE)
		if(temperature_scale <= 0)
			return

	var/oxygen_burn_ratio = OXYGEN_BURN_RATIO_BASE - temperature_scale
	var/plasma_burn_rate = 0
	var/super_saturation = FALSE
	var/list/cached_moles = air.moles
	var/oxygen_moles = cached_moles[/datum/gas/oxygen] || 0
	var/plasma_moles = cached_moles[/datum/gas/constricted_plasma] || 0
	if(!plasma_moles)
		return
	switch(oxygen_moles / plasma_moles)
		if(SUPER_SATURATION_THRESHOLD to INFINITY)
			plasma_burn_rate = (plasma_moles / PLASMA_BURN_RATE_DELTA) * temperature_scale
			super_saturation = TRUE
		if(PLASMA_OXYGEN_FULLBURN to SUPER_SATURATION_THRESHOLD)
			plasma_burn_rate = (plasma_moles / PLASMA_BURN_RATE_DELTA) * temperature_scale
		else
			plasma_burn_rate = ((oxygen_moles / PLASMA_OXYGEN_FULLBURN) / PLASMA_BURN_RATE_DELTA) * temperature_scale

	if(plasma_burn_rate < MINIMUM_HEAT_CAPACITY)
		return

	var/old_heat_capacity = air.heat_capacity()
	plasma_burn_rate = min(plasma_burn_rate, plasma_moles, oxygen_moles * INVERSE(oxygen_burn_ratio))
	cached_moles[/datum/gas/constricted_plasma] = QUANTIZE(plasma_moles - plasma_burn_rate)
	cached_moles[/datum/gas/oxygen] = QUANTIZE(oxygen_moles - (plasma_burn_rate * oxygen_burn_ratio))
	if(super_saturation)
		cached_moles[/datum/gas/tritium] += plasma_burn_rate
	else
		cached_moles[/datum/gas/carbon_dioxide] += plasma_burn_rate * 0.75
		cached_moles[/datum/gas/water_vapor] += plasma_burn_rate * 0.25

	air.reaction_results[type] = plasma_burn_rate * (1 + oxygen_burn_ratio)
	var/energy_released = FIRE_PLASMA_ENERGY_RELEASED * plasma_burn_rate
	var/new_heat_capacity = air.heat_capacity()
	if(new_heat_capacity > MINIMUM_HEAT_CAPACITY)
		air.temperature = (temperature * old_heat_capacity + energy_released) / new_heat_capacity

	var/turf/open/location = holder
	if(istype(location))
		temperature = air.temperature
		if(temperature > FIRE_MINIMUM_TEMPERATURE_TO_EXIST)
			location.hotspot_expose(temperature, CELL_VOLUME)

	. |= REACTING | VOLATILE_REACTION

/// The supermatter treats constricted plasma exactly like regular plasma.
/datum/sm_gas/constricted_plasma
	gas_path = /datum/gas/constricted_plasma
	heat_modifier = 14
	power_transmission = 0.4
	heat_power_generation = 1
