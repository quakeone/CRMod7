/*  Copyright (C) 1996-1997  Id Software, Inc.

    This program is free software; you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation; either version 2 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program; if not, write to the Free Software
    Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA 02111-1307 USA

    See file, 'COPYING', for details.
*/

entity last_teleport;

void() trigger_reactivate =
{
	self.solid = SOLID_TRIGGER;
};

//=============================================================================

float	SPAWNFLAG_NOMESSAGE = 1;
float	SPAWNFLAG_NOTOUCH = 1;

// the wait time has passed, so set back up for another activation
void() multi_wait =
{
	if (self.max_health)
	{
		self.health = self.max_health;
		self.takedamage = DAMAGE_YES;
		self.solid = SOLID_BBOX;
	}
};

// the trigger was just touched/killed/used
// self.enemy should be set to the activator so it can be held through a delay
// so wait for the delay time before firing
void() multi_trigger =
{
	if (self.nextthink > time)
	{
		return;		// allready been triggered
	}
	if (self.classname == "trigger_secret")
	{
		if (self.enemy.classname != "player")
			return;

		found_secrets = found_secrets + 1;
		WriteByte (MSG_ALL, SVC_FOUNDSECRET);
	}

	if (self.noise)
		sound (self, CHAN_VOICE, self.noise, 1, ATTN_NORM);


// don't trigger again until reset
	self.takedamage = DAMAGE_NO;

	activator = self.enemy;
	
	SUB_UseTargets();

	if (self.wait > 0)	
	{
		self.think = multi_wait;
		self.nextthink = time + self.wait;
	}
	else if (self.match_reset_entity && ((clanring_playmode & CLANRING_MATCH_MODE) || mode_is_arena())
		&& cvar("cr_match_reset_map_entities"))
	{
		// Keep a spent trigger_once or trigger_counter inert so it can be rearmed for the next match or round.
		self.use = SUB_Null;
		self.touch = SUB_Null;
		self.solid = SOLID_NOT;
		self.nextthink = -1;
	}
	else
	{	// we can't just remove (self) here, because this is a touch function
		// called wheil C code is looping through area links...
		self.touch = SUB_Null;
		self.nextthink = time + 0.1;
		self.think = SUB_Remove;
	}
};

void() multi_killed =
{
	self.enemy = damage_attacker;
	multi_trigger();
};

void() multi_use =
{
	self.enemy = activator;
	multi_trigger();
};

void() multi_touch =
{
	if (clanring_state & CLANRING_MATCH_PAUSED)
		return;

	if (other.classname != "player")
		return;

	// from Copper -- dumptruck_ds
	if (other.movetype == MOVETYPE_NOCLIP)
		return;

	if (self.estate != STATE_ACTIVE)
		return;

// if the trigger has an angles field, check player's facing direction
	if (self.movedir != '0 0 0')
	{
		makevectors (other.angles);
		if (v_forward * self.movedir < 0)
			return;		// not facing the right way
	}
	
	self.enemy = other;
	multi_trigger ();
};

void() multi_match_reset =
{
	self.nextthink = -1;
	self.enemy = world;
	multi_wait();
};

