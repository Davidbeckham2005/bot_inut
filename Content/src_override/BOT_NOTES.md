# InuYasha Bot Notes

## Active features

The in-game panel exposes only:

- Daily tasks: claim available task credits and daily reward boxes.
- Optional one-key daily task completion. This is disabled by default and may consume in-game currency.
- Automatic daily-task polling, enabled by default with a 60-second interval.
- Free reward sweep: online rewards, continuous sign-in, login-day diamond milestones, level gifts, completed timed tasks, monthly sign-in, reward-center and guild reward mail, eligible success-target rewards, claimable dinner stamina and VIP welfare, and attained guild-build milestones.
- Optional Arena one-key challenge: disabled by default; each batch consumes stamina for five attempts and never buys stamina.
- Manual "Quét mảnh" sweeps eligible hero-fragment stages from low to high. It requires the stage's full-star clear, remaining daily attempts, available stamina, and existing one-key sweep tickets; it stops at zero stamina, never buys diamonds or resets attempts, and can be stopped from the same button. A single completion dialog reports the number of sweeps and why the run stopped.
- Manual "Quét ải thường" sweeps all eligible fully-cleared normal stages from low to high, using existing one-key sweep tickets only. Each request is capped by current stamina and stops before sending if stamina cannot pay for another attempt; the summary reports stamina, server-reported or estimated EXP, and level progress before/after.
- Manual "Quét quà ngay" control runs the same free-reward sweep on demand.
- Floating "EXP 0 VIT" button claims already-earned daily task credits/boxes and runs the free reward sweep. It never completes unfinished tasks or starts a battle, so it does not consume stamina.
- The "Mở bảng chốt quà" control opens the auction panel and starts polling for Thể Lực (ID 6) and/or Hoạt Lực (ID 12). Closing the panel stops auction polling and exits the auction session if needed. The manual "Chốt ngay" buttons and multiplier/final-buy controls remain available in the panel. The panel continuously shows the estimated Auction Token and diamond cost for the next bid.
- Auction bids have no fixed total diamond cap. The bot still checks that the player has enough diamonds for each bid, saves each requested amount before sending, and conservatively keeps that amount reserved after an ambiguous or failed response. A changed end time does not reset tracked spend while a previously tracked target bid remains visible.
- Global battle speed control, x1 through x10.

Continuous auto-combat and leaving a battle are not available from the active panel or started at startup. The Mộ Thần Binh automation is hidden from the active panel; manual fragment sweep and normal-stage sweep remain available. The BOT panel arranges its controls in two columns.

## Auction handoff for the next agent

Implementation lives in [`bot.lua`](./bot.lua); the mock regression coverage is in [`tests/bot_runtime_test.lua`](./tests/bot_runtime_test.lua).

