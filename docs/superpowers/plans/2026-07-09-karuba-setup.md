# Karuba Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a small Phoenix LiveView app that generates valid Karuba explorer and temple setup positions and deploys like Great Museum Caper.

**Architecture:** The app is a single LiveView backed by one pure Elixir setup module. Setup generation is stateless and tested independently; the LiveView only calls the generator and renders the current result. Deployment mirrors Great Museum Caper with a Docker release image, Synology Compose files, and path-prefix support.

**Tech Stack:** Elixir, Phoenix 1.8, Phoenix LiveView, Tailwind CSS, Docker, Synology Container Manager.

## Global Constraints

- App name: `karuba_setup`
- Main module namespace: `KarubaSetup`
- UI route: `/`
- Production reverse-proxy path: `/karuba-setup`
- Default Synology host port: `4041`
- Container-internal port: `4000`
- Image/container/project name: `karuba-setup`
- No database, accounts, saved rooms, or shared multiplayer state.
- No full Karuba gameplay, tile drawing, turn tracking, scoring, or expansion support.
- UI should be straightforward rather than fancy.
- Run `mix precommit` before considering implementation complete.

---

## File Structure

Create or modify these focused units:

- `mix.exs`: Phoenix project metadata, dependencies, aliases, and `mix precommit`.
- `config/config.exs`: endpoint, esbuild, and Tailwind configuration for `karuba_setup`.
- `config/runtime.exs`: production runtime URL, path, origin, port, and secret handling.
- `config/prod.exs`: static manifest and optional SSL forwarding behavior.
- `lib/karuba_setup/setup.ex`: pure Karuba setup generation and validation logic.
- `lib/karuba_setup_web/live/setup_live.ex`: root LiveView and simple setup UI.
- `lib/karuba_setup_web/router.ex`: route `/` to `SetupLive`.
- `lib/karuba_setup_web/components/layouts/root.html.heex`: path-prefixed asset and LiveView socket paths.
- `assets/js/app.js`: read the LiveView socket path from the root layout.
- `assets/css/app.css`: app-level body/table styling only where Tailwind utility classes are not enough.
- `test/karuba_setup/setup_test.exs`: setup generator unit tests.
- `test/karuba_setup_web/live/setup_live_test.exs`: root page LiveView tests.
- `test/karuba_setup_web/path_prefix_test.exs`: deployment path-prefix regression test.
- `Dockerfile`: production Phoenix release image.
- `.dockerignore`: keep build artifacts and generated deploy bundles out of Docker context.
- `deploy/synology/docker-compose.yml`: Synology Compose project.
- `deploy/synology/karuba-setup.env.example`: runtime env template.
- `scripts/synology-build-image.sh`: build and package a NAS-ready image bundle.
- `scripts/synology-deploy-ssh.sh`: copy the bundle to the NAS and start Compose.
- `README.md`: local and Synology run instructions.
- `docs/deployment/synology-nas.md`: concise deployment guide for this app.

---

### Task 1: Scaffold Phoenix Project

**Files:**
- Create: `.formatter.exs`
- Create: `.gitignore`
- Create: `README.md`
- Create: `mix.exs`
- Create: `mix.lock`
- Create: `assets/css/app.css`
- Create: `assets/js/app.js`
- Create: `assets/vendor/topbar.js`
- Create: `config/config.exs`
- Create: `config/dev.exs`
- Create: `config/prod.exs`
- Create: `config/runtime.exs`
- Create: `config/test.exs`
- Create: `lib/karuba_setup.ex`
- Create: `lib/karuba_setup/application.ex`
- Create: `lib/karuba_setup_web.ex`
- Create: `lib/karuba_setup_web/endpoint.ex`
- Create: `lib/karuba_setup_web/gettext.ex`
- Create: `lib/karuba_setup_web/router.ex`
- Create: `lib/karuba_setup_web/controllers/page_controller.ex`
- Create: `lib/karuba_setup_web/controllers/page_html.ex`
- Create: `lib/karuba_setup_web/controllers/page_html/home.html.heex`
- Create: `lib/karuba_setup_web/controllers/error_html.ex`
- Create: `lib/karuba_setup_web/controllers/error_json.ex`
- Create: `lib/karuba_setup_web/components/core_components.ex`
- Create: `lib/karuba_setup_web/components/layouts.ex`
- Create: `lib/karuba_setup_web/components/layouts/app.html.heex`
- Create: `lib/karuba_setup_web/components/layouts/root.html.heex`
- Create: `priv/gettext/errors.pot`
- Create: `priv/gettext/en/LC_MESSAGES/errors.po`
- Create: `priv/static/favicon.ico`
- Create: `priv/static/robots.txt`
- Create: `test/test_helper.exs`
- Create: `test/support/conn_case.ex`
- Create: `test/karuba_setup_web/controllers/error_html_test.exs`
- Create: `test/karuba_setup_web/controllers/error_json_test.exs`
- Create: `test/karuba_setup_web/controllers/page_controller_test.exs`

**Interfaces:**
- Consumes: approved design spec at `docs/superpowers/specs/2026-07-09-karuba-setup-design.md`.
- Produces: runnable Phoenix app with `mix setup`, `mix phx.server`, and `mix test`.

