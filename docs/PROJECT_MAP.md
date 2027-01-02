# Alien Food Court project map

2027-01-03 · ramen-1. Rojo build and 348 Studio assertions passed. Concurrent clients, mobile and live saves remain unverified.

## Runtime layout

Paths below are relative to src, with .luau omitted. Main scripts are entry points. Other Luau files are required modules. The three mappings come from ../default.project.json.

```text
StarterPlayer.StarterPlayerScripts.Client -> PlayerScripts
  Main.client -> PlayerGui, local Workspace.AFC_LocalVisuals, camera and sound
       | StationAction, StartShift             ^ ShiftUpdate
       v                                       |
ReplicatedStorage.Remotes   +   Shared definitions   +   CustomerRigs
       |                                       ^
ServerScriptService.Server                     |
  Main.server -> ShiftService -> PlotService -> Plaza, Restaurant -> Workspace.OrbitalPlaza
                    +---------> per-player Kitchen -> OrderService, ScoreService
                    |              |
                    |              +-- snapshot with ordered feedback
                    v
                 DataService -> AFC_Profiles_v1
```

### Shared world and counter access

Client/ThemePicker opens for profiles without a confirmed theme. Returning owners use Customize in the plaza. Client/StallEditor stages one choice per category and the display name locally. Client/StallView, Shared/StallKit and Shared/StallThemes render the same geometry in private previews and replicated plots. Shared/StallCatalog contains all 110 entries. Only the four free themes and items with supplied models can be equipped. See [model integration](stall-customization/README.md).

ShiftService checks ownership, Idle state, rate and profile before calling Server/StallOrders. The server validates categories, model availability, balance and displayed cost. It filters changed names for public display, rechecks after yielding, and updates via DataService.update. PlotService replaces only the facade and uses the saved preference when a visitor receives a plot. Profiles store stallIntroduced, stallTheme, stallName, stallOwned and stallEquipped. Legacy profiles with a saved theme skip onboarding. Temporary profiles have no persistence.

Server/ShiftService.start builds Server/PlotService before registering players. Server/Plaza builds the shared station at Y=100. Plaza.plotFrame rotates five local frames around the central planet. Server/Restaurant builds a starter burger stall per plot at local Z=-55 and puts seating along the sides. Space around X=±23, Z=-56 is reserved for future stalls. The concept images under docs/orbital-concepts are design references only.

PlotService assigns a free plot on join, updates the owner sign and PlotIndex attribute and places the character near the numbered entrance after spawn. Assignments are transient. Disconnecting releases the plot to the first waiting visitor. This does not change the Roblox experience's player limit. Only one stall per plot is functional.

Client/Main.client attaches a local ProximityPrompt to the owned AFC_Counter tag. StationAction enterCounter has no target ID. The server resolves ownership and checks Idle state, living character, approach side and distance. It anchors the owner behind the counter. ShiftUpdate.atCounter switches input, HUD and camera to the assigned counter in the shared plaza. Restaurant uses StallThemes for the open-sided stall, lit posts, canopy and wide worktop for cooks and plaza visitors. Scene hides the owner locally. Order cards and food preparation remain private. Chat is hidden during Service and restored afterward. PlotService replicates queue markers and reserves up to four dining spots per stall. Client/Dining animates guests and ambient diners against server time at the real tables. Background diners wait for the server’s randomized R15 pool and change appearance between visits. Client/Face uses front-facing SurfaceGuis with depth testing. Other players can see the avatar in the booth. StationAction leaveCounter only works in Idle. Continue from Results first. Returning restores walking and the normal camera.

### Join and presentation

