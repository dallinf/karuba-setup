import Config

if System.get_env("PHX_SERVER") do
  config :karuba_setup, KarubaSetupWeb.Endpoint, server: true
end

config :karuba_setup, KarubaSetupWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

if config_env() == :prod do
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"
  url_scheme = System.get_env("PHX_URL_SCHEME", "https")
  url_port = String.to_integer(System.get_env("PHX_URL_PORT", "443"))
  url_path = System.get_env("PHX_URL_PATH", "/")

  check_origin =
    System.get_env("PHX_CHECK_ORIGIN", "")
    |> String.split(",", trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))

  config :karuba_setup, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  endpoint_config = [
    url: [host: host, port: url_port, scheme: url_scheme, path: url_path],
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
  ]

  endpoint_config =
    if check_origin == [] do
      endpoint_config
    else
      Keyword.put(endpoint_config, :check_origin, check_origin)
    end

  config :karuba_setup, KarubaSetupWeb.Endpoint, endpoint_config
end
