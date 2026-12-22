void () Practice_Object_Remove;

void () clan_arena_init_world =
{
	boss = spawn ();
    boss.max_rounds 	= 9;
    boss.max_players 	= 8;//R00k: changed v1.52
    boss.start_players	= 3;
    boss.max_teams  	= 4;
	boss.round			= 1;
	boss.count 			= 10;
	boss.state 			= CA_MATCH_WAITING;
	boss.wait 			= 0;
	boss.maprecycle		= 0;
	boss.armorvalue  	= 200;
	boss.armortype   	= 80.001;
    boss.health      	= 100;
    boss.ammo_shells 	= 100;
    boss.ammo_nails  	= 100;
    boss.ammo_rockets	= 50;
    boss.ammo_cells  	= 30;
    if (clanring_playmode & CLANRING_WIPEOUT_MODE)
    {
        boss.ammo_nails = 200;
        boss.ammo_cells = 150;
    }
    boss.items = ((((((((IT_SHOTGUN | IT_AXE) | IT_ROCKET_LAUNCHER) | IT_ARMOR3) | IT_SUPER_SHOTGUN) | IT_NAILGUN) | IT_GRENADE_LAUNCHER) | IT_LIGHTNING) | IT_SUPER_NAILGUN);
    boss.weapon = IT_ROCKET_LAUNCHER;// W_BestWeapon();

	boss.timetofight 	= FALSE;
	boss.next_team 		= world;
	boss.busy			= FALSE;
	boss.aborted 		= FALSE;
	ca_mvp_entity		= world;
};

// Announce when the upcoming round can decide the match early
// (a team is one win from clinching before the final round).
void () ca_announce_match_point =
{
	local entity e, leader = world;
	local float need, n = 0;

	if (boss.round >= boss.max_rounds)
		return;

	need = ceil(boss.max_rounds / 2);

	e = boss.next_team;
	while (e != world)
	{
		if (e.wins == (need - 1))
		{
			n = n + 1;
			if (leader == world)
				leader = e;
		}
		e = e.next_team;
	}

	if (n == 1)
		announce(sprintf("\x85\bMatch point\b for The %s!\x85", leader.netname));
	else if (n > 1)
		announce("\x85\bMatch point\b!\x85");
};

float () ca_is_one_on_one =
{
    local float teams_with_player = 0;
    local float players_total = 0;
    local entity e, p;

    e = boss.next_team;
    while (e != world)
    {
        local float team_has = 0;
        p = e.chain_gang;
        while (p != world)
        {
            if ( (p.style & CLANRING_CONNECTED)
              && !(p.style & CLANRING_OBSERVER)
              && (p.ca_player_flag == PF_READY || p.ca_player_flag == PF_PLAYING) )
            {
                players_total += 1;
                team_has += 1;
            }
            p = p.chain_gang;
        }
        if (team_has > 0)
            teams_with_player += 1;
        e = e.next_team;
    }

    return (teams_with_player == 2) && (players_total == 2);
};

string (string msg) ca_countdown_message =
{
    local entity myteam, e, p, oppteam;
    local string line;

    // Personalization requires a valid player context
    if (self == world)
        return msg;

    // Only show header in true 1v1
    if (!ca_is_one_on_one())
        return msg;

    myteam = self.next_team;
    if (myteam == world)
        return msg;

    // Find the other team's single active opponent
    oppteam = world;
    e = boss.next_team;
    while (e != world)
    {
        if (e != myteam)
        {
            p = e.chain_gang;
            while (p != world)
            {
                if ( (p.style & CLANRING_CONNECTED)
                  && !(p.style & CLANRING_OBSERVER)
                  && (p.ca_player_flag == PF_READY || p.ca_player_flag == PF_PLAYING) )
                {
                    oppteam = e;
                    break;
                }
                p = p.chain_gang;
            }
            if (oppteam != world)
                break;
        }
        e = e.next_team;
    }

    if (oppteam == world || oppteam.chain_gang == world)
        return msg;

    // Prepend opponent name above the countdown
    line = strcat(oppteam.chain_gang.netname, "\n\n");
    line = strcat(line, msg);
    return line;
};