- [ ] **Step 1: Generate the Phoenix app**

Run this from `/Users/dallin.frandsen/learning/karuba-setup`:

```bash
printf "Y\nY\n" | mix phx.new . --app karuba_setup --module KarubaSetup --no-ecto --install
```

Expected: Phoenix creates the application files in the current directory. The existing `docs/` directory remains present.

- [ ] **Step 2: Confirm the app uses the intended OTP application name**

Run:

```bash
rg -n "app: :karuba_setup|defmodule KarubaSetup|KarubaSetupWeb" mix.exs lib config test
```

Expected: matches appear in `mix.exs`, `lib/karuba_setup.ex`, `lib/karuba_setup/application.ex`, and web modules under `lib/karuba_setup_web`.

- [ ] **Step 3: Confirm the scaffold compiles and tests**

Run:

```bash
mix test
```

Expected: the generated Phoenix tests pass.

- [ ] **Step 4: Commit the scaffold**

Run:

```bash
git add .
git commit -m "chore: scaffold Phoenix app"
```

Expected: one commit containing only the Phoenix scaffold and generated dependency lockfile.

---

### Task 2: Setup Generator

**Files:**
- Create: `lib/karuba_setup/setup.ex`
- Create: `test/karuba_setup/setup_test.exs`

**Interfaces:**
- Consumes: no project-specific code beyond ExUnit.
- Produces:
  - `KarubaSetup.Setup.colors/0 :: [:purple | :brown | :blue | :yellow]`
  - `KarubaSetup.Setup.positions/0 :: [integer]`
  - `KarubaSetup.Setup.valid_pair?(integer, integer) :: boolean`
  - `KarubaSetup.Setup.generate(keyword) :: {:ok, [map]} | {:error, :exhausted_attempts}`

- [ ] **Step 1: Write the failing generator tests**

Create `test/karuba_setup/setup_test.exs`:

```elixir
defmodule KarubaSetup.SetupTest do
  use ExUnit.Case, async: true

  alias KarubaSetup.Setup

  describe "generate/1" do
    test "returns one setup entry for each Karuba color in display order" do
      assert {:ok, setup} = Setup.generate()

      assert Enum.map(setup, & &1.color) == [:purple, :brown, :blue, :yellow]
      assert length(setup) == 4
    end

    test "uses unique beach explorer numbers and unique jungle temple numbers" do
      assert {:ok, setup} = Setup.generate()

      explorer_numbers = Enum.map(setup, & &1.explorer.number)
      temple_numbers = Enum.map(setup, & &1.temple.number)

      assert Enum.uniq(explorer_numbers) == explorer_numbers
      assert Enum.uniq(temple_numbers) == temple_numbers
    end

    test "generates valid explorer and temple pairs repeatedly" do
      for _ <- 1..100 do
        assert {:ok, setup} = Setup.generate()

        assert Enum.all?(setup, fn entry ->
                 entry.explorer.edge == :beach and
                   entry.temple.edge == :jungle and
                   Setup.valid_pair?(entry.explorer.number, entry.temple.number)
               end)
      end
    end

    test "returns an error when no attempts are allowed" do
      assert Setup.generate(max_attempts: 0) == {:error, :exhausted_attempts}
    end
  end

  describe "valid_pair?/2" do
    test "rejects explorer and temple positions too close around the lower corner" do
      refute Setup.valid_pair?(10, 10)
      refute Setup.valid_pair?(10, 20)
      refute Setup.valid_pair?(10, 30)
      refute Setup.valid_pair?(20, 10)
      refute Setup.valid_pair?(20, 20)
      refute Setup.valid_pair?(30, 10)
    end

    test "rejects explorer and temple positions too close around the upper corner" do
      refute Setup.valid_pair?(110, 110)
      refute Setup.valid_pair?(110, 100)
      refute Setup.valid_pair?(110, 90)
      refute Setup.valid_pair?(100, 110)
      refute Setup.valid_pair?(100, 100)
      refute Setup.valid_pair?(90, 110)
    end

    test "accepts positions at least three numbered spaces apart" do
      assert Setup.valid_pair?(10, 40)
      assert Setup.valid_pair?(40, 10)
      assert Setup.valid_pair?(60, 60)
      assert Setup.valid_pair?(80, 30)
      assert Setup.valid_pair?(90, 80)
      assert Setup.valid_pair?(110, 80)
    end

    test "rejects numbers that do not appear on the Karuba board edge labels" do
      refute Setup.valid_pair?(0, 10)
      refute Setup.valid_pair?(10, 0)
      refute Setup.valid_pair?(120, 10)
      refute Setup.valid_pair?(10, 120)
    end
  end
end
```

- [ ] **Step 2: Run the failing tests**

Run:

```bash
mix test test/karuba_setup/setup_test.exs
```

Expected: fails because `KarubaSetup.Setup` is not defined.

- [ ] **Step 3: Implement the setup generator**

Create `lib/karuba_setup/setup.ex`:

