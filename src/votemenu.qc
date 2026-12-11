/*
    ---------------------------------------------------
    G A M E O V E R   N E X T M A P   V O T E   M E N U
    ---------------------------------------------------
*/

string VOTE_MENU_TEXTLINE[16];
string VOTE_MENU_SCREEN[8];

//
// V o t e M e n u  G e t  M a p   b y   N a m e
//
// returns a string for the title of 'maparg' from the global warpmap array; for example: "The Abandoned Base".
//
string VoteMenu_get_map_by_name(string maparg) =
{
    if (maparg == "")
        return "Error";

	for (float index = 1 ; index < (warpmap.length) ; index++)
	{
		if (warpmap[index].name != "" && warpmap[index].name == maparg)
			return (warpmap[index].title);
	}
	return "error";
};

string(string maparg) VoteMenu_FormatMapChoice =
{
    string title;

    if (maparg == "")
        return "";

    title = VoteMenu_get_map_by_name(maparg);
    if (title == "" || title == "error" || title == "Error")
        return maparg;

    // Keep the complete map token: this string also supplies the changelevel name.
    return sprintf("%s %s",
        strpad(16, maparg),
        redify(strpad(21, substring(title, 0, 21))));
};

// Display columns are independent of the stored choice/changelevel token.
// Look up the full title from warpmap so short BSP names can give col 2 more
// than the 21-char default stored in levels[].
string(string choice, float name_width, float title_width) VoteMenu_FormatDisplayChoice =
{
    string name, title;

    tokenize(choice);
    name = argv(0);
    title = VoteMenu_get_map_by_name(name);
    if (title != "" && title != "error" && title != "Error")
        title = redify(strpad(title_width, substring(strtrim(title), 0, title_width)));
    else
    {
        title = strtrim(substring(choice, strlen(name), strlen(choice)));
        title = strpad(title_width, substring(title, 0, title_width));
    }

    return sprintf("%s  %s", strpad(name_width, name), title);
};

string(string keyword, string label, float name_width, float title_width) VoteMenu_FormatSpecialRow =
{
    return sprintf("%s  %s",
        strpad(name_width, keyword),
        redify(strpad(title_width, substring(label, 0, title_width))));
};

string(float slot) VoteMenu_SlotDigit =
{
    switch (slot)
    {
        case 1: return "\1";
        case 2: return "\2";
        case 3: return "\3";
        case 4: return "\4";
        case 5: return "\5";
        case 6: return "\6";
        case 7: return "\7";
    }
    return " ";
};

string(float slot) VoteMenu_ChoiceLabel =
{
    if (slot == VOTE_MENU_SLOT_REPLAY)
        return sprintf("replay (%s)", clanring_current_mapname());
    if (slot == VOTE_MENU_SLOT_RANDOM)
        return "a random map";
    if (slot >= 1 && slot <= VOTE_MENU_MAP_SLOTS && vote_map_choices[slot] != "")
    {
        tokenize(vote_map_choices[slot]);
        return argv(0);
    }
    return "";
};

float(string choice) VoteMenu_IsCurrentMap =
{
    if (!choice || choice == "")
        return FALSE;

    tokenize(choice);
    return !strcasecmp(argv(0), clanring_current_mapname());
};

float(string choice) VoteMenu_IsInMenu =
{
    local string map_token;
    local float i;

    if (!choice || choice == "")
        return FALSE;

    tokenize(choice);
    if (argv(0) == "")
        return FALSE;

    map_token = strzone(argv(0));
    for (i = 1; i <= VOTE_MENU_MAP_SLOTS; i++)
    {
        if (!vote_map_choices[i] || vote_map_choices[i] == "")
            continue;

        tokenize(vote_map_choices[i]);
        if (!strcasecmp(argv(0), map_token))
        {
            strunzone(map_token);
            return TRUE;
        }
    }

    strunzone(map_token);
    return FALSE;
};

