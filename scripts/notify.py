#!/usr/bin/env python3
import argparse
import platform
import subprocess
import sys

DEFAULT_TITLE = "Notification"


def send_notification(title: str, body: str) -> None:
    system = platform.system()

    if system == "Linux":
        # Uses libnotify's notify-send
        subprocess.run(["notify-send", title, body], check=False)
    elif system == "Darwin":
        # Uses macOS Notification Center via AppleScript
        script = f'display notification "{body}" with title "{title}"'
        subprocess.run(["osascript", "-e", script], check=False)
    else:
        # Fallback: just print to stderr
        print(f"{title}: {body}", file=sys.stderr)


def main() -> None:
    parser = argparse.ArgumentParser(description="Send a desktop notification.")
    parser.add_argument("body", help="Notification body text")
    parser.add_argument(
        "-t",
        "--title",
        default=DEFAULT_TITLE,
        help="Notification title (default: %(default)s)",
    )

    args = parser.parse_args()
    send_notification(args.title, args.body)


if __name__ == "__main__":
    main()
