# AyaUI

<img src="docs/logo.png" alt="AyaUI logo" width="128">

A compact HUD for **World of Warcraft: Forever** that puts what you need in a fight in one place, near your character. It works for all nine classes and gives each spec its own setup.

- [What you see](#what-you-see)
- [Getting started](#getting-started)
- [Classes and specs](#classes-and-specs)
- [The settings, page by page](#the-settings-page-by-page)
- [Threat colors](#threat-colors)
- [Changing things in a fight](#changing-things-in-a-fight)
- [Commands](#commands)
- [Works with](#works-with)
- [Known limits](#known-limits)
- [Bugs and ideas](#bugs-and-ideas)

## What you see

- **Your bars.** Health, plus whatever your class uses: mana, energy, rage, combo points, swing timers and more. Health turns yellow, then red, as you drop.
- **Cooldown icons.** Your abilities, trinkets, potions and any item you add. By default an icon appears when it goes on cooldown and flashes when it's ready again. You choose where each one sits, and you can make icons clickable.
- **Target and focus boxes.** Name, level, health, mana, energy or rage, and a cast bar. The cast bar's color tells you whether you can interrupt.
- **Timers on enemies.** Your own debuffs, the enemy's short buffs (blue edge, or purple if they can be dispelled), and stuns, fears, roots and silences from anyone (orange edge).
- **Combat and Sap.** Crossed swords show when your target or focus is in combat. A stealthed rogue also sees whether Sap can work.
- **Who they're targeting.** A slim bar above each box, with a gold edge when it's you.
- **Buffs on you.** Your procs and defensives, plus heals and shields from other players, in a row above your bars.
- **Debuffs on you.** Boss debuffs, crowd control and Recently Bandaged, at the right end of that row.
- **Threat colors.** In a group, a mob's health bar shows whether you're about to pull it or, as a tank, about to lose it.

AyaUI doesn't move or hide Blizzard's own frames, and it doesn't replace your raid frames.

## Getting started

1. Install AyaUI and start the game. If the game was already running, close it completely and start it again.
2. **Type `/aya` and press Turn on.** AyaUI stays off on every character until you do this.
3. Type `/aya` again to open the settings.
4. Press **Test** at the bottom to see every piece with a made-up fight.
5. Press **Unlock**, drag the pieces where you want them, then press **Lock**.

Your bars carry the pieces beside them along, so move the bars first.

## Classes and specs

AyaUI picks your spec from your talents and switches when you respec. Every spec starts with its own list of cooldowns, debuffs and buffs, which you can change.

| Class | Specs | Bars you can show |
|---|---|---|
| Druid | Resto, Boomkin, Feral | Health and mana. Boomkin: Eclipse charges. Feral: energy or rage, and combo points. Resto and Boomkin can turn those on too, and then see them only as a cat or a bear |
| Hunter | Beast Mastery, Marksmanship, Survival | Health, mana, swing timers |
| Mage | Arcane, Fire, Frost | Health, mana |
| Paladin | Holy, Protection, Retribution | Health, mana, swing timers |
| Priest | Discipline, Holy, Shadow | Health, mana |
| Rogue | Assassination, Combat, Subtlety | Health, combo points, energy, Slice and Dice, swing timers |
| Shaman | Elemental, Enhancement, Restoration | Health, mana, swing timers |
| Warlock | Affliction, Demonology, Destruction | Health, mana |
| Warrior | Arms, Fury, Protection | Health, rage, swing timers |

Swing timers start switched off for Holy paladins and for Elemental and Restoration shamans.

## The settings, page by page

Open the window with `/aya`, with the minimap button, or from Esc > Options > AddOns > AyaUI. The top line shows which spec and which layout you're changing.

Three buttons sit at the bottom of every page:

- **Test** plays a made-up fight so you can see every piece. It stops when a real fight starts or you close the window.
- **Unlock / Lock** lets you drag any piece with the left mouse button, out of combat. It stays unlocked, even after you log out, until you press Lock. To place empty target and focus boxes, turn on Test as well.
- **Close** closes the window. Esc works too.

Most lists work the same way: click a line to turn it on or off, and drag it or use **Up** and **Down** to change its place. Scroll with the mouse wheel to see the rest. The wheel also works on sliders.

### General

| Setting | What it does | Starts as |
|---|---|---|
| Always show the HUD | When off, the HUD shows only in combat, in stealth, or while you have a living enemy targeted or focused. | On (rogue: off) |
| Also show it for friendly targets | With the setting above off, a friendly target or focus also brings the HUD up. Saved per spec. | On for healing specs |
| Overall size | Scales everything, from 50% to 200%. | 100% |
| Minimap button | Left-click opens the settings, right-click turns Test on or off. Drag it along the edge of the minimap. | On |
| Color mobs' health by threat in a group | See [Threat colors](#threat-colors). | On |
| Your role | Automatic, Tank, or Healer or damage. Decides what the threat colors mean for you. Saved per spec. | Automatic |

**Start over** has three buttons. The last two ask for a second click.

- **Reset positions** puts every piece back where it started.
- **Reset layout** resets everything in the current layout: places, sizes, opacity, colors and fonts.
- **Reset lists** resets this spec's bars, cooldowns, debuffs and buffs.

**About** shows your AyaUI version and where to send bugs and ideas. Click an address and press Ctrl+C to copy it.

### Bars

| Setting | What it does | Starts as |
|---|---|---|
| Show and order | Which of your bars show, and from top to bottom in what order. | Depends on the spec |
| Your bars: Width | How wide your bars are, 100 to 400. | 180 |
| Your bars: heights | One slider for each bar your class has. | Health 20 (rogue: 14) |
| Space between bars | 0 to 12. | 3 |
| Target and focus boxes: Width | 80 to 300. | 150 |
| Health height, Their mana, energy or rage height, Cast bar height | Sizes inside the target and focus boxes. | 14, 10 and 10 |
| Space from your bars | How far the boxes and the cooldown icons sit from your bars, 0 to 80. | 10 |
| Class colors on players | Players get their class color. Off, they use the enemy and friend colors from the Style page. | On |
| Their targets too | The slim bars that show who your target and focus are targeting. Gold edge: it's you. | On |
| Their mana, energy or rage | A slim bar under their health. Many mobs have none of these: then the bar is hidden and its space stays empty. | On |
| Names above the health bar | The level and name get a line of their own, so long names fit. Off, they share the health bar with the numbers. | On |
| Health turns yellow, then red, when low | Colors your own health bar as you drop. | On |
| Show a spell's mana cost while casting | Marks the part of your mana bar the current cast will use. Only for classes with a mana bar. | On |

**Opacity of your bars** lets you see the ground through them:

| Setting | What it does | Starts as |
|---|---|---|
| All bars, or one bar | Use the arrows to pick what the Bars and Text sliders change. A bar with its own numbers no longer follows the rest, until you press Reset. | All bars |
| Bars | How solid the bars are. | 100% |
| Text | How solid the numbers are. | 100% |
| Total (all bars and text) | Fades everything together, down to 10%, including bars with their own numbers. | 100% |
| Health turns solid when you're low | Brings a see-through health bar back when you need to see it. | On |
| Fully solid at this health | The health where it's completely solid. It starts fading in 20 points above that. | 30% |

### Style

| Setting | What it does | Starts as |
|---|---|---|
| Quick styles | Clean, Soft, Glossy or Ornate: a bar texture and a border in one click. | Clean |
| Bar texture | Flat, Soft, Glossy, Shaded, Striped, Brushed or Blizzard. | Flat |
| Border | None, Thin, Thick or Ornate. Very slim bars can't fit Ornate and use Thin. | Thin |
| Font | Game font, Narrow, Fancy or Bold. | Game font |
| Text size | 8 to 20. | 11 |
| Numbers on your bars | Number and percent, Number, Percent, Number / total, or Number / total and percent. Energy and rage never show a percent. | Number and percent |
| Numbers on target and focus | The same choices for the boxes. | Number and percent |
| Colors | Click a color to change it: health, your class's own bars, and casts you can and can't interrupt. Mana, energy and rage are there for every class, because they also color your target and focus. Enemies' and friends' health color the target and focus boxes and their targets, unless class colors or threat colors apply. | |

Textures and fonts that your other addons share show up in the lists too.

### Cooldowns

**Abilities and items** is the list of what you can track. Gray lines are things you haven't learned, don't have in your bags, or can't use. Next to your abilities you'll find your racials, both trinket slots, potions, runes and healthstones, depending on your class.

- **Adding something:** type the exact name of an ability or an item in your bags, or drop an item on the box. Abilities have to be in your spellbook.
- **Potions and healthstones** follow the best one in your bags. Trinkets follow what you're wearing.

**Where they sit** is a grid that matches your screen. The right side is the side next to your bars.

- Drag an icon to any spot, from the grid or straight from the list. Dropping it on another icon swaps them.
- Right-click an icon to hide it.
- **Vertical / Horizontal** and **Lines 1, 2, 3** line all icons up again in list order.

| Setting | What it does | Starts as |
|---|---|---|
| Beside your bars / On their own | On their own, the icons stay put when you move your bars. Each choice remembers its own arrangement. | Beside your bars |
| Click (on every line) | Makes that icon a button that uses the ability or item. | Off |
| Click icons to use them: All / None | Switches every icon at once. | None |
| Icon size | 12 to 60. | 22 |
| Show icons all the time | Icons stay visible, and turn gray while on cooldown. | Off |
| Flash when ready again | A short glow when a cooldown ends. | On |

Clickable icons are always visible. While you have at least one, the game locks all cooldown icons in place during a fight.

### Timers

| Setting | What it does | Starts as |
|---|---|---|
| Your debuffs on enemies | Which of your own debuffs show on an enemy target or focus, and in what order. | Depends on the spec |
| Show your heals and buffs on friends | Timers for what you put on a friendly target or focus, with a green edge and a list of their own. Druids, paladins, priests and shamans only. | Off |
| Timer icons: Size | 12 to 60. | 20 |
| Which side of the box | Right, Left, Above or Below. | Below (rogue: Right) |
| Show it from anyone | Stuns, fears, polymorphs, roots and silences on enemies, whoever cast them. Yours come first. | On |
| Control icon size | 12 to 60. | 26 |
| Show enemy buffs under the boxes | The enemy's own buffs, with a blue edge. | On |
| Magic ones first, with a purple edge | Buffs that a dispel, Purge or Spellsteal can take come first and stand out, whether or not your own class can remove them. | On |
| Only short ones (2 minutes or less) | Keeps shields, heals and defensives and skips long buffs. | On |
| Enemy buffs: Size | 10 to 40. | 18 |
| Most to show at once | 1 to 12. | 3 (rogue: 6) |
| Crossed swords while they're in combat | A small icon at the end of their name. | On |
| Sap icon while you're stealthed | Rogues only. Bright: they're out of combat, so Sap can work. Gray: they're in combat. Green edge: you're close enough. It hides on creatures the game says aren't humanoid. It can't see immunities. | On |
| Cast bar below the timers and buffs | Off, the cast bar sits right under their health, mana, energy or rage. | On |
| Enemy buffs on a line of their own | Off, they share a line with your timers. | Off (rogue: on) |
| Timers on the right go under the control | When your timers are on the right side, they line up under the crowd control icons. | Off (rogue: on) |

Your own crowd control shows with everyone else's, so it's never in two places. Untick a spell in your debuff list to hide it, and turn off "Show it from anyone" to move yours back to your debuff timers.

### Your buffs

The row of icons just above your bars.

| Setting | What it does | Starts as |
|---|---|---|
| Buffs on you and order | Your own procs and defensives, plus heals and shields from other players. | Depends on the spec |
| Show this row | Turns the whole row on or off. | On |
| Also any other short buff | Up to four other buffs of a minute or less, like trinket procs. Never the ones you unticked. | On |
| Icon size | 12 to 60. Also for the debuffs on you. | 20 |
| Debuffs on you: Show them at the right end | Debuffs on you, with a red edge, from the right end of the same row. | On |
| Which ones | All, or only the ones the game marks as coming from a boss. All includes Recently Bandaged. | All |
| Most to show at once | 1 to 8. | 4 |

Totem buffs have no time of their own, so they show without a countdown. The game doesn't let addons pick single debuffs on you, so there's no list to choose from.

### Profiles

**Spec**

- **Settings for** is Automatic by default: AyaUI follows your talents. Pick a spec yourself to set it up without respeccing.
- Each spec has its own bars, cooldowns, debuffs and buffs.

**Layout** decides which places, sizes, opacity, colors and fonts this spec uses:

- **Shared by your classes:** one look for every class. A change here shows up on every class that uses it. This is where every class except the rogue starts.
- **Every (your class) spec:** one look for this class only. Rogues start with this, using a layout of their own.
- **Only (your spec):** one look for this spec only.

A layout starts as a copy of what you see, and you can switch back and forth without losing any of them. Settings are saved for your whole account, so two characters of the same class share them.

**Copy your setup**

- **Make a code** gives you a code with the layout and lists you see now. Press Ctrl+C to copy it.
- **Use its layout** takes only the look from a pasted code. This works between classes.
- **Use layout and lists** takes everything. The code has to come from the same class and spec.
- **Undo** puts back what you had before the last code.

**Turn AyaUI off here** switches it off for this character and keeps your settings.

## Threat colors

In a group, the health bars of mobs and bosses in the target and focus boxes change color. Players and their pets keep their normal colors.

| Color | Healer or damage | Tank |
|---|---|---|
| Green | Someone else has it | It's firmly on you |
| Yellow | You're at 80% or more of the threat that pulls it | Someone is catching up |
| Orange | You're about to pull it | You're close to losing it |
| Red | It's on you | You've lost it |
| Gray | It isn't fighting you, or the game is hiding its threat | The same |

On Automatic, your role comes from your role in the group. Without one, a druid in Bear Form, a Protection warrior and a Protection paladin count as tanks. You can also set your role yourself on the General page.

## Changing things in a fight

You can open the settings in combat. Your bars, opacity, colors and cooldown icons change right away. The game locks the target and focus boxes during a fight, so those, the timers and the buff row follow when it's over. Cooldown icons wait too if any of them is clickable. Dragging and Test only work out of combat.

## Commands

| Command | What it does |
|---|---|
| `/aya` | Opens the settings, or offers to turn AyaUI on |
| `/aya test` | Turns the made-up fight on or off |
| `/aya unlock` and `/aya lock` | Lets you drag the pieces, or keeps them in place |
| `/aya check` | Prints details for a bug report |
| `/aya off` | Turns AyaUI off on this character |

## Works with

- **Mouseover macros.** The target and focus boxes, and the slim bars above them, work like the default frames: left-click targets, right-click opens the menu, and `[@mouseover]` macros work on them.
- **LibSharedMedia.** Textures and fonts from your other addons appear on the Style page.
- **Does it die.** Its kill markers can be placed on AyaUI. In that addon's Advanced tab, set **Target health bar** to `MyHUDTarget`, **Kill icon spot** to `MyHUDKillSpot` (target only) and **Focus health bar** to `MyHUDFocus`. The focus kill icon is placed and sized on its Focus tab.

## Known limits

- **Version 1 is new, and parts of it still need testing in the real game.** It grew out of a druid HUD and a rogue HUD that have been played. Still to be tested: Feral druids, the other seven classes and threat colors. Everything is tested in a simulator of the game's addon system first.
- **Threat on raid bosses is unconfirmed.** If the game hides a boss's threat, its bar is gray, or never turns yellow.
- **The game hides many combat values from addons.** AyaUI can show your health and an enemy's health, but it can't read or react to the exact numbers. That's also why enemy buffs are picked by length and not by name.
- **Spell lists may have gaps.** The game keeps changing. If something is missing or wrong, please report it.
- AyaUI's own text is in English only.

## Bugs and ideas

[Open an issue](https://github.com/Ayaguasca/AyaUI/issues), or write to [ayaui.support@gmail.com](mailto:ayaui.support@gmail.com). Issues are public, so others can see what's known and add to it. Both addresses are also on the General page of the settings.

For a bug, please include:

1. Your class and spec, and what you expected to see.
2. What `/aya check` prints. It lists the buffs on you, so do this while the missing one is up, out of combat.
3. A screenshot if something looks wrong.

## Credits

Made by Ayaguasca. AyaUI's code and art are its own.

All rights reserved. You're free to download and use AyaUI, but please ask before sharing a changed version or reusing its code. See the [license](LICENSE) for details and the [changelog](CHANGELOG.md) for every version.

AyaUI is a fan-made addon and isn't affiliated with or endorsed by Blizzard Entertainment. World of Warcraft is a trademark of Blizzard Entertainment, Inc.
