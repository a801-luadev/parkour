# Changelog

## 2026

### `2026-12-30+4a34448ce1a8`

- Fixed maps coming back before the rest of the rotation had played.
- Fixed smol rooms crashing when the shrunk map is flipped, and its chair showing on the wrong side.
- New pictures for the Christmas grave and cloud skins.

### `2026-12-26+efa354aa2489`

- Fixed skins, badges and other images showing a wrong picture.
- A power key that does nothing now tells you why: powers disabled in the room, near the chair right after you finish, or the snowball on a map where it's off.
- Fixed the specific-map quests sometimes checking the wrong map, and maps sometimes being skipped in the rotation.
- Fixed some rounds not counting completions after the map changed, or after someone used !map during them.
- Fixed smol rooms playing the map after a broken one at full size.
- Fixed smol rooms showing the chair to players joining before the map shrinks, and the map's author losing their name color once it shrinks.
- The smol room leader is now told they can skip the map with !map, and can pick the next map's difficulty with !map d1, d2 or d3.
- The currency bar is back above the shop, and in villages it shows only while an NPC's window is open. An empty cart no longer shows 0.
- Window pages and tabs (shop, leaderboard, powers and others) change at most once a second, and wait a moment when the room is busy, so rooms freeze less.
- The shop's equipped button, clicked again, shows every skin you bought (Owned Items), equipped first. Items you take out of the cart or unequip stay on the page, so you can put them back.
- A new map poll replaces "Do you like this map?": rate the map you finished from 1 to 5 stars on fun, creativity and balance. In review rooms you also rate each checkpoint as you pass it, on difficulty, smoothness and fairness, before you can go on, and the button at the bottom right opens it again. Once you've sent a map's rating, you aren't asked to rate it again.
- New badges for rating 10 to 100 maps.
- Fixed a player name with "http" in it hiding every name on its leaderboard page and in the report window.
- The leaderboard and the report window show a name's #tag smaller and grey, like the profile and staff windows.
- Valentine's Day event (January 31 to March 1): on some maps, finish and blow a kiss for gifts, then turn them into rings with other players at the Fountain of Love in /room #parkour0valentine.

### `2026-12-14+0e448065ae96`

- Fixed the report window's 4th player being cut off.
- The leaderboard's 2nd place stands out again, and its Community column title fits in every language.
- Joining after a ban that already ended no longer tells the room you were banned.
- The "first place or nohelp room" quest is now "without potential help": it counts a map completed with no power that could have helped you.

### `2026-12-13+66fbc40f286d`

- Added the Christmas badge and Christmas skins.
- Redesigned the shop with a cart, a currency bar, new items, and prizes and equipped views. It opens on the new items.
- Redesigned the options and profile windows, and you can now pick a badge to show with F2.
- The new keybinds window replaces the powers window, and you can bind powers and hotkeys to more keys.
- Shop powers and the sink tiers now each have their own key, and the snowball is a separate power.
- Balloon tiers are now skins unlocked by map count, and the balloon lasts 4 seconds for everyone.
- Space is now a toggle that's only active while a golem is nearby, and golem riders are marked.
- Redesigned the leaderboard window.
- Redesigned the new badge popup.
- Power cooldown icons no longer show in villages.
- Fixed boosters not working in villages.
- Redesigned the report and staff windows.
- Redesigned the AFK window, and it hides while another window is open.
- Redesigned the quests window.
- Redesigned the map poll window.
- Redesigned the quest completed popup.
- Redesigned the village NPCs' trade window, and NPCs say their name when they talk in chat.
- Quest completed and reset messages read correctly in every language.
- The newest map record badges now show their description in your language.
- A booster you grabbed leaves a faded image behind.
- Redesigned the help window: the rules sections are listed in the menu, and it shows the version and links to this changelog.
- Esc now closes open windows, and only visual powers work while a window is open.
- Clicks in windows respond faster.
- The room's sync is now picked automatically from the player with the steadiest connection.
- Added `!version` and `!news`.
- Event coins now share a single 2000 cap.
- Review rooms now only play the poll maps.
- Fixed broken quest streaks not restarting on the next completion.
- Fixed very old accounts losing their Discord badge when their data is updated.
- Fixed AFK detection and some key binds.
- Bug fixes and optimizations.

### `2026-11-27+571262df1501`

- Stopped old clicks from firing when the game resumes after a pause.
- Buying, equipping or refunding an item no longer redraws every image on the shop page.
- Weekly podium badges are now checked during leaderboard updates.
- Fixed interference between boosters and seasonal pickups.
- Fixed leftover checkpoint pickups after `!cp` or `!redo`.
- Fixed simultaneous requests for the same profile so everyone gets a reply.
- New leaderboard entries now appear after existing players with the same score.

