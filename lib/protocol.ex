defmodule Maelstrom.Protocol do
  require Logger
  alias Maelstrom.Messages.{Message, Init}

  @drop_fields ["topology", "node_id", "node_ids", "message"]

  @type message() :: Message.t() | Init.t()

  @spec build_reply(message()) :: map()
  def build_reply(message)

  def build_reply(%Message{} = msg) do
    %{
      src: msg.dest,
      dest: msg.src,
      body:
        Map.merge(
          %{type: msg.type <> <<"_ok">>, msg_id: msg.msg_id, in_reply_to: msg.in_reply_to},
          Map.drop(msg.extra, @drop_fields)
        )
    }

    # case Jason.encode_to_iodata(reply) do
    #   {:ok, data} ->
    #     Logger.info("Encoded message: #{data}")
    #     data
    #
    #   {:error, reason} ->
    #     Logger.error("Failed to endode #{reply}: #{reason}")
    #     {:error, reason}
    # end
  end

  def build_reply(%Init{} = msg) do
    %{
      src: msg.dest,
      dest: msg.src,
      body: %{type: msg.type <> <<"_ok">>, msg_id: msg.msg_id, in_reply_to: msg.in_reply_to}
    }

    # case Jason.encode(reply) do
    #   {:ok, data} ->
    #     Logger.info("Encoded message: #{data}")
    #     data
    #
    #   {:error, reason} ->
    #     Logger.error("Failed to endode #{reply}: #{reason}")
    #     {:error, reason}
    # end
  end

  @spec decode_message(%{}) :: message() | :error
  def decode_message(%{
        "src" => src,
        "dest" => dest,
        "body" => %{"type" => "init", "msg_id" => msg_id}
      }),
      do: %Init{src: src, dest: dest, type: "init", msg_id: msg_id}

  def decode_message(%{
        "src" => src,
        "dest" => dest,
        "body" => body
      }) do
    type = body["type"]
    msg_id = body["msg_id"]
    extra = Map.drop(body, ["type", "msg_id"])
    %Message{src: src, dest: dest, msg_id: msg_id, type: type, extra: extra}
  end

  def decode_message(%{}), do: :error
end
