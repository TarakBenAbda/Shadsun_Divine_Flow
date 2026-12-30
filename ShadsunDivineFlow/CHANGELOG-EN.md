# Changelog

## 0.7.0 – December 2026
- Macros: a button holding a macro lights up again. A macro with two spells lights up for both, with "Shift" written on it when you must hold that key.
- Essential and Utility Cooldowns: same colours as on your action bars.
- New "Guidance" tab: choose what the panel shows (icon, key, name, explanation, "Watch" line), a ready-made preset, and its size.
- Next steps: 1 to 3 small icons beside the big one, either the planned order with time left, or only the spells already ready.
- /sdf hud.

## 0.6.0 – December 2026
- Keys > "Targeting and combat": set the game's own keys here (next enemy, previous, target under the mouse, previous target, ally's target, enemy health bars, auto attack). "Set the suggested keys" button: free keys only, nothing is replaced.
- New "Macros" tab: 22 macros for Retribution, Protection, targeting and support, with when to use them and when to avoid them. Drag the icon onto your bar. A macro you edited is never overwritten.
- New "Learn" tab: 9-step path with exercises, seal comparison, targeting advice and a detailed sheet for 33 spells.
- Situations tab: click an icon to open the spell sheet.
- A Judgement, Hammer of Justice or Repentance cast at another enemy (mouseover) no longer counts as applied to your target.
- /sdf keys, /sdf macros, /sdf learn.

## 0.5.2 – December 2026
- From your first in-game recording:
- Switching to Seal of Righteousness for echoes: the add-on now waits for your hit ("Wait for your next successful melee hit") instead of sending you straight back to Command; if the game does not show the echoes disappearing, it then asks you to check (orange).
- Seals recast: no more "cooldown unknown" (a seal has no cooldown of its own).
- Hammer of Wrath: green when the game itself says it is usable, even if the target's health is hidden.
- Recorder: full alert text.

## 0.5.1 – December 2026
- Less orange in combat: a cooldown the add-on has seen in game (learned duration) plus a confirmed cast are enough for a green suggestion. Before, almost everything turned orange as soon as the game hid cooldowns in combat.
- Usability hidden in combat no longer turns the suggestion orange, except Hammer of Wrath when the target's health is hidden, or when your mana is unknown or very low.
- Colours: green = cast now; blue = next (only when it can be verified); orange = for you to check; red = alert.

## 0.5.0 – December 2026
- Key colours fixed: blue ("Next") no longer lights up on an unusable spell (for example Hammer of Wrath while the target is above 20%), and only for a next step the add-on can verify. Green = spell to cast now, verified; orange = for you to check; blue = next; red = alert.
- Reworked combat engine (release candidates rc.1 to rc.4): range, cooldowns, mana and talents checked; what the game hides is never asserted (orange with the reason); "Next" anticipates the first spell's effect; sequences (Crusader opener, Hammer of Justice then Judgement, Swift Judgement...).
- Unsealed Wrath: no made-up echoes; back to Command when the echo disappears, or a check is requested.
- Protection: the game's threat when readable, no Judgement that would taunt another tank's target, Holy Shield first when you are tanking, no overlapping defensives, Forbearance tracked.
- Lay on Hands and Flash of Light on the Emergency bar always on yourself; Cleanse on yourself (Shift + click for the targeted ally).
- Combat recorder: /sdf record start | stop | export | clear | status (Diagnostic tab). Send me the export if a suggestion looks wrong.
- Guide: recommended talents, when to switch situation, missing spells, add-on limits.
- Settings kept (position, size, keys, preferences).

## 0.5.0-rc.4 – December 2026 (release candidate, to be validated in game)
- A spell whose identity is not sure now only counts for its estimated cooldown: no seal, debuff, defensive or Forbearance, and no sequence step. The recorder writes "identity uncertain".
- Protection: no Judgement when another tank holds the target and your seal is unreadable.
- Sequences: timeout checked on every cast; goal checked only on the same target, shortly after the end, otherwise "not verifiable".

## 0.5.0-rc.3 – December 2026 (release candidate, to be validated in game)
- Seals: when the game hides your buffs, the add-on no longer says "No seal up"; it asks you to check your seal (orange), or says "Seal probably expired" when its estimated duration has passed.
- Casts: several attempts tracked at once with their cast ID; an uncertain association is never shown as sure.
- An effect disproved by a reliable read (Forbearance, defensive, seal, Righteous Fury) no longer comes back when reading is lost.
- Tank pack: Holy Wrath in orange while you are tanking (cast not verified under hits); Holy Shield never renewed while it is seen active.
- Unsealed Wrath: an old learned ID no longer proves the talent; "talent cannot be verified" in orange.
- Sequences: started only in their situation, checked on every cast; the recorder tells a finished sequence from a reached goal.
- Your game-bar keys: Lay on Hands, Flash of Light (Emergency) and Cleanse keep the Divine Flow key, and an alert warns when a friendly target is selected.

