//
// Motd.qc
//
// Message of the day code.  I created a whole new file so that it would
// be easier to beef up the motd.
//
// All code by J.P. Grossman unless otherwise commented.
//
float (entity team1) number_teammates;
entity (float whichteam) find_team_entity;

string motd_top1;
string motd_top2;
string motd_top3;
string motd_top4;
string motd_top5;
string motd_top6;
string motd_top7;

void ()motd_arena_start;

//
//  I N I T  W O R L D
//
//  Initialize the motd strings
//

void() motd_init_world =
{
	motd_top1   = "\n\n\n\n\x80\x81\x81\x81\x81\x81 \bCRMod\b \x19 \x81\x81\x81\x81\x81\x82\n\n\nClanRing Multiplayer Server\n\n\noriginal works by \nJ.P. Grossman & Dave 'Zoid' Kirsch";
	motd_top2   = "\n\n\n\x80\x81\x81\x81\x81\x81\x81\x81\x81\x81\x81\x82\n\n\n\n\n\n\n\n";
};

string() clanring_mode_name;

#define MOTD_LINE_WIDTH 38	// classic clients wrap centerprints at 40

//
//  W E L C O M E  T E X T
//
//  The join screen outside arena modes: what is being played, and the few
//  commands a new player needs. Lines are centered one by one, so the
//  command rows are padded to equal width to keep their columns straight.
//
string() motd_welcome_text =
{
	local float index;
	local string map, title, rows;

	map = clanring_current_mapname();
	index = found_in_warp_list(map);
	if (index)
		title = warpmap[index].title;
	else
		title = world.message;
	title = strtrim(substring(strtrim(title), 0, max(0, MOTD_LINE_WIDTH - 3 - strlen(map))));
	if (title != "")
		map = strcat(title, " (", map, ")");

	if (clanring_playmode & CLANRING_MATCH_MODE)
		rows = "\bred\b/\bblue\b  join a team      \n";
	else
		rows = "\bobserver\b  watch or play    \n";
	if (clanring_playmode & CLANRING_HH_MODE)
		rows = strcat(rows, "\bhhhelp\b    how to play      \n");
	rows = strcat(rows,
		"\bwarp\b      vote for a map   \n",
		"\byes\b/\bno\b    vote, or say it  \n",
		"\bcommands\b  more commands    \n");

	return strcat("\n\n\n\n\x80\x81\x81\x81\x81\x81 \bCRMod\b \x19 \x81\x81\x81\x81\x81\x82\n\n",
		clanring_mode_name(), "\n", map, "\n\n",
		strcat(rows, "\n\x80\x81\x81\x81\x81\x81\x81\x81\x81\x81\x81\x82\n\n\n\n"));
};

void() motd_think =
{	
	float bail = FALSE;

	if (self.count > 10)
		bail = TRUE;

	if (self.count == 0)
		self.owner.button0 = FALSE;

	if (clanring_state & CLANRING_MATCH_PAUSED)
		bail = TRUE;

	if ((self.count > 0) && (self.owner.button0 || self.owner.button2 || vlen(self.owner.movement))) //cancel after the first visible print
		bail = TRUE;
	
	if ((clanring_state & CLANRING_TIMER_STARTED) && !(clanring_state & CLANRING_MATCH_STARTED))
		bail = TRUE;

	if (intermission_running)
		bail = TRUE;

	if (mode_is_arena())
	{
		// Set up arena menu strings first
		local entity oldself = self;
		self = self.owner;  // Switch context to player for motd_arena_start
		motd_arena_start();
		self = oldself;     // Switch back to motd entity
		
		// Set the flag and bail - don't clear the flag for arena modes
		self.owner.style = self.owner.style | CLANRING_MOTD;
		remove(self);
		return;
	}

	if (bail)
	{
		if (clanring_playmode & CLANRING_MATCH_MODE)
		{
			centerprint (self.owner, "\btype \bred\b or \bblue\b in console to join");
		}

		self.owner.style = self.owner.style - (self.owner.style & CLANRING_MOTD);
		remove(self);
		return;
	}

	self.owner.style = self.owner.style | CLANRING_MOTD;
	centerprint(self.owner, motd_welcome_text());
	self.nextthink = time + 1;
	self.count = self.count + 1;
};

void(entity player) motd_cancel_for_client =
{
	local entity intro;

	if (player == world)
		return;

	player.style = player.style - (player.style & CLANRING_MOTD);

	intro = find(world, classname, "scheduled_event_entity");
	while (intro)
	{
		if ((intro.owner == player) && (intro.think == motd_think))
		{
			remove(intro);
			return;
		}

		intro = find(intro, classname, "scheduled_event_entity");
	}
};

//
//  C R E A T E
//
//  Create an entity to display the MOTD for 5 seconds (plus a bit).
//
void() motd_create =
{
	local entity intro;

	if (clanring_state & CLANRING_MATCH_PAUSED)
	return;

	intro = utils_make_scheduled_event(motd_think, 0.5);
	intro.count = 0;
	intro.cnt = 0;
	intro.lip = 0;
};

