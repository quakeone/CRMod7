float input_checks;
string input_center;

void(float passed, string description) input_assert =
{
    if (!passed) error(strcat("PLAYER INPUT TEST FAILED: ", description));
    input_checks++;
};

void(float index, string mapfile) input_add_map =
{
    warpmap[index].name = strzone(mapfile);
    warpmap[index].title = strzone("Test Title");
    warpmap[index].author = strzone("author");
};

entity(string name) input_player =
{
    entity p = spawn();
    p.classname = "player";
    p.netname = name;
    p.style = CLANRING_CONNECTED;
    p.use = p.touch = p.think = SUB_Null;
    p.nextthink = -1;
    p.movetype = MOVETYPE_NONE;
    p.health = 100;
    return p;
};

// Suggestions are printed in the alternate color; compare them in white.
void(string typed, string expected) input_suggest =
{
    string got = clanring_suggest_maps(typed);
    input_assert(strconv(0, 1, 1, got) == expected, sprintf("suggest %s: got \"%s\"", typed, strconv(0, 1, 1, got)));
};

float input_passed_votes;
void() input_vote_passes = { input_passed_votes++; };

void(entity voter, string cmd) input_say =
{
    self = voter;
    input_chat = "";
    SV_ParseClientCommand(cmd);
};

void() input_test_maps =
{
    float i;

    for (i = 1; i < WARP_CATEGORY_SIZE * WARP_MAPLIST_SIZE; i++)
        warpmap[i].name = warpmap[i].title = string_null;
    input_add_map(1, "aerowalk");
    input_add_map(2, "aerowalkfrost");
    input_add_map(3, "ztndm3");
    input_add_map(4, "Bravado");
    input_add_map(5, "aeronotinstalled");
    input_add_map(6, "aerowalk");
    input_add_map(7, "dm2");
    input_add_map(8, "DM4");
    input_add_map(9, "dm4");
    input_add_map(10, "xzfiller1");
    input_add_map(11, "xzfiller2");
    input_add_map(12, "xzfiller3");
    // More names than the engine keeps temporary strings for.
    for (i = 100; i < 1400; i++)
        input_add_map(i, sprintf("qq%d", i));
    warpmap_build_index(WARP_CATEGORY_SIZE * WARP_MAPLIST_SIZE - 1);

    input_assert(found_in_warp_list_nocase("AeroWalk") == 1, "names match in any case");
    input_assert(found_in_warp_list_nocase("bravado") == 4, "mixed-case entries match lowercase typing");
    input_assert(found_in_warp_list_nocase("dm4") == 9 && found_in_warp_list_nocase("DM4") == 8, "an exact name wins over another case");
    input_assert(!found_in_warp_list_nocase("") && !found_in_warp_list_nocase("nope"), "unknown names are not found");
    input_assert(!found_in_warp_list("BRAVADO"), "config lookups stay exact");
    input_assert(SV_ParseClientCommand_MapArg(0, "ZTNDM3") == 3, "typed map arguments ignore case");

    input_suggest("aero", "aerowalk or aerowalkfrost");
    input_suggest("aerowlak", "aerowalk");
    input_suggest("AEROWLAK", "aerowalk");
    input_suggest("aerowalkk", "aerowalk");
    input_suggest("ztdm3", "ztndm3");
    input_suggest("brabado", "Bravado");
    input_suggest("frost", "aerowalkfrost");
    input_suggest("xz", "xzfiller1, xzfiller2 or xzfiller3");
    input_suggest("dm3", "dm2, DM4, dm4 or ztndm3");
    input_suggest("a", "");
    input_suggest("nothinglikeit", "");
    input_suggest("aeronot", "");

    input_assert(!clanring_one_typo_apart("dm3", "dm3"), "identical is not a typo");
    input_assert(!clanring_one_typo_apart("dm3", "dm345"), "two extra letters are not one typo");
    input_assert(!clanring_one_typo_apart("abcd", "badc"), "two swaps are not one typo");
    input_assert(clanring_one_typo_apart("aab", "ab") && clanring_one_typo_apart("ab", "aab"), "a repeated letter is one typo");
};

