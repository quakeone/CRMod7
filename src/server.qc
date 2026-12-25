//
// S E R V E R . Q C
//
// This is the main file for CRMod++.  CRMod++ was derived from the
// Elohim server, which is why everything is still called "elohim".
//
// Developed by J.P. Grossman (a.k.a. Mephistopheles) and Paul Baker
//
// All code by J.P. Grossman unless otherwise commented.
//
// Client fields used:
//
// General:
//
// .style           - Elohim player flags
// .count           - used for entering password / ghostcode / warplevel
// .cnt             - number of suicides remaining
// .crmod_hack_count- count of admin attempts
// .wait            - time to do periodic checks
// .state           - unique player id
// .finaldest_y     - used for pinging
// .height          - used to store player team
// .finaldest_x     - used to test for disconnected players
// .use             - pointer to function to call when a number is entered
// .finaldest_z     - the number that was entered
// .owner           - players's ghost entity
// .enemy           - stores last spawn point/camera location for admins
// .next_team		- pointer to player's team (match) or next player (individual)
// .next_player		- pointer to next player (match/individual)
// .lip             - grenade spam count for practice mode
// .delay			- touchback delay for quake tag
//
// Statistics:
//
// .dest1_x         - damage fired from bullets
// .dest2_x         - damage done from bullets (to enemies)
// .dest1_y         - damage fired from nails
// .dest2_y         - damage done from nails (to enemies)
// .dest1_z         - damage fired from lightning gun
// .dest2_z         - damage done from lightning gun (to enemies)
// .dest_x          - damage fired from rockets
// .dest_y          - damage done from rockets (to enemies)
// .mangle_x        - number of times killed self
// .mangle_y        - number of times killed teammate
// .mangle_z        - number of times was killed
// .crmod_qdwep_x   - damage done with quad        // CRMOD
// .crmod_qdwep_y   - damage fired with quad       // CRMOD
// .crmod_qdwep_z   - number times quad pickedup   // CRMOD
// .crmod_qdkill_x  - number of enemies killed     // CRMOD
// .crmod_qdkill_y  - number of teammates killed   // CRMOD
// .crmod_qdkill_z  - number of self kills         // CRMOD
// .crmod_badstats_x - number of RL paks lost
// .crmod_badstats_y - total damage done to self
// .crmod_badstats_z - total damage done to teammates
// .crmod_badstats_bores - self kills with own rockets/grenades
//
// Observer mode:
//
// .trigger_field   - closest teleport when observing, last spawn if playing
// .t_width         - activation radius for closest teleport
// .dest            - stores destination for popping forward through doors
// .dest1           - stores velocity for popping forward through doors
// .delay           - time to refresh head's up display for observing
// .speed           - z component of velocity from previous frame (for fly)
// .movetarget      - player being watched in observer mode (world if none)
// .owner           - last spawn point/camera for admins
// .lip             - time to clear display when no target is in line of sight (walk/fly)
// .attack_finished - used to delay before flying through obstacles
//
// Used for setting options:
//
// .delay     - time to update display (shared with observer.qc)
// .pos1_x    - timelimit
// .pos1_y    - fraglimit
// .pos1_z    - mode
// .pos2_x    - gibs
// .pos2_y    - teamplay
// .pos2_z    - noexit
// .worldtype - sys_ticrate
// .light_lev - deathmatch
// .aflag     - pausable/quad/pent/ring/mode vote
// .t_length  - which option is currently selected
//
// Ghost fields:
//
// .count			- ghostcode
// .height			- team
// .state			- indicates if the ghost contains copy on pause data
// Always copied:
// .frags
// .dest
// .dest1
// .dest2
// .mangle
// .crmod_qdwep
// .crmod_qdkill
// .crmod_badstats
// .crmod_badstats2
// .crmod_badstats_bores
// .style
// Copied on pause (if not dead):
// .frame
// .effects
// .origin
// .angles
// .waterlevel
// .watertype
// .crmod_old_velocity
// .punchangle
// .nextthink
// .think
// .health
// .items
// .armortype
// .armorvalue
// .weapon
// .weaponmodel
// .weaponframe
// .currentammo
// .ammo_shells
// .ammo_nails
// .ammo_rockets
// .ammo_cells
// .flags
// .walkframe
// .attack_finished
// .pain_finished
// .air_finished
// .invincible_finished
// .invisible_finished
// .super_damage_finished
// .radsuit_finished
// .invincible_time
// .invisible_time
// .super_time
// .rad_time
// .show_hostile
// .jump_flag
// .swim_flag
// .bubble_count
//
// Teams:
//
// .next_player   - first player in team
// .next_team     - next team
// .frags		  - team frags
// .height		  - team pants colour
// .count		  - number of players
// .frags         - team score
// .netname       - strings_get_teamname(...)
// .mdl           - strings_get_teamname_bronze(...)
// .ammo_rockets  - number of rocket launchers team has
//
// Sentinel:
//
// .next_player   - first player in list
// .next_team     - first team in list
// .next_camera   - first camera in list
// .crmod_chase_score - ELOHIM_NEGINF
// .frags         - ELOHIM_NEGINF
// .think         - score_check_sudden_death
// .nextthink     - check sudden death
// .ammo_rockets  - number of rocket launchers in play
//
// Match timer:
//
// .lip		- minutes remaining
// .count	- seconds remaining
// .dest	- time intervals for countdown (fast/normal)
//
// Scoreboard:
//
// .timeslot  - slot used for time remaining
//
// Powerups
//
// .noise4	  - pickup message
// .owner	  - player that picked it up
// .height    - height of player that picked it up
// .count	  - number of times in a row player picked it up
// .cnt		  - number of times in a row team picked it up
// .fly_sound - sound number for quakeTV
//
// Rockets
//
// .dmg              - did damage flag
// .state            - rocket jump flag
// .self_splash_class - self-splash classification at impact
//
// Console variables used:
//
// samelevel  = elohim_playmode - server flags
// scratch1   = elohim_level    - level number in user level sequence
// scratch2   = elohim_overtime - length of overtime
// temp1                          - console commands
// v_kickpitch                    - used non-destructively for utils_stof
//

// function declarations
void () clanring_remove_start_teleport;
void () clanring_find_powerups;
void () clanring_exec_configs;
void () clanring_clear_matchsounds;
void () clanring_precache_matchsounds;
void () ra_apply_worldspawn_gravity;
void () votables_disable_item;
void () SUB_regen;
void () powerup_touch;
float() QuadControl_CountSpawners;
void (float value) clanring_set_teamplay;
void (float value) clanring_set_fraglimit;
void () stats_reset_player;
void () stats_impulse;
void () arena_update_round_infokeys;
string(string s) utils_strip_newline;
string(float seconds) utils_format_time;
void(string player_name, float disconnect_time) utils_log_disconnect;
void() utils_show_last_disconnects;
void() utils_save_disconnect_log;
void() utils_load_disconnect_log;
float() utils_server_time;
void() utils_update_server_time;
float(string a, string b) utils_str_eq;
float(string s) utils_semver_to_code;
void() utils_dedupe_disconnect_log;
void() utils_refresh_overlay_if_renamed;
void() match_refresh_spawn_markers;
void(void () dofunc) utils_do_match_spawns;
void () score_init_world;
void (float command) console_command;
void () console_set_aliases;
void () quaketag_init_world;
void () quaketag_start_frame;
void () client_select_warp;
void (float episode) votables_init_warp;
void () votables_request_vote_exit;
void (entity client) observer_disconnect_notify;
void () votables_send_aliases;
void () admin_impulse;
void () admin_start_code;
void (float fDoKick) admin_confirm_kick_response;
void (float fDoKick) admin_confirm_ban_response;
void (entity player) admin_disconnect_notify;
void () observer_impulse;
void () observer_help;
void () observer_find_teleport;
void () observer_check_size;
void (float response) arena_observer_confirm_leave_response;
void (float response) observer_confirm_leave_response;
void () match_show_timelimit;
void () match_impulse;
void () match_init_world;
void (entity player) match_disconnect_notify;
float (entity client) match_notify_reconnect_ghost;
void () vote_impulse;
//void () execute_changelevel;
void () NextLevel;
void (vector org, entity death_owner) spawn_tdeath;
void () player_stand1;
void (vector org) spawn_tfog;

void () observer_start;
void () W_ChangeWeapon;
void () TeamFlagStatusReport;
void () UnHookPlayer;
void () client_afk_on;
void () client_afk_off;
void () votables_request_set_runes;
void () PreviousWeaponCommand;
void () StartRuneSpawnStart;
void () player_hook1;
void () player_hook3;
void (entity client) clanring_kick_player;
void () modes_commands;
void () hh_startup;
void () hh_toss_head;
void () hh_call_teammate;
void () hh_auto_help_tip;
void () gameplay_commands;
void () watch_commands;
void () stat_commands;
void () misc_commands;
void () modhelp_commands;
void () arena_init_world;
void () rocket_arena_init_world;
void () arena_main_loop;
void () dmm4_main_loop;
void () rocket_arena_main_loop;
void () arena_precache;
void () RemoveFromTeam;//R00k: ca mode
void () arena_client_disconnect;
void () CaptureHighScores_sprint;
void () AirshotHighScores_sprint;
void () LongRangeGibs_sprint;
void () check_client_status;
void () status_refresh_f_status_pref;
void () lockdown_restore_from_cvars;
void () lockdown_release_if_server_empty;
//void () Teamplay_Select_Team;

// ------------------------------------------------------------------
// Automatic 1v1 Quad defaults (ghost in FFA, hidden in DM/CTF matches)
// ------------------------------------------------------------------
float() CountActivePlayersDM =
{
    local entity p;
    local float n;
    n = 0;
    p = find(world, classname, "player");
    while (p)
    {
        // Count connected, non-observer participants. Death/HH head state must
        // not make the 1v1 quad rule flap during an active game.
        if ((p.style & CLANRING_CONNECTED) && !(p.style & CLANRING_OBSERVER))
            n = n + 1;
        p = find(p, classname, "player");
    }
    return n;
};

float() InDMNormalMode =
{
    // Normal DM plus HH FFA only. Exclude team HH, arena, CTF, etc.
    if (clanring_playmode & CLANRING_HH_MODE)
        return (cvar("teamplay") <= 0);

    if (!(clanring_playmode & CLANRING_NORMAL_MODE))
        return FALSE;
    if (clanring_playmode & (CLANRING_CAPTURE_THE_FLAG
                           | CLANRING_WIPEOUT_MODE
                           | CLANRING_DMM4_MODE
                           | CLANRING_CA_MODE
                           | CLANRING_RA_MODE))
        return FALSE;
    return TRUE;
};

float() InMatchQuadMode =
{
    if (!(clanring_playmode & CLANRING_MATCH_MODE))
        return FALSE;
    if (clanring_playmode & (CLANRING_PRACTICE_MODE | CLANRING_HH_MODE
                           | CLANRING_WIPEOUT_MODE | CLANRING_DMM4_MODE
                           | CLANRING_AIRSHOT_MODE | CLANRING_CA_MODE
                           | CLANRING_RA_MODE))
        return FALSE;
    return TRUE;
};

float() G1v1_MatchIsDuel =
{
    local entity pteam;
    local float teams;

    // Use the committed roster; spectators and unready warmup players do not count.
    if (!teamplay)
        return (clanring_numteams == 2);

    teams = 0;
    pteam = clanring_sentinel.next_team;
    while (pteam)
    {
        if (pteam.count > 1)
            return FALSE;
        if (pteam.count == 1)
            teams = teams + 1;
        pteam = pteam.next_team;
    }
    return (teams == 2);
};

// ------------------------------------------------------------------
// Ghost disabled Quad in FFA, or remove its model and trigger in matches
// ------------------------------------------------------------------
void(float ghost) G1v1_UpdateQuadAlpha =
{
    local entity e;

    if (ghost && InMatchQuadMode())
    {
        utils_do_item(votables_disable_item, "item_artifact_super_damage");
        return;
    }

    e = find(world, classname, "item_artifact_super_damage");
    while (e)
    {
        // An explicit quadoff hides the item outside a duel. Restore its FFA
        // ghost on reentry; g1v1_quad_ghosted still blocks powerup_touch.
        if (ghost && InDMNormalMode() && e.touch == powerup_touch && e.model == "")
        {
            e.model = e.mdl;
            e.solid = SOLID_TRIGGER;
            setorigin(e, e.origin);
        }
        ffa_item_update_alpha(e);
        e = find(e, classname, "item_artifact_super_damage");
    }
};

void() AutoGhostQuad_Refresh =
{
    local float active, want_ghost, quad_spawners;

    // Normal DM / HH FFA, plus DM and CTF match mode.
    if (!InDMNormalMode() && !InMatchQuadMode())
    {
        // ensure we're not stuck in a ghosting state if mode changed
        if (g1v1_in_effect)
        {
            g1v1_in_effect = FALSE;
            g1v1_quad_ghosted = FALSE;
            // do not alter setquad here; mode change should preserve current setting
        }
        return;
    }

    quad_spawners = QuadControl_CountSpawners();
    if (quad_spawners <= 0)
    {
        if (g1v1_in_effect)
        {
            g1v1_in_effect = FALSE;
            g1v1_quad_ghosted = FALSE;
        }
        return;
    }

    if (InMatchQuadMode())
    {
        // Keep the match's rule and setquad override through deaths, spectating,
        // pauses and reconnects. Only the prematch roster sets the default.
        if (clanring_state & (CLANRING_MATCH_STARTED | CLANRING_MATCH_OVER))
            want_ghost = g1v1_in_effect;
        else
            want_ghost = G1v1_MatchIsDuel();
    }
    else
    {
        active = CountActivePlayersDM();
        want_ghost = (active == 2);
    }

    if (want_ghost)
    {
        // Entering or staying in 1v1
        if (!g1v1_in_effect)
        {
            // First tick entering 1v1: remember server's pre-1v1 setquad and default to OFF
            g1v1_in_effect     = TRUE;
            g1v1_saved_no_quad = (clanring_playmode & CLANRING_NO_QUAD) != 0;

            if (!g1v1_quad_override && !(clanring_playmode & CLANRING_NO_QUAD))
            {
                clanring_playmode = clanring_playmode | CLANRING_NO_QUAD; // default OFF in 1v1
                utils_set_cvar("samelevel", clanring_playmode);
            }
            g1v1_quad_ghosted = (clanring_playmode & CLANRING_NO_QUAD) != 0;
            g1v1_quad_alpha_cached = ffa_item_alpha_enabled() ? ffa_item_alpha_value() : -1;
            G1v1_UpdateQuadAlpha(g1v1_quad_ghosted);
        }
        else
        {
            // While in 1v1, ghost state follows the NO_QUAD bit (toggled by setquad).
            // Also refresh when the effective FFA item alpha (cr_ffa_item_alpha) changes.
            local float want_ghosted = ((clanring_playmode & CLANRING_NO_QUAD) != 0);
            local float want_alpha = ffa_item_alpha_enabled() ? ffa_item_alpha_value() : -1;
            if ((want_ghosted != g1v1_quad_ghosted) || (want_alpha != g1v1_quad_alpha_cached))
            {
                g1v1_quad_ghosted = want_ghosted;
                g1v1_quad_alpha_cached = want_alpha;
                G1v1_UpdateQuadAlpha(g1v1_quad_ghosted);
            }
        }
        return;
    }

    // Not 1v1 anymore: leaving the window
    if (g1v1_in_effect)
    {
        g1v1_in_effect   = FALSE;
        g1v1_quad_ghosted = FALSE;
        G1v1_UpdateQuadAlpha(FALSE);

        // Explicit choices survive leaving/reentering the duel roster too.
        if (g1v1_quad_override)
            g1v1_saved_no_quad = (clanring_playmode & CLANRING_NO_QUAD) != 0;

        // Restore pre-1v1 setquad state only when no explicit choice replaced it.
        if (g1v1_saved_no_quad)
        {
            // Remove any FFA ghost now that the 1v1 pickup guard is gone.
            utils_do_item(votables_disable_item, "item_artifact_super_damage");
            if (!(clanring_playmode & CLANRING_NO_QUAD))
            {
                clanring_playmode = clanring_playmode | CLANRING_NO_QUAD;
                bprint("Quad disabled\n");
                utils_set_cvar("samelevel", clanring_playmode);
            }
        }
        else
        {
            // was ON before 1v1
            if (clanring_playmode & CLANRING_NO_QUAD)
            {
                clanring_playmode = clanring_playmode - CLANRING_NO_QUAD;
                utils_do_item(SUB_regen, "item_artifact_super_damage");
                bprint("Quad enabled\n");
                utils_set_cvar("samelevel", clanring_playmode);
            }
        }
    }
};

// C L E A R   A F K   S T A T U S
//

void (entity client) clear_afk_status =
{
    // Call only for player activity, never for a forced spawn or mode change.
    client.afk_time = time;
    client.afk_chat_confirmed = FALSE;

    if (client.style & CLANRING_AFK_CLIENT && (client.style & CLANRING_CONNECTED))
    {
        local entity oldself = self;
        self = client;

        self.style &= ~CLANRING_AFK_CLIENT;
        clear_name();
        forceinfokey(self, "afk","no");// woods
        forceinfokey(self, "chat", "0");  // Set chat status to normal
        
        self = oldself;
    }
}