### `2026-10-19+43845b6ec2c9`

- Added four Halloween skins priced at 15 potions each.
- Removed earlier purchases of those skins and refunded 10 potions per skin.
- Unused event currencies and ingredients expire after the event. Items with a coin value convert to coins.
- Added randomly selected Halloween finish chairs.
- Map creators can now place images in the background and foreground. This replaces images attached to grounds.
- Retired the old Records room commands and the legacy checkpoint system.
- Fixed the skin preview when a village trader offers several items.

### `2026-08-26+b5ada06bbeb2`

- You can report trolling or forced help before the other player finishes.
- Updated Brazilian Portuguese, Chinese and Japanese translations.
- Global map votes are only sent from rounds where stats count.

### `2026-08-23+e581598b807a`

- Fixed the specific-map quest so finishing in a no-help room counts even if you aren’t first.
- Choosing a map difficulty manually now disables stats for that map.
- Extended the Lemonade Festival through September and shortened the wait between ingredient drops.

### `2026-07-30+7a61c0d7d2d6`

- Going AFK before moving no longer costs a quest life.
- Raised map and checkpoint quest rewards and adjusted weekly quest targets.
- Finishing first replaced the death limit in the specific-map challenge.
- Difficulty challenges now give you a death limit instead of always requiring a perfect run.
- Added badges for holding 45, 50, 55 or 60 map records and completing 60, 65 or 70 maps in an hour.

### `2026-07-25+69b87d9e477c`

**Quests and profiles**

- Added quests for map difficulty, acid, modified water and sticky or slippery surfaces.
- Added limited-life and no-death quests with a warning when an attempt fails.
- Specific-map quests now draw from more difficulties and pay more for harder maps.
- Added daily and weekly streaks. One completed quest per day or week keeps that streak going.
- Profiles now show quest totals, streaks and map completions by difficulty.
- The **Milestones** tab tracks how close you are to earning checkpoint and map titles.
- Removed Soulmate from power quests. Players with no-help enabled stop receiving power quests.
- Power quests now save progress after each use.

**Maps and rooms**

- Use `!info` to check the current map’s difficulty and features.
- Added difficulty levels 4 and 5. Players can now vote on selected maps.
- Stats keep counting for five seconds after the room drops below the minimum. The map bar shows the countdown.
- Stopped delayed power effects from carrying into the next round.
- Spectators now show a score of zero.
- Old Records rooms now direct players to the separate Records module.
- Added a reminder about `!review` in tribe houses.

**Lemonade Festival and village**

- Moved Lemonade Festival crafting to `#parkour0lemonade` and reward trades to `#parkour0village`.
- Added four skins for 60 lemonades each and a warning at the 100-lemonade limit.
- Village traders can now offer several skins in one window.
- Village traders now warn you if you already own a skin or badge.
- Updated quest and event translations.

### `2026-06-24+952f9071a3bf`

- Updated Spanish and Brazilian Portuguese rules.

### `2026-05-05+38d9a0ad118e`

- Fixed seasonal village characters disappearing when an event spans New Year.
- Use `!leader` to see the Smol leader and their map count.
- Removed `!hideall`.
- Expanded Help with rules on trolling, cheating and ban appeals.

## 2025

### `2025-12-22+93bc6be4db1c`

- Moved Christmas gift trades to the village and added three skins priced at 60 gifts each.
- The Christmas Pig power picks a random expression.

### `2025-12-07+d90a761e3eb0`

- Added Christmas checkpoint designs.

### `2025-12-04+c63a6ea970bc`

- Fixed village startup and shops missing updates while loading.
- Stopped automatically resetting unreadable player data.
- Updated Chinese, Spanish, Hebrew and Japanese translations.

### `2025-10-23+b611f96c4f5d`

- Lowered the cauldron minimum from four players to two. When all contributors are ready, the countdown drops to 15 seconds.

### `2025-10-21+834f8ef644c0`

- Added the Halloween badge and a shared cauldron. Collect ingredients and earn potions based on your contribution.
- The cauldron leaves excess ingredients in your inventory when you hit the potion limit.
- The shop now shows how many event items you can carry.
- You can withdraw ingredients before brewing. The results highlight top contributors.

### `2025-10-20+e8c6f614ed10`

- Added `!hideall` to hide other players.
- Added Halloween village traders who exchange potions for skins and a badge.

