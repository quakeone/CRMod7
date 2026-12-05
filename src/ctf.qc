float clanring_map_has_runes;
void() teamplay_show_score;
void() StartItem;
void() vote_impulse;
void() votables_disable_item;
void() hurt_touch;
void(entity client, float fragval) client_frag;
void () write_capture_stats;
void () write_capture_stats_match;
void (float t_statvalue, float t_teamcolor, string t_player) check_player_low_record;
void (float t_statvalue, float t_teamcolor, string t_player) check_player_low_record2;
void() match_bprint_score;
float(entity e) client_ping;
void() gsheets_read_capture_stats;
float() gsheets_configured;
float() gsheets_read_started_current_map;
float() gsheets_trial_records_ready_current_map;
float() gsheets_match_records_ready_current_map;

// Returns 1 if a top time-trial record exists for (current map, team).
// On success, sets tt_top_time (float seconds) and tt_top_player (string).
float(float team) ctf_trial_get_top_record;
float(float team) ctf_match_get_top_record;

// Returns 1 if a top time-trial record exists for (current map, team).
// If team <= 0, searches all teams (global top record).
// On success, sets tt_top_time (float seconds) and tt_top_player (string).
float(float team) ctf_trial_get_top_record =
{
	local float i, best_time, have_mem;
	local string best_player;

	// If Google Sheets is configured, only use records after Sheets finishes
	// loading for this map (never compare against local fallback first).
	if (gsheets_configured())
	{
		if (!gsheets_read_started_current_map())
		{
			gsheets_read_capture_stats();
			tt_top_time = 0;
			tt_top_player = "";
			return FALSE;
		}
		if (!gsheets_trial_records_ready_current_map())
		{
			tt_top_time = 0;
			tt_top_player = "";
			return FALSE;
		}
	}

	best_time = 999999;
	best_player = "";
	have_mem = FALSE;

	// Scan all loaded records; choose the minimum time.
	for (i = 0; i < PLAYER_RECORDS_MAX_COUNT; i = i + 1)
	{
		if (playerrecord[i].statvalue > 0 && (team <= 0 || playerrecord[i].teamcolor == team))
		{
			if (playerrecord[i].statvalue < best_time)
			{
				best_time = playerrecord[i].statvalue;
				best_player = playerrecord[i].player;
				have_mem = TRUE;
			}
		}
	}

	// Local disk fallback is only allowed when Google Sheets is not configured.
	if (!have_mem && !gsheets_configured())
	{
		local string filename = sprintf("%s_captimes.crx", mapname);
		local filestream f = fopen(sprintf("stats/%s", filename), FILE_READ);
		if (f < 0)
			f = fopen(sprintf("data/stats/%s", filename), FILE_READ);

		if (f >= 0)
		{
			local string line, player_name, meta_line, peek_line;
			local float team_color, time_value;

			peek_line = "";
			while (TRUE)
			{
				// A non-meta lookahead line is the next record's player line.
				if (peek_line != "")
				{
					line = peek_line;
					peek_line = "";
				}
				else
					line = fgets(f);
				if (!line) break;

				// Player line
				if (line == "" || substring(line,0,2) == "//") // skip blank/comment
					continue;

				player_name = strtrim(line);

				// Team and time lines
				line = fgets(f); if (!line) break;
				team_color = stof(line);

				line = fgets(f); if (!line) break;
				time_value = stof(line);

				// Optional meta line (consume if present)
				meta_line = fgets(f);
				if (meta_line)
				{
					local float argc = tokenize(meta_line);
					if (!(argc >= 2 && argv(0) == "#" && strtolower(argv(1)) == "meta"))
						peek_line = meta_line; // not meta: feed it back as the next record
				}

				if (time_value > 0 && time_value < best_time && (team <= 0 || team_color == team))
				{
					best_time = time_value;
					// Ensure a zoned copy since file scope ends after close.
					if (best_player != "") strunzone(best_player);
					best_player = strzone(player_name);
				}
			}
			fclose(f);
			if (best_time < 999999) have_mem = TRUE;
		}
	}

	if (have_mem)
	{
		tt_top_time = best_time;
		tt_top_player = best_player;
		return TRUE;
	}

	tt_top_time = 0;
	tt_top_player = "";
	return FALSE;
};

// Returns 1 if a top match capture record exists for (current map, team).
// If team <= 0, searches all teams (global top record).
// On success, sets tt_top_time (float seconds) and tt_top_player (string).
float(float team) ctf_match_get_top_record =
{
	local float i, best_time, have_mem;
	local string best_player;

	// If Google Sheets is configured, only use records after Sheets finishes
	// loading match records for this map (never compare against local fallback first).
	if (gsheets_configured())
	{
		if (!gsheets_read_started_current_map())
		{
			gsheets_read_capture_stats();
			tt_top_time = 0;
			tt_top_player = "";
			return FALSE;
		}
		if (!gsheets_match_records_ready_current_map())
		{
			tt_top_time = 0;
			tt_top_player = "";
			return FALSE;
		}
	}

	best_time = 999999;
	best_player = "";
	have_mem = FALSE;

	// Look at in-memory match records first (playerrecord2).
	for (i = 0; i < PLAYER_RECORDS_MAX_COUNT; i = i + 1)
	{
		if (playerrecord2[i].statvalue > 0 && (team <= 0 || playerrecord2[i].teamcolor == team))
		{
			if (playerrecord2[i].statvalue < best_time)
			{
				best_time = playerrecord2[i].statvalue;
				best_player = playerrecord2[i].player;
				have_mem = TRUE;
			}
		}
	}

	// Local disk fallback is only allowed when Google Sheets is not configured.
	if (!have_mem && !gsheets_configured())
	{
		local string filename = sprintf("%s_captimes_match.crx", mapname);
		local filestream f = fopen(sprintf("stats/%s", filename), FILE_READ);
		if (f < 0)
			f = fopen(sprintf("data/stats/%s", filename), FILE_READ);

		if (f >= 0)
		{
			local string line, player_name, meta_line, peek_line;
			local float team_color, time_value;

			peek_line = "";
			while (TRUE)
			{
				// A non-meta lookahead line is the next record's player line.
				if (peek_line != "")
				{
					line = peek_line;
					peek_line = "";
				}
				else
					line = fgets(f);
				if (!line) break;

				// Player line
				if (line == "" || substring(line,0,2) == "//") // skip blank/comment
					continue;

				player_name = strtrim(line);

				// Team and time lines
				line = fgets(f); if (!line) break;
				team_color = stof(line);

				line = fgets(f); if (!line) break;
				time_value = stof(line);

				// Optional meta line (consume if present)
				meta_line = fgets(f);
				if (meta_line)
				{
					local float argc = tokenize(meta_line);
					if (!(argc >= 2 && argv(0) == "#" && strtolower(argv(1)) == "meta"))
						peek_line = meta_line; // not meta: feed it back as the next record
				}

				if (time_value > 0 && time_value < best_time && (team <= 0 || team_color == team))
				{
					best_time = time_value;
					// Ensure a zoned copy since file scope ends after close.
					if (best_player != "") strunzone(best_player);
					best_player = strzone(player_name);
				}
			}
			fclose(f);
			if (best_time < 999999) have_mem = TRUE;
		}
	}

	if (have_mem)
	{
		tt_top_time = best_time;
		tt_top_player = best_player;
		return TRUE;
	}

	tt_top_time = 0;
	tt_top_player = "";
	return FALSE;
};

