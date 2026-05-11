import Config

env_file = Path.expand("../.env", __DIR__)

if config_env() != :test and File.exists?(env_file) do
  env_file
  |> File.stream!()
  |> Stream.map(&String.trim/1)
  |> Stream.reject(&(&1 == "" or String.starts_with?(&1, "#")))
  |> Enum.each(fn line ->
    case String.split(line, "=", parts: 2) do
      [key, value] ->
        if System.get_env(key) in [nil, ""] do
          System.put_env(key, String.trim(value, "\""))
        end

      _ ->
        :ignore
    end
  end)
end

if bot_token = System.get_env("BOT_TOKEN") do
  config :nostrum, token: bot_token
end

if application_id = System.get_env("DISCORD_APPLICATION_ID") do
  config :poke_bot, discord_application_id: application_id
end

if public_key = System.get_env("DISCORD_PUBLIC_KEY") do
  config :poke_bot, discord_public_key: public_key
end