```elixir
defmodule KarubaSetup.Setup do
  @moduledoc """
  Generates Karuba explorer and temple placements.
  """

  @colors [:purple, :brown, :blue, :yellow]
  @positions Enum.to_list(10..110//10)

  @type color :: :purple | :brown | :blue | :yellow
  @type edge_position :: %{edge: :beach | :jungle, number: integer()}
  @type entry :: %{
          color: color(),
          explorer: edge_position(),
          temple: edge_position()
        }

  @spec colors() :: [color()]
  def colors, do: @colors

  @spec positions() :: [integer()]
  def positions, do: @positions

  @spec generate(keyword()) :: {:ok, [entry()]} | {:error, :exhausted_attempts}
  def generate(opts \\ []) do
    opts
    |> Keyword.get(:max_attempts, 100)
    |> do_generate()
  end

  @spec valid_pair?(integer(), integer()) :: boolean()
  def valid_pair?(beach_number, jungle_number)
      when beach_number in @positions and jungle_number in @positions do
    lower_corner_distance = index_for(beach_number) + index_for(jungle_number)
    upper_corner_distance = reverse_index_for(beach_number) + reverse_index_for(jungle_number)

    lower_corner_distance >= 3 and upper_corner_distance >= 3
  end

  def valid_pair?(_beach_number, _jungle_number), do: false

  defp do_generate(attempts_remaining) when attempts_remaining <= 0 do
    {:error, :exhausted_attempts}
  end

  defp do_generate(attempts_remaining) do
    setup =
      @colors
      |> Enum.zip(Enum.zip(random_positions(), random_positions()))
      |> Enum.map(fn {color, {beach_number, jungle_number}} ->
        %{
          color: color,
          explorer: %{edge: :beach, number: beach_number},
          temple: %{edge: :jungle, number: jungle_number}
        }
      end)

    if valid_setup?(setup) do
      {:ok, setup}
    else
      do_generate(attempts_remaining - 1)
    end
  end

  defp random_positions do
    @positions
    |> Enum.shuffle()
    |> Enum.take(4)
  end

  defp valid_setup?(setup) do
    Enum.all?(setup, fn entry ->
      valid_pair?(entry.explorer.number, entry.temple.number)
    end)
  end

  defp index_for(number), do: div(number - 10, 10)
  defp reverse_index_for(number), do: 10 - index_for(number)
end
```

- [ ] **Step 4: Run the generator tests**

Run:

```bash
mix test test/karuba_setup/setup_test.exs
```

Expected: all tests in `KarubaSetup.SetupTest` pass.

- [ ] **Step 5: Run the full test suite**

Run:

```bash
mix test
```

Expected: all tests pass.

- [ ] **Step 6: Commit the setup generator**

Run:

```bash
git add lib/karuba_setup/setup.ex test/karuba_setup/setup_test.exs
git commit -m "feat: add Karuba setup generator"
```

Expected: one commit containing the pure setup logic and its tests.

---

### Task 3: Root LiveView Setup Page

**Files:**
- Create: `lib/karuba_setup_web/live/setup_live.ex`
- Create: `test/karuba_setup_web/live/setup_live_test.exs`
- Modify: `lib/karuba_setup_web/router.ex`
- Modify: `assets/css/app.css`
- Delete: `lib/karuba_setup_web/controllers/page_controller.ex`
- Delete: `lib/karuba_setup_web/controllers/page_html.ex`
- Delete: `lib/karuba_setup_web/controllers/page_html/home.html.heex`
- Delete: `test/karuba_setup_web/controllers/page_controller_test.exs`

**Interfaces:**
- Consumes:
  - `KarubaSetup.Setup.generate/1`
  - `KarubaSetup.Setup.colors/0`
- Produces:
  - Live route `/`
  - Button event `"generate_setup"`
  - DOM ids `karuba-setup-page`, `generation-count`, `generate-setup-button`, and `karuba-setup-table`

- [ ] **Step 1: Write the failing LiveView tests**

Create `test/karuba_setup_web/live/setup_live_test.exs`:

```elixir
defmodule KarubaSetupWeb.SetupLiveTest do
  use KarubaSetupWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the generated Karuba setup", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Karuba Setup"
    assert html =~ "All players use this same setup."
    assert has_element?(view, "#karuba-setup-table")
    assert has_element?(view, "#setup-row-purple", "Purple")
    assert has_element?(view, "#setup-row-brown", "Brown")
    assert has_element?(view, "#setup-row-blue", "Blue")
    assert has_element?(view, "#setup-row-yellow", "Yellow")
    assert has_element?(view, "#generate-setup-button", "Generate setup")
  end

  test "generates a fresh setup when the button is clicked", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#generation-count", "Setup 1")

    html =
      view
      |> element("#generate-setup-button")
      |> render_click()

    assert html =~ "Setup 2"
    assert has_element?(view, "#karuba-setup-table")
  end
end
```

- [ ] **Step 2: Run the failing LiveView tests**

Run:

```bash
mix test test/karuba_setup_web/live/setup_live_test.exs
```

Expected: fails because `/` still points at the generated page controller or because `SetupLive` is missing.

- [ ] **Step 3: Route the root path to `SetupLive`**

Replace the browser scope in `lib/karuba_setup_web/router.ex` with:

