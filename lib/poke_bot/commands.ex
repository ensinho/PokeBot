defmodule PokeBot.Commands do
  alias PokeBot.ApiClient
  alias PokeBot.PokeApi
  alias PokeBot.Store

  @nominatim_headers [{"User-Agent", "PokeBot/1.0 (academic project)"}]
  @time_api_url "https://timeapi.io/api/Time/current/zone?timeZone=America/Sao_Paulo"

  def help do
    [
      "!help - lista os comandos atuais",
      "!ping - responde sem parametros usando a Advice Slip API",
      "!pokedex <pokemon> - busca um Pokemon na PokeAPI com imagem",
      "!carta <pokemon> - consulta a Pokemon TCG API",
      "!cambio <valor> <de> <para> - converte moedas com a Frankfurter API",
      "!postal <pais> <codigo> - consulta codigo postal internacional com a Zippopotam.us",
      "!lembrar [texto] - salva ou lista lembretes em JSON com horario da TimeAPI",
      "!curiosidade <cidade> - combina Nominatim e Open-Meteo"
    ]
    |> Enum.join("\n")
  end

  def ping do
    case ApiClient.get_json("https://api.adviceslip.com/advice") do
      {:ok, %{"slip" => %{"advice" => advice}}} ->
        "Pong! O bot esta online. Dica do dia: #{advice}"

      {:error, _reason} ->
        "Pong! O bot esta online, mas a API de dicas nao respondeu agora."
    end
  end

  def pokedex(name) do
    case PokeApi.fetch_pokemon(name) do
      {:ok, pokemon} -> format_pokemon(pokemon)
      {:error, :not_found} -> "Nao encontrei esse Pokemon."
      {:error, _reason} -> "Nao consegui consultar a PokeAPI agora."
    end
  end

  def carta(name) do
    query_name = name |> String.trim() |> URI.encode()
    url = "https://api.pokemontcg.io/v2/cards?q=name:#{query_name}&pageSize=1"

    case ApiClient.get_json(url) do
      {:ok, %{"data" => [card | _]}} ->
        format_card(card)

      {:ok, %{"data" => []}} ->
        "Nao encontrei carta para esse Pokemon."

      {:error, _reason} ->
        "Nao consegui consultar a Pokemon TCG API agora."
    end
  end

  def cambio(amount, from_currency, to_currency) do
    with {:ok, parsed_amount} <- parse_amount(amount),
         url <- cambio_url(parsed_amount, from_currency, to_currency),
         {:ok, %{"date" => date, "rates" => rates}} <- ApiClient.get_json(url),
         {:ok, converted_amount} <- fetch_currency(rates, to_currency) do
      "#{format_decimal(parsed_amount)} #{String.upcase(from_currency)} = #{format_decimal(converted_amount)} #{String.upcase(to_currency)} na cotacao de #{date}."
    else
      {:error, :invalid_amount} ->
        "Use: !cambio <valor> <de> <para>"

      {:error, :not_found} ->
        "Nao encontrei uma cotacao para essas moedas."

      {:error, _reason} ->
        "Nao consegui consultar a API de cambio agora."
    end
  end

  def postal(country_code, postal_code) do
    country_code
    |> normalize_country()
    |> lookup_international_postal(postal_code)
  end

  def lembrar(user_id, []), do: list_notes(user_id)

  def lembrar(user_id, words) do
    text = Enum.join(words, " ")
    note_entry = build_note_entry(text, fetch_time_data())
    count = Store.remember(user_id, note_entry)

    "Anotado em #{note_entry["date"]} #{note_entry["time"]}. Agora voce tem #{count} lembrete(s) salvo(s)."
  end

  def curiosidade(city) do
    with {:ok, location} <- geocode_city(city),
         {:ok, weather} <- fetch_weather(location["lat"], location["lon"]) do
      format_curiosity(location, weather)
    else
      {:error, :not_found} ->
        "Nao encontrei essa cidade."

      {:error, _reason} ->
        "Nao consegui montar a curiosidade dessa cidade agora."
    end
  end

  defp format_pokemon(%{
         "abilities" => abilities,
         "height" => height,
         "name" => name,
      "sprites" => sprites,
         "types" => types,
         "weight" => weight
       }) do
    types_text =
      types
      |> Enum.map(& &1["type"]["name"])
      |> Enum.join(", ")

    abilities_text =
      abilities
      |> Enum.map(& &1["ability"]["name"])
      |> Enum.join(", ")

    details =
      "#{String.capitalize(name)} | altura: #{height} | peso: #{weight} | tipos: #{types_text} | habilidades: #{abilities_text}"

    case pokemon_image(sprites) do
      nil -> details
      image_url -> details <> "\n" <> image_url
    end
  end

  defp format_card(card) do
    types = card["types"] || ["desconhecido"]
    set_name = get_in(card, ["set", "name"]) || "set desconhecido"
    image = get_in(card, ["images", "small"]) || "imagem indisponivel"

    "#{card["name"]} | HP: #{card["hp"] || "?"} | tipos: #{Enum.join(types, ", ")} | set: #{set_name} | imagem: #{image}"
  end

  defp list_notes(user_id) do
    prefix = current_time_prefix(fetch_time_data())
    notes = Store.notes(user_id)

    prefix <> format_notes(notes)
  end

  defp current_time_prefix(%{"date" => date, "time" => time}), do: "Agora em Sao Paulo: #{date} #{time}.\n"
  defp current_time_prefix(_time_data), do: ""

  defp format_notes([]), do: "Voce ainda nao tem lembretes salvos."

  defp format_notes(notes) do
    notes
    |> Enum.with_index(1)
    |> Enum.map(fn {note, index} -> "#{index}. #{format_note(note)}" end)
    |> Enum.join("\n")
    |> then(&"Seus lembretes:\n" <> &1)
  end

  defp format_note(%{"date" => date, "text" => text, "time" => time}), do: "[#{date} #{time}] #{text}"
  defp format_note(note) when is_binary(note), do: note

  defp parse_amount(amount) do
    case Float.parse(amount) do
      {parsed_amount, ""} -> {:ok, parsed_amount}
      _ -> {:error, :invalid_amount}
    end
  end

  defp cambio_url(amount, from_currency, to_currency) do
    encoded_from = String.upcase(from_currency)
    encoded_to = String.upcase(to_currency)

    "https://api.frankfurter.dev/v1/latest?amount=#{format_decimal(amount)}&from=#{encoded_from}&to=#{encoded_to}"
  end

  defp normalize_country(country_code) do
    country_code
    |> String.trim()
    |> String.downcase()
  end

  defp lookup_international_postal(country_code, postal_code) do
    url = "https://api.zippopotam.us/#{country_code}/#{URI.encode(postal_code)}"

    case ApiClient.get_json(url) do
      {:ok, %{"country" => country, "places" => [place | _]}} ->
        "#{postal_code} em #{country}: #{place["place name"]}, #{place["state"]} (#{place["state abbreviation"]}), lat #{place["latitude"]}, lon #{place["longitude"]}."

      {:error, :not_found} ->
        "Nao encontrei esse codigo postal para o pais informado."

      {:error, _reason} ->
        "Nao consegui consultar a API postal agora."
    end
  end

  defp pokemon_image(sprites) do
    get_in(sprites, ["other", "official-artwork", "front_default"]) || sprites["front_default"]
  end

  defp fetch_currency(rates, to_currency) do
    currency = String.upcase(to_currency)

    case Map.fetch(rates, currency) do
      {:ok, amount} -> {:ok, amount}
      :error -> {:error, :not_found}
    end
  end

  defp format_decimal(number) when is_integer(number), do: Integer.to_string(number)
  defp format_decimal(number), do: :erlang.float_to_binary(number, decimals: 2)

  defp build_note_entry(text, %{"date" => date, "time" => time}) do
    %{"date" => date, "text" => text, "time" => time}
  end

  defp build_note_entry(text, _time_data) do
    %{"date" => "data indisponivel", "text" => text, "time" => "hora indisponivel"}
  end

  defp fetch_time_data do
    case ApiClient.get_json(@time_api_url) do
      {:ok, %{"date" => _date, "time" => _time} = time_data} -> time_data
      {:error, _reason} -> %{}
    end
  end

  defp geocode_city(city) do
    url = "https://nominatim.openstreetmap.org/search?q=#{URI.encode(city)}&format=jsonv2&limit=1"

    case ApiClient.get_json(url, @nominatim_headers) do
      {:ok, [location | _rest]} -> {:ok, location}
      {:ok, []} -> {:error, :not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  defp fetch_weather(latitude, longitude) do
    url =
      "https://api.open-meteo.com/v1/forecast?latitude=#{latitude}&longitude=#{longitude}&current_weather=true"

    case ApiClient.get_json(url) do
      {:ok, %{"current_weather" => _weather} = response} -> {:ok, response}
      {:error, reason} -> {:error, reason}
    end
  end

  defp format_curiosity(location, %{"current_weather" => weather}) do
    city_label =
      location["display_name"]
      |> String.split(",")
      |> Enum.take(2)
      |> Enum.join(",")
      |> String.trim()

    suggestion = pokemon_style(weather["temperature"], weather["weathercode"])

    "#{city_label} esta com #{weather["temperature"]}C e ventos de #{weather["windspeed"]} km/h. Um time com vibe #{suggestion} combina com esse clima."
  end

  defp pokemon_style(temperature, weather_code) do
    cond do
      weather_code in [95, 96, 99] -> "Electric"
      weather_code in [51, 53, 55, 61, 63, 65, 80, 81, 82] -> "Water"
      temperature >= 30 -> "Fire"
      temperature <= 18 -> "Ice"
      true -> "Grass"
    end
  end
end
