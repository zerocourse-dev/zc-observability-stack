# frozen_string_literal: true

require_relative "lib/telemetry"
require_relative "app/checkout_app"

# Configure telemetry at boot. Until you implement Telemetry.configure!,
# the server still boots (so the test suite can run and show you red
# specs) — it just is not exporting anything yet.
begin
  Telemetry.configure!
rescue NotImplementedError => e
  warn "[boot] telemetry not configured yet: #{e.message}"
end

run CheckoutApp