```elixir
scope "/", KarubaSetupWeb do
  pipe_through :browser

  live "/", SetupLive, :index
end
```

- [ ] **Step 4: Implement the LiveView**

Create `lib/karuba_setup_web/live/setup_live.ex`:

```elixir
defmodule KarubaSetupWeb.SetupLive do
  use KarubaSetupWeb, :live_view

  alias KarubaSetup.Setup

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(setup: [], error: nil, generation: 0)
     |> generate_setup()}
  end

  @impl true
  def handle_event("generate_setup", _params, socket) do
    {:noreply, generate_setup(socket)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <main id="karuba-setup-page" class="mx-auto flex min-h-screen max-w-3xl flex-col gap-6 px-4 py-8 text-slate-950">
        <section class="flex flex-col gap-3 border-b border-slate-200 pb-5">
          <p class="text-sm font-semibold uppercase tracking-wide text-emerald-700">Karuba</p>
          <div class="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
            <div>
              <h1 class="text-4xl font-black tracking-normal">Karuba Setup</h1>
              <p class="mt-2 text-base text-slate-600">All players use this same setup.</p>
            </div>
            <button
              id="generate-setup-button"
              type="button"
              phx-click="generate_setup"
              class="inline-flex items-center justify-center rounded-md bg-emerald-700 px-4 py-3 text-sm font-bold text-white transition hover:bg-emerald-800"
            >
              Generate setup
            </button>
          </div>
        </section>

        <%= if @error do %>
          <p id="setup-error" class="rounded-md border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">
            {@error}
          </p>
        <% end %>

        <section class="overflow-hidden rounded-lg border border-slate-200 bg-white">
          <div class="flex items-center justify-between border-b border-slate-200 px-4 py-3">
            <h2 class="text-lg font-black">Explorer and temple positions</h2>
            <p id="generation-count" class="text-sm font-semibold text-slate-500">Setup {@generation}</p>
          </div>

          <div class="overflow-x-auto">
            <table id="karuba-setup-table" class="w-full border-collapse text-left">
              <thead>
                <tr class="bg-slate-50 text-sm text-slate-500">
                  <th class="px-4 py-3 font-bold">Color</th>
                  <th class="px-4 py-3 font-bold">Explorer</th>
                  <th class="px-4 py-3 font-bold">Temple</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-slate-100">
                <%= for entry <- @setup do %>
                  <tr id={"setup-row-#{entry.color}"} class="text-base">
                    <td class="px-4 py-4 font-bold">
                      <span class="inline-flex items-center gap-3">
                        <span class={["size-4 rounded-full border border-slate-300", color_swatch_class(entry.color)]}></span>
                        {color_label(entry.color)}
                      </span>
                    </td>
                    <td class="px-4 py-4">Beach {entry.explorer.number}</td>
                    <td class="px-4 py-4">Jungle {entry.temple.number}</td>
                  </tr>
                <% end %>
              </tbody>
            </table>
          </div>
        </section>
      </main>
    </Layouts.app>
    """
  end

  defp generate_setup(socket) do
    case Setup.generate() do
      {:ok, setup} ->
        socket
        |> assign(setup: setup, error: nil)
        |> update(:generation, &(&1 + 1))

      {:error, :exhausted_attempts} ->
        assign(socket,
          setup: [],
          error: "Could not generate a valid setup. Try again."
        )
    end
  end

  defp color_label(:purple), do: "Purple"
  defp color_label(:brown), do: "Brown"
  defp color_label(:blue), do: "Blue"
  defp color_label(:yellow), do: "Yellow"

  defp color_swatch_class(:purple), do: "bg-violet-600"
  defp color_swatch_class(:brown), do: "bg-amber-900"
  defp color_swatch_class(:blue), do: "bg-sky-600"
  defp color_swatch_class(:yellow), do: "bg-yellow-400"
end
```

- [ ] **Step 5: Set plain app-level page styling**

Append this to `assets/css/app.css` after the generated imports and variants:

```css
body {
  min-height: 100vh;
  background: #f8fafc;
}
```

- [ ] **Step 6: Remove generated page-controller files and tests**

Run:

```bash
rm lib/karuba_setup_web/controllers/page_controller.ex
rm lib/karuba_setup_web/controllers/page_html.ex
rm lib/karuba_setup_web/controllers/page_html/home.html.heex
rm test/karuba_setup_web/controllers/page_controller_test.exs
```

Expected: the generated page controller route and its test are gone.

- [ ] **Step 7: Run the LiveView tests**

Run:

```bash
mix test test/karuba_setup_web/live/setup_live_test.exs
```

Expected: all tests in `KarubaSetupWeb.SetupLiveTest` pass.

- [ ] **Step 8: Run the full test suite**

Run:

```bash
mix test
```

Expected: all tests pass.

- [ ] **Step 9: Commit the LiveView page**

Run:

```bash
git add assets/css/app.css lib/karuba_setup_web/router.ex lib/karuba_setup_web/live/setup_live.ex test/karuba_setup_web/live/setup_live_test.exs
git add -u lib/karuba_setup_web/controllers test/karuba_setup_web/controllers
git commit -m "feat: add setup LiveView"
```

Expected: one commit containing the root setup page and its tests.

---