// Publish a flag's state ("at base", "dropped", "carried") to serverinfo.
void(entity flg, string status) ctf_set_flag_infokey =
{
	if (flg.team == RED)
		forceinfokey(world, "red flag", status);
	else
		forceinfokey(world, "blue flag", status);
};

void(entity flg) RegenFlag =
{
	if (flg == world) return;

	qper_flag_reset(flg);
	
	flg.movetype  	= MOVETYPE_TOSS;
	flg.solid     	= SOLID_TRIGGER;

	if (clanring_use_custom_ctf_flag_assets())
	{			
		flg.mins 	= '-16 -16 0';
		flg.maxs	= '16 16 74';		
	}
	else 
	{
		flg.effects = flg.effects - (flg.effects & EF_NOMODELFLAGS);
		flg.mins 	= '-16 -16 -24';
		flg.maxs	= '16 16 32';
	}		
		
	setorigin(flg, flg.oldorigin);			//original spawn position
	setsize (flg, flg.mins, flg.maxs);		//Hopefully this will reset the flag's bounding box after it got squished by bsp								
							
	sound(flg, CHAN_AUTO, "items/itembk2.wav", 1, ATTN_NORM);
	flg.angles    	= flg.mangle;
	flg.cnt       	= FLAG_AT_BASE; 

	ctf_set_flag_infokey(flg, "at base");

	if (flg.owner != world)
		flg.owner.items = flg.owner.items - (flg.owner.items & (IT_KEY1 | IT_KEY2));
		
	flg.owner     	= world;
	flg.nextthink 	= (time + sys_ticrate);
	flg.flags 	= FL_ITEM; 			// clear FL_ONGROUND and any other junk

//R00k: I swear I've heard the flag make an 'out of water' sound when it respawned...
	flg.watertype	= CONTENT_EMPTY;
	flg.waterlevel	= 0;
};

void(entity flg) TeamCaptureReturnFlag =
{
	RegenFlag (flg);
	// Remove ghost for this team if present (flag is back at base)
	if (flg.team == RED) CTF_RemoveGhostFlag(red_flag_ghost);
	else CTF_RemoveGhostFlag(blue_flag_ghost);

//	if (!(clanring_playmode & CLANRING_MATCH_MODE))	//  Only show newbie messages in newbie mode.
	{
		local entity p;
		p = find(world, classname, "player");

		while (p != world)
		{		
			if ((p.style & CLANRING_OBSERVER) && (flg.team == RED))
			{
				centerprint(p, "\bRED\b flag has been returned to base!\n");
			}
			else
			{			
				if ((p.style & CLANRING_OBSERVER) && (flg.team == BLUE))
				{
					centerprint(p, "\bBLUE\b flag has been returned to base!\n");
				}
				else
				{
					if (!(clanring_playmode & CLANRING_MATCH_MODE))	//  Only show newbie messages in newbie mode.
					{
						if (p.team != flg.team)
						{
							centerprint(p, "Enemy \bflag\b has been returned to base!");
						}
						else
						{
							if (p.team == flg.team)
							{
								centerprint (p, "Your \bflag\b has been returned to base!");	
							}
						}
					}
				}
			}
			p = find(p, classname, "player");
		}
	}
	sound (world, CHAN_AUTO, self.noise1, 1, ATTN_NONE);
};

void() TeamCaptureRegenFlags =
{
	local entity f;

	f = find(world, classname, "item_flag_team1");
	
	if (f != world)	
	{
		if (f.owner.classname == "player")		
			f.owner.items = f.owner.items - (f.owner.items & IT_KEY1);
		RegenFlag(f);
		CTF_RemoveGhostFlag(red_flag_ghost);
	}	
	
	f = find(world, classname, "item_flag_team2");	
	
	if (f != world)
	{
		if (f.owner.classname == "player")		
			f.owner.items = f.owner.items - (f.owner.items & IT_KEY2);
		RegenFlag(f);
		CTF_RemoveGhostFlag(blue_flag_ghost);
	}
};

void(entity flg) TeamDropFlag =
{
	local entity p;
	
	if (!flg.owner)
	{
		dprint("FLAG: drop - no owner?!?!\n");
		return;
	}

	p = flg.owner;
	
	if (p == world)
		return; //already done.
		
	if (p.team == RED)
	{
		announce2(p.netname," \xEC\xEF\xF3\xF4 the \xC2\xCC\xD5\xC5 flag!"); // blue
	}
	else
	{
		announce2(p.netname," \xEC\xEF\xF3\xF4 the \xD2\xC5\xC4 flag!"); // red
	}

	p.fctime += (time - p.flag_since);
	qper_flag_drop(flg, p);

//	if (clanring_playmode & CLANRING_MATCH_MODE)
	//	p.next_team.fctime += (time - p.flag_since);
	flg.owner      	= world;
	flg.origin     	= p.origin - '0 0 16';	
	flg.cnt        	= FLAG_DROPPED;
	flg.velocity_z 	= 300;
	flg.velocity_x 	= 0;
	flg.velocity_y 	= 0;
	flg.flags      	= FL_ITEM;
	flg.solid      	= SOLID_TRIGGER;
	flg.movetype   	= MOVETYPE_TOSS;

	ctf_set_flag_infokey(flg, "dropped");

	clanring_play_compat_sound(flg, CHAN_AUTO, "misc/basekey.wav", "misc/medkey.wav", 1, ATTN_NONE);
	
	if (!clanring_use_custom_ctf_flag_assets())
	{
		flg.angles = flg.angles + '0 0 180';
	}

	if (clanring_use_custom_ctf_flag_assets())
	setsize (flg, '-16 -16 0', '16 16 74');
	else
	setsize(flg, '-16 -16 -24', '16 16 32');

	// return it after so long
	flg.super_time = time + TEAM_CAPTURE_FLAG_RETURN_TIME;
};

void(entity player, float reset) TeamCaptureDropFlagOfPlayer =
{
	local entity e;

	if (player.classname != "player")
		return;//sanity check from lagouts
	
	e = find(world, classname, "item_flag_team1");	
	
	if ((e != world) && (e.owner != player))
	{	
		e = find(world, classname, "item_flag_team2");	
		if ((e != world) && (e.owner != player))
		{
			return;
		}	
	}	
	
	player.flag_carrier = FALSE;		
	player.items = player.items - (player.items & (IT_KEY1 | IT_KEY2));
	
	// Reset flag carry tracking when flag is dropped
	player.flag_carry_start = 0;

	if (reset) 
	{
		RegenFlag(e);
	}
	else
	{
		if (e != world)	
		{
			TeamDropFlag(e);
		}
	}
};