//woods
/*
mode: dm, ctf, ra, ca, wipeout, airshot, dmm4
playmode: match, ffa, practice
*/

//Used for QSSM parsing
void () server_set_infokey_modes =
{
    local string zmode = "", pmode = "";
    hh_hud_enabled = 0;

    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        pmode = "match";

        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            zmode = "ctf";
        else
            zmode = "dm";
    }
    else
    {
        if (clanring_playmode & CLANRING_NORMAL_MODE)
        {
            if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            {
                pmode = "pug";
                zmode = "ctf";
            }
            else
            {
                if (teamplay)
                {
                    pmode = "pug";
                    zmode = "dm";
                }
                else
                {
                    pmode = "ffa";
                    zmode = "dm";
                }
            }
        }
        else
        {
            if (clanring_playmode & CLANRING_PRACTICE_MODE)
            {
                zmode = ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG) ? "ctf":"dm");
                pmode = "practice";
            }
        }
    }

    if ((mode_is_arena()))
    {
        pmode = "match";
        zmode = "arena";

             if (clanring_playmode & CLANRING_WIPEOUT_MODE) zmode = "wipeout";
        else if (clanring_playmode & CLANRING_DMM4_MODE) 	zmode = "dmm4";
        else if (clanring_playmode & CLANRING_CA_MODE) 		zmode = "clanarena";
        else if (clanring_playmode & CLANRING_RA_MODE) 		zmode = "rocketarena";
        else if (clanring_playmode & CLANRING_AIRSHOT_MODE) zmode = "airshot";
    //else if (clanring_playmode & CLANRING_FREEZETAG_MODE) zmode = "freezetag";
    }
    else if (clanring_playmode & CLANRING_HH_MODE)
    {
        pmode = teamplay ? "pug" : "ffa";
        zmode = "headhunters";
    }
    forceinfokey(world, "gametype", zmode);	//for json output; gamemode = gametype + playmode ("CTF PickUp", "CA Match", "TDM Practice")
    forceinfokey(world, "mode", zmode);
    forceinfokey(world, "playmode", pmode);
    arena_update_round_infokeys();
};

void (float force) server_sync_pause_infokey =
{
    local string current;
    local float paused;
    local string desired;

    paused = ((clanring_state & CLANRING_MATCH_PAUSED) ? TRUE : FALSE);
    if (!force && paused == server_pause_infokey_state)
        return;

    desired = (paused ? "on" : "off");
    current = infokey(world, "matchpaused");
    server_pause_infokey_state = paused;
    if (!force && current == desired)
        return;

    forceinfokey(world, "matchpaused", desired);
};

void () server_sync_matchtime_infokey =
{
    if (clanring_config_batching)
    {
        clanring_matchtime_sync_pending = TRUE;
        return;
    }

    forceinfokey(world, "matchtime", ftos(clanring_timelimit));
    clanring_matchtime_sync_pending = FALSE;
};

/**/
void () W_Precache;

float(float playmode) clanring_startup_mode_bits =
{
    local float bits;

    if (playmode & CLANRING_HH_MODE)
        return CLANRING_HH_MODE;
    if (playmode & CLANRING_RA_MODE)
        return CLANRING_RA_MODE;
    if (playmode & CLANRING_CA_MODE)
    {
        bits = CLANRING_CA_MODE;
        if (playmode & CLANRING_WIPEOUT_MODE)
            bits = bits | CLANRING_WIPEOUT_MODE;
        return bits;
    }
    if (playmode & CLANRING_DMM4_MODE)
        return CLANRING_DMM4_MODE;
    if (playmode & CLANRING_AIRSHOT_MODE)
        return CLANRING_AIRSHOT_MODE;

    bits = 0;
    if (playmode & CLANRING_PRACTICE_MODE)
        bits = CLANRING_PRACTICE_MODE;
    else if (playmode & CLANRING_MATCH_MODE)
        bits = CLANRING_MATCH_MODE;
    else if (playmode & CLANRING_NORMAL_MODE)
        bits = CLANRING_NORMAL_MODE;

    if (bits && (playmode & CLANRING_CAPTURE_THE_FLAG))
        bits = bits | CLANRING_CAPTURE_THE_FLAG;

    return bits;
};

float(float playmode) clanring_clear_startup_mode_bits =
{
    playmode = playmode - (playmode & CLANRING_NORMAL_MODE);
    playmode = playmode - (playmode & CLANRING_MATCH_MODE);
    playmode = playmode - (playmode & CLANRING_PRACTICE_MODE);
    playmode = playmode - (playmode & CLANRING_CAPTURE_THE_FLAG);
    playmode = playmode - (playmode & CLANRING_WIPEOUT_MODE);
    playmode = playmode - (playmode & CLANRING_AIRSHOT_MODE);
    playmode = playmode - (playmode & CLANRING_DMM4_MODE);
    playmode = playmode - (playmode & CLANRING_CA_MODE);
    playmode = playmode - (playmode & CLANRING_RA_MODE);
    playmode = playmode - (playmode & CLANRING_HH_MODE);
    return playmode;
};

float(float playmode) clanring_has_explicit_startup_mode =
{
    return clanring_startup_mode_bits(playmode);
};

//
//  I N I T  W O R L D
//
//  Called from worldspawn in World.qc
//
void () clanring_init_world =
{
    local float mode;
    local float startup_playmode;
    local float current_startup_bits;
    local float desired_startup_bits;
    local string szmode;
    local float temp;

    // Reset map-scoped team info generation on each level load.
    team_info_global_gen = 0;

    // Key the ghost address fingerprint per map, so a collision cannot be
    // worked out against a hash an attacker knows in advance.
    clanring_ghost_key = floor(random() * 65536);
    clanring_ghost_probe_fails = 0;
    clanring_ghost_probe_seen = 0;
    clanring_ghost_probe_wait = 0;

    //CRMOD - string to be used throughout code to show version number.
    //version.year.month.day
    string vstring = strftime(TRUE, "%y.%m");

    clanring_version        = strzone(sprintf("\bClanRing\b\n(v1.%s)",vstring));		// This is used in the server console, the 'vinfo' display, and on connect.
    clanring_version_info   = strzone(sprintf("nqCRx (v1.%s)",vstring));				// Legacy compatibility value for the forced server infokey named "mod".
    clanring_modname_info   = strzone(sprintf("CRMod 7 (v1.%s)",vstring));				// Human-facing serverinfo key for newer clients/tools.
    clanring_version_number = strzone(sprintf("(1.%s)",vstring));						// This is only used once when typing 'commands' in the server console. :|
    //clanring_version_red    = strzone(sprintf("\bClanRing\b\nCRx (v1.%s)",vstring));	// This isn't used anywhere :(

    // Initialize sentinel
    clanring_sentinel = spawn();
    banent = spawn();

    registercvar("cr_startmode", "0");
    registercvar("cr_ffa_start_delay", "3");
    registercvar("cr_ffa_item_alpha", "0.5");
    registercvar("cr_ffa_item_alpha_time", "5");
    registercvar("cr_vote_duration", "20");
    registercvar("cr_vote_unique_ip", "1");
    registercvar("cr_vote_unique_ip_exempt_private", "0");
    registercvar("cr_vote_unique_ip_admin_exempt", "1");
    registercvar("cr_autotrack", "0");
    clanring_playmode = cvar("samelevel");
    startup_playmode = cvar("cr_startmode");
    current_startup_bits = clanring_startup_mode_bits(clanring_playmode);
    desired_startup_bits = clanring_startup_mode_bits(startup_playmode);
    if (clanring_has_explicit_startup_mode(startup_playmode)
        && current_startup_bits != desired_startup_bits)
    {
        clanring_playmode = clanring_clear_startup_mode_bits(clanring_playmode);
        clanring_playmode = clanring_playmode | desired_startup_bits;
        utils_set_cvar("samelevel", clanring_playmode);
    }
    // RA spawn definitions must be loaded before clients receive their first
    // placement; the normal delayed config pass is too late for map entry.
    ra_load_submap_config();
    ra_submap_init_world();
    clanring_refresh_pak0_only();
    clanring_gameconfig = cvar("gamecfg");	//R00k TODO: migrate settings
    clanring_apply_pak0_only_mode();
    clanring_clear_matchsounds();
    ra_apply_worldspawn_gravity();

    if (!(clanring_playmode & CLANRING_CAPTURE_THE_FLAG))
    {
        forceinfokey (world, "red flag","");
        forceinfokey (world, "blue flag","");
    }

    if ((clanring_state & CLANRING_MATCH_STARTED)||(!(gameover)))	//Only update if game is on-going.
        clanring_sentinel.matchTime = time;

    clanring_sentinel.next_player = world;
    clanring_sentinel.next_team = world;
    clanring_sentinel.next_camera = world;
    clanring_sentinel.clanring_chase_score = CLANRING_NEGINF;

    // Initialize user map names, MOTD, and hotspots, etc..
    userdefs_init_world();
    motd_init_world();
    score_init_world();
    match_init_world();
    
    // Load disconnect log from persistent storage
    utils_load_disconnect_log();

    // Restore private-lock state across map changes.
    lockdown_restore_from_cvars();
    
    // Set the server time offset to maintain continuity across map changes
    // The offset should already be loaded from the file, no need to modify it here
    //quaketag_init_world();
    if (isFTEserver)
        autocvar(nqfriction, "1");	//Set this to 1 if using FTE as a server with sv_nqplayerphysics 0 to simulate NQ bunnyhopping but allowing QW clients to use prediction.

    temp = 0;

    while(temp < 10)
    {
        array_password[temp] = 0;
        temp += 1;
    }

    // Hack to allow console to emulate an administrator
    world.style = CLANRING_ADMINISTRATOR;

    // Precache sounds
    precache_sound("wizard/wsight.wav");
    precache_sound("doors/drclos4.wav");
    precache_sound("demon/sight2.wav");
    precache_sound("dog/dsight.wav");
    precache_sound("knight/ksight.wav");
    precache_sound("ogre/ogwake.wav");
    precache_sound("shambler/ssight.wav");
    precache_sound("soldier/sight1.wav");
    clanring_precache_compat_sound("crx/goodstat.wav", "");
    clanring_precache_compat_sound("crx/congrats.wav", "");
    clanring_precache_compat_sound("crx/hiscore.wav", "");
    clanring_precache_compat_sound("crx/laugh3.wav", "");
    clanring_precache_compat_sound("crx/laugh6.wav", "");
    //end
    clanring_precache_compat_sound("ra/gong.wav", "");
    // legacy tip-check gag sounds
    precache_sound ("player/death1.wav");
    precache_sound ("player/death2.wav");
    precache_sound ("player/death3.wav");
    precache_sound ("player/pain2.wav");
    precache_sound ("player/pain4.wav");
    precache_sound ("player/gasp1.wav");

    //	qsmack_init_server ();

    // q14ever visuals: primary + fallbacks
    precache_model("progs/missile.mdl");   // stock rocket


    quaketag_init_world();

    // Check to see if we need to initialize the server
    if (!(clanring_playmode & CLANRING_SERVER_INITIALIZED))
    {
        print("Initializing Server...[");
        print(clanring_version_info,"]\n");
        // Set aliases for console commands
        console_set_aliases ();

        // Initialize global variables
        cvar_set ("scratch1", "1");//level index
        cvar_set ("scratch2", "0");//overtime
        cvar_set ("scratch3", "2");//maxteams

        serverflags	= 0;

        // TODO:
        // clanring_gameconfig 	= clanring_gameconfig | CLANRING_EXTENDED_OBITS;
        // clanring_gameconfig 	= clanring_gameconfig | CLANRING_RUNETOSS;	//can toss runes on by default.

        clanring_playmode 	= clanring_playmode | CLANRING_EXTENDED_OBITS;
        clanring_playmode 	= clanring_playmode | CLANRING_RUNETOSS;	//can toss runes on by default.

        // Respect an explicit first-boot startup mode when one was seeded by
        // server.cfg/engine.cfg. DM/CTF needs a base mode bit; arena and
        // special modes are standalone.
        if (!clanring_has_explicit_startup_mode(clanring_playmode))
        {
        clanring_playmode 	= clanring_playmode | CLANRING_MATCH_MODE;
            clanring_playmode 	= clanring_playmode | CLANRING_CAPTURE_THE_FLAG;
        }

        clanring_playmode 	= clanring_playmode | CLANRING_SERVER_INITIALIZED;
        clanring_state 		= clanring_state 	| CLANRING_TEAM_CAPTURE_CUSTOM;

        utils_set_cvar("samelevel", clanring_playmode);
        utils_set_cvar("gamecfg", clanring_gameconfig);
    }//initialized

    // Get/set console variables
    teamplay = cvar("teamplay");
    clanring_set_teamplay(-1);
    timelimit = (cvar("timelimit") * 60);

    clanring_ffa_start_lock_config_ready = FALSE;
    clanring_ffa_start_lock_start_time = time;
    clanring_ffa_start_lock_timer_last = 0;
    ffa_start_lock_refresh();

    //R00k: this is CRCTF not 3waveCTF anymore. I prefer a smooth hook with better physics.
    //Zoid originally had hook speeds in version 1.0 at 1000 x 1000, then changed in 2.0 to 800x1000!
    //I set it to 1200 x 850, which is more FLUID! 1000x800 kinda worked but some standard hook tricks were lost...

    hookspeedfire = 1200;
    hookspeedpull = 850;

    if (mode_is_arena())
        default_nextmap = "dm3";
    else if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
        default_nextmap = "ctf1";
    else
        default_nextmap = "start";

    // Set global variables
    clanring_level 			= cvar("scratch1");
    if (clanring_level < 1) clanring_level = 1;
    clanring_overtime 		= cvar("scratch2");
    clanring_maxteams 		= cvar("scratch3");
    clanring_levelcount 	= 0; // - This is used throughout to check that levels.cfg has been read...
    clanring_lastcount 		= 0; // - used to count how many maps are listed in levels.cfg so we know when to recycle.
//	clanring_player_ids 	= 1;
    clanring_devparam 		= 0;
    clanring_nextcheck 		= time;
    clanring_nextcheck2 	= time;
    clanring_request 		= world;

    clanring_state 			= 0;
    //dm_num_spawns 	= 0;//R00k: Why reset this? the spawns are counted at map load before this init is called?
    clanring_num_starts 	= 0;
    clanring_num_cameras 	= 0;
    clanring_debug_client 	= world;

    clanring_best_chase_target 	= world;
    clanring_current_chase_target = world;

    clanring_chase_delay 		= 0;

    clanring_best_camera 		= world;
    clanring_current_camera 	= world;
    clanring_camera_delay 		= 0;
    auto_parm1 					= 600; 	// only rocket bonus
    auto_parm2 					= 1000; // pent proximity bonus
    auto_parm3 					= 500; 	// quad proximity bonus
    auto_parm4 					= 0;
    clanring_pent 				= world;
    clanring_quad 				= world;

    clanring_autotrack_mode		= cvar("cr_autotrack");
    clanring_autotrack_event	= FALSE;
    clanring_autotrack_hint		= world;
    clanring_autotrack_rl_taken	= FALSE;
    clanring_autotrack_predict_next = 0;

    clanring_afk_check 			= 300; 	//R00k: 5 MINUTES default for AFK status.
    clanring_afk_timeout 		= 1800; //Time to kick after AFK (30 minutes).

    utils_make_scheduled_event(clanring_find_powerups, 5);

    if (!(clanring_playmode & CLANRING_CAPTURE_THE_FLAG))
    {
        clanring_playmode |= CLANRING_NO_HOOK;// Default hook off for non-CTF modes, including Head Hunters.
    }

    if ((clanring_playmode & CLANRING_MATCH_MODE) || (clanring_playmode & CLANRING_DMM4_MODE) || (clanring_playmode & CLANRING_AIRSHOT_MODE))
    {
        clanring_timelimit = cvar("timelimit");
        if ((clanring_timelimit == 0) && (clanring_playmode & CLANRING_MATCH_MODE))
            clanring_timelimit = 20;
        else if (clanring_timelimit == 0)
            clanring_timelimit = 0;
        else if (clanring_timelimit < 2)
            clanring_timelimit = 2;
        default_timelimit = clanring_timelimit;//R00k added
        match_show_timelimit();
        server_sync_matchtime_infokey();//R00k: requested by Woods.
    }
    else
        default_timelimit = clanring_timelimit = 20;

    if ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG) && (clanring_playmode & CLANRING_NORMAL_MODE))//Defaults for Pub CTF mode
    {
        clanring_state = clanring_state - (clanring_state & CLANRING_TEAM_CAPTURE_CUSTOM);
        cvar_set("teamplay","1");
        clanring_set_teamplay(1);
        cvar_set("fraglimit","150");
        clanring_set_fraglimit(150);
        cvar_set("timelimit","30");
        timelimit = (cvar("timelimit")*60);
    }
    else
    if ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG) && (clanring_playmode & CLANRING_PRACTICE_MODE))
        clanring_state = clanring_state | CLANRING_TEAM_CAPTURE_CUSTOM;
    else if ((clanring_playmode & CLANRING_PRACTICE_MODE) && !(clanring_playmode & CLANRING_CAPTURE_THE_FLAG))
    {
        // Practice DM/RA/etc should be FFA: ensure friendly fire is enabled
        cvar_set("teamplay","0");
        clanring_set_teamplay(0);
    }
    else
    if ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG) && (clanring_playmode & CLANRING_MATCH_MODE))
    {
        cvar_set("teamplay","1");
        clanring_set_teamplay(1);
        clanring_state = clanring_state | CLANRING_TEAM_CAPTURE_CUSTOM;
    }
    else if (!(clanring_playmode & CLANRING_CAPTURE_THE_FLAG) && !(clanring_playmode & CLANRING_NO_HOOK)
        &&	!(clanring_state & CLANRING_TEAM_CAPTURE_CUSTOM))
    {
        clanring_state = clanring_state | CLANRING_TEAM_CAPTURE_CUSTOM;
    }

    W_Precache ();
    // show mode
    mode = options_get_mode();
    szmode = strings_get_mode(mode);
    cprint2(szmode, " mode\n");

    if (mode_is_arena() == TRUE)
    {
        arena_precache();
        arena_init_world();
    }

    if (clanring_gameconfig & CLANRING_ENABLE_MATCHSOUNDS)
        clanring_precache_matchsounds();

    if (clanring_gameconfig & CLANRING_DROP_DEATH_SHARDS)
    {
        if (clanring_shard_model() != "")
            precache_model(clanring_shard_model());
        if (clanring_shard_sound() != "")
            precache_sound(clanring_shard_sound());
    }

    // schedule the config files for a bit later so that they don't
    // get loaded twice on startup
    utils_make_scheduled_event(clanring_exec_configs, 1);
    utils_make_scheduled_event(ra_validate_submap_spawns, 0.1);
    if (clanring_playmode & CLANRING_HH_MODE)
        utils_make_scheduled_event(hh_startup, 0.2);
    // spawn runes if enabled, wait for the cfg to be read.
    utils_make_scheduled_event(StartRuneSpawnStart, 2);
    // fix the start teleport bug
    utils_make_scheduled_event(clanring_remove_start_teleport, 3);

    // Keep legacy mod token for older QSS-M clients and publish a human-facing name separately.
    forceinfokey(world, "mod", clanring_version_info);
    forceinfokey(world, "modname", clanring_modname_info);
    server_set_infokey_modes();
    server_sync_pause_infokey(TRUE);
};

