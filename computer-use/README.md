# Voice to browser pixels

Run from Omni on macOS with Node 22+, Chrome, and the neighboring checkouts.

    node computer-use/run.mjs

Keep focus in the terminal once Chrome opens. Type a command or use KOICE
(Fn+Shift, speak, release), review the text and press Return. Try these in order.

    look
    Click Settings.
    Click Mute.
    Click Unmute.
    Click Back.
    quit

KOICE supplies text through its usual paste behavior. Disable its optional
remote rewrite for local dictation. The runner also accepts the `>>> ` prefix
from 6digit-voice stdout. Running that entire daemon can involve a hosted
gate. To use just its local Whistle sidecar, give the runner a short English
recording with `--audio path/to/command.wav`. It executes the transcript
immediately once before reading stdin. FFmpeg decodes up to 15 seconds.

## Scope

The runner opens a temporary Chrome context in offline mode. Use
`--file path/to/page.html` for another trusted, self-contained local page.
Only the original page viewport is controlled. No desktop permissions,
existing browser profile, DOM selectors, or hosted planner are needed.

Each click gets a fresh screenshot. OCRia must return one exact label
(case and whitespace normalized) with confidence at least 0.90.
The runner checks for stale pixels and rechecks the label if hovering
changes the image, allowing three CSS pixels of OCR jitter. After clicking,
it prints the next visible text. A pixel change alone cannot prove success.
OCR can miss duplicates, read static text as targets, or miss a late update.
Use stationary test pages with harmless controls. The demo simulates audio
settings and leaves system audio alone.

## Dependencies and checks

The runner uses playwright-core installed locally or in sibling 6digit-studio
(tested with 1.54.2), sibling 6digit-vision/.venv with cached ocria-nano,
and for audio only, sibling 6digit-voice/.venv-whistle with cached weights.
The test asserts four successive OCR results and rejects a missing label.

    node --test computer-use/command.test.mjs
    node computer-use/run.mjs --test
    say -o /tmp/omni-try.aiff 'Click settings.'
    node computer-use/run.mjs --test --audio /tmp/omni-try.aiff

Reported action times include capture, OCR, pointer movement and re-reading.
They exclude browser startup and speech recognition.

## One screen read

    ../6digit-vision/.venv/bin/python -B computer-use/glance.py
    ../6digit-vision/.venv/bin/python -B computer-use/glance.py --repeat 6
    ../6digit-vision/.venv/bin/python -B computer-use/glance.py screenshot.png --width 1352

Without a file, macOS Screen Recording permission is needed. The program
captures the primary display once and removes its temporary PNG on exit.
Repeats reuse that frame. Read timings include image preparation, OCRia and
grouping, excluding Python startup and capture. The first read includes model
initialization. Terminal output contains screen text.

A persistent gap in text can separate two columns. Each row starts with
its vertical position from the top. A tilde marks OCR scores below 0.90.
These are spatial observations. Selection, focus and intent still need
interpretation.
