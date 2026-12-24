#!/bin/bash
# Run from project root. Review publisher versions before rebuilding.
set -eu
mkdir -p .runtime/mini
cd .runtime
fetch() { curl --fail --location --silent --show-error --retry 2 "$1" -o "$2"; }
fetch 'https://tanzil.net/pub/download/index.php?quranType=uthmani&outType=txt-2&agree=true' tanzil.txt
for name in english_rwwad malayalam_kunhi arabic_moyassar malayalam_mokhtasar english_hilali_khan; do
  fetch "https://quranenc.com/downloads/sqlite/$name.zip" "$name.zip"
  unzip -op "$name.zip" "$name.sqlite" > "$name.sqlite"
done
for name in ar en ml; do
  fetch "https://hadeethenc.com/en/browse/download/$name/sqlite" "$name.zip"
  unzip -op "$name.zip" "$name.sqlite" > "$name.sqlite"
done
base=https://huggingface.co/Xenova/all-MiniLM-L6-v2/resolve/751bff37182d3f1213fa05d7196b954e230abad9
fetch "$base/vocab.txt" mini/vocab.txt
fetch "$base/onnx/model_quantized.onnx" mini/model.onnx
shasum -a 256 -c ../tool/sources.sha256