1. Server/Main.server requires Shared/Config, Server/CustomerRigs, DataService and ShiftService. Requiring Shared/Remotes creates the RemoteEvents on the server and waits for them on the client. Main runs Tests/RunAll when DEBUG_LOGGING is enabled, starts DataService, starts the asynchronous rig build and starts ShiftService. The test result is printed, not enforced as a startup gate.
2. DataService handles existing and joining players. GetAsync reads `p_<UserId>`, fills missing defaults and handles retired upgrade refunds. Counter Space has one level for a four-customer late-shift cap. Legacy level 2 profiles keep level 1 and receive 5,000 credits once on load. New profiles start on day 1 with burger, pizza and three menu slots. Failed access/load uses temporary defaults with saving disabled. Look for PROGRESS NOT SAVING. ShiftService independently creates a solo Kitchen and can send an initial snapshot (a copy of current game state) before profile data arrives.
3. DataService.onLoaded triggers protected offline settlement and a fresh push even if settlement errors. ShiftService checks UTC daily rollover when preparing profile state. Shared/OfflineDefs uses Config and ShopDefs, recent earnings and elapsed time since lastSeen. Eligible earnings accumulate in pendingOffline until claimed. The configured cap is eight hours.
4. Client/Main.client wires Scene, FoodStack, Audio, Customers, UI, SettingsUI, ShopUI and DraftUI. UI constructs PlayerGui.AlienFoodCourt, including service controls, daily and offline panels. The client subscribes before requesting sync. Loading waits for rig availability, polls Ready with a timeout and attempts mesh/texture preload. This is independent of profile readiness.
5. Server/CustomerRigs uses CatalogSource and Shared/AvatarPool for avatar assets. MarketplaceService checks asset metadata. Client/Customers clones replicated rigs or falls back to procedural visuals. Alien, Face and NpcAnimator support appearance and motion. Scene controls the local set and camera. FoodStack renders the plate. Audio uses Shared/SoundDefs. No mapped Workspace, StarterGui or ServerStorage assets. Studio-only additions, published settings and asset permissions remain unknown.

### Communication and client state

Shared/Remotes and Server/ShiftService are the contract. The comment about StartShift having no payload is stale.

| Event | Direction | Contents and handling |
|---|---|---|
| StartShift | Client to server | Requires a loaded profile, counter session and action budget. Optional array of dish IDs. Idle validates unlocks, deduplicates, caps and falls back to owned dishes. Results closes to Idle. Service does not restart. |
| StationAction | Client to server | Table with action. sync, chooseTheme(id), customize(selection, name, total), select(slot), selectOrder(orderId), ingredient(key), pizza(orderId, stamp, op, ...), ramen(orderId, stamp, op, key), scrap, serve, searStart, searEnd, acceptChore(id, deadline), chore(startedAt). Server checks the envelope and budgets 20 actions per second per player. Individual guards vary. |
| StationAction | Client to server | buy(kind, id), settings(values), claimDaily(index), collectOffline. Debug actions endShift, skipShift(count), grantBoost(effect, seconds), away(hours). offlineStatus uses the logging flag. |
| ShiftUpdate | Server to owning client | Kitchen state, orders, plate, times, pendingChores, chore, score, results, conditions, optional profile view and events. Immediate action responses plus nominal 10 Hz during Service and Results. Idle relies on explicit pushes and roughly one per second while boosted. |

Main.client handles events against the previous snapshot before swapping it, so the departing plate can animate correctly. It applies saved settings and updates visible panels, HUD, customers and stack. RenderStepped handles local timers and motion. Client/Settings.changed is a local BindableEvent for settings consumers including Audio and SettingsUI. No RemoteFunction, BindableFunction, MemoryStore, pass, developer product, receipt, badge or analytics implementation found in the mapped code.

## One day