//
//  M A P   S I Z E S
//
//  configs/mapsizes.cfg gives each map the player range it plays well with:
//      dm6        2  6
//      aerowalk   2  4
//      dm3        4  0     // 0 = no bound on that side
//  The vote menu prefers maps whose range fits the current player count.
//  Maps without an entry, or a missing file, are never filtered.
//
// Picks run in passes, loosest last, so short rotations still fill the menu:
//   0  fits its range         not recently played
//   1  within FIT_SLACK       not recently played
//   2  fits its range         recently played allowed
//   3  within FIT_SLACK       recently played allowed
//   4  any size               not recently played
//   5  any size               recently played allowed
// Sizing narrows the pool, so without the recent-map memory (borrowed from
// RuneQuake's levels-played list) the same few maps would keep coming back.
float VOTE_MENU_FIT_SLACK = 2;
float VOTE_MENU_LAST_PASS = 5;
float vote_menu_mapsizes_loaded;
float vote_menu_rotation_start;    // rotation index the current ballot was built from

// Whole number 0-999, or -1 for anything else ("abc", "-2", "2.5", "").
float(string s) VoteMenu_ParsePlayerBound =
{
    local float i, c, len;

    len = strlen(s);
    if (len < 1 || len > 3)
        return -1;
    for (i = 0; i < len; i++)
    {
        c = str2chr(s, i);
        if (c < 48 || c > 57)
            return -1;
    }
    return stof(s);
};

// cr_vote_recent_maps: the last cr_vote_recent_count maps played, newest
// first, space separated. Kept in a cvar so it survives map changes.
void(string played) VoteMenu_RecordPlayedMap =
{
    local string list, name, entry;
    local float n, i, limit, kept = 1;

    limit = floor(cvar("cr_vote_recent_count"));
    if (limit < 1)
    {
        cvar_set("cr_vote_recent_maps", "");
        return;
    }
    if (limit > 32)
        limit = 32;

    name = strtolower(played);
    if (name == "")
        return;

    list = name;
    n = tokenize(cvar_string("cr_vote_recent_maps"));
    for (i = 0; i < n && kept < limit; i++)
    {
        entry = strtolower(argv(i));
        if (entry == "" || entry == name)
            continue;
        list = strcat(list, " ", entry);
        kept++;
    }
    cvar_set("cr_vote_recent_maps", list);
};

void() exec_mapsizes_cfg =
{
    filestream f;
    string line, sizemap;
    float argc, minp, maxp, index, matched, loaded = 0;

    registercvar("cr_vote_recent_count", "8");
    registercvar("cr_vote_recent_maps", "");
    registercvar("cr_vote_wildcard", "1");
    VoteMenu_RecordPlayedMap(clanring_current_mapname());

    vote_menu_mapsizes_loaded = 0;
    f = fopen("configs/mapsizes.cfg", FILE_READ);
    if (f < 0)
        return;

    while ((line = fgets(f)))
    {
        argc = tokenize(line);
        if (!argc)
            continue;
        sizemap = argv(0);
        if (sizemap == "//" || sizemap == "#" || substring(sizemap, 0, 2) == "//")
            continue;
        if (argc < 3)
        {
            print(sprintf("[MapSizes] Skipping \"%s\": expected <map> <min> <max>\n", sizemap));
            continue;
        }

        minp = VoteMenu_ParsePlayerBound(argv(1));
        maxp = VoteMenu_ParsePlayerBound(argv(2));
        if (minp < 0 || maxp < 0)
        {
            print(sprintf("[MapSizes] Skipping %s: bounds must be whole numbers (0 = none), got \"%s\" \"%s\"\n",
                sizemap, argv(1), argv(2)));
            continue;
        }
        if (minp && maxp && minp > maxp)
        {
            print(sprintf("[MapSizes] Skipping %s: min %g > max %g\n", sizemap, minp, maxp));
            continue;
        }

        // A map can be listed in several warp categories; size every copy.
        matched = FALSE;
        for (index = 1; index < (WARP_CATEGORY_SIZE * WARP_MAPLIST_SIZE); index++)
        {
            if (warpmap[index].name != "" && !strcasecmp(warpmap[index].name, sizemap))
            {
                warpmap[index].minplayers = minp;
                warpmap[index].maxplayers = maxp;
                matched = TRUE;
            }
        }
        if (matched)
            loaded++;
    }
    fclose(f);

    vote_menu_mapsizes_loaded = loaded;
    print(sprintf("[MapSizes] Loaded player ranges for %g maps\n", loaded));
};

