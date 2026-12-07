# Changelog

## 1.3.3
- Professions: fixed the Salt Shaker cooldown sometimes showing about 50 days (item cooldown start wrapped after a PC restart)

## 1.3.2
- Raid Consumables: exchange a set with WowSims (JSON export and import of the consumables), WowSims button at the top right
- Raid Consumables: elixirs granting the same amount of a stat follow the WowSims rule, the one with fewer stats is marked as giving nothing (eg Greater Agility next to Mongoose)
- Raid Consumables: the on screen box starts switched off

## 1.3.0
- New part: Tools, with extra tools that can be switched on and off one by one
- Raid Consumables: plan flasks, elixirs, food, scrolls and weapon buffs per spec, sorted by your spec with the WowSims defaults on top, own favourites
- Raid Consumables: stacking rules from WowSims Forever and in game learning (shared with the guild), conflicting items are greyed out with the reason
- Raid Consumables: movable on screen box with time left, remind mode, click uses the item (out of combat)
- Consumables: supply list per spec with amounts, bags and bank, colours by how much you carry, own window on screen
- Consumables: crafting view with all mats, costs (buy finished vs buy mats), who in the guild can craft it, shopping list window
- Consumables: put the mats for an item into the trade window with one click, send missing mats to Auctionator as a shopping list
- Raid buffs: tick the buffs you want, a window shows what is missing out of combat, only if someone in the group can give it, click asks in raid chat
- Raid buffs: debuffs on the boss in combat, what replaces each other shares one field, stacks and time left, totems and shouts checked on you
- Minimap button: right click for the Consumables window, shopping list and spec
- The guild bank is now included in the CurseForge package
- Data from WowSims Forever (MIT) and talent trees from WowSimsExporter (MIT)

## 1.2.0
- New part: guild bank. Stock, gold and history (with daily charts) for everyone with the addon, anywhere
- Guild bank: officers can mark tabs as officer tabs, their content and history only go to officers
- Guild bank: mark items, they glow at the guild bank (also in Baganator) and unmark themselves when taken
- Guild bank: item tooltips everywhere show how many are in the guild bank, value of the bank from auction prices
- Several guilds: each char is shared per guild, data stays separated per guild
- Whisper: alts outside the guild can be made recognisable per guild, online state through a hidden channel
- Professions: cooldowns in fixed columns, remind as warning text or window, filter for recipes none of your chars knows
- Professions: star recipes as favourites, watched recipes give a notice once someone learns them
- Members is its own part in the bar and in OneForAll, guild bank history shows whose alt someone is
- Cooldowns as a data text for ElvUI, Titan Panel and other LibDataBroker bars
- Guild bank: random enchant variants listed separately, value of the bank as a line in the statistics
- OneForAll: on by default when installed
- Notice when someone in the guild runs a newer version
- Faster lists, safer syncing (future timestamps rejected, broken messages ignored)

## 1.1.1
- Guild banner at the top of the window, on the General page and in OneForAll

## 1.1
- Professions: the leatherworkers' Salt Shaker shows as a cooldown
- Professions: your own chars are at the top of cooldowns and members
- Professions: Remind box per cooldown (window once per login, out of combat), Transmute groups can be expanded
- Professions: choose per char whether the guild sees it, your private chars stay visible for you
- Professions: bind on pickup recipes are hidden in Search, the filter can show them
- OneForAll: optional, everything runs inside the OneForAll window, cooldowns on its info bar

## 1.0
- First release: one window for all parts of the Keine Zeit guild addon, with a bar on the left to switch between them
- Classic or ElvUI look, German or English, resizable window, minimap button
- Professions: who in the guild can craft what, with materials, your stock and auction house prices
- Professions: cooldowns, member list with mains and alts, whisper a crafter with a ready text
- Data syncs by itself through the guild channel
