# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an Elixir implementation of a distributed systems testing framework for the Maelstrom protocol. It implements a node that communicates via JSON messages over STDIN/STDOUT with a testing harness.

## Development Commands

### Build and Dependencies

```bash
mix deps.get          # Fetch dependencies
mix compile           # Compile the project
```

### Testing

```bash
mix test              # Run all tests
mix test test/protocol_test.exs  # Run specific test file
mix test test/protocol_test.exs:6  # Run specific test (line number)
```

### Running

```bash
mix run --no-halt     # Start the application
```

### Code Quality

```bash
mix format            # Format code (uses .formatter.exs)
mix format --check-formatted  # Check if code is formatted
```

## Architecture

### Core Components

The application uses OTP supervision with three main GenServers:

1. **Ingress** (`Maelstrom.Node.Ingress`): Reads JSON messages from STDIN, decodes them, and routes to the Process module. Maintains node state including `node_id`, `neighbors`, and `topology`.

2. **Egress** (`Maelstrom.Node.Egress`): Writes JSON replies to STDOUT. Manages outgoing message IDs.

3. **Process** (`Maelstrom.Node.Process`): Business logic handler that processes different message types (echo, init, etc.) and sends replies via Egress.

The supervision tree starts in `Maelstrom.Application` with order: Egress → Process → Ingress (so dependencies are available when needed).

### Message Flow

1. Ingress reads from STDIN → decodes JSON
2. Protocol module converts raw maps to typed structs (`Message` or `Init`)
3. Process handles the message and determines response
4. Egress builds reply using `Protocol.build_reply/1` and writes to STDOUT

### Message Protocol

Messages use the Maelstrom protocol format:
a
%{
  "src" => "source_node",
  "dest" => "destination_node",
  "body" => %{
    "type" => "message_type",
    "msg_id" => integer,
    # ... additional fields in "extra"
  }
}

```

The `Protocol` module handles:
- Decoding raw JSON maps into `Message` or `Init` structs
- Building reply messages (appends `_ok` to type, swaps src/dest)
- Filtering fields that shouldn't be echoed back (`@drop_fields`)

### Workload Support

Currently implements handlers for:
- **init**: Node initialization with node_id and cluster topology
- **echo**: Simple echo test
- **generate**: UUID generation
- **topology**: Network topology configuration
- **broadcast**: Message broadcasting
- **read**: Message reading

## Key Files

- `lib/maelstrom.ex`: Defines the three GenServer modules (Ingress, Egress, Process)
- `lib/protocol.ex`: Message encoding/decoding and reply building
- `lib/messages.ex`: Message struct definitions
- `lib/maelstrom/application.ex`: OTP application and supervision tree
- `test/protocol_test.exs`: Protocol encoding/decoding tests for all workload types

## Dependencies

- **Jason**: JSON encoding/decoding (required by Maelstrom protocol)
