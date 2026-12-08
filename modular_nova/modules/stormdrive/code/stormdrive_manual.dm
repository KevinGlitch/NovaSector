/obj/item/book/manual/stormdrive
	name = "\improper Stormdrive Class IV SOP"
	icon_state = "bookEngineering2"
	starting_author = "CogWerk Engineering Reactor Design Department"
	starting_title = "Stormdrive Class IV SOP"
	starting_content = {"
<html><head><style>
h1 {font-size: 18px; margin: 15px 0px 5px;}
h2 {font-size: 15px; margin: 15px 0px 5px;}
li {margin: 2px 0px 2px 15px;}
ul {list-style: none; margin: 5px; padding: 0px;}
table {border-collapse: collapse;}
td, th {border: 1px solid #888; padding: 2px 4px;}
</style></head><body>
<h1>Class IV Nuclear Storm Drive - Standard Operating Procedure</h1>

<h2>0. Construction</h2>
<ul>
<li>Print a <b>Stormdrive Reactor</b> board, place it in an anchored machine frame, and add a reactor core (ordered from Cargo), 10 plasteel and 5 cable coil.</li>
<li>The fuel line connects to the side the reactor's back faces, and the waste line to the side it faces. Both use <b>pipe layer 3</b>, on the tiles directly beside the reactor. Examine the reactor to check its couplings.</li>
<li>To swap the fuel and waste sides, engage maintenance mode and use a wrench on the reactor.</li>
<li>Link the control console by using a multitool on the reactor, then on the console.</li>
</ul>

<h2>1. Startup</h2>
<ul>
<li>1. From the control console, engage <b>AZ-6 Maintenance Mode</b> and install five control rods into the reactor.</li>
<li>2. Disengage maintenance mode.</li>
<li>3. Run plasma through the magnetic constrictors (click them to turn them on) and into the fuel line. At least 20 moles of fuel are needed.</li>
<li>4. Set the rods to <b>AZ-4 Cold Start</b>.</li>
<li>5. Fire the particle accelerator at the reactor until it heats past 20&deg;C. The drive will glow an ominous blue once it starts.</li>
<li>6. Settle the rods into <b>AZ-3 Nominal Operation</b> and keep the fuel ratio above 25%.</li>
</ul>

<h2>2. Shutdown</h2>
<ul>
<li><b>AZ-5 SCRAM</b> fully inserts the control rods. Cut the fuel supply, or flood the fuel line with carbon dioxide or hyper-noblium.</li>
<li><b>AZ-7 Fuel Dump</b> pushes the contents of the fuel line out into the waste line.</li>
</ul>

<h2>3. Warnings</h2>
<ul>
<li>Do not let the waste line back up. Past 4500 kPa the exhaust flows back into the fuel line and the reaction destabilizes.</li>
<li>Overfilling the fuel line destabilizes the reaction.</li>
<li>Control rods wear out while inserted. Swap them in maintenance mode. Removing rods from a running drive is lethal without heat-proof gloves.</li>
<li>If the core passes its meltdown temperature, you have eighteen seconds to cool it down. After that, it melts down.</li>
<li>A melted down drive must be shoveled out, relined with 25 sheets of plasteel, welded, and fitted with a new reactor core from Cargo.</li>
</ul>

<h2>4. Gas reference</h2>
<table>
<tr><th>Gas</th><th>Role</th><th>Effect</th></tr>
<tr><td>Plasma</td><td>Low grade fuel</td><td>Slow reaction, less power, extra radiation.</td></tr>
<tr><td>Constricted Plasma</td><td>Standard fuel</td><td>Normal reaction speed and power.</td></tr>
<tr><td>Tritium</td><td>High grade fuel</td><td>Fast reaction and more power. Weakens the rods' cooling, produces a lot of radiation, but strengthens the core's heat tolerance.</td></tr>
<tr><td>Nitrogen</td><td>Moderator</td><td>Slows the reaction and improves rod cooling.</td></tr>
<tr><td>Oxygen</td><td>Booster</td><td>Increases power output.</td></tr>
<tr><td>Carbon Dioxide</td><td>Inhibitor</td><td>Slows the reaction, lowers power and improves rod cooling. Used to shut the drive down. It is also what the drive exhausts.</td></tr>
<tr><td>Nitrous Oxide</td><td>Stabilizer</td><td>Reduces rod wear and strengthens the core's heat tolerance.</td></tr>
<tr><td>Pluoxium</td><td>Efficiency</td><td>Increases power, reduces rod wear and strongly stabilizes the core.</td></tr>
<tr><td>Hyper-Noblium</td><td>Emergency inhibitor</td><td>Strongly slows the reaction and lowers power, while greatly improving cooling and reducing rod wear. Use it to shut down a runaway reaction.</td></tr>
<tr><td>Nitrium</td><td>Volatile booster</td><td>Greatly increases power, slightly improves rod cooling and lowers radiation, but weakens the core's heat tolerance.</td></tr>
<tr><td>BZ</td><td>???</td><td>Lowers radiation, but weakens the core's heat tolerance.</td></tr>
<tr><td>Water Vapor</td><td>Makeshift inhibitor</td><td>Slows the reaction. Can be used to shut down.</td></tr>
</table>
</body></html>
"}
