# Provisions

## v1.8.3
- Raid bars in combat: a potion or other buff item you use during a fight now shows as active with its time left, like out of combat. The game hides buffs during fights, so Provisions goes by what you click: a raid bar or stims slot, an item on your action bars, or a macro that uses an item (like StimPotion). The time comes from the item's tooltip ("for 2 min", "Lasts 1 hour"), and once Provisions has seen the buff itself out of combat, from the buff. Without either (other client languages, before the first use) the slot shows green without a timer. A click on an item still on cooldown doesn't count.

## v1.8.2
- Settings, Raid stims page: a Macros row with one icon per stims slot macro (StimPotion, StimSapper, StimBomb, StimAntiVenom...). Drag them onto your action bars, like the buttons on the Item order tab. Each icon shows what its slot uses now; a macro for a slot you don't carry yet is made when you drag it.

## v1.8.1
- Presets in the settings (Raid bar tab) are clearer: the row shows which preset is selected (the one this character last loaded or saved) and has four buttons: Load, Save, Export and Import. Export gives your raid bars as they are now as a string to share.
- The Load menu only lists presets, built-in and your own, with the selected one marked. Deleting one of yours is at the bottom of it.
- Fix: the presets menu opens on top of the settings window (it was drawn underneath it).
- The Protection Paladin preset's description now lists what it loads.
- Fix: setting descriptions are no longer cut off after two lines, and the long ones on the Raid bar tab are shorter.

## v1.8
- New for rogues: the poison bar. Two buttons, main hand and off hand, each showing the poison it will use, how many you carry and the time left on that weapon. Click to apply the poison, right-click to pick a different one.
- Automatic pick: your best Instant Poison on the main hand and your best Deadly Poison on the off hand. A poison you picked yourself falls back to another rank of the same poison when you run out.
- A button pulses orange when you carry the poison but that weapon has nothing on it.
- Fix: dishes that WoW Forever made "Nutritious" (Well Fed with +5% experience), like Boiled Clams, now count as buff food. Provisions' item table had them as plain food; it now also checks a dish's tooltip for Well Fed, in any client language.
- Raid bars: items that fill the same slot share one icon. Right-click it to pick which one it uses, or leave it on Automatic (the first one you carry). Slots: weapon oil / stone, flask, Juju Might / Winterfall Firewater, Rumsey Rum, Zanza, Free Action Potion, Mageblood, Arcane elixir, Agility elixir, Blasted Lands buff (R.O.I.D.S., Ground Scorpok Assay, Lung Juice Cocktail, Cerebral Cortex Compound, Gizzard Gum: only one can be up), and one per protection school (Greater and normal potions share it). Dropping an item onto a bar puts it in its slot; existing lists are converted on login.
- Raid bars: buff food stays on the main item bar's Buff food button and no longer goes on the raid bars (existing entries are taken off with a note in chat). Dragonbreath Chili stays, since it works on top of Well Fed.
- The Protection Paladin preset is now a prot paladin's raid day list, including the new WoW Forever elixirs and potions and the Blasted Lands buffs Lung Juice Cocktail, R.O.I.D.S. and Ground Scorpok Assay. Oils and protection potions load as selectable slots.
- Fix: drink, mana potion and rune buttons show for every character that has a mana bar. Provisions used to go by the class name, which on WoW Forever doesn't always match what a character plays.
- Fix: items in the reagent bag are found too. Dark Runes go there on their own on newer clients, so the Rune button stayed empty.
- The raid stims bar is now a few fixed slots: a potion slot (all potions share one cooldown), a sapper charge slot and a bomb slot, plus up to two more potion slots if you like (Raid bar tab, Raid stims page). An anti-venom slot (Anti-Venom, Strong and Powerful Anti-Venom; macro StimAntiVenom) joins them. The sapper, bomb and anti-venom slots only show while you carry one. Right-click a slot to pick its item from a list of what you carry, like the item bar; Auto takes the first one you carry. Drop an item on a slot to put it there.
- Each stims slot has a macro (StimPotion, StimPotion2, StimPotion3, StimSapper, StimBomb, StimAntiVenom) that always uses what the slot shows. Shift + drag a slot to put its macro on your action bars.
- Raid bar and raid stims bar each have their own icon size (Raid bar tab). Until you change it, a bar follows the item bar's icon size.
- The Buff food button glows green and shows the time left while you're Well Fed.
- Your own presets: save your raid bar and raid stims bar (icons, slot picks, hand, glow, potion slots) as a preset that all your characters can load. Export a preset as a string to share it, and import strings others share. Right-click + on the raid bar, the Presets row in settings (Load, Save, Import), or `/prov raid save|export|delete <name>` and `/prov raid import`.
- Fix: a bar moved to the very top of the screen shows its lock and settings buttons below it instead of off screen.
- Settings: a Poisons page in the Raid bar tab (show, glow, lock, grow direction), and `/prov poisons` (lock, unlock, show, hide, auto).

