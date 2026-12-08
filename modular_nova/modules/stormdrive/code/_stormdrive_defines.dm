// Stormdrive module defines.
// Ported from NSV13's nsv13/code/modules/power/stormdrive.dm and adapted for NovaSector.
// These are module-wide on purpose (the reactor, console, monitor program and constrictor all share them).

/// Gas ID for constricted plasma, the stormdrive's standard fuel.
#define GAS_CONSTRICTED_PLASMA "constricted_plasma"

// Gas interaction coefficients.
/// Reaction rate (RoR) contributions.
#define STORMDRIVE_LOW_ROR 0.5
#define STORMDRIVE_NORMAL_ROR 1
#define STORMDRIVE_HIGH_ROR 1.5
#define STORMDRIVE_HINDER_ROR -0.5
#define STORMDRIVE_REALLY_HINDER_ROR -1

/// Input power modifier (IPM) contributions.
#define STORMDRIVE_LOW_IPM 0.5
#define STORMDRIVE_MEDIOCRE_IPM 0.85
#define STORMDRIVE_HIGH_IPM 1.25
#define STORMDRIVE_VERY_HIGH_IPM 2.5

/// Control rod cooling contributions.
#define STORMDRIVE_LOW_COOLING 0.75
#define STORMDRIVE_HIGH_COOLING 2.025
#define STORMDRIVE_VERY_HIGH_COOLING 4

/// Radiation output contributions.
#define STORMDRIVE_LOW_RADIATION 0.75
#define STORMDRIVE_HIGH_RADIATION 5
#define STORMDRIVE_VERY_HIGH_RADIATION 10

/// Temperature threshold reinforcement contributions.
#define STORMDRIVE_LOW_REINFORCEMENT 0.75
#define STORMDRIVE_HIGH_REINFORCEMENT 1.25
#define STORMDRIVE_VERY_HIGH_REINFORCEMENT 1.5

/// Control rod wear multipliers (lower = less wear).
#define STORMDRIVE_HIGH_DEG_PROTECTION 0.75
#define STORMDRIVE_VERY_HIGH_DEG_PROTECTION 0.5

// Reactor states.
#define REACTOR_STATE_MAINTENANCE 1
#define REACTOR_STATE_IDLE 2
#define REACTOR_STATE_RUNNING 3
#define REACTOR_STATE_MELTDOWN 4
#define REACTOR_STATE_REPAIR 5
#define REACTOR_STATE_REINFORCE 6
#define REACTOR_STATE_REFIT 7

// Warning states.
#define WARNING_STATE_NONE 0
#define WARNING_STATE_OVERHEAT 1
#define WARNING_STATE_MELTDOWN 2

/// How many control rods fit into one reactor.
#define STORMDRIVE_MAX_CONTROL_RODS 5

/// Maximum pressure (kPa) the reactor can push into its waste/dump line.
#define STORMDRIVE_MAX_OUTPUT_PRESSURE 4500

// Particle accelerator construction states.
#define PA_CONSTRUCTION_UNSECURED 0
#define PA_CONSTRUCTION_UNWIRED 1
#define PA_CONSTRUCTION_PANEL_OPEN 2
#define PA_CONSTRUCTION_COMPLETE 3
