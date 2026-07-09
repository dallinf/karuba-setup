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
  @type preset_id ::
          :corner_dance
          | :crosscurrents
          | :golden_channel
          | :outer_reach
          | :rising_tide
          | :jungle_echo
  @type preset :: %{
          id: preset_id(),
          name: String.t(),
          setup: [entry()]
        }

  @presets [
    %{
      id: :corner_dance,
      name: "Corner Dance",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 10},
          temple: %{edge: :jungle, number: 40}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 40},
          temple: %{edge: :jungle, number: 10}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 80},
          temple: %{edge: :jungle, number: 110}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 110},
          temple: %{edge: :jungle, number: 80}
        }
      ]
    },
    %{
      id: :crosscurrents,
      name: "Crosscurrents",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 10},
          temple: %{edge: :jungle, number: 110}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 40},
          temple: %{edge: :jungle, number: 80}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 80},
          temple: %{edge: :jungle, number: 40}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 110},
          temple: %{edge: :jungle, number: 10}
        }
      ]
    },
    %{
      id: :golden_channel,
      name: "Golden Channel",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 30},
          temple: %{edge: :jungle, number: 90}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 50},
          temple: %{edge: :jungle, number: 70}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 70},
          temple: %{edge: :jungle, number: 50}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 90},
          temple: %{edge: :jungle, number: 30}
        }
      ]
    },
    %{
      id: :outer_reach,
      name: "Outer Reach",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 10},
          temple: %{edge: :jungle, number: 80}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 30},
          temple: %{edge: :jungle, number: 100}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 90},
          temple: %{edge: :jungle, number: 20}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 110},
          temple: %{edge: :jungle, number: 40}
        }
      ]
    },
    %{
      id: :rising_tide,
      name: "Rising Tide",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 20},
          temple: %{edge: :jungle, number: 40}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 40},
          temple: %{edge: :jungle, number: 70}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 70},
          temple: %{edge: :jungle, number: 100}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 100},
          temple: %{edge: :jungle, number: 60}
        }
      ]
    },
    %{
      id: :jungle_echo,
      name: "Jungle Echo",
      setup: [
        %{
          color: :purple,
          explorer: %{edge: :beach, number: 20},
          temple: %{edge: :jungle, number: 90}
        },
        %{
          color: :brown,
          explorer: %{edge: :beach, number: 50},
          temple: %{edge: :jungle, number: 20}
        },
        %{
          color: :blue,
          explorer: %{edge: :beach, number: 90},
          temple: %{edge: :jungle, number: 60}
        },
        %{
          color: :yellow,
          explorer: %{edge: :beach, number: 100},
          temple: %{edge: :jungle, number: 50}
        }
      ]
    }
  ]

  @spec colors() :: [color()]
  def colors, do: @colors

  @spec positions() :: [integer()]
  def positions, do: @positions

  @spec presets() :: [preset()]
  def presets, do: @presets

  @spec preset(term()) :: {:ok, preset()} | :error
  def preset(id) when is_atom(id), do: find_preset(&(&1.id == id))

  def preset(id) when is_binary(id), do: find_preset(&(Atom.to_string(&1.id) == id))

  def preset(_id), do: :error

  @spec generate(keyword()) :: {:ok, [entry()]} | {:error, :exhausted_attempts}
  def generate(opts \\ []) do
    case Keyword.get(opts, :max_attempts, 100) do
      attempts when attempts <= 0 ->
        {:error, :exhausted_attempts}

      attempts ->
        do_generate(attempts)
    end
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

  defp find_preset(predicate) do
    case Enum.find(@presets, predicate) do
      nil -> :error
      preset -> {:ok, preset}
    end
  end

  defp random_positions do
    @positions |> Enum.shuffle() |> Enum.take(4)
  end

  defp valid_setup?(setup) do
    Enum.all?(setup, fn entry ->
      valid_pair?(entry.explorer.number, entry.temple.number)
    end)
  end

  defp index_for(number), do: div(number - 10, 10)
  defp reverse_index_for(number), do: 10 - index_for(number)
end
