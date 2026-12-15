// CLAUDE_CENTCOM - adds the on/off button to the admin Secrets panel.

/datum/secrets_menu/ui_data(mob/user)
	. = ..()
	.["claude_centcom_enabled"] = GLOB.claude_centcom_enabled

/datum/secrets_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action != "claude_centcom_toggle")
		return
	if(!check_rights(R_ADMIN))
		return
	GLOB.claude_centcom_enabled = !GLOB.claude_centcom_enabled
	message_admins("[key_name_admin(holder)] turned AI CentCom replies [GLOB.claude_centcom_enabled ? "ON" : "OFF"].")
	log_admin("[key_name(holder)] turned AI CentCom replies [GLOB.claude_centcom_enabled ? "ON" : "OFF"].")
	if(GLOB.claude_centcom_enabled && !CONFIG_GET(string/claude_centcom_api_key))
		to_chat(holder, span_warning("No CLAUDE_CENTCOM_API_KEY is set in the config, so nothing will be answered until one is added."), confidential = TRUE)
	return TRUE