void CA_CenterprintToAll (string msg)
{
    local entity pl, save;
    pl = nextent(world);
    while (pl != world)
    {
        if (pl.style & CLANRING_CONNECTED)
        {
            save = self;
            self = pl;
            msg_entity = pl;
            WriteByte  (MSG_ONE, SVC_CENTERPRINT);
            WriteString(MSG_ONE, ca_countdown_message(msg));
            self = save;
        }
        pl = nextent(pl);
    }
}

float (float teams) ca_balanced_autostart =
{
	local float first_team_size;

	if (teams != 2 || (clanring_playmode & CLANRING_WIPEOUT_MODE) ||
	    !cvar("cr_ca_balanced_autostart"))
		return FALSE;

	first_team_size = number_teammates(boss.next_team);
	return first_team_size >= 2 &&
	       first_team_size == number_teammates(boss.next_team.next_team);
};

void () arena_main_loop =
{
	if (clanring_state & CLANRING_MATCH_PAUSED)
	{
		if (!boss.unpausing && (time > boss.pauseblink))
		{
			WriteByte (MSG_ALL, SVC_CENTERPRINT);
			WriteString (MSG_ALL, "\n\X90PAUSED\X91\n");
			boss.pauseblink = time + 1.5;
		}
		return;
	}

	if ((boss.busy) || (gameover))
		return;

	if (boss.state == CA_MATCH_PLAYING)
	{
		if (number_teams () > 1)
		{
			local float round_is_over = FALSE;
			local float team_alive = 0;
			local float solo_return_pending = FALSE;
			local entity e;

			if (clanring_playmode & CLANRING_WIPEOUT_MODE)
			{
				e = boss.next_team;
				while (e != world)
				{
					if (wipeout_team_in_play(e))
					{
						team_alive += 1;
						if (e.teamalive == 0)
							solo_return_pending = TRUE;
					}
					else
						wipeout_clear_team_respawns(e);
					e = e.next_team;
				}

				// Let the free solo return complete before starting the wait,
				// even if every opposing team was wiped in the same frame.
				if ((team_alive < 2) && !solo_return_pending)
					round_is_over = TRUE;
			}
			else 
			{
				if (number_teams_alive () < 2)
					round_is_over = TRUE;
			}

			if (round_is_over)
			{
				if (boss.wait == 0)
				{
					boss.wait = (time + 4);//slight pause before end of round.
					if (clanring_playmode & CLANRING_WIPEOUT_MODE)
						boss.timetofight = FALSE;
					return;
				}

				if (time > boss.wait)
				{
					boss.wait = time + 99;//do round end and wait
					if (number_teams_alive () == 0)
					{
						boss.round = (boss.round - 1);// repeat round
						announce ("round is a \bdraw\b!");
						utils_make_scheduled_event(reset_round,0.5);//fixed v.0.94b
						return;
					}
					round_end();
				}
			}
		}
		else
		{
			gameover = TRUE;
			boss.aborted = TRUE;
			boss.state = CA_MATCH_OVER;
			arena_match_end ();
		}
	}
	else if ((boss.state == CA_MATCH_ROUNDSTART))
	{
		local string temp;

		motd_top5 = string_null;
		motd_top6 = string_null;

		if (number_teams () > 1)
		{
			boss.count = (boss.count) - 1;

			if (clanring_request.noise1 == "\bforce match start\b")	//cancel Vote to force
				Request_Poll_Cleanup();

			if (boss.count > 5)
			{
				if (boss.count == 9)
				{
					utils_do_item(SUB_Remove, "item_backpack");
					arena_ready_players ();
				}
				else if (boss.count == 8)
				{
					match_reset_map_entities ();
					respawn_teams ();
					//refresh_observers();//TODO: force observers into chasemode/eyecam+

					if (clanring_playmode & CLANRING_WIPEOUT_MODE)
						wipeout_init_teams();

					bprint ("\bround: [");
					if (boss.round <= boss.max_rounds)
					{
						temp = ftos (boss.round);
						bprint(temp);
						temp = ftos (boss.max_rounds);
						bprint3 (" \bof \b",temp,"\b]\n");
					}
					else
						bprint ("Overtime\b]\n");

					local string stmp;
					stmp = (report_winning_team());
					bprint2 (stmp, "\n");

					ca_announce_match_point();
				}
			}
			else
			{
				if (boss.count == 0)
				{
					// Clear any active vote as the match starts to prevent mid-start changes
					Request_Poll_Cleanup();
						clanring_play_compat_sound(world, CHAN_AUTO, "crx/fight.wav", "", 1, ATTN_NONE);
					CA_CenterprintToAll("\bFIGHT!");
					utils_do_arena_players(arena_fight_and_shoot);
					boss.timetofight = TRUE;
					boss.state = CA_MATCH_PLAYING;
					// Clear leave-me-alone flags for all players
					utils_do_players(match_clear_leavemealone);
					if (boss.round == 1)
						announce("The match has begun!");
				}

				if (boss.count == 1)
				{
					if (boss.round > 1) CA_CenterprintToAll("1");
						clanring_play_compat_sound(world, CHAN_AUTO, "crx/one.wav", "", 1, ATTN_NONE);
				}
				else if (boss.count == 2)
				{
					if (boss.round > 1) CA_CenterprintToAll("2");
						clanring_play_compat_sound(world, CHAN_AUTO, "crx/two.wav", "", 1, ATTN_NONE);
				}
				else if (boss.count == 3)
				{
					if (boss.round > 1) CA_CenterprintToAll("3");
						clanring_play_compat_sound(world, CHAN_AUTO, "crx/three.wav", "", 1, ATTN_NONE);
				}
				else if (boss.count == 5)
				{
					if (boss.round > 1) 
						announce("prepare to fight");					
					//sound(world, CHAN_ITEM, "crx/prepare.wav", 1, ATTN_NONE);
				}
			}
		}
		else
		{
			gameover = TRUE;
			boss.aborted = TRUE;
			boss.state = CA_MATCH_OVER;
			arena_match_end();
		}
	}
	else if ((boss.state == CA_MATCH_WAITING))
	{
		local float teams = number_teams();

		if (boss.forced)
		{
			boss.forced 	= FALSE;
			boss.timetofight 	= FALSE;
			boss.count	= 10;
			boss.wait 	= 0;
			boss.state 	= CA_MATCH_ROUNDSTART;

			//sound (world, CHAN_VOICE, "misc/talk.wav", 1, ATTN_NONE);
			sound (world, CHAN_AUTO, "items/protect2.wav", 1, ATTN_NONE);
			//announce("Match begins in \b10\b seconds.");
			utils_do_players(reset_frags);
		}
		else if (teams > 1 && (boss.allready || ca_balanced_autostart(teams)))
		{
			if (boss.wait == 0)
			{
				motd_top5 = string_null;
				motd_top6 = string_null;

				// No need to force match now.
				if (clanring_request.noise1 == "\bforce match start\b")
				Request_Poll_Cleanup();

				boss.wait = time + 5;
				sound (world, CHAN_VOICE, "misc/talk.wav", 1, ATTN_NONE);
				announce("Match begins in \b15\b seconds.");//boss.wait (5) + countdowntimer (10) = 15 seconds...
			}

			if (time >= boss.wait)
			{
				boss.timetofight	= FALSE;
				boss.count 	= 10;
				boss.wait 	= 0;
				sound (world, CHAN_VOICE, "misc/talk.wav", 1, ATTN_NONE);
				//sound (world, CHAN_AUTO, "items/protect2.wav", 1, ATTN_NONE);
				announce("Match begins in \b10\b seconds.");
				utils_do_players(reset_frags);
				Practice_Object_Remove();
				//TODO: needed?
				//utils_do_items(SUB_Remove);
				boss.state = CA_MATCH_ROUNDSTART;
				pqc_match_reset();
				find_pqc_teamscore_teams();
			}
		}
		else if (boss.wait)
		{
			announce ("\bResetting \brally\b timer.");
			sound (world, CHAN_VOICE, "doors/drclos4.wav", 1, ATTN_NONE);
			boss.wait = 0;
			if (teams >= 2)
				bprint("Use \bforce\b to start the match.\n");
		}
		boss.allready = TRUE;
	}
	else
	{
		if (boss.state == CA_MATCH_CLEANUP)
		{
			if (boss.wait == 0)
			{
				boss.wait = time + 3;
			}
			if (time > boss.wait)
			{
				boss.wait = 0;
				boss.state = CA_MATCH_WAITING;

				// NEW: After a match ends/aborts, clear CA join menu counts
				// so the team list shows zeros until someone actually joins.
				if (clanring_playmode & CLANRING_CA_MODE)
				{
					utils_do_players(motd_arena_start);
					utils_do_players(motd_playercount);
				}
			}
		}
	}
};
