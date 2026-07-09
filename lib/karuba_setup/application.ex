defmodule KarubaSetup.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      KarubaSetupWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:karuba_setup, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: KarubaSetup.PubSub},
      # Start a worker by calling: KarubaSetup.Worker.start_link(arg)
      # {KarubaSetup.Worker, arg},
      # Start to serve requests, typically the last entry
      KarubaSetupWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: KarubaSetup.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    KarubaSetupWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