### Task 4: Path Prefix And Synology Deployment

**Files:**
- Create: `Dockerfile`
- Create: `.dockerignore`
- Create: `deploy/synology/docker-compose.yml`
- Create: `deploy/synology/karuba-setup.env.example`
- Create: `scripts/synology-build-image.sh`
- Create: `scripts/synology-deploy-ssh.sh`
- Create: `test/karuba_setup_web/path_prefix_test.exs`
- Modify: `config/runtime.exs`
- Modify: `config/prod.exs`
- Modify: `lib/karuba_setup_web/components/layouts/root.html.heex`
- Modify: `assets/js/app.js`

**Interfaces:**
- Consumes: Phoenix endpoint and release behavior from the scaffold.
- Produces:
  - Runtime env support for `PHX_URL_PATH=/karuba-setup`
  - Runtime env support for `HOST_PORT=4041`
  - Docker image `karuba-setup:<tag>`
  - Synology bundle in `deploy/synology/dist`

- [ ] **Step 1: Write the failing path-prefix test**

Create `test/karuba_setup_web/path_prefix_test.exs`:

```elixir
defmodule KarubaSetupWeb.PathPrefixTest do
  use KarubaSetupWeb.ConnCase

  test "root layout emits deployment-prefixed asset and live socket paths", %{conn: conn} do
    endpoint_config =
      :ets.tab2list(KarubaSetupWeb.Endpoint)
      |> Keyword.delete(:__config__)

    on_exit(fn ->
      KarubaSetupWeb.Endpoint.config_change(%{KarubaSetupWeb.Endpoint => endpoint_config}, [])
    end)

    KarubaSetupWeb.Endpoint.config_change(
      %{
        KarubaSetupWeb.Endpoint =>
          Keyword.put(endpoint_config, :url, host: "example.com", path: "/karuba-setup")
      },
      []
    )

    document =
      conn
      |> get("/")
      |> html_response(200)
      |> LazyHTML.from_fragment()

    assert document
           |> LazyHTML.query("link[rel='stylesheet']")
           |> LazyHTML.attribute("href") == ["/karuba-setup/assets/css/app.css"]

    script = LazyHTML.query(document, "script[type='text/javascript']")

    assert LazyHTML.attribute(script, "src") == ["/karuba-setup/assets/js/app.js"]
    assert LazyHTML.attribute(script, "data-live-socket-path") == ["/karuba-setup/live"]
  end
end
```

- [ ] **Step 2: Run the failing path-prefix test**

Run:

```bash
mix test test/karuba_setup_web/path_prefix_test.exs
```

Expected: fails if the LiveView socket path is still hard-coded to `/live`.

- [ ] **Step 3: Update the root layout to emit a prefixed LiveView socket path**

In `lib/karuba_setup_web/components/layouts/root.html.heex`, ensure the app script tag is:

```heex
<script
  defer
  phx-track-static
  type="text/javascript"
  src={~p"/assets/js/app.js"}
  data-live-socket-path={KarubaSetupWeb.Endpoint.path("/live")}
>
</script>
```

- [ ] **Step 4: Update the LiveView JavaScript socket path**

In `assets/js/app.js`, replace the `new LiveSocket("/live", Socket, ...)` setup with:

```javascript
const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocketPath =
  document.currentScript?.dataset.liveSocketPath ||
  document.querySelector("script[data-live-socket-path]")?.dataset.liveSocketPath ||
  "/live"

const liveSocket = new LiveSocket(liveSocketPath, Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
})
```

Keep the generated `topbar` imports, page-loading listeners, `liveSocket.connect()`, and development-only LiveReload code below this block.

- [ ] **Step 5: Replace runtime production configuration**

Replace `config/runtime.exs` with:

```elixir
import Config

if System.get_env("PHX_SERVER") do
  config :karuba_setup, KarubaSetupWeb.Endpoint, server: true
end

config :karuba_setup, KarubaSetupWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

if config_env() == :prod do
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"
  url_scheme = System.get_env("PHX_URL_SCHEME", "https")
  url_port = String.to_integer(System.get_env("PHX_URL_PORT", "443"))
  url_path = System.get_env("PHX_URL_PATH", "/")

  check_origin =
    System.get_env("PHX_CHECK_ORIGIN", "")
    |> String.split(",", trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))

  config :karuba_setup, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  endpoint_config = [
    url: [host: host, port: url_port, scheme: url_scheme, path: url_path],
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
  ]

  endpoint_config =
    if check_origin == [] do
      endpoint_config
    else
      Keyword.put(endpoint_config, :check_origin, check_origin)
    end

  config :karuba_setup, KarubaSetupWeb.Endpoint, endpoint_config
end
```

- [ ] **Step 6: Add optional SSL forwarding behavior to production config**

Ensure `config/prod.exs` contains this endpoint production section:

```elixir
config :karuba_setup, KarubaSetupWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

if System.get_env("PHX_FORCE_SSL", "true") in ["1", "true", "TRUE"] do
  config :karuba_setup, KarubaSetupWeb.Endpoint,
    force_ssl: [
      rewrite_on: [:x_forwarded_proto],
      exclude: [
        hosts: ["localhost", "127.0.0.1"]
      ]
    ]
end
```

