"""Prepare synthetic 16 kHz mono training examples for the short dhikr detector."""
from pathlib import Path
import argparse
import sys
import numpy as np

parser = argparse.ArgumentParser()
parser.add_argument('model', type=Path)
parser.add_argument('directory', type=Path)
parser.add_argument('--piper-path', type=Path)
args = parser.parse_args()
if args.piper_path:
    sys.path.insert(0, str(args.piper_path))
from piper_tts import PiperVoice, SynthesisConfig

phrases = {
    'sub': ['سُبْحَانَ اللَّه', 'سُبْحَانَ اللَّهِ', 'سُبْحَانَ اللهْ', 'سُبْهَانَ الله', 'سُبْحَانَ اللّٰه', 'سُبْحَانَ لَاه', 'سُبْحَانَ اللَّهُ', 'سُبْحَنَ الله', 'سِبْحَانَ الله', 'سُبْحَانَلَّاه'],
    'ham': ['الْحَمْدُ لِلَّه', 'اَلْحَمْدُ لِلَّهِ', 'اَلْحَمْدُ لِلَّاه', 'اَلْهَمْدُ لِله', 'اَلْحَمْدَ لِلَّه', 'اَلْحَمْدُ لِلَّهْ', 'أَلْحَمْدُ لِله', 'الْحَمْدُ لِلَّهُ', 'اَلْحَمْدِلِلَّه'],
    'tak': ['اللَّهُ أَكْبَر', 'اَللَّهُ أَكْبَرُ', 'الله أَكْبَرْ', 'اللَّهُ اَكْبَر', 'اللَّه أَكْبَر', 'أَللَّاهُ أَكْبَر', 'اللَّهُ أَكْبَار', 'اللهُ اكْبَرُ', 'اللهُ أَكْبَرُ'],
    'no': ['سُبْحَان', 'اللَّه', 'اللَّهُ', 'الْحَمْدُ', 'أَكْبَر', 'الْحَمْدُ لَك', 'صَبَاحُ الْخَيْر', 'مَسَاءُ الْخَيْر', 'لَا إِلَهَ إِلَّا اللَّه', 'مَا شَاءَ الله', 'أَسْتَغْفِرُ الله', 'عَلَيْكُمُ السَّلَام', 'السَّلَامُ عَلَيْكُمْ', 'سُبْحَانَكَ', 'أَهْلًا وَسَهْلًا', 'الرَّحْمَٰنِ الرَّحِيمِ', 'بِسْمِ اللَّه', 'إِنْ شَاءَ الله', 'لَا حَوْلَ وَلَا قُوَّةَ', 'وَاحِد اِثْنَان', 'شُكْرًا', 'مَرْحَبًا', 'يَا رَبّ', 'أَنَا أَسْمَع', 'هَلْ تَسْمَعُنِي', 'كَيفَ حَالُك', 'رَسُولُ اللَّه', 'وَاللَّهِ', 'حَسْبِيَ اللَّه', 'اللَّهُمَّ', 'بَارَكَ اللَّهُ فِيك', 'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّم', 'فِي سَبِيلِ الله', 'يَا الله', 'سَلَام', 'هَذَا كِتَاب', 'لَا أَعْرِف']
}
voice = PiperVoice.load(str(args.model))
args.directory.mkdir(parents=True, exist_ok=True)
for word, forms in phrases.items():
    for i, text in enumerate(forms):
        for j, (repeats, scale) in enumerate([(1, .73), (1, 1.04), (1, .9), (3, .77), (4, .99), (12, .72), (11, .91)]):
            if word == 'no' and j in (2, 4, 5, 6) or j >= 5 and i >= 3:
                continue
            path = args.directory / f'{word}-{i}-{j}-{repeats}.pcm'
            if path.exists():
                continue
            cfg = SynthesisConfig(length_scale=scale, noise_scale=.63, noise_w_scale=.53)
            samples = np.concatenate([c.audio_int16_array for c in voice.synthesize(' '.join([text]*repeats), syn_config=cfg)])
            out = np.interp(np.arange(0, len(samples), voice.config.sample_rate/16000), np.arange(len(samples)), samples)
            out.astype('<i2').tofile(path)
    print(word, flush=True)