void ()motd_print =
{	
	// Allow AFK clients to still see arena join menus; otherwise suppress
	if ((self.style & CLANRING_AFK_CLIENT) && !(mode_is_arena()))
		return;//R00k v1.95 save some bandwidth...

	if ((!(self.style & CLANRING_CONNECTED)) || (clanring_state & CLANRING_MATCH_PAUSED))//this deters overflow buffer errors
		return;
		
	if (intermission_running)
		return;

	if ((!(self.oflags & OBSERVER_FLY))&&(!(self.oflags & OBSERVER_WALK)))
	{		
		if ((mode_is_arena()) == FALSE) //in arena modes keep the menu
			self.style = self.style - (self.style & CLANRING_MOTD);
		return;
	}

	if (self.ca_player_flag == PF_PLAYING) //R00k: 6/12/2017 9:50AM (airshot practice)
		return;

	if (mode_is_arena())
	{
		if (boss.state != CA_MATCH_WAITING) //R00k: drop the menu during the match
			return;

		string ts = "choose a team\n\n";
		
		if (self.next_team.team2)
		{
			switch (self.next_team.team2)
			{
				case TEAM_RED:
					ts = "you are on the \bred\b team\n\n";
					break;
				case COLOR_BLUE:
					ts = "you are on the \bblue\b team\n\n";
					break;
				case TEAM_GREEN:
					ts = "you are on the \bgreen\b team\n\n";
					break;
				case TEAM_YELLOW:
					ts = "you are on the \byellow\b team\n\n";
					break;
				case TEAM_SPECTATOR:
					ts = "choose a team\n\n";
					break;
			}
		}
	}
	else
	{
		centerprint(self, motd_welcome_text());
		return;
	}
	centerprint7 (self, motd_top1, motd_top2, motd_top3, motd_top4, motd_top5, motd_top6, motd_top7);
};

void () motd_playercount =
{
    local float n;
    local string s;
    local string temp;
    local entity e;

    temp = "\x13 blue   \[B\]\n\x14 red    \[R\]\n\x15 yellow \[Y\]\n\x16 green  \[G\]\n\npress \x17 to uncommit from team\n";

    e = find_team_entity(COLOR_BLUE);
    if (e != world)
    {
        n = number_teammates(e);
        s = ftos(n);
        temp = strreplace("B", s, temp);
    }
    else
    {
        temp = strreplace("B", "0", temp);
    }

    e = find_team_entity(COLOR_RED);
    if (e != world)
    {
        n = number_teammates(e);
        s = ftos(n);
        temp = strreplace("R", s, temp);
    }
    else
    {
        temp = strreplace("R", "0", temp);
    }

    e = find_team_entity(COLOR_YELLOW);
    if (e != world)
    {
        n = number_teammates(e);
        s = ftos(n);
        temp = strreplace("Y", s, temp);
    }
    else
    {
        temp = strreplace("Y", "0", temp);
    }

    e = find_team_entity(COLOR_GREEN);
    if (e != world)
    {
        n = number_teammates(e);
        s = ftos(n);
        temp = strreplace("G", s, temp);
    }
    else
    {
        temp = strreplace("G", "0", temp);
    }
 
    strunzone(motd_top4);
    motd_top4 = strzone(temp);
};

void ()motd_arena_start =
{
	// Allow AFK clients to still receive arena join menu setup
	if ((self.style & CLANRING_AFK_CLIENT) && !(mode_is_arena()))
		return;//R00k v1.95 save some bandwidth...
		
	if (self.style & CLANRING_MOTD || (!(self.style & CLANRING_CONNECTED)) || clanring_state & CLANRING_MATCH_PAUSED)
		return;	
	
	motd_top1 = "\x80\x81\x81\x81\x81\x81 ClanRing Mod \x81\x81\x81\x81\x81\x82\n";
	motd_top7 = "\n\n\n\n";

	// Prefer specific arena sub-modes over generic CA so the correct join menu shows
	if (clanring_playmode & CLANRING_DMM4_MODE)
	{
		// Clear any dynamic lines from other modes
		strunzone(motd_top5);
		strunzone(motd_top6);
		motd_top5 = string_null;
		motd_top6 = string_null;
		motd_top2 = "\n\x851v1 Duel\x85\n\n";
		motd_top3 = "\n1 to join\n\n";
		motd_top4 = "\n2 to leave\n\n";
	}
	else if (clanring_playmode & CLANRING_AIRSHOT_MODE)
	{
		motd_top2 = "\n\x85Airshot Mode\x85\n\n";
		motd_top3 = "You can only be damaged while in the air.\nThe higher off the ground, the more\ndamage you will take.\n";
		motd_top4 = "\n1 to join\n\n\n2 to leave\n\n";
		// Safely zone dynamic lines to avoid corruption from later temp-string use
		strunzone(motd_top5);
		strunzone(motd_top6);
		if (playerrecord[0].statvalue > 0)
			motd_top5 = strzone(sprintf("\nAir Gib Streak: %s %s", ftos(rint(playerrecord[0].statvalue)), playerrecord[0].player));
		else
			motd_top5 = string_null;
		
		if (playerrecord2[0].statvalue > 0)
			motd_top6 = strzone(sprintf("\nHighest Gib: %s %s", ftos(rint(playerrecord2[0].statvalue)), playerrecord2[0].player));
		else
			motd_top6 = string_null;
	}
	else if (clanring_playmode & CLANRING_RA_MODE)
	{
		// Clear any dynamic lines from other modes
		strunzone(motd_top5);
		strunzone(motd_top6);
		motd_top5 = string_null;
		motd_top6 = string_null;
		motd_top2 = "\n\x85Rocket Arena\x85\n\n";
		motd_top3 = "\n1 to join\n\n";
		motd_top4 = "\n2 to leave\n\n";
	}
	else if (clanring_playmode & CLANRING_CA_MODE)
	{
		if (clanring_playmode & CLANRING_WIPEOUT_MODE)
			motd_top2 = "\n\x85Clan Arena (Wipeout)\x85\n\n";
		else
			motd_top2 = "\n\x85Clan Arena\x85\n\n";
		motd_top3 = "\nchoose a team\n\n";
		motd_top4 = "\x13 blue   \n\x14 red    \n\x15 yellow \n\x16 green  \n\npress \x17 to uncommit from team\n";
		motd_playercount();
	}
	else
		return;

	self.style = self.style | CLANRING_MOTD;
};