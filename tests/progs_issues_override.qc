// Regression checks for the progs_dump entity fixes: vials, shards, crate
// drops, func_laser, trigger_heal, Overload resets, pause freezing, match and
// round resets of map devices, and optional assets. Runs inside a dedicated server during worldspawn.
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

void(entity e, void() func) pi_call =
{
    local entity oldself;
    oldself = self; self = e;
    func();
    self = oldself;
};

entity(string tname, vector org) pi_marker =
{
    local entity e;
    e = spawn();
    e.classname = "info_notnull";
    e.targetname = tname;
    setorigin(e, org);
    return e;
};

float pi_fired;
void() pi_target_use = { pi_fired++; };

// Keys, counters and switched entities come back at match and round starts.
void(entity a) pi_reset_checks =
{
    local entity key, door, box, e, t, c1, c2, w, sc, obj, wall, rd, re, rt, m, p, bob;
    local float i, n;

    activator = a;
    world.worldtype = WORLDTYPE_MEDIEVAL;

    // Keys: the reset locks the door again, so the key must return with it.
    t = pi_marker("pi_target", '0 0 0');
    t.use = pi_target_use;
    pi_reset_player(a);
    key = spawn();
    key.classname = "item_key1";
    key.spawnflags = ITEM_SUSPENDED;
    key.origin = '0 0 64';
    key.target = "pi_target";
    pi_call(key, item_key1);
    pi_call(key, PlaceItem);
    door = spawn();
    door.classname = "func_door";
    door.model = "*2";
    door.spawnflags = DOOR_SILVER_KEY | 4;	// unlinked
    pi_call(door, func_door);
    pi_call(door, LinkDoors);
    door.think = SUB_Null;
    i = 0;
    while (i < 2)
    {
        pi_fired = 0;
        door.attack_finished = 0;
        pi_touch(door, a);
        pi_check(door.state == STATE_BOTTOM, "key door opened without a key");
        door.attack_finished = 0;
        pi_touch(key, a);
        pi_check((a.items & IT_KEY1) && key.solid == SOLID_NOT && key.model == "", "key not taken");
        pi_check(pi_fired == 1, "key did not fire its target");
        pi_touch(door, a);
        pi_check(door.state == STATE_UP && !(a.items & IT_KEY1), "key did not open its door");
        match_reset_map_entities();
        pi_check(door.state == STATE_BOTTOM && door.touch == door_touch, "reset did not lock the key door");
        pi_check(key.solid == SOLID_TRIGGER && key.model == "progs/w_s_key.mdl", "reset did not return the key");
        i++;
    }
    remove(key);
    remove(door);

    // Crate keys: gone at the reset, because the crate drops a new one.
    box = spawn();
    box.classname = "func_breakable";
    box.model = "*1";
    box.drop_item = 1;
    pi_call(box, func_breakable);
    precache_drop_items(2);
    i = 0;
    while (i < 6)
    {
        box.drop_item = 1 + (i & 1);	// silver, gold
        damage_attacker = a;
        pi_call(box, func_breakable_killed);
        n = 0;
        for (e = nextent(world); e; e = nextent(e))
            if (e.touch == key_touch)
                n++;
        pi_check(n == 1, "crate keys pile up across resets");
        match_reset_map_entities();
        i++;
    }
    remove(box);

    // Counters: presses do not carry over, and a spent counter works again.
    c1 = spawn();
    c1.classname = "trigger_counter";
    c1.target = "pi_target";
    c1.spawnflags = 1;	// no message
    pi_call(c1, trigger_counter);
    clanring_playmode = CLANRING_MATCH_MODE;
    pi_fired = 0;
    pi_call(c1, c1.use);
    match_reset_map_entities();
    pi_check(c1.count == 2, "warmup press carried into the match");
    pi_call(c1, c1.use);
    pi_check(pi_fired == 0, "counter fired one press early");
    pi_call(c1, c1.use);
    pi_check(pi_fired == 1 && c1.use == SUB_Null && c1.think != SUB_Remove, "spent counter not kept for the next match");
    match_reset_map_entities();
    pi_call(c1, c1.use);
    pi_call(c1, c1.use);
    pi_check(pi_fired == 2, "reset counter did not fire again");
    match_reset_map_entities();
    clanring_playmode = 0;
    pi_call(c1, c1.use);
    pi_call(c1, c1.use);
    pi_check(c1.think == SUB_Remove, "counter kept outside match and arena modes");
    remove(c1);

    // Textures, shadows, models, particles.
    w = spawn();
    w.classname = "func_wall";
    w.model = "*1";
    pi_call(w, func_wall);
    pi_call(w, w.use);
    pi_check(w.frame == 1, "func_wall did not switch");
    sc = spawn();
    sc.classname = "misc_shadowcontroller";
    sc.switchshadstyle = 41;
    pi_call(sc, misc_shadowcontroller);
    pi_call(sc, sc.use);
    pi_check(sc.shadowoff == 1 && sc.nextthink > 0, "shadow did not start to fade");
    m = spawn();
    m.classname = "misc_model";
    m.mdl = "progs/armor.mdl";
    m.targetname = "pi_model";
    pi_call(m, misc_model);
    pi_check(m.model == "progs/armor.mdl", "misc_model hidden at spawn");
    pi_call(m, m.use);
    pi_check(m.model == "", "misc_model did not hide");
    p = pi_spawn("misc_particles", misc_particles);
    pi_call(p, p.use);
    pi_check(p.spawnflags & START_OFF, "particles did not switch off");
    bob = spawn();
    bob.classname = "func_bob";
    bob.model = "*1";
    bob.style = 1;
    pi_call(bob, func_bob);
    pi_call(bob, bob.use);
    pi_check(bob.use == SUB_Null && bob.think == func_bob_timer, "bob did not start");
    bob.velocity = '0 0 8';
    setorigin(bob, '0 0 5');
    match_reset_map_entities();
    pi_check(w.frame == 0, "reset left func_wall switched");
    pi_check(sc.shadowoff == 0 && sc.count == 0 && sc.nextthink <= 0, "reset left the shadow fading");
    pi_check(m.model == "progs/armor.mdl", "reset left misc_model hidden");
    pi_check(!(p.spawnflags & START_OFF), "reset left the particles off");
    pi_check(bob.origin == '0 0 0' && bob.velocity == '0 0 0' && bob.use == func_bob_on && bob.think != func_bob_timer, "reset did not stop the bob");
    match_reset_map_entities();
    pi_check(m.model == "progs/armor.mdl" && !(p.spawnflags & START_OFF), "a second reset switched something back");
    remove(w); remove(sc); remove(m); remove(p); remove(bob);

    // Rotating door: an orbiting object and its clip wall.
    obj = spawn();
    obj.targetname = "pi_door_part";
    obj.model = "*1";
    obj.origin = '32 0 0';
    pi_call(obj, rotate_object);
    wall = spawn();
    wall.classname = "func_movewall";
    wall.targetname = "pi_door_part";
    wall.model = "*2";
    pi_call(wall, func_movewall);
    rd = spawn();
    rd.classname = "func_rotate_door";
    rd.target = "pi_door_part";
    rd.angles = '0 90 0';
    pi_call(rd, func_rotate_door);
    pi_call(rd, rd.use);
    rd.endtime = time;	// finish the swing now
    pi_call(rd, rotate_door_think);
    pi_check(rd.state == STATE_OPENING && obj.origin != '32 0 0' && obj.angles_y == 90, "rotating door did not swing");
    wall.origin = '5 5 0';
    match_reset_map_entities();
    pi_check(rd.state == STATE_CLOSED && rd.angles == '0 0 0' && rd.nextthink <= 0, "reset did not shut the rotating door");
    pi_check(obj.origin == '32 0 0' && obj.angles == '0 0 0', "reset left the door's object swung");
    pi_check(wall.origin == '0 0 0' && wall.velocity == '0 0 0', "reset left the door's clip wall out of place");
    pi_call(rd, rd.use);
    pi_check(rd.state == STATE_OPENING, "reset rotating door does not open again");
    remove(obj); remove(wall); remove(rd);

    // Rotating entities: engine-driven and QuakeC-driven, starting on or off.
    i = 0;
    while (i < 4)
    {
        obj = spawn();
        obj.targetname = "pi_spin_part";
        obj.model = "*1";
        if (i & 1)
            obj.origin = '32 0 0';	// an orbit, so QuakeC drives it
        pi_call(obj, rotate_object);
        re = spawn();
        re.classname = "func_rotate_entity";
        re.target = "pi_spin_part";
        re.rotate = '0 90 0';
        re.spawnflags = ROTATE_ENTITY_TOGGLE;
        if (i & 2)
            re.spawnflags = re.spawnflags | ROTATE_ENTITY_START_ON;
        pi_call(re, func_rotate_entity);
        match_reset_map_entities();
        pi_check(re.think == rotate_entity_firstthink, "reset cut in before the targets were linked");
        pi_call(re, rotate_entity_firstthink);
        n = re.state;
        pi_check(re.rotate_engine == !(i & 1), "unexpected rotation driver");
        re.ltime = time - 1;
        if (!(i & 2))
            pi_call(re, re.use);
        re.ltime = time - 1;
        pi_call(re, re.think);
        if (i & 2)
            pi_call(re, re.use);
        pi_check(re.state != n, "rotating entity did not switch");
        match_reset_map_entities();
        pi_check(re.state == n && re.frame == 0, "reset did not restore the rotating entity");
        if (i & 2)
            pi_check(re.think != SUB_Null && re.nextthink > time, "reset did not restart the rotating entity");
        else
            pi_check(obj.origin == re.origin + obj.oldorigin && obj.angles == '0 0 0' && obj.avelocity == '0 0 0', "reset left the object turned or turning");
        remove(obj); remove(re);
        i++;
    }

    // Triggered rotating train.
    pi_marker("pi_path_a", '100 0 0').classname = "path_rotate";
    e = find(world, targetname, "pi_path_a"); e.target = "pi_path_b"; e.speed = 50;
    pi_marker("pi_path_b", '200 0 0').classname = "path_rotate";
    e = find(world, targetname, "pi_path_b"); e.target = "pi_path_a";
    obj = spawn();
    obj.targetname = "pi_train_part";
    obj.model = "*1";
    obj.origin = '8 0 0';
    pi_call(obj, rotate_object);
    rt = spawn();
    rt.classname = "func_rotate_train";
    rt.targetname = "pi_rtrain";
    rt.target = "pi_train_part";
    rt.path = "pi_path_a";
    pi_call(rt, func_rotate_train);
    pi_call(rt, rotate_train_find);
    pi_check(rt.origin == '100 0 0' && obj.origin == '108 0 0', "rotating train not at its first stop");
    pi_call(rt, rt.use);
    setorigin(rt, '150 0 0');
    pi_call(rt, RotateTargets);
    pi_check(rt.velocity != '0 0 0' && rt.speed == 50 && rt.path == "pi_path_a" && obj.origin == '158 0 0', "rotating train did not leave");
    match_reset_map_entities();
    pi_check(rt.origin == '100 0 0' && obj.origin == '108 0 0' && rt.velocity == '0 0 0', "reset did not return the rotating train");
    pi_check(rt.speed == 100 && rt.path == "pi_path_b" && !rt.endtime, "reset rotating train would not wait for its trigger");
    pi_call(rt, rt.use);
    pi_check(rt.velocity == '50 0 0', "reset rotating train does not start again");
    remove(rt); remove(obj);
    remove(find(world, targetname, "pi_path_a"));
    remove(find(world, targetname, "pi_path_b"));
    remove(t);
};

