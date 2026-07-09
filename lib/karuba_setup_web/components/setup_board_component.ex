defmodule KarubaSetupWeb.SetupBoardComponent do
  use KarubaSetupWeb, :html

  @beach_left_positions Enum.to_list(10..50//10)
  @beach_bottom_positions Enum.to_list(60..110//10)
  @jungle_top_positions Enum.to_list(10..60//10)
  @jungle_right_positions Enum.to_list(70..110//10)

  attr :setup, :list, required: true
  attr :active_preset, :string, default: nil

  def board(assigns) do
    assigns =
      assign(assigns,
        beach_left_positions: @beach_left_positions,
        beach_bottom_positions: @beach_bottom_positions,
        jungle_top_positions: @jungle_top_positions,
        jungle_right_positions: @jungle_right_positions,
        title: board_title(assigns.active_preset)
      )

    ~H"""
    <section
      id="karuba-player-board"
      class="karuba-player-board"
      aria-labelledby="player-board-title"
    >
      <h2 id="player-board-title" class="karuba-player-board__title">{@title}</h2>
      <div class="karuba-player-board__frame">
        <div class="karuba-player-board__top-edge" role="group" aria-label="Jungle 10 through 60">
          <%= for number <- @jungle_top_positions do %>
            <.edge_position
              setup={@setup}
              edge={:jungle}
              number={number}
              role={:temple}
              position_class="karuba-player-board__position--jungle"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__left-edge" role="group" aria-label="Beach 10 through 50">
          <%= for number <- @beach_left_positions do %>
            <.edge_position
              setup={@setup}
              edge={:beach}
              number={number}
              role={:explorer}
              position_class="karuba-player-board__position--beach"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__grid" aria-hidden="true">
          <%= for _ <- 1..30 do %>
            <span class="karuba-player-board__cell"></span>
          <% end %>
        </div>

        <div class="karuba-player-board__right-edge" role="group" aria-label="Jungle 70 through 110">
          <%= for number <- @jungle_right_positions do %>
            <.edge_position
              setup={@setup}
              edge={:jungle}
              number={number}
              role={:temple}
              position_class="karuba-player-board__position--jungle"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__bottom-edge" role="group" aria-label="Beach 60 through 110">
          <%= for number <- @beach_bottom_positions do %>
            <.edge_position
              setup={@setup}
              edge={:beach}
              number={number}
              role={:explorer}
              position_class="karuba-player-board__position--beach"
            />
          <% end %>
        </div>
      </div>
    </section>
    """
  end

  attr :setup, :list, required: true
  attr :edge, :atom, required: true
  attr :number, :integer, required: true
  attr :role, :atom, required: true
  attr :position_class, :string, required: true

  defp edge_position(assigns) do
    assigns =
      assign(
        assigns,
        :entry,
        piece_for(assigns.setup, assigns.role, assigns.edge, assigns.number)
      )

    ~H"""
    <div
      id={"#{@edge}-position-#{@number}"}
      class={["karuba-player-board__position", @position_class]}
    >
      <span class="karuba-player-board__number">{@number}</span>
      <%= if @entry do %>
        <span
          id={"#{@role}-#{@entry.color}"}
          class={[
            "karuba-player-board__marker",
            "karuba-player-board__marker--#{@role}",
            "karuba-player-board__marker--#{@entry.color}"
          ]}
          role="img"
          aria-label={"#{color_label(@entry.color)} #{role_label(@role)} at #{edge_label(@edge)} #{@number}"}
        >
          <span class={if @role == :temple, do: "karuba-player-board__marker-letter--temple"}>
            {marker_label(@role)}
          </span>
        </span>
      <% end %>
    </div>
    """
  end

  defp piece_for(setup, role, edge, number) do
    Enum.find(setup, fn entry ->
      piece = Map.fetch!(entry, role)
      piece.edge == edge and piece.number == number
    end)
  end

  defp board_title(nil), do: "Player board"
  defp board_title(active_preset), do: "#{active_preset} player board"

  defp marker_label(:explorer), do: "E"
  defp marker_label(:temple), do: "T"

  defp role_label(:explorer), do: "explorer"
  defp role_label(:temple), do: "temple"

  defp edge_label(:beach), do: "Beach"
  defp edge_label(:jungle), do: "Jungle"

  defp color_label(:purple), do: "Purple"
  defp color_label(:brown), do: "Brown"
  defp color_label(:blue), do: "Blue"
  defp color_label(:yellow), do: "Yellow"
end
