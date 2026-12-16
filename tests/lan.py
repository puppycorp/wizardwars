"""Exercise the actual two-process protocol on an ephemeral loopback port."""
import re
import selectors
import socket
import subprocess


def pair(arguments):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = str(sock.getsockname()[1])
    host, guest = (arguments(i, port) for i in range(2))
    with subprocess.Popen(host, stderr=subprocess.PIPE, text=True) as server:
        try:
            with selectors.DefaultSelector() as selector:
                selector.register(server.stderr, selectors.EVENT_READ)
                assert selector.select(10), "Host failed to start"
                ready = server.stderr.readline()
                assert "Waiting for one player" in ready, ready
            client = subprocess.run(guest, capture_output=True, text=True, timeout=30, check=False)
            _, log = server.communicate(timeout=10)
            assert server.returncode == client.returncode == 0, (log, client.stderr)
            states = [re.search(r"Shared state (\d+) at tick (\d+)", s) for s in (log, client.stderr)]
            assert all(states) and states[0].groups() == states[1].groups(), (log, client.stderr)
            assert states[0].group(2) == "480"
            print("LAN", host[0], states[0].group(0))
        finally:
            if server.poll() is None:
                server.kill()


for mode in range(7):
    pair(lambda seat, port: ["target/test-peer", str(seat), port, str(mode)])

pair(lambda seat, port: [
    "target/wizardwars", ("--host", "--join")[seat], "127.0.0.1", "--port", port,
    "--seed", str(235 + seat), "--build", ("ember", "tempest")[seat],
    "--capture", f"target/lan-{seat}.png", "--ticks", "480",
])
