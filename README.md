# Dhaka City Coach

An offline Godot 4.7.2 bus game for Android ARM64. [বাংলা নির্দেশিকা ও আপডেট প্রকাশের নিয়ম](UPDATES-BN.md)

**[Download the latest APK](https://github.com/alrafinayan/Dhaka-City-Coach/releases/latest/download/dhaka-release.apk)** · [Release notes and checksums](https://github.com/alrafinayan/Dhaka-City-Coach/releases/latest) · [Android builds](https://github.com/alrafinayan/Dhaka-City-Coach/actions)

Drive from Mirpur 10 to Jatrabari or run an intercity service between Dhaka and Chapainawabganj or Cox’s Bazar. Choose **Pause → Routes** to start a new trip. Gameplay works offline.

**আগের সংস্করণ থেকে আপডেট** — v1.38.0-তে **Pause → Updates** খুলে `alrafinayan/Dhaka-City-Coach` লিখুন। **Save and check → Download → Install** চাপুন। v1.39.0 থেকে ঠিকানা দেওয়া আছে।

## Version 1.45.0

Pick a road on the departure board to start in a marked terminal bay. Hold GAS, follow the yellow arrows under the exit gate and signal right before merging. Continue restores a saved drive.

In Pause, select **Graphics / High** and tap **Auto quality** until it shows **Locked**. The selected tier stays on this phone across trips, independent of the FPS cap. Android low-memory warnings can still temporarily force safe settings until restart. Locking High can lower frame rate or increase heat.

The signed update check now runs on launch with **Download** and **Later** choices. This version also revises aircraft, traffic cut-in response, parking and building clearance, tilt filtering, wheel touches through the hub and simultaneous brake and gas input.

## Version 1.44.0

Pause → FPS cycles between Auto and fixed 30, 60 or 90 FPS targets. Adaptive effects and memory protection remain enabled. Device refresh, temperature and workload limit actual FPS. The red double-decker has a dedicated body. The coach now uses lens-aligned headlights, matching steering wheels and persistent windshield damage. Repair the bus at a garage. Bridge signs use the active route and tree placement checks the road surface.

## Version 1.43.0

Switch to Passenger cabin to see local seating or express coach curtains and overhead lighting. After a collision, the camera shows the impact side for 2.2 seconds and returns to the selected view.

Look for different diesel trains on the Chapai and Cox’s Bazar roads, rice fields, village homes and new Savar storefronts. This release also updates the touring cab, traffic, visible damage, paid repairs and boarding fares. The APK uses offline profiles. Optional account server setup is documented in backend/README.md. New environment and vehicle textures include AI-generated artwork.

## Version 1.40.0

Choose a local driver, then **Choose a drive**. Player 01 retains the original save. Each of six drivers has a passenger trip and an independent Free Drive checkpoint. Names identify slots on the phone. They do not protect access or sync online. Use **Continue** to resume, or tap a route to replace that mode’s trip. **Pause → Drivers / Free Drive** switches profile or mode.

New bidirectional corridors cover Uttara–Abdullahpur–Tongi–Gazipur, Uttara–Airport–Mohakhali–Farmgate and Gabtoli–Savar–Nabinagar. Terminal starts include parked buses and a signed exit. Free Drive skips boarding, toll payments and fuel depletion. Tap **Terminals** to change corridors. The roads load individually. The game does not model every Dhaka street or terminal.

The new alignments derive from © OpenStreetMap contributors under [ODbL](https://www.openstreetmap.org/copyright). Run `python3 tools/north.py bangladesh.osm.pbf /tmp/coach-ways.json` with a fresh cache to rebuild the six GeoJSON files. Both directions use a smoothed road axis. Platform positions, approach geometry, lane widths, footbridges and signals are approximate.

## Version 1.39.0

Signed local builds default to `alrafinayan/Dhaka-City-Coach`. Actions uses the repository that runs the workflow. Set `COACH_UPDATE_REPO` to override it. The game checks for a signed release on startup when enabled. A missing feed shows **Waiting for a release**. Use **Pause → Updates → Check now** to retry at any time. Only the small descriptor is fetched automatically. The player starts the APK download and confirms installation in Android.

The channel requires a public, stable GitHub Release. The repository name alone does not publish files. If you are running the previous 1.38.0 test APK, enter the repository once under **Pause → Updates**. A clean 1.39.0 install needs no typing.

## Version 1.38.0

Tap the musical note between Weather and Pause, or open Pause → Music. Choose audio opens the system file picker. Choose an MP3, Ogg Vorbis or WAV file up to 20 MiB from your own library. Playback starts immediately. Tap Drive to continue the trip. Pause, Resume and Stop also appear beside the driving controls. Stop rewinds the track. The volume buttons affect this player alone.

One track stays in memory during this session. Switching apps pauses playback. Tap Resume when you return. The player accepts local files, has no URL input and never uploads audio. The former eye toggle and V shortcut have been removed. Film cameras still work.

## Version 1.37.0

The driving HUD reports measured frames per second at the bottom left. The quality button in Pause shows a target. On Android, two consecutive one-second windows below 91% of target lower the cost of reflections, bloom and local shafts. The first reduction cuts reflection width to 65%, updates at most five times per second, removes wide bloom and halves Medium shaft samples. The second uses the static wet-road probe, disables bloom and hides light shafts. Fifteen healthy windows at 98% of target restore one step. The original emergency memory and prolonged slowdown protection remains available.

Medium and High shade the scene separately for morning, sunset and night before drawing instruments. Lamp and shop lights scatter inside local depth-tested volumes. Wet reflections include the storefront batches. Low retains baked contact shadows, haze and static reflections. Batched road furniture includes striped cones and corrugated shop shutters. Culling distances and tree and building counts scale with the selected tier.

For hardware validation, run the APK on the device in Rain and Morning with the same route and camera for each tier. Read the live counter and capture frame times and GPU utilization with Android GPU Inspector on supported devices. Automated tests exercise simulated frame rates. No phone measurements are bundled.

## Version 1.36.0

Tap the sun to select **Rain** for a night drive through a shower or **Night** for wet asphalt after the rain. The existing bus, controls, camera selection, routes and saved trips carry over. Open **Pause** and tap the quality button to cycle through Medium, High and Low.

- Vehicle paint and glass pick up directional reflections. Tread, wet rubber, metal rims and soft tyre contact shadows help place the coach on the road. Dynamic shadows have a short range.
- The game ships with two CC0 HDR panoramas from Poly Haven, [Urban Street 01](https://polyhaven.com/a/urban_street_01) and [Shanghai Bund](https://polyhaven.com/a/shanghai_bund). See the [asset license](https://polyhaven.com/license). Godot imports 512 × 256 versions with mipmaps for indirect light and reflections. The panoramas never replace the playable skyline or route scenery.
- Rain adds streaks, expanding rings on the road and spray that follows all four tyres, reverses with the bus and stops below 0.4 m/s. The droplets share one draw batch with 220 particles on Low and Medium or 440 on High.
- Medium and High use a mirrored camera in Rain and Night. It follows the grade below the bus and reuses its last projection between updates. A single plane can misalign distant reflections at crests. Local fog integrates four or seven depth-limited samples along lamp beams. A teal and amber grade runs before the HUD. Low uses the HDR panorama on wet asphalt and keeps distance haze and contact shadows.

## Version 1.35.0

**Pause → Routes → Flyover** starts a new trip on the Cox’s Bazar road at 33.644 km with a high camera looking back at the coach. Selecting a route replaces the current trip. Tap Camera once to return to Chase. You can also cycle Camera from Cinema to Flyover on any trip. Tap the sun icon to cycle through Morning, Dusk, Night, Rain and Winter fog. The weather preference is saved.

Twelve existing elevated stretches carry new scenic junctions, seven on the southeast route and five on the west route. Both travel directions are supported. The added ramps, piers, embankments, markings and lower roads are original game scenery inspired by the supplied traffic clip. Their locations were selected for clearances and grade. They are not surveyed interchanges. The through carriageways keep their existing route, drivable width and stops. The player stays on the through road. Feeder traffic follows its own separated paths and cannot trigger impacts on the coach.

The extra traffic reuses seven vehicle meshes in MultiMesh batches. Low, Medium and High show up to 24, 39 and 44 additional moving vehicles at a junction. Daytime contact shadows and fog lights use two additional batches. Vehicles on the regular lanes still use the normal driver and collision systems. Low can help on the Pixel 3 XL if the extra detail slows the game. The desktop clip uses a fixed simulation time step and gives no measure of phone FPS.

Run `cd game && godot --headless --script ../tests/interchange.gd` to check 24 directional approaches, path continuity, fog, traffic budgets, camera framing, streaming and site cleanup. For a signed test APK follow the build instructions below.

## Version 1.34.0

Roadside signs and poles now follow the outside of the drivable shoulder. Placement samples the road on either side of the mounting point to account for bends, wider approaches and pull-ins. Bus counters, advance boards, service signs and billboards use the same setback calculation. Signs attached above bridges and toll lanes stay overhead. The Marine Drive hillside leaves a flat strip behind roadside boards. Run `cd game && godot --headless --script ../tests/clearance.gd` for sampled clearance checks across five services.

The updated materials add patched bitumen, tyre wear, less uniform lane paint, leaf shadows, residential balconies, laundry and air conditioners. The metro frontage and coastal hills reuse foliage and facade meshes. Coaches have revised rear trim, less glossy paint and glass with a baked skyline. Colour grading, haze and night lighting are more subdued. Reflections on glass and foliage shadows are approximations. Regenerate the checked-in textures with `python3 tools/daylight.py` using NumPy and Pillow. Run it after regenerating any older leaf textures.

More foliage and material samples increase GPU work in dense scenes. The quality limits, driving controls, route alignments and interface are unchanged. The Pixel 3 XL Medium profile targets 30 fps. Cycle the graphics button in Pause to Low if performance drops.

## Version 1.33.0

**Pause → Routes → Mirpur 10** starts the sole local Dhaka service. The 15.15 km game corridor serves 12 stops through Farmgate, Shahbagh, Gulistan and Motijheel to Jatrabari. Try Agargaon, Shahbagh or Sayedabad for a shorter start, or **Gulistan / Rush hour** for a signal queue. City tickets use the selected destination's fare and automatic boarding uses the current stop’s rate. The table ranges from ৳20 to ৳75. Both directions to Chapai Nawabganj and Cox’s Bazar remain playable. The former Uttara trip cannot resume on this different alignment. Device settings and compatible intercity saves carry forward.

**Speeding no longer dispatches police, triggers a countdown, costs fare or resets Clean driving.** Old saves discard any speeding pursuit. A heavy impact still triggers hazards, a temporary glass crack and accident response. Stay stopped for four seconds once the unit arrives. If traffic blocks it, a radio check starts after 15 stationary seconds. Red lights and impact costs remain.

The V3 conversion includes 41 models. The game uses a selection of those meshes for shop rows, housing, mosques, parking, billboards, tea stalls and elevated stations. Six facade textures, Bengali signage and four body graphics complement the existing articulated wheels, doors and detailed vehicle bodies. All 12 city calls are offline Bengali speech generated using the existing [noncommercial voice workflow](game/art/VOICE-NOTICE.txt). Check the rights to supplied assets before publishing. The route and metro alignment interpolate game coordinates. See [data notes](DATA.md).

### Direct APK updates

Install this version once with Android. For builds without an embedded repository, go to **Pause → Updates**, enter a trusted public GitHub repository as `owner/repo` and press **Save and check**. Signed Actions builds embed the repository automatically. The optional automatic check runs at launch. Use **Update ready → Download → Install** and confirm in Android. A verified download survives restart. The panel supports cancellation and deletion. Android may ask for permission to install apps from this source. Keep Play Protect enabled.

Only the updater needs connectivity. The direct APK requests INTERNET and REQUEST_INSTALL_PACKAGES. The game verifies an RSA-signed release descriptor, package, ABI, increasing version code, size and SHA-256 digest. The APK is verified again before handing it to the system installer. Android checks signing continuity. There is no unattended installation. The local test key is private and excluded. Future updates require that exact signing key. Use your own backed-up production key from the first public build onward.

For manual hosting attach `dhaka-release.apk`, `coach-update.json` and `dhaka-release.apk.sha256` from the same build to a public stable release tagged `v1.39.0`. For automation use the signing secrets below and push a matching version tag. Bump both version fields in `game/export_presets.cfg` before each subsequent release. The signed build needs Python cryptography and an RSA signing key of at least 2048 bits. For a local repository preset, set `COACH_UPDATE_REPO=owner/repo` before building. Run `python3 tests/feed_roundtrip.py` after a signed release to exercise download, verification and rejected files on loopback.

## Earlier releases

These notes describe the features available in each previous version. The new city route and police behaviour above supersede old route and pursuit descriptions.

## Version 1.32.0

**Pause → Medium / 30 fps** cycles to High, then Low and back to Medium. Medium is the normal starting preset. Low also activates after an interrupted drive or sustained performance problems. If the game slows in rain or when all mirrors are visible, select Low. See the table under Data and rendering for the preset limits.

The streets now use batched trees, shops, buildings, lamps, dividers, signs and parked vehicles. Details include painted cargo trucks, barred green CNGs, cycle rickshaws, local buses, roadside hotels, mango crates, the airport terminal and an elevated train. These are visual additions to the existing corridors. The road geometry, stop lists, steering and map layout are unchanged.

On Medium and High, the camera renders a low-resolution reflection across the local road plane in Night and Rain. The reflection is approximate on grades. Glass samples a sky panorama. Packed normal, roughness and occlusion textures add surface detail. Ground shadows and material occlusion approximate ambient contact. Local light volumes, depth fog and screen-space sunset rays simulate scattering. A single post-process combines edge smoothing, bloom, warm highlights, blue-green shadows and a gentle vignette below the HUD. The game uses the Compatibility renderer without a full-scene volumetric grid or SSAO pass.


The release checks verify signature, alignment, ABI, offline resources, Android permissions, and the packaged engine libraries and DEX against the matching Godot template. The shared APK uses the local test certificate. These checks cannot guarantee Play Protect approval. If Android recommends a scan, choose **Scan app**. Stop installation if the scan flags the APK as harmful.

Run `bash tests/run.sh` for the simulation and graphics checks. With a display available, run `cd game && godot --resolution 960x540 --audio-driver Dummy --script ../tests/mirrors.gd` to verify the moving mirrors. Use NumPy and Pillow with RAQM to regenerate the packed material maps and lettering with `python3 tools/surface_maps.py` and `python3 tools/vehicle_art.py` from the project root. The generated maps ship in the project.

## Version 1.31.0

Follow the bilingual counter boards and 50 m advance signs to the green stopping area in the left lane. Line up with the centre mark on the distance display. Use **Ticket counter** to issue tickets or open **Door** for automatic boarding. Tyre wear, patches and shoulder materials follow the road through bends.

Open **Missions** while driving or from the pause screen. Each goal pays once per trip. Progress saves with the trip on this phone.

| Goal | Requirement | Reward |
| --- | --- | --- |
| Ticket agent | Manually issue tickets for 8 passengers and board them | ৳120 |
| Precision stops | Serve 3 stops within 2 m of the target and 0.8 m of the left lane centre | ৳180 |
| Full service | Board 25 passengers | ৳150 |
| Clean driving | Drive 2 km forward without collisions or running red lights | ৳250 |

**Pause → Routes → Rail crossing** starts a new trip approaching a train near Natore. It replaces your current trip. Wait for the flashing signals to clear and the barrier to rise. Both intercity routes and their return trips include selected mapped railway sections. Train movements use a local simulation. See DATA.md for coverage.

Run `cd game && godot --headless --script ../tests/update.gd` to check both directions, barriers, mission rewards and saved progress. Regenerate the stop signs and asphalt from the repository root with `python3 tools/streets.py` using NumPy and Pillow with RAQM text shaping. Generated assets ship in the repository.

## Version 1.30.0

**Pause → Wide cab → Resume** changes the driver's view. The rectangular 350 m moving map stays beside the steering control and the speed, gear and RPM display stays above the pedals. The two regular cockpit styles, exterior cameras and reversing view use the same positions. Tap the rectangular map to open the route overview. Tap **Back to drive** to close it. The in-dash navigation screen in the regular cabs also opens the overview.

Use **Controls** at the top left for signals, hazard lights, headlights, wipers and windows. The door has its own button. The map marks emergency vehicles and shows the distance to the nearest oncoming vehicle within its range. The speed limit sign sits beside the digital speed display.

Run `cd game && godot --headless --script ../tests/wide.gd` to compare map and instrument placement, tap targets and pedal positions across four screen sizes and three steering methods.

## Version 1.29.1

Each Android installation has its own offline trip. Players on separate phones can install the same APK and play independently. There is no login, cloud sync or device ID. To keep progress on this phone, install a newer APK over it with the same package and signing key. Clearing app storage or uninstalling the app erases that phone's local progress. A second player on the same Android user account shares the trip.

During a trip, tap **Pause → Save on phone** and wait for **Saved on this phone**. The game also saves every 20 seconds of driving, at stops, on pause, on resume from settings and when the app moves to the background. Saves include route direction, position, fares, passengers, fuel, damage, livery, steering mode, sensitivity, cockpit choices, weather and time scale. The bus returns stationary in a lane. A completed trip or an explicit restart retires the old checkpoint. Two rotating files in the private app directory protect against an interrupted write. The game verifies each small temporary file before replacing the older slot. The recovery route picker preserves earlier checkpoints until you start driving again.

Run `bash tests/devices.sh` on Linux after importing the game. It launches separate desktop processes with two isolated data directories and exercises the same storage and touch button as Android. The build checks the manifest backup flag and rejects APKs with bundled trip saves.

## Version 1.29.0

Open Cockpit or choose **Pause → Wide cab → Resume**. The three mirrors update as you drive. Tap **L** or **R** to zoom into the centre of that mirror. Tap it again to return to full coverage before changing lanes. Hidden controls keep the reflections visible. Safe mode schedules about five refreshes per mirror each second at 30 fps, with a single rear camera rendered per frame at most. A return to the cockpit or resuming play refreshes all three over the next three frames.

Use **Pause → Livery** to cycle past Nagar Sathi to **City Express**, **Dhaka Paribahan** or **Metro Link**. Select **Passenger cabin** with the camera button for red seats and yellow handrails. Dhaka streets use six additional apartment fronts, shopfronts, tiled footpaths, grass, side-road markings and concrete metro columns. The supplied PNGs are in `art-source/district/`. They share a 1024 × 1024 atlas in the APK. The bus graphics use only the name bands so the moving vehicle parts stay visible. The uploaded reference screenshots are excluded.

Regenerate the atlas from the repository root with `godot --headless --path game --script ../tools/district.gd` and reimport with `godot --headless --path game --import`. The generated file is included. On Linux with Xvfb and Mesa, run `cd game && LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --resolution 960x540 --audio-driver Dummy --script ../tests/mirrors.gd`. The test reads back the rendered pixels, moves a vehicle into one side at a time, then checks refresh cadence and zoom in the different cockpits.

## Version 1.28.0

Choose **Pause → Routes → Gulistan / Rush hour** for the three-lane queue in Gulistan. This starts a new trip. The shortcut opens Wide cab, with steering on the left and the 350 m map beside it on the right. Tap the map for route progress. Watch the red-light countdown and brake lights. Nearby drivers start moving at different times after green. Busy sections also appear on ordinary trips through Mirpur, Farmgate and the city markets. Queue placement and signal timing are simulated.

Flats, glass offices, Bangla shop signs, vendors and shoppers supplement the existing OSM corridor. These are original procedural details, not surveyed storefronts. Run `python3 tools/dhaka_blocks.py` with Pillow and RAQM to regenerate the texture atlas. The generated file is included.

Android uses a logical-size viewport for both 30 fps modes. Safe mode limits new traffic to 19 vehicles, shortens decorative draw distances and updates the live mirrors less frequently. Cabin passengers share six instanced models. Each restart checks an on-device session marker. An interrupted drive starts conservatively and attempts to resume the last checkpoint. After a startup interruption, the route chooser opens without auto-loading the trip or custom skin. Progress still saves every 20 seconds of active play and at stops.

After import, run `bash tests/run.sh` for the automated suite. For an additional timed graphics test, run `cd game && REALTIME=1 godot --script ../tests/mobile_drive.gd` on a machine with a display. It uses a controlled position sweep, 30 Hz traffic simulation, simulated memory and focus events, weather, live mirrors, the nose camera and passenger changes. Desktop results do not measure Android stability.

## Version 1.27.0

Wide cab now shows simulated time, passenger load and comfort. The clock starts at 10:30 and advances a minute per 20 seconds of active play, independent of weather. A narrow line below the moving map tracks the full trip. Drive gently to restore comfort after heavy braking, sharp steering or a collision. The score is for feedback and does not change fares.

Follow the white lane arrows to yellow stop bays. Selected Dhaka signals have yellow keep-clear boxes. These markings are illustrative. The trip report shows distance driven, boardings, bonuses, actual deductions and remaining pay. Older checkpoints retain the existing balance and start tracking these new statistics from the update.

## Version 1.26.0

Choose Pause → Wide cab → Resume for the driver-eye view. The same option switches back to the standard dashboard. Drag either wheel and press its hub to sound the horn. Controls opens the switches for indicators, lights, wipers and side windows. The door remains directly accessible. Tap the lower-left map for the full trip. The strip follows the road for 350 m with lateral exaggeration for legibility. Red dots approach and yellow dots follow the direction of travel. The right instrument displays speed, gear and engine speed. The cabin and hands settings for Wide cab follow saved Android trips.

Airport Road has planted verges and railings with breaks near crossings. Flyovers use additional edge rails, pillar markings and local shadow patches. Select Routes → Kuril flyover for the approach with trains alongside.

## Version 1.25.0

Choose Pause → Routes → Airport + Rail to drive the Airport Road approach. Look right for the terminal and left for the airport station. The city service remains on the main road over the tracks. The animated road barriers are on side crossings. Use orbit view near Kawla and Khilkhet to see the crossing arms and lamps.

The seven-unit intercity train moves along a sampled OpenStreetMap rail alignment at 18 m/s. Trips repeat on a simulated timetable. Track sounds are synthesized. See DATA.md for map and scale limitations.

## Version 1.24.0

Cycle Pause → Livery past Meghna Dusk to select BRTC Red or Nagar Sathi. These are original single-deck coach treatments. The double-decker is a traffic vehicle only. A Bangla destination plate in the city dashboard follows the route direction. Rebuild the two side panels with python3 tools/local_art.py using Pillow with RAQM.

Small steering corrections have less gain as speed increases. Full wheel travel is unchanged. Releasing the controls recentres the wheel and damps lane drift. Brake pressure ramps up more gradually near stops.

## Version 1.23.0

Tap Front cam below the radar for a live view looking down from the windscreen. Tap the panel to hide it. The estimate checks vehicles, active pedestrians and a closed Jamuna gate within 30 m of the bumper. It does not measure all scenery or account for the full swept path on sharp curves. Hold either steering hub to sound the horn. Drag the rim to steer. Pause → Livery includes Padma Wave and Meghna Dusk, original designs generated by tools/delta_art.py.

Manual throttle can reach 200 km/h with nine forward gears on an undamaged bus. This is an arcade setting. Cruise remains limited by traffic and posted speeds. Oncoming vehicles slow and shift towards a clear shoulder during passing on undivided roads. They can still stop when blocked. Police patrols and ambulances have light bars and radar symbols. A nearby ambulance sounds a distance-sensitive siren and asks traffic ahead for space. No police pursuit or fine system is implied.

The express air horn is an original Sound effect, processed into two detuned sustained voices. Existing Bengali clips play on boarding, ticket purchase and selected stop requests. This build includes original terminal scenery and occasional village ponds. No game assets from other titles are included.

## Version 1.22.0

Stop in the left lane within 11 m of the next stop with the door closed. Tap Ticket counter, choose a later destination with the arrows or Last stop, set the group size (up to 12, subject to the 42-seat capacity) and tap Issue tickets & board. Each stop supports one group. Boarding credits the quoted fare once. Closing the door early cancels the pending group. Ticketed riders leave at the selected destination or the next served stop if missed. The terminal only unloads passengers. To keep automatic boarding, open Door directly.

Simulated ticket rates are rounded to the nearest 5 Tk. City tickets cost 3 Tk/km with a 15 Tk minimum. Intercity tickets cost 2.30 Tk/km with a 30 Tk minimum. These are game prices. Use Pause → Livery to cycle to Sunset Express. The new roadside counters and shop apartments are original procedural scenery. Regenerate the station sign atlas with `python3 tools/station_art.py`.

## Version 1.21.0

Under Pause → Routes, use the gold Return cards to start in Chapai Nawabganj (14 stops to Gabtoli, about 295 km) or Cox’s Bazar (16 stops to Jatrabari, about 380 km). The latter starts in town and skips the outbound beach extension. The trip summary also offers the other direction as a new service. Starting a service resets trip earnings and passenger counts.

The two inbound trips reuse the bundled highway geometry in reverse, with left-hand traffic, reversed stop announcements, service bays, route signs and a west-side Jamuna entry toll. Checkpoints store the direction. Rebuild the Dhaka-bound board textures with `python3 tools/intercity_art.py --home` and `python3 tools/intercity_art.py --home --coast`.

## Version 1.20.0

With Cruise enabled the coach adapts to traffic, bends, red lights and active crossings. Allow extra stopping distance in rain. Steering remains manual. Brake or Gas cancels Cruise. Stay ready to take over if a light changes late or a vehicle cuts in. Manual driving has visual approach warnings.

The default cockpit has stabilised motion, illuminated indicators and sweeping wipers that clear individual rain beads. Choose Rain with the weather button and tap Camera once from Chase. Passing vehicle sounds respond to relative speed and the window on that side. Door, wiper and indicator sounds follow their controls.

## Version 1.19.0

Tap the radar or dashboard map during either intercity trip. The highlighted number identifies the next combined hotel and diesel pump. Tap any numbered marker to see how far it is ahead or behind along the road. Tap it again to return to the next stop. Distances use metres below one kilometre. Once inside the service area, stop in the left bay to eat or refuel. The city route has no playable service plazas.

## Version 1.18.0

Tap the circular radar or cockpit navigation screen to pause and open the trip map. The blue marker is your current route position, green is the remaining route, and gold marks the last passenger stop. The side panel shows the previous stop, distance travelled since it, next stop and destination. Tap **Back to drive** to resume. Keyboard shortcut N opens or closes the map.

The schematic radar shows active traffic up to 350 m ahead and 60 m behind. Red triangles point towards you and gold rectangles travel your way. **Opp.** shows distance along the route to the nearest oncoming vehicle, including separated carriageways. The radar compresses long distances. Curves, fog and other traffic can obscure the actual road view.

Tap **Cinema** or press Y to cycle through six automatic tracking shots. Tap **End film** to return to the previous view. Driving remains manual unless you use the existing cruise assist. Cinema does not record video.

Pooled aircraft and flocks cross the road occasionally. Each pass uses procedurally generated spatial audio. Birds do not spawn during rain or at night.

## Version 1.17.0

A horn requests space. Moving drivers check traffic, pedestrian positions, crossings, shoulder width and the area they need to steer through. They recheck before moving. Traffic can brake and sound a warning when people block the road. Passengers wait for an open path to the bus. The traffic rules use local road coordinates and small safety margins, so keep watching the road and mirrors.

Cabin speech now comes from events. The conductor announces the approaching stop, calls once when boarding begins and gives the departure cue after the door closes. The final stop skips boarding and departure speech. Idle passenger chatter is disabled.

## Version 1.16.0

On the two intercity services, steer left beyond the white line for a dirt shoulder up to 4.65 m wide. On eligible divided highways, use the paved space up to 3.85 m wide between the right edge line and the raised divider. These extra widths are simulated for gameplay. They narrow before bridges and toll booths. Follow the merge prompt and steer back before the strip ends. The Dhaka city service retains its original kerbs and sidewalks.

Signal the side you plan to pass on, then tap the horn. Drivers up to 62 m ahead check for room on the opposite side. They can change lane or ease aside as they roll. A stopped queue cannot slide sideways. Watch for actual movement before passing. The horn does not disable collisions or remove traffic.

## Version 1.15.0

Traffic runs offline using rule-based driving decisions. Drivers vary their following distance, acceleration, signalling time and patience. They anticipate bends and upcoming speed limits, brake for queues and allow extra room in rain. Before moving across a multi-lane road, use the appropriate indicator. A following vehicle in the adjacent lane can slow to give you space. Check the mirrors before committing. A fast vehicle behind or a competing merge can delay a pass. Drivers keep their own direction of travel and do not pass via opposing lanes.

## Version 1.14.1

Near misses use both vehicles’ actual headings and body positions. The crossing warning can still appear without impact. Mirrors are excluded from collision penalties.

Choose **Pause → Routes → Hotel + Pump** under either intercity route to start near the first service area. Pull off the road on the left beside the restaurant and stop completely. A seven-second meal break pays 150 Tk once per location. A four-second fill costs 100 Tk per litre up to 180 L. The operator pays any shortfall. If the tank runs dry, stop and order 30 L of emergency diesel. The six Chapai and seven coastal service areas, prices and timings are simulated.

Cockpit view includes a central rear camera mirror. Oncoming vehicles brake when you enter their path, though short gaps can still cause a crash. Open stretches of undivided highway allow driving onto either shoulder. Expect drag and vibration off the pavement. Manual acceleration reaches 90 km/h in good conditions. Cruise observes route limits. Rain and passenger weight increase braking distance.

## Version 1.13.0

Open **Pause → Routes** and choose **Dhaka – Cox’s Bazar – Inani Beach**. The coastal service starts in Jatrabari, crosses Chattogram via Shah Amanat Bridge and continues south on Marine Drive. The full service covers about 406.5 km with 19 passenger stops. The Chattogram, Cox’s Bazar and Marine Drive shortcuts each start a fresh trip. Select Marine Drive to begin 650 metres before Himchari with the hills on your left and the sea on your right.

Traffic slows in town centres and forms queues. Stopped drivers hold their lane behind the coach. Nearby vehicle wheel spokes rotate with distance travelled. Open a side window to hear more of the simulated surf. See DATA.md for road sources and scenery limitations.

## Version 1.12.0

Select **Wheel** and tap **Camera** once. Use the separate lower-left touch wheel or drag the dashboard wheel under the map. Both turn together. The eight cab switches sit in two groups beside the dashboard wheel. Arrows and Tilt replace the lower-left control.

## Version 1.11.0

Choose **Camera → Cockpit** with the default cab. Drag the full dashboard wheel in a circle, with the live radar directly above it. The rim can turn 540° each way. Touch input has 1.8× assistance. Release to recenter. The separate lower-left wheel remains available in other views.

Near raised dividers, a clearance indicator estimates the gap in metres using the projected width of the coach. An impact cuts speed, shakes the suspension and camera and costs damage and fare. Impact severity depends on speed and angle. Side impacts with traffic separate vehicles along the smaller overlap. These are simulated responses in road coordinates. The body does not deform. Each 1,000 m of forward travel without a collision awards 50 Tk. Partial progress starts over after loading a trip.

## Version 1.10.0

Select **Pause → Routes → Jamuna** for a short approach to the east toll plaza. Slow down at the red lights. The coach will stop automatically at the line. Tap **Pay 1000 Tk** while stationary, wait for green and accelerate. The fictional fee comes out of the fare balance and the operator covers any shortfall. The checkpoint stores payment, including when you recover the bus. The west plaza serves opposing traffic.

The intercity route keeps its alignment and lane counts. Rural stretches use painted centre lines and village homes with shaded verandas, tin roofs and bamboo fences. Wider town approaches, the Jamuna crossing and the Dhaka corridor retain physical medians. These details are gameplay approximations. Only pass across a broken line with clear sight of oncoming traffic.

## Version 1.9.0

Choose **Wheel** to show the full touch wheel at the lower left in all driving views. The left-hand cab also supports steering directly on its dashboard wheel. Each drag uses the centre of the wheel where it started. Slide around the rim and release to recenter.

**Rear** shows the view behind the coach. Holding Brake to reverse brings up the same view and returns to your previous camera when reversing ends. The parking lines are steering guides. The distance indicator estimates the gap to nearby traffic in the bus's path, excluding pedestrians and scenery. **Cruise** is now available on both routes. Watch lights and crossings and brake manually.

The stop meter appears within 28 m. Finish boarding within 2 m of the target and 0.8 m of the left lane centre for a perfect stop. Each consecutive perfect stop increases the bonus by 10 Tk to a maximum of 50 Tk per stop. Missing a stop, imprecise boarding or a collision breaks the streak. The current streak, best streak and bonuses are saved with the trip. Open Pause to see them.

## Version 1.8.0

Tap Camera once from chase view. The new left-hand cockpit uses layered vector artwork over the real-time 3D route. The inset mirror is live, the wipers sweep across the divided windscreen and the speed, engine speed and route instruments update while driving. In wheel mode drag the large dashboard wheel itself. Pause → Cab switches back to the original right-hand 3D cockpit. This is a driver-view option only. The exterior and passenger camera still show the original coach. The service continues to use left-hand traffic.

The dashboard grid is decorative. Its highlighted route follows the current road geometry. Switch the driver's hands on or off in Pause. Touch tests cover three steering modes on four landscape aspect ratios, including the Pixel 3 XL ratio.

## Version 1.7.0

Tap Camera once for the right-hand driving position. The divided windscreen, lowered steering wheel, instrument hood, yellow grab rail and door glass are 3D. Pause → Hands switches the driver's arms on or off in cockpit view. The dashboard screen projects a 280 m section of the active road onto a decorative grid. The speed and RPM needles move. The switch labels are illustrative and the touch controls remain on the HUD.

The player horn uses a school bus recording with separate attack, sustain and cutoff. A coach braking recording and a bus pneumatic pop replace the generated hiss. A recorded truck horn plays for nearby traffic. These are CC0 recordings from different vehicles. See [credits and sources](game/audio/CREDITS.txt). With the four named MP3 inputs, ffmpeg and NumPy installed, run `python3 tools/air.py /path/to/recordings`. If the decoder changes the reported loop start, update the sample index in sound.gd and the corresponding smoke check. Run `python3 tools/console.py` with Pillow and NumPy to bake dashboard artwork.

## Version 1.6.0

Opening the driver view hides the extra exterior windscreen film for clear sight lines. Orbit view shows the curved windscreen, simulated reflections, rim and lamp assemblies. Up to 15 roadside walkers share a fixed 24-person pool with waiting and crossing passengers. The roadside paths are generated, so pedestrian placement is approximate. Visual references include [Kazi Nazrul Islam Avenue](https://commons.wikimedia.org/wiki/File:Kazi_Nazrul_Islam_Ave_Road,_Dhaka._.jpg) and [a Bangladeshi intercity coach](https://commons.wikimedia.org/wiki/File:Senjuti_Travels_(Cox%27s_Bazar)_in_2023.01.jpg). No photos are bundled.

Version 1.6 used generated pneumatic effects. The current build uses field recordings and works offline.

## Version 1.5.0

At rest, steering turns the front wheels while the coach holds its heading. On open stretches of the undivided intercity road, steer right to pass when clear and back left afterwards. Check the mirrors and road first. The HUD warns about nearby oncoming vehicles and upcoming dividers. Raised medians and bridges still restrict passing. Pressing the accelerator or brake cancels cruise. Contact with the lane boundary no longer bounces the coach into reverse.

Road width is interpolated between route samples. Rural scenery takes visual cues from [a Dhaka–Bogra road photo](https://commons.wikimedia.org/wiki/File:Dhaka-Bogra_Highway_1.jpg). The photo is not included. The foliage and road markings are procedural approximations, not a current survey. Balanced increases the render cap and Android matches the physics tick rate to the selected frame cap. Road and storefront textures use anisotropic filtering where supported. The dashboard uses mipmaps. The Safe fallback is still available under load.

## Version 1.4.0

Tap Camera once for the driver's seat with moving hands, mirrors and body lean. The seventh camera looks back into the passenger cabin. Seats fill during boarding. The coach now models six automatic gears, load, gradient, brake pressure, wet stopping distance and sprung body movement. The two axles respond separately to broken asphalt. Road damage, shop displays and wiring are procedural scenery.

**Pause → Road pace** toggles the default accelerated travel and real time. Above 59.4 km/h, one route kilometre at a steady 60 km/h takes around 30 seconds, or 22.5 seconds at 80 km/h. The multiplier tapers to 1× at 18 km/h for parking. Traffic follows the same time scaling. Stop dwell, signals, acceleration and the speedometer use normal time. Road distances are unchanged.

The horn uses two synthesized pitches and an air pressure envelope. The 57 offline Bengali clips use Meta MMS speech synthesis. See [voice credits and noncommercial terms](game/art/VOICE-NOTICE.txt). To regenerate, install PyTorch 2.6, Transformers 4.46.3 and NumPy, then run `python3 tools/voices.py /path/to/local/mms-tts-ben` with a local copy of the model and tokenizer.

## Version 1.3.0

From **Pause → Routes**, select **Dhaka - Chapai Nawabganj** for a continuous 295.45 km drive with 14 passenger bays. New installations open the route chooser. Saved trips resume on their original route. Selecting a route replaces the current trip. Shortcuts start a fresh trip near the Jamuna toll plaza, Natore or Rajshahi. The Dhaka service and its two flyover starts remain available.

**Pause → Livery** cycles through three intercity coach designs. The names Desh Travels, National Travels and Grameen Travels identify inspirations. The paint, lettering, model, timetable and fare rules are fictional and unaffiliated. Every new intercity boarding earns 680 game taka. The simulator does not show real ticket prices or verified operator schedules.

Cruise accelerates toward the road speed limit and slows for the next bay and same-direction vehicles ahead. Brake cancels it. Keep steering and watching the road. Open and close the passenger door at stops as before. Cruise switches off on boarding. Trip saves record which service you selected.

The intercity map, road sample cache and Bengali voices are included. Run `tools/intercity_art.py` to regenerate the additional destination boards and field material. See DATA.md for map processing. The automated intercity test checks road samples, restarts, cruise cancellation, stop calls and boarding at all 14 bays by moving the bus between locations.

## Version 1.2.0

Tap Camera once from chase view for the driver seat. Both mirrors render the sides of the bus and the road behind, even with the HUD hidden. The two flyover shortcuts in Pause start a new trip near Kuril or Mohakhali, replacing the current trip. Stay on the main service road to travel under the Kuril ramps and over the Mohakhali flyover. Branches are scenery.

The conductor announces approaching stops and passengers speak during the trip. Run `python3 tools/console.py` with Pillow and NumPy to bake the radio and dashboard.

## Version 1.1.0

This update adds rounded coach bodies, detailed grilles and wheel hubs, gauges, revised traffic silhouettes, shaded roadside trees, storefronts, road and pavement textures and a redesigned driving HUD. The steering wheel has a centre marker, and speed moves above the wheel in the cockpit so the gauge needles stay visible.

**For the Pixel 3 XL** the game now starts in Safe mode. The 30 fps cap is intentional. The game automatically reduces render resolution and slows live mirrors if Android reports memory pressure or the frame rate stays low. The pause menu shows Safe when the reduction is active. Changing quality manually clears it.

**Trip recovery on Android** saves progress every 20 seconds of driving, on successful boarding and when the game goes into the background. After a forced close, relaunch the game to resume in the left lane at rest. Two alternating files in app-private storage protect against an interrupted write. The saved state includes route position, next stop, boarding count, passengers, fares, damage and livery. Traffic, camera, weather and partial boarding start fresh. New trip and completing Farmgate reset the checkpoint.

## Play

Install an APK on a landscape-capable ARM64 Android device with Android 7.0 or newer and GLES 3 support. Debug and release builds use the same application ID. Android requires the same signing certificate when updating an existing installation. Uninstalling a differently signed build clears its app data.

Hold **Gas** to accelerate. Brake to stop, then keep holding for about 0.8 seconds to reverse. The coach follows the road's curvature while the wheel is centred. Steering controls the bus's lateral position on the southbound carriageway. Enter the left lane and brake within 11 metres of the green bus bay. Open **Door**, wait for boarding, then close it. The bus cannot drive with the door open. City fares vary by stop. Collisions reduce fares and damage the bus. A red light costs up to 30 taka. Serve the final stop for the trip summary. **Recover bus** resets traffic and places the coach in the left lane near its current position.

| Control | Function |
| --- | --- |
| Wheel, arrows or tilt | Tap the mode name above the steering area to cycle. Pause to set tilt sensitivity and calibrate while holding the device level. |
| Camera | Chase, cockpit, touch-drag orbit, bumper, low wheel, overview and passenger cabin. |
| Sun | Morning, dusk, night, rain and winter fog. Night shows wet roads. Rain starts the wipers. |
| Music | Select local audio, change its volume or pause playback. |
| Lower toolbar | Indicators, hazards, beams, wipers, left and right window glass, passenger door. |
| Pause | Change steering, calibrate, switch frame caps, choose paint, recover or restart. |
| PNG skin | Use **Load PNG skin** and select a local PNG. Use a horizontal 2048 × 256 design for the side panels. Limit 12 MB, 4096 pixels per side and 8 MP. A successful import is copied into private app storage. |

On desktop, run `godot --path game`. Use W/A/S/D or arrows, Space for horn, C for camera, M for steering, P or Escape for pause, E for the door, Q/T for indicators, H for hazards, B for wipers, J/K for glass, F for lights, R for weather and X for recovery.

## Build with GitHub Actions

Push the contents of this directory to the root of a GitHub repository with Actions enabled. The workflow at `.github/workflows/build-apk.yml` runs on pushes, pull requests and manual dispatch. Download **dhaka-android-arm64-debug** from the run's Artifacts section and extract the APK. No signing secrets are needed for debug builds.

For a signed release, configure the following GitHub Actions secrets. Use a dedicated release key and keep a backup. The Godot exporter uses one password for both the keystore and the key.

| Secret | Value |
| --- | --- |
| ANDROID_KEYSTORE_BASE64 | Base64 of the binary JKS or PKCS12 file without line breaks |
| ANDROID_KEY_ALIAS | Signing key alias |
| ANDROID_KEYSTORE_PASSWORD | Store and key password |

On the default branch or a version tag beginning with `v`, the job also produces **dhaka-android-arm64-release** when all three secrets are present. A partial setup fails the release step. Signing runs outside pull requests. Protect release tags and the default branch, and review workflow changes before merging. A matching signed version tag publishes the three release assets to GitHub Releases. Branch builds only upload artifacts. Play distribution is separate.

To generate a new key once, with JDK tools and the GitHub CLI already authenticated to your own project, run these commands from its checkout. Keep the keystore outside the checkout. Let keytool prompt for a password.

```bash
keytool -genkeypair -keystore "$HOME/dhaka-release.p12" -storetype PKCS12 -alias dhaka -keyalg RSA -keysize 3072 -validity 10000
base64 < "$HOME/dhaka-release.p12" | tr -d '\n' | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEY_ALIAS --body dhaka
gh secret set ANDROID_KEYSTORE_PASSWORD
```

Increment `version/code` and `version/name` in `game/export_presets.cfg` for subsequent distributed versions. Never commit a signing key, secrets, or Godot's export credentials.

## Local build and tests

Install the Linux Godot 4.7.2 standard editor as `godot`, its matching Android export templates, JDK 17 or 21, Android platform-tools, build-tools 36.0.0 and platform 36. Set `JAVA_HOME` and `ANDROID_HOME`. Godot detects those environment variables on first import. The Actions workflow contains the exact download commands, template destinations and checksums. No Gradle plugin, Android Studio project or map key is needed.

```bash
godot --headless --path game --import
bash tests/run.sh
bash tools/build.sh debug
(cd game && godot --headless --script ../tests/trip.gd)
```

The build writes the APK and its SHA-256 checksum in `build/`. For a local release, set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` to the absolute path, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` to the alias and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` to the password, then run `bash tools/build.sh release`. The build checks the APK signature, alignment, ABI, packaged game, offline data and permissions.

The smoke suite covers route geometry, streaming, control modes, collision response, PNG decoding, fares and the terminal. The gesture suite includes a 1480 × 720 logical layout for the Pixel 3 XL. The recovery suite injects a low-memory notification and simulates a truncated save file. The recovery and endurance tests write to their own temporary checkpoint names. The longer trip test drives through active traffic at the regular 40 Hz physics step. With an available display, run `(cd game && godot --audio-driver Dummy --script ../tests/capture.gd)` to capture all six cameras and weather samples in Godot's user data folder or the directory set by `CAPTURE_DIR`.

For a 370-second desktop stability check with a display available, run the following from the project root. It exercises all six cameras, all four weather modes, active traffic, automatic checkpoints and section recycling. Samples every 30 seconds include Godot's static memory, renderer-reported video memory and node count. Omitting REALTIME accelerates the simulation. These desktop tests do not measure a phone's temperature, Android process memory or graphics driver stability.

```bash
(cd game && REALTIME=1 godot --resolution 512x288 --audio-driver Dummy --script ../tests/endurance.gd)
```

## Data and rendering

See [data notes](DATA.md) for geographic scope, ODbL attribution and the reproducible converter. GDScript builds road, vehicle, prop and passenger meshes and batches converted V3 mesh data. The audio system creates looping PCM buffers and one-shot effects. `tools/art.py` regenerates the committed Bengali atlas, icon and asphalt grain with Pillow and RAQM support. Run `python3 tools/surfaces.py` and `python3 tools/cabin_art.py` with NumPy and Pillow to regenerate the current scenery, coach materials, control textures and sky. Changes to road data or art are optional and independent of APK builds.

The Compatibility renderer targets GLES 3. Android stretches a landscape viewport to the display, preserving aspect ratio. The game scales only the 3D scene within that viewport. The dimensions below are upper limits, with the actual width and height depending on aspect ratio and display size.

| Mode | 3D limit | Frame cap | Traffic cap | Effects |
| --- | --- | --- | --- | --- |
| Low | 1200 × 675 | 30 | 19 | Contact shadows, less frequent mirror updates, no planar or grading pass |
| Medium (default) | 1480 × 833 | 30 | 23 | FXAA, 34 m sun shadows, 320 px wet reflections at up to 11 updates/s |
| High | 1800 × 1013 | 60 | 32 | FXAA, 2× MSAA, 54 m sun shadows, one shadowed local lamp, 480 px wet reflections at up to 20 updates/s |

The Pixel 3 XL profile limits Medium to 1200 × 675, disables dynamic sun shadows there and reduces wet reflections to 224 px at up to seven updates per second. A memory warning can reduce the cap to 1056 × 594. There is one additional reserved police vehicle. Frame caps are targets. High increases GPU load and the most demanding combinations include rain, interior mirrors and shadowed lights.

The stream reuses five section containers for the current 200 m section, one behind and up to three ahead. Each departing section releases its mesh buffers. Distant sections are generated incrementally on the main thread with at most one material batch uploaded per physics tick. Startup, jumps and immediate neighbours can load synchronously. The route metadata stays resident. A pool holds 32 vehicles and 24 pedestrian models. Mirrors allocate only on first use in the cab. Performance depends on the device. Check sustained frame time, RAM, Android document picking, touch and sensor orientation on target hardware before publishing.

## Credits

The user provided two Astra pack versions as visual references for scenery and vehicle modelling. Four user-supplied material files ship with the game, named `building-facade-1.png`, `shopfront-row.png`, `metro-concrete.png` and `bus-seat-fabric-red.png`. Reference photos are excluded. Confirm distribution rights for these materials before public release.

Map data © OpenStreetMap contributors, available under ODbL 1.0. See [OpenStreetMap copyright](https://www.openstreetmap.org/copyright). The Bengali font uses the SIL Open Font License and Open Sans uses Apache 2.0. Their notices are bundled in `game/art`. Godot is distributed under the [MIT license](https://godotengine.org/license/). The city operators are fictional. The intercity service uses independently drawn designs inspired by named operators.