void() TeamCaptureFlagTouch =
{
	local entity p;
	local float compare, i=0, j=0, have_top, ping_ms;
	
	// CRX v2: Snapshot match timer BEFORE any other logic
	local float match_seconds_remaining;
	local string match_time_str;

	match_seconds_remaining = crx_get_match_secs_remaining();
	if (match_seconds_remaining >= 0)
		match_time_str = utils_format_time(match_seconds_remaining);
	else {
		match_time_str = "";
		match_seconds_remaining = -1;
	}

	if (clanring_state & CLANRING_MATCH_PAUSED)
		return;

	if (other.solid == SOLID_BSP)
	{
		if (self.cnt == FLAG_AT_BASE) 
		{
			setorigin(self, self.oldorigin);	// E1M3 squish BLUE flag bug fix!!
			if (clanring_use_custom_ctf_flag_assets())
			setsize (self, '-16 -16 0', '16 16 74');
			else
			setsize(self, '-16 -16 -24', '16 16 32');
		}
		return;
	}
		
	if (other.solid == SOLID_TRIGGER)
	{
		if (self.cnt == FLAG_DROPPED)
		{
			if (other.touch == hurt_touch)		// if flag lands on a trigger_hurt return it to base...
			{
				if (other.dmg > 10)
				{
					self.super_time = time - 30;	// just reset the respawn time and let						    		
				}					// the think routine control the return...
			}		
		}
	}

	if (ffa_start_lock_active())
		return;

	if (clanring_state & CLANRING_NULL_FLAG)
		return;
		
	if (other.classname != "player")
		return;

	if (other.health <= 0)
		return;

	if (other.style & CLANRING_OBSERVER)
		return;

	if (clanring_playmode & CLANRING_PRACTICE_MODE)
	{
		if ((other.ctf_practice_flag_msg_count < 3)
			&& ((other.ctf_practice_flag_last_touch < 0)
				|| (time - other.ctf_practice_flag_last_touch > 0.5)))
		{
			centerprint (other, "Flags are \binactive\b in practice mode.\n");
			other.ctf_practice_flag_msg_count += 1;
		}
		other.ctf_practice_flag_last_touch = time;
		return;
	}

	if ((other.team != RED) && (other.team != BLUE))
		return;

	//--------------------------------------------------	
	if (self.team == other.team)
	{
		if (self.cnt == FLAG_AT_BASE)
		{
			if (other.flag_carrier==TRUE)
			{				
				if (other.team == RED)
					announce2(other.netname," \xE3\xE1\xF0\xF4\xF5\xF2\xE5\xE4 the \xC2\xCC\xD5\xC5 \xC6\xCC\xC1\xC7!");
				else
					announce2(other.netname," \xE3\xE1\xF0\xF4\xF5\xF2\xE5\xE4 the \xD2\xC5\xC4 \xC6\xCC\xC1\xC7!");

				compare = (time - other.lefty);//stop the clock
				if (other.lefty > 0)
				{
					local float compare_ms, top_ms, diff_ms;
					compare_ms = floor(compare * 1000 + 0.5);

					// Unified TT/match capture time banner (mirrors time-trial output)
					bprint("\bcapture time ");
					bprint("[");
					utils_bprint_time_plain(compare_ms / 1000);  // White numbers for capture time
					bprint("]");
					// Include (+/- diff vs record) when we have a top time
					have_top = 0;
					if (clanring_playmode & CLANRING_MATCH_MODE)
					{
						if (clanring_state & CLANRING_MATCH_STARTED)
							have_top = ctf_match_get_top_record(0);
						else
							have_top = ctf_trial_get_top_record(0);
					}
					else
						have_top = ctf_trial_get_top_record(0);
					if (have_top)
					{
						top_ms = floor(tt_top_time * 1000 + 0.5);
						diff_ms = compare_ms - top_ms;
						bprint(" ");
						utils_bprint_signed_time_diff(diff_ms / 1000);  // Gold numbers for diff
						bprint(" vs record [");
						utils_bprint_time_plain(top_ms / 1000);  // White numbers for record
						bprint("] by ");
						bprint(tt_top_player);
					}
					bprint("\n");

					if (compare < other.captime) other.captime = compare;

					if (clanring_playmode & CLANRING_MATCH_MODE)
					{
						new_player_record = 0;
						if (!(clanring_state & CLANRING_MATCH_STARTED))
						{
							if (gsheets_trial_records_ready_current_map())
							{
								// --- CRX v2 metadata (trial run): date only ---
								if (crx_meta_date != "") strunzone(crx_meta_date);
								crx_meta_date = strzone(strftime(TRUE, "%Y-%m-%dT%H:%M:%S%z"));
								crx_meta_mt_remain = -1;
								if (crx_meta_mt_str != "") strunzone(crx_meta_mt_str);
								crx_meta_mt_str = "";
								crx_meta_ping = -1;
								if (other.ping_time > 0)
									crx_meta_ping = floor(other.ping_time + 0.5);
								else
								{
									ping_ms = client_ping(other);
									crx_meta_ping = (ping_ms > 0) ? floor(ping_ms + 0.5) : -1;
								}
								check_player_low_record(compare, other.team, other.netname);
								if (new_player_record > 0)
								{
									if (new_player_record == 1)
									{
											clanring_play_compat_sound(world, CHAN_AUTO, "crx/congrats.wav", "", 1, ATTN_NONE);
										if (clanring_new_record_player != "") strunzone(clanring_new_record_player);
										clanring_new_record_player = strzone(other.netname);
									}
									else if ((new_player_record == 2) || (new_player_record == 3))
											clanring_play_compat_sound(world, CHAN_AUTO, "crx/goodstat.wav", "", 1, ATTN_NONE);
									write_capture_stats();
									// Webhook: time trial record (top 3)
									if (new_player_record == 1)
									{
							local string msg_tt, team_s, server_host;
							local float sec_whole, ms, total_ms;
							local string tsec, tms, tshort;
							if (other.team == RED) team_s = "RED"; else if (other.team == BLUE) team_s = "BLUE"; else team_s = "?";
							total_ms = floor(compare * 1000 + 0.5);
							sec_whole = floor(total_ms / 1000);
							ms = total_ms - sec_whole * 1000;
							tsec = ftos(sec_whole);
							if (sec_whole < 10) tsec = strcat("0", tsec);
							tms = ftos(ms);
							if (ms < 10) tms = strcat("00", tms);
							else if (ms < 100) tms = strcat("0", tms);
							tshort = sprintf("%s.%s", tsec, tms);
										server_host = cvar_string("hostname");
										msg_tt = sprintf("New Time Trial #%g Record | %s, %s, %s, %s, %s",
											new_player_record,
											mapname,
											other.netname,
											tshort,
											team_s,
											server_host);
										webhook_post_deferred(webhook_captime_info, msg_tt);
									}
								}
							}
							//else sound(world,CHAN_AUTO,"crx/capreg.wav",1,ATTN_NONE);
						}
						else
						{
							if (clanring_maxsize > 1 && gsheets_match_records_ready_current_map())
							{
								// --- CRX v2 metadata (match): date + match time remaining ---
								// Use pre-captured timer values to avoid race conditions
								if (crx_meta_date != "") strunzone(crx_meta_date);
								crx_meta_date = strzone(strftime(TRUE, "%Y-%m-%dT%H:%M:%S%z"));
								crx_meta_mt_remain = match_seconds_remaining;
								if (crx_meta_mt_str != "") strunzone(crx_meta_mt_str);
								crx_meta_mt_str = strzone(match_time_str);
								crx_meta_ping = -1;
								if (other.ping_time > 0)
									crx_meta_ping = floor(other.ping_time + 0.5);
								else
								{
									ping_ms = client_ping(other);
									crx_meta_ping = (ping_ms > 0) ? floor(ping_ms + 0.5) : -1;
								}
								check_player_low_record2(compare, other.team, other.netname);
								if (new_player_record > 0)
								{
									new_player_record_match = new_player_record;
									write_capture_stats_match();
								}
							}
						}
					}
				}
				other.fctime += (time - other.flag_since);

				other.items = other.items - (other.items & (IT_KEY1 | IT_KEY2));
				last_flag_capture = time;
				last_capture_team = other.team;

				// no score/stats from prematch capture practice
				if (((clanring_playmode & CLANRING_MATCH_MODE) && (clanring_state & CLANRING_MATCH_STARTED))
					|| (clanring_playmode & CLANRING_NORMAL_MODE))
				{
					if (self.noise2 != "")
						sound (world, CHAN_AUTO, self.noise2, 1, ATTN_NONE);
					
					client_frag(other, TEAM_CAPTURE_CAPTURE_BONUS);//score for capture
					other.fcaptures = (other.fcaptures + 1);//fstats

					// Check if there was a recent strategic return by a teammate
					local entity returner;
					local float returned_at;
					if (other.team == RED)
					{
						returner = last_red_returner;
						returned_at = last_red_return_time;
					}
					else
					{
						returner = last_blue_returner;
						returned_at = last_blue_return_time;
					}

					if (returner && returner != other && (time - returned_at < 5)) // 5 second window
					{
						returner.strategic_returns = returner.strategic_returns + 1;
					}

					// R00k: update scores for console and infokeys
					if (clanring_playmode & CLANRING_MATCH_MODE)
						match_bprint_score();

					// Ok, let's do the player loop, hand out the bonuses
					p = find(world, classname, "player");
					while (p != world)
					{
						if (!(clanring_playmode & CLANRING_MATCH_MODE))
						{
							if ((p.style & CLANRING_OBSERVER) && (other.team == RED))
							{
								centerprint(p, "\bRED\b TEAM captured the blue flag!\n");
							}
							else
							{			
								if ((p.style & CLANRING_OBSERVER) && (other.team == BLUE))
								{
									centerprint(p, "\bBLUE\b TEAM captured the red flag!\n");
								}
							}
						}

						p.killed = FALSE;
						
						if (p.team == other.team)
						{
							if (!(clanring_playmode & CLANRING_MATCH_MODE))
								centerprint(p, "Your team captured the flag!\n");
							
							client_frag(p, TEAM_CAPTURE_TEAM_BONUS); //team score for capture
							
							if ((p.last_returned_flag + TEAM_CAPTURE_RETURN_FLAG_ASSIST_TIMEOUT) > time)
							{
								announce2(p.netname," gets an assist for returning the \xC6\xCC\xC1\xC7!");
								client_frag(p, TEAM_CAPTURE_RETURN_FLAG_ASSIST_BONUS);// awarded for returning a flag that causes a capture to happen almost immediately
								p.fcassists = (p.fcassists + 1);//fstat
								p.fcassists_return += 1;
							}
							
							if ((p.last_fragged_carrier + TEAM_CAPTURE_FRAG_CARRIER_ASSIST_TIMEOUT) > time)
							{								
								announce2(p.netname," gets an assist for fragging the \xC6\xCC\xC1\xC7 carrier!");
								client_frag(p, TEAM_CAPTURE_FRAG_CARRIER_ASSIST_BONUS);// award for fragging a flag carrier if a capture happens almost immediately
								p.fcassists = (p.fcassists + 1);//fstat
								p.fcassists_frag += 1;
							}
						}
						else
						{
							if (!(clanring_playmode & CLANRING_MATCH_MODE))
								centerprint(p, "Your flag was captured!\n");
							p.last_hurt_carrier = -5;
						}
						
						p = find(p, classname, "player");
					}
				}
				else if ((clanring_playmode & CLANRING_MATCH_MODE) && !(clanring_state & CLANRING_MATCH_STARTED))
				{
					other.leaderboardtime = time + 5;
				}

				other.flag_carrier = FALSE;// doesnt have a flag anymore.

				// Reset flag carry tracking when flag is captured
				other.flag_carry_start = 0;

				qper_flag_capture(other);
				TeamCaptureRegenFlags ();// respawn flags
				return;
			}
			return;
		}//end flag was at base

		//--begin flag laying on the field...
		if (other.team == RED)
			announce2(other.netname," \xF2\xE5\xF4\xF5\xF2\xEE\xE5\xE4 the \xD2\xC5\xC4 \xC6\xCC\xC1\xC7!");
		else
			announce2(other.netname," \xF2\xE5\xF4\xF5\xF2\xEE\xE5\xE4 the \xC2\xCC\xD5\xC5 \xC6\xCC\xC1\xC7!");

		if (!(clanring_playmode & CLANRING_MATCH_MODE) || (clanring_state & CLANRING_MATCH_STARTED))
		{
			client_frag(other, TEAM_CAPTURE_RECOVERY_BONUS);		
			other.freturns = (other.freturns + 1);//fstats		
			other.last_returned_flag = time;

			// Store who returned the flag for strategic return tracking
			if (other.team == RED)
			{
				last_red_returner = other;
				last_red_return_time = time;
			}
			else
			{
				last_blue_returner = other;
				last_blue_return_time = time;
			}

		}
		TeamCaptureReturnFlag (self);//send it back home
		return;
	}//end we touched our own flag

	//begin take flag thats not ours!
	if (self.team == RED)
	{
		announce2(other.netname," \xE7\xEF\xF4 the \xD2\xC5\xC4 \xC6\xCC\xC1\xC7!");
	}
	else
	{
		announce2(other.netname," \xE7\xEF\xF4 the \xC2\xCC\xD5\xC5 \xC6\xCC\xC1\xC7!");
	}
	//newbie message removed:
	//YOU GOT THE ENEMY FLAG
	//RETURN TO BASE
	//centerprint(other, "\xD9\xCF\xD5 \xC7\xCF\xD4 \xD4\xC8\xC5 \xC5\xCE\xC5\xCD\xD9 \xC6\xCC\xC1\xC7\n\n\xD2\xC5\xD4\xD5\xD2\xCE \xD4\xCF \xC2\xC1\xD3\xC5\n");
	if ((clanring_playmode & CLANRING_MATCH_MODE) && (!(clanring_state & CLANRING_MATCH_STARTED)))
	{
		centerprint(other, "\x8E\x8Ematch has not begun\x8E\x8E\n\x80\x81\bcapture time trials\b\x81\x82");
		// spawn ghost at the base the flag was taken from
		CTF_SpawnGhostFlag(self);
	}

	if ((!(clanring_playmode & CLANRING_MATCH_MODE)) || (clanring_state & CLANRING_MATCH_STARTED))
	{
		sound (world, CHAN_AUTO, self.noise, 1, ATTN_NONE);
		other.fpickups	= (other.fpickups + 1);//fstat
	}

	// Start tracking flag carry time for non-camping measurement
	other.flag_carry_start = time;
	other.last_carry_pos = other.origin;
	other.last_pos_check = time;

	other.flag_carrier	= TRUE;
	other.items        	= (other.items | self.items);
	other.flag_since   	= time;
	
	qper_flag_pickup(self, other, (self.cnt == FLAG_AT_BASE));

	//pickup time only when taken from base
	if (self.cnt == FLAG_AT_BASE)
	{
		other.lefty = time;//captime
	}
	else
	{
		other.lefty = 0;
	}

	self.cnt		= FLAG_CARRIED;
	self.movetype	= MOVETYPE_NOCLIP;
	self.solid		= SOLID_NOT;
	self.owner		= other;
	self.effects |= EF_NOMODELFLAGS;
	self.nextthink	= time + sys_ticrate;

	ctf_set_flag_infokey(self, "carried");


	if (!(clanring_playmode & CLANRING_MATCH_MODE))
	{
		p = find(world, classname, "player");
	
		while (p != world)
		{
			if (p != other)
			{
				if (p.style & CLANRING_OBSERVER)
				{
					if (self.team == RED)
					{
						centerprint (p, "\xD2\xC5\xC4 flag has been taken");
					}
					else
					{
						if (self.team == BLUE)
						{
							centerprint (p, "\xC2\xCC\xD5\xC5 flag has been taken");
						}
					}
				}
				else
				{
					if (p.team != other.team)
					{
						centerprint (p, "Your \xC6\xCC\xC1\xC7 has been taken!");
					}
					else
					{
						centerprint (p, "Your team has the enemy \xC6\xCC\xC1\xC7!");
					}
				}
			}
			p = find(p, classname, "player");
		}
	}
};

