## AI CentCom (Claude)

Module ID: CLAUDE_CENTCOM

### Description:

Lets Claude answer messages sent to CentCom from a communications console, in character, using information about the round (station, shift time, security level, shuttle, crew manifest, and earlier CentCom messages this shift).

It is OFF at the start of every round. An admin turns it on or off with the "AI CentCom" button on the Helpful tab of the Secrets panel. Admins still see every CentCom message and every AI reply, and can still answer by hand.

Config (put in `config/nova/config_nova.txt`):

```
CLAUDE_CENTCOM_API_KEY sk-ant-...
CLAUDE_CENTCOM_MODEL claude-haiku-5-5
CLAUDE_CENTCOM_MAX_TOKENS 300
CLAUDE_CENTCOM_MAX_PER_ROUND 20
CLAUDE_CENTCOM_REPLY_DELAY 15
```

Only the API key is required. The others show their defaults.

### TG Proc/File Changes:

- `code/modules/admin/verbs/pray.dm`: `/proc/message_centcom` calls `claude_centcom_handle()`
- `tgui/packages/tgui/interfaces/Secrets.jsx`: `HelpfulTab` placeholder notice replaced with the toggle button

### Modular Overrides:

- `modular_nova/modules/claude_centcom/code/secrets_toggle.dm`: `/datum/secrets_menu/ui_data`, `/datum/secrets_menu/ui_act`

### Defines:

- N/A

### Included files that are not contained in this module:

- N/A

### Credits:

KevinGlitch, written with Claude