// Players in the game that is ending: connected, not observing, not AFK.
// Spectators are left out so four players and six spectators is a 4-player
// game. The ballot is rebuilt when intermission starts, before anyone moves.
float() VoteMenu_PlayerCount =
{
    local entity p;
    local float n = 0;

    p = find(world, classname, "player");
    while (p)
    {
        if ((p.style & CLANRING_CONNECTED)
            && !(p.style & (CLANRING_OBSERVER | CLANRING_AFK_CLIENT)))
            n++;
        p = find(p, classname, "player");
    }
    return n;
};

// Sizing needs ranges, and is off in Rocket Arena: only two players fight at
// a time there, so the server's headcount says nothing about map size.
float() VoteMenu_SizingActive =
{
    return vote_menu_mapsizes_loaded && !(clanring_playmode & CLANRING_RA_MODE);
};

// How many players outside its configured range a map is (0 = fits or unsized).
float(string choice, float players) VoteMenu_MapFitDistance =
{
    local float index;

    if (!VoteMenu_SizingActive() || players < 1 || !choice || choice == "")
        return 0;

    tokenize(choice);
    index = found_in_warp_list(argv(0));
    if (!index)
        return 0;

    if (warpmap[index].minplayers && players < warpmap[index].minplayers)
        return warpmap[index].minplayers - players;
    if (warpmap[index].maxplayers && players > warpmap[index].maxplayers)
        return players - warpmap[index].maxplayers;
    return 0;
};

// Played within the last cr_vote_recent_count maps (only while sizing is on,
// so servers without mapsizes.cfg keep the plain rotation).
float(string choice) VoteMenu_IsRecentMap =
{
    local string name;

    if (!VoteMenu_SizingActive() || !choice || choice == "")
        return FALSE;

    tokenize(choice);
    name = strtolower(argv(0));
    if (name == "")
        return FALSE;
    return strstrofs(strcat(" ", cvar_string("cr_vote_recent_maps"), " "),
                     strcat(" ", name, " "), 0) >= 0;
};

// One size up: the map wants a few more players than are here now (its
// minimum is above the count by at most FIT_SLACK). Small servers often grow
// between maps, so slot 5 offers one of these as a wildcard.
float(string choice, float players) VoteMenu_IsOneSizeUp =
{
    local float index, need;

    if (!VoteMenu_SizingActive() || players < 1 || !choice || choice == "")
        return FALSE;

    tokenize(choice);
    index = found_in_warp_list(argv(0));
    if (!index)
        return FALSE;

    need = warpmap[index].minplayers - players;
    return need > 0 && need <= VOTE_MENU_FIT_SLACK;
};

// Pass -1 is the slot-5 wildcard: one size up and not recently played.
float(string choice, float players, float pass) VoteMenu_MapFitsPass =
{
    local float distance;

    if (pass < 0)
        return !VoteMenu_IsRecentMap(choice) && VoteMenu_IsOneSizeUp(choice, players);

    if (pass == 0 || pass == 1 || pass == 4)
        if (VoteMenu_IsRecentMap(choice))
            return FALSE;
    if (pass >= 4)
        return TRUE;

    distance = VoteMenu_MapFitDistance(choice, players);
    if (pass == 1 || pass == 3)
        return distance <= VOTE_MENU_FIT_SLACK;
    return distance == 0;
};