void() flag_check_size =
{
	if ((self.maxs_x < 16) || (self.maxs_y < 16))
	{
		if (clanring_use_custom_ctf_flag_assets())
		{			
			self.mins 	= '-16 -16 0';
			self.maxs	= '16 16 74';		
		}
		else 
		{
			self.mins 	= '-16 -16 -24';
			self.maxs	= '16 16 32';
		}		
		
		setsize (self, self.mins, self.maxs);		//Hopefully this will reset flag's bounding box after it got squished by bsp
		
		//Fell off the map return now!
		TeamCaptureReturnFlag (self);
	}	
};

void() TeamCaptureFlagThink =
{
	local entity e;
	local vector v;
	local float f;

	if (clanring_playmode & CLANRING_PRACTICE_MODE)
		return;

	if (clanring_state & CLANRING_MATCH_PAUSED)
		return;		

	if (self.cnt == FLAG_AT_BASE)
	{			
		self.solid = SOLID_TRIGGER;//just to make sure		
		self.nextthink = time + 0.2;
		return;
	}	

	self.nextthink = (time + sys_ticrate);
	
	if (self.cnt == FLAG_DROPPED)
	{
		flag_check_size ();			
//		if (!(clanring_state & CLANRING_MATCH_PAUSED))//3.19k
		{
			if ((time - self.super_time) > 30)
				TeamCaptureReturnFlag (self);
			return;
		}
	}

	if (self.cnt != FLAG_CARRIED)
		objerror ("Flag in invalid state\n");
	
	e = self.owner;
	
	if (e.deadflag)
	{
		TeamDropFlag (self);
		return;
	}	
	
	makevectors (e.angles);
	v = v_forward;
	v_z = (-1 * v_z);
	f = 14;
	
	if (self.owner.frame >= 29 && self.owner.frame <= 40) 
	{
		if (self.owner.frame >= 29 && self.owner.frame <= 34)  //axpain
		{
			if 		(self.owner.frame == 29) f = f + 2; 			
			else if (self.owner.frame == 30) f = f + 8;				 
			else if (self.owner.frame == 31) f = f + 12;				 
			else if (self.owner.frame == 32) f = f + 11;
			else if (self.owner.frame == 33) f = f + 10;
			else if (self.owner.frame == 34) f = f + 4;
		} 
		else 
		if (self.owner.frame >= 35 && self.owner.frame <= 40) // pain
		{ 
			if		(self.owner.frame == 35) f = f + 2; 
			else if (self.owner.frame == 36) f = f + 10;
			else if (self.owner.frame == 37) f = f + 10;
			else if (self.owner.frame == 38) f = f + 8;
			else if (self.owner.frame == 39) f = f + 4;
			else if (self.owner.frame == 40) f = f + 2;
		}
	}	 
	else 	
	if (self.owner.frame >= 103 && self.owner.frame <= 118) 
	{
		if      (self.owner.frame >= 103 && self.owner.frame <= 104) f = f + 6;  //nailattack
		else if (self.owner.frame >= 105 && self.owner.frame <= 106) f = f + 6;  //light 
		else if (self.owner.frame >= 107 && self.owner.frame <= 112) f = f + 7;  //rocketattack
		else if (self.owner.frame >= 112 && self.owner.frame <= 118) f = f + 7;  //shotattack
	}
	
	self.angles = e.angles;
	
	self.angles = e.angles + '0 0 -45';
	self.origin = e.origin + '0 0 -16' - f*v + v_right * 22;
	
	if ((self.maxs_x < 16) || (self.maxs_y < 16))
	{
		if (self.mdl == "progs/flag.mdl")		
		{			
			setsize (self, '-16 -16 0', '16 16 74');
		}
		else 
		{
			setsize(self, '-16 -16 -24', '16 16 32');
		}		
	}
	setorigin(self, self.origin);	//required
	self.nextthink = (time + sys_ticrate);
};

