float vote_menu_checks;

void(float passed, string description) vote_menu_assert =
{
    if (!passed) error(strcat("VOTE MENU TEST FAILED: ", description));
    vote_menu_checks++;
};

// Make the first n fake players active; the rest become spectators.
void(float n) vote_menu_set_active =
{
    entity p = find(world, classname, "player");
    for (float k = 0; p; k++)
    {
        p.style = CLANRING_CONNECTED;
        if (k >= n)
            p.style |= CLANRING_OBSERVER;
        p = find(p, classname, "player");
    }
};

void() vote_menu_check_all_voted =
{
    entity p = find(world, classname, "player");
    // The server frame, not this test, must have shortened the timer.
    vote_menu_assert(vote_map_all_voted && intermission_exittime - time > 2 && intermission_exittime - time <= 3,
        "a full split ballot leaves about three seconds");
    vote_menu_assert(!VoteMap_HasMajority(), "the ballot is split");

    float deadline = intermission_exittime;
    p.map_vote_slot = 5;
    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(intermission_exittime == deadline, "switching maps does not restart the countdown");

    p.map_vote_slot = 0;
    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(!vote_map_all_voted && intermission_exittime == vote_map_full_exittime && intermission_exittime > time + 15,
        "withdrawing a vote restores the full timer");

    // The last holdout goes AFK: nobody is left to wait for.
    p.style |= CLANRING_AFK_CLIENT;
    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(vote_map_all_voted && intermission_exittime == time + 3, "an AFK holdout does not block the vote");

    // Close to the deadline the timer is never lengthened.
    vote_map_all_voted = FALSE;
    intermission_exittime = time + 1;
    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(!vote_map_all_voted && intermission_exittime == time + 1, "a nearly finished vote is left alone");

    // Everyone AFK: no voters, so the normal timer runs.
    intermission_exittime = time + 10;
    for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
    {
        p.map_vote_slot = 0;
        p.style |= CLANRING_AFK_CLIENT;
    }
    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(!vote_map_all_voted && intermission_exittime == time + 10, "an empty ballot keeps the full timer");

    print(sprintf("VOTE MENU TEST PASSED: %g checks\n", vote_menu_checks));
    localcmd("quit\n");
};

void() vote_menu_check_intermission =
{
    entity p = find(world, classname, "player");
    vote_menu_assert(intermission_running && intermission_exittime > time,
        "passed FFA nextmap opens a timed intermission");
    vote_menu_assert(!p.map_vote_slot && !p.next_vote_time && !map_choices[2],
        "the map ballot starts clean");
    tokenize(vote_map_choices[1]);
    vote_menu_assert(argv(0) == "big1" && nextmap == "big1" && VOTE_MENU_SCREEN[0] != "",
        "intermission offers a ballot sized for the players at game end");
    entity timer = self;
    self = p;
    self.impulse = 2;
    IntermissionThink();
    vote_menu_assert(vote_menu_display == VOTE_MENU_SCREEN[0], "the player sees the map ballot");
    vote_menu_assert(self.map_vote_slot == 2 && map_choices[2] == 1,
        "the intermission ballot accepts a non-default map");
    self = timer;

    vote_map_next_check = 0;
    VoteMap_CheckAllVoted();
    vote_menu_assert(!vote_map_all_voted, "one vote out of ten keeps the full timer");

    // Ten voters, two per map: no majority, but nobody left to vote.
    float slot = 0;
    for (p = find(world, classname, "player"); p; p = find(p, classname, "player"))
    {
        p.map_vote_slot = (slot % VOTE_MENU_MAP_SLOTS) + 1;
        slot++;
    }
    VoteMap_Recount();
    self.think = vote_menu_check_all_voted;
    self.nextthink = time + 0.5;
};

