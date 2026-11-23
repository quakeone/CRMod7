float rocket_jump_checks;

void(float passed, string description) rocket_jump_assert =
{
    if (!passed) error(strcat("ROCKET JUMP TEST FAILED: ", description));
    rocket_jump_checks++;
};

entity(vector position) rocket_jump_player =
{
    entity player = spawn();
    player.classname = "player";
    player.movetype = MOVETYPE_WALK;
    player.solid = SOLID_SLIDEBOX;
    player.flags = FL_ONGROUND;
    player.takedamage = DAMAGE_AIM;
    player.th_pain = SUB_Null;
    player.health = 100;
    player.ammo_rockets = player.currentammo = 10;
    player.weapon = IT_ROCKET_LAUNCHER;
    setsize(player, VEC_HULL_MIN, VEC_HULL_MAX);
    setorigin(player, position);
    return player;
};

void(entity player) rocket_jump_begin =
{
    self = player;
    self.flags |= FL_JUMPRELEASED;
    self.button2 = 1;
    PlayerJump();
    setorigin(self, self.origin + '0 0 8');
};

// Run the real launch and impact handlers at a collision found in the BSP.
void(entity player, vector aim) rocket_jump_fire =
{
    entity rocket;
    self = player;
    self.v_angle = aim;
    W_FireRocket();
    rocket = find(world, classname, "missile");
    rocket_jump_assert(rocket != world && rocket.owner == player, "the shooter launched a rocket");
    traceline(rocket.origin, rocket.origin + rocket.velocity * 0.2, FALSE, rocket);
    rocket_jump_assert(trace_fraction < 1 && !trace_startsolid, "the rocket reaches a valid impact");
    other = trace_ent;
    setorigin(rocket, trace_endpos);
    self = rocket;
    T_MissileTouch();
    remove(rocket);
};

entity(entity player, vector position) grenade_boost_setup =
{
    entity grenade;

    self = player;
    self.v_angle = '45 90 0';
    W_FireGrenade();
    grenade = find(world, classname, "grenade");
    rocket_jump_assert(grenade != world && grenade.owner == player, "the shooter launched a grenade");
    // Put the grenade where a bounce could leave it at the end of its fuse.
    setorigin(grenade, position);
    return grenade;
};

void(entity grenade) grenade_boost_detonate =
{
    time = grenade.nextthink;
    self = grenade;
    self.think();
    remove(grenade);
};

void(vector start) grenade_boost_tests =
{
    entity shooter, grenade, opponent;
    vector floor_blast = '544 288 5';

    shooter = rocket_jump_player(start);
    grenade = grenade_boost_setup(shooter, floor_blast);
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0,
                       "accidental timed grenade splash counts with no opponent nearby");
    remove(shooter);

    shooter = rocket_jump_player(start);
    grenade = grenade_boost_setup(shooter, floor_blast);
    time = grenade.nextthink - 0.05;
    rocket_jump_begin(shooter);
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.health < 100 && shooter.velocity_z > 270 && shooter.clanring_badstats_y == 0,
                       "a timed grenade underfoot boosts a recent jump without adding to Self");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.velocity_y = 220;
    grenade = grenade_boost_setup(shooter, '544 232 5');
    time = grenade.nextthink - 0.05;
    rocket_jump_begin(shooter);
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.health < 100 && shooter.velocity_y > 220 && shooter.clanring_badstats_y == 0,
                       "a timed grenade behind the player boosts their travel without adding to Self");
    remove(shooter);

    shooter = rocket_jump_player(start);
    opponent = rocket_jump_player(start + '0 44 0');
    grenade = grenade_boost_setup(shooter, floor_blast + '0 12 0');
    rocket_jump_begin(shooter);
    self = grenade;
    other = opponent;
    self.touch();
    remove(grenade);
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0 && opponent.health < 100,
                       "grenade splash from a contact explosion counts despite a recent jump");
    remove(shooter);
    remove(opponent);

    shooter = rocket_jump_player(start);
    shooter.health = 200;
    grenade = grenade_boost_setup(shooter, floor_blast);
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.clanring_badstats_y > 0, "the first blast counts until there is evidence of a combo");
    time += 0.04;
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '80 90 0');
    rocket_jump_assert(shooter.health < 120 && shooter.clanring_badstats_y == 0,
                       "a matching rocket boost clears the recent grenade splash");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.health = 200;
    grenade = grenade_boost_setup(shooter, floor_blast);
    time = grenade.nextthink - 0.20;
    rocket_jump_begin(shooter);
    time += 0.10;
    rocket_jump_fire(shooter, '80 90 0');
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.health < 120 && shooter.clanring_badstats_y == 0,
                       "a matching grenade after a rocket boost is exempt even after the jump window");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.health = 200;
    grenade = grenade_boost_setup(shooter, start + '0 64 8');
    time = grenade.nextthink - 0.20;
    rocket_jump_begin(shooter);
    time += 0.10;
    rocket_jump_fire(shooter, '80 90 0');
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.clanring_badstats_y > 0, "a sideways grenade blast does not pair with an upward rocket boost");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.health = 200;
    grenade = grenade_boost_setup(shooter, floor_blast);
    time = grenade.nextthink - 0.30;
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '80 90 0');
    grenade_boost_detonate(grenade);
    rocket_jump_assert(shooter.clanring_badstats_y > 0, "a late grenade blast does not pair with the rocket boost");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.health = 200;
    grenade = grenade_boost_setup(shooter, floor_blast);
    time = grenade.nextthink - 0.04;
    rocket_jump_fire(shooter, '80 90 0');
    float rocket_splash = shooter.clanring_badstats_y;
    grenade_boost_detonate(grenade);
    rocket_jump_assert(rocket_splash > 0 && shooter.clanring_badstats_y > rocket_splash,
                       "two close, aligned accidental blasts both count");
    remove(shooter);
};

