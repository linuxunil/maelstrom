defmodule Maelstrom.Messages do
  defmodule Message do
    @type t() :: %__MODULE__{
            src: binary(),
            dest: binary(),
            type: binary(),
            msg_id: non_neg_integer(),
            in_reply_to: non_neg_integer(),
            extra: map()
          }
    defstruct [:src, :dest, :type, :msg_id, :in_reply_to, :extra]
  end

  defmodule Init do
    @type t() :: %__MODULE__{
            src: binary(),
            dest: binary(),
            type: binary(),
            msg_id: non_neg_integer(),
            node_id: non_neg_integer(),
            node_ids: [binary()],
            in_reply_to: non_neg_integer()
          }
    defstruct [:src, :dest, :msg_id, :in_reply_to, :type, :node_id, :node_ids]
  end
end
