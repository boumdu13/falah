#!/bin/bash
set -e

# 1. Installer yt-dlp proprement via pip3 ou le binaire officiel macOS
rm -f /tmp/yt-dlp
pip3 install --quiet --upgrade yt-dlp 2>/dev/null || curl -L "https://github.com" -o /tmp/yt-dlp
[ -f /tmp/yt-dlp ] && chmod +x /tmp/yt-dlp

YTDLP_CMD=$(command -v yt-dlp || echo "/tmp/yt-dlp")

# 2. Télécharger l'audio de la vidéo YouTube (RYyxNfzs-Hk : Adhan d'Algérie - Alger)
rm -f temp_algeria.*
"$YTDLP_CMD" -f "bestaudio[ext=m4a]/bestaudio" -o "temp_algeria.%(ext)s" "https://youtube.com"

INPUT_FILE=$(ls temp_algeria.* | head -n 1)

# 3. Convertir avec l'outil natif macOS afconvert + Swift AVFoundation
cp "$INPUT_FILE" assets/audio/adhan_algeria.mp3

afconvert -f caff -d LEI16@44100 -c 1 "$INPUT_FILE" /tmp/algeria_full.caf
swift -e '
import AVFoundation
let url = URL(fileURLWithPath: "/tmp/algeria_full.caf")
let asset = AVURLAsset(url: url)
let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
export.outputURL = URL(fileURLWithPath: "/tmp/algeria_29s.caf")
export.outputFileType = .caf
export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 29, preferredTimescale: 44100))
let sem = DispatchSemaphore(value: 0)
export.exportAsynchronously { sem.signal() }
sem.wait()
'
cp /tmp/algeria_29s.caf ios/Runner/adhan_algeria.caf
cp /tmp/algeria_29s.caf ios/Runner/falah_algeria.caf
rm -f temp_algeria.* /tmp/algeria_full.caf /tmp/algeria_29s.caf

# 4. Enregistrer adhan_algeria.caf et falah_algeria.caf dans Xcode
ruby -e '
require "xcodeproj"
proj = Xcodeproj::Project.open("ios/Runner.xcodeproj")
target = proj.targets.find { |t| t.name == "Runner" }
group = proj.main_group.find_subpath("Runner", true)
["adhan_algeria.caf", "falah_algeria.caf"].each do |fname|
  ref = group.files.find { |f| f.path == fname } || group.new_reference(fname)
  target.resources_build_phase.add_file_reference(ref) unless target.resources_build_phase.files_references.include?(ref)
end
proj.save
puts "✅ Fichiers CAF Algérie ajoutés aux ressources Xcode"
'

# 5. Injecter la 4ème proposition 'algeria' dans lib/main.dart
python3 - << 'PY'
with open("lib/main.dart", "r") as f:
    code = f.read()

if "'algeria':" not in code:
    code = code.replace(
        "'aqsa': 'المسجد الأقصى',",
        "'aqsa': 'المسجد الأقصى',\n'algeria': 'الجزائر (الجزائر العاصمة)',"
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'algeria': 'Algérie (Alger)',",
        1
    )
    code = code.replace(
        "'aqsa': 'Al-Aqsa',",
        "'aqsa': 'Al-Aqsa',\n'algeria': 'Algeria (Algiers)',",
        1
    )
    code = code.replace(
        "final muezzins = ['aqsa', 'makkah', 'madinah'];",
        "final muezzins = ['aqsa', 'makkah', 'madinah', 'algeria'];"
    )
    with open("lib/main.dart", "w") as f:
        f.write(code)
    print("✅ 4ème proposition Adhan d'Algérie ajoutée dans lib/main.dart")
PY

# 6. Sauvegarder sur Git et lancer sur votre iPhone 14
rm -f add_algeria_adhan.sh
git add -A && git commit -m "feat: add Algeria (Algiers) Adhan as 4th option" && git push
flutter run --release -d 00008110-001628981A88201E
