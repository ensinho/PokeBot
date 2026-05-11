defmodule PokeBot.Store do
  use GenServer

  @default_state %{}

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def remember(user_id, entry) do
    GenServer.call(__MODULE__, {:remember, to_string(user_id), entry})
  end

  def notes(user_id) do
    GenServer.call(__MODULE__, {:notes, to_string(user_id)})
  end

  @impl true
  def init(_opts) do
    {:ok, load_state()}
  end

  @impl true
  def handle_call({:remember, user_id, entry}, _from, state) do
    updated_notes = Map.get(state, user_id, []) ++ [entry]
    new_state = Map.put(state, user_id, updated_notes)

    persist!(new_state)

    {:reply, length(updated_notes), new_state}
  end

  @impl true
  def handle_call({:notes, user_id}, _from, state) do
    {:reply, Map.get(state, user_id, []), state}
  end

  defp load_state do
    path = store_path()

    if File.exists?(path) do
      case File.read(path) do
        {:ok, contents} ->
          case Jason.decode(contents) do
            {:ok, decoded} when is_map(decoded) -> decoded
            _ -> @default_state
          end

        {:error, _reason} ->
          @default_state
      end
    else
      @default_state
    end
  end

  defp persist!(state) do
    path = store_path()

    path
    |> Path.dirname()
    |> File.mkdir_p!()

    path
    |> File.write!(Jason.encode!(state, pretty: true))
  end

  defp store_path do
    Application.get_env(:poke_bot, :store_path, "data/notes.json")
  end
end
