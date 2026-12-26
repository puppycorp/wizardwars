# Wizard Wars sound effects

These mono, 24 kHz PCM16 WAVs are the editable input to the game build. They were created for Wizard Wars using original generated effects from OpenAI Sound, layered with synthesized impulses, filtered noise and resonances. They contain no music.

The three `land` variations combine the existing footstep, hit, wood and stone sounds with a short synthesized bass impact. They play where a fallen wizard meets the floor. The initial hit and wall contacts have separate cues.

Use a lowercase alphabetic cue name. Append a numbered suffix for variations, for example `foot-1.wav` through `foot-4.wav`. Keep alternatives at similar perceived levels. `torch.wav` and `spray.wav` loop over their full length. Their endpoints are crossfaded into the recording, and the game adds separate starts and releases.

Run `./build.sh` or `./build.sh web` from the repository root to regenerate the bank and its Flexscript IDs. Gain, pitch, priority and the events that use each effect live in [the mixer](../../game/mixer.flex) and the [gameplay code](../../game/combat.flex).
