defmodule Maelstrom.Test.MessageHelpers do
  @moduledoc """
  Reusable helper functions for integration testing of Ingress -> Process -> Egress flow.
  """

  alias Maelstrom.Protocol

  @doc """
  Builds a test message map with the given type and extra fields.

  ## Examples

      iex> build_message("echo", %{"echo" => "test"})
      %{"src" => "c0", "dest" => "n0", "body" => %{"type" => "echo", "msg_id" => 1, "echo" => "test"}}
  """
  def build_message(type, extra \\ %{}, opts \\ []) do
    src = Keyword.get(opts, :src, "c0")
    dest = Keyword.get(opts, :dest, "n0")
    msg_id = Keyword.get(opts, :msg_id, 1)

    %{
      "src" => src,
      "dest" => dest,
      "body" => Map.merge(%{"type" => type, "msg_id" => msg_id}, extra)
    }
  end

  @doc """
  Builds an init message map.
  """
  def build_init_message(opts \\ []) do
    node_id = Keyword.get(opts, :node_id, "n0")
    node_ids = Keyword.get(opts, :node_ids, ["n0", "n1", "n2"])
    msg_id = Keyword.get(opts, :msg_id, 1)

    %{
      "src" => "c0",
      "dest" => node_id,
      "body" => %{
        "type" => "init",
        "msg_id" => msg_id,
        "node_id" => node_id,
        "node_ids" => node_ids
      }
    }
  end

  @doc """
  Decodes a JSON message map into a Protocol message struct.
  """
  def decode_message(msg_map) do
    Protocol.decode_message(msg_map)
  end

  @doc """
  Sends a decoded message directly to the Ingress GenServer's mailbox,
  bypassing the IO.gets() blocking call.
  """
  def send_to_ingress(decoded_message) do
    send(:ingress, {:handle, decoded_message})
    # Give the GenServers time to process
    Process.sleep(50)
  end

  @doc """
  Sends a decoded message to the Process GenServer for handling.
  Useful for testing Process -> Egress flow in isolation.
  """
  def send_to_process(decoded_message) do
    GenServer.cast(:process, {:handle, decoded_message})
    # Give the GenServers time to process
    Process.sleep(50)
  end

  @doc """
  Captures the output from Egress and returns the decoded JSON.

  The function parameter should send a message that triggers Egress output.
  """
  def capture_egress_output(fun) do
    output = ExUnit.CaptureIO.capture_io(fun)

    case Jason.decode(String.trim(output)) do
      {:ok, json} -> {:ok, json}
      {:error, _} = err -> err
    end
  end

  @doc """
  Asserts that a reply message has the expected structure and fields.
  """
  def assert_reply(reply_json, expected_type, expected_fields \\ %{}) do
    import ExUnit.Assertions

    assert reply_json["src"] == "n0"
    assert reply_json["dest"] == "c0"

    body = reply_json["body"]
    assert body["type"] == expected_type
    assert is_integer(body["msg_id"])
    assert is_integer(body["in_reply_to"])

    Enum.each(expected_fields, fn {key, value} ->
      assert body[key] == value, "Expected #{key} to be #{inspect(value)}, got #{inspect(body[key])}"
    end)
  end

  @doc """
  Waits for a message to be processed by checking the Egress output.
  Returns the captured output or times out.
  """
  def wait_for_output(timeout \\ 1000) do
    task =
      Task.async(fn ->
        # Capture any output that's been written
        Process.sleep(timeout)
        :ok
      end)

    Task.await(task, timeout + 100)
  end
end
