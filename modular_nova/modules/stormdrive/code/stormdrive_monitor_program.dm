/////// MOD COMP MONITORING PROGRAM ///////

/datum/computer_file/program/stormdrive_monitor
	filename = "stormdrivemonitor"
	filedesc = "Storm Drive Monitoring"
	downloader_category = PROGRAM_CATEGORY_ENGINEERING
	ui_header = "smmon_0.gif"
	program_open_overlay = "smmon_0"
	extended_desc = "This program connects to specially calibrated sensors to provide information on the status of the storm drive."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	download_access = list(ACCESS_CONSTRUCTION)
	size = 2
	tgui_id = "NtosStormdriveMonitor"
	program_icon = "atom"
	/// Our reactor.
	var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/reactor

/datum/computer_file/program/stormdrive_monitor/on_start(mob/living/user)
	. = ..()
	if(!reactor) //No reactor? Go find one then.
		var/list/candidates = get_reactors()
		if(length(candidates))
			set_reactor(candidates[1])

/datum/computer_file/program/stormdrive_monitor/kill_program(mob/user)
	set_reactor(null)
	return ..()

/// Returns every stormdrive reachable from the computer's z-level.
/datum/computer_file/program/stormdrive_monitor/proc/get_reactors()
	. = list()
	var/turf/user_turf = get_turf(computer.ui_host())
	if(!user_turf)
		return
	for(var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/binary/stormdrive_reactor))
		var/turf/reactor_turf = get_turf(candidate)
		if(reactor_turf && is_valid_z_level(user_turf, reactor_turf))
			. += candidate

/datum/computer_file/program/stormdrive_monitor/proc/set_reactor(obj/machinery/atmospherics/components/binary/stormdrive_reactor/new_reactor)
	if(reactor)
		UnregisterSignal(reactor, COMSIG_QDELETING)
	reactor = new_reactor
	if(reactor)
		RegisterSignal(reactor, COMSIG_QDELETING, PROC_REF(on_reactor_deleted))

/datum/computer_file/program/stormdrive_monitor/proc/on_reactor_deleted(datum/source)
	SIGNAL_HANDLER
	set_reactor(null)

/datum/computer_file/program/stormdrive_monitor/process_tick(seconds_per_tick)
	..()
	var/stage = 0
	if(reactor)
		switch(reactor.state)
			if(REACTOR_STATE_MAINTENANCE, REACTOR_STATE_IDLE)
				stage = 1
			if(REACTOR_STATE_RUNNING)
				if(reactor.heat > reactor.reactor_temperature_critical)
					stage = 5
				else if(reactor.heat > reactor.reactor_temperature_hot)
					stage = 4
				else if(reactor.heat > reactor.reactor_temperature_nominal)
					stage = 3
				else
					stage = 2
			if(REACTOR_STATE_MELTDOWN)
				stage = 6
	if(ui_header == "smmon_[stage].gif")
		return
	ui_header = "smmon_[stage].gif"
	program_open_overlay = "smmon_[stage]"
	if(istype(computer))
		computer.update_appearance()

/datum/computer_file/program/stormdrive_monitor/ui_data(mob/user)
	return stormdrive_ui_data(reactor)

/datum/computer_file/program/stormdrive_monitor/ui_act(action, params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	switch(action)
		if("swap_reactor")
			var/list/choices = list()
			for(var/obj/machinery/atmospherics/components/binary/stormdrive_reactor/candidate as anything in get_reactors())
				choices["[candidate.name] ([get_area_name(candidate, TRUE)])"] = candidate
			if(!length(choices))
				to_chat(ui.user, span_warning("No storm drives detected."))
				return TRUE
			var/choice = tgui_input_list(ui.user, "What stormdrive reactor do you wish to monitor?", filedesc, choices)
			if(choice && choices[choice])
				set_reactor(choices[choice])
			return TRUE
