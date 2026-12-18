// Regression checks for the progs_dump entity fixes: vials, shards, crate
// drops, func_laser, trigger_heal, Overload resets, pause freezing and
// optional assets. Runs inside a dedicated server during worldspawn.
float pi_checks;
float pi_count;

void(float ok, string what) pi_check =
{
    if (!ok)
        error(strcat("PROGS ISSUES TEST FAILED: ", what));
    pi_checks++;
};

// Bot clients: pickups stuffcmd their toucher, which needs a connected
// client with a message buffer, not just a client slot.
entity() pi_client =
{
    local entity e;
    e = spawnclient();
    if (e == world)
        error("PROGS ISSUES TEST FAILED: no free client slot for a bot");
    return e;
};

void(entity p) pi_reset_player =
{
    p.classname = "player";
    p.netname = "tester";
    p.health = 100;
    p.max_health = 100;
    p.takedamage = DAMAGE_AIM;
    p.items = 0;
    p.armorvalue = 0;
    p.armortype = 0;
    p.style = CLANRING_CONNECTED;
    p.movetype = MOVETYPE_WALK;
    p.solid = SOLID_SLIDEBOX;
    p.flags = FL_CLIENT;
    p.next_team = world;
    p.leavemealone = 0;
    p.heal_timer = 0;
    p.laser_finished = 0;
    p.deadflag = DEAD_NO;
    p.rotthink = 0;
    p.player_flag = 0;
    p.invincible_finished = 0;
    p.stats_item_mega = 0;
    p.stats_item_health = 0;
};

void(entity e, entity toucher) pi_touch =
{
    local entity oldself, oldother;
    oldself = self; oldother = other;
    self = e; other = toucher;
    self.touch();
    self = oldself; other = oldother;
};

void(entity e) pi_think_regen =
{
    local entity oldself;
    oldself = self; self = e;
    SUB_regen();
    self = oldself;
};

void() pi_count_item =
{
    if ((self.classname == "item_health_vial") || (self.classname == "item_armor_shard"))
        pi_count++;
};

// Spawn a map entity through its spawn function, floating so droptofloor
// cannot remove it on the stripped test map.
entity(string cls, void() spawnfunc, float flags) pi_spawn_item =
{
    local entity e, oldself;
    e = spawn();
    e.classname = cls;
    e.spawnflags = flags | ITEM_SUSPENDED;
    e.origin = '0 0 64';
    oldself = self; self = e;
    spawnfunc();
    if (!wasfreed(e) && e.think == PlaceItem)
        PlaceItem();
    self = oldself;
    return e;
};

entity(string cls, void() spawnfunc) pi_spawn =
{
    local entity e, oldself;
    e = spawn();
    e.classname = cls;
    oldself = self; self = e;
    spawnfunc();
    self = oldself;
    return e;
};