Keep the generated logger production configuration below it.

- [ ] **Step 7: Create the Dockerfile**

Create `Dockerfile`:

```dockerfile
# syntax=docker/dockerfile:1

ARG ELIXIR_VERSION=1.18.4
ARG OTP_VERSION=27.3.4.3
ARG DEBIAN_VERSION=trixie-20250908-slim
ARG BUILDER_IMAGE="hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION}"
ARG RUNNER_IMAGE="debian:${DEBIAN_VERSION}"

FROM ${BUILDER_IMAGE} AS builder

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force \
  && mix local.rebar --force

ENV MIX_ENV=prod
ARG PHX_FORCE_SSL=false
ENV PHX_FORCE_SSL=${PHX_FORCE_SSL}

COPY mix.exs mix.lock ./
RUN mix deps.get --only $MIX_ENV

RUN mkdir config
COPY config/config.exs config/prod.exs config/
RUN mix deps.compile

RUN mix assets.setup

COPY priv priv
COPY lib lib
COPY assets assets
RUN mix compile
RUN mix assets.deploy

COPY config/runtime.exs config/
RUN mix release

FROM ${RUNNER_IMAGE} AS final

RUN apt-get update \
  && apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 locales ca-certificates \
  && rm -rf /var/lib/apt/lists/*

RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen \
  && locale-gen

ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8
ENV MIX_ENV=prod
ENV PHX_SERVER=true
ENV PORT=4000

WORKDIR /app
RUN chown nobody /app

COPY --from=builder --chown=nobody:root /app/_build/prod/rel/karuba_setup ./

USER nobody

EXPOSE 4000

CMD ["/app/bin/karuba_setup", "start"]
```

- [ ] **Step 8: Create `.dockerignore`**

Create `.dockerignore`:

```gitignore
_build/
deps/
.git/
.elixir_ls/
.DS_Store
*.ez
npm-debug.log
assets/node_modules/
priv/static/assets/
priv/static/cache_manifest.json
deploy/synology/dist/
```

- [ ] **Step 9: Create Synology Compose config**

Create `deploy/synology/docker-compose.yml`:

```yaml
name: karuba-setup

services:
  web:
    image: ${IMAGE_NAME:-karuba-setup}:${TAG:-latest}
    container_name: karuba-setup
    restart: unless-stopped
    env_file:
      - .env
    environment:
      PHX_SERVER: "true"
      PORT: "4000"
    ports:
      - "${HOST_PORT:-4041}:4000"
```

- [ ] **Step 10: Create Synology env example**

Create `deploy/synology/karuba-setup.env.example`:

```dotenv
# Copy this file to .env beside docker-compose.yml on the NAS.
#
# IMAGE_NAME and TAG select the image loaded into Synology Container Manager.
IMAGE_NAME=karuba-setup
TAG=latest

# Host port exposed on the NAS. Use http://NAS_HOST_OR_IP:4041 by default.
HOST_PORT=4041

# Phoenix runtime settings.
PHX_HOST=NAS_HOST_OR_IP
PHX_URL_SCHEME=http
PHX_URL_PORT=4041
# Use /karuba-setup when deploying behind a path-based reverse proxy.
PHX_URL_PATH=/karuba-setup
# Optional comma-separated browser origins allowed to connect LiveView.
# Use this when you want both LAN and DuckDNS URLs to work.
PHX_CHECK_ORIGIN=http://NAS_HOST_OR_IP:4041
PHX_SERVER=true
PORT=4000

# Generate a real value with:
#   mix phx.gen.secret
# or:
#   openssl rand -base64 64 | tr -d '\n'
SECRET_KEY_BASE=replace-me-with-a-generated-secret
```

- [ ] **Step 11: Create the Synology build script**

