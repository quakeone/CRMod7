float vote_menu_checks;

void(float passed, string description) vote_menu_assert =
{
    if (!passed) error(strcat("VOTE MENU TEST FAILED: ", description));
    vote_menu_checks++;
};

void() worldspawn =
{
    float i, width;
    string name, title, row, expected, picked;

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
        warpmap[i].name = name;
        warpmap[i].title = title;
        levels[i] = strzone(VoteMenu_FormatMapChoice(name));
    }
    VoteMenu_Init();
    width = strlen(VOTE_MENU_TEXTLINE[1]);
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
            expected = sprintf("%s %s", strpad(width - 26, name), redify(strpad(21, title)));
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
    // An unknown map and a name longer than the usual column must still align across all 7 rows.
    clanring_lastcount = 5;
    strunzone(levels[2]);
    levels[2] = strzone("a_very_long_unknown_map_name");
    VoteMenu_Init();
    width = strlen(VOTE_MENU_TEXTLINE[1]);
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
