defmodule PokeBot.Application do
  use Application

  require Logger

  @impl true
  def start(_type, _args) do
    children =
      [PokeBot.Store]
      |> maybe_add_consumer()

    opts = [strategy: :one_for_one, name: PokeBot.Supervisor]
    Supervisor.start_link(children, opts)
  end

  defp maybe_add_consumer(children) do
    cond do
      not Application.get_env(:poke_bot, :start_consumer, true) ->
        children

      is_nil(Application.get_env(:nostrum, :token)) ->
        Logger.warning("BOT_TOKEN not set. Starting without the Discord consumer.")
        children

      true ->
        children ++ [PokeBot.Consumer]
    end
  end
end