1. **Draft.** E opens DraftUI. Confirmation sends StartShift. ShiftService.loadoutFor combines unlocks, upgrades, boosts, weather and prior menus. Shared/HypeDefs uses Config, phase and dish tags to adjust arrival rate. The server records the chosen menu at start. Purchased patience and duration change play conditions. Earnings bonuses multiply cash only.
2. **Arrivals.** Kitchen.tick uses server time. Morning, afternoon and night change hype. The spawn gap is the difficulty interval divided by hype with a lower bound on the divisor. Queue capacity is the smaller of loadout slots and a 2/3/4 progression. OrderService draws a shuffled menu bag, avoiding immediate repeats at bag boundaries when possible. Shared/DishDefs defines 15 dishes including the starter. Required components always appear and each optional component has a 55% roll. The ticket exists before the client depicts the customer.
3. **Assembly.** Select 1–4 or click a ticket. Follow the displayed sequence using QWERT/ASDFG. Switching tickets drops partial assembly. X scraps. Wrong keys currently reject with a 0.45 s lockout. For a burger with cheese alone as an extra, Q A S W builds bottom bun, patty, cheese and top bun. Space asks Kitchen.serve to check the build.
4. **Cooking.** Kitchen calculates counter arrival from queue distance and walk speed. Order createdAt marks the start of patience at the counter. The server rejects selection before arrival and Customers hides tickets until the local guest has stopped in a slot. Fries require prep then Space to start their own timer. Reselect and press Space when ready. Early collection while cooking does nothing, burnt collection fails. Grill dishes use a timed hold and release after prep, then Space. ScoreService takes the worse of cooking and patience grades where applicable. Patience fraction drives ordinary grading, despite timing fields in DishDefs.
5. **Interruptions.** Kitchen counts successful sales each shift using thresholds in Shared/ChoreDefs. Every three plated meals require dishes, every two fried or boxed orders require trash and every six customers require toilet cleaning. Shared/ShopDefs adds two earned-cash upgrades per chore in the existing upgrades table. Missing keys default to zero. Each capacity level adds one sale between tasks. Each ease level removes one plate, bag or stain and reduces scrubbing by two thirds of a second for dishes or half a second for the toilet. Both start at 2 seconds. Client/ChoreBubbles shows one 10-second countdown per due type. Kitchen validates the clicked deadline and pauses other countdowns during the active minigame. A missed countdown or failed minigame resets the combo. Extra batches wait behind their type, including after closing. Client/UI delegates to Client/ChoreView. Client/LoadSprite decodes the shared two-icon ChoreIconPixels texture for dishes and toilet from the neon PNG in Chore-Icons. Client/Airlock loads the bundled Client/TrashBagPixels sprite once into an EditableImage, with a simple GUI fallback if image creation is unavailable. It also draws the step lights and animated hatch. Only dragging from the bag into the hatch counts. Each interruption has a close-up view with up to three dishes, a stained bowl or bags to drag into the airlock. Mouse and touch use one active pointer. Cleaning time accrues over nearby stains. ShiftService blocks new cooking actions while the chore is active but accepts sear releases. Kitchen checks the start stamp, minimum scrub time and deadline, then handles stats and missed-chore penalties. Expired customers leave the queue.
6. **Reward example.** At five seconds of a base 20-second ticket, three quarters of patience remains, above the 55% Perfect cutoff. With no prior combo, 45 × 1.5 rounds to 68 points. Kitchen.award applies the prior multiplier, updates combo to 1, banks any flat tip, emits graded and removes the ticket. Perfect and Good advance combo, Sloppy preserves it and Fail resets it.
7. **Settlement.** At 90 base seconds arrivals stop. Existing tickets and outstanding chores must resolve before Results. The shared ShiftService tick detects Service changing to Results and calls settleShift once. Cash is rounded total score × cash multiplier × 0.25, then flat tips are added. If 68 is the entire score with no modifiers, this pays 17 cash. The server updates shifts, served count, best score, day, recent earnings and daily progress, clears day conditions and requests a save. E closes Results. No mid-shift resume path found.
8. **Between days.** Shared/DailyDefs uses Config for UTC goals and individual prize rolls. Claims award cash or boosts. Online boost time also runs between shifts. Shift bonuses are sampled at start. ShopUI requests purchases while Idle. ShiftService checks ShopDefs prices, balance, ownership and levels, mutates the profile and calls save. Settings changes use the profile update path.

### Persistence

Server/DataService.update marks changes dirty. A 60-second presence loop refreshes lastSeen in memory. Dirty profiles autosave every 120 seconds. Writes stamp lastSeen and use UpdateAsync with retry handling. PlayerRemoving saves and releases the profile. BindToClose attempts parallel saves. Temporary profiles skip writes. A successful in-memory reward alone does not prove a durable save.