//
//  R E M O V E  S T A R T  T E L E P O R T
//
void () clanring_remove_start_teleport =
{
    if (mapname == "start")
    {
        other = find(world, classname, "trigger_teleport");
        while (other)
        {
            if (other.absmin_z < -600)
            {
                remove(other);
                observer_teleport_cache_ready = FALSE;
                cprint("\"start: bad teleport removed (this is not an error)\"\n");
            }
            other = find(other, classname, "trigger_teleport");
        }
    }
    remove(self);
};

//
//  F I N D  P O W E R U P S
//
void () clanring_find_powerups =
{
    clanring_quad = find(world, classname, "item_artifact_super_damage");
    clanring_pent = find(world, classname, "item_artifact_invulnerability");
    remove(self);
};

//
//  S E T  T E A M P L A Y
//
//  Sets the teamplay server variable to show teamplay and "ClanRing4.0".
//  If value = -1 then the teamplay variable is preserved; otherwise it
//  is changed to 'value'.
//
void (float value) clanring_set_teamplay =
{
    local string temp;

    if (value != -1)
        teamplay = value;
    temp = ftos(teamplay);
    localcmd3("teamplay \"", temp, "\"\n");
};

string () clanring_query_mode_label =
{
    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            return "CRCTF Match";

        if (teamplay)
            return "CRMod++ Match";

        return "CRMod++ Duel";
    }

    if (mode_is_arena())
    {
        if (clanring_playmode & CLANRING_AIRSHOT_MODE)
            return "Airshot";

        if (clanring_playmode & CLANRING_DMM4_MODE)
            return "PovDuel";

        if (clanring_playmode & CLANRING_RA_MODE)
            return "RocketArena";

        if (clanring_playmode & CLANRING_CA_MODE)
        {
            if (clanring_playmode & CLANRING_WIPEOUT_MODE)
                return "ClanArenaWipeout";

            return "ClanArena";
        }
    }

    if (clanring_playmode & CLANRING_HH_MODE)
    {
        if (teamplay)
            return "ClanRing Head Hunters Team";

        return "ClanRing Head Hunters FFA";
    }

    if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
    {
        if (clanring_playmode & CLANRING_PRACTICE_MODE)
            return "CRCTF Practice";

        return "CRCTF PickUp";
    }

    if (clanring_playmode & CLANRING_PRACTICE_MODE)
        return "ClanRing Practice";

    if (teamplay)
        return "ClanRing Team DeathMatch";

    return "ClanRing Classic";
};

//
//  S E T  F R A G L I M I T
//
//  Sets the fraglimit server variable and updates the legacy server-query
//  banner to reflect the current mode.  If value = -1 then the fraglimit
//  variable is preserved; otherwise it is changed to 'value'.
//
void (float value) clanring_set_fraglimit =
{
    local string temp;

    if (value != -1)
        utils_set_cvar("fraglimit", value);

    fraglimit = cvar("fraglimit");

    // Rocket Arena uses ra_wins as its actual match target.
    // Keep it synchronized with fraglimit so frag votes apply to RA.
    if (clanring_playmode & CLANRING_RA_MODE)
    {
        if (fraglimit <= 0)
        {
            fraglimit = 10;
            utils_set_cvar("fraglimit", fraglimit);
        }
        ra_wins = fraglimit;
    }

    temp = ftos(fraglimit);
    localcmd4("fraglimit \"", temp, " : ", clanring_query_mode_label());
                localcmd("\"\n");
};

void () clanring_set_warp_aliases =
{
    local entity temp;
    local float index, limit, chunks;
    local string batch, line;

    temp = self;
    self = self.owner;

    if ((self == world) || !(self.style & CLANRING_CONNECTED))
    {
        self = temp;
        remove(self);
        return;
    }

    limit = (WARP_CATEGORY_SIZE * WARP_MAPLIST_SIZE);
    index = temp.cnt;
    if (index < 1)
        index = 1;

    batch = "";
    chunks = 0;

    // Batch and pace map warp aliases across ticks so large warp.cfg lists
    // do not burst thousands of bytes in a single connect frame.
    while (index < limit)
    {
        if (warpmap[index].name != "")
        {
            line = sprintf("alias %s cmd %s\n", warpmap[index].name, warpmap[index].name);
            if (strlen(line) > 380)
            {
                // can never fit in a batch; skip rather than retry forever
                dprint(sprintf("warp: skipping oversized warp entry \"%s\"\n", warpmap[index].name));
                index = index + 1;
                continue;
            }
            if ((strlen(batch) + strlen(line)) > 380)
            {
                stuffcmd(self, batch);
                batch = "";
                chunks = chunks + 1;
                if (chunks >= 2)
                    break;      // resend this index next tick
                continue;       // retry this line in a fresh batch
            }
            batch = strcat(batch, line);
        }
        index = index + 1;
    }

    if (batch != "")
        stuffcmd(self, batch);

    if (index < limit)
    {
        self = temp;
        self.cnt = index;
        self.nextthink = time + 0.05;
        self.think = clanring_set_warp_aliases;
        return;
    }

    // send this LAST to make sure that the client received all aliases, then
    // run it: impulse 180 sets CLANRING_FOUND_BINDINGS only once the client has
    // actually processed everything above (so a mid-delivery map change can't
    // carry a false "bindings found" flag into the next map via parm10).
    stuffcmd(self, "alias crx_ignorethis \"impulse 180;\"\n");
    stuffcmd(self, "crx_ignorethis\n");

    self = temp;
    remove(self);
};

//
//  S E T  A L I A S E S
//
//  This is scheduled using a temporary entity; the client
//  is stored in self.owner.
//
void () clanring_set_mode_aliases =
{
    if (clanring_playmode & CLANRING_HH_MODE)
    {
        stuffcmd(self,
            "alias hook impulse 22\n"
            "alias dropammo impulse 20\n"
            "alias dropweapon impulse 21\n"
            "alias rune-use echo rune-use is unavailable in Head Hunters.\n"
            "alias flagstatus echo flagstatus is unavailable in Head Hunters.\n");
        stuffcmd(self,
            "alias passhead impulse 9\n"
            "alias tosshead impulse 9\n"
            "alias hhcall impulse 26\n"
            "alias callmate impulse 26\n"
            "alias hhhelp impulse 23\n"
            "alias headhelp impulse 23\n"
            "alias throwweapon impulse 21\n"
            "alias throwammo impulse 20\n");
    }
    else
    {
        stuffcmd(self,
            "alias hook impulse 22\n"
            "alias dropammo impulse 20\n"
            "alias rune-use impulse 20\n"
            "alias dropweapon impulse 21\n"
            "alias flagstatus impulse 23\n"
            "alias passhead echo passhead is only available in Head Hunters.\n"
            "alias tosshead echo tosshead is only available in Head Hunters.\n");
        stuffcmd(self,
            "alias hhcall echo hhcall is only available in Head Hunters.\n"
            "alias callmate echo callmate is only available in Head Hunters.\n"
            "alias hhhelp echo hhhelp is only available in Head Hunters.\n"
            "alias headhelp echo headhelp is only available in Head Hunters.\n"
            "alias throwweapon echo throwweapon is only available in Head Hunters.\n"
            "alias throwammo echo throwammo is only available in Head Hunters.\n");
    }
};
void () clanring_set_aliases =
{
    local entity temp;

    temp = self;
    self = self.owner;

    // Check for binds
    if (self.style & CLANRING_FOUND_BINDINGS)
    {
        clanring_set_mode_aliases();
        self = temp;
        remove(self);
        return;
    }

    //sprint3(self, "Sending ", clanring_version, " bindings\n");

    // Cheat fixes and core command aliases (batched to reduce SVC_STUFFCMD overhead)
    stuffcmd(self,
        "alias r_ambient echo r_ambient has been disabled on this server.\n"
        "alias dbbinds impulse 58\n"
        "alias help-server impulse 100\n"
        "alias helpserver impulse 100\n"
        "alias help-observer impulse 101\n"
        "alias rules impulse 103\n"
        "alias teamplay impulse 103\n"
        "alias deathmatch impulse 103\n"
        "alias timelimit impulse 103\n"
        "alias fraglimit impulse 103\n"
        "alias noexit impulse 103\n");
    stuffcmd(self,
        "alias help-misc impulse 105\n"
        "alias commands impulse 106\n"
        "alias levels impulse 102\n"
        "alias warp impulse 107\n"
        "alias admin impulse 108\n"
        "alias motd impulse 109\n"
        "alias admins impulse 110\n"
        "alias autoweapon impulse 114\n"
        "alias aw impulse 114\n"
        "alias yes impulse 115\n"
        "alias no impulse 116\n"
        "alias vinfo impulse 117\n"
        "alias ticrate impulse 118\n"
        "alias shownick cmd shownick\n");
    stuffcmd(self,
        "alias ready impulse 120\n"
        "alias notready impulse 121\n"
        "alias unlock impulse 122\n"
        "alias ready? impulse 123\n"
        "alias timerstop impulse 124\n"
        "alias timerstart impulse 125\n"
        "alias ghostcode echo You do not have a ghost\n"
        "alias ghostlist impulse 126\n"
        "alias ghost impulse 127\n"
        "alias score impulse 128\n"
        "alias help-match impulse 129\n"
        "alias lock impulse 130\n"
        "alias rockets impulse 133\n");
    stuffcmd(self,
        "alias rpickup impulse 134\n"
        "alias observer impulse 140\n"
        "alias walk impulse 141\n"
        "alias flyme impulse 142\n"
        "alias chase impulse 143\n"
        "alias chasecam impulse 143\n"
        "alias help-walk impulse 144\n"
        "alias help-fly impulse 145\n"
        "alias help-chase impulse 146\n"
        "alias commentary impulse 147\n"
        "alias headsup impulse 148\n"
        "alias eyecam cmd eyecam\n"
        "alias tourney impulse 151\n"
        "alias camera impulse 153\n");
    stuffcmd(self,
        "alias autocam impulse 154\n"
        "alias autocamera impulse 154\n"
        "alias quaketv impulse 154\n"
        "alias autochase impulse 155\n"
        "alias help-camera impulse 156\n"
        "alias autopov impulse 157\n"
        "alias pentstats impulse 169\n"
        "alias killstats impulse 170\n"
        "alias efficiency impulse 171\n"
        "alias eff impulse 171\n"
        "alias stats impulse 172\n"
        "alias quadstats impulse 173\n"
        "alias badstats impulse 174\n");
    stuffcmd(self,
        "alias teamstats impulse 175\n"
        "alias flagstats impulse 176\n"
        "alias per impulse 177\n"
        "alias autostats impulse 178\n"
        "alias w5 \"wait;wait;wait;wait;wait\"\n"
        "alias red \";color 4;w5;ready;\"\n"
        "alias blue \";color 13;w5;ready;\"\n"
        "alias help-stats impulse 179\n"
        "alias init echo\n"
        "alias +hook impulse 98\n"
        "alias -hook impulse 97\n"
        "alias droprune impulse 19\n"
        "alias nextmap impulse 199\n"
        "alias faststart impulse 209\n"
        "alias afk impulse 57\n");
    stuffcmd(self,
        "alias afkon cmd afkon\n"
        "alias afkoff cmd afkoff\n"
        "alias captimes impulse 58\n"
        "alias highscores impulse 58\n"
        "alias modes impulse 181\n"
        "alias gameplay impulse 182\n"
        "alias watch impulse 183\n"
        "alias stat impulse 184\n"
        "alias misc impulse 185\n"
        "alias modhelp impulse 186\n"
        "alias dstats cmd dstats\n"
        "alias wtstats cmd wtstats\n"
        "alias itstats cmd itstats\n"
        "alias altents cmd altents\n");
    stuffcmd(self,
        "alias last cmd last\n"
        "alias lastscores cmd lastscores\n"
        "alias pos_save cmd pos_save\n"
        "alias pos_move cmd pos_move\n"
        "alias pos_show cmd pos_show\n"
        "alias pos_origin cmd pos_origin\n"
        "alias pos_angles cmd pos_angles\n"
        "alias lastplayers impulse 188\n");
    clanring_set_mode_aliases();

    // CLANRING_FOUND_BINDINGS is set by the crx_ignorethis probe (impulse 180)
    // at the end of the alias chain, not here, since delivery is still queued.

    // votable/menu aliases next, then the paced warp list (which removes temp)
    self = temp;
    self.nextthink = time + 0.02;
    self.think = votables_send_aliases;
};

//
//  P R E  S E T  A L I A S E S
//
void () clanring_pre_set_aliases =
{
    //sprint(self.owner, "\bUse \b-zone 512 \bif quake crashes\n");
    sprint(self.owner, "Type \bCOMMANDS\b for help\n");

    if (self.owner.style & CLANRING_OBSERVER)
    {
        if (clanring_playmode & CLANRING_PRACTICE_MODE)
            sprint(self.owner, "Type \bREADY\b to join\n");
        else if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)			//R00k
            sprint(self.owner, "Type \bRED\b or \bBLUE\b to join\n");
    }
    if ((clanring_playmode & CLANRING_NORMAL_MODE)
        && !(clanring_playmode & CLANRING_MATCH_MODE)
        && !(clanring_playmode & CLANRING_PRACTICE_MODE))
    {
        VoteMenu_RefreshNextmapLive();
        sprint(self.owner, sprintf("NextMap is %s.\n", nextmap));
    }
    self.think = clanring_set_aliases;
    self.nextthink = time + 1;
};

//
//  S E N D  I G N O R E  T H I S
//
void () clanring_send_ignore_this =
{
    // also test for ghost during autopause
    local entity ghostent;
    local float temp;

    stuffcmd(self.owner, "crx_ignorethis\n");	// test for binds
    // Tell a returning player their ghost code before any auto-restore below,
    // so the stuffed "ghost" uses this code rather than a stale alias.
    if (clanring_playmode & CLANRING_MATCH_MODE)
        match_notify_reconnect_ghost(self.owner);
    temp = 0;
    if (clanring_state & CLANRING_MATCH_PAUSED)
    {
        ghostent = find(world, classname, "clanring_ghost");
        while (ghostent)
        {
            if (ghostent.owner == world)
                temp = 1;
            ghostent = find(ghostent, classname, "clanring_ghost");
        }
    }
    if (temp)
        stuffcmd(self.owner, "ghost\n");

    self.think = clanring_pre_set_aliases;
    self.nextthink = time + 0.1;
};

//
//  I N I T  T H I N K
//
//  Called 0.5 seconds after a client connects.  Plays the wizard sound
//  and checks for an illegal name.
//
void () clanring_init_think =
{
    local entity temp;

    temp = self;
    self = self.owner;

    if (!(clanring_playmode & CLANRING_MATCH_MODE) || !(clanring_state & CLANRING_MATCH_STARTED))
        sound (world, CHAN_AUTO, "wizard/wsight.wav", 1, ATTN_NONE);

    if (utils_illegal_name (self.netname))
        stuffcmd(self, "name \bnew\bplayer\n");

    self.oldname = strzone(self.netname);

    self = temp;
    remove(self);
};

