"""Generate separate Arabic phrase references and replay samples with Piper."""
import argparse
from pathlib import Path
import re
import sys


def phrases():
    source = (Path(__file__).resolve().parents[2] / 'lib/tasbeeh.dart').read_text(encoding='utf8')
    return dict(re.findall(r"^  (\w+)\(\s*'([^']+)'", source.split('const Dhikr(')[0], re.M))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('model', type=Path)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--piper-path', type=Path)
    parser.add_argument('--replay', action='store_true')
    args = parser.parse_args()
    if args.piper_path:
        sys.path.insert(0, str(args.piper_path))
    import numpy as np
    from piper_tts import PiperVoice, SynthesisConfig

    voice = PiperVoice.load(str(args.model))
    args.directory.mkdir(parents=True, exist_ok=True)
    for name, text in phrases().items():
        plain = text.replace('،', '')
        if args.replay:
            # Separate synthesis, different speaking rates, consonants and pitch.
            variant = plain.replace('ح', 'ه').replace('ق', 'ك').replace('ص', 'س').replace('ع', 'ا', 1)
            cases = [(text, .93, 1, 1), (plain, .79, 3, 1), (variant, 1.02, 1, 1.13)]
        else:
            cases = [(text, 1., 1, 1), (plain, .74, 1, 1), (plain, .9, 1, 1),
                     (plain.rstrip('ٍَُِ'), 1.11, 1, 1), (plain, .83, 1, 1),
                     (plain, .71, 4, 1), (plain, .86, 4, 1)]
            if name not in {'subhan', 'takbir', 'istighfar'}:
                # Speaker variation independent of the validation utterances.
                # Keep all words in the reference, even for skipped-word tests.
                spoken = plain.rstrip('ٌٍَُِ')
                cases += [(spoken, .95, 1, .87), (spoken, 1.08, 1, 1.20),
                          (spoken.replace('ح', 'ه'), .91, 1, 1.12)]
        for i, (phrase, speed, repeats, pitch) in enumerate(cases):
            path = args.directory / f'{name}-{i}.pcm'
            if path.exists():
                continue
            cfg = SynthesisConfig(length_scale=speed, noise_scale=.72, noise_w_scale=.55)
            samples = np.concatenate([c.audio_int16_array for c in voice.synthesize(
                ' '.join([phrase] * repeats), syn_config=cfg)])
            out = np.interp(np.arange(0, len(samples), voice.config.sample_rate * pitch / 16000),
                            np.arange(len(samples)), samples)
            if not args.replay and repeats > 1:
                # The middle repetition captures connected speech, without
                # the initial attack or phrase-final slowing of isolated speech.
                frames = out[:len(out) // 400 * 400].reshape(-1, 400)
                rms = np.sqrt(np.mean(frames ** 2, axis=1))
                active = np.flatnonzero(rms > rms.max() * .04)
                period = (active[-1] + 1 - active[0]) / repeats
                def split(n):
                    relative = (np.arange(len(rms)) - active[0]) / period - n
                    return np.argmin(rms / rms.max() + 9 * relative**2) * 400
                out = out[split(1):split(2)]
            out.astype('<i2').tofile(path)
        print(name, flush=True)