// Pick a random map from the active rotation that is neither the current map
// nor one of the listed menu choices. Falls back to any listed non-current map
// for unusually short rotations, and finally default_nextmap. Prefers maps
// whose mapsizes.cfg range fits the players connected when the vote resolves.
string() VoteMenu_PickRandomUnlistedMap =
{
    local float k, pass, players, eligible_count = 0, chosen_index = 0;
    local string candidate;

    players = VoteMenu_PlayerCount();
    for (pass = 0; pass <= VOTE_MENU_LAST_PASS && !chosen_index; pass++)
    {
        eligible_count = 0;
        for (k = 1; k <= clanring_lastcount; k++)
        {
            if (!levels[k] || levels[k] == ""
                || VoteMenu_IsCurrentMap(levels[k])
                || VoteMenu_IsInMenu(levels[k])
                || !VoteMenu_MapFitsPass(levels[k], players, pass))
                continue;

            tokenize(levels[k]);
            candidate = argv(0);
            if (!candidate || candidate == "" || !found_in_warp_list(candidate))
                continue;

            eligible_count++;
            if (floor(random() * eligible_count) == 0)
                chosen_index = k;
        }
    }

    if (chosen_index)
    {
        tokenize(levels[chosen_index]);
        return sprintf("%s", argv(0));
    }

    // Short rotations: every rotation map is already listed, so reuse a listed
    // choice, still preferring one sized for the current players.
    for (pass = 0; pass <= VOTE_MENU_LAST_PASS && !chosen_index; pass++)
    {
        eligible_count = 0;
        for (k = 1; k <= VOTE_MENU_MAP_SLOTS; k++)
        {
            if (!vote_map_choices[k] || vote_map_choices[k] == ""
                || VoteMenu_IsCurrentMap(vote_map_choices[k])
                || !VoteMenu_MapFitsPass(vote_map_choices[k], players, pass))
                continue;

            tokenize(vote_map_choices[k]);
            candidate = argv(0);
            if (!candidate || candidate == "" || !found_in_warp_list(candidate))
                continue;

            eligible_count++;
            if (floor(random() * eligible_count) == 0)
                chosen_index = k;
        }
    }

    if (chosen_index)
    {
        tokenize(vote_map_choices[chosen_index]);
        return sprintf("%s", argv(0));
    }

    return default_nextmap;
};

void() VoteMenu_Cleanup =
{
	local float i;

	for (i = 1; i <= VOTE_MENU_TOTAL_SLOTS; i++)
	{
		if (vote_map_choices[i] != "")
			strunzone(vote_map_choices[i]);
		vote_map_choices[i] = "";

		if (VOTE_MENU_TEXTLINE[i] != "")
			strunzone(VOTE_MENU_TEXTLINE[i]);
		VOTE_MENU_TEXTLINE[i] = "";

		if (VOTE_MENU_TEXTLINE[i + 8] != "")
			strunzone(VOTE_MENU_TEXTLINE[i + 8]);
		VOTE_MENU_TEXTLINE[i + 8] = "";
	}

	for (i = 0; i <= VOTE_MENU_TOTAL_SLOTS; i++)
	{
		if (VOTE_MENU_SCREEN[i] != "")
			strunzone(VOTE_MENU_SCREEN[i]);
		VOTE_MENU_SCREEN[i] = "";
	}
};