//
//  S H O W  M O D E
//
//  Show mode and help info to a player after they connect.
//
void () clanring_show_mode =
{
    utils_sync_name_overlays_to(self.owner);
    sprint2(self.owner, clanring_version, "\n");
    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            sprint(self.owner, "ctf match mode\n");
        else
            sprint(self.owner, "tdm match mode\n");
    }
    else
    {
        if (clanring_playmode & CLANRING_WIPEOUT_MODE)
            sprint(self.owner, "clan arena wipeout mode\n");
        else if (clanring_playmode & CLANRING_CA_MODE)
            sprint(self.owner, "clan arena mode\n");
        else if (clanring_playmode & CLANRING_DMM4_MODE)
            sprint(self.owner, "dmm4 duel mode\n");
        else if (clanring_playmode & CLANRING_AIRSHOT_MODE)
            sprint(self.owner, "airshot mode\n");
        else if (clanring_playmode & CLANRING_RA_MODE)
            sprint(self.owner, "rocket arena mode\n");
        else if (clanring_playmode & CLANRING_HH_MODE)
            sprint(self.owner, "head hunters mode\n");
        else if (clanring_playmode & CLANRING_PRACTICE_MODE)
            sprint(self.owner, "practice mode\n");
        else if (clanring_playmode & CLANRING_NORMAL_MODE)
        {
            if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
                sprint(self.owner, "pickup ctf mode\n");
            else
            {
                if (teamplay)
                    sprint(self.owner, "pickup tdm mode\n");
                else
                    sprint(self.owner, "normal ffa deathmatch mode\n");
            }
        }
    }
    remove(self);
};

//
//  S E N D  D E T E C T
//
//  Figure out if they're using DOSQuake, WINQuake or GLQuake.  Also send
//  a little gift for screenshots.
//
void () clanring_send_detect =
{
    local entity temp;

    temp = self;
    self = self.owner;
    self.style = self.style | CLANRING_WINQUAKE | CLANRING_GLQUAKE;
    // prevent screen shots in demo by aliasing coop to screenshot
    stuffcmd(self, "alias coop screenshot\n");
    stuffcmd(self, "alias detect impulse 62\n");
    stuffcmd(self, "alias gl_texturemode alias detect impulse 60\n");
    stuffcmd(self, "gl_texturemode\n");
    stuffcmd(self, "detect\n");
    self = temp;
    remove(self);
};

//
//  C H E C K  P L A Y E R  I N  L I S T
//
float () clanring_check_player_in_list =
{
    local entity e;
    local float check;

    e = clanring_sentinel;

    check = 16;//crash test (fixme: change from 16 to SV_MAXPLAYERS)

    while ((e != world) && (e.next_player))
    {
        if (check < 1)
            return FALSE;

        if (e.next_player == self)
            return TRUE;

        check = check - 1;
        e = e.next_player;
    }
    return FALSE;
};

//
//  P U T  P L A Y E R  I N  L I S T
//
//This is for stats in Classic Mode.
void () clanring_put_player_in_list =
{
    if (clanring_check_player_in_list() == FALSE)// just in case
    {
        self.next_player = clanring_sentinel.next_player;
        clanring_sentinel.next_player = self;
    }
};

//
//  R E M O V E  P L A Y E R  F R O M  L I S T
//
void () clanring_remove_player_from_list =
{
    local entity e;
    local float check;

    e = clanring_sentinel;

    check = 16;//lagouts can cause runaway loop errors

    while ((e != world) && (e.next_player != world))
    {
        if (check < 1)
            return;

        if (e.next_player == self)
        {
            e.next_player = self.next_player;
            self.next_player = world;
            return;
        }
        check = check - 1;
        e = e.next_player;
    }
};


//R00k: this finds teams active, and updates the scoreboard for new connecting clients
void () find_pqc_teamscore_teams =
{
    local entity e;

    if (mode_is_arena())
    {
        e = boss.next_team;

        while (e)
        {
            pqc_new_team (e.team2);
            pqc_team_frags(e.team2, e.wins);
            e = e.next_team;
        }
    }
    else
    {
        e = clanring_sentinel.next_team;

        while (e)
        {
            pqc_new_team (e.height);
            pqc_team_frags(e.height, e.frags);
            e = e.next_team;
        }
    }
};

//Identify/advertise the player's client in use.
string() server_find_myClient =
{    
    local string text = "";
    local string myClient;
    local string myClientLower;

    myClient = string_null;
    myClientLower = "";
    self.client = "Quake";

    myClient = infokey(self,"*ver");						//FTE and QSS
    self.client_ver_code = 0; // default

    if (myClient != "")
    {
        myClientLower = strtolower(myClient);
        if (substring(myClientLower, 0, 5) == "qss-m")
        {
            self.client = "QSS-M";
            self.client_ver_code = utils_semver_to_code(myClient);
        }
        else if (substring(myClientLower, 0, 3) == "fte")
            self.client = "FTE";
        else if (strstrofs(myClientLower, "ezquake", 0) >= 0)
            self.client = "ezQuake";

        text = (sprintf(" with %s.\n", myClient));
    }
    else
    {
        myClient = infokey(self,"*client");					//ezQuake/FTE/others
        if (myClient != "")
        {
            myClientLower = strtolower(myClient);

            if (substring(myClientLower, 0, 3) == "fte")
                self.client = "FTE";
            else if (substring(myClientLower, 0, 5) == "qss-m")
                self.client = "QSS-M";
            else if (strstrofs(myClientLower, "ezquake", 0) >= 0)
                self.client = "ezQuake";

            text = (sprintf(" with %s.\n", myClient));
        }
        else
        {
            myClient = infokey(self,"_crmod_client");		//Qrack/Zircon, found by server_probe_qrack/server_check_zircon (private key, survives map changes)
            if (myClient != "")
            {
                if (myClient == "Zircon")
                    self.client = "Zircon";
                else
                    self.client = "Qrack";
                text = (sprintf(" with %s.\n", myClient));
            }
            else
                text = ".\n";								//anything else
        }
    }

    // Optional connect-time client detection tracing.
    registercvar("cr_debug_client_detect", "0");
    if (cvar("cr_debug_client_detect") > 0)
    {
        bprint(sprintf("DEBUG client detect: %s *ver='%s' *client='%s' => '%s'\n",
            self.netname, infokey(self,"*ver"), infokey(self,"*client"), self.client));
    }

    return text;
 }

// woods -- Qrack sends no *ver, but answers any print containing ": q_version"
// with "say Qrack <version>" (say_team when cl_mm2). Probe unidentified clients,
// hold their "has connected" line briefly, and swallow the reply in
// SV_ParseClientCommand. No \x01 chat marker, so QSS-style clients ignore it.
void () server_qrack_probe_timeout =
{
    local entity player = self.owner;

    if (player.qprobe_event == self)
    {
        player.qprobe_event = world;
        if (!player.qprobe_announced && clienttype(player) == CLIENTTYPE_REAL)
        {
            player.qprobe_announced = TRUE;
            bprint (player.netname, " has connected.\n");
        }
    }
    remove(self);
};

void () server_probe_qrack =
{
    if (infokey(self, "_crmod_dpcheck") != "1")   // DarkPlaces-family clients never answer q_version
        sprint (self, "CRMod: q_version\n");
    self.qprobe_until = time + 10;	// late replies are still swallowed
    self.qprobe_announced = FALSE;
    self.qprobe_event = utils_make_scheduled_event(server_qrack_probe_timeout, 2);
};

// Returns TRUE if cmd was a q_version reply from Qrack and has been consumed.
float (string cmd) server_check_qrack_reply =
{
    local float args, ofs;
    local string arg0, ver;

    if (time >= self.qprobe_until)
        return FALSE;

    args = tokenize(cmd);
    if (args < 2)
        return FALSE;
    arg0 = argv(0);
    if ((arg0 != "say" && arg0 != "say_team") || argv(1) != "Qrack")
        return FALSE;

    // tokenize splits on parens, so take the raw text: "Qrack (x86_32) (build N)"
    ofs = strstrofs(cmd, "Qrack");
    ver = substring(cmd, ofs, 48);
    ver = strreplace("\n", "", ver);
    ver = strreplace("\"", "", ver);
    ver = strreplace("\\", "", ver);

    self.qprobe_until = 0;
    self.client = "Qrack";
    forceinfokey(self, "_crmod_client", ver);

    if (!self.qprobe_announced)
    {
        self.qprobe_announced = TRUE;
        bprint (self.netname, " has connected with ", ver, ".\n");
    }
    return TRUE;
};

// woods -- Zircon (a DarkPlaces fork, one of the few with protocol 666) sends no
// *ver, but always sends rate_burstsize during signon. That only marks the
// DarkPlaces family, so confirm with Zircon's own cvar via $ expansion before
// labelling it. Runs before spawn, so the result lives in private userinfo.
// Returns TRUE if cmd was our confirmation reply and has been consumed.
float (string cmd) server_check_zircon =
{
    local string arg0, val;

    if (tokenize(cmd) < 1)
        return FALSE;
    arg0 = argv(0);

    if (arg0 == "rate_burstsize")
    {
        if (infokey(self, "*ver") == "" && infokey(self, "*client") == "" && infokey(self, "_crmod_client") == "")
        {
            forceinfokey(self, "_crmod_dpcheck", "1");
            stuffcmd(self, "cmd crmod_zircon $cl_zircon_move\n");
        }
        return FALSE;   // still handled as usual
    }

    if (arg0 != "crmod_zircon")
        return FALSE;

    // cl_zircon_move may be 0 or 1; an unexpanded "$cl_zircon_move" means not Zircon
    val = argv(1);
    if (infokey(self, "_crmod_dpcheck") == "1" && val != "" && substring(val, 0, 1) != "$")
    {
        forceinfokey(self, "_crmod_dpcheck", "");
        forceinfokey(self, "_crmod_client", "Zircon");
        self.client = "Zircon";

        if (self.qprobe_event && !self.qprobe_announced)   // confirmed while the connect line is held
        {
            self.qprobe_announced = TRUE;
            bprint (self.netname, " has connected with Zircon.\n");
        }
    }
    return TRUE;    // never pass crmod_zircon on to the engine
};

//
//  C L I E N T  C O N N E C T
//
//  Called from ClientConnect in Client.qc when a client enters the
//  server.  This occurs when the client first connects over the network
//  and every time a new level is started.
//
void () clanring_client_connect =
{
    local string text = "";
    local string client_name;
        
	    if (parm10 & CLANRING_NEW_CLIENT)
	    {
	        // This is a new client (just connected over the network)
	        // Always show the join MOTD on fresh connects so the standard
	        // CRMOD join centerprint is reliable while testing and reconnecting.
	        motd_create();

        utils_make_scheduled_event(clanring_init_think, 0.5);
        // Get rid of the new client flag
        parm10	= parm10 - (parm10 & CLANRING_NEW_CLIENT);
        
        parm10 |= CLANRING_CONNECTED;

        // Set default observer flags
        parm12 = OBSERVER_FLY | OBSERVER_COMMENTARY;   // Default eyes, fallback to flymode

        parm13 = 0;

        stats_reset_player();

        utils_make_scheduled_event(find_pqc_teamscore_teams, 1.25);//R00k

        text = server_find_myClient();  //This also sets self.client

        // Only QSS-M chat status is trusted; clear everyone else on connect.
        client_name = strtolower(self.client);
        if (client_name != "qss-m")
            forceinfokey(self, "chat", "");

        if (text == ".\n")               // unidentified: no *ver, *client or saved Qrack key
            server_probe_qrack();       //announces once Qrack replies, or after a short timeout
        else
            bprint (self.netname," has connected", text);
    }
    else 
    {
        // Re-detect on level change in case *ver/*client arrived late on initial connect.
        if (!(self.client) || self.client == "Quake")
            server_find_myClient();

        // DecodeLevelParms restores AFK and elapsed time from spawn parms.
        // Check client status normally after spawning, without a delayed
        // restore that could mark a player AFK after they already returned.
        client_name = strtolower(self.client);
        if (client_name != "qss-m")
            forceinfokey(self, "chat", "");
    }

    // A missing/default chat key during level signon is not player activity.
    self.afk_chat_confirmed = FALSE;

    // Cache f_status preference once on connect/level-change.
    status_refresh_f_status_pref();
    self.hud_last_sig_ctf = -1;

    // Reset per-receiver delta-send state on connect and level transitions.
    team_info_reset_receiver_state();

    // send aliases if necessary
    utils_make_scheduled_event(clanring_send_ignore_this, 1);

    if ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
        && (clanring_playmode & CLANRING_MATCH_MODE)
        && !(clanring_state & CLANRING_MATCH_STARTED))
    {
        // Push prematch CTF spawn marker appearance for newly connected clients.
        match_refresh_spawn_markers();
    }

    //utils_make_scheduled_event(clanring_send_detect, 0.8);

	if (!(clanring_playmode & CLANRING_MATCH_MODE) && (mode_is_arena() == FALSE))
	{
		clanring_put_player_in_list();
	}

    utils_make_scheduled_event(clanring_show_mode, 0.5);

    // Force an initial PL emit on next periodic check (ensures a value appears even at 0%)
    self.packet_loss = -1;

    self.cnt = CLANRING_MAX_SUICIDES;  // numer of suicides allowed
    self.clanring_hack_count = -1;  // count of admin code attempts
//	self.finaldest_y = MOVETYPE_WALK;
    self.killed = 0;
    self.owner = world;      // no ghost
    self.clanring_ghostless = FALSE;
    self.clanring_ghost_fails = 0;
    self.clanring_ghost_wait = 0;
    self.trigger_field = world; // last spawn point
    self.use = SUB_Null;//used for voting/warp
    self.vote = 0;
    self.map_vote_slot = 0;
    self.vote_ip_notice_until = 0;
    self.style = 0;
    self.delayed_impulse = 0;
    self.clanring_cam_delay = 0;
    self.clanring_did_damage = time - 15;
    self.attack_finished = time - 10;
    self.style = self.style | CLANRING_GLQUAKE;//R00k: forced.
    // This is to prevent a condition where one player is another player's
    // movetarget, which can confuse the auto module.
    self.movetarget = world;
    self.name_ready = string_null;
    self.wait = time + 1;
    self.hack_timeout = 0;//Timer for bot scan
    self.ready_check_time = 0; //Initialize ready? command cooldown
    self.ready_reminder_checks = 0;
    self.join_time = time;
    qper_on_connect(self);

    parm10 = parm10 - (parm10 & (CLANRING_READY | CLANRING_KICK_CONFIRM | CLANRING_MOTD | CLANRING_SETTING_OPTIONS | CLANRING_SCOREBOARD | CLANRING_CONFIRM_LEAVE));

    if (mode_is_arena())
    {
        self.style 			= self.style | CLANRING_MOTD;//show new motd for changed gametypes.
        self.team2	     	= TEAM_SPECTATOR;
        self.next_team	    = world;
        self.frags          = 0;
        self.trigger_field  = world;
        self.skin	     	= 0;
        self.ca_player_flag	= PF_WAITING;
    }

    // Re-evaluate 1v1 auto-ghost on join
    AutoGhostQuad_Refresh();
};

void(entity player, float cast) Request_Poll_Vote;
//
//  C L I E N T  D I S C O N N E C T
//
//  Called from ClientDisconnect in Client.qc when a client leaves.
//            
void () clanring_client_disconnect =
{
    self.style = self.style - (self.style & (CLANRING_CONNECTED | CLANRING_BLUE_TEAM | CLANRING_RED_TEAM | CLANRING_AFK_CLIENT));

    self.plag                  	= 0;
    self.cnt                   	= 0;
    self.lagcount              	= 0;
    self.lagcheck              	= -30;
    self.finaldest_x 			= -30;
    self.items 					= self.items - (self.items & (IT_INVISIBILITY | IT_INVULNERABILITY | IT_SUIT | IT_QUAD | IT_SUPERHEALTH));
    self.invisible_finished 	= 0;	// don't die as eyes
    self.invincible_finished 	= 0;
    self.spawn_protect_finished = 0;
    self.super_damage_finished 	= 0;
    self.radsuit_finished 		= 0;
    self.effects 				= 0;
    self.ffa_join_brightfield_pending = FALSE;
    self.ffa_join_brightfield_until = 0;
    self.killed 				= 0;
    self.clanring_chase_score 	= CLANRING_NEGINF;// CRMOD make sure they don't have some high rating that can't be beat by the other players
    strunzone(self.oldname);
    self.oldname 				= string_null;
    self.statstate				= 0;
    
    self.vote = 0;
    self.map_vote_slot = 0;
    self.vote_ip_notice_until = 0;

    // Intermission totals are derived from connected client ballot state.
    if (intermission_running)
        VoteMap_Recount();

    // If we're in match mode, then inform match and score modules
    // Must inform score module first!  Score module checks to see if the
    // player is the first person on the team.
    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        match_disconnect_notify(self);
    }
    else if (mode_is_arena())
    {
        arena_client_disconnect();
    }
    else
        clanring_remove_player_from_list();

    self.oflags = self.oflags - (self.oflags & OBSERVER_QUAKETV);	//R00k

    // Check to see if anyone was observing this client
    // Don't do this until the player has been removed from the list!
    observer_disconnect_notify(self);

    // Let the admin module know in case there's a kick in progress
    admin_disconnect_notify(self);

    lockdown_release_if_server_empty();

    // Check to see if we were debugging this client
    if (clanring_debug_client == self)
        clanring_debug_client = world;

    // Re-evaluate 1v1 auto-ghost on leave
    AutoGhostQuad_Refresh();
};