void() input_test_votes =
{
    entity a = input_player("A"), b = input_player("B"), c = input_player("C"), d = input_player("D"), e = input_player("E");

    input_assert(clanring_chat_vote_cast(2, "SAY", " Yes ") == 1, "case and spaces are ignored");
    input_assert(clanring_chat_vote_cast(2, "say", "no") == 2, "no is recognized");
    input_assert(!clanring_chat_vote_cast(2, "say", "yes please"), "longer quoted chat is not a vote");
    input_assert(!clanring_chat_vote_cast(3, "say", "yes"), "longer chat is not a vote");
    input_assert(!clanring_chat_vote_cast(2, "say_team", "yes"), "team chat is not a vote");
    input_assert(!clanring_chat_vote_cast(2, "say", "yess"), "similar words are not votes");

    clanring_request = world;
    input_say(b, "say yes");
    input_assert(input_chat == "say yes" && !b.vote, "without a vote it is ordinary chat");

    self = a;
    input_assert(vote_init("test ", "vote", input_vote_passes), "a vote starts");
    vote_yes();
    input_assert(clanring_request != world && a.vote == 1, "five players need more than one ballot");

    input_say(b, "say \"no\"");
    input_assert(b.vote == 2 && input_chat == "say \"no\"", "chat no counts and is still shown");
    input_say(b, "say \"yes\"");
    input_assert(b.vote == 1, "chat can change a ballot");
    input_say(c, "say_team yes");
    input_assert(!c.vote && input_chat == "say_team yes", "team chat passes through");
    input_say(c, "say yes but later");
    input_assert(!c.vote, "a sentence is not a ballot");

    b.style |= CLANRING_ADMINISTRATOR;
    input_say(b, "say yes");
    input_assert(clanring_request != world && !input_passed_votes, "an admin repeating yes in chat does not force the vote");
    b.style -= CLANRING_ADMINISTRATOR;

    input_say(c, "say YES");
    input_assert(clanring_request == world && input_passed_votes == 1, "a chat ballot can pass the vote");
    remove(a); remove(b); remove(c); remove(d); remove(e);
};

void() input_check_width =
{
    float i, col, width, ch;
    // Skip the toggles: the compiler already turned \b text into colored characters.
    for (i = 0; i < strlen(input_center); i++)
    {
        ch = str2chr(input_center, i);
        if (ch == 10) { if (col > width) width = col; col = 0; }
        else col++;
    }
    input_assert(width <= 40, sprintf("welcome lines fit 40 columns, got %g", width));
};

float(string text) input_center_has = { return strstrofs(strconv(0, 1, 1, input_center), text, 0) >= 0; };

void() input_test_welcome =
{
    self = input_player("New");
    self.oflags = OBSERVER_FLY;
    teamplay = 0;
    float real = found_in_warp_list(mapname);
    input_assert(!real, "test map starts unlisted");
    world.message = "Fallback Title";
    clanring_state = 0;

    clanring_playmode = CLANRING_NORMAL_MODE;
    input_center = motd_welcome_text();
    input_check_width();
    input_assert(input_center_has("normal ffa deathmatch mode") && input_center_has("Fallback Title (player_input_test)"), "ffa shows mode and map");
    input_assert(input_center_has("observer") && input_center_has("warp") && !input_center_has("red/blue"), "ffa lists its commands");

    clanring_playmode = CLANRING_MATCH_MODE | CLANRING_CAPTURE_THE_FLAG;
    input_center = motd_welcome_text();
    input_check_width();
    input_assert(input_center_has("ctf match mode") && input_center_has("red/blue") && !input_center_has("observer"), "match mode explains joining");

    clanring_playmode = CLANRING_HH_MODE;
    input_center = motd_welcome_text();
    input_check_width();
    input_assert(input_center_has("hhhelp"), "head hunters points to its help");

    input_add_map(20, mapname);
    warpmap[20].title = "A Very Long Map Title That Would Never Fit On One Line";
    warpmap_build_index(WARP_CATEGORY_SIZE * WARP_MAPLIST_SIZE - 1);
    input_center = motd_welcome_text();
    input_check_width();
    input_assert(input_center_has("A Very Long Map") && input_center_has("(player_input_test)"), "long titles are cut, not the map name");
    remove(self);
};

void() input_test_start_lock =
{
    entity a = input_player("A"), b = input_player("B");
    clanring_playmode = CLANRING_NORMAL_MODE;
    teamplay = 0;
    cvar_set("teamplay", "0");
    registercvar("cr_ffa_start_delay", "5");
    cvar_set("cr_ffa_start_delay", "5");
    clanring_ffa_start_lock_start_time = time;
    input_assert(ffa_start_lock_active() && clanring_ffa_start_lock_until == time + 5, "the countdown runs with two players");
    b.style |= CLANRING_OBSERVER;
    input_assert(!ffa_start_lock_active(), "a lone player is not held");
    b.style -= CLANRING_OBSERVER;
    clanring_ffa_start_lock_start_time = time - 4;
    input_assert(ffa_start_lock_active(), "the countdown holds until it ends");
    clanring_ffa_start_lock_start_time = time - 5;
    input_assert(!ffa_start_lock_active() && !clanring_ffa_start_lock_until, "the countdown ends on time");
    clanring_ffa_start_lock_start_time = time;
    input_assert(ffa_start_lock_active(), "a restarted countdown runs again");
    remove(a); remove(b);
};

void() worldspawn =
{
    lastspawn = world;
    clanring_sentinel = spawn();
    clanring_playmode = CLANRING_NORMAL_MODE;
    registercvar("cr_vote_duration", "20");
    input_test_maps();
    input_test_votes();
    input_test_welcome();
    input_test_start_lock();
    print(sprintf("PLAYER INPUT TEST PASSED: %g checks\n", input_checks));
    localcmd("quit\n");
};