### `2025-10-18+e8a64cb8d592`

- Reward code confirmations now go to the player who claimed the reward.
- Stopped late finishes from taking first place in the next round.
- Added Golem and Balloon Golem to the shop. Hold **Space** to accept a golem’s help.
- Shop powers show how many uses you own and how many each purchase adds.
- Added a coin leaderboard that hides other players’ names.
- Added village traders for powers, skins and badges, with a confirmation step.
- The village supports 200 players, doubles power cooldowns and allows ghost fur.
- Trolling and forced-help reports now require the reported player to have finished the map.

### `2025-09-21+e09bab6fe3fd`

- Added `!lang` as a shortcut for `!langue`.
- Added `!verify` to send a Discord verification request.
- Added a report window with the room name, player selection and reasons including bug abuse.
- Reports can now show when a moderator responds or when to use Transformice’s `/report`.
- Use `!unlink` to break your own link to another mouse.
- Boosters now last 30 seconds and have a 10-second cooldown.
- Fixed misplaced arrows.
- Fixed Smol leadership passing to someone who had left the room.

### `2025-08-22+cf1dfdc2d337`

- Click a leaderboard name to open that player’s profile.
- Click a profile badge to enlarge it and read its description.
- Boosters now aim in your direction of movement.
- Added two tombstone skins.
- Disabled the ghost fur during Parkour runs.

### `2025-08-12+a7b39b8f345a`

- The Lemonade welcome message now follows your welcome message setting.
- Collected gifts and ingredients stay faintly visible. Full ingredient slots no longer waste pickups.
- Stopped old checkpoint pickups from advancing you on the next map.
- Powers switch off for the last 1.5 seconds before a map change.
- Added support for images placed by map creators.
- Added a welcome notice for open mapmaker applications.
- Difficulty now shows only filled stars.

### `2025-07-25+a6a96d829625`

- Fixed missing saves after crafting lemonade.
- Reduced the wait between Help scrolls from four seconds to two.

### `2025-07-22+50c55133c483`

**Lemonade Festival**

- Introduced the Lemonade Festival. Gather lemons, water, ice and sugar to make lemonade.
- Trade lemonade for a badge or balloon, cloud and tombstone skins.
- Added an Event tab where you can exchange eligible event items for coins.

**Shop and skins**

- Equip several skins in one category to get a random one each time.
- The update cleared equipped skins but kept your selected shop power.
- Skin tabs put the default first, then sort by price with event skins at the end.
- The shop remembers your last page and tab and links to the matching power settings.
- Closing the shop with a hotkey now saves your changes.
- Shop powers no longer spend uses in Review Mode.
- Added balloon, cloud, trampoline and large box skins.
- Fixed a crash when previewing balloons.

**Maps and quests**

- Removed the `!cp` cooldown.
- Map difficulty now appears as stars.
- Aligned weekly quest and leaderboard resets and corrected weekly map alerts.

### `2025-05-09+b434a953b06e`

- Redesigned the shop with numbered pages and 18 items per page.
- Added 70% refunds for eligible skins. Shop powers are excluded.
- Increased payouts for completing maps, reaching checkpoints and using powers in quests.
- Weekly map quests now use difficulty 3. Daily ones use difficulty 1.
- Added trampoline, snowball and tombstone skins.

### `2025-05-06+c08e8c7c6d82`

- Room passwords are reapplied when players join or leave.
- Added two cloud skins and a balloon.
- Disabled Snowball on maps with the AIE setting.

### `2025-03-03+a34d1fa57ca2`

- Anniversary week now starts at midnight.

### `2025-02-23+3f13e9440464`

- Ladder replaced Campfire as the leaderboard power. Campfire stayed in the shop.
- Raised the price of 10 Booster uses from 10 to 50 coins.
- Added a bomb snowball, a trampoline and new cloud skins.
- Invalid map codes no longer turn off stats.
- Added a notice when you join a room with powers disabled.

### `2025-02-16+12f80c95321e`

- Added two Valentine’s Day balloons and a cloud skin.

### `2025-01-06+1fda56a04389`

- Fixed a crash when clearing the teleport key.

### `2025-01-05+7cf619f099de`

- Teleport can now require holding a key while clicking.
- Added a shop power slot at 15 maps, with Snowball, Snowmouse and Ghost.
- Added Campfire, Booster and Arrow to the shop power lineup.
- The shop now shows remaining uses and how many you get per purchase.
- Added box, balloon, cloud and snowball skins.

## 2024

### `2024-12-26+272897891e4f`

