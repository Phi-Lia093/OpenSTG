# game/ — a close reading

The eight pairs of files that make the run: the player, the enemies, the bullets, the items, the effects,
the stage, the bombs and the manager that holds the score. About eleven thousand lines.

This is a reading, not a plan. What is recorded here is what each file does, what it exposes, what it
owns, and what is wrong or misplaced — the evidence the abstraction work will be planned from.

Read with `tools/src_inventory.py`, which prints the declared types and the reverse includes; the
function lists below come from the sources themselves.

---

## GameManager.hpp / GameManager.cpp — 204 + 1008 lines

**Role.** The run: score, lives, bombs, power, cherry, rank, difficulty, the stage number, the flags for
pause and time stop, and the persisted clear records.

**Interface.** `g_GameManager`, `RegisterChain`/`CutChain`, `AddedCallback`/`DeletedCallback`,
`OnUpdate`/`OnDraw`, plus a long list of small mutators: `AddLivesRemaining`, `AddBombsRemaining`,
`AddCurrentPower`, `AddCherry`, `IncreaseCherry`, `IncreaseCherryMax`, `IncreaseSubrank`,
`DecreaseSubrank`, `ExtendFromPoints`, `Pause`, `IsInBounds`, `HasUnlockedPhantasm*`,
`HasReachedMaxClears*`.

**State.** `ZunGlobals *globals` (the persisted run state), `GameConfiguration *defaultCfg`,
`catk[SPELLCARD_COUNT]`, `catkAgain[]`, `clrd[SHOT_COUNT]`, `pscr[6][6][4]`, `plst`,
`difficulty`/`difficultyMask`, `character`/`shotType`/`shotTypeAndCharacter`, `isTimeStopped`,
`isPaused`.

**Problems.**

1. **Another class's method is implemented here.** `GameManager.cpp` defines
   `ZunResult ResultScreen::ParseScores()`. A results-screen method living in the game manager's
   translation unit is the kind of thing that makes the dependency graph unreadable.
2. **Two jobs.** The run's mutable state (score, lives, cherry, rank) and the persisted records
   (`catk`, `clrd`, `pscr`, `plst`, unlock predicates) are one class. The unlock predicates alone are a
   policy on save data.
3. `AddCurrentPower` is defined in `ItemManager.cpp`, not here.
4. `ZunGlobals` is reached through a raw pointer that is deleted and re-created across callbacks; every
   access is `this->globals->…` with no guard.
5. Difficulty is both a value and a mask (`difficultyMask = 1 << difficulty`) computed in two places.

---

## Player.cpp / Player.hpp — 2516 + 438 lines

**Role.** The player: movement, focus, shots, options, bombs, death and respawn, the border, collision
with bullets, items and the item box, graze, and the player's own UI elements.

**Interface.** `g_Player`, `RegisterChain`, `OnUpdate`/`OnDrawHighPrio`,
`HandlePlayerInputs`, `UpdateState`, `UpdateShots`, `SpawnBullets`, `DrawBullets`,
`UpdateBombProjectiles`, `UpdateBorderAndBombState`, `ActivateBorder`/`BreakBorder`/
`BreakBorderNaturally`, `Die`/`Respawn`/`UpdateDeath`, and the collision entry points
`CalcDamageToEnemy`, `CalcKillboxCollision`, `CheckGraze`, `CalcItemBoxCollision`,
`CalcBombCollision`, `RebuildBombBoxCache`, `ScoreGraze`.

**Delegated shot behaviour.** `ShtData` is a set of per-shot-type behaviours:
`UpdateHomingBullet`, `UpdateHomingBulletFocused`, `UpdateUpwardAcceleratingBullet`,
`UpdateOrbLaser`, `UpdatePlayerLaser`, `DrawBulletWithTrail`, `OnMissileHit`, `SpawnHitParticles` —
reached through a table of function pointers.

**State.** `playerSprite`, `optionsSprite[3]`, position/velocity, cached hitbox and graze rectangles,
`bombInfo` (with per-bomb `subInfo[i]`), `playerState`, `borderState`, timers.