//
//  B F  T H I N K
//
//  Creates a background flash - used for player spawns.
//
void () clanring_bf_think =
{
    stuffcmd(self.owner, "bf\n");
    remove(self);
};

//
//  O B S E R V E R  S T A R T  T H I N K
//
//  This is a hack.. observer_start is being called a second time, 0.6
//  seconds after the first time, to cover a few details that don't make
//  it when the client first connects (such as the observer colour).
//
void () clanring_observer_start_think =
{
    local entity oself;

    oself = self;
    self = self.owner;
    if ((self.style & CLANRING_OBSERVER) || ((clanring_playmode & CLANRING_MATCH_MODE) && !(self.style & CLANRING_READY)))
    observer_start();
    self = oself;
    remove(self);
};

void () send_pause_match_timer =
{
    if (clanring_match_timer != world && (clanring_state & CLANRING_MATCH_PAUSED))
    {
        pqc_match_time(clanring_match_timer.lip, clanring_match_timer.count);
    }
    remove(self);
};

void () teamplay_force_player_ready;
//
//  P U T  C L I E N T  I N  S E R V E R
//
//  Called from PutClientInServer in Client.qc
//
void () clanring_put_client_in_server =
{
    self.movetype    = MOVETYPE_WALK;
    self.finaldest_y = MOVETYPE_WALK;
    self.style       = self.style | CLANRING_CONNECTED;//placed here before assigning to a team
    VoteIP_RefreshClientIdentity(self);

    //utils_make_scheduled_event(clanring_bf_think, 0.1);

    utils_make_scheduled_event(send_pause_match_timer, 0.5);

    if (!(self.client)
        || (self.client == "Quake"
            && ((infokey(self,"*ver") != "") || (infokey(self,"*client") != "")))) // woods -- map change / late client keys
        server_find_myClient();

    if (mode_is_arena())
    {
        if (((self.ca_player_flag == PF_WAITING) || (self.ca_player_flag == PF_DEAD)) || (boss.state == CA_MATCH_WAITING))
        {
            observer_start();
            return;
        }
        if ((clanring_playmode & CLANRING_RA_MODE) && (self.ca_player_flag != PF_READY) && (self.ca_player_flag != PF_PLAYING))
        {
            observer_start();
            return;
        }
    }

    if ((self.style & CLANRING_OBSERVER) || (self.oflags & OBSERVER_QUAKETV) || ((clanring_playmode & CLANRING_MATCH_MODE) && !(self.style & CLANRING_READY)))
    {
        observer_start ();
        utils_make_scheduled_event(clanring_observer_start_think, 0.6);
    }
    else
    {
        //in classic mode auto join on connect
        //This is called in client.qc but here again JUST to make sure.
        if (teamplay)
        {
            if (clanring_playmode & (CLANRING_NORMAL_MODE | CLANRING_HH_MODE))
            {
                if  ((!(self.style & CLANRING_BLUE_TEAM)) && (!(self.style & CLANRING_RED_TEAM)))
                {
                    utils_make_scheduled_event(teamplay_force_player_ready, 0.1);
                    return;//this is ok because "clanring_put_client_in_server" gets called again after they are forced on a team.
                }
            }
        }

        if (clanring_playmode & CLANRING_MATCH_MODE)
        {
            if (clanring_state & CLANRING_TEAM_CAPTURE_CUSTOM)
            {
                if (self.team == RED)  self.skin = 1;
                if (self.team == BLUE) self.skin = 3;
            }
        }

        if (mode_is_arena())
        {
            self.cc_queue	= 0;//R00k - test
            self.cc_queue_vote	= 0;//R00k - test
            self.ca_player_flag = PF_PLAYING;
            self.respawntime = 0;

            if (((clanring_playmode & CLANRING_DMM4_MODE) || (clanring_playmode & CLANRING_AIRSHOT_MODE))
                && (boss.state == CA_MATCH_PLAYING) && (boss.wait == 0))
            {
                self.health = 250;
                self.max_health = 250;
                self.items = self.items | IT_INVULNERABILITY;
                self.invincible_finished = time + 2;
                self.spawn_protect_finished = self.invincible_finished;
                self.invincible_time = 1;
                self.effects = self.effects | EF_DIMLIGHT | EF_RED;
            }

            if (clanring_timelimit & CLANRING_RA_MODE)
            {
                makevectors (self.v_angle);
                self.velocity = v_forward * 350;
            }
        }

        UnHookPlayer();
        if (!mode_is_arena())
        {
            if (!((clanring_playmode & CLANRING_PRACTICE_MODE) || ((clanring_playmode & CLANRING_NORMAL_MODE) && !teamplay)))
            {
                string temp = ftos(self.height);
                stuffcmd(self, strcat("color ", temp, "\n"));
                temp = "";
            }
        }
        ffa_join_brightfield_start();
        player_stand1();
        spawn_tdeath(self.origin, self);
        makevectors(self.angles);
        spawn_tfog(self.origin);// + (v_forward * 20)));

        if (clanring_state & CLANRING_MATCH_PAUSED)
            self.nextthink = self.nextthink + 1000000 - (time - clanring_match_pause_time);
    }
    // Prevent fire-on-respawn (in case player used attack button to respawn)
    self.style = self.style - (self.style & CLANRING_OK_TO_SHOOT);

    self.height = self.team - 1; // to prevent colour change announcements
    self.button0 = 0;
    self.wait = time + 2;    // for periodic checks
    self.finaldest_x = time; // used to check for disconnected clients
    self.lip = 0;            // grenade spam count
};

//
//  H E L P
//
//  Show general help commands.
//
void () clanring_help =
{
    sprint(self, "\n");
    sprint(self, " \bhelp-server\b\n");
    sprint(self, "\n");
    sprint2(self, " ", clanring_version);
    sprint(self, "\n");
    sprint(self, " \bcommands\b       list command groups\n");
    sprint(self, " \bvinfo\b          show server version information\n");
    sprint(self, " \bhelp-misc\b      miscellaneous commands\n");
    sprint(self, " \bhelp-observer\b  observer mode commands\n");
    sprint(self, " \bhelp-match\b     match mode commands\n");
    sprint(self, " \bhelp-stats\b     statistics help\n");
    if (self.style & CLANRING_ADMINISTRATOR)
        sprint(self, " \bhelp-admin\b     administrator commands\n");
    sprint(self, "\n");
};

//
//  H E L P  C H A N G E
//
//  Show help on how to change levels.
//
void () clanring_help_change =
{
    sprint(self, "\n");
    sprint(self, " type \bwarp\b to change maps\n");
    sprint(self, "\n");
    //sprint(self, "\xD4\xEF \xE3\xE8\xE1\xEE\xE7\xE5 \xEC\xE5\xF6\xE5\xEC\xF3\xAC \xE5\xEE\xF4\xE5\xF2 \xF4\xE8\xE5 \xEE\xE1\xED\xE5 \xEF\xE6\n");
    //sprint(self, "\xF4\xE8\xE5 \xEC\xE5\xF6\xE5\xEC \xE9\xEE \xF4\xE8\xE5 \xE3\xEF\xEE\xF3\xEF\xEC\xE5\xAE\n");
};

//
//  H E L P  M I S C
//
//  Show misc commands.
//
void () clanring_help_misc =
{
    sprint(self, "\n");
    sprint(self, " \bhelp-misc\b\n");
    sprint(self, "\n");
    sprint(self, " \badmin\b         enter an admin code\n");
    sprint(self, " \badmins\b        list server administrators\n");
    sprint(self, " \bsetquad\b       toggle quad spawning\n");
    sprint(self, " \bsetpent\b       toggle pentagram spawning\n");
    sprint(self, " \bsetring\b       toggle ring spawning\n");
    sprint(self, " \bsetrunes\b      toggle rune spawning\n");
    sprint(self, " \bsethook\b       toggle the grappling hook\n");

    if (clanring_playmode & CLANRING_MODE_VOTE)
    {
        sprint(self, " \bnormal\b        request public play mode\n");
        sprint(self, " \bpractice\b      request practice mode\n");
        sprint(self, " \bmatch\b         request match mode\n");
    }

    sprint(self, " \bnogibs\b        disable gibs\n");
    sprint(self, " \blowgibs\b       use fewer gibs\n");
    sprint(self, " \bhighgibs\b      use more gibs\n");
    sprint(self, " \bmotd\b          show the message of the day\n");
    sprint(self, " \bcommands\b      list command groups\n");
    sprint(self, " \bobserver\b      toggle observer mode\n");
    sprint(self, " \bwarp\b          vote to change map\n");
    sprint(self, " \brules\b         show server rules\n");
    sprint(self, " \bticrate\b       show the server tick rate\n");
    sprint(self, " \bshownick\b      identify the teammate in view\n");
    sprint(self, " \bsuggest\b       suggest ranked pickup teams\n");
    sprint(self, " \bautoweapon\b    toggle smart weapon selection\n");
    sprint(self, " \bautopause\b     toggle automatic match pausing\n");
    sprint(self, " \bleavemealone\b  toggle prewar leave-me-alone mode\n");
    if (self.client != "QSS-M")
        sprint(self, " \bmarkdemo\b      mark the current point in a demo\n");
    sprint(self, " \bpowerupdrop\b   toggle powerup dropping\n");
    sprint(self, " \blast\b          list recently disconnected players\n");
    sprint(self, " \blastscores\b    show scores from the previous match\n");
    if (clanring_playmode & CLANRING_HH_MODE)
    {
        sprint(self, " \bhook\b          use the grappling hook\n");
        sprint(self, " \bpasshead\b      toss one carried head\n");
        sprint(self, " \bhhcall\b        play the teammate call-out\n");
        sprint(self, " \bhhhelp\b        show Head Hunters help\n");
    }
    sprint(self, "\n");
};

//
//  C O M M A N D S
//
//  List all commands and impulses.
//
void () clanring_commands =
{
    // regular user commands
    sprint(self, "\n");
    sprint(self, " \badmin\b     enter an admin code\n");
    sprint(self, " \badmins\b    list administrators\n");
    sprint(self, " \bgameplay\b  match/game variable commands\n");
    sprint(self, " \bmisc\b      miscellaneous commands\n");
    sprint(self, " \bmodes\b     mode switch commands\n");
    sprint(self, " \bmodhelp\b   detailed command help\n");
    sprint(self, " \bmotd\b      message of the day\n");
    sprint(self, " \bno\b        vote no\n");
    sprint(self, " \bobserver\b  toggle observer mode\n");
    sprint(self, " \brules\b     view server rules\n");
    sprint(self, " \bstat\b      statistics command menu\n");
    sprint(self, " \bstats\b     show current match statistics\n");
    sprint(self, " \bwarp\b      vote to change map\n");
    sprint(self, " \bwatch\b     observer commands\n");
    sprint(self, " \byes\b       vote yes\n");
    sprint(self, "\n");


    // admin commands
    if (self.style & CLANRING_ADMINISTRATOR)
    {
        sprint(self, " admin commands\n");
        sprint(self, "\n");
        sprint(self, " \babortmatch\b    abort the current match\n");
        sprint(self, " \bautoss\b        take automatic screenshots\n");
        sprint(self, " \bcrban\b         ban a player\n");
        sprint(self, " \bdmset\b         change the deathmatch mode\n");
        sprint(self, " \bhelp-admin\b    show detailed admin help\n");
        sprint(self, " \bips\b           list player IP addresses\n");
        sprint(self, " \bkick!\b         kick a player\n");
        sprint(self, " \blockdown\b      control private server access\n");
        sprint(self, " \bmakecam\b       add a fixed camera\n");
        sprint(self, " \bmakespawn\b     add a spawn point\n");
        sprint(self, " \bmaxteams\b      set the maximum number of teams\n");
        sprint(self, " \bmodevote\b      toggle mode voting\n");
        sprint(self, " \bnextcam\b       go to the next camera\n");
        sprint(self, " \bnextspawn\b     go to the next spawn point\n");
        sprint(self, " \boptions\b       open the on-screen options menu\n");
        sprint(self, " \bsafepractice\b  disable spam and discharging\n");
        sprint(self, "\n");
    }
    //clanring_help_change ();
};

//  C O M M A N D S SUB MENUS
//
//  List all commands and impulses.

void () modes_commands =
{
        sprint(self, "\n");
        sprint(self, " alternate modes\n");
        sprint(self, "\n");
        sprint(self, " \bairshot\b   mid-air rocket combat\n");
        sprint(self, " \bca\b        clan arena\n");
        sprint(self, " \bctf\b       capture the flag\n");
        sprint(self, " \bctfdmm4\b   capture the flag with DMM4 weapons\n");
        sprint(self, " \bdm\b        deathmatch mode\n");
        sprint(self, " \bdmm4\b      deathmatch mode 4\n");
        sprint(self, " \bhh\b        Head Hunters\n");
        sprint(self, " \bra\b        rocket arena\n");
        sprint(self, " \bwipeout\b   team elimination with respawns\n");
        sprint(self, "\n");
        sprint(self, " dm/ctf modes\n");
        sprint(self, "\n");
        sprint(self, " \bmatch\b     competitive match mode\n");
        sprint(self, " \bnormal\b    public play mode\n");
        sprint(self, " \bpractice\b  unrestricted practice mode\n");
        sprint(self, "\n");
};

void () gameplay_commands =
{
        if (clanring_playmode & CLANRING_HH_MODE)
        {
            sprint(self, "\n");
            sprint(self, " \bdropammo\b    drop an ammo pack for a teammate\n");
            sprint(self, " \bdropweapon\b  drop a weapon for a teammate\n");
            sprint(self, " \bhhcall\b      play the teammate call-out\n");
            sprint(self, " \bhhhelp\b      show Head Hunters help\n");
            sprint(self, " \bhook\b        use the grappling hook\n");
            sprint(self, " \bpasshead\b    toss one carried head\n");
            sprint(self, "\n");
            return;
        }

        sprint(self, "\n");
        sprint(self, " \bdroprune\b     drop your carried rune\n");
        sprint(self, " \bflagstatus\b   show the team flag status\n");
        sprint(self, " \bforce\b        vote to force-start an arena match\n");
        sprint(self, " \bghost\b        restore yourself from a ghost\n");
        sprint(self, " \bghostcode\b    show your ghost code\n");
        sprint(self, " \bghostlist\b    list teammate ghost codes\n");
        sprint(self, " \block\b         re-cap the team size\n");
        sprint(self, " \bnotready\b     withdraw your ready status\n");
        sprint(self, " \botset\b        change the overtime period\n");
        sprint(self, " \bpowerupdrop\b  toggle powerup dropping\n");
        sprint(self, " \bready\b        commit to a team\n");
        sprint(self, " \bready?\b       show players who are not ready\n");
        sprint(self, " \brpickup\b      randomly reshuffle the teams\n");
        sprint(self, " \bsethook\b      toggle the grappling hook\n");
        sprint(self, " \bsetpent\b      toggle pentagram spawning\n");
        sprint(self, " \bsetquad\b      toggle quad spawning\n");
        sprint(self, " \bsetring\b      toggle ring spawning\n");
        sprint(self, " \bsetrunes\b     toggle rune spawning\n");
        sprint(self, " \btimerstart\b   start or resume the match timer\n");
        sprint(self, " \btimerstop\b    pause the match timer\n");
        sprint(self, " \btimeset\b      set the match time in minutes\n");
        sprint(self, " \bunlock\b       allow new players to join\n");
        sprint(self, " \bweaponstay\b   toggle weapon stay\n");
        sprint(self, "\n");
};

void () watch_commands =
{
        sprint(self, "\n");
        sprint(self, " \bautocam\b    automatically switch fixed cameras\n");
        sprint(self, " \bautochase\b  automatically switch chase targets\n");
        sprint(self, " \bautopov\b    automatically switch player views\n");
        sprint(self, " \bcamera\b     use fixed map cameras\n");
        sprint(self, " \bchase\b      follow a player in third person\n");
        sprint(self, " \beyecam\b     watch through a selected player's eyes\n");
        sprint(self, " \bflyme\b      enter free-flying observer mode\n");
        sprint(self, " \bwalk\b       enter walking observer mode\n");
        sprint(self, "\n");
};

void () stat_commands =
{
        sprint(self, "\n");
        sprint(self, " \bautostats\b   toggle automatic end-of-match statistics\n");
        sprint(self, " \bbadstats\b    show self, team, and environment deaths\n");
        sprint(self, " \bdstats\b      show defense statistics\n");
        sprint(self, " \befficiency\b  show player frag efficiency\n");
        sprint(self, " \bflagstats\b   show capture-the-flag statistics\n");
        sprint(self, " \bitstats\b     show item pickup statistics\n");
        sprint(self, " \bkillstats\b   show detailed kill statistics\n");
        sprint(self, " \bpentstats\b   show pentagram statistics\n");
        sprint(self, " \bper\b         show player efficiency ratings\n");
        sprint(self, " \bquadstats\b   show quad-damage statistics\n");
        sprint(self, " \bstats\b       show current match statistics\n");
        sprint(self, " \bteamstats\b   show team totals\n");
        sprint(self, " \bwtstats\b     show weapon pickup statistics\n");
        sprint(self, " \bitstats\b     show item pickup statistics\n");
        sprint(self, "\n");
};