// *Capture The Flag - Status report by Wonko
// modified
void() TeamFlagStatusReport =
{
	local entity flag1, flag2, p;

	flag1 = ctf_get_flag_team1();
	flag2 = ctf_get_flag_team2();
	
	if ((self.team != RED) && (!(self.style & CLANRING_OBSERVER)))
	{
        p = flag1;
		flag1 = flag2;
		flag2 = p;
	}
	
	if ((flag1 == world) && (flag2 == world))
	{
		sprint(self, "Flags are missing\n");
		return;
	}
	
	if ((flag1 != world) && (flag1.cnt == FLAG_CARRIED))
	{                		
		if (flag1.team == BLUE)
		{
			sprint(self,"\x90blue flag\x91 \b: carried by ");		                             
		}
		else
		{
			sprint(self,"\x90red flag\x91  \b: carried by ");
		}                 
		sprint2(self, flag1.owner.netname,"\n");	
	}
	else
	{
		if (flag1.team == BLUE)
		{
			sprint(self,"\x90blue flag\x91 \b:");
		}                 
		else
		{
			sprint(self,"\x90red flag\x91  \b:");
		} 		     
		
		if (flag1 == world)
		{
			sprint(self, " missing\n");
		}
		else
		{
			if (flag1.cnt == FLAG_AT_BASE)
			{
				sprint(self, " at base\n");
			}
			else
			{
				if (flag1.cnt == FLAG_DROPPED)
				{
					sprint(self, " on the field\n");
				}
				else
				{				
					sprint(self, " lost\n");				
				}
			}
		}
	}
	//--------------------------------------------------------
	if ((flag2 != world) && (flag2.cnt == FLAG_CARRIED))
	{                			
		if (flag2.team == BLUE)
		{
			sprint(self," blue flag  \b: carried by ");
		}                 
		else
		{
			sprint(self," red flag   \b: carried by ");
		}                 
	   sprint2(self, flag2.owner.netname,"\n");	
	}
	else
	{
		if (flag2.team == BLUE)
		{
			sprint(self," blue flag  \b:");
		}
		else
		{
			sprint(self," red flag   \b:");
		} 		     
		
		if (flag2 == world)
		{
			sprint(self, " missing\n");
		}
		else
		if (flag2.cnt == 0)
		{
			sprint(self, " at base\n");
		}
		else
		{
			if (flag2.cnt == FLAG_DROPPED)
			{
				sprint(self, " on field\n");
			}
			else
			{
				sprint(self, " lost\n");

			}
		}
	}
	if (!(clanring_playmode & CLANRING_MATCH_MODE))
	{
		teamplay_show_score();
	}
};

void() place_flag =
{
	self.mdl       = self.model;
	self.flags     = FL_ITEM;
	self.solid     = SOLID_TRIGGER;
	self.movetype  = MOVETYPE_TOSS;
	self.velocity  = VEC_ORIGIN;	
	self.effects   = self.effects | EF_DIMLIGHT;		
	self.origin_z  = self.origin_z + 6;
	self.think     = TeamCaptureFlagThink;
	self.touch     = TeamCaptureFlagTouch;
	self.nextthink = time + (sys_ticrate);
	self.cnt       = FLAG_AT_BASE;
	self.mangle    = self.angles;	

	self.watertype	= CONTENT_EMPTY;
	self.waterlevel	= 0;

	if (!droptofloor())
	{
		dprint ("Flag fell out of level at ");
		dprint (vtos (self.origin));
		dprint ("\n");
		remove(self);
		return;
	}	

	ctf_set_flag_infokey(self, "at base");

	self.oldorigin = self.origin;//base position
};

