defmodule PokeBot.PokeApi do
  alias PokeBot.ApiClient

  @base_url "https://pokeapi.co/api/v2"

  def normalize_name(name) do
    name
    |> String.trim()
    |> String.downcase()
    |> String.replace(" ", "-")
  end

  def fetch_pokemon(name) do
    name = normalize_name(name)
    url = "#{@base_url}/pokemon/#{URI.encode(name)}"

    ApiClient.get_json(url)
  end
end
