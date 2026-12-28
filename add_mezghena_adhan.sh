#!/bin/bash
set -e

# 1. Vérifier yt-dlp
YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
if [ ! -x "$YTDLP_CMD" ]; then
  pip3 install --quiet --upgrade yt-dlp 2>/dev/null || curl -L "https://github.com" -o /tmp/yt-dlp
  [ -f /tmp/yt-dlp ] && chmod +x /tmp/yt-dlp
  YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")
fi

# 2. Télécharger l'audio de la vidéo YouTube (xczrWgWATIQ : Adhan Mezghena Alger - Habib Guerroumi)
rm -f temp_mezghena.*
"$YTDLP_CMD" -f "bestaudio[ext=m4a]/bestaudio" -o "temp_mezghena.%(ext)s" "https://youtube.com"

INPUT_FILE=$(ls temp_mezghena.* | head -n 1)

# 3. Convertir avec l'outil natif macOS afconvert + Swift AVFoundation
cp "$INPUT_FILE" assets/audio/adhan_mezghena.mp3

afconvert -f caff -d LEI16@44100 -c 1 "$INPUT_FILE" /tmp/mezghena_full.caf
swift -e '
import AVFoundation
let url = URL(fileURLWithPath: "/tmp/mezghena_full.caf")
let asset = AVURLAsset(url: url)
let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
export.outputURL = URL(fileURLWithPath: "/tmp/mezghena_29s.caf")
export.outputFileType = .caf
export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 29, preferredTimescale: 44100))
let sem = DispatchSemaphore(value: 0)
export.exportAsynchronously { sem.signal() }
sem.wait()
'
cp /tmp/mezghena_29s.caf ios/Runner/adhan_mezghena.caf
cp /tmp/mezghena_29s.caf ios/Runner/falah_mezghena.caf
rm -f temp_mezghena.* /tmp/mezghena_full.caf /tmp/mezghena_29s.caf

# 4. Enregistrer adhan_mezghena.caf et falah_mezghena.caf dans Xcode
ruby -e '
require "xcodeproj"
proj = Xcodeproj::Project.open("ios/Runner.xcodeproj")
target = proj.targets.find { |t| t.name == "Runner" }
group = proj.main_group.find_subpath("Runner", true)
["adhan_mezghena.caf", "falah_mezghena.caf"].each do |fname|
  ref = group.files.find { |f| f.path == fname } || group.new_reference(fname)
  target.resources_build_phase.add_file_reference(ref) unless target.resources_build_phase.files_references.include?(ref)
end
proj.save
puts "✅ Fichiers CAF Mezghena ajoutés aux ressources Xcode"
'

# 5. Injecter 'mezghena' dans lib/main.dart
python3 - << 'PY'
with open("lib/main.dart", "r") as f:
    code = f.read()

if "'mezghena':" not in code:
    code = code.replace(
        "'aqsa': 'المسجد الأقصى',",
        "'aqsa': 'المسجد الأقصى',\n'mezghena': 'أذان مزغنة (الجزائر)',"
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'mezghena': 'Adhan Mezghena (Alger)',",
        1
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'mezghena': 'Mezghena Adhan (Algiers)',",
        1
    )
    import re
    code = re.sub(
        r"(final muezzins = \[[^\]]+)\];",
        r"\1, 'mezghena'];",
        code,
        count=1
    )
    with open("lib/main.dart", "w") as f:
        f.write(code)
    print("✅ Adhan Mezghena (Alger) ajouté dans lib/main.dart")
PY

# 6. Sauvegarder sur Git et lancer sur votre iPhone 14
rm -f add_mezghena_adhan.sh
git add -A && git commit -m "feat: add Mezghena Algiers Adhan (Habib Guerroumi)" && git push
flutter run --release -d 00008110-001628981A88201E
