// CLAUDE_CENTCOM config entries. Put these in config/nova/config_nova.txt on the server.

/// Anthropic API key. Without it, the AI CentCom never answers, even when turned on.
/datum/config_entry/string/claude_centcom_api_key
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/// Which Claude model answers. A small model keeps usage low.
/datum/config_entry/string/claude_centcom_model
	default = "claude-haiku-5-5"
	protection = CONFIG_ENTRY_LOCKED

/// Longest reply, in tokens.
/datum/config_entry/number/claude_centcom_max_tokens
	default = 300
	min_val = 50
	max_val = 2000
	protection = CONFIG_ENTRY_LOCKED

/// Most AI replies per round. 0 means no limit.
/datum/config_entry/number/claude_centcom_max_per_round
	default = 20
	min_val = 0
	protection = CONFIG_ENTRY_LOCKED

/// Seconds admins get to CANCEL a message before it is sent to Claude. 0 sends right away.
/datum/config_entry/number/claude_centcom_admin_window
	default = 30
	min_val = 0
	max_val = 600