/*QUAKED trigger_multiple (.5 .5 .5) ? notouch
Variable sized repeatable trigger.  Must be targeted at one or more entities.  If "health" is set, the trigger must be killed to activate each time.
If "delay" is set, the trigger waits some time after activating before firing.
"wait" : Seconds between triggerings. (.2 default)
If notouch is set, the trigger is only fired by other entities, not by touching.
NOTOUCH has been obsoleted by trigger_relay!
sounds
1)	secret
2)	beep beep
3)	large switch
4)
set "message" to text string
*/
void() trigger_multiple =
{
	if (self.sounds == 1)
	{
		precache_sound ("misc/secret.wav");
		self.noise = "misc/secret.wav";
	}
	else if (self.sounds == 2)
	{
		precache_sound ("misc/talk.wav");
		self.noise = "misc/talk.wav";
	}
	else if (self.sounds == 3)
	{
		precache_sound ("misc/trigger1.wav");
		self.noise = "misc/trigger1.wav";
	}
	
	if (!self.wait)
		self.wait = 0.2;
	self.use = multi_use;
	if (self.classname == "trigger_multiple" && self.wait > 0)
		self.match_reset_entity = multi_match_reset;

	InitTrigger ();

	if (self.health)
	{
		if (self.spawnflags & SPAWNFLAG_NOTOUCH)
			objerror ("health and notouch don't make sense\n");
		self.max_health = self.health;
		self.th_die = multi_killed;
		self.takedamage = DAMAGE_YES;
		self.solid = SOLID_BBOX;
		setorigin (self, self.origin);	// make sure it links into the world
	}
	else
	{
		if ( !(self.spawnflags & SPAWNFLAG_NOTOUCH) )
		{
			self.touch = multi_touch;
		}
	}
};

void() once_match_reset =
{
	if (self.use != SUB_Null)
		return;

	self.use = multi_use;
	self.solid = SOLID_TRIGGER;
	if (!self.max_health && !(self.spawnflags & SPAWNFLAG_NOTOUCH))
		self.touch = multi_touch;
	multi_match_reset();
	setorigin(self, self.origin);
};

/*QUAKED trigger_once (.5 .5 .5) ? notouch
Variable sized trigger. Triggers once, then removes itself.  You must set the key "target" to the name of another object in the level that has a matching
"targetname".  If "health" is set, the trigger must be killed to activate.
If notouch is set, the trigger is only fired by other entities, not by touching.
if "killtarget" is set, any objects that have a matching "target" will be removed when the trigger is fired.
if "angle" is set, the trigger will only fire when someone is facing the direction of the angle.  Use "360" for an angle of 0.
sounds
1)	secret
2)	beep beep
3)	large switch
4)
set "message" to text string
*/
void() trigger_once =
{
	self.wait = -1;
	trigger_multiple();
	if (!self.killtarget && !self.killtarget2)
		self.match_reset_entity = once_match_reset;
};

//=============================================================================

/*QUAKED trigger_relay (.5 .5 .5) (-8 -8 -8) (8 8 8)
This fixed size trigger cannot be touched, it can only be fired by other events.  It can contain killtargets, targets, delays, and messages.
*/
void() trigger_relay =
{
	self.use = SUB_UseTargets;
};

//=============================================================================

/*QUAKED trigger_secret (.5 .5 .5) ?
secret counter trigger
sounds
1)	secret
2)	beep beep
3)
4)
set "message" to text string
*/
void() trigger_secret =
{
	total_secrets = total_secrets + 1;
	self.wait = -1;
	if (!self.message)
		self.message = "You found a secret area!";
	if (!self.sounds)
		self.sounds = 1;
	
	if (self.sounds == 1)
	{
		precache_sound ("misc/secret.wav");
		self.noise = "misc/secret.wav";
	}
	else if (self.sounds == 2)
	{
		precache_sound ("misc/talk.wav");
		self.noise = "misc/talk.wav";
	}

	trigger_multiple ();
};

//=============================================================================
void() counter_use =
{
//	local string junk;

	self.count = self.count - 1;
	if (self.count < 0)
		return;
	
	if (self.count != 0)
	{
		if (activator.classname == "player"
		&& (self.spawnflags & SPAWNFLAG_NOMESSAGE) == 0)
		{
			if (self.count >= 4)
				centerprint (activator, "There are more to go...");
			else if (self.count == 3)
				centerprint (activator, "Only 3 more to go...");
			else if (self.count == 2)
				centerprint (activator, "Only 2 more to go...");
			else
				centerprint (activator, "Only 1 more to go...");
		}
		return;
	}
	
	if (activator.classname == "player"
	&& (self.spawnflags & SPAWNFLAG_NOMESSAGE) == 0)
		centerprint(activator, "Sequence completed!");
	self.enemy = activator;
	multi_trigger ();
};

