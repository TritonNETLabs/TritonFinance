# Settings an install of Sure, the app Triton Finance is based on, may still have
# in its environment under SURE_. A TRITON_FINANCE_ value wins.
ENV.keys.grep(/\ASURE_/).each do |name|
  ENV[name.sub("SURE_", "TRITON_FINANCE_")] ||= ENV[name]
end