## 0.5.0-rc.2 – December 2026 (release candidate, to be validated in game)
- Sequences: bound to their situation, interrupted when the seal, target or threat changes; they never bypass rule conditions any more.
- Protection: no Judgement under Seal of Fury when another tank holds the target (it would taunt). In Tank pack, Holy Shield first when you are tanking; Consecration in orange when your target is far (other enemies may surround you). Divine Shield in a group: your call (orange).
- Unsealed Wrath: talent required for any echo advice; an echo vanishing is qualified (consumption confirmed, probable, or expiry), never claiming a hit landed.
- Unreadable cooldown or usability: the suggestion is never shown as verified.
- What the game shows wins over what the add-on assumed (Judgement debuffs, stuns, Forbearance, defensives).
- Centre alerts: emergencies first; a repeated alert gives way to the others.
- Learned cooldowns kept for each specialisation (dual spec).
- Recorder: health and mana, threat, target, reasons, alerts appearing and disappearing, rejections; it keeps running with the bar hidden.

## 0.5.0-rc.1 – December 2026 (release candidate, to be validated in game)
- Reworked combat engine: every suggestion checks range, cooldown, mana, talent and target state. What cannot be verified is no longer asserted: the suggestion turns orange with the reason ("range unknown", "estimated cooldown", "health unknown"...). Hovering the suggested button shows its goal and the skipped spells.
- Colours: green = suggested and verified; orange = for you to check or step to watch; blue = next; red = alert; grey = waiting or information unavailable.
- Health and mana hidden by the game are never replaced by 100% any more. The Emergency bar no longer says "No emergency" when your health is unknown, and says "No defensive available" when everything is on cooldown.
- Cooldowns: fallback values fixed for Forever (Holy Strike 12 s, Holy Shock 10 s, Lay on Hands 20 min); no made-up value for Swift Judgement; learned cooldowns are cleared when your spells or talents change.
- Casts tracked whatever their source (Divine Flow bar, game bars, macros); a failed attempt is no longer counted.
- "Next" anticipates the effect of the first spell (e.g. Crusader → Judgement → Command) and sequences (Hammer of Justice then Judgement, Swift Judgement then Judgement...) guide the next step.
- Unsealed Wrath: no echo is counted per buff update any more; going back to Command waits for the echo to disappear ("Wait for your next successful melee hit"), or asks you to check yourself when the game does not show it.
- Without Seal of Command (before the talent): Seal of Righteousness suggested. Without Seal of Fury: Seal of Righteousness in Protection.
- Taking aggro back: the game's threat API when readable; a target held by another tank is not taken back; taunt in orange when threat is unreadable.
- Lay on Hands and Flash of Light on the Emergency bar: always on yourself. Cleanse: on yourself, Shift + click for the targeted ally.
- Forbearance tracked from your casts when it cannot be read; no second defensive while one is active.
- New combat recorder: /sdf record start | stop | export | clear | status, and Diagnostic tab ("Report" dropdown).
- Guide: for each situation, recommended talents, when to switch, what to do if a spell is missing, what the add-on cannot see.
- Settings: automatic migration, nothing is lost (position, size, keys, preferences, learned data).
## 0.4.7 – December 2026
- Fixed: Seal of Command expiry went unnoticed in combat. When the game gave no end time for the seal, the add-on thought it permanent. It now uses the learned duration (30 s): on expiry, "Now: Seal of Command" comes back.
- New message "No seal up: reapply [icon] Seal of Command" (also in the centre of the screen if alerts are on), and "[icon] Seal of Command is ending: reapply it" in the last 3 seconds. In Protection, the same with Seal of Fury.
- The centre-screen alert can be moved: open the settings window, it shows with "drag to move". "Reset" puts it back. Only one alert at a time (the most important), and it also shows when the bar is hidden.
- New (Keys tab): "Button keys: Custom / Same as my game bars". In the second case, each button and the big icon show the key of your bar button holding the same spell; you press your usual key.
- General tab: "Reset the bar" at the very bottom of the right column.