- **Lifecycle and targets:** `Bot.setAuctionAutomation(true)` is triggered by opening the auction panel. It gets/enters the auction, then polls auction info; closing or stopping the panel disables auto mode and sends `ExitAuction` if the bot entered. Auto mode targets only selected IDs 6 (stamina item `16030006`) and 12 (activity item `16030008`), after checking the matching shop config and Auction Token model `16050078`.
- **First bid vs. competition:** For each selected item in the response, if the player is not the leader and its saved last-bid price is zero, the bot sends a first X1 bid. Later outbids require a non-leader, a current price higher than that saved bid, and time remaining within the configured final window. The configured multiplier X1-X10 applies to later bids, not the first X1 bid. The separate “Chốt ngay” buttons are manual requests and can bid outside this window using the selected multiplier.
- **Price and currency calculation:** The increment step is `basePrice * biddingLadder / 10000`; the target price is current price plus one or more steps. When enabled, available Auction Tokens are used first (up to the target price), with the remainder converted to diamonds using the configured exchange rate. There is no total diamond budget cap; each request is checked against the player's current diamond balance. Seed bids are real bids and can spend either currency.
- **Polling:** `auctionPollInterval` defaults to 15 seconds. Polling shortens to 3 seconds near the configured window and 1 second closer to it; in the last `window + 5` seconds the fast-poll gate permits calls on the game tick. After a successful seed, an immediate refresh is scheduled so the other selected item can be seeded without waiting for the ordinary interval. Each info refresh sends at most one bid and returns after sending it.
- **Saved state and event changes:** `autoAuction` is transient and reset at startup. `auctionBudgetEndTime`, `auctionSpentDiamonds`, `auctionLastVitBidPrice`, `auctionLastStaBidPrice`, and pending-bid fields are persisted in `bot_config.json`. Before sending, the requested diamond amount is reserved and the pending target is saved. A successful response saves the bid price and clears the pending fields. Status `-3444` (bid lost a price race) releases that request's reservation and schedules a refresh/retry; other failed or ambiguous responses conservatively keep the reservation and stop auto mode. A changed event end time resets spend/history only when old tracked bids are no longer visible; otherwise it retains the reservation to avoid accidentally forgetting a live bid.
- **Controls:** The panel lets the user set a non-negative whole-number final-buy window (0 disables post-seed competition), cycle the automatic multiplier X1-X10, and manually bid on either selected item. Preview cost is based on the latest displayed price, current token inventory, exchange rate, and multiplier. Config changes are persisted; invalid input or save failures are reported in the bot log/UI.
- **Validation and caveats:** From `Content`, run `npm exec --yes --package=fengari-node-cli -- fengari src_override/tests/bot_runtime_test.lua`. The harness verifies immediate X1 seeds on both targets, no competitive bid outside the configured window, an X10 bid inside it, and price-race retry/accounting. These are mocks only: live server price/refund semantics and the in-game panel still need confirmation. Do not treat `auctionSpentDiamonds` as a user-configurable spending cap.

## Loading

`Content/src_override/main.lua` starts the game and then loads `Content/src_override/bot.lua`. The loader logs success or failure to `inuyasha_boot.log`. The bot appends runtime messages to `bot.log`.

The floating BOT tab is reattached to the active scene by the bot's 0.5-second tick. Daily-task, reward-sweep, and opt-in Arena timers are handled by the same tick.

## Configuration

`bot_config.json` stores:

- `autoDaily`
- `autoInterval`
- `completeAll`
- `autoRewards`
- `autoRewardInterval` (default 600 seconds)
- `autoArena`
- `autoArenaInterval`
- `autoAuction` (transient state; reset at startup and controlled by opening/closing the auction panel)
- `auctionPollInterval` (default 15 seconds; polling accelerates near the end of the auction)
- `auctionFinalBuySeconds` (default 5 seconds; user-entered non-negative whole number, 0 disables post-seed competitive bidding)
- `auctionUseTokens`
- `auctionTargets` (default `[6, 12]`)
- Per-event auction spend and last-bid state used to track submitted bids and avoid bidding while already leading
- `battleSpeed`

The old `xzyySpeed` value is used as a fallback when `battleSpeed` is absent.
The reward sweep only claims server-reported available rewards. Monthly sign-in only claims the current free day and never uses paid make-up. Guild-build rewards are claimed only for reached milestones the server has not marked received. The EXP-only button claims available rewards without attempting to complete tasks or enter a battle. Auction estimates use the configured exchange rate and current Auction Token count; live server-side refund/cost behavior is not verified by the mock harness.

## Validation

From the `Content` directory, run `npm exec --yes --package=fengari-node-cli -- fengari src_override/tests/bot_runtime_test.lua`. The harness stubs game APIs and `HttpRequest`, so it never contacts the game server. Tests cover fragment and normal-stage sweep ordering, ticket-only stamina limits, stopping before a sweep without enough stamina, and the normal-sweep EXP/level summary, as well as claimable dinner stamina and VIP welfare, guild reward mail, reached/unclaimed guild-build milestones, server-side unavailable states, and EXP claims with zero stamina without completing tasks or starting battles.
In-game UI and server behavior still need confirmation in the client. Auction tests are mock-only and do not contact the game server.