void() worldspawn =
{
    entity shooter, opponent;
    vector start = '544 288 32';

    precache_model("progs/missile.mdl");
    precache_model("progs/grenade.mdl");
    precache_model("progs/s_explod.spr");
    precache_sound("player/plyrjmp8.wav");
    precache_sound("weapons/sgun1.wav");
    precache_sound("weapons/grenade.wav");
    precache_sound("items/protect3.wav");
    time = 10;
    clanring_playmode = CLANRING_NORMAL_MODE;
    clanring_state = CLANRING_MATCH_STARTED;
    deathmatch = 1;

    shooter = rocket_jump_player(start);
    opponent = rocket_jump_player('704 304 24');
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '0 270 0');
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0,
                       "close wall splash counts after a jump");
    rocket_jump_assert(shooter.dest_x == 120, "nearby opponents still qualify shots for rocket efficiency");
    remove(shooter);

    // The wall is south of the shooter. Backing north and shooting south boosts the jump.
    shooter = rocket_jump_player('544 232 40');
    shooter.velocity_y = 220;
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '0 270 0');
    rocket_jump_assert(shooter.health < 100 && shooter.velocity_y > 220,
                       "the wall boost still deals damage and adds speed");
    rocket_jump_assert(shooter.clanring_badstats_y == 0,
                       "a horizontal wall boost in the direction of travel is excluded");
    remove(shooter);

    shooter = rocket_jump_player('544 232 40');
    shooter.velocity_y = -220;
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '0 270 0');
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0,
                       "wall splash counts when moving toward the impact");
    remove(shooter);

    // A steep shot into a low wall still counts, even when moving away from it.
    shooter = rocket_jump_player('544 232 40');
    shooter.velocity_y = 220;
    rocket_jump_begin(shooter);
    rocket_jump_fire(shooter, '55 270 0');
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0,
                       "a steep, low wall impact still counts as accidental splash");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.armorvalue = 100;
    shooter.armortype = 0.3;
    rocket_jump_begin(shooter);
    shooter.flags |= FL_JUMPRELEASED;
    rocket_jump_fire(shooter, '80 90 0');
    rocket_jump_assert(shooter.clanring_badstats_y == 0,
                       "a close floor boost counts as a rocket jump after releasing jump");
    rocket_jump_assert(shooter.health < 100 && shooter.armorvalue < 100 && shooter.velocity_z > 270,
                       "a rocket jump still costs health and armor and provides knockback");
    remove(shooter);

    shooter = rocket_jump_player(start);
    rocket_jump_begin(shooter);
    time += 0.3;
    rocket_jump_fire(shooter, '80 90 0');
    rocket_jump_assert(shooter.clanring_badstats_y > 0, "an old jump cannot exclude splash from a later shot");
    remove(shooter);
    remove(opponent);

    shooter = rocket_jump_player(start);
    rocket_jump_fire(shooter, '80 90 0');
    rocket_jump_assert(shooter.health < 100 && shooter.clanring_badstats_y > 0,
                       "accidental splash counts with no opponent nearby");
    rocket_jump_assert(shooter.dest_x == 0, "solo splash does not qualify a shot for rocket efficiency");
    remove(shooter);

    shooter = rocket_jump_player(start);
    shooter.invincible_finished = time + 1;
    rocket_jump_fire(shooter, '80 90 0');
    rocket_jump_assert(shooter.health == 100 && shooter.clanring_badstats_y == 0,
                       "invulnerability suppresses the Self stat");

    remove(shooter);

    grenade_boost_tests(start);
    print(sprintf("ROCKET JUMP TEST PASSED: %g checks\n", rocket_jump_checks));
    localcmd("quit\n");
};
