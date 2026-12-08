# Stormdrive (ported from NSV13)

Module ID: STORMDRIVE

## Description

Ports NSV13's Class IV Nuclear Storm Drive to NovaSector, along with everything it needs to run:

- The reactor (`/obj/machinery/atmospherics/components/binary/stormdrive_reactor`, plus `/syndicate` and `/solgov` subtypes)
- The reactor control console (`/obj/machinery/computer/stormdrive_reactor_control`) and its circuit board
- The "Storm Drive Monitoring" NTOS app
- Control rods (normal, inferior, superior, plasma, depleted) and the replacement reactor core
- Constricted plasma: a new gas, its canister, filters, combustion reaction and supermatter behaviour
- The magnetic constrictor, which turns plasma into constricted plasma
- The particle accelerator, which no longer exists in NovaSector and is used to kick-start the drive
- Plutonium sludge and the `nuclear_waste_spawner` landmarks
- The three stormdrive anomalies (surge, sheer, squall)
- Research nodes, cargo crates and an SOP book

## Gas changes from NSV13

| NSV13 | Here |
| --- | --- |
| Steam | Water Vapor |
| Nitryl and Stimulum | Nitrium, which gets the effects of both |
| Nucleium | Removed. The drive now exhausts hot carbon dioxide (`waste_gas`, can be var-edited) |
| BZ | Lowers radiation instead of raising it, matching the NSV13 wiki |
| CO2 | Also slows the running reaction, matching the NSV13 wiki |

Nucleium used to punish a clogged waste line. That is now handled directly: if the waste line passes 4500 kPa, exhaust backs up into the fuel line, stability drops every cycle and Engineering gets a radio warning.

## Other changes

- Reactor pit relining uses 25 plasteel instead of duranium (NovaSector has no duranium).
- Nitrous oxide, hyper-noblium and pluoxium now actually reduce control rod wear. In NSV13 the maths made them increase it.
- A meltdown can happen more than once per round (NSV13 never reset the warning state after a refit).
- The ship-wide overmap alarms play to everyone on the reactor's z-level (or the whole station).
- Crew objectives, FTL fuel and the NSV13 ambience changes were dropped, as NovaSector doesn't have them.

## TG/Nova files changed

- `tgstation.dme`: include lines for this module.
- `code/__DEFINES/atmospherics/atmos_core.dm`: `GAS_TYPE_COUNT` bumped from 21 to 22 for constricted plasma. The game asserts on this at roundstart, so it can't be done modularly.
- `tgui/packages/tgui/constants.ts`: a label and colour for constricted plasma, so gas filter buttons don't read "None". Cosmetic only.

New TGUI interfaces (new files, nothing overwritten): `StormdriveConsole.tsx`, `StormdriveControlRods.tsx`, `NtosStormdriveMonitor.tsx`. The particle accelerator uses NovaSector's existing `ParticleAccelerator.jsx`.

## Mapping

See the comment at the top of `code/stormdrive_reactor.dm`. In short: the reactor's input is on the side opposite the direction it faces (east by default), and the output is on the side it faces. Give the reactor and the console the same `reactor_id` to link them at roundstart, or link them in game by using a multitool on the reactor and then on the console.

## Credits

- NSV13 contributors for the original stormdrive, art and sounds.
- /tg/station for the original particle accelerator code and art.