// Forget earlier presses, and rearm a counter that already fired.
void() counter_match_reset =
{
	self.count = self.match_reset_state;
	self.use = counter_use;
	self.enemy = world;
	self.nextthink = -1;
};

/*QUAKED trigger_counter (.5 .5 .5) ? nomessage
Acts as an intermediary for an action that takes multiple inputs.

If nomessage is not set, t will print "1 more.. " etc when triggered and "sequence complete" when finished.

After the counter has been triggered "count" times (default 2), it will fire all of it's targets and remove itself.
*/
void() trigger_counter =
{
	self.wait = -1;
	if (!self.count)
		self.count = 2;

	self.use = counter_use;
	self.match_reset_state = self.count;
	self.match_reset_entity = counter_match_reset;
};

/*
==============================================================================

TELEPORT TRIGGERS

==============================================================================
*/

float PLAYER_ONLY	= 1;
float SILENT    	= 2;

void() play_teleport =
{
	local	float v;
	local	string tmpstr;

	v = random() * 5;
	if (v < 1)
		tmpstr = "misc/r_tele1.wav";
	else if (v < 2)
		tmpstr = "misc/r_tele2.wav";
	else if (v < 3)
		tmpstr = "misc/r_tele3.wav";
	else if (v < 4)
		tmpstr = "misc/r_tele4.wav";
	else
		tmpstr = "misc/r_tele5.wav";

	sound (self, CHAN_VOICE, tmpstr, 1, ATTN_NORM);
	remove (self);
};

void(vector org) spawn_tfog =
{
	local entity s;
	s = spawn ();
	s.origin = org;
	s.nextthink = time + 0.2;
	s.think = play_teleport;

	WriteByte (MSG_BROADCAST, SVC_TEMPENTITY);
	WriteByte (MSG_BROADCAST, TE_TELEPORT);
	WriteCoord (MSG_BROADCAST, org_x);
	WriteCoord (MSG_BROADCAST, org_y);
	WriteCoord (MSG_BROADCAST, org_z);
};

void() tdeath_touch =
{
	if (other == self.owner)
		return;

    /* -------- player-vs-player telefrag logic -------- */
    if (other.classname == "player" && self.owner.classname == "player")
	{
		// CRMOD: leave-me-alone protection
		if (other.leavemealone || self.owner.leavemealone)
			return;
        /* Who arrived later?  (tp_time is 0 for campers who never teleported) */
        float other_is_later = (other.tp_time > self.tfrag_time);

        entity victim = other_is_later ? self.owner : other;
        entity killer = other_is_later ? other       : self.owner;

        /* Pentagram check - if the intended victim is invulnerable,
           deflect the telefrag onto the attacker.  If both players have
           pentagram, the telefrag still kills the original victim. */
        if (victim.invincible_finished >= time)
        {
            self.owner = killer;

            if (killer.invincible_finished >= time)
            {
                self.classname = "teledeath3";
                victim.invincible_finished = 0;
                T_Damage (victim, self, self, 50000);
            }
            else
            {
                self.classname = "teledeath2";
                T_Damage (killer, self, self, 50000);
            }

            return;
		}
		
        self.owner = killer;              /* <-- make obituary show right name */
        T_Damage (victim, self, self, 50000);
        return;
	}

    /* -------- anything else (monsters, etc.) -------- */
    if (other.health > 0)
	{
        self.owner = other;              /* so print shows who got the frag   */
		T_Damage (other, self, self, 50000);
	}
};

void(vector org, entity death_owner) spawn_tdeath =
{
	local entity death;

	if (ffa_start_lock_active())
		return;

	death = spawn();
	death.classname = "teledeath";
	death.movetype = MOVETYPE_NONE;
	death.solid = SOLID_TRIGGER;
	death.angles = '0 0 0';
	setsize (death, (death_owner.mins - '1 1 1'), (death_owner.maxs + '1 1 1'));
	setorigin(death, org);
	death.touch = tdeath_touch;
	death.nextthink = (time + 0.2);
	death.think = SUB_Remove;
	death.owner = death_owner;
	death.tfrag_time = time;         //  NEW: record spawn/arrival time
	force_retouch = 2;		// make sure even still objects get hit
};