// Loose heads and the per-player Head Hunters clocks stand still in a pause.
void(entity a) pi_hh_pause_checks =
{
    local entity h, late;
    local float t0;

    t0 = time;
    pi_reset_player(a);
    clanring_playmode = CLANRING_MATCH_MODE | CLANRING_HH_MODE;
    clanring_state = CLANRING_MATCH_STARTED;
    h = hh_new_head_entity(a);
    hh_release_head(h, '0 0 64', '10 0 300');
    h.hh_head_pickup_block_until = t0 + 0.2;
    t0 = h.lip;
    a.hh_camp_check = time - 0.5;
    a.hh_camp_countdown = 0;
    a.hh_haunt_over = time + 10;
    a.hh_can_bite = time + 1;
    a.hh_stats_haunt_start = time;
    match_pause();
    pi_check(h.nextthink >= 1000000 && h.velocity == '0 0 0', "pause did not freeze the head");
    pi_check(h.movetype == MOVETYPE_FLY, "gravity still pulls the paused head");
    hh_player_prethink(a);
    pi_check(a.hh_camp_check == time - 0.5, "camp check ran during a pause");
    a.hh_is_head = TRUE;
    a.hh_haunting = TRUE;
    a.velocity = '300 0 0';
    hh_player_prethink(a);
    pi_check(a.velocity == '0 0 0', "haunting spirit moved during a pause");
    a.hh_is_head = FALSE;
    a.hh_haunting = FALSE;
    clanring_match_pause_time = time - 30;	// as if paused for 30 s
    match_unpause();
    pi_check(h.nextthink == time + 30.5 && h.lip == t0 + 30, "unpause did not shift the head's clocks");
    pi_check(h.velocity == '10 0 300' && h.movetype == MOVETYPE_BOUNCE, "unpause did not release the head");
    pi_check(h.hh_head_pickup_block_until > time + 30, "unpause did not shift the pickup block");
    pi_check(a.hh_haunt_over == time + 40 && a.hh_can_bite == time + 31, "unpause did not shift the haunt clocks");
    pi_check(a.hh_camp_check == time + 29.5 && a.hh_camp_countdown == 0 && a.hh_stats_haunt_start == time + 30, "unpause did not shift the camp clocks");
    remove(h);

    // A holder disconnects half a second into a pause.
    match_pause();
    clanring_match_pause_time = time - 0.5;
    late = hh_new_head_entity(a);
    hh_release_head(late, '0 0 64', '0 0 200');
    pi_check(late.nextthink >= 1000000 && late.velocity == '0 0 0' && late.movetype == MOVETYPE_FLY, "head dropped in a pause is loose");
    match_unpause();
    pi_check(fabs(late.nextthink - (time + 0.5)) < 0.1 && late.lip == time + hh_loose_head_lifetime(), "late head lost or gained time");
    pi_check(late.velocity == '0 0 200' && late.movetype == MOVETYPE_BOUNCE, "late head not released");
    remove(late);
    a.hh_haunt_over = a.hh_can_bite = a.hh_camp_check = a.hh_stats_haunt_start = 0;
    clanring_playmode = 0;
    clanring_state = 0;
};

