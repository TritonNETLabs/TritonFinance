if ENV["SENTRY_DSN"].present?
  Sentry.init do |config|
    config.dsn = ENV["SENTRY_DSN"]
    config.environment = ENV["RAILS_ENV"]
    config.breadcrumbs_logger = [ :active_support_logger, :http_logger ]
    config.enabled_environments = %w[production]

    # Send what Rails.error reports: off by default in sentry-rails, so handled errors reached no one.
    config.rails.register_error_subscriber = true

    # Forward Ruby Logger output as Sentry logs. sentry-ruby 7 sends logs with no
    # separate switch, so the patch is all it takes.
    config.enabled_patches = [ :logger ]

    # Set traces_sample_rate to 1.0 to capture 100%
    # of transactions for performance monitoring.
    # We recommend adjusting this value in production.
    config.traces_sample_rate = 0.25

    # Set profiles_sample_rate to profile 100%
    # of sampled transactions.
    # We recommend adjusting this value in production.
    config.profiles_sample_rate = 0.25

    config.release = Rails.root.join(".triton-finance-version").read.strip rescue nil
    config.profiler_class = Sentry::Vernier::Profiler
  end
end
