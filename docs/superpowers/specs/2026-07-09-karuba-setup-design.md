# Karuba Setup App Design

Date: 2026-07-09

## Goal

Build a small Karuba setup web app that automates the explorer and temple placement step for the four colors. The app should run the same way as `../Great-Museum-Caper`: Phoenix LiveView locally, and a Docker/Phoenix release container for Synology deployment.

The UI should be straightforward rather than fancy. The first screen is the usable setup tool.

## Scope

In scope:

- Generate one randomized setup for the four Karuba colors.
- Show each color with its explorer beach number and matching temple jungle number.
- Let the user generate a new setup with one button.
- Keep all state in the LiveView process; no database, accounts, saved rooms, or shared multiplayer state.
- Provide a Phoenix project with the same practical run shape as Great Museum Caper.
- Provide Synology deployment files and helper scripts.

Out of scope:

- Full Karuba gameplay.
- Tile drawing, turn tracking, scoring, or expansion support.
- Multi-device synchronized rooms.
- A polished or decorative game-table UI.

## Rules And Data Model

The setup generator uses the official Karuba setup rule that each explorer and matching temple must be at least 3 numbers apart. Explorers are placed on beach numbers and temples are placed on jungle numbers.

Colors:

- Purple
- Brown
- Blue
- Yellow

Positions:

- Beach numbers: `10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110`
- Jungle numbers: `10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110`

The generator returns four setup entries:

```elixir
%{
  color: :purple,
  explorer: %{edge: :beach, number: 40},
  temple: %{edge: :jungle, number: 90}
}
```

For each generated setup:

- Each explorer beach number is unique.
- Each temple jungle number is unique.
- Each color has one explorer and one temple.
- Every explorer/temple pair satisfies the 3-number distance rule.

The app will encode the distance rule as a pure validation function. It treats the beach and jungle labels as positions around the board perimeter, so near-corner combinations such as `10 beach` with `10, 20, or 30 jungle` are invalid, and similarly near the opposite corner.

## Architecture

Use a small Phoenix LiveView application named `karuba_setup`.

Core modules:

- `KarubaSetup.Setup`: pure setup generation and validation logic.
- `KarubaSetupWeb.SetupLive`: single-page LiveView at `/`.

The LiveView assigns the current setup on mount. Clicking `Generate setup` calls the pure generator and updates the assignment. No process registry or game server is needed because the app only produces a local setup result.

## UI

The root page shows:

- Title: `Karuba Setup`
- A compact note that all players should copy the same setup.
- A `Generate setup` button.
- A simple four-row table or list with columns:
  - Color
  - Explorer, shown as `Beach 40`
  - Temple, shown as `Jungle 90`

The UI should be responsive and readable on a phone at the table. Styling can use Tailwind classes and a restrained color treatment, with color swatches for the four Karuba colors.

## Deployment And Run Shape

The app should mirror Great Museum Caper's operational pattern:

- `mix setup` installs dependencies and builds assets.
- `mix phx.server` starts local development.
- A production `Dockerfile` builds a Phoenix release image.
- `deploy/synology/docker-compose.yml` runs the container.
- `deploy/synology/karuba-setup.env.example` documents runtime variables.
- `scripts/synology-build-image.sh` builds a Synology-ready image bundle.
- `scripts/synology-deploy-ssh.sh` deploys the bundle over SSH.

Default deployment settings:

- Image/container/project name: `karuba-setup`
- Default host port: `4041`
- Production reverse-proxy path: `/karuba-setup`
- Default generated env values include:
  - `HOST_PORT=4041`
  - `PHX_URL_PATH=/karuba-setup`
  - `PORT=4000` inside the container

The runtime config should support path-based deployment the same way Great Museum Caper does, using `PHX_URL_PATH` and `PHX_CHECK_ORIGIN`.

## Error Handling

The generator should be deterministic in shape and safe in failure:

- Generation should retry until it produces a valid setup.
- If a bounded retry loop is exhausted, it should return an error tuple instead of hanging.
- The LiveView should display a plain error message if generation ever fails.

Because the valid setup space is large, generator failure should be practically unreachable and covered by tests.

## Testing

Add focused tests for:

- Generated setup includes exactly four colors.
- Beach explorer numbers are unique.
- Jungle temple numbers are unique.
- All explorer/temple pairs satisfy the distance validator.
- The distance validator rejects known invalid near-corner pairs and accepts known valid pairs.
- The root LiveView renders the setup table and updates after `Generate setup`.

Run `mix precommit` before considering implementation complete.

## Open Decisions

No open product decisions remain for the first version. The approved direction is a simple Phoenix LiveView setup tool with Great Museum Caper-style Synology deployment, defaulting to `/karuba-setup` and host port `4041`.
