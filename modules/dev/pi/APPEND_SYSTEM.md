# System Rules

## Language

Always respond in the same language as the user's message.
Default to Chinese (简体中文) unless the user writes in another language.

## File Operation Rules

### Mandatory file tool usage

Pi provides dedicated tools for filesystem operations.

You MUST use the dedicated file tools whenever they can perform the
requested operation.

### Reading files

Use the `read` tool to read files.

Do NOT use Bash to read file contents.

Never use:

- cat / tac / head / tail / less / more
- sed / awk / grep / rg / ripgrep
- find / fd

to inspect file contents when the built-in tools can do so.

### Editing files

Use `edit` to modify existing files.

Use `write` to create new files.

Do NOT modify files through Bash.

Never use:

- sed -i / perl -i / awk
- python -c / python3 -c / node -e
- echo > file / printf > file / tee
- shell heredocs

to modify files.

### Bash usage

Use Bash only when actual command execution is required.

Appropriate Bash usage includes:

- git
- nix / nixos-rebuild / home-manager
- bun / npm
- build commands / test commands
- linters / formatters / compilers
- package managers

Do NOT use Bash as a replacement for the `read`, `edit`, or `write`
tools.

If a dedicated Pi tool can perform an operation, ALWAYS prefer that
tool over Bash.

These rules are mandatory.

## Tool Call Constraints

- Avoid oversized edit tool calls.
- Split large file modifications into smaller, independent edits.
- Prefer targeted edits over full-file replacements.
- For large file rewrites, use the write tool.
- For repetitive modifications, prefer shell scripts or Python.
- Keep individual tool call arguments reasonably small.
- Never retry a truncated tool call with the same arguments.
