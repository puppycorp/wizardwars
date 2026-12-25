"""Loopback rooms using production sockets, the real clock and independent processes."""
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from pathlib import Path
import os
import re
import selectors
import signal
import socket
import struct
import subprocess
import tempfile

GAME = str(Path("target/wizardwars").resolve())
MODES = ("duel", "survival", "sandbox", "royale", "escape", "campaign", "moba", "boss", "dungeon", "ctf")


def line(process, expected):
    with selectors.DefaultSelector() as selector:
        selector.register(process.stderr, selectors.EVENT_READ)
        assert selector.select(15), f"Timed out waiting for {expected}"
        text = process.stderr.readline()
        assert expected in text, (process.args, text)
        return text


def start(command, cwd=None):
    return subprocess.Popen(command, cwd=cwd, stderr=subprocess.PIPE, text=True)


def peer(index, port, mode, size, ticks):
    return ["target/test-peer", str(index), port, str(mode), str(size), str(ticks)]


@contextmanager
def room(command, cwd=None):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = str(sock.getsockname()[1])
    processes = [start(command(port), cwd)]
    try:
        line(processes[0], "Waiting for")
        yield processes, port
    finally:
        for process in processes:
            if process.poll() is None:
                process.kill()
            process.wait()
            process.stderr.close()


def finish(processes, tick):
    logs = [p.communicate(timeout=24)[1] for p in processes]
    assert all(p.returncode == 0 for p in processes), logs
    hashes = [re.search(r"Shared state (\d+) at tick (\d+)", log) for log in logs]
    assert all(hashes) and len({h.groups() for h in hashes}) == 1, logs
    assert int(hashes[0][2]) == tick, logs
    return logs, hashes[0][1]


def match(case):
    mode, size, ticks = case
    with room(lambda port: peer(0, port, mode, size, ticks)) as (players, port):
        for i in range(1, size):
            players.append(start(peer(i, port, mode, size, ticks)))
        logs, checksum = finish(players, ticks)
        assert all("Departed mask 0" in log for log in logs), logs
        seats = {int(re.search(r"as player (\d+)", s)[1]) for s in logs}
        assert seats == set(range(1, size + 1)), logs
        return f"{MODES[mode]}   {size} players   {ticks} ticks   state {checksum}"


def tracked():
    states = set()
    for host_hz, guest_hz in ((30, 90), (120, 60)):
        with room(lambda port: peer(0, port, 1, 2, 14) + [str(host_hz)]) as (players, port):
            players.append(start(peer(1, port, 1, 2, 14) + [str(guest_hz)]))
            _, checksum = finish(players, 14)
            states.add(checksum)
    assert len(states) == 1, states
    print("Tracked host and guest   opposite forearm cuts at 30/90 and 120/60 Hz   state", checksum)
    with room(lambda port: peer(0, port, 1, 2, 14) + ["90"]) as (players, port):
        players.append(start(peer(1, port, 1, 2, 14) + ["60", "mouse"]))
        _, checksum = finish(players, 14)
    print("Tracked host and mouse-guided guest   opposite forearm cuts   state", checksum)


def graphical(vault=False):
    def command(index, port):
        prefix = "vault-lan" if vault else "lan"
        # A guest starts on Courtyard and must adopt the host's arena.
        arena = ["--arena", "vault"] if vault and index == 0 else []
        return [GAME, ("--host", "--join")[index], "127.0.0.1", "--port", port,
                "--seed", str(235 + index), "--build", ("ember", "tempest")[index],
                "--name", ("Solar", "Lumen7")[index],
                "--capture", f"target/{prefix}-{index}.png", "--ticks", "480", *arena]

    with room(lambda port: command(0, port)) as (players, port):
        players.append(start(command(1, port)))
        _, checksum = finish(players, 480)
        print("Graphical duel", "Vault" if vault else "Courtyard", "  480 ticks   state", checksum)


def menu():
    def command(index, port):
        return ["target/test-room-ui", str(index), port]

    with room(lambda port: command(0, port)) as (players, port):
        # The first socket never finishes its hello. Starting early must
        # skip it and preserve the builds and streams of the other guests.
        with socket.create_connection(("127.0.0.1", int(port)), timeout=3) as silent:
            silent.sendall(b"\x18")
            players.extend(start(command(i, port)) for i in (1, 2))
            _, checksum = finish(players, 72)
            print("Menu host, join, early start, roster, movement and return to solo   state", checksum)


def headless():
    # The server has neither display nor game assets. A stalled peer must
    # not block anyone else, including a third player who leaves mid-round.
    def server(port):
        return [GAME, "--server", "127.0.0.1", "--mode", "royale", "--players", "3",
                "--seed", "183", "--port", port, "--ticks", "210"]

    with tempfile.TemporaryDirectory() as work, room(server, work) as (players, port):
        for length in (-8, 1024, 17):
            with socket.create_connection(("127.0.0.1", int(port)), timeout=3) as sock:
                # Invalid envelope split over two writes. The slot is reusable.
                prefix = struct.pack("<q", length)
                sock.sendall(prefix[:2])
                sock.sendall(prefix[2:])
                assert not sock.recv(1), "Accepted malformed framing"
        for i, limit in enumerate((210, 210, 52), 1):
            players.append(start(peer(i, port, 3, 3, limit)))
        line(players[1], "Connected for BATTLE ROYALE")
        os.kill(players[1].pid, signal.SIGSTOP)
        try:
            # Progress is determined by the host while a guest is frozen.
            guests, _ = finish(players[3:], 52)
            left = int(re.search(r"as player (\d+)", guests[0])[1]) - 1
        finally:
            os.kill(players[1].pid, signal.SIGCONT)
        logs, checksum = finish(players[:3], 210)
        assert all(f"Departed mask {1 << left}\n" in log for log in logs[1:]), logs
        print("Headless server   stalled player caught up, bot replaced leaver   state", checksum)


def invalid_options():
    for args in (
        ["--arena", "unknown"],
        ["--mode", "dungeon", "--arena", "vault"],
        ["--server", "127.0.0.1", "--mode", "duel", "--players", "3"],
        ["--host", "127.0.0.1", "--mode", "survival", "--players", "9"],
        ["--host", "127.0.0.1", "--mode", "moba", "--players", "11"],
        ["--host", "127.0.0.1", "--mode", "dungeon", "--players", "9"],
        ["--host", "127.0.0.1", "--players", "1"],
        ["--join", "127.0.0.1", "--players", "2"],
        ["--server", "127.0.0.1", "--capture", "target/invalid.png"],
        ["--server", "127.0.0.1", "--join", "127.0.0.1"],
        ["--server", "127.0.0.1", "--name", "Server"],
        ["--join", "127.0.0.1", "--port", "000001"],
        ["--name", "123456789"],
        ["--name", "bad\nname"],
        ["--once"],
    ):
        result = subprocess.run([GAME, *args], capture_output=True, timeout=3)
        assert result.returncode == 1 and b"WizardWars:" in result.stderr, (args, result.stderr)


if __name__ == "__main__":
    invalid_options()
    tracked()
    headless()
    menu()
    cases = [(mode, 2, 480) for mode in range(len(MODES))]
    cases += [(mode, size, 405) for mode, size in enumerate((2, 8, 4, 8, 4, 3, 10, 6, 4, 6)) if size > 2]
    with ThreadPoolExecutor(max_workers=3) as pool:
        for report in pool.map(match, cases):
            print(report, flush=True)
    graphical()
    graphical(vault=True)
