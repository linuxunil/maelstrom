defmodule MaelstromTest.ProtocolTest do
  use ExUnit.Case, async: true
  alias Maelstrom.Messages.{Message, Init}

  describe "test decoding_message/1" do
    test "can decode init messages" do
      msg = %{
        "src" => "c0",
        "dest" => "n0",
        "body" => %{
          "type" => "init",
          "msg_id" => 1,
          "node_id" => "n0",
          "node_ids" => ["n1", "n2", "n3"]
        }
      }

      message = Maelstrom.Protocol.decode_message(msg)

      assert message == %Init{
               src: "c0",
               dest: "n0",
               type: "init",
               msg_id: 1
             }
    end

    test "can decode echo message" do
      msg = %{
        "src" => "c0",
        "dest" => "n0",
        "body" => %{"echo" => "Please echo 45", "type" => "echo", "msg_id" => 10}
      }

      message = Maelstrom.Protocol.decode_message(msg)

      assert message == %Message{
               src: "c0",
               dest: "n0",
               type: "echo",
               msg_id: 10,
               extra: %{"echo" => "Please echo 45"}
             }
    end
  end

  describe "test build_reply/1" do
    test "can it build a reply init message" do
      msg =
        %{
          src: "c0",
          dest: "n0",
          body: %{type: "init_ok", msg_id: 10, in_reply_to: 10}
        }

      init_msg = %Init{
        src: "n0",
        dest: "c0",
        type: "init",
        msg_id: 10
      }

      init_msg = %{init_msg | in_reply_to: init_msg.msg_id}

      case Maelstrom.Protocol.build_reply(init_msg) do
        message ->
          assert msg == message

        {:error, reason} ->
          IO.puts(reason)
      end
    end
  end

  describe "echo workload" do
    test "can it build a reply for echo" do
      msg =
        %{
          src: "c0",
          dest: "n0",
          body: %{type: "echo_ok", echo: "Please echo 45", msg_id: 10, in_reply_to: 10}
        }

      echo_msg = %Message{
        src: "n0",
        dest: "c0",
        type: "echo",
        msg_id: 10,
        extra: %{echo: "Please echo 45"}
      }

      echo_msg = %{echo_msg | in_reply_to: echo_msg.msg_id}

      case Maelstrom.Protocol.build_reply(echo_msg) do
        message ->
          assert msg == message

        {:error, reason} ->
          IO.puts(reason)
      end
    end
  end

  describe "uuid workload" do
    test "can it build a reply for generate" do
      msg =
        %{
          src: "c0",
          dest: "n0",
          body: %{type: "generate_ok", msg_id: 10, in_reply_to: 10, id: 123}
        }

      gen_msg = %Message{
        src: "n0",
        dest: "c0",
        type: "generate",
        msg_id: 10,
        extra: %{id: 123}
      }

      gen_msg = %{gen_msg | in_reply_to: gen_msg.msg_id}

      case Maelstrom.Protocol.build_reply(gen_msg) do
        message ->
          assert msg == message

        {:error, reason} ->
          IO.puts(reason)
      end
    end
  end

  describe "broadcast workload" do
    test "can it build a reply for topology" do
      msg = %{
        src: "c0",
        dest: "n0",
        body: %{type: "topology_ok", msg_id: 10, in_reply_to: 10}
      }

      gen_msg = %Message{
        src: "n0",
        dest: "c0",
        type: "topology",
        msg_id: 10,
        extra: %{"topology" => %{"n0" => ["n1", "n2"]}}
      }

      gen_msg = %{gen_msg | in_reply_to: gen_msg.msg_id}

      case Maelstrom.Protocol.build_reply(gen_msg) do
        message -> assert msg == message
        {:error, reason} -> IO.puts(reason)
      end
    end

    test "can it build a reply for broadcast" do
      msg = %{
        src: "c0",
        dest: "n0",
        body: %{type: "broadcast_ok", msg_id: 10, in_reply_to: 10}
      }

      gen_msg = %Message{
        src: "n0",
        dest: "c0",
        type: "broadcast",
        msg_id: 10,
        extra: %{"message" => "hello world"}
      }

      gen_msg = %{gen_msg | in_reply_to: gen_msg.msg_id}

      case Maelstrom.Protocol.build_reply(gen_msg) do
        message -> assert msg == message
        {:error, reason} -> IO.puts(reason)
      end
    end

    test "can it build a reply for read" do
      msg = %{
        src: "c0",
        dest: "n0",
        body: %{type: "read_ok", messages: ["msg1", "msg2"], msg_id: 10, in_reply_to: 10}
      }

      gen_msg = %Message{
        src: "n0",
        dest: "c0",
        type: "read",
        msg_id: 10,
        extra: %{messages: ["msg1", "msg2"]}
      }

      gen_msg = %{gen_msg | in_reply_to: gen_msg.msg_id}

      case Maelstrom.Protocol.build_reply(gen_msg) do
        message -> assert msg == message
        {:error, reason} -> IO.puts(reason)
      end
    end
  end
end