//
//	V O T E   M E N U   I N I T
//
//	Initialize all the wacky strings to construct the menu
//
float () VoteMenu_Init =
{
    string nextmap_textline[6];
    float usedIndices[6];
    float nextlevel, index = 1, canUse = FALSE, show_console_info;
    float players, pass, found, eligible;
    float name_width = 6, title_width = 21;

    // Reinitialization can happen when a player repeatedly advances an active
    // nextmap vote. Release the previous menu before replacing its strings.
    VoteMenu_Cleanup();

    show_console_info = utils_show_nextmap_console_info();

    nextlevel = clanring_level;
    if (nextlevel < 1 || nextlevel > clanring_lastcount)
        nextlevel = 1;
    vote_menu_rotation_start = nextlevel;

    players = VoteMenu_PlayerCount();

    // The rotation index can still point at the map that just ended (for
    // example after a manual map vote). Find the next distinct map instead,
    // skipping ahead past maps sized for a different player count.
    found = FALSE;
    for (pass = 0; pass <= VOTE_MENU_LAST_PASS && !found; pass++)
    {
        index = nextlevel;
        for (float offset = 0; offset < clanring_lastcount; offset++)
        {
            if (levels[index] != "" && !VoteMenu_IsCurrentMap(levels[index])
                && VoteMenu_MapFitsPass(levels[index], players, pass))
            {
                nextlevel = index;
                found = TRUE;
                break;
            }

            index++;
            if (index > clanring_lastcount)
                index = 1;
        }
    }

    if (levels[nextlevel] == "")
        nextmap_textline[1] = VoteMenu_FormatMapChoice(default_nextmap);
    else
        nextmap_textline[1] = levels[nextlevel];
    vote_map_choices[1] = strzone(nextmap_textline[1]);
    usedIndices[1] = nextlevel;

    for (float j = 2; j <= VOTE_MENU_MAP_SLOTS; j++)
    {
        // Pick uniformly among unused, non-current rotation maps, preferring
        // maps sized for the current player count and widening the fit only
        // when a pass runs dry. Short rotations still fill every slot. The
        // last slot first tries a one-size-up wildcard (cr_vote_wildcard).
        index = 0;
        pass = 0;
        if (j == VOTE_MENU_MAP_SLOTS && cvar("cr_vote_wildcard"))
            pass = -1;
        for (; pass <= VOTE_MENU_LAST_PASS && !index; pass++)
        {
            eligible = 0;
            for (float k = 1; k <= clanring_lastcount; k++)
            {
                canUse = TRUE;

                if (levels[k] == "" || VoteMenu_IsCurrentMap(levels[k])
                    || !VoteMenu_MapFitsPass(levels[k], players, pass))
                    canUse = FALSE;

                for (float i = 1; i < j && canUse; i++)
                {
                    if (usedIndices[i] == k)
                        canUse = FALSE;
                }

                if (!canUse)
                    continue;

                eligible++;
                if (floor(random() * eligible) == 0)
                    index = k;
            }
        }
        canUse = (index != 0);

        if (canUse && levels[index] != "")
        {
            usedIndices[j] = index;
            nextmap_textline[j] = levels[index];
            if (show_console_info)
                dprint(nextmap_textline[j], "\n");
            vote_map_choices[j] = strzone(nextmap_textline[j]);
        }
        else
        {
            if (show_console_info)
                dprint("Not enough distinct non-current maps to fill vote menu\n");

            // Keep every menu slot usable without reintroducing the current
            // map. Duplicate slot 1 only for unusually short rotations.
            nextmap_textline[j] = nextmap_textline[1];
            vote_map_choices[j] = strzone(nextmap_textline[j]);
        }
        canUse = FALSE;
    }

    string cur_map = clanring_current_mapname();
    if (cur_map != "")
        vote_map_choices[VOTE_MENU_SLOT_REPLAY] = strzone(VoteMenu_FormatMapChoice(cur_map));
    else
        vote_map_choices[VOTE_MENU_SLOT_REPLAY] = "";
    vote_map_choices[VOTE_MENU_SLOT_RANDOM] = strzone("random");

	VOTE_MENU_TEXTLINE[0] = "\(\=\=\=\=\=\= Vote for the Next Map \=\=\=\=\=\=\)\n\n\n";
	VOTE_MENU_TEXTLINE[8] = "\n\n";

    // Centerprint centers each line separately. Size col 1 dynamically from
    // the longest label on the menu (at least 6 for "replay"/"random") and
    // give any leftover width within Quake's 40-char line budget to col 2.
    name_width = 6;
    for (float slot = 1; slot <= VOTE_MENU_MAP_SLOTS; slot++)
    {
        tokenize(vote_map_choices[slot]);
        name_width = max(name_width, strlen(argv(0)));
    }
    title_width = max(21, 36 - name_width);

    // Zone each row and its redified highlight inside the loop so peak
    // tempstring usage stays well within DP_QC_MULTIPLETEMPSTRINGS limits.
    for (float slot = 1; slot <= VOTE_MENU_TOTAL_SLOTS; slot++)
    {
        string display;

        if (slot <= VOTE_MENU_MAP_SLOTS)
            display = VoteMenu_FormatDisplayChoice(vote_map_choices[slot], name_width, title_width);
        else if (slot == VOTE_MENU_SLOT_REPLAY)
            display = VoteMenu_FormatSpecialRow("replay", "Replay Current Map", name_width, title_width);
        else
            display = VoteMenu_FormatSpecialRow("random", "Random Unlisted Map", name_width, title_width);

        VOTE_MENU_TEXTLINE[slot] = strzone(sprintf("%s %s\n\n", VoteMenu_SlotDigit(slot), display));
        VOTE_MENU_TEXTLINE[slot + 8] = strzone(redify(VOTE_MENU_TEXTLINE[slot]));
    }

    // Pre-compose each menu highlight state into a single zoned string so
    // VoteMenu_Print bypasses centerprint's 7-string argument cap with zero
    // runtime tempstring allocations.
    for (float screen = 0; screen <= VOTE_MENU_TOTAL_SLOTS; screen++)
    {
        string row1 = (screen == 1) ? VOTE_MENU_TEXTLINE[9]  : VOTE_MENU_TEXTLINE[1];
        string row2 = (screen == 2) ? VOTE_MENU_TEXTLINE[10] : VOTE_MENU_TEXTLINE[2];
        string row3 = (screen == 3) ? VOTE_MENU_TEXTLINE[11] : VOTE_MENU_TEXTLINE[3];
        string row4 = (screen == 4) ? VOTE_MENU_TEXTLINE[12] : VOTE_MENU_TEXTLINE[4];
        string row5 = (screen == 5) ? VOTE_MENU_TEXTLINE[13] : VOTE_MENU_TEXTLINE[5];
        string row6 = (screen == 6) ? VOTE_MENU_TEXTLINE[14] : VOTE_MENU_TEXTLINE[6];
        string row7 = (screen == 7) ? VOTE_MENU_TEXTLINE[15] : VOTE_MENU_TEXTLINE[7];

        VOTE_MENU_SCREEN[screen] = strzone(strcat(
            strcat(VOTE_MENU_TEXTLINE[0], row1, row2, row3, row4, row5, row6, row7),
            VOTE_MENU_TEXTLINE[8]));
    }

    return nextlevel;
};

