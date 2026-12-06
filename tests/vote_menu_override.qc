float vote_menu_checks;

void(float passed, string description) vote_menu_assert =
{
    if (!passed) error(strcat("VOTE MENU TEST FAILED: ", description));
    vote_menu_checks++;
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
    print(sprintf("VOTE MENU TEST PASSED: %g checks\n", vote_menu_checks));
    localcmd("quit\n");
};
