"""Configure the public Supabase connection after applying accounts.sql."""
import argparse
import re
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument('url')
p.add_argument('publishable_key')
args=p.parse_args()
if not re.fullmatch(r'https://[a-z0-9]+\.supabase\.co/?',args.url):
    p.error('Use the dashboard project URL.')
if not re.fullmatch(r'sb_publishable_[a-zA-Z0-9_-]{12,}',args.publishable_key):
    p.error('Use only a public sb_publishable_ key. Never enter a server secret.')
target=Path(__file__).resolve().parents[1]/'game/accounts.cfg'
target.write_text(f'[server]\nurl="{args.url.rstrip("/")}"\npublishable_key="{args.publishable_key}"\n')
