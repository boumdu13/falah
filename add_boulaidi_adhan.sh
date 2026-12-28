#!/bin/bash
set -e

# 1. Vérifier yt-dlp
YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
if [ ! -x "$YTDLP_CMD" ]; then
  pip3 install --quiet --upgrade yt-dlp 2>/dev/null || curl -L "https://github.com" -o /tmp/yt-dlp
  [ -f /tmp/yt-dlp ] && chmod +x /tmp/yt-dlp
  YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
fi

# 2. Télécharger l'audio de la vidéo YouTube (0aJyW4BKu-w : Adhan Cheikh El Boulaidi 1966)
rm -f temp_boulaidi.*
"$YTDLP_CMD" -f "bestaudio[ext=m4a]/bestaudio" -o "temp_boulaidi.%(ext)s" "https://youtu.be/0aJyW4BKu-w?si=tJmxzrERa5Wzuyoy"

INPUT_FILE=$(ls temp_boulaidi.* | head -n 1)

# 3. Convertir avec l'outil natif macOS afconvert + Swift AVFoundation
cp "$INPUT_FILE" assets/audio/adhan_boulaidi.mp3

afconvert -f caff -d LEI16@44100 -c 1 "$INPUT_FILE" /tmp/boulaidi_full.caf
swift -e '
import AVFoundation
let url = URL(fileURLWithPath: "/tmp/boulaidi_full.caf")
let asset = AVURLAsset(url: url)
let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
export.outputURL = URL(fileURLWithPath: "/tmp/boulaidi_29s.caf")
export.outputFileType = .caf
export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 29, preferredTimescale: 44100))
let sem = DispatchSemaphore(value: 0)
export.exportAsynchronously { sem.signal() }
sem.wait()
'
cp /tmp/boulaidi_29s.caf ios/Runner/adhan_boulaidi.caf
cp /tmp/boulaidi_29s.caf ios/Runner/falah_boulaidi.caf
rm -f temp_boulaidi.* /tmp/boulaidi_full.caf /tmp/boulaidi_29s.caf

# 4. Enregistrer adhan_boulaidi.caf et falah_boulaidi.caf dans Xcode
ruby -e '
require "xcodeproj"
proj = Xcodeproj::Project.open("ios/Runner.xcodeproj")
target = proj.targets.find { |t| t.name == "Runner" }
group = proj.main_group.find_subpath("Runner", true)
["adhan_boulaidi.caf", "falah_boulaidi.caf"].each do |fname|
  ref = group.files.find { |f| f.path == fname } || group.new_reference(fname)
  target.resources_build_phase.add_file_reference(ref) unless target.resources_build_phase.files_references.include?(ref)
end
proj.save
puts "✅ Fichiers CAF Cheikh El Boulaïdi ajoutés aux ressources Xcode"
'

# 5. Injecter 'boulaidi' dans lib/main.dart
python3 - << 'PY'
import re

with open("lib/main.dart", "r") as f:
    code = f.read()

if "'boulaidi':" not in code:
    code = code.replace(
        "'aqsa': 'المسجد الأقصى',",
        "'aqsa': 'المسجد الأقصى',\n'boulaidi': 'الشيخ البولعيدي (1966)',"
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'boulaidi': 'Cheikh El Boulaïdi (1966)',",
        1
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'boulaidi': 'Sheikh El Boulaidi (1966)',",
        1
    )
    code = re.sub(
        r"(final muezzins = \[[^\]]+)\];",
        r"\1, 'boulaidi'];",
        code,
        count=1
    )
    with open("lib/main.dart", "w") as f:
        f.write(code)
    print("✅ Adhan Cheikh El Boulaïdi (1966) ajouté dans lib/main.dart")
PY

# 6. Sauvegarder sur Git et lancer sur votre iPhone 14
rm -f add_boulaidi_adhan.sh
git add -A && git commit -m "feat: add Cheikh El Boulaidi 1966 Adhan" && git push
flutter run --release -d 00008110-001628981A88201E
