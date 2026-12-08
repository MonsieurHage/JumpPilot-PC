"""Serveur local Jump Pilot PC.
Pilote le robot via le module Python pur jumpsumo (protocole Parrot ARSDK).
Aucun compilateur natif requis.
"""
import os, sys, time, threading, logging, re, socket, subprocess
logging.basicConfig(filename=os.path.join(os.path.dirname(os.path.abspath(__file__)), "jump_pilot.log"),
                    level=logging.INFO, format="%(asctime)s %(message)s")
def logmsg(m):
    print(m, flush=True)
    logging.info(m)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from jumpsumo import JumpSumo
from flask import Flask, request, jsonify, send_from_directory, Response

app = Flask(__name__, static_folder="static")

PORT = int(os.environ.get("PORT", "8000"))
HOST = os.environ.get("HOST", "0.0.0.0")

def _ipv4_addresses():
    """Liste les adresses IPv4 locales (pour afficher l'adresse d'accès)."""
    ips = []
    try:
        out = subprocess.run(["ipconfig"], capture_output=True, text=True,
                             encoding="oem", errors="replace", timeout=3).stdout
        for line in out.splitlines():
            # On ne garde que les lignes d'adresse IPv4 (pas les masques/passerelles).
            if "ipv4" not in line.lower():
                continue
            m = re.search(r"\b(?:\d{1,3}\.){3}\d{1,3}\b", line)
            if not m:
                continue
            ip = m.group(0)
            if ip.startswith(("127.", "169.254.", "0.")) or ip in ips:
                continue
            ips.append(ip)
    except Exception:
        pass
    if not ips:
        try:
            ips.append(socket.gethostbyname(socket.gethostname()))
        except Exception:
            pass
    return ips

BASE_URLS = ["http://127.0.0.1:%d" % PORT] + ["http://%s:%d" % (ip, PORT) for ip in _ipv4_addresses()]

def _tunnel_url():
    """URL publique ecrite par le lanceur 'partout' (tunnel.txt), si active."""
    try:
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tunnel.txt")
        with open(path, "r", encoding="ascii", errors="replace") as f:
            url = f.readline().strip()
        if url.startswith("https://") and len(url) < 200:
            return url
    except Exception:
        pass
    return None



robot = None
robot_lock = threading.Lock()
connected = False
battery = -1
posture = "unknown"
last_error = ""

def on_state(value, msg):
    global connected, last_error
    # value: 0=offline,1=connecting,2=connected,3=failed,4=...
    if value == 2:
        connected = True
        last_error = ""
    elif value == 3:
        connected = False
        last_error = msg
    elif value == 0:
        connected = False
    logmsg(f"[state] {value}: {msg}")

def on_battery(v):
    global battery
    try:
        battery = int(v)
    except Exception:
        battery = v
    logmsg(f"[battery] {battery}")

def on_alert(v):
    logmsg(f"[alert] {v}")

def connect_robot():
    global robot, connected, battery, last_error
    with robot_lock:
        if robot is not None:
            try:
                robot.disconnect()
            except Exception:
                pass
            robot = None
        connected = False
        battery = -1
        last_error = ""
    robot = JumpSumo(host=os.environ.get("DRONE_IP", "192.168.2.1"), discovery_port=int(os.environ.get("DRONE_PORT", "44444")),
                     on_state=on_state, on_battery=on_battery, on_alert=on_alert)
    robot.connect()
    # wait up to 12s
    for _ in range(60):
        if connected or last_error:
            break
        time.sleep(0.2)
    if connected and robot is not None:
        robot.arm(True)
    return connected

@app.route("/")
def index():
    return send_from_directory("static", "index.html")

@app.route("/api/status")
def status():
    return jsonify({"connected": connected, "battery": battery, "posture": posture, "error": last_error,
                    "sound": bool(robot.sound_on) if robot is not None else False,
                    "urls": BASE_URLS, "tunnel": _tunnel_url()})

@app.route("/api/connect", methods=["POST"])
def api_connect():
    global last_error
    ok = connect_robot()
    return jsonify({"connected": ok, "error": last_error})

@app.route("/api/video")
def api_video():
    def gen():
        last = 0.0
        while True:
            frame, ts = (robot.get_frame() if robot is not None else (None, 0.0))
            if frame and ts != last:
                last = ts
                yield (b"--frame\r\nContent-Type: image/jpeg\r\n\r\n" + frame + b"\r\n")
            time.sleep(0.04)
    return Response(gen(), mimetype="multipart/x-mixed-replace; boundary=frame")


@app.route("/api/sound", methods=["POST"])
def api_sound():
    data = request.get_json(silent=True) or {}
    on = bool(data.get("on", False))
    if robot is None or not connected:
        return jsonify({"ok": False, "error": "not connected"}), 400
    try:
        if robot.set_sound(on) != 0:
            return jsonify({"ok": False, "error": "commande audio impossible"}), 400
        logmsg(f"[sound] {'activé' if on else 'coupé'}")
        return jsonify({"ok": True, "on": on})
    except Exception as e:
        return jsonify({"ok": False, "error": str(e)}), 500


@app.route("/api/beep", methods=["POST"])
def api_beep():
    if robot is None or not connected:
        return jsonify({"ok": False, "error": "not connected"}), 400
    try:
        if robot.beep() != 0:
            return jsonify({"ok": False, "error": "bip impossible"}), 400
        logmsg("[sound] bip")
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"ok": False, "error": str(e)}), 500


@app.route("/api/cmd", methods=["POST"])
def api_cmd():
    global posture
    data = request.get_json(silent=True) or {}
    action = data.get("action")
    speed = int(data.get("speed", 40))
    speed = max(0, min(127, speed))
    if robot is None or not connected:
        return jsonify({"ok": False, "error": "not connected"}), 400
    try:
        if action == "forward":
            robot.arm(True)
            robot.drive(speed, 0)
        elif action == "backward":
            robot.arm(True)
            robot.drive(-speed, 0)
        elif action == "left":
            robot.arm(True)
            robot.drive(0, -speed)
        elif action == "right":
            robot.arm(True)
            robot.drive(0, speed)
        elif action == "stop":
            robot.halt()
            robot.drive(0, 0)
        elif action == "highJump":
            robot.arm(True)
            if robot.jump(True) != 0:
                return jsonify({"ok": False, "error": "saut refusé (robot non armé ou délai de 3 s)"}), 400
        elif action == "longJump":
            robot.arm(True)
            if robot.jump(False) != 0:
                return jsonify({"ok": False, "error": "saut refusé (robot non armé ou délai de 3 s)"}), 400
        elif action in ("postureJumper", "postureKicker", "postureStanding"):
            name = {"postureJumper": "jumper", "postureKicker": "kicker",
                    "postureStanding": "standing"}[action]
            if robot.posture(name) != 0:
                return jsonify({"ok": False, "error": "posture impossible"}), 400
            posture = name
        else:
            return jsonify({"ok": False, "error": "unknown action"}), 400
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"ok": False, "error": str(e)}), 500

if __name__ == "__main__":
    threading.Thread(target=connect_robot, daemon=True).start()
    logmsg("Jump Pilot PC -> " + "  |  ".join(BASE_URLS))
    app.run(host=HOST, port=PORT, debug=False, threaded=True)