// Timed checks: the engine itself drops, fades and rearms a ledge, blows up
// boxes and drives a train, before and after a reset.
entity pi_ledge, pi_barrel, pi_brushbox, pi_train;

void() pi_timed_start =
{
    pi_ledge.alpha = 0.3;	// fades in about a second
    pi_call(pi_ledge, pi_ledge.use);
    T_Damage(pi_barrel, world, world, 50);
    T_Damage(pi_brushbox, world, world, 50);
    pi_call(pi_train, pi_train.use);
};

void() pi_timed_spawn =
{
    local entity e;

    pi_barrel = spawn();
    pi_barrel.classname = "misc_explobox";
    pi_barrel.origin = '0 0 64';
    pi_call(pi_barrel, misc_explobox);
    if (wasfreed(pi_barrel))
        error("PROGS ISSUES TEST FAILED: no floor under the test barrel");
    pi_brushbox = spawn();
    pi_brushbox.classname = "func_explobox";
    pi_brushbox.model = "*1";
    pi_call(pi_brushbox, func_explobox);

    e = pi_marker("pi_stop_a", '0 0 2000'); e.target = "pi_stop_b";
    e = pi_marker("pi_stop_b", '400 0 2000'); e.target = "pi_stop_c"; e.wait = 60;
    e = pi_marker("pi_stop_c", '800 0 2000'); e.target = "pi_stop_a";
    pi_train = spawn();
    pi_train.classname = "func_train";
    pi_train.model = "*3";
    pi_train.targetname = "pi_train";
    pi_train.target = "pi_stop_a";
    pi_train.speed = 400;
    pi_call(pi_train, func_train);
    pi_call(pi_train, func_train_find);
    pi_train.nextthink = -1;
};

