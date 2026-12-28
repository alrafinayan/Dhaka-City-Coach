"""Verify the data in the finished Android ZIP, not just the source checkout."""
import json
from pathlib import Path
import sys
from zipfile import ZipFile

with ZipFile(sys.argv[1]) as apk:
    assert apk.testzip() is None
    assert not any(Path(n).name in {"trip0.json", "trip1.json", "coach_session", "coach.png", "trip0.json.tmp", "trip1.json.tmp"} for n in apk.namelist())
    config = json.loads(apk.read("assets/update-build.json"))
    assert config["package"] == "bd.citycoach.dhaka"
    assert config["code"] > 35 and config["version"]
    assert "assets/scripts/updates.gdc" in apk.namelist()
    if Path(sys.argv[1]).name == "dhaka-release.apk":
        assert config["key"].startswith("-----BEGIN PUBLIC KEY-----")
    libs = {name.split("/")[1] for name in apk.namelist() if name.startswith("lib/")}
    assert libs == {"arm64-v8a"}, libs
    assert "lib/arm64-v8a/libgodot_android.so" in apk.namelist()
    assert "assets/scripts/radio.gdc" in apk.namelist()
    assert "assets/scripts/main.gdc" in apk.namelist()
    assert "assets/scripts/drivers.gdc" in apk.namelist()
    for city in ("north", "airport", "savar"):
        for suffix in ("", "-back"):
            path = f"data/{city}{suffix}.geojson"
            assert apk.read("assets/" + path) == (Path("game") / path).read_bytes()
    assert not any(n.endswith((".keystore", ".p12", ".jks")) for n in apk.namelist())
    assert "assets/scripts/trip_store.gdc" in apk.namelist()
    for sky in ("shanghai_bund_1k", "urban_street_01_1k"):
        assert any(n.startswith(f"assets/.godot/imported/{sky}.hdr-") and n.endswith(".ctex")
                   for n in apk.namelist()), sky
    print("Bundled both HDR lighting probes")
    for art in ("verandas", "skyline", "canopy-shade", "patina", "astra","astra-walls","district","dhaka","airport", "tarmac", "wayfinding", "facade", "fronds", "leaves", "shops", "trim", "paving",
                "grit", "mortar", "lacquer", "ornaments", "building-facade-1", "shopfront-row", "metro-concrete", "bus-seat-fabric-red", "contact", "grass", "sky", "gas", "brake", "wheel", "signs", "intercity", "crops"):
        assert any(n.startswith(f"assets/.godot/imported/{art}.png-") and n.endswith(".ctex")
                   for n in apk.namelist()), art
    assert len([n for n in apk.namelist() if n.endswith(".sample") and ".wav-" in n]) >= 43
    for clip in ("charge", "exhaust", "trumpets", "rival", "cutoff"):
        assert any(f"/{clip}.wav-" in n and n.endswith(".sample") for n in apk.namelist()), clip
    for art in ("city_cab","city_steering","wide"):
        assert any(f"/{art}.svg-" in n and n.endswith(".ctex") for n in apk.namelist()), art
    assert "assets/data/rail.geojson" not in apk.namelist()
    assert len(json.loads(apk.read("assets/data/astra.json"))) == 41
    assert len(json.loads(apk.read("assets/data/city-lines.json"))["roads"]) == 7
    for i in range(12):
        assert any(f'/stop{i:02d}.wav-' in n and n.endswith('.sample') for n in apk.namelist())
    assert "assets/scripts/railway.gdc" in apk.namelist()
    assert apk.read("assets/data/crossings.json")==Path("game/data/crossings.json").read_bytes()
    for script in ("interchange","ramp_traffic","missions","lines","patrol","optics","streets","metro","region","finishes","coachwork"):
        assert f"assets/scripts/{script}.gdc" in apk.namelist()
    payload = apk.read("assets/data/dhaka.geojson")
    assert payload == Path("game/data/dhaka.geojson").read_bytes()
    features = json.loads(payload)["features"]
    route = features[0]["properties"]
    assert len(route["service"]) == 12 and route["service"][-1]["name"] == "Jatrabari"
    assert len(route["edges"]) == len(features[0]["geometry"]["coordinates"])-1
    assert {"stop", "signal", "footbridge", "junction", "metro", "bump"} <= {
        f["properties"]["kind"] for f in features[1:]
    }
    print("Offline route verified in APK", route["length_m"], "m")
    for file in ['chapai.geojson','highway.bin','coast.geojson','coast.bin']:
        assert apk.read('assets/data/'+file)==(Path('game/data')/file).read_bytes()
    for i in range(19):
        assert any(f'/coast{i:02d}.wav-' in n and n.endswith('.sample') for n in apk.namelist())
    print("Intercity routes and coastal announcements verified")
