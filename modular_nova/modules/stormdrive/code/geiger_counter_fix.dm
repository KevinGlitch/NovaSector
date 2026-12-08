// Fix for the base Geiger counter, which refused to scan anyone who was already irradiated.
//
// /obj/item/geiger_counter/ranged_interact_with_atom() checks SSradiation.can_irradiate_basic(), and that returns
// FALSE for anyone with TRAIT_IRRADIATED (it's meant to stop people being irradiated twice). So the one person you
// actually need to scan - the irradiated one - got silently ignored. This applies to every radiation source, not
// just the particle accelerator.
//
// Done as a modular override so no NovaSector file has to change. Delete this file if upstream ever fixes it.
/obj/item/geiger_counter/ranged_interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!isitem(interacting_with) && !ishuman(interacting_with))
		return NONE

	user.visible_message(span_notice("[user] scans [interacting_with] with [src]."), span_notice("You scan [interacting_with]'s radiation levels with [src]..."))
	addtimer(CALLBACK(src, PROC_REF(scan), interacting_with, user), 2 SECONDS, TIMER_UNIQUE) // Let's not have spamming GetAllContents
	return ITEM_INTERACT_SUCCESS