- Hidden seasonal skins remain visible in the shop if you own them.
- Capped skin purchases at 100 owned skins.
- Disabled the Buy button when you can’t afford an item.
- Added cloud and balloon skins.

### `2024-12-22+e45ce34e9d07`

- Adjusted object powers for zero and reversed gravity.
- Added `nohelp` rooms where powers are disabled.
- Duplicate guest accounts are now removed when they join.

### `2024-12-18+a756caad473e`

- Cut the wait between Christmas gift rounds from 4–8 rounds to 2–4. Gifts can now contain zero coins.
- Added a 5,000-coin frog skin for the small box.
- Fixed the chocolate power so it uses your equipped skin.

### `2024-12-14+fa0678ea3f6b`

- Added Ice Cube, Reindeer Sleigh and Snowy Anvil skins as Christmas gift rewards.
- The shop now shows how many gifts each reward requires.
- Reduced the `!cp` cooldown to four seconds.
- Allowed Soulmate during the cooldown near the finish chair.

### `2024-12-10+d580c0cb87f6`

- The map bar now shows difficulty, review status and Review Mode.
- Limited the post-finish wait to non-visual keyboard powers near the chair.
- Reduced the F2 badge cooldown to five seconds.
- Brought back the Christmas gift hunt.
- Updated Chinese translations.
- Players joining mid-round now see the quest map alert too.

### `2024-12-01+345aa06ea531`

**Maps and rewards**

- Added three map difficulties. Harder maps award more coins.
- Difficulty 2 maps get extra weight in the rotation.
- Maps can give or remove cheese at the start and at checkpoints.
- Added a chat alert when your quest map comes up.
- The Smol player with the most finishes can use `!map` to advance the rotation. Leadership passes on when they leave.

**Powers and controls**

- After finishing, press **F2** to show a random badge you own.
- Added a five-second wait for keyboard powers after finishing.
- Added a reminder that **F** toggles no-help mode.
- Added `!leaderboard`, `!options`, `!settings` and page selection with `!powers <number>`.

**Interface**

- Added options to hide the welcome message and on-screen buttons.
- Moved AFK players to the bottom of the player list.
- Updated translations in nine languages.

### `2024-11-07+ed85eec45654`

- Disabled physical consumables and minimalist mode in Parkour.

### `2024-08-30+daaa2a2dc36c`

- Fixed a crash if someone left before the game processed their finish.
- Stopped automatic room limit changes in tribe houses.

### `2024-08-04+274d83666676`

- Anniversary week unlocks all powers and doubles map coins.
- Weekly rankings now reset on a fixed seven-day schedule.

### `2024-07-29+e60f229f46ca`

- Fixed how Options displays and restores your reset key.
- Parkour now rejects maps that contain a mouse hole.
- Records rooms gained room moderators and stopped advancing to the next map automatically.
- Added `!report` for accounts at least a week old.
- Added the Discord link to the welcome message.
- Christmas shop artwork now changes with the season.

### `2024-02-02+7a4386d90561`

- Ended the Christmas gift hunt and removed the map contest announcement.

### `2024-01-28+b8ae2fe1ddae`

- Negative numbers in `!cp` count back from the finish chair.

### `2024-01-25+ae2c221b05a2`

- Use `!room` without a name to see your current room.
- Added `!powers` to open the powers window.
- Rooms with names longer than 45 characters now show a warning and stop loading.

### `2024-01-24+f4ee36ff9484`

- Added Japanese translations.

### `2024-01-15+37f98b213b7b`

- Updated Russian translations.

### `2024-01-07+161c80bd82a7`

- Announced the 2024 mapmaking contest and its prizes.

## 2023

### `2023-12-21+984f964d6c4b`

- Added Christmas gifts hidden around maps with random coin rewards.
- Maps can now credit their original author.
- Map effects can no longer enlarge you after you finish.

### `2023-12-12+38a9b88e6fb8`

- Flight now follows the strength and direction of the map’s gravity.
- Review Mode now lets you teleport after finishing even if you haven’t unlocked Teleport.

### `2023-12-06+c286956c48a0`

- Stopped stats from counting when a different map loads than the one Parkour selected.

### `2023-12-05+08d8bcf52a6e`

- Added an on-screen Quests button.
- Corrected daily and weekly quest reset times.

### `2023-12-01+baf7305be7e3`

- Introduced daily and weekly quests. Press the comma key to open Quests.
- Added an option to turn off interface hotkeys.
- Added `!cp <player>` to jump to another player’s checkpoint.
