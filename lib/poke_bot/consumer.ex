defmodule PokeBot.Consumer do
  use Nostrum.Consumer

  alias Nostrum.Api.Message
  alias PokeBot.Commands

  def handle_event({:MESSAGE_CREATE, %{author: %{bot: true}}, _ws_state}), do: :ignore

  def handle_event({:MESSAGE_CREATE, msg, _ws_state}) do
    msg.content
    |> parse_command()
    |> handle_message(msg)
  end

  def handle_event(_event), do: :ignore

  def parse_command(content) when is_binary(content) do
    content
    |> String.trim()
    |> String.split(~r/\s+/, trim: true)
  end

  def parse_command(_content), do: []

  defp handle_message([], _msg), do: :ignore
  defp handle_message(["!help"], msg), do: reply(msg, Commands.help())
  defp handle_message(["!ping"], msg), do: reply(msg, Commands.ping())
  defp handle_message(["!pokedex"], msg), do: reply(msg, "Use: !pokedex <pokemon>")
  defp handle_message(["!pokemon"], msg), do: reply(msg, "Use: !pokemon <pokemon>")

  defp handle_message(["!pokedex" | pokemon_parts], msg) do
    reply(msg, pokemon_parts |> Enum.join(" ") |> Commands.pokedex())
  end

  defp handle_message(["!pokemon" | pokemon_parts], msg) do
    reply(msg, pokemon_parts |> Enum.join(" ") |> Commands.pokedex())
  end

  defp handle_message(["!carta"], msg), do: reply(msg, "Use: !carta <pokemon>")

  defp handle_message(["!carta" | card_parts], msg) do
    reply(msg, card_parts |> Enum.join(" ") |> Commands.carta())
  end

  defp handle_message(["!cambio", amount, from_currency, to_currency], msg) do
    reply(msg, Commands.cambio(amount, from_currency, to_currency))
  end

  defp handle_message(["!cambio" | _parts], msg), do: reply(msg, "Use: !cambio <valor> <de> <para>")

  defp handle_message(["!postal", country_code, postal_code], msg) do
    reply(msg, Commands.postal(country_code, postal_code))
  end

  defp handle_message(["!postal" | _parts], msg), do: reply(msg, "Use: !postal <pais> <codigo>")
  defp handle_message(["!lembrar"], msg), do: reply(msg, Commands.lembrar(msg.author.id, []))
  defp handle_message(["!lembretes"], msg), do: reply(msg, Commands.lembrar(msg.author.id, []))
  defp handle_message(["!lembrar" | words], msg), do: reply(msg, Commands.lembrar(msg.author.id, words))
  defp handle_message(["!curiosidade"], msg), do: reply(msg, "Use: !curiosidade <cidade>")

  defp handle_message(["!curiosidade" | city_parts], msg) do
    reply(msg, city_parts |> Enum.join(" ") |> Commands.curiosidade())
  end

  defp handle_message(_parts, _msg), do: :ignore

  defp reply(%{channel_id: channel_id}, message) when is_binary(message) do
    Message.create(channel_id, message)
  end

  defp reply(_msg, _message), do: :ignore
end
