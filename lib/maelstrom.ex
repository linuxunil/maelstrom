defmodule Maelstrom do
  alias Maelstrom.Protocol
  alias Maelstrom.Messages.{Message, Init}
  require Logger

  defmodule CLI do
    def main(_) do
      {:ok, _} = Application.ensure_all_started(:maelstrom)
    end
  end

  defmodule Node do
    defmodule Ingress do
      use GenServer

      # Node State
      @type t() :: %__MODULE__{
              msg_id: non_neg_integer(),
              node_id: non_neg_integer(),
              neighbors: [binary()],
              topology: [binary()]
            }

      defstruct [:msg_id, :node_id, :neighbors, :topology]

      def start_link(opts) do
        name = Keyword.get(opts, :name)
        GenServer.start_link(__MODULE__, opts, name: name)
      end

      @impl true
      def init(_init_arg) do
        send(self(), :accept)
        {:ok, %__MODULE__{}}
      end

      @impl true
      def handle_info(:accept, %__MODULE__{} = state) do
        case IO.gets("") |> Jason.decode() do
          {:ok, msg} -> send(self(), {:handle, msg})
          {:error, reason} -> Logger.error("Error unmarshaling: #{reason}")
        end

        {:noreply, state}
      end

      @impl true
      def handle_info({:topology, topo}, %__MODULE__{} = state) do
        state = %{state | topology: topo.extra["topology"][state[:node_id]]}
        send(self(), :accept)
        {:noreply, state}
      end

      @impl true
      def handle_call({:init, init}, _from, %__MODULE__{} = state) do
        state = %{state | node_id: init.node_id}
        state = %{state | neighbors: init.node_ids}
        send(self(), :accept)
        {:reply, :ok, state}
      end
    end
  end

  defmodule Node.Egress do
    use GenServer

    @type t() :: %__MODULE__{
            msg_id: non_neg_integer()
          }
    defstruct [:msg_id]

    def start_link(opts) do
      name = Keyword.get(opts, :name)
      GenServer.start_link(__MODULE__, opts, name: name)
    end

    @impl true
    def init(_init_arg) do
      send(self(), :accept)
      {:ok, %__MODULE__{msg_id: 0}}
    end

    @impl true
    def handle_cast({:reply, msg}, state) do
      msg
      |> Protocol.build_reply()
      |> Jason.encode_to_iodata()
      |> IO.puts()

      state = struct!(state, msg_id: state.msg_id + 1)
      send(self(), :accept)
      {:noreply, state}
    end
  end

  defmodule Node.Process do
    use GenServer

    def start_link(opts) do
      name = Keyword.get(opts, :name)
      GenServer.start_link(__MODULE__, [], name: name)
    end

    @impl true
    def init(_init_arg) do
      {:ok, %{}}
    end

    @impl true
    def handle_cast({:handle, %Message{type: "echo"} = msg}, state) do
      GenServer.cast(:egress, {:reply, msg})
      {:noreply, state}
    end

    @impl true
    def handle_cast({:handle, %Init{} = msg}, state) do
      :ok = GenServer.call(:ingress, {:init, msg})
      GenServer.cast(:egress, {:reply, msg})
      {:noreply, state}
    end
  end
end