## Risks and unfinished work

- **Release controls.** Shared/Config enables DEBUG_COMMANDS and DEBUG_LOGGING. ShiftService checks the former without a Studio restriction for the four mutating commands. Client/Main.client also binds Backspace separately. A deployed copy could grant real progress through testing tools.
- **Persistence and responsiveness.** DataService.save returns the local record without merging the previous value despite its comment. No session lock found. Overlapping sessions risk stale writes. ShiftService waits for saves inside its shared tick, so delays can affect other players. Even rejected purchases with valid string fields reach save.
- **Input.** Main.client routes keyboard, mouse and touch holds to searStart and searEnd. UI highlights the hold key after prep and labels fryer actions by cookState. Device playthrough still needed.
- **Validation.** Kitchen.clearChore checks timing and task identity. Actual pointer movement and individual bag throws are still client-reported.
- **Future work.** Rebirth has a counter and hype input. No reset action found. PLAN-flyers.md describes future flyers. README mentions check-ins, achievements, pets and co-op. No corresponding playable paths found. No explicit TODO/FIXME markers found in src. Guard against drift between duplicated client prompts and server state checks. The older README touch claim and some module comments need the qualifications above.

## Verification in Studio

Follow [AGENTS.md](../AGENTS.md) for build and sync. Use a separate test experience for real writes.

With DEBUG_COMMANDS enabled in Studio Play, open CHORE LAB next to the plaza settings button. Client/ChoreLab runs Client/ChoreView locally without sending actions or granting rewards. Cycle ease levels 0–2 and toggle the timer, then select any task. Check that a short drag resets the bag, all hatch drops light steps, and the final checkmark returns to the menu. Use × to cancel. Closing the lab restores counter prompts. Test timed expiry and retry. The lab is hidden at the counter and unavailable outside Studio.

1. Play with DEBUG_LOGGING enabled. Look for `[tests] all ... assertions passed` and server/client ready in Output. Server/Tests/RunAll invokes ChoreTests, DailyTests, HypeTests, OfflineTests, ShopTests and MultiplayerTests through Runner. MultiplayerTests uses eight simulated players, detached restaurant models and two kitchens to check counter access, ticket and event isolation, and plot reassignment. It bypasses ShiftService, real spawning, replication and network timing. Keep the two-client check below.
2. Confirm a theme and check the other client sees the change only on confirmation. Leave the counter and open Customize. Rotate, preview and cancel, then equip a different theme and confirm. Test a filtered name and verify a saved rejoin skips onboarding in a published test place. Check loading clears at the numbered plot. Walk to your counter, use Open kitchen, check day and cash and verify settings panels block E. Draft burger. Serve the actual ticket quickly. Check grade, combo, plate reset and customer departure. Try a wrong key, scrap, switch and let a ticket expire. With no upgrades serve six burgers. Check dishes after three and both dishes and toilet after six. Pick either and verify the other countdown resumes afterward. Serve two fries to trigger trash. Try capacity and ease upgrades separately and verify counts after a rejoin. Verify idle holds and off-target movement give no progress. Miss one chore and check the combo penalty and restored cooking controls.
3. Leave a last ticket open at zero. Check arrivals stop, finish the ticket and verify one payout, one day increment and daily progress. Continue, buy an affordable dish and rejoin. Verify balance, unlock, settings and day. In an API-disabled test verify the temporary warning instead.
4. With fries and steak unlocked, test fries Q W then Space, reselect after ready and collect. Repeat through burn. Compare action label and readout. For steak use Q then hold W to the target, release and serve. Repeat in touch emulation without a keyboard. Slide off the key before release and check that a second finger cannot end the hold.
5. Use Return to Plaza between shifts and verify camera, movement and re-entry. In a two-client Studio session check distinct owner signs, no interaction prompt at another owner's counter, independent shifts and release on disconnect. Watch the second player's timer and arrivals while the first settles. For offline testing use a saved positive shift, leave and return after an eligible gap, collect once and rejoin to check for duplicate credit.