entity () find_info_teleport_destination =
{
	local entity spot;

	spot = find(last_teleport, classname, "info_teleport_destination");
	if (!spot)
		spot = find(spot, classname, "info_teleport_destination");

	last_teleport = spot;
	return spot;
};

void() teleport_touch =
{
	local entity	t;
	local vector	org;

	if (self.targetname)
	{
		if (self.nextthink < time)
		{
			return;		// not fired yet
		}
	}

	if (self.spawnflags & PLAYER_ONLY)
	{
		if (other.classname != "player")
			return;
	}
    // ELOHIM_MOD - this was meant to be here, but ID left it out
    if (time < self.teleport_time)
        return;
    // END_MOD

// only teleport living creatures
	if (other.health <= 0)
		return;

	// Default code typically insists on SOLID_SLIDEBOX. Allow SOLID_TRIGGER if LMA (prewar).
	if (other.solid != SOLID_SLIDEBOX && !other.leavemealone)
		return;

	SUB_UseTargets ();

// put a tfog where the player was
	spawn_tfog (other.origin);

	if (self.target)
		t = find(world, targetname, self.target);
	else
		t = find_info_teleport_destination ();

	if (!t)
	{
		//objerror ("couldn't findtarget");
		dprint ("teleport_touch(): couldn't findtarget!\n");
		remove(self);
		return;
	}

		
// spawn a tfog flash in front of the destination
	makevectors (t.mangle);
	org = t.origin + 32 * v_forward;// the fog particles should emit on the destination

	spawn_tfog (org);
	spawn_tdeath(t.origin, other);

// move the player and lock him down for a little while
	if (!other.health)
	{
		//other.origin = t.origin;
		setorigin(other,t.origin);
		other.velocity = (v_forward * other.velocity_x) + (v_forward * other.velocity_y);		
		return;
	}

	setorigin(other, t.origin);
	other.tp_time = time;
	other.angles = t.mangle;
	other.flags = other.flags - other.flags & FL_ONGROUND;	

	if (other.classname == "player")
	{
		other.v_angle = other.angles = t.mangle;	
		if (isFTEserver)
			other.fixangle = 3;	// 3 = FTE Skip Deltas.
		else
			other.fixangle = TRUE; // turn this way immediately
		other.teleport_time	= time + 0.7;
		other.velocity = v_forward * 300;
	}
};

/*QUAKED info_teleport_destination (.5 .5 .5) (-8 -8 -8) (8 8 32)
This is the destination marker for a teleporter.  It should have a "targetname" field with the same value as a teleporter's "target" field.
*/
void() info_teleport_destination =
{
// this does nothing, just serves as a target spot
	self.mangle = self.angles;
	self.origin = self.origin + '0 0 27';
	if (!self.targetname)
		objerror ("no targetname");

	if (clanring_playmode & CLANRING_MATCH_MODE)
	{		
		self.mdl = "progs/v_spike.mdl";
		spawns_restore_model();
	}	
};

void() teleport_use =
{
	self.nextthink = time + 0.2;
	force_retouch = 2;		// make sure even still objects get hit
	self.think = SUB_Null;
};

/*QUAKED trigger_teleport (.5 .5 .5) ? PLAYER_ONLY SILENT
Any object touching this will be transported to the corresponding info_teleport_destination entity. You must set the "target" field, and create an object with a "targetname" field that matches.

If the trigger_teleport has a targetname, it will only teleport entities when it has been fired.
*/
void() trigger_teleport =
{
    local vector o;

    InitTrigger ();
    self.touch = teleport_touch;

    // find the destination 
    if (!self.target)
        objerror ("no target");
    self.use = teleport_use;

    if (!(self.spawnflags & SILENT))
    {
		precache_sound ("ambience/suck1.wav");//R00k: quieter sound
		o = (self.mins + self.maxs)*0.5;
		ambientsound (o, "ambience/suck1.wav",0.5 , ATTN_STATIC);
	}
};


