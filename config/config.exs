import Config

config :poke_bot,
  start_consumer: true,
  store_path: "data/notes.json"

config :nostrum,
  gateway_intents: :all,
  ffmpeg: false
