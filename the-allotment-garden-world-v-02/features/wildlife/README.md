# Garden visitors · British pilot · issue #102

Open **Watch wildlife** in the garden. Zoom with the wheel or buttons. Return with Escape or Back to garden. A pond view appears when a built basin has a sufficiently broad continuous ring of water around its seed. Draining the last suitable basin ends that view. Only one pair visits the widest qualifying ring. The visitor controller reads the existing pond meshes and garden weather clock and writes no save data.

## Field notes and calibration

The shared clock uses UTC and the existing game's 18:00–20:00 twilight. Winter evening displays start between 18:14 and 18:39 UTC in November through February. The date selects the minute. This is a playtest schedule, independent of lighting overrides, personal location and astronomical sunset. The window uses the mean duration of a predominantly British modern survey. No local historical abundance is known here. See species.gd for sources and scenario parameters.

A 10 Hz spatial grid selects up to seven nearby flight groups for separation, cohesion and alignment. Steering includes changing headings, roost attraction and an optional virtual disturbance. The night patrol and swimming pair have their own motion. A display can render 240 groups of 36 silhouettes in a MultiMesh. Changing the drawing budget leaves the steering points intact. Altitude constraints are approximate. Individual distant silhouettes can overlap. No per-tree avoidance, predator simulation, species audio, historical population estimates, migration model or journal unlocks yet.

## Repeatable check

Use a Godot debug build with an empty isolated user directory and ALLOTMENT_AVATAR_TEST_ISOLATED=1. From the project root run Godot with --script res://tests/verify_wildlife.gd. Append -- --watch to leave the preview open at simulated January dusk with a test pond. This scenario creates a profile and changes terrain in its isolated directory. WILDLIFE_SHOTS optionally specifies an existing image output folder with a trailing slash.

Tests cover winter boundaries, nearest groups, avoidance, speed, altitude, camera return, budget changes, pond edits and reloading the saved pond. The desktop sample averaged about 16.7 ms per frame for 36 frames at 1280 × 720 with 8,640 silhouettes in compatibility mode on an RTX 2060. Longer and lower-end measurements remain open.