void () misc_commands =
{
        sprint(self, "\n");
        sprint(self, " \bafk\b           toggle AFK status\n");
        sprint(self, " \bcaptimes\b      show capture-time records for a map\n");
        sprint(self, " \bcmd ignore\b    ignore a player's messages\n");
        sprint(self, " \bcmd unignore\b  stop ignoring a player\n");
        sprint(self, " \bdropammo\b      drop an ammo pack in teamplay\n");
        sprint(self, " \bdropweapon\b    drop a weapon in teamplay\n");
        sprint(self, " \bhighscores\b    show map record times\n");
        sprint(self, " \blast\b          list recently disconnected players\n");
        sprint(self, " \blastscores\b    show scores from the previous match\n");
        sprint(self, " \bleavemealone\b  toggle prewar leave-me-alone mode\n");
        if (self.client != "QSS-M")
            sprint(self, " \bmarkdemo\b      mark the current point in a demo\n");
        sprint(self, " \bmotd\b          show the message of the day\n");
        sprint(self, " \bnextmap\b       vote to advance to the next map\n");
        sprint(self, " \brules\b         show server rules\n");
        sprint(self, " \bshownick\b      identify the teammate in view\n");
        sprint(self, " \bsuggest\b       suggest ranked pickup teams\n");
        sprint(self, "\n");
};

void () modhelp_commands =
{
        sprint(self, "\n");
        sprint(self, " \bhelp-camera\b    fixed-camera controls\n");
        sprint(self, " \bhelp-chase\b     chase-camera controls\n");
        sprint(self, " \bhelp-fly\b       free-flying observer controls\n");
        sprint(self, " \bhelp-match\b     match mode commands\n");
        sprint(self, " \bhelp-misc\b      miscellaneous commands\n");
        sprint(self, " \bhelp-observer\b  observer mode commands\n");
        sprint(self, " \bhelp-server\b    general server help\n");
        sprint(self, " \bhelp-stats\b     statistics help\n");
        sprint(self, " \bhelp-walk\b      walking observer controls\n");
        sprint(self, " \bvinfo\b          server version information\n");
        sprint(self, "\n");
};

//
//  L E V E L S
//
//  List all levels recognized by the server.
//
void () clanring_levels =
{
    sprint(self, "type \bwarp\b to change maps\n");
};

//
//  P I N G  R E P L Y
//
//  Called when a client responds to a manual ping via impulse 38 (was 103).
//
void () clanring_ping_reply =
{

    cprint3("reply from \"", self.netname, "\"\n");
    self.lagcheck = time;
};

//
//  V E R S I O N  I N F O
//
void () clanring_vinfo =
{
    sprint3(self, "\n", clanring_version, "\n\n");
    if (self.csqc_enabled)
        sprint(self, "CSQC Enabled\n");
    else
        sprint(self, "CSQC \bDisabled\n");
    sprint(self, "\noriginal works by \nJ.P. Grossman, Paul Baker and Dave 'Zoid' Kirsch\n");
};

//
//  T I C R A T E
//
void () clanring_ticrate =
{
    local float ticrate;

    ticrate = cvar("sys_ticrate");
    sprint(self, "sys_ticrate = ");
    utils_print_floatn(ticrate, 3);
};

//
//  S H O W  R U L E S
//
void () clanring_show_rules =
{
    local float temp;

    if (clanring_playmode & CLANRING_DMM4_MODE)
        sprint(self, "\x8E 1v1 duel  mode \x8E\n");
    else if (clanring_playmode & CLANRING_AIRSHOT_MODE)
        sprint(self, "\x8E  airshot mode  \x8E\n");
    else if (clanring_playmode & CLANRING_WIPEOUT_MODE)
        sprint(self, "\x8E wipeout mode\x8E\n");
    else if (clanring_playmode & CLANRING_CA_MODE)
        sprint(self, "\x8Eclan arena  mode\x8E\n");
    else if (clanring_playmode & CLANRING_RA_MODE)
        sprint(self, "\x8Erocket arena mode\x8E\n");
    else if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            sprint(self, "\x8ECRCTF match mode\x8E\n");
        else
            sprint(self, "\x8ECRMod match mode\x8E\n");
    }
    else if (clanring_playmode & CLANRING_PRACTICE_MODE)
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            sprint(self, "\x8Ectf practice mode\x8E\n");
        else
            sprint(self, "\x8Epractice mode\x8E\n");
    }
    else
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            sprint(self, "\x8EPublic CTF mode\x8E\n");
        else
        {
            if (teamplay)
                sprint(self, "\x8EPublic Team DeathMatch mode\x8E\n");
            else
                sprint(self, "\x8EFFA DeathMatch mode\x8E\n");
        }
    }
    temp = cvar("deathmatch");
    sprint(self, "deathmatch\xAE\xAE\xAE");
    utils_print_float(temp);
    temp = cvar("teamplay");
    sprint(self, "teamplay\xAE\xAE\xAE\xAE\xAE");
    utils_print_float(temp);
    if (!(clanring_playmode & CLANRING_MATCH_MODE))
        temp = cvar("timelimit");
    else
        temp = clanring_timelimit;

    sprint(self, "timelimit\xAE\xAE\xAE\xAE");
    utils_print_float(temp);
    temp = cvar("fraglimit");
    sprint(self, "fraglimit\xAE\xAE\xAE\xAE");
    utils_print_float(temp);
    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        if (clanring_overtime > 0)
        {
            sprint(self, "overtime\xAE\xAE\xAE\xAE\xAE");
            utils_print_float(clanring_overtime);
        }
        else
        {
            if (clanring_overtime == 0)
                sprint(self, "overtime\xAE\xAE\xAE\xAE\xAEdisabled\n");
            else
                sprint(self, "overtime\xAE\xAE\xAE\xAE\xAEsudden death\n");
        }
    }
    else
    {
        temp = cvar("noexit");
        sprint(self, "noexit\xAE\xAE\xAE\xAE\xAE\xAE\xAE");
        utils_print_float(temp);
    }

    sprint(self, "quad\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE");

    if (clanring_playmode & CLANRING_NO_QUAD)
        sprint(self, "\bOFF\n");
    else
        sprint(self, "on\n");

    sprint(self, "pent\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE");
    if (clanring_playmode & CLANRING_NO_PENT)
        sprint(self, "\bOFF\n");
    else
        sprint(self, "on\n");

    sprint(self, "ring\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE");
    if (clanring_playmode & CLANRING_NO_RING)
        sprint(self, "\bOFF\n");
    else
        sprint(self, "on\n");

    if (clanring_gameconfig & CLANRING_POWERUP_DROP)
        sprint(self, "powerupDrops\xAE", "on\n");

    if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
    {
        sprint(self, "runes\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE");
        if (clanring_playmode & CLANRING_RUNES)
            sprint(self, "on\n");
        else
            sprint(self, "\bOFF\n");
    }
    //R00k: we *can* have the hook enabled in non-CTF modes too! :)
    sprint(self, "hook\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE\xAE");
    if (clanring_playmode & CLANRING_NO_HOOK)
        sprint(self, "\bOFF\n");
    else
        sprint(self, "on\n");

    if (clanring_playmode & CLANRING_NO_SPOOGE)
        sprint(self, "no spooge\xAE\xAE\xAE\xAEon\n");

    if (self.style & CLANRING_SMART_WEAPON)
        sprint(self, "autoweapon\xAE\xAE\xAEon\n");

    if (!(clanring_playmode & CLANRING_MATCH_MODE))
    {
        VoteMenu_RefreshNextmapLive();
        sprint(self, "next\xAEmap\xAE\xAE\xAE\xAE\xAE",nextmap,"\n");
    }

    sprint(self, "\n");
};

//
//  S H O W  R U L E S  P R E M A T C H
//
void () clanring_show_rules_prematch =
{
    local float temp, timervar;
    local string s0 = "", s1 = "", s2 = "", s3 = "", s4 = "", s5 = "", s6 = "", s7 = "", s8 = "", s9 = "", s10 = "", s11 = "", s12 = "";

    if (mode_is_arena())
    {
        if (boss.state != CA_MATCH_ROUNDSTART)
        {
            centerprint(self, "\n");
            return;
        }
        timervar = boss.count;
    }
    else
    {
        if (clanring_state & CLANRING_MATCH_STARTED || clanring_match_timer.count > 10 || clanring_match_timer.count < 1)
        {
            centerprint(self, "\n");
            return;
        }
        timervar = clanring_match_timer.count;
    }

    if (timervar > 9)
        s0 = sprintf("\bcountdown:   \b%s\n\n", strings_ftos_gold(timervar));
    else
        s0 = sprintf("\bcountdown:    \b%s\n\n", strings_ftos_gold(timervar));

    if (timervar > 3)
    {
        if (clanring_playmode & CLANRING_DMM4_MODE)
            s1 = "\x8E  d u e l mode  \x8E\n\n";
        else if (clanring_playmode & CLANRING_AIRSHOT_MODE)
            s1 = "\x8E  airshot mode  \x8E\n\n";
        else if (clanring_playmode & CLANRING_WIPEOUT_MODE)
            s1 = "\x8Eclan arena wipeout\x8E\n\n";
        else if (clanring_playmode & CLANRING_CA_MODE)
            s1 = "\x8Eclan arena  mode\x8E\n\n";
        else if (clanring_playmode & CLANRING_RA_MODE)
            s1 = "\x8Erocket arena mode\x8E\n\n";
        else if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            s1 = "\x8Ecrctf match mode\x8E\n\n";
        else
            s1 = "\x8Ecrmod match mode\x8E\n\n";

        if (!(clanring_playmode & CLANRING_CA_MODE) && !(clanring_playmode & CLANRING_RA_MODE))
        {
            temp = clanring_timelimit;
        }
        else { temp = 0; }
        if (temp > 9)
            s2 = sprintf("%s%s\n", "\btimelimit    ", ftos(temp));
        else if (temp == 0)
            s2 = "\btimelimit   \boff\n";
        else
            s2 = sprintf("%s%s\n", "\btimelimit     ", ftos(temp));

        if (clanring_playmode & CLANRING_MATCH_MODE)
            temp = 0;
        else
            temp = cvar("fraglimit");
        if (temp > 99)
            s3 = sprintf("%s%s\n", "\bfraglimit   ", ftos(temp));
        else if (temp > 9)
            s3 = sprintf("%s%s\n", "\bfraglimit    ", ftos(temp));
        else if (temp == 0)
            s3 = "\bfraglimit   \boff\n";
        else
            s3 = sprintf("%s%s\n", "\bfraglimit     ", ftos(temp));

        temp = cvar("deathmatch");
        if (temp == 1)
            s4 = "\bweaponstay  \boff\n";
        else if (temp == 3)
            s4 = "\bweaponstay   \bon\n";
        else
            s4 = sprintf("%s%s\n", "\bdeathmatch    ", ftos(temp));

        temp = cvar("teamplay");
        s5 = sprintf("%s%s\n", "\bteamplay      ", ftos(temp));

        if ((clanring_playmode & CLANRING_DMM4_MODE) || (clanring_playmode & CLANRING_AIRSHOT_MODE))
        {
            if (clanring_timelimit)
                s6 = "\bovertime     \bsd\n";
            else
                s6 = "\bovertime    \boff\n";
        }
        else if (clanring_overtime > 0)
        {
            if (clanring_overtime > 9)
                s6 = sprintf("%s%s\n", "\bovertime     ", ftos(clanring_overtime));
            else
                s6 = sprintf("%s%s\n", "\bovertime      ", ftos(clanring_overtime));
        }
        else
        {
            if (clanring_overtime == 0)
                s6 = "\bovertime    \boff\n";
            else
                s6 = "\bovertime     \bsd\n";
        }

        if (clanring_playmode & CLANRING_NO_QUAD)
            s7 = "\bquad        \boff\n";
        else
            s7 = "\bquad         \bon\n";

        if (clanring_playmode & CLANRING_NO_PENT)
            s8 = "\bpent        \boff\n";
        else
            s8 = "\bpent         \bon\n";

        if (clanring_playmode & CLANRING_NO_RING)
            s9 = "\bring        \boff\n";
        else
            s9 = "\bring         \bon\n";

        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
        {
            if (clanring_playmode & CLANRING_RUNES)
                s10 = "\brunes        \bon\n";
            else
                s10 = "\brunes       \boff\n";

            if (clanring_playmode & CLANRING_NO_HOOK)
                s11 = "\bhook        \boff\n";
            else
                s11 = "\bhook         \bon\n";
        }
        else
        {
            s10 = "";
            s11 = "";
        }

        if (clanring_playmode & CLANRING_NO_SPOOGE)
            s12 = "\bno spooge    \bon\n";
        else
            s12 = "";
        local string cp1 = "", cp2 = "", cp3 = ""; //initialize locals so we dont have residual garbage next time used.
        cp1 = sprintf("%s%s%s", s2, s3, s4);
        cp2 = sprintf("%s%s%s", s6, s7, s8);
        cp3 = sprintf("%s%s%s%s", s9, s10, s11, s12);
        centerprint(self, s0, s1, cp1, cp2, cp3);
    }
    else if (timervar > 0)
    {
        centerprint(self, s0, "\n\n\n\n\n\n\n\n\n\n\n\n\n");
    }
};

//
//  A D M I N S
//
//  List the server admins and the codes they used
//
void () clanring_admins =
{
    local entity e;
    local string s;
    local float found;

    found = 0;
    e = find(world, classname, "player");
    while (e)
    {
        if ((e.style & CLANRING_CONNECTED) && (e.style & CLANRING_ADMINISTRATOR))
            found = 1;
        e = find(e, classname, "player");
    }
    if (!found)
    {
        sprint(self, "There are no administrators\n");
        return;
    }
    sprint(self, "\n\xA0\xC3\xEF\xE4\xE5\xA0\xFC\xA0\xA0\xA0\xA0\xA0\xA0\xCE\xE1\xED\xE5\n");
    sprint(self, "\xAD\xAD\xAD\xAD\xAD\xAD\xAB\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\xAD\n");
    e = find(world, classname, "player");
    while (e)
    {
        if ((e.style & CLANRING_CONNECTED) && (e.style & CLANRING_ADMINISTRATOR))
        {
            s = ftos(e.clanring_hack_count);
            sprint5(self, "   ", s, "  \xFC ", e.netname, "\n");
        }
        e = find(e, classname, "player");
    }
};

/*
//-----------------------------------------------------------------------------------
void () Practice_Object_Remove =
{
    local entity e;

    e = find (world, classname, "practice_object");

    if (e != world)
    {
        remove (e);
    }
};

//todo limit up to 15 objects and assign them to a team.
float () practice_check =
{
    local entity e;

    e = find (world, classname, "practice_object");

    if (e != world && self == e.movetarget)
    {
        bprint ("Practice object \bremoved\b\n");
        remove (e);
        return TRUE;
    }
    else if (e != world && self != e.movetarget)
    {
        sprint (self, "Practice object already \bactive\b\n");
        return TRUE;
    }

    return FALSE;
};

void () Practice_Think =
{
    //if (self.health < 1) { respawn();	self.nextthink = time + (sys_ticrate * 216); return; }

    local vector midorg;

    midorg = (self.origin - ((self.mins + self.maxs) * 0.5));

    if (pointcontents(midorg) == CONTENT_WATER)
    {
        self.velocity_z = 50;
        self.avelocity = '10 -10 -10';
    }
    self.nextthink = time + (sys_ticrate * 2);//every other frame
}

void () practice_spawn =
{
    local entity e;

    // If already active, remove it
    if (practice_check ())
        return;

    bprint ("Practice object \bspawned\n");
    sprint (self, "-->  use practice-object to \bremove\b\n");

    e 				= spawn();
    e.solid 		= SOLID_SLIDEBOX;
    e.movetype 		= MOVETYPE_TOSS;
    e.takedamage 	= DAMAGE_AIM;
    e.enemy			= self;
    e.movetarget	= self;
    e.classname 	= "practice_object";
    e.health		= 100;
    e.armortype 	= 0.8;
    e.armorvalue	= 200;
    e.flags        	= FL_CLIENT;
    e.netname		= "Target Practice";
    e.think 		= Practice_Think;
    e.nextthink 	= time + sys_ticrate;
    e.th_die    	= GibTarget;
    e.velocity 		= self.velocity;
    e.velocity 		= aim(self, 10000);

    setmodel (e, "progs/player.mdl");

    setsize (e, VEC_HULL_MIN, VEC_HULL_MAX);

    setorigin(e, self.origin +'0 0 32');

    e.angles_x	= self.angles_x;
    e.angles_y	= self.angles_y;
    e.frame		= 12;

//
// shoot object from gun
//
    makevectors (self.v_angle);
    e.velocity = e.velocity * v_forward * 500;
    sound (self, CHAN_WEAPON, "misc/r_tele4.wav", 1, ATTN_NORM);
};
*/
//-----------------------------------------------------------------------------------
void () TossAmmo;
void () TossWeapon;
void () TossRune;
void () votables_request_set_faststarts;
void () votables_force_start;