**Problems.**

1. **At least four jobs in one file**: the state machine (`UpdateState`, `Die`, `Respawn`), the shot
   system (`SpawnBullets`, `UpdateShots`, `ShtData::*`), the border (three functions and its own state),
   and collision (seven `Calc*`/`Check*` functions). The border alone is a state machine with its own
   rules and could be its own file.
2. **The bomb box cache** (`RebuildBombBoxCache`, `CachedBombClearBox`) exists because bomb collision is
   too slow otherwise; the cache is in the player but the bombs are in `BombData`.
3. **Player UI in the player**: `UpdateUI` and the option sprites are drawing, not gameplay.
4. `Player.hpp` includes `AnmVm.hpp` and declares inline helpers that reach into `g_GameManager`
   (`ArcadeRegionTopLeftPos`), so the header is not a clean boundary.

---

## EnemyManager.cpp / EnemyManager.hpp — 1539 + 352 lines

**Role.** Enemies: the pool, spawning, the per-frame update loop, per-enemy motion modes, trails, death
and despawn, the life and timer callbacks, and the ECL context each enemy carries.

**Interface.** `g_EnemyManager`, `RegisterChain`/`CutChain`, `AddedCallback`/`DeletedCallback*`,
`OnUpdate`, `OnDraw1`/`OnDraw2`/`ActualOnDraw`, `SpawnEnemy`/`SpawnEnemyRel`(called from ECL),
`RemoveAllEnemies`, `HasActiveBoss`; per enemy `Move`, `Despawn`, `ClampPos`,
`CheckBulletPlayerCollision`, `HandleLifeCallback`, `HandleTimerCallback`, `UpdateEffects`,
`ResetEffectArray`; `EnemyManager::RunEclTimeline`.

**State per enemy.** `primaryVm`, `vms[2]`, `currentContext`, `savedContextStack[ENEMY_STACK_SIZE+1]`,
`stackDepth`, `interrupts[32]`, `runInterrupt`, `deathCallbackSub`, position/velocity/angle/orbit
state, hitbox/graze, movement mode and bounds, `isBoss`, `bossId`, `isProjectile`, `canDie`,
`shootInterval`, bullet properties, trail history, effect handles.

**Problems.**

1. **The update loop is here, and it knows too much.** It calls `EclManager::RunEcl`, advances the
   enemy's interpolators through `EclManager::UpdateFrame`, applies movement bounds, handles out-of-bounds
   despawn, per-frame routines, trails, collision, drawing and two callbacks — 150 lines of loop.
2. **The ECL context is defined here** but its meaning belongs to `script/`: `EnemyEclContext`,
   `EnemyMoveMode`, and the register arrays are in `EnemyManager.hpp`, which is why `script/` includes
   `game/`.
3. **Two callbacks with different semantics**: `HandleLifeCallback` and `HandleTimerCallback` both can
   enter a subroutine and both can reset state; the flag dance (`timerCallbackSub = deathCallbackSub`,
   `stackDepth = 0`) is easy to get wrong — it already was, twice, in this project's history.
4. `RunEclTimeline` is a second, older scripting path (timelines) that the rest of the game barely uses;
   it should be confirmed dead or documented.
5. Drawing is split into `OnDraw1`, `OnDraw2` and `ActualOnDraw` with a `first`/`last` range; the split
   exists for z-ordering but reads as duplication.

---

## BulletManager.cpp / BulletManager.hpp — 1621 + 277 lines

**Role.** Every enemy bullet and laser: the pools, the spawn patterns, per-bullet command scripts,
motion updates, collision with the player, and drawing.

**Interface.** `g_BulletManager`, `RegisterChain(etamaAnmPath)`, `OnUpdate`/`OnDraw`,
`SpawnBulletPattern`, `SpawnLaserPattern`, `SpawnSingleBullet`, `RemoveAllBullets`,
`DespawnBullets(maxScore, turnIntoItem)`, `RemoveBulletsInRadius`, `StopBulletMovement`;
per bullet `RunCommands`, `AddCommand`, and the specialised updates
(`UpdateBulletBurstSpeed`, `UpdateBulletTargetVelocity`, `UpdateBulletTargetAngle`,
`UpdateBulletDirChangeAndResume`, `UpdateBulletDirChangeAbsoluteAndResume`,
`UpdateBulletDirChangeAimAtPlayer`, `UpdateBulletBounce`); per shooter
`EnemyBulletShooter::AddCommand`, `AddSpawnDelayCommand`.