## 0.4.6 – December 2026
- New: "Guidance in the centre of the screen" (General tab, off by default). Big icon of the spell to cast with its key in large, spell name, reason, and the step to watch with its icons, in the middle of the screen. Visible in combat or with an enemy target, also when the bar is hidden. Click-through; to move it, keep the settings window open and drag it. "Reset" puts it back.

## 0.4.5 – December 2026
- Colours on your game bars even when the Divine Flow bar is hidden: guidance keeps running for them while the option is on. Off and bar hidden, the add-on computes nothing.
- General tab: "Reset the bar" moves to the end of the column, after the checkboxes.

## 0.4.4 – December 2026
- New: the same colours on your own action bars (green = suggested, blue = next, orange = to watch, red = missing blessing, aura or Cleanse), where you placed the same spells. Blizzard bars, Bartender4, Dominos and ElvUI. A coloured frame is laid over the button without touching it. Option "Colours on my game bars too" (General tab).
- New: bar display "Always" or "Combat only" (General tab). In combat-only mode, the game itself shows it when a fight starts.
- New: "Show / hide the bar" key (Keys tab), which also works in combat.
- New: "Reset" button next to X on the bar: default position and size.
- Big "Now" icon: the suggested button's key is shown large, centred, in gold with a black outline. The "Watch" Righteousness button shows its key too.
- Guide: the six situation sections are open by default (including "Common mistakes" and "Playing without the add-on", specific to each situation); the common sections come under the heading "Basics common to all situations", folded. Echoes only show for Retribution; new "Threat in Protection" section.

## 0.4.3 – December 2026
- Fixed: in combat, the echo line and the Cleanse alert only showed after the fight.
  - Echoes: a count read before the fight was reused although it is stale after the first swing. In combat only a count kept during the fight counts; otherwise the line shows.
  - Debuffs: in combat the game refuses the usual reads. New method: each aura appearing on you is tracked by its instance ID, and the game tells for each whether you can dispel it. A "yes" from any method wins.
- New: the step to watch shows on the 3rd line, in orange and at the "Now" size: "At 3 echoes: press [icon] Seal of Righteousness (key)". On its left, a clickable Seal of Righteousness button (bright and outlined in orange when you should watch the echoes, dimmed otherwise). It is allowed in combat because its spell never changes. "Next" then moves to the 4th line.
- After Righteousness: "One hit under Righteousness, then [icon] Seal of Command (key)".
- Removed from the bar: the "-", "+", "100 %" buttons (size changes freely by the corner); they stay in the settings window. The utility bar gets the full width.
- Steadier bar dragging: the game no longer saves its own position on top of the add-on's (the two conflicted on reload), a resize left running is stopped before moving, and the position is kept by the top-left corner.
- /sdf diag: debuff detection methods and their answers.

## 0.4.2 – December 2026
- The text under the buttons (Now, reason, Next, Watch) now follows the bar size: its font grows and shrinks with the buttons instead of being cut off.
- Big "Now" icon: shows the key of the suggested button (the same as on the bar). It cannot cast the spell itself: the game forbids an add-on from changing a button's spell in combat.
- Header: Settings button left of the "Divine Flow" title, slightly larger, with the zoomed hammer icon (easier to see).
- Debuff you can remove: the Cleanse alert also shows in the centre of the screen (at most every 6 seconds), besides the red button and the message.

## 0.4.1 – December 2026
- Fixed: the "Watch: at 3 Echo of Command" line never showed in combat. The game answers "no echo" to the lookup by spell ID even with 3 echoes on screen; the add-on took that as "0 echoes". In combat only an echo instance actually found counts now; otherwise the count is unknown and the line is shown.
- Fixed: squares before the guide titles (the game font lacks "▼ ▶"); replaced with the gold arrow of the dropdown lists.
- Fixed: overlapping numbers on buttons on cooldown ("125", "563"): the game's built-in countdown was drawn over the big timer; it is hidden.

## 0.4.0 – December 2026
- New: full guide in the "Situations" tab. For each situation: when to pick it, the idea, each spell step by step and why it sits there, what to watch yourself, common mistakes and the rhythm to learn to play without the add-on. Plus a common part: seals and Judgement in Forever, Unsealed Wrath and echoes, blessings, auras and Cleanse, reading your screen.
  - Real spell icons; on hover, the game tooltip (exact text, client language).
  - Sections open and close with a click; area scrolled with the mouse wheel, with a position marker.
  - Spells not in your spellbook greyed out and flagged automatically (talent, level, or other spec with dual spec).
