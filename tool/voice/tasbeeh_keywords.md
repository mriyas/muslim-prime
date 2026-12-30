# Tasbeeh keyword references

## Live detection

`assets/tasbeeh-live.bin` is a separate 50,128-byte classifier used while the microphone is active. It checks overlapping durations every 50 ms. Each decision uses 16 time positions and 16 pooled log-mel bands, normalized over that candidate. A 48-unit ReLU layer feeds four outputs for background or other speech, SubhanAllah, Alhamdulillah and Allahu Akbar. The file contains little-endian float32 weights and biases in layer order.

To train with a local copy of Piper's `ar_JO-kareem-medium.onnx` and its JSON configuration, install `piper-tts` 1.9.3 and NumPy in a separate Python environment. Use an empty directory for the reference speech. Synthesis varies between runs. The training script applies pitch, speed, timing, echo and noise variations to these synthetic samples. It also includes partial phrases and unrelated Arabic speech as negatives.

```sh
python tool/voice/tasbeeh_examples.py /path/to/ar_JO-kareem-medium.onnx .runtime/training
python tool/voice/train_tasbeeh.py .runtime/training .runtime/candidate.bin
```

The regression tests in `test/tasbeeh_voice_test.dart` use separate 16 kHz mono signed little-endian PCM generated with that same synthetic voice. They cover four uninterrupted repetitions, a single pronunciation variant with a softer consonant and altered pitch, and an incomplete phrase. These fixtures are excluded from training. Use a real device to measure elapsed time between the end of speech and the Flutter frame showing the count. Fast file replay alone cannot measure this delay.

## Clip verification

The app bundles 24 quantized acoustic templates in `assets/tasbeeh-keywords.bin`. The templates contain normalized log-mel features from synthetic Arabic speech. The app compares them locally. It never trains on microphone recordings. A session keeps the most recent confidently matched cycle in memory to verify nearby repetitions.

## Building a new template set

The initial set used Piper with `ar_JO-kareem-medium`, noise scale 0.62 and noise width 0.51. For each form, synthesize the phrase repeated with spaces in one utterance. Convert to 16 kHz signed little-endian mono PCM without a WAV header. Name files `key-{word}{form}-{variant}.pcm`, for example `key-sub0-1.pcm`.

| Word | Form 0 | Form 1 |
| --- | --- | --- |
| sub | سُبْحَانَ اللَّه | سُبْحَانَ اللَّهِ |
| ham | الْحَمْدُ لِلَّه | اَلْحَمْدُ لِلَّهِ |
| tak | اللَّهُ أَكْبَر | اَللَّهُ أَكْبَرُ |

| Variant | Repetitions | Length scale |
| --- | ---: | ---: |
| 0 | 1 | 0.80 |
| 1 | 5 | 0.94 |
| 2 | 7 | 0.67 |
| 3 | 18 | 0.77 |

```sh
dart tool/voice/tasbeeh_keywords.dart <pcm-directory> <output-file>
```

Each reference has 24 time positions × 16 frequency bands. The generator packs them in the table order as signed bytes scaled by 127. The expected output size is 9,216 bytes. Synthesis is stochastic and the generator uses the current speech detector, so rebuilding can change the templates. Validate before replacing the bundled file.

## Regression checks

Test independent utterances with 1 and 4 repetitions at normal speed, 10 at length scales 0.74 and 1.06, and 33 at 0.87. Include silence, a different selected phrase, unrelated speech and continuous ambient sound. Check the count before and after Stop, and verify that an identified run never prompts for review. Test through a phone microphone as well as by injecting PCM. The synthetic voice only covers one speaker and cannot establish accuracy for other speakers, accents or microphones.