void() worldspawn =
{
    local entity a, b, v, m, s, team, crate, d, l, l2, h, lt, w, ps, sp, r, du, du2, btn, tm, e, oldself;
    local float t0, old_next, usable;

    pi_original_worldspawn();
    t0 = time;
    deathmatch = 3;
    teamplay = 0;
    clanring_playmode = 0;
    clanring_state = 0;

    a = pi_client();
    b = pi_client();
    pi_reset_player(a);
    pi_reset_player(b);

    // ---------------------------------------------------------------- vials
    v = pi_spawn_item("item_health_vial", item_health_vial, 0);
    pi_check(v.healtype == H_VIAL, "placed vial not H_VIAL");
    pi_check(v.mdl != "", "placed vial has no model to restore");
    pi_touch(v, a);
    pi_check(a.health == 105, "vial did not overheal by 5");
    pi_check(a.items & IT_SUPERHEALTH, "vial overheal does not decay");
    pi_check(a.rotthink == t0 + 1, "vial decay delayed like Mega");
    pi_check(a.stats_item_mega == 0, "vial counted as Mega");
    pi_check(a.stats_item_health == 0, "vial counted as a health box");
    pi_check(find(world, classname, "health_rot") == world, "vial spawned a Mega rot watcher");
    pi_check(v.nextthink == t0 + 20 && v.think == SUB_regen, "vial not on the 20 s DMM3 cycle");
    pi_check(v.model == "", "taken vial still visible");
    pi_think_regen(v);
    pi_check(v.model == v.mdl && v.solid == SOLID_TRIGGER, "vial respawned invisible or untouchable");

    // Holding Mega decay: the vial adds health but keeps the running clock.
    a.health = 180;
    a.items = IT_SUPERHEALTH;
    a.rotthink = t0 + 3;
    pi_touch(v, a);
    pi_check(a.health == 185, "vial did not stack on Mega");
    pi_check(a.rotthink == t0 + 3, "vial reset an active Mega decay");
    pi_think_regen(v);

    a.health = 250;
    pi_touch(v, a);
    pi_check(a.health == 250 && v.solid == SOLID_TRIGGER, "vial taken at 250");

    // Mega: team counter only counts taken Megas.
    m = pi_spawn_item("item_health", item_health, H_MEGA);
    team = spawn();
    pi_reset_player(a);
    a.next_team = team;
    a.health = 250;
    pi_touch(m, a);
    pi_check(team.pos1_z == 0, "refused Mega counted for the team");
    a.health = 100;
    pi_touch(m, a);
    pi_check(team.pos1_z == 1 && a.stats_item_mega == 1, "taken Mega not counted");
    e = find(world, classname, "health_rot");
    while (e)
    {
        remove(e);
        e = find(world, classname, "health_rot");
    }

    // --------------------------------------------------------------- shards
    pi_reset_player(a);
    s = pi_spawn_item("item_armor_shard", item_armor_shard, 0);
    pi_check(s.mdl != "", "placed shard has no model to restore");
    pi_check(ffa_item_alpha_applies(s), "shard not eligible for ghosting");
    clanring_playmode = CLANRING_MATCH_MODE;
    pi_touch(s, a);
    pi_check(a.armorvalue == 0, "shard taken in match prewar");
    clanring_playmode = 0;
    pi_touch(s, a);
    pi_check(a.armorvalue == 5, "shard not taken");
    pi_check(s.nextthink == t0 + 20 && s.think == SUB_regen, "shard does not respawn in DMM3");
    pi_check(s.model == "" && s.solid == SOLID_NOT, "taken shard still visible or solid");
    pi_think_regen(s);
    pi_check(s.model == s.mdl && s.solid == SOLID_TRIGGER, "shard respawned invisible");

    deathmatch = 2;
    s.nextthink = 0;
    pi_touch(s, a);
    pi_check(s.nextthink == 0, "shard respawns in DMM2");
    pi_think_regen(s);
    deathmatch = 3;

    pi_count = 0;
    utils_do_items(pi_count_item);
    pi_check(pi_count == 2, "utils_do_items skips vials or shards");

    // ---------------------------------------------------------- crate drops
    crate = spawn();
    crate.classname = "func_breakable";
    crate.origin = '0 0 128';
    precache_drop_items(3);
    precache_drop_items(4);
    crate.drop_item = 3;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(!wasfreed(crate), "DropStuff removed the crate");
    d = find(world, classname, "item_drop_vial");
    pi_check(d != world, "no dropped vial");
    pi_check(d.model != "", "dropped vial invisible");
    pi_check(d.think == SUB_Remove && d.nextthink == t0 + DROPPED_ITEM_LIFETIME, "dropped vial never expires");
    pi_reset_player(a);
    a.health = 50;
    clanring_playmode = CLANRING_MATCH_MODE;
    pi_touch(d, a);
    pi_check(a.health == 50 && !wasfreed(d), "dropped vial taken in prewar");
    clanring_playmode = 0;
    pi_touch(d, a);
    pi_check(a.health == 55, "dropped vial did not heal");
    pi_check(wasfreed(d), "dropped vial not consumed");

    crate.drop_item = 4;
    oldself = self; self = crate; DropStuff(); self = oldself;
    d = find(world, classname, "item_drop_shard");
    pi_check(d != world && d.nextthink == t0 + DROPPED_ITEM_LIFETIME, "dropped shard missing or never expires");
    pi_touch(d, a);
    pi_check(a.armorvalue == 5 && wasfreed(d), "dropped shard not taken once");

    crate.drop_item = 5;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(find(world, classname, "item_drop_vial") != world, "drop_item 5 gave no vial");
    pi_check(find(world, classname, "item_drop_shard") != world, "drop_item 5 gave no shard");
    utils_do_dropped_items(SUB_Remove);
    pi_check(find(world, classname, "item_drop_vial") == world, "reset left a dropped vial");
    pi_check(find(world, classname, "item_drop_shard") == world, "reset left a dropped shard");

    clanring_playmode = CLANRING_CA_MODE;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(!wasfreed(crate), "CA drop removed the crate");
    pi_check(find(world, classname, "item_drop_vial") == world, "vial dropped in CA");
    clanring_playmode = CLANRING_DMM4_MODE;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(find(world, classname, "item_drop_vial") == world, "vial dropped in DMM4");
    clanring_playmode = CLANRING_AIRSHOT_MODE;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(find(world, classname, "item_drop_shard") == world, "shard dropped in Airshot");
    clanring_playmode = 0;

    // Keys: precached at load, so dropping them mid-game cannot error.
    world.worldtype = WORLDTYPE_BASE;
    precache_drop_items(1);
    precache_drop_items(2);
    crate.drop_item = 1;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(find(world, model, "progs/b_s_key.mdl") != world, "silver key not dropped");
    crate.drop_item = 2;
    oldself = self; self = crate; DropStuff(); self = oldself;
    pi_check(find(world, model, "progs/b_g_key.mdl") != world, "gold key not dropped");
    world.worldtype = 0;

    // ---------------------------------------------------------------- laser
    pi_reset_player(a);
    pi_reset_player(b);
    l = spawn();
    l.classname = "func_laser";
    l.targetname = "pi_laser";
    l.dmg = 10;
    oldself = self; self = l; func_laser(); self = oldself;
    pi_touch(l, a);
    pi_check(a.health == 90, "laser did not hurt the first player");
    pi_touch(l, b);
    pi_check(b.health == 90, "first player's hit shielded the second player");
    pi_touch(l, a);
    pi_check(a.health == 90, "laser ignored the per-player cooldown");

    b.laser_finished = 0;
    clanring_state = CLANRING_MATCH_PAUSED;
    pi_touch(l, b);
    pi_check(b.health == 90 && b.laser_finished == 0, "laser acted while paused");
    clanring_state = 0;
    clanring_playmode = CLANRING_MATCH_MODE;
    pi_touch(l, b);
    pi_check(b.health == 90 && b.laser_finished == 0, "laser acted in prewar");
    clanring_playmode = 0;
    b.leavemealone = 1;
    pi_touch(l, b);
    pi_check(b.health == 90 && b.laser_finished == 0, "laser hit a leave-me-alone player");
    b.leavemealone = 0;

    activator = a;
    oldself = self; self = l; func_laser_use(); self = oldself;
    pi_check(l.origin == '0 0 9000' && (l.spawnflags & START_OFF), "laser did not switch off");
    oldself = self; self = l; self.match_reset_entity(); self = oldself;
    pi_check(l.origin == '0 0 0' && !(l.spawnflags & START_OFF), "laser reset did not restore on");
    oldself = self; self = l; self.match_reset_entity(); self = oldself;
    pi_check(l.origin == '0 0 0' && !(l.spawnflags & START_OFF), "reset of an untouched laser changed it");

    l2 = spawn();
    l2.classname = "func_laser";
    l2.spawnflags = START_OFF;
    oldself = self; self = l2; func_laser(); func_laser_use(); self = oldself;
    pi_check(l2.origin == '0 0 0', "START_OFF laser did not switch on");
    oldself = self; self = l2; self.match_reset_entity(); self = oldself;
    pi_check(l2.origin == '0 0 9000' && (l2.spawnflags & START_OFF), "START_OFF laser reset left it on");

    // ---------------------------------------------------------- heal field
    h = pi_spawn("trigger_heal", trigger_heal);
    pi_reset_player(a);
    a.health = 50;
    pi_touch(h, a);
    pi_check(a.health == 55 && a.heal_timer == t0 + 1, "trigger_heal did not heal");
    a.heal_timer = 0;
    clanring_state = CLANRING_MATCH_PAUSED;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed while paused");
    clanring_state = 0;
    clanring_playmode = CLANRING_MATCH_MODE;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed in prewar");
    clanring_playmode = CLANRING_CA_MODE;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed in CA");
    clanring_playmode = CLANRING_DMM4_MODE;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed in DMM4");
    clanring_playmode = CLANRING_AIRSHOT_MODE;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed in Airshot");
    clanring_playmode = 0;
    a.health = -20;
    a.takedamage = DAMAGE_YES;
    pi_touch(h, a);
    pi_check(a.heal_timer == 0 && a.health == -20, "trigger_heal worked on a corpse");
    a.health = 55;
    a.takedamage = DAMAGE_AIM;
    a.leavemealone = 1;
    pi_touch(h, a);
    pi_check(a.health == 55, "trigger_heal healed a leave-me-alone player");
    a.leavemealone = 0;

    // ------------------------------------------------------ Overload reset
    registercvar("cr_match_reset_map_entities", "1");
    cvar_set("cr_match_reset_map_entities", "1");

    lt = spawn();
    lt.classname = "light";
    lt.targetname = "pi_lamp";
    lt.style = 40;
    oldself = self; self = lt; light(); light_use(); self = oldself;
    pi_check(lt.spawnflags & START_OFF, "lamp did not switch off");

    w = pi_spawn("func_togglevisiblewall", func_togglevisiblewall);
    pi_check(w.state == 1, "toggle wall not visible at spawn");
    oldself = self; self = w; func_togglevisiblewall_use(); self = oldself;
    pi_check(w.state == 0, "toggle wall did not hide");

    ps = spawn();
    ps.classname = "play_sound_triggered";
    ps.noise = "misc/null.wav";
    ps.spawnflags = 1;
    oldself = self; self = ps; play_sound_triggered(); play_sound_use(); self = oldself;
    pi_check(ps.state == 1, "toggled sound did not start");

    // A player-fired relay chain: laser off now, back on after 6 s.
    r = spawn();
    r.classname = "trigger_relay";
    r.delay = 6;
    r.target = "pi_laser";
    activator = a;
    oldself = self; self = r; SUB_UseTargets(); self = oldself;
    du = find(world, classname, "DelayedUse");
    pi_check(du != world && du.match_reset_entity == SUB_Remove, "player-fired delayed use not resettable");
    activator = a;
    oldself = self; self = l; func_laser_use(); self = oldself;
    pi_check(l.spawnflags & START_OFF, "laser not off mid-sequence");

    match_reset_map_entities();
    pi_check(wasfreed(du), "match start kept the stale delayed use");
    pi_check(l.origin == '0 0 0' && !(l.spawnflags & START_OFF), "match start left the laser off");
    pi_check(!(lt.spawnflags & START_OFF) && lt.count == 12, "match start left the lamp off");
    pi_check(w.state == 1, "match start left the toggle wall hidden");
    pi_check(ps.state == 0, "match start left the toggled sound on");

    // ---------------------------------------------------------------- pause
    oldself = self; self = r; SUB_UseTargets(); self = oldself;
    du2 = find(world, classname, "DelayedUse");
    btn = spawn();
    btn.classname = "button";
    btn.nextthink = t0 + 24;
    tm = pi_spawn("trigger_multiple", trigger_multiple);
    tm.nextthink = t0 + 24;	// mid-lockout, as after multi_trigger with wait 24
    DropShard('0 0 128', 5);
    d = find(world, classname, "item_drop_shard");
    v.nextthink = t0 + 20;
    s.nextthink = t0 + 20;
    a.heal_timer = t0 + 1;
    a.laser_finished = t0 + 0.3;
    old_next = du2.nextthink;

    clanring_playmode = CLANRING_MATCH_MODE;
    clanring_state = CLANRING_MATCH_STARTED;
    clanring_match_timer = spawn();
    match_pause();
    pi_check(clanring_state & CLANRING_MATCH_PAUSED, "match did not pause");
    pi_check(du2.nextthink >= 1000000, "pause did not freeze the delayed use");
    pi_check(btn.nextthink >= 1000000, "pause did not freeze the button lockout");
    pi_check(tm.nextthink >= 1000000, "pause did not freeze the trigger_multiple lockout");
    pi_check(d.nextthink >= 1000000, "pause did not freeze the dropped shard");
    pi_check(v.nextthink >= 1000000 && s.nextthink >= 1000000, "pause did not freeze vial or shard respawn");

    clanring_match_pause_time = time - 30;   // as if paused for 30 s
    match_unpause();
    pi_check(du2.nextthink == old_next + 30, "unpause did not shift the delayed use");
    pi_check(btn.nextthink == t0 + 54, "unpause did not shift the button lockout");
    pi_check(tm.nextthink == t0 + 54, "unpause did not shift the trigger_multiple lockout");
    pi_check(d.nextthink == t0 + DROPPED_ITEM_LIFETIME + 30, "unpause did not shift the dropped shard");
    pi_check(v.nextthink == t0 + 50 && s.nextthink == t0 + 50, "unpause did not shift vial or shard respawn");
    pi_check(a.heal_timer == t0 + 31, "unpause did not shift the heal cooldown");
    pi_check(a.laser_finished == t0 + 30.3, "unpause did not shift the laser cooldown");
    clanring_playmode = 0;
    clanring_state = 0;

    // --------------------------------------------------------------- assets
    pi_check(clanring_can_probe_assets(), "engine cannot probe assets");
    pi_check(clanring_asset_usable("progs/player.mdl"), "stock model not found");
    pi_check(clanring_asset_usable("items/r_item1.wav"), "stock sound not found");
    pi_check(clanring_asset_usable("progs/s_null.spr"), "installed loose sprite not found");
    pi_check(!clanring_asset_usable("progs/spark.mdl"), "missing model reported as installed");
    pi_check(!clanring_asset_usable("break/metal2.wav"), "missing sound reported as installed");
    pi_check(clanring_vial_model() == "maps/b_bh10.bsp", "vial model does not fall back");
    pi_check(clanring_shard_model() == "progs/armor.mdl", "shard model does not fall back");
    pi_check(clanring_shard_sound() == "", "missing shard sound still used");

    e = pi_spawn("play_mflash", play_mflash);
    pi_check(!wasfreed(e), "effect entity dropped though its sprite is installed");
    sp = pi_spawn("misc_sparks", misc_sparks);
    pi_check(wasfreed(sp), "sparks kept without spark.mdl");
    usable = clanring_asset_usable("progs/h_hellkn.mdl");
    e = pi_spawn("gib_head_hell_knight", gib_head_hell_knight);
    pi_check(wasfreed(e) == !usable, "head gib ignored whether its model exists");
    e = spawn();
    e.classname = "func_breakable";
    oldself = self; self = e; func_breakable(); self = oldself;
    pi_check(e.mdl_debris == "", "breakable kept missing debris model");
    pi_check(e.noise1 == "", "breakable kept missing break sound");
    oldself = self; self = e; make_breakable_debris(); self = oldself;

    cvar_set("sv_pak0_only", "1");
    clanring_refresh_pak0_only();
    pi_check(!clanring_asset_usable("progs/s_null.spr"), "pak0-only accepted a progs_dump sprite");

    // pak0 detection: stock files are found inside id1/pak0.pak even though
    // QSS-M's whichpack only names the gamedir.
    pi_check(clanring_asset_is_pak0("maps/b_bh10.bsp"), "pak0 bsp not detected");
    pi_check(clanring_asset_is_pak0("progs/player.mdl"), "pak0 model not detected");
    pi_check(clanring_asset_is_pak0("items/r_item1.wav"), "pak0 sound not detected");
    pi_check(!clanring_asset_is_pak0("progs/pi_loose.spr"), "loose mod file taken for pak0");
    pi_check(!clanring_asset_is_pak0("progs/not_installed.mdl"), "missing file taken for pak0");
    if (whichpack("maps/e2m1.bsp") != "")
        pi_check(!clanring_asset_is_pak0("maps/e2m1.bsp"), "pak1 map taken for pak0");
    pi_check(clanring_compat_model_path("progs/armor.mdl", "") == "progs/armor.mdl", "pak0-only dropped a stock model");
    pi_check(clanring_compat_model_path("progs/h_mdls/pd_vial.mdl", "maps/b_bh10.bsp") == "maps/b_bh10.bsp", "pak0-only skipped the stock fallback");
    pi_check(clanring_compat_sound_path("items/r_item1.wav", "") == "items/r_item1.wav", "pak0-only dropped a stock sound");
    pi_check(clanring_compat_sound_path("misc/basekey.wav", "misc/medkey.wav") == "misc/medkey.wav", "pak0-only skipped the stock sound fallback");
    e = pi_spawn("play_dimlight", play_dimlight);
    pi_check(wasfreed(e), "pak0-only kept an effect entity");
    pi_check(clanring_vial_model() == "maps/b_bh10.bsp", "pak0-only vial model is not the stock box");
    pi_check(clanring_shard_model() == "progs/armor.mdl", "pak0-only shard model is not stock armor");
    e = pi_spawn_item("item_health_vial", item_health_vial, 0);
    pi_check(!wasfreed(e) && e.model == "maps/b_bh10.bsp", "pak0-only vial did not spawn with the stock box");
    e = pi_spawn_item("item_armor_shard", item_armor_shard, 0);
    pi_check(!wasfreed(e) && e.model == "progs/armor.mdl", "pak0-only shard did not spawn with stock armor");
    cvar_set("sv_pak0_only", "0");
    clanring_refresh_pak0_only();

    print(sprintf("PROGS ISSUES TEST PASSED: %g checks\n", pi_checks));
    localcmd("quit\n");
};
