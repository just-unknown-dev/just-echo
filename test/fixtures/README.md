# Test fixtures

## indian_english_um.wav

Eight seconds of conversational Indian English, 16 kHz mono 16-bit PCM, in the same format the app records. The speaker says (reference transcript):

> so um I keep trying different recipes and uh some of the things that I've learned how to make is paneer butter masala

It contains two hesitations. The recommended model keeps the "um" and drops the "uh", and hears "paneer" as "banan": a realistic sample of what on-device recognition gets right and wrong.

- Source: segment `EDACC-C36-A`, test split row 5210, of the Edinburgh International Accents of English Corpus (EdAcc), https://groups.inf.ed.ac.uk/edacc/
- Authors: Ramon Sanabria, Nikolay Bogoychev, Nina Markl, Andrea Carmantini, Ondrej Klejch, Peter Bell (University of Edinburgh), ICASSP 2023.
- Licence: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Changes: resampled from 32 kHz to 16 kHz and peak-normalised. This file (only) is shared under the same licence.
- Used for tests only; it is not bundled with the app.
