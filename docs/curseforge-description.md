**AyaUI puts what you need in a fight in one compact HUD near your character.** It's made for World of Warcraft: Forever, works for all nine classes, and gives each spec its own setup.

**To start, type `/aya` and press Turn on.** AyaUI stays off on every character until you do.

## Bugs and ideas

Found a bug or have an idea? Write to **ayaui.support@gmail.com**, leave a comment here, or open an issue on GitHub: https://github.com/Ayaguasca/AyaUI/issues

For a bug, please include your class, your spec, what `/aya check` prints, and a screenshot if something looks wrong.

## What you get

- **Your bars:** health, plus what your class uses, like mana, energy, rage, combo points or swing timers. Health turns yellow, then red, as you drop.
- **Cooldown icons:** abilities, racials, trinkets, potions and any item you add. Place each one on a grid, and make the ones you want clickable.
- **Target and focus boxes:** level, name, health, mana, energy or rage, and a cast bar that shows whether you can interrupt.
- **Timers on enemies:** your debuffs, their short buffs (purple edge if they can be dispelled or stolen), and stuns, fears, roots and silences from anyone.
- **Combat and Sap:** crossed swords when your target or focus is in combat. A stealthed rogue also sees whether Sap can work.
- **Who they're targeting:** a slim bar above each box, with a gold edge when it's you.
- **Buffs on you:** your procs and defensives, plus heals and shields from other players.
- **Debuffs on you:** boss debuffs, crowd control and Recently Bandaged, all of them or only the ones from bosses.
- **Threat colors in a group:** the mob's health bar goes from green to red as you get close to pulling it. For tanks it's flipped: red means you've lost it.

AyaUI doesn't move or hide Blizzard's frames, and it doesn't replace your raid frames. Mouseover macros work on the target and focus boxes.

## Setting it up

1. Type `/aya` to open the settings.
2. Press **Test** to see every piece with a made-up fight.
3. Press **Unlock** and drag the pieces where you want them. Your bars carry the others along.
4. Press **Lock** when you're done.

## Classes and specs

AyaUI picks your spec from your talents. Every spec starts with its own list of cooldowns, debuffs and buffs, and you can change all of them.

- **Druid:** Resto, Boomkin (with Eclipse charges), Feral (energy or rage, and combo points, which the other two can turn on for Cat and Bear Form)
- **Hunter:** Beast Mastery, Marksmanship, Survival
- **Mage:** Arcane, Fire, Frost
- **Paladin:** Holy, Protection, Retribution
- **Priest:** Discipline, Holy, Shadow
- **Rogue:** Assassination, Combat, Subtlety (with combo points and Slice and Dice)
- **Shaman:** Elemental, Enhancement, Restoration
- **Warlock:** Affliction, Demonology, Destruction
- **Warrior:** Arms, Fury, Protection

## The settings pages

### General

- **Always show the HUD:** turn it off to see the HUD only in combat, in stealth, or with an enemy targeted or focused. A second setting adds friendly targets.
- **Overall size** and the **minimap button**. Left-click the button for settings, right-click it for Test.
- **Color mobs' health by threat in a group**, and **Your role:** Automatic, Tank, or Healer or damage.
- **Start over:** reset the positions, the whole layout, or this spec's lists.
- **About:** your AyaUI version, and where to send bugs and ideas.

### Bars

- **Show and order:** which of your bars show, and in what order.
- **Sizes:** width, the height of each bar, and the space between them. The target and focus boxes have their own.
- **Opacity:** see-through bars, text or both, for all your bars or for one at a time. "Health turns solid when you're low" brings your health bar back when it matters, at a health you choose.
- **Class colors, their mana, energy or rage, their targets, name position, low-health colors**, and a preview of what your current cast will cost in mana.

### Style

- **Quick styles:** Clean, Soft, Glossy or Ornate in one click.
- **Bar texture, border, font and text size.** Textures and fonts shared by your other addons show up too.
- **Numbers:** number, percent, total, or a mix, separately for your bars and for the boxes.
- **Colors** for every bar, for enemies' and friends' health, and for casts you can and can't interrupt.

### Cooldowns

- **Abilities and items:** tick what you want to track. To add something, type its exact name or drop an item on the box.
- **Where they sit:** a grid that matches your screen. Drag an icon to its spot, or right-click to hide it. Buttons line everything up in one to three rows or columns.
- **Spot on the screen:** beside your bars, or on their own.
- **Clickable icons:** press Click on a line to use that ability or item by clicking its icon.
- **Icon size, always show, and a flash when ready.** By default an icon only shows while it's on cooldown.

### Timers

- **Your debuffs on enemies:** which ones, in what order, how big, and on which side of the box.
- **Your heals and buffs on friends**, for druids, paladins, priests and shamans.
- **Stuns and other control on enemies**, from anyone, with an orange edge.
- **Enemy buffs**, with a blue edge. Magic ones, which can be dispelled or stolen, come first with a purple edge. You can keep only the short ones, like shields and defensives.

### Your buffs

- Which of your own buffs, and which heals and shields from others, show above your bars.
- **Also any other short buff** adds up to four more, like trinket procs.
- **Debuffs on you:** show all of them or only the ones from bosses, and choose how many.

### Profiles

- **Spec:** follow your talents, or pick a spec by hand to set it up without respeccing.
- **Layout:** share one look between all your classes, or keep one for a single class or spec.
- **Copy your setup:** make a code to share your setup, or paste someone else's.
- **Turn AyaUI off here** for this character. Your settings are kept.

## Commands

- `/aya`: settings
- `/aya test`: made-up fight on or off
- `/aya unlock` and `/aya lock`: drag the pieces, or keep them in place
- `/aya check`: details for a bug report
- `/aya off`: turn AyaUI off on this character

## Good to know

- **Version 1 is new, and parts of it still need testing in the real game.** It grew out of a druid HUD and a rogue HUD that have been played. Still to be tested: Feral druids, the other seven classes and threat colors. Reports are very welcome.
- **Threat on raid bosses is unconfirmed.** If the game hides a boss's threat, its bar is gray, or never turns yellow.
- **During a fight** the game locks the target and focus boxes. Changes to those, the timers and the buff row follow when it's over.
- AyaUI's own text is in English only.

## Credits

Made by Ayaguasca. AyaUI's code and art are its own. All rights reserved: you're free to download and use AyaUI, but please ask before sharing a changed version or reusing its code.

AyaUI is a fan-made addon and isn't affiliated with or endorsed by Blizzard Entertainment.