void(string when) pi_timed_used_up =
{
    pi_check(pi_ledge.model == "" && pi_ledge.solid == SOLID_NOT, strcat("ledge did not fall and fade ", when));
    pi_check(!wasfreed(pi_barrel) && pi_barrel.model == "" && pi_barrel.solid == SOLID_NOT, strcat("exploding box did not blow up ", when));
    pi_check(!wasfreed(pi_brushbox) && pi_brushbox.model == "" && pi_brushbox.solid == SOLID_NOT, strcat("func_explobox did not blow up ", when));
    pi_check(find(world, classname, "explo_box") == world, strcat("blast stand-in left behind ", when));
    pi_check(pi_train.origin + pi_train.mins == '400 0 2000' && pi_train.target == "pi_stop_c", strcat("train did not reach its second stop ", when));
};

void() pi_fall_again =
{
    pi_timed_used_up("a second time");
    print(sprintf("PROGS ISSUES TEST PASSED: %g checks\n", pi_checks));
    localcmd("quit\n");
};

void() pi_fall_reset =
{
    pi_check(!wasfreed(pi_ledge), "faded ledge was removed");
    pi_timed_used_up("the first time");
    pi_check(pi_ledge.origin_z < 64, "ledge did not drop");
    match_reset_map_entities();
    pi_check(pi_ledge.model == "*2" && pi_ledge.solid == SOLID_BSP && pi_ledge.movetype == MOVETYPE_PUSH, "reset did not restore the ledge");
    pi_check(pi_ledge.origin == '0 0 64' && pi_ledge.velocity == '0 0 0' && pi_ledge.alpha == 1, "restored ledge not back in place");
    pi_check(pi_ledge.cnt == FALSE, "restored ledge still falling");
    pi_check(pi_barrel.model == "maps/b_explob.bsp" && pi_barrel.solid == SOLID_BBOX && pi_barrel.health == 20 && pi_barrel.takedamage, "reset did not restore the exploding box");
    pi_check(pi_brushbox.model == "*1" && pi_brushbox.solid == SOLID_BSP && pi_brushbox.health == 20 && pi_brushbox.takedamage, "reset did not restore the func_explobox");
    pi_check(pi_train.origin + pi_train.mins == '0 0 2000' && pi_train.velocity == '0 0 0' && pi_train.think == func_train_find, "reset did not return the train");
    pi_timed_start();
    self.think = pi_fall_again;
    self.nextthink = time + 3;
};