//
//  I M P U L S E
//
//  Called from PlayerPreThink or observer_pre_think
//
void () clanring_impulse =
{
    if ((clanring_playmode & CLANRING_HH_MODE) && (self.impulse == 9))
        hh_toss_head();
    else if (self.impulse == 19)
        TossRune ();
    else if (self.impulse == 20)
        TossAmmo();
    else if (self.impulse == 21)
        TossWeapon();
    else if ((clanring_playmode & CLANRING_HH_MODE) && (self.impulse == 26))
        hh_call_teammate();
    else if (self.impulse == 69)
        PreviousWeaponCommand();
    else if (self.impulse == 203)
        votables_request_set_runes();
    else if (self.impulse == 199)
        votables_request_vote_exit();
    else if (self.impulse == 209)
        votables_request_set_faststarts();
    else if (self.impulse == 57)//R00k: allow players to manually go afk, so they wont be counted in votes.(changed to use imp 70 to toggle off the ctf hud)
    {
        if (!(self.style & CLANRING_AFK_CLIENT))
        {
            if (clanring_afk_timeout > 0)
                sprint(self, "Press FIRE or JUMP to disable '\bafk\b' status.\n");
            client_afk_on();
        }
        else
            client_afk_off();
    }
    else if (self.impulse == 58)
    {
        if (clanring_playmode & CLANRING_CAPTURE_THE_FLAG)
            CaptureHighScores_sprint();
        else if (clanring_playmode & CLANRING_AIRSHOT_MODE)
            AirshotHighScores_sprint();
        // else
        // 	LongRangeGibs_sprint();
    }
    else if (self.impulse == 70)
    {
        if (self.statstate < 0)
        {
            self.statstate = 0;
            sprint(self, "Status bar on (impulse 71-81 set pos)\n");
        }
        else
        {
            self.statstate = -1;
            sprint(self, "Status bar off.\n");
        }
    }
    else if (self.impulse >= 71 && self.impulse <= 81)
    {
        self.statstate = self.impulse - 71;
        sprint(self, "Status bar set\n");
    }
    else if ((clanring_playmode & CLANRING_HH_MODE) && (self.impulse == 23))
        hh_auto_help_tip();
    else if (self.impulse == 23)
    {
        if (teamplay)
            TeamFlagStatusReport ();
    }
    else if ((clanring_playmode & CLANRING_HH_MODE) && (self.impulse == 24))
        TossWeapon();
    else if ((clanring_playmode & CLANRING_HH_MODE) && (self.impulse == 25))
        TossAmmo();
    else if (self.impulse == 38)
        clanring_ping_reply ();
    else if (self.impulse == 39)
    {
        self.lagcheck    = self.finaldest_x;
        self.finaldest_x = time;
        if (self.finaldest_x - self.lagcheck <= 5 )
            self.lagcount = self.lagcount + 1;
        if (self.lagcount > 2)
        {
            self.lagcount  = 0.00;
            self.plag      = 0.00;
        }
    }
    else if (self.impulse >= 190)
        admin_impulse ();
    else if (self.impulse >= 120 && self.impulse <= 139)
        match_impulse ();
    else if (self.impulse >= 140 && self.impulse <= 159)
        observer_impulse ();
    else if (self.impulse >= 169 && self.impulse <= 179)
        stats_impulse ();
    else if (self.impulse == 100)
        clanring_help ();
    else if (self.impulse == 101)
        observer_help ();
    else if (self.impulse == 107)
    {
        self.finaldest_z    = 0;
        self.warp_episode   = 0;
        self.warp_map       = 0;
        self.use            = SUB_Null;
        client_select_warp();
    }
    else if (self.impulse == 103)
        clanring_show_rules ();
    else if (self.impulse == 105)
        clanring_help_misc ();
    else if (self.impulse == 106)
        clanring_commands ();
    else if (self.impulse == 102)
        clanring_levels ();
    else if (self.impulse == 108)
        admin_start_code ();
    else if (self.impulse == 109)
        motd_create ();
    else if (self.impulse == 110)
        clanring_admins ();
    else if (self.impulse == 114)
        utils_toggle_flag (CLANRING_SMART_WEAPON, "Smart weapon switching");
    else if (self.impulse == 117)
        clanring_vinfo ();
    else if (self.impulse == 118)
        clanring_ticrate ();
    else if (self.impulse == 180)
        self.style = (self.style | CLANRING_FOUND_BINDINGS);
    else if (self.impulse == 181)
        modes_commands ();
    else if (self.impulse == 182)
        gameplay_commands ();
    else if (self.impulse == 183)
        watch_commands ();
    else if (self.impulse == 184)
        stat_commands ();
    else if (self.impulse == 185)
        misc_commands ();
    else if (self.impulse == 186)
        modhelp_commands ();
    else if (self.impulse == 188)
        utils_show_last_disconnects ();
    else if (self.impulse >= 115 && self.impulse <= 116)
    {
        if (self.style & CLANRING_KICK_CONFIRM)
        {
            if (clanring_kick_mode == KICK_KICK)
                admin_confirm_kick_response (116 - self.impulse);
            else if (clanring_kick_mode == KICK_BAN)
                admin_confirm_ban_response ((116 - self.impulse));
        }
        else
        {
            if (self.style & CLANRING_CONFIRM_LEAVE)
            {
                if (mode_is_arena())
                    arena_observer_confirm_leave_response((116 - self.impulse));
                else
                    observer_confirm_leave_response ((116 - self.impulse));
            }
            else
                vote_impulse ();
        }
    }
    else if (self.impulse == 217)
		votables_force_start();
	else
        sprint(self, "type 'help-server' in console for help\n");
    self.impulse = 0;
};

//
//  C L I E N T  S U I C I D E
//
//  Called from ClientKill in Client.qc.  Checks to see if the player
//  has exceeded their suicide limit and returns either CLANRING_SUICIDE_OK
//  or CLANRING_TOO_MANY_SUICIDES accordingly.
//
float () clanring_client_suicide =
{
    local string temp;

    // Always OK for admins or practice mode
    if (self.style & CLANRING_ADMINISTRATOR)
        return CLANRING_SUICIDE_OK;

    self.cnt -= 1;

    if (self.cnt < 0)
    {
        // too many suicides
        if (self.cnt >= -1) // only want to do this stuff once
        {
            announce2(self.netname, " kicked for suiciding");
            clanring_kick_mode = KICK_KICK;
            clanring_kick_player (self);
        }
        return CLANRING_TOO_MANY_SUICIDES;
    }
    temp = ftos(floor(self.cnt));
    sprint3(self, "you have ", temp, " suicides remaining\n");
    return CLANRING_SUICIDE_OK;
};

//
//  C L I E N T  R E A D Y
//
//  Prevent "observer spamming": rapid observer/ready in normal/practice mode
//
float () clanring_client_ready =
{
    if (self.style & CLANRING_ADMINISTRATOR)
        return FALSE;

    self.cnt -= 1;

    if (self.cnt < 0)
    {
        if (self.cnt >= -1)
        {
            announce2(self.netname, " kicked for observer spamming");
            clanring_kick_mode = KICK_KICK;
            clanring_kick_player(self);
        }
        return TRUE;
    }
    return FALSE;
};

//intermediate prototypes
entity (entity e) observer_find_target;
entity (entity e) observer_find_camera;
void() match_notready;
void (entity player) observer_update_player_observer_key;

//
//  S E N D   T E A M   I N F O
//
//  Sends team information updates to clients approximately 6 times per second.
//  Only sends to QSS-M and FTE clients. For observers, sends info about all players.
//  For team games, only sends info about players on the same team.
//

void(entity target) team_info_mark_target_dirty =
{
    if (!target)
        return;
    target.team_info_cache_init = FALSE;
    target.team_info_check_frame = -1;
};

void () team_info_reset_receiver_state =
{
    self.team_info_seen_gen = -1;
    self.team_info_time = 0;
    self.team_info_fullsync_time = time + 2 + (num_for_edict(self) * 0.1);
};

void(entity target) team_info_quantize_and_mark_changed =
{
    local float qx, qy, qz;
    local float qh, qa;
    local float qitems, qspeed;
    local float qteam, qheight, qteam2;
    local float speed;

    // Avoid recomputing target quantization once per receiving client.
    if (target.team_info_check_frame == framecount)
        return;
    target.team_info_check_frame = framecount;

    qx = floor(target.origin_x / TEAM_INFO_POS_GRID) * TEAM_INFO_POS_GRID;
    qy = floor(target.origin_y / TEAM_INFO_POS_GRID) * TEAM_INFO_POS_GRID;
    qz = floor(target.origin_z / TEAM_INFO_POS_GRID) * TEAM_INFO_POS_GRID;

    qh = floor(bound(0, target.health, 999));
    qa = floor(bound(0, target.armorvalue, 999));

    qitems = target.items;
    if (target.items2 & IT2_SIGIL1) qitems = qitems | (1 << 23);
    if (target.items2 & IT2_SIGIL2) qitems = qitems | (1 << 24);
    if (target.items2 & IT2_SIGIL3) qitems = qitems | (1 << 25);
    if (target.items2 & IT2_SIGIL4) qitems = qitems | (1 << 26);

    speed = vlen(target.velocity);
    if (speed < TEAM_INFO_SPEED_DEADZONE)
        qspeed = 0;
    else
        qspeed = floor(speed / TEAM_INFO_SPEED_BAND) * TEAM_INFO_SPEED_BAND;

    qteam = target.team;
    qheight = target.height;
    qteam2 = target.team2;

    if (!target.team_info_cache_init
     || qx != target.team_info_qx
     || qy != target.team_info_qy
     || qz != target.team_info_qz
     || qh != target.team_info_qh
     || qa != target.team_info_qa
     || qitems != target.team_info_qitems
     || qspeed != target.team_info_qspeed
     || qteam != target.team_info_qteam
     || qheight != target.team_info_qheight
     || qteam2 != target.team_info_qteam2)
    {
        target.team_info_qx = qx;
        target.team_info_qy = qy;
        target.team_info_qz = qz;
        target.team_info_qh = qh;
        target.team_info_qa = qa;
        target.team_info_qitems = qitems;
        target.team_info_qspeed = qspeed;
        target.team_info_qteam = qteam;
        target.team_info_qheight = qheight;
        target.team_info_qteam2 = qteam2;
        target.team_info_cache_init = TRUE;

        team_info_global_gen = team_info_global_gen + 1;
        target.team_info_gen = team_info_global_gen;
    }
};

void () Send_TeamInfo =
{
    if (self.team_info_time > time)
        return;
    self.team_info_time = time + 0.167;  // ~6 updates/sec

    if ((self.client != "QSS-M") && (self.client != "FTE"))
        return;

    team_info_send_force_fullsync = FALSE;
    if (self.team_info_fullsync_time <= time)
    {
        team_info_send_force_fullsync = TRUE;
        self.team_info_fullsync_time = time + TEAM_INFO_FULLSYNC_INTERVAL;
    }

    void(entity target) SendPlayerInfo =
    {
        if (!(target.style & CLANRING_CONNECTED) || (target.classname != "player"))
            return;

        team_info_quantize_and_mark_changed(target);

        if (!team_info_send_force_fullsync && !(target.team_info_gen > self.team_info_seen_gen))
            return;

        string part1 = sprintf("//tinfo %d %d %d %d ",
            num_for_edict(target) - 1,
            target.team_info_qx,
            target.team_info_qy,
            target.team_info_qz);

        string part2 = sprintf("%d %d %d %d\n",
            target.team_info_qh,
            target.team_info_qa,
            target.team_info_qitems,
            target.team_info_qspeed);

        stuffcmd(self, strcat(part1, part2));
    };

    
    if (self.style & CLANRING_OBSERVER)
    {
        if (clanring_playmode & (CLANRING_CA_MODE | CLANRING_WIPEOUT_MODE | 
            CLANRING_RA_MODE | CLANRING_DMM4_MODE | CLANRING_AIRSHOT_MODE))
        {
            // Arena mode observers - send info for all team players
            entity obs_team = boss.next_team;
            while (obs_team)
            {
                entity obs_player = obs_team.chain_gang;
                while (obs_player)
                {
                    if (obs_player.style & CLANRING_CONNECTED)
                    {
                        SendPlayerInfo(obs_player);
                    }
                    obs_player = obs_player.chain_gang;
                }
                obs_team = obs_team.next_team;
            }
        }
        else
        {
            // Standard observers - send info for all players
            entity player = clanring_sentinel.next_player;
            while (player)
            {
                if (player.style & CLANRING_CONNECTED)
                    SendPlayerInfo(player);
                player = player.next_player;
            }
        }
        self.team_info_seen_gen = team_info_global_gen;
        return;
    }

    if (clanring_playmode & (CLANRING_CA_MODE | CLANRING_WIPEOUT_MODE))
    {
        // CA/Wipeout modes - use chain_gang structure
        entity pteam = boss.next_team;
        while (pteam)
        {
            if (pteam.team2 == self.team2)  // Match team by team2 color
            {
                entity chain_player = pteam.chain_gang;
                while (chain_player)
                {
                    if (chain_player.style & CLANRING_CONNECTED)
                    {
                        SendPlayerInfo(chain_player);
                    }
                    chain_player = chain_player.chain_gang;
                }
                break;
            }
            pteam = pteam.next_team;
        }
    }
    else if (self.team && 
             !(clanring_playmode & CLANRING_PRACTICE_MODE) && 
             ((clanring_playmode & CLANRING_CAPTURE_THE_FLAG) || 
              (clanring_playmode & CLANRING_MATCH_MODE)))
    {
        // CTF/Match modes - use player list directly
        entity list_player = clanring_sentinel.next_player;
        while (list_player)
        {
            if ((list_player.style & CLANRING_CONNECTED) && 
                (list_player.team == self.team) &&
                (list_player.height == self.height))
            {
                SendPlayerInfo(list_player);
            }
            list_player = list_player.next_player;
        }
    }

    self.team_info_seen_gen = team_info_global_gen;
};

//
//  U T I L S :  S E M V E R  ?  C O D E
//
//  Parse the first semantic version triple in a string (e.g., "1.6.7")
//  and encode as (major*10000 + minor*100 + patch). Returns 0 if none found.
//

float(string s) utils_semver_to_code =
{
    local float i, stage, d, maj, minr, patch;
    local string ch;

    i = 0; stage = 0; maj = 0; minr = 0; patch = 0;

    while (i < 128)
    {
        ch = substring(s, i, 1);
        if (utils_str_eq(ch, "")) break;

        if (utils_str_eq(ch, "."))
        {
            stage = stage + 1;
            if (stage > 2) break;
            i = i + 1;
            continue;
        }

        d = -1;
        if (utils_str_eq(ch,"0")) d = 0; else if (utils_str_eq(ch,"1")) d = 1;
        else if (utils_str_eq(ch,"2")) d = 2; else if (utils_str_eq(ch,"3")) d = 3;
        else if (utils_str_eq(ch,"4")) d = 4; else if (utils_str_eq(ch,"5")) d = 5;
        else if (utils_str_eq(ch,"6")) d = 6; else if (utils_str_eq(ch,"7")) d = 7;
        else if (utils_str_eq(ch,"8")) d = 8; else if (utils_str_eq(ch,"9")) d = 9;

        if (d >= 0)
        {
            if (stage == 0) maj = maj * 10 + d;
            else if (stage == 1) minr = minr * 10 + d;
            else patch = patch * 10 + d;
        }
        else if (maj + minr + patch > 0) break;

        i = i + 1;
    }
    return (maj * 10000) + (minr * 100) + patch;
};

