# Inspecting a visual request

Ask “Highlight this image” with the pointer on an image, then select Screen Inspector → Inspect Images in 2s. Move back over the target before the delay ends. Orange I numbers are visible AX images, green is the pointer hit. Optionally show the standard control walk in cyan (C numbers). A partial walk cannot prove absence. IDs are local to this snapshot.

The inspector performs a fresh AX read. Last request describes the prior proposal for the same app, not the new scan. vision-image uses an AX crop, vision-near-pointer is approximate, and vision-window uses the front window. Image URL extensions are hints only. The inspector does not capture pixels or record labels, URLs or transcripts.

Snapshots do not follow scrolling. Refresh from the menu. Overlays clear on a new request, a front-app change, Clear or after 12 seconds. Draw limits: 64 images and 150 controls.
