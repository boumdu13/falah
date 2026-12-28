#!/bin/bash
set -e

# 1. Vérifier yt-dlp
YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
if [ ! -x "$YTDLP_CMD" ]; then
  pip3 install --quiet --upgrade yt-dlp 2>/dev/null || curl -L "https://github.com" -o /tmp/yt-dlp
  [ -f /tmp/yt-dlp ] && chmod +x /tmp/yt-dlp
  YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
fi

# 2. Télécharger l'audio de la vidéo YouTube (TDOTuGiIkeA)
rm -f temp_makkah.*
"$YTDLP_CMD" -f "bestaudio[ext=m4a]/bestaudio" -o "temp_makkah.%(ext)s" "https://youtube.com"

INPUT_FILE=$(ls temp_makkah.* | head -n 1)

# 3. Remplacer assets/audio/adhan_makkah.mp3
cp "$INPUT_FILE" assets/audio/adhan_makkah.mp3

# 4. Générer les fichiers .caf iOS (limités à 29 secondes pour les notifications)
afconvert -f caff -d LEI16@44100 -c 1 "$INPUT_FILE" /tmp/makkah_full.caf
swift -e '
import AVFoundation
let url = URL(fileURLWithPath: "/tmp/makkah_full.caf")
let asset = AVURLAsset(url: url)
let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
export.outputURL = URL(fileURLWithPath: "/tmp/makkah_29s.caf")
export.outputFileType = .caf
export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 29, preferredTimescale: 44100))
let sem = DispatchSemaphore(value: 0)
export.exportAsynchronously { sem.signal() }
sem.wait()
'
cp /tmp/makkah_29s.caf ios/Runner/adhan_makkah.caf
cp /tmp/makkah_29s.caf ios/Runner/falah_makkah.caf
rm -f temp_makkah.* /tmp/makkah_full.caf /tmp/makkah_29s.caf

echo "✅ Adhan de La Mecque (makkah) remplacé avec succès"

# 5. Sauvegarder sur Git et relancer sur votre iPhone 14
rm -f replace_makkah_adhan.sh
git add assets/audio/adhan_makkah.mp3 ios/Runner/adhan_makkah.caf ios/Runner/falah_makkah.caf
git commit -m "feat: replace Makkah Adhan audio with Ali Mulla style recitation"
git push
flutter run --release -d 00008110-001628981A88201E