/*
==============================================================================

trigger_setskill

==============================================================================
*/

// ELOHIM_MOD - removed
/*
void() trigger_skill_touch =
{
	if (other.classname != "player")
		return;
		
	cvar_set ("skill", self.message);
};
*/
// END_MOD

/*QUAKED trigger_setskill (.5 .5 .5) ?
sets skill level to the value of "message".
Only used on start map.
*/
void() trigger_setskill =
{
    // ELOHIM_MOD - setskill triggers removed
    //InitTrigger ();
    //self.touch = trigger_skill_touch;
    remove(self);
    // END_MOD
};


/*
==============================================================================

ONLY REGISTERED TRIGGERS

==============================================================================
*/

void() trigger_onlyregistered_touch =
{
	if (other.classname != "player")
		return;
	if (self.attack_finished > time)
		return;

	self.attack_finished = time + 2;
	if (cvar("registered"))
	{
		self.message = "";
		SUB_UseTargets ();
		remove (self);
	}
	else
	{
		if (self.message != "")
		{
			centerprint (other, self.message);
			sound (other, CHAN_BODY, "misc/talk.wav", 1, ATTN_NORM);
		}
	}
};

/*QUAKED trigger_onlyregistered (.5 .5 .5) ?
Only fires if playing the registered version, otherwise prints the message
*/
void() trigger_onlyregistered =
{
	precache_sound ("misc/talk.wav");
	InitTrigger ();
	self.touch = trigger_onlyregistered_touch;
};

//============================================================================
/*
void() hurt_on =
{
	self.solid = SOLID_TRIGGER;
	self.nextthink = -1;
};
*/
void() hurt_touch =
{
	// Prevents you from getting hurt on map END.
	if (world.model == "maps/end.bsp")
		return;
	
	if (other.takedamage)
	{
		// 1998-07-03 hurt_touch fix by Robert Field  start
		//		self.solid = SOLID_NOT;
		if (time != self.hurt_together_time)
		if (time < self.hurt_nextthink)
		return;
		// 1998-07-03 hurt_touch fix by Robert Field  end
		T_Damage (other, self, self, self.dmg);
		// 1998-07-03 hurt_touch fix by Robert Field  start
		//		self.think = hurt_on;
		//		self.nextthink = time + 1;
		self.hurt_together_time = time;
		self.hurt_nextthink = time + 1;
		// 1998-07-03 hurt_touch fix by Robert Field  end
	}
	return;
};

/*QUAKED trigger_hurt (.5 .5 .5) ?
Any object touching this will be hurt
set dmg to damage amount
defalt dmg = 5
*/
void() trigger_hurt =
{
	InitTrigger ();
	self.touch = hurt_touch;
	if (!self.dmg)
		self.dmg = 5;
};

//============================================================================
float PUSH_ONCE    = 1;

void() trigger_push_touch =
{
	if ((other.classname == "grenade") || (other.classname == "item_backpack"))//R00k allow backpacks to go trough windtunnels
		other.velocity = self.speed * self.movedir * 10;
	else if (other.health > 0)
	{
		other.velocity = self.speed * self.movedir * 10;
		if (other.classname == "player")
		{
			if (other.fly_sound < time)
			{
				other.fly_sound = time + 1.5;
				sound (other, CHAN_AUTO, "ambience/windfly.wav", 1, ATTN_NORM);
			}
		}
	}
	if (self.spawnflags & PUSH_ONCE)
		remove(self);
};


/*QUAKED trigger_push (.5 .5 .5) ? PUSH_ONCE
Pushes the player
*/
void() trigger_push =
{
	if (self.angles == '0 0 0')
		self.angles = '0 360 0';

	InitTrigger ();
	precache_sound ("ambience/windfly.wav");
	self.touch = trigger_push_touch;
	if (!self.speed)
		self.speed = 1000;
};

//============================================================================

void() trigger_monsterjump =
{
	remove(self);
};
