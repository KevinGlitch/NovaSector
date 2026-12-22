## AI CentCom (Claude)

Module ID: CLAUDE_CENTCOM

### Description:

Lets Claude answer messages sent to CentCom, in character, using information about the round (station, shift time, security level, shuttle, crew manifest, and earlier CentCom messages this shift).

- Communications console messages to CentCom get a reply through the sender's headset.
- Faxes sent to CentCom get a stamped fax reply printed on the fax machine they came from.
- Messages to Exobytech Regional Command (the comms console's "messagethefeds" button, SolFed in the code) get a headset reply from Exobytech, with its own personality. Exobytech cannot be faxed.

Claude can also, when it decides it fits:

- send a command report to the whole station (announced and printed at the consoles, or classified and only printed), as CentCom or as Exobytech Regional Command,
- change the alert level, from a whitelist only: green, blue, red, delta, violet, orange, amber, plus epsilon (CentCom only) or federal (Exobytech only). Gamma is never allowed. The whitelist is checked again in code, not only in the prompt.

Every action is announced to admins and logged. Set `CLAUDE_CENTCOM_ALLOW_ACTIONS 0` to make it reply only.

Before a message is sent to Claude, admins get a warning with CANCEL and SEND NOW links (30 seconds by default), so they can answer it themselves instead.

If anything goes wrong (bad key, no credits, timeout, API down, unreadable response, a runtime error), the player gets nothing and admins get an "AI CentCom error" message with the details and a plain-words hint. Errors are also logged.

It is OFF at the start of every round. An admin turns it on or off with the "AI CentCom" button on the Helpful tab of the Secrets panel. Admins still see every CentCom message and every AI reply, and can still answer by hand.

Config (put in `config/nova/config_nova.txt`):

```
CLAUDE_CENTCOM_API_KEY sk-ant-...
CLAUDE_CENTCOM_MODEL claude-haiku-5-5
CLAUDE_CENTCOM_MAX_TOKENS 1500
CLAUDE_CENTCOM_MAX_PER_ROUND 20
CLAUDE_CENTCOM_ADMIN_WINDOW 30
CLAUDE_CENTCOM_DISABLE_THINKING 1
CLAUDE_CENTCOM_ALLOW_ACTIONS 1
```

Only the API key is required. The others show their defaults.

### TG Proc/File Changes:

- `code/modules/admin/verbs/pray.dm`: `/proc/message_centcom` calls `claude_centcom_handle()`
- `modular_nova/modules/goofsec/code/sol_fed.dm`: `finalizing_solfedmessage` calls `claude_centcom_handle_exobytech()`
- `code/modules/paperwork/fax.dm`: `/obj/machinery/fax/ui_act` (`send_special`) calls `claude_centcom_handle_fax()`
- `tgui/packages/tgui/interfaces/Secrets.jsx`: `HelpfulTab` placeholder notice replaced with the toggle button

### Modular Overrides:

- `modular_nova/modules/claude_centcom/code/secrets_toggle.dm`: `/datum/secrets_menu/ui_data`, `/datum/secrets_menu/ui_act`

### Defines:

- N/A

### Included files that are not contained in this module:

- N/A

### Credits:

KevinGlitch, written with Claude