**State.** `BulletState` per bullet, `LaserState` per laser, `BulletCommand` per command,
`BulletTypeInfo`/`BulletTypeSprites` (the etama table), the shooter properties used by ECL.

**Problems.**

1. **The file reports `SpawnBulletPattern` twice with the same visible signature.** Either two overloads
   differing somewhere not shown, or a duplicate definition. Verify before touching.
2. **A command interpreter inside a bullet manager**: `BulletCommand` is a small script (`flag`, `type`,
   `duration`) executed per frame by `RunCommands`, with a table of "update" functions reached by index.
   That is a fourth byte-code-ish mechanism in the project.
3. **Pools, patterns, motion and drawing in one file** (1621 lines). The pattern code is ECL-shaped and
   the motion code is per-bullet state.
4. Lasers live in the same file as bullets although they have their own state machine
   (`LaserState`) and their own spawn paths.
5. `BulletManager.hpp` defines `BulletCommand`, `EnemyBulletShooter` and `EnemyLaserShooter` — the
   shooter types are ECL-facing and would belong with the ECL data, not with the bullet pool.

---

## ItemManager.cpp / ItemManager.hpp — 642 + 72 lines

**Role.** Items: falling, the point-item line, collection, and their lifetime.

**Interface.** `g_ItemManager`, `SpawnItem` (twice), `OnUpdate`, `OnDraw`, `RemoveAllItems`,
`DespawnAllItems`, `ActivateAllItems`.

**Problems.**

1. `GameManager::AddCurrentPower` is defined in this file. Misplaced.
2. `SpawnItem` appears twice in the function list; confirm overload versus duplicate.
3. The item's state machine (`ItemType`, `ItemState`) is in the header but the transitions are inline in
   `OnUpdate`.

---

## EffectManager.cpp / EffectManager.hpp — 971 + 92 lines

**Role.** Particles and effects: a pool of `Effect`s, each with an init function and an update function,
spawned by id from gameplay and from ECL.

**Interface.** `g_EffectManager`, `RegisterChain`, `OnUpdate`/`OnDraw`,
`SpawnEffect(id, pos, numParticles, color)`, `ShiftEffectsAfterCameraTeleport`,
`ModifyEffect1eAcceleration`.

**Structure.** A table of `EffectTypeInfo` pairs: `InitDeceleratingBurst`, `Init2dEffect`,
`InitRandomDir`, `InitRandomDirWithSpeed`, `InitWeatherForward/Vortex/Backward/Slow/Falling`, and
updates `UpdatePhysics`, `UpdateOrbitEffect`, `UpdateGather60Frames`, `UpdateGather240Frames`,
`UpdateAttachToPlayer`, `UpdateAttachToCamera`, `UpdateBurst30Frames`, `UpdateBurstEaseOut30Frames`,
`UpdateWeatherPhysics`, `UpdateNoOp`.

**Problems.**

1. **A third function-pointer script system** (after `SET_EX_INS` and bullet commands): an effect is an
   `(init, update)` pair with a private state blob.
2. `InitDeceleratingBurstFast` and `InitDeceleratingBurst` are near-duplicates; the "30 frame" and
   "240 frame" variants likewise.
3. `SpawnEffect` appears twice; the two camera-related helpers (`ShiftEffectsAfterCameraTeleport`,
   `ModifyEffect1eAcceleration`) are special cases reaching into the pool from outside.
4. Drawing (`DrawLayer1Effects`, `OnDraw`) is in the same file as the physics.

---

## Stage.cpp / Stage.hpp — 1162 + 208 lines

