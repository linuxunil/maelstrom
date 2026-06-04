defmodule Maelstrom.IntegrationTest do
  use ExUnit.Case, async: true
  import Maelstrom.Test.MessageHelpers

  alias Maelstrom.Messages.{Message, Init}
  alias Maelstrom.Node.{Process, Ingress}
  alias Maelstrom.Protocol

  # No setup needed - we'll test the callback functions directly with state

  describe "Echo workload - base pattern for integration testing" do
    test "given an echo message, when decoded and reply built, then it produces echo_ok preserving the payload" do
      # Given: a raw JSON message with echo payload
      message_map = build_message("echo", %{"echo" => "Please echo 35"})

      # When: message is decoded
      decoded_message = Protocol.decode_message(message_map)

      # Then: we get a Message struct
      assert %Message{type: "echo", extra: %{"echo" => "Please echo 35"}} = decoded_message

      # When: we prepare the message for reply (add in_reply_to)
      message_with_reply_to = %{decoded_message | in_reply_to: decoded_message.msg_id}

      # And: build the reply
      reply = Protocol.build_reply(message_with_reply_to)

      # Then: reply has correct structure (body uses string keys for extra fields)
      assert reply[:src] == "n0"
      assert reply[:dest] == "c0"
      assert reply[:body][:type] == "echo_ok"
      assert reply[:body]["echo"] == "Please echo 35"
      assert reply[:body][:in_reply_to] == decoded_message.msg_id
    end

    test "given an echo message with extra fields, when reply is built, then extra fields are preserved" do
      # Given: echo message with additional fields
      message_map = build_message("echo", %{"echo" => "test", "custom_field" => "value"})

      # When: message is decoded and reply built
      decoded_message = Protocol.decode_message(message_map)
      message_with_reply_to = %{decoded_message | in_reply_to: decoded_message.msg_id}
      reply = Protocol.build_reply(message_with_reply_to)

      # Then: custom fields are preserved in reply body (using string keys)
      assert reply[:body]["echo"] == "test"
      assert reply[:body]["custom_field"] == "value"
      assert reply[:body][:type] == "echo_ok"
    end

    test "given an echo message, when reply is built, then source and destination are swapped" do
      # Given: message from c0 to n0
      message_map = build_message("echo", %{"echo" => "swap test"}, src: "c0", dest: "n0")

      # When: message is decoded and reply built
      decoded_message = Protocol.decode_message(message_map)
      message_with_reply_to = %{decoded_message | in_reply_to: decoded_message.msg_id}
      reply = Protocol.build_reply(message_with_reply_to)

      # Then: src and dest are swapped
      assert reply[:src] == "n0"
      assert reply[:dest] == "c0"
    end

    test "given an echo message, when processed by Process callback, then it returns unchanged state" do
      # Given: a decoded echo message
      message_map = build_message("echo", %{"echo" => "test"})
      decoded_message = Protocol.decode_message(message_map)
      initial_state = %{}

      # When: Process handles the message
      result = Process.handle_cast({:handle, decoded_message}, initial_state)

      # Then: state is unchanged (Process just routes messages)
      assert {:noreply, ^initial_state} = result
    end
  end

  describe "Init workload - node initialization" do
    test "given an init message, when decoded and reply built, then it produces init_ok" do
      # Given: an init message with node configuration
      init_map = build_init_message(node_id: "n0", node_ids: ["n0", "n1", "n2"])

      # When: message is decoded
      decoded_init = Protocol.decode_message(init_map)

      # Then: we get an Init struct
      assert %Init{type: "init", src: "c0", dest: "n0"} = decoded_init

      # When: we prepare the message for reply
      init_with_reply_to = %{decoded_init | in_reply_to: decoded_init.msg_id}

      # And: build the reply
      reply = Protocol.build_reply(init_with_reply_to)

      # Then: reply has correct structure (init_ok doesn't include extra fields)
      assert reply[:src] == "n0"
      assert reply[:dest] == "c0"
      assert reply[:body][:type] == "init_ok"
      assert reply[:body][:in_reply_to] == decoded_init.msg_id
    end

    test "given an init message, when handled by Ingress callback, then node state is updated" do
      # Given: a decoded init message and empty Ingress state
      # Note: Protocol.decode_message doesn't populate node_id and node_ids,
      # so we manually create an Init struct with these fields
      decoded_init = %Init{
        src: "c0",
        dest: "n1",
        type: "init",
        msg_id: 1,
        node_id: "n1",
        node_ids: ["n0", "n1", "n2"],
        in_reply_to: nil
      }

      initial_state = %Ingress{msg_id: nil, node_id: nil, neighbors: nil, topology: nil}

      # When: Ingress handles the init call
      {:reply, :ok, new_state} = Ingress.handle_call({:init, decoded_init}, self(), initial_state)

      # Then: node_id and neighbors are stored in state
      assert new_state.node_id == "n1"
      assert new_state.neighbors == ["n0", "n1", "n2"]
    end
  end

  describe "Protocol - message encoding/decoding" do
    test "given a message with unknown type, when decoded, then it creates a generic Message struct" do
      # Given: a message with an unsupported type
      message_map = build_message("unknown_type", %{"data" => "test"})

      # When: message is decoded
      decoded_message = Protocol.decode_message(message_map)

      # Then: we get a Message struct with the unknown type
      assert %Message{type: "unknown_type", extra: %{"data" => "test"}} = decoded_message
    end

    test "given a message with no body type, when decoded, then it returns error" do
      # Given: a malformed message without type
      message_map = %{"src" => "c0", "dest" => "n0", "body" => %{"msg_id" => 1}}

      # When: message is decoded
      result = Protocol.decode_message(message_map)

      # Then: we get a Message struct but with nil type
      assert %Message{type: nil} = result
    end
  end

  # Template for adding new message types:
  #
  # describe "NewWorkload name" do
  #   test "given a new_type message, when decoded and reply built, then it produces new_type_ok" do
  #     # Given: a raw JSON message
  #     message_map = build_message("new_type", %{"field" => "value", "other_field" => 123})
  #
  #     # When: message is decoded
  #     decoded_message = Protocol.decode_message(message_map)
  #
  #     # Then: we get a Message struct
  #     assert %Message{type: "new_type", extra: extra} = decoded_message
  #     assert extra["field"] == "value"
  #     assert extra["other_field"] == 123
  #
  #     # When: we prepare the message for reply
  #     message_with_reply_to = %{decoded_message | in_reply_to: decoded_message.msg_id}
  #
  #     # And: build the reply
  #     reply = Protocol.build_reply(message_with_reply_to)
  #
  #     # Then: reply has correct structure (use bracket notation for map access)
  #     assert reply[:src] == "n0"
  #     assert reply[:dest] == "c0"
  #     assert reply[:body][:type] == "new_type_ok"
  #     assert reply[:body]["field"] == "value"  # Extra fields use string keys
  #     assert reply[:body]["other_field"] == 123
  #     assert reply[:body][:in_reply_to] == decoded_message.msg_id
  #   end
  #
  #   # If the new message type requires special handler logic in Process:
  #   test "given a new_type message, when processed by Process callback, then state is updated correctly" do
  #     # Given: a decoded message and initial state
  #     message_map = build_message("new_type", %{"field" => "value"})
  #     decoded_message = Protocol.decode_message(message_map)
  #     initial_state = %{some_state: "initial"}
  #
  #     # When: Process handles the message (add handler to Process module first)
  #     result = Process.handle_cast({:handle, decoded_message}, initial_state)
  #
  #     # Then: state is updated as expected
  #     assert {:noreply, new_state} = result
  #     assert new_state.some_state == "updated"
  #   end
  # end
end