//
//  P E R I O D I C  C H E C K S
//
//  Do various checks every second.  Called from PlayerPreThink in
//  Client.qc.
//
void () clanring_periodic_checks =
{
    if (!(self.style & CLANRING_CONNECTED))
        return;

    // Refresh userinfo-backed status preference at 1Hz.
    status_refresh_f_status_pref();

    local float inactive, c;

    if (!(self.style & CLANRING_ADMINISTRATOR))
    {
        if (utils_illegal_name (self.netname))
        {
            // Let's be fairly draconian about this
            updatename (self, "unnamed");//R00k...
//			announce("Player kicked for illegal name");
//			clanring_kick_mode = KICK_KICK;
//			clanring_kick_player (self);
//			return;
        }
    }

	// If player renamed, sync overlays/typing buffers so the new name sticks
	if (self.netname && (!self.oldname || !utils_str_eq(self.netname, self.oldname)))
	{
		// Keep any pending restore name (typing) in sync with the new netname
		if (self.name_before_typing)
		{
			local string nbt_new;
			local float nbt_len;

			// Keep a saved status suffix (dead/waiting/Ready...) so closing
			// chat restores the label under the new name, not the bare name.
			nbt_len = strlen(self.name_before_typing);
			if (self.had_ready_before_typing && (nbt_len > 16))
				nbt_new = strcat(strpad(16, substring(self.netname, 0, 15)),
					substring(self.name_before_typing, 16, nbt_len - 16));
			else
				nbt_new = self.netname;
			strunzone(self.name_before_typing);
			self.name_before_typing = strzone(nbt_new);
		}

		// Re-push the active overlay (Ready/AFK/typing/...) under the new name;
		// the engine's rename broadcast replaced it with the raw netname.
		if (self.name_ready)
			utils_refresh_overlay_if_renamed();
		else if (!(self.style & CLANRING_TYPING_CLIENT))
			updatename(self, self.netname);

		if (self.oldname)
			strunzone(self.oldname);
		self.oldname = strzone(self.netname);
	}

    //Regenerate suicides 20% per second.
    if (self.cnt < CLANRING_MAX_SUICIDES)
        self.cnt = self.cnt + 0.2;

    //Replenish grenade spam count once per sec.
    if (clanring_playmode & CLANRING_NO_SPOOGE)
    {
        if (self.lip > 0)
            self.lip -= 1;
    }

    if (self.style & CLANRING_OBSERVER)
    {
        if (self.style & CLANRING_MOTD) // asap
        {
            if (self.plag == FALSE)
            {
                motd_print ();
            }
        }

        observer_find_teleport();
        observer_check_size();

        //Update player's name for eyecam (engine only broadcasts changed keys)
        if (self.movetarget)
            observer_update_player_observer_key(self);

        if (self.oflags & OBSERVER_QUAKETV) //Sputnik: reset between map loads.
        {
            if (!(self.movetarget))
            {
                // AutoPOV can temporarily fall back to fly/walk while players
                // reconnect. Restore the selected view once a target exists.
                if (self.oflags & OBSERVER_AUTO_POV)
                {
                    self.movetarget = observer_find_target(world);
                    if (self.movetarget)
                        auto_pov_start();
                }
                else
                {
                    self.movetarget = observer_find_camera(world);// see if we can find a camera
                    if (self.movetarget)
                    {
                        self.oflags = self.oflags | OBSERVER_GO_AUTO;
                        observer_camera_start();
                    }
                    else
                    {
                        self.movetarget = observer_find_target(world);// see if we can find a player
                        if (self.movetarget)
                        {
                            self.oflags = self.oflags | OBSERVER_GO_AUTO;
                            observer_chase_start();
                        }
                    }
                }
            }
        }
    }
    else
    {
        if (!self.deadflag)
        {
            auto_compute_score();
        }
    }

    if (clanring_playmode & CLANRING_MATCH_MODE)
    {
        if ((self.style & CLANRING_READY) && ((!(clanring_state & CLANRING_MATCH_STARTED)) && (!(clanring_state & CLANRING_MATCH_OVER))))
        {
            if (self.style & CLANRING_CONNECTED)
            {
                if (!(self.style & CLANRING_AFK_CLIENT) && !(self.style & CLANRING_TYPING_CLIENT))
                    ready_name();
            }
        }
    }

    self.ping_time = client_ping(self);

    check_client_status();

    inactive = time - self.afk_time;//Seconds of inactivity

    if (self.style & CLANRING_AFK_CLIENT)
    {
        // Keep elapsed time visible in every mode, including RA and observers.
        afk_name();
        if (clanring_afk_timeout > 0)	// Set 'kickafk' in clanring.cfg to 0 to disable kicking...
        {
            if (inactive >= clanring_afk_timeout)
            {
                clanring_kick_mode = KICK_AFK;
                clanring_kick_player(self);
                //TODO: if FTE server just force them to SPECTATOR
                return;
            }

            local string s, pl;

            c = floor(inactive / 60);		//Minutes of inactivity (round down).

            s = ftos((clanring_afk_timeout / 60) - c);
            pl = strings_szplural((clanring_afk_timeout / 60) - c);

            if (c > ((clanring_afk_timeout / 60) - 5))	//If afk-timer is less than 5 minutes from timeout...
            {
                if ((inactive - (c * 60)) < 1)//One minute has passed...sorta
                {
                    //todo choose random?
                    //stuffcmd(self, "play zombie/idle_w2.wav\n");
                    stuffcmd(self, "play demon/idle1\n");
                    sprint(self, "AFK ALERT: \bYou will be kicked in ",s," minute",pl,".\n");
                    sprint(self, "Press jump or fire to stay connected.\n");
                }
            }
        }
    }
    else
    {
        if ((clanring_playmode & CLANRING_MATCH_MODE) && ((!(clanring_state & CLANRING_MATCH_STARTED)) && (!(clanring_state & CLANRING_MATCH_OVER))))
        {
            if (self.style & CLANRING_READY)
            {
                if (inactive > 120)
                    match_notready(); //Un-ready players that are idle for a couple minutes.
            }
        }

        if (((clanring_playmode & CLANRING_MATCH_MODE)&&(clanring_state & CLANRING_MATCH_STARTED))&&(self.next_team != world)&&(inactive == 120))	//Warn my teammates I've been standing around doing nothing for the past 2 minutes...
        {
            local entity tmate;
            tmate = self.next_team.next_player;
            while (tmate)
            {
                if (tmate != self)
                    sprint(tmate, self.netname, " has been AFK for over 2 minutes.\nUse \btimerstop\b to pause the match.\n");
                tmate = tmate.next_player;
            }
        }
        if ((inactive >= clanring_afk_check) && (!(self.style & CLANRING_ADMINISTRATOR)))
        {
            self.style = (self.style | CLANRING_AFK_CLIENT);
            self.afk_chat_confirmed = FALSE;
            afk_name();
            forceinfokey(self, "afk","yes");	// woods
            if (clanring_afk_timeout > 0)//Only print afk if kick is enabled
                sprint(self, "Press FIRE or JUMP to disable '\bafk\b' status.\n");
        }
    }
    //R00k: Moved here from PlayerPreThink
    if (mode_is_arena())
    {
        if (clanring_playmode & CLANRING_CA_MODE)
        {
            if (self.style & CLANRING_CONNECTED)
            {
                if (self.team != (self.team2 + 1))
                {
                    // if (self.next_team == world)
                    // {
                    //     if (self.team == 14)
                    //         self.impulse = 1;
                    //     else if (self.team == 5)
                    //         self.impulse = 2;
                    //     else if (self.team == 13)
                    //         self.impulse = 3;
                    //     else if (self.team == 3)
                    //         self.impulse = 4;

                    //     Teamplay_Select_Team();
                    //     self.impulse = 0;
                    // }
                    // else
                    // {
                        if (self.health > 0)
                        {
                            self.team2 = self.next_team.team2;
                            //R00k -- this forces team colors, unless they are in queue to join.
                            if ((!self.cc_queue))
                            {
                                setcolour(self, self.team2, self.team2);
                            }
                            self.team = (self.team2 + 1);
                        }
                    // }
                }

                if (boss.timetofight == TRUE)
                {
                    if ((self.ca_player_flag == PF_PLAYING) && (self.style & CLANRING_CONNECTED))//v1.97 fix lagouts.
                    {
                        self.takedamage = DAMAGE_AIM;
                    }
                }
            }
        }
    }
};

//
//  S T A R T  F R A M E
//
//  Called from StartFrame in World.qc.  This routine performs periodic
//  checks in match mode and checks for server console commands.
//
void () clanring_start_frame =
{
    local float command;

    server_sync_pause_infokey(FALSE);

    // ktx autotrack events must land on the frame they happen, not on the next
    // once-a-second autocam pass.
    if (clanring_autotrack_event)
        auto_chase_think();

    if ( (clanring_playmode & CLANRING_MATCH_MODE) )
        quaketag_start_frame();

    if (!gameover)
    {
        if (sys_ready)
        {
            if (mode_is_arena())
            {
                // Wipeout elimination must lock combat on the next frame.
                // Keep round countdowns on the ordinary one-second cadence.
                if ((boss != world) && (clanring_playmode & CLANRING_WIPEOUT_MODE) &&
                    (boss.state == CA_MATCH_PLAYING))
                {
                    arena_main_loop();
                }
                else if (time >= clanring_rulescheck)
                {
                    if (boss != world)
                    {
                        if (clanring_playmode & CLANRING_CA_MODE)
                            arena_main_loop();
                        else if ((clanring_playmode & CLANRING_AIRSHOT_MODE) || (clanring_playmode & CLANRING_DMM4_MODE))
                            dmm4_main_loop();
                        else if (clanring_playmode & CLANRING_RA_MODE)
                            rocket_arena_main_loop();
                    }

                    clanring_rulescheck = (time + 1);
                }
            }
            else if (!(clanring_playmode & CLANRING_MATCH_MODE))
            {
                if (timelimit)
                {
                    if (time >= timelimit)
                    {
                        if (clanring_levelcount == -1)
                        {
                            bprint("Timelimit Hit -- Game Over!\n");
                            NextLevel ();
                            return;
                        }
                    }
                }
            }
            
            if (time >= clanring_nextcheck)                 // CLANRING_NEXTCHECK-- every 5 seconds...
            {
                local entity player;
                // update variables
                timelimit 	= cvar("timelimit") * 60;
                fraglimit 	= cvar("fraglimit");
                teamplay 	= cvar("teamplay");
                clanring_autotrack_mode = cvar("cr_autotrack");

                player = find(world, classname, "player");
                while (player != world)
                {
                    if (player.style & CLANRING_CONNECTED)
                    {
                        if (time > player.finaldest_x + 5)
                        {
                            // send out ping to test for disconnected players
                            msg_entity = player;
                            WriteByte(MSG_ONE, SVC_STUFFCMD);
                            WriteString(MSG_ONE, "impulse 39\n");
                        }

                        if ((time >= player.finaldest_x + 15) && (time < player.finaldest_x + 16))
                        {
                            bprint(player.netname," is \blagged\b.\n");
                            bprint("\bClanRing\b lag protection activated.\n");
                            player.plag = TRUE;
                        }

                        if (time > player.finaldest_x + 25)
                        {
                            clanring_kick_mode = KICK_LAGOUT;
                            clanring_kick_player (player);
                        }
                    }
                    else
                    {
                        if (!(player.style & CLANRING_NEW_CLIENT))
                        {
                            player.model 		= string_null;
                            player.solid 		= SOLID_NOT;
                            player.takedamage 	= DAMAGE_NO;
                            // Entity of disconnecting client not initialized fix
                            player.classname 	= string_null;
                            player.netname    	= "";
                        }
                    }
                    player = find(player, classname, "player");
                }
                clanring_nextcheck = time + 5;
            }
            
            if (time >= clanring_nextcheck2)                // CLANRING_NEXTCHECK2 every second...
            {
                // Refresh cached physics cvars at 1Hz instead of per airborne player frame.
                clanring_sv_nqplayerphysics = cvar("sv_nqplayerphysics");
                clanring_nqfriction = cvar("nqfriction");

                // Update persistent server time every second
                utils_update_server_time();
                for (entity e = world; (e = find(e, classname, "player")) != world;)    // Check if there is even an observer
                {
                    if (e.style & CLANRING_OBSERVER)
                    {
                        auto_check_current_camera();
                        auto_schedule_cameras();
                        utils_make_scheduled_event(auto_chase, 0.3);
                        utils_make_scheduled_event(auto_camera, 0.6);
                        break;
                    }
                }

                if ((clanring_state & CLANRING_MATCH_STARTED)||(!(gameover)))	//Only update if game is on-going.
				    clanring_sentinel.matchTime = time;

                if (timelimit && !(clanring_playmode & CLANRING_MATCH_MODE) && (mode_is_arena() == FALSE))
                {
                    float tl = rint(timelimit - time);

                    if (tl < 0)
                        tl = 0;

                    if (!(ffa_start_lock_active()))
                        pqc_ffa_time_remaining(tl);

                    switch (tl)
                    {
                        case 300:
                            bprint("\n\bGame ends in\b \.\[ 5 \]\.\b minutes\n\n");
                            break;
                        case 60:
                            bprint("\n\bGame ends in\b \.\[ 1 \]\.\b minute\n\n");
                            break;
                        case 30:
                            bprint("\n\bGame ends in\b \.\[ 30 \]\.\bseconds\n\n");
                            break;
                        case 10:
                            bprint("\n\bGame ends in\b \.\[ 10 \]\.\bseconds\n\n");
                            break;
                        case 5:
                            bprint("\x90 5 \x91\n");
                            break;
                        case 4:
                            bprint("\x90 4 \x91\n");
                        break;
                        case 3:
                            bprint("\x90 3 \x91\n");
                        break;
                        case 2:
                            bprint("\x90 2 \x91\n");
                        break;
                        case 1:
                            bprint("\x90 1 \x91\n");
                            bprint("\n");
                        break;
                    }
                }

                // Periodic re-check (spectator toggles, etc.)
                if (time >= g1v1_next_check_time)
                {
                    AutoGhostQuad_Refresh();
                    g1v1_next_check_time = time + 1;
                }

                clanring_nextcheck2 = time + 1;
            }
        }
    }
    else
    {
        // The DM3 automatic screenshot sequence temporarily sets the engine's
        // intermission flag. Only a real end-of-level intermission may select
        // a map and issue changelevel.
        if (intermission_running && !(clanring_state & CLANRING_TAKING_AUTOSS))
        {
            // A majority sets the deadline to now; never extend it from here.
            if (time < intermission_exittime)
                VoteMap_CheckAllVoted();

            if (time >= intermission_exittime)
            {
                intermission_running = FALSE;
                forceinfokey (world, "intermission","off");
                pqc_match_time (0, 0);

                // V O T E M E N U   C H E C K   M A J O R I T Y -- start
                string temp = "";
                float winner = 1;            // default to slot 1 ("nextmap")
                float best = -1;             // reset every round
                float replay_won = FALSE;

                // Rebuild from connected client state so removed/disconnected
                // ballots and runtime cvar changes cannot leave phantom totals.
                VoteMap_Recount();

                for (float i = 1; i <= VOTE_MENU_TOTAL_SLOTS; i++)
                {
                    if (map_choices[i] >= best)  // >= maintains "last wins" tie behavior
                    {
                        best = map_choices[i];
                        winner = i;
                    }
                }

                // No votes? fall back to 1
                if (best <= 0)
                    winner = 1;

                if (nextmap != "")
                    strunzone(nextmap);

                if (winner == VOTE_MENU_SLOT_REPLAY)
                {
                    replay_won = TRUE;
                    temp = clanring_current_mapname();
                    if (!temp || temp == "")
                        temp = default_nextmap;
                    nextmap = strzone(temp);
                }
                else
                {
                    if (winner == VOTE_MENU_SLOT_RANDOM)
                        temp = VoteMenu_PickRandomUnlistedMap();
                    else
                        temp = vote_map_choices[winner];

                    // Fallback chain
                    if (!temp || temp == "")
                        temp = vote_map_choices[1];
                    if (!temp || temp == "")
                        temp = default_nextmap;

                    tokenize(temp);

                    // Validate against your warp list
                    if (!(found_in_warp_list(argv(0))))
                        nextmap = strzone(default_nextmap);
                    else
                        nextmap = strzone(argv(0));
                }

                // Final safety + optional file existence guard
                if (!nextmap || nextmap == "")
                    nextmap = strzone(default_nextmap);

                // Never accidentally replay the map that just ended unless
                // players explicitly voted to replay it. Keep this guard for
                // stale or malformed vote data and for the no-vote fallback path.
                if (!replay_won && VoteMenu_IsCurrentMap(nextmap))
                {
                    for (float j = 1; j <= VOTE_MENU_MAP_SLOTS; j++)
                    {
                        if (!vote_map_choices[j] || vote_map_choices[j] == ""
                            || VoteMenu_IsCurrentMap(vote_map_choices[j]))
                            continue;

                        tokenize(vote_map_choices[j]);
                        if (!found_in_warp_list(argv(0)))
                            continue;

                        strunzone(nextmap);
                        nextmap = strzone(argv(0));
                        break;
                    }

                    // A stale menu should not defeat the protection. Search
                    // the active rotation directly if none of its five cached
                    // choices supplied an alternative.
                    if (VoteMenu_IsCurrentMap(nextmap))
                    {
                        for (float k = 1; k <= clanring_lastcount; k++)
                        {
                            if (!levels[k] || levels[k] == ""
                                || VoteMenu_IsCurrentMap(levels[k]))
                                continue;

                            tokenize(levels[k]);
                            if (!found_in_warp_list(argv(0)))
                                continue;

                            strunzone(nextmap);
                            nextmap = strzone(argv(0));
                            break;
                        }
                    }
                }

                if (replay_won)
                    bprint(sprintf("Replaying %s\n", nextmap));
                else if (winner == VOTE_MENU_SLOT_RANDOM)
                    bprint(sprintf("Random map selected: %s\n", nextmap));

                VoteMenu_Cleanup();
                // V O T E M E N U   C H E C K   M A J O R I T Y -- end

                utils_update_server_time();  // Update persistent time
                utils_save_disconnect_log();  // Save to file before map change
                clanring_changelevel(nextmap);
                strunzone(nextmap); // zoned mem carries over, over changelevels, so we need to free it now.
                nextmap = "";
            }
        }
    }
    sys_ticrate = cvar("sys_ticrate");//R00k Added
    //sv_friction = cvar("sv_friction");//R00k Added

    // Check for a console command
    command = cvar("temp1");
    cvar_set("temp1", "0");
    if (command)
        console_command(command);
};
