#!/bin/bash
set -e

process_adhan() {
  local ID=$1
  local YT_ID=$2
  echo "⏳ Téléchargement et conversion de : $ID ($YT_ID)..."
  rm -f temp_${ID}.*
  python3 -W ignore -m yt_dlp \
    --extractor-args "youtube:player-client=web_safari" \
    -f "bestaudio[protocol*=m3u8]/bestaudio/best" \
    -o "temp_${ID}.%(ext)s" \
    -- "$YT_ID"

  local INPUT_FILE=$(ls temp_${ID}.* | head -n 1)

  # Conversion propre en m4a/aac compatible Flutter audioplayers
  afconvert -f m4af -d aac "$INPUT_FILE" "assets/audio/adhan_${ID}.mp3"

  # Conversion CAF 29 secondes pour les notifications iOS
  afconvert -f caff -d LEI16@44100 -c 1 "$INPUT_FILE" "/tmp/${ID}_full.caf"
  swift -e "
  import AVFoundation
  let url = URL(fileURLWithPath: \"/tmp/${ID}_full.caf\")
  let asset = AVURLAsset(url: url)
  let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
  export.outputURL = URL(fileURLWithPath: \"/tmp/${ID}_29s.caf\")
  export.outputFileType = .caf
  export.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 29, preferredTimescale: 44100))
  let sem = DispatchSemaphore(value: 0)
  export.exportAsynchronously { sem.signal() }
  sem.wait()
  "
  cp "/tmp/${ID}_29s.caf" "ios/Runner/adhan_${ID}.caf"
  cp "/tmp/${ID}_29s.caf" "ios/Runner/falah_${ID}.caf"
  rm -f temp_${ID}.* "/tmp/${ID}_full.caf" "/tmp/${ID}_29s.caf"
  echo "✅ $ID prêt"
}

# 1. Télécharger et convertir les 4 Adhans via web_safari (HLS m3u8)
process_adhan "makkah"   "TDOTuGiIkeA"
process_adhan "algeria"  "RYyxNfzs-Hk"
process_adhan "mezghena" "xczrWgWATIQ"
process_adhan "boulaidi" "0aJyW4BKu-w"

# 2. Enregistrer tous les fichiers CAF dans Xcode
ruby -e '
require "xcodeproj"
proj = Xcodeproj::Project.open("ios/Runner.xcodeproj")
target = proj.targets.find { |t| t.name == "Runner" }
group = proj.main_group.find_subpath("Runner", true)
["algeria", "mezghena", "boulaidi"].each do |id|
  ["adhan_#{id}.caf", "falah_#{id}.caf"].each do |fname|
    ref = group.files.find { |f| f.path == fname } || group.new_reference(fname)
    target.resources_build_phase.add_file_reference(ref) unless target.resources_build_phase.files_references.include?(ref)
  end
end
proj.save
puts "✅ Toutes les ressources CAF enregistrées dans Xcode"
'

# 3. Mettre à jour lib/main.dart avec toutes les propositions
python3 - << 'PY'
import re

with open("lib/main.dart", "r") as f:
    code = f.read()

ar_block = """'aqsa': 'المسجد الأقصى',
'algeria': 'الجزائر (الجزائر العاصمة)',
'mezghena': 'أذان مزغنة (الجزائر)',
'boulaidi': 'الشيخ البولعيدي (1966)',"""

fr_block = """'aqsa': 'Al-Aqsa',
'algeria': 'Algérie (Alger)',
'mezghena': 'Adhan Mezghena (Alger)',
'boulaidi': 'Cheikh El Boulaïdi (1966)',"""

en_block = """'aqsa': 'Al-Aqsa',
'algeria': 'Algeria (Algiers)',
'mezghena': 'Mezghena Adhan (Algiers)',
'boulaidi': 'Sheikh El Boulaidi (1966)',"""

if "'boulaidi':" not in code:
    code = code.replace("'aqsa': 'المسجد الأقصى',", ar_block, 1)
    code = code.replace("'aqsa': 'Al-Aqsa',", fr_block, 1)
    code = code.replace("'aqsa': 'Al-Aqsa',", en_block, 1)

code = re.sub(
    r"final muezzins = \[[^\]]+\];",
    "final muezzins = ['aqsa', 'makkah', 'madinah', 'algeria', 'mezghena', 'boulaidi'];",
    code,
    count=1
)

with open("lib/main.dart", "w") as f:
    f.write(code)
print("✅ Liste complète des 6 muezzins configurée dans lib/main.dart")
PY

# 4. Sauvegarder sur Git et lancer sur votre iPhone 14
rm -f sync_all_adhans.sh
git add -A && git commit -m "feat: sync Makkah, Algeria, Mezghena and El Boulaidi Adhans" && git push
flutter run --release -d 00008110-001628981A88201E
