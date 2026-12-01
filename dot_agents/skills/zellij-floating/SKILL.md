---
name: zellij-floating
description: >-
    Open a Zellij floating window
---

# Zellij float window

## When to use

- User asks to open a Zellij floating window.

## Inputs & Arguments

Extract the following parameters from the user's prompt or slash-command arguments:

- **Target Directory**: Destination folder path.
- **Command** (Optional): The command to run in the floating window.

## Instructions

### The user does not specify what command to run:


Execute the following to open with the default shell:

```
zellij action new-pane --floating --close-on-exit --cwd <Target Directory>
```

### The user does specify what command to run:

Execute the following to open with the given CLI (including alternative shells):

```
zellij run --floating --close-on-exit --cwd <Target Directory> -- <Command>
```