// The ballot is first built while the map loads, before anyone has connected,
// so it cannot know the player count. Re-pick it from the same rotation index
// for the players there now. Mirrors the nextmap/scratch1 bookkeeping in
// clanring_nextlevel_config.
void() VoteMenu_RefreshNextmap =
{
    local string previous;

    if (!VoteMenu_SizingActive() || clanring_lastcount < 1
        || vote_map_choices[1] == "" || nextmap == "")
        return;

    // Leave a nextmap chosen by anything other than this ballot alone.
    tokenize(vote_map_choices[1]);
    if (strcasecmp(argv(0), nextmap))
        return;

    previous = nextmap;
    clanring_level = vote_menu_rotation_start;
    clanring_level = VoteMenu_Init();
    tokenize(vote_map_choices[1]);
    nextmap = strzone(argv(0));

    if (utils_show_nextmap_console_info() && strcasecmp(previous, nextmap))
        print(sprintf("NextMap is now %s (was %s).\n", nextmap, previous));
    strunzone(previous);

    clanring_level++;
    if (clanring_level > clanring_lastcount)
        clanring_level = 1;
    utils_set_cvar("scratch1", clanring_level);
};

// Intermission: the players in the game that just ended pick the ballot.
void() VoteMenu_RebuildForIntermission =
{
    VoteMenu_RefreshNextmap();
};

// During a match, before nextmap is shown or an exit vote starts, so what
// players see is what they get. Never during intermission or after the game
// ends: by then the ballot is fixed, and nextmap may be a vote's result.
void() VoteMenu_RefreshNextmapLive =
{
    if (intermission_running || gameover)
        return;
    VoteMenu_RefreshNextmap();
};

.float centerTime;

void(float slot) VoteMenu_Centerprint =
{
	if (slot < 0 || slot > VOTE_MENU_TOTAL_SLOTS)
		slot = 0;

	if (VOTE_MENU_SCREEN[slot] != "")
		centerprint(self, VOTE_MENU_SCREEN[slot]);
};

void () VoteMenu_Print =
{
	local float displayed_vote;
	local entity ballot_owner;

	if (self.style & CLANRING_AFK_CLIENT)
		return;

	// if (!(self.style & CLANRING_CONNECTED))
	// 	return;

	if (self.centerTime <= time)
	{
		pqc_match_time (0, (floor(intermission_exittime - time)));

		displayed_vote = self.map_vote_slot;
		if (displayed_vote < 0 || displayed_vote > VOTE_MENU_TOTAL_SLOTS)
			displayed_vote = 0;
		if (VoteIP_Mode() == VOTE_IP_MODE_ENFORCE && displayed_vote)
		{
			ballot_owner = VoteIP_FindBallotOwner(self, VOTE_BALLOT_MAP);
			if (ballot_owner != self)
				displayed_vote = 0;
		}

		VoteMenu_Centerprint(displayed_vote);
		self.centerTime = time + 1;
	}
};

//eof
