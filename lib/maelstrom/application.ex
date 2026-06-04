defmodule Maelstrom.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application
  alias Maelstrom.Node.{Ingress, Egress, Process}

  @impl true
  def start(_type, _args) do
    children = [
      {Egress, name: :egress},
      {Process, name: :process},
      {Ingress, name: :ingress}
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Maelstrom.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