Create `scripts/synology-build-image.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_NAME="${IMAGE_NAME:-karuba-setup}"
TAG="${TAG:-$(date +%Y%m%d-%H%M%S)}"
PLATFORM="${PLATFORM:-linux/amd64}"
PHX_HOST="${PHX_HOST:-karuba-setup.local}"
HOST_PORT="${HOST_PORT:-4041}"
PHX_URL_SCHEME="${PHX_URL_SCHEME:-http}"
PHX_URL_PORT="${PHX_URL_PORT:-${HOST_PORT}}"
PHX_URL_PATH="${PHX_URL_PATH:-/karuba-setup}"
default_origin="${PHX_URL_SCHEME}://${PHX_HOST}"

if [[ ! ("${PHX_URL_SCHEME}" == "http" && "${PHX_URL_PORT}" == "80") && ! ("${PHX_URL_SCHEME}" == "https" && "${PHX_URL_PORT}" == "443") ]]; then
  default_origin="${default_origin}:${PHX_URL_PORT}"
fi

PHX_CHECK_ORIGIN="${PHX_CHECK_ORIGIN:-${default_origin}}"
PHX_FORCE_SSL="${PHX_FORCE_SSL:-false}"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/deploy/synology/dist}"

platform_slug="${PLATFORM//\//-}"
image_ref="${IMAGE_NAME}:${TAG}"
tar_path="${OUT_DIR}/${IMAGE_NAME}-${TAG}-${platform_slug}.tar"

mkdir -p "${OUT_DIR}"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is required to build the Synology image." >&2
  exit 1
fi

if ! docker buildx version >/dev/null 2>&1; then
  echo "docker buildx is required. Install/enable Docker Buildx and try again." >&2
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "openssl is required to generate SECRET_KEY_BASE." >&2
  exit 1
fi

secret_key_base="$(openssl rand -base64 64 | tr -d '\n')"

echo "Building ${image_ref} for ${PLATFORM}..."
docker buildx build \
  --platform "${PLATFORM}" \
  --build-arg PHX_FORCE_SSL="${PHX_FORCE_SSL}" \
  -t "${image_ref}" \
  --load \
  "${ROOT_DIR}"

echo "Saving ${image_ref} to ${tar_path}.gz..."
docker save "${image_ref}" -o "${tar_path}"
gzip -f "${tar_path}"

cp "${ROOT_DIR}/deploy/synology/docker-compose.yml" "${OUT_DIR}/docker-compose.yml"

cat >"${OUT_DIR}/.env" <<EOF
IMAGE_NAME=${IMAGE_NAME}
TAG=${TAG}
HOST_PORT=${HOST_PORT}
PHX_HOST=${PHX_HOST}
PHX_URL_SCHEME=${PHX_URL_SCHEME}
PHX_URL_PORT=${PHX_URL_PORT}
PHX_URL_PATH=${PHX_URL_PATH}
PHX_CHECK_ORIGIN=${PHX_CHECK_ORIGIN}
PHX_SERVER=true
PORT=4000
SECRET_KEY_BASE=${secret_key_base}
EOF

cat <<EOF

Synology bundle written to:
  ${OUT_DIR}

Files:
  $(basename "${tar_path}").gz
  docker-compose.yml
  .env

Next:
  NAS_HOST=your-nas.local NAS_USER=your-user scripts/synology-deploy-ssh.sh

EOF
```

- [ ] **Step 12: Create the Synology SSH deploy script**

Create `scripts/synology-deploy-ssh.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCAL_DIST="${LOCAL_DIST:-${ROOT_DIR}/deploy/synology/dist}"
NAS_HOST="${NAS_HOST:?Set NAS_HOST to your Synology hostname or IP.}"
NAS_USER="${NAS_USER:-admin}"
NAS_PATH="${NAS_PATH:-/volume1/docker/karuba-setup}"

if ! command -v ssh >/dev/null 2>&1 || ! command -v scp >/dev/null 2>&1; then
  echo "ssh and scp are required for automated deployment." >&2
  exit 1
fi

if [[ -z "${IMAGE_TAR:-}" ]]; then
  IMAGE_TAR="$(find "${LOCAL_DIST}" -maxdepth 1 -name 'karuba-setup-*.tar.gz' -print 2>/dev/null | sort | tail -n 1)"
fi

COMPOSE_FILE="${COMPOSE_FILE:-${LOCAL_DIST}/docker-compose.yml}"
ENV_FILE="${ENV_FILE:-${LOCAL_DIST}/.env}"

if [[ -z "${IMAGE_TAR}" || ! -f "${IMAGE_TAR}" ]]; then
  echo "No image tarball found. Run scripts/synology-build-image.sh first." >&2
  exit 1
fi

if [[ ! -f "${COMPOSE_FILE}" || ! -f "${ENV_FILE}" ]]; then
  echo "Missing docker-compose.yml or .env in ${LOCAL_DIST}. Run scripts/synology-build-image.sh first." >&2
  exit 1
fi

remote="${NAS_USER}@${NAS_HOST}"
remote_tar="$(basename "${IMAGE_TAR}")"

echo "Creating ${NAS_PATH} on ${remote}..."
ssh "${remote}" "mkdir -p '${NAS_PATH}'"

echo "Copying image, compose file, and environment file..."
scp "${IMAGE_TAR}" "${COMPOSE_FILE}" "${ENV_FILE}" "${remote}:${NAS_PATH}/"

echo "Loading image and starting project on Synology..."
ssh "${remote}" "cd '${NAS_PATH}' \
  && gzip -dc '${remote_tar}' | docker load \
  && if docker compose version >/dev/null 2>&1; then compose='docker compose'; else compose='docker-compose'; fi \
  && \${compose} --env-file .env up -d"

echo
echo "Deployed. Open:"
echo "  http://${NAS_HOST}:$(grep '^HOST_PORT=' "${ENV_FILE}" | cut -d= -f2)"
```

- [ ] **Step 13: Make scripts executable**

Run:

```bash
chmod +x scripts/synology-build-image.sh scripts/synology-deploy-ssh.sh
```

Expected: both scripts are executable.

- [ ] **Step 14: Run path-prefix and full tests**

Run:

```bash
mix test test/karuba_setup_web/path_prefix_test.exs
mix test
```

Expected: all tests pass.

- [ ] **Step 15: Verify production asset build**

Run:

```bash
MIX_ENV=prod mix assets.deploy
```

Expected: assets compile and `priv/static/cache_manifest.json` is generated.

- [ ] **Step 16: Clean generated production artifacts from the worktree**

