defmodule MaelstromTest.AcceptorTest do
  alias Maelstrom.Messages.{Message, Init}
  use ExUnit.Case, async: true
  import ExUnit.CaptureIO

  describe "Accept input and parse to map" do
    test "init" do
      {:ok, stdin} =
        StringIO.open(
          ~s({"src":"c0","dest":"n0","body":{"type":"init","msg_id":1,"node_id":  "n3","node_ids": ["n1", "n2", "n3"]}}\n)
        )

      message =
        IO.read(stdin, :line)
        |> Jason.decode!()
        |> Maelstrom.Protocol.decode_message()

      assert message == %Init{
               src: "c0",
               dest: "n0",
               type: "init",
               msg_id: 1
             }
    end

    test "init node" do
      msg = %Init{
        src: "c0",
        dest: "n0",
        type: "init",
        msg_id: 1,
        node_id: "n3",
        node_ids: ["n1", "n2", "n3"]
      }

      state = %Maelstrom.Node{msg_id: 0, node_id: "", neighbors: [], topology: []}
      {:noreply, new_state} = Maelstrom.Node.handle_info({:init, msg}, state)
      new_state.node_id == "n3"
    end
  end
end
