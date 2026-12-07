# Keine Zeit Guild

**The guild addon of Keine Zeit for WoW Forever.** One window, several parts: professions, members, guild bank and tools. Runs on its own or inside OneForAll.

## Parts
- **KeineZeitGuild**: the base window with the bar on the left, Classic or ElvUI look, German or English
- **KeineZeitGuildProfessions**: guild professions and members, needs the base window
- **KeineZeitGuildbank**: mobile guild bank, needs the base window
- **KeineZeitGuildTools**: extra tools (Raid Consumables, Consumables, Raid buffs), needs the base window

## Professions
- **Who can craft it**: pick a profession and a player to see their recipes, or search a recipe to see everyone who knows it
- **Materials and cost**: what you need, what you have in bags, bank and guild bank, with auction house prices from Auctionator, Auctioneer or TSM
- **Cooldowns**: who has a profession cooldown ready, with reminders
- **Members**: all guild members with their professions, alts listed under their main
- **Whisper**: click a crafter to open a whisper with a ready text and item link, works with WIM
- **Sync**: data is shared through the guild channel by itself, also for players who are offline

## Guild bank
- Stock, gold and history with charts for everyone with the addon, anywhere
- Officers can keep tabs for officers only
- Mark items, they glow at the guild bank. Item tooltips show how many are in the guild bank

## Tools
Each tool can be switched on and off on its own.
- **Raid Consumables**: plan flasks, elixirs, food, scrolls and weapon buffs per spec with the stacking rules of WowSims Forever. On screen box with time left, click uses the item
- **Consumables**: supply per spec, what you carry, what is missing. Crafting view with mats, costs and crafters, shopping list window, mats into the trade window with one click, list to Auctionator
- **Raid buffs**: missing buffs before the pull (click asks in raid chat), debuffs on the boss in combat

Everyone in the guild needs the addon. Players without it only show their profession, without recipes.

## Requirements
- WoW Forever

## Installation
1. Download the latest release
2. Unzip into `World of Warcraft\_forever_\Interface\AddOns\`
3. Make sure the folders are named `KeineZeitGuild`, `KeineZeitGuildProfessions`, `KeineZeitGuildbank` and `KeineZeitGuildTools`
4. Open each of your profession windows once, so the addon learns your recipes

## Usage
- Minimap button or `/keinezeit` opens the window, right click on the minimap button opens the Consumables menu
- `/guildprof` or `/gildenberufe` opens it at professions, there is also a button at the profession window and a key binding
- The gear at the bottom of the bar has language, look, size and the version history

## Bug Reports
Please report bugs on our [Discord](https://discord.gg/nhTDVfBjTF).

## License
GPLv3, see [LICENSE](LICENSE).
Author: jonnydiepalme

Data in KeineZeitGuildTools comes from [WowSims Forever](https://github.com/wowsims/forever) and WowSimsExporter (both MIT), see `KeineZeitGuildTools/THIRD_PARTY_LICENSES.txt`.
