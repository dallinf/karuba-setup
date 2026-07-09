defmodule KarubaSetupWeb.SetupLive do
  use KarubaSetupWeb, :live_view

  alias KarubaSetup.Setup
  alias KarubaSetupWeb.SetupBoardComponent

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(
       setup: [],
       error: nil,
       generation: 0,
       presets: Setup.presets(),
       selected_preset_id: nil,
       active_preset: nil
     )
     |> generate_setup()}
  end

  @impl true
  def handle_event("generate_setup", _params, socket) do
    {:noreply, generate_setup(socket)}
  end

  @impl true
  def handle_event("select_preset", %{"preset" => ""}, socket) do
    {:noreply, assign(socket, selected_preset_id: nil, error: nil)}
  end

  def handle_event("select_preset", %{"preset" => preset_id}, socket) do
    {:noreply, assign(socket, selected_preset_id: preset_id, error: nil)}
  end

  @impl true
  def handle_event("use_preset", %{"preset" => preset_id}, socket) do
    case Setup.preset(preset_id) do
      {:ok, preset} ->
        {:noreply,
         socket
         |> assign(
           setup: sort_setup(preset.setup),
           selected_preset_id: Atom.to_string(preset.id),
           active_preset: preset.name,
           error: nil
         )
         |> update(:generation, &(&1 + 1))}

      :error ->
        {:noreply, assign(socket, error: "That curated setup is not available.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div
        id="karuba-setup-page"
        class="flex min-h-[calc(100vh-7rem)] flex-col gap-6 text-slate-950"
      >
        <section class="flex flex-col gap-3 border-b border-slate-200 pb-5">
          <p class="text-sm font-semibold uppercase tracking-wide text-emerald-700">Karuba</p>
          <div class="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
            <div>
              <h1 class="text-4xl font-black tracking-normal">Karuba Setup</h1>
              <p class="mt-2 text-base text-slate-600">All players use this same setup.</p>
            </div>
            <div class="flex flex-col gap-3 sm:flex-row sm:items-end">
              <button
                id="generate-setup-button"
                type="button"
                phx-click="generate_setup"
                class="inline-flex items-center justify-center rounded-md bg-emerald-700 px-4 py-3 text-sm font-bold text-white transition hover:bg-emerald-800"
              >
                Generate setup
              </button>

              <form
                id="curated-setup-form"
                phx-change="select_preset"
                phx-submit="use_preset"
                class="flex flex-col gap-2 sm:flex-row sm:items-end"
              >
                <label for="curated-setup-select" class="text-sm font-bold text-slate-700">
                  Curated setup
                </label>
                <select
                  id="curated-setup-select"
                  name="preset"
                  class="rounded-md border border-slate-300 bg-white px-3 py-3 text-sm text-slate-900"
                >
                  <option value="" selected={is_nil(@selected_preset_id)} disabled>
                    Choose a curated setup
                  </option>
                  <%= for preset <- @presets do %>
                    <option
                      value={preset.id}
                      selected={@selected_preset_id == Atom.to_string(preset.id)}
                    >
                      {preset.name}
                    </option>
                  <% end %>
                </select>
                <button
                  id="use-preset-button"
                  type="submit"
                  disabled={is_nil(@selected_preset_id)}
                  class="inline-flex items-center justify-center rounded-md bg-slate-800 px-4 py-3 text-sm font-bold text-white transition enabled:hover:bg-slate-950 disabled:cursor-not-allowed disabled:bg-slate-300"
                >
                  Use setup
                </button>
              </form>
            </div>
          </div>
        </section>

        <%= if @error do %>
          <p
            id="setup-error"
            class="rounded-md border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800"
          >
            {@error}
          </p>
        <% end %>

        <section class="grid items-start gap-6 lg:grid-cols-[minmax(0,0.95fr)_minmax(0,1.05fr)]">
          <SetupBoardComponent.board setup={@setup} active_preset={@active_preset} />

          <section class="overflow-hidden rounded-lg border border-slate-200 bg-white">
            <div class="flex items-center justify-between border-b border-slate-200 px-4 py-3">
              <h2 id="setup-title" class="text-lg font-black">
                <%= if @active_preset do %>
                  {@active_preset} setup
                <% else %>
                  Explorer and temple positions
                <% end %>
              </h2>
              <p id="generation-count" class="text-sm font-semibold text-slate-500">
                Setup {@generation}
              </p>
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
                          <span class={[
                            "size-4 rounded-full border border-slate-300",
                            color_swatch_class(entry.color)
                          ]}>
                          </span>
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
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp generate_setup(socket) do
    case Setup.generate([]) do
      {:ok, setup} ->
        socket
        |> assign(
          setup: sort_setup(setup),
          active_preset: nil,
          selected_preset_id: nil,
          error: nil
        )
        |> update(:generation, &(&1 + 1))

      {:error, :exhausted_attempts} ->
        assign(socket,
          setup: [],
          active_preset: nil,
          selected_preset_id: nil,
          error: "Could not generate a valid setup. Try again."
        )
    end
  end

  defp sort_setup(setup) do
    color_order = Setup.colors()

    Enum.sort_by(setup, fn entry ->
      Enum.find_index(color_order, &(&1 == entry.color))
    end)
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