## v1.7
- New: the raid bar. A bar for your own raid buffs (flasks, elixirs, buff food, juju, world buffs, scrolls, weapon oils and stones), a separate list for each character.
- New: the raid stims bar. A second bar for short-use items you only need on certain fights (protection potions, Free Action, Stoneshield...). It works the same way and has its own position and settings.
- Drag an item from your bags onto a bar to add it, or type `/prov raid add` or `/prov stims add` and shift-click the item. Right-click an icon to move it, send it to the other bar, remove it, switch its glow on or off, or pick main or off hand.
- Left-click uses the item. Weapon oils, sharpening stones, weightstones and poisons go straight onto your main hand (or off hand).
- Items you've run out of stay on the bar, greyed out with 0, as a restock reminder.
- Glow: an icon pulses orange when you carry the item but its buff isn't on you (in raids), and gets a steady green frame while the buff is up, with the time left on the icon. Each bar can glow for both, missing only, active only, or not at all. The raid bar shows both by default, the stims bar only active stims.
- Which buff an item gives is read from the game, so this works in any client language. Items Provisions doesn't know yet are learned the first time you use them.
- Presets: load a ready-made list onto both bars, starting with Protection Paladin. Right-click the + on a bar, use the Presets row in the Raid bar tab, or type `/prov raid preset protpaladin`. You choose whether to add what's missing or replace your lists.
- New: Demonic Rune and Dark Rune on the main item bar and as a Rune macro (classes with mana only). Runes have their own row in the Item order tab.
- New: a Buff food button on the item bar and a BuffFood macro: your best Well Fed (Nutritious) dish, for its stat buff and WoW Forever's +5% experience from kills. Buff food has its own row in the Item order tab. The "Show on the bar" chips now sit in two rows.
- New Raid bar tab in the settings (`/prov`) with a page for each bar: show it always, only in raids, or hide it; glow; lock; grow direction. Icon size is shared with the item bar.
- Two small buttons at the end of the item bar show or hide the raid bar and the raid stims bar (Item bar tab, Behaviour page: Raid bar buttons on/off).
- `/prov raid list`, `/prov raid clear` (and the same for `stims`). `/prov resetbar` now moves all bars back to the centre.
- Fix: the settings window opens on the first click (it needed two).
- Fix: recipes are no longer taken for food. A cooking recipe shows the tooltip of the dish it teaches, so it could end up on the Buff food button or in the Eat macro.
- Runes are also recognised from their tooltip text, in case the game's item IDs differ from Provisions' table.

## v1.6
- Works on game clients in every language. Provisions now comes with a table of the game's food, drink, potions, bandages and healthstones (read from the game itself), so it no longer needs English tooltip text. An item that isn't in the table is still read from its tooltip, which only works on an English client.
- Right after logging in, the macros and the bar are ready at once instead of after the tooltips have loaded.

## v1.5.3
- Fixed: logging in or reloading during a fight with the clickable bar on gave "Interface action failed because of an AddOn" and a bar that didn't work until the fight ended. The bar now appears once the fight is over.
- Fixed: after a fresh login, item or spell data loading anywhere in the game (tooltips, vendors, the auction house, other addons) could make Provisions re-check your bags up to twice a second for the rest of the session. It now only re-checks when the item it's waiting for loads.
- Items Provisions has given up waiting for no longer ask the game for their data again on every bag check (most noticeable on non-English game clients).

## v1.5.2
- Fixed: the bar and macros went empty after a reload on a flight path (or while stunned, feared etc.). They now keep their items, and refresh when you land.
- Items you could use once stay on the bar for the session, so a temporary "can't use that now" from the game no longer empties it.

## v1.5.1
- Fixed: food (or other items) sometimes missing from the bar and macros after logging in or switching characters, until your bags changed. Items whose tooltip text loads late are now picked up as soon as it arrives.
- Fixed: the bar and macros went empty while you were dead. They now keep showing what you'll use once you're back.
- New: `/prov debug` lists the consumables in your bags and how Provisions sees them.
- The first-login hint now points to the settings window (`/prov`, Item order tab) for dragging the buttons onto your bars.

## v1.5
- Options and the item bar (position, size, lock, click behaviour) are now shared by all your characters.
- Item order, which items the bar shows and right-click picks stay per character.
- `/prov reset` resets the shared settings plus this character's own.
