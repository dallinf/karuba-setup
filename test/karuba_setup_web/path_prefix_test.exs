defmodule KarubaSetupWeb.PathPrefixTest do
  use KarubaSetupWeb.ConnCase

  test "root layout emits deployment-prefixed asset and live socket paths", %{conn: conn} do
    endpoint_config =
      :ets.tab2list(KarubaSetupWeb.Endpoint)
      |> Keyword.delete(:__config__)

    on_exit(fn ->
      KarubaSetupWeb.Endpoint.config_change(%{KarubaSetupWeb.Endpoint => endpoint_config}, [])
    end)

    KarubaSetupWeb.Endpoint.config_change(
      %{
        KarubaSetupWeb.Endpoint =>
          Keyword.put(endpoint_config, :url, host: "example.com", path: "/karuba-setup")
      },
      []
    )

    document =
      conn
      |> get("/")
      |> html_response(200)
      |> LazyHTML.from_fragment()

    assert document
           |> LazyHTML.query("link[rel='stylesheet']")
           |> LazyHTML.attribute("href") == ["/karuba-setup/assets/css/app.css"]

    script = LazyHTML.query(document, "script[type='text/javascript']")

    assert LazyHTML.attribute(script, "src") == ["/karuba-setup/assets/js/app.js"]
    assert LazyHTML.attribute(script, "data-live-socket-path") == ["/karuba-setup/live"]
  end
end
