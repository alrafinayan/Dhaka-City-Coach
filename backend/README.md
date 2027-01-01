# Online drivers

Use a dedicated Supabase project. Run accounts.sql once as the database owner. Enable email/password signup and email verification, configure a confirmation redirect and production SMTP. Use the Supabase dashboard to set signup and sign-in rate limits. Review email delivery, privacy, data retention and deletion before accepting real players.

Run `python3 backend/configure.py PROJECT_URL PUBLISHABLE_KEY` using the API panel's public project URL and sb_publishable_ key. Only these two public values belong in the client. Never use a service role, database password or secret key. The public key does not protect saves. PostgreSQL row-level security does that.

Start Godot after configuring the server. Confirm a new user by email, then sign in. Test two different users and check that neither can read or modify another player's rows through the Data API. Verify a second device resumes each mode. Test sign-out while disconnected and recovery after reconnecting. Bump both Android version fields before signing the next release.

Tokens stay in memory. Trip files and pending writes remain in the app's local storage under a per-account namespace. Sign out on shared devices. Offline guest slots remain separate. Save data is player-controlled, so do not use it as proof of purchases or leaderboard scores.

Run the Godot account tests with `cd game && godot --headless --script ../tests/accounts.gd`. They use a simulated service and do not test production authentication or database permissions.