void() item_flag_team1 =
{
	if (!(clanring_playmode & CLANRING_CAPTURE_THE_FLAG))
	{
		remove(self);
		return;
	}

	self.team      = 5;	
	self.items     = IT_KEY2;	
	self.owner     = world;		
	self.effects   = self.effects | EF_RED;

	ctf_set_flag_infokey(self, "at base");
	
	if (clanring_use_custom_ctf_flag_assets())
	{
		self.skin      	= 0;				
		precache_model 	("progs/flag.mdl");		
		setmodel (self, "progs/flag.mdl");
		self.mdl       	= "progs/flag.mdl";			
		precache_sound 	("misc/flagtk.wav");			// flag taken
		precache_sound 	("misc/flagcap.wav");			// flag capture
		precache_sound 	("doors/runetry.wav");
		self.noise     	= "misc/flagtk.wav";
		self.noise1    	= "doors/runetry.wav";
		self.noise2    	= "misc/flagcap.wav";//added noise2
		//self.noise3
		self.mins 	= '-16 -16 0';
		self.maxs	= '16 16 74';
		setsize (self, self.mins, self.maxs);	
	}
	else
	{
		self.origin_z  = self.origin_z + 24;// dont let it spawn in map
		precache_model ("progs/w_g_key.mdl");
		setmodel       (self, "progs/w_g_key.mdl");
		self.mdl       = "progs/w_g_key.mdl";	
		self.skin      = 0;					
		precache_sound ("misc/medkey.wav");
		precache_sound ("doors/meduse.wav");
		precache_sound ("doors/runetry.wav");
		self.noise     = "shambler/ssight.wav";//take
		self.noise1    = "doors/runetry.wav";//return				
		self.noise2    = clanring_compat_sound_path("boss2/pop2.wav", "");//cap//added noise2
		//self.noise3
		self.mins 	= '-16 -16 -24';
		self.maxs	= '16 16 32';
		setsize (self, self.mins, self.maxs);		
	}
	self.classname = "item_flag_team1";		
	self.think     = place_flag;
	self.nextthink = (time + 0.2);	
};

void() item_flag_team2 =
{
	if (!(clanring_playmode & CLANRING_CAPTURE_THE_FLAG))
	{
		remove(self);
		return;
	}
		
	self.team      = 14;	
	self.items     = IT_KEY1;	
    self.owner     = world;	        
	self.effects   = self.effects | EF_BLUE;

	ctf_set_flag_infokey(self, "at base");
	
	if (clanring_use_custom_ctf_flag_assets())
	{		
		precache_model ("progs/flag.mdl");
		setmodel (self, "progs/flag.mdl");
		self.mdl       = "progs/flag.mdl";
		self.skin      = 1;					
		precache_sound ("misc/flagtk.wav");			// flag taken
		precache_sound ("misc/flagcap.wav");			// flag capture
		precache_sound ("doors/runetry.wav");
		self.noise     = "misc/flagtk.wav";
		self.noise1    = "doors/runetry.wav";
		self.noise2    = "misc/flagcap.wav";//added noise2
		//self.noise3
		//setsize (self, '-16 -16 0', '16 16 74');       		
		self.mins 	= '-16 -16 0';
		self.maxs	= '16 16 74';
		setsize (self, self.mins, self.maxs);	
	}
	else
	{		
		self.origin_z = self.origin_z + 24;
		precache_model ("progs/w_s_key.mdl");
		setmodel (self, "progs/w_s_key.mdl");
		self.mdl       = "progs/w_s_key.mdl";	
		self.skin      = 0;					
		precache_sound ("misc/medkey.wav");
		precache_sound ("doors/meduse.wav");
		precache_sound ("doors/runetry.wav");
		//self.noise     = "misc/medkey.wav";//take
		self.noise     = "shambler/ssight.wav";//take
		self.noise1    = "doors/runetry.wav";//return				
		self.noise2    = clanring_compat_sound_path("boss2/pop2.wav", "");//cap//added noise2
		//self.noise3
		//setsize(self, '-16 -16 -24', '16 16 32');
		self.mins 	= '-16 -16 -24';
		self.maxs	= '16 16 32';
		setsize (self, self.mins, self.maxs);		
	}	
	self.classname = "item_flag_team2";
	self.think     = place_flag;
	self.nextthink = (time + 0.2);	
};

void() func_clanring_wall =
{
	self.angles   = '0 0 0';
	self.movetype = MOVETYPE_PUSH;
	self.solid    = SOLID_BSP;
	setmodel (self, self.model);
};

//--Runes Code Based from ZOID's 3WAVE CTF
//------------------------------------------

void(float flag) Do_DropRune;
//https://github.com/quakeone/CRx/pull/85 
void() item_rune_res =
{
	self.player_flag = ITEM_RUNE1_FLAG;
	clanring_map_has_runes = TRUE;
}

void() item_rune_str =
{
	self.player_flag = ITEM_RUNE2_FLAG;
	clanring_map_has_runes = TRUE;
}

void() item_rune_hst =
{
	self.player_flag = ITEM_RUNE3_FLAG;
	clanring_map_has_runes = TRUE;
}

void() item_rune_rgn =
{
	self.player_flag = ITEM_RUNE4_FLAG;
	clanring_map_has_runes = TRUE;	//This flag is set FALSE by default to spawn dynamic runes if the map does not have spawnpoints already defined.
}

entity () SelectRuneSpawnPoint =
{
	runespawn = find(runespawn, classname, "info_player_deathmatch");
	if (runespawn == world)
	{
		runespawn = find(runespawn, classname, "info_player_deathmatch");
	}
	if (runespawn == world)
	{
		error ("no info_player_deathmatch to spawn rune");
	}
	return (runespawn);
};

void() RuneTouch =
{
	if ((clanring_playmode & CLANRING_MATCH_MODE) && !(clanring_state & CLANRING_MATCH_STARTED))
	{
		return;
	}

	if (ffa_start_lock_active())
		return;

	if (other.classname != "player") return;

	if (other.health <= 0) return;

	if (self.style & CLANRING_OBSERVER)  return;

	if ((other == self.owner) && (self.nextthink > time + 119))
		return;

	if (other.classname == "trigger_hurt")
	{
		self.nextthink = time;	// just reset the respawn time and let the think function control the return...
		return;
	}

	if (other.player_flag & ITEM_RUNE_MASK)
	{
		centerprint(other, "You already have a rune.\n");
		return;
	}

	qper_sample(other);
	other.player_flag = (other.player_flag | self.player_flag);
	other.stats_item_runes +=1;
	
	if (other.player_flag & ITEM_RUNE1_FLAG)//Rune 1 - Earth Magic(resistance)
	{
		other.items2 = (other.items2 | IT2_SIGIL1);
		sprint(other,"you got the rune of \xC5\xE1\xF2\xF4\xE8 \xCD\xE1\xE7\xE9\xE3!    \b[resistance]\n");
	}
	else
	{
		if (other.player_flag & ITEM_RUNE2_FLAG)//Rune 2 - Black Magic(strength)
		{
			other.items2 = (other.items2 | IT2_SIGIL2);			
			sprint(other,"you got the rune of \xC2\xEC\xE1\xE3\xEB \xCD\xE1\xE7\xE9\xE3!    \b[strength]\n");			
		}
		else
		{
			if (other.player_flag & ITEM_RUNE3_FLAG)
			{
				other.items2 = (other.items2 | IT2_SIGIL3);
				sprint(other,"you got the rune of \xC8\xE5\xEC\xEC \xCD\xE1\xE7\xE9\xE3!    \b[haste]\n");//Rune 3 - Hell Magic(haste)				
			}
			else
			{
				if (other.player_flag & ITEM_RUNE4_FLAG)//Rune 4 - Elder Magic(regeneration)
				{
					other.items2 = (other.items2 | IT2_SIGIL4);					
					sprint(other,"you got the rune of \xC5\xEC\xE4\xE5\xF2 \xCD\xE1\xE7\xE9\xE3!    \b[regeneration]\n");					
					other.max_health = 150;
				}
			}
		}
	}
	clanring_play_compat_sound(other, CHAN_ITEM, "misc/runekey.wav", "misc/medkey.wav", 1, ATTN_NORM);
	remove(self);
};