- New: "Watch" line under the buttons when the game hides the echo count in combat: "at 3 [icon] Echo of Command, switch to [icon] Seal of Righteousness (key)", and the Seal of Righteousness button outlined in orange. Shown only with the Unsealed Wrath talent.
- After switching to Seal of Righteousness: the add-on waits one swing of your weapon ("one hit under Righteousness, then reapply Command", Command button in orange) before suggesting Seal of Command.
- Removed: Sanctity Aura (removed from the game in Forever); Devotion Aura replaces it on the Retribution utility bar.
- New: Holy Wrath suggested in "Several enemies" against undead or demons (the button was on the bar but never suggested).

## 0.3.12 – December 2026
- Fixed: "switch to Seal of Righteousness" suggested before 3 stacks. When the client refuses to list your buffs in combat, 0.3.10 took the first aura appearing under Command for the echo; a debuff or weapon proc skewed the count. That estimate is removed: without a reliable count no swap is suggested and the "at 3, switch to Righteousness" reminder is shown.
- New: Cleanse flagged (red button on the utility bar and first message) when a debuff you can remove is on you (poison, disease, magic). Uses the game's filter that keeps only debuffs you can dispel, with three read methods in case one is refused in combat.
- /sdf diag: "Debuff to remove (Cleanse)" line.

## 0.3.11 – December 2026
- Fixed: load error "Attempt to register unknown event LEARNED_SPELL_IN_TAB" (event missing on WoW Forever, now ignored).
- /sdf diag: aura events received in combat (added, updated, removed, unreadable), echo found or estimated, and a trace of echo stacks during fights, to check the counter afterwards.

## 0.3.10 – December 2026
- Fixed: "Reapply Seal of Command" in combat while the seal was up. In combat the client sometimes refuses to list your buffs (error instead of hidden values); the add-on read the empty list as "no seal". It now keeps the seal tracked from your casts.
- Echoes of Command when the client also refuses to identify them: a new aura appearing under Seal of Command with no cast just before is counted as the echo (shown as estimated in /sdf diag).
- Readable name but hidden count: no more made-up "1 stack".
- /sdf diag: "Last combat read" (auras read, client refusal) to check what the add-on sees during a fight.

## 0.3.9 – December 2026
- Fixed: repeated error "isFullUpdate (a secret boolean value)" on every buff change in combat. The client hides this field too; it is now read safely. The Unsealed Wrath stack counter finally works in combat.
- Removed: the combat log probe. On WoW Forever the client blocks it (popup "has been blocked from an action only available to the Blizzard UI" at login) and sends no events. The popup no longer appears.
- /sdf diag: also shows whether the stack count is hidden in combat.

## 0.3.8 – December 2026
- Unsealed Wrath stacks (Echoes of Command) counted in combat although the client hides the number:
  - the echo is found by its spell ID, learned out of combat the first time you have it;
  - each new stack reported by the game counts as one (max 3); the counter resets when the echo is consumed or expires (15 s);
  - at 3 stacks, "switch to Seal of Righteousness" is suggested again in combat.
- Seal of Righteousness button: stack count bottom-left and a green glow at 3 stacks. If the add-on cannot count, the game itself draws this number and glow from the hidden value.
- Combat log probe: the add-on checks whether it can read it on this client and uses it to count stacks if so. If the client blocks access, the probe is disabled for this character (the game message appears only once). Result shown in /sdf diag.
- /sdf diag: tracked stacks and their source, combat log status.

## 0.3.7 – December 2026
- Fixed: in combat the client hides buff names, stacks and durations and spell cooldowns. The add-on lost your seal ("Reapply Seal of Command" while it was up) and thought every spell was ready. State is now tracked another way:
  - buffs read out of combat stay recognised in combat by their instance ID, which is never hidden;
  - your own casts (spell ID visible in combat, otherwise the bar button clicked): active seal and its duration (Judgement no longer consumes the seal in Forever), cooldowns, judged Crusader or Wisdom, stuns;
  - cooldowns and durations read out of combat are saved per character, with the game's base cooldown as fallback.
- Seal with less than 3 s left: suggested again.
- Unsealed Wrath stacks hidden in combat: the swap to Righteousness is no longer suggested blindly; a reminder is shown ("at 3, switch to Righteousness").
- /sdf diag: hidden values seen, tracked seal, last tracked casts, learned cooldowns.

## 0.3.6 – December 2026
- Timers: minutes are shown without "m" ("13" instead of "13m"), like other in-game timers; "h" stays for hours.

## 0.3.5 – December 2026
- More visible timers: a large white outlined number in the centre of the icon (cooldown first, otherwise remaining seal, blessing or aura duration), sized to the button, and an orange gauge under the button that drains with the effect.