// Put a pane and a laser out of action, tick an arena loop into its respawn
// step, and check that both came back.
void(entity pane, entity laser, float pmode, float ticks, void() roundloop, string pname) pi_arena_round =
{
    local entity oldself;

    clanring_playmode = pmode;
    clanring_state = 0;
    boss.state = CA_MATCH_ROUNDSTART;
    boss.round = 2;
    boss.max_rounds = 9;
    boss.busy = FALSE;
    boss.count = ticks;
    oldself = self;
    self = pane; func_breakable_killed();
    self = laser; func_laser_use();
    pi_check(pane.solid == SOLID_NOT && (laser.spawnflags & START_OFF), strcat(pname, ": devices not used up before the round"));
    self = boss; roundloop();
    self = oldself;
    pi_check(pane.solid == SOLID_BSP && pane.model == pane.mdl, strcat(pname, ": round start left the glass broken"));
    pi_check(!(laser.spawnflags & START_OFF), strcat(pname, ": round start left the laser off"));
};

void() worldspawn =
{
    local entity pane, crate2, named, once, team2, oldboss;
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

    // Players frozen inside a trigger must not start its sequence.
    tm.nextthink = 0;
    clanring_state = CLANRING_MATCH_PAUSED;
    pi_touch(tm, a);
    pi_check(tm.nextthink == 0, "trigger_multiple fired during a pause");
    clanring_state = 0;
    pi_touch(tm, a);
    pi_check(tm.nextthink > time, "trigger_multiple does not fire after a pause");

    // ----------------------------------------------------------- breakables
    pane = spawn();
    pane.classname = "func_breakable";
    pane.model = "*1";
    pane.health = 24;
    pane.noise1 = "weapons/tink1.wav";
    oldself = self; self = pane; func_breakable(); self = oldself;
    pane.health = 5;
    match_reset_map_entities();
    pi_check(pane.health == 24 && pane.solid == SOLID_BSP, "reset did not repair a cracked pane");
    T_Damage(pane, a, a, 30);
    pi_check(!wasfreed(pane), "broken pane was removed");
    pi_check(pane.solid == SOLID_NOT && pane.model == "" && pane.takedamage == DAMAGE_NO, "broken pane still there");
    pi_check(pane.origin == '0 0 0', "broken pane moved");
    T_Damage(pane, a, a, 30);
    cvar_set("cr_match_reset_map_entities", "0");
    match_reset_map_entities();
    pi_check(pane.solid == SOLID_NOT, "pane restored with resets off");
    cvar_set("cr_match_reset_map_entities", "1");
    match_reset_map_entities();
    pi_check(pane.solid == SOLID_BSP && pane.model == "*1" && pane.modelindex != 0, "reset did not restore the pane");
    pi_check(pane.health == 24 && pane.takedamage == DAMAGE_YES, "restored pane cannot be broken");
    T_Damage(pane, a, a, 30);
    pi_check(pane.solid == SOLID_NOT, "restored pane did not break again");
    match_reset_map_entities();

    named = spawn();
    named.classname = "func_breakable";
    named.model = "*1";
    named.targetname = "pi_named";
    oldself = self; self = named; func_breakable(); self.use(); self = oldself;
    pi_check(named.solid == SOLID_NOT && named.use == SUB_Null, "triggered breakable can break twice");
    match_reset_map_entities();
    pi_check(named.solid == SOLID_BSP && named.use == func_breakable_use && !named.takedamage, "reset did not rearm a triggered breakable");
    remove(named);

    crate2 = spawn();
    crate2.classname = "func_breakable";
    crate2.model = "*1";
    crate2.spawnflags = 2;	// BREAK_EXPLODE
    crate2.dmg = 60;
    oldself = self; self = crate2; func_breakable(); self = oldself;
    pi_reset_player(a);
    setsize(a, VEC_HULL_MIN, VEC_HULL_MAX);
    setorigin(a, (crate2.absmin + crate2.absmax) * 0.5);
    T_Damage(crate2, b, b, 30);
    pi_check(a.health < 100, "exploding crate did no damage");
    pi_check(!wasfreed(crate2) && crate2.classname == "func_breakable" && crate2.solid == SOLID_NOT, "exploding crate did not survive its blast");
    pi_check(find(world, classname, "explo_box") == world, "blast stand-in left behind");
    match_reset_map_entities();
    pi_check(crate2.solid == SOLID_BSP && crate2.model == "*1" && crate2.takedamage == DAMAGE_YES, "reset did not restore the crate");
    remove(crate2);

    // --------------------------- keys, counters, switched entities, heads
    pi_reset_checks(a);
    pi_hh_pause_checks(a);

    // ---------------------------------------------------------- arena modes
    oldboss = boss;
    boss = spawn();
    team = spawn(); team.netname = "Red";
    team2 = spawn(); team2.netname = "Blue";
    boss.next_team = team;
    team.next_team = team2;
    pi_arena_round(pane, l, CLANRING_CA_MODE, 9, arena_main_loop, "CA");
    pi_arena_round(pane, l, CLANRING_WIPEOUT_MODE, 9, arena_main_loop, "Wipeout");
    pi_arena_round(pane, l, CLANRING_DMM4_MODE, 9, dmm4_main_loop, "DMM4");
    pi_arena_round(pane, l, CLANRING_AIRSHOT_MODE, 9, dmm4_main_loop, "Airshot");
    pi_arena_round(pane, l, CLANRING_RA_MODE, 5, rocket_arena_main_loop, "RA");

    clanring_playmode = CLANRING_CA_MODE;
    clanring_state = 0;
    once = pi_spawn("trigger_once", trigger_once);
    pi_reset_player(a);
    pi_touch(once, a);
    pi_check(once.use == SUB_Null && once.think != SUB_Remove, "arena trigger_once not kept for the next round");
    match_reset_map_entities();
    pi_check(once.use == multi_use && once.touch == multi_touch, "arena trigger_once not rearmed");
    remove(once);

    boss.state = CA_MATCH_PLAYING;
    r.delay = 6;
    activator = a;
    oldself = self; self = r; SUB_UseTargets(); self = oldself;
    du2 = find(world, classname, "DelayedUse");
    old_next = du2.nextthink;
    btn.nextthink = t0 + 24;
    tm.nextthink = t0 + 24;
    arena_pause();
    pi_check(clanring_state & CLANRING_MATCH_PAUSED, "arena did not pause");
    pi_check(du2.nextthink >= 1000000, "arena pause did not freeze the delayed use");
    pi_check(btn.nextthink >= 1000000, "arena pause did not freeze the button lockout");
    pi_check(tm.nextthink >= 1000000, "arena pause did not freeze the trigger_multiple lockout");
    clanring_match_pause_time = time - 30;
    arena_unpause();
    pi_check(du2.nextthink == old_next + 30, "arena unpause did not shift the delayed use");
    pi_check(btn.nextthink == t0 + 54, "arena unpause did not shift the button lockout");
    pi_check(tm.nextthink == t0 + 54, "arena unpause did not shift the trigger_multiple lockout");
    clanring_match_pause_time = 30;
    a.laser_finished = t0 + 0.3;
    oldself = self; self = a; arena_unpause_player(); self = oldself;
    pi_check(a.laser_finished == t0 + 30.3, "arena unpause did not shift the laser cooldown");
    remove(du2);
    boss = oldboss;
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

    // ---------------------------------------- ledges, boxes and a train
    a.takedamage = b.takedamage = DAMAGE_NO;	// their slots outlive them
    dropclient(a);
    dropclient(b);
    pi_ledge = spawn();
    pi_ledge.classname = "func_fall";
    pi_ledge.model = "*2";
    pi_ledge.origin = '0 0 64';
    oldself = self; self = pi_ledge; func_fall(); self = oldself;
    pi_check(pi_ledge.touch == fall_touch, "ledge did not spawn");
    pi_timed_spawn();
    pi_timed_start();
    e = spawn();
    e.think = pi_fall_reset;
    e.nextthink = time + 4;
};