void() worldspawn =
{
    float i, width, name_width, title_width;
    string name, title, row, expected, picked;

    // 1. Short BSP names shrink col 1 to 6 chars ("replay"/"random") and expand
    // col 2 to 30 chars within the 40-char centerprint line budget.
    clanring_lastcount = 5;
    clanring_level = 1;
    for (i = 1; i <= 5; i++)
    {
        switch (i)
        {
            case 1: name = "edc"; title = "Eternal Dismemberment Complex"; break;
            case 2: name = "dm2"; title = "Claustrophobopolis"; break;
            case 3: name = "dm6"; title = "The Dark Zone"; break;
            case 4: name = "skull"; title = "Skull Hunt"; break;
            case 5: name = "ultrav"; title = "Ultra Violence"; break;
        }
        warpmap[i].name = name;
        warpmap[i].title = title;
        warpmap_build_index(20);
        levels[i] = strzone(VoteMenu_FormatMapChoice(name));
    }
    VoteMenu_Init();
    width = strlen(VOTE_MENU_TEXTLINE[1]);
    vote_menu_assert(width == 42, "short BSP menu fits 40 visible chars (+2 newlines)");
    for (i = 1; i <= VOTE_MENU_TOTAL_SLOTS; i++)
    {
        row = VOTE_MENU_TEXTLINE[i];
        vote_menu_assert(strlen(row) == width, "short BSP rows share equal width");
        if (i <= VOTE_MENU_MAP_SLOTS)
        {
            tokenize(vote_map_choices[i]);
            name = argv(0);
            title = VoteMenu_get_map_by_name(name);
            expected = sprintf("%s  %s", strpad(6, name), redify(strpad(30, title)));
            vote_menu_assert(substring(row, 2, strlen(expected)) == expected, "short BSP names expand col 2 without truncating long titles");
        }
    }
    VoteMenu_Cleanup();

    // 2. Mixed/seasonal BSP names with unlisted rotation maps for Random (slot 7).
    clanring_lastcount = 7;
    clanring_level = 1;
    for (i = 1; i <= 7; i++)
    {
        switch (i)
        {
            case 1: name = "gworld"; title = "Gloomworld"; break;
            case 2: name = "bravado_halloween"; title = "Bravado Halloween"; break;
            case 3: name = "skull"; title = "Skull Hunt"; break;
            case 4: name = "q30_magenta"; title = "Magenta Monstrosity"; break;
            case 5: name = "brick_b1"; title = "Brick"; break;
            case 6: name = "aerowalk"; title = "Aerowalk"; break;
            case 7: name = "ztndm3"; title = "Blood Run"; break;
        }
        if (levels[i] != "") strunzone(levels[i]);
        warpmap[i].name = name;
        warpmap[i].title = title;
        warpmap_build_index(20);
        levels[i] = strzone(VoteMenu_FormatMapChoice(name));
    }
    VoteMenu_Init();
    name_width = 6;
    for (i = 1; i <= VOTE_MENU_MAP_SLOTS; i++)
    {
        tokenize(vote_map_choices[i]);
        name_width = max(name_width, strlen(argv(0)));
    }
    title_width = max(21, 36 - name_width);
    width = strlen(VOTE_MENU_TEXTLINE[1]);
    vote_menu_assert(width == name_width + title_width + 6, "dynamic row width matches col1 + col2 + framing");
    for (i = 1; i <= VOTE_MENU_TOTAL_SLOTS; i++)
    {
        row = VOTE_MENU_TEXTLINE[i];
        vote_menu_assert(strlen(row) == width, "all 7 centered rows have equal width");
        vote_menu_assert(VOTE_MENU_TEXTLINE[i + 8] == redify(row), "highlight preserves alignment");
        vote_menu_assert(strlen(VOTE_MENU_SCREEN[i]) > 0 && strlen(VOTE_MENU_SCREEN[i]) < 1024, "screen fits centerprint limit");

        if (i <= VOTE_MENU_MAP_SLOTS)
        {
            tokenize(vote_map_choices[i]);
            name = argv(0);
            title = VoteMenu_get_map_by_name(name);
            expected = sprintf("%s  %s", strpad(name_width, name), redify(strpad(title_width, substring(title, 0, title_width))));
            vote_menu_assert(substring(row, 2, strlen(expected)) == expected, "titles share a column and names remain complete");
        }
    }
    vote_menu_assert(strlen(VOTE_MENU_SCREEN[0]) > 0 && strlen(VOTE_MENU_SCREEN[0]) < 1024, "unhighlighted screen fits centerprint limit");
    vote_menu_assert(VoteMenu_ChoiceLabel(VOTE_MENU_SLOT_REPLAY) == sprintf("replay (%s)", clanring_current_mapname()), "replay vote label includes current map");
    vote_menu_assert(VoteMenu_ChoiceLabel(VOTE_MENU_SLOT_RANDOM) == "a random map", "random vote label matches");

    // Repeated random picks must stay strictly outside the 5 listed choices and current map.
    for (i = 0; i < 20; i++)
    {
        picked = VoteMenu_PickRandomUnlistedMap();
        vote_menu_assert(picked != "" && !VoteMenu_IsCurrentMap(picked) && !VoteMenu_IsInMenu(picked),
            "random unlisted pick excludes current map and menu choices");
    }

    VoteMenu_Cleanup();
    // 3. An unknown map and a name longer than the usual column must still align across all 7 rows.
    clanring_lastcount = 5;
    strunzone(levels[2]);
    levels[2] = strzone("a_very_long_unknown_map_name");
    VoteMenu_Init();
    width = strlen(VOTE_MENU_TEXTLINE[1]);
    vote_menu_assert(width == strlen("a_very_long_unknown_map_name") + 21 + 6, "very long unknown name preserves 21-char col 2 minimum");
    for (i = 1; i <= VOTE_MENU_TOTAL_SLOTS; i++)
    {
        vote_menu_assert(strlen(VOTE_MENU_TEXTLINE[i]) == width, "unknown long map rows have equal width");
        if (i <= VOTE_MENU_MAP_SLOTS)
        {
            tokenize(vote_map_choices[i]);
            name = argv(0);
            if (name == "a_very_long_unknown_map_name")
                vote_menu_assert(substring(VOTE_MENU_TEXTLINE[i], 2, strlen(name)) == name, "unknown map token preserved");
        }
    }
    // Tiny rotation fallback: all rotation maps are already in the menu, so random falls back to a valid listed map.
    picked = VoteMenu_PickRandomUnlistedMap();
    vote_menu_assert(picked != "" && !VoteMenu_IsCurrentMap(picked) && found_in_warp_list(picked),
        "random fallback picks valid non-current map for tiny rotations");

    VoteMenu_Cleanup();

    // 4. mapsizes.cfg: 3 small maps (2-4 players) and 4 large maps (6+).
    for (i = 1; i <= 7; i++)
    {
        switch (i)
        {
            case 1: name = "small1"; break;
            case 2: name = "big1"; break;
            case 3: name = "small2"; break;
            case 4: name = "big2"; break;
            case 5: name = "small3"; break;
            case 6: name = "big3"; break;
            case 7: name = "big4"; break;
        }
        if (levels[i] != "") strunzone(levels[i]);
        warpmap[i].name = name;
        warpmap[i].title = strcat("Title ", name);
        warpmap_build_index(20);
        levels[i] = strzone(VoteMenu_FormatMapChoice(name));
    }
    clanring_lastcount = 7;
    // Warp-listed maps whose cfg lines have invalid bounds must stay unsized.
    warpmap[8].name = "badword";
    warpmap[9].name = "badneg";
    warpmap[10].name = "badfrac";
    // A map listed in two categories, and a cfg/warp case mismatch.
    warpmap[12].name = "SMALL1";
    warpmap[13].name = "small2";
    warpmap_build_index(20);
    vote_menu_assert(found_in_warp_list("small2") == 3, "duplicate names resolve to the first warp entry");
    vote_menu_assert(found_in_warp_list("SMALL1") == 12 && found_in_warp_list("small1") == 1, "name lookup stays case sensitive");
    vote_menu_assert(!found_in_warp_list("") && !found_in_warp_list("nosuchmap"), "unknown names are not found");
    for (i = 1; i <= 13; i++)
        if (warpmap[i].name != "" && i != 13)
            vote_menu_assert(found_in_warp_list(warpmap[i].name) == i, "every warp entry is indexed");

    // The loader reads configs/mapsizes.cfg written by run_vote_menu.py.
    exec_mapsizes_cfg();
    vote_menu_assert(vote_menu_mapsizes_loaded == 7, "loader sizes every warp-listed map and skips unknown/bad lines");
    vote_menu_assert(warpmap[1].minplayers == 2 && warpmap[1].maxplayers == 4, "small range parsed");
    vote_menu_assert(warpmap[12].maxplayers == 4 && warpmap[13].maxplayers == 4, "every copy of a map is sized, ignoring case");
    vote_menu_assert(warpmap[2].minplayers == 6 && warpmap[2].maxplayers == 0, "open-ended range parsed");
    for (i = 8; i <= 10; i++)
        vote_menu_assert(!warpmap[i].minplayers && !warpmap[i].maxplayers, "non-numeric, negative and fractional bounds are rejected");
    vote_menu_assert(VoteMenu_ParsePlayerBound("12") == 12 && VoteMenu_ParsePlayerBound("0") == 0, "whole-number bounds accepted");

    entity fake;
    for (i = 0; i < 10; i++)
    {
        fake = spawn();
        fake.classname = "player";
        fake.think = SUB_Null;   // intermission schedules a player think
        fake.style = CLANRING_CONNECTED;
        if (i >= 8)
            fake.style |= CLANRING_OBSERVER;   // two spectators never count
        else if (i >= 2)
            fake.style |= CLANRING_AFK_CLIENT;
    }

    // Two active players: slot 1 skips the large next-in-rotation map, and
    // all three small maps make the menu before any large one.
    vote_menu_assert(VoteMenu_PlayerCount() == 2, "AFK clients and spectators are not counted");
    for (width = 0; width < 10; width++)
    {
        clanring_level = 2;
        float slot1 = VoteMenu_Init();
        vote_menu_assert(slot1 == 3, "slot 1 skips ahead to the next map that fits");
        vote_menu_assert(VoteMenu_IsInMenu("small1") && VoteMenu_IsInMenu("small2") && VoteMenu_IsInMenu("small3"),
            "all fitting maps are offered before non-fitting ones");
        VoteMenu_Cleanup();
    }

    // Eight active players: the four large maps fill the menu first.
    vote_menu_set_active(8);
    vote_menu_assert(VoteMenu_PlayerCount() == 8, "active players are counted");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(8);
        clanring_level = 1;
        VoteMenu_Init();
        tokenize(vote_map_choices[1]);
        vote_menu_assert(argv(0) == "big1", "slot 1 skips small map for a large crowd");
        vote_menu_assert(VoteMenu_IsInMenu("big1") && VoteMenu_IsInMenu("big2") && VoteMenu_IsInMenu("big3") && VoteMenu_IsInMenu("big4"),
            "large maps fill the menu for a large crowd");

        // Players leave before the vote resolves: random uses the new count
        // and still avoids listed maps, so it picks an unlisted small map.
        vote_menu_set_active(2);
        picked = VoteMenu_PickRandomUnlistedMap();
        vote_menu_assert(substring(picked, 0, 5) == "small" && !VoteMenu_IsInMenu(picked),
            "random picks an unlisted map that fits the current count");
        VoteMenu_Cleanup();
    }

    // Map load builds the ballot with nobody connected; intermission rebuilds
    // it from the same rotation index once the real player count is known.
    vote_menu_set_active(0);
    clanring_level = 1;
    clanring_level = VoteMenu_Init();
    tokenize(vote_map_choices[1]);
    vote_menu_assert(argv(0) == "small1", "empty server keeps rotation order at map load");
    nextmap = strzone(argv(0));
    clanring_level++;
    vote_menu_set_active(8);
    VoteMenu_RebuildForIntermission();
    vote_menu_assert(nextmap == "big1", "intermission rebuild re-picks slot 1 for the real player count");
    tokenize(vote_map_choices[1]);
    vote_menu_assert(argv(0) == "big1" && clanring_level == 3 && cvar("scratch1") == 3,
        "intermission rebuild advances the rotation from the original index");

    // Mid-match: players join after map load, and nextmap follows them when
    // it is shown. Back down to 2 players, it returns to the small map.
    strunzone(nextmap);
    VoteMenu_Cleanup();
    vote_menu_set_active(0);
    clanring_level = 1;
    clanring_level = VoteMenu_Init();
    tokenize(vote_map_choices[1]);
    nextmap = strzone(argv(0));
    clanring_level++;
    vote_menu_set_active(8);
    VoteMenu_RefreshNextmapLive();
    vote_menu_assert(nextmap == "big1" && cvar("scratch1") == 3, "live refresh follows players who joined mid-match");
    vote_menu_set_active(2);
    VoteMenu_RefreshNextmapLive();
    vote_menu_assert(nextmap == "small1" && cvar("scratch1") == 2, "live refresh re-picks from the original rotation index");

    // Intermission and game over freeze nextmap (it may be a vote's result).
    vote_menu_set_active(8);
    intermission_running = 1;
    VoteMenu_RefreshNextmapLive();
    vote_menu_assert(nextmap == "small1", "live refresh does nothing during intermission");
    intermission_running = 0;
    gameover = 1;
    VoteMenu_RefreshNextmapLive();
    vote_menu_assert(nextmap == "small1", "live refresh does nothing after the game ends");
    gameover = 0;

    // A nextmap set by something other than the ballot is left alone.
    strunzone(nextmap);
    nextmap = strzone("small3");
    VoteMenu_RebuildForIntermission();
    vote_menu_assert(nextmap == "small3", "rebuild keeps a nextmap the ballot did not choose");
    strunzone(nextmap);
    nextmap = "";
    VoteMenu_Cleanup();

    // Short rotation, every map already listed: random reuses a listed map
    // that fits the current players rather than any listed map.
    clanring_lastcount = 5;  // small1 big1 small2 big2 small3
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(2);
        clanring_level = 1;
        VoteMenu_Init();
        vote_menu_set_active(8);
        picked = VoteMenu_PickRandomUnlistedMap();
        vote_menu_assert(substring(picked, 0, 3) == "big" && VoteMenu_IsInMenu(picked),
            "short-rotation random fallback prefers a listed map that fits");
        VoteMenu_Cleanup();
    }

    // Recent-map memory: newest first, no duplicates, trimmed to the limit.
    clanring_lastcount = 7;
    cvar_set("cr_vote_recent_count", "3");
    cvar_set("cr_vote_recent_maps", "");
    VoteMenu_RecordPlayedMap("Small1");
    VoteMenu_RecordPlayedMap("big1");
    VoteMenu_RecordPlayedMap("small2");
    VoteMenu_RecordPlayedMap("small1");
    vote_menu_assert(cvar_string("cr_vote_recent_maps") == "small1 small2 big1", "recent list is newest first, lowercase, without duplicates");
    VoteMenu_RecordPlayedMap("big2");
    vote_menu_assert(cvar_string("cr_vote_recent_maps") == "big2 small1 small2", "recent list keeps only cr_vote_recent_count maps");
    vote_menu_assert(VoteMenu_IsRecentMap("small1") && !VoteMenu_IsRecentMap("small3") && !VoteMenu_IsRecentMap("small"),
        "recent check matches whole map names only");

    // Two players, small1 and small2 just played: slot 1 skips ahead to the
    // fresh small map, and the recent small maps still beat large ones.
    cvar_set("cr_vote_recent_maps", "small1 small2");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(2);
        clanring_level = 1;
        vote_menu_assert(VoteMenu_Init() == 5, "slot 1 skips recently played maps that fit");
        vote_menu_assert(VoteMenu_IsInMenu("small1") && VoteMenu_IsInMenu("small2"),
            "recent maps that fit still beat maps that do not");
        VoteMenu_Cleanup();
    }

    // Eight players, big1 and big2 just played: big3/big4 lead, and random
    // takes an unlisted fresh map before an unlisted recent one.
    cvar_set("cr_vote_recent_maps", "big1 big2");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(8);
        clanring_level = 2;
        VoteMenu_Init();
        tokenize(vote_map_choices[1]);
        vote_menu_assert(argv(0) == "big3", "slot 1 skips recent large maps for a large crowd");
        vote_menu_assert(VoteMenu_IsInMenu("big3") && VoteMenu_IsInMenu("big4"), "fresh fitting maps fill the menu first");
        VoteMenu_Cleanup();
    }
    cvar_set("cr_vote_recent_maps", "");

    // Wildcard: with five small maps that fit 2 players and one medium map
    // (4-8), the medium map only reaches the menu as the slot-5 wildcard.
    warpmap[6].minplayers = 2; warpmap[6].maxplayers = 4;   // big3 -> small
    warpmap[7].minplayers = 2; warpmap[7].maxplayers = 4;   // big4 -> small
    warpmap[11].name = "mid1";
    warpmap_build_index(20);
    warpmap[11].title = "Title mid1";
    warpmap[11].minplayers = 4; warpmap[11].maxplayers = 8;
    if (levels[8] != "") strunzone(levels[8]);
    levels[8] = strzone(VoteMenu_FormatMapChoice("mid1"));
    clanring_lastcount = 8;
    vote_menu_assert(cvar("cr_vote_wildcard") == 1, "wildcard is on by default");
    vote_menu_assert(VoteMenu_IsOneSizeUp("mid1", 2) && !VoteMenu_IsOneSizeUp("mid1", 1)
        && !VoteMenu_IsOneSizeUp("mid1", 4) && !VoteMenu_IsOneSizeUp("big1", 2),
        "one size up means a minimum 1-2 players above the count");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(2);
        clanring_level = 1;
        VoteMenu_Init();
        tokenize(vote_map_choices[VOTE_MENU_MAP_SLOTS]);
        vote_menu_assert(argv(0) == "mid1", "slot 5 offers the one-size-up wildcard");
        tokenize(vote_map_choices[1]);
        vote_menu_assert(argv(0) == "small1", "wildcard leaves slot 1 on the rotation");
        VoteMenu_Cleanup();
    }

    // Recently played wildcards are skipped; slot 5 falls back to a fit.
    cvar_set("cr_vote_recent_maps", "mid1");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(2);
        clanring_level = 1;
        VoteMenu_Init();
        vote_menu_assert(!VoteMenu_IsInMenu("mid1"), "recent wildcard falls back to a fitting map");
        VoteMenu_Cleanup();
    }
    cvar_set("cr_vote_recent_maps", "");

    // cr_vote_wildcard 0: slot 5 is an ordinary fitting map again.
    cvar_set("cr_vote_wildcard", "0");
    for (width = 0; width < 10; width++)
    {
        vote_menu_set_active(2);
        clanring_level = 1;
        VoteMenu_Init();
        vote_menu_assert(!VoteMenu_IsInMenu("mid1"), "wildcard off keeps every slot sized");
        VoteMenu_Cleanup();
    }
    cvar_set("cr_vote_wildcard", "1");
    warpmap[6].minplayers = 6; warpmap[6].maxplayers = 0;
    warpmap[7].minplayers = 6; warpmap[7].maxplayers = 0;
    clanring_lastcount = 7;

    // Rocket Arena ignores sizes: rotation order stays untouched.
    vote_menu_set_active(8);
    clanring_playmode |= CLANRING_RA_MODE;
    clanring_level = 1;
    vote_menu_assert(VoteMenu_Init() == 1, "RA mode keeps slot 1 on the next map");
    VoteMenu_Cleanup();
    clanring_playmode &= ~CLANRING_RA_MODE;

    // No sizes loaded: the rotation order is untouched (old behavior).
    vote_menu_mapsizes_loaded = 0;
    clanring_level = 1;
    vote_menu_assert(VoteMenu_Init() == 1, "unsized rotation keeps slot 1 on the next map");
    VoteMenu_Cleanup();

    // Public team modes and special modes keep their direct map change.
    clanring_playmode = CLANRING_NORMAL_MODE;
    cvar_set("teamplay", "2");
    vote_menu_assert(!votables_nextmap_intermission(), "team DM keeps direct nextmap");
    cvar_set("teamplay", "0");
    clanring_playmode = CLANRING_NORMAL_MODE | CLANRING_CAPTURE_THE_FLAG;
    vote_menu_assert(!votables_nextmap_intermission(), "public CTF keeps direct nextmap");
    clanring_playmode = CLANRING_NORMAL_MODE | CLANRING_HH_MODE;
    vote_menu_assert(!votables_nextmap_intermission(), "Head Hunters keeps direct nextmap");
    clanring_playmode = CLANRING_RA_MODE;
    vote_menu_assert(!votables_nextmap_intermission(), "Rocket Arena keeps direct nextmap");
    clanring_playmode = CLANRING_PRACTICE_MODE;
    vote_menu_assert(!votables_nextmap_intermission(), "practice keeps direct nextmap");

    // Pass a real nextmap poll. The roster grows between the request and
    // the majority, so intermission should rebuild the ballot for eight.
    precache_sound("misc/menu1.wav");
    precache_sound("misc/runekey.wav");
    clanring_playmode = CLANRING_NORMAL_MODE;
    clanring_levelcount = -1;
    vote_menu_mapsizes_loaded = 7;
    vote_menu_set_active(2);
    clanring_level = 1;
    VoteMenu_Init();
    nextmap = strzone("small1");
    self = find(world, classname, "player");
    self.map_vote_slot = 2;
    self.next_vote_time = time + 5;
    map_choices[2] = 1;
    votables_request_vote_exit();
    vote_menu_assert(clanring_request && !gameover, "nextmap waits for a majority");
    vote_menu_assert(strstrofs(clanring_request.noise1, "map voting") >= 0
        && strstrofs(clanring_request.noise2, "default") >= 0, "poll describes the ballot and its default");
    vote_menu_set_active(8);
    for (self = find(self, classname, "player"); self && clanring_request; self = find(self, classname, "player"))
        vote_yes();
    self = world;
    vote_menu_assert(!clanring_request && gameover, "a passed FFA nextmap ends the current game");
    entity check = spawn();
    check.think = vote_menu_check_intermission;
    check.nextthink = time + 0.2;
};
