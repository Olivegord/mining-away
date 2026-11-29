#!/usr/bin/env python3
"""Agent-started Play in DRONEREVOLUTION, always muted.

Owner, Nov 24: "add a button to mute all sounds in gameplay and press it
every time YOU test ... so sounds dont start going in the bg". Use this for
every agent-started Play:

    from studio_play import muted_play
    with muted_play() as (studio, lua):
        lua('Client', "return workspace.CurrentCamera.CFrame")
        ...

It refuses unless Studio is in Edit (never touches a Play the owner
started), starts Play, waits for the character, presses M (the in-game mute
button's key) and checks the LocalPlayer attribute MA_AllMuted before handing
over, and always stops Play and confirms Edit afterwards.

The game opens on a loading and title screen (src/BootScreen.lua). Unless
muted_play(title=True) is asked for, it is skipped (LocalPlayer attribute
MA_SkipTitle) and the hand-over waits until it has gone (MA_TitleUp false).

    python3 tools/studio_play.py   # start muted, report, stop (a smoke check)
"""
import contextlib
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import studio_apply as sa  # noqa: E402


def _connect(tries=20):
    studio = sa.Studio()
    for attempt in range(tries):
        try:
            return studio, studio.select_game()
        except sa.Stop:
            if attempt == tries - 1:
                studio.close()
                raise
            time.sleep(3)


@contextlib.contextmanager
def muted_play(title=False):
    studio, mode = _connect()
    if mode != 'Edit':
        studio.close()
        raise sa.Stop(f'Studio is in {mode}, not Edit: leaving the owner\'s session alone.')

    def lua(datamodel, code, timeout=120):
        return studio.call('execute_luau', {'code': code, 'datamodel_type': datamodel}, timeout)

    started = False
    try:
        studio.call('start_stop_play', {'is_start': True}, timeout=180)
        started = True
        for _ in range(60):
            state = studio.call('get_studio_state')
            if 'Client' in state and 'Server' in state:
                break
            time.sleep(1)
        lua('Client', "local p=game.Players.LocalPlayer;local c=p.Character or p.CharacterAdded:Wait();"
                      "c:WaitForChild('HumanoidRootPart',20);task.wait(2);return 'ok'")
        muted = False
        for _ in range(3):
            studio.call('user_keyboard_input', {'actions': [{'action': 'keyPress', 'key_code': 'M'}],
                                                'datamodel_type': 'Client'})
            time.sleep(.4)
            if lua('Client', "return tostring(game.Players.LocalPlayer:GetAttribute('MA_AllMuted'))") == 'true':
                muted = True
                break
        if not muted:
            # (Studio's key injection sometimes reaches nothing, Nov 28: the game
            # also mutes on the Studio-only LocalPlayer attribute MA_MuteRequest.)
            lua('Client', "game.Players.LocalPlayer:SetAttribute('MA_MuteRequest',true);return 1")
            for _ in range(10):
                time.sleep(.3)
                if lua('Client', "return tostring(game.Players.LocalPlayer:GetAttribute('MA_AllMuted'))") == 'true':
                    muted = True
                    break
        if not muted:
            raise sa.Stop('Could not mute the game (MA_AllMuted never set); stopping Play.')
        if not title:
            lua('Client', "local p=game.Players.LocalPlayer;p:SetAttribute('MA_SkipTitle',true);"
                          "local t=os.clock();while p:GetAttribute('MA_TitleUp')==true and os.clock()-t<40 do task.wait(.2) end;"
                          "return tostring(p:GetAttribute('MA_TitleUp'))")
        yield studio, lua
    finally:
        if started:
            studio.call('start_stop_play', {'is_start': False}, timeout=120)
            time.sleep(3)
            if 'Current Studio Mode: Edit' not in studio.call('get_studio_state'):
                print('WARNING: Studio did not return to Edit')
        studio.close()


if __name__ == '__main__':
    with muted_play() as (_, lua):
        print('muted:', lua('Client', "return tostring(game.Players.LocalPlayer:GetAttribute('MA_AllMuted'))"))
    print('Play stopped; Studio back in Edit.')
