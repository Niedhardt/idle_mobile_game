/// What miners dig in the mine. Each ore has its own depths, and the
/// blacksmith will make it into bars.
///
/// The order matters: ore N pairs with material N and its orb, so a new kind
/// of monster, which adds four materials, adds four ores too. A test checks
/// that the two lists are as long. Deeper ores take longer to dig.
enum Ore { copper, tin, iron, silver, cobalt, platinum, titanium, mithril }