void() RuneRespawn =
{
	local entity oself;

	oself = self;
	self = SelectRuneSpawnPoint ();
	Do_DropRune (oself.player_flag);
	remove(oself);
};

void(float flag) Do_DropRune =
{
	local entity item;

	if (clanring_sv_pak0_only)
		return;

	item = spawn();
	item.owner = item;
	item.origin = (self.origin - '0 0 24');	
	item.player_flag = flag;
	if (clanring_map_has_runes == FALSE)
	{
		item.velocity_z = 400;
		item.velocity_x = (-500 + (random () * 1000));
		item.velocity_y = (-500 + (random () * 1000));
	}
	item.flags = FL_ITEM;
	item.solid = SOLID_TRIGGER;
	item.movetype = MOVETYPE_TOSS;

	if (flag & ITEM_RUNE1_FLAG)
	{
		setmodel (item, "progs/end1.mdl");
	}
	else
	{
		if (flag & ITEM_RUNE2_FLAG)
		{
			setmodel (item, "progs/end2.mdl");
		}
		else
		{
			if (flag & ITEM_RUNE3_FLAG)
			{
				setmodel (item, "progs/end3.mdl");
			}
			else
			{
				if (flag & ITEM_RUNE4_FLAG)
				{
					setmodel (item, "progs/end4.mdl");
				}
			}
		}
	}
	setsize (item, '-16 -16 0', '16 16 56');
	item.touch = RuneTouch;
	item.nextthink = (time + 120);
	item.think = RuneRespawn;
	item.classname = "item_rune";
};
//void() RuneRotHealthThink;

void() DropRune =
{
    qper_sample(self);
//	local entity e;

	if (clanring_sv_pak0_only)
	{
		clanring_clear_player_runes();
		return;
	}

	if (self.player_flag & ITEM_RUNE1_FLAG)
	{
		self.items2 = self.items2 - (self.items2 & IT2_SIGIL1);
		Do_DropRune (ITEM_RUNE1_FLAG);
	}
	else
	if (self.player_flag & ITEM_RUNE2_FLAG)
	{
		self.items2 = self.items2 - (self.items2 & IT2_SIGIL2);
		Do_DropRune (ITEM_RUNE2_FLAG);
	}
	else
	if (self.player_flag & ITEM_RUNE3_FLAG)
	{
		self.items2 = self.items2 - (self.items2 & IT2_SIGIL3);
		Do_DropRune (ITEM_RUNE3_FLAG);
	}
	else
	if (self.player_flag & ITEM_RUNE4_FLAG)
	{		
		self.items2 = self.items2 - (self.items2 & IT2_SIGIL4);
		self.regen_time = 0;
		Do_DropRune (ITEM_RUNE4_FLAG);
		/*
		if (!(self.style & CLANRING_OBSERVER))
		{
			e = spawn();
			e.nextthink = time + 5;
			e.think = RuneRotHealthThink;
			e.owner = self;
		}*/
	}
	self.player_flag = (self.player_flag - (self.player_flag & ITEM_RUNE_MASK));
};

void() SpawnRunes =
{
	local entity oself;
	local float i;

	oself = self;
	if (clanring_sv_pak0_only)
	{
		remove(oself);
		return;
	}
	if (clanring_map_has_runes == FALSE)
	{
		i = (random() * 10);
		while (i > 0)
		{
			self = SelectRuneSpawnPoint ();
			i = i - 1;
		}
		self = SelectRuneSpawnPoint ();
		Do_DropRune (ITEM_RUNE1_FLAG);
		self = SelectRuneSpawnPoint ();
		Do_DropRune (ITEM_RUNE2_FLAG);
		self = SelectRuneSpawnPoint ();
		Do_DropRune (ITEM_RUNE3_FLAG);
		self = SelectRuneSpawnPoint ();
		Do_DropRune (ITEM_RUNE4_FLAG);
	}
	else
	{
		self = find(world,classname,"item_rune_res");
		Do_DropRune (ITEM_RUNE1_FLAG);
		self = find(world,classname,"item_rune_str");
		Do_DropRune (ITEM_RUNE2_FLAG);
		self = find(world,classname,"item_rune_hst");
		Do_DropRune (ITEM_RUNE3_FLAG);
		self = find(world,classname,"item_rune_rgn");
		Do_DropRune (ITEM_RUNE4_FLAG);
	}
	remove(oself);
};

void() StartRuneSpawn =
{
	local entity rspawn;

	rspawn = spawn();
	rspawn.nextthink = time + 0.1;
	rspawn.think = SpawnRunes;
};

void()StartRuneSpawnStart =
{
	if (clanring_sv_pak0_only || !(clanring_playmode & CLANRING_RUNES))
	{
		remove(self);
		return;
	}
	utils_do_item(votables_disable_item, "item_rune");//?
	StartRuneSpawn ();
	remove(self);
};

/*
void() RuneRotHealthThink =
{
	other = self.owner;

	if ((((other.health <= 100) || (other.player_flag & ITEM_RUNE4_FLAG)) || (other.items & IT_SUPERHEALTH)))
	{
		remove(self);
		return;
	}

	other.health = (other.health - 1);
	self.think = RuneRotHealthThink;
	self.nextthink = (time + 1);
};
*/
void() TossRune =
{
    qper_sample(self);
	local entity item;
//	local entity e;

	if (clanring_sv_pak0_only)
		return;

	if (self.style & CLANRING_OBSERVER)
		return;

	if (!(clanring_playmode & CLANRING_RUNETOSS))
		return;
		
	if ((self.player_flag & ITEM_RUNE_MASK) == FALSE)
		return;

	item = spawn();
	item.owner = self;
	makevectors (self.v_angle);
	setorigin(item, (self.origin + '0 0 20'));
	item.velocity = aim (self, 1000);
	item.velocity = (item.velocity * 600);
	item.flags = FL_ITEM;
	item.solid = SOLID_TRIGGER;
	item.movetype = MOVETYPE_BOUNCE;
	
	if (self.player_flag & ITEM_RUNE1_FLAG)
	{
		item.player_flag = ITEM_RUNE1_FLAG;
		setmodel (item, "progs/end1.mdl");
		self.items2 = self.items2 - (self.items2 & IT2_SIGIL1);
	}
	else
	{
		if (self.player_flag & ITEM_RUNE2_FLAG)
		{
			self.items2 = self.items2 - (self.items2 & IT2_SIGIL2);
			item.player_flag = ITEM_RUNE2_FLAG;
			setmodel (item, "progs/end2.mdl");
		}
		else
		{
			if (self.player_flag & ITEM_RUNE3_FLAG)
			{
				item.player_flag = ITEM_RUNE3_FLAG;
				setmodel (item, "progs/end3.mdl");
				self.items2 = self.items2 - (self.items2 & IT2_SIGIL3);				
			}
			else
			{
				if (self.player_flag & ITEM_RUNE4_FLAG)
				{
					item.player_flag = ITEM_RUNE4_FLAG;
					setmodel (item, "progs/end4.mdl");
					self.items2 = self.items2 - (self.items2 & IT2_SIGIL4);
					self.max_health = 100;//R00k v3.3
				}
			}
		}
	}
	setsize (item, '-16 -16 0', '16 16 56');
	item.touch = RuneTouch;
	item.nextthink = (time + 120);
	item.think = RuneRespawn;
	self.player_flag = (self.player_flag - (self.player_flag & ITEM_RUNE_MASK));
	item.classname = "item_rune";
};