Run:

```bash
rm -rf priv/static/assets priv/static/cache_manifest.json
```

Expected: generated production assets are removed because they are ignored and rebuilt inside Docker.

- [ ] **Step 17: Commit deployment support**

Run:

```bash
git add Dockerfile .dockerignore config/runtime.exs config/prod.exs lib/karuba_setup_web/components/layouts/root.html.heex assets/js/app.js
git add deploy/synology/docker-compose.yml deploy/synology/karuba-setup.env.example scripts/synology-build-image.sh scripts/synology-deploy-ssh.sh
git add test/karuba_setup_web/path_prefix_test.exs
git commit -m "chore: add Synology deployment support"
```

Expected: one commit containing path-prefix support, Docker release build, and Synology deploy files.

---

### Task 5: Documentation And Final Verification

**Files:**
- Modify: `README.md`
- Create: `docs/deployment/synology-nas.md`

**Interfaces:**
- Consumes: all implemented app behavior and deployment scripts.
- Produces: user-facing instructions for local development and Synology deployment.

- [ ] **Step 1: Replace the generated README**

Replace `README.md` with:

````markdown
# Karuba Setup

A small Phoenix LiveView app for generating Karuba explorer and temple setup positions.

## Local Development

Install dependencies and build assets:

```sh
mix setup
```

Start the server:

```sh
mix phx.server
```

Open:

```txt
http://localhost:4000
```

Run tests:

```sh
mix test
```

Run the full precommit check:

```sh
mix precommit
```

## Synology Defaults

The Synology deployment files default to:

- Host port: `4041`
- Container port: `4000`
- Image name: `karuba-setup`
- Container name: `karuba-setup`
- Reverse-proxy path: `/karuba-setup`

Build a NAS-ready bundle:

```sh
PLATFORM=linux/amd64 \
PHX_HOST=YOUR_NAS_OR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_PATH=/karuba-setup \
scripts/synology-build-image.sh
```

Deploy over SSH:

```sh
NAS_HOST=YOUR_NAS_OR_DOMAIN \
NAS_USER=YOUR_USER \
NAS_PATH=/volume1/docker/karuba-setup \
scripts/synology-deploy-ssh.sh
```
````

- [ ] **Step 2: Add the deployment guide**

Create `docs/deployment/synology-nas.md`:

````markdown
# Deploying Karuba Setup to a Synology NAS

Karuba Setup deploys as a Phoenix release container managed by Synology Container Manager.

## Defaults

- Project/container/image name: `karuba-setup`
- Host port: `4041`
- Container port: `4000`
- Reverse-proxy path: `/karuba-setup`
- Compose path on NAS: `/volume1/docker/karuba-setup`

## Build A Bundle

From the project root:

```sh
PLATFORM=linux/amd64 \
PHX_HOST=YOUR_NAS_OR_DOMAIN \
HOST_PORT=4041 \
PHX_URL_SCHEME=http \
PHX_URL_PORT=4041 \
PHX_URL_PATH=/karuba-setup \
scripts/synology-build-image.sh
```

Use `PLATFORM=linux/arm64` for ARM64 Synology models.

The script writes:

```txt
deploy/synology/dist/
  karuba-setup-<tag>-linux-amd64.tar.gz
  docker-compose.yml
  .env
```

## Deploy Over SSH

```sh
NAS_HOST=YOUR_NAS_OR_DOMAIN \
NAS_USER=YOUR_USER \
NAS_PATH=/volume1/docker/karuba-setup \
scripts/synology-deploy-ssh.sh
```

The script copies the bundle, loads the Docker image, and starts the Compose project.

## Reverse Proxy

When serving the app at `/karuba-setup`, set:

```dotenv
PHX_URL_PATH=/karuba-setup
PHX_CHECK_ORIGIN=https://YOUR_DOMAIN
```

Configure the reverse proxy to forward `/karuba-setup` to the container endpoint. The Phoenix app emits prefixed asset and LiveView socket URLs, so the browser requests `/karuba-setup/assets/...` and `/karuba-setup/live`.
````

- [ ] **Step 3: Run code formatting**

Run:

```bash
mix format
```

Expected: Elixir files are formatted.

- [ ] **Step 4: Run the full precommit check**

Run:

```bash
mix precommit
```

Expected: compile with warnings as errors, unused dependency check, formatting, and tests all pass.

- [ ] **Step 5: Start the development server for manual verification**

Run:

```bash
mix phx.server
```

Expected: Phoenix starts on `http://localhost:4000`. Open the page, confirm it shows `Karuba Setup`, four color rows, and the `Generate setup` button increments the setup count.

- [ ] **Step 6: Stop the development server**

Press `Ctrl-C` twice in the running server terminal.

Expected: the Phoenix server exits cleanly.

- [ ] **Step 7: Commit documentation and final formatting**

Run:

```bash
git add README.md docs/deployment/synology-nas.md
git add -u
git commit -m "docs: add Karuba setup run instructions"
```

Expected: one commit containing documentation and any formatting-only changes from `mix format`.

- [ ] **Step 8: Confirm the worktree is clean**

Run:

```bash
git status --short
```

Expected: no output.
