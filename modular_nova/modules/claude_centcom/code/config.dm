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
	default = 1500
	min_val = 50
	max_val = 8000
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

/// Turns off the model's hidden "thinking" step, which otherwise eats into max_tokens.
/// On by default. Set CLAUDE_CENTCOM_DISABLE_THINKING 0 for models that refuse it.
/datum/config_entry/flag/claude_centcom_disable_thinking
	default = TRUE
	protection = CONFIG_ENTRY_LOCKED

/// Lets Claude send command reports and change the alert level (never to Gamma). On by default.
/// Set CLAUDE_CENTCOM_ALLOW_ACTIONS 0 to make it reply only.
/datum/config_entry/flag/claude_centcom_allow_actions
	default = TRUE
	protection = CONFIG_ENTRY_LOCKED