void(entity baseflag) CTF_SpawnGhostFlag =
{
	local entity g;
	// avoid duplicates
	if (baseflag.team == RED)
	{
		if (red_flag_ghost) return;
	}
	else
	{
		if (blue_flag_ghost) return;
	}
	g = spawn();
	g.classname = "ghost_flag";
	g.team = baseflag.team;
	setmodel(g, baseflag.mdl);
	// Match the base flag's skin (red/blue) and copy tint bits without hiding the model
	g.skin = baseflag.skin;
	g.effects = (g.effects - (g.effects & EF_NOMODELFLAGS));
	// Preserve red/blue tint if the model uses EF_* coloring
	if (baseflag.effects & EF_RED)
		g.effects = (g.effects | EF_RED);
	if (baseflag.effects & EF_BLUE)
		g.effects = (g.effects | EF_BLUE);
	g.solid = SOLID_TRIGGER;
	g.movetype = MOVETYPE_NONE;
	g.alpha = 0.5;
	setsize(g, baseflag.mins, baseflag.maxs);
	setorigin(g, baseflag.oldorigin);
	g.touch = CTF_GhostFlagTouch;
	if (baseflag.team == RED)
		red_flag_ghost = g;
	else
		blue_flag_ghost = g;
};

void(entity ghost) CTF_RemoveGhostFlag =
{
	if (!ghost) return;
	if (ghost == red_flag_ghost) red_flag_ghost = world;
	if (ghost == blue_flag_ghost) blue_flag_ghost = world;
	remove(ghost);
};

void() CTF_GhostFlagTouch =
{
	// Prewar only, match mode only
	if (!((clanring_playmode & CLANRING_MATCH_MODE) && !(clanring_state & CLANRING_MATCH_STARTED)))
		return;
	if (other.classname != "player") return;
	if (other.health <= 0) return;
	if (other.style & CLANRING_OBSERVER) return;
	// Only count if touching own base ghost and carrying enemy flag
	if (self.team != other.team) return;
	if ((other.items & IT_KEY1) || (other.items & IT_KEY2))
	{
		// finish time trial as if flag was at base
		local float compare;
		// best record for this map/team (if available)
		local float have_top;

		if (other.lefty > 0)
		{
			local float compare_ms, top_ms, diff_ms;
			compare = (time - other.lefty);
			compare_ms = floor(compare * 1000 + 0.5);

			// Lookup #1 TT record BEFORE we update records
			have_top = ctf_trial_get_top_record(0);

			// New display: capture time [MM:SS.MMM] (+/-DD:dd.ddd vs record MM:SS.MMM by NAME)
			bprint("\bcapture time ");
			bprint("[");
			utils_bprint_time_plain(compare_ms / 1000);  // White numbers for capture time
			bprint("]");
			if (have_top)
			{
				top_ms = floor(tt_top_time * 1000 + 0.5);
				diff_ms = compare_ms - top_ms;
				bprint(" ");
				utils_bprint_signed_time_diff(diff_ms / 1000);  // Gold numbers for diff
				bprint(" vs record [");
				utils_bprint_time_plain(top_ms / 1000);  // White numbers for record
				bprint("] by ");
				bprint(tt_top_player);
			}
			bprint("\n");

			if (compare < other.captime) other.captime = compare;

			// mirror the prewar TT record path
			new_player_record = 0;
			if (gsheets_trial_records_ready_current_map())
			{
				// --- CRX v2 metadata (trial run): date only ---
				if (crx_meta_date != "") strunzone(crx_meta_date);
				crx_meta_date = strzone(strftime(TRUE, "%Y-%m-%dT%H:%M:%S%z"));
				crx_meta_mt_remain = -1;
				if (crx_meta_mt_str != "") strunzone(crx_meta_mt_str);
				crx_meta_mt_str = "";
				crx_meta_ping = -1;
				if (other.ping_time > 0)
					crx_meta_ping = floor(other.ping_time + 0.5);
				else
				{
					local float ping_ms;
					ping_ms = client_ping(other);
					crx_meta_ping = (ping_ms > 0) ? floor(ping_ms + 0.5) : -1;
				}
				check_player_low_record(compare, other.team, other.netname);
				if (new_player_record > 0)
				{
					if (new_player_record == 1)
					{
							clanring_play_compat_sound(world, CHAN_AUTO, "crx/congrats.wav", "", 1, ATTN_NONE);
						if (clanring_new_record_player != "") strunzone(clanring_new_record_player);
						clanring_new_record_player = strzone(other.netname);
					}
					else if ((new_player_record == 2) || (new_player_record == 3))
							clanring_play_compat_sound(world, CHAN_AUTO, "crx/goodstat.wav", "", 1, ATTN_NONE);
					write_capture_stats();
					// Webhook: time trial record (top 3)
					if (new_player_record == 1)
					{
						local string msg_tt, team_s, server_host;
							local float sec_whole, ms, total_ms;
							local string tsec, tms, tshort;
							if (other.team == RED) team_s = "RED"; else if (other.team == BLUE) team_s = "BLUE"; else team_s = "?";
							total_ms = floor(compare * 1000 + 0.5);
							sec_whole = floor(total_ms / 1000);
							ms = total_ms - sec_whole * 1000;
							tsec = ftos(sec_whole);
							if (sec_whole < 10) tsec = strcat("0", tsec);
							tms = ftos(ms);
							if (ms < 10) tms = strcat("00", tms);
							else if (ms < 100) tms = strcat("0", tms);
							tshort = sprintf("%s.%s", tsec, tms);
						server_host = cvar_string("hostname");
						msg_tt = sprintf("New Time Trial #%g Record | %s, %s, %s, %s, %s",
							new_player_record,
							mapname,
							other.netname,
							tshort,
							team_s,
							server_host);
						webhook_post_deferred(webhook_captime_info, msg_tt);
					}
				}
			}
		}
		// reset carrier state and regen flags at base to keep prewar flowing
		other.flag_carrier = FALSE;
		other.items = other.items - (other.items & (IT_KEY1 | IT_KEY2));
		// Return only the enemy flag that was being carried
		local entity ef;
		ef = find(world, classname, "item_flag_team1");
		if (ef != world && ef.owner == other)
		{
			RegenFlag(ef);
		}
		else
		{
			ef = find(world, classname, "item_flag_team2");
			if (ef != world && ef.owner == other)
			{
				RegenFlag(ef);
			}
		}
		// Do NOT call TeamCaptureRegenFlags() here; if our home flag is still out,
		// the ghost must remain so more TT runs can finish.
	}
};
