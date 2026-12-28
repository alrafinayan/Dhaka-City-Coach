"""Pin the release signing key at export and sign GitHub update announcements."""
import argparse
import configparser
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "game/update-build.json"
APK = ROOT / "build/dhaka-release.apk"
FEED = ROOT / "build/coach-update.json"
PASSWORD = "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"


def signing_key():
    from cryptography.hazmat.primitives.asymmetric.rsa import RSAPrivateKey
    from cryptography.hazmat.primitives.serialization import pkcs12
    # Import only the requested alias. keytool reads passwords from the
    # environment. The encrypted temporary container lives in a private directory.
    with tempfile.TemporaryDirectory(prefix="coach-sign-") as directory:
        dest = Path(directory) / "key.p12"
        env = dict(os.environ, COACH_EPHEMERAL_PASSWORD=os.urandom(24).hex())
        subprocess.run([
            "keytool", "-importkeystore", "-noprompt",
            "-srckeystore", env["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"],
            "-srcalias", env["GODOT_ANDROID_KEYSTORE_RELEASE_USER"],
            "-srcstorepass:env", PASSWORD, "-srckeypass:env", PASSWORD,
            "-destkeystore", str(dest), "-deststoretype", "PKCS12",
            "-destkeypass:env", "COACH_EPHEMERAL_PASSWORD",
            "-deststorepass:env", "COACH_EPHEMERAL_PASSWORD"
        ], check=True, env=env, stdin=subprocess.DEVNULL)
        key, certificate, _ = pkcs12.load_key_and_certificates(
            dest.read_bytes(), env["COACH_EPHEMERAL_PASSWORD"].encode())
    if not isinstance(key, RSAPrivateKey) or key.key_size < 2048:
        raise ValueError("Updates need an RSA Android signing key of at least 2048 bits")
    return key, certificate


def build_config(mode):
    preset = configparser.ConfigParser(interpolation=None)
    preset.read(ROOT / "game/export_presets.cfg")
    options = preset["preset.0.options"]
    name = json.loads(options["version/name"])
    code = int(options["version/code"])
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", name) or not 0 < code <= 2100000000:
        raise ValueError("Use a numeric X.Y.Z version and a positive Android version code")
    repo = os.environ.get("COACH_UPDATE_REPO", os.getenv("GITHUB_REPOSITORY", "alrafinayan/Dhaka-City-Coach"))
    if repo and not re.fullmatch(r"[a-zA-Z0-9-]{1,39}/[a-zA-Z0-9_.-]{1,100}", repo):
        raise ValueError("COACH_UPDATE_REPO must be owner/repository")
    settings = dict(package=json.loads(options["package/unique_name"]), version=name,
                    code=code, repo=repo, key="")
    if mode == "release":
        from cryptography.hazmat.primitives import serialization
        key, _ = signing_key()
        settings["key"] = key.public_key().public_bytes(
            serialization.Encoding.PEM,
            serialization.PublicFormat.SubjectPublicKeyInfo).decode()
        if os.getenv("GITHUB_REF_TYPE") == "tag" and os.environ["GITHUB_REF_NAME"] != "v"+name:
            raise ValueError("The tag must equal v plus the export preset version")
    CONFIG.write_text(json.dumps(settings)+"\n")


def sign_feed():
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import padding
    client = json.loads(CONFIG.read_text())
    key, cert = signing_key()
    with zipfile.ZipFile(APK) as z:
        if z.read("assets/update-build.json") != CONFIG.read_bytes():
            raise ValueError("Wrong build configuration in APK")
    if key.public_key().public_bytes(serialization.Encoding.PEM,
            serialization.PublicFormat.SubjectPublicKeyInfo).decode() != client["key"]:
        raise ValueError("Embedded verification key mismatch")
    output = subprocess.check_output([os.path.join(os.environ["ANDROID_HOME"],
        "build-tools/36.0.0/apksigner"), "verify", "--print-certs", str(APK)], text=True)
    if "Signer #1 certificate SHA-256 digest: "+cert.fingerprint(hashes.SHA256()).hex() not in output:
        raise ValueError("Feed signing identity differs from the APK signer")
    badging = (APK.parent/"release-badging.txt").read_text().splitlines()[0]
    for field, key_name in [("name","package"),("versionCode","code"),("versionName","version")]:
        if f"{field}='{client[key_name]}'" not in badging:
            raise ValueError(f"Unexpected APK {field}")
    meta = {k: client[k] for k in ("package","version","code")}
    meta.update(abi="arm64-v8a", size=APK.stat().st_size,
                sha256=hashlib.sha256(APK.read_bytes()).hexdigest())
    payload = json.dumps(meta, separators=(",",":"), sort_keys=True)
    signature = key.sign(payload.encode(), padding.PKCS1v15(), hashes.SHA256())
    FEED.write_text(json.dumps(dict(payload=payload, signature=signature.hex()))+"\n")
    print("Signed", FEED.name, "for v"+client["version"], meta["sha256"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["debug","release","sign"])
    args = parser.parse_args()
    if args.command == "sign":
        sign_feed()
    else:
        build_config(args.command)
