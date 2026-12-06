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

// Pick a random map from the active rotation that is neither the current map
// nor one of the listed menu choices. Falls back to any listed non-current map
// for unusually short rotations, and finally default_nextmap.
string() VoteMenu_PickRandomUnlistedMap =
{
    local float k, eligible_count = 0, chosen_index = 0;
    local string candidate;

    for (k = 1; k <= clanring_lastcount; k++)
    {
        if (!levels[k] || levels[k] == ""
            || VoteMenu_IsCurrentMap(levels[k])
            || VoteMenu_IsInMenu(levels[k]))
            continue;

        tokenize(levels[k]);
        candidate = argv(0);
        if (!candidate || candidate == "" || !found_in_warp_list(candidate))
            continue;

        eligible_count++;
        if (floor(random() * eligible_count) == 0)
            chosen_index = k;
    }

    if (chosen_index)
    {
        tokenize(levels[chosen_index]);
        return sprintf("%s", argv(0));
    }

    eligible_count = 0;
    for (k = 1; k <= VOTE_MENU_MAP_SLOTS; k++)
    {
        if (!vote_map_choices[k] || vote_map_choices[k] == ""
            || VoteMenu_IsCurrentMap(vote_map_choices[k]))
            continue;

        tokenize(vote_map_choices[k]);
        candidate = argv(0);
        if (!candidate || candidate == "" || !found_in_warp_list(candidate))
            continue;

        eligible_count++;
        if (floor(random() * eligible_count) == 0)
            chosen_index = k;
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
    float name_width = 6, title_width = 21;

    // Reinitialization can happen when a player repeatedly advances an active
    // nextmap vote. Release the previous menu before replacing its strings.
    VoteMenu_Cleanup();

    show_console_info = utils_show_nextmap_console_info();

    nextlevel = clanring_level;
    if (nextlevel < 1 || nextlevel > clanring_lastcount)
        nextlevel = 1;

    // The rotation index can still point at the map that just ended (for
    // example after a manual map vote). Find the next distinct map instead.
    index = nextlevel;
    for (float offset = 0; offset < clanring_lastcount; offset++)
    {
        if (levels[index] != "" && !VoteMenu_IsCurrentMap(levels[index]))
        {
            nextlevel = index;
            break;
        }

        index++;
        if (index > clanring_lastcount)
            index = 1;
    }

    if (levels[nextlevel] == "")
        nextmap_textline[1] = VoteMenu_FormatMapChoice(default_nextmap);
    else
        nextmap_textline[1] = levels[nextlevel];
    vote_map_choices[1] = strzone(nextmap_textline[1]);
    usedIndices[1] = nextlevel;

    for (float j = 2; j <= VOTE_MENU_MAP_SLOTS; j++)
    {
        index = floor(random() * clanring_lastcount) + 1;

        // Walk forward from a random starting point. This guarantees that we
        // terminate and that the current map is not offered when alternatives
        // exist, even with a short custom rotation.
        for (float attempts = 0; attempts < clanring_lastcount; attempts++)
        {
            canUse = TRUE;

            if (levels[index] == "" || VoteMenu_IsCurrentMap(levels[index]))
                canUse = FALSE;

            for (float i = 1; i < j; i++)
            {
                if (usedIndices[i] == index)
                {
                    canUse = FALSE;
                    break;
                }
            }

            if (canUse)
                break;

            index++;
            if (index > clanring_lastcount)
                index = 1;
        }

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
