"""Build the short dhikr detector. See tasbeeh_keywords.md for the data layout."""
import os
os.environ['OPENBLAS_NUM_THREADS'] = '2'
from pathlib import Path
import argparse
import numpy as np

rng = np.random.default_rng(718)
positions, bands, hidden = 16, 16, 48
names = ['no', 'sub', 'ham', 'tak']
window = np.hanning(400) ** .85
hz = np.arange(257) * 31.25
scale = 81 * np.log((hz + 700) / 720) / np.log(8700 / 720)
bank = np.maximum(0, 1 - abs(scale[:, None] - np.arange(1, 81)))
bank[[0, 256]] = 0


def spectrum(audio):
    x = audio[:len(audio)//400 * 400].reshape(-1, 400).astype(float)
    x -= x.mean(axis=1, keepdims=True)
    x[:, 1:] -= .97 * x[:, :-1]
    x[:, 0] *= .03
    power = abs(np.fft.rfft(x * window, 512)) ** 2
    return np.log(np.maximum(power @ bank, 1.192092955078125e-7)).reshape(-1, bands, 5).mean(2)


def utterances(folder):
    for path in sorted(folder.glob('*.pcm')):
        word, _, _, count = path.stem.split('-')
        x = np.fromfile(path, '<i2').astype(float)
        rms = np.sqrt((x[:len(x)//400*400].reshape(-1, 400)**2).mean(1))
        valid = np.flatnonzero(rms > rms.max() * .033)
        if not valid.size:
            continue
        x = x[valid[0]*400:(valid[-1]+1)*400]
        n = int(count)
        # Refine the boundaries in multi-phrase utterances at nearby energy minima.
        rms = rms[valid[0]:valid[-1]+1]
        edges = [0]
        for i in range(1, n):
            center = len(rms)*i/n
            distance = (np.arange(len(rms)) - center) / (len(rms)/n)
            edges.append(np.argmin(rms / rms.max() + 5 * distance**2) * 400)
        for part in np.split(x, edges[1:]):
            if len(part) >= 6000:
                yield part, names.index(word)


def dataset(folder):
    features, labels = [], []
    for audio, label in utterances(folder):
        for k in range(10 if label else 14):
            # Pitch, speaking rate, leading/trailing consonants, room reflections.
            ratio = rng.uniform(.76, 1.41)
            x = np.interp(np.arange(0, len(audio), ratio), np.arange(len(audio)), audio)
            if k % 3:
                delay = rng.integers(140, 1500)
                x[delay:] += x[:-delay] * rng.uniform(.08, .5)
            if k % 2:
                x[1:] -= .93 * x[:-1]
            rms = max(x.std(), 1)
            x += rng.normal(0, rms * 10**rng.uniform(-2.6, -.38), len(x))
            f = spectrum(x)
            n = len(f)
            for j in range(6):
                target = label
                start, stop = rng.uniform(-.11, .09), rng.uniform(.93, 1.14)
                if not label and j >= 2:
                    start = rng.uniform(-.1, .5)
                    stop = min(1.2, start+rng.uniform(.35, .9))
                if label and j == 5:
                    # Negative examples spanning the end of one recitation
                    # and the start of the next.
                    start = rng.uniform(.33, .68)
                    stop = start + rng.uniform(.65, 1.3)
                    target = 0
                if label and j == 4:
                    if k % 2:
                        stop = rng.uniform(.32, .68)
                    else:
                        start = rng.uniform(.32, .64)
                    target = 0
                t = np.arange(positions) / (positions - 1)
                t += rng.uniform(-.1, .1) * np.sin(t * np.pi)
                ix = np.round((start + t * (stop-start)) * (n-1)).astype(int)
                frame = f[ix % n].copy()
                if j != 5 and k % 3:
                    exterior = (ix < 0) | (ix >= n)
                    frame[exterior] = f.min(axis=0) + rng.normal(0, .7, (exterior.sum(), bands))
                frame += rng.normal(0, .48, frame.shape)
                if k % 3 == 0:
                    freq = rng.integers(bands-2)
                    frame[:, freq:freq+2] = 0
                features.append(frame)
                labels.append(target)
    for _ in range(len(features)//10):
        noise = rng.normal(size=(positions, bands))
        noise += rng.normal(size=(positions, 1)) * rng.uniform(0, 4)
        features.append(noise)
        labels.append(0)
    x = np.array(features, dtype=np.float32)
    x -= x.mean(axis=1, keepdims=True)
    x /= np.sqrt((x*x).mean(axis=1, keepdims=True) + 1)
    return x.reshape(len(x), -1), np.eye(4, dtype=np.float32)[labels]


def train(x, y):
    print('Classes', y.sum(axis=0), flush=True)
    w = rng.normal(0, .075, (x.shape[1], hidden)).astype('f')
    b = np.zeros(hidden, 'f')
    v = rng.normal(0, .12, (hidden, 4)).astype('f')
    c = np.zeros(4, 'f')
    params = (w, b, v, c)
    m = [np.zeros_like(a) for a in params]
    s = [np.zeros_like(a) for a in params]
    for epoch in range(28):
        order = rng.permutation(len(x))
        for start in range(0, len(x), 256):
            batch = order[start:start+256]
            z = x[batch]
            h = np.maximum(0, z @ w + b)
            mask = (rng.random(h.shape) > .22).astype('f') / .78
            h *= mask
            logits = h @ v + c
            p = np.exp(logits - logits.max(1, keepdims=True))
            d = (p / p.sum(1, keepdims=True) - y[batch]) / len(z)
            dh = (d @ v.T) * (h > 0) * mask
            gradients = (z.T @ dh, dh.sum(0), h.T @ d, d.sum(0))
            for i, (a, grad) in enumerate(zip(params, gradients)):
                m[i] = .9*m[i] + .1*grad
                s[i] = .999*s[i] + .001*grad**2
                a -= (.0016 if epoch < 19 else .00055) * m[i] / (np.sqrt(s[i]) + 1e-7)
    return params


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('directory', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    weights = train(*dataset(args.directory))
    args.output.write_bytes(b''.join(a.astype('<f4').tobytes() for a in weights))