## 0.3.4 – December 2026
- Fixed: with no target, blessings went to the nearest ally (the game's soft target) instead of you. Helpful spells (blessings, Blessing of Protection, Freedom, Cleanse, Lay on Hands, Flash of Light) now go to your friendly target if you have one, otherwise to you. Auras, seals and attacks are unchanged.

## 0.3.3 – December 2026
- Timers on buttons: remaining cooldown in the centre (tenths under 10 s), remaining duration of the active effect at the bottom (seal, blessing, aura, Righteous Fury, Holy Shield, Templar's Bulwark…) with a draining gold gauge.
- "Timers on buttons" setting (Settings > General), on by default; timers hidden on buttons that are too small.

## 0.3.2 – December 2026
- Close button at the top right of the bar (reopen with /sdf or the minimap button).
- Top strip reserved for moving the bar ("Divine Flow" title); the Settings button moves there.
- The bar shrinks much further (down to 120 × 44): smaller margins and gaps, then the specialisation, situation list, arrows, text lines and utility bar hide when space runs out; the 8 buttons always stay visible.

## 0.3.1 – December 2026
- Fixed: "Internal error: Engine.lua:26" in game, guidance blocked. The client returns secret values (health, some auras) that cannot be used in arithmetic. Every value read from the game is now checked: a secret value is ignored instead of blocking guidance.
- Hidden target health: Hammer of Wrath is suggested only when the game makes it usable (target below 20 %).
- Emergency bar: message when your own health is hidden by the game.

## 0.3.0 – December 2026
- Fixed: guidance did not show in game (no highlighted button, empty text lines). Clearing cooldowns used a function missing from the client; each button is now handled separately and any error is shown on the bar (send it with /sdf diag).
- Free resize: drag the bottom-right corner (out of combat, bar unlocked). Buttons, lists, text and utility bar adapt; size is saved. "Reset bar position" also restores the original size.
- Adjustable transparency in Settings > General > Appearance: bar background (0–100 %) and whole bar (20–100 %).
- More visible guidance: large icon of the suggested spell next to "Now".
- Utility bar: only one blessing and one aura recommended (Retribution: Might, or Wisdom when mana is low; Sanctity Aura if learned. Protection: Kings, Retribution Aura). Each button's tooltip says what it is for, whether it is recommended, and that only one of your blessings fits on a target.
- New, more readable logo and icon (Aurelia in red, black and gold armour; two-handed hammer).

## 0.2.2 – December 2026
- New logo (Aurelia as a paladin, shield and hammer, purple and gold): minimap button, bar Settings button and add-on list icon, large medallion at the top left of the window (as in the other Shadsun add-ons), logo in Escape > Options > AddOns.
- Install and update from the Shadsun Gold Lens app (Divine Flow page).

## 0.2.1 – December 2026
- Fixed: the bar stayed empty (situation "0", no buttons) and "<" / ">" raised a Lua error. The Forever client has no SetFrameRef method, so building the bar stopped. Frame references now go through Blizzard's SecureHandlerSetFrameRef; "<" and ">" use the bar (their parent) directly.
- The specialisation saved by the 0.1.0 draft (Protection by default) is no longer kept: back to automatic from talents.
- The situation list no longer shows "0" when no page is chosen yet.

## 0.2.0 – December 2026
- Complete rework of the 0.1.0 draft (static cheat sheet) into a combat bar added next to the game's action bars, without replacing them.
- 8 situations: Retribution (Elite / boss, Solo / levelling, Several enemies, Control) and Protection (Single-target tank, Pack tank, Take aggro back, Emergency), based on the Wowhead WoW Forever 1.60.1 guides.
- Clickable, bindable buttons (Escape > Key Bindings > AddOns, or the Key bindings tab): 8 situation buttons, 8 utility buttons, previous / next situation. Keys work in combat.
- Situation picked from a dropdown out of combat; in combat with "<" and ">" or their keys (game secure handler).
- Live guidance: suggested button in green, next in blue, reason shown, cooldowns, range and missing mana on buttons; centre-screen alerts (3 Unsealed Wrath echoes, Righteous Fury missing, low health, target on an ally).
- Utility bar: blessings, auras, Cleanse, Blessing of Protection, Lay on Hands; red marker when an aura, a blessing or Righteous Fury is missing.
- Automatic specialisation from talents, or picked manually.
- Shadsun-style settings window: General, Key bindings, Situations (priority list of each situation) and Diagnostics tabs; Size - / + / 100 % buttons; minimap button; Escape > Options > AddOns entry; French and English.
- Unlearned spells are left off the bars; the diagnostic report lists what was found in the spellbook.
