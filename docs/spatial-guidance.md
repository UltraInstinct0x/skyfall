# Cursor and spatial guidance

Under Settings → Cursor, choose Independent to skip physical glides on Accessibility clicks. A mouse-only step waits for idle input, borrows the pointer and tries to restore it. Choose Never move my pointer to refuse mouse fallback, scroll and drawing. Both modes still share keyboard focus. Changes apply on the next request.

Enable spatial annotations and try “Point at the search field”. A point uses your selected style. Highlight requests keep the text bounds. These marks follow the card lifetime. Use Spatial Annotations in the menu bar for a preview, local PNG/JPEG or Clear.

## Coding agents

Enable coding agents with action access and turn on agent guidance under Cursor. Restart the MCP client to refresh its tools. The session must already have permission in the foreground app. Use look for current visible IDs. Example annotate arguments:

```json
{"items":[{"shape":"arrow","id":"e1","to":"e2"},{"shape":"bubble","id":"e2","text":"Choose this field"},{"shape":"rectangle","id":"e2"}]}
```

Each call replaces the previous scene. Use clear_annotations with {} to remove your session's marks. Up to 12 marks on one display, with 140 characters per caption. Agent marks expire after 3–30 seconds and clear on app switch. Positions are snapshots; repeat look and annotate after scrolling or moving windows. Agents cannot load files or URLs. Image display requires a local file picker. The local model still uses its original point and highlight vocabulary.
