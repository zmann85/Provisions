<p align="center"><img src="logo.svg" width="128" alt="Provisions logo"></p>

<h1 align="center">Provisions</h1>
<p align="center"><b>One button to eat, drink, potion or bandage, always with the best item in your bags. Plus raid bars for your flasks, elixirs and stims, and a poison bar for rogues.</b><br>
A WoW Forever addon.</p>

<p align="center"><a href="https://github.com/zmann85/Provisions/releases/latest"><b>⬇️ Download the latest version</b></a> &nbsp;·&nbsp; <a href="CHANGELOG.md">What's new</a></p>

Provisions keeps a few general macros pointed at the right consumable. When you loot new food, level up or run out of a stack, **the buttons update themselves**. Put them on your bars once and never think about it again.

**Any game language:** Provisions knows the game's food, drink, potions, bandages and healthstones by their item ID, so it works whatever language your game is in. (An item added to the game later is only recognized on an English client, until Provisions' table has it.)

## Install
1. Open the [latest release](https://github.com/zmann85/Provisions/releases/latest) and download the `Provisions-…zip` file under **Assets**.
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns\` (you should end up with an `AddOns\Provisions` folder).
3. Start the game or type `/reload`.

To update, repeat this and replace the old folder. Your settings are kept.

## Getting started
1. Log in. Provisions creates its buttons automatically.
2. Type `/prov` or click the **bread icon** on your minimap.
3. On the **Item order** tab, **drag the buttons onto your action bars**. Done.

<p align="center"><img src="media/settings-item-order.png" width="420" alt="Item order tab"></p>

## The buttons
| Button | Uses |
|---|---|
| **EatDrink** | Best food and drink in one press, or as separate **Eat** and **Drink** buttons |
| **HealPot** | Best healing potion |
| **ManaPot** | Best mana potion |
| **Bandage** | Best bandage your First Aid skill allows |
| **Healthstone** | Best healthstone |
| **Rune** | Demonic Rune or Dark Rune (characters with mana) |
| **BuffFood** | Best Well Fed dish: its stat buff, plus +5% experience from kills in WoW Forever |

**Smart picks**
- **Strongest first** by default, or **weakest first** per group to use up old stock
- **Conjured** food and drink first, since they vanish on logout anyway
- **Skips buff food**, so your Well Fed food isn't wasted on regen
- Characters without mana **never get drinks**

## The item bar
A small bar shows what each button would use and how many you have left.
- **Click** an icon to use the item, **right-click** to pick a specific item for that slot
- Choose which item types appear, plus icon size and grow direction
- Lock it or make it click-through. **Alt + click** unlocks it any time
- A **BuffFood** icon that glows green with the time left while you're Well Fed
- Two small buttons at its end show or hide the raid bars

<p align="center"><img src="media/item-bar.png" width="303" alt="The item bar"> &nbsp; <img src="media/item-bar-pick.png" width="134" alt="Item bar with the right-click list"></p>

## Raid bars
Two more bars for your own raid consumables, a separate setup for each character.

**Raid bar: lasting buffs.** Flasks, elixirs, juju, world buffs, Blasted Lands buffs, scrolls, weapon oils and stones, and Dragonbreath Chili. (Buff food stays on the item bar's BuffFood button.)
- **Drag** an item from your bags onto the bar to add it, **click** to use it. Oils and stones go straight onto your weapon
- **One icon per slot:** items that do the same job share one icon. Only one weapon oil, one flask, one Blasted Lands buff or one potion per protection school can be up, so **right-click** the icon to pick which one it uses, or leave it on Automatic
- Items you've run out of stay greyed out with 0, as a restock reminder
- An icon **pulses orange** when you carry the item but its buff isn't on you (in raids), and gets a **green frame** with the time left while the buff is up

<p align="center"><img src="media/raid-bar.png" width="540" alt="The raid bar"></p>

**Raid stims bar: fight items.** All potions share one cooldown, so this bar has a few fixed slots instead of a long list:
- **Potion** slot, plus up to two more if you want other potions one click away
- **Sapper charge**, **bomb** and **anti-venom** slots, shown only while you carry one
- **Right-click** a slot to pick its item from what you carry
- Every slot has a macro (StimPotion, StimSapper, StimBomb, StimAntiVenom...). **Shift + drag** a slot, or drag its icon from the settings, to put it on your action bars

**Presets**
- Fill both bars at once with a preset. Built in: **Protection Paladin**
- **Save your own:** your current bars, slot picks and options become a preset that all your characters can load
- **Share them:** export a preset as a string and paste it to guildmates, who import it in one click

Works in any game language: buffs are read from the game, not from tooltip text.

## Poison bar (rogues)
- Two buttons, **main hand** and **off hand**: click to apply the poison
- Shows how many you carry and the time left on each weapon, and **pulses** when a weapon has no poison on it
- Automatic: best Instant Poison on the main hand, best Deadly Poison on the off hand. **Right-click** to pick any other poison

<p align="center"><img src="media/poison-bar.png" width="86" alt="The poison bar"></p>

## Settings
Everything is in one window: `/prov` or the minimap button.
- **Item order**: your buttons to drag onto your bars, and strongest or weakest first per group
- **Options**: one or two food & drink buttons, conjured first, skip buff food
- **Item bar**: what the bar shows, how it looks and how it behaves
- **Raid bar**: pages for the raid bar, the raid stims bar and the poison bar, plus presets (load, save, export, import), each bar with its own icon size

Options, the bar layout and your own presets are shared by all your characters. Item order, bar items, right-click picks and the raid bar lists are saved per character.

<p align="center"><img src="media/settings-appearance.png" width="330" alt="Item bar settings"> <img src="media/settings-raid-bar.png" width="332" alt="Raid bar settings with presets"></p>

| Command | |
|---|---|
| `/prov` | Open the settings window |
| `/prov info` | Show what each button currently uses |
| `/prov raid`, `/prov stims` | Raid bar and raid stims commands (add, list, clear, preset, save, export, import, delete) |
| `/prov poisons` | Poison bar commands (lock, unlock, show, hide, auto) |
| `/prov resetbar` | Move all bars back to the centre |
| `/prov minimap` | Show or hide the minimap button |
| `/prov reset` | Factory reset |
| `/prov debug` | List your consumables and how Provisions sees them (for bug reports) |

## Lightweight
It only scans when your bags change and never reads the combat log. Nothing it does in combat can get blocked, and it doesn't touch buff data the game keeps secret during fights.

## Bugs & ideas
Open an [issue](https://github.com/zmann85/Provisions/issues), or tell Ghaan in game. A screenshot of `/prov debug` helps a lot.

---

<details><summary>For the author: releasing</summary>

1. Put the new version as the first `## vX.Y` heading in `CHANGELOG.md` with its changes, commit and push to main.
2. GitHub Actions tags the commit, builds the zip, creates the GitHub release and uploads it to CurseForge.

Needs the repository secret `CF_API_KEY`. CurseForge project ID 1738354. The CurseForge description lives in `CURSEFORGE.md` (paste into the editor with Markdown selected).
</details>
