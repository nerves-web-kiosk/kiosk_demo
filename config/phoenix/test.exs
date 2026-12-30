import Config

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :kiosk_demo, KioskDemoWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "KDWBC8aVVr1IAe0UrtLkujZs2LNHZupBGAHNNkJc/Uk9exEmtN0wGtML4nZAVndA",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Simulate GPIOs, so that tests never touch real pins when they run on a Raspberry Pi. This is
# a compile-time setting. After changing it, run
# `MIX_ENV=test mix deps.compile circuits_gpio --force`.
config :circuits_gpio, default_backend: {Circuits.GPIO.CDev, test: true}