No additional place export is needed to follow the mapped loop. To audit unmapped content, compare a Studio Explorer export or a sanitized .rbxlx from the intended place with these mappings. Git ignores place files.

## Pizza station

Pizza is a free starter for new and reconciled profiles. Draft Pizza alone to test it. OrderService adds ten seconds of patience (30 seconds total before upgrades) and picks mozzarella plus one to three extras. Kitchen routes pizza actions to Server/PizzaStation and ticks the oven while other orders are active. Shared/PizzaRules validates normalized board samples and cut angles. Client/PizzaView owns the board. Client/StationUI shares the oven and pot timer list.

- Drag over 85% of the board. Partial sauce strokes are local and reset on leaving the board. Completed stages stay on the ticket.
- Tap requested toppings or press Q/W/E/A/S/D. Bake with the action button or Space. X returns to the queue.
- Switch tickets during the three-second bake. With hands free press Space to collect the ready pizza nearest to burning. Alternatively reopen via the timer and take out within 1.5 seconds for perfect oven timing. Five seconds late burns the pizza. Discard a burnt pizza to fail that ticket.
- Hover to preview a diameter through the cursor and center. Click or tap three times at angles at least 20 degrees apart, then serve. Verify one trash box, zero dishes and one toilet customer. Check wrong toppings, duplicate cuts, timeout and switching on mobile too.

### Pizza visuals and optional Tripo replacements

[Studio preview](pizza-preview.jpg) · Client/PizzaModels builds local ViewportFrame layers on demand. PizzaView reuses unchanged layers, maps sauce coverage onto the dough, and passes the three cut angles into the open box. The default box lid animates when it appears.

Place Models directly inside `ReplicatedStorage.PizzaAssets` in the test place. Keep imported files separately when replacing a temporary Rojo build. Names are case sensitive. Each viewport overlays its models at the same identity pivot, Y up, with top-down framing for prep and cutting, and separate camera angles for the oven and box. Use a seven-stud pizza diameter. Base sits at Y=0, sauce at 0.47, cheese at 0.55, toppings near 0.7 and cut lines at 0.92. Preserve relative offsets from the common pivot for topping layers.

| View | Model names |
| --- | --- |
| Dough | Board, Dough, Sauce |
| Toppings over dough | mozzarella, pepperoni, mushroom, pineapple, olives, ham |
| Baking | Oven plus the pizza layers |
| Cutting | Board, BakedPizza |
| Boxed | Box, BakedPizza |
| Side slot by stage | SauceBowl, Cutter |

Each supplied Model replaces just its named layer. Keep BakedPizza free of sauce and toppings because the order supplies those independently. Test the full order and check rendering cost on mobile after swapping models.

## Ramen station

[Studio preview](ramen-preview.jpg) · Ramen keeps its shop unlock. Temporary Studio profiles with debug commands enabled may draft it immediately. Base patience starts at arrival and lasts 20 seconds for regular tickets, 30 for Pizza and Ramen, plus upgrades.

- Press B or tap Boil All to start all arrived, unstarted Ramen orders together. Tap Space once per ready basket with hands free or while viewing a pot or unstarted broth. Oldest ready basket goes first, with ticket order breaking ties. The first lifted bowl stays open and the others have Add broth buttons. Patience continues while bowls wait.
- Selecting Ramen starts a five-second boil. Switch tickets and return by clicking its timer. Lift with Space or the button. Server/RamenStation grades the lift and tracks broth using server time and Shared/RamenRules.
- Once all ready baskets are lifted, hold Space or Pour and release in the green zone. A full pour takes 2.4 seconds and overflows automatically. The worst grade from patience, noodles and broth determines payout on the 160 base value.
- Pick requested toppings with Q/W/E/A/S/D or tap. Serve with Space or the button. Verify one bowl and one customer count.
- Client/RamenView owns input and timing feedback. Client/RamenModels builds local pot, continuous noodle strands, broth, ladle, toppings and tray. Check touch release and performance on mobile.