**Role.** The stage itself: the background, the camera, the `.std` object format and its opcodes, and
the stage's scripted flow (spell card transitions, the stage-end sequence).

**Interface.** `g_Stage`, `RegisterChain(stage)`, `AddedCallback`/`DeletedCallback`,
`OnUpdate`, `OnDrawHighPrio`/`OnDrawLowPrio`, `LoadStageData(stdPath)`, `UpdateObjects`,
`RenderObjects(zLevel)`, `UpdateCamera`, `SetupCameraStageBackground`, `SmoothBlendColor`.

**Types.** `StdOpcode`, `StdRawHeader`, `StdRawQuadBasic`, `StdRawObject`, `StdRawInstance`,
`SpellcardState`, `StageAnms`, `StageEaseMode`.

**Problems.**

1. **A third byte-code interpreter** (`.std`), with its own opcode enum and its own instruction layout,
   sharing nothing with the ECL and ANM readers even though all three parse fixed-size instructions with
   register-like arguments.
2. **Two jobs**: the stage's presentation (background, camera, `.std` objects) and the stage's flow
   (spell card state, stage end). The flow part talks to `Supervisor` and to enemies.
3. `SpellcardState` is stage data that the boss's ECL also drives through callbacks; the ownership is
   unclear from the header.
4. `RenderObjects(zLevel)` is called per layer, so the object list is walked several times per frame.

---

## BombData.cpp / BombData.hpp — 1601 + 37 lines

**Role.** The bombs, one script per character and per focus state: Reimu A/B, Marisa A/B, Sakuya A/B,
each in normal and focused form, plus drawing and shared helpers.

**Interface.** `BombData` — a table of function pairs `Calc`/`Draw` per bomb, plus
`DarkenViewport`, `SpawnBombInvulnEffect`, `ComputeBombCherryDrain`,
`BombREimuACalc*`… `BombSakuyaBDrawFocus*` (24 functions).

**Problems.**

1. **Twenty-four functions with the same shape** — `void BombData::BombXCalc(Player*)` and
   `…Draw(Player*)` — differing only in the pattern. This is the clearest case in the tree of data
   expressed as functions.
2. The bombs mutate the player (`player->bombInfo`, `player->pos`) through a `Player*` rather than through
   an interface, so BombData depends on the player's internals.
3. `BombData.hpp` is 37 lines: the struct is nearly all function pointers, so the file's shape is the
   table, not the type.

---

## Cross-file findings

1. **Four script mechanisms.** ECL (in `script/`), ANM (in `script/`), `.std` objects (`Stage.cpp`),
   bullet commands (`BulletManager.cpp`), and effect init/update pairs (`EffectManager.cpp`) — five if
   the effect table is counted. Each has its own table of functions, its own instruction layout, and no
   shared code. A single "table of step functions" abstraction would cover at least three of them.

2. **Three misplaced definitions**, all evidence that the files are not the units they claim to be:
   - `ResultScreen::ParseScores` in `GameManager.cpp`
   - `GameManager::AddCurrentPower` in `ItemManager.cpp`
   - `EnemyEclContext` in `EnemyManager.hpp`

3. **`game/` owns ECL's data model.** `EnemyEclContext`, `EnemyMoveMode`, `EnemyBulletShooter`,
   `EnemyLaserShooter` and `EclTimeline` are shaped by what ECL needs, and they live in `game/`.
   Either ECL's data belongs in `script/`, or `game/` owns the scripting model and `script/` is only the
   runner.

4. **A headless build variant still in the sources.**
   `BulletManager::SpawnBulletPattern`, `ItemManager::SpawnItem` and `EffectManager::SpawnEffect` each
   appear twice because each is guarded by `#if defined(TH07_HEADLESS)` with a stub for the other branch.
   Three stubs, one build flag, and no headless target in the build any more: dead conditional code that
   reads as duplicate definitions to every tool that looks at the file.

5. **The update loop knows every system.** `EnemyManager::OnUpdate` calls into ECL, animation,
   effects, bullets, the player, the stage and the GUI. It is the natural place to introduce an
   interface — "an enemy's frame" — if the loop is ever to be read.